// More spots a game reads (marks.dart, battle.dart): the shop counter,
// bed and parked vehicle marks beside start, exit, person and chest,
// and parked vehicle spots in a battle set-up beside the party's and
// the enemies'. Saved and read back, in the .glb as named nodes; rooms
// and files from before them read and export as they did.
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

void main() {
  const room = RoomDesign(name: 'Inn', width: 16, depth: 12);
  const old = [
    RoomMark(MarkKind.start, 0, 2, facing: 180),
    RoomMark(MarkKind.exit, -3.5, -2.5, facing: 90, to: 'Street'),
    RoomMark(MarkKind.npc, 2, 0, facing: 270),
    RoomMark(MarkKind.chest, -1, -2.5, facing: 45),
  ];
  const more = [
    RoomMark(MarkKind.shop, 1, -2, facing: 180),
    RoomMark(MarkKind.bed, -3, 1.5, facing: 90),
    RoomMark(MarkKind.bed, -3, 0, facing: 90),
    RoomMark(MarkKind.vehicle, 3, 2, facing: 315),
  ];

  group('marked spots', () {
    test('seven kinds, the first four as they were', () {
      expect(
        [for (final k in MarkKind.values) k.name],
        ['start', 'exit', 'npc', 'chest', 'shop', 'bed', 'vehicle'],
      );
      expect(MarkKind.shop.label, 'Shop counter');
      expect(MarkKind.bed.label, 'Bed');
      expect(MarkKind.vehicle.label, 'Parked vehicle');
      expect(markNames([...old, ...more]), [
        'start_0',
        'exit_0',
        'npc_0',
        'chest_0',
        'shop_0',
        'bed_0',
        'bed_1',
        'vehicle_0',
      ]);
    });

    test('saved and read back; a room from before reads the same', () {
      final d = room.copyWith(marks: [...old, ...more]);
      final back = RoomDesign.fromJson(jsonDecode(jsonEncode(d.toJson())))!;
      expect(back, d);
      expect(back.marks.sublist(4), more);
      expect(repairRoom(d), d);
      // (Only an exit says where it leads.)
      for (final m in more) {
        expect(m.toJson().containsKey('to'), isFalse);
      }
      // (The four old kinds: the same JSON as before the new ones.)
      final before = room.copyWith(marks: old);
      expect(
        jsonEncode(before.toJson()['marks']),
        jsonEncode([
          {'kind': 'start', 'x': 0.0, 'z': 2.0, 'facing': 180},
          {'kind': 'exit', 'x': -3.5, 'z': -2.5, 'facing': 90, 'to': 'Street'},
          {'kind': 'npc', 'x': 2.0, 'z': 0.0, 'facing': 270},
          {'kind': 'chest', 'x': -1.0, 'z': -2.5, 'facing': 45},
        ]),
      );
      // (At most 16 of each, as the others.)
      final many = room.copyWith(
        marks: [
          for (var i = 0; i < 20; i++) RoomMark(MarkKind.bed, i * 0.1, 0),
        ],
      );
      expect(fitMarks(many, many.marks), hasLength(RoomMark.maxEach));
    });

    test('in the .glb: named nodes with their facing, and the list', () {
      final d = room.copyWith(marks: [...old, ...more]);
      final j = glbJson(exportRoomGlb(d));
      final nodes = (j['nodes']! as List).cast<Map>();
      Map node(String name) => nodes.firstWhere((n) => n['name'] == name);
      for (final (name, mk) in [
        ('mark_shop_0', more[0]),
        ('mark_bed_0', more[1]),
        ('mark_bed_1', more[2]),
        ('mark_vehicle_0', more[3]),
      ]) {
        final n = node(name);
        final x = n['extras'] as Map;
        expect(x['mark'], mk.kind.name);
        expect(n.containsKey('mesh'), isFalse);
        final t = (n['translation'] as List?) ?? const [0, 0, 0];
        expect((t[0] as num).toDouble(), closeTo(mk.x, 1e-4));
        expect((t[2] as num).toDouble(), closeTo(mk.z, 1e-4));
        final f = (x['facing'] as List).cast<num>();
        final a = mk.facing * math.pi / 180;
        expect(f[0], closeTo(math.sin(a), 1e-3));
        expect(f[1], closeTo(math.cos(a), 1e-3));
        expect(x.containsKey('to'), isFalse);
      }
      expect((j['extras']! as Map)['marks'], {
        'start': ['mark_start_0'],
        'exit': ['mark_exit_0'],
        'npc': ['mark_npc_0'],
        'chest': ['mark_chest_0'],
        'shop': ['mark_shop_0'],
        'bed': ['mark_bed_0', 'mark_bed_1'],
        'vehicle': ['mark_vehicle_0'],
      });
    });
  });

  group('parked vehicles in a battle', () {
    const park = RoomDesign(name: 'Park', width: 60, depth: 60, outdoor: true);

    test('none unless asked for: the set-up and its files as before', () {
      final b = RoomBattle.standard(park);
      expect(b.vehicles, isEmpty);
      expect(b.toJson().containsKey('vehicles'), isFalse);
      final d = park.copyWith(battle: () => b);
      final j = glbJson(exportRoomGlb(d));
      final names = [
        for (final n in (j['nodes']! as List).cast<Map>()) '${n['name']}',
      ];
      expect(names.where((n) => n.startsWith('battle_vehicle')), isEmpty);
      final x = (j['extras']! as Map)['battle'] as Map;
      expect(x.containsKey('vehicles'), isFalse);
      expect(x['party'], hasLength(b.party.length));
      // (A file from before them reads with none.)
      final read = RoomBattle.fromJson({
        'party': [
          {'x': 0, 'z': 3},
        ],
        'enemies': [
          {'x': 0, 'z': -3},
        ],
        'backdrop': 'none',
      })!;
      expect(read.vehicles, isEmpty);
      expect(BattleSide.vehicles.min, 0);
      expect(BattleSide.party.max, 4);
      expect(BattleSide.enemies.max, 6);
    });

    test('up to four, behind the party, apart, inside the area', () {
      var b = RoomBattle.standard(park);
      final camBefore = battleCameraOf(park, b);
      for (
        var s = b.nextSpotOf(park, BattleSide.vehicles);
        s != null;
        s = b.nextSpotOf(park, BattleSide.vehicles)
      ) {
        b = b.withSpots(BattleSide.vehicles, [...b.vehicles, s]);
      }
      expect(b.vehicles, hasLength(RoomBattle.maxVehicles));
      expect(b.spotsOf(BattleSide.vehicles), b.vehicles);
      // (The party and the enemies are untouched.)
      expect(b.party, RoomBattle.standard(park).party);
      expect(b.enemies, RoomBattle.standard(park).enemies);
      double mid(List<BattleSpot> l) =>
          l.map((s) => s.z).reduce((a, c) => a + c) / l.length;
      final pz = mid(b.party), ez = mid(b.enemies);
      for (final (i, v) in b.vehicles.indexed) {
        // (Further from the enemies than the party is.)
        expect((v.z - ez).abs(), greaterThan((pz - ez).abs() + 2));
        expect(v.x.abs(), lessThan(park.widthM / 2));
        expect(v.z.abs(), lessThan(park.depthM / 2));
        for (final o in [...b.vehicles.sublist(i + 1), ...b.party]) {
          final dx = o.x - v.x, dz = o.z - v.z;
          expect(math.sqrt(dx * dx + dz * dz), greaterThan(2));
        }
        // (Nose to the enemies, as the party faces.)
        final f = battleSideFacing(b, v, BattleSide.vehicles);
        expect(math.cos(f) * (ez - v.z).sign, greaterThan(0.7));
      }
      // (The framed camera steps back to have them in.)
      final cam = battleCameraOf(park, b);
      expect(cam, isNot(camBefore));

      // Saved and read back; in the .glb.
      final d = park.copyWith(battle: () => b);
      final back = RoomDesign.fromJson(jsonDecode(jsonEncode(d.toJson())))!;
      expect(back, d);
      expect(back.battle!.vehicles, b.vehicles);
      expect(repairRoom(d), d);
      final j = glbJson(exportRoomGlb(d));
      final nodes = (j['nodes']! as List).cast<Map>();
      final x = (j['extras']! as Map)['battle'] as Map;
      expect(x['vehicles'], [for (var i = 0; i < 4; i++) 'battle_vehicle_$i']);
      for (final (i, v) in b.vehicles.indexed) {
        final n = nodes.firstWhere((n) => n['name'] == 'battle_vehicle_$i');
        final e = n['extras'] as Map;
        expect(e['battle'], 'vehicle');
        expect(e['index'], i);
        expect(n.containsKey('mesh'), isFalse);
        final t = (n['translation'] as List).cast<num>();
        expect(t[0].toDouble(), closeTo(v.x, 1e-4));
        expect(t[2].toDouble(), closeTo(v.z, 1e-4));
        final f = (e['facing'] as List).cast<num>();
        final a = battleSideFacing(b, v, BattleSide.vehicles);
        expect(f[0], closeTo(math.sin(a), 1e-3));
        expect(f[1], closeTo(math.cos(a), 1e-3));
      }

      // More than four in a file: four kept. A smaller area: kept inside.
      final over = RoomBattle.fromJson({
        ...b.toJson(),
        'vehicles': [
          for (var i = 0; i < 9; i++) {'x': i * 1.0, 'z': 20},
        ],
      })!;
      expect(over.vehicles, hasLength(4));
      final small = repairRoom(d.copyWith(width: 12, depth: 12));
      expect(small.battle!.vehicles, hasLength(4));
      for (final s in small.battle!.vehicles) {
        expect(s.x.abs(), lessThanOrEqualTo(small.widthM / 2));
        expect(s.z.abs(), lessThanOrEqualTo(small.depthM / 2));
      }
    });

    test('in a small room they still fit inside it', () {
      const den = RoomDesign(name: 'Den', width: 10, depth: 10);
      var b = RoomBattle.standard(den);
      for (
        var s = b.nextSpotOf(den, BattleSide.vehicles);
        s != null;
        s = b.nextSpotOf(den, BattleSide.vehicles)
      ) {
        b = b.withSpots(BattleSide.vehicles, [...b.vehicles, s]);
      }
      expect(b.vehicles, hasLength(4));
      for (final s in b.vehicles) {
        expect(s.x.abs(), lessThan(den.widthM / 2));
        expect(s.z.abs(), lessThan(den.depthM / 2));
      }
    });
  });
}
