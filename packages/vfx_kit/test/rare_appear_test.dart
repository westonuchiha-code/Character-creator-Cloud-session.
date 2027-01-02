import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:vfx_kit/vfx_kit.dart';

void main() {
  test('the rare-appearing effects: named, short, in the library under '
      'their own group, each its own drawing', () {
    final names = rareAppearNames();
    expect(names.first, 'rare_appear');
    expect(names.toSet().length, names.length);
    expect(names.length, greaterThanOrEqualTo(5));
    for (final n in names.skip(1)) {
      expect(n, startsWith('rare_appear_'));
    }
    expect(moreEffectGroups['A rare one appears'], rareAppearEffects);
    final library = {for (final e in vfxLibrary) e.name};
    final sheets = <String>{};
    for (final fx in rareAppearEffects) {
      expect(library, contains(fx.name));
      expect(moreGroupOf(fx.name), 'A rare one appears');
      expect(fx.loop, isFalse, reason: fx.name);
      expect(fx.duration, lessThanOrEqualTo(1.5), reason: fx.name);
      expect(fx.anchorName, 'chest', reason: fx.name);
      // (Over any colour of body: never only added light.)
      expect(fx.blend, BlendMode.alpha, reason: fx.name);
      final frames = renderFrames(fx, size: exportFrameSize(fx));
      expect(frames.length, fx.frames);
      // Something to see through its middle, on pale ground and on dark:
      // pale pixels and dark ones both; and nothing left at the end.
      var pale = 0, dark = 0;
      for (final f in frames) {
        for (var i = 0; i < f.rgba.length; i += 4) {
          if (f.rgba[i + 3] < 200) continue;
          final light = f.rgba[i] + f.rgba[i + 1] + f.rgba[i + 2];
          if (light > 600) pale++;
          if (light < 200) dark++;
        }
      }
      expect(pale, greaterThan(200), reason: fx.name);
      expect(dark, greaterThan(200), reason: fx.name);
      final last = frames.last;
      var left = 0;
      for (var i = 3; i < last.rgba.length; i += 4) {
        if (last.rgba[i] > 40) left++;
      }
      expect(left, lessThan(last.width * last.height ~/ 50), reason: fx.name);
      sheets.add(base64.encode(exportSheet(fx).rgba));
      // (And it comes back from its own description.)
      final back = VfxEffect.fromJson(
        (jsonDecode(jsonEncode(fx.toJson())) as Map).cast<String, Object?>(),
      );
      expect(jsonEncode(back.toJson()), jsonEncode(fx.toJson()));
      expect(exportSheet(back).rgba, exportSheet(fx).rgba, reason: fx.name);
    }
    expect(sheets.length, rareAppearEffects.length);
  });

  test('the rare-appearing effects export: a sheet and its description', () {
    final dir = Directory.systemTemp.createTempSync('rare_appear');
    addTearDown(() => dir.deleteSync(recursive: true));
    for (final fx in rareAppearEffects) {
      final png = exportEffect(fx, dir.path);
      expect(png.path, endsWith('${fx.name}.png'));
      expect(png.lengthSync(), greaterThan(1000), reason: fx.name);
      final side = jsonDecode(
        File('${dir.path}/${fx.name}.vfx.json').readAsStringSync(),
      ) as Map;
      expect(side['frameCount'] ?? side['frames'], isNotNull);
      expect(jsonEncode(side), contains(fx.name));
    }
  });

  test('the drawn sprites: an eye shut at both ends of its blink and open '
      'between, a moth, a keyhole and a crack that can be seen', () {
    int seen(SpriteShape s, double at, {double spin = 0}) {
      final fx = VfxEffect(
        name: 'one_${s.name}',
        frames: 16,
        fps: 16,
        blend: BlendMode.alpha,
        billboardMetres: 2,
        emitters: [
          Emitter(
            burst: 1,
            lifeMin: 1,
            lifeMax: 1,
            outward: true,
            speedMin: 0.01,
            speedMax: 0.01,
            spinMin: spin,
            spinMax: spin,
            sprite: s,
            size: const [Key(0, 0.6)],
          ),
        ],
      );
      final f = renderFrame(fx, at, size: 64);
      var n = 0;
      for (var i = 3; i < f.rgba.length; i += 4) {
        if (f.rgba[i] > 128) n++;
      }
      return n;
    }

    final shut = seen(SpriteShape.eye, 0.02, spin: 180);
    final open = seen(SpriteShape.eye, 0.5, spin: 180);
    final shutAgain = seen(SpriteShape.eye, 0.98, spin: 180);
    expect(open, greaterThan(shut * 3));
    expect(open, greaterThan(shutAgain * 3));
    expect(shut, greaterThan(0));
    for (final s in [
      SpriteShape.moth,
      SpriteShape.keyhole,
      SpriteShape.crack,
    ]) {
      expect(seen(s, 0.5, spin: 300), greaterThan(20), reason: s.name);
    }
  });
}
