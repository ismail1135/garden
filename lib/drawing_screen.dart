import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:garden/settings.dart';
import 'package:garden/ui/bubble_buttons.dart';
import 'package:gradient_borders/box_borders/gradient_box_border.dart';
import 'package:hugeicons_pro/hugeicons.dart';

import 'draw_settings/brush_preset.dart';
import 'draw_settings/brush_repo.dart';
import 'draw_settings/drawing_engine.dart';


const Color _kBarColor = Color(0xFF1C1C1E);
const Color _kAccent = Color(0xFF4C8DFF);

// Eski ColoredBox(black %70) ile aynı görünüm, ama düz renk.
const Color _kSurround = Color(0xFF4D4D4D);

enum _Panel { none, palette, presets }

/// Preset JSON'undaki `icon` anahtarı -> ikon. Yeni ikon eklemek için buraya
/// bir satır ekle.
IconData _iconFor(String key) => switch (key) {
  'eraser' => HugeIconsStroke.eraser,
  _ => HugeIconsStroke.pen01,
};

class DrawingScreen extends StatefulWidget {
  const DrawingScreen({super.key, this.brushRepository});

  /// Kalem/silgi JSON dosyalarının okunduğu yer. Verilmezse sadece yerleşik
  /// ayarlar ([BrushPreset.builtIns]) kullanılır.
  final BrushRepository? brushRepository;

  @override
  State<DrawingScreen> createState() => _DrawingScreenState();
}

class _DrawingScreenState extends State<DrawingScreen> {
  static const Size _canvasSize = Size(1000, 1000);
  static const double _minScale = 0.2;
  static const double _maxScale = 10;

  // İki parmakla hızlı dokunma = geri al, üç parmak = yinele.
  static const bool _tapUndoRedo = true;
  // İkinci parmak bu süreden önce gelirse başlamış çizgi iptal edilir,
  // sonra gelirse çizgi kaydedilip jest başlar.
  static const Duration _strokeCancelWindow = Duration(milliseconds: 300);
  static const Duration _tapMaxDuration = Duration(milliseconds: 300);
  static const double _tapSlop = 16;

  static const List<Color> _colors = [
    Colors.black,
    Color(0xFF333333),
    Color(0xFFE85D75),
    Color(0xFFFFA94D),
    Color(0xFFFFD866),
    Color(0xFF65A765),
    Color(0xFF5B9BD5),
    Color(0xFF9775FA),
    Colors.white,
  ];

  final
  DrawingController _controller = DrawingController();
  late final BrushRepository _repository =
      widget.brushRepository ?? BrushRepository();

  // Fırça durumu
  List<BrushPreset> _presets = BrushPreset.builtIns;
  late BrushPreset _active = _presets.first;
  final Map<BrushType, String> _lastPresetId = {};
  final Map<String, double> _sizeByPreset = {}; // 0..1 (slider)
  final Map<String, double> _opacityByPreset = {}; // 0..1
  Color _selectedColor = Colors.black;
  _Panel _panel = _Panel.none;

  double get _currentSizeT => _sizeByPreset[_active.id] ?? _active.defaultSizeT;
  double get _currentOpacity =>
      _opacityByPreset[_active.id] ?? _active.defaultOpacity;

  // Görünüm dönüşümü. ValueNotifier sayesinde jest sırasında sadece Transform
  // yeniden çizilir, ekranın tamamı rebuild olmaz.
  final ValueNotifier<Matrix4> _view = ValueNotifier(Matrix4.identity());
  Size _viewportSize = Size.zero;

  // Pointer takibi
  final Map<int, Offset> _pointers = {};
  final Map<int, Offset> _downPositions = {};
  int? _drawingPointer;
  bool _drawingWithStylus = false;
  Duration _drawingStartedAt = Duration.zero;
  Duration _gestureStart = Duration.zero;
  int _gestureMaxPointers = 0;
  bool _gestureMoved = false;
  Offset? _lastFocal;
  double? _lastSpan;
  double? _lastAngle;

  @override
  void initState() {
    super.initState();
    _lastPresetId[_active.type] = _active.id;
    _loadPresets();
  }

  @override
  void dispose() {
    _controller.dispose();
    _view.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Fırça ayarları
  // ---------------------------------------------------------------------------

  Future<void> _loadPresets() async {
    try {
      final loaded = await _repository.load();
      if (!mounted || loaded.isEmpty) return;
      setState(() {
        _presets = loaded;
        _active = _presetById(_active.id) ?? loaded.first;
        _lastPresetId[_active.type] = _active.id;
      });
    } catch (e) {
      debugPrint('Fırça ayarları yüklenemedi: $e');
    }
  }

  BrushPreset? _presetById(String? id) {
    if (id == null) return null;
    for (final p in _presets) {
      if (p.id == id) return p;
    }
    return null;
  }

  BrushPreset? _firstOfType(BrushType type) {
    for (final p in _presets) {
      if (p.type == type) return p;
    }
    return null;
  }

  void _activate(BrushPreset preset) {
    _active = preset;
    _lastPresetId[preset.type] = preset.id;
    _panel = _Panel.none;
  }

  /// Aynı araca tekrar dokununca ayar paneli açılır/kapanır; farklı araca
  /// dokununca o türün son kullanılan ayarına geçilir.
  void _onToolTap(BrushType type) {
    if (_active.type == type) {
      setState(() {
        _panel = _panel == _Panel.presets ? _Panel.none : _Panel.presets;
      });
      return;
    }
    final target = _presetById(_lastPresetId[type]) ?? _firstOfType(type);
    if (target == null) return;
    setState(() => _activate(target));
  }

  void _onColorTap(Color c) {
    setState(() {
      _selectedColor = c;
      _panel = _Panel.none;
      if (_active.isEraser) {
        final draw =
            _presetById(_lastPresetId[BrushType.draw]) ??
                _firstOfType(BrushType.draw);
        if (draw != null) _activate(draw);
      }
    });
  }

  // ---------------------------------------------------------------------------
  // Koordinat dönüşümü / görünüm
  // ---------------------------------------------------------------------------

  Offset _toCanvas(Offset p) {
    final inv = Matrix4.tryInvert(_view.value) ?? Matrix4.identity();
    return MatrixUtils.transformPoint(inv, p);
  }

  void _syncViewport(Size size) {
    if (size == _viewportSize) return;
    final first = _viewportSize == Size.zero;
    _viewportSize = size;
    if (first) {
      _fitToViewport();
    } else {
      // Ekran döndürülünce vb. build sırasında değil, kare sonunda yeniden sığdır.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _fitToViewport();
      });
    }
  }

  void _fitToViewport() {
    final vw = _viewportSize.width;
    final vh = _viewportSize.height;
    if (vw <= 0 || vh <= 0) return;
    final s = math.min(vw / _canvasSize.width, vh / _canvasSize.height) * 0.9;
    final tx = (vw - _canvasSize.width * s) / 2;
    final ty = (vh - _canvasSize.height * s) / 2;
    _view.value =
        Matrix4.translationValues(tx, ty, 0) * Matrix4.diagonal3Values(s, s, 1);
  }

  void _resetView() => _fitToViewport();

  /// Tuvalin merkezi ekranın dışına çıkamasın (tuval kaybolmasın).
  Matrix4 _constrain(Matrix4 m) {
    final c = MatrixUtils.transformPoint(m, _canvasSize.center(Offset.zero));
    final cx = math.min(math.max(c.dx, 0.0), _viewportSize.width);
    final cy = math.min(math.max(c.dy, 0.0), _viewportSize.height);
    if (cx == c.dx && cy == c.dy) return m;
    return Matrix4.translationValues(cx - c.dx, cy - c.dy, 0) * m;
  }

  // ---------------------------------------------------------------------------
  // Pointer olayları
  // ---------------------------------------------------------------------------

  bool _isStylus(PointerDeviceKind k) =>
      k == PointerDeviceKind.stylus || k == PointerDeviceKind.invertedStylus;

  void _onPointerDown(PointerDownEvent e) {
    // Kalemle çizerken avucun/parmağın dokunuşlarını yok say.
    if (_drawingPointer != null && _drawingWithStylus) return;

    if (_panel != _Panel.none) setState(() => _panel = _Panel.none);

    final isStylus = _isStylus(e.kind);
    if (isStylus) {
      // Kalem geldi: parmakla başlamış çizgi/jest varsa bırak.
      if (_drawingPointer != null) _controller.cancelStroke();
      _drawingPointer = null;
      _pointers.clear();
      _downPositions.clear();
    }

    _pointers[e.pointer] = e.localPosition;
    _downPositions[e.pointer] = e.localPosition;

    if (_pointers.length == 1) {
      // Yeni bir jest başlıyor.
      _gestureStart = e.timeStamp;
      _gestureMaxPointers = 1;
      _gestureMoved = false;
      _drawingPointer = e.pointer;
      _drawingWithStylus = isStylus;
      _drawingStartedAt = e.timeStamp;
      _startDrawing(_toCanvas(e.localPosition));
      return;
    }

    // İkinci (üçüncü...) parmak: çizim biter, taşıma/yakınlaştırma/döndürme başlar.
    _gestureMaxPointers = math.max(_gestureMaxPointers, _pointers.length);
    final dp = _drawingPointer;
    if (dp != null) {
      if (e.timeStamp - _drawingStartedAt < _strokeCancelWindow) {
        _controller.cancelStroke();
      } else {
        final pos = _pointers[dp];
        _controller.commitStroke(pos == null ? null : _toCanvas(pos));
      }
      _drawingPointer = null;
      _drawingWithStylus = false;
    }
    _resetTransformReference();
  }

  void _onPointerMove(PointerMoveEvent e) {
    if (!_pointers.containsKey(e.pointer)) return;
    _pointers[e.pointer] = e.localPosition;

    if (!_gestureMoved) {
      final start = _downPositions[e.pointer];
      if (start != null && (e.localPosition - start).distance > _tapSlop) {
        _gestureMoved = true;
      }
    }

    if (_drawingPointer == e.pointer) {
      _controller.extendStroke(_toCanvas(e.localPosition));
      return;
    }
    // Çoklu dokunuştan sonra tek parmak kalırsa ne çizer ne kaydırır;
    // tüm parmaklar kalkana kadar beklenir.
    if (_drawingPointer == null && _pointers.length >= 2) _updateTransform();
  }

  void _onPointerUp(PointerUpEvent e) => _endPointer(e, cancelled: false);

  void _onPointerCancel(PointerCancelEvent e) => _endPointer(e, cancelled: true);

  void _endPointer(PointerEvent e, {required bool cancelled}) {
    if (_pointers.remove(e.pointer) == null) return;
    _downPositions.remove(e.pointer);

    if (_drawingPointer == e.pointer) {
      _drawingPointer = null;
      _drawingWithStylus = false;
      if (cancelled) {
        _controller.cancelStroke();
      } else {
        _controller.commitStroke(_toCanvas(e.localPosition));
      }
    } else if (_pointers.isNotEmpty) {
      _resetTransformReference();
    }

    if (_pointers.isEmpty) {
      final isTap =
          !cancelled &&
              !_gestureMoved &&
              _gestureMaxPointers >= 2 &&
              (e.timeStamp - _gestureStart) < _tapMaxDuration;
      if (_tapUndoRedo && isTap) {
        if (_gestureMaxPointers == 2) {
          _controller.undo();
        } else {
          _controller.redo();
        }
      }
      _gestureMaxPointers = 0;
    }
  }

  // ---------------------------------------------------------------------------
  // Taşıma / yakınlaştırma / döndürme
  // ---------------------------------------------------------------------------

  ({Offset focal, double? span, double? angle}) _metrics() {
    final pts = _pointers.values.toList();
    var sum = Offset.zero;
    for (final p in pts) {
      sum += p;
    }
    final focal = sum / pts.length.toDouble();
    if (pts.length >= 2) {
      final d = pts[1] - pts[0];
      return (focal: focal, span: d.distance, angle: d.direction);
    }
    return (focal: focal, span: null, angle: null);
  }

  void _resetTransformReference() {
    if (_pointers.isEmpty) return;
    final m = _metrics();
    _lastFocal = m.focal;
    _lastSpan = m.span;
    _lastAngle = m.angle;
  }

  void _updateTransform() {
    final last = _lastFocal;
    if (_pointers.length < 2 || last == null) return;
    final m = _metrics();

    var scaleDelta = 1.0;
    var rotDelta = 0.0;

    final span = m.span;
    final lastSpan = _lastSpan;
    if (span != null && lastSpan != null && lastSpan > 0) {
      scaleDelta = span / lastSpan;
    }
    final angle = m.angle;
    final lastAngle = _lastAngle;
    if (angle != null && lastAngle != null) {
      rotDelta = angle - lastAngle;
      if (rotDelta > math.pi) rotDelta -= 2 * math.pi;
      if (rotDelta < -math.pi) rotDelta += 2 * math.pi;
    }

    final current = _view.value;
    final newScale = current.getMaxScaleOnAxis() * scaleDelta;
    if (newScale < _minScale || newScale > _maxScale) scaleDelta = 1.0;

    final focal = m.focal;
    final delta =
        Matrix4.translationValues(focal.dx, focal.dy, 0) *
            Matrix4.rotationZ(rotDelta) *
            Matrix4.diagonal3Values(scaleDelta, scaleDelta, 1) *
            Matrix4.translationValues(-last.dx, -last.dy, 0);

    _view.value = _constrain(delta * current);

    _lastFocal = focal;
    _lastSpan = m.span;
    _lastAngle = m.angle;
  }

  // ---------------------------------------------------------------------------
  // Çizim
  // ---------------------------------------------------------------------------

  void _startDrawing(Offset point) {
    final p = _active;
    final base = p.isEraser ? Colors.black : _selectedColor;
    final alpha = math.max(0.05, _currentOpacity);

    _controller.beginStroke(
      Stroke(
        color: base.withValues(alpha: alpha),
        width: p.sizeAt(_currentSizeT),
        erase: p.isEraser,
        cap: p.cap,
        join: p.join,
        softness: p.softness,
        smoothing: p.smoothing,
      ),
      point,
    );
  }

  Future<void> _saveAndExit() async {
    if (_controller.activeStroke != null) _controller.commitStroke();
    final bytes = await _controller.exportPng(size: _canvasSize, pixelRatio: 2);
    if (bytes == null || !mounted) return;
    Navigator.pop<Uint8List>(context, bytes);
  }

  // ---------------------------------------------------------------------------
  // UI
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: LayoutBuilder(
        builder: (context, constraints) {
          _syncViewport(constraints.biggest);

          return Stack(
            children: [
              // 1) Yüzey + tuval
              Positioned.fill(
                child: Listener(
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: _onPointerDown,
                  onPointerMove: _onPointerMove,
                  onPointerUp: _onPointerUp,
                  onPointerCancel: _onPointerCancel,
                  child: ClipRect(
                    child: ColoredBox(
                      color: _kSurround,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Positioned(
                            left: 0,
                            top: 0,
                            width: _canvasSize.width,
                            height: _canvasSize.height,
                            child: ValueListenableBuilder<Matrix4>(
                              valueListenable: _view,
                              // Kağıt rengi ve kırpma painter içinde; ayrı
                              // DecoratedBox gerekmiyor.
                              child: RepaintBoundary(
                                child: CustomPaint(
                                  painter: DrawingPainter(_controller),
                                  size: _canvasSize,
                                ),
                              ),
                              builder: (context, matrix, child) =>
                                  Transform(transform: matrix, child: child),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // 2) Sol: geri + ayar çubuğu + geri al/yinele
              Positioned(
                left: 12,
                top: 0,
                bottom: 0,
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Align(
                      alignment: Alignment.topLeft,
                      child: _buildLeftColumn(),
                    ),
                  ),
                ),
              ),

              // 3) Sağ üst: araç çubuğu + palet / ayar paneli
              Positioned(
                top: 0,
                right: 48,
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        _buildTopBar(),
                        if (_panel == _Panel.palette) ...[
                          const SizedBox(height: 8),
                          _buildPalette(),
                        ],
                        if (_panel == _Panel.presets) ...[
                          const SizedBox(height: 8),
                          _buildPresetPanel(),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildLeftColumn() {
    return Column(
      children: [
        BuildBubbleButton(
          borderColor: Colors.transparent,
          diagonalMatrixY: 1.3,
          diagonalMatrixX: 1.3,
          blurSigmaY: 5,
          blurSigmaX: 5,
          callback: _saveAndExit,
          icon: Icon(HugeIconsStroke.arrowLeft01, color: Colors.white, size: 32),
          color: Colors.black.withValues(alpha: 0.85),
          targetH: 50,
          targetW: 50,
        ),
        const Spacer(flex: 2),
        Container(
          width: 45,
          padding: const EdgeInsets.symmetric(vertical: 2),
          decoration: BoxDecoration(
            color: _kBarColor,
            borderRadius: BorderRadius.circular(26),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(height: 8),
              // Kalınlık
              _VSlider(
                value: _currentSizeT,
                height: 130,
                onChanged: (v) => setState(() => _sizeByPreset[_active.id] = v),
              ),
              const SizedBox(height: 8),
              // Opaklık (silgide silme gücü)
              _VSlider(
                value: _currentOpacity,
                height: 130,
                onChanged: (v) =>
                    setState(() => _opacityByPreset[_active.id] = v),
              ),
            ],
          ),
        ),
        const Spacer(flex: 2),
        ListenableBuilder(
          listenable: _controller,
          builder: (context, _) => Container(
            decoration: BoxDecoration(
              color: _kBarColor,
              borderRadius: BorderRadius.circular(26),
            ),
            child: Column(
              children: [
                _BarIcon(
                  icon: HugeIconsStroke.undo03,
                  enabled: _controller.canUndo,
                  onTap: _controller.undo,
                ),
                _BarIcon(
                  icon: HugeIconsStroke.redo03,
                  enabled: _controller.canRedo,
                  onTap: _controller.redo,
                ),
                _BarIcon(icon: HugeIconsStroke.centerFocus, onTap: _resetView),
              ],
            ),
          ),
        ),
        const Spacer(flex: 1),
      ],
    );
  }

  Widget _buildTopBar() {
    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: _kBarColor,
        borderRadius: BorderRadius.circular(26),
      ),
      child: LayoutBuilder(
        builder: (context,constraints) {
          final isTablet = constraints.maxWidth >= kTabletBreakpoint;
          return isTablet ? Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _BarIcon(icon: HugeIconsStroke.arrowRight01, onTap: () {}),
              Container(
                width: 1,
                height: 24,
                margin: const EdgeInsets.symmetric(horizontal: 8),
                color: Colors.white24,
              ),
              _BarIcon(
                icon: HugeIconsStroke.pen01,
                selected: !_active.isEraser,
                onTap: () => _onToolTap(BrushType.draw),
              ),
              _BarIcon(
                icon: HugeIconsStroke.eraser,
                selected: _active.isEraser,
                onTap: () => _onToolTap(BrushType.erase),
              ),
              // Henüz bağlanmadı:
              _BarIcon(icon: HugeIconsStroke.lassoTool01, onTap: () {}),
              _BarIcon(icon: HugeIconsStroke.colorPicker, onTap: () {}),
              _BarIcon(icon: HugeIconsStroke.layer, onTap: () {}),
              GestureDetector(
                onTap: () => setState(() {
                  _panel = _panel == _Panel.palette ? _Panel.none : _Panel.palette;
                }),
                child: Container(
                  width: 32,
                  height: 32,
                  margin: const EdgeInsets.only(left: 6),
                  decoration: BoxDecoration(
                    color: _selectedColor,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white38, width: 1.5),
                  ),
                ),
              ),
            ],
          ): Column();
        }
      ),
    );
  }

  Widget _buildPalette() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: _kBarColor,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final c in _colors)
            GestureDetector(
              onTap: () => _onColorTap(c),
              child: Container(
                width: 30,
                height: 30,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  color: c,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: _selectedColor == c ? _kAccent : Colors.white24,
                    width: _selectedColor == c ? 2.5 : 1,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Aktif türün (kalem ya da silgi) ayarlarını yatay listeler.
  Widget _buildPresetPanel() {
    final items = _presets.where((p) => p.type == _active.type).toList();
    final maxWidth = math.max(160.0, math.min(440.0, _viewportSize.width - 96));

    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: _kBarColor,
          borderRadius: BorderRadius.circular(26),
        ),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final p in items)
                _PresetChip(
                  preset: p,
                  selected: p.id == _active.id,
                  onTap: () => setState(() => _activate(p)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// Küçük bileşenler
// =============================================================================

class _BarIcon extends StatelessWidget {
  const _BarIcon({
    this.icon,
    this.child,
    required this.onTap,
    this.enabled = true,
    this.selected = false,
  });

  final IconData? icon;
  final Widget? child;
  final VoidCallback onTap;
  final bool enabled;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: enabled ? onTap : null,
      child: SizedBox(
        width: 44,
        height: 44,
        child: Center(
          child:
          child ??
              Icon(
                icon,
                size: 24,
                color: !enabled
                    ? Colors.white30
                    : (selected ? _kAccent : Colors.white),
              ),
        ),
      ),
    );
  }
}

class _PresetChip extends StatelessWidget {
  const _PresetChip({
    required this.preset,
    required this.selected,
    required this.onTap,
  });

  final BrushPreset preset;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 3),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? _kAccent.withValues(alpha: 0.18) : Colors.white10,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? _kAccent : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              _iconFor(preset.icon),
              size: 20,
              color: selected ? _kAccent : Colors.white,
            ),
            const SizedBox(width: 6),
            Text(
              preset.name,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w500,
                decoration: TextDecoration.none,
              ),
            ),
          ],
        ),
      ),
    );
  }
}


class _VSlider extends StatefulWidget {
  const _VSlider({
    required this.value,
    required this.onChanged,
    required this.height,
    this.thumbSize = 30,
  });

  final double value;
  final ValueChanged<double> onChanged;
  final double height;
  final double thumbSize;

  @override
  State<_VSlider> createState() => _VSliderState();
}

class _VSliderState extends State<_VSlider> {
  bool _dragging = false;

  double get _usableHeight => widget.height - widget.thumbSize;

  double get _top =>
      (1 - widget.value.clamp(0.0, 1.0)) * _usableHeight;

  void _update(double dy) {
    final value = 1 -
        ((dy - widget.thumbSize / 2) / _usableHeight);

    widget.onChanged(value.clamp(0.0, 1.0));
  }

  @override
  Widget build(BuildContext context) {
    final thumb = widget.thumbSize;
    final top = _top;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,

      onTapDown: (d) {
        _update(d.localPosition.dy);
      },

      onVerticalDragStart: (d) {
        setState(() => _dragging = true);
        _update(d.localPosition.dy);
      },

      onVerticalDragUpdate: (d) {
        _update(d.localPosition.dy);
      },

      onVerticalDragEnd: (_) {
        setState(() => _dragging = false);
      },

      onVerticalDragCancel: () {
        setState(() => _dragging = false);
      },

      child: SizedBox(
        width: 44,
        height: widget.height,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // Glass track
            Positioned(
              left: 15,
              right: 15,
              top: thumb / 2,
              bottom: thumb / 2,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: BackdropFilter(
                  filter: ImageFilter.blur(
                    sigmaX: 10,
                    sigmaY: 10,
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.10),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.white.withOpacity(0.20),
                        width: 0.7,
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // Active glass track
            Positioned(
              left: 15,
              right: 15,
              top: top + thumb / 2,
              height: _usableHeight * (1 - widget.value),
              child: const SizedBox(),
            ),

            // Liquid glass thumb
            AnimatedPositioned(
              duration: _dragging
                  ? Duration.zero
                  : const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              top: top,
              left: (44 - thumb) / 2,
              child: AnimatedScale(
                scale: _dragging ? 1.12 : 1.0,
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutBack,
                child: Container(
                  width: thumb,
                  height: thumb,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(100),
                    border: GradientBoxBorder(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Colors.white.withOpacity(0.95),
                          Colors.white.withOpacity(0.25),
                          Colors.white.withOpacity(0.55),
                        ],
                      ),
                      width: 1.2,
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(100),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(
                        sigmaX: 12,
                        sigmaY: 12,
                      ),
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.38),
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Colors.white.withOpacity(0.65),
                              Colors.white.withOpacity(0.12),
                            ],
                          ),
                        ),
                        child: Center(
                          child: Container(
                            width: 5,
                            height: 5,
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.9),
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
