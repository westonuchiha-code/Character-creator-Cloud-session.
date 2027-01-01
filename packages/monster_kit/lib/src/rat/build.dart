/// Builds a rat: faceted pieces in the characters' style (each face flat,
/// the light baked in, detail painted). The torso is one skinned piece
/// that bends between the hips and the chest, the tail one skinned tube
/// along its five joints; the head, jaw, ears and each leg bone are rigid
/// pieces on their joints, and fur tufts ride the half of the body they
/// grow on.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart' show FacetLook, TexRect;
import 'package:engine3d/engine3d.dart';

import '../bat/spec.dart' show Section;
import '../design.dart';
import '../mesher.dart';
import '../model.dart';
import 'moves.dart';
import 'paint.dart';
import 'rig.dart';
import 'spec.dart';

double _smooth(double a, double b, double x) {
  final t = ((x - a) / (b - a)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

/// [sec] (placed at [at]) as rings at [ss] of [k] facets, closed at both
/// ends, each ring's corners following [weights] of its s.
void _loftSkinned(
  Mesher m,
  Section sec,
  Vector3 at,
  List<double> ss,
  int k,
  TexRect r,
  Map<String, double> Function(double s) weights,
) {
  Vector3 pt(double s, double a) => sec.point(s, a) + at;
  Vector3 axis(double s) => (pt(s, 0) + pt(s, math.pi)) / 2;
  double ang(int i) => -math.pi + 2 * math.pi * i / k;
  double v(double s) => (1 - s) / 2;
  for (var j = 0; j + 1 < ss.length; j++) {
    final s0 = ss[j], s1 = ss[j + 1];
    final w0 = weights(s0), w1 = weights(s1);
    for (var i = 0; i < k; i++) {
      final a0 = ang(i), a1 = ang(i + 1);
      m.face(
        [pt(s0, a0), pt(s0, a1), pt(s1, a1), pt(s1, a0)],
        [
          r.at(i / k, v(s0)),
          r.at((i + 1) / k, v(s0)),
          r.at((i + 1) / k, v(s1)),
          r.at(i / k, v(s1)),
        ],
        inside: axis((s0 + s1) / 2),
        weights: [w0, w0, w1, w1],
      );
    }
  }
  for (final (s, tip) in [(ss.first, -1.0), (ss.last, 1.0)]) {
    final p = pt(tip, 0);
    final w = weights(s), wt = weights(tip);
    for (var i = 0; i < k; i++) {
      final a0 = ang(i), a1 = ang(i + 1);
      m.face(
        [pt(s, a0), pt(s, a1), p],
        [
          r.at(i / k, v(s)),
          r.at((i + 1) / k, v(s)),
          r.at((i + 0.5) / k, v(tip)),
        ],
        inside: axis(s),
        weights: [w, w, wt],
      );
    }
  }
}

/// A flat plate through [outline] (convex, world), [thick] deep along
/// -[front], both faces and its rim built, sorted [sort] forward.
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

/// The ear's outline: its half width at each row (0 the foot .. 1 the
/// tip), by kind.
const earRows = [0.0, 0.18, 0.42, 0.66, 0.86, 1.0];
List<double> _earWidths(String kind) => switch (kind) {
  'dumbo' => [0.78, 0.98, 1.0, 0.94, 0.72, 0.3],
  'tall' => [0.62, 0.88, 0.95, 0.82, 0.58, 0.22],
  'round' => [0.7, 0.96, 1.0, 0.95, 0.72, 0.32],
  'large' => [0.68, 0.95, 1.0, 0.9, 0.66, 0.28],
  _ => [0.68, 0.94, 1.0, 0.88, 0.62, 0.26],
};

/// [d] as plain data (pure: run it with `runInBackground`).
MonsterModel buildRatModel(MonsterDesign d, FacetLook look) {
  final s = RatSpec(d);
  final rig = RatRig(s);
  final u = s.u, hu = s.hu;
  final body = rig.bodyRest;
  final pieces = <MonsterPiece>[];
  void piece(String name, String joint, Mesher m) {
    if (m.triangles == 0) return;
    pieces.add(MonsterPiece(name, joint, m.build(), skin: m.skin()));
  }

  Vector3 sideOf(Vector3 v, String side) =>
      side == 'L' ? v.clone() : RatRig.mirror(v);
  final up = Vector3(0, 1, 0), fwd = Vector3(0, 0, 1);
  TexRect spikeTex(int k) => switch (k) {
    1 => RatTex.spikeMark,
    2 => RatTex.spikeBelly,
    _ => RatTex.spikeFur,
  };

  // The torso: skinned between the hips (body) and the chest.
  Map<String, double> torsoW(double sv) {
    final c = _smooth(-0.2, 0.5, sv);
    return {'body': 1 - c, 'chest': c};
  }

  final torso = Mesher(body, joint: 'body');
  _loftSkinned(
    torso,
    s.torso,
    body,
    const [-0.88, -0.66, -0.36, -0.06, 0.24, 0.52, 0.76, 0.92],
    12,
    RatTex.body,
    torsoW,
  );
  piece('torso', 'body', torso);

  // Fur tufts by coat: (how many, how long, how wide; random ways for
  // curly coats).
  final (tufts, tuftLen, tuftW, curly) = switch (s.coat) {
    'shaggy' => (34, 0.075, 0.014, false),
    'coarse' => (24, 0.085, 0.009, false),
    'woolly' => (46, 0.045, 0.016, false),
    'rex' => (30, 0.04, 0.013, true),
    'doubleRex' => (14, 0.035, 0.012, true),
    _ => (0, 0.0, 0.0, false),
  };
  if (tufts > 0) {
    final rear = Mesher(rig.bind['body']!), front = Mesher(rig.bind['chest']!);
    final k = u * s.bodyK;
    for (var i = 0; i < tufts; i++) {
      final sv = -0.82 + 1.6 * ((i * 0.618 + 0.13) % 1.0);
      final a = (i.isEven ? 1 : -1) * 2.5 * ((i * 0.381 + 0.07) % 1.0);
      final p = s.torso.point(sv, a) + body;
      final n0 = s.torso.normal(sv, a);
      final lean = curly
          ? Vector3(math.sin(i * 2.3), math.cos(i * 1.7), math.sin(i * 3.1))
          : Vector3(0, 0, -1);
      final tu = (a + math.pi) / (2 * math.pi), tv = (1 - sv) / 2;
      spikeAt(
        sv < 0.15 ? rear : front,
        p - n0 * (0.004 * k),
        n0,
        lean,
        tuftLen * k * (0.8 + 0.4 * ((i * 0.27) % 1.0)),
        tuftW * k,
        spikeTex(ratCoatAt(s, 'body', tu, tv)),
      );
    }
    piece('furBody', 'body', rear);
    piece('furChest', 'chest', front);
  }

  // The head: skull and muzzle, eyes, nose, upper teeth, whiskers.
  final hm = Mesher(rig.bind['head']!);
  loftSection(
    hm,
    s.head,
    body,
    const [-0.88, -0.6, -0.3, 0.0, 0.3, 0.56, 0.78, 0.92],
    12,
    RatTex.head,
  );
  final (eyeAt, eyeN, eyeR) = s.eye;
  final bulge = s.eyeKind == 'bulging' ? 0.05 : 0.3;
  eyeDome(hm, eyeAt + body, eyeN, eyeR, RatTex.eye, sink: bulge);
  eyeDome(
    hm,
    RatRig.mirror(eyeAt) + body,
    RatRig.mirror(eyeN),
    eyeR,
    RatTex.eye2,
    sink: bulge,
  );
  if (tufts > 0 && s.coat != 'doubleRex') {
    for (var i = 0; i < 10; i++) {
      final sv = -0.85 + 0.55 * ((i * 0.618 + 0.3) % 1.0);
      final a = (i.isEven ? 1 : -1) * 1.9 * ((i * 0.381 + 0.2) % 1.0);
      final p = s.head.point(sv, a) + body;
      final n0 = s.head.normal(sv, a);
      spikeAt(
        hm,
        p - n0 * (0.02 * hu),
        n0,
        curly ? Vector3(math.sin(i * 2.3), 1, 0) : Vector3(0, 0, -1),
        tuftLen * u * 0.6,
        tuftW * u * 0.8,
        spikeTex(
          ratCoatAt(s, 'head', (a + math.pi) / (2 * math.pi), (1 - sv) / 2),
        ),
      );
    }
  }
  _nose(hm, s, body);
  if (s.upperTooth case (final root, final tip)?) {
    for (final side in RatRig.sides) {
      final r0 = sideOf(root, side) + body, t0 = sideOf(tip, side) + body;
      tubeAlong(
        hm,
        [r0 + Vector3(0, 0.08 * hu, -0.04 * hu), t0],
        [s.toothWidth * 0.62, s.toothWidth * 0.55],
        fwd,
        4,
        RatTex.tooth,
        pointed: false,
        flatUp: 0.6,
      );
    }
  }
  for (final side in RatRig.sides) {
    for (final (i, (root, tip)) in s.whiskerList.indexed) {
      final a = sideOf(root, side) + body, b = sideOf(tip, side) + body;
      final along = b - a;
      final n = along.cross(up)..normalize();
      final wdt = (0.03 + 0.008 * (i % 2)) * hu;
      final w2 = along.cross(n).normalized() * (wdt / 2);
      final pts = [a - w2, a + w2, b];
      final t = RatTex.whisker;
      final uv = [t.at(0.1, 0.3), t.at(0.1, 0.7), t.at(0.9, 0.5)];
      final mid = (a + b) / 2;
      hm.face(pts, uv, inside: mid - n * 1e-3, sort: n * (0.05 * hu));
      hm.face(pts, uv, inside: mid + n * 1e-3, sort: -n * (0.05 * hu));
    }
  }
  piece('head', 'head', hm);

  // The jaw (a small chin) and the lower teeth.
  final jm = Mesher(rig.bind['jaw']!);
  loftSection(jm, s.jaw, body, const [-0.8, -0.3, 0.25, 0.75], 8, RatTex.jaw);
  if (s.lowerTooth case (final root, final tip)?) {
    for (final side in RatRig.sides) {
      tubeAlong(
        jm,
        [
          sideOf(root, side) + body - Vector3(0, 0.05 * hu, 0),
          sideOf(tip, side) + body,
        ],
        [s.toothWidth * 0.5, s.toothWidth * 0.45],
        fwd,
        4,
        RatTex.tooth,
        pointed: false,
        flatUp: 0.6,
      );
    }
  }
  piece('jaw', 'jaw', jm);

  // Ears: a thin cupped sheet, the hollow painted inside.
  final e = s.ear;
  final widths = _earWidths(s.earKind);
  for (final side in RatRig.sides) {
    final name = 'ear$side';
    final em = Mesher(rig.bind[name]!);
    const cols = 4;
    final thick = 0.035 * hu;
    final cup = (s.earKind == 'dumbo' ? 0.12 : 0.2) * e.width;
    Vector3 p(int row, int col, {bool back = false}) {
      final t = earRows[row], v = -1 + 2 * col / cols;
      final w = widths[row];
      var q =
          e.base +
          e.up * (e.height * t) +
          e.across * (e.width / 2 * v * w) -
          e.out * (cup * (1 - v * v) * (0.4 + 0.6 * math.sin(math.pi * t)));
      if (back) q = q - e.out * thick;
      return sideOf(q, side) + body;
    }

    final fr = sideOf(e.out, side);
    for (var r = 0; r + 1 < earRows.length; r++) {
      for (var c = 0; c < cols; c++) {
        final inPts = [p(r, c), p(r, c + 1), p(r + 1, c + 1), p(r + 1, c)];
        final outPts = [
          p(r, c, back: true),
          p(r, c + 1, back: true),
          p(r + 1, c + 1, back: true),
          p(r + 1, c, back: true),
        ];
        final mid = (inPts[0] + inPts[2]) / 2;
        List<(double, double)> uv(TexRect t) => [
          t.at(c / cols, 1 - earRows[r]),
          t.at((c + 1) / cols, 1 - earRows[r]),
          t.at((c + 1) / cols, 1 - earRows[r + 1]),
          t.at(c / cols, 1 - earRows[r + 1]),
        ];
        em.face(
          inPts,
          uv(RatTex.earIn),
          inside: mid - fr * thick,
          sort: fr * (0.2 * thick),
        );
        em.face(outPts, uv(RatTex.earOut), inside: mid + fr * thick);
      }
    }
    // (The rim, so it has an edge from the side.)
    final last = earRows.length - 1;
    for (var c = 0; c < cols; c++) {
      final a = p(last, c), b = p(last, c + 1);
      em.face(
        [a, b, p(last, c + 1, back: true), p(last, c, back: true)],
        [
          RatTex.earOut.at(0.5, 0.05),
          RatTex.earOut.at(0.6, 0.05),
          RatTex.earOut.at(0.6, 0.1),
          RatTex.earOut.at(0.5, 0.1),
        ],
        inside: (a + b) / 2 - sideOf(e.up, side) * thick,
      );
    }
    for (final (c, edge) in [(0, -1.0), (cols, 1.0)]) {
      for (var r = 0; r < last; r++) {
        final a = p(r, c), b = p(r + 1, c);
        em.face(
          [a, b, p(r + 1, c, back: true), p(r, c, back: true)],
          [
            RatTex.earOut.at(0.05, 0.5),
            RatTex.earOut.at(0.05, 0.4),
            RatTex.earOut.at(0.1, 0.4),
            RatTex.earOut.at(0.1, 0.5),
          ],
          inside: (a + b) / 2 - sideOf(e.across, side) * (edge * thick),
        );
      }
    }
    piece(name, name, em);
  }

  // Legs: a furred upper leg and lower leg, a bare paw with toes and
  // claws.
  final digger = s.legs == 'digger';
  for (final side in RatRig.sides) {
    Vector3 at(Vector3 v) => sideOf(v, side) + body;
    for (final front in const [true, false]) {
      final l = front ? s.front : s.hind;
      final (j1, j2, j3) = front
          ? ('arm$side', 'forearm$side', 'hand$side')
          : ('thigh$side', 'shin$side', 'foot$side');
      final top = at(l.top), mid = at(l.mid), low = at(l.low), toe = at(l.toe);
      final r = l.radius;
      final m1 = Mesher(rig.bind[j1]!);
      tubeAlong(
        m1,
        [top + Vector3(0, r * 0.6, 0), (top + mid) / 2, mid],
        front ? [r * 1.5, r * 1.15, r * 0.9] : [r * 2.1, r * 1.6, r * 0.95],
        fwd,
        6,
        RatTex.limb,
        pointed: false,
      );
      knuckleAt(m1, mid, mid - top, r * 0.95, RatTex.limb);
      piece(j1, j1, m1);
      final m2 = Mesher(rig.bind[j2]!);
      tubeAlong(
        m2,
        [mid, (mid + low) / 2, low],
        [r * 0.9, r * 0.75, r * 0.6],
        fwd,
        5,
        RatTex.limb,
        pointed: false,
      );
      knuckleAt(m2, low, low - mid, r * 0.62, RatTex.paw);
      piece(j2, j2, m2);
      final m3 = Mesher(rig.bind[j3]!);
      final along = (toe - low)..y = 0;
      if (along.length < 1e-9) along.setValues(0, 0, 1);
      along.normalize();
      final across = along.cross(up)..normalize();
      final pawR = r * (front ? 0.62 : 0.7);
      // (The sole, flat and long; the toes fan from its front.)
      tubeAlong(
        m3,
        [low, low + (toe - low) * 0.75],
        [pawR, pawR * 0.95],
        up,
        5,
        RatTex.paw,
        pointed: false,
        flatUp: 0.55,
        flatSide: front ? 1.15 : 1.0,
      );
      final toeAt = low + (toe - low) * 0.72;
      final clawLen = (digger && front ? 0.6 : 0.22) * r * (front ? 1.0 : 1.2);
      for (final k in const [-1.5, -0.5, 0.5, 1.5]) {
        final root = toeAt + across * (k * pawR * 0.42);
        final dir = (along + across * (k * 0.18)).normalized();
        final toeEnd = root + dir * (pawR * 0.75);
        tubeAlong(
          m3,
          [root, toeEnd],
          [pawR * 0.32, pawR * 0.26],
          up,
          4,
          RatTex.paw,
          pointed: false,
          flatUp: 0.7,
        );
        tubeAlong(
          m3,
          [
            toeEnd,
            toeEnd + dir * (clawLen * 0.7),
            toeEnd + dir * clawLen - up * (clawLen * 0.35),
          ],
          [pawR * 0.2, pawR * 0.14, pawR * 0.03],
          up,
          3,
          RatTex.claw,
        );
      }
      piece(j3, j3, m3);
    }
  }

  // The tail: one skinned tube along its joints; tufts on its tip or
  // fur all along.
  if (s.tail != 'none') {
    final tm = Mesher(rig.bind['tail1']!, joint: 'tail1');
    final pts = [for (final q in s.tailPoints) body + q];
    final radii = s.tailRadii;
    // Rings at each joint and half way between.
    final ring = <(Vector3, double, Map<String, double>, double)>[];
    final n = pts.length;
    for (var i = 0; i < n; i++) {
      final j = RatRig.tailJoints[math.min(i, 4)];
      final w = i == 0
          ? {'body': 0.5, 'tail1': 0.5}
          : i == n - 1
          ? {'tail5': 1.0}
          : {RatRig.tailJoints[i - 1]: 0.5, j: 0.5};
      ring.add((pts[i], radii[i], w, i / (n - 1)));
      if (i + 1 < n) {
        ring.add((
          (pts[i] + pts[i + 1]) / 2,
          (radii[i] + radii[i + 1]) / 2,
          {j: 1.0},
          (i + 0.5) / (n - 1),
        ));
      }
    }
    const k = 6;
    List<Vector3> circle(int i) {
      final c = ring[i].$1;
      final t =
          (i == 0
                  ? ring[1].$1 - c
                  : i == ring.length - 1
                  ? c - ring[i - 1].$1
                  : ring[i + 1].$1 - ring[i - 1].$1)
              .normalized();
      var a = up - t * up.dot(t);
      if (a.length < 1e-6) a = Vector3(1, 0, 0);
      a.normalize();
      final b = t.cross(a);
      final rr = ring[i].$2;
      return [
        for (var q = 0; q < k; q++)
          c +
              a * (math.cos(2 * math.pi * q / k) * rr) +
              b * (math.sin(2 * math.pi * q / k) * rr),
      ];
    }

    final circles = [for (var i = 0; i < ring.length; i++) circle(i)];
    final t = RatTex.tail;
    for (var i = 0; i + 1 < ring.length; i++) {
      final last = i + 2 == ring.length;
      final inside = (ring[i].$1 + ring[i + 1].$1) / 2;
      final w0 = ring[i].$3, w1 = ring[i + 1].$3;
      final u0 = ring[i].$4, u1 = ring[i + 1].$4;
      for (var q = 0; q < k; q++) {
        final q1 = (q + 1) % k;
        // (v round: 0.5 on top.)
        final v0 = 0.5 + q / k, v1 = 0.5 + (q + 1) / k;
        double wrap(double v) => v > 1 ? v - 1 : v;
        if (last) {
          // (Closed to a point at the tip.)
          tm.face(
            [circles[i][q], circles[i][q1], ring[i + 1].$1],
            [t.at(u0, wrap(v0)), t.at(u0, wrap(v1)), t.at(1, wrap(v0))],
            inside: inside - (ring[i + 1].$1 - ring[i].$1) * 0.4,
            weights: [w0, w0, w1],
          );
        } else {
          tm.face(
            [
              circles[i][q],
              circles[i][q1],
              circles[i + 1][q1],
              circles[i + 1][q],
            ],
            [
              t.at(u0, wrap(v0)),
              t.at(u0, wrap(v1)),
              t.at(u1, wrap(v1)),
              t.at(u1, wrap(v0)),
            ],
            inside: inside,
            weights: [w0, w0, w1, w1],
          );
        }
      }
    }
    piece('tail', 'tail1', tm);
    // Tufts: a brush at the tip (tufted), fur all along (bushy).
    final fromI = s.tail == 'tufted'
        ? 3
        : s.tail == 'bushy'
        ? 0
        : 99;
    for (var i = fromI; i < 5; i++) {
      final jn = RatRig.tailJoints[i];
      final fm = Mesher(rig.bind[jn]!);
      final a = pts[i], b = pts[i + 1];
      final dir = (b - a).normalized();
      final count = s.tail == 'tufted' ? (i == 4 ? 9 : 5) : 7;
      final len = (s.tail == 'tufted' ? 0.09 : 0.045) * u;
      for (var q = 0; q < count; q++) {
        final f = (q + 0.5) / count;
        // (Up and to the sides only: the tail lies on the ground.)
        final ang = -1.45 + 2.9 * ((q * 0.618 + 0.2) % 1.0);
        final out =
            up * math.cos(ang) + dir.cross(up).normalized() * math.sin(ang);
        final r = radii[i] + (radii[i + 1] - radii[i]) * f;
        spikeAt(
          fm,
          a + (b - a) * f + out * (r * 0.6),
          out,
          -dir * -1.0,
          len * (0.8 + 0.4 * ((q * 0.37) % 1.0)),
          (s.tail == 'tufted' ? 0.016 : 0.012) * u,
          RatTex.tuft,
        );
      }
      piece('tuft${i + 1}', jn, fm);
    }
  }

  // Moves, baked.
  final low = _lowPoints(pieces, rig);
  final stance = _Stance(rig, low);
  final clips = <MonsterClip>[
    for (final mv in ratMoves) _bake(rig, mv, low, stance),
  ];

  // Attach points.
  final mouthAt =
      Vector3(0, s.mouthY(0.7), s.head.point(0.7, 0).z) - s.headJoint;
  final attach = [
    MonsterAttach('mouth', 'head', mouthAt),
    MonsterAttach('core', 'body', s.torso.centre.clone()),
    MonsterAttach(
      'head_top',
      'head',
      s.head.point(-0.4, 0) - s.headJoint + Vector3(0, 0.1 * hu, 0),
    ),
    MonsterAttach(
      'back',
      'body',
      s.torso.point(0, 0) + Vector3(0, 0.02 * u, 0),
    ),
    MonsterAttach('tail_tip', 'tail5', s.tailPoints.last - s.tailPoints[4]),
    MonsterAttach('hand_L', 'handL', s.front.toe - s.front.low),
    MonsterAttach('hand_R', 'handR', RatSpec.mirror(s.front.toe - s.front.low)),
  ];

  final scale = look.textureScale;
  final page = paintRatPage(s, scale);
  final model = MonsterModel(
    design: s.design,
    look: look,
    joints: [
      for (final j in rig.joints) MonsterJoint(j, rig.parent[j], rig.bind[j]!),
    ],
    pieces: pieces,
    page: page,
    pageSize: (ratPageTexels * scale).round(),
    clips: clips,
    attach: attach,
    facts: {},
  );
  final (_, hi) = model.bounds;
  final noseZ = s.head.point(1, 0).z, rumpZ = s.torso.point(-1, 0).z;
  var tailLen = 0.0;
  if (s.tail != 'none') {
    for (var i = 1; i < s.tailPoints.length; i++) {
      tailLen += (s.tailPoints[i] - s.tailPoints[i - 1]).length;
    }
  }
  model.facts.addAll({
    'rig': 'rat',
    'bodyLength': noseZ - rumpZ,
    'tailLength': tailLen,
    'height': hi.y,
    'shoulderHeight': body.y + s.front.top.y,
    'legs': s.legs,
    'tail': s.tail,
    'coat': s.coat,
    'sizeClass': u < 0.15
        ? 'tiny'
        : u < 0.35
        ? 'small'
        : u < 0.7
        ? 'medium'
        : 'large',
  });
  return model;
}

/// The nose pad on the muzzle's tip, facing forward and a little down.
void _nose(Mesher m, RatSpec s, Vector3 body) {
  final c = s.noseAt + body;
  final n = s.noseSize, hu = s.hu;
  final front = Vector3(0, -0.25, 1).normalized();
  final x = Vector3(1, 0, 0);
  final upN = front.cross(x).normalized() * -1;
  final sort = front * (0.12 * hu);
  // (An outline round the pad: wider on top, a point under it; broad
  // ones wider, split ones notched on top.)
  const k = 10;
  final pts = <Vector3>[];
  final uv = <(double, double)>[];
  final (wk, hk) = switch (s.noseKind) {
    'button' => (1.0, 0.95),
    'broad' => (1.35, 0.75),
    'split' => (1.1, 0.85),
    _ => (1.0, 0.8),
  };
  for (var i = 0; i < k; i++) {
    final a = 2 * math.pi * i / k;
    var r = 1.0;
    final sy = math.sin(a);
    if (s.noseKind != 'button' && sy < 0) r *= 1 - 0.35 * sy * sy;
    if (s.noseKind == 'split' && sy > 0.9) r *= 0.75;
    final px = math.cos(a) * r * wk * n / 2;
    final py = sy * r * hk * n / 2;
    pts.add(c + x * px + upN * py);
    uv.add((0.5 + 0.5 * math.cos(a) * r, 0.5 - 0.5 * sy * r));
  }
  _plate(m, pts, front, 0.25 * n + 0.04 * hu, RatTex.nose, uv, sort: sort);
}

/// Points that can touch the ground: each rigid piece's corners (joint
/// space), each skinned piece's corners with their weights (the rat's
/// space).
class _Low {
  final rigid = <String, List<Vector3>>{};
  final skinned = <(Vector3, List<(String, double)>)>[];
}

_Low _lowPoints(List<MonsterPiece> pieces, RatRig rig) {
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

/// The lowest point of the rat in [world] (joint matrices).
double _lowest(RatRig rig, Map<String, Matrix4> world, _Low l) {
  var lo = double.infinity;
  l.rigid.forEach((j, points) {
    final w = world[j]!;
    for (final v in points) {
      lo = math.min(lo, w.transformed3(v).y);
    }
  });
  for (final (p, ws) in l.skinned) {
    var y = 0.0;
    for (final (j, wt) in ws) {
      y += world[j]!.transformed3(p - rig.bind[j]!).y * wt;
    }
    lo = math.min(lo, y);
  }
  return lo;
}

/// The lowest corner of [parts] only (rigid pieces) in [world].
double _lowestOf(Map<String, Matrix4> world, _Low l, Iterable<String> parts) {
  var lo = double.infinity;
  for (final j in parts) {
    for (final v in l.rigid[j] ?? const <Vector3>[]) {
      lo = math.min(lo, world[j]!.transformed3(v).y);
    }
  }
  return lo;
}

/// The points of [l] on the tail past its root (raising the tail clears
/// them), or all the others.
_Low _tailPart(_Low l, RatRig rig, {required bool tail}) {
  final root = rig.bind['tail1']!, r = rig.spec.tailRadii.first * 3;
  bool past(String joint, Vector3 at) =>
      RatRig.tailJoints.contains(joint) && at.distanceTo(root) > r;
  final out = _Low();
  l.rigid.forEach((j, points) {
    final own = [
      for (final v in points)
        if (past(j, v + rig.bind[j]!) == tail) v,
    ];
    if (own.isNotEmpty) out.rigid[j] = own;
  });
  for (final v in l.skinned) {
    if (v.$2.any((w) => past(w.$1, v.$1)) == tail) out.skinned.add(v);
  }
  return out;
}

/// The battle idle's first key, on the ground: where the moves that
/// stand on their paws ([RatMove.stand]) start and end, and where each
/// paw is planted then.
class _Stance {
  _Stance(RatRig rig, this.low)
    : body = _tailPart(low, rig, tail: false),
      tail = _tailPart(low, rig, tail: true) {
    final idle = ratMove('battleIdle')!;
    final pose = idle.pose(rig, 0, idle.duration(rig.spec));
    final ground = 0.002 * rig.spec.u;
    final world = _set(rig, pose, low, ground);
    this.pose = pose;
    gap = _lowest(rig, world, body) - ground;
    for (final j in paws) {
      final at = world[j]!.getTranslation();
      final down = _lowestOf(world, low, [j]) - ground;
      final way = Quaternion.fromRotation(world[j]!.getRotation());
      place[j] = (at, down, way);
    }
  }
  static const paws = ['handL', 'handR', 'footL', 'footR'];
  final _Low low, body, tail;
  late final RatPose pose;
  double get height => pose.offset.y;

  /// How far all of it but its tail is off the ground.
  late final double gap;

  /// Each paw's joint, how far its sole is off the ground, and how it
  /// lies.
  final place = <String, (Vector3, double, Quaternion)>{};
}

/// Sets [pose] down (or up) so its lowest point in [low] is at [target];
/// its joints then.
Map<String, Matrix4> _set(RatRig rig, RatPose pose, _Low low, double target) {
  var world = rig.world(pose);
  for (var k = 0; k < 4; k++) {
    final lo = _lowest(rig, world, low);
    if ((lo - target).abs() < 1e-5 * rig.spec.u) break;
    pose.offset.y -= lo - target;
    world = rig.world(pose);
  }
  return world;
}

/// One key of a move that stands on its paws: [pose] (its offset from
/// where the battle idle stands), the paws [f] plants, how high it hops,
/// and how far it has settled onto its paws (0 at the move's ends).
class _Standing {
  _Standing(this.rig, this.pose, this.f, this.st, this.lift, this.settled);
  final RatRig rig;
  final RatPose pose;
  final RatFooting f;
  final _Stance st;
  final double lift, settled;

  late final u = rig.spec.u, ground = 0.002 * u;
  late final weight = {
    'handL': f.handL,
    'handR': f.handR,
    'footL': f.footL,
    'footR': f.footR,
  };
  late final most = weight.values.reduce(math.max);

  /// The pose with [q] of its lean and crouch, its planted paws reaching
  /// for their spots, raised off the ground if a knee would go through
  /// it; and how far that leaves a paw off its spot.
  (RatPose, double) _at(double q) {
    // (Its idle can rest on its tail, the paws just off the ground: they
    // come down, the hind ones further as they take all its weight.)
    final sink = settled * st.gap;
    final alone = settled * (1 - math.min(f.handL, f.handR));
    final from = st.pose;
    final want = pose.offset + Vector3(0, st.height - sink, 0);
    final rest = from.offset + Vector3(0, -sink, f.along);
    final p = pose.copyWith(
      offset: rest + (want - rest) * q,
      yaw: from.yaw + (pose.yaw - from.yaw) * q,
      pitch: from.pitch + (pose.pitch - from.pitch) * q,
      roll: from.roll + (pose.roll - from.roll) * q,
      spine: from.spine + (pose.spine - from.spine) * q,
      spineYaw: from.spineYaw + (pose.spineYaw - from.spineYaw) * q,
      spineRoll: from.spineRoll + (pose.spineRoll - from.spineRoll) * q,
      headPitch: from.headPitch + (pose.headPitch - from.headPitch) * q,
      headYaw: from.headYaw + (pose.headYaw - from.headYaw) * q,
      headRoll: from.headRoll + (pose.headRoll - from.headRoll) * q,
    );
    if (most < 1) {
      // In the air, or on its way up or down.
      final air = p.copyWith();
      _set(rig, air, st.body, ground + lift);
      if (most <= 0) return (air, 0);
      p.offset.y += (air.offset.y - p.offset.y) * (1 - most);
    }
    var best = (p, double.infinity);
    for (var k = 0; k < 6; k++) {
      final world = rig.world(p);
      final legs = <String, RatLegPose>{};
      var off = 0.0;
      for (final j in _Stance.paws) {
        final hind = j.startsWith('foot'), left = j.endsWith('L');
        final own = hind
            ? (left ? p.hindL : p.hindR)
            : (left ? p.frontL : p.frontR);
        final w = weight[j]!;
        if (w <= 0) {
          legs[j] = own;
          continue;
        }
        final (spot, down, lie) = st.place[j]!;
        final (l, miss) = rig.reach(
          world[hind ? 'body' : 'chest']!,
          spot +
              Vector3(
                0,
                hind ? -sink - (down - st.gap) * alone : -sink,
                f.along,
              ),
          lie,
          hind: hind,
          left: left,
        );
        legs[j] = own.lerp(l, w);
        if (w >= 1) off = math.max(off, miss.length);
      }
      final stood = p.copyWith(
        frontL: legs['handL'],
        frontR: legs['handR'],
        hindL: legs['footL'],
        hindR: legs['footR'],
      );
      final under = ground - _lowest(rig, rig.world(stood), st.body);
      best = (stood, math.max(off, under));
      if (under < 1e-4 * u) break;
      p.offset.y += under * (k < 3 ? 1.05 : 2);
    }
    return best;
  }

  /// How much of its crouch or lean these legs can make (0..1).
  double able() {
    if (most < 1 || _at(1).$2 <= 1e-3 * u) return 1;
    var a = 0.0, b = 1.0;
    for (var k = 0; k < 8; k++) {
      final mid = (a + b) / 2;
      if (_at(mid).$2 > 1e-3 * u) {
        b = mid;
      } else {
        a = mid;
      }
    }
    return a;
  }

  /// The pose with [q] of its crouch or lean, set on the ground (or above
  /// it), its tail clear of it.
  RatPose at(double q) {
    // (Now and then a little less of it reaches where more did not.)
    var (out, off) = _at(q);
    for (
      var k = q - 0.03;
      most >= 1 && off > 1e-3 * u && k > -0.03;
      k -= 0.03
    ) {
      final (p, o) = _at(math.max(0, k));
      if (o < off) (out, off) = (p, o);
    }
    final high = most < 1 ? lift : st.gap * (1 - settled);
    final low = _lowest(rig, rig.world(out), st.body) - ground - high;
    if (most < 1 || low > 1e-3 * u || low < -1e-4 * u) {
      _set(rig, out, st.body, ground + high);
    }
    double tailLow(RatPose p) => _lowest(rig, rig.world(p), st.tail);
    final clear = ground + lift - 1e-5 * u;
    if (tailLow(out) < clear) {
      var a = out.tailLift, b = a + 1.2;
      for (var k = 0; k < 14; k++) {
        final mid = (a + b) / 2;
        if (tailLow(out.copyWith(tailLift: mid)) < clear) {
          a = mid;
        } else {
          b = mid;
        }
      }
      out = out.copyWith(tailLift: b);
    }
    return out;
  }
}

/// The poses of a move that stands on its paws, at [shares] of it: each
/// with as much of its lean as its legs can make, easing in and out of
/// where they cannot make it all.
List<RatPose> _standAll(
  RatRig rig,
  RatMove mv,
  _Stance st,
  List<double> shares,
) {
  final s = rig.spec, duration = mv.duration(s);
  final keys = [
    for (final k in shares)
      _Standing(
        rig,
        mv.pose(rig, k * duration, duration),
        mv.stand!(s, k),
        st,
        mv.lift?.call(s, k) ?? 0,
        math.min(1.0, math.min(k, 1 - k) / 0.1),
      ),
  ];
  final q = [for (final k in keys) k.able()];
  const step = 0.12;
  for (var i = 1; i < q.length; i++) {
    q[i] = math.min(q[i], q[i - 1] + step);
  }
  for (var i = q.length - 2; i >= 0; i--) {
    q[i] = math.min(q[i], q[i + 1] + step);
  }
  return [for (final (i, k) in keys.indexed) k.at(q[i])];
}

/// How much further a rat lying on its side ([end]: how its fall ends)
/// tips, by the least that does, for its hip to lie on the ground as well:
/// one whose head is wider than its body would lie on its cheek alone, its
/// body up in the air. Null where it lies on its body as it is.
RatPose? _hipDown(RatRig rig, RatPose end, _Low low) {
  final u = rig.spec.u;
  final body = _tailPart(low, rig, tail: false);
  final tail = _tailPart(low, rig, tail: true);
  final trunk = _Low()..skinned.addAll(body.skinned);
  body.rigid.forEach((j, points) {
    if (const {'head', 'jaw', 'earL', 'earR'}.contains(j)) return;
    trunk.rigid[j] = points;
  });
  // (Its tail is not to lift as it does when it rears up.)
  RatPose more(double by, [double sway = 0]) =>
      RatPose(pitch: by, tailLift: -0.9 * by, tailSway: sway);
  double gap(double by) {
    final world = rig.world(end + more(by));
    return _lowest(rig, world, trunk) - _lowest(rig, world, body);
  }

  if (gap(0) <= 0.02 * u) return null;
  var under = 0.0, by = 0.0;
  while (by < 0.9 && gap(by) > 0.004 * u) {
    under = by;
    by += 0.05;
  }
  for (var k = 0; k < 8; k++) {
    final m = (under + by) / 2;
    if (gap(m) <= 0.004 * u) {
      by = m;
    } else {
      under = m;
    }
  }
  // Its tail swung clear of the ground from there, the least that does.
  bool clear(double sway) {
    final world = rig.world(end + more(by, sway));
    return tail.rigid.isEmpty && tail.skinned.isEmpty ||
        _lowest(rig, world, tail) >= _lowest(rig, world, body);
  }

  for (var k = 0; k <= 30; k++) {
    for (final way in const [1, -1]) {
      if (clear(way * k * 0.03)) return more(by, way * k * 0.03);
    }
  }
  return more(by);
}

MonsterClip _bake(RatRig rig, RatMove mv, _Low low, _Stance stance) {
  final s = rig.spec;
  final duration = mv.duration(s);
  final n = (duration * monsterClipFps).ceil();
  final times = Float32List(n + 1);
  final rot = <String, Float32List>{
    for (final j in rig.joints) j: Float32List((n + 1) * 4),
  };
  final place = Float32List((n + 1) * 3);
  final prev = <String, Quaternion>{};
  final stood = mv.stand == null
      ? null
      : _standAll(rig, mv, stance, [
          for (var i = 0; i <= n; i++)
            math.min(1.0, i / monsterClipFps / duration),
        ]);
  final tip = mv.id == 'ko'
      ? _hipDown(rig, mv.pose(rig, duration, duration), low)
      : null;
  for (var i = 0; i <= n; i++) {
    final t = math.min(duration, i / monsterClipFps);
    times[i] = t;
    // (A loop's last key is its first.)
    final at = mv.loop && i == n ? 0.0 : t;
    var pose = stood?[i] ?? mv.pose(rig, at, duration);
    if (tip != null) {
      final k = ((at / duration - 0.25) / 0.4).clamp(0.0, 1.0);
      pose += RatPose().lerp(tip, k * k * (3 - 2 * k));
    }
    // On the ground (its lowest point just on it), or hopping above it.
    final target = 0.002 * s.u + (mv.lift?.call(s, at / duration) ?? 0);
    for (var k = 0; stood == null && k < 3; k++) {
      final lo = _lowest(rig, rig.world(pose), low);
      if ((lo - target).abs() < 1e-4 * s.u) break;
      pose.offset.y -= lo - target;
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
  final (speed, offset) = ratRoot(s, mv.id);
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
