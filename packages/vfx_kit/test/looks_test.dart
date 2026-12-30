// The clean looks: beside each effect's own look (which stays as it was,
// and the default), at full resolution with smooth edges, the same length,
// and in the exported files in every colour.
import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:vfx_kit/vfx_kit.dart';

VfxEffect _own(String name) => vfxLibrary.firstWhere((e) => e.name == name);

/// Whether [f] is made of blocks of 2 x 2 equal pixels.
bool _blocky(FxImage f) {
  for (var y = 0; y < f.height; y++) {
    for (var x = 0; x < f.width; x++) {
      final a = (y * f.width + x) * 4;
      final b = ((y & ~1) * f.width + (x & ~1)) * 4;
      for (var c = 0; c < 4; c++) {
        if (f.rgba[a + c] != f.rgba[b + c]) return false;
      }
    }
  }
  return true;
}

void main() {
  test('each is beside its effect: the same timing and place, and not an '
      'effect of its own in the library', () {
    expect(cleanLooks.keys, ['blunt_heavy']);
    final names = {for (final e in vfxLibrary) e.name};
    for (final e in cleanLooks.entries) {
      final own = _own(e.key), clean = e.value;
      expect(clean.name, '${own.name}_clean');
      expect(names, isNot(contains(clean.name)));
      expect((clean.pixelScale, clean.smooth), (1, true));
      expect(own.smooth, isFalse);
      expect((clean.frames, clean.fps), (own.frames, own.fps));
      expect((clean.loop, clean.ending), (own.loop, own.ending));
      expect((clean.tint, clean.blend), (own.tint, own.blend));
      expect(clean.anchorName, own.anchorName);
      expect(cleanLookOf(own)!.name, clean.name);
      expect(cleanLookSource(clean.name), own.name);
      for (final t in shootingTints.entries) {
        final look = cleanLookOf(own.withTint(t.value, suffix: t.key))!;
        expect(look.name, '${clean.name}_${t.key}');
        expect(look.tint, t.value);
        expect(cleanLookSource(look.name), '${own.name}_${t.key}');
      }
    }
    expect(cleanLookOf(_own('stab_heavy')), isNull);
    expect(cleanLookSource('blunt_heavy'), isNull);
  });

  test('the drawing: no blocks, smooth edges, nothing cut off, the star the '
      'size it was, and nothing left at the end', () {
    for (final e in cleanLooks.entries) {
      final own = _own(e.key), clean = e.value;
      final a = renderFrames(own, size: drawnFrameSize(own), room: true);
      final b = renderFrames(clean, size: drawnFrameSize(clean), room: true);
      expect(b.first.width, cleanFrameSize);
      for (final (k, f) in b.indexed) {
        final n = f.width;
        expect(_blocky(a[k]), isTrue, reason: 'its own look, frame $k');
        if (k < clean.frames - clean.ending) {
          expect(_blocky(f), isFalse, reason: 'frame $k');
          // (Part covered pixels: edges with steps in between.)
          final part = {
            for (var i = 3; i < f.rgba.length; i += 4)
              if (f.rgba[i] > 0 && f.rgba[i] < 255) f.rgba[i],
          };
          expect(part.length, greaterThan(4), reason: 'frame $k');
        }
        for (var i = 0; i < n; i++) {
          for (final p in [i, (n - 1) * n + i, i * n, i * n + n - 1]) {
            expect(f.rgba[p * 4 + 3], 0, reason: 'frame $k at its side');
          }
        }
      }
      // What is solid, in square metres: as much star in its big frames.
      double area(FxImage f, VfxEffect fx) {
        var c = 0;
        for (var i = 3; i < f.rgba.length; i += 4) {
          if (f.rgba[i] > 127) c++;
        }
        final side = fx.frameMetres / f.width;
        return c * side * side;
      }

      for (final k in [0, 1]) {
        expect(
          area(b[k], clean) / area(a[k], own),
          inInclusiveRange(0.75, 1.3),
          reason: 'frame $k',
        );
      }
      expect(area(b.last, clean), lessThan(0.002));
      // Smaller and smaller once the star has gone.
      for (var k = 6; k < b.length; k++) {
        expect(area(b[k], clean), lessThan(area(b[k - 1], clean) + 1e-9));
      }
    }
  });

  test('exported in every colour, each file naming the other look; read '
      'back, it draws the same', () {
    final dir = Directory.systemTemp.createTempSync('vfx_looks');
    addTearDown(() => dir.deleteSync(recursive: true));
    Map<String, Object?> write(VfxEffect fx) {
      exportEffect(fx, dir.path);
      return jsonDecode(
        File('${dir.path}/${fx.name}.vfx.json').readAsStringSync(),
      ) as Map<String, Object?>;
    }

    final packed = {for (final (fx, g) in moreVariants()) fx.name: g};
    for (final name in cleanLooks.keys) {
      final own = _own(name);
      for (final fx in [
        own,
        for (final t in shootingTints.entries)
          own.withTint(t.value, suffix: t.key),
      ]) {
        final look = cleanLookOf(fx)!;
        final j = write(fx), c = write(look);
        expect(j['looks'], {'clean': look.name});
        expect(j['look'], isNull);
        expect(j['filter'], isNull);
        expect((c['look'], c['lookOf']), ('clean', fx.name));
        expect((c['filter'], c['looks']), ('linear', null));
        expect(c['frameWidth'], cleanFrameSize);
        expect(c['billboardMetres'], look.frameMetres);
        expect(c['frameCount'], j['frameCount']);
        final png = File('${dir.path}/${look.name}.png').readAsBytesSync();
        expect(
          (png[16] << 24) | (png[17] << 16) | (png[18] << 8) | png[19],
          cleanFrameSize * (c['columns']! as int),
        );
        final back = VfxEffect.fromJson(
          (c['effect'] as Map).cast<String, Object?>(),
        );
        expect(
          renderFrame(back, 0.1, size: 64).rgba,
          renderFrame(look, 0.1, size: 64).rgba,
        );
        expect(packed[look.name], 'Hits');
      }
    }
  });
}
