// The touch controls (touch_controls.dart) of the smooth racing HUD
// styles: what every style shares. A style says what a button is made
// of (`touchPlate`) and the colour of its picture (`touchInk`).
import 'dart:math' as math;

import 'hud_smooth.dart';
import 'piece.dart';
import 'racing_hud.dart';
import 'touch_controls.dart';
import 'vg.dart';

/// A button being drawn: its box in the picture and its state.
class TouchBox {
  const TouchBox(this.x, this.y, this.w, this.h, this.kind, this.state);
  final double x, y, w, h;
  final String kind, state;

  /// Dots a point.
  double get u => touchDots.toDouble();
  double get cx => x + w / 2;
  double get cy => y + h / 2;

  /// The radius of its round ends.
  double get r => math.min(w, h) / 2;
  bool get wide => w > h * 1.5;

  /// Under a thumb.
  bool get lit => state == 'pressed' || state == 'held';

  /// Nothing to use.
  bool get off => state == 'empty';
  bool get ready => state == 'ready';
  bool get knob => kind.endsWith('_knob');

  TouchBox as(String s) => TouchBox(x, y, w, h, kind, s);

  /// The box [d] dots further in.
  TouchBox inset(double d) =>
      TouchBox(x + d, y + d, w - d * 2, h - d * 2, kind, state);

  /// A six-sided outline with points at the left and right.
  List<double> get hexagon {
    final q = h * 0.27;
    return [
      x, cy, x + q, y, x + w - q, y, x + w, cy, x + w - q, y + h, //
      x + q, y + h,
    ];
  }

  /// The box with its corners cut, [k] of its height.
  List<double> cutCorners([double k = 0.29]) {
    final q = h * k;
    return [
      x + q, y, x + w - q, y, x + w, y + q, x + w, y + h - q, //
      x + w - q, y + h, x + q, y + h, x, y + h - q, x, y + q,
    ];
  }
}

/// Room round a control in [s]'s pictures, dots (its glow and shadow).
int touchPadding(SmoothStyle s) => s.touchRoom;

/// Every control of style [s].
List<HudPiece> touchSmoothPieces(SmoothStyle s) => [
  for (final spec in touchSpecs) _piece(s, spec),
];

HudPiece _piece(SmoothStyle s, TouchSpec spec) {
  final pad = s.touchRoom;
  final w = spec.w * touchDots, h = spec.h * touchDots;
  return LateHudPiece(
    id: s.pieceId(spec.kind),
    style: s.id,
    smooth: true,
    kind: UiKind.variants,
    frameNames: spec.states,
    width: w + pad * 2,
    height: h + pad * 2,
    draw: () => [
      for (final st in spec.states)
        _draw(
          s,
          spec,
          TouchBox(
            pad.toDouble(),
            pad.toDouble(),
            w.toDouble(),
            h.toDouble(),
            spec.kind,
            st,
          ),
          w + pad * 2,
          h + pad * 2,
        ),
    ],
    about: 'Touch: ${spec.about}',
    hud: {
      // (Sharper than the style's other pieces: they lie under a thumb
      // on a phone's fine screen.)
      'designHeight': touchScreenHigh * touchDots,
      ...touchHud(spec, pad, w, h),
    },
  );
}

Px _draw(SmoothStyle s, TouchSpec spec, TouchBox b, int fw, int fh) {
  final g = Vg(fw, fh);
  s.making = spec.kind;
  final ink = solid(s.touchInk(b));
  if (spec.kind == 'touch_steer') {
    final left = b.state == 'left', right = b.state == 'right';
    final rest = b.as('normal');
    s.touchPlate(g, rest);
    if (left || right) {
      // The half under the thumb, fading out at the middle.
      final on = Vg(fw, fh);
      s.touchPlate(on, b.as('pressed'));
      final fade = b.h * 0.28;
      for (var x = 0; x < fw; x++) {
        final side = left ? b.cx - x : x - b.cx;
        final k = ((side + fade * 0.4) / fade).clamp(0.0, 1.0);
        for (var y = 0; y < fh; y++) {
          final i = (y * fw + x) * 4;
          for (var c = 0; c < 4; c++) {
            g.d[i + c] = g.d[i + c] * (1 - k) + on.d[i + c] * k;
          }
        }
      }
    }
    // The track between the arrows, as the style draws an empty bar.
    final bh = s.touchTrack * b.u, bw = 84 * b.u;
    s.bar(g, Vg(1, 1), b.cx - bw / 2, b.cy - bh / 2, bw, bh, cells: 7);
    for (final (icon, on) in [('left', left), ('right', right)]) {
      final ax = icon == 'left' ? b.x + b.h * 0.42 : b.x + b.w - b.h * 0.42;
      final st = b.as(on ? 'pressed' : 'normal');
      s.touchPicture(g, icon, ax, b.cy, b.h * 0.42, st);
    }
  } else if (spec.kind == 'touch_stick') {
    s.touchPlate(g, b);
    final far = b.r * 0.78, n = b.r * 0.1;
    for (var q = 0; q < 4; q++) {
      final (ax, ay) = hudPolar(b.cx, b.cy, far, q * 90);
      final (bx, by) = hudPolar(b.cx, b.cy, far - n, q * 90 + 9);
      final (cx, cy) = hudPolar(b.cx, b.cy, far - n, q * 90 - 9);
      g.poly([ax, ay, bx, by, cx, cy], ink, grow: 1.5);
    }
  } else {
    s.touchPlate(g, b);
    if (spec.icon case final icon?) {
      s.touchPicture(
        g,
        icon,
        b.cx,
        b.cy,
        b.w * (b.w < 60 * b.u ? 0.56 : 0.54),
        b,
      );
    } else if (spec.kind == 'touch_steer_knob') {
      for (final k in const [-1, 0, 1]) {
        final x = b.cx + k * b.w * 0.15, l = b.h * (k == 0 ? 0.2 : 0.14);
        g.stroke([x, b.cy - l, x, b.cy + l], b.u * 2, ink);
      }
    } else if (spec.kind == 'touch_stick_knob') {
      g.arc(b.cx, b.cy, b.r * 0.42, b.u * 1.8, ink);
    }
  }
  if (b.state == 'hover') {
    // A thick bright rim just inside the edge.
    final plate = Vg(fw, fh);
    s.touchPlate(plate, b.as('normal'));
    final shape = Vg(fw, fh), rim = Vg(fw, fh);
    for (var i = 3; i < g.d.length; i += 4) {
      shape.d[i] = (plate.d[i] * 20).clamp(0.0, 1.0);
    }
    final near = shape.blurred(b.u * 2.6);
    final c = s.touchHover(b);
    for (var i = 0; i < g.d.length; i += 4) {
      final k =
          shape.d[i + 3] * ((0.93 - near.d[i + 3]) / 0.08).clamp(0.0, 1.0);
      if (k <= 0) continue;
      rim.d[i] = (c >> 16 & 255) / 255 * k;
      rim.d[i + 1] = (c >> 8 & 255) / 255 * k;
      rim.d[i + 2] = (c & 255) / 255 * k;
      rim.d[i + 3] = k;
    }
    g.over(rim);
  }
  return s.touchFinish(g);
}
