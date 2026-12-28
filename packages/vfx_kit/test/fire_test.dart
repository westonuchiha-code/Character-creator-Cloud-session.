// The fires come out of the normal export: a flipbook sheet and its JSON,
// which reads back as the same effect.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:test/test.dart';
import 'package:vfx_kit/vfx_kit.dart';

void main() {
  test('every fire kind at every size exports and reads back', () {
    final dir = Directory.systemTemp.createTempSync('fire_export');
    addTearDown(() => dir.deleteSync(recursive: true));
    expect(fireEffects.length, fireKinds.length * fireSizes.length);
    for (final kind in fireKinds) {
      for (final size in fireSizes) {
        final fx = fireEffect(kind, size);
        expect(vfxLibrary, contains(fx));
        expect(fx.loop && fx.seamless, isTrue, reason: fx.name);

        final png = exportEffect(fx, dir.path).readAsBytesSync();
        // PNG header: width and height, big-endian, at bytes 16 and 20.
        final head = ByteData.sublistView(png, 16, 24);
        final n = exportFrameSize(fx);
        expect(head.getUint32(0), n * fx.frames, reason: fx.name);
        expect(head.getUint32(4), n, reason: fx.name);

        final json = jsonDecode(
          File('${dir.path}/${fx.name}.vfx.json').readAsStringSync(),
        ) as Map<String, Object?>;
        expect(json['name'], 'fire_${kind}_$size');
        expect(json['image'], '${fx.name}.png');
        expect(json['frameCount'], fx.frames);
        expect(json['loop'], isTrue);
        expect(json['seamless'], isTrue);
        expect(json['blend'], 'alpha');
        final back = VfxEffect.fromJson(
          (json['effect'] as Map).cast<String, Object?>(),
        );
        expect(jsonEncode(back.toJson()), jsonEncode(fx.toJson()));
        // The read-back effect draws the same frames.
        expect(renderFrame(back, 0.5).rgba, renderFrame(fx, 0.5).rgba);
        expect(renderFrame(fx, 0.5).litPixels, greaterThan(20));
      }
    }
    // The parts the rigs are laid out from export the same way.
    for (final fx in firePartEffects) {
      expect(vfxLibrary, contains(fx));
      expect(fx.seamless, isTrue, reason: fx.name);
      expect(exportEffect(fx, dir.path).lengthSync(), greaterThan(0));
      expect(File('${dir.path}/${fx.name}.vfx.json').existsSync(), isTrue);
    }
    // Gas is a jet a game turns to the leak.
    expect(fireEffect('gas', 'medium').aimDegrees, 90);
  });

  test('fire rigs export as data and read back; their cards are effects', () {
    final dir = Directory.systemTemp.createTempSync('fire_rigs');
    addTearDown(() => dir.deleteSync(recursive: true));
    final names = {for (final fx in vfxLibrary) fx.name};
    expect(fireRigs.length, 3 * 3 * 4 + 4);
    for (final rig in fireRigs) {
      final file = exportFireRig(rig, dir.path);
      final json = jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
      expect(json['format'], 'vfx-fire-rig/1');
      final back = FireRig.fromJson(json);
      expect(jsonEncode(back.toJson()), jsonEncode(rig.toJson()));
      expect(rig.cards, isNotEmpty, reason: rig.name);
      for (final c in rig.cards) {
        expect(names, contains(c.effect), reason: rig.name);
      }
      // (One glow pool for the ground, and a light that flickers.)
      expect(
        rig.cards.where((c) => c.facing == FireFacing.ground).length,
        1,
        reason: rig.name,
      );
      expect(rig.light.flicker.length, 16);
      expect(rig.light.range, greaterThan(0));
      // (Its light and glow strengths by day and at night are in the
      // file, for the game to pick.)
      final strength = json['strength'] as Map;
      expect(strength['day'], {'light': 0.16, 'glow': 0.4});
      expect(strength['night'], {'light': 0.7, 'glow': 1.0});
      expect(back.day.light, 0.16);
      expect(back.night.glow, 1.0);
    }
    // A rig made with its own strengths keeps them through its file.
    final own = FireRig.fromJson({
      ...fireRigJet('small').toJson(),
      'strength': {
        'day': {'light': 0.3, 'glow': 0.5},
        'night': {'light': 0.9, 'glow': 0.8},
      },
    });
    expect(own.day.light, 0.3);
    expect(own.night.glow, 0.8);
    // A bigger fire is more cards on the same seat, and the same seat
    // always gives the same rig.
    expect(
      fireRigPanel('engine', 'ablaze').cards.length,
      greaterThan(fireRigPanel('engine', 'small').cards.length),
    );
    expect(
      jsonEncode(fireRigPanel('engine', 'medium', width: 1.1).toJson()),
      jsonEncode(fireRigPanel('engine', 'medium', width: 1.1).toJson()),
    );
  });
}
