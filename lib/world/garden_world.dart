import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'biome.dart';

class Letter {
  Letter({required this.from, required this.text, required this.at});
  final String from;
  final String text;
  final DateTime at;
}

class Artwork {
  Artwork({
    required this.id,
    required this.title,
    required this.artist,
    required this.biome,
    required this.slotX,
    required this.slotY,
    required this.look,
  });

  final String id;
  final String title;
  final String artist;
  final Biome biome;
  final int slotX;
  final int slotY;

  /// Şimdilik çizimin yerine geçen rastgele "doodle" tohumu.
  /// Gerçek uygulamada burası imageUrl olacak.
  final int look;

  final List<Letter> letters = [];

  /// Dünya koordinatında (tile cinsinden) çizimin merkezi.
  double get cx => slotX * GardenWorld.slotSize + GardenWorld.slotSize / 2;
  double get cy => slotY * GardenWorld.slotSize + GardenWorld.slotSize / 2;
}

/// Sonsuz, biyomlu dünya.
///
/// Fikir: dünya "seed"ten türeyen bir gürültü fonksiyonudur, yani sonsuzdur
/// ve hiçbir yerde saklanmaz (aynı seed = herkes için aynı harita).
/// "Genişleme" ise [frontier]dır: canlı/yerleştirilebilir alanın yarıçapı.
/// Çizimler sınıra yaklaşınca frontier büyür, sis çekilir, yeni alan açılır.
class GardenWorld extends ChangeNotifier {
  GardenWorld({this.seed = 20260});

  static const int slotSize = 5; // bir çizim 5x5 tile'lık slot kaplar
  static const double startFrontier = 24;
  static const double _margin = 3.5; // çizim sınırın bu kadar içine konur
  static const String _prefKey = 'garden_frontier';

  final int seed;

  /// Ekranda görünen (animasyonlu) yarıçap.
  double frontier = startFrontier;

  /// Ulaşılması gereken yarıçap.
  double targetFrontier = startFrontier;

  bool get growing => (targetFrontier - frontier).abs() > 0.01;

  final Map<int, Artwork> _slots = {};
  final Map<int, Uint8List> _chunks = {};
  final math.Random _rng = math.Random(7);
  SharedPreferences? _prefs;

  Iterable<Artwork> get artworks => _slots.values;

  // ---------------------------------------------------------------- hash/noise
  // Sadece + ve & kullanılır, değerler 2^53 altında kalır: Android ve web
  // aynı sonucu üretir (paylaşılan dünya için şart).
  static const int _m26 = 0x3FFFFFF;

  static int _mix(int h) {
    h &= _m26;
    h = ((h >> 13) ^ h) * 0x2C9277B;
    h &= _m26;
    h = ((h >> 13) ^ h) * 0x2C9277B;
    h &= _m26;
    return (h >> 13) ^ h;
  }

  /// (x, y, salt) -> [0, 1)
  static double hash01(int x, int y, int salt) =>
      _mix(x * 73856093 + y * 19349663 + salt * 83492791) / 67108864.0;

  double _vnoise(double x, double y, int salt) {
    final x0 = x.floor(), y0 = y.floor();
    final tx = x - x0, ty = y - y0;
    final sx = tx * tx * (3 - 2 * tx);
    final sy = ty * ty * (3 - 2 * ty);
    final a = hash01(x0, y0, salt);
    final b = hash01(x0 + 1, y0, salt);
    final c = hash01(x0, y0 + 1, salt);
    final d = hash01(x0 + 1, y0 + 1, salt);
    final top = a + (b - a) * sx;
    final bot = c + (d - c) * sx;
    return top + (bot - top) * sy;
  }

  double _fbm(double x, double y, int salt) {
    final n = _vnoise(x, y, salt) * 0.62 +
        _vnoise(x * 2.1 + 17.3, y * 2.1 - 9.1, salt + 101) * 0.26 +
        _vnoise(x * 4.3 - 3.7, y * 4.3 + 5.9, salt + 202) * 0.12;
    return ((n - 0.5) * 1.7 + 0.5).clamp(0.0, 1.0).toDouble();
  }

  Biome _computeBiome(int i, int j) {
    const f = 1 / 22.0; // biyom büyüklüğü: ~22 tile
    var t = _fbm(i * f, j * f, seed + 1); // sıcaklık
    var m = _fbm(i * f + 311.7, j * f - 97.3, seed + 2); // nem

    // Başlangıç çayırı: merkeze yakın yerleri yumuşakça çimene çek.
    // ~12 tile yarıçapa kadar tam çimen, 24'e kadar yumuşak geçiş.
    final d = math.sqrt((i * i + j * j).toDouble());
    final u = ((d - 12) / 12).clamp(0.0, 1.0).toDouble();
    final k = 1 - u * u * (3 - 2 * u);
    t += (0.5 - t) * k;
    m += (0.40 - m) * k;

    if (t < 0.30) return Biome.snow;
    if (t > 0.62 && m < 0.42) return Biome.arid;
    if (m > 0.66) return Biome.swamp;
    if (m > 0.50) return Biome.forest;
    return Biome.grass;
  }

  /// Chunk önbellekli biyom sorgusu (16x16'lık parçalar).
  Biome biomeAt(int i, int j) {
    final ci = i >> 4, cj = j >> 4;
    final key = (ci + 262144) * 524288 + (cj + 262144);
    var chunk = _chunks[key];
    if (chunk == null) {
      if (_chunks.length > 600) {
        for (final k in _chunks.keys.take(200).toList()) {
          _chunks.remove(k);
        }
      }
      chunk = Uint8List(256);
      final bx = ci << 4, by = cj << 4;
      for (var y = 0; y < 16; y++) {
        for (var x = 0; x < 16; x++) {
          chunk[y * 16 + x] = _computeBiome(bx + x, by + y).index;
        }
      }
      _chunks[key] = chunk;
    }
    return Biome.values[chunk[((j & 15) << 4) | (i & 15)]];
  }

  // -------------------------------------------------------------------- slots
  int _slotKey(int sx, int sy) => (sx + 100000) * 200003 + (sy + 100000);

  // Başlangıçtaki çiçek maskotun durduğu 4 slot boş kalır.
  bool _reserved(int sx, int sy) => sx >= -1 && sx <= 0 && sy >= -1 && sy <= 0;

  Artwork? artworkAtSlot(int sx, int sy) => _slots[_slotKey(sx, sy)];

  List<Artwork> nearby(Artwork a, {int slots = 2}) {
    final out = <Artwork>[];
    for (var dx = -slots; dx <= slots; dx++) {
      for (var dy = -slots; dy <= slots; dy++) {
        if (dx == 0 && dy == 0) continue;
        final o = _slots[_slotKey(a.slotX + dx, a.slotY + dy)];
        if (o != null) out.add(o);
      }
    }
    return out;
  }

  Iterable<(int, int)> _ring(int r) sync* {
    for (var sx = -r - 1; sx <= r; sx++) {
      yield (sx, -r - 1);
      yield (sx, r);
    }
    for (var sy = -r; sy <= r - 1; sy++) {
      yield (-r - 1, sy);
      yield (r, sy);
    }
  }

  /// Çizimi merkeze en yakın boş slota koyar. [biome] verilirse o biyomdaki
  /// en yakın boş slot seçilir. Revealed alanda yer kalmadıysa frontier
  /// büyür (= biyom genişler) ve arama tekrarlanır. Asla "dolu" demez.
  Artwork? allocate({
    required String title,
    required String artist,
    Biome? biome,
    bool animate = true,
  }) {
    Biome? want = biome;
    for (var attempt = 0; attempt < 160; attempt++) {
      if (attempt == 120) want = null; // çok nadir biyom: herhangi bir yer
      final limit = targetFrontier - _margin;
      for (var r = 0; (r + 0.5) * slotSize <= limit; r++) {
        final cands = <(int, int)>[];
        for (final (sx, sy) in _ring(r)) {
          if (_reserved(sx, sy) || _slots.containsKey(_slotKey(sx, sy))) continue;
          final cx = sx * slotSize + slotSize / 2;
          final cy = sy * slotSize + slotSize / 2;
          if (math.sqrt(cx * cx + cy * cy) > limit) continue;
          if (want != null && biomeAt(cx.floor(), cy.floor()) != want) continue;
          cands.add((sx, sy));
        }
        if (cands.isNotEmpty) {
          final (sx, sy) = cands[_rng.nextInt(cands.length)];
          final art = Artwork(
            id: 'a${_slots.length + 1}',
            title: title,
            artist: artist,
            biome: biomeAt(
              (sx * slotSize + slotSize ~/ 2),
              (sy * slotSize + slotSize ~/ 2),
            ),
            slotX: sx,
            slotY: sy,
            look: _rng.nextInt(1 << 20),
          );
          _slots[_slotKey(sx, sy)] = art;
          notifyListeners();
          unawaited(_persist());
          return art;
        }
      }
      expandBy(slotSize.toDouble(), animate: animate); // sınıra geldik: büyü
    }
    return null;
  }

  Artwork? addDemoArtwork(Biome biome) =>
      allocate(title: 'Yeni çizim', artist: 'Sen', biome: biome);

  // ----------------------------------------------------------------- frontier
  void expandBy(double d, {bool animate = true}) {
    targetFrontier += d;
    if (!animate) frontier = targetFrontier;
    notifyListeners();
  }

  /// Controller her karede çağırır; true dönerse hâlâ büyüyor.
  bool stepFrontier(double dt) {
    if (!growing) {
      frontier = targetFrontier;
      return false;
    }
    final k = 1 - math.exp(-2.5 * dt);
    frontier += (targetFrontier - frontier) * k;
    if ((targetFrontier - frontier).abs() < 0.02) frontier = targetFrontier;
    notifyListeners();
    return growing;
  }

  // --------------------------------------------------------------- yaşam döngüsü
  Future<void> init() async {
    try {
      _prefs = await SharedPreferences.getInstance();
    } catch (_) {}
    final saved = _prefs?.getDouble(_prefKey) ?? startFrontier;
    frontier = targetFrontier = math.max(saved, startFrontier);

    if (_slots.isEmpty) _seedDemo();
    frontier = targetFrontier; // demo çizimler "zaten vardı"

    expandBy(3); // bu açılışın büyümesi: animasyonla görünür
    await _persist();
  }

  Future<void> _persist() async {
    try {
      await _prefs?.setDouble(_prefKey, targetFrontier);
    } catch (_) {}
  }

  void _seedDemo() {
    const artists = [
      'Elif', 'Mert', 'Zeynep', 'Can', 'Defne', 'Ada',
      'Kerem', 'Ece', 'Deniz', 'Selin', 'Baran', 'Mina',
    ];
    const titles = [
      'Sabah çiğ', 'Mor lavanta', 'Küçük kaktüs', 'Kar çiçeği',
      'Bahçe kapısı', 'Saksı hayali', 'Yaprak yağmuru', 'Nilüfer',
      'Gece fesleğeni', 'Sera ışığı', 'Çay saati', 'Mantar köyü',
    ];
    for (var n = 0; n < titles.length; n++) {
      allocate(
        title: titles[n],
        artist: artists[n % artists.length],
        animate: false,
      );
    }
  }
}
