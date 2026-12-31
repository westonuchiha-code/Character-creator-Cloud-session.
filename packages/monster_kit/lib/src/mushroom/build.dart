/// Builds a walking mushroom, faceted like the characters (every face
/// flat, the light baked into it, detail painted): the stem one skinned
/// piece that bends and squashes between its three joints, with its
/// eyes, collar, skirt, cup and shag going with it; the cap rigid on its
/// joint with what sits on and hangs from it; a net veil on a joint of
/// its own; arms and legs a rigid piece a joint, a knuckle at each so no
/// gap opens as they bend.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart' show FacetLook, TexRect;
import 'package:engine3d/engine3d.dart';

import '../design.dart';
import '../elements.dart';
import '../mesher.dart';
import '../model.dart';
import 'moves.dart';
import 'paint.dart';
import 'rig.dart';
import 'spec.dart';

double _hash(int a, int b) {
  var h = a * 374761393 + b * 668265263;
  h = (h ^ (h >> 13)) * 1274126177;
  h = h ^ (h >> 16);
  return (h & 0xFFFF) / 65535.0;
}

/// [d] as plain data (pure: run it with `runInBackground`). Without
/// [moves] its clips are left out (quick fitting checks).
MonsterModel buildMushroomModel(
  MonsterDesign d,
  FacetLook look, {
  bool moves = true,
}) {
  final s = MushroomSpec(d);
  final rig = MushroomRig(s);
  final u = s.u;
  final pieces = <MonsterPiece>[];
  void piece(String name, String joint, Mesher m) {
    if (m.triangles == 0) return;
    pieces.add(MonsterPiece(name, joint, m.build(), skin: m.skin()));
  }

  final up = Vector3(0, 1, 0);

  // ------------------------------------------------------------- stem
  final sm = Mesher(rig.bodyRest, joint: 'body');
  // (Nine sides: a flat one at the front for the face, the seam behind.)
  const sk = 9;
  double sa(int k) => -math.pi + 2 * math.pi * k / sk;
  final tallStem = s.yTop - s.yLow;
  double sv(double y) => ((s.yTop - y) / tallStem).clamp(0.0, 1.0);
  final rb = s.stemRings.first.$2;
  final rTop = s.stemRings.last.$2;
  final rings = <(double, double)>[
    (s.y0 - 0.12 * rb, 0.62 * rb),
    ...s.stemRings,
    (s.yTop + 0.1 * u, rTop * 0.85),
  ];
  for (var i = 0; i + 1 < rings.length; i++) {
    final (ya, ra) = rings[i];
    final (yb, rr) = rings[i + 1];
    final wa = s.stemWeights(ya), wb = s.stemWeights(yb);
    for (var k = 0; k < sk; k++) {
      sm.face(
        [
          mushAt(ra, sa(k), ya),
          mushAt(ra, sa(k + 1), ya),
          mushAt(rr, sa(k + 1), yb),
          mushAt(rr, sa(k), yb),
        ],
        [
          MushTex.stem.at(k / sk, sv(ya)),
          MushTex.stem.at((k + 1) / sk, sv(ya)),
          MushTex.stem.at((k + 1) / sk, sv(yb)),
          MushTex.stem.at(k / sk, sv(yb)),
        ],
        inside: Vector3(0, (ya + yb) / 2, 0),
        weights: [wa, wa, wb, wb],
      );
    }
  }
  // Its rounded foot.
  {
    final (ya, ra) = rings.first;
    final w = s.stemWeights(ya);
    for (var k = 0; k < sk; k++) {
      sm.face(
        [
          mushAt(ra, sa(k), ya),
          mushAt(ra, sa(k + 1), ya),
          Vector3(0, s.yLow, 0),
        ],
        [
          MushTex.stem.at(k / sk, sv(ya)),
          MushTex.stem.at((k + 1) / sk, sv(ya)),
          MushTex.stem.at((k + 0.5) / sk, 1),
        ],
        inside: Vector3(0, ya, 0),
        weights: [w, w, w],
      );
    }
  }

  /// A thin sheet turned round the stem through [outline] (radius,
  /// height), seen from both sides; [ragged]: its last ring's corners
  /// rise and fall by this much.
  void sheet(
    Mesher m,
    List<(double, double)> outline,
    TexRect tex,
    int sides, {
    double ragged = 0,
    Map<String, double> Function(double y)? weights,
  }) {
    Vector3 at(int i, int k) {
      final (r, y) = outline[i];
      final last = i == outline.length - 1 && ragged > 0;
      final yy = last ? y + ragged * (k.isEven ? 1 : -1) * 0.5 : y;
      return mushAt(r, -math.pi + 2 * math.pi * (k % sides) / sides, yy);
    }

    for (var i = 0; i + 1 < outline.length; i++) {
      final v0 = i / (outline.length - 1), v1 = (i + 1) / (outline.length - 1);
      for (var k = 0; k < sides; k++) {
        final pts = [at(i, k), at(i, k + 1), at(i + 1, k + 1), at(i + 1, k)];
        final uv = [
          tex.at(k / sides, v0),
          tex.at((k + 1) / sides, v0),
          tex.at((k + 1) / sides, v1),
          tex.at(k / sides, v1),
        ];
        final mid = (pts[0] + pts[1] + pts[2] + pts[3]) / 4.0;
        final axis = Vector3(0, mid.y, 0);
        final ws = weights == null ? null : [for (final p in pts) weights(p.y)];
        m.face(pts, uv, inside: axis, weights: ws);
        m.face(pts, uv, inside: mid + (mid - axis), weights: ws);
      }
    }
  }

  final collar = s.yCollar;
  if (collar != null) {
    sheet(
      sm,
      [
        (s.stemR(collar) * 0.96, collar),
        (s.stemR(collar) + 0.14 * u, collar - 0.035 * u),
        (s.stemR(collar) + 0.09 * u, collar - 0.09 * u),
      ],
      MushTex.ring,
      sk,
      ragged: 0.03 * u,
      weights: s.stemWeights,
    );
  }
  final skirt = s.ySkirt;
  if (skirt != null && s.ring == 'petals') {
    // Three rows of petals lapping over each other, the lowest longest.
    for (var row = 2; row >= 0; row--) {
      final y = skirt - s.skirtLength * 0.22 * row;
      sm.defaultWeights = s.stemWeights(y);
      final long = s.skirtLength * (0.62 + 0.1 * row) + 0.05 * u;
      final tex = row == 1 ? MushTex.spine : MushTex.shag;
      const n = 9;
      for (var j = 0; j < n; j++) {
        final a = 2 * math.pi * (j + (row.isEven ? 0.0 : 0.5)) / n;
        final n0 = mushAt(1, a, 0), across = mushAt(1, a + math.pi / 2, 0);
        final at = mushAt(s.stemR(y) * 0.97, a, y);
        final half = s.stemR(y) * math.pi / n * 1.25;
        final out = (0.1 + 0.02 * row) * u;
        final mid = at + n0 * out - Vector3(0, long * 0.45, 0);
        final low = mushAt(s.stemR(y - long), a, y - long) + n0 * (out * 1.25);
        final pts = [at, mid + across * half, low, mid - across * half];
        final uv = [
          tex.at(0.5, 0),
          tex.at(1, 0.5),
          tex.at(0.5, 1),
          tex.at(0.02, 0.5),
        ];
        final axis = Vector3(0, mid.y, 0);
        sm.face(pts, uv, inside: axis, sort: n0 * (0.04 * u));
        sm.face(pts, uv, inside: mid + n0 * u);
      }
    }
    sm.defaultWeights = null;
  } else if (skirt != null) {
    final len = s.skirtLength;
    sheet(
      sm,
      [
        (s.stemR(skirt) * 0.96, skirt),
        (s.stemR(skirt - len * 0.5) + 0.11 * u, skirt - len * 0.5),
        (s.stemR(skirt - len) + 0.2 * u, skirt - len),
      ],
      MushTex.ring,
      sk,
      ragged: 0.05 * u,
      weights: s.stemWeights,
    );
  }
  final cup = s.yCup;
  if (cup != null) {
    final mid = (s.y0 + cup) / 2;
    sheet(
      sm,
      [(rb * 0.9, s.y0 - 0.06 * rb), (rb + 0.1 * u, mid), (rb + 0.17 * u, cup)],
      MushTex.cup,
      sk,
      ragged: 0.07 * u,
      weights: s.stemWeights,
    );
  }
  if (s.stem == 'shaggy') {
    // Tufts down its sides and back (the face stays clear).
    for (final (row, f) in const [0.2, 0.42, 0.62, 0.84].indexed) {
      final y = s.y0 + f * s.stemHeight;
      for (final a in const [1.25, 2.1, math.pi, -2.1, -1.25]) {
        final aa = a + (row.isEven ? 0.0 : 0.4);
        sm.defaultWeights = s.stemWeights(y);
        spikeAt(
          sm,
          mushAt(s.stemR(y) * 0.94, aa, y),
          s.stemNormal(y, aa),
          Vector3(0, -1, 0),
          0.13 * u,
          0.05 * u,
          MushTex.shag,
        );
      }
    }
    sm.defaultWeights = null;
  }
  for (final e in s.eyes.where((e) => !e.onCap)) {
    sm.defaultWeights = s.stemWeights(e.at.y);
    if (e.bulging) {
      // (An eye wider than the stem: it stands out of it in a socket.)
      knuckleAt(
        sm,
        e.at - e.normal * (e.radius * 0.45),
        e.normal,
        e.radius * 1.04,
        MushTex.plain,
      );
    }
    eyeDome(
      sm,
      e.at,
      e.normal,
      e.radius,
      e.at.x > 1e-6 ? MushTex.eyeMirrored : MushTex.eye,
    );
  }
  sm.defaultWeights = null;
  if (s.mouth == 'scream') {
    // Two long fangs and small teeth above, a row of small ones below.
    final r = s.stemR(s.yMouth);
    final mh = math.max(r, 0.15 * u), mw = math.max(r, math.min(mh, 1.3 * r));
    for (final (x, upper, long) in const [
      (-0.24, true, 0.36),
      (0.24, true, 0.36),
      (-0.37, true, 0.15),
      (-0.09, true, 0.14),
      (0.09, true, 0.14),
      (0.37, true, 0.15),
      (-0.3, false, 0.2),
      (-0.1, false, 0.12),
      (0.1, false, 0.12),
      (0.3, false, 0.2),
    ]) {
      final (top, bottom) = mushScream(x);
      final y = s.yMouth + (upper ? top : bottom) * mh;
      final a = x * mw / r;
      sm.defaultWeights = s.stemWeights(y);
      // (Along the skin, which may bulge below it.)
      final from = mushAt(s.stemR(y) * 1.01, a, y);
      final to = y + (upper ? -1 : 1) * mh * long;
      final way = (mushAt(s.stemR(to) * 1.06, a, to) - from).normalized();
      spikeAt(
        sm,
        from,
        // (A spike's tip falls a third of a right angle to its lean.)
        way * 0.84 + s.stemNormal(y, a) * 0.54,
        way,
        mh * long,
        mh * (0.03 + 0.09 * long),
        MushTex.fang,
      );
    }
    sm.defaultWeights = null;
  }
  if (s.mouth == 'maw') {
    // Its teeth, long and short, standing out of the torn edge.
    for (var i = 0; i < 11; i++) {
      final upper = i.isEven;
      final x = -0.7 + 0.14 * i;
      final (top, bottom) = mushMaw(x);
      final r = s.stemR(s.yMouth);
      final mh = math.max(r, 0.15 * u);
      final y = s.yMouth + (upper ? top : bottom) * mh;
      final a = x * math.max(r, math.min(mh, 1.3 * r)) / r;
      sm.defaultWeights = s.stemWeights(y);
      final way = Vector3(0, upper ? -1 : 1, 0);
      spikeAt(
        sm,
        mushAt(s.stemR(y) * 1.01, a, y),
        s.stemNormal(y, a) * 0.7 + way,
        way,
        mh * (0.24 + 0.12 * _hash(i, 41)) * (1 - 0.35 * x.abs()),
        mh * 0.055,
        MushTex.fang,
      );
    }
    sm.defaultWeights = null;
  }
  if (s.thorns != 'none') {
    // Hooked thorns up its sides and back (the face stays clear).
    for (final (row, f) in const [0.1, 0.36, 0.62, 0.88].indexed) {
      final y = s.y0 + f * s.stemHeight;
      for (final a in const [1.35, 2.3, -2.3, -1.35]) {
        final aa = a + (row.isEven ? 0.0 : 0.42);
        sm.defaultWeights = s.stemWeights(y);
        spikeAt(
          sm,
          mushAt(s.stemR(y) * 0.95, aa, y),
          s.stemNormal(y, aa),
          up,
          (0.22 + 0.1 * _hash(row, (a * 10).round())) * u,
          0.06 * u,
          MushTex.thorn,
        );
      }
    }
    sm.defaultWeights = null;
  }
  if (s.growth == 'feelers') {
    // Thick feelers hanging from under its mouth, or down both sides of one
    // as tall as its face, curling out at the ends.
    final tall = s.mouth == 'scream';
    final r = s.stemR(s.yMouth);
    final under = switch (s.mouth) {
      'maw' => 0.36,
      'none' || 'scream' => 0.0,
      _ => 0.16,
    };
    final y = math.max(
      s.y0 + 0.2 * s.stemHeight,
      s.yMouth - under * math.max(r, 0.15 * u) - 0.02 * u,
    );
    sm.defaultWeights = s.stemWeights(y);
    for (final (i, a)
        in (tall
                ? const [-1.3, -0.98, -0.68, 0.72, 1.02, 1.34]
                : const [-0.95, -0.5, -0.02, 0.46, 0.9])
            .indexed) {
      // (No lower than its foot: it sits down on that.)
      final long = math.min(
        (0.34 + 0.18 * _hash(i, 53)) * u,
        (y - s.y0) / 0.92,
      );
      final n = mushAt(1, a, 0), side = mushAt(1, a + math.pi / 2, 0);
      final curl = i.isEven ? 1.0 : -1.0;
      final at = mushAt(s.stemR(y) * 0.96, a, y);
      // (Out over the belly as it bulges.)
      Vector3 down(double f, double out) =>
          mushAt(math.max(s.stemR(y), s.stemR(y - long * f)), a, y - long * f) +
          n * (out * u);
      final th = (0.066 - 0.012 * (a.abs() * 1.5)) * u;
      tubeAlong(
        sm,
        [
          at,
          down(0.4, 0.07),
          down(0.85, 0.07) + side * (curl * 0.03 * u),
          down(0.92, 0.14) + side * (curl * 0.1 * u),
          down(0.68, 0.16) + side * (curl * 0.13 * u),
        ],
        [th * 1.2, th, th * 0.8, th * 0.55, 0],
        side,
        4,
        MushTex.armLower,
      );
    }
    sm.defaultWeights = null;
  }
  piece('stem', 'body', sm);

  // -------------------------------------------------------------- cap
  final capAt = s.capJoint;
  final cm = Mesher(capAt);
  final ck = s.capSides;
  double ca(int k) => -math.pi + 2 * math.pi * k / ck;
  (double, double) capUv(double t, double a) => MushTex.cap.at(
    0.5 + 0.48 * t * math.sin(a),
    0.5 + 0.48 * t * math.cos(a),
  );
  final top = s.capTop, along = s.capAlong;
  var capLow = double.infinity, capHigh = -double.infinity;
  for (final (_, y) in [...top, ...s.capUnder]) {
    capLow = math.min(capLow, y);
    capHigh = math.max(capHigh, y);
  }
  // (Tops that only face up and out are told inside from below; a ball
  // or a tall head from its own middle.)
  final round = s.cap == 'puffball' || s.cap == 'morel' || s.cap == 'shaggy';
  Vector3 within(double y) => round
      ? s.capPoint(0, y, 0, 0)
      : s.capPoint(0, capLow - 0.3 * s.capR, 0, 0);
  for (var i = 0; i + 1 < top.length; i++) {
    final (r0, y0) = top[i];
    final (r1, y1) = top[i + 1];
    final t0 = along[i], t1 = along[i + 1];
    for (var k = 0; k < ck; k++) {
      final a0 = ca(k), a1 = ca(k + 1);
      final pts = [
        if (r0 > 1e-9) s.capPoint(r0, y0, a0, t0),
        s.capPoint(r0, y0, r0 > 1e-9 ? a1 : (a0 + a1) / 2, t0),
        s.capPoint(r1, y1, a1, t1),
        s.capPoint(r1, y1, a0, t1),
      ];
      final uv = [
        if (r0 > 1e-9) capUv(t0, a0),
        capUv(t0, r0 > 1e-9 ? a1 : (a0 + a1) / 2),
        capUv(t1, a1),
        capUv(t1, a0),
      ];
      cm.face(
        pts,
        uv,
        // (A bent point is told from its own bent middle.)
        inside: s.cap == 'witch'
            ? s.capPoint(0, (y0 + y1) / 2 - 0.1 * s.capR, 0, (t0 + t1) / 2)
            : within((y0 + y1) / 2),
      );
    }
  }
  // The lip and the underside, in to the stem.
  final under = [top.last, ...s.capUnder];
  final rimR = top.last.$1, inR = under.last.$1;
  (double, double) underUv(double r, double a) {
    final out = ((r - inR) / math.max(1e-9, rimR - inR)).clamp(0.0, 1.0);
    // (The stem's edge is part way out on the round map, so the blades
    // of the gills have texels to be drawn with all the way in.)
    final at = 0.48 * (mushUnderInner + (1 - mushUnderInner) * out);
    return MushTex.under.at(0.5 + at * math.sin(a), 0.5 + at * math.cos(a));
  }

  final above = s.capPoint(0, capHigh + s.capR, 0, 0);
  for (var i = 0; i + 1 < under.length; i++) {
    final (r0, y0) = under[i];
    final (r1, y1) = under[i + 1];
    for (var k = 0; k < ck; k++) {
      final a0 = ca(k), a1 = ca(k + 1);
      cm.face(
        [
          s.capPoint(r0, y0, a0, 1),
          s.capPoint(r0, y0, a1, 1),
          s.capPoint(r1, y1, a1, 1),
          s.capPoint(r1, y1, a0, 1),
        ],
        i == 0
            ? [capUv(1, a0), capUv(1, a1), underUv(r1, a1), underUv(r1, a0)]
            : [
                underUv(r0, a0),
                underUv(r0, a1),
                underUv(r1, a1),
                underUv(r1, a0),
              ],
        inside: round ? within(math.max(y0, y1) + 0.1 * s.capR) : above,
      );
    }
  }
  if (s.under == 'teeth') {
    final (r0, y0) = under[1];
    final (r1, y1) = under.length > 2 ? under[2] : under[1];
    final r = (r0 + r1) / 2 * (under.length > 2 ? 1 : 0.85);
    final y = (y0 + y1) / 2;
    for (var k = 0; k < 10; k++) {
      final a = 2 * math.pi * (k + 0.5) / 10;
      spikeAt(
        cm,
        s.capPoint(r, y, a, 1),
        Vector3(0, -1, 0),
        mushAt(1, a, 0),
        0.13 * s.capR,
        0.045 * s.capR,
        MushTex.tooth,
      );
    }
  }
  if (s.cap == 'shaggy') {
    // The mop: tufts hanging all over it.
    for (final (row, (t, n)) in const [
      (1.0, 10),
      (0.8, 8),
      (0.55, 6),
    ].indexed) {
      for (var k = 0; k < n; k++) {
        final a = 2 * math.pi * (k + (row.isEven ? 0.0 : 0.5)) / n;
        final out = (s.capNormal(t, a) * 0.5 + Vector3(0, -1, 0)).normalized();
        spikeAt(
          cm,
          s.capAt(t, a) - s.capNormal(t, a) * (0.02 * s.capR),
          out,
          Vector3(0, -1, 0),
          0.24 * s.capR,
          0.075 * s.capR,
          MushTex.shag,
        );
      }
    }
  }
  for (final e in s.eyes.where((e) => e.onCap)) {
    eyeDome(cm, e.at, e.normal, e.radius, MushTex.capEye, sink: 0.3);
  }
  final bit = math.max(s.capR, 0.6 * u);
  switch (s.topper) {
    case 'thorns':
      // A crown: long ones bent up and over, longest at the top.
      for (final (i, (t, a)) in s.topperSpots.indexed) {
        final n = s.capNormal(t, a);
        final at = s.capAt(t, a);
        final long = bit * (0.72 - 0.42 * t + 0.14 * _hash(i, 43));
        final way = (n + up * 0.35).normalized();
        final bend = (up * 0.8 - mushAt(0.5, a, 0)).normalized();
        tubeAlong(
          cm,
          [
            at - n * (0.04 * bit),
            at + way * (long * 0.5),
            at + way * (long * 0.85) + bend * (long * 0.3),
          ],
          [0.1 * bit, 0.062 * bit, 0],
          n.cross(Vector3(0.3, 0, 1)),
          4,
          MushTex.thorn,
        );
      }
    case 'eyes':
      // Eyes of every size, each in a fold of the cap.
      final eyeK = s.design.sizes['eyeSize'] ?? 1;
      for (final (i, (t, a)) in const [
        (0.42, 0.0),
        (0.68, 0.62),
        (0.7, -0.5),
        (0.5, 1.25),
        (0.46, -1.15),
        (0.76, 1.75),
        (0.72, -1.7),
        (0.5, 2.6),
        (0.6, -2.5),
        (0.3, 0.75),
      ].indexed) {
        final n = s.capNormal(t, a);
        final at = s.capAt(t, a);
        final r = bit * eyeK * (i == 0 ? 0.17 : 0.075 + 0.05 * _hash(i, 59));
        boilAt(cm, at - n * (r * 0.35), n, r * 1.25, MushTex.wart);
        eyeDome(cm, at + n * (r * 0.55), n, r, MushTex.capEye, sink: 0.3);
      }
    case 'boils':
      for (final (i, (t, a)) in s.topperSpots.indexed) {
        final n = s.capNormal(t, a);
        boilAt(
          cm,
          s.capAt(t, a),
          n,
          bit * (0.1 + 0.09 * _hash(i, 47)),
          MushTex.boil,
        );
      }
    case 'spikes':
      for (final (t, a) in s.topperSpots) {
        final n = s.capNormal(t, a);
        spikeAt(
          cm,
          s.capAt(t, a),
          n,
          Vector3(0, 1, 0),
          0.2 * bit,
          0.07 * bit,
          MushTex.spine,
        );
      }
    case 'warts':
      for (final (t, a) in s.topperSpots) {
        final n = s.capNormal(t, a);
        // A flat fleck stuck on the cap: a low six-sided button.
        final r = 0.1 * bit, h = 0.035 * bit;
        final at = s.capAt(t, a);
        var e1 = Vector3(1, 0, 0) - n * n.x;
        if (e1.length < 1e-4) e1 = Vector3(0, 0, 1) - n * n.z;
        e1.normalize();
        final e2 = n.cross(e1);
        Vector3 p(double rr, double hh, int j) {
          final b = 2 * math.pi * (j + 0.37 * t * 9) / 6;
          final wob =
              0.8 + 0.4 * _hash(j, (t * 100).round() + (a * 10).round());
          return at +
              n * hh +
              (e1 * math.sin(b) + e2 * math.cos(b)) * (rr * wob);
        }

        final inside = at - n * r;
        final sort = n * (r * 0.6);
        for (var j = 0; j < 6; j++) {
          cm.face(
            [
              p(r, -h * 0.4, j),
              p(r, -h * 0.4, j + 1),
              p(r * 0.6, h, j + 1),
              p(r * 0.6, h, j),
            ],
            [
              MushTex.wart.at(0.1, 0.9),
              MushTex.wart.at(0.9, 0.9),
              MushTex.wart.at(0.8, 0.4),
              MushTex.wart.at(0.2, 0.4),
            ],
            inside: inside,
            sort: sort,
          );
          cm.face(
            [p(r * 0.6, h, j), p(r * 0.6, h, j + 1), at + n * h],
            [
              MushTex.wart.at(0.2, 0.4),
              MushTex.wart.at(0.8, 0.4),
              MushTex.wart.at(0.5, 0.05),
            ],
            inside: inside,
            sort: sort,
          );
        }
      }
  }
  if (s.drips == 'drops') {
    for (final (t, a) in MushroomSpec.dropSpots) {
      final n = s.capNormal(t, a);
      final r = 0.055 * bit;
      knuckleAt(
        cm,
        s.capAt(t, a) + n * (r * 0.5),
        n,
        r,
        MushTex.drop,
        sort: n * r,
      );
    }
  } else if (s.drips == 'ink') {
    const n = 8;
    for (var k = 0; k < n; k++) {
      final a = 2 * math.pi * (k + 0.2 + 0.5 * _hash(k, 3)) / n;
      final rim = s.rimAt(a);
      final at = rim + (capAt - rim).normalized() * (0.04 * s.capR);
      final len = (0.2 + 0.3 * _hash(k, 7)) * bit;
      final w = 0.05 * bit;
      final end = at - Vector3(0, len, 0);
      tubeAlong(
        cm,
        [at + Vector3(0, w, 0), at - Vector3(0, len * 0.6, 0), end],
        [w * 0.9, w * 0.55, w * 0.9],
        mushAt(1, a, 0),
        4,
        MushTex.drip,
        pointed: false,
      );
      knuckleAt(cm, end, Vector3(0, -1, 0), w * 1.45, MushTex.drip);
    }
  }
  if (s.growth == 'branch') {
    // Fallen through the cap from side to side, twigs and leaves on it
    // (a piece of its own: a small picture is framed round the mushroom).
    final bm = Mesher(capAt);
    final y =
        (s.capAt(0.55, math.pi / 2).y + s.capAt(0.55, -math.pi / 2).y) / 2;
    final w = s.capR, z = capAt.z - 0.12 * w;
    Vector3 on(double x) => Vector3(
      x * w,
      y + (0.1 * x + 0.06 * math.sin(x * 4)) * w,
      z + 0.1 * x * w,
    );
    tubeAlong(
      bm,
      [on(-1.45), on(-0.8), on(0), on(0.75), on(1.5)],
      [0.035 * w, 0.06 * w, 0.075 * w, 0.06 * w, 0.02 * w],
      up,
      5,
      MushTex.briar,
      pointed: false,
    );
    final leaf = TexRect(
      MushTex.vine.x + 8,
      MushTex.vine.y,
      MushTex.vine.w / 2,
      MushTex.vine.h,
    );
    for (final (x, side, long) in const [
      (-1.2, 1.0, 0.42),
      (-0.98, -0.6, 0.3),
      (1.0, 1.0, 0.46),
      (1.28, -0.5, 0.3),
    ]) {
      final from = on(x);
      final way = Vector3(x.sign * 0.7, side, 0.35 * side).normalized();
      final tip = from + way * (long * w);
      tubeAlong(
        bm,
        [from, from + way * (long * w * 0.5) + up * (0.03 * w), tip],
        [0.028 * w, 0.02 * w, 0],
        Vector3(0, 0, 1),
        3,
        MushTex.briar,
      );
      for (final (f, turn) in const [(0.55, 1.0), (0.8, -1.0), (1.0, 0.0)]) {
        final root = from + way * (long * w * f);
        final d = (way + Vector3(0, 0.2, turn)).normalized();
        final cross = d.cross(up).normalized();
        final len = 0.2 * w;
        final fold = root + d * (len * 0.5) + up * (0.03 * w);
        for (final sgn in const [1.0, -1.0]) {
          final pts = [root, fold + cross * (sgn * 0.07 * w), root + d * len];
          final uv = [
            leaf.at(0.5, 0),
            leaf.at(sgn > 0 ? 1 : 0, 0.5),
            leaf.at(0.5, 1),
          ];
          final c = (pts[0] + pts[1] + pts[2]) / 3;
          bm.face(pts, uv, inside: c + up * w);
          bm.face(pts, uv, inside: c - up * w);
        }
      }
    }
    piece('branch', 'cap', bm);
  }
  piece('cap', 'cap', cm);

  // ------------------------------------------------------------- veil
  final hem = s.hemY;
  if (hem != null) {
    final vm = Mesher(capAt);
    const vk = 12;
    Vector3 ring(int row, int k) {
      final a = -math.pi + 2 * math.pi * (k % vk) / vk;
      if (row == 0) {
        final rim = s.rimAt(a);
        final inward = Vector3(-rim.x, 0, -rim.z);
        return rim + inward * 0.06 - Vector3(0, 0.01 * u, 0);
      }
      if (row == 1) return mushAt(s.veilR, a, s.rimLow - 0.07 * u);
      return mushAt(s.hemR, a, hem + (k.isEven ? 0.02 : -0.02) * u);
    }

    const vs = [0.0, 0.14, 1.0];
    for (var i = 0; i < 2; i++) {
      for (var k = 0; k < vk; k++) {
        final pts = [
          ring(i, k),
          ring(i, k + 1),
          ring(i + 1, k + 1),
          ring(i + 1, k),
        ];
        final uv = [
          MushTex.veil.at(k / vk, vs[i]),
          MushTex.veil.at((k + 1) / vk, vs[i]),
          MushTex.veil.at((k + 1) / vk, vs[i + 1]),
          MushTex.veil.at(k / vk, vs[i + 1]),
        ];
        final mid = (pts[0] + pts[1] + pts[2] + pts[3]) / 4.0;
        final axis = Vector3(0, mid.y, 0);
        vm.face(pts, uv, inside: axis);
        vm.face(pts, uv, inside: mid + (mid - axis));
      }
    }
    piece('veil', 'veil', vm);
  }

  /// A little cap on [at] along [dir], [r] wide and [h] tall.
  void littleCap(Mesher m, Vector3 at, Vector3 dir, double r, double h) {
    var e1 = Vector3(1, 0, 0) - dir * dir.x;
    if (e1.length < 1e-4) e1 = Vector3(0, 0, 1) - dir * dir.z;
    e1.normalize();
    final e2 = dir.cross(e1);
    const k = 6;
    Vector3 p(double rr, double hh, int j) {
      final a = 2 * math.pi * j / k;
      return at + dir * hh + (e1 * math.sin(a) + e2 * math.cos(a)) * rr;
    }

    (double, double) uv(double t, int j) => capUv(t, 2 * math.pi * j / k);
    final apex = at + dir * h;
    for (var j = 0; j < k; j++) {
      m.face(
        [apex, p(r * 0.62, h * 0.72, j + 1), p(r * 0.62, h * 0.72, j)],
        [uv(0, j), uv(0.5, j + 1), uv(0.5, j)],
        inside: at,
      );
      m.face(
        [
          p(r * 0.62, h * 0.72, j),
          p(r * 0.62, h * 0.72, j + 1),
          p(r, h * 0.2, j + 1),
          p(r, h * 0.2, j),
        ],
        [uv(0.5, j), uv(0.5, j + 1), uv(1, j + 1), uv(1, j)],
        inside: at,
      );
      m.face(
        [p(r, h * 0.2, j), p(r, h * 0.2, j + 1), at + dir * (h * 0.3)],
        [
          underUv(rimR, 2 * math.pi * j / k),
          underUv(rimR, 2 * math.pi * (j + 1) / k),
          underUv(inR, 2 * math.pi * (j + 0.5) / k),
        ],
        inside: at + dir * h,
      );
    }
  }

  // ---------------------------------------------------------- sprouts
  if (s.topper == 'sprouts') {
    for (final (i, (t, a)) in s.topperSpots.indexed) {
      final at = s.capAt(t, a);
      final dir = (s.capNormal(t, a) + Vector3(0, 1.2, 0)).normalized();
      final k = 1 - 0.18 * i;
      final h = s.sproutHeight * k, r = s.sproutR * k;
      final m = Mesher(at);
      tubeAlong(
        m,
        [at - dir * (0.03 * u), at + dir * (h * 0.4), at + dir * (h * 0.8)],
        [r * 0.34, r * 0.28, r * 0.26],
        Vector3(0, 0, 1),
        4,
        MushTex.plain,
        pointed: false,
      );
      littleCap(m, at + dir * (h * 0.62), dir, r, h * 0.55);
      piece(rig.sprouts[i], rig.sprouts[i], m);
    }
  }

  /// A rounded lump from [a] to [b], [r] across, flattened to [flat] of
  /// that toward [upward].
  void lump(
    Mesher m,
    Vector3 a,
    Vector3 b,
    double r,
    TexRect tex, {
    Vector3? upward,
    double flat = 1,
    int k = 6,
    List<double> shape = const [0.2, 0.86, 1, 0.74, 0.25],
  }) {
    final n = shape.length;
    tubeAlong(
      m,
      [for (var i = 0; i < n; i++) a + (b - a) * (i / (n - 1))],
      [for (final f in shape) f * r],
      upward ?? up,
      k,
      tex,
      pointed: false,
      flatUp: flat,
    );
  }

  /// A frill round a limb at [at], opening along [dir] from [r0] to
  /// [r1] wide over [len]: gills inside it, seen from both sides.
  void frill(
    Mesher m,
    Vector3 at,
    Vector3 dir,
    double r0,
    double r1,
    double len,
  ) {
    var e1 = Vector3(1, 0, 0) - dir * dir.x;
    if (e1.length < 1e-4) e1 = Vector3(0, 0, 1) - dir * dir.z;
    e1.normalize();
    final e2 = dir.cross(e1);
    const k = 6;
    Vector3 p(double rr, double h, int j) {
      final a = 2 * math.pi * j / k;
      return at + dir * h + (e1 * math.sin(a) + e2 * math.cos(a)) * rr;
    }

    for (var j = 0; j < k; j++) {
      final a0 = 2 * math.pi * j / k, a1 = 2 * math.pi * (j + 1) / k;
      final pts = [
        p(r0, 0, j),
        p(r0, 0, j + 1),
        p(r1, len * (j.isEven ? 1.0 : 0.8), j + 1),
        p(r1, len * (j.isEven ? 0.8 : 1.0), j),
      ];
      final mid = at + dir * (len * 0.5);
      final c = (pts[0] + pts[1] + pts[2] + pts[3]) / 4.0;
      // (Outside: the cap's edge colour; inside: the gills.)
      m.face(pts, [
        capUv(0.9, a0),
        capUv(0.9, a1),
        capUv(1, a1),
        capUv(1, a0),
      ], inside: mid);
      m.face(pts, [
        underUv(inR, a0),
        underUv(inR, a1),
        underUv(rimR, a1),
        underUv(rimR, a0),
      ], inside: c + (c - mid));
    }
  }

  /// A knot on a limb at [at], out along [out].
  void knot(Mesher m, Vector3 at, Vector3 out, double r, TexRect tex) {
    final n = out.normalized();
    knuckleAt(m, at + n * (r * 0.5), n, r, tex, sort: n * r);
  }

  /// A hooked thorn out of a limb [r] thick at [at], toward [out], bent
  /// back against [along].
  void thorn(Mesher m, Vector3 at, Vector3 out, Vector3 along, double r) {
    final n = (out - along * along.dot(out)).normalized();
    spikeAt(m, at + n * (r * 0.6), n, -along, r * 2.4, r * 0.5, MushTex.thorn);
  }

  if (s.growth == 'shelves') {
    // Little shelves of them up its sides and back, one over another.
    final m = Mesher(rig.bodyRest, joint: 'body');
    for (final (i, (f, a, r)) in const [
      (0.2, 1.7, 0.15),
      (0.34, 2.05, 0.12),
      (0.74, 1.95, 0.16),
      (0.86, 2.4, 0.11),
      (0.28, -2.2, 0.16),
      (0.42, -1.85, 0.11),
      (0.8, -2.0, 0.15),
      (0.92, -2.5, 0.1),
    ].indexed) {
      final y = s.y0 + f * s.stemHeight;
      m.defaultWeights = s.stemWeights(y);
      final n = mushAt(1, a, 0);
      final dir = (up + n * (0.25 + 0.2 * _hash(i, 61))).normalized();
      littleCap(m, mushAt(s.stemR(y), a, y), dir, r * u, r * 0.6 * u);
    }
    piece('shelves', 'body', m);
  }

  // ------------------------------------------------------------- arms
  for (final a in s.arms) {
    final (elbow, wrist, _) = a.points(ArmPose.rest);
    final x = a.suffix;
    final r = a.radius;
    final outward = Vector3(a.side.toDouble(), 0, 0);
    final fwd = Vector3(0, 0, 1);
    final kind = s.armKind;
    final bramble = kind == 'bramble';
    final gnarled = kind == 'twigs' || bramble;
    final upper = bramble ? MushTex.briar : MushTex.armUpper;
    final lower = bramble ? MushTex.briar : MushTex.armLower;
    final club = kind == 'mitts';
    final heavy = kind == 'heavy';
    final d1 = (elbow - a.shoulder).normalized();
    final dir = (wrist - elbow).normalized();
    final am = Mesher(a.shoulder);
    knuckleAt(am, a.shoulder, d1, r * 1.25, upper);
    tubeAlong(
      am,
      [
        a.shoulder,
        // (A root arm is crooked.)
        (a.shoulder + elbow) / 2 +
            (gnarled ? outward * (r * 0.9) : Vector3.zero()),
        elbow,
      ],
      gnarled
          ? [r * 1.25, r * 0.85, r * 1.05]
          : club
          ? [r * 0.9, r * 0.95, r * 1.05]
          : heavy
          ? [r * 1.1, r * 0.95, r * 1.0]
          : [r, r * 0.97, r * 0.92],
      outward,
      5,
      upper,
      pointed: false,
    );
    if (gnarled) {
      knot(
        am,
        a.shoulder + d1 * (a.l1 * 0.3),
        outward - fwd * 0.5,
        r * 0.75,
        upper,
      );
    }
    if (bramble || s.thorns == 'all') {
      thorn(am, a.shoulder + d1 * (a.l1 * 0.55), outward + fwd * 0.4, d1, r);
      thorn(am, a.shoulder + d1 * (a.l1 * 0.85), outward - fwd * 0.6, d1, r);
    }
    piece('arm$x', 'arm$x', am);
    final fm = Mesher(elbow);
    knuckleAt(fm, elbow, dir, r * (gnarled ? 1.35 : 1.1), upper);
    tubeAlong(
      fm,
      [
        elbow,
        (elbow + wrist) / 2 - (gnarled ? outward * (r * 0.7) : Vector3.zero()),
        wrist,
      ],
      gnarled
          ? [r * 1.05, r * 0.8, r * 0.95]
          : club
          // (A club: thicker toward the fist.)
          ? [r * 1.05, r * 1.3, r * 1.6]
          : heavy
          // (Swelling to a ragged cuff.)
          ? [r * 1.05, r * 1.55, r * 1.45]
          : [r * 0.92, r * 0.88, r * 0.84],
      outward,
      5,
      lower,
      pointed: false,
    );
    if (bramble || s.thorns == 'all') {
      thorn(fm, elbow + dir * (a.l2 * 0.25), outward + fwd * 0.2, dir, r);
      thorn(fm, elbow + dir * (a.l2 * 0.5), outward - fwd * 0.9, dir, r);
      thorn(fm, elbow + dir * (a.l2 * 0.72), outward + fwd * 0.9, dir, r);
    }
    if (heavy) {
      // Strips of skin peeling back up its forearm.
      final across = dir.cross(fwd)..normalize();
      for (final (f, g) in const [
        (1.0, 0.2),
        (-0.2, 1.0),
        (-0.9, -0.6),
        (0.4, -1.0),
      ]) {
        final out = (outward * f + fwd * g + across * 0.01).normalized();
        spikeAt(
          fm,
          elbow + dir * (a.l2 * 0.86) + out * (r * 1.15),
          (out - dir * 0.8).normalized(),
          -dir,
          r * 2.3,
          r * 0.75,
          MushTex.armLower,
        );
      }
    }
    if (kind == 'twigs') {
      // A side shoot off the forearm.
      spikeAt(
        fm,
        elbow + dir * (a.l2 * 0.45),
        (outward + Vector3(0, 0.7, 0)).normalized(),
        dir,
        r * 3.2,
        r * 0.55,
        MushTex.armLower,
      );
    }
    piece('fore$x', 'fore$x', fm);
    final hm = Mesher(wrist);
    final hr = a.handR;
    switch (kind) {
      case 'bramble':
        knuckleAt(hm, wrist, dir, r * 1.35, upper);
        final across = dir.cross(fwd)..normalize();
        // Three long hooked claws, and a short one behind.
        for (final (f, len) in const [(0.15, 1.0), (0.85, 0.86), (-0.6, 0.9)]) {
          final d = (dir + fwd * f + across * (0.2 * f.abs())).normalized();
          final mid = wrist + d * (hr * 1.7 * len);
          final end =
              mid +
              (d * 0.4 + dir - outward * 0.5).normalized() * (hr * 1.6 * len);
          tubeAlong(
            hm,
            [wrist, mid, end],
            [r * 0.72, r * 0.55, 0],
            across,
            4,
            MushTex.thorn,
          );
        }
      case 'twigs':
        knuckleAt(hm, wrist, dir, r * 1.5, MushTex.hand);
        final across = dir.cross(fwd)..normalize();
        // Three crooked root fingers, each with a joint.
        for (final (f, len) in const [(0.0, 1.0), (0.7, 0.85), (-0.7, 0.85)]) {
          final d = (dir + fwd * f + across * (0.15 * f.abs())).normalized();
          final mid = wrist + d * (hr * 1.3 * len) + fwd * (hr * 0.25 * f);
          final end =
              mid +
              (d + dir * 0.6 - fwd * (0.5 * f)).normalized() * (hr * 1.4 * len);
          tubeAlong(
            hm,
            [wrist, mid, end],
            [r * 0.95, r * 0.7, 0],
            across,
            3,
            MushTex.hand,
          );
        }
      case 'heavy':
        // A broad palm, three long fingers and a thumb, each clawed.
        final across = dir.cross(fwd)..normalize();
        lump(
          hm,
          wrist - dir * (hr * 0.3),
          wrist + dir * (hr * 1.1),
          hr * 0.85,
          MushTex.hand,
        );
        for (final (f, len, base) in const [
          (-0.55, 0.9, 0.85),
          (0.0, 1.0, 0.95),
          (0.55, 0.92, 0.85),
          (1.35, 0.62, 0.35),
        ]) {
          final d = (dir + fwd * (f * 0.7)).normalized();
          final from = wrist + dir * (hr * base) + fwd * (hr * 0.6 * f);
          final mid = from + d * (hr * 0.75 * len) + outward * (hr * 0.16);
          final end =
              mid + (dir - outward * 0.35).normalized() * (hr * 0.5 * len);
          tubeAlong(
            hm,
            [from, mid, end],
            [hr * 0.26, hr * 0.25, hr * 0.2],
            across,
            4,
            MushTex.hand,
            pointed: false,
          );
          spikeAt(
            hm,
            end,
            (dir - outward * 0.25).normalized(),
            -outward,
            hr * 0.42 * len,
            hr * 0.17,
            MushTex.thorn,
          );
        }
      case 'caps':
        littleCap(hm, wrist - dir * (hr * 0.25), dir, hr, hr * 1.25);
      case 'mitts':
        // A clubbed fist: a block of a hand, knuckles along its front,
        // a thumb.
        lump(
          hm,
          wrist - dir * (hr * 0.35),
          wrist + dir * (hr * 1.55),
          hr,
          MushTex.hand,
          k: 7,
          shape: const [0.45, 0.9, 1, 0.95, 0.5],
        );
        for (final f in const [-0.55, 0.0, 0.55]) {
          knot(
            hm,
            wrist +
                dir * (hr * 1.25) +
                fwd * (hr * 0.55) +
                outward * (hr * f * 0.9),
            dir + fwd,
            hr * 0.36,
            MushTex.hand,
          );
        }
        knuckleAt(
          hm,
          wrist + dir * (hr * 0.4) + fwd * (hr * 0.85),
          fwd,
          hr * 0.45,
          MushTex.hand,
        );
      case 'noodle':
        // A gilled cuff, a little hand in it.
        frill(hm, wrist - dir * (r * 0.6), dir, r * 1.05, hr * 1.25, hr * 0.9);
        lump(
          hm,
          wrist - dir * (hr * 0.3),
          wrist + dir * (hr * 1.5),
          hr * 0.82,
          MushTex.hand,
        );
      default:
        lump(
          hm,
          wrist - dir * (hr * 0.4),
          wrist + dir * (hr * 1.4),
          hr,
          MushTex.hand,
        );
    }
    piece('hand$x', 'hand$x', hm);
  }

  // ------------------------------------------------------------- legs
  final roots = s.legKind == 'roots';
  final spider = s.legKind == 'spider';
  final lanky = s.legKind == 'lanky' || spider;
  for (final l in s.legs) {
    final x = l.suffix;
    final hip = l.hip;
    final knee = rig.bind['shin$x']!, ankle = rig.bind['foot$x']!;
    final r = l.radius;
    final k = lanky ? 4 : 5;
    final down = Vector3(0, -1, 0);
    final tm = Mesher(hip);
    knuckleAt(tm, hip, knee - hip, r * 1.2, MushTex.thigh);
    tubeAlong(
      tm,
      [
        hip,
        (hip + knee) / 2 + (roots ? l.pole * (r * 0.5) : Vector3.zero()),
        knee,
      ],
      roots ? [r * 1.3, r * 0.95, r * 1.05] : [r, r * 0.96, r * 0.9],
      l.pole,
      k,
      MushTex.thigh,
      pointed: false,
    );
    if (s.thorns == 'all') {
      thorn(tm, hip + (knee - hip) * 0.55, l.pole, down, r * 0.85);
    }
    piece('thigh$x', 'thigh$x', tm);
    final nm = Mesher(knee);
    // (A root's knuckle of a knee; a knobbly one on a long thin leg.)
    knuckleAt(
      nm,
      knee,
      ankle - knee,
      r *
          (roots
              ? 1.4
              : lanky
              ? 1.5
              : 1.02),
      MushTex.thigh,
    );
    tubeAlong(
      nm,
      [knee, (knee + ankle) / 2, ankle],
      roots ? [r * 1.0, r * 0.82, r * 0.7] : [r * 0.9, r * 0.84, r * 0.78],
      l.pole,
      k,
      MushTex.shin,
      pointed: false,
    );
    if (roots) {
      spikeAt(
        nm,
        knee + (ankle - knee) * 0.45,
        (l.pole + l.toe * 0.3).normalized(),
        down,
        r * 2.4,
        r * 0.4,
        MushTex.shin,
      );
    }
    if (s.thorns == 'all') {
      thorn(nm, knee + (ankle - knee) * 0.2, l.pole, down, r * 0.8);
    }
    piece('shin$x', 'shin$x', nm);
    final fm = Mesher(ankle);
    final side = Vector3(l.toe.z, 0, -l.toe.x);
    switch (s.legKind) {
      case 'spider':
        // It stands on a point, a spur behind it.
        knuckleAt(fm, ankle, down, r * 1.0, MushTex.shin);
        final tip = Vector3(ankle.x, 0, ankle.z) + l.toe * (l.footLength * 0.4);
        tubeAlong(
          fm,
          [ankle, (ankle + tip) / 2 + l.toe * (r * 0.4), tip],
          [r * 0.85, r * 0.6, 0],
          l.toe,
          4,
          MushTex.foot,
        );
        spikeAt(fm, ankle, -l.toe, up, r * 2.6, r * 0.5, MushTex.foot);
      case 'roots':
        // A root's end: three tips spread on the ground.
        knuckleAt(fm, ankle, down, r * 0.85, MushTex.shin);
        final ground = Vector3(ankle.x, 0, ankle.z);
        for (final (f, len) in const [(0.0, 1.0), (0.9, 0.75), (-0.9, 0.75)]) {
          final d = (l.toe + side * f).normalized();
          tubeAlong(
            fm,
            [
              ankle,
              ground + d * (l.footLength * 0.6 * len) + Vector3(0, r * 0.45, 0),
              ground + d * (l.footLength * 1.5 * len),
            ],
            [r * 0.7, r * 0.45, 0],
            Vector3(0, 1, 0),
            3,
            MushTex.foot,
          );
        }
      case 'lanky':
        // A long pointed slipper of a foot.
        knuckleAt(fm, ankle, down, r * 1.1, MushTex.shin);
        final rise = l.footH * 0.56;
        final w = l.footWidth / 2;
        final base = Vector3(ankle.x, rise, ankle.z);
        lump(
          fm,
          base - l.toe * (l.footLength * 0.3),
          base + l.toe * (l.footLength * 0.95),
          w,
          MushTex.foot,
          flat: rise / w,
          k: 5,
          shape: const [0.3, 0.95, 1, 0.6, 0.12],
        );
      default:
        knuckleAt(fm, ankle, down, r * 0.9, MushTex.shin);
        // A shoe of a foot: its sole on the ground.
        final rise = l.footH * 0.56;
        final w = l.footWidth / 2;
        final base = Vector3(ankle.x, rise, ankle.z);
        lump(
          fm,
          base - l.toe * (l.footLength * 0.34),
          base + l.toe * (l.footLength * 0.72),
          w,
          MushTex.foot,
          flat: rise / w,
          k: 6,
          shape: const [0.2, 0.82, 0.94, 1, 0.7],
        );
        if (s.legKind == 'stompers') {
          // Three stubby toes.
          for (final f in const [-0.6, 0.0, 0.6]) {
            final at = base + l.toe * (l.footLength * 0.68) + side * (w * f);
            at.y = rise * 0.62;
            knuckleAt(fm, at, l.toe, w * 0.34, MushTex.hand);
          }
        } else {
          // A gilled cuff over the ankle.
          frill(
            fm,
            ankle + Vector3(0, r * 0.9, 0),
            down,
            r * 0.95,
            r * 1.7,
            r * 1.3,
          );
        }
    }
    piece('foot$x', 'foot$x', fm);
  }

  // ------------------------------------------------------ moves, attach
  final low = _LowPoints(rig, pieces);
  var clips = <MonsterClip>[
    if (moves)
      for (final mv in mushroomMoves) _bake(rig, mv, low),
  ];

  // An element's creepers and plumes, each on a joint of its own.
  final joints = [
    for (final j in rig.joints) MonsterJoint(j, rig.parent[j], rig.bind[j]!),
  ];
  final seats = _elementSeats(s);
  if (seats.isNotEmpty) {
    final grows = elementFlames(
      s.design,
      seats,
      weed: MushTex.vine,
      weedTexels: mushroomPageTexels,
    );
    joints.addAll(grows.joints);
    pieces.addAll(grows.pieces);
    clips = burnClips(clips, joints, seats);
  }

  final stemAt = rig.bind['stem']!;
  var apex = capAt;
  for (final (r, y) in top) {
    final p = s.capPoint(r, y, 0, 0);
    if (r < 1e-9 || p.y > apex.y) apex = p;
    if (r < 1e-9) break;
  }
  final attach = <MonsterAttach>[
    MonsterAttach(
      'mouth',
      'stem',
      mushAt(s.stemR(s.yMouth) + 0.03 * u, 0, s.yMouth) - stemAt,
    ),
    MonsterAttach('core', 'stem', Vector3.zero()),
    MonsterAttach('head_top', 'cap', apex - capAt),
    MonsterAttach('back', 'stem', mushAt(s.stemR(s.yMid), math.pi, 0)),
  ];
  for (final side in const [1, -1]) {
    final x = side > 0 ? 'L' : 'R';
    final a = s.arms.where((a) => a.side == side).firstOrNull;
    if (a == null) {
      attach.add(
        MonsterAttach(
          'hand_$x',
          'stem',
          mushAt(s.stemR(s.yMid) + 0.05 * u, side * math.pi / 2, 0),
        ),
      );
    } else {
      final (_, wrist, hand) = a.points(ArmPose.rest);
      attach.add(MonsterAttach('hand_$x', 'hand$x', hand - wrist));
    }
  }
  // The cap's furthest point straight ahead (its rim, or a ball's
  // front): what lands in a swat or a quake.
  final front = [for (var i = 0; i <= 20; i++) s.capAt(i / 20, 0)]
      .reduce((a, b) => b.z > a.z ? b : a);
  attach.add(MonsterAttach('cap_front', 'cap', front - capAt));

  final scale = look.textureScale;
  final page = paintMushroomPage(s, scale);
  final glowMap = paintElementSkin(
    s.design,
    page,
    (mushroomPageTexels * scale).round(),
    scale,
    _elementPatches(s),
  );
  final lit = seats.any((e) => e.lit);
  final model = MonsterModel(
    design: s.design,
    look: look,
    joints: joints,
    pieces: pieces,
    page: page,
    pageSize: (mushroomPageTexels * scale).round(),
    clips: clips,
    attach: attach,
    facts: {},
    cutOut: s.hemY != null,
    glowPage: lit ? paintElementPage(s.design, scale) : null,
    glowPageSize: lit ? elementPageTexels * scale : 0,
    glowMap: glowMap,
    effects: elementEffects(s.design, [
      ('head_top', 2.4 * s.capR),
    ], mouthMetres: 2.4 * s.stemR(s.yMouth)),
  );
  final (lo, hi) = elementBodyBounds(model);
  model.facts.addAll({
    'rig': 'mushroom',
    'cap': s.cap,
    'stem': s.stem,
    'legs': s.legs.length,
    'legType': s.legKind,
    'arms': s.armKind,
    'height': hi.y,
    'bodyHeight': s.height,
    'capWidth': 2 * s.capR,
    'width': math.max(hi.x - lo.x, hi.z - lo.z),
    'sizeClass': s.height < 0.35
        ? 'tiny'
        : s.height < 0.8
        ? 'small'
        : s.height < 1.5
        ? 'medium'
        : s.height < 2.3
        ? 'large'
        : 'huge',
    'glow': s.glow,
    if (s.glow) 'glowColor': s.colors['glow'],
    'veil': s.hemY != null,
    if (hasElement(s.design)) 'element': elementFacts(s.design, seats),
  });
  return model;
}

/// A boil [r] wide on [at], swollen out along [n].
void boilAt(Mesher m, Vector3 at, Vector3 n, double r, TexRect t) {
  var a = Vector3(0, 1, 0) - n * n.y;
  if (a.length < 0.1) a = Vector3(0, 0, 1) - n * n.z;
  a.normalize();
  final b = n.cross(a);
  const k = 6;
  Vector3 p(double rad, double h, int i) =>
      at +
      n * (h * r) +
      a * (math.cos(2 * math.pi * i / k) * rad * r) +
      b * (math.sin(2 * math.pi * i / k) * rad * r);
  (double, double) uv(double rad, int i) => t.at(
    0.5 + 0.5 * rad * math.sin(2 * math.pi * i / k),
    0.5 - 0.5 * rad * math.cos(2 * math.pi * i / k),
  );
  final inside = at - n * (r * 0.4), sort = n * (r * 0.6);
  const rows = [(0.92, -0.3), (0.95, 0.32), (0.6, 0.8)];
  for (var i = 0; i < k; i++) {
    for (var j = 0; j + 1 < rows.length; j++) {
      final (r0, h0) = rows[j];
      final (r1, h1) = rows[j + 1];
      final (v0, v1) = (1 - j * 0.3, 1 - (j + 1) * 0.3);
      m.face(
        [p(r0, h0, i), p(r0, h0, i + 1), p(r1, h1, i + 1), p(r1, h1, i)],
        [uv(v0, i), uv(v0, i + 1), uv(v1, i + 1), uv(v1, i)],
        inside: inside,
        sort: sort,
      );
    }
    m.face(
      [p(0.6, 0.8, i), p(0.6, 0.8, i + 1), at + n * r],
      [uv(0.4, i), uv(0.4, i + 1), t.at(0.5, 0.5)],
      inside: inside,
      sort: sort,
    );
  }
}

/// Where creepers hang and spores blow off it.
List<ElementSeat> _elementSeats(MushroomSpec s) {
  final groups = elementSeatGroups(s.design);
  if (groups.isEmpty) return const [];
  final k = s.design.sizes['elementSize'] ?? 1.0;
  final big = s.u * k;
  final out = <ElementSeat>[];
  if (groups.contains('vine')) {
    // (Off its rim, the front left clear of the face.)
    for (final (a, tall) in const [
      (0.98, 0.62),
      (-1.18, 0.78),
      (1.9, 0.5),
      (-2.2, 0.66),
      (2.95, 0.8),
    ]) {
      final rim = s.rimAt(a);
      // (None reaches the ground as it stands.)
      final long = math.min(tall * big, 0.9 * rim.y);
      out.add(
        ElementSeat(
          'cap',
          'cap',
          rim + (s.capJoint - rim).normalized() * (0.05 * s.capR),
          mushAt(1, a, 0),
          long,
          wide: math.min(1.6, tall * big / long),
          kind: 'vine',
        ),
      );
    }
  }
  if (groups.contains('plume')) {
    for (final (t, a, tall) in const [
      (0.2, 0.9, 1.0),
      (0.5, -1.7, 0.72),
      (0.58, 2.5, 0.6),
    ]) {
      final n = s.capNormal(t, a);
      out.add(
        ElementSeat(
          'cap',
          'cap',
          s.capAt(t, a) + n * (0.04 * s.u),
          n,
          tall * big * math.sqrt(s.capR / s.u),
          kind: 'plume',
        ),
      );
    }
  }
  return out;
}

/// Where an element's skin goes on the page: the cap, the stem, the arms
/// and the legs.
List<ElementPatch> _elementPatches(MushroomSpec s) {
  final cell = 0.15 * s.u;
  final tall = s.yTop - s.yLow;
  var n = 0.0;
  ElementPatch limb(TexRect t, double long, double r, double much) {
    final o = n += 3.7;
    return ElementPatch(
      t,
      5,
      3,
      much: (u, v) => much,
      place: (u, v) {
        final a = 2 * math.pi * v;
        return Vector3(
          20 + o + r * math.sin(a) / cell,
          r * math.cos(a) / cell,
          u * long / cell,
        );
      },
    );
  }

  return [
    ElementPatch(
      MushTex.cap,
      8,
      8,
      place: (u, v) {
        final dx = (u - 0.5) * 2, dy = (v - 0.5) * 2;
        final out = math.min(1.0, math.sqrt(dx * dx + dy * dy) / 0.96);
        return s.capAt(out, math.atan2(dx, dy)) / cell;
      },
    ),
    ElementPatch(
      MushTex.stem,
      8,
      6,
      round: true,
      // (Fainter over the face, so that still reads.)
      much: (u, v) {
        final y = s.yTop - v * tall;
        final face = (u - 0.5).abs() < 0.17 && y > s.yMouth - 0.4 * s.stemR(y);
        return face ? 0.25 : 1;
      },
      place: (u, v) {
        final y = s.yTop - v * tall;
        return mushAt(s.stemR(y), -math.pi + 2 * math.pi * u, y) / cell;
      },
    ),
    if (s.arms.firstOrNull case final a?)
      if (s.armKind == 'bramble')
        limb(MushTex.briar, a.l1, a.radius, 0.85)
      else ...[
        limb(MushTex.armUpper, a.l1, a.radius, 0.85),
        limb(MushTex.armLower, a.l2, a.radius, 0.7),
      ],
    if (s.legs.firstOrNull case final l?) ...[
      limb(MushTex.thigh, l.l1, l.radius, 0.85),
      limb(MushTex.shin, l.l2, l.radius, 0.7),
    ],
  ];
}

/// Every corner of a mushroom that can touch the ground, and where it is
/// in a pose: rigid pieces' on their joint, the stem's blended between
/// its joints (as its skin is).
class _LowPoints {
  _LowPoints(this.rig, List<MonsterPiece> pieces) {
    for (final p in pieces) {
      final pos = p.mesh.positions;
      final skin = p.skin;
      final seen = <(int, int, int)>{};
      for (var i = 0; i + 2 < pos.length; i += 3) {
        final key = (
          (pos[i] * 1e4).round(),
          (pos[i + 1] * 1e4).round(),
          (pos[i + 2] * 1e4).round(),
        );
        if (!seen.add(key)) continue;
        final v = Vector3(pos[i], pos[i + 1], pos[i + 2]);
        if (skin == null) {
          rigid.putIfAbsent(p.joint, () => []).add(v);
          continue;
        }
        final at = v + rig.bind[p.joint]!;
        final k = i ~/ 3;
        skinned.add([
          for (var q = 0; q < 4; q++)
            if (skin.weight[k * 4 + q] > 0)
              (
                skin.joints[skin.index[k * 4 + q]],
                skin.weight[k * 4 + q],
                at - rig.bind[skin.joints[skin.index[k * 4 + q]]]!,
              ),
        ]);
      }
    }
  }
  final MushroomRig rig;
  final rigid = <String, List<Vector3>>{};
  final skinned = <List<(String, double, Vector3)>>[];

  /// The lowest any of it is in [p].
  double lowest(MushPose p) {
    final world = rig.world(p);
    var lo = double.infinity;
    rigid.forEach((j, points) {
      final w = world[j]!;
      for (final v in points) {
        lo = math.min(lo, w.transformed3(v).y);
      }
    });
    for (final v in skinned) {
      var y = 0.0;
      for (final (j, wt, rel) in v) {
        y += world[j]!.transformed3(rel).y * wt;
      }
      lo = math.min(lo, y);
    }
    return lo;
  }
}

/// [p] kept out of the ground: its arms held further out if it is its
/// hands that would go through it (sat down, wilted over); bent over less
/// far if it is its cap (a slam with a wide cap on a short stem).
MushPose _aboveGround(MushroomRig rig, MushPose p, _LowPoints low) {
  final least = -0.002 * rig.spec.u;
  bool ok(MushPose q) => low.lowest(q) >= least;
  if (ok(p)) return p;

  /// The least of [change] (0 to 1) that keeps it out, if 1 does.
  MushPose? leastOf(MushPose Function(double k) change) {
    if (!ok(change(1))) return null;
    var a = 0.0, b = 1.0;
    for (var i = 0; i < 7; i++) {
      final m = (a + b) / 2;
      if (ok(change(m))) {
        b = m;
      } else {
        a = m;
      }
    }
    return change(b);
  }

  const most = 1.5;
  final armed = rig.spec.arms.isNotEmpty;
  // First what no easing of the pose would spare it: lifted till it
  // clears the ground standing straight, its arms out (a crouch on
  // thick legs), planted feet staying put.
  MushPose straight(MushPose q) => (armed ? q.armsOut(most) : q).softened(0);
  for (var k = 0; k < 3; k++) {
    final lo = low.lowest(straight(p));
    if (lo >= least) break;
    p.offset.y -= lo;
  }
  if (ok(p)) return p;
  if (armed) {
    final arms = leastOf((k) => p.armsOut(most * k));
    if (arms != null) return arms;
  }
  for (final q in [p, if (armed) p.armsOut(most)]) {
    final soft = leastOf((k) => q.softened(1 - k));
    if (soft != null) return soft;
  }
  return straight(p);
}

MonsterClip _bake(MushroomRig rig, MushMove mv, _LowPoints low) {
  final n = (mv.duration * monsterClipFps).ceil();
  final times = Float32List(n + 1);
  final rot = <String, Float32List>{
    for (final j in rig.joints) j: Float32List((n + 1) * 4),
  };
  final place = Float32List((n + 1) * 3);
  final moved = <String, Float32List>{
    for (final j in const ['stem', 'neck']) j: Float32List((n + 1) * 3),
  };
  final prev = <String, Quaternion>{};
  for (var i = 0; i <= n; i++) {
    final t = math.min(mv.duration, i / monsterClipFps);
    times[i] = t;
    // (A loop's last key is its first.)
    final pose = _aboveGround(
      rig,
      mv.pose(rig, mv.loop && i == n ? 0 : t),
      low,
    );
    final (at, turns, places) = rig.local(pose);
    place[i * 3] = at.x;
    place[i * 3 + 1] = at.y;
    place[i * 3 + 2] = at.z;
    places.forEach((j, v) {
      final o = moved[j]!;
      o[i * 3] = v.x;
      o[i * 3 + 1] = v.y;
      o[i * 3 + 2] = v.z;
    });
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
  final (speed, offset) = mushroomRoot(rig.spec, mv.id);
  return MonsterClip(
    id: mv.id,
    label: mv.label,
    duration: mv.duration,
    loop: mv.loop,
    group: mv.group,
    times: times,
    rotations: rot,
    rootPlace: place,
    events: mv.events?.call(rig.spec) ?? const [],
    rootSpeed: speed,
    rootOffset: offset,
    places: moved,
  );
}
