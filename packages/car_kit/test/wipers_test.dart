// The wipers and washers' nozzles, and each pop-up lamp's own lid: on
// every body, driven from either side, with an open top and as a
// three-wheeler; on the glass all the way over; and in the exported file.
import 'dart:math' as math;

import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart' show glbJson;
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

CarDesign _car(String body, [Map<String, String> parts = const {}]) =>
    CarKit.repair(CarDesign(parts: {'body': body, ...parts}));

/// [v] turned about [m] when it is [open] of the way.
Vector3 _moved(CarMover m, Vector3 v, double open) =>
    m.pivot +
    Quaternion.axisAngle(
      m.axis,
      m.angle * open,
    ).asRotationMatrix().transformed(v - m.pivot);

List<Vector3> _points(CarPiece p) => [
  for (var i = 0; i + 2 < p.mesh.positions.length; i += 3)
    Vector3(
          p.mesh.positions[i],
          p.mesh.positions[i + 1],
          p.mesh.positions[i + 2],
        ) +
        p.position,
];

/// How far [p]'s foot is from the nearest face of [all] under it.
double _gapUnder(CarPiece p, List<CarPiece> all) {
  final pts = _points(p);
  // (Its four faces all meet at its tip, two at each corner of its foot.)
  final foot = [
    for (final v in pts)
      if (pts.where((w) => (w - v).length < 1e-6).length < 4) v,
  ];
  expect(foot, hasLength(8));
  final mid = foot.reduce((a, b) => a + b) / foot.length.toDouble();
  var near = double.infinity;
  for (final q in all) {
    if (identical(p, q) || q.glass || q.wheel) continue;
    final v = _points(q), ix = q.mesh.indices;
    for (var t = 0; t + 2 < ix.length; t += 3) {
      final a = v[ix[t]], b = v[ix[t + 1]], c = v[ix[t + 2]];
      final n = (b - a).cross(c - a);
      if (n.length < 1e-9) continue;
      n.normalize();
      final d = (mid - a).dot(n);
      if (d.abs() >= near) continue;
      final at = mid - n * d;
      if ((b - a).cross(at - a).dot(n) < -1e-6 ||
          (c - b).cross(at - b).dot(n) < -1e-6 ||
          (a - c).cross(at - c).dot(n) < -1e-6) {
        continue;
      }
      near = d.abs();
    }
  }
  return near;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final b in carBodies) {
    final designs = {
      'driver right': _car(b.id, {'drive': 'rhd'}),
      'driver left': _car(b.id, {'drive': 'lhd'}),
      // Every choice of what cuts the roof.
      for (final s in [CarKit.slot('top')!])
        for (final o in s.options.skip(1))
          if (CarKit.fitProblem(o, b) == null)
            '${s.id} ${o.id}': _car(b.id, {s.id: o.id}),
    };
    test('${b.id}: the wipers lie on the glass and stay on it', () {
      for (final MapEntry(key: why, value: d) in designs.entries) {
        final m = buildCarModel(d);
        final pane = ScreenPane.of(m.pieces);
        expect(pane, isNotNull, reason: why);
        final k = m.mounts.cabin.driverSide.sign;
        for (final id in wiperIds) {
          final mv = m.movers.singleWhere((v) => v.id == id);
          final p = m.pieces.singleWhere((p) => p.name == id);
          expect(p.mover, id);
          expect(mv.angle, inInclusiveRange(1.2, 2.0), reason: '$why $id');
          var high = 0.0;
          for (final open in [0.0, 0.25, 0.5, 0.75, 1.0]) {
            for (final v in _points(p)) {
              final at = _moved(mv, v, open) - pane!.foot;
              final off = at.dot(pane.out), up = at.dot(pane.up);
              // Just off the glass, never in it nor far from it.
              expect(off, greaterThan(0.0025), reason: '$why $id $open');
              expect(off, lessThan(wiperReach), reason: '$why $id $open');
              // Within its edges.
              expect(up, inInclusiveRange(-0.002, pane.tall - 0.01));
              expect(
                at.z.abs(),
                lessThan(pane.half(up)),
                reason: '$why $id $open',
              );
              high = math.max(high, up / pane.tall);
            }
          }
          // It wipes most of the way up.
          expect(high, greaterThan(0.6), reason: '$why $id');
        }
        // The driver's is on the driver's side; the two never meet.
        final [a, c] = [
          for (final id in wiperIds) m.movers.singleWhere((v) => v.id == id),
        ];
        expect(a.pivot.z * k, greaterThan(0.3), reason: why);
        for (var o = 0.0; o <= 1; o += 0.1) {
          final tip = WiperPlan.of(pane!, m.mounts.cabin.driverSide);
          final t = tip.first.at(pane, tip.first.to, o);
          for (var r = 0.0; r <= tip.last.to; r += 0.02) {
            expect(
              (tip.last.at(pane, r, o) - t).length,
              greaterThan(0.02),
              reason: '$why $o',
            );
          }
        }
        expect(c.angle, a.angle);
      }
    });

    test('${b.id}: the washers stand ahead of the glass and reach it', () {
      for (final MapEntry(key: why, value: d) in designs.entries) {
        final m = buildCarModel(d);
        final pane = ScreenPane.of(m.pieces)!;
        final data = m.gameData['wipers']! as Map;
        final jets = (data['washers'] as List).cast<Map>();
        expect(jets, hasLength(2), reason: why);
        for (final j in jets) {
          Vector3 v(String key) {
            final l = (j[key] as List).cast<double>();
            return Vector3(l[0], l[1], l[2]);
          }

          final from = v('position'), t = j['seconds'] as double;
          // Outside the glass, and there after its time in the air.
          expect((from - pane.foot).dot(pane.out), greaterThan(0));
          // Standing on something that is really there.
          final own = m.pieces.singleWhere((p) => p.name == j['node']);
          expect(
            _gapUnder(own, m.pieces),
            lessThan(0.006),
            reason: '$why ${own.name}',
          );
          final there =
              from +
              v('direction') * ((j['speed'] as double) * t) -
              Vector3(0, 9.81 * t * t / 2, 0);
          expect((there - v('lands')).length, lessThan(0.01), reason: why);
          expect((v('lands') - pane.foot).dot(pane.out).abs(), lessThan(0.002));
          // (Nothing of the way is through the glass.)
          for (var s = 0.02; s < t - 0.01; s += 0.02) {
            final p =
                from +
                v('direction') * ((j['speed'] as double) * s) -
                Vector3(0, 9.81 * s * s / 2, 0);
            expect((p - pane.foot).dot(pane.out), greaterThan(0), reason: why);
          }
        }
        // Where there is a bonnet, they go up with it.
        if (m.movers.any((v) => v.id == 'bonnet') && !why.startsWith('nose')) {
          for (final p in m.pieces.where((p) => p.name.startsWith('washer.'))) {
            expect(p.mover, 'bonnet', reason: '$why ${p.name}');
          }
        }
      }
    });

    test('${b.id}: in the file, and there they turn the same', () async {
      final m = buildCarModel(_car(b.id, {'headlights': 'popUp'}));
      final glb = exportCarGlb(m);
      final json = glbJson(glb)!;
      final nodes = (json['nodes'] as List).cast<Map>();
      Map node(String n) => nodes.singleWhere((x) => x['name'] == n);
      final data =
          ((json['extras'] as Map)['gameData'] as Map)['wipers']! as Map;
      Vector3 v(Object? l) {
        final n = (l! as List).cast<num>();
        return Vector3(n[0].toDouble(), n[1].toDouble(), n[2].toDouble());
      }

      final out = v((data['glass'] as Map)['out']);
      final corners = [
        for (final c in (data['glass'] as Map)['corners'] as List) v(c),
      ];
      // (The file's nose is +Z: the glass faces that way and up.)
      expect(out.z, greaterThan(0.2));
      expect(out.y, greaterThan(0));
      final loaded = await loadGltfModel(glb, name: b.id);
      final named = loaded.node.byName();
      for (final blade in (data['blades'] as List).cast<Map>()) {
        final id = blade['node'] as String;
        final x = node(id)['extras'] as Map;
        expect(x['opens'], isTrue);
        expect(x['openAngle'], closeTo(blade['sweep'] as num, 1e-3));
        // Turned by the file's own numbers, its mesh stays on the glass.
        final n = named[id]!;
        final shut = n.rotation.clone();
        final panel = named['$id.panel']!;
        for (final open in [0.0, 0.5, 1.0]) {
          n.rotation =
              Quaternion.axisAngle(
                v(x['axis']),
                (x['openAngle'] as num) * open,
              ) *
              shut;
          var seen = 0;
          loaded.node.visit(Matrix4.identity(), (q, world) {
            if (!identical(q, panel) && !panel.children.contains(q)) return;
            if (q.mesh == null) return;
            final p = q.mesh!.positions;
            for (var i = 0; i + 2 < p.length; i += 3) {
              final at = world.transformed3(Vector3(p[i], p[i + 1], p[i + 2]));
              final off = (at - corners.first).dot(out);
              expect(off, inInclusiveRange(0.001, wiperReach + 0.002));
              seen++;
            }
          });
          expect(seen, greaterThan(0), reason: '$id has no mesh');
        }
        n.rotation = shut;
        // Bent further off the glass at each stage of the windscreen's
        // damage, never into it, and turned by the same node.
        var last = 0.0;
        for (final s in DamageStage.values.skip(1)) {
          expect([
            for (final i in node(id)['children'] as List)
              nodes[i as int]['name'],
          ], contains('$id.${s.name}'));
          // (Hidden in the file until a game shows that stage.)
          final p = named['$id.${s.name}']!..visible = true;
          var most = 0.0;
          loaded.node.visit(Matrix4.identity(), (q, world) {
            if (!identical(q, p) && !p.children.contains(q)) return;
            if (q.mesh == null) return;
            final v = q.mesh!.positions;
            for (var i = 0; i + 2 < v.length; i += 3) {
              final at = world.transformed3(Vector3(v[i], v[i + 1], v[i + 2]));
              final off = (at - corners.first).dot(out);
              expect(off, greaterThan(0.001), reason: '$id ${s.name}');
              most = math.max(most, off);
            }
          });
          expect(most, greaterThan(last + 0.004), reason: '$id ${s.name}');
          last = most;
        }
      }
      for (final j in (data['washers'] as List).cast<Map>()) {
        expect(node(j['node'] as String), isNotNull);
        // (Up and back onto the glass.)
        expect(v(j['direction']).y, greaterThan(0));
        expect(v(j['direction']).z, lessThan(0));
      }
      // Each lamp's own lid: under the part that raises both, turning its
      // box back by as much.
      final both = node(lampLidsId);
      for (final side in [CarSide.right, CarSide.left]) {
        final own = node(lampWinkId(side));
        final x = own['extras'] as Map;
        expect(x['on'], lampLidsId);
        expect(
          x['openAngle'],
          closeTo(-((both['extras'] as Map)['openAngle'] as num), 1e-6),
        );
        expect((both['children'] as List), contains(nodes.indexOf(own)));
      }
      final lights =
          ((json['extras'] as Map)['gameData'] as Map)['lights'] as List;
      for (final l in lights.cast<Map>().where((l) => l['kind'] == 'head')) {
        expect(l['behind'], lampLidsId);
        expect(l['shutBy'], startsWith('wink.'));
      }
    });

    test('${b.id}: one lamp winks, the other stays', () async {
      final car = await buildCar(_car(b.id, {'headlights': 'popUp'}));
      Vector3 middle(String name) {
        final sum = Vector3.zero();
        var n = 0;
        // (Drawn or not.)
        void walk(Node q, Vector3 at, Quaternion turn) {
          final here = at + turn.asRotationMatrix().transformed(q.position);
          final way = turn * q.rotation;
          if (q.name == name) {
            final p = q.mesh!.positions, m = way.asRotationMatrix();
            for (var i = 0; i + 2 < p.length; i += 3) {
              sum.add(here + m.transformed(Vector3(p[i], p[i + 1], p[i + 2])));
              n++;
            }
          }
          for (final c in q.children) {
            walk(c, here, way);
          }
        }

        walk(car.root, Vector3.zero(), Quaternion.identity());
        return sum / n.toDouble();
      }

      bool drawn(String name) => car.root.byName()[name]!.visible;
      const r = 'light.head.right', l = 'light.head.left';
      final downR = middle(r), downL = middle(l);
      // Lit by the lights alone: up, and drawn.
      car.lights = const CarLights(beam: Beam.low);
      expect(drawn(r) && drawn(l), isTrue);
      final upR = middle(r), upL = middle(l);
      expect((upR - downR).length, greaterThan(0.02));
      car.pose = CarPose({
        lampWinkId(CarSide.right): 1,
      }, const CarLights(beam: Beam.low));
      expect((middle(r) - downR).length, lessThan(1e-5));
      expect((middle(l) - upL).length, lessThan(1e-5));
      expect(drawn(r), isFalse);
      expect(drawn(l), isTrue);
      // Half shut: between the two, still seen.
      car.pose = CarPose({
        lampWinkId(CarSide.left): 0.5,
      }, const CarLights(beam: Beam.low));
      expect(drawn(l), isTrue);
      expect((middle(l) - upL).length, greaterThan(0.005));
      expect((middle(l) - downL).length, greaterThan(0.005));
      car.pose = CarPose.shut;
      expect(drawn(r) || drawn(l), isFalse);
      car.dispose();
    });
  }
}
