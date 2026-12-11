import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import '../body.dart';
import '../fit.dart';
import '../layer.dart';
import '../mesh.dart';
import '../paint.dart';
import '../painter.dart';
import '../parts.dart';
import '../spec.dart';
import 'sweats.dart' show buildHoodDown;

const _white = 0xFFFFFFFF;

/// `jacket_clear_vinyl`: a see-through vinyl rain jacket, boxy and hip
/// length, as worn at the end of the 90s. The plastic is clear (in a
/// tint: `FacetSpec.clear['outer']`) and whatever is worn under it shows
/// through, coloured by it: the top and the arms stay whole inside it.
/// Welded seams show as lines of the trim's colour in the plastic; the
/// stand collar, the elastic hem and the cuffs are bound in solid ribbed
/// trim, and a chunky zip in a second colour runs up the front (or down
/// each front edge, worn open).
///
/// Over a top it is a `ClearLayer`. Worn as the top itself it has a
/// plain fitted vest on under it ([_fit], in the under colour).

/// Where its pictures are on the shell's rectangle ([Tex.outer]): one
/// half of the body (front edge at the left, middle of the back at the
/// right), the sleeve (once round), and the trim's solid colours.
const _bodyTex = TexRect(0, 88, 20, 40);
const _sleeveTex = TexRect(20, 88, 8, 40);
const _trimTex = TexRect(28, 88, 4, 40);

/// Rows of the trim's picture (0..1): the ribbed binding, the zip's
/// teeth between its tapes, and the zip's pull.
const _ribV0 = 0.02, _ribV1 = 0.42;
const _zipV0 = 0.52, _zipV1 = 0.84;
const _pullV = 0.94;

/// Where the sleeve gathers into its cuff, and how long the cuff is.
const _cuff = 1.78, _cuffLen = 0.16;

/// The sleeve's picture runs from its cap to the cuff's end.
double _sleeveV(double t) => ((t + 0.1) / (_cuff + _cuffLen + 0.1)).clamp(0, 1);

/// The shell and the sleeve, as cut (before they are let out over what
/// is worn under them).
TopFit _cut(BodyForm f) {
  final b = f.base, u = f.unit;
  final hemY = b.hipsY - 0.015 * u;
  final hip = f.hips, sh = f.shoulders;
  final hem = TorsoRing(
    hemY,
    math.max(hip.w * 1.24, b.legX + f.thighR * 1.1),
    math.max(hip.front * 1.26, f.thighR * 1.18),
    math.max(hip.back * 1.26, f.thighR * 1.18),
    square: 0.5,
  );
  return (
    torso: [
      hem,
      // Blousing out over the elastic.
      TorsoRing(
        hemY + 0.1 * u,
        hem.w * 1.09,
        hem.front * 1.09,
        hem.back * 1.09,
        square: 0.5,
      ),
      f.ring(f.y(3.1), ease: 1.44, add: 0.014, square: 0.45),
      TorsoRing(
        b.shoulderY - 0.012 * u,
        sh.w * 1.26,
        sh.front * 1.3,
        sh.back * 1.3,
      ),
      TorsoRing(
        b.neckY + 0.03 * u,
        b.neckR * 2.3,
        b.neckR * 2.15,
        b.neckR * 2.05,
      ),
      // The stand collar, short of the chin.
      TorsoRing(
        math.min(b.neckY + 0.1 * u, b.chinY - 0.004),
        b.neckR * 2.4,
        b.neckR * 2.25,
        b.neckR * 2.15,
      ),
    ],
    arm: [
      LimbRing(-0.1, f.upperArmR * 0.8, x: -0.05 * u),
      LimbRing(0.12, f.upperArmR * 1.72),
      LimbRing(1, f.elbowR * 1.92),
      LimbRing(1.52, f.foreArmR * 2.02),
      LimbRing(_cuff, f.wristR * 1.9),
      LimbRing(_cuff + 0.035, f.wristR * 1.36),
      LimbRing(_cuff + _cuffLen, f.wristR * 1.3),
    ],
  );
}

/// How far each corner of a torso ring is round from the middle of the
/// front (0) to the middle of the back (0.5).
double _around(int k) => (0.5 - (k + 0.5) / Tex.torsoSides).abs();

/// [rings] (the shell) let out at the back over a hood worn down under
/// it ([buildHoodDown]: its pouch stands off the back of the shoulders
/// and would come out through the plastic): wherever a point of the
/// hood's middle line comes within [gap] of the back, the two rings
/// either side of it are let out.
List<TorsoRing> _overHood(List<TorsoRing> rings, FacetSpec s, double gap) {
  if (FacetParts.top(s.topPart)?.buildExtra != buildHoodDown) return rings;
  final r = s.torso;
  if (r.length < 4 || rings.length < 2) return rings;
  // (The hood's own lines: see [buildHoodDown].)
  final top = r.last, sh = r[r.length - 2], chest = r[r.length - 3];
  final u = s.neckY - s.hipsY;
  final lowY = sh.y - 0.14 * u;
  final k = ((sh.y - lowY) / (sh.y - chest.y)).clamp(0.0, 1.0);
  final low = (sh.back + (chest.back - sh.back) * k + 0.014) * 1.3;
  final hood = <(double, double)>[
    (lowY, low),
    ((top.y + sh.y) / 2, sh.back * 0.95 + 0.075 * u),
    (top.y + 0.02 * u, top.back * 1.9),
  ];
  final out = [...rings];
  for (final (y, back) in hood) {
    final j = out.indexWhere((q) => q.y > y);
    if (j < 1) continue;
    final lo = out[j - 1], hi = out[j];
    final f = (y - lo.y) / (hi.y - lo.y);
    // How far the shell's back is from the middle there.
    final at = (lo.back - lo.z) + ((hi.back - hi.z) - (lo.back - lo.z)) * f;
    final short = back + gap - at;
    if (short <= 0) continue;
    TorsoRing let(TorsoRing q) => TorsoRing(
      q.y,
      q.w,
      q.front,
      q.back + short,
      square: q.square,
      z: q.z,
      v: q.v,
    );
    out[j - 1] = let(lo);
    out[j] = let(hi);
  }
  return out;
}

void _build(FacetBuilder clear, FacetBuilder trim, FacetSpec s) {
  final l = s.clearLayer;
  if (l == null || l.torso.length < 2) return;
  final rings = _overHood(l.torso, s, 0.02 * (s.neckY - s.hipsY));
  final top = rings.last.y, bottom = rings.first.y;
  final u = s.neckY - s.hipsY;
  double v(double y) => (top - y) / (top - bottom);
  List<Vector3> points(TorsoRing r, [double out = 0]) => ringPoints(
    Vector3(0, r.y, r.z),
    Tex.torsoSides,
    r.w + out,
    r.front + out,
    r.back + out,
    square: r.square,
  );
  const n = Tex.torsoSides;
  // (Worn open there is no front panel.)
  const front = 3;

  // Where the sleeve and the body overlap (the sleeve's cap is set
  // into the shell), a facet wholly inside the other is left out: two
  // sheets of tinted plastic read as a dark band at the armpits and
  // over the shoulders. (Only wholly inside: a facet partly outside
  // would leave a gap with no plastic in it.)
  final arm = l.arm;
  bool within(List<int> q, bool Function(Vector3) inside) =>
      q.every((i) => inside(clear.pos(i)));

  bool inSleeve(Vector3 p) {
    if (arm.length < 3) return false;
    final len = s.shoulderY - p.y;
    final t = len <= s.upperArm
        ? len / s.upperArm
        : 1 + (len - s.upperArm) / s.foreArm;
    if (t < arm.first.t || t > arm[arm.length - 2].t) return false;
    var i = 0;
    while (i + 2 < arm.length && arm[i + 1].t < t) {
      i++;
    }
    final a = arm[i], c = arm[i + 1];
    final f = c.t == a.t ? 0.0 : (t - a.t) / (c.t - a.t);
    double m(double p, double q) => p + (q - p) * f;
    final dx = (p.x.abs() - (s.shoulderX + m(a.x, c.x))) / m(a.rx, c.rx);
    final dz = (p.z - m(a.z, c.z)) / m(a.rz, c.rz);
    return dx * dx + dz * dz < 1;
  }

  bool inBody(Vector3 p) {
    final o = torsoOutlineAt(rings, p.y);
    if (o == null) return false;
    final dx = p.x / o.w;
    final dz = (p.z - o.z) / (p.z > o.z ? o.front : o.back);
    return dx * dx + dz * dz < 1;
  }

  // The plastic body.
  final body = [
    for (final r in rings)
      [for (final p in points(r)) clear.vert(p, torsoWeight(s, r.y))],
  ];
  for (var j = 0; j + 1 < rings.length; j++) {
    final lo = body[j], up = body[j + 1];
    final inside = Vector3(0, (rings[j].y + rings[j + 1].y) / 2, 0);
    for (var k = 0; k < n; k++) {
      if (l.open && k == front) continue;
      final k1 = (k + 1) % n;
      if (within([lo[k], lo[k1], up[k], up[k1]], inSleeve)) continue;
      final a0 = _around(k) * 2, a1 = _around(k1) * 2;
      final v0 = v(rings[j].y), v1 = v(rings[j + 1].y);
      clear.polyFacing(
        [lo[k1], lo[k], up[k], up[k1]],
        [
          _bodyTex.at(a1, v0),
          _bodyTex.at(a0, v0),
          _bodyTex.at(a0, v1),
          _bodyTex.at(a1, v1),
        ],
        inside,
      );
    }
  }

  // A band of ribbed binding round the shell from [y0] up to [y1].
  void band(double y0, double y1) {
    final lo = torsoOutlineAt(rings, y0), hi = torsoOutlineAt(rings, y1);
    if (lo == null || hi == null) return;
    final a = [
      for (final p in points(lo, 0.007)) trim.vert(p, torsoWeight(s, y0)),
    ];
    final c = [
      for (final p in points(hi, 0.007)) trim.vert(p, torsoWeight(s, y1)),
    ];
    final inside = Vector3(0, (y0 + y1) / 2, 0);
    for (var k = 0; k < n; k++) {
      if (l.open && k == front) continue;
      final k1 = (k + 1) % n;
      trim.polyFacing(
        [a[k1], a[k], c[k], c[k1]],
        [
          _trimTex.at(1, _ribV1),
          _trimTex.at(0, _ribV1),
          _trimTex.at(0, _ribV0),
          _trimTex.at(1, _ribV0),
        ],
        inside,
      );
    }
  }

  final hemTop = bottom + 0.05 * u;
  // (A collar a few centimetres tall at least: on a small neck the two
  // top rings are close, and a thin band is lost.)
  final collarFrom = math.max(top - 0.06 * u, rings[rings.length - 3].y);
  band(bottom, hemTop);
  band(collarFrom, top);

  // The zip: its tapes and teeth, in strips that follow the front.
  final half = 0.048 * u;
  void strip(
    (double, double) Function(double edge) across,
    double out, {
    bool pull = false,
  }) {
    final at = <(double, TorsoRing)>[for (final r in rings) (r.y, r)];
    final verts = <List<int>>[];
    for (final (y, r) in at) {
      final edge = points(r)[front];
      final z = edge.z + out;
      final w = torsoWeight(s, y);
      final (x0, x1) = across(edge.x);
      verts.add([
        trim.vert(Vector3(x0, y, z), w),
        trim.vert(Vector3(x1, y, z), w),
      ]);
    }
    for (var j = 0; j + 1 < verts.length; j++) {
      final lo = verts[j], up = verts[j + 1];
      // (The teeth repeat every few centimetres.)
      final rows = ((at[j + 1].$1 - at[j].$1) / (0.11 * u)).clamp(0.4, 1.0);
      final v1 = _zipV0 + (_zipV1 - _zipV0) * rows;
      trim.polyFacing(
        [lo[0], lo[1], up[1], up[0]],
        [
          _trimTex.at(0, v1),
          _trimTex.at(1, v1),
          _trimTex.at(1, _zipV0),
          _trimTex.at(0, _zipV0),
        ],
        Vector3(0, (at[j].$1 + at[j + 1].$1) / 2, 0),
      );
    }
    if (!pull) return;
    // The pull: a tab hanging from the slider, under the collar.
    final r = rings[rings.length - 2];
    final z = points(r)[front].z + out + 0.006;
    final w = torsoWeight(s, r.y);
    const c = 0.0;
    final pw = half * 0.62;
    final y1 = r.y - 0.012 * u, y0 = y1 - 0.085 * u;
    trim.polyFacing(
      [
        trim.vert(Vector3(c - pw, y0, z), w),
        trim.vert(Vector3(c + pw, y0, z), w),
        trim.vert(Vector3(c + pw * 0.6, y1, z), w),
        trim.vert(Vector3(c - pw * 0.6, y1, z), w),
      ],
      [for (var q = 0; q < 4; q++) _trimTex.at(0.5, _pullV)],
      Vector3(0, r.y, 0),
    );
  }

  if (l.open) {
    // Half the zip down each front edge.
    for (final side in [1.0, -1.0]) {
      strip((edge) => (side * (edge - half * 1.3), side * edge), 0.003);
    }
  } else {
    strip((_) => (-half, half), 0.006, pull: true);
  }

  // The sleeves: plastic to the gather, then the ribbed cuff.
  if (arm.length < 3) return;
  for (final side in [1.0, -1.0]) {
    final plastic = arm.sublist(0, arm.length - 1);
    final sleeve = [for (final r in plastic) armRing(clear, s, r, side)];
    final m = sleeve.first.length;
    clear.tube(
      sleeve,
      _sleeveTex,
      [for (final r in plastic) _sleeveV(r.t)],
      skip: (j, k) => within([
        sleeve[j][k],
        sleeve[j][(k + 1) % m],
        sleeve[j + 1][k],
        sleeve[j + 1][(k + 1) % m],
      ], inBody),
    );
    final cuff = arm.sublist(arm.length - 2);
    trim.tube(
      [
        for (final r in cuff)
          armRing(
            trim,
            s,
            LimbRing(r.t, r.rx + 0.003, rz: r.rz + 0.003, z: r.z, x: r.x),
            side,
          ),
      ],
      _trimTex,
      [_ribV0, _ribV1],
    );
  }
}

/// The plastic's picture: white where it is clear (it is drawn in its
/// tint), its welded seams in the trim's colour, and faint creases.
void _shell(Painter p, FacetSpec s) {
  final l = s.clearLayer;
  if (l == null || l.torso.length < 6) return;
  final c = s.palette;
  p.region(Tex.outer);
  final h = p.h;
  final rings = l.torso;
  final top = rings.last.y, bottom = rings.first.y;
  double row(double y) => (top - y) / (top - bottom) * h;
  // Columns of the body's half: [a] round from the front (0..0.5).
  final bw = _bodyTex.w;
  double x(double a) => a * 2 * bw;
  final seam = mixColor(c.outer, _white, 0.12);
  const crease = 0xFFD9DEE8, deep = 0xFFC3CAD8;
  final hem = h, blouse = row(rings[1].y), chest = row(rings[2].y);
  final shoulder = row(rings[3].y), base = row(rings[4].y);

  p.rect(0, 0, bw, h, _white);
  // Creases: the vinyl buckles in stiff folds over the elastic, and
  // pulls across from the arms.
  for (final (a, len) in [(0.04, 5.0), (0.1, 7.0), (0.17, 5.0), (0.3, 7.5)]) {
    p.line(x(a), hem - 5.5 - len, x(a) + 0.8, hem - 6, crease);
  }
  for (final (a, len) in [(0.37, 5.5), (0.44, 7.0)]) {
    p.line(x(a), hem - 5.5 - len, x(a) - 0.8, hem - 6, crease);
  }
  p.line(x(0.2), chest + 1, x(0.13), chest + 6, crease);
  p.line(x(0.31), chest + 1, x(0.38), chest + 6, crease);
  p.line(x(0.05), chest - 2, x(0.11), chest + 2.5, crease);
  p.line(x(0.42), blouse - 9, x(0.47), blouse - 4, deep);
  // The yoke's seam over the chest and across the back, the side seam
  // under the arm, and where the collar is set in.
  final yoke = (chest + shoulder) / 2 + 1;
  p.rect(0, yoke, bw, yoke + 1, seam);
  p.rect(x(0.25) - 0.5, yoke, x(0.25) + 0.5, hem, seam);
  p.rect(0, base - 0.5, bw, base + 0.5, seam);
  // A welt pocket on the slant, with its flap's seam above it.
  p.line(x(0.085), blouse - 7.5, x(0.15), blouse - 1.5, seam, width: 1.2);
  p.line(x(0.085), blouse - 9.5, x(0.17), blouse - 2.5, deep);
  // The channel the elastic runs in, above the binding.
  final channel = row(bottom + 0.085 * (s.neckY - s.hipsY));
  p.rect(0, channel - 0.5, bw, channel + 0.5, seam);

  // The sleeve: set in at the shoulder, a seam down its length, creases
  // at the elbow and gathers into the cuff.
  final sx = _bodyTex.w, sw = _sleeveTex.w;
  double sr(double t) => _sleeveV(t) * h;
  p.rect(sx, 0, sx + sw, h, _white);
  final elbow = sr(1);
  p.line(sx + 1, elbow - 2, sx + 4.5, elbow - 0.5, crease);
  p.line(sx + 3, elbow + 1.5, sx + 6.5, elbow + 0.5, deep);
  p.line(sx + 0.5, elbow + 4, sx + 3, elbow + 5, crease);
  for (final dx in [1.0, 3.5, 6.0]) {
    p.line(sx + dx, sr(_cuff) - 5, sx + dx + 0.5, sr(_cuff) - 0.5, crease);
  }
  p.rect(sx, sr(0.12) - 0.5, sx + sw, sr(0.12) + 0.5, seam);
  p.rect(sx + sw - 1, sr(0.12), sx + sw, h, seam);
  p.rect(sx, sr(_cuff) - 0.6, sx + sw, sr(_cuff) + 0.4, seam);

  // The trim: ribbed binding, the zip between its tapes, the pull.
  final tx = sx + sw, tw = _trimTex.w;
  final rib = mixColor(c.outerShade, c.line, 0.25);
  p.rect(tx, 0, tx + tw, h, c.outer);
  for (var k = 0.0; k < tw; k += 2) {
    p.rect(tx + k + 1, 0, tx + k + 2, h * 0.47, rib);
  }
  p.rect(tx, 0, tx + tw, 1, mixColor(c.outer, _white, 0.35));
  final z0 = h * 0.47, z1 = h * 0.89;
  final teeth = mixColor(c.trim, _white, 0.45);
  p.rect(tx + 1, z0, tx + tw - 1, z1, c.trimShade);
  for (var y = z0; y < z1; y += 2) {
    p.rect(tx + 1, y, tx + tw - 1, y + 1, teeth);
  }
  p.rect(tx, z1, tx + tw, h, c.trim);
}

/// Worn as the top itself, what is on under the plastic: a plain fitted
/// vest, bare arms.
TopFit _fit(BodyForm f) {
  final b = f.base, u = f.unit;
  final sh = f.shoulders;
  return (
    torso: [
      f.ring(b.hipsY - 0.02 * u, ease: 1.13, add: 0.006),
      f.ring(f.y(2), ease: 1.08, add: 0.005),
      f.ring(f.y(3), ease: 1.1, add: 0.006),
      f.ring(f.y(_armhole), ease: 1.08, add: 0.005),
      TorsoRing(
        b.shoulderY - 0.012 * u,
        sh.w * 1.03,
        sh.front * 1.08,
        sh.back * 1.08,
      ),
      TorsoRing(
        b.neckY + 0.035 * u,
        b.neckR * 1.8,
        b.neckR * 1.7,
        b.neckR * 1.65,
      ),
    ],
    arm: [
      LimbRing(-0.1, f.upperArmR * 0.72, x: -0.05 * u),
      LimbRing(0.12, f.upperArmR * 1.06),
      ...bareArm(f, 0.3),
    ],
  );
}

/// Where the vest's armholes come down to (see [BodyForm.y]).
const _armhole = 3.42;

void _torso(Painter p, FacetSpec s) {
  final c = s.palette;
  p.region(Tex.torso);
  final w = p.w, h = p.h;
  final top = s.torso.last.y, bottom = s.torso.first.y;
  double row(double y) => (top - y) / (top - bottom) * h;
  const tf = Tex.torsoFront;
  final fx = tf * w, bx = ((tf + 0.5) % 1) * w;
  var hemY = s.hipsY;
  for (var i = 1; i < s.torso.length; i++) {
    if ((s.torso[i].y - s.torso[i - 1].y).abs() < 0.012) hemY = s.torso[i].y;
  }
  final hem = row(hemY);
  final arm = row(s.chestY + (_armhole - 3) * (s.shoulderY - s.chestY));
  paintSeatOf(p, s, hem + 1.8);
  final shade = shadeColor(c.under, 0.78);
  final light = mixColor(c.under, _white, 0.4);
  p.rect(0, 0, w, hem, c.under);
  // Fine ribs.
  for (var x = 0.5; x < w; x += 2) {
    p.rect(x, 0, x + 0.6, hem, shade, opacity: 0.35);
  }
  paintSideShade(p, tf, 0, hem, shade);
  p.rect(0, hem - 1.2, w, hem, shade);
  p.rect(0, hem, w, hem + 1.8, mixColor(shade, c.line, 0.6));
  // Armholes and the neck: bare skin, bound in the vest's own cloth.
  void hole(double cx, double rx, double ry) {
    paintWrapped(p, (o) {
      p.ellipse(o + cx, 0, rx + 1.4, ry + 1.4, light);
      p.ellipse(o + cx, 0, rx + 0.4, ry + 0.4, shade);
      p.ellipse(o + cx, 0, rx, ry, c.skin);
    });
  }

  for (final d in [-1.0, 1.0]) {
    hole(fx + d * w / 4, 4.6, arm);
  }
  hole(fx, 5, 6.4);
  hole(bx, 4.6, 3.4);
  paintWrapped(p, (o) {
    for (final d in [-1.0, 1.0]) {
      final sx = o + fx + d * w / 4;
      p.ellipse(sx, arm * 0.62, 2.6, arm * 0.3, c.skinShade, opacity: 0.6);
    }
    p.ellipse(o + fx, 5.6, 3.4, 1, c.skinShade, opacity: 0.6);
  });
  paintCast(p, 0, 1.6, c.skinShade, max: 0.6);
}

void _arm(Painter p, FacetSpec s) {
  p.region(Tex.arm);
  paintArmSkin(p, s, 0);
  p.rect(0, 0, p.w, 2.2, mixColor(s.palette.skin, _white, 0.35), opacity: 0.5);
}

const jacketClearVinyl = TopPart(
  id: 'jacket_clear_vinyl',
  label: 'Clear vinyl jacket',
  fit: _fit,
  paintTorso: _torso,
  paintArm: _arm,
  paintShell: _shell,
  clearFit: _cut,
  buildClear: _build,
  channels: [ColorChannel.outer, ColorChannel.trim, ColorChannel.under],
  // (As the top: its vest and bare arms, and the plastic over them.)
  triangles: 540,
  colorways: [
    Colorway('White binding, cobalt zip', {
      ColorChannel.outer: 0xFFF4F6FA,
      ColorChannel.trim: 0xFF2F5FC4,
      ColorChannel.under: 0xFF1B2A5A,
    }),
    Colorway('Bubblegum and lime', {
      ColorChannel.outer: 0xFFFF4FA0,
      ColorChannel.trim: 0xFFB6F23C,
      ColorChannel.under: 0xFFF8F6EE,
    }),
    Colorway('Tangerine and teal', {
      ColorChannel.outer: 0xFFFF8A1F,
      ColorChannel.trim: 0xFF12B5A6,
      ColorChannel.under: 0xFF1A1C24,
    }),
    Colorway('Blackout and silver', {
      ColorChannel.outer: 0xFF1A1C24,
      ColorChannel.trim: 0xFFD8DCE4,
      ColorChannel.under: 0xFFD23B2E,
    }),
  ],
);
