/// The realistic look ([RoomStyle.realistic]): what each surface of a
/// room is really made of ([realStuffOf]: by its material's name, then
/// by what it is part of), the photo tile that goes on it (the owner's
/// own, nature_photos.g.dart and dungeon_photos.g.dart, blended instead
/// of cut to steps), how its colour is muted ([realColourOf]) and how
/// worn it is ([RealStuff.wear]). realistic_build.dart puts it on a
/// built room; the same room's shapes and things are used in both looks.
///
/// Its textures are few and shared: one grey-white picture a stuff
/// (`rl_<stuff>`), tinted by each part's own colour, and a drawn picture
/// (a label, a dial, a poster) as clean print (`rp_<id>`,
/// realistic_pictures.dart).
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'catalogue.dart' show roomObjectType;
import 'dungeon_finishes.dart' show dungeonPhotoTile;
import 'finishes.dart';
import 'nature_photos.dart' show naturePhotoTile;
import 'realistic_pictures.dart'
    show
        drawnTimes,
        paintedPicture,
        posterPrint,
        printedPicture,
        printedSize,
        vinylPicture;
import 'mural_texture.dart';
import 'skater_art.dart' show RoomTexture, roomTextures;
import 'windows.dart' show windowGlassTexture;

/// What a surface is made of in the realistic look: its photo [tile],
/// the metres one repeat covers, how strong the photo's grain is, and
/// how far the paint is worn off it (0: not painted).
enum RealStuff {
  wood('propWood', 0.9),
  boards('boards', 0.95, grain: 0.75),
  paintedWood('propPaint', 0.8, grain: 0.8, wear: 0.3),
  paintedMetal('propPaint', 1.3, grain: 0.7, wear: 0.25),
  steel('propSteel', 0.7, wear: 0.24),
  brass('propSteel', 0.7),
  rust('factoryRust', 1),
  tread('treadPlate', 1),
  concrete('factoryConcrete', 2.2),
  plaster('stucco', 2.2, grain: 0.6, stain: 0.3),
  card('propCardboard', 0.7),
  paper('propCardboard', 0.5, grain: 0.5, stain: 0.5),
  cloth('thatch', 0.16),
  leather('caveDirt', 0.4, grain: 0.5),
  rubber('asphalt', 0.5),
  plastic('stucco', 0.6, grain: 0.5, stain: 0.6),
  ceramic('stucco', 0.5, grain: 0.4, stain: 0.5),
  straw('thatch', 0.5),
  leaf('leaf', 0.3),
  shrub('shrub', 0.6),
  bark('bark', 0.6),
  rock('rock', 0.7),
  earth('earth', 1.6),
  turf('grass', 2),
  food('stucco', 0.12, grain: 0.3, stain: 0.15),
  cleanMetal('propSteel', 0.5, grain: 0.35, stain: 0.2),
  snow('stucco', 1.4, grain: 0.35, stain: 0.12),

  /// Baked enamel (a stove, a fridge): smooth, a little yellowed, a chip
  /// here and there.
  enamel('stucco', 1.5, grain: 0.22, stain: 0.5, wear: 0.205),

  /// A drawn picture: kept, as clean print.
  picture('', 1),

  /// A blade of grass, a reed's leaf: its own drawn streaks, laid along
  /// it, in a leaf's green.
  blade('', 1);

  const RealStuff(
    this.tile,
    this.metres, {
    this.grain = 1,
    this.wear = 0,
    this.stain = 1,
  });
  final String tile;
  final double metres, grain, wear, stain;

  /// Whether its own picture is kept, laid as it was drawn.
  bool get drawn => tile.isEmpty;

  /// Its texture's id.
  String get texture => 'rl_$name';
}

/// Texels across a stuff's texture.
const realTextureSize = 128;

double _hash(int x, int y, int s) {
  var h = (x * 374761393 + y * 668265263 + s * 1274126177) & 0x7fffffff;
  h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff;
  return ((h ^ (h >> 16)) & 0xffff) / 65535;
}

/// Smooth noise, 0..1, repeating every [n] cells.
double realNoise(double x, double y, int n, int seed) {
  final xi = x.floor(), yi = y.floor();
  double at(int a, int b) => _hash(a % n, b % n, seed);
  double ease(double t) => t * t * (3 - 2 * t);
  final fx = ease(x - xi), fy = ease(y - yi);
  final a = at(xi, yi) * (1 - fx) + at(xi + 1, yi) * fx;
  final b = at(xi, yi + 1) * (1 - fx) + at(xi + 1, yi + 1) * fx;
  return a * (1 - fy) + b * fy;
}

int _rgb(num r, num g, num b) =>
    0xFF000000 |
    r.round().clamp(0, 255) << 16 |
    g.round().clamp(0, 255) << 8 |
    b.round().clamp(0, 255);

int _mix(int a, int b, double k) => _rgb(
  (a >> 16 & 255) * (1 - k) + (b >> 16 & 255) * k,
  (a >> 8 & 255) * (1 - k) + (b >> 8 & 255) * k,
  (a & 255) * (1 - k) + (b & 255) * k,
);

/// [a] (its alpha kept) [k] times as bright.
int realTimes(int a, double k) =>
    (a & 0xFF000000) |
    (_rgb((a >> 16 & 255) * k, (a >> 8 & 255) * k, (a & 255) * k) & 0xFFFFFF);

(double, double, double) _hsl(int c) {
  final r = (c >> 16 & 255) / 255,
      g = (c >> 8 & 255) / 255,
      b = (c & 255) / 255;
  final hi = math.max(r, math.max(g, b)), lo = math.min(r, math.min(g, b));
  final l = (hi + lo) / 2, d = hi - lo;
  if (d < 1e-4) return (0, 0, l);
  final s = l > 0.5 ? d / (2 - hi - lo) : d / (hi + lo);
  final h = hi == r
      ? (g - b) / d + (g < b ? 6 : 0)
      : (hi == g ? (b - r) / d + 2 : (r - g) / d + 4);
  return (h * 60, s, l);
}

int _fromHsl(double h, double s, double l) {
  double f(double n) {
    final k = (n + h / 30) % 12;
    return l -
        s *
            math.min(l, 1 - l) *
            math.max(-1, math.min(math.min(k - 3, 9 - k), 1));
  }

  return _rgb(f(0) * 255, f(8) * 255, f(4) * 255);
}

/// [c] as a faded, natural paint: pinks and purples turn to oxide red
/// and slate, the rest keep their hue, greyed. [strong]: warning paint
/// (cones, barriers), which really is bright, only dirty.
int naturalColour(int c, {bool strong = false}) {
  var (h, s, l) = _hsl(c);
  if (h > 285 && h < 350) h = 8;
  if (h >= 245 && h <= 285) h = 215;
  // (White and grey stay white and grey; the candy colours, pure and
  // light, are the most changed: old paint is darker and duller than
  // new, and the painted highlights and shades are drawn closer
  // together, as the light is the scene's.)
  final chroma = s * (1 - (2 * l - 1).abs());
  final paint = ((chroma - 0.12) / 0.3).clamp(0.0, 1.0);
  if (!strong) l *= 1 - 0.18 * (s - 0.3).clamp(0.0, 0.7);
  s = strong
      ? math.min(s * 0.78, 0.72)
      : math.min(s * (0.75 - 0.3 * paint), h > 65 && h < 150 ? 0.4 : 0.3);
  l = strong ? 0.09 + l * 0.7 : 0.09 + l * (0.8 - 0.2 * paint);
  s = _thin(s, l, chroma * 1.15);
  return (c & 0xFF000000) |
      (_mix(
            _fromHsl(h, s, l),
            0xFF8A7C66,
            strong ? 0.06 : 0.07 + 0.07 * paint,
          ) &
          0xFFFFFF);
}

/// Painted metal and plastic: as [naturalColour], but orange and yellow
/// enamel fades to ochre, not to the brown of wood.
int _enamelColour(int c) {
  final (h, s, l) = _hsl(c);
  final old = naturalColour(c);
  if (h < 12 || h > 58) return old;
  final chroma = s * (1 - (2 * l - 1).abs());
  final pure = ((chroma - 0.35) / 0.2).clamp(0.0, 1.0);
  return (c & 0xFF000000) | (_mix(old, goodsColour(c), 0.55 * pure) & 0xFFFFFF);
}

/// [s], or less where lightness [l] would make it more colourful than
/// [most]: a white made darker stays white.
double _thin(double s, double l, double most) =>
    math.min(s, most / math.max(1e-3, 1 - (2 * l - 1).abs()));

/// [c] as something bought is: a tool, a toy, a can, a painted machine, a
/// printed box. Its own hue, its ink or plastic only a little duller than
/// a drawing's.
int goodsColour(int c) {
  final (h, s, l) = _hsl(c);
  final chroma = s * (1 - (2 * l - 1).abs());
  final to = 0.05 + l * 0.86;
  return (c & 0xFF000000) |
      (_mix(
            _fromHsl(h, _thin(math.min(s * 0.8, 0.66), to, chroma), to),
            0xFF8A7C66,
            0.05,
          ) &
          0xFFFFFF);
}

/// The paint, plastic and leather of a car or an Item Creator item
/// ([realisticPage]): any colour a game or a person picked is still that
/// colour, as it is out of doors after some years.
int agedColour(int c) {
  final (h, s, l) = _hsl(c);
  final chroma = s * (1 - (2 * l - 1).abs());
  final to = 0.04 + l * 0.8;
  return (c & 0xFF000000) |
      (_mix(
            _fromHsl(h, _thin(math.min(s * 0.66, 0.5), to, chroma * 0.9), to),
            0xFF8A7C66,
            0.07,
          ) &
          0xFFFFFF);
}

/// Food keeps its colour: only the brightest is a little calmer.
int _foodColour(int c) {
  final (h, s, l) = _hsl(c);
  final chroma = s * (1 - (2 * l - 1).abs());
  final to = 0.03 + l * 0.92;
  return _fromHsl(h, _thin(math.min(s * 0.88, 0.78), to, chroma), to);
}

int _snowColour(int c) {
  final l = _hsl(c).$3;
  return _mix(0xFF9FAAB8, 0xFFF4F5F5, ((l - 0.35) / 0.6).clamp(0.0, 1.0));
}

/// The groups of the catalogue whose things are bought goods or painted
/// machines ([goodsColour]), not old furniture and buildings.
const _goodsGroups = {
  'Electronics', 'Small things', 'Clothes', 'Arcade', 'Rides', 'Shop', //
  'Games',
  'Bathroom',
  'Laundry',
  'Office',
  'Garage tools',
  'Beach',
  'Winter',
  'Industrial',
  'Track',
  'Road signs',
};

final _kinds = <String, String>{};

/// 'food', 'goods' or '' for an object of [type].
String _kindOf(String type) => _kinds[type] ??= () {
  final t = roomObjectType(type);
  if (t == null) return '';
  if (type == 'hlFruitCrate') return 'food';
  if (t.group == 'Small things' &&
      ['bk', 'fd', 'ck', 'ch'].any(type.startsWith)) {
    return 'food';
  }
  return _goodsGroups.contains(t.group) ? 'goods' : '';
}();

int _woodColour(int c) {
  final l = _hsl(c).$3;
  return _mix(0xFF3E2F25, 0xFFA38562, ((l - 0.15) / 0.6).clamp(0.0, 1.0));
}

/// The photo textures that are a material, not a drawing: what each is.
/// (`worn` and `ph_enamel` are paint: on wood or metal by what they are
/// part of.)
const _stuffByTexture = <String, RealStuff>{
  'wood': RealStuff.wood,
  'ph_gunmetal': RealStuff.steel,
  'ph_silver_chrome': RealStuff.steel,
  'ph_brass': RealStuff.brass,
  'ph_gold': RealStuff.brass,
  'ph_rubber': RealStuff.rubber,
  'ph_plastic': RealStuff.plastic,
  'ph_acrylic': RealStuff.plastic,
  'ph_board': RealStuff.wood,
  'ph_paper': RealStuff.paper,
  'ph_leather': RealStuff.leather,
  'np_boards': RealStuff.boards,
  'np_concrete': RealStuff.concrete,
  'np_bark': RealStuff.bark,
  'np_rock': RealStuff.rock,
  'np_earth': RealStuff.earth,
  'np_turf': RealStuff.turf,
  'np_leaf': RealStuff.leaf,
  'np_needle': RealStuff.shrub,
  'np_shrub': RealStuff.shrub,
  'np_thatch': RealStuff.straw,
  'nt_bark': RealStuff.bark,
  'nt_rock': RealStuff.rock,
  'nt_leaf': RealStuff.leaf,
  'nt_frond': RealStuff.leaf,
  'nt_blade': RealStuff.blade,
  'nt_needle': RealStuff.shrub,
  'dg_wood': RealStuff.wood,
  'dg_cardboard': RealStuff.card,
  'dg_chip': RealStuff.paintedMetal,
  'dg_paint': RealStuff.paintedMetal,
  'dg_steel': RealStuff.steel,
  'dg_rust': RealStuff.rust,
  'dg_tread': RealStuff.tread,
  'dg_concrete': RealStuff.concrete,
  'bk_wicker': RealStuff.straw,
  'bk_paper': RealStuff.paper,
  'ag_brushed': RealStuff.steel,
};

/// Pictures painted on a thing (stars and bolts on a door, a locker, a
/// claw machine), and what the thing under the paint is made of: in the
/// realistic look the same drawing, on that ([paintedPicture]).
const realPaintedOn = <String, RealStuff>{
  'kt_fridge_main': RealStuff.paintedMetal,
  'kt_fridge_top': RealStuff.paintedMetal,
  'kt_door_star': RealStuff.paintedWood,
  'kt_door_bolt': RealStuff.paintedWood,
  'kt_range_side': RealStuff.paintedMetal,
  'kt_range_splash': RealStuff.paintedMetal,
  'kt_chair_back': RealStuff.paintedWood,
  'kt_chair_seat': RealStuff.paintedWood,
  'kt_table_edge': RealStuff.steel,
  'kt_pot': RealStuff.ceramic,
  'gr_locker_pink': RealStuff.paintedMetal,
  'gr_locker_teal': RealStuff.paintedMetal,
  'gr_locker_lime': RealStuff.paintedMetal,
  'gr_arcade_side_star': RealStuff.paintedMetal,
  'gr_arcade_side_flame': RealStuff.paintedMetal,
  'gr_vend_side': RealStuff.paintedMetal,
  'gr_bench_top': RealStuff.wood,
  'gr_can_bolt': RealStuff.paintedMetal,
  'gr_can_star': RealStuff.paintedMetal,
  'gr_can_drip': RealStuff.paintedMetal,
  'gr_sofa_tape': RealStuff.cloth,
  'gr_pillow_check': RealStuff.cloth,
  'deck_alien': RealStuff.paintedWood,
  'deck_star': RealStuff.paintedWood,
  'deck_wave': RealStuff.paintedWood,
  'ac_clg_front_blank': RealStuff.paintedMetal,
  'ac_clg_side_blank': RealStuff.paintedMetal,
  'ac_cnd_front_blank': RealStuff.paintedMetal,
  'ac_sqt_front_blank': RealStuff.paintedMetal,
  'ac_twn_front_blank': RealStuff.paintedMetal,
  'rd_tail': RealStuff.paintedMetal,
  'rd_tail_cream': RealStuff.paintedMetal,
  'rd_tail_lilac': RealStuff.paintedMetal,
  'rd_tail_mustard': RealStuff.paintedMetal,
  'rd_tail_pink': RealStuff.paintedMetal,
  'rd_tail_teal': RealStuff.paintedMetal,
};

/// Those of them on goods and machines, whose ground keeps its colour.
const _goodsPictures = ['gr_arcade', 'gr_vend', 'gr_can', 'ac_', 'rd_'];

/// What wooden things' names say (paint on them is paint on wood).
const _wooden = [
  'chair', 'table', 'cabinet', 'bedside', 'shelf', 'shelves', 'dresser', //
  'wardrobe', 'bench', 'crate', 'door', 'bed', 'stool', 'desk', 'bookcase',
  'fence', 'drawer', 'cupboard', 'stall', 'cart', 'sign',
];

/// What surface a part is: [texture] (null: flat colour) of an object of
/// type [type] (lower or mixed case; '': part of the building), in
/// [colour].
RealStuff realStuffOf(String type, String? texture, int colour) {
  final t = type.toLowerCase();
  bool on(String s) => t.contains(s);
  if (texture != null) {
    // (A colourway's repainted picture, `<id>@<colour>`, is as its own.)
    final id = texture.split('@').first;
    // (A realistic thing says what it is made of.)
    if (id.startsWith('rl_')) return _byTexture[id] ?? RealStuff.plastic;
    if (id == 'snow') return RealStuff.snow;
    if (id == 'worn' || id == 'ph_enamel') {
      return _wooden.any(on) ? RealStuff.paintedWood : RealStuff.paintedMetal;
    }
    if (_stuffByTexture[id] case final s?) {
      // (Something bought is newer than an old house's fittings.)
      final kind = _kindOf(type);
      if (kind == 'goods' && s == RealStuff.steel) return RealStuff.cleanMetal;
      if (kind != '' && s == RealStuff.paper) return RealStuff.food;
      return _painted(s, colour);
    }
    // (The rest of the owner's photo tiles are cloths.)
    if (id.startsWith('ph_')) return RealStuff.cloth;
    return RealStuff.picture;
  }
  if (_kindOf(type) == 'food') return RealStuff.food;
  final (h, s, l) = _hsl(colour);
  final green = h > 70 && h < 170 && s > 0.15;
  final bed = on('bed') && !on('bedside');
  if (bed || on('rug') || on('sofa') || on('armchair') || on('curtain')) {
    return s < 0.6 && h > 14 && h < 45 && l < 0.45
        ? RealStuff.wood
        : RealStuff.cloth;
  }
  if (['flower', 'tulip', 'dais', 'grass', 'reed', 'fern'].any(on)) {
    return RealStuff.leaf;
  }
  if (on('plant') || on('tree') || on('bush')) {
    if (green) return RealStuff.leaf;
    return h > 14 && h < 45 && l < 0.4 ? RealStuff.bark : RealStuff.ceramic;
  }
  if (on('urn') || on('mug') || on('vase') || on('pot')) {
    return RealStuff.ceramic;
  }
  if (h > 14 && h < 45 && s > 0.18 && s < 0.68 && l < 0.68) {
    return RealStuff.wood;
  }
  if (s < 0.18) return l > 0.78 ? RealStuff.ceramic : RealStuff.steel;
  if (_wooden.any(on)) return RealStuff.paintedWood;
  return RealStuff.plastic;
}

/// [s], or the paint on it when [colour] is none its own could be (blue
/// boards, a white picket), or hay when leaves are yellow.
RealStuff _painted(RealStuff s, int colour) {
  final (h, sat, l) = _hsl(colour);
  switch (s) {
    case RealStuff.wood || RealStuff.boards:
      final woody = h > 8 && h < 58;
      if ((sat > 0.2 && !woody) ||
          l > 0.72 && _hsl(colour).$2 * (1 - (2 * l - 1).abs()) < 0.16) {
        return RealStuff.paintedWood;
      }
    default:
  }
  return s;
}

/// A leaf's or a petal's colour.
int _leafColour(int c) {
  final (h, s, _) = _hsl(c);
  if (h > 62 && h < 185 || s < 0.12) {
    return _mix(naturalColour(c), 0xFF5E6B3C, 0.5);
  }
  // (Petals, blossom, autumn: their own colour, dusty.)
  return _mix(naturalColour(c, strong: true), naturalColour(c), 0.45);
}

/// The colour a surface of [s] gets for the creator's colour [c], on an
/// object of [type].
int realColourOf(RealStuff s, int c, String type) {
  // (A realistic thing's colours are real ones already.)
  if (roomObjectType(type)?.isRealistic ?? false) return c;
  final t = type.toLowerCase();
  final warning =
      t.contains('barri') ||
      t.contains('cone') ||
      t.contains('warn') ||
      t.contains('hydrant') ||
      t.contains('bollard') ||
      t.contains('chevron') ||
      t.contains('chock') ||
      t.contains('postbox') ||
      t.contains('trafficlight') ||
      t.contains('extinguisher');
  final kind = _kindOf(type);
  final food = kind == 'food', goods = kind == 'goods' && !warning;
  return switch (s) {
    RealStuff.snow => _snowColour(c),
    RealStuff.food => _foodColour(c),
    RealStuff.cleanMetal => goodsColour(c),
    RealStuff.picture =>
      c & 0xFFFFFF == 0xFFFFFF
          ? c
          : food
          ? _foodColour(c)
          : goods
          ? goodsColour(c)
          : _mix(naturalColour(c), 0xFFFFFFFF, 0.12),
    RealStuff.ceramic ||
    RealStuff.plastic ||
    RealStuff.cloth ||
    RealStuff.paper ||
    RealStuff.paintedMetal ||
    RealStuff.paintedWood when goods || food => goodsColour(c),
    RealStuff.wood || RealStuff.boards => _woodColour(c),
    RealStuff.bark => _mix(naturalColour(c), 0xFF5A4838, 0.5),
    RealStuff.card => _mix(naturalColour(c), 0xFFA8875E, 0.5),
    RealStuff.straw => _mix(naturalColour(c), 0xFFA88E60, 0.5),
    RealStuff.leaf || RealStuff.shrub => _leafColour(c),
    // (Its picture is nearly white: the green is all the colour's.)
    RealStuff.blade => _mix(naturalColour(c), 0xFF7F8A52, 0.25),
    RealStuff.steel ||
    RealStuff.tread => _mix(naturalColour(c), 0xFF8E8A84, 0.35),
    RealStuff.brass => _mix(naturalColour(c), 0xFF8E7444, 0.6),
    RealStuff.rust => _mix(naturalColour(c), 0xFF7A5238, 0.5),
    RealStuff.rock ||
    RealStuff.concrete => _mix(naturalColour(c), 0xFF8C857A, 0.3),
    RealStuff.paintedMetal ||
    RealStuff.plastic when !warning => _enamelColour(c),
    _ => naturalColour(c, strong: warning),
  };
}

final _byTexture = {for (final s in RealStuff.values) s.texture: s};

/// Whether [a] is [b] in more or less light: one paint.
bool _sameColour(int a, int b) {
  final (h, s, l) = _hsl(a);
  final (g, t, k) = _hsl(b);
  if (s < 0.15 || t < 0.15) {
    return s < 0.15 && t < 0.15 && (l - k).abs() < 0.25;
  }
  final d = (h - g).abs();
  return math.min(d, 360 - d) < 18 && (l - k).abs() < 0.35;
}

/// The commonest colour of drawn picture [id] (what those of
/// [realPaintedOn] have for their ground).
int pictureColour(String id) => _common[id] ??= () {
  final t = roomTextures[id];
  if (t == null) return 0xFFFFFFFF;
  final count = <int, int>{};
  for (var i = 0; i < t.pixels.length; i++) {
    if (t.clear[i] == 1) continue;
    count[t.pixels[i]] = (count[t.pixels[i]] ?? 0) + 1;
  }
  if (count.isEmpty) return 0xFFFFFFFF;
  return count.entries.reduce((a, b) => a.value >= b.value ? a : b).key;
}();
final _common = <String, int>{};

/// The colour that texture [id] itself is, all of it together, where it
/// is a material with a colour of its own (null: grey, its parts' own
/// colours tint it).
int? realTextureTint(String? id) {
  if (id == null || !_stuffByTexture.containsKey(id.split('@').first)) {
    return null;
  }
  return _tints.putIfAbsent(id, () {
    final px = roomTextures[id]?.pixels;
    if (px == null) return null;
    var r = 0, g = 0, b = 0;
    for (final c in px) {
      r += c >> 16 & 255;
      g += c >> 8 & 255;
      b += c & 255;
    }
    final n = px.length;
    final hi = math.max(r, math.max(g, b)), lo = math.min(r, math.min(g, b));
    return (hi - lo) / n < 30 ? null : _rgb(r / n, g / n, b / n);
  });
}

final _tints = <String, int?>{};

/// [a] seen through [b] (both opaque).
int realTinted(int a, int b) => _rgb(
  (a >> 16 & 255) * (b >> 16 & 255) / 255,
  (a >> 8 & 255) * (b >> 8 & 255) / 255,
  (a & 255) * (b & 255) / 255,
);

double Function(double x, double y) _tileAt(String name) {
  final (size, tile) = naturePhotoTile(name) ?? dungeonPhotoTile(name)!;
  double at(int a, int b) => (tile[(b % size) * size + a % size] - 128) / 128;
  return (u, v) {
    final x = u * size, y = v * size;
    final xi = x.floor(), yi = y.floor(), fx = x - xi, fy = y - yi;
    return (at(xi, yi) * (1 - fx) + at(xi + 1, yi) * fx) * (1 - fy) +
        (at(xi, yi + 1) * (1 - fx) + at(xi + 1, yi + 1) * fx) * fy;
  };
}

/// Stuff [s]'s texture: near white (a part's colour tints it), the
/// photo's grain, stains, and brown where its paint is worn through.
Uint32List _stuffPixels(RealStuff s) {
  const n = realTextureSize;
  final g = _tileAt(s.tile);
  final out = Uint32List(n * n);
  for (var y = 0; y < n; y++) {
    for (var x = 0; x < n; x++) {
      final u = x / n, v = y / n;
      final grain = g(u, v);
      final stain =
          realNoise(u * 4, v * 4, 4, 1) * 0.6 +
          realNoise(u * 9, v * 9, 9, 2) * 0.4;
      final fine = realNoise(u * 24, v * 24, 24, 3);
      final k = (1 + grain * s.grain) * (1 + (stain * 0.34 - 0.17) * s.stain);
      var c = _rgb(238 * k, 238 * k, 236 * k);
      c = _mix(c, 0xFF6E6152, (0.5 - stain).clamp(0.0, 0.3) * 0.6 * s.stain);
      if (s.wear > 0) {
        final bare =
            ((s.wear - (stain * 0.62 + fine * 0.38) - grain * 0.12) * 14).clamp(
              0.0,
              1.0,
            );
        final w = 0.8 + fine * 0.5 + grain;
        c = _mix(c, _rgb(0xA0 * w, 0x74 * w, 0x56 * w), bare * 0.85);
      }
      out[y * n + x] = c;
    }
  }
  return out;
}

final _made = <String, RoomTexture>{};

/// The realistic look's texture [id] (`rl_<stuff>`, or `rp_<id>`: drawn
/// picture `<id>` as print), made once and kept. Null: not one of them.
RoomTexture? realisticTexture(String id) {
  if (_made[id] case final t?) return t;
  if (id.startsWith('rl_')) {
    final s = RealStuff.values.where((s) => s.texture == id).firstOrNull;
    if (s == null || s == RealStuff.picture) return null;
    return _made[id] = RoomTexture.made(
      id,
      realTextureSize,
      realTextureSize,
      () => _stuffPixels(s),
    );
  }
  if (!id.startsWith('rp_')) return null;
  // (A mural: its own paint, faded.)
  if (muralTexture(id.substring(3)) case final t?) {
    return _made[id] = RoomTexture.derived(id, t, (px) {
      final faded = <int, int>{};
      for (var i = 0; i < px.length; i++) {
        final c = px[i];
        px[i] =
            (c & 0xFF000000) |
            (faded[c | 0xFF000000] ??= goodsColour(c | 0xFF000000)) & 0xFFFFFF;
      }
      return px;
    });
  }
  // (A tall window's glass: painted glass in both looks.)
  if (windowGlassTexture(id.substring(3)) case final glass?) return glass;
  final from = roomTextures[id.substring(3)];
  if (from == null) return null;
  final own = id.substring(3).split('@').first;
  final cut = from.clear;
  // (Drawn for a realistic thing: as it is.)
  if (own.startsWith('re_')) {
    return _made[id] = RoomTexture.printed(
      id,
      from.w,
      from.h,
      () => (from.pixels, cut),
    );
  }
  if (posterPrint(own) case final draw?) {
    final k = drawnTimes(from.w, from.h);
    final w = from.w * k, h = from.h * k;
    return _made[id] = RoomTexture.made(id, w, h, () => draw(w, h));
  }
  if (own.startsWith('sticker_') || own.startsWith('decal_stickers')) {
    final k = drawnTimes(from.w, from.h);
    return _made[id] = RoomTexture.printed(
      id,
      from.w * k,
      from.h * k,
      () => vinylPicture(from.pixels, cut, from.w, from.h, goodsColour),
    );
  }
  if (realPaintedOn[own] case final stuff?) {
    final k = drawnTimes(from.w, from.h);
    final goods = _goodsPictures.any(own.startsWith);
    final deck = own.startsWith('deck_');
    final base = pictureColour(id.substring(3));
    return _made[id] = RoomTexture.printed(
      id,
      from.w * k,
      from.h * k,
      () => paintedPicture(
        from.pixels,
        cut,
        from.w,
        from.h,
        // (A deck is its picture, all of it.)
        ground: (c) => deck || !_sameColour(c, base)
            ? null
            : goods
            ? goodsColour(c)
            : realColourOf(stuff, c, ''),
        ink: goodsColour,
        stuff: realisticTexture(stuff.texture)!.pixels,
        across: stuff.metres * 64,
      ),
    );
  }
  // (What is painted on furniture is muted with it; what is printed, or
  // on goods, keeps its ink.)
  final old = _oldPictures.any(own.startsWith) && !_sprayed.any(own.contains);
  final sign = own.startsWith('road_sign');
  final spill = own.contains('spill') || own.contains('splat');
  final food = _foodPictures.any(own.startsWith);
  // (Something spilled is oil or dirty water, not paint.)
  int ink(int c) {
    final real = spill
        ? _mix(naturalColour(c), 0xFF35302B, 0.72)
        : food
        ? _foodColour(c)
        : old
        ? _mix(naturalColour(c, strong: true), naturalColour(c), 0.55)
        : sign
        ? _mix(c, goodsColour(c), 0.6)
        : goodsColour(c);
    return (c & 0xFF000000) | (real & 0xFFFFFF);
  }

  final (w, h) = printedSize(from.w, from.h);
  return _made[id] = RoomTexture.printed(id, w, h, () {
    final (_, _, px, clear) = printedPicture(
      from.pixels,
      from.clear,
      from.w,
      from.h,
      ink,
    );
    return (px, clear);
  });
}

/// The drawn pictures (by how their names start) that are on furniture,
/// walls and cloth, muted as those are.
const _oldPictures = [
  'kt_', 'gr_', 'quilt', 'pillow', 'beanbag', 'bb_', 'rug', 'graffiti', //
  'decal', 'pd_', 'dg_', 'hm_', 'nt_', 'ac_brick', 'gt_',
];

/// Tags and drips on a wall: spray paint, which stays bright.
const _sprayed = ['graffiti', 'mural', '_tag', '_drip'];

/// Food's.
const _foodPictures = ['bk_', 'fd_', 'ck_', 'ch_'];

/// Finish [f]'s picture [px] in the realistic look: its own planks,
/// tiles or paper, muted, its texels blended (at least
/// [realTextureSize] across), under a photo's fine grain. No big
/// blotches: they would repeat across a wall. [material]: what it is on
/// (`building:<photo tile>_<colour>`: the tile itself, blended).
(RoomFinish, Uint32List) realisticFinish(
  RoomFinish f,
  Uint32List px, {
  String material = '',
}) {
  final wall = RegExp(r'^building:(\w+)_([0-9A-Fa-f]{6})$')
      .firstMatch(material);
  if (wall != null && naturePhotoTile(wall[1]!) != null) {
    return _buildingPicture(f, wall[1]!, int.parse(wall[2]!, radix: 16));
  }
  // (A terrain's borders are made of the realistic grounds already:
  // [realisticGroundTexel].)
  // (The ground past an area's edge too: area_backdrop_build.dart.)
  if (material.startsWith('terrain:') || material.startsWith('backdrop:')) {
    return (f, px);
  }
  final from = f.size;
  var k = 1;
  while (from * k < realTextureSize) {
    k *= 2;
  }
  final n = from * k;
  final id = '${f.id} ${f.label}'.toLowerCase();
  final wood = [
    'oak', 'board', 'plank', 'parquet', 'wood', 'beam', 'pine', //
  ].any(id.contains);
  final stone = f.uses.contains(FinishUse.floor) && !wood;
  final g = _tileAt(wood ? 'propWood' : (stone ? 'earth' : 'stucco'));
  // (A wall's plaster only just shows; boards and stone more.)
  final grain = wood ? 0.3 : (stone ? 0.35 : 0.13);
  final memo = <int, int>{};
  final muted = [
    for (final c in px)
      memo[c] ??= wood
          ? _mix(naturalColour(c), _woodColour(c), 0.35)
          : naturalColour(c),
  ];
  final out = Uint32List(n * n);
  for (var y = 0; y < n; y++) {
    for (var x = 0; x < n; x++) {
      // (Between the middles of its texels.)
      final sx = (x + 0.5) / k - 0.5, sy = (y + 0.5) / k - 0.5;
      final xi = sx.floor(), yi = sy.floor();
      int at(int a, int b) => muted[(b % from) * from + a % from];
      final fx = sx - xi, fy = sy - yi;
      final c = k == 1
          ? at(x, y)
          : _mix(
              _mix(at(xi, yi), at(xi + 1, yi), fx),
              _mix(at(xi, yi + 1), at(xi + 1, yi + 1), fx),
              fy,
            );
      final u = x / n, v = y / n;
      final fine = realNoise(u * 32, v * 32, 32, 7) - 0.5;
      out[y * n + x] = realTimes(c, 1 + g(u, v) * grain + fine * 0.06);
    }
  }
  return (f.sized(n), out);
}

/// Outdoor ground's texel [c] in the realistic look, as [realisticFinish]
/// has it in the ground's sheet, ([u], [v]) of the way over that sheet.
int realisticGroundTexel(int c, double u, double v) {
  final fine = realNoise(u * 32, v * 32, 32, 7) - 0.5;
  return realTimes(
    naturalColour(c),
    1 + (_earth ??= _tileAt('earth'))(u, v) * 0.35 + fine * 0.06,
  );
}

double Function(double, double)? _earth;

/// A building's wall, trim or door: photo tile [tile] in colour [rgb],
/// weathered.
(RoomFinish, Uint32List) _buildingPicture(RoomFinish f, String tile, int rgb) {
  final n = math.max(realTextureSize, naturePhotoTile(tile)!.$1);
  final g = _tileAt(tile);
  final glass = tile == 'glass';
  final base = glass
      ? _mix(naturalColour(0xFF000000 | rgb), 0xFF23282C, 0.5)
      : _mix(naturalColour(0xFF000000 | rgb), 0xFF7A746A, 0.3);
  // (Bare concrete is the stained one; painted walls are kept up.)
  final kept = tile == 'concrete' ? 1.0 : 0.6;
  final out = Uint32List(n * n);
  for (var y = 0; y < n; y++) {
    for (var x = 0; x < n; x++) {
      final u = x / n, v = y / n;
      final stain =
          realNoise(u * 5, v * 5, 5, 11) * 0.6 +
          realNoise(u * 13, v * 13, 13, 12) * 0.4;
      final c = realTimes(
        base,
        // (Glass is smooth: hardly any of its tile's grain, or it is cloth.)
        (1 + g(u, v) * (glass ? 0.12 : 1.05) * kept) *
            (1 + (stain * 0.28 - 0.14) * kept),
      );
      final dirt =
          (0.52 - stain).clamp(0.0, 0.3) * (glass ? 0.3 : 0.9 * kept * kept);
      out[y * n + x] = _mix(c, 0xFF4E4236, dirt);
    }
  }
  return (f.sized(n), out);
}
