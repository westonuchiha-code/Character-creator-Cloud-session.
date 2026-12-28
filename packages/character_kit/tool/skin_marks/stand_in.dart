// A stand-in for the sheet of skin marks: plain blots laid out as the
// painted one is (4 by 4, 64 texels each, clear round them).
//   dart run tool/skin_marks/stand_in.dart
import 'dart:io';
import 'dart:math' as math;

import 'package:image/image.dart' as img;

void main() {
  final out = img.Image(width: 256, height: 256, numChannels: 4);
  final r = math.Random(16);
  void dot(int cell, double x, double y, double rad, (int, int, int) c) {
    for (var py = 0; py < 64; py++) {
      for (var px = 0; px < 64; px++) {
        final d = math.sqrt(
          math.pow(px + 0.5 - x, 2) + math.pow(py + 0.5 - y, 2),
        );
        final a = ((rad - d) / 1.2 + 0.5).clamp(0.0, 1.0);
        if (a <= 0) continue;
        final gx = cell % 4 * 64 + px, gy = cell ~/ 4 * 64 + py;
        final was = out.getPixel(gx, gy).a;
        out.setPixelRgba(gx, gy, c.$1, c.$2, c.$3, math.max(was, a * 230));
      }
    }
  }

  void many(int cell, int n, double lo, double hi, (int, int, int) c) {
    for (var i = 0; i < n; i++) {
      final a = r.nextDouble() * 2 * math.pi,
          d = 26 * math.sqrt(r.nextDouble());
      dot(
        cell,
        32 + d * math.cos(a),
        32 + d * math.sin(a),
        lo + (hi - lo) * r.nextDouble(),
        c,
      );
    }
  }

  void line(
    int cell,
    double x0,
    double y0,
    double x1,
    double y1,
    double w,
    (int, int, int) c,
  ) {
    for (var t = 0.0; t <= 1; t += 0.01) {
      dot(cell, x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, w, c);
    }
  }

  many(0, 26, 1.2, 1.9, (160, 104, 70));
  many(1, 80, 1.2, 2.2, (150, 92, 60));
  many(2, 5, 1.8, 3.2, (80, 48, 38));
  many(3, 12, 2, 5, (160, 112, 80));
  many(4, 9, 6, 10, (140, 90, 70));
  many(5, 8, 5, 10, (246, 226, 210));
  many(6, 18, 2, 4, (176, 124, 84));
  many(7, 16, 7, 12, (170, 70, 84));
  many(8, 14, 1.6, 2.8, (204, 92, 80));
  many(9, 50, 1.5, 4, (212, 116, 104));
  many(10, 7, 4, 7, (94, 40, 32));
  for (var i = 0; i < 7; i++) {
    line(11, 12.0 + i * 3, 14.0 + i * 6, 40.0 + i * 2, 10.0 + i * 6, 1.2, (
      184,
      72,
      62,
    ));
  }
  line(12, 10, 42, 54, 22, 1.3, (238, 200, 188));
  line(13, 10, 42, 54, 22, 2.2, (206, 140, 128));
  line(14, 8, 32, 56, 32, 1.6, (196, 124, 112));
  for (var i = 0; i < 6; i++) {
    line(14, 13.0 + i * 7.6, 25, 13.0 + i * 7.6, 39, 1, (70, 44, 42));
  }
  line(15, 10, 40, 54, 24, 4, (206, 136, 124));
  File('tool/skin_marks/skin_marks_stand_in.png')
      .writeAsBytesSync(img.encodePng(out));
}
