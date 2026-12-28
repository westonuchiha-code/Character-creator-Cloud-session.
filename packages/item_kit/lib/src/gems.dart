/// Builds a gem: a cut (round brilliant, step-cut emerald, princess,
/// pear, marquise, oval, heart, trillion, a smooth cabochon) swept from
/// its girdle outline through its pavilion and crown rings, or a raw
/// crystal cluster on a rock; an inner glowing core; and a setting
/// (prongs or a bezel cup) that rings and amulets can reuse. Built point
/// down: the setting's foot (or the culet) at Y = 0, the table up.
library;

import 'dart:math' as math;

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';

import 'design.dart';
import 'geometry.dart';
import 'keys.dart' show heartR, polyR;
import 'kit_build.dart';
import 'model.dart';
import 'paint.dart';
import 'registry.dart';
import 'sweep.dart';

/// One ring of a cut: its scale, height (by girdle radius) and whether
/// it sits half a step round (a brilliant's star facets).
typedef CutRing = (double s, double z, bool half);

/// A cut: its girdle outline (unit) and points round, its rings from the
/// culet up, the girdle's bottom and top, and its prongs' angles.
class Cut {
  Cut(this.r, this.angles, this.rings, this.prongs);
  final double Function(double) r;
  final List<double> angles;
  final List<CutRing> rings;
  final List<double> prongs;

  double get girdleLo => rings.firstWhere((c) => c.$1 >= 0.999).$2;
  double get girdleHi => rings.lastWhere((c) => c.$1 >= 0.999).$2;
  double get top => rings.last.$2;

  /// The crown's height at scale [s] (by girdle radius).
  double crownZ(double s) {
    final up = [
      for (final c in rings)
        if (c.$2 >= girdleHi - 1e-9) c,
    ];
    for (var i = 0; i + 1 < up.length; i++) {
      final (s0, z0, _) = up[i];
      final (s1, z1, _) = up[i + 1];
      if (s <= s0 + 1e-9 && s >= s1 - 1e-9) {
        return z0 + (z1 - z0) * (s0 - s) / math.max(1e-9, s0 - s1);
      }
    }
    return top;
  }
}

const List<CutRing> _brilliant = [
  (0, 0, false), (0.52, 0.43, true), (1, 0.86, false), (1, 0.93, false), //
  (0.8, 1.1, true), (0.56, 1.27, false), (0, 1.27, false),
];
const List<CutRing> _step = [
  (0, 0, false), (0.4, 0.3, false), (0.72, 0.6, false), (1, 0.86, false), //
  (1, 0.93, false), (0.86, 1.08, false), (0.66, 1.25, false), (0, 1.25, false),
];
const List<CutRing> _dome = [
  (0, 0, false), (1, 0, false), (1, 0.12, false), (0.94, 0.45, false), //
  (0.78, 0.72, false),
  (0.52, 0.9, false),
  (0.24, 0.99, false),
  (0, 1.02, false),
];

double _deg(double d) => d * math.pi / 180;

Cut cutOf(String id) {
  switch (id) {
    case 'oval':
      double f(double t) =>
          1 /
          math.sqrt(math.pow(math.cos(t), 2) + math.pow(math.sin(t) / 0.72, 2));
      return Cut(f, evenAngles(16), _brilliant, [
        _deg(45),
        _deg(135),
        _deg(225),
        _deg(315),
      ]);
    case 'pear':
      double f(double t) =>
          (0.78 + 0.42 * math.pow(math.max(0, math.cos(t)), 2.5)) / 1.2;
      return Cut(f, evenAngles(16), _brilliant, [0, _deg(140), _deg(220)]);
    case 'marquise':
      const rho = 1.184, dd = 0.634;
      double f(double t) =>
          -dd * math.sin(t).abs() +
          math.sqrt(rho * rho - dd * dd * math.cos(t) * math.cos(t));
      return Cut(f, evenAngles(16), _brilliant, [
        0,
        _deg(90),
        math.pi,
        _deg(270),
      ]);
    case 'heart':
      return Cut(heartR, evenAngles(20, phase: -math.pi / 2), _brilliant, [
        -math.pi / 2,
        _deg(35),
        _deg(145),
      ]);
    case 'trillion':
      final tri = polyR([
        for (var k = 0; k < 3; k++)
          (
            math.cos(math.pi / 2 + k * 2 * math.pi / 3),
            math.sin(math.pi / 2 + k * 2 * math.pi / 3),
          ),
      ]);
      double f(double t) => 0.72 * tri(t) + 0.28;
      return Cut(f, evenAngles(12, phase: math.pi / 2), _brilliant, [
        math.pi / 2,
        _deg(210),
        _deg(330),
      ]);
    case 'princess':
      double f(double t) =>
          0.7071 / math.max(math.cos(t).abs(), math.sin(t).abs());
      return Cut(f, evenAngles(8, phase: math.pi / 4), _brilliant, [
        _deg(45),
        _deg(135),
        _deg(225),
        _deg(315),
      ]);
    case 'emerald':
      const pts = [
        (1.0, 0.42), (0.78, 0.66), (-0.78, 0.66), (-1.0, 0.42), //
        (-1.0, -0.42), (-0.78, -0.66), (0.78, -0.66), (1.0, -0.42),
      ];
      final f = polyR(pts);
      final a = withAngles(evenAngles(4), [
        for (final (x, y) in pts) math.atan2(y, x),
      ]);
      final corner = math.atan2(0.54, 0.89);
      return Cut(f, a, _step, [
        corner,
        math.pi - corner,
        math.pi + corner,
        -corner,
      ]);
    case 'cabochon':
      double f(double t) =>
          1 /
          math.sqrt(math.pow(math.cos(t), 2) + math.pow(math.sin(t) / 0.8, 2));
      return Cut(f, evenAngles(20), _dome, [0, _deg(90), math.pi, _deg(270)]);
    default:
      return Cut((_) => 1.0, evenAngles(16), _brilliant, [
        for (var k = 0; k < 6; k++) k * math.pi / 3,
      ]);
  }
}

/// [d] (a gem) as a model.
ItemModel buildGem(GameItemDesign d, FacetLook look) {
  final parts = Parts();
  final size = ItemKit.slider('gemSize')!.valueIn(d);
  final rr = 0.006 * (1 + 0.45 * size);
  final cutId = ItemKit.slot('cut')!.valueIn(d);
  final setting = ItemKit.slot('setting')!.valueIn(d);
  final glow = ItemKit.slot('gemGlow')!.valueIn(d) == 'on';
  final clarity = ItemKit.slot('gemClarity')!.valueIn(d);
  final gemF = parts.of('gem', Surf.liquid);
  const gp = 0.00035;
  var lift = 0.0;
  double hold, top;
  double volume;
  var sizeMm = 2 * rr * 1000;

  if (cutId == 'cluster') {
    final res = _cluster(parts, gemF, rr, glow);
    hold = res.$1;
    top = res.$2;
    volume = res.$3;
  } else {
    final cut = cutOf(cutId);
    lift = switch (setting) {
      'prong' => 0.3 * rr + gp,
      'bezel' => 0.22 * rr,
      _ => 0.0,
    };
    final n = cut.angles.length;
    final half = math.pi / n;
    Loop loopAt(double s, bool off) => polar([
      for (final a in cut.angles) a + (off ? half : 0),
    ], (t) => cut.r(t) * s * rr);
    final rings = [
      for (final (s, z, off) in cut.rings)
        Ring(s == 0 ? apex(n) : loopAt(s, off), z * rr),
    ];
    gemF.transform = (q) => Vector3(q.x, q.z + lift, -q.y);
    final girdleTop = cut.girdleHi * rr, girdleLo = cut.girdleLo * rr;
    sweep(
      gemF,
      rings,
      (seg, k) {
        final z = (rings[seg].z + rings[seg + 1].z) / 2;
        final crown = z > girdleTop;
        final t =
            seg == rings.length - 2 &&
                cut.rings.last.$1 == 0 &&
                cutId != 'cabochon'
            ? KAtlas.gemTable
            : crown
            ? ((k + seg).isEven ? KAtlas.gemLight : KAtlas.gemMid)
            : z < girdleLo
            ? ((k + seg).isEven ? KAtlas.gemMid : KAtlas.gemDark)
            : KAtlas.gemMid;
        return flat(t);
      },
      split: cutId != 'cabochon',
      lamp: glow,
    );
    volume = gemF.volume;
    final xs = [for (final a in cut.angles) cut.r(a) * math.cos(a)];
    sizeMm = (xs.reduce(math.max) - xs.reduce(math.min)) * rr * 1000;
    if (glow) {
      final core = parts.of('core', Surf.solid);
      final zc = cut.top * rr / 2;
      core.transform = (q) => Vector3(q.x, q.z + lift, -q.y);
      sweep(
        core,
        [
          for (final ring in rings)
            Ring(scaled(ring.pts, 0.42), zc + (ring.z - zc) * 0.42),
        ],
        (_, _) => flat(KAtlas.gemCore),
        lamp: true,
      );
    }
    if (setting == 'prong') _prongs(parts, cut, rr, lift, gp);
    if (setting == 'bezel') _bezel(parts, cut, rr, lift, gp, loopAt);
    hold = lift + cut.top * rr / 2;
    top = lift + cut.top * rr;
  }

  final pieces = parts.pieces();
  final (lo, hi) = piecesBounds(pieces);
  final carats = volume * 1e6 * 3.52 / 0.2;
  final info = ItemInfo(
    family: 'gem',
    material: clarity,
    clarity: clarity,
    glow: glow,
    hold: Vector3(0, hold, 0),
    holdRadius: rr,
    bounds: (lo, hi),
    points: {'mount': Vector3.zero(), 'table': Vector3(0, top, 0)},
    game: {
      'cut': cutId,
      'carats': (carats * 100).round() / 100,
      'sizeMm': (sizeMm * 10).round() / 10,
      'color':
          '#${(ItemKit.channel('gem')!.valueIn(d) & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}',
      'clarity': clarity,
      'glow': glow,
      'setting': setting,
      'settingMetal': setting == 'none'
          ? null
          : ItemKit.slot('setFinish')!.valueIn(d),
    },
  );
  return assemble(
    d: d,
    look: look,
    pieces: pieces,
    page: premultiplied(paintGemPage(d, look.textureScale)),
    info: info,
    shots: () {
      // (From higher up than other items: a cut shows by its outline.)
      final s = shotsOf(
        lo,
        hi,
        lo,
        hi,
        detail: (Vector3(0, hold, 0), rr * 3.4),
        end: (Vector3(0, top, 0), rr * 3),
      );
      final mid = (lo + hi) / 2;
      final big = math.max(hi.y - lo.y, math.max(hi.x - lo.x, hi.z - lo.z));
      s['item'] = ItemShot(mid, big * 1.2, -0.62, 0.5);
      s['full'] = ItemShot(mid, big * 1.25, -0.62, 0.5);
      return s;
    }(),
    clarity: clarity,
  );
}

void _prongs(Parts parts, Cut cut, double rr, double lift, double gp) {
  final f = parts.of('setting', Surf.solid);
  f.transform = (q) => Vector3(q.x, q.z, -q.y);
  final hc = lift - gp, cupR = 0.42 * rr;
  final a = evenAngles(12);
  Loop c(double s) => polar(a, (_) => s);
  sweep(f, [
    Ring(apex(12), 0),
    Ring(c(cupR * 0.8), 0),
    Ring(c(cupR), hc * 0.3),
    Ring(c(cupR), hc),
    Ring(apex(12), hc),
  ], (seg, _) => flat(seg == 3 ? KAtlas.setMetal : KAtlas.setDark));
  final pr = 0.00048 * rr / 0.006;
  final zgb = lift + cut.girdleLo * rr, zgt = lift + cut.girdleHi * rr;
  for (final th in cut.prongs) {
    var rg = 0.0;
    for (var i = -3; i <= 3; i++) {
      rg = math.max(rg, cut.r(th + i * 0.06));
    }
    rg *= rr;
    final dx = math.cos(th), dy = math.sin(th);
    Vector3 p(double r, double z) => Vector3(dx * r, dy * r, z);
    final out = rg + pr + gp;
    final path = [
      p(cupR * 0.72, hc),
      p(out, zgb),
      p(out, zgt + pr + gp),
      p(rg * 0.95, lift + cut.crownZ(0.95) * rr + pr + gp * 1.5),
      p(rg * 0.86, lift + cut.crownZ(0.86) * rr + pr + gp * 1.5),
    ];
    f.tube(
      path,
      pr * 2,
      flat(KAtlas.setMetal),
      sides: 4,
      plane: Vector3(-dy, dx, 0),
    );
  }
}

void _bezel(
  Parts parts,
  Cut cut,
  double rr,
  double lift,
  double gp,
  Loop Function(double, bool) loopAt,
) {
  final f = parts.of('setting', Surf.solid);
  f.transform = (q) => Vector3(q.x, q.z, -q.y);
  final n = cut.angles.length;
  var fmin = 9.0;
  for (final a in cut.angles) {
    fmin = math.min(fmin, cut.r(a));
  }
  final delta = (gp + 0.0002) / (rr * fmin);
  final wall = 0.0006 / (rr * fmin);
  final kOff = 1 / math.cos(math.pi / n) * 1.04;
  final zgb = cut.girdleLo * rr, zgt = cut.girdleHi * rr;
  final lipTop = lift + zgt + 0.06 * rr;
  final inner = <Ring>[];
  for (final (s, z, off) in cut.rings) {
    if (z * rr > zgb + 1e-9) break;
    if (s == 0) continue;
    final zz = z == 0 ? lift - gp : lift + z * rr;
    inner.add(Ring(loopAt(s * (off ? kOff : 1) + delta, false), zz));
  }
  final rings = <Ring>[
    Ring(apex(n), 0),
    Ring(loopAt(0.55, false), 0),
    Ring(loopAt(1 + delta + wall, false), lift + zgb),
    Ring(loopAt(1 + delta + wall, false), lipTop),
    Ring(loopAt(1 + delta, false), lipTop),
    Ring(loopAt(1 + delta, false), lift + zgt),
    ...inner.reversed,
    if (cut.rings[1].$1 != 0 && cut.rings[1].$2 == 0)
      Ring(loopAt(1 + delta, false), lift - gp)
    else
      Ring(loopAt(delta, false), lift - gp),
    Ring(apex(n), lift - gp),
  ];
  // (Drop a repeated ring where the pavilion list already ends at the floor.)
  final clean = <Ring>[];
  for (final r in rings) {
    if (clean.isNotEmpty &&
        (clean.last.z - r.z).abs() < 1e-9 &&
        (clean.last.size - r.size).abs() < 1e-9) {
      continue;
    }
    clean.add(r);
  }
  sweep(
    f,
    clean,
    (seg, _) => flat(seg.isEven ? KAtlas.setMetal : KAtlas.setDark),
  );
}

/// A raw crystal cluster on a rock: returns (hold height, top, volume).
(double, double, double) _cluster(
  Parts parts,
  Facets gemF,
  double rr,
  bool glow,
) {
  final rock = parts.of('rock', Surf.solid);
  rock.transform = (q) => Vector3(q.x, q.z, -q.y);
  final a = evenAngles(10);
  final lump = [for (var k = 0; k < 10; k++) 1 + 0.15 * math.sin(k * 2.7 + 1)];
  Loop l(double s) => [
    for (final (k, t) in a.indexed)
      (
        math.cos(t) * s * 1.1 * rr * lump[k],
        math.sin(t) * s * 1.1 * rr * lump[k],
      ),
  ];
  final zt = 0.38 * rr;
  sweep(
    rock,
    [
      Ring(apex(10), 0),
      Ring(l(0.95), 0),
      Ring(l(1), 0.12 * rr),
      Ring(l(0.9), 0.3 * rr),
      Ring(l(0.8), zt),
      Ring(apex(10), zt),
    ],
    (seg, k) => flat((seg + k).isEven ? KAtlas.rock : KAtlas.rockDark),
    split: true,
  );
  gemF.transform = (q) => Vector3(q.x, q.z, -q.y);
  final crystals = <(double, double, double, double, double, double)>[
    (0, 0, 0.26, 1.9, 0, 0),
    for (final (i, deg) in [20.0, 100.0, 170.0, 245.0, 310.0].indexed)
      () {
        final t = _deg(deg);
        final h = [1.25, 0.9, 1.1, 0.8, 1.0][i];
        return (
          math.cos(t) * 0.47,
          math.sin(t) * 0.47,
          0.15,
          h,
          math.cos(t) * 0.32,
          math.sin(t) * 0.32,
        );
      }(),
  ];
  var top = 0.0;
  for (final (x, y, rc, h, tx, ty) in crystals) {
    final hex = evenAngles(6, phase: x * 3 + y);
    Loop at(double s, double z) => polar(
      hex,
      (_) => rc * rr * s,
    ).map((p) => (p.$1 + (x + tx * z) * rr, p.$2 + (y + ty * z) * rr)).toList();
    sweep(
      gemF,
      [
        Ring(at(0, 0), zt),
        Ring(at(1, 0), zt),
        Ring(at(1, h * 0.75), zt + h * 0.75 * rr),
        Ring(at(0, h), zt + h * rr),
      ],
      (seg, k) => flat(
        seg == 2
            ? KAtlas.gemLight
            : (k.isEven ? KAtlas.gemMid : KAtlas.gemDark),
      ),
      split: true,
      lamp: glow,
    );
    top = math.max(top, zt + h * rr);
  }
  return (zt + 0.6 * rr, top, gemF.volume);
}
