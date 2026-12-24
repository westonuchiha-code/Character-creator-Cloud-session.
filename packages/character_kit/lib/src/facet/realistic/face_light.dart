// The head's light: ONE soft light for the whole head and neck (face,
// sides, back, under the jaw), worked out from the head's own shape, so
// no part of the skin is lit differently from the part beside it. The
// head's pictures give the skin its colour and detail only; this gives
// it its light.
import 'dart:math' as math;
import 'dart:typed_data';

import 'body_figure.dart' show rBell2, rSmooth;
import 'body_shape.dart' show RForm;

/// The light on a head's skin by place: [deg] round from the front (0
/// to 180), [h] of its height above the chin.
class RHeadLight {
  RHeadLight(RForm form) {
    final px = Float64List(_w * _h), pz = Float64List(_w * _h);
    for (var j = 0; j < _h; j++) {
      for (var i = 0; i < _w; i++) {
        final (x, z) = form.headShare(i * _dd, math.max(_h0 + j * _dh, _foot));
        px[j * _w + i] = x;
        pz[j * _w + i] = z;
      }
    }
    _x = px;
    // (Past the front and the back the head is its own mirror.)
    double gx(int i, int j) {
      j = j.clamp(0, _h - 1);
      if (i < 0) return -px[j * _w - i];
      if (i >= _w) return -px[j * _w + 2 * (_w - 1) - i];
      return px[j * _w + i];
    }

    double gz(int i, int j) {
      j = j.clamp(0, _h - 1);
      if (i < 0) i = -i;
      if (i >= _w) i = 2 * (_w - 1) - i;
      return pz[j * _w + i];
    }

    double rad(int i, int j) {
      final x = gx(i, j), z = gz(i, j);
      return math.sqrt(x * x + z * z);
    }

    final raw = Float64List(_w * _h);
    for (var j = 0; j < _h; j++) {
      final h = _h0 + j * _dh;
      for (var i = 0; i < _w; i++) {
        final deg = i * _dd;
        // The skin's facing here.
        final ax = gx(i + 1, j) - gx(i - 1, j);
        final az = gz(i + 1, j) - gz(i - 1, j);
        final bx = gx(i, j + 1) - gx(i, j - 1);
        final bz = gz(i, j + 1) - gz(i, j - 1);
        final by = (j == 0 || j == _h - 1 ? 1 : 2) * _dh;
        var nx = -az * by, ny = az * bx - ax * bz, nz = ax * by;
        final l = math.sqrt(nx * nx + ny * ny + nz * nz) + 1e-12;
        nx /= l;
        ny /= l;
        nz /= l;
        // A soft light from above and a little from the front: the
        // crown and brow lightest, what faces down in shade.
        var k = 0.93 + (ny > 0 ? 0.12 : 0.09) * ny + 0.05 * nz;
        // The hollows (the eye sockets, beside the nose, under the lip):
        // where the skin lies inside its neighbours.
        const a = 3, b = 4;
        final dip =
            (rad(i + a, j) + rad(i - a, j) + rad(i, j + b) + rad(i, j - b)) /
                4 -
            rad(i, j);
        k *=
            1 -
            (dip * 9).clamp(-0.05, 0.16) *
                rSmooth(1.0, 0.9, h) *
                rSmooth(100, 70, deg) *
                rSmooth(0.0, 0.08, h);
        // Under the jaw and the skull's base: the head's own shade on
        // the neck, deepest close under it.
        final jl = RForm.jawLine(deg), span = RForm.jawSpan(deg);
        // (It falls a good way down the neck, fading: the shade of a
        // jaw is no line.)
        final fall = rSmooth(jl - 0.5 * span - 0.26, jl - 0.5 * span, h);
        k *=
            1 -
            // (Deepest under the chin; behind, under the skull, a soft one.)
            (0.12 + 0.13 * rSmooth(115, 40, deg)) *
                fall *
                math.sqrt(fall) *
                rSmooth(jl + 0.02, jl - 0.5 * span, h);
        raw[j * _w + i] = k;
      }
    }
    // (Softly: a light has no lines in it.)
    final soft = Float64List(_w * _h);
    for (var j = 0; j < _h; j++) {
      for (var i = 0; i < _w; i++) {
        var v = 0.0, c = 0.0;
        for (var dj = -4; dj <= 4; dj++) {
          for (var di = -2; di <= 2; di++) {
            var ii = i + di;
            if (ii < 0) ii = -ii;
            if (ii >= _w) ii = 2 * (_w - 1) - ii;
            final jj = (j + dj).clamp(0, _h - 1);
            final w = (3 - di.abs()) * (5 - dj.abs());
            v += raw[jj * _w + ii] * w;
            c += w;
          }
        }
        soft[j * _w + i] = v / c;
      }
    }
    _k = soft;
  }

  // (Under the head's own skin, [_foot], the neck is the body's: the
  // light carries on down it as it is there.)
  static const _dd = 1.5, _dh = 0.005, _h0 = -0.4, _foot = -0.075;
  static const _w = 121, _h = 281;

  late final Float64List _k, _x;

  double _at(Float64List g, double deg, double h) {
    final u = (deg.abs() / _dd).clamp(0.0, _w - 1.0);
    final v = ((h - _h0) / _dh).clamp(0.0, _h - 1.0);
    final i = math.min(u.floor(), _w - 2), j = math.min(v.floor(), _h - 2);
    final fu = u - i, fv = v - j;
    final a = g[j * _w + i] + (g[j * _w + i + 1] - g[j * _w + i]) * fu;
    final b =
        g[(j + 1) * _w + i] +
        (g[(j + 1) * _w + i + 1] - g[(j + 1) * _w + i]) * fu;
    return a + (b - a) * fv;
  }

  /// How light the skin is at a place (1: the skin's own colour).
  double at(double deg, double h) => _at(_k, deg, h);

  /// How much warmer (redder) the skin is at a place: the cheeks, the
  /// nose, the chin.
  double warm(double hx, double h, double deg) {
    final ax = hx.abs();
    return (0.05 * rBell2(ax - 0.19, h - 0.36, 0.09, 0.07) +
            0.045 * rBell2(hx, h - 0.34, 0.05, 0.04) +
            0.025 * rBell2(hx, h - 0.07, 0.07, 0.04)) *
        rSmooth(95, 60, deg);
  }

  /// A colour in this light at a place.
  (double, double, double) lit(
    (double, double, double) c,
    double hx,
    double h,
    double deg,
  ) {
    final k = at(deg, h), w = warm(hx, h, deg);
    return (
      (c.$1 * k * (1 + 0.5 * w)).clamp(0.0, 1.0),
      (c.$2 * k * (1 - 0.5 * w)).clamp(0.0, 1.0),
      (c.$3 * k * (1 - 0.8 * w)).clamp(0.0, 1.0),
    );
  }

  /// How far round from the front the skin is that is [hx] from the
  /// head's middle at height [h], seen from in front (0 to 90).
  double degAt(double hx, double h) {
    final ax = hx.abs();
    var lo = 0.0, hi = 90.0;
    if (_at(_x, hi, h) <= ax) return hi;
    for (var i = 0; i < 14; i++) {
      final mid = (lo + hi) / 2;
      if (_at(_x, mid, h) < ax) {
        lo = mid;
      } else {
        hi = mid;
      }
    }
    return (lo + hi) / 2;
  }
}
