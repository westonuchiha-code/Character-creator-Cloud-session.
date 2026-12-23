import 'dart:convert';

import 'package:test/test.dart';
import 'package:vfx_kit/vfx_kit.dart';

void main() {
  test('rim sparks: three strengths, looping, thrown back from the rim', () {
    expect(rimSparkSides.map((e) => e.name), [
      'rim_sparks_light',
      'rim_sparks',
      'rim_sparks_shower',
    ]);
    // Each strength again end on, and all of them in the library.
    expect(rimSparkEnds.map((e) => e.name), [
      for (final fx in rimSparkSides) '${fx.name}_end',
    ]);
    expect(roadEffects, [...rimSparkSides, ...rimSparkEnds]);
    for (final views in [rimSparkSides, rimSparkEnds]) {
      final side = views == rimSparkSides;
      var lit = 0;
      for (final fx in views) {
        expect(fx.loop, isTrue, reason: fx.name);
        expect(fx.seamless, isTrue, reason: fx.name);
        expect(fx.blend, BlendMode.additive, reason: fx.name);
        // From the side they are aimed (thrown to -x); end on they are not.
        expect(fx.aimDegrees, side ? 180 : null, reason: fx.name);
        expect(fx.anchorName, 'rimContact', reason: fx.name);
        expect(vfxLibrary, contains(fx));
        final j = sidecar(fx);
        expect(j['loop'], isTrue);
        expect(j['anchor'], 'rimContact');
        expect(j['aimDegrees'], side ? 180 : null);
        // (Read back as particles a game can emit itself.)
        final again = VfxEffect.fromJson(
          jsonDecode(jsonEncode(fx.toJson())) as Map<String, Object?>,
        );
        expect(again.toJson(), fx.toJson());
        // Fine sparks, every strength as fine as the others: a whole
        // number of pixels a frame at the sparks' pixels a metre.
        expect(fx.pixelScale, 1, reason: fx.name);
        final size = rimSparkFrame(fx);
        expect(
          size,
          closeTo(fx.billboardMetres * rimSparkPixelsPerMetre, 1e-9),
          reason: fx.name,
        );
        // The road is the frame's bottom edge: nothing drawn under it.
        expect(fx.pivotY, 1, reason: fx.name);
        // Each stronger than the last: more lit pixels over the loop.
        // And they come from the contact: every frame is lit at the
        // pivot, white-hot, and the light thins out away from it.
        final px = (fx.pivotX * size).floor().clamp(0, size - 1);
        var n = 0, near = 0, far = 0;
        final reach = size / 4;
        for (final f in renderFrames(fx, size: size)) {
          expect(f.litPixels, greaterThan(0), reason: fx.name);
          n += f.litPixels;
          final o = ((size - 2) * size + px) * 4;
          expect(f.rgba[o + 3], greaterThan(200), reason: '${fx.name} hot');
          expect(f.rgba[o + 1], greaterThan(200), reason: '${fx.name} hot');
          // (Lit pixels within a quarter of the frame of the pivot, and
          // beyond.)
          for (var y = 0; y < size; y++) {
            for (var x = 0; x < size; x++) {
              if (f.rgba[(y * size + x) * 4 + 3] == 0) continue;
              final dx = x - px, dy = y - (size - 1);
              dx * dx + dy * dy <= reach * reach ? near++ : far++;
            }
          }
        }
        // (More near than far, though near is much the smaller area.)
        expect(near, greaterThan(far), reason: '${fx.name} from the rim');
        expect(n, greaterThan(lit), reason: fx.name);
        lit = n;
        final spray = fx.emitters.where((e) => e.sprite == SpriteShape.streak);
        expect(spray, isNotEmpty);
        for (final e in spray) {
          if (side) {
            // Thrown back (to -x as authored) and up off the road.
            expect(e.direction, inInclusiveRange(135, 180));
          } else {
            // Opening up and out to both sides alike.
            expect(e.direction, 90);
          }
          expect(e.gravity, lessThanOrEqualTo(0));
        }
        if (side) expect(spray.any((e) => e.gravity < 0), isTrue);
      }
    }
    // The end-on view: all of it from behind or ahead, none side on.
    expect(rimSparkEndOpacity(0), 1);
    expect(rimSparkEndOpacity(3.141592653589793), closeTo(1, 1e-9));
    expect(rimSparkEndOpacity(3.141592653589793 / 2), closeTo(0, 1e-9));
  });
}
