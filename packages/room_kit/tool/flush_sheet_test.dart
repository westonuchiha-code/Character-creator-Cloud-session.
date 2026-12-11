// Pictures for the flush-surface fix: the TV on its stand by a window
// (the owner's corner) from several angles, the worst other models, and
// frames for a turning GIF. One run draws one state into OUT/<MODE>/
// (cells as PNGs, their wrong pixels per 10000 in numbers.tsv);
// MODE=before draws as the engine did before (no exact order inside
// sort groups). A script puts the two states side by side.
//
//   flutter test tool/flush_sheet_test.dart --dart-define=OUT=... \
//     --dart-define=MODE=after [--dart-define=FRAMES=48]
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import '../test/flush_subjects.dart';

const cell = 300;

Future<void> _png(ui.Image img, String path) async {
  final b = await img.toByteData(format: ui.ImageByteFormat.png);
  File(path).writeAsBytesSync(Uint8List.sublistView(b!));
}

/// The owner's corner: a TV on its stand against the back wall, a
/// window beside it, the side wall near.
RoomDesign tvCorner() {
  var d = const RoomDesign(
    name: 'TV corner',
    width: 8,
    depth: 8,
    walls: 'brick',
    floor: 'checker',
    openings: [
      RoomOpening(
        id: 'w1',
        kind: OpeningKind.window,
        wall: RoomWall.back,
        at: 1,
        width: 2,
      ),
    ],
  );
  for (final (t, x) in [('tvStand', 4), ('tv', 4)]) {
    d = placeObject(d, t, x, 0, 0).$1!;
  }
  return d;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const outRoot = String.fromEnvironment('OUT', defaultValue: 'build/flush');
  const mode = String.fromEnvironment('MODE', defaultValue: 'after');
  const frames = int.fromEnvironment('FRAMES');
  test('flush sheet', () async {
    Renderer.exactSort = mode != 'before';
    final out = '$outRoot/$mode';
    Directory(out).createSync(recursive: true);
    final numbers = StringBuffer();
    final r = Renderer();
    const o = RenderOptions(fog: false, wobble: false);

    Future<void> shoot(
      String name,
      Scene scene,
      Camera cam, {
      int size = cell,
      void Function(Camera)? prepare,
    }) async {
      prepare?.call(cam);
      final rec = ui.PictureRecorder();
      final canvas = ui.Canvas(rec)
        ..drawRect(
          ui.Rect.fromLTWH(0, 0, size.toDouble(), size.toDouble()),
          ui.Paint()..color = const ui.Color(0xFF8C8C96),
        );
      final f = flushFrame(r, scene, cam, size, canvas: canvas, options: o);
      final img = await rec.endRecording().toImage(size, size);
      await _png(img, '$out/$name.png');
      img.dispose();
      numbers.writeln('$name\t${f.per10k.toStringAsFixed(0)}');
    }

    // The corner.
    final d = tvCorner();
    final v = await instantiateRoom(buildRoomModel(d));
    final scene = flushScene()..root.add(v.root);
    final (tx, tz) = d.cellCentre(5, 0);
    final target = Vector3(tx - 0.4, 0.75, tz + 0.2);
    Camera corner(double yaw, double pitch, double dist) {
      final c = Camera(yaw: yaw, pitch: pitch, fov: 40, near: 0.05);
      c.position = target - c.forward * dist;
      return c;
    }

    const angles = [-1.05, -0.6, -0.2, 0.25, 0.7, 1.1];
    for (final (k, a) in angles.indexed) {
      await shoot(
        'tv_$k',
        scene,
        corner(a, -0.32, 2.4),
        prepare: (c) => v.cutaway(c.forward),
      );
    }
    for (var k = 0; k < frames; k++) {
      final a = 1.15 * math.sin(2 * math.pi * k / frames);
      await shoot(
        'gif_${k.toString().padLeft(3, '0')}',
        scene,
        corner(a, -0.3, 2.6),
        size: 360,
        prepare: (c) => v.cutaway(c.forward),
      );
    }
    v.dispose();

    // The worst others: objects, then weapons, from four sides.
    final others = <(String, Node, Future<void> Function()?)>[
      for (final id in ['mug', 'bed', 'plant', 'smallPlant', 'shelf'])
        (id, objectNode(roomObjectType(id)!), null),
      for (final id in ['clearBox', 'carbonStick', 'axeWand', 'steelPen'])
        await () async {
          final w = await instantiateWeapon(
            buildWeaponModel(WeaponDesign(id))!,
          );
          return (id, w.node, () async => w.dispose());
        }(),
    ];
    for (final (name, node, dispose) in others) {
      final s = flushScene()..root.add(node);
      final b = visibleBounds(node)!;
      for (var k = 0; k < 4; k++) {
        await shoot(
          '${name}_$k',
          s,
          flushCamera(b, 0.5 + k * math.pi / 2, -0.4),
          size: 200,
        );
      }
      await dispose?.call();
    }
    File('$out/numbers.tsv').writeAsStringSync(numbers.toString());
    Renderer.exactSort = true;
  }, timeout: const Timeout(Duration(minutes: 20)));
}
