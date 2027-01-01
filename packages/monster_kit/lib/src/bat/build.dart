/// Builds a bat: faceted pieces in the characters' style (each face flat,
/// the light baked in, detail painted), one rigid piece a bone (body,
/// head, jaw, ears, each wing bone, legs, tail), and the membranes
/// stretched between them as skinned sheets: each corner follows the
/// bones round it, so they stay stretched between the fingers, the arm,
/// the body and the legs as the wings beat and fold.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart' show FacetLook, TexRect;
import 'package:engine3d/engine3d.dart';

import '../design.dart';
import '../mesher.dart';
import '../model.dart';
import 'moves.dart';
import 'paint.dart';
import 'rig.dart';
import 'spec.dart';

/// A point on a path along bones, and the joints it follows.
typedef Weighed = (Vector3, Map<String, double>);

/// A path through [points], each with its weights; [at] it by share of
/// its length (a weight change at one place is a zero-length step).
class _Path {
  _Path(this.points);
  final List<Weighed> points;

  late final List<double> _lens = () {
    final out = <double>[0];
    for (var i = 1; i < points.length; i++) {
      out.add(out.last + (points[i].$1 - points[i - 1].$1).length);
    }
    return out;
  }();

  Weighed at(double t) {
    final total = _lens.last;
    if (total < 1e-12) return points.last;
    final d = t.clamp(0.0, 1.0) * total;
    for (var i = 1; i < points.length; i++) {
      if (d <= _lens[i] + 1e-12 && _lens[i] - _lens[i - 1] > 1e-12) {
        final f = ((d - _lens[i - 1]) / (_lens[i] - _lens[i - 1])).clamp(
          0.0,
          1.0,
        );
        return (
          points[i - 1].$1 + (points[i].$1 - points[i - 1].$1) * f,
          _blend(points[i - 1].$2, points[i].$2, f),
        );
      }
    }
    return points.last;
  }
}

Map<String, double> _blend(
  Map<String, double> a,
  Map<String, double> b,
  double f,
) {
  final out = <String, double>{};
  a.forEach((k, v) => out[k] = (out[k] ?? 0) + v * (1 - f));
  b.forEach((k, v) => out[k] = (out[k] ?? 0) + v * f);
  return out;
}

Map<String, double> _sum(List<(double, Map<String, double>)> terms) {
  final out = <String, double>{};
  for (final (k, m) in terms) {
    m.forEach((j, w) => out[j] = (out[j] ?? 0) + w * k);
  }
  // (Coons' corners can leave a little below zero: none follows a joint
  // backwards.)
  out.removeWhere((_, w) => w <= 1e-6);
  final total = out.values.fold(0.0, (a, b) => a + b);
  if (total > 0) out.updateAll((_, w) => w / total);
  return out;
}

/// A membrane stretched over the four edges (Coons' patch: each edge is
/// followed exactly, the inside blends them): [c0] and [c1] along u
/// (v = 0 and 1), [d0] and [d1] along v (u = 0 and 1). Both its faces are
/// built. [tex] maps (u, v) into the membrane's texels ([BatTex.membrane]:
/// out toward the tips, across to the trailing edge). [holes] cells near
/// the trailing edge are torn out (a ragged wing).
void _membrane(
  Mesher m, {
  required Weighed Function(double u) c0,
  required Weighed Function(double u) c1,
  required Weighed Function(double v) d0,
  required Weighed Function(double v) d1,
  required int nu,
  required int nv,
  required (double, double) Function(double u, double v) tex,
  Vector3? lift,
  double camber = 0,
  bool Function(int i, int j)? hole,
  Vector3 Function(double u, double v)? nudge,
  bool oneSide = false,
}) {
  final p00 = c0(0), p10 = c0(1), p01 = c1(0), p11 = c1(1);
  final grid = <List<Weighed>>[];
  for (var i = 0; i <= nu; i++) {
    final u = i / nu;
    final row = <Weighed>[];
    final a0 = c0(u), a1 = c1(u);
    for (var j = 0; j <= nv; j++) {
      final v = j / nv;
      final b0 = d0(v), b1 = d1(v);
      final p =
          a0.$1 * (1 - v) +
          a1.$1 * v +
          b0.$1 * (1 - u) +
          b1.$1 * u -
          (p00.$1 * ((1 - u) * (1 - v)) +
              p10.$1 * (u * (1 - v)) +
              p01.$1 * ((1 - u) * v) +
              p11.$1 * (u * v));
      if (lift != null && camber != 0) {
        p.add(lift * (camber * math.sin(math.pi * u) * math.sin(math.pi * v)));
      }
      if (nudge != null) p.add(nudge(u, v));
      final w = _sum([
        (1 - v, a0.$2),
        (v, a1.$2),
        (1 - u, b0.$2),
        (u, b1.$2),
        (-(1 - u) * (1 - v), p00.$2),
        (-u * (1 - v), p10.$2),
        (-(1 - u) * v, p01.$2),
        (-u * v, p11.$2),
      ]);
      row.add((p, w));
    }
    grid.add(row);
  }
  final r = BatTex.membrane;
  for (var i = 0; i < nu; i++) {
    for (var j = 0; j < nv; j++) {
      if (hole?.call(i, j) ?? false) continue;
      final q = [
        grid[i][j],
        grid[i + 1][j],
        grid[i + 1][j + 1],
        grid[i][j + 1],
      ];
      final pts = [for (final x in q) x.$1];
      final ws = [for (final x in q) x.$2];
      final uv = [
        for (final (a, b) in [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)])
          () {
            final (tu, tv) = tex(a / nu, b / nv);
            return r.at(tu.clamp(0.0, 1.0), tv.clamp(0.0, 1.0));
          }(),
      ];
      final n = (pts[2] - pts[0]).cross(pts[3] - pts[1]);
      if (n.length < 1e-14) {
        // (A corner gathered to a point: one triangle.)
        final n2 = (pts[1] - pts[0]).cross(pts[2] - pts[0]);
        if (n2.length < 1e-14) continue;
        n.setFrom(n2);
      }
      n.normalize();
      final mid = (pts[0] + pts[1] + pts[2] + pts[3]) / 4;
      final eps = 1e-3;
      m.face(pts, uv, inside: mid - n * eps, weights: ws);
      // (Sheer wings' surface draws both sides itself: a twin in the same
      // place would flicker over it.)
      if (!oneSide) m.face(pts, uv, inside: mid + n * eps, weights: ws);
    }
  }
}

/// A flat plate through [outline] (a convex outline, world), [thick]
/// deep along -[front], both faces built, sorted [sort] forward.
void _plate(
  Mesher m,
  List<Vector3> outline,
  Vector3 front,
  double thick,
  TexRect t,
  List<(double, double)> uv, {
  Vector3? sort,
}) {
  final back = [for (final p in outline) p - front * thick];
  final mid =
      outline.fold(Vector3.zero(), (a, b) => a + b) / outline.length.toDouble();
  final fuv = [for (final (a, b) in uv) t.at(a, b)];
  m.face(outline, fuv, inside: mid - front, sort: sort);
  m.face(back, fuv, inside: mid + front, sort: sort);
  // (Its rim, so it has some edge from the side.)
  for (var i = 0; i < outline.length; i++) {
    final j = (i + 1) % outline.length;
    m.face(
      [outline[i], outline[j], back[j], back[i]],
      [fuv[i], fuv[j], fuv[j], fuv[i]],
      inside: mid - front * (thick / 2),
      sort: sort,
    );
  }
}

/// [d] as plain data (pure: run it with `runInBackground`).
MonsterModel buildBatModel(MonsterDesign d, FacetLook look) {
  final s = BatSpec(d);
  final rig = BatRig(s);
  final u = s.u, hu = s.hu;
  final body = rig.bodyRest;
  final pieces = <MonsterPiece>[];
  void piece(String name, String joint, Mesher m, {bool clear = false}) {
    if (m.triangles == 0) return;
    pieces.add(
      MonsterPiece(name, joint, m.build(), clear: clear, skin: m.skin()),
    );
  }

  Vector3 sideOf(Vector3 v, String side) =>
      side == 'L' ? v.clone() : BatRig.mirror(v);
  final up = Vector3(0, 1, 0), fwd = Vector3(0, 0, 1);

  // Fur tufts: (spikes along the surface, leaning back).
  final (tufts, tuftLen) = switch (s.fur) {
    'shaggy' => (26, 0.07),
    'woolly' => (40, 0.045),
    'ruff' => (10, 0.05),
    _ => (0, 0.0),
  };
  void furOn(
    Mesher m,
    Section sec,
    Vector3 at,
    int n,
    double len,
    double width,
    TexRect Function(double a) tex, {
    double sFrom = -0.7,
    double sTo = 0.7,
    double aMax = 2.2,
    int seed = 1,
  }) {
    for (var i = 0; i < n; i++) {
      final sv = sFrom + (sTo - sFrom) * ((i * 0.618 + 0.13 * seed) % 1.0);
      final a = (i.isEven ? 1 : -1) * aMax * ((i * 0.381 + 0.07 * seed) % 1.0);
      final p = sec.point(sv, a) + at;
      final n0 = sec.normal(sv, a);
      spikeAt(m, p, n0, Vector3(0, 0, -1), len, width, tex(a));
    }
  }

  TexRect furTex(double a) =>
      a.abs() > 2.0 ? BatTex.spikeBelly : BatTex.spikeFur;

  // The body (torso), its fur and ruff.
  final torso = Mesher(body);
  loftSection(
    torso,
    s.torso,
    body,
    const [-0.86, -0.55, -0.18, 0.2, 0.55, 0.86],
    10,
    BatTex.body,
  );
  if (tufts > 0 && s.fur != 'ruff') {
    furOn(
      torso,
      s.torso,
      body,
      tufts,
      tuftLen * u * s.bodyK,
      0.012 * u * s.bodyK,
      furTex,
    );
  }
  if (s.fur == 'ruff') {
    // A collar of long fur round the neck and shoulders, lying back.
    const n = 18;
    for (var i = 0; i < n; i++) {
      final a = -math.pi + 2 * math.pi * (i + 0.5) / n;
      final sv = 0.62 - 0.08 * (i % 2);
      final p = s.torso.point(sv, a) + body;
      final out = s.torso.normal(sv, a) + Vector3(0, 0, -0.6);
      spikeAt(
        torso,
        p,
        out,
        Vector3(0, 0, -1),
        (0.075 + 0.02 * (i % 3)) * u * s.bodyK,
        0.016 * u * s.bodyK,
        s.furLook == 'mantle' || s.furLook == 'frosted'
            ? BatTex.spikeAccent
            : BatTex.spikeFur,
      );
    }
    furOn(
      torso,
      s.torso,
      body,
      tufts,
      tuftLen * u * s.bodyK,
      0.012 * u * s.bodyK,
      furTex,
      sFrom: -0.6,
      sTo: 0.3,
    );
  }
  piece('body', 'body', torso);

  // The head: skull and snout, eyes, nose, upper teeth.
  final headAt = rig.bind['head']!;
  final hm = Mesher(headAt);
  loftSection(
    hm,
    s.head,
    body,
    const [-0.86, -0.56, -0.22, 0.12, 0.42, 0.68, 0.88],
    10,
    BatTex.head,
  );
  for (final (at, n, r) in s.eyes) {
    eyeDome(hm, at + body, n, r, BatTex.eye, sink: 0.3);
    eyeDome(
      hm,
      BatRig.mirror(at) + body,
      BatRig.mirror(n),
      r,
      BatTex.eye,
      sink: 0.3,
    );
  }
  if (s.fur == 'shaggy' || s.fur == 'woolly' || s.fur == 'ruff') {
    furOn(
      hm,
      s.head,
      body,
      s.fur == 'woolly' ? 12 : 8,
      0.22 * hu,
      0.05 * hu,
      (_) => BatTex.spikeFur,
      sFrom: -0.8,
      sTo: -0.1,
      aMax: 1.5,
      seed: 3,
    );
  }
  _nose(hm, s, body);
  for (final t in s.toothList.where((t) => !t.lower)) {
    tubeAlong(
      hm,
      [t.root + body, t.root + (t.tip - t.root) * 0.5 + body, t.tip + body],
      [t.radius, t.radius * 0.75, t.radius * 0.2],
      fwd,
      4,
      BatTex.tooth,
    );
  }
  if (s.earKind == 'joined') {
    // A band of skin joining the ears across the forehead.
    final e = s.ear;
    final l0 = e.at(0.08, -1) + body, l1 = e.at(0.32, -0.92) + body;
    final r0 = BatRig.mirror(e.at(0.08, -1)) + body,
        r1 = BatRig.mirror(e.at(0.32, -0.92)) + body;
    final mid0 = s.head.point(-0.3, 0) + body + Vector3(0, 0.02 * hu, 0);
    final mid1 = mid0 + Vector3(0, 0.12 * hu, 0.04 * hu);
    final t = BatTex.earOut;
    for (final (a, b, c, dd) in [(l0, l1, mid1, mid0), (mid0, mid1, r1, r0)]) {
      final n = (b - a).cross(dd - a)..normalize();
      final m0 = (a + b + c + dd) / 4;
      for (final sgn in const [1.0, -1.0]) {
        hm.face(
          [a, b, c, dd],
          [t.at(0, 0.8), t.at(0, 0.5), t.at(1, 0.5), t.at(1, 0.8)],
          inside: m0 - n * (sgn * 1e-3),
        );
      }
    }
  }
  piece('head', 'head', hm);

  // The jaw, and any teeth that stand up from it.
  final jawAt = rig.bind['jaw']!;
  final jm = Mesher(jawAt);
  loftSection(jm, s.jaw, body, const [-0.8, -0.3, 0.25, 0.75], 8, BatTex.jaw);
  for (final t in s.toothList.where((t) => t.lower)) {
    tubeAlong(
      jm,
      [t.root + body, t.root + (t.tip - t.root) * 0.5 + body, t.tip + body],
      [t.radius, t.radius * 0.75, t.radius * 0.2],
      fwd,
      4,
      BatTex.tooth,
    );
  }
  piece('jaw', 'jaw', jm);

  // Ears: a cupped sheet, its hollow painted inside, a tragus in front.
  for (final side in BatRig.sides) {
    final name = 'ear$side';
    final at = rig.bind[name]!;
    final em = Mesher(at);
    final e = s.ear;
    const cols = 4;
    final thick = 0.025 * hu;
    Vector3 p(int row, int col, {bool outside = false}) {
      final t = earRows[row], v = -1 + 2 * col / cols;
      var q = e.at(t, v);
      if (outside) q = q - e.front * thick;
      return sideOf(q, side) + body;
    }

    for (var r = 0; r + 1 < earRows.length; r++) {
      for (var c = 0; c < cols; c++) {
        final inPts = [p(r, c), p(r, c + 1), p(r + 1, c + 1), p(r + 1, c)];
        final outPts = [
          p(r, c, outside: true),
          p(r, c + 1, outside: true),
          p(r + 1, c + 1, outside: true),
          p(r + 1, c, outside: true),
        ];
        final fr = sideOf(e.front, side);
        final mid = (inPts[0] + inPts[2]) / 2;
        (double, double) uv(TexRect t, int rr, int cc) =>
            t.at(cc / cols, 1 - earRows[rr]);
        em.face(
          inPts,
          [
            uv(BatTex.earIn, r, c),
            uv(BatTex.earIn, r, c + 1),
            uv(BatTex.earIn, r + 1, c + 1),
            uv(BatTex.earIn, r + 1, c),
          ],
          inside: mid - fr * thick,
          sort: fr * (0.2 * thick),
        );
        em.face(outPts, [
          uv(BatTex.earOut, r, c),
          uv(BatTex.earOut, r, c + 1),
          uv(BatTex.earOut, r + 1, c + 1),
          uv(BatTex.earOut, r + 1, c),
        ], inside: mid + fr * thick);
      }
    }
    if (s.tragus != 'none') {
      final (th, tw, jag) = switch (s.tragus) {
        'broad' => (0.3, 0.22, false),
        'long' => (0.5, 0.13, false),
        'serrated' => (0.36, 0.2, true),
        _ => (0.3, 0.1, false),
      };
      final h = th * e.height * math.min(1.0, 0.9 / math.sqrt(e.height / hu));
      final w = tw * e.height * 0.9;
      final foot = e.at(0.07, -0.42) + e.front * (0.06 * hu);
      final outline = <Vector3>[];
      final tuv = <(double, double)>[];
      const steps = 6;
      for (var i = 0; i <= steps; i++) {
        final f = i / steps;
        final wid = w * (s.tragus == 'broad' ? math.sqrt(1 - f * f) : 1 - f);
        final jg = jag && i.isOdd ? 0.35 : 1.0;
        outline.add(foot + e.up * (h * f) + e.across * (wid * 0.5 * jg));
        tuv.add((0.5 + 0.5 * jg, 1 - f));
      }
      for (var i = steps - 1; i >= 1; i--) {
        final f = i / steps;
        final wid = w * (s.tragus == 'broad' ? math.sqrt(1 - f * f) : 1 - f);
        outline.add(foot + e.up * (h * f) - e.across * (wid * 0.5));
        tuv.add((0.0, 1 - f));
      }
      // (A ribbon of quads up its middle: the outline need not be convex.)
      final pts = [for (final q in outline) sideOf(q, side) + body];
      final fr = sideOf(e.front, side);
      final n = outline.length;
      final t = BatTex.tragus;
      for (var i = 0; i < steps; i++) {
        final a = pts[i], b = pts[i + 1];
        final c = pts[(n - i - 1) % n], dd = pts[(n - i) % n];
        final quad = i == 0 ? [a, b, c] : [a, b, c, dd];
        final quv = [
          for (final k
              in i == 0
                  ? [i, i + 1, (n - i - 1) % n]
                  : [i, i + 1, (n - i - 1) % n, (n - i) % n])
            t.at(tuv[k].$1, tuv[k].$2),
        ];
        final mid =
            quad.fold(Vector3.zero(), (x, y) => x + y) / quad.length.toDouble();
        em.face(quad, quv, inside: mid - fr, sort: fr * (0.08 * hu));
        em.face(quad, quv, inside: mid + fr, sort: fr * (0.08 * hu));
      }
    }
    piece(name, name, em);
  }

  // Wings: bones on their joints; the membranes skinned over them all.
  final w = s.wing;
  final br = w.radius;
  final mem = Mesher(body, joint: 'body');
  for (final side in BatRig.sides) {
    Vector3 at(Vector3 v) => sideOf(v, side) + body;
    final sh = at(w.shoulder), el = at(w.elbow), wr = at(w.wrist);
    final arm = Mesher(rig.bind['arm$side']!);
    knuckleAt(arm, sh, el - sh, br * 1.3, BatTex.bone);
    tubeAlong(
      arm,
      [sh, (sh + el) / 2, el],
      [br * 1.25, br * 1.05, br * 0.95],
      up,
      5,
      BatTex.bone,
      pointed: false,
    );
    piece('arm$side', 'arm$side', arm);
    final fa = Mesher(rig.bind['forearm$side']!);
    knuckleAt(fa, el, wr - el, br * 1.05, BatTex.bone);
    tubeAlong(
      fa,
      [el, (el + wr) / 2, wr],
      [br * 0.95, br * 0.8, br * 0.85],
      up,
      5,
      BatTex.bone,
      pointed: false,
    );
    piece('forearm$side', 'forearm$side', fa);
    final hand = Mesher(rig.bind['hand$side']!);
    knuckleAt(hand, wr, wr - el, br * 1.1, BatTex.bone);
    final th = at(w.thumb);
    final thDir = (th - wr).normalized();
    final clawLen =
        switch (s.thumb) {
          'claw' => 0.03,
          'spur' => 0.02,
          _ => 0.015,
        } *
        u;
    tubeAlong(
      hand,
      [wr, th],
      [br * 0.6, br * 0.5],
      up,
      4,
      BatTex.skin,
      pointed: false,
    );
    tubeAlong(
      hand,
      [
        th,
        th + thDir * (clawLen * 0.6) + Vector3(0, -clawLen * 0.15, 0),
        th + thDir * (clawLen * 0.8) + Vector3(0, -clawLen * 0.65, 0),
      ],
      [br * 0.45, br * 0.32, br * 0.05],
      up,
      4,
      BatTex.claw,
    );
    piece('hand$side', 'hand$side', hand);
    for (final f in const [3, 4, 5]) {
      final k = at(w.knuckle[f]!), t = at(w.tip[f]!);
      final rf = br * (f == 3 ? 0.62 : 0.5);
      final mf = Mesher(rig.bind['finger$f$side']!);
      tubeAlong(
        mf,
        [wr, k],
        [rf, rf * 0.85],
        up,
        4,
        BatTex.bone,
        pointed: false,
      );
      piece('finger$f$side', 'finger$f$side', mf);
      final pf = Mesher(rig.bind['finger${f}tip$side']!);
      knuckleAt(pf, k, t - k, rf * 1.05, BatTex.bone);
      tubeAlong(pf, [k, t], [rf * 0.8, rf * 0.15], up, 4, BatTex.bone);
      piece('finger${f}tip$side', 'finger${f}tip$side', pf);
    }

    // The membranes. Weighed paths along the bones (a point where two
    // bones meet is listed twice: its weight changes there).
    Map<String, double> j(String name) => {name: 1.0};
    final l = s.leg;
    final hip = at(l.hip), knee = at(l.knee), ankle = at(l.ankle);
    final armPath = _Path([
      (sh, j('body')),
      (sh, j('arm$side')),
      (el, j('arm$side')),
      (el, j('forearm$side')),
      (wr, j('forearm$side')),
      (wr, j('hand$side')),
    ]);
    _Path finger(int f) => _Path([
      (wr, j('hand$side')),
      (wr, j('finger$f$side')),
      (at(w.knuckle[f]!), j('finger$f$side')),
      (at(w.knuckle[f]!), j('finger${f}tip$side')),
      (at(w.tip[f]!), j('finger${f}tip$side')),
    ]);
    final flankMid = at(s.torso.point(-0.15, math.pi / 2 + 0.15));
    final flank = _Path([
      (sh, j('body')),
      (flankMid, j('body')),
      (hip, j('body')),
      (hip, j('thigh$side')),
      (knee, j('thigh$side')),
      (knee, j('shin$side')),
      (ankle, j('shin$side')),
    ]);
    final f5 = finger(5), f4 = finger(4), f3 = finger(3);
    final t5 = at(w.tip[5]!), t4 = at(w.tip[4]!), t3 = at(w.tip[3]!);
    final ragged = s.wingEdge == 'ragged';
    double jitter(double x, int seed) =>
        ragged ? 0.35 * (math.sin(x * 37.0 + seed * 11.3) * 0.5 + 0.5) : 0;
    int seedOf(String id) =>
        id.codeUnits.fold(side == 'L' ? 1 : 2, (a, b) => a + b);

    /// A free edge from [a] to [b] (weights [wa], [wb]), curving in toward
    /// [toward] by [depth] of its length.
    Weighed Function(double) edge(
      Vector3 a,
      Map<String, double> wa,
      Vector3 b,
      Map<String, double> wb,
      Vector3 toward,
      double depth,
      int seed,
    ) {
      final len = (b - a).length;
      return (t) {
        final p = a + (b - a) * t;
        var dir = toward - p;
        dir.y = 0;
        if (dir.length > 1e-9) dir.normalize();
        final k = math.sin(math.pi * t);
        final dd = depth * len * k * (1 + jitter(t, seed) * k);
        return (p + dir * dd, _blend(wa, wb, t));
      };
    }

    final lift = Vector3(0, 1, 0);
    final hole = ragged
        ? (int seed) =>
              (int i, int jj) => ((i * 7 + jj * 13 + seed) % 11 == 0) && jj > 0
        : null;
    // Between the arm, the fifth finger, the trailing edge and the body
    // and leg.
    final trail = edge(
      ankle,
      j('shin$side'),
      t5,
      j('finger5tip$side'),
      wr,
      s.scallop * 0.7,
      seedOf('plagio'),
    );
    _membrane(
      mem,
      oneSide: s.sheer,
      c0: armPath.at,
      c1: trail,
      d0: flank.at,
      d1: f5.at,
      nu: 5,
      nv: 4,
      tex: (pu, pv) => (pu * 0.6, pv),
      lift: lift,
      camber: 0.03 * u,
      hole: hole?.call(seedOf('p')),
    );
    // Between the fifth and fourth, and the fourth and third fingers.
    for (final (a, b, ta, tb, fa2, fb2, id) in [
      (f5, f4, t5, t4, 5, 4, 'd54'),
      (f4, f3, t4, t3, 4, 3, 'd43'),
    ]) {
      _membrane(
        mem,
        oneSide: s.sheer,
        c0: (_) => (wr, j('hand$side')),
        c1: edge(
          ta,
          j('finger${fa2}tip$side'),
          tb,
          j('finger${fb2}tip$side'),
          wr,
          s.scallop,
          seedOf(id),
        ),
        d0: a.at,
        d1: b.at,
        nu: 2,
        nv: 4,
        tex: (pu, pv) => (0.55 + 0.45 * pv, pv),
        lift: lift,
        camber: 0.015 * u,
        hole: hole?.call(seedOf(id)),
      );
    }
    // In front of the arm, out to the thumb.
    final frontOf = (wr - sh).cross(Vector3(0, side == 'L' ? 1 : -1, 0))
      ..normalize();
    final frontDir = frontOf.z < 0 ? -frontOf : frontOf;
    _membrane(
      mem,
      oneSide: s.sheer,
      c0: armPath.at,
      c1: (t) {
        final (p, wt) = armPath.at(t);
        final k = math.sin(math.pi * math.pow(t, 0.8));
        return (p + frontDir * (0.035 * u * k), wt);
      },
      d0: (_) => (sh, j('body')),
      d1: (_) => (wr, j('hand$side')),
      nu: 4,
      nv: 1,
      tex: (pu, pv) => (pu * 0.5, 0.3 * pv),
    );

    // Between the legs and the tail.
    final tp = [for (final q in s.tailPoints) body + q];
    final tailPath = _Path([
      (tp[0], j('hips')),
      (tp[0], j('tail1')),
      (tp[1], j('tail1')),
      (tp[1], j('tail2')),
      (tp[2], j('tail2')),
      (tp[2], j('tail3')),
      (tp[3], j('tail3')),
    ]);
    final memEnd = tailPath.at(s.tailMembrane);
    final legPath = _Path([
      (hip, j('hips')),
      (hip, j('thigh$side')),
      (knee, j('thigh$side')),
      (knee, j('shin$side')),
      (ankle, j('shin$side')),
    ]);
    _membrane(
      mem,
      oneSide: s.sheer,
      c0: legPath.at,
      c1: (t) => tailPath.at(t * s.tailMembrane),
      d0: (v) => (hip + (tp[0] - hip) * v, j('hips')),
      d1: edge(
        ankle,
        j('shin$side'),
        memEnd.$1,
        memEnd.$2,
        hip,
        s.tail == 'none' ? 0.05 : 0.14,
        seedOf('uro'),
      ),
      nu: 4,
      nv: 3,
      tex: (pu, pv) => (0.2 * (1 - pv), pu),
      lift: lift,
      camber: 0.01 * u,
    );

    // The leg: thigh, shin, and the foot with its claws and spur.
    final thM = Mesher(rig.bind['thigh$side']!);
    tubeAlong(
      thM,
      [hip, (hip + knee) / 2, knee],
      [l.radius * 1.2, l.radius, l.radius * 0.85],
      up,
      5,
      s.fur == 'bare' ? BatTex.skin : BatTex.body,
      pointed: false,
    );
    piece('thigh$side', 'thigh$side', thM);
    final shM = Mesher(rig.bind['shin$side']!);
    knuckleAt(shM, knee, ankle - knee, l.radius * 0.9, BatTex.skin);
    tubeAlong(
      shM,
      [knee, ankle],
      [l.radius * 0.8, l.radius * 0.6],
      up,
      5,
      BatTex.skin,
      pointed: false,
    );
    piece('shin$side', 'shin$side', shM);
    final ftM = Mesher(rig.bind['foot$side']!);
    final toe = at(l.toe);
    final along = (toe - ankle).normalized();
    final across = along.cross(up)..normalize();
    knuckleAt(ftM, ankle, along, l.radius * 0.75, BatTex.skin);
    tubeAlong(
      ftM,
      [ankle, ankle + (toe - ankle) * 0.55],
      [l.radius * 0.7, l.radius * 0.8],
      up,
      5,
      BatTex.skin,
      pointed: false,
      flatUp: 0.6,
      flatSide: 1.3,
    );
    final cl = (s.feet == 'talons' ? 0.03 : 0.016) * u * s.bodyK;
    for (final k in const [-1.0, 0.0, 1.0]) {
      final root = ankle + (toe - ankle) * 0.5 + across * (k * l.radius * 0.6);
      tubeAlong(
        ftM,
        [
          root,
          root + along * (cl * 0.7),
          root + along * (cl * 0.95) - up * (cl * 0.5),
        ],
        [l.radius * 0.32, l.radius * 0.22, l.radius * 0.04],
        up,
        4,
        BatTex.claw,
      );
    }
    // (The spur along the tail membrane's edge.)
    final spur = (memEnd.$1 - ankle);
    spur.y = 0;
    if (spur.length > 1e-6) {
      tubeAlong(
        ftM,
        [ankle, ankle + spur.normalized() * (0.035 * u * s.bodyK)],
        [l.radius * 0.3, l.radius * 0.05],
        up,
        3,
        BatTex.skin,
      );
    }
    piece('foot$side', 'foot$side', ftM);
  }
  piece('membranes', 'body', mem, clear: s.sheer);

  // The tail.
  if (s.tail != 'none') {
    final tp = [for (final q in s.tailPoints) body + q];
    for (var i = 0; i < 3; i++) {
      final tm = Mesher(rig.bind['tail${i + 1}']!);
      final r0 = s.tailRadius * (1 - 0.25 * i),
          r1 = s.tailRadius * (0.75 - 0.25 * i);
      tubeAlong(
        tm,
        [tp[i], tp[i + 1]],
        [r0, i == 2 ? r1 * 0.3 : r1],
        up,
        4,
        BatTex.skin,
        pointed: i == 2,
      );
      piece('tail${i + 1}', 'tail${i + 1}', tm);
    }
  }

  // Moves, baked.
  final low = _lowPoints(pieces, rig);
  final clips = <MonsterClip>[for (final mv in batMoves) _bake(rig, mv, low)];

  // Attach points.
  final mouthAt =
      Vector3(0, s.mouthY(0.6), s.head.point(0.6, 0).z) - s.headJoint;
  final attach = [
    MonsterAttach('mouth', 'head', mouthAt),
    MonsterAttach('core', 'body', Vector3.zero()),
    MonsterAttach(
      'head_top',
      'head',
      s.head.point(-0.3, 0) - s.headJoint + Vector3(0, 0.15 * hu, 0),
    ),
    MonsterAttach(
      'feet',
      'hips',
      Vector3(0, s.leg.toe.y, s.leg.toe.z) - s.hips,
    ),
    for (final side in BatRig.sides) ...[
      // (The tip of the long finger, and the toes' end.)
      MonsterAttach(
        'wing_$side',
        'finger3tip$side',
        BatRig.onSide(side, s.wing.tip[3]! - s.wing.knuckle[3]!),
      ),
      MonsterAttach(
        'foot_$side',
        'foot$side',
        BatRig.onSide(side, s.leg.toe - s.leg.ankle),
      ),
    ],
  ];

  final scale = look.textureScale;
  final page = paintBatPage(s, scale);
  final model = MonsterModel(
    design: s.design,
    look: look,
    joints: [
      for (final j in rig.joints) MonsterJoint(j, rig.parent[j], rig.bind[j]!),
    ],
    pieces: pieces,
    page: page,
    pageSize: (batPageTexels * scale).round(),
    clips: clips,
    attach: attach,
    facts: {},
  );
  final (lo, hi) = model.bounds;
  model.facts.addAll({
    'rig': 'bat',
    'wingspan': hi.x - lo.x,
    'height': hi.y,
    'bodyLength': s.torsoLength + (s.head.point(1, 0).z - s.headJoint.z),
    'flyHeight': s.flyHeight,
    'hangHeight': batHangHeight(s),
    'tail': s.tail,
    'sizeClass': u < 0.4
        ? 'tiny'
        : u < 1.0
        ? 'small'
        : u < 2.0
        ? 'medium'
        : u < 3.5
        ? 'large'
        : 'huge',
    'sheerWings': s.sheer,
    if (s.sheer) 'clearTint': s.colors['membrane'],
  });
  return model;
}

/// The nose on the snout's tip: a pad, tubes, or a leaf standing up from
/// it (a lancet, a spear, a trident, a horseshoe round the nostrils).
void _nose(Mesher m, BatSpec s, Vector3 body) {
  final c = s.noseAt + body;
  final n = s.noseUnit, hu = s.hu;
  final fwd = Vector3(0, 0, 1), up = Vector3(0, 1, 0), x = Vector3(1, 0, 0);
  final t = BatTex.nose;
  final sort = fwd * (0.25 * hu);
  List<Vector3> oval(Vector3 at, double w, double h, int k) => [
    for (var i = 0; i < k; i++)
      at +
          x * (w / 2 * math.cos(2 * math.pi * i / k)) +
          up * (h / 2 * math.sin(2 * math.pi * i / k)),
  ];
  List<(double, double)> ovalUv(int k) => [
    for (var i = 0; i < k; i++)
      (
        0.5 + 0.5 * math.cos(2 * math.pi * i / k),
        0.5 - 0.5 * math.sin(2 * math.pi * i / k),
      ),
  ];
  void pad(double w, double h, double depth) => _plate(
    m,
    oval(c + fwd * depth, w, h, 8),
    fwd,
    depth + 0.04 * hu,
    t,
    ovalUv(8),
    sort: sort,
  );
  void blade(double w, double h, {double lean = 0, double at = 0}) {
    final foot = c + up * (0.18 * n) + fwd * (0.02 * hu) + x * at;
    final tip = foot + up * h + x * lean - fwd * (0.15 * h);
    _plate(
      m,
      [foot - x * (w / 2), foot + x * (w / 2), tip + x * (w * 0.06)],
      fwd,
      0.04 * hu,
      t,
      const [(0, 1), (1, 1), (0.5, 0)],
      sort: sort,
    );
  }

  switch (s.nose) {
    case 'dog':
      pad(0.95 * n, 0.62 * n, 0.07 * hu);
    case 'tube':
      pad(0.6 * n, 0.4 * n, 0.03 * hu);
      for (final sx in const [-1.0, 1.0]) {
        final a = c + x * (sx * 0.16 * n);
        tubeAlong(
          m,
          [a, a + (fwd * 0.9 + x * (sx * 0.5) + up * 0.1) * (0.42 * n)],
          [0.1 * n, 0.08 * n],
          up,
          5,
          t,
          pointed: false,
        );
      }
    case 'leaf':
      pad(0.7 * n, 0.45 * n, 0.03 * hu);
      blade(0.55 * n, 0.85 * n);
    case 'spear':
      pad(0.7 * n, 0.45 * n, 0.03 * hu);
      blade(0.6 * n, 1.3 * n);
    case 'trident':
      pad(0.8 * n, 0.45 * n, 0.03 * hu);
      blade(0.3 * n, 0.95 * n);
      blade(0.22 * n, 0.7 * n, at: 0.3 * n, lean: 0.22 * n);
      blade(0.22 * n, 0.7 * n, at: -0.3 * n, lean: -0.22 * n);
    case 'horseshoe':
      // A U of leaf round the nostrils, open at the top; a lancet above.
      const k = 7;
      final r1 = 0.36 * n, r2 = 0.62 * n;
      final at = c + fwd * (0.04 * hu) + up * (0.05 * n);
      for (var i = 0; i < k; i++) {
        double ang(int j) => math.pi * (1.15 + 0.7 * j / k * 1.0) - 0.0;
        // (From the upper left round the bottom to the upper right.)
        final a0 = math.pi * (0.9 + 1.2 * i / k);
        final a1 = math.pi * (0.9 + 1.2 * (i + 1) / k);
        ang(0);
        Vector3 pt(double a, double r) =>
            at + x * (r * math.cos(a)) + up * (r * 0.85 * math.sin(a));
        _plate(
          m,
          [pt(a0, r1), pt(a1, r1), pt(a1, r2), pt(a0, r2)],
          fwd,
          0.04 * hu,
          t,
          [(i / k, 0.3), ((i + 1) / k, 0.3), ((i + 1) / k, 1), (i / k, 1)],
          sort: sort,
        );
      }
      pad(0.42 * n, 0.3 * n, 0.02 * hu);
      blade(0.38 * n, 1.05 * n);
    case 'pad':
      pad(1.05 * n, 0.5 * n, 0.04 * hu);
      blade(0.5 * n, 0.32 * n);
    default:
      pad(0.62 * n, 0.4 * n, 0.03 * hu);
  }
}

/// Points that can touch the ground: each rigid piece's corners (joint
/// space), each skinned piece's corners with their weights (the monster's
/// space).
class _Low {
  final rigid = <String, List<Vector3>>{};
  final skinned = <(Vector3, List<(String, double)>)>[];

  /// The same without its ears, and its ears alone: a fallen one lies on
  /// its body, its ears laid out.
  late final body = _part((j) => !j.startsWith('ear'));
  late final ears = _part((j) => j.startsWith('ear'));

  _Low _part(bool Function(String joint) of) => _Low()
    ..rigid.addAll({
      for (final e in rigid.entries)
        if (of(e.key)) e.key: e.value,
    })
    ..skinned.addAll([
      for (final p in skinned)
        if (of(p.$2.first.$1)) p,
    ]);
}

_Low _lowPoints(List<MonsterPiece> pieces, BatRig rig) {
  final out = _Low();
  for (final p in pieces) {
    final pos = p.mesh.positions;
    final seen = <(int, int, int)>{};
    final skin = p.skin;
    final at = rig.bind[p.joint]!;
    for (var i = 0; i + 2 < pos.length; i += 3) {
      final key = (
        (pos[i] * 1e4).round(),
        (pos[i + 1] * 1e4).round(),
        (pos[i + 2] * 1e4).round(),
      );
      if (!seen.add(key)) continue;
      final v = Vector3(pos[i], pos[i + 1], pos[i + 2]);
      if (skin == null) {
        out.rigid.putIfAbsent(p.joint, () => []).add(v);
      } else {
        final k = i ~/ 3;
        out.skinned.add((
          v + at,
          [
            for (var q = 0; q < 4; q++)
              if (skin.weight[k * 4 + q] > 0)
                (skin.joints[skin.index[k * 4 + q]], skin.weight[k * 4 + q]),
          ],
        ));
      }
    }
  }
  return out;
}

/// The lowest point of the bat in [world] (joint matrices).
double _lowest(BatRig rig, Map<String, Matrix4> world, _Low low) {
  var lo = double.infinity;
  low.rigid.forEach((j, points) {
    final w = world[j]!;
    for (final v in points) {
      lo = math.min(lo, w.transformed3(v).y);
    }
  });
  for (final (p, ws) in low.skinned) {
    var y = 0.0;
    for (final (j, wt) in ws) {
      y += world[j]!.transformed3(p - rig.bind[j]!).y * wt;
    }
    lo = math.min(lo, y);
  }
  return lo;
}

/// How much further a fallen bat tips, from how [pose] tells it, for its
/// body to lie on the ground and not only its head.
double _tipDown(BatRig rig, BatPose pose, _Low low) {
  final trunk = low._part((j) => j == 'body');
  final told = pose.pitch;
  var best = 0.0, least = double.infinity;
  for (var k = 0; k <= 60; k++) {
    // (Out from how it is told, both ways: the least that does.)
    final by = 0.02 * ((k + 1) ~/ 2) * (k.isOdd ? 1 : -1);
    pose.pitch = told + by;
    final world = rig.world(pose);
    final gap = _lowest(rig, world, trunk) - _lowest(rig, world, low.body);
    if (gap < least - 0.004 * rig.spec.u) {
      least = gap;
      best = by;
    }
  }
  pose.pitch = told;
  return best;
}

/// How much further the ears of a fallen bat ([pose]: how its fall ends)
/// tip, by the least that lays them along the ground: it lies on its body,
/// not on its ears.
double _earsLaid(BatRig rig, BatPose pose, _Low low) {
  final u = rig.spec.u;
  pose.offset.y -= _lowest(rig, rig.world(pose), low.body) - 0.002 * u;
  final told = pose.ears;
  // (Joined across the head they move a quarter as far.)
  final far = rig.spec.earKind == 'joined' ? 4.0 : 1.0;
  bool clear(double by) {
    pose.ears = told + by * far;
    return _lowest(rig, rig.world(pose), low.ears) >= 0.001 * u;
  }

  var under = 0.0, by = 0.0;
  while (by < 4 && !clear(by)) {
    under = by;
    by += 0.1;
  }
  for (var k = 0; k < 8 && by > 0; k++) {
    final m = (under + by) / 2;
    if (clear(m)) {
      by = m;
    } else {
      under = m;
    }
  }
  return by * far;
}

MonsterClip _bake(BatRig rig, BatMove mv, _Low low) {
  final s = rig.spec;
  final duration = mv.duration(s);
  final n = (duration * monsterClipFps).ceil();
  final times = Float32List(n + 1);
  final rot = <String, Float32List>{
    for (final j in rig.joints) j: Float32List((n + 1) * 4),
  };
  final place = Float32List((n + 1) * 3);
  final prev = <String, Quaternion>{};
  var tip = 0.0, ears = 0.0;
  if (mv.id == 'ko') {
    final end = mv.pose(rig, duration, duration);
    tip = _tipDown(rig, end, low);
    end.pitch += tip;
    ears = _earsLaid(rig, end, low);
  }
  for (var i = 0; i <= n; i++) {
    final t = math.min(duration, i / monsterClipFps);
    times[i] = t;
    // (A loop's last key is its first.)
    final at = mv.loop && i == n ? 0.0 : t;
    final pose = mv.pose(rig, at, duration);
    // Never through the ground; set on it when it rests there.
    final grounded = mv.onGround?.call(at / duration) ?? false;
    if (mv.id == 'ko') {
      // (Its ears are laid out as it comes down, before it lands on them.)
      double ease(double from, double to) {
        final k = ((at / duration - from) / (to - from)).clamp(0.0, 1.0);
        return k * k * (3 - 2 * k);
      }

      pose.pitch += tip * ease(0.45, 0.65);
      pose.ears += ears * ease(0.25, 0.55);
    }
    for (var k = 0; k < 3; k++) {
      final lo = _lowest(rig, rig.world(pose), low);
      if (grounded) {
        if ((lo - 0.002 * s.u).abs() < 1e-4 * s.u) break;
        pose.offset.y -= lo - 0.002 * s.u;
      } else {
        if (lo >= -0.002 * s.u) break;
        pose.offset.y -= lo;
      }
    }
    final (root, turns) = rig.local(pose);
    place[i * 3] = root.x;
    place[i * 3 + 1] = root.y;
    place[i * 3 + 2] = root.z;
    for (final j in rig.joints) {
      final q = turns[j] ?? Quaternion.identity();
      final p = prev[j];
      if (p != null && p.x * q.x + p.y * q.y + p.z * q.z + p.w * q.w < 0) {
        q.setValues(-q.x, -q.y, -q.z, -q.w);
      }
      prev[j] = q;
      final o = rot[j]!;
      o[i * 4] = q.x;
      o[i * 4 + 1] = q.y;
      o[i * 4 + 2] = q.z;
      o[i * 4 + 3] = q.w;
    }
  }
  final (speed, offset) = batRoot(s, mv.id);
  return MonsterClip(
    id: mv.id,
    label: mv.label,
    duration: duration,
    loop: mv.loop,
    group: mv.group,
    times: times,
    rotations: rot,
    rootPlace: place,
    events: [
      for (final (k, what, where) in mv.events) (k * duration, what, where),
    ],
    rootSpeed: speed,
    rootOffset: offset,
  );
}
