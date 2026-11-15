
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'biome.dart';
import 'garden_controller.dart';
import 'garden_world.dart';

/// Flat, sade ve pastel biyom yüzeyleri.
class TerrainPainter extends CustomPainter {
  TerrainPainter(this.c, this.world)
      : super(repaint: Listenable.merge([c, world]));

  final GardenController c;
  final GardenWorld world;

  static const double mistMax = 0.62;
  static const Color mist = Color(0xFFFBF6EA);

  final Paint _paint = Paint()..style = PaintingStyle.fill;

  @override
  void paint(Canvas canvas, Size size) {
    final ts = c.ts;

    final left = c.cx - size.width / 2 / ts;
    final top = c.cy - size.height / 2 / ts;

    final i0 = left.floor();
    final j0 = top.floor();
    final i1 = (left + size.width / ts).ceil();
    final j1 = (top + size.height / ts).ceil();

    // 1. Sadece biyom yüzeyleri.
    // Her biyom tek ve düz renkten oluşur.
    _paint.isAntiAlias = false;

    for (var j = j0; j <= j1; j++) {
      for (var i = i0; i <= i1; i++) {
        final sx = (i - left) * ts;
        final sy = (j - top) * ts;

        _paint.color = world.biomeAt(i, j).base;

        canvas.drawRect(
          Rect.fromLTWH(sx, sy, ts + 0.7, ts + 0.7),
          _paint,
        );
      }
    }

    // 2. Keşfedilmemiş alan için yumuşak sis.
    // Sis de kare kare değil, dairesel ve pürüzsüzdür.
    final fr = world.frontier;
    final center = c.worldToScreen(0, 0);

    final outerRadius = math.max(0.001, fr + 1) * ts;
    final innerRadius =
    (math.max(0.0, fr - 2) / (fr + 1).clamp(0.001, double.infinity))
        .clamp(0.0, 1.0);

    _paint
      ..isAntiAlias = true
      ..shader = RadialGradient(
        colors: [
          mist.withValues(alpha: 0),
          mist.withValues(alpha: 0),
          mist.withValues(alpha: mistMax),
        ],
        stops: [0, innerRadius, 1],
      ).createShader(
        Rect.fromCircle(center: center, radius: outerRadius),
      );

    canvas.drawRect(
      Offset.zero & size,
      _paint,
    );

    _paint.shader = null;
  }

  @override
  bool shouldRepaint(covariant TerrainPainter old) {
    return old.c != c || old.world != world;
  }
}
