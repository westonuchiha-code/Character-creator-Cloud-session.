// Blood on a character (or paint, or mud): a second set of texture
// coordinates over a whole body and everything it wears, laid out by the
// body's parts, so one set of pictures goes on every character, every
// garment, both creators' bodies, and stays where it is as they move.
//
// It is worked out from where a corner is on the skeleton at rest, never
// from its own picture: a body's shape, its clothes and its face picture
// can change under it. The pictures are vfx_kit's body blood.
import 'dart:math' as math;
import 'dart:typed_data';

/// The joint that holds corner [i] most.
int mainJointOf(List<int> joints, List<double> weights, int i) {
  var best = 0;
  for (var k = 1; k < 4; k++) {
    if (weights[i * 4 + k] > weights[i * 4 + best]) best = k;
  }
  return joints[i * 4 + best];
}

/// The pictures' side, texels.
const bodyBloodSize = 512;

/// Each part's place in the pictures, texels: across it is once round
/// the part in `around` texels, then the start again (a quarter turn or
/// so), for the faces over the join.
const bodyBloodCells = <String, ({int x, int y, int w, int h, int around})>{
  'torso': (x: 0, y: 0, w: 240, h: 256, around: 192),
  'head': (x: 0, y: 256, w: 240, h: 144, around: 192),
  'footL': (x: 0, y: 400, w: 120, h: 112, around: 96),
  'footR': (x: 120, y: 400, w: 120, h: 112, around: 96),
  'legL': (x: 240, y: 0, w: 136, h: 240, around: 108),
  'legR': (x: 376, y: 0, w: 136, h: 240, around: 108),
  'armL': (x: 240, y: 240, w: 136, h: 160, around: 108),
  'armR': (x: 376, y: 240, w: 136, h: 160, around: 108),
  'handL': (x: 240, y: 400, w: 136, h: 112, around: 108),
  'handR': (x: 376, y: 400, w: 136, h: 112, around: 108),
};

/// How far down the head's place the brows, the eyes and the mouth are,
/// on every character.
const bodyBloodFace = (brows: 0.48, eyes: 0.6, mouth: 0.739);
final _faceRows = [
  bodyBloodFace.brows,
  bodyBloodFace.eyes,
  bodyBloodFace.mouth,
];

/// The part a joint's corners are on.
String? bodyBloodPart(String joint) {
  final side = joint.endsWith('L') ? 'L' : 'R';
  return switch (joint) {
    'hips' || 'spine' || 'chest' || 'neck' => 'torso',
    'head' => 'head',
    'upperArmL' || 'lowerArmL' || 'upperArmR' || 'lowerArmR' => 'arm$side',
    'handL' || 'handR' => 'hand$side',
    'upperLegL' || 'lowerLegL' || 'upperLegR' || 'lowerLegR' => 'leg$side',
    'footL' || 'footR' => 'foot$side',
    _ => null,
  };
}

/// A place or a direction: x, y, z, metres.
typedef BodyPoint = (double, double, double);
typedef _V = BodyPoint;
_V _sub(_V a, _V b) => (a.$1 - b.$1, a.$2 - b.$2, a.$3 - b.$3);
double _dot(_V a, _V b) => a.$1 * b.$1 + a.$2 * b.$2 + a.$3 * b.$3;
_V _along(_V a, _V d, double k) =>
    (a.$1 + d.$1 * k, a.$2 + d.$2 * k, a.$3 + d.$3 * k);
_V _cross(_V a, _V b) => (
  a.$2 * b.$3 - a.$3 * b.$2,
  a.$3 * b.$1 - a.$1 * b.$3,
  a.$1 * b.$2 - a.$2 * b.$1,
);
_V _unit(_V a) {
  final l = math.sqrt(_dot(a, a));
  return l < 1e-9 ? (0, 1, 0) : (a.$1 / l, a.$2 / l, a.$3 / l);
}

// A part's line: from its top down, how long, which way its middle looks.
class _Axis {
  _Axis(this.from, _V to, _V front, {this.ball = false})
    : way = _unit(_sub(to, from)),
      long = math.sqrt(_dot(_sub(to, from), _sub(to, from))) {
    this.front = _unit(_along(front, way, -_dot(front, way)));
    side = _cross(way, this.front);
  }
  final _V from, way;
  final double long;

  /// A head: down it is by the angle from its crown, not the height.
  final bool ball;
  late final _V front, side;

  /// Turns round it from the front (-0.5..0.5) and how far down (0..1).
  (double, double) at(_V p) {
    final d = _sub(p, from);
    final f = _dot(d, front), s = _dot(d, side), t = _dot(d, way);
    final turn = math.atan2(s, f) / (2 * math.pi);
    if (!ball) return (turn, t / long);
    final out = math.sqrt(f * f + s * s), up = long / 2 - t;
    return (turn, math.atan2(out, up) / math.pi);
  }
}

/// A mesh laid out in the blood pictures: which corner of the mesh each
/// of its corners is (a corner on a join is there twice), their places
/// in the pictures, and its triangles.
class BodyBloodMesh {
  const BodyBloodMesh(this.from, this.uvs, this.indices, this.parts);
  final List<int> from;
  final Float32List uvs;
  final List<int> indices;

  /// The body parts it is on.
  final Set<String> parts;
}

/// Lays meshes out on one skeleton: [at] gives each joint's place at
/// rest (as the meshes are bound), by the names every character has;
/// [headTop] the top of the head; [eyes] the front of the face between
/// the eyes and [mouth] how far under that the mouth is, [brows] how far
/// over it the brows are (null: where a base character has them).
class BodyBloodMap {
  BodyBloodMap(
    Map<String, BodyPoint> at, {
    BodyPoint? headTop,
    BodyPoint? eyes,
    double? mouth,
    double? brows,
  }) {
    final hips = at['hips']!, neck = at['neck']!, head = at['head']!;
    final foot = at['footL']!;
    final leg = hips.$2 - foot.$2;
    final top = headTop ?? (head.$1, head.$2 + leg * 0.35, head.$3);
    _axes['torso'] = _Axis(
      (0, neck.$2 + leg * 0.05, (hips.$3 + neck.$3) / 2),
      (0, hips.$2 - leg * 0.62, (hips.$3 + neck.$3) / 2),
      (0, 0, 1),
    );
    _axes['head'] = _Axis((0, top.$2, top.$3), (0, head.$2, top.$3), (
      0,
      0,
      1,
    ), ball: true);
    if (eyes != null && mouth != null) {
      final head = _axes['head']!;
      double row(double up) => head.at((eyes.$1, eyes.$2 + up, eyes.$3)).$2;
      final e = row(0), m = row(-mouth), b = row(brows ?? 0.3 * mouth);
      if (b > 0.1 && e > b + 0.02 && m > e + 0.02 && m < 0.95) {
        _face = [b, e, m];
      }
    }
    for (final s in const ['L', 'R']) {
      final out = (s == 'L' ? 1.0 : -1.0, 0.0, 0.0);
      final shoulder = at['upperArm$s']!, wrist = at['hand$s']!;
      final arm = _sub(wrist, shoulder), fore = _sub(wrist, at['lowerArm$s']!);
      _axes['arm$s'] = _Axis(_along(shoulder, arm, -0.12), wrist, out);
      _axes['hand$s'] = _Axis(wrist, _along(wrist, fore, 0.9), out);
      final hip = at['upperLeg$s']!, ankle = at['foot$s']!;
      final shin = at['lowerLeg$s']!.$2 - ankle.$2;
      _axes['leg$s'] = _Axis(
        hip,
        (ankle.$1, ankle.$2 * 0.6, ankle.$3),
        (0, 0, 1),
      );
      _axes['foot$s'] = _Axis(
        (ankle.$1, ankle.$2 * 0.45, ankle.$3 - shin * 0.3),
        (ankle.$1, ankle.$2 * 0.45, ankle.$3 + shin * 0.75),
        (0, 1, 0),
      );
    }
  }

  final _axes = <String, _Axis>{};

  /// How far down this head its brows, eyes and mouth are.
  List<double>? _face;

  /// How far down the pictures a place [down] this head goes: every
  /// face's brows, eyes and mouth at the same rows.
  double _onFace(double down) {
    final f = _face;
    if (f == null) return down;
    var a = 0.0, ta = 0.0;
    for (final (i, b) in [...f, 1.0].indexed) {
      final tb = i < 3 ? _faceRows[i] : 1.0;
      if (down <= b || i == 3) return ta + (down - a) / (b - a) * (tb - ta);
      (a, ta) = (b, tb);
    }
    return down;
  }

  /// Where a corner on [part] is in the pictures (0..1), [turns] round
  /// already unwrapped.
  static (double, double) _place(String part, double turns, double down) {
    final c = bodyBloodCells[part]!;
    // (Half a texel in, so a picture drawn soft takes nothing from the
    // part beside it.)
    final u = c.x + ((0.5 + turns) * c.around).clamp(0.5, c.w - 0.5);
    final v = c.y + (down * c.h).clamp(0.5, c.h - 0.5);
    return (u / bodyBloodSize, v / bodyBloodSize);
  }

  /// Lays out the mesh of [indices] whose corners are at [positions] and
  /// held most by the joint [jointOf] names (one of the 17).
  BodyBloodMesh lay(
    List<double> positions,
    List<int> indices,
    String Function(int corner) jointOf,
  ) {
    final n = positions.length ~/ 3;
    final from = List<int>.generate(n, (i) => i);
    final uvs = <double>[for (var i = 0; i < n * 2; i++) -1];
    final said = <int, (String, int)>{};
    final more = <(int, String, int), int>{};
    final out = <int>[];
    final used = <String>{};
    for (var t = 0; t + 2 < indices.length; t += 3) {
      final tri = [indices[t], indices[t + 1], indices[t + 2]];
      final on = [for (final i in tri) bodyBloodPart(jointOf(i)) ?? 'torso'];
      // (Where two parts meet a face is on the one most of it is on.)
      final part = on[1] == on[2] ? on[1] : on[0];
      used.add(part);
      final axis = _axes[part]!;
      final at = [
        for (final i in tri)
          axis.at((
            positions[i * 3],
            positions[i * 3 + 1],
            positions[i * 3 + 2],
          )),
      ];
      if (part == 'head') {
        for (var k = 0; k < 3; k++) {
          at[k] = (at[k].$1, _onFace(at[k].$2));
        }
      }
      final hi = at.map((a) => a.$1).reduce(math.max);
      for (var k = 0; k < 3; k++) {
        // (Over the join at the back: on past the end of the turn.)
        final wrap = hi - at[k].$1 > 0.5 ? 1 : 0;
        final i = tri[k], key = (part, wrap);
        final (u, v) = _place(part, at[k].$1 + wrap, at[k].$2);
        final own = said[i];
        if (own == null) {
          said[i] = key;
          uvs[i * 2] = u;
          uvs[i * 2 + 1] = v;
          out.add(i);
        } else if (own == key) {
          out.add(i);
        } else {
          out.add(
            more.putIfAbsent((i, part, wrap), () {
              from.add(i);
              uvs.addAll([u, v]);
              return from.length - 1;
            }),
          );
        }
      }
    }
    for (var i = 0; i < uvs.length; i++) {
      if (uvs[i] < 0) uvs[i] = 0.5 / bodyBloodSize;
    }
    return BodyBloodMesh(from, Float32List.fromList(uvs), out, used);
  }
}
