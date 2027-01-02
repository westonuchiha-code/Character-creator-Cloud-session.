// CPU simulation + rasteriser. Particles are evaluated in closed form from
// their spawn values, so any frame can be drawn on its own and loops repeat
// exactly.
import 'dart:math' as math;
import 'dart:typed_data';

import 'effect.dart';
import 'endings.dart';
import 'light.dart';

/// A straight-alpha RGBA8 image.
class FxImage {
  final int width, height;
  final Uint8List rgba;
  FxImage(this.width, this.height) : rgba = Uint8List(width * height * 4);

  /// How much each pixel glows by itself (255) instead of taking the
  /// scene's light (0), of an effect with both in it
  /// ([PictureLight.mixed]); null for any other.
  Uint8List? glow;

  /// Number of pixels with any alpha.
  int get litPixels {
    var n = 0;
    for (var i = 3; i < rgba.length; i += 4) {
      if (rgba[i] != 0) n++;
    }
    return n;
  }
}

/// One spawned particle (values fixed at birth).
class _Spawn {
  final Emitter em;
  final double born, life, x, y, vx, vy, spin, angle, scale, phase, lump;
  _Spawn(
    this.em,
    this.born,
    this.life,
    this.x,
    this.y,
    this.vx,
    this.vy,
    this.spin,
    this.angle,
    this.scale,
    this.phase,
    this.lump,
  );

  /// Index of the emitter in the effect.
  int ei = 0;
}

List<_Spawn> _spawns(VfxEffect fx) {
  final out = <_Spawn>[];
  for (final (i, em) in fx.emitters.indexed) {
    final rnd = math.Random(fx.seed * 7919 + i * 104729);
    double r(double a, double b) => a + (b - a) * rnd.nextDouble();
    final times = <double>[for (var k = 0; k < em.burst; k++) em.burstAt];
    final span = em.emitFor > 0
        ? math.min(em.emitFor, fx.ownDuration)
        : fx.ownDuration;
    final n = (em.rate * span).round();
    for (var k = 0; k < n; k++) {
      times.add((k + 0.6 * rnd.nextDouble()) / n * span);
    }
    for (final born in times) {
      var x = 0.0, y = 0.0;
      switch (em.shape) {
        case EmitterShape.point:
          break;
        case EmitterShape.circle:
          final a = r(0, 2 * math.pi),
              d = em.radius * math.sqrt(rnd.nextDouble());
          x = math.cos(a) * d;
          y = math.sin(a) * d;
          if (em.flatten > 0) y *= em.flatten;
        case EmitterShape.ring:
          final a = r(0, 2 * math.pi);
          x = math.cos(a) * em.radius;
          y = math.sin(a) * em.radius;
          if (em.flatten > 0) y *= em.flatten;
        case EmitterShape.box:
          x = r(-em.width / 2, em.width / 2);
          y = r(-em.height / 2, em.height / 2);
      }
      x += em.offsetX;
      y += em.offsetY;
      if (em.orbit != 0 || em.drift != 0) {
        final w = 2 * math.pi * em.orbitHz * born;
        x += em.drift * born + em.orbit * (1 - math.cos(w));
        y += em.orbit * math.sin(w);
      }
      double dir;
      if (em.outward) {
        dir = (x == 0 && y == 0) ? r(0, 2 * math.pi) : math.atan2(y, x);
        dir += r(-em.spread / 2, em.spread / 2) * math.pi / 180;
      } else {
        dir = (em.direction + r(-em.spread / 2, em.spread / 2)) * math.pi / 180;
      }
      final sp = r(em.speedMin, em.speedMax);
      var spin = r(em.spinMin, em.spinMax) * (rnd.nextBool() ? 1 : -1);
      var life = r(em.lifeMin, em.lifeMax);
      var vx = math.cos(dir) * sp, vy = math.sin(dir) * sp;
      if (fx.tileVolume) {
        // One loop long, coming back to where it started (whole tiles).
        final d = fx.duration, step = fx.billboardMetres / d;
        life = d;
        vx = (vx / step).round() * step;
        vy = (vy / step).round() * step;
        spin = (spin * d / 360).round() * 360 / d;
      }
      out.add(
        _Spawn(
          em,
          born,
          life,
          x,
          y,
          vx,
          vy,
          spin,
          r(0, 360),
          1 - em.sizeJitter * rnd.nextDouble(),
          r(0, 2 * math.pi),
          r(0, 2 * math.pi),
        )..ei = i,
      );
    }
  }
  return out;
}

/// [hz] as used by [fx]: a tile effect's repeats are rounded to whole
/// times a loop, so each particle comes back as it started.
double _hz(VfxEffect fx, double hz) => fx.tileVolume && hz != 0
    ? math.max(1, (hz * fx.duration).round()) / fx.duration
    : hz;

/// Where particle [s] is [at] seconds into its life, and its velocity
/// (metres, the effect's space; a tile effect's wrapped into its frame).
(double, double, double, double) _motion(
  VfxEffect fx,
  _Spawn s,
  double at,
  double turn,
) {
  final em = s.em;
  final k = fx.tileVolume ? 0.0 : em.drag, g = fx.tileVolume ? 0.0 : em.gravity;
  final f = k > 0 ? (1 - math.exp(-k * at)) / k : at;
  var wx = s.x + s.vx * f;
  var wy = s.y + s.vy * f + 0.5 * g * at * at;
  if (em.curl != 0) {
    final w = 2 * math.pi * _hz(fx, em.curlHz) * at * turn + s.phase;
    final amp = fx.tileVolume
        ? em.curl
        : em.curl * math.min(1.0, at / s.life * 1.6);
    wx += amp * (math.cos(w) - math.cos(s.phase));
    wy += amp * (math.sin(w) - math.sin(s.phase));
  }
  if (em.swirl != 0) {
    final (sx, sy) = _swirlAt(s, at);
    wx += sx;
    wy += sy;
  }
  final damp = k > 0 ? math.exp(-k * at) : 1.0;
  final vx = s.vx * damp, vy = s.vy * damp + g * at;
  if (fx.tile) {
    final b = fx.billboardMetres;
    final x0 = -fx.pivotX * b, y0 = -(1 - fx.pivotY) * b;
    wx = x0 + (wx - x0) % b;
    if (!fx.strip) wy = y0 + (wy - y0) % b;
  }
  return (wx, wy, vx, vy);
}

/// Where [Emitter.swirl] carries particle [s] [at] seconds into its life:
/// round the upright axis, drawn in (or out) over its life.
(double, double) _swirlAt(_Spawn s, double at) {
  final em = s.em;
  final f = (at / s.life).clamp(0.0, 1.0);
  final r = em.swirl * (1 + (em.swirlEnd - 1) * f);
  final w = 2 * math.pi * em.swirlHz * at + s.lump;
  return (r * math.cos(w), r * math.sin(w) * em.swirlTilt);
}

/// Draws the effect at time [t] seconds into a [size] x [size] frame.
/// With [room]: its whole exported frame, the same drawing with its
/// [VfxEffect.frameRoom] round it ([VfxEffect.frameSizeAt] pixels square;
/// place it by [VfxEffect.frameMetres], `framePivotX` and `framePivotY`).
FxImage renderFrame(
  VfxEffect fx,
  double t, {
  int size = 64,
  bool room = false,
}) => _render(fx, _spawns(fx), t, size, room);

/// Draws every flipbook frame of the effect ([room]: see [renderFrame]).
List<FxImage> renderFrames(VfxEffect fx, {int size = 64, bool room = false}) {
  final sp = _spawns(fx);
  return [
    for (var i = 0; i < fx.frames; i++) _render(fx, sp, i / fx.fps, size, room),
  ];
}

/// How [s] still shows at [age] seconds: how far through its life (1 when
/// past it), where on its way (seconds), and what is left of its size and
/// its opacity. Null: not there. Only in an effect's ending
/// ([VfxEffect.ending]) does one that would vanish while it still shows go
/// out over [endingLinger] frames.
({double life, double at, double size, double alpha})? _shows(
  VfxEffect fx,
  _Spawn s,
  double age,
) {
  if (age < 0) return null;
  final natural = age < s.life
      ? (life: age / s.life, at: age, size: 1.0, alpha: 1.0)
      : null;
  final lastOwn = (fx.ownFrames - 1) / fx.fps + 1e-9;
  // (The authored frames, and what is gone in them: as they were.)
  if (fx.ending == 0 || s.born + age <= lastOwn || s.born + s.life <= lastOwn) {
    return natural;
  }
  final em = s.em;
  // Where it starts to go out: the end of its life, or, if its own fade is
  // too quick to be seen, where that starts (unless it is in it already).
  var from = 1.0;
  final fade = _fadeFrom(em);
  if (vfxThrown.contains(fx.name)) {
    from = (lastOwn - s.born) / s.life;
  } else if ((1 - fade) * s.life * fx.fps < endingLinger &&
      s.born + fade * s.life > lastOwn) {
    from = fade;
  }
  if (age < from * s.life) return natural;
  final k = (age - from * s.life) * fx.fps / endingLinger;
  if (k >= 1) return null;
  final left = 1 - k;
  // (A shot that has got to its target stays there, a coin on the floor.)
  final at = fx.reachMetres != null
      ? math.min(age, s.life)
      : em.sprite == SpriteShape.coin
      ? from * s.life
      : age;
  if (_soft.contains(em.sprite)) {
    final last = em.sizeAt(from);
    final grows = last > 0 ? (last - em.sizeAt(from - 0.1)) / last * 10 : 0.0;
    final size = 1 + math.max(0.0, grows) * (age / s.life - from);
    return (life: from, at: at, size: size, alpha: left);
  }
  return (life: from, at: at, size: left, alpha: 1);
}

/// How far through its life a particle of [em] starts its last fade to
/// nothing (1: it has none).
double _fadeFrom(Emitter em) {
  final keys = em.colour;
  if (keys.length < 2 || (keys.last.value >> 24) & 0xFF != 0) return 1;
  for (final k in keys.reversed) {
    if ((k.value >> 24) & 0xFF != 0) return k.t;
  }
  return 1;
}

/// The sprites that thin out at the end; the others shrink.
const _soft = {
  SpriteShape.puff,
  SpriteShape.billow,
  SpriteShape.torus,
  SpriteShape.ring,
};

/// How many finer pixels a side each pixel of a [VfxEffect.smooth] effect
/// is averaged from.
const smoothSamples = 4;

const _bayer4 = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];

FxImage _render(
  VfxEffect fx,
  List<_Spawn> spawns,
  double t,
  int size,
  bool room,
) {
  if (fx.smooth) size *= smoothSamples;
  final ps = fx.pixelScale.clamp(1, 16);
  // The drawing's side, and the frame's: with the room round it.
  final own = (size / ps).ceil();
  final (left, top, across) = room ? fx.frameRoom.cells(own) : (0, 0, 0);
  final n = own + across;
  if (across > 0) size = n * ps;
  final pr = Float64List(n * n), pg = Float64List(n * n);
  final pb = Float64List(n * n), pa = Float64List(n * n);
  final ppm = own / fx.billboardMetres;
  final ox = fx.pivotX * own, oy = fx.pivotY * own;
  final additive = fx.blend == BlendMode.additive;
  // The outline: pixels a hard sprite covers already get none (one line
  // round a bunch of them, not one round each).
  final edge = additive ? 0.0 : fx.edge;
  final hard = edge > 0 ? Uint8List(n * n) : null;
  final cycles = fx.loop ? [0.0, -fx.duration, -2 * fx.duration] : [0.0];

  // Oldest first, so newer particles draw on top with alpha blending.
  final live =
      <(_Spawn, ({double life, double at, double size, double alpha}))>[];
  for (final c in cycles.reversed) {
    for (final s in spawns) {
      final shows = _shows(fx, s, t - (s.born + c));
      if (shows != null) live.add((s, shows));
    }
  }

  final ta = ((fx.tint >> 24) & 0xFF) / 255;
  // What of each pixel glows (as its colours: times its opacity).
  final lights = pictureLight(fx) == PictureLight.mixed
      ? {for (final e in fx.emitters) e: layerLight(fx, e)}
      : null;
  final pl = lights == null ? null : Float64List(n * n);

  for (final (s, shows) in live) {
    final em = s.em;
    final life = shows.life, age = shows.at;
    final glows = lights?[em]!.at(life) ?? 0;
    final c = em.colourAt(life);
    var alpha = ((c >> 24) & 0xFF) / 255 * ta * shows.alpha;
    if (em.twinkle > 0) {
      final w =
          0.5 +
          0.5 * math.cos(2 * math.pi * _hz(fx, em.twinkleHz) * age + s.phase);
      alpha *= 1 - em.twinkle * w;
    }
    if (alpha <= 0.004) continue;
    final cr = ((c >> 16) & 0xFF) / 255, cg = ((c >> 8) & 0xFF) / 255;
    final cb = (c & 0xFF) / 255;
    final (tintR, tintG, tintB) = tinted(em, c, fx.tint);
    final rad0 = em.sizeAt(life) * s.scale * shows.size * ppm;
    if (rad0 <= 0) continue;
    final shaded =
        em.sprite == SpriteShape.billow || em.sprite == SpriteShape.torus;
    final turn = s.lump > math.pi ? 1.0 : -1.0;

    // Trail copies first (oldest position), the particle itself last.
    for (var j = em.trail; j >= 0; j--) {
      final at = age - j * em.trailGap;
      if (at < 0) continue;
      final fade = em.trail == 0 ? 1.0 : 1 - j / (em.trail + 1);
      final (wx, wy, vx, vy) = _motion(fx, s, at, turn);
      final rad = rad0 * (0.55 + 0.45 * fade);
      final fa = alpha * fade;

      // Snap to the pixel grid: chunky, no sub-pixel shimmer.
      final px0 = (ox + wx * ppm).floorToDouble() + 0.5 + left;
      final py0 = (oy - wy * ppm).floorToDouble() + 0.5 + top;
      double ang;
      if (_aimed.contains(em.sprite)) {
        ang = math.atan2(-vy, vx);
      } else if (em.sprite == SpriteShape.letterZ) {
        ang = 0.25 * math.sin(at * 3 + s.phase);
      } else if (em.sprite == SpriteShape.eye) {
        ang = s.spin.abs() * at * math.pi / 180;
      } else if (em.sprite == SpriteShape.bolt) {
        ang = (-90 + (s.angle - 180) / 14) * math.pi / 180;
      } else {
        ang = (s.angle + s.spin * at) * math.pi / 180;
      }
      final ca = math.cos(ang), sa = math.sin(ang);
      var el = 1.0, eca = 1.0, esa = 0.0;
      if (em.stretch > 0) {
        el = 1 + em.stretch * math.sqrt(vx * vx + vy * vy);
        final va = math.atan2(-vy, vx);
        eca = math.cos(va);
        esa = math.sin(va);
      }
      final lobes = em.sprite == SpriteShape.billow
          ? _lobes(rad, ang, s.lump)
          : null;
      final facet = _facets.contains(em.sprite);
      final reach =
          (shaded ? rad * 1.25 : rad) *
              el *
              (em.sprite == SpriteShape.bolt
                  ? 2.3
                  : facet
                  ? 1.5
                  : 1) +
          2 * fx.line;
      // A tile effect also draws across the edges it wraps over.
      for (final (sx, sy)
          in fx.tileVolume
              ? _wraps
              : fx.tile
              ? _sideWraps
              : const [(0, 0)]) {
        final px = px0 + sx * n, py = py0 + sy * n;
        final x0 = math.max(0, (px - reach).floor()),
            x1 = math.min(n - 1, (px + reach).ceil());
        final y0 = math.max(0, (py - reach).floor()),
            y1 = math.min(n - 1, (py + reach).ceil());
        if (hard != null && _outlined.contains(em.sprite)) {
          bool on(int x, int y) {
            var dx = x + 0.5 - px, dy = y + 0.5 - py;
            if (el != 1) {
              final pu = (dx * eca + dy * esa) / el, pv = -dx * esa + dy * eca;
              dx = pu * eca - pv * esa;
              dy = pu * esa + pv * eca;
            }
            final u = dx * ca + dy * sa, v = -dx * sa + dy * ca;
            return (facet
                    ? _facet(em.sprite, dx, dy, u, v, rad, s.lump, ang).$1
                    : _coverage(em.sprite, u, v, rad, s.lump, fx.line)) >
                0.25;
          }

          final (er, eg, eb) = _edgeOf(tintR, tintG, tintB);
          for (var y = y0; y <= y1; y++) {
            for (var x = x0; x <= x1; x++) {
              final i = y * n + x;
              if (on(x, y)) {
                if (fa > 0.3) hard[i] = 1;
                continue;
              }
              if (hard[i] != 0 ||
                  !(on(x - 1, y) ||
                      on(x + 1, y) ||
                      on(x, y - 1) ||
                      on(x, y + 1))) {
                continue;
              }
              final a = fa * edge;
              pr[i] = er * a + pr[i] * (1 - a);
              pg[i] = eg * a + pg[i] * (1 - a);
              pb[i] = eb * a + pb[i] * (1 - a);
              pa[i] = a + pa[i] * (1 - a);
              pl?[i] = glows * a + pl[i] * (1 - a);
            }
          }
        }
        for (var y = y0; y <= y1; y++) {
          for (var x = x0; x <= x1; x++) {
            var dx = x + 0.5 - px, dy = y + 0.5 - py;
            if (el != 1) {
              final pu = (dx * eca + dy * esa) / el, pv = -dx * esa + dy * eca;
              dx = pu * eca - pv * esa;
              dy = pu * esa + pv * eca;
            }
            double cov, lit = 1;
            if (facet) {
              final u = dx * ca + dy * sa, v = -dx * sa + dy * ca;
              (cov, lit) = _facet(em.sprite, dx, dy, u, v, rad, s.lump, ang);
            } else if (lobes != null) {
              (cov, lit) = _billow(lobes, dx, dy, rad);
            } else if (em.sprite == SpriteShape.torus) {
              (cov, lit) = _torus(dx, dy, rad, s.lump + ang);
            } else {
              // Local axes: u along the sprite's angle, v across it.
              final u = dx * ca + dy * sa, v = -dx * sa + dy * ca;
              cov = _coverage(em.sprite, u, v, rad, s.lump, fx.line);
            }
            if (cov <= 0) continue;
            var r = tintR, g = tintG, b = tintB;
            if (facet) {
              // Core/lit parts go whiter; shaded facets darker.
              // (Drawn sprites: 0 black, 1 their colour, 2 white.)
              final drawn = _drawn.contains(em.sprite);
              final wht = drawn
                  ? (lit - 1).clamp(0.0, 1.0)
                  : _glow.contains(em.sprite)
                  ? lit * lit * 0.8
                  : ((lit - 0.85) / 0.15).clamp(0.0, 1.0) * 0.5;
              final sh = drawn
                  ? lit.clamp(0.0, 1.0)
                  : _glow.contains(em.sprite)
                  ? 1.0
                  : 0.5 + 0.5 * lit;
              r = (r + (1 - r) * wht) * sh;
              g = (g + (1 - g) * wht) * sh;
              b = (b + (1 - b) * wht) * sh;
            } else if (shaded) {
              // Lit tops keep a whiter core; shadows go cool grey.
              var wht = ((lit - 0.78) / 0.22).clamp(0.0, 1.0) * 0.6;
              if (em.homeTint != null) wht = 0;
              r = (r + (cr - r) * wht) * (0.44 + 0.56 * lit);
              g = (g + (cg - g) * wht) * (0.47 + 0.53 * lit);
              b = (b + (cb - b) * wht) * (0.56 + 0.44 * lit);
            }
            final a = fa * cov;
            final i = y * n + x;
            if (additive) {
              pr[i] += r * a;
              pg[i] += g * a;
              pb[i] += b * a;
            } else {
              pr[i] = r * a + pr[i] * (1 - a);
              pg[i] = g * a + pg[i] * (1 - a);
              pb[i] = b * a + pb[i] * (1 - a);
              pa[i] = a + pa[i] * (1 - a);
              pl?[i] = glows * a + pl[i] * (1 - a);
            }
          }
        }
      }
    }
  }

  // (The line round it all is dark: it neither glows nor needs light.)
  final inside = pl == null ? null : Float64List.fromList(pa);
  if (edge > 0) _outline(pr, pg, pb, pa, n, edge, wrap: fx.tile);

  if (fx.smooth) return _averaged(pr, pg, pb, pa, n, additive);

  // Resolve to straight alpha, 15-bit colour (5 bits per channel, like the
  // PS1), then scale up with hard pixels.
  final img = FxImage(size, size);
  final glow = pl == null ? null : img.glow = Uint8List(size * size);
  for (var y = 0; y < size; y++) {
    for (var x = 0; x < size; x++) {
      final i = (y ~/ ps) * n + (x ~/ ps);
      var r = pr[i], g = pg[i], b = pb[i], a = pa[i];
      if (additive) {
        a = math.min(1.0, math.max(r, math.max(g, b)));
        r = math.min(r, 1.0);
        g = math.min(g, 1.0);
        b = math.min(b, 1.0);
      }
      if (fx.dither) {
        final th = (_bayer4[((y ~/ ps) & 3) * 4 + ((x ~/ ps) & 3)] + 0.5) / 16;
        final levels = fx.ditherLevels;
        final q = (a * levels).floor() + ((a * levels) % 1 > th ? 1 : 0);
        final na = q / levels;
        if (a > 0) {
          final s = na / a;
          r *= s;
          g *= s;
          b *= s;
        }
        a = na;
      }
      if (a < 1 / 255) continue;
      final o = (y * size + x) * 4;
      img.rgba[o] = _q5(r / a);
      img.rgba[o + 1] = _q5(g / a);
      img.rgba[o + 2] = _q5(b / a);
      img.rgba[o + 3] = (a * 255).round().clamp(0, 255);
      if (glow != null && inside![i] > 0) {
        glow[y * size + x] = (pl![i] / inside[i] * 255).round().clamp(0, 255);
      }
    }
  }
  return img;
}

/// The finer picture ([n] pixels square, premultiplied) of a
/// [VfxEffect.smooth] effect as its frame: [smoothSamples] squared pixels
/// averaged into each, in full colour.
FxImage _averaged(
  Float64List pr,
  Float64List pg,
  Float64List pb,
  Float64List pa,
  int n,
  bool additive,
) {
  const k = smoothSamples;
  final size = n ~/ k;
  final img = FxImage(size, size);
  int byte(double v) => (v.clamp(0.0, 1.0) * 255).round();
  for (var y = 0; y < size; y++) {
    for (var x = 0; x < size; x++) {
      var r = 0.0, g = 0.0, b = 0.0, a = 0.0;
      for (var j = 0; j < k; j++) {
        for (var i = 0; i < k; i++) {
          final s = (y * k + j) * n + x * k + i;
          // (Added light past full is full, before it is averaged.)
          final sr = math.min(pr[s], 1.0), sg = math.min(pg[s], 1.0);
          final sb = math.min(pb[s], 1.0);
          r += sr;
          g += sg;
          b += sb;
          a += additive ? math.max(sr, math.max(sg, sb)) : pa[s];
        }
      }
      if (a < k * k / 255) continue;
      final o = (y * size + x) * 4;
      img.rgba[o] = byte(r / a);
      img.rgba[o + 1] = byte(g / a);
      img.rgba[o + 2] = byte(b / a);
      img.rgba[o + 3] = byte(a / (k * k));
    }
  }
  return img;
}

/// The hard sprites [VfxEffect.edge] draws a line round, each group of
/// them; soft ones (clouds, puffs, fading streaks) only get the line round
/// the whole shape.
const _outlined = {
  SpriteShape.dot,
  SpriteShape.star,
  SpriteShape.flame,
  SpriteShape.shard,
  SpriteShape.bolt,
  SpriteShape.rock,
  SpriteShape.moth,
  SpriteShape.eye,
  SpriteShape.keyhole,
};

/// The outline's colour round a part coloured (r, g, b).
(double, double, double) _edgeOf(double r, double g, double b) =>
    (r * 0.3, g * 0.28, b * 0.36);

/// Lays a dark line under the edge of everything drawn: a pixel shows as
/// much of it as its fullest neighbour is fuller than itself, so it fades
/// with the shape and never darkens the inside.
void _outline(
  Float64List pr,
  Float64List pg,
  Float64List pb,
  Float64List pa,
  int n,
  double edge, {
  required bool wrap,
}) {
  final r0 = Float64List.fromList(pr), g0 = Float64List.fromList(pg);
  final b0 = Float64List.fromList(pb), a0 = Float64List.fromList(pa);
  for (var y = 0; y < n; y++) {
    for (var x = 0; x < n; x++) {
      final i = y * n + x;
      var best = -1, most = a0[i];
      for (final (dx, dy) in const [(-1, 0), (1, 0), (0, -1), (0, 1)]) {
        var xx = x + dx, yy = y + dy;
        if (wrap) {
          xx %= n;
          yy %= n;
        }
        if (xx < 0 || yy < 0 || xx >= n || yy >= n) continue;
        final k = yy * n + xx;
        if (a0[k] > most) {
          most = a0[k];
          best = k;
        }
      }
      if (best < 0) continue;
      final a = (most - a0[i]) * edge, room = 1 - a0[i];
      if (a <= 0 || room <= 0) continue;
      final (er, eg, eb) = _edgeOf(
        r0[best] / most,
        g0[best] / most,
        b0[best] / most,
      );
      final add = math.min(a, room);
      pr[i] = r0[i] + er * add;
      pg[i] = g0[i] + eg * add;
      pb[i] = b0[i] + eb * add;
      pa[i] = a0[i] + add;
    }
  }
}

int _q5(double c) {
  final v = (c.clamp(0.0, 1.0) * 31).round();
  return (v << 3) | (v >> 2);
}

/// How much of a pixel at local offset (u, v) a sprite of radius [r]
/// covers, 0..1. Units are low-res pixels.
/// [line]: [VfxEffect.line].
double _coverage(
  SpriteShape s,
  double u,
  double v,
  double r,
  double lump, [
  double line = 1,
]) {
  final d = math.sqrt(u * u + v * v);
  switch (s) {
    case SpriteShape.dot:
      return d <= math.max(r, 0.5) ? 1 : 0;
    case SpriteShape.star:
      if (d <= math.max(0.6, r * 0.15)) return 1;
      final au = u.abs(), av = v.abs();
      if (line > 1) {
        // (Room for more than one pixel: each arm runs out to a point.)
        double arm(double along, double across) =>
            across < math.max(0.6, line * (1 - along / (r + 0.5)))
            ? 1 - along / (r + 0.5)
            : 0;
        return math.max(0, math.max(arm(au, av), arm(av, au)));
      }
      final arm1 = av < 0.6 ? 1 - au / (r + 0.5) : 0.0;
      final arm2 = au < 0.6 ? 1 - av / (r + 0.5) : 0.0;
      return math.max(0, math.max(arm1, arm2));
    case SpriteShape.streak:
      if (line > 1) {
        // (Room for more than one pixel: a round head, the tail running
        // out to a point.)
        final head = 0.6 * line;
        if (u < -r || u > head) return 0;
        final wide = u >= 0
            ? math.sqrt(head * head - u * u)
            : head * (1 + u / (r + 0.5));
        if (v.abs() > math.max(0.6, wide)) return 0;
      } else if (v.abs() > 0.6 || u > 0.6 || u < -r) {
        return 0;
      }
      return u >= 0 ? 1 : 1 - (-u) / (r + 0.5);
    case SpriteShape.puff:
      final edge = r * (1 + 0.18 * math.sin(3 * math.atan2(v, u) + lump));
      if (d >= edge) return 0;
      final q = d / edge;
      return 1 - q * q;
    case SpriteShape.ring:
      final th = math.max(0.8, r * 0.22);
      return (d <= r && d >= r - th) ? 1 : 0;
    case SpriteShape.billow:
    case SpriteShape.torus:
    case SpriteShape.flame:
    case SpriteShape.shard:
    case SpriteShape.bolt:
    case SpriteShape.rock:
    case SpriteShape.feather:
    case SpriteShape.arrow:
    case SpriteShape.coin:
    case SpriteShape.hex:
    case SpriteShape.crest:
    case SpriteShape.letterZ:
    case SpriteShape.drop:
    case SpriteShape.zap:
    case SpriteShape.moth:
    case SpriteShape.eye:
    case SpriteShape.keyhole:
    case SpriteShape.crack:
      final th = math.max(1.0, 0.3 * r);
      if (u.abs() > r || v.abs() > r + th * 0.5) return 0;
      final bar = (v + r).abs() <= th * 0.5 || (v - r).abs() <= th * 0.5;
      final diag = (u + v).abs() <= th * 0.9;
      return bar || diag ? 1 : 0;
    case SpriteShape.bigArrow:
      return 0; // drawn by _billow / _torus / _facet
  }
}

/// The frame and its eight neighbours, in frames.
const _wraps = [
  (-1, -1),
  (0, -1),
  (1, -1),
  (-1, 0),
  (0, 0),
  (1, 0),
  (-1, 1),
  (0, 1),
  (1, 1),
];

/// The frame and its neighbours either side.
const _sideWraps = [(-1, 0), (0, 0), (1, 0)];

const _aimed = {
  SpriteShape.streak,
  SpriteShape.flame,
  SpriteShape.shard,
  SpriteShape.arrow,
  SpriteShape.bigArrow,
  SpriteShape.crest,
  SpriteShape.zap,
  SpriteShape.drop,
  SpriteShape.crack,
};

/// The sprites drawn in their own darks and lights: their light runs 0
/// (black) .. 1 (the particle's colour) .. 2 (white).
const _drawn = {
  SpriteShape.moth,
  SpriteShape.eye,
  SpriteShape.keyhole,
  SpriteShape.crack,
};
const _glow = {
  SpriteShape.flame,
  SpriteShape.bolt,
  SpriteShape.crest,
  SpriteShape.zap,
};
const _facets = {
  SpriteShape.flame,
  SpriteShape.shard,
  SpriteShape.bolt,
  SpriteShape.rock,
  SpriteShape.feather,
  SpriteShape.arrow,
  SpriteShape.coin,
  SpriteShape.hex,
  SpriteShape.crest,
  SpriteShape.bigArrow,
  SpriteShape.zap,
  SpriteShape.drop,
  SpriteShape.moth,
  SpriteShape.eye,
  SpriteShape.keyhole,
  SpriteShape.crack,
};

/// Coverage and lighting (0 dark .. 1 lit) of the shaped sprites. (dx, dy)
/// are screen offsets; (u, v) are along/across the sprite's own axis.
(double, double) _facet(
  SpriteShape s,
  double dx,
  double dy,
  double u,
  double v,
  double r,
  double lump,
  double ang,
) {
  switch (s) {
    case SpriteShape.flame:
      // Tip at +1.3r, round base at -0.6r, a little wobble.
      final t = (u + 0.6 * r) / (1.9 * r);
      if (t <= 0 || t >= 1) return (0, 0);
      final w = 1.25 * r * math.pow(t, 0.45) * math.pow(1 - t, 0.9);
      final vv = v - 0.14 * r * t * math.sin(t * 5 + lump);
      if (vv.abs() >= math.max(w, 0.0)) return (0, 0);
      return (1, (1 - vv.abs() / w).clamp(0.0, 1.0) * (1 - 0.35 * t));
    case SpriteShape.shard:
      // Kite: tip +r, widest at -0.1r, flat base at -0.55r.
      if (u > r || u < -0.55 * r) return (0, 0);
      final w = u >= -0.1 * r
          ? 0.34 * r * (r - u) / (1.1 * r)
          : 0.34 * r * (u + 0.55 * r) / (0.45 * r) + 0.0;
      if (v.abs() >= math.max(w, 0.4)) return (0, 0);
      final ridge = v.abs() < 0.7;
      return (1, ridge ? 1.0 : (v > 0 ? 0.45 : 0.78));
    case SpriteShape.bolt:
      // u runs 0 (tip at the origin) .. 2r; zigzag across, thinning down.
      final len = 2 * r;
      if (u < 0 || u > len) return (0, 0);
      final k = u / len;
      double off(double x) {
        final seg = x * 6;
        final i = seg.floor();
        final f = seg - i;
        double h(int n) => (_hash(lump * 7.1 + n * 12.9) - 0.5) * 0.9 * r;
        return (h(i) * (1 - f) + h(i + 1) * f) *
            math.min(1.0, 1.2 * (1 - k) + 0.2);
      }
      final d = (v - off(k)).abs();
      final w = math.max(0.75, 0.16 * r * (1 - 0.6 * k));
      if (d < w) return (1, d < w * 0.5 ? 1.0 : 0.6);
      // One short fork.
      final fk = 0.45;
      if (k > fk && k < fk + 0.22) {
        final fv = v - off(fk) - (k - fk) * 3.2 * r * (lump > math.pi ? 1 : -1);
        if (fv.abs() < w * 0.7) return (1, 0.5);
      }
      return (0, 0);
    case SpriteShape.rock:
      final a = math.atan2(v, u);
      final edge =
          r *
          (0.78 +
              0.22 * (1 - (math.sin(2.5 * a + lump)).abs()) +
              0.08 * math.sin(5 * a + lump * 2));
      final d = math.sqrt(u * u + v * v);
      if (d >= edge) return (0, 0);
      // Fixed light from the upper left, two facets.
      final l = (-dx * 0.45 - dy * 0.75) / r;
      final facet = (math.sin(a * 2 + lump * 3) > 0.2 ? 0.12 : 0.0);
      return (1, (0.6 + 0.4 * l + facet).clamp(0.15, 1.0));
    case SpriteShape.feather:
      if (u.abs() > r) return (0, 0);
      final spine = 0.14 * r * (u / r) * (u / r);
      final dv = v - spine;
      if (dv.abs() < 0.55) return (1, 1.0);
      if (u < -0.75 * r) return (0, 0);
      final k = u / r;
      final w =
          0.34 * r * math.sqrt(math.max(0, 1 - k * k)) * (k < 0 ? 1 : 0.9);
      if (dv.abs() >= w) return (0, 0);
      return (1, 0.68 + 0.14 * (((u * 0.7 + dv.abs()).floor()) % 2));
    case SpriteShape.arrow:
      final a = r - u; // distance behind the tip
      if (a < 0 || a > 2 * r) return (0, 0);
      final th = math.max(1.2, 0.3 * r);
      final av = v.abs();
      final head = a <= 1.2 * r && av <= a * 0.95 && av >= a * 0.95 - th;
      final shaft = av < th * 0.5 && a > 0.4 * r && a < 1.7 * r;
      return head || shaft ? (1, 1 - 0.4 * a / (2 * r)) : (0, 0);
    case SpriteShape.coin:
      final sq = math.max(0.16, math.cos(ang).abs());
      final x = dx / r, y = dy / (r * sq);
      final d = math.sqrt(x * x + y * y);
      if (d >= 1) return (0, 0);
      if (d > 0.78) return (1, 1.0 - 0.3 * (dy > 0 ? 1 : 0));
      if (d > 0.6 && d < 0.7 && sq > 0.4) return (1, 0.42);
      return (1, 0.7 - 0.25 * (dy / r));
    case SpriteShape.crest:
      // Hook: spiral arc, 1.5 turns of pi, thick at the root, claw at the tip.
      final d = math.sqrt(u * u + v * v);
      var t = math.atan2(v, u) + 0.6 * math.pi;
      if (t < 0) t += 2 * math.pi;
      const span = 1.5 * math.pi;
      if (t > span) return (0, 0);
      final k = t / span;
      final rc = r * (0.62 - 0.3 * k);
      final h = math.max(0.5, r * 0.3 * math.pow(1 - k, 0.75));
      final off = d - rc;
      if (off.abs() > h) return (0, 0);
      return (1, off > h * 0.35 ? 1.0 : (off > 0 ? 0.55 : 0.1));
    case SpriteShape.bigArrow:
      // Solid: head 0..1.1r behind the tip, shaft to 2.1r.
      bool inside(double a, double av) =>
          a >= 0 &&
          ((a <= 1.1 * r && av <= 0.8 * a) ||
              (a > 1.1 * r && a <= 2.1 * r && av <= 0.3 * r));
      final a = r - u, av = v.abs();
      if (!inside(a, av)) return (0, 0);
      final rim =
          !inside(a, av + 1.2) || !inside(a - 1.2, av) || !inside(a + 1.2, av);
      return (1, rim ? 0.45 : 0.95);
    case SpriteShape.drop:
      // Round front at +0.8r, its tail to a point at -1.9r.
      double wide(double u) => u >= 0
          ? 0.8 * r * math.sqrt(math.max(0, 1 - u * u / (0.64 * r * r)))
          : 0.8 * r * math.pow(math.max(0, 1 + u / (1.9 * r)), 0.9).toDouble();
      final w = wide(u);
      if (u > 0.8 * r || u < -1.9 * r || v.abs() >= math.max(w, 0.4)) {
        return (0, 0);
      }
      final glint = v > 0.05 * r && v < 0.45 * r && u.abs() < 0.3 * r;
      return (1, glint ? 1.0 : (w - v.abs() < 0.9 ? 0.85 : 0.5));
    case SpriteShape.zap:
      // u runs -r..r; a jagged line across it, pinned at both ends.
      if (u.abs() > r) return (0, 0);
      final k = (u + r) / (2 * r);
      final seg = k * 5;
      final i = seg.floor();
      final f = seg - i;
      double h(int n) =>
          n <= 0 || n >= 5 ? 0 : (_hash(lump * 5.3 + n * 17.7) - 0.5) * 0.8 * r;
      final d = (v - (h(i) * (1 - f) + h(i + 1) * f)).abs();
      return d < 0.7 ? (1, d < 0.35 ? 1.0 : 0.55) : (0, 0);
    case SpriteShape.moth:
      // Askew by its own amount; the wings close and open as it turns.
      final tilt = (lump - math.pi) * 0.3;
      final ct = math.cos(tilt), st = math.sin(tilt);
      final x = (dx * ct + dy * st).abs(), y = -dx * st + dy * ct;
      if (x < math.max(0.6, 0.09 * r) && y.abs() < 0.62 * r) return (1, 0.12);
      final xf = x / (0.28 + 0.72 * math.cos(ang).abs());
      // Fore wing, then hind wing: (how far out of its ellipse, 0..1).
      double wing(double cx, double cy, double rx, double ry) {
        final a = (xf - cx * r) / (rx * r), b = (y - cy * r) / (ry * r);
        return math.sqrt(a * a + b * b);
      }
      final fore = wing(0.5, -0.3, 0.52, 0.46);
      if (fore < 1) {
        final spot = wing(0.58, -0.32, 0.15, 0.15);
        if (spot < 1) return (1, spot < 0.45 ? 1.9 : 0.1);
        return (1, fore > 0.78 ? 0.5 : 1.15);
      }
      final hind = wing(0.36, 0.32, 0.36, 0.34);
      if (hind < 1) return (1, hind > 0.72 ? 0.45 : 0.85);
      return (0, 0);
    case SpriteShape.eye:
      // Lids meet at the corners (+-r); open is how far apart they are.
      if (dx.abs() >= r) return (0, 0);
      final open = (1.7 * math.sin(ang)).clamp(0.0, 1.0);
      final k = dx / r;
      final lid = open * 0.6 * r * (1 - k * k);
      final rim = math.max(1.0, 0.09 * r);
      final ay = dy.abs();
      if (ay > lid + rim) return (0, 0);
      if (ay > lid) return (1, 0.0);
      final d = math.sqrt(dx * dx + dy * dy), iris = 0.46 * r;
      if (d > iris) return (1, dy < -lid + 1.5 * rim ? 1.35 : 1.8);
      final slit = 0.13 * r * (1 - (dy / iris) * (dy / iris));
      if (dx.abs() < math.max(0.5, slit)) return (1, 0.0);
      if (d > iris - math.max(1.0, 0.07 * r)) return (1, 0.4);
      final gx = dx + 0.22 * r, gy = dy + 0.18 * r;
      if (gx * gx + gy * gy < 0.012 * r * r) return (1, 2.0);
      return (1, 1.0 + 0.25 * (1 - d / iris));
    case SpriteShape.keyhole:
      // Round top (middle 0.38r up, 0.46r round), foot flaring to +r.
      final hy = dy + 0.38 * r;
      final top = math.sqrt(dx * dx + hy * hy) - 0.46 * r;
      final wide = 0.2 * r + 0.32 * r * ((dy + 0.1 * r) / (1.1 * r));
      final foot = dy > -0.1 * r && dy < r
          ? math.max(dx.abs() - wide, dy - r)
          : 1e9;
      final out = math.min(top, foot);
      if (out >= 0) return (0, 0);
      return (1, out > -math.max(1.0, 0.1 * r) ? 1.0 : 2.0);
    case SpriteShape.crack:
      // u runs 0 (at the particle) .. 2r; jags across, thinning out.
      final len = 2 * r;
      if (u < 0 || u > len) return (0, 0);
      final k = u / len;
      double off(double x) {
        final seg = x * 7;
        final i = seg.floor();
        final f = seg - i;
        double h(int n) =>
            n <= 0 ? 0 : (_hash(lump * 9.7 + n * 31.3) - 0.5) * 0.5 * r;
        return h(i) * (1 - f) + h(i + 1) * f;
      }
      final w = k < 0.75 ? 0.75 : 0.5;
      var d = v - off(k);
      if (d.abs() < w) return (1, 2.0);
      if (d > 0 && d < w + 1.0) return (1, 0.0);
      // One fork, from part of the way along.
      final fk = 0.3 + 0.3 * _hash(lump * 3.1);
      if (k > fk && k < fk + 0.3) {
        d = v - off(fk) - (k - fk) * 1.4 * r * (lump > math.pi ? 1 : -1);
        if (d.abs() < 0.5) return (1, 2.0);
        if (d > 0 && d < 1.4) return (1, 0.0);
      }
      return (0, 0);
    case SpriteShape.hex:
      final q = math.max(u.abs() * 0.866 + v.abs() * 0.5, v.abs());
      if (q > r) return (0, 0);
      return q > r - math.max(1.0, r * 0.14) ? (1, 1.0) : (0.2, 0.7);
    default:
      return (0, 0);
  }
}

double _hash(double x) {
  final h = math.sin(x) * 43758.5453;
  return h - h.floorToDouble();
}

// Light from up-left, towards the viewer (screen y points down).
const _lx = -0.38, _ly = -0.74, _lz = 0.56;

/// A billow's lobes as [x, y, radius, depth] in low-res pixels around its
/// centre (screen axes, y down): a big middle lobe and six round ones on
/// its rim, the upper ones larger (smoke billows upward).
List<double> _lobes(double r, double ang, double lump) {
  final out = <double>[0, 0.08 * r, 0.62 * r, 0.25 * r];
  for (var i = 0; i < 6; i++) {
    final h = _hash(lump * 12.9898 + i * 78.233);
    final a = ang + i * math.pi / 3 + (h - 0.5) * 0.7;
    final dist = (0.4 + 0.14 * h) * r;
    final ly = math.sin(a) * dist;
    final lr =
        (0.36 + 0.2 * _hash(lump * 3.17 + i * 9.1)) *
        r *
        (ly < 0 ? 1.15 : 0.95);
    out.addAll([math.cos(a) * dist, ly, lr, h * 0.3 * r]);
  }
  return out;
}

/// Coverage and lighting (0 dark .. 1 lit) of a billow at (dx, dy).
(double, double) _billow(List<double> lobes, double dx, double dy, double r) {
  var best = -1e9, nx = 0.0, ny = 0.0, nz = 1.0, edge = 0.0;
  for (var i = 0; i < lobes.length; i += 4) {
    final lr = lobes[i + 2];
    final ex = dx - lobes[i], ey = dy - lobes[i + 1];
    final d2 = ex * ex + ey * ey;
    if (d2 >= lr * lr) continue;
    final h = math.sqrt(lr * lr - d2);
    final z = lobes[i + 3] + h;
    if (z > best) {
      best = z;
      nx = ex / lr;
      ny = ey / lr;
      nz = h / lr;
    }
    final e = lr - math.sqrt(d2);
    if (e > edge) edge = e;
  }
  if (best == -1e9) return (0, 0);
  final lam = math.max(0.0, nx * _lx + ny * _ly + nz * _lz);
  // The whole cloud darkens towards its underside.
  final under = (dy / (r * 1.1)).clamp(0.0, 1.0);
  final lit = ((0.22 + 0.85 * lam) * (1 - 0.35 * under)).clamp(0.0, 1.0);
  return ((edge / 1.6).clamp(0.0, 1.0), lit);
}

/// Coverage and lighting of a smoke ring: a doughnut facing the camera,
/// its tube a little lumpy.
(double, double) _torus(double dx, double dy, double r, double lump) {
  final d = math.sqrt(dx * dx + dy * dy);
  final th = math.atan2(dy, dx);
  final tube = math.max(1.0, r * 0.3 * (1 + 0.18 * math.sin(3 * th + lump)));
  final t = (d - r * 0.68) / tube;
  if (t.abs() >= 1) return (0, 0);
  final nz = math.sqrt(1 - t * t);
  final ux = d > 0 ? dx / d : 0.0, uy = d > 0 ? dy / d : 0.0;
  final lam = math.max(0.0, ux * t * _lx + uy * t * _ly + nz * _lz);
  return (
    ((1 - t.abs()) * tube / 1.2).clamp(0.0, 1.0),
    (0.2 + 0.85 * lam).clamp(0.0, 1.0),
  );
}

/// One particle (or one of its trail copies) as it is at a moment, in the
/// effect's metres (+y up, origin at the pivot): what the 2D rasteriser
/// draws, for other ways of drawing the same effect (voxels).
class FxParticle {
  FxParticle({
    required this.emitter,
    required this.index,
    required this.x,
    required this.y,
    required this.spawnX,
    required this.spawnY,
    required this.vx,
    required this.vy,
    required this.radius,
    required this.r,
    required this.g,
    required this.b,
    required this.alpha,
    required this.angle,
    required this.lump,
    this.life = 0,
  });

  /// How far through its life it is, 0..1.
  final double life;

  /// Its emitter (by position in [VfxEffect.emitters]) and its own number.
  final int emitter, index;

  /// Where it is now, where it was born (spawn point, offsets and moving
  /// source included), and its velocity.
  final double x, y, spawnX, spawnY, vx, vy;

  /// Sprite radius in metres (for a streak: its length).
  final double radius;

  /// Colour 0..1 with the tint, and opacity (fades and twinkle included).
  final double r, g, b, alpha;

  /// The sprite's turn in radians (screen axes, as the rasteriser uses it)
  /// and its per-particle shape seed.
  final double angle, lump;
}

/// Every particle alive at [t] seconds, oldest first, with trail copies
/// (the same simulation [renderFrame] draws).
List<FxParticle> particlesAt(VfxEffect fx, double t) {
  final spawns = _spawns(fx);
  final order = {for (final (i, s) in spawns.indexed) s: i};
  final cycles = fx.loop ? [0.0, -fx.duration, -2 * fx.duration] : [0.0];
  final ta = ((fx.tint >> 24) & 0xFF) / 255;
  final out = <FxParticle>[];
  for (final c in cycles.reversed) {
    for (final s in spawns) {
      final shows = _shows(fx, s, t - (s.born + c));
      if (shows == null) continue;
      final em = s.em;
      final life = shows.life, age = shows.at;
      final col = em.colourAt(life);
      final (tintR, tintG, tintB) = tinted(em, col, fx.tint);
      var alpha = ((col >> 24) & 0xFF) / 255 * ta * shows.alpha;
      if (em.twinkle > 0) {
        final w =
            0.5 +
            0.5 * math.cos(2 * math.pi * _hz(fx, em.twinkleHz) * age + s.phase);
        alpha *= 1 - em.twinkle * w;
      }
      if (alpha <= 0.004) continue;
      final rad0 = em.sizeAt(life) * s.scale * shows.size;
      if (rad0 <= 0) continue;
      final turn = s.lump > math.pi ? 1.0 : -1.0;
      for (var j = em.trail; j >= 0; j--) {
        final at = age - j * em.trailGap;
        if (at < 0) continue;
        final fade = em.trail == 0 ? 1.0 : 1 - j / (em.trail + 1);
        final (wx, wy, vx, vy) = _motion(fx, s, at, turn);
        double ang;
        if (_aimed.contains(em.sprite)) {
          ang = math.atan2(-vy, vx);
        } else if (em.sprite == SpriteShape.letterZ) {
          ang = 0.25 * math.sin(at * 3 + s.phase);
        } else if (em.sprite == SpriteShape.eye) {
          ang = s.spin.abs() * at * math.pi / 180;
        } else if (em.sprite == SpriteShape.bolt) {
          ang = (-90 + (s.angle - 180) / 14) * math.pi / 180;
        } else {
          ang = (s.angle + s.spin * at) * math.pi / 180;
        }
        out.add(
          FxParticle(
            emitter: s.ei,
            index: order[s]!,
            x: wx,
            y: wy,
            spawnX: s.x,
            spawnY: s.y,
            vx: vx,
            vy: vy,
            radius: rad0 * (0.55 + 0.45 * fade),
            r: tintR,
            g: tintG,
            b: tintB,
            alpha: alpha * fade,
            angle: ang,
            lump: s.lump,
            life: life,
          ),
        );
      }
    }
  }
  return out;
}
