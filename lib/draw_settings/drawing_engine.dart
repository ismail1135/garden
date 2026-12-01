import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Kağıt rengi. Ekranda da PNG çıktısında da aynı.
const Color kPaperColor = Colors.white;

// =============================================================================
// Stroke
// =============================================================================

/// Bitmiş ya da çizilmekte olan tek bir çizgi.
///
/// Fırça ayarı değişse bile eski çizgiler bozulmasın diye çizim için gereken
/// her şey burada çözülmüş (resolved) halde saklanır.
class Stroke {
  Stroke({
    required this.color,
    required this.width,
    this.erase = false,
    this.cap = StrokeCap.round,
    this.join = StrokeJoin.round,
    this.softness = 0,
    this.smoothing = 0,
  });

  /// Silgide RGB önemsiz, sadece alfa (silme gücü) kullanılır.
  final Color color;
  final double width;
  final bool erase;
  final StrokeCap cap;
  final StrokeJoin join;
  final double softness;
  final double smoothing;

  final List<Offset> points = [];
  final Path _path = Path();
  bool _finished = false;

  Offset get last => points.last;

  /// Noktaları orta noktalardan geçen kuadratik eğrilerle birleştirir
  /// (çizgi kırık kırık değil yumuşak görünür). Path artımlı büyür; her karede
  /// baştan kurulmaz.
  void add(Offset p) {
    if (points.isEmpty) {
      points.add(p);
      _path.moveTo(p.dx, p.dy);
      return;
    }
    final prev = points.last;
    points.add(p);
    final mid = Offset((prev.dx + p.dx) / 2, (prev.dy + p.dy) / 2);
    if (points.length == 2) {
      _path.lineTo(mid.dx, mid.dy);
    } else {
      _path.quadraticBezierTo(prev.dx, prev.dy, mid.dx, mid.dy);
    }
  }

  void finish() {
    if (_finished) return;
    if (points.length >= 2) _path.lineTo(points.last.dx, points.last.dy);
    _finished = true;
  }

  /// Çizilmekte olan çizginin ucu (son orta nokta -> son nokta) geçici olarak eklenir.
  Path get path {
    if (_finished || points.length < 2) return _path;
    return Path.from(_path)..lineTo(points.last.dx, points.last.dy);
  }
}

// =============================================================================
// Controller
// =============================================================================

class DrawingController extends ChangeNotifier {
  final List<Stroke> _strokes = <Stroke>[];
  final List<Stroke> _redoStack = <Stroke>[];
  Stroke? _active;

  List<Stroke> get strokes => _strokes;
  Stroke? get activeStroke => _active;

  bool get canUndo => _active == null && _strokes.isNotEmpty;
  bool get canRedo => _active == null && _redoStack.isNotEmpty;

  void beginStroke(Stroke stroke, Offset point) {
    _active = stroke..add(point);
    notifyListeners();
  }

  void extendStroke(Offset raw) {
    final s = _active;
    if (s == null) return;
    final last = s.last;
    // smoothing: işaretçiyi geriden takip ederek titremeyi yumuşatır.
    final p = Offset.lerp(last, raw, 1 - s.smoothing)!;
    if ((p - last).distance < 0.25) return;
    s.add(p);
    notifyListeners();
  }

  /// Çizgiyi kalıcı yapar. Redo listesi ancak burada temizlenir; iptal edilen
  /// (cancel) bir çizgi redo'yu bozmaz.
  void commitStroke([Offset? end]) {
    final s = _active;
    if (s == null) return;
    if (end != null && (end - s.last).distance > 0.25) s.add(end);
    s.finish();
    _strokes.add(s);
    _redoStack.clear();
    _active = null;
    notifyListeners();
  }

  /// Çizgiyi hiç kaydetmeden atar (ikinci parmak çok erken geldiğinde vb.).
  void cancelStroke() {
    if (_active == null) return;
    _active = null;
    notifyListeners();
  }

  void undo() {
    if (!canUndo) return;
    _redoStack.add(_strokes.removeLast());
    notifyListeners();
  }

  void redo() {
    if (!canRedo) return;
    _strokes.add(_redoStack.removeLast());
    notifyListeners();
  }

  /// Widget ağacından bağımsız, ekrandaki yakınlaştırma/döndürmeden etkilenmeden
  /// PNG üretir.
  Future<Uint8List?> exportPng({
    required Size size,
    double pixelRatio = 2,
  }) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.scale(pixelRatio);
    DrawingPainter.paintDocument(canvas, size, _strokes);
    final picture = recorder.endRecording();
    final image = await picture.toImage(
      (size.width * pixelRatio).round(),
      (size.height * pixelRatio).round(),
    );
    picture.dispose();
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return data?.buffer.asUint8List();
  }
}

// =============================================================================
// Painter
// =============================================================================

class DrawingPainter extends CustomPainter {
  DrawingPainter(this.controller) : super(repaint: controller);

  final DrawingController controller;

  @override
  void paint(Canvas canvas, Size size) {
    paintDocument(
      canvas,
      size,
      controller.strokes,
      active: controller.activeStroke,
    );
  }

  /// Hem ekran hem PNG çıktısı bu tek fonksiyonu kullanır.
  static void paintDocument(
      Canvas canvas,
      Size size,
      List<Stroke> strokes, {
        Stroke? active,
      }) {
    final rect = Offset.zero & size;

    canvas.save();
    // Asıl düzeltme: tuval döndürüldüğünde bile her şey kağıdın sınırında kesilir.
    // saveLayer'ın bounds parametresi bir kırpma garantisi vermez; döndürülmüş
    // durumda eksen hizalı kutu olarak davranıp çizginin kağıttan taşmasına
    // yol açabilir. Bu yüzden açık bir clipRect kullanıyoruz.
    canvas.clipRect(rect);
    canvas.drawRect(rect, Paint()..color = kPaperColor);

    // Silgi sadece çizgi katmanını deler; kağıt rengi altta kalır.
    canvas.saveLayer(rect, Paint());
    for (final s in strokes) {
      _paintStroke(canvas, s);
    }
    if (active != null) _paintStroke(canvas, active);
    canvas.restore(); // saveLayer

    canvas.restore(); // clip
  }

  static void _paintStroke(Canvas canvas, Stroke s) {
    final paint = Paint()
      ..color = s.color
      ..style = PaintingStyle.stroke
      ..strokeWidth = s.width
      ..strokeCap = s.cap
      ..strokeJoin = s.join
      ..isAntiAlias = true
    // dstOut: alfa değeri kadar siler (alfa 1 = tam sil). BlendMode.clear
    // alfayı yok sayardı, silgi gücü ayarlanamazdı.
      ..blendMode = s.erase ? BlendMode.dstOut : BlendMode.srcOver;

    final sigma = s.softness * s.width * 0.5;
    if (sigma >= 0.3) {
      paint.maskFilter = MaskFilter.blur(BlurStyle.normal, sigma);
    }

    if (s.points.length == 1) {
      paint.style = PaintingStyle.fill;
      final c = s.points.first;
      if (s.cap == StrokeCap.square) {
        canvas.drawRect(
          Rect.fromCenter(center: c, width: s.width, height: s.width),
          paint,
        );
      } else {
        canvas.drawCircle(c, s.width / 2, paint);
      }
      return;
    }
    canvas.drawPath(s.path, paint);
  }

  @override
  bool shouldRepaint(covariant DrawingPainter oldDelegate) =>
      oldDelegate.controller != controller;
}