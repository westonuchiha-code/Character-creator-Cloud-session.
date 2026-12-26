// The ready-made battle places (battle_places.dart: the desert road,
// the town street, the great hall): everything each asks for is placed,
// there is room for a huge enemy, a small group, the party and a parked
// vehicle, its camera has both sides, and its .glb export carries all of
// it (the spots, the huge enemy's spot, the vehicle's, the camera, the
// design itself).
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

/// How far ([x], [z]) is from the nearest edge of object [o]'s footprint
/// in [d] (0: inside it).
double _gap(RoomDesign d, PlacedObject o, double x, double z) {
  final (fw, fd) = roomObjectType(o.type)!.footprint(o.turn);
  final x0 = o.x * RoomDesign.cell - d.widthM / 2;
  final z0 = o.z * RoomDesign.cell - d.depthM / 2;
  final dx = math.max(math.max(x0 - x, x - (x0 + fw * RoomDesign.cell)), 0.0);
  final dz = math.max(math.max(z0 - z, z - (z0 + fd * RoomDesign.cell)), 0.0);
  return math.sqrt(dx * dx + dz * dz);
}

void main() {
  test('three ready-made battle places, each with its whole set-up', () {
    expect(
      [for (final d in battlePlaces) d.name],
      ['The desert road', 'The town street', 'The great hall'],
    );
    for (final d in battlePlaces) {
      expect(roomSamples, contains(d), reason: d.name);
      expect(battlePlacesMissed[d.name] ?? const {}, isEmpty, reason: d.name);
      // (As the editor would keep it: nothing to repair.)
      expect(repairRoom(d), d, reason: d.name);
      final b = d.battle!;
      expect(b.party, hasLength(4), reason: d.name);
      expect(b.enemies.length, inInclusiveRange(3, 6), reason: d.name);
      expect(b.huge, isNotNull, reason: d.name);
      expect(b.vehicles, isNotEmpty, reason: d.name);
      expect(b.camera, isNotNull, reason: d.name);
      // It saves and loads whole.
      final back = RoomDesign.fromJson(
        jsonDecode(jsonEncode(d.toJson())) as Map<String, Object?>,
      )!;
      expect(back.battle, b, reason: d.name);
      expect(back.toJson(), d.toJson(), reason: d.name);
    }
    expect(desertRoadBattle.outdoor, isTrue);
    expect(desertRoadBattle.streets.single.style, StreetStyle.plain);
    expect(townStreetBattle.buildings.length, greaterThanOrEqualTo(5));
    expect(
      {for (final b in townStreetBattle.buildings) b.wall}.length,
      greaterThan(1),
    );
    expect(greatHallBattle.outdoor, isFalse);
    expect(greatHallBattle.height, RoomDesign.maxHeight);
  });

  test('room to fight: clear ground for the huge enemy, the group, the '
      'party and the parked vehicle', () {
    for (final d in battlePlaces) {
      final b = d.battle!;
      final h = b.huge!;
      // Inside the area, the huge enemy's ground clear of everything
      // that stands (flat things underfoot aside), and of the buildings.
      for (final o in d.objects) {
        final t = roomObjectType(o.type)!;
        if (t.height < 0.1) continue;
        expect(
          _gap(d, o, h.x, h.z),
          greaterThan(battlePlaceHugeClear - 0.01),
          reason: '${d.name}: ${o.type} by the huge enemy',
        );
        for (final s in [...b.party, ...b.enemies]) {
          expect(
            _gap(d, o, s.x, s.z),
            greaterThan(1.0),
            reason: '${d.name}: ${o.type} on a spot',
          );
        }
        for (final v in b.vehicles.cast<BattleParking>()) {
          // (Nothing stands on the vehicle's own ground: its width by
          // its length, turned the way it faces.)
          final along = v.turn % 180 == 0;
          final hw = (along ? v.width : v.length) / 2;
          final hd = (along ? v.length : v.width) / 2;
          final (fw, fd) = t.footprint(o.turn);
          final x0 = o.x * RoomDesign.cell - d.widthM / 2;
          final z0 = o.z * RoomDesign.cell - d.depthM / 2;
          final apart =
              x0 >= v.x + hw ||
              x0 + fw * RoomDesign.cell <= v.x - hw ||
              z0 >= v.z + hd ||
              z0 + fd * RoomDesign.cell <= v.z - hd;
          expect(
            apart,
            isTrue,
            reason: '${d.name}: ${o.type} where the vehicle parks',
          );
        }
      }
      for (final g in d.buildings) {
        final (cx, cz) = g.cells;
        final x0 = g.x * RoomDesign.cell - d.widthM / 2;
        final z0 = g.z * RoomDesign.cell - d.depthM / 2;
        final dx = math.max(
          math.max(x0 - h.x, h.x - (x0 + cx * RoomDesign.cell)),
          0.0,
        );
        final dz = math.max(
          math.max(z0 - h.z, h.z - (z0 + cz * RoomDesign.cell)),
          0.0,
        );
        expect(
          math.sqrt(dx * dx + dz * dz),
          greaterThan(6.5),
          reason: '${d.name}: ${g.id} by the huge enemy',
        );
      }
      expect(h.x.abs() + 6, lessThan(d.widthM / 2), reason: d.name);
      expect(h.z.abs() + 6, lessThan(d.depthM / 2), reason: d.name);
      // The party and the huge enemy stand well apart, the group
      // between them; the vehicle is behind the party, away from the
      // enemies.
      double far(BattleSpot a, double x, double z) =>
          math.sqrt((a.x - x) * (a.x - x) + (a.z - z) * (a.z - z));
      for (final p in b.party) {
        expect(far(p, h.x, h.z), greaterThan(16), reason: d.name);
        for (final e in b.enemies) {
          expect(far(p, e.x, e.z), greaterThan(9), reason: d.name);
        }
      }
      for (final v in b.vehicles.cast<BattleParking>()) {
        expect(far(h, v.x, v.z), greaterThan(20), reason: d.name);
        for (final p in b.party) {
          expect(far(p, v.x, v.z), greaterThan(3), reason: d.name);
        }
      }
      // The ground is level where they fight (within a hand).
      final y0 = groundHeight(d, h.x, h.z);
      for (final s in [...b.party, ...b.enemies]) {
        expect(
          (groundHeight(d, s.x, s.z) - y0).abs(),
          lessThan(0.2),
          reason: d.name,
        );
      }
      // The camera has both sides: every spot in front of it and inside
      // its view, the huge enemy whole to 8 m up.
      final cam = b.camera!;
      final (cx, cy, cz) = cam.position;
      final (ax, ay, az) = cam.aim;
      var fx = ax - cx, fy = ay - cy, fz = az - cz;
      final fl = math.sqrt(fx * fx + fy * fy + fz * fz);
      fx /= fl;
      fy /= fl;
      fz /= fl;
      // (Right and up of the view.)
      var rx = -fz, rz = fx;
      final rl = math.sqrt(rx * rx + rz * rz);
      rx /= rl;
      rz /= rl;
      final ux = -rz * fy, uy = rz * fx - rx * fz, uz = rx * fy;
      final tanV = math.tan(cam.fov / 2 * math.pi / 180);
      const aspect = 4 / 3;
      void seen(double x, double y, double z, String what) {
        final dx = x - cx, dy = y - cy, dz = z - cz;
        final depth = dx * fx + dy * fy + dz * fz;
        expect(depth, greaterThan(1), reason: '${d.name}: $what');
        final sx = (dx * rx + dz * rz) / depth / (tanV * aspect);
        final sy = (dx * ux + dy * uy + dz * uz) / depth / tanV;
        expect(sx.abs(), lessThan(1), reason: '${d.name}: $what across');
        expect(sy.abs(), lessThan(1), reason: '${d.name}: $what up');
      }

      for (final s in [...b.party, ...b.enemies]) {
        seen(s.x, 0, s.z, 'a spot');
        seen(s.x, 1.8, s.z, 'a head');
      }
      seen(h.x, 0, h.z, 'the huge enemy');
      seen(h.x, 8, h.z, "the huge enemy's top");
      if (!d.outdoor) {
        expect(cx.abs(), lessThan(d.widthM / 2 - 0.3));
        expect(cz.abs(), lessThan(d.depthM / 2 - 0.3));
        expect(cy, lessThan(d.height - 0.3));
      }
    }
  });

  test('.glb: the spots, the huge spot, the vehicle and the camera '
      'read back', () {
    for (final d in battlePlaces) {
      final b = d.battle!;
      final json = glbJson(exportRoomGlb(d));
      final nodes = (json['nodes'] as List).cast<Map<String, Object?>>();
      Map<String, Object?> node(String name) =>
          nodes.firstWhere((n) => n['name'] == name);
      final extras = json['extras']! as Map;
      final battle = extras['battle']! as Map;
      expect(battle['party'], hasLength(4), reason: d.name);
      expect(battle['enemies'], hasLength(b.enemies.length), reason: d.name);
      expect(battle['huge'], 'battle_huge', reason: d.name);
      expect(battle['vehicles'], ['battle_vehicle_0'], reason: d.name);
      expect(battle['camera'], 'battle_camera', reason: d.name);
      final huge = node('battle_huge');
      final at = (huge['translation'] as List).cast<num>();
      expect(at[0], closeTo(b.huge!.x, 1e-3), reason: d.name);
      expect(at[2], closeTo(b.huge!.z, 1e-3), reason: d.name);
      expect((huge['extras'] as Map)['battle'], 'huge');
      // (It faces the party.)
      final facing = ((huge['extras'] as Map)['facing'] as List).cast<num>();
      final toParty = (b.party[1].x - b.huge!.x, b.party[1].z - b.huge!.z);
      expect(
        facing[0] * toParty.$1 + facing[1] * toParty.$2,
        greaterThan(15),
        reason: d.name,
      );
      final v = b.vehicles.cast<BattleParking>().single;
      final car = node('battle_vehicle_0');
      final carAt = (car['translation'] as List).cast<num>();
      expect(carAt[0], closeTo(v.x, 1e-3), reason: d.name);
      expect(carAt[2], closeTo(v.z, 1e-3), reason: d.name);
      final ce = car['extras'] as Map;
      expect(ce['battle'], 'vehicle');
      expect(ce['turn'], v.turn);
      expect(ce['room'], [v.width, v.length]);
      for (var i = 0; i < b.enemies.length; i++) {
        final n = node('battle_enemy_$i');
        final p = (n['translation'] as List).cast<num>();
        expect(p[0], closeTo(b.enemies[i].x, 1e-3), reason: d.name);
        expect(p[2], closeTo(b.enemies[i].z, 1e-3), reason: d.name);
      }
      expect(node('battle_camera')['camera'], isNotNull, reason: d.name);
      // The design the file carries is the place itself.
      final design = RoomDesign.fromJson(extras['design']);
      expect(design, d, reason: d.name);
    }
  });

  test('a set-up without the extras exports as it always did', () {
    final d = junkyardSample;
    final json = glbJson(exportRoomGlb(d));
    final nodes = (json['nodes'] as List).cast<Map<String, Object?>>();
    expect(nodes.where((n) => n['name'] == 'battle_huge'), isEmpty);
    expect(
      nodes.where((n) => '${n['name']}'.startsWith('battle_vehicle')),
      isEmpty,
    );
    expect(d.battle!.toJson().keys, isNot(contains('huge')));
    expect(d.battle!.toJson().keys, isNot(contains('vehicles')));
  });
}
