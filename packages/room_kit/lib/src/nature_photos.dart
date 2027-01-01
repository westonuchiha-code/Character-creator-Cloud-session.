/// The outdoors from the owner's own photos (nature_photos.g.dart, made
/// by tool/nature_photos.py from the Photo World textures): leaves,
/// needles, bark and stone as plant and rock textures ([naturePhotoOf]:
/// the nature pieces' Photo look), and park grass, bare earth, leaf
/// litter, stony gravel and pavement slabs as ground finishes
/// ([natureGroundFinishes]).
///
/// Each is kept as grey grain only, cut to five flat steps (banded, never
/// a smooth blur), its colour the part's or the ground's (so every
/// colourway keeps it), every texel reduced to 15 bits: the photo reads
/// as pixel art, 32 texels a metre.
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart' show mixColor;

import 'finishes.dart';
import 'pack_art.dart' show to15;
import 'skater_art.dart' show RoomTexture;

part 'nature_photos.g.dart';

/// Tile [name] as it was photographed (its size, its greys, 128 their
/// middle), not cut to steps: for the realistic look. Null: no such tile.
(int, Uint8List)? naturePhotoTile(String name) => switch (_tiles[name]) {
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

int _g(int v) {
  final c = v.clamp(0, 255);
  return to15(0xFF000000 | c << 16 | c << 8 | c);
}

/// A plant's or a rock's photo texture: grey round the painted ones'
/// own middle (0xDC), deep shade under it, a little light over.
RoomTexture _plant(String id, String name) {
  final (g, n) = _grain(name);
  return RoomTexture.made(id, n, n, () {
    return Uint32List.fromList([
      for (final v in g) _g(0xDC + (v < 0 ? v * 0x58 : v * 0x23).round()),
    ]);
  });
}

/// The nature pieces' photo textures by id (`np_...`), spread into
/// [roomTextures] with the painted ones.
final naturePhotoTextures = <String, RoomTexture>{
  'np_leaf': _plant('np_leaf', 'leaf'),
  'np_needle': _plant('np_needle', 'needle'),
  'np_shrub': _plant('np_shrub', 'shrub'),
  'np_bark': _plant('np_bark', 'bark'),
  'np_rock': _plant('np_rock', 'rock'),
  'np_earth': _plant('np_earth', 'earth'),
  'np_turf': _plant('np_turf', 'grass'),
  // (Cast concrete for the street objects' footings and stone bollards.)
  'np_concrete': _plant('np_concrete', 'concrete'),
  // (The beach set's: a straw umbrella's thatch, a jetty's weathered
  // boards.)
  'np_thatch': _plant('np_thatch', 'thatch'),
  'np_boards': _plant('np_boards', 'boards'),
};

/// The Photo look's texture for painted nature texture [tex] (the same
/// when it has none: a frond keeps its own).
String naturePhotoOf(String tex) => switch (tex) {
  'nt_leaf' => 'np_leaf',
  'nt_needle' => 'np_needle',
  'nt_bark' => 'np_bark',
  'nt_rock' => 'np_rock',
  _ => tex,
};

/// [c] toward the shade's ink (k < 0: shadows lean purple) or toward
/// warm light (k > 0).
int _tone(int c, double k) =>
    k < 0 ? mixColor(c, 0xFF1E1A2A, -k) : mixColor(c, 0xFFF4EEDC, k);

/// A ground finish from photo tile [name] (64 texels, 2 m; a smaller
/// tile laid across it), in [colour], its grain swinging [swing] either
/// way. [soft] grain is blurred with its neighbours first: fine grit
/// that would flicker like TV static at the PS1 look's low resolution
/// (asphalt) stays, but quietly.
RoomFinish _ground(
  String id,
  String label,
  String name,
  int colour, {
  double swing = 0.26,
  int joints = 0,
  bool soft = false,
  bool bends = false,
}) => RoomFinish(
  id,
  label,
  const {FinishUse.floor},
  colour,
  (_) {},
  bends: bends,
  metres: 2,
  size: 64,
  source: () {
    final (g, n) = _grain(name);
    final px = Uint32List(64 * 64);
    for (var y = 0; y < 64; y++) {
      for (var x = 0; x < 64; x++) {
        double at(int u, int v) => g[(v % n) * n + u % n];
        var k =
            (soft
                ? at(x, y) * 0.4 +
                      (at(x + 1, y) +
                              at(x + n - 1, y) +
                              at(x, y + 1) +
                              at(x, y + n - 1)) *
                          0.15
                : at(x, y)) *
            swing;
        // (Shade bites deeper than light lifts.)
        if (k < 0) k *= 1.4;
        // (Cut joints between slabs [joints] texels square.)
        if (joints > 0) {
          final u = x % joints, w = y % joints;
          if (u == 0 || w == 0) {
            k = -0.34;
          } else if (u == 1 || w == 1) {
            k += 0.06;
          }
        }
        px[y * 64 + x] = to15(_tone(colour, k.clamp(-1.0, 1.0)));
      }
    }
    return px;
  },
);

/// The photo ground finishes (ground.dart offers them with the others;
/// ground_variety.dart lays them out without a visible repeat).
final natureGroundFinishes = <RoomFinish>[
  _ground('phGrass', 'Park grass', 'grass', 0xFF6A9C44, bends: true),
  _ground('phEarth', 'Bare earth', 'earth', 0xFF8A6446, bends: true),
  _ground('phLitter', 'Leaf litter', 'litter', 0xFF9A6A3E, bends: true),
  _ground(
    'phStones',
    'Stony gravel',
    'gravel',
    0xFF9A948A,
    swing: 0.32,
    bends: true,
  ),
  _ground('phSlabs', 'Pavement slabs', 'slab', 0xFFB4AEA2, swing: 0.3),
  // A shore's rounded stones (water.dart).
  _ground(
    'phPebbles',
    'Shore pebbles',
    'pebbles',
    0xFFA49C8E,
    swing: 0.34,
    bends: true,
  ),
  // The streets' (streets.dart): the town's blue-black asphalt and warm
  // slabs, plain grey asphalt and concrete, kerbstone.
  _ground(
    'phAsphalt',
    'Town asphalt',
    'asphalt',
    0xFF4C4A5E,
    swing: 0.14,
    soft: true,
  ),
  _ground(
    'phAsphaltGrey',
    'Asphalt',
    'asphalt',
    0xFF66625E,
    swing: 0.14,
    soft: true,
  ),
  _ground('phPavement', 'Town pavement', 'slab', 0xFFD4C2A4, swing: 0.3),
  _ground(
    'phConcrete',
    'Concrete pavement',
    'concrete',
    0xFFB6B4AE,
    swing: 0.16,
    soft: true,
    joints: 32,
  ),
  _ground('phKerb', 'Kerbstone', 'kerb', 0xFFC8C2B6, swing: 0.3),
  // A beach's (the owner's beach photos, 2026-12-21): dark, smooth wet
  // sand at the waterline (a water's wet band, water.dart) and dry sand
  // the wind has laid in ripples, both from the water photo's ripples.
  _ground(
    'phSandWet',
    'Wet sand',
    'water',
    0xFFB09468,
    swing: 0.16,
    soft: true,
    bends: true,
  ),
  _ground(
    'phSandRipple',
    'Rippled sand',
    'water',
    0xFFE6D2A2,
    swing: 0.2,
    bends: true,
  ),
  // An arena's (arena.dart): churned wet mud, and the painted plaster of
  // an empty pool, which curves up its sides (poured concrete's grain).
  _ground('phMud', 'Wet mud', 'earth', 0xFF59402F, swing: 0.3, bends: true),
  _ground(
    'phPoolAqua',
    'Pool paint, aqua',
    'concrete',
    0xFF5CC4C0,
    swing: 0.12,
    soft: true,
    bends: true,
  ),
  _ground(
    'phPoolCream',
    'Pool paint, cream',
    'concrete',
    0xFFEFE2C0,
    swing: 0.12,
    soft: true,
    bends: true,
  ),
  _ground(
    'phPoolCoral',
    'Pool paint, coral',
    'concrete',
    0xFFEC8A78,
    swing: 0.12,
    soft: true,
    bends: true,
  ),
];

/// The surf's foam along a lake's or a river's edge in water of [colour]
/// ([RoomWater.foam]): the water's own ripples with white foam over them
/// in the pebble photo's rounded bubbles, solid at the shore (its first
/// rows) and breaking into lace toward the open water (its last, plain
/// water), with a thin second line where the last wave reached. Laid
/// once across the foam's width, repeating along the edge every 2 m.
RoomFinish foamFinish(int colour) {
  final rgb = (colour & 0xFFFFFF).toRadixString(16).padLeft(6, '0');
  final water = waterFinish(colour);
  return RoomFinish(
    'foam_$rgb',
    'Surf foam',
    const {FinishUse.floor},
    0xFFF4FAF6,
    (_) {},
    bends: true,
    metres: 2,
    size: 64,
    source: () {
      final (g, n) = _grain('pebbles');
      final px = Uint32List.fromList(water.pixels());
      final white = to15(0xFFF4FAF6), shade = to15(0xFFCCE8EC);
      for (var y = 0; y < 64; y++) {
        final v = y / 63;
        // (How much of the row is foam: solid, thinning out, the
        // wave's line, then none.)
        final line = (v - 0.62) / 0.07;
        final dens =
            (1.15 - v * 1.7).clamp(0.0, 1.0) +
            0.75 * (1 - line * line).clamp(0.0, 1.0);
        for (var x = 0; x < 64; x++) {
          final k = g[(y % n) * n + x % n] * 0.5 + 0.5;
          if (k < dens - 0.05) {
            px[y * 64 + x] = k < dens - 0.3 ? white : shade;
          }
        }
      }
      return px;
    },
  );
}

/// A lake's or a river's surface in [colour] (water.dart): wind ripples
/// from the owner's photo, quiet (water that flickers reads as static).
RoomFinish waterFinish(int colour) {
  final rgb = (colour & 0xFFFFFF).toRadixString(16).padLeft(6, '0');
  return _ground(
    'water_$rgb',
    'Water',
    'water',
    0xFF000000 | colour,
    swing: 0.2,
    soft: true,
    bends: true,
  );
}

/// A wall's coping in [colour]: precast stone or painted concrete, its
/// grain quiet (it is a thin strip that would flicker in the PS1 look).
RoomFinish copingFinish(int colour) {
  final rgb = (colour & 0xFFFFFF).toRadixString(16).padLeft(6, '0');
  return _ground(
    'cap_$rgb',
    'Coping',
    'kerb',
    0xFF000000 | colour,
    swing: 0.12,
    soft: true,
  );
}

/// [f] with faint panel joints: a darker line every 2 m across and every
/// metre up, a lighter one beside it (a wall cast in panels).
RoomFinish panelledFinish(RoomFinish f) {
  final n = f.size;
  final across = (n * 2 / f.metres).round(), up = (n / f.metres).round();
  return RoomFinish(
    'panel_${f.id}',
    '${f.label} panels',
    f.uses,
    f.colour,
    (_) {},
    metres: f.metres,
    size: n,
    source: () {
      final px = Uint32List.fromList(f.pixels());
      if (across < 4 || up < 4) return px;
      for (var y = 0; y < n; y++) {
        for (var x = 0; x < n; x++) {
          final u = x % across, v = y % up;
          if (u == 0 || v == 0) {
            px[y * n + x] = to15(mixColor(px[y * n + x], 0xFF1E1A2A, 0.22));
          } else if (u == 1 || v == 1) {
            px[y * n + x] = to15(mixColor(px[y * n + x], 0xFFF4EEDC, 0.06));
          }
        }
      }
      return px;
    },
  );
}

/// Buildings' photo tiles (buildings.dart): how many metres each covers
/// and how far its grain swings.
const _buildingTiles = <String, (double, double)>{
  'brick': (2.85, 0.3),
  'stucco': (2.0, 0.16),
  'siding': (1.0, 0.26),
  'cast': (2.4, 0.18),
  'tiles': (1.2, 0.24),
  'shutter': (0.6, 0.3),
  'sheet': (1.5, 0.26),
  'shingle': (2.7, 0.3),
  'glass': (2.0, 0.22),
  'boards': (1.6, 0.26),
  'thatch': (1.8, 0.34),
  'sod': (1.4, 0.32),
};

/// A building's finish: photo tile [name] (`brick`, `stucco`, `siding`,
/// `cast`, `tiles`, `shutter`, `sheet`, `shingle`, `glass`, `boards`,
/// `thatch`, `sod`) in [colour],
/// its grain softened so it holds still in the PS1 look; `logs`: round
/// logs, painted ([_logWall]); `plaster`: smooth painted plaster, even all
/// over, `plasterWear`: it with faint marks run down from the picture's top
/// edge, gone by its foot, and `paint`: one flat colour ([_evenWall]).
RoomFinish buildingFinish(String name, int colour) {
  if (name == 'logs') return _logWall(colour);
  if (evenWalls.contains(name)) return _evenWall(name, colour);
  final (metres, swing) = _buildingTiles[name]!;
  final rgb = (colour & 0xFFFFFF).toRadixString(16).padLeft(6, '0');
  return RoomFinish(
    'bd_${name}_$rgb',
    name,
    const {FinishUse.walls},
    0xFF000000 | colour,
    (_) {},
    metres: metres,
    size: _tiles[name]!.$1,
    source: () {
      final (g, n) = _grain(name);
      double at(int u, int v) => g[(v % n) * n + u % n];
      final px = Uint32List(n * n);
      for (var y = 0; y < n; y++) {
        for (var x = 0; x < n; x++) {
          var k =
              (at(x, y) * 0.6 +
                  (at(x + 1, y) +
                          at(x + n - 1, y) +
                          at(x, y + 1) +
                          at(x, y + n - 1)) *
                      0.1) *
              swing;
          if (k < 0) k *= 1.4;
          px[y * n + x] = to15(_tone(0xFF000000 | colour, k.clamp(-1.0, 1.0)));
        }
      }
      return px;
    },
  );
}

/// The building finishes that are painted even, not photo tiles.
const evenWalls = {'plaster', 'plasterWear', 'paint'};

/// An even wall in [colour] (see [buildingFinish]).
RoomFinish _evenWall(String name, int colour) {
  final rgb = (colour & 0xFFFFFF).toRadixString(16).padLeft(6, '0');
  const n = 64;
  return RoomFinish(
    'bd_${name}_$rgb',
    name,
    const {FinishUse.walls},
    0xFF000000 | colour,
    (_) {},
    metres: 2,
    size: n,
    source: () {
      final c = 0xFF000000 | colour;
      final px = Uint32List(n * n)..fillRange(0, n * n, to15(c));
      if (name != 'plasterWear') return px;
      // (Each column its own length of mark, neighbours alike.)
      double wave(int x, int k, double by) =>
          math.sin((x / n * k + by) * 2 * math.pi);
      for (var x = 0; x < n; x++) {
        final long =
            0.45 +
            0.2 * wave(x, 3, 0.1) +
            0.15 * wave(x, 7, 0.4) +
            0.12 * wave(x, 13, 0.7);
        for (var y = 0; y < n; y++) {
          final k = (1 - y / (n * math.max(0.12, long))).clamp(0.0, 1.0);
          if (k == 0) continue;
          px[y * n + x] = to15(mixColor(c, 0xFF8C8478, k * 0.26));
        }
      }
      return px;
    },
  );
}

/// A log wall in [colour]: five round logs a repeat (1.25 m), each lit
/// on its upper curve and shaded under, a dark chinked seam between,
/// the grain running along with a few knots.
RoomFinish _logWall(int colour) {
  final rgb = (colour & 0xFFFFFF).toRadixString(16).padLeft(6, '0');
  const n = 40, logs = 5, h = n ~/ logs;
  return RoomFinish(
    'bd_logs_$rgb',
    'logs',
    const {FinishUse.walls},
    0xFF000000 | colour,
    (_) {},
    metres: 1.25,
    size: n,
    source: () {
      final c = 0xFF000000 | colour;
      final px = Uint32List(n * n);
      for (var y = 0; y < n; y++) {
        final row = y ~/ h, v = (y % h + 0.5) / h;
        for (var x = 0; x < n; x++) {
          int p;
          if (y % h == h - 1) {
            // (The chinking between two logs.)
            p = mixColor(c, 0xFF1E1A2A, 0.62);
          } else {
            // (Round: light over the top, shade under.)
            final curve = 0.28 - 0.62 * v;
            final grain =
                ((x * 7 + row * 13) % 11 < 2 ? -0.1 : 0.0) +
                (((x + row * 5) ~/ 3 + y) % 7 == 0 ? -0.06 : 0.0);
            final knot =
                (x - (row * 17 + 9) % n).abs() < 2 && (v - 0.45).abs() < 0.2
                ? -0.25
                : 0.0;
            p = _tone(c, (curve + grain + knot).clamp(-1.0, 1.0));
          }
          px[y * n + x] = to15(p);
        }
      }
      return px;
    },
  );
}

/// Road paint in [colour] (a street's lines): the paint flat, worn
/// through to the asphalt's grain here and there. Not a ground of its
/// own (street_build.dart's material `street:paint_<RRGGBB>`).
RoomFinish streetPaint(int colour) => RoomFinish(
  'stPaint',
  'Road paint',
  const {FinishUse.floor},
  colour,
  (_) {},
  metres: 2,
  size: 64,
  source: () {
    final (g, n) = _grain('asphalt');
    final px = Uint32List(64 * 64);
    for (var y = 0; y < 64; y++) {
      for (var x = 0; x < 64; x++) {
        final v = g[(y % n) * n + x % n];
        // (Worn: the asphalt's darkest grain shows through.)
        px[y * 64 + x] = to15(
          v <= -1 ? mixColor(colour, 0xFF4C4A5E, 0.7) : _tone(colour, v * 0.08),
        );
      }
    }
    return px;
  },
);
