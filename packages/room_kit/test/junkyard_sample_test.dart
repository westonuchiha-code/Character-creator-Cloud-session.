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
    final (yaw, pitch) = cam.yawPitch;
    final c = Camera(yaw: yaw, pitch: pitch, fov: cam.fov, near: 0.05)
      ..position = Vector3(cam.position.$1, cam.position.$2, cam.position.$3);
    final tan = math.tan(cam.fov * math.pi / 360);
    for (final p in [
      for (final s in b.party) ...[Vector3(s.x, 0, s.z), Vector3(s.x, 2, s.z)],
      for (final dx in [-4.5, 4.5])
        for (final y in [0.0, 9.5]) Vector3(boss.x + dx, y, boss.z),
    ]) {
      final v = c.view.transform3(p.clone());
      expect(v.z, lessThan(0), reason: '$p');
      expect((v.x / (-v.z * tan * 4 / 3)).abs(), lessThan(1), reason: '$p');
      expect((v.y / (-v.z * tan)).abs(), lessThan(1), reason: '$p');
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

  test('its .glb loads back and matches the design', () async {
    final glb = exportRoomGlb(d);
    final x = glbJson(glb)['extras']! as Map;
    expect(RoomDesign.fromJson(x['design']), d);
    expect((x['battle']! as Map)['camera'], 'battle_camera');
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
  });
}
