/// A mural's picture by its id (road_mural.dart, [MuralSpot.texture]).
library;

import 'dart:typed_data';

import 'mural_art.dart';
import 'skater_art.dart';

final _textures = <String, RoomTexture>{};
final _id = RegExp(
  r'^mural_([a-z0-9]+)_([a-z]+)_(wall|[0-9a-f]{6})_(\d+)x(\d+)$',
);

/// The mural picture with [id] (null: not one):
/// see-through where the wall shows, its hidden colour a neighbour's.
RoomTexture? muralTexture(String id) {
  if (_textures[id] case final t?) return t;
  final m = _id.firstMatch(id);
  if (m == null) return null;
  final art = MuralArt.byName(m[1]), colours = MuralColours.byName(m[2]);
  final w = int.parse(m[4]!), h = int.parse(m[5]!);
  if (art == null || colours == null || w * h > 1 << 20) return null;
  return _textures[id] = RoomTexture.made(id, w, h, () {
    final px = muralPicture(
      art,
      colours,
      w,
      h,
      back: m[3] == 'wall' ? null : int.parse(m[3]!, radix: 16),
    );
    return _edged(px, w, h);
  });
}

/// [px] with each clear texel beside paint given that paint's colour, still
/// clear: a smooth edge fades to the paint, not to black.
Uint32List _edged(Uint32List px, int w, int h) {
  final out = Uint32List.fromList(px);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      if (px[y * w + x] != 0) continue;
      for (final (dx, dy) in const [
        (1, 0),
        (-1, 0),
        (0, 1),
        (0, -1),
        (1, 1),
        (-1, 1),
        (1, -1),
        (-1, -1),
      ]) {
        final nx = x + dx, ny = y + dy;
        if (nx < 0 || ny < 0 || nx >= w || ny >= h) continue;
        final c = px[ny * w + nx];
        if (c == 0) continue;
        out[y * w + x] = c & 0xFFFFFF;
        break;
      }
    }
  }
  return out;
}
