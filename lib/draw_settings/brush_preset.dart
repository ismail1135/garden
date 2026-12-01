import 'dart:math' as math;
import 'dart:ui' show StrokeCap, StrokeJoin;

/// Fırçanın yaptığı iş: çizer ya da siler.
enum BrushType { draw, erase }

/// Tek bir kalem ya da silgi ayarı.
///
/// Diskte her ayar ayrı bir `.json` dosyası olarak durur:
///
/// ```json
/// {
///   "version": 1,
///   "id": "pen",
///   "name": "Kalem",
///   "type": "draw",            // "draw" | "erase"
///   "icon": "pen",             // ekrandaki ikon eşlemesi (_iconFor)
///   "minSize": 1,
///   "maxSize": 20,
///   "defaultSize": 3,
///   "defaultOpacity": 1.0,
///   "cap": "round",            // "round" | "square" | "butt"
///   "join": "round",           // "round" | "bevel" | "miter"
///   "smoothing": 0.35,         // 0..0.9  (elin titremesini yumuşatır)
///   "softness": 0.0            // 0..1    (kenar bulanıklığı)
/// }
/// ```
///
/// Bilinmeyen alanlar `extra` içinde saklanır ve geri yazılırken korunur;
/// böylece ileride ekleyeceğin yeni özellikler (doku, aralık, basınç vb.)
/// eski dosyaları bozmaz.
class BrushPreset {
  const BrushPreset({
    required this.id,
    required this.name,
    this.type = BrushType.draw,
    this.icon = 'pen',
    this.minSize = 1,
    this.maxSize = 40,
    this.defaultSize = 8,
    this.defaultOpacity = 1,
    this.cap = StrokeCap.round,
    this.join = StrokeJoin.round,
    this.smoothing = 0,
    this.softness = 0,
    this.extra = const {},
  });

  static const int schemaVersion = 1;

  final String id;
  final String name;
  final BrushType type;
  final String icon;
  final double minSize;
  final double maxSize;
  final double defaultSize;
  final double defaultOpacity;
  final StrokeCap cap;
  final StrokeJoin join;
  final double smoothing;
  final double softness;
  final Map<String, Object?> extra;

  bool get isEraser => type == BrushType.erase;

  /// Slider değeri (0..1) -> gerçek kalınlık. Küçük kalınlıklarda daha hassas
  /// ayar yapılabilsin diye eğri karesel.
  double sizeAt(double t) {
    final c = t < 0 ? 0.0 : (t > 1 ? 1.0 : t);
    return minSize + (maxSize - minSize) * c * c;
  }

  /// [sizeAt]'in tersi: varsayılan kalınlığın slider karşılığı.
  double get defaultSizeT {
    final range = maxSize - minSize;
    if (range <= 0) return 0;
    return math.sqrt(((defaultSize - minSize) / range).clamp(0.0, 1.0));
  }

  // ---------------------------------------------------------------------------
  // JSON
  // ---------------------------------------------------------------------------

  static const Set<String> _knownKeys = {
    'version',
    'id',
    'name',
    'type',
    'icon',
    'minSize',
    'maxSize',
    'defaultSize',
    'defaultOpacity',
    'cap',
    'join',
    'smoothing',
    'softness',
  };

  /// Eksik/bozuk alanlara varsayılan verir; sadece `id` zorunludur.
  /// `id` yoksa [FormatException] fırlatır (repository o dosyayı atlar).
  factory BrushPreset.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    if (id is! String || id.trim().isEmpty) {
      throw const FormatException('Fırça ayarında "id" alanı yok');
    }
    final rawName = json['name'];
    final minSize = _clamp(_asDouble(json['minSize'], 1), 0.1, 500);
    final maxSize = _clamp(_asDouble(json['maxSize'], 40), minSize, 500);

    return BrushPreset(
      id: id.trim(),
      name: rawName is String && rawName.trim().isNotEmpty
          ? rawName.trim()
          : id.trim(),
      type: _enumByName(BrushType.values, json['type'], BrushType.draw),
      icon: json['icon'] is String ? json['icon'] as String : 'pen',
      minSize: minSize,
      maxSize: maxSize,
      defaultSize: _clamp(_asDouble(json['defaultSize'], 8), minSize, maxSize),
      defaultOpacity: _clamp(_asDouble(json['defaultOpacity'], 1), 0.05, 1),
      cap: _enumByName(StrokeCap.values, json['cap'], StrokeCap.round),
      join: _enumByName(StrokeJoin.values, json['join'], StrokeJoin.round),
      smoothing: _clamp(_asDouble(json['smoothing'], 0), 0, 0.9),
      softness: _clamp(_asDouble(json['softness'], 0), 0, 1),
      extra: {
        for (final e in json.entries)
          if (!_knownKeys.contains(e.key)) e.key: e.value,
      },
    );
  }

  Map<String, Object?> toJson() => {
    ...extra,
    'version': schemaVersion,
    'id': id,
    'name': name,
    'type': type.name,
    'icon': icon,
    'minSize': minSize,
    'maxSize': maxSize,
    'defaultSize': defaultSize,
    'defaultOpacity': defaultOpacity,
    'cap': cap.name,
    'join': join.name,
    'smoothing': smoothing,
    'softness': softness,
  };

  // ---------------------------------------------------------------------------
  // Yerleşik ayarlar (JSON dosyası olmadan da uygulama çalışsın diye)
  // Kullanıcı klasöründe aynı `id` ile bir dosya varsa onun yerine geçer.
  // ---------------------------------------------------------------------------

  static const List<BrushPreset> builtIns = [
    BrushPreset(
      id: 'pen',
      name: 'Kalem',
      minSize: 1,
      maxSize: 20,
      defaultSize: 3,
      smoothing: 0.35,
    ),
    BrushPreset(
      id: 'brush',
      name: 'Fırça',
      minSize: 2,
      maxSize: 60,
      defaultSize: 10,
      smoothing: 0.2,
      softness: 0.15,
    ),
    BrushPreset(
      id: 'marker',
      name: 'Marker',
      minSize: 4,
      maxSize: 50,
      defaultSize: 14,
      defaultOpacity: 0.8,
      cap: StrokeCap.square,
      join: StrokeJoin.bevel,
      smoothing: 0.1,
    ),
    BrushPreset(
      id: 'eraser',
      name: 'Silgi',
      type: BrushType.erase,
      icon: 'eraser',
      minSize: 2,
      maxSize: 80,
      defaultSize: 16,
    ),
    BrushPreset(
      id: 'eraser_soft',
      name: 'Yumuşak silgi',
      type: BrushType.erase,
      icon: 'eraser',
      minSize: 4,
      maxSize: 100,
      defaultSize: 30,
      softness: 0.6,
    ),
  ];
}

double _asDouble(Object? v, double fallback) => v is num ? v.toDouble() : fallback;

double _clamp(double v, double lo, double hi) => v < lo ? lo : (v > hi ? hi : v);

T _enumByName<T extends Enum>(List<T> values, Object? raw, T fallback) =>
    raw is String ? (values.asNameMap()[raw] ?? fallback) : fallback;