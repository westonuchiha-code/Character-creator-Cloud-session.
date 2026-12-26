import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import '../ankle.dart';
import '../body.dart';
import '../mesh.dart';
import '../painter.dart';
import '../parts.dart';
import '../spec.dart';
import 'armour_tops.dart' show armourShine;
import 'legwear.dart' show legY;
import 'socks.dart' show legAt, shinLining;

const _white = 0xFFFFFFFF, _black = 0xFF000000;

/// Greaves with knee cops (owner, 2026-12-17: armour is clothing; worn
/// in the Socks slot, over whatever the legs show): a plate tube from
/// just above the knee to the ankle (or a boot's rim), a domed cop over
/// the knee, a ridge down the shin, strapped at the back of the calf. Over
/// trousers that are not too wide; under wide ones there is no room and
/// they are left out (as socks are).
///
/// Along the leg: 1 is the knee, 2 the ankle.
const _from = 0.84, _cop = 1.15, _to = 1.9;

/// The ring's sides: a corner down the front makes the shin's ridge.
const _sides = 8;

/// How far the knee cop stands out at [t] (0..1).
double _bulge(double t) {
  if (t < _from || t > _cop) return 0;
  final k = (t - _from) / (_cop - _from);
  return math.sin(math.pi * k);
}

/// Whether the greaves fit over what the legs wear on [s]: not over wide
/// trousers.
bool greavesShow(FacetSpec s) {
  final calf = legAt(s, 1.45).rx;
  // (A leg that narrows to the ankle is a leg, or snug trousers, however
  // big; trouser legs that hang straight or flare are too wide.)
  return calf < s.footW * 0.62 || calf > legAt(s, 1.85).rx * 1.22;
}

/// How far down the leg the plate ends: at the ankle, or the shoe's rim.
double _end(FacetSpec s) {
  final rim = LegSkin.of(s).inShoe ? LegSkin.rimOf(s) : 2.0;
  return math.max(_cop + 0.04, math.min(_to, rim - 0.01));
}

/// Where what is under the plate goes into the shoe from: the last ring of
/// the leg's own over the shoe's rim, below the knee. (A trouser leg goes
/// in itself.)
double? _linesFrom(FacetSpec s) {
  if (!greavesShow(s) || !s.bareShin || _end(s) >= _to) return null;
  final rim = math.max(1.0, LegSkin.rimOf(s));
  return s.leg.map((r) => r.t).lastWhere((t) => t >= 1 && t <= rim);
}

void _build(FacetBuilder b, FacetSpec s, double side) {
  if (!greavesShow(s)) return;
  // (The cop's rings, and every ring of the leg along the shin, so the
  // calf's widest is held wherever it is.)
  // (The plate ends at the shoe's rim, however high: it is wider than the
  // shaft. What goes in under it is the leg's own shape, as a sock is.)
  final skin = LegSkin.of(s), shoe = ShoeForm.of(s);
  final end = _end(s);
  final ts = <double>[_from, 0.92, 1.0, 1.08, _cop];
  final tongue = end < _to
      ? 2 - ((shoe.rimTop ?? s.shoeH) - s.ankleY) / (s.kneeY - s.ankleY)
      : end;
  for (final r in s.leg) {
    if (r.t > _cop + 0.04 &&
        r.t < math.min(end, tongue) - 0.04 &&
        r.t - ts.last > 0.06) {
      ts.add(r.t);
    }
  }
  ts.add(end);
  double v(double t) => math.min(1, (t - _from) / (_to - _from));
  if (_linesFrom(s) case final top?) shinLining(b, s, side, top: top, v: v);
  // (The cop above the knee goes partly with the thigh; the ankle's end
  // with the foot, as the leg inside it does.)
  Wt wt(double t, Vector3 p, Vector3 c) {
    if (t >= 1.06) {
      final at = 2 - (p.y - s.ankleY) / (s.kneeY - s.ankleY);
      return shinWt(skin, at, p, c, 1);
    }
    final k = ((1.06 - t) / (1.06 - _from)).clamp(0.0, 1.0) * 0.5;
    return Wt(FJ.lowerLegL, FJ.upperLegL, k);
  }

  final rings = <List<int>>[];
  for (final t in ts) {
    final r = legAt(s, t);
    // Off the leg: the eight-sided ring (a corner at the front) must hold
    // the leg's six-sided one, so a tenth wider, and a little more.
    const u = 0.012, grow = 1.18;
    final cop = _bulge(t) * r.rz * 0.6;
    // Snug at the ankle, standing off the calf a little.
    final pad = t > 1.75 ? u * 0.7 : u;
    final c = Vector3(
      s.legX + s.stance * (t / 2).clamp(0.0, 1.0) + r.x,
      legY(s, t),
      r.z,
    );
    final ring = ringPoints(
      c,
      _sides,
      r.rx * grow + pad + cop * 0.25,
      r.rz * grow + pad + cop,
      r.rz * grow + pad,
      turn: 0,
    );
    if (end < _to && (t - end).abs() < 1e-9) {
      // (Its edge follows the rim, up over the tongue.)
      final most = legY(s, ts[ts.length - 2]) - 0.003;
      for (final p in ring) {
        final over = shoe.rimAt(p);
        if (over != null) p.y = math.max(p.y, math.min(over + 0.003, most));
      }
    }
    rings.add([
      for (final p in ring)
        b.vert(
          Vector3(p.x * side, p.y, p.z),
          side < 0 ? wt(t, p, c).mirrored : wt(t, p, c),
        ),
    ]);
  }
  // (Above the knee only the cop, at the front: the back of the knee is
  // left free to bend, as a real greave's is.)
  b.tube(rings, Tex.sock, [
    for (final t in ts) v(t),
  ], skip: (band, k) => ts[band] < 1.0 && (k < 2 || k > 5));
}

/// The picture round the leg: u 0.5 is the front of the shin (the ring's
/// front corner), 0 and 1 the back of the calf.
void _paint(Painter p, FacetSpec s) {
  final c = s.palette;
  p.region(Tex.sock);
  final w = p.w, h = p.h;
  final metal = c.sock;
  final copV = (_cop - _from) / (_to - _from) * h;
  final strap = mixColor(0xFF3A2416, metal, 0.12);
  p.plotEach(0, 0, w, h, (x, y) {
    // From the front of the shin: 0 there, 1 at the back.
    final d = ((x / w - 0.5).abs() * 2).clamp(0.0, 1.0);
    if (y < copV) {
      // The knee cop: a dome, lit on its upper half, a dark line under
      // its edge.
      final k = y / copV;
      var t = 0.92 - d * 0.85 - math.max(0.0, k - 0.45) * 0.5;
      if (copV - y < 0.7) t = 0.1;
      if ((d - 0.22).abs() < 0.07 && k > 0.15 && k < 0.55) t = 1;
      return armourShine(metal, t, x, y, false);
    }
    // The shin plate: lit down the ridge, darker round the calf.
    var t = 0.8 - d * 0.6;
    if (d < 0.07) t = 0.98;
    if ((d - 0.3).abs() < 0.05) t = 0.95;
    if (d > 0.74 &&
        ((y - h * 0.55).abs() < 0.5 || (y - h * 0.85).abs() < 0.5)) {
      return strap; // the straps round the back of the calf
    }
    return armourShine(metal, t, x, y, false);
  });
  // Buckles where the straps meet the plate, and rivets at the cop.
  for (final u in [0.13, 0.87]) {
    final x = u * w;
    for (final y in [h * 0.55, h * 0.85]) {
      p.rect(x - 0.5, y - 0.7, x + 0.5, y + 0.7, mixColor(metal, _white, 0.5));
    }
  }
  for (final u in [0.3, 0.7]) {
    p.rect(
      u * w - 0.4,
      copV - 3,
      u * w + 0.4,
      copV - 2.3,
      mixColor(metal, _white, 0.7),
    );
    p.rect(
      u * w - 0.4,
      copV - 2.3,
      u * w + 0.4,
      copV - 2,
      mixColor(metal, _black, 0.5),
    );
  }
}

/// The greaves, for the Socks page.
const armourGreaves = SockPart(
  id: 'armour_greaves',
  label: 'Greaves',
  build: _build,
  linesFrom: _linesFrom,
  paint: _paint,
  triangles: 256,
  overBottoms: true,
  colorways: [
    Colorway('Steel', {ColorChannel.sock: 0xFFB4B8BE}),
    Colorway('Dark worn steel', {ColorChannel.sock: 0xFF5C5E64}),
    Colorway('Gold', {ColorChannel.sock: 0xFFD8B04A}),
    Colorway('Bronze', {ColorChannel.sock: 0xFFB0703A}),
    Colorway('Blued steel', {ColorChannel.sock: 0xFF3A4C80}),
    Colorway('Red enamel', {ColorChannel.sock: 0xFFB4232C}),
    Colorway('Verdigris', {ColorChannel.sock: 0xFF4FA08A}),
  ],
);
