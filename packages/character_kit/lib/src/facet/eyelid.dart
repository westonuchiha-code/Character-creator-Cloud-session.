import 'dart:typed_data';

import 'painter.dart';

/// Shuts an eye part way, the same way for every eye style: the eye is
/// painted wide open, then its upper lid (the lid line, lashes, wings,
/// a mood's lowered lid: all of it above the white) slides down and its
/// lower lid slides up, until they meet on the style's shut line. What
/// they pass over (white, iris, pupil, highlights) is covered by the skin
/// that was there before the eye.
///
/// 1. [EyeShutter] keeps the skin round the eye;
/// 2. paint the eye with no iris (see [EyeShutter.probe]) and call
///    [measure]: the white left showing is the eye's opening;
/// 3. paint the eye as usual (wide open), then [shut] it.
class EyeShutter {
  EyeShutter(
    this.p,
    double ex,
    double ey,
    double ew,
    double eh, {
    this.ink = const {},
  }) {
    final rx = ew / 2, ry = eh / 2;
    _area = 3.14159 * rx * ry * p.scale * p.scale;
    // (Room round it for wings, flicks and lashes.)
    final (a, b, c, d) = p.pixelBox(
      ex - rx - 8,
      ey - ry - 8,
      ex + rx + 8,
      ey + ry + 6,
    );
    x0 = a;
    y0 = b;
    x1 = c;
    y1 = d;
    skin = _grab();
  }

  final Painter p;

  /// The colours of the eye's lines (lid, lashes): never its opening.
  final Set<int> ink;
  late final int x0, y0, x1, y1;
  late final double _area;
  late final Uint32List skin;

  /// Per column of the box, the first and last row of the opening (-1:
  /// none).
  Int32List _top = Int32List(0), _bottom = Int32List(0);

  /// The colours of an eye's white (the styles all paint these).
  static const whites = {0xFFFFFFFF, 0xFFC4CAE4};

  /// The pupil size for the eye painted to find its opening: no iris.
  static const probe = 0.001;

  int get _w => x1 - x0;
  int get _h => y1 - y0;

  Uint32List _grab() {
    final out = Uint32List(_w * _h);
    for (var y = 0; y < _h; y++) {
      final row = (y0 + y) * p.pixels;
      for (var x = 0; x < _w; x++) {
        out[y * _w + x] = p.px[row + x0 + x];
      }
    }
    return out;
  }

  void _put(Uint32List from) {
    for (var y = 0; y < _h; y++) {
      final row = (y0 + y) * p.pixels;
      for (var x = 0; x < _w; x++) {
        p.px[row + x0 + x] = from[y * _w + x];
      }
    }
  }

  /// Finds the opening in the eye just painted with no iris (the white
  /// it painted), and takes the eye off again. (An eye with next to no
  /// white, a dot, is all opening but its lines: found in [shut], on the
  /// eye as painted.)
  void measure() {
    final now = _grab();
    var white = 0;
    for (var i = 0; i < now.length; i++) {
      if (now[i] != skin[i] && whites.contains(now[i])) white++;
    }
    _dot = white < _area * 0.15;
    _open(now, (c) => whites.contains(c));
    _put(skin);
  }

  bool _dot = false;

  void _open(Uint32List now, bool Function(int c) inside) {
    _top = Int32List(_w)..fillRange(0, _w, -1);
    _bottom = Int32List(_w)..fillRange(0, _w, -1);
    for (var x = 0; x < _w; x++) {
      for (var y = 0; y < _h; y++) {
        final i = y * _w + x;
        if (now[i] != skin[i] && inside(now[i])) {
          if (_top[x] < 0) _top[x] = y;
          _bottom[x] = y;
        }
      }
    }
  }

  /// Shuts the eye painted since [measure] to [open] (1: as painted, 0:
  /// shut). [shutY] is the shut line's row at a column (texels).
  void shut(double open, double Function(double column) shutY) {
    final k = (1 - open).clamp(0.0, 1.0);
    final eye = _grab();
    if (_dot) _open(eye, (c) => !ink.contains(c));
    final out = Uint32List.fromList(eye);
    // How far each column's upper lid comes down and lower lid comes up.
    final down = Float64List(_w), up = Float64List(_w);
    final edge = Int32List(_w);
    final has = List<bool>.filled(_w, false);
    for (var x = 0; x < _w; x++) {
      final a = _top[x], b = _bottom[x];
      if (a < 0) continue;
      has[x] = true;
      final tx = (x0 + x + 0.5 - p.pixelX(0)) / p.scale;
      final c = (p.pixelY(shutY(tx)) - y0).clamp(a - 1.0, b.toDouble());
      down[x] = (c + 1 - a) * k;
      edge[x] = a + down[x].round();
      // (A lid line standing clear of the opening, a dot's, closes the
      // gap first, so it is always the lid's edge.)
      var gap = 0;
      for (var y = a - 1; y >= 0 && a - 1 - y <= p.scale * 3; y--) {
        final i = y * _w + x;
        if (eye[i] != skin[i]) {
          gap = a - 1 - y;
          break;
        }
      }
      down[x] += gap * (k * 3).clamp(0.0, 1.0);
      // (The lower lid moves least, and last.)
      up[x] = (b - c) * k * k;
    }
    // Past the opening's ends (the corners, wings), the nearest column's
    // lids: what grows from the corner rides along with it.
    var deepest = 0.0;
    for (final v in down) {
      if (v > deepest) deepest = v;
    }
    int? nearest(int x) {
      for (var r = 1; r < _w; r++) {
        if (x - r >= 0 && has[x - r]) return x - r;
        if (x + r < _w && has[x + r]) return x + r;
      }
      return null;
    }

    for (var x = 0; x < _w; x++) {
      // (What the eye did not paint is the skin where it lands.)
      int at(int src, int y) {
        if (src < 0 || src >= _h) return skin[y * _w + x];
        final i = src * _w + x;
        return eye[i] != skin[i] ? eye[i] : skin[y * _w + x];
      }

      final n = has[x] ? x : nearest(x);
      if (n == null) continue;
      // (A dot's lid comes down level, all of a piece.)
      final du = (_dot ? deepest : down[n]).round();
      final dl = up[n].round(), b = _bottom[n];
      final lid = n == x && !_dot ? edge[x] : _top[n] + du;
      for (var y = 0; y < _h; y++) {
        if (y < lid) {
          out[y * _w + x] = at(y - du, y);
        } else if (y > b - dl) {
          out[y * _w + x] = at(y + dl, y);
        }
      }
    }
    _put(out);
  }
}
