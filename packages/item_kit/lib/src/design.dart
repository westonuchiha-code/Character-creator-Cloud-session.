/// An item as the Item Creator makes one: plain data, saved as its own
/// Asset Locker kind ('item').
library;

/// An item's design: its [family] (potions and drinks first), a choice per
/// slot ([parts], by slot id), its colours ([colors], opaque ARGB by
/// channel id) and its sliders ([sliders], by slider id). What each may
/// hold is listed by `ItemKit`.
class GameItemDesign {
  const GameItemDesign({
    this.name = 'Potion',
    this.family = 'potion',
    this.parts = const {},
    this.colors = const {},
    this.sliders = const {},
    this.text = '',
    this.pages = const [],
  });

  static const kind = 'item';
  static const version = 1;

  final String name, family;
  final Map<String, String> parts;
  final Map<String, int> colors;
  final Map<String, double> sliders;

  /// Words the owner typed (a book's title; empty: the family's own
  /// default). Saved only when there is some, so older files load as is.
  final String text;

  /// A book's pages, one text each, in reading order (empty: a blank
  /// book). Saved only when there are some, so older files load as is.
  final List<String> pages;

  String get container => parts['container'] ?? 'flask';

  /// The choice in [slot] ([fallback] if none).
  String part(String slot, [String fallback = 'none']) =>
      parts[slot] ?? fallback;

  /// The slider [id] (its rest, 0, if none: sliders run -1..1 except
  /// where the registry says).
  double slider(String id, [double rest = 0]) => sliders[id] ?? rest;

  GameItemDesign copyWith({
    String? name,
    String? family,
    Map<String, String>? parts,
    Map<String, int>? colors,
    Map<String, double>? sliders,
    String? text,
    List<String>? pages,
  }) => GameItemDesign(
    name: name ?? this.name,
    family: family ?? this.family,
    parts: parts ?? this.parts,
    colors: colors ?? this.colors,
    sliders: sliders ?? this.sliders,
    text: text ?? this.text,
    pages: pages ?? this.pages,
  );

  GameItemDesign withPart(String slot, String option) =>
      copyWith(parts: {...parts, slot: option});

  GameItemDesign withColor(String channel, int color) =>
      copyWith(colors: {...colors, channel: 0xFF000000 | color});

  GameItemDesign withSlider(String id, double v) =>
      copyWith(sliders: {...sliders, id: v});

  GameItemDesign withText(String text) => copyWith(text: text);

  GameItemDesign withPages(List<String> pages) =>
      copyWith(pages: List.unmodifiable(pages));

  Map<String, Object?> toJson() => {
    'kind': kind,
    'version': version,
    'name': name,
    'family': family,
    'parts': parts,
    'colors': colors,
    'sliders': {
      for (final e in sliders.entries) e.key: (e.value * 1000).round() / 1000,
    },
    if (text.isNotEmpty) 'text': text,
    if (pages.isNotEmpty) 'pages': pages,
  };

  factory GameItemDesign.fromJson(Object? j) {
    if (j is! Map || j['kind'] != kind) {
      throw const FormatException('Not an item');
    }
    return GameItemDesign(
      name: j['name'] is String ? j['name'] as String : 'Potion',
      family: j['family'] is String ? j['family'] as String : 'potion',
      parts: {
        if (j['parts'] case final Map m)
          for (final e in m.entries)
            if (e.key is String && e.value is String)
              e.key as String: e.value as String,
      },
      colors: {
        if (j['colors'] case final Map m)
          for (final e in m.entries)
            // (A number past counting is no colour.)
            if (e.key is String && e.value is num && (e.value as num).isFinite)
              e.key as String: (e.value as num).toInt(),
      },
      sliders: {
        if (j['sliders'] case final Map m)
          for (final e in m.entries)
            if (e.key is String && e.value is num && (e.value as num).isFinite)
              e.key as String: (e.value as num).toDouble(),
      },
      text: j['text'] is String ? j['text'] as String : '',
      pages: [
        if (j['pages'] case final List l)
          for (final p in l) p is String ? p : '',
      ],
    );
  }
}
