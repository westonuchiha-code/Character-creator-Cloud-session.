// Walk mode over a pit: tiles level with the floor are walked over like
// floor, one gives way and drops the walker (who is back on the floor a
// moment later), a moving one carries them, a spring throws them up.
import 'package:character_creator/src/render.dart';
import 'package:character_creator/src/rooms/room_walk.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

/// A pit 6 m deep across a hall's middle.
const _hall = RoomDesign(
  name: 'Pit hall',
  width: 40,
  depth: 40,
  height: 6,
  pits: [RoomPit(id: 'pit1', x: 12, z: 0, width: 16, depth: 40, deep: 6)],
);

RoomDesign _put(RoomDesign d, RoomPlatform p, int x, int z) {
  final o = platformObject(p);
  final (n, why) = placeObject(d, o.type, x, z, 0, from: o);
  expect(why, isNull);
  return n!;
}

/// Across it, four tiles level with the floor.
RoomDesign _tiles(PlatformKind kind) {
  var d = _hall;
  for (var x = 12; x < 28; x += 4) {
    d = _put(d, RoomPlatform.of(.stone, kind).copyWith(top: 0), x, 18);
  }
  return d;
}

void main() {
  Future<RoomWalk> walk(WidgetTester t, RoomDesign d) async {
    final w = RoomWalk(d, junoDesign);
    addTearDown(w.dispose);
    await t.runAsync(() async {
      final model = await ModelFactory(inline: true)
          .build(junoDesign, FacetLook.ps1);
      await w.load(model);
    });
    expect(w.ready, isTrue);
    // (On the floor left of the pit, looking across it.)
    w
      ..x = -5
      ..z = 0
      ..y = 0
      ..facing = 1.5708
      ..cameraBehind();
    return w;
  }

  void run(RoomWalk w, double seconds, {double my = 0, void Function()? each}) {
    for (var i = 0; i < seconds * 30; i++) {
      w.step(1 / 30, my: my);
      each?.call();
    }
  }

  testWidgets('tiles that crumble: crossed in time, or fallen with', (t) async {
    final w = await walk(t, _tiles(PlatformKind.crumble));
    var low = 0.0;
    run(w, 6, my: 1, each: () => low = w.y < low ? w.y : low);
    expect(low, 0, reason: 'run across, they hold long enough');
    expect(w.x, greaterThan(4));
    // Stood on, one goes.
    final s = await walk(t, _tiles(PlatformKind.crumble));
    run(s, 0.2);
    s.x = -3;
    low = 0;
    run(s, 4, each: () => low = s.y < low ? s.y : low);
    expect(low, lessThan(-2), reason: 'down they go');
    expect(s.y, 0, reason: 'and are back on the floor');
    expect(s.x, lessThan(-4), reason: 'where they came from');
    run(s, 1, my: 0.6);
    expect(s.y, 0);
  });

  testWidgets('carried across, and thrown up by a spring', (t) async {
    final ferry = _put(
      _hall,
      RoomPlatform.of(.grid)
          .copyWith(top: 0, motion: const PlatformMotion(to: (6, 0, 0))),
      12,
      18,
    );
    final w = await walk(t, ferry);
    final (px, _, pz, _) = objectPlacement(ferry, ferry.objects.single);
    w
      ..x = px
      ..z = pz;
    var far = px;
    run(w, 12, each: () => far = w.x > far ? w.x : far);
    expect(w.y, 0);
    expect(far - px, closeTo(6, 0.1));

    final spring = await walk(t, _tiles(PlatformKind.spring));
    spring.x = -3;
    var high = 0.0;
    run(
      spring,
      2,
      each: () {
        final y = spring.char!.root.position.y;
        high = y > high ? y : high;
      },
    );
    expect(high, greaterThan(0.5));
    expect(spring.y, closeTo(0, 0.13));
  });
}
