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

  /// An open coat's skirt.
  static const coat = FoldCloth(
    fall: 13,
    passes: 3,
    settle: 18,
    last: 14,
    gravity: 0.004759,
    rest: 0.09526,
    close: 0.3174,
    gather: 0.3473,
    bend: 1.221,
    pull: 0.006732,
    stretch: 1.96,
    lastStretch: 1.63,
    slant: 1.4,
    lastSlant: 1.365,
    grip: 0.8793,
    lastGrip: 0.2106,
    hug: 0.01245,
    hugReach: 0.1286,
    rise: 0.6183,
    front: 1,
    side: 1,
    back: 0.9,
    room: 0.001666,
    foot: 0.7,
    core: 0,
    wall: 0.02851,
    onThigh: 0.05604,
    onShin: 0.02383,
    middle: 0.007572,
    level: 0.44,
    lie: 0.6951,
    lieFrom: 0.5039,
    lieRoom: 0.008526,
    lieSlope: 1.141,
    hang: 0.4325,
  );

  /// A long skirt: soft, all the way round.
  static const skirt = FoldCloth(
    fall: 18,
    passes: 5,
    settle: 9,
    last: 29,
    gravity: 0.001718,
    rest: 0.1066,
    close: 0.4403,
    gather: 0.02502,
    bend: 0.1981,
    pull: 0.03065,
    stretch: 1.945,
    lastStretch: 1.356,
    slant: 1.296,
    lastSlant: 1.16,
    grip: 1,
    lastGrip: 0.5911,
    hug: 0.007829,
    hugReach: 0.05016,
    rise: 0.25,
    front: 0.9,
    side: 0.9,
    back: 0.5865,
    room: 0.001,
    foot: 0.55,
    core: 2,
    wall: 0.04487,
    onThigh: 0.06338,
    onShin: 0.006702,
    middle: 0.07949,
    level: 0.7704,
    lie: 0.1244,
    lieFrom: 0.2562,
    lieRoom: 0.001102,
    lieSlope: 35.26,
    hang: 0.4304,
  );

  /// A short skirt: it lies on the thighs.
  static const short = FoldCloth(
    fall: 23,
    passes: 6,
    settle: 9,
    last: 18,
    gravity: 0.001648,
    rest: 0.01075,
    close: 0.8503,
    gather: 0.5057,
    bend: 0.3537,
    pull: 0.01293,
    stretch: 1.805,
    lastStretch: 1.05,
    slant: 1.4,
    lastSlant: 1.138,
    grip: 1,
    lastGrip: 1,
    hug: 0.001584,
    hugReach: 0.1192,
    rise: 0.288,
    front: 0.7182,
    side: 0.9,
    back: 0.5,
    room: 0.0009488,
    foot: 0.6821,
    core: 1,
    wall: 0.7534,
    onThigh: 0.06642,
    onShin: 0,
    middle: 1,
    level: 0.3157,
    lie: 0.04009,
    lieFrom: 0.3259,
    lieRoom: 0.02795,
    lieSlope: 4.024,
    hang: 0.2605,
  );

  /// Tassets: stiffer, all the way round.
  static const plates = FoldCloth(
    fall: 5,
    passes: 7,
    settle: 40,
    last: 21,
    gravity: 0.002855,
    rest: 0.6075,
    close: 0.9,
    gather: 0.4157,
    bend: 0.8039,
    pull: 0.009946,
    stretch: 1.689,
    lastStretch: 1.35,
    slant: 1.35,
    lastSlant: 1.05,
    grip: 0.04621,
    lastGrip: 0.626,
    hug: 0.000907,
    hugReach: 0.2995,
    rise: 1.122,
    front: 0.8057,
    side: 0.4462,
    back: 0.5924,
    room: 4.065e-06,
    foot: 0.5658,
    core: 1.5,
    wall: 0.3944,
    onThigh: 0.01864,
    onShin: 0.02017,
    middle: 0.003448,
    level: 1.034,
    lie: 0.1695,
    lieFrom: 0.3045,
    lieRoom: 0.009986,
    lieSlope: 9.682,
    hang: 0.37,
  );

  /// The kind [g] is. [knee]: how high the knees are, standing.
  static FoldCloth of(ClothGrid g, double knee) {
    if (!g.cut.tents) return plates;
    if (!g.cut.loop) return coat;
    return g.bind.every((chain) => chain.last.y > knee) ? short : skirt;
  }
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
  ClothFold(this.rig, this.g)
    : _cloth = FoldCloth.of(g, rig.bindJoints['lowerLegL']!.y) {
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
    for (final p in [rig.thighProfile, rig.shinProfile]) {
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
        _room[s * 6 + c] = math.min(f.room, _out(x, y, z, c) - 0.0005);
      }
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
  final _round = <Float64List>[], _middle = <double>[];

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
  /// the floor at [floorY].
  List<List<Vector3>> solve(List<Matrix4> j, List<Vector3> top, double floorY) {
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

  double _lie = 0;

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
      final wa = a % rows == 0 ? 0.0 : 1.0, wb = b % rows == 0 ? 0.0 : 1.0;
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
      if (l < 1e-9 || wa + wb == 0) continue;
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
            ((p[o] - at.x) * side.x + (p[o + 2] - at.z) * side.z) * firm;
        p[o] -= side.x * off;
        p[o + 2] -= side.z * off;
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
