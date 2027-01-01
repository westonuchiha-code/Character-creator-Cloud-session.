/// A scorpion or a crab made out of stones: every claw, leg, tail and shell
/// piece a chunk of rock, cut from the build's own measurements and carried
/// by its own joint.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import '../elements.dart';
import '../mesher.dart';
import '../model.dart';
import '../rock.dart';
import '../rock_body.dart';
import '../spider/spec.dart' show Lofted;
import 'moves.dart';
import 'paint.dart';
import 'rig.dart';
import 'spec.dart';

/// Its picture's page, in texels (its own in one corner).
const _texels = 256.0;

/// All of [s] in stone, its stones cut plainer until it takes [most]
/// triangles or fewer.
List<MonsterPiece> stoneBody(
  ScorpionCrabSpec s,
  ScorpionCrabRig rig, {
  int most = 3190,
}) => stoneParts(s, rig, most: most).$1;

/// Its stones as they were cut already, by how plain they are: how much of
/// them shows before they are fitted to each other, and that done.
typedef StonesCut = Map<int, StonesOf>;

/// An eye: its joint, where it stands, which way it looks, how big it is.
typedef StoneEye = (String, Vector3, Vector3, double);

class StonesOf {
  StonesOf(this._count, this._fit, this.eyes);
  final List<StoneEye> eyes;
  final int Function() _count;
  final (List<MonsterPiece>, List<(String, Stone)>) Function() _fit;
  late final int rough = _count();
  late final (List<MonsterPiece>, List<(String, Stone)>) fitted = _fit();
  late final int triangles = fitted.$1.fold(
    0,
    (n, p) => n + p.mesh.triangleCount,
  );

  /// How many of them are geodes broken open.
  late final int opened = fitted.$2.where((s) => openFace(s.$2) != null).length;
}

/// What fills a geode, in triangles.
const _geodeFill = 90;

/// The same, and every stone of it with the joint that carries it (where it
/// is with no joint turned, in the world).
(List<MonsterPiece>, List<(String, Stone)>) stoneParts(
  ScorpionCrabSpec s,
  ScorpionCrabRig rig, {
  int most = 3190,
  StonesCut? seen,
  List<RockSeat> geodes = const [],
  List<StoneEye>? eyes,
}) {
  final known = seen ?? {};
  StonesOf cut(int plain) => known[plain] ??= _stones(s, rig, plain, geodes);
  // (Fitting them to each other takes time and never leaves fewer, and a
  // plainer cut has no more: halved down to the first that may do.)
  var first = 2;
  final rough = geodes.isEmpty ? most : most - 3 * _geodeFill;
  if (cut(2).rough > rough) {
    var last = 8;
    first = 3;
    while (first < last) {
      final half = (first + last) ~/ 2;
      if (cut(half).rough > rough) {
        first = half + 1;
      } else {
        last = half;
      }
    }
  }
  for (var plain = first; ; plain++) {
    final c = cut(plain);
    if (plain == 8 || c.triangles + _geodeFill * c.opened <= most) {
      eyes?.addAll(c.eyes);
      return c.fitted;
    }
  }
}

/// Every way its joints turn in any of its moves.
final _moments = Expando<List<Map<String, Quaternion>>>();
List<Map<String, Quaternion>> _bentIn(ScorpionCrabRig rig) =>
    _moments[rig] ??= [
      for (final mv in scorpionCrabMoves)
        for (var t = 0.0; t < mv.duration; t += 0.1)
          rig.local(mv.pose(rig, t)).$2,
      // (And its tail laid out under it, on its back.)
      for (final curl in const [-0.5, -1.0, -1.6, -2.2])
        rig.local(ScPose(tailCurl: curl)).$2,
    ];

/// Where each of its joints is at every one of those moments, as its body
/// sees it, from where it is with no joint turned.
final _carried = Expando<Map<String, List<Matrix4>>>();
Map<String, List<Matrix4>> _carriedIn(ScorpionCrabRig rig) =>
    _carried[rig] ??= {
      for (final j in rig.bind.keys)
        if (j != 'body' && j != 'root')
          j: [
            for (final m in _bentIn(rig))
              () {
                var out = Matrix4.identity();
                for (
                  String? k = j;
                  k != null && k != 'body' && k != 'root';
                  k = rig.parent[k]
                ) {
                  out =
                      Matrix4.compose(
                                rig.bind[k]!,
                                m[k] ?? Quaternion.identity(),
                                Vector3.all(1),
                              ) *
                              Matrix4.translation(-rig.bind[k]!) *
                              out
                          as Matrix4;
                }
                return Matrix4.inverted(out);
              }(),
          ],
    };

/// What the stones that move against its body come over in any move.
class _Swept {
  _Swept(this.rig, List<(String, Stone)> all) {
    for (final (j, q) in all) {
      if (j == 'body') continue;
      final c = q.corners.toList();
      final m = c.reduce((a, b) => a + b) / c.length.toDouble();
      final reach = c.fold(0.0, (d, p) => math.max(d, (p - m).length));
      (_of[j] ??= []).add((q, m, reach));
    }
  }
  final ScorpionCrabRig rig;
  final _of = <String, List<(Stone, Vector3, double)>>{};

  /// Whether any of them is before an eye as it stands idle ([eyeLane]).
  bool hides(Vector3 at, Vector3 n, double r) {
    final lane = eyeLane(at, n, r);
    return _of.entries.any((e) {
      final back = _carriedIn(rig)[e.key]!.first;
      return lane.any((p) {
        final q = back.transformed3(p);
        return e.value.any((o) => o.$1.holds(q));
      });
    });
  }

  /// Whether any of them is ever in the room of an eye ([eyeRoom]).
  bool over(Vector3 at, Vector3 n, double r) {
    final room = eyeRoom(at, n, r);
    for (final e in _of.entries) {
      for (final back in _carriedIn(rig)[e.key]!) {
        final c = back.transformed3(at);
        for (final (q, mid, reach) in e.value) {
          if ((mid - c).length > reach + r * 1.5) continue;
          if (room.any((p) => q.holds(back.transformed3(p)))) return true;
        }
      }
    }
    return false;
  }
}

/// How far [q] turns, and which way.
double _bend(Quaternion q) {
  final v = Vector3(q.x, q.y, q.z) * (q.w < 0 ? -2.0 : 2.0);
  return v.length * (v.x + v.y * 0.7 + v.z * 0.4 < 0 ? -1 : 1);
}

/// Where the point of its tail's tip is, on a tail of many pieces (the
/// body's space).
Vector3 stoneSting(ScorpionCrabSpec s) {
  final t = s.tail!;
  final d = t.points[6] - t.points[5];
  final back = Vector3(0, math.cos(t.tipTheta), -math.sin(t.tipTheta));
  return switch (s.tipKind) {
    'bulb' => t.points[5] + d * 1.12 - back * (d.length * 0.3),
    'club' => t.points[5] + d * 0.95,
    'blade' => t.points[5] + d * 1.4,
    'pincer' => t.points[5] + d * 1.25,
    _ => t.points[6] + d * 0.45 - back * (d.length * 0.22),
  };
}

/// What is picked for [s] that a body made out of stones has no place for,
/// and why (for a game, and the creator, to read).
Map<String, String> stoneLeavesOut(ScorpionCrabSpec s) => {
  if (s.pattern != 'plain') 'pattern': 'bare rock has no skin to be marked',
  if (s.legMarks != 'plain') 'legMarks': 'bare rock has no skin to be marked',
  if (s.clearLegs) 'legFinish': 'rock is not clear',
};

/// Where each joint is as it stands idle, and how it is turned there, for a
/// place given where it is with no joint turned.
Map<String, Matrix4> _standing(ScorpionCrabRig rig) {
  final idle = scorpionCrabMoves.firstWhere((m) => m.id == 'idle');
  final (root, turns) = rig.local(idle.pose(rig, 0));
  final world = <String, Matrix4>{};
  Matrix4 at(String j) => world[j] ??= () {
    final up = rig.parent[j];
    final own = Matrix4.compose(
      up == null ? root : rig.bind[j]! - rig.bind[up]!,
      turns[j] ?? Quaternion.identity(),
      Vector3.all(1),
    );
    return up == null ? own : at(up) * own as Matrix4;
  }();
  return {
    for (final j in rig.bind.keys)
      j: at(j) * Matrix4.translation(-rig.bind[j]!) as Matrix4,
  };
}

/// Where a monster is looked at from: a little over it, from the front to
/// both sides, and from behind.
final _seenFrom = [
  for (final (turn, up) in const [
    (0.75, 0.35),
    (-0.75, 0.35),
    (math.pi, 0.35),
    (math.pi - 0.55, 0.55),
    (math.pi + 0.55, 0.55),
  ])
    Vector3(
      math.sin(turn) * math.cos(up),
      math.sin(up),
      math.cos(turn) * math.cos(up),
    ),
];

/// Which of [all]'s stones are geodes, and what is left of each: those with
/// a side open to view, broken open about [r] wide on that side, until three
/// show from everywhere it is looked at from ([_seenFrom]).
List<(int, Stone)> _opening(
  List<(String, Stone)> all,
  Map<String, Matrix4> world,
  double r,
  double Function(String joint, Stone whole, Vector3 n) keep,
) {
  const most = 8, enough = 3;
  final stand = [for (final (j, q) in all) q.moved(world[j]!)];
  final balls = [
    for (final q in stand)
      () {
        final c = q.corners.toList();
        final m = c.reduce((a, b) => a + b) / c.length.toDouble();
        return (m, c.fold(0.0, (d, p) => math.max(d, (p - m).length)));
      }(),
  ];

  /// How much of a break [f] facing [n] in stone [i] shows along [way].
  double shows(int i, List<Vector3> f, Vector3 n, Vector3 way) {
    final facing = n.dot(way);
    if (facing < 0.35) return 0;
    final mid = f.reduce((a, b) => a + b) / f.length.toDouble();
    final at = [
      mid,
      for (var k = 0; k < f.length; k++) ...[
        mid + (f[k] - mid) * 0.75,
        mid + ((f[k] + f[(k + 1) % f.length]) / 2 - mid) * 0.5,
      ],
    ];
    var open = 0;
    for (final p in at) {
      final from = p + n * (0.02 * r);
      var free = true;
      for (final (k, (m, reach)) in balls.indexed) {
        if (k == i) continue;
        final to = m - from, along = to.dot(way);
        if (along < -reach) continue;
        if ((to - way * along).length2 > reach * reach) continue;
        if (stand[k].holds(from) || (stand[k].leaves(from, way) ?? -1) > 0) {
          free = false;
          break;
        }
      }
      if (free) open++;
    }
    return open / at.length * facing;
  }

  // (Every big side of a stone that nothing is right in front of.)
  final tries = <(int, Stone, List<double>, double)>[];
  for (final (i, (joint, whole)) in all.indexed) {
    // (The ends that stones turn in stay whole.)
    if (joint.startsWith('foot') || joint == 'tailTip') continue;
    final turn = world[joint]!.getRotation();
    final back = turn.transposed();
    for (final (f, c) in whole.faces) {
      if (c.inner) continue;
      final mid = world[joint]!.transformed3(
        f.reduce((a, b) => a + b) / f.length.toDouble(),
      );
      final flat = turn.transformed(c.n);
      if (_seenFrom.every((w) => shows(i, [mid], flat, w) == 0)) {
        continue;
      }
      // (Square to that side, or tipped to where it is looked at from.)
      for (final to in [null, ..._seenFrom]) {
        final n = to == null ? flat : (flat + to * 0.7).normalized();
        if (to != null && flat.dot(to) < 0.3) continue;
        final own = back.transformed(n);
        // (As big as there is room for.)
        Stone? made;
        var size = r;
        for (final k in const [1.0, 0.75, 0.55, 0.42]) {
          made = brokenOpen(
            whole,
            own,
            size = r * k,
            keep: keep(joint, whole, own),
          );
          if (made != null && roomIn(openFace(made)!.$1, own) >= 0.8 * r * k) {
            break;
          }
          made = null;
        }
        if (made == null) {
          continue;
        }
        final (rim, _) = openFace(made)!;
        final wide = roomIn(rim, own);
        final there = [for (final p in rim) world[joint]!.transformed3(p)];
        final seen = [for (final w in _seenFrom) shows(i, there, n, w)];
        if (seen.every((v) => v < 0.3)) {
          continue;
        }
        // (Hollow no further than to what is behind it there.)
        final m = there.reduce((a, b) => a + b) / there.length.toDouble();
        var deep = wide;
        final far = 2 * wide;
        final floor = [
          m,
          for (final f in const [0.4, 0.75])
            for (final p in there) m + (p - m) * f,
        ];
        for (final (k, (c, reach)) in balls.indexed) {
          if (k == i || (c - m).length > reach + far) continue;
          for (final p in floor) {
            final up = stand[k].leaves(p - n * far, n);
            if (up == null || up < 0) continue;
            // (What is only over it is not in it.)
            if (up < far) {
              deep = math.min(deep, far - up);
            } else if (stand[k].holds(p)) {
              deep = 0;
            }
          }
          for (final p in stand[k].corners) {
            final q = p - m, out = n.dot(q);
            if (out > -wide &&
                out < 0.15 * wide &&
                (q - n * out).length < 0.75 * wide) {
              deep = math.min(deep, -out);
            }
          }
        }
        if (deep < 0.22 * wide) {
          continue;
        }
        if (deep < wide) {
          made = brokenOpen(
            whole,
            own,
            size,
            keep: keep(joint, whole, own),
            deep: deep,
          )!;
        }
        tries.add((i, made, seen, math.min(wide, r * 1.1) / r));
      }
    }
  }

  // (The one that adds the most where fewest show yet, then the next.)
  final out = <(int, Stone)>[], had = List.filled(_seenFrom.length, 0);
  while (out.length < most && had.any((n) => n < enough)) {
    (int, Stone, List<double>, double)? best;
    var worth = 0.0;
    for (final t in tries) {
      if (out.any((o) => o.$1 == t.$1)) continue;
      var v = 0.0;
      for (final (k, s) in t.$3.indexed) {
        if (had[k] >= enough || s < 0.3) continue;
        // (Its front is what a player sees most.)
        v += s * s * (enough - had[k]) * (k < 2 ? 2.2 : 1);
      }
      v *= t.$4 * t.$4;
      // (Not all in one place.)
      for (final o in out) {
        final d = (balls[o.$1].$1 - balls[t.$1].$1).length;
        if (d < 2.5 * r) v *= 0.35 + 0.65 * d / (2.5 * r);
      }
      if (v > worth) (best, worth) = (t, v);
    }
    if (best == null) break;
    out.add((best.$1, best.$2));
    for (final (k, s) in best.$3.indexed) {
      // (A small one, or one on the slant, is not enough.)
      if (s >= 0.4 && best.$4 >= 0.45) had[k]++;
    }
  }
  return out;
}

/// Where slabs lie on a shell (along it, round it, how big), each over the
/// one behind it.
const _slabs = [
  (-0.62, 0.5, 0.07),
  (-0.6, -0.55, 0.066),
  (0.0, 0.0, 0.085),
  (0.0, 0.85, 0.056),
  (-0.05, -0.85, 0.058),
  (0.5, 0.0, 0.06),
];

/// [seat] on the faces of [stones] instead of the smooth skin it was
/// measured on, a little down in them.
RockSeat seatOnStone(RockSeat seat, List<Stone> stones) {
  final at = seat.on(0, 0, 0), r = seat.size;
  final n = (seat.on(0, 0, r * 0.2) - at).normalized();
  double? high(Vector3 p) {
    double? out;
    for (final q in stones) {
      if (q.leaves(p, n) case final t?) out = math.max(out ?? t, t);
    }
    return out;
  }

  final mid = (high(at) ?? 0).clamp(-r * 1.5, r * 1.5).toDouble();
  return RockSeat(
    seat.kind,
    seat.joint,
    r,
    (x, y, lift) {
      // (Over a crack it stands as it would beside it.)
      final p = seat.on(x, y, 0);
      final h = (high(p) ?? mid).clamp(mid - r * 0.22, mid + r * 0.22);
      return p + n * (h - r * 0.04 + lift);
    },
    seed: seat.seed,
    long: seat.long,
    small: seat.small,
    flat: seat.flat,
  );
}

/// Stone [i] of the stair [c] winds up in, [body] over: a block as wide as
/// its step, from the middle out to a belly and a broken shoulder, the turn
/// over it standing on that.
Stone _stair(StoneCoil c, Vector3 body, int i) {
  const half = StoneCoil.step / 2;
  final phi = i * StoneCoil.step, foot = c.foot;
  double odd(int k) => math.sin(i * 12.9898 + k * 78.233) * 0.5;
  final w = c.wide(phi) * (1 + 0.07 * odd(1));
  final low = c.low(phi), top = c.low(phi + 2 * math.pi), tall = top - low;
  final out = c.out(phi), on = c.on(phi);
  Cut at(Vector3 n, Vector3 p, {bool inner = false}) {
    final m = Vector3(n.x / c.stretch, n.y, n.z).normalized();
    return Cut(m, m.dot(c.spread(p) + body), inner: inner);
  }

  // (It climbs as it goes round.)
  final climb = (c.low(phi + half) - c.low(phi - half)) / (2 * half * w);
  final up = c.axis - on * (climb * 0.9);
  final waist = foot + out * w;
  return cutStone(foot + body + c.axis * low, (w * 4 + tall) * c.stretch, [
    for (final side in const [1.0, -1.0])
      at(
        on * side - out * math.tan(half),
        foot + on * (side * w * 0.02),
        inner: true,
      ),
    at(-up, foot + out * (w * 0.7) + c.axis * (low - tall * 0.12)),
    at(
      up + out * (0.16 + 0.12 * odd(2)) + on * (0.14 * odd(3)),
      foot + out * (w * 0.72) + c.axis * (top + tall * 0.02),
    ),
    at(out - up * 0.85, waist + c.axis * (low + tall * 0.42)),
    at(
      out + up * (0.16 + 0.1 * odd(4)) + on * (0.24 * odd(5)),
      waist + c.axis * (low + tall * 0.45),
    ),
    at(
      out + up * (1 + 0.2 * odd(6)) + on * (0.2 * odd(7)),
      waist - out * (w * 0.03) + c.axis * (low + tall * 0.84),
    ),
  ])!;
}

StonesOf _stones(
  ScorpionCrabSpec s,
  ScorpionCrabRig rig,
  int plain,
  List<RockSeat> geodes,
) {
  final u = s.u, body = rig.bodyRest;
  final cut = Rubble(
    41,
    plain: plain,
    neat: plain > 2 || s.backKind == 'spiral',
  );
  final coiled = s.backKind == 'spiral';
  final all = <(String, Stone)>[];
  final shade = <double Function(Vector3)?>[];

  /// The knobs that stones of a joint run into: their middle, how thick.
  final knobs = <(String, Vector3, double)>[];
  final eyes = <StoneEye>[];
  void lay(String joint, Stone stone) {
    all.add((joint, stone));
    shade.add(null);
  }

  /// A stone for a bone from [a] to [b]: dark where it runs into the next.
  void bone(String joint, Vector3 a, Vector3 b, Stone stone) {
    final d = b - a, l2 = d.length2;
    all.add((joint, stone));
    shade.add((p) {
      final t = ((p - a).dot(d) / l2 - 0.5).abs() * 2;
      return 1 - 0.45 * ((t - 0.62) / 0.5).clamp(0.0, 1.0);
    });
  }

  /// [l] broken into stones about its ([sv], [a]) [sites], [deep] uneven.
  List<Stone> broken(
    String joint,
    Lofted l,
    List<(double, double)> sites,
    double deep, {
    List<Cut> more = const [],
    List<double> along = const [-0.85, -0.45, 0.0, 0.45, 0.85],
  }) {
    final pts = [
      for (var i = -5; i <= 5; i++)
        for (var k = 0; k < 12; k++) l.point(i / 5.4, k * math.pi / 6) + body,
    ];
    final ways = [
      for (final sv in along)
        for (var k = 0; k < 6; k++)
          l.normal(sv, (k + (sv.abs() > 0.4 ? 0.5 : 0.0)) * math.pi / 3),
      Vector3(0, 0, 1),
      Vector3(0, 0, -1),
      Vector3(0, -1, 0),
    ];
    final mid = l.centre + body;
    final made = cut.broken(
      hullOf(pts, ways),
      [for (final (sv, a) in sites) mid + (l.point(sv, a) + body - mid) * 0.62],
      mid,
      l.length + l.width + l.height,
      deep,
      more: more,
    );
    for (final q in made) {
      lay(joint, q);
    }
    return made;
  }

  /// A splinter standing out of the stones [on] of [joint] where the line
  /// from [p] along [way] leaves them: [long], [r] thick, its point brought
  /// over by [lean]. Its foot is down inside them.
  void spur(
    String joint,
    List<Stone> on,
    Vector3 p,
    Vector3 way,
    double long,
    double r, {
    Vector3? lean,
    double wide = 1,
    int sides = 4,
    Vector3? up,
  }) {
    final n = way.normalized();
    double? out;
    for (final q in on) {
      if (q.leaves(p, n) case final t?) out = math.max(out ?? t, t);
    }
    if (out == null || out.abs() > 0.5 * u) return;
    final at = p + n * out, tip = at + n * long + (lean ?? Vector3.zero());
    lay(
      joint,
      cut.seated(
        on,
        r,
        (k) => cut.shard(
          at - (tip - at).normalized() * (k * 0.9),
          tip,
          k,
          back: 0.35,
          sides: sides,
          wide: wide,
          up: up,
        ),
        (c, k) => (c - at).dot(n) < -k * 0.5,
      ),
    );
  }

  /// A flat stone that runs from a knob [ra] at [a] out to an edge and a
  /// point at [b]: [deep] to each side of [mid], [thin] the other way.
  Stone blade(
    Vector3 a,
    double ra,
    Vector3 mid,
    Vector3 deep,
    double thin,
    Vector3 b,
  ) {
    final d = (b - a).normalized(), long = (b - mid).length;
    final e = (deep - d * deep.dot(d)).normalized(), t = d.cross(e);
    Vector3 way(double c, double k, double l) =>
        ((e * c + t * k).normalized() + d * l).normalized();
    return cut.holding(
      [(a, ra), (mid + deep, thin), (mid - deep, thin), (b, 0)],
      [
        for (final x in const [1.0, -1.0]) ...[
          way(0.1 * x, x, thin / long),
          way(x, 0.12, deep.length / long),
          way(x, 0.9 * x, 0.5 * deep.length / long),
          way(x, 0.2, -0.9),
          way(0.1, x, -0.7),
        ],
        -d,
      ],
    );
  }

  // ------------------------------------------------------ shell and back
  final sh = s.shell;
  final shell = broken('body', sh, const [
    (0.72, 0.75),
    (0.66, -0.8),
    (0.12, 0.1),
    (0.02, 1.45),
    (0.1, -1.4),
    (-0.6, 0.85),
    (-0.66, -0.6),
    (0.0, math.pi),
  ], 0.16 * sh.height);
  final backs = <List<Stone>>[];
  if (s.backJoint != null) {
    final plates = s.backPlates;
    final one = plates.length == 1;
    for (final (i, b) in plates.indexed) {
      // (Broken through between each and the next: they lie end to end.
      // The first goes in under the shell, and swings there.)
      double seam(int k) =>
          (plates[k].centre.z + plates[k + 1].centre.z) / 2 + body.z;
      final lap = 0.02 * b.height;
      final slim = one ? 1.0 : const [0.7, 0.8, 0.9][math.min(i, 2)];
      backs.add(
        broken(
          'back',
          Lofted(
            centre: b.centre,
            length: b.length * (one ? 1.2 : 1.3),
            width: b.width * slim,
            height: b.height * slim,
            wp: b.wp,
            hp: b.hp,
            e: b.e,
            bottom: b.bottom,
            pitch: b.pitch,
          ),
          one
              ? const [
                  (0.5, 0.8),
                  (0.5, -0.8),
                  (-0.4, 0.2),
                  (-0.3, 1.5),
                  (-0.3, -1.5),
                ]
              : i == 0
              ? const [(0.0, 0.0)]
              : i.isEven
              ? const [(0.0, 0.95), (0.0, -0.75)]
              : const [(0.1, 0.0), (-0.1, 1.6), (0.0, -1.6)],
          0.14 * b.height,
          along: one ? const [-0.8, -0.3, 0.3, 0.8] : const [-0.55, 0.55],
          more: [
            if (i > 0) Cut(Vector3(0, 0, 1), seam(i - 1) + lap, inner: true),
            if (i + 1 < plates.length)
              Cut(Vector3(0, 0, -1), -seam(i) + lap, inner: true),
          ],
        ),
      );
    }
    if (s.stoneCoil case final c?) {
      // (What it turns on is solid, where its stones come together.)
      lay(
        'back',
        cut.holding([
          (rig.bind['back']!, sh.height * math.min(0.3, sh.bottom * 0.4) * 0.6),
        ], cut.ways(8, 0)),
      );
      for (var i = 0; i < StoneCoil.stones; i++) {
        lay('back', _stair(c, body, i));
      }
      // (Its point.)
      const end = StoneCoil.stones * StoneCoil.step;
      final w = c.wide(end);
      lay(
        'back',
        cut.fang(
          c.spread(c.foot + c.axis * (c.low(end) + w * 0.3)) + body,
          c.spread(c.foot + c.axis * c.high) + body,
          w * 0.8,
        ),
      );
    }
  }

  /// [n] splinters out of a limb of [joint] from [a] to [b], [r] thick
  /// along [way].
  void spikes(
    String joint,
    Vector3 a,
    Vector3 b,
    Vector3 way,
    int n,
    double long,
    double r, {
    double from = 0.3,
    double to = 0.75,
  }) {
    final on = [
      for (final (j, q) in all)
        if (j == joint) q,
    ];
    if (plain > 5) n = 1;
    if (plain > 7 && !joint.startsWith('hand')) return;
    for (var i = 0; i < n; i++) {
      final f = n == 1 ? (from + to) / 2 : from + (to - from) * i / (n - 1);
      final size = 1 - 0.12 * (i % 2);
      spur(
        joint,
        on,
        a + (b - a) * f,
        way,
        long * size,
        r * size,
        lean: (b - a).normalized() * (long * 0.25),
      );
    }
  }

  // --------------------------------------------- what stands on its shell
  final wideK = math.sqrt(sh.width / (0.5 * u)) * u;
  // (Behind a hermit's shell's mouth they would be inside it.)
  final first = s.backKind == 'spiral' ? -0.15 : -1.0;
  final ahead = Vector3(0, 0, 1), up = Vector3(0, 1, 0);

  /// One of its plates' growths on [l] at ([sv], [a]), [r] thick.
  void plate(
    String joint,
    List<Stone> on,
    Lofted l,
    double sv,
    double a,
    double r, [
    String? kind,
  ]) {
    // (Never over an eye: further back, or left out.)
    final what = kind ?? s.plates;
    final wide = r * (what == 'armour' ? 2.1 : 1.3);
    bool blind(double sv) =>
        identical(l, sh) &&
        s.eyes.any(
          (e) => (e.at - sh.point(sv, a)).length < e.radius * 1.3 + wide,
        );
    final from = sv;
    while (blind(sv) && sv > from - 0.4) {
      sv -= 0.05;
    }
    if (blind(sv) || (identical(l, sh) && sv < first)) return;
    final p = l.point(sv, a) + body, n = l.normal(sv, a);
    switch (what) {
      case 'spines':
        spur(joint, on, p, n, r * 3.6, r, lean: ahead * (-r * 1.4));
      case 'knobs':
        spur(joint, on, p, n, r * 1.1, r * 1.5, sides: 5);
      case 'crest':
        spur(
          joint,
          on,
          p,
          n,
          r * 3.2,
          r,
          lean: ahead * (-r * 1.6),
          wide: 1.9,
          up: Vector3(1, 0, 0),
        );
      case 'rim':
        spur(joint, on, p, n, r * 3.2, r, lean: ahead * (r * 1.4));
      case 'cones':
        spur(joint, on, p, n, r * 2.6, r * 1.1, sides: 5);
      case 'thorns':
        spur(
          joint,
          on,
          p,
          n,
          r * 5,
          r * 1.15,
          lean: a.abs() > 1 ? up * (r * 3) - ahead * (r * 2) : ahead * (-r * 4),
        );
      case 'ridged':
        final along = (l.point(sv - 0.1, a) - l.point(sv + 0.1, a))
          ..normalize();
        lay(
          joint,
          cut.chunk(
            p + n * (r * 0.2),
            n.cross(along) * (r * 0.8),
            n * (r * 1.1),
            along * (r * 3),
            cuts: 9,
            rough: 0.2,
          ),
        );
      case 'armour':
        // (A slab over it, its back edge up off the next.)
        final along = (l.point(sv - 0.1, a) - l.point(sv + 0.1, a))
          ..normalize();
        final lift = (n + along * -0.22).normalized();
        final run = (along - lift * lift.dot(along)).normalized();
        lay(
          joint,
          cut.chunk(
            p + n * (r * 0.4),
            // (Never out over its legs.)
            lift.cross(run) *
                math.min(r * 2.1, l.width * (a.abs() > 0.5 ? 0.2 : 0.36)),
            lift * (r * 0.5),
            run * (r * 1.9),
            cuts: 10,
            rough: 0.16,
          ),
        );
    }
  }

  for (final (sv, a, r) in switch (s.plates) {
    'spines' => const [
      (0.42, 0.0, 0.026),
      (0.05, 0.1, 0.032),
      (-0.4, 0.0, 0.034),
      (0.3, 0.75, 0.026),
      (0.24, -0.8, 0.028),
      (-0.15, 0.85, 0.032),
      (-0.2, -0.75, 0.03),
      (-0.6, 0.7, 0.026),
      (-0.55, -0.8, 0.028),
    ],
    'knobs' => const [
      (0.3, 0.0, 0.034),
      (-0.15, 0.1, 0.044),
      (0.2, 0.8, 0.032),
      (0.1, -0.8, 0.036),
      (-0.3, 0.85, 0.036),
      (-0.45, -0.65, 0.04),
    ],
    'crest' => const [
      (0.55, 0.0, 0.03),
      (0.2, 0.0, 0.04),
      (-0.2, 0.0, 0.046),
      (-0.6, 0.0, 0.038),
    ],
    'rim' => const [
      (0.5, 1.6, 0.024),
      (0.15, 1.65, 0.03),
      (-0.25, 1.65, 0.03),
      (-0.6, 1.6, 0.026),
      (0.5, -1.6, 0.024),
      (0.15, -1.65, 0.03),
      (-0.25, -1.65, 0.03),
      (-0.6, -1.6, 0.026),
    ],
    'cones' => const [
      (0.1, 0.42, 0.06),
      (-0.05, -0.5, 0.052),
      (-0.52, 0.05, 0.052),
      (0.5, -0.12, 0.034),
      (-0.35, 0.98, 0.042),
      (-0.35, -1.05, 0.044),
      (0.4, 0.95, 0.03),
    ],
    'thorns' => const [
      (0.5, 1.3, 0.026),
      (0.5, -1.3, 0.026),
      (0.05, 1.25, 0.034),
      (0.05, -1.25, 0.034),
      (-0.45, 1.15, 0.034),
      (-0.45, -1.15, 0.034),
      (-0.1, 0.5, 0.026),
      (-0.3, -0.45, 0.028),
    ],
    'ridged' => const [
      (0.35, 0.0, 0.036),
      (-0.3, 0.0, 0.04),
      (0.3, 0.7, 0.032),
      (-0.3, 0.75, 0.036),
      (0.25, -0.75, 0.032),
      (-0.35, -0.7, 0.036),
    ],
    'armour' => _slabs,
    _ => const <(double, double, double)>[],
  }) {
    if (sv < first) continue;
    // (Its legs keep their shape first: these are fewer on a plain one.)
    if (plain > 4 && r < (s.plates == 'rim' ? 0.026 : 0.028)) continue;
    plate('body', shell, sh, sv, a, r * wideK);
  }
  // (Slabs of slate, picked as its element's: split off the same rock.)
  final slabs = elementSeatGroups(s.design).contains('slab');
  final slabK = s.design.sizes['elementSize'] ?? 1.0;
  if (slabs) {
    for (final (sv, a, r) in _slabs) {
      if (sv < first) continue;
      plate('body', shell, sh, sv, a, r * 1.12 * wideK * slabK, 'armour');
    }
    for (final (i, b) in s.backPlates.indexed) {
      final k = math.sqrt(b.width / (0.3 * u)).clamp(0.6, 1.4).toDouble() * u;
      plate('back', backs[i], b, 0.0, 0.0, 0.062 * k * slabK, 'armour');
    }
  }
  if (s.backJoint != null && plain < 7) {
    for (final (i, b) in s.backPlates.indexed) {
      final k = math.sqrt(b.width / (0.3 * u)).clamp(0.6, 1.4).toDouble() * u;
      for (final (a, r) in switch (s.plates) {
        'crest' => const [(0.0, 0.03)],
        'rim' => const [(1.6, 0.022), (-1.6, 0.022)],
        'knobs' => [(i.isEven ? 0.3 : -0.35, 0.03)],
        'ridged' => const [(0.0, 0.026)],
        'armour' => const [(0.0, 0.055)],
        'spines' || 'thorns' => [
          if (plain < 4 || i.isEven) (0.6, 0.024),
          if (plain < 4 || i.isOdd) (-0.65, 0.024),
        ],
        'cones' => [(i.isEven ? 0.45 : -0.4, 0.034)],
        _ => const <(double, double)>[],
      }) {
        plate('back', backs[i], b, 0.05, a, r * k);
      }
    }
  }
  if (s.backJoint != null && s.backKind == 'plate') {
    // (The horseshoe crab's edge spines.)
    for (final sv in const [0.35, -0.1, -0.5]) {
      for (final side in const [1.0, -1.0]) {
        spur(
          'back',
          backs.first,
          s.backPlates.first.point(sv, side * math.pi / 2) + body,
          Vector3(side, -0.1, -0.35),
          0.075 * u,
          0.022 * u,
          lean: ahead * (-0.03 * u),
        );
      }
    }
  }
  if (s.shellKind == 'wide') {
    // (A swimming crab's long side spines.)
    for (final side in const [1.0, -1.0]) {
      spur(
        'body',
        shell,
        sh.point(0.15, side * math.pi / 2) + body,
        Vector3(side, 0.05, 0.05),
        sh.width * 0.17,
        0.035 * u,
        lean: ahead * (0.03 * u),
      );
    }
  }

  // -------------------------------------------------------- eyes, mouth
  // (Out on the face of whatever stone they are in, turned a little to the
  // front, and raised until no stone stands up past
  // their rims.)
  (Vector3, Vector3) seat(Vector3 on, Vector3 normal, double r) {
    final n = (normal.normalized() + Vector3(0, 0, 0.7)).normalized();
    final at = on + body;
    var out = 0.0;
    for (final q in shell) {
      out = math.max(out, q.leaves(at, n) ?? 0);
    }
    var a = n.cross(Vector3(0, 1, 0));
    if (a.length < 0.1) a = Vector3(1, 0, 0);
    a.normalize();
    final b = n.cross(a);
    bool clear() => [
      for (var k = 0; k < 8; k++)
        at +
            n * (out + r * 0.3) +
            (a * math.cos(k * math.pi / 4) + b * math.sin(k * math.pi / 4)) *
                (r * 0.8),
    ].every((p) => shell.every((q) => q.out(p) > 0));
    for (var k = 0; k < 8 && !clear(); k++) {
      out += r * 0.08;
    }
    return (at + n * out, n);
  }

  final brows = <int, int>{};
  for (final e in s.eyes) {
    final r = e.radius;
    final (at, n) = seat(e.at, e.normal, r);
    eyes.add(('body', at, n, r));
    if (s.eyeKind == 'glare' || s.eyeKind == 'single') {
      // (A heavy brow, down to the middle over a glare.)
      final x = s.eyeKind == 'single' ? 0.0 : e.at.x.sign;
      final over = (up - n * n.dot(up)).normalized(), side = over.cross(n);
      final tilt = (side + over * (0.5 * x * side.x.sign)).normalized();
      final y = n.cross(tilt);
      brows[eyes.length - 1] = all.length;
      lay(
        'body',
        cut.chunk(
          at - n * (r * 0.1) + (y.y < 0 ? -y : y) * (r * 1.55),
          tilt * (r * 1.6),
          y * (r * 0.5),
          n * (r * 1.05),
          cuts: 9,
          rough: 0.18,
        ),
      );
    }
  }
  if (s.jaws != 'plain') {
    // (Each of two stones, the second turned in toward the other jaw.)
    final fangs = s.jaws == 'fangs';
    for (final side in const [1.0, -1.0]) {
      final at = sh.point(0.8, side * (fangs ? 2.6 : 2.2)) + body;
      final long = math.min((fangs ? 0.15 : 0.19) * wideK, at.y * 0.85);
      final out = Vector3(side, 0, 0), r = long * 0.24;
      final knee = fangs
          ? at - up * (long * 0.42) + ahead * (long * 0.34)
          : at + ahead * (long * 0.66) + out * (long * 0.3);
      final tip = fangs
          ? at - up * long + ahead * (long * 0.24) - out * (long * 0.1)
          : at + ahead * (long * 1.25) - out * (long * 0.3) - up * (long * 0.2);
      lay('body', cut.link(at, r, r * 1.12, knee, r * 0.86));
      lay('body', cut.fang(knee, tip, r * 0.86));
    }
  }
  for (final side in const [1.0, -1.0]) {
    final at = sh.point(0.9, side * 2.75) + body;
    lay(
      'body',
      cut.shard(
        at,
        at + Vector3(-side * 0.012 * u, -0.03 * u, 0.085 * u),
        0.028 * u,
        sides: 4,
      ),
    );
  }
  for (final e in s.stalks) {
    final at = e.base + body, end = e.end + body, j = 'eye${e.suffix}';
    lay(j, cut.link(at, e.radius * 0.95, e.radius, end, e.radius * 1.3));
    lay(j, cut.knob(end, e.radius * 1.3));
    eyes.add((j, end + e.dir * (e.radius * 1.35), e.dir, e.radius * 1.3));
  }

  // --------------------------------------------------------------- tail
  if (s.tail case final t?) {
    final pts = [for (final p in t.points) p + body], names = rig.tailJoints;
    if (pts.length > 6) {
      double knob(int i) => t.radii[i] * (i == 5 ? 1.15 : 1.05);
      for (var i = 0; i < 5; i++) {
        final a = pts[i], b = pts[i + 1], r = t.radii[i];
        final th = t.thetas[i], along = (b - a).normalized();
        final top =
            Vector3(0, math.cos(th), -math.sin(th)) *
            (t.kind == 'straight' ? -1.0 : 1.0);
        final stone = cut.link(a, r * 1.05, r * 1.26, b, knob(i + 1), up: top);
        bone(names[i], a, b, stone);
        knobs.add((i == 0 ? s.tailParent : names[i - 1], a, r * 1.05));
        if (plain > 1) continue;
        // (A plate broken up off its back, over the joint behind it.)
        lay(
          names[i],
          cut.seated([stone], r * 0.6, (k) {
            final at = a + (b - a) * 0.5 + top * (r * 0.72);
            return cut.shard(
              at,
              at + top * (r * 0.95) + along * (r * 0.7),
              k,
              back: 0.3,
              sides: 4,
              wide: 1.25,
              up: top,
            );
          }, (c, k) => (c - a).dot(top) < r * 0.9),
        );
      }
      final a = pts[5], b = pts[6], r = t.radii[5], long = (b - a).length;
      final d = (b - a) / long;
      final back = Vector3(0, math.cos(t.tipTheta), -math.sin(t.tipTheta));
      final side = Vector3(1, 0, 0), end = stoneSting(s) + body;
      final j = names.last;
      knobs.add((names[4], a, knob(5)));
      final point = elementSeatGroups(s.design).contains('point');
      switch (point ? 'crystal' : s.tipKind) {
        case 'crystal':
          // (Its crystal stands on this.)
          lay(j, cut.knob(a, knob(5) * 1.02, cuts: 12));
        case 'bulb':
          // (Swollen, and a short needle under its end.)
          final heel = a + d * (long * 0.62) - back * (long * 0.06);
          knobs.add((j, heel, r * 0.8));
          final lump = cut.holding([
            (a, knob(5)),
            (a + d * (long * 0.36), r * 1.95),
          ], cut.ways(13, 0.2));
          lay(j, lump);
          lay(
            j,
            cut.seated(
              [lump],
              r * 0.9,
              (k) => cut.fang(heel, end, k),
              (c, k) => (c - heel).dot(end - heel) < 0,
            ),
          );
        case 'club':
          final mid = a + d * (long * 0.6);
          bone(j, a, mid, cut.link(a, knob(5), r * 1.1, mid, r, at: 0.25));
          final head = cut.holding([
            (mid - d * (r * 0.15), r * 2.05),
            (mid + d * (r * 0.45), r * 1.95),
          ], cut.ways(14, 0.22));
          lay(j, head);
          for (var i = 0; i < 6; i++) {
            final w = 2 * math.pi * (i + 0.2) / 6;
            final out = i == 5
                ? d
                : back * math.cos(w * 1.2) + side * math.sin(w * 1.2);
            spur(
              j,
              [head],
              mid + d * (r * 0.15),
              out + d * (i == 5 ? 0 : 0.12),
              r * 1.35,
              r * 0.72,
              sides: 4,
            );
          }
        case 'blade':
          final heel = a + d * (long * 0.3);
          knobs.add((j, heel, r));
          bone(j, a, heel, cut.link(a, knob(5), r * 1.3, heel, r));
          lay(
            j,
            blade(
              heel,
              r,
              a + d * (long * 0.62),
              back * (r * 1.75),
              r * 0.36,
              end,
            ),
          );
        case 'pincer':
          final base = a + d * (long * 0.3);
          final palm = cut.holding([
            (a, knob(5)),
            (base + side * (r * 0.55), r * 0.95),
            (base - side * (r * 0.55), r * 0.95),
          ], cut.ways(12, 0.2));
          lay(j, palm);
          for (final x in const [1.0, -1.0]) {
            final from = base + side * (x * r * 0.85);
            final knee = from + d * (long * 0.42) + side * (x * r * 1.0);
            lay(j, cut.link(from, r * 0.72, r * 0.84, knee, r * 0.66));
            lay(j, cut.fang(knee, end + side * (x * r * 0.35), r * 0.66));
          }
        default:
          final heel = a + d * (long * 0.34) + back * (long * 0.1);
          knobs.add((j, heel, r * 0.95));
          bone(
            j,
            a,
            heel,
            cut.holding([
              (a, knob(5)),
              (a + (heel - a) * 0.6, r * 1.36),
              (heel, r),
            ], cut.ways(11, 0.2)),
          );
          lay(j, cut.fang(heel, end, r * 0.95));
      }
    } else {
      for (var i = 0; i + 1 < pts.length; i++) {
        final r = math.max(t.radii[i], 0.012 * u);
        if (i + 2 < pts.length) {
          final next = math.max(t.radii[i + 1], 0.012 * u);
          knobs.add((names[i], pts[i + 1], next));
          lay(names[i], cut.link(pts[i], r, r * 1.15, pts[i + 1], next));
        } else {
          lay(names[i], cut.fang(pts[i], pts[i + 1], r));
        }
      }
    }
  }

  // -------------------------------------------------------------- claws
  for (final c in s.claws) {
    final p = c.points(c.rest), x = c.suffix;
    final w = [
      for (final v in [p.shoulder, p.elbow, p.wrist, p.knuckle]) v + body,
    ];
    final ar = c.armRadius, pr = c.palmRadius, fr = c.fingerRadius;

    /// A stone (two, if it is long and thin) from the knob [ra] at [a] into
    /// the knob [rb] of the next at [b].
    void limb(
      String joint,
      Vector3 a,
      double ra,
      double r,
      Vector3 b,
      double rb,
    ) {
      knobs.add((joint, b, rb));
      if ((b - a).length > 4.6 * r) {
        final mid = a + (b - a) * 0.5;
        knobs.add((joint, mid, r));
        bone(joint, a, mid, cut.link(a, ra, r * 1.12, mid, r));
        bone(joint, mid, b, cut.link(mid, r, r * 1.16, b, rb));
      } else {
        bone(joint, a, b, cut.link(a, ra, r * 1.16, b, rb));
      }
    }

    final elbow = ar * 1.2,
        wrist = math.max(
          ar * 1.15,
          pr * (s.clawKind == 'cleaver' ? 0.42 : 0.5),
        );
    limb('arm$x', w[0], ar * 1.15, ar * 1.12, w[1], elbow);
    limb('fore$x', w[1], elbow, ar * 1.2, w[2], wrist);
    // The hand: two stones split from one, a third at the wrist.
    final hand = 'hand$x', long = w[3] - w[2];
    final split = (p.open + p.hinge * 0.25 + p.along * 0.1).normalized();
    final crack = split.dot(w[2] + long * 0.57 + p.open * (pr * 0.03));
    final palm = <Stone>[];
    for (final (way, k) in const [(-0.36, 1.0), (0.4, 0.94)]) {
      final side = way.sign;
      // (They start clear of the wrist, that it turns free of them.)
      // (A great one further, or it runs back into the arm.)
      final from =
          wrist * (s.clawKind == 'cleaver' ? 0.95 : 0.65) / long.length;
      final f = (from + 0.5 + 0.52 * k) / 2;
      palm.add(
        cut.chunk(
          w[2] + long * f + p.open * (pr * way),
          p.open * (pr * 0.74 * k),
          p.hinge * (pr * 0.92 * k),
          p.along * (long.length * (f - from) + pr * 0.1),
          cuts: 11,
          rough: 0.2,
          more: [Cut(split * -side, -side * crack + pr * 0.015, inner: true)],
        ),
      );
      lay(hand, palm.last);
    }
    // (Its far end no corner of which comes out of the two.)
    final into = w[2] + long * 0.42;
    bone(
      hand,
      w[2],
      into,
      cut.seated(
        palm,
        pr * 0.62,
        (r) => cut.link(w[2], wrist, wrist * 1.12, into, r, at: 0.3),
        (c, _) => (c - w[2]).dot(p.along) > long.length * 0.3,
      ),
    );
    // What stands on it.
    final long2 = math.min(ar * 1.5, 0.05 * u), high = Vector3(0, 1, 0);
    switch (s.clawKind) {
      case 'spiny':
        spikes('arm$x', w[0], w[1], high, 1, long2, ar * 0.5, from: 0.7);
        spikes('fore$x', w[1], w[2], high, 2, long2, ar * 0.5, to: 0.6);
        spikes(
          hand,
          w[2],
          w[3],
          p.open,
          2,
          pr * 0.8,
          pr * 0.36,
          from: 0.45,
          to: 0.8,
        );
      case 'raptor':
        spikes('fore$x', w[1], w[2], -p.open, 2, long2 * 1.1, ar * 0.55);
        spikes(hand, w[2], w[3], -p.open, 2, pr * 0.9, pr * 0.36);
      case 'cleaver':
        spikes(hand, w[2], w[3], p.open, 2, pr * 0.55, pr * 0.34);
    }
    if (const {'cones', 'thorns', 'armour', 'spines'}.contains(s.plates)) {
      // (On the outside of it, or on top of one that opens sideways.)
      final lies = p.hinge.y.abs() > 0.7;
      final out =
          p.hinge * ((lies ? p.hinge.y : p.hinge.x * c.side) < 0 ? -1.0 : 1.0);
      spikes(hand, w[2], w[3], out, 1, pr * 0.9, pr * 0.42, from: 0.45);
    }
    void finger(String joint, List<Vector3> q, Vector3 bite) {
      // (Bowed out, so there is a bite between the two.)
      final knee = q[1] - bite * (fr * 0.5), long = (q[2] - q[0]).length;
      final r = math.min(fr * 1.15, long * 0.26);
      knobs.add((joint, knee, r));
      bone(
        joint,
        q[0],
        knee,
        cut.link(q[0], r * 1.05, r * 1.14, knee, r, up: p.hinge),
      );
      if (s.clawKind == 'mitts') {
        // (Worn round at its end.)
        final end = q[2] - (q[2] - knee).normalized() * (r * 0.6);
        lay(
          joint,
          cut.holding([(knee, r), (end, r * 0.82)], cut.ways(12, 0.2)),
        );
      } else {
        lay(joint, cut.fang(knee, q[2], r, up: p.hinge));
      }
      if (s.clawKind == 'cleaver' && joint == hand) {
        // (Teeth down the inside of the one that stays, the biggest first:
        // the other shuts on them.)
        spikes(joint, q[0], knee, bite, 1, r * 0.8, r * 0.5, from: 0.55);
        spikes(joint, knee, q[2], bite, 1, r * 0.6, r * 0.4, to: 0.34);
      }
    }

    finger(hand, [for (final v in p.fixed) v + body], p.open);
    // (Its tip beside the other's, not in it.)
    finger('finger$x', [
      for (final (i, v) in p.moving.indexed)
        v + body + p.open * (fr * const [0.0, 0.4, 0.9][i]),
    ], -p.open);
  }

  // ------------------------------------------------------ legs, feelers
  for (final l in s.legs) {
    final p = [
      for (final q in rig.legPoints(l, rig.restAngles[l.suffix]!)) q + body,
    ];
    final r = l.radius, x = l.suffix;
    final knee = r * 1.06, ankle = r * 0.9;
    knobs
      ..add(('body', p[0], r * 0.85))
      ..add(('thigh$x', p[1], knee))
      ..add(('shin$x', p[2], ankle));
    bone(
      'thigh$x',
      p[0],
      p[1],
      cut.link(p[0], r * 0.85, r * 1.15, p[1], knee, at: 0.58),
    );
    // (Its top end is the knee, that the two turn on.)
    bone(
      'shin$x',
      p[1],
      p[2],
      cut.link(p[1], knee, r * 1.06, p[2], ankle, at: 0.5),
    );
    final along = p[3] - p[2], out = Vector3(l.side.toDouble(), 0, 0);
    if (s.legType == 'paddle' && l.pair == s.pairs - 1) {
      // (Broad as an oar, narrowed to its toe.)
      lay(
        'foot$x',
        blade(
          p[2],
          ankle,
          p[2] + along * 0.5,
          along.cross(Vector3(0, 1, 0)).normalized() * (r * 2.0),
          r * 0.42,
          p[3],
        ),
      );
    } else if (s.legType == 'blade') {
      // (A sickle: deep, thin, bowed out.)
      final bow = (out + Vector3(0, 0.4, 0)) * (r * 0.7);
      lay(
        'foot$x',
        blade(
          p[2],
          ankle,
          p[2] + along * 0.34 + bow,
          bow.normalized() * (r * 1.15),
          r * 0.42,
          p[3],
        ),
      );
    } else if (s.legType == 'stout') {
      final end = p[3] - along.normalized() * (ankle * 0.4);
      lay(
        'foot$x',
        cut.holding([(p[2], ankle), (end, ankle * 0.55)], cut.ways(11, 0.18)),
      );
    } else {
      lay('foot$x', cut.fang(p[2], p[3], ankle));
    }
    if (s.legType == 'spiky' || s.legType == 'hairy') {
      // (Splinters: a stone leg has no bristles to grow.)
      final fine = s.legType == 'hairy' ? 0.3 : 0.5;
      final long = math.max(r * (fine < 0.4 ? 1.6 : 1.9), 0.024 * u);
      final high = Vector3(0, 1, 0);
      if (plain < 4) spikes('thigh$x', p[0], p[1], high, 1, long, r * fine);
      spikes(
        'shin$x',
        p[1],
        p[2],
        out + high * 0.5,
        plain < 3 ? 2 : 1,
        long,
        r * fine,
      );
    }
  }
  for (final (f, name) in [
    for (final f in s.feelers)
      (f, s.feelerKind == 'whips' ? 'whip${f.suffix}' : 'antenna${f.suffix}'),
    for (final f in s.whipTips) (f, 'whipTip${f.suffix}'),
  ]) {
    lay(name, cut.fang(f.base + body, f.end + body, f.radius * 1.2, sides: 3));
  }

  // A spiral shell's first turn is broken away over the legs, wherever one
  // comes in any move.
  if (coiled) {
    final trunk = [
      for (final (j, q) in all)
        if (j == 'body') q,
    ];
    final carried = _carriedIn(rig);
    final turn = [
      for (final (i, (j, _)) in all.indexed)
        if (j == 'back') i,
    ].skip(1).take(7).toList();
    for (final l in s.legs) {
      final points = <Vector3>[];
      for (final bone in ['thigh', 'shin']) {
        final j = '$bone${l.suffix}';
        for (final (on, q) in all) {
          if (on != j) continue;
          final skin = StoneSkin(q, deep: 1).places;
          for (var k = 0; k < carried[j]!.length; k += 2) {
            final to =
                carried['back']![k] * Matrix4.inverted(carried[j]![k])
                    as Matrix4;
            for (final p in skin) {
              final at = to.transformed3(p);
              if (trunk.every((t) => t.out(at) > 0) &&
                  turn.any((i) => all[i].$2.holds(at))) {
                points.add(at);
              }
            }
          }
        }
      }
      for (final i in turn) {
        all[i] = ('back', clearOfPoints(all[i].$2, points, 0.004 * u));
      }
    }
  }

  // No stone in an eye, nor up in front of it: one that an arm or anything
  // else that moves comes over in some move stands a little further along.
  final swept = _Swept(rig, all);
  for (var i = 0; i < s.eyes.length; i++) {
    final was = s.eyes[i], r = was.radius, side = was.at.x;
    if (side < 0) continue;
    // (Two that are a pair stay one.)
    final pair = [
      i,
      if (side > 0)
        for (final (k, e) in s.eyes.indexed)
          if ((e.at - Vector3(-side, was.at.y, was.at.z)).length < r) k,
    ];
    bool free((Vector3, Vector3) e) =>
        !swept.over(e.$1, e.$2, r) && !swept.hides(e.$1, e.$2, r);
    if (pair.every((k) => free((eyes[k].$2, eyes[k].$3)))) continue;
    final spots = [
      for (var sv = 0.96; sv > -0.1; sv -= 0.04)
        for (
          var a = side == 0 ? 0.0 : 0.05;
          a <= (side == 0 ? 0 : 2.2);
          a += 0.1
        )
          (sv, a, (sh.point(sv, a) - was.at).length2),
    ]..sort((a, b) => a.$3.compareTo(b.$3));
    for (final (sv, a, _) in spots) {
      final to = [
        for (final k in pair)
          () {
            final v = s.eyes[k].at.x < 0 ? -a : a;
            return seat(sh.point(sv, v), sh.normal(sv, v), r);
          }(),
      ];
      if (to.length > 1 && (to[0].$1 - to[1].$1).length < 2.2 * r) continue;
      if (to.any(
        (e) => eyes.indexed.any(
          (o) =>
              !pair.contains(o.$1) &&
              (o.$2.$2 - e.$1).length < (o.$2.$4 + r) * 1.1,
        ),
      )) {
        continue;
      }
      if (!to.every(free)) continue;
      for (final (q, k) in pair.indexed) {
        if (brows[k] case final b?) {
          all[b] = (
            'body',
            all[b].$2.moved(Matrix4.translation(to[q].$1 - eyes[k].$2)),
          );
        }
        eyes[k] = ('body', to[q].$1, to[q].$2, r);
      }
      break;
    }
  }
  for (final (on, at, n, r) in eyes) {
    for (final (i, (j, q)) in all.indexed) {
      if (j == on) all[i] = (j, clearOfEye(q, at, n, r));
    }
  }
  for (final (i, (j, q)) in all.indexed) {
    all[i] = (j, unlined(q, 0.004 * u));
  }

  // Its geodes: each is one of these stones, broken open where it shows.
  if (geodes.isNotEmpty) {
    final gone = <int>{};
    final r = geodes.first.size;
    final world = _standing(rig);
    for (final (i, made) in _opening(
      all,
      world,
      r,
      // (Not through an eye.)
      (j, whole, n) => [
        for (final (on, p, _, r) in eyes)
          if (on == j && whole.out(p) < r) n.dot(p) + r,
      ].fold(double.negativeInfinity, math.max),
    )) {
      final (joint, whole) = all[i];
      final open = openFace(made)!.$2;
      all[i] = (joint, made);
      // (What stood on the piece that is gone is gone with it.)
      for (final (k, (j, q)) in all.indexed) {
        if (k == i || j != joint || gone.contains(k)) continue;
        if (q.corners.any(
              (p) => open.n.dot(p) > open.d && whole.out(p) < -0.002 * u,
            ) &&
            q.corners.every(
              (p) => whole.out(p) > 0 || open.n.dot(p) > open.d,
            )) {
          gone.add(k);
        }
      }
    }
    for (final k in gone.toList()..sort((a, b) => b - a)) {
      all.removeAt(k);
      shade.removeAt(k);
    }
  }

  // Worn flat where one would stand in the ground.
  for (final (i, (j, q)) in all.indexed) {
    if (q.corners.every((c) => c.y >= 0)) continue;
    final flat = cutStone(q.corners.first, 20 * u, [
      for (final (_, c) in q.faces) c,
      Cut(Vector3(0, -1, 0), 0),
    ]);
    if (flat != null) all[i] = (j, flat);
  }

  // All of it on its joints, but what can never be seen: a face inside
  // another stone of its joint, or inside the knob that turns on its end.
  bool covered(List<Vector3> f, List<Stone> by) {
    bool held(Vector3 p) => by.any((o) => o.deep(p, 0.0008 * u));
    if (!f.every(held)) return false;
    // (Looked at all over: it may lie in one here and in the next there.)
    const n = 7;
    for (var k = 1; k + 1 < f.length; k++) {
      for (var i = 0; i <= n; i++) {
        for (var j = 0; i + j <= n; j++) {
          final p =
              f[0] + (f[k] - f[0]) * (i / n) + (f[k + 1] - f[0]) * (j / n);
          if (!held(p)) return false;
        }
      }
    }
    return true;
  }

  bool Function(List<Vector3>) hidden(String joint, Stone stone) {
    final by = [
      for (final o in all)
        if (o.$1 == joint && !identical(o.$2, stone)) o.$2,
    ];
    return (f) =>
        knobs.any(
          (k) =>
              k.$1 == joint && f.every((c) => (c - k.$2).length < k.$3 * 0.97),
        ) ||
        covered(f, by);
  }

  int count() {
    var n = 0;
    for (final (_, _, _, r) in eyes) {
      n += r > 0.03 ? 24 : 18;
    }
    for (final (joint, stone) in all) {
      final gone = hidden(joint, stone);
      for (final (f, c) in stone.faces) {
        if (!c.open && !gone(f)) n += f.length - 2;
      }
    }
    return n;
  }

  (List<MonsterPiece>, List<(String, Stone)>) fitted() {
    // No corner out through a neighbour, however far any move bends it.
    final moments = _bentIn(rig);
    final joints = {for (final (j, _) in all) j};
    for (final joint in joints) {
      final of = <String, List<Stone>>{};
      for (final (j, q) in all) {
        (of[j] ??= []).add(q);
      }
      final kids = [
        for (final j in joints)
          if (rig.parent[j] == joint) j,
      ];
      final up = joints.contains(rig.parent[joint]) ? rig.parent[joint] : null;
      // (The moments each joint is bent least and most, and some between.)
      final bends = <Map<String, Quaternion>>{};
      for (final j in [if (up != null) joint, ...kids]) {
        final bent = [for (final m in moments) (_bend(m[j]!), m)]
          ..sort((a, b) => a.$1.compareTo(b.$1));
        final by = [for (final (_, m) in bent) m];
        final n = joint == 'body' ? 3 : 7;
        for (var k = 0; k < n; k++) {
          bends.add(by[(by.length - 1) * k ~/ (n - 1)]);
        }
      }
      final at = [
        for (final (i, a) in all.indexed)
          if (a.$1 == joint) i,
      ];
      Matrix4 turn(String j, Map<String, Quaternion> m) =>
          Matrix4.compose(rig.bind[j]!, m[j]!, Vector3.all(1)) *
          Matrix4.translation(-rig.bind[j]!);
      final made = trimmed(
        [for (final i in at) all[i].$2],
        around: [
          for (final m in bends)
            [
              for (final j in kids) (turn(j, m), of[j]!),
              if (up != null) (Matrix4.inverted(turn(joint, m)), of[up]!),
            ],
        ],
        both: joint == 'body' || joint == 'back',
        side: joint == 'back' ? 0.2 : 0.08,
        keep: [
          for (final (_, c, r) in knobs)
            if (joint != 'body' &&
                joint != 'back' &&
                (c - rig.bind[joint]!).length < 1e-6)
              (c, r * 0.48),
        ],
      );
      for (final (k, q) in made.indexed) {
        all[at[k]] = (joint, unlined(q, 0.0012 * u));
      }
    }

    final meshes = <String, Mesher>{};
    Mesher on(String joint) =>
        meshes[joint] ??= Mesher(rig.bind[joint]!, texels: _texels);
    for (final (i, (joint, stone)) in all.indexed) {
      cut.lay(
        on(joint),
        stone,
        unit: u,
        worn: shade[i],
        sun: coiled && joint == 'back' ? 0.7 : 1,
        touching: (p) {
          var far = double.infinity;
          for (final o in all) {
            if (o.$1 == joint && !identical(o.$2, stone)) {
              far = math.min(far, o.$2.out(p));
            }
          }
          final close = 1 - (far / (0.022 * u)).clamp(0.0, 1.0);
          return coiled && joint == 'back' ? 0.45 * close : close;
        },
        hidden: hidden(joint, stone),
      );
    }
    for (final (j, at, n, r) in eyes) {
      eyeDome(on(j), at, n, r, ScTex.eye);
    }
    return (
      [
        for (final e in meshes.entries)
          MonsterPiece(
            e.key == 'body' ? 'shell' : e.key,
            e.key,
            e.value.build(),
          ),
      ],
      all,
    );
  }

  return StonesOf(count, fitted, eyes);
}
