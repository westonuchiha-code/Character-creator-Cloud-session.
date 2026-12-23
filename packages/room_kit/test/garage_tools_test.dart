// The garage set (garage_tools.dart, garage_kit.dart; master list 10j3):
// each is in the catalogue and builds in every colourway, stands on y = 0
// at its height inside its footprint (the pegboard on its wall), every
// picture exists, each draws its layers in order shut and open, the small
// ones are lighter in low detail with the same pictures; and furnished
// into a garage around a lift they go into the .glb, which is loaded back:
// each object's node with its colourway, its moving parts (a drawer, a
// lid, the lift's arms) with how they move.
import 'dart:convert';
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart' show Node, Vector3, loadGltf;
import 'package:engine3d/flush_check.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'flush_subjects.dart';

Node? _find(Node n, String name) {
  if (n.name == name) return n;
  for (final c in n.children) {
    if (_find(c, name) case final f?) return f;
  }
  return null;
}

Map<String, Object?> _json(Uint8List glb) {
  final bd = ByteData.sublistView(glb);
  final len = bd.getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(glb.sublist(20, 20 + len)))
      as Map<String, Object?>;
}

int _tris(RoomPart p) =>
    (p.mesh?.triangleCount ?? 0) + p.children.fold(0, (s, c) => s + _tris(c));

Set<String> _materials(RoomPart p) => {
  if (p.mesh != null && p.visible && p.mesh!.triangleCount > 0) p.material,
  for (final c in p.children) ..._materials(c),
};

/// A garage furnished with every one of the set (each in its second
/// colourway): the lift in the middle, the rest round the walls.
RoomDesign garageRoom() {
  var d = const RoomDesign(name: 'Garage', width: 24, depth: 20);
  final ids = <String>[];
  void put(String type, int x, int z, {int turn = 0}) {
    final id = 'g_$type';
    final t = roomObjectType(type)!;
    final (next, _) = placeObject(d, type, x, z, turn, id: id);
    expect(next, isNotNull, reason: '$type fits at $x, $z');
    final way = colourwaysOf(t)[1].id;
    d = next!.withObject(next.object(id)!.copyWith(colourway: () => way));
    ids.add(id);
  }

  put('gtLift', 8, 8);
  put('gtPegboard', 1, 0);
  put('gtBench', 1, 0);
  put('gtChest', 6, 0);
  put('gtTopBox', 6, 0);
  put('gtToolBox', 1, 0);
  put('gtSocketCase', 3, 1);
  put('gtCompressor', 10, 0);
  put('gtOilDrain', 13, 0);
  put('gtHoist', 19, 1);
  put('gtTyreChanger', 19, 14);
  put('gtFloorJack', 6, 14);
  put('gtJackStand', 4, 15);
  put('gtCreeper', 2, 14);
  put('gtChock', 16, 9);
  for (final (i, t) in const [
    'gtWrench',
    'gtRatchet',
    'gtScrewdriver',
    'gtHammer',
    'gtPliers',
  ].indexed) {
    put(t, i, 18);
  }
  return d;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('each is in the catalogue and builds in every colourway', () {
    expect(garageToolObjects, hasLength(20));
    for (final t in garageToolObjects) {
      expect(roomObjectType(t.id), same(t));
      expect(t.group, 'Garage tools');
      final ways = colourwaysOf(t);
      expect(ways.length, inInclusiveRange(4, 5), reason: t.id);
      final slots = colourSlotsOf(t).map((s) => s.name).toSet();
      for (final w in ways.skip(1)) {
        expect(slots.containsAll(w.colours.keys), isTrue, reason: t.id);
        expect(objectNode(t, colourway: w.id).children, isNotEmpty);
      }
    }
    // (The garage hangout's set is as it was, beside it.)
    for (final id in ['grLockers', 'grWorkbench', 'grSprayKit']) {
      expect(roomObjectType(id)!.group, isNot('Garage tools'));
    }
  });

  test('each stands at its height inside its footprint', () {
    for (final t in garageToolObjects) {
      final wall = t.mount == RoomMount.wall;
      final b = visibleBounds(objectNode(t))!;
      if (!wall) {
        expect(b[1], closeTo(0, 0.002), reason: '${t.id} rests on y = 0');
      }
      expect(b[4], closeTo(t.height, 0.02), reason: '${t.id} height');
      final hw = t.w * 0.25, hd = t.d * 0.25;
      for (final p in t.shape().parts) {
        final pos = p.mesh.positions;
        for (var i = 0; i < pos.length; i += 3) {
          final v = p.transform.transform3(
            Vector3(pos[i], pos[i + 1], pos[i + 2]),
          );
          expect(v.x.abs(), lessThanOrEqualTo(hw + 1e-3), reason: t.id);
          if (wall) {
            expect(v.z, inInclusiveRange(0.009, t.d * 0.5), reason: t.id);
          } else {
            expect(v.z.abs(), lessThanOrEqualTo(hd + 1e-3), reason: t.id);
          }
        }
      }
    }
  });

  test('every picture exists', () {
    for (final t in garageToolObjects) {
      for (final p in t.shape().parts) {
        if (p.tex case final tex?) {
          expect(roomTexture(tex), isNotNull, reason: '${t.id} $tex');
        }
      }
    }
  });

  test('each draws its layers in order, shut and open', () {
    final bad = <String>[];
    for (final s in objectSubjects()) {
      if (!s.name.startsWith('obj:gt')) continue;
      final r = checkSubject(s);
      // ignore: avoid_print
      print(r);
      if (r.per10k > 5 || r.coplanar * 1e4 > 0.5) bad.add('$r');
    }
    expect(bad, isEmpty);
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('the small ones are lighter in low detail, the same pictures', () {
    for (final t in garageToolObjects.where((t) => t.small)) {
      final full = objectPart(t), low = objectPart(t, low: true);
      expect(_tris(low), lessThanOrEqualTo(_tris(full)), reason: t.id);
      // (Those with round parts: fewer sides.)
      if (!const ['gtWrench', 'gtHammer', 'gtPliers'].contains(t.id)) {
        expect(_tris(low), lessThan(_tris(full)), reason: t.id);
      }
      expect(_materials(low), _materials(full), reason: t.id);
    }
  });

  test('a garage of them is in the .glb, read back', () async {
    final d = garageRoom();
    final glb = exportRoomGlb(d);
    final root = await loadGltf(glb);
    final nodes = (_json(glb)['nodes']! as List).cast<Map>();
    Map? extrasOf(String name) =>
        nodes.firstWhere((n) => n['name'] == name)['extras'] as Map?;
    for (final o in d.objects) {
      final n = _find(root, 'obj_${o.id}');
      expect(n, isNotNull, reason: o.id);
      final ex = extrasOf('obj_${o.id}')!;
      expect(ex['object'], o.type);
      expect(ex['colourway'], o.colourway);
      expect(visibleBounds(n!), isNotNull, reason: o.id);
    }
    // Moving parts: the chest's drawer slides, lids turn, the lift's arms
    // rise (a game moves them).
    final drawer = extrasOf('g_gtChest_drawer')!;
    expect(drawer['slide'], [0, 0, closeTo(0.36, 1e-6)]);
    for (final id in ['gtTopBox', 'gtToolBox', 'gtSocketCase']) {
      final lid = extrasOf('g_${id}_lid')!;
      expect(lid['axis'], [1, 0, 0], reason: id);
      expect((lid['openAngle']! as num).abs(), greaterThan(1.5), reason: id);
    }
    final arms = extrasOf('g_gtLift_arms')!;
    expect(arms['slide'], [0, closeTo(1.8, 1e-6), 0]);
    expect(arms['padHeight'], 0.075);
    expect(arms['pads'], hasLength(4));
  });
}
