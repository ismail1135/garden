import 'dart:math' as math;
import 'dart:ui' show Offset, Size;

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

import 'garden_world.dart';

/// Kamera + hareket (kaydırma, yakınlaştırma, atma, uçarak gitme, sis açılışı).
/// Tek bir Ticker kullanır ve iş bitince kendini durdurur.
class GardenController extends ChangeNotifier {
  GardenController({required this.world, required TickerProvider vsync}) {
    _ticker = vsync.createTicker(_onTick);
    world.addListener(_onWorld);
  }

  final GardenWorld world;
  late final Ticker _ticker;

  static const double minTs = 7;
  static const double maxTs = 120;

  /// Ekran merkezinin dünya koordinatı (tile cinsinden) ve yakınlaştırma.
  double cx = 0, cy = 0, ts = 34;
  Size viewport = Size.zero;

  Offset _vel = Offset.zero; // px/sn
  Offset? _flyTo;
  Duration _last = Duration.zero;
  double _startTs = 34;
  Offset _anchor = Offset.zero;

  Offset screenToWorld(Offset p) => Offset(
        cx + (p.dx - viewport.width / 2) / ts,
        cy + (p.dy - viewport.height / 2) / ts,
      );

  Offset worldToScreen(double wx, double wy) => Offset(
        viewport.width / 2 + (wx - cx) * ts,
        viewport.height / 2 + (wy - cy) * ts,
      );

  // -------------------------------------------------------------- hareketler
  void onScaleStart(Offset localFocal) {
    _vel = Offset.zero;
    _flyTo = null;
    _startTs = ts;
    _anchor = screenToWorld(localFocal);
  }

  void onScaleUpdate(Offset localFocal, double scale) {
    ts = (_startTs * scale).clamp(minTs, maxTs).toDouble();
    cx = _anchor.dx - (localFocal.dx - viewport.width / 2) / ts;
    cy = _anchor.dy - (localFocal.dy - viewport.height / 2) / ts;
    notifyListeners();
  }

  void onScaleEnd(Offset velocityPxPerSec, int pointerCount) {
    if (pointerCount == 0 && velocityPxPerSec.distance > 250) {
      _vel = velocityPxPerSec;
      _ensureTicking();
    }
  }

  void flyTo(Offset world) {
    _flyTo = world;
    _vel = Offset.zero;
    _ensureTicking();
  }

  // ------------------------------------------------------------------ ticker
  void _onWorld() {
    if (world.growing) _ensureTicking();
  }

  void _ensureTicking() {
    if (!_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    }
  }

  void _onTick(Duration elapsed) {
    final dt = ((elapsed - _last).inMicroseconds / 1e6).clamp(0.0, 0.05).toDouble();
    _last = elapsed;
    var active = false;

    if (_vel != Offset.zero) {
      cx -= _vel.dx * dt / ts;
      cy -= _vel.dy * dt / ts;
      _vel = _vel * math.exp(-3.2 * dt);
      if (_vel.distance < 10) {
        _vel = Offset.zero;
      } else {
        active = true;
      }
    }

    final target = _flyTo;
    if (target != null) {
      final k = 1 - math.exp(-7 * dt);
      cx += (target.dx - cx) * k;
      cy += (target.dy - cy) * k;
      if ((Offset(cx, cy) - target).distance < 0.02) {
        cx = target.dx;
        cy = target.dy;
        _flyTo = null;
      } else {
        active = true;
      }
    }

    if (world.growing) {
      world.stepFrontier(dt);
      active = active || world.growing;
    }

    notifyListeners();
    if (!active) _ticker.stop();
  }

  @override
  void dispose() {
    world.removeListener(_onWorld);
    _ticker.dispose();
    super.dispose();
  }
}
