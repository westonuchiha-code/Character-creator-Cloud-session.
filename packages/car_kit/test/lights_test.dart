// The lights (step 9): which lamp each piece is, the switches' states,
// the lit and unlit looks (two pages made once; a switch swaps a node's
// surface, nothing is painted or uploaded), lamps set back behind their
// rims, the underglow and under-dash glow (slots, fit rules, tubes, the
// patch on the ground), JSON, the game data, the triangle budget; and
// every glow on every body drawn in order with no coplanar layers.
import 'dart:convert';
import 'dart:math' as math;

import 'package:car_kit/car_kit.dart';
import 'package:car_kit/src/geometry.dart' show Tex;
import 'package:car_kit/src/paint/page.dart' show Atlas;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter_test/flutter_test.dart';

CarDesign _car(String body, [Map<String, String> parts = const {}]) =>
    CarKit.repair(CarDesign(parts: {'body': body, ...parts}));

CarModel _build(String body, [Map<String, String> parts = const {}]) =>
    buildCarModel(_car(body, parts));

/// The lamps of [m]'s pieces.
Set<CarLamp> _lamps(CarModel m) => {for (final p in m.pieces) ?p.lamp};

const _glowAll = {'underglow': 'full', 'dashGlow': 'on'};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('lamps', () {
    test('pieces are named by what they do', () {
      expect(CarLamp.of('light.head.right'), const CarLamp(LampKind.head, 1));
      expect(
        CarLamp.of('light.head.left.high'),
        const CarLamp(LampKind.high, -1),
      );
      expect(
        CarLamp.of('light.head.left.ind'),
        const CarLamp(LampKind.indicator, -1),
      );
      expect(CarLamp.of('light.tail.right'), const CarLamp(LampKind.tail, 1));
      expect(
        CarLamp.of('light.tail.right.rev'),
        const CarLamp(LampKind.reverse, 1),
      );
      expect(CarLamp.of('light.fog.left'), const CarLamp(LampKind.fog, -1));
      expect(CarLamp.of('light.pods'), const CarLamp(LampKind.fog));
      expect(CarLamp.of('light.roof'), const CarLamp(LampKind.roof));
      expect(CarLamp.of('dials'), const CarLamp(LampKind.dash));
      expect(CarLamp.of('dash.dials'), const CarLamp(LampKind.dash));
      expect(CarLamp.of('dash.pod.dials'), const CarLamp(LampKind.dash));
      expect(CarLamp.of('glow.under'), const CarLamp(LampKind.glow));
      expect(CarLamp.of('glow.dash'), const CarLamp(LampKind.dashGlow));
      for (final none in [
        'glow.ground',
        'lamp.head.right',
        'lens.head.right',
        'dash',
        'body',
      ]) {
        expect(CarLamp.of(none), isNull, reason: none);
      }
    });

    test('every body: heads, indicators, tails, reverse lamps, dials', () {
      for (final b in carBodies) {
        final l = _lamps(_build(b.id));
        for (final side in [1, -1]) {
          for (final k in [
            LampKind.head,
            LampKind.indicator,
            LampKind.tail,
            LampKind.reverse,
          ]) {
            expect(l, contains(CarLamp(k, side)), reason: '${b.id} $k $side');
          }
        }
        expect(l, contains(const CarLamp(LampKind.dash)), reason: b.id);
      }
    });

    test('each headlamp and taillamp option has its lamps, both sides', () {
      for (final b in ['hotHatch', 'keiVan']) {
        for (final h in Headlights.values) {
          final d = _car(b, {'headlights': h.name});
          if (Headlights.of(d) != h) continue;
          final l = _lamps(buildCarModel(d));
          for (final side in [1, -1]) {
            expect(l, contains(CarLamp(LampKind.head, side)), reason: '$h');
            // (A twin set: its inner lamp is the high beam, no indicator.)
            expect(
              l,
              contains(
                CarLamp(
                  h == Headlights.roundTwin
                      ? LampKind.high
                      : LampKind.indicator,
                  side,
                ),
              ),
              reason: '$b $h',
            );
          }
        }
        for (final t in Taillights.values) {
          final l = _lamps(_build(b, {'taillights': t.name}));
          for (final side in [1, -1]) {
            for (final k in [
              LampKind.tail,
              LampKind.indicator,
              LampKind.reverse,
            ]) {
              expect(l, contains(CarLamp(k, side)), reason: '$b $t $k');
            }
          }
        }
      }
      expect(
        _lamps(_build('hotHatch', {'fogLamps': 'roundYellow'})),
        containsAll(const [
          CarLamp(LampKind.fog, 1),
          CarLamp(LampKind.fog, -1),
        ]),
      );
      expect(
        _lamps(_build('hotHatch', {'roofRack': 'lightBar'})),
        contains(const CarLamp(LampKind.roof)),
      );
      expect(
        _lamps(_build('hotHatch', {'dash': 'gaugePod'})),
        contains(const CarLamp(LampKind.dash)),
      );
    });

    test('lenses are set back behind their rims, never flat stickers', () {
      for (final h in Headlights.values) {
        for (final t in Taillights.values) {
          final m = _build('hotHatch', {
            'headlights': h.name,
            'taillights': t.name,
          });
          for (final p in m.pieces) {
            final l = p.lamp;
            if (l == null || p.name.startsWith('light.fog')) continue;
            if (l.kind == LampKind.dash || l.kind == LampKind.roof) continue;
            if (l.kind == LampKind.glow || l.kind == LampKind.dashGlow) {
              continue;
            }
            final head =
                l.kind == LampKind.head ||
                l.kind == LampKind.high ||
                (l.kind == LampKind.indicator && p.name.contains('head'));
            final mount =
                m.mounts.find(
                      head ? MountKind.headSocket : MountKind.tailSocket,
                      l.side > 0 ? CarSide.right : CarSide.left,
                    )!
                    as OpeningMount;
            final n = mount.facing.normalized();
            final c = mount.centre + Vector3(0, m.lift, 0);
            // (A pod or a whole front stands before the nose on a panel
            // of its own: its lenses are behind its own bright rim, as
            // deep.)
            var rim = 0.0;
            if (head && h.cheek) {
              final ring = m.pieces.firstWhere(
                (x) => x.name == 'lamp.head.${l.side > 0 ? 'right' : 'left'}',
              );
              final rv = ring.mesh.positions;
              rim = double.negativeInfinity;
              for (var i = 0; i < rv.length; i += 3) {
                final q = Vector3(rv[i], rv[i + 1], rv[i + 2]) + ring.position;
                rim = math.max(rim, (q - c).dot(n));
              }
            }
            final v = p.mesh.positions;
            for (var i = 0; i < v.length; i += 3) {
              final q = Vector3(v[i], v[i + 1], v[i + 2]) + p.position;
              expect(
                (q - c).dot(n) - rim,
                lessThan(-0.01),
                reason: '${p.name} ($h, $t) sits in its socket',
              );
            }
          }
        }
      }
    });
  });

  group('switches', () {
    test('what each state lights', () {
      const head = CarLamp(LampKind.head, 1);
      const high = CarLamp(LampKind.high, 1);
      const tail = CarLamp(LampKind.tail, -1);
      const left = CarLamp(LampKind.indicator, -1);
      const right = CarLamp(LampKind.indicator, 1);
      expect(CarLights.off.level(head), LampLevel.off);
      expect(CarLights.off.level(tail), LampLevel.off);
      const park = CarLights(beam: Beam.parking);
      expect(park.level(head), LampLevel.off);
      expect(park.level(tail), LampLevel.dim);
      expect(park.level(const CarLamp(LampKind.dash)), LampLevel.full);
      expect(CarLights.night.level(head), LampLevel.low);
      expect(CarLights.night.level(high), LampLevel.off);
      expect(CarLights.night.level(tail), LampLevel.dim);
      const hi = CarLights(beam: Beam.high);
      expect(hi.level(head), LampLevel.full);
      expect(hi.level(high), LampLevel.full);
      // The brakes: bright, lights on or off.
      expect(const CarLights(brake: true).level(tail), LampLevel.full);
      expect(CarLights.night.copyWith(brake: true).level(tail), LampLevel.full);
      // Indicators flash on their side; hazards both; off between.
      const l = CarLights(indicate: Indicate.left);
      expect(l.level(left), LampLevel.full);
      expect(l.level(right), LampLevel.off);
      expect(l.copyWith(blink: false).level(left), LampLevel.off);
      const hz = CarLights(indicate: Indicate.hazard);
      expect(hz.level(left), LampLevel.full);
      expect(hz.level(right), LampLevel.full);
      expect(
        const CarLights(reverse: true)
            .level(const CarLamp(LampKind.reverse, 1)),
        LampLevel.full,
      );
      expect(
        const CarLights(fogs: true).level(const CarLamp(LampKind.fog)),
        LampLevel.full,
      );
      expect(
        const CarLights(roof: true).level(const CarLamp(LampKind.roof)),
        LampLevel.full,
      );
      const glow = CarLights(glow: true);
      expect(glow.level(const CarLamp(LampKind.glow)), LampLevel.full);
      expect(glow.level(const CarLamp(LampKind.dashGlow)), LampLevel.full);
      expect(glow.level(head), LampLevel.off);
    });

    test('lights JSON round trip; anything unknown is off', () {
      final r = math.Random(9);
      for (var i = 0; i < 60; i++) {
        final l = CarLights(
          beam: Beam.values[r.nextInt(Beam.values.length)],
          brake: r.nextBool(),
          reverse: r.nextBool(),
          indicate: Indicate.values[r.nextInt(Indicate.values.length)],
          blink: r.nextBool(),
          fogs: r.nextBool(),
          roof: r.nextBool(),
          dials: r.nextBool(),
          glow: r.nextBool(),
        );
        final back = CarLights.fromJson(jsonDecode(jsonEncode(l.toJson())));
        expect(back, l);
        expect(back.hashCode, l.hashCode);
      }
      expect(CarLights.fromJson(null), CarLights.off);
      expect(CarLights.fromJson({'beam': 'disco', 'brake': 1}), CarLights.off);
      expect(CarPose.shut.lights, CarLights.off);
      final p = CarPose.allOpen.withLights(CarLights.night);
      expect(p.lights, CarLights.night);
      expect(p.withPart('bonnet', 0).lights, CarLights.night);
      expect(p.of('door.right'), 1);
    });

    test('a car swaps surfaces only: two lit pages made once', () async {
      for (final body in ['hotHatch', 'keiTruck']) {
        final d = _car(body, {
          ..._glowAll,
          'fogLamps': 'square',
          'roofRack': 'lightBar',
          'dash': 'screen',
        });
        final car = await buildCar(d, lit: true);
        final m = car.model;
        final nodes = car.root.byName();
        Set<_Same> textures() => {
          for (final n in nodes.values)
            if (n.material?.texture case final t?) _Same(t),
        };
        final colours = {
          for (final p in m.pieces)
            p.name: List<int>.of(p.mesh.colors ?? const []),
        };
        final before = textures();
        // Off: every lamp in the car's own surfaces, no patch.
        for (final p in m.pieces) {
          if (p.ground) expect(nodes[p.name]!.visible, isFalse);
        }
        final surfaces = <Surface>{};
        final seen = <Surface>{};
        final r = math.Random(4);
        for (var i = 0; i < 300; i++) {
          car.lights = CarLights(
            beam: Beam.values[r.nextInt(4)],
            brake: r.nextBool(),
            reverse: r.nextBool(),
            indicate: Indicate.values[r.nextInt(4)],
            blink: r.nextBool(),
            fogs: r.nextBool(),
            roof: r.nextBool(),
            glow: r.nextBool(),
          );
          for (final n in nodes.values) {
            if (n.material case final s?) surfaces.add(s);
          }
        }
        // The same few looks, made once each, on the same pictures.
        expect(surfaces.length, lessThan(16), reason: body);
        final after = textures();
        expect(
          after.length,
          5,
          reason: '$body: page, cabin, two lit, the bay\'s picture',
        );
        expect(after.containsAll(before), isTrue);
        // Nothing was rebaked or repainted.
        for (final p in m.pieces) {
          expect(p.mesh.colors ?? const [], colours[p.name], reason: p.name);
        }
        // All on: every lamp lit; off again: as built.
        car.lights = const CarLights(
          beam: Beam.high,
          brake: true,
          reverse: true,
          indicate: Indicate.hazard,
          fogs: true,
          roof: true,
          glow: true,
        );
        for (final p in m.pieces) {
          final n = nodes[p.name]!;
          if (p.lamp != null) {
            expect(n.material!.lit, isFalse, reason: p.name);
            expect(n.material!.texture, isNotNull);
            seen.add(n.material!);
          }
          if (p.ground) {
            expect(n.visible, isTrue);
            expect(n.layer, -1);
            expect(n.material!.clear, isNotNull);
          }
        }
        // The glow tubes in the glow colour.
        expect(
          nodes['glow.under']!.material!.color,
          CarKit.channel('glow')!.valueIn(d),
        );
        car.pose = CarPose.allOpen;
        for (final p in m.pieces) {
          final n = nodes[p.name]!;
          if (p.lamp != null) expect(seen.contains(n.material), isFalse);
          if (p.ground) expect(n.visible, isFalse);
        }
        car.dispose();
      }
    });

    test('the lit page differs only in the lamps\' tiles', () {
      final m = _build('hotHatch', {'fogLamps': 'roundYellow'});
      final lamps = [
        Atlas.head,
        Atlas.tail,
        Atlas.fog,
        Atlas.roofLamp,
        Atlas.dash,
        Atlas.glowTube,
        // (A taxi's sign, a patrol car's beacons.)
        Atlas.sign,
        Atlas.signPlain,
        Atlas.signBand,
        Atlas.beacon,
        Atlas.beacon2,
      ];
      var changed = 0;
      for (var y = 0; y < m.pageSize; y++) {
        for (var x = 0; x < m.pageSize; x++) {
          final i = y * m.pageSize + x;
          if (m.page![i] == m.litPage![i]) continue;
          changed++;
          expect(
            lamps.any(
              (t) => x >= t.x && x < t.x + t.w && y >= t.y && y < t.y + t.h,
            ),
            isTrue,
            reason: 'texel $x, $y',
          );
        }
      }
      expect(changed, greaterThan(500));
      // The lit head and tail are brighter.
      double lum(List<int> px, Tex t, int size) {
        var s = 0.0;
        for (var y = t.y.toInt(); y < t.y + t.h; y++) {
          for (var x = t.x.toInt(); x < t.x + t.w; x++) {
            final c = px[y * size + x];
            s += (c >> 16 & 255) + (c >> 8 & 255) + (c & 255);
          }
        }
        return s;
      }

      for (final t in [Atlas.head, Atlas.tail]) {
        expect(
          lum(m.litPage!, t, m.pageSize),
          greaterThan(lum(m.page!, t, m.pageSize)),
        );
      }
      // The ground's fade: from strong to nothing.
      final f = Atlas.glowFade;
      final row = (f.y + f.h / 2).toInt() * m.pageSize;
      final a0 = m.page![row + f.x.toInt()] >>> 24;
      final a1 = m.page![row + (f.x + f.w - 1).toInt()] >>> 24;
      expect(a0, greaterThan(200));
      expect(a1, lessThan(8));
    });
  });

  group('underglow', () {
    test('slots, options and the glow colour', () {
      expect(CarKit.slot('underglow')!.options.map((o) => o.id), [
        'none',
        'sides',
        'full',
      ]);
      expect(CarKit.slot('dashGlow')!.options.map((o) => o.id), ['none', 'on']);
      expect(CarKit.slot('underglow')!.area, 'lights');
      final c = CarKit.channel('glow')!;
      expect(c.area, 'lights');
      expect(c.swatches.toSet().length, c.swatches.length);
    });

    test('fits every body; says why where it cannot', () {
      for (final b in carBodies) {
        for (final s in ['underglow', 'dashGlow']) {
          for (final o in CarKit.slot(s)!.options) {
            expect(CarKit.fitProblem(o, b), isNull, reason: '${b.id} $o');
          }
        }
        final d = _car(b.id, _glowAll);
        expect(CarKit.validate(d), isEmpty, reason: b.id);
        expect(d.parts['underglow'], 'full');
      }
      final none = CarMounts([]);
      expect(fitUnderglow(none, Underglow.sides), 'Needs sills');
      expect(fitDashGlow(none), 'Needs a cabin');
      expect(fitUnderglow(none, Underglow.none), isNull);
      // A short sill; one too near the ground.
      LineMount sill(double len, double gh) => LineMount(
        MountKind.sill,
        CarSide.right,
        line: [Vector3(len / 2, gh + 0.04, 0.6), Vector3(-len / 2, gh, 0.6)],
        outward: Vector3(0, 0, 1),
        groundHeight: gh,
      );
      expect(
        fitUnderglow(CarMounts([sill(0.4, 0.15)]), Underglow.sides),
        contains('600 mm'),
      );
      expect(
        fitUnderglow(CarMounts([sill(1.4, 0.04)]), Underglow.sides),
        contains('under the sills'),
      );
      // Full: room at the ends too (no arches or bumpers: none).
      expect(
        fitUnderglow(CarMounts([sill(1.4, 0.15)]), Underglow.sides),
        isNull,
      );
      expect(
        fitUnderglow(CarMounts([sill(1.4, 0.15)]), Underglow.full),
        contains('front wheels'),
      );
      // A design asking for it where it cannot go is repaired.
      final unknown = CarKit.validate(
        CarDesign(parts: {'body': 'hotHatch', 'underglow': 'disco'}),
      );
      expect(unknown, isNotEmpty);
    });

    test('tubes under the body, between the wheels; patch on the ground', () {
      for (final b in carBodies) {
        for (final u in [Underglow.sides, Underglow.full]) {
          for (final ride in ['stock', 'slammed', 'lifted']) {
            final m = _build(b.id, {'underglow': u.name, 'ride': ride});
            final tube = m.pieces.firstWhere((p) => p.name == 'glow.under');
            final ground = m.pieces.firstWhere((p) => p.ground);
            final tb = tube.mesh.bounds;
            // Under the body: the tubes' tops below the sills' bottom.
            final sill =
                m.mounts.find(MountKind.sill, CarSide.right)! as LineMount;
            expect(
              tb[4] + tube.position.y,
              lessThan(sill.groundHeight + m.lift - 0.003),
              reason: '${b.id} $u $ride',
            );
            // Inside the body's width.
            expect(tb[5], lessThan(b.width / 2), reason: b.id);
            expect(tb[2], greaterThan(-b.width / 2), reason: b.id);
            // The patch lies on the ground, whatever the ride height.
            final gb = ground.mesh.bounds;
            expect(gb[1] + ground.position.y, closeTo(glowGroundY, 1e-6));
            expect(gb[4] + ground.position.y, closeTo(glowGroundY, 1e-6));
            expect(ground.extra, isTrue);
            // Clear of the wheels' tyres along the car.
            for (final a in m.mounts.arches) {
              final hub = a.hub.x;
              for (var i = 0; i < tube.mesh.positions.length; i += 3) {
                final x = tube.mesh.positions[i] + tube.position.x;
                final z = tube.mesh.positions[i + 2] + tube.position.z;
                // (Near a wheel's track: outside its reach.)
                if ((z.abs() - a.hub.z.abs()).abs() < a.wheelWidth) {
                  expect(
                    (x - hub).abs(),
                    greaterThan(a.wheelRadius + 0.02),
                    reason: '${b.id} $u $ride',
                  );
                }
              }
            }
          }
        }
      }
    });

    test('the rear tube keeps clear of the tail pipe', () {
      for (final ex in ['singleRound', 'twin', 'oval', 'stock']) {
        final m = _build('hotHatch', {'underglow': 'full', 'exhaust': ex});
        final pipe = m.pieces.firstWhere((p) => p.name == 'exhaust');
        final tube = m.pieces.firstWhere((p) => p.name == 'glow.under');
        final pb = pipe.mesh.bounds;
        // The tube's points near the tail pipe's x stay out of its z.
        final v = tube.mesh.positions;
        for (var i = 0; i < v.length; i += 3) {
          final x = v[i] + tube.position.x, z = v[i + 2] + tube.position.z;
          if (x < pb[0] + pipe.position.x - 0.05) continue;
          if (x > pb[3] + pipe.position.x + 0.05) continue;
          final inPipe =
              z > pb[2] + pipe.position.z - 0.01 &&
              z < pb[5] + pipe.position.z + 0.01;
          // (Only the part of the pipe out at the tail: its run under
          // the floor is further in.)
          if (inPipe && x < -1.2) {
            final y = v[i + 1] + tube.position.y;
            expect(
              y,
              isNot(inInclusiveRange(pb[1] - 0.02, pb[4] + 0.02)),
              reason: '$ex at $x, $z',
            );
          }
        }
      }
    });

    test('design JSON round trip with the glow', () {
      final d = _car('hotHatch', _glowAll).copyWith(
        colors: {..._car('hotHatch', _glowAll).colors, 'glow': 0xFFFF3CC8},
      );
      final back = CarDesign.fromJson(jsonDecode(jsonEncode(d.toJson())));
      expect(back, d);
      expect(Underglow.of(back), Underglow.full);
      expect(DashGlow.of(back), DashGlow.on);
      expect(CarKit.channel('glow')!.valueIn(back), 0xFFFF3CC8);
      // A shuffle of the lights' area picks from them too.
      final seen = <String>{};
      for (var s = 0; s < 40; s++) {
        final x = CarKit.shuffle(d, 'lights', s);
        expect(CarKit.validate(x), isEmpty);
        seen.add(x.parts['underglow']!);
      }
      expect(seen, {'none', 'sides', 'full'});
    });
  });

  group('game data', () {
    test('which lights exist, where, which way, what colour', () {
      final m = _build('hotHatch', {
        ..._glowAll,
        'fogLamps': 'roundYellow',
        'roofRack': 'podRack',
      });
      final g = jsonDecode(jsonEncode(m.gameData)) as Map<String, dynamic>;
      final lights = (g['lights'] as List).cast<Map<String, dynamic>>();
      final kinds = {for (final l in lights) l['kind']};
      expect(
        kinds,
        containsAll([
          'head',
          'indicator',
          'tail',
          'brake',
          'reverse',
          'fog',
          'roof',
          'dash',
          'underglow',
          'dashGlow',
        ]),
      );
      for (final l in lights) {
        final p = (l['position'] as List).cast<num>();
        final dir = (l['direction'] as List).cast<num>();
        final kind = l['kind'];
        if (kind == 'head' || kind == 'fog') {
          expect(p[0], greaterThan(1.2), reason: '$kind in front');
          expect(dir[0], greaterThan(0.8), reason: '$kind shines forward');
        }
        if (kind == 'tail' || kind == 'brake' || kind == 'reverse') {
          expect(p[0], lessThan(-1.2), reason: '$kind at the back');
          expect(dir[0], lessThan(-0.5), reason: '$kind shines back');
        }
        if (kind == 'underglow') expect(l['color'], m.glowColor);
        expect((l['color'] as int) >>> 24, 255);
      }
      // Both sides' head and tail lamps.
      for (final k in ['head', 'tail', 'indicator', 'reverse']) {
        expect(
          {
            for (final l in lights)
              if (l['kind'] == k) l['side'],
          },
          {1, -1},
          reason: k,
        );
      }
      final glow = g['glow'] as Map<String, dynamic>;
      expect(glow['underglow'], 'full');
      expect(glow['dash'], true);
      expect(glow['color'], CarKit.channel('glow')!.start);
      // Without the options: no glow lights.
      final plain = _build('hotHatch').gameData;
      expect(
        (plain['lights']! as List).where(
          (l) => (l as Map)['kind'] == 'underglow',
        ),
        isEmpty,
      );
      expect((plain['glow']! as Map)['underglow'], 'none');
    });
  });

  group('budget', () {
    test('lamps and glow stay small', () {
      for (final b in carBodies) {
        final stock = _build(b.id).triangleCount;
        final glow = _build(b.id, _glowAll);
        final n = glow.triangleCount - stock;
        // ignore: avoid_print
        print('${b.id}: stock $stock, full glow + under-dash +$n');
        expect(n, lessThan(330), reason: b.id);
        // The patch alone (drawn only while the glow is on).
        final patch = glow.pieces
            .where((p) => p.ground)
            .fold(0, (a, p) => a + p.mesh.triangleCount);
        expect(patch, lessThan(40), reason: b.id);
        expect(stock, lessThan(3400), reason: b.id);
      }
    });
  });

  test('every glow on every body draws in order', () async {
    const limit = 15;
    final bad = <String>[];
    final out = StringBuffer();
    for (final b in carBodies) {
      for (final parts in [
        {'underglow': 'sides', 'dashGlow': 'on'},
        {'underglow': 'full', 'exhaust': 'twin', 'skidPlates': 'plates'},
        if (b.id == 'hotHatch') ...[
          {
            'underglow': 'full',
            'spareWheel': 'under',
            'bumperF': 'aero',
            'bumperR': 'diffuser',
            'skirts': 'aero',
            'ride': 'slammed',
          },
          {
            'underglow': 'sides',
            'exhaust': 'sideExit',
            'skirts': 'stepBar',
            'ride': 'lifted',
          },
        ],
      ]) {
        final d = _car(b.id, parts);
        final car = await buildCar(d);
        final scene = Scene(sky: 0xFF000000)..root.add(car.root);
        car.pose = CarPose.shut.withLights(
          const CarLights(beam: Beam.high, glow: true, brake: true),
        );
        final name = '${b.id}.${parts.values.join('.')}';
        final r = flushCheck(name, scene, subject: car.root);
        r.coplanar = coplanarLayers(car.root).values.fold(0.0, (a, b) => a + b);
        // And from under the car (the ground's light put away: seen from
        // below the ground, it is in front of everything).
        final nodes = car.root.byName();
        for (final p in car.model.pieces) {
          if (p.ground) nodes[p.name]!.visible = false;
        }
        final under = flushCheck(
          '$name.under',
          scene,
          subject: car.root,
          views: flushViews(pitches: const [0.8], turns: 8),
        );
        out.writeln(
          '$name\t${r.per10k.toStringAsFixed(1)}\t'
          '${under.per10k.toStringAsFixed(1)}\t'
          '${(r.coplanar * 1e4).toStringAsFixed(1)}',
        );
        if (r.per10k > limit || r.coplanar > 0) bad.add('$r');
        if (under.per10k > limit) bad.add('$under');
        car.dispose();
      }
    }
    // ignore: avoid_print
    print(out);
    expect(bad, isEmpty);
  }, timeout: const Timeout(Duration(minutes: 10)));
}

/// An image by identity (two lit-page uploads are two pictures).
class _Same {
  _Same(this.i);
  final Object i;
  @override
  bool operator ==(Object o) => o is _Same && identical(o.i, i);
  @override
  int get hashCode => identityHashCode(i);
}
