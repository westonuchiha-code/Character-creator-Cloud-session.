import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';
import 'package:room_kit/room_kit.dart';

/// The heavy test: a 40 m Room Creator hall with 120 objects spread over
/// its floor (the hall from room_kit's tool/bigspace_time_test.dart), to
/// compare the GPU and Classic renderers on a room full of things.
class LabHall {
  LabHall._(this.scene, this.view, this.design);

  final Scene scene;
  final RoomView view;
  final RoomDesign design;

  /// The hall's middle (where the orbit camera looks).
  Vector3 get centre => Vector3(0, design.height * 0.3, 0);

  /// How far the orbit camera starts (the whole hall in view).
  double get distance {
    final span = math.max(design.widthM, design.depthM);
    return span * 1.1 / 2 / math.tan(20 * math.pi / 180) + span * 0.25;
  }

  static Future<LabHall> build({int cells = 80, int objects = 120}) async {
    final d = hall(cells, objects);
    final v = await instantiateRoom(buildRoomModel(d));
    final (near, far) = roomFogRange(d);
    final scene = Scene(
      sky: 0xFF1E2230,
      ambient: 0xFF6A6C74,
      sunDirection: Vector3(-0.3, -1, -0.5),
      sunColor: 0xFFE8E2D6,
      fogColor: 0xFF1E2230,
      fogNear: near,
      fogFar: far,
    )..root.add(v.root);
    return LabHall._(scene, v, d);
  }

  /// Cuts away the walls facing a camera looking along [forward].
  void cutaway(Vector3 forward) => view.cutaway(forward);

  /// Cuts away the walls between a camera at [eye] and the hall.
  void cutawayAt(Vector3 eye) => view.cutawayAt(eye);

  void dispose() => view.dispose();
}

/// A [cells]-square hall with [n] objects of the catalogue in turn,
/// spread evenly over the floor (things that fit only).
RoomDesign hall(int cells, int n) {
  var d = RoomDesign(name: 'Hall $n', width: cells, depth: cells, height: 6);
  final types = roomObjects
      .where((t) => !t.cover && t.mount == RoomMount.floor)
      .toList();
  final per = math.sqrt(n).ceil();
  final step = cells ~/ per;
  var k = 0;
  for (var j = 0; j < per && d.objects.length < n; j++) {
    for (var i = 0; i < per && d.objects.length < n; i++) {
      for (var tries = 0; tries < types.length; tries++) {
        final t = types[k++ % types.length];
        final (next, _) = placeObject(d, t.id, i * step + 1, j * step + 1, 0);
        if (next != null) {
          d = next;
          break;
        }
      }
    }
  }
  return d;
}
