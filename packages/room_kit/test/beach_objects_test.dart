// The beach set (beach_props.dart, beach_shore.dart and the palms in
// nature_objects.dart; master list step 10b): each is in the catalogue
// and builds in every colourway, stands on y = 0 at its height (a towel
// or blanket a hair over it, a jetty's piles down into the water), its
// foot inside its footprint and the rest inside its crown, every picture
// exists, they stay small; and placed in a cove (on the sand and at the
// water's edge, the jetties out over the water and the boat on it) and on
// the lakeside town's slope, they go into the .glb, which is loaded back:
// each object's node is there with its id and colourway, standing on the
// ground (or afloat on the water) where it was put, a towel laid along
// the ground under it. The cove's water keeps its sand, wet band, foam
// and flat shore in the file too.
import 'dart:math' as math;

import 'package:engine3d/engine3d.dart' show Matrix4, Node, Vector3, loadGltf;
import 'package:engine3d/flush_check.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

/// The beach set: the beach objects and the new palms.
final _set = [
  ...beachObjects,
  for (final id in const ['ntPalmTall', 'ntPalmLean', 'ntPalmTwin'])
    roomObjectType(id)!,
];

/// [n]'s node called [name] (null: none).
Node? _find(Node n, String name) {
  if (n.name == name) return n;
  for (final c in n.children) {
    if (_find(c, name) case final f?) return f;
  }
  return null;
}

/// A cove: 30 × 30 m of white sand running down to a lake made a beach
/// (a flat shore 5 m wide, a wet band and surf foam).
RoomDesign _cove() {
  var d = const RoomDesign(
    name: 'Cove',
    width: 60,
    depth: 60,
    floor: 'phSandWhite',
    outdoor: true,
  );
  d = d.copyWith(terrain: () => RoomTerrain.flat(d));
  return repairRoom(
    d.copyWith(
      waters: const [
        RoomWater(
          id: 'sea',
          points: [(30, 46)],
          width: 26,
          length: 12,
          depth: 1.6,
          shore: 'phSandWhite',
          beach: 5,
          wet: 1,
          foam: true,
          flat: true,
          colour: 0xFF2EA6B4,
        ),
      ],
    ),
  );
}

/// Whether [t] at footprint [cells] of [d] is on [ground]: the cove's
/// sand (clear of the water); the water's edge (afloat: a boat all on
/// the water, a jetty from the sand out over it; the rest with its water
/// side on the wet band); the town's slope (rising 6 cm or more across
/// it, off the street, away from the water).
bool _isGround(
  RoomDesign d,
  RoomObjectType t,
  Set<(int, int)> cells,
  String ground,
) {
  final edges = [
    for (final (cx, cz) in cells)
      () {
        final (x, z) = d.cellCentre(cx, cz);
        return waterEdge(d, x, z).$1;
      }(),
  ];
  final lo = edges.reduce(math.min), hi = edges.reduce(math.max);
  switch (ground) {
    case 'sand':
      return lo > 0.6;
    case 'edge':
      if (t.tags.afloat == null) return lo > 0.05 && lo < 0.8;
      return t.d > 6 ? hi > 0.4 && lo < -2.0 : hi < -0.4;
    default:
      final net = streetNetOf(d);
      for (final (cx, cz) in cells) {
        final (x, z) = d.cellCentre(cx, cz);
        if (net.outer(x, z) < 1.5) return false;
      }
      if (lo < 2) return false;
      final (glo, ghi) = groundSpan(d, cells);
      return ghi - glo > 0.06;
  }
}

/// [d] with [types] placed on [ground] (any turn at the water's edge),
/// each in its second colourway. Returns the area and each object's id
/// (null: no room for it, allowed only where [mayMiss] says).
(RoomDesign, List<String?>) _placed(
  RoomDesign d,
  List<RoomObjectType> types,
  String ground,
) {
  final ids = <String?>[];
  for (final t in types) {
    final id = 'bc_${t.id}';
    var done = false;
    for (final turn in ground == 'edge' ? const [0, 1, 2, 3] : const [0]) {
      for (var z = 2; z < d.depth - 2 && !done; z++) {
        for (var x = 2; x < d.width - 2 && !done; x++) {
          if (!_isGround(d, t, footprintCells(t, x, z, turn), ground)) {
            continue;
          }
          final (next, _) = placeObject(d, t.id, x, z, turn, id: id);
          if (next == null) continue;
          final way = colourwaysOf(t)[1].id;
          d = next.withObject(next.object(id)!.copyWith(colourway: () => way));
          done = true;
        }
      }
    }
    ids.add(done ? id : null);
  }
  return (d, ids);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('each is in the catalogue and builds in every colourway', () {
    expect(beachObjects, hasLength(20));
    for (final t in _set) {
      expect(roomObjectType(t.id), same(t));
      expect(t.group, t.id.startsWith('nt') ? 'Trees' : 'Beach');
      final ways = colourwaysOf(t);
      expect(ways.length, 5, reason: t.id);
      // (The palms keep the trees' colourways: at most one muted.)
      expect(
        ways.where((w) => w.muted).length,
        t.id.startsWith('nt') ? lessThanOrEqualTo(1) : 1,
        reason: t.id,
      );
      final slots = colourSlotsOf(t).map((s) => s.name).toSet();
      for (final w in ways.skip(1)) {
        expect(slots.containsAll(w.colours.keys), isTrue, reason: t.id);
        expect(objectNode(t, colourway: w.id).children, isNotEmpty);
      }
    }
  });

  test('each stands on y = 0 at its height, in its footprint and crown', () {
    for (final t in beachObjects) {
      final b = visibleBounds(objectNode(t))!;
      if (t.id == 'bcJetty' || t.id == 'bcJettyEnd') {
        // (Its piles run down into the water and the bed.)
        expect(b[1], closeTo(-jettyPiles, 0.002), reason: t.id);
      } else if (t.cover) {
        // (A towel or a blanket: a hair over the ground it lies along.)
        expect(b[1], inInclusiveRange(0, 0.015), reason: t.id);
      } else {
        expect(b[1], closeTo(0, 0.002), reason: '${t.id} rests on y = 0');
      }
      expect(b[4], closeTo(t.height, 0.02), reason: '${t.id} height');
      final c = t.crown;
      final hw = t.w * 0.25, hd = t.d * 0.25;
      expect(b[0], greaterThanOrEqualTo(math.min(-hw, c?.x0 ?? 0) - 1e-3));
      expect(b[3], lessThanOrEqualTo(math.max(hw, c?.x1 ?? 0) + 1e-3));
      expect(b[2], greaterThanOrEqualTo(math.min(-hd, c?.z0 ?? 0) - 1e-3));
      expect(b[5], lessThanOrEqualTo(math.max(hd, c?.z1 ?? 0) + 1e-3));
      for (final p in t.shape().parts) {
        final pos = p.mesh.positions;
        for (var i = 0; i < pos.length; i += 3) {
          final v = p.transform.transform3(
            Vector3(pos[i], pos[i + 1], pos[i + 2]),
          );
          if (c != null && v.y >= c.from) continue;
          expect(v.x.abs(), lessThanOrEqualTo(hw + 1e-3), reason: t.id);
          expect(v.z.abs(), lessThanOrEqualTo(hd + 1e-3), reason: t.id);
        }
      }
    }
  });

  test('every picture exists; they stay small', () {
    int tris(Node n) =>
        (n.mesh?.triangleCount ?? 0) +
        n.children.fold(0, (a, c) => a + tris(c));
    for (final t in _set) {
      for (final p in t.shape().parts) {
        if (p.tex case final tex?) {
          expect(roomTexture(tex), isNotNull, reason: '${t.id} $tex');
        }
      }
      // (Counted as built and exported: its blocks cut where they meet.)
      final n = tris(objectNode(t));
      expect(n, lessThan(t.id.startsWith('nt') ? 201 : 3000), reason: '$n');
    }
  });

  test("the cove's water in the .glb: sand, wet band, foam, flat", () {
    final d = _cove();
    final w = d.waters.single;
    expect(RoomWater.fromJson(w.toJson()), w);
    final json = glbJson(exportRoomGlb(d));
    final nodes = (json['nodes']! as List).cast<Map<String, Object?>>();
    final byName = {for (final n in nodes) n['name']: n};
    final water = (byName['water_sea']!['extras']! as Map)['water']! as Map;
    expect(water['shore'], 'phSandWhite');
    expect(water['wet'], 1);
    expect(water['foam'], isTrue);
    expect(water['flat'], isTrue);
    expect((byName['foam_sea']!['extras']! as Map)['foam'], 'sea');
    final images = [
      for (final m in (json['materials']! as List).cast<Map>()) m['name'],
    ];
    expect(images.any((n) => '$n'.startsWith('foam:')), isTrue);
    // (A flat beach: level enough to set things on, out to its width.)
    final ws = waterShapesOf(d).single;
    for (var o = 0.5; o < 5; o += 0.5) {
      final (x, z) = (0.0, 8.25 - 6 - o);
      if ((ws.at(x, z).$1 - o).abs() > 0.6) continue;
      final rise = groundHeight(d, x, z) - ws.levelAt(x, z);
      expect(rise, lessThan(RoomWater.flatRise * o + 0.1), reason: '$o m');
    }
  });

  for (final (ground, mk) in [
    ('sand', _cove),
    ('edge', _cove),
    ('slope', () => townEdgeSample),
  ]) {
    test('on the $ground: the .glb, loaded back', () async {
      // (Afloat things on the water's edge only; the lifeguard tower, the
      // volleyball net and the jetties need more room than the town's
      // slope has.)
      final types = [
        for (final t in _set)
          if (ground != 'slope' || (t.tags.afloat == null && t.w * t.d < 30)) t,
      ];
      final (d, ids) = _placed(mk(), types, ground);
      for (final (i, t) in types.indexed) {
        expect(ids[i], isNotNull, reason: '${t.id} fits on the $ground');
      }
      final glb = exportRoomGlb(d);
      final json = glbJson(glb);
      final nodes = (json['nodes']! as List).cast<Map<String, Object?>>();
      final byName = {for (final n in nodes) n['name']: n};
      final root = await loadGltf(glb);
      final world = <Node, Matrix4>{};
      root.visit(Matrix4.identity(), (n, m) => world[n] = m.clone());
      for (final (i, t) in types.indexed) {
        final id = ids[i]!;
        final e = byName['obj_$id']!['extras']! as Map;
        expect(e['object'], t.id);
        expect(e['colourway'], colourwaysOf(t)[1].id, reason: id);
        final o = d.object(id)!;
        final cells = objectCells(o);
        final live = _find(root, 'obj_$id');
        expect(live, isNotNull, reason: '$id in the loaded file');
        final (_, y, _, _) = objectPlacement(d, o);
        if (t.tags.afloat case final draft?) {
          // Afloat: on the water's surface less its draft where it is
          // over the water, on the ground where that is higher.
          expect((e['logic']! as Map)['afloat'], {'draft': draft}, reason: id);
          expect(y, closeTo(footingUnder(d, t, cells), 0.01), reason: id);
          if (ground == 'edge') {
            final s = waterUnder(d, cells)!;
            expect(y, greaterThanOrEqualTo(s - draft - 0.01), reason: id);
          }
        } else if (!t.cover) {
          final (lo, _) = groundSpan(d, cells);
          expect(y, closeTo(lo, 0.01), reason: '$id stands on the ground');
          final b = visibleBounds(live!)!;
          expect(b[1], closeTo(y, 0.01), reason: id);
          // (As tall as it is built: the beach objects their height,
          // above; a palm its trunk and crown.)
          final own = visibleBounds(objectNode(t))!;
          expect(b[4] - b[1], closeTo(own[4] - own[1], 0.02), reason: id);
        } else {
          // A covering laid along the ground: every corner of it a hair
          // over the ground under it.
          var n = 0;
          void each(Node m) {
            final mesh = m.mesh;
            if (mesh != null) {
              final p = mesh.positions;
              for (var k = 0; k < p.length; k += 3) {
                final v = world[m]!.transform3(
                  Vector3(p[k], p[k + 1], p[k + 2]),
                );
                final over = v.y - groundHeight(d, v.x, v.z);
                expect(over, inInclusiveRange(-0.02, 0.2), reason: id);
                n++;
              }
            }
            m.children.forEach(each);
          }

          each(live!);
          expect(n, greaterThan(0), reason: id);
        }
      }
    });
  }
}
