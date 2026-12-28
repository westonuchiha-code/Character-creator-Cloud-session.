// Review sheet: marked spots (room_kit marks.dart) in a room and in an
// outdoor area: start (green), exits (amber), people (blue), chests
// (gold), each a ring with a tick the way it faces, drawn where the
// exported .glb puts its node (read back from the file).
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/marks_sheet_test.dart --dart-define=OUT=/some/dir
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_creator/src/rooms/room_stage.dart' show roomScene;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'outdoor_fix_sheet_test.dart' show labelFont;
import 'terrain_sheet_test.dart' show sheet;

/// The marks' nodes in [d]'s exported .glb: (kind, x, y, z, turn).
List<(String, double, double, double, double)> exportedMarks(RoomDesign d) {
  final j = glbJson(exportRoomGlb(d));
  return [
    for (final n in (j['nodes']! as List).cast<Map>())
      if ((n['extras'] as Map?)?['mark'] case final String kind)
        () {
          final t = ((n['translation'] as List?) ?? const [0, 0, 0])
              .map((v) => (v as num).toDouble())
              .toList();
          final f = ((n['extras'] as Map)['facing'] as List)
              .map((v) => (v as num).toDouble())
              .toList();
          return (kind, t[0], t[1], t[2], math.atan2(f[0], f[1]));
        }(),
  ];
}

/// A ring lying at ([x], [y], [z]) and a tick out of it toward [turn].
Node ring(double x, double y, double z, double turn, int colour) {
  final b = MeshBuilder();
  const e = 0.12, r = 0.42, lift = 0.06;
  void strip(double x0, double z0, double x1, double z1) {
    final dx = x1 - x0, dz = z1 - z0;
    final l = math.max(1e-6, math.sqrt(dx * dx + dz * dz));
    final ox = -dz / l * e / 2, oz = dx / l * e / 2;
    final a = b.vertex(x0 - ox, lift, z0 - oz, 0, 1, 0, 0, 0);
    final bb = b.vertex(x1 - ox, lift, z1 - oz, 0, 1, 0, 0, 0);
    final c = b.vertex(x0 + ox, lift, z0 + oz, 0, 1, 0, 0, 0);
    final d = b.vertex(x1 + ox, lift, z1 + oz, 0, 1, 0, 0, 0);
    b
      ..triangle(a, bb, c)
      ..triangle(bb, d, c);
  }

  const n = 24;
  for (var i = 0; i < n; i++) {
    final a0 = i / n * 2 * math.pi, a1 = (i + 1) / n * 2 * math.pi;
    strip(
      math.cos(a0) * r,
      math.sin(a0) * r,
      math.cos(a1) * r,
      math.sin(a1) * r,
    );
  }
  strip(
    math.sin(turn) * r,
    math.cos(turn) * r,
    math.sin(turn) * (r + 0.4),
    math.cos(turn) * (r + 0.4),
  );
  return Node(
    name: 'ring',
    mesh: b.build(),
    material: Surface(
      color: colour,
      lit: false,
      fogged: false,
      doubleSided: true,
    ),
    layer: 1,
    depthBias: 0.3,
  )..position = Vector3(x, y, z);
}

const _colours = {
  'start': 0xFF40E070,
  'exit': 0xFFFFA030,
  'npc': 0xFF3CA0FF,
  'chest': 0xFFFFD84A,
};

Future<ui.Image> _shot(RoomDesign d, Camera cam, RenderOptions o) async {
  final v = await instantiateRoom(buildRoomModel(d));
  final scene = roomScene()
    ..fogNear = 4000
    ..fogFar = 5000;
  if (d.outdoor) roomSkyOn(scene, d);
  scene.root.add(v.root);
  for (final (kind, x, y, z, turn) in exportedMarks(d)) {
    scene.root.add(ring(x, y, z, turn, _colours[kind]!));
  }
  v.light(scene);
  return GpuRenderer().renderImage(scene, cam, o, width: 640, height: 400);
}

Camera _look(Vector3 from, Vector3 at, {double fov = 55}) {
  final f = at - from;
  final flat = math.sqrt(f.x * f.x + f.z * f.z);
  return Camera(
    yaw: math.atan2(-f.x, -f.z),
    pitch: math.atan2(f.y, flat),
    fov: fov,
    near: 0.05,
  )..position = from;
}

/// The bedroom with a start at its door, an exit, a person and a chest.
RoomDesign marksRoom() => repairRoom(
  bedroomSample.copyWith(
    marks: const [
      RoomMark(MarkKind.start, 1.1, 1.0, facing: 270),
      RoomMark(MarkKind.exit, 2.1, 1.0, facing: 90, to: 'Hallway'),
      RoomMark(MarkKind.npc, 0.6, -0.4, facing: 225),
      RoomMark(MarkKind.chest, -0.9, 1.6, facing: 0),
    ],
  ),
);

/// The meadow hollow with a house (its door an exit into a room), a
/// start on the far side, people and chests over the hill.
RoomDesign marksArea() {
  final d = meadowHollowSample.copyWith(
    buildings: [BuildingType.house.make('house', 52, 40)],
  );
  final (x0, _, x1, z1) = buildingRect(d, d.buildings.single);
  final dx = (x0 + x1) / 2, dz = z1 + 1.2;
  return repairRoom(
    d.copyWith(
      marks: [
        const RoomMark(MarkKind.start, -6, 14, facing: 180),
        RoomMark(MarkKind.exit, dx, dz, facing: 180, to: 'Hall'),
        const RoomMark(MarkKind.exit, 0, 24, to: 'Road'),
        RoomMark(MarkKind.npc, dx + 2.5, dz + 1.5, facing: 270),
        const RoomMark(MarkKind.npc, -10, 4, facing: 45),
        const RoomMark(MarkKind.chest, -14, -8, facing: 135),
        const RoomMark(MarkKind.chest, 12, 10),
      ],
    ),
  );
}

void main() {
  testWidgets('marks sheet', (tester) async {
    await tester.runAsync(() async {
      await labelFont();
      await GpuRenderer.prepare();
      const clean = RenderOptions.clean;
      final room = marksRoom(), area = marksArea();
      final (hx0, _, hx1, hz1) = buildingRect(area, area.buildings.single);
      final door = Vector3((hx0 + hx1) / 2, 0, hz1 + 1.2);
      door.y = groundHeight(area, door.x, door.z);
      final pics = <(String, ui.Image)>[
        (
          'Bedroom from above: start, exit (to Hallway), person, chest',
          await _shot(room, _look(Vector3(0, 6.5, 3.2), Vector3.zero()), clean),
        ),
        (
          'Bedroom at eye height: start inside the door, its exit',
          await _shot(
            room,
            _look(Vector3(-2, 1.6, 2.2), Vector3(1.2, 0.2, -0.2)),
            clean,
          ),
        ),
        (
          'Meadow: the house door\'s exit (to Hall), a person by it',
          await _shot(
            area,
            _look(
              door + Vector3(4, 4, 9),
              door + Vector3(0.5, 0, 0),
              fov: 50,
            ),
            clean,
          ),
        ),
        (
          'Meadow from above: start, exits, people, chests on the hill',
          await _shot(
            area,
            _look(Vector3(-2, 20, 30), Vector3(-1, 0, 6), fov: 60),
            clean,
          ),
        ),
      ];
      await sheet('marks.png', pics, cols: 2);
    });
  });
}
