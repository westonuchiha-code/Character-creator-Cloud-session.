/// Elements: what turns a plain monster into a fire, water, poison,
/// electric or rock one.
/// Three choices that mix freely, each its own slot:
///
/// - a skin ([elementSkinSlot]): painted over the monster's own page,
///   with a second picture of only what glows ([ElementPaint.glow]);
/// - parts ([elementPartsSlot]): flames that stand on its body, each on a
///   joint of its own, so every move carries them, burning
///   ([elementFlames], [burnClips]);
/// - an effect that stays on it ([elementEffectSlot], [elementEffects]):
///   vfx_kit's own, played round and round where it says.
///
/// Every option belongs to one element ([elementOf]), so another element
/// is more options here, and another kind of monster takes one by adding
/// its slots, sliders and channels (fire's [elementSlots]; [waterSlots])
/// to its registry and saying where its skin and its parts go
/// ([ElementPatch], [ElementSeat]).
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart'
    show TexRect, mixColor, photoTile, shadeColor;
import 'package:engine3d/engine3d.dart';
import 'package:vfx_kit/vfx_kit.dart' as vfx;

import 'design.dart';
import 'mesher.dart';
import 'model.dart';
import 'registry.dart';
import 'rock.dart';

const elementArea = MonsterArea('element', 'Element', 'full');

const elementSkinSlot = MonsterSlot('elementSkin', 'Element skin', [
  MonsterOption('none', 'None'),
  MonsterOption('fireEmbers', 'Fire: embers in the fur'),
  MonsterOption('fireCracks', 'Fire: glowing lava cracks'),
], area: 'element');

const elementPartsSlot = MonsterSlot('elementParts', 'Element parts', [
  MonsterOption('none', 'None'),
  MonsterOption('fireTail', 'Fire: flames on the tail'),
  MonsterOption('fireBack', 'Fire: flames along the back'),
  MonsterOption('fireBackTail', 'Fire: back and tail'),
  MonsterOption('fireAll', 'Fire: back, tail and paws'),
], area: 'element');

const elementEffectSlot = MonsterSlot('elementEffect', 'Element effect', [
  MonsterOption('none', 'None'),
  MonsterOption('fireEmbers', 'Fire: embers rising off it'),
], area: 'element');

const elementSlots = [elementSkinSlot, elementPartsSlot, elementEffectSlot];

const elementSliders = [
  MonsterSlider(
    'elementSize',
    'Flame size',
    min: 0.5,
    max: 1.8,
    start: 1.0,
    area: 'element',
  ),
];

/// Water: what a drowned thing brings up with it.
const waterSkinSlot = MonsterSlot('elementSkin', 'Element skin', [
  MonsterOption('none', 'None'),
  MonsterOption('waterSpots', 'Water: wet, with deep-sea lights'),
  MonsterOption('waterRipple', 'Water: light rippling through it'),
], area: 'element');

const waterPartsSlot = MonsterSlot('elementParts', 'Element parts', [
  MonsterOption('none', 'None'),
  MonsterOption('waterWeed', 'Water: weed hanging off it'),
  MonsterOption('waterJets', 'Water: vents blowing water'),
  MonsterOption('waterAll', 'Water: weed and vents'),
], area: 'element');

const waterEffectSlot = MonsterSlot('elementEffect', 'Element effect', [
  MonsterOption('none', 'None'),
  MonsterOption('waterDrips', 'Water: dripping wet'),
  MonsterOption('waterFroth', 'Water: froth at the mouth'),
  MonsterOption('waterBoth', 'Water: dripping and frothing'),
], area: 'element');

const waterSlots = [waterSkinSlot, waterPartsSlot, waterEffectSlot];

/// Poison: what grows on something that has been rotting in the dark.
const poisonSkinSlot = MonsterSlot('elementSkin', 'Element skin', [
  MonsterOption('none', 'None'),
  MonsterOption('poisonVeins', 'Poison: glowing veins'),
  MonsterOption('poisonSores', 'Poison: mould and weeping sores'),
], area: 'element');

const poisonPartsSlot = MonsterSlot('elementParts', 'Element parts', [
  MonsterOption('none', 'None'),
  MonsterOption('poisonVines', 'Poison: thorny creepers hanging off it'),
  MonsterOption('poisonPlumes', 'Poison: spores blowing off the cap'),
  MonsterOption('poisonAll', 'Poison: creepers and spores'),
], area: 'element');

const poisonEffectSlot = MonsterSlot('elementEffect', 'Element effect', [
  MonsterOption('none', 'None'),
  MonsterOption('poisonSpores', 'Poison: spores drifting round it'),
  MonsterOption('poisonDrool', 'Poison: slime from the mouth'),
  MonsterOption('poisonBoth', 'Poison: spores and slime'),
], area: 'element');

const poisonSlots = [poisonSkinSlot, poisonPartsSlot, poisonEffectSlot];

const poisonSliders = [
  MonsterSlider(
    'elementSize',
    'Creeper and spore size',
    min: 0.5,
    max: 1.8,
    start: 1.0,
    area: 'element',
  ),
];

/// Electric: each animal shows it its own way, and in the parts that would
/// have it. A scorpion makes it: a spark across the gap of its pincers when
/// they work, a sting full of light. A dog was struck by lightning, and has
/// it between its teeth. A slime has the living light of something from the
/// deep sea. Sparks come at moments of a move ([ElementSpark]), never all
/// the time.
const _electricSparks = MonsterOption(
  'electricSparks',
  'Electric: a spark off it now and then',
);

const dogElementSlots = [
  MonsterSlot('elementSkin', 'Element skin', [
    MonsterOption('none', 'None'),
    MonsterOption('electricScars', 'Electric: an old lightning scar'),
  ], area: 'element'),
  MonsterSlot('elementParts', 'Element parts', [
    MonsterOption('none', 'None'),
    MonsterOption('electricBite', 'Electric: sparks between its teeth'),
    MonsterOption('electricBristles', 'Electric: scruff rises when it fights'),
    MonsterOption(
      'electricCrackle',
      'Electric: current runs up its back into its bite',
    ),
    MonsterOption('electricStorm', 'Electric: scruff, back and teeth'),
  ], area: 'element'),
  MonsterSlot('elementEffect', 'Element effect', [
    MonsterOption('none', 'None'),
    _electricSparks,
  ], area: 'element'),
];

/// (A scorpion's or a crab's: water, electric, and rock.)
const scorpionCrabElementSlots = [
  MonsterSlot('elementSkin', 'Element skin', [
    MonsterOption('none', 'None'),
    MonsterOption('waterSpots', 'Water: wet, with deep-sea lights'),
    MonsterOption('waterRipple', 'Water: light rippling through it'),
    MonsterOption('electricBands', 'Electric: lightning colours'),
    MonsterOption('electricSeams', 'Electric: current alight in its joints'),
    MonsterOption('rockMade', 'Rock: made out of stones'),
    ...rockSkins,
  ], area: 'element'),
  MonsterSlot('elementParts', 'Element parts', [
    MonsterOption('none', 'None'),
    MonsterOption('waterWeed', 'Water: weed hanging off it'),
    MonsterOption('waterJets', 'Water: vents blowing water'),
    MonsterOption('waterAll', 'Water: weed and vents'),
    MonsterOption('electricPincers', 'Electric: sparks across its pincers'),
    MonsterOption('electricSting', 'Electric: glowing sting, zaps the ground'),
    MonsterOption('electricGlobe', 'Electric: plasma ball for a sting'),
    MonsterOption('electricStingAll', 'Electric: pincers and glowing sting'),
    MonsterOption('electricGlobeAll', 'Electric: pincers and plasma ball'),
    MonsterOption('electricArcs', 'Electric: claw to claw to sting, casting'),
    MonsterOption('rockCrystals', 'Rock: crystals growing out of it'),
    MonsterOption('rockSting', 'Rock: a crystal for a sting'),
    MonsterOption('rockCrystalAll', 'Rock: crystals, and a crystal sting'),
    MonsterOption('rockGeodes', 'Rock: geodes broken open on it'),
    MonsterOption('rockGold', "Rock: fool's gold in cubes"),
    MonsterOption('rockSlabs', 'Rock: slabs down its back'),
  ], area: 'element'),
  MonsterSlot('elementEffect', 'Element effect', [
    MonsterOption('none', 'None'),
    MonsterOption('waterDrips', 'Water: dripping wet'),
    MonsterOption('waterFroth', 'Water: froth at the mouth'),
    MonsterOption('waterBoth', 'Water: dripping and frothing'),
    _electricSparks,
  ], area: 'element'),
];

const elementPartSliders = [
  MonsterSlider(
    'elementSize',
    'Element part size',
    min: 0.5,
    max: 1.8,
    start: 1.0,
    area: 'element',
  ),
];

const slimeElementSlots = [
  MonsterSlot('elementSkin', 'Element skin', [
    MonsterOption('none', 'None'),
    MonsterOption('electricNerves', 'Electric: glowing nerves in the jelly'),
    MonsterOption('rockMade', 'Rock: made out of stones'),
    ...rockSkins,
  ], area: 'element'),
  MonsterSlot('elementParts', 'Element parts', [
    MonsterOption('none', 'None'),
    MonsterOption('electricLights', 'Electric: rows of living lights'),
    MonsterOption('rockCrystals', 'Rock: crystals growing out of it'),
    MonsterOption('rockGeodes', 'Rock: geodes broken open on it'),
    MonsterOption('rockGold', "Rock: fool's gold in cubes"),
  ], area: 'element'),
  MonsterSlot('elementEffect', 'Element effect', [
    MonsterOption('none', 'None'),
    MonsterOption('electricMotes', 'Electric: lit specks drifting round it'),
  ], area: 'element'),
];

const electricSliders = [
  MonsterSlider(
    'elementSize',
    'Spark and light size',
    min: 0.5,
    max: 1.8,
    start: 1.0,
    area: 'element',
  ),
];

const electricGlow = 0xFF4A8CFF, electricHot = 0xFFEAF6FF;

const electricChannels = [
  MonsterChannel('glow', 'Element glow', electricGlow, [
    electricGlow, 0xFF9A5CFF, 0xFFFFD42A, 0xFF20E0E8, 0xFFFF4AB0, //
    0xFF58F07A, 0xFFFF7A2A, 0xFFC8D8F0, 0xFFE8302C, 0xFF3A4CF0,
  ], area: 'colours'),
  MonsterChannel('glowHot', 'Element, brightest', electricHot, [
    electricHot, 0xFFFFFFFF, 0xFFFFF8C8, 0xFFE8D8FF, 0xFFB8FFF0, //
    0xFFFFE0F0, 0xFFD8FFC8, 0xFFFFE0B8, 0xFF9CFFF0, 0xFFFFC8C0,
  ], area: 'colours'),
];

/// The colours an element glows in: most of it, and its hottest part.
const elementGlow = 0xFFFF6A14, elementHot = 0xFFFFE27A;

const elementChannels = [
  MonsterChannel('glow', 'Element glow', elementGlow, [
    elementGlow, 0xFFE8240C, 0xFFFFA818, 0xFF38B8FF, 0xFF9A48FF, //
    0xFF40E070, 0xFFFF3C9C, 0xFFB8F0FF, 0xFFD8D0C0, 0xFF20E0C8,
  ], area: 'colours'),
  MonsterChannel('glowHot', 'Element, hottest', elementHot, [
    elementHot, 0xFFFFF6D8, 0xFFFFC030, 0xFFD8F6FF, 0xFFF0C8FF, //
    0xFFE8FF90, 0xFFFFD0E8, 0xFFFFFFFF, 0xFFFF8A30, 0xFFB0FFE8,
  ], area: 'colours'),
];

const waterGlow = 0xFF2CCFC4, waterHot = 0xFFDCFFF2;

const waterChannels = [
  MonsterChannel('glow', 'Element glow', waterGlow, [
    waterGlow, 0xFF2A7CF0, 0xFF58E890, 0xFF9A6CFF, 0xFFE84A9A, //
    0xFFB8F0FF, 0xFFE8D048, 0xFFE8503C, 0xFF7A9AA8, 0xFF3CE0F8,
  ], area: 'colours'),
  MonsterChannel('glowHot', 'Element, brightest', waterHot, [
    waterHot, 0xFFFFFFFF, 0xFFC8E8FF, 0xFFE8FFB0, 0xFFF0D8FF, //
    0xFFFFE0EC, 0xFFFFF4C0, 0xFFA8FFE0, 0xFFFFC8B0, 0xFFD0D8E0,
  ], area: 'colours'),
];

const poisonGlow = 0xFF9CE02A, poisonHot = 0xFFF4FFB4;

/// (A mushroom has a glow of its own: these have other names.)
const poisonChannels = [
  MonsterChannel('elementGlow', 'Element glow', poisonGlow, [
    poisonGlow, 0xFF40E070, 0xFFE0D828, 0xFFFF8A1F, 0xFFFF3C9C, //
    0xFF9A48FF, 0xFF20E0C8, 0xFFE8240C, 0xFF38B8FF, 0xFFD8D0C0,
  ], area: 'colours'),
  MonsterChannel('elementHot', 'Element, brightest', poisonHot, [
    poisonHot, 0xFFFFFFFF, 0xFFFFF6A0, 0xFFD8FFD0, 0xFFFFD8B0, //
    0xFFFFD0E8, 0xFFE8D0FF, 0xFFC0FFF0, 0xFFFFB090, 0xFFD0E8FF,
  ], area: 'colours'),
];

/// [d]'s element's two colours.
int _glowOf(MonsterDesign d) =>
    0xFF000000 | (d.colors['elementGlow'] ?? d.colors['glow'] ?? elementGlow);
int _hotOf(MonsterDesign d) =>
    0xFF000000 | (d.colors['elementHot'] ?? d.colors['glowHot'] ?? elementHot);

/// Which element [option] (of any of the three slots) belongs to: 'fire'
/// 'water', 'poison', 'electric' or 'rock', or null for none.
String? elementOf(String? option) => option == null
    ? null
    : const [
        'fire',
        'water',
        'poison',
        'electric',
        'rock',
      ].where(option.startsWith).firstOrNull;

String _pick(MonsterDesign d, MonsterSlot s) => d.parts[s.id] ?? 'none';

/// Whether [d] has any element at all.
bool hasElement(MonsterDesign d) =>
    elementSlots.any((s) => elementOf(_pick(d, s)) != null);

/// Whether the element colour [id] ('glow', 'glowHot', 'ore') is worn
/// anywhere on [d]: plain stone has none of them.
bool elementColourWorn(MonsterDesign d, String id) {
  final groups = elementSeatGroups(d);
  final lined = groups.contains('geode');
  if (id == 'ore') {
    return lined ||
        groups.contains('gold') ||
        _pick(d, elementSkinSlot) == 'rockGold';
  }
  return lined ||
      groups.contains('crystal') ||
      groups.contains('point') ||
      elementSlots.any(
        (s) => !const {null, 'rock'}.contains(elementOf(_pick(d, s))),
      );
}

double _smooth(double a, double b, double x) {
  final t = ((x - a) / (b - a)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

double _hash(int x, int y, int seed) {
  var h = x * 374761393 + y * 668265263 + seed * 2147483647;
  h = (h ^ (h >> 13)) * 1274126177;
  h = h ^ (h >> 16);
  return (h & 0xFFFF) / 65535.0;
}

double _noise(double x, double y, int seed, [int wrap = 0]) {
  final x0 = x.floor(), y0 = y.floor();
  final fx = _smooth(0, 1, x - x0), fy = _smooth(0, 1, y - y0);
  int wx(int v) => wrap > 0 ? v % wrap : v;
  final a = _hash(wx(x0), y0, seed), b = _hash(wx(x0 + 1), y0, seed);
  final c = _hash(wx(x0), y0 + 1, seed), d = _hash(wx(x0 + 1), y0 + 1, seed);
  return (a + (b - a) * fx) * (1 - fy) + (c + (d - c) * fx) * fy;
}

int _to15(int c) {
  int q(int v) => ((v >> 3) * 255 / 31).round();
  return 0xFF000000 |
      (q((c >> 16) & 255) << 16) |
      (q((c >> 8) & 255) << 8) |
      q(c & 255);
}

// ---------------------------------------------------------------- the skin

/// One place of a monster's page the element's skin goes over: [rect] (in
/// texels of a 128 square), [across] by [down] cells of the pattern over
/// it, [round] when its left edge meets its right, and how strong it is
/// at each place ([much]; null: all over).
///
/// [place]: where each spot of it is on the monster at rest, in cells of
/// the pattern (null: cracks run over the picture instead). Cracks are cut
/// through the monster itself, so they run on from one part into the next
/// wherever two meet. Parts on both sides share one picture: x is taken
/// as its distance from the middle.
class ElementPatch {
  const ElementPatch(
    this.rect,
    this.across,
    this.down, {
    this.round = false,
    this.much,
    this.place,
    this.seam,
  });
  final TexRect rect;
  final int across;
  final double down;
  final bool round;
  final double Function(double u, double v)? much;
  final Vector3 Function(double u, double v)? place;

  /// How near a place is to one of its joints or edges (0 far .. 1 in it):
  /// where current shows.
  final double Function(double u, double v)? seam;
}

/// Paints [d]'s element skin over [px] (a page [size] square, [scale]
/// texels a texel) on [patches], and gives back a picture of only what
/// glows, black elsewhere (null: nothing does: it has no element skin, and
/// [px] is untouched, or its skin is stone). [grain]: the photo tile its hide is grained with, which shows
/// through the electric ones.
Uint32List? paintElementSkin(
  MonsterDesign d,
  Uint32List px,
  int size,
  int scale,
  List<ElementPatch> patches, {
  List<FernRoot> struck = const [],
  String grain = 'enamel',
}) {
  final kind = _pick(d, elementSkinSlot);
  if (elementOf(kind) == null) return null;
  final glow = _glowOf(d), hot = _hotOf(d);
  final deep = shadeColor(glow, 0.34);
  final out = Uint32List(size * size)..fillRange(0, size * size, 0xFF000000);
  final crust = photoTile('rubber'), own = photoTile(grain);
  final ferns = kind == 'electricScars' || kind == 'electricNerves'
      ? _Ferns(struck, soft: kind == 'electricNerves')
      : null;
  for (final (n, p) in patches.indexed) {
    final seed = 101 + n * 17;
    final r = p.rect;
    final x0 = (r.x * scale).round(), y0 = (r.y * scale).round();
    final w = (r.w * scale).round(), h = (r.h * scale).round();
    // (Round what is one texel wide: a crack is never lost between two.)
    final texel = p.across / r.w;
    // Where a photo tile's texels lie on it: laid flat on whichever way the
    // surface faces most, so a stone has one grain on every part and never
    // runs to a point.
    (double, double) grains(double u, double v) {
      const dense = 20.0, e = 0.004;
      final place = p.place;
      if (place == null) return (u * p.across * 12, v * p.down * 12);
      final q = place(u, v);
      final n = (place(u < 0.5 ? u + e : u - e, v) - q).cross(
        place(u, v < 0.5 ? v + e : v - e) - q,
      );
      final (x, y, z) = (n.x.abs(), n.y.abs(), n.z.abs());
      return y >= x && y >= z
          ? (q.x * dense, q.z * dense)
          : x >= z
          ? (q.z * dense, q.y * dense)
          : (q.x * dense, q.y * dense);
    }

    for (var j = 0; j < h; j++) {
      for (var i = 0; i < w; i++) {
        final u = (i + 0.5) / w, v = (j + 0.5) / h;
        final at = (y0 + j) * size + x0 + i;
        final k = (p.much?.call(u, v) ?? 1.0).clamp(0.0, 1.0);
        final wrap = p.round ? p.across : 0;
        final gx = u * p.across, gy = v * p.down;
        // How hot this place is: 0 cold, 1 the middle of a crack.
        double heat;
        var char = 0.0;
        if (elementOf(kind) == 'water') {
          final q = p.place?.call(u, v);
          final x = q == null ? gx : q.x.abs();
          final (y, z) = q == null ? (gy, seed * 0.5) : (q.y, q.z);
          double wave(double f, int n) => _noise3(x * f, y * f, z * f, n);
          // Soaked: dark, with a cold shine that runs down it.
          var wet = mixColor(px[at], 0xFF041218, 0.24 * k);
          final slick = _smooth(0.66, 0.8, wave(1.7, 71)) * k;
          wet = mixColor(wet, 0xFFB8D8D8, 0.16 * slick);
          if (kind == 'waterSpots') {
            // Deep-sea lights: round, of every size, some gone out.
            final (off, id) = _stone3(x * 1.25, y * 1.25, z * 1.25, 83);
            final big = 0.13 + 0.2 * _hash(id, 5, 83);
            final lit = _hash(id, 6, 83) > 0.34 ? k : 0.0;
            final rim = 1 - _smooth(big, big + 0.1, off);
            wet = mixColor(wet, 0xFF02080C, 0.55 * rim * k);
            heat = lit * (1 - _smooth(big * 0.5, big * 0.95, off));
            heat = heat * (0.5 + 0.45 * _hash(id, 7, 83));
            heat = math.max(
              heat,
              0.2 * lit * (1 - _smooth(big, big + 0.3, off)),
            );
          } else {
            // Light coming up through water: a net of soft bright lines
            // that swells and thins.
            double bend(int n) => 0.9 * (wave(1.3, n) - 0.5);
            final edge = _crack3(x + bend(73), y + bend(74), z + bend(75), 89);
            final open = _smooth(0.3, 0.72, wave(0.5, 79)) * k;
            final line = 1 - _smooth(0.0, 0.1 + 0.16 * open, edge);
            heat =
                open *
                (0.86 * line * line + 0.12 * (1 - _smooth(0, 0.5, edge)));
          }
          var col = wet;
          if (heat > 0.02) {
            final lit = heat < 0.5
                ? mixColor(deep, glow, heat / 0.5)
                : mixColor(glow, hot, (heat - 0.5) / 0.5);
            final over = _smooth(0, 0.35, heat);
            col = mixColor(col, lit, over);
            out[at] = _to15(shadeColor(lit, over));
          }
          px[at] = _to15(col);
          continue;
        }
        if (elementOf(kind) == 'poison') {
          final q = p.place?.call(u, v);
          final x = q == null ? gx : q.x.abs();
          final (y, z) = q == null ? (gy, seed * 0.5) : (q.y, q.z);
          double wave(double f, int n) => _noise3(x * f, y * f, z * f, n);
          var sick = px[at];
          if (kind == 'poisonVeins') {
            // Veins branching under the skin, thick and thin, the flesh
            // bruised along them.
            double bend(int n) =>
                1.3 * (wave(0.9, n) - 0.5) + 0.5 * (wave(2.6, n + 9) - 0.5);
            final (bx, by, bz) = (bend(113), bend(114), bend(115));
            final wide = _crack3(
              (x + bx) * 0.42,
              (y + by) * 0.3,
              (z + bz) * 0.42,
              127,
            );
            final fine = _crack3(
              (x + by) * 1.05,
              (y + bz) * 0.8,
              (z + bx) * 1.05,
              131,
            );
            final live = _smooth(0.34, 0.66, wave(0.45, 119)) * k;
            final trunk = 1 - _smooth(0.02, 0.075 + 0.03 * live, wide);
            final twig =
                (1 - _smooth(0.02, 0.12, fine)) *
                (1 - _smooth(0.05, 0.42, wide));
            final bruise =
                1 - _smooth(0.0, 0.3, math.min(wide, 0.05 + fine * 1.6));
            sick = mixColor(sick, 0xFF24101E, (0.2 + 0.42 * bruise) * k);
            heat = live * math.max(0.92 * trunk, 0.55 * twig);
            heat = math.max(heat, 0.16 * live * bruise);
          } else {
            // Mould in blotches, and sores in it: a raw crust round a
            // hole full of light, each weeping down.
            final mould = _smooth(
              0.46,
              0.62,
              wave(0.7, 137) * 0.7 + wave(2.9, 139) * 0.3,
            );
            sick = mixColor(sick, 0xFF1C2216, 0.66 * mould * k);
            final (off, id) = _stone3(x * 0.8, y * 0.8, z * 0.8, 141);
            final open = _hash(id, 6, 141) > 0.42 ? k : 0.0;
            final big = 0.12 + 0.2 * _hash(id, 5, 141);
            final torn = off + 0.12 * (wave(4.5, 143) - 0.5);
            final crust = (1 - _smooth(big, big + 0.09, torn)) * open;
            sick = mixColor(sick, 0xFF5C1A2C, 0.75 * crust);
            final lip =
                (1 - ((torn - big) / 0.05).abs().clamp(0.0, 1.0)) * open;
            sick = mixColor(sick, 0xFFE0D0B0, 0.4 * lip);
            heat = open * (1 - _smooth(big * 0.35, big * 0.85, torn));
            heat *= 0.6 + 0.4 * _hash(id, 7, 141);
          }
          var col = sick;
          if (heat > 0.02) {
            final lit = heat < 0.5
                ? mixColor(deep, glow, heat / 0.5)
                : mixColor(glow, hot, (heat - 0.5) / 0.5);
            final over = _smooth(0, 0.35, heat);
            col = mixColor(col, lit, over);
            out[at] = _to15(shadeColor(lit, over));
          }
          px[at] = _to15(col);
          continue;
        }
        if (elementOf(kind) == 'rock') {
          final q = p.place?.call(u, v);
          final (x, y, z) = q == null
              ? (gx, gy, seed * 0.5)
              : (q.x.abs(), q.y, q.z);
          final (tx, ty) = grains(u, v);
          final stone = rockSkin(
            d,
            kind,
            px[at],
            tx,
            ty,
            Vector3(x, y, z),
            (f, n) => _noise3(x * f, y * f, z * f, n),
            (f, n) => _crack3(x * f, y * f, z * f, n),
            (f, n) => _stone3(x * f, y * f, z * f, n),
          );
          // (Stone through and through: only the thinnest parts keep more of
          // their own colour.)
          px[at] = _to15(mixColor(px[at], stone, (k * 1.5).clamp(0.0, 1.0)));
          continue;
        }
        if (elementOf(kind) == 'electric') {
          final q = p.place?.call(u, v);
          final x = q == null ? gx : q.x.abs();
          final (y, z) = q == null ? (gy, seed * 0.5) : (q.y, q.z);
          var col = px[at];
          if (ferns != null) {
            // (How big a texel is there: no branch is lost between two.)
            var fine = texel;
            if (p.place case final place?) {
              double far(Vector3 to) {
                final dy = strikeHeight(to) - strikeHeight(q!);
                final dz = to.z - q.z;
                return math.sqrt(dy * dy + dz * dz);
              }

              fine = math.max(
                far(place(u < 0.5 ? u + 1 / w : u - 1 / w, v)),
                far(place(u, v < 0.5 ? v + 1 / h : v - 1 / h)),
              );
            }
            final (line, near, live) = q == null
                ? (0.0, 0.0, 0.0)
                : ferns.at(z, strikeHeight(q), fine.clamp(0.0, 0.5));
            if (p.seam case final tip? when q == null) {
              // (Hair: its tip alight.)
              heat = tip(u, v) * k;
            } else if (kind == 'electricScars') {
              // Burnt in: the hair gone black round it, raw at its edge, the
              // current still in the thick of it.
              col = mixColor(col, 0xFF0A080C, 0.34 * near * k);
              col = mixColor(
                col,
                mixColor(glow, 0xFFA8A4B0, 0.55),
                (0.16 + 0.26 * live) * line * k,
              );
              // (Its coat's own grain runs through the scar.)
              col =
                  own?.texel(
                    col,
                    i ~/ scale,
                    j ~/ scale,
                    gain: 0.3 * math.max(line, 0.6 * near) * k,
                  ) ??
                  col;
              heat = 0.26 * line * math.pow(live, 2.2) * k;
            } else {
              // In the jelly: soft, and all of them alight.
              heat = math.max(line * (0.35 + 0.6 * live), 0.2 * near) * k;
            }
          } else if (kind == 'electricBands') {
            // Only its colours: a storm's dark blue over it in clouds, and
            // thin forks of lightning in its pattern's colour. Paint, no
            // light.
            double wave(double f, int n) => _noise3(x * f, y * f, z * f, n);
            final cloud = _smooth(0.3, 0.72, wave(0.55, 181));
            col = mixColor(
              col,
              shadeColor(glow, 0.34),
              (0.12 + 0.34 * cloud) * k,
            );
            double bend(int n) =>
                1.1 * (wave(0.9, n) - 0.5) + 0.8 * (wave(3.1, n + 5) - 0.5);
            final fork = _crack3(
              (x + bend(183)) * 0.62,
              (y + bend(185)) * 0.62,
              (z + bend(187)) * 0.4,
              191,
            );
            final run = _smooth(0.5, 0.68, wave(0.5, 193)) * k;
            final wide = 0.02 + 0.045 * run;
            col = mixColor(
              col,
              shadeColor(glow, 0.75),
              0.6 * run * (1 - _smooth(wide, wide + 0.16, fork)),
            );
            col = mixColor(
              col,
              0xFF000000 | (d.colors['pattern'] ?? hot),
              0.8 * run * (1 - _smooth(wide * 0.5, wide + 0.3 * texel, fork)),
            );
            // (The plate's own grain in it, as deep as the paint lies.)
            col =
                own?.texel(col, i ~/ scale, j ~/ scale, gain: 0.34 * k) ?? col;
            heat = 0;
          } else {
            // Seams: blackened plates, and in each joint a thread of light
            // that jumps about and breaks.
            double wave(double f, int n) => _noise3(x * f, y * f, z * f, n);
            final jump = 0.5 * (wave(2.6, 171) - 0.5);
            final s = (p.seam?.call(u, v) ?? 0.0) * k;
            final open = _smooth(0.32, 0.56, wave(0.8, 173));
            col = mixColor(col, 0xFF07080E, 0.5 * _smooth(0.1, 0.8, s));
            heat = _smooth(0.62, 0.95, s + jump * 0.6) * (0.15 + 0.55 * open);
            heat = math.max(heat, 0.24 * _smooth(0.25, 0.9, s) * open);
            // (And finer ones run off it over the plate.)
            final hair = _crack3(
              x + 0.9 * jump,
              y + 1.2 * jump,
              z - 0.9 * jump,
              177,
            );
            final reach = _smooth(0.03, 0.45, s) * open;
            heat = math.max(
              heat,
              0.4 * reach * (1 - _smooth(0.0, 0.05 + 0.4 * texel, hair)),
            );
          }
          if (heat > 0.02) {
            final lit = heat < 0.45
                ? mixColor(deep, glow, heat / 0.45)
                : mixColor(glow, hot, (heat - 0.45) / 0.55);
            final over = _smooth(0, 0.3, heat);
            col = mixColor(col, lit, over);
            out[at] = _to15(shadeColor(lit, over));
          }
          px[at] = _to15(col);
          continue;
        }
        if (kind == 'fireCracks') {
          final double edge, near;
          var fine = texel;
          if (p.place case final place?) {
            final q = place(u, v);
            // (How far it is to the next texel, whichever way.)
            fine = math.min(
              0.35,
              math.max(
                (place(u < 0.5 ? u + 1 / w : u - 1 / w, v) - q).length,
                (place(u, v < 0.5 ? v + 1 / h : v - 1 / h) - q).length,
              ),
            );
            final x = q.x.abs(), y = q.y, z = q.z;
            double bend(int n) => 0.8 * (_noise3(x * 2, y * 2, z * 2, n) - 0.5);
            edge = _crack3(x + bend(41), y + bend(42), z + bend(43), 47);
            near =
                0.75 * _noise3(x * 0.45, y * 0.45, z * 0.45, 61) +
                0.25 * _noise3(x * 1.4, y * 1.4, z * 1.4, 59) +
                // (Fire is never far under it: only the coolest parts close.)
                0.05;
          } else {
            final bend = _noise(gx * 2, gy * 2, seed + 1, wrap * 2) - 0.5;
            final bend2 = _noise(gx * 2, gy * 2, seed + 2, wrap * 2) - 0.5;
            edge = _crack(gx + 0.8 * bend, gy + 0.8 * bend2, seed, wrap);
            // (Wide and white-hot where the fire is close under the skin,
            // a hair's breadth and dull red away from it, shut elsewhere.)
            near =
                0.75 * _noise(gx * 0.45, gy * 0.45, seed + 3) +
                0.25 * _noise(gx * 1.4, gy * 1.4, seed + 7, 0);
          }
          final open = _smooth(0.42, 0.86, near + 0.12 * (k - 0.7)) * k;
          final wide = 0.02 + 0.1 * open;
          final line = 1 - _smooth(wide * 0.4, wide + fine * 0.5, edge);
          heat = line * (0.12 + 0.86 * open) * _smooth(0.0, 0.12, open);
          // (Its heat shows dull through the crust beside it.)
          heat = math.max(
            heat,
            0.24 * open * (1 - _smooth(wide, wide + 0.2, edge)),
          );
          char = k * (0.42 + 0.4 * open);
        } else {
          // Embers: hair tips burning, in clumps, and the coat singed
          // round them. Each is a short stroke along the hair.
          final clump = _noise(gx * 0.6, gy * 0.6, seed + 4);
          final near = _smooth(0.45, 0.8, clump) * k;
          final sx = gx * 7, col = sx.floor();
          final sy = gy * 2.4 + 3 * _hash(col, 3, seed), row = sy.floor();
          final h = _hash(col, row, seed + 5);
          final along = sy - row, off = (sx - col - 0.5).abs() * 2;
          final fine = 1 - _smooth(0.35, 0.95, off + 0.6 * along);
          heat = h > 1 - 0.5 * near
              ? fine * (0.35 + 0.65 * _hash(row, col, 9))
              : 0;
          heat = math.max(heat, 0.2 * _smooth(0.5, 1, near));
          char = 0.55 * near;
        }
        var col = px[at];
        if (char > 0) {
          var burnt = mixColor(col, 0xFF0C0808, char);
          if (kind == 'fireCracks' && crust != null) {
            burnt = crust.texel(burnt, i ~/ scale, j ~/ scale, gain: 0.35 * k);
          }
          col = burnt;
        }
        if (heat > 0) {
          final lit = heat < 0.45
              ? mixColor(deep, glow, heat / 0.45)
              : mixColor(glow, hot, (heat - 0.45) / 0.55);
          final over = _smooth(0, 0.3, heat);
          col = mixColor(col, lit, over);
          out[at] = _to15(shadeColor(lit, over));
        }
        px[at] = _to15(col);
      }
    }
  }
  return elementOf(kind) == 'rock' ? null : out;
}

/// Where lightning went in: [z], [y] on the monster's side (in the cells
/// its patches' places are given in) and the ways it ran from there, each
/// (which way, radians up from straight ahead, and how far).
typedef FernRoot = ({double z, double y, List<(double, double)> runs});

/// How high [p] counts for a [FernRoot]'s figure: lower the further it is
/// from the monster's middle, so a back seen edge on from the side is laid
/// open instead of streaked.
double strikeHeight(Vector3 p) => p.y - 0.75 * p.x.abs();

/// The figure lightning leaves in skin: from each place it went in, boughs
/// that wander off, each feathered with ever finer twigs. Drawn flat
/// through the monster from its side, so it runs on from one part to the
/// next and is the same on both.
class _Ferns {
  _Ferns(List<FernRoot> roots, {this.soft = false}) {
    for (final (n, r) in roots.indexed) {
      for (final (i, (way, far)) in r.runs.indexed) {
        _grow(r.z, r.y, way, far, far, 0, n * 97 + i * 13 + 5);
      }
    }
  }

  /// Wide and dim-edged (a nerve in jelly), not burnt in.
  final bool soft;
  final _cells =
      <int, List<(double, double, double, double, double, double)>>{};

  static int _key(int x, int y) => (x + 4096) * 8192 + y + 4096;

  void _grow(
    double x,
    double y,
    double way,
    double left,
    double whole,
    int depth,
    int seed,
  ) {
    const step = 0.45;
    var (px, py, a) = (x, y, way);
    final life = 1 - 0.22 * depth;
    for (var i = 0; left > 0; i++, left -= step) {
      // (It jinks as it goes, and comes back to its way.)
      a += (way - a) * 0.35 + 1.1 * (_hash(i, seed, 181) - 0.5);
      final nx = px + math.cos(a) * step, ny = py + math.sin(a) * step;
      // (A nerve is lit to its ends; a burn cools along its way.)
      final run = left / whole;
      final live = life * (soft ? 0.25 + 0.75 * run : math.pow(run, 1.3));
      _add(
        px,
        py,
        nx,
        ny,
        ((soft ? 0.13 : 0.1) - 0.032 * depth) * (0.4 + 0.6 * left / whole),
        live,
      );
      (px, py) = (nx, ny);
      // (A burn that has healed keeps its boughs and their first twigs.)
      if (depth >= (soft ? 3 : 1) || left < step * 2) continue;
      if (i == 0 && depth == 0) continue;
      final side = (i + seed).isEven ? 1 : -1;
      if (_hash(i, seed, 187) < (soft ? (depth == 0 ? 0.92 : 0.7) : 0.5)) {
        _grow(
          px,
          py,
          a + side * (0.6 + 0.45 * _hash(i, seed, 191)),
          left * (0.36 + 0.22 * _hash(i, seed, 193)),
          math.max(step, left * 0.58),
          depth + 1,
          seed * 31 + i * 7 + 3 & 0xFFFFF,
        );
      }
    }
  }

  void _add(
    double ax,
    double ay,
    double bx,
    double by,
    double wide,
    double live,
  ) {
    const m = 0.55;
    final s = (ax, ay, bx, by, wide, live);
    final x0 = (math.min(ax, bx) - m).floor();
    final x1 = (math.max(ax, bx) + m).floor();
    final y0 = (math.min(ay, by) - m).floor();
    final y1 = (math.max(ay, by) + m).floor();
    for (var i = x0; i <= x1; i++) {
      for (var j = y0; j <= y1; j++) {
        _cells.putIfAbsent(_key(i, j), () => []).add(s);
      }
    }
  }

  /// At ([x], [y]): how much in a branch it is, how near one, and how much
  /// current is left in that one. [fine]: the size of a texel there.
  (double, double, double) at(double x, double y, double fine) {
    var line = 0.0, near = 0.0, live = 0.0;
    for (final (ax, ay, bx, by, wide, lit)
        in _cells[_key(x.floor(), y.floor())] ??
            const <(double, double, double, double, double, double)>[]) {
      final dx = bx - ax, dy = by - ay;
      final t = (((x - ax) * dx + (y - ay) * dy) / (dx * dx + dy * dy)).clamp(
        0.0,
        1.0,
      );
      final ex = x - ax - dx * t, ey = y - ay - dy * t;
      final d = math.sqrt(ex * ex + ey * ey);
      final w = math.max(wide, fine * 0.55) * (soft ? 1.5 : 1.0);
      final on = 1 - _smooth(w * 0.45, w + fine * 0.35, d);
      if (on * (0.3 + lit) > line * (0.3 + live)) {
        line = on;
        live = lit;
      }
      final by2 = 1 - _smooth(0.05, 0.5, d);
      if (by2 > near) {
        near = by2;
        if (line == 0) live = lit;
      }
    }
    return (line, near, live);
  }
}

int _mix3(int x, int y, int z) => x * 73856093 ^ y * 19349663 ^ z * 83492791;

/// [_noise] through a space.
double _noise3(double x, double y, double z, int seed) {
  final x0 = x.floor(), y0 = y.floor(), z0 = z.floor();
  final fx = _smooth(0, 1, x - x0), fy = _smooth(0, 1, y - y0);
  final fz = _smooth(0, 1, z - z0);
  var sum = 0.0;
  for (var c = 0; c < 8; c++) {
    final i = c & 1, j = (c >> 1) & 1, k = c >> 2;
    sum +=
        _hash(_mix3(x0 + i, y0 + j, z0 + k) & 0xFFFFFF, 0, seed) *
        (i == 1 ? fx : 1 - fx) *
        (j == 1 ? fy : 1 - fy) *
        (k == 1 ? fz : 1 - fz);
  }
  return sum;
}

/// [_crack] through a space of stones.
double _crack3(double x, double y, double z, int seed) {
  final cx = x.floor(), cy = y.floor(), cz = z.floor();
  var a = 9.0, b = 9.0;
  for (var c = 0; c < 27; c++) {
    final gx = cx + c % 3 - 1, gy = cy + c ~/ 3 % 3 - 1, gz = cz + c ~/ 9 - 1;
    final n = _mix3(gx, gy, gz) & 0xFFFFFF;
    final dx = x - gx - 0.1 - 0.8 * _hash(n, 1, seed);
    final dy = y - gy - 0.1 - 0.8 * _hash(n, 2, seed);
    final dz = z - gz - 0.1 - 0.8 * _hash(n, 3, seed);
    final d = math.sqrt(dx * dx + dy * dy + dz * dz);
    if (d < a) {
      b = a;
      a = d;
    } else if (d < b) {
      b = d;
    }
  }
  return b - a;
}

/// How far a place is from the middle of the nearest of a space of
/// scattered stones, and that stone's own number.
(double, int) _stone3(double x, double y, double z, int seed) {
  final cx = x.floor(), cy = y.floor(), cz = z.floor();
  var best = 9.0, id = 0;
  for (var c = 0; c < 27; c++) {
    final gx = cx + c % 3 - 1, gy = cy + c ~/ 3 % 3 - 1, gz = cz + c ~/ 9 - 1;
    final n = _mix3(gx, gy, gz) & 0xFFFFFF;
    final dx = x - gx - 0.15 - 0.7 * _hash(n, 1, seed);
    final dy = y - gy - 0.15 - 0.7 * _hash(n, 2, seed);
    final dz = z - gz - 0.15 - 0.7 * _hash(n, 3, seed);
    final d = dx * dx + dy * dy + dz * dz;
    if (d < best) {
      best = d;
      id = n;
    }
  }
  return (math.sqrt(best), id);
}

/// How far (x, y) is from the nearest edge between two of a field of
/// scattered stones (cells of one unit; [wrap]: x comes round again).
double _crack(double x, double y, int seed, int wrap) {
  final cx = x.floor(), cy = y.floor();
  var a = 9.0, b = 9.0;
  for (var j = -1; j <= 1; j++) {
    for (var i = -1; i <= 1; i++) {
      final gx = cx + i, gy = cy + j;
      final hx = wrap > 0 ? gx % wrap : gx;
      final px = gx + 0.1 + 0.8 * _hash(hx, gy, seed + 11);
      final py = gy + 0.1 + 0.8 * _hash(hx, gy, seed + 13);
      final d = math.sqrt((x - px) * (x - px) + (y - py) * (y - py));
      if (d < a) {
        b = a;
        a = d;
      } else if (d < b) {
        b = d;
      }
    }
  }
  return b - a;
}

// --------------------------------------------------------------- the flames

/// Where a flame stands: on [joint], at [at] (the monster's space, at
/// rest), out of the body along [out], [tall] metres high, [wide] times
/// as wide as a plain one. [group] 'back', 'tail' or 'paw' (water:
/// 'shell', 'claw'). [kind]: a 'flame', a 'jet' of water (both light
/// themselves and stand up, as a 'plume' of spores does), or a strand of
/// 'weed' or a thorny 'vine' (lit like the body, hanging down).
class ElementSeat {
  const ElementSeat(
    this.group,
    this.joint,
    this.at,
    this.out,
    this.tall, {
    this.wide = 1,
    this.kind = 'flame',
    this.toJoint,
    this.to,
    this.gap = 0,
    this.turn = 0,
    this.spare = 0,
    this.most = 1.6,
    this.follow,
    this.phase = 0,
    this.mesh,
  });
  final String group, joint, kind;
  final Vector3 at, out;
  final double tall, wide;

  /// What stands on it, where that is a shape of the monster's own on its
  /// own page (a 'bristle': a clump of hair that rises and lies down).
  final Mesh? mesh;

  /// An 'arc' of current, there only when its [group] sparks
  /// ([ElementSpark]): where it leaps to ([to] on [toJoint], the
  /// monster's space at rest). Its crooks are those of its [gap] and [turn].
  /// To [elementGround] it strikes the ground before the monster, [to]'s z at
  /// least that far ahead; a 'flash' of the same [group] lies where it hits.
  final String? toJoint;
  final Vector3? to;

  final int gap, turn;

  /// How plainly it is made: 0 with its twigs, 1 and 2 with ever fewer
  /// corners (on a body that has none to spare).
  final int spare;

  /// The widest gap it still leaps, in its length at rest.
  final double most;

  /// A 'light' on a skin that bends: the joints it goes with (it hangs on
  /// [joint], the root). A pulse runs through the lights by their [phase]
  /// (0..1).
  final Map<String, double>? follow;
  final double phase;

  /// This one [up] metres higher.
  ElementSeat raised(double up) => ElementSeat(
    group,
    joint,
    at + Vector3(0, up, 0),
    out,
    tall,
    wide: wide,
    kind: kind,
    toJoint: toJoint,
    to: to,
    gap: gap,
    turn: turn,
    spare: spare,
    most: most,
    follow: follow,
    phase: phase,
    mesh: mesh,
  );

  /// Lights itself (a flame, a jet).
  bool get lit => kind != 'weed' && kind != 'vine' && kind != 'bristle';
}

/// How big a 'light' is at the top of its pulse (1: as it is at rest).
const elementLightMost = 1.25;

/// The joint an arc into the ground goes to: none of the monster's.
const elementGround = 'ground';

/// A moment current leaps in a move: the arcs of [group], [at] seconds into
/// it, for [lasts] seconds.
typedef ElementSpark = ({String group, double at, double lasts});

bool _sparking(List<ElementSpark> sparks, String group, double t) => sparks.any(
  (s) => s.group == group && t > s.at - 1e-4 && t < s.at + s.lasts - 1e-4,
);

/// The groups of seats [d]'s parts use.
Set<String> elementSeatGroups(MonsterDesign d) =>
    switch (_pick(d, elementPartsSlot)) {
      'fireTail' => const {'tail'},
      'fireBack' => const {'back'},
      'fireBackTail' => const {'back', 'tail'},
      'fireAll' => const {'back', 'tail', 'paw'},
      'waterWeed' => const {'weed'},
      'waterJets' => const {'jet'},
      'waterAll' => const {'weed', 'jet'},
      'poisonVines' => const {'vine'},
      'poisonPlumes' => const {'plume'},
      'poisonAll' => const {'vine', 'plume'},
      'electricBite' => const {'teeth'},
      'electricBristles' => const {'bristle'},
      'electricCrackle' => const {'crackle', 'teeth'},
      'electricStorm' => const {'bristle', 'crackle', 'teeth'},
      'electricPincers' => const {'pincer'},
      'electricSting' => const {'sting', 'zap'},
      'electricGlobe' => const {'globe', 'zap'},
      'electricStingAll' => const {'pincer', 'sting', 'zap'},
      'electricGlobeAll' => const {'pincer', 'globe', 'zap'},
      'electricArcs' => const {'pincer', 'arc'},
      'electricLights' => const {'light'},
      'rockCrystals' => const {'crystal'},
      'rockSting' => const {'point'},
      'rockCrystalAll' => const {'crystal', 'point'},
      'rockGeodes' => const {'geode'},
      'rockGold' => const {'gold'},
      'rockSlabs' => const {'slab'},
      _ => const {},
    };

/// The flames' own picture: four different ones, side by side, each with
/// its tip at the top; clear round them.
const elementPageTexels = 64;
const _flameTiles = [
  TexRect(0, 0, 16, 64),
  TexRect(16, 0, 16, 64),
  TexRect(32, 0, 16, 64),
  TexRect(48, 0, 16, 64),
];

/// Paints the flames' picture in [d]'s colours, [scale] texels a texel.
Uint32List paintElementPage(MonsterDesign d, int scale) {
  final glow = _glowOf(d), hot = _hotOf(d);
  final deep = shadeColor(glow, 0.5);
  final size = elementPageTexels * scale;
  final px = Uint32List(size * size);
  final of = elementOf(_pick(d, elementPartsSlot));
  final jets = of == 'water';
  if (of == 'electric') {
    _paintCurrent(px, size, scale, deep, glow, hot);
    return px;
  }
  for (final (n, r) in _flameTiles.indexed) {
    final w = (r.w * scale).round(), h = (r.h * scale).round();
    final x0 = (r.x * scale).round(), y0 = (r.y * scale).round();
    if (jets) {
      // A jet: a tight column at its foot that spreads as it climbs, frays
      // and breaks into drops.
      for (var j = 0; j < h; j++) {
        for (var i = 0; i < w; i++) {
          final u = (i + 0.5) / w, up = 1 - (j + 0.5) / h;
          final mid = 0.5 + 0.05 * up * math.sin(up * 6 + n * 2.1);
          final wide = 0.12 + 0.36 * up * up;
          final off = (u - mid).abs() / wide;
          if (off >= 1) continue;
          // (Strings of water along the way it goes, further apart the
          // higher they get.)
          final run = _noise(u * 19 + n * 5, up * 3, 61 + n);
          final drop = _noise(u * 13 + n * 7, up * 17, 67 + n);
          final gone = _smooth(0.2, 1.0, up + 0.3 * off * up);
          if (0.6 * run + 0.4 * drop < 0.2 + 0.5 * gone) continue;
          final heat = (1 - 0.45 * off) * (0.12 + 0.95 * run);
          px[(y0 + j) * size + x0 + i] = _to15(
            heat < 0.3
                ? deep
                : heat < 0.62
                ? mixColor(deep, glow, _smooth(0.3, 0.5, heat))
                : mixColor(glow, hot, _smooth(0.62, 0.85, heat)),
          );
        }
      }
      continue;
    }
    if (of == 'poison') {
      // A plume: a thin twist out of its hole that billows into clots and
      // comes apart into single spores.
      for (var j = 0; j < h; j++) {
        for (var i = 0; i < w; i++) {
          final u = (i + 0.5) / w, up = 1 - (j + 0.5) / h;
          final mid = 0.5 + 0.13 * up * math.sin(up * 7 + n * 1.9);
          final wide = 0.1 + 0.36 * _smooth(0.0, 0.75, up);
          final off = (u - mid).abs() / wide;
          if (off >= 1) continue;
          final clot =
              0.65 * _noise(u * 5 + n * 5, up * 13, 151 + n) +
              0.35 * _noise(u * 11 + n * 7, up * 29, 157 + n);
          final full = clot + 0.34 * (1 - off) - 0.42 * _smooth(0.3, 1.0, up);
          var heat = _smooth(0.42, 0.86, full);
          if (heat <= 0.02) {
            // (Single spores, about a texel and a half across.)
            final cx = u * 8, cy = up * 32;
            final (gx, gy) = (cx.floor(), cy.floor());
            if (up < 0.35 || _hash(gx + n * 9, gy, 163) < 0.8) continue;
            final sx = cx - gx - 0.5, sy = cy - gy - 0.5;
            if (sx * sx + sy * sy > 0.18) continue;
            heat = 0.55 + 0.4 * _hash(gx, gy + n, 167);
          }
          px[(y0 + j) * size + x0 + i] = _to15(
            heat < 0.24
                ? deep
                : heat < 0.6
                ? mixColor(deep, glow, _smooth(0.24, 0.6, heat))
                : mixColor(glow, hot, 0.8 * _smooth(0.72, 1.0, heat)),
          );
        }
      }
      continue;
    }
    // Each a big tongue and two smaller ones licking off beside it:
    // (foot, lean, height, half width).
    final tongues = [
      for (var q = 0; q < 3; q++)
        (
          0.5 + (q - 1) * 0.2 + 0.08 * (_hash(q, n, 3) - 0.5),
          (_hash(q, n, 5) - 0.5) * 0.34,
          q == 1 ? 0.97 : 0.5 + 0.28 * _hash(q, n, 7),
          q == 1 ? 0.27 : 0.17,
        ),
    ];
    for (var j = 0; j < h; j++) {
      for (var i = 0; i < w; i++) {
        final u = (i + 0.5) / w, up = 1 - (j + 0.5) / h;
        var heat = 0.0;
        for (final (q, (foot, lean, tall, half)) in tongues.indexed) {
          final t = up / tall;
          if (t >= 1) continue;
          // (It winds as it climbs, and comes to a point.)
          final mid =
              foot +
              lean * t * t +
              0.09 * t * math.sin(t * 7 + n * 1.7 + q * 2.3);
          final wide =
              half *
              math.pow(1 - t, 0.75) *
              (0.72 + 0.5 * math.sin(math.pi * math.min(1, t * 1.7 + 0.12)));
          final rag = 0.045 * (_noise(u * 9, up * 14, 31 + n) - 0.5);
          final off = ((u - mid).abs() + rag) / wide;
          if (off >= 1) continue;
          heat = math.max(heat, (1 - off) * (1.25 - 0.95 * t));
        }
        if (heat <= 0.04) continue;
        final col = heat < 0.2
            ? deep
            : heat < 0.46
            ? mixColor(deep, glow, _smooth(0.2, 0.34, heat))
            : mixColor(glow, hot, _smooth(0.46, 0.74, heat));
        px[(y0 + j) * size + x0 + i] = _to15(col);
      }
    }
  }
  return px;
}

/// The page of [elementPageTexels] for current and living light: a bolt's
/// ribbon (its white heart down the middle, its glow ragged at the edges)
/// twice, and a round light.
void _paintCurrent(
  Uint32List px,
  int size,
  int scale,
  int deep,
  int glow,
  int hot,
) {
  int lit(double heat) => _to15(
    heat < 0.5
        ? mixColor(deep, glow, _smooth(0.0, 0.5, heat))
        : mixColor(glow, hot, _smooth(0.5, 0.8, heat)),
  );
  for (var y = 0; y < size; y++) {
    for (var x = 0; x < size; x++) {
      final tx = (x + 0.5) / scale, ty = (y + 0.5) / scale;
      if (tx < 32) {
        final n = tx ~/ 16;
        final off = ((tx % 16) / 16 - 0.5).abs() * 2;
        final rag = 0.55 * (_noise(tx * 0.7, ty * 0.55, 201 + n) - 0.3);
        if (off > 0.86 - math.max(0, rag)) continue;
        px[y * size + x] = lit(1.05 - 0.95 * off);
      } else if (ty < 32) {
        final dx = (tx - 48) / 16, dy = (ty - 16) / 16;
        final far = math.sqrt(dx * dx + dy * dy);
        // (Soft round its edge the old way: every other texel.)
        final odd = (tx.floor() + ty.floor()).isOdd;
        if (far > 0.98 || far > 0.72 && odd) continue;
        px[y * size + x] = lit(1.1 - 1.05 * far);
      } else if (ty < 48) {
        px[y * size + x] = _to15(hot);
      } else {
        // A bulb with the light inside it: dark skin at its root, thin and
        // lit further on, the veins in it dark.
        final u = (tx - 32) / 32, v = (ty - 48) / 16;
        final cloud = _noise(u * 7, v * 5, 251, 0);
        final vein = (_noise(u * 6 + 3, v * 6, 257) - 0.5).abs() * 2;
        final open = _smooth(0.06, 0.62, u + 0.2 * (cloud - 0.5));
        final heat = open * (0.42 + 0.62 * cloud) * _smooth(0.0, 0.2, vein);
        px[y * size + x] = _to15(
          mixColor(0xFF0C0C14, lit(heat), _smooth(0.02, 0.3, heat)),
        );
      }
    }
  }
}

/// A bulb lit from inside, its root at the left ([paintElementPage] of an
/// electric one).
const elementBulbTile = TexRect(32.5, 48.5, 31, 15);

const _boltTiles = [TexRect(0, 0, 16, 64), TexRect(16, 0, 16, 64)];
const _lightTile = TexRect(32, 0, 32, 32);

/// A bolt from [s] straight up as far as it leaps: a crooked ribbon seen
/// from every side, with a twig or two that go nowhere.
Mesh _bolt(ElementSeat s, int n) {
  final m = Mesher(s.at, texels: elementPageTexels.toDouble());
  final seed = s.gap * 11 + s.turn;
  // (A plasma ball's filament is a short plain one.)
  final plain = s.kind == 'filament';
  final steps = switch (s.spare) {
    0 => plain ? 5 : 7,
    1 => plain ? 2 : 4,
    _ => plain ? 1 : 2,
  };
  final sway = 0.085 * s.tall, half = 0.028 * s.tall * s.wide;
  Vector3 at(int i, [int of = 0]) {
    if (i == 0) return s.at.clone();
    if (i == steps) return s.at + Vector3(0, s.tall, 0);
    final f = (i + 0.55 * (_hash(i, seed + of, 211) - 0.5)) / steps;
    return s.at +
        Vector3(
          (_hash(i, seed + of, 213) - 0.5) * 2 * sway,
          f * s.tall,
          (_hash(i, seed + of, 217) - 0.5) * 2 * sway,
        );
  }

  void run(List<Vector3> path, double from, double to, {int sides = 2}) {
    for (var c = 0; c < sides; c++) {
      final a = (seed % 5) * 0.4 + c * math.pi / 2;
      final across = Vector3(math.cos(a), 0, math.sin(a));
      final off = Vector3(-math.sin(a), 0, math.cos(a));
      final t = _boltTiles[(seed + c) % 2];
      final last = path.length - 1;
      for (var i = 0; i < last; i++) {
        double w(int k) => from + (to - from) * k / last;
        final v0 = i / last, v1 = (i + 1) / last;
        final pts = [
          path[i] - across * w(i),
          path[i] + across * w(i),
          path[i + 1] + across * w(i + 1),
          path[i + 1] - across * w(i + 1),
        ];
        final uv = [t.at(0, v0), t.at(1, v0), t.at(1, v1), t.at(0, v1)];
        if (w(i + 1) <= 0) {
          pts.removeLast();
          uv.removeLast();
        }
        m.face(pts, uv, inside: (pts[0] + pts[2]) / 2 - off);
      }
    }
  }

  // (Into the ground it goes in a point: it stops there.)
  final end = s.toJoint == elementGround ? 0.0 : half * 0.7;
  run([for (var i = 0; i <= steps; i++) at(i)], half, end);
  for (final q in [
    if (!plain && s.spare == 0) ...[2 + seed % 2, 4 + seed % 2],
  ]) {
    final a = 2 * math.pi * _hash(q, seed, 219);
    final way = Vector3(math.cos(a), 0.9, math.sin(a));
    final p = at(q), long = s.tall * 0.09;
    final bend = Vector3(-way.z, 0, way.x) * (long * 0.4);
    run(
      [p, p + way * long + bend, p + way * (long * 2) - bend * 0.6],
      half * 0.6,
      0,
      sides: 1,
    );
  }
  return m.build();
}

/// A round light [s], flat on the skin, its lamp standing a little out.
Mesh _lamp(ElementSeat s) {
  final m = Mesher(s.at, texels: elementPageTexels.toDouble());
  final n = s.out.normalized();
  var a = Vector3(0, 1, 0) - n * n.y;
  if (a.length < 0.1) a = Vector3(0, 0, 1) - n * n.z;
  a.normalize();
  final b = n.cross(a), r = s.tall;
  final lift = s.at + n * (0.12 * r);
  m.face(
    [
      lift - a * r - b * (r * s.wide),
      lift - a * r + b * (r * s.wide),
      lift + a * r + b * (r * s.wide),
      lift + a * r - b * (r * s.wide),
    ],
    [
      _lightTile.at(0, 0),
      _lightTile.at(1, 0),
      _lightTile.at(1, 1),
      _lightTile.at(0, 1),
    ],
    inside: s.at - n,
    sort: n * r,
  );
  const k = 5;
  final hot = const TexRect(36, 36, 8, 8).at(0.5, 0.5);
  Vector3 rim(int i) =>
      lift +
      a * (0.36 * r * math.cos(2 * math.pi * i / k)) +
      b * (0.36 * r * math.sin(2 * math.pi * i / k));
  for (var i = 0; i < k; i++) {
    m.face(
      [rim(i), rim(i + 1), lift + n * (0.34 * r)],
      [hot, hot, hot],
      inside: s.at,
      sort: n * (1.2 * r),
    );
  }
  return m.build();
}

/// Where a bolt hits the ground: its light lying there, and low crooked
/// streaks running out from it.
Mesh _splash(ElementSeat s) {
  final m = Mesher(s.at, texels: elementPageTexels.toDouble());
  final r = s.tall, up = Vector3(0, 1, 0), low = up * (0.02 * r);
  Vector3 at(double far, double a) =>
      s.at + low + Vector3(math.cos(a), 0, math.sin(a)) * far;
  final k = const [7, 3, 0][s.spare];
  for (var i = 0; i < k; i++) {
    final a = 2 * math.pi * (i + 0.6 * _hash(i, 3, 261)) / k;
    final long = r * (0.55 + 0.45 * _hash(i, 5, 261));
    final bend = a + 0.5 * (_hash(i, 7, 261) - 0.5);
    final t = _boltTiles[i % 2];
    m.face(
      [
        at(0.12 * r, a - 0.9),
        at(0.12 * r, a + 0.9),
        at(long * 0.55, bend + 0.12),
        at(long * 0.55, bend - 0.12),
      ],
      [t.at(0, 0), t.at(1, 0), t.at(1, 0.5), t.at(0, 0.5)],
      inside: s.at - up,
    );
    m.face(
      [at(long * 0.55, bend - 0.12), at(long * 0.55, bend + 0.12), at(long, a)],
      [t.at(0, 0.5), t.at(1, 0.5), t.at(0.5, 1)],
      inside: s.at - up,
    );
  }
  final q = 0.42 * r;
  Vector3 c(double x, double z) => s.at + low * 2 + Vector3(x * q, 0, z * q);
  m.face(
    [c(-1, -1), c(1, -1), c(1, 1), c(-1, 1)],
    [
      _lightTile.at(0, 0),
      _lightTile.at(1, 0),
      _lightTile.at(1, 1),
      _lightTile.at(0, 1),
    ],
    inside: s.at - up,
  );
  return m.build();
}

/// The joint of each of [seats]: `flame1`, `flame2`..., `jet1`...,
/// `weed1`...,
/// `plume1`..., `vine1`..., `arc1`..., `light1`..., `filament1`...,
/// `flash1`..., `bristle1`...
List<String> elementJointNames(List<ElementSeat> seats) {
  final count = <String, int>{};
  return [
    for (final s in seats)
      '${s.kind}${count[s.kind] = (count[s.kind] ?? 0) + 1}',
  ];
}

/// The flames of [d] standing on [seats]: a joint each (`flame1`...) and a
/// piece on it. Weed and vines are painted from [weed] on the body's own page
/// ([weedTexels] square).
({List<MonsterJoint> joints, List<MonsterPiece> pieces}) elementFlames(
  MonsterDesign d,
  List<ElementSeat> seats, {
  TexRect? weed,
  double weedTexels = 128,
}) {
  final joints = <MonsterJoint>[], pieces = <MonsterPiece>[];
  final names = elementJointNames(seats);
  for (final (n, s) in seats.indexed) {
    final name = names[n];
    joints.add(MonsterJoint(name, s.joint, s.at));
    if (s.mesh case final own?) {
      pieces.add(MonsterPiece(name, name, own));
      continue;
    }
    if (!s.lit) {
      pieces.add(MonsterPiece(name, name, _hanging(s, n, weed!, weedTexels)));
      continue;
    }
    if (const {'arc', 'filament', 'flash', 'light'}.contains(s.kind)) {
      final mesh = switch (s.kind) {
        'light' => _lamp(s),
        'flash' => _splash(s),
        _ => _bolt(s, n),
      };
      pieces.add(MonsterPiece(name, name, _unlit(mesh), glow: true));
      continue;
    }
    final m = Mesher(s.at, texels: elementPageTexels.toDouble());
    final turn = _hash(n, 1, 17) * math.pi;
    // Three bent cards crossing on the flame's middle, so it is as full
    // from any side.
    for (var c = 0; c < 3; c++) {
      final a = turn + c * math.pi / 3;
      final tile = _flameTiles[(n + c) % 4];
      final k = c == 0 ? 1.0 : 0.74 + 0.2 * _hash(n, c, 19);
      final across = Vector3(math.cos(a), 0, math.sin(a));
      final off = Vector3(-math.sin(a), 0, math.cos(a));
      final half = s.tall * 0.2 * s.wide;
      const rows = 4;
      Vector3 at(int row, double x) {
        final t = row / rows;
        final bow = 0.1 * s.tall * math.sin(t * 3 + n + c * 2);
        // (Its foot a little way in, so none shows an edge.)
        return s.at +
            across * (x * half) +
            off * (bow * t) +
            Vector3(0, (t * k - 0.06) * s.tall, 0);
      }

      for (var row = 0; row < rows; row++) {
        final v0 = 1 - row / rows, v1 = 1 - (row + 1) / rows;
        final pts = [at(row, -1), at(row, 1), at(row + 1, 1), at(row + 1, -1)];
        m.face(
          pts,
          [tile.at(0, v0), tile.at(1, v0), tile.at(1, v1), tile.at(0, v1)],
          inside: (pts[0] + pts[2]) / 2 - off,
          sort: s.out.normalized() * (0.3 * s.tall),
        );
      }
    }
    pieces.add(MonsterPiece(name, name, _unlit(m.build()), glow: true));
  }
  return (joints: joints, pieces: pieces);
}

/// [m]'s shape as a piece that lights itself (its page:
/// [paintElementPage]).
Mesh elementLit(Mesher m) => _unlit(m.build());

/// A little ball [r] big at [at], all light: the heart of a plasma ball.
void elementHeart(Mesher m, Vector3 at, double r, {int sides = 5}) {
  final hot = const TexRect(36, 36, 8, 8).at(0.5, 0.5);
  for (final y in const [1.0, -1.0]) {
    for (var i = 0; i < sides; i++) {
      Vector3 rim(int i) =>
          at +
          Vector3(
            r * math.cos(2 * math.pi * i / sides),
            0,
            r * math.sin(2 * math.pi * i / sides),
          );
      m.face(
        [rim(i), rim(i + 1), at + Vector3(0, y * r, 0)],
        [hot, hot, hot],
        inside: at,
      );
    }
  }
}

/// A glint on glass [round]: four corners, all light.
void elementGlint(Mesher m, List<Vector3> pts, Vector3 round) {
  final hot = const TexRect(36, 36, 8, 8).at(0.5, 0.5);
  m.face(pts, [hot, hot, hot, hot], inside: round);
}

/// [mesh] with no light baked into it (fire is its own).
Mesh _unlit(Mesh mesh) => Mesh(
  positions: mesh.positions,
  normals: mesh.normals,
  uvs: mesh.uvs,
  indices: mesh.indices,
  colors: Uint32List(mesh.vertexCount)
    ..fillRange(0, mesh.vertexCount, 0xFFFFFFFF),
  sortOffsets: mesh.sortOffsets,
);

/// What hangs on seat [n] of a monster, [s].
Mesh _hanging(ElementSeat s, int n, TexRect t, double texels) =>
    s.kind == 'vine' ? _vine(s, n, t, texels) : _strand(s, n, t, texels);

/// A strand of weed on [s]: three ribbons of different lengths that hang
/// from one root, seen from both sides.
Mesh _strand(ElementSeat s, int n, TexRect t, double texels) {
  final m = Mesher(s.at, texels: texels);
  for (var c = 0; c < 3; c++) {
    final a = _hash(n, c, 27) * math.pi;
    final across = Vector3(math.cos(a), 0, math.sin(a));
    final off = Vector3(-math.sin(a), 0, math.cos(a));
    final long = s.tall * (c == 0 ? 1.0 : 0.5 + 0.35 * _hash(n, c, 29));
    final half = s.tall * 0.075 * s.wide;
    const rows = 2;
    Vector3 at(int row, double x) {
      final f = row / rows;
      final wide = half * (row == rows ? 0.12 : 1 - 0.35 * f);
      final bow = 0.07 * s.tall * math.sin(f * 4 + n + c * 2);
      return s.at +
          off * ((c - 1) * half * 0.8 + bow * f) +
          across * (x * wide + 0.05 * s.tall * math.sin(f * 5 + c) * f) -
          Vector3(0, f * long, 0);
    }

    for (var row = 0; row < rows; row++) {
      final v0 = row / rows, v1 = (row + 1) / rows;
      final pts = [at(row, -1), at(row, 1), at(row + 1, 1), at(row + 1, -1)];
      final uv = [t.at(0, v0), t.at(1, v0), t.at(1, v1), t.at(0, v1)];
      final mid = (pts[0] + pts[2]) / 2;
      for (final side in const [1.0, -1.0]) {
        m.face(
          pts,
          uv,
          inside: mid - off * side,
          sort: s.out.normalized() * (0.1 * s.tall),
        );
      }
    }
  }
  return m.build();
}

/// A creeper on [s]: a crooked stalk hanging from its root, thorns and
/// torn leaves off it by turns. [t]: the stalk down its left half, a leaf
/// on its right.
Mesh _vine(ElementSeat s, int n, TexRect t, double texels) {
  final m = Mesher(s.at, texels: texels);
  final turn = _hash(n, 0, 33) * math.pi;
  final across = Vector3(math.cos(turn), 0, math.sin(turn));
  final off = Vector3(-math.sin(turn), 0, math.cos(turn));
  final half = s.tall * 0.055 * s.wide;
  Vector3 mid(double f) =>
      s.at +
      across * (0.09 * s.tall * math.sin(f * 7 + n) * f) +
      off * (0.07 * s.tall * math.sin(f * 5 + n * 2.1) * f) -
      Vector3(0, f * s.tall, 0);
  tubeAlong(
    m,
    [mid(0), mid(0.38), mid(0.72), mid(1)],
    [half * 1.25, half, half * 0.7, 0],
    across,
    3,
    TexRect(t.x, t.y, t.w / 2, t.h),
  );
  final leaf = TexRect(t.x + t.w / 2, t.y, t.w / 2, t.h);
  for (final (i, f) in const [0.24, 0.45, 0.66, 0.86].indexed) {
    final a = turn + i * 2.3 + 1.6 * _hash(n, i, 35);
    final way = Vector3(math.cos(a), -0.45, math.sin(a)).normalized();
    final side = way.cross(Vector3(0, 1, 0)).normalized();
    final long = s.tall * s.wide * (0.24 + 0.1 * _hash(n, i, 37));
    final root = mid(f), tip = root + way * long;
    // (None hangs lower than the stalk.)
    tip.y = math.max(tip.y, s.at.y - s.tall);
    final fold = root + way * (long * 0.45) + Vector3(0, long * 0.14, 0);
    final wide = side * (long * 0.3);
    for (final (p, uv) in [
      (
        [root, fold + wide, tip],
        [leaf.at(0.5, 0), leaf.at(1, 0.5), leaf.at(0.5, 1)],
      ),
      (
        [root, fold - wide, tip],
        [leaf.at(0.5, 0), leaf.at(0, 0.5), leaf.at(0.5, 1)],
      ),
    ]) {
      final c = (p[0] + p[1] + p[2]) / 3;
      for (final up in const [1.0, -1.0]) {
        m.face(p, uv, inside: c - Vector3(0, up * long, 0));
      }
    }
  }
  return m.build();
}

/// [clips] with [seats]' flames burning in them (the flames' joints are
/// the last of [joints]): each rises straight up whatever the body does,
/// leaning back the faster it moves, licking higher and lower, and is
/// smothered where the body lies on it. Weed hangs straight down the same
/// way, swings behind, and gathers up on the ground. A loop's flames come
/// round with it. Current leaps at each move's [sparks] and is dark between
/// them.
List<MonsterClip> burnClips(
  List<MonsterClip> clips,
  List<MonsterJoint> joints,
  List<ElementSeat> seats, {
  List<ElementSpark> Function(MonsterClip c)? sparks,
}) {
  if (seats.isEmpty) return clips;
  final body = joints.sublist(0, joints.length - seats.length);
  final flames = joints.sublist(joints.length - seats.length);
  final bind = {for (final j in joints) j.name: j.bind};
  // (The corners of what hangs and of what leaps, from its root.)
  final hangs = [
    for (final (n, s) in seats.indexed)
      s.kind == 'arc'
          ? _bolt(s, n).positions
          : s.lit || s.mesh != null
          ? null
          : _hanging(s, n, const TexRect(0, 0, 8, 8), 128).positions,
  ];
  MonsterClip burn(MonsterClip c, [MonsterClip? ready]) => _burn(
    c,
    body,
    flames,
    bind,
    seats,
    hangs,
    ready,
    sparks?.call(c) ?? const [],
  );
  final idle = clips.where((c) => c.id == 'battleIdle').firstOrNull;
  final ready = idle == null ? null : burn(idle);
  return [
    for (final c in clips)
      if (ready != null && c == idle) ready else burn(c, c.loop ? null : ready),
  ];
}

/// Whether [c]'s body is at [key] as it is on [ready]'s first.
bool _sameBody(
  MonsterClip c,
  int key,
  MonsterClip ready,
  List<MonsterJoint> body,
) => body.every((j) {
  final a = c.rotations[j.name], b = ready.rotations[j.name];
  if (a == null || b == null) return a == b;
  var dot = 0.0;
  for (var x = 0; x < 4; x++) {
    dot += a[key * 4 + x] * b[x];
  }
  return dot.abs() > 0.9999;
});

Quaternion _between(Vector3 a, Vector3 b) {
  final axis = a.cross(b);
  if (axis.length < 1e-9) {
    return a.dot(b) > 0
        ? Quaternion.identity()
        : Quaternion.axisAngle(Vector3(1, 0, 0), math.pi);
  }
  return Quaternion.axisAngle(
    axis.normalized(),
    math.acos(a.dot(b).clamp(-1.0, 1.0)),
  );
}

/// [c] with its flames in it. They are eased from and back to how they are
/// on [ready]'s first key, at each end where the body itself is as it is
/// there: a move played out of the battle idle and into it again has no
/// jump in them.
MonsterClip _burn(
  MonsterClip c,
  List<MonsterJoint> body,
  List<MonsterJoint> flames,
  Map<String, Vector3> bind,
  List<ElementSeat> seats,
  List<List<double>?> hangs,
  MonsterClip? ready,
  List<ElementSpark> sparks,
) {
  final n = c.times.length;
  final turns = [for (final _ in flames) Float32List(n * 4)];
  final sizes = [for (final _ in flames) Float32List(n * 3)];
  final was = List<Quaternion?>.filled(flames.length, null);
  // (Whole licks in a loop, so its end is its start.)
  double beat(double hz) {
    final k = c.loop ? math.max(1, (hz * c.duration).round()) : null;
    return 2 * math.pi * (k == null ? hz : k / c.duration);
  }

  final spots = <List<Vector3>>[];
  final worlds = <List<Quaternion>>[], ups = <List<double>>[];
  // (Where an arc leaps to and a light goes, and which way it looks.)
  final aims = <List<Vector3>>[];
  for (var i = 0; i < n; i++) {
    final at = <String, (Vector3, Quaternion)>{};
    for (final j in body) {
      final r = c.rotations[j.name];
      final q = r == null
          ? Quaternion.identity()
          : Quaternion(r[i * 4], r[i * 4 + 1], r[i * 4 + 2], r[i * 4 + 3]);
      final up = j.parent;
      final moved = up == null ? c.rootPlace : c.places[j.name];
      final here = moved != null
          ? Vector3(moved[i * 3], moved[i * 3 + 1], moved[i * 3 + 2])
          : j.bind - bind[up]!;
      if (up == null) {
        at[j.name] = (here, q);
      } else {
        final (pp, pq) = at[up]!;
        at[j.name] = (pp + _turn(pq, here), pq * q);
      }
    }
    spots.add([
      for (final f in flames)
        () {
          final (pp, pq) = at[f.parent]!;
          return pp + _turn(pq, f.bind - bind[f.parent]!);
        }(),
    ]);
    worlds.add([for (final f in flames) at[f.parent]!.$2]);
    Vector3 on(String j, Vector3 p) {
      final (jp, jq) = at[j]!;
      return jp + _turn(jq, p - bind[j]!);
    }

    aims.add([
      for (final s in seats)
        if (s.toJoint == elementGround)
          // (The same spot for as long as it strikes.)
          () {
            final key = sparks
                .where((e) => e.group == s.group && e.at < c.times[i] + 1e-3)
                .lastOrNull;
            final first = key == null
                ? null
                : c.times.indexWhere((t) => t > key.at - 1e-4);
            if (first != null &&
                first >= 0 &&
                first < i &&
                c.times[i] < key!.at + key.lasts) {
              return aims[first][seats.indexOf(s)];
            }
            final from = on(s.joint, s.at);
            return Vector3(
              from.x * 0.6,
              0,
              math.max(from.z + 0.25 * from.y, s.to!.z),
            );
          }()
        else if (s.kind == 'arc')
          on(s.toJoint!, s.to!)
        else if (s.follow case final f?)
          f.entries.fold(
            Vector3.zero(),
            (a, e) => a + on(e.key, s.at) * e.value,
          )
        else
          Vector3.zero(),
    ]);
    ups.add([
      for (final (k, f) in flames.indexed)
        _turn(at[f.parent]!.$2, seats[k].out.normalized()).y,
    ]);
  }
  final top = Vector3(0, 1, 0);
  final from = ready != null && _sameBody(c, 0, ready, body);
  final to = ready != null && _sameBody(c, n - 1, ready, body);
  // How much of [ready] is in key [i], at the start and at the end.
  const over = 0.2;
  double first(int i) => from ? 1 - _smooth(0, over, c.times[i]) : 0;
  double end(int i) => to ? 1 - _smooth(0, over, c.times.last - c.times[i]) : 0;
  final moved = <String, Float32List>{};
  for (var k = 0; k < flames.length; k++) {
    final s = seats[k];
    if (s.kind == 'bristle') {
      _raise(c, turns[k], sizes[k]);
      continue;
    }
    if (s.kind == 'filament') {
      _crawl(c, k, s, turns[k], sizes[k]);
      continue;
    }
    if (s.kind == 'flash') {
      final o = moved[flames[k].name] = Float32List(n * 3);
      _strikeGround(
        c,
        k,
        s,
        spots,
        worlds,
        aims,
        sparks,
        turns[k],
        sizes[k],
        o,
        bind[s.joint]!,
      );
      continue;
    }
    if (s.kind == 'light') {
      final o = moved[flames[k].name] = Float32List(n * 3);
      _shine(
        c,
        k,
        s,
        spots,
        worlds,
        aims,
        turns[k],
        sizes[k],
        o,
        bind[s.joint]!,
      );
      continue;
    }
    if (s.kind == 'arc') {
      _leap(
        c,
        k,
        s,
        spots,
        worlds,
        aims,
        sparks,
        turns[k],
        sizes[k],
        hangs[k]!,
      );
      continue;
    }
    final q0 = ready?.rotations[flames[k].name];
    final s0 = ready?.scales[flames[k].name];
    // (Which way it points there.)
    Vector3 there(int key) =>
        _turn(worlds[key][k] * Quaternion(q0![0], q0[1], q0[2], q0[3]), top);
    final starts = from ? there(0) : top, ends = to ? there(n - 1) : top;
    final phase = 2 * math.pi * _hash(k, 2, 23);
    final slow = beat(2.1 + 0.8 * _hash(k, 3, 23));
    final fast = beat(4.6 + 1.6 * _hash(k, 4, 23));
    for (var i = 0; i < n; i++) {
      final t = c.times[i];
      // Blown back by how fast its seat goes (smoothed over a few keys).
      Vector3 spot(int key) => c.loop
          ? spots[(key % (n - 1) + (n - 1)) % (n - 1)][k]
          : spots[key.clamp(0, n - 1)][k];
      final wind = (spot(i + 2) - spot(i - 2)) * (monsterClipFps / 4);
      if (c.rootSpeed != null) wind.z += c.rootSpeed!;
      final rise = 3.2 * math.sqrt(s.tall);
      var way = Vector3(
        -wind.x / rise + 0.16 * math.sin(slow * t + phase),
        1,
        -wind.z / rise + 0.13 * math.cos(slow * t + phase * 1.7),
      );
      final weed = !s.lit;
      if (weed) {
        // (Its foot trails, not its top.)
        way = Vector3(-way.x * 0.6, 1, -way.z * 0.6);
      }
      final flat = math.sqrt(way.x * way.x + way.z * way.z);
      // (However fast, it never lies quite flat.)
      if (flat > 1.5) way = Vector3(way.x * 1.5 / flat, 1, way.z * 1.5 / flat);
      way.normalize();
      final (k0, k1) = (first(i), end(i));
      final k2 = math.max(k0, k1);
      if (k2 > 0) {
        way = (way * (1 - k2) + (k0 >= k1 ? starts : ends) * k2).normalized();
      }
      final under = worlds[i][k];
      var q = (under.conjugated() * _between(top, way))..normalize();
      final p = was[k];
      if (p != null && p.x * q.x + p.y * q.y + p.z * q.z + p.w * q.w < 0) {
        q = Quaternion(-q.x, -q.y, -q.z, -q.w);
      }
      was[k] = q;
      turns[k][i * 4] = q.x;
      turns[k][i * 4 + 1] = q.y;
      turns[k][i * 4 + 2] = q.z;
      turns[k][i * 4 + 3] = q.w;
      if (weed) {
        // (What reaches the ground lies in a heap on it, drawn in where it
        // leans.)
        final lean = math.sqrt(math.max(0.0, 1 - way.y * way.y));
        final wide = s.tall * (s.kind == 'vine' ? 0.4 * s.wide : 0.16) * lean;
        final high = math.max(0.0, spots[i][k].y - 0.02 * s.tall);
        var girth = (0.7 * high / math.max(wide, 1e-9)).clamp(0.02, 1.0);
        final roll = _between(top, way);
        final (ax, az) = (
          _turn(roll, Vector3(1, 0, 0)).y,
          _turn(roll, Vector3(0, 0, 1)).y,
        );
        final low = hangs[k]!;
        // (As long as its lowest corner allows; thinner if that is nothing.)
        double most() {
          var room = 1.0;
          for (var v = 0; v + 2 < low.length; v += 3) {
            final side = girth * (low[v] * ax + low[v + 2] * az);
            if (low[v + 1] > -1e-6 * s.tall) {
              if (high + side < 0) return 0;
              continue;
            }
            room = math.min(room, (high + side) / (-low[v + 1] * way.y));
          }
          return room;
        }

        var room = most();
        while (room < 0.02 && girth > 0.02) {
          girth = math.max(0.02, girth * 0.7);
          room = most();
        }
        room = math.max(0.02, room);
        sizes[k][i * 3] = girth;
        sizes[k][i * 3 + 1] = room;
        sizes[k][i * 3 + 2] = girth;
        continue;
      }
      // (Under the body it is put out.)
      final free = 0.05 + 0.95 * _smooth(-0.35, 0.15, ups[i][k]);
      // (Water comes in spurts, each vent in its own time.)
      final lick = s.kind == 'plume'
          // (Spores in slow puffs.)
          ? 0.86 +
                0.34 * math.sin(slow * t + phase) +
                0.05 * math.sin(fast * t + phase * 2.3)
          : s.kind == 'jet'
          ? 0.78 +
                0.4 * math.sin(slow * t + phase) +
                0.08 * math.sin(fast * t + phase * 2.3)
          : 1 +
                0.17 * math.sin(slow * t + phase) +
                0.13 * math.sin(fast * t + phase * 2.3);
      final girth = 1 - 0.1 * math.sin(fast * t + phase * 2.3);
      sizes[k][i * 3] = girth * free;
      sizes[k][i * 3 + 1] = lick * free;
      sizes[k][i * 3 + 2] = girth * free;
      if (k2 > 0) {
        for (var x = 0; x < 3; x++) {
          sizes[k][i * 3 + x] += (s0![x] - sizes[k][i * 3 + x]) * k2;
        }
      }
    }
  }
  return MonsterClip(
    id: c.id,
    label: c.label,
    duration: c.duration,
    loop: c.loop,
    group: c.group,
    times: c.times,
    rotations: {
      ...c.rotations,
      for (final (k, f) in flames.indexed) f.name: turns[k],
    },
    rootPlace: c.rootPlace,
    events: c.events,
    rootSpeed: c.rootSpeed,
    rootOffset: c.rootOffset,
    places: {...c.places, ...moved},
    scales: {
      ...c.scales,
      for (final (k, f) in flames.indexed) f.name: sizes[k],
    },
    effects: c.effects,
  );
}

/// For each key of [c], the key a spark of [group] is posed at: its own
/// while it leaps, the nearest in the key before and the one after (so it
/// grows and dies where it stands), null where there is none.
List<int?> _sparkKeys(MonsterClip c, List<ElementSpark> sparks, String group) {
  final n = c.times.length;
  bool live(int i) => i >= 0 && i < n && _sparking(sparks, group, c.times[i]);
  return [
    for (var i = 0; i < n; i++)
      live(i)
          ? i
          : live(i + 1)
          ? i + 1
          : live(i - 1)
          ? i - 1
          : null,
  ];
}

/// Arc [k] ([s]) in [c]: at the moments its group sparks ([sparks]) it
/// reaches from its seat to where it leaps to however the body moves,
/// rolled another way every other key, so no two strikes look alike; it is
/// not there at any other time, nor where the gap is too wide.
void _leap(
  MonsterClip c,
  int k,
  ElementSeat s,
  List<List<Vector3>> spots,
  List<List<Quaternion>> worlds,
  List<List<Vector3>> aims,
  List<ElementSpark> sparks,
  Float32List turn,
  Float32List size,
  List<double> corners,
) {
  final keys = _sparkKeys(c, sparks, s.group);
  Quaternion? was;
  var beat = -1;
  for (var i = 0; i < c.times.length; i++) {
    final live = keys[i] == i;
    beat = live ? beat + 1 : -1;
    var q = Quaternion.identity();
    var (girth, long) = (0.01, 0.01);
    if (keys[i] case final at?) {
      final reach = aims[at][k] - spots[at][k];
      final far = reach.length;
      final way = far < 1e-6 ? Vector3(0, 1, 0) : reach / far;
      final strike = at == i ? beat ~/ 2 : (at > i ? 0 : 9);
      final roll =
          _between(Vector3(0, 1, 0), way) *
          _spin(2 * math.pi * _hash(strike, k, 229));
      q = (worlds[at][k].conjugated() * roll)..normalize();
      if (live && far < s.most * s.tall) {
        girth = 0.75 + 0.5 * _hash(beat, k, 233);
        long = math.max(0.01, far / s.tall);
        // (Beside the ground its crooks are drawn in: none goes into it.)
        final ax = _turn(roll, Vector3(1, 0, 0)).y;
        final az = _turn(roll, Vector3(0, 0, 1)).y;
        final from = spots[i][k].y, rise = reach.y / s.tall;
        for (var v = 0; v + 2 < corners.length; v += 3) {
          final down = -(corners[v] * ax + corners[v + 2] * az);
          final high = math.max(0.0, from + corners[v + 1] * rise);
          if (down * girth > high) girth = math.max(0.01, high / down);
        }
      }
    }
    final p = was;
    if (p != null && p.x * q.x + p.y * q.y + p.z * q.z + p.w * q.w < 0) {
      q = Quaternion(-q.x, -q.y, -q.z, -q.w);
    }
    was = q;
    turn[i * 4] = q.x;
    turn[i * 4 + 1] = q.y;
    turn[i * 4 + 2] = q.z;
    turn[i * 4 + 3] = q.w;
    size[i * 3] = girth;
    size[i * 3 + 1] = long;
    size[i * 3 + 2] = girth;
  }
}

/// Flash [k] ([s]) in [c]: flat on the ground where its group's bolt hits,
/// for as long as it does; it is biggest as it hits.
void _strikeGround(
  MonsterClip c,
  int k,
  ElementSeat s,
  List<List<Vector3>> spots,
  List<List<Quaternion>> worlds,
  List<List<Vector3>> aims,
  List<ElementSpark> sparks,
  Float32List turn,
  Float32List size,
  Float32List place,
  Vector3 root0,
) {
  final keys = _sparkKeys(c, sparks, s.group);
  for (var i = 0; i < c.times.length; i++) {
    final t = c.times[i];
    final at = keys[i];
    final q = worlds[at ?? i][k];
    final root = spots[at ?? i][k] - _turn(q, s.at - root0);
    final on = at == i;
    final here = at == null
        ? s.at - root0
        : _turn(q.conjugated(), aims[at][k] - root);
    place[i * 3] = here.x;
    place[i * 3 + 1] = here.y;
    place[i * 3 + 2] = here.z;
    final flat = at == null
        ? Quaternion.identity()
        : q.conjugated() * _spin(at ~/ 2 * 1.3);
    turn[i * 4] = flat.x;
    turn[i * 4 + 1] = flat.y;
    turn[i * 4 + 2] = flat.z;
    turn[i * 4 + 3] = flat.w;
    var big = 0.01;
    if (on) {
      final e = sparks.lastWhere((e) => e.group == s.group && e.at < t + 1e-3);
      final f = (t - e.at) / e.lasts;
      big = (1.15 - 0.6 * f) * (0.8 + 0.2 * _hash(i ~/ 2, k, 263));
    }
    size[i * 3] = big;
    size[i * 3 + 1] = big;
    size[i * 3 + 2] = big;
  }
}

Quaternion _spin(double a) => Quaternion.axisAngle(Vector3(0, 1, 0), a);

/// Filament [k] ([s]) in [c]: it wanders over the inside of its ball from
/// the middle of it. Whole rounds of it in every move, so each starts and
/// ends the same.
void _crawl(
  MonsterClip c,
  int k,
  ElementSeat s,
  Float32List turn,
  Float32List size,
) {
  final rounds = math.max(1, (c.duration / 2.6).round());
  Quaternion? was;
  for (var i = 0; i < c.times.length; i++) {
    final w = 2 * math.pi * c.times[i] / c.duration * rounds;
    final a = 2 * math.pi * s.phase;
    // (Round and round it, nodding up and down.)
    final round = a + (s.turn.isEven ? w : -w);
    final lift = 0.9 * math.sin(a * 2.3) + 0.55 * math.sin(2 * w + a * 3);
    final way = Vector3(
      math.cos(round) * math.cos(lift),
      math.sin(lift),
      math.sin(round) * math.cos(lift),
    );
    var q = _between(Vector3(0, 1, 0), way)..normalize();
    final p = was;
    if (p != null && p.x * q.x + p.y * q.y + p.z * q.z + p.w * q.w < 0) {
      q = Quaternion(-q.x, -q.y, -q.z, -q.w);
    }
    was = q;
    turn[i * 4] = q.x;
    turn[i * 4 + 1] = q.y;
    turn[i * 4 + 2] = q.z;
    turn[i * 4 + 3] = q.w;
    final girth = 0.85 + 0.35 * math.sin(3 * w + a * 5);
    size[i * 3] = girth;
    size[i * 3 + 1] = 1;
    size[i * 3 + 2] = girth;
  }
}

/// A clump of hair in [c]: lying down but for a fight, half up as the
/// monster faces one, straight up as it strikes or snarls.
void _raise(MonsterClip c, Float32List turn, Float32List size) {
  const lies = 0.14, half = 0.5;
  final end = c.times.last;
  final hit = c.events.firstOrNull?.$1;
  for (var i = 0; i < c.times.length; i++) {
    final t = c.times[i];
    var up = c.group == 'battle' ? half : lies;
    if (c.id == 'threat') up = 1;
    if (c.id == 'ko') up = half + (lies - half) * _smooth(0.2, 0.7, t / end);
    if (c.group == 'battle' && !c.loop && hit != null) {
      up +=
          (1 - half) *
          _smooth(0, hit * 0.7, t) *
          (1 - _smooth(hit + (end - hit) * 0.3, end, t));
    }
    turn[i * 4 + 3] = 1;
    size[i * 3] = 1;
    size[i * 3 + 1] = up;
    size[i * 3 + 2] = 1;
  }
}

/// Light [k] ([s]) in [c]: it goes with the skin it is on, and a pulse runs
/// through them all, one row after another. They go out one by one as the
/// monster is knocked out.
void _shine(
  MonsterClip c,
  int k,
  ElementSeat s,
  List<List<Vector3>> spots,
  List<List<Quaternion>> worlds,
  List<List<Vector3>> aims,
  Float32List turn,
  Float32List size,
  Float32List place,
  Vector3 root0,
) {
  final n = c.times.length;
  // (Whole pulses, so every move starts and ends on the same one.)
  final runs = math.max(1, (c.duration / 1.6).round());
  for (var i = 0; i < n; i++) {
    final q = worlds[i][k];
    final root = spots[i][k] - _turn(q, s.at - root0);
    final here = s.follow == null
        ? s.at - root0
        : _turn(q.conjugated(), aims[i][k] - root);
    place[i * 3] = here.x;
    place[i * 3 + 1] = here.y;
    place[i * 3 + 2] = here.z;
    turn[i * 4 + 3] = 1;
    final t = (c.times[i] / c.duration * runs - s.phase) % 1.0;
    // (Quick up, slow down.)
    final pulse = t < 0.12 ? t / 0.12 : math.pow(1 - (t - 0.12) / 0.88, 3);
    var big = 0.5 + (elementLightMost - 0.5) * pulse;
    if (c.id == 'ko') {
      final gone = 0.4 + 0.45 * _hash(k, 1, 239);
      big *= 1 - 0.99 * _smooth(gone, gone + 0.08, c.times[i] / c.duration);
    }
    size[i * 3] = big;
    size[i * 3 + 1] = big;
    size[i * 3 + 2] = big;
  }
}

/// [v] turned by [q] the way a node's matrix turns it.
Vector3 _turn(Quaternion q, Vector3 v) => q.conjugated().rotated(v);

// -------------------------------------------------------------- the effect

/// The effects that stay on [d], over [spots] (an attach point or joint,
/// and how many metres of the monster it covers there).
List<MonsterWornEffect> elementEffects(
  MonsterDesign d,
  List<(String, double)> spots, {
  String mouth = 'mouth',
  double mouthMetres = 1,
}) => switch (_pick(d, elementEffectSlot)) {
  'fireEmbers' => [
    for (final (n, (at, metres)) in spots.indexed)
      (
        effect: 'coat_embers',
        at: at,
        metres: metres,
        // (None in step with the next.)
        start: (n * 1.07) % 2.4,
        colour: _glowOf(d),
      ),
  ],
  final wet when elementOf(wet) == 'water' => [
    if (wet != 'waterFroth')
      for (final (n, (at, metres)) in spots.indexed)
        (
          effect: 'coat_drips',
          at: at,
          metres: metres,
          start: (n * 1.07) % 2.4,
          colour: _glowOf(d),
        ),
    if (wet != 'waterDrips')
      (
        effect: 'mouth_froth',
        at: mouth,
        metres: mouthMetres,
        start: 0.0,
        colour: _glowOf(d),
      ),
  ],
  final live when elementOf(live) == 'electric' => [
    for (final (n, (at, metres)) in spots.indexed)
      (
        effect: live == 'electricMotes' ? 'coat_motes' : 'coat_sparks',
        at: at,
        metres: metres,
        start: (n * 1.07) % 2.4,
        colour: _glowOf(d),
      ),
  ],
  final foul when elementOf(foul) == 'poison' => [
    if (foul != 'poisonDrool')
      for (final (n, (at, metres)) in spots.indexed)
        (
          effect: 'coat_spores',
          at: at,
          metres: metres,
          start: (n * 1.07) % 2.4,
          colour: _glowOf(d),
        ),
    if (foul != 'poisonSpores')
      (
        effect: 'mouth_drool',
        at: mouth,
        metres: mouthMetres,
        start: 0.0,
        colour: _glowOf(d),
      ),
  ],
  _ => const [],
};

/// The colour each effect that stays on a monster is made in.
const _effectHome = {
  'coat_drips': waterGlow,
  'mouth_froth': waterGlow,
  'coat_spores': poisonGlow,
  'mouth_drool': poisonGlow,
  'coat_sparks': electricGlow,
  'coat_motes': electricGlow,
};

/// The version of [effect] a game pack carries that is nearest to
/// [colour]: the effect itself where that is its own, or one of its
/// `shootingTints`.
String elementEffectTinted(String effect, int colour) {
  double far(int c) {
    double d(int s) => (((c >> s) & 255) - ((colour >> s) & 255)).toDouble();
    return d(16) * d(16) + d(8) * d(8) + d(0) * d(0);
  }

  var best = effect, least = far(_effectHome[effect] ?? elementGlow);
  for (final t in vfx.shootingTints.entries) {
    if (far(t.value) < least) {
      best = '${effect}_${t.key}';
      least = far(t.value);
    }
  }
  return best;
}

/// What a game reads of [d]'s element (its file's `game.element`).
/// [clips] and [sparks]: when current leaps in each move, from where to
/// where ('ground': it strikes the ground), for a game's sound and light.
/// [rocks]: the stones that grow on it.
Map<String, Object?> elementFacts(
  MonsterDesign d,
  List<ElementSeat> seats, {
  List<MonsterClip> clips = const [],
  List<ElementSpark> Function(MonsterClip c)? sparks,
  List<RockSeat> rocks = const [],
}) {
  String hex(int c) => '#${(c & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';
  final picks = {for (final s in elementSlots) s.id: _pick(d, s)};
  final names = elementJointNames(seats);
  return {
    'elements': [
      ...{for (final o in picks.values) ?elementOf(o)},
    ],
    'skin': picks['elementSkin'],
    'parts': picks['elementParts'],
    'effect': picks['elementEffect'],
    'glow': hex(_glowOf(d)),
    'glowHot': hex(_hotOf(d)),
    if (elementColourWorn(d, 'ore')) 'ore': hex(d.colors['ore'] ?? rockOre),
    if (rocks.isNotEmpty)
      'stones': [
        for (final s in rocks)
          {
            'kind': s.kind,
            'on': s.joint,
            'metres': (s.size * 2000).round() / 1000,
          },
      ],
    // (A list for each kind it can have.)
    for (final kind in [
      if (picks.values.any((o) => elementOf(o) == 'water')) ...[
        'jet',
        'weed',
      ] else if (picks.values.any((o) => elementOf(o) == 'poison')) ...[
        'plume',
        'vine',
      ] else if (picks.values.any((o) => elementOf(o) == 'electric')) ...[
        'arc',
        'light',
        'filament',
        'flash',
        'bristle',
      ] else if (!picks.values.any((o) => elementOf(o) == 'rock'))
        'flame',
    ])
      switch (kind) {
        'weed' => kind,
        'flash' => 'flashes',
        _ => '${kind}s',
      }: [
        for (final (n, s) in seats.indexed)
          if (s.kind == kind)
            {
              'joint': names[n],
              'on': s.joint,
              'group': s.group,
              'metres': (s.tall * 1000).round() / 1000,
            },
      ],
    if (sparks != null)
      'sparks': {
        for (final c in clips)
          if ([
                for (final e in sparks(c))
                  if (seats
                          .where((s) => s.kind == 'arc' && s.group == e.group)
                          .firstOrNull
                      case final s?)
                    {
                      'at': (e.at * 1000).round() / 1000,
                      'seconds': (e.lasts * 1000).round() / 1000,
                      'group': e.group,
                      'from': s.joint,
                      'to': s.toJoint,
                    },
              ]
              case final list when list.isNotEmpty)
            c.id: list,
      },
  };
}

/// [m]'s bounds without what stands, hangs or blows off it (its own
/// size).
(Vector3, Vector3) elementBodyBounds(MonsterModel m) {
  final own = RegExp(
    r'^(flame|jet|weed|plume|vine|arc|light|filament|flash|bristle)\d+$',
  );
  bool off(MonsterPiece p) => own.hasMatch(p.joint);
  if (!m.pieces.any(off)) return m.bounds;
  final lo = Vector3.all(double.infinity), hi = Vector3.all(-double.infinity);
  for (final p in m.pieces) {
    if (off(p)) continue;
    final at = m.joint(p.joint).bind, pos = p.mesh.positions;
    for (var i = 0; i + 2 < pos.length; i += 3) {
      final v = at + Vector3(pos[i], pos[i + 1], pos[i + 2]);
      Vector3.min(lo, v, lo);
      Vector3.max(hi, v, hi);
    }
  }
  return (lo, hi);
}
