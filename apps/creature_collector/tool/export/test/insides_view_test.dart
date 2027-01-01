// Pictures of the insides.
//   flutter test --enable-impeller --enable-flutter-gpu \
//     test/insides_view_test.dart --dart-define=OUT=<folder>
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:export_assets/insides.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const _out = String.fromEnvironment('OUT', defaultValue: 'build/insides');
const _only = String.fromEnvironment('ROOM');
const _w = 960, _h = 720;

/// Each room and where it is looked at from: (eye, what is looked at).
final _rooms = <String, (RoomDesign Function(), List<(Vector3, Vector3)>)>{
  'bedroom': (
    homeBedroom,
    [
      (Vector3(-0.6, 2, 2.3), Vector3(-1.8, 0.5, -2.4)),
      (Vector3(-3.0, 2, 1.8), Vector3(3, 0.5, -1.6)),
      (Vector3(1.5, 2, -2), Vector3(-2, 0.3, 2.6)),
      (Vector3(0, 8.6, 0.02), Vector3(0, 0, 0)),
    ],
  ),
  'downstairs': (
    homeDownstairs,
    [
      (Vector3(-0.2, 2.3, 3.6), Vector3(0.6, 0.9, -2)),
      (Vector3(1.6, 2.2, 3.0), Vector3(-4.2, 0.7, -1)),
      (Vector3(-1.6, 2.2, 2.6), Vector3(4.4, 0.8, -2)),
      (Vector3(0, 11.5, 0.02), Vector3(0, 0, 0)),
    ],
  ),
  'lab': (
    labInside,
    [
      (Vector3(0.4, 2.4, 3.9), Vector3(0, 0.9, -2.8)),
      (Vector3(2.6, 2.3, 3.6), Vector3(-4.6, 0.8, -0.6)),
      (Vector3(-2.6, 2.3, 3.6), Vector3(4.8, 0.8, -0.4)),
      (Vector3(0, 12, 0.02), Vector3(0, 0, 0)),
    ],
  ),
  'rival': (
    rivalHouse,
    [
      (Vector3(0.2, 2.3, 3.6), Vector3(-0.6, 0.9, -2)),
      (Vector3(-1.6, 2.2, 3.0), Vector3(4.2, 0.7, -1)),
      (Vector3(1.6, 2.2, 2.6), Vector3(-4.4, 0.8, -2)),
      (Vector3(0, 11.5, 0.02), Vector3(0, 0, 0)),
    ],
  ),
  'rival_bed': (
    rivalBedroom,
    [
      (Vector3(0.6, 2, 2.3), Vector3(1.8, 0.5, -2.4)),
      (Vector3(3.0, 2, 1.8), Vector3(-3.0, 0.5, -1.6)),
      (Vector3(-1.5, 2, -2), Vector3(2.0, 0.3, 2.6)),
      (Vector3(0, 8.6, 0.02), Vector3(0, 0, 0)),
    ],
  ),
  'gamer': (
    gamerHouse,
    [
      (Vector3(-1.8, 2.0, 1.4), Vector3(2.8, 0.6, -0.5)),
      (Vector3(3.2, 2.0, 1.2), Vector3(-1.6, 0.6, -0.8)),
      (Vector3(1.2, 1.9, 1.5), Vector3(3.2, 0.7, -1.2)),
      (Vector3(0, 8, 0.02), Vector3(0, 0, 0)),
    ],
  ),
  'couple': (
    coupleHouse,
    [
      (Vector3(-1.0, 2.1, 2.6), Vector3(2.6, 0.6, -1.6)),
      (Vector3(2.2, 2.1, 2.2), Vector3(-3.0, 0.7, -1.2)),
      (Vector3(-3.2, 2.1, 2.4), Vector3(1.6, 1.0, -2.6)),
      (Vector3(0, 12.5, 0.02), Vector3(0, 0, 0)),
    ],
  ),
  'neighbour': (
    neighbourHouse,
    [
      // (In at the door, from behind; then each side.)
      (Vector3(0.4, 2.2, 3.1), Vector3(-0.1, 0.8, -1.6)),
      (Vector3(1.6, 1.9, 2.4), Vector3(-4, 0.7, -1.4)),
      (Vector3(-1.8, 1.9, 2.4), Vector3(4, 0.7, -1.4)),
    ],
  ),
  'couple_bed': (
    coupleBedroom,
    [
      (Vector3(-2.2, 1.9, 2.3), Vector3(0.8, 0.5, -1.8)),
      (Vector3(2.8, 1.9, 0.6), Vector3(-2.2, 0.5, -0.8)),
      (Vector3(-2.6, 1.9, -1.6), Vector3(1.8, 0.4, 1.6)),
      (Vector3(0, 9, 0.02), Vector3(0, 0, 0)),
    ],
  ),
  'heal': (
    healInside,
    [
      (Vector3(-2.3, 2.2, 3.8), Vector3(-2.6, 1.0, -2.0)),
      (Vector3(1.6, 2.1, 2.8), Vector3(-6.4, 0.9, -1.4)),
      (Vector3(-3.6, 2.2, 2.6), Vector3(6.6, 0.9, -0.4)),
      (Vector3(0, 14, 0.02), Vector3(0, 0, 0)),
    ],
  ),
  'plum': (
    plumHouse,
    [
      (Vector3(-2.2, 2.2, 3.2), Vector3(-1.9, 0.9, -2.0)),
      (Vector3(-1.6, 2.1, 2.2), Vector3(4.2, 0.7, -0.2)),
      (Vector3(0.6, 2.1, 1.8), Vector3(-5.0, 0.8, -0.6)),
      (Vector3(0, 13.5, 0.02), Vector3(0, 0, 0)),
    ],
  ),
  'plum_bed': (
    plumBedroom,
    [
      (Vector3(-2.2, 1.9, 2.3), Vector3(0.8, 0.5, -1.8)),
      (Vector3(2.8, 1.9, 0.6), Vector3(-2.2, 0.5, -0.8)),
    ],
  ),
  'ochre': (
    ochreHouse,
    [
      (Vector3(0.3, 2.2, 3.8), Vector3(0.2, 1.1, -2.0)),
      (Vector3(-2.0, 2.2, 2.8), Vector3(4.2, 1.2, -2.0)),
      (Vector3(1.6, 2.2, 2.6), Vector3(-4.4, 0.8, -0.8)),
      (Vector3(0, 13, 0.02), Vector3(0, 0, 0)),
    ],
  ),
  'store': (
    cornerStore,
    [
      (Vector3(-0.6, 2.1, 3.7), Vector3(1.4, 1.0, -1.6)),
      (Vector3(0.8, 2.1, 3.6), Vector3(-3.0, 0.8, -1.4)),
      (Vector3(-0.2, 2.1, -2.8), Vector3(2.0, 0.8, 3.4)),
      (Vector3(0, 11, 0.02), Vector3(0, 0, 0)),
    ],
  ),
};

void main() {
  test('insides', () async {
    Directory(_out).createSync(recursive: true);
    expect(await GpuRenderer.prepare(), isTrue);
    for (final MapEntry(key: name, value: (make, looks)) in _rooms.entries) {
      if (_only.isNotEmpty && name != _only) continue;
      final d = make();
      // (A room that names a dark look is seen dark, but not so dark that
      // the picture shows nothing.)
      final dark = d.lighting == 'tvRoom';
      final view = await instantiateRoom(
        buildRoomModel(d, look: FacetLook.clean),
      );
      final s = Scene(
        sky: 0xFF101214,
        ambient: dark ? 0xFF343640 : 0xFF6E6E70,
        sunDirection: Vector3(-0.4, -0.7, -0.6),
        sunColor: dark ? 0xFF14161C : 0xFF55534E,
        fogNear: 200,
        fogFar: 400,
      )..root.add(view.root);
      s.lights.addAll(view.lights);
      final rec = ui.PictureRecorder();
      final c = ui.Canvas(rec);
      for (final (i, (eye, at)) in looks.indexed) {
        final up = eye.y > 5;
        view.root.visit(Matrix4.identity(), (n, _) {
          if (n.name == 'ceiling') n.visible = !up;
        });
        final v = (at - eye).normalized();
        final cam = Camera(
          yaw: math.atan2(-v.x, -v.z),
          pitch: math.asin(v.y),
          fov: 62,
          near: 0.1,
        )..position = eye;
        late ui.Image img;
        for (var k = 0; k < 2; k++) {
          img = await GpuRenderer().renderImage(
            s,
            cam,
            RenderOptions.clean.copyWith(drawDistance: 300),
            width: _w,
            height: _h,
          );
        }
        // (Each one by itself too.)
        final one = await img.toByteData(format: ui.ImageByteFormat.png);
        File('$_out/${name}_${i + 1}.png')
            .writeAsBytesSync(one!.buffer.asUint8List());
        c.drawImage(
          img,
          ui.Offset(i % 2 * (_w + 8.0), i ~/ 2 * (_h + 8.0)),
          ui.Paint(),
        );
      }
      final img = await rec.endRecording().toImage(
        _w * 2 + 8,
        (looks.length / 2).ceil() * (_h + 8) - 8,
      );
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      File('$_out/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
    }
  }, timeout: const Timeout(Duration(minutes: 9)));
}
