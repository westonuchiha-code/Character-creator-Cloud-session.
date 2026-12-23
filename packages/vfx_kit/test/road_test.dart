import 'dart:convert';

import 'package:test/test.dart';
import 'package:vfx_kit/vfx_kit.dart';

void main() {
  test('rim sparks: three strengths, looping, aimed back from the rim', () {
    expect(roadEffects.map((e) => e.name), [
      'rim_sparks_light',
      'rim_sparks',
      'rim_sparks_shower',
    ]);
    var lit = 0;
    for (final fx in roadEffects) {
      expect(fx.loop, isTrue, reason: fx.name);
      expect(fx.blend, BlendMode.additive, reason: fx.name);
      expect(fx.aimDegrees, 180, reason: fx.name);
      expect(fx.anchorName, 'rimContact', reason: fx.name);
      expect(vfxLibrary, contains(fx));
      final j = sidecar(fx);
      expect(j['loop'], isTrue);
      expect(j['anchor'], 'rimContact');
      expect(j['aimDegrees'], 180);
      // (Read back as particles a game can emit itself.)
      final again = VfxEffect.fromJson(
        jsonDecode(jsonEncode(fx.toJson())) as Map<String, Object?>,
      );
      expect(again.toJson(), fx.toJson());
      // Each stronger than the last: more lit pixels over the loop.
      var n = 0;
      for (final f in renderFrames(fx)) {
        expect(f.litPixels, greaterThan(0), reason: fx.name);
        n += f.litPixels;
      }
      expect(n, greaterThan(lit), reason: fx.name);
      lit = n;
      // Thrown back (to -x as authored) and a little up: the sparks'
      // emitters aim left of straight up.
      final spray = fx.emitters.where((e) => e.sprite == SpriteShape.streak);
      expect(spray, isNotEmpty);
      for (final e in spray) {
        expect(e.direction, inInclusiveRange(135, 180));
        expect(e.gravity, lessThan(0));
      }
    }
  });
}
