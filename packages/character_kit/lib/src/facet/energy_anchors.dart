// Energy origins: where an energy attack (packages/vfx_kit, energy.dart)
// starts on a character. Each is an empty node in the character's .glb,
// a child of a joint, like the attach points
// (apps/character_creator/EXPORTS.md, "Energy attacks").
//
// A point's +z is the way an attack leaves it: out of the palm, along
// the fingers, forward from the chest.
import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'attach_points.dart' show AttachPoint;
import 'body.dart' show facetBindJoints;
import 'spec.dart';

/// The energy origin names, in the order they are written.
const facetEnergyOrigins = [
  'palm_L',
  'palm_R',
  'fingertip_L',
  'fingertip_R',
  'chest_core',
];

/// The node an energy clip keys: where its attack starts, +z the way it
/// goes (a child of `hips`, keyed so that its place in the character's
/// space is right: a game reads its world transform).
const facetEnergyOriginNode = 'energy_origin';

/// The nodes a clip keys for the two things carried one on the other in
/// both arms (the lower, the upper): empty nodes on the hips, in a file
/// with such a clip only. Each stands where the middle of its thing's base
/// is, the thing's own +Z its front.
const facetCarriedNodes = ['stack_low', 'stack_high'];

/// The file extras that mark how the energy clips fit this character
/// ([clips]: each energy clip's own `energy` extras by clip name): under
/// `energyFit`, per origin whether every clip that starts there fits,
/// and the clips that do not with why. None without energy clips.
Map<String, Object?> energyFitExtras(Map<String, Map<String, Object?>> clips) {
  if (clips.isEmpty) return const {};
  final origins = <String, Map<String, Object?>>{};
  for (final e in clips.entries) {
    final o = origins[e.value['origin'] as String] ??= {
      'fits': true,
      'clips': <String>[],
      'marked': <String, Object?>{},
    };
    (o['clips'] as List<String>).add(e.key);
    if (e.value['fits'] == false) {
      o['fits'] = false;
      (o['marked'] as Map<String, Object?>)[e.key] = e.value['why'];
    }
  }
  return {
    'energyFit': {
      'profile': 'energy/1',
      'fits': origins.values.every((o) => o['fits'] == true),
      'origins': origins,
    },
  };
}

/// The turn whose own x, y and z axes are [x], [y] and [z].
Quaternion _axes(Vector3 x, Vector3 y, Vector3 z) {
  final t = x.x + y.y + z.z;
  final Quaternion q;
  if (t > 0) {
    final s = math.sqrt(t + 1) * 2;
    q = Quaternion((y.z - z.y) / s, (z.x - x.z) / s, (x.y - y.x) / s, s / 4);
  } else if (x.x > y.y && x.x > z.z) {
    final s = math.sqrt(1 + x.x - y.y - z.z) * 2;
    q = Quaternion(s / 4, (y.x + x.y) / s, (z.x + x.z) / s, (y.z - z.y) / s);
  } else if (y.y > z.z) {
    final s = math.sqrt(1 + y.y - x.x - z.z) * 2;
    q = Quaternion((y.x + x.y) / s, s / 4, (z.y + y.z) / s, (z.x - x.z) / s);
  } else {
    final s = math.sqrt(1 + z.z - x.x - y.y) * 2;
    q = Quaternion((z.x + x.z) / s, (z.y + y.z) / s, s / 4, (x.y - y.x) / s);
  }
  return q..normalize();
}

/// [s]'s energy origins, in [facetEnergyOrigins] order.
///
/// * `palm_L` / `palm_R` (on `handL` / `handR`): the middle of the open
///   palm, on its skin; +z out of the palm, +y to the finger tips.
/// * `fingertip_L` / `fingertip_R` (on the hands): the tip of the mitt;
///   +z on along the fingers, +y out of the back of the hand.
/// * `chest_core` (on `chest`): just clear of the breastbone; +z
///   forward, +y up.
List<AttachPoint> facetEnergyAnchors(FacetSpec s) {
  final at = facetBindJoints(s);
  // (the mitt: [buildHand]'s half thickness; its palm faces the body)
  final th = s.handW * 0.24;
  final out = <AttachPoint>[];
  for (final (side, hand) in [(1.0, 'handL'), (-1.0, 'handR')]) {
    out.add(
      AttachPoint(
        'palm_${side > 0 ? 'L' : 'R'}',
        hand,
        Vector3(-side * th * 1.05, -s.handLen * 0.5, 0),
        _axes(Vector3(0, 0, -side), Vector3(0, -1, 0), Vector3(-side, 0, 0)),
      ),
    );
  }
  for (final (side, hand) in [(1.0, 'handL'), (-1.0, 'handR')]) {
    out.add(
      AttachPoint(
        'fingertip_${side > 0 ? 'L' : 'R'}',
        hand,
        Vector3(0, -s.handLen, 0),
        _axes(Vector3(0, 0, -side), Vector3(side, 0, 0), Vector3(0, -1, 0)),
      ),
    );
  }
  // The breastbone: the front of the torso two fifths of the way from
  // the chest joint to the shoulders, and a hand's thickness clear.
  final y = s.chestY + (s.shoulderY - s.chestY) * 0.4;
  var ring = s.torso.first;
  for (final r in s.torso) {
    if ((r.y - y).abs() < (ring.y - y).abs()) ring = r;
  }
  out.add(
    AttachPoint(
      'chest_core',
      'chest',
      Vector3(0, y, ring.z + ring.front + s.handW * 0.5) - at['chest']!,
      Quaternion.identity(),
    ),
  );
  return out;
}
