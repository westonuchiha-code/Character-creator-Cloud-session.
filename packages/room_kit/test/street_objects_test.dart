// The street objects (street_objects.dart, master list step 10): each is
// in the catalogue and builds in every colourway, stands on y = 0 at its
// height, its foot inside its footprint and the rest inside its crown,
// every picture exists, they stay small; and placed in the lakeside edge
// of town (on the pavement, on flat ground and on a slope) they go into
// the .glb, which is loaded back: each object's node is there with its
// id, colourway and light, standing on the ground it was put on.
import 'dart:math' as math;

import 'package:engine3d/engine3d.dart' show Node, Vector3, loadGltf;
import 'package:engine3d/flush_check.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

/// Lowest y of [n]'s drawn triangles, in [n]'s parent's space.
double _bottom(Node n) => visibleBounds(n)![1];

/// [n]'s node called [name] (null: none).
Node? _find(Node n, String name) {
  if (n.name == name) return n;
  for (final c in n.children) {
    if (_find(c, name) case final f?) return f;
  }
  return null;
}

/// The kinds of ground in the town-edge sample a street object is tried
/// on: the street's front pavement (facing the road), level grass, and
/// a slope.
const _grounds = ['pavement', 'flat', 'slope'];

/// Whether the footprint [cells] of [d] are [ground]: on the front
/// pavement (between the kerb and the pavement's back edge, south of the
/// road); level (the ground under it within 3 cm) off the street and
/// out of the water; or sloping (rising 6 cm or more across it).
bool _isGround(RoomDesign d, Set<(int, int)> cells, String ground) {
  final net = streetNetOf(d);
  for (final (cx, cz) in cells) {
    final (x, z) = d.cellCentre(cx, cz);
    if (ground == 'pavement') {
      if (z < 8 || net.road(x, z) < 0.2 || net.outer(x, z) > -0.2) {
        return false;
      }
    } else if (net.outer(x, z) < 1.5 || waterEdge(d, x, z).$1 < 1) {
      return false;
    }
  }
  if (ground == 'pavement') return true;
  final (lo, hi) = groundSpan(d, cells);
  return ground == 'flat' ? hi - lo < 0.03 : hi - lo > 0.06;
}

/// The lakeside edge of town with [types] placed on [ground] (see
/// [_isGround]; on the pavement turned to face the road, so an arm
/// reaches over it), each in its second colourway. Returns the area and
/// each object's id.
(RoomDesign, List<String>) _placed(List<RoomObjectType> types, String ground) {
  var d = townEdgeSample;
  final ids = <String>[];
  final turn = ground == 'pavement' ? 2 : 0;
  for (final t in types) {
    final id = 'st_${t.id}';
    var done = false;
    for (var z = 50; z < d.depth - 4 && !done; z++) {
      for (var x = 4; x < d.width - 6 && !done; x++) {
        if (!_isGround(d, footprintCells(t, x, z, turn), ground)) continue;
        final (next, _) = placeObject(d, t.id, x, z, turn, id: id);
        if (next == null) continue;
        final way = colourwaysOf(t)[1].id;
        d = next.withObject(next.object(id)!.copyWith(colourway: () => way));
        ids.add(id);
        done = true;
      }
    }
    expect(done, isTrue, reason: '${t.id} fits on the $ground');
  }
  return (d, ids);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('each is in the catalogue and builds in every colourway', () {
    expect(streetObjects, isNotEmpty);
    for (final t in streetObjects) {
      expect(roomObjectType(t.id), same(t));
      expect(t.group, 'Street');
      final ways = colourwaysOf(t);
      expect(ways.length, 5, reason: t.id);
      expect(ways.where((w) => w.muted), hasLength(1), reason: t.id);
      final slots = colourSlotsOf(t).map((s) => s.name).toSet();
      for (final w in ways.skip(1)) {
        expect(slots.containsAll(w.colours.keys), isTrue, reason: t.id);
        expect(objectNode(t, colourway: w.id).children, isNotEmpty);
      }
    }
  });

  test('each stands on y = 0 at its height, in its footprint and crown', () {
    for (final t in streetObjects) {
      final b = visibleBounds(objectNode(t))!;
      expect(b[1], closeTo(0, 0.002), reason: '${t.id} rests on y = 0');
      expect(b[4], closeTo(t.height, 0.02), reason: '${t.id} height');
      // (Inside the footprint, or the crown's reach above its height.)
      final c = t.crown;
      final hw = t.w * 0.25, hd = t.d * 0.25;
      expect(b[0], greaterThanOrEqualTo(math.min(-hw, c?.x0 ?? 0) - 1e-3));
      expect(b[3], lessThanOrEqualTo(math.max(hw, c?.x1 ?? 0) + 1e-3));
      expect(b[2], greaterThanOrEqualTo(math.min(-hd, c?.z0 ?? 0) - 1e-3));
      expect(b[5], lessThanOrEqualTo(math.max(hd, c?.z1 ?? 0) + 1e-3));
      // Below the crown's underside, everything is inside the footprint.
      final k = t.shape();
      for (final p in k.parts) {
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

  test('every picture exists', () {
    for (final t in streetObjects) {
      for (final p in t.shape().parts) {
        if (p.tex case final tex?) {
          expect(roomTexture(tex), isNotNull, reason: '${t.id} $tex');
        }
      }
    }
  });

  test('they stay small', () {
    for (final t in streetObjects) {
      var tris = 0;
      for (final p in t.shape().parts) {
        tris += p.mesh.triangleCount;
      }
      expect(tris, lessThan(3000), reason: '${t.id}: $tris');
    }
  });

  for (final ground in _grounds) {
    test('in the town edge on the $ground: the .glb, loaded back', () async {
      final (d, ids) = _placed(streetObjects, ground);
      final glb = exportRoomGlb(d);
      final json = glbJson(glb);
      final nodes = (json['nodes']! as List).cast<Map<String, Object?>>();
      final byName = {for (final n in nodes) n['name']: n};
      final root = await loadGltf(glb);
      for (final (i, t) in streetObjects.indexed) {
        final id = ids[i];
        final n = byName['obj_$id'];
        expect(n, isNotNull, reason: id);
        final e = n!['extras']! as Map;
        expect(e['object'], t.id);
        expect(e['colourway'], colourwaysOf(t)[1].id, reason: id);
        if (t.tags.light != null) {
          expect(e['tags'] as List, contains('light'), reason: '$id light');
          expect((e['logic']! as Map)['light'], isNotNull, reason: id);
          expect(byName['${id}_glow'], isNotNull, reason: '$id glow');
        }
        // Loaded back: it stands on the ground where it was put (its
        // lowest point on the ground under its footprint, never in the
        // air), and is as tall as it should be.
        final o = d.object(id)!;
        final live = _find(root, 'obj_$id');
        expect(live, isNotNull, reason: '$id in the loaded file');
        final (_, y, _, _) = objectPlacement(d, o);
        final b = visibleBounds(live!)!;
        expect(b[1], closeTo(y, 0.01), reason: '$id on the $ground');
        expect(b[4] - b[1], closeTo(t.height, 0.03), reason: id);
        final (lo, _) = groundSpan(d, objectCells(o));
        expect(y, closeTo(lo, 0.01), reason: '$id stands on the ground');
        expect(_bottom(live), closeTo(y, 0.01), reason: id);
      }
    });
  }
}
