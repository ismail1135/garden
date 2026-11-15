
import 'dart:typed_data';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:garden/settings.dart';
import 'package:garden/ui/bubble_buttons.dart';
import 'package:garden/world/artwork_sheet.dart';
import 'package:garden/world/biome.dart';
import 'package:garden/world/garden_controller.dart';
import 'package:garden/world/garden_world.dart';
import 'package:garden/world/world_view.dart';
import 'package:hugeicons_pro/hugeicons.dart';

import 'drawing_screen.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with SingleTickerProviderStateMixin {
  late final GardenWorld _world = GardenWorld();
  late final GardenController _ctrl =
      GardenController(world: _world, vsync: this);
  int _biomeCursor = 0;

  @override
  void initState() {
    super.initState();
    _world.init();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _world.dispose();
    super.dispose();
  }

  void _openArtwork(Artwork art) {
    showArtworkSheet(context, art: art, nearby: _world.nearby(art));
  }

  Future<void> _openDrawingEditor() async {
    final drawing = await Navigator.push<Uint8List>(
      context,
      MaterialPageRoute(
        builder: (_) => const DrawingScreen(),
      ),
    );

    if (!mounted || drawing == null) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Çizimin hazır!'),
      ),
    );

    // Sonraki aşamada PNG'yi Artwork modeline kaydedeceğiz.
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      backgroundColor: const Color(0xFFFBF6EA),
      body: Stack(
        children: [
          Positioned.fill(
            child: WorldView(controller: _ctrl, onArtworkTap: _openArtwork),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 32 + bottomInset,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Hero(
                  tag: "pfp_image",
                  child: BuildBubbleButton(
                    targetH: 64,
                    targetW: 64,
                    callback: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => Settings()),
                      );
                    },
                    decorationImage: NetworkImage(
                      "https://i.pinimg.com/736x/9a/35/a0/9a35a03f47f5ffa629b5e91130c75ecd.jpg",
                    ),
                    icon: SizedBox(),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.75),
                    borderRadius: BorderRadius.circular(100),
                  ),
                  child: Row(
                    spacing: 10,
                    children: [
                      Icon(HugeIconsStroke.scanImage),
                      Text("Burayı kaydet"),
                    ],
                  ),
                ),
                BuildBubbleButton(
                  targetH: 64,
                  targetW: 64,
                  color: CupertinoColors.tertiarySystemFill,
                  callback: _openDrawingEditor,
                  icon: Icon(HugeIconsStroke.add01, size: 28),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
