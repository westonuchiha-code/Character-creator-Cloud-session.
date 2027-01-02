/// Colourways for placed objects: each object type has a few named
/// colour slots (body, trim, accent, fabric, metal), found from its own
/// colours, and a few colourways that paint those slots, maybe in one of
/// the owner's photo materials (fabric in cloth, metal in a metal tile,
/// the body in board, plastic or enamel). A placed object names its
/// colourway ([PlacedObject.colourway]); none is the type's own look.
///
/// The colourways follow ROOM_STYLE.md: Y2K brights on top of worn,
/// '90s and '80s bases, inventive pairings, and only one muted one
/// (the Dreamcast putty, for electronics). Every type's first colourway
/// is its own look ([originalColourway]).
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';

import 'arcade_objects.dart' show arcadeColourways, arcadeSlots;
import 'beanbag_objects.dart' show beanbagColourways, beanbagSlots;
import 'catch_things.dart' show catchColourways, catchSlots;
import 'handheld_objects.dart' show handheldColourways, handheldSlots;
import 'audio_objects.dart' show audioColourways, audioSlots;
import 'money_objects.dart' show moneyColourways, moneySlots;
import 'cookie_objects.dart' show cookieColourways, cookieSlots;
import 'cheese_objects.dart' show cheeseColourways, cheeseSlots;
import 'food_objects.dart' show foodColourways, foodSlots;
import 'candy_objects.dart' show candyColourways, candySlots;
import 'vape_pack_objects.dart' show vapePackColourways, vapePackSlots;
import 'bakery_objects.dart' show bakeryColourways, bakerySlots;
import 'tobacco_objects.dart' show tobaccoColourways, tobaccoSlots;
import 'soda_objects.dart' show sodaColourways, sodaSlots;
import 'tape_objects.dart' show tapeColourways, tapeSlots;
import 'lighter_objects.dart' show lighterColourways, lighterSlots;
import 'ashtray_objects.dart' show ashtrayColourways, ashtraySlots;
import 'storage_objects.dart' show storageColourways, storageSlots;
import 'vinyl_objects.dart' show vinylColourways, vinylSlots;
import 'cleartech_objects.dart' show cleartechColourways, cleartechSlots;
import 'vintage_objects.dart' show vintageColourways, vintageSlots;
import 'home_objects.dart' show homeColourways, homeSlots;
import 'office_objects.dart' show officeColourways, officeSlots;
import 'town_objects.dart' show townColourways, townSlots;
import 'nature_objects.dart' show natureColourways, natureSlots;
import 'street_objects.dart'
    show
        beachColourways,
        beachSlots,
        streetColourways,
        streetSlots,
        winterColourways,
        winterSlots;
import 'catalogue.dart';
import 'real_home.dart' show realHomeColourways, realHomeSlots;
import 'real_lab.dart' show realLabColourways, realLabSlots;
import 'real_store.dart' show realStoreColourways, realStoreSlots;
import 'road_signs.dart' show roadSignColourways, roadSignSlots;
import 'photo_tiles.dart';
import 'pack_art.dart' show to15;
import 'skater_art.dart' show RoomTexture, roomTextures;

/// The slot names, in the order they are shown.
const colourSlots = ['body', 'trim', 'accent', 'fabric', 'metal'];

/// A colour slot of a type: its [name] ([colourSlots]), the type's own
/// colours in it ([colours], biggest area first) and the one the others
/// are measured from ([key], the biggest).
///
/// A slot of painted pictures ([textures]: a beanbag's canvas, a tee's
/// print) takes its colourway in the pictures themselves: each picture
/// is turned to the slot's colour from its own commonest colour, kept as
/// a texture of its own ([paintedTexture]).
///
/// [glows]: its glowing parts take the colourway too (a spell ring's
/// lines); otherwise a glow keeps its light's own colour.
class ColourSlot {
  const ColourSlot(
    this.name,
    this.colours, {
    this.textures = const {},
    this.glows = false,
    this.lit = const {},
  });

  /// The slot's colours on lit parts (a cloth shade with its lamp on):
  /// these glow in the slot's new colour. Any other light keeps its own.
  final Set<int> lit;
  final String name;
  final List<int> colours;
  final Set<String> textures;
  final bool glows;
  int get key => colours.first;
}

/// A colourway: its [id] and name, the colour of each slot it paints
/// ([colours]; a slot it leaves out keeps the type's own) and the photo
/// tile each slot is made of ([materials]: an id of [roomPhotos]; none:
/// plain colour). [muted] marks the one calm colourway.
///
/// A clear colourway ([clear]: the slots it makes see-through, opt-in)
/// turns those slots' plain parts into clear plastic tinted the slot's
/// colour (the `clear` group), with no photo material, and shows what
/// the model keeps for it inside ([ShapeKit.inside]).
class RoomColourway {
  const RoomColourway(
    this.id,
    this.label, {
    this.colours = const {},
    this.materials = const {},
    this.muted = false,
    this.clear = const {},
  });
  final String id, label;
  final Map<String, int> colours;
  final Map<String, String> materials;
  final bool muted;

  /// The slots made of clear plastic (none: a solid colourway).
  final Set<String> clear;

  bool get isClear => clear.isNotEmpty;

  bool get isOriginal => id == originalColourway.id;

  /// Its swatch: the body's colour (else the first it has).
  int get swatch =>
      colours['body'] ?? (colours.isEmpty ? 0xFF8C8A86 : colours.values.first);
}

/// A type's own look (what an object without a colourway shows).
const originalColourway = RoomColourway('original', 'Original');

/// The world's colourways (five roles each, like the vapes'): bold
/// pairings from the Y2K, '90s mall and '80s leftovers palettes, each
/// with its photo materials.
const worldColourways = <RoomColourway>[
  RoomColourway(
    'bubblegum',
    'Bubblegum chrome',
    colours: {
      'body': 0xFFE86AA8,
      'trim': 0xFFF4EEDC,
      'accent': 0xFF38D8F0,
      'fabric': 0xFFB48CE8,
      'metal': 0xFFC8D0DA,
    },
    materials: {
      'body': 'enamel',
      'fabric': 'taffeta_smooth',
      'metal': 'silver_chrome',
    },
  ),
  RoomColourway(
    'mallTeal',
    'Mall teal',
    colours: {
      'body': 0xFF3FA6A0,
      'trim': 0xFFF08CB4,
      'accent': 0xFFFFD84A,
      'fabric': 0xFF6B4FA8,
      'metal': 0xFFC8A860,
    },
    materials: {'body': 'plastic', 'fabric': 'rib_navy', 'metal': 'brass'},
  ),
  RoomColourway(
    'tangerine',
    'Tangerine dream',
    colours: {
      'body': 0xFFF08A3A,
      'trim': 0xFF5A3E9A,
      'accent': 0xFF9CFF4A,
      'fabric': 0xFF2E8C8C,
      'metal': 0xFF5A5660,
    },
    materials: {'body': 'board', 'fabric': 'foam_teal', 'metal': 'gunmetal'},
  ),
  RoomColourway(
    'limeVinyl',
    'Lime vinyl',
    colours: {
      'body': 0xFF8CD848,
      'trim': 0xFF2A2440,
      'accent': 0xFFFF5AA8,
      'fabric': 0xFF3A3448,
      'metal': 0xFFC8D0DA,
    },
    materials: {
      'body': 'plastic',
      'fabric': 'denim_black',
      'metal': 'silver_chrome',
    },
  ),
  RoomColourway(
    'grapeSoda',
    'Grape soda',
    colours: {
      'body': 0xFF7A52C8,
      'trim': 0xFF8CE0C0,
      'accent': 0xFFFF8A2A,
      'fabric': 0xFFD8A830,
      'metal': 0xFFE0C050,
    },
    materials: {'body': 'enamel', 'fabric': 'leather', 'metal': 'gold'},
  ),
  RoomColourway(
    'rustSky',
    'Rust and sky',
    colours: {
      'body': 0xFFB85A2A,
      'trim': 0xFF6EB8E8,
      'accent': 0xFFF4EEDC,
      'fabric': 0xFF4A6EA8,
      'metal': 0xFFC8A860,
    },
    materials: {'body': 'board', 'fabric': 'denim_blue', 'metal': 'brass'},
  ),
  RoomColourway(
    'cherryCola',
    'Cherry cola',
    colours: {
      'body': 0xFF8A2A40,
      'trim': 0xFFF0E4C8,
      'accent': 0xFF38D8F0,
      'fabric': 0xFFC83A3A,
      'metal': 0xFFC8D0DA,
    },
    materials: {
      'body': 'enamel',
      'fabric': 'leather',
      'metal': 'silver_chrome',
    },
  ),
  RoomColourway(
    'cyanNavy',
    'Electric cyan',
    colours: {
      'body': 0xFF38C8E0,
      'trim': 0xFF2A3A7A,
      'accent': 0xFFFFD84A,
      'fabric': 0xFF34406E,
      'metal': 0xFFC8D0DA,
    },
    materials: {
      'body': 'plastic',
      'fabric': 'rib_navy',
      'metal': 'silver_chrome',
    },
  ),
  RoomColourway(
    'mustardPanel',
    'Mustard wood-panel',
    colours: {
      'body': 0xFFD8A830,
      'trim': 0xFF6E4A30,
      'accent': 0xFF38A8A0,
      'fabric': 0xFFC8642A,
      'metal': 0xFFC8A860,
    },
    materials: {
      'body': 'board',
      'fabric': 'jersey_brushed_brown',
      'metal': 'brass',
    },
  ),
];

/// The one muted colourway: sun-faded hardware putty with an orange
/// pop (a Dreamcast, a yellowed keyboard), for electronics.
const puttyColourway = RoomColourway(
  'putty',
  'Dreamcast putty',
  colours: {
    'body': 0xFFD8D0BC,
    'trim': 0xFFA8A090,
    'accent': 0xFFFF8A2A,
    'fabric': 0xFF5A6E9A,
    'metal': 0xFF5A5660,
  },
  materials: {
    'body': 'plastic',
    'fabric': 'jersey_dark_b',
    'metal': 'gunmetal',
  },
  muted: true,
);

// ---------------------------------------------------------------------
// Colour helpers (HSV for sorting, HSL for painting).

(double, double, double) _hsv(int c) {
  final r = (c >> 16 & 255) / 255,
      g = (c >> 8 & 255) / 255,
      b = (c & 255) / 255;
  final mx = math.max(r, math.max(g, b)), mn = math.min(r, math.min(g, b));
  final d = mx - mn;
  var h = 0.0;
  if (d > 1e-9) {
    if (mx == r) {
      h = 60 * (((g - b) / d) % 6);
    } else if (mx == g) {
      h = 60 * ((b - r) / d + 2);
    } else {
      h = 60 * ((r - g) / d + 4);
    }
  }
  return ((h + 360) % 360, mx == 0 ? 0 : d / mx, mx);
}

(double, double, double) _hsl(int c) {
  final r = (c >> 16 & 255) / 255,
      g = (c >> 8 & 255) / 255,
      b = (c & 255) / 255;
  final mx = math.max(r, math.max(g, b)), mn = math.min(r, math.min(g, b));
  final l = (mx + mn) / 2, d = mx - mn;
  final s = d < 1e-9 ? 0.0 : d / (1 - (2 * l - 1).abs());
  return (_hsv(c).$1, s.clamp(0.0, 1.0), l);
}

int _fromHsl(double h, double s, double l) {
  final c = (1 - (2 * l - 1).abs()) * s;
  final hp = ((h % 360) + 360) % 360 / 60;
  final x = c * (1 - (hp % 2 - 1).abs());
  final (r, g, b) = switch (hp.floor()) {
    0 => (c, x, 0.0),
    1 => (x, c, 0.0),
    2 => (0.0, c, x),
    3 => (0.0, x, c),
    4 => (x, 0.0, c),
    _ => (c, 0.0, x),
  };
  final m = l - c / 2;
  int ch(double v) => ((v + m) * 255).round().clamp(0, 255);
  return 0xFF000000 | ch(r) << 16 | ch(g) << 8 | ch(b);
}

bool _neutral(int c) {
  final (_, s, v) = _hsv(c);
  return s < 0.14 || v < 0.2;
}

bool _warm(int c) => (c >> 16 & 255) > (c & 255) + 6;

bool _woodLike(int c) {
  final (h, s, v) = _hsv(c);
  return h >= 12 && h <= 45 && s >= 0.3 && s <= 0.78 && v >= 0.25 && v <= 0.8;
}

double _hueGap(double a, double b) {
  final d = (a - b).abs() % 360;
  return d > 180 ? 360 - d : d;
}

/// [c] painted as slot colour [to], keeping how it stood to the slot's
/// [key]: its hue turned as far as the key's goes, its saturation scaled,
/// its lightness kept in step (a darker shade of the key stays as much
/// darker of the new colour). Banded shades stay banded.
int recolour(int c, int key, int to) {
  if (c == key) return to;
  final (ch, cs, cl) = _hsl(c);
  final (kh, ks, kl) = _hsl(key);
  final (th, ts, tl) = _hsl(to);
  final double h, s;
  if (ks < 0.08) {
    // (A grey key: its shades take the new colour's hue and saturation.)
    h = th;
    s = ts * (cs < 0.08 ? 1 : math.min(1, 0.6 + cs));
  } else {
    h = th + (ch - kh);
    s = (cs * ts / ks).clamp(0.0, 1.0);
  }
  final double l;
  if (cl <= kl) {
    l = kl < 1e-6 ? tl : tl * cl / kl;
  } else {
    l = tl + (1 - tl) * (cl - kl) / math.max(1e-6, 1 - kl);
  }
  return _fromHsl(h, s, l.clamp(0.0, 1.0));
}

// ---------------------------------------------------------------------
// Slots.

/// Whether a part takes a colourway: not a glow (screens, shades, bulbs
/// keep their light), and plain or with a grey texture its colour tints
/// (painted pictures keep their own colours).
bool _paintable(ShapePart p) =>
    p.group != 'glow' && !p.lit && (p.tex == null || _greyTex(p.tex!));

final _greyTexes = <String, bool>{};
bool _greyTex(String id) => _greyTexes[id] ??= () {
  // (What a realistic thing is made of: near white, its wear brown.)
  if (id.startsWith('rl_')) return true;
  final t = roomTextures[id];
  if (t == null) return false;
  for (final c in t.pixels) {
    final r = c >> 16 & 255, g = c >> 8 & 255, b = c & 255;
    if ((r - g).abs() > 6 || (g - b).abs() > 6) return false;
  }
  return true;
}();

double _area(ShapePart p) {
  if (p.half case final h?) {
    return 8 * (h.x * h.y + h.y * h.z + h.x * h.z);
  }
  final m = p.mesh, ps = m.positions;
  var a = 0.0;
  for (var t = 0; t < m.triangleCount; t++) {
    Vector3 v(int i) {
      final k = m.indices[t * 3 + i] * 3;
      return Vector3(ps[k], ps[k + 1], ps[k + 2]);
    }

    final p0 = v(0);
    a += (v(1) - p0).cross(v(2) - p0).length / 2;
  }
  return a;
}

const _upholstered = [
  'sofa',
  'couch',
  'chair',
  'bed',
  'beanbag',
  'stool',
  'cushion',
  'pillow',
  'futon',
  'mattress',
  'seat',
];

final _slots = <String, List<ColourSlot>>{};

/// [t]'s colour slots, found from its own colours (cached): its colours
/// gathered into families (shades of one hue; warm or cool greys, light
/// or dark), biggest area first. Cool greys that are not the biggest are
/// `metal`; on a seat or a bed the biggest hue that is not wood is
/// `fabric`; the rest are `body`, `trim` and `accent` by area (more
/// families join `accent` and keep their own hues, turned with it).
List<ColourSlot> colourSlotsOf(RoomObjectType t) => _slots[t.id] ??= () {
  // (The beanbag family names its own.)
  if (beanbagSlots[t.id] case final own?) return own;
  if (handheldSlots[t.id] case final own?) return own;
  if (catchSlots[t.id] case final own?) return own;
  if (audioSlots[t.id] case final own?) return own;
  if (moneySlots[t.id] case final own?) return own;
  if (cookieSlots[t.id] case final own?) return own;
  if (cheeseSlots[t.id] case final own?) return own;
  if (candySlots[t.id] case final own?) return own;
  if (vapePackSlots[t.id] case final own?) return own;
  if (bakerySlots[t.id] case final own?) return own;
  if (foodSlots[t.id] case final own?) return own;
  if (tobaccoSlots[t.id] case final own?) return own;
  if (sodaSlots[t.id] case final own?) return own;
  if (tapeSlots[t.id] case final own?) return own;
  if (lighterSlots[t.id] case final own?) return own;
  if (ashtraySlots[t.id] case final own?) return own;
  if (storageSlots[t.id] case final own?) return own;
  if (vinylSlots[t.id] case final own?) return own;
  if (cleartechSlots[t.id] case final own?) return own;
  if (vintageSlots[t.id] case final own?) return own;
  if (homeSlots[t.id] case final own?) return own;
  if (officeSlots[t.id] case final own?) return own;
  if (townSlots[t.id] case final own?) return own;
  if (arcadeSlots[t.id] case final own?) return own;
  if (natureSlots[t.id] case final own?) return own;
  if (streetSlots[t.id] case final own?) return own;
  if (roadSignSlots[t.id] case final own?) return own;
  if (beachSlots[t.id] case final own?) return own;
  if (winterSlots[t.id] case final own?) return own;
  if (realHomeSlots[t.id] case final own?) return own;
  if (realLabSlots[t.id] case final own?) return own;
  if (realStoreSlots[t.id] case final own?) return own;
  final area = <int, double>{};
  for (final p in t.shape().parts) {
    if (!_paintable(p)) continue;
    area[p.colour] = (area[p.colour] ?? 0) + _area(p);
  }
  final colours = area.keys.toList()
    ..sort((a, b) => area[b]!.compareTo(area[a]!));
  // Families.
  final fams = <List<int>>[];
  bool sameFamily(int a, int b) {
    final na = _neutral(a), nb = _neutral(b);
    if (na != nb) return false;
    if (na) {
      return _warm(a) == _warm(b) &&
          (_hsv(a).$3 >= 0.55) == (_hsv(b).$3 >= 0.55);
    }
    return _hueGap(_hsv(a).$1, _hsv(b).$1) <= 22 &&
        (_hsv(a).$2 - _hsv(b).$2).abs() < 0.4;
  }

  for (final c in colours) {
    final f = fams.where((f) => sameFamily(f.first, c)).firstOrNull;
    f == null ? fams.add([c]) : f.add(c);
  }
  double famArea(List<int> f) => f.fold(0.0, (s, c) => s + area[c]!);
  fams.sort((a, b) => famArea(b).compareTo(famArea(a)));
  if (fams.isEmpty) return _pictureSlots(t);

  final named = <String, List<int>>{};
  final id = t.id.toLowerCase();
  final soft = _upholstered.any(id.contains) || t.group == 'Seats';
  final rest = <List<int>>[];
  for (final (i, f) in fams.indexed) {
    final key = f.first;
    if (i > 0 && _neutral(key) && !_warm(key)) {
      (named['metal'] ??= []).addAll(f);
    } else if (soft &&
        !named.containsKey('fabric') &&
        !_neutral(key) &&
        !_woodLike(key)) {
      named['fabric'] = [...f];
    } else {
      rest.add(f);
    }
  }
  for (final (i, f) in rest.indexed) {
    final name = const ['body', 'trim', 'accent'][math.min(i, 2)];
    (named[name] ??= []).addAll(f);
  }
  return [
    for (final n in colourSlots)
      if (named[n] case final cs?) ColourSlot(n, cs),
  ];
}();

final _ways = <String, List<RoomColourway>>{};

/// [t]'s colourways: its own look first, then three (four for
/// electronics, the putty one among them) of the world's, picked for it
/// (the same every time). A type with no colour slots has only its own.
List<RoomColourway> colourwaysOf(RoomObjectType t) => _ways[t.id] ??= () {
  if (beanbagColourways[t.id] case final own?) {
    return [originalColourway, ...own];
  }
  if (handheldColourways[t.id] case final own?) {
    return [originalColourway, ...own];
  }
  if (catchColourways[t.id] case final own?) {
    return [originalColourway, ...own];
  }
  if (audioColourways[t.id] case final own?) {
    return [originalColourway, ...own];
  }
  if (moneyColourways[t.id] case final own?) {
    return [originalColourway, ...own];
  }
  if (cookieColourways[t.id] case final own?) {
    return [originalColourway, ...own];
  }
  if (cheeseColourways[t.id] case final own?) {
    return [originalColourway, ...own];
  }
  if (candyColourways[t.id] case final own?) {
    return [originalColourway, ...own];
  }
  if (vapePackColourways[t.id] case final own?) {
    return [originalColourway, ...own];
  }
  if (bakeryColourways[t.id] case final own?) {
    return [originalColourway, ...own];
  }
  if (foodColourways[t.id] case final own?) {
    return [originalColourway, ...own];
  }
  if (tobaccoColourways[t.id] case final own?) {
    return [originalColourway, ...own];
  }
  if (sodaColourways[t.id] case final own?) {
    return [originalColourway, ...own];
  }
  if (tapeColourways[t.id] case final own?) {
    return [originalColourway, ...own];
  }
  if (lighterColourways[t.id] case final own?) {
    return [originalColourway, ...own];
  }
  if (ashtrayColourways[t.id] case final own?) {
    return [originalColourway, ...own];
  }
  if (storageColourways[t.id] case final own?) {
    return [originalColourway, ...own];
  }
  if (vinylColourways[t.id] case final own?) {
    return [originalColourway, ...own];
  }
  if (cleartechColourways[t.id] case final own?) {
    return [originalColourway, ...own];
  }
  if (vintageColourways[t.id] case final own?) {
    return [originalColourway, ...own];
  }
  if (homeColourways[t.id] case final own?) {
    return [originalColourway, ...own];
  }
  if (officeColourways[t.id] case final own?) {
    return [originalColourway, ...own];
  }
  if (townColourways[t.id] case final own?) {
    return [originalColourway, ...own];
  }
  if (arcadeColourways[t.id] case final own?) {
    return [originalColourway, ...own];
  }
  if (natureColourways[t.id] case final own?) {
    return [originalColourway, ...own];
  }
  if (streetColourways[t.id] case final own?) {
    return [originalColourway, ...own];
  }
  if (roadSignColourways[t.id] case final own?) {
    return [originalColourway, ...own];
  }
  if (beachColourways[t.id] case final own?) {
    return [originalColourway, ...own];
  }
  if (winterColourways[t.id] case final own?) {
    return [originalColourway, ...own];
  }
  if (realHomeColourways[t.id] case final own?) {
    return [originalColourway, ...own];
  }
  if (realStoreColourways[t.id] case final own?) {
    return [originalColourway, ...own];
  }
  if (realLabColourways[t.id] case final own?) {
    return [originalColourway, ...own];
  }
  if (colourSlotsOf(t).isEmpty) return const [originalColourway];
  var h = 0;
  for (final c in t.id.codeUnits) {
    h = (h * 31 + c) & 0x7FFFFFFF;
  }
  final n = worldColourways.length;
  final start = h % n, step = const [1, 2, 3, 4][h ~/ n % 4];
  final picked = <RoomColourway>[];
  for (var i = 0; picked.length < 3; i++) {
    final w = worldColourways[(start + i * step) % n];
    if (!picked.contains(w)) picked.add(w);
    if (i > n * 4) break;
  }
  return [
    originalColourway,
    if (t.group == 'Electronics') puttyColourway,
    ...picked,
  ];
}();

/// [t]'s colourway [id] (its own look if it has no such one, or [id] is
/// null).
RoomColourway colourwayOf(RoomObjectType t, String? id) {
  if (id == null) return originalColourway;
  for (final w in colourwaysOf(t)) {
    if (w.id == id) return w;
  }
  return originalColourway;
}

/// [t]'s shape painted in colourway [id] (its own shape as it is for
/// its own look): every paintable part in a slot takes the slot's new
/// colour (shades kept in step), and a slot made of a photo material
/// lays that tile on its plain parts (at [propTexels] a metre).
///
/// In a clear colourway the model's [ShapeKit.inside] parts join it, its
/// [ShapeKit.solidOnly] ones leave, and the body's parts in a clear slot
/// become the `clear` group in the slot's colour (their grey grain
/// dropped: clear plastic is smooth).
ShapeKit colouredShape(RoomObjectType t, String? id) {
  final k = t.shape();
  final w = colourwayOf(t, id);
  if (w.isOriginal) return k;
  final slotOf = <int, ColourSlot>{}, litSlotOf = <int, ColourSlot>{};
  for (final s in colourSlotsOf(t)) {
    for (final c in s.colours) {
      slotOf[c] = s;
    }
    for (final c in s.lit) {
      litSlotOf[c] = s;
    }
  }
  final out = ShapeKit()..moving.addAll(k.moving);
  final parts = w.isClear
      ? [
          for (final p in k.parts)
            if (!k.solidOnly.contains(p)) p,
          ...k.inside,
        ]
      : k.parts;
  for (final p in parts) {
    if (_pictureSlot(t, p) case final s?) {
      final to = w.colours[s.name];
      out.parts.add(
        to == null
            ? p
            : ShapePart(
                p.group,
                p.mesh,
                p.colour,
                p.transform,
                half: p.half,
                tex: paintedTexture(p.tex!, to),
                altTex: p.altTex == null ? null : paintedTexture(p.altTex!, to),
                lookTex: p.lookTex == null
                    ? null
                    : [for (final l in p.lookTex!) paintedTexture(l, to)],
                map: p.map,
                lit: p.lit,
                inLooks: p.inLooks,
                inStates: p.inStates,
                lying: p.lying,
              ),
      );
      continue;
    }
    final own = slotOf[p.colour];
    final s = _paintable(p) || (own != null && own.glows && p.tex == null)
        ? own
        : p.lit || p.group == 'glow'
        ? litSlotOf[p.colour]
        : null;
    final to = s == null ? null : w.colours[s.name];
    if (s != null &&
        w.clear.contains(s.name) &&
        (p.group == 'body' ||
            p.group == 'clear' ||
            (k.moving[p.group]?.clears ?? false))) {
      final moves = k.moving[p.group]?.clears ?? false;
      out.parts.add(
        ShapePart(
          moves ? p.group : 'clear',
          p.mesh,
          to == null ? p.colour : recolour(p.colour, s.key, to),
          p.transform,
          half: p.half,
          inLooks: p.inLooks,
          inStates: p.inStates,
          clear: moves,
        ),
      );
      continue;
    }
    if (s == null || to == null) {
      out.parts.add(p);
      continue;
    }
    final photo = roomPhotos[w.materials[s.name]];
    final tex = p.tex == null && photo != null ? photo.texId : p.tex;
    final repeat = photo == null ? 0.0 : photo.size / propTexels;
    out.parts.add(
      ShapePart(
        p.group,
        p.mesh,
        recolour(p.colour, s.key, to),
        p.transform,
        half: p.half,
        tex: tex,
        altTex: p.altTex,
        lookTex: p.lookTex,
        map: p.tex == null && photo != null ? TexMap(repeat, repeat) : p.map,
        lit: p.lit,
        inLooks: p.inLooks,
        inStates: p.inStates,
        lying: p.lying,
      ),
    );
  }
  return out;
}

/// Types whose pictures are art and keep their own colours: decals,
/// posters, stickers, graffiti, the mural.
bool _isArt(RoomObjectType t) =>
    t.group == 'Decals' ||
    const [
      'skPoster',
      'skSticker',
      'skGraffiti',
      'grMural',
    ].any(t.id.startsWith);

/// The slot of [t] that part [p]'s picture is in (null: none).
ColourSlot? _pictureSlot(RoomObjectType t, ShapePart p) {
  final tex = p.tex;
  if (tex == null || p.group == 'glow' || p.lit) return null;
  for (final s in colourSlotsOf(t)) {
    if (s.textures.contains(tex)) return s;
  }
  return null;
}

/// A type that is all painted pictures (a beanbag, a rug, clothes): one
/// slot over its pictures, `fabric` on soft things, else `body`. Art
/// has none.
List<ColourSlot> _pictureSlots(RoomObjectType t) {
  if (_isArt(t)) return const [];
  final texes = <String>{}, tints = <int>{};
  for (final p in t.shape().parts) {
    final tex = p.tex;
    if (tex == null || p.group == 'glow' || p.lit) continue;
    if (roomTextures[tex] == null) continue;
    texes.add(tex);
    tints.add(p.colour);
  }
  if (texes.isEmpty) return const [];
  final id = t.id.toLowerCase();
  final soft =
      _upholstered.any(id.contains) ||
      const ['Seats', 'Floor', 'Clothes'].contains(t.group);
  return [
    ColourSlot(soft ? 'fabric' : 'body', tints.toList(), textures: texes),
  ];
}

/// Texture [id] turned to colour [to] from its own commonest colour
/// (every texel through [recolour], 15-bit), made once and kept in
/// [roomTextures] as `<id>@<colour>`.
String paintedTexture(String id, int to) {
  final key = '$id@${(to & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';
  if (roomTextures.containsKey(key)) return key;
  final src = roomTextures[id];
  if (src == null) return id;
  roomTextures[key] = RoomTexture.derived(key, src, (px) {
    final count = <int, int>{};
    for (var i = 0; i < px.length; i++) {
      if (src.clear[i] == 1) continue;
      count[px[i]] = (count[px[i]] ?? 0) + 1;
    }
    if (count.isEmpty) return px;
    final common = count.entries
        .reduce((a, b) => a.value >= b.value ? a : b)
        .key;
    final memo = <int, int>{};
    return Uint32List.fromList([
      for (final c in px) memo[c] ??= to15(recolour(c, common, to)),
    ]);
  });
  return key;
}
