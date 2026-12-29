part of 'build.dart';

// A banked road's surface is twisted where its bank eases in and out, so
// a long face of it next to a short one would leave a hair of daylight
// between them. It is built of small flat facets instead: half-metre
// squares, each two triangles, everything laid on it (its lines, kerbs,
// pavements) cut to the same facets and lying exactly in them.

/// The facets of a surface [height] over the area's half-metre squares
/// (one's corner at [ox], [oz]).
class _Facets {
  _Facets(this.height, this.ox, this.oz);

  /// The surface's height at a square's corner.
  final double Function(double x, double z) height;

  final double ox, oz;

  static const size = RoomDesign.cell;
  final _corners = <(int, int), double>{};

  double _corner(int i, int j) =>
      _corners[(i, j)] ??= height(ox + i * size, oz + j * size);

  /// The height of the facet holding ([x], [z]).
  double at(double x, double z) {
    final gx = (x - ox) / size, gz = (z - oz) / size;
    final i = gx.floor(), j = gz.floor();
    final tx = gx - i, tz = gz - j;
    final a = _corner(i, j), e = _corner(i + 1, j + 1);
    return tx >= tz
        ? a + (_corner(i + 1, j) - a) * tx + (e - _corner(i + 1, j)) * tz
        : a + (_corner(i, j + 1) - a) * tz + (e - _corner(i, j + 1)) * tx;
  }

  /// [poly] cut to the facets it lies over.
  Iterable<List<_Pt>> cut(List<_Pt> poly) sync* {
    if (poly.length < 3) return;
    int lo(Iterable<double> v) => (v.reduce(math.min) / size + 1e-6).floor();
    int hi(Iterable<double> v) => (v.reduce(math.max) / size - 1e-6).ceil();
    final xs = poly.map((p) => p.$1 - ox), zs = poly.map((p) => p.$2 - oz);
    final i1 = hi(xs), j1 = hi(zs);
    for (var i = lo(xs); i < i1; i++) {
      final x0 = ox + i * size;
      final band = _clipTo(
        _clipTo(poly, (x, z) => x0 - x),
        (x, z) => x - x0 - size,
      );
      if (band.length < 3) continue;
      for (var j = lo(zs); j < j1; j++) {
        final z0 = oz + j * size;
        final square = _clipTo(
          _clipTo(band, (x, z) => z0 - z),
          (x, z) => z - z0 - size,
        );
        if (square.length < 3) continue;
        double split(double x, double z) => (x - x0) - (z - z0);
        for (final half in [
          _clipTo(square, split),
          _clipTo(square, (x, z) => -split(x, z)),
        ]) {
          if (half.length >= 3) yield half;
        }
      }
    }
  }

  /// The line from [a] to [b] cut where it crosses from facet to facet.
  Iterable<(_Pt, _Pt)> cutLine(_Pt a, _Pt b) sync* {
    final ts = <double>{0, 1};
    void across(double p, double q) {
      if ((q - p).abs() < 1e-9) return;
      final lo = math.min(p, q), hi = math.max(p, q);
      for (var k = (lo / size).ceil(); k * size < hi; k++) {
        final t = (k * size - p) / (q - p);
        if (t > 1e-6 && t < 1 - 1e-6) ts.add(t);
      }
    }

    final (ax, az) = (a.$1 - ox, a.$2 - oz);
    final (bx, bz) = (b.$1 - ox, b.$2 - oz);
    across(ax, bx);
    across(az, bz);
    across(ax - az, bx - bz);
    final all = ts.toList()..sort();
    _Pt on(double t) => (a.$1 + (b.$1 - a.$1) * t, a.$2 + (b.$2 - a.$2) * t);
    for (var k = 0; k + 1 < all.length; k++) {
      yield (on(all[k]), on(all[k + 1]));
    }
  }
}
