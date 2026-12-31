// Popped tyres (EXPORTS.md, Cars: Tyres): every wheel option on every
// body flat and on its bare rim; each wheel's state set on its own; the
// car leaning on them with every wheel on the road; the .glb carrying
// every state of every wheel, its drops, rim contacts, the sparks'
// flipbooks and the marks, switched there wheel by wheel
// (CarGlbSwitches) to draw what the creator draws.
import 'dart:math' as math;

import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart' show glbJson;
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:skid_kit/skid_kit.dart' show SkidMark, skidSets;
import 'package:vfx_kit/vfx_kit.dart' show roadEffects;

import 'export_designs.dart';

/// The lowest any mesh under [root] reaches in the world (its shown
/// nodes), by the first name of the wheel piece it belongs to.
Map<String, double> _lowestByWheel(Node root) {
  final out = <String, double>{};
  root.visit(Matrix4.identity(), (n, world) {
    final m = n.mesh;
    if (m == null || !_visible(root, n)) return;
    final t = tyrePieceOf(n.name);
    if (t == null) return;
    var low = double.infinity;
    for (var i = 0; i < m.positions.length; i += 3) {
      final v = world.transformed3(
        Vector3(m.positions[i], m.positions[i + 1], m.positions[i + 2]),
      );
      low = math.min(low, v.y);
    }
    out[t.$1] = math.min(out[t.$1] ?? double.infinity, low);
  });
  return out;
}

bool _visible(Node root, Node n) {
  bool walk(Node at, bool shown) {
    final s = shown && at.visible;
    if (identical(at, n)) return s;
    for (final c in at.children) {
      if (walk(c, s)) return true;
    }
    return false;
  }

  return walk(root, true);
}

/// Each mesh drawn under [n] (every node above it shown) by name: its
/// triangles.
Map<String, int> _shown(Node n) {
  final out = <String, int>{};
  void walk(Node n) {
    if (!n.visible) return;
    if (n.mesh case final m?) {
      out[n.name] = (out[n.name] ?? 0) + m.triangleCount;
    }
    n.children.forEach(walk);
  }

  walk(n);
  return out;
}

const _popped = {'front.right': 'flat', 'rear.right': 'rim'};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('design', () {
    test('each wheel on its own; saved, repaired, checked', () {
      final d = plainCar('hotHatch');
      expect(tyreOf(d, 'front.right'), TyreState.good);
      final f = withTyre(d, 'front.right', TyreState.flat);
      final r = withTyre(f, 'rear.left', TyreState.rim);
      expect(r.tyres, {'front.right': 'flat', 'rear.left': 'rim'});
      expect(withTyre(r, 'front.right', TyreState.good).tyres, {
        'rear.left': 'rim',
      });
      expect(withAllTyres(d, TyreState.flat).tyres.length, 4);
      expect(withAllTyres(r, TyreState.good).tyres, isEmpty);
      expect(CarDesign.fromJson(r.toJson()), r);
      expect(d.toJson().containsKey('tyres'), isFalse);
      // Unknown wheels and states: flagged, and repair drops them.
      final bad = d.copyWith(
        tyres: {'middle.right': 'flat', 'front.left': 'melted'},
      );
      expect(CarKit.validate(bad), hasLength(2));
      expect(CarKit.repair(bad).tyres, isEmpty);
      expect(CarKit.repair(r).tyres, r.tyres);
      expect(CarKit.validate(CarKit.repair(r)), isEmpty);
    });
  });

  group('every wheel option, every body', () {
    test('flat and bare rim sit lower, round the same hub', () {
      final rows = <String>[];
      for (final b in carBodies) {
        for (final rim in RimStyle.values) {
          for (final tyre in TyreKind.values) {
            final d = CarKit.repair(
              CarDesign(
                parts: {'body': b.id, 'rim': rim.name, 'tyre': tyre.name},
              ),
            );
            final w = CarKit.wheelsOf(d);
            final drops = tyreDrops(w);
            final why = '${b.id} ${rim.name} ${tyre.name}';
            expect(drops[TyreState.good], 0, reason: why);
            final flat = drops[TyreState.flat]!, bare = drops[TyreState.rim]!;
            // A flat lets the hub down some way, a bare rim further: to
            // the rim's lip on the road.
            // (A stretched tyre's low wall: its flat drops least.)
            expect(flat, greaterThan(0.005), reason: why);
            expect(bare, greaterThan(flat + 0.008), reason: why);
            expect(bare, closeTo(w.reach - w.rimRadius, 0.02), reason: why);
            final arch = CarKit.mountsOf(CarKit.bodyOf(d)).arches.first;
            final good = wheelStatePieces(w, arch, TyreState.good);
            for (final s in TyreState.values) {
              final ps = wheelStatePieces(w, arch, s);
              expect(ps.first.wheel, isTrue, reason: '$why ${s.name}');
              expect(
                ps.first.position.distanceTo(good.first.position),
                lessThan(1e-9),
                reason: '$why ${s.name}: the same hub',
              );
              expect(
                ps.length,
                s == TyreState.flat ? 2 : 1,
                reason: '$why ${s.name}',
              );
              for (final p in ps) {
                expect(p.mesh.triangleCount, greaterThan(0), reason: why);
              }
            }
            // The flat's carcass flat on the road, as wide as the tyre
            // bulged and no wider than that.
            final carcass = wheelStatePieces(w, arch, TyreState.flat).last;
            expect(carcass.wheel, isFalse, reason: why);
            final cb = carcass.mesh.bounds;
            expect(
              carcass.position.y + cb[1],
              closeTo(flat, 1e-6),
              reason: '$why: its fold on the road',
            );
            expect(cb[5] - cb[2], greaterThan(w.width), reason: why);
            expect(
              cb[5] - cb[2],
              lessThan(w.width * (1 + WheelSpec.flatBulge) + 0.01),
              reason: why,
            );
          }
        }
        final w = CarKit.wheelsOf(plainCar(b.id));
        final drops = tyreDrops(w);
        rows.add(
          '${b.id}: flat ${(drops[TyreState.flat]! * 1000).round()} mm, '
          'bare rim ${(drops[TyreState.rim]! * 1000).round()} mm',
        );
      }
      // ignore: avoid_print
      print(rows.join('\n'));
    });

    test('at the extremes too: size, width, offset, camber, ride, brakes', () {
      const extremes = <Map<String, String>>[
        {'wheelSize': '12', 'tyreWidth': '135', 'offset': 'in20'},
        {'wheelSize': '17', 'tyreWidth': '195', 'offset': 'out10'},
        {'ride': 'slammed', 'camber': 'stance', 'wheelSize': '14'},
        {'ride': 'lifted', 'wheelSize': '15', 'tyre': 'mudLug'},
        {'camber': 'extreme', 'offset': 'out20', 'wheelSize': '14'},
        {'brakes': 'big', 'wheelSize': '15', 'rim': 'spoke5'},
        {'tyre': 'stretched', 'wheelSize': '16'},
      ];
      for (final b in carBodies) {
        for (final e in extremes) {
          final d = CarKit.repair(CarDesign(parts: {'body': b.id, ...e}));
          final w = CarKit.wheelsOf(d);
          final drops = tyreDrops(w);
          final why = '${b.id} $e';
          expect(drops[TyreState.flat], greaterThan(0.005), reason: why);
          expect(
            drops[TyreState.rim],
            greaterThan(drops[TyreState.flat]!),
            reason: why,
          );
        }
      }
    });
  });

  group('on the car', () {
    for (final b in carBodies) {
      test('${b.id}: a flat and a bare rim, every wheel on the road', () async {
        final d = plainCar(b.id).copyWith(tyres: _popped);
        final m = buildCarModel(d);
        final names = {for (final p in m.pieces) p.name};
        expect(names, contains('wheel.front.right.flat'));
        expect(names, contains('tyre.front.right.flat'));
        expect(names, contains('wheel.rear.right.rim'));
        expect(names, contains('wheel.front.left'));
        expect(names, isNot(contains('wheel.front.right')));
        expect(names, isNot(contains('wheel.rear.right')));
        // The body leans down on that side; every wheel still on the
        // road (within a centimetre: the lean is a plane's best fit and
        // turns the tyres a little).
        expect(m.tyreLean.isNone, isFalse);
        final car = await instantiateCar(m);
        final low = _lowestByWheel(car.root);
        expect(low.keys.toSet(), tyreWheels.toSet(), reason: b.id);
        for (final e in low.entries) {
          expect(e.value, closeTo(0, 0.01), reason: '${b.id} ${e.key}');
        }
        // All good: no lean, the car as it was.
        final plain = buildCarModel(plainCar(b.id));
        expect(plain.tyreLean.isNone, isTrue);
        final c2 = await instantiateCar(plain);
        for (final e in _lowestByWheel(c2.root).entries) {
          expect(e.value, closeTo(0, 1e-6), reason: '${b.id} ${e.key}');
        }
        // Steering and rolling still turn the popped wheels.
        car.steer(0.3);
        car.roll(1);
        final fr = car.root.byName()['wheel.front.right.flat']!;
        expect(fr.rotation.w, isNot(closeTo(1, 1e-6)));
        // The damage keeps clear of the good tyres whatever the tyres
        // (every stage the same on a flat as on a good tyre).
        final dm = buildCarModel(
          damageAll(plainCar(b.id), DamageStage.wrecked),
        );
        final dp = buildCarModel(
          damageAll(
            plainCar(b.id),
            DamageStage.wrecked,
          ).copyWith(tyres: _popped),
        );
        final a = {
          for (final p in dm.pieces)
            if (p.stage > 0) p.name: p.mesh.positions,
        };
        final c = {
          for (final p in dp.pieces)
            if (p.stage > 0) p.name: p.mesh.positions,
        };
        expect(c.keys.toSet(), a.keys.toSet(), reason: b.id);
        for (final k in a.keys) {
          expect(c[k], a[k], reason: '${b.id} $k');
        }
      });
    }
  });

  group('the .glb', () {
    for (final b in carBodies) {
      for (final (kind, d0) in [
        ('plain', plainCar(b.id)),
        ('kitted', kittedCar(b.id)),
      ]) {
        test('${b.id} $kind: every state of every wheel, switched', () async {
          final why = '${b.id} $kind';
          final d = d0.copyWith(tyres: _popped);
          final m = buildCarModel(d);
          final glb = exportCarGlb(m);
          final json = glbJson(glb)!;
          final extras = json['extras'] as Map;
          final t = extras['tyres'] as Map;
          expect(t['states'], ['good', 'flat', 'rim']);
          final wheels = t['wheels'] as Map;
          expect(wheels.keys.toSet(), tyreWheels.toSet(), reason: why);
          final drops = tyreDrops(CarKit.wheelsOf(m.design));
          final names = {
            for (final n in json['nodes'] as List) (n as Map)['name'] as String,
          };
          for (final e in wheels.entries) {
            final w = e.value as Map;
            expect(w['state'], _popped[e.key] ?? 'good', reason: why);
            final nodes = w['nodes'] as Map;
            for (final s in TyreState.values) {
              final list = (nodes[s.name] as List).cast<String>();
              expect(list, contains(wheelPieceName(e.key, s)));
              if (s == TyreState.flat) {
                expect(list, contains(flatTyreName(e.key)));
              }
              for (final n in list) {
                expect(names, contains(n), reason: '$why ${e.key} $n');
              }
              expect(
                (w['drop'] as Map)[s.name],
                closeTo(drops[s]!, 1e-4),
                reason: why,
              );
            }
            expect((w['rimContacts'] as List).length, 2);
          }
          // Each wheel piece's extras: its wheel, its state; a flat's
          // carcass does not roll; the hidden states hidden.
          for (final n in (json['nodes'] as List).cast<Map>()) {
            final tp = tyrePieceOf(n['name'] as String);
            if (tp == null) continue;
            final ex = n['extras'] as Map;
            expect(ex['tyreWheel'], tp.$1);
            expect(ex['tyreState'], tp.$2.name);
            final now = TyreState.of(_popped[tp.$1]);
            expect(ex['visible'] == false, tp.$2 != now, reason: n['name']);
            if ((n['name'] as String).startsWith('tyre.')) {
              expect(ex['rolls'], false);
            } else {
              expect(ex['wheel'], true);
            }
          }
          // The sparks' flipbooks and the marks a game reads.
          final sparks = (t['sparks'] as Map)['effects'] as Map;
          expect(sparks.keys, ['light', 'steady', 'shower']);
          final images = [
            for (final i in json['images'] as List) (i as Map)['name'],
          ];
          for (final fx in roadEffects) {
            expect(images, contains('sparks:${fx.name}'));
          }
          // Each strength from the side and end on, every one as fine
          // as the others, its picture in the file; and how to stand
          // them at a contact.
          final all = t['sparks'] as Map;
          final ends = all['endEffects'] as Map;
          expect(ends.keys, sparks.keys);
          final place = all['place'] as Map;
          for (final set in [sparks, ends]) {
            for (final s in set.values.cast<Map>()) {
              expect(images, contains(s['image']), reason: '$why $s');
              expect(
                s['frameWidth'],
                (s['billboardMetres'] as num) *
                    (place['pixelsPerMetre'] as num),
              );
              expect(
                (s['columns'] as int) * (s['rows'] as int),
                greaterThanOrEqualTo(s['frameCount'] as int),
              );
              // On the road: the foot of the drawing, up from the
              // frame's bottom edge by the room under it.
              final fx = roadEffects.firstWhere(
                (f) => f.name == (s['effect'] as Map)['name'],
              );
              expect(
                (1 - ((s['pivot'] as List)[1] as num)) * s['frameHeight'],
                closeTo(fx.frameRoom.bottom, 1e-9),
                reason: 'on the road',
              );
              expect(s['anchor'], 'rimContact');
              expect(s['aimDegrees'], set == sparks ? 180 : null);
            }
          }
          expect(all['from'], 'rimContacts');
          for (final part in ['upright', 'flat', 'end']) {
            final p = place[part] as Map;
            expect(all[p['effects']], isNotNull, reason: part);
            expect(p['how'], isNotEmpty);
          }
          expect((place['upright'] as Map)['out'], greaterThan(0));
          expect((place['flat'] as Map)['lift'], greaterThan(0));
          // (The end-on picture stands clear of the wheel: the bare
          // rim's radius back.)
          for (final w in (t['wheels'] as Map).values.cast<Map>()) {
            expect((place['end'] as Map)['back'], (w['radius'] as Map)['rim']);
          }
          expect(t['marks'], {'flat': 'flat', 'rim': 'rimScrape'});
          for (final mark in (t['marks'] as Map).values) {
            expect(SkidMark.values.map((v) => v.name), contains(mark));
            for (final set in skidSets) {
              expect(set.marks.map((v) => v.name), contains(mark));
            }
          }
          // The hidden states are not in the file's triangles.
          final shown = carExportTriangles(m);
          expect(extras['triangles'], shown, reason: why);

          // Read back and switched: the same meshes as each design's own
          // file shows.
          final loaded = await loadGltfModel(glb, name: why);
          final sw = CarGlbSwitches(loaded.node, glb);
          expect(sw.tyreWheels.toSet(), tyreWheels.toSet());
          expect(sw.tyres['front.right'], TyreState.flat);
          for (final states in [
            const <String, TyreState>{},
            {for (final w in tyreWheels) w: TyreState.rim},
            {'front.left': TyreState.flat, 'rear.left': TyreState.rim},
          ]) {
            sw.tyres = states;
            final own = d0.copyWith(
              tyres: {for (final e in states.entries) e.key: e.value.name},
            );
            final ownGlb = exportCarGlb(buildCarModel(own));
            final ownLoaded = await loadGltfModel(ownGlb, name: 'own');
            CarGlbSwitches(ownLoaded.node, ownGlb);
            final a = _shown(loaded.node), o = _shown(ownLoaded.node);
            expect(a, o, reason: '$why $states');
            for (final w in tyreWheels) {
              expect(
                sw.tyreDrop(w),
                closeTo(drops[states[w] ?? TyreState.good]!, 1e-4),
              );
            }
          }
          sw.tyres = const {};
          expect(sw.tyreLean.isNone, isTrue);
          sw.setTyre('rear.left', TyreState.rim);
          expect(sw.tyreLean.down, greaterThan(0));
        }, timeout: const Timeout(Duration(minutes: 5)));
      }
    }

    test('without every state: only the design\'s, nothing hidden', () {
      final d = plainCar('keiTruck').copyWith(tyres: _popped);
      final glb = exportCarGlb(buildCarModel(d), damage: false);
      final json = glbJson(glb)!;
      final t = (json['extras'] as Map)['tyres'] as Map;
      for (final e in (t['wheels'] as Map).entries) {
        final nodes = (e.value as Map)['nodes'] as Map;
        expect(nodes.keys, [(e.value as Map)['state']]);
      }
      for (final n in (json['nodes'] as List).cast<Map>()) {
        if (tyrePieceOf(n['name'] as String) == null) continue;
        expect((n['extras'] as Map)['visible'], isNull);
      }
      // (A bare rim shown: its sparks still in it.)
      expect(t['sparks'], isNotNull);
    });
  });
}
