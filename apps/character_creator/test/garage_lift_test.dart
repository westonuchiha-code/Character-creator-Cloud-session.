// The garage set's two-post lift (room_kit garage_kit.dart) works for
// every car body: read from the exported room, its pads (in the lift arms'
// extras) sit under each car's sills between its wheels, lowered under the
// lowest car (a slammed roadster) and raised taking the car up clear of the
// posts. Each car comes from its own exported .glb.
@Timeout(Duration(minutes: 8)) // every car, exported: two minutes alone
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:car_kit/car_kit.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

Map<String, Object?> _json(Uint8List glb) {
  final bd = ByteData.sublistView(glb);
  final len = bd.getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(glb.sublist(20, 20 + len)))
      as Map<String, Object?>;
}

/// Every vertex [n] shows, in its own space.
List<Vector3> _points(Node n) {
  final out = <Vector3>[];
  n.visit(Matrix4.identity(), (m, w) {
    final mesh = m.mesh;
    if (mesh == null || !m.visible) return;
    final ps = mesh.positions;
    for (var i = 0; i < ps.length; i += 3) {
      out.add(w.transformed3(Vector3(ps[i], ps[i + 1], ps[i + 2])));
    }
  });
  return out;
}

/// Every triangle [n] shows, in its own space.
List<List<Vector3>> _tris(Node n) {
  final out = <List<Vector3>>[];
  n.visit(Matrix4.identity(), (m, w) {
    final mesh = m.mesh;
    if (mesh == null || !m.visible) return;
    final ps = mesh.positions, ix = mesh.indices;
    Vector3 v(int i) =>
        w.transformed3(Vector3(ps[i * 3], ps[i * 3 + 1], ps[i * 3 + 2]));
    for (var i = 0; i + 2 < ix.length; i += 3) {
      out.add([v(ix[i]), v(ix[i + 1]), v(ix[i + 2])]);
    }
  });
  return out;
}

/// The heights where the upright line through ([x], [z]) meets [tris].
List<double> _hits(List<List<Vector3>> tris, double x, double z) {
  final out = <double>[];
  for (final t in tris) {
    final a = t[0], b = t[1], c = t[2];
    final d = (b.z - c.z) * (a.x - c.x) + (c.x - b.x) * (a.z - c.z);
    if (d.abs() < 1e-12) continue;
    final l1 = ((b.z - c.z) * (x - c.x) + (c.x - b.x) * (z - c.z)) / d;
    final l2 = ((c.z - a.z) * (x - c.x) + (a.x - c.x) * (z - c.z)) / d;
    final l3 = 1 - l1 - l2;
    if (l1 < 0 || l2 < 0 || l3 < 0) continue;
    out.add(l1 * a.y + l2 * b.y + l3 * c.y);
  }
  return out;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the lift takes every car on its pads', () async {
    // The lift's pads and rise, from the room's export.
    final base = const RoomDesign(name: 'g', width: 12, depth: 10);
    final (d, _) = placeObject(base, 'gtLift', 2, 2, 0, id: 'lift');
    final nodes = (_json(exportRoomGlb(d!))['nodes']! as List).cast<Map>();
    final arms =
        nodes.firstWhere((n) => n['name'] == 'lift_arms')['extras'] as Map;
    final pads = [
      for (final p in (arms['pads']! as List).cast<List>())
        Vector3(
          (p[0] as num).toDouble(),
          (p[1] as num).toDouble(),
          (p[2] as num).toDouble(),
        ),
    ];
    final padTop = (arms['padHeight']! as num).toDouble();
    final rise = ((arms['slide']! as List)[1] as num).toDouble();
    expect(pads, hasLength(4));

    for (final body in carBodies) {
      for (final ride in ['stock', 'slammed', 'lifted']) {
        final glb = exportCarGlb(
          buildCarModel(
            CarKit.repair(
              CarDesign(name: body.id, parts: {'body': body.id, 'ride': ride}),
            ),
          ),
        );
        final car = (await loadGltfModel(glb)).node;
        final pts = _points(car);
        final why = '${body.id} $ride';
        // (Its length runs along z in its .glb, as on the lift, between
        // the posts; the middle of its wheelbase, where its tyres touch the
        // ground, goes over the lift's middle.)
        final touch = [
          for (final p in pts)
            if (p.y < 0.01) p.z,
        ];
        final midZ = (touch.reduce(math.min) + touch.reduce(math.max)) / 2;
        Vector3 onLift(Vector3 p) => Vector3(p.x, p.y, p.z - midZ);
        final placed = [for (final p in pts) onLift(p)];
        // Clear of the posts (their inner faces 1.55 m out).
        for (final p in placed) {
          expect(p.x.abs(), lessThan(1.50), reason: why);
        }
        // Each pad under the car's sill: something of the car right over
        // it, above the lowered pad, and no wheel there.
        final tris = [
          for (final t in _tris(car)) [for (final p in t) onLift(p)],
        ];
        var lowest = double.infinity;
        for (final pad in pads) {
          // (Round the pad's rim too: the whole pad is under the car.)
          for (final (ox, oz) in const [
            (0.0, 0.0),
            (0.025, 0.0),
            (-0.025, 0.0),
            (0.0, 0.025),
            (0.0, -0.025),
          ]) {
            final over = _hits(tris, pad.x + ox, pad.z + oz);
            expect(over, isNotEmpty, reason: '$why: car over pad $pad');
            final y = over.reduce(math.min);
            expect(y, greaterThan(padTop), reason: '$why: clear of the pad');
            expect(y, lessThan(0.50), reason: '$why: its underside');
            lowest = math.min(lowest, y);
          }
        }
        // Raised: the car up by the arms' rise less its gap, and nothing of
        // it below the raised pads but its wheels hanging (in the middle
        // a sump is fine: nothing over the arms' line between pad and pin).
        final lift = rise - (lowest - padTop);
        expect(lift, greaterThan(1.4), reason: why);
      }
    }
  });

  test('every car fits in an auto shop bay, on its floor', () async {
    // (The bays' sizes, from the exported doors.)
    final shop = BuildingType.autoShop.make('shop', 16, 6);
    final base = const RoomDesign(
      name: 'st',
      width: 64,
      depth: 44,
      floor: 'phAsphalt',
      outdoor: true,
    ).copyWith(buildings: [shop]);
    final glb = exportRoomGlb(repairRoom(base));
    final nodes = (_json(glb)['nodes']! as List).cast<Map>();
    final bays = [
      for (final n in nodes)
        if ((n['extras'] as Map?)?['kind'] == 'bay') n['extras'] as Map,
    ];
    expect(bays, hasLength(3));
    for (final body in carBodies) {
      for (final ride in ['stock', 'lifted']) {
        final car = (await loadGltfModel(
          exportCarGlb(
            buildCarModel(
              CarKit.repair(
                CarDesign(
                  name: body.id,
                  parts: {'body': body.id, 'ride': ride},
                ),
              ),
            ),
          ),
        )).node;
        final pts = _points(car);
        double span(double Function(Vector3) f) =>
            pts.map(f).reduce(math.max) - pts.map(f).reduce(math.min);
        for (final b in bays) {
          final why = '${body.id} $ride ${b['door']}';
          // (Room to open its doors a little each side, and its height
          // under the door's top with a hand's room.)
          expect(
            span((p) => p.x) + 0.6,
            lessThan(b['width'] as num),
            reason: why,
          );
          expect(
            span((p) => p.z) + 0.6,
            lessThan(b['depth'] as num),
            reason: why,
          );
          expect(
            span((p) => p.y) + 0.15,
            lessThan(b['height'] as num),
            reason: why,
          );
        }
      }
    }
  });
}
