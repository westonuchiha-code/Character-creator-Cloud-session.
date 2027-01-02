// The rare-appearing effects for people to look at: every other frame of
// each over a dark ground and a light one, its name under it, and a
// looping GIF of any of them over both.
//
//   dart run tool/rare_appear_sheet.dart <dir> [gif_name,...]
// ignore_for_file: depend_on_referenced_packages
import 'dart:io';

import 'package:image/image.dart' as img;
import 'package:vfx_kit/vfx_kit.dart';

const _grounds = [0xFF14141C, 0xFFECE8DC, 0xFF3CC8A0];

void _lay(img.Image to, FxImage f, int x0, int y0, int scale) {
  for (var y = 0; y < f.height * scale; y++) {
    for (var x = 0; x < f.width * scale; x++) {
      final i = ((y ~/ scale) * f.width + x ~/ scale) * 4;
      final a = f.rgba[i + 3] / 255;
      if (a <= 0) continue;
      final p = to.getPixel(x0 + x, y0 + y);
      to.setPixelRgb(
        x0 + x,
        y0 + y,
        (f.rgba[i] * a + p.r * (1 - a)).round(),
        (f.rgba[i + 1] * a + p.g * (1 - a)).round(),
        (f.rgba[i + 2] * a + p.b * (1 - a)).round(),
      );
    }
  }
}

img.Color _c(int argb) =>
    img.ColorRgb8((argb >> 16) & 255, (argb >> 8) & 255, argb & 255);

void main(List<String> args) {
  final dir = args.first;
  Directory(dir).createSync(recursive: true);
  final gifs = args.length > 1 ? args[1].split(',') : const <String>[];
  const shown = 10, cell = 130, label = 22;
  // Four effects a sheet, so each reads on a phone.
  for (var s = 0; s * 4 < rareAppearEffects.length; s++) {
    final part = rareAppearEffects.skip(s * 4).take(4).toList();
    final sheet = img.Image(
      width: shown * cell,
      height: part.length * (2 * cell + label),
    );
    img.fill(sheet, color: _c(0xFF202028));
    for (final (row, fx) in part.indexed) {
      final frames = renderFrames(fx, size: exportFrameSize(fx));
      final y0 = row * (2 * cell + label);
      for (final (g, ground) in _grounds.take(2).indexed) {
        img.fillRect(
          sheet,
          x1: 0,
          y1: y0 + g * cell,
          x2: sheet.width - 1,
          y2: y0 + (g + 1) * cell - 1,
          color: _c(ground),
        );
        for (var k = 0; k < shown; k++) {
          final f = frames[(k * (frames.length - 1) / (shown - 1)).round()];
          _lay(
            sheet,
            f,
            k * cell + (cell - f.width) ~/ 2,
            y0 + g * cell + (cell - f.height) ~/ 2,
            1,
          );
        }
      }
      img.drawString(
        sheet,
        '${fx.name}   ${fx.frames} frames, ${fx.duration.toStringAsFixed(2)} s',
        font: img.arial14,
        x: 6,
        y: y0 + 2 * cell + 4,
        color: _c(0xFFFFFFFF),
      );
    }
    File('$dir/rare_effect_${s + 1}.png')
        .writeAsBytesSync(img.encodePng(sheet));
  }
  for (final name in gifs) {
    final fx = rareAppearEffects.firstWhere((e) => e.name == name);
    final frames = renderFrames(fx, size: exportFrameSize(fx));
    final n = frames.first.width * 2;
    final enc = img.GifEncoder(repeat: 0);
    for (final (k, f) in frames.indexed) {
      final pic = img.Image(width: n * _grounds.length, height: n);
      for (final (g, ground) in _grounds.indexed) {
        img.fillRect(
          pic,
          x1: g * n,
          y1: 0,
          x2: (g + 1) * n - 1,
          y2: n - 1,
          color: _c(ground),
        );
        _lay(pic, f, g * n, 0, 2);
      }
      // (Hundredths of a second; the last frame waits before the loop.)
      enc.addFrame(
        pic,
        duration: k == frames.length - 1 ? 60 : (100 / fx.fps).round(),
      );
    }
    File('$dir/$name.gif').writeAsBytesSync(enc.finish()!);
  }
}
