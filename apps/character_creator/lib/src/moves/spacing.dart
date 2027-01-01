// Copied unchanged from apps/puppet_stage/lib/src/spacing.dart (Character Creator's
// minimal move player; keep in step with Puppet Stage).
// Room between the arms and the body. A move is posed, or measured, on
// one figure; on another (a kid with short arms and a wide jacket) the
// same angles put a fore arm through the stomach or a hand inside the
// hip. Here every key of a clip is checked on the figure it is built
// for: the elbow, the fore arm, the wrist and the hand keep a small
// distance from the hips, the belly, the chest, the head and the legs,
// each as wide as that figure really is (measured from its own skin).
// Where a key breaks that, the arm is turned out at the shoulder and the
// elbow just far enough, the way a hand slides out along what it rests
// on: a hand on the hip ends up on the hip's surface, crossed arms lie on
// the chest. What already touches when the figure simply stands (a
// chunky body's arms on its sides) is left alone.
//
// Arms against each other are not changed (a clap, crossed arms and
// folded hands are meant to touch), nor are the legs (the feet are
// planted).
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart' show jointBand;
import 'package:engine3d/engine3d.dart';

import 'skin_bones.dart';

/// A part of the trunk as wide as its skin: half widths to the side, to
/// the front and to the back, between two heights, all in its joint's
/// own space.
class _Slab {
  _Slab(this.joint, this.rx, this.front, this.back, this.y0, this.y1);
  final String joint;
  final double rx, front, back;
  double y0, y1;

  /// How square it is round: 2 an oval, more a box with round corners.
  double square = 2;

  /// Its middle to the side (a length of leg: not quite on its bone).
  double cx = 0;

  /// Its name in what the arms touch standing: a length of leg is its own.
  /// The bust is its own part beside the rest of the chest.
  String get part => bust ? 'bust' : (length < 0 ? joint : '$joint$length');
  int length = -1;
  bool bust = false;
}

class _Room {
  final slabs = <_Slab>[];

  /// The legs in short lengths, each as thick as its skin (a figure that
  /// is [measureClosely]; empty: a leg is one even tube, [thigh] and
  /// [shin] thick).
  final legs = <_Slab>[];
  Vector3? headCentre;
  double headR = 0;
  double arm = 0.035,
      hand = 0.08,
      palm = 0.03,
      curl = 0.0,
      thigh = 0.07,
      shin = 0.05;

  /// Measured closely (the dances): the thigh's width at the hip, the
  /// middle and the knee, as far out as its cloth goes ([thigh] is one
  /// width for all of it), and the fingertips looked at too.
  List<double>? thighs;
  double thighAt(double t) {
    final l = thighs;
    if (l == null) return thigh;
    final x = t * (l.length - 1), i = math.min(l.length - 2, x.floor());
    return l[i] + (l[i + 1] - l[i]) * (x - i);
  }

  double size = 1;

  /// What each point already overlaps standing (side, point, obstacle):
  /// how deep, and which way out of it.
  final resting = <String, (double, Vector3)>{};

  /// The same ways out in the space of the part itself: they turn with a
  /// body that turns.
  final restingOwn = <String, Vector3>{};

  /// How much of [depth] (found pushing out along [out]) is more than the
  /// point [key] is in standing: what it rests in is forgiven only where
  /// it meets the body from the same side as at rest (an arm hanging in a
  /// wide jacket's side is not free to lie in its front).
  ///
  /// [of]: the part as it stands now, to tell that side by the body's own
  /// turn. Without it the side is told by the world's, and a body turned
  /// right round (looking back over its shoulder) is forgiven nothing.
  double over(String key, double depth, Vector3 out, [Matrix4? of]) {
    final r = resting[key];
    if (r == null) return depth;
    final was = of == null ? r.$2 : _facing(of, restingOwn[key]!);
    final same = ((was.dot(out) - 0.6) / 0.3).clamp(0.0, 1.0);
    return depth - r.$1 * same;
  }
}

final _rooms = Expando<_Room>();
final _closeRooms = Expando<_Room>();
final _close = Expando<bool>();

/// The body under [root] is measured closely before its arms are given
/// room: for a figure of few corners, most of them shared between two
/// joints (the low-poly realistic bodies). The base set's characters are
/// many rounded pieces and are measured by the corners a joint has to
/// itself; here those miss the hips' sides and half the waist.
void measureClosely(Node root) => _close[root] = true;

/// Whether [root] is such a figure.
bool measuredClosely(Node root) => _close[root] ?? false;

Map<String, Matrix4> _worlds(Node root) {
  final out = <String, Matrix4>{};
  for (final child in root.children) {
    child.visit(Matrix4.identity(), (n, w) {
      if (n.name.isNotEmpty) out[n.name] = w.clone();
    });
  }
  return out;
}

double _part(List<double> v, double share) {
  if (v.isEmpty) return 0;
  v.sort();
  return v[((v.length - 1) * share).round()];
}

/// Measures [root]'s body (standing at rest) from its skinned meshes.
_Room _measure(Node root, Map<String, Matrix4> rest, {bool dance = false}) {
  final room = _Room();
  final hips = rest['hips'];
  if (hips == null) return room;
  room.size = hips.getTranslation().y / 0.865;
  final byJoint = <String, List<Vector3>>{};
  final close = _close[root] ?? false;
  const trunk = ['hips', 'spine', 'chest'];
  for (final n in root.children) {
    final skin = n.skin;
    if (skin == null || n.mesh == null || n.name.contains('hair')) continue;
    final p = skin.bindPositions;
    for (var v = 0; v < p.length ~/ 3; v++) {
      var best = 0;
      for (var k = 1; k < 4; k++) {
        if (skin.weights[v * 4 + k] > skin.weights[v * 4 + best]) best = k;
      }
      if (skin.weights[v * 4 + best] < 0.55) {
        if (!close) continue;
        // Shared: the trunk's where at least half of it is.
        var all = 0.0, most = -1;
        for (var k = 0; k < 4; k++) {
          final j = skin.joints[skin.jointIndices[v * 4 + k]].name;
          final share = skin.weights[v * 4 + k];
          if (share <= 0 || !trunk.contains(j)) continue;
          all += share;
          if (most < 0 || share > skin.weights[v * 4 + most]) most = k;
        }
        if (all < 0.495) continue;
        best = most;
      }
      final joint = boneAt(skin, v * 4 + best).name;
      (byJoint[joint] ??= []).add(
        Vector3(p[v * 3], p[v * 3 + 1], p[v * 3 + 2]),
      );
    }
  }
  double along(Vector3 p, Vector3 a, Vector3 b) =>
      (p - a).dot(b - a) / (b - a).length2;
  double toAxis(Vector3 p, Vector3 a, Vector3 b) =>
      (p - (a + (b - a) * along(p, a, b).clamp(0.0, 1.0))).length;

  // How thick a limb is between its joints ([bend]: the end its elbow or
  // knee is at, 0 or 1; the rings round the bend are the widest and would
  // count for most of its points).
  double limb(String from, String to, int bend, double share, double or) {
    final a = rest[from]?.getTranslation(), b = rest[to]?.getTranslation();
    if (a == null || b == null) return or;
    final verts = [
      for (final v in byJoint[from] ?? const <Vector3>[])
        if ((along(v, a, b) - bend).abs() > 1.2 * jointBand) v,
    ];
    if (verts.length < 6) return or;
    return _part([for (final v in verts) toAxis(v, a, b)], share);
  }

  final s = room.size;
  room
    ..arm = limb('lowerArmL', 'handL', 0, 0.6, 0.035 * s)
    ..thigh = limb('upperLegL', 'lowerLegL', 1, 0.6, 0.07 * s)
    ..shin = limb('lowerLegL', 'footL', 0, 0.6, 0.05 * s);
  if (dance) {
    final a = rest['upperLegL']?.getTranslation();
    final b = rest['lowerLegL']?.getTranslation();
    final verts = byJoint['upperLegL'];
    if (a != null && b != null && verts != null && verts.length > 5) {
      final ab = b - a;
      final at = [<double>[], <double>[], <double>[]];
      for (final v in verts) {
        final t = ((v - a).dot(ab) / ab.length2).clamp(0.0, 1.0);
        at[(t * 2).round()].add((v - (a + ab * t)).length);
      }
      room.thighs = [
        for (final l in at)
          l.length < 3 ? room.thigh : math.max(room.thigh, _part(l, 0.85)),
      ];
    }
  }
  final hand = rest['handL']?.getTranslation();
  final handVerts = byJoint['handL'];
  if (hand != null && handVerts != null && handVerts.length > 5) {
    room.hand = _part([for (final v in handVerts) (v - hand).length], 0.9);
    room.palm = _part([for (final v in handVerts) (v - hand).z.abs()], 0.9);
    final tips = [
      for (final v in handVerts)
        if ((v - hand).length > room.hand * 0.9) (v - hand).x,
    ];
    if (tips.isNotEmpty) {
      room.curl = tips.reduce((a, b) => a + b) / tips.length;
    }
  } else {
    room.hand = 0.08 * s;
  }
  for (final joint in ['hips', 'spine', 'chest']) {
    final w = rest[joint];
    final verts = byJoint[joint];
    if (w == null || verts == null || verts.length < 8) continue;
    final back = Matrix4.inverted(w);
    var local = [for (final v in verts) back.transformed3(v)];
    var widest = double.infinity;
    if (joint == 'chest') {
      // Not the shoulders: the arms hang from there.
      final shoulder = rest['upperArmL'];
      if (shoulder != null) {
        final x = back.transformed3(shoulder.getTranslation()).x.abs();
        local = [
          for (final v in local)
            if (v.x.abs() < x * 0.9) v,
        ];
        widest = x - room.arm * 0.6;
      }
    }
    if (local.length < 8) continue;
    room.slabs.add(
      _Slab(
        joint,
        math.min(_part([for (final v in local) v.x.abs()], 0.95), widest),
        _part([for (final v in local) v.z], 0.95),
        _part([for (final v in local) -v.z], 0.95),
        _part([for (final v in local) v.y], 0.03),
        _part([for (final v in local) v.y], 0.97),
      ),
    );
    if (close) {
      // As square as holds nine in ten of its corners.
      final slab = room.slabs.last;
      for (final n in const [2.0, 2.4, 2.8, 3.2, 3.6, 4.0]) {
        slab.square = n;
        final out = local
            .where((v) => v.x.abs() <= slab.rx * 1.02 && _round(slab, v) > 1.02)
            .length;
        if (out <= local.length * 0.1) break;
      }
      // A bust stands out from the rest of the chest: its own part.
      if (joint == 'chest') {
        final bust = [
          for (final v in local)
            if (v.z > slab.front * 0.9) v,
        ];
        final most = _part([for (final v in local) v.z], 1);
        if (bust.length > 3 && most > slab.front * 1.08) {
          final tall = (slab.y1 - slab.y0) * 0.08;
          room.slabs.add(
            _Slab(
                joint,
                _part([for (final v in bust) v.x.abs()], 1) * 1.1,
                most,
                slab.back,
                _part([for (final v in bust) v.y], 0) - tall,
                _part([for (final v in bust) v.y], 1) + tall,
              )
              ..square = 2.8
              ..bust = true,
          );
        }
      }
    }
  }
  if (close) _taperChest(room, rest, byJoint['chest']);
  if (close) {
    // Each part meets the next: no gap between two an arm could go in.
    for (var i = 0; i + 1 < room.slabs.length; i++) {
      final a = room.slabs[i], b = room.slabs[i + 1];
      if (a.joint == b.joint) continue;
      final ya = rest[a.joint]!.getTranslation().y;
      final yb = rest[b.joint]!.getTranslation().y;
      if (a.y1 + ya >= b.y0 + yb) continue;
      final mid = (a.y1 + ya + b.y0 + yb) / 2;
      a.y1 = mid - ya;
      b.y0 = mid - yb;
    }
  }
  if (close) _measureLegs(root, rest, room);
  final head = rest['head'];
  final headVerts = byJoint['head'];
  if (head != null && headVerts != null && headVerts.length > 8) {
    final back = Matrix4.inverted(head);
    final local = [for (final v in headVerts) back.transformed3(v)];
    final c = Vector3.zero();
    for (final v in local) {
      c.add(v);
    }
    c.scale(1 / local.length);
    room
      ..headCentre = c
      ..headR = _part([for (final v in local) (v - c).length], 0.75);
  }
  return room;
}

/// Over the shoulders a closely measured chest narrows to its collar, in
/// four lengths. (As one box it was as wide and as deep at the top of a
/// raised hood as at the ribs: a hand laid on the cheek, its fore arm in
/// front of the throat, counted as deep in the chest and was pushed off
/// the face.)
void _taperChest(
  _Room room,
  Map<String, Matrix4> rest,
  List<Vector3>? corners,
) {
  const parts = 4;
  final w = rest['chest'], shoulder = rest['upperArmL'];
  final at = room.slabs.indexWhere((s) => s.joint == 'chest' && !s.bust);
  if (w == null || shoulder == null || corners == null || at < 0) return;
  final box = room.slabs[at];
  final back = Matrix4.inverted(w);
  final joint = back.transformed3(shoulder.getTranslation());
  final from = math.max(joint.y, box.y0 + (box.y1 - box.y0) * 0.3);
  final all = [
    for (final v in corners)
      if (back.transformed3(v) case final p
          when p.x.abs() < joint.x.abs() * 0.9)
        p,
  ];
  if (all.length < 8) return;
  final top = all.map((v) => v.y).reduce(math.max);
  if (top - from < 0.02 * room.size) return;
  // How far out it is at a height, at most: over the line between any two
  // of its corners, one below and one above.
  double reach(double y, double Function(Vector3) out) {
    var most = 0.0;
    for (final a in all) {
      if (a.y > y) continue;
      for (final b in all) {
        if (b.y < y) continue;
        final t = b.y - a.y < 1e-6 ? 0.0 : (y - a.y) / (b.y - a.y);
        most = math.max(most, out(a) * (1 - t) + out(b) * t);
      }
    }
    return most;
  }

  final tall = (top - from) / parts;
  for (var k = 0; k < parts; k++) {
    // (each as wide as the middle of its length)
    final y = from + (k + 0.5) * tall;
    room.slabs.add(
      _Slab(
          'chest',
          math.min(box.rx, reach(y, (v) => v.x.abs())),
          math.min(box.front, reach(y, (v) => v.z)),
          math.min(box.back, reach(y, (v) => -v.z)),
          from + k * tall,
          from + (k + 1) * tall,
        )
        ..square = box.square
        ..length = k,
    );
  }
  box.y1 = from;
}

/// The legs of a closely measured figure: each thigh and shin in four
/// lengths, so the top of a thigh is as thick as it is and not as its
/// middle.
void _measureLegs(Node root, Map<String, Matrix4> rest, _Room room) {
  const parts = 4;
  for (final side in const ['L', 'R']) {
    for (final (from, to) in [
      ('upperLeg$side', 'lowerLeg$side'),
      ('lowerLeg$side', 'foot$side'),
    ]) {
      final a = rest[from], b = rest[to];
      if (a == null || b == null) continue;
      final back = Matrix4.inverted(a);
      final end = back.transformed3(b.getTranslation()).y;
      if (end >= 0) continue;
      final skinned = <Vector3>[];
      for (final n in root.children) {
        final skin = n.skin;
        if (skin == null || n.mesh == null) continue;
        final p = skin.bindPositions;
        final own = <int, Vector3>{};
        for (var v = 0; v < p.length ~/ 3; v++) {
          var share = 0.0;
          for (var k = 0; k < 4; k++) {
            if (skin.joints[skin.jointIndices[v * 4 + k]].name == from) {
              share += skin.weights[v * 4 + k];
            }
          }
          if (share < 0.3) continue;
          own[v] = back.transformed3(
            Vector3(p[v * 3], p[v * 3 + 1], p[v * 3 + 2]),
          );
        }
        // (its few corners are far apart: the leg between two rings of
        // them is as wide as the faces there, so points along the edges)
        final faces = n.mesh!.indices;
        for (var f = 0; f + 2 < faces.length; f += 3) {
          for (var e = 0; e < 3; e++) {
            final v0 = own[faces[f + e]], v1 = own[faces[f + (e + 1) % 3]];
            if (v0 == null || v1 == null) continue;
            for (var k = 0; k < 6; k++) {
              skinned.add(v0 + (v1 - v0) * (k / 6));
            }
          }
        }
      }
      for (var i = 0; i < parts; i++) {
        final y1 = end * i / parts, y0 = end * (i + 1) / parts;
        final near = -end / parts * 0.05;
        final ring = [
          for (final v in skinned)
            if (v.y <= y1 + near && v.y >= y0 - near) v,
        ];
        if (ring.length < 5) continue;
        final xs = [for (final v in ring) v.x];
        final x0 = _part(xs, 0.05), x1 = _part(xs, 0.95);
        room.legs.add(
          _Slab(
              from,
              (x1 - x0) / 2,
              math.max(0.01, _part([for (final v in ring) v.z], 0.95)),
              math.max(0.01, _part([for (final v in ring) -v.z], 0.95)),
              y0,
              y1,
            )
            ..cx = (x0 + x1) / 2
            ..length = i,
        );
      }
    }
  }
}

/// How far out [q] is in [slab], [r] wider (1: on its surface).
double _round(_Slab slab, Vector3 q, [double r = 0]) {
  final a = slab.rx + r, b = (q.z >= 0 ? slab.front : slab.back) + r;
  final n = slab.square;
  if (n == 2) return math.sqrt(q.x * q.x / (a * a) + q.z * q.z / (b * b));
  return math
      .pow(math.pow(q.x.abs() / a, n) + math.pow(q.z.abs() / b, n), 1 / n)
      .toDouble();
}

/// How deep a ball at [p] (radius [r]) is in each part of the body as
/// posed in [w], with the way out of it.
List<(String, double, Vector3)> _depths(
  _Room room,
  Map<String, Matrix4> w,
  Vector3 p,
  double r, {
  required bool head,
  bool legs = true,
  bool evenLegs = false,
  bool bust = true,
}) {
  final out = <(String, double, Vector3)>[];
  for (final slab in room.slabs) {
    if (slab.bust && !bust) continue;
    final m = w[slab.joint];
    if (m == null) continue;
    final k = m.getColumn(0).xyz.length;
    final q = Matrix4.inverted(m).transformed3(p);
    final rl = r / k;
    final inY = math.min(q.y - (slab.y0 - rl), slab.y1 + rl - q.y);
    if (inY <= 0) continue;
    final a = slab.rx + rl, b = (q.z >= 0 ? slab.front : slab.back) + rl;
    // (Looked at closely in a dance the trunk is a rounded box, as a
    // jacket is: an oval leaves its corners out.)
    final box = room.thighs != null;
    final u = q.x.abs() / a, v = q.z.abs() / b;
    final g = box
        ? math.pow(u * u * u + v * v * v, 1 / 3).toDouble()
        : _round(slab, q, rl);
    if (g >= 1) continue;
    final flat = math.sqrt(q.x * q.x + q.z * q.z);
    final n1 = slab.square - 1;
    final dir = g < 1e-6
        ? Vector3(1, 0, 0)
        : box
        ? (Vector3(u * u / a * q.x.sign, 0, v * v / b * q.z.sign)..normalize())
        : (n1 == 1
              ? (Vector3(q.x / (a * a), 0, q.z / (b * b))..normalize())
              : (Vector3(
                  q.x.sign * math.pow(q.x.abs() / a, n1) / a,
                  0,
                  q.z.sign * math.pow(q.z.abs() / b, n1) / b,
                )..normalize()));
    final depth =
        (g < 1e-6 ? a : flat * (1 / g - 1)) * (inY / rl).clamp(0.0, 1.0) * k;
    final n = m.transformed3(dir) - m.transformed3(Vector3.zero());
    out.add((slab.part, depth, n..normalize()));
  }
  final centre = room.headCentre, hm = w['head'];
  if (head && centre != null && hm != null) {
    final c = hm.transformed3(centre);
    final k = hm.getColumn(0).xyz.length;
    final d = (p - c).length;
    final depth = room.headR * k + r - d;
    if (depth > 0 && d > 1e-6) out.add(('head', depth, (p - c) / d));
  }
  final close = room.legs.isNotEmpty && !evenLegs;
  if (legs && close) {
    final hips = w['hips'];
    for (final slab in room.legs) {
      final m = w[slab.joint];
      if (m == null) continue;
      final k = m.getColumn(0).xyz.length;
      final q = Matrix4.inverted(m).transformed3(p)..x -= slab.cx;
      final rl = r / k;
      final inY = math.min(q.y - (slab.y0 - rl), slab.y1 + rl - q.y);
      if (inY <= 0) continue;
      final g = _round(slab, q, rl);
      if (g >= 1) continue;
      final a = slab.rx + rl, b = (q.z >= 0 ? slab.front : slab.back) + rl;
      final flat = math.sqrt(q.x * q.x + q.z * q.z);
      final depth =
          (g < 1e-6 ? a : flat * (1 / g - 1)) * (inY / rl).clamp(0.0, 1.0) * k;
      final dir = Vector3(q.x / (a * a), 0, q.z / (b * b));
      final n = m.transformed3(dir) - m.transformed3(Vector3.zero());
      if (n.length > 1e-9) n.normalize();
      // (to its outside, as below)
      if (hips != null) {
        final outside = hips.getColumn(0).xyz..normalize();
        n.add(
          outside *
              ((slab.joint.endsWith('L') ? 1.5 : -1.5) *
                  (1 - g / 0.6).clamp(0.0, 1.0)),
        );
      }
      if (n.length > 1e-6) out.add((slab.part, depth, n..normalize()));
    }
  }
  for (final side in legs && !close ? ['L', 'R'] : const <String>[]) {
    for (final (from, to, shin) in [
      ('upperLeg$side', 'lowerLeg$side', false),
      ('lowerLeg$side', 'foot$side', true),
    ]) {
      final a = w[from]?.getTranslation(), b = w[to]?.getTranslation();
      if (a == null || b == null) continue;
      final ab = b - a;
      final t = ((p - a).dot(ab) / ab.length2).clamp(0.0, 1.0);
      final c = a + ab * t;
      final d = (p - c).length;
      final rad = shin ? room.shin : room.thighAt(t);
      final depth = rad + r - d;
      if (depth <= 0) continue;
      // The way out of a leg is to its outside: straight from the bone a
      // hand near it would be sent now to the front, now to the back.
      final hips = w['hips'];
      final outside = hips == null
          ? Vector3.zero()
          : (hips.getColumn(0).xyz..normalize()) * (side == 'L' ? 1.0 : -1.0);
      final n =
          (d > 1e-6 ? (p - c) / d : Vector3.zero()) +
          outside * (1.5 * (1 - d / rad).clamp(0.0, 1.0));
      if (n.length > 1e-6) out.add((from, depth, n..normalize()));
    }
  }
  return out;
}

/// The points of an arm that are kept clear, each with its radius: the
/// elbow, along the fore arm, the wrist and the middle of the hand; with
/// [open] (the way the hand points and the way it is wide, for a figure
/// measured closely) the edges of the knuckles and
/// the finger tips too, wherever the wrist turns them. [way]: the way the
/// hand points, where it is laid on something (else as good as straight on
/// from the fore arm).
List<(Vector3, double)> _points(
  _Room room,
  Vector3 elbow,
  Vector3 wrist,
  double gap, [
  _Open? open,
  Vector3? way,
]) {
  final along = wrist - elbow;
  final dir = way ?? along.normalized();
  return [
    (elbow, room.arm * 1.1 + gap),
    (elbow + along * 0.4, room.arm + gap),
    (elbow + along * 0.75, room.arm + gap),
    (wrist, room.arm + gap),
    (wrist + dir * (room.hand * 0.7), room.arm * 1.05 + gap),
    if (open != null) ...[
      for (final edge in const [-1.0, 1.0]) ...[
        (
          wrist +
              open.along * (room.hand * 0.55) +
              open.curl * (room.curl * 0.4) +
              open.across * (room.palm * 0.95 * edge),
          room.arm * 0.6 + gap,
        ),
        (
          wrist +
              open.along * (room.hand * 0.92) +
              open.curl * room.curl +
              open.across * (room.palm * 0.95 * edge),
          room.arm * 0.4 + gap,
        ),
      ],
      (
        wrist + open.along * (room.hand * 0.96) + open.curl * room.curl,
        room.arm * 0.4 + gap,
      ),
    ],
    if (room.thighs != null) (wrist + dir * room.hand, room.arm * 0.8 + gap),
  ];
}

/// The way a hand points, from its wrist to its tips, the way it is wide
/// and the way its fingers curl ([_Room.curl] is how far).
typedef _Open = ({Vector3 along, Vector3 across, Vector3 curl});

_Open _openOf(Matrix4 hand, String side) => (
  along: -hand.getColumn(1).xyz.normalized(),
  across: hand.getColumn(2).xyz.normalized(),
  curl: hand.getColumn(0).xyz.normalized() * (side == 'L' ? 1.0 : -1.0),
);

_Open _turned(_Open o, Quaternion q) => (
  along: _about(o.along, Vector3.zero(), q),
  across: _about(o.across, Vector3.zero(), q),
  curl: _about(o.curl, Vector3.zero(), q),
);

/// Notes what the arms already overlap when the figure just stands.
void _standing(_Room room, Map<String, Matrix4> rest) {
  if (room.resting.isNotEmpty) return;
  room.resting['-'] = (0, Vector3.zero());
  final gap = 0.012 * room.size;
  for (final side in ['L', 'R']) {
    final e = rest['lowerArm$side']?.getTranslation();
    final w = rest['hand$side']?.getTranslation();
    if (e == null || w == null) continue;
    final f = room.legs.isEmpty ? null : _openOf(rest['hand$side']!, side);
    for (final (i, (p, r)) in _points(room, e, w, gap, f).indexed) {
      for (final (part, depth, out) in _depths(room, rest, p, r, head: true)) {
        // (a body measured close is as thick as it is: only the gap the arm
        // keeps is forgiven, not its way into a leg or a wide hip; and in a
        // dance a hand hanging beside a flared hem is not in it, though the
        // hem's width all round says so)
        final own =
            room.legs.isNotEmpty ||
            (room.thighs != null && part.contains('Leg'));
        room.resting['$side$i$part'] = (
          own ? math.min(depth, gap) : depth,
          out,
        );
        room.restingOwn['$side$i$part'] = _rotationOf(rest[_jointOf(part)]!)
            .inverted()
            .asRotationMatrix()
            .transformed(out);
      }
    }
  }
}

/// How far (metres) the arms of the figure under [root] are inside its
/// body as it is posed now, and where ('L3 chest': the left arm's fourth
/// point in the chest), beyond what they are standing at rest. For the
/// test of the rule; [spaceArms] must have measured the figure (any clip
/// built for it has). [hipsWhole]: in the hips and the thighs all of it
/// counts, nothing forgiven for how it stands at rest (a hand that hangs
/// there for good).
(double, String) armOverlap(
  Node root, {
  bool head = true,
  bool legs = true,
  bool hipsWhole = false,
}) {
  final room = _rooms[root];
  if (room == null || room.slabs.isEmpty) return (0, '');
  final w = _worlds(root);
  var worst = 0.0, where = '';
  for (final side in ['L', 'R']) {
    final e = w['lowerArm$side']?.getTranslation();
    final h = w['hand$side']?.getTranslation();
    if (e == null || h == null) continue;
    final open = room.legs.isEmpty ? null : _openOf(w['hand$side']!, side);
    for (final (k, (p, r)) in _points(room, e, h, 0, open).indexed) {
      for (final (part, depth, out) in _depths(
        room,
        w,
        p,
        r,
        head: head,
        legs: legs,
      )) {
        final whole =
            hipsWhole && (part.startsWith('hips') || part.contains('Leg'));
        final over = whole ? depth : room.over('$side$k$part', depth, out);
        if (over > worst) (worst, where) = (over, '$side$k $part');
      }
    }
  }
  return (worst, where);
}

/// Measures the figure under [root], standing at rest now, for [armInBody]
/// (once: [spaceArms] uses the same measure).
void measureRoom(Node root) {
  final rest = _worlds(root);
  final room = _rooms[root] ??= _measure(root, rest);
  if (room.slabs.isNotEmpty) _standing(room, rest);
}

/// How far (metres) the elbow and fore arm of one [side] ('L' or 'R') are
/// in the body (not the head) as the figure is posed now, measured as
/// [spaceArms] does for a placed hand ([measureRoom] first).
double armInBody(Node root, String side) {
  final room = _rooms[root];
  if (room == null || room.slabs.isEmpty) return 0;
  final w = _worlds(root);
  final e = w['lowerArm$side']?.getTranslation();
  final h = w['hand$side']?.getTranslation();
  if (e == null || h == null) return 0;
  var worst = 0.0;
  final gap = 0.012 * room.size;
  for (final (k, (p, r)) in _points(
    room,
    e,
    h,
    gap,
    null,
    _openOf(w['hand$side']!, side).along,
  ).indexed) {
    for (final (part, depth, out) in _depths(
      room,
      w,
      p,
      r,
      head: false,
      bust: true,
    )) {
      worst = math.max(worst, room.over('$side$k$part', depth, out));
    }
  }
  return worst;
}

Quaternion _rotationOf(Matrix4 m) {
  final r = m.getRotation();
  final k = r.getColumn(0).length;
  if (k > 0) r.scale(1 / k);
  return Quaternion.fromRotation(r)..normalize();
}

/// The joint a part of the body ([_Slab.part]) turns with.
String _jointOf(String part) =>
    part == 'bust' ? 'chest' : part.replaceAll(RegExp(r'\d+$'), '');

/// [way], in the space of the joint at [of], as it faces in the world.
Vector3 _facing(Matrix4 of, Vector3 way) =>
    _rotationOf(of).asRotationMatrix().transformed(way);

/// How far (radians) [q] turns.
double _angle(Quaternion q) => 2 * math.acos(math.min(1.0, q.w.abs()));

/// How far (radians, from the shoulder to the wrist) an arm that hangs may
/// be lifted for room. One lifted further sticks out, and is solved again
/// as [spaceArms]' `hanging` says. No model pose lifts one past 31 degrees
/// but on the widest, shortest bodies the sliders make.
const hangingLift = 33 * math.pi / 180;

/// How far (radians) the elbow of such an arm gives sideways: elbows are
/// hinges, the rest of the way is the shoulder's.
const _elbowGive = 10 * math.pi / 180;

// (Quaternion.rotated turns the other way round from the matrix a node
// builds of the same quaternion)
Vector3 _about(Vector3 p, Vector3 pivot, Quaternion q) =>
    pivot + q.asRotationMatrix().transformed(p - pivot);

/// Gives the arms of every key of [clip] ([count] keys) room from the
/// body of the figure under [root] (see the top of this file). [toRest]
/// puts the figure in its resting pose. [head]: false for a move whose
/// hand belongs at the face; [legs]: false for one whose hands lie on the
/// legs. [slack]: this much (metres) of overlap is left as it is: for
/// arms whose hands were placed to touch, so only what cuts in is moved.
/// [evenLegs]: the legs as even tubes even where they were measured in
/// lengths. [dance]: the thighs measured along their length and the
/// fingertips looked at too (the dances; the Character Creator's own, not
/// in Puppet Stage). [hanging]: the sides whose arm just hangs. Where the
/// room it was given lifts it by more than [hangingLift] it is solved
/// again, more closely (what it rests in is told by the body's own turn, and
/// the elbow gives only a little), and the way that lifts it less is kept. Returns whether any key was changed.
bool spaceArms(
  Node root,
  Map<String, Node> joints,
  AnimationClip clip,
  int count,
  void Function() toRest, {
  bool head = true,
  bool legs = true,
  double slack = 0,
  bool evenLegs = false,
  bool held = false,
  bool dance = false,
  Set<String> hanging = const {},
}) {
  if (count < 1 || joints['hips'] == null) return false;
  Channel? turning(Node? n) {
    if (n == null) return null;
    for (final ch in clip.channels) {
      if (ch.target == n && ch.path == AnimPath.rotation) return ch;
    }
    return null;
  }

  final arms = [
    for (final side in ['L', 'R'])
      if (joints['upperArm$side'] != null &&
          joints['lowerArm$side'] != null &&
          joints['hand$side'] != null &&
          turning(joints['upperArm$side']) != null)
        side,
  ];
  if (arms.isEmpty) return false;
  final was = {for (final e in joints.entries) e.key: e.value.rotation.clone()};
  final at = joints['hips']!.position.clone();
  final known = dance ? _closeRooms : _rooms;
  var room = known[root];
  toRest();
  final rest = _worlds(root);
  if (room == null) {
    room = _measure(root, rest, dance: dance);
    known[root] = room;
  }
  if (room.slabs.isEmpty) {
    for (final e in was.entries) {
      joints[e.key]!.rotation = e.value;
    }
    joints['hips']!.position = at;
    return false;
  }
  final gap = 0.012 * room.size;
  List<(Vector3, double)> points(
    Vector3 elbow,
    Vector3 wrist, [
    _Open? f,
    Vector3? way,
  ]) => _points(room!, elbow, wrist, gap, f, way);
  // (A hand laid on a cheek is bent up from its fore arm: straight on from
  // it would be in the throat.)
  Vector3? wayOf(Map<String, Matrix4> w, String side) =>
      slack > 0 ? _openOf(w['hand$side']!, side).along : null;
  // (Where a hand is placed, or [held] by a ledge, it is where it belongs.)
  final tips = !held && slack == 0 && room.legs.isNotEmpty;
  _standing(room, rest);
  var changed = false;
  final loop = clip.loop && count > 2;
  final n = loop ? count - 1 : count;
  // How far a point of one arm is in the other's fore arm and hand, with
  // the way out.
  (double, Vector3) inArm(Vector3 p, double r, Vector3 elbow, Vector3 tip) {
    final ab = tip - elbow;
    final t = ((p - elbow).dot(ab) / ab.length2).clamp(0.0, 1.0);
    final c = elbow + ab * t;
    final d = (p - c).length;
    return (room!.arm + r - d, d > 1e-6 ? (p - c) / d : Vector3.zero());
  }

  // Placed hands lie on each other: what the two arms touch by is as they
  // were posed, not as the first of them stands once it has given way, and
  // each gives way to the other (twice round).
  final placed = slack > 0 && arms.length == 2;
  final touching = <(String, int), List<double>>{};
  if (placed) {
    for (var i = 0; i < count; i++) {
      clip.apply(turning(joints['upperArmL'])!.times[i]);
      final w = _worlds(root);
      for (final (side, other) in const [('L', 'R'), ('R', 'L')]) {
        final e = w['lowerArm$side']!.getTranslation();
        final h = w['hand$side']!.getTranslation();
        final oe = w['lowerArm$other']!.getTranslation();
        final oh = w['hand$other']!.getTranslation();
        final tip = oh + (oh - oe).normalized() * room.hand;
        touching[(side, i)] = [
          for (final (p, r) in points(e, h, null, wayOf(w, side)))
            math.max(0.0, inArm(p, r, oe, tip).$1),
        ];
      }
    }
  }
  for (final side in placed ? [...arms, ...arms] : arms) {
    final upper = joints['upperArm$side']!, lower = joints['lowerArm$side']!;
    final upperTurn = turning(upper)!, lowerTurn = turning(lower);
    final shoulderFix = List.generate(count, (_) => Quaternion.identity());
    final foreFix = List.generate(count, (_) => Quaternion.identity());
    final upperWas = <Quaternion>[], lowerWas = <Quaternion>[];
    final upperWorld = <Quaternion>[], lowerWorld = <Quaternion>[];
    // How far each key's arm is lifted, shoulder to wrist.
    final lifts = List.filled(count, 0.0);
    var any = false;
    // Looked at closely, a key starts from the room the one before it was
    // given (fading), so an arm that could go either way round the body
    // does not jump from the one to the other; a loop starts with that of
    // its last keys.
    var lastCs = Quaternion.identity(), lastCf = Quaternion.identity();
    Quaternion fading(Quaternion q) {
      const k = 0.75;
      final s = q.w < 0 ? -1.0 : 1.0;
      return Quaternion(
        q.x * s * k,
        q.y * s * k,
        q.z * s * k,
        1 - k + q.w * s * k,
      )..normalize();
    }

    // ([hung]: the closer look at an arm that hangs)
    void solve({required bool hung}) {
      for (var j = dance && loop ? -8 : 0; j < count; j++) {
        final i = j < 0 ? (j % n + n) % n : j;
        clip.apply(upperTurn.times[i]);
        final w = _worlds(root);
        if (j >= 0) {
          upperWas.add(upper.rotation.clone());
          lowerWas.add(lower.rotation.clone());
          upperWorld.add(_rotationOf(w['upperArm$side']!));
          lowerWorld.add(_rotationOf(w['lowerArm$side']!));
        }
        final shoulder = w['upperArm$side']!.getTranslation();
        var elbow = w['lowerArm$side']!.getTranslation();
        var wrist = w['hand$side']!.getTranslation();
        var open = tips ? _openOf(w['hand$side']!, side) : null;
        var way = wayOf(w, side);
        var cs = Quaternion.identity(), cf = Quaternion.identity();
        var bestCs = cs, bestCf = cf, best = double.infinity;
        // The other fore arm and hand: an arm given room from the body is
        // not sent into them (what the two arms overlap as posed stays).
        final other = side == 'L' ? 'R' : 'L';
        final oe = w['lowerArm$other']?.getTranslation();
        final ow = w['hand$other']?.getTranslation();
        final ot = oe == null || ow == null
            ? null
            : ow + (ow - oe).normalized() * room!.hand;
        (double, Vector3) inOther(Vector3 p, double r) {
          if (oe == null || ot == null) return (0, Vector3.zero());
          return inArm(p, r, oe, ot);
        }

        final posed =
            touching[(side, i)] ??
            [
              for (final (p, r) in points(elbow, wrist, open, way))
                math.max(0.0, inOther(p, r).$1),
            ];
        // (folded arms: one near enough to be pushed into the other)
        final crossed = points(
          elbow,
          wrist,
        ).any((at) => inOther(at.$1, at.$2 + 0.04 * room!.size).$1 > 0);
        if (dance) {
          final s = fading(lastCs), f = fading(lastCf);
          if (s.w < 0.999998 || f.w < 0.999998) {
            // (the fore arm's turn is the whole of it, the shoulder's too)
            final e = _about(elbow, shoulder, s);
            wrist = e + f.asRotationMatrix().transformed(wrist - elbow);
            elbow = e;
            (cs, cf) = (s, f);
            any = true;
          }
        }
        for (var step = 0; step < 24; step++) {
          var worst = 0.003 * room!.size;
          Vector3? out, where;
          var which = 0;
          for (final (k, (p, r)) in points(elbow, wrist, open, way).indexed) {
            for (final (part, depth, normal) in _depths(
              room,
              w,
              p,
              r,
              head: head,
              legs: legs,
              evenLegs: evenLegs,
              // (arms crossed over each other rest on the ribs under it)
              bust: placed && !crossed,
            )) {
              // (a hand that hangs is seen: only a sleeve rests in a jacket)
              final over =
                  (hung && k > 2
                      ? depth - gap
                      : room.over(
                          '$side$k$part',
                          depth,
                          normal,
                          hung ? w[_jointOf(part)] : null,
                        )) -
                  slack;
              if (over > worst) {
                (worst, out, where, which) = (over, normal, p, k);
              }
            }
            if (k > 0 && (step > 0 || placed)) {
              final (depth, normal) = inOther(p, r);
              final over = depth - posed[k];
              if (over > worst) {
                (worst, out, where, which) = (over, normal, p, k);
              }
            }
          }
          // (the best of the steps is kept: an arm caught between two
          // parts can be pushed from one into the other)
          if (out == null || where == null) {
            (bestCs, bestCf) = (cs, cf);
            break;
          }
          if (worst < best) (best, bestCs, bestCf) = (worst, cs, cf);
          if (step == 23) break;
          Quaternion? turn(Vector3 pivot, double share, double most) {
            final arm = where! - pivot;
            final axis = arm.cross(out!);
            if (axis.length < 1e-6 || arm.length < 1e-4) return null;
            return Quaternion.axisAngle(
              axis.normalized(),
              math.min(worst * share / arm.length, most),
            );
          }

          final stiff = hung && _angle(cs.inverted() * cf) >= _elbowGive;
          final s = turn(shoulder, which == 0 || stiff ? 1.0 : 0.5, 0.07);
          if (s != null) {
            elbow = _about(elbow, shoulder, s);
            wrist = _about(wrist, shoulder, s);
            where = _about(where, shoulder, s);
            if (open != null) open = _turned(open, s);
            if (way != null) way = _about(way, Vector3.zero(), s);
            cs = s * cs;
            cf = s * cf;
          }
          if (which > 0 && lowerTurn != null && !stiff) {
            final e = turn(elbow, 0.7, 0.12);
            if (e != null) {
              wrist = _about(wrist, elbow, e);
              if (open != null) open = _turned(open, e);
              if (way != null) way = _about(way, Vector3.zero(), e);
              cf = e * cf;
            }
          }
          any = true;
        }
        (lastCs, lastCf) = (bestCs, bestCf);
        final fore =
            w['hand$side']!.getTranslation() -
            w['lowerArm$side']!.getTranslation();
        final arm = w['hand$side']!.getTranslation() - shoulder;
        final given =
            bestCs.asRotationMatrix().transformed(arm - fore) +
            bestCf.asRotationMatrix().transformed(fore);
        lifts[i] = arm.angleTo(given);
        shoulderFix[i] = bestCs;
        foreFix[i] = bestCf;
      }
    }

    solve(hung: false);
    if (hanging.contains(side) && lifts.reduce(math.max) > hangingLift) {
      final cs = List.of(shoulderFix), cf = List.of(foreFix);
      final most = lifts.reduce(math.max);
      for (final l in [upperWas, lowerWas, upperWorld, lowerWorld]) {
        l.clear();
      }
      solve(hung: true);
      if (lifts.reduce(math.max) >= most) {
        shoulderFix.setAll(0, cs);
        foreFix.setAll(0, cf);
      }
    }
    if (!any) continue;
    changed = true;
    // Eased over the keys either side, so the arm does not twitch where
    // it starts to be moved.
    Quaternion eased(List<Quaternion> q, int i) {
      Quaternion get(int j) =>
          q[loop ? (j % n + n) % n : j.clamp(0, count - 1)];
      final a = get(i - 1), b = get(i), c = get(i + 1);
      double dot(Quaternion p) => p.x * b.x + p.y * b.y + p.z * b.z + p.w * b.w;
      final sa = dot(a) < 0 ? -1.0 : 1.0, sc = dot(c) < 0 ? -1.0 : 1.0;
      final mean = Quaternion(
        sa * a.x + 2 * b.x + sc * c.x,
        sa * a.y + 2 * b.y + sc * c.y,
        sa * a.z + 2 * b.z + sc * c.z,
        sa * a.w + 2 * b.w + sc * c.w,
      )..normalize();
      // (a key keeps all the room it needed: only its neighbours ease)
      return mean.w.abs() < b.w.abs() ? mean : b;
    }

    void write(Float32List values, int i, Quaternion q) {
      values[i * 4] = q.x;
      values[i * 4 + 1] = q.y;
      values[i * 4 + 2] = q.z;
      values[i * 4 + 3] = q.w;
    }

    // (twice: the room is given and taken away over a few keys)
    var sf = shoulderFix, ff = foreFix;
    for (var pass = 0; pass < 2; pass++) {
      sf = [for (var i = 0; i < count; i++) eased(sf, i)];
      ff = [for (var i = 0; i < count; i++) eased(ff, i)];
    }
    for (var i = 0; i < count; i++) {
      final k = loop && i == count - 1 ? 0 : i;
      final cs = sf[k], cf = ff[k];
      // Parent's world turn, from the joint's own before and after.
      final uw = upperWorld[k], lw = lowerWorld[k];
      final newUpperWorld = cs * uw;
      write(
        upperTurn.values,
        i,
        (upperWas[k] * uw.inverted() * newUpperWorld)..normalize(),
      );
      if (lowerTurn != null) {
        write(
          lowerTurn.values,
          i,
          (newUpperWorld.inverted() * (cf * lw))..normalize(),
        );
      }
    }
  }
  for (final e in was.entries) {
    joints[e.key]!.rotation = e.value;
  }
  joints['hips']!.position = at;
  return changed;
}
