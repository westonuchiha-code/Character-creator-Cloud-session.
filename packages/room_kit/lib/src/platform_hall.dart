/// A ready-made hall with every kind of moving platform in it to try
/// (platforms.dart): the ones that go by themselves, three stepping
/// stones that blink out of step, the ones that wait for someone to step
/// on, and a bridge on chains with the lever that lets it down.
library;

import 'build.dart' show lookFlags;
import 'design.dart';
import 'platform_fit.dart';
import 'platform_motion.dart';
import 'platforms.dart';
import 'rules.dart';

/// The hall, 24 x 15 m and 6 m high.
final RoomDesign platformHallSample = () {
  var d = const RoomDesign(
    name: 'Platform hall',
    width: 48,
    depth: 30,
    height: 6,
    floor: 'dgRuinFlags',
    walls: 'dgRuinBlocks',
    openings: [
      RoomOpening(
        id: 'door1',
        kind: OpeningKind.door,
        wall: RoomWall.front,
        at: 23,
        width: 2,
      ),
    ],
    marks: [RoomMark(MarkKind.start, 0, 6.4, facing: 180)],
  );
  RoomDesign put(
    String type,
    int x,
    int z,
    String id, {
    int turn = 0,
    PlacedObject? from,
  }) {
    final (n, why) = placeObject(d, type, x, z, turn, id: id, from: from);
    if (n == null) throw StateError('Platform hall: $id at $x, $z: $why');
    return n;
  }

  void platform(
    PlatformKind kind,
    PlatformMade made,
    int look,
    int x,
    int z, {
    PlatformMotion Function(PlatformMotion m)? set,
    String? id,
    int width = 4,
    int depth = 4,
    bool round = false,
  }) {
    var p = RoomPlatform.of(
      made,
      kind,
    ).copyWith(width: width, depth: depth, round: round);
    p = p.copyWith(motion: set?.call(p.motion));
    var o = platformObject(p);
    for (final MapEntry(:key, :value) in lookFlags(look).entries) {
      o = o.withState(key, value);
    }
    d = put(o.type, x, z, id ?? kind.name, from: o);
  }

  const stone = PlatformMade.stone, boards = PlatformMade.boards;
  const grid = PlatformMade.grid, magic = PlatformMade.magic;
  // The back: hung ones, the crusher, a spring, one that crumbles.
  platform(PlatformKind.swing, boards, 1, 4, 3, depth: 5);
  platform(PlatformKind.crush, stone, 1, 14, 3);
  platform(PlatformKind.drop, boards, 2, 21, 2, width: 3, depth: 7);
  d = put('dwFloorLever', 26, 5, 'lever');
  d = d.withObject(
    d.object('lever')!.copyWith(links: const [RoomLink('drop')]),
  );
  platform(PlatformKind.spring, grid, 3, 31, 3, width: 3, depth: 3);
  platform(PlatformKind.crumble, stone, 0, 39, 3);
  // The middle: to and fro, one that goes when ridden, one that sinks,
  // one going round.
  platform(PlatformKind.glide, stone, 1, 3, 12);
  platform(
    PlatformKind.ride,
    grid,
    2,
    16,
    12,
    set: (m) => m.copyWith(to: (3, 1.5, 0)),
  );
  platform(PlatformKind.sink, stone, 2, 28, 12, round: true);
  platform(PlatformKind.circle, magic, 0, 39, 14, round: true);
  // The front: a loop of points, a long one that turns a quarter at a
  // time, and stepping stones out of step.
  platform(
    PlatformKind.path,
    magic,
    1,
    3,
    20,
    set: (m) => m.copyWith(path: const [(4, 0, 0), (4, 1, 2), (0, 1, 2)]),
  );
  platform(
    PlatformKind.turn,
    boards,
    3,
    17,
    21,
    width: 6,
    depth: 2,
    set: (m) => m.copyWith(stops: 4),
  );
  for (var i = 0; i < 3; i++) {
    platform(
      PlatformKind.blink,
      magic,
      const [0, 3, 2][i],
      28 + i * 5,
      23,
      id: 'blink${i + 1}',
      width: 3,
      depth: 3,
      set: (m) => m.copyWith(phase: const [0.0, 0.67, 0.33][i]),
    );
  }
  for (final (i, (x, z)) in const [
    (0, 0),
    (46, 0),
    (0, 28),
    (46, 28),
  ].indexed) {
    d = put('dwBrazier', x, z, 'brazier${i + 1}');
  }
  return repairRoom(d);
}();
