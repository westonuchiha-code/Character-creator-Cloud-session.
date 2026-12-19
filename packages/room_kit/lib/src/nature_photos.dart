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
import 'dart:typed_data';

import 'package:character_kit/facet.dart' show mixColor;

import 'finishes.dart';
import 'pack_art.dart' show to15;
import 'skater_art.dart' show RoomTexture;

part 'nature_photos.g.dart';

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
/// way.
RoomFinish _ground(
  String id,
  String label,
  String name,
  int colour, {
  double swing = 0.26,
}) => RoomFinish(
  id,
  label,
  const {FinishUse.floor},
  colour,
  (_) {},
  metres: 2,
  size: 64,
  source: () {
    final (g, n) = _grain(name);
    final px = Uint32List(64 * 64);
    for (var y = 0; y < 64; y++) {
      for (var x = 0; x < 64; x++) {
        final v = g[(y % n) * n + x % n];
        // (Shade bites deeper than light lifts.)
        px[y * 64 + x] = to15(
          _tone(colour, v < 0 ? v * swing * 1.4 : v * swing),
        );
      }
    }
    return px;
  },
);

/// The photo ground finishes (ground.dart offers them with the others;
/// ground_variety.dart lays them out without a visible repeat).
final natureGroundFinishes = <RoomFinish>[
  _ground('phGrass', 'Park grass', 'grass', 0xFF6A9C44),
  _ground('phEarth', 'Bare earth', 'earth', 0xFF8A6446),
  _ground('phLitter', 'Leaf litter', 'litter', 0xFF9A6A3E),
  _ground('phStones', 'Stony gravel', 'gravel', 0xFF9A948A, swing: 0.32),
  _ground('phSlabs', 'Pavement slabs', 'slab', 0xFFB4AEA2, swing: 0.3),
];
