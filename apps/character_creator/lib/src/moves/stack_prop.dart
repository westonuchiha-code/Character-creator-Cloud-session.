// The two monitors of the stack moves (moves_everyday_stack.dart) as the
// stage draws them: the Room Creator's own home computer monitor twice,
// where the move's track says (stack_track.dart).
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';
import 'package:room_kit/room_kit.dart'
    show objectNode, objectPart, roomObjectType, texturedSurface;

import 'stack_track.dart';

/// The Room Creator's object the two are.
const stackObject = 'sgMonitor';

/// How many times the room's own monitor the carried one is: as tall as the
/// moves hold it ([stackTall]), however big the Room Creator makes it.
final double stackScale = stackTall / _roomTall;
final double _roomTall = objectPart(roomObjectType(stackObject)!).all
    .where((p) => p.mesh != null)
    .fold(0, (top, p) => math.max(top, p.mesh!.bounds[4]));

/// How far the room's monitor stands askew on its desk (about up): carried,
/// it is turned straight again.
final stackStraight = Quaternion.axisAngle(Vector3(0, 1, 0), 0.1);

/// The material of its shell, and the underside it needs once it is lifted
/// off its desk (in a room nobody sees it), straight and in its own size.
const stackShell = 'tex:sg_plastic';
final Mesh stackUnderside = () {
  final s = stackScale;
  final x = stackWide / 2 / s, z0 = stackCabinet / s, z1 = stackFront / s;
  final shell = objectPart(roomObjectType(stackObject)!).all
      .firstWhere((p) => p.material == stackShell)
      .mesh!;
  return Mesh(
    positions: Float32List.fromList([
      -x, 0, z1, x, 0, z1, x, 0, z0, -x, 0, z0, //
    ]),
    normals: Float32List.fromList([
      for (var i = 0; i < 4; i++) ...[0, -1, 0],
    ]),
    uvs: Float32List.fromList([0, 0, 1, 0, 1, 1, 0, 1]),
    indices: Uint32List.fromList([0, 2, 1, 0, 3, 2]),
    colors: Uint32List.fromList(List.filled(4, shell.colors!.first)),
  );
}();

/// The two monitors, for whoever draws a stack move.
class StackProp {
  StackProp() {
    for (final (i, name) in stackNodes.indexed) {
      root.add(
        Node(
          name: name,
          children: [
            Node(
              rotation: stackStraight,
              children: [objectNode(roomObjectType(stackObject)!, on: i == 1)],
            ),
            Node(
              name: 'underside',
              mesh: stackUnderside,
              material: texturedSurface(stackShell),
            ),
          ],
        ),
      );
    }
  }
  final root = Node(name: 'monitorStack');

  /// Sets both where [clip] has them at [t] on the figure under [figure],
  /// posed as it is then; false (and not drawn) for a clip without them.
  bool place(AnimationClip? clip, Node figure, double t) {
    final track = clip == null ? null : stackTracks[clip];
    root.visible = track != null;
    if (track == null) return false;
    final pair = track.at(t, stackWorlds(figure));
    for (final (i, p) in [pair.low, pair.high].indexed) {
      root.children[i]
        ..position = p.at
        ..rotation = p.turn
        ..scale = Vector3.all(stackScale * track.k);
    }
    return true;
  }
}
