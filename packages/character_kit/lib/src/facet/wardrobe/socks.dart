import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import '../body.dart';
import '../mesh.dart';
import '../paint.dart';
import '../painter.dart';
import '../parts.dart';
import '../spec.dart';
import 'patterns.dart';

/// How far up the leg a crew sock comes (1: the knee, 2: the ankle).
const _top = 1.45;

/// The leg of [s] at [t] along it: its ring there (the widest, where a
/// hem doubles back).
LimbRing legAt(FacetSpec s, double t) {
  LimbRing? best;
  for (var i = 0; i + 1 < s.leg.length; i++) {
    final a = s.leg[i], c = s.leg[i + 1];
    if (c.t - a.t < 1e-9 || t < a.t - 1e-9 || t > c.t + 1e-9) continue;
    final k = (t - a.t) / (c.t - a.t);
    double l(double p, double q) => p + (q - p) * k;
    final r = LimbRing(
      t,
      l(a.rx, c.rx),
      rz: l(a.rz, c.rz),
      z: l(a.z, c.z),
      x: l(a.x, c.x),
    );
    if (best == null || r.rx > best.rx) best = r;
  }
  return best ?? s.leg.last;
}

/// What a point [p] of something worn on the shin follows, at [t] down the
/// leg on the ring round [c] ([p] and [c] the left leg's; [side] -1: for
/// the right): the shin and the foot, just as the leg's own skin there.
Wt shinWt(LegSkin skin, double t, Vector3 p, Vector3 c, double side) {
  final w = Wt(FJ.lowerLegL, FJ.footL, skin.shareAt(t, p, c));
  return side < 0 ? w.mirrored : w;
}

/// The part of a sock (or of what is under greaves) that goes down into
/// the shoe: the leg's own rings from the last over the shoe's rim (no
/// higher than [top] down the leg), laid close on the leg and bending just
/// as it does. ([v]: the picture's row at each place down the leg.)
void shinLining(
  FacetBuilder b,
  FacetSpec s,
  double side, {
  required double top,
  required double Function(double t) v,
}) {
  final skin = LegSkin.of(s);
  final rim = math.max(top, LegSkin.rimOf(s));
  final ts = <double>[], rings = <List<int>>[];
  var from = -1;
  for (final (i, t) in skin.ts.indexed) {
    if (t >= top - 1e-6 && t <= rim) from = i;
  }
  if (from < 0) {
    // (None between: one of its own there.)
    final r = legAt(s, top), y = s.kneeY - (top - 1) * (s.kneeY - s.ankleY);
    final c = Vector3(s.legX + s.stance * top / 2 + r.x, y, r.z);
    const pad = 0.0004;
    ts.add(top);
    rings.add([
      for (final p in ringPoints(
        c,
        Tex.legSides,
        r.rx + pad,
        r.rz + pad,
        r.rz + pad,
      ))
        b.vert(Vector3(p.x * side, p.y, p.z), shinWt(skin, top, p, c, side)),
    ]);
    from = skin.ts.indexWhere((t) => t > top);
  }
  for (var i = from; i >= 0 && i < skin.ts.length; i++) {
    if (skin.ts[i] < top - 1e-6) continue;
    ts.add(skin.ts[i]);
    rings.add(skin.ring(b, i, side, out: 0.0004));
  }
  if (rings.length > 1) b.tube(rings, Tex.sock, [for (final t in ts) v(t)]);
}

/// Whether socks show on [s]: not under trousers (legs much wider than an
/// ankle where the sock's top would be).
bool socksShow(FacetSpec s) => legAt(s, _top).rx < s.footW * 0.42;

/// `socks_crew_white`: crew socks, ribbed at the top, pulled up to the
/// calf; over whatever the legs show there, out of the shoe's collar.
void _build(FacetBuilder b, FacetSpec s, double side) {
  if (!socksShow(s)) return;
  final skin = LegSkin.of(s);
  double v(double t) => ((t - _top) / (2 - _top)).clamp(0.0, 1.0).toDouble();
  // (Inside the shoe it lies on the leg, out of sight: as thick as it
  // looks over the collar it filled a snug one and came out through it.)
  final rim = skin.inShoe ? LegSkin.rimOf(s) : 2.0;
  if (skin.inShoe) shinLining(b, s, side, top: _top, v: v);
  if (rim < _top + 0.05) return;
  final end = math.min(2.0, rim + 0.02);
  final ts = [
    _top,
    for (final r in s.leg)
      if (r.t > _top + 0.03 && r.t < end - (skin.inShoe ? 0.01 : 0.03)) r.t,
    end,
  ];
  // (Skinned as the leg inside it: a sock bends at the ankle with it.)
  final rings = <List<int>>[];
  for (final t in ts) {
    final r = legAt(s, t);
    final pad = t > rim ? 0.0006 : 0.006;
    final y = s.kneeY - (t - 1) * (s.kneeY - s.ankleY);
    final c = Vector3(
      s.legX + s.stance * (t / 2).clamp(0.0, 1.0) + r.x,
      y,
      r.z,
    );
    rings.add([
      for (final p in ringPoints(
        c,
        Tex.legSides,
        r.rx + pad,
        r.rz + pad,
        r.rz + pad,
      ))
        b.vert(Vector3(p.x * side, p.y, p.z), shinWt(skin, t, p, c, side)),
    ]);
  }
  b.tube(rings, Tex.sock, [for (final t in ts) v(t)]);
}

void _paint(Painter p, FacetSpec s) {
  final c = s.palette;
  p.region(Tex.sock);
  final w = p.w, h = p.h;
  p.fill(c.sock);
  // The ribbed top, its edge, and the leg's shade round the inside.
  ribKnit(p, 0, 4, c.sockShade, max: 0.7);
  p.rect(0, 0, w, 0.8, mixColor(c.sock, 0xFFFFFFFF, 0.5));
  p.rect(0, 4, w, 4.7, c.sockShade);
  paintSideShade(
    p,
    Tex.legFront,
    0,
    h,
    c.sockShade,
    inner: true,
    both: false,
    max: 0.8,
  );
  p.tint(0, h - 3, w, h, c.sockShade, (x, y) => (y - h + 3) / 3, max: 0.7);
}

const socksCrewWhite = SockPart(
  id: 'socks_crew_white',
  label: 'Crew socks',
  build: _build,
  paint: _paint,
  colorways: [
    Colorway('White', {ColorChannel.sock: 0xFFF2F2EE}),
    Colorway('Red', {ColorChannel.sock: 0xFFC62828}),
    Colorway('Black', {ColorChannel.sock: 0xFF26262C}),
  ],
);

/// `tights_opaque`: opaque tights. Not a tube of their own: the leg
/// picture is painted again with the tights for skin, so they are the
/// legs wherever the bottom leaves them bare (under a skirt or shorts;
/// a low shoe shows them on the foot too, see [tightsOf]).
void _tightsPaint(Painter p, FacetSpec s) {
  final legs = s.inScope(ColorScope.bottom);
  paintLegsOf(
    p,
    legs.withLook(palette: tightsPalette(legs.palette, s.palette)),
  );
}

/// [c] with its skin in the tights' colours of [socks].
FacetPalette tightsPalette(FacetPalette c, FacetPalette socks) => FacetPalette(
  skin: socks.sock,
  skinShade: shadeColor(socks.sock, 0.62),
  hair: c.hair,
  hairShade: c.hairShade,
  hairLight: c.hairLight,
  eye: c.eye,
  top: c.top,
  topShade: c.topShade,
  accent: c.accent,
  accentShade: c.accentShade,
  under: c.under,
  bottom: c.bottom,
  bottomShade: c.bottomShade,
  shoe: c.shoe,
  shoeShade: c.shoeShade,
  sole: c.sole,
  // (No flush at the knees: tights are one colour.)
  blush: socks.sock,
  line: c.line,
  sock: c.sock,
  sockShade: c.sockShade,
  outer: c.outer,
  outerShade: c.outerShade,
  trim: c.trim,
  trimShade: c.trimShade,
  hat: c.hat,
  hatShade: c.hatShade,
  metal: c.metal,
  metalShade: c.metalShade,
  hatAccentColor: c.hatAccentColor,
  hatAccentShadeColor: c.hatAccentShadeColor,
  hatTrimColor: c.hatTrimColor,
  hairRoots: c.hairRoots,
  lip: c.lip,
  jewelColor: c.jewelColor,
  jewel2Color: c.jewel2Color,
  jewel3Color: c.jewel3Color,
  gear: c.gear,
);

/// The tights' colours on [s] if it wears them ([s] in any scope), else
/// null: what a low shoe paints the top of the foot in.
(int, int)? tightsOf(FacetSpec s) {
  if (s.sockPart != tightsOpaque.id) return null;
  final c = s.inScope(ColorScope.socks).palette;
  return (c.sock, shadeColor(c.sock, 0.62));
}

const tightsOpaque = SockPart(
  id: 'tights_opaque',
  label: 'Opaque tights',
  // (Nothing to build: a part with a build is what keeps them on.)
  build: _noTube,
  paint: _tightsPaint,
  triangles: 0,
  colorways: [
    Colorway('Black', {ColorChannel.sock: 0xFF1E1E24}),
    Colorway('Plum', {ColorChannel.sock: 0xFF5A2450}),
    Colorway('Bottle green', {ColorChannel.sock: 0xFF1E4A36}),
    Colorway('Mustard', {ColorChannel.sock: 0xFFC8962A}),
  ],
);

void _noTube(FacetBuilder b, FacetSpec s, double side) {}
