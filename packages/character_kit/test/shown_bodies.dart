// The two bodies the owner judges by (2026-12-28), as a character's file
// has them: what is worn must sit right on these before any other.
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';

const shownBodies = <RealisticSex, Map<String, Object?>>{
  RealisticSex.female: {
    'proportions': {
      'legs': 1.03,
      'shoulders': 0.96,
      'build': 1.0,
      'height': 1.01,
      'head': 1.15,
    },
    'tweaks': {
      'torsoWidth': -0.1,
      'torsoLength': 0.05,
      'hips': -0.2,
      'armWidth': -0.15,
      'legWidth': 0.0,
      'neckWidth': -0.15,
      'belly': -0.2,
      'muscle': 0.0,
      'bust': 0.4,
      'hands': 0.15,
    },
    'shape': {
      'waist': -0.65,
      'seat': 0.0,
      'thighs': 0.1,
      'calves': 0.1,
      'abs': -0.4,
      'tone': -0.3,
      'shoulderHeight': 0.45,
    },
  },
  RealisticSex.male: {
    'proportions': {
      'legs': 0.98,
      'shoulders': 1.02,
      'build': 1.05,
      'height': 1.03,
      'head': 1.1,
    },
    'tweaks': {
      'torsoWidth': -0.2,
      'torsoLength': -0.1,
      'hips': 0,
      'armWidth': 0,
      'legWidth': 0.0,
      'neckWidth': -0.1,
      'belly': 0.0,
      'muscle': 0.0,
      'feet': 0.2,
      'hands': 0.2,
    },
    'shape': {
      'waist': -0.15,
      'seat': -0.3,
      'thighs': -0.2,
      'calves': 0.1,
      'abs': -0.5,
      'tone': -0.2,
      'shoulderHeight': 0.4,
    },
  },
};

/// [d] on the shown body of its sex.
RealisticDesign onShown(RealisticDesign d) {
  final j = shownBodies[d.sex]!;
  return d.copyWith(
    proportions: Proportions.fromJson(j['proportions']),
    tweaks: BodyTweaks.fromJson(j['tweaks']),
    shape: RBodyShape.fromJson(j['shape']),
  );
}
