// The hits' sizes (hit_sizes.dart): each really as big as it says, sharp,
// whole, in the files, and the one as made not touched.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:pixel_kit/pixel_kit.dart' show decodePicture;
import 'package:test/test.dart';
import 'package:vfx_kit/vfx_kit.dart';

/// Metres across (the longer way) of what is clearly seen at its biggest:
/// [frames] of [w] pixels covering [metres].
double _seen(Iterable<bool Function(int x, int y)> frames, int w, double m) {
  var most = 0;
  for (final on in frames) {
    var l = w, r = -1, t = w, b = -1;
    for (var y = 0; y < w; y++) {
      for (var x = 0; x < w; x++) {
        if (!on(x, y)) continue;
        l = math.min(l, x);
        r = math.max(r, x);
        t = math.min(t, y);
        b = math.max(b, y);
      }
    }
    if (r >= 0) most = math.max(most, math.max(r - l, b - t) + 1);
  }
  return most * m / w;
}

double _seenOf(VfxEffect fx) => _seen(
  [
    for (final f in renderFrames(fx, size: drawnFrameSize(fx), room: true))
      (x, y) => f.rgba[(y * f.width + x) * 4 + 3] > 127,
  ],
  exportFrameSize(fx),
  fx.frameMetres,
);

void main() {
  final byName = {for (final fx in vfxLibrary) fx.name: fx};

  test('every listed hit is as big as the list says, and under a person', () {
    for (final e in hitMetres.entries) {
      expect(_seenOf(byName[e.key]!), closeTo(e.value, 0.02), reason: e.key);
      expect(e.value, lessThan(HitSize.large.metres), reason: e.key);
    }
    expect(sizedHits, hasLength(hitMetres.length * HitSize.values.length));
    // Names of their own, nobody else's.
    final names = {for (final fx in sizedHits) fx.name};
    expect(names, hasLength(sizedHits.length));
    expect(names.intersection(byName.keys.toSet()), isEmpty);
  });

  test('the exported files: as big as their size says, sharp, whole, and '
      'they say so', () {
    final dir = Directory.systemTemp.createTempSync('hit_sizes');
    addTearDown(() => dir.deleteSync(recursive: true));
    for (final fx in sizedHits) {
      final (hit, size) = hitSizeOf(fx.name)!;
      final made = byName[hit]!;
      final png = decodePicture(exportEffect(fx, dir.path).readAsBytesSync())!;
      final j = jsonDecode(
        File('${dir.path}/${fx.name}.vfx.json').readAsStringSync(),
      ) as Map<String, Object?>;
      final w = j['frameWidth']! as int, cols = j['columns']! as int;
      final n = j['frameCount']! as int;
      final metres = (j['billboardMetres']! as num).toDouble();
      expect(png.width, w * cols, reason: fx.name);
      int alpha(int k, int x, int y) =>
          png.pixels[(k ~/ cols * w + y) * png.width + k % cols * w + x] >>> 24;

      // As big as it says.
      final seen = _seen(
        [for (var k = 0; k < n; k++) (x, y) => alpha(k, x, y) > 127],
        w,
        metres,
      );
      expect(seen, closeTo(size.metres, size.metres * 0.12), reason: fx.name);
      expect(j['sizeOf'], hit);
      expect(j['size'], size.name);
      expect(j['seenMetres'], size.metres);

      // As fine as the one as made or finer, its pixels no bigger in the
      // world however big it is.
      final pixel = metres / w * fx.pixelScale;
      expect(pixel, lessThanOrEqualTo(1 / 32 + 1e-9), reason: fx.name);
      expect(w, greaterThanOrEqualTo(exportFrameSize(made)), reason: fx.name);

      // The same hit: as long, on the same point.
      expect(n, made.frames, reason: fx.name);
      expect(j['fps'], made.fps);
      expect(j['blend'], made.blend.name);
      expect(j['anchor'], made.anchorName);
      expect(j['light'], sidecar(made)['light'], reason: fx.name);
      final pivot = (j['pivot']! as List).cast<num>();
      expect(pivot[0], closeTo(made.framePivotX, 0.02), reason: fx.name);
      expect(pivot[1], closeTo(made.framePivotY, 0.02), reason: fx.name);

      // Made again from its file: the same picture.
      final again = VfxEffect.fromJson(
        (j['effect']! as Map).cast<String, Object?>(),
      );
      expect(exportSheet(again).rgba, exportSheet(fx).rgba, reason: fx.name);
    }
  }, timeout: const Timeout(Duration(minutes: 5)));

  test('no sized hit is cut off more than the one as made', () {
    int edge(VfxEffect fx) {
      var most = 0;
      for (final f in renderFrames(fx, size: drawnFrameSize(fx), room: true)) {
        final w = f.width;
        bool on(int x, int y) => f.rgba[(y * w + x) * 4 + 3] >= 100;
        for (final line in <bool Function(int)>[
          (i) => on(i, 0),
          (i) => on(i, w - 1),
          (i) => on(0, i),
          (i) => on(w - 1, i),
        ]) {
          most = math.max(
            most,
            [
              for (var i = 0; i < w; i++)
                if (line(i)) i,
            ].length,
          );
        }
      }
      return most;
    }

    for (final fx in sizedHits) {
      final made = byName[hitSizeOf(fx.name)!.$1]!;
      final more = drawnFrameSize(fx) / drawnFrameSize(made);
      expect(
        edge(fx),
        lessThanOrEqualTo(edge(made) * more + 6),
        reason: fx.name,
      );
    }
  });

  test('as made: its file names its three sizes; other effects have none', () {
    for (final fx in vfxLibrary) {
      final j = sidecar(fx);
      if (!hitMetres.containsKey(fx.name)) {
        expect(j.containsKey('sizes'), isFalse, reason: fx.name);
        continue;
      }
      expect(j['seenMetres'], hitMetres[fx.name]);
      expect((j['sizes']! as Map).keys, ['small', 'medium', 'large']);
      for (final s in (j['sizes']! as Map).values.cast<Map>()) {
        expect(sizedHits.any((f) => f.name == s['effect']), isTrue);
      }
    }
  });
}
