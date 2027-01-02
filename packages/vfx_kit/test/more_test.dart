// The later groups (Driving...): every effect in the library, drawn in
// every frame, readable on bright and dark, told apart in its first
// frames, and read back from its exported files.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:test/test.dart';
import 'package:vfx_kit/vfx_kit.dart';

/// Light and dark solid pixels of [frames].
(int, int) _tones(List<FxImage> frames) {
  var dark = 0, light = 0;
  for (final f in frames) {
    for (var i = 0; i < f.rgba.length; i += 4) {
      if (f.rgba[i + 3] < 90) continue;
      final lum = (f.rgba[i] * 3 + f.rgba[i + 1] * 6 + f.rgba[i + 2]) / 10;
      if (lum < 125) dark++;
      if (lum > 165) light++;
    }
  }
  return (dark, light);
}

/// The box of what is solid in [f]: (width, height) in pixels.
(int, int) _box(FxImage f) {
  var x0 = f.width, x1 = -1, y0 = f.height, y1 = -1;
  for (var y = 0; y < f.height; y++) {
    for (var x = 0; x < f.width; x++) {
      if (f.rgba[(y * f.width + x) * 4 + 3] < 90) continue;
      if (x < x0) x0 = x;
      if (x > x1) x1 = x;
      if (y < y0) y0 = y;
      if (y > y1) y1 = y;
    }
  }
  return x1 < 0 ? (0, 0) : (x1 - x0 + 1, y1 - y0 + 1);
}

/// The eight elements whose spells come in three sizes.
const _elements = [
  'fire',
  'ice',
  'lightning',
  'wind',
  'earth',
  'water',
  'holy',
  'dark',
];

void main() {
  test('the groups, in the library after the wasteland effects', () {
    expect(moreEffectGroups.keys, [
      'Driving',
      'Walking',
      'Battle',
      'Hits',
      'Monster attacks',
      'Junkyard',
      'Magic sizes',
      'Weather',
      'Guns',
      'Row blast',
      'On a creature',
      'Catching',
      'A rare one appears',
    ]);
    expect(gunEffects.map((e) => e.name), [
      'gun_flash_ball',
      'gun_flash_tongue',
      'gun_flash_jets',
      'gun_flash_split',
      'gun_flash_hook',
      'gun_flash_star',
      'gun_flash_wide',
      'gun_flash_behind',
      'gun_smoke_puff',
      'gun_smoke_thread',
      'gun_smoke_ring',
      'gun_mist',
      'gun_ground_light',
      for (final e in ['electric', 'fire', 'poison'])
        for (final p in ['flash', 'shot', 'fly', 'hit']) 'gun_${e}_$p',
    ]);
    expect(weatherEffects.map((e) => e.name), [
      'rain_heavy',
      'blizzard',
      'ash_fall',
      'fog_drift',
    ]);
    expect(smallSpells.map((e) => e.name), [
      for (final e in _elements) 'vape_${e}_small',
    ]);
    expect(monsterEffects.map((e) => e.name), [
      'fire_breath',
      'ice_breath',
      'poison_breath',
      'spit_blob',
      'spit_splat',
      'web_shot',
      'web_left',
      'spore_cloud',
      'roar_ring',
      'stomp_stones',
      'drain_life',
      'dive_dust',
    ]);
    expect(hitEffects.map((e) => e.name), [
      'stab_heavy',
      'blunt_heavy',
      'claw_light',
      'claw_heavy',
      'bite_light',
      'bite_heavy',
      'whip_light',
      'whip_heavy',
    ]);
    expect(battleMoreEffects.map((e) => e.name), [
      'status_silence',
      'status_blind',
      'status_slow',
      'status_haste',
      'shield_break',
      'enemy_fade',
      'boss_end',
    ]);
    expect(walkingEffects.map((e) => e.name), [
      'step_sand',
      'step_snow',
      'step_puddle',
      'step_grass',
      'door_light',
      'food_steam',
      'chimney_smoke',
      'bin_flies',
      'fireflies',
      'leaves_fall',
      'campfire_sparks',
    ]);
    expect(drivingEffects.map((e) => e.name), [
      'wall_sparks',
      'speed_lines',
      'speed_lines_side',
      'skid_mark',
      'skid_mark_strip',
      'car_bonk',
      'confetti_burst',
      'confetti_fall',
    ]);
    final names = vfxLibrary.map((e) => e.name).toList();
    expect(names.toSet().length, names.length, reason: 'unique names');
    expect(
      names.sublist(names.length - moreEffects.length),
      moreEffects.map((e) => e.name),
    );
    for (final fx in moreEffects) {
      expect(moreGroupOf(fx.name), isNotNull);
      // (A light on the ground is added to it, not laid over it.)
      expect(
        fx.blend,
        fx.name == 'gun_ground_light' ? BlendMode.additive : BlendMode.alpha,
        reason: fx.name,
      );
      expect(isShooting(fx) || isWasteland(fx), isFalse, reason: fx.name);
    }
    expect(moreGroupOf('rain'), isNull);
  });

  test('every frame drawn, at the shooting effects\' scale; loops are '
      'seamless', () {
    for (final fx in moreEffects) {
      final n = drawnFrameSize(fx);
      expect(n, shootingFrame(fx), reason: fx.name);
      final frames = renderFrames(fx, size: n);
      expect(frames, hasLength(fx.frames));
      for (final (i, f) in frames.indexed) {
        // (An ending may finish on an empty one.)
        if (fx.ending == 0 || i < fx.frames - 1) {
          expect(f.litPixels, greaterThan(2), reason: '${fx.name} frame $i');
        }
      }
      if (fx.loop) expect(fx.seamless, isTrue, reason: fx.name);
    }
  });

  test('they read on bright and on dark: light and dark pixels in each', () {
    for (final fx in moreEffects) {
      final (dark, light) = _tones(renderFrames(fx, size: drawnFrameSize(fx)));
      // A skid mark is black rubber and nothing else, and the mist is the
      // black of the frame it hides (approved so: a pale edge would show it).
      if (!fx.name.startsWith('skid_mark') && fx.name != 'shadow_mist') {
        expect(light, greaterThan(12), reason: '${fx.name} light');
      }
      // (A light has no dark of its own.)
      if (fx.name != 'gun_ground_light') {
        expect(dark, greaterThan(12), reason: '${fx.name} dark');
      }
    }
  });

  test('guns: flashes with no casing or smoke in them, no two alike, big in '
      'their first frame, gone in a sixth of a second', () {
    List<bool> solid(VfxEffect fx) {
      final f = renderFrame(fx, 0.02, size: 64);
      return [for (var i = 3; i < f.rgba.length; i += 4) f.rgba[i] >= 90];
    }

    for (final fx in [...gunFlashShapes, gunFlashWide]) {
      expect(fx.aimDegrees, 0, reason: fx.name);
      expect(fx.anchorName, 'hand', reason: fx.name);
      expect(fx.duration, closeTo(1 / 6, 0.01), reason: fx.name);
      // Out of the muzzle, not back over the gun (a side jet's root is
      // round the muzzle itself).
      final n = drawnFrameSize(fx);
      final f = renderFrame(fx, 0.02, size: n);
      final px = fx.pivotX * n;
      var behind = 0, ahead = 0;
      for (var y = 0; y < n; y++) {
        for (var x = 0; x < n; x++) {
          if (f.rgba[(y * n + x) * 4 + 3] < 90) continue;
          x < px ? behind++ : ahead++;
        }
      }
      expect(ahead, greaterThan(behind * 3), reason: fx.name);
    }
    // Any two of the six differ in at least a third of what they cover.
    for (final (i, a) in gunFlashShapes.indexed) {
      for (final b in gunFlashShapes.skip(i + 1)) {
        final sa = solid(a), sb = solid(b);
        var either = 0, both = 0;
        for (var k = 0; k < sa.length; k++) {
          if (sa[k] || sb[k]) either++;
          if (sa[k] && sb[k]) both++;
        }
        expect(1 - both / either, greaterThan(1 / 3), reason: '$a $b');
      }
    }
    // Seen from behind it goes all round the muzzle and is not aimed.
    expect(gunFlashBehind.aimDegrees, isNull);
    expect(gunFlashBehind.pivotX, 0.5);
    expect(gunGroundLight.flat, isTrue);
    expect(gunEffects.where((e) => e.loop).map((e) => e.name), [
      'gun_smoke_thread',
      'gun_electric_fly',
      'gun_fire_fly',
      'gun_poison_fly',
    ]);
    // Recoloured, a flash is that colour all through: no gold left in blue.
    final blue = renderFrame(
      gunFlashStar.withTint(shootingTints['blue']!),
      0.05,
      size: 64,
    );
    for (var i = 0; i < blue.rgba.length; i += 4) {
      if (blue.rgba[i + 3] < 200) continue;
      expect(blue.rgba[i + 2], greaterThanOrEqualTo(blue.rgba[i] - 8));
    }
  });

  test('special rounds: each its own colour from flash to hit; the shot gets '
      'there when its file says', () {
    /// The mean colour of what is solid over an effect's frames.
    (double, double, double) mean(VfxEffect fx) {
      var r = 0, g = 0, b = 0, n = 0;
      for (final f in renderFrames(fx, size: drawnFrameSize(fx))) {
        for (var i = 0; i < f.rgba.length; i += 4) {
          if (f.rgba[i + 3] < 200) continue;
          r += f.rgba[i];
          g += f.rgba[i + 1];
          b += f.rgba[i + 2];
          n++;
        }
      }
      return (r / n, g / n, b / n);
    }

    for (final e in gunRounds.entries) {
      final [flash, shot, fly, hit] = e.value;
      for (final fx in e.value) {
        final (r, g, b) = mean(fx);
        final most = [r, g, b].reduce(math.max);
        expect(most, switch (e.key) {
          'electric' => b,
          'fire' => r,
          _ => g,
        }, reason: fx.name);
        expect(sidecar(fx)['tint'], isNotNull, reason: fx.name);
      }
      expect(flash.aimDegrees, 0);
      expect(fly.aimDegrees, 0);
      expect(fly.loop, isTrue);
      expect(hit.anchorName, 'chest');
      expect(shot.reachMetres, shotReach);
      expect(sidecar(shot)['travelSeconds'], shot.travelSeconds);
      final n = drawnFrameSize(shot);
      double front(double t) {
        final f = renderFrame(shot, t, size: n);
        var x1 = 0;
        for (var y = 0; y < n; y++) {
          for (var x = 0; x < n; x++) {
            if (f.rgba[(y * n + x) * 4 + 3] >= 90 && x > x1) x1 = x;
          }
        }
        return (x1 / n - shot.pivotX) * shot.billboardMetres;
      }

      expect(front(0.001), lessThan(0.6), reason: shot.name);
      expect(
        front(shot.travelSeconds!),
        closeTo(shotReach, 0.35),
        reason: shot.name,
      );
    }
  });

  test('driving: each has its own shape from the start', () {
    FxImage first(VfxEffect fx, [double t = 0.03]) =>
        renderFrame(fx, t, size: drawnFrameSize(fx));
    // The bonk is taller than wide (it squeezes out across the hit).
    final (bw, bh) = _box(first(carBonk));
    expect(bh, greaterThan(bw * 1.5));
    // Wall sparks are thrown back: all but the contact is left of it.
    final n = drawnFrameSize(wallSparks);
    final f = renderFrame(wallSparks, 0.2, size: n);
    var left = 0, right = 0;
    final px = (wallSparks.pivotX * n).round();
    for (var y = 0; y < n; y++) {
      for (var x = 0; x < n; x++) {
        if (f.rgba[(y * n + x) * 4 + 3] < 90) continue;
        x < px - 2 ? left++ : right++;
      }
    }
    expect(left, greaterThan(right * 2));
    expect(wallSparks.aimDegrees, 180);
    // Speed lines keep the middle of the screen clear.
    final sn = drawnFrameSize(speedLines);
    for (final s in renderFrames(speedLines, size: sn)) {
      for (var y = sn * 3 ~/ 8; y < sn * 5 ~/ 8; y++) {
        for (var x = sn * 3 ~/ 8; x < sn * 5 ~/ 8; x++) {
          expect(s.rgba[(y * sn + x) * 4 + 3], lessThan(90));
        }
      }
    }
    // Confetti goes up in a fan: wider later than at the start, and in
    // at least five colours.
    final c0 = _box(first(confettiBurst)), c1 = _box(first(confettiBurst, 0.3));
    expect(c1.$1, greaterThan(c0.$1 * 2));
    final cf = first(confettiBurst, 0.3);
    final hues = <int>{};
    for (var i = 0; i < cf.rgba.length; i += 4) {
      if (cf.rgba[i + 3] < 250) continue;
      hues.add(
        (cf.rgba[i] >> 6) << 4 |
            (cf.rgba[i + 1] >> 6) << 2 |
            cf.rgba[i + 2] >> 6,
      );
    }
    expect(hues.length, greaterThanOrEqualTo(5));
    expect(confettiFall.tile, isTrue);
    expect(speedLinesSide.tile, isTrue);
  });

  test('walking: each has its own shape from the start', () {
    FxImage at(VfxEffect fx, double t) =>
        renderFrame(fx, t, size: drawnFrameSize(fx));
    // Four steps, four colours: what is drawn is mostly sand, white,
    // blue and green.
    (int, int, int) mean(VfxEffect fx) {
      var r = 0, g = 0, b = 0, n = 0;
      for (final f in renderFrames(fx, size: drawnFrameSize(fx))) {
        for (var i = 0; i < f.rgba.length; i += 4) {
          if (f.rgba[i + 3] < 200) continue;
          r += f.rgba[i];
          g += f.rgba[i + 1];
          b += f.rgba[i + 2];
          n++;
        }
      }
      return (r ~/ n, g ~/ n, b ~/ n);
    }

    final sand = mean(stepSand), puddle = mean(stepPuddle);
    final grass = mean(stepGrass), snow = mean(stepSnow);
    expect(sand.$1, greaterThan(sand.$3 + 40));
    expect(puddle.$3, greaterThan(puddle.$1 + 40));
    expect(grass.$2, greaterThan(grass.$1 + 30));
    expect(grass.$2, greaterThan(grass.$3 + 30));
    expect(snow.$1 + snow.$2 + snow.$3, greaterThan(540));
    // The puddle's ripple runs out along the ground: wide and low.
    final (pw, _) = _box(at(stepPuddle, 0.25));
    expect(pw, greaterThan(drawnFrameSize(stepPuddle) ~/ 2));
    // The door's light: a tall thin slit first, a wide wedge after.
    final (w0, h0) = _box(at(doorLight, 0.02));
    final (w1, h1) = _box(at(doorLight, 0.6));
    expect(h0, greaterThan(w0 * 6));
    expect(w1, greaterThan(w0 * 4));
    expect(h1, greaterThanOrEqualTo(h0 - 2));
    // Steam and sparks rise from the pivot; chimney smoke leans right.
    for (final fx in [foodSteam, campfireSparks, chimneySmoke]) {
      final n = drawnFrameSize(fx), py = (fx.pivotY * n).round();
      final f = at(fx, 0.5);
      for (var y = py + 4; y < n; y++) {
        for (var x = 0; x < n; x++) {
          expect(f.rgba[(y * n + x) * 4 + 3], lessThan(90), reason: fx.name);
        }
      }
    }
    final cn = drawnFrameSize(chimneySmoke);
    final cf = at(chimneySmoke, 1.0);
    var leftOf = 0, rightOf = 0;
    final cx = (chimneySmoke.pivotX * cn).round();
    for (var y = 0; y < cn ~/ 2; y++) {
      for (var x = 0; x < cn; x++) {
        if (cf.rgba[(y * cn + x) * 4 + 3] < 90) continue;
        x < cx ? leftOf++ : rightOf++;
      }
    }
    expect(rightOf, greaterThan(leftOf * 2));
    expect(leavesFall.tile, isTrue);
    // Loops that go on: flies, fireflies, leaves, steam, smoke, sparks.
    expect(walkingEffects.where((e) => e.loop).map((e) => e.name), [
      'food_steam',
      'chimney_smoke',
      'bin_flies',
      'fireflies',
      'leaves_fall',
      'campfire_sparks',
    ]);
    // The gloom emote is there with the others.
    expect(emoteGlyphs.keys, contains('gloom'));
    expect(emoteSprite('gloom').width, emoteSize);
  });

  test('battle: each has its own shape from the start', () {
    FxImage at(VfxEffect fx, double t) =>
        renderFrame(fx, t, size: drawnFrameSize(fx));
    int count(FxImage f, bool Function(int r, int g, int b) ok) {
      var n = 0;
      for (var i = 0; i < f.rgba.length; i += 4) {
        if (f.rgba[i + 3] >= 200 &&
            ok(f.rgba[i], f.rgba[i + 1], f.rgba[i + 2])) {
          n++;
        }
      }
      return n;
    }

    // Silence: a red cross in a white ring, in every frame.
    for (final f in renderFrames(statusSilence, size: 64)) {
      expect(
        count(f, (r, g, b) => r > 200 && g < 110 && b < 110),
        greaterThan(40),
      );
      expect(
        count(f, (r, g, b) => r > 240 && g > 240 && b > 240),
        greaterThan(30),
      );
    }
    // Blind: mostly dark, a band wider than tall.
    final blind = at(statusBlind, 0.5);
    expect(count(blind, (r, g, b) => r + g + b < 150), greaterThan(150));
    final (bw, bh) = _box(blind);
    expect(bw, greaterThan(bh));
    // Slow goes down, fast goes across: where the drawing sits.
    final (sw, sh) = _box(at(statusSlow, 1.0));
    final (hw, hh) = _box(at(statusHaste, 0.3));
    expect(sh, greaterThan(sw));
    expect(
      count(at(statusSlow, 1.0), (r, g, b) => b > r + 60 && b > g + 60),
      greaterThan(60),
    );
    expect(
      count(at(statusHaste, 0.3), (r, g, b) => r > 200 && g > 150 && b < 90),
      greaterThan(60),
    );
    expect(hw, greaterThan(40));
    expect(hh, greaterThan(40));
    // The shield stands whole first, then is in pieces further out.
    final (w0, _) = _box(at(shieldBreak, 0.02));
    final (w1, _) = _box(at(shieldBreak, 0.4));
    expect(w0, inInclusiveRange(40, 70));
    expect(w1, greaterThan(w0));
    expect(
      at(shieldBreak, 0.4).litPixels,
      lessThan(at(shieldBreak, 0.02).litPixels),
    );
    // The monster breaks up from the feet: early on only the bottom.
    final n = drawnFrameSize(enemyFade);
    final early = at(enemyFade, 0.03);
    for (var y = 0; y < n ~/ 2; y++) {
      for (var x = 0; x < n; x++) {
        expect(early.rgba[(y * n + x) * 4 + 3], lessThan(90));
      }
    }
    // The boss's end is longer than any other, builds, and blows at its
    // time.
    expect(bossEnd.duration, greaterThan(2.5));
    expect(bossEnd.duration, greaterThan(enemyFade.duration * 2));
    final t = bossEnd.travelSeconds!;
    final b1 = _box(at(bossEnd, 0.5)), b2 = _box(at(bossEnd, t - 0.1));
    final b3 = _box(at(bossEnd, t + 0.45));
    expect(b2.$1, greaterThan(b1.$1));
    expect(b3.$1, greaterThan(b2.$1));
    expect(sidecar(bossEnd)['travelSeconds'], t);
    // The four states loop; the three ends do not.
    expect(battleMoreEffects.where((e) => e.loop).map((e) => e.name), [
      'status_silence',
      'status_blind',
      'status_slow',
      'status_haste',
    ]);
  });

  test('hits: each kind has its own shape, heavy bigger than light', () {
    FxImage at(VfxEffect fx, double t) =>
        renderFrame(fx, t, size: drawnFrameSize(fx));
    // Metres across and up of what is drawn at its biggest.
    (double, double) metres(VfxEffect fx) {
      final n = drawnFrameSize(fx);
      var w = 0, h = 0;
      for (final f in renderFrames(fx, size: n)) {
        final (a, b) = _box(f);
        if (a > w) w = a;
        if (b > h) h = b;
      }
      return (w * fx.billboardMetres / n, h * fx.billboardMetres / n);
    }

    for (final (light, heavy) in [
      (clawLight, clawHeavy),
      (biteLight, biteHeavy),
      (whipLight, whipHeavy),
    ]) {
      final (lw, lh) = metres(light);
      final (hw, hh) = metres(heavy);
      expect(hw * hh, greaterThan(lw * lh * 1.4), reason: heavy.name);
      expect(heavy.duration, greaterThan(light.duration));
    }

    /// Runs of solid pixels along row [y].
    int runs(FxImage f, int y) {
      var n = 0;
      var on = false;
      for (var x = 0; x < f.width; x++) {
        final a = f.rgba[(y * f.width + x) * 4 + 3] >= 200;
        if (a && !on) n++;
        on = a;
      }
      return n;
    }

    // A claw is three separate lines, from the first frame.
    for (final fx in [clawLight, clawHeavy]) {
      final n = drawnFrameSize(fx);
      for (final t in [0.0, 1 / 24, 2 / 24, 3 / 24]) {
        final f = at(fx, t);
        final most = [for (var y = 0; y < n; y++) runs(f, y)];
        expect(most, contains(3), reason: '${fx.name} at $t');
      }
      // Half way down them all, exactly three.
      expect(runs(at(fx, 3 / 24), n * 2 ~/ 5), 3, reason: fx.name);
    }
    // Teeth: two rows apart with a gap between, then shut.
    for (final fx in [biteLight, biteHeavy]) {
      final n = drawnFrameSize(fx);
      int middle(FxImage f) {
        var c = 0;
        for (var x = 0; x < n; x++) {
          if (f.rgba[((n ~/ 2) * n + x) * 4 + 3] >= 200) c++;
        }
        return c;
      }

      expect(middle(at(fx, 0)), lessThan(n ~/ 12), reason: fx.name);
      expect(middle(at(fx, 0.14)), greaterThan(n ~/ 3), reason: fx.name);
      expect(_box(at(fx, 0)).$2, greaterThan(_box(at(fx, 0.14)).$2));
    }
    // A stab: a level lance first, then taller than it was and splinters
    // out of the back (to the right).
    final (sw, sh) = _box(at(stabHeavy, 1 / 24));
    expect(sw, greaterThan(sh * 3));
    expect(_box(at(stabHeavy, 0.15)).$2, greaterThan(sh * 2));
    expect(stabHeavy.aimDegrees, 0);
    // A blow: wide star with no travel.
    final (bw, bh) = _box(at(bluntHeavy, 1 / 24));
    expect(bw, greaterThan(bh));
    // A whip comes from the left; its crack stands on the pivot.
    for (final (fx, crack) in [(whipLight, 0.1), (whipHeavy, 0.3)]) {
      final n = drawnFrameSize(fx), px = (fx.pivotX * n).round();
      final f0 = at(fx, 0);
      for (var y = 0; y < n; y++) {
        for (var x = px; x < n; x++) {
          expect(f0.rgba[(y * n + x) * 4 + 3], lessThan(90), reason: fx.name);
        }
      }
      expect(at(fx, crack).rgba[(n ~/ 2 * n + px) * 4 + 3], 255);
    }
  });

  test('monster attacks: each has its own shape from the start', () {
    FxImage at(VfxEffect fx, double t) =>
        renderFrame(fx, t, size: drawnFrameSize(fx));
    bool on(FxImage f, int x, int y) => f.rgba[(y * f.width + x) * 4 + 3] >= 90;

    /// How tall what is drawn is between metres [a] and [b] to the right
    /// of the pivot.
    double tall(VfxEffect fx, FxImage f, double a, double b) {
      final ppm = f.width / fx.billboardMetres, px = fx.pivotX * f.width;
      var y0 = f.height, y1 = -1;
      for (var x = (px + a * ppm).round(); x < px + b * ppm; x++) {
        for (var y = 0; y < f.height; y++) {
          if (!on(f, x, y)) continue;
          if (y < y0) y0 = y;
          if (y > y1) y1 = y;
        }
      }
      return y1 < 0 ? 0 : (y1 - y0 + 1) / ppm;
    }

    // The breaths: cones that open away from the mouth and get as far as
    // they say, when they say.
    for (final fx in [fireBreath, iceBreath, poisonBreath]) {
      final f = at(fx, 0.55);
      final near = tall(fx, f, 0, 0.35);
      expect(tall(fx, f, 1.1, 1.8), greaterThan(near * 2), reason: fx.name);
      expect(tall(fx, f, 1.1, 1.8), greaterThan(0.9), reason: fx.name);
      expect(fx.aimDegrees, 0);
      expect(fx.reachMetres, monsterReach);
      expect(tall(fx, at(fx, 0.05), 1.5, 2.5), 0, reason: fx.name);
      final far = particlesAt(fx, fx.travelSeconds! + 0.1).map((p) => p.x);
      expect(far.reduce((a, b) => a > b ? a : b), greaterThan(2.0));
    }
    // The three breaths are drawn with different sprites, not one breath
    // in three colours.
    expect({
      for (final fx in [fireBreath, iceBreath, poisonBreath])
        fx.emitters.map((e) => e.sprite.name).toSet().join(' '),
    }, hasLength(3));

    // The blob is a loop with its lump ahead of its tail; the splat is
    // flat out at once, then runs down.
    expect(spitBlob.loop, isTrue);
    expect(
      tall(spitBlob, at(spitBlob, 0), 0, 0.1),
      greaterThan(tall(spitBlob, at(spitBlob, 0), -0.4, -0.35) * 1.5),
    );
    int lowest(VfxEffect fx, double t) {
      final f = at(fx, t);
      for (var y = f.height - 1; y >= 0; y--) {
        for (var x = 0; x < f.width; x++) {
          if (on(f, x, y)) return y;
        }
      }
      return 0;
    }

    expect(_box(at(spitSplat, 0.06)).$1, greaterThan(60));
    expect(lowest(spitSplat, 0.6), greaterThan(lowest(spitSplat, 0) + 8));

    // The net opens as it flies; the web left behind is mostly holes,
    // the same all through the loop.
    for (final (a, b) in [(0.0, 0.06), (0.06, 0.12), (0.12, 0.2)]) {
      expect(_box(at(webShot, b)).$2, greaterThan(_box(at(webShot, a)).$2 + 6));
    }
    expect(webLeft.loop, isTrue);
    final web = renderFrames(webLeft, size: drawnFrameSize(webLeft));
    for (final f in web) {
      final (w, h) = _box(f);
      expect(f.litPixels, lessThan(w * h * 0.5));
      expect((f.litPixels - web.first.litPixels).abs(), lessThan(160));
    }

    // Spores go up and hang; the roar goes out the same all round.
    expect(_box(at(sporeCloud, 0)).$2, lessThan(24));
    expect(_box(at(sporeCloud, 0.6)).$2, greaterThan(60));
    for (final t in [0.1, 0.3, 0.5]) {
      final (w, h) = _box(at(roarRing, t));
      expect((w - h).abs(), lessThan(14));
    }
    expect(
      _box(at(roarRing, 0.3)).$1,
      greaterThan(_box(at(roarRing, 0.05)).$1 * 2),
    );

    // A stomp's stones land further out than they started, on both sides.
    final stones = particlesAt(
      stompStones,
      0.3,
    ).where((p) => stompStones.emitters[p.emitter].sprite.name == 'rock');
    expect(stones.where((p) => p.x < -1), isNotEmpty);
    expect(stones.where((p) => p.x > 1), isNotEmpty);
    expect(stones.where((p) => p.y > 0.4), isNotEmpty);

    // The drain flows from the target (at its reach) to the mouth at the
    // pivot: every drop is born there, goes left and ends at the mouth.
    expect(drainLife.loop, isTrue);
    expect(drainLife.reachMetres, monsterReach);
    final drops = drainLife.emitters.where((e) => e.gravity != 0).toList();
    expect(drops, hasLength(18));
    for (final e in drops) {
      expect(e.offsetX, monsterReach);
      final a = e.direction * 3.141592653589793 / 180, t = e.lifeMax;
      final vx = e.speedMax * math.cos(a), vy = e.speedMax * math.sin(a);
      expect(e.offsetX + vx * t, closeTo(0, 0.02));
      expect(vy * t + 0.5 * e.gravity * t * t, closeTo(0, 0.02));
    }

    // The dive comes down from the upper left and throws its dust on to
    // the right.
    final (dx0, dx1) = (
      particlesAt(diveDust, 0).map((p) => p.x).reduce((a, b) => a + b),
      particlesAt(diveDust, 0.5).map((p) => p.x).reduce((a, b) => a + b),
    );
    expect(dx0, lessThan(0));
    expect(dx1, greaterThan(0));

    expect(monsterEffects.where((e) => e.loop).map((e) => e.name), [
      'spit_blob',
      'web_left',
      'drain_life',
    ]);
  });

  test('magic: every element in three sizes, each smaller one smaller and '
      'shorter, on the same place', () {
    // Metres across and up of all that is drawn over the whole effect.
    (double, double) extent(VfxEffect fx) {
      const n = 128;
      var x0 = n, x1 = -1, y0 = n, y1 = -1;
      for (final f in renderFrames(fx, size: n)) {
        for (var y = 0; y < n; y++) {
          for (var x = 0; x < n; x++) {
            if (f.rgba[(y * n + x) * 4 + 3] < 90) continue;
            if (x < x0) x0 = x;
            if (x > x1) x1 = x;
            if (y < y0) y0 = y;
            if (y > y1) y1 = y;
          }
        }
      }
      final m = fx.billboardMetres / n;
      return ((x1 - x0 + 1) * m, (y1 - y0 + 1) * m);
    }

    double area(VfxEffect fx) {
      final (w, h) = extent(fx);
      return w * h;
    }

    VfxEffect named(String n) => vfxLibrary.firstWhere((e) => e.name == n);
    for (final e in _elements) {
      final small = named('vape_${e}_small');
      final medium = named('vape_$e'), big = named('vape_${e}_big');
      expect(area(small), lessThan(area(medium)), reason: e);
      expect(area(medium), lessThan(area(big)), reason: e);
      expect(small.duration, lessThan(medium.duration), reason: e);
      expect(small.anchorName, medium.anchorName, reason: e);
      // Narrower and lower, not just less of it.
      expect(extent(small).$1, lessThan(extent(medium).$1), reason: e);
      expect(extent(small).$2, lessThan(extent(medium).$2), reason: e);
      // One family: the small one's first part is the medium's own vapour
      // in its own colours, and all three have the outline.
      final a = small.emitters.first, b = medium.emitters.first;
      expect(a.sprite, SpriteShape.billow, reason: e);
      expect(
        [for (final k in a.colour) (k.t, k.value)],
        [for (final k in b.colour) (k.t, k.value)],
        reason: e,
      );
      expect(a.homeTint, small.tint, reason: e);
      expect({small.edge, medium.edge, big.edge}, {magicEdge}, reason: e);
      // The element's vapour is in all three.
      for (final fx in [small, medium, big]) {
        expect(
          fx.emitters.any((x) => x.sprite == SpriteShape.billow),
          isTrue,
          reason: fx.name,
        );
      }
    }
    // Eight shapes: no two of them cover the same cells half way.
    final shapes = [
      for (final fx in smallSpells)
        () {
          final f = renderFrame(fx, 0.25, size: 64);
          return {
            for (var i = 0; i < 64 * 64; i += 2)
              if (f.rgba[i * 4 + 3] >= 200) i,
          };
        }(),
    ];
    for (var i = 0; i < shapes.length; i++) {
      for (var j = i + 1; j < shapes.length; j++) {
        final both = shapes[i].intersection(shapes[j]).length;
        final all = shapes[i].union(shapes[j]).length;
        expect(
          both / all,
          lessThan(0.6),
          reason: '${smallSpells[i].name} ${smallSpells[j].name}',
        );
      }
    }
  });

  test('weak spots mended: ash shows at night, fog comes in broken banks, '
      'ice on bright, teeth clear', () {
    // Ash: in every frame most of what falls stands out from a night sky.
    const night = [0x1C, 0x1C, 0x28];
    final an = drawnFrameSize(ashFall);
    for (final f in renderFrames(ashFall, size: an)) {
      var seen = 0, all = 0;
      for (var i = 0; i < f.rgba.length; i += 4) {
        if (f.rgba[i + 3] < 128) continue;
        all++;
        var d = 0;
        for (var c = 0; c < 3; c++) {
          d += (f.rgba[i + c] - night[c]).abs();
        }
        if (d > 120) seen++;
      }
      expect(seen / all, greaterThan(0.6));
    }
    // Fog: along the ground its top rises and falls by a quarter of a metre,
    // at three depths going by at two speeds.
    final n = drawnFrameSize(fogDrift);
    final f = renderFrame(fogDrift, 1, size: n);
    final tops = [
      for (var x = 0; x < n; x++)
        () {
          for (var y = n * 2 ~/ 5; y < n; y++) {
            if (f.rgba[(y * n + x) * 4 + 3] > 120) return y;
          }
          return n;
        }(),
    ];
    tops.sort();
    expect((tops[n * 9 ~/ 10] - tops[n ~/ 10]) * 2.0 / n, greaterThan(0.25));
    expect(
      fogDrift.emitters.map((e) => e.speedMin.toStringAsFixed(2)).toSet(),
      hasLength(2),
    );
    expect(iceBreath.edge, greaterThan(0));
    // The bits of a bite are drawn before (behind) the first tooth.
    for (final fx in [biteLight, biteHeavy]) {
      final bits = fx.emitters.lastIndexWhere((e) => e.burst > 1);
      final teeth = fx.emitters.indexWhere((e) => e.burst == 1);
      expect(bits, lessThan(teeth), reason: fx.name);
    }
  });

  test('in motion: a loop closes without a jump, a one-shot plays out', () {
    double ink(FxImage f) {
      var s = 0.0;
      for (var i = 3; i < f.rgba.length; i += 4) {
        s += f.rgba[i];
      }
      return s;
    }

    double change(FxImage a, FxImage b) {
      var s = 0.0;
      for (var i = 3; i < a.rgba.length; i += 4) {
        s += (a.rgba[i] - b.rgba[i]).abs();
      }
      return s;
    }

    // Every loop there is; the one-shots of this batch.
    for (final fx in vfxLibrary) {
      if (fx.frames < 2 || !fx.loop && !moreEffects.contains(fx)) continue;
      final f = renderFrames(fx, size: drawnFrameSize(fx));
      if (fx.loop) {
        final steps = [
          for (var i = 0; i + 1 < f.length; i++) change(f[i], f[i + 1]),
        ]..sort();
        // The step from the last frame back to the first is like any other.
        expect(
          change(f.last, f.first),
          lessThan(steps.last * 1.25 + 255),
          reason: fx.name,
        );
      } else {
        final most = f.map(ink).reduce((a, b) => a > b ? a : b);
        expect(ink(f.last) / most, lessThan(0.25), reason: fx.name);
      }
    }
  });

  test('nothing is cut off at the side of its frame, in any colour', () {
    // Tiles join their neighbours; speed lines run off the screen and a
    // skid mark on into the next one. (A row blast's open sides, too: what
    // is there goes on in the next square, row_blast_test.dart; its shut
    // sides are held here.)
    const open = {'speed_lines', 'skid_mark'};
    for (final fx in moreEffects) {
      if (fx.tile || open.contains(fx.name)) continue;
      final n = drawnFrameSize(fx);
      for (final (i, f) in renderFrames(fx, size: n).indexed) {
        final side = [0, 0, 0, 0];
        for (var k = 0; k < n; k++) {
          for (final (s, p) in [
            k * n,
            k * n + n - 1,
            k,
            (n - 1) * n + k,
          ].indexed) {
            if (f.rgba[p * 4 + 3] >= 100) side[s]++;
          }
        }
        final joins = rowBlastSides(fx.name)?.keys ?? const <String>[];
        for (final (s, name) in ['left', 'right', 'up', 'down'].indexed) {
          if (joins.contains(name)) side[s] = 0;
        }
        // A stray bit may cross; a shape may not.
        expect(
          side,
          everyElement(lessThan((n / 24).ceil())),
          reason: '${fx.name} frame $i',
        );
      }
    }
  });

  test('edge: a dark line round the shape, nothing else in the frame '
      'changes; it survives the file', () {
    for (final name in ['vape_ice', 'vape_wind', 'vape_holy']) {
      final fx = vfxLibrary.firstWhere((e) => e.name == name);
      expect(fx.edge, greaterThan(0));
      expect(VfxEffect.fromJson(fx.toJson()).edge, fx.edge);
      expect(fx.withTint(0xFFFF0000).edge, fx.edge);
      final n = drawnFrameSize(fx);
      final (d0, _) = _tones(renderFrames(fx.withEdge(0), size: n));
      final (d1, _) = _tones(renderFrames(fx, size: n));
      expect(d1, greaterThan(d0 + 200), reason: name);
      // It only ever adds: what was solid stays solid.
      final off = renderFrame(fx.withEdge(0), 0.5, size: n);
      final on = renderFrame(fx, 0.5, size: n);
      for (var i = 3; i < on.rgba.length; i += 4) {
        expect(on.rgba[i], greaterThanOrEqualTo(off.rgba[i]), reason: name);
      }
    }
  });

  test('home tint: as drawn under its own tint, turned all through under '
      'another', () {
    double hue(VfxEffect fx, bool Function(int r, int g, int b) want) {
      var hit = 0, all = 0;
      for (final f in renderFrames(fx, size: drawnFrameSize(fx))) {
        for (var i = 0; i < f.rgba.length; i += 4) {
          final r = f.rgba[i], g = f.rgba[i + 1], b = f.rgba[i + 2];
          if (f.rgba[i + 3] < 120) continue;
          final hi = [r, g, b].reduce((a, b) => a > b ? a : b);
          final lo = [r, g, b].reduce((a, b) => a < b ? a : b);
          if (hi - lo < 40) continue;
          all++;
          if (want(r, g, b)) hit++;
        }
      }
      expect(all, greaterThan(100), reason: fx.name);
      return hit / all;
    }

    final blue = shootingTints['blue']!, green = shootingTints['green']!;
    for (final fx in [
      fireBreath,
      vapeFireSmall,
      vapeEarthSmall,
      rainHeavy,
      blizzard,
      fogDrift,
    ]) {
      expect(
        hue(fx.withTint(blue), (r, g, b) => b >= r && b >= g),
        greaterThan(0.99),
        reason: '${fx.name} blue',
      );
      expect(
        hue(fx.withTint(green), (r, g, b) => g >= r && g >= b),
        greaterThan(0.99),
        reason: '${fx.name} green',
      );
      final back = VfxEffect.fromJson(fx.toJson());
      expect(
        back.emitters.map((e) => e.homeTint),
        fx.emitters.map((e) => e.homeTint),
      );
    }
    // The white versions are white and grey, with no colour left in them.
    for (final fx in [fireBreath, sporeCloud, vapeFireSmall]) {
      for (final e in fx.emitters.where((e) => e.homeTint != null)) {
        for (final k in e.colour) {
          final (r, g, b) = tinted(e, k.value, 0xFFFFFFFF);
          expect([g, b], everyElement(closeTo(r, 1e-9)), reason: fx.name);
        }
      }
    }
    // Its own orange keeps the yellow heart.
    expect(
      hue(fireBreath, (r, g, b) => r > 200 && g > 190 && b < 190),
      greaterThan(0.08),
    );
  });

  test('weather: tiles that meet on every edge, each going its own way', () {
    for (final fx in weatherEffects) {
      expect(fx.loop && fx.tile, isTrue, reason: fx.name);
      expect(fx.billboardMetres, 2.0);
      expect(fx.strip, fx.name == 'fog_drift');
      final n = drawnFrameSize(fx);
      final edges = {'left': 0, 'right': 0, 'top': 0, 'bottom': 0};
      for (final f in renderFrames(fx, size: n)) {
        void look(String e, int x, int y) {
          if (f.rgba[(y * n + x) * 4 + 3] >= 60) edges[e] = edges[e]! + 1;
        }

        for (var i = 0; i < n; i++) {
          look('left', 0, i);
          look('right', n - 1, i);
          look('top', i, 0);
          look('bottom', i, n - 1);
        }
      }
      // As much crosses one edge as the one it meets, near enough.
      expect(edges['left'], greaterThan(40), reason: fx.name);
      expect(
        edges['right']! / edges['left']!,
        inInclusiveRange(0.6, 1.6),
        reason: fx.name,
      );
      if (fx.strip) {
        expect(edges['top'], 0, reason: fx.name);
      } else {
        expect(edges['top'], greaterThan(40), reason: fx.name);
        expect(
          edges['bottom']! / edges['top']!,
          inInclusiveRange(0.6, 1.6),
          reason: fx.name,
        );
      }
    }
    (double, double) way(VfxEffect fx) {
      var x = 0.0, y = 0.0, n = 0;
      for (final p in particlesAt(fx, 0.2)) {
        x += p.vx;
        y += p.vy;
        n++;
      }
      return (x / n, y / n);
    }

    // Rain drives down, harder than the light one, and there is more of
    // it; a blizzard goes across; ash comes down slower than either.
    final (_, light) = way(rain);
    final (rx, ry) = way(rainHeavy);
    expect(ry, lessThan(light * 1.5));
    expect(ry.abs(), greaterThan(rx.abs() * 3));
    int lit(VfxEffect fx) => renderFrame(fx, 0.2, size: 96).litPixels;
    expect(lit(rainHeavy), greaterThan(lit(rain) * 3));
    expect(rainHeavy.duration, rain.duration);
    final (bx, by) = way(blizzard);
    expect(bx.abs(), greaterThan(by.abs() * 2));
    final (_, ay) = way(ashFall);
    expect(ay, lessThan(0));
    expect(ay, greaterThan(-1.5));
    // Embers in the ash keep their glow whatever the tint.
    expect(ashFall.emitters.where((e) => e.ownColour), hasLength(1));
    // The fog lies in the bottom metre or so, going left, with gaps.
    final n = drawnFrameSize(fogDrift);
    for (final f in renderFrames(fogDrift, size: n)) {
      for (var y = 0; y < n * 2 ~/ 5; y++) {
        for (var x = 0; x < n; x++) {
          expect(f.rgba[(y * n + x) * 4 + 3], lessThan(60));
        }
      }
    }
    expect(way(fogDrift).$1, lessThan(0));
  });

  test('recoloured: same frame size, the tint\'s colour in what is drawn', () {
    for (final name in moreTintable) {
      final fx = moreEffects.firstWhere((e) => e.name == name);
      for (final e in shootingTints.entries) {
        final t = fx.withTint(e.value, suffix: e.key);
        expect(drawnFrameSize(t), drawnFrameSize(fx), reason: t.name);
      }
      (int, int) redBlue(String tint) {
        var r = 0, b = 0;
        for (final f in renderFrames(
          fx.withTint(shootingTints[tint]!, suffix: tint),
          size: 64,
        )) {
          for (var i = 0; i < f.rgba.length; i += 4) {
            if (f.rgba[i + 3] < 90) continue;
            r += f.rgba[i];
            b += f.rgba[i + 2];
          }
        }
        return (r, b);
      }

      final (r, b) = redBlue('red');
      expect(r, greaterThan(b * 1.1), reason: '$name red');
      final (r2, b2) = redBlue('blue');
      expect(b2, greaterThan(r2 * 1.1), reason: '$name blue');
    }
    for (final fx in morePackTinted) {
      expect(moreTintable, contains(fx.name));
      for (final t in shootingTints.keys) {
        expect(moreVariants().map((v) => v.$1.name), contains('${fx.name}_$t'));
      }
    }
  });

  test('skid marks: a strip that meets itself, a start that joins on', () {
    final n = drawnFrameSize(skidMarkStrip);
    expect(skidMarkStrip.frames, 1);
    expect(skidMarkStrip.strip, isTrue);
    final strip = renderFrames(skidMarkStrip, size: n).single;
    final start = renderFrames(skidMark, size: n).single;
    int column(FxImage f, int x) {
      var c = 0;
      for (var y = 0; y < n; y++) {
        if (f.rgba[(y * n + x) * 4 + 3] > 60) c++;
      }
      return c;
    }

    // The stripe runs edge to edge, about as thick all along, in the
    // middle of the square; nothing above or below it.
    for (var x = 0; x < n; x++) {
      expect(column(strip, x), inInclusiveRange(5, 16), reason: 'x $x');
    }
    for (var y = 0; y < n; y++) {
      if ((y - n / 2).abs() < 10) continue;
      for (var x = 0; x < n; x++) {
        expect(strip.rgba[(y * n + x) * 4 + 3], 0);
      }
    }
    // The start is thin at the left and the strip's thickness at the
    // right edge, where the strip joins on.
    expect(column(start, 2), lessThan(column(start, n - 2) - 3));
    expect(column(start, n - 2), inInclusiveRange(5, 16));
    expect(column(start, n ~/ 2), lessThan(column(start, n - 2) + 1));
  });

  test('tyre smoke comes in colours, at the white smoke\'s frame size', () {
    final colours = tyreSmokeColours();
    expect(colours, hasLength(4 * tyreSmokeTints.length));
    expect(
      moreVariants().where((v) => v.$2 == 'Driving').map((v) => v.$1.name),
      colours.map((c) => c.$1.name),
    );
    for (final (fx, base) in colours) {
      expect(tyreSmokeNames, contains(base.name));
      expect(fx.name, startsWith('${base.name}_'));
      expect(drawnFrameSize(fx), drawnFrameSize(base), reason: fx.name);
      expect(fx.tint, isNot(base.tint));
    }
    // Red smoke is red: more red than blue in what is drawn.
    final red = colours.firstWhere((c) => c.$1.name == 'tyre_smoke_medium_red');
    final f = renderFrame(red.$1, 0.5, size: drawnFrameSize(red.$1));
    var r = 0, b = 0;
    for (var i = 0; i < f.rgba.length; i += 4) {
      if (f.rgba[i + 3] < 60) continue;
      r += f.rgba[i];
      b += f.rgba[i + 2];
    }
    expect(r, greaterThan(b * 1.5));
  });

  test('they export and read back', () {
    final dir = Directory.systemTemp.createTempSync('vfx_more');
    addTearDown(() => dir.deleteSync(recursive: true));
    for (final fx in [...moreEffects, for (final (v, _) in moreVariants()) v]) {
      exportEffect(fx, dir.path);
      final j = jsonDecode(
        File('${dir.path}/${fx.name}.vfx.json').readAsStringSync(),
      ) as Map<String, Object?>;
      expect(j['format'], 'vfx-flipbook/1');
      expect(j['name'], fx.name);
      expect(j['frameCount'], fx.frames);
      expect(j['frameWidth'], exportFrameSize(fx));
      expect(j['loop'], fx.loop);
      expect(j['aimDegrees'], fx.aimDegrees);
      final back = VfxEffect.fromJson(
        (j['effect'] as Map).cast<String, Object?>(),
      );
      expect(back.emitters, hasLength(fx.emitters.length));
      expect(back.tile, fx.tile);
      expect(back.strip, fx.strip);
      final png = File('${dir.path}/${fx.name}.png').readAsBytesSync();
      // PNG header: width, height.
      final w = (png[16] << 24) | (png[17] << 16) | (png[18] << 8) | png[19];
      final h = (png[20] << 24) | (png[21] << 16) | (png[22] << 8) | png[23];
      final cols = j['columns']! as int, rows = j['rows']! as int;
      expect(cols * rows, greaterThanOrEqualTo(fx.frames));
      expect(w, exportFrameSize(fx) * cols, reason: fx.name);
      expect(h, exportFrameSize(fx) * rows);
    }
  });
}
