// A path's picture where it turns: never stretched or bent. A loose path
// (dirt) is laid as the land and its own frayed border are, so nothing
// marks where one stops; a paved one keeps its stones square to each
// straight piece. In the room and in its file.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'road_town_test.dart' show glbBin, glbFloats, glbUshorts;

RoomDesign _bent(String ground) => RoomDesign(
  name: 'bent',
  width: 40,
  depth: 40,
  floor: 'phGrass',
  outdoor: true,
  style: RoomStyle.realistic,
  paths: [
    RoomPath(
      id: 'p',
      ground: ground,
      width: 6,
      points: const [(6, 34), (10, 22), (22, 16), (24, 4)],
    ),
  ],
);

/// Each part of [d] whose name [take] takes, in the room and in the file:
/// (what, corners, picture places, triangles).
Iterable<(String, List<double>, List<double>, List<int>)> _parts(
  RoomDesign d,
  bool Function(String name) take,
) sync* {
  for (final p in buildRoomModel(d).root.all) {
    if (!take(p.name) || p.mesh == null) continue;
    yield ('room ${p.name}', p.mesh!.positions, p.mesh!.uvs, p.mesh!.indices);
  }
  final glb = exportRoomGlb(d);
  final j = glbJson(glb);
  final bin = glbBin(glb);
  for (final n in (j['nodes']! as List).cast<Map>()) {
    if (!take('${n['name']}') || n['mesh'] == null) continue;
    final mesh = (j['meshes']! as List)[n['mesh'] as int] as Map;
    for (final p in (mesh['primitives'] as List).cast<Map>()) {
      final a = p['attributes'] as Map;
      yield (
        'file ${n['name']}',
        glbFloats(j, bin, a['POSITION'] as int),
        glbFloats(j, bin, a['TEXCOORD_0'] as int),
        glbUshorts(j, bin, p['indices'] as int),
      );
    }
  }
}

void main() {
  test('a dirt path and its border are laid by where they are', () {
    final metres = groundFinish('phDirt').metres;
    final seen = <String>{};
    for (final (what, pos, uv, _) in _parts(
      _bent('phDirt'),
      (n) => n == 'path_p' || n == 'edge_path_p',
    )) {
      seen.add(what);
      for (var i = 0; i < pos.length ~/ 3; i++) {
        expect(uv[i * 2], closeTo(pos[i * 3] / metres, 1e-3), reason: what);
        expect(
          uv[i * 2 + 1],
          closeTo(pos[i * 3 + 2] / metres, 1e-3),
          reason: what,
        );
      }
    }
    expect(seen, hasLength(4));
  });

  test('a cobbled path\'s stones are square and as big all along', () {
    final metres = groundFinish('wlCobbles').metres;
    var seen = 0;
    for (final (what, pos, uv, ix) in _parts(
      _bent('wlCobbles'),
      (n) => n == 'path_p',
    )) {
      for (var t = 0; t < ix.length; t += 3) {
        for (var k = 0; k < 3; k++) {
          final a = ix[t + k], b = ix[t + (k + 1) % 3];
          final on = math.sqrt(
            math.pow(pos[a * 3] - pos[b * 3], 2) +
                math.pow(pos[a * 3 + 2] - pos[b * 3 + 2], 2),
          );
          final inPicture =
              metres *
              math.sqrt(
                math.pow(uv[a * 2] - uv[b * 2], 2) +
                    math.pow(uv[a * 2 + 1] - uv[b * 2 + 1], 2),
              );
          expect(inPicture, closeTo(on, 0.01), reason: what);
        }
        seen++;
      }
    }
    expect(seen, greaterThan(8));
  });
}
