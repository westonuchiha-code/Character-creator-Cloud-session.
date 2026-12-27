/// A car as the Car Creator makes one: plain data, saved as its own
/// Asset Locker kind ('car').
library;

import 'dart:convert';
import 'dart:typed_data';

import 'paint/stickers.dart' show renamedStickers;

/// Which side the driver sits on. Kei cars are right-hand drive; left-hand
/// drive mirrors the cabin only (driver's seat, steering wheel, pedals).
enum Drive {
  rhd('Right-hand drive'),
  lhd('Left-hand drive');

  const Drive(this.label);
  final String label;
}

/// A small picture saved in a car's design (the character on an itasha
/// wrap): [w] x [h] texels of opaque ARGB, 0 where it is cut away. Kept
/// small ([maxSide] a side at most): it is painted into the car's own
/// low-resolution texture.
class CarPicture {
  CarPicture(this.w, this.h, this.px)
    : assert(w > 0 && h > 0 && w <= maxSide && h <= maxSide),
      assert(px.length == w * h);

  static const maxSide = 96;

  final int w, h;
  final Uint32List px;

  /// A picture from straight (not premultiplied) RGBA bytes [w] x [h]
  /// (a rendered portrait, a decoded file), made small: its longer side
  /// [side] texels, each the average of the picture under it, cut away
  /// where less than half of that is solid.
  factory CarPicture.fromRgba(Uint8List rgba, int w, int h, {int side = 64}) {
    assert(rgba.length == w * h * 4);
    final k = (side.clamp(1, maxSide)) / (w > h ? w : h);
    final ow = (w * k).round().clamp(1, maxSide);
    final oh = (h * k).round().clamp(1, maxSide);
    final out = Uint32List(ow * oh);
    for (var y = 0; y < oh; y++) {
      final y0 = y * h ~/ oh, y1 = ((y + 1) * h / oh).ceil().clamp(y0 + 1, h);
      for (var x = 0; x < ow; x++) {
        final x0 = x * w ~/ ow;
        final x1 = ((x + 1) * w / ow).ceil().clamp(x0 + 1, w);
        var r = 0, g = 0, b = 0, n = 0;
        for (var j = y0; j < y1; j++) {
          for (var i = x0; i < x1; i++) {
            final o = (j * w + i) * 4;
            if (rgba[o + 3] < 128) continue;
            n++;
            r += rgba[o];
            g += rgba[o + 1];
            b += rgba[o + 2];
          }
        }
        if (n * 2 < (y1 - y0) * (x1 - x0)) continue;
        out[y * ow + x] =
            0xFF000000 | (r ~/ n) << 16 | (g ~/ n) << 8 | (b ~/ n);
      }
    }
    return CarPicture(ow, oh, out);
  }

  int at(int x, int y) =>
      x < 0 || y < 0 || x >= w || y >= h ? 0 : px[y * w + x];

  /// How much of it is picture (not cut away), 0 to 1.
  double get cover => px.where((c) => c >>> 24 >= 128).length / px.length;

  Map<String, Object?> toJson() => {
    'w': w,
    'h': h,
    'argb': base64Encode(px.buffer.asUint8List(px.offsetInBytes, w * h * 4)),
  };

  /// Null: not a picture (a damaged file's is left off, not an error).
  static CarPicture? fromJson(Object? j) {
    if (j is! Map) return null;
    final w = j['w'], h = j['h'], data = j['argb'];
    if (w is! int || h is! int || data is! String) return null;
    if (w < 1 || h < 1 || w > maxSide || h > maxSide) return null;
    final Uint8List bytes;
    try {
      bytes = base64Decode(data);
    } on FormatException {
      return null;
    }
    if (bytes.length != w * h * 4) return null;
    return CarPicture(
      w,
      h,
      Uint32List.fromList(Uint32List.sublistView(Uint8List.fromList(bytes))),
    );
  }

  @override
  bool operator ==(Object other) {
    if (other is! CarPicture || other.w != w || other.h != h) return false;
    for (var i = 0; i < px.length; i++) {
      if (other.px[i] != px[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(w, h, Object.hashAll(px));
}

/// A car's design. What each map may hold is listed by the registry
/// (`CarKit`): [parts] by slot id (the body is the slot 'body', the drive
/// side the slot 'drive'), [colors] (opaque ARGB) by channel id, [texts]
/// (the words typed on it: its plate, its race number, its banner) by
/// text id, [damage] (a `DamageStage`'s name) by damage part id
/// (damage.dart: 'bumper.front', 'door.right', 'windscreen'...; a part
/// left out is in good condition), [tyres] (a `TyreState`'s name: 'flat'
/// or 'rim') by wheel id ('front.right', 'rear.left'...; a wheel left out
/// has its tyre as made), [pictures] by picture id ('wrap': the
/// character on its itasha wrap).
class CarDesign {
  const CarDesign({
    this.name = 'Car',
    this.parts = const {},
    this.colors = const {},
    this.texts = const {},
    this.damage = const {},
    this.tyres = const {},
    this.lighting,
    this.pictures = const {},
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
  final Map<String, CarPicture> pictures;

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
    Map<String, CarPicture>? pictures,
  }) => CarDesign(
    lighting: identical(lighting, _keep) ? this.lighting : lighting as String?,
    name: name ?? this.name,
    parts: parts ?? this.parts,
    colors: colors ?? this.colors,
    texts: texts ?? this.texts,
    damage: damage ?? this.damage,
    tyres: tyres ?? this.tyres,
    pictures: pictures ?? this.pictures,
  );

  /// This design with [picture] as its [id] (null: taken off).
  CarDesign withPicture(String id, CarPicture? picture) => copyWith(
    pictures: {
      for (final e in pictures.entries)
        if (e.key != id) e.key: e.value,
      id: ?picture,
    },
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
    if (pictures.isNotEmpty)
      'pictures': {for (final e in pictures.entries) e.key: e.value.toJson()},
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
    // (Stickers saved under their first ids: the same designs today.)
    final parts = words(j['parts']);
    for (final e in renamedStickers.entries) {
      if (e.value[parts[e.key]] case final now?) parts[e.key] = now;
    }
    return CarDesign(
      name: j['name'] is String ? j['name'] as String : 'Car',
      parts: parts,
      colors: {
        if (j['colors'] case final Map m)
          for (final e in m.entries)
            // (A number past counting is no colour.)
            if (e.key is String && e.value is num && (e.value as num).isFinite)
              e.key as String: (e.value as num).toInt(),
      },
      texts: words(j['texts']),
      damage: words(j['damage']),
      tyres: words(j['tyres']),
      lighting: j['lighting'] is String ? j['lighting'] as String : null,
      pictures: {
        if (j['pictures'] case final Map m)
          for (final e in m.entries)
            if (e.key is String) e.key as String: ?CarPicture.fromJson(e.value),
      },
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
      _same(other.tyres, tyres) &&
      _same(other.pictures, pictures);

  @override
  int get hashCode => Object.hash(
    name,
    lighting,
    Object.hashAllUnordered(parts.entries.map((e) => '${e.key}=${e.value}')),
    Object.hashAllUnordered(colors.entries.map((e) => '${e.key}=${e.value}')),
    Object.hashAllUnordered(texts.entries.map((e) => '${e.key}=${e.value}')),
    Object.hashAllUnordered(damage.entries.map((e) => '${e.key}=${e.value}')),
    Object.hashAllUnordered(tyres.entries.map((e) => '${e.key}=${e.value}')),
    Object.hashAllUnordered(
      pictures.entries.map((e) => '${e.key}=${e.value.hashCode}'),
    ),
  );
}

bool _same<V>(Map<String, V> a, Map<String, V> b) =>
    a.length == b.length &&
    a.entries.every((e) => b.containsKey(e.key) && b[e.key] == e.value);
