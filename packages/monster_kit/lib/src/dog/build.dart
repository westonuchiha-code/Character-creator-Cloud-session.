/// Builds a dog: faceted pieces in the characters' style (each face flat,
/// the light baked in, detail painted). The trunk and neck are one
/// skinned piece that bends along the back, each leg one skinned piece
/// over its four joints, the ears and the tail skinned too; the head,
/// jaw, tongue, paws and collar are rigid pieces on their joints.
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

double _smooth(double a, double b, double x) {
  final t = ((x - a) / (b - a)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

double _lerp(double a, double b, double t) => a + (b - a) * t;

/// One ring of a skinned loft: its corners (the first on top, round
/// toward +X), where its faces count as inside, how far along the
/// picture it is, and what its corners follow.
class _Ring {
  _Ring(this.pts, this.v, Map<String, double> weights)
    : weights = List.filled(pts.length, weights);

  /// Each corner following its own.
  _Ring.each(this.pts, this.v, this.weights);
  final List<Vector3> pts;
  final double v;
  final List<Map<String, double>> weights;

  Vector3 get mid =>
      pts.fold(Vector3.zero(), (a, b) => a + b) / pts.length.toDouble();
}

/// A ring of [k] corners round [c]: [up] * [top] (or [bottom] below)
/// and [side] * [wide], squared off by [e].
List<Vector3> _oval(
  Vector3 c,
  Vector3 up,
  Vector3 side,
  double wide,
  double top,
  double bottom,
  int k, {
  double e = 2.2,
}) {
  double pw(double x) => x.sign * math.pow(x.abs(), 2 / e);
  return [
    for (var i = 0; i < k; i++)
      () {
        final a = -math.pi + 2 * math.pi * i / k;
        final ca = math.cos(a), sa = math.sin(a);
        return c +
            side * (wide * pw(sa)) +
            up * ((ca >= 0 ? top : bottom) * pw(ca));
      }(),
  ];
}

/// [rings] joined into a skin on [r] (u round, v along), closed with a
/// fan at each end ([first], [last]: the fans' points; null: left open).
void _loft(
  Mesher m,
  List<_Ring> rings,
  TexRect r, {
  Vector3? first,
  Vector3? last,
}) {
  final k = rings.first.pts.length;
  for (var j = 0; j + 1 < rings.length; j++) {
    final a = rings[j], b = rings[j + 1];
    final inside = (a.mid + b.mid) / 2;
    for (var i = 0; i < k; i++) {
      final i1 = (i + 1) % k;
      m.face(
        [a.pts[i], a.pts[i1], b.pts[i1], b.pts[i]],
        [
          r.at(i / k, a.v),
          r.at((i + 1) / k, a.v),
          r.at((i + 1) / k, b.v),
          r.at(i / k, b.v),
        ],
        inside: inside,
        weights: [a.weights[i], a.weights[i1], b.weights[i1], b.weights[i]],
      );
    }
  }
  for (final (ring, tip, back) in [
    (rings.first, first, rings[1]),
    (rings.last, last, rings[rings.length - 2]),
  ]) {
    if (tip == null) continue;
    final inside = (ring.mid + back.mid) / 2;
    for (var i = 0; i < k; i++) {
      final i1 = (i + 1) % k;
      m.face(
        [ring.pts[i], ring.pts[i1], tip],
        [
          r.at(i / k, ring.v),
          r.at((i + 1) / k, ring.v),
          r.at((i + 0.5) / k, ring.v),
        ],
        inside: inside,
        weights: [ring.weights[i], ring.weights[i1], ring.weights[i]],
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

/// The ear's half width at each row (0 the foot .. 1 the tip), by kind.
const dogEarRows = [0.0, 0.14, 0.3, 0.46, 0.62, 0.8, 1.0];
List<double> _earWidths(String kind) => switch (kind) {
  'drop' => [0.62, 0.86, 0.98, 1.0, 0.92, 0.72, 0.3],
  'long' => [0.55, 0.78, 0.92, 1.0, 0.98, 0.82, 0.36],
  'bat' => [0.72, 0.98, 1.0, 0.9, 0.72, 0.46, 0.14],
  'rose' => [0.66, 0.92, 1.0, 0.9, 0.7, 0.44, 0.14],
  'cat' ||
  'catLarge' ||
  'catSmall' ||
  'tufted' ||
  'folded' ||
  'curled' => [1.0, 0.95, 0.84, 0.68, 0.49, 0.28, 0.05],
  'button' => [0.7, 0.96, 1.0, 0.9, 0.7, 0.44, 0.12],
  'catRound' => [0.92, 1.0, 1.0, 0.95, 0.82, 0.58, 0.22],
  _ => [0.74, 0.96, 0.92, 0.76, 0.56, 0.32, 0.06],
};

/// [d] as plain data (pure: run it with `runInBackground`).
MonsterModel buildDogModel(MonsterDesign d, FacetLook look) {
  final s = DogSpec(d);
  final rig = DogRig(s);
  final u = s.u, hu = s.hu;
  final body = rig.bodyRest;
  final pieces = <MonsterPiece>[];
  void piece(String name, String joint, Mesher m) {
    if (m.triangles == 0) return;
    pieces.add(MonsterPiece(name, joint, m.build(), skin: m.skin()));
  }

  Vector3 sideOf(Vector3 v, String side) =>
      side == 'L' ? v.clone() : DogRig.mirror(v);
  final up = Vector3(0, 1, 0), fwd = Vector3(0, 0, 1), xx = Vector3(1, 0, 0);
  // (A longer coat stands off the body.)
  final puff = switch (s.coat) {
    'medium' => 1.05,
    'long' => 1.1,
    'wire' => 1.04,
    'curly' => 1.12,
    _ => 1.0,
  };

  // ---- The trunk and the neck: one skin from the rump to the head.
  const k = 10;
  final tr = s.trunk;
  Map<String, double> trunkW(double sv) {
    final chest = _smooth(0.28, 0.7, sv);
    final loin = _smooth(-0.34, 0.16, sv) * (1 - chest);
    return {'body': 1 - loin - chest, 'loin': loin, 'chest': chest};
  }

  const neckV = 0.26;
  final rings = <_Ring>[];
  const trunkS = [
    -0.94,
    -0.82,
    -0.62,
    -0.4,
    -0.18,
    0.04,
    0.26,
    0.46,
    0.64,
    0.8,
  ];
  for (final sv in trunkS) {
    final c = (tr.point(sv, 0) + tr.point(sv, math.pi)) / 2;
    rings.add(
      _Ring(
        [
          for (var i = 0; i < k; i++)
            () {
              final p = tr.point(sv, -math.pi + 2 * math.pi * i / k);
              return body + c + (p - c) * puff;
            }(),
        ],
        _lerp(1, neckV, (sv + 0.94) / 1.74),
        trunkW(sv),
      ),
    );
  }
  // The neck: from the chest's front up to the head, an oval that
  // narrows as it goes.
  final neckAxis = (s.headJoint - s.neckJoint).normalized();
  final neckUp = (up - neckAxis * up.dot(neckAxis)).normalized();
  final chestFront = (tr.point(0.8, 0) + tr.point(0.8, math.pi)) / 2;
  final chestTop = tr.top(0.8), chestBottom = tr.bottom(0.8);
  final chestWide = tr.width(0.8);
  final nr = s.neckRadius * puff;
  const neckT = [0.1, 0.34, 0.62, 0.9, 1.08];
  // (Its end goes with the head: the throat, under the jaw, all of the
  // way, so a head thrown right back takes it along; the nape half, so it
  // folds behind the skull instead of kinking.)
  List<Map<String, double>> headShare(double by) => [
    for (var i = 0; i < k; i++)
      () {
        final nape = (1 - math.cos(2 * math.pi * i / k)) / 2;
        final head = by * (1 - 0.5 * nape);
        return {'neck': 1 - head, 'head': head};
      }(),
  ];
  for (final t in neckT) {
    final e = _smooth(0, 0.7, t);
    // (The first rings lean from the trunk's upright into the neck's
    // slope.)
    final c0 = Vector3.zero()
      ..setFrom(chestFront)
      ..add(Vector3(0, 0.1 * s.chestDepth * t, 0));
    final c1 =
        s.neckJoint + neckAxis * ((s.headJoint - s.neckJoint).length * t);
    final c = c0 + (c1 - c0) * _smooth(-0.15, 0.5, t);
    final ringUp = (up + (neckUp - up) * e).normalized();
    rings.add(
      _Ring.each(
        _oval(
          body + c,
          ringUp,
          xx,
          _lerp(chestWide * 0.86, nr * 0.92, e),
          _lerp(chestTop + 0.1 * s.chestDepth, nr * 1.05, e),
          _lerp(chestBottom * 0.8, nr * 1.25, e),
          k,
        ),
        neckV * (1 - t / 1.08),
        t > 0.5
            ? headShare(_smooth(0.5, 1.02, t))
            : List.filled(k, {
                'chest': 1 - _smooth(-0.05, 0.42, t),
                'neck': _smooth(-0.05, 0.42, t),
              }),
      ),
    );
  }
  // The throat's end: up from under the neck into the jaw, so there is no
  // cut edge and no gap under the chin.
  final under = rings.last.pts.first - body, chin = s.jaw.point(-0.35, math.pi);
  final hinge = s.jawJoint;
  for (final (f, tuck, slim) in const [
    (0.5, 0.0, 0.88),
    (0.92, 0.0, 0.7),
    (1.0, 0.8, 0.4),
  ]) {
    final low = under + (chin - under) * f + (hinge - chin) * tuck;
    final lean = (neckUp + (up - neckUp) * f).normalized();
    final high = math.max(0.1 * hu, (hinge - low).dot(lean));
    rings.add(
      _Ring.each(
        _oval(
          body + low + lean * high,
          lean,
          xx,
          math.min(nr * 0.92, s.jaw.width(-0.3)) * slim,
          0.1 * hu,
          high,
          k,
        ),
        0,
        headShare(1),
      ),
    );
  }
  final torso = Mesher(body, joint: 'body');
  _loft(
    torso,
    rings,
    DogTex.torso,
    first: body + tr.point(-1, 0) + Vector3(0, -0.2 * tr.bottom(-0.94), 0),
    last: body + hinge,
  );
  piece('torso', 'body', torso);

  // ---- The head: skull and muzzle, eyes, nose, upper fangs.
  final hm = Mesher(rig.bind['head']!);
  loftSection(hm, s.head, body, s.headRings, s.bigHead ? 14 : 12, DogTex.head);
  final (eyeAt, eyeN, eyeR) = s.eye;
  final sink = s.eyeSink;
  eyeDome(hm, eyeAt + body, eyeN, eyeR, DogTex.eye, sink: sink);
  eyeDome(
    hm,
    DogRig.mirror(eyeAt) + body,
    DogRig.mirror(eyeN),
    eyeR,
    DogTex.eye,
    sink: sink,
  );
  _nose(hm, s, body);
  if (s.bigHead) {
    // The brow: a heavy ridge of the skull over each eye, low at the nose,
    // so it glares from under it.
    final hd = s.head;
    final es = 1 - 2 * s.eyeAlong, ea = (s.eyeAcross - 0.5) * 2 * math.pi;
    for (final side in DogRig.sides) {
      Vector3 on(double ds, double da) =>
          sideOf(hd.point(es + ds, ea + da), side) + body;
      tubeAlong(
        hm,
        [on(0.14, -0.2), on(0.02, -0.2), on(-0.1, -0.12), on(-0.26, 0.14)],
        [0.13 * hu, 0.25 * hu, 0.25 * hu, 0.1 * hu],
        up,
        6,
        DogTex.tuftCoat,
        pointed: false,
      );
    }
  }
  // Eyelids, each on its own joint: drawn back into the head when open.
  for (final side in DogRig.sides) {
    final name = 'lid$side';
    final lm = Mesher(rig.bind[name]!);
    final n = sideOf(eyeN, side);
    final turn = Matrix4.identity()..rotate(dogLidAxis(n), dogLidTurn);
    final c = sideOf(s.eyeCentre, side) + body;
    _lid(lm, c, n, eyeR * 1.09, turn);
    piece(name, name, lm);
  }
  // Whiskers: a fan from each side of the muzzle, and two over each eye
  // (their own piece, so a picture can be framed on the head itself).
  final wm = Mesher(rig.bind['head']!);
  if (s.cat) {
    // (A big cat's are fine and dark for its size, and lost over the eyes
    // under its brow.)
    final thin = s.bigHead ? 0.011 : 0.028;
    final hair = s.bigHead ? DogTex.tuftPattern : DogTex.tooth;
    for (final side in DogRig.sides) {
      final sx = side == 'L' ? 1.0 : -1.0;
      for (var i = 0; i < 4; i++) {
        final sv = s.stop + (1 - s.stop) * (0.6 + 0.07 * i);
        final at = s.head.point(sv, 1.75 + 0.12 * i);
        spikeAt(
          wm,
          sideOf(at, side) + body,
          Vector3(sx, 0.22 - 0.16 * i, 0.12 - 0.1 * i).normalized(),
          Vector3(0, 0, 1),
          (s.bigHead ? 0.95 - 0.1 * i : 1.25 - 0.1 * i) * hu,
          thin * hu,
          hair,
        );
      }
      for (var i = 0; i < (s.bigHead ? 0 : 2); i++) {
        spikeAt(
          wm,
          sideOf(eyeAt + Vector3(-0.1 * hu * i, eyeR * 0.9, 0), side) + body,
          Vector3(sx * (0.35 + 0.25 * i), 1, 0.25).normalized(),
          Vector3(0, 0, 1),
          0.6 * hu,
          0.026 * hu,
          DogTex.tooth,
        );
      }
    }
  }
  for (final side in DogRig.sides) {
    final (root, tip) = s.upperFang;
    tubeAlong(
      hm,
      [
        sideOf(root, side) + body + Vector3(0, 0.06 * hu, 0),
        sideOf(tip, side) + body,
      ],
      [s.fangWidth * 0.6, s.fangWidth * 0.1],
      fwd,
      4,
      DogTex.tooth,
    );
  }
  piece('head', 'head', hm);
  piece('whiskers', 'head', wm);

  // ---- The jaw, its fangs; the tongue on its own joint.
  final jm = Mesher(rig.bind['jaw']!);
  loftSection(
    jm,
    s.jaw,
    body,
    const [-0.82, -0.36, 0.14, 0.58, 0.88],
    8,
    DogTex.jaw,
  );
  for (final side in DogRig.sides) {
    final (root, tip) = s.lowerFang;
    tubeAlong(
      jm,
      [
        sideOf(root, side) + body - Vector3(0, 0.05 * hu, 0),
        sideOf(tip, side) + body,
      ],
      [s.fangWidth * 0.55, s.fangWidth * 0.1],
      fwd,
      4,
      DogTex.tooth,
    );
  }
  piece('jaw', 'jaw', jm);
  final tm0 = Mesher(rig.bind['tongue']!);
  {
    final a =
        body + s.tongueJoint + Vector3(0, 0.03 * hu, -0.25 * s.tongueLength);
    final len = s.tongueLength;
    tubeAlong(
      tm0,
      [a, a + fwd * (len * 0.5), a + fwd * (len * 0.86), a + fwd * len],
      [
        s.tongueWidth * 0.5,
        s.tongueWidth * 0.56,
        s.tongueWidth * 0.48,
        s.tongueWidth * 0.2,
      ],
      up,
      6,
      DogTex.tongue,
      flatUp: 0.22,
    );
  }
  piece('tongue', 'tongue', tm0);

  // ---- Ears: a thin cupped sheet from the foot, over the fold, to
  // the tip.
  final e = s.ear;
  final widths = _earWidths(s.earKind);
  for (final side in DogRig.sides) {
    final name = 'ear$side', tipName = 'earTip$side';
    final em = Mesher(rig.bind[name]!, joint: name);
    const cols = 4;
    final thick = 0.05 * hu;
    // The middle line, row by row, and the way it runs at each.
    final centres = <Vector3>[], ways = <Vector3>[];
    var at = e.base.clone();
    var way = e.up.clone();
    for (var r = 0; r < dogEarRows.length; r++) {
      final t = dogEarRows[r];
      if (r > 0) {
        final t0 = dogEarRows[r - 1];
        final tm = (t + t0) / 2;
        final over = e.fold >= 1
            ? 0.0
            : _smooth(e.fold - 0.08, e.fold + 0.22, tm);
        way = (e.up * (1 - over) + e.hang * over).normalized();
        at = at + way * (e.height * (t - t0));
      }
      centres.add(at);
      ways.add(way);
    }
    Vector3 p(int row, int col, {bool back = false}) {
      final v = -1 + 2 * col / cols;
      final w = widths[row], t = dogEarRows[row];
      final outW = e.across.cross(ways[row]).normalized();
      final out = outW.dot(e.out) < 0 && e.fold >= 1 ? -outW : outW;
      final cup =
          0.16 *
          e.width *
          (1 - v * v) *
          math.sin(math.pi * math.min(1.0, t * 1.2 + 0.1));
      var q = centres[row] + e.across * (e.width / 2 * v * w) - out * cup;
      if (back) q = q - out * thick;
      return sideOf(q, side) + body;
    }

    Map<String, double> w(int row) {
      final t = dogEarRows[row];
      final tip = e.fold >= 1
          ? _smooth(0.45, 1.0, t) * 0.6
          : _smooth(e.fold - 0.12, e.fold + 0.14, t);
      return {name: 1 - tip, tipName: tip};
    }

    for (var r = 0; r + 1 < dogEarRows.length; r++) {
      for (var c = 0; c < cols; c++) {
        final inPts = [p(r, c), p(r, c + 1), p(r + 1, c + 1), p(r + 1, c)];
        final outPts = [
          p(r, c, back: true),
          p(r, c + 1, back: true),
          p(r + 1, c + 1, back: true),
          p(r + 1, c, back: true),
        ];
        final mid = (inPts[0] + inPts[2]) / 2;
        final midBack = (outPts[0] + outPts[2]) / 2;
        final fr = (mid - midBack).normalized();
        final ws = [w(r), w(r), w(r + 1), w(r + 1)];
        List<(double, double)> uv(TexRect t) => [
          t.at(c / cols, 1 - dogEarRows[r]),
          t.at((c + 1) / cols, 1 - dogEarRows[r]),
          t.at((c + 1) / cols, 1 - dogEarRows[r + 1]),
          t.at(c / cols, 1 - dogEarRows[r + 1]),
        ];
        em.face(
          inPts,
          uv(DogTex.earIn),
          inside: midBack,
          sort: fr * (0.2 * thick),
          weights: ws,
        );
        em.face(outPts, uv(DogTex.earOut), inside: mid, weights: ws);
        // (Its edges, so it has a rim from the side.)
        for (final (cc, edge) in [(0, c == 0), (cols, c == cols - 1)]) {
          if (!edge) continue;
          final a = p(r, cc), b = p(r + 1, cc);
          em.face(
            [a, b, p(r + 1, cc, back: true), p(r, cc, back: true)],
            [
              DogTex.earOut.at(0.5, 1 - dogEarRows[r]),
              DogTex.earOut.at(0.5, 1 - dogEarRows[r + 1]),
              DogTex.earOut.at(0.55, 1 - dogEarRows[r + 1]),
              DogTex.earOut.at(0.55, 1 - dogEarRows[r]),
            ],
            inside: (mid + midBack) / 2,
            weights: [w(r), w(r + 1), w(r + 1), w(r)],
          );
        }
      }
    }
    if (s.earKind == 'tufted') {
      // (A lynx's tuft at the tip.)
      for (var i = -1; i <= 1; i++) {
        spikeAt(
          em,
          sideOf(centres.last - ways.last * (0.06 * hu), side) + body,
          sideOf(ways.last + e.across * (0.16 * i), side),
          Vector3(0, 0, -1),
          0.5 * hu,
          0.07 * hu,
          DogTex.tuftPattern,
        );
      }
    }
    piece(name, name, em);
  }

  // ---- Legs: one skin a leg over its three bones, and a paw.
  final legSkins = <TexRect, List<_Ring>>{};
  final lr = s.front.radius;
  for (final side in DogRig.sides) {
    Vector3 at(Vector3 v) => sideOf(v, side) + body;
    for (final front in const [true, false]) {
      final l = front ? s.front : s.hind;
      final names = [
        for (final j in front ? DogRig.frontJoints : DogRig.hindJoints)
          '$j$side',
      ];
      final above = front ? 'chest' : 'body';
      final top = at(l.top), mid = at(l.mid), low = at(l.low), paw = at(l.paw);
      // Rings down the leg: (where, fore and aft half width, side to
      // side half width, how far its middle sits behind the bone, v,
      // what it follows).
      final spots =
          <(Vector3, double, double, double, double, Map<String, double>)>[
            if (front) ...[
              (
                top + Vector3(0, lr * 1.9, lr * 0.4),
                1.5,
                0.5,
                0.2,
                0.0,
                {above: 1.0},
              ),
              (
                top + Vector3(0, lr * 0.9, lr * 0.2),
                2.3,
                1.1,
                0.3,
                0.08,
                {above: 0.7, names[0]: 0.3},
              ),
              (top + (mid - top) * 0.5, 2.3, 1.35, 0.45, 0.22, {names[0]: 1.0}),
              (mid, 1.7, 1.2, 0.5, 0.36, {names[0]: 0.5, names[1]: 0.5}),
              (mid + (low - mid) * 0.3, 1.4, 1.12, 0.2, 0.48, {names[1]: 1.0}),
              (mid + (low - mid) * 0.7, 1.12, 1.0, 0.05, 0.62, {names[1]: 1.0}),
              (low, 1.1, 1.02, 0.0, 0.76, {names[1]: 0.5, names[2]: 0.5}),
              (low + (paw - low) * 0.6, 1.0, 0.98, 0.0, 0.9, {names[2]: 1.0}),
              (paw, 1.05, 1.05, 0.0, 1.0, {names[2]: 0.6, names[3]: 0.4}),
            ] else ...[
              (
                top + Vector3(0, lr * 0.5, -lr * 0.3),
                2.2,
                0.5,
                0.5,
                0.0,
                {above: 1.0},
              ),
              (
                top + (mid - top) * 0.12,
                3.0,
                1.15,
                0.8,
                0.08,
                {above: 0.7, names[0]: 0.3},
              ),
              (top + (mid - top) * 0.5, 3.1, 1.5, 1.0, 0.22, {names[0]: 1.0}),
              (top + (mid - top) * 0.85, 2.35, 1.4, 0.8, 0.32, {names[0]: 1.0}),
              (mid, 1.9, 1.25, 0.6, 0.4, {names[0]: 0.5, names[1]: 0.5}),
              (mid + (low - mid) * 0.35, 1.7, 1.1, 0.4, 0.52, {names[1]: 1.0}),
              (mid + (low - mid) * 0.75, 1.2, 0.95, 0.3, 0.64, {names[1]: 1.0}),
              (low, 1.2, 0.92, 0.4, 0.76, {names[1]: 0.5, names[2]: 0.5}),
              (low + (paw - low) * 0.55, 0.98, 0.9, 0.0, 0.9, {names[2]: 1.0}),
              (paw, 1.05, 1.0, 0.0, 1.0, {names[2]: 0.6, names[3]: 0.4}),
            ],
          ];
      final lm = Mesher(rig.bind[names[0]]!, joint: names[0]);
      final sx = side == 'L' ? 1.0 : -1.0;
      final legRings = <_Ring>[];
      for (var i = 0; i < spots.length; i++) {
        final (c, rz, rx, backK, v, ws) = spots[i];
        final a = spots[math.max(0, i - 1)].$1,
            b = spots[math.min(spots.length - 1, i + 1)].$1;
        var t = (b - a).normalized();
        if (i == 0) t = Vector3(0, -1, 0);
        // (Fore and aft: square to the bone, in the leg's own plane.)
        var f = fwd - t * fwd.dot(t);
        f.normalize();
        final fat =
            (i < 4 ? puff : 1 + (puff - 1) * 0.6) *
            // (Heavy above the elbow and the knee, down to nothing by
            // the wrist and the hock.)
            (1 + (s.muscle - 1) * (1 - _smooth(0.32, 0.74, v)));
        // (Its top tucks in against the body.)
        final tuck = i == 0
            ? lr * 1.6
            : i == 1
            ? lr * 0.6
            : 0.0;
        legRings.add(
          _Ring(
            _oval(
              c - f * (backK * lr) - xx * (sx * tuck),
              f,
              xx * sx,
              rx * lr * fat,
              rz * lr * fat,
              rz * lr * fat,
              8,
              e: 2.0,
            ),
            v,
            ws,
          ),
        );
      }
      if (side == 'L') legSkins[front ? DogTex.legF : DogTex.legH] = legRings;
      _loft(
        lm,
        legRings,
        front ? DogTex.legF : DogTex.legH,
        first: spots.first.$1 + Vector3(-sx * lr * 2.2, 0, 0),
      );
      piece(front ? 'legF$side' : 'legH$side', names[0], lm);

      // The paw: a round foot, four toes and their claws.
      final pm = Mesher(rig.bind[names[3]]!);
      final toe = at(l.toe);
      final ground = body.y - s.standHeight;
      final pawR = lr * 1.35 * s.pawK;
      // (A flattened pad: its underside just on the ground.)
      const flat = 0.6;
      final padY = ground + pawR * flat;
      final ball = Vector3(paw.x, padY, paw.z + pawR * 0.95);
      tubeAlong(
        pm,
        [
          Vector3(paw.x, padY + pawR * 0.12, paw.z - pawR * 0.75),
          Vector3(paw.x, padY, paw.z + pawR * 0.1),
          ball,
        ],
        [pawR * 0.72, pawR, pawR * 0.9],
        up,
        6,
        DogTex.paw,
        pointed: false,
        flatUp: flat,
      );
      // (A cat's claws are drawn in: only their points show.)
      final cl = s.cat ? 0.45 : 1.0;
      for (final q in const [-1.5, -0.5, 0.5, 1.5]) {
        final root =
            ball +
            xx * (q * pawR * 0.44) +
            Vector3(0, -pawR * 0.12, -pawR * 0.2);
        final reach = q.abs() < 1 ? 1.0 : 0.72;
        final dir = (fwd + xx * (q * 0.14)).normalized();
        final end = Vector3(
          root.x + dir.x * pawR * 1.0 * reach,
          ground + pawR * 0.34,
          math.min(toe.z, root.z + dir.z * pawR * 1.0 * reach),
        );
        tubeAlong(
          pm,
          [root, end],
          [pawR * 0.42, pawR * 0.34],
          up,
          4,
          DogTex.toe,
          pointed: false,
          flatUp: 0.85,
        );
        tubeAlong(
          pm,
          [
            end + Vector3(0, pawR * 0.05, 0),
            end + dir * (pawR * 0.3 * cl) + Vector3(0, -pawR * 0.02, 0),
            end + dir * (pawR * 0.46 * cl) - up * (pawR * 0.24 * cl),
          ],
          [pawR * 0.13 * cl, pawR * 0.09 * cl, pawR * 0.02],
          up,
          3,
          DogTex.claw,
        );
      }
      piece(names[3], names[3], pm);
    }
  }

  // ---- The tail: one skinned tube along its joints.
  {
    final tm = Mesher(rig.bind['tail1']!, joint: 'tail1');
    final pts = [for (final q in s.tailPoints) body + q];
    final radii = [for (final r in s.tailRadii) r * puff];
    final n = pts.length;
    final tailRings = <_Ring>[];
    for (var i = 0; i < n; i++) {
      final t =
          (i == 0
                  ? pts[1] - pts[0]
                  : i == n - 1
                  ? pts[i] - pts[i - 1]
                  : pts[i + 1] - pts[i - 1])
              .normalized();
      var a = up - t * up.dot(t);
      if (a.length < 1e-6) a = fwd - t * fwd.dot(t);
      a.normalize();
      // (Keep its top its top round a curl.)
      if (i > 0 && a.dot(tailRings.last.pts[0] - pts[i - 1]) < 0) a = -a;
      final b = a.cross(t).normalized();
      final w = i == 0
          ? {'body': 0.6, 'tail1': 0.4}
          : i == n - 1
          ? {'tail5': 1.0}
          : {DogRig.tailJoints[i - 1]: 0.5, DogRig.tailJoints[i]: 0.5};
      tailRings.add(
        _Ring(
          [
            for (var q = 0; q < 6; q++)
              pts[i] +
                  a * (math.cos(2 * math.pi * q / 6) * radii[i]) +
                  b * (math.sin(2 * math.pi * q / 6) * radii[i]),
          ],
          i / (n - 1),
          w,
        ),
      );
    }
    _loft(
      tm,
      tailRings,
      DogTex.tail,
      first: pts.first + (pts.first - pts[1]).normalized() * radii[0],
      last:
          pts.last + (pts.last - pts[n - 2]).normalized() * (radii.last * 1.2),
    );
    piece('tail', 'tail1', tm);
  }

  // ---- The coat's fringes: tufts that ride the joint they grow on.
  _fringes(s, rig, body, piece);

  // ---- The collar.
  _collar(s, rig, body, neckAxis, neckUp, nr, piece);

  // Moves, baked.
  final low = _lowPoints(pieces, rig);
  var clips = <MonsterClip>[
    for (final mv in s.cat ? catMoves : dogMoves) _bake(rig, mv, low),
  ];

  // An element's flames, each on a joint of its own.
  final joints = [
    for (final j in rig.joints) MonsterJoint(j, rig.parent[j], rig.bind[j]!),
  ];
  final seats = _flameSeats(s, rig, body);
  if (seats.isNotEmpty) {
    final fire = elementFlames(s.design, seats);
    joints.addAll(fire.joints);
    pieces.addAll(fire.pieces);
    clips = burnClips(clips, joints, seats, sparks: s.cat ? null : _dogSparks);
  }

  // Attach points.
  final mouthAt =
      Vector3(0, s.mouthY(0.75), s.head.point(0.75, 0).z) - s.headJoint;
  final attach = [
    MonsterAttach('mouth', 'head', mouthAt),
    MonsterAttach('core', 'loin', s.trunk.centre - s.loinJoint),
    MonsterAttach(
      'head_top',
      'head',
      s.head.point(-0.55, 0) - s.headJoint + Vector3(0, 0.1 * hu, 0),
    ),
    MonsterAttach(
      'back',
      'loin',
      s.trunk.point(0, 0) - s.loinJoint + Vector3(0, 0.02 * u, 0),
    ),
    MonsterAttach('tail_tip', 'tail5', s.tailPoints.last - s.tailPoints[4]),
    MonsterAttach(
      'collar',
      'neck',
      (s.headJoint - s.neckJoint) * DogSpec.collarAt - neckUp * (nr * 1.3),
    ),
  ];

  final scale = look.textureScale;
  final size = (dogPageTexels * scale).round();
  // (What of a finish lights itself: neon, bones, glass lit from within.)
  final finishGlow = dogFinishGlows(s.finish)
      ? (Uint32List(size * size)..fillRange(0, size * size, 0xFF000000))
      : null;
  final page = paintDogPage(s, scale, glow: finishGlow);
  var glowMap = paintElementSkin(
    s.design,
    page,
    size,
    scale,
    _elementPatches(s, body, rings, legSkins),
    struck: _strikes(s, body),
    grain: 'paper',
  );
  if (finishGlow != null) {
    final skin = glowMap;
    if (skin != null) {
      // (Where the element's skin glows, it is on top.)
      for (var i = 0; i < skin.length; i++) {
        if (skin[i] & 0xFFFFFF != 0) finishGlow[i] = skin[i];
      }
    }
    glowMap = finishGlow;
  }
  final model = MonsterModel(
    design: s.design,
    look: look,
    joints: joints,
    pieces: pieces,
    page: page,
    pageSize: size,
    glowPage: seats.any((e) => e.lit)
        ? paintElementPage(s.design, scale)
        : null,
    glowPageSize: seats.any((e) => e.lit) ? elementPageTexels * scale : 0,
    glowMap: glowMap,
    // (Off its back, its haunches and its chest: the length of it.)
    effects: elementEffects(s.design, [('back', 1.5 * u), ('chest', 1.2 * u)]),
    clips: clips,
    attach: attach,
    facts: {},
  );
  // (Its own height: a flame on its back is not part of its body.)
  var tall = 0.0;
  for (final p in pieces) {
    if (p.glow) continue;
    final y = model.joint(p.joint).bind.y;
    for (var i = 1; i < p.mesh.positions.length; i += 3) {
      tall = math.max(tall, p.mesh.positions[i] + y);
    }
  }
  final noseZ = s.head.point(1, 0).z, rumpZ = s.trunk.point(-1, 0).z;
  model.facts.addAll({
    'rig': s.cat ? 'cat' : 'dog',
    'bodyLength': noseZ - rumpZ,
    'height': tall,
    'shoulderHeight': body.y + s.trunk.point(0.62, 0).y,
    'build': s.build,
    'coat': s.coat,
    'tail': s.tailKind,
    'collar': s.collar,
    'sizeClass': u < (s.cat ? 0.18 : 0.3)
        ? 'small'
        : u < (s.cat ? 0.32 : 0.62)
        ? 'medium'
        : 'large',
    if (hasElement(s.design))
      'element': elementFacts(
        s.design,
        seats,
        clips: clips,
        sparks: seats.any((e) => e.kind == 'arc') ? _dogSparks : null,
      ),
  });
  return model;
}

/// Where the flames of [s]'s element stand (none: it has none).
List<ElementSeat> _flameSeats(DogSpec s, DogRig rig, Vector3 body) {
  final groups = elementSeatGroups(s.design);
  if (groups.isEmpty) return const [];
  final u = s.u, k = s.design.sizes['elementSize'] ?? 1.0;
  final up = Vector3(0, 1, 0);
  final out = <ElementSeat>[];
  if (groups.contains('crackle')) _crackle(s, body, k, out);
  if (groups.contains('teeth')) _teeth(s, body, k, out);
  if (groups.contains('bristle')) _scruff(s, body, k, out);
  if (groups.contains('back')) {
    // Down the neck and along the spine: highest over the shoulders.
    final axis = (s.headJoint - s.neckJoint).normalized();
    final neckUp = (up - axis * up.dot(axis)).normalized();
    for (final (f, tall) in const [(0.85, 0.2), (0.5, 0.3), (0.15, 0.32)]) {
      out.add(
        ElementSeat(
          'back',
          'neck',
          body +
              s.neckJoint +
              axis * ((s.headJoint - s.neckJoint).length * f) +
              neckUp * (s.neckRadius * 0.95),
          neckUp,
          tall * u * k,
          wide: 1.6,
        ),
      );
    }
    for (final (sv, tall, wide) in const [
      (0.72, 0.36, 1.5),
      (0.55, 0.44, 1.6),
      (0.38, 0.33, 1.9),
      (0.21, 0.36, 1.7),
      (0.04, 0.25, 2.2),
      (-0.13, 0.31, 1.8),
      (-0.3, 0.24, 2.2),
      (-0.47, 0.32, 1.7),
      (-0.64, 0.24, 2.0),
      (-0.8, 0.19, 1.8),
    ]) {
      out.add(
        ElementSeat(
          'back',
          sv > 0.3
              ? 'chest'
              : sv > -0.1
              ? 'loin'
              : 'body',
          body + s.trunk.point(sv, 0),
          s.trunk.normal(sv, 0),
          tall * u * k,
          wide: wide,
        ),
      );
    }
  }
  if (groups.contains('tail')) {
    for (final (i, f, tall) in const [
      (1, 0.5, 0.14),
      (2, 0.5, 0.18),
      (3, 0.4, 0.22),
      (4, 0.1, 0.28),
      (4, 0.9, 0.4),
    ]) {
      final a = s.tailPoints[i], b = s.tailPoints[i + 1];
      final way = (b - a).normalized();
      var n = up - way * way.dot(up);
      if (n.length < 0.2) n = Vector3(0, 0, -1) - way * -way.z;
      n.normalize();
      // (The last one is the tail's own burning tip: never put out.)
      final tip = f > 0.8;
      out.add(
        ElementSeat(
          'tail',
          DogRig.tailJoints[i],
          body + a + (b - a) * f + n * (s.tailRadii[i] * (tip ? 0.0 : 0.6)),
          n,
          tall * u * k,
          wide: tip ? 1.2 : 1,
        ),
      );
    }
  }
  if (groups.contains('paw')) {
    for (final side in DogRig.sides) {
      for (final front in const [true, false]) {
        final l = front ? s.front : s.hind;
        final p = l.low + Vector3(0, 0, -l.radius * 0.8);
        out.add(
          ElementSeat(
            'paw',
            '${front ? 'wrist' : 'hock'}$side',
            body + (side == 'L' ? p : DogRig.mirror(p)),
            Vector3(0, 0.3, -1).normalized(),
            0.2 * u * k,
          ),
        );
      }
    }
  }
  return out;
}

/// Current running up [s]'s back, tail to neck: each hop ('back0'...) in
/// its turn. (How many there are: [_backHops].)
void _crackle(DogSpec s, Vector3 body, double k, List<ElementSeat> out) {
  final u = s.u, up = Vector3(0, 1, 0);
  final axis = (s.headJoint - s.neckJoint).normalized();
  final neckUp = (up - axis * up.dot(axis)).normalized();
  (String, Vector3) back(double sv, double a) => (
    sv > 0.3
        ? 'chest'
        : sv > -0.1
        ? 'loin'
        : 'body',
    body + s.trunk.point(sv, a) + s.trunk.normal(sv, a) * (0.03 * u),
  );
  (String, Vector3) neck(double f) => (
    'neck',
    body +
        s.neckJoint +
        axis * ((s.headJoint - s.neckJoint).length * f) +
        neckUp * (s.neckRadius + 0.03 * u),
  );
  final tail = (DogRig.tailJoints[2], body + s.tailPoints[2]);
  final stops = [
    tail,
    back(-0.85, 0.0),
    back(-0.2, 0.25),
    back(0.5, -0.2),
    neck(0.5),
    ('head', body + s.head.point(-0.3, 0.0)),
  ];
  for (var g = 0; g < _backHops; g++) {
    final a = stops[g], b = stops[g + 1];
    out.add(
      ElementSeat(
        'back$g',
        a.$1,
        a.$2,
        (b.$2 - a.$2).normalized(),
        math.max(1e-3, (b.$2 - a.$2).length),
        wide: 0.9 * k,
        kind: 'arc',
        toJoint: b.$1,
        to: b.$2,
        gap: g,
      ),
    );
  }
}

const _backHops = 5;

/// Sparks between its fangs, a pair on each side.
void _teeth(DogSpec s, Vector3 body, double k, List<ElementSeat> out) {
  for (final (g, side) in const [1.0, -1.0].indexed) {
    Vector3 at((Vector3, Vector3) fang) {
      final p = fang.$1 + (fang.$2 - fang.$1) * 0.9;
      return (side > 0 ? p : DogRig.mirror(p)) + body;
    }

    // (As long as the mouth is open some way, whatever it is at rest.)
    final a = at(s.upperFang), b = at(s.lowerFang);
    out.add(
      ElementSeat(
        'teeth',
        'head',
        a,
        (b - a).normalized(),
        0.3 * s.hu,
        wide: 3 * k,
        kind: 'arc',
        toJoint: 'jaw',
        to: b,
        gap: 10 + g,
        most: 8,
      ),
    );
  }
}

/// When current leaps in each of a dog's moves: between its teeth as it
/// shows them, and up its back into a bite or a howl.
List<ElementSpark> _dogSparks(MonsterClip c) {
  final hits = [for (final e in c.events) e.$1];
  List<ElementSpark> run(double to) {
    final each = math.min(0.07, (to - 0.04) / _backHops);
    return [
      for (var g = 0; g < _backHops; g++)
        (group: 'back$g', at: to - each * (_backHops - g), lasts: each),
    ];
  }

  return switch (c.id) {
    'battleIdle' => [(group: 'teeth', at: 0.42 * c.duration, lasts: 0.14)],
    'threat' => [
      (group: 'teeth', at: 0.3, lasts: 0.2),
      (group: 'teeth', at: 0.95, lasts: 0.14),
    ],
    'bark' => [for (final t in hits) (group: 'teeth', at: t, lasts: 0.1)],
    'attack' => [
      ...run(hits.first - 0.1),
      (group: 'teeth', at: hits.first - 0.1, lasts: 0.27),
    ],
    'castMagic' => [
      ...run(hits.first),
      (group: 'teeth', at: hits.first, lasts: 0.34),
    ],
    _ => const [],
  };
}

/// Where lightning went into [s] (in the cells of [_elementPatches]): its
/// withers, from where it ran down its flank and a leg and up its neck.
List<FernRoot> _strikes(DogSpec s, Vector3 body) {
  final cell = 0.1 * s.u;
  Vector3 at(Vector3 p) {
    final q = (p + body) / cell;
    return Vector3(q.x, strikeHeight(q), q.z);
  }

  final withers = at(s.trunk.point(0.5, 0.5));
  final head = at(s.head.point(-0.4, 0));
  final long = s.trunk.length / cell, high = withers.y;
  final up = math.atan2(head.y - withers.y, head.z - withers.z);
  final reach = math.sqrt(
    math.pow(head.y - withers.y, 2) + math.pow(head.z - withers.z, 2),
  );
  return [
    (
      z: withers.z,
      y: withers.y,
      runs: [(up, reach * 0.55), (-1.75, high * 0.8), (-2.75, long * 0.62)],
    ),
  ];
}

/// The hair of [s]'s scruff, from its neck to behind its shoulders: a few
/// clumps along the middle, each on a joint of its own that raises it.
void _scruff(DogSpec s, Vector3 body, double k, List<ElementSeat> out) {
  final u = s.u, up = Vector3(0, 1, 0), fwd = Vector3(0, 0, 1);
  double h(int i, double k) => (i * k + 0.37) % 1.0;
  final axis = (s.headJoint - s.neckJoint).normalized();
  final neckUp = (up - axis * up.dot(axis)).normalized();
  final long = (s.headJoint - s.neckJoint).length;
  // (Joint, where the clump is, the way out of the skin and along it.)
  final clumps = [
    for (final f in const [0.72, 0.46, 0.2])
      (
        'neck',
        body + s.neckJoint + axis * (long * f) + neckUp * s.neckRadius,
        neckUp,
        axis,
        s.neckRadius,
      ),
    for (final sv in const [0.66, 0.44])
      (
        'chest',
        body + s.trunk.point(sv, 0),
        s.trunk.normal(sv, 0),
        fwd,
        s.trunk.width(sv) / 2,
      ),
  ];
  for (final (c, (joint, at, n, along, round)) in clumps.indexed) {
    final side = n.cross(along).normalized();
    final seat = at - n * (0.03 * u);
    final m = Mesher(seat);
    for (var i = 0; i < 13; i++) {
      final q = c * 13 + i;
      final x = (h(q, 0.618) - 0.5) * 0.75 * round;
      final z = (h(q, 0.381) - 0.5) * 0.16 * u;
      // (Round the back's curve.)
      final drop = round - math.sqrt(math.max(0, round * round - x * x));
      spikeAt(
        m,
        seat + side * x + along * z - n * (0.4 * drop),
        (n + side * (0.7 * x / round) - along * (0.25 + 0.3 * h(q, 0.27)))
            .normalized(),
        -along,
        (0.15 + 0.07 * h(q, 0.732)) * u * math.sqrt(k),
        0.017 * u,
        DogTex.tuftCoat,
      );
    }
    out.add(
      ElementSeat(
        'scruff',
        joint,
        seat,
        n,
        0.2 * u,
        kind: 'bristle',
        mesh: m.build(),
      ),
    );
  }
}

/// Where an element's skin goes on the page: all over but the eyes, the
/// nose and the mouth.
///
/// [torso] and [legs] are their skins' rings at rest (the body's joint at
/// [body]): the cracks run through the whole of it, so they carry on from
/// the body into the legs and the head.
List<ElementPatch> _elementPatches(
  DogSpec s,
  Vector3 body,
  List<_Ring> torso,
  Map<TexRect, List<_Ring>> legs,
) {
  final vStop = (1 - s.stop) / 2;
  final cell = 0.1 * s.u;
  // (Where a spot of a lofted skin is.)
  Vector3 Function(double, double) skin(List<_Ring> of) {
    final rings = of.first.v < of.last.v ? of : of.reversed.toList();
    return (u, v) {
      var i = 0;
      while (i + 2 < rings.length && v > rings[i + 1].v) {
        i++;
      }
      final a = rings[i], b = rings[i + 1];
      final t = ((v - a.v) / math.max(1e-6, b.v - a.v)).clamp(0.0, 1.0);
      Vector3 on(_Ring r) {
        final k = r.pts.length, x = u * k, n = x.floor();
        return r.pts[n % k] + (r.pts[(n + 1) % k] - r.pts[n % k]) * (x - n);
      }

      final p = on(a), q = on(b);
      return (p + (q - p) * t) / cell;
    };
  }

  // (Lightning's figure is drawn from the side: on a leg's front and back it
  // would only be stripes, so it fades out there.)
  final struck = s.design.parts['elementSkin'] == 'electricScars';
  double legMuch(double u, double v) =>
      struck ? _smooth(0.45, 0.85, math.sin(2 * math.pi * u).abs()) : 1;

  Vector3 Function(double, double) section(SectionShape of) =>
      (u, v) =>
          (of.point((1 - 2 * v).clamp(-0.98, 0.98), 2 * math.pi * (u - 0.5)) +
              body) /
          cell;
  return [
    ElementPatch(
      DogTex.torso,
      13,
      12,
      round: true,
      // (Most along the back and flanks, less on the belly.)
      much: (u, v) => 1 - 0.55 * _smooth(0.6, 1, (u - 0.5).abs() * 2),
      place: skin(torso),
    ),
    ElementPatch(
      DogTex.head,
      11,
      7,
      round: true,
      place: section(s.head),
      // (Clear of the lips and the eyes; back over the skull and down
      // the bridge of the nose.)
      much: (u, v) {
        final side = (u - 0.5).abs() * 2;
        final mouth = _smooth(0.66, 0.8, side) * _smooth(vStop + 0.1, vStop, v);
        // (And off a big cat's blunt front, round its nose.)
        final front = s.bigHead ? _smooth(0.02, 0.09, v) : 1.0;
        return (0.45 + 0.55 * _smooth(vStop, vStop + 0.3, v)) *
            (1 - mouth) *
            front;
      },
    ),
    ElementPatch(
      DogTex.legF,
      7,
      9,
      round: true,
      much: legMuch,
      place: skin(legs[DogTex.legF]!),
    ),
    ElementPatch(
      DogTex.legH,
      8,
      10,
      round: true,
      much: legMuch,
      place: skin(legs[DogTex.legH]!),
    ),
    ElementPatch(DogTex.tail, 14, 4),
    ElementPatch(DogTex.earOut, 3, 3, much: (u, v) => 0.6),
    ElementPatch(DogTex.earIn, 2, 2, much: (u, v) => 0.9),
    ElementPatch(
      DogTex.jaw,
      6,
      2,
      place: section(s.jaw),
      much: (u, v) {
        // (The chin, not the inside of the mouth.)
        return _smooth(0.44, 0.6, (u - 0.5).abs() * 2);
      },
    ),
    ElementPatch(DogTex.paw, 3, 3),
    ElementPatch(DogTex.lid, 1, 1, much: (u, v) => 0.4),
  ];
}

/// An eyelid: a dome over the eye at [c], turned back out of the way by
/// [turn].
void _lid(Mesher m, Vector3 c, Vector3 normal, double r, Matrix4 turn) {
  final n = normal.normalized();
  final a = (Vector3(0, 1, 0) - n * n.y).normalized();
  final b = n.cross(a);
  const k = 8;
  Vector3 p(double rad, double h, int j) =>
      c +
      turn.transformed3(
        n * (r * h) +
            a * (math.cos(2 * math.pi * j / k) * rad * r) +
            b * (math.sin(2 * math.pi * j / k) * rad * r),
      );
  (double, double) uv(double rad, int j) => DogTex.lid.at(
    0.5 + 0.5 * rad * math.sin(2 * math.pi * j / k),
    0.5 - 0.5 * rad * math.cos(2 * math.pi * j / k),
  );
  // (Shut, it is drawn over the eye.)
  final sort = turn.transformed3(n * (r * 2));
  for (var j = 0; j < k; j++) {
    final i = j + 1;
    m.face(
      [p(1, 0, j), p(1, 0, i), p(0.74, 0.55, i), p(0.74, 0.55, j)],
      [uv(1, j), uv(1, i), uv(0.74, i), uv(0.74, j)],
      inside: c,
      sort: sort,
    );
    m.face(
      [p(0.74, 0.55, j), p(0.74, 0.55, i), p(0, 0.82, 0)],
      [uv(0.74, j), uv(0.74, i), DogTex.lid.at(0.5, 0.5)],
      inside: c,
      sort: sort,
    );
  }
}

/// The nose on the muzzle's tip, facing forward and a little down.
void _nose(Mesher m, DogSpec s, Vector3 body) {
  final c = s.noseAt + body;
  final n = s.noseSize, hu = s.hu;
  final front = Vector3(0, s.bigHead ? 0.3 : -0.2, 1).normalized();
  final x = Vector3(1, 0, 0);
  final upN = front.cross(x).normalized() * (s.bigHead ? 1 : -1);
  final sort = front * (0.12 * hu);
  const k = 10;
  final pts = <Vector3>[];
  final uv = <(double, double)>[];
  for (var i = 0; i < k; i++) {
    final a = 2 * math.pi * i / k;
    final sy = math.sin(a);
    // (Wide on top, narrowing to the lip under it.)
    final r = sy < 0 ? 1 - (s.bigHead ? 0.42 : 0.3) * sy * sy : 1.0;
    pts.add(
      c +
          x *
              (math.cos(a) *
                  r *
                  (s.bigHead ? 1.3 + 0.55 * math.min(0.0, sy) : 1.2) *
                  n /
                  2) +
          upN * (sy * r * 0.85 * n / 2),
    );
    uv.add((0.5 + 0.5 * math.cos(a) * r, 0.5 - 0.5 * sy * r));
  }
  _plate(m, pts, front, 0.3 * n + 0.04 * hu, DogTex.nose, uv, sort: sort);
}

/// Tufts by coat: a ruff on the chest and feathers down the backs of the
/// legs and under the tail (long), a beard and brows (wiry), curls all
/// over (curly), a light ruff (medium).
void _fringes(
  DogSpec s,
  DogRig rig,
  Vector3 body,
  void Function(String, String, Mesher) piece,
) {
  final len = s.fringe;
  if (len <= 0 && !s.plumed) return;
  final u = s.u, tr = s.trunk;
  double h(int i, double k) => (i * k + 0.13) % 1.0;
  final down = Vector3(0, -1, 0), back = Vector3(0, 0, -1);
  final wide =
      (s.coat == 'curly'
          ? 0.024
          : s.coat == 'long'
          ? 0.055
          : s.coat == 'medium'
          ? 0.034
          : 0.016) *
      u;
  TexRect tex(int kind) => switch (kind) {
    1 => DogTex.tuftUnder,
    2 => DogTex.tuftPattern,
    _ => DogTex.tuftCoat,
  };
  // The body: under the chest and belly, and the chest's front.
  final rear = Mesher(rig.bind['body']!), chest = Mesher(rig.bind['chest']!);
  final count = switch (s.coat) {
    'short' => 0,
    'long' => 46,
    'curly' => 40,
    'wire' => 16,
    _ => 22,
  };
  for (var i = 0; i < count; i++) {
    final curly = s.coat == 'curly';
    final sv = -0.8 + 1.6 * h(i, 0.618);
    // (Curls all round; the rest along the underside.)
    final a = curly
        ? (i.isEven ? 1 : -1) * math.pi * h(i, 0.381)
        : (i.isEven ? 1 : -1) * (math.pi - 0.75 * h(i, 0.381));
    final p = tr.point(sv, a) + body;
    final n0 = tr.normal(sv, a);
    final under = a.abs() > 2.0;
    spikeAt(
      sv < 0.2 ? rear : chest,
      p - n0 * (0.006 * u),
      // (Trailing back along the belly, so it lies under a dog that
      // is lying down.)
      curly ? n0 : (n0 * 0.45 + back + down * 0.3).normalized(),
      curly
          ? Vector3(math.sin(i * 2.3), math.cos(i * 1.7), math.sin(i * 3.1))
          : back,
      (curly ? 0.6 : 1.0) * len * (0.7 + 0.5 * h(i, 0.27)),
      wide,
      tex(under ? 1 : 0),
    );
  }
  // (The ruff: the chest's front, between the legs and the throat.)
  for (
    var i = 0;
    i <
        (count == 0
            ? 0
            : s.coat == 'long'
            ? 18
            : 8);
    i++
  ) {
    final a = (i.isEven ? 1 : -1) * (1.5 + 1.5 * h(i, 0.381));
    final p = tr.point(0.86, a) + body;
    spikeAt(
      chest,
      p,
      Vector3(math.sin(a) * 0.4, -0.5, 1).normalized(),
      down,
      len * (0.8 + 0.5 * h(i, 0.27)),
      wide * 1.2,
      tex(1),
    );
  }
  if (count > 0) {
    piece('furBody', 'body', rear);
    piece('furChest', 'chest', chest);
  }

  // Feathers down the backs of the legs (long), tufts (the others).
  if (s.coat != 'short') {
    for (final side in DogRig.sides) {
      Vector3 at(Vector3 v) =>
          (side == 'L' ? v.clone() : DogRig.mirror(v)) + body;
      for (final front in const [true, false]) {
        final l = front ? s.front : s.hind;
        final names = front ? DogRig.frontJoints : DogRig.hindJoints;
        for (final (bone, a, b) in [(0, l.top, l.mid), (1, l.mid, l.low)]) {
          if (bone == 0 && front) continue;
          // (A cat has breeches behind its thighs, and slim forelegs.)
          if (s.cat && bone == 1) continue;
          final fm = Mesher(rig.bind['${names[bone]}$side']!);
          final n = s.coat == 'long' ? 7 : 3;
          for (var i = 0; i < n; i++) {
            final f = (i + 0.5) / n;
            // (Down the leg's outer back edge, close to it: they stand
            // clear to the side when the leg is folded on the ground.)
            final sx = side == 'L' ? 1.0 : -1.0;
            final outer = front
                ? (back * 0.25 + Vector3(sx, 0, 0) * 0.95)
                : (back * 0.7 + Vector3(sx, 0, 0) * 0.7);
            final p =
                at(a + (b - a) * f) +
                outer * (l.radius * (bone == 0 ? 2.2 : 1.1));
            spikeAt(
              fm,
              p,
              ((b - a).normalized() + outer * 0.22).normalized(),
              outer,
              // (Never past the joint below: it would hang into the ground
              // when that joint rests on it.)
              math.min(
                len * (s.coat == 'long' ? 1.25 : 1.0) * (0.7 + 0.4 * h(i, 0.3)),
                (b - a).length * (1 - f) + l.radius * (bone == 0 ? 1.0 : 0.3),
              ),
              wide,
              tex(0),
            );
          }
          piece('fur${front ? 'F' : 'H'}$bone$side', '${names[bone]}$side', fm);
        }
      }
    }
  }
  // Under the tail: a plume.
  if (s.plumed) {
    for (var i = 0; i < 5; i++) {
      final jn = DogRig.tailJoints[i];
      final fm = Mesher(rig.bind[jn]!);
      final a = s.tailPoints[i] + body, b = s.tailPoints[i + 1] + body;
      final dir = (b - a).normalized();
      var under = down - dir * down.dot(dir);
      if (under.length < 0.2) under = Vector3(0, 0, -1) - dir * dir.z * -1;
      under.normalize();
      for (var q = 0; q < 4; q++) {
        final f = (q + 0.5) / 4;
        final r = _lerp(s.tailRadii[i], s.tailRadii[i + 1], f);
        // (Fanned to either side and trailing, a little down: it lies
        // out flat when the tail is on the ground.)
        final sideways = q.isEven ? 1.0 : -1.0;
        final out = (Vector3(sideways, 0, 0) * 0.7 + under * 0.3 + dir * 0.6)
            .normalized();
        spikeAt(
          fm,
          a + (b - a) * f + Vector3(sideways, 0, 0) * (r * 0.6),
          out,
          dir,
          s.plume * (1.3 - 0.5 * (i + f) / 5),
          wide * 1.2,
          tex(0),
        );
      }
      piece('furTail${i + 1}', jn, fm);
    }
  }
  // A wiry dog's beard and brows.
  if (s.coat == 'wire') {
    final hm = Mesher(rig.bind['head']!);
    final hd = s.head, hu = s.hu;
    for (var i = 0; i < 10; i++) {
      final sv = _lerp(s.stop, 1, 0.45 + 0.45 * h(i, 0.618));
      final a = (i.isEven ? 1 : -1) * (1.5 + 1.2 * h(i, 0.381));
      spikeAt(
        hm,
        hd.point(sv, a) + body,
        (hd.normal(sv, a) + down).normalized(),
        Vector3(0, 0, 1),
        0.5 * hu,
        0.12 * hu,
        tex(1),
      );
    }
    for (final sx in const [1.0, -1.0]) {
      for (var i = 0; i < 3; i++) {
        final (eyeAt, _, er) = s.eye;
        final p = Vector3(
          sx * (eyeAt.x + (i - 1) * er * 0.6),
          eyeAt.y + er * 0.9,
          eyeAt.z,
        );
        spikeAt(
          hm,
          p + body,
          Vector3(0, 0.6, 1).normalized(),
          Vector3(0, -1, 1),
          0.4 * hu,
          0.1 * hu,
          tex(0),
        );
      }
    }
    piece('furHead', 'head', hm);
  }
}

/// The collar round the neck: a band, a tag, studs or a bandana.
void _collar(
  DogSpec s,
  DogRig rig,
  Vector3 body,
  Vector3 axis,
  Vector3 upN,
  double nr,
  void Function(String, String, Mesher) piece,
) {
  if (s.collar == 'none') return;
  final cm = Mesher(rig.bind['neck']!);
  final len = (s.headJoint - s.neckJoint).length;
  final c = body + s.neckJoint + axis * (len * DogSpec.collarAt);
  final xx = Vector3(1, 0, 0);
  final wide =
      switch (s.collar) {
            'bandana' => 0.022,
            'chain' => 0.016,
            _ => 0.03,
          } *
          s.u +
      (s.collar == 'chain' ? 0.06 : 0.1) * nr;
  const k = 10;
  // (Just proud of the neck there.)
  final e = _smooth(0, 0.7, DogSpec.collarAt);
  final rw = _lerp(s.trunk.width(0.8) * 0.86, nr * 0.92, e) * 1.0 + 0.012 * s.u;
  final rt = nr * 1.05 + 0.014 * s.u + 0.3 * (1 - e) * nr;
  final rb = nr * 1.25 + 0.014 * s.u + 0.5 * (1 - e) * nr;
  final a = _oval(
    c - axis * (wide / 2),
    upN,
    xx,
    rw * 1.04,
    rt * 1.04,
    rb * 1.04,
    k,
  );
  final b = _oval(c + axis * (wide / 2), upN, xx, rw, rt, rb, k);
  final t = DogTex.collar;
  for (var i = 0; i < k; i++) {
    final i1 = (i + 1) % k;
    cm.face(
      [a[i], a[i1], b[i1], b[i]],
      [
        t.at(i / k, 0.1),
        t.at((i + 1) / k, 0.1),
        t.at((i + 1) / k, 0.9),
        t.at(i / k, 0.9),
      ],
      inside: c,
    );
  }
  // (Its edges, back to the neck.)
  for (final (ring, way) in [(a, -1.0), (b, 1.0)]) {
    for (var i = 0; i < k; i++) {
      final i1 = (i + 1) % k;
      final p0 = c + (ring[i] - c) * 0.86 + axis * (way * wide * 0.5);
      final p1 = c + (ring[i1] - c) * 0.86 + axis * (way * wide * 0.5);
      cm.face(
        [ring[i], ring[i1], p1, p0],
        [
          t.at(i / k, 0.05),
          t.at((i + 1) / k, 0.05),
          t.at((i + 1) / k, 0.0),
          t.at(i / k, 0.0),
        ],
        inside: c - axis * (way * wide),
      );
    }
  }
  // (Under the throat: the oval's lowest corner.)
  final throat = c - upN * (rb * 1.04);
  final hangWay = (Vector3(0, -1, 0) - axis * -axis.y).normalized();
  switch (s.collar) {
    case 'tag':
      final r = 0.03 * s.u + 0.1 * nr;
      final mid = throat + hangWay * (r * 1.1) + upN * (-0.004 * s.u);
      final across = xx;
      final outline = [
        for (var i = 0; i < 8; i++)
          mid +
              across * (math.cos(2 * math.pi * i / 8) * r) +
              hangWay * (-math.sin(2 * math.pi * i / 8) * r),
      ];
      final front = across.cross(hangWay).normalized();
      _plate(
        cm,
        outline,
        front.z > 0 ? front : -front,
        0.006 * s.u,
        DogTex.tag,
        [
          for (var i = 0; i < 8; i++)
            (
              0.5 + 0.5 * math.cos(2 * math.pi * i / 8),
              0.5 + 0.5 * math.sin(2 * math.pi * i / 8),
            ),
        ],
      );
    case 'chain':
      // (The ring the lead clips to, hanging under the throat.)
      final r = 0.022 * s.u + 0.08 * nr;
      final mid = throat + hangWay * (r * 0.9);
      final front = xx.cross(hangWay).normalized();
      final outline = [
        for (var i = 0; i < 8; i++)
          mid +
              xx * (math.cos(2 * math.pi * i / 8) * r) +
              hangWay * (-math.sin(2 * math.pi * i / 8) * r),
      ];
      _plate(
        cm,
        outline,
        front.z > 0 ? front : -front,
        0.008 * s.u,
        DogTex.tag,
        [
          for (var i = 0; i < 8; i++)
            (
              0.5 + 0.5 * math.cos(2 * math.pi * i / 8),
              0.5 + 0.5 * math.sin(2 * math.pi * i / 8),
            ),
        ],
      );
    case 'studded':
      for (var i = 0; i < k; i++) {
        final p = (a[i] + b[i]) / 2;
        spikeAt(
          cm,
          p,
          (p - c).normalized(),
          axis,
          0.03 * s.u + 0.08 * nr,
          0.012 * s.u + 0.03 * nr,
          DogTex.tag,
        );
      }
    case 'bandana':
      // (A cloth triangle down the chest from under the throat.)
      final w = rw * 1.25, drop = rb * 1.2 + 0.025 * s.u;
      final l = c + xx * w - upN * (rb * 0.3),
          r = c - xx * w - upN * (rb * 0.3);
      var tip = throat + hangWay * drop - upN * (0.02 * s.u);
      // (Its point never hangs below the chest, so a cowering dog's
      // stays off the ground.)
      final floor = body.y + s.trunk.point(0.8, math.pi).y + 0.02 * s.u;
      if (tip.y < floor) {
        final k = ((throat.y - floor) / (throat.y - tip.y)).clamp(0.15, 1.0);
        tip = throat + (tip - throat) * k;
      }
      final front = (l - tip).cross(r - tip).normalized();
      _plate(
        cm,
        [l, throat - upN * (0.012 * s.u), r, tip],
        front.dot(upN) < 0 ? front : -front,
        0.006 * s.u,
        DogTex.collar,
        const [(0.0, 0.2), (0.5, 0.2), (1.0, 0.2), (0.5, 0.95)],
      );
  }
  piece('collar', 'neck', cm);
}

/// Points that can touch the ground: each rigid piece's corners (joint
/// space), each skinned piece's corners with their weights (the dog's
/// space). The legs and paws are left out: the rig puts them.
class _Low {
  final rigid = <String, List<Vector3>>{};

  /// The paws' corners (joint space), kept apart: a standing dog's are
  /// always on the ground.
  final paws = <String, List<Vector3>>{};
  final skinned = <(Vector3, List<(String, double)>)>[];

  /// The legs' lower corners: a body let down onto the ground folds them
  /// no further than they lie clear of it.
  final shins = <(Vector3, List<(String, double)>)>[];

  /// The ears' corners, kept apart as well: they lie out on the ground.
  final ears = <(Vector3, List<(String, double)>)>[];

  /// The tail's corners (its fur's too): a fallen body comes to rest
  /// without it.
  final tail = <(Vector3, List<(String, double)>)>[];

  /// What a fallen body lies on: its trunk, its shoulders and its hips.
  final trunk = <(Vector3, List<(String, double)>)>[];
}

_Low _lowPoints(List<MonsterPiece> pieces, DogRig rig) {
  final out = _Low();
  for (final p in pieces) {
    final isLeg = p.name.startsWith('leg');
    final isPaw = p.name.startsWith('paw');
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
        (isPaw ? out.paws : out.rigid).putIfAbsent(p.joint, () => []).add(v);
      } else {
        final k = i ~/ 3;
        var shin = false;
        if (isLeg) {
          // (Only a leg's upper parts: the rig stands the rest on the
          // ground itself.)
          var upper = 0.0;
          for (var q = 0; q < 4; q++) {
            final j = skin.joints[skin.index[k * 4 + q]];
            if (j.startsWith('shoulder') ||
                j.startsWith('elbow') ||
                j.startsWith('hip') ||
                j.startsWith('knee') ||
                j == 'body' ||
                j == 'chest') {
              upper += skin.weight[k * 4 + q];
            }
          }
          shin = upper < 0.75;
        }
        final point = (
          v + at,
          [
            for (var q = 0; q < 4; q++)
              if (skin.weight[k * 4 + q] > 0)
                (skin.joints[skin.index[k * 4 + q]], skin.weight[k * 4 + q]),
          ],
        );
        if (shin) {
          out.shins.add(point);
          continue;
        }
        if (p.name.startsWith('tail') || p.name.startsWith('furTail')) {
          out.tail.add(point);
          continue;
        }
        out.skinned.add(point);
        if (p.name == 'torso' || isLeg) out.trunk.add(point);
        if (p.name.startsWith('ear')) out.ears.add(point);
      }
    }
  }
  return out;
}

/// The lowest corner of any paw in [world].
double _lowestPaw(Map<String, Matrix4> world, _Low l) {
  var lo = double.infinity;
  l.paws.forEach((j, points) {
    final w = world[j]!;
    for (final v in points) {
      lo = math.min(lo, w.transformed3(v).y);
    }
  });
  return lo;
}

/// The lowest of the skinned corners [points] in [world].
double _lowestOf(
  DogRig rig,
  Map<String, Matrix4> world,
  List<(Vector3, List<(String, double)>)> points,
) {
  var lo = double.infinity;
  for (final (p, ws) in points) {
    var y = 0.0;
    for (final (j, wt) in ws) {
      y += world[j]!.transformed3(p - rig.bind[j]!).y * wt;
    }
    lo = math.min(lo, y);
  }
  return lo;
}

/// The lowest point of the dog's body in [world] (joint matrices).
double _lowest(
  DogRig rig,
  Map<String, Matrix4> world,
  _Low l, {
  bool resting = true,
  bool head = true,
  DogPose? pose,
}) {
  var lo = double.infinity;
  const ahead = {'neck', 'head', 'jaw', 'tongue', 'lidL', 'lidR'};
  l.rigid.forEach((j, points) {
    if (!head && ahead.contains(j)) return;
    final w = world[j]!;
    for (final v in points) {
      lo = math.min(lo, w.transformed3(v).y);
    }
  });
  // (The legs' joints too, by their thickness: a lying dog rests on its
  // elbows and hocks, and a paw held off the ground stays above it.)
  // (Heavier ones by as much more as they are thicker there.)
  final lr = rig.spec.front.radius, more = rig.spec.muscle - 1;
  for (final side in DogRig.sides) {
    for (final (j, rest, held) in const [
      ('elbow', 1.9, 1.18),
      ('wrist', 1.15, 0.85),
      ('knee', 2.1, 1.3),
      ('hock', 1.5, 0.93),
      ('pawF', 0.9, 0.9),
      ('pawH', 0.9, 0.9),
    ]) {
      if (pose != null) {
        // (A leg standing on the ground is put there by the rig: only
        // the ones held up count.)
        final front = j == 'elbow' || j == 'wrist' || j == 'pawF';
        final leg = front
            ? (side == 'L' ? pose.frontL : pose.frontR)
            : (side == 'L' ? pose.hindL : pose.hindR);
        if (!leg.held && leg.toward == null) continue;
      }
      lo = math.min(
        lo,
        world['$j$side']!.getTranslation().y -
            lr *
                (resting ? rest : held) *
                (1 +
                    more *
                        switch (j) {
                          'elbow' || 'knee' => 0.9,
                          _ => 0,
                        }),
      );
    }
  }
  lo = math.min(lo, _lowestOf(rig, world, l.skinned));
  return math.min(lo, _lowestOf(rig, world, l.tail));
}

/// How a dog knocked out lies ([_lyingOnSide]): its lower legs drawn in
/// (metres), its neck turned, its ears swung out and its tail laid.
class _Lying {
  _Lying(this.left);

  /// Whether it lies on its left side.
  final bool left;
  double front = 0, hind = 0, neck = 0, flop = 0;
  Map<String, Quaternion> tail = const {};

  /// [pose] laid this way, by [k] (0..1).
  void lay(DogPose pose, double k) {
    DogLeg drawn(DogLeg l, double by) => DogLeg(
      x: l.x - by * k,
      y: l.y,
      z: l.z,
      pastern: l.pastern,
      toes: l.toes,
      out: l.out,
      fold: l.fold,
      held: l.held,
    );
    if (left) {
      pose.frontL = drawn(pose.frontL, front);
      pose.hindL = drawn(pose.hindL, hind);
    } else {
      pose.frontR = drawn(pose.frontR, front);
      pose.hindR = drawn(pose.hindR, hind);
    }
    pose.neckYaw += (left ? -neck : neck) * k;
    pose.earFlop += flop * k;
    if (tail.isNotEmpty) {
      pose.tailLaid = tail;
      pose.tailLaidBy = k;
    }
  }
}

/// The lowest of a fallen dog in [world], every corner of it: its tail too
/// if [tail].
double _lowestCorner(
  DogRig rig,
  Map<String, Matrix4> world,
  _Low low, {
  bool tail = true,
}) {
  var lo = math.min(
    _lowestPaw(world, low),
    math.min(
      _lowestOf(rig, world, low.skinned),
      _lowestOf(rig, world, low.shins),
    ),
  );
  if (tail) lo = math.min(lo, _lowestOf(rig, world, low.tail));
  low.rigid.forEach((j, points) {
    if (!tail && j.startsWith('tail')) return;
    for (final v in points) {
      lo = math.min(lo, world[j]!.transformed3(v).y);
    }
  });
  return lo;
}

/// How far [pose]'s trunk is off the ground it is to lie on.
double _trunkGap(DogRig rig, DogPose pose, _Low low) =>
    _lowestOf(rig, rig.world(pose), low.trunk) - 0.004 * rig.spec.u;

/// How a dog lies at the end of its fall: its trunk rests on the ground
/// itself, its lower legs, its head and its ears level with it by the
/// least that keeps them out of the ground, its tail along it. (A limp
/// tail reaches the ground however high the body is: resting on that, the
/// body would hang in the air.) [make] tells the pose afresh.
_Lying _lyingOnSide(DogRig rig, DogPose Function() make, _Low low) {
  final u = rig.spec.u;
  final first = rig.world(make());
  final left =
      first['hipL']!.getTranslation().y < first['hipR']!.getTranslation().y;
  final side = left ? 'L' : 'R';
  final out = _Lying(left);

  DogPose laid() {
    final p = make();
    out.lay(p, 1);
    p.offset.y -= _trunkGap(rig, p, low);
    return p;
  }

  /// The least of [change] (0 to 1) that brings [height] clear, or the
  /// one that brings it highest.
  void least(
    double Function(Map<String, Matrix4> world) height,
    void Function(double) change,
  ) {
    double at(double by) {
      change(by);
      return height(rig.world(laid()));
    }

    final clear = 0.002 * u;
    if (at(0) >= clear) return;
    var under = 0.0, by = 0.0, best = 0.0, high = double.negativeInfinity;
    var found = false;
    for (var k = 1; k <= 14 && !found; k++) {
      by = k / 14;
      final y = at(by);
      if (y > high) {
        high = y;
        best = by;
      }
      found = y >= clear;
      if (!found) under = by;
    }
    if (!found) return change(best);
    for (var k = 0; k < 7; k++) {
      final m = (under + by) / 2;
      if (at(m) >= clear) {
        by = m;
      } else {
        under = m;
      }
    }
    change(by);
  }

  double legLow(Map<String, Matrix4> world, String paw, String joint) {
    var y = double.infinity;
    for (final v in low.paws['$paw$side'] ?? const <Vector3>[]) {
      y = math.min(y, world['$paw$side']!.transformed3(v).y);
    }
    return math.min(
      y,
      _lowestOf(rig, world, [
        for (final p in low.shins)
          if (p.$2.any((w) => w.$1 == '$joint$side')) p,
      ]),
    );
  }

  least((w) => legLow(w, 'pawF', 'wrist'), (by) => out.front = by * 0.8 * u);
  least((w) => legLow(w, 'pawH', 'hock'), (by) => out.hind = by * 0.8 * u);
  least((w) => _lowestOf(rig, w, low.ears), (by) => out.flop = by * 1.7);
  least((world) {
    var y = _lowestOf(rig, world, low.ears);
    for (final j in const ['head', 'jaw', 'tongue']) {
      for (final v in low.rigid[j] ?? const <Vector3>[]) {
        y = math.min(y, world[j]!.transformed3(v).y);
      }
    }
    return y;
  }, (by) => out.neck = 0.7 * by);
  final end = laid();
  final under = _lowestCorner(rig, rig.world(end), low, tail: false);
  if (under < 0) end.offset.y -= under;
  // (Its tail as it is told, flat along the ground from there.)
  final (_, turns) = rig.local(end);
  out.tail = {for (final j in DogRig.tailJoints) j: turns[j]!};
  return out;
}

MonsterClip _bake(DogRig rig, DogMove mv, _Low low) {
  final s = rig.spec;
  final duration = mv.duration(s);
  final n = (duration * monsterClipFps).ceil();
  final times = Float32List(n + 1);
  final rot = <String, Float32List>{
    for (final j in rig.joints) j: Float32List((n + 1) * 4),
  };
  final place = Float32List((n + 1) * 3);
  final tongue = Float32List((n + 1) * 3);
  final tongueRest = rig.bind['tongue']! - rig.bind['jaw']!;
  final prev = <String, Quaternion>{};
  void key(int i, DogPose pose) {
    final (root, turns) = rig.local(pose);
    place[i * 3] = root.x;
    place[i * 3 + 1] = root.y;
    place[i * 3 + 2] = root.z;
    tongue[i * 3] = tongueRest.x;
    tongue[i * 3 + 1] = tongueRest.y;
    tongue[i * 3 + 2] = tongueRest.z + rig.tongueOut(pose);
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

  final lying = mv.id == 'ko'
      ? _lyingOnSide(rig, () => mv.pose(rig, duration, duration), low)
      : null;
  for (var i = 0; i <= n; i++) {
    final t = math.min(duration, i / monsterClipFps);
    times[i] = t;
    // (A loop's last key is its first.)
    final at = mv.loop && i == n ? 0.0 : t;
    final pose = mv.pose(rig, at, duration);
    if (lying != null && pose.settle > 0) {
      // Going down on its side: eased into how it comes to lie.
      final k = pose.settle.clamp(0.0, 1.0);
      lying.lay(pose, k);
      pose.offset.y -= _trunkGap(rig, pose, low) * k;
      final under = _lowestCorner(rig, rig.world(pose), low);
      if (under < 0) pose.offset.y -= under;
      key(i, pose);
      continue;
    }
    void settleDown() {
      if (pose.settle <= 0) return;
      // Set down: its body's lowest point just on the ground (part way
      // while it is still going down), and no paw through it.
      final target = 0.004 * s.u;
      for (var k = 0; k < 4; k++) {
        final world = rig.world(pose);
        final lo = _lowest(rig, world, low);
        final paw = _lowestPaw(world, low);
        final least = math.min(lo, paw);
        final by = least < target
            ? least - target
            : math.min(lo - target, paw) * pose.settle.clamp(0.0, 1.0);
        if (by.abs() < 1e-4 * s.u) break;
        pose.offset.y -= by;
        if (pose.settle < 1 && least >= target) break;
      }
    }

    settleDown();
    // (How far a plume hangs below the tail itself.)
    final plume = pose.tailFlat >= 1 || !s.plumed ? 0.0 : 0.3 * s.plume;
    // A tail carried low never goes through the ground: it lifts by the
    // least that clears it.
    for (var k = 0; k < 30; k++) {
      final world = rig.world(pose);
      var under = 0.0;
      for (var q = 1; q < DogRig.tailJoints.length; q++) {
        final y = world[DogRig.tailJoints[q]]!.getTranslation().y;
        under = math.min(
          under,
          y - s.tailRadii[q] * 1.15 - plume - 0.002 * s.u,
        );
      }
      final last = world['tail5']!;
      final tip = last.transformed3(s.tailPoints[5] - s.tailPoints[4]);
      // (A plume trails on past the end of a tail that points down.)
      final steep = math.max(
        0.0,
        (last.getTranslation().y - tip.y) /
            (s.tailPoints[5] - s.tailPoints[4]).length,
      );
      under = math.min(
        under,
        tip.y -
            math.max(s.tailRadii[5] * 1.3, plume * (1 + 2 * steep)) -
            0.002 * s.u,
      );
      if (under >= 0) break;
      pose.tailLift += 0.1;
    }
    // Long ears on a head held low lie out to the sides on the ground,
    // not down through it.
    final meantFlop = pose.earFlop;
    void layEars() {
      // (The least that clears it; or, if none does, whichever holds them
      // highest: past level they hang down the other way.)
      final from = meantFlop;
      var best = from, high = double.negativeInfinity;
      for (var k = 0; k <= 14; k++) {
        pose.earFlop = from + 0.12 * k;
        final lo = _lowestOf(rig, rig.world(pose), low.ears);
        if (lo > high) {
          high = lo;
          best = pose.earFlop;
        }
        if (lo >= 0.002 * s.u) break;
      }
      pose.earFlop = best;
    }

    layEars();
    settleDown();
    // (Lying the right way up, its head is held clear by its neck; fallen
    // on its side, its head rests where it is.)
    final upright = pose.settle >= 1 && pose.roll.abs() < 0.6;
    if (upright) {
      // Its paws and hocks lie where they are put, so they touch before
      // its body does: the body goes on down, its legs folding, until it
      // rests on the ground itself.
      final start = pose.offset.y;
      final touch = math.min(
        0.004 * s.u,
        _lowest(rig, rig.world(pose), low, head: false),
      );
      final shin = math.min(0.0, _lowestOf(rig, rig.world(pose), low.shins));
      var fits = 0.0, stops = s.standHeight * 0.5;
      for (var k = 0; k < 14; k++) {
        final by = (fits + stops) / 2;
        pose.offset.y = start - by;
        final world = rig.world(pose);
        final ok =
            _lowest(rig, world, low, head: false) >= touch - 5e-4 * s.u &&
            _lowestPaw(world, low) >= -5e-4 * s.u &&
            _lowestOf(rig, world, low.shins) >= shin - 5e-4 * s.u;
        if (ok) {
          fits = by;
        } else {
          stops = by;
        }
      }
      pose.offset.y = start - fits;
      layEars();
    }
    if (pose.settle <= 0 || upright) {
      // A head put down to the ground stops at it, and whatever hangs
      // from the collar: the neck lowers them only that far.
      for (var k = 0; k < 24; k++) {
        final world = rig.world(pose);
        var lo = double.infinity;
        for (final j in const ['head', 'jaw', 'tongue', 'neck']) {
          final w = world[j]!;
          for (final v in low.rigid[j] ?? const <Vector3>[]) {
            lo = math.min(lo, w.transformed3(v).y);
          }
        }
        // (And ears already laid out as flat as they go.)
        for (final (p, ws) in low.ears) {
          var y = 0.0;
          for (final (j, wt) in ws) {
            y += world[j]!.transformed3(p - rig.bind[j]!).y * wt;
          }
          lo = math.min(lo, y);
        }
        if (lo >= 0.002 * s.u) break;
        pose.neck += 0.04;
        // (Ears laid out for a low head hang down again from a raised one.)
        layEars();
      }
    }
    if (pose.settle <= 0) {
      // However it is posed, no part of its body is through the ground:
      // it rides that much higher, as far as its legs let it (a planted
      // paw never leaves the ground for it).
      const planted = [
        ('pawFL', 'F', 'L'),
        ('pawFR', 'F', 'R'),
        ('pawHL', 'H', 'L'),
        ('pawHR', 'H', 'R'),
      ];
      DogLeg legOf(String end, String side) => end == 'F'
          ? (side == 'L' ? pose.frontL : pose.frontR)
          : (side == 'L' ? pose.hindL : pose.hindR);
      List<double> paws(Map<String, Matrix4> world) => [
        for (final (j, end, side) in planted)
          if (!legOf(end, side).held && legOf(end, side).toward == null)
            world[j]!.getTranslation().y,
      ];
      // (Where each planted paw is meant to stand: it may come back up
      // to there, never above.)
      final meant = [
        for (final (_, end, side) in planted)
          if (!legOf(end, side).held && legOf(end, side).toward == null)
            s.standHeight +
                (end == 'F' ? s.front : s.hind).paw.y +
                legOf(end, side).y,
      ];
      var world = rig.world(pose);
      final stood = paws(world);
      var before = double.negativeInfinity;
      for (var k = 0; k < 12; k++) {
        final lo = _lowest(rig, world, low, resting: false, pose: pose);
        // (A folded leg comes up by less than the body does: step until
        // it is clear, or lifting stops helping.)
        if (lo >= 0.002 * s.u || lo <= before + 1e-6 * s.u) break;
        before = lo;
        final was = pose.offset.y;
        var step = -(lo - 0.003 * s.u) * 1.5;
        var ok = false;
        for (var half = 0; half < 5 && !ok; half++) {
          pose.offset.y = was + step;
          world = rig.world(pose);
          final now = paws(world);
          ok = true;
          for (var q = 0; q < now.length; q++) {
            if (now[q] > math.max(stood[q], meant[q]) + 2e-4 * s.u) {
              ok = false;
            }
          }
          step /= 2;
        }
        if (!ok) {
          pose.offset.y = was;
          break;
        }
      }
      // Sat up on legs too short for it, its front paws hang in the air
      // and hold the body down: the chest comes down as the hips go up,
      // by the least that puts every paw on the ground and the body
      // clear of it.
      final fronts = [
        for (final (j, end, side) in planted)
          if (end == 'F' &&
              !legOf(end, side).held &&
              legOf(end, side).toward == null)
            (j, s.standHeight + s.front.paw.y + legOf(end, side).y),
      ];
      double afloat() {
        final w = rig.world(pose);
        return [for (final (j, y) in fronts) w[j]!.getTranslation().y - y]
            .fold(0.0, math.max);
      }

      double under() =>
          _lowest(rig, rig.world(pose), low, resting: false, pose: pose);
      // (Fading in as it goes under, so nothing jumps from key to key;
      // one that is clear already is left as it is.)
      final deep = pose.pitch > 0.05 && fronts.isNotEmpty ? -under() : 0.0;
      final need = ((deep / s.u - 0.005) / 0.005).clamp(0.0, 1.0);
      if (need > 0) {
        final pitch = pose.pitch, neck = pose.neck, y = pose.offset.y;
        final hung = math.max(1e-3 * s.u, afloat());
        bool sits(double tilt) {
          pose.pitch = pitch - tilt;
          pose.neck = neck + tilt * 0.6;
          pose.offset.y = y;
          for (var k = 0; k < 5; k++) {
            final lo = under();
            if (lo >= 0.0015 * s.u) break;
            pose.offset.y += 0.002 * s.u - lo;
          }
          return afloat() <= hung && under() >= 0;
        }

        var no = 0.0, yes = 0.04;
        while (yes < pitch && !sits(yes)) {
          no = yes;
          yes += 0.04;
        }
        final found = yes < pitch;
        for (var k = 0; k < 7 && found; k++) {
          final mid = (no + yes) / 2;
          if (sits(mid)) {
            yes = mid;
          } else {
            no = mid;
          }
        }
        if (found) sits(yes);
        final by = found ? need : 0.0;
        pose.offset.y = y + (pose.offset.y - y) * by;
        pose.pitch = pitch - yes * by;
        pose.neck = neck + yes * 0.6 * by;
      }
    }
    key(i, pose);
  }
  final (speed, offset) = dogRoot(s, mv.id);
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
    places: {'tongue': tongue},
  );
}
