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
          // (A show wing's legs are its own: rearWing.show.legs.)
          final legs = wing.firstWhere(
            (p) => p.name == 'rearWing.legs' || p.name == 'rearWing.show.legs',
            orElse: () => wing.first,
          );
          final (w0, w1, _) = _reach(legs);
          // (Side-hung doors swing out from under a wing: it stands on
          // the roof's back edge, as a pickup's does on its cab's, on
          // no part that opens.)
          final hatch = m.mounts.find(MountKind.hatch);
          final fixedRoof =
              b.id == 'keiTruck' ||
              (hatch is DoorMount && hatch.door == DoorKind.barn);
          String? under;
          for (final p in fixedRoof ? const <CarPiece>[] : m.pieces) {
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
      // On the roof's back edge (the cab's, on the pickup): fixed.
      expect(mover('keiTruck'), isNull);
      expect(mover('microVan'), isNull);
      expect(mover('kei4x4'), isNull);
    });

    test('every body takes every wing, on its roof where it has no lid', () {
      for (final b in carBodies) {
        expect(_wings(b), [
          for (final w in Wing.values)
            if (w != Wing.none) w.name,
        ], reason: b.id);
      }
      for (final id in ['keiTruck', 'microVan', 'kei4x4']) {
        final b = carBody(id)!;
        // (The blade wings on the roof's edge; the show wings stand on
        // their own feet, a bed's rails on the pickup: show_wings_test.)
        for (final w in [
          for (final w in _wings(b))
            if (!Wing.values.byName(w).show) w,
        ]) {
          final m = buildCarModel(_car(id, {'wing': w}));
          // The wing's seat: the roof's back edge (a strip of the roof
          // itself, where the roof is there: a roof may fall to its
          // back).
          final roof = m.mounts.find(MountKind.roof) as PanelMount;
          final deck = m.mounts.find(MountKind.deck) as PanelMount;
          final roofBack = roof.outline.map((p) => p.x).reduce(math.min);
          final roofFront = roof.outline.map((p) => p.x).reduce(math.max);
          // (Each of its points is on the roof's own skin, its crown
          // and its shoulders: a lip grown from it lies on the roof,
          // never through it.)
          final skin = m.pieces.firstWhere(
            (p) => p.name == 'roof' && p.stage == 0,
          );
          for (final p in deck.outline) {
            expect(
              p.y + m.lift,
              closeTo(_topOf(skin, p.x, p.z)!, 0.001),
              reason: '$id seat at $p',
            );
          }
          expect(deck.outline.any((p) => p.z.abs() < 1e-9), isTrue);
          final ys = deck.outline.map((p) => p.y);
          final seatLow = ys.reduce(math.min), roofTop = ys.reduce(math.max);
          for (final p in deck.outline) {
            expect(p.x, inInclusiveRange(roofBack - 1e-6, roofFront));
            expect(p.x, lessThan(roofBack + 0.14), reason: '$id $w');
          }
          expect(
            roofTop,
            lessThan(roof.outline.map((p) => p.y).reduce(math.max) + 0.02),
            reason: '$id $w',
          );
          var low = double.infinity, high = -double.infinity;
          var back = double.infinity, front = -double.infinity;
          for (final p in m.pieces) {
            if (!p.name.startsWith('rearWing') || p.stage != 0) continue;
            final v = p.mesh.positions;
            for (var i = 0; i < v.length; i += 3) {
              low = math.min(low, v[i + 1] + p.position.y);
              high = math.max(high, v[i + 1] + p.position.y);
              back = math.min(back, v[i] + p.position.x);
              front = math.max(front, v[i] + p.position.x);
            }
            // It has damage stages, with the tail's.
            expect(damagePartOf(p, id), 'boot', reason: '$id $w ${p.name}');
          }
          // It stands on the roof (within its skin's fall), over its
          // back edge, and rises above it (a roof lip lies flat, on out
          // from the edge).
          expect(
            low,
            inInclusiveRange(seatLow - 0.03, roofTop + 0.03),
            reason: '$id $w',
          );
          expect(
            high,
            greaterThan(roofTop + (w == 'roofLip' ? -0.02 : 0.01)),
            reason: '$id $w',
          );
          expect(front, greaterThan(roofBack), reason: '$id $w');
          expect(back, lessThan(roofBack + 0.14), reason: '$id $w');
          // Every stage of it is in the file.
          final nodes = (glbJson(exportCarGlb(m))!['nodes'] as List)
              .cast<Map>();
          final stages = {
            for (final n in nodes)
              if ((n['name'] as String).startsWith('rearWing'))
                (n['extras'] as Map?)?['damageStage'],
          };
          expect(
            stages,
            containsAll(['good', 'beatUp', 'damaged', 'wrecked']),
            reason: '$id $w',
          );
        }
      }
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
      test('${b.id}: lamp boxes that rise, the lamp on their front', () async {
        final o = CarKit.slot('headlights')!.options
            .firstWhere((o) => o.id == 'popUp');
        expect(CarKit.fitProblem(o, b), isNull, reason: b.id);
        final m = buildCarModel(_car(b.id, {'headlights': 'popUp'}));
        final mv = m.movers.firstWhere((v) => v.id == lampLidsId);
        // A box in the bonnet where the body has one, else one that
        // swings out of the nose.
        final hood = m.mounts.find(MountKind.bonnet) != null;
        expect(
          mv.angle,
          hood ? lampBoxHoodOpen : lampBoxNoseOpen,
          reason: b.id,
        );
        // The box (its lid, its dark inside, the lamp, its glass) rides
        // on the 'lamps' part, both sides; the indicators stay on the
        // nose.
        const riding = ['lid.head', 'lid.head', 'light.head', 'lens.head'];
        const tails = ['', '.under', '', ''];
        for (final side in ['right', 'left']) {
          for (var i = 0; i < riding.length; i++) {
            final name = '${riding[i]}.$side${tails[i]}';
            final p = m.pieces.where((p) => p.name == name && p.stage == 0);
            expect(p, hasLength(1), reason: '${b.id} $name');
            // (Each side on its own lid, on the part that raises both.)
            expect(p.first.mover, 'wink.$side', reason: '${b.id} $name');
            expect(
              m.movers.firstWhere((v) => v.id == 'wink.$side').on,
              lampLidsId,
            );
          }
          final ind = m.pieces.firstWhere(
            (p) => p.name == 'light.head.$side.ind' && p.stage == 0,
          );
          expect(ind.mover, isNull, reason: b.id);
          expect(ind.lamp, isNotNull, reason: b.id);
        }
        // On the car as it is drawn. Down: the lamp is in the body,
        // under its lid, facing down. Up: it has risen clear of where
        // the lid lay, stands upright and faces straight ahead.
        final c = await buildCar(_car(b.id, {'headlights': 'popUp'}));
        ({double low, double high, double front, Vector3 mid, Vector3 way})
        part(String name) {
          var low = double.infinity, high = -double.infinity;
          var front = -double.infinity;
          final mid = Vector3.zero(), way = Vector3.zero();
          var n = 0;
          c.root.visit(Matrix4.identity(), (node, world) {
            if (node.name != name || node.mesh == null) return;
            final v = node.mesh!.positions, nm = node.mesh!.normals;
            for (var i = 0; i < v.length; i += 3) {
              final p = world.transformed3(Vector3(v[i], v[i + 1], v[i + 2]));
              low = math.min(low, p.y);
              high = math.max(high, p.y);
              front = math.max(front, p.x);
              mid.add(p);
              way.add(world.rotated3(Vector3(nm[i], nm[i + 1], nm[i + 2])));
              n++;
            }
          });
          return (
            low: low,
            high: high,
            front: front,
            mid: mid / n.toDouble(),
            way: way.normalized(),
          );
        }

        // (Down, the box's insides are not drawn: only its lid shows.)
        bool? drawn(String name) {
          bool? v;
          c.root.visit(Matrix4.identity(), (node, _) {
            if (node.name == name) v = node.visible;
          });
          return v;
        }

        const inside = [
          'lid.head.right.under',
          'lid.head.left.box',
          'light.head.right',
          'lens.head.left',
        ];
        for (final name in inside) {
          expect(m.shownWith[name], lampLidsId, reason: '${b.id} $name');
          expect(drawn(name), isNot(true), reason: '${b.id} $name');
        }
        expect(drawn('lid.head.right'), isTrue, reason: b.id);
        expect(drawn('light.head.right.ind'), isTrue, reason: b.id);
        final lidDown = part('lid.head.right');
        // (The lamp as built, box down: it faces down into the body.)
        final built = m.pieces.firstWhere(
          (p) => p.name == 'light.head.right' && p.stage == 0,
        );
        final down = Vector3.zero();
        for (var i = 0; i < built.mesh.normals.length; i += 3) {
          down.add(
            Vector3(
              built.mesh.normals[i],
              built.mesh.normals[i + 1],
              built.mesh.normals[i + 2],
            ),
          );
        }
        expect(down.normalized().y, lessThan(-0.3), reason: b.id);
        c.pose = const CarPose({lampLidsId: 1}, CarLights.night);
        for (final name in inside) {
          expect(drawn(name), isTrue, reason: '${b.id} $name');
        }
        final lidUp = part('lid.head.right');
        final lampUp = part('light.head.right');
        expect(lampUp.way.x, greaterThan(0.999), reason: b.id);
        expect(lampUp.high - lampUp.low, greaterThan(0.025), reason: b.id);
        // (Under the lid's brow, which has risen too.)
        if (hood) {
          expect(lidUp.high, greaterThan(lidDown.high + 0.03), reason: b.id);
        }
        expect(lampUp.high, lessThan(lidUp.high + 1e-6), reason: b.id);
        if (hood) {
          // Out of the bonnet: the whole lamp stands over where the
          // lid's front edge lay.
          expect(lampUp.low, greaterThan(lidDown.low - 0.012), reason: b.id);
        } else {
          // Out of the nose: ahead of where the lid lay, and no lower
          // than its foot (the indicator under it stays in sight).
          expect(lampUp.mid.x, greaterThan(lidDown.front + 0.02), reason: b.id);
          expect(lampUp.low, greaterThan(lidDown.low - 0.002), reason: b.id);
        }
        // In the file: a 'lamps' node that opens by the box's angle, the
        // box and its lamp under it, the indicator not; the head lamp
        // is listed as it is with the box up, and says what hides it.
        final glb = exportCarGlb(m);
        final json = glbJson(glb)!;
        final nodes = (json['nodes'] as List).cast<Map>();
        final parents = _parents(nodes);
        final node = nodes.firstWhere((n) => n['name'] == lampLidsId);
        final ex = node['extras'] as Map;
        expect(ex['opens'], isTrue);
        expect(ex['openAngle'], closeTo(mv.angle, 1e-6));
        for (final name in [
          'lid.head.right',
          'lid.head.left.under',
          'light.head.right',
          'light.head.left',
          'lens.head.right',
        ]) {
          final own = 'wink.${name.contains('right') ? 'right' : 'left'}';
          expect(parents[name], own, reason: '${b.id} $name');
          expect(parents[own], lampLidsId, reason: '${b.id} $name');
        }
        for (final name in inside) {
          final x = nodes.firstWhere((n) => n['name'] == name)['extras'];
          expect((x as Map)['showsWith'], lampLidsId, reason: '${b.id} $name');
        }
        expect(parents['light.head.right.ind'], isNull, reason: b.id);
        expect(parents['lamp.head.right'], isNull, reason: b.id);
        final lights = (m.gameData['lights']! as List).cast<Map>();
        final head = lights.firstWhere(
          (l) => l['kind'] == 'head' && l['side'] == 1,
        );
        expect(head['behind'], lampLidsId, reason: b.id);
        final dir = (head['direction'] as List).cast<num>();
        expect(dir[0], closeTo(1, 2e-3), reason: '${b.id} $head');
        final pos = (head['position'] as List).cast<num>();
        expect(pos[0], closeTo(lampUp.mid.x, 0.004), reason: b.id);
        expect(pos[1], closeTo(lampUp.mid.y, 0.004), reason: b.id);
        expect(pos[2], closeTo(lampUp.mid.z, 0.004), reason: b.id);
        for (final l in lights.where((l) => l['kind'] == 'indicator')) {
          expect(l['behind'], isNull, reason: b.id);
        }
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

/// The height of [piece]'s topmost face over (x, z), if any is.
double? _topOf(CarPiece piece, double x, double z) {
  final v = piece.mesh.positions, ix = piece.mesh.indices;
  final o = piece.position;
  double? best;
  for (var i = 0; i < ix.length; i += 3) {
    final a = ix[i] * 3, b = ix[i + 1] * 3, c = ix[i + 2] * 3;
    final ax = v[a] + o.x, ay = v[a + 1] + o.y, az = v[a + 2] + o.z;
    final bx = v[b] + o.x, by = v[b + 1] + o.y, bz = v[b + 2] + o.z;
    final cx = v[c] + o.x, cy = v[c + 1] + o.y, cz = v[c + 2] + o.z;
    final den = (bz - cz) * (ax - cx) + (cx - bx) * (az - cz);
    if (den.abs() < 1e-12) continue;
    final l1 = ((bz - cz) * (x - cx) + (cx - bx) * (z - cz)) / den;
    final l2 = ((cz - az) * (x - cx) + (ax - cx) * (z - cz)) / den;
    final l3 = 1 - l1 - l2;
    if (l1 < -1e-6 || l2 < -1e-6 || l3 < -1e-6) continue;
    final y = l1 * ay + l2 * by + l3 * cy;
    if (best == null || y > best) best = y;
  }
  return best;
}
