/// A car's texture page: the body's paint laid over the car in world
/// space (two sides, top, front, back: a line or a stripe painted there
/// runs on across the panels), then the parts' own tiles (wheel, tread,
/// lamps, door cards, dash) and small swatches of each material's grain.
library;

import 'dart:typed_data';

import 'package:engine3d/engine3d.dart' show Vector3;

import '../geometry.dart';
import 'tiles.dart';

/// The page's size in PS1 texels.
const pageTexels = 256;

/// The page's regions.
abstract final class Atlas {
  static const sideR = Tex(0, 0, 192, 72);
  static const sideL = Tex(0, 72, 192, 72);
  static const top = Tex(0, 144, 192, 80);
  static const front = Tex(192, 0, 64, 36);
  static const back = Tex(192, 36, 64, 60);

  static const wheel = Tex(192, 96, 48, 48);
  static const tread = Tex(192, 144, 32, 16);
  static const carpet = Tex(192, 192, 32, 32);

  /// (A plain, pale cloth: a small swatch stretched over the roof.)
  static const headliner = Tex(224, 208, 16, 16);

  static const head = Tex(0, 224, 32, 16);
  static const tail = Tex(32, 224, 16, 24);
  static const doorCard = Tex(48, 224, 48, 24);
  static const dash = Tex(96, 224, 64, 16);

  /// The number plate (parts/../paint/livery.dart paints it: its style,
  /// the owner's text).
  static const plate = Tex(192, 160, 32, 16);

  /// The window stickers' tiles (a sticker shows its own size of its
  /// tile, from the top left): the windscreen's banner, the back
  /// window's sticker, the side windows'.
  static const banner = Tex(192, 176, 64, 10);
  static const rearSticker = Tex(224, 160, 32, 16);
  static const windowSticker = Tex(160, 224, 16, 16);
  static const grille = Tex(0, 240, 32, 8);

  /// The wheels' small swatches: the rim's paint (spokes' sides), the
  /// barrel's shadowed inside, the dark back of the barrel, the brake,
  /// the lip's metal (a mesh rim's lip).
  static const rimPaint = Tex(0, 248, 16, 8);
  static const rimDeep = Tex(16, 248, 16, 8);
  static const hubDark = Tex(32, 248, 16, 8);
  static const disc = Tex(48, 248, 16, 8);
  static const rimLip = Tex(64, 248, 16, 8);

  /// The kit's small tiles (parts/kit_paint.dart): the accent colour
  /// (straps, shackles), a steel tread plate and the fog lamps' lens.
  static const accent = Tex(184, 224, 8, 8);
  static const tread8 = Tex(184, 232, 8, 8);
  static const fog = Tex(80, 248, 8, 8);

  /// More of the kit's: a chromed bar (sky above a dark horizon, top to
  /// bottom), a pipe's heat tint (its hot end at the top) and a winch
  /// drum's cable (its turns side by side).
  static const bar = Tex(160, 240, 8, 8);
  static const heat = Tex(168, 240, 8, 8);
  static const cable = Tex(168, 248, 8, 8);

  /// The pedals' ribbed rubber.
  static const pedal = Tex(160, 248, 8, 8);

  /// The sides' and aero parts' tiles (parts/aero_paint.dart): what the
  /// aero parts are finished in (body paint, black plastic or carbon
  /// weave), the same with a riveted flange's rivets on it, and a roof
  /// lamp's lens.
  static const aero = Tex(240, 208, 16, 16);
  static const rivet = Tex(224, 192, 16, 8);
  static const roofLamp = Tex(88, 248, 8, 8);

  /// The lights' tiles (parts/lights_paint.dart): an underglow tube's
  /// frosted glass (round it, top to bottom), and its light's fall on the
  /// ground (white, fading out across the tile: the page's only texels
  /// that are not solid; the glow's colour is its surface's).
  static const glowTube = Tex(240, 192, 16, 8);
  static const glowFade = Tex(224, 200, 32, 8);

  /// The taxi and patrol parts' tiles (parts/service_paint.dart): a
  /// taxi sign's face (its mark), its plain lens and the same with a
  /// band across it; a beacon's lens in each of its two colours.
  static const sign = Tex(224, 240, 16, 8);
  static const beacon = Tex(224, 248, 8, 8);
  static const beacon2 = Tex(232, 248, 8, 8);
  static const signPlain = Tex(176, 224, 8, 4);
  static const signBand = Tex(176, 228, 8, 4);

  /// Free for the steps to come: 64 x 6 under the banner and 8 x 8
  /// under the taxi sign's lens.
  static const free = [Tex(192, 186, 64, 6), Tex(176, 232, 8, 8)];

  static const _slots = [
    (240, 96), (240, 112), (240, 128), (224, 144), (240, 144), //
    (192, 224), (208, 224), (224, 224), (240, 224), (192, 240),
    (208, 240), (224, 240), (240, 240), (96, 240), (112, 240),
    (128, 240), (144, 240), (176, 240),
  ];
  static Tex _sw(int i) =>
      Tex(_slots[i].$1.toDouble(), _slots[i].$2.toDouble(), 16, 16);

  /// Swatches: a material's grain in one colour, 16 texels square.
  static final trim = _sw(0),
      dark = _sw(1),
      under = _sw(2),
      bay = _sw(3),
      alloy = _sw(4),
      iron = _sw(5),
      cover = _sw(6),
      battery = _sw(7),
      mirror = _sw(8),
      chrome = _sw(9),
      well = _sw(10),
      jamb = _sw(12),
      seal = _sw(13),
      cowl = _sw(14),
      radiator = _sw(15),
      plastic = _sw(16),
      caliper = _sw(17);
}

/// The box the body's paint is mapped over (car space).
class PaintFrame {
  const PaintFrame({
    required this.length,
    required this.halfWidth,
    required this.y0,
    required this.y1,
    required this.frontY1,
  });
  final double length, halfWidth;

  /// The sides' and back's height range; the front's top.
  final double y0, y1, frontY1;

  double _s(Vector3 p) => (length / 2 - p.x) / length;
  double _z(Vector3 p) => (p.z + halfWidth) / (2 * halfWidth);
  double _v(Vector3 p) => 1 - (p.y - y0) / (y1 - y0);

  (double, double) top(Vector3 p) => Atlas.top.at(_s(p), _z(p));
  (double, double) sideR(Vector3 p) => Atlas.sideR.at(_s(p), _v(p));
  (double, double) sideL(Vector3 p) => Atlas.sideL.at(_s(p), _v(p));
  (double, double) front(Vector3 p) =>
      Atlas.front.at(_z(p), 1 - (p.y - y0) / (frontY1 - y0));
  (double, double) back(Vector3 p) => Atlas.back.at(_z(p), _v(p));

  /// The body's paint for a face facing [n].
  UvMap byNormal(Vector3 n) {
    final ax = n.x.abs(), ay = n.y.abs(), az = n.z.abs();
    if (ay >= ax && ay >= az) {
      if (n.y > 0) return top;
      final m = Atlas.under.mid;
      return (_) => m;
    }
    if (az >= ax) return n.z > 0 ? sideR : sideL;
    return n.x > 0 ? front : back;
  }
}

/// A page being painted (ARGB, not premultiplied; every texel solid).
class Page {
  Page([Uint32List? px])
    : px =
          px ??
          (Uint32List(pageTexels * pageTexels)
            ..fillRange(0, pageTexels * pageTexels, 0xFF808080));
  final Uint32List px;

  /// Paints [t]: [f] gives each texel's colour from its place on the
  /// page ([x], [y]) and in the region ([u], [v]: 0..1 across and down,
  /// at the texel's middle).
  void fill(Tex t, int Function(int x, int y, double u, double v) f) {
    for (var y = t.y.toInt(); y < (t.y + t.h).toInt(); y++) {
      for (var x = t.x.toInt(); x < (t.x + t.w).toInt(); x++) {
        px[y * pageTexels + x] = to15(
          f(x, y, (x + 0.5 - t.x) / t.w, (y + 0.5 - t.y) / t.h),
        );
      }
    }
  }

  /// [t] in [color] with [g]'s grain.
  void swatch(Tex t, Grain g, int color, [double swing = 0.12]) =>
      fill(t, (x, y, _, _) => g.tint(color, x, y, swing));
}
