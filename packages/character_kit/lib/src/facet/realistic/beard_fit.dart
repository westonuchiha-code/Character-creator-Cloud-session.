// Fit markers of a beard (EXPORTS.md, Fit markers: `fitMarkers.beard`):
// which of a figure's clips put its fore arm or its hand through the beard
// it wears (arms crossed under a long one, a hand at the chin).
//
// Measured on the figure's own beard and arms at several moments of each
// clip; nothing is moved or refused, a game reads the marker and picks
// another move, or another beard, if it minds.
import 'dart:math' as math;

import 'package:engine3d/engine3d.dart' show Matrix4, Quaternion, Vector3;

import '../body.dart' show facetBindJoints;
import '../gltf_export.dart' show FacetClip;
import '../mesh.dart' show facetJoints;
import 'body_glb.dart' show realisticBind, realisticJointParents;
import 'body_shape.dart';
import 'low_parts.dart' show LowPart;
import 'ps2_shape.dart' show LowBeardCut;

/// The profile's name under `extras.fitMarkers`.
const beardFitProfile = 'beard';

/// An arm deeper in the beard than this is yellow, deeper than
/// [beardFitRedMm] red: right through it (millimetres).
const beardFitYellowMm = 10, beardFitRedMm = 30;

/// What the creator says beside a beard that arms do go through
/// ([beardInTheWay]).
const beardFitNote =
    'A few moves go through this beard: arms crossed, drinking, hugging '
    'yourself. Nothing is locked; the exported file marks each one.';

/// Whether [part] hangs far enough below the jaw, all its width, for arms
/// to go through it (a short one or one on the chin alone is only touched).
bool beardInTheWay(LowPart? part) {
  if (part?.cut case LowBeardCut(shape: final b) when b.sides > 45) {
    for (var i = 1; i < b.end.length; i += 2) {
      if (b.end[i] < -0.2) return true;
    }
  }
  return false;
}

/// At most so many moments of a clip are looked at, evenly through it.
const beardFitMoments = 24;

/// The beard [body] wears, ready to be held against its clips.
class BeardFit {
  BeardFit._(this._at, this._up, this._beard, this._limbs);

  /// null without a beard that is a piece of its own. [hands]: the hands'
  /// skin, where it is not in the body's own parts.
  static BeardFit? of(RealisticBody body, [Iterable<RPart> hands = const []]) {
    final beard = body.headgear
        .where((p) => p.page == RPage.beard && p.triangles > 0)
        .firstOrNull;
    if (beard == null) return null;
    final s = body.spec, at = facetBindJoints(s);
    final inverse = {
      for (final e in realisticBind(s).entries)
        e.key: Matrix4.fromList([...e.value.inverse]),
    };

    // Its corners and the middle of each face, in the joints' own axes.
    List<(String, double, Vector3)> corner(RPart p, int i) => [
      for (var k = 0; k < 4; k++)
        if (p.weights[i * 4 + k] > 0.001)
          (
            facetJoints[p.joints[i * 4 + k]],
            p.weights[i * 4 + k].toDouble(),
            inverse[facetJoints[p.joints[i * 4 + k]]]!.transformed3(
              Vector3(p.pos[i * 3], p.pos[i * 3 + 1], p.pos[i * 3 + 2]),
            ),
          ),
    ];
    final points = [for (var i = 0; i < beard.count; i++) corner(beard, i)];
    for (var i = 0; i + 2 < beard.idx.length; i += 3) {
      points.add([
        for (var k = 0; k < 3; k++)
          for (final (j, w, v) in corner(beard, beard.idx[i + k]))
            (j, w / 3, v),
      ]);
    }

    // The fore arms and hands: each a run from joint to joint, as thick as
    // the skin is there.
    final limbs = <_Limb>[];
    for (final side in const ['L', 'R']) {
      final arm = 'lowerArm$side', hand = 'hand$side';
      final inArm = <Vector3>[], inHand = <Vector3>[];
      for (final p in [...body.parts, ...hands]) {
        for (var i = 0; i < p.count; i++) {
          for (final (j, w, v) in corner(p, i)) {
            if (w < 0.6) continue;
            if (j == arm) inArm.add(v);
            if (j == hand) inHand.add(v);
          }
        }
      }
      if (inHand.isEmpty) continue;
      final wrist = at[hand]! - at[arm]!;
      var tip = inHand.first;
      for (final v in inHand) {
        if (v.length2 > tip.length2) tip = v;
      }
      if (inArm.isNotEmpty) {
        limbs.add(
          _Limb(arm, side, Vector3.zero(), wrist, _thick(inArm, wrist)),
        );
      }
      limbs.add(_Limb(hand, side, Vector3.zero(), tip, _thick(inHand, tip)));
    }
    return BeardFit._(at, realisticJointParents, points, limbs);
  }

  final Map<String, Vector3> _at;
  final Map<String, String> _up;
  final List<List<(String, double, Vector3)>> _beard;
  final List<_Limb> _limbs;

  // Half a limb's thickness: a flat hand's thin way, not its width.
  static double _thick(List<Vector3> skin, Vector3 along) {
    final d = [for (final v in skin) _off(v, Vector3.zero(), along)]..sort();
    return d[d.length * 2 ~/ 5];
  }

  static double _off(Vector3 p, Vector3 a, Vector3 b) {
    final ab = b - a, l = ab.length2;
    final t = l < 1e-12 ? 0.0 : ((p - a).dot(ab) / l).clamp(0.0, 1.0);
    return (p - a - ab * t).length;
  }

  /// [clip]'s `beardFit`: `marker`, and where it is not green the
  /// `conflicts`.
  Map<String, Object?> measure(FacetClip clip) {
    final n = clip.times.length, m = math.min(n, beardFitMoments);
    var deep = 0.0, when = 0.0;
    _Limb? worst;
    for (var i = 0; i < m; i++) {
      final k = m == 1 ? 0 : (i * (n - 1) / (m - 1)).round();
      final world = <String, Matrix4>{};
      for (final j in facetJoints) {
        final up = _up[j], q = clip.rotations[j]!;
        final own = Matrix4.compose(
          up == null
              ? Vector3(
                  clip.hips[k * 3],
                  clip.hips[k * 3 + 1],
                  clip.hips[k * 3 + 2],
                )
              : _at[j]! - _at[up]!,
          Quaternion(q[k * 4], q[k * 4 + 1], q[k * 4 + 2], q[k * 4 + 3]),
          Vector3.all(1),
        );
        world[j] = up == null ? own : world[up]!.multiplied(own);
      }
      final runs = [
        for (final l in _limbs)
          (
            l,
            world[l.joint]!.transformed3(l.from),
            world[l.joint]!.transformed3(l.to),
          ),
      ];
      for (final p in _beard) {
        final v = Vector3.zero();
        for (final (j, w, own) in p) {
          v.addScaled(world[j]!.transformed3(own), w);
        }
        for (final (l, a, b) in runs) {
          final d = l.thick - _off(v, a, b);
          if (d > deep) {
            deep = d;
            when = clip.times[k];
            worst = l;
          }
        }
      }
    }
    final mm = (deep * 1000).round();
    final level = mm > beardFitRedMm
        ? 'red'
        : mm > beardFitYellowMm
        ? 'yellow'
        : 'green';
    final hand = worst?.joint.startsWith('hand') ?? false;
    final part =
        '${worst?.side == 'L' ? 'left' : 'right'} ${hand ? 'hand' : 'fore arm'}';
    return {
      'marker': level,
      if (level != 'green')
        'conflicts': [
          {
            'code': hand ? 'handInBeard' : 'armInBeard',
            'level': level,
            'part': part,
            'into': 'beard',
            'mm': mm,
            'time': (when * 100).round() / 100,
            'says':
                'The $part goes ${level == 'red' ? 'through' : 'into'} '
                'the beard.',
          },
        ],
      'blocks': false,
    };
  }

  /// The file's `fitMarkers.beard` from each clip's own `beardFit`
  /// ([fits]: by clip name).
  static Map<String, Object?> fileExtras(
    String beard,
    Map<String, Map<String, Object?>> fits,
  ) {
    final counts = {'green': 0, 'yellow': 0, 'red': 0};
    for (final f in fits.values) {
      final m = f['marker']! as String;
      counts[m] = counts[m]! + 1;
    }
    return {
      'profile': beardFitProfile,
      'version': 'fit-profile/1',
      'blocks': false,
      'beard': beard,
      'marker': counts['red']! > 0
          ? 'red'
          : counts['yellow']! > 0
          ? 'yellow'
          : 'green',
      'cutoffs': {'yellowMm': beardFitYellowMm, 'redMm': beardFitRedMm},
      'measuredOn':
          'the character\'s own beard, fore arms and hands at several '
          'moments of each clip',
      'counts': counts,
      // (every yellow and red, with its reasons; the rest are green)
      'clips': {
        for (final e in fits.entries)
          if (e.value['marker'] != 'green')
            e.key: {
              'marker': e.value['marker'],
              'conflicts': e.value['conflicts'],
            },
      },
    };
  }
}

class _Limb {
  const _Limb(this.joint, this.side, this.from, this.to, this.thick);
  final String joint, side;
  final Vector3 from, to;
  final double thick;
}
