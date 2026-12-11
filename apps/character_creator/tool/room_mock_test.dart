// Room Creator v2, look proposal (see ROOM_STYLE.md): three mock rooms
// built in code (a skater's bedroom, a kitchen with real tiles, a garage
// hangout with graffiti and salvaged lockers), seen at three quarters from
// inside, in the PS1 look and the clean one. Geometry is rough on purpose;
// the palette, the textures and the decals are the proposal.
//
//   cd apps/character_creator
//   flutter test tool/room_mock_test.dart --dart-define=OUT=some/dir
//
// OUT gets style_mocks.png (every room) and room_mock_<room>.png (one each).
// ONLY=<room id> renders that room alone and writes style_progress.png.
//
// Every room is also checked against a depth buffer from three angles:
// where the painter's order (no depth buffer) shows a triangle more than
// 2 cm behind the nearest one at a pixel, that pixel counts as wrong.
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';
import 'package:flutter/painting.dart' show TextPainter, TextSpan, TextStyle;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: implementation_imports
import 'package:ride_kit/src/pix.dart';
import 'package:room_kit/room_kit.dart' show shade;

const _out = String.fromEnvironment('OUT', defaultValue: 'build/room_mocks');
const _only = String.fromEnvironment('ONLY');

/// Where the depth checks' pictures go (wrong pixels red); empty: nowhere.
const _zOut = String.fromEnvironment('ZOUT');

/// Texels per metre: the shell (walls, floor) and props.
const _shellTD = 32.0, _propTD = 40.0;

// ---- the world palette (ROOM_STYLE.md)

const _ink = 0xFF1E1A2A, _paper = 0xFFF4EEDC, _chrome = 0xFFC8D0DA;
const _pink = 0xFFFF5AA8, _lime = 0xFF9CFF4A, _cyan = 0xFF38D8F0;
const _purple = 0xFF8C5CE8, _orange = 0xFFFF8A2A, _yellow = 0xFFFFD84A;
const _red = 0xFFE03A3A, _blue = 0xFF3A6EC8;
const _primer = 0xFF8C9096, _rust = 0xFF8E4A28, _dirt = 0xFF2A2420;

// ---- painting

/// A colour for a pixel (texel coordinates of its centre) given what is
/// under it; null leaves it.
typedef _Layer = int? Function(double x, double y, int under);

/// A layer that knows the size of what it paints.
typedef _L = _Layer Function(int w, int h);

/// A texture: [w]×[h] texels, [s] pixels a texel (1: PS1, 4: clean; the
/// dither and the noise stay texel sized, edges get finer).
class _Tex {
  _Tex(this.w, this.h, this.s) : px = Uint32List(w * s * h * s);
  final int w, h, s;
  final Uint32List px;

  void fill(int x0, int y0, int bw, int bh, _Layer f) {
    final pw = w * s;
    for (var j = y0 * s; j < (y0 + bh) * s && j < h * s; j++) {
      for (var i = x0 * s; i < (x0 + bw) * s && i < pw; i++) {
        final k = j * pw + i;
        final c = f((i + 0.5) / s - x0, (j + 0.5) / s - y0, px[k]);
        if (c != null) px[k] = c;
      }
    }
  }

  void paint(List<_L> layers) {
    for (final l in layers) {
      fill(0, 0, w, h, l(w, h));
    }
  }

  /// The PS1's 15-bit colour.
  void to15() {
    for (var i = 0; i < px.length; i++) {
      final c = px[i];
      int ch(int sh) {
        final v = ((c >> sh) & 255) >> 3;
        return (v << 3) | (v >> 2);
      }

      px[i] = 0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0);
    }
  }

  Future<ui.Image> image() => imageFromArgb(px, w * s, h * s);
}

int _mix(int a, int b, double t) {
  int ch(int sh) {
    final x = (a >> sh) & 255, y = (b >> sh) & 255;
    return (x + (y - x) * t).round().clamp(0, 255);
  }

  return 0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0);
}

/// Level 0..n-1 for [t], dithered between steps (flat bands, no blur).
int _lv(double t, double x, double y, int n) {
  final f = t.clamp(0.0, 0.999) * (n - 1);
  final i = f.floor();
  return (i + (dither(x, y, f - i) ? 1 : 0)).clamp(0, n - 1);
}

_L _base(int c) =>
    (w, h) =>
        (x, y, u) => c;

/// Painted unevenness: a few patches a step darker or lighter.
_L _mottle(double k, [int seed = 0]) =>
    (w, h) => (x, y, u) {
      final n =
          softNoise(x / 7, y / 7, seed) * 0.7 +
          hash01(x.floor(), y.floor(), seed + 1) * 0.3;
      if (n > 0.72) return shade(u, 1 - k);
      if (n < 0.2) return shade(u, 1 + k * 0.7);
      return null;
    };

/// Dirt in three flat steps where [t] (0..1) says, broken up by noise.
_L _grime(
  double Function(double x, double y, int w, int h) t, [
  int seed = 3,
]) =>
    (w, h) => (x, y, u) {
      final v = t(x, y, w, h) * (0.55 + 0.9 * softNoise(x / 5, y / 4, seed));
      final l = _lv(v, x, y, 4);
      return l == 0 ? null : _mix(u, _dirt, 0.13 * l);
    };

/// Dirt rising from the bottom edge ([k] of the height).
_L _grimeLow(double k, [int seed = 3]) =>
    _grime((x, y, w, h) => ((y / h - (1 - k)) / k).clamp(0.0, 1.0), seed);

/// Dirt in from every edge (handled things, corners).
_L _grimeEdges(double k, [int seed = 4]) => _grime((x, y, w, h) {
  final e = math.min(math.min(x, w - x), math.min(y, h - y));
  return (1 - e / (k * math.min(w, h))).clamp(0.0, 1.0) * 0.8;
}, seed);

/// Short scratches and scuffs.
_L _scuffs(
  int n,
  int seed,
  int c, {
  double y0 = 0,
  double y1 = 1,
  double len = 6,
}) => (w, h) {
  final r = math.Random(seed);
  final ls = [
    for (var i = 0; i < n; i++)
      () {
        final x = r.nextDouble() * w, y = h * (y0 + r.nextDouble() * (y1 - y0));
        final a = (r.nextDouble() - 0.5) * 0.9,
            l = len * (0.4 + r.nextDouble());
        return (x, y, x + math.cos(a) * l, y + math.sin(a) * l);
      }(),
  ];
  return (x, y, u) {
    for (final (ax, ay, bx, by) in ls) {
      if (toLine(x, y, ax, ay, bx, by) < 0.5) return _mix(u, c, 0.55);
    }
    return null;
  };
};

/// Chipped paint: [under] colour (primer, rust, bare wood) where the
/// noise is high, more of it near the edges and the bottom.
_L _chips(double k, int c, [int seed = 5]) =>
    (w, h) => (x, y, u) {
      final e =
          math.min(math.min(x, w - x), math.min(y, h - y)) / math.min(w, h);
      final n =
          softNoise(x / 3, y / 3, seed) + (0.22 - e).clamp(0.0, 0.22) * 2.4;
      if (n > 1.12 - k) return n > 1.22 - k ? shade(c, 0.85) : c;
      return null;
    };

/// A splat of paint (or a spill): a blob with droplets, drips running
/// down on walls, a glossy lit rim.
_Layer _splat(
  double cx,
  double cy,
  double r,
  int c,
  int seed, {
  bool drips = false,
  double flat = 1,
  int drops = 7,
}) {
  final rnd = math.Random(seed);
  final ds = [
    for (var i = 0; i < drops; i++)
      () {
        final a = rnd.nextDouble() * math.pi * 2;
        final d = r * (1.15 + rnd.nextDouble() * 1.2);
        return (
          cx + math.cos(a) * d,
          cy + math.sin(a) * d * flat,
          0.5 + rnd.nextDouble() * r * 0.16,
        );
      }(),
  ];
  final dr = [
    if (drips)
      for (var i = 0; i < 3; i++)
        (
          cx + (rnd.nextDouble() - 0.5) * r * 1.3,
          r * (1 + rnd.nextDouble() * 2.4),
        ),
  ];
  bool inside(double x, double y) {
    final dx = x - cx, dy = (y - cy) / flat;
    final a = math.atan2(dy, dx);
    final rr =
        r *
        (0.72 + 0.5 * softNoise(math.cos(a) * 2 + 9, math.sin(a) * 2, seed));
    if (dx * dx + dy * dy <= rr * rr) return true;
    for (final (x0, y0, rd) in ds) {
      if (inEllipse(x, y, x0, y0, rd, rd * flat)) return true;
    }
    for (final (x0, len) in dr) {
      if ((x - x0).abs() < 0.75 && y > cy && y < cy + len) return true;
      if (inEllipse(x, y, x0, cy + len, 1.1, 1.1)) return true;
    }
    return false;
  }

  return (x, y, u) {
    if (!inside(x, y)) return null;
    if (!inside(x - 1, y - 1)) return shade(c, 1.22);
    if (!inside(x + 1, y + 1)) return shade(c, 0.78);
    return c;
  };
}

/// A sticker: a [w]×[h] label turned [ang], white rim, [fill], and its
/// picture ('star', 'heart', 'eye', 'bolt', or words) in ink.
_Layer _sticker(
  double cx,
  double cy,
  double w,
  double h,
  double ang,
  int fill,
  String art, {
  int inkC = _ink,
}) {
  final cs = math.cos(-ang), sn = math.sin(-ang);
  return (x, y, under) {
    final dx = x - cx, dy = y - cy;
    final u = dx * cs - dy * sn, v = dx * sn + dy * cs;
    final ex = w / 2 - u.abs(), ey = h / 2 - v.abs();
    if (ex < 0 || ey < 0) return null;
    if (ex < 1 && ey < 1) return null; // round corners
    if (ex < 1 || ey < 1) return shade(_paper, ex < 0.5 || ey < 0.5 ? 0.86 : 1);
    final m = math.min(w, h);
    final ink = switch (art) {
      'star' => inStar(u, v, 0, 0, m * 0.36),
      'heart' => inHeart(u, v, 0, 0, m * 0.3),
      'eye' =>
        inEllipse(u, v, 0, 0, m * 0.36, m * 0.2) &&
                !inEllipse(u, v, 0, 0, m * 0.26, m * 0.12) ||
            inEllipse(u, v, 0, 0, m * 0.1, m * 0.1),
      'bolt' => inPoly(u, v, [
        (m * 0.1, -m * 0.4),
        (-m * 0.25, m * 0.05),
        (0, m * 0.05),
        (-m * 0.1, m * 0.4),
        (m * 0.25, -m * 0.05),
        (0, -m * 0.05),
      ]),
      _ => () {
        final k = math.max(0.6, (w - 3) / textCells(art));
        return textInk(
          art,
          (u + textCells(art) * k / 2) / k,
          (v + 2.5 * k) / k,
        );
      }(),
    };
    return ink ? inkC : fill;
  };
}

/// Several stickers slapped over each other ([n] in a box).
_Layer _stickerBomb(
  double x0,
  double y0,
  double bw,
  double bh,
  int n,
  int seed,
) {
  final r = math.Random(seed);
  const fills = [_pink, _lime, _cyan, _yellow, _orange, _purple, _paper, _red];
  const arts = [
    'star',
    'heart',
    'eye',
    'bolt',
    'ZAP',
    'RAD',
    'SK8',
    'NEO',
    'Y2K',
  ];
  final ls = [
    for (var i = 0; i < n; i++)
      _sticker(
        x0 + r.nextDouble() * bw,
        y0 + r.nextDouble() * bh,
        5 + r.nextDouble() * 6,
        4 + r.nextDouble() * 5,
        (r.nextDouble() - 0.5) * 0.9,
        fills[r.nextInt(fills.length)],
        arts[r.nextInt(arts.length)],
      ),
  ];
  return _stack(ls);
}

_Layer _stack(List<_Layer> ls) => (x, y, u) {
  int? out;
  var under = u;
  for (final l in ls) {
    final c = l(x, y, under);
    if (c != null) {
      under = c;
      out = c;
    }
  }
  return out;
};

/// A marker tag: leaning blocky letters [k] texels a cell, a drip or two.
_Layer _tag(
  String word,
  double x0,
  double y0,
  double k,
  int c, {
  double lean = 0.35,
}) => (x, y, u) {
  bool at(double px, double py) =>
      textInk(word, (px - x0 + (py - y0) * lean) / k, (py - y0) / k);
  if (at(x, y)) return c;
  // drips
  if (hash01(x.floor(), 11, word.length) < 0.25) {
    for (var d = 1; d < 5; d++) {
      if (at(x, y - d) && d < 2 + hash01(x.floor(), 12) * 4)
        return shade(c, 0.85);
    }
  }
  return null;
};

/// A graffiti piece: fat leaning letters in two banded colours, an ink
/// outline, a 3D block shadow, white shines, drips, on a sprayed cloud.
_Layer _piece(
  String word,
  double x0,
  double y0,
  double k,
  int top,
  int bottom,
  int cloud,
  int seed,
) {
  final wide = textCells(word) * k, high = 5 * k;
  return (x, y, u) {
    bool at(double px, double py) =>
        textInk(word, (px - x0 + (py - y0 - high) * 0.22) / k, (py - y0) / k);
    if (at(x, y)) {
      final t = (y - y0) / high;
      var c = _lv(t * 1.3 - 0.15, x, y, 3) == 0
          ? top
          : _lv(t * 1.3 - 0.15, x, y, 3) == 1
          ? _mix(top, bottom, 0.5)
          : bottom;
      final cx = (x - x0 + (y - y0 - high) * 0.22) / k, cy = (y - y0) / k;
      if (cx % 1 < 0.35 &&
          cy % 1 < 0.3 &&
          hash01(cx.floor(), cy.floor(), seed) < 0.4) {
        c = _paper;
      }
      return c;
    }
    var near = false;
    for (final (dx, dy) in const [
      (1.4, 0.0),
      (-1.4, 0.0),
      (0.0, 1.4),
      (0.0, -1.4),
      (1.0, 1.0),
      (-1.0, 1.0),
      (1.0, -1.0),
      (-1.0, -1.0),
    ]) {
      if (at(x + dx, y + dy)) {
        near = true;
        break;
      }
    }
    if (near) return _ink;
    for (var d = 1.0; d <= 3; d++) {
      if (at(x - d, y - d)) return shade(bottom, 0.42);
    }
    if (hash01(x.floor(), 31, seed) < 0.18) {
      final len = 2 + hash01(x.floor(), 32, seed) * 7;
      for (var d = 1.0; d < len; d++) {
        if (at(x, y - d)) return shade(bottom, 0.8);
      }
    }
    final cxm = x0 + wide / 2, cym = y0 + high / 2;
    final n = softNoise(x / 4, y / 4, seed);
    if (inEllipse(x, y, cxm, cym, wide * 0.58 + n * 6, high * 0.95 + n * 4)) {
      return dither(x, y, 0.85 - n * 0.4) ? cloud : null;
    }
    return null;
  };
}

/// Boards along x (or y): a dark gap, a lit bevel, end joints, grain.
_L _planks(int base, {double pw = 6, int seed = 1, bool alongY = false}) =>
    (w, h) => (x, y, u) {
      final a = alongY ? y : x, b = alongY ? x : y;
      final row = (b / pw).floor();
      final off = hash01(row, 3, seed) * 60;
      final seg = ((a + off) / 46).floor();
      final tone = const [
        0.9,
        0.96,
        1.0,
        1.05,
      ][(hash01(row, seg, seed) * 4).floor()];
      var c = shade(base, tone);
      final inB = b - row * pw;
      if (inB < 1) return shade(base, 0.6);
      if (inB < 2) c = shade(c, 1.07);
      if ((a + off) % 46 < 1) return shade(base, 0.66);
      final g = softNoise(a / 10, b * 0.9 + row * 5, seed);
      if (g > 0.66) {
        c = shade(c, 0.9);
      } else if (g < 0.2) {
        c = shade(c, 1.04);
      }
      if (hash01((a / 3).floor(), row, seed + 9) < 0.012 && inB > 2.5) {
        c = shade(base, 0.72);
      }
      return c;
    };

/// Tiles: grout lines, a lit bevel top-left, a shaded one bottom-right,
/// a glaze glint, per-tile tone, chipped corners. ([bond]: rows offset by
/// half a tile, like bricks.)
_L _tiles(
  int Function(int i, int j) colour,
  int grout, {
  double tw = 8,
  double th = 8,
  bool bond = false,
  int seed = 2,
  double chip = 0.06,
  bool glaze = true,
  double jitter = 0.06,
}) =>
    (w, h) => (x, y, u) {
      final j = (y / th).floor();
      final xo = bond && j.isOdd ? tw / 2 : 0.0;
      final i = ((x + xo) / tw).floor();
      final lx = x + xo - i * tw, ly = y - j * th;
      if (lx < 1 || ly < 1) return grout;
      var c = shade(colour(i, j), 1 - jitter / 2 + hash01(i, j, seed) * jitter);
      if (ly < 2 || lx < 2) c = shade(c, 1.08);
      if (ly > th - 1 || lx > tw - 1) c = shade(c, 0.86);
      if (glaze &&
          lx >= 2 &&
          lx < 3 &&
          ly >= 2 &&
          ly < 3 &&
          hash01(i, j, seed + 1) < 0.6) {
        c = shade(c, 1.18);
      }
      if (hash01(i, j, seed + 2) < chip && lx > tw - 2.6 && ly > th - 2.6) {
        return shade(grout, 1.12);
      }
      return c;
    };

/// A box's worth of picture in skin-local coordinates.
_L _at(_Layer l) =>
    (w, h) => l;

// ---- geometry

/// A box [w]×[h]×[d] standing on y ([x], [z] its middle), its faces in
/// skins ('side' for any face not named; 'front' is +z), turned [turnY]
/// about y and tipped [turnX] about x (about its middle). Faces in [omit]
/// are left out (hidden ones); [glow] boxes are unlit.
class _Box {
  _Box(
    this.w,
    this.h,
    this.d,
    this.x,
    this.y,
    this.z,
    String skin, {
    Map<String, String>? faces,
    this.turnY = 0,
    this.turnX = 0,
    this.omit = const {'bottom'},
    this.glow = false,
  }) : faces = {'side': skin, ...?faces};
  final double w, h, d, x, y, z, turnY, turnX;
  final Map<String, String> faces;
  final Set<String> omit;
  final bool glow;
}

class _Obj {
  _Obj(this.x, this.z, this.turn, this.boxes, {this.y = 0});
  final double x, y, z, turn;
  final List<_Box> boxes;
}

class _Skin {
  _Skin(this.w, this.h, this.layers);
  final int w, h;
  final List<_L> layers;
  int x = 0, y = 0;
}

/// A mock room: its size, shell painters, props' skins, objects, lights
/// and where the camera stands.
class _Room {
  _Room(this.id, this.label, this.w, this.d, this.h);
  final String id, label;
  final double w, d, h;
  final skins = <String, _Skin>{};
  final objs = <_Obj>[];
  final lights = <PointLight>[];
  List<_L> floor = [], back = [], left = [], right = [];
  List<_L> ceiling = [
    _base(0xFFE8E4DA),
    _mottle(0.04, 1),
    _grimeEdges(0.12, 2),
  ];
  int ambient = 0xFF5A5664, sunColor = 0xFF5A5650;
  Vector3 sun = Vector3(0.4, -0.5, 0.7);
  Vector3 eye = Vector3.zero(), at = Vector3.zero();

  /// A skin for a face [wm]×[hm] metres (sized at the props' density).
  void skin(String id, double wm, double hm, List<_L> layers) =>
      skins[id] = _Skin(
        math.max(4, (wm * _propTD).round()),
        math.max(4, (hm * _propTD).round()),
        layers,
      );

  // Shell texel coordinates for a point in the room.
  double backX(double x) => (x + w / 2) * _shellTD;
  double leftX(double z) => (d / 2 - z) * _shellTD;
  double rightX(double z) => (z + d / 2) * _shellTD;
  double wallY(double y) => (h - y) * _shellTD;
  double floorX(double x) => (x + w / 2) * _shellTD;
  double floorY(double z) => (z + d / 2) * _shellTD;
}

const _pageW = 256;

/// Packs the skins on one page (rows, tallest first); its height.
int _pack(_Room r) {
  final list = r.skins.values.toList()..sort((a, b) => b.h.compareTo(a.h));
  var x = 0, y = 0, row = 0;
  for (final s in list) {
    if (x + s.w > _pageW) {
      x = 0;
      y += row;
      row = 0;
    }
    s
      ..x = x
      ..y = y;
    x += s.w;
    row = math.max(row, s.h);
  }
  return y + row;
}

/// A grid face from [o] along [du] and [dv] (its picture upright along
/// dv), mapped to the texel box [uv] of a [pw]×[ph] page.
void _face(
  MeshBuilder b,
  Matrix4 m,
  Quaternion q,
  Vector3 o,
  Vector3 du,
  Vector3 dv,
  (double, double, double, double) uv,
  int pw,
  int ph,
) {
  final nu = math.max(1, (du.length / 0.45).ceil());
  final nv = math.max(1, (dv.length / 0.45).ceil());
  final n = q.rotated(du.cross(dv)..normalize());
  final (x0, y0, x1, y1) = uv;
  final base = <int>[];
  for (var j = 0; j <= nv; j++) {
    for (var i = 0; i <= nu; i++) {
      final a = i / nu, c = j / nv;
      final p = m.transformed3(o + du * a + dv * c);
      base.add(
        b.vertex(
          p.x,
          p.y,
          p.z,
          n.x,
          n.y,
          n.z,
          (x0 + (x1 - x0) * a) / pw,
          (y1 - (y1 - y0) * c) / ph,
        ),
      );
    }
  }
  for (var j = 0; j < nv; j++) {
    for (var i = 0; i < nu; i++) {
      final v0 = base[j * (nu + 1) + i], v1 = v0 + 1;
      final v2 = base[(j + 1) * (nu + 1) + i], v3 = v2 + 1;
      b
        ..triangle(v0, v1, v2)
        ..triangle(v1, v3, v2);
    }
  }
}

/// The props' meshes: lit and glowing.
(Mesh, Mesh) _props(_Room r, int ph) {
  final lit = MeshBuilder(), glow = MeshBuilder();
  for (final o in r.objs) {
    final qo = Quaternion.axisAngle(Vector3(0, 1, 0), o.turn);
    final mo = Matrix4.compose(Vector3(o.x, o.y, o.z), qo, Vector3.all(1));
    for (final bx in o.boxes) {
      final qb =
          Quaternion.axisAngle(Vector3(0, 1, 0), bx.turnY) *
          Quaternion.axisAngle(Vector3(1, 0, 0), bx.turnX);
      final m =
          mo *
          Matrix4.compose(
            Vector3(bx.x, bx.y + bx.h / 2, bx.z),
            qb,
            Vector3.all(1),
          );
      final q = qo * qb;
      final hx = bx.w / 2, hy = bx.h / 2, hz = bx.d / 2;
      final faces = <(String, Vector3, Vector3, Vector3)>[
        (
          'front',
          Vector3(-hx, -hy, hz),
          Vector3(bx.w, 0, 0),
          Vector3(0, bx.h, 0),
        ),
        (
          'back',
          Vector3(hx, -hy, -hz),
          Vector3(-bx.w, 0, 0),
          Vector3(0, bx.h, 0),
        ),
        (
          'right',
          Vector3(hx, -hy, hz),
          Vector3(0, 0, -bx.d),
          Vector3(0, bx.h, 0),
        ),
        (
          'left',
          Vector3(-hx, -hy, -hz),
          Vector3(0, 0, bx.d),
          Vector3(0, bx.h, 0),
        ),
        (
          'top',
          Vector3(-hx, hy, hz),
          Vector3(bx.w, 0, 0),
          Vector3(0, 0, -bx.d),
        ),
        (
          'bottom',
          Vector3(-hx, -hy, -hz),
          Vector3(bx.w, 0, 0),
          Vector3(0, 0, bx.d),
        ),
      ];
      for (final (name, origin, du, dv) in faces) {
        if (bx.omit.contains(name)) continue;
        final s = r.skins[bx.faces[name] ?? bx.faces['side']!]!;
        _face(
          bx.glow ? glow : lit,
          m,
          q,
          origin,
          du,
          dv,
          (s.x + 0.25, s.y + 0.25, s.x + s.w - 0.25, s.y + s.h - 0.25),
          _pageW,
          ph,
        );
      }
    }
  }
  return (lit.build(), glow.build());
}

/// A shell face (a wall or the floor) with its own [w]×[h] picture.
Mesh _shellFace(Vector3 o, Vector3 du, Vector3 dv) {
  final b = MeshBuilder();
  _face(
    b,
    Matrix4.identity(),
    Quaternion.identity(),
    o,
    du,
    dv,
    (0, 0, 1, 1),
    1,
    1,
  );
  return b.build();
}

// ---- rendering

class _Built {
  _Built(this.scene, this.images);
  final Scene scene;
  final List<ui.Image> images;
  void dispose() {
    for (final i in images) {
      i.dispose();
    }
  }
}

Future<_Built> _build(_Room r, FacetLook look) async {
  final s = look == FacetLook.ps1 ? 1 : 4;
  final images = <ui.Image>[];
  Future<Surface> tex(int w, int h, List<_L> layers, {bool lit = true}) async {
    final t = _Tex(w, h, s)..paint(layers);
    if (s == 1) t.to15();
    final img = await t.image();
    images.add(img);
    return Surface(texture: img, lit: lit);
  }

  final scene = Scene(
    sky: 0xFF101018,
    ambient: r.ambient,
    sunColor: r.sunColor,
    sunDirection: r.sun.clone(),
    fogNear: 60,
    fogFar: 90,
    lights: [
      for (final l in r.lights)
        PointLight(
          position: l.position.clone(),
          color: l.color,
          range: l.range,
          intensity: l.intensity,
        ),
    ],
  );
  final w = r.w, d = r.d, h = r.h;
  final tw = (w * _shellTD).round(), td = (d * _shellTD).round();
  final th = (h * _shellTD).round();
  scene.root
    ..add(
      Node(
        name: 'floor',
        mesh: _shellFace(
          Vector3(-w / 2, 0, d / 2),
          Vector3(w, 0, 0),
          Vector3(0, 0, -d),
        ),
        material: await tex(tw, td, r.floor),
        layer: -2,
      ),
    )
    ..add(
      Node(
        name: 'back',
        mesh: _shellFace(
          Vector3(-w / 2, 0, -d / 2),
          Vector3(w, 0, 0),
          Vector3(0, h, 0),
        ),
        material: await tex(tw, th, r.back),
        layer: -1,
      ),
    )
    ..add(
      Node(
        name: 'left',
        mesh: _shellFace(
          Vector3(-w / 2, 0, d / 2),
          Vector3(0, 0, -d),
          Vector3(0, h, 0),
        ),
        material: await tex(td, th, r.left),
        layer: -1,
      ),
    )
    ..add(
      Node(
        name: 'ceiling',
        mesh: _shellFace(
          Vector3(-w / 2, h, -d / 2),
          Vector3(w, 0, 0),
          Vector3(0, 0, d),
        ),
        material: await tex(tw, td, r.ceiling),
        layer: -1,
      ),
    )
    ..add(
      Node(
        name: 'front',
        mesh: _shellFace(
          Vector3(w / 2, 0, d / 2),
          Vector3(-w, 0, 0),
          Vector3(0, h, 0),
        ),
        material: await tex(tw, th, r.right),
        layer: -1,
      ),
    )
    ..add(
      Node(
        name: 'right',
        mesh: _shellFace(
          Vector3(w / 2, 0, -d / 2),
          Vector3(0, 0, d),
          Vector3(0, h, 0),
        ),
        material: await tex(td, th, r.right),
        layer: -1,
      ),
    );
  final ph = _pack(r);
  final page = _Tex(_pageW, ph, s);
  for (final sk in r.skins.values) {
    for (final l in sk.layers) {
      page.fill(sk.x, sk.y, sk.w, sk.h, l(sk.w, sk.h));
    }
  }
  if (s == 1) page.to15();
  final img = await page.image();
  images.add(img);
  final (lit, glow) = _props(r, ph);
  scene.root
    ..add(
      Node(
        name: 'props',
        mesh: lit,
        material: Surface(texture: img),
        sortGroup: 1,
      ),
    )
    ..add(
      Node(
        name: 'glow',
        mesh: glow,
        material: Surface(texture: img, lit: false),
        sortGroup: 1,
      ),
    );
  return _Built(scene, images);
}

Camera _camera(_Room r, [double yawOff = 0]) {
  final v = r.at - r.eye;
  return Camera(
    position: r.eye.clone(),
    yaw: math.atan2(-v.x, -v.z) + yawOff,
    pitch: math.atan2(v.y, math.sqrt(v.x * v.x + v.z * v.z)),
    fov: 66,
    near: 0.05,
  );
}

Future<ui.Image> _shot(
  Renderer ren,
  _Room r,
  FacetLook look,
  int w,
  int h,
) async {
  final b = await _build(r, look);
  final pr = ui.PictureRecorder();
  ren.paint(
    ui.Canvas(pr),
    ui.Size(w.toDouble(), h.toDouble()),
    b.scene,
    _camera(r),
    look.render.copyWith(fog: false),
  );
  final pic = pr.endRecording();
  final img = await pic.toImage(w, h);
  pic.dispose();
  ren.clearCache();
  b.dispose();
  return img;
}

/// The share of drawn pixels the painter's order gets wrong against a
/// depth buffer (more than 2 cm behind the nearest), at [yawOff].
Future<double> _zCheck(Renderer ren, _Room r, double yawOff) async {
  const w = 480, h = 270;
  final b = await _build(r, FacetLook.clean);
  ren.keepOrder = true;
  final pr = ui.PictureRecorder();
  ren.paint(
    ui.Canvas(pr),
    const ui.Size(480, 270),
    b.scene,
    _camera(r, yawOff),
    RenderOptions.clean.copyWith(fog: false),
  );
  pr.endRecording().dispose();
  final tris = ren.lastOrder;
  ren
    ..keepOrder = false
    ..clearCache();
  b.dispose();
  final topD = Float64List(w * h)..fillRange(0, w * h, double.nan);
  final near = Float64List(w * h)..fillRange(0, w * h, double.infinity);
  for (final t in tris) {
    final xy = t.xy, z = t.z;
    final x0 = math.max(0, [xy[0], xy[2], xy[4]].reduce(math.min).floor());
    final x1 = math.min(w - 1, [xy[0], xy[2], xy[4]].reduce(math.max).ceil());
    final y0 = math.max(0, [xy[1], xy[3], xy[5]].reduce(math.min).floor());
    final y1 = math.min(h - 1, [xy[1], xy[3], xy[5]].reduce(math.max).ceil());
    final ax = xy[0],
        ay = xy[1],
        bx = xy[2],
        by = xy[3],
        cx = xy[4],
        cy = xy[5];
    final den = (by - cy) * (ax - cx) + (cx - bx) * (ay - cy);
    if (den.abs() < 1e-9) continue;
    final wa = 1 / -z[0], wb = 1 / -z[1], wc = 1 / -z[2];
    for (var py = y0; py <= y1; py++) {
      for (var px = x0; px <= x1; px++) {
        final fx = px + 0.5, fy = py + 0.5;
        final l0 = ((by - cy) * (fx - cx) + (cx - bx) * (fy - cy)) / den;
        final l1 = ((cy - ay) * (fx - cx) + (ax - cx) * (fy - cy)) / den;
        final l2 = 1 - l0 - l1;
        if (l0 < 0 || l1 < 0 || l2 < 0) continue;
        final depth = 1 / (l0 * wa + l1 * wb + l2 * wc);
        final k = py * w + px;
        topD[k] = depth;
        if (depth < near[k]) near[k] = depth;
      }
    }
  }
  var bad = 0, all = 0;
  final mask = Uint32List(w * h);
  for (var k = 0; k < w * h; k++) {
    if (topD[k].isNaN) continue;
    all++;
    final g = (255 - near[k] * 40).clamp(40, 255).round();
    mask[k] = 0xFF000000 | g << 16 | g << 8 | g;
    if (topD[k] - near[k] > 0.02) {
      bad++;
      mask[k] = 0xFFFF2020;
    }
  }
  if (_zOut.isNotEmpty) {
    Directory(_zOut).createSync(recursive: true);
    final img = await imageFromArgb(mask, w, h);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$_zOut/${r.id}_${yawOff.toStringAsFixed(2)}.png')
        .writeAsBytesSync(png!.buffer.asUint8List());
    img.dispose();
  }
  return all == 0 ? 0 : bad / all;
}

TextPainter _text(String s, double size, [int c = 0xFFF2F2F4]) => TextPainter(
  text: TextSpan(
    text: s,
    style: TextStyle(fontFamily: 'Inter', fontSize: size, color: ui.Color(c)),
  ),
  textDirection: ui.TextDirection.ltr,
)..layout();

Future<void> _png(ui.Image img, String name) async {
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  final f = File('$_out/$name');
  await f.writeAsBytes(png!.buffer.asUint8List());
  // ignore: avoid_print
  print('wrote ${f.path}');
}

/// One room's picture: PS1 and clean side by side, named.
Future<ui.Image> _roomSheet(Renderer ren, _Room r, String note) async {
  const cw = 960, ch = 540, gap = 8, head = 34;
  final rec = ui.PictureRecorder();
  final c = ui.Canvas(rec)
    ..drawRect(
      const ui.Rect.fromLTWH(0, 0, cw * 2 + gap + 0.0, ch + head + 0.0),
      ui.Paint()..color = const ui.Color(0xFF16141C),
    );
  _text(r.label, 20).paint(c, const ui.Offset(8, 5));
  _text(note, 14, 0xFFA8A4B4).paint(c, const ui.Offset(560, 9));
  for (final (i, look) in [FacetLook.ps1, FacetLook.clean].indexed) {
    final img = await _shot(ren, r, look, cw, ch);
    final x = i * (cw + gap) + 0.0;
    c.drawImage(img, ui.Offset(x, head + 0.0), ui.Paint());
    _text(look.label, 15).paint(c, ui.Offset(x + 8, head + 6.0));
    img.dispose();
  }
  return rec.endRecording().toImage(cw * 2 + gap, ch + head);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('room style mocks', () async {
    final l = FontLoader('Inter');
    final f = [
      File('/usr/share/fonts/opentype/inter/Inter-Regular.otf'),
      File('C:/Windows/Fonts/segoeui.ttf'),
    ].firstWhere((f) => f.existsSync(), orElse: () => File(''));
    if (f.path.isNotEmpty) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
    await l.load();
    Directory(_out).createSync(recursive: true);
    final rooms = [
      _bedroom(),
      _kitchen(),
      _garage(),
    ].where((r) => _only.isEmpty || r.id == _only).toList();
    final ren = Renderer();
    final sheets = <ui.Image>[];
    for (final r in rooms) {
      final checks = [
        for (final yaw in const [0.0, -0.35, 0.35]) await _zCheck(ren, r, yaw),
      ];
      final note =
          'depth-buffer check, 3 angles: '
          '${checks.map((c) => '${(c * 100).toStringAsFixed(2)}%').join(' / ')} pixels off';
      // ignore: avoid_print
      print('${r.id}: $note');
      final img = await _roomSheet(ren, r, note);
      await _png(img, 'room_mock_${r.id}.png');
      if (_only.isNotEmpty) await _png(img, 'style_progress.png');
      sheets.add(img);
    }
    if (_only.isEmpty) {
      final w = sheets.first.width,
          h = sheets.fold(0, (a, s) => a + s.height + 6);
      final rec = ui.PictureRecorder();
      final c = ui.Canvas(rec);
      var y = 0.0;
      for (final s in sheets) {
        c.drawImage(s, ui.Offset(0, y), ui.Paint());
        y += s.height + 6;
      }
      final all = await rec.endRecording().toImage(w, h);
      await _png(all, 'style_mocks.png');
      all.dispose();
    }
    for (final s in sheets) {
      s.dispose();
    }
  }, timeout: const Timeout(Duration(minutes: 20)));
}

// ---- shared skins

/// Painted wood (a board, a frame): grain along its length.
List<_L> _woodSkin(int c, {int seed = 1, bool alongY = false}) => [
  _base(c),
  _planks(c, pw: 7, seed: seed, alongY: alongY),
  _grimeEdges(0.2, seed),
];

/// Beat-up painted metal: banded paint, chips to primer and rust, dents,
/// scuffs, dirt low down.
List<_L> _metalSkin(int c, {int seed = 7, double wear = 0.25}) => [
  _base(c),
  (w, h) =>
      (x, y, u) => shade(c, const [1.08, 1.0, 0.94][_lv(y / h, x, y, 3)]),
  _mottle(0.05, seed),
  _chips(wear, _primer, seed),
  _chips(wear * 0.55, _rust, seed + 1),
  _scuffs(6, seed, _paper, len: 5),
  _grimeLow(0.3, seed),
];

/// Fabric: a weave of dithered specks, seams, stains.
List<_L> _fabricSkin(int c, {int seed = 9, bool rib = false}) => [
  _base(c),
  (w, h) => (x, y, u) {
    if (rib && x.floor() % 3 == 0) return shade(u, 0.9);
    return hash01(x.floor(), y.floor(), seed) < 0.18 ? shade(u, 0.92) : null;
  },
  _mottle(0.06, seed),
  _grimeEdges(0.25, seed),
];

/// A dark screen with scanlines, glowing ([pic] draws on it).
List<_L> _screenSkin(int bg, _Layer pic) => [
  _base(bg),
  _at(pic),
  (w, h) =>
      (x, y, u) => y.floor().isOdd ? shade(u, 0.78) : null,
  (w, h) => (x, y, u) {
    final e = math.min(math.min(x, w - x), math.min(y, h - y));
    return e < 1.5 ? shade(u, 0.7) : null;
  },
];

/// A poster: paper, a picture, tape at the corners, a dog-eared corner.
List<_L> _posterSkin(int paper, _Layer pic, {int seed = 1}) => [
  _base(paper),
  _at(pic),
  (w, h) =>
      (x, y, u) =>
          dither(x, y, 0.5) &&
              hash01(x.floor() ~/ 2, y.floor() ~/ 2, seed) < 0.12
          ? shade(u, 0.92)
          : null,
  (w, h) => (x, y, u) {
    final tape = (x < 3 || x > w - 3) && (y < 2 || y > h - 2);
    if (tape) return _mix(u, 0xFFEFE6B0, 0.7);
    if (x > w - 4 && y > h - 4 && (w - x) + (h - y) < 4)
      return shade(paper, 0.7);
    return null;
  },
  _grimeEdges(0.15, seed),
];

// ---- room 1: the skater's bedroom

_Room _bedroom() {
  final r = _Room('bedroom', "Skater's bedroom", 4.4, 3.6, 2.6);
  const wall = 0xFF4F9A94, accent = 0xFF6B4FA8, wood = 0xFFB0784A;
  r
    ..ambient = 0xFF56506A
    ..sunColor = 0xFF6A5048
    ..sun = Vector3(-0.2, -0.45, 0.9)
    ..eye = Vector3(1.55, 1.6, 1.5)
    ..at = Vector3(-1.0, 0.75, -1.3);
  r.lights.addAll([
    PointLight(
      position: Vector3(-1.95, 1.5, -0.45),
      color: 0xFFFF9AC8,
      range: 4.5,
      intensity: 1.3,
    ),
    PointLight(
      position: Vector3(1.15, 1.5, -1.4),
      color: 0xFFFFB070,
      range: 3.5,
      intensity: 0.9,
    ),
    PointLight(
      position: Vector3(0.2, 0.8, -1.1),
      color: 0xFF70C8FF,
      range: 2.2,
      intensity: 0.8,
    ),
  ]);

  // Floor: worn boards, a round Y2K rug, a spilled can of lime paint.
  final rx = r.floorX(0.05), ry = r.floorY(0.15);
  r.floor = [
    _base(wood),
    _planks(wood, pw: 6, seed: 4),
    _grime((x, y, w, h) => (1 - math.min(x, y) / 14).clamp(0.0, 1.0) * 0.7, 6),
    _scuffs(14, 3, 0xFFE8C8A0, len: 7),
    _at((x, y, u) {
      final dx = (x - rx) / 24, dy = (y - ry) / 24;
      final rr = math.sqrt(dx * dx + dy * dy);
      if (rr > 1) return null;
      final pile = hash01(x.floor(), y.floor(), 77) < 0.2 ? 0.92 : 1.0;
      int c;
      if (rr > 0.93) {
        c = (x.floor() + y.floor()).isEven ? _paper : _ink;
      } else if (rr > 0.8) {
        c = _pink;
      } else if (rr > 0.66) {
        c = ((math.atan2(dy, dx) * 6 / math.pi).floor()).isEven ? _ink : _paper;
      } else if (inStar(x, y, rx, ry, 12, turn: 0.2)) {
        c = _purple;
      } else {
        c = _lime;
      }
      return shade(c, pile);
    }),
    _at(
      _splat(r.floorX(-1.6), r.floorY(1.15), 6, _lime, 21, flat: 0.8, drops: 4),
    ),
  ];

  // Walls: teal plaster, the left an accent purple with a sprayed piece.
  List<_L> plaster(int c, int seed) => [
    _base(c),
    _mottle(0.04, seed),
    (w, h) =>
        (x, y, u) => y > h - 3 ? shade(c, y > h - 1 ? 0.55 : 0.7) : null,
    _grimeLow(0.18, seed),
    _scuffs(10, seed, _ink, y0: 0.55, y1: 0.85, len: 4),
  ];
  r.back = [
    ...plaster(wall, 2),
    _at(_stickerBomb(r.backX(-1.9), r.wallY(1.95), 46, 18, 22, 5)),
    _at(_tag('SK8', r.backX(-0.2), r.wallY(1.15), 2, _pink)),
    _at(
      _splat(r.backX(0.55), r.wallY(0.45), 3, _cyan, 8, drips: true, drops: 5),
    ),
    _grime((x, y, w, h) {
      // a rain streak under the window
      final c = r.backX(1.15);
      return (x - c).abs() < 6 && y > r.wallY(1.0) && y < r.wallY(0.4)
          ? (1 - (x - c).abs() / 6) * 0.6
          : 0;
    }, 9),
  ];
  r.left = [
    ...plaster(accent, 3),
    _at(_piece('RAD', r.leftX(0.4), r.wallY(2.3), 3.9, _lime, _cyan, _pink, 4)),
    _at(_stickerBomb(r.leftX(0.9), r.wallY(0.95), 22, 10, 7, 12)),
  ];
  r.right = plaster(wall, 4);

  // Skins.
  r
    ..skin('pallet', 1.0, 0.12, [
      ..._woodSkin(0xFFC8A070, seed: 3),
      (w, h) =>
          (x, y, u) => (x % 10) > 7 ? shade(0xFF3A2A20, 1) : null,
    ])
    ..skin('palletTop', 1.0, 0.5, _woodSkin(0xFFC8A070, seed: 4, alongY: true))
    ..skin('sheet', 1.0, 0.5, [
      _base(0xFF2A3A7A),
      _mottle(0.06, 3),
      (w, h) => (x, y, u) {
        final cx = (x / 8).floor() * 8 + 4.0, cy = (y / 8).floor() * 8 + 4.0;
        return inStar(x, y, cx, cy, 2.6, turn: hash01(cx.floor(), cy.floor()))
            ? _yellow
            : null;
      },
    ])
    ..skin('mattress', 1.0, 0.2, [
      _base(_paper),
      (w, h) =>
          (x, y, u) => x.floor() % 4 < 2 ? 0xFF9AB4E0 : null,
      _grimeLow(0.4),
    ])
    ..skin('pillow', 0.5, 0.4, [
      ..._fabricSkin(_paper, seed: 4),
      _at(_sticker(10, 8, 9, 7, 0.1, _pink, 'heart')),
    ])
    ..skin('blanket', 0.6, 0.6, [
      _base(_pink),
      (w, h) =>
          (x, y, u) =>
              ((x / 4).floor() + (y / 4).floor()).isEven ? 0xFFE04890 : null,
      (w, h) =>
          (x, y, u) => (x - y).abs() % 12 < 2 ? _lime : null,
      _mottle(0.07, 8),
    ])
    ..skin('crate', 0.36, 0.3, [
      _base(0xFFE05030),
      (w, h) =>
          (x, y, u) =>
              x % 4 > 1.2 &&
                  y % 4 > 1.2 &&
                  x > 1.5 &&
                  x < w - 1.5 &&
                  y > 3 &&
                  y < h - 1.5
              ? 0xFF3A1410
              : null,
      _grimeEdges(0.3),
    ])
    ..skin('crtSide', 0.4, 0.4, [
      _base(0xFF6AB4E8),
      (w, h) =>
          (x, y, u) => shade(u, const [1.12, 1.0, 0.9][_lv(y / h, x, y, 3)]),
      (w, h) =>
          (x, y, u) =>
              (y % 3 < 1 && x > 3 && x < w - 3 && y < 7) ? shade(u, 0.7) : null,
      _at(_sticker(10, 11, 8, 6, -0.2, _yellow, 'ZAP')),
    ])
    ..skin('crtFront', 0.46, 0.38, [
      _base(0xFF5AA0D8),
      (w, h) =>
          (x, y, u) => y > h - 4 && x > w - 10 && x % 3 < 1.5 ? _ink : null,
      (w, h) =>
          (x, y, u) => inEllipse(x, y, 4, h - 2.5, 1.2, 1.2) ? _lime : null,
    ])
    ..skin(
      'crtScreen',
      0.34,
      0.26,
      _screenSkin(0xFF20306A, (x, y, u) {
        if (y > 7 + x * 0.25) return x < 6 ? 0xFF4A8A3A : 0xFFC8C8D0; // ramp
        if (inEllipse(x, y, 9, 5, 1.3, 2.2)) return _pink; // the skater
        if (textInk('X4', x - 1, y - 1)) return _yellow;
        return y < 4 ? 0xFF6A50C8 : null;
      }),
    )
    ..skin('console', 0.25, 0.2, [
      _base(0xFF8C8C9A),
      _at(_sticker(5, 4, 6, 4, 0, _purple, 'NEO')),
    ])
    ..skin('lampShade', 0.32, 0.28, [
      _base(0xFFFFB8D8),
      (w, h) =>
          (x, y, u) => x.floor() % 4 == 0 ? 0xFFE07AA8 : null,
      (w, h) =>
          (x, y, u) => y < 1.5 || y > h - 1.5 ? 0xFFC85A90 : null,
    ])
    ..skin('steel', 0.1, 0.4, _metalSkin(0xFF4A4A56, seed: 3, wear: 0.1))
    ..skin('cinder', 0.4, 0.2, [
      _base(0xFF9A9894),
      _mottle(0.06, 5),
      (w, h) =>
          (x, y, u) =>
              hash01(x.floor(), y.floor(), 5) < 0.12 ? shade(u, 0.86) : null,
      (w, h) =>
          (x, y, u) => y.floor() == (h / 2).floor() ? shade(u, 0.75) : null,
      _grimeEdges(0.3, 2),
    ])
    ..skin('doorTop', 1.2, 0.6, [
      _base(0xFF5AC8B4),
      _mottle(0.05, 2),
      _chips(0.2, 0xFFB08050, 3),
      _at(_stickerBomb(4, 4, 36, 14, 9, 33)),
      _at(_splat(30, 18, 3, _orange, 4)),
    ])
    ..skin('can', 0.07, 0.2, [
      _base(_pink),
      (w, h) =>
          (x, y, u) => y < 2 ? _chrome : (y > h - 1 ? 0xFF8A8A96 : null),
      (w, h) =>
          (x, y, u) => y > 3 && y < 5 ? _ink : null,
    ])
    ..skin('can2', 0.07, 0.2, [
      _base(_lime),
      (w, h) =>
          (x, y, u) => y < 2 ? _chrome : (y > h - 1 ? 0xFF8A8A96 : null),
      (w, h) =>
          (x, y, u) => y > 3 && y < 5 ? _ink : null,
    ])
    ..skin('deckEnd', 0.21, 0.1, [_base(_ink), _mottle(0.08, 4)])
    ..skin('deck1', 0.21, 0.6, [
      _base(_yellow),
      (w, h) =>
          (x, y, u) => (x + y * 0.6) % 8 < 3 ? _red : null,
      (w, h) =>
          (x, y, u) =>
              textInk('RAD', y / 2.2 - 1, (w - x) / 1.6 - 0.2) ? _ink : null,
      _scuffs(8, 2, _paper),
    ])
    ..skin('deck2', 0.21, 0.6, [
      _base(_purple),
      (w, h) =>
          (x, y, u) => inStar(x, y, w / 2, h * 0.35, 6) ? _lime : null,
      (w, h) =>
          (x, y, u) => inHeart(x, y, w / 2, h * 0.72, 4) ? _pink : null,
      _scuffs(10, 4, _paper),
    ])
    ..skin('deck3', 0.21, 0.6, [
      _base(_cyan),
      (w, h) => (x, y, u) {
        final f = softNoise(x / 3, y / 5, 3);
        return y > h * (0.45 + f * 0.3)
            ? (y > h * (0.6 + f * 0.3) ? _red : _orange)
            : null;
      },
      _scuffs(14, 6, _paper),
    ])
    ..skin('frameWood', 0.1, 1.0, _woodSkin(0xFFE8E0D0, seed: 6, alongY: true))
    ..skin('sky', 0.9, 0.95, [
      (w, h) => (x, y, u) {
        const bands = [
          0xFF5A3C9A,
          0xFF9A4AB0,
          0xFFE0609A,
          0xFFFF9A6A,
          0xFFFFC870,
        ];
        return bands[_lv(y / h * 1.15, x, y, 5)];
      },
      (w, h) => (x, y, u) {
        final bw = (x / 5).floor();
        final top = h * (0.55 + hash01(bw, 1, 4) * 0.3);
        if (y < top) return null;
        final lit =
            x % 5 > 1 &&
            x % 5 < 3 &&
            y.floor() % 3 == 0 &&
            hash01(x.floor(), y.floor(), 2) < 0.4;
        return lit ? _yellow : 0xFF2A1E44;
      },
      (w, h) =>
          (x, y, u) =>
              inEllipse(x, y, w * 0.7, h * 0.3, 4, 4) ? 0xFFFFF0B0 : null,
    ])
    ..skin('curtain', 0.3, 1.2, [
      ..._fabricSkin(_orange, seed: 3, rib: true),
      (w, h) =>
          (x, y, u) => (x % 6 < 1) ? shade(u, 0.78) : null,
    ])
    ..skin('vinyl', 0.8, 0.25, [
      _base(_lime),
      (w, h) =>
          (x, y, u) => shade(u, const [1.1, 1.0, 0.88][_lv(y / h, x, y, 3)]),
      (w, h) =>
          (x, y, u) => x.floor() % 10 == 0 ? shade(u, 0.7) : null,
      _mottle(0.06, 2),
    ])
    ..skin(
      'posterA',
      0.5,
      0.7,
      _posterSkin(_paper, (x, y, u) {
        if (textInk('ZAP', (x - 1) / 1.1, (y - 2) / 1.1)) return _ink;
        if (inStar(x, y, 10, 16, 7, turn: 0.3)) return _pink;
        if (y > 23 && dither(x, y, (y - 23) / 6)) return _purple;
        return null;
      }),
    )
    ..skin(
      'posterB',
      0.6,
      0.45,
      _posterSkin(_yellow, (x, y, u) {
        if (textInk('NEO', (x - 1) / 1.3, (y - 2) / 1.3)) return _ink;
        if (inEllipse(x, y, 17, 12, 5, 4)) return _cyan;
        if (y > 14 && x % 4 < 2) return _orange;
        return null;
      }, seed: 3),
    )
    ..skin('wheel', 0.06, 0.06, [_base(_paper)]);

  // Objects.
  r.objs.addAll([
    // bed: two pallets, a mattress, pillow and blanket
    _Obj(-1.13, -1.27, 0, [
      _Box(2.0, 0.12, 1.0, 0, 0, 0, 'pallet', faces: {'top': 'palletTop'}),
      _Box(2.0, 0.12, 1.0, 0, 0.12, 0, 'pallet', faces: {'top': 'palletTop'}),
      _Box(1.94, 0.18, 0.94, 0, 0.24, 0, 'mattress', faces: {'top': 'sheet'}),
      _Box(0.45, 0.12, 0.74, -0.7, 0.42, 0, 'pillow', turnY: 0.06),
      _Box(1.05, 0.06, 0.98, 0.42, 0.42, 0.02, 'blanket', turnY: 0.05),
    ]),
    // milk crate, CRT, console
    _Obj(0.2, -1.55, 0.12, [
      _Box(0.4, 0.32, 0.4, 0, 0, 0, 'crate'),
      _Box(
        0.46,
        0.38,
        0.42,
        0,
        0.32,
        0,
        'crtSide',
        faces: {'front': 'crtFront'},
      ),
      _Box(
        0.34,
        0.26,
        0.012,
        0,
        0.405,
        0.21 + 0.008 + 0.006,
        'crtScreen',
        glow: true,
        omit: const {'back', 'bottom'},
      ),
      _Box(0.26, 0.06, 0.2, 0.45, 0, 0.12, 'console'),
    ]),
    // floor lamp
    _Obj(-1.97, -0.5, 0, [
      _Box(0.26, 0.04, 0.26, 0, 0, 0, 'steel'),
      _Box(
        0.03,
        1.32,
        0.03,
        0,
        0.04,
        0,
        'steel',
        omit: const {'bottom', 'top'},
      ),
      _Box(0.34, 0.3, 0.34, 0, 1.36, 0, 'lampShade', glow: true),
    ]),
    // desk: an old painted door on cinder blocks, spray cans
    _Obj(-1.88, 0.85, 0, [
      _Box(0.4, 0.2, 0.2, 0, 0, -0.42, 'cinder', turnY: math.pi / 2),
      _Box(0.4, 0.2, 0.2, 0, 0.2, -0.42, 'cinder', turnY: math.pi / 2),
      _Box(0.4, 0.2, 0.2, 0, 0.4, -0.42, 'cinder', turnY: math.pi / 2),
      _Box(0.4, 0.2, 0.2, 0, 0, 0.42, 'cinder', turnY: math.pi / 2),
      _Box(0.4, 0.2, 0.2, 0, 0.2, 0.42, 'cinder', turnY: math.pi / 2),
      _Box(0.4, 0.2, 0.2, 0, 0.4, 0.42, 'cinder', turnY: math.pi / 2),
      _Box(0.6, 0.04, 1.2, 0, 0.6, 0, 'doorTop', faces: {'top': 'doorTop'}),
      _Box(0.07, 0.2, 0.07, 0.05, 0.64, -0.3, 'can'),
      _Box(0.07, 0.2, 0.07, 0.12, 0.64, -0.18, 'can2', turnY: 0.4),
    ]),
    // three decks on the wall
    for (final (i, z) in [0.55, 0.85, 1.15].indexed)
      _Obj(-2.2 + 0.012 + 0.009, z, math.pi / 2, [
        _Box(
          0.21,
          0.6,
          0.018,
          0,
          0,
          0,
          'deck${i + 1}',
          faces: {'side': 'deckEnd', 'front': 'deck${i + 1}'},
        ),
        _Box(0.15, 0.08, 0.018, 0, 0.6, 0, 'deckEnd', omit: const <String>{}),
        _Box(0.15, 0.08, 0.018, 0, -0.08, 0, 'deckEnd', omit: const <String>{}),
      ], y: 1.35),
    // window on the back wall: frame, mullions, sky, curtains
    _Obj(1.15, -1.8, 0, [
      _Box(
        0.9,
        0.95,
        0.01,
        0,
        1.08,
        0.01 + 0.005,
        'sky',
        glow: true,
        omit: const {'back', 'bottom'},
      ),
      _Box(1.02, 0.06, 0.06, 0, 1.02, 0.04, 'frameWood', omit: const {'back'}),
      _Box(1.02, 0.06, 0.06, 0, 2.03, 0.04, 'frameWood', omit: const {'back'}),
      _Box(
        0.06,
        0.95,
        0.06,
        -0.48,
        1.08,
        0.04,
        'frameWood',
        omit: const {'back', 'bottom', 'top'},
      ),
      _Box(
        0.06,
        0.95,
        0.06,
        0.48,
        1.08,
        0.04,
        'frameWood',
        omit: const {'back', 'bottom', 'top'},
      ),
      _Box(
        0.04,
        0.95,
        0.02,
        0,
        1.08,
        0.04,
        'frameWood',
        omit: const {'back', 'bottom', 'top'},
      ),
      _Box(0.3, 1.25, 0.05, -0.68, 0.9, 0.06, 'curtain', omit: const {'back'}),
      _Box(0.3, 1.25, 0.05, 0.68, 0.9, 0.06, 'curtain', omit: const {'back'}),
    ]),
    // beanbag
    _Obj(1.35, -0.75, -0.5, [
      _Box(0.8, 0.22, 0.8, 0, 0, 0, 'vinyl'),
      _Box(0.68, 0.14, 0.58, 0, 0.22, 0.09, 'vinyl'),
      _Box(0.7, 0.3, 0.18, 0, 0.22, -0.3, 'vinyl'),
    ]),
    // a board on the floor
    _Obj(0.1, 0.95, 0.5, [
      _Box(0.8, 0.02, 0.21, 0, 0.06, 0, 'deck2', faces: {'top': 'deck2'}),
      for (final (x, z) in const [
        (-0.28, -0.08),
        (-0.28, 0.08),
        (0.28, -0.08),
        (0.28, 0.08),
      ])
        _Box(0.05, 0.05, 0.04, x, 0, z, 'wheel'),
    ]),
    // posters, a little proud of the walls
    _Obj(-0.2, -1.8 + 0.01 + 0.006, 0, [
      _Box(0.5, 0.7, 0.012, 0, 1.25, 0, 'posterA', omit: const {'back'}),
    ]),
    _Obj(-2.2 + 0.01 + 0.006, -1.2, math.pi / 2, [
      _Box(0.6, 0.45, 0.012, 0, 1.0, 0, 'posterB', omit: const {'back'}),
    ]),
  ]);
  return r;
}

// ---- room 2: the kitchen

_Room _kitchen() {
  final r = _Room('kitchen', 'Kitchen (real tiles)', 4.0, 3.4, 2.5);
  const cream = 0xFFEDE2C4, mint = 0xFF7CC8A8;
  r
    ..ambient = 0xFF5E5A66
    ..sunColor = 0xFF5A5448
    ..sun = Vector3(0.5, -0.6, -0.6)
    ..eye = Vector3(1.6, 1.5, 1.4)
    ..at = Vector3(-0.7, 0.6, -1.4);
  r.lights.addAll([
    PointLight(
      position: Vector3(0.6, 1.8, 0.35),
      color: 0xFFFFD090,
      range: 4.5,
      intensity: 1.35,
    ),
    PointLight(
      position: Vector3(-0.3, 1.45, -1.45),
      color: 0xFFB8F0FF,
      range: 2.4,
      intensity: 0.8,
    ),
    PointLight(
      position: Vector3(1.0, 1.0, -1.3),
      color: 0xFFFF7040,
      range: 1.6,
      intensity: 0.6,
    ),
  ]);

  // Floor: cream glazed tiles, a terracotta border, grout dirtier by the walls.
  r.floor = [
    _tiles(
      (i, j) => i == 0 || j == 0 || (i + j) % 7 == 0 ? 0xFFC8643E : 0xFFF0E2C0,
      0xFF8C8270,
      tw: 8,
      th: 8,
      chip: 0.07,
    ),
    _grime((x, y, w, h) {
      final e = math.min(x, y);
      final inGrout = x % 8 < 1 || y % 8 < 1;
      return ((1 - e / 30).clamp(0.0, 1.0) * 0.6 + (inGrout ? 0.25 : 0)).clamp(
        0.0,
        1.0,
      );
    }, 4),
    _at(
      _splat(
        r.floorX(0.2),
        r.floorY(0.9),
        4,
        0xFFF4F0E8,
        31,
        flat: 0.8,
        drops: 3,
      ),
    ),
    _at(
      _splat(
        r.floorX(1.05),
        r.floorY(-0.55),
        2.5,
        0xFF9A3A20,
        32,
        flat: 0.8,
        drops: 4,
      ),
    ),
  ];

  // Back wall: cream plaster, a subway-tile splashback (running bond,
  // bigger than life so it reads), grease behind the stove.
  final sb0 = r.wallY(1.5), sb1 = r.wallY(0.88);
  r.back = [
    _base(cream),
    _mottle(0.04, 3),
    (w, h) {
      final t = _tiles(
        (i, j) => 0xFFE4F4EC,
        0xFFA8B4AC,
        tw: 8,
        th: 4,
        bond: true,
        chip: 0.04,
      )(w, h);
      return (x, y, u) => y >= sb0 && y < sb1 ? t(x, y - sb0, u) : null;
    },
    _grime((x, y, w, h) {
      final c = r.backX(1.0);
      return inEllipse(x, y, c, r.wallY(1.2), 11, 7) ? 0.5 : 0;
    }, 7),
    _at(_sticker(r.backX(-0.35), r.wallY(1.25), 7, 6, 0.2, _lime, 'star')),
    _at(_tag('YO', r.backX(-1.75), r.wallY(2.2), 1.6, _ink)),
    _grimeLow(0.15),
  ];
  // Left wall: Y2K bubble wallpaper (hand-painted repeat, a little off
  // register), a lighter patch where a picture hung.
  r.left = [
    _base(0xFFF6E8A8),
    (w, h) => (x, y, u) {
      final cx = (x / 12).floor() * 12 + 6.0, cy = (y / 12).floor() * 12 + 6.0;
      final odd = ((x / 12).floor() + (y / 12).floor()).isOdd;
      if (inEllipse(x, y, cx, cy, 4.2, 4.2) &&
          !inEllipse(x, y, cx + 0.8, cy - 0.8, 2.2, 2.2)) {
        return odd ? _orange : 0xFF3AB8B0;
      }
      if (inEllipse(x, y, cx + 0.6, cy - 0.6, 4.2, 4.2) &&
          !inEllipse(x, y, cx, cy, 4.2, 4.2)) {
        return 0xFFFFFFFF;
      }
      return null;
    },
    _mottle(0.04, 9),
    (w, h) =>
        (x, y, u) =>
            inPoly(x, y, [
              (r.leftX(1.4), r.wallY(2.15)),
              (r.leftX(1.0), r.wallY(2.15)),
              (r.leftX(1.0), r.wallY(1.65)),
              (r.leftX(1.4), r.wallY(1.65)),
            ])
            ? shade(u, 1.1)
            : null,
    _grimeLow(0.2, 2),
  ];
  r.right = [_base(cream), _mottle(0.04, 4), _grimeLow(0.2, 3)];

  final cab = _metalSkin(mint, seed: 4, wear: 0.12);
  r
    ..skin('cabSide', 0.6, 0.86, [
      ..._woodSkin(mint, seed: 2, alongY: true),
      _chips(0.1, 0xFFB08050),
    ])
    ..skin('cabDoor', 0.43, 0.6, [
      _base(mint),
      (w, h) => (x, y, u) {
        final e = math.min(math.min(x, w - x), math.min(y, h - y));
        if (e < 2) return shade(u, 1.1);
        if (e < 3) return shade(u, 0.8);
        return null;
      },
      _mottle(0.04, 5),
      _chips(0.12, 0xFFB08050, 6),
      _grimeEdges(0.25),
    ])
    ..skin('cabDoorStk', 0.43, 0.6, [
      _base(mint),
      (w, h) => (x, y, u) {
        final e = math.min(math.min(x, w - x), math.min(y, h - y));
        if (e < 2) return shade(u, 1.1);
        if (e < 3) return shade(u, 0.8);
        return null;
      },
      _at(_stickerBomb(3, 4, 11, 14, 5, 9)),
      _grimeEdges(0.25),
    ])
    ..skin('drawer', 0.43, 0.12, cab)
    ..skin('counter', 1.0, 0.32, [
      _base(0xFFFFD86A),
      (w, h) => (x, y, u) {
        final cx = (x / 10).floor() * 10 + 5.0, cy = (y / 8).floor() * 8 + 4.0;
        return toLine(x, y, cx - 3, cy + 1, cx + 2, cy - 1) < 0.6
            ? 0xFFE0703A
            : null;
      },
      (w, h) =>
          (x, y, u) =>
              hash01(x.floor(), y.floor(), 3) < 0.05 ? 0xFF3A8A8A : null,
      _at((x, y, u) {
        // the sink: steel, a dark rim inside (it reads as a hollow), drain
        if (!(x > 14 && x < 30 && y > 2 && y < 12)) return null;
        if (inEllipse(x, y, 22, 8, 1.2, 1.2)) return _ink;
        if (x < 15.5 || y < 3.5) return 0xFF5A6068;
        if (x > 28.5 || y > 10.5) return 0xFFE0E6EC;
        return 0xFFA8B0B8;
      }),
      (w, h) =>
          (x, y, u) =>
              inEllipse(x, y, 34, 9, 2, 2) && !inEllipse(x, y, 34, 9, 1.2, 1.2)
              ? 0xFFB06A3A
              : null,
    ])
    ..skin('counterEdge', 1.0, 0.05, [
      _base(_chrome),
      (w, h) =>
          (x, y, u) => y < 1 ? 0xFFFFFFFF : null,
    ])
    ..skin('stoveSide', 0.62, 0.9, [
      _base(0xFFF2EEE0),
      (w, h) =>
          (x, y, u) => shade(u, const [1.04, 1.0, 0.93][_lv(y / h, x, y, 3)]),
      _scuffs(5, 8, _ink, len: 3),
      _grimeLow(0.3, 4),
    ])
    ..skin('stoveFront', 0.7, 0.9, [
      _base(0xFFF2EEE0),
      (w, h) => (x, y, u) {
        if (x > 5 && x < w - 5 && y > 12 && y < 26) {
          if (x < 6 || y < 13) return _chrome;
          return y < 17
              ? 0xFF3A3040
              : (x + y) % 9 < 2
              ? 0xFF5A5060
              : 0xFF241E2A;
        }
        if (y > 7 && y < 9 && x > 5 && x < w - 5) return _chrome;
        return null;
      },
      (w, h) =>
          (x, y, u) =>
              y > 2 && y < 5 && (x - 4) % 7 < 3 && x < w - 4 ? _ink : null,
      _grimeLow(0.25, 6),
    ])
    ..skin('stoveTop', 0.7, 0.62, [
      _base(0xFFE8E4D6),
      (w, h) => (x, y, u) {
        for (final (cx, cy) in [
          (7.0, 7.0),
          (21.0, 7.0),
          (7.0, 18.0),
          (21.0, 18.0),
        ]) {
          final d = math.sqrt((x - cx) * (x - cx) + (y - cy) * (y - cy));
          if (d < 5) return d.floor().isEven ? _ink : 0xFF4A4450;
          if (d < 6) return 0xFFA8A8B0;
        }
        return null;
      },
      _grimeEdges(0.3, 9),
    ])
    ..skin('stoveBack', 0.7, 0.18, [
      _base(0xFFF2EEE0),
      (w, h) =>
          (x, y, u) => inEllipse(x, y, w / 2, h / 2, 3, 3)
          ? (inEllipse(x, y, w / 2, h / 2, 2.2, 2.2) ? _paper : _chrome)
          : null,
      (w, h) =>
          (x, y, u) => toLine(x, y, w / 2, h / 2, w / 2 + 1.5, h / 2 - 1) < 0.4
          ? _red
          : null,
    ])
    ..skin('burner', 0.16, 0.16, [
      (w, h) => (x, y, u) {
        final d = math.sqrt(
          (x - w / 2) * (x - w / 2) + (y - h / 2) * (y - h / 2),
        );
        return d < 3 && d > 1.5
            ? (d.floor().isEven ? 0xFFFF6A2A : 0xFFFFB04A)
            : 0xFF3A1A1A;
      },
    ])
    ..skin('fridgeSide', 0.7, 1.75, [
      _base(0xFF9ED0F0),
      (w, h) =>
          (x, y, u) =>
              x < 3 ? shade(u, 1.12) : (x > w - 3 ? shade(u, 0.86) : null),
      _mottle(0.04, 7),
      _grimeLow(0.15, 2),
    ])
    ..skin('fridgeDoor', 0.68, 1.2, [
      _base(0xFF9ED0F0),
      (w, h) =>
          (x, y, u) =>
              x < 2 ? shade(u, 1.12) : (x > w - 2 ? shade(u, 0.86) : null),
      _at(_stickerBomb(3, 4, 20, 26, 12, 41)),
      // photos and a list under magnets
      _at(
        _stack([
          (x, y, u) => x > 6 && x < 13 && y > 24 && y < 32
              ? (y < 30 ? 0xFF6A8ADA : _paper)
              : null,
          (x, y, u) => x > 14 && x < 21 && y > 30 && y < 40
              ? (y.floor() % 2 == 0 && x > 15 && x < 20 ? 0xFF6A6A7A : _paper)
              : null,
          (x, y, u) => inEllipse(x, y, 17.5, 30.5, 1.3, 1.3) ? _red : null,
          (x, y, u) => inEllipse(x, y, 9.5, 24.5, 1.3, 1.3) ? _yellow : null,
        ]),
      ),
      _grimeEdges(0.2, 3),
    ])
    ..skin('freezerDoor', 0.68, 0.45, [
      _base(0xFF9ED0F0),
      (w, h) =>
          (x, y, u) =>
              x < 2 ? shade(u, 1.12) : (x > w - 2 ? shade(u, 0.86) : null),
      _at(_sticker(10, 9, 12, 7, -0.1, _pink, 'Y2K')),
      _grimeEdges(0.2, 4),
    ])
    ..skin('chrome', 0.05, 0.3, [
      _base(_chrome),
      (w, h) =>
          (x, y, u) =>
              const [0xFFFFFFFF, _chrome, 0xFF8A94A0][_lv(x / w, x, y, 3)],
    ])
    ..skin('tableTop', 0.9, 0.7, [
      _base(0xFFE04848),
      (w, h) =>
          (x, y, u) =>
              hash01(x.floor(), y.floor(), 8) < 0.08 ? 0xFFF08080 : null,
      (w, h) => (x, y, u) {
        final d = math.sqrt((x - 12) * (x - 12) + (y - 10) * (y - 10));
        return d > 3 && d < 3.8 ? shade(u, 0.75) : null; // a cup ring
      },
      _at(_sticker(28, 18, 7, 6, 0.4, _cyan, 'eye')),
      _grimeEdges(0.15, 2),
    ])
    ..skin('vinylRed', 0.34, 0.34, [
      _base(0xFF2AB0A8),
      (w, h) =>
          (x, y, u) => x > 4 && x < 10 && y > 3 && y < 7
          ? ((x + y).floor() % 2 == 0 ? 0xFFA8A8A8 : 0xFF8A8A8A)
          : null,
      _grimeEdges(0.3),
    ])
    ..skin('lampShade', 0.36, 0.18, [
      _base(_orange),
      (w, h) =>
          (x, y, u) => shade(u, const [1.12, 1.0, 0.86][_lv(y / h, x, y, 3)]),
    ])
    ..skin('bulb', 0.12, 0.12, [_base(0xFFFFF0C0)])
    ..skin('cereal', 0.2, 0.28, [
      _base(_yellow),
      (w, h) =>
          (x, y, u) =>
              textInk('C', (x - 0.5) / 1.4, (y - 1) / 1.4) ? _red : null,
      (w, h) =>
          (x, y, u) => inEllipse(x, y, w / 2, h * 0.62, 3, 3)
          ? _paper
          : (inEllipse(x, y, w / 2, h * 0.62, 4, 4) ? _blue : null),
    ])
    ..skin('mug', 0.08, 0.1, [_base(_purple), _mottle(0.06)])
    ..skin('clock', 0.3, 0.3, [
      (w, h) => (x, y, u) {
        final d = math.sqrt(
          (x - w / 2) * (x - w / 2) + (y - h / 2) * (y - h / 2),
        );
        if (d > w / 2 - 0.5) return null;
        if (d > w / 2 - 1.8) return _pink;
        if (toLine(x, y, w / 2, h / 2, w / 2, h / 2 - 4) < 0.6) return _ink;
        if (toLine(x, y, w / 2, h / 2, w / 2 + 3, h / 2 + 1) < 0.6) return _ink;
        return _paper;
      },
    ])
    ..skin('clockSide', 0.3, 0.04, [_base(_pink)])
    ..skin(
      'posterK',
      0.4,
      0.55,
      _posterSkin(0xFFE84A3A, (x, y, u) {
        if (inEllipse(x, y, 8, 13, 5, 3) && y > 13) return _paper; // the bowl
        if (y < 13 && y > 6 && (x - 5).floor() % 3 == 0 && x > 4 && x < 12)
          return _yellow;
        if (textInk('24', (x - 2) / 1.2, (y - 1.5) / 1.0)) return _yellow;
        return null;
      }, seed: 5),
    )
    ..skin('boombox', 0.4, 0.22, [
      _base(0xFFB8C0CC),
      (w, h) => (x, y, u) {
        for (final cx in [4.0, w - 4.0]) {
          final d = math.sqrt(
            (x - cx) * (x - cx) + (y - h / 2 - 1) * (y - h / 2 - 1),
          );
          if (d < 3.4)
            return d < 1.2
                ? 0xFF5A5A66
                : (d.floor().isEven ? _ink : 0xFF3A3A46);
        }
        return null;
      },
      (w, h) =>
          (x, y, u) => x > 7 && x < w - 7 && y > 2 && y < 5 ? 0xFF2A4A3A : null,
      _at(_sticker(8, 7, 3, 2.5, 0.3, _lime, 'star')),
    ])
    ..skin('jar', 0.1, 0.16, [
      _base(0xFFE8D0A0),
      (w, h) =>
          (x, y, u) => y < 2 ? _red : (y > 3 && y < 5 ? _paper : null),
    ])
    ..skin('shelf', 0.7, 0.04, _woodSkin(0xFF8A5A34, seed: 8));

  // Objects. The counter run along the back wall.
  const backZ = -1.7, depth = 0.6, cabH = 0.86;
  const cz = backZ + 0.01 + depth / 2;
  r.objs.addAll([
    _Obj(-0.3, cz, 0, [
      _Box(
        1.8,
        cabH,
        depth,
        0,
        0,
        0,
        'cabSide',
        omit: const {'bottom', 'top', 'back'},
      ),
      for (var i = 0; i < 4; i++) ...[
        _Box(
          0.42,
          0.6,
          0.02,
          -0.675 + i * 0.45,
          0.1,
          depth / 2 + 0.008 + 0.01,
          i == 1 ? 'cabDoorStk' : 'cabDoor',
          omit: const {'back', 'bottom'},
        ),
        _Box(
          0.42,
          0.11,
          0.02,
          -0.675 + i * 0.45,
          0.72,
          depth / 2 + 0.008 + 0.01,
          'drawer',
          omit: const {'back', 'bottom'},
        ),
        _Box(
          0.12,
          0.02,
          0.02,
          -0.675 + i * 0.45,
          0.765,
          depth / 2 + 0.028 + 0.008 + 0.01,
          'chrome',
          omit: const {'back'},
        ),
      ],
      _Box(
        1.84,
        0.05,
        depth + 0.04,
        0,
        cabH,
        0.02,
        'counterEdge',
        faces: {'top': 'counter'},
      ),
      // tap
      _Box(0.04, 0.22, 0.04, -0.14, cabH + 0.05, -0.24, 'chrome'),
      _Box(0.04, 0.03, 0.16, -0.14, cabH + 0.27, -0.17, 'chrome'),
      _Box(
        0.4,
        0.22,
        0.16,
        0.6,
        cabH + 0.05,
        -0.12,
        'boombox',
        faces: {'front': 'boombox', 'side': 'chrome'},
      ),
    ]),
    // stove
    _Obj(1.0, backZ + 0.01 + 0.31, 0, [
      _Box(
        0.7,
        0.9,
        0.62,
        0,
        0,
        0,
        'stoveSide',
        faces: {'front': 'stoveFront', 'top': 'stoveTop'},
        omit: const {'bottom', 'back'},
      ),
      _Box(
        0.7,
        0.18,
        0.06,
        0,
        0.9,
        -0.28,
        'stoveSide',
        faces: {'front': 'stoveBack'},
        omit: const {'bottom', 'back'},
      ),
      _Box(0.16, 0.01, 0.16, 0.175, 0.9 + 0.008, 0.11, 'burner', glow: true),
    ]),
    // fridge in the corner: body, two doors a little proud, handles
    _Obj(-1.6, backZ + 0.01 + 0.35, 0, [
      _Box(
        0.7,
        1.75,
        0.7,
        0,
        0,
        0,
        'fridgeSide',
        omit: const {'bottom', 'back'},
      ),
      _Box(
        0.68,
        0.45,
        0.04,
        0,
        1.28,
        0.35 + 0.008 + 0.02,
        'fridgeSide',
        faces: {'front': 'freezerDoor'},
        omit: const {'back', 'bottom'},
      ),
      _Box(
        0.68,
        1.2,
        0.04,
        0,
        0.05,
        0.35 + 0.008 + 0.02,
        'fridgeSide',
        faces: {'front': 'fridgeDoor'},
        omit: const {'back', 'bottom'},
      ),
      _Box(
        0.04,
        0.3,
        0.04,
        0.27,
        0.85,
        0.35 + 0.048 + 0.008 + 0.02,
        'chrome',
        omit: const {'back'},
      ),
      _Box(
        0.04,
        0.2,
        0.04,
        0.27,
        1.35,
        0.35 + 0.048 + 0.008 + 0.02,
        'chrome',
        omit: const {'back'},
      ),
    ]),
    // wall cupboards and a shelf of jars
    _Obj(-0.7, backZ + 0.01 + 0.17, 0, [
      _Box(1.0, 0.62, 0.34, 0, 1.55, 0, 'cabSide', omit: const {'back'}),
      for (var i = 0; i < 2; i++)
        _Box(
          0.48,
          0.58,
          0.02,
          -0.25 + i * 0.5,
          1.57,
          0.17 + 0.008 + 0.01,
          'cabDoor',
          omit: const {'back', 'bottom'},
        ),
    ]),
    _Obj(1.0, backZ + 0.01 + 0.1, 0, [
      _Box(0.7, 0.04, 0.2, 0, 1.6, 0, 'shelf', omit: const {'back'}),
      for (var i = 0; i < 4; i++)
        _Box(0.1, 0.16, 0.1, -0.24 + i * 0.16, 1.64, 0, 'jar'),
    ]),
    // table and stools
    _Obj(0.55, 0.35, 0.08, [
      for (final (x, z) in const [
        (-0.4, -0.3),
        (0.4, -0.3),
        (-0.4, 0.3),
        (0.4, 0.3),
      ])
        _Box(
          0.04,
          0.72,
          0.04,
          x,
          0,
          z,
          'chrome',
          omit: const {'bottom', 'top'},
        ),
      _Box(
        0.9,
        0.04,
        0.7,
        0,
        0.72,
        0,
        'counterEdge',
        faces: {'top': 'tableTop'},
      ),
      _Box(
        0.2,
        0.28,
        0.07,
        -0.15,
        0.76,
        -0.1,
        'cereal',
        faces: {'front': 'cereal'},
        turnY: 0.3,
      ),
      _Box(0.08, 0.1, 0.08, 0.2, 0.76, 0.12, 'mug'),
    ]),
    for (final (x, z) in const [(-0.05, 0.75), (1.2, 0.05)])
      _Obj(x, z, 0.4, [
        _Box(0.05, 0.6, 0.05, 0, 0, 0, 'chrome', omit: const {'bottom', 'top'}),
        _Box(0.36, 0.02, 0.36, 0, 0, 0, 'chrome'),
        _Box(0.34, 0.08, 0.34, 0, 0.6, 0, 'vinylRed'),
      ]),
    // pendant lamp
    _Obj(0.55, 0.35, 0, [
      _Box(
        0.015,
        0.37,
        0.015,
        0,
        2.13,
        0,
        'chrome',
        omit: const {'bottom', 'top'},
      ),
      _Box(0.36, 0.18, 0.36, 0, 1.95, 0, 'lampShade', omit: const <String>{}),
      _Box(
        0.12,
        0.03,
        0.12,
        0,
        1.95 - 0.008 - 0.03,
        0,
        'bulb',
        glow: true,
        omit: const {'top'},
      ),
    ]),
    // clock and poster on the wallpaper
    _Obj(-2.0 + 0.01 + 0.02, -0.6, math.pi / 2, [
      _Box(
        0.3,
        0.3,
        0.04,
        0,
        1.75,
        0,
        'clockSide',
        faces: {'front': 'clock'},
        omit: const {'back'},
      ),
    ]),
    _Obj(-2.0 + 0.01 + 0.006, 0.45, math.pi / 2, [
      _Box(0.4, 0.55, 0.012, 0, 1.25, 0, 'posterK', omit: const {'back'}),
    ]),
  ]);
  return r;
}

// ---- room 3: the garage hangout

_Room _garage() {
  final r = _Room('garage', 'Garage hangout', 5.0, 4.0, 2.8);
  r
    ..ambient = 0xFF5A5668
    ..sunColor = 0xFF4A4A58
    ..sun = Vector3(0.3, -0.7, -0.5)
    ..eye = Vector3(1.9, 1.65, 1.75)
    ..at = Vector3(-1.5, 0.8, -1.1);
  r.lights.addAll([
    PointLight(
      position: Vector3(-0.6, 2.5, -1.85),
      color: 0xFFB8FF70,
      range: 4.5,
      intensity: 1.1,
    ),
    PointLight(
      position: Vector3(1.2, 1.5, -1.2),
      color: 0xFFFF60D0,
      range: 3.0,
      intensity: 1.0,
    ),
    PointLight(
      position: Vector3(2.0, 1.2, -1.1),
      color: 0xFFA0E8FF,
      range: 3.0,
      intensity: 0.9,
    ),
    PointLight(
      position: Vector3(-1.5, 2.2, -0.6),
      color: 0xFFFFD8A0,
      range: 4.0,
      intensity: 1.1,
    ),
  ]);

  // Floor: concrete, saw-cut joints, a faded parking line, oil, paint.
  r.floor = [
    _base(0xFF8C8A86),
    _mottle(0.06, 2),
    (w, h) =>
        (x, y, u) =>
            hash01(x.floor(), y.floor(), 4) < 0.1 ? shade(u, 0.9) : null,
    (w, h) =>
        (x, y, u) => x % 40 < 1 || y % 40 < 1 ? shade(u, 0.7) : null,
    (w, h) =>
        (x, y, u) =>
            (x - 120).abs() < 2 && dither(x, y, 0.75) ? 0xFFD8B84A : null,
    _grime((x, y, w, h) => inEllipse(x, y, 70, 85, 16, 10) ? 0.95 : 0, 7),
    _at(_splat(r.floorX(-2.1), r.floorY(1.1), 5, _pink, 11, flat: 0.8)),
    _at(
      _splat(r.floorX(-1.9), r.floorY(1.4), 3, _cyan, 12, flat: 0.8, drops: 5),
    ),
    _at(
      _splat(
        r.floorX(0.2),
        r.floorY(-0.2),
        2,
        _yellow,
        13,
        flat: 0.8,
        drops: 9,
      ),
    ),
    (w, h) =>
        (x, y, u) =>
            inEllipse(x, y, r.floorX(0.1), r.floorY(1.2), 4, 4) &&
                (x.floor() + y.floor()) % 2 == 0
            ? _ink
            : null,
    _grime((x, y, w, h) => (1 - math.min(x, y) / 18).clamp(0.0, 1.0) * 0.6, 8),
  ];

  // Back wall: brick (bricks drawn bigger than life), a buffed patch,
  // the piece, tags, water stains.
  r.back = [
    _tiles(
      (i, j) => const [
        0xFFA04E3A,
        0xFF8E4434,
        0xFFB45A42,
      ][(hash01(i, j, 3) * 3).floor()],
      0xFFB8AC98,
      tw: 12,
      th: 4,
      bond: true,
      glaze: false,
      chip: 0.12,
      jitter: 0.1,
    ),
    (w, h) =>
        (x, y, u) =>
            x > r.backX(0.8) &&
                x < r.backX(2.3) &&
                y > r.wallY(2.75) &&
                y < r.wallY(2.12)
            ? (hash01(x.floor(), y.floor(), 2) < 0.1 ? 0xFF7E7A7C : 0xFF8A8688)
            : null,
    _at(
      _piece(
        'ZAP!',
        r.backX(-2.25),
        r.wallY(2.0),
        4.2,
        _pink,
        _orange,
        0xFF4AA8E8,
        7,
      ),
    ),
    _at(_tag('KRU', r.backX(0.9), r.wallY(2.65), 2, _ink)),
    _at(_tag('NEO', r.backX(1.7), r.wallY(2.6), 1.6, _lime)),
    _at(_sticker(r.backX(0.6), r.wallY(1.0), 8, 6, -0.15, _yellow, 'bolt')),
    _grime(
      (x, y, w, h) => softNoise(x / 9, 0.5, 4) > 0.55 && y < h * 0.6
          ? (1 - y / (h * 0.6)) * 0.7
          : 0,
      9,
    ),
    _grimeLow(0.25, 5),
  ];
  // Left wall: painted cinder block in two tones with a stripe, tags,
  // stickers, a painted-over sign.
  final stripe = r.wallY(1.2);
  r.left = [
    _tiles(
      (i, j) => 0xFFFFFFFF,
      0xFF202020,
      tw: 13,
      th: 6.5,
      bond: true,
      glaze: false,
      chip: 0.05,
      jitter: 0.04,
    ),
    (w, h) => (x, y, u) {
      final paint = y > stripe
          ? 0xFF5E6E86
          : (y > stripe - 2 ? _orange : 0xFFE6DEC8);
      return u == 0xFF202020 ? shade(paint, 0.72) : _mix(u, paint, 0.92);
    },
    _mottle(0.05, 6),
    _at(_tag('YES', r.leftX(0.7), r.wallY(2.4), 2.2, _pink)),
    _at(_stickerBomb(r.leftX(1.2), r.wallY(1.8), 20, 14, 9, 17)),
    _at(_splat(r.leftX(1.3), r.wallY(0.6), 4, _lime, 5, drips: true)),
    _grimeLow(0.22, 4),
  ];
  r.right = [_base(0xFF5E6E86), _mottle(0.05, 7), _grimeLow(0.25, 2)];

  r
    ..skin('lockerA', 0.4, 1.8, [
      ..._metalSkin(0xFF6FBF9A, seed: 11, wear: 0.22),
      _lockerDetails('12', 11),
      _at(_sticker(10, 36, 9, 7, 0.2, _pink, 'RAD')),
    ])
    ..skin('lockerB', 0.4, 1.8, [
      ..._metalSkin(0xFFE8862A, seed: 12, wear: 0.38),
      _lockerDetails('13', 12),
      _at(_tag('KRU', 3, 44, 1.2, _ink)),
    ])
    ..skin('lockerC', 0.4, 1.8, [
      ..._metalSkin(0xFF3A6EC8, seed: 13, wear: 0.28),
      _lockerDetails('7', 13),
      _at(_stickerBomb(2, 30, 12, 26, 9, 13)),
    ])
    ..skin(
      'lockerSideA',
      0.45,
      1.8,
      _metalSkin(0xFF6FBF9A, seed: 21, wear: 0.2),
    )
    ..skin(
      'lockerSideB',
      0.45,
      1.8,
      _metalSkin(0xFFE8862A, seed: 22, wear: 0.35),
    )
    ..skin(
      'lockerSideC',
      0.45,
      1.8,
      _metalSkin(0xFF3A6EC8, seed: 23, wear: 0.25),
    )
    ..skin('handle', 0.04, 0.12, [_base(_chrome), _grimeEdges(0.4)])
    ..skin('arcSide', 0.7, 1.9, [
      _base(_ink),
      (w, h) => (x, y, u) {
        final t = x * 0.6 + y * 0.45;
        if (t % 18 < 4) return _purple;
        if (t % 18 < 6) return _cyan;
        return null;
      },
      (w, h) =>
          (x, y, u) =>
              inPoly(x, y, [
                (16.0, 20.0),
                (8.0, 38.0),
                (14.0, 38.0),
                (10.0, 56.0),
                (22.0, 32.0),
                (16.0, 32.0),
                (20.0, 20.0),
              ])
              ? _yellow
              : null,
      _chips(0.2, 0xFFC8B090, 3),
      _scuffs(10, 4, _paper),
      _grimeLow(0.3),
    ])
    ..skin('arcLower', 0.66, 0.95, [
      _base(_ink),
      (w, h) =>
          (x, y, u) =>
              x > 9 && x < w - 9 && y > 6 && y < 20 ? 0xFF3A3A44 : null,
      (w, h) =>
          (x, y, u) => x > 11 && x < 14 && y > 9 && y < 15 ? _red : null,
      (w, h) =>
          (x, y, u) =>
              x > w - 14 && x < w - 11 && y > 9 && y < 15 ? _red : null,
      _at(_sticker(14, 28, 8, 5, 0.1, _lime, 'NEO')),
      _scuffs(8, 9, _paper, y0: 0.5),
      _grimeLow(0.4, 3),
    ])
    ..skin('arcPanel', 0.66, 0.3, [
      _base(0xFF2A2A3A),
      (w, h) => (x, y, u) {
        if (inEllipse(x, y, 7, 6, 2.6, 2.6)) return _ink;
        for (final (i, c) in const [_red, _yellow, _cyan, _lime].indexed) {
          if (inEllipse(x, y, 14 + i * 3.4, 6 - (i % 2) * 1.5, 1.2, 1.2))
            return c;
        }
        return null;
      },
    ])
    ..skin('arcBezel', 0.66, 0.85, [
      _base(0xFF16141C),
      (w, h) =>
          (x, y, u) =>
              y > h - 7 && x % 2 < 1 && x > 6 && x < w - 6 ? 0xFF3A3A46 : null,
    ])
    ..skin(
      'arcScreen',
      0.5,
      0.38,
      _screenSkin(0xFF0A0A24, (x, y, u) {
        if (hash01(x.floor(), y.floor(), 4) < 0.03) return _paper;
        if (inPoly(x, y, [(10.0, 13.0), (8.0, 15.0), (12.0, 15.0)]))
          return _cyan;
        for (var i = 0; i < 4; i++) {
          if (inEllipse(x, y, 4 + i * 4.0, 5, 1.2, 0.9))
            return const [_pink, _lime, _yellow, _orange][i];
        }
        if (textInk('99', (x - 1) / 1.0, (y - 0.5) / 1.0)) return _paper;
        return null;
      }),
    )
    ..skin('marquee', 0.66, 0.2, [
      (w, h) =>
          (x, y, u) =>
              const [0xFF6A2AC8, 0xFFC03AB8, 0xFFFF5A98][_lv(y / h, x, y, 3)],
      (w, h) => (x, y, u) {
        bool at(double px, double py) =>
            textInk('ZAP', (px - 2) / 1.3, (py - 1) / 1.2);
        if (at(x, y)) return _yellow;
        if (at(x - 0.6, y - 0.6) || at(x + 0.6, y + 0.6)) return _ink;
        return null;
      },
    ])
    ..skin('vendSide', 0.75, 1.85, [
      ..._metalSkin(_red, seed: 31, wear: 0.15),
      _at(_stickerBomb(4, 20, 18, 30, 12, 31)),
    ])
    ..skin('vendFront', 0.85, 1.85, [
      ..._metalSkin(_red, seed: 32, wear: 0.15),
      (w, h) =>
          (x, y, u) => x > 3 && x < 23 && y > h - 10 && y < h - 4 ? _ink : null,
    ])
    ..skin('vendGlass', 0.55, 1.5, [
      _base(0xFF20304A),
      (w, h) => (x, y, u) {
        final row = (y / 10).floor(), col = (x / 4.4).floor();
        final ly = y - row * 10, lx = x - col * 4.4;
        if (row < 1)
          return textInk('POP', (x - 1.5) / 1.1, (y - 2) / 1.2)
              ? _paper
              : _cyan;
        if (ly > 8.5) return _chrome;
        if (ly > 7 && lx > 1 && lx < 3.4) return _paper;
        if (ly > 1 && ly < 7 && lx > 0.6 && lx < 3.8) {
          final c = const [
            _pink,
            _lime,
            _orange,
            _cyan,
            _yellow,
            _purple,
          ][(col + row * 2) % 6];
          if (ly < 2) return _chrome;
          return lx < 1.6 ? shade(c, 1.2) : (lx > 3 ? shade(c, 0.75) : c);
        }
        return null;
      },
      (w, h) =>
          (x, y, u) => (x + y * 0.5) % 30 < 4 ? shade(u, 1.18) : null,
    ])
    ..skin('vendPanel', 0.22, 1.5, [
      _base(0xFF3A3A46),
      (w, h) =>
          (x, y, u) => x > 2 && x < 7 && y > 8 && y < 12 ? 0xFF6AFF8A : null,
      (w, h) =>
          (x, y, u) => x > 3 && x < 6 && y > 18 && y < 26 ? _ink : null,
      (w, h) =>
          (x, y, u) =>
              y > 30 && y < 50 && x % 3 < 2 && y % 4 < 2.5 && x > 1 && x < 8
              ? _chrome
              : null,
    ])
    ..skin('couch', 1.0, 0.45, [
      ..._fabricSkin(0xFF6B4A8C, seed: 3, rib: true),
      (w, h) =>
          (x, y, u) => x > 22 && x < 30 && y > 4 && y < 10
          ? ((x + y).floor() % 3 == 0 ? 0xFFA8A8A8 : 0xFF8E8E92)
          : null,
      _at(_splat(10, 9, 2.4, 0xFF4A3A30, 5)),
    ])
    ..skin('cushion', 0.8, 0.6, [
      ..._fabricSkin(0xFF7A58A0, seed: 4, rib: true),
      (w, h) =>
          (x, y, u) => x > 6 && x < 15 && y > 10 && y < 16
          ? ((x - y).floor() % 3 == 0 ? 0xFFA8A8A8 : 0xFF8E8E92)
          : null,
    ])
    ..skin('crate', 0.4, 0.3, [
      _base(_blue),
      (w, h) =>
          (x, y, u) =>
              x % 4 > 1.2 &&
                  y % 4 > 1.2 &&
                  x > 1.5 &&
                  x < w - 1.5 &&
                  y > 3 &&
                  y < h - 1.5
              ? 0xFF101A30
              : null,
      _grimeEdges(0.3),
    ])
    ..skin('ply', 1.0, 0.6, [
      ..._woodSkin(0xFFD8B478, seed: 9),
      _at(_splat(10, 8, 3, _pink, 2)),
      _at(_splat(28, 16, 2, _cyan, 3)),
      _at(_stickerBomb(18, 4, 14, 10, 5, 8)),
    ])
    ..skin('pizza', 0.4, 0.4, [
      _base(0xFFE8D8B0),
      (w, h) =>
          (x, y, u) =>
              textInk('ZA', (x - 1) / 1.3, (y - 5) / 1.3) ? _red : null,
      _grimeEdges(0.3),
    ])
    ..skin('canvas', 0.7, 0.9, [
      (w, h) => (x, y, u) {
        final n = softNoise(x / 4, y / 2, 5);
        const bands = [
          0xFF2A1E5A,
          0xFF7A3AB0,
          0xFFFF5A98,
          0xFFFFA04A,
          0xFFFFE08A,
        ];
        return bands[_lv((y / h) * 1.1 + n * 0.25 - 0.1, x, y, 5)];
      },
      (w, h) => (x, y, u) {
        final b = (x / 4).floor();
        final top = h * (0.5 + hash01(b, 2, 9) * 0.3);
        return y > top
            ? (hash01(x.floor(), y.floor(), 3) < 0.15 && y.floor() % 3 == 0
                  ? _yellow
                  : 0xFF1A1430)
            : null;
      },
      (w, h) =>
          (x, y, u) =>
              inEllipse(x, y, w * 0.68, h * 0.25, 4, 4) ? _paper : null,
      // brush strokes: short dabs a step lighter
      (w, h) =>
          (x, y, u) => hash01((x / 2).floor(), y.floor(), 6) < 0.08
          ? shade(u, 1.15)
          : null,
    ])
    ..skin('canvas2', 0.6, 0.5, [
      _base(_paper),
      _at(_splat(8, 7, 5, _pink, 41, drips: true)),
      _at(_splat(16, 12, 4, _cyan, 42, drips: true)),
      _at(_splat(12, 16, 3, _yellow, 43)),
      (w, h) =>
          (x, y, u) => toLine(x, y, 2, 18, 22, 3) < 0.8 ? _ink : null,
    ])
    ..skin('canvasEdge', 0.04, 0.9, [
      _base(0xFFE8E0D0),
      (w, h) =>
          (x, y, u) => y.floor() % 8 == 0 ? 0xFF8A8A96 : null,
    ])
    ..skin('paintCan', 0.17, 0.19, [
      _base(_chrome),
      (w, h) =>
          (x, y, u) => y > 2 && y < 6 ? _purple : null,
      (w, h) =>
          (x, y, u) =>
              y < 2 || (x.floor() % 5 == 2 && y < 3 + hash01(x.floor(), 1) * 4)
              ? _pink
              : null,
    ])
    ..skin('plank', 0.5, 1.0, [
      ..._woodSkin(0xFFC89A60, seed: 12, alongY: true),
      _scuffs(16, 7, _ink, len: 8),
    ])
    ..skin('neon', 2.5, 0.04, [
      _base(0xFFD8FF9A),
      (w, h) =>
          (x, y, u) => y < 0.7 ? 0xFFFFFFFF : null,
    ])
    ..skin('cinder', 0.4, 0.2, [
      _base(0xFF9A9894),
      _mottle(0.06, 5),
      (w, h) =>
          (x, y, u) =>
              hash01(x.floor(), y.floor(), 5) < 0.12 ? shade(u, 0.86) : null,
      _grimeEdges(0.3, 2),
    ])
    ..skin('deckG', 0.21, 0.8, [
      _base(_lime),
      (w, h) =>
          (x, y, u) => inStar(x, y, w / 2, h / 2, 6) ? _pink : null,
      _scuffs(10, 3, _ink),
    ])
    ..skin('wheel', 0.06, 0.06, [_base(_yellow)])
    ..skin(
      'posterG',
      0.5,
      0.7,
      _posterSkin(_cyan, (x, y, u) {
        if (textInk('SK8', (x - 1) / 1.1, (y - 2) / 1.1)) return _ink;
        if (inHeart(x, y, 10, 19, 5)) return _red;
        return null;
      }, seed: 7),
    );

  const lockerX = -2.5 + 0.01 + 0.225;
  r.objs.addAll([
    // three salvaged school lockers, the last pulled out a little crooked
    for (final (i, (z, turn, dx)) in const [
      (-1.25, 0.0, 0.0),
      (-0.84, 0.03, 0.01),
      (-0.36, -0.1, 0.06),
    ].indexed)
      _Obj(lockerX + dx, z, math.pi / 2 + turn, [
        _Box(
          0.4,
          1.8,
          0.45,
          0,
          0,
          0,
          'lockerSide${'ABC'[i]}',
          faces: {'front': 'locker${'ABC'[i]}'},
          omit: const {'bottom', 'back'},
        ),
        _Box(
          0.03,
          0.12,
          0.025,
          0.14,
          0.9,
          0.225 + 0.008 + 0.0125,
          'handle',
          omit: const {'back'},
        ),
      ]),
    // spray cans on the lockers
    _Obj(lockerX, -1.15, 0, [
      _Box(0.07, 0.2, 0.07, 0, 1.8, 0, 'paintCan'),
      _Box(0.07, 0.2, 0.07, 0.05, 1.8, 0.12, 'paintCan', turnY: 0.5),
    ]),
    // arcade cabinet
    _Obj(1.2, -2.0 + 0.01 + 0.375, 0, [
      _Box(
        0.66,
        0.95,
        0.7,
        0,
        0,
        0.025,
        'arcSide',
        faces: {'front': 'arcLower'},
        omit: const {'bottom', 'back'},
      ),
      _Box(
        0.66,
        0.06,
        0.3,
        0,
        1.0,
        0.3,
        'arcSide',
        faces: {'top': 'arcPanel'},
        turnX: 0.3,
        omit: const {'bottom', 'back'},
      ),
      _Box(
        0.66,
        0.85,
        0.5,
        0,
        1.06,
        -0.1,
        'arcSide',
        faces: {'front': 'arcBezel'},
        omit: const {'bottom', 'back'},
      ),
      _Box(
        0.5,
        0.38,
        0.012,
        0,
        1.3,
        -0.1 + 0.25 + 0.008 + 0.006,
        'arcScreen',
        glow: true,
        omit: const {'back', 'bottom'},
      ),
      _Box(
        0.66,
        0.2,
        0.36,
        0,
        1.91,
        -0.03,
        'marquee',
        glow: true,
        omit: const {'bottom', 'back'},
      ),
    ]),
    // vending machine
    _Obj(2.5 - 0.01 - 0.425, -2.0 + 0.01 + 0.375, 0, [
      _Box(
        0.85,
        1.85,
        0.75,
        0,
        0,
        0,
        'vendSide',
        faces: {'front': 'vendFront'},
        omit: const {'bottom', 'back'},
      ),
      _Box(
        0.55,
        1.5,
        0.012,
        -0.11,
        0.3,
        0.375 + 0.008 + 0.006,
        'vendGlass',
        glow: true,
        omit: const {'back', 'bottom'},
      ),
      _Box(
        0.22,
        1.5,
        0.02,
        0.28,
        0.3,
        0.375 + 0.008 + 0.01,
        'vendPanel',
        omit: const {'back', 'bottom'},
      ),
    ]),
    // the couch under the piece
    _Obj(-0.6, -2.0 + 0.01 + 0.43, 0, [
      _Box(2.0, 0.38, 0.85, 0, 0, 0, 'couch', omit: const {'bottom', 'back'}),
      _Box(
        1.56,
        0.5,
        0.22,
        0,
        0.38,
        -0.315,
        'couch',
        omit: const {'bottom', 'back'},
      ),
      _Box(
        0.22,
        0.62,
        0.85,
        -0.89,
        0.38,
        0,
        'couch',
        omit: const {'bottom', 'back'},
      ),
      _Box(
        0.22,
        0.62,
        0.85,
        0.89,
        0.38,
        0,
        'couch',
        omit: const {'bottom', 'back'},
      ),
      _Box(0.77, 0.14, 0.6, -0.39, 0.38, 0.1, 'cushion'),
      _Box(0.77, 0.14, 0.6, 0.39, 0.38, 0.1, 'cushion', turnY: -0.04),
    ]),
    // crate table with a ply top
    _Obj(-0.55, -0.45, 0.15, [
      _Box(0.4, 0.3, 0.4, -0.3, 0, 0, 'crate'),
      _Box(0.4, 0.3, 0.4, 0.3, 0, 0, 'crate'),
      _Box(1.0, 0.03, 0.6, 0, 0.3, 0, 'ply', faces: {'top': 'ply'}),
      _Box(0.4, 0.04, 0.4, -0.15, 0.33, 0, 'pizza', turnY: 0.3),
      _Box(0.07, 0.2, 0.07, 0.3, 0.33, 0.1, 'paintCan'),
    ]),
    // canvases: one leaning on the left wall, one hung above the lockers
    _Obj(-2.5 + 0.02 + 0.015 + 0.07, 0.95, math.pi / 2, [
      _Box(
        0.7,
        0.9,
        0.03,
        0,
        0.005,
        0,
        'canvasEdge',
        faces: {'front': 'canvas'},
        turnX: -0.15,
      ),
    ]),
    _Obj(-2.5 + 0.01 + 0.015, -0.85, math.pi / 2, [
      _Box(
        0.6,
        0.5,
        0.03,
        0,
        2.0,
        0,
        'canvasEdge',
        faces: {'front': 'canvas2'},
        omit: const {'back'},
      ),
    ]),
    // poster by the door side
    _Obj(-2.5 + 0.01 + 0.006, 1.6, math.pi / 2, [
      _Box(0.5, 0.7, 0.012, 0, 1.35, 0, 'posterG', omit: const {'back'}),
    ]),
    // paint cans and their spill
    _Obj(-2.05, 1.25, 0.3, [
      _Box(0.17, 0.19, 0.17, 0, 0, 0, 'paintCan'),
      _Box(0.17, 0.19, 0.17, 0.2, 0, 0.05, 'paintCan', turnY: 0.4),
      _Box(0.17, 0.19, 0.17, 0.08, 0.19, 0.02, 'paintCan', turnY: 0.2),
    ]),
    // a kicker: a plank on a cinder block, a board beside it
    _Obj(1.7, -0.2, 1.3, [
      _Box(0.4, 0.2, 0.2, 0, 0, -0.42, 'cinder'),
      _Box(
        0.5,
        0.02,
        1.0,
        0,
        0.13,
        -0.03,
        'plank',
        faces: {'top': 'plank'},
        turnX: 0.24,
      ),
    ]),
    _Obj(0.45, 0.35, -0.4, [
      _Box(
        0.8,
        0.02,
        0.21,
        0,
        0.06,
        0,
        'deckG',
        faces: {'top': 'deckG'},
        turnY: math.pi / 2,
      ),
      for (final (x, z) in const [
        (-0.08, -0.28),
        (0.08, -0.28),
        (-0.08, 0.28),
        (0.08, 0.28),
      ])
        _Box(0.04, 0.05, 0.05, x, 0, z, 'wheel'),
    ]),
    // a neon strip along the back wall
    _Obj(-0.6, -2.0 + 0.01 + 0.03, 0, [
      _Box(
        2.5,
        0.04,
        0.04,
        0,
        2.5,
        0,
        'neon',
        glow: true,
        omit: const {'back'},
      ),
    ]),
  ]);
  return r;
}

/// A school locker's door: vents, a number plate, the latch recess, dents.
_L _lockerDetails(String number, int seed) => (w, h) {
  final r = math.Random(seed);
  final dents = [
    for (var i = 0; i < 3; i++)
      (
        2 + r.nextDouble() * (w - 4),
        20 + r.nextDouble() * (h - 26),
        1.5 + r.nextDouble() * 2.5,
      ),
  ];
  return (x, y, u) {
    if (y > 4 && y < 14 && x > 3 && x < w - 3 && (y - 4) % 2.5 < 1) {
      return (y - 4) % 2.5 < 0.5 ? _ink : shade(u, 1.15);
    }
    if (x > w / 2 - 4 && x < w / 2 + 4 && y > 15 && y < 22) {
      return textInk(number, x - w / 2 + textCells(number) * 0.5, y - 16)
          ? _ink
          : _chrome;
    }
    if (x > w - 6 && x < w - 2 && y > 32 && y < 42) return shade(u, 0.7);
    for (final (cx, cy, rr) in dents) {
      if (inEllipse(x, y, cx, cy, rr, rr * 1.3)) {
        return x - cx > rr * 0.3 && y - cy > 0
            ? shade(u, 1.12)
            : shade(u, 0.82);
      }
    }
    return null;
  };
};
