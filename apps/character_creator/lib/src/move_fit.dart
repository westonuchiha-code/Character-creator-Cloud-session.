// How well a move fits a body: where the figure runs into itself or the
// floor while a clip plays, measured on its skinned triangles.
//
// The figure's surface is sampled (every triangle of every skinned mesh,
// a point every couple of centimetres) and each sample belongs to the
// part of the body its heaviest joints make: the trunk (hips, spine,
// chest), the head, each upper arm, fore arm and hand, each thigh, shin
// and foot, the hair (with what is worn on the head), a bag (what is
// carried on the trunk). At a moment of a clip each
// part's outline is taken in its own joint's frame (slices along the
// part, the furthest sample each way round every slice), and a sample of
// another part that lies inside that outline is that deep in it.
//
// What is measured (metres, at the figure's own size):
//   armTrunk   a fore arm or hand in the hips, the spine or the chest
//   armHead    a fore arm or hand in the head
//   armLeg     a fore arm or hand in a thigh or a shin
//   legLeg     a shin or foot in the other leg
//   hands      a hand in the other hand or fore arm, fore arm in fore arm
//   floor      anything of the body under the floor
//   hairBody   the hair in the trunk or an arm
//   bagBody    the bag in the trunk, or an arm in the bag
//
// A number is a hint to look, not a verdict: shins on the thighs when
// kneeling are right, a fore arm sunk in the chest is not. What already
// touches standing still ([MoveFitBody.rest]) is taken off.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart' show movesFitRedMm, movesFitYellowMm;
import 'package:engine3d/engine3d.dart';

/// What is measured, in the order of [MoveFitBody.measure]'s answer.
const moveFitKinds = [
  'armTrunk',
  'armHead',
  'armLeg',
  'legLeg',
  'hands',
  'floor',
  'hairBody',
  'bagBody',
];

/// The parts of the body, by name.
const moveFitParts = [
  'hips',
  'spine',
  'chest',
  'head',
  'left upper arm',
  'right upper arm',
  'left fore arm',
  'right fore arm',
  'left hand',
  'right hand',
  'left thigh',
  'right thigh',
  'left shin',
  'right shin',
  'left foot',
  'right foot',
  'hair',
  'bag',
];

/// The meshes that are the head itself (an exported file's and the
/// stage rig's names); anything else on the head is worn on it.
const _bareHead = ['body', 'face', 'head', 'skull'];

const _hips = 0, _spine = 1, _chest = 2, _head = 3;
const _uaL = 4, _uaR = 5, _faL = 6, _faR = 7, _hL = 8, _hR = 9;
const _thL = 10, _thR = 11, _shL = 12, _shR = 13, _ftL = 14, _ftR = 15;
const _hair = 16, _bag = 17;
const _parts = 18;

/// The joint whose frame a part's outline is taken in.
const _frameJoint = [
  'hips',
  'spine',
  'chest',
  'head',
  'upperArmL',
  'upperArmR',
  'lowerArmL',
  'lowerArmR',
  'handL',
  'handR',
  'upperLegL',
  'upperLegR',
  'lowerLegL',
  'lowerLegR',
  'footL',
  'footR',
  'head',
  'chest',
];

/// The joint a limb runs towards (its outline is sliced along it).
const _towards = {
  _uaL: 'lowerArmL',
  _uaR: 'lowerArmR',
  _faL: 'handL',
  _faR: 'handR',
  _thL: 'lowerLegL',
  _thR: 'lowerLegR',
  _shL: 'footL',
  _shR: 'footR',
};

int? _partOf(String joint) {
  switch (joint) {
    case 'hips':
      return _hips;
    case 'spine':
      return _spine;
    case 'chest':
      return _chest;
    case 'neck' || 'head':
      return _head;
    case 'upperArmL':
      return _uaL;
    case 'upperArmR':
      return _uaR;
    case 'lowerArmL':
      return _faL;
    case 'lowerArmR':
      return _faR;
    case 'handL':
      return _hL;
    case 'handR':
      return _hR;
    case 'footL':
      return _ftL;
    case 'footR':
      return _ftR;
  }
  if (joint.contains('upperLegL')) return _thL;
  if (joint.contains('upperLegR')) return _thR;
  if (joint.contains('lowerLegL')) return _shL;
  if (joint.contains('lowerLegR')) return _shR;
  // (the bends of a shoulder and an elbow, as the legs' above)
  if (joint.contains('upperArmL')) return _uaL;
  if (joint.contains('upperArmR')) return _uaR;
  if (joint.contains('lowerArmL')) return _faL;
  if (joint.contains('lowerArmR')) return _faR;
  return null;
}

/// (what goes in, what it goes into) for each of [moveFitKinds] but the
/// floor.
const _pairs = <String, List<(List<int>, List<int>)>>{
  'armTrunk': [
    ([_faL, _faR, _hL, _hR], [_hips, _spine, _chest]),
  ],
  'armHead': [
    ([_faL, _faR, _hL, _hR], [_head]),
  ],
  'armLeg': [
    ([_faL, _faR, _hL, _hR], [_thL, _thR, _shL, _shR]),
  ],
  'legLeg': [
    ([_shL, _ftL], [_thR, _shR, _ftR]),
    ([_shR, _ftR], [_thL, _shL, _ftL]),
  ],
  'hands': [
    ([_hL], [_hR, _faR]),
    ([_hR], [_hL, _faL]),
    ([_faL], [_faR]),
  ],
  'hairBody': [
    ([_hair], [_hips, _spine, _chest, _uaL, _uaR, _faL, _faR]),
  ],
  'bagBody': [
    ([_bag], [_hips, _spine, _chest]),
    ([_uaL, _uaR, _faL, _faR, _hL, _hR], [_bag]),
  ],
  'sleeveHead': [
    ([_uaL, _uaR], [_head]),
  ],
  'armHat': [
    ([_uaL, _uaR, _faL, _faR, _hL, _hR], [_hair]),
  ],
  'hemLeg': [
    ([_hips, _spine], [_thL, _thR]),
  ],
  'bagLeg': [
    ([_bag], [_thL, _thR, _shL, _shR]),
    ([_thL, _thR, _shL, _shR], [_bag]),
  ],
};

/// What is measured besides [moveFitKinds] when a garment is checked
/// against the figure without it (tool/garment_fit_test.dart):
///   sleeveHead an upper arm (a full sleeve) in the head
///   armHat     an arm or hand in what is worn on the head
///   hemLeg     the hips or the waist (a top's hem) in a thigh
///   bagLeg     the bag in a leg, or a leg in the bag
///   wornFloor  what is worn on the head, or a bag, under the floor
const moveFitClothesKinds = [
  'sleeveHead',
  'armHat',
  'hemLeg',
  'bagLeg',
  'wornFloor',
];

/// One thing measured at one moment.
class MoveFitHit {
  const MoveFitHit(this.depth, this.count, this.part, this.into, this.at);

  /// Metres the deepest sample is inside (0 or less: clear).
  final double depth;

  /// How many samples are more than a centimetre (at Juno's size) in.
  final int count;

  /// The parts (of [moveFitParts]) the deepest sample belongs to and is
  /// in; [into] -1: the floor.
  final int part, into;

  /// Where the deepest sample is.
  final Vector3 at;

  static final none = MoveFitHit(0, 0, -1, -1, Vector3.zero());
}

class _Mesh {
  _Mesh(this.node, this.mesh);
  final Node node;
  final Mesh mesh;
  late Matrix4 world;
}

/// A figure whose moves are measured: [root] of a character as a game
/// loads it (engine3d's [loadGltfModel] of the export) or as the stage
/// builds it. [size]: the figure's against Juno's (depths are counted
/// from a centimetre of hers).
class MoveFitBody {
  MoveFitBody(
    this.root, {
    this.size = 1,
    double step = 0.02,
    bool clothes = false,
  }) : _kinds = [...moveFitKinds, if (clothes) ...moveFitClothesKinds] {
    _collect(root, null);
    updateSkins(root);
    _worlds();
    final at = <int>[], v = <int>[], bary = <double>[], part = <int>[];
    for (final (mi, m) in _meshes.indexed) {
      final skin = m.node.skin;
      final mesh = m.mesh;
      final own = m.node.name.contains('hair')
          ? _hair
          : _bagMeshes.contains(m.node)
          ? _bag
          : null;
      // (what is worn on the head, a hat, a hood's brim, headphones,
      // goes with the hair: the head's own outline is the body's)
      final bare = _bareHead.any(m.node.name.contains);
      // (what is carried on the trunk, a backpack, a bum bag, a pouch
      // on its strap, is the bag)
      final gear = m.node.name.contains('gear');
      if (skin == null && own == null) continue;
      final per = skin == null
          ? 0
          : skin.jointIndices.length ~/ mesh.vertexCount;
      final jointPart = skin == null
          ? const <int?>[]
          : [for (final j in skin.joints) _partOf(j.name)];
      final p = mesh.positions, ix = mesh.indices;
      final w = [0.0, 0.0, 0.0];
      for (var t = 0; t + 2 < ix.length; t += 3) {
        final a = ix[t], b = ix[t + 1], c = ix[t + 2];
        double edge(int i, int j) {
          final dx = p[i * 3] - p[j * 3];
          final dy = p[i * 3 + 1] - p[j * 3 + 1];
          final dz = p[i * 3 + 2] - p[j * 3 + 2];
          return math.sqrt(dx * dx + dy * dy + dz * dz);
        }

        final longest = math.max(edge(a, b), math.max(edge(b, c), edge(c, a)));
        final n = (longest / (step * size)).ceil().clamp(1, 10);
        for (var i = 0; i <= n; i++) {
          for (var j = 0; i + j <= n; j++) {
            w[0] = i / n;
            w[1] = j / n;
            w[2] = 1 - w[0] - w[1];
            var seg = own;
            if (seg == null) {
              final sum = List.filled(_parts, 0.0);
              for (final (k, vi) in [a, b, c].indexed) {
                for (var q = 0; q < per; q++) {
                  final ji = skin!.jointIndices[vi * per + q];
                  if (ji >= jointPart.length) continue;
                  final jp = jointPart[ji];
                  if (jp != null) sum[jp] += w[k] * skin.weights[vi * per + q];
                }
              }
              var best = -1;
              for (var s = 0; s < _parts; s++) {
                if (sum[s] > 0 && (best < 0 || sum[s] > sum[best])) best = s;
              }
              if (best < 0) continue;
              seg = best == _head && !bare
                  ? _hair
                  : gear && best <= _chest
                  ? _bag
                  : best;
            }
            at.add(mi);
            v
              ..add(a)
              ..add(b)
              ..add(c);
            bary
              ..add(w[0])
              ..add(w[1])
              ..add(w[2]);
            part.add(seg);
          }
        }
      }
    }
    _at = Int32List.fromList(at);
    _v = Int32List.fromList(v);
    _bary = Float32List.fromList(bary);
    _part = Int8List.fromList(part);
    _pos = Float32List(at.length * 3);
    for (var s = 0; s < _parts; s++) {
      _of.add(
        Int32List.fromList([
          for (var i = 0; i < part.length; i++)
            if (part[i] == s) i,
        ]),
      );
    }
    // Each part's own axes, in its joint's frame, standing.
    final joints = <String, Matrix4>{};
    root.visit(
      Matrix4.identity(),
      (n, w) => joints.putIfAbsent(n.name, () => w.clone()),
    );
    for (var s = 0; s < _parts; s++) {
      final j = _joints[_frameJoint[s]];
      if (j == null) {
        _axes.add(null);
        continue;
      }
      final back = Matrix4.inverted(joints[_frameJoint[s]]!);
      final to = joints[_towards[s]];
      final from = joints[_frameJoint[s]]!.getTranslation();
      final world = to == null
          ? Vector3(0, 1, 0)
          : (to.getTranslation() - from).normalized();
      final a = back.transformed3(from + world) - back.transformed3(from);
      a.normalize();
      final other = a.y.abs() < 0.9 ? Vector3(0, 1, 0) : Vector3(1, 0, 0);
      final u = a.cross(other)..normalize();
      final w = a.cross(u)..normalize();
      _axes.add((a, u, w));
    }
    rest = measure();
  }

  final Node root;
  final double size;
  final List<String> _kinds;

  /// Parts that are in others on purpose (of [moveFitParts]), not measured:
  /// a hand in a pocket.
  Set<(int, int)> pocketed = const {};

  final _meshes = <_Mesh>[];
  final _bagMeshes = <Node>{};
  final _joints = <String, Node>{};
  final _of = <Int32List>[];
  final _axes = <(Vector3, Vector3, Vector3)?>[];
  late final Int32List _at, _v;
  late final Float32List _bary, _pos;
  late final Int8List _part;

  /// What is already in what standing still, by [moveFitKinds]: measured
  /// in the pose the figure was given in; set it again once the figure
  /// stands as it does in a game (a file's own pose has the arms straight
  /// down against the body, which no clip does).
  late List<MoveFitHit> rest;

  /// The box round the figure as last measured: (least, most).
  (Vector3, Vector3) get bounds {
    final lo = Vector3.all(double.infinity), hi = Vector3.all(-double.infinity);
    for (var i = 0; i < _at.length; i++) {
      final p = Vector3(_pos[i * 3], _pos[i * 3 + 1], _pos[i * 3 + 2]);
      Vector3.min(lo, p, lo);
      Vector3.max(hi, p, hi);
    }
    return (lo, hi);
  }

  /// The outline of part [s] as last measured, in words (to check it).
  String debugPart(int s) {
    _outline(s);
    final n = _count[s];
    final out = StringBuffer(
      '${moveFitParts[s]}: ${_of[s].length} samples, $n slices of '
      '${_slice[s].toStringAsFixed(3)} from ${_lo[s].toStringAsFixed(3)}; '
      'axes ${_axes[s]}\n',
    );
    for (var b = 0; b < n; b++) {
      final r = _radius[s]!.sublist(b * _rings, (b + 1) * _rings);
      out.writeln(
        '  $b: mid ${_mid[s]!.sublist(b * 4, b * 4 + 4).map((v) => v.toStringAsFixed(2)).join(',')} '
        'r ${r.map((v) => v < 0 ? '--' : (v * 100).toStringAsFixed(0)).join(' ')}',
      );
    }
    return out.toString();
  }

  /// How many samples each part has (by [moveFitParts]).
  List<int> get samples => [for (final o in _of) o.length];

  void _collect(Node n, Node? bag) {
    // (what is not shown, a hand's other shapes, is not measured)
    if (!n.visible) return;
    final name = n.name;
    if (name.isNotEmpty) _joints.putIfAbsent(name, () => n);
    final inBag = bag ?? (name.contains('bag') ? n : null);
    if (n.mesh != null && !name.contains('mover')) {
      _meshes.add(_Mesh(n, n.mesh!));
      if (inBag != null) _bagMeshes.add(n);
    }
    for (final c in n.children) {
      _collect(c, inBag);
    }
  }

  final _frames = <Node, Matrix4>{};

  void _worlds() {
    final all = <Node, Matrix4>{};
    root.visit(Matrix4.identity(), (n, w) => all[n] = w.clone());
    for (final m in _meshes) {
      m.world = all[m.node]!;
    }
    _frames
      ..clear()
      ..addEntries([for (final j in _joints.values) MapEntry(j, all[j]!)]);
  }

  // The outlines, made again at every moment: every part's box first
  // ([_boxOf]), then the outline of a part something may be in, once
  // ([_outline]). Most moments nothing is near most parts.
  static const _rings = 32;
  final _lo = Float64List(_parts), _slice = Float64List(_parts);
  final _count = Int32List(_parts);
  final _backs = List<Matrix4?>.filled(_parts, null);
  final _radius = List<Float32List?>.filled(_parts, null);
  final _mid = List<Float32List?>.filled(_parts, null);
  final _box = Float64List(_parts * 6);
  final _outlined = List<bool>.filled(_parts, false);

  /// Whether part [s] has an outline: enough samples, and a joint.
  bool _hasOutline(int s) => _axes[s] != null && _of[s].length >= 24;

  void _boxOf(int s) {
    _outlined[s] = false;
    if (!_hasOutline(s)) return;
    var x0 = double.infinity, y0 = double.infinity, z0 = double.infinity;
    var x1 = -double.infinity, y1 = -double.infinity, z1 = -double.infinity;
    for (final i in _of[s]) {
      final x = _pos[i * 3], y = _pos[i * 3 + 1], z = _pos[i * 3 + 2];
      if (x < x0) x0 = x;
      if (y < y0) y0 = y;
      if (z < z0) z0 = z;
      if (x > x1) x1 = x;
      if (y > y1) y1 = y;
      if (z > z1) z1 = z;
    }
    _box.setAll(s * 6, [x0, y0, z0, x1, y1, z1]);
  }

  void _outline(int s) {
    if (_outlined[s]) return;
    _outlined[s] = true;
    _count[s] = 0;
    if (!_hasOutline(s)) return;
    final axes = _axes[s]!;
    final own = _of[s];
    final back = Matrix4.inverted(_frames[_joints[_frameJoint[s]]!]!);
    _backs[s] = back;
    final (a, u, w) = axes;
    final ax = a.x, ay = a.y, az = a.z;
    final ux = u.x, uy = u.y, uz = u.z;
    final wx = w.x, wy = w.y, wz = w.z;
    final m = back.storage;
    final local = Float32List(own.length * 3);
    var lo = double.infinity, hi = -double.infinity;
    for (var i = 0; i < own.length; i++) {
      final o = own[i] * 3;
      final x = _pos[o], y = _pos[o + 1], z = _pos[o + 2];
      final lx = m[0] * x + m[4] * y + m[8] * z + m[12];
      final ly = m[1] * x + m[5] * y + m[9] * z + m[13];
      final lz = m[2] * x + m[6] * y + m[10] * z + m[14];
      final h = lx * ax + ly * ay + lz * az;
      local[i * 3] = h;
      local[i * 3 + 1] = lx * ux + ly * uy + lz * uz;
      local[i * 3 + 2] = lx * wx + ly * wy + lz * wz;
      if (h < lo) lo = h;
      if (h > hi) hi = h;
    }
    final n = ((hi - lo) / (0.025 * size)).ceil().clamp(1, 60);
    final slice = (hi - lo) / n + 1e-9;
    _lo[s] = lo;
    _slice[s] = slice;
    _count[s] = n;
    // (each slice's middle: the middle of its box)
    final mid = Float32List(n * 4)..fillRange(0, n * 4, double.nan);
    for (var i = 0; i < own.length; i++) {
      final b = ((local[i * 3] - lo) / slice).floor().clamp(0, n - 1) * 4;
      final x = local[i * 3 + 1], y = local[i * 3 + 2];
      if (mid[b].isNaN) {
        mid[b] = x;
        mid[b + 1] = x;
        mid[b + 2] = y;
        mid[b + 3] = y;
      } else {
        if (x < mid[b]) mid[b] = x;
        if (x > mid[b + 1]) mid[b + 1] = x;
        if (y < mid[b + 2]) mid[b + 2] = y;
        if (y > mid[b + 3]) mid[b + 3] = y;
      }
    }
    final r = Float32List(n * _rings)..fillRange(0, n * _rings, -1);
    for (var i = 0; i < own.length; i++) {
      final b = ((local[i * 3] - lo) / slice).floor().clamp(0, n - 1);
      final cx = (mid[b * 4] + mid[b * 4 + 1]) / 2;
      final cy = (mid[b * 4 + 2] + mid[b * 4 + 3]) / 2;
      final x = local[i * 3 + 1] - cx, y = local[i * 3 + 2] - cy;
      final ring =
          ((math.atan2(y, x) + math.pi) / (2 * math.pi) * _rings).floor() %
          _rings;
      final d = math.sqrt(x * x + y * y);
      if (d > r[b * _rings + ring]) r[b * _rings + ring] = d;
    }
    // (a gap in a ring: from its neighbours; a slice with too little
    // round it: no outline there)
    for (var b = 0; b < n; b++) {
      var filled = 0;
      for (var k = 0; k < _rings; k++) {
        if (r[b * _rings + k] >= 0) filled++;
      }
      if (filled < _rings ~/ 3) {
        r.fillRange(b * _rings, (b + 1) * _rings, -1);
        continue;
      }
      for (var k = 0; k < _rings; k++) {
        if (r[b * _rings + k] >= 0) continue;
        var before = 1, after = 1;
        while (r[b * _rings + (k - before) % _rings] < 0) {
          before++;
        }
        while (r[b * _rings + (k + after) % _rings] < 0) {
          after++;
        }
        // (a wide gap is an open side, as of half a skirt: no outline)
        if (before + after > _rings ~/ 3) {
          r[b * _rings + k] = -2;
          continue;
        }
        final ra = r[b * _rings + (k - before) % _rings];
        final rb = r[b * _rings + (k + after) % _rings];
        r[b * _rings + k] = ra + (rb - ra) * before / (before + after);
      }
      for (var k = 0; k < _rings; k++) {
        if (r[b * _rings + k] == -2) r[b * _rings + k] = -1;
      }
    }
    _radius[s] = r;
    _mid[s] = mid;
  }

  /// Whether a sample of part [f] can be in part [t]: their boxes meet (a
  /// part of too few samples for an outline has no box: it is tried).
  bool _boxesMeet(int f, int t) {
    if (!_hasOutline(t)) return false;
    if (!_hasOutline(f)) return true;
    for (var k = 0; k < 3; k++) {
      if (_box[f * 6 + k] > _box[t * 6 + 3 + k]) return false;
      if (_box[f * 6 + 3 + k] < _box[t * 6 + k]) return false;
    }
    return true;
  }

  /// Metres the sample [i] is inside the part [s] (below 0: outside).
  double _depth(int i, int s) {
    final n = _count[s];
    if (n == 0) return -1;
    final x = _pos[i * 3], y = _pos[i * 3 + 1], z = _pos[i * 3 + 2];
    final e = 0.0;
    final k = s * 6;
    if (x < _box[k] - e ||
        y < _box[k + 1] - e ||
        z < _box[k + 2] - e ||
        x > _box[k + 3] + e ||
        y > _box[k + 4] + e ||
        z > _box[k + 5] + e) {
      return -1;
    }
    final m = _backs[s]!.storage;
    final (a, u, w) = _axes[s]!;
    final lx = m[0] * x + m[4] * y + m[8] * z + m[12];
    final ly = m[1] * x + m[5] * y + m[9] * z + m[13];
    final lz = m[2] * x + m[6] * y + m[10] * z + m[14];
    final h = lx * a.x + ly * a.y + lz * a.z;
    final b = ((h - _lo[s]) / _slice[s]).floor();
    if (b < 0 || b >= n) return -1;
    final mid = _mid[s]!;
    if (mid[b * 4].isNaN) return -1;
    final px =
        lx * u.x + ly * u.y + lz * u.z - (mid[b * 4] + mid[b * 4 + 1]) / 2;
    final py =
        lx * w.x + ly * w.y + lz * w.z - (mid[b * 4 + 2] + mid[b * 4 + 3]) / 2;
    final ring =
        ((math.atan2(py, px) + math.pi) / (2 * math.pi) * _rings).floor() %
        _rings;
    final r = _radius[s]![b * _rings + ring];
    if (r < 0) return -1;
    final inside = r - math.sqrt(px * px + py * py);
    if (inside <= 0) return inside;
    // (It is no deeper than the way out along the part: to its end, or
    // to the nearest slice it is outside of: a fist under the jaw is as
    // deep as it is up into the head, not as far as it is from the face.)
    final lu = lx * u.x + ly * u.y + lz * u.z;
    final lw = lx * w.x + ly * w.y + lz * w.z;
    var out = math.min(h - _lo[s], _lo[s] + n * _slice[s] - h);
    for (final step in const [-1, 1]) {
      for (var o = b + step; o >= 0 && o < n; o += step) {
        final along = ((o - b).abs() - 0.5) * _slice[s];
        if (along >= out || along >= inside) break;
        if (mid[o * 4].isNaN) continue;
        final qx = lu - (mid[o * 4] + mid[o * 4 + 1]) / 2;
        final qy = lw - (mid[o * 4 + 2] + mid[o * 4 + 3]) / 2;
        final at =
            ((math.atan2(qy, qx) + math.pi) / (2 * math.pi) * _rings).floor() %
            _rings;
        final ro = _radius[s]![o * _rings + at];
        if (ro < 0) continue;
        if (ro - math.sqrt(qx * qx + qy * qy) <= 0) {
          out = along;
          break;
        }
      }
    }
    return math.min(inside, out);
  }

  /// Measures the figure as it is posed now: one [MoveFitHit] for each
  /// of [moveFitKinds] (and [moveFitClothesKinds], if asked for) ([rest] not taken off).
  List<MoveFitHit> measure() {
    updateSkins(root);
    _worlds();
    for (var i = 0; i < _at.length; i++) {
      final m = _meshes[_at[i]];
      final p = m.mesh.positions;
      final a = _v[i * 3] * 3, b = _v[i * 3 + 1] * 3, c = _v[i * 3 + 2] * 3;
      final wa = _bary[i * 3], wb = _bary[i * 3 + 1], wc = _bary[i * 3 + 2];
      final x = p[a] * wa + p[b] * wb + p[c] * wc;
      final y = p[a + 1] * wa + p[b + 1] * wb + p[c + 1] * wc;
      final z = p[a + 2] * wa + p[b + 2] * wb + p[c + 2] * wc;
      final w = m.world.storage;
      _pos[i * 3] = w[0] * x + w[4] * y + w[8] * z + w[12];
      _pos[i * 3 + 1] = w[1] * x + w[5] * y + w[9] * z + w[13];
      _pos[i * 3 + 2] = w[2] * x + w[6] * y + w[10] * z + w[14];
    }
    for (var s = 0; s < _parts; s++) {
      _boxOf(s);
    }
    final deep = 0.01 * size;
    final out = <MoveFitHit>[];
    for (final kind in _kinds) {
      var deepest = 0.0, count = 0, part = -1, into = -1, where = -1;
      if (kind == 'floor' || kind == 'wornFloor') {
        for (var i = 0; i < _at.length; i++) {
          if ((_part[i] >= _hair) != (kind == 'wornFloor')) continue;
          final d = -_pos[i * 3 + 1];
          if (d > deep) count++;
          if (d > deepest) {
            deepest = d;
            part = _part[i];
            where = i;
          }
        }
      } else {
        for (final (from, to) in _pairs[kind]!) {
          for (final f in from) {
            final near = [
              for (final t in to)
                if (!pocketed.contains((f, t)) && _boxesMeet(f, t)) t,
            ];
            if (near.isEmpty) continue;
            near.forEach(_outline);
            for (final i in _of[f]) {
              var most = 0.0, mostIn = -1;
              for (final t in near) {
                final d = _depth(i, t);
                if (d > most) {
                  most = d;
                  mostIn = t;
                }
              }
              if (most > deep) count++;
              if (most > deepest) {
                deepest = most;
                part = f;
                into = mostIn;
                where = i;
              }
            }
          }
        }
      }
      out.add(
        where < 0
            ? MoveFitHit.none
            : MoveFitHit(
                deepest,
                count,
                part,
                into,
                Vector3(
                  _pos[where * 3],
                  _pos[where * 3 + 1],
                  _pos[where * 3 + 2],
                ),
              ),
      );
    }
    return out;
  }
}

// ------------------------------------------------------------ fit markers

/// How many moments of a clip the export measures (evenly through it).
const moveFitMoments = 8;

/// The conflict code of each of [moveFitKinds] (EXPORTS.md, Fit markers:
/// `fitMarkers.moves`).
const moveFitCodes = [
  'armInTrunk',
  'armInHead',
  'armInLeg',
  'legInLeg',
  'handInHand',
  'underFloor',
  'hairInBody',
  'bagInBody',
];

/// The tool that writes move_fit_base.dart sets this: every clip's `fit`
/// then also says what was measured (`measured`: each of [moveFitKinds]
/// in thousandths of the figure's size).
bool moveFitKeepMeasured = false;

/// The figure of [body] played through a clip of [duration] seconds
/// ([pose] stands it at a time): for each of [moveFitKinds] the deepest
/// it goes at [moveFitMoments] moments, beyond what already touches
/// standing still ([MoveFitBody.rest]), and when. [pocketed]: the sides
/// ('L', 'R') whose hand is in the trousers' pocket, where it belongs.
List<(MoveFitHit, double)> measureClipFit(
  MoveFitBody body,
  double duration,
  void Function(double t) pose, {
  Set<String> pocketed = const {},
}) {
  body.pocketed = {
    for (final side in pocketed)
      for (final into in ['hips', side == 'L' ? 'left thigh' : 'right thigh'])
        (
          moveFitParts.indexOf(side == 'L' ? 'left hand' : 'right hand'),
          moveFitParts.indexOf(into),
        ),
  };
  final worst = [for (final _ in body.rest) (MoveFitHit.none, 0.0)];
  final depth = [for (final _ in body.rest) 0.0];
  for (var i = 0; i < moveFitMoments; i++) {
    final t = duration * (i + 0.5) / moveFitMoments;
    pose(t);
    final now = body.measure();
    for (var k = 0; k < now.length; k++) {
      final over = now[k].depth - body.rest[k].depth.clamp(0.0, 1.0);
      if (over > depth[k]) {
        depth[k] = over;
        worst[k] = (
          MoveFitHit(over, now[k].count, now[k].part, now[k].into, now[k].at),
          t,
        );
      }
    }
  }
  body.pocketed = const {};
  return worst;
}

/// A clip's `fit` extras from what [measureClipFit] found on a figure of
/// [size] (against Juno's): how much deeper than the move goes on the
/// base bodies ([base]: each of [moveFitKinds] in thousandths of the
/// size; null: nothing to compare with, no marker).
Map<String, Object?>? moveFitExtras(
  List<(MoveFitHit, double)> found,
  double size,
  List<int>? base,
) {
  final measured = [
    for (final (h, _) in found) (h.depth / size * 1000).round(),
  ];
  if (base == null) {
    return moveFitKeepMeasured ? {'measured': measured} : null;
  }
  final conflicts = <Map<String, Object?>>[];
  for (final (k, (h, t)) in found.indexed) {
    final mm = h.depth * 1000, usual = base[k] * size;
    // (whole millimetres, as written: the level and the number agree)
    final over = (mm - usual).round();
    if (over <= movesFitYellowMm || h.part < 0) continue;
    final part = moveFitParts[h.part];
    final into = h.into < 0 ? 'floor' : moveFitParts[h.into];
    conflicts.add({
      'code': moveFitCodes[k],
      'level': over > movesFitRedMm ? 'red' : 'yellow',
      'part': part,
      'into': into,
      'node': h.part >= _hair ? _frameJoint[h.into] : _frameJoint[h.part],
      'mm': over,
      'time': (t * 1000).round() / 1000,
      'says':
          'the $part goes ${mm.round()} mm '
          '${h.into < 0 ? 'under the floor' : 'into the $into'}'
          '${usual >= 1 ? ' (${usual.round()} mm on the base bodies)' : ''}',
    });
  }
  conflicts.sort((a, b) => (b['mm'] as int).compareTo(a['mm'] as int));
  return {
    'marker': conflicts.isEmpty
        ? 'green'
        : conflicts.any((c) => c['level'] == 'red')
        ? 'red'
        : 'yellow',
    if (conflicts.isNotEmpty) 'conflicts': conflicts,
    if (moveFitKeepMeasured) 'measured': measured,
  };
}
