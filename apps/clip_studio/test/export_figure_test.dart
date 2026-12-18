// Clip Studio plays a character from its exported .glb alone, as a game
// would: its own baked clips by name (the loadout's variant first), the
// faces in the file, its swaying chains, its gear on the attach nodes by
// gearScale and its clips' props. What it shows is read from the file,
// checked here against an independent read of the same file.
import 'dart:io';
import 'dart:math' as math;

import 'package:character_creator/exports_api.dart';
import 'package:character_kit/facet.dart';
import 'package:clip_studio/src/export_figure.dart';
import 'package:clip_studio/src/exported.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:puppet_stage/clip_api.dart';

Map<String, Vector3> _joints(Node root, Iterable<String> names) {
  final out = <String, Vector3>{};
  root.visit(Matrix4.identity(), (n, w) {
    if (names.contains(n.name)) out.putIfAbsent(n.name, w.getTranslation);
  });
  return out;
}

Matrix4 _yaw(double degrees) => Matrix4.compose(
  Vector3.zero(),
  Quaternion.axisAngle(Vector3(0, 1, 0), degrees * math.pi / 180),
  Vector3.all(1),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'an exported character plays, talks and carries from its file',
    () async {
      final sword = weaponTypesOf(WeaponKind.sword).first;
      final shield = weaponTypesOf(WeaponKind.shield).first;
      final design = junoDesign
          .copyWith(hair: 'highPonytail')
          .withWeapon(WeaponCarry.rightHand, WeaponDesign(sword.id))
          .withWeapon(WeaponCarry.leftForearm, WeaponDesign(shield.id));
      final dir = Directory.systemTemp.createTempSync('export_figure');
      addTearDown(() => dir.deleteSync(recursive: true));
      final file = File(p.join(dir.path, 'Juno.glb'))
        ..writeAsBytesSync(facetGlbJob((design.toJson(), FacetLook.ps1.index)));
      final bytes = file.readAsBytesSync();
      final fig = await exportFigure(bytes, name: 'Juno', file: file.path);
      addTearDown(fig.dispose);

      // Its own clips, by name; the loadout's variant first.
      expect(fig.carried, 'swordShield');
      expect(fig.clipFor('guard'), 'guard@swordShield');
      expect(fig.clipFor('eshaku'), 'eshaku');
      expect(fig.clipFor('own:drinkPotion'), 'drinkPotion');
      expect(fig.clipFor('own:noSuchClip'), isNull);
      expect(fig.clipFor('sitDazed'), isNull); // (not in the export)
      expect(fig.clipLength('walk')!.$2, isTrue);
      expect(fig.clipLength('eshaku')!.$2, isFalse);

      // The pose is the file's clip, read independently.
      final ref = await loadGltfModel(bytes, name: 'ref');
      const names = ['hips', 'head', 'handR', 'handL', 'footL', 'footR'];
      for (final (move, t) in [
        ('eshaku', 0.9),
        ('guard', 0.4),
        ('ledgeHang', 0.5),
        ('own:drinkPotion', 1.2),
      ]) {
        fig.show(ActorState(0, 0, 0, move, t), now: t);
        final clip = ref.animations[fig.clipFor(move)]!..apply(t);
        final got = _joints(fig.root, names), want = _joints(ref.node, names);
        for (final n in names.skip(1)) {
          final a = got[n]! - got['hips']!, b = want[n]! - want['hips']!;
          expect((a - b).length, lessThan(0.002), reason: '$move $n');
        }
        expect(clip.name, isNotEmpty);
      }

      // Faces: the file's own pictures, by name.
      final faces = (glbChunks(bytes).$1['extras'] as Map)['faces'] as Map;
      expect(fig.faces.keys, containsAll((faces['textures'] as Map).keys));
      Surface? face;
      fig.root.visit(Matrix4.identity(), (n, _) {
        if (n.material?.name == 'face') face ??= n.material;
      });
      fig.show(const ActorState(0, 0, 0, 'idle', 0, mood: 'joy'), now: 1);
      expect(fig.shownFace, 'mood_joy');
      expect(identical(face!.texture, fig.faces['mood_joy']), isTrue);
      // Talking flips to the mood's talking face on the talk cycle.
      final talking = {
        for (var t = 0.0; t < 1; t += 1 / 30)
          exportFaceAt(faces, 'joy', 1, t, talking: true),
      };
      expect(talking, {'mood_joy', 'mood_joy_talk'});
      // No mood: lip sync, and blinks.
      final lips = {
        for (var t = 0.0; t < 1; t += 1 / 30)
          exportFaceAt(faces, null, 1, t, talking: true),
      };
      expect(lips, containsAll(['face_mouthA', 'face_mouthClosed']));
      final blinks = {
        for (var t = 0.0; t < 8; t += 1 / 30) exportFaceAt(faces, null, 1, t),
      };
      expect(blinks, {null, 'face_blink'});

      // Gear on the attach nodes, scaled by their gearScale.
      final json = glbChunks(bytes).$1;
      for (final on in ['grip_R', 'shield_L']) {
        final holder = fig.root.find('gear:$on');
        expect(holder, isNotNull, reason: on);
        final k = [
          for (final n in json['nodes'] as List)
            if (n['name'] == on) (n['extras'] as Map)['gearScale'] as num,
        ].single;
        expect(holder!.scale.x, closeTo(k, 1e-9), reason: on);
        expect(fig.root.find(on)!.children, contains(holder));
      }

      // The potion is in the hand while drinkPotion holds it, not before.
      final bottle = fig.root.find('prop:grip_R')!;
      fig.show(const ActorState(0, 0, 0, 'idle', 0.5), now: 2);
      expect(bottle.visible, isFalse);
      fig.show(const ActorState(0, 0, 0, 'drinkPotion', 1.0), now: 3);
      expect(bottle.visible, isTrue);

      // The ponytail swings after the head when she turns, then settles.
      final chains = (json['extras'] as Map)['swayChains'] as List;
      expect(chains, isNotEmpty);
      final tipName = (chains.first['joints'] as List).last as String;
      Vector3 tip() => _joints(fig.root, [tipName])[tipName]!;
      fig.show(const ActorState(0, 0, 0, 'idle', 0), now: 10);
      final rest = tip();
      var most = 0.0;
      for (var f = 1; f <= 90; f++) {
        final t = 10 + f / 30;
        // (Turning fast for a third of a second.)
        final facing = math.min(f, 10) * 9.0;
        fig.show(ActorState(0, 0, facing, 'idle', 0), now: t);
        final turned = _yaw(facing).transformed3(rest.clone());
        most = math.max(most, (tip() - turned).length);
      }
      expect(most, greaterThan(0.01), reason: 'it swings');
      final turned = _yaw(90).transformed3(rest.clone());
      expect((tip() - turned).length, lessThan(0.01), reason: 'it settles');
    },
    timeout: Timeout.none,
  );
}
