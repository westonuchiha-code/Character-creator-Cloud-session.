/// How cleanly the stones of a body made out of stones meet, in every move:
/// corners that come out through a neighbour, parts run into each other,
/// joints that open.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';
import 'package:monster_kit/monster_kit.dart';
import 'package:monster_kit/src/rock_body.dart';
import 'package:monster_kit/src/scorpion_crab/stone.dart';

import 'pet_checks.dart' show clipWorld;

/// The worst found of one thing: how much (metres), and where and when.
class Worst {
  double far = 0;
  String when = '';
  void see(double d, String Function() at) {
    if (d > far) {
      far = d;
      when = at();
    }
  }
}

/// What a walk through the moves found, by pair of joints ('thigh + body').
class StoneReport {
  /// Bits of a stone cut off from the rest of it by another: a corner that
  /// comes out through its neighbour. How far out.
  final chips = <String, Worst>{};

  /// How deep parts that do not meet at a joint run into each other.
  final deep = <String, Worst>{};

  /// How far a stone stands in an eye, or up in front of it (of how big the
  /// eye is).
  final eyes = <String, Worst>{};

  /// How wide a joint stands open.
  final gaps = <String, Worst>{};

  /// How many bits come out, over all the moments looked at.
  int count = 0, moments = 0;

  /// The size it is of (metres).
  double unit = 1;

  static double worst(Map<String, Worst> m) =>
      m.values.fold(0, (a, w) => math.max(a, w.far));
}

String _plain(String joint) => joint.replaceAll(RegExp(r'[LR]\d?$'), '');

/// A stone as the walk needs it: its corners and places over its faces
/// (joined up as its surface is), and its planes, in its joint's space.
class _Solid {
  _Solid(this.joint, Stone s, Vector3 bind) : skin = StoneSkin(s) {
    pts = [for (final p in skin.places) p - bind];
    planes = Float64List.fromList([
      for (final (_, c) in s.faces) ...[
        c.n.x,
        c.n.y,
        c.n.z,
        c.d - c.n.dot(bind),
      ],
    ]);
    middle = pts.reduce((a, b) => a + b) / pts.length.toDouble();
    reach = pts.fold(0, (r, p) => math.max(r, (p - middle).length));
  }
  final String joint;
  final StoneSkin skin;
  late final List<Vector3> pts;
  late final Float64List planes;
  late final Vector3 middle;
  late final double reach;

  /// How far ([x], [y], [z]) is outside it (less than nothing: inside).
  double out(double x, double y, double z) {
    var far = double.negativeInfinity;
    for (var i = 0; i < planes.length; i += 4) {
      final d =
          planes[i] * x + planes[i + 1] * y + planes[i + 2] * z - planes[i + 3];
      if (d > far) far = d;
    }
    return far;
  }
}

/// Walks [design] through every one of its moves, [every] keys at a time
/// ([eyesOnly]: looks at nothing but what comes in its eyes).
StoneReport walkStones(
  MonsterDesign design, {
  int every = 1,
  String? move,
  int most = 3190,
  bool eyesOnly = false,
}) {
  final m = buildMonsterModel(design, FacetLook.clean);
  final spec = ScorpionCrabSpec(design), rig = ScorpionCrabRig(spec);
  final seen = <StoneEye>[];
  final solids = [
    for (final (j, s) in stoneParts(spec, rig, most: most, eyes: seen).$2)
      _Solid(j, s, rig.bind[j]!),
  ];
  final up = rig.parent;

  /// How thick the joint of each part is.
  double thick(String j) {
    for (final l in spec.legs) {
      if (j.endsWith(l.suffix) && RegExp('^(thigh|shin|foot)').hasMatch(j)) {
        return l.radius;
      }
    }
    for (final c in spec.claws) {
      if (!j.endsWith(c.suffix)) continue;
      if (j.startsWith('finger')) return c.fingerRadius;
      if (RegExp('^(arm|fore|hand)').hasMatch(j)) return c.armRadius;
    }
    final t = rig.tailJoints.indexOf(j);
    if (t >= 0) return spec.tail!.radii[t];
    for (final e in spec.stalks) {
      if (j == 'eye${e.suffix}') return e.radius;
    }
    for (final f in [...spec.feelers, ...spec.whipTips]) {
      if (j.endsWith(f.suffix)) return f.radius;
    }
    return spec.shell.width * 0.25;
  }

  final report = StoneReport()..unit = spec.u;
  final n = solids.length;
  final eps = 0.0015 * spec.u;

  void look(Map<String, Matrix4> world, String when) {
    report.moments++;
    final mid = [
      for (final s in solids) world[s.joint]!.transformed3(s.middle),
    ];
    final back = {
      for (final j in world.keys) j: Matrix4.inverted(world[j]!).storage,
    };
    final placed = [
      for (final s in solids)
        () {
          final w = world[s.joint]!.storage, o = Float64List(s.pts.length * 3);
          for (final (i, p) in s.pts.indexed) {
            for (var k = 0; k < 3; k++) {
              o[i * 3 + k] =
                  w[k] * p.x + w[4 + k] * p.y + w[8 + k] * p.z + w[12 + k];
            }
          }
          return o;
        }(),
    ];
    double out(int b, double x, double y, double z) {
      final w = back[solids[b].joint]!;
      return solids[b].out(
        w[0] * x + w[4] * y + w[8] * z + w[12],
        w[1] * x + w[5] * y + w[9] * z + w[13],
        w[2] * x + w[6] * y + w[10] * z + w[14],
      );
    }

    for (var a = 0; a < n && !eyesOnly; a++) {
      final s = solids[a], pos = placed[a];
      final near = [
        for (var b = 0; b < n; b++)
          if (b != a && (mid[a] - mid[b]).length < s.reach + solids[b].reach) b,
      ];
      final far = Float64List(s.pts.length)
        ..fillRange(0, s.pts.length, double.infinity);
      final by = Int32List(s.pts.length);
      for (final b in near) {
        final o = solids[b];
        final apart =
            up[o.joint] != s.joint &&
            up[s.joint] != o.joint &&
            o.joint != s.joint;
        // (Neighbours may share the room about their joint, no more.)
        final own = up[o.joint] == s.joint ? o.joint : s.joint;
        final joint = apart || o.joint == s.joint
            ? null
            : world[own]!.getTranslation();
        final room = joint == null ? 0.0 : thick(own) * 2.2;
        for (var i = 0; i < s.pts.length; i++) {
          final x = pos[i * 3], y = pos[i * 3 + 1], z = pos[i * 3 + 2];
          final d = out(b, x, y, z);
          if (d < far[i]) {
            far[i] = d;
            by[i] = b;
          }
          if (d >= -eps || o.joint == s.joint) continue;
          if (joint != null && (Vector3(x, y, z) - joint).length < room) {
            continue;
          }
          // (What a third stone hides does not show.)
          if (near.any((c) {
            return c != b && out(c, x, y, z) < -eps;
          })) {
            continue;
          }
          final names = [_plain(s.joint), _plain(o.joint)]..sort();
          report.deep
              .putIfAbsent(names.join(' + '), Worst.new)
              .see(-d, () => '$when ${s.joint}/${o.joint}');
        }
      }
      // The bits of it that show: all but the biggest are chips.
      for (final (size, bit) in s.skin.bits(far).skip(1)) {
        final at = bit.reduce((i, j) => far[j] > far[i] ? j : i);
        final most = far[at];
        if (most < eps) continue;
        // (A stone fitted in among others shows above and below, and one
        // of the trunk on both sides of a limb: no chip, but a side of it.)
        if (size > 0.08 * s.skin.all &&
            (solids[by[at]].joint == s.joint ||
                s.joint == 'body' ||
                s.joint == 'back')) {
          continue;
        }
        report.count++;
        final o = solids[by[at]].joint;
        report.chips
            .putIfAbsent('${_plain(s.joint)} out of ${_plain(o)}', Worst.new)
            .see(most, () => '$when ${s.joint}#$a/$o#${by[at]}');
      }
    }

    // Every eye: does anything stand in it?
    for (final (i, (j, at, way, r)) in seen.indexed) {
      final room = eyeRoom(at, way, r, spare: 1);
      for (final (k, p) in [
        ...room,
        ...eyeLane(at, way, r, ahead: spec.eyesAhead),
      ].indexed) {
        final q = world[j]!.transformed3(p - rig.bind[j]!);
        for (var b = 0; b < n; b++) {
          // (An arm may come between it and who looks; its own body may not.)
          if (k >= room.length && solids[b].joint != j) continue;
          if ((mid[b] - q).length > solids[b].reach) continue;
          report.eyes.putIfAbsent('eye $i of $j', Worst.new).see(
            -out(b, q.x, q.y, q.z) / r,
            () {
              return '$when ${solids[b].joint}#$b';
            },
          );
        }
      }
    }

    // Each joint: is the room round it all stone?
    for (final j in {for (final s in solids) s.joint}) {
      if (up[j] == null) continue;
      final at = world[j]!.getTranslation(),
          r =
              (j == 'back'
                  ? spec.shell.height * math.min(0.3, spec.shell.bottom * 0.4)
                  : thick(j)) *
              0.5;
      var open = double.negativeInfinity;
      for (final w in const [
        (0.0, 0.0, 0.0),
        (1.0, 0.0, 0.0),
        (-1.0, 0.0, 0.0),
        (0.0, 1.0, 0.0),
        (0.0, -1.0, 0.0),
        (0.0, 0.0, 1.0),
        (0.0, 0.0, -1.0),
      ]) {
        var least = double.infinity;
        for (var b = 0; b < n; b++) {
          if (solids[b].joint != j && solids[b].joint != up[j]) continue;
          least = math.min(
            least,
            out(b, at.x + w.$1 * r, at.y + w.$2 * r, at.z + w.$3 * r),
          );
        }
        open = math.max(open, least);
      }
      report.gaps
          .putIfAbsent('${_plain(up[j]!)} to ${_plain(j)}', Worst.new)
          .see(math.max(0, open), () => '$when $j');
    }
  }

  for (final c in m.clips) {
    if (move != null && c.id != move) continue;
    final keys = c.times.length;
    for (var i = 0; i < keys; i += every) {
      look(clipWorld(m, c, i), '${c.id} ${c.times[i].toStringAsFixed(2)}');
    }
  }
  return report;
}

/// [r] in words, in thousandths of its size, the worst first.
String stoneReport(StoneReport r, {int most = 12}) {
  String part(String name, Map<String, Worst> m) {
    final l = [
      for (final e in m.entries)
        if (e.value.far > 0) e,
    ]..sort((a, b) => b.value.far.compareTo(a.value.far));
    return '$name: worst ${(StoneReport.worst(m) * 1000 / r.unit).toStringAsFixed(1)} of 1000\n'
        '${[for (final e in l.take(most)) '   ${(e.value.far * 1000 / r.unit).toStringAsFixed(1).padLeft(6)}  ${e.key}  (${e.value.when})'].join('\n')}';
  }

  return '${r.moments} moments, ${r.count} chips '
      '(${(r.count / r.moments).toStringAsFixed(1)} at a time)\n'
      '${part('chips', r.chips)}\n${part('run in', r.deep)}\n'
      '${part('open', r.gaps)}\n'
      'in an eye (of its size): ${[for (final e in r.eyes.entries)
        if (e.value.far > 0.01) '${e.key} ${e.value.far.toStringAsFixed(3)} (${e.value.when})'].join(', ')}';
}
