// A door's leaf never swings through what is beside it: its open angle is
// held back by a wall or an object standing in its sweep.
import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

RoomOpening door({
  bool open = false,
  bool swingIn = true,
  bool hingeLeft = true,
  RoomWall wall = RoomWall.back,
  int at = 3,
  int width = 4,
}) => RoomOpening(
  id: 'd',
  kind: OpeningKind.door,
  wall: wall,
  at: at,
  width: width,
  open: open,
  swingIn: swingIn,
  hingeLeft: hingeLeft,
);

RoomDesign room(RoomOpening o, {int depth = 3}) =>
    RoomDesign(name: 'Swing', width: 10, depth: depth, openings: [o]);

Node? find(Node n, String name) {
  if (n.name == name) return n;
  for (final c in n.children) {
    final f = find(c, name);
    if (f != null) return f;
  }
  return null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a leaf with room to swing opens the whole way', () {
    for (final wall in RoomWall.values) {
      for (final swingIn in [true, false]) {
        final d = room(door(wall: wall, swingIn: swingIn, at: 3), depth: 10);
        expect(doorSwingLimit(d, d.openings.single), doorOpenAngle);
      }
    }
  });

  test('a wide leaf in a shallow room stops short of the far wall', () {
    for (final hingeLeft in [true, false]) {
      for (final wall in [RoomWall.back, RoomWall.front]) {
        final d = room(door(hingeLeft: hingeLeft, wall: wall));
        final a = doorSwingLimit(d, d.openings.single);
        expect(a, greaterThan(0.5), reason: '$wall $hingeLeft');
        expect(a, lessThan(1.1), reason: '$wall $hingeLeft');
      }
    }
    // Swinging out, nothing is in its way.
    final out = room(door(swingIn: false));
    expect(doorSwingLimit(out, out.openings.single), doorOpenAngle);
  });

  test('a leaf in a narrow room clears the side wall', () {
    const d = RoomDesign(
      name: 'Narrow',
      width: 3,
      depth: 10,
      openings: [
        RoomOpening(
          id: 'd',
          kind: OpeningKind.door,
          wall: RoomWall.left,
          at: 3,
          width: 4,
        ),
      ],
    );
    final a = doorSwingLimit(d, d.openings.single);
    expect(a, lessThan(doorOpenAngle));
    expect(a, greaterThan(0.3));
  });

  test('an object in the sweep holds the leaf back', () {
    // (An object on the door's own cells is refused; this one is let in
    // by repair-free design, as a file could carry it.)
    final base = room(door(), depth: 10);
    final withCrate = base.copyWith(
      objects: [const PlacedObject(id: 'c1', type: 'crate', x: 5, z: 1)],
    );
    final a = doorSwingLimit(withCrate, withCrate.openings.single);
    expect(a, lessThan(doorOpenAngle));
    expect(a, greaterThan(0.2));
    // A rug underfoot is not in the way.
    final rug = base.copyWith(
      objects: [const PlacedObject(id: 'r1', type: 'rug', x: 5, z: 1)],
    );
    expect(doorSwingLimit(rug, rug.openings.single), doorOpenAngle);
  });

  test('the built leaf, open, turns no further than the limit', () async {
    final d = room(door(open: true));
    final limit = doorSwingLimit(d, d.openings.single);
    expect(limit, lessThan(doorOpenAngle));
    final v = await instantiateRoom(buildRoomModel(d));
    final leaf = find(v.root, 'door_d')!;
    expect(
      2 * math.acos(leaf.rotation.w.clamp(-1.0, 1.0)),
      closeTo(limit, 1e-3),
    );
    // And swinging it by hand stops there too.
    expect(v.setDoor('d', 1), isTrue);
    expect(
      2 * math.acos(leaf.rotation.w.clamp(-1.0, 1.0)),
      closeTo(limit, 1e-3),
    );
    expect(v.setDoor('d', 0), isTrue);
    expect(leaf.rotation.w, closeTo(1, 1e-9));
  });
}
