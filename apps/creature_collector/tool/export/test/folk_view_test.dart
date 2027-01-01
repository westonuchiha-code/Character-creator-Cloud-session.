// Pictures of the second town's people in their rooms, each from in front,
// and all of them in a row.
//   flutter test --enable-impeller --enable-flutter-gpu \
//     test/folk_view_test.dart --dart-define=OUT=<folder>
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:export_assets/insides.dart';
import 'package:export_assets/people.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const _out = String.fromEnvironment('OUT', defaultValue: 'build/folk');

/// Where each room is looked at from, to see its people in it.
final _views = {
  'heal_inside': (Vector3(-0.6, 2.3, 3.6), Vector3(-3.6, 0.9, -1.2)),
  'store_inside': (Vector3(-1.6, 2.1, 3.2), Vector3(1.4, 0.9, 0.2)),
  'ochre_house': (Vector3(0.9, 2.1, 3.6), Vector3(-1.2, 0.9, -0.4)),
  'plum_house': (Vector3(-3.0, 2.2, 3.1), Vector3(0.6, 0.7, -1.0)),
};

/// How far from straight ahead (degrees) somebody is seen from, where a
/// wall or a shelf is in front.
const _aside = {
  'shop_clerk': -25.0,
  'shop_customer': 100.0,
  'plum_sewer': 125.0,
  'ochre_sitter': 20.0,
};

Scene _scene() => Scene(
  sky: 0xFF101214,
  ambient: 0xFF6E6E70,
  sunDirection: Vector3(-0.4, -0.7, -0.6),
  sunColor: 0xFF55534E,
  fogNear: 200,
  fogFar: 400,
);

Future<void> _shot(Scene s, Vector3 eye, Vector3 at, String name) async {
  final v = (at - eye).normalized();
  final cam = Camera(
    yaw: math.atan2(-v.x, -v.z),
    pitch: math.asin(v.y),
    fov: 55,
    near: 0.05,
  )..position = eye;
  late ui.Image img;
  for (var k = 0; k < 2; k++) {
    img = await GpuRenderer().renderImage(
      s,
      cam,
      RenderOptions.clean,
      width: 1280,
      height: 960, //
    );
  }
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  File('$_out/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
}

/// Somebody in [move], and where the seat of it is, if it has one.
Future<(Node, List?)> _person(String name, String move) async {
  final bytes = realisticGlbJob((
    townspeople[name]!().toJson(), [move], false, 1024, //
  ));
  final model = await loadGltfModel(bytes, name: name);
  final day =
      (((glbJson(bytes)['animations']! as List).first as Map)['extras']!
              as Map)['everyday']
          as Map?;
  final seat = ((day?['furniture'] as List?) ?? const []).cast<Map>().where(
    (f) => f['rests'] == true,
  );
  Animator(model.animations)
    ..play(model.animations.keys.first, fade: 0)
    ..update(1.5);
  return (model.node, seat.isEmpty ? null : seat.first['at']! as List);
}

void main() {
  for (final MapEntry(key: room, value: folk) in insideFolk.entries) {
    test(room, () async {
      expect(await GpuRenderer.prepare(), isTrue);
      Directory(_out).createSync(recursive: true);
      final d = insides[room]!();
      final view = await instantiateRoom(
        buildRoomModel(d, look: FacetLook.clean),
      );
      final s = _scene()..root.add(view.root);
      s.lights.addAll(view.lights);
      final marks = [
        for (final m in d.marks)
          if (m.kind == MarkKind.npc) m,
      ];
      for (final (i, name) in folk.indexed) {
        final m = marks[i];
        final (node, seat) = await _person(name, peopleMoves[name]!.first);
        final a = m.facing * math.pi / 180;
        // (Seated, the root stands where the seat is the mark.)
        final back = seat == null ? 0.0 : (seat[2] as num).toDouble();
        node
          ..position = Vector3(
            m.x - back * math.sin(a),
            0,
            m.z - back * math.cos(a), //
          )
          ..rotation = Quaternion.axisAngle(Vector3(0, 1, 0), a);
        s.root.add(node);
      }
      final (eye, at) = _views[room]!;
      await _shot(s, eye, at, room);
      for (final (i, name) in folk.indexed) {
        final m = marks[i];
        final a = (m.facing + (_aside[name] ?? 30)) * math.pi / 180;
        await _shot(
          s,
          Vector3(m.x + 1.9 * math.sin(a), 1.6, m.z + 1.9 * math.cos(a)),
          Vector3(m.x, 0.95, m.z),
          name,
        );
      }
    }, timeout: const Timeout(Duration(minutes: 8)));
  }

  test('all in a row', () async {
    expect(await GpuRenderer.prepare(), isTrue);
    Directory(_out).createSync(recursive: true);
    final all = [for (final f in insideFolk.values) ...f];
    for (var row = 0; row < 2; row++) {
      final s = _scene()
        ..sky = 0xFF8A8F94
        ..ambient = 0xFFA0A0A4
        ..sunColor = 0xFF8A8680;
      for (var i = 0; i < 5; i++) {
        final (node, _) = await _person(all[row * 5 + i], 'standEasy');
        node.position = Vector3((i - 2) * 0.85, 0, 0);
        s.root.add(node);
      }
      await _shot(s, Vector3(0, 1.1, 3.25), Vector3(0, 0.92, 0), 'row_$row');
    }
  }, timeout: const Timeout(Duration(minutes: 8)));
}
