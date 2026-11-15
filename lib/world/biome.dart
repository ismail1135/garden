
import 'package:flutter/material.dart';

enum Biome { snow, grass, forest, arid, swamp }

extension BiomeLabel on Biome {
  String get label => switch (this) {
    Biome.snow => 'Karlı',
    Biome.grass => 'Çimen',
    Biome.forest => 'Orman',
    Biome.arid => 'Kurak',
    Biome.swamp => 'Bataklık',
  };
}

/// Flat biyom renkleri.
extension BiomePalette on Biome {
  Color get base => switch (this) {
    Biome.snow => const Color(0xFFEFF6FB),
    Biome.grass => const Color(0xFFBDE38F),
    Biome.forest => const Color(0xFF93D07F),
    Biome.arid => const Color(0xFFF4D79F),
    Biome.swamp => const Color(0xFF9CC9A8),
  };
}
