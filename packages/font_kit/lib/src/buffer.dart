import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:pixel_kit/pixel_kit.dart';

/// A picture of ARGB dots (0xAARRGGBB) that text is drawn into.
class PixelBuffer {
  PixelBuffer(this.width, this.height, {int background = 0})
    : pixels = Uint32List(width * height) {
    if (background != 0) pixels.fillRange(0, pixels.length, background);
  }

  /// Draws straight into existing [pixels] (a sprite's cel, say).
  PixelBuffer.wrap(this.width, this.height, this.pixels)
    : assert(pixels.length == width * height);

  /// The cel of [sprite]'s [frame] and [layer].
  factory PixelBuffer.ofSprite(Sprite sprite, {int frame = 0, int layer = 0}) =>
      PixelBuffer.wrap(sprite.width, sprite.height, sprite.cel(frame, layer));

  final int width, height;
  final Uint32List pixels;

  int at(int x, int y) => pixels[y * width + x];

  /// Puts [color] over the dot at ([x], [y]) (ignored outside).
  void blend(int x, int y, int color) {
    if (x < 0 || y < 0 || x >= width || y >= height) return;
    final a = alphaOf(color);
    if (a == 0) return;
    final i = y * width + x;
    pixels[i] = a == 255 ? color : blendOver(pixels[i], color);
  }

  void fillRect(int x, int y, int w, int h, int color) {
    for (var j = y; j < y + h; j++) {
      for (var i = x; i < x + w; i++) {
        blend(i, j, color);
      }
    }
  }

  /// [other] put on this picture with its corner at ([x], [y]), each of its
  /// dots [scale] across.
  void drawBuffer(PixelBuffer other, int x, int y, {int scale = 1}) {
    for (var j = 0; j < other.height * scale; j++) {
      for (var i = 0; i < other.width * scale; i++) {
        blend(x + i, y + j, other.at(i ~/ scale, j ~/ scale));
      }
    }
  }

  Sprite toSprite() {
    final s = Sprite.blank(width, height);
    s.cel(0, 0).setAll(0, pixels);
    return s;
  }

  Uint8List toPng({int scale = 1}) =>
      img.encodePng(toImage(pixels, width, height, scale: scale));
}
