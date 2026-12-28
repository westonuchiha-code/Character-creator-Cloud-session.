// Characters made at random, exported as a game gets them and read back:
// they load, stand as built, move, and are the same character.
import 'dart:convert';
import 'dart:typed_data';

import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('random characters export and read back', () async {
    for (var seed = 100; seed < 120; seed++) {
      final d = CharacterDesign.random(seed).copyWith(name: 'Random $seed');
      final model = buildModelJob((d.toJson(), 0));
      // (A tenth of its moves each: all ten tenths over the characters, as
      // baking them all takes most of a minute a character.)
      final big = carriedBigness(d);
      final glb = exportFacetGlb(
        model,
        design: d.toJson(),
        clips: glbClips(
          model,
          sword: d.rightHand != null,
          shield: d.leftArm != null,
          loadout: designLoadout(d),
          bigRight: big.right,
          bigLeft: big.left,
          rightHand: rightHandGear(d),
          part: seed % 10,
          parts: 10,
        ),
      );
      final loaded = await loadGltfModel(glb);

      // The same character is in the file.
      final json = ByteData.sublistView(glb).getUint32(12, Endian.little);
      final head = jsonDecode(utf8.decode(glb.sublist(20, 20 + json))) as Map;
      final kept = [
        for (final part in [head, ...head['scenes'] as List])
          if (part case {'extras': {'design': final Map design}}) design,
      ];
      expect(kept, isNotEmpty, reason: 'seed $seed: no design in the file');
      final back = CharacterDesign.fromJson(kept.first.cast<String, Object?>());
      expect(
        jsonEncode(back.toJson()),
        jsonEncode(d.toJson()),
        reason: '$seed',
      );

      // It stands as high as the model it was made from, and moves.
      var top = double.negativeInfinity;
      for (final p in model.parts.values) {
        for (var i = 1; i < p.mesh.positions.length; i += 3) {
          if (p.mesh.positions[i] > top) top = p.mesh.positions[i];
        }
      }
      var high = double.negativeInfinity, triangles = 0;
      loaded.node.visit(Matrix4.identity(), (n, world) {
        final m = n.mesh;
        if (m == null) return;
        triangles += m.triangleCount;
        final p = m.positions;
        for (var i = 0; i < p.length; i += 3) {
          expect(p[i].isFinite, isTrue, reason: '$seed ${n.name}');
          final y = world.transformed3(Vector3(p[i], p[i + 1], p[i + 2])).y;
          if (y > high) high = y;
        }
      });
      expect(high, closeTo(top, 0.25), reason: '$seed: its height');
      expect(
        triangles,
        greaterThanOrEqualTo(model.triangleCount),
        reason: '$seed: every part is there',
      );
      expect(loaded.animations, isNotEmpty, reason: '$seed: its moves');
    }
  }, timeout: const Timeout(Duration(minutes: 5)));
}
