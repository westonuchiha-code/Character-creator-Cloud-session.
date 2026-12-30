// Battle damage (EXPORTS.md, Cars: Damage): every part that takes damage,
// on every body as it starts and kitted, at every stage, is in the car's
// one .glb, and switched there part by part (CarGlbSwitches) the file
// draws exactly what the creator draws for that design. A car in good
// condition is the car as it was; the damage stays on the car (nothing
// through the ground, nothing flung off), and a wrecked lamp is dark.
import 'dart:math' as math;

import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart' show glbJson;
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'export_designs.dart';

/// Each mesh drawn under [n] (every node above it shown): its name, its
/// triangles and the sum of its corners (the same mesh in the same place).
Map<String, (int, double)> _shown(Node n) {
  final out = <String, (int, double)>{};
  void walk(Node n) {
    if (!n.visible) return;
    if (n.mesh case final m?) {
      var sum = 0.0;
      for (var i = 0; i < m.positions.length; i++) {
        sum += m.positions[i] * (1 + (i % 3));
      }
      final (t, s) = out[n.name] ?? (0, 0.0);
      out[n.name] = (t + m.triangleCount, s + sum);
    }
    n.children.forEach(walk);
  }

  walk(n);
  return out;
}

void _same(
  Map<String, (int, double)> a,
  Map<String, (int, double)> b,
  String why,
) {
  expect(a.keys.toSet(), b.keys.toSet(), reason: '$why: the meshes shown');
  for (final k in a.keys) {
    expect(a[k]!.$1, b[k]!.$1, reason: '$why: $k triangles');
    expect(a[k]!.$2, closeTo(b[k]!.$2, 1e-2), reason: '$why: $k corners');
  }
}

/// [m]'s pieces the file shows (by name) with their triangles.
Map<String, int> _pieces(CarModel m) {
  final out = <String, int>{};
  for (final p in m.pieces) {
    if (!carExports(p)) continue;
    out[p.name] = (out[p.name] ?? 0) + p.mesh.triangleCount;
  }
  return out;
}

Map<String, int> _tris(Map<String, (int, double)> shown) => {
  for (final e in shown.entries) e.key: e.value.$1,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final rows = <String>[];
  for (final b in carBodies) {
    for (final (kind, d) in [
      ('plain', plainCar(b.id)),
      ('kitted', kittedCar(b.id)),
    ]) {
      final why = '${b.id} $kind';
      test(why, () async {
        final parts = damagePartsFor(d);
        final ids = [for (final p in parts) p.id];
        // Every body has its bumpers, its lid at each end, its doors,
        // windscreen and lamps.
        for (final id in [
          'bumper.front',
          'bumper.rear',
          'bonnet',
          'boot',
          'windscreen',
          'headlight.right',
          'headlight.left',
          'taillight.right',
          'taillight.left',
        ]) {
          expect(ids, contains(id), reason: '$why: $id');
        }
        expect(ids.where((i) => i.startsWith('door.')), isNotEmpty);

        // In good condition: the car as it was.
        final m = buildCarModel(d);
        expect(identical(m.pieces, m.undamaged), isTrue, reason: why);
        expect(m.pieces.where((p) => p.stage > 0), isEmpty, reason: why);
        expect(m.damagePages, isEmpty, reason: why);

        // The file lists every part at every stage.
        final glb = exportCarGlb(m);
        final json = glbJson(glb)!;
        final dmg = (json['extras'] as Map)['damage'] as Map;
        final fileParts = dmg['parts'] as Map;
        expect(fileParts.keys.toList(), ids, reason: '$why: parts');
        final names = {
          for (final n in json['nodes'] as List) (n as Map)['name'] as String,
        };
        for (final e in fileParts.entries) {
          final nodes = (e.value as Map)['nodes'] as Map;
          for (final s in DamageStage.values) {
            final list = (nodes[s.name] as List).cast<String>();
            expect(list, isNotEmpty, reason: '$why: ${e.key} ${s.name}');
            for (final n in list) {
              expect(names, contains(n), reason: '$why: ${e.key} $n');
            }
          }
        }

        final loaded = await loadGltfModel(glb, name: why);
        final sw = CarGlbSwitches(loaded.node, glb);
        expect(sw.damageParts, ids, reason: why);
        final good = _shown(loaded.node);
        expect(_tris(good), _pieces(m), reason: '$why: good');

        for (final stage in DamageStage.values.skip(1)) {
          // The whole car at the stage: switched in the file, the file of
          // that design, the creator's model.
          final all = damageAll(d, stage);
          final ma = buildCarModel(all);
          final glbA = exportCarGlb(ma);
          final loadedA = await loadGltfModel(glbA, name: '$why ${stage.name}');
          sw.damage = {for (final id in ids) id: stage};
          final shown = _shown(loaded.node);
          _same(shown, _shown(loadedA.node), '$why all ${stage.name}');
          expect(_tris(shown), _pieces(ma), reason: '$why all ${stage.name}');
          expect(sw.damage.values.toSet(), {stage}, reason: why);

          final byName = {for (final p in m.undamaged) p.name: p};
          for (final p in ma.pieces) {
            if (p.stage == 0) continue;
            expect(p.stage, stage.index, reason: '$why ${p.name}');
            expect(p.damagePart, isNotNull, reason: '$why ${p.name}');
            final bd = p.mesh.bounds;
            if (bd[1].isFinite && !p.ground) {
              // Nothing through the ground.
              expect(
                bd[1] + p.position.y,
                greaterThan(0.005),
                reason: '$why ${p.name} low',
              );
            }
            // Nothing flung off: within a hand's span of where it was
            // (cracks and teeth: on their glass).
            final o = byName[p.base ?? p.name];
            // (Under the same hinge.)
            if (o != null) {
              expect(p.mover, o.mover, reason: '$why ${p.name} hinge');
            }
            if (o != null && p.mesh.vertexCount > 0) {
              final a = o.mesh.bounds;
              for (var k = 0; k < 6; k++) {
                final grew = k < 3 ? a[k] - bd[k] : bd[k] - a[k];
                expect(grew, lessThan(0.35), reason: '$why ${p.name} [$k]');
              }
            }
            // A wrecked lamp is dark.
            if (stage == DamageStage.wrecked &&
                (p.damagePart!.startsWith('headlight.') ||
                    p.damagePart!.startsWith('taillight.'))) {
              expect(p.lamp, isNull, reason: '$why ${p.name} lit');
            }
          }
          // Every part changed.
          for (final id in ids) {
            final changed = ma.pieces.any(
              (p) => p.damagePart == id && p.stage == stage.index,
            );
            expect(changed, isTrue, reason: '$why $id ${stage.name}');
          }
          rows.add(
            '$why ${stage.name}: ${carExportTriangles(ma)} triangles '
            '(good ${carExportTriangles(m)})',
          );
        }

        // Each part on its own: the file switched as the creator builds it.
        for (final part in parts) {
          for (final stage in DamageStage.values.skip(1)) {
            final mp = buildCarModel(damagePart(d, part.id, stage));
            sw.damage = {part.id: stage};
            expect(
              _tris(_shown(loaded.node)),
              _pieces(mp),
              reason: '$why ${part.id} ${stage.name}',
            );
          }
        }
        sw.damage = {};
        _same(_shown(loaded.node), good, '$why back to good');
        rows.add('$why: ${ids.length} parts, ${glb.length} bytes');
        // (A kitted car is built here once for each part at each stage, about
        // a hundred times, and its file of 7 to 9 seconds is made four
        // times: minutes, not the usual 30 seconds.)
      }, timeout: Timeout.none);

      // Exported without the damage stages: only what the design shows.
      test('$why without damage', () async {
        final parts = damagePartsFor(d);
        final r = math.Random(b.id.hashCode ^ kind.hashCode);
        for (final (look, design) in [
          ('good', d),
          (
            'mixed',
            parts.fold(
              d,
              (x, p) => damagePart(x, p.id, DamageStage.values[r.nextInt(4)]),
            ),
          ),
          // (Every lamp dark.)
          ('wrecked', damageAll(d, DamageStage.wrecked)),
        ]) {
          final w = '$why $look';
          final m = buildCarModel(design);
          final full = exportCarGlb(m);
          final bare = exportCarGlb(m, damage: false);
          final json = glbJson(bare)!;
          final extras = json['extras'] as Map;
          // Nothing of the stages it does not show.
          expect(extras.containsKey('damage'), isFalse, reason: w);
          final nodes = (json['nodes'] as List).cast<Map>();
          for (final n in nodes) {
            final e = n['extras'] as Map?;
            expect(e?['damagePart'], isNull, reason: '$w ${n['name']}');
            expect(e?['damageStage'], isNull, reason: '$w ${n['name']}');
          }
          // (A stage's page only where a painted piece is at that stage.)
          final stages = {
            for (final p in m.pieces)
              if (carExports(p) &&
                  !p.glass &&
                  !p.plastic &&
                  !p.cabin &&
                  !p.engine &&
                  !p.picture)
                p.stage,
          };
          final images = [
            for (final i in json['images'] as List) (i as Map)['name'],
          ];
          for (final s in DamageStage.values.skip(1)) {
            expect(
              images.contains('car ${s.name}'),
              stages.contains(s.index),
              reason: '$w page ${s.name}',
            );
          }
          // In good condition, the size it was before damage. (The
          // numbers record the day's sizes with a small margin: each new
          // slot adds its name to every car's design, and the kitted
          // car fits every part there is at once, so they move when
          // parts are added; the paint's game data adds a few hundred
          // bytes (the rims' and the lettering's colours) and the kitted
          // car's picture is busier, with a pattern, lettering and a
          // livery's waves on it. The Kei 4x4 now takes the winch
          // bumper, hung below its short bumper: 1075000 to 1080000.
          // The car-mods group B parts: the kitted car now carries the
          // red front lamps (two lamps and their lit looks, about 14 kB,
          // their lenses' hidden backs left out), air horns on the dash,
          // the long tail and the teardrop windows: 1080000 to 1105000.
          // Its lamps each say what light they throw: to 1115000.
          // The kitted car now carries a roof, a bonnet and a side weapon,
          // about 300 kB: to 1460000.
          // And bonnet stacks, a number board and bonnet chains with
          // their picture, about 80 kB: to 1530000.
          // Whole armour on top of all that, about 600 kB, only here (a car
          // in one armour set is under 1000000): to 2350000.
          // The kitted car now stands on the Sky lift: to 2500000, all of it
          // the lift's own parts (axles, arms, shafts, four coils), nothing
          // in the file twice.
          // Every lamp seen from the road has its halo (EXPORTS.md, Cars:
          // Lamp halos): about 21 kB on a plain car, 35 kB on the kitted
          // one, lamps alike sharing their lists: plain 425000 to 440000,
          // kitted 2500000 to 2530000.
          // What is checked is that the damage data stays out, below.)
          if (look == 'good') {
            expect(
              bare.length,
              lessThan(kind == 'plain' ? 440000 : 2530000),
              reason: '$w size',
            );
          }
          expect(bare.length, lessThan(full.length), reason: w);

          // It draws what the file with every stage draws at the
          // design's stages, lights off and every light on.
          final a = await loadGltfModel(full, name: '$w full');
          final sa = CarGlbSwitches(a.node, full);
          final c = await loadGltfModel(bare, name: '$w bare');
          final sc = CarGlbSwitches(c.node, bare);
          expect(sc.damageParts, isEmpty, reason: w);
          sc.damage = {for (final p in parts) p.id: DamageStage.wrecked};
          sc.setDamage('bonnet', DamageStage.damaged);
          expect(sc.damage, isEmpty, reason: w);
          _same(_shown(c.node), _shown(a.node), '$w off');
          expect(_tris(_shown(c.node)), _pieces(m), reason: '$w creator');
          const on = CarLights(
            beam: Beam.high,
            brake: true,
            reverse: true,
            indicate: Indicate.hazard,
            blink: true,
            fogs: true,
            roof: true,
            dials: true,
            glow: true,
          );
          sa.lights = on;
          sc.lights = on;
          _same(_shown(c.node), _shown(a.node), '$w lit');

          // Each lamp of the game data names a node the file has (at its
          // part's stage), and a lit node unless it is dark.
          final names = {for (final n in nodes) n['name']};
          final lights = ((extras['gameData'] as Map)['lights'] as List)
              .cast<Map>();
          for (final l in lights) {
            expect(names, contains(l['node']), reason: '$w ${l['node']}');
            if (l['litNode'] case final String lit) {
              expect(names, contains(lit), reason: '$w $lit');
            }
            expect(l.containsKey('damagePart'), isFalse, reason: w);
          }
          if (look == 'wrecked') {
            final heads = lights.where(
              (l) => (l['node'] as String).contains('head'),
            );
            expect(heads, isNotEmpty, reason: w);
            for (final l in heads) {
              expect(l['litNode'], isNull, reason: '$w ${l['node']} dark');
            }
          }
          rows.add(
            '$w: ${bare.length} bytes without damage, ${full.length} with',
          );
        }
      }, timeout: Timeout.none);
    }
  }

  test('a design keeps its damage', () {
    final d = damagePart(
      damagePart(plainCar('hotHatch'), 'bonnet', DamageStage.wrecked),
      'door.right',
      DamageStage.beatUp,
    );
    expect(damageOf(d, 'bonnet'), DamageStage.wrecked);
    expect(damageOf(d, 'door.right'), DamageStage.beatUp);
    expect(damageOf(d, 'door.left'), DamageStage.good);
    final back = CarDesign.fromJson(d.toJson());
    expect(back, d);
    expect(back.damage, {'bonnet': 'wrecked', 'door.right': 'beatUp'});
    // Good is left out: an undamaged design's JSON is as it was.
    expect(damagePart(d, 'bonnet', DamageStage.good).damage.keys, [
      'door.right',
    ]);
    expect(plainCar('hotHatch').toJson().containsKey('damage'), isFalse);
  });

  test('damage made right for its body', () {
    final d = plainCar('keiTruck').copyWith(
      damage: {
        'bonnet': 'damaged',
        'door.rear.right': 'wrecked', // the truck has no rear doors
        'boot': 'smashed', // no such stage
        'bumper.front': 'good',
      },
    );
    expect(CarKit.validate(d), isNotEmpty);
    final r = CarKit.repair(d);
    expect(r.damage, {'bonnet': 'damaged'});
    expect(CarKit.validate(r), isEmpty);
  });

  tearDownAll(() {
    for (final r in rows) {
      // ignore: avoid_print
      print(r);
    }
  });
}
