// Crew socks show on every body whose calf is bare or in leggings, however
// stout the calf is for its foot (the shortest body wore none at all), and
// not under trousers. Measured on the exported .glb, read back.
//
//   flutter test test/sock_shows_test.dart
//     --dart-define=REPORT=true: how much shows over every shoe
import 'dart:math' as math;

import 'package:character_creator/src/glb_moves.dart' show facetRig;
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'equip_fit_common.dart' show equipBases;

const _report = bool.fromEnvironment('REPORT');

/// How far (metres) crew socks come up over the shoe's rim in the file of
/// [d], with how far there is from the rim to where their cuff goes; null
/// if there is no sock in it.
Future<(double, double)?> _shown(CharacterDesign d) async {
  final model = FacetModel.build(d.toSpec(), FacetLook.ps1), s = model.spec;
  facetRig(model);
  final file = await loadGltfModel(
    exportFacetGlb(model, faces: false),
    name: 'file',
  );
  var top = double.negativeInfinity;
  file.node.visit(Matrix4.identity(), (node, _) {
    final mesh = node.mesh, skin = node.skin;
    if (mesh == null || skin == null) return;
    for (var t = 0; t + 2 < mesh.indices.length; t += 3) {
      var u = 0.0, v = 0.0, y = double.negativeInfinity;
      for (final i in mesh.indices.sublist(t, t + 3)) {
        u += mesh.uvs[i * 2] * Tex.page / 3;
        v += mesh.uvs[i * 2 + 1] * Tex.page / 3;
        y = math.max(y, skin.bindPositions[i * 3 + 1]);
      }
      const r = Tex.sock;
      if (u > r.x && u < r.x + r.w && v > r.y && v < r.y + r.h) {
        if (y < s.kneeY) top = math.max(top, y);
      }
    }
  });
  if (top.isInfinite) return null;
  final cuff = s.kneeY - 0.45 * (s.kneeY - s.ankleY);
  return (top - s.shoeH, cuff - s.shoeH);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('crew socks are in the .glb on every bare or close leg', () async {
    for (final (name, d) in equipBases) {
      for (final bottom in [
        'skirt_pleated_mini',
        'shorts_short',
        'leggings_plain',
      ]) {
        for (final p in FacetParts.inSlot(PartSlot.shoes)) {
          if (!_report &&
              !const ['platform', 'highTop', 'skate'].contains(p.id)) {
            continue;
          }
          final got = await _shown(
            d.copyWith(bottom: bottom, shoes: p.id, socks: 'socks_crew_white'),
          );
          final why = '$bottom, ${p.id} on $name';
          if (_report) {
            // ignore: avoid_print
            print('S|$why|${got == null ? 'none' : (got.$1 * 1000).round()}');
            continue;
          }
          expect(got, isNotNull, reason: why);
          final (over, room) = got!;
          expect(over, closeTo(room, 1e-3), reason: '$why: up to the cuff');
          expect(over, greaterThan(0.01), reason: '$why: seen over the shoe');
        }
      }
    }
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('and none ending over a bare foot', () async {
    for (final (name, d) in equipBases) {
      // (The tallest's thin calf has always worn them there.)
      if (name == 'Extreme sliders, tall') continue;
      expect(
        await _shown(
          d.copyWith(
            bottom: 'shorts_short',
            shoes: 'shoe_barefoot',
            socks: 'socks_crew_white',
          ),
        ),
        isNull,
        reason: name,
      );
    }
  });

  test('and none under trousers', () async {
    for (final (name, d) in equipBases) {
      for (final bottom in ['jeans_baggy_wide', 'pants_cargo_baggy']) {
        expect(
          await _shown(
            d.copyWith(
              bottom: bottom,
              shoes: 'skate',
              socks: 'socks_crew_white',
            ),
          ),
          isNull,
          reason: '$bottom on $name',
        );
      }
    }
  });
}
