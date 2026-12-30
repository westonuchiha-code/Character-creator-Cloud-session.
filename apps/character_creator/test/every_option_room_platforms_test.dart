// Every option of the Room Creator's Platforms page reaches the files a
// game loads: every construction, way of moving, size, finish and number
// of a moving platform. Each is chosen on its own, exported, and the
// files compared with those of the row's other choices.
import 'package:character_creator/src/rooms/room_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'every_option_rooms.dart';

/// A big high hall with one platform in its middle moving as [kind]
/// (null: none).
RoomAt _hall(PlatformKind? kind) {
  const d = RoomDesign(name: 'Hall', width: 120, depth: 120, height: 6);
  if (kind == null) return const RoomAt(d);
  final c = RoomController(d)..holdPlatform(PlatformMade.stone);
  c
    ..cursorX = 58
    ..cursorZ = 58;
  if (!c.place()) throw StateError(c.problem ?? 'It does not go');
  final o = c.design.objects.single;
  final (n, _) = changePlatform(c.design, o.id, o.platform!.moving(kind));
  c.set(n!);
  return RoomAt.of(c);
}

/// One down in a pit, its top under the floor.
RoomAt _inPit() {
  const d = RoomDesign(
    name: 'Pit hall',
    width: 60,
    depth: 60,
    height: 6,
    pits: [RoomPit(id: 'pit1', x: 20, z: 20, width: 20, depth: 20, deep: 6)],
  );
  final c = RoomController(d)..holdPlatform(PlatformMade.stone);
  c
    ..cursorX = 28
    ..cursorZ = 28;
  if (!c.place()) throw StateError(c.problem ?? 'It does not go');
  final o = c.design.objects.single;
  final (n, _) = changePlatform(
    c.design,
    o.id,
    o.platform!.moving(PlatformKind.crumble).copyWith(top: -2),
  );
  c.set(n!);
  return RoomAt.of(c);
}

/// Two of them, the first picked.
RoomAt _two() {
  final c = _hall(PlatformKind.glide).controller
    ..holdPlatform(PlatformMade.grid)
    ..cursorX = 20
    ..cursorZ = 20;
  if (!c.place()) throw StateError(c.problem ?? 'It does not go');
  c.pickPlatform(c.design.objects.first.id);
  return RoomAt.of(c);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const motion = 'the thing: extras.motion';
  final page = RoomOptions(
    (p) => p == 'platforms',
    [
      _hall(null),
      for (final k in PlatformKind.values) _hall(k),
      _two(),
      _inPit(),
    ],
    looks: {
      'platform': (
        'picks a platform; each is a node of its own',
        (f) => '${f['nodes']}'.contains('obj_platform'),
      ),
    },
    // (Two ways of moving that stand in the same place as a room starts
    // look alike until they go.)
    data: {
      for (final id in [
        ...['speed', 'pause', 'hold', 'back', 'depth', 'launch', 'arc'],
        ...['period', 'toX', 'toY', 'toZ', 'p0*', 'p1*', 'p2*'],
      ])
        'platform:$id': motion,
      for (final k in ['Ride', 'Sink', 'Crumble', 'Blink', 'Path', 'Turn'])
        'platformKind = $k': '$motion.kind',
      'platform:about*': '$motion.about',
      'platform:spin': '$motion.spin',
      'platformWay': '$motion.spin',
      'platformStops': '$motion.stops',
      'platformOn': '$motion.on, and extras.logic: its state',
      'platformThrough': '$motion.throughWalls',
      'platformPoint*': '$motion.path',
    },
  );
  test(
    'Platforms',
    () => page.check(0),
    timeout: const Timeout(Duration(minutes: 15)),
  );
  test('no rule is out of date', () => expect(page.staleRules, isEmpty));
  tearDownAll(page.close);
}
