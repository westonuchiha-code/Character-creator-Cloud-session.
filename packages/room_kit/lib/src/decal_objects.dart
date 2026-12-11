/// Decals as things to place: two tags, two sticker bombs, two drips and
/// a taped crack on the walls, a splat and a spill on the floor (after
/// the owner's kitchen / garage pack; every picture is our own:
/// surface_art.dart). Each is one cut-out (a flat quad per run of
/// painted texels) standing clear of what it is on: 1 cm off its wall,
/// on a wall's own node so it cuts away with it; 4 mm over the floor,
/// under furniture like a rug. Each takes one of the room's object
/// places.
library;

import 'package:engine3d/engine3d.dart';

import 'catalogue.dart';
import 'skater_art.dart';
import 'skater_objects.dart' show cutoutMesh;
import 'surface_art.dart';

/// Metres of [texels] at 64 texels a metre.
double _m(int texels) => texels / 64;

(int, int) _size(String id) {
  final (_, w, h) = decalArtSizes.firstWhere((s) => s.$1 == id);
  return (w, h);
}

RoomObjectType _wall(String id, String label, int cells, double bottom) {
  final (w, h) = _size(id);
  return RoomObjectType(
    'dc_$id',
    label,
    'Decals',
    cells,
    1,
    bottom + _m(h),
    (k) => k.mesh(
      cutoutMesh(roomTexture('decal_$id')!, _m(w), _m(h)),
      0xFFFFFFFF,
      at: Vector3(0, bottom, 0.01),
      tex: 'decal_$id',
      map: const TexMap.mesh(),
    ),
    mount: RoomMount.wall,
  );
}

RoomObjectType _floor(String id, String label, int w, int d) {
  final (tw, th) = _size(id);
  return RoomObjectType(
    'dc_$id',
    label,
    'Decals',
    w,
    d,
    0.004,
    (k) => k.mesh(
      cutoutMesh(roomTexture('decal_$id')!, _m(tw), _m(th), flat: true),
      0xFFFFFFFF,
      at: Vector3(0, 0.004, 0),
      tex: 'decal_$id',
      map: const TexMap.mesh(),
    ),
    cover: true,
  );
}

/// The decals, in the order of the picture grid.
final decalObjects = <RoomObjectType>[
  _wall('pink_tag', 'Tag: BAM', 3, 0.85),
  _wall('cyan_tag', 'Tag: NEO', 3, 0.8),
  _wall('stickers', 'Sticker bomb', 2, 1.0),
  _wall('stickers_alt', 'Sticker bomb 2', 2, 1.1),
  _wall('teal_drip', 'Drips: teal', 2, 1.52),
  _wall('pink_drip', 'Drips: pink', 2, 1.5),
  _wall('crack', 'Crack, taped', 1, 0.7),
  _floor('splat', 'Paint splat', 2, 2),
  _floor('spill', 'Spill', 2, 1),
];
