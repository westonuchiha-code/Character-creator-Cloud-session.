// Review sheet and GIF frames of the clean looks: each effect's own look
// over its clean one, frame by frame, both drawn to one size.
//
//   dart run tool/clean_sheet.dart <out dir>
//
// Writes `<name>_looks.png` and `<name>_looks_<frame>.png` (the two side
// by side, a picture a frame).
import 'dart:io';

import 'package:vfx_kit/vfx_kit.dart';

const _cell = 256, _gap = 6;

/// Lays [f] at ([x], [y]) in [out], [_cell] pixels a side showing [scale]
/// times its width, hard pixels.
void _lay(FxImage out, FxImage f, int x, int y, double scale) {
  for (var v = 0; v < _cell; v++) {
    for (var u = 0; u < _cell; u++) {
      final fx = (((u + 0.5) / _cell - 0.5) * scale + 0.5) * f.width;
      final fy = (((v + 0.5) / _cell - 0.5) * scale + 0.5) * f.height;
      if (fx < 0 || fy < 0 || fx >= f.width || fy >= f.height) continue;
      final s = (fy.floor() * f.width + fx.floor()) * 4;
      final o = ((y + v) * out.width + x + u) * 4, a = f.rgba[s + 3] / 255;
      for (var c = 0; c < 3; c++) {
        out.rgba[o + c] = (f.rgba[s + c] * a + out.rgba[o + c] * (1 - a))
            .round();
      }
    }
  }
}

FxImage _board(int w, int h) {
  final out = FxImage(w, h);
  for (var i = 0; i < out.rgba.length; i += 4) {
    out.rgba.setRange(i, i + 4, const [92, 122, 150, 255]);
  }
  return out;
}

void main(List<String> args) {
  final dir = args.first;
  Directory(dir).createSync(recursive: true);
  for (final name in cleanLooks.keys) {
    final own = vfxLibrary.firstWhere((e) => e.name == name);
    final looks = [
      for (final fx in [own, cleanLookOf(own)!])
        renderFrames(fx, size: drawnFrameSize(fx), room: true),
    ];
    // (To one scale: the cell shows the wider frame's metres.)
    final span = cleanLookOf(own)!.frameMetres;
    final scales = [span / own.frameMetres, 1.0];
    final n = own.frames, half = (n / 2).ceil();
    // Two rows of frames, each pair own look above, clean below.
    final sheet = _board(
      half * (_cell + _gap) + _gap,
      4 * (_cell + _gap) + 3 * _gap,
    );
    for (var k = 0; k < n; k++) {
      final x = _gap + k % half * (_cell + _gap);
      final y = _gap + k ~/ half * (2 * (_cell + _gap) + 2 * _gap);
      _lay(sheet, looks[0][k], x, y, scales[0]);
      _lay(sheet, looks[1][k], x, y + _cell + _gap, scales[1]);
      final pair = _board(2 * _cell, _cell);
      _lay(pair, looks[0][k], 0, 0, scales[0]);
      _lay(pair, looks[1][k], _cell, 0, scales[1]);
      File('$dir/${name}_looks_$k.png').writeAsBytesSync(encodePng(pair));
    }
    File('$dir/${name}_looks.png').writeAsBytesSync(encodePng(sheet));
  }
}
