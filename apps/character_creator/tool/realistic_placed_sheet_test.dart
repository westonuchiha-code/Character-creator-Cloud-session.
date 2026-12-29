// Item Creator items and Car Creator cars as a room holds them, in both
// of its looks (normal left, realistic right): every item family's first
// ready-made ones, and every car body, parked and wrecked.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/realistic_placed_sheet_test.dart --dart-define=OUT=/some/dir \
//     --dart-define=WHAT=items (or cars)
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:car_kit/car_kit.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_kit/item_kit.dart' show ItemKit, itemFamilies;
import 'package:room_kit/room_kit.dart';

const _out = String.fromEnvironment('OUT', defaultValue: 'build/room_style');
const _what = String.fromEnvironment('WHAT', defaultValue: 'items');
const _each = int.fromEnvironment('EACH', defaultValue: 4);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('$_what in both looks', () async {
    expect(await GpuRenderer.prepare(), isTrue);
    final r = GpuRenderer();
    Directory(_out).createSync(recursive: true);
    final cars = _what == 'cars';
    final things = <Future<Node> Function(bool realistic)>[];
    if (cars) {
      for (final (i, body) in carBodies.indexed) {
        for (final stage in [null, DamageStage.wrecked]) {
          final preset = CarKit.presets[i % CarKit.presets.length];
          final json = sceneryCar(
            CarKit.repair(preset.withPart('body', body.id)),
            stage: stage,
          );
          things.add((real) async {
            final car = await instantiateCar(
              roomCarModel(json)!,
              realistic: real,
            );
            return Node(name: 'turn', children: [car.root]);
          });
        }
      }
    } else {
      for (final f in itemFamilies) {
        for (final p in ItemKit.presetsOf(f.id).take(_each)) {
          final json = p.toJson();
          final type = itemTypeFor(json)!;
          final o = PlacedObject(id: 'a', type: type, x: 0, z: 0, item: json);
          things.add(
            (real) async => (await itemObjectNode(o, realistic: real))!.$1,
          );
        }
      }
    }
    final across = cars ? 3 : 8, s = cars ? 290 : 110;
    final down = (things.length / across).ceil();
    final rec = ui.PictureRecorder();
    final c = ui.Canvas(rec)
      ..drawColor(const ui.Color(0xFF1E1E22), ui.BlendMode.src);
    for (final (i, make) in things.indexed) {
      for (final real in [false, true]) {
        final node = await make(real);
        final b = visibleBounds(node)!;
        final span =
            math.max(math.max(b[3] - b[0], b[5] - b[2]), b[4] - b[1]) *
            (cars ? 0.95 : 1.15);
        final cam = Camera(yaw: 0.6, pitch: -0.3, fov: 30, near: 0.01);
        cam.position =
            Vector3((b[0] + b[3]) / 2, (b[1] + b[4]) / 2, (b[2] + b[5]) / 2) -
            cam.forward * (span / 2 / math.tan(15 * math.pi / 180));
        final scene = Scene(
          sky: 0xFF55565C,
          ambient: 0xFF6A6C74,
          sunDirection: Vector3(-0.3, -1, -0.5),
          sunColor: 0xFFE8E2D6,
          fogNear: 60,
          fogFar: 90,
        )..root.add(node);
        final p = await r.renderImage(
          scene,
          cam,
          RenderOptions.clean,
          width: s,
          height: s,
        );
        c.drawImage(
          p,
          ui.Offset(
            i % across * (s * 2 + 6.0) + (real ? s : 0),
            i ~/ across * (s + 6.0),
          ),
          ui.Paint(),
        );
        r.clearCache();
      }
    }
    final img = await rec.endRecording().toImage(
      across * (s * 2 + 6),
      down * (s + 6),
    );
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/placed_$_what.png').writeAsBytesSync(png!.buffer.asUint8List());
  }, timeout: const Timeout(Duration(minutes: 5)));
}
