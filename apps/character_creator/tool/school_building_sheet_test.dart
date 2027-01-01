// The Japanese school building (BuildingType.school) in its grounds: from
// the gate at eye height, from the front, near the doors with a character
// for size, the doors open and shut, its back, at night and in the clean
// look.
//
//   OUT=some/dir flutter test --enable-impeller --enable-flutter-gpu \
//     tool/school_building_sheet_test.dart
//
// ONLY=gate,front: those pictures alone.
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_creator/src/render.dart' show relaxArms;
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

// (From the environment, not --dart-define: every new define leaves another
// compiled copy of the whole app behind.)
final _out = Platform.environment['OUT'] ?? 'build/school';
final _only = Platform.environment['ONLY'] ?? '';
const _w = 1280, _h = 800;

const _wide = 60.0, _deep = 56.0;
int _c(double m) => (m * 2).round();
(double, double) _at(double x, double z) => (x - _wide / 2, z - _deep / 2);

/// The school at the back of its lawn, a path from the gate in the fence.
RoomDesign schoolGrounds({
  ShutterState doors = ShutterState.open,
  DayTime time = DayTime.day,
  bool small = false,
}) {
  var b = BuildingType.school
      .make('school', _c(13), _c(8))
      .copyWith(shutter: doors);
  // (28 x 9 m, its doors 1 m left of its middle, in line with the path.)
  if (small) {
    b = b.copyWith(x: _c(17), z: _c(12), width: 56, depth: 18, doorsAlong: -2);
  }
  var d = repairRoom(
    RoomDesign(
      name: 'School grounds',
      width: _c(_wide),
      depth: _c(_deep),
      floor: 'phGrass',
      outdoor: true,
      backdrop: AreaBackdrop.skyline,
      sky: 0xFF8CC8F0,
      buildings: [b],
      areas: [
        GroundArea(
          id: 'path',
          x: _c(27),
          z: _c(21),
          width: _c(6),
          depth: _c(24),
          ground: 'phConcrete',
        ),
      ],
      fenceRuns: [
        for (final (id, a, e) in [('f1', 2.0, 28.5), ('f2', 31.5, 58.0)])
          RoomFence(
            id: id,
            kind: FenceKind.metal,
            gate: false,
            points: [(_c(a), _c(44)), (_c(e), _c(44))],
          ),
      ],
    ),
  );
  for (final (type, x, z) in const [
    ('ntTreeRound', 8.0, 30.0),
    ('ntTreeRound', 18.0, 33.0),
    ('ntTreeRound', 38.0, 33.0),
    ('ntTreeRound', 50.0, 30.0),
    ('ntBushWide', 17.0, 22.0),
    ('ntBushWide', 21.0, 22.0),
    ('ntBushWide', 37.0, 22.0),
    ('ntBushWide', 41.0, 22.0),
  ]) {
    final (next, why) = placeObject(d, type, _c(x), _c(z), 0);
    if (next == null) fail('$type at $x, $z: $why');
    d = next;
  }
  return repairRoom(withTimeOfDay(d, time));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(GpuRenderer.prepare);
  final only = _only.split(',').where((s) => s.isNotEmpty).toSet();
  Directory(_out).createSync(recursive: true);

  // name: eye, target (metres in the area), doors, time, clean look.
  const open = ShutterState.open, shut = ShutterState.closed;
  final shots =
      <(String, List<double>, List<double>, ShutterState, DayTime, bool)>[
        ('gate', [30, 1.6, 46], [30, 5.2, 20], open, DayTime.day, false),
        ('front', [30, 7, 53], [30, 5.6, 14], open, DayTime.day, false),
        (
          'doors',
          [33.5, 1.7, 27.5],
          [29.6, 1.75, 18],
          open,
          DayTime.day,
          false,
        ),
        ('shut', [30, 1.6, 27], [30, 1.9, 18], shut, DayTime.day, false),
        ('corner', [54, 2.2, 38], [30, 6, 14], shut, DayTime.day, false),
        ('up', [30, 1.6, 30], [30, 11, 18], shut, DayTime.day, false),
        ('back', [8, 9, -12], [32, 4, 14], shut, DayTime.day, false),
        ('small', [30, 1.6, 37], [30, 4.4, 20], open, DayTime.day, false),
        ('small_front', [33, 6, 45], [31, 4.6, 14], open, DayTime.day, false),
        ('night', [33, 1.7, 42], [30, 5.2, 18], open, DayTime.night, false),
        // (Full resolution, no fog: the look the games use.)
        ('clean', [31, 1.5, 36], [30, 5.0, 18], open, DayTime.day, true),
        (
          'clean_doors',
          [32, 1.5, 26],
          [29.8, 1.8, 18],
          open,
          DayTime.day,
          true,
        ),
        ('clean_side', [57, 1.5, 34], [36, 5, 14], shut, DayTime.day, true),
        ('realistic', [33, 1.7, 42], [30, 5.2, 18], open, DayTime.day, true),
      ];
  for (final (name, eye, to, doors, time, clean) in shots) {
    if (only.isNotEmpty && !only.contains(name)) continue;
    testWidgets(name, (t) async {
      await t.runAsync(() async {
        final d = schoolGrounds(
          doors: doors,
          time: time,
          small: name.startsWith('small'),
        );
        final v = await instantiateRoom(
          buildRoomModel(
            name == 'realistic' ? d.copyWith(style: RoomStyle.realistic) : d,
          ),
        );
        final (ambient, sun) = outdoorLight(d);
        final s = Scene(
          sky: d.sky,
          ambient: ambient,
          sunDirection: roomSunDirection,
          sunColor: sun,
          fogNear: 90,
          fogFar: 160,
        );
        if (d.hasSky) roomSkyOn(s, d);
        s.root.add(v.root);
        s.lights.addAll(v.lights);
        // (On the porch's edge, and in the doorway.)
        for (final (design, x, y, z, yaw) in [
          (junoDesign, 28.6, 0.3, 20.0, 0.5),
          (keiDesign, 30.0, 0.3, 18.2, math.pi),
        ]) {
          final c = await buildFacet(
            design.toSpec(),
            look: name == 'realistic' ? FacetLook.clean : FacetLook.ps1,
          );
          relaxArms(c);
          final (px, pz) = _at(x, z);
          s.root.add(
            Node(position: Vector3(px, y, pz))
              ..rotation = Quaternion.axisAngle(Vector3(0, 1, 0), yaw)
              ..add(c.root),
          );
        }
        final (ex, ez) = _at(eye[0], eye[2]);
        final (tx, tz) = _at(to[0], to[2]);
        final a = Vector3(ex, eye[1], ez), way = Vector3(tx, to[1], tz) - a;
        final options = clean
            ? RenderOptions.clean.copyWith(drawDistance: 170, fog: false)
            : RenderOptions(drawDistance: 170);
        v.skyAt(a, options.drawDistance);
        final img = await GpuRenderer().renderImage(
          s,
          Camera(
            yaw: math.atan2(-way.x, -way.z),
            pitch: math.asin(way.y / way.length),
            fov: 62,
            near: 0.05,
          )..position = a,
          options,
          width: _w,
          height: _h,
        );
        final png = await img.toByteData(format: ui.ImageByteFormat.png);
        File('$_out/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
      });
    }, timeout: const Timeout(Duration(minutes: 5)));
  }
}
