// The bar, town square, bunker, shop and hall, inn, workshop and
// clinic pieces (tavern_props.dart, town_square_props.dart,
// bunker_props.dart, hall_props.dart, inn_props.dart,
// workshop_props.dart) and the ready-made rooms
// built from the owner's JRPG pictures (jrpg_rooms.dart): every piece
// is in the catalogue inside its footprint with its colourways and goes
// into the room's .glb in each of them, read back; what lights is a
// light there; every room loads with the samples and exports whole,
// its pieces and its marked spots in the file.
import 'dart:convert';
import 'dart:typed_data';

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

int _triangles(Node n) {
  var t = n.mesh?.triangleCount ?? 0;
  for (final c in n.children) {
    t += _triangles(c);
  }
  return t;
}

Node? _find(Node n, bool Function(Node) test) {
  if (test(n)) return n;
  for (final c in n.children) {
    if (_find(c, test) case final hit?) return hit;
  }
  return null;
}

final _pieces = [
  ...tavernObjects,
  ...townSquareObjects,
  ...bunkerObjects,
  ...hallObjects,
  ...innObjects,
  ...workshopObjects,
  ...shoreObjects,
  ...graveObjects,
  ...railObjects,
  ...labObjects,
];

// (The group each piece is offered in.)
const _groups = {
  'hlFruitCrate': 'Shop',
  'hlMapBoard': 'Shop',
  'hlRunner': 'Floor',
  'hlThrone': 'Seats',
  'hlFlowerGate': 'Adventure',
  'hlUrn': 'Adventure',
  'wkClinicBed': 'Clinic',
  'wkMedCabinet': 'Clinic',
  'wkCurtain': 'Clinic',
};

void main() {
  test(
    'every piece is in the catalogue, in its footprint, with colourways',
    () {
      expect(tavernObjects.length, 5);
      expect(townSquareObjects.length, 7);
      expect(bunkerObjects.length, 8);
      expect(hallObjects.length, 6);
      expect(innObjects.length, 6);
      expect(workshopObjects.length, 8);
      expect(shoreObjects.length, 4);
      expect(graveObjects.length, 4);
      expect(railObjects.length, 5);
      expect(labObjects.length, 6);
      // (No id is used twice in the whole catalogue.)
      final ids = <String>{};
      for (final t in roomObjects) {
        expect(ids.add(t.id), isTrue, reason: t.id);
      }
      for (final t in _pieces) {
        expect(roomObjectType(t.id), same(t), reason: t.id);
        expect(
          t.group,
          _groups[t.id] ??
              (tavernObjects.contains(t)
                  ? 'Bar'
                  : townSquareObjects.contains(t)
                  ? 'Town square'
                  : bunkerObjects.contains(t)
                  ? 'Bunker'
                  : innObjects.contains(t)
                  ? 'Inn'
                  : shoreObjects.contains(t)
                  ? 'Shore'
                  : graveObjects.contains(t)
                  ? 'Graveyard'
                  : railObjects.contains(t)
                  ? 'Railway'
                  : labObjects.contains(t)
                  ? 'Laboratory'
                  : 'Workshop'),
          reason: t.id,
        );
        final parts = t.shape().parts;
        expect(parts, isNotEmpty, reason: t.id);
        final tex = {for (final p in parts) p.tex};
        expect(
          tex.every((x) => x == null || roomTexture(x) != null),
          isTrue,
          reason: '${t.id} $tex',
        );
        for (final p in parts) {
          final m = p.mesh.positions;
          for (var i = 0; i < m.length; i += 3) {
            expect(
              m[i].abs(),
              lessThanOrEqualTo(t.w * 0.25 + 0.06),
              reason: t.id,
            );
            expect(
              m[i + 2].abs(),
              lessThanOrEqualTo(t.d * 0.25 + 0.06),
              reason: t.id,
            );
            expect(
              m[i + 1],
              inInclusiveRange(-1e-6, t.height + 0.02),
              reason: t.id,
            );
          }
        }
        expect(colourwaysOf(t).length, 5, reason: t.id);
        expect(colourSlotsOf(t), isNotEmpty, reason: t.id);
      }
    },
  );

  test(
    'every piece, in every colourway, goes into the .glb',
    timeout: const Timeout(Duration(minutes: 5)),
    () async {
      for (final t in _pieces) {
        for (final w in colourwaysOf(t)) {
          final d = RoomDesign(
            name: 'Hall',
            width: 16,
            depth: 16,
            objects: [
              PlacedObject(
                id: 'piece',
                type: t.id,
                x: 5,
                z: 5,
                colourway: w.id == originalColourway.id ? null : w.id,
              ),
            ],
          );
          final root = (await loadGltfModel(exportRoomGlb(d))).node;
          final node = _find(root, (n) => n.name.contains('piece'));
          expect(node, isNotNull, reason: '${t.id} ${w.id}');
          expect(_triangles(node!), greaterThan(7), reason: '${t.id} ${w.id}');
        }
      }
    },
  );

  test('what lights is a light in the .glb, and bottles stand on tables', () {
    for (final type in [
      'tvMusicBox',
      'tsTwinLamp',
      'bkTube',
      'bkFloorLight',
      'bkSignal',
      'hlFlowerGate',
      'gvGlowFlowers',
      'wkFuelPump',
      'rwEngine',
      'rwStation',
      for (final t in labObjects) t.id,
    ]) {
      final j = glbJson(
        exportRoomGlb(
          RoomDesign(
            name: 'Hall',
            width: 20,
            depth: 20,
            objects: [
              PlacedObject(
                id: 'p',
                type: type,
                x: 4,
                z: 4,
                state: const {'on': true},
              ),
            ],
          ),
        ),
      );
      final node = [
        for (final n in (j['nodes']! as List).cast<Map<String, Object?>>())
          if (n['name'] == 'obj_p') n,
      ].last;
      final extras = (node['extras']! as Map).cast<String, Object?>();
      expect(extras['states'], ['off', 'on', 'broken'], reason: type);
      expect((extras['logic']! as Map)['light'], isNotNull, reason: type);
    }
    // (A huddle of bottles goes on a counter, a drum, a crate table and
    // a barrel: on its top, not the floor.)
    for (final (table, top) in const [
      ('tvCounter', 1.08),
      ('wcDrum', 0.89),
      ('wcDrumTable', 0.94),
      ('wcCrateTable', 0.6),
      ('vgBarrel', 0.9),
    ]) {
      final (d, _) = placeObject(
        const RoomDesign(name: 'Hall', width: 12, depth: 12),
        table,
        4,
        4,
        0,
      );
      final (d2, problem) = placeObject(d!, 'tvBottles', 4, 4, 0);
      expect(problem, isNull, reason: table);
      expect(d2!.objects.last.on, d.objects.last.id, reason: table);
      expect(roomObjectType(table)!.tags.surfaceTop, top, reason: table);
    }
  });

  test(
    'every room loads with the samples and exports whole, its marks in it',
    timeout: const Timeout(Duration(minutes: 5)),
    () async {
      expect(jrpgRooms, isNotEmpty);
      for (final d in jrpgRooms) {
        expect(roomSamples, contains(d), reason: d.name);
        // (Full: things all over the floor, not a few along the walls.)
        expect(d.objects.length, greaterThan(25), reason: d.name);
        expect(d.marks.any((m) => m.kind == MarkKind.start), isTrue);
        expect(d.marks.any((m) => m.kind == MarkKind.exit), isTrue);
        expect(d.marks.any((m) => m.kind == MarkKind.npc), isTrue);
        // (It saves and loads as itself.)
        expect(
          RoomDesign.fromJson(d.toJson())!.toJson(),
          d.toJson(),
          reason: d.name,
        );
        final bytes = exportRoomGlb(d);
        final j = glbJson(bytes);
        final names = {
          for (final n in (j['nodes']! as List).cast<Map<String, Object?>>())
            n['name'],
        };
        for (final o in d.objects) {
          expect(names, contains('obj_${o.id}'), reason: '${d.name} ${o.type}');
        }
        for (final n in markNames(d.marks)) {
          expect(names, contains('mark_$n'), reason: '${d.name} $n');
        }
        final root = (await loadGltfModel(bytes)).node;
        expect(_triangles(root), greaterThan(1000), reason: d.name);
        // (Loading it changes nothing: every mark is clear of the walls.)
        expect(repairRoom(d), d, reason: d.name);
      }
    },
  );

  test('wagons stand over the track, their wheels on its rails', () {
    final top = [
      for (final p in roomObjectType('bkTrack')!.shape().parts)
        for (var i = 1; i < p.mesh.positions.length; i += 3)
          p.mesh.positions[i],
    ].reduce((a, b) => a > b ? a : b);
    for (final t in railObjects) {
      if (t.id == 'rwStation') continue;
      final low = [
        for (final p in t.shape().parts)
          for (var i = 1; i < p.mesh.positions.length; i += 3)
            p.mesh.positions[i],
      ].reduce((a, b) => a < b ? a : b);
      // (On the rails; the wheels' flanges a little below their tops.)
      expect(low, inInclusiveRange(top - 0.035, top + 0.01), reason: t.id);
      var d = const RoomDesign(name: 'Line', width: 20, depth: 20);
      for (var z = 0; z < 16; z += 4) {
        d = placeObject(d, 'bkTrack', 4, z, 0).$1!;
      }
      final (over, why) = placeObject(d, t.id, 4, 2, 0);
      expect(why, isNull, reason: t.id);
      final names = {
        for (final n
            in (glbJson(exportRoomGlb(over!))['nodes']! as List)
                .cast<Map<String, Object?>>())
          n['name'],
      };
      expect(names, contains('obj_${over.objects.last.id}'));
    }
  });

  test("the chamber's floor, the walkway and the ramp's top are level", () {
    double at(String id, bool Function(double x, double z) where) => [
      for (final p in roomObjectType(id)!.shape().parts)
        if (p.group != 'glow')
          for (var i = 0; i < p.mesh.positions.length; i += 3)
            if (where(p.mesh.positions[i], p.mesh.positions[i + 2]))
              p.mesh.positions[i + 1],
    ].reduce((a, b) => a > b ? a : b);
    expect(at('lbWalkway', (_, _) => true), closeTo(0.45, 1e-6));
    expect(at('lbRamp', (_, z) => z < -0.99), closeTo(0.45, 1e-6));
    expect(at('lbRamp', (_, z) => z > 0.99), lessThan(0.04));
    expect(roomObjectType('lbWalkway')!.tags.surfaceTop, 0.45);
    // (The lab names its lighting look, in its .glb too.)
    expect(labRoom.lighting, 'sciFiBlue');
    final j = glbJson(exportRoomGlb(labRoom));
    expect(jsonEncode(j), contains('"lighting":"sciFiBlue"'));
  });

  test('every outdoor place has a far backdrop, the dry ones desert '
      'rocks', () {
    for (final d in jrpgRooms) {
      if (!d.outdoor) continue;
      expect(d.backdrop, isNot(AreaBackdrop.none), reason: d.name);
    }
    for (final d in [railYardArea, desertRuinsArea]) {
      expect(d.backdrop, AreaBackdrop.mesas);
      expect(
        jsonEncode(glbJson(exportRoomGlb(d))),
        contains('"backdrop":"mesas"'),
      );
    }
  });

  test("the yard's and the dock's sheds are in their .glb", () {
    for (final (name, ids) in const [
      ('Loading yard', ['workshop', 'shed']),
      ('Dockside', ['shed1', 'shed2']),
    ]) {
      final d = jrpgRooms.singleWhere((d) => d.name == name);
      expect([for (final b in d.buildings) b.id], ids);
      final names = [
        for (final n
            in (glbJson(exportRoomGlb(d))['nodes']! as List)
                .cast<Map<String, Object?>>())
          '${n['name']}',
      ];
      for (final id in ids) {
        expect(names.any((n) => n.contains(id)), isTrue, reason: '$name $id');
      }
    }
  });

  test("a windmill's sails are a moving part in the .glb", () {
    final t = roomObjectType('shWindmill')!;
    final (d, why) = placeObject(
      RoomDesign(name: 'One', width: t.w + 4, depth: t.d + 4, outdoor: true),
      t.id,
      2,
      2,
      0,
    );
    expect(why, isNull);
    final glb = exportRoomGlb(d!, look: FacetLook.clean);
    final len = ByteData.sublistView(glb).getUint32(12, Endian.little);
    final json = jsonDecode(
      utf8.decode(glb.sublist(20, 20 + len)),
    ) as Map<String, Object?>;
    final nodes = (json['nodes']! as List).cast<Map<String, Object?>>();
    final e =
        nodes.firstWhere(
              (n) => (n['extras'] as Map?)?['object'] == t.id,
            )['extras']!
            as Map;
    final part = (e['rideParts']! as List).cast<Map>().single;
    expect(part['part'], 'sails');
    expect(part['axis'], [0, 0, 1]);
    expect(part['rpm'], 8);
    // (The sails' own node, with their mesh.)
    expect(
      nodes.where((n) => (n['extras'] as Map?)?['part'] == 'sails'),
      isNotEmpty,
    );
  });

  test('the palace floor is a finish of its own, in the hall and its .glb', () {
    final f = roomFinishes.firstWhere((f) => f.id == 'palaceChecker');
    expect(f.uses, {FinishUse.floor});
    expect(f.bends, isFalse);
    expect(palaceHallRoom.floor, f.id);
    final glb = exportRoomGlb(palaceHallRoom, look: FacetLook.clean);
    final len = ByteData.sublistView(glb).getUint32(12, Endian.little);
    final json = jsonDecode(
      utf8.decode(glb.sublist(20, 20 + len)),
    ) as Map<String, Object?>;
    expect(jsonEncode(json), contains('palaceChecker'));
  });
}
