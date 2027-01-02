/// Builds a scorpion / crab: hard faceted pieces in the style of the
/// characters (every face flat, the light baked into it, detail
/// painted), one rigid piece a joint, as an arthropod's shell is: each
/// tail segment, each claw's arm, forearm, hand and moving finger, each
/// leg's thigh, shin and foot, with a knuckle at each joint so no gap
/// opens as it bends.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart' show FacetLook, TexRect;
import 'package:engine3d/engine3d.dart';

import '../design.dart';
import '../elements.dart';
import '../mesher.dart';
import '../model.dart';
import '../rock.dart';
import '../rock_body.dart'
    show
        eyeLane,
        eyeRoom,
        inBreaks,
        openedStones,
        paintStoneBody,
        seatOnStone,
        Stone;
import '../spider/spec.dart' show Lofted;
import 'finish.dart';
import 'moves.dart';
import 'paint.dart';
import 'rig.dart';
import 'spec.dart';
import 'stone.dart';

/// [d] as plain data (pure: run it with `runInBackground`). Without
/// [moves] its clips are left out (quick fitting checks).
MonsterModel buildScorpionCrabModel(
  MonsterDesign d,
  FacetLook look, {
  bool moves = true,
}) {
  // (Current on a body that has hardly a triangle left is made plainer.)
  final StonesCut cut = {};
  var m = _build(d, look, moves, 0, cut: cut);
  for (var spare = 1; spare <= 2 && m.triangles >= 3200; spare++) {
    if (!m.pieces.any((p) => p.name.startsWith('arc'))) break;
    m = _build(d, look, moves, spare, cut: cut);
  }
  // (One made of stones is cut plainer by what its effects take.)
  for (var over = 0; over < 2 && m.triangles >= 3200; over++) {
    if (d.parts['elementSkin'] != 'rockMade') break;
    m = _build(
      d,
      look,
      moves,
      0,
      stoneMost: 3190 - (m.triangles - _stoneTriangles(m)) - over * 150,
      cut: cut,
    );
  }
  return m;
}

/// How much of [m] is its stones.
int _stoneTriangles(MonsterModel m) => m.pieces
    .where(
      (p) =>
          !p.glow &&
          p.name != 'tailGlobe' &&
          !RegExp('^(rock|crystal|growth)_').hasMatch(p.name) &&
          !RegExp(r'^(weed|vine|bristle)\d+$').hasMatch(p.name),
    )
    .fold<int>(0, (n, p) => n + p.mesh.triangleCount);

MonsterModel _build(
  MonsterDesign d,
  FacetLook look,
  bool moves,
  int spare, {
  int? stoneMost,
  StonesCut? cut,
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

  /// One big growth of the shell ([ScorpionCrabSpec.plates]) at [p] out
  /// along [n], [r] thick at its foot; a thorn curves toward [lean]. A
  /// [small] one is a single plain shape.
  void growth(
    Mesher m,
    Vector3 p,
    Vector3 n,
    Vector3 lean,
    double r,
    int i, {
    bool small = false,
  }) {
    var side = n.cross(lean);
    if (side.length < 1e-6) side = Vector3(1, 0, 0);
    side.normalize();
    final over = side.cross(n)..normalize();
    if (small && const {'cones', 'thorns', 'armour'}.contains(s.plates)) {
      spikeAt(m, p, n, lean, r * 3, r * 0.9, ScTex.spike);
      return;
    }
    switch (s.plates) {
      case 'cones':
        tubeAlong(
          m,
          [p - n * (r * 0.3), p + n * (r * 1.2), p + n * (r * 3)],
          [r * 1.1, r * 0.62, 0],
          over,
          6,
          ScTex.spike,
        );
      case 'thorns':
        final long = r * 6.5;
        tubeAlong(
          m,
          [
            p - n * (r * 0.4),
            p + n * (long * 0.35) + over * (long * 0.05),
            p + n * (long * 0.66) + over * (long * 0.24),
            p + n * (long * 0.8) + over * (long * 0.56),
          ],
          [r, r * 0.72, r * 0.42, 0],
          over,
          4,
          ScTex.spike,
        );
      case 'armour':
        tubeAlong(
          m,
          [
            p - n * (r * 0.3),
            p + n * (r * 1.1) + over * (r * 0.4),
            p + n * (r * 1.9) + over * (r * 1.7),
          ],
          [r * 0.95, r * 0.62, 0],
          over,
          4,
          ScTex.spike,
        );
      case 'crystals':
        for (var c = 0; c < (small ? 1 : 3); c++) {
          final a = i * 1.9 + c * 2.1;
          final dir =
              n +
              (side * math.cos(a) + over * math.sin(a)) * (c == 0 ? 0.12 : 0.6);
          dir.normalize();
          final w = r * const [0.72, 0.5, 0.36][c];
          final long = r * const [4.2, 2.5, 1.7][c];
          final at = p + (dir - n * dir.dot(n)) * (r * 0.5);
          tubeAlong(
            m,
            [at - n * (r * 0.3), at + dir * (long * 0.72), at + dir * long],
            [w * 0.85, w, 0],
            over,
            5,
            ScTex.crystal,
          );
        }
      case 'barnacles':
        for (var c = 0; c < (small ? 1 : 3); c++) {
          final a = i * 1.7 + c * 2.2;
          final at =
              p +
              (side * math.cos(a) + over * math.sin(a)) *
                  (c == 0 ? 0 : r * 1.15);
          _vent(m, at, n, r * const [0.95, 0.6, 0.45][c]);
        }
      case 'coral':
        _fan(m, p, n, i.isEven ? side : (side + over).normalized(), r * 3, i);
    }
  }

  final made = s.design.parts['elementSkin'] == 'rockMade';
  final rocks = made ? const <RockSeat>[] : _rockSeats(s, rig, body);

  /// Whether a stone stands at [p] (the shell's own growths leave it room).
  bool taken(Vector3 p) => rocks.any(
    (r) => (r.on(0, 0, 0) - p).length < r.size * math.max(1.1, r.long),
  );

  /// A heavy plate over [l] between [front] and [back] along it, standing
  /// off it toward its back edge, spikes along that edge.
  void plateOver(Mesher m, Lofted l, Vector3 at, double front, double back) {
    const cols = 8, reach = 1.78;
    final lift = 0.06 * u * math.sqrt(l.width / (0.4 * u));
    Vector3 q(double sv, int c, double off) {
      final a = -reach + 2 * reach * c / cols;
      return l.point(sv, a) + l.normal(sv, a) * off + at;
    }

    (double, double) uv(double sv, int c) => ScTex.shell.at(
      0.5 + (-reach + 2 * reach * c / cols) / (2 * math.pi),
      (1 - sv) / 2,
    );
    final rows = [front, (front + back) / 2, back];
    final offs = [lift * 0.12, lift * 0.62, lift];
    final mid = l.point((front + back) / 2, math.pi) + at;
    for (var c = 0; c < cols; c++) {
      for (var j = 0; j < 2; j++) {
        m.face(
          [
            q(rows[j], c, offs[j]),
            q(rows[j], c + 1, offs[j]),
            q(rows[j + 1], c + 1, offs[j + 1]),
            q(rows[j + 1], c, offs[j + 1]),
          ],
          [
            uv(rows[j], c),
            uv(rows[j], c + 1),
            uv(rows[j + 1], c + 1),
            uv(rows[j + 1], c),
          ],
          inside: mid,
          sort: up * (lift * 0.5),
        );
      }
      // Its thick back edge.
      m.face(
        [
          q(back, c, lift),
          q(back, c + 1, lift),
          q(back, c + 1, -lift * 0.2),
          q(back, c, -lift * 0.2),
        ],
        [
          ScTex.knob.at(0, 0.1),
          ScTex.knob.at(1, 0.1),
          ScTex.knob.at(1, 0.95),
          ScTex.knob.at(0, 0.95),
        ],
        inside: l.point(front, 0) + at,
      );
    }
    for (final c in const [1, 4, 7]) {
      if (taken(q(back + 0.04, c, lift * 0.8))) continue;
      growth(
        m,
        q(back + 0.04, c, lift * 0.8),
        l.normal(back, -reach + 2 * reach * c / cols),
        Vector3(0, 0, -1),
        (c == 4 ? 0.036 : 0.05) * u * math.sqrt(l.width / (0.4 * u)),
        c,
      );
    }
  }

  final grown = const {
    'cones',
    'thorns',
    'armour',
    'crystals',
    'barnacles',
    'coral',
  }.contains(s.plates);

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
      if (taken(p)) continue;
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

  final seats = _elementSeats(s, rig, body, spare);
  List<ElementSpark> sparks(MonsterClip c) => _sparks(c, tail: s.tail != null);

  /// The barnacles its jets blow out of, on the piece they stand on.
  void vents(Mesher m, String joint) {
    for (final e in seats) {
      if (e.kind != 'jet' || e.joint != joint) continue;
      final n = e.out.normalized(), r = e.tall * 0.17;
      _vent(m, e.at - n * (r * 0.75), n, r);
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
  } else if (grown) {
    final k = math.sqrt(sh.width / (0.5 * u)) * u;
    // (Behind a hermit's shell's mouth they would be inside it.)
    final first = s.backKind == 'spiral' ? -0.2 : -1.0;
    if (s.plates == 'armour') {
      const edges = [(0.93, 0.36), (0.42, -0.12), (-0.06, -0.62)];
      for (final (f, b) in edges) {
        if (b >= first) plateOver(front, sh, body, f, b);
      }
    }
    for (final (i, (sv, a, r)) in switch (s.plates) {
      'cones' => const [
        (0.1, 0.42, 0.05),
        (-0.05, -0.45, 0.042),
        (-0.5, 0.05, 0.04),
        (0.5, -0.12, 0.026),
        (-0.35, 0.95, 0.032),
        (-0.3, -1.0, 0.036),
        (0.45, 1.0, 0.024),
        (0.4, -0.95, 0.022),
      ],
      'thorns' => const [
        (0.55, 1.35, 0.018),
        (0.55, -1.35, 0.018),
        (0.2, 1.3, 0.026),
        (0.2, -1.3, 0.026),
        (-0.2, 1.25, 0.03),
        (-0.2, -1.25, 0.03),
        (-0.6, 1.1, 0.026),
        (-0.6, -1.1, 0.026),
        (0.05, 0.5, 0.017),
        (0.05, -0.5, 0.017),
        (-0.4, 0.45, 0.022),
        (-0.4, -0.45, 0.022),
      ],
      'crystals' => const [
        (-0.15, 0.1, 0.055),
        (-0.4, -0.55, 0.036),
        (-0.45, 0.7, 0.032),
        (0.2, -0.7, 0.022),
        (0.25, 0.85, 0.02),
      ],
      'barnacles' => const [
        (0.25, 0.75, 0.03),
        (0.1, -0.35, 0.036),
        (-0.05, -1.05, 0.03),
        (-0.1, 0.25, 0.024),
        (-0.55, 0.15, 0.04),
        (-0.5, 1.05, 0.034),
        (0.55, -0.7, 0.02),
      ],
      'coral' => const [
        (-0.1, 0.35, 0.05),
        (-0.15, -0.5, 0.044),
        (-0.55, 0.0, 0.055),
        (0.15, 1.1, 0.032),
        (0.1, -1.15, 0.036),
        (-0.5, 0.95, 0.036),
      ],
      _ => const <(double, double, double)>[],
    }.indexed) {
      if (sv < first || taken(sh.point(sv, a) + body)) continue;
      final n = sh.normal(sv, a);
      final lean = s.plates == 'thorns'
          ? Vector3(0, a.abs() > 1 ? 1 : 0.2, a.abs() > 1 ? -0.35 : -1)
          : Vector3(0, 0, -1);
      growth(front, sh.point(sv, a) + body, n, lean, r * k, i);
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
  if (s.eyeKind == 'glare' || s.eyeKind == 'single') {
    // Heavy brows, down to the middle over a glare.
    for (final e in s.eyes) {
      final r = e.radius, at = e.at + body;
      final (inner, outer) = s.eyeKind == 'single'
          ? (Vector3(-1.5, 0.45, 0.1), Vector3(1.5, 0.45, 0.1))
          : e.at.x > 0
          ? (Vector3(-1.5, -0.1, 0.55), Vector3(1.8, 1.35, -0.2))
          : (Vector3(1.5, -0.1, 0.55), Vector3(-1.8, 1.35, -0.2));
      final top = (inner + outer) / 2 + Vector3(0, 0.35, 0.45);
      tubeAlong(
        front,
        [at + inner * r, at + top * r, at + outer * r],
        [r * 0.3, r * 0.5, r * 0.22],
        up,
        5,
        ScTex.stalk,
        pointed: false,
      );
    }
  }
  vents(front, 'body');
  if (s.jaws != 'plain') {
    final fangs = s.jaws == 'fangs';
    final k = math.sqrt(sh.width / (0.5 * u));
    for (final side in const [1.0, -1.0]) {
      final at = sh.point(0.84, side * (fangs ? 2.55 : 2.2)) + body;
      final long = math.min((fangs ? 0.12 : 0.17) * u * k, at.y * 0.8);
      final out = Vector3(side, 0, 0);
      final ahead = Vector3(0, 0, 1);
      tubeAlong(
        front,
        fangs
            ? [
                at + up * (long * 0.15),
                at - up * (long * 0.45) + ahead * (long * 0.35),
                at - up * long + ahead * (long * 0.2) - out * (long * 0.12),
              ]
            : [
                at,
                at + ahead * (long * 0.7) + out * (long * 0.35),
                at +
                    ahead * (long * 1.2) -
                    out * (long * 0.35) -
                    up * (long * 0.2),
              ],
        [long * 0.2, long * 0.16, 0],
        up,
        5,
        ScTex.spike,
      );
    }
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
      } else if (s.plates == 'armour') {
        plateOver(bm, b, body, 0.75, -0.6);
      } else if (grown) {
        // (A growth or two on each, not the same on every one.)
        final i = s.backPlates.indexOf(b);
        for (final a in i.isEven ? const [0.5, -0.8] : const [-0.35, 0.9]) {
          if (taken(b.point(0.1, a) + body)) continue;
          growth(
            bm,
            b.point(0.1, a) + body,
            b.normal(0.1, a),
            Vector3(0, 0, -1),
            0.02 * u * k * (a.abs() > 0.6 ? 0.8 : 1),
            i,
            small: true,
          );
        }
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
      if (grown ||
          s.plates == 'spines' ||
          s.plates == 'crest' ||
          s.plates == 'knobs') {
        // Along the outside of the first whorl.
        // (path[0] is its mouth; the coil starts at path[1].)
        final centre = (path[1] + path[9]) / 2;
        for (final i in const [3, 5, 7, 9, 11]) {
          final p = path[i];
          final out = (p - centre)..x = 0;
          out.normalize();
          final at = p + out * (s.spiralRadii[i] * 0.9);
          if (taken(at)) continue;
          if (grown) {
            growth(bm, at, out, path[i + 1] - path[i], 0.034 * u, i);
          } else if (s.plates == 'knobs') {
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
    vents(bm, 'back');
    piece('back', 'back', bm);
  }

  // ------------------------------------------------------------- tail
  final tail = s.tail;
  // A piece that lights itself; a clear ball with a heart of light; and the
  // light in the end of a tail with no bulb.
  void shine(String name, String joint, Mesher m) =>
      pieces.add(MonsterPiece(name, joint, elementLit(m), glow: true));
  // (Only the far inside of its glass is there, dark: what crawls in it
  // shows from every side, with no see-through skin over it.)
  void ball(Vector3 c, double r, String joint) {
    final glass = Mesher(rig.bind[joint]!);
    final (rows, cols) = const [(6, 12), (4, 8), (3, 6)][spare];
    Vector3 on(double i, double j) {
      final th = math.pi * i / rows, ph = 2 * math.pi * j / cols;
      return Vector3(
        r * math.sin(th) * math.cos(ph),
        r * math.cos(th),
        r * math.sin(th) * math.sin(ph),
      );
    }

    for (var i = 0; i < rows; i++) {
      for (var j = 0; j < cols; j++) {
        final way = on(i + 0.5, j + 0.5);
        (double, double) uv(int a, int b) => ScTex.weed.at(b / cols, a / rows);
        glass.face(
          [
            c + on(i + 0.0, j + 0.0),
            if (i > 0) c + on(i + 0.0, j + 1.0),
            c + on(i + 1.0, j + 1.0),
            if (i < rows - 1) c + on(i + 1.0, j + 0.0),
          ],
          [
            uv(i, j),
            if (i > 0) uv(i, j + 1),
            uv(i + 1, j + 1),
            if (i < rows - 1) uv(i + 1, j),
          ],
          inside: c + way * 2,
          // (Behind all that is in it.)
          sort: way,
        );
      }
    }
    piece('tailGlobe', joint, glass);
    final heart = Mesher(
      rig.bind[joint]!,
      texels: elementPageTexels.toDouble(),
    );
    elementHeart(heart, c, 0.2 * r, sides: const [5, 4, 3][spare]);
    // (The room's light on the glass.)
    for (var q = 0; q < const [4, 2, 0][spare]; q++) {
      elementGlint(heart, [
        for (final (a, b) in const [
          (1.1, 0.1),
          (1.0, 0.9),
          (1.9, 0.75),
          (2.0, 0.2),
        ])
          c + on(a, q * 3 + b) * 1.01,
      ], c);
    }
    shine('tailHeart', joint, heart);
  }

  void lightTail(String joint, Vector3 a, Vector3 b, double r) {
    final parts = elementSeatGroups(s.design);
    if (parts.contains('globe')) {
      final (_, c, gr) = _globe(s, rig, body)!;
      ball(c, gr, joint);
    } else if (parts.contains('sting')) {
      final m = Mesher(rig.bind[joint]!, texels: elementPageTexels.toDouble());
      tubeAlong(
        m,
        [a + (b - a) * 0.35, a + (b - a) * 0.7, a + (b - a) * 1.02],
        [r * 1.12, r * 1.2, 0],
        Vector3(1, 0, 0),
        5,
        elementBulbTile,
      );
      shine('tailBulb', joint, m);
    }
  }

  if (tail != null) {
    final names = rig.tailJoints;
    final pts = [for (final p in tail.points) p + body];
    switch (tail.kind) {
      case 'curled' || 'straight':
        final tailRock = rocks.any((r) => r.joint == names[2]);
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
          // (On top: a curled one's first two would point at the ground.)
          final straight = tail.kind == 'straight';
          if (grown && (straight || i > 1) && !tailRock) {
            final th = tail.thetas[i];
            final dorsal =
                Vector3(0, math.cos(th), -math.sin(th)) *
                (straight ? -1.0 : 1.0);
            growth(
              tm,
              pts[i] + along * 0.5 + dorsal * (r * 0.9),
              dorsal,
              -along,
              r * 0.4,
              i,
              small: true,
            );
          }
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
        final parts = elementSeatGroups(s.design);
        if (_globe(s, rig, body) case (_, final c, final gr)
            when parts.contains('globe')) {
          final past = at + dir * (2 * gr);
          _tip(
            tp,
            s.tipKind,
            past - dir * (0.15 * gr),
            dir,
            curl,
            side,
            r * 0.62,
            len * _pastGlobe,
            bulb: null,
          );
          piece('tailTip', 'tailTip', tp);
          ball(c, gr, 'tailTip');
        } else if (parts.contains('sting')) {
          final lit = Mesher(at, texels: elementPageTexels.toDouble());
          _tip(tp, s.tipKind, at, dir, curl, side, r, len, bulb: lit);
          piece('tailTip', 'tailTip', tp);
          shine('tailBulb', 'tailTip', lit);
        } else if (parts.contains('point')) {
          // (What is left of its own round the foot of the crystal.)
          _tip(tp, s.tipKind, at, dir, curl, side, r, len * 0.6, bulb: tp);
          piece('tailTip', 'tailTip', tp);
        } else {
          _tip(tp, s.tipKind, at, dir, curl, side, r, len, bulb: tp);
          piece('tailTip', 'tailTip', tp);
        }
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
        lightTail(names[2], pts[2], pts[3], tail.radii[2]);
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
        lightTail(names[0], pts[0], pts[1], tail.radii[0] * 0.5);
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
    final cleaver = s.clawKind == 'cleaver';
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
    final fr = ar * (raptor || cleaver ? 1.25 : 1.1);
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
    vents(fm, 'fore$sx');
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
    // Teeth down the inside of its fingers, a big one in the middle.
    void teeth(Mesher m, List<Vector3> path, Vector3 way) {
      for (final (i, f) in const [0.3, 0.75, 1.2, 1.6].indexed) {
        final a = path[f.floor()], b = path[f.floor() + 1];
        spikeAt(
          m,
          a + (b - a) * (f % 1) + way * (fr0 * 0.75),
          way,
          b - a,
          fr0 * const [0.8, 1.15, 0.85, 0.55][i],
          fr0 * 0.36,
          ScTex.spike,
        );
      }
    }

    if (cleaver) {
      teeth(hm, fixed, p.open);
      spikes(hm, w[2], w[3], p.open, 3, pr * 0.92, pr * 0.42);
    }
    if (grown && !rocks.any((r) => r.joint == 'hand$sx')) {
      // The shell's growths on the outside of its hand.
      // (On top of one that opens sideways.)
      final flat = p.hinge.y.abs() > 0.7;
      final out =
          p.hinge * ((flat ? p.hinge.y : p.hinge.x * c.side) < 0 ? -1.0 : 1.0);
      for (final (i, (f, turn, r)) in const [
        (0.5, 0.75, 0.32),
        (0.28, -0.1, 0.22),
        (0.78, 0.15, 0.2),
      ].indexed) {
        final n = out + p.open * turn;
        n.y = math.max(n.y, 0.12);
        n.normalize();
        growth(
          hm,
          w[2] + (w[3] - w[2]) * f + n * (pr * 0.78),
          n,
          w[2] - w[3],
          pr * r * (s.plates == 'thorns' ? 0.6 : 1),
          i,
          small: i > 0 && const {'barnacles', 'crystals'}.contains(s.plates),
        );
      }
    }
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
    if (cleaver) teeth(dm, moving, -p.open);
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
    if (const {'armour', 'thorns', 'cones'}.contains(s.plates)) {
      // A spike on each knee.
      final n = ((p[1] - p[0]).normalized() - (p[2] - p[1]).normalized());
      n.normalize();
      growth(
        sm,
        p[1] + n * (r * 0.7),
        n,
        p[1] - p[2],
        r * 0.5,
        l.pair,
        small: true,
      );
    }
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
    } else if (s.legType == 'blade') {
      // A sickle: deep, thin, bowed out and coming to a point.
      final bow = (outward + up * 0.4) * (r * 0.8);
      tubeAlong(
        fm,
        [p[2], p[2] + along * 0.3 + bow, p[2] + along * 0.68 + bow * 0.7, p[3]],
        [r * 0.7, r * 1.15, r * 0.7, r * 0.05],
        up,
        k,
        ScTex.foot,
        flatSide: 0.5,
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
  var stones = const <RockSeat>[];
  // (Its stones first: on its back, it lies on them.)
  if (rocks.isNotEmpty) {
    shrinkUvs(pieces);
    final used = pieces.fold(0, (n, p) => n + p.mesh.triangleCount);
    final made = rockPieces(rocks, (j) => rig.bind[j]!, 3190 - used);
    pieces.addAll(made.pieces);
    stones = made.seats;
  }
  var without = 0;
  // (Made of stones: none of the rest of it is there.)
  if (made) {
    // (But an element's own glass and light, that stone carries as well.)
    final kept = [
      for (final p in pieces)
        if (p.name == 'tailGlobe' || (p.glow && p.name != 'tailBulb')) p,
    ];
    shrinkUvs(kept);
    final more = [
      'elementParts',
      'elementEffect',
    ].any((k) => (s.design.parts[k] ?? 'none') != 'none');
    final grows = const {'crystals', 'barnacles', 'coral'}.contains(s.plates);
    final wanted = _rockSeats(s, rig, body);
    final studded = wanted.any((r) => r.kind != 'slab');
    // (What its own stones are broken open on; and a sting of crystal.)
    final inside = wanted.where((r) => inBreaks.contains(r.kind)).firstOrNull;
    final geodes = inside != null;
    final point = wanted.any((r) => r.kind == 'point') ? 90 : 0;
    // (What its element's weed and lights take, and one growth a plate.)
    final lit = seats.isEmpty
        ? 0
        : elementFlames(
            s.design,
            seats,
            weed: ScTex.weed,
            weedTexels: scorpionCrabPageTexels,
          ).pieces.fold(0, (n, p) => n + p.mesh.triangleCount);
    final least = grows ? 50 * (1 + (s.backPlates.length + 1) ~/ 2) : 0;
    final looks = <StoneEye>[];
    final (stone, each) = stoneParts(
      s,
      rig,
      most:
          stoneMost ??
          kept.fold(
            math.min(
              geodes
                  ? (grows ? 2780 : 3190)
                  : studded
                  ? 2250
                  : more
                  ? 2600
                  : grows
                  ? 2900
                  : 3190,
              3190 - lit - least - point,
            ),
            (n, p) => n - p.mesh.triangleCount,
          ),
      limit: stoneMost != null || studded && !geodes
          ? null
          : kept.fold(
              3190 - lit - least - point,
              (n, p) => n! - p.mesh.triangleCount,
            ),
      seen: cut,
      without: (n) => without = n,
      eyes: looks,
      geodes: [
        for (final r in wanted)
          if (inBreaks.contains(r.kind)) r,
      ],
    );
    // (As far out as is clear of its other stones in every move, and of what
    // its eyes are seen by as it stands idle.)
    final stance = inside == null || inside.kind == 'geode'
        ? const <String, Matrix4>{}
        : stoneStance(rig);
    final sight = [
      if (stance.isNotEmpty)
        for (final (j, at, n, r) in looks)
          for (final p in [...eyeRoom(at, n, r), ...eyeLane(at, n, r)])
            stance[j]!.transformed3(p),
    ];
    final opened = inside == null
        ? const <RockSeat>[]
        : openedStones(
            each,
            inside.kind,
            fit: (seat) {
              if (seat.kind == 'geode') return seat;
              final to = stance[seat.joint]!, near = 0.45 * seat.size;
              final free = freeInMoves(
                rig,
                each,
                seat.seed,
                looks,
                seat.on(0, 0, 0),
                8 * seat.size,
              );
              return seat.standing(1, 1, (at) {
                final p = to.transformed3(at);
                return sight.every((q) => (q - p).length > near) && free(at);
              });
            },
          );
    // (And what is in those takes at the least.)
    final hollow = grows && geodes
        ? rockPieces(
            opened,
            (j) => rig.bind[j]!,
            0,
          ).pieces.fold(0, (n, p) => n + p.mesh.triangleCount)
        : 0;
    // (What grows on them has the room they leave, and so has what is set
    // in them.)
    var room = [...stone, ...kept].fold(
      math.min(studded ? 3040 : 3190, 3190 - lit - hollow),
      (n, p) => n - p.mesh.triangleCount,
    );
    List<Stone> of(String joint) => [
      for (final (j, q) in each)
        if (j == joint) q,
    ];
    // What lives or grows on rocks does on these, as it is.
    final grown = <MonsterPiece>[];
    if (grows) {
      void on(String joint, Lofted l, List<(double, double, double)> where) {
        final m = Mesher(rig.bind[joint]!);
        for (final (i, (sv, a, r)) in where.indexed) {
          final n = l.normal(sv, a), at = l.point(sv, a) + body;
          final high = of(joint)
              .map((q) => q.leaves(at, n))
              .whereType<double>()
              .fold<double?>(null, (a, b) => a == null ? b : math.max(a, b));
          if (high == null || high.abs() > 0.3 * u) continue;
          // (One of each, however full it is.)
          if (i > 0 && room - m.triangles < 50) break;
          growth(m, at + n * high, n, Vector3(0, 0, -1), r, i);
        }
        room -= m.triangles;
        if (m.triangles > 0) {
          grown.add(MonsterPiece('growth_$joint', joint, m.build()));
        }
      }

      final k = math.sqrt(sh.width / (0.5 * u)) * u;
      on('body', sh, [
        for (final (sv, a, r) in const [
          (-0.1, 0.35, 0.05),
          (-0.15, -0.5, 0.044),
          (-0.55, 0.0, 0.05),
          (0.2, 1.0, 0.03),
          (0.1, -1.1, 0.034),
        ])
          if (s.backKind != 'spiral' || sv > -0.2) (sv, a, r * k),
      ]);
      for (final (i, b) in s.backPlates.indexed) {
        if (i.isOdd || room < 50) continue;
        on('back', b, [(0.0, 0.4, 0.03 * u)]);
      }
    }
    shrinkUvs(grown);
    pieces
      ..clear()
      ..addAll(stone)
      ..addAll(grown)
      ..addAll(kept);
    if (wanted.isNotEmpty) {
      final used = pieces.fold(0, (n, p) => n + p.mesh.triangleCount);
      final made = rockPieces(
        [
          for (final r in wanted)
            if (r.kind == 'point' && r.joint.startsWith('tail'))
              r
            else if (r.kind != 'slab' && !inBreaks.contains(r.kind))
              seatOnStone(r, of(r.joint)),
          ...opened,
        ],
        (j) => rig.bind[j]!,
        3190 - used,
      );
      // (Their pictures stand in the quarter of its page that is free.)
      moveUvs(made.pieces, 0, 0.5);
      // (Worn flat on the ground, like the stones they stand on.)
      for (final p in made.pieces) {
        final at = p.mesh.positions, floor = -rig.bind[p.joint]!.y;
        for (var i = 1; i < at.length; i += 3) {
          if (at[i] < floor) at[i] = floor;
        }
      }
      pieces.addAll(made.pieces);
      stones = [
        ...made.seats,
        // (A slab is one of its own stones.)
        ...wanted.where((r) => r.kind == 'slab'),
      ];
    }
  }
  final low = _lowPoints(pieces);
  var clips = <MonsterClip>[
    if (moves)
      for (final mv in scorpionCrabMoves) _bake(rig, mv, low),
  ];

  // An element's weed and jets, each on a joint of its own.
  final joints = [
    for (final j in rig.joints) MonsterJoint(j, rig.parent[j], rig.bind[j]!),
  ];
  if (seats.isNotEmpty) {
    final grows = elementFlames(
      s.design,
      seats,
      weed: ScTex.weed,
      weedTexels: scorpionCrabPageTexels,
    );
    joints.addAll(grows.joints);
    pieces.addAll(grows.pieces);
    clips = burnClips(clips, joints, seats, sparks: sparks);
  }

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
        (elementSeatGroups(s.design).contains('globe')
                ? _sting(s, rig, body)!.$2
                : elementSeatGroups(s.design).contains('point')
                ? _crystalSting(s, rig, body)!.$3
                : made && tail.points.length > 6
                ? stoneSting(s) + body
                : tail.points.last + body) -
            rig.bind[last]!,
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
  var page = paintScorpionCrabPage(s, scale);
  var size = (scorpionCrabPageTexels * scale).round();
  var glowMap = paintElementSkin(
    s.design,
    page,
    size,
    scale,
    _elementPatches(s),
  );
  final lit = pieces.any((p) => p.glow);
  if (made) {
    page = paintStoneBody(
      page,
      size,
      scale,
      s.colors['shell']!,
      rock: stones.any((r) => r.kind != 'slab')
          ? widenForRock(s.design, page, size, scale, own: s.colors['shell']!)
          : null,
    );
    glowMap = widenGlow(glowMap, size);
    size *= 2;
  }
  if (rocks.isNotEmpty) {
    page = widenForRock(s.design, page, size, scale, own: s.colors['shell']!);
    glowMap = widenGlow(glowMap, size);
    size *= 2;
  }
  // A finish (china, rust, hot seams...): paint over all of it.
  final finish = s.design.parts['finish'] ?? 'none';
  if (finish != 'none') {
    glowMap = paintScorpionCrabFinish(
      finish,
      page,
      glowMap,
      size,
      scale,
      accent: s.colors['pattern']!,
      segments: s.backKind == 'segments',
      ownOnly: rocks.isNotEmpty && !made,
    );
  }
  final model = MonsterModel(
    design: s.design,
    look: look,
    joints: joints,
    pieces: pieces,
    page: page,
    pageSize: size,
    glowPage: lit ? paintElementPage(s.design, scale) : null,
    glowPageSize: lit ? elementPageTexels * scale : 0,
    glowMap: glowMap,
    effects: elementEffects(s.design, [
      ('core', math.max(sh.width, sh.length) * 1.5),
      if (s.claws.isNotEmpty) ('claw_L', sh.width * 0.9),
    ], mouthMetres: sh.width * 0.75),
    clips: clips,
    attach: attach,
    facts: {},
  );
  final (lo, hi) = elementBodyBounds(model);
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
    'clearLegs': s.clearLegs && !made,
    if (made) ...{
      'madeOf': 'stone',
      if ({
            ...stoneLeavesOut(s),
            if (without > 0)
              'ornaments':
                  'some of its small spikes and ridges: with all else on it '
                  'there are no triangles left for them',
          }
          case final l when l.isNotEmpty)
        'leftOut': l,
    },
    if (hasElement(s.design))
      'element': elementFacts(
        s.design,
        seats,
        clips: clips,
        sparks: seats.any((e) => e.kind == 'arc') ? sparks : null,
        rocks: stones,
      ),
  });
  return model;
}

/// A barnacle [r] wide at its foot, its mouth open along [n].
void _vent(Mesher m, Vector3 p, Vector3 n, double r) {
  var a = Vector3(0, 0, 1) - n * n.z;
  if (a.length < 0.1) a = Vector3(1, 0, 0) - n * n.x;
  a.normalize();
  final b = n.cross(a);
  const k = 6;
  Vector3 at(double rad, double h, int i) =>
      p +
      n * h +
      a * (math.cos(2 * math.pi * i / k) * rad) +
      b * (math.sin(2 * math.pi * i / k) * rad);
  (double, double) uv(double rad, int i) => ScTex.vent.at(
    0.5 + 0.5 * rad * math.cos(2 * math.pi * i / k),
    0.5 + 0.5 * rad * math.sin(2 * math.pi * i / k),
  );
  for (var i = 0; i < k; i++) {
    m.face(
      [
        at(r, -r * 0.3, i),
        at(r, -r * 0.3, i + 1),
        at(r * 0.58, r * 0.85, i + 1),
        at(r * 0.58, r * 0.85, i),
      ],
      [uv(1, i), uv(1, i + 1), uv(0.66, i + 1), uv(0.66, i)],
      inside: p - n * r,
      sort: n * (r * 0.5),
    );
  }
  m.face(
    [for (var i = 0; i < k; i++) at(r * 0.58, r * 0.85, i)],
    [for (var i = 0; i < k; i++) uv(0.66, i)],
    inside: p - n * r,
    sort: n * r,
  );
}

/// A fan of coral [high] standing on [p] along [n], spread along [wide]:
/// ragged fingers, seen from both sides.
void _fan(Mesher m, Vector3 p, Vector3 n, Vector3 wide, double high, int seed) {
  final thick = wide.cross(n)..normalize();
  const fingers = 5;
  for (var i = 0; i < fingers; i++) {
    final f = (i / (fingers - 1) - 0.5) * 2;
    final tall =
        high * (1 - 0.35 * f * f) * (0.78 + 0.32 * ((i * 3 + seed) % 4) / 3);
    final dir = (n + wide * (f * 0.85)).normalized();
    final across = (wide - dir * wide.dot(dir)).normalized();
    final foot = p + wide * (f * high * 0.14) - n * (high * 0.08);
    final mid = foot + dir * (tall * 0.6);
    final tip = foot + dir * tall + across * (f * tall * 0.1);
    final pts = [
      foot - across * (high * 0.09),
      foot + across * (high * 0.09),
      mid + across * (high * 0.19),
      tip,
      mid - across * (high * 0.17),
    ];
    final uv = [
      ScTex.spike.at(0.05, 0.3),
      ScTex.spike.at(0.05, 0.7),
      ScTex.spike.at(0.6, 0.9),
      ScTex.spike.at(0.97, 0.5),
      ScTex.spike.at(0.6, 0.1),
    ];
    for (final side in const [1.0, -1.0]) {
      m.face(pts, uv, inside: mid - thick * (side * high));
    }
  }
}

/// Where the weed hangs and the jets stand on [s] (none: it has none).
List<ElementSeat> _elementSeats(
  ScorpionCrabSpec s,
  ScorpionCrabRig rig,
  Vector3 body,
  int spare,
) {
  final groups = elementSeatGroups(s.design);
  if (groups.isEmpty) return const [];
  final k = s.design.sizes['elementSize'] ?? 1.0;
  final sh = s.shell;
  final big = math.sqrt(sh.width * sh.length) * k;
  final out = <ElementSeat>[];
  // (A hermit's back end is inside its shell.)
  final hermit = s.backKind == 'spiral';
  if (groups.contains('weed')) {
    for (final (sv, a, tall) in [
      (0.35, 1.5, 0.34),
      (0.1, -1.5, 0.42),
      if (!hermit) ...const [
        (-0.3, 1.5, 0.46),
        (-0.42, -1.45, 0.36),
        (-0.8, 0.7, 0.4),
        (-0.8, -0.35, 0.3),
      ],
    ]) {
      out.add(
        ElementSeat(
          'shell',
          'body',
          sh.point(sv, a) + body,
          sh.normal(sv, a),
          tall * big,
          kind: 'weed',
        ),
      );
    }
    for (final c in s.claws) {
      final p = c.points(c.rest);
      out
        ..add(
          ElementSeat(
            'claw',
            'fore${c.suffix}',
            (p.elbow + p.wrist) / 2 + body - Vector3(0, c.armRadius * 0.6, 0),
            Vector3(0, -1, 0),
            0.26 * big,
            kind: 'weed',
          ),
        )
        ..add(
          ElementSeat(
            'claw',
            'hand${c.suffix}',
            p.wrist +
                (p.knuckle - p.wrist) * 0.4 +
                body -
                Vector3(0, c.palmRadius * 0.6, 0),
            Vector3(0, -1, 0),
            0.22 * big,
            kind: 'weed',
          ),
        );
    }
  }
  // (None reaches the ground as it stands.)
  for (final (i, e) in out.indexed) {
    final room = 0.92 * e.at.y;
    if (e.tall > room) {
      out[i] = ElementSeat(
        e.group,
        e.joint,
        e.at,
        e.out,
        room,
        wide: e.tall / room,
        kind: e.kind,
      );
    }
  }
  // Current: across the gap of each claw (and between its jaws), from the
  // sting (a crab's claws, or its mouth) into the ground, and from claw to
  // claw to sting.
  final gap = <(String, String, Vector3, String, Vector3, double, double)>[];
  Vector3 tipOf(ClawSpec c) => c.points(c.rest).fixed.last + body;
  if (groups.contains('pincer')) {
    for (final c in s.claws) {
      final p = c.points(c.rest);
      gap.add((
        'pincer${c.suffix}',
        'hand${c.suffix}',
        p.fixed[1] + (p.fixed.last - p.fixed[1]) * 0.45 + body,
        'finger${c.suffix}',
        p.moving[1] + (p.moving.last - p.moving[1]) * 0.45 + body,
        2.4,
        6,
      ));
    }
    if (_jawTips(s) case final (Vector3, Vector3) j) {
      gap.add(('jaws', 'body', j.$1 + body, 'body', j.$2 + body, 1.2, 4));
    } else if (s.claws.isEmpty) {
      Vector3 at(double side) =>
          sh.point(0.92, side * 2.5) +
          sh.normal(0.92, side * 2.5) * (0.02 * s.u);
      gap.add(('jaws', 'body', at(1) + body, 'body', at(-1) + body, 1.2, 4));
    }
  }
  final sting = _sting(s, rig, body);
  if (groups.contains('arc')) {
    if (s.claws.length > 1) {
      gap.add((
        'arc',
        'hand${s.claws[0].suffix}',
        tipOf(s.claws[0]),
        'hand${s.claws[1].suffix}',
        tipOf(s.claws[1]),
        0.6,
        1.8,
      ));
    }
    for (final side in const [1, -1]) {
      final c = s.claws.where((c) => c.side == side).firstOrNull;
      final from = c == null
          ? ('body', sh.point(0.8, side * 1.1) + body)
          : ('hand${c.suffix}', tipOf(c));
      final to = sting ?? ('body', sh.point(-0.75, side * 0.5) + body);
      gap.add(('arc', from.$1, from.$2, to.$1, to.$2, 0.5, 1.6));
    }
  }
  if (groups.contains('zap')) {
    // (At least a little way ahead of its shell.)
    final ahead = Vector3(0, 0, sh.length * 0.5 + 0.6 * s.u);
    // (A tail that trails behind strikes nothing in front: its claws do.)
    final over =
        sting != null && sting.$2.y > sh.point(0, 0).y + body.y + 0.25 * s.u;
    for (final (joint, at) in [
      if (over)
        sting
      else if (s.claws.isNotEmpty)
        for (final c in s.claws.take(spare < 2 ? 2 : 1))
          ('hand${c.suffix}', tipOf(c))
      else
        ('body', sh.point(0.95, math.pi) + body),
    ]) {
      gap.add(('zap', joint, at, elementGround, ahead, 1.3, 9));
      out.add(
        ElementSeat(
          'zap',
          joint,
          at,
          Vector3(0, 1, 0),
          0.42 * s.u * k,
          kind: 'flash',
          spare: spare,
          toJoint: elementGround,
          to: ahead,
        ),
      );
    }
  }
  for (final (g, (group, from, a, to, b, wide, most)) in gap.indexed) {
    final ground = to == elementGround;
    out.add(
      ElementSeat(
        group,
        from,
        a,
        ground ? Vector3(0, -1, 0) : (b - a).normalized(),
        ground ? math.max(0.1 * s.u, a.y) : math.max(1e-3, (b - a).length),
        wide: wide * k,
        kind: 'arc',
        toJoint: to,
        to: b,
        gap: g,
        spare: spare,
        most: most,
      ),
    );
  }
  if (groups.contains('globe') && s.tail != null) {
    final (joint, at, r) = _globe(s, rig, body)!;
    final many = const [5, 3, 2][spare];
    for (var i = 0; i < many; i++) {
      out.add(
        ElementSeat(
          'globe',
          joint,
          at,
          Vector3(0, 1, 0),
          r * 0.96,
          wide: 2.6,
          kind: 'filament',
          gap: 20 + i,
          spare: spare,
          turn: i,
          phase: i / many,
        ),
      );
    }
  }
  if (groups.contains('jet')) {
    for (final (sv, a, tall) in [
      if (hermit) ...const [(0.1, 0.8, 0.5), (0.1, -0.8, 0.42)] else ...const [
        (-0.28, 0.62, 0.75),
        (-0.4, -0.55, 0.58),
        (-0.7, 0.1, 0.4),
      ],
    ]) {
      final n = sh.normal(sv, a);
      final r = tall * big * 0.17;
      out.add(
        ElementSeat(
          'shell',
          'body',
          sh.point(sv, a) + n * (r * 0.75) + body,
          n,
          tall * big,
          kind: 'jet',
        ),
      );
    }
    if (s.backKind == 'segments') {
      final b = s.backPlates[2];
      final tall = 0.5 * big;
      out.add(
        ElementSeat(
          'shell',
          'back',
          b.point(0, 0.3) + b.normal(0, 0.3) * (tall * 0.13) + body,
          b.normal(0, 0.3),
          tall,
          kind: 'jet',
        ),
      );
    }
  }
  return out;
}

/// Where stones grow on [s] (none: it has none), the ones that matter most
/// first: a body with no triangles to spare loses the last.
List<RockSeat> _rockSeats(
  ScorpionCrabSpec s,
  ScorpionCrabRig rig,
  Vector3 body,
) {
  final groups = elementSeatGroups(s.design);
  final kinds = const [
    'geode',
    'crystal',
    'gold',
    'slab',
  ].where(groups.contains);
  final out = <RockSeat>[];
  final k = s.design.sizes['elementSize'] ?? 1.0;
  final sh = s.shell;
  // (Not small on a scorpion's narrow front.)
  final big = math.max(0.5 * s.u, math.sqrt(sh.width * sh.length)) * k;
  final hermit = s.backKind == 'spiral';

  /// Over the curve of [l] round its ([sv], [a]).
  Vector3 Function(double, double, double) over(Lofted l, double sv, double a) {
    final round = (l.point(sv, a + 0.05) - l.point(sv, a - 0.05)).length / 0.1;
    // (On its armour, where it has any, and down through it.)
    final plate = s.plates == 'armour'
        ? 0.055 * s.u * math.sqrt(l.width / (0.4 * s.u))
        : 0.0;
    return (x, y, out) {
      final lift = out < 0
          ? out
          : out + plate * (groups.contains('slab') ? 1.7 : 1);
      final q = (sv + y * 2 / l.length).clamp(-0.94, 0.94);
      final b = a - x / round;
      return l.point(q, b) + l.normal(q, b) * lift + body;
    };
  }

  /// Round a limb: at [c] on its middle line along [axis], out along [way],
  /// [r] thick.
  Vector3 Function(double, double, double) round(
    Vector3 c,
    Vector3 axis,
    Vector3 way,
    double r,
  ) {
    final d = axis.normalized();
    final o = (way - d * d.dot(way)).normalized(), side = o.cross(d);
    return (x, y, lift) {
      final t = (x / r).clamp(-1.9, 1.9);
      return c + d * y + (o * math.cos(t) - side * math.sin(t)) * (r + lift);
    };
  }

  // (How big a stone is for its place: its own share of the kind's.)
  double of(String kind) => switch (kind) {
    'geode' => 0.215,
    'crystal' => 0.15,
    'gold' => 0.21,
    _ => 0.25,
  };
  for (final kind in kinds) {
    final r = of(kind) * big;
    void shell(double from, double a, double f, {double long = 1}) {
      if (hermit && from < -0.1) return;
      // (Never over an eye: further back, or left out.)
      final wide = math.min(r * f, 0.4 * sh.width);
      bool blind(double sv) => s.eyes.any(
        (e) => (e.at - sh.point(sv, a)).length < e.radius + 0.9 * wide,
      );
      var sv = from;
      while (blind(sv) && sv > from - 0.35 && !hermit) {
        sv -= 0.05;
      }
      if (blind(sv) && (f < 1 || hermit)) return;
      out.add(
        RockSeat(
          kind,
          'body',
          wide,
          over(sh, sv, a),
          seed: out.length + 1,
          long: long,
          small: f < 0.6,
        ),
      );
    }

    switch (kind) {
      case 'geode':
        shell(-0.14, 0.42, 1, long: 1.25);
        shell(-0.42, -0.72, 0.68);
        shell(0.3, -0.5, 0.42);
      case 'crystal':
        shell(-0.2, 0.14, 1);
        shell(-0.42, -0.72, 0.76);
        shell(0.06, 0.95, 0.6);
        shell(0.22, -0.62, 0.5);
      case 'gold':
        shell(-0.16, 0.24, 1);
        shell(-0.46, -0.66, 0.72);
        shell(0.2, -0.62, 0.55);
        shell(-0.02, 1.15, 0.5);
      default:
        // (Front to back, each over the one before it.)
        shell(-0.56, 0, 0.92);
        shell(-0.16, 0, 1);
        shell(0.24, 0, 0.8);
    }
    if (hermit) {
      // On its shell, round the outside of the coil.
      final path = [for (final p in s.spiralPath) p + body];
      final centre = (path[1] + path[9]) / 2;
      for (final (i, side, f) in const [
        (4, 0.55, 1.0),
        (6, -0.5, 0.75),
        (3, -0.75, 0.55),
        (8, 0.3, 0.55),
      ]) {
        final rad = s.spiralRadii[i];
        final way = (path[i] - centre)
          ..x = 0
          ..normalize();
        final c = Vector3(math.cos(side * 1.2), math.sin(side * 1.2), 0);
        out.add(
          RockSeat(
            kind,
            'back',
            math.min(r * f, rad * 0.95),
            round(
              path[i],
              path[i + 1] - path[i - 1],
              way * c.x + Vector3(c.y, 0, 0),
              rad * 0.94,
            ),
            seed: out.length + 1,
            small: f < 0.6,
          ),
        );
      }
    }
    for (final (i, b) in s.backPlates.indexed) {
      final many = s.backPlates.length > 1;
      if (kind != 'slab' && kind != 'gold' && many && i.isOdd) continue;
      final a = kind == 'slab' ? 0.0 : (i.isEven ? -0.42 : 0.5);
      out.add(
        RockSeat(
          kind,
          'back',
          math.min(
            r * (many ? (kind == 'gold' ? 0.6 : 0.75) : 1),
            b.width * (kind == 'slab' ? 0.46 : 0.36),
          ),
          over(b, 0, a),
          seed: out.length + 1,
          small: many,
        ),
      );
    }
    for (final c in s.claws) {
      final p = c.points(c.rest);
      final flat = p.hinge.y.abs() > 0.7;
      final way =
          p.hinge * ((flat ? p.hinge.y : p.hinge.x * c.side) < 0 ? -1.0 : 1.0);
      way.y = math.max(way.y, 0.35);
      out.add(
        RockSeat(
          kind,
          'hand${c.suffix}',
          math.min(r, c.palmRadius * (kind == 'geode' ? 0.66 : 0.8)),
          round(
            p.wrist + (p.knuckle - p.wrist) * 0.55 + body,
            p.knuckle - p.wrist,
            way,
            c.palmRadius * 0.74,
          ),
          seed: out.length + 1,
          small: true,
        ),
      );
    }
    if (s.tail case final t? when t.points.length > 6 && kind != 'geode') {
      // (On top: a curled one's first two would point at the ground.)
      final straight = t.kind == 'straight';
      for (var i = straight ? 0 : 2; i < 5; i++) {
        final th = t.thetas[i];
        out.add(
          RockSeat(
            kind,
            rig.tailJoints[i],
            t.radii[i] * (kind == 'crystal' ? 0.85 : 1.1) * math.min(k, 1.3),
            round(
              (t.points[i] + t.points[i + 1]) / 2 + body,
              t.points[i + 1] - t.points[i],
              Vector3(0, math.cos(th), -math.sin(th)) * (straight ? -1.0 : 1.0),
              t.radii[i] * 0.95,
            ),
            seed: out.length + 1,
            small: true,
          ),
        );
      }
    }
  }
  if (groups.contains('point')) {
    void point(String joint, Vector3 at, Vector3 dir, double r, double long) {
      var x = Vector3(1, 0, 0) - dir * dir.x;
      if (x.length < 0.2) x = Vector3(0, 0, 1) - dir * dir.z;
      x.normalize();
      final y = dir.cross(x);
      out.add(
        RockSeat(
          'point',
          joint,
          r,
          (a, b, lift) => at + x * a + y * b + dir * lift,
          seed: out.length + 1,
          long: long / r,
        ),
      );
    }

    if (_crystalSting(s, rig, body) case (final j, final at, final to)?) {
      final t = s.tail!, dir = to - at;
      final r = t.points.length > 6 ? t.radii[5] * 1.15 : 0.03 * s.u;
      point(j, at, dir.normalized(), r * math.sqrt(k), dir.length);
    } else if (s.claws.isNotEmpty) {
      // (No tail: a spike of it on each claw.)
      for (final c in s.claws) {
        final p = c.points(c.rest);
        final way = Vector3(c.side * 0.8, 0.9, 0) - p.along * 0.5;
        way.normalize();
        point(
          'hand${c.suffix}',
          p.wrist +
              (p.knuckle - p.wrist) * 0.4 +
              body +
              way * (c.palmRadius * 0.6),
          way,
          c.palmRadius * 0.4,
          c.palmRadius * 2.1 * k,
        );
      }
    } else {
      final n = sh.normal(-0.3, 0);
      point('body', sh.point(-0.3, 0) + body, n, 0.06 * big, 0.45 * big);
    }
  }
  // (None that would reach the ground as it stands: a tail curled low.)
  return [
    for (final q in out)
      if (q.kind == 'point' ||
          !rockPieces([q], (_) => Vector3.zero(), 3000).pieces.any((p) {
            final at = p.mesh.positions;
            for (var i = 1; i < at.length; i += 3) {
              if (at[i] < 0) return true;
            }
            return false;
          }))
        q,
  ];
}

/// The crystal it has for a sting: its joint, its foot and its point (null:
/// no tail).
(String, Vector3, Vector3)? _crystalSting(
  ScorpionCrabSpec s,
  ScorpionCrabRig rig,
  Vector3 body,
) {
  final t = s.tail;
  if (t == null) return null;
  final k = s.design.sizes['elementSize'] ?? 1.0;
  final p = t.points;
  if (p.length > 6) {
    final d = p[6] - p[5];
    return (
      rig.tailJoints.last,
      p[5] + d.normalized() * (t.radii[5] * 0.5) + body,
      p[5] + d * (1.35 * k) + body,
    );
  }
  final d = (p.last - p[p.length - 2]).normalized();
  final long = 0.2 * s.u * k;
  final at = p.last + body - d * (0.02 * s.u);
  // (Up off the ground, where its tail trails along it.)
  final least = math.max(0.0, (0.06 * s.u - at.y) / long);
  if (d.y < least) {
    d.y = least;
    d.normalize();
  }
  return (rig.tailJoints.last, at, at + d * long);
}

/// Where an element's skin goes on the page: the shell, the back, the
/// tail, the claws and the legs.
List<ElementPatch> _elementPatches(ScorpionCrabSpec s) {
  final cell = 0.085 * s.u;
  Vector3 Function(double, double) on(Lofted l) =>
      (u, v) => l.point(1 - 2 * v, (u - 0.5) * 2 * math.pi) / cell;
  // (Its belly keeps its skin.)
  double top(double u, double v) =>
      1 - (((u - 0.5).abs() * 2 - 0.6) / 0.12).clamp(0.0, 1.0);
  // A tube's own size, so a light on a leg is as round as on the shell;
  // [much] of it, fading out by [to] along.
  var n = 0.0;
  ElementPatch tube(
    TexRect t,
    double long,
    double r,
    double much, {
    double to = 2,
    bool both = true,
  }) {
    final o = n += 3.7;
    return ElementPatch(
      t,
      6,
      3,
      much: (u, v) => much * (1 - ((u - to) / 0.25 + 0.5).clamp(0.0, 1.0)),
      place: (u, v) {
        final a = 2 * math.pi * v;
        return Vector3(
          20 + o + r * math.sin(a) / cell,
          r * math.cos(a) / cell,
          u * long / cell,
        );
      },
      // (Both its ends are joints.)
      seam: (u, v) => math
          .max(1 - u / 0.16, both ? 1 - (1 - u) / 0.16 : 0.0)
          .clamp(0.0, 1.0),
    );
  }

  return [
    ElementPatch(
      ScTex.shell,
      9,
      5,
      much: top,
      place: on(s.shell),
      // (Down its middle, and along its rim and its back edge.)
      seam: (u, v) {
        final side = (u - 0.5).abs() * 2;
        return math
            .max(
              1 - side / 0.09,
              math.max(
                1 - (side - 0.52).abs() / 0.1,
                1 - (0.93 - v).abs() / 0.12,
              ),
            )
            .clamp(0.0, 1.0);
      },
    ),
    if (s.backPlates.isNotEmpty)
      ElementPatch(
        ScTex.back,
        9,
        s.backKind == 'segments' ? 1 : 5,
        much: top,
        place: on(s.backPlates[s.backPlates.length ~/ 2]),
        seam: (u, v) => (1 - (0.9 - v).abs() / 0.22).clamp(0.0, 1.0),
      ),
    if (s.backKind == 'spiral') const ElementPatch(ScTex.spiral, 8, 8),
    if (s.tail case final t?) ...[
      tube(ScTex.tail, (t.points[1] - t.points[0]).length, t.radii[0], 1),
      tube(ScTex.tip, 3 * t.radii[0], t.radii[0], 1, both: false),
    ],
    if (s.claws.firstOrNull case final c?) ...[
      tube(ScTex.arm, c.armLength, c.armRadius, 0.6),
      tube(ScTex.palm, c.palmLength, c.palmRadius, 1),
      // (Only its root: a claw's edge is worn clean.)
      tube(
        ScTex.finger,
        c.fingerLength,
        c.fingerRadius,
        0.7,
        to: 0.55,
        both: false,
      ),
    ],
    if (s.legs.firstOrNull case final l?) ...[
      tube(ScTex.thigh, l.lengths[0], l.radius, 0.7),
      tube(ScTex.shin, l.lengths[1], l.radius * 0.8, 0.55),
      tube(ScTex.foot, l.lengths[2], l.radius * 0.6, 0.4, to: 0.5, both: false),
    ],
  ];
}

/// How much of a tail's tip still comes after a plasma ball on it.
const _pastGlobe = 0.7;

/// Where current leaves its tail (null: it has none): the last joint, and
/// the point of its sting.
(String, Vector3)? _sting(ScorpionCrabSpec s, ScorpionCrabRig rig, Vector3 b) {
  final tail = s.tail;
  if (tail == null) return null;
  final joint = rig.tailJoints.last;
  if (elementSeatGroups(s.design).contains('globe')) {
    final (_, at, r) = _globe(s, rig, b)!;
    if (tail.points.length < 7) return (joint, at);
    final p = tail.points, dir = (p[6] - p[5]).normalized();
    return (
      joint,
      at +
          dir * (0.85 * r) +
          (_tipEnd(s, tail, needle: true) - p[5]) * _pastGlobe,
    );
  }
  return (joint, _tipEnd(s, tail) + b);
}

/// The plasma ball at the end of its tail: its joint, its middle and its
/// size (null: no tail).
(String, Vector3, double)? _globe(
  ScorpionCrabSpec s,
  ScorpionCrabRig rig,
  Vector3 body,
) {
  final tail = s.tail;
  if (tail == null) return null;
  final k = (s.design.sizes['elementSize'] ?? 1.0).clamp(0.7, 1.4);
  final p = tail.points;
  if (p.length < 7) {
    final r = 0.085 * s.u * k;
    return (rig.tailJoints.last, _offGround(p.last + body, r), r);
  }
  final r = math.max(2.3 * tail.radii[5], 0.07 * s.u) * k;
  final dir = (p[6] - p[5]).normalized();
  return (rig.tailJoints.last, _offGround(p[5] + dir * r + body, r), r);
}

/// A ball [r] big at [at], or no lower than it can lie.
Vector3 _offGround(Vector3 at, double r) =>
    Vector3(at.x, math.max(at.y, r * 1.02), at.z);

/// The points of its jaws (body space), or null where it has none that
/// face each other.
(Vector3, Vector3)? _jawTips(ScorpionCrabSpec s) {
  if (s.jaws == 'plain') return null;
  final sh = s.shell, fangs = s.jaws == 'fangs';
  Vector3 tip(double side) {
    final at = sh.point(0.84, side * (fangs ? 2.55 : 2.2));
    final long = _jawLong(s, at.y);
    return fangs
        ? at + Vector3(-side * 0.12 * long, -long, 0.2 * long)
        : at + Vector3(-side * 0.35 * long, -0.2 * long, 1.2 * long);
  }

  return (tip(1), tip(-1));
}

/// How long a jaw is, its root [y] over the shell's middle.
double _jawLong(ScorpionCrabSpec s, double y) => math.min(
  (s.jaws == 'fangs' ? 0.12 : 0.17) *
      s.u *
      math.sqrt(s.shell.width / (0.5 * s.u)),
  (y + s.height) * 0.8,
);

/// When current leaps in each move: across its pincers as they work, into
/// the ground as it casts, now and then as it stands.
List<ElementSpark> _sparks(MonsterClip c, {required bool tail}) {
  ElementSpark at(String group, double t, double lasts) =>
      (group: group, at: t, lasts: lasts);
  final hit = c.events.firstOrNull?.$1 ?? 0;
  return switch (c.id) {
    'idle' => [
      at('pincerL', 0.4, 0.17),
      at('pincerR', 1.6, 0.2),
      at('jaws', 2.4, 0.13),
    ],
    'battleIdle' => [
      at('pincerL', 0.2, 0.17),
      at('jaws', 0.55, 0.13),
      at('pincerR', 0.87, 0.17),
    ],
    // (It crackles as they open, and bites with it.)
    'attack' || 'clawSwipe' => [
      for (final g in const ['pincerL', 'pincerR'])
        at(g, math.max(0.07, hit - 0.27), 0.34),
      at('jaws', hit - 0.1, 0.2),
    ],
    // (Claws brought down let it into the ground.)
    'sting' => [if (!tail) at('zap', hit, 0.27)],
    'castMagic' => [
      for (final g in const ['pincerL', 'pincerR']) at(g, hit - 0.4, 0.2),
      at('jaws', hit - 0.4, 0.4),
      at('arc', hit - 0.14, 0.34),
      // (Its tail up behind its raised claws: it strikes between them.)
      if (tail) at('zap', hit - 0.07, 0.3),
    ],
    'clackCall' => [
      for (final t in scorpionCrabClacks) ...[
        at('pincerL', t - 0.1, 0.07),
        at('pincerR', t - 0.1, 0.07),
      ],
    ],
    _ => const [],
  };
}

/// Where the point of a segmented tail's tip is (see [_tip]; [needle]:
/// with nothing but the needle of one that has one).
Vector3 _tipEnd(ScorpionCrabSpec s, TailSpec tail, {bool needle = false}) {
  final p = tail.points, th = tail.tipTheta;
  if (p.length < 7) return p.last;
  final way = p[6] - p[5], len = way.length;
  final dir = way.normalized();
  final curl = Vector3(0, -math.cos(th), math.sin(th));
  final (on, over) = switch (s.tipKind) {
    'bulb' => (needle ? 0.2 : 0.95, 0.3),
    'club' => (0.9, 0.0),
    'blade' => (1.3, 0.0),
    'pincer' => (1.2, 0.0),
    _ => (needle ? 0.35 : 0.95, 0.35),
  };
  return p[5] + dir * (len * on) + curl * (len * over);
}

/// A segmented tail's tip of [kind] at [at] along [dir] ([curl]: the way
/// it curls on, [side] across), [r] thick, [len] long.
/// Its main part goes in [bulb], or is left out (null: a ball stands there)
/// where a needle comes after it.
void _tip(
  Mesher m,
  String kind,
  Vector3 at,
  Vector3 dir,
  Vector3 curl,
  Vector3 side,
  double r,
  double len, {
  required Mesher? bulb,
}) {
  // (Its bulb lights itself, on a mesh of its own.)
  final b = bulb ?? m;
  final t = identical(b, m) ? ScTex.tip : elementBulbTile;
  switch (kind) {
    case 'bulb':
      final end = bulb == null ? at : at + dir * (len * 0.75);
      if (bulb != null) {
        tubeAlong(
          b,
          [at, at + dir * (len * 0.3), end],
          [r * 1.1, r * 1.9, r * 1.2],
          side,
          7,
          t,
          pointed: false,
        );
      }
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
        ScTex.tip,
      );
    case 'club':
      final mid = at + dir * (len * 0.55);
      tubeAlong(
        b,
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
        b,
        [at, at + dir * (len * 0.35), at + dir * (len * 1.3)],
        [r * 0.9, r * 2.0, 0],
        -curl,
        4,
        t,
        flatSide: 0.22,
      );
    case 'pincer':
      final base = at + dir * (len * 0.3);
      tubeAlong(b, [at, base], [r * 0.9, r * 1.0], side, 6, t, pointed: false);
      for (final sx in const [1.0, -1.0]) {
        final b0 = base + side * (sx * r * 0.6);
        tubeAlong(
          b,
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
      final end = bulb == null ? at : at + dir * (len * 0.6);
      if (bulb != null) {
        tubeAlong(
          b,
          [at, at + dir * (len * 0.3), end],
          [r * 0.95, r * 1.35, r * 0.75],
          side,
          6,
          t,
          pointed: false,
        );
      }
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
        ScTex.tip,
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

/// The lowest point of [joints] in [p].
double _lowestOf(
  ScorpionCrabRig rig,
  ScPose p,
  Map<String, List<Vector3>> low,
  bool Function(String joint) joints,
) {
  final world = rig.world(p);
  var lo = double.infinity;
  low.forEach((j, points) {
    if (!joints(j)) return;
    final w = world[j]!;
    for (final v in points) {
      lo = math.min(lo, w.transformed3(v).y);
    }
  });
  return lo;
}

/// How much straighter the tail of one lying on its back ([p]: how its
/// fall ends) is laid out, by the least that keeps it out of the ground:
/// its body lies on the ground, not on its tail.
double _tailLaid(
  ScorpionCrabRig rig,
  ScPose p,
  Map<String, List<Vector3>> low,
) {
  if (rig.tailJoints.isEmpty) return 0;
  bool tail(String j) => j.startsWith('tail');
  p.offset.y -= _lowestOf(rig, p, low, (j) => !tail(j));
  final told = p.tailCurl;
  bool clear(double by) {
    p.tailCurl = told - by;
    return _lowestOf(rig, p, low, tail) >= -0.002 * rig.spec.u;
  }

  // (Steps first: a long one can clear, touch, then clear again.)
  var under = 0.0, by = 0.0;
  while (by < 6 && !clear(by)) {
    under = by;
    by += 0.2;
  }
  for (var k = 0; k < 8 && by > 0; k++) {
    final m = (under + by) / 2;
    if (clear(m)) {
      by = m;
    } else {
      under = m;
    }
  }
  return by;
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
  final laid = mv.id == 'ko'
      ? _tailLaid(rig, mv.pose(rig, mv.duration), low)
      : 0.0;
  for (var i = 0; i <= n; i++) {
    final t = math.min(mv.duration, i / monsterClipFps);
    times[i] = t;
    // (A loop's last key is its first.)
    final told = mv.pose(rig, mv.loop && i == n ? 0 : t);
    if (laid > 0) {
      final k = (t / mv.duration * 2.5 - 0.3).clamp(0.0, 1.0);
      told.tailCurl -= laid * k * k * (3 - 2 * k);
    }
    final pose = _aboveGround(rig, told, low);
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
