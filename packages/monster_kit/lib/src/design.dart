/// A monster as the Monster Creator makes one: plain data, saved as its
/// own Asset Locker kind ('monster').
library;

/// A monster's design. What each map may hold is listed by its type's
/// registry (`MonsterKit.of(type)`): [parts] by slot id, [sizes] by
/// slider id, [colors] (opaque ARGB) by channel id.
class MonsterDesign {
  const MonsterDesign({
    required this.type,
    this.name = 'Monster',
    this.parts = const {},
    this.sizes = const {},
    this.colors = const {},
  });

  static const kind = 'monster';
  static const version = 1;

  /// Which kind of monster, and so which skeleton: 'spider'.
  final String type;
  final String name;
  final Map<String, String> parts;
  final Map<String, double> sizes;
  final Map<String, int> colors;

  MonsterDesign copyWith({
    String? type,
    String? name,
    Map<String, String>? parts,
    Map<String, double>? sizes,
    Map<String, int>? colors,
  }) => MonsterDesign(
    type: type ?? this.type,
    name: name ?? this.name,
    parts: parts ?? this.parts,
    sizes: sizes ?? this.sizes,
    colors: colors ?? this.colors,
  );

  Map<String, Object?> toJson() => {
    'kind': kind,
    'version': version,
    'type': type,
    'name': name,
    'parts': parts,
    'sizes': {for (final e in sizes.entries) e.key: _r(e.value)},
    'colors': colors,
  };

  static double _r(double v) => (v * 10000).round() / 10000;

  /// A design from JSON; null if it is not a monster. Unknown keys are
  /// ignored and missing ones left out (repair fills them in).
  static MonsterDesign? fromJson(Object? json) {
    if (json is! Map) return null;
    if (json['kind'] != null && json['kind'] != kind) return null;
    final type = json['type'];
    if (type is! String) return null;
    Map<String, T> map<T>(Object? v, T? Function(Object?) f) => {
      if (v is Map)
        for (final e in v.entries)
          if (e.key is String && f(e.value) != null)
            e.key as String: f(e.value) as T,
    };
    return MonsterDesign(
      type: type,
      name: json['name'] is String ? json['name'] as String : 'Monster',
      parts: map<String>(json['parts'], (v) => v is String ? v : null),
      sizes: map<double>(
        json['sizes'],
        (v) => v is num && v.isFinite ? v.toDouble() : null,
      ),
      colors: map<int>(json['colors'], (v) => v is int ? v : null),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is MonsterDesign &&
      other.type == type &&
      other.name == name &&
      _same(other.parts, parts) &&
      _same(other.sizes, sizes) &&
      _same(other.colors, colors);

  static bool _same<T>(Map<String, T> a, Map<String, T> b) =>
      a.length == b.length && a.entries.every((e) => b[e.key] == e.value);

  @override
  int get hashCode => Object.hash(
    type,
    name,
    Object.hashAllUnordered(parts.entries.map((e) => '${e.key}=${e.value}')),
    Object.hashAllUnordered(sizes.entries.map((e) => '${e.key}=${e.value}')),
    Object.hashAllUnordered(colors.entries.map((e) => '${e.key}=${e.value}')),
  );
}
