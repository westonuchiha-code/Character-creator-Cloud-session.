// A big area in the Room page's preview and in walk mode
// (rooms/big_area_view.dart): shown by its tiles, close to only round the
// place looked at, and after a change only what it reaches built again.
import 'package:character_creator/src/render.dart';
import 'package:character_creator/src/rooms/big_area_view.dart';
import 'package:character_creator/src/rooms/room_builder.dart';
import 'package:character_creator/src/rooms/room_controller.dart';
import 'package:character_creator/src/rooms/room_stage.dart';
import 'package:character_creator/src/rooms/room_walk.dart';
import 'package:character_kit/facet.dart' show FacetLook, junoDesign;
import 'package:engine3d/engine3d.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

/// [side] metres a side: a lamp every 40 m, two streets, two buildings.
RoomDesign _area(int side) {
  final n = side * 2;
  return RoomDesign(
    name: 'Big',
    width: n,
    depth: n,
    floor: 'grass',
    outdoor: true,
    objects: [
      for (var x = 40; x < n - 20; x += 80)
        for (var z = 40; z < n - 20; z += 80)
          PlacedObject(
            id: 'lamp_${x}_$z',
            type: 'sfLampPost',
            x: x,
            z: z,
            state: const {'on': true},
            value: 'on',
          ),
    ],
    streets: [
      RoomStreet(id: 'across', points: [(10, n ~/ 2), (n - 10, n ~/ 2)]),
      RoomStreet(id: 'down', points: [(n ~/ 2, 10), (n ~/ 2, n - 10)]),
    ],
    buildings: [
      AreaBuilding(id: 'house', x: n ~/ 2 + 30, z: n ~/ 2 + 30),
      const AreaBuilding(id: 'corner', x: 60, z: 60),
    ],
  );
}

Map<String, Vector3> _things(RoomPart root) {
  final out = <String, Vector3>{};
  void walk(RoomPart p, Matrix4 up) {
    final m = up.multiplied(
      Matrix4.compose(p.position, p.rotation, Vector3.all(1)),
    );
    if (p.name.startsWith('obj_') || p.name.startsWith('building_')) {
      out[p.name] = m.getTranslation();
      return;
    }
    for (final c in p.children) {
      walk(c, m);
    }
  }

  walk(root, Matrix4.identity());
  return out;
}

void main() {
  test('the tiles hold every thing of the area once, where it stands', () {
    final d = _area(250);
    final w = WorldTiles(d);
    final got = <String, Vector3>{};
    for (var i = 0; i < w.grid.count; i++) {
      final t = w.tile(i);
      for (final e in _things(t.near.root).entries) {
        expect(got.containsKey(e.key), isFalse, reason: e.key);
        got[e.key] = e.value;
      }
      // (From far off: light.)
      final far = t.far.root.all.fold(
        0,
        (n, p) => n + (p.mesh?.triangleCount ?? 0),
      );
      expect(far, inInclusiveRange(1, 2000));
    }
    final whole = _things(buildRoomModel(d).root);
    expect(got.keys.toSet(), whole.keys.toSet());
    for (final e in whole.entries) {
      expect(got[e.key]!.distanceTo(e.value), lessThan(0.001), reason: e.key);
    }
    final rough = w.rough().root.children;
    expect(
      rough.where((p) => p.name.startsWith('rough_')),
      hasLength(w.grid.count),
    );
  }, timeout: const Timeout(Duration(minutes: 5)));

  Future<RoomStageState> stage(
    WidgetTester t,
    RoomController c,
    RoomCam cam,
  ) async {
    final key = GlobalKey<RoomStageState>();
    await t.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery(
          data: const MediaQueryData(size: Size(800, 600)),
          child: RoomStage(key: key, controller: c, cam: cam),
        ),
      ),
    );
    return key.currentState!;
  }

  Future<void> until(WidgetTester t, bool Function() ok) async {
    final w = Stopwatch()..start();
    while (!ok()) {
      if (w.elapsed.inSeconds > 200) fail('it never came');
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await t.pump(const Duration(milliseconds: 30));
    }
  }

  testWidgets('the preview: rough at once, close to where it is looked at, '
      'only what changed again', (t) async {
    RoomBuilder.useWorker = true;
    addTearDown(() => RoomBuilder.useWorker = false);
    final c = RoomController(_area(400));
    final cam = RoomCam();
    final s = await stage(t, c, cam);
    await until(t, () => s.shown != null);
    final big = s.bigArea!;
    expect(big.grid!.count, 25);
    await until(t, () => !s.busy);
    expect(big.nearTiles, isNotEmpty);
    expect(big.nearTiles.length, lessThanOrEqualTo(4));
    // The cursor in the middle: what is there, close to.
    c.moveCursor(400 - c.cursorX, 400 - c.cursorZ);
    await until(t, () => big.nearTiles.contains('2_2'));
    await until(t, () => big.farTiles.length == 25);
    expect(big.lights, isNotEmpty);
    // A thing moved there: its tile again, the others left alone.
    final was = big.nearBuilds;
    final o = c.design.objects.firstWhere((o) => o.id == 'lamp_360_360');
    c.load(c.design.withObject(o.copyWith(x: o.x + 3)));
    await until(t, () => s.built == c.design && !s.busy);
    expect(big.nearBuilds - was, inInclusiveRange(1, 5));
    Node? lamp() => big.root.find('obj_lamp_360_360');
    expect(lamp(), isNotNull);
    // Made small, it is shown whole again, as it always was.
    c.load(_area(100));
    await until(t, () => s.built == c.design && !s.busy);
    expect(s.bigArea, isNull);
    expect(s.shown, isNotNull);
    await t.pumpWidget(const SizedBox());
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('up to $bigAreaSpan m it is shown whole', () {
    expect(shownByTiles(_area(100)), isFalse);
    expect(shownByTiles(_area(200)), isFalse);
    expect(shownByTiles(_area(201)), isTrue);
  });

  testWidgets('a walk in it: the tiles round the walker, a lamp switched', (
    t,
  ) async {
    RoomBuilder.useWorker = true;
    addTearDown(() => RoomBuilder.useWorker = false);
    final d = _area(400);
    final on = d;
    final w = RoomWalk(on, junoDesign);
    final factory = ModelFactory(inline: true);
    await t.runAsync(() async {
      await w.load(await factory.build(junoDesign, FacetLook.ps1));
    });
    expect(w.ready, isTrue);
    final lit = w.scene.lights.where((l) => l.intensity > 0).length;
    expect(lit, inInclusiveRange(1, 25));
    // The lamp nearest: off, without another build.
    final near = on.objects.reduce((a, b) {
      double from(PlacedObject o) {
        final (x, _, z, _) = objectPlacement(on, o);
        return (x - w.x) * (x - w.x) + (z - w.z) * (z - w.z);
      }

      return from(a) <= from(b) ? a : b;
    });
    w.actions = [WalkAction(near.id, 'use', 'Switch off')];
    w.act(0);
    expect(valueOf(w.design, near.id), 'off');
    for (var i = 0; i < 10; i++) {
      w.step(1 / 30, my: 1);
    }
    expect(w.scene.lights.where((l) => l.intensity > 0), hasLength(lit - 1));
    w.dispose();
  }, timeout: const Timeout(Duration(minutes: 5)));
}
