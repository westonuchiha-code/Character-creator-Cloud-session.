import 'dart:math' as math;
import 'dart:typed_data';

import '../glyph.dart';

/// A loose set of dots in cell coordinates (x right, y down; the pen origin is
/// x = 0, row 0 the top of the cell). The fonts' builders draw and change
/// pictures with it, then turn them into [Glyph]s.
class Bmp {
  Bmp([Iterable<(int, int)>? dots]) : d = {...?dots};

  /// Rows of '#' and '.' separated by '/', top-left corner at ([x], [y]).
  factory Bmp.parse(String rows, {int x = 0, int y = 0}) {
    final b = Bmp();
    final lines = rows.split('/');
    for (var j = 0; j < lines.length; j++) {
      for (var i = 0; i < lines[j].length; i++) {
        if (lines[j][i] == '#') b.d.add((x + i, y + j));
      }
    }
    return b;
  }

  factory Bmp.fromGlyph(Glyph g) {
    final b = Bmp();
    for (var y = 0; y < g.height; y++) {
      for (var x = 0; x < g.width; x++) {
        if (g.ink(x, y)) b.d.add((g.left + x, g.top + y));
      }
    }
    return b;
  }

  final Set<(int, int)> d;

  bool get isEmpty => d.isEmpty;
  bool has(int x, int y) => d.contains((x, y));
  void add(int x, int y) => d.add((x, y));

  int get minX => d.fold(1 << 30, (m, p) => math.min(m, p.$1));
  int get maxX => d.fold(-(1 << 30), (m, p) => math.max(m, p.$1));
  int get minY => d.fold(1 << 30, (m, p) => math.min(m, p.$2));
  int get maxY => d.fold(-(1 << 30), (m, p) => math.max(m, p.$2));

  Bmp copy() => Bmp(d);
  Bmp shifted(int dx, int dy) =>
      Bmp([for (final p in d) (p.$1 + dx, p.$2 + dy)]);

  Bmp union(Bmp o) => Bmp([...d, ...o.d]);

  /// Every dot of this picture stamped with every offset of [brush].
  Bmp dilated(List<(int, int)> brush) => Bmp([
    for (final p in d)
      for (final o in brush) (p.$1 + o.$1, p.$2 + o.$2),
  ]);

  /// Turned half way round inside the box [x0]..[x1] x [y0]..[y1].
  Bmp rotated180(int x0, int y0, int x1, int y1) =>
      Bmp([for (final p in d) (x0 + x1 - p.$1, y0 + y1 - p.$2)]);

  Bmp mirroredX(int x0, int x1) =>
      Bmp([for (final p in d) (x0 + x1 - p.$1, p.$2)]);

  /// A one dot line from ([x0], [y0]) to ([x1], [y1]).
  void line(int x0, int y0, int x1, int y1) {
    final dx = (x1 - x0).abs(), dy = -(y1 - y0).abs();
    final sx = x0 < x1 ? 1 : -1, sy = y0 < y1 ? 1 : -1;
    var err = dx + dy;
    while (true) {
      d.add((x0, y0));
      if (x0 == x1 && y0 == y1) break;
      final e2 = 2 * err;
      if (e2 >= dy) {
        err += dy;
        x0 += sx;
      }
      if (e2 <= dx) {
        err += dx;
        y0 += sy;
      }
    }
  }

  /// Strokes `x,y x,y ...` separated by '|' (see dialog/strokes.dart) drawn as
  /// one dot lines at ([ox], [oy]).
  void strokes(String s, {int ox = 0, int oy = 0}) {
    for (final stroke in s.split('|')) {
      final pts = [
        for (final p in stroke.trim().split(RegExp(r'\s+')))
          (int.parse(p.split(',')[0]) + ox, int.parse(p.split(',')[1]) + oy),
      ];
      if (pts.length == 1) add(pts[0].$1, pts[0].$2);
      for (var i = 0; i + 1 < pts.length; i++) {
        line(pts[i].$1, pts[i].$2, pts[i + 1].$1, pts[i + 1].$2);
      }
    }
  }

  /// The picture carried through [f] (a position to a new, fractional
  /// position): dots that touch (also corner to corner) stay joined by a one
  /// dot line, so strokes keep their weight when the picture is stretched,
  /// slanted or shaken.
  Bmp warped((double, double) Function(int x, int y) f) {
    final out = Bmp();
    (int, int) at(int x, int y) {
      final (a, b) = f(x, y);
      return (a.round(), b.round());
    }

    for (final p in d) {
      final a = at(p.$1, p.$2);
      out.add(a.$1, a.$2);
      for (final n in const [(1, 0), (0, 1), (1, 1), (-1, 1)]) {
        if (!d.contains((p.$1 + n.$1, p.$2 + n.$2))) continue;
        final b = at(p.$1 + n.$1, p.$2 + n.$2);
        out.line(a.$1, a.$2, b.$1, b.$2);
      }
    }
    return out;
  }

  /// As a glyph with the given [advance]; the dots' own corner decides
  /// [Glyph.left] and [Glyph.top] (an empty picture is a blank).
  Glyph toGlyph({required int advance}) {
    if (d.isEmpty) {
      return Glyph(width: 0, height: 0, bits: Uint8List(0), advance: advance);
    }
    final x0 = minX, y0 = minY, w = maxX - x0 + 1, h = maxY - y0 + 1;
    final bits = Uint8List(w * h);
    for (final p in d) {
      bits[(p.$2 - y0) * w + p.$1 - x0] = 1;
    }
    return Glyph(
      width: w,
      height: h,
      bits: bits,
      advance: advance,
      left: x0,
      top: y0,
    );
  }
}

/// A 2 x 2 brush: every dot becomes a block.
const brush2 = <(int, int)>[(0, 0), (1, 0), (0, 1), (1, 1)];

/// Parses 'top:rows' (see dialog/latin.dart) into dots, [left] columns in.
Bmp parseSpec(String s, {int left = 0}) {
  final i = s.indexOf(':');
  return Bmp.parse(
    s.substring(i + 1),
    x: left,
    y: int.parse(s.substring(0, i)),
  );
}

/// Cheap deterministic mixing: the same input always gives the same number
/// (0 up to 2^31 - 1), so "irregular" fonts are the same on every machine.
int mix(int a, [int b = 0]) {
  var h = (a * 374761393 + b * 668265263 + 0x9E3779B1) & 0x7FFFFFFF;
  h = ((h ^ (h >> 13)) * 1274126177) & 0x7FFFFFFF;
  return (h ^ (h >> 16)) & 0x7FFFFFFF;
}
