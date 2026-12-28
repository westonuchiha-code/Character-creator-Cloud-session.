// Every one-shot finishes: its last frame is empty or nearly so, in the
// exported files too, and the frames it had before its ending are as they
// were.
import 'dart:convert';
import 'dart:io';

import 'package:image/image.dart' as img;
import 'package:test/test.dart';
import 'package:vfx_kit/vfx_kit.dart';

/// How much of the frame is covered (pixels, faint ones counting less).
double _ink(FxImage f) {
  var s = 0.0;
  for (var i = 3; i < f.rgba.length; i += 4) {
    s += f.rgba[i] / 255;
  }
  return s;
}

/// The most of an effect's fullest frame its last one may still show.
const _trace = 0.03;

Iterable<VfxEffect> get _oneShots => [
  ...vfxLibrary,
  ...shootingVariants(),
  ...wastelandVariants(),
].where((fx) => !fx.loop && !vfxStays.contains(fx.name));

void main() {
  test('every one-shot, in every tint, is all but gone in its last frame', () {
    for (final fx in _oneShots) {
      final ink = [
        for (final f in renderFrames(fx, size: drawnFrameSize(fx), room: true))
          _ink(f),
      ];
      final most = ink.reduce((a, b) => a > b ? a : b);
      expect(ink.last / most, lessThanOrEqualTo(_trace), reason: fx.name);
      // No frame of an ending puts back what had gone.
      // Only the last may be empty.
      for (var i = fx.ownFrames; i < ink.length; i++) {
        if (i < ink.length - 1) {
          expect(ink[i], greaterThan(0), reason: '${fx.name} frame $i');
        }
        expect(
          ink[i],
          // (Some twinkle.)
          lessThanOrEqualTo(ink[i - 1] + most * 0.12),
          reason: '${fx.name} frame $i',
        );
      }
    }
  });

  test('an ending leaves the frames before it as they were', () {
    for (final fx in _oneShots.where((fx) => fx.ending > 0)) {
      final plain = VfxEffect.fromJson({
        ...fx.toJson(),
        'frames': fx.ownFrames,
        'endingFrames': 0,
      });
      expect(plain.ending, 0, reason: fx.name);
      expect(plain.frames + fx.ending, fx.frames, reason: fx.name);
      final size = drawnFrameSize(fx);
      final a = renderFrames(plain, size: size, room: true);
      final b = renderFrames(fx, size: size, room: true);
      for (final (i, f) in a.indexed) {
        expect(b[i].rgba, f.rgba, reason: '${fx.name} frame $i');
      }
    }
  });

  test('the endings are of one-shots there are, and loops have none', () {
    final byName = {for (final fx in vfxLibrary) fx.name: fx};
    for (final name in vfxEndings.keys) {
      expect(byName[name]?.loop, isFalse, reason: name);
      expect(vfxStays, isNot(contains(name)));
    }
    for (final fx in vfxLibrary.where((fx) => fx.loop)) {
      expect(fx.ending, 0, reason: fx.name);
      expect(sidecar(fx).containsKey('endingFrames'), isFalse);
    }
  });

  test('the exported sheet and JSON hold the ending', () {
    final dir = Directory.systemTemp.createTempSync('endings');
    addTearDown(() => dir.deleteSync(recursive: true));
    for (final fx in _oneShots.where((fx) => fx.tint == 0xFFFFFFFF)) {
      exportEffect(fx, dir.path);
      final j = jsonDecode(
        File('${dir.path}/${fx.name}.vfx.json').readAsStringSync(),
      ) as Map<String, Object?>;
      final n = j['frameCount']! as int, w = j['frameWidth']! as int;
      expect(n, fx.ownFrames + fx.ending, reason: fx.name);
      expect(j['endingFrames'] ?? 0, fx.ending, reason: fx.name);
      final again = VfxEffect.fromJson(
        (j['effect']! as Map).cast<String, Object?>(),
      );
      expect(again.frames, n, reason: fx.name);
      expect(again.ending, fx.ending, reason: fx.name);
      final png = img.decodePng(
        File('${dir.path}/${fx.name}.png').readAsBytesSync(),
      )!;
      final cols = j['columns']! as int;
      expect(png.width, w * cols, reason: fx.name);
      final ink = List.filled(cols * (j['rows']! as int), 0.0);
      for (final p in png) {
        ink[p.y ~/ w * cols + p.x ~/ w] += p.a / 255;
      }
      final most = ink.reduce((a, b) => a > b ? a : b);
      expect(ink[n - 1] / most, lessThanOrEqualTo(_trace), reason: fx.name);
    }
  });
}
