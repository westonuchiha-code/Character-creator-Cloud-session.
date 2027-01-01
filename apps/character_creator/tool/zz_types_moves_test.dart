import 'dart:io';
import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:flutter_test/flutter_test.dart';
const _out = String.fromEnvironment('OUT');
const _sex = String.fromEnvironment('SEX', defaultValue: 'female');
const _only = String.fromEnvironment('ONLY');
RealisticDesign _with(RealisticSex sex, Map<String, double> v) {
  const base = Proportions();
  final p = {for (final e in base.toJson().entries) e.key: e.value};
  final t = <String, double>{}, own = <String, double>{};
  for (final e in v.entries) {
    (p.containsKey(e.key)
            ? p
            : RBodyShape.labels.containsKey(e.key)
            ? own
            : t)[e.key] =
        e.value;
  }
  return RealisticDesign.dressed(sex: sex).copyWith(
    proportions: Proportions.fromJson(p),
    tweaks: BodyTweaks.fromJson(t),
    shape: RBodyShape.fromJson(own),
  );
}

// Whole body types of the games these figures are modelled on.
const _types = <String, Map<String, double>>{
  'adventurer': {
    'legs': 1.05,
    'head': 1.02,
    'bust': 0.75,
    'waist': -0.55,
    'hips': 0.15,
    'seat': 0.3,
    'shoulders': 0.97,
    'armWidth': -0.2,
    'calves': 0.1,
  },
  'big-chested heroine': {
    'legs': 1.06,
    'head': 1.05,
    'bust': 1,
    'waist': -0.8,
    'hips': 0.25,
    'seat': 0.4,
    'armWidth': -0.4,
    'legWidth': -0.2,
  },
  'slight skater': {
    'height': 0.96,
    'head': 1.08,
    'build': 0.92,
    'bust': -0.3,
    'waist': 0.1,
    'hips': -0.4,
    'seat': -0.3,
    'feet': 0.4,
  },
  'athletic': {
    'shoulders': 1.05,
    'muscle': 0.6,
    'bust': 0.1,
    'waist': 0.1,
    'thighs': 0.4,
    'calves': 0.5,
    'seat': 0.3,
  },
  'curvy': {
    'bust': 0.8,
    'waist': 0.1,
    'hips': 0.8,
    'seat': 0.9,
    'thighs': 0.8,
    'belly': 0.2,
    'armWidth': 0.4,
  },
  'heavy': {
    'build': 1.12,
    'belly': 1,
    'waist': 0.9,
    'hips': 0.6,
    'thighs': 0.7,
    'armWidth': 0.8,
    'bust': 0.6,
    'neckWidth': 0.5,
  },
  'tall and long': {
    'height': 1.08,
    'legs': 1.1,
    'head': 0.95,
    'build': 0.92,
    'armLength': 0.4,
    'bust': -0.2,
  },
};

void main() {
  for (final e in _types.entries) {
    final n = e.key.split(' ').first;
    if (_only.isNotEmpty && !_only.split(',').contains(n)) continue;
    test(n, timeout: const Timeout(Duration(minutes: 30)), () {
      final sex = RealisticSex.named(_sex);
      final glb = realisticGlbJob((_with(sex, e.value).toJson(), realisticMoveIds(all: true), false, 512));
      Directory(_out).createSync(recursive: true);
      File('$_out/ps2_moves_$n.glb').writeAsBytesSync(glb);
    });
  }
}
