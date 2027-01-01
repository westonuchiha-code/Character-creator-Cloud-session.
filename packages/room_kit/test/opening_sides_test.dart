// Beside a window or a door the wall is closed only as high as the hole
// is: over and under it a side would be buried in the wall, its front
// edge a thin dark line up the lit wall. And all of the hole's height is
// closed. In the room and in its file, for every kind of wall and hole.
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'road_town_test.dart' show glbBin, glbFloats, glbUshorts;

/// The stretches of height, end to end, of the faces across the wall at
/// [u] along it (wall space).
List<(double, double)> _sides(List<double> pos, List<int> ix, double u) {
  final all = <(double, double)>{};
  for (var t = 0; t < ix.length; t += 3) {
    final p = [
      for (var k = 0; k < 3; k++)
        Vector3(
          pos[ix[t + k] * 3],
          pos[ix[t + k] * 3 + 1],
          pos[ix[t + k] * 3 + 2],
        ),
    ];
    if (p.any((v) => (v.x - u).abs() > 1e-3)) continue;
    final ys = [for (final v in p) v.y]..sort();
    if (ys.last - ys.first > 1e-3) all.add((ys.first, ys.last));
  }
  final out = <(double, double)>[];
  for (final (a, b) in all.toList()..sort((x, y) => x.$1.compareTo(y.$1))) {
    if (out.isNotEmpty && a <= out.last.$2 + 1e-3) {
      out.last = (out.last.$1, b > out.last.$2 ? b : out.last.$2);
    } else {
      out.add((a, b));
    }
  }
  return out;
}

void main() {
  const plain = RoomDesign(name: 'sides', width: 16, depth: 12);
  final rooms = {
    'plain': plain,
    'realistic': plain.copyWith(style: RoomStyle.realistic),
    'yard': plain.copyWith(openSky: true),
  };
  for (final MapEntry(key: name, value: room) in rooms.entries) {
    test('$name: closed beside a hole as high as the hole, no more', () {
      for (final (kind, style, cells) in [
        (OpeningKind.window, null, 3),
        (OpeningKind.door, null, 2),
        for (final s in openingStyles) (s.kind, s.id, s.cells),
      ]) {
        for (final wall in [RoomWall.back, RoomWall.left]) {
          final o = RoomOpening(
            id: 'o',
            kind: kind,
            wall: wall,
            at: 4,
            width: cells,
            style: style,
          );
          final d = room.copyWith(openings: [o]);
          final tall = openingStyle(style)?.tall;
          final inset = style == null
              ? 0.0
              : tall != null
              ? tallInset
              : openingInset;
          final wide = cells * RoomDesign.cell - 2 * inset;
          final (y0, y1) = style == null
              ? (o.bottom, o.top)
              : openingSpan(o, wide, d.wallHeight);
          // (A round one's cut closes itself; an arch's from its spring:
          // a tall one's head is as high as half its width, a pointed
          // one's as two arcs of its width, neither over 0.6 of it.)
          double head(double h) => h < (y1 - y0) * 0.6 ? h : (y1 - y0) * 0.6;
          final want = style == 'round' || tall == TallShape.round
              ? const <(double, double)>[]
              : [
                  (
                    y0,
                    switch (tall) {
                      TallShape.arch => y1 - head(wide / 2),
                      TallShape.pointed => y1 - head(wide * 0.866),
                      _ =>
                        style == 'arch' || style == 'archway'
                            ? y1 - wide / 2
                            : y1,
                    },
                  ),
                ];
          final part = 'wall_${wall.name}_edge';
          final m = buildRoomModel(d).root.all
              .firstWhere((p) => p.name == part)
              .mesh!;
          final glb = exportRoomGlb(d);
          final j = glbJson(glb);
          final bin = glbBin(glb);
          final node = (j['nodes']! as List).cast<Map>().firstWhere(
            (n) => n['name'] == part,
          );
          final prim =
              ((((j['meshes']! as List)[node['mesh'] as int]
                              as Map)['primitives']
                          as List)
                      .single
                  as Map);
          final at = (prim['attributes'] as Map)['POSITION'] as int;
          final along = wall == RoomWall.back
              ? 4 * RoomDesign.cell
              : (room.depth - 4 - cells) * RoomDesign.cell;
          for (final (where, pos, ix) in [
            ('room', m.positions as List<double>, m.indices as List<int>),
            (
              'file',
              glbFloats(j, bin, at),
              glbUshorts(j, bin, prim['indices'] as int),
            ),
          ]) {
            for (final u in [along + inset, along + inset + wide]) {
              final got = _sides(pos, ix, u);
              final why = '$style $kind ${wall.name} $where at $u: $got';
              expect(got, hasLength(want.length), reason: why);
              for (var i = 0; i < want.length; i++) {
                expect(got[i].$1, closeTo(want[i].$1, 2e-3), reason: why);
                expect(got[i].$2, closeTo(want[i].$2, 2e-3), reason: why);
              }
            }
          }
        }
      }
    });
  }
}
