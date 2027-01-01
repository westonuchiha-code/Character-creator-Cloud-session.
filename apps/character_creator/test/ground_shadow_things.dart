// Everything that moves, but cars (car_kit's own test has them): what the
// shadow in its .glb is checked on (ground_shadow_test.dart,
// tool/ground_shadow_sheet_test.dart).
import 'dart:typed_data';

import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:monster_kit/monster_kit.dart';
import 'package:ride_kit/ride_kit.dart';
import 'package:vehicle_kit/vehicle_kit.dart';

typedef Thing = ({String name, Uint8List Function() glb});

CharacterDesign _person(String body, double height, double build) =>
    CharacterDesign.of(FacetParts.body(body)!.base, body: body).copyWith(
      proportions: Proportions(height: height, legs: height, build: build),
    );

Map<String, List<Thing>> groundShadowThings() => {
  'vehicles': [
    for (final c in chassisIds)
      for (final b in bodyIds)
        (
          name: '$c+$b',
          glb: () => exportVehicleGlb(
            buildVehicleModel(
              VehicleKit.repair(
                VehicleDesign(
                  parts: {'chassis': c, 'body': b, 'motor': 'outboard'},
                ),
              ),
            ),
          ),
        ),
  ],
  'rides': [
    for (final t in RideKit.types.values)
      for (final d in t.presets)
        (
          name: '${t.id} ${d.name}',
          glb: () => exportRideGlb(buildRideModel(d, FacetLook.ps1)),
        ),
  ],
  'monsters': [
    for (final t in MonsterKit.types.values)
      (
        name: t.id,
        glb: () => exportMonsterGlb(buildMonsterModel(t.start, FacetLook.ps1)),
      ),
  ],
  'anime characters': [
    for (final body in const ['slim', 'lean', 'kid'])
      for (final (h, b) in const [(1.0, 1.0), (0.85, 0.85), (1.15, 1.3)])
        (
          name: '$body $h $b',
          glb: () =>
              facetGlbJob((_person(body, h, b).toJson(), FacetLook.ps1.index)),
        ),
  ],
  'non-anime characters': [
    for (final body in const ['male', 'female'])
      for (final (h, b) in const [(1.0, 1.0), (0.9, 0.95), (1.1, 1.14)])
        (
          name: '$body $h $b',
          glb: () => realisticGlbJob((
            RealisticDesign.fromJson({
              'body': body,
              'proportions': {'height': h, 'build': b},
            }).toJson(),
            const ['idle', 'walk'],
            false,
            256,
          )),
        ),
  ],
};
