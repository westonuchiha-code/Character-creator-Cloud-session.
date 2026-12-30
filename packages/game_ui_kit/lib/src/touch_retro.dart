// The touch controls (touch_controls.dart) of the Retro Pixel style:
// pixel art for a 240-line screen in every theme, a see-through face in
// the dials' own bezel.
import 'dart:math' as math;

import 'piece.dart';
import 'racing_draw.dart';
import 'racing_hud.dart';
import 'theme.dart';
import 'touch_controls.dart';
import 'vg.dart';

/// [points] of a phone in dots of the 240-line screen (even, so a middle
/// falls between two dots).
int retroTouchSize(int points) =>
    (points * 240 / touchScreenHigh / 2).round() * 2;

const _clear = 0xA0;

Px _plate(HudLook l, int w, int h, String kind, String state) {
  final p = Px(w, h);
  final lit = state == 'pressed' || state == 'held';
  final off = state == 'empty';
  final r = h / 2, rim = h <= 30 ? 2.0 : 3.0;
  final glow = kind == 'touch_boost' ? l.cool : l.pop;
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      // From the line between the two round ends.
      final dx = x + 0.5 - (x + 0.5).clamp(r, w - r), dy = y + 0.5 - r;
      final d = r - math.sqrt(dx * dx + dy * dy);
      if (d < 0) continue;
      final up = lit ? 1 : -1;
      final n = math.max(dx.abs(), dy.abs()) < 0.01
          ? 0.0
          : up * (dx + dy) / (math.sqrt(dx * dx + dy * dy) * 1.4142);
      int c;
      if (d < 1 || (d >= rim + 1 && d < rim + 2)) {
        c = l.ink;
      } else if (d < rim + 1) {
        final ramp = state == 'ready'
            ? l.cool
            : state == 'hover'
            ? l.pop
            : (off ? l.t.grey : l.rim);
        c = n > 0.55
            ? ramp[3]
            : n > 0.05
            ? ramp[2]
            : n > -0.5
            ? ramp[1]
            : ramp[0];
      } else {
        final v = (y - rim - 2) / (h - 2 * rim - 4);
        final face = lit ? [glow[2], glow[2], glow[1]] : l.face;
        c = v < 0.34 ? face[0] : (v < 0.67 ? face[1] : face[2]);
        c =
            (c & 0xFFFFFF) |
            ((kind.endsWith('_knob') ? 0xFF : (lit ? 0xD8 : _clear)) << 24);
      }
      p.set(x, y, c);
    }
  }
  return p;
}

/// Picture [icon] [s] dots across, one colour, no soft edges.
Px _icon(String icon, int s) {
  // (Too fine to come out of the lines at this size.)
  if (icon == 'change_car') {
    final p = Px(17, 17);
    p.stamp(
      const [
        '..........#......',
        '..........##.....',
        '...##########....',
        '..........##.....',
        '..........#......',
        '.................',
        '.....#####.......',
        '....#..#..#......',
        '..############...',
        '.##############..',
        '.##.########.##..',
        '...##......##....',
        '.....#...........',
        '....##...........',
        '...##########....',
        '....##...........',
        '.....#...........',
      ],
      const {'#': 0xFFFFFFFF},
      0,
      0,
    );
    return p;
  }
  final g = Vg(s + 4, s + 4);
  touchIcon(
    g,
    icon,
    g.w / 2,
    g.h / 2,
    s.toDouble(),
    solid(0xFFFFFFFF),
    ease: s < 20 ? 0 : 0.3,
  );
  final o = Px(g.w, g.h);
  for (var i = 0; i < o.px.length; i++) {
    if (g.d[i * 4 + 3] >= 0.5) o.px[i] = 0xFFFFFFFF;
  }
  return o;
}

Px _art(HudLook l, TouchSpec spec, String state) {
  final w = retroTouchSize(spec.w), h = retroTouchSize(spec.h);
  final p = _plate(l, w, h, spec.kind, state);
  final lit = state == 'pressed' || state == 'held';
  void put(String icon, int s, double cx, double cy, bool on) {
    final fill = on
        ? const [0xFFFFFFFF, 0xFFFFFFFF, 0xFFFFFFFF]
        : state == 'empty'
        ? [l.t.grey[3], l.t.grey[2], l.t.grey[2]]
        : state == 'ready'
        ? [l.cool[3], l.cool[2], l.cool[2]]
        : [l.rim[3], l.rim[3], l.rim[2]];
    final o = banded(_icon(icon, s), fill)..outline(l.ink, round: false);
    p.paste(o, (cx - o.w / 2).round(), (cy - o.h / 2).round() + (on ? 1 : 0));
  }

  final cx = w / 2, cy = h / 2;
  if (spec.kind == 'touch_steer') {
    for (final (side, x) in [('left', h * 0.46), ('right', w - h * 0.46)]) {
      final on = state == side;
      if (on) {
        // That half lit, the seam in a chequer of dots.
        final hot = _plate(l, w, h, spec.kind, 'held');
        for (var y = 0; y < h; y++) {
          for (var i = 0; i < w ~/ 2; i++) {
            final near = w ~/ 2 - 1 - i;
            if (near < 4 && (near + y) % (5 - near) != 0) continue;
            final at = side == 'left' ? i : w - 1 - i;
            p.set(at, y, hot.get(at, y));
          }
        }
      }
      put(side, (h * 0.46).round(), x, cy, on);
    }
    // The track: a groove with a mark a step.
    for (var k = -3; k <= 3; k++) {
      final x = (cx + k * 7).round();
      p.box(x - 1, h ~/ 2 - 2, x, h ~/ 2 + 1, l.ink);
      p.box(x - 1, h ~/ 2 - 1, x, h ~/ 2, k == 0 ? l.pop[2] : l.rim[1]);
    }
    return p;
  }
  if (spec.icon case final icon?) {
    put(icon, (h * (h <= 30 ? 0.6 : 0.54)).round(), cx, cy, lit);
  } else if (spec.kind == 'touch_steer_knob') {
    for (final k in const [-1, 0, 1]) {
      final x = (cx + k * 5).round(), t = k == 0 ? 6 : 4;
      p.box(x - 1, h ~/ 2 - t, x, h ~/ 2 + t - 1, l.ink);
      p.vline(x - 1, h ~/ 2 - t + 1, h ~/ 2 + t - 2, l.rim[lit ? 3 : 2]);
    }
  } else if (spec.kind == 'touch_stick_knob') {
    final t = lit ? 3 : 2;
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final dx = x + 0.5 - cx, dy = y + 0.5 - cy;
        final d = math.sqrt(dx * dx + dy * dy);
        if (d < 8 && d >= 5) {
          p.set(x, y, d < 6 || d >= 7 ? l.ink : l.rim[t]);
        }
      }
    }
  } else if (spec.kind == 'touch_stick') {
    // An arrow to each side.
    final far = (h * 0.38).round();
    for (var k = 0; k < 5; k++) {
      final c = lit ? 0xFFFFFFFF : l.rim[2];
      final a = far - k, x = w ~/ 2, y = h ~/ 2;
      p.hline(x - 1 - k, x + k, y - a - 1, c);
      p.hline(x - 1 - k, x + k, y + a, c);
      p.vline(x - a - 1, y - 1 - k, y + k, c);
      p.vline(x + a, y - 1 - k, y + k, c);
    }
  }
  return p;
}

/// Every control in theme [t].
List<UiPiece> touchRetroPieces(UiTheme t) {
  final l = HudLook(t);
  return [
    for (final spec in touchSpecs)
      LateHudPiece(
        id: 'race_${spec.kind}',
        theme: t,
        kind: UiKind.variants,
        frameNames: spec.states,
        width: retroTouchSize(spec.w) + hudPad * 2,
        height: retroTouchSize(spec.h) + hudPad * 2,
        draw: () => [
          for (final s in spec.states)
            stickered(_art(l, spec, s), keyline: l.keyline, pad: hudPad),
        ],
        about: 'Touch: ${spec.about}',
        hud: touchHud(
          spec,
          hudPad,
          retroTouchSize(spec.w),
          retroTouchSize(spec.h),
        ),
      ),
  ];
}
