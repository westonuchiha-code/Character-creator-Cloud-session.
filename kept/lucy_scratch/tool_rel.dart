// Works out the way each of the junkyard ape's forearm doors goes
// through each move, so that it keeps out of the hands, the arms, the
// chest, the head and the other doors, and writes them down
// (lib/src/junk_ape/doors.g.dart). Run it after changing a move, the
// arms or the doors.
//
// A way is a place (ApeDoorPlace) at every key. The best one through
// the whole move is found: the least line cut through anything, over
// every ready-made ape, with a price for going off its slide and for
// moving, and three things it may never do: cut any piece worse than it
// does with its slide alone, come off its arm, go under the ground.
//
//   flutter test tool/junk_ape_doors_test.dart [--dart-define=MOVES=a,b]
//     [--dart-define=KNUCKLES=bumper] --dart-define=PART=file:
//     the ways of only those moves with those knuckles, as JSON
//   flutter test tool/junk_ape_doors_test.dart --dart-define=JOIN=f1,f2
//     writes doors.g.dart from those files
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';
import 'package:monster_kit/src/junk_ape/doors.dart';

import '../test/ape_clash.dart';
import '../test/ape_doors.dart';

const _moves = String.fromEnvironment('MOVES');
const _part = String.fromEnvironment('PART');
const _join = String.fromEnvironment('JOIN');
const _out = 'lib/src/junk_ape/doors.g.dart';

const _nv = 13, _nq = 11, _all = _nv * _nq * _nq;
(int, int, int) _steps(int s) =>
    (s ~/ (_nq * _nq) - 6, s ~/ _nq % _nq - 5, s % _nq - 5);
const _still = (6 * _nq + 5) * _nq + 5;
ApeDoorPlace _place(double v, double t, double o) =>
    (v * apeDoorSteps.$1, t * apeDoorSteps.$2, o * apeDoorSteps.$3);

/// Its last frame stays, or it is not a move of the body: left alone.
const _skip = {'ko'};

/// The moves that follow one another with no fade: these are worked out
/// first to last, each starting where the one before it ends.
const _chain = ['staggered', 'stagger', 'staggerUp'];

/// The loops a game fades into and out of: the doors may stand anywhere
/// in them. (The others stand as the moves made once start and end.)
const _free = {'guard', 'victory', 'idleWeak', 'idleBuffed', 'staggered'};

/// What a step from one key to the next costs, as metres of cut line:
/// enough that a door does not flap about to save a hair.
const _move = 0.25;

/// Which knuckles the ape has (KNUCKLES=wheels or bumper: do both).
const _knuckles = String.fromEnvironment('KNUCKLES', defaultValue: 'wheels');

/// How far off its arm a door may be at the nearest.
const _hold = 0.15;

double _toTriangle(Vector3 p, Vector3 a, Vector3 b, Vector3 c) {
  final n = (b - a).cross(c - a);
  if (n.length2 > 1e-12) {
    n.normalize();
    final on = p - n * (p - a).dot(n);
    if ((b - a).cross(on - a).dot(n) >= 0 &&
        (c - b).cross(on - b).dot(n) >= 0 &&
        (a - c).cross(on - c).dot(n) >= 0) {
      return (p - on).length;
    }
  }
  double edge(Vector3 u, Vector3 v) {
    final uv = v - u;
    if (uv.length2 < 1e-12) return (p - u).length;
    final s = ((p - u).dot(uv) / uv.length2).clamp(0.0, 1.0);
    return (u + uv * s - p).length;
  }

  return math.min(edge(a, b), math.min(edge(b, c), edge(c, a)));
}

/// One forearm door of the ape.
class _D {
  _D(MonsterModel m, this.part, this.skin)
    : side = part.name.substring(part.name.length - 1) {
    Vector3 bind(String j) => m.joints.firstWhere((x) => x.name == j).bind;
    final t = part.tris.p;
    points = {
      for (var i = 0; i < t.length; i += 3) Vector3(t[i], t[i + 1], t[i + 2]),
    }.toList();
    rest = bind(part.joint) - bind('elbow_$side');
    final sx = side == 'L' ? 1.0 : -1.0;
    way = (Vector3(sx * 3.75, 1.4, 3.2) - Vector3(sx * 3.7, 3.5, 1.4))
        .normalized();
    hinge = ApeDoor(
      points,
      bind(part.joint),
      bind('elbow_$side'),
      bind('fist_$side'),
      way,
    );
  }
  final ApePart part;
  final Tris skin;
  final String side;
  late final List<Vector3> points;
  late final Vector3 rest, way;
  late final ApeDoor hinge;

  /// Its places at the keys of the move being worked out.
  List<int> path = const [];

  (Vector3, Quaternion) base(MonsterClip c, int i) {
    final p = c.places[part.joint]!, r = c.rotations[part.joint]!;
    return (
      Vector3(p[i * 3], p[i * 3 + 1], p[i * 3 + 2]),
      Quaternion(r[i * 4], r[i * 4 + 1], r[i * 4 + 2], r[i * 4 + 3]),
    );
  }

  /// Where it is in its arm's space at key [i] of [c], at [p].
  Matrix4 at(MonsterClip c, int i, ApeDoorPlace p) {
    final (b, t) = base(c, i);
    final (v, q) = hinge.placed(b, t, p);
    return Matrix4.compose(v, q, Vector3.all(1));
  }

  Matrix4 along(MonsterClip c, int i) {
    if (path.isEmpty) return at(c, i, (0, 0, 0));
    final k = math.min(i, path.length - 2);
    final s = math.min(1.0, 1.0 * i - k);
    final (a, b) = (_steps(path[k]), _steps(path[k + 1]));
    double mix(int x, int y) => x * (1 - s) + y * s;
    return at(c, i, _place(mix(a.$1, b.$1), mix(a.$2, b.$2), mix(a.$3, b.$3)));
  }

  final _loose = <(int, int), double>{};

  /// How far off the arm it is, slid [slide] in all, at step [s].
  double off(double slide, int s) => _loose[((slide * 40).round(), s)] ??= () {
    final (v, t, o) = _steps(s);
    final base = rest + way * ((slide * 40).round() / 40);
    final (at, turn) = hinge.placed(
      base,
      Quaternion.identity(),
      _place(v.toDouble(), t.toDouble(), o.toDouble()),
    );
    final m = Matrix4.compose(at, turn, Vector3.all(1));
    final a = skin.p;
    var least = double.infinity;
    for (final p in points) {
      final q = m.transformed3(p);
      for (var i = 0; i < a.length; i += 9) {
        least = math.min(
          least,
          _toTriangle(
            q,
            Vector3(a[i], a[i + 1], a[i + 2]),
            Vector3(a[i + 3], a[i + 4], a[i + 5]),
            Vector3(a[i + 6], a[i + 7], a[i + 8]),
          ),
        );
      }
      if (least < _hold) break;
    }
    return least;
  }();
}

void main() {
  test('the ways of the forearm doors', () {
    if (_join.isNotEmpty) return _write();
    apeDoorsSwing = false;
    // (With one kind of knuckles, and each option of all the rest.)
    final start = junkApeType.start.copyWith(parts: {'knuckles': _knuckles});
    final apes = [
      buildMonsterModel(start),
      for (final s in junkApeType.slots)
        if (s.id != 'knuckles' && s.id != 'wear')
          for (final o in s.options)
            buildMonsterModel(
              start.copyWith(parts: {'knuckles': _knuckles, s.id: o.id}),
            ),
    ];
    final m = apes.first;
    // (Every piece any of them has, once each.)
    final parts = <ApePart>[];
    final seen = <String>{};
    // (The joints only another ready-made ape has, and which.)
    final from = <String, MonsterModel>{};
    for (final a in apes) {
      for (final p in apeParts(a)) {
        var sum = 0.0;
        for (final (i, x) in p.tris.p.indexed) {
          sum += x * (i % 7 + 1);
        }
        if (seen.add(
          '${p.name} ${p.tris.p.length} ${sum.toStringAsFixed(2)}',
        )) {
          parts.add(p);
          if (a != m && !m.joints.any((j) => j.name == p.joint)) {
            from[p.joint] = a;
          }
        }
      }
    }
    final doors = [
      for (final p in parts)
        if (isForearmDoor(p.name))
          _D(
            m,
            p,
            parts
                .firstWhere(
                  (q) =>
                      q.name ==
                      'forearm_${p.name.substring(p.name.length - 1)}',
                )
                .tris,
          ),
    ];
    print('${parts.length} pieces, ${doors.length} doors');
    final others = [
      for (final p in parts)
        if (!isForearmDoor(p.name)) p,
    ];
    Map<String, Matrix4> stand(String? id, int i) => {
      for (final a in {m, ...from.values})
        for (final e in apeWorld(a, id == null ? null : a.clip(id), i).entries)
          if (a == m || from[e.key] == a) e.key: e.value,
    };
    final bind = stand(null, 0);
    final want = _moves.isEmpty ? null : _moves.split(',').toSet();
    final ids = [
      ..._chain,
      for (final c in m.clips)
        if (!_chain.contains(c.id)) c.id,
    ];
    final ends = <String, Map<String, int>>{};
    final found = <String, Map<String, List<int>>>{};
    for (final id in ids) {
      if (_skip.contains(id) || want != null && !want.contains(id)) continue;
      final watch = Stopwatch()..start();
      final c = m.clip(id)!, last = c.times.length - 1;
      final world = [for (var i = 0; i <= last; i++) stand(id, i)];
      for (final d in doors) {
        d.path = const [];
      }
      // Each door's own list of what it could meet, per key, in its arm's
      // space; what it cuts at rest, and at the worst with its slide.
      final inArm = <(String, int), Matrix4>{};
      Matrix4 arm(String side, int i) =>
          inArm[(side, i)] ??= Matrix4.inverted(world[i]['elbow_$side']!);
      double doorsLine(_D a, _D b, int i) => cutLine(
        a.part.tris.under(a.along(c, i)),
        b.part.tris.under(
          arm(a.side, i) * world[i]['elbow_${b.side}']! * b.along(c, i),
        ),
      );
      final restLine = <(_D, Object), double>{};
      for (final d in doors) {
        final t = d.part.tris.under(
          Matrix4.translation(bind[d.part.joint]!.getTranslation()),
        );
        for (final o in others) {
          restLine[(d, o)] = cutLine(t, o.tris.under(bind[o.joint]!));
        }
        for (final o in doors) {
          restLine[(d, o)] = o == d
              ? 0
              : cutLine(t, o.part.tris.under(bind[o.part.joint]!));
        }
      }
      final cap = <(_D, Object), double>{};
      final deep = <(_D, Object), double>{};
      void most(_D d, Object o, double l) {
        if (l > cap[(d, o)]!) cap[(d, o)] = l;
        deep[(d, o)] = math.max(deep[(d, o)] ?? 0.03, cutDepth);
      }

      for (final d in doors) {
        for (final o in others) {
          cap[(d, o)] = restLine[(d, o)]!;
        }
        for (final o in doors) {
          cap[(d, o)] = restLine[(d, o)]!;
        }
        for (var i = 0; i <= last; i++) {
          final t = d.part.tris.under(d.along(c, i));
          for (final o in others) {
            final l = cutLine(
              t,
              o.tris.under(arm(d.side, i) * world[i][o.joint]!),
            );
            most(d, o, l);
          }
          for (final o in doors) {
            if (o == d) continue;
            final l = doorsLine(d, o, i);
            most(d, o, l);
          }
        }
      }
      double total() {
        var sum = 0.0;
        for (final d in doors) {
          for (var i = 0; i <= last; i++) {
            final t = d.part.tris.under(d.along(c, i));
            for (final o in others) {
              final l = cutLine(
                t,
                o.tris.under(arm(d.side, i) * world[i][o.joint]!),
              );
              sum += math.max(0, l - restLine[(d, o)]!);
            }
            for (final o in doors) {
              if (o == d) continue;
              sum += math.max(0, doorsLine(d, o, i) - restLine[(d, o)]!) / 2;
            }
          }
        }
        return sum / (last + 1);
      }

      final before = total();
      for (final pass in [0, 1, 2, 3]) {
        for (final d in doors) {
          final old = d.path;
          // What every place costs at every key.
          final cost = [
            for (var i = 0; i <= last; i++)
              () {
                final near = <(Tris, double, double, double)>[];
                final (bp, _) = d.base(c, i);
                final slide = (bp - d.rest).dot(d.way);
                bool close(Tris t) {
                  var s = 0.0;
                  for (var a = 0; a < 3; a++) {
                    final x = math.max(
                      0,
                      math.max(t.all[a] - bp[a], bp[a] - t.all[3 + a]),
                    );
                    s += x * x;
                  }
                  return s < 2.9 * 2.9;
                }

                for (final o in others) {
                  final t = o.tris.under(arm(d.side, i) * world[i][o.joint]!);
                  if (close(t))
                    near.add((
                      t,
                      restLine[(d, o)]!,
                      cap[(d, o)]!,
                      deep[(d, o)]!,
                    ));
                }
                for (final o in doors) {
                  if (o == d) continue;
                  final t = o.part.tris.under(
                    arm(d.side, i) *
                        world[i]['elbow_${o.side}']! *
                        o.along(c, i),
                  );
                  if (close(t))
                    near.add((
                      t,
                      restLine[(d, o)]!,
                      cap[(d, o)]!,
                      deep[(d, o)]!,
                    ));
                }
                double lowest(Matrix4 at) {
                  final w = world[i]['elbow_${d.side}']! * at;
                  var y = double.infinity;
                  for (final p in d.points) {
                    y = math.min(y, w.transformed3(p).y);
                  }
                  return y;
                }

                final ground = math.min(0.0, lowest(d.at(c, i, (0, 0, 0))));
                final hold = math.max(_hold, d.off(slide, _still)) + 0.01;
                final out = Float64List(_all);
                for (var s = 0; s < _all; s++) {
                  final (v, t, o) = _steps(s);
                  var sum = 0.03 * v.abs() + 0.05 * t.abs() + 0.05 * o.abs();
                  final loose = d.off(slide, s);
                  if (s != _still && loose > hold) {
                    out[s] = 1000 + loose;
                    continue;
                  }
                  final at = d.at(
                    c,
                    i,
                    _place(v.toDouble(), t.toDouble(), o.toDouble()),
                  );
                  final low = lowest(at);
                  if (low < ground - 0.005) sum += 200 * (ground - low);
                  final mine = d.part.tris.under(at);
                  for (final (t, rest, most, far) in near) {
                    final l = cutLine(mine, t);
                    if (l > rest) sum += l - rest;
                    if (l > most + 0.005) sum += 50 + 30 * (l - most);
                    if (l > 0 && cutDepth > far + 0.002)
                      sum += 50 + 100 * (cutDepth - far);
                  }
                  out[s] = sum;
                }
                return out;
              }(),
          ];
          final knots = [for (var i = 0; i < last; i++) i, last];
          final costs = [for (final i in knots) cost[i]];
          (double, List<int>) best(int? start, int? end) {
            var sum = Float64List.fromList(costs.first);
            if (start != null) {
              for (var s = 0; s < _all; s++) {
                if (s != start) sum[s] = double.infinity;
              }
            }
            final from = <Int32List>[];
            for (var k = 1; k < knots.length; k++) {
              var v = sum;
              var b = Int32List.fromList([for (var s = 0; s < _all; s++) s]);
              for (final (gap, count) in const [
                (_nq * _nq, _nv),
                (_nq, _nq),
                (1, _nq),
              ]) {
                final nv = Float64List(_all), nb = Int32List(_all);
                for (var s = 0; s < _all; s++) {
                  final i = s ~/ gap % count;
                  var o = s;
                  var x = v[s];
                  if (i > 0 && v[s - gap] + _move < x) {
                    x = v[s - gap] + _move;
                    o = s - gap;
                  }
                  if (i < count - 1 && v[s + gap] + _move < x) {
                    x = v[s + gap] + _move;
                    o = s + gap;
                  }
                  nv[s] = x;
                  nb[s] = b[o];
                }
                v = nv;
                b = nb;
              }
              for (var s = 0; s < _all; s++) {
                v[s] += costs[k][s];
              }
              sum = v;
              from.add(b);
            }
            var s = end ?? 0;
            if (end == null) {
              for (var o = 1; o < _all; o++) {
                if (sum[o] < sum[s]) s = o;
              }
            }
            final total = sum[s];
            final way = List.filled(knots.length, 0);
            for (var k = knots.length - 1; k >= 0; k--) {
              way[k] = s;
              if (k > 0) s = from[k - 1][s];
            }
            return (total, way);
          }

          final joint = d.part.joint;
          final (int?, int?) held = switch (id) {
            'stagger' => (_still, ends['staggered']?[joint] ?? _still),
            'staggerUp' => (ends['staggered']?[joint] ?? _still, _still),
            _ => (_still, _still),
          };
          var (sum, way) = best(held.$1, held.$2);
          if (_free.contains(id)) {
            // (A loop: it ends where it starts, wherever is best.)
            final order = [for (var s = 0; s < _all; s++) s]
              ..sort((a, b) => costs.first[a].compareTo(costs.first[b]));
            final all = Float64List(_all);
            for (final x in costs) {
              for (var s = 0; s < _all; s++) {
                all[s] += x[s];
              }
            }
            final steady = [for (var s = 0; s < _all; s++) s]
              ..sort((a, b) => all[a].compareTo(all[b]));
            for (final s in {...order.take(6), ...steady.take(6)}) {
              final (x, w) = best(s, s);
              if (x < sum) (sum, way) = (x, w);
            }
          }
          d.path = way;
          if (pass == 3 && old.isNotEmpty && way.every((s) => s == _still)) {
            d.path = [for (final _ in way) _still];
          }
        }
      }
      ends[id] = {for (final d in doors) d.part.joint: d.path.last};
      found[id] = {
        for (final d in doors)
          if (d.path.any((s) => s != _still))
            d.part.joint: [
              for (final s in d.path) ...[
                _steps(s).$1,
                _steps(s).$2,
                _steps(s).$3,
              ],
            ],
      };
      print(
        'WAY $id: cut line ${before.toStringAsFixed(2)} -> '
        '${total().toStringAsFixed(2)} m a frame, ${watch.elapsed.inSeconds} s',
      );
    }
    if (_part.isNotEmpty)
      File(_part).writeAsStringSync(
        jsonEncode({
          for (final e in found.entries) '$_knuckles/${e.key}': e.value,
        }),
      );
  }, timeout: Timeout.none);
}

void _write() {
  final all = <String, Map<String, List<int>>>{};
  for (final f in _join.split(',')) {
    final j = jsonDecode(File(f).readAsStringSync()) as Map<String, dynamic>;
    for (final e in j.entries) {
      all[e.key] = {
        for (final d in (e.value as Map<String, dynamic>).entries)
          d.key: (d.value as List).cast<int>(),
      };
    }
  }
  final b = StringBuffer()
    ..writeln('/// Written by tool/junk_ape_doors_test.dart (see doors.dart):')
    ..writeln('/// for each kind of knuckles, move and forearm door, its place')
    ..writeln("/// at every key, three letters, each so many steps from 'm'.")
    ..writeln('library;')
    ..writeln()
    ..writeln('const junkApeDoorPaths = <String, String>{');
  for (final e in all.entries) {
    for (final d in e.value.entries) {
      final way = String.fromCharCodes([
        for (final s in d.value) apeDoorZero + s,
      ]);
      b
        ..writeln("  '${e.key}/${d.key}':")
        ..writeln("      '$way',");
    }
  }
  b.writeln('};');
  File(_out).writeAsStringSync('$b');
}
