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
/// text id, [damage] (a `DamageStage`'s name) by damage part id
/// (damage.dart: 'bumper.front', 'door.right', 'windscreen'...; a part
/// left out is in good condition), [tyres] (a `TyreState`'s name: 'flat'
/// or 'rim') by wheel id ('front.right', 'rear.left'...; a wheel left out
/// has its tyre as made).
class CarDesign {
  const CarDesign({
    this.name = 'Car',
    this.parts = const {},
    this.colors = const {},
    this.texts = const {},
    this.damage = const {},
    this.tyres = const {},
    this.lighting,
  });

  /// The lighting look it is shown in (a lighting_kit look's or shot's
  /// id: EXPORTS.md, Lighting), or null: the creator's plain light. Saved
  /// as `lighting` and named in its .glb's extras; a game may use it or
  /// any other look of the set.
  final String? lighting;

  static const _keep = Object();

  /// This design shown in the lighting look [id] (null: plain light).
  CarDesign withLighting(String? id) => copyWith(lighting: id);

  static const kind = 'car';
  static const version = 1;

  final String name;
  final Map<String, String> parts;
  final Map<String, int> colors;
  final Map<String, String> texts;
  final Map<String, String> damage;
  final Map<String, String> tyres;

  /// The body's id ('' if none is chosen: `CarKit.repair` fills it in).
  String get body => parts['body'] ?? '';

  /// The drive side (right-hand unless the design says left).
  Drive get drive => parts['drive'] == Drive.lhd.name ? Drive.lhd : Drive.rhd;

  CarDesign copyWith({
    String? name,
    Map<String, String>? parts,
    Map<String, int>? colors,
    Map<String, String>? texts,
    Map<String, String>? damage,
    Map<String, String>? tyres,
    Object? lighting = _keep,
  }) => CarDesign(
    lighting: identical(lighting, _keep) ? this.lighting : lighting as String?,
    name: name ?? this.name,
    parts: parts ?? this.parts,
    colors: colors ?? this.colors,
    texts: texts ?? this.texts,
    damage: damage ?? this.damage,
    tyres: tyres ?? this.tyres,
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
    if (damage.isNotEmpty) 'damage': damage,
    if (tyres.isNotEmpty) 'tyres': tyres,
    if (lighting != null) 'lighting': lighting,
  };

  factory CarDesign.fromJson(Object? j) {
    if (j is! Map || j['kind'] != kind) {
      throw const FormatException('Not a car');
    }
    final v = j['version'];
    if (v is num && v > version) {
      throw FormatException('A newer car (version $v) than this kit knows');
    }
    Map<String, String> words(Object? m) => {
      if (m case final Map m)
        for (final e in m.entries)
          if (e.key is String && e.value is String)
            e.key as String: e.value as String,
    };
    return CarDesign(
      name: j['name'] as String? ?? 'Car',
      parts: words(j['parts']),
      colors: {
        if (j['colors'] case final Map m)
          for (final e in m.entries)
            if (e.key is String && e.value is num)
              e.key as String: (e.value as num).toInt(),
      },
      texts: words(j['texts']),
      damage: words(j['damage']),
      tyres: words(j['tyres']),
      lighting: j['lighting'] is String ? j['lighting'] as String : null,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is CarDesign &&
      other.name == name &&
      other.lighting == lighting &&
      _same(other.parts, parts) &&
      _same(other.colors, colors) &&
      _same(other.texts, texts) &&
      _same(other.damage, damage) &&
      _same(other.tyres, tyres);

  @override
  int get hashCode => Object.hash(
    name,
    lighting,
    Object.hashAllUnordered(parts.entries.map((e) => '${e.key}=${e.value}')),
    Object.hashAllUnordered(colors.entries.map((e) => '${e.key}=${e.value}')),
    Object.hashAllUnordered(texts.entries.map((e) => '${e.key}=${e.value}')),
    Object.hashAllUnordered(damage.entries.map((e) => '${e.key}=${e.value}')),
    Object.hashAllUnordered(tyres.entries.map((e) => '${e.key}=${e.value}')),
  );
}

bool _same<V>(Map<String, V> a, Map<String, V> b) =>
    a.length == b.length &&
    a.entries.every((e) => b.containsKey(e.key) && b[e.key] == e.value);
