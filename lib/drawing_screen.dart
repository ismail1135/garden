import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:garden/ui/bubble_buttons.dart';
import 'package:hugeicons_pro/hugeicons.dart';

enum _Tool { brush, pen, eraser, marker }

class DrawingScreen extends StatefulWidget {
  const DrawingScreen({super.key});

  @override
  State<DrawingScreen> createState() => _DrawingScreenState();
}

class _DrawingScreenState extends State<DrawingScreen> {
  static const Size _canvasSize = Size(1000, 1000);
  static const double _minScale = 0.2;
  static const double _maxScale = 10;

  static const Color _barColor = Color(0xFF1C1C1E);
  static const Color _accent = Color(0xFF4C8DFF);

  final GlobalKey _canvasKey = GlobalKey();
  final List<_Stroke> _strokes = [];
  final List<_Stroke> _redoStack = [];

  _Tool _tool = _Tool.brush;
  Color _selectedColor = Colors.black;
  double _sizeValue = 0.12; // 0..1
  double _opacityValue = 1; // 0..1
  bool _showPalette = false;

  double get _brushSize => 1 + _sizeValue * 39;

  // Görünüm dönüşümü
  Matrix4 _matrix = Matrix4.identity();
  Size _viewportSize = Size.zero;
  bool _fitted = false;

  // Pointer takibi
  final Map<int, Offset> _pointers = {};
  int? _drawingPointer;
  Offset? _lastFocal;
  double? _lastSpan;
  double? _lastAngle;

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

  // ---------------------------------------------------------------------------
  // Koordinat dönüşümü
  // ---------------------------------------------------------------------------

  Offset _toCanvas(Offset p) {
    final inv = Matrix4.tryInvert(_matrix) ?? Matrix4.identity();
    return MatrixUtils.transformPoint(inv, p);
  }

  void _fitToViewport() {
    final vw = _viewportSize.width;
    final vh = _viewportSize.height;
    final s = math.min(vw / _canvasSize.width, vh / _canvasSize.height) * 0.9;
    final tx = (vw - _canvasSize.width * s) / 2;
    final ty = (vh - _canvasSize.height * s) / 2;
    _matrix =
        Matrix4.translationValues(tx, ty, 0) * Matrix4.diagonal3Values(s, s, 1);
  }

  // ---------------------------------------------------------------------------
  // Pointer olayları
  // ---------------------------------------------------------------------------

  void _onPointerDown(PointerDownEvent e) {
    if (_showPalette) setState(() => _showPalette = false);
    _pointers[e.pointer] = e.localPosition;

    if (_pointers.length == 1) {
      _drawingPointer = e.pointer;
      _startDrawing(_toCanvas(e.localPosition));
    } else {
      if (_drawingPointer != null) {
        _drawingPointer = null;
        setState(() => _strokes.removeLast());
      }
      _resetTransformReference();
    }
  }

  void _onPointerMove(PointerMoveEvent e) {
    if (!_pointers.containsKey(e.pointer)) return;
    _pointers[e.pointer] = e.localPosition;

    if (_drawingPointer == e.pointer) {
      _continueDrawing(_toCanvas(e.localPosition));
      return;
    }
    if (_drawingPointer != null) return;
    _updateTransform();
  }

  void _onPointerUp(PointerEvent e) {
    _pointers.remove(e.pointer);
    if (_drawingPointer == e.pointer) {
      _drawingPointer = null;
    } else if (_pointers.isNotEmpty) {
      _resetTransformReference();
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
    if (_pointers.isEmpty || _lastFocal == null) return;
    final m = _metrics();

    var scaleDelta = 1.0;
    var rotDelta = 0.0;

    if (m.span != null && _lastSpan != null && _lastSpan! > 0) {
      scaleDelta = m.span! / _lastSpan!;
    }
    if (m.angle != null && _lastAngle != null) {
      rotDelta = m.angle! - _lastAngle!;
      if (rotDelta > math.pi) rotDelta -= 2 * math.pi;
      if (rotDelta < -math.pi) rotDelta += 2 * math.pi;
    }

    final newScale = _matrix.getMaxScaleOnAxis() * scaleDelta;
    if (newScale < _minScale || newScale > _maxScale) scaleDelta = 1.0;

    final last = _lastFocal!;
    final focal = m.focal;

    final delta =
        Matrix4.translationValues(focal.dx, focal.dy, 0) *
        Matrix4.rotationZ(rotDelta) *
        Matrix4.diagonal3Values(scaleDelta, scaleDelta, 1) *
        Matrix4.translationValues(-last.dx, -last.dy, 0);

    setState(() => _matrix = delta * _matrix);

    _lastFocal = focal;
    _lastSpan = m.span;
    _lastAngle = m.angle;
  }

  // ---------------------------------------------------------------------------
  // Çizim
  // ---------------------------------------------------------------------------

  void _startDrawing(Offset point) {
    final isEraser = _tool == _Tool.eraser;
    final width = switch (_tool) {
      _Tool.pen => math.max(1.0, _brushSize * 0.5),
      _ => _brushSize,
    };

    setState(() {
      _redoStack.clear();
      _strokes.add(
        _Stroke(
          points: [point],
          color: _selectedColor.withValues(alpha: _opacityValue),
          width: width,
          erase: isEraser,
          cap: _tool == _Tool.marker ? StrokeCap.square : StrokeCap.round,
        ),
      );
    });
  }

  void _continueDrawing(Offset point) {
    if (_strokes.isEmpty) return;
    setState(() => _strokes.last.points.add(point));
  }

  void _undo() {
    if (_strokes.isEmpty) return;
    setState(() => _redoStack.add(_strokes.removeLast()));
  }

  void _redo() {
    if (_redoStack.isEmpty) return;
    setState(() => _strokes.add(_redoStack.removeLast()));
  }

  void _resetView() => setState(_fitToViewport);

  Future<void> _saveAndExit() async {
    final boundary =
        _canvasKey.currentContext!.findRenderObject() as RenderRepaintBoundary;

    final image = await boundary.toImage(pixelRatio: 2);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();

    if (data == null || !mounted) return;
    Navigator.pop<Uint8List>(context, data.buffer.asUint8List());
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
          _viewportSize = constraints.biggest;
          if (!_fitted) {
            _fitToViewport();
            _fitted = true;
          }

          return Stack(
            children: [
              // 1) Yüzey + tuval
              Positioned.fill(
                child: Listener(
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: _onPointerDown,
                  onPointerMove: _onPointerMove,
                  onPointerUp: _onPointerUp,
                  onPointerCancel: _onPointerUp,
                  child: ClipRect(
                    child: ColoredBox(
                      color: Colors.black.withOpacity(0.7),
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Positioned(
                            left: 0,
                            top: 0,
                            width: _canvasSize.width,
                            height: _canvasSize.height,
                            child: Transform(
                              transform: _matrix,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: Colors.white
                                ),
                                child: RepaintBoundary(
                                  key: _canvasKey,
                                  child: CustomPaint(
                                    painter: _DrawingPainter(_strokes),
                                    size: _canvasSize,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // 2) Sol: geri + araç çubuğu + önizleme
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

              // 3) Sağ üst: işlem çubuğu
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
                        if (_showPalette) ...[
                          const SizedBox(height: 8),
                          _buildPalette(),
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
          icon: Icon(HugeIconsStroke.arrowLeft01,color: Colors.white, size: 32,),
          color: Colors.black.withOpacity(0.85),
          targetH: 50,
          targetW: 50,
        ),
        Spacer(flex: 2,),
        Container(
          width: 52,
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: _barColor,
            borderRadius: BorderRadius.circular(26),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              _VSlider(
                value: _sizeValue,
                height: 130,
                onChanged: (v) => setState(() => _sizeValue = v),
              ),
              const SizedBox(height: 16),
              _VSlider(
                value: _opacityValue,
                height: 130,
                onChanged: (v) => setState(() => _opacityValue = v),
              ),
              const SizedBox(height: 4),
            ],
          ),
        ),
        Spacer(flex: 2,),
        Container(decoration: BoxDecoration(
          color: _barColor,
          borderRadius: BorderRadius.circular(26),
        ),child: Column(children: [
          _BarIcon(icon: HugeIconsStroke.undo03 ,onTap: (){_undo();}),
          _BarIcon(icon: HugeIconsStroke.redo03 ,onTap: (){_redo();}),
          _BarIcon(icon: HugeIconsStroke.centerFocus ,onTap: (){}),
        ],),),
        Spacer(flex: 1,)
      ],
    );
  }

  Widget _buildTopBar() {
    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: _barColor,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _BarIcon(icon: HugeIconsStroke.arrowRight01,onTap: (){}),
          Container(
            width: 1,
            height: 24,
            margin: const EdgeInsets.symmetric(horizontal: 8),
            color: Colors.white24,
          ),
          _BarIcon(icon: HugeIconsStroke.pen01, onTap: () {}),
          _BarIcon(icon: HugeIconsStroke.eraser, onTap: () {}),
          _BarIcon(icon: HugeIconsStroke.lassoTool01, onTap: () {}),
          _BarIcon(icon: HugeIconsStroke.colorPicker, onTap: () {}),
          _BarIcon(icon: HugeIconsStroke.layer, onTap: () {}),
          GestureDetector(
            onTap: () => setState(() => _showPalette = !_showPalette),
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
      ),
    );
  }

  Widget _buildPalette() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: _barColor,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final c in _colors)
            GestureDetector(
              onTap: () => setState(() {
                _selectedColor = c;
                _showPalette = false;
                if (_tool == _Tool.eraser) _tool = _Tool.brush;
              }),
              child: Container(
                width: 30,
                height: 30,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  color: c,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: _selectedColor == c ? _accent : Colors.white24,
                    width: _selectedColor == c ? 2.5 : 1,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// =============================================================================
// Küçük bileşenler
// =============================================================================

class _CircleButton extends StatelessWidget {
  const _CircleButton({
    required this.child,
    required this.onTap,
    this.onLongPress,
  });

  final Widget child;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Container(
        width: 52,
        height: 52,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: Color(0xFF1C1C1E),
          shape: BoxShape.circle,
        ),
        child: child,
      ),
    );
  }
}

class _ToolIcon extends StatelessWidget {
  const _ToolIcon({
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        width: 52,
        height: 48,
        child: Icon(
          icon,
          size: 24,
          color: selected ? const Color(0xFF4C8DFF) : Colors.white,
        ),
      ),
    );
  }
}

class _BarIcon extends StatelessWidget {
  const _BarIcon({
    this.icon,
    this.child,
    required this.onTap,
    this.enabled = true,
  });

  final IconData? icon;
  final Widget? child;
  final VoidCallback onTap;
  final bool enabled;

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
                color: enabled ? Colors.white : Colors.white30,
              ),
        ),
      ),
    );
  }
}

class _DashedCircleIcon extends StatelessWidget {
  const _DashedCircleIcon();

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: const Size(24, 24), painter: _DashedCirclePainter());
}

class _DashedCirclePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    final rect = Offset.zero & size;
    const dashes = 14;
    const sweep = 2 * math.pi / dashes;
    for (var i = 0; i < dashes; i++) {
      canvas.drawArc(rect.deflate(1.5), i * sweep, sweep * 0.55, false, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Koyu hap şeklinde dikey slider. value: 0..1 (yukarı = 1).
class _VSlider extends StatelessWidget {
  const _VSlider({
    required this.value,
    required this.onChanged,
    required this.height,
  });

  final double value;
  final ValueChanged<double> onChanged;
  final double height;

  static const double _thumb = 36;

  void _update(double dy) {
    final usable = height - _thumb;
    final v = 1 - ((dy - _thumb / 2) / usable);
    onChanged(v.clamp(0.0, 1.0));
  }

  @override
  Widget build(BuildContext context) {
    final top = (1 - value) * (height - _thumb);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (d) => _update(d.localPosition.dy),
      onVerticalDragStart: (d) => _update(d.localPosition.dy),
      onVerticalDragUpdate: (d) => _update(d.localPosition.dy),
      child: SizedBox(
        width: 40,
        height: height,
        child: Stack(
          children: [
            Positioned(
              left: 6,
              right: 6,
              top: _thumb / 2,
              bottom: 0,
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF414245),
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            Positioned(
              left: 2,
              top: top,
              child: Container(
                width: _thumb,
                height: _thumb,
                decoration: const BoxDecoration(
                  color: Color(0xFFDDDDDD),
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// Çizim modeli
// =============================================================================

class _Stroke {
  _Stroke({
    required this.points,
    required this.color,
    required this.width,
    this.erase = false,
    this.cap = StrokeCap.round,
  });

  final List<Offset> points;
  final Color color;
  final double width;
  final bool erase;
  final StrokeCap cap;
}

class _DrawingPainter extends CustomPainter {
  _DrawingPainter(this.strokes);

  final List<_Stroke> strokes;

  @override
  void paint(Canvas canvas, Size size) {
    // Silgi BlendMode.clear ile çalışsın diye çizgiler ayrı bir katmanda.
    canvas.saveLayer(Offset.zero & size, Paint());

    for (final stroke in strokes) {
      final paint = Paint()
        ..color = stroke.erase ? Colors.black : stroke.color
        ..strokeWidth = stroke.width
        ..strokeCap = stroke.cap
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke
        ..isAntiAlias = true
        ..blendMode = stroke.erase ? BlendMode.clear : BlendMode.srcOver;

      if (stroke.points.length == 1) {
        canvas.drawCircle(
          stroke.points.first,
          stroke.width / 2,
          paint..style = PaintingStyle.fill,
        );
        continue;
      }

      final path = Path()
        ..moveTo(stroke.points.first.dx, stroke.points.first.dy);
      for (var i = 1; i < stroke.points.length; i++) {
        path.lineTo(stroke.points[i].dx, stroke.points[i].dy);
      }
      canvas.drawPath(path, paint);
    }

    canvas.restore();

    // Beyaz zemin çizgilerin arkasına eklenir (PNG'ye de dahil olur).
    canvas.drawColor(Colors.white, BlendMode.dstOver);
  }

  @override
  bool shouldRepaint(covariant _DrawingPainter oldDelegate) => true;
}
