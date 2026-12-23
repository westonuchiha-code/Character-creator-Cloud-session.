import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:vfx_kit/vfx_kit.dart';

void main() {
  test('racing effects reach the export and read back', () {
    final dir = Directory.systemTemp.createTempSync('racing_fx');
    addTearDown(() => dir.deleteSync(recursive: true));
    expect(racingEffects, isNotEmpty);
    for (final fx in racingEffects) {
      expect(vfxLibrary, contains(fx), reason: fx.name);
      // The sheet and its data, as every other effect's.
      final size = racingFrame(fx);
      final file = exportEffect(fx, dir.path, frameSize: size);
      expect(file.existsSync(), isTrue, reason: fx.name);
      expect(file.lengthSync(), greaterThan(100), reason: fx.name);
      final j = jsonDecode(
        File('${dir.path}/${fx.name}.vfx.json').readAsStringSync(),
      ) as Map<String, Object?>;
      expect(j['name'], fx.name);
      expect(j['loop'], fx.loop, reason: fx.name);
      expect(j['aimDegrees'], fx.aimDegrees, reason: fx.name);
      // (Read back as particles a game can emit itself.)
      final again = VfxEffect.fromJson(
        jsonDecode(jsonEncode(fx.toJson())) as Map<String, Object?>,
      );
      expect(again.toJson(), fx.toJson(), reason: fx.name);
    }
  });

  test('racing rigs: every card is a library effect, and they read back', () {
    final dir = Directory.systemTemp.createTempSync('racing_rigs');
    addTearDown(() => dir.deleteSync(recursive: true));
    final names = {for (final fx in vfxLibrary) fx.name};
    final rigs = racingRigs;
    expect(rigs.map((r) => r.name).toSet().length, rigs.length);
    for (final rig in rigs) {
      expect(rig.cards, isNotEmpty, reason: rig.name);
      for (final c in rig.cards) {
        expect(names, contains(c.effect), reason: rig.name);
        // What points somewhere says where.
        if (c.facing != RacingFacing.upright &&
            c.facing != RacingFacing.ground) {
          expect(c.dir, isNotNull, reason: '${rig.name} ${c.effect}');
        }
      }
      for (final t in rig.trails) {
        expect(names, contains(t.effect), reason: rig.name);
        expect(t.every, greaterThan(0), reason: rig.name);
      }
      final file = exportRacingRig(rig, dir.path);
      final j = jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
      expect(j['format'], 'vfx-racing-rig/1');
      expect(j['seat'], rig.seat);
      final again = RacingRig.fromJson(j);
      expect(jsonEncode(again.toJson()), jsonEncode(rig.toJson()));
    }
    // Every kind the job asked for has a rig.
    for (final seat in ['panel', 'pipe', 'under', 'tyre', 'scrape', 'wreck']) {
      expect(rigs.any((r) => r.seat == seat), isTrue, reason: seat);
    }
  });
}
