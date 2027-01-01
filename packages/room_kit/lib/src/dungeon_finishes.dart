/// Dungeon finishes from the owner's own photos (dungeon_photos.g.dart,
/// made by tool/dungeon_photos.py from the Photo World textures): cave
/// rock, dirt and scree; a ruin's dressed blocks, coursed stone,
/// flagstones and moss; a sewer's sooty brick, glazed tile and stained
/// concrete; a factory's rusted sheet, dock concrete, cracked slab and
/// tread plate.
///
/// Each is kept as grey grain only, cut to five flat steps (banded, never
/// a smooth blur), tinted by the finish's colour (shade leaning purple,
/// light warm, like the other photo tiles), every texel reduced to 15
/// bits: 64 texels over 2 m.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:character_kit/facet.dart' show mixColor;

import 'finishes.dart';
import 'pack_art.dart' show to15;
import 'skater_art.dart' show RoomTexture;

part 'dungeon_photos.g.dart';

/// Tile [name] as it was photographed (its size, its greys, 128 their
/// middle), not cut to steps: for the realistic look. Null: no such tile.
(int, Uint8List)? dungeonPhotoTile(String name) => switch (_tiles[name]) {
  (final n, final data) => (n, base64Decode(data)),
  null => null,
};

/// Tile [name]'s grain, -1 .. 1 in five steps, and its size.
(Float32List, int) _grain(String name) {
  final (n, data) = _tiles[name]!;
  final b = base64Decode(data);
  return (
    Float32List.fromList([
      for (final v in b) (((v - 128) / 56).clamp(-1.0, 1.0) * 2).round() / 2,
    ]),
    n,
  );
}

/// [c] toward the shade's ink (k < 0) or toward warm light (k > 0).
int _tone(int c, double k) =>
    k < 0 ? mixColor(c, 0xFF1E1A2A, -k) : mixColor(c, 0xFFF4EEDC, k);

const _w = {FinishUse.walls};
const _wc = {FinishUse.walls, FinishUse.ceiling};
const _f = {FinishUse.floor};
const _fw = {FinishUse.floor, FinishUse.walls};
const _all = {FinishUse.floor, FinishUse.walls, FinishUse.ceiling};

/// A finish from photo tile [name] in [colour], its grain swinging
/// [swing] either way (shade bites deeper than light lifts); [soft]
/// blends each texel with its neighbours a little (fine grit that would
/// flicker at the PS1 look's low resolution).
RoomFinish _photo(
  String id,
  String label,
  Set<FinishUse> uses,
  String name,
  int colour, {
  double swing = 0.28,
  bool soft = false,
  bool bends = false,
}) => RoomFinish(
  id,
  label,
  uses,
  colour,
  (_) {},
  metres: 2,
  size: 64,
  bends: bends,
  source: () {
    final (g, n) = _grain(name);
    double at(int u, int v) => g[(v % n) * n + u % n];
    final px = Uint32List(64 * 64);
    for (var y = 0; y < 64; y++) {
      for (var x = 0; x < 64; x++) {
        var k =
            (soft
                ? at(x, y) * 0.6 +
                      (at(x + 1, y) +
                              at(x + n - 1, y) +
                              at(x, y + 1) +
                              at(x, y + n - 1)) *
                          0.1
                : at(x, y)) *
            swing;
        if (k < 0) k *= 1.4;
        px[y * 64 + x] = to15(_tone(colour, k.clamp(-1.0, 1.0)));
      }
    }
    return px;
  },
);

/// The dungeon finishes, ids `dg...` (finishes.dart offers them with the
/// rest). Each kind's set: [dungeonKindFinishes].
final dungeonFinishes = <RoomFinish>[
  // Cave.
  _photo('dgCaveRock', 'Cave rock', _wc, 'caveRock', 0xFF6C6070, bends: true),
  _photo('dgCaveOchre', 'Ochre rock', _wc, 'caveRock', 0xFF9A7A5A, bends: true),
  _photo(
    'dgCaveCrystal',
    'Crystal rock',
    _wc,
    'caveRock',
    0xFF3E6A78,
    bends: true,
  ),
  _photo('dgCaveDirt', 'Cave dirt', _f, 'caveDirt', 0xFF7A6250, bends: true),
  _photo(
    'dgCaveScree',
    'Scree',
    _f,
    'caveScree',
    0xFF8A7E74,
    soft: true,
    bends: true,
  ),
  // Ruin.
  _photo('dgRuinBlocks', 'Ruin blocks', _wc, 'ruinBlocks', 0xFFB4A88E),
  _photo('dgRuinRose', 'Rose stone', _wc, 'ruinBlocks', 0xFFC89A8E),
  _photo('dgRuinCourses', 'Coursed stone', _wc, 'ruinCourses', 0xFFA89276),
  _photo('dgRuinFlags', 'Flagstones', _f, 'ruinFlags', 0xFF9C988A),
  _photo('dgRuinMoss', 'Mossy stone', _fw, 'ruinMoss', 0xFF6E8A4A),
  // Sewer.
  _photo('dgSewerBrick', 'Sooty brick', _wc, 'sewerBrick', 0xFF7A5A4A),
  _photo('dgSewerTile', 'Sewer tile', _w, 'sewerTile', 0xFFB8C8B0),
  _photo('dgSewerGrape', 'Grape tile', _w, 'sewerTile', 0xFF8A78B0),
  // (Old tile under soot and run-off: a sewer's own walls.)
  _photo('dgSewerTileGrimy', 'Grimy tile', _w, 'sewerTileGrimy', 0xFF8A8A7A),
  _photo(
    'dgSewerGrime',
    'Stained concrete',
    _all,
    'sewerGrime',
    0xFF6E7066,
    soft: true,
  ),
  // Factory.
  _photo('dgFactoryRust', 'Rusted sheet', _w, 'factoryRust', 0xFF8A4E36),
  _photo('dgFactoryTeal', 'Teal sheet', _w, 'factoryRust', 0xFF3C8C86),
  _photo(
    'dgFactoryConcrete',
    'Dock concrete',
    _all,
    'factoryConcrete',
    0xFFA8A49A,
    soft: true,
  ),
  _photo(
    'dgFactoryCracked',
    'Cracked slab',
    _f,
    'factoryCracked',
    0xFF8C8A84,
    soft: true,
  ),
  _photo('dgTreadPlate', 'Tread plate', _f, 'treadPlate', 0xFF8A8E96),
];

/// Each dungeon kind's finish ids (its walls, floors and ceilings).
const dungeonKindFinishes = <String, List<String>>{
  'cave': [
    'dgCaveRock',
    'dgCaveOchre',
    'dgCaveCrystal',
    'dgCaveDirt',
    'dgCaveScree',
  ],
  'ruin': [
    'dgRuinBlocks',
    'dgRuinRose',
    'dgRuinCourses',
    'dgRuinFlags',
    'dgRuinMoss',
  ],
  'sewer': [
    'dgSewerBrick',
    'dgSewerTileGrimy',
    'dgSewerTile',
    'dgSewerGrape',
    'dgSewerGrime',
  ],
  'factory': [
    'dgFactoryRust',
    'dgFactoryTeal',
    'dgFactoryConcrete',
    'dgFactoryCracked',
    'dgTreadPlate',
  ],
};

/// The dungeon dressing's photo materials as object textures (grey
/// grain, tinted by the part's colour like the other photo tiles):
/// `dg_rust` (rusted sheet), `dg_tread` (tread plate), `dg_concrete`,
/// `dg_grime` (stained concrete), `dg_water` (still water's ripples),
/// `dg_cardboard`, `dg_wood` (plywood), `dg_chip` (chipped paint on
/// metal), `dg_paint` (painted steel, rust runs), `dg_steel` (scratched).
final Map<String, RoomTexture> dungeonTextures = {
  for (final (id, name) in const [
    ('dg_rust', 'factoryRust'),
    ('dg_tread', 'treadPlate'),
    ('dg_concrete', 'factoryConcrete'),
    ('dg_grime', 'sewerGrime'),
    ('dg_water', 'sewerWater'),
    ('dg_cardboard', 'propCardboard'),
    ('dg_wood', 'propWood'),
    ('dg_chip', 'propChipPaint'),
    ('dg_paint', 'propPaint'),
    ('dg_steel', 'propSteel'),
  ])
    id: RoomTexture.made(id, 64, 64, () {
      final (g, n) = _grain(name);
      final px = Uint32List(64 * 64);
      for (var y = 0; y < 64; y++) {
        for (var x = 0; x < 64; x++) {
          final v = (0xD8 + g[(y % n) * n + x % n] * 0x28).round().clamp(
            0,
            255,
          );
          px[y * 64 + x] = to15(0xFF000000 | v << 16 | v << 8 | v);
        }
      }
      return px;
    }),
};
