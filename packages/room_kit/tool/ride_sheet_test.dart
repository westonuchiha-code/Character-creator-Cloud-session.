// Pictures and numbers for the fun park's rides (ride_objects.dart):
// each ride checked against a depth-buffered drawing (wrong pixels per
// 10000, coplanar area) at rest and in two running frames, and drawn at
// three quarters and from the side (at rest, then running); the
// RiverFlair fun park sample from the Creator's camera and from inside.
//
//   flutter test tool/ride_sheet_test.dart --dart-define=OUT=some/dir \
//     [--dart-define=PART=rides|room|all] [--dart-define=IDS=rdSemi,rdCar]
//     [--dart-define=NAME=rides]
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import '../test/flush_subjects.dart';

Future<void> _png(ui.Image img, String path) async {
  final b = await img.toByteData(format: ui.ImageByteFormat.png);
  File(path).writeAsBytesSync(Uint8List.sublistView(b!));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: 'build/rides');
  const part = String.fromEnvironment('PART', defaultValue: 'all');
  const ids = String.fromEnvironment('IDS');
  const name = String.fromEnvironment('NAME', defaultValue: 'rides');
  const check = bool.fromEnvironment('CHECK', defaultValue: true);
  bool want(String p) => part == 'all' || part == p;
  final r = Renderer();

  void shoot(
    ui.Canvas canvas,
    Scene scene,
    Camera cam,
    double x,
    double y,
    int w,
    int h, {
    String? label,
  }) {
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

  Future<void> save(ui.PictureRecorder rec, int w, int h, String file) async {
    final img = await rec.endRecording().toImage(w, h);
    Directory(out).createSync(recursive: true);
    await _png(img, '$out/$file');
    img.dispose();
  }

  List<RoomObjectType> rides() => [
    for (final t in roomObjects)
      if (t.id.startsWith('rd') &&
          (ids.isEmpty || ids.split(',').contains(t.id)))
        t,
  ];

  test('rides: checked and drawn', () async {
    if (!want('rides')) return;
    final report = StringBuffer();
    final types = rides();
    const cell = 300;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    for (final (i, t) in types.indexed) {
      final states = <Map<String, Object?>>[
        {'on': false},
        if (t.tags.states.contains('running')) ...[
          {'on': true, 'running': true, 'time': 1.3},
          {'on': true, 'running': true, 'time': 3.7},
        ],
      ];
      if (check) {
        for (final s in states) {
          final n = objectNode(t, state: s);
          final sw = Stopwatch()..start();
          final res = checkSubject(
            FlushSubject('obj:${t.id} $s', flushScene()..root.add(n), n),
          );
          report.writeln('$res  (${sw.elapsedMilliseconds} ms)');
          // ignore: avoid_print
          print('$res  (${sw.elapsedMilliseconds} ms)');
        }
      }
      for (final (k, s) in [states.first, states.last].indexed) {
        final n = objectNode(t, state: s);
        final scene = flushScene()..root.add(n);
        final b = visibleBounds(n)!;
        shoot(
          canvas,
          scene,
          flushCamera(b, 0.7, -0.45),
          k * 2.0 * cell,
          i * cell.toDouble(),
          cell,
          cell,
        );
        shoot(
          canvas,
          scene,
          flushCamera(b, math.pi / 2, -0.12),
          (k * 2 + 1) * cell.toDouble(),
          i * cell.toDouble(),
          cell,
          cell,
        );
      }
    }
    await save(rec, 4 * cell, types.length * cell, '$name.png');
    File('$out/$name.txt').writeAsStringSync(report.toString());
  }, timeout: const Timeout(Duration(minutes: 60)));

  test('the fun park: drawn', () async {
    if (!want('room')) return;
    final d = roomSamples.firstWhere((s) => s.name == 'RiverFlair fun park');
    final v = await instantiateRoom(buildRoomModel(d));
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
    const w = 1600, h = 1000;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    Camera cam(double yaw, double pitch, double dist, Vector3 look) {
      final c = Camera(yaw: yaw, pitch: pitch, fov: 45, near: 0.05);
      c.position = look - c.forward * dist;
      return c;
    }

    final over = cam(0.6, -0.55, 30, Vector3(0, 1.5, 0));
    v.cutaway(over.forward);
    shoot(canvas, scene, over, 0, 0, w, h);
    final inside = cam(2.5, -0.22, 13, Vector3(-3, 1.8, -2));
    v.cutawayAt(inside.position);
    shoot(canvas, scene, inside, 0, h.toDouble(), w ~/ 2, h ~/ 2);
    final low = cam(0, -1.15, 34, Vector3(0, 0, -1));
    v.cutaway(low.forward);
    shoot(canvas, scene, low, w / 2, h.toDouble(), w ~/ 2, h ~/ 2);
    await save(rec, w, h + h ~/ 2, 'funpark.png');
    v.dispose();
  }, timeout: const Timeout(Duration(minutes: 20)));
}
