import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:vfx_kit/vfx_kit.dart';

/// The right-most column with something solid in it.
int _right(FxImage f, {int alpha = 40}) {
  var x1 = -1;
  for (var y = 0; y < f.height; y++) {
    for (var x = 0; x < f.width; x++) {
      if (f.rgba[(y * f.width + x) * 4 + 3] >= alpha && x > x1) x1 = x;
    }
  }
  return x1;
}

/// The lowest row with something solid in it.
int _bottom(FxImage f, {int alpha = 40}) {
  var y1 = -1;
  for (var y = 0; y < f.height; y++) {
    for (var x = 0; x < f.width; x++) {
      if (f.rgba[(y * f.width + x) * 4 + 3] >= alpha && y > y1) y1 = y;
    }
  }
  return y1;
}

void main() {
  test('all 15, in the library after the shooting effects, in order', () {
    expect(wastelandEffects.map((e) => e.name), [
      'sandstorm',
      'dust_blowing',
      'dust_devil',
      'heat_shimmer',
      'machine_sparks',
      'machine_shock',
      'machine_die',
      'oil_spray',
      'acid_splash',
      'acid_corrode',
      'missile_shot',
      'rocket_salvo',
      'casings_burst',
      'casings_stream',
      'sky_strike',
    ]);
    final names = vfxLibrary.map((e) => e.name).toList();
    final at = names.indexOf(wastelandEffects.first.name);
    expect(
      names.sublist(at, at + wastelandEffects.length),
      wastelandEffects.map((e) => e.name),
    );
    expect(names.toSet().length, names.length, reason: 'unique names');
    for (final fx in wastelandEffects) {
      expect(fx.blend, BlendMode.alpha, reason: fx.name);
      expect(
        const {'hand', 'chest', 'feet', 'head'},
        contains(fx.anchorName),
        reason: fx.name,
      );
      expect(isWasteland(fx), isTrue);
      expect(isShooting(fx), isFalse);
    }
    expect(wastelandVariants(), hasLength(3 * shootingTints.length));
  });

  test('loops run without a seam; the weather is tiles like the rain', () {
    expect(wastelandEffects.where((e) => e.loop).map((e) => e.name), [
      'sandstorm',
      'dust_blowing',
      'dust_devil',
      'heat_shimmer',
      'machine_sparks',
      'acid_corrode',
      'casings_stream',
    ]);
    for (final fx in wastelandEffects.where((e) => e.loop)) {
      expect(fx.seamless, isTrue, reason: fx.name);
      expect(sidecar(fx)['seamless'], isTrue);
    }
    expect(sandstorm.tileVolume, isTrue);
    expect(dustBlowing.strip, isTrue);
    for (final fx in [sandstorm, dustBlowing]) {
      expect(fx.tile, isTrue);
      expect(fx.billboardMetres, rain.billboardMetres);
      expect((sidecar(fx)['tile'] as Map)['metres'], [2.0, 2.0]);
      // Tiles meet: what leaves one side comes in at the other, so the
      // left and right edge columns are both in use in some frame.
      final n = drawnFrameSize(fx);
      var left = 0, right = 0;
      for (final f in renderFrames(fx, size: n)) {
        for (var y = 0; y < n; y++) {
          if (f.rgba[(y * n) * 4 + 3] > 0) left++;
          if (f.rgba[(y * n + n - 1) * 4 + 3] > 0) right++;
        }
      }
      expect(left, greaterThan(20), reason: fx.name);
      expect(right, greaterThan(20), reason: fx.name);
    }
    // Blowing dust keeps to the ground: the top half of its tile is clear.
    final n = drawnFrameSize(dustBlowing);
    for (final f in renderFrames(dustBlowing, size: n)) {
      for (var i = 0; i < n * (n ~/ 2 - 8); i++) {
        expect(f.rgba[i * 4 + 3], 0);
      }
    }
  });

  test('the missile and the salvo get to their reach at their time', () {
    for (final fx in [missileShot, rocketSalvo]) {
      expect(fx.reachMetres, shotReach);
      expect(fx.aimDegrees, 0);
      final n = drawnFrameSize(fx), ppm = n / fx.billboardMetres;
      double metres(int px) => px / ppm - fx.pivotX * fx.billboardMetres;
      expect(metres(_right(renderFrame(fx, 0.001, size: n))), lessThan(1.2));
      expect(
        metres(_right(renderFrame(fx, fx.travelSeconds! / 2, size: n))),
        lessThan(shotReach - 0.5),
        reason: fx.name,
      );
      expect(
        metres(_right(renderFrame(fx, fx.travelSeconds!, size: n))),
        closeTo(shotReach, 0.35),
        reason: fx.name,
      );
      expect(sidecar(fx)['travelSeconds'], fx.travelSeconds);
    }
    // The missile is lobbed: at half way it is well above the line it
    // was fired along, and it is back on it when it lands.
    final n = drawnFrameSize(missileShot);
    final ppm = n / missileShot.billboardMetres;
    int top(FxImage f) {
      for (var y = 0; y < n; y++) {
        for (var x = 0; x < n; x++) {
          if (f.rgba[(y * n + x) * 4 + 3] > 200) return y;
        }
      }
      return n;
    }

    final mid = top(renderFrame(missileShot, 0.3, size: n));
    expect((n / 2 - mid) / ppm, greaterThan(0.4));
    // The salvo's four leave one after another.
    expect(salvoRockets, hasLength(4));
    expect(salvoRockets.last.$1, greaterThan(salvoRockets.first.$1));
  });

  test('the strike from the sky comes down, then blows at its time', () {
    final n = drawnFrameSize(skyStrike);
    expect(n, drawnFrameSize(blastLarge));
    final t = skyStrike.travelSeconds!;
    final ground = (skyStrike.pivotY * n).round();
    // Coming down: high at first, lower later, nothing on the ground yet.
    final a = _bottom(renderFrame(skyStrike, 0.02, size: n), alpha: 200);
    final b = _bottom(renderFrame(skyStrike, t * 0.7, size: n), alpha: 200);
    expect(a, lessThan(n ~/ 3));
    expect(b, greaterThan(a + 20));
    expect(b, lessThan(ground));
    // After it lands the frame holds the big blast.
    final after = renderFrame(skyStrike, t + 0.2, size: n);
    final blast = renderFrame(blastLarge, 0.2, size: n);
    expect(after.litPixels, greaterThan(blast.litPixels * 0.8));
    expect(sidecar(skyStrike)['travelSeconds'], t);
  });

  test('exported at the shooting effects\' scale; no frame empty', () {
    for (final fx in wastelandEffects) {
      final n = drawnFrameSize(fx);
      expect(n, shootingFrame(fx));
      expect(n, inInclusiveRange(64, 192));
      final frames = renderFrames(fx, size: n);
      expect(frames, hasLength(fx.frames));
      for (final (i, f) in frames.indexed) {
        // (An ending may finish on an empty one.)
        if (fx.ending == 0 || i < fx.frames - 1) {
          expect(f.litPixels, greaterThan(2), reason: '${fx.name} frame $i');
        }
        if (fx.tile) continue;
        // Nothing solid runs off the top or the right edge.
        var edge = 0;
        for (var k = 0; k < n; k++) {
          if (f.rgba[k * 4 + 3] > 160) edge++;
          if (f.rgba[(k * n + n - 1) * 4 + 3] > 160) edge++;
        }
        expect(edge, lessThan(6), reason: '${fx.name} frame $i');
      }
    }
  });

  test('they read on bright and on dark: light and dark pixels in each', () {
    for (final fx in wastelandEffects) {
      var dark = 0, light = 0;
      for (final f in renderFrames(fx, size: drawnFrameSize(fx))) {
        for (var i = 0; i < f.rgba.length; i += 4) {
          if (f.rgba[i + 3] < 90) continue;
          final lum = (f.rgba[i] * 3 + f.rgba[i + 1] * 6 + f.rgba[i + 2]) / 10;
          if (lum < 125) dark++;
          if (lum > 165) light++;
        }
      }
      expect(dark, greaterThan(12), reason: '${fx.name} dark');
      expect(light, greaterThan(12), reason: '${fx.name} light');
    }
  });

  test('export: PNG strip and vfx.json read back, colour versions too', () {
    final dir = Directory.systemTemp.createTempSync('vfx_waste');
    addTearDown(() => dir.deleteSync(recursive: true));
    for (final fx in [...wastelandEffects, ...wastelandVariants()]) {
      exportEffect(fx, dir.path);
      final n = drawnFrameSize(fx);
      final side = jsonDecode(
        File('${dir.path}/${fx.name}.vfx.json').readAsStringSync(),
      ) as Map<String, Object?>;
      expect(side['format'], 'vfx-flipbook/1');
      expect(side['frameCount'], fx.frames);
      expect(side['frameWidth'], exportFrameSize(fx));
      expect(side['anchor'], fx.anchorName);
      expect(File('${dir.path}/${fx.name}.png').lengthSync(), greaterThan(80));
      final back = VfxEffect.fromJson(
        (side['effect'] as Map).cast<String, Object?>(),
      );
      expect(back.tint, fx.tint, reason: fx.name);
      expect(
        renderFrame(back, 0.3, size: n).rgba,
        renderFrame(fx, 0.3, size: n).rgba,
        reason: fx.name,
      );
    }
    // A colour changes the acid, not its white glints or its shape.
    final red = acidSplash.withTint(shootingTints['red']!, suffix: 'red');
    expect(
      renderFrame(red, 0.1).litPixels,
      renderFrame(acidSplash, 0.1).litPixels,
    );
    expect(
      renderFrame(red, 0.1).rgba,
      isNot(renderFrame(acidSplash, 0.1).rgba),
    );
  });
}
