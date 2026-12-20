// Pictures and numbers for the arcade cabinets and the pond set
// (arcade_objects.dart, pond_objects.dart): each object checked against a
// depth-buffered drawing (wrong pixels per 10000, coplanar area) off and
// on, running ones in two running frames, parts a game turns (a wheel, a
// bike's lean, handlebars, a sim's tub) turned to either end of their
// range; drawn at three quarters and from the side, off then on; then the
// RiverFlair boat pond sample from above and from inside.
//
//   flutter test tool/pond_arcade_sheet_test.dart --dart-define=OUT=some/dir
//     [--dart-define=IDS=acUprightBlank,pdFountain] [--dart-define=CHECK=false]
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import '../test/flush_subjects.dart';

Node? _find(Node n, String name) {
  if (n.name == name) return n;
  for (final c in n.children) {
    final f = _find(c, name);
    if (f != null) return f;
  }
  return null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: 'build/pond_arcade');
  const ids = String.fromEnvironment('IDS');
  const check = bool.fromEnvironment('CHECK', defaultValue: true);
  final r = Renderer();

  void shoot(
    ui.Canvas canvas,
    Scene scene,
    Camera cam,
    double x,
    double y,
    int w,
    int h,
  ) {
    canvas.save();
    canvas.translate(x, y);
    canvas.clipRect(ui.Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()));
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
      ui.Paint()..color = const ui.Color(0xFF8C8C96),
    );
    r.paint(
      canvas,
      ui.Size(w.toDouble(), h.toDouble()),
      scene,
      cam,
      const RenderOptions(fog: false, wobble: false),
    );
    canvas.restore();
  }

  test('arcade and pond: checked and drawn', () async {
    final types = [
      for (final t in [...arcadeObjects, ...pondObjects])
        if (ids.isEmpty || ids.split(',').contains(t.id)) t,
    ];
    final report = StringBuffer();
    const cell = 300;
    final room = ids.isEmpty;
    const rw = 4 * cell, rh = 3 * cell;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    for (final (i, t) in types.indexed) {
      final runs = t.tags.states.contains('running');
      final on = <String, Object?>{
        'on': true,
        if (runs) ...{'running': true, 'time': 1.3},
      };
      final states = <Map<String, Object?>>[
        {'on': false},
        on,
        if (runs) {'on': true, 'running': true, 'time': 3.7},
      ];
      if (check) {
        void run(String name, Node n) {
          final res = checkSubject(
            FlushSubject(name, flushScene()..root.add(n), n),
          );
          report.writeln('$res');
          // ignore: avoid_print
          print('$res');
        }

        for (final s in states) {
          run('obj:${t.id} $s', objectNode(t, state: s));
        }
        // Parts a game turns, at either end of their range.
        final k = t.shape();
        for (final e in k.moving.entries) {
          final m = e.value;
          if (m.angle == 0 || m.rpm != 0 || m.bob != 0 || m.rock != 0) continue;
          for (final a in [m.angle, -m.angle]) {
            final n = objectNode(t, state: {'on': true});
            _find(n, 'x_${e.key}')!.rotation = Quaternion.axisAngle(m.axis!, a);
            run('obj:${t.id} ${e.key} $a', n);
          }
        }
      }
      for (final (j, s) in [states.first, states[1]].indexed) {
        final n = objectNode(t, state: s);
        final scene = flushScene()..root.add(n);
        final b = visibleBounds(n)!;
        // (Sit-in cabinets from behind and to the right: the seat side.)
        final yaw = t.id.startsWith('ac') && !t.id.startsWith('acUpright')
            ? 2.4
            : 0.7;
        shoot(
          canvas,
          scene,
          flushCamera(b, yaw, -0.40),
          j * 2.0 * cell,
          i * cell.toDouble(),
          cell,
          cell,
        );
        shoot(
          canvas,
          scene,
          flushCamera(b, math.pi / 2, -0.12),
          (j * 2 + 1) * cell.toDouble(),
          i * cell.toDouble(),
          cell,
          cell,
        );
      }
    }
    final top = types.length * cell.toDouble();
    if (room) {
      final v = await instantiateRoom(buildRoomModel(boatPondSample));
      final scene = Scene(
        sky: 0xFF8C8C96,
        ambient: 0xFF8A8494,
        sunDirection: Vector3(-0.3, -1, -0.5),
        sunColor: 0xFFE8E2D6,
        fogNear: 80,
        fogFar: 120,
      )..root.add(v.root);
      v.light(scene);
      v.animateRides(2.0);
      Camera cam(double yaw, double pitch, double dist, Vector3 look) {
        final c = Camera(yaw: yaw, pitch: pitch, fov: 45, near: 0.05);
        c.position = look - c.forward * dist;
        return c;
      }

      final over = cam(0.6, -0.6, 19, Vector3(0, 0.8, 0.5));
      v.cutaway(over.forward);
      shoot(canvas, scene, over, 0, top, rw, rh * 2 ~/ 3);
      final inside = cam(2.6, -0.25, 7, Vector3(-1.2, 1.2, -0.4));
      v.cutawayAt(inside.position);
      shoot(canvas, scene, inside, 0, top + rh * 2 / 3, rw ~/ 2, rh ~/ 3);
      final low = cam(0.0, -0.32, 9, Vector3(0, 1.0, 0));
      v.cutawayAt(low.position);
      shoot(canvas, scene, low, rw / 2, top + rh * 2 / 3, rw ~/ 2, rh ~/ 3);
      v.dispose();
    }
    final h = types.length * cell + (room ? rh : 0);
    final img = await rec.endRecording().toImage(4 * cell, h);
    Directory(out).createSync(recursive: true);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$out/pond_arcade.png').writeAsBytesSync(Uint8List.sublistView(png!));
    File('$out/pond_arcade.txt').writeAsStringSync(report.toString());
    img.dispose();
  }, timeout: const Timeout(Duration(minutes: 60)));
}
