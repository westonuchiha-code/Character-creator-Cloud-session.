// The row blast as a game shows it: a full cross laid on a floor of
// squares, from straight above frame by frame and from 70 degrees at its
// brightest.
//
//   dart run tool/row_blast_sheet.dart <dir>
import 'dart:io';
import 'dart:math' as math;

import 'package:vfx_kit/vfx_kit.dart';

/// Lays [f] turned [q] quarters (anticlockwise) on [to] at (x0, y0).
void _lay(FxImage to, FxImage f, int x0, int y0, int q) {
  final n = f.width;
  for (var y = 0; y < n; y++) {
    for (var x = 0; x < n; x++) {
      final (sx, sy) = switch (q % 4) {
        0 => (x, y),
        1 => (n - 1 - y, x),
        2 => (n - 1 - x, n - 1 - y),
        _ => (y, n - 1 - x),
      };
      final i = (sy * n + sx) * 4, o = ((y0 + y) * to.width + x0 + x) * 4;
      final a = f.rgba[i + 3] / 255;
      for (var c = 0; c < 3; c++) {
        to.rgba[o + c] = (f.rgba[i + c] * a + to.rgba[o + c] * (1 - a)).round();
      }
    }
  }
}

/// A cross [reach] squares long each way, at frame [k], on a floor.
FxImage cross(int k, int reach, {int? tint}) {
  FxImage at(VfxEffect e) =>
      renderFrames(tint == null ? e : e.withTint(tint), size: 64)[k];
  final c = at(blastRowCentre), a = at(blastRowArm), e = at(blastRowEnd);
  final n = c.width, cells = reach * 2 + 3, w = cells * n;
  final out = FxImage(w, w);
  for (var y = 0; y < w; y++) {
    for (var x = 0; x < w; x++) {
      final light = (x ~/ n + y ~/ n).isEven;
      final o = (y * w + x) * 4;
      out.rgba[o] = light ? 122 : 108;
      out.rgba[o + 1] = light ? 146 : 132;
      out.rgba[o + 2] = light ? 118 : 106;
      out.rgba[o + 3] = 255;
    }
  }
  final m = reach + 1;
  _lay(out, c, m * n, m * n, 0);
  for (var q = 0; q < 4; q++) {
    final (dx, dy) = const [(1, 0), (0, -1), (-1, 0), (0, 1)][q];
    for (var i = 1; i <= reach; i++) {
      _lay(out, i == reach ? e : a, (m + dx * i) * n, (m + dy * i) * n, q);
    }
  }
  return out;
}

void main(List<String> args) {
  final dir = args.first;
  Directory(dir).createSync(recursive: true);
  // Bright: seen from 70 degrees up, twice its size.
  final top = cross(2, 3), w = top.width * 2;
  final h = (w * math.sin(70 * math.pi / 180)).round();
  final big = FxImage(w, h);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final i = ((y * top.height ~/ h) * top.width + x ~/ 2) * 4;
      big.rgba.setRange((y * w + x) * 4, (y * w + x) * 4 + 4, top.rgba, i);
    }
  }
  File('$dir/cross.png').writeAsBytesSync(encodePng(big));
  // Every frame, and the colours.
  void grid(String name, List<FxImage> all, int cols) {
    final s = all.first.width;
    final g = FxImage(cols * s, (all.length / cols).ceil() * s);
    for (final (i, f) in all.indexed) {
      _lay(g, f, i % cols * s, i ~/ cols * s, 0);
    }
    for (var i = 3; i < g.rgba.length; i += 4) {
      g.rgba[i] = 255;
    }
    File('$dir/$name.png').writeAsBytesSync(encodePng(g));
  }

  grid('frames', [for (var k = 0; k < 12; k++) cross(k, 2)], 4);
  grid('tints', [
    for (final t in shootingTints.values) cross(2, 1, tint: t),
  ], 4);
}
