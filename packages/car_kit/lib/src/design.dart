/// A car as the Car Creator makes one: plain data, saved as its own
/// Asset Locker kind ('car').
library;

/// Which side the driver sits on. Kei cars are right-hand drive; left-hand
/// drive mirrors the cabin only (driver's seat, steering wheel, pedals).
enum Drive {
  rhd('Right-hand drive'),
  lhd('Left-hand drive');

  const Drive(this.label);
  final String label;
}

/// A car's design. What each map may hold is listed by the registry
/// (`CarKit`): [parts] by slot id (the body is the slot 'body', the drive
/// side the slot 'drive'), [colors] (opaque ARGB) by channel id, [texts]
/// (the words typed on it: its plate, its race number, its banner) by
/// text id.
class CarDesign {
  const CarDesign({
    this.name = 'Car',
    this.parts = const {},
    this.colors = const {},
    this.texts = const {},
  });

  static const kind = 'car';
  static const version = 1;

  final String name;
  final Map<String, String> parts;
  final Map<String, int> colors;
  final Map<String, String> texts;

  /// The body's id ('' if none is chosen: `CarKit.repair` fills it in).
  String get body => parts['body'] ?? '';

  /// The drive side (right-hand unless the design says left).
  Drive get drive => parts['drive'] == Drive.lhd.name ? Drive.lhd : Drive.rhd;

  CarDesign copyWith({
    String? name,
    Map<String, String>? parts,
    Map<String, int>? colors,
    Map<String, String>? texts,
  }) => CarDesign(
    name: name ?? this.name,
    parts: parts ?? this.parts,
    colors: colors ?? this.colors,
    texts: texts ?? this.texts,
  );

  /// This design with [option] chosen in the slot [slot].
  CarDesign withPart(String slot, String option) =>
      copyWith(parts: {...parts, slot: option});

  /// This design with [text] typed as its [id] (its plate, its number).
  CarDesign withText(String id, String text) =>
      copyWith(texts: {...texts, id: text});

  Map<String, Object?> toJson() => {
    'kind': kind,
    'version': version,
    'name': name,
    'parts': parts,
    'colors': colors,
    if (texts.isNotEmpty) 'texts': texts,
  };

  factory CarDesign.fromJson(Object? j) {
    if (j is! Map || j['kind'] != kind) {
      throw const FormatException('Not a car');
    }
    final v = j['version'];
    if (v is num && v > version) {
      throw FormatException('A newer car (version $v) than this kit knows');
    }
    return CarDesign(
      name: j['name'] as String? ?? 'Car',
      parts: {
        if (j['parts'] case final Map m)
          for (final e in m.entries)
            if (e.key is String && e.value is String)
              e.key as String: e.value as String,
      },
      colors: {
        if (j['colors'] case final Map m)
          for (final e in m.entries)
            if (e.key is String && e.value is num)
              e.key as String: (e.value as num).toInt(),
      },
      texts: {
        if (j['texts'] case final Map m)
          for (final e in m.entries)
            if (e.key is String && e.value is String)
              e.key as String: e.value as String,
      },
    );
  }

  @override
  bool operator ==(Object other) =>
      other is CarDesign &&
      other.name == name &&
      _same(other.parts, parts) &&
      _same(other.colors, colors) &&
      _same(other.texts, texts);

  @override
  int get hashCode => Object.hash(
    name,
    Object.hashAllUnordered(parts.entries.map((e) => '${e.key}=${e.value}')),
    Object.hashAllUnordered(colors.entries.map((e) => '${e.key}=${e.value}')),
    Object.hashAllUnordered(texts.entries.map((e) => '${e.key}=${e.value}')),
  );
}

bool _same<V>(Map<String, V> a, Map<String, V> b) =>
    a.length == b.length &&
    a.entries.every((e) => b.containsKey(e.key) && b[e.key] == e.value);
