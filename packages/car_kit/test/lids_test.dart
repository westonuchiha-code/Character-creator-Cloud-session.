// What rides on the parts that open, and the car's measured box, on
// every body:
//  - a rear wing stands on a lid (a hatch, a boot lid, the cover over a
//    rear engine) or on the fixed body behind one; on a lid it is that
//    lid's part and lifts with it, on the model and in the exported .glb;
//  - the pop-up headlights' lids are the 'lamps' part's and lift clear
//    of the lamps, on the model and in the .glb;
//  - `CarModel.bounds` is the box round what is really built (no door
//    mirrors, nothing bolted on), on every body and with every front
//    bumper.
import 'dart:math' as math;

import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart' show glbJson;
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

CarDesign _car(String body, [Map<String, String> parts = const {}]) =>
    CarKit.repair(CarDesign(parts: {'body': body, ...parts}));

/// [p]'s reach along the car (min x, max x) and its top.
(double, double, double) _reach(CarPiece p) {
  final b = p.mesh.bounds;
  return (b[0] + p.position.x, b[3] + p.position.x, b[4] + p.position.y);
}

/// Each node's parent's name in [glb].
Map<String, String?> _parents(List<Map> nodes) {
  final out = <String, String?>{
    for (final n in nodes) n['name'] as String: null,
  };
  for (final n in nodes) {
    // (Only the parts that open: the rest hang from the car itself.)
    if ((n['extras'] as Map?)?['opens'] != true) continue;
    for (final c in (n['children'] as List?) ?? const []) {
      out[nodes[c as int]['name'] as String] = n['name'] as String;
    }
  }
  return out;
}

/// The wings each body takes.
List<String> _wings(CarBody b) => [
  for (final o in CarKit.slot('wing')!.options)
    if (o.id != 'none' && CarKit.fitProblem(o, b) == null) o.id,
];

void main() {
  group('a rear wing rides on the lid it stands on', () {
    for (final b in carBodies) {
      test(b.id, () {
        for (final w in _wings(b)) {
          final why = '${b.id} $w';
          final m = buildCarModel(_car(b.id, {'wing': w}));
          final wing = m.pieces
              .where((p) => p.name.startsWith('rearWing') && p.stage == 0)
              .toList();
          expect(wing, isNotEmpty, reason: why);
          // The lid under it: the part that opens (not a door) whose
          // panels reach under the wing's feet.
          final legs = wing.firstWhere(
            (p) => p.name == 'rearWing.legs',
            orElse: () => wing.first,
          );
          final (w0, w1, _) = _reach(legs);
          String? under;
          for (final p in m.pieces) {
            final id = p.mover;
            if (id == null ||
                id.startsWith('door') ||
                p.glass ||
                p.stage != 0 ||
                p.name.startsWith('rearWing')) {
              continue;
            }
            final (l0, l1, _) = _reach(p);
            if (math.min(w1, l1) - math.max(w0, l0) > 0.02) under = id;
          }
          for (final p in wing) {
            expect(p.mover, under, reason: '$why ${p.name}');
          }
          // In the file: the wing's nodes hang from that part's node.
          final nodes = (glbJson(exportCarGlb(m))!['nodes'] as List)
              .cast<Map>();
          final parents = _parents(nodes);
          for (final p in wing) {
            expect(parents[p.name], under, reason: '$why ${p.name} in .glb');
          }
        }
      });
    }

    test('which bodies: the lid or the fixed tail', () {
      String? mover(String body) =>
          buildCarModel(_car(body, {'wing': 'gtLow'})).pieces
              .firstWhere((p) => p.name == 'rearWing')
              .mover;
      // Hatches lift it.
      expect(mover('hotHatch'), 'hatch');
      expect(mover('keiVan'), 'hatch');
      expect(mover('tallWagon'), 'hatch');
      // A rear engine's lid lifts it.
      expect(mover('retroCoupe'), CarPose.engineCover);
      // A mid engine's cover is ahead of the tail the wing stands on.
      expect(mover('roadster'), isNull);
      expect(mover('gullwingCoupe'), isNull);
    });

    test('the Retro Coupe: lid open, the wing is up with it', () async {
      final c = await buildCar(_car('retroCoupe', {'wing': 'gtLow'}));
      double top(String name) {
        var y = -double.infinity;
        c.root.visit(Matrix4.identity(), (n, world) {
          if (n.name != name || n.mesh == null) return;
          final v = n.mesh!.positions;
          for (var i = 0; i < v.length; i += 3) {
            final p = world.transformed3(Vector3(v[i], v[i + 1], v[i + 2]));
            y = math.max(y, p.y);
          }
        });
        return y;
      }

      final shut = top('rearWing');
      c.pose = const CarPose({CarPose.engineCover: 1});
      expect(top('rearWing'), greaterThan(shut + 0.1));
      // The lid's own back edge has come up as far.
      expect(top('bootLid'), greaterThan(shut));
    });
  });

  group('pop-up headlights', () {
    for (final b in carBodies) {
      test('${b.id}: the lids are the lamps part\'s, and lift clear', () async {
        final o = CarKit.slot('headlights')!.options
            .firstWhere((o) => o.id == 'popUp');
        expect(CarKit.fitProblem(o, b), isNull, reason: b.id);
        final m = buildCarModel(_car(b.id, {'headlights': 'popUp'}));
        final mv = m.movers.firstWhere((v) => v.id == lampLidsId);
        final lids = m.pieces
            .where((p) => p.name.startsWith('lid.head') && p.stage == 0)
            .toList();
        expect(lids, hasLength(4), reason: b.id);
        for (final p in lids) {
          expect(p.mover, lampLidsId, reason: p.name);
        }
        // Shut, a lid lies over the lamp; open, it has swung up about
        // its top edge, off the lamp's face: on the car as it is drawn,
        // its foot ends well above where it began, out ahead of the
        // nose.
        final c = await buildCar(_car(b.id, {'headlights': 'popUp'}));
        (double low, double front) lid() {
          var low = double.infinity, front = -double.infinity;
          c.root.visit(Matrix4.identity(), (n, world) {
            if (n.name != 'lid.head.right' || n.mesh == null) return;
            final v = n.mesh!.positions;
            for (var i = 0; i < v.length; i += 3) {
              final p = world.transformed3(Vector3(v[i], v[i + 1], v[i + 2]));
              low = math.min(low, p.y);
              front = math.max(front, p.x);
            }
          });
          return (low, front);
        }

        final (shutLow, shutFront) = lid();
        c.pose = const CarPose({lampLidsId: 1}, CarLights.night);
        final (openLow, openFront) = lid();
        expect(mv.pivot.y, greaterThan(shutLow + 0.03), reason: b.id);
        expect(openLow, greaterThan(shutLow + 0.03), reason: b.id);
        expect(openFront, greaterThan(shutFront + 0.02), reason: b.id);
        // In the file: a 'lamps' node that opens, the lids under it,
        // the lamps themselves not (they stay in the nose).
        final nodes = (glbJson(exportCarGlb(m))!['nodes'] as List).cast<Map>();
        final parents = _parents(nodes);
        final node = nodes.firstWhere((n) => n['name'] == lampLidsId);
        final ex = node['extras'] as Map;
        expect(ex['opens'], isTrue);
        expect(ex['openAngle'], closeTo(lampLidsOpen, 1e-6));
        for (final p in lids) {
          expect(parents[p.name], lampLidsId, reason: '${b.id} ${p.name}');
        }
        expect(parents['lens.head.right'], isNull, reason: b.id);
        expect(parents['lamp.head.right'], isNull, reason: b.id);
      });
    }
  });

  group('the measured box', () {
    /// The box round every triangle of [m]'s measured pieces.
    List<double> box(CarModel m) {
      final b = [
        double.infinity,
        double.infinity,
        double.infinity,
        -double.infinity,
        -double.infinity,
        -double.infinity,
      ];
      for (final p in m.pieces) {
        if (p.extra) continue;
        final v = p.mesh.positions;
        for (final i in p.mesh.indices) {
          for (var k = 0; k < 3; k++) {
            final q = v[i * 3 + k] + p.position[k];
            b[k] = math.min(b[k], q);
            b[k + 3] = math.max(b[k + 3], q);
          }
        }
      }
      return b;
    }

    for (final b in carBodies) {
      test('${b.id}: bounds are what is built, bumper to bumper', () {
        final m = buildCarModel(_car(b.id));
        final real = box(m), got = m.bounds;
        for (var k = 0; k < 6; k++) {
          expect(got[k], closeTo(real[k], 1e-6), reason: '${b.id} $k');
        }
        // Its ends are its bumpers' (the plate on the front one), not a
        // nominal length: nothing else reaches as far.
        double front(String name) => m.pieces
            .where((p) => p.name.startsWith(name) && p.stage == 0)
            .map((p) => _reach(p).$2)
            .reduce(math.max);
        double rear(String name) => m.pieces
            .where((p) => p.name.startsWith(name) && p.stage == 0)
            .map((p) => _reach(p).$1)
            .reduce(math.min);
        // (The number plate stands on the front bumper's face: the
        // car's end is whichever of the two is further out, exactly.)
        expect(
          got[3],
          closeTo(math.max(front('bumper.front'), front('plate.front')), 1e-6),
        );
        expect(got[0], closeTo(rear('bumper.rear'), 1e-6));
        expect(got[1], closeTo(0, 1e-6));
      });

      test('${b.id}: bounds follow the bumper fitted', () {
        final stock = buildCarModel(_car(b.id)).bounds[3];
        for (final o in CarKit.slot('bumperF')!.options) {
          if (CarKit.fitProblem(o, b) != null) continue;
          final m = buildCarModel(_car(b.id, {'bumperF': o.id}));
          final real = box(m), got = m.bounds;
          expect(got[3], closeTo(real[3], 1e-6), reason: '${b.id} ${o.id}');
          expect(got[3], greaterThanOrEqualTo(stock - 0.01), reason: o.id);
        }
      });
    }

    test('every body is the same class length; their heights differ', () {
      final ls = {
        for (final b in carBodies) b.id: buildCarModel(_car(b.id)).bounds,
      };
      for (final e in ls.entries) {
        final body = carBody(e.key)!;
        expect(e.value[3] - e.value[0], closeTo(body.length, 0.002));
        expect(e.value[4], closeTo(body.height, 0.2), reason: e.key);
      }
      expect(ls['microVan']![4], greaterThan(ls['roadster']![4] + 0.4));
    });
  });
}
