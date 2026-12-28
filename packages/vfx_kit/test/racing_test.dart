import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:test/test.dart';
import 'package:vfx_kit/vfx_kit.dart';

void main() {
  test('racing effects reach the export and read back', () {
    final dir = Directory.systemTemp.createTempSync('racing_fx');
    addTearDown(() => dir.deleteSync(recursive: true));
    expect(racingEffects, isNotEmpty);
    for (final fx in racingEffects) {
      expect(vfxLibrary, contains(fx), reason: fx.name);
      // The sheet and its data, as every other effect's.
      final size = racingFrame(fx);
      final file = exportEffect(fx, dir.path, drawnSize: size);
      expect(file.existsSync(), isTrue, reason: fx.name);
      expect(file.lengthSync(), greaterThan(100), reason: fx.name);
      final j = jsonDecode(
        File('${dir.path}/${fx.name}.vfx.json').readAsStringSync(),
      ) as Map<String, Object?>;
      expect(j['name'], fx.name);
      expect(j['loop'], fx.loop, reason: fx.name);
      expect(j['aimDegrees'], fx.aimDegrees, reason: fx.name);
      // (Read back as particles a game can emit itself.)
      final again = VfxEffect.fromJson(
        jsonDecode(jsonEncode(fx.toJson())) as Map<String, Object?>,
      );
      expect(again.toJson(), fx.toJson(), reason: fx.name);
    }
  });

  test('racing rigs: every card is a library effect, and they read back', () {
    final dir = Directory.systemTemp.createTempSync('racing_rigs');
    addTearDown(() => dir.deleteSync(recursive: true));
    final names = {for (final fx in vfxLibrary) fx.name};
    final rigs = racingRigs;
    expect(rigs.map((r) => r.name).toSet().length, rigs.length);
    for (final rig in rigs) {
      expect(rig.cards, isNotEmpty, reason: rig.name);
      for (final c in rig.cards) {
        expect(names, contains(c.effect), reason: rig.name);
        // What points somewhere says where.
        if (c.facing != RacingFacing.upright &&
            c.facing != RacingFacing.ground) {
          expect(c.dir, isNotNull, reason: '${rig.name} ${c.effect}');
        }
      }
      for (final t in rig.trails) {
        expect(names, contains(t.effect), reason: rig.name);
        expect(t.every, greaterThan(0), reason: rig.name);
      }
      final file = exportRacingRig(rig, dir.path);
      final j = jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
      expect(j['format'], 'vfx-racing-rig/1');
      expect(j['seat'], rig.seat);
      final again = RacingRig.fromJson(j);
      expect(jsonEncode(again.toJson()), jsonEncode(rig.toJson()));
    }
    // Every kind the job asked for has a rig.
    for (final seat in ['panel', 'pipe', 'under', 'tyre', 'scrape', 'wreck']) {
      expect(rigs.any((r) => r.seat == seat), isTrue, reason: seat);
    }
  });

  test('racing effects: each names its car anchor', () {
    for (final fx in racingEffects) {
      expect(racingAnchors, contains(fx.anchorName), reason: fx.name);
      expect(sidecar(fx)['anchor'], fx.anchorName, reason: fx.name);
      if (fx.name != 'debris_sparks' && !fx.name.startsWith('wreck_')) {
        expect(fx.anchorName, racingAnchorOf(fx.name), reason: fx.name);
      }
    }
    expect(racingAnchorOf('car_steam_light'), 'bonnet');
    expect(racingAnchorOf('nitro_flame_heavy'), 'exhaust');
    expect(racingAnchorOf('backfire_pop_end'), 'exhaust');
    expect(racingAnchorOf('spray_snow_end'), 'tyreContact');
    expect(racingAnchorOf('scrape_sparks_light_end'), 'scrape');
    expect(racingAnchorOf('washer_jet'), 'washer');
    expect(debrisSparks.anchorName, 'impact');
    expect(wreckFlash.anchorName, 'wreck');
  });

  test('racing rigs: seats, aims, timing, light and strengths', () {
    const seats = {
      'panel',
      'pipe',
      'under',
      'tyre',
      'scrape',
      'impact',
      'wreck',
    };
    final byName = {for (final fx in vfxLibrary) fx.name: fx};
    for (final rig in racingRigs) {
      final why = rig.name;
      expect(rig.name, startsWith('racing_rig_'), reason: why);
      expect(seats, contains(rig.seat), reason: why);
      for (final c in rig.cards) {
        if (c.dir case final d?) {
          expect(d, hasLength(3), reason: why);
          final len = math.sqrt(d[0] * d[0] + d[1] * d[1] + d[2] * d[2]);
          // (A way to point, not always of unit length: normalise it.)
          expect(len, greaterThan(0.5), reason: why);
        }
        expect(c.scale, greaterThan(0), reason: why);
        expect(c.opacity, inInclusiveRange(0, 1), reason: why);
        expect(c.frame, greaterThanOrEqualTo(0), reason: why);
        expect(c.delay, greaterThanOrEqualTo(0), reason: why);
        expect(c.fadeIn, greaterThanOrEqualTo(0), reason: why);
        // (A one-shot rig's cards start before it ends.)
        if (rig.duration case final d?) {
          expect(c.delay, lessThan(d), reason: '$why ${c.effect}');
        }
      }
      // What is dropped along the path plays once where it lands.
      for (final t in rig.trails) {
        expect(byName[t.effect]!.loop, isFalse, reason: '$why ${t.effect}');
        expect(t.jitter, greaterThanOrEqualTo(0), reason: why);
      }
      // A light flickers in steps and says how strong it is by day and
      // at night (the game picks, or blends them).
      if (rig.light case final l?) {
        expect(l.flicker, isNotEmpty, reason: why);
        expect(l.fps, greaterThan(0), reason: why);
        expect(l.range, greaterThan(0), reason: why);
        final j = rig.toJson();
        expect((j['strength'] as Map).keys, containsAll(['day', 'night']));
        expect(j['lightLoops'], rig.duration == null, reason: why);
        expect(rig.night.light, greaterThan(rig.day.light), reason: why);
      } else {
        expect(rig.toJson().containsKey('strength'), isFalse, reason: why);
      }
      expect(rig.toJson()['loop'], rig.duration == null, reason: why);
      // Only the explosion hands over (to the wreck's fire), within its
      // own time.
      if (rig.handOver case final h?) {
        expect(rig.seat, 'wreck', reason: why);
        expect(h['at'] as num, lessThanOrEqualTo(rig.duration!));
        expect(h['to'], contains('fire'));
      }
      // The same call always gives the same rig.
      expect(
        jsonEncode(RacingRig.fromJson(rig.toJson()).toJson()),
        jsonEncode(rig.toJson()),
        reason: why,
      );
    }
    expect(wreckExplosionRig().handOver, isNotNull);
    // A rig that plays once is not over before its last card is.
    for (final r in racingRigs) {
      final d = r.duration;
      if (d == null) continue;
      for (final c in r.cards) {
        final fx = byName[c.effect]!;
        if (fx.loop) continue;
        expect(
          d,
          greaterThanOrEqualTo(c.delay + fx.duration - 1e-9),
          reason: '${r.name} ${c.effect}',
        );
      }
    }
  });

  test('racing rigs: every kind at every strength', () {
    final names = {for (final r in racingRigs) r.name};
    for (final s in racingStrengths) {
      expect(names, contains('racing_rig_tyre_smoke_$s'));
      expect(names, contains('racing_rig_scrape_sparks_$s'));
      for (final g in sprayGrounds) {
        expect(names, contains('racing_rig_tyre_spray_${g}_$s'));
      }
      for (final k in boostKinds) {
        expect(racingRigs.where((r) => r.name.contains('${k}_$s')), isNotEmpty);
      }
      for (final k in racingSmokeKinds) {
        expect(
          racingRigs.where((r) => r.name.contains(k) && r.name.contains(s)),
          hasLength(4),
          reason: '$k $s: panel, moving, pipe, under',
        );
      }
    }
    for (final k in debrisKinds) {
      expect(names, contains('racing_rig_impact_debris_$k'));
    }
    expect(names, contains('racing_rig_wreck_explosion'));
    expect(() => sprayRig('dirt', strength: 'huge'), throwsArgumentError);
    expect(() => sprayRig('lava'), throwsArgumentError);
    expect(() => tyreSmokeRig('huge'), throwsArgumentError);
    expect(() => debrisRig('wood'), throwsArgumentError);
  });

  test('spray strengths: medium as drawn, light smaller, heavy bigger', () {
    for (final g in sprayGrounds) {
      final l = sprayRig(g, strength: 'light');
      final m = sprayRig(g);
      final h = sprayRig(g, strength: 'heavy');
      expect(m.name, 'racing_rig_tyre_spray_${g}_medium');
      expect(
        jsonEncode(sprayRig(g, strength: 'medium').toJson()),
        jsonEncode(m.toJson()),
      );
      for (var i = 0; i < m.cards.length; i++) {
        expect(m.cards[i].scale, 1, reason: g);
        expect(l.cards[i].scale, lessThan(m.cards[i].scale), reason: g);
        expect(h.cards[i].scale, greaterThan(m.cards[i].scale), reason: g);
        expect(l.cards[i].effect, m.cards[i].effect, reason: g);
      }
      for (var i = 0; i < m.trails.length; i++) {
        // (Harder: the clumps fall closer together.)
        expect(h.trails[i].every, lessThan(m.trails[i].every), reason: g);
        expect(l.trails[i].every, greaterThan(m.trails[i].every), reason: g);
      }
    }
    expect(sprayRig('dirt').trails.single.every, 0.55);
  });

  test('racing rigs: built at a seat of another size, they fit it', () {
    double spread(RacingRig r) {
      final xs = [for (final c in r.cards) c.x];
      return xs.reduce(math.max) - xs.reduce(math.min);
    }

    expect(
      spread(scrapeSparksRig('heavy', width: 1.2)),
      greaterThan(spread(scrapeSparksRig('heavy', width: 0.4))),
    );
    expect(
      spread(tyreSmokeRig('medium', tyreWidth: 0.3)),
      greaterThan(spread(tyreSmokeRig('medium', tyreWidth: 0.15))),
    );
    // The explosion laid out along a longer car reaches further.
    double reach(RacingRig r) => r.cards.map((c) => c.z.abs()).reduce(math.max);
    expect(
      reach(wreckExplosionRig(length: 4.4)),
      closeTo(reach(wreckExplosionRig(length: 3.3)) * 4.4 / 3.3, 1e-9),
    );
    expect(wreckExplosionRig(length: 4.4).scorch!.radius, closeTo(3.3, 1e-9));
    expect(
      spread(damageSmokeRig('steam', 'heavy', width: 1.6)),
      greaterThan(spread(damageSmokeRig('steam', 'heavy', width: 0.8))),
    );
  });

  test('the end-on cards fade by the angle seen from above', () {
    expect(racingEndOpacity(0), closeTo(1, 1e-12));
    expect(racingEndOpacity(math.pi), closeTo(1, 1e-12));
    expect(racingEndOpacity(math.pi / 2), closeTo(0, 1e-12));
    expect(racingEndOpacity(0.4), closeTo(racingEndOpacity(-0.4), 1e-12));
    for (var a = 0.0; a < math.pi / 2; a += 0.1) {
      expect(racingEndOpacity(a + 0.1), lessThan(racingEndOpacity(a)));
    }
  });
}
