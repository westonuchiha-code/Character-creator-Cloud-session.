// The painted look (`FacetStyle.painted`): the same character, with its
// pictures painted as textures were on the consoles after the PS1: a
// softly painted face with no hard ink, and light, shade and folds
// painted into skin, hair and clothes. Nothing else is its own: the
// skeleton, the bodies, the moves and everything worn are the base
// set's, and every part's own painter is used as it is, with a soft
// brush (`Painter.soft`), then finished here.
import 'dart:math' as math;
import 'dart:typed_data';

import '../body.dart';
import '../emotion.dart';
import '../face.dart' show paintFaceOn;
import '../face_parts.dart' show mouthOff;
import '../mesh.dart';
import '../paint.dart' show paintBodyOn, paintGearOn;
import '../painter.dart';
import '../spec.dart';
import 'page.dart';

export 'page.dart' show paintedScale;

/// The body page of [s] in the painted look ([scale] device pixels per
/// PS1 texel).
Uint32List paintedBody(FacetSpec s, int scale) =>
    paintedPart(s, scale, paintBodyOn);

/// A page of the body's size painted by [paint] and finished as the body
/// page is (a part painted alone, to tell it from the body's own).
Uint32List paintedPart(
  FacetSpec s,
  int scale,
  void Function(Painter p, FacetSpec s) paint,
) {
  final k = math.max(scale, paintedScale);
  final p = Painter(Tex.page, k)..soft = true;
  paint(p, s);
  final page = PaintedPage(p.px, Tex.page, k)
    ..skin = s.palette.skin
    ..skinShade = s.palette.skinShade;
  _finishBody(page, s);
  return page.fit(scale);
}

/// The gear page of [s] in the painted look.
Uint32List paintedGear(FacetSpec s, int scale) {
  final k = math.max(scale, paintedScale);
  final p = Painter(Tex.gearPage, k)..soft = true;
  paintGearOn(p, s);
  final page = PaintedPage(p.px, Tex.gearPage, k)
    ..skin = s.palette.skin
    ..skinShade = s.palette.skinShade;
  page
    ..melt(radius: 0.6, keep: 40)
    ..grade(mute: 0.12, wash: 0.04)
    ..soften();
  return page.fit(scale);
}

/// The face picture of [s] wearing [look] in the painted look.
Uint32List paintedFace(FacetSpec s, FaceState look, int scale) {
  final k = math.max(scale, paintedScale);
  final p = Painter(Tex.facePage, k)..soft = true;
  final as = _paintedHead(s);
  paintFaceOn(p, as, look);
  final page = PaintedPage(p.px, Tex.facePage, k)
    ..skin = s.palette.skin
    ..skinShade = s.palette.skinShade;
  _finishFace(page, s.head, as);
  return page.fit(scale, bits: 6);
}

/// How far round a tube's picture [u] (0..1 across) is from [front]
/// (0..1): the cosine of the angle (1: the front's middle, -1: the
/// back's).
double _facing(double u, double front) => math.cos(2 * math.pi * (u - front));

/// The light on a tube seen from in front or behind: its sides turn
/// away into shade, its front takes the light (a little to one side of
/// its middle, as the light comes from).
double _tube(double u, double front, {double side = 0.42, double lit = 0.16}) {
  final c = _facing(u, front);
  final l = math.max(0.0, _facing(u, front - 0.06));
  return -side * math.pow(1 - c * c, 1.3) +
      lit * l * l * l -
      0.07 * math.max(0, -c);
}

/// A soft band across a tube at [at] (0..1 down), [wide] deep.
double _across(double v, double at, double wide) {
  final d = (v - at) / wide;
  return math.exp(-d * d);
}

/// The light and shade laid on the body page (the same on every
/// character: the pictures' places are), by the page's scale.
final _bodyLight = <int, Float32List>{};

Float32List _bodyLightFor(PaintedPage page) => _bodyLight[page.scale] ??= () {
  bool on(TexRect r, double x, double y) =>
      x >= r.x && x < r.x + r.w && y >= r.y && y < r.y + r.h;
  return page.mapOf((x, y) {
    // The trunk: its sides in shade and deep under the arms, the
    // shoulders and chest lit from above, shade under the chest and in
    // at the waist, the seat darker between the legs.
    if (on(Tex.torso, x, y)) {
      final u = x / Tex.torso.w, v = y / Tex.torso.h;
      final c = _facing(u, Tex.torsoFront);
      final sides = 1 - c * c;
      return _tube(u, Tex.torsoFront) +
          0.16 * (1 - ramp(v, 0, 0.2)) * (1 - sides) -
          0.14 * sides * _across(v, 0.3, 0.16) -
          0.10 * _across(v, 0.47, 0.07) * math.max(0.0, c) -
          0.10 * _across(v, 0.66, 0.1) +
          0.06 * _across(v, 0.36, 0.07) * math.max(0.0, c) -
          0.16 * ramp(v, 0.82, 1) * c.abs();
    }
    // An arm: deeper on its inner side, lit on the shoulder and along
    // the fore arm, creased in the crook of the elbow.
    if (on(Tex.arm, x, y)) {
      final u = (x - Tex.arm.x) / Tex.arm.w, v = (y - Tex.arm.y) / Tex.arm.h;
      final inner = math.max(0.0, _facing(u, Tex.armFront + 0.32));
      final front = math.max(0.0, _facing(u, Tex.armFront));
      return _tube(u, Tex.armFront, side: 0.36) -
          0.18 * inner * inner +
          0.16 * (1 - ramp(v, 0, 0.2)) -
          0.14 * _across(v, 0.5, 0.045) * front -
          0.08 * _across(v, 0.42, 0.1) +
          0.08 * _across(v, 0.68, 0.12) * front -
          0.10 * ramp(v, 0.86, 1);
    }
    // A leg: the inner side in shade, dark up under the hips, the thigh
    // and the knee in the light, shade behind the knee and at the ankle.
    if (on(Tex.leg, x, y)) {
      final u = (x - Tex.leg.x) / Tex.leg.w, v = (y - Tex.leg.y) / Tex.leg.h;
      final inner = math.max(0.0, _facing(u, Tex.legFront + 0.32));
      final c = _facing(u, Tex.legFront);
      final front = math.max(0.0, c), back = math.max(0.0, -c);
      return _tube(u, Tex.legFront, side: 0.36) -
          0.18 * inner * inner -
          0.14 * (1 - ramp(v, 0, 0.14)) +
          0.10 * _across(v, 0.24, 0.12) * front +
          0.09 * _across(v, 0.47, 0.05) * front -
          0.09 * _across(v, 0.56, 0.05) * front -
          0.16 * _across(v, 0.5, 0.07) * back -
          0.10 * ramp(v, 0.86, 1);
    }
    // Hair: the crown in the light, a band of sheen, the ends in shade.
    if (on(Tex.hair, x, y)) {
      final v = (y - Tex.hair.y) / Tex.hair.h;
      return 0.10 + 0.14 * _across(v, 0.3, 0.1) - 0.34 * ramp(v, 0.35, 1);
    }
    // A jacket's shell: lit on the shoulders, darker down to its hem.
    if (on(Tex.outer, x, y)) {
      final v = (y - Tex.outer.y) / Tex.outer.h;
      return 0.14 * (1 - ramp(v, 0, 0.25)) - 0.2 * ramp(v, 0.3, 1);
    }
    // A shoe: light on its top, shade down to the sole.
    if (on(Tex.shoe, x, y)) {
      return 0.05 - 0.16 * ramp((y - Tex.shoe.y) / Tex.shoe.h, 0.2, 1);
    }
    // The head's sides turn away as the face's edges do (`_finishFace`).
    if (on(Tex.side, x, y)) return -_faceEdge * 0.65;
    return 0;
  });
}();

void _finishBody(PaintedPage page, FacetSpec s) {
  final round = page.blurred(1.5);
  page
    ..softenInk(strength: 0.75, deep: 0.5, lights: 0.6, round: round)
    ..melt(keep: 62, round: round)
    ..lightMap(_bodyLightFor(page))
    ..strokes(amount: 0.16)
    ..grain(amount: 0.035)
    ..grade(mute: 0.15, wash: 0.045)
    ..liftBlacks(0xFF2A2430, amount: 0.45)
    ..soften();
}

/// The shade the face has turned into at its outline (the head's sides
/// go on from it).
const _faceEdge = 0.34;

/// The light, the cheeks' colour and the lips' laid on a head's face
/// pictures: the same for every face it makes, so worked out once a
/// head.
class _FaceMaps {
  _FaceMaps(this.scale, this.light, this.blush, this.lips);
  final int scale;
  final Float32List light, blush, lips;
}

final _faceMaps = Expando<_FaceMaps>();

// (The strip at the left is the colours of the head's sides and back.)
const _strip = 4.0;

/// How a painted face's eyes are sized beside the base set's: smaller,
/// and less tall than wide, as painted eyes are; and its brows lighter.
const paintedEyeW = 0.86, paintedEyeH = 0.7, paintedBrow = 0.8;

/// [s] as its painted face is painted: the same head, its eyes and
/// brows in the painted look's sizes.
FacetSpec _paintedHead(FacetSpec s) {
  final h = s.head;
  return s.withLook(
    head: h.withEyes(
      eyes: h.eyes,
      eyePart: h.eyePart,
      pupil: h.pupil,
      eyeW: h.eyeW * paintedEyeW,
      eyeH: h.eyeH * paintedEyeH,
      browThick: h.browThick * paintedBrow,
    ),
  );
}

/// The maps of [own]'s face ([s]: it as painted, [_paintedHead]).
_FaceMaps _faceMapsFor(PaintedPage page, FacetHead own, FacetSpec s) {
  final had = _faceMaps[own];
  if (had != null && had.scale == page.scale) return had;
  final h = s.head;
  const n = Tex.facePage, cx = n / 2;
  double row(double y) => n - y * n;
  double halfAt(double y) => headOutline(s, (n - y) / n).$1 / h.height * n;
  final ey = row(h.eyeY), ew = h.eyeW * n, eh = h.eyeH * n;
  final gap = h.eyeGap * n;
  final ny = row(h.noseY), my = row(h.mouthY);
  final one = h.eyeLayout == EyeLayout.one;
  final chin = row(0.02);
  final halves = [for (var y = 0; y <= n; y++) math.max(4.0, halfAt(y + 0.0))];
  final light = page.mapOf((x, y) {
    if (x < _strip) return -_faceEdge * 0.65;
    final dx = x - cx, ax = dx.abs();
    // The face turns away to its outline, the temples and the hollows
    // of the cheeks first.
    final yi = y.floor().clamp(0, n - 1), yf = y - yi;
    final half = halves[yi] + (halves[yi + 1] - halves[yi]) * yf;
    var a = -_faceEdge * ramp(ax / half, 0.42, 1.0);
    a -= 0.12 * spot(ax - half * 0.82, 3.2, y - (ny + 1.5), 5);
    if (!one) {
      final ex = ax - gap;
      // The sockets: shade under the brow and in toward the nose.
      a -= 0.24 * spot(ex, ew * 0.8, y - (ey - eh * 0.75), eh * 0.75);
      a -=
          0.14 * spot(ax - gap * 0.42, ew * 0.3, y - (ey - eh * 0.2), eh * 1.1);
      // The upper lid's shadow on the eye itself, deepest under the lid.
      if (ex.abs() < ew * 0.72) {
        final top = ey - eh * 0.5;
        a -=
            0.28 *
            (1 - ramp(y, top + eh * 0.1, top + eh * 0.7)) *
            ramp(y, top - eh * 0.3, top + eh * 0.05) *
            (1 - ramp(ex.abs(), ew * 0.42, ew * 0.72));
      }
      // The lower lid: a soft rim of light, then shade under the eye.
      a += 0.07 * spot(ex, ew * 0.5, y - (ey + eh * 0.66), eh * 0.16);
      a -= 0.10 * spot(ex, ew * 0.6, y - (ey + eh * 1.05), eh * 0.3);
    }
    // The forehead and the cheekbones in the light.
    a += 0.13 * spot(dx + 1.5, 8, y - row(0.74), 4.5);
    a += 0.11 * spot(ax - gap * 1.0, 4.2, y - (ey + eh * 1.9), 2.4);
    // The nose: lit down its bridge and on its tip, shade down one side,
    // round the nostrils and under it.
    final onNose = ramp(y, ey - eh * 0.3, ny - 1) * (1 - ramp(y, ny, ny + 1.5));
    a += 0.16 * onNose * spot(dx + 0.35, 1.0, 0, 1);
    a -= 0.20 * onNose * spot(dx - 2.3, 1.3, 0, 1);
    a -= 0.07 * onNose * spot(dx + 2.6, 1.2, 0, 1);
    a += 0.18 * spot(dx + 0.3, 1.2, y - (ny - 1.0), 1.2);
    a -= 0.22 * spot(dx - 0.4, 2.6, y - (ny + 1.6), 0.85);
    a -= 0.10 * spot(ax - 2.2, 0.9, y - (ny + 0.6), 0.9);
    // The groove to the lip, under the lower lip, the chin in the light,
    // the jaw going under.
    a -= 0.06 * spot(dx, 0.8, y - (my - 2), 1.4);
    a -= 0.18 * spot(dx, 3.2, y - (my + 3.5), 1.0);
    a += 0.12 * spot(dx, 3.4, y - (my + 6.3), 1.7);
    a -= 0.26 * ramp(y, my + 4.5, chin);
    // The corners of the mouth.
    a -= 0.08 * spot(ax - 3.4 * h.mouthSize, 0.9, y - my, 1.0);
    return a;
  });
  // A little colour in the cheeks and the lips, as paint over the skin.
  final blush = page.mapOf((x, y) {
    if (x < _strip) return 0;
    final ax = (x - cx).abs();
    return 0.2 * spot(ax - gap * 1.05, 6, y - (ey + eh * 1.9), 3.6) +
        0.08 * spot(x - cx, 1.6, y - (ny - 0.4), 1.4);
  });
  final lips = page.mapOf((x, y) {
    if (x < _strip || mouthOff(h)) return 0;
    final dx = x - cx;
    return 0.5 * spot(dx, 2.5 * h.mouthSize, y - (my + 1.45), 0.9) +
        0.34 * spot(dx, 2.9 * h.mouthSize, y - (my - 0.65), 0.6);
  });
  return _faceMaps[own] = _FaceMaps(page.scale, light, blush, lips);
}

void _finishFace(PaintedPage page, FacetHead own, FacetSpec s) {
  final c = s.palette, h = s.head;
  final maps = _faceMapsFor(page, own, s);
  final round = page.blurred(1.2);
  page
    ..softenInk(
      strength: 0.8,
      deep: 0.34,
      lights: 0.2,
      fromX: _strip,
      round: round,
    )
    ..melt(keep: 44, fromX: _strip, round: round)
    ..lightMap(maps.light)
    ..glazeMap(maps.blush, c.blush, onSkin: true)
    ..glazeMap(
      maps.lips,
      h.lipColor ?? c.lip ?? mixColor(c.blush, c.skinShade, 0.5),
      onSkin: true,
    )
    ..grade(mute: 0.12, wash: 0.035, top: 250)
    ..liftBlacks(mixColor(c.skinShade, 0xFF2A1420, 0.6), amount: 0.6)
    ..soften();
}
