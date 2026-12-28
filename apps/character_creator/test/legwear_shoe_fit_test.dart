// A leg goes down inside a shoe's shaft (the work boot, the high tops):
// in tights, in socks and bare, on every base, standing and with the
// ankles bent (walking, running, kneeling):
//  * the shoe is one closed shell that faces outward all round. (The
//    front of the work boot's shaft once faced into the boot on the
//    narrower bases: its collar and tongue were not drawn from outside,
//    and the leg showed over them);
//  * no point of the leg below the shaft's rim lies outside the shoe;
//    how far one does is measured in millimetres to the shoe's surface.
// The same on the exported .glb's own points, read back and played. (The
// measure is the export's own: lib/src/shoe_markers.dart.)
//
//   flutter test test/legwear_shoe_fit_test.dart
//     --dart-define=REPORT=true: prints every measure too (the limits
//     still apply)
import 'dart:math' as math;

import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/shoe_markers.dart';
import 'package:character_kit/facet.dart';
import 'package:character_kit/src/facet/body.dart' show buildShoe;
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'equip_fit_common.dart' show equipBases, poseRig;

const _report = bool.fromEnvironment('REPORT');

/// The shoes with a shaft: a collar well over the ankle.
const _shafts = [
  'shoe_work_boot_timber',
  'shoe_platform_hi_quilted',
  'shoe_skate_mid',
];

/// How far out (mm) a leg (in tights, in socks or bare) may come with the ankle
/// bent (standing: not at all). A kid's shin is as thick as its shoe, and
/// the shaft reaches the thick of it.
const _bent = 2.5;

/// Those over it, held to what they measure now: on these the shaft
/// comes up to the knee (or close under it), which folds in it.
const _knownBent = {
  'Extreme sliders, short · shoe_work_boot_timber': 4.5,
  'Extreme sliders, short · shoe_platform_hi_quilted': 4.0,
  'Extreme sliders, short · shoe_skate_mid': 7.0,
};

/// Those out standing, held the same way.
const _knownRest = {'Extreme sliders, short · shoe_platform_hi_quilted': 2.0};

double _most(String pair, {required bool rest}) =>
    rest ? _knownRest[pair] ?? 0.05 : _knownBent[pair] ?? _bent;

/// How a mesh's triangles use the edges they share: how many edges two
/// triangles run along the same way (one of the two is inside out), and
/// how much the mesh holds (below 0: all of it is inside out).
(int, double) _shell(List<ShoeTri> tris) {
  String key(Vector3 p) =>
      '${(p.x * 2e5).round()},${(p.y * 2e5).round()},${(p.z * 2e5).round()}';
  final runs = <String, int>{};
  var holds = 0.0;
  for (final (a, b, c) in tris) {
    holds += a.dot(b.cross(c)) / 6;
    final k = [key(a), key(b), key(c)];
    if (k.toSet().length < 3) continue;
    for (var i = 0; i < 3; i++) {
      runs.update('${k[i]}>${k[(i + 1) % 3]}', (n) => n + 1, ifAbsent: () => 1);
    }
  }
  return (runs.values.where((n) => n > 1).length, holds);
}

/// A shoe built on its own (the left one, as it stands).
List<ShoeTri> _built(FacetSpec s) {
  final b = FacetBuilder(Tex.page.toDouble());
  buildShoe(b, s, 1);
  final m = b.build().mesh;
  Vector3 at(int c) {
    final i = m.indices[c] * 3;
    return Vector3(m.positions[i], m.positions[i + 1], m.positions[i + 2]);
  }

  return [
    for (var t = 0; t + 2 < m.indices.length; t += 3)
      (at(t), at(t + 1), at(t + 2)),
  ];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every shoe faces outward all round, on every base', () {
    final wrong = <String>[];
    void check(String name, CharacterDesign d) {
      for (final shoe in FacetParts.fitting(PartSlot.shoes, d.body)) {
        for (final bottom in ['skirt_pleated_mini', 'jeans_skinny']) {
          final s = d.copyWith(bottom: bottom, shoes: shoe.id).toSpec();
          final (edges, holds) = _shell(_built(s));
          if (edges > 0 || holds <= 0) {
            wrong.add('$name, $bottom, ${shoe.id}: $edges edges');
          }
        }
      }
    }

    for (final (name, d) in equipBases) {
      check(name, d);
      // (And as narrow and as broad as the sliders go.)
      for (final build in [Proportions.min, Proportions.max]) {
        for (final feet in [-1.0, 1.0]) {
          check(
            '$name, build $build, feet $feet',
            d.copyWith(
              proportions: Proportions(build: build),
              tweaks: BodyTweaks(feet: feet),
            ),
          );
        }
      }
    }
    expect(wrong, isEmpty, reason: wrong.join('\n'));
  });

  test('legs stay inside the shaft, on every base, ankles bent too', () {
    final rows = <String>[];
    final all = <String>[];
    for (final (name, d) in equipBases) {
      for (final shoe in _shafts) {
        for (final socks in ['tights_opaque', 'plain', 'socks_crew_white']) {
          final model = FacetModel.build(
            d
                .copyWith(
                  bottom: 'skirt_pleated_mini',
                  shoes: shoe,
                  socks: socks,
                )
                .toSpec(),
          );
          final rig = facetRig(model, skinned: true);
          for (final (move, at) in shoeMarkerPoses) {
            poseRig(rig, move, at);
            updateSkins(rig.root);
            for (final f in shoeFeet(rig.root, model.spec)) {
              final pair = '$name · $shoe';
              expect(f.lid, isNotEmpty, reason: '$pair: no shaft');
              expect(f.leg, isNotEmpty, reason: pair);
              final mm = f.outside * 1000;
              final most = _most(pair, rest: move == null);
              final row =
                  '$pair · $socks, ${move ?? 'standing'} $at: '
                  '${mm.toStringAsFixed(1)} mm';
              if (_report && mm > 0) all.add(row);
              if (mm > most) {
                rows.add(row);
              }
            }
          }
        }
      }
    }
    // ignore: avoid_print
    if (_report) print(all.join('\n'));
    expect(rows, isEmpty, reason: rows.join('\n'));
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('the exported .glb has the same shoe round the same legs', () async {
    final rows = <String>[];
    final all = <String>[];
    for (final (name, d) in equipBases) {
      for (final shoe in _shafts) {
        final pair = '$name · $shoe';
        final model = FacetModel.build(
          d
              .copyWith(
                bottom: 'skirt_pleated_mini',
                shoes: shoe,
                socks: 'tights_opaque',
              )
              .toSpec(),
        );
        final rig = facetRig(model);
        final moves = {for (final (move, _) in shoeMarkerPoses) ?move};
        final glb = exportFacetGlb(
          model,
          clips: [for (final m in moves) bakeGlbClip(m, rig)],
          faces: false,
        );
        final file = await loadGltfModel(glb, name: 'file');
        for (final (move, at) in shoeMarkerPoses) {
          if (move != null) {
            final clip = file.animations[move]!;
            clip.apply(clip.duration * at);
          }
          updateSkins(file.node);
          for (final f in shoeFeet(file.node, model.spec)) {
            expect(f.lid, isNotEmpty, reason: '$pair: no shaft');
            expect(f.leg, isNotEmpty, reason: pair);
            if (move == null) {
              final (edges, holds) = _shell([...f.shoe, ...f.lid]);
              if (edges > 0 || holds <= 0) rows.add('$pair: $edges edges');
            }
            final mm = f.outside * 1000;
            final row =
                '$pair, ${move ?? 'standing'} $at: '
                '${mm.toStringAsFixed(1)} mm';
            if (_report && mm > 0) all.add(row);
            if (mm > _most(pair, rest: move == null)) {
              rows.add(row);
            }
          }
        }
      }
    }
    // ignore: avoid_print
    if (_report) print(all.join('\n'));
    expect(rows, isEmpty, reason: rows.join('\n'));
  }, timeout: const Timeout(Duration(minutes: 10)));

  // The collar takes its bend from the leg in it (`buildShoe`): it lagged
  // behind, and the leg came through (12 mm in the high-tops).
  test('in the .glb a leg comes no further out of any shoe moving than '
      'standing', () async {
    final rows = <String>[];
    for (final (name, d) in equipBases) {
      for (final p in FacetParts.inSlot(PartSlot.shoes)) {
        final model = FacetModel.build(
          d
              .copyWith(
                bottom: 'skirt_pleated_mini',
                shoes: p.id,
                socks: 'plain',
              )
              .toSpec(),
        );
        final rig = facetRig(model);
        final glb = exportFacetGlb(
          model,
          clips: [
            for (final m in {for (final (m, _) in shoeMarkerPoses) ?m})
              bakeGlbClip(m, rig),
          ],
          faces: false,
        );
        final file = await loadGltfModel(glb, name: 'file');
        var standing = 0.0;
        for (final (move, at) in shoeMarkerPoses) {
          // (Folded right down, the shortest's calf hangs past the shoe's
          // heel, beside it and not through it.)
          if (move == 'kneel' && at > 0.9 && name.endsWith('short')) continue;
          if (move != null) {
            file.animations[move]!.apply(shoePoseTime(move, at));
          }
          updateSkins(file.node);
          final feet = shoeFeet(file.node, model.spec);
          if (feet.any((f) => f.lid.isEmpty)) break; // (no collar)
          final mm = feet.map((f) => f.outside * 1000).reduce(math.max);
          if (move == null) standing = mm;
          if (mm > standing + _bent) {
            rows.add(
              '$name · ${p.id}, $move $at: ${mm.toStringAsFixed(1)} mm, '
              'standing ${standing.toStringAsFixed(1)}',
            );
          }
        }
      }
    }
    expect(rows, isEmpty, reason: rows.join('\n'));
  }, timeout: const Timeout(Duration(minutes: 10)));

  // Those held to a limit of their own say so in their files.
  test('every pair that stays out carries the shoe marker', () {
    for (final (name, d) in equipBases) {
      for (final shoe in _shafts) {
        final worn = d.copyWith(
          bottom: 'skirt_pleated_mini',
          shoes: shoe,
          socks: 'tights_opaque',
        );
        final glb = exportFacetGlb(
          FacetModel.build(worn.toSpec()),
          extras: shoeMarkers(worn),
          faces: false,
        );
        final block = (glbJson(glb)!['extras']! as Map)['shoeMarkers'] as Map?;
        final pair = '$name · $shoe';
        expect(
          (block?['moves'] as Map?)?.isNotEmpty ?? false,
          _knownBent.containsKey(pair),
          reason: '$pair, ankles bent',
        );
        expect(
          (block?['conflicts'] as List?)?.isNotEmpty ?? false,
          _knownRest.containsKey(pair),
          reason: '$pair, standing',
        );
      }
    }
  });
}
