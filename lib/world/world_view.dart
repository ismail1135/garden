import 'package:flutter/material.dart';

import 'artwork_doodle.dart';
import 'garden_controller.dart';
import 'garden_world.dart';
import 'terrain_painter.dart';

/// Sonsuz harita: zemin CustomPainter ile, çizimler ve maskot widget olarak.
class WorldView extends StatelessWidget {
  const WorldView({
    super.key,
    required this.controller,
    required this.onArtworkTap,
  });

  final GardenController controller;
  final void Function(Artwork art) onArtworkTap;

  @override
  Widget build(BuildContext context) {
    final world = controller.world;
    return LayoutBuilder(
      builder: (context, box) {
        controller.viewport = Size(box.maxWidth, box.maxHeight);
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onScaleStart: (d) => controller.onScaleStart(d.localFocalPoint),
          onScaleUpdate: (d) => controller.onScaleUpdate(d.localFocalPoint, d.scale),
          onScaleEnd: (d) =>
              controller.onScaleEnd(d.velocity.pixelsPerSecond, d.pointerCount),
          child: Stack(
            children: [
              Positioned.fill(
                child: RepaintBoundary(
                  child: CustomPaint(painter: TerrainPainter(controller, world)),
                ),
              ),
              Positioned.fill(
                child: AnimatedBuilder(
                  animation: Listenable.merge([controller, world]),
                  builder: (context, _) => _buildOverlay(),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildOverlay() {
    final c = controller;
    final world = c.world;
    final ts = c.ts;
    final w = c.viewport.width, h = c.viewport.height;
    final left = c.cx - w / 2 / ts, right = c.cx + w / 2 / ts;
    final top = c.cy - h / 2 / ts, bottom = c.cy + h / 2 / ts;
    const s = GardenWorld.slotSize;

    final children = <Widget>[];

    // Maskot: (0,0) noktasında, başlangıç çayırının ortasında.
    final mSize = ts * 3.0;
    final m = c.worldToScreen(0, 0);
    if (m.dx > -mSize && m.dx < w + mSize && m.dy > -mSize && m.dy < h + mSize) {
      children.add(Positioned(
        key: const ValueKey('mascot'),
        left: m.dx - mSize / 2,
        top: m.dy - mSize / 2,
        width: mSize,
        height: mSize,
        child: IgnorePointer(child: MascotFlower(size: mSize)),
      ));
    }

    final artSize = ts * 3.4;
    for (var sx = (left / s).floor() - 1; sx <= (right / s).ceil() + 1; sx++) {
      for (var sy = (top / s).floor() - 1; sy <= (bottom / s).ceil() + 1; sy++) {
        final art = world.artworkAtSlot(sx, sy);
        if (art == null) continue;
        final p = c.worldToScreen(art.cx, art.cy);
        children.add(Positioned(
          key: ValueKey(art.id),
          left: p.dx - artSize / 2,
          top: p.dy - artSize / 2,
          width: artSize,
          height: artSize,
          child: ArtworkTile(art: art, size: artSize, onTap: () => onArtworkTap(art)),
        ));
      }
    }
    return Stack(children: children);
  }
}

/// Haritadaki çerçeveli çizim.
class ArtworkTile extends StatelessWidget {
  const ArtworkTile({
    super.key,
    required this.art,
    required this.size,
    required this.onTap,
  });

  final Artwork art;
  final double size;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(size * 0.14);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: radius,
          boxShadow: const [
            BoxShadow(color: Color(0x33000000), blurRadius: 10, offset: Offset(0, 4)),
          ],
        ),
        padding: EdgeInsets.all(size * 0.05),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(size * 0.10),
          child: ArtworkDoodle(look: art.look),
        ),
      ),
    );
  }
}

/// Zıplayıp sallanan maskot çiçek.
class MascotFlower extends StatefulWidget {
  const MascotFlower({super.key, required this.size});
  final double size;

  @override
  State<MascotFlower> createState() => _MascotFlowerState();
}

class _MascotFlowerState extends State<MascotFlower>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1700),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      child: Image.asset(
        'assets/images/flower_bae.png',
        width: widget.size,
        height: widget.size,
        filterQuality: FilterQuality.medium,
      ),
      builder: (context, child) {
        final t = Curves.easeInOut.transform(_c.value);
        return Transform.translate(
          offset: Offset(0, 3 - 6 * t),
          child: Transform.rotate(angle: (t - 0.5) * 0.12, child: child),
        );
      },
    );
  }
}
