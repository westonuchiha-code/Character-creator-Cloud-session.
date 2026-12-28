// The shooting effects played as a game would: a shooter on the left, a
// target 2.5 m off, each kind of shot in turn, over a dark and a bright
// scene. Writes numbered PNG frames (24 a second) into <out dir>.
//   dart run tool/shooting_scene.dart <out dir>
import 'dart:io';

import 'package:vfx_kit/vfx_kit.dart';

const ppm = 56.0, w = 448, h = 176, fpsOut = 24;

class Play {
  Play(this.fx, this.at, this.x, this.y, {this.until});
  final VfxEffect fx;

  /// Start (seconds), where the pivot goes (metres from the left, up
  /// from the ground), and for a loop when it stops.
  final double at, x, y;
  final double? until;
}

void blit(FxImage out, int oy, VfxEffect fx, FxImage f, double x, double y) {
  final n = f.width, size = (fx.frameMetres * ppm).round();
  final x0 = (x * ppm - fx.framePivotX * size).round();
  final y0 = oy + (h - 20 - y * ppm - fx.framePivotY * size).round();
  for (var yy = 0; yy < size; yy++) {
    final ty = y0 + yy;
    if (ty < oy || ty >= oy + h) continue;
    for (var xx = 0; xx < size; xx++) {
      final tx = x0 + xx;
      if (tx < 0 || tx >= w) continue;
      final s = ((yy * n ~/ size) * n + xx * n ~/ size) * 4;
      final a = f.rgba[s + 3] / 255;
      if (a == 0) continue;
      final o = (ty * w + tx) * 4;
      for (var c = 0; c < 3; c++) {
        out.rgba[o + c] = (f.rgba[s + c] * a + out.rgba[o + c] * (1 - a))
            .round();
      }
    }
  }
}

void rect(FxImage out, int x0, int y0, int x1, int y1, int c) {
  for (var y = y0; y < y1; y++) {
    for (var x = x0; x < x1; x++) {
      if (x < 0 || x >= w || y < 0 || y >= out.height) continue;
      final o = (y * w + x) * 4;
      out.rgba[o] = (c >> 16) & 0xFF;
      out.rgba[o + 1] = (c >> 8) & 0xFF;
      out.rgba[o + 2] = c & 0xFF;
      out.rgba[o + 3] = 255;
    }
  }
}

/// A plain stand-in figure, feet at [x] metres, 1.7 m tall.
void figure(FxImage out, int oy, double x, int c, {bool gun = false}) {
  final g = oy + h - 20, cx = (x * ppm).round();
  int m(double v) => (v * ppm).round();
  rect(out, cx - m(0.16), g - m(0.85), cx + m(0.16), g, c);
  rect(out, cx - m(0.22), g - m(1.42), cx + m(0.22), g - m(0.85), c);
  rect(out, cx - m(0.13), g - m(1.7), cx + m(0.13), g - m(1.45), c);
  if (gun) rect(out, cx + m(0.2), g - m(1.3), cx + m(0.62), g - m(1.22), c);
}

void main(List<String> a) {
  final dir = a.isEmpty ? 'build/shooting_scene' : a[0];
  Directory(dir).createSync(recursive: true);
  const sx = 1.6, gun = 0.64, gy = 1.26, tx = sx + gun + shotReach;
  VfxEffect t(VfxEffect fx, String tint) => fx.withTint(shootingTints[tint]!);
  final plays = <Play>[];
  var at = 0.2;
  void shot(
    VfxEffect flash,
    VfxEffect? fly,
    List<(VfxEffect, double, double)> hits, {
    double gap = 1.0,
    double? hold,
  }) {
    plays.add(
      Play(flash, at, sx + gun, gy, until: hold == null ? null : at + hold),
    );
    if (fly != null) plays.add(Play(fly, at + 0.02, sx + gun, gy));
    final land = at + 0.02 + (fly?.travelSeconds ?? 0.05);
    for (final (fx, dx, y) in hits) {
      plays.add(Play(fx, land, tx + dx, y));
    }
    at = land + gap;
  }

  shot(muzzleFlashSmall, tracerShot, [(bulletHitMetal, 0, 1.2)]);
  shot(muzzleFlashSmall, tracerShot, [(bulletHitFlesh, 0, 1.2)]);
  shot(muzzleFlashSmall, tracerShot, [(bulletMiss, 0, 1.6)], gap: 0.8);
  plays.add(Play(tracerBurst, at + 0.02, sx + gun, gy));
  plays.add(Play(tracerBurst, at + 0.27, sx + gun, gy));
  for (var k = 0; k < 6; k++) {
    plays.add(
      Play(
        k.isEven ? bulletHitMetal : bulletHitFlesh,
        at + 0.12 + k * 0.08,
        tx,
        1.0 + (k % 3) * 0.2,
      ),
    );
  }
  shot(muzzleFlashRapid, null, [], hold: 0.5, gap: 1.2);
  shot(muzzleFlashShotgun, null, [
    (bulletHitEarth, -0.3, 0),
    (bulletHitEarth, 0.3, 0),
    (bulletHitFlesh, 0, 1.1),
  ], gap: 1.1);
  plays.add(Play(gunCharge, at, sx + gun, gy, until: at + 0.75));
  at += 0.75;
  shot(muzzleFlashEnergy, energyBoltShot, [(bulletHitShield, 0, 1.1)]);
  plays.add(Play(t(gunCharge, 'violet'), at, sx + gun, gy, until: at + 0.75));
  at += 0.75;
  shot(t(muzzleFlashEnergy, 'violet'), t(energyBoltShot, 'violet'), [
    (t(bulletHitShield, 'green'), 0, 1.1),
  ]);
  shot(muzzleFlashCannon, cannonShell, [(blastMedium, 0, 0)], gap: 1.4);
  plays.add(Play(reloadGlint, at - 0.4, sx + 0.4, gy));
  shot(muzzleFlashShotgun, rocketShot, [(blastLarge, 0, 0)], gap: 1.6);
  shot(muzzleFlashSmall, null, [(blastSmall, 0, 0)], gap: 1.2);
  plays.add(Play(strafeBurst, at + 0.1, tx - 1.6, 1.1));
  shot(muzzleFlashRapid, null, [], hold: 0.5, gap: 1.2);

  final cache = <VfxEffect, List<FxImage>>{};
  final total = (at * fpsOut).ceil();
  for (var i = 0; i < total; i++) {
    final now = i / fpsOut;
    final out = FxImage(w, h * 2);
    for (final (k, (sky, ground, fig)) in [
      (0xFF1A1C2C, 0xFF2C2A34, 0xFF4A4E66),
      (0xFFA8D4F0, 0xFFE0C890, 0xFF586078),
    ].indexed) {
      final oy = k * h;
      rect(out, 0, oy, w, oy + h - 20, sky);
      rect(out, 0, oy + h - 20, w, oy + h, ground);
      figure(out, oy, sx, fig, gun: true);
      figure(out, oy, tx + 0.25, fig);
      figure(out, oy, tx + 1.25, fig);
      for (final p in plays) {
        final age = now - p.at;
        if (age < 0) continue;
        final frames = cache[p.fx] ??= renderFrames(
          p.fx,
          size: drawnFrameSize(p.fx),
          room: true,
        );
        var f = (age * p.fx.fps).floor();
        if (p.fx.loop) {
          if (p.until != null && now >= p.until!) continue;
          f %= frames.length;
        } else if (f >= frames.length) {
          continue;
        }
        blit(out, oy, p.fx, frames[f], p.x, p.y);
      }
    }
    File('$dir/f${i.toString().padLeft(4, '0')}.png')
        .writeAsBytesSync(encodePng(out));
  }
  stdout.writeln('$total frames');
}
