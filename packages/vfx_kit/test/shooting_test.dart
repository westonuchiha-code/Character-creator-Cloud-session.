// The shooting effects: all there, aimed and anchored, their timing in
// the export, every colour, no empty or clipped frames, readable on a
// bright scene.
import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:vfx_kit/vfx_kit.dart';

/// The lit pixels' bounds [x0, x1] in a frame.
(int, int) _span(FxImage f, {int alpha = 40}) {
  var x0 = f.width, x1 = -1;
  for (var y = 0; y < f.height; y++) {
    for (var x = 0; x < f.width; x++) {
      if (f.rgba[(y * f.width + x) * 4 + 3] < alpha) continue;
      if (x < x0) x0 = x;
      if (x > x1) x1 = x;
    }
  }
  return (x0, x1);
}

void main() {
  test('all 24, in the library, in order', () {
    expect(shootingEffects.map((e) => e.name), [
      'muzzle_flash_small',
      'muzzle_flash_rapid',
      'muzzle_flash_shotgun',
      'muzzle_flash_cannon',
      'muzzle_flash_energy',
      'tracer_shot',
      'tracer_burst',
      'cannon_shell',
      'rocket_shot',
      'energy_bolt_shot',
      'tracer_fly',
      'cannon_shell_fly',
      'rocket_fly',
      'blast_small',
      'blast_medium',
      'blast_large',
      'bullet_hit_metal',
      'bullet_hit_earth',
      'bullet_hit_flesh',
      'bullet_hit_shield',
      'bullet_miss',
      'gun_charge',
      'reload_glint',
      'strafe_burst',
    ]);
    final lib = vfxLibrary.map((e) => e.name).toList();
    // (The wasteland effects come after them.)
    final at = lib.indexOf(shootingEffects.first.name);
    expect(lib.sublist(at, at + 24), shootingEffects.map((e) => e.name));
    expect(lib.toSet(), hasLength(lib.length));
  });

  test('guns point right from the muzzle; hits sit on the body', () {
    const anchors = {'hand', 'chest', 'feet', 'head'};
    for (final fx in shootingEffects) {
      expect(anchors, contains(fx.anchorName), reason: fx.name);
      expect(sidecar(fx)['anchor'], fx.anchorName);
    }
    for (final fx in shootingEffects.where(
      (e) => e.name.startsWith('muzzle_') || e.name.endsWith('_fly'),
    )) {
      expect(fx.aimDegrees, 0, reason: fx.name);
      expect(fx.anchorName, 'hand', reason: fx.name);
    }
    expect(bulletHitMetal.anchorName, 'chest');
    expect(bulletHitEarth.anchorName, 'feet');
    expect(bulletMiss.anchorName, 'head');
    for (final fx in [blastSmall, blastMedium, blastLarge]) {
      expect(fx.anchorName, 'feet');
    }
    expect(blastSmall.billboardMetres, lessThan(blastMedium.billboardMetres));
    expect(blastMedium.billboardMetres, lessThan(blastLarge.billboardMetres));
  });

  test('travelling shots say how far and when, and get there then', () {
    final shots = [
      tracerShot,
      tracerBurst,
      cannonShell,
      rocketShot,
      energyBoltShot,
    ];
    for (final fx in shots) {
      expect(fx.reachMetres, shotReach, reason: fx.name);
      expect(fx.travelSeconds, inInclusiveRange(0.05, 0.5), reason: fx.name);
      expect(fx.aimDegrees, 0);
      final j = sidecar(fx);
      expect(j['reachMetres'], shotReach);
      expect(j['travelSeconds'], fx.travelSeconds);
      // The frame holds the whole reach.
      expect(
        fx.pivotX * fx.billboardMetres + shotReach,
        lessThan(fx.billboardMetres),
      );
      // At the start the shot is by the muzzle; when it lands its front
      // is at the reach (within 0.35 m), not before.
      final n = drawnFrameSize(fx), ppm = n / fx.billboardMetres;
      double metres(int px) => px / ppm - fx.pivotX * fx.billboardMetres;
      final (_, first) = _span(renderFrame(fx, 0.001, size: n));
      expect(metres(first), lessThan(1.2), reason: '${fx.name} start');
      final (_, last) = _span(renderFrame(fx, fx.travelSeconds!, size: n));
      expect(metres(last), closeTo(shotReach, 0.35), reason: '${fx.name} end');
      final (_, mid) = _span(renderFrame(fx, fx.travelSeconds! / 2, size: n));
      expect(metres(mid), lessThan(shotReach - 0.5), reason: '${fx.name} mid');
    }
    // The burst across a row walks from the pivot to its reach.
    expect(strafeBurst.reachMetres, strafeReach);
    final n = drawnFrameSize(strafeBurst);
    final ppm = n / strafeBurst.billboardMetres;
    final (_, early) = _span(renderFrame(strafeBurst, 0.05, size: n));
    final (_, late) = _span(
      renderFrame(strafeBurst, strafeBurst.travelSeconds! + 0.03, size: n),
    );
    expect(early / ppm, lessThan(2.0));
    expect(
      late / ppm - strafeBurst.pivotX * strafeBurst.billboardMetres,
      closeTo(strafeReach, 0.6),
    );
  });

  test('exported about 40 pixels a metre; no frame empty or cut off', () {
    for (final fx in shootingEffects) {
      final n = drawnFrameSize(fx);
      expect(n, shootingFrame(fx));
      expect(n % 32, 0);
      expect(n, inInclusiveRange(64, 192));
      if (n < 192) {
        expect(
          n / fx.billboardMetres,
          inInclusiveRange(40, 72),
          reason: fx.name,
        );
      }
      final frames = renderFrames(fx, size: n);
      for (final (i, f) in frames.indexed) {
        // (An ending may finish on an empty one.)
        if (fx.ending == 0 || i < fx.frames - 1) {
          expect(f.litPixels, greaterThan(2), reason: '${fx.name} frame $i');
        }
        // Nothing solid runs off the top or the right edge.
        var edge = 0;
        for (var k = 0; k < n; k++) {
          if (f.rgba[k * 4 + 3] > 160) edge++;
          if (f.rgba[(k * n + n - 1) * 4 + 3] > 160) edge++;
        }
        expect(edge, lessThan(6), reason: '${fx.name} frame $i');
      }
    }
    expect(drawnFrameSize(muzzleFlashSmall), 64);
    expect(drawnFrameSize(blastLarge), 192);
  });

  test('loops are seamless; one-shots are not loops', () {
    final loops = shootingEffects.where((e) => e.loop).map((e) => e.name);
    expect(loops, [
      'muzzle_flash_rapid',
      'tracer_fly',
      'cannon_shell_fly',
      'rocket_fly',
      'gun_charge',
    ]);
    for (final fx in shootingEffects.where((e) => e.loop)) {
      expect(fx.seamless, isTrue, reason: fx.name);
      expect(sidecar(fx)['seamless'], isTrue);
    }
  });

  test('flashes are solid enough to show on a bright scene', () {
    for (final fx in [
      muzzleFlashSmall,
      muzzleFlashRapid,
      muzzleFlashShotgun,
      muzzleFlashCannon,
      blastSmall,
      bulletHitMetal,
    ]) {
      expect(fx.blend, BlendMode.alpha, reason: fx.name);
      final f = renderFrame(fx, 0.02, size: drawnFrameSize(fx));
      var solid = 0;
      for (var i = 3; i < f.rgba.length; i += 4) {
        if (f.rgba[i] == 255) solid++;
      }
      expect(solid, greaterThan(40), reason: fx.name);
    }
  });

  test('five recolour, in every tint; each exports and reads back', () {
    expect(shootingTintable, {
      'muzzle_flash_energy',
      'energy_bolt_shot',
      'bullet_hit_flesh',
      'bullet_hit_shield',
      'gun_charge',
    });
    final v = shootingVariants();
    expect(v, hasLength(5 * shootingTints.length));
    expect(v.map((e) => e.name), contains('bullet_hit_flesh_green'));
    expect(sidecar(bulletHitFlesh)['tint'], '#FFFF5030');
    final dir = Directory.systemTemp.createTempSync('vfx_shoot');
    for (final fx in [...shootingEffects, ...v]) {
      final n = drawnFrameSize(fx);
      final png = exportEffect(fx, dir.path);
      expect(png.lengthSync(), greaterThan(100), reason: fx.name);
      final side = jsonDecode(
        File('${dir.path}/${fx.name}.vfx.json').readAsStringSync(),
      ) as Map<String, Object?>;
      expect(side['format'], 'vfx-flipbook/1');
      expect(side['frameCount'], fx.frames);
      expect(side['frameWidth'], exportFrameSize(fx));
      expect(side['anchor'], fx.anchorName);
      final back = VfxEffect.fromJson(
        (side['effect'] as Map).cast<String, Object?>(),
      );
      expect(back.tint, fx.tint, reason: fx.name);
      expect(
        renderFrame(back, 0.05, size: n).rgba,
        renderFrame(fx, 0.05, size: n).rgba,
        reason: fx.name,
      );
    }
    dir.deleteSync(recursive: true);
    // A tint changes the colour, not the shape.
    final green = bulletHitFlesh.withTint(
      shootingTints['green']!,
      suffix: 'green',
    );
    expect(
      renderFrame(green, 0.1).litPixels,
      renderFrame(bulletHitFlesh, 0.1).litPixels,
    );
    expect(
      renderFrame(green, 0.1).rgba,
      isNot(renderFrame(bulletHitFlesh, 0.1).rgba),
    );
  });

  test('the energy effects read on bright and dark: dark rim, white core', () {
    for (final fx in [
      muzzleFlashEnergy,
      energyBoltShot,
      bulletHitShield,
      gunCharge,
    ]) {
      expect(fx.blend, BlendMode.alpha, reason: fx.name);
      expect(fx.emitters.any((e) => e.ownColour), isTrue, reason: fx.name);
      // In every colour version: some solid pixels far darker than a
      // bright sky, and some near white.
      for (final tint in shootingTints.entries) {
        final v = fx.withTint(tint.value, suffix: tint.key);
        var dark = 0, white = 0;
        for (final f in renderFrames(v, size: drawnFrameSize(v))) {
          for (var i = 0; i < f.rgba.length; i += 4) {
            if (f.rgba[i + 3] < 200) continue;
            final hi = [f.rgba[i], f.rgba[i + 1], f.rgba[i + 2]]..sort();
            if (hi[2] < 120) dark++;
            if (hi[0] > 215) white++;
          }
        }
        expect(dark, greaterThan(8), reason: '${v.name} dark rim');
        expect(white, greaterThan(4), reason: '${v.name} white core');
      }
    }
    // The field is saved and read back.
    final e = Emitter.fromJson(
      muzzleFlashEnergy.emitters.firstWhere((e) => e.ownColour).toJson(),
    );
    expect(e.ownColour, isTrue);
    expect(
      muzzleFlashSmall.emitters.first.toJson().containsKey('ownColour'),
      isFalse,
    );
  });

  test('a blast starts as a burst with spikes, not a plain blob', () {
    for (final fx in [blastSmall, blastMedium, blastLarge]) {
      final f = renderFrame(fx, 0, size: drawnFrameSize(fx));
      final colours = <int>{};
      var minX = f.width, maxX = 0, minY = f.height, maxY = 0, n = 0;
      for (var y = 0; y < f.height; y++) {
        for (var x = 0; x < f.width; x++) {
          final i = (y * f.width + x) * 4;
          if (f.rgba[i + 3] < 128) continue;
          n++;
          colours.add((f.rgba[i] << 16) | (f.rgba[i + 1] << 8) | f.rgba[i + 2]);
          minX = x < minX ? x : minX;
          maxX = x > maxX ? x : maxX;
          minY = y < minY ? y : minY;
          maxY = y > maxY ? y : maxY;
        }
      }
      expect(colours.length, greaterThan(3), reason: fx.name);
      // Spikes: it fills well under its own box (a disc fills 78%).
      final box = (maxX - minX + 1) * (maxY - minY + 1);
      expect(n / box, lessThan(0.7), reason: fx.name);
    }
  });
}
