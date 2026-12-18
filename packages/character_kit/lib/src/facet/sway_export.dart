part of 'gltf_export.dart';

// Swaying bones: chains of extra joints along what hangs off a character
// (long hair, ponytails, braids, loose locs, a top's tail hanging below
// the hips), for a game's own spring physics to drive. They only exist in
// the export: the Creator draws and poses the character as it always has.
// At rest each chain joint sits where it was placed and only takes over
// the share of a vertex's weight that its parent joint had, so with the
// chain unposed every vertex lands where it did before, in the bind pose
// and in every clip (clips never key them).

/// What can hang and swing, from which joint.
class _SwayRule {
  const _SwayRule({
    required this.part,
    required this.meshes,
    required this.parent,
    required this.minHang,
    required this.sector,
    required this.stiffness,
    required this.damping,
    required this.gravity,
  });

  /// What it is (`hair`, `coat`): the chains' name prefix.
  final String part;

  /// The model's parts (mesh keys) it is made of.
  final Set<String> meshes;

  /// The joint it hangs from; it hangs from that joint's height down.
  final String parent;

  /// How far (metres) below the parent it must reach to sway.
  final double minHang;

  /// Which chain a vertex hangs on, from where it is round the parent
  /// (dx, dz from the parent's vertical; +x the character's left, +z its
  /// front).
  final String Function(double dx, double dz) sector;

  /// Suggested spring settings (VRM / Godot SpringBoneSimulator3D style:
  /// stiffness pulls back to rest, damping is drag 0..1, gravity is how
  /// hard it is pulled down).
  final double stiffness, damping, gravity;
}

const _swayLinks = 3;

final _swayRules = [
  _SwayRule(
    part: 'hair',
    meshes: const {'hair', 'hairFree', 'movers'},
    parent: 'head',
    minHang: 0.08,
    sector: (dx, dz) => dz < -0.6 * dx.abs()
        ? 'back'
        : dx >= 0
        ? 'L'
        : 'R',
    stiffness: 0.8,
    damping: 0.4,
    gravity: 0.2,
  ),
  _SwayRule(
    part: 'coat',
    meshes: const {'tail', 'outer'},
    parent: 'hips',
    minHang: 0.08,
    sector: (dx, dz) => dz < 0 ? 'back' : 'front',
    stiffness: 1.5,
    damping: 0.5,
    gravity: 0.3,
  ),
];

/// One chain: [_swayLinks] joints from [anchor] down along what hangs.
class _SwayChain {
  _SwayChain(this.rule, this.sector, this.root, this.length, this.at);
  final _SwayRule rule;
  final String sector;

  /// Where the parent joint is (sectors are measured round it; the chain
  /// starts at its height).
  final Vector3 root;
  double get anchor => root.y;

  /// How far it hangs below [anchor].
  final double length;

  /// Each joint's place (character space), top first.
  final List<Vector3> at;

  /// The skin index of the first joint (the rest follow it).
  int first = 0;

  String get name => '${rule.part}_$sector';
  List<String> get joints => [for (var k = 0; k < at.length; k++) '${name}_$k'];

  Map<String, Object?> get info => {
    'name': name,
    'joints': joints,
    'parent': rule.parent,
    'part': rule.part,
    'length': _round(length),
    'stiffness': rule.stiffness,
    'damping': rule.damping,
    'gravity': rule.gravity,
  };
}

/// Whether vertex [i] follows a tail's hinge ([FJ.tailHinge]) in the
/// model's own weights.
bool _onHinge(Uint16List joints, int i, [Float32List? weights]) {
  for (var k = 0; k < 4; k++) {
    if (joints[i * 4 + k] == FJ.tailHinge &&
        (weights == null || weights[i * 4 + k] > 0)) {
      return true;
    }
  }
  return false;
}

/// The joint a vertex's weight `j` (as the model has it) is written as.
int _exportJoint(int j) => j < facetJoints.length ? j : FJ.hips;

/// The chains [meshes] (export key -> mesh) get, in a fixed order. With
/// [coatFor] (a bare body: EXPORTS.md, Bare body) the coat's chains are
/// there whatever hangs ([_fixedCoat]).
List<_SwayChain> _swayChains(
  Map<String, FacetMesh> meshes,
  Map<String, Vector3> at, {
  FacetSpec? coatFor,
  required int start,
}) {
  final out = <_SwayChain>[];
  for (final rule in _swayRules) {
    if (coatFor != null && rule.part == 'coat') {
      out.addAll(_fixedCoat(rule, coatFor, at));
      continue;
    }
    final parent = facetJoints.indexOf(rule.parent);
    final top = at[rule.parent]!;
    // Per sector, the hanging vertices (below the parent, partly on it).
    final hanging = <String, List<Vector3>>{};
    for (final e in meshes.entries) {
      if (!rule.meshes.contains(e.key)) continue;
      final fm = e.value;
      final pos = fm.mesh.positions;
      final cloth = fm.cloth;
      for (var i = 0; i < fm.mesh.vertexCount; i++) {
        final y = pos[i * 3 + 1];
        if (y >= top.y) continue;
        // (Cloth on cloth bones, and a tail's hinged flap, are not swayed
        // here: cloth.dart.)
        if (cloth != null && cloth[i * 4] >= 0) continue;
        if (_onHinge(fm.joints, i, fm.weights)) continue;
        var on = false;
        for (var k = 0; k < 4; k++) {
          if (fm.weights[i * 4 + k] > 0 &&
              _exportJoint(fm.joints[i * 4 + k]) == parent) {
            on = true;
          }
        }
        if (!on) continue;
        final x = pos[i * 3], z = pos[i * 3 + 2];
        (hanging[rule.sector(x - top.x, z - top.z)] ??= []).add(
          Vector3(x, y, z),
        );
      }
    }
    for (final sector in hanging.keys.toList()..sort()) {
      final vs = hanging[sector]!;
      if (vs.length < 6) continue;
      final low = vs.map((v) => v.y).reduce(math.min);
      final length = top.y - low;
      if (length < rule.minHang) continue;
      final step = length / _swayLinks;
      // Each joint at the middle (across) of what hangs at its height;
      // where nothing does, under the nearest that has some.
      final sums = List.generate(_swayLinks, (_) => [0.0, 0.0, 0.0]);
      for (final v in vs) {
        final k = ((top.y - v.y) / step).floor().clamp(0, _swayLinks - 1);
        sums[k][0] += v.x;
        sums[k][1] += v.z;
        sums[k][2]++;
      }
      final mids = <(double, double)?>[
        for (final s in sums) s[2] == 0 ? null : (s[0] / s[2], s[1] / s[2]),
      ];
      for (var k = 1; k < _swayLinks; k++) {
        mids[k] ??= mids[k - 1];
      }
      for (var k = _swayLinks - 2; k >= 0; k--) {
        mids[k] ??= mids[k + 1];
      }
      final joints = [
        for (var k = 0; k < _swayLinks; k++)
          Vector3(mids[k]!.$1, top.y - k * step, mids[k]!.$2),
      ];
      out.add(_SwayChain(rule, sector, top, length, joints));
    }
  }
  var next = start;
  for (final c in out) {
    c.first = next;
    next += c.at.length;
  }
  return out;
}

/// The coat's chains on [s] with nothing hanging from its hips yet (a
/// bare body, for the coats a game puts on it): `coat_back` and
/// `coat_front`, each from the hips joint's height down to half way down
/// the shin (a long coat's hem), just off the seat at the middle of the
/// back and of the front.
List<_SwayChain> _fixedCoat(
  _SwayRule rule,
  FacetSpec s,
  Map<String, Vector3> at,
) {
  final top = at[rule.parent]!;
  final length = top.y - (s.kneeY + s.ankleY) / 2;
  final o = torsoOutlineAt(s.torso, top.y);
  const gap = 0.02;
  return [
    for (final (sector, z) in [
      ('back', -((o?.back ?? 0.1) + gap)),
      ('front', (o?.front ?? 0.1) + gap),
    ])
      _SwayChain(rule, sector, top, length, [
        for (var k = 0; k < _swayLinks; k++)
          Vector3(top.x, top.y - k * length / _swayLinks, top.z + z),
      ]),
  ];
}

/// Hands the hanging vertices of the part [key] from their parent joint
/// down the [chains] (in place): a vertex's parent share fades into the
/// chain's first joint over its first link, and on joint by joint, so
/// the tip follows the last joint alone. Other joints keep their shares.
void _swayWeights(
  String key,
  Float32List pos,
  Uint8List joints,
  Float32List weights,
  List<_SwayChain> chains, {
  Int16List? cloth,
  Uint16List? own,
}) {
  for (final c in chains) {
    if (!c.rule.meshes.contains(key)) continue;
    final parent = facetJoints.indexOf(c.rule.parent);
    for (var i = 0; i < pos.length ~/ 3; i++) {
      // (Cloth on cloth bones, and a tail's hinged flap, move on their
      // own joints: cloth.dart.)
      if (cloth != null && cloth[i * 4] >= 0) continue;
      if (own != null && _onHinge(own, i)) continue;
      final y = pos[i * 3 + 1];
      if (y >= c.anchor) continue;
      final sector = c.rule.sector(
        pos[i * 3] - c.root.x,
        pos[i * 3 + 2] - c.root.z,
      );
      if (sector != c.sector) continue;
      var share = 0.0;
      final kept = <(int, double)>[];
      for (var k = 0; k < 4; k++) {
        final w = weights[i * 4 + k];
        if (w <= 0) continue;
        final j = joints[i * 4 + k];
        if (j == parent) {
          share += w;
        } else {
          kept.add((j, w));
        }
      }
      if (share <= 0) continue;
      final u = ((c.anchor - y) / c.length * _swayLinks).clamp(
        0.0,
        _swayLinks.toDouble(),
      );
      final seg = math.min(u.floor(), _swayLinks - 1);
      final f = u - seg;
      final upper = seg == 0 ? parent : c.first + seg - 1;
      final lower = c.first + seg;
      if (1 - f > 0) kept.add((upper, share * (1 - f)));
      if (f > 0) kept.add((lower, share * f));
      kept.sort((a, b) => b.$2.compareTo(a.$2));
      final use = kept.take(4).toList();
      final sum = use.fold(0.0, (s, e) => s + e.$2);
      for (var k = 0; k < 4; k++) {
        joints[i * 4 + k] = k < use.length ? use[k].$1 : 0;
        weights[i * 4 + k] = k < use.length ? use[k].$2 / sum : 0;
      }
    }
  }
}
