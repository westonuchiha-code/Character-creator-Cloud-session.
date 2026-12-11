import 'dart:math' as math;

/// Draws kana from strokes: each stroke is a line of points `x,y x,y ...`
/// (x 0-10, y 0-9, y down), strokes separated by '|'. Lines are drawn one dot
/// thick between the points. Returns rows of '#' and '.' joined by '/'.
String strokesToRows(
  String strokes, {
  int width = 11,
  int height = 10,
  double scale = 1,
}) {
  final grid = List.generate(height, (_) => List<bool>.filled(width, false));
  void dot(int x, int y) {
    if (x >= 0 && y >= 0 && x < width && y < height) grid[y][x] = true;
  }

  for (final stroke in strokes.split('|')) {
    final pts = stroke
        .trim()
        .split(RegExp(r'\s+'))
        .map((p) => p.split(','))
        .map(
          (p) => (
            (int.parse(p[0]) * scale).round(),
            (int.parse(p[1]) * scale).round(),
          ),
        )
        .toList();
    if (pts.length == 1) dot(pts[0].$1, pts[0].$2);
    for (var i = 0; i + 1 < pts.length; i++) {
      var (x0, y0) = pts[i];
      final (x1, y1) = pts[i + 1];
      final dx = (x1 - x0).abs(), dy = -(y1 - y0).abs();
      final sx = x0 < x1 ? 1 : -1, sy = y0 < y1 ? 1 : -1;
      var err = dx + dy;
      while (true) {
        dot(x0, y0);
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
  }
  return grid.map((r) => r.map((b) => b ? '#' : '.').join()).join('/');
}

/// Rows to a plain bounding box (drops empty rows at the bottom).
int usedRows(String rows) {
  final l = rows.split('/');
  var n = l.length;
  while (n > 1 && !l[n - 1].contains('#')) {
    n--;
  }
  return math.max(1, n);
}
