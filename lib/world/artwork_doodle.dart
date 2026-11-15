
import 'dart:math' as math;
import 'package:flutter/material.dart';

class ArtworkDoodle extends StatelessWidget {
  const ArtworkDoodle({super.key, required this.look});

  final int look;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _DoodlePainter(look),
    child: const SizedBox.expand(),
    isComplex: true,
  );
}

class _DoodlePainter extends CustomPainter {
  _DoodlePainter(this.look);

  final int look;

  static const _bg = [
    Color(0xFFFFE9D6),
    Color(0xFFE4F1FF),
    Color(0xFFE9F7E0),
    Color(0xFFFFF3C4),
    Color(0xFFF3E6FF),
  ];

  static const _petal = [
    Color(0xFFC8183C),
    Color(0xFFFF8FA3),
    Color(0xFFFFA94D),
    Color(0xFF9775FA),
    Color(0xFFFFFFFF),
  ];

  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..isAntiAlias = true
      ..filterQuality = FilterQuality.high;

    p.color = _bg[look % _bg.length];
    canvas.drawRect(Offset.zero & s, p);

    final cx = s.width / 2;
    final cy = s.height * 0.42;
    final r = s.shortestSide * 0.17;
    final n = 5 + (look >> 3) % 3;

    p
      ..color = const Color(0xFF4F9A4A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = s.shortestSide * 0.045
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(cx, cy),
      Offset(cx, s.height * 0.92),
      p,
    );

    p.style = PaintingStyle.fill;

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx + r * 0.9, s.height * 0.74),
        width: r * 1.3,
        height: r * 0.7,
      ),
      p,
    );

    p.color = _petal[(look >> 5) % _petal.length];

    for (var k = 0; k < n; k++) {
      final a = k * 2 * math.pi / n;
      canvas.drawCircle(
        Offset(
          cx + math.cos(a) * r * 1.15,
          cy + math.sin(a) * r * 1.15,
        ),
        r,
        p,
      );
    }

    p.color = const Color(0xFFFFD866);
    canvas.drawCircle(Offset(cx, cy), r * 0.9, p);
  }

  @override
  bool shouldRepaint(covariant _DoodlePainter old) =>
      old.look != look;
}
