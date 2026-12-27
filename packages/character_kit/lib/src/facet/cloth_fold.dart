import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';

import 'cloth.dart';
import 'drape.dart';
import 'mesh.dart';

/// How a kind of cloth falls over a kneeling figure ([ClothFold]). Lengths
/// that are shares are of the cloth's own (as it hangs standing).
class FoldCloth {
  const FoldCloth({
    required this.fall,
    required this.passes,
    required this.settle,
    required this.last,
    required this.gravity,
    required this.rest,
    required this.close,
    required this.gather,
    required this.bend,
    required this.pull,
    required this.stretch,
    required this.lastStretch,
    required this.slant,
    required this.lastSlant,
    required this.grip,
    required this.lastGrip,
    required this.hug,
    required this.hugReach,
    required this.rise,
    required this.front,
    required this.side,
    required this.back,
    required this.room,
    required this.foot,
    required this.core,
    required this.wall,
    required this.onThigh,
    required this.onShin,
    required this.middle,
    required this.level,
    required this.lie,
    required this.lieFrom,
    required this.lieRoom,
    required this.lieSlope,
    required this.hang,
    this.keep = 0,
    this.keepFrom = 0,
    this.keepTo = 1,
    this.by = 0,
    this.over = 0,
  });

  /// Steps it falls in, passes over the links in each, steps it settles
  /// in after, and the last passes that take out what is still stretched.
  final int fall, passes, settle, last;

  /// How far it falls each step (of the hips' height standing), and how
  /// much of that is left once it has settled.
  final double gravity, rest;

  /// From when (0-1 of the fall) it is gathered in from as wide as it
  /// starts to its own width.
  final double close;

  /// How short a link down (or between every other row, times [bend]) may
  /// bunch up.
  final double gather, bend;

  /// How firmly a link across is drawn back to its own length, and the
  /// most it ever gives (in the falling, in the last passes); corner to
  /// corner: its length, and the most in the last passes.
  final double pull, stretch, lastStretch, slant, lastSlant;

  /// How firmly the top of a leg holds what lies on it: falling, settling.
  final double grip, lastGrip;

  /// How far it is drawn in beside the legs each step (of the hips'
  /// height), and from how far off.
  final double hug, hugReach;

  /// How it starts: spread out round the hips, this far up from level
  /// (radians), and how far out in front, at the sides and behind.
  final double rise, front, side, back;

  /// Room between it and a leg (m); how much of the foot shape's width
  /// (made to clear a thick shoe) it goes round; how far over the floor a
  /// leg's underside may be (m, by size) for cloth to go round it, not
  /// under it.
  /// Within [core] (of a leg's own width) of its middle cloth is moved out
  /// only part of the way at once: which way is out turns over there.
  final double room, foot, core, wall;

  /// How firmly the chain over each thigh, over each shin and between
  /// the knees keeps over it, and how level the leg must lie for it.
  final double onThigh, onShin, middle, level;

  /// Cloth comes down onto what is under it: how firmly, from when (0-1
  /// of the fall), the room left (m, by size), how steeply it may slope off a
  /// leg; or it hangs, at least [hang] of its length under the hips.
  final double lie, lieFrom, lieRoom, lieSlope, hang;

  /// How much the front keeps to where it hangs, over the thighs and the
  /// knees, and where round the hips that is (how far to the front: 0 beside
  /// it, 1 straight ahead): none up to [keepFrom], all of it from [keepTo].
  final double keep, keepFrom, keepTo;

  /// Going down into a kneel: it is laid from where it hangs, further the
  /// lower it kneels, and is wholly that sheet from 1 / [by] of the way (0: it
  /// goes over from the one to the other evenly).
  final double by;

  /// How much further off the legs it is laid than its links (m, by size):
  /// the garment's own corners between them bow in.
  final double over;

  /// A buttoned coat's skirt.
  static const buttoned = FoldCloth(
    fall: 4,
    passes: 8,
    settle: 10,
    last: 6,
    gravity: 0.006239,
    rest: 0.9269,
    close: 0.2682,
    gather: 0.2279,
    bend: 1.79,
    pull: 0.01381,
    stretch: 1.96,
    lastStretch: 1.707,
    slant: 1.613,
    lastSlant: 2,
    grip: 1,
    lastGrip: 0.04057,
    hug: 0.005598,
    hugReach: 0.454,
    rise: 0.3393,
    front: 0.95,
    side: 0.7487,
    back: 0.95,
    room: 0.001309,
    foot: 0.6097,
    core: 0,
    wall: 0.015,
    onThigh: 0.1061,
    onShin: 0.006164,
    middle: 0.00479,
    level: 0.25,
    lie: 0.237,
    lieFrom: 0.3531,
    lieRoom: 0.03588,
    lieSlope: 0.9843,
    hang: 0.4278,
    keep: 0,
    keepFrom: 0.4844,
    keepTo: 1.1,
    by: 1.405,
    over: 0,
  );

  /// An open coat's skirt.
  static const coat = FoldCloth(
    fall: 12,
    passes: 3,
    settle: 33,
    last: 10,
    gravity: 0.002513,
    rest: 0.001394,
    close: 0.5531,
    gather: 0.3264,
    bend: 1.155,
    pull: 0.008595,
    stretch: 1.999,
    lastStretch: 1.843,
    slant: 2,
    lastSlant: 1.728,
    grip: 0.7454,
    lastGrip: 0.1895,
    hug: 0.01201,
    hugReach: 0.6472,
    rise: 0.6733,
    front: 0.5319,
    side: 0.95,
    back: 0.95,
    room: 0.002963,
    foot: 0.5871,
    core: 0,
    wall: 0.06618,
    onThigh: 0.06088,
    onShin: 0.06339,
    middle: 0.007714,
    level: 0.25,
    lie: 0.9249,
    lieFrom: 0.5064,
    lieRoom: 0.03116,
    lieSlope: 1.15,
    hang: 0.2961,
    keep: 0,
    keepFrom: 0.8859,
    keepTo: 0.9359,
    by: 1.935,
    over: 0,
  );

  /// A long skirt: soft, all the way round.
  static const skirt = FoldCloth(
    fall: 11,
    passes: 3,
    settle: 8,
    last: 29,
    gravity: 0.001437,
    rest: 0.006751,
    close: 0.95,
    gather: 0.01083,
    bend: 0.09134,
    pull: 0.05725,
    stretch: 1.902,
    lastStretch: 1.05,
    slant: 1.136,
    lastSlant: 1.917,
    grip: 0.4733,
    lastGrip: 1,
    hug: 0.002976,
    hugReach: 1,
    rise: 0.2835,
    front: 0.814,
    side: 0.95,
    back: 0.4202,
    room: 0.0004827,
    foot: 0.8228,
    core: 2,
    wall: 0.02995,
    onThigh: 0.004263,
    onShin: 0.0002278,
    middle: 0.7267,
    level: 2.129,
    lie: 0.03284,
    lieFrom: 0.2603,
    lieRoom: 0.001786,
    lieSlope: 19.9,
    hang: 0.6206,
    keep: 0.873,
    keepFrom: -1,
    keepTo: 0.6344,
    by: 1.844,
    over: 0,
  );

  /// Tassets: stiffer, all the way round.
  static const plates = FoldCloth(
    fall: 4,
    passes: 2,
    settle: 40,
    last: 21,
    gravity: 0.007487,
    rest: 0.1073,
    close: 0.4663,
    gather: 0.04961,
    bend: 1.322,
    pull: 0.0002278,
    stretch: 1.412,
    lastStretch: 1.248,
    slant: 1.644,
    lastSlant: 1.181,
    grip: 0.05964,
    lastGrip: 0.2302,
    hug: 0.0002591,
    hugReach: 0.1016,
    rise: 1.4,
    front: 0.07901,
    side: 0.211,
    back: 0.4,
    room: 2.309e-07,
    foot: 0.8925,
    core: 2,
    wall: 0.1524,
    onThigh: 0.04828,
    onShin: 0.01625,
    middle: 0.1721,
    level: 0.25,
    lie: 0.1692,
    lieFrom: 0.301,
    lieRoom: 0.01227,
    lieSlope: 11.66,
    hang: 0.3547,
    keep: 0.9841,
    keepFrom: 0.3,
    keepTo: 0.9493,
    by: 0,
    over: 0,
  );

  /// The kind [g] is.
  static FoldCloth of(ClothGrid g) => !g.cut.tents
      ? plates
      : g.cut.loop
      ? skirt
      : _closed(g)
      ? buttoned
      : coat;

  /// Whether a coat is worn closed: its two front edges meet.
  static bool _closed(ClothGrid g) =>
      (g.bind.first[1] - g.bind.last[1]).length < 0.25 * g.across[0][1];
}

/// Hanging cloth over a kneeling figure: laid out round the hips over the
/// legs folded under it, then let fall onto them and the floor, all of it
/// together. (Followed down from the hips as cloth hangs standing, a
/// kneeling figure's back chains end up in a heap on its feet and its front
/// ones stand off its thighs.)
///
/// Every step is small and nothing in it flips at an edge, so the same
/// pose nudged gives the same cloth nudged.
class ClothFold {
  ClothFold(this.rig, this.g) : _cloth = FoldCloth.of(g) {
    final rows = _rows = g.rows + 1, chains = g.chains;
    final f = _cloth;
    int at(int c, int k) => (c % chains) * rows + k;
    _count = chains * rows;
    final bind = Float64List(_count * 3);
    for (var c = 0; c < chains; c++) {
      for (var k = 0; k < rows; k++) {
        bind.setAll(at(c, k) * 3, g.bind[c][k].storage);
      }
    }
    // The links.
    final ends = <int>[], most = <double>[], least = <double>[];
    final kinds = <int>[];
    void link(int a, int b, double m, double l, int kind) {
      final x = bind[a * 3] - bind[b * 3];
      final y = bind[a * 3 + 1] - bind[b * 3 + 1];
      final z = bind[a * 3 + 2] - bind[b * 3 + 2];
      final long = math.sqrt(x * x + y * y + z * z);
      ends.addAll([a, b]);
      most.add(long * m);
      least.add(long * l);
      kinds.add(kind);
    }

    final n = g.across.length;
    for (var k = 1; k < rows; k++) {
      for (var c = 0; c < chains; c++) {
        link(at(c, k - 1), at(c, k), 1, f.gather, _down);
      }
      for (var c = 0; c < n; c++) {
        link(at(c, k), at(c + 1, k), 1, f.gather * 0.6, _across);
      }
      for (var c = 0; c < n; c++) {
        link(at(c, k - 1), at(c + 1, k), f.slant, 0, _corner);
        link(at(c + 1, k - 1), at(c, k), f.slant, 0, _corner);
      }
    }
    for (var k = 2; k < rows; k++) {
      for (var c = 0; c < chains; c++) {
        link(at(c, k - 2), at(c, k), 1, f.gather * f.bend, _down);
      }
    }
    _ends = Int32List.fromList(ends);
    _most = Float64List.fromList(most);
    _least = Float64List.fromList(least);
    _kind = Uint8List.fromList(kinds);
    // Where it is kept out of the legs: its points, along its links and
    // in the middle of its cells.
    final of = <int>[], shares = <double>[];
    void sample(List<int> i, List<double> w) {
      for (var e = 0; e < 4; e++) {
        of.add(e < i.length ? i[e] : 0);
        shares.add(e < i.length ? w[e] : 0);
      }
    }

    for (var k = 1; k < rows; k++) {
      for (var c = 0; c < chains; c++) {
        sample([at(c, k)], const [1]);
        for (final t in const [0.33, 0.67]) {
          sample([at(c, k - 1), at(c, k)], [1 - t, t]);
        }
      }
      for (var c = 0; c < n; c++) {
        for (final t in const [0.25, 0.5, 0.75]) {
          sample([at(c, k), at(c + 1, k)], [1 - t, t]);
        }
        for (final t in const [0.33, 0.67]) {
          for (final v in const [0.33, 0.67]) {
            sample(
              [at(c, k - 1), at(c + 1, k - 1), at(c, k), at(c + 1, k)],
              [(1 - t) * (1 - v), t * (1 - v), (1 - t) * v, t * v],
            );
          }
        }
      }
    }
    _of = Int32List.fromList(of);
    _share = Float64List.fromList(shares);
    // How round the shapes are along them.
    for (final p in [rig.easedThigh, rig.easedShin]) {
      _round.add(
        Float64List.fromList([
          for (var i = 0; i <= _cuts; i++) FacetDrape.round(p, i / _cuts),
        ]),
      );
    }
    _round.add(
      Float64List.fromList(List.filled(_cuts + 1, rig.footCapsule.$3 * f.foot)),
    );
    for (final r in _round) {
      _wide.add(r.fold(0.0, math.max));
    }
    final hips = rig.bindJoints['hips']!;
    _size = hips.y / _tallHips;
    // Each sample's room from each shape (standing, if that is less: what
    // is cut close stays close), how far down it hangs and how much of it
    // is pinned to the hips.
    _shapesAt([
      for (final j in _legs)
        Matrix4.translation(rig.bindJoints[facetJoints[j]]!),
    ]);
    final samples = _of.length ~/ 4;
    _room = Float64List(samples * 6);
    _hung = Float64List(samples);
    _pinned = Float64List(samples);
    _loose = Float64List(samples);
    _gain = Float64List(samples);
    _near = Uint8List(samples * 6);
    _nearFrom = Int32List(samples + 1);
    for (var s = 0; s < samples; s++) {
      var x = 0.0, y = 0.0, z = 0.0, sum = 0.0;
      for (var e = 0; e < 4; e++) {
        final w = _share[s * 4 + e], i = _of[s * 4 + e];
        x += bind[i * 3] * w;
        y += bind[i * 3 + 1] * w;
        z += bind[i * 3 + 2] * w;
        if (i % rows == 0) {
          _pinned[s] += w;
        } else {
          sum += w * w;
        }
      }
      _hung[s] = hips.y - y;
      _loose[s] = math.max(sum, 0.2);
      _gain[s] = sum / _loose[s];
      for (var c = 0; c < 6; c++) {
        _room[s * 6 + c] =
            math.min(f.room, _out(x, y, z, c) - 0.0005) +
            f.over * _size * (1 - _pinned[s]);
      }
    }
    // How much each chain keeps to where it hangs: those in front.
    for (final chain in g.bind) {
      final b = chain[0] - hips
        ..y = 0
        ..normalize();
      _front.add(
        f.keep * _smooth((b.z - f.keepFrom) / (f.keepTo - f.keepFrom)),
      );
    }
    // The chains over the legs: the nearest to each hip joint in front
    // (over the thigh) and behind (over the shin), and those in the
    // middle in front (between the knees; both edges of an open coat).
    for (var c = 0; c < chains; c++) {
      final b = g.bind[c][0] - hips;
      if (b.z > 0) {
        _middle.add(1 - _smooth((b.x.abs() / _size - 0.01) / 0.03));
      } else {
        _middle.add(0);
      }
    }
    for (final hip in const [11, 14]) {
      final x = rig.bindJoints[facetJoints[hip]]!.x;
      for (final front in const [true, false]) {
        var best = -1;
        var gap = double.infinity;
        for (var c = 0; c < chains; c++) {
          final z = g.bind[c][0].z - hips.z;
          if (front ? z <= 0 : z >= 0) continue;
          final d = ((front ? _facingX(c) : g.bind[c][0].x) - x).abs();
          if (d < gap) {
            gap = d;
            best = c;
          }
        }
        _over.add(best);
      }
    }
  }

  static const _legs = [11, 12, 13, 14, 15, 16];
  static const _cuts = 16;

  /// The hips' height the lengths marked "by size" are for (m).
  static const _tallHips = 0.95;
  static const _down = 0, _across = 1, _corner = 2;

  final ClothRig rig;
  final ClothGrid g;
  final FoldCloth _cloth;
  late final int _rows, _count;
  late final double _size;
  late final Int32List _ends, _of;
  late final Uint8List _kind;
  late final Float64List _most, _least, _share;
  late final Float64List _room, _hung, _pinned, _loose;

  /// How far each sample goes when it is moved by one (its pinned share does
  /// not go with it).
  late final Float64List _gain;
  final _round = <Float64List>[], _middle = <double>[], _front = <double>[];

  /// The shapes near sample s: [_near] from [_nearFrom] of s to of s + 1.
  late final Uint8List _near;
  late final Int32List _nearFrom;

  /// The widest of each kind of shape.
  final _wide = <double>[];

  /// The chain over the left thigh, the left shin, the right thigh, the
  /// right shin (-1: none).
  final _over = <int>[];

  /// Each leg shape as posed: its start, its way, 1 / its length squared.
  final _cap = Float64List(6 * 7);
  double _floor = double.negativeInfinity;

  /// Where chain [c] is across the front: an open coat's edges count as
  /// halfway to the next chain, so each goes with its own leg.
  double _facingX(int c) {
    final x = g.bind[c][0].x;
    if (g.cut.loop || (c > 0 && c < g.chains - 1)) return x;
    return (x + g.bind[c == 0 ? 1 : g.chains - 2][0].x) / 2;
  }

  /// The leg shapes where the legs' joints are ([_legs]' order).
  void _shapesAt(List<Matrix4> joints) {
    final (heel, toe, _) = rig.footCapsule;
    void put(int i, Vector3 a, Vector3 b) {
      final d = b - a, o = i * 7;
      _cap
        ..setAll(o, a.storage)
        ..setAll(o + 3, d.storage);
      _cap[o + 6] = d.length2 < 1e-12 ? 0 : 1 / d.length2;
    }

    final at = [for (final j in joints) j.getTranslation()];
    for (var s = 0; s < 6; s += 3) {
      put(s, at[s], at[s + 1]);
      put(s + 1, at[s + 1], at[s + 2]);
      final foot = joints[s + 2];
      put(
        s + 2,
        foot.transformed3(Vector3(heel[0], heel[1], heel[2])),
        foot.transformed3(Vector3(toe[0], toe[1], toe[2])),
      );
    }
  }

  double _radius(int c, double t) {
    final r = _round[c % 3], f = t * _cuts;
    final i = f >= _cuts ? _cuts - 1 : f.toInt();
    return r[i] + (r[i + 1] - r[i]) * (f - i);
  }

  /// How far (x, y, z) is outside shape [c]; [_nx], [_ny], [_nz]: the way
  /// out; [_deep]: how much of it at once ([FoldCloth.core]). Beside a leg lying on the floor that is out along the floor:
  /// cloth goes round it, never under it.
  double _out(double x, double y, double z, int c) {
    final o = c * 7;
    final rx = x - _cap[o], ry = y - _cap[o + 1], rz = z - _cap[o + 2];
    final dx = _cap[o + 3], dy = _cap[o + 4], dz = _cap[o + 5];
    var t = (rx * dx + ry * dy + rz * dz) * _cap[o + 6];
    t = t < 0 ? 0 : (t > 1 ? 1 : t);
    final ex = rx - dx * t, ez = rz - dz * t;
    var ey = ry - dy * t;
    final r = _radius(c, t);
    if (ey < 0 && _floor.isFinite) {
      final gap = (_cap[o + 1] + dy * t - r - _floor) / _size;
      ey *= _smooth((gap - 0.01) / _cloth.wall);
    }
    final l = math.sqrt(ex * ex + ey * ey + ez * ez);
    final k = l < 1e-9 ? 0.0 : 1 / l;
    _nx = ex * k;
    _ny = ey * k;
    _nz = ez * k;
    _deep = _cloth.core > 0 ? math.min(1.0, l / (r * _cloth.core)) : 1;
    return l - r;
  }

  double _nx = 0, _ny = 0, _nz = 0, _deep = 1;

  /// Notes which samples are near which shapes, for the next few passes
  /// (most of the cloth is well away from most of them).
  void _look(Float64List p) {
    var n = 0;
    for (var s = 0; s < _hung.length; s++) {
      _nearFrom[s] = n;
      var x = 0.0, y = 0.0, z = 0.0;
      for (var e = s * 4; e < s * 4 + 4; e++) {
        final w = _share[e], i = _of[e] * 3;
        x += p[i] * w;
        y += p[i + 1] * w;
        z += p[i + 2] * w;
      }
      for (var c = 0; c < 6; c++) {
        final o = c * 7;
        final rx = x - _cap[o], ry = y - _cap[o + 1], rz = z - _cap[o + 2];
        final dx = _cap[o + 3], dy = _cap[o + 4], dz = _cap[o + 5];
        var t = (rx * dx + ry * dy + rz * dz) * _cap[o + 6];
        t = t < 0 ? 0 : (t > 1 ? 1 : t);
        final ex = rx - dx * t, ez = rz - dz * t, ey = ry - dy * t;
        final reach = _wide[c % 3] + 0.08 * _size;
        final l = ex * ex + ez * ez + (ey > 0 ? ey * ey : 0);
        if (l < reach * reach) _near[n++] = c;
      }
    }
    _nearFrom[_hung.length] = n;
  }

  /// How high what is under (x, z) reaches: the top of a leg, sloping off
  /// it down to the floor.
  double _under(double x, double z) {
    var best = _floor;
    final slope = _cloth.lieSlope;
    final tip = slope / math.sqrt(1 + slope * slope);
    for (var c = 0; c < 6; c++) {
      final o = c * 7;
      final dx = _cap[o + 3], dy = _cap[o + 4], dz = _cap[o + 5];
      final flat = dx * dx + dz * dz;
      final rx = x - _cap[o], rz = z - _cap[o + 2];
      var t = flat < 1e-6 ? (dy > 0 ? 1.0 : 0.0) : (rx * dx + rz * dz) / flat;
      t = t < 0 ? 0 : (t > 1 ? 1 : t);
      final top = _cap[o + 1] + dy * t;
      if (top + _wide[c % 3] <= best) continue;
      final r = _radius(c, t);
      final ex = rx - dx * t, ez = rz - dz * t;
      final d = math.sqrt(ex * ex + ez * ez), edge = r * tip;
      final y =
          top +
          (d < edge
              ? math.sqrt(r * r - d * d)
              : math.sqrt(r * r - edge * edge) - (d - edge) * slope);
      if (y > best) best = y;
    }
    return best;
  }

  /// Which way leg [side]'s thigh (or [shin]) lies, level, how surely (0:
  /// upright), and where it starts.
  (Vector3, double, Vector3) _lying(int side, {bool shin = false}) {
    final o = (side * 3 + (shin ? 1 : 0)) * 7;
    final way = Vector3(_cap[o + 3], 0, _cap[o + 5]);
    final flat = way.length;
    final at = Vector3(_cap[o], _cap[o + 1], _cap[o + 2]);
    if (flat < 1e-6) return (Vector3(0, 0, 1), 0, at);
    final long = math.sqrt(flat * flat + _cap[o + 4] * _cap[o + 4]);
    return (way / flat, _smooth(flat / long / _cloth.level - 0.3), at);
  }

  /// The cloth's points for the joints at [j], its top row at [top] and
  /// the floor at [floorY]. [hung]: where it hangs; the front keeps to
  /// that ([FoldCloth.keep]) and, going down, so does all of it the less it
  /// kneels ([kneel], 0-1; [FoldCloth.by]), and the rest is laid to it: one sheet, never two mixed.
  List<List<Vector3>> solve(
    List<Matrix4> j,
    List<Vector3> top,
    double floorY,
    List<List<Vector3>> hung,
    double kneel,
  ) {
    final rows = _rows, chains = g.chains, f = _cloth;
    final hipsBind = rig.bindJoints['hips']!;
    final tall = hipsBind.y;
    final hips = j[FJ.hips].getRotation();
    final hipsY = j[FJ.hips].getTranslation().y;
    _floor = floorY;
    _shapesAt([for (final i in _legs) j[i]]);
    // (which way it faces: the hips' turn about straight up)
    final q = Quaternion.fromRotation(hips)..normalize();
    final n = math.sqrt(q.w * q.w + q.y * q.y);
    final w = n < 1e-6 ? 1.0 : q.w / n, y = n < 1e-6 ? 0.0 : q.y / n;
    final cos = w * w - y * y, sin = 2 * w * y;
    // (how far the garment's own corners hang under each point)
    final low = Float64List(_count);
    for (var c = 0; c < chains; c++) {
      for (var k = 1; k < rows; k++) {
        for (final v in g.corners[c * g.rows + k - 1]) {
          final i = c * rows + k;
          low[i] = math.max(low[i], -hips.transformed(v).y);
        }
      }
    }
    // Which chains are held over what: (chain, across it, a point on its
    // line, how firmly).
    final guides = <(int, Vector3, Vector3, double)>[];
    final thighs = [_lying(0), _lying(1)];
    for (var side = 0; side < 2; side++) {
      for (final shin in const [false, true]) {
        final c = _over[side * 2 + (shin ? 1 : 0)];
        final (way, sure, at) = shin ? _lying(side, shin: true) : thighs[side];
        final firm = sure * (shin ? f.onShin : f.onThigh);
        if (c < 0 || firm <= 0) continue;
        guides.add((c, Vector3(way.z, 0, -way.x), at, firm));
      }
    }
    final between = thighs[0].$1 * thighs[0].$2 + thighs[1].$1 * thighs[1].$2;
    final mid = math.min(thighs[0].$2, thighs[1].$2) * f.middle;
    if (mid > 0 && between.length > 1e-6) {
      between.normalize();
      final at = (thighs[0].$3 + thighs[1].$3) * 0.5;
      for (var c = 0; c < chains; c++) {
        final firm = _middle[c] * mid;
        if (firm <= 0) continue;
        guides.add((c, Vector3(between.z, 0, -between.x), at, firm));
      }
    }

    // Laid out round the hips, over the legs: in front, the way the
    // thighs go.
    final p = Float64List(_count * 3);
    for (var c = 0; c < chains; c++) {
      final b = g.bind[c][0] - hipsBind
        ..y = 0
        ..normalize();
      final out = Vector3(b.x * cos + b.z * sin, 0, b.z * cos - b.x * sin);
      final left = _smooth(0.5 + _facingX(c) / 0.16);
      final way = Vector3(
        _cap[3] * left + _cap[3 * 7 + 3] * (1 - left),
        0,
        _cap[5] * left + _cap[3 * 7 + 5] * (1 - left),
      );
      final l = way.length;
      if (l > 1e-6) {
        final share =
            _smooth(b.z / 0.6) * math.min(1.0, l / (g.bind[0][0].y * 0.25));
        out
          ..scale(1 - share)
          ..add(way * (share / l))
          ..normalize();
      }
      final end = b.z > 0 ? f.front : f.back;
      final far = f.side + (end - f.side) * b.z * b.z;
      final flat = math.cos(f.rise) * far, up = math.sin(f.rise);
      var long = 0.0;
      for (var k = 0; k < rows; k++) {
        if (k > 0) long += g.down[c][k - 1];
        final o = (c * rows + k) * 3;
        p[o] = top[c].x + out.x * long * flat;
        p[o + 1] = top[c].y + long * up;
        p[o + 2] = top[c].z + out.z * long * flat;
      }
    }
    for (var c = 0; c < chains; c++) {
      final keep = 1 - (1 - _front[c]) * (f.by > 0 ? kneel : 1);
      for (var k = 0; k < rows; k++) {
        final i = c * rows + k, o = i * 3;
        _free[i] = k == 0 ? 0 : 1 - keep;
        _keep[i] = k == 0 ? 0 : keep * keep;
        for (var e = 0; e < 3; e++) {
          _hang[o + e] = hung[c][k][e];
          p[o + e] += (_hang[o + e] - p[o + e]) * keep;
        }
      }
    }
    final links = _most.length;
    final wide = Float64List(links), most = Float64List(links);
    for (var l = 0; l < links; l++) {
      final a = _ends[l * 2] * 3, b = _ends[l * 2 + 1] * 3;
      final x = p[a] - p[b], y = p[a + 1] - p[b + 1], z = p[a + 2] - p[b + 2];
      wide[l] = math.max(_most[l], math.sqrt(x * x + y * y + z * z));
    }

    // Let fall, gathered in as it comes down.
    final was = Float64List(_count * 3), hold = Float64List(_count);
    for (var s = 1; s <= f.fall + f.settle; s++) {
      final t = s / f.fall, falling = s <= f.fall;
      final open = 1 - _smooth((t - f.close) / (1 - f.close));
      for (var l = 0; l < links; l++) {
        most[l] = _most[l] + (wide[l] - _most[l]) * open;
      }
      final fall = falling
          ? 1.0
          : math.max(f.rest, 1 - (s - f.fall) / f.settle);
      _lie = f.lie * _smooth((t - f.lieFrom) / (1.01 - f.lieFrom));
      for (var i = 0; i < _count; i++) {
        if (i % rows != 0) p[i * 3 + 1] -= f.gravity * tall * fall;
      }
      if (f.hug > 0) _hug(p, f.hug * tall * fall * _smooth(t), tall);
      was.setAll(0, p);
      final grip = falling ? f.grip : f.lastGrip;
      _hold(p, hold, grip);
      _look(p);
      for (var it = 0; it < f.passes; it++) {
        _pass(p, most, low, guides, hipsY, it.isOdd, f.pull * fall, f.stretch);
        if (it + 2 != f.passes) continue;
        // (what lies on a leg does not slide on it)
        for (var i = 0; i < _count; i++) {
          final o = i * 3;
          p[o] += (was[o] - p[o]) * hold[i];
          p[o + 2] += (was[o + 2] - p[o + 2]) * hold[i];
        }
      }
    }
    // Drawn together where it is still stretched, free to bunch up.
    _lie = f.lie;
    for (var s = 1; s <= f.last; s++) {
      if (s % 5 == 1) _look(p);
      final t = math.min(1.0, s / (f.last * 0.6));
      final give = math.min(f.stretch, f.lastStretch);
      _pass(
        p,
        _most,
        low,
        guides,
        hipsY,
        s.isOdd,
        0,
        f.stretch + (give - f.stretch) * t,
        corner: f.lastSlant,
        last: true,
      );
    }
    return [
      for (var c = 0; c < chains; c++)
        [for (var k = 0; k < rows; k++) Vector3.array(p, (c * rows + k) * 3)],
    ];
  }

  /// How much of the laid sheet is used, kneeling [kneel] (0-1).
  double share(double kneel) =>
      _cloth.by > 0 ? _smooth(kneel * _cloth.by) : kneel;

  double _lie = 0;

  /// How freely each point is laid, how firmly it is kept to where it hangs,
  /// and where that is.
  late final _free = Float64List(_count), _keep = Float64List(_count);
  late final _hang = Float64List(_count * 3);

  /// The points drawn in, level, [far] towards the legs near them.
  void _hug(Float64List p, double far, double tall) {
    for (var i = 0; i < _count; i++) {
      if (i % _rows == 0) continue;
      final o = i * 3;
      var x = 0.0, z = 0.0, sum = 1e-9;
      for (var c = 0; c < 6; c++) {
        final d = math.max(0.0, _out(p[o], p[o + 1], p[o + 2], c));
        final w = math.exp(-2 * d / (_cloth.hugReach * tall));
        final pull = w * math.min(1.0, d / (0.03 * tall));
        x -= _nx * pull;
        z -= _nz * pull;
        sum += w;
      }
      p[o] += x / sum * far;
      p[o + 2] += z / sum * far;
    }
  }

  /// How much each point is held where it is ([grip] at most): lying on
  /// top of a leg.
  void _hold(Float64List p, Float64List hold, double grip) {
    for (var i = 0; i < _count; i++) {
      hold[i] = 0;
      if (i % _rows == 0) continue;
      for (var c = 0; c < 6; c++) {
        final d = _out(p[i * 3], p[i * 3 + 1], p[i * 3 + 2], c);
        if (d > 0.04 || _ny <= 0.2) continue;
        final near = d < 0.02 ? 1.0 : (0.04 - d) / 0.02;
        final up = math.min(1.0, (_ny - 0.2) / 0.4);
        hold[i] = math.max(hold[i], near * up * grip);
      }
    }
  }

  /// One pass over it all ([back]: in the other order, so no side is
  /// always first): the links, the chains held over the legs, out of the
  /// legs, down onto what is under it, up from the floor.
  void _pass(
    Float64List p,
    Float64List most,
    Float64List low,
    List<(int, Vector3, Vector3, double)> guides,
    double hipsY,
    bool back,
    double pull,
    double stretch, {
    double? corner,
    bool last = false,
  }) {
    final rows = _rows;
    for (var m = 0; m < most.length; m++) {
      final i = back ? most.length - 1 - m : m;
      final a = _ends[i * 2], b = _ends[i * 2 + 1];
      final wa = _free[a], wb = _free[b];
      final x = p[b * 3] - p[a * 3];
      final y = p[b * 3 + 1] - p[a * 3 + 1];
      final z = p[b * 3 + 2] - p[a * 3 + 2];
      final l = math.sqrt(x * x + y * y + z * z);
      double off;
      if (l > most[i]) {
        off = l - most[i];
        final kind = _kind[i];
        if (kind != _down) {
          // (soft past its length, up to the most it ever gives)
          final give = kind == _corner && corner != null
              ? math.min(stretch, corner)
              : stretch;
          final hard = most[i] * give;
          off = l > hard ? l - hard + (hard - most[i]) * pull : off * pull;
        }
      } else if (!last && l < _least[i]) {
        off = l - _least[i];
      } else {
        continue;
      }
      if (l < 1e-9 || wa + wb < 1e-6) continue;
      final k = off / l / (wa + wb);
      p[a * 3] += x * k * wa;
      p[a * 3 + 1] += y * k * wa;
      p[a * 3 + 2] += z * k * wa;
      p[b * 3] -= x * k * wb;
      p[b * 3 + 1] -= y * k * wb;
      p[b * 3 + 2] -= z * k * wb;
    }
    for (final (c, side, at, firm) in guides) {
      for (var k = 1; k < rows; k++) {
        final o = (c * rows + k) * 3;
        final off =
            ((p[o] - at.x) * side.x + (p[o + 2] - at.z) * side.z) *
            firm *
            _free[c * rows + k];
        p[o] -= side.x * off;
        p[o + 2] -= side.z * off;
      }
    }
    for (var i = 0; i < _count; i++) {
      final hold = _keep[i];
      if (hold <= 0) continue;
      for (var o = i * 3; o < i * 3 + 3; o++) {
        p[o] += (_hang[o] - p[o]) * hold;
      }
    }
    final samples = _hung.length;
    for (var m = 0; m < samples; m++) {
      final s = back ? samples - 1 - m : m;
      final from = _nearFrom[s], to = _nearFrom[s + 1];
      if (from == to) continue;
      var x = 0.0, y = 0.0, z = 0.0;
      for (var e = s * 4; e < s * 4 + 4; e++) {
        final w = _share[e];
        if (w == 0) break;
        final i = _of[e] * 3;
        x += p[i] * w;
        y += p[i + 1] * w;
        z += p[i + 2] * w;
      }
      for (var n = from; n < to; n++) {
        final c = _near[n];
        var d = _out(x, y, z, c) - _room[s * 6 + c];
        if (d >= 0) continue;
        final nx = _nx, ny = _ny, nz = _nz, deep = _deep;
        if (_pinned[s] > 0) d = _hungFrom(p, s, c, d);
        if (d >= 0) continue;
        d *= deep;
        _move(p, s, nx * -d, ny * -d, nz * -d);
        // (where that has put it)
        final moved = -d * _gain[s];
        x += nx * moved;
        y += ny * moved;
        z += nz * moved;
      }
    }
    if (_lie > 0) {
      final f = _cloth;
      for (var m = 0; m < samples; m++) {
        final s = back ? samples - 1 - m : m;
        if (_pinned[s] > 0) continue;
        var x = 0.0, y = 0.0, z = 0.0;
        for (var e = s * 4; e < s * 4 + 4; e++) {
          final w = _share[e], i = _of[e] * 3;
          x += p[i] * w;
          y += p[i + 1] * w;
          z += p[i + 2] * w;
        }
        final hang = hipsY - _hung[s] * f.hang;
        if (y <= hang) continue;
        final off = y - math.max(hang, _under(x, z) + f.lieRoom * _size);
        if (off > 0) _move(p, s, 0, -off * _lie, 0);
      }
    }
    for (var i = 0; i < _count; i++) {
      if (i % rows == 0) continue;
      final f = _floor + 0.003 + low[i];
      if (p[i * 3 + 1] < f) p[i * 3 + 1] = f;
    }
  }

  /// Sample [s]'s [d] out of shape [c], where it hangs from a point pinned
  /// to the hips that is in that leg itself (bowed over it): the cloth
  /// comes out of it further down, it is not thrown out at the waist.
  double _hungFrom(Float64List p, int s, int c, double d) {
    var x = 0.0, y = 0.0, z = 0.0;
    for (var e = s * 4; e < s * 4 + 4; e++) {
      final w = _share[e], i = _of[e];
      if (w == 0) break;
      if (i % _rows != 0) continue;
      x += p[i * 3] * w;
      y += p[i * 3 + 1] * w;
      z += p[i * 3 + 2] * w;
    }
    final pin = _pinned[s];
    return d - pin * math.min(0.0, _out(x / pin, y / pin, z / pin, c));
  }

  /// Sample [s] moved by (x, y, z), by the points it is between.
  void _move(Float64List p, int s, double x, double y, double z) {
    for (var e = s * 4; e < s * 4 + 4; e++) {
      final w = _share[e], i = _of[e];
      if (w == 0) break;
      if (i % _rows == 0) continue;
      final k = w / _loose[s];
      p[i * 3] += x * k;
      p[i * 3 + 1] += y * k;
      p[i * 3 + 2] += z * k;
    }
  }
}

double _smooth(double x) {
  final t = x.clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}
