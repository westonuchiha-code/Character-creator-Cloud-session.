// How thick an arm, a leg or the neck stays in a pose (limb_shape_test.dart):
// slices across every limb, followed on the skin as it is posed and
// measured against the same slices of the figure standing.
import 'dart:math' as math;

import 'package:character_creator/src/moves/skin_bones.dart';
import 'package:engine3d/engine3d.dart';

/// A slice across a bone: [t] of the way along it (0.05 to 0.95), the
/// skin's edges it cuts, and how thin and how big it is standing.
class LimbSlice {
  LimbSlice._(this.bone, this.t, this._cuts);

  final String bone;
  final double t;
  final List<(int, int, double)> _cuts;
  var _thin = 1.0, _round = 1.0;

  String get name => '$bone ${(t * 100).round()}%';
}

class _Limb {
  _Limb(this.bones, this.end);
  final List<String> bones;
  final String end;
  final slices = <LimbSlice>[];
}

/// The limbs of the figure under [root] (one of the stage's, or a loaded
/// .glb), whose skin [body] has its arms, legs and neck. Made while the
/// figure stands at rest.
class LimbProbe {
  LimbProbe(this.root, this.body) {
    final skin = body.skin!, mesh = body.mesh!;
    final per = skin.jointIndices.length ~/ mesh.vertexCount;
    final own = <String>[];
    for (var v = 0; v < mesh.vertexCount; v++) {
      final by = <String, double>{};
      for (var k = v * per; k < v * per + per; k++) {
        if (skin.weights[k] <= 0) continue;
        final n = boneAt(skin, k).name;
        by[n] = (by[n] ?? 0) + skin.weights[k];
      }
      own.add(by.entries.reduce((a, b) => a.value >= b.value ? a : b).key);
    }
    final bind = skin.bindPositions;
    Vector3 p(int v) => Vector3(bind[v * 3], bind[v * 3 + 1], bind[v * 3 + 2]);
    Vector3 at(String n) => Matrix4.inverted(
      skin.inverseBind[skin.joints.indexWhere((x) => x.name == n)],
    ).getTranslation();
    final ix = mesh.indices;
    for (final (bones, end) in [
      for (final s in ['L', 'R']) ...[
        (['upperLeg$s', 'lowerLeg$s'], 'foot$s'),
        (['upperArm$s', 'lowerArm$s'], 'hand$s'),
      ],
      (['neck'], 'head'),
    ]) {
      final limb = _Limb(bones, end);
      final mine = {...bones, end, if (end == 'head') 'chest'};
      for (final (i, bone) in bones.indexed) {
        final a = at(bone), b = at(i + 1 < bones.length ? bones[i + 1] : end);
        final ab = b - a;
        for (var n = 0; n < (end == 'head' ? 3 : 8); n++) {
          final t = end == 'head' ? 0.25 + 0.25 * n : 0.15 + 0.1 * n;
          final c = a + ab * t, cuts = <(int, int, double)>[];
          double side(int v) => (p(v) - c).dot(ab);
          for (var i = 0; i + 2 < ix.length; i += 3) {
            final tri = [ix[i], ix[i + 1], ix[i + 2]];
            if (!tri.every((v) => mine.contains(own[v]))) continue;
            for (var k = 0; k < 3; k++) {
              final x = tri[k], y = tri[(k + 1) % 3];
              final sx = side(x), sy = side(y);
              if ((sx < 0) == (sy < 0)) continue;
              final f = sx / (sx - sy);
              final q = p(x) + (p(y) - p(x)) * f;
              final near = end == 'head' ? 1.6 : 0.6;
              if ((q - c).length <= near * ab.length) cuts.add((x, y, f));
            }
          }
          if (cuts.length >= 6) limb.slices.add(LimbSlice._(bone, t, cuts));
        }
      }
      _limbs.add(limb);
    }
    _update();
    for (final l in _limbs) {
      // (a slice with nothing across it, in a shin all but inside its
      // shoe, says nothing)
      final none = {
        for (final (s, thin, round) in _measure(l))
          if (!(thin > 0.005 && round > 0.005)) s,
      };
      l.slices.removeWhere(none.contains);
      for (final (s, thin, round) in _measure(l)) {
        s
          .._thin = thin
          .._round = round;
      }
    }
  }

  final Node root, body;
  final _limbs = <_Limb>[];
  var _worlds = <Node, Matrix4>{};

  Iterable<LimbSlice> get slices => _limbs.expand((l) => l.slices);

  /// How thick every slice is as the figure is posed now, of what it is
  /// standing (1: as thick): the thinnest way through it, or how much of
  /// it is left (the square root of its area), whichever is less.
  Map<LimbSlice, double> thickness() {
    _update();
    return {
      for (final l in _limbs)
        for (final (s, thin, round) in _measure(l))
          s: math.min(thin / s._thin, round / s._round),
    };
  }

  void _update() {
    _worlds = {};
    root.visit(Matrix4.identity(), (n, w) => _worlds[n] = w.clone());
    body.skin!.update(body.mesh!, _worlds[body]!, _worlds);
  }

  List<(LimbSlice, double, double)> _measure(_Limb l) {
    if (l.slices.isEmpty) return const [];
    final pos = body.mesh!.positions;
    Vector3 p(int v) => Vector3(pos[v * 3], pos[v * 3 + 1], pos[v * 3 + 2]);
    final rings = [
      for (final s in l.slices)
        [for (final (a, b, f) in s._cuts) p(a) + (p(b) - p(a)) * f],
    ];
    final middle = [
      for (final r in rings)
        r.fold(Vector3.zero(), (a, q) => a + q) / r.length.toDouble(),
    ];
    final here = Matrix4.inverted(_worlds[body]!);
    final joints = body.skin!.joints;
    return [
      for (final (i, s) in l.slices.indexed)
        () {
          final joint = joints.firstWhere((j) => j.name == s.bone);
          // Square to the limb's own middle line there.
          final along =
              (middle[math.min(i + 1, middle.length - 1)] -
                      middle[math.max(i - 1, 0)])
                  .normalized();
          var x = here.rotated3(_worlds[joint]!.getColumn(0).xyz);
          x = (x - along * x.dot(along)).normalized();
          final z = x.cross(along).normalized();
          // How wide it is every way round, and the area of the outline
          // those widths go round (a slice turned on its limb is as thick
          // as it was).
          const ways = 24;
          final out = [
            for (var k = 0; k < ways; k++)
              () {
                final a = 2 * math.pi * k / ways;
                final d = x * math.cos(a) + z * math.sin(a);
                return rings[i].map((q) => q.dot(d)).reduce(math.max);
              }(),
          ];
          var thin = double.infinity, area = 0.0;
          const step = 2 * math.pi / ways;
          for (var k = 0; k < ways; k++) {
            thin = math.min(thin, out[k] + out[(k + ways ~/ 2) % ways]);
            final next = out[(k + 1) % ways];
            area +=
                (2 * out[k] * next -
                    (out[k] * out[k] + next * next) * math.cos(step)) /
                (2 * math.sin(step));
          }
          return (s, thin, math.sqrt(math.max(0.0, area)));
        }(),
    ];
  }
}
