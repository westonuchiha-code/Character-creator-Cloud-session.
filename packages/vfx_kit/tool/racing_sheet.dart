// Review sheets of the wreck and racing effects (racing.dart) on their
// own: a row each, eight frames across its length, over asphalt, each
// drawn at the size it is drawn for on a car (racingFrame), all rows of
// a sheet to one scale.   dart run tool/racing_sheet.dart <dir>
import 'dart:io';
import 'dart:math' as math;

import 'package:vfx_kit/vfx_kit.dart';

const _shown = 8, _gap = 3;

double _hash(int x, int y) {
  final h = math.sin(x * 12.9898 + y * 78.233) * 43758.5453;
  return h - h.floorToDouble();
}

void _sheet(String file, List<VfxEffect> effects, {bool night = false}) {
  final cell = effects.map(exportFrameSize).reduce(math.max);
  final c = cell + _gap;
  final out = FxImage(_shown * c + _gap, effects.length * c + _gap);
  for (var y = 0; y < out.height; y++) {
    for (var x = 0; x < out.width; x++) {
      final n = _hash(x ~/ 2, y ~/ 2);
      final v = night ? 26 + (n * 8).round() : 84 + (n * 22).round();
      final i = (y * out.width + x) * 4;
      out.rgba
        ..[i] = v
        ..[i + 1] = v
        ..[i + 2] = v + 5
        ..[i + 3] = 255;
    }
  }
  for (final (row, fx) in effects.indexed) {
    final frames = renderFrames(fx, size: racingFrame(fx), room: true);
    final size = frames.first.width;
    final add = fx.blend == BlendMode.additive;
    for (var k = 0; k < _shown; k++) {
      final f = frames[k * fx.frames ~/ _shown];
      final ox = _gap + k * c + (cell - size) ~/ 2;
      final oy = _gap + row * c + (cell - size);
      for (var y = 0; y < size; y++) {
        for (var x = 0; x < size; x++) {
          final s = (y * size + x) * 4;
          final a = f.rgba[s + 3] / 255;
          if (a == 0) continue;
          final o = ((oy + y) * out.width + ox + x) * 4;
          for (var j = 0; j < 3; j++) {
            out.rgba[o + j] = add
                ? math.min(255, out.rgba[o + j] + (f.rgba[s + j] * a).round())
                : (f.rgba[s + j] * a + out.rgba[o + j] * (1 - a)).round();
          }
        }
      }
    }
  }
  File(file).writeAsBytesSync(encodePng(out));
}

void main(List<String> a) {
  final dir = a[0];
  Directory(dir).createSync(recursive: true);
  _sheet('$dir/flat_smoke.png', [...carSmokeColumns]);
  _sheet('$dir/flat_streams.png', [
    ...carSmokeStreams,
    ...carSmokePuffs,
    ...tyreSmokes,
    tyreSmokePuff,
  ]);
  _sheet('$dir/flat_sparks.png', [
    ...scrapeSparks,
    ...scrapeSparkEnds,
    debrisSparks,
  ], night: true);
  _sheet('$dir/flat_boost.png', [
    ...boostFlames,
    ...nitroFlames,
    ...boostEnds,
    ...backfirePops,
    backfirePopEnd,
  ]);
  _sheet('$dir/flat_spray.png', [...sprays, ...sprayEnds]);
  _sheet('$dir/flat_trails.png', [
    ...trailEffects,
    ...shallowsSplashes,
    waterWake,
  ]);
  _sheet('$dir/flat_debris.png', [
    debrisGlass,
    debrisPlastic,
    debrisMetal,
    debrisWood,
  ]);
  _sheet('$dir/flat_wreck.png', wreckEffects);
}
