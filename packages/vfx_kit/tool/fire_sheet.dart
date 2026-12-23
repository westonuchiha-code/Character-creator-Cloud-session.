// Review sheets of the fires: one PNG per kind, a row per size, six frames
// of the loop on a dark background and the same six on asphalt; and one
// of all sixteen to the same scale.   dart run tool/fire_sheet.dart <dir>
import 'dart:io';
import 'dart:math' as math;

import 'package:vfx_kit/vfx_kit.dart';

const _cell = 64, _scale = 3, _shown = 6, _gap = 3;

void _px(FxImage o, int x, int y, int r, int g, int b) {
  if (x < 0 || y < 0 || x >= o.width || y >= o.height) return;
  final i = (y * o.width + x) * 4;
  o.rgba
    ..[i] = r
    ..[i + 1] = g
    ..[i + 2] = b
    ..[i + 3] = 255;
}

double _hash(int x, int y) {
  final h = math.sin(x * 12.9898 + y * 78.233) * 43758.5453;
  return h - h.floorToDouble();
}

/// Background colour of pixel (x, y) of a cell [w] x [h] whose ground
/// line is at [ground]: night, or a street by day (wall, kerb, asphalt).
(int, int, int) _bg(bool street, int x, int y, int h, double ground) {
  if (!street) return (20, 20, 28);
  final n = _hash(x ~/ 2, y ~/ 2);
  if (y < ground - 0.03 * h) {
    final v = 150 + (n * 10).round() - ((y ~/ 12) % 2) * 6;
    return (v, v - 4, v - 12);
  }
  if (y < ground) return (176, 174, 168);
  final v = 78 + (n * 26).round() - (n > 0.93 ? 24 : 0);
  return (v, v, v + 4);
}

void _blit(
  FxImage out,
  FxImage f,
  int ox,
  int oy,
  int scale,
  bool street,
  double pivotY,
) {
  final w = f.width * scale;
  for (var y = 0; y < w; y++) {
    for (var x = 0; x < w; x++) {
      final s = ((y ~/ scale) * f.width + x ~/ scale) * 4;
      final a = f.rgba[s + 3] / 255;
      final (r, g, b) = _bg(street, x, y, w, pivotY * w);
      _px(
        out,
        ox + x,
        oy + y,
        (f.rgba[s] * a + r * (1 - a)).round(),
        (f.rgba[s + 1] * a + g * (1 - a)).round(),
        (f.rgba[s + 2] * a + b * (1 - a)).round(),
      );
    }
  }
}

void main(List<String> a) {
  final dir = a[0];
  Directory(dir).createSync(recursive: true);
  final frames = {
    for (final fx in fireEffects) fx.name: renderFrames(fx, size: _cell),
  };
  final c = _cell * _scale + _gap;
  for (final kind in fireKinds) {
    final out = FxImage(2 * _shown * c + _gap * 3, fireSizes.length * c + _gap);
    for (final (row, size) in fireSizes.indexed) {
      final fx = fireEffect(kind, size);
      final fr = frames[fx.name]!;
      for (var half = 0; half < 2; half++) {
        for (var k = 0; k < _shown; k++) {
          _blit(
            out,
            fr[k * fx.frames ~/ _shown],
            _gap + half * (_shown * c + _gap * 2) + k * c,
            _gap + row * c,
            _scale,
            half == 1,
            fx.pivotY,
          );
        }
      }
    }
    File('$dir/fire_$kind.png').writeAsBytesSync(encodePng(out));
  }

  // The parts the rigs are laid out from, a row each.
  File('$dir/fire_parts.png').writeAsBytesSync(
    encodePng(contactSheet(firePartEffects, scale: 2, background: 0xFF505058)),
  );

  // All sixteen to one scale (pixels per metre), standing on one line.
  const ppm = 48.0;
  final colW = (3.7 * ppm).round(), rowH = (3.6 * ppm).round();
  for (final street in [false, true]) {
    final out = FxImage(4 * colW, 4 * rowH);
    for (var y = 0; y < out.height; y++) {
      for (var x = 0; x < out.width; x++) {
        final (r, g, b) = _bg(street, x, y % rowH, rowH, 0.9 * rowH);
        _px(out, x, y, r, g, b);
      }
    }
    for (final (ky, kind) in fireKinds.indexed) {
      for (final (sx, size) in fireSizes.indexed) {
        final fx = fireEffect(kind, size);
        final f = frames[fx.name]![5];
        final w = (fx.billboardMetres * ppm).round();
        final ox = sx * colW + (colW - w) ~/ 2;
        final oy = ky * rowH + (0.9 * rowH - fx.pivotY * w).round();
        for (var y = 0; y < w; y++) {
          for (var x = 0; x < w; x++) {
            final s = ((y * _cell ~/ w) * _cell + x * _cell ~/ w) * 4;
            final al = f.rgba[s + 3] / 255;
            if (al == 0) continue;
            final (r, g, b) = _bg(
              street,
              ox + x,
              (oy + y) % rowH,
              rowH,
              0.9 * rowH,
            );
            _px(
              out,
              ox + x,
              oy + y,
              (f.rgba[s] * al + r * (1 - al)).round(),
              (f.rgba[s + 1] * al + g * (1 - al)).round(),
              (f.rgba[s + 2] * al + b * (1 - al)).round(),
            );
          }
        }
      }
    }
    File('$dir/fire_all_${street ? 'street' : 'dark'}.png')
        .writeAsBytesSync(encodePng(out));
  }
}
