// The scrapyard (junkyard_sample.dart), the ready-made boss battle
// place: everything it asks for is placed, nothing breaks the rules, and
// its .glb export carries all of it: every thing where it stands, the
// battle spots and camera, and the design itself.
import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

void main() {
  final d = junkyardSample;

  test('a fenced yard dressed with what the creator already has', () {
    expect(junkyardSampleMissed, isEmpty);
    expect(d.terrain!.grounds, containsAll(['phAsphalt', 'phGravel']));
    final kinds = {for (final o in d.objects) o.type};
    for (final k in [
      'inCrane',
      'inContainer',
      'tkTyreWall',
      'spHeapBig',
      'spHeap',
      'spPanels',
      'spTyres',
      'tkBarrel',
      'dgPress',
      'inYardLight',
    ]) {
      expect(kinds, contains(k));
    }
    expect(d.objects.length, greaterThan(90));
    expect(d.objects.length, lessThanOrEqualTo(d.objectCap));
    expect(d.fenceRuns, hasLength(2));
    // (Nothing it holds fails the rules: repairing it changes nothing.)
    expect(repairRoom(d), d);
    expect(roomSamples, contains(d));
  });

  test('the battle: room for a boss the size of a house', () {
    final b = d.battle!;
    expect(b.party, hasLength(4));
    expect(b.enemies, hasLength(1));
    expect(b.fittedTo(d), b);
    final boss = b.enemies.single;
    // Nothing stands within 9 m of the boss's spot but the crane over
    // it, nor within 2 m of anyone in the party, nor between them.
    for (final o in d.objects) {
      if (o.type == 'inCrane') continue;
      final (x, _, z, _) = objectPlacement(d, o);
      double far(BattleSpot s) =>
          math.sqrt(math.pow(x - s.x, 2) + math.pow(z - s.z, 2));
      expect(far(boss), greaterThan(9), reason: '${o.type} ${o.id}');
      for (final p in b.party) {
        expect(far(p), greaterThan(2), reason: '${o.type} ${o.id}');
      }
      final between = z > boss.z && z < b.party.first.z && x.abs() < 9;
      expect(between, isFalse, reason: '${o.type} ${o.id}');
    }
    // The ground under the fight is level.
    for (var x = -10.0; x <= 10; x += 2) {
      for (var z = -14.0; z <= 12; z += 2) {
        expect(groundHeight(d, x, z), closeTo(0, 1e-6));
      }
    }
    // The camera has the party and a nine-metre boss whole.
    final cam = battleCameraOf(d, b);
    // (Where [p] is in [cam]'s picture, 4:3: -1 to 1 across and up.)
    (double, double) seen(BattleCamera cam, Vector3 p) {
      final (yaw, pitch) = cam.yawPitch;
      final c = Camera(yaw: yaw, pitch: pitch, fov: cam.fov, near: 0.05)
        ..position = Vector3(cam.position.$1, cam.position.$2, cam.position.$3);
      final tan = math.tan(cam.fov * math.pi / 360);
      final v = c.view.transform3(p.clone());
      expect(v.z, lessThan(0), reason: '$p');
      return (v.x / (-v.z * tan * 4 / 3), v.y / (-v.z * tan));
    }

    final bossBox = [
      for (final dx in [-4.5, 4.5])
        for (final y in [0.0, 9.5]) Vector3(boss.x + dx, y, boss.z),
    ];
    final people = [
      for (final s in b.party) ...[Vector3(s.x, 0, s.z), Vector3(s.x, 2, s.z)],
    ];
    for (final p in [...people, ...bossBox]) {
      final (x, y) = seen(cam, p);
      expect(x.abs(), lessThan(1), reason: '$p');
      expect(y.abs(), lessThan(1), reason: '$p');
    }
    // The closer one has the boss whole too, at least half as big again,
    // and nobody of the party in the way of it.
    final close = b.closeCamera!;
    double tall(BattleCamera c) =>
        seen(c, bossBox[1]).$2 - seen(c, bossBox[0]).$2;
    for (final p in bossBox) {
      final (x, y) = seen(close, p);
      expect(x.abs(), lessThan(1), reason: '$p');
      expect(y.abs(), lessThan(1), reason: '$p');
    }
    expect(tall(close), greaterThan(1.5 * tall(cam)));
    final (cx, _, cz) = close.position;
    for (final s in b.party) {
      final (dx, dz) = (boss.x - cx, boss.z - cz);
      final ahead = (s.x - cx) * dx + (s.z - cz) * dz;
      if (ahead <= 0) continue;
      expect(
        seen(close, Vector3(s.x, 1, s.z)).$1.abs(),
        greaterThan(1),
        reason: '${s.x}',
      );
    }
  });

  test('a wrecked car on every spot, clear of the rest', () {
    expect(roomCars(d), hasLength(junkyardWreckSpots.length));
    expect(junkyardWreckSpots.length, greaterThanOrEqualTo(5));
    final boss = d.battle!.enemies.single;
    for (final (i, (wx, wz, facing)) in junkyardWreckSpots.indexed) {
      final car = roomCars(d)[i];
      final (cx, _, cz, _) = objectPlacement(d, car);
      expect(cx, closeTo(wx, 0.3));
      expect(cz, closeTo(wz, 0.3));
      expect(car.turn, facing ~/ 90);
      expect(car.car!['kind'], 'car');
      expect(
        math.sqrt(math.pow(wx - boss.x, 2) + math.pow(wz - boss.z, 2)),
        greaterThan(9),
      );
      expect(groundHeight(d, wx, wz), closeTo(0, 1e-6));
      for (final o in d.objects) {
        if (isCarType(o.type)) continue;
        final (x, _, z, _) = objectPlacement(d, o);
        // (From the thing's own edges to the spot's middle.)
        final (fw, fd) = roomObjectType(o.type)!.footprint(o.turn);
        final dx = math.max(0.0, (x - wx).abs() - fw * RoomDesign.cell / 2);
        final dz = math.max(0.0, (z - wz).abs() - fd * RoomDesign.cell / 2);
        // (A container stands beside the spot, a car's width off.)
        expect(
          math.sqrt(dx * dx + dz * dz),
          greaterThan(o.type == 'inContainer' ? 1.2 : 2.0),
          reason: '${o.type} ${o.id} by ($wx, $wz)',
        );
      }
    }
  });

  test('each colourway of the tyre stacks comes out of the .glb', () async {
    final looks = <String>{};
    final ways = colourwaysOf(roomObjectType('spTyres')!);
    for (final w in ways) {
      final (placed, why) = placeObject(
        const RoomDesign(name: 'Tyres', width: 12, depth: 12),
        'spTyres',
        4,
        4,
        0,
      );
      expect(why, isNull);
      final room = placed!.withObject(
        placed.objects.single.copyWith(colourway: () => w.id),
      );
      final glb = exportRoomGlb(room);
      final design = (glbJson(glb)['extras']! as Map)['design'];
      expect(RoomDesign.fromJson(design), room);
      // (Every colour on its corners, as a game reads them.)
      final seen = <int>{};
      void walk(Node n, bool inside) {
        final on = inside || n.name == 'obj_${room.objects.single.id}';
        if (on) seen.addAll(n.mesh?.colors ?? const []);
        for (final c in n.children) {
          walk(c, on);
        }
      }

      walk(await loadGltf(glb), false);
      expect(seen, isNotEmpty, reason: w.id);
      looks.add((seen.toList()..sort()).join(','));
    }
    expect(looks, hasLength(ways.length));
  });

  test('its .glb loads back and matches the design', () async {
    final glb = exportRoomGlb(d);
    final x = glbJson(glb)['extras']! as Map;
    expect(RoomDesign.fromJson(x['design']), d);
    expect((x['battle']! as Map)['camera'], 'battle_camera');
    expect((x['battle']! as Map)['closeCamera'], 'battle_camera_close');
    // (Each wreck's node says which car stands there, whole.)
    final nodes = {
      for (final n in (glbJson(glb)['nodes']! as List).cast<Map>())
        n['name']: n,
    };
    for (final o in roomCars(d)) {
      final c = (nodes['obj_${o.id}']!['extras'] as Map)['car'] as Map;
      expect(c['suffix'], roomCarSuffix(o.id));
      expect(c['design'], o.car);
    }
    final root = await loadGltf(glb);
    final world = <String, Matrix4>{};
    void walk(Node n, Matrix4 parent) {
      final m = parent * n.local;
      world[n.name] = m;
      for (final c in n.children) {
        walk(c, m);
      }
    }

    walk(root, Matrix4.identity());
    for (final o in d.objects) {
      final m = world['obj_${o.id}'];
      expect(m, isNotNull, reason: o.id);
      final (ox, oy, oz, _) = objectPlacement(d, o);
      final p = m!.getTranslation();
      expect(p.x, closeTo(ox, 1e-3), reason: o.id);
      expect(p.y, closeTo(oy, 1e-3), reason: o.id);
      expect(p.z, closeTo(oz, 1e-3), reason: o.id);
    }
    final b = d.battle!;
    for (final (i, s) in b.party.indexed) {
      final p = world['battle_party_$i']!.getTranslation();
      expect(p.x, closeTo(s.x, 1e-3));
      expect(p.z, closeTo(s.z, 1e-3));
    }
    final e = world['battle_enemy_0']!.getTranslation();
    expect(e.x, closeTo(b.enemies.single.x, 1e-3));
    expect(e.z, closeTo(b.enemies.single.z, 1e-3));
    final cam = world['battle_camera']!.getTranslation();
    expect(cam.x, closeTo(b.camera!.position.$1, 1e-3));
    expect(cam.y, closeTo(b.camera!.position.$2, 1e-3));
    expect(cam.z, closeTo(b.camera!.position.$3, 1e-3));
    // (The closer one: where it stands, the way it looks, its lens.)
    final near = world['battle_camera_close']!, want = b.closeCamera!;
    final at = near.getTranslation();
    expect(at.x, closeTo(want.position.$1, 1e-3));
    expect(at.y, closeTo(want.position.$2, 1e-3));
    expect(at.z, closeTo(want.position.$3, 1e-3));
    final aim = Vector3(want.aim.$1, want.aim.$2, want.aim.$3);
    final ahead = near.transformed3(Vector3(0, 0, -(aim - at).length));
    expect((ahead - aim).length, lessThan(0.02));
    final node = nodes['battle_camera_close']!;
    final lens =
        (glbJson(glb)['cameras']! as List)[node['camera'] as int] as Map;
    expect(
      (lens['perspective'] as Map)['yfov'],
      closeTo(want.fov * math.pi / 180, 1e-6),
    );
  });
}
