// Light on what is turned: in the .glb a turned object, and a part that
// stands open on it, has the light the Room Creator draws it in, and an
// object's lamp lights from where it stands, whichever way it is turned.
import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

RoomDesign _room(String type, int turn, {String? value}) {
  final (d, why) = placeObject(
    const RoomDesign(name: 'Turned', width: 14, depth: 14, height: 4),
    type,
    5,
    5,
    turn,
    id: 'it',
  );
  if (d == null) fail('$type cannot be placed: $why');
  return value == null ? d : d.withObject(d.object('it')!.withValue(value));
}

/// Every corner under `obj_it`: the way it faces in the room and its
/// colour (null: white).
List<(Vector3, int?)> _corners(Node root) {
  Node? it;
  void find(Node n) {
    if (n.name == 'obj_it') it ??= n;
    n.children.forEach(find);
  }

  find(root);
  final out = <(Vector3, int?)>[];
  void walk(Node n, Matrix4 parent) {
    if (!n.visible) return;
    final at = parent.multiplied(
      Matrix4.compose(n.position, n.rotation, n.scale),
    );
    if (n.mesh case final m?) {
      final turn = at.getRotation();
      for (var i = 0; i < m.vertexCount; i++) {
        out.add((
          turn.transformed(
            Vector3(
              m.normals[i * 3],
              m.normals[i * 3 + 1],
              m.normals[i * 3 + 2],
            ),
          ),
          m.colors?[i],
        ));
      }
    }
    for (final c in n.children) {
      walk(c, at);
    }
  }

  walk(it!, Matrix4.identity());
  return out;
}

double _bright(int c) =>
    (((c >> 16) & 255) + ((c >> 8) & 255) + (c & 255)) / 765;

/// How bright `obj_it` is on each of its four sides (by the way they face
/// in the room): each side's mean colour.
Map<String, double> _byWay(Node root) {
  final sum = <String, double>{}, n = <String, int>{};
  for (final (f, c) in _corners(root)) {
    for (final (name, way) in [
      ('+x', Vector3(1, 0, 0)),
      ('-x', Vector3(-1, 0, 0)),
      ('+z', Vector3(0, 0, 1)),
      ('-z', Vector3(0, 0, -1)),
    ]) {
      if (f.dot(way) < 0.999) continue;
      sum[name] = (sum[name] ?? 0) + _bright(c ?? 0xFFFFFFFF);
      n[name] = (n[name] ?? 0) + 1;
    }
  }
  return {for (final e in sum.entries) e.key: e.value / n[e.key]!};
}

void main() {
  // (The desk's opposite sides are of the same paint: what tells them
  // apart is the light.)
  test('a turned object is lit from where the sun is', () async {
    for (var turn = 0; turn < 4; turn++) {
      final file = (await loadGltfModel(exportRoomGlb(_room('desk', turn))))
          .node;
      final w = _byWay(file);
      final sun = -roomSunDirection.normalized();
      expect(sun.x, greaterThan(0.2));
      expect(sun.z, greaterThan(0.2));
      expect(w['+x']!, greaterThan(w['-x']! * 1.1), reason: 'turn $turn: $w');
      expect(w['+z']!, greaterThan(w['-z']! * 1.1), reason: 'turn $turn: $w');
    }
  });

  test('a lid standing open is lit as it stands', () async {
    for (var turn = 0; turn < 4; turn++) {
      final d = _room('dwHatch', turn, value: 'open');
      final file = (await loadGltfModel(exportRoomGlb(d))).node;
      Node? lid;
      void find(Node n) {
        if (n.name == 'it_lid') lid ??= n;
        n.children.forEach(find);
      }

      find(file);
      // (Its underside, the big face now looking out in front: found by
      // its own normal, straight down when shut.)
      final at = objectPartMatrix(d, d.object('it')!, null, 0).getRotation();
      final m = roomObjectType('dwHatch')!.shape().moving['lid']!;
      final out = at.transformed(
        Matrix4.compose(
          Vector3.zero(),
          Quaternion.axisAngle(m.axis!, m.angle),
          Vector3.all(1),
        ).transformed3(Vector3(0, -1, 0)),
      );
      final facing = math.max(0.0, out.dot(-roomSunDirection.normalized()));
      double chan(int c, int s) => ((c >> s) & 255) / 255;
      final want = chan(roomAmbient, 16) + chan(roomSunColour, 16) * facing;
      final got = <double>[];
      void walk(Node n) {
        if (n.mesh case final m? when n.visible && m.colors != null) {
          for (var i = 0; i < m.vertexCount; i++) {
            if (m.normals[i * 3 + 1] < -0.999) got.add(chan(m.colors![i], 16));
          }
        }
        if (n.visible) n.children.forEach(walk);
      }

      walk(lid!);
      expect(got, isNotEmpty);
      // (The paint under the light: the brightest of it as it is drawn.)
      RoomPart? drawn;
      void findPart(RoomPart p) {
        if (p.name == 'it_lid') drawn = p;
        p.children.forEach(findPart);
      }

      findPart(buildRoomModel(d).root);
      var paint = 0.0;
      void down(RoomPart p) {
        final m = p.mesh;
        for (var i = 0; m != null && i < m.vertexCount; i++) {
          if (m.normals[i * 3 + 1] < -0.999) {
            paint = math.max(paint, chan(m.colors![i], 16));
          }
        }
        p.children.forEach(down);
      }

      down(drawn!);
      expect(
        got.reduce(math.max),
        closeTo(paint * math.min(1, want), 0.02),
        reason: 'turn $turn',
      );
    }
  });

  test('an object\'s light is where its lamp is, turned any way', () {
    final off = <String>[];
    for (final t in roomObjects) {
      final l = t.tags.light;
      if (l == null || t.mount != RoomMount.floor) continue;
      // (One over its middle is there whichever way it is turned.)
      if (l.x.abs() < 1e-6 && l.z.abs() < 1e-6) continue;
      for (var turn = 0; turn < 4; turn++) {
        final (d, _) = placeObject(
          const RoomDesign(name: 'Lamp', width: 60, depth: 60, height: 4),
          t.id,
          20,
          20,
          turn,
          id: 'it',
        );
        if (d == null) continue;
        final want = objectPartMatrix(
          d,
          d.object('it')!,
          null,
          0,
        ).transformed3(Vector3(l.x, l.y, l.z));
        final got = buildRoomModel(d).lights
            .singleWhere((l) => l.objectId == 'it')
            .position;
        if ((want - got).length > 1e-3) {
          off.add('${t.id} turn $turn: ${(want - got).length} m');
        }
      }
    }
    expect(off, isEmpty);
  });
}
