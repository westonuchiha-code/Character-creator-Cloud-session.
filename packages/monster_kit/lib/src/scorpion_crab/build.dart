/// Builds a scorpion / crab: hard faceted pieces in the style of the
/// characters (every face flat, the light baked into it, detail
/// painted), one rigid piece a joint, as an arthropod's shell is: each
/// tail segment, each claw's arm, forearm, hand and moving finger, each
/// leg's thigh, shin and foot, with a knuckle at each joint so no gap
/// opens as it bends.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';

import '../design.dart';
import '../mesher.dart';
import '../model.dart';
import '../spider/spec.dart' show Lofted;
import 'moves.dart';
import 'paint.dart';
import 'rig.dart';
import 'spec.dart';

/// [d] as plain data (pure: run it with `runInBackground`). Without
/// [moves] its clips are left out (quick fitting checks).
MonsterModel buildScorpionCrabModel(
  MonsterDesign d,
  FacetLook look, {
  bool moves = true,
}) {
  final s = ScorpionCrabSpec(d);
  final rig = ScorpionCrabRig(s);
  final u = s.u;
  final body = rig.bodyRest;
  final pieces = <MonsterPiece>[];
  void piece(String name, String joint, Mesher m, {bool clear = false}) {
    if (m.triangles == 0) return;
    pieces.add(MonsterPiece(name, joint, m.build(), clear: clear));
  }

  final up = Vector3(0, 1, 0);

  /// The shell plates' extras on lofted [l] (world at [at]) at the
  /// places [where] (s along, a round), sized by [k].
  void plateBits(
    Mesher m,
    Lofted l,
    Vector3 at,
    List<(double, double)> where,
    double k,
  ) {
    for (final (sv, a) in where) {
      final p = l.point(sv, a) + at;
      final n = l.normal(sv, a);
      switch (s.plates) {
        case 'spines':
          spikeAt(
            m,
            p,
            n,
            Vector3(0, 0, -1),
            0.05 * u * k,
            0.014 * u * k,
            ScTex.spike,
          );
        case 'knobs':
          knuckleAt(m, p, n, 0.018 * u * k, ScTex.knob, sort: n * (0.01 * u));
        case 'crest':
          if (a.abs() < 0.05) {
            spikeAt(
              m,
              p,
              n,
              Vector3(0, 0, -1),
              0.09 * u * k,
              0.022 * u * k,
              ScTex.spike,
            );
          }
        case 'rim':
          if (a.abs() > 1.2) {
            spikeAt(
              m,
              p,
              n,
              Vector3(0, 0, 1),
              0.05 * u * k,
              0.014 * u * k,
              ScTex.spike,
            );
          }
      }
    }
  }

  // ------------------------------------------------------------ shell
  final front = Mesher(body);
  final sh = s.shell;
  loftSection(
    front,
    sh,
    body,
    const [-0.92, -0.6, -0.2, 0.2, 0.6, 0.92],
    10,
    ScTex.shell,
  );
  for (final e in s.eyes) {
    eyeDome(front, e.at + body, e.normal, e.radius, ScTex.eye);
  }
  // Mouthparts under the front edge.
  for (final side in const [1.0, -1.0]) {
    final at = sh.point(0.9, side * 2.35) + body;
    tubeAlong(
      front,
      [at, at + Vector3(side * 0.004 * u, -0.012 * u, 0.045 * u)],
      [0.016 * u, 0.008 * u],
      up,
      4,
      ScTex.mouth,
    );
  }
  if (s.shellKind == 'wide') {
    // A swimming crab's long side spines.
    for (final side in const [1.0, -1.0]) {
      final p = sh.point(0.15, side * math.pi / 2) + body;
      spikeAt(
        front,
        p,
        Vector3(side, 0.05, 0.05),
        Vector3(0, 0, 1),
        sh.width * 0.16,
        0.02 * u,
        ScTex.spike,
      );
    }
  }
  if (s.plates == 'ridged') {
    for (final a in const [0.0, 0.55, -0.55]) {
      final path = [
        for (final sv in const [-0.7, -0.2, 0.3, 0.75])
          sh.point(sv, a) + sh.normal(sv, a) * (0.004 * u) + body,
      ];
      tubeAlong(
        front,
        path,
        [for (final _ in path) 0.01 * u],
        up,
        4,
        ScTex.knob,
        pointed: false,
      );
    }
  } else if (s.plates != 'smooth') {
    final where = <(double, double)>[];
    if (s.plates == 'crest') {
      for (final sv in const [-0.6, -0.2, 0.2, 0.6]) {
        where.add((sv, 0));
      }
    } else if (s.plates == 'rim') {
      for (final sv in const [-0.6, -0.3, 0.0, 0.3, 0.6]) {
        where
          ..add((sv, math.pi / 2 + 0.1))
          ..add((sv, -math.pi / 2 - 0.1));
      }
    } else {
      for (final sv in const [-0.55, -0.15, 0.25]) {
        for (final a in const [0.0, 0.6, -0.6]) {
          where.add((sv + (a == 0 ? 0 : 0.12), a));
        }
      }
    }
    plateBits(front, sh, body, where, math.sqrt(s.shell.width / (0.4 * u)));
  }
  piece('shell', 'body', front);

  // ------------------------------------------------------------- back
  final backAt = s.backJoint == null ? null : rig.bind['back']!;
  if (backAt != null) {
    final bm = Mesher(backAt);
    final segments = s.backKind == 'segments';
    for (final b in s.backPlates) {
      loftSection(
        bm,
        b,
        body,
        segments ? const [-0.8, 0, 0.8] : const [-0.8, -0.3, 0.3, 0.8],
        segments ? 8 : 10,
        ScTex.back,
      );
      final k = math.sqrt(b.width / (0.3 * u)).clamp(0.6, 1.4).toDouble();
      if (s.plates == 'ridged') {
        knuckleAt(bm, b.point(0.2, 0) + body, up, 0.016 * u * k, ScTex.knob);
      } else if (s.plates != 'smooth') {
        plateBits(bm, b, body, switch (s.plates) {
          'crest' => const [(0.1, 0.0)],
          'rim' => const [(0.1, math.pi / 2 + 0.1), (0.1, -math.pi / 2 - 0.1)],
          _ => const [(0.1, 0.55), (0.1, -0.55)],
        }, k);
      }
    }
    if (s.backKind == 'plate') {
      // The horseshoe crab's edge spines.
      final b = s.backPlates.first;
      for (final sv in const [0.5, 0.15, -0.2, -0.55]) {
        for (final side in const [1.0, -1.0]) {
          final p = b.point(sv, side * math.pi / 2) + body;
          spikeAt(
            bm,
            p,
            Vector3(side, -0.1, -0.35),
            Vector3(0, 0, -1),
            0.06 * u,
            0.012 * u,
            ScTex.spike,
          );
        }
      }
    }
    if (s.backKind == 'spiral') {
      final path = [for (final p in s.spiralPath) p + body];
      tubeAlong(
        bm,
        path,
        s.spiralRadii,
        Vector3(1, 0, 0),
        8,
        ScTex.spiral,
        flatUps: s.spiralWide,
      );
      // Its mouth, dark inside, round the body tucked into it.
      final t0 = (path[1] - path[0]).normalized();
      var a = Vector3(1, 0, 0) - t0 * t0.x;
      a.normalize();
      final b = t0.cross(a);
      final r0 = s.spiralRadii.first * 0.97;
      final at = path[0] + t0 * (r0 * 0.08);
      const k = 8;
      bm.face(
        [
          for (var j = 0; j < k; j++)
            at +
                a *
                    (math.cos(2 * math.pi * (j + 0.5) / k) *
                        r0 *
                        s.spiralWide.first) +
                b * (math.sin(2 * math.pi * (j + 0.5) / k) * r0),
        ],
        [
          for (var j = 0; j < k; j++)
            ScTex.spiralMouth.at(
              0.5 + 0.5 * math.cos(2 * math.pi * (j + 0.5) / k),
              0.5 + 0.5 * math.sin(2 * math.pi * (j + 0.5) / k),
            ),
        ],
        inside: at + t0 * r0,
      );
      if (s.plates == 'spines' || s.plates == 'crest' || s.plates == 'knobs') {
        // Along the outside of the first whorl.
        // (path[0] is its mouth; the coil starts at path[1].)
        final centre = (path[1] + path[9]) / 2;
        for (final i in const [3, 5, 7, 9, 11]) {
          final p = path[i];
          final out = (p - centre)..x = 0;
          out.normalize();
          final at = p + out * (s.spiralRadii[i] * 0.9);
          if (s.plates == 'knobs') {
            knuckleAt(bm, at, out, 0.02 * u, ScTex.knob);
          } else {
            spikeAt(
              bm,
              at,
              out,
              path[i + 1] - path[i],
              (s.plates == 'crest' ? 0.08 : 0.05) * u,
              0.016 * u,
              ScTex.spike,
            );
          }
        }
      }
    }
    piece('back', 'back', bm);
  }

  // ------------------------------------------------------------- tail
  final tail = s.tail;
  if (tail != null) {
    final names = rig.tailJoints;
    final pts = [for (final p in tail.points) p + body];
    switch (tail.kind) {
      case 'curled' || 'straight':
        for (var i = 0; i < 5; i++) {
          final tm = Mesher(pts[i]);
          final r = tail.radii[i];
          final along = pts[i + 1] - pts[i];
          knuckleAt(tm, pts[i], along, r * 1.02, ScTex.tail);
          tubeAlong(
            tm,
            [pts[i], pts[i] + along * 0.5, pts[i + 1]],
            [r * 0.95, r * 1.08, r * 0.92],
            Vector3(1, 0, 0),
            6,
            ScTex.tail,
            pointed: false,
          );
          if (s.plates == 'crest' || s.plates == 'spines') {
            final th = tail.thetas[i];
            final dorsal = Vector3(0, math.cos(th), -math.sin(th));
            spikeAt(
              tm,
              pts[i] + along * 0.5 + dorsal * (r * 0.9),
              dorsal,
              -along,
              (s.plates == 'crest' ? 0.05 : 0.03) * u,
              r * 0.35,
              ScTex.spike,
            );
          }
          piece('tail${i + 1}', names[i], tm);
        }
        final at = pts[5];
        final dir = tailDir(tail.tipTheta);
        final curl = Vector3(
          0,
          -math.cos(tail.tipTheta),
          math.sin(tail.tipTheta),
        );
        final side = Vector3(1, 0, 0);
        final r = tail.radii[5];
        final len = (pts[6] - pts[5]).length;
        final tp = Mesher(at);
        knuckleAt(tp, at, dir, r * 0.95, ScTex.tail);
        _tip(tp, s.tipKind, at, dir, curl, side, r, len, u);
        piece('tailTip', 'tailTip', tp);
      case 'whip':
        for (var i = 0; i < 3; i++) {
          final tm = Mesher(pts[i]);
          final a = pts[i], b = pts[i + 1];
          if (i == 0) knuckleAt(tm, a, b - a, tail.radii[0] * 1.1, ScTex.tail);
          tubeAlong(
            tm,
            [a, (a + b) / 2, b],
            [tail.radii[i], tail.radii[i] * 0.95, tail.radii[i + 1]],
            Vector3(1, 0, 0),
            i == 0 ? 6 : 4,
            i == 0 ? ScTex.tail : ScTex.feeler,
            pointed: i == 2,
          );
          piece('tail${i + 1}', names[i], tm);
        }
      default:
        final tm = Mesher(pts[0]);
        knuckleAt(tm, pts[0], pts[1] - pts[0], tail.radii[0] * 0.9, ScTex.tail);
        tubeAlong(
          tm,
          [pts[0], pts[0] + (pts[1] - pts[0]) * 0.3, pts[1]],
          [tail.radii[0], tail.radii[0] * 0.75, 0],
          up,
          3,
          ScTex.tail,
          flatUp: 0.8,
        );
        piece('tail1', names[0], tm);
    }
  }

  // ------------------------------------------------------------ claws
  for (final c in s.claws) {
    final p = c.points(c.rest);
    final sx = c.suffix;
    final w = [
      for (final v in [p.shoulder, p.elbow, p.wrist, p.knuckle]) v + body,
    ];
    final fixed = [for (final v in p.fixed) v + body];
    final moving = [for (final v in p.moving) v + body];
    final ar = c.armRadius;
    final spiny = s.clawKind == 'spiny';
    final raptor = s.clawKind == 'raptor';
    final mitts = s.clawKind == 'mitts';
    final outward = Vector3(c.side.toDouble(), 0.3, 0)..normalize();

    void spikes(
      Mesher m,
      Vector3 a,
      Vector3 b,
      Vector3 out,
      int n,
      double r,
      double len,
    ) {
      for (var i = 0; i < n; i++) {
        final f = (i + 0.6) / (n + 0.2);
        spikeAt(
          m,
          a + (b - a) * f + out * r,
          out,
          b - a,
          len,
          r * 0.4,
          ScTex.spike,
        );
      }
    }

    final am = Mesher(w[0]);
    knuckleAt(
      am,
      w[0],
      w[1] - w[0],
      ar * 1.15,
      ScTex.arm,
      sort: outward * (ar * 1.2),
    );
    tubeAlong(
      am,
      [w[0], (w[0] + w[1]) / 2, w[1]],
      [ar, ar * 1.05, ar * 0.95],
      up,
      6,
      ScTex.arm,
      pointed: false,
    );
    if (spiny) spikes(am, w[0], w[1], up, 2, ar, 0.035 * u);
    piece('arm$sx', 'arm$sx', am);

    final fm = Mesher(w[1]);
    knuckleAt(fm, w[1], w[2] - w[1], ar * 1.1, ScTex.arm);
    final fr = ar * (raptor ? 1.25 : 1.1);
    tubeAlong(
      fm,
      [w[1], (w[1] + w[2]) / 2, w[2]],
      [ar, fr, fr * 0.95],
      up,
      6,
      ScTex.arm,
      pointed: false,
    );
    if (spiny) spikes(fm, w[1], w[2], up, 2, fr, 0.035 * u);
    if (raptor) spikes(fm, w[1], w[2], -p.open, 3, fr, 0.04 * u);
    piece('fore$sx', 'fore$sx', fm);

    final hm = Mesher(w[2]);
    final pr = c.palmRadius;
    knuckleAt(hm, w[2], w[3] - w[2], math.max(ar * 1.15, pr * 0.65), ScTex.arm);
    tubeAlong(
      hm,
      [w[2], w[2] + (w[3] - w[2]) * 0.4, w[3]],
      [pr * 0.62, pr, pr * 0.86],
      p.open,
      mitts ? 8 : 6,
      ScTex.palm,
      pointed: false,
      flatSide: 0.72,
    );
    final fr0 = c.fingerRadius;
    tubeAlong(
      hm,
      fixed,
      mitts ? [fr0 * 1.3, fr0 * 1.1, fr0 * 0.7] : [fr0 * 1.3, fr0, fr0 * 0.15],
      p.open,
      5,
      ScTex.finger,
      pointed: !mitts,
    );
    if (spiny) spikes(hm, w[2], w[3], p.open, 3, pr * 0.9, 0.04 * u);
    if (raptor) spikes(hm, w[2], w[3], -p.open, 3, pr * 0.9, 0.045 * u);
    piece('hand$sx', 'hand$sx', hm);

    final dm = Mesher(moving.first);
    tubeAlong(
      dm,
      moving,
      mitts
          ? [fr0 * 1.3, fr0 * 1.1, fr0 * 0.75]
          : [fr0 * 1.25, fr0, fr0 * 0.15],
      p.open,
      5,
      ScTex.finger,
      pointed: !mitts,
    );
    piece('finger$sx', 'finger$sx', dm);
  }

  // ------------------------------------------------------- eyes, feelers
  for (final e in s.stalks) {
    final at = e.base + body, end = e.end + body;
    final em = Mesher(at);
    tubeAlong(
      em,
      [at, (at + end) / 2, end],
      [e.radius * 0.8, e.radius * 0.7, e.radius * 0.75],
      Vector3(0, 0, 1),
      5,
      ScTex.stalk,
      pointed: false,
    );
    final tall = s.eyeKind == 'tall';
    final r = e.radius * (tall ? 1.7 : 2.0);
    final ball = Lofted(
      centre: end + e.dir * (r * 0.7),
      length: r * (tall ? 2.6 : 2.0),
      width: r * 2,
      height: r * 2,
      wp: (sv) => math.sqrt(math.max(0, 1 - sv * sv)),
      hp: (sv) => math.sqrt(math.max(0, 1 - sv * sv)),
      bottom: 1,
      pitch: math.pi / 2,
    );
    loftSection(em, ball, Vector3.zero(), const [-0.6, 0, 0.6], 6, ScTex.ball);
    piece('eye${e.suffix}', 'eye${e.suffix}', em);
  }
  final whips = s.feelerKind == 'whips';
  for (final f in s.feelers) {
    final name = whips ? 'whip${f.suffix}' : 'antenna${f.suffix}';
    final at = f.base + body, end = f.end + body;
    final m = Mesher(at);
    if (whips) knuckleAt(m, at, end - at, f.radius * 1.5, ScTex.feeler);
    tubeAlong(
      m,
      [at, (at + end) / 2, end],
      [f.radius, f.radius * 0.85, whips ? f.radius * 0.8 : f.radius * 0.2],
      up,
      4,
      ScTex.feeler,
      pointed: !whips,
    );
    piece(name, name, m, clear: s.clearLegs);
  }
  for (final f in s.whipTips) {
    final at = f.base + body, end = f.end + body;
    final m = Mesher(at);
    knuckleAt(m, at, end - at, f.radius * 1.4, ScTex.feeler);
    tubeAlong(
      m,
      [at, (at + end) / 2, end],
      [f.radius, f.radius * 0.7, f.radius * 0.15],
      up,
      4,
      ScTex.feeler,
    );
    piece('whipTip${f.suffix}', 'whipTip${f.suffix}', m, clear: s.clearLegs);
  }

  // ------------------------------------------------------------- legs
  final k = switch (s.legType) {
    'spindly' => 4,
    'stout' || 'paddle' => 6,
    _ => 5,
  };
  final pairs = s.pairs;
  for (final l in s.legs) {
    final p = [
      for (final q in rig.legPoints(l, rig.restAngles[l.suffix]!)) q + body,
    ];
    final r = l.radius;
    final outward = Vector3(l.side.toDouble(), 0, 0);
    void bristles(
      Mesher m,
      Vector3 a,
      Vector3 b,
      double r0,
      double r1,
      int n,
      double len,
      double w,
    ) {
      final d = (b - a).normalized();
      final side = d.cross(up)..normalize();
      for (var i = 0; i < n; i++) {
        final f = (i + 0.5) / n;
        final rr = r0 + (r1 - r0) * f;
        final ang = (i.isEven ? 0.7 : -0.7) + (i % 3) * 0.6;
        final out = up * math.cos(ang) + side * math.sin(ang);
        spikeAt(
          m,
          a + (b - a) * f + out * (rr * 0.8),
          out,
          d,
          len,
          w,
          ScTex.spike,
        );
      }
    }

    final spikes = s.legType == 'spiky' ? 3 : (s.legType == 'hairy' ? 4 : 0);
    double spikeLen(double rr) =>
        s.legType == 'spiky' ? math.max(rr * 1.6, 0.02 * u) : rr * 1.3;

    final tm = Mesher(p[0]);
    knuckleAt(
      tm,
      p[0],
      p[1] - p[0],
      r * 1.15,
      ScTex.thigh,
      sort: outward * (r * 1.2),
    );
    tubeAlong(
      tm,
      [p[0], (p[0] + p[1]) / 2, p[1]],
      [r, r * 0.98, r * 0.86],
      up,
      k,
      ScTex.thigh,
      pointed: false,
    );
    if (spikes > 0) {
      bristles(
        tm,
        p[0],
        p[1],
        r,
        r * 0.86,
        spikes,
        spikeLen(r),
        s.legType == 'hairy' ? r * 0.18 : r * 0.35,
      );
    }
    piece('thigh${l.suffix}', 'thigh${l.suffix}', tm, clear: s.clearLegs);

    final sm = Mesher(p[1]);
    knuckleAt(sm, p[1], p[2] - p[1], r * 0.95, ScTex.thigh);
    tubeAlong(
      sm,
      [p[1], (p[1] + p[2]) / 2, p[2]],
      [r * 0.84, r * 0.8, r * 0.7],
      up,
      k,
      ScTex.shin,
      pointed: false,
    );
    if (spikes > 0) {
      bristles(
        sm,
        p[1],
        p[2],
        r * 0.84,
        r * 0.7,
        spikes,
        spikeLen(r * 0.8),
        s.legType == 'hairy' ? r * 0.16 : r * 0.3,
      );
    }
    piece('shin${l.suffix}', 'shin${l.suffix}', sm, clear: s.clearLegs);

    final fm = Mesher(p[2]);
    knuckleAt(fm, p[2], p[3] - p[2], r * 0.76, ScTex.shin);
    final along = p[3] - p[2];
    if (s.legType == 'paddle' && l.pair == pairs - 1) {
      // (Its blade narrows to the toe: one wide or reaching past it would
      // dip into the ground as the foot tips in a lunge.)
      tubeAlong(
        fm,
        [p[2], p[2] + along * 0.5, p[3]],
        [r * 0.65, r * 1.25, r * 0.2],
        up,
        k,
        ScTex.foot,
        pointed: false,
        flatUp: 0.3,
        flatSide: 2.4,
      );
    } else if (s.legType == 'stout') {
      tubeAlong(
        fm,
        [p[2], p[2] + along * 0.5, p[3]],
        [r * 0.66, r * 0.58, r * 0.38],
        up,
        k,
        ScTex.foot,
        pointed: false,
      );
    } else {
      tubeAlong(
        fm,
        [p[2], p[2] + along * 0.55, p[3]],
        [r * 0.66, r * 0.45, r * 0.06],
        up,
        k,
        ScTex.foot,
      );
    }
    piece('foot${l.suffix}', 'foot${l.suffix}', fm, clear: s.clearLegs);
  }

  // ------------------------------------------------------ moves, attach
  final low = _lowPoints(pieces);
  final clips = <MonsterClip>[
    if (moves)
      for (final mv in scorpionCrabMoves) _bake(rig, mv, low),
  ];

  final mouthAt = s.shell.point(0.9, math.pi) + Vector3(0, 0, 0.05 * u);
  final topY = s.shell.point(0.1, 0).y;
  final attach = <MonsterAttach>[
    MonsterAttach('mouth', 'body', mouthAt),
    MonsterAttach('core', 'body', Vector3.zero()),
    MonsterAttach(
      'head_top',
      'body',
      Vector3(0, topY + 0.1 * u, 0.1 * sh.length),
    ),
  ];
  if (backAt != null) {
    final b = s.backKind == 'spiral'
        ? s.spiralPath[9] + Vector3(0, s.spiralRadii[9], 0)
        : s.backPlates.first.point(0, 0);
    attach.add(MonsterAttach('back', 'back', b + body - backAt));
  } else {
    attach.add(
      MonsterAttach('back', 'body', Vector3(0, topY, -0.2 * sh.length)),
    );
  }
  if (tail != null) {
    final last = rig.tailJoints.last;
    attach.add(
      MonsterAttach(
        'tail_tip',
        last,
        tail.points.last + body - rig.bind[last]!,
      ),
    );
  } else {
    attach.add(
      MonsterAttach(
        'tail_tip',
        'body',
        Vector3(0, 0, -sh.length / 2 - s.backLength),
      ),
    );
  }
  for (final side in const [1, -1]) {
    final sx = side > 0 ? 'L' : 'R';
    final c = s.claws.where((c) => c.side == side).firstOrNull;
    if (c == null) {
      attach.add(MonsterAttach('claw_$sx', 'body', sh.point(0.85, side * 1.2)));
    } else {
      final p = c.points(c.rest);
      final grip = p.knuckle + p.along * (c.fingerLength * 0.5);
      attach.add(
        MonsterAttach(
          'claw_$sx',
          'hand$sx',
          grip + body - rig.bind['hand$sx']!,
        ),
      );
    }
  }
  // The front legs' tips: where one with no claws strikes.
  for (final l in s.legs) {
    if (l.pair != 0) continue;
    attach.add(
      MonsterAttach(
        'leg_${l.side > 0 ? 'L' : 'R'}',
        'foot${l.suffix}',
        rig.restFoot[l.suffix]! - rig.bind['foot${l.suffix}']!,
      ),
    );
  }

  final scale = look.textureScale;
  final page = paintScorpionCrabPage(s, scale);
  final model = MonsterModel(
    design: s.design,
    look: look,
    joints: [
      for (final j in rig.joints) MonsterJoint(j, rig.parent[j], rig.bind[j]!),
    ],
    pieces: pieces,
    page: page,
    pageSize: (scorpionCrabPageTexels * scale).round(),
    clips: clips,
    attach: attach,
    facts: {},
  );
  final (lo, hi) = model.bounds;
  final span = math.max(hi.x - lo.x, hi.z - lo.z);
  model.facts.addAll({
    'rig': 'scorpionCrab',
    'shell': s.shellKind,
    'back': s.backKind,
    'tail': s.tailKind,
    'claws': s.clawKind,
    'legs': s.legs.length,
    'height': hi.y,
    'legSpan': span,
    'bodyLength': s.shell.length + s.backLength,
    'sizeClass': span < 0.4
        ? 'tiny'
        : span < 1.0
        ? 'small'
        : span < 2.2
        ? 'medium'
        : span < 4.5
        ? 'large'
        : 'huge',
    'clearLegs': s.clearLegs,
  });
  return model;
}

/// A segmented tail's tip of [kind] at [at] along [dir] ([curl]: the way
/// it curls on, [side] across), [r] thick, [len] long.
void _tip(
  Mesher m,
  String kind,
  Vector3 at,
  Vector3 dir,
  Vector3 curl,
  Vector3 side,
  double r,
  double len,
  double u,
) {
  const t = ScTex.tip;
  switch (kind) {
    case 'bulb':
      final end = at + dir * (len * 0.75);
      tubeAlong(
        m,
        [at, at + dir * (len * 0.3), end],
        [r * 1.1, r * 1.9, r * 1.2],
        side,
        7,
        t,
        pointed: false,
      );
      tubeAlong(
        m,
        [
          end,
          end + dir * (len * 0.15) + curl * (len * 0.12),
          end + dir * (len * 0.2) + curl * (len * 0.3),
        ],
        [r * 0.5, r * 0.3, 0],
        side,
        4,
        t,
      );
    case 'club':
      final mid = at + dir * (len * 0.55);
      tubeAlong(
        m,
        [at, at + dir * (len * 0.2), mid, at + dir * (len * 0.9)],
        [r * 0.9, r * 1.9, r * 2.0, r * 0.9],
        side,
        7,
        t,
        pointed: false,
      );
      for (var i = 0; i < 6; i++) {
        final a = 2 * math.pi * i / 6;
        final out = curl * math.cos(a) + side * math.sin(a);
        spikeAt(
          m,
          mid + out * (r * 1.8),
          out,
          dir,
          r * 1.4,
          r * 0.4,
          ScTex.spike,
        );
      }
    case 'blade':
      tubeAlong(
        m,
        [at, at + dir * (len * 0.35), at + dir * (len * 1.3)],
        [r * 0.9, r * 2.0, 0],
        -curl,
        4,
        t,
        flatSide: 0.22,
      );
    case 'pincer':
      final base = at + dir * (len * 0.3);
      tubeAlong(m, [at, base], [r * 0.9, r * 1.0], side, 6, t, pointed: false);
      for (final sx in const [1.0, -1.0]) {
        final b0 = base + side * (sx * r * 0.6);
        tubeAlong(
          m,
          [
            b0,
            b0 + dir * (len * 0.45) + side * (sx * r * 1.4),
            b0 + dir * (len * 0.9) + side * (-sx * r * 0.2),
          ],
          [r * 0.55, r * 0.4, 0],
          curl,
          4,
          t,
        );
      }
    default:
      // A stinger: a bulb and a curved needle.
      final end = at + dir * (len * 0.6);
      tubeAlong(
        m,
        [at, at + dir * (len * 0.3), end],
        [r * 0.95, r * 1.35, r * 0.75],
        side,
        6,
        t,
        pointed: false,
      );
      tubeAlong(
        m,
        [
          end,
          end + dir * (len * 0.25) + curl * (len * 0.1),
          end + dir * (len * 0.35) + curl * (len * 0.35),
        ],
        [r * 0.45, r * 0.25, 0],
        side,
        4,
        t,
      );
  }
}

/// Each joint's points that can touch the ground: its pieces' corners
/// (joint space).
Map<String, List<Vector3>> _lowPoints(List<MonsterPiece> pieces) {
  final out = <String, List<Vector3>>{};
  for (final p in pieces) {
    final pos = p.mesh.positions;
    final list = out.putIfAbsent(p.joint, () => []);
    final seen = <(int, int, int)>{};
    for (var i = 0; i + 2 < pos.length; i += 3) {
      final key = (
        (pos[i] * 1e4).round(),
        (pos[i + 1] * 1e4).round(),
        (pos[i + 2] * 1e4).round(),
      );
      if (seen.add(key)) list.add(Vector3(pos[i], pos[i + 1], pos[i + 2]));
    }
  }
  return out;
}

/// [p] lifted so nothing goes through the ground (a lunge, a crouch, a
/// roll onto its back): the body rises, planted feet stay put.
ScPose _aboveGround(
  ScorpionCrabRig rig,
  ScPose p,
  Map<String, List<Vector3>> low,
) {
  for (var k = 0; k < 3; k++) {
    final world = rig.world(p);
    var lo = double.infinity;
    low.forEach((j, points) {
      final w = world[j]!;
      for (final v in points) {
        lo = math.min(lo, w.transformed3(v).y);
      }
    });
    if (lo >= -0.002 * rig.spec.u) break;
    p.offset.y -= lo;
  }
  return p;
}

MonsterClip _bake(
  ScorpionCrabRig rig,
  ScMove mv,
  Map<String, List<Vector3>> low,
) {
  final n = (mv.duration * monsterClipFps).ceil();
  final times = Float32List(n + 1);
  final rot = <String, Float32List>{
    for (final j in rig.joints) j: Float32List((n + 1) * 4),
  };
  final place = Float32List((n + 1) * 3);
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
    final (at, turns) = rig.local(pose);
    place[i * 3] = at.x;
    place[i * 3 + 1] = at.y;
    place[i * 3 + 2] = at.z;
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
  final (speed, offset) = scorpionCrabRoot(rig.spec, mv.id);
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
  );
}
