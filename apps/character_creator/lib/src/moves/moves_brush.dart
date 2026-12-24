// Paintbrush moves: what a character does with a paintbrush in its right
// fist (character_kit's weapons_brush.dart). Each plays once, from the
// battle stance and back to it.
//
// A brush held in one hand (a hand brush, a sword-length brush):
//   brushStroke      a stroke across a wall, right to left at eye level,
//                    the head's flat to the wall
//   brushStrokeDown  a stroke down a wall, the fore arm level
//   brushDab         three dabs on a wall
//   brushFlick       the brush drawn back over the shoulder and whipped
//                    forward: the paint flies off it (a splatter)
// A staff brush (two hands: the left on its second grip, `grip_second`):
//   brushStaffStroke a stroke across a wall, the staff held like a spear
//   brushStaffDab    two thrusts at a wall, a dab each
//   brushStaffSwing  drawn up across the body, its head high on the
//                    left, then cut down across the front: a long stroke
//                    in the air, a blow
//   brushStaffSlam   stood up high before the left shoulder, its head
//                    brought down on the ground ahead: a splatter there,
//                    a blow
// (A staff's poses are set by where both hands can hold it, from each
// shoulder, so every size of figure reaches its two grips; the end of
// the handle behind the right fist is carried round the leg.)
//
// The keys here are the body (legs, back, head; the arms only about
// where they will be). The brush itself is put where each move wants it,
// key by key, on the figure the clip is built for and for the brush it
// holds ([brushHolds]; hand_place.dart solves the arms): its grip and
// the way it points, so its paint tip (`paint_tip`) runs straight along
// the wall through a stroke and meets it at a dab, on a kid as on an
// adult, with a hand brush as with the longest.
//
// What each paints, and when ([brushPaint]), is written into its clip's
// extras with where the tip really was (brush_clips.dart, EXPORTS.md).
import 'dart:math' as math;

import 'package:character_kit/facet.dart'
    show BrushInfo, BrushSize, brushOfMesh, swordSeat;
import 'package:engine3d/engine3d.dart';

import 'moves.dart';
import 'moves_jrpg.dart' show readyStance, stanceFeet;
import 'moves_more.dart' show mixPose;

/// Keys a second in a brush move (as a .glb clip is baked: every baked
/// key is one of the move's own, so the tip is where it was solved).
const brushFps = 30;

// ---------------------------------------------------------- the brush

/// The brush in a figure's right fist, as the moves see it, at the
/// figure's own size (metres).
class HeldBrush {
  const HeldBrush({
    required this.grip,
    required this.seat,
    required this.tip,
    required this.end,
    required this.second,
    required this.width,
    required this.radius,
    required this.info,
  });

  /// The middle of the fist, in the hand joint's frame.
  final Vector3 grip;

  /// How the brush is turned in the fist (its +z along the bristles).
  final Quaternion seat;

  /// The bristles' tip from the grip, in the brush's own axes.
  final Vector3 tip;

  /// How far the handle runs back from the grip (along -z).
  final double end;

  /// Where the second hand goes, along +z from the grip (none: a brush
  /// for one hand).
  final double? second;

  /// The head at its widest (across a stroke), and the handle's radius.
  final double width, radius;

  /// The brush's own data (none: not a brush, or an empty hand).
  final BrushInfo? info;

  bool get staff => second != null;

  /// The tip's distance from the grip.
  double get length => tip.length;
}

/// What the right hand joint [hand] holds (a weapon's node on it, as
/// `attachWeapon` and glb_moves.dart's facetRig put it), for a figure
/// [size] times Juno's. An empty hand: a sword-length brush as it would
/// be held, so the move still plays. A sword: its own length.
HeldBrush heldBrush(Node hand, double size) {
  for (final n in hand.children) {
    final mesh = n.mesh;
    if (mesh == null || n.skin != null || !n.name.startsWith('weapon')) {
      continue;
    }
    final k = n.scale.x;
    final info = brushOfMesh(mesh);
    if (info != null) {
      return HeldBrush(
        grip: n.position.clone(),
        seat: n.rotation.clone(),
        tip: info.tip * k,
        end: -info.handleEnd * k,
        second: info.secondGrip == null ? null : info.secondGrip! * k,
        width: info.headWidth * k,
        radius: info.gripRadius * k,
        info: info,
      );
    }
    var far = 0.0, back = 0.0;
    final p = mesh.positions;
    for (var i = 2; i < p.length; i += 3) {
      far = math.max(far, p[i]);
      back = math.min(back, p[i]);
    }
    return HeldBrush(
      grip: n.position.clone(),
      seat: n.rotation.clone(),
      tip: Vector3(0, 0, far * k),
      end: -back * k,
      second: null,
      width: 0.06 * k,
      radius: 0.014 * k,
      info: null,
    );
  }
  final k = size.clamp(0.7, 1.2);
  return HeldBrush(
    grip: Vector3(0.025 * size, -0.09 * size, 0.003),
    seat: Quaternion.axisAngle(Vector3(1, 0, 0), swordSeat),
    tip: Vector3(0, 0, 0.55 * k),
    end: 0.06 * k,
    second: null,
    width: 0.06 * k,
    radius: 0.013 * k,
    info: null,
  );
}

/// The figure a brush move is solved on, at one of its keys.
class BrushFigure {
  BrushFigure({
    required this.reach,
    required this.size,
    required this.restR,
    required this.restL,
    required this.brush,
  }) : nowR = restR,
       nowL = restL,
       hipR = Vector3.zero(),
       keyGrip = Vector3.zero(),
       keyAxis = Vector3(0, 0, 1);

  /// Shoulder to wrist, and the figure's size (1: Juno's).
  final double reach, size;

  /// The shoulders as it stands at rest (its own axes: +x its left, +y
  /// up, +z ahead; metres), and at this key, the body as keyed.
  final Vector3 restR, restL;
  Vector3 nowR, nowL;
  final HeldBrush brush;

  /// The top of the right leg at this key.
  Vector3 hipR;

  /// The brush as the arm's own keys carry it at this key (the stance a
  /// move starts from and ends in): its grip and the way it points.
  Vector3 keyGrip, keyAxis;

  /// Half the shoulders' width, in reaches.
  double get hx => restL.x / reach;

  /// The tip's distance from the grip.
  double get length => brush.length;

  /// A point by the figure at rest: [x] from its middle, [y] from its
  /// shoulders' height, [z] ahead of them, in reaches.
  Vector3 at(double x, double y, double z) =>
      Vector3(x * reach, restR.y + y * reach, restR.z + z * reach);

  /// A point from the right shoulder where it is at this key, in reaches
  /// along the figure's own axes.
  Vector3 byRight(double x, double y, double z) =>
      nowR + Vector3(x, y, z) * reach;

  /// The same from the left shoulder.
  Vector3 byLeft(double x, double y, double z) =>
      nowL + Vector3(x, y, z) * reach;
}

/// Where a brush move wants the brush at one moment: its [grip] (the
/// middle of the right fist) and the way it points ([axis], handle to
/// tip), in the figure's own axes (metres). [across]: the way its head's
/// width lies (none: turned however the wrist likes). [by]: 0 the arms
/// as keyed, 1 the brush put here. [fit]: a brush held in two hands is
/// turned about its tip, which stays where this puts it, until both arms
/// reach their grips. [poleR], [poleL]: where the elbows point.
class BrushPose {
  const BrushPose(
    this.grip,
    this.axis, {
    this.across,
    this.by = 1,
    this.fit = false,
    this.poleR,
    this.poleL,
  });
  final Vector3 grip, axis;
  final Vector3? across;
  final double by;
  final bool fit;
  final Vector3? poleR, poleL;
}

typedef BrushHold = BrushPose Function(double t, BrushFigure f);

/// How a brush move's clip came out on the figure it was built for
/// (hand_place.dart): whether the left hand is on the staff ([two]) or
/// could not be, carrying something of its own ([leftFull]); the furthest
/// either grip was left from where the move sent it while the brush was
/// fully placed (metres: an arm too short to reach).
class BrushSolve {
  BrushSolve({required this.two, required this.leftFull});
  final bool two, leftFull;
  double rightOff = 0, leftOff = 0;

  /// When each was (seconds into the move).
  double rightAt = 0, leftAt = 0;
}

/// Each built brush clip's [BrushSolve].
final brushSolved = Expando<BrushSolve>();

// ----------------------------------------------------------- the paint

/// One mark a brush move leaves: a 'stroke' laid while the tip runs
/// along a surface ([from] to [to], seconds), a 'dab' or a 'splatter' at
/// [from]. [surface]: 'wall' (upright, before the character), 'ground'
/// or 'air' (a swing's trail: a game lays it on whatever the tip
/// crosses). [dir]: the way a splatter's paint flies (the character's
/// own axes).
typedef BrushMark = ({
  String kind,
  double from,
  double to,
  String surface,
  List<double>? dir,
});

/// What a brush move is to a game: its paint [marks], when its blow
/// lands ([hit]; none: no blow), whether it needs a staff brush held in
/// two hands, and the moment a still shows it at its fullest ([held]).
typedef BrushUse = ({
  List<BrushMark> marks,
  double? hit,
  bool staff,
  double held,
});

BrushMark _mark(
  String kind,
  double from, {
  double? to,
  String surface = 'wall',
  List<double>? dir,
}) => (kind: kind, from: from, to: to ?? from, surface: surface, dir: dir);

const _dabAt = [0.5, 0.9, 1.3];
const _thrustAt = [0.6, 1.2];

final brushPaint = <String, BrushUse>{
  'brushStroke': (
    marks: [_mark('stroke', 0.4, to: 1.0)],
    hit: null,
    staff: false,
    held: 0.7,
  ),
  'brushStrokeDown': (
    marks: [_mark('stroke', 0.4, to: 0.9)],
    hit: null,
    staff: false,
    held: 0.65,
  ),
  'brushDab': (
    marks: [for (final t in _dabAt) _mark('dab', t)],
    hit: null,
    staff: false,
    held: _dabAt[1],
  ),
  'brushFlick': (
    marks: [
      _mark('splatter', 0.5, surface: 'air', dir: [0.05, -0.12, 1]),
    ],
    hit: null,
    staff: false,
    held: 0.5,
  ),
  'brushStaffStroke': (
    marks: [_mark('stroke', 0.5, to: 1.1)],
    hit: null,
    staff: true,
    held: 0.8,
  ),
  'brushStaffDab': (
    marks: [for (final t in _thrustAt) _mark('dab', t)],
    hit: null,
    staff: true,
    held: _thrustAt[0],
  ),
  'brushStaffSwing': (
    marks: [_mark('stroke', 0.6, to: 0.8, surface: 'air')],
    hit: 0.7,
    staff: true,
    held: 0.7,
  ),
  'brushStaffSlam': (
    marks: [
      _mark('splatter', 0.8, surface: 'ground', dir: [0, 0.35, 1]),
    ],
    hit: 0.8,
    staff: true,
    held: 0.8,
  ),
};

/// The brush moves' ids.
final brushMoveIds = [...brushPaint.keys];

/// Whether a brush of [size] plays brush move [id] (none: not a brush,
/// no brush move): a staff brush the two-handed ones, a smaller brush
/// the one-handed ones.
bool brushPlays(String id, BrushSize? size) {
  final use = brushPaint[id];
  if (use == null || size == null) return false;
  return use.staff == (size == BrushSize.staff);
}

// ------------------------------------------------------ where it goes

Vector3 _n(double x, double y, double z) => Vector3(x, y, z).normalized();

double _ease(double u) {
  final c = u.clamp(0.0, 1.0);
  return c * c * (3 - 2 * c);
}

/// 0 as keyed at the start and the end of a move [d] long, 1 between:
/// the arms leave the stance over [into] seconds and are back in it
/// [out] before the end.
double _by(double t, double d, {double into = 0.26, double out = 0.36}) =>
    math.min(_ease(t / into), _ease((d - t) / out));

/// One key of a brush's way: at [t] its grip (or, tip driven, its tip)
/// at [p] and pointing along [a].
typedef _Way = (double t, Vector3 p, Vector3 a);

/// [keys] read at [t]: eased from each to the next. The key at [strike]
/// is come to at speed, not slowed into (a blow that lands).
(Vector3, Vector3) _along(List<_Way> keys, double t, {int? strike}) {
  if (t <= keys.first.$1) return (keys.first.$2, keys.first.$3);
  for (var i = 1; i < keys.length; i++) {
    if (t > keys[i].$1) continue;
    final (t0, p0, a0) = keys[i - 1];
    final (t1, p1, a1) = keys[i];
    final v = (t - t0) / (t1 - t0);
    final u = i == strike ? v * v : _ease(v);
    return (p0 + (p1 - p0) * u, (a0 + (a1 - a0) * u).normalized());
  }
  return (keys.last.$2, keys.last.$3);
}

// (One hand. Where the brush rests between the stance and the work: low
// before the right hip, pointing ahead and up.)
Vector3 _restGrip(BrushFigure f) => f.at(-f.hx - 0.05, -0.55, 0.42);
final _restAxis = _n(-0.1, 0.45, 0.9);

/// A stroke across a wall: the brush's handle leading, its head's width
/// upright, the fist carried level from before the right shoulder to
/// before the left.
BrushPose _stroke(double t, BrushFigure f) {
  const d = 1.6, y = 0.12, on = 0.6, off = 0.47;
  final a = _n(-0.3, 0.22, 1);
  final x0 = -f.hx - 0.25, x1 = -f.hx + 0.55;
  final (g, axis) = _along([
    (0, _restGrip(f), _restAxis),
    (0.3, f.at(x0, y, off), a),
    (0.4, f.at(x0, y, on), a),
    (1.0, f.at(x1, y, on), a),
    (1.1, f.at(x1 + 0.05, y + 0.02, off), a),
    (d, _restGrip(f), _restAxis),
  ], t);
  return BrushPose(
    g,
    axis,
    across: Vector3(0, 1, 0),
    by: _by(t, d),
    poleR: Vector3(-0.35, -1, -0.15),
  );
}

/// A stroke down a wall: the head's width level, the fore arm level
/// behind it, the elbow out; from above the shoulder to the waist.
BrushPose _strokeDown(double t, BrushFigure f) {
  const d = 1.5, on = 0.56, off = 0.44;
  final a = _n(0, 0.3, 1);
  final x = -f.hx + 0.4;
  final (g, axis) = _along([
    (0, _restGrip(f), _restAxis),
    (0.3, f.at(x, 0.3, off), a),
    (0.4, f.at(x, 0.3, on), a),
    (0.9, f.at(x, -0.42, on), a),
    (1.0, f.at(x, -0.45, off), a),
    (d, _restGrip(f), _restAxis),
  ], t);
  return BrushPose(
    g,
    axis,
    across: Vector3(-1, 0, 0),
    by: _by(t, d),
    poleR: Vector3(-1, -0.15, -0.2),
  );
}

/// Three dabs: the tip put to the wall, held a moment, and off again,
/// each at a spot of its own.
BrushPose _dab(double t, BrushFigure f) {
  const d = 1.8, on = 0.6, off = 0.45;
  final a = _n(-0.12, -0.08, 1);
  final bx = -f.hx + 0.1;
  const spots = [(-0.2, 0.14), (0.1, 0.22), (-0.02, -0.1)];
  final (g, axis) = _along([
    (0, _restGrip(f), _restAxis),
    for (final (i, (dx, dy)) in spots.indexed) ...[
      (_dabAt[i] - 0.16, f.at(bx + dx, dy, off), a),
      (_dabAt[i] - 0.02, f.at(bx + dx, dy, on), a),
      (_dabAt[i] + 0.04, f.at(bx + dx, dy, on), a),
      (_dabAt[i] + 0.16, f.at(bx + dx, dy, off), a),
    ],
    (d, _restGrip(f), _restAxis),
  ], t);
  return BrushPose(g, axis, by: _by(t, d), poleR: Vector3(-0.8, -0.6, -0.2));
}

/// The flick: the brush drawn back over the right shoulder, whipped
/// forward and stopped short, the paint thrown off its tip.
BrushPose _flick(double t, BrushFigure f) {
  const d = 1.3;
  final (g, axis) = _along(
    [
      (0, _restGrip(f), _restAxis),
      (0.3, f.at(-f.hx - 0.12, 0.3, 0.12), _n(-0.25, 0.8, -0.55)),
      (0.4, f.at(-f.hx - 0.14, 0.33, 0.08), _n(-0.28, 0.72, -0.64)),
      (0.5, f.at(-f.hx + 0.1, 0.1, 0.62), _n(0.08, -0.15, 1)),
      (0.66, f.at(-f.hx + 0.14, 0.02, 0.58), _n(0.14, -0.42, 1)),
      (d, _restGrip(f), _restAxis),
    ],
    t,
    strike: 3,
  );
  return BrushPose(g, axis, by: _by(t, d), poleR: Vector3(-0.8, -0.6, -0.2));
}

// (Two hands. The spear hold: the right fist by the right hip, the staff
// forward past the left shoulder, which the turned body brings ahead.)
Vector3 _spearGrip(BrushFigure f) => _beside(f, f.byRight(-0.2, -0.8, 0.14));

/// [p], a fist low by the right hip, kept far enough out that the end
/// of the handle behind it passes outside the leg.
Vector3 _beside(BrushFigure f, Vector3 p) =>
    Vector3(math.min(p.x, f.hipR.x - 0.25 * f.size), p.y, p.z);

/// A staff's hold [g], [a] taken up from the stance at the start of a
/// move [d] long and gone back to it at the end: by way of the fist low
/// beside the hip with the staff as the stance has it, so the end of
/// the handle goes round the leg, never through it.
(Vector3, Vector3) _fromStance(
  BrushFigure f,
  double t,
  double d,
  Vector3 g,
  Vector3 a,
) {
  final by = _carried(f);
  final (g1, a1) = _along([
    (0, f.keyGrip, f.keyAxis),
    (0.14, by.$1, by.$2),
    (0.32, g, a),
    (d - 0.46, g, a),
    (d - 0.22, by.$1, by.$2),
    (d, f.keyGrip, f.keyAxis),
  ], t);
  return (g1, a1);
}

/// The staff carried low at the right side: the fist beside the hip,
/// the left hand before the chest.
(Vector3, Vector3) _carried(BrushFigure f) => _hands(
  _beside(f, f.byRight(-0.2, -0.75, 0.2)),
  f.byLeft(-0.2, -0.25, 0.45),
);

/// The staff with the right fist at [right], pointing at where the left
/// hand would be at [left]: both within their arms' reach, so the staff
/// is where two hands can hold it.
(Vector3, Vector3) _hands(Vector3 right, Vector3 left) =>
    (right, (left - right).normalized());

/// The staff with its right fist by the hip ([_spearGrip]) and its tip
/// at [tip]: the grip slid along it so the tip is right there.
(Vector3, Vector3) _tipAt(BrushFigure f, Vector3 tip, [Vector3? pivot]) {
  final a = (tip - (pivot ?? _spearGrip(f))).normalized();
  return (tip - a * f.length, a);
}

/// The wall a staff's stroke runs on: as far ahead as the staff reaches
/// from the spear hold, pointing [up] of its length up and [side] to
/// the left.
double _wallZ(BrushFigure f, double side, double up) =>
    f.restR.z +
    (0.14 - 0.79 * f.hx) * f.reach +
    f.length * math.sqrt(1 - side * side - up * up);

/// Where the staff's tip is with the fist at the spear hold as the
/// figure stands turned, pointing [side] and [up] of its length.
Vector3 _spearTip(BrushFigure f, double side, double up, [double back = 0]) {
  final p = f.at(-0.62 * f.hx - 0.2, -0.8, 0);
  return Vector3(
    p.x + side * f.length,
    p.y + up * f.length,
    _wallZ(f, 0.175, 0.38) - back * f.reach,
  );
}

/// A staff's stroke across a wall: the tip carried level from before
/// the right hip to the left, the staff turning on the fist at the hip.
BrushPose _staffStroke(double t, BrushFigure f) {
  const d = 1.8, up = 0.38;
  final (tip, _) = _along([
    (0, _spearTip(f, 0.12, 0.3, 0.3), Vector3(0, 0, 1)),
    (0.38, _spearTip(f, -0.05, up, 0.16), Vector3(0, 0, 1)),
    (0.5, _spearTip(f, -0.05, up), Vector3(0, 0, 1)),
    (1.1, _spearTip(f, 0.4, up), Vector3(0, 0, 1)),
    (1.22, _spearTip(f, 0.43, up + 0.01, 0.16), Vector3(0, 0, 1)),
    (d, _spearTip(f, 0.12, 0.3, 0.3), Vector3(0, 0, 1)),
  ], t);
  final (g0, a0) = _tipAt(f, tip);
  final (g, a) = _fromStance(f, t, d, g0, a0);
  return BrushPose(g, a, by: _by(t, d, into: 0.3), fit: true);
}

/// Two thrusts at a wall: the staff drawn back along itself and driven
/// in at arms' length, a dab each, the second higher and to the left.
BrushPose _staffDab(double t, BrushFigure f) {
  const d = 1.8;
  const spots = [(0.08, 0.3), (0.26, 0.42)];
  final (tip, _) = _along([
    (0, _spearTip(f, 0.12, 0.3, 0.3), Vector3(0, 0, 1)),
    for (final (i, (side, up)) in spots.indexed) ...[
      (_thrustAt[i] - 0.22, _spearTip(f, side, up, 0.14), Vector3(0, 0, 1)),
      (_thrustAt[i] - 0.02, _spearTip(f, side, up, -0.12), Vector3(0, 0, 1)),
      (_thrustAt[i] + 0.06, _spearTip(f, side, up, -0.12), Vector3(0, 0, 1)),
      (_thrustAt[i] + 0.24, _spearTip(f, side, up, 0.12), Vector3(0, 0, 1)),
    ],
    (d, _spearTip(f, 0.12, 0.3, 0.3), Vector3(0, 0, 1)),
  ], t);
  final (g0, a0) = _tipAt(f, tip);
  final (g, a) = _fromStance(f, t, d, g0, a0);
  return BrushPose(g, a, by: _by(t, d, into: 0.3), fit: true);
}

/// The swing: the staff drawn up across the body, its head high on the
/// left, then cut down across the front to hip height ahead.
BrushPose _staffSwing(double t, BrushFigure f) {
  const d = 1.6;
  final high = _hands(
    _beside(f, f.byRight(-0.1, -0.8, 0.25)),
    f.byLeft(0.1, 0.3, 0.4),
  );
  final higher = _hands(
    _beside(f, f.byRight(-0.1, -0.8, 0.23)),
    f.byLeft(0.14, 0.34, 0.36),
  );
  final low = _hands(
    _beside(f, f.byRight(-0.2, -0.62, 0.14)),
    f.byLeft(-0.45, -0.7, 0.3),
  );
  final carried = _carried(f);
  final (g, axis) = _along([
    (0, f.keyGrip, f.keyAxis),
    (0.16, carried.$1, carried.$2),
    (0.42, high.$1, high.$2),
    (0.56, higher.$1, higher.$2),
    (0.8, low.$1, low.$2),
    (1.0, low.$1, low.$2),
    (d - 0.22, carried.$1, carried.$2),
    (d, f.keyGrip, f.keyAxis),
  ], t);
  return BrushPose(g, axis, by: _by(t, d, into: 0.3), fit: true);
}

/// The slam: the staff stood up high before the left shoulder, the fist
/// low by the right hip, then its head brought down on the ground ahead.
BrushPose _staffSlam(double t, BrushFigure f) {
  const d = 1.7;
  // (On the ground: the fist by the right ribs as the body bends over
  // it, the staff out past the left hand, as steep as puts its tip on
  // the ground.)
  // (no higher than lays the staff well out ahead)
  final by = _beside(f, f.byRight(-0.25, -0.45, 0.1));
  final gDown = Vector3(by.x, math.min(by.y, 0.7 * f.length), by.z);
  final out = f.byLeft(-0.3, -0.9, 0.35) - gDown;
  final sin = ((gDown.y - 0.01) / f.length).clamp(0.1, 0.95);
  final flat = Vector3(out.x, 0, out.z).normalized() * math.sqrt(1 - sin * sin);
  final aDown = Vector3(flat.x, -sin, flat.z);
  final up = _hands(
    _beside(f, f.byRight(-0.1, -0.85, 0.15)),
    f.byLeft(-0.25, 0.4, 0.4),
  );
  final upper = _hands(
    _beside(f, f.byRight(-0.1, -0.85, 0.13)),
    f.byLeft(-0.25, 0.45, 0.34),
  );
  final carried = _carried(f);
  final (g, axis) = _along(
    [
      (0, f.keyGrip, f.keyAxis),
      (0.16, carried.$1, carried.$2),
      (0.46, up.$1, up.$2),
      (0.6, upper.$1, upper.$2),
      (0.8, gDown, aDown),
      (1.05, gDown, aDown),
      (d - 0.22, carried.$1, carried.$2),
      (d, f.keyGrip, f.keyAxis),
    ],
    t,
    strike: 4,
  );
  return BrushPose(g, axis, by: _by(t, d, into: 0.3), fit: true);
}

/// Where each brush move puts the brush (hand_place.dart).
final brushHolds = <String, BrushHold>{
  'brushStroke': _stroke,
  'brushStrokeDown': _strokeDown,
  'brushDab': _dab,
  'brushFlick': _flick,
  'brushStaffStroke': _staffStroke,
  'brushStaffDab': _staffDab,
  'brushStaffSwing': _staffSwing,
  'brushStaffSlam': _staffSlam,
};

// ------------------------------------------------------------ the body

const _deg = 180 / math.pi;
const _thigh = 0.4, _shin = 0.39, _leg = _thigh + _shin;

/// The stance's legs (moves_jrpg.dart's planted feet: the left ahead,
/// the right back) with the hips [lift] up and slid [z] forward, the
/// legs turned [out] degrees.
Pose _legs({double lift = -0.045, double z = 0, double out = 5}) {
  final dy = _leg + lift;
  (double, double) leg(double zf) {
    final dz = zf - z;
    final d = math.min(_leg - 0.001, math.sqrt(dz * dz + dy * dy));
    final a = math.atan2(dz, dy);
    final alpha = math.acos(
      ((_thigh * _thigh + d * d - _shin * _shin) / (2 * _thigh * d)).clamp(
        -1.0,
        1.0,
      ),
    );
    final knee = math.acos(
      ((_thigh * _thigh + _shin * _shin - d * d) / (2 * _thigh * _shin)).clamp(
        -1.0,
        1.0,
      ),
    );
    return (-(a + alpha) * _deg, 180 - knee * _deg);
  }

  final (uL, lL) = leg(stanceFeet.$1);
  final (uR, lR) = leg(stanceFeet.$2);
  return {
    'lift': (lift, 0, 0),
    'slide': (0, z, 0),
    'upperLegL': (uL, 0, out),
    'lowerLegL': (lL, 0, 0),
    'footL': (-(uL + lL), 0, -out),
    'upperLegR': (uR, 0, -out),
    'lowerLegR': (lR, 0, 0),
    'footR': (-(uR + lR), 0, out),
  };
}

/// The body over the stance's feet: the hips [lift] and [z], the back
/// bent [bend] forward and turned [turn] degrees (+: the right shoulder
/// forward), the face kept to the front (or [look] degrees round and
/// [nod] down). The arms: the stance's guard (the brush is put by
/// [brushHolds]).
Pose _body({
  double lift = -0.045,
  double z = 0,
  double out = 5,
  double bend = 3,
  double turn = 22,
  double look = 0,
  double nod = 2,
}) => mixPose({
  ..._legs(lift: lift, z: z, out: out),
  'spine': (bend * 0.6, turn * 0.42, 0),
  'chest': (bend * 0.4, turn * 0.58, 0),
  'neck': (-bend * 0.25 + nod * 0.3, (look - turn) * 0.38, 0),
  'head': (-bend * 0.3 + nod * 0.7, (look - turn) * 0.62, 0),
  'upperArmL': (-48, 0, 16),
  'lowerArmL': (-88, 0, 0),
  'upperArmR': (-14, 0, -16),
  'lowerArmR': (-36, 0, 0),
  'handL': (0, 0, 0),
  'handR': (0, 0, 0),
  // (the left hand's grip on a staff: hand_place.dart closes it)
  'fistL': (0, 0, 0),
});

/// The stance itself, with every joint a brush move keys.
Pose _stance() => {..._body(), ...readyStance()};

/// A brush move: [body] keys, played smoothly from each to the next at
/// [brushFps] keys a second.
Move _move(String id, String label, double d, List<(double, Pose)> body) {
  final n = (d * brushFps).round();
  Pose at(double t) {
    if (t <= body.first.$1) return body.first.$2;
    for (var i = 1; i < body.length; i++) {
      if (t > body[i].$1) continue;
      final (t0, a) = body[i - 1];
      final (t1, b) = body[i];
      final u = _ease((t - t0) / (t1 - t0));
      return {
        for (final j in {...a.keys, ...b.keys})
          j: () {
            final x = a[j] ?? (0.0, 0.0, 0.0), y = b[j] ?? (0.0, 0.0, 0.0);
            return (
              x.$1 + (y.$1 - x.$1) * u,
              x.$2 + (y.$2 - x.$2) * u,
              x.$3 + (y.$3 - x.$3) * u,
            );
          }(),
      };
    }
    return body.last.$2;
  }

  return Move(id, label, d, loop: false, [
    for (var i = 0; i <= n; i++) (i == n ? d : i / brushFps, at(i / brushFps)),
  ]);
}

// (A staff is held side on: the left shoulder brought forward.)
const _side = -52.0;

final List<Move> brushMoves = [
  _move('brushStroke', 'Brush: stroke across a wall (once; brush)', 1.6, [
    (0, _stance()),
    (0.35, _body(turn: -14, bend: 2, look: -14, lift: -0.04)),
    (0.4, _body(turn: -14, bend: 2, look: -14, lift: -0.04)),
    (1.0, _body(turn: 26, bend: 4, look: 16, lift: -0.05, z: 0.01)),
    (1.15, _body(turn: 28, bend: 4, look: 16, lift: -0.05, z: 0.01)),
    (1.6, _stance()),
  ]),
  _move('brushStrokeDown', 'Brush: stroke down a wall (once; brush)', 1.5, [
    (0, _stance()),
    (0.35, _body(turn: 6, bend: -3, nod: -8, lift: -0.02)),
    (0.4, _body(turn: 6, bend: -3, nod: -8, lift: -0.02)),
    (0.9, _body(turn: 8, bend: 9, nod: 10, lift: -0.1, z: 0.01, out: 9)),
    (1.05, _body(turn: 8, bend: 9, nod: 10, lift: -0.1, z: 0.01, out: 9)),
    (1.5, _stance()),
  ]),
  _move('brushDab', 'Brush: three dabs (once; brush)', 1.8, [
    (0, _stance()),
    (0.34, _body(turn: 4, bend: 2)),
    (_dabAt[0], _body(turn: 12, bend: 6, look: -6, z: 0.015)),
    (0.7, _body(turn: 6, bend: 3, look: 4)),
    (_dabAt[1], _body(turn: 15, bend: 5, look: 6, nod: -4, z: 0.015)),
    (1.1, _body(turn: 6, bend: 3)),
    (_dabAt[2], _body(turn: 13, bend: 8, nod: 8, z: 0.015, lift: -0.06)),
    (1.46, _body(turn: 8, bend: 4)),
    (1.8, _stance()),
  ]),
  _move('brushFlick', 'Brush: flick, paint thrown (once; brush)', 1.3, [
    (0, _stance()),
    (0.3, _body(turn: -24, bend: -5, z: -0.03, lift: -0.04)),
    (0.4, _body(turn: -28, bend: -7, z: -0.035, lift: -0.04)),
    (0.5, _body(turn: 34, bend: 12, z: 0.05, lift: -0.08, out: 9)),
    (0.66, _body(turn: 36, bend: 14, z: 0.05, lift: -0.085, out: 9)),
    (1.3, _stance()),
  ]),
  _move(
    'brushStaffStroke',
    'Staff brush: stroke across a wall (once; staff brush)',
    1.8,
    [
      (0, _stance()),
      (0.28, _body(turn: _side, bend: 4, lift: -0.06, out: 9)),
      (0.5, _body(turn: _side, bend: 4, lift: -0.06, out: 9)),
      (1.1, _body(turn: _side + 8, bend: 6, look: 12, lift: -0.065, out: 9)),
      (1.25, _body(turn: _side + 8, bend: 6, look: 12, lift: -0.065, out: 9)),
      (1.8, _stance()),
    ],
  ),
  _move('brushStaffDab', 'Staff brush: two thrusts (once; staff brush)', 1.8, [
    (0, _stance()),
    (0.28, _body(turn: _side, bend: 2, z: -0.03, lift: -0.06, out: 9)),
    (_thrustAt[0], _body(turn: _side, bend: 9, z: 0.04, lift: -0.085, out: 10)),
    (0.9, _body(turn: _side, bend: 3, z: -0.03, lift: -0.06, out: 9)),
    (
      _thrustAt[1],
      _body(turn: _side, bend: 8, z: 0.04, lift: -0.08, out: 10, nod: -3),
    ),
    (1.44, _body(turn: _side, bend: 3, z: -0.01, lift: -0.06, out: 9)),
    (1.8, _stance()),
  ]),
  _move('brushStaffSwing', 'Staff brush: swing (once; staff brush)', 1.6, [
    (0, _stance()),
    (0.42, _body(turn: -10, bend: -3, z: -0.03, lift: -0.04, out: 8)),
    (0.56, _body(turn: -6, bend: -5, z: -0.035, lift: -0.04, out: 8)),
    (0.8, _body(turn: _side, bend: 16, z: 0.045, lift: -0.12, out: 12)),
    (1.0, _body(turn: _side, bend: 14, z: 0.04, lift: -0.115, out: 12)),
    (1.6, _stance()),
  ]),
  _move('brushStaffSlam', 'Staff brush: slam (once; staff brush)', 1.7, [
    (0, _stance()),
    (0.46, _body(turn: -20, bend: -6, z: -0.03, lift: -0.02, nod: -6)),
    (0.6, _body(turn: -18, bend: -9, z: -0.035, lift: -0.015, nod: -8)),
    (0.8, _body(turn: _side, bend: 30, z: 0.05, lift: -0.17, out: 14, nod: 6)),
    (
      1.05,
      _body(turn: _side, bend: 28, z: 0.05, lift: -0.165, out: 14, nod: 6),
    ),
    (1.7, _stance()),
  ]),
];
