import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'ankle.dart';
import 'fit.dart' show legRoundAt;
import 'mesh.dart';
import 'parts.dart';
import 'spec.dart';
import 'wardrobe/necklaces.dart' show collarOpens, openCollar;
import 'wardrobe/print_panel.dart';

part 'hand_set.dart';

/// Where each part's picture sits on the body page (PS1 texels).
abstract final class Tex {
  static const page = 128, facePage = 64;
  static const torso = TexRect(0, 0, 64, 48);
  static const hair = TexRect(64, 0, 64, 40);
  static const arm = TexRect(0, 48, 32, 40);
  static const leg = TexRect(32, 48, 32, 56);
  static const shoe = TexRect(64, 40, 40, 20);
  static const hand = TexRect(104, 40, 16, 16);

  /// The inside of the hand (the palm, and a fist's curled fingers).
  static const palm = TexRect(112, 56, 8, 8);
  static const neck = TexRect(104, 56, 8, 8);
  static const extra = TexRect(64, 64, 64, 40);

  /// A hood worn over a jacket's collar (`TopPart.hood`): the top rows of
  /// its own sleeve picture, the jacket's sleeves being in [arm].
  static const hood = TexRect(64, 60, 32, 4);

  /// An outer layer's shell (a jacket worn open over a top): one half of
  /// it, the middle of the back at the left edge, the front edge and its
  /// facing at the right; the other half is its mirror image.
  static const outer = TexRect(0, 88, 32, 40);

  /// What is worn round the neck (a chain and its pendant). Hats take
  /// [extra].
  static const neckwear = TexRect(104, 104, 24, 24);

  /// The gear page: a small page of its own for the small accessories
  /// (`AccessoryPart.gear`), made only for a character that wears one.
  static const gearPage = 64;

  /// Glasses, on the gear page: a lens and its frame (the other is its
  /// mirror image, or the second picture), then the arms and the bridge.
  static const eyewear = TexRect(0, 0, 48, 16);

  /// Necklaces, on the gear page: three pendants' pictures over three
  /// chains' (see `wardrobe/necklaces.dart`).
  static const necklaces = TexRect(0, 16, 48, 24);

  /// Earrings, on the gear page: a charm's picture over strips of metal
  /// and bamboo (see `wardrobe/earrings.dart`).
  static const earrings = TexRect(48, 0, 16, 32);

  /// Bracelets, cuffs and watches, on the gear page: two bands that go
  /// once round the wrist, a watch's face and case, spikes (see
  /// `wardrobe/wrists.dart`).
  static const wrists = TexRect(0, 40, 32, 24);

  /// Rings, on the gear page: two faces.
  static const rings = TexRect(48, 32, 16, 8);

  /// Bags, on the gear page: a bag's face, its side, its strap (see
  /// `wardrobe/bags.dart`).
  static const bags = TexRect(32, 40, 32, 12);

  /// Belts, wallet chains and leg straps, on the gear page: a band that
  /// goes once round, a buckle, chain links, a charm.
  static const waist = TexRect(32, 52, 32, 12);

  /// Socks worn as a part of their own (a tube round the ankle).
  static const sock = TexRect(32, 104, 16, 12);

  /// The head seen from its side: the face's edge at the left, the back
  /// of the head at the right, crown at the top.
  static const side = TexRect(64, 104, 40, 24);

  /// Where the side picture's left and right edges are, in head heights
  /// in front of the head's middle.
  static const sideFront = 0.08, sideBack = -0.54;

  /// Sides of the torso, arm and leg rings. (The arms and legs were 5 and
  /// 6: twice that has every corner they had and one between each two, so
  /// the pictures, and what is worn on them, stay where they were.)
  static const torsoSides = 8, armSides = 10, legSides = 12;

  /// How far round a ring's first corner is from the back, in sides.
  static const armTurn = 0.5, legTurn = 1.0;

  /// Where the middle of the front is across each picture (0..1).
  static const torsoFront = 0.5 - 0.5 / torsoSides;
  static const legFront = 0.5 - legTurn / legSides;
  static const armFront = 0.5 - armTurn / armSides;
}

/// Bind positions of the joints (character space, metres).
Map<String, Vector3> facetBindJoints(FacetSpec s) {
  final out = <String, Vector3>{
    'hips': Vector3(0, s.hipsY, 0),
    'spine': Vector3(0, s.spineY, 0),
    'chest': Vector3(0, s.chestY, 0),
    'neck': Vector3(0, s.neckY, 0),
    'head': Vector3(0, s.chinY + s.head.height * 0.08, 0),
  };
  for (final (n, side) in [('L', 1.0), ('R', -1.0)]) {
    final x = side * s.shoulderX;
    out['upperArm$n'] = Vector3(x, s.shoulderY, 0);
    out['lowerArm$n'] = Vector3(x, s.shoulderY - s.upperArm, 0);
    out['hand$n'] = Vector3(x, s.shoulderY - s.upperArm - s.foreArm, 0);
    out['upperLeg$n'] = Vector3(side * s.legX, s.legTopY, 0);
    out['lowerLeg$n'] = Vector3(side * (s.legX + s.stance / 2), s.kneeY, 0);
    out['foot$n'] = Vector3(side * s.footX, s.ankleY, 0);
  }
  return out;
}

/// The joints a point of the torso at height [y] follows.
Wt torsoWeight(FacetSpec s, double y) => _torsoWeight(s, y);

Wt _torsoWeight(FacetSpec s, double y) {
  final ys = [s.hipsY, s.spineY, s.chestY, s.neckY];
  if (y <= ys[0]) return const Wt(FJ.hips);
  for (var i = 0; i + 1 < ys.length; i++) {
    if (y <= ys[i + 1]) {
      // The collar stays with the chest (the neck turns inside it).
      if (i == 2) return const Wt(FJ.chest);
      return Wt(i, i + 1, (y - ys[i]) / (ys[i + 1] - ys[i]));
    }
  }
  return const Wt(FJ.chest);
}

/// Gives the under side of every hem (two rings at the same place, [at])
/// texture rows of its own: the narrower ring moves [step] down the
/// picture, where the dark under-hem band is painted.
void _hemRows(
  List<double> vs,
  List<double> at,
  List<double> size,
  double tol,
  double step,
) {
  for (var i = 1; i < vs.length; i++) {
    if ((at[i] - at[i - 1]).abs() > tol) continue;
    final outer = size[i] > size[i - 1] ? i : i - 1;
    final inner = outer == i ? i - 1 : i;
    vs[inner] = vs[outer] + step;
  }
}

List<int> _ring(
  FacetBuilder b,
  List<Vector3> pts,
  Wt w, {
  double side = 1,
  double shade = 1,
  ClothAt? Function(int k)? cloth,
}) => [
  for (final (k, p) in pts.indexed)
    b.vert(
      Vector3(p.x * side, p.y, p.z),
      side < 0 ? w.mirrored : w,
      shade: shade,
      cloth: cloth?.call(k),
    ),
];

/// A limb ring: it rides on the bone it is on, and within [jointBand] of
/// the elbow or knee on both, every point of it alike, so it stays round
/// through the bend. [t] is the ring's place (1: the joint).
List<int> _limbRing(
  FacetBuilder b,
  List<Vector3> pts,
  double t,
  double side, {
  required int upper,
  required int lower,
  required int parent,
  required double parentShare,
  int? next,
  List<double>? nextShare,
}) {
  final out = <int>[];
  for (final (i, p) in pts.indexed) {
    Wt w;
    final on = nextShare?[i] ?? 0;
    if (next != null && on > 0 && t >= 1 + jointBand) {
      // (Past the joint's band: the lower bone alone, and what it wears
      // and the skin over the ankle the next joint.)
      w = Wt(lower, next, on);
    } else if (t < 0.2) {
      w = Wt(
        upper,
        parent,
        (parentShare * (1 - t / 0.2)).clamp(0.0, parentShare + 0.2).toDouble(),
      );
    } else {
      final k = ((t - (1 - jointBand)) / (2 * jointBand)).clamp(0.0, 1.0);
      final smooth = k * k * (3 - 2 * k);
      w = smooth <= 1e-6
          ? Wt(upper)
          : (smooth >= 1 - 1e-6 ? Wt(lower) : Wt(upper, lower, smooth));
    }
    out.add(b.vert(Vector3(p.x * side, p.y, p.z), side < 0 ? w.mirrored : w));
  }
  return out;
}

/// The texture row (0..1 down the torso picture) of each ring of the
/// torso of [s].
List<double> torsoRows(FacetSpec s) {
  final top = s.torso.last.y, bottom = s.torso.first.y;
  final vs = [for (final r in s.torso) r.v ?? (top - r.y) / (top - bottom)];
  _hemRows(
    vs,
    [for (final r in s.torso) r.y],
    [for (final r in s.torso) r.w],
    0.012,
    1.6 / Tex.torso.h,
  );
  // (A hem at the very bottom of the picture keeps its underside's row
  // inside it: past it lie the arms' and legs' pictures, and a tail's
  // flap swung up shows its underside.)
  return [for (final v in vs) math.min(v, 1.0)];
}

/// [torso] and its rows [vs] with a ring more at each of the heights
/// [ys] (on its own outline: the shape stays as it is).
(List<TorsoRing>, List<double>) _withRings(
  List<TorsoRing> torso,
  List<double> vs,
  List<double> ys,
) {
  final rings = [...torso], rows = [...vs];
  for (final y in ys) {
    if (rings.any((r) => (r.y - y).abs() < 1e-4)) continue;
    // (Where a hem doubles back over the seat, the outer cloth: the
    // widest there.)
    var at = -1, widest = 0.0;
    for (var i = 0; i + 1 < rings.length; i++) {
      final lo = rings[i], hi = rings[i + 1];
      if (hi.y - lo.y < 1e-9 || y < lo.y || y > hi.y) continue;
      final wide = lo.w + (hi.w - lo.w) * (y - lo.y) / (hi.y - lo.y);
      if (wide > widest) {
        widest = wide;
        at = i;
      }
    }
    if (at >= 0) {
      final i = at;
      final lo = rings[i], hi = rings[i + 1];
      final t = (y - lo.y) / (hi.y - lo.y);
      double l(double a, double c) => a + (c - a) * t;
      rings.insert(
        i + 1,
        TorsoRing(
          y,
          l(lo.w, hi.w),
          l(lo.front, hi.front),
          l(lo.back, hi.back),
          square: l(lo.square, hi.square),
          z: l(lo.z, hi.z),
        ),
      );
      rows.insert(i + 1, l(rows[i], rows[i + 1]));
    }
  }
  return (rings, rows);
}

/// Where [torso] (bottom to top; [s]'s own, or with rings added on its
/// outline) has a hem that stands off the body over a waist: the index of
/// the inner ring of each pair of rings at one height whose outer (wider)
/// one comes after it, so the torso steps out and down, above the hips.
/// (Lower down a hem lies over the seat, close to it.) Each gets a shade
/// under it (`buildHemShade`).
List<int> hemFolds(List<TorsoRing> torso, FacetSpec s) => [
  for (var i = 0; i + 1 < torso.length; i++)
    if ((torso[i + 1].y - torso[i].y).abs() <= 0.012 &&
        torso[i + 1].y <= torso[i].y + 1e-6 &&
        torso[i + 1].w >= torso[i].w + 0.004 &&
        torso[i + 1].y > s.hipsY)
      i,
];

/// The bands of [torso] (band i: ring i to i + 1) that are a top's tail
/// hanging below the hips over the seat and the thighs: from the hem (a
/// ring stepping out at the height of the one before it, below the hips)
/// up to the first ring above the hips. Empty when the top ends above
/// the hips.
List<int> tailBands(List<TorsoRing> torso, FacetSpec s) {
  for (var i = 0; i + 1 < torso.length; i++) {
    final lo = torso[i], hi = torso[i + 1];
    if (hi.y >= s.hipsY ||
        (hi.y - lo.y).abs() > 0.012 ||
        hi.y > lo.y + 1e-6 ||
        hi.w < lo.w + 0.004) {
      continue;
    }
    return [
      for (var j = i; j + 1 < torso.length && torso[j].y <= s.hipsY + 1e-6; j++)
        j,
    ];
  }
  return const [];
}

/// A top's tail front, hinged at the hips: the front three sides of the
/// tail from its hem up to the hips (and the hem's underside there) are
/// a flap of their own, following [FJ.tailHinge], a joint the skin makes
/// up as the figure is posed ([tailSwing]): a thigh lifted in a dance
/// swings the flap up out of its way (and, past what swinging can do,
/// slides it up the body: cloth riding up), as one stiff piece, so
/// nothing stretches. At the sides it parts from the back of the tail: a
/// vent. The flap's sides are its hinge line (on the hips ring); its
/// front edge, ahead of that line, rises a little into the tail above as
/// it swings, where the cloth there covers it.
class TailHinge {
  const TailHinge({
    required this.pivot,
    required this.points,
    required this.need,
    required this.thighR,
  });

  /// A point on the hinge line (character space; the line runs across).
  final Vector3 pivot;

  /// Points of the flap that must clear the thighs (its hem and half way
  /// up), in the bind pose.
  final List<Vector3> points;

  /// Per thigh (the left, then the right), how far each of [points] must
  /// stay from the thigh's axis: the thigh's radius with a little room,
  /// or no more than it has standing.
  final List<List<double>> need;

  /// The thigh's radius, in its trousers.
  final double thighR;
}

/// The farthest the flap swings up (radians) and then slides up (metres).
const tailLiftMost = 115 * math.pi / 180, tailRideMost = 0.05;

/// The hinge's transform in the hips' own frame ([hipsBind]: where the
/// hips are in the bind pose) for the flap swung up by [lift] (radians)
/// and slid up by [ride] (metres).
Matrix4 tailHingeMatrix(
  TailHinge h,
  Vector3 hipsBind,
  double lift,
  double ride,
) {
  final p = h.pivot - hipsBind;
  return Matrix4.translation(Vector3(p.x, p.y + ride, p.z)) *
      Matrix4.rotationX(-lift) *
      Matrix4.translation(-p);
}

/// Where the flap's point [p] (bind pose) is, swung by [lift] and slid up
/// by [ride] (character space).
Vector3 _swung(TailHinge h, Vector3 p, double lift, double ride) {
  final c = math.cos(lift), s = math.sin(lift);
  final dy = p.y - h.pivot.y, dz = p.z - h.pivot.z;
  return Vector3(
    p.x,
    h.pivot.y + dy * c + dz * s + ride,
    h.pivot.z - dy * s + dz * c,
  );
}

/// How far the flap swings up and slides up ((radians, metres)) to clear
/// [thighs] as the figure is posed: each thigh's joint, the way it runs
/// (a unit vector) and its length, in the hips' frame laid over the bind
/// pose (the left, then the right). The least that clears them, first
/// swinging (to [tailLiftMost]), then sliding (to [tailRideMost]); when
/// nothing does (a knee up past the waist), what leaves the least of the
/// flap inside a thigh.
(double, double) tailSwing(
  TailHinge h,
  List<(Vector3, Vector3, double)> thighs,
) {
  // One way through both: swing first, then slide.
  (double, double) at(double t) =>
      t <= 1 ? (tailLiftMost * t, 0.0) : (tailLiftMost, tailRideMost * (t - 1));
  // How far the flap's points are inside a thigh at most (0: clear).
  double into(double t) {
    final (lift, ride) = at(t);
    var worst = 0.0;
    for (final (i, p) in h.points.indexed) {
      final q = _swung(h, p, lift, ride);
      for (final (k, (j, d, len)) in thighs.indexed) {
        final r = q - j;
        final along = r.dot(d);
        if (along < -h.thighR || along > len + h.thighR) continue;
        worst = math.max(worst, h.need[k][i] - (r - d * along).length);
      }
    }
    return worst;
  }

  var best = into(0);
  if (best <= 0) return (0, 0);
  const steps = 24, step = 2 / steps;
  var bestT = 0.0;
  var lo = 0.0, hi = -1.0;
  for (var k = 1; k <= steps; k++) {
    final t = k * step, p = into(t);
    if (p <= 0) {
      lo = t - step;
      hi = t;
      break;
    }
    if (p < best) {
      best = p;
      bestT = t;
    }
  }
  if (hi >= 0) {
    // The least that clears, to a fraction of a degree.
    for (var i = 0; i < 6; i++) {
      final mid = (lo + hi) / 2;
      if (into(mid) <= 0) {
        hi = mid;
      } else {
        lo = mid;
      }
    }
    return at(hi);
  }
  // Nothing clears: the least inside, settled between its neighbours.
  var a = math.max(0.0, bestT - step), c = math.min(2.0, bestT + step);
  const g = 0.6180339887;
  var x1 = c - g * (c - a), x2 = a + g * (c - a);
  var f1 = into(x1), f2 = into(x2);
  for (var i = 0; i < 8; i++) {
    if (f1 < f2) {
      c = x2;
      x2 = x1;
      f2 = f1;
      x1 = c - g * (c - a);
      f1 = into(x1);
    } else {
      a = x1;
      x1 = x2;
      f1 = f2;
      x2 = a + g * (c - a);
      f2 = into(x2);
    }
  }
  return at(f1 < f2 ? x1 : x2);
}

/// The flap of a tail hinged at the hips ([TailHinge]): rings [from]
/// (the hem's inner ring), [from] + 1 (the hem) and [to] (on the hips)
/// of [torso], their front three sides, into [tail].
TailHinge _buildTailFlap(
  FacetBuilder tail,
  FacetSpec s,
  List<TorsoRing> torso,
  List<double> vs,
  int from,
  int to,
) {
  List<Vector3> pts(TorsoRing r) => ringPoints(
    Vector3(0, r.y, r.z),
    Tex.torsoSides,
    r.w,
    r.front,
    r.back,
    square: r.square,
  );
  const w = Wt(FJ.tailHinge);
  final rings = <List<Vector3>>[], idx = <List<int>>[];
  for (var i = from; i <= to; i++) {
    final p = pts(torso[i]);
    rings.add(p);
    // (Only the front sides' corners: 2 to 5.)
    idx.add([for (var k = 2; k <= 5; k++) tail.vert(p[k], w)]);
  }
  const n = Tex.torsoSides;
  for (var j = 0; j + 1 < rings.length; j++) {
    final lo = torso[from + j], up = torso[from + j + 1];
    final inside = Vector3(0, (lo.y + up.y) / 2, (lo.z + up.z) / 2);
    for (var k = 2; k <= 4; k++) {
      final a = k - 2, c = k - 1;
      final u0 = k / n, u1 = (k + 1) / n;
      tail.polyFacing(
        [idx[j][c], idx[j][a], idx[j + 1][a], idx[j + 1][c]],
        [
          Tex.torso.at(u1, vs[from + j]),
          Tex.torso.at(u0, vs[from + j]),
          Tex.torso.at(u0, vs[from + j + 1]),
          Tex.torso.at(u1, vs[from + j + 1]),
        ],
        inside,
      );
    }
  }
  // The hinge line runs through the hips ring's side corners.
  final hips = rings.last, hem = rings[1];
  final pivot = Vector3(0, hips[2].y, hips[2].z);
  Vector3 mid(Vector3 a, Vector3 c) => (a + c) * 0.5;
  final points = [
    for (var k = 2; k <= 5; k++) hem[k],
    for (var k = 2; k <= 4; k++) mid(hem[k], hem[k + 1]),
    for (var k = 2; k <= 5; k++) mid(hem[k], hips[k]),
  ];
  // The thigh in its trousers.
  var thighR = 0.0;
  for (final r in s.leg) {
    if (r.t < -0.2 || r.t > 0.6) continue;
    thighR = [thighR, r.rx + r.x.abs(), r.rz + r.z.abs()].reduce(math.max);
  }
  final need = <List<double>>[];
  for (final side in [1.0, -1.0]) {
    final j = Vector3(side * s.legX, s.legTopY, 0);
    final d = Vector3(side * (s.legX + s.stance / 2), s.kneeY, 0) - j
      ..normalize();
    need.add([
      for (final p in points)
        () {
          final r = p - j;
          final d0 = (r - d * r.dot(d)).length;
          return math.min(thighR + 0.008, d0 - 1e-4);
        }(),
    ]);
  }
  return TailHinge(pivot: pivot, points: points, need: need, thighR: thighR);
}

/// The torso and neck. Under an open jacket ([FacetSpec.outer]) only the
/// front of the top shows, and what hangs out below the jacket's hem: the
/// rest is left out, and what is left above the hem goes into [under] if
/// given (a piece of its own, drawn before the body: see `layer.dart`).
/// A top's tail hanging over the seat and the thighs goes into [tail] if
/// given (with no jacket open over it): drawn a little ahead of the legs,
/// so a thigh lifted in a dance shows the cloth over it, not shards of
/// trousers through the hem; its front below the hips is a flap hinged
/// there ([TailHinge], returned) that a lifted thigh swings up.
TailHinge? buildTorso(
  FacetBuilder b,
  FacetSpec s, [
  FacetBuilder? under,
  FacetBuilder? tail,
]) {
  final shellHem = s.outer.isEmpty ? null : s.outer.first.y;
  // Print panels are cut into the torso: rings at their edges.
  final cuts = printCuts(s);
  var torso = s.torso;
  var vs = torsoRows(s);
  // (A tail's flap hinges on a ring at the hips.)
  final hanging =
      tail != null && shellHem == null && tailBands(torso, s).isNotEmpty;
  final more = [for (final c in cuts) ...c.ys, if (hanging) s.hipsY];
  if (more.isNotEmpty) (torso, vs) = _withRings(torso, vs, more);
  TailHinge? hinge;
  // The first ring under the shell (all of them above it are).
  var split = torso.length;
  if (shellHem != null) {
    split = torso.indexWhere((r) => r.y >= shellHem - 1e-6);
    if (split < 0) split = torso.length;
  }
  final inner = split < torso.length ? under ?? b : b;
  // The flat step in from a hem to the waist under it faces up, into the
  // top: never seen. Where the hem's shade stands in for it, a part's top
  // leaves it out (the base set's own tops keep their rings as approved).
  final dead = s.topPart == null && s.outerPart == null
      ? const <int>{}
      : hemFolds(torso, s).toSet();
  // A shell that ends at the top's own hem splits the torso in that hem's
  // fold: the bare waist under it would stay with the body while the hem
  // went to the piece drawn before it, and the waist's skin, tucked up
  // behind the hem, would be drawn over the hem's edge. The band of waist
  // that meets the hem goes with the hem, so the two sort as they do with
  // no jacket on.
  final waistBand =
      under != null &&
      split > 0 &&
      split < torso.length &&
      dead.contains(split);
  if (waistBand) split--;
  final rings = <List<int>>[], innerRings = <List<int>>[];
  // (A stand collar opens at the front over whatever is worn at the neck.)
  final opens = collarOpens(s);
  for (final (i, r) in torso.indexed) {
    final pts = ringPoints(
      Vector3(0, r.y, r.z),
      Tex.torsoSides,
      r.w,
      r.front,
      r.back,
      square: r.square,
    );
    if (opens) openCollar(s, torso, i, pts);
    final w = _torsoWeight(s, r.y);
    if (i <= split) rings.add(_ring(b, pts, w));
    if (i >= split) {
      innerRings.add(
        identical(inner, b) && i == split ? rings.last : _ring(inner, pts, w),
      );
    }
  }
  if (innerRings.isEmpty) {
    final hangs = tail == null ? const <int>[] : tailBands(torso, s);
    bool cut(int band, int side) =>
        cuts.any((c) => c.side(side) && c.band(torso[band], torso[band + 1]));
    // The flap: the hem's underside and the band up to the hips ring, on
    // the front sides, with no print cut into them.
    var hipsAt = -1;
    if (hangs.length >= 3) {
      final i = hangs.first;
      if ((torso[i + 2].y - s.hipsY).abs() < 1e-6 &&
          !cuts.any(
            (c) =>
                c.side(3) &&
                (c.band(torso[i], torso[i + 1]) ||
                    c.band(torso[i + 1], torso[i + 2])),
          )) {
        hipsAt = i + 2;
      }
    }
    bool flap(int band, int side) =>
        hipsAt > 0 &&
        band >= hipsAt - 2 &&
        band < hipsAt &&
        side >= 2 &&
        side <= 4;
    b.tube(
      rings,
      Tex.torso,
      vs,
      capStart: true,
      capEnd: true,
      skip: cuts.isEmpty && dead.isEmpty && hangs.isEmpty
          ? null
          : (band, side) =>
                dead.contains(band) || hangs.contains(band) || cut(band, side),
    );
    if (hangs.isNotEmpty) {
      final from = hangs.first, to = hangs.last + 1;
      if (hipsAt > 0) {
        hinge = _buildTailFlap(tail!, s, torso, vs, from, hipsAt);
      }
      // (Its cloth grid, ClothPanel.tail: a column per side, a row per
      // ring from the top down; the hem's inner ring lies off the hem's
      // own row.)
      ClothAt? at(int i, int k) {
        final inner = i == from && (torso[i + 1].y - torso[i].y).abs() < 1e-3;
        return ClothAt(
          ClothPanel.tail,
          k,
          to - (inner ? i + 1 : i),
          own: !inner,
        );
      }

      tail!.tube(
        [
          for (var i = from; i <= to; i++)
            _ring(
              tail,
              ringPoints(
                Vector3(0, torso[i].y, torso[i].z),
                Tex.torsoSides,
                torso[i].w,
                torso[i].front,
                torso[i].back,
                square: torso[i].square,
              ),
              _torsoWeight(s, torso[i].y),
              cloth: (k) => at(i, k),
            ),
        ],
        Tex.torso,
        vs.sublist(from, to + 1),
        skip: cuts.isEmpty && hipsAt < 0
            ? null
            : (band, side) => cut(from + band, side) || flap(from + band, side),
      );
    }
    for (final c in cuts) {
      for (var j = 0; j + 1 < torso.length; j++) {
        if (c.band(torso[j], torso[j + 1])) {
          c.build(b, torso[j], torso[j + 1], vs[j], vs[j + 1]);
        }
      }
    }
  } else {
    b.tube(
      rings,
      Tex.torso,
      vs.sublist(0, rings.length),
      capStart: true,
      skip: dead.isEmpty ? null : (band, side) => dead.contains(band),
    );
    inner.tube(
      innerRings,
      Tex.torso,
      vs.sublist(split),
      capEnd: true,
      skip: (band, side) =>
          dead.contains(split + band) ||
          ((side < 2 || side > 4) && !(waistBand && band == 0)),
    );
  }
  // Neck: from inside the collar up into the head.
  final hh = s.head.height;
  final n0 = _ring(
    b,
    ringPoints(
      Vector3(0, s.neckY - 0.04, s.headZ * 0.3),
      6,
      s.neckR * 1.08,
      s.neckR * 1.08,
      s.neckR * 1.08,
    ),
    const Wt(FJ.chest, FJ.neck, 0.4),
  );
  final n1 = _ring(
    b,
    ringPoints(
      Vector3(0, s.chinY + hh * 0.1, s.headZ * 0.6),
      6,
      s.neckR,
      s.neckR,
      s.neckR,
    ),
    const Wt(FJ.head),
  );
  b.tube([n0, n1], Tex.neck, [1, 0], uShift: 0);
  return hinge;
}

/// The corner points of the arm ring [r] of [s] on [side] (1: its left),
/// following the arm's joints as the arm's own rings do: a sleeve built
/// of them bends with the arm inside it.
List<int> armRing(FacetBuilder b, FacetSpec s, LimbRing r, double side) {
  final t = r.t;
  final len = t <= 1 ? t * s.upperArm : s.upperArm + (t - 1) * s.foreArm;
  return _limbRing(
    b,
    ringPoints(
      Vector3(s.shoulderX + r.x, s.shoulderY - len, r.z),
      Tex.armSides,
      r.rx,
      r.rz,
      r.rz,
      turn: Tex.armTurn,
    ),
    t,
    side,
    upper: FJ.upperArmL,
    lower: FJ.lowerArmL,
    parent: FJ.chest,
    parentShare: 0.45,
  );
}

void buildArm(FacetBuilder b, FacetSpec s, double side) {
  final rings = <List<int>>[];
  final vs = <double>[];
  for (final r in s.arm) {
    final t = r.t;
    rings.add(armRing(b, s, r, side));
    vs.add(r.v ?? (t / 2).clamp(0.0, 1.0));
  }
  _hemRows(
    vs,
    [for (final r in s.arm) r.t],
    [for (final r in s.arm) r.rx],
    0.03,
    1.6 / Tex.arm.h,
  );
  b.tube(rings, Tex.arm, vs, capStart: true, capEnd: true);
}

/// [shares] (how much each point of each ring, at [ts] down the leg,
/// follows the foot) spread up the shin: from one ring to the next no
/// more than [ankleSpread] of the leg takes to go from the foot to the
/// shin, so a foot bent at the ankle curves the bottom of the shin (and
/// the trousers on it) instead of folding it at one ring, a kink or a
/// spike. Never above [from] (the knee's band); shares only grow.
List<List<double>> ankleBlend(
  List<double> ts,
  List<List<double>> shares, {
  required double from,
}) {
  final out = [
    for (final r in shares) [...r],
  ];
  const slope = 1 / ankleSpread;
  for (var k = 0; k < (out.firstOrNull?.length ?? 0); k++) {
    // Up the leg, then down it.
    for (var i = out.length - 2; i >= 0; i--) {
      if (ts[i] < from) break;
      final least = out[i + 1][k] - (ts[i + 1] - ts[i]).abs() * slope;
      if (out[i][k] < least) out[i][k] = least;
    }
    for (var i = 1; i < out.length; i++) {
      if (ts[i] < from) continue;
      final least = out[i - 1][k] - (ts[i] - ts[i - 1]).abs() * slope;
      if (out[i][k] < least) out[i][k] = least;
    }
  }
  // Clear of the shoe a ring goes with the foot as one: its front and its
  // back by different amounts squeezed it flat.
  for (final (i, r) in out.indexed) {
    if (shares[i].any((v) => v > 0)) continue;
    final mean = r.fold(0.0, (a, v) => a + v) / r.length;
    r.fillRange(0, r.length, mean);
  }
  return out;
}

/// How much of the shin (as a part of it, knee to ankle) the skin takes
/// to go from following the foot to following the shin.
const ankleSpread = 0.45;

/// The skin of a character's left leg: its rings ([rings], at [ts]
/// down the leg) laid round and into the shoe, and how much each point
/// follows the foot instead of the shin ([shares]). What is worn on the
/// shin (socks, greaves) is skinned by it too, so it bends at the
/// ankle just as the leg inside it does.
class LegSkin {
  LegSkin._(this.ts, this.rings, this.inCollar, this.onFoot, this.shares);

  static final _made = Expando<LegSkin>();

  factory LegSkin.of(FacetSpec s) => _made[s] ??= LegSkin._build(s);

  factory LegSkin._build(FacetSpec s) {
    final pts = <List<Vector3>>[];
    final ts = [for (final r in s.leg) r.t];
    for (final r in s.leg) {
      final t = r.t;
      final y = t <= 1
          ? s.legTopY - t * (s.legTopY - s.kneeY)
          : s.kneeY - (t - 1) * (s.kneeY - s.ankleY);
      pts.add(
        ringPoints(
          Vector3(s.legX + s.stance * (t / 2).clamp(0.0, 1.0) + r.x, y, r.z),
          Tex.legSides,
          r.rx,
          r.rz,
          r.rz,
          turn: Tex.legTurn,
        ),
      );
    }
    // Round the shoe and on top of it, not through it (`ankle.dart`).
    final inCollar = <bool>[];
    final onFoot = drapeOverShoe(s, ts, pts, inCollar: inCollar);
    // (The body's own leg bends as one in a collar does however stout it is:
    // one too wide to go into the shoe is no hem lying on it.)
    final follow = [
      for (final (i, r) in onFoot.indexed)
        s.bareShin && ts[i] >= drapeFrom
            ? [for (final p in pts[i]) 1 - collarGiveAt(s, p.y)]
            : r,
    ];
    final bend = ankleBlend(ts, follow, from: 1 + jointBand);
    return LegSkin._(ts, pts, inCollar, onFoot, bend);
  }

  final List<double> ts;
  final List<List<Vector3>> rings;

  /// Whether each ring goes into the shoe's collar.
  final List<bool> inCollar;

  /// How much each point follows the foot for the shoe it is on, and with
  /// that spread up the shin ([ankleBlend]).
  final List<List<double>> onFoot, shares;

  /// Whether it goes down into a shoe's collar (else it stands on a shoe
  /// without one, or on the bare foot, or its hem lies on the shoe).
  bool get inShoe => inCollar[ts.indexOf(ts.reduce(math.max))];

  /// How far down the leg of [s] the rim of its shoe's collar is.
  static double rimOf(FacetSpec s) =>
      2 - (s.shoeH - s.ankleY) / (s.kneeY - s.ankleY);

  /// The place [top] down the leg, where a sock takes the leg's place from
  /// ([SockPart.linesFrom]): the ring there or before it, and how far on
  /// it is to the next.
  (int, double) linedFrom(double top) {
    final (i, on) = _between(top);
    if (on > 0.999) return (i + 1, 0);
    return (i, on < 0.001 ? 0 : on);
  }

  /// How much a point of its skin [t] down the leg, on the side of [p]
  /// (seen from above, round [c]), moves with the foot. (Between two rings
  /// the skin is stretched straight from one to the other, so it goes as
  /// far as they do, by how high over the ankle each stands.)
  double shareAt(double t, Vector3 p, Vector3 c) {
    const n = Tex.legSides;
    var k = math.atan2(p.x - c.x, c.z - p.z) / (2 * math.pi) * n - Tex.legTurn;
    k = (k % n + n) % n;
    final k0 = k.floor() % n, k1 = (k0 + 1) % n, f = k - k.floorToDouble();
    double of(int i) => shares[i][k0] * (1 - f) + shares[i][k1] * f;
    final (i, j) = _between(t);
    if (j <= 0) return of(i);
    final up = 2 - t, a = (1 - j) * (2 - ts[i]), b = j * (2 - ts[i + 1]);
    return up < 0.02
        ? of(i) * (1 - j) + of(i + 1) * j
        : ((of(i) * a + of(i + 1) * b) / up).clamp(0.0, 1.0).toDouble();
  }

  /// [shareAt] all round the leg at [t] down it, on average.
  double meanShareAt(double t) {
    double of(int i) => shares[i].reduce((a, b) => a + b) / shares[i].length;
    final (i, j) = _between(t);
    if (j <= 0) return of(i);
    return of(i) * (1 - j) + of(i + 1) * j;
  }

  /// The corner points of ring [i] in [b] on [side], following the hip,
  /// knee and ankle as the leg does; [on]: that far on to the next ring, on
  /// the skin between them; [out]: that much (metres) off it, for what lies
  /// on the leg.
  List<int> ring(
    FacetBuilder b,
    int i,
    double side, {
    double on = 0,
    double out = 0,
  }) {
    Vector3 middle(List<Vector3> pts) {
      final c = Vector3.zero();
      for (final p in pts) {
        c.add(p / pts.length.toDouble());
      }
      return c;
    }

    if (on > 0) {
      final t = ts[i] * (1 - on) + ts[i + 1] * on;
      final pts = [
        for (final (k, p) in rings[i].indexed)
          p * (1 - on) + rings[i + 1][k] * on,
      ];
      final c = middle(pts);
      return [
        for (final p in pts)
          b.vert(Vector3(p.x * side, p.y, p.z), shinWt(this, t, p, c, side)),
      ];
    }
    var pts = rings[i];
    if (out != 0) {
      final c = middle(pts);
      pts = [
        for (final p in pts)
          p + Vector3(p.x - c.x, 0, p.z - c.z).normalized() * out,
      ];
    }
    return _limbRing(
      b,
      pts,
      ts[i],
      side,
      upper: FJ.upperLegL,
      lower: FJ.lowerLegL,
      parent: FJ.hips,
      parentShare: 0.5,
      next: FJ.footL,
      nextShare: shares[i],
    );
  }

  /// The ring at or before [t], and how far on it is to the next (0..1).
  (int, double) _between(double t) {
    if (t <= ts.first) return (0, 0);
    for (var i = 0; i + 1 < ts.length; i++) {
      final a = ts[i], b = ts[i + 1];
      if (b - a < 1e-9 || t < a || t >= b) continue;
      return (i, (t - a) / (b - a));
    }
    return (ts.length - 1, 0);
  }
}

/// What a point [p] of something worn on the shin follows, at [t] down the
/// leg on the ring round [c] ([p] and [c] the left leg's; [side] -1: for
/// the right): the shin and the foot, just as the leg's own skin there.
Wt shinWt(LegSkin skin, double t, Vector3 p, Vector3 c, double side) {
  final w = Wt(FJ.lowerLegL, FJ.footL, skin.shareAt(t, p, c));
  return side < 0 ? w.mirrored : w;
}

/// A leg. What of it lies on the shoe (trousers that come down over it)
/// goes into [hem] if given, to be drawn over the shoe.
void buildLeg(FacetBuilder b, FacetSpec s, double side, {FacetBuilder? hem}) {
  final skin = LegSkin.of(s);
  final ts = skin.ts;
  final onFoot = skin.onFoot, inCollar = skin.inCollar;
  final vs = [
    for (final r in s.leg) r.v ?? (r.t / 2).clamp(0.0, 1.0).toDouble(),
  ];
  List<int> ring(FacetBuilder to, int i) => skin.ring(to, i, side);
  _hemRows(vs, ts, [for (final r in s.leg) r.rx], 0.03, 1.6 / Tex.leg.h);
  // (Down in the shoe a sock takes its place: it ends where that starts.)
  // (Not a piece worn on its own: whole without the sock.)
  final sock = b.apart ? null : FacetParts.sockOf(s);
  if (sock?.linesFrom?.call(s) case final top?) {
    final (i, on) = skin.linedFrom(top);
    b.tube(
      [
        for (var k = 0; k <= i; k++) ring(b, k),
        if (on > 0) skin.ring(b, i, side, on: on),
      ],
      Tex.leg,
      [...vs.sublist(0, i + 1), if (on > 0) vs[i] * (1 - on) + vs[i + 1] * on],
      capStart: true,
    );
    return;
  }
  // The first ring that lies on the shoe: from the one above it down.
  var from = hem == null
      ? -1
      : [
              for (final (i, f) in onFoot.indexed)
                if (!inCollar[i] && f.any((e) => e > hemOnShoe)) i,
            ].firstOrNull ??
            -1;
  if (from < 2) from = ts.length;
  b.tube(
    [for (var i = 0; i < from; i++) ring(b, i)],
    Tex.leg,
    vs.sublist(0, from),
    capStart: true,
    capEnd: from == ts.length,
  );
  if (from < ts.length) {
    hem!.tube(
      [for (var i = from - 1; i < ts.length; i++) ring(hem, i)],
      Tex.leg,
      vs.sublist(from - 1),
      capEnd: true,
    );
  }
}

/// The middle of what a fist on [side] is closed round (bind pose): the
/// grip runs front to back through here.
Vector3 fistGrip(FacetSpec s, double side) {
  final th = s.handW * 0.24;
  return Vector3(
    side * (s.shoulderX - th),
    s.shoulderY - s.upperArm - s.foreArm - s.handLen * 0.56,
    0.003,
  );
}

/// The hand's ring at the wrist: half with the hand, half with the fore
/// arm ([buildHand]).
const wristShare = Wt(FJ.handL, FJ.lowerArmL, 0.5);

/// A hand: palm and fingers in one tapered block, a mitt, with no thumb
/// of its own (one that turned the wrong way in a move made the arm look
/// broken). [HandShape.open] and [HandShape.fist] are built here: a fist
/// is the same block closed round [fistGrip], shorter and deeper, the
/// fingers curled to the palm side. [HandShape.cup] is [buildCupHand]; the
/// others are in hand_set.dart.
void buildHand(
  FacetBuilder b,
  FacetSpec s,
  double side, {
  HandShape shape = HandShape.open,
}) {
  switch (shape) {
    case HandShape.open || HandShape.fist:
      break;
    case HandShape.cup:
      return buildCupHand(b, s, side);
    case HandShape.relaxed:
      return buildRelaxedHand(b, s, side);
    case HandShape.flat:
      return buildFlatHand(b, s, side);
    case HandShape.grip:
      return buildGripHand(b, s, side);
    case HandShape.pinch:
      return buildPinchHand(b, s, side);
    case HandShape.grab:
      return buildGrabHand(b, s, side);
    case HandShape.clasped:
      return buildClaspedHand(b, s, side);
    case HandShape.chop:
      return buildChopHand(b, s, side);
    case HandShape.point:
      return buildPointHand(b, s, side);
    case HandShape.peace:
      return buildPeaceHand(b, s, side);
    case HandShape.fingerGun:
      return buildFingerGunHand(b, s, side);
    case HandShape.thumbsUp:
      return buildThumbsUpHand(b, s, side);
    case HandShape.trigger:
      return buildTriggerHand(b, s, side);
    case HandShape.middle:
      return buildMiddleHand(b, s, side);
  }
  final fist = shape == HandShape.fist;
  final wrist = Vector3(s.shoulderX, s.shoulderY - s.upperArm - s.foreArm, 0);
  final len = s.handLen, hw = s.handW / 2, th = s.handW * 0.24;
  const w = Wt(FJ.handL);
  // Levels down the hand: (drop, half width, half thickness, curl inward).
  final levels = fist
      ? [
          (0.0, hw * 0.62, th * 0.9, 0.0),
          (0.28, hw * 1.05, th * 1.25, -th * 0.3),
          (0.76, hw * 1.08, th * 2.0, -th),
          (0.86, hw * 0.9, th * 1.6, -th),
        ]
      : [
          (0.0, hw * 0.62, th * 0.9, 0.0),
          (0.5, hw * 1.08, th * 1.05, 0.004),
          (0.82, hw * 1.0, th * 0.9, -0.004),
          (1.0, hw * 0.72, th * 0.6, -0.016),
        ];
  final rings = <List<int>>[];
  for (final (drop, half, thick, curl) in levels) {
    final c = wrist + Vector3(curl, -drop * len, 0.006 * drop);
    rings.add(
      _ring(
        b,
        [
          Vector3(c.x - thick, c.y, c.z - half),
          Vector3(c.x + thick, c.y, c.z - half),
          Vector3(c.x + thick, c.y, c.z + half),
          Vector3(c.x - thick, c.y, c.z + half),
        ],
        // (The ring at the wrist goes half way with the fore arm: a bent
        // wrist then curves there, where the whole mitt used to pivot on
        // the arm's flat end and showed it, a broken, flattened wrist.)
        drop == 0 ? wristShare : w,
        side: side,
      ),
    );
  }
  // Seen from the back of the hand: across is front to back. The side
  // to the body (each ring's last edge) is the palm, with its own
  // picture.
  (double, double) tx(int i, {bool palm = false}) {
    final p = b.pos(i);
    return (palm ? Tex.palm : Tex.hand).at(
      ((p.z + hw * 1.3) / (hw * 2.6)).clamp(0.0, 1.0).toDouble(),
      ((wrist.y - p.y) / len).clamp(0.0, 1.0).toDouble(),
    );
  }

  final centre = Vector3(wrist.x * side, wrist.y - len / 2, 0);
  for (var j = 0; j + 1 < rings.length; j++) {
    for (var k = 0; k < 4; k++) {
      final q = [
        rings[j][k],
        rings[j][(k + 1) % 4],
        rings[j + 1][(k + 1) % 4],
        rings[j + 1][k],
      ];
      b.polyFacing(q, [for (final i in q) tx(i, palm: k == 3)], centre);
    }
  }
  b.polyFacing(rings.last, [for (final i in rings.last) tx(i)], centre);
}

/// The cup hand's levels (its half thickness there, how far that ring is
/// turned toward the palm) and their centres, from the wrist: +x the back
/// of the hand, -x the palm, for a hand [len] long and [handW] wide.
({List<(double, double, double)> levels, List<double> turn, List<Vector3> at})
_cupBones(double len, double handW) {
  final hw = handW / 2, th = handW * 0.24;
  const deg = math.pi / 180;
  // The open mitt's levels: (drop, half width, half thickness), and how
  // far each section is turned toward the palm.
  final levels = [
    (0.0, hw * 0.62, th * 0.9),
    (0.5, hw * 1.08, th * 1.05),
    (0.82, hw * 1.0, th * 0.9),
    (1.0, hw * 0.72, th * 0.6),
  ];
  const lean = -_cupLean * deg,
      knuckle = _cupKnuckle * deg,
      tips = _cupTips * deg;
  // Each section's turn: the wrist square to the arm, then half way
  // round each bend.
  const turn = [0.0, (lean + knuckle) / 2, (knuckle + tips) / 2, tips];
  // Each stretch's direction (the wrist to the knuckles, the knuckles to
  // the middle joint, on to the tips): down, turned toward the palm (-x).
  final at = <Vector3>[Vector3.zero()];
  for (final (j, a) in [lean, knuckle, tips].indexed) {
    final stretch = (levels[j + 1].$1 - levels[j].$1) * len;
    at.add(at.last + Vector3(-math.sin(a), -math.cos(a), 0) * stretch);
  }
  return (levels: levels, turn: turn, at: at);
}

/// The inside of the cup hand's C, for a hand [len] long and [handW] wide:
/// the faces of its palm, its fingers and its tips, each as (nx, ny, c)
/// about the point [fistGrip] is at on the right hand (+x out of the
/// palm, +y up to the wrist): what is in the C, touching none of them,
/// has nx * x + ny * y >= c for all three.
List<(double, double, double)> cupInside(double len, double handW) {
  final b = _cupBones(len, handW);
  final th = handW * 0.24;
  // (each ring's palm corner, the right hand's palm toward +x)
  final inner = [
    for (final (j, (_, _, thick)) in b.levels.indexed)
      (
        -(b.at[j].x - math.cos(b.turn[j]) * thick) - th,
        b.at[j].y + math.sin(b.turn[j]) * thick + 0.56 * len,
      ),
  ];
  return [
    for (var j = 0; j + 1 < inner.length; j++)
      () {
        final (x0, y0) = inner[j];
        final (x1, y1) = inner[j + 1];
        final l = math.sqrt((x1 - x0) * (x1 - x0) + (y1 - y0) * (y1 - y0));
        // (down the palm and round to the tips the C is on the left)
        final nx = -(y1 - y0) / l, ny = (x1 - x0) / l;
        return (nx, ny, nx * x0 + ny * y0);
      }(),
  ];
}

/// The skin points of the cup hand of [s] on [side] (1 left, -1 right),
/// from the hand's joint.
List<Vector3> cupHandSkin(FacetSpec s, double side) {
  final b = FacetBuilder(1);
  buildCupHand(b, s, side);
  final wrist = facetBindJoints(s)[side > 0 ? 'handL' : 'handR']!;
  return [for (final p in b.points) p - wrist];
}

/// The cupped hand ([HandShape.cup]): [buildHand]'s open mitt, its
/// levels, sizes, picture and weights unchanged, with the palm leaning
/// back off [fistGrip] and the finger block bent toward the palm at the
/// knuckle line, then again at the middle joint, curling under the grip.
/// The finger tips stop short of the palm, leaving a C-shaped opening on
/// the palm side, so what is held shows.
void buildCupHand(FacetBuilder b, FacetSpec s, double side) {
  final wrist = Vector3(s.shoulderX, s.shoulderY - s.upperArm - s.foreArm, 0);
  final len = s.handLen, hw = s.handW / 2;
  const w = Wt(FJ.handL);
  Vector3 out(double a) => Vector3(math.cos(a), -math.sin(a), 0);
  final (:levels, :turn, :at) = _cupBones(len, s.handW);
  final centres = [for (final p in at) wrist + p];
  final rings = <List<int>>[];
  final along = <int, double>{};
  for (final (j, (drop, half, thick)) in levels.indexed) {
    final c = centres[j], o = out(turn[j]) * thick;
    final idx = _ring(
      b,
      [
        c - o + Vector3(0, 0, -half),
        c + o + Vector3(0, 0, -half),
        c + o + Vector3(0, 0, half),
        c - o + Vector3(0, 0, half),
      ],
      drop == 0 ? wristShare : w,
      side: side,
    );
    for (final i in idx) {
      along[i] = drop;
    }
    rings.add(idx);
  }
  // The open mitt's picture: across is front to back, down the hand by
  // level; the side to the body (each ring's last edge) is the palm.
  (double, double) tx(int i, {bool palm = false}) {
    final p = b.pos(i);
    return (palm ? Tex.palm : Tex.hand).at(
      ((p.z + hw * 1.3) / (hw * 2.6)).clamp(0.0, 1.0).toDouble(),
      along[i]!,
    );
  }

  Vector3 mirror(Vector3 p) => Vector3(p.x * side, p.y, p.z);
  for (var j = 0; j + 1 < rings.length; j++) {
    final inside = mirror((centres[j] + centres[j + 1]) * 0.5);
    for (var k = 0; k < 4; k++) {
      final q = [
        rings[j][k],
        rings[j][(k + 1) % 4],
        rings[j + 1][(k + 1) % 4],
        rings[j + 1][k],
      ];
      b.polyFacing(q, [for (final i in q) tx(i, palm: k == 3)], inside);
    }
  }
  b.polyFacing(rings.last, [
    for (final i in rings.last) tx(i),
  ], mirror(centres[centres.length - 2]));
}

const double _cupLean = 18, _cupKnuckle = 40, _cupTips = 110;

/// A chunky shoe: a thick sole, a blunt toe box and a collar round the
/// ankle.
void buildShoe(FacetBuilder b, FacetSpec s, double side) {
  final from = b.vertCount;
  buildShoeShape(b, s, side);
  // The collar gives with the shin (a foot bent at the ankle does not
  // drive its stiff rim through the leg or the trousers): round the
  // ankle, from the joint's height up, it goes more and more with the leg.
  // (All of the collar that is built round a stout leg, the same as that
  // leg: its sides, further out than the foot's, lagged behind it. A leg
  // is stout from about a child's on; a grown one's needs none of this.)
  double offOf(Vector3 p) {
    final dx = p.x * side - s.footX;
    return math.sqrt(dx * dx + p.z * p.z);
  }

  final shin = s.kneeY - s.ankleY;
  final stout = legRoundAt(s, s.ankleY + 0.4 * shin) > 0.18 * shin;
  var wide = 0.0;
  if (s.bareShin && stout) {
    for (var i = from; i < b.vertCount; i++) {
      final p = b.pos(i);
      if (p.y > (s.ankleY + s.shoeH) / 2) wide = math.max(wide, offOf(p));
    }
    wide = math.min(wide, legRoundAt(s, s.shoeH) * 1.8);
  }
  final reach = math.max(s.footW * 0.75, wide / 0.6);
  // (Round the body's own leg just as much as that leg does at each height,
  // its bend spread up the shin and all: `ankleBlend`.)
  final skin = s.bareShin ? LegSkin.of(s) : null;
  double give(double y) {
    if (skin == null || y <= s.ankleY) return collarGiveAt(s, y);
    return 1 - skin.meanShareAt(2 - (y - s.ankleY) / (s.kneeY - s.ankleY));
  }

  for (var i = from; i < b.vertCount; i++) {
    final p = b.pos(i);
    final near = (1.6 - offOf(p) / reach).clamp(0.0, 1.0);
    final share = give(p.y) * near;
    if (share < 0.02) continue;
    final w = Wt(FJ.footL, FJ.lowerLegL, share);
    b.setWeight(i, side < 0 ? w.mirrored : w);
  }
}

/// [buildShoe]'s shape alone, all of it on the foot (what the leg is laid
/// round and into: `ShoeForm`).
void buildShoeShape(FacetBuilder b, FacetSpec s, double side) {
  final own = FacetParts.shoeOf(s)?.build;
  if (own != null) return own(b, s, side);
  final len = s.footLen, hw = s.footW / 2;
  final heelZ = -len * 0.3, toeZ = len * 0.7;
  final blunt = s.shoes == ShoeStyle.platform ? 0.62 : 0.72;
  // Outline from above: heel, round by the outside to the toe and back.
  List<Vector3> outline(double k, List<double> ys, {double toeBack = 0}) {
    final tz = toeZ - toeBack;
    final pts = [
      (0.0, heelZ * (0.92 + 0.08 * k)),
      (hw * 0.82 * k, heelZ * 0.8),
      (hw * 1.0 * k, len * 0.22),
      (hw * blunt * k, tz * 0.94),
      (0.0, tz),
      (-hw * blunt * k, tz * 0.94),
      (-hw * 0.92 * k, len * 0.22),
      (-hw * 0.78 * k, heelZ * 0.8),
    ];
    return [
      for (var i = 0; i < 8; i++)
        Vector3(s.footX + pts[i].$1, ys[i], pts[i].$2),
    ];
  }

  final sole = s.soleH, top = s.shoeH;
  final toeH =
      sole + (top - sole) * (s.shoes == ShoeStyle.highTop ? 0.4 : 0.46);
  final midH = sole + (top - sole) * 0.62;
  final heelH = sole + (top - sole) * 0.7;
  const w = Wt(FJ.footL);
  final r0 = _ring(b, outline(0.94, List.filled(8, 0.0)), w, side: side);
  final r1 = _ring(b, outline(1, List.filled(8, sole)), w, side: side);
  final r2 = _ring(
    b,
    outline(0.86, [
      heelH,
      heelH,
      midH,
      toeH,
      toeH * 0.96,
      toeH,
      midH,
      heelH,
    ], toeBack: len * 0.05),
    w,
    side: side,
  );
  // The collar: round the ankle, the tongue a little higher at the front.
  final cr = hw * (s.shoes == ShoeStyle.skate ? 0.86 : 0.74);
  final collar = <Vector3>[
    for (var i = 0; i < 8; i++)
      () {
        final a = 2 * math.pi * i / 8;
        final front = -math.cos(a);
        return Vector3(
          s.footX + math.sin(a) * cr,
          top + (front > 0 ? front * (top - sole) * 0.16 : 0),
          -0.005 - math.cos(a) * cr * (front > 0 ? 1.25 : 1.05),
        );
      }(),
  ];
  final r3 = _ring(b, collar, w, side: side);
  (double, double) tx(int i) {
    final p = b.pos(i);
    return Tex.shoe.at(
      ((p.z - heelZ) / len).clamp(0.0, 1.0).toDouble(),
      (1 - p.y / (top * 1.18)).clamp(0.0, 1.0).toDouble(),
    );
  }

  final centre = Vector3(s.footX * side, sole + 0.01, len * 0.2);
  final rings = [r0, r1, r2, r3];
  for (var j = 0; j + 1 < rings.length; j++) {
    for (var k = 0; k < 8; k++) {
      final q = [
        rings[j][k],
        rings[j][(k + 1) % 8],
        rings[j + 1][(k + 1) % 8],
        rings[j + 1][k],
      ];
      b.polyFacing(q, [for (final i in q) tx(i)], centre);
    }
  }
  b.polyFacing(r0, [for (final i in r0) tx(i)], centre);
  // Inside the collar: dark.
  b.polyFacing(r3, [for (final _ in r3) Tex.shoe.at(0.02, 0.02)], centre);
}

/// The base head's rings, in head heights: (y, side x, side z, front z,
/// cheek x, cheek z, back-side x, back-side z, back z).
const _headRings = [
  (0.0, 0.07, 0.2, 0.3, 0.065, 0.28, 0.05, 0.15, 0.13),
  (0.14, 0.345, 0.02, 0.4, 0.27, 0.325, 0.26, -0.22, -0.26),
  (0.3, 0.445, 0.0, 0.432, 0.33, 0.34, 0.33, -0.33, -0.43),
  (0.5, 0.455, -0.02, 0.378, 0.33, 0.31, 0.34, -0.37, -0.5),
  (0.72, 0.44, -0.03, 0.4, 0.31, 0.3, 0.32, -0.37, -0.49),
  (0.92, 0.28, -0.03, 0.22, 0.2, 0.15, 0.2, -0.25, -0.32),
];

/// Where the ear picture is on the face page (a corner the face never
/// reaches).
const earTex = TexRect(5, 0, 6, 7);

/// The head's outline at height [y] (head heights): half width, front and
/// back depth, in metres.
(double w, double front, double back) headOutline(FacetSpec s, double y) {
  final h = s.head;
  var i = 0;
  while (i + 2 < _headRings.length && y > _headRings[i + 1].$1) {
    i++;
  }
  final a = _headRings[i], c = _headRings[i + 1];
  final t = ((y - a.$1) / (c.$1 - a.$1)).clamp(0.0, 1.0);
  double l(double p, double q) => p + (q - p) * t;
  return (
    l(a.$2, c.$2) * h.width * h.height,
    l(a.$4, c.$4) * h.height + s.headZ,
    -l(a.$9, c.$9) * h.height - s.headZ,
  );
}

/// Where the front of the face of [s] is, [x] metres from its middle at
/// height [y] (head heights above the chin): the head's own facets (its
/// jaw and chin widths too; not the nose), in metres. Beyond the side of
/// the head: the side's depth.
double faceSurface(FacetSpec s, double x, double y) {
  final h = s.head, hh = h.height;
  var i = 0;
  while (i + 2 < _headRings.length && y > _headRings[i + 1].$1) {
    i++;
  }
  final a = _headRings[i], c = _headRings[i + 1];
  final t = ((y - a.$1) / (c.$1 - a.$1)).clamp(0.0, 1.0);
  double kx(int ring) =>
      h.width * (ring == 0 ? h.chin : (ring == 1 ? h.jaw : 1));
  double l(double p, double q) => p + (q - p) * t;
  final front = l(a.$4, c.$4) * hh;
  final cheekX = l(a.$5 * kx(i), c.$5 * kx(i + 1)) * hh;
  final cheekZ = l(a.$6, c.$6) * hh;
  final sideX = l(a.$2 * kx(i), c.$2 * kx(i + 1)) * hh;
  final sideZ = l(a.$3, c.$3) * hh;
  final ax = x.abs();
  final double z;
  if (ax <= cheekX) {
    z = front + (cheekZ - front) * (cheekX < 1e-9 ? 0 : ax / cheekX);
  } else if (ax < sideX) {
    z = cheekZ + (sideZ - cheekZ) * (ax - cheekX) / (sideX - cheekX);
  } else {
    z = sideZ;
  }
  return z + s.headZ;
}

/// The head's own section at height [y] (head heights above the chin):
/// the eight corners of its facets there, (x, z) in metres. Above the
/// top ring it closes in to the crown's point.
List<(double, double)> headSection(FacetSpec s, double y) {
  final h = s.head, hh = h.height;
  double kx(int ring) =>
      h.width * (ring == 0 ? h.chin : (ring == 1 ? h.jaw : 1));
  List<(double, double)> ring(int i) {
    final r = _headRings[i], k = kx(i) * hh;
    return [
      (0, r.$9 * hh),
      (r.$7 * k, r.$8 * hh),
      (r.$2 * k, r.$3 * hh),
      (r.$5 * k, r.$6 * hh),
      (0, r.$4 * hh),
      (-r.$5 * k, r.$6 * hh),
      (-r.$2 * k, r.$3 * hh),
      (-r.$7 * k, r.$8 * hh),
    ];
  }

  List<(double, double)> mix(
    List<(double, double)> a,
    List<(double, double)> c,
    double t,
  ) => [
    for (var k = 0; k < 8; k++)
      (
        a[k].$1 + (c[k].$1 - a[k].$1) * t,
        a[k].$2 + (c[k].$2 - a[k].$2) * t + s.headZ,
      ),
  ];

  final last = _headRings.length - 1;
  if (y >= _headRings[last].$1) {
    // (The crown: the top ring closing in to the point over it.)
    final t = ((y - _headRings[last].$1) / (1 - _headRings[last].$1)).clamp(
      0.0,
      1.0,
    );
    return mix(ring(last), [for (var k = 0; k < 8; k++) (0, -0.04 * hh)], t);
  }
  var i = 0;
  while (i + 2 < _headRings.length && y > _headRings[i + 1].$1) {
    i++;
  }
  final a = _headRings[i], c = _headRings[i + 1];
  final t = ((y - a.$1) / (c.$1 - a.$1)).clamp(0.0, 1.0);
  return mix(ring(i), ring(i + 1), t);
}

/// Where the head's own facets are at height [y] (head heights), going
/// out from the middle of its section there toward the point ([px],
/// [pz]) (metres): the middle and the point on the surface, (x, z).
((double, double), (double, double)) headSurfaceToward(
  FacetSpec s,
  double y,
  double px,
  double pz,
) {
  final pts = headSection(s, y);
  var cx = 0.0, cz = 0.0;
  for (final (x, z) in pts) {
    cx += x / pts.length;
    cz += z / pts.length;
  }
  final dx = px - cx, dz = pz - cz;
  final len = math.sqrt(dx * dx + dz * dz);
  if (len < 1e-9) return ((cx, cz), (cx, cz));
  final ux = dx / len, uz = dz / len;
  var best = 0.0;
  for (var k = 0; k < pts.length; k++) {
    final (ax, az) = pts[k];
    final (bx, bz) = pts[(k + 1) % pts.length];
    // c + u t = a + (b - a) w
    final ex = bx - ax, ez = bz - az;
    final det = ux * -ez - uz * -ex;
    if (det.abs() < 1e-12) continue;
    final rx = ax - cx, rz = az - cz;
    final t = (rx * -ez - rz * -ex) / det;
    final w = (ux * rz - uz * rx) / det;
    if (w >= -1e-9 && w <= 1 + 1e-9 && t > best) best = t;
  }
  return ((cx, cz), (cx + ux * best, cz + uz * best));
}

/// The face's corners at height [y] (head heights): how far from the
/// middle its cheek facet ends, and where the side of the head is.
(double cheek, double side) faceCorners(FacetSpec s, double y) {
  final h = s.head, hh = h.height;
  var i = 0;
  while (i + 2 < _headRings.length && y > _headRings[i + 1].$1) {
    i++;
  }
  final a = _headRings[i], c = _headRings[i + 1];
  final t = ((y - a.$1) / (c.$1 - a.$1)).clamp(0.0, 1.0);
  double kx(int ring) =>
      h.width * (ring == 0 ? h.chin : (ring == 1 ? h.jaw : 1));
  return (
    (a.$5 * kx(i) + (c.$5 * kx(i + 1) - a.$5 * kx(i)) * t) * hh,
    (a.$2 * kx(i) + (c.$2 * kx(i + 1) - a.$2 * kx(i)) * t) * hh,
  );
}

/// The head: a faceted mask with a pointed chin, wide cheeks and a hint of
/// a nose; its front takes the face picture flat on (like PS1 faces), the
/// rest a strip of skin and hair colours by height.
/// With [skull] (and [FacetHead.sidePaint]) the sides and back go into it,
/// textured from the body page's side picture ([Tex.side]).
void buildHead(FacetBuilder b, FacetSpec s, [FacetBuilder? skull]) {
  final sides = s.head.sidePaint ? skull : null;
  final h = s.head, hh = h.height;
  final o = Vector3(0, s.chinY, s.headZ);
  const w = Wt(FJ.head);
  final rings = <List<int>>[];
  for (final (i, r) in _headRings.indexed) {
    final kx = h.width * (i == 0 ? h.chin : (i == 1 ? h.jaw : 1));
    Vector3 p(double x, double z) =>
        o + Vector3(x * kx * hh, r.$1 * hh, z * hh);
    final pts = [
      p(0, r.$9),
      p(r.$7, r.$8),
      p(r.$2, r.$3),
      p(r.$5, r.$6),
      p(0, r.$4),
      p(-r.$5, r.$6),
      p(-r.$2, r.$3),
      p(-r.$7, r.$8),
    ];
    // (The same points, numbered the same, in both pieces.)
    rings.add([
      for (final q in pts)
        () {
          sides?.vert(q, w);
          return b.vert(q, w);
        }(),
    ]);
  }
  final top = o + Vector3(0, hh, -0.04 * hh);
  sides?.vert(top, w);
  final topPoint = b.vert(top, w);
  final centre = o + Vector3(0, hh * 0.5, -0.03 * hh);
  const page = Tex.facePage;
  (double, double) front(int i) {
    final p = b.pos(i) - o;
    return (
      (page / 2 + p.x / hh * page).clamp(4.5, page - 0.5).toDouble(),
      (page - p.y / hh * page).clamp(0.5, page - 0.5).toDouble(),
    );
  }

  // Two thin strips at the picture's left edge colour everything that is
  // not the face: hair-and-nape by height, and plain skin (the jaw).
  (double, double) strip(int i, double column) {
    final p = b.pos(i) - o;
    return (column, (page - p.y / hh * page).clamp(0.5, page - 0.5).toDouble());
  }

  (double, double) sideTex(int i) {
    final p = b.pos(i) - o;
    return Tex.side.at(
      ((Tex.sideFront - p.z / hh) / (Tex.sideFront - Tex.sideBack))
          .clamp(0.0, 1.0)
          .toDouble(),
      (1 - p.y / hh).clamp(0.0, 1.0).toDouble(),
    );
  }

  Vector3 soft(int i) {
    final n = (b.pos(i) - centre).normalized() * 0.55 + Vector3(0, 0.25, 0.9);
    return n.normalized();
  }

  void face(List<int> q) {
    // Which way the polygon looks decides its picture.
    final c = Vector3.zero();
    for (final i in q) {
      c.add(b.pos(i));
    }
    c.scale(1 / q.length);
    final a = b.pos(q[0]), d = b.pos(q[1]), e = b.pos(q[2]);
    var n = (d - a).cross(e - a);
    if (n.dot(c - centre) < 0) n = -n;
    n.normalize();
    final low = (c.y - o.y) < 0.3 * hh;
    if (n.z > 0.25) {
      b.polyFacing(
        q,
        [for (final i in q) front(i)],
        centre,
        n: [for (final i in q) soft(i)],
      );
    } else {
      // The jaw is skin, lit as softly as the face; the rest is hair.
      final jaw = low && n.z > -0.1;
      if (!jaw && sides != null) {
        sides.polyFacing(q, [for (final i in q) sideTex(i)], centre);
        return;
      }
      b.polyFacing(
        q,
        [for (final i in q) strip(i, jaw ? 2.3 : 0.7)],
        centre,
        n: jaw ? [for (final i in q) soft(i)] : null,
      );
    }
  }

  for (var j = 0; j + 1 < rings.length; j++) {
    for (var k = 0; k < 8; k++) {
      face([
        rings[j][k],
        rings[j][(k + 1) % 8],
        rings[j + 1][(k + 1) % 8],
        rings[j + 1][k],
      ]);
    }
  }
  for (var k = 0; k < 8; k++) {
    face([rings.last[k], rings.last[(k + 1) % 8], topPoint]);
  }
  // The nose: a small wedge standing off the face where it is painted,
  // so the profile has one (its sides take the face picture too).
  {
    final tipY = h.noseY, k = h.nose;
    // (A small nose stays as softly lit as the face round it.)
    final sharp = ((k - 0.7) * 1.2).clamp(0.0, 0.6);
    double surf(double y) => headOutline(s, y).$2 - s.headZ;
    Vector3 p(double x, double y, double z) => o + Vector3(x * hh, y * hh, z);
    final tip = b.vert(p(0, tipY, surf(tipY) + 0.052 * k * hh), w),
        bridge = b.vert(
          p(0, tipY + 0.13 * k, surf(tipY + 0.13 * k) - 0.004 * hh),
          w,
        ),
        base = b.vert(
          p(0, tipY - 0.045 * k, surf(tipY - 0.045 * k) - 0.002 * hh),
          w,
        );
    final wing = [
      for (final side in [1.0, -1.0])
        b.vert(
          p(
            side * 0.05 * k * h.noseW,
            tipY - 0.022 * k,
            surf(tipY) - 0.012 * hh,
          ),
          w,
        ),
    ];
    for (final q in [
      [bridge, wing[0], tip],
      [bridge, tip, wing[1]],
      [wing[0], base, tip],
      [base, wing[1], tip],
    ]) {
      final flat = (b.pos(q[1]) - b.pos(q[0])).cross(b.pos(q[2]) - b.pos(q[0]))
        ..normalize();
      final out = flat.z < 0 ? -flat : flat;
      b.polyFacing(
        q,
        [for (final i in q) front(i)],
        centre,
        n: [for (final i in q) (soft(i) + out * sharp).normalized()],
      );
    }
  }
  if (h.ears) {
    // Ears: a flap each side at eye height, swept back; its front takes
    // the ear picture, its back plain skin.
    for (final side in [1.0, -1.0]) {
      final x = headOutline(s, 0.46).$1 / hh;
      Vector3 p(double dx, double y, double z) =>
          o + Vector3(side * (x + dx) * hh, y * hh, z * hh);
      final k = h.earSize;
      const y = 0.44;
      // (Its front edge kept well inside the side of the head and its
      // back edge out of it, whatever the head's shape: the flap comes
      // out of the head once, its root never showing in front of the
      // cheek, its back never cutting into the skull.)
      Vector3 off(Vector3 q, double lo, double hi) {
        final ((cx, cz), (sx, sz)) = headSurfaceToward(
          s,
          (q.y - s.chinY) / hh,
          q.x,
          q.z,
        );
        final dx = q.x - cx, dz = q.z - cz;
        final d = math.sqrt(dx * dx + dz * dz);
        if (d < 1e-9) return q;
        final r = math.sqrt((sx - cx) * (sx - cx) + (sz - cz) * (sz - cz));
        final want = d.clamp(r + lo * hh, r + hi * hh);
        return Vector3(cx + dx * want / d, q.y, cz + dz * want / d);
      }

      final ft = b.vert(off(p(-0.03, y + 0.1 * k, 0.03), -1, -0.012), w),
          fb = b.vert(off(p(-0.04, y - 0.1 * k, 0.04), -1, -0.012), w),
          bb = b.vert(off(p(0.025 * k, y - 0.08 * k, -0.08 * k), 0.015, 1), w),
          bt = b.vert(off(p(0.05 * k, y + 0.11 * k, -0.11 * k), 0.015, 1), w);
      final q = [ft, fb, bb, bt];
      final behind = o + Vector3(0, 0.47 * hh, -0.6 * hh);
      b.polyFacing(q, [
        earTex.at(0, 0),
        earTex.at(0, 1),
        earTex.at(1, 1),
        earTex.at(1, 0),
      ], behind);
      b.polyFacing(q, [
        for (final i in q) strip(i, 3.2),
      ], o + Vector3(side * hh, 0.47 * hh, 0.6 * hh));
    }
  }
  b.polyFacing(rings.first, [
    for (final i in rings.first) strip(i, 2.3),
  ], centre);
}
