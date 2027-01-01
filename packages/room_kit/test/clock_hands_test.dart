// A wall clock's hands turn: each a node of its own in the exported file,
// in both looks, both faces and every colourway, modelled at twelve
// o'clock and turned clockwise about the clock's middle.
import 'dart:math' as math;

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';
import 'package:vector_math/vector_math_64.dart';

void main() {
  final type = roomObjectType('hmWallClock')!;
  const turns = {'hour': 43200, 'minute': 3600, 'second': 60};

  RoomDesign room(RoomStyle style, String? way, bool plain) {
    final d = placeObject(
      repairRoom(RoomDesign(name: 'c', width: 8, depth: 8, style: style)),
      'hmWallClock',
      3,
      0,
      0,
      id: 'clock',
    ).$1!;
    return d.copyWith(
      objects: [
        d.objects.single.copyWith(
          colourway: () => way,
          state: {...d.objects.single.state, 'alt': plain},
        ),
      ],
    );
  }

  for (final style in RoomStyle.values) {
    for (final way in [null, for (final w in colourwaysOf(type)) w.id]) {
      test('${style.name}, ${way ?? 'its own colours'}', () {
        for (final plain in [false, true]) {
          final j = glbJson(
            exportRoomGlb(room(style, way, plain), look: FacetLook.clean),
          );
          final nodes = (j['nodes']! as List).cast<Map<String, Object?>>();
          final clock = nodes.singleWhere((n) => n['name'] == 'obj_clock');
          for (final MapEntry(key: hand, value: seconds) in turns.entries) {
            final n = nodes.singleWhere(
              (n) => n['name'] == 'clock_${hand}Hand',
            );
            expect(clock['children'], contains(nodes.indexOf(n)));
            final x = n['extras']! as Map;
            expect(x['hand'], hand);
            expect(x['secondsPerTurn'], seconds);
            expect(x['axis'], [0, 0, -1]);
            expect(x.containsKey('openAngle'), isFalse);
            // (On the clock's middle.)
            final at = (n['translation']! as List).cast<num>();
            expect(at[0], closeTo(0, 1e-6));
            expect(at[1], closeTo(1.8, 1e-6));
            // (Ten past ten and 38 seconds, as `rest` says.)
            const shown = {'hour': 36600, 'minute': 600, 'second': 38};
            final a = shown[hand]! / seconds * 2 * math.pi;
            expect(x['rest'], closeTo(a, 1e-3));
            final q = (n['rotation']! as List).cast<num>();
            // (Turned as glTF says: x, y, z, w; a turn about z only.)
            final z = q[2], w = q[3];
            expect(q[0].abs() + q[1].abs(), lessThan(1e-6));
            final (x1, y1) = (-2 * w * z, 1 - 2 * z * z);
            expect(x1, closeTo(math.sin(a), 1e-3), reason: hand);
            expect(y1, closeTo(math.cos(a), 1e-3), reason: hand);
            // (Its own shape points to twelve.)
            final (lo, hi) = _bounds(j, nodes, n);
            expect((lo.x + hi.x).abs(), lessThan(1e-3));
            expect(hi.y, greaterThan(0.055));
            expect(lo.y, greaterThan(-0.02));
          }
        }
      });
    }
  }

  test('the hands leave no shade on the face', () {
    // (The face is lit the same with the hands anywhere: nothing of them
    // is baked into it, so it is as light at the middle as further out.)
    final m = buildRoomModel(
      room(RoomStyle.realistic, null, false),
      look: FacetLook.clean,
    );
    RoomPart? face;
    void find(RoomPart p) {
      if (p.material.endsWith('hm_clockA')) face = p;
      p.children.forEach(find);
    }

    find(m.root);
    final mesh = face!.mesh!;
    int light(int i) => mesh.colors![i] >> 8 & 0xFF;
    var middle = 0, ring = 0;
    for (var i = 0; i < mesh.vertexCount; i++) {
      final x = mesh.positions[i * 3], y = mesh.positions[i * 3 + 1] - 1.8;
      final r = math.sqrt(x * x + y * y);
      if (r < 0.01) middle = math.max(middle, light(i));
      if ((r - 0.07).abs() < 0.01) ring = math.max(ring, light(i));
    }
    expect(ring, greaterThan(0));
    expect(middle, greaterThanOrEqualTo(ring - 3));
  });
}

/// The box round node [n]'s own meshes and those right under it.
(Vector3, Vector3) _bounds(
  Map<String, Object?> j,
  List<Map<String, Object?>> nodes,
  Map<String, Object?> n,
) {
  final lo = Vector3.all(1e9), hi = Vector3.all(-1e9);
  final meshes = j['meshes']! as List, accessors = j['accessors']! as List;
  for (final q in [
    n,
    for (final c in n['children'] as List? ?? const []) nodes[c as int],
  ]) {
    if (q['mesh'] == null) continue;
    for (final p in (meshes[q['mesh']! as int] as Map)['primitives'] as List) {
      final a =
          accessors[((p as Map)['attributes'] as Map)['POSITION'] as int]
              as Map;
      final l = (a['min'] as List).cast<num>();
      final h = (a['max'] as List).cast<num>();
      for (var i = 0; i < 3; i++) {
        lo[i] = math.min(lo[i], l[i].toDouble());
        hi[i] = math.max(hi[i], h[i].toDouble());
      }
    }
  }
  return (lo, hi);
}
