// Room between the legs in a dance. The dances were measured, and their
// clean-up fitted, on one figure; on another (wide trousers, big shoes,
// other leg lengths) the same angles put a raised shin through the leg
// that stands. Here every key of a dance is checked on the figure it is
// built for, with its own legs and shoes (measured from its skin):
//
//  * Where both feet are down and the legs cut into each other, the whole
//    dance is danced with the feet that much further apart: one turn at
//    the hips for all of it, so no planted foot starts to slide.
//  * Where a lifted leg is in the other one, it is turned at the hip just
//    far enough to clear it. The turns are solved together round the loop
//    and kept small and even from key to key, so the leg does not twitch,
//    and a foot that is down stays where it is.
//
// The arms have theirs in spacing.dart.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';

import 'skin_bones.dart';

/// One leg part: a ball swept from [a] to [b] in its joint's frame.
class _Limb {
  _Limb(this.joint, this.a, this.b, this.r);
  final int joint; // 0 thigh, 1 shin, 2 foot
  final Vector3 a, b;
  final double r;
}

class _Legs {
  final limbs = <List<_Limb>>[[], []];

  /// The corners of each sole, in the foot's frame.
  final soles = <List<Vector3>>[[], []];

  /// What each pair of parts overlaps standing (it is not a fault).
  final resting = <double>[];
  double size = 1;
}

final _measured = Expando<_Legs>();

const _names = ['upperLeg', 'lowerLeg', 'foot'];
const _sides = ['L', 'R'];

double _share(List<double> v, double share) {
  v.sort();
  return v[((v.length - 1) * share).round()];
}

/// The world place of every joint under [root].
Map<String, Matrix4> _worlds(Node root) {
  final out = <String, Matrix4>{};
  for (final child in root.children) {
    child.visit(Matrix4.identity(), (n, w) {
      if (n.name.isNotEmpty) out[n.name] = w.clone();
    });
  }
  return out;
}

/// Measures the legs of the figure under [root], standing at [rest].
_Legs? _measure(Node root, Map<String, Matrix4> rest) {
  final legs = _Legs()..size = rest['hips']!.getTranslation().y / 0.865;
  final by = <String, List<Vector3>>{};
  for (final n in root.children) {
    final skin = n.skin;
    if (skin == null || n.mesh == null) continue;
    final p = skin.bindPositions;
    for (var v = 0; v < p.length ~/ 3; v++) {
      var best = 0;
      for (var k = 1; k < 4; k++) {
        if (skin.weights[v * 4 + k] > skin.weights[v * 4 + best]) best = k;
      }
      if (skin.weights[v * 4 + best] < 0.5) continue;
      (by[boneAt(skin, v * 4 + best).name] ??= []).add(
        Vector3(p[v * 3], p[v * 3 + 1], p[v * 3 + 2]),
      );
    }
  }
  for (final (s, side) in _sides.indexed) {
    for (var j = 0; j < 2; j++) {
      final w = rest['${_names[j]}$side'];
      final end = rest['${_names[j + 1]}$side']?.getTranslation();
      final verts = by['${_names[j]}$side'];
      if (w == null || end == null || verts == null || verts.length < 6) {
        return null;
      }
      final at = w.getTranslation(), along = end - at;
      // The leg as wide as its cloth is, in three lengths (flared, tapered
      // and turned-up legs are not one width).
      final wide = [<double>[], <double>[], <double>[]];
      final all = <double>[];
      for (final v in verts) {
        final t = ((v - at).dot(along) / along.length2).clamp(0.0, 1.0);
        final d = (v - (at + along * t)).length;
        all.add(d);
        wide[math.min(2, (t * 3).floor())].add(d);
      }
      final back = Matrix4.inverted(w);
      for (var k = j == 0 ? 1 : 0; k < 3; k++) {
        legs.limbs[s].add(
          _Limb(
            j,
            back.transformed3(at + along * (k / 3)),
            back.transformed3(at + along * ((k + 1) / 3)),
            // (a length with next to no points of its own: the leg's)
            _share(wide[k].length < 4 ? all : wide[k], 0.6) * 0.94,
          ),
        );
      }
    }
    final w = rest['foot$side'], verts = by['foot$side'];
    if (w == null || verts == null || verts.length < 6) return null;
    final back = Matrix4.inverted(w);
    final local = [for (final v in verts) back.transformed3(v)];
    double at(double Function(Vector3) f, double share) =>
        _share([for (final v in local) f(v)], share);
    final x0 = at((v) => v.x, 0.05), x1 = at((v) => v.x, 0.95);
    final z0 = at((v) => v.z, 0.03), z1 = at((v) => v.z, 0.97);
    final y = (at((v) => v.y, 0.05) + at((v) => v.y, 0.7)) / 2;
    final r = (x1 - x0) / 2 * 0.9;
    final y0 = at((v) => v.y, 0);
    legs.soles[s].addAll([
      for (final x in [x0, x1])
        for (final z in [z0, z1]) Vector3(x, y0, z),
    ]);
    legs.limbs[s].add(
      _Limb(
        2,
        Vector3((x0 + x1) / 2, y, math.min(z0 + r, (z0 + z1) / 2)),
        Vector3((x0 + x1) / 2, y, math.max(z1 - r, (z0 + z1) / 2)),
        r,
      ),
    );
  }
  return legs;
}

/// How near the segments of [p] at [i] and of [q] at [j] come (six
/// numbers each: the two ends).
double _apart(Float64List p, int i, Float64List q, int j) {
  final d1x = p[i + 3] - p[i], d1y = p[i + 4] - p[i + 1];
  final d1z = p[i + 5] - p[i + 2];
  final d2x = q[j + 3] - q[j], d2y = q[j + 4] - q[j + 1];
  final d2z = q[j + 5] - q[j + 2];
  final rx = p[i] - q[j], ry = p[i + 1] - q[j + 1], rz = p[i + 2] - q[j + 2];
  final a = d1x * d1x + d1y * d1y + d1z * d1z;
  final e = d2x * d2x + d2y * d2y + d2z * d2z;
  if (a < 1e-12 || e < 1e-12) return math.sqrt(rx * rx + ry * ry + rz * rz);
  final f = d2x * rx + d2y * ry + d2z * rz;
  final c = d1x * rx + d1y * ry + d1z * rz;
  final b = d1x * d2x + d1y * d2y + d1z * d2z, den = a * e - b * b;
  double unit(double v) => v < 0 ? 0 : (v > 1 ? 1 : v);
  var s = den > 1e-12 ? unit((b * f - c * e) / den) : 0.0;
  var t = (b * s + f) / e;
  if (t < 0) {
    t = 0;
    s = unit(-c / a);
  } else if (t > 1) {
    t = 1;
    s = unit((b - c) / a);
  }
  final x = rx + d1x * s - d2x * t, y = ry + d1y * s - d2y * t;
  final z = rz + d1z * s - d2z * t;
  return math.sqrt(x * x + y * y + z * z);
}

/// A leg as one key poses it: its hip and the turns of its three joints,
/// all in the world.
class _Posed {
  _Posed(this.hip, this.at, this.turn);
  final Vector3 hip;
  final List<Vector3> at;
  final List<Quaternion> turn;

  /// The ends of its parts from the hip, as posed, then the corners of
  /// its sole.
  late Float64List ends;

  void lay(List<_Limb> limbs, List<Vector3> sole) {
    ends = Float64List(limbs.length * 6 + sole.length * 3);
    for (final (i, v) in sole.indexed) {
      ends.setAll(
        limbs.length * 6 + i * 3,
        (at[2] - hip + _rot(turn[2], v)).storage,
      );
    }
    for (final (i, l) in limbs.indexed) {
      for (final (k, e) in [l.a, l.b].indexed) {
        final v = at[l.joint] - hip + _rot(turn[l.joint], e);
        ends.setAll(i * 6 + k * 3, v.storage);
      }
    }
  }

  /// Its parts' ends in the world, the whole leg turned by [q] about the
  /// hip, into [out].
  Float64List parts(Quaternion q, Float64List out) {
    final x = q.x, y = q.y, z = q.z, w = q.w;
    for (var i = 0; i < ends.length; i += 3) {
      final vx = ends[i], vy = ends[i + 1], vz = ends[i + 2];
      final tx = 2 * (y * vz - z * vy), ty = 2 * (z * vx - x * vz);
      final tz = 2 * (x * vy - y * vx);
      out[i] = hip.x + vx + w * tx + y * tz - z * ty;
      out[i + 1] = hip.y + vy + w * ty + z * tx - x * tz;
      out[i + 2] = hip.z + vz + w * tz + x * ty - y * tx;
    }
    return out;
  }
}

/// The turn in the world place [w].
Quaternion _turnIn(Matrix4 w) {
  final r = w.getRotation();
  final k = r.getColumn(0).length;
  if (k > 0) r.scale(1 / k);
  return Quaternion.fromRotation(r)..normalize();
}

/// [v] turned by [q].
Vector3 _rot(Quaternion q, Vector3 v) {
  final u = Vector3(q.x, q.y, q.z);
  final t = u.cross(v) * 2.0;
  return v + t * q.w + u.cross(t);
}

Quaternion _turnOf(List<double> v) {
  final axis = Vector3(v[0], v[1], v[2]);
  final a = axis.length;
  return a < 1e-9 ? Quaternion.identity() : Quaternion.axisAngle(axis / a, a);
}

/// Gives the legs of every key of the dance [clip] ([count] keys) room
/// from each other on the figure under [root] (see the top of this file).
/// [toRest] puts the figure in its resting pose. Returns whether any key
/// was changed.
bool spaceDanceLegs(
  Node root,
  Map<String, Node> joints,
  AnimationClip clip,
  int count,
  void Function() toRest,
) {
  if (count < 3 || joints['hips'] == null) return false;
  Channel? turning(String name) {
    for (final ch in clip.channels) {
      if (ch.target == joints[name] && ch.path == AnimPath.rotation) return ch;
    }
    return null;
  }

  final upper = [for (final s in _sides) turning('upperLeg$s')];
  final feet = [for (final s in _sides) turning('foot$s')];
  if (upper.contains(null) || feet.contains(null)) return false;
  if (upper.any((c) => c!.times.length != count)) return false;
  if (feet.any((c) => c!.times.length != count)) return false;
  final was = {for (final e in joints.entries) e.key: e.value.rotation.clone()};
  final hipsAt = joints['hips']!.position.clone();
  void putBack() {
    for (final e in was.entries) {
      joints[e.key]!.rotation = e.value;
    }
    joints['hips']!.position = hipsAt;
  }

  _Posed posed(Map<String, Matrix4> w, String side) => _Posed(
    w['upperLeg$side']!.getTranslation(),
    [for (final n in _names) w['$n$side']!.getTranslation()],
    [for (final n in _names) _turnIn(w['$n$side']!)],
  );

  toRest();
  final rest = _worlds(root);
  final legs = _measured[root] ??= _measure(root, rest) ?? _Legs();
  if (legs.limbs.any((l) => l.length < 4)) {
    putBack();
    return false;
  }
  final same = Quaternion.identity();
  final (la, lb) = (legs.limbs[0], legs.limbs[1]);
  final pairs = [
    for (final (i, a) in la.indexed)
      for (final (j, b) in lb.indexed)
        if (a.joint + b.joint > 0) (i * 6, j * 6, a.r + b.r),
  ];
  final bufL = Float64List(la.length * 6 + 12);
  final bufR = Float64List(lb.length * 6 + 12);
  if (legs.resting.isEmpty) {
    final l = (posed(rest, 'L')..lay(la, legs.soles[0])).parts(same, bufL);
    final r = (posed(rest, 'R')..lay(lb, legs.soles[1])).parts(same, bufR);
    for (final (i, j, wide) in pairs) {
      legs.resting.add(math.max(0.0, wide - _apart(l, i, r, j)));
    }
  }

  final loop = clip.loop, n = loop ? count - 1 : count;
  final keys = <List<_Posed>>[];
  final hips = <Quaternion>[];
  for (var i = 0; i < n; i++) {
    clip.apply(upper[0]!.times[i]);
    final w = _worlds(root);
    keys.add([
      posed(w, 'L')..lay(la, legs.soles[0]),
      posed(w, 'R')..lay(lb, legs.soles[1]),
    ]);
    hips.add(_turnIn(w['hips']!));
  }
  putBack();

  // How deep the legs are in each other at key [i], the left turned by
  // [ql] and the right by [qr]: the deepest, and the sum of squares.
  (double, double) cut(int i, Quaternion ql, Quaternion qr) {
    final l = keys[i][0].parts(ql, bufL), r = keys[i][1].parts(qr, bufR);
    var worst = 0.0, sum = 0.0;
    for (var k = 0; k < pairs.length; k++) {
      final (a, b, wide) = pairs[k];
      final over = wide - _apart(l, a, r, b) - legs.resting[k];
      if (over <= 0) continue;
      if (over > worst) worst = over;
      sum += over * over;
    }
    return (worst, sum);
  }

  // How high the foot of leg [s] is off its lowest in the dance.
  double low(int i, int s) {
    final foot = legs.limbs[s].last;
    final p = keys[i][s];
    return math.min(
          (p.at[2] + _rot(p.turn[2], foot.a)).y,
          (p.at[2] + _rot(p.turn[2], foot.b)).y,
        ) -
        foot.r;
  }

  final floor = [
    for (var s = 0; s < 2; s++)
      [for (var i = 0; i < n; i++) low(i, s)].reduce(math.min),
  ];
  // (0 on the floor, 1 from 6 cm up)
  final free = [
    for (var i = 0; i < n; i++)
      [
        for (var s = 0; s < 2; s++)
          ((low(i, s) - floor[s]) / legs.size / 0.05 - 0.2).clamp(0.0, 1.0),
      ],
  ];
  final slack = 0.004 * legs.size;
  // How low each sole may go at each key: the floor, or where it was.
  final lowest = [
    for (final k in keys)
      [
        for (var s = 0; s < 2; s++)
          () {
            var y = 0.0;
            final e = k[s].ends;
            for (var c = legs.limbs[s].length * 6 + 1; c < e.length; c += 3) {
              y = math.min(y, k[s].hip.y + e[c]);
            }
            return y;
          }(),
      ],
  ];
  final fix = [
    for (var i = 0; i < n; i++) [Float64List(3), Float64List(3)],
  ];

  // Both feet down and the legs in each other: the feet further apart.
  Quaternion apart(int i, int s, double angle) => _turnOf([
    for (final v in _rot(hips[i], Vector3(0, 0, 1)).storage)
      v * angle * (s == 0 ? 1 : -1),
  ]);
  // (Only for what shows: a turn for the whole dance costs a little slip
  // of the feet where the hips swing.)
  final shows = 0.012 * legs.size;
  var wide = 0.0;
  double grounded(double angle) {
    var sum = 0.0;
    for (var i = 0; i < n; i++) {
      if (free[i][0] > 0.5 || free[i][1] > 0.5) continue;
      final d = cut(i, apart(i, 0, angle), apart(i, 1, angle)).$1;
      if (d > shows) sum += d - shows;
    }
    return sum;
  }

  // Whether the feet can be [angle] further apart: with the hips leaning
  // over, or swinging, the same turn can put a sole in the floor or make a
  // planted foot slip, which is no better than the legs touching.
  double slip(double angle) {
    var sum = 0.0;
    for (var s = 0; s < 2; s++) {
      final foot = legs.limbs[s].length * 6 - 6;
      final buf = s == 0 ? bufL : bufR;
      double? x, z;
      for (var i = 0; i < n; i++) {
        if (free[i][s] > 0.2) {
          x = z = null;
          continue;
        }
        keys[i][s].parts(apart(i, s, angle), buf);
        final (nx, nz) = (buf[foot], buf[foot + 2]);
        if (x != null && z != null) {
          sum += math.sqrt((nx - x) * (nx - x) + (nz - z) * (nz - z));
        }
        (x, z) = (nx, nz);
      }
    }
    return sum;
  }

  bool stands(double angle) {
    for (var i = 0; i < n; i++) {
      for (var s = 0; s < 2; s++) {
        final out = keys[i][s].parts(apart(i, s, angle), s == 0 ? bufL : bufR);
        for (var e = legs.limbs[s].length * 6 + 1; e < out.length; e += 3) {
          if (out[e] < lowest[i][s] - 0.003 * legs.size) return false;
        }
      }
    }
    return slip(angle) <= slip(0) * 1.05 + 0.02 * legs.size;
  }

  const most = 5 * math.pi / 180;
  final asMade = grounded(0);
  if (asMade > 0) {
    var best = asMade;
    for (var a = most / 10; a <= most + 1e-9; a += most / 10) {
      if (!stands(a)) break;
      final now = grounded(a);
      // (only as far as it still helps)
      if (now < best * 0.93) (best, wide) = (now, a);
      if (now <= 0) break;
    }
  }

  // A lifted leg in the other: turned at the hip, all keys together.
  Quaternion whole(int i, int s) => _turnOf(fix[i][s]) * apart(i, s, wide);
  final hit = [
    for (var i = 0; i < n; i++) cut(i, whole(i, 0), whole(i, 1)).$1 > slack,
  ];
  final lifted = [
    for (var i = 0; i < n; i++)
      hit[i] && (free[i][0] > 0.3 || free[i][1] > 0.3),
  ];
  final any = lifted.contains(true);
  if (any) {
    const reach = 7; // keys either side a turn is eased over
    final live = [
      for (var i = 0; i < n; i++)
        [
          for (var d = -reach; d <= reach; d++)
            loop ? (i + d + n) % n : (i + d).clamp(0, n - 1),
        ].any((k) => lifted[k]),
    ];
    const limit = 50 * math.pi / 180;
    int prev(int i) => loop ? (i + n - 1) % n : math.max(0, i - 1);
    int next(int i) => loop ? (i + 1) % n : math.min(n - 1, i + 1);

    // What key [i] costs: the legs in each other, the size of the turns,
    // a foot lower than it was (nothing through the floor).
    double costAt(int i) {
      final q = [whole(i, 0), whole(i, 1)];
      var sum = cut(i, q[0], q[1]).$2 / (legs.size * legs.size) * 900;
      for (var s = 0; s < 2; s++) {
        final v = fix[i][s];
        final stand = 6.0 * (1 - free[i][s]);
        for (var k = 0; k < 3; k++) {
          sum += v[k] * v[k] * (0.04 + stand);
        }
        // (cut has just laid both legs out; the foot is the last part)
        final p = keys[i][s], out = s == 0 ? bufL : bufR;
        final foot = legs.limbs[s].length * 6;
        for (final e in [foot - 5, foot - 2]) {
          final drop = p.hip.y + p.ends[e] - out[e];
          if (drop > 0) sum += drop * drop * 60 * (1.2 - free[i][s]);
        }
        // (and no corner of the sole under the floor that was not)
        for (var e = foot + 1; e < out.length; e += 3) {
          final under = lowest[i][s] - out[e];
          if (under > 0) sum += under * under * 6000;
        }
      }
      return sum;
    }

    double uneven(int i, int s) {
      var sum = 0.0;
      for (var k = 0; k < 3; k++) {
        final d = fix[i][s][k] - (fix[prev(i)][s][k] + fix[next(i)][s][k]) / 2;
        sum += d * d * 6;
      }
      return sum;
    }

    // Each stretch of keys with a leg to move, by itself.
    final start = [
      for (var i = 0; i < n; i++)
        if (live[i] && !(live[prev(i)] && prev(i) != i)) i,
    ];
    if (start.isEmpty) start.add(0); // (all round the loop)
    for (final from in start) {
      final run = <int>[];
      for (var i = from; run.length < n && live[i]; i = next(i)) {
        run.add(i);
        if (next(i) == i) break;
      }
      void settle(int passes, double coarse) {
        for (var pass = 0; pass < passes; pass++) {
          final x = pass / passes;
          final step = x < 0.4 ? coarse : (x < 0.7 ? coarse / 3 : coarse / 9);
          for (final i in run) {
            for (var s = 0; s < 2; s++) {
              if (free[i][s] <= 0) continue;
              final v = fix[i][s];
              double cost() =>
                  costAt(i) +
                  uneven(i, s) +
                  uneven(prev(i), s) +
                  uneven(next(i), s);
              var here = cost();
              for (var k = 0; k < 3; k++) {
                for (final d in [step, -step]) {
                  final old = v[k];
                  v[k] = (old + d).clamp(-limit, limit);
                  final now = cost();
                  if (now < here) {
                    here = now;
                    break;
                  }
                  v[k] = old;
                }
              }
            }
          }
        }
      }

      double total() {
        var sum = 0.0;
        for (final i in run) {
          sum += costAt(i) + uneven(i, 0) + uneven(i, 1);
        }
        return sum;
      }

      // A leg right through the other can come out on either side of it:
      // each way is tried, and the least turning that clears it kept.
      final deepest = run.reduce(
        (a, b) =>
            cut(a, whole(a, 0), whole(a, 1)).$1 >=
                cut(b, whole(b, 0), whole(b, 1)).$1
            ? a
            : b,
      );
      final through = cut(deepest, whole(deepest, 0), whole(deepest, 1)).$1;
      final s = free[deepest][0] > free[deepest][1] ? 0 : 1;
      final ways = [
        Vector3.zero(),
        if (through > 0.025 * legs.size)
          for (final axis in [
            Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1), //
          ])
            for (final by in [0.45, -0.45]) _rot(hips[deepest], axis) * by,
      ];
      var best = double.infinity;
      List<Float64List>? kept;
      final middle = run.indexOf(deepest);
      for (final way in ways) {
        for (final (j, i) in run.indexed) {
          final near = math.exp(-math.pow((j - middle) / 5, 2).toDouble());
          for (var k = 0; k < 3; k++) {
            fix[i][0][k] = 0;
            fix[i][1][k] = 0;
            fix[i][s][k] = way.storage[k] * near * free[i][s];
          }
        }
        settle(way.length2 == 0 ? 20 : 16, 0.045);
        final now = total();
        if (now < best) {
          best = now;
          kept = [
            for (final i in run)
              for (var t = 0; t < 2; t++) Float64List.fromList(fix[i][t]),
          ];
        }
      }
      for (final (j, i) in run.indexed) {
        for (var t = 0; t < 2; t++) {
          fix[i][t].setAll(0, kept![j * 2 + t]);
        }
      }
      settle(30, 0.02);
    }
  }
  if (!any && wide == 0) return false;

  for (var s = 0; s < 2; s++) {
    final values = upper[s]!.values, footValues = feet[s]!.values;
    for (var i = 0; i < count; i++) {
      final k = loop && i == count - 1 ? 0 : i;
      // The turn in the world, as one in the hips' frame.
      final p = hips[k];
      final q = whole(k, s);
      final had = Quaternion(
        values[i * 4],
        values[i * 4 + 1],
        values[i * 4 + 2],
        values[i * 4 + 3],
      );
      final now = (p.inverted() * q * p * had)..normalize();
      // The sole stays as flat as it was with the feet further apart.
      final aside = apart(k, s, wide);
      final leg = keys[k][s].turn[2];
      final foot = Quaternion(
        footValues[i * 4],
        footValues[i * 4 + 1],
        footValues[i * 4 + 2],
        footValues[i * 4 + 3],
      );
      final flat = (foot * (leg.inverted() * aside.inverted() * leg))
        ..normalize();
      for (final (list, r) in [(values, now), (footValues, flat)]) {
        list[i * 4] = r.x;
        list[i * 4 + 1] = r.y;
        list[i * 4 + 2] = r.z;
        list[i * 4 + 3] = r.w;
      }
    }
  }
  return true;
}
