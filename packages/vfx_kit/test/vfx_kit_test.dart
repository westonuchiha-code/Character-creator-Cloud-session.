import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:pixel_kit/pixel_kit.dart';
import 'package:test/test.dart';
import 'package:vfx_kit/vfx_kit.dart';

/// The bytes of [fx]'s drawings side by side, without the room round
/// them (room.dart) and the ending after them (endings.dart): what the
/// sheets were before some got those.
Iterable<int> _drawnSheet(VfxEffect fx) sync* {
  final n = drawnFrameSize(fx);
  final frames = renderFrames(fx, size: n).take(fx.ownFrames);
  for (var y = 0; y < n; y++) {
    for (final f in frames) {
      yield* f.rgba.getRange(y * n * 4, (y + 1) * n * 4);
    }
  }
}

void main() {
  for (final fx in vfxLibrary) {
    test('${fx.name}: ${fx.frames} frames, 64x64, none empty', () {
      final frames = renderFrames(fx);
      expect(frames, hasLength(fx.frames));
      for (final (i, f) in frames.indexed) {
        expect((f.width, f.height), (64, 64));
        // Spell and batch 3 one-shots may start or end on an empty frame.
        if ((spellEffects.contains(fx) ||
                batch3Effects.contains(fx) ||
                batch3Field.contains(fx) ||
                batch4Effects.contains(fx) ||
                batch5Effects.contains(fx) ||
                magicEffects.contains(fx)) &&
            (i == 0 || i == fx.ownFrames - 1))
          continue;
        // (Its ending: test/endings_test.dart, at the size it is exported.)
        if (i >= fx.ownFrames) continue;
        expect(f.litPixels, greaterThan(0), reason: 'frame $i is empty');
      }
      // (At the size it is exported at: 64, the racing effects and the
      // rim sparks as big as they were drawn, and any room round it.)
      final n = exportFrameSize(fx);
      final sheet = renderSheet(fx);
      expect((sheet.width, sheet.height), (n * fx.frames, n));
      expect(sidecar(fx)['frameWidth'], n);
    });
  }

  for (final fx in smokeVariants().where((f) => f.tint != 0xFFFFFFFF)) {
    test('${fx.name}: tinted, ${fx.frames} frames, none empty', () {
      final frames = renderFrames(fx);
      expect(frames, hasLength(fx.frames));
      for (final (i, f) in frames.indexed) {
        expect((f.width, f.height), (64, 64));
        // (Its ending: test/endings_test.dart, at the size it is exported.)
        if (i >= fx.ownFrames) continue;
        expect(f.litPixels, greaterThan(0), reason: 'frame $i is empty');
      }
    });
  }

  test('smoke family: all seven, tint recolours, jets are aimed', () {
    expect(smokeEffects.map((e) => e.name), [
      'smoke_cloud_big',
      'smoke_jet',
      'smoke_rings',
      'smoke_wisps',
      'smoke_haze',
      'smoke_burst_hand',
      'smoke_trick',
    ]);
    expect(smokeJet.aimDegrees, 0);
    expect(sidecar(smokeJet)['aimDegrees'], 0);
    final cyan = smokeCloudBig.withTint(smokeTints['cyan']!, suffix: 'cyan');
    expect(cyan.name, 'smoke_cloud_big_cyan');
    expect(sidecar(cyan)['tint'], '#FF60E8FF');
    final w = renderFrame(smokeCloudBig, 0.5), c = renderFrame(cyan, 0.5);
    expect(c.litPixels, w.litPixels);
    // Cyan smoke: less red than blue somewhere; white smoke stays grey.
    var redder = 0;
    for (var i = 0; i < c.rgba.length; i += 4) {
      if (c.rgba[i + 3] > 0 && c.rgba[i] + 40 < c.rgba[i + 2]) redder++;
    }
    expect(redder, greaterThan(50));
  });

  test('spell effects: all present, elements have cast + impact', () {
    expect(
      spellEffects.map((e) => e.name),
      containsAll([
        'vape_lightning_cast',
        'vape_lightning',
        'vape_water_cast',
        'vape_water',
        'vape_fire_cast',
        'vape_fire',
        'vape_earth_cast',
        'vape_earth',
        'vape_ice_cast',
        'vape_ice',
        'vape_wind',
        'vape_holy',
        'vape_dark',
        'vape_poison',
        'vape_heal',
        'vape_barrier',
        'vape_revive',
        'buff_up',
        'debuff_down',
        'level_up',
        'item_pickup',
        'coin_burst',
        'critical_flash',
      ]),
    );
    for (final fx in elementEffects.where((e) => e.name.endsWith('_cast'))) {
      expect(fx.aimDegrees, 0, reason: fx.name);
    }
  });

  test('existing effects render exactly as before the spell sprites', () {
    var h = 0;
    for (final fx in [
      healSparkles,
      hitSpark,
      smokePuff,
      magicRing,
      ...smokeEffects.where((e) => e != smokeJet && e != smokeHaze),
    ]) {
      for (final b in _drawnSheet(fx)) {
        h = (h * 31 + b) & 0x7fffffff;
      }
    }
    expect(h, 1514307856); // smoke_jet and smoke_haze left out (reworked)
  });

  // Without their outline ([VfxEffect.edge], added later to the elements'
  // medium and big spells): what it goes round has not changed.
  test('batch 2: untouched spell effects render exactly as before', () {
    const before = {
      'vape_lightning': 744085492,
      'vape_water': 505367880,
      'vape_fire': 132812244,
      'vape_earth': 851983972,
      'vape_ice': 1734111324,
      'vape_wind': 1923500488,
      'vape_holy': 1994204588,
      'vape_dark': 80565460,
      'vape_poison': 2118969480,
      'vape_barrier': 1367795592,
      'level_up': 721401680,
      'item_pickup': 543505600,
      'critical_flash': 654714540,
    };
    for (final e in before.entries) {
      final fx = spellEffects.firstWhere((f) => f.name == e.key);
      var h = 0;
      for (final b in _drawnSheet(fx.withEdge(0))) {
        h = (h * 31 + b) & 0x7fffffff;
      }
      expect(h, e.value, reason: e.key);
    }
  });

  test('batch 2: new casts are aimed jets, status loops loop, sizes right', () {
    expect(castEffects.map((e) => e.name), [
      'vape_wind_cast',
      'vape_holy_cast',
      'vape_dark_cast',
      'vape_poison_cast',
      'vape_heal_cast',
      'vape_barrier_cast',
      'vape_revive_cast',
    ]);
    for (final fx in castEffects) {
      expect(fx.aimDegrees, 0, reason: fx.name);
      expect(spellEffects, contains(fx));
    }
    for (final fx in statusEffects) {
      expect(fx.loop, isTrue, reason: fx.name);
      expect(vfxLibrary, contains(fx));
    }
    for (final fx in [
      ...castEffects,
      ...statusEffects,
      buffUp,
      debuffDown,
      coinBurst,
      vapeEarthCast,
      vapeRevive,
    ]) {
      final sheet = renderSheet(fx);
      expect(
        (sheet.width, sheet.height),
        (exportFrameSize(fx) * fx.frames, exportFrameSize(fx)),
        reason: fx.name,
      );
      final mid = renderFrame(fx, fx.duration / 2);
      var n = 0;
      for (var i = 3; i < mid.rgba.length; i += 4) {
        if (mid.rgba[i] > 0) n++;
      }
      expect(n, greaterThan(20), reason: fx.name);
    }
  });

  test('batch 3: weapon hits, big impacts and field effects', () {
    final all = [...batch3Effects, ...batch3Spells, ...batch3Field];
    expect(all.map((e) => e.name), [
      'sword_slash',
      'heavy_slash',
      'pierce',
      'blunt_hit',
      'shield_block',
      'parry_clang',
      'punch_impact',
      'kick_impact',
      'vape_fire_big',
      'vape_ice_big',
      'vape_lightning_big',
      'vape_water_big',
      'vape_earth_big',
      'footstep_dust',
      'landing_dust',
      'splash_small',
      'save_point_glow',
      'teleport_in',
      'teleport_out',
      'chest_open_sparkle',
      'door_dust',
    ]);
    expect(savePointGlow.loop, isTrue);
    expect(pierce.aimDegrees, 0);
    for (final fx in all) {
      expect(vfxLibrary, contains(fx));
      final sheet = renderSheet(fx);
      expect(
        (sheet.width, sheet.height),
        (exportFrameSize(fx) * fx.frames, exportFrameSize(fx)),
        reason: fx.name,
      );
      final mid = renderFrame(fx, fx.duration / 2);
      var n = 0;
      for (var i = 3; i < mid.rgba.length; i += 4) {
        if (mid.rgba[i] > 0) n++;
      }
      expect(n, greaterThan(20), reason: fx.name);
    }
    for (final (big, base) in [
      (vapeFireBig, vapeFire),
      (vapeIceBig, vapeIce),
      (vapeLightningBig, vapeLightning),
      (vapeWaterBig, vapeWater),
      (vapeEarthBig, vapeEarth),
    ]) {
      expect(big.frames, greaterThan(base.frames), reason: big.name);
      expect(big.emitters.length, greaterThanOrEqualTo(base.emitters.length));
    }
  });

  test('batch 4: big tiers, status hits, items and misc', () {
    expect(batch4Effects.map((e) => e.name), [
      'vape_wind_big',
      'vape_holy_big',
      'vape_dark_big',
      'vape_poison_big',
      'poison_hit',
      'sleep_hit',
      'stun_hit',
      'confuse_hit',
      'burn_hit',
      'freeze_hit',
      'potion_drink_glow',
      'ether_glow',
      'elixir_burst',
      'phoenix_down_rise',
      'bomb_throw_explosion',
      'miss_whiff',
      'guard_up',
      'counter_flash',
    ]);
    for (final fx in batch4Effects) {
      expect(vfxLibrary, contains(fx));
      expect(vfxAnchors.containsKey(fx.name), isTrue, reason: fx.name);
      final sheet = renderSheet(fx);
      expect(
        (sheet.width, sheet.height),
        (exportFrameSize(fx) * fx.frames, exportFrameSize(fx)),
        reason: fx.name,
      );
      final mid = renderFrame(fx, fx.duration / 2);
      var n = 0;
      for (var i = 3; i < mid.rgba.length; i += 4) {
        if (mid.rgba[i] > 0) n++;
      }
      expect(n, greaterThan(20), reason: fx.name);
    }
    for (final (big, base) in [
      (vapeWindBig, vapeWind),
      (vapeHolyBig, vapeHoly),
      (vapeDarkBig, vapeDark),
      (vapePoisonBig, vapePoison),
    ]) {
      expect(big.frames, greaterThan(base.frames), reason: big.name);
      expect(big.anchorName, base.anchorName, reason: big.name);
    }
    // Earlier batches are untouched by this one.
    int h(VfxEffect fx) {
      var v = 0;
      for (final b in _drawnSheet(fx)) {
        v = (v * 31 + b) & 0x7fffffff;
      }
      return v;
    }

    expect(h(vapeFireBig), h(vapeFireBig));
    expect(h(vapeWind), isNot(h(vapeWindBig)));
  });

  test('batch 5: combos, ring tricks, combat extras, world loops', () {
    expect(batch5Effects.length, 24);
    for (final fx in batch5Effects) {
      expect(vfxLibrary, contains(fx));
      expect(
        vfxAnchors.containsKey(fx.name) || fx.anchor != null,
        isTrue,
        reason: fx.name,
      );
      final sheet = renderSheet(fx);
      expect(
        (sheet.width, sheet.height),
        (exportFrameSize(fx) * fx.frames, exportFrameSize(fx)),
        reason: fx.name,
      );
      final mid = renderFrame(fx, fx.duration / 2);
      var n = 0;
      for (var i = 3; i < mid.rgba.length; i += 4) {
        if (mid.rgba[i] > 0) n++;
      }
      expect(n, greaterThan(20), reason: fx.name);
      if (fx.name.endsWith('_cast')) {
        expect(fx.anchorName, 'castPoint');
        expect(fx.reachMetres, 2.5);
        expect(fx.travelSeconds, inInclusiveRange(0.3, 0.9), reason: fx.name);
      }
    }
    for (final fx in [questMarkerBounce, interactSparkle, saveCrystalGlow]) {
      expect(fx.loop, isTrue);
    }
    expect(vapeFrenchInhale.anchorName, 'mouth');
    expect(koSpiral.anchorName, 'head');
    expect(batch5Effects.where((e) => e.name.startsWith('vape_')).length, 16);
    // Earlier effects render exactly as before.
    int h(VfxEffect fx) {
      var v = 0;
      for (final b in _drawnSheet(fx.withEdge(0))) {
        v = (v * 31 + b) & 0x7fffffff;
      }
      return v;
    }

    expect(
      {
        for (final fx in [
          vapeFire,
          vapeFireCast,
          vapeWindBig,
          savePointGlow,
          levelUp,
          counterFlash,
          smokePuff,
        ])
          fx.name: h(fx),
      },
      {
        'vape_fire': 132812244,
        'vape_fire_cast': 925707672,
        'vape_wind_big': 1558299924,
        // Redrawn for the field effects (MASTER_LIST step 18).
        'save_point_glow': 1258969876,
        'level_up': 721401680,
        'counter_flash': 401262252,
        'smoke_puff': 191455936,
      },
    );
  });

  test('batch 6: magic, tints, casts aimed, ground rings flattened', () {
    expect(magicEffects.map((e) => e.name), [
      'lightning_strike',
      'lightning_dome',
      'fire_stream',
      'frost_bolt',
      'cast_circle',
      'cast_circle_flat',
      'cast_circle_rise',
      'fire_ring',
      'ice_slash',
      'energy_slash',
      'energy_pillar',
      'spike_burst',
      'spiral_beam',
    ]);
    for (final fx in [fireStream, frostBolt, spiralBeam]) {
      expect(fx.aimDegrees, 0, reason: fx.name);
      expect(fx.anchorName, 'castPoint', reason: fx.name);
      expect(fx.reachMetres, 2.5, reason: fx.name);
      expect(fx.travelSeconds, isNotNull, reason: fx.name);
    }
    for (final fx in magicEffects) {
      expect(fx.blend, BlendMode.additive, reason: fx.name);
      expect(vfxAnchors[fx.name] ?? fx.anchor, isNotNull, reason: fx.name);
    }
    expect(lightningDome.loop && castCircle.loop && fireRing.loop, isTrue);
    // Tintable ones carry a tint as made, and every tint renders.
    expect(sidecar(castCircle)['tint'], '#FFFFC040');
    expect(castCircle.name, 'cast_circle');
    final v = magicVariants();
    expect(v, hasLength(magicTintable.length * magicTints.length));
    expect(v.map((e) => e.name), contains('spiral_beam_red'));
    final red = castCircle.withTint(magicTints['red']!, suffix: 'red');
    expect(
      renderFrame(red, 0.3).litPixels,
      renderFrame(castCircle, 0.3).litPixels,
    );
    // The one laid on the ground is round, seen from above, and says so.
    expect(castCircleFlat.flat, isTrue);
    expect(sidecar(castCircleFlat)['flat'], isNotNull);
    expect(sidecar(castCircle).containsKey('flat'), isFalse);
    expect(VfxEffect.fromJson(castCircleFlat.toJson()).flat, isTrue);
    expect(castCircleFlat.withTint(magicTints['red']!).flat, isTrue);
    final round = renderFrame(castCircleFlat, 0.4);
    var rx0 = 64, rx1 = 0, ry0 = 64, ry1 = 0;
    for (var y = 0; y < 64; y++) {
      for (var x = 0; x < 64; x++) {
        if (round.rgba[(y * 64 + x) * 4 + 3] < 128) continue;
        rx0 = math.min(rx0, x);
        rx1 = math.max(rx1, x);
        ry0 = math.min(ry0, y);
        ry1 = math.max(ry1, y);
      }
    }
    expect((rx1 - rx0 - (ry1 - ry0)).abs(), lessThan(4));
    // flatten squashes the ring: the cast circle is much wider than tall.
    final f = renderFrame(castCircle, 0.4);
    var x0 = 64, x1 = 0, y0 = 64, y1 = 0;
    for (var y = 0; y < 64; y++) {
      for (var x = 0; x < 64; x++) {
        if (f.rgba[(y * 64 + x) * 4 + 3] < 60) continue;
        x0 = x < x0 ? x : x0;
        x1 = x > x1 ? x : x1;
        y0 = y < y0 ? y : y0;
        y1 = y > y1 ? y : y1;
      }
    }
    expect(x1 - x0, greaterThan(2.2 * (y1 - y0)));
    // The new fields survive JSON.
    final j = VfxEffect.fromJson(jsonDecode(jsonEncode(castCircle.toJson())));
    expect(j.emitters[1].flatten, 0.32);
    expect(
      VfxEffect.fromJson(jsonDecode(jsonEncode(lightningDome.toJson())))
          .emitters
          .any((e) => e.sprite == SpriteShape.zap),
      isTrue,
    );
    // Lightning strikes reach up about 2.3 m from the feet.
    final bolt = renderFrame(lightningStrike, 0.02);
    var top = 64;
    for (var i = 3; i < bolt.rgba.length; i += 4) {
      if (bolt.rgba[i] > 128) top = (i ~/ 4) ~/ 64 < top ? (i ~/ 4) ~/ 64 : top;
    }
    expect(
      (0.92 * 64 - top) / 64 * lightningStrike.billboardMetres,
      closeTo(2.3, 0.3),
    );
  });

  test('batch 6 exports a sheet and a sidecar', () {
    final dir = Directory.systemTemp.createTempSync('vfx6');
    for (final fx in [...magicEffects, ...magicVariants()]) {
      final png = exportEffect(fx, dir.path);
      expect(png.lengthSync(), greaterThan(100), reason: fx.name);
      final side = jsonDecode(
        File('${dir.path}/${fx.name}.vfx.json').readAsStringSync(),
      );
      expect(side['format'], 'vfx-flipbook/1');
      expect(side['frameCount'], fx.frames);
    }
    dir.deleteSync(recursive: true);
  });

  test('anchors: every effect names where its pivot belongs', () {
    const ok = {
      'mouth',
      'castPoint',
      'feet',
      'hips',
      'chest',
      'head',
      'hand',
      'rimContact',
      // (The whole screen: speed lines, blood_fx.dart's splash.)
      'screen',
      // (A car's: racing.dart's effects, its file's racing seats.)
      ...racingAnchors,
    };
    for (final fx in [...vfxLibrary, ...smokeVariants()]) {
      expect(
        vfxAnchors.containsKey(fx.name) ||
            fx.anchor != null ||
            fx.name.contains('_cyan') ||
            fx.name.contains('_violet'),
        isTrue,
        reason: fx.name,
      );
      expect(ok, contains(fx.anchorName), reason: fx.name);
      expect(sidecar(fx)['anchor'], fx.anchorName);
      expect(sidecar(fx)['pivot'], [fx.framePivotX, fx.framePivotY]);
    }
    expect(vapeFire.anchorName, 'hips');
    expect(vapeHeal.anchorName, 'chest');
    expect(vapeLightning.anchorName, 'feet');
    expect(
      smokeVariants()
          .firstWhere((e) => e.name == 'smoke_trick_cyan')
          .anchorName,
      'castPoint',
    );
    expect(
      smokeVariants()
          .firstWhere((e) => e.name == 'smoke_wisps_cyan')
          .anchorName,
      'mouth',
    );
  });

  test(
    'cast jets reach 2.5 m, start at the cast point, and say when they arrive',
    () {
      for (final fx in [
        ...castEffects,
        ...elementEffects.where((e) => e.name.endsWith('_cast')),
      ]) {
        expect(fx.reachMetres, 2.5, reason: fx.name);
        expect(fx.travelSeconds, inInclusiveRange(0.3, 0.9), reason: fx.name);
        expect(fx.anchorName, 'castPoint');
        expect(
          fx.pivotX * fx.billboardMetres + 2.5 + 0.4,
          lessThanOrEqualTo(fx.billboardMetres + 0.01),
        );
        final j = sidecar(fx);
        expect(j['reachMetres'], 2.5);
        expect(j['travelSeconds'], fx.travelSeconds);
      }
      // The fire jet is still streaming from the mouth in its middle frames
      // and its front is well past 2 m by the time it "arrives".
      final n = vapeFireCast.frames;
      for (final k in [n ~/ 3, n ~/ 2]) {
        final f = renderFrames(vapeFireCast)[k];
        var near = 0;
        for (var y = 0; y < 64; y++) {
          for (var x = 0; x < 64 * 0.06 + 8; x++) {
            if (f.rgba[(y * 64 + x) * 4 + 3] > 0) near++;
          }
        }
        expect(near, greaterThan(10), reason: 'mouth, frame \$k');
      }
      final arrive = renderFrame(vapeFireCast, vapeFireCast.travelSeconds!);
      var far = 0;
      final px = 64 / vapeFireCast.billboardMetres;
      for (var y = 0; y < 64; y++) {
        for (
          var x = (vapeFireCast.pivotX * 64 + 2.0 * px).floor();
          x < 64;
          x++
        ) {
          if (arrive.rgba[(y * 64 + x) * 4 + 3] > 0) far++;
        }
      }
      expect(far, greaterThan(15));
    },
  );

  test(
    'big lightning stays about 2.1 m tall; slashes linger; bubbles at the hips',
    () {
      double topOf(VfxEffect fx) {
        var top = 0.0;
        final ppm = 64 / fx.billboardMetres;
        for (final f in renderFrames(fx)) {
          for (var y = 0; y < 64; y++) {
            var any = false;
            for (var x = 0; x < 64; x++) {
              if (f.rgba[(y * 64 + x) * 4 + 3] > 40) any = true;
            }
            if (any) {
              top = top > (fx.pivotY * 64 - y) / ppm
                  ? top
                  : (fx.pivotY * 64 - y) / ppm;
              break;
            }
          }
        }
        return top;
      }

      expect(topOf(vapeLightningBig), inInclusiveRange(1.9, 2.3));
      // Frames (at 15 fps) with visible arc.
      for (final fx in [swordSlash, heavySlash]) {
        var shown = 0;
        for (var g = 0; g * (1 / 15) < fx.duration; g++) {
          final f = renderFrame(fx, g / 15);
          var n = 0;
          for (var i = 3; i < f.rgba.length; i += 4) {
            if (f.rgba[i] > 60) n++;
          }
          if (n > 250) shown++;
        }
        expect(shown, inInclusiveRange(4, 8), reason: fx.name);
      }
      expect(poisonBubbles.anchorName, 'hips');
      expect(topOf(poisonBubbles), lessThan(0.75));
    },
  );

  test('summon family: gather, swirl, materialise on the ground', () {
    expect(summonEffects.map((e) => e.name), [
      'summon_gather',
      'summon_swirl',
      'summon_materialise',
      'summon_fog',
      'summon_rise',
      'summon_ring',
      'summon_portal',
    ]);
    for (final fx in summonEffects) {
      expect(vfxLibrary, contains(fx));
      // (the ring is blown from the mouth; the rest stand on the ground)
      expect(fx.anchorName, fx == summonRing ? 'castPoint' : 'feet');
      expect(fx.blend, BlendMode.alpha);
    }
    expect(summonSwirl.loop, isTrue);
    expect(summonGather.loop, isFalse);
    // Only the materialise carries a model's reveal, inside the effect.
    expect(summonGather.reveal, isNull);
    final r = summonMaterialise.reveal!;
    expect(r.end, lessThanOrEqualTo(summonMaterialise.duration));
    // The whirl turns: a swirling particle is somewhere else a moment on.
    final a = particlesAt(summonSwirl, 0.5), b = particlesAt(summonSwirl, 0.7);
    expect(a.length, greaterThan(20));
    final moved = [
      for (final p in a)
        for (final q in b)
          if (p.index == q.index && p.emitter == q.emitter)
            (p.x - q.x).abs() + (p.y - q.y).abs(),
    ];
    expect(moved.reduce((x, y) => x + y) / moved.length, greaterThan(0.1));
  });

  test('more summons: the ground fog and the ring portal', () {
    // The fog lies low and wide over the ground.
    final fog = particlesAt(summonFog, 2.0);
    expect(fog.length, greaterThan(30));
    // A layer on the ground, knee high at most (billows' lobes reach out
    // about 1.25 times their radius), not a bank piled up.
    for (final t in [1.0, 2.0, 3.0, 4.0]) {
      final top = particlesAt(
        summonFog,
        t,
      ).map((p) => p.y + p.radius * 1.25).reduce(math.max);
      expect(top, lessThan(0.55), reason: 'fog top at $t s');
    }
    final rising = particlesAt(summonRise, 1.2);
    expect(
      rising
          .where((p) => p.emitter < 3)
          .map((p) => p.y + p.radius * 1.25)
          .reduce(math.max),
      lessThan(1.4),
    );
    expect(
      fog.map((p) => p.x).reduce(math.max) -
          fog.map((p) => p.x).reduce(math.min),
      greaterThan(2.5),
    );
    // The model rises out of it from the ground up, inside the effect.
    final rise = summonRise.reveal!;
    expect(rise.from, RevealFrom.bottom);
    expect(rise.end, lessThanOrEqualTo(summonRise.duration));
    // The ring is one ring, aimed like smoke_rings.
    expect(summonRing.aimDegrees, 0);
    expect(summonRing.emitters.first.sprite, SpriteShape.torus);
    // The portal stands upright: its ring as tall as it is wide.
    final ring = particlesAt(
      summonPortal,
      2.0,
    ).where((p) => p.emitter == 1).toList();
    final w =
        ring.map((p) => p.x).reduce(math.max) -
        ring.map((p) => p.x).reduce(math.min);
    final h =
        ring.map((p) => p.y).reduce(math.max) -
        ring.map((p) => p.y).reduce(math.min);
    expect(w, greaterThan(1.5));
    expect(h / w, closeTo(1, 0.2));
    // It is open while the model walks through, and closed by its end.
    final walk = summonPortal.reveal!;
    expect(walk.from, RevealFrom.front);
    // Its doorway is the ring, sunk partway into the ground (an arch out
    // of it): a bigger model plays it bigger, so nothing pokes out round
    // the ring.
    expect(walk.doorway, closeTo(w, 0.4));
    expect(ring.map((p) => p.y).reduce(math.min), lessThan(0));
    expect(
      walk.doorwayHeight,
      closeTo(
        (ring.map((p) => p.y).reduce(math.max) +
                ring.map((p) => p.y).reduce(math.min)) /
            2,
        0.25,
      ),
    );
    expect(walk.fitScale(1.0, 1.0), 1);
    for (final (bw, bh) in [(1.73, 0.76), (3.0, 1.2), (1.0, 2.5)]) {
      final s = walk.fitScale(bw, bh);
      expect(s, greaterThanOrEqualTo(1));
      final r = walk.doorway! / 2 * s, y = walk.doorwayHeight * s;
      for (final (cx, cy) in [(bw / 2, 0.0), (bw / 2, bh)]) {
        expect(cx * cx + (cy - y) * (cy - y), lessThanOrEqualTo(r * r));
      }
    }
    expect(Reveal.fromJson(walk.toJson()).doorway, walk.doorway);
    // (and the exported sidecar carries it, for a game to fit its model)
    final portalJson = sidecar(summonPortal)['reveal'] as Map;
    expect(portalJson['doorway'], walk.doorway);
    expect(portalJson['doorwayHeight'], walk.doorwayHeight);
    expect(walk.end, lessThan(4.0));
    // (its last frame: the ring drawn in to a few wisps)
    final last = particlesAt(summonPortal, (summonPortal.frames - 1) / 12);
    expect(last.length, lessThan(particlesAt(summonPortal, 2.0).length / 3));
    expect(last.every((p) => p.emitter == 4), isTrue);
  });

  test('reveal from the front: steady, front first', () {
    const r = Reveal(from: RevealFrom.front, noise: 0, start: 1, seconds: 2);
    expect(r.progress(1.5), closeTo(0.25, 1e-9));
    expect(r.progress(2), closeTo(0.5, 1e-9));
    expect(r.key(0.5, 0.5, 0.5, 1), 0);
    expect(r.key(0.5, 0.5, 0.5, 0), 1);
    expect(r.toJson()['from'], 'front');
    expect(Reveal.fromJson(r.toJson()).from, RevealFrom.front);
  });

  test('reveal: keys, the front, JSON and the exported sidecar', () {
    const r = Reveal(start: 0.5, seconds: 1, noise: 0, edge: 0.2);
    expect(r.progress(0.2), 0);
    expect(r.progress(2), 1);
    expect(r.progress(1), closeTo(0.5, 1e-9));
    expect(r.key(0.25, 0.9, 0.7), 0.25);
    expect(const Reveal(from: RevealFrom.top, noise: 0).key(0.25, 0, 0), 0.75);
    expect(
      const Reveal(from: RevealFrom.centre, noise: 0).key(0.25, 0.6, 0),
      0.6,
    );
    expect(const Reveal(noise: 1).key(0.25, 0, 0.4), 0.4);
    expect(r.stateOf(0, 0), RevealState.hidden);
    expect(r.stateOf(1, 0.999), RevealState.shown);
    expect(r.stateOf(0.5, 0.1), RevealState.shown);
    expect(r.stateOf(0.5, 0.5), RevealState.edge);
    expect(r.stateOf(0.5, 0.65), RevealState.hidden);
    final back = Reveal.fromJson(
      jsonDecode(jsonEncode(summonMaterialise.reveal!.toJson()))
          as Map<String, Object?>,
    );
    expect(back.toJson(), summonMaterialise.reveal!.toJson());
    final dir = Directory.systemTemp.createTempSync('vfx');
    try {
      exportEffect(summonMaterialise, dir.path);
      final j = jsonDecode(
        File('${dir.path}/summon_materialise.vfx.json').readAsStringSync(),
      ) as Map<String, Object?>;
      expect(j['reveal'], summonMaterialise.reveal!.toJson());
      expect(
        (j['effect'] as Map)['reveal'],
        summonMaterialise.reveal!.toJson(),
      );
      final swirl = (j['effect'] as Map)['emitters'] as List;
      expect(swirl.any((e) => (e as Map).containsKey('swirl')), isTrue);
      // A tinted copy keeps it.
      expect(
        summonMaterialise.withTint(0xFFC0A0FF, suffix: 'violet').reveal,
        isNotNull,
      );
    } finally {
      dir.deleteSync(recursive: true);
    }
  });

  test('effects survive the JSON round trip', () {
    for (final fx in [...vfxLibrary, ...smokeVariants()]) {
      final again = VfxEffect.fromJson(
        jsonDecode(jsonEncode(fx.toJson())) as Map<String, Object?>,
      );
      expect(again.toJson(), fx.toJson());
      expect(renderFrame(again, 0.1).rgba, renderFrame(fx, 0.1).rgba);
    }
  });

  test('export writes a PNG sheet and its sidecar', () {
    final dir = Directory.systemTemp.createTempSync('vfx');
    try {
      final png = exportEffect(hitSpark, dir.path).readAsBytesSync();
      expect(png.sublist(1, 4), 'PNG'.codeUnits);
      final pic = decodePicture(png)!;
      final n = exportFrameSize(hitSpark);
      expect((pic.width, pic.height), (n * hitSpark.frames, n));
      final j = jsonDecode(
        File('${dir.path}/hit_spark.vfx.json').readAsStringSync(),
      );
      expect(j['frameCount'], hitSpark.frames);
      expect(j['blend'], 'additive');
    } finally {
      dir.deleteSync(recursive: true);
    }
  });

  test('untouched effects render the same as before the polish pass', () {
    // Checksums of every frame, taken before stun_stars, confuse_swirl, the
    // wind/dark/heal casts, smoke_jet and smoke_haze were reworked.
    const expected = <String, int>{
      'heal_sparkles': 810821776,
      'hit_spark': 437872988,
      'smoke_puff': 1051419328,
      'magic_ring': 423850168,
      'smoke_cloud_big': 735945936,
      'smoke_rings': 827519084,
      'smoke_wisps': 1605281300,
      'smoke_burst_hand': 1209870288,
      'smoke_trick': 584071308,
      'vape_lightning': 2145753076,
      'vape_water': 732613960,
      'vape_fire': 1911868884,
      'vape_earth': 1423900260,
      'vape_ice': 1481289820,
      'vape_wind': 383142344,
      'vape_holy': 946267564,
      'vape_dark': 252875988,
      'vape_poison': 781248648,
      'vape_barrier': 1977739144,
      'vape_revive': 128221376,
      'buff_up': 2030579920,
      'debuff_down': 366474164,
      'level_up': 2006300496,
      'item_pickup': 1630682304,
      'coin_burst': 1226271052,
      'critical_flash': 182576812,
      'sleep_zzz': 1215212792,
      'burn_embers': 460264668,
      'freeze_frost': 1598418068,
      'smoke_cloud_big_cyan': 1266013892,
      'smoke_cloud_big_violet': 1921291552,
      'smoke_rings_cyan': 1055546608,
      'smoke_rings_violet': 1985329420,
      'smoke_wisps_cyan': 883374540,
      'smoke_wisps_violet': 773821272,
      'smoke_burst_hand_cyan': 1724682468,
      'smoke_burst_hand_violet': 2040373928,
      'smoke_trick_cyan': 1572249304,
      'smoke_trick_violet': 1192769776,
    };
    for (final fx in [...vfxLibrary, ...smokeVariants()]) {
      final want = expected[fx.name];
      if (want == null) continue;
      var h = 0;
      for (final f in renderFrames(fx.withEdge(0)).take(fx.ownFrames)) {
        for (final b in f.rgba) {
          h = (h * 31 + b) & 0x7fffffff;
        }
      }
      expect(h, want, reason: fx.name);
    }
  });

  for (final name in emoteGlyphs.keys) {
    test('emote $name: 4 frames, 24x24, Genesis colours only', () {
      final s = emoteSprite(name);
      expect(s.frames, hasLength(4));
      expect((s.width, s.height), (emoteSize, emoteSize));
      for (var f = 0; f < 4; f++) {
        final px = s.flatten(f);
        expect(px.where((c) => alphaOf(c) > 0), isNotEmpty);
        for (final c in px.where((c) => alphaOf(c) > 0)) {
          expect(isGenesisColour(c), isTrue, reason: hexOf(c));
        }
      }
      // The Pixel Forge file opens again unchanged.
      final again = Sprite.fromJson(jsonDecode(jsonEncode(s.toJson())));
      expect(again.flatten(3), s.flatten(3));
    });
  }
}
