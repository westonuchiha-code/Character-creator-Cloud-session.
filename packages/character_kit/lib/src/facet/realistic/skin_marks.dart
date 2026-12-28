// Marks on the skin (freckles, moles, scars...): which there are, where
// on a body each may go, how a design keeps them, and the colour each
// takes on a skin. Laid on a body and painted by `skin_mark_places.dart`.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import 'skin_marks.g.dart';

typedef MarkRgb = (double, double, double);

/// The marks, in the sheet's order (4 by 4, 64 texels each).
/// [across]: how wide its picture is on a face, metres.
enum SkinMarkKind {
  lightFreckles('Light freckles', 0.085, grow: 1.6, gain: 1.25),
  denseFreckles('Dense freckles', 0.09, grow: 1.1, gain: 1.25),
  moles('Moles', 0.07),
  ageSpots('Age spots', 0.085, grow: 1, gain: 1.35),
  birthmark('Birthmark', 0.055),
  pigmentLoss('Pigment loss', 0.075),
  sunSpots('Sun spots', 0.075),
  wineStain('Wine stain', 0.08),
  acne('Acne', 0.065),
  rash('Rash', 0.07),
  scab('Scab', 0.045),
  scrapes('Scrapes', 0.06),
  fineScar('Fine scar', 0.06),
  healedCut('Healed cut', 0.06),
  stitches('Stitch marks', 0.06),
  raisedScar('Raised scar', 0.06);

  const SkinMarkKind(this.label, this.across, {this.grow = 0, this.gain = 1});
  final String label;
  final double across;

  /// How much fatter its dots are made than they are drawn (texels of the
  /// sheet), and how much stronger: freckles as fine as they are drawn are
  /// smaller than a texel of the skin's picture and would not be seen.
  final double grow, gain;

  static SkinMarkKind? of(Object? j) =>
      values.where((v) => v.name == j).firstOrNull;

  /// Its colour on [skin] (0-1 each): always seen on it, light or dark.
  MarkRgb on(MarkRgb skin) {
    final dark = 1 - _smooth(0.22, 0.6, _lum(skin));
    MarkRgb times(MarkRgb light, MarkRgb deep) => (
      skin.$1 * (light.$1 + (deep.$1 - light.$1) * dark),
      skin.$2 * (light.$2 + (deep.$2 - light.$2) * dark),
      skin.$3 * (light.$3 + (deep.$3 - light.$3) * dark),
    );
    MarkRgb toward(MarkRgb c, double k) => (
      skin.$1 + (c.$1 - skin.$1) * k,
      skin.$2 + (c.$2 - skin.$2) * k,
      skin.$3 + (c.$3 - skin.$3) * k,
    );
    final c = switch (this) {
      lightFreckles => times((0.76, 0.62, 0.5), (0.55, 0.47, 0.44)),
      denseFreckles => times((0.72, 0.57, 0.46), (0.5, 0.43, 0.4)),
      moles => times((0.42, 0.32, 0.28), (0.38, 0.34, 0.34)),
      ageSpots => times((0.74, 0.6, 0.5), (0.52, 0.46, 0.44)),
      birthmark => times((0.64, 0.5, 0.43), (0.5, 0.42, 0.4)),
      pigmentLoss => toward((1.0, 0.93, 0.88), 0.72),
      sunSpots => times((0.78, 0.63, 0.48), (0.56, 0.5, 0.45)),
      wineStain => times((0.8, 0.42, 0.48), (0.72, 0.4, 0.48)),
      acne => times((0.94, 0.54, 0.5), (1.02, 0.58, 0.52)),
      rash => times((0.96, 0.64, 0.6), (1.05, 0.64, 0.58)),
      scab => times((0.45, 0.22, 0.18), (0.5, 0.27, 0.25)),
      scrapes => times((0.86, 0.42, 0.38), (1.2, 0.54, 0.48)),
      fineScar => toward((1.0, 0.86, 0.82), 0.62 - 0.27 * dark),
      healedCut => times((0.93, 0.68, 0.64), (1.56, 1.42, 1.5)),
      stitches => times((0.87, 0.6, 0.56), (1.52, 1.36, 1.44)),
      raisedScar => times((0.93, 0.65, 0.61), (1.52, 1.34, 1.42)),
    };
    // (Never lost on a skin near its own colour: carried on the way it
    // was going until it shows.)
    final far = markContrast(c, skin);
    if (far >= least || far < 1e-6) return c;
    final k = least / far;
    double on(double s, double v) => (s + (v - s) * k).clamp(0.0, 1.0);
    return (on(skin.$1, c.$1), on(skin.$2, c.$2), on(skin.$3, c.$3));
  }

  /// The least a mark's colour differs from the skin's.
  static const least = 0.085;
}

/// How far apart two colours look, about (0-1).
double markContrast(MarkRgb a, MarkRgb b) {
  // (By eye: the same step is seen more on a dark skin than a light one.)
  double e(double v) => math.pow(v.clamp(0.0, 1.0), 0.8).toDouble();
  final r = e(a.$1) - e(b.$1), g = e(a.$2) - e(b.$2), l = e(a.$3) - e(b.$3);
  return math.sqrt(0.3 * r * r + 0.59 * g * g + 0.11 * l * l);
}

double _lum(MarkRgb c) => 0.3 * c.$1 + 0.59 * c.$2 + 0.11 * c.$3;

double _smooth(double a, double b, double v) {
  final t = ((v - a) / (b - a)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

/// Where the camera looks at an area from: [y] a share of the height,
/// [x] and [span] metres on a body 1.7 m tall, [yaw] the way it is seen
/// from (0 in front).
typedef MarkView = ({double y, double x, double span, double yaw});

/// A place on a body marks go on: a point of the body layout every blood
/// picture uses (`body_blood.dart`: the [part], [turn] of a turn round it
/// from its front, [down] it), and how far from there a mark can be
/// moved ([wide] turns, [high] of the part).
class SkinMarkArea {
  const SkinMarkArea._(
    this.id,
    this.label,
    this.part,
    this.turn,
    this.down, {
    this.wide = 0.1,
    this.high = 0.1,
    this.scale = 1.6,
    this.under,
    required this.view,
  });

  final String id, label, part;
  final double turn, down, wide, high;

  /// How big marks are here beside a face's.
  final double scale;

  /// What may cover it, if anything ('top', 'bottom', 'hat'; 'head': the
  /// hair and the hat).
  final String? under;
  final MarkView view;

  // [a] (a left one) and the same place on the right.
  static List<SkinMarkArea> _both(SkinMarkArea a) => [
    for (final (s, k) in const [('L', 1.0), ('R', -1.0)])
      SkinMarkArea._(
        '${a.id}$s',
        '${s == 'L' ? 'Left' : 'Right'} ${a.label}',
        const {'arm', 'hand', 'leg', 'foot'}.contains(a.part)
            ? '${a.part}$s'
            : a.part,
        a.turn * k,
        a.down,
        wide: a.wide,
        high: a.high,
        scale: a.scale,
        under: a.under,
        view: (
          y: a.view.y,
          x: a.view.x * k,
          span: a.view.span,
          yaw: a.view.yaw * k,
        ),
      ),
  ];

  static const _face = (y: 0.935, x: 0.0, span: 0.34, yaw: 0.0);

  static final all = <SkinMarkArea>[
    const SkinMarkArea._(
      'forehead',
      'Forehead',
      'head',
      0,
      0.42, //
      wide: 0.12,
      high: 0.07,
      scale: 0.9,
      under: 'hat',
      view: _face,
    ),
    ..._both(
      const SkinMarkArea._(
        'temple',
        'temple',
        'head',
        -0.17,
        0.5, //
        wide: 0.05,
        high: 0.09,
        scale: 0.9,
        under: 'hat',
        view: (y: 0.935, x: 0, span: 0.34, yaw: 0.9),
      ),
    ),
    ..._both(
      const SkinMarkArea._(
        'cheek',
        'cheek',
        'head',
        -0.1,
        0.68, //
        wide: 0.06,
        high: 0.07,
        scale: 1,
        view: (y: 0.93, x: 0, span: 0.34, yaw: 0.45),
      ),
    ),
    const SkinMarkArea._(
      'nose',
      'Nose',
      'head',
      0,
      0.665, //
      wide: 0.05,
      high: 0.05,
      scale: 0.8,
      view: _face,
    ),
    ..._both(
      const SkinMarkArea._(
        'jaw',
        'jaw',
        'head',
        -0.15,
        0.79, //
        wide: 0.06,
        high: 0.05,
        scale: 0.9,
        view: (y: 0.92, x: 0, span: 0.34, yaw: 0.8),
      ),
    ),
    const SkinMarkArea._(
      'chin',
      'Chin',
      'head',
      0,
      0.79, //
      wide: 0.07,
      high: 0.025,
      scale: 0.7,
      view: _face,
    ),
    const SkinMarkArea._(
      'scalp',
      'Top of the head',
      'head',
      0,
      0.16, //
      wide: 0.5,
      high: 0.15,
      scale: 1.2,
      under: 'head',
      view: (y: 0.95, x: 0, span: 0.4, yaw: 0),
    ),
    const SkinMarkArea._(
      'scalpBack',
      'Back of the head',
      'head',
      0.5,
      0.5, //
      wide: 0.15,
      high: 0.2,
      scale: 1.2,
      under: 'head',
      view: (y: 0.94, x: 0, span: 0.4, yaw: math.pi),
    ),
    const SkinMarkArea._(
      'neck',
      'Front of the neck',
      'neck',
      0,
      0.5, //
      wide: 0.2,
      high: 0.4,
      scale: 0.9,
      under: 'top',
      view: (y: 0.85, x: 0, span: 0.4, yaw: 0),
    ),
    const SkinMarkArea._(
      'neckBack',
      'Back of the neck',
      'neck',
      0.5,
      0.5, //
      wide: 0.2,
      high: 0.4,
      scale: 0.9,
      under: 'top',
      view: (y: 0.86, x: 0, span: 0.4, yaw: math.pi),
    ),
    ..._both(
      const SkinMarkArea._(
        'chest',
        'chest',
        'torso',
        -0.09,
        0.2, //
        wide: 0.08,
        high: 0.08,
        under: 'top',
        view: (y: 0.75, x: 0, span: 0.6, yaw: 0.15),
      ),
    ),
    const SkinMarkArea._(
      'belly',
      'Belly',
      'torso',
      0,
      0.42, //
      wide: 0.18,
      high: 0.09,
      under: 'top',
      view: (y: 0.62, x: 0, span: 0.6, yaw: 0),
    ),
    ..._both(
      const SkinMarkArea._(
        'upperBack',
        'upper back',
        'torso',
        -0.4,
        0.18, //
        wide: 0.09,
        high: 0.08,
        scale: 1.8,
        under: 'top',
        view: (y: 0.76, x: 0, span: 0.65, yaw: math.pi - 0.15),
      ),
    ),
    const SkinMarkArea._(
      'lowerBack',
      'Lower back',
      'torso',
      0.5,
      0.41, //
      wide: 0.18,
      high: 0.07,
      scale: 1.8,
      under: 'top',
      view: (y: 0.62, x: 0, span: 0.65, yaw: math.pi),
    ),
    ..._both(
      const SkinMarkArea._(
        'shoulder',
        'shoulder',
        'arm',
        0,
        0.14, //
        wide: 0.2,
        high: 0.05,
        scale: 1.3,
        under: 'top',
        view: (y: 0.79, x: 0.16, span: 0.5, yaw: 1.25),
      ),
    ),
    ..._both(
      const SkinMarkArea._(
        'upperArm',
        'upper arm',
        'arm',
        0,
        0.34, //
        wide: 0.5,
        high: 0.1,
        scale: 1.3,
        under: 'top',
        view: (y: 0.71, x: 0.2, span: 0.5, yaw: 1.25),
      ),
    ),
    ..._both(
      const SkinMarkArea._(
        'forearm',
        'forearm',
        'arm',
        0,
        0.78, //
        wide: 0.5,
        high: 0.14,
        scale: 1.2,
        under: 'top',
        view: (y: 0.55, x: 0.24, span: 0.5, yaw: 1.25),
      ),
    ),
    ..._both(
      const SkinMarkArea._(
        'hand',
        'hand',
        'hand',
        0,
        0.28, //
        wide: 0.5,
        high: 0.15,
        scale: 0.9,
        view: (y: 0.46, x: 0.26, span: 0.4, yaw: 1.25),
      ),
    ),
    ..._both(
      const SkinMarkArea._(
        'thigh',
        'thigh',
        'leg',
        -0.06,
        0.3, //
        wide: 0.5,
        high: 0.13,
        scale: 1.7,
        under: 'bottom',
        view: (y: 0.39, x: 0.08, span: 0.65, yaw: 0.3),
      ),
    ),
    ..._both(
      const SkinMarkArea._(
        'knee',
        'knee',
        'leg',
        0,
        0.53, //
        wide: 0.2,
        high: 0.05,
        scale: 1.3,
        under: 'bottom',
        view: (y: 0.28, x: 0.08, span: 0.55, yaw: 0.2),
      ),
    ),
    ..._both(
      const SkinMarkArea._(
        'shin',
        'shin',
        'leg',
        0,
        0.73, //
        wide: 0.22,
        high: 0.12,
        scale: 1.4,
        under: 'bottom',
        view: (y: 0.18, x: 0.08, span: 0.6, yaw: 0.2),
      ),
    ),
    ..._both(
      const SkinMarkArea._(
        'calf',
        'calf',
        'leg',
        0.5,
        0.67, //
        wide: 0.22,
        high: 0.12,
        scale: 1.4,
        under: 'bottom',
        view: (y: 0.2, x: 0.08, span: 0.6, yaw: math.pi - 0.2),
      ),
    ),
  ];

  static final _by = {for (final a in all) a.id: a};
  static SkinMarkArea? of(Object? id) => _by[id];
}

/// One mark on a design.
class SkinMark {
  const SkinMark(
    this.kind,
    this.area, {
    this.x = 0,
    this.y = 0,
    this.size = 1,
    this.turn = 0,
    this.mirror = false,
    this.heaviness = 0.5,
  });
  final SkinMarkKind kind;
  final SkinMarkArea area;

  /// Where in the area, -1 to 1: to the right as one looks at it, and up.
  final double x, y;

  /// Times its usual size ([minSize] to [maxSize]).
  final double size;

  /// Turned clockwise, degrees (-180 to 180).
  final double turn;
  final bool mirror;

  /// How heavy it is: 0 the faintest, 0.5 as it is painted, 1 the
  /// heaviest.
  final double heaviness;

  /// What it covers where the sheet covers [a] (0-1): the sheet's own
  /// see-through parts, thinner or fuller all over, soft at every
  /// heaviness.
  double cover(double a) => heaviness <= 0.5
      ? a * (0.55 + 0.9 * heaviness)
      : 1 - math.pow(1 - a, 1 + (heaviness - 0.5) * 2.4).toDouble();

  /// Its colour on [skin] (a heavy one goes further from the skin's).
  MarkRgb colour(MarkRgb skin) {
    final c = kind.on(skin);
    if (heaviness <= 0.5) return c;
    final k = 1 + (heaviness - 0.5) * 0.7;
    double on(double s, double v) => (s + (v - s) * k).clamp(0.0, 1.0);
    return (on(skin.$1, c.$1), on(skin.$2, c.$2), on(skin.$3, c.$3));
  }

  static const minSize = 0.4, maxSize = 2.4;

  /// The most a design has.
  static const most = 12;

  SkinMark copyWith({
    SkinMarkKind? kind,
    SkinMarkArea? area,
    double? x,
    double? y,
    double? size,
    double? turn,
    bool? mirror,
    double? heaviness,
  }) => SkinMark(
    kind ?? this.kind,
    area ?? this.area,
    x: x ?? this.x,
    y: y ?? this.y,
    size: size ?? this.size,
    turn: turn ?? this.turn,
    mirror: mirror ?? this.mirror,
    heaviness: heaviness ?? this.heaviness,
  );

  static double _r(double v) => (v * 1000).round() / 1000;

  Map<String, Object?> toJson() => {
    'mark': kind.name,
    'area': area.id,
    if (_r(x) != 0) 'x': _r(x),
    if (_r(y) != 0) 'y': _r(y),
    if (_r(size) != 1) 'size': _r(size),
    if (_r(turn) != 0) 'turn': _r(turn),
    if (mirror) 'mirror': true,
    if (_r(heaviness) != 0.5) 'heaviness': _r(heaviness),
  };

  static SkinMark? fromJson(Object? j) {
    if (j is! Map) return null;
    final kind = SkinMarkKind.of(j['mark']), area = SkinMarkArea.of(j['area']);
    if (kind == null || area == null) return null;
    double n(String k, double or, double lo, double hi) =>
        j[k] is num ? (j[k] as num).toDouble().clamp(lo, hi).toDouble() : or;
    return SkinMark(
      kind,
      area,
      x: n('x', 0, -1, 1),
      y: n('y', 0, -1, 1),
      size: n('size', 1, minSize, maxSize),
      turn: n('turn', 0, -180, 180),
      mirror: j['mirror'] == true,
      heaviness: n('heaviness', 0.5, 0, 1),
    );
  }

  static List<SkinMark> listFrom(Object? j) => [
    if (j is List)
      for (final m in j.take(most)) ?fromJson(m),
  ];

  String get key => jsonEncode(toJson());

  @override
  bool operator ==(Object other) => other is SkinMark && other.key == key;

  @override
  int get hashCode => key.hashCode;
}

/// The marks' own pictures.
class SkinMarkArt {
  SkinMarkArt._(this._px);
  static const cell = 64;

  /// The sheet (256 x 256, RGBA, not premultiplied).
  final Uint8List _px;

  static final SkinMarkArt sheet = SkinMarkArt.read(base64Decode(skinMarksPng));

  /// Reads a sheet (a PNG, 4 by 4 marks, clear round them).
  factory SkinMarkArt.read(Uint8List png) {
    final i = img.decodePng(png)!.convert(numChannels: 4);
    if (i.width != cell * 4 || i.height != cell * 4) {
      throw ArgumentError('A sheet of marks is ${cell * 4} texels a side');
    }
    final px = i.getBytes(order: img.ChannelOrder.rgba);
    // (A mark painted right up to its cell's edge fades there: never cut
    // off straight.)
    for (var y = 0; y < cell * 4; y++) {
      for (var x = 0; x < cell * 4; x++) {
        final cx = x % cell, cy = y % cell;
        final inside = [cx, cy, cell - 1 - cx, cell - 1 - cy].reduce(math.min);
        if (inside < 3) {
          final a = (y * cell * 4 + x) * 4 + 3;
          px[a] = px[a] * inside ~/ 3;
        }
      }
    }
    for (final k in SkinMarkKind.values) {
      if (k.grow > 0) _fatten(px, k);
    }
    return SkinMarkArt._(px);
  }

  static void _fatten(Uint8List px, SkinMarkKind k) {
    final was = Uint8List.fromList(px), r = (k.grow + 0.5).floor();
    for (var y = 0; y < cell; y++) {
      for (var x = 0; x < cell; x++) {
        var best = 0.0, from = _at(k, x, y);
        for (var dy = -r; dy <= r; dy++) {
          for (var dx = -r; dx <= r; dx++) {
            final xx = x + dx, yy = y + dy;
            if (xx < 0 || yy < 0 || xx >= cell || yy >= cell) continue;
            final d = math.sqrt(dx * dx + dy * dy);
            final i = _at(k, xx, yy);
            final a = was[i + 3] * (k.grow + 0.5 - d).clamp(0.0, 1.0);
            if (a > best) (best, from) = (a, i);
          }
        }
        final to = _at(k, x, y);
        px.setRange(to, to + 3, was, from);
        px[to + 3] = math.min(255, best * k.gain).round();
      }
    }
  }

  /// Mark [k]'s own picture (64 x 64, RGBA).
  Uint8List tile(SkinMarkKind k) {
    final out = Uint8List(cell * cell * 4);
    for (var y = 0; y < cell; y++) {
      final from = _at(k, 0, y);
      out.setRange(y * cell * 4, (y + 1) * cell * 4, _px, from);
    }
    return out;
  }

  static int _at(SkinMarkKind k, int x, int y) =>
      (((k.index ~/ 4) * cell + y) * cell * 4 + (k.index % 4) * cell + x) * 4;

  late final List<MarkRgb> _mean = [
    for (final k in SkinMarkKind.values)
      () {
        var (r, g, b, a) = (0.0, 0.0, 0.0, 1e-6);
        for (var y = 0; y < cell; y++) {
          for (var x = 0; x < cell; x++) {
            final i = _at(k, x, y), w = _px[i + 3] / 255;
            r += _px[i] * w;
            g += _px[i + 1] * w;
            b += _px[i + 2] * w;
            a += w;
          }
        }
        return (
          math.max(r / a / 255, 0.02),
          math.max(g / a / 255, 0.02),
          math.max(b / a / 255, 0.02),
        );
      }(),
  ];

  /// Mark [k] at ([u], [v]) of its picture (0-1), soft between texels:
  /// how much it covers there, and its colour beside its own mean (1: the
  /// mean).
  (double, MarkRgb) at(SkinMarkKind k, double u, double v) {
    final x = u * cell - 0.5, y = v * cell - 0.5;
    final x0 = x.floor(), y0 = y.floor();
    final fx = x - x0, fy = y - y0;
    var (r, g, b, a) = (0.0, 0.0, 0.0, 0.0);
    for (final (xx, yy, w) in [
      (x0, y0, (1 - fx) * (1 - fy)),
      (x0 + 1, y0, fx * (1 - fy)),
      (x0, y0 + 1, (1 - fx) * fy),
      (x0 + 1, y0 + 1, fx * fy),
    ]) {
      if (xx < 0 || yy < 0 || xx >= cell || yy >= cell) continue;
      final i = _at(k, xx, yy), c = _px[i + 3] / 255 * w;
      r += _px[i] / 255 * c;
      g += _px[i + 1] / 255 * c;
      b += _px[i + 2] / 255 * c;
      a += c;
    }
    if (a < 1e-4) return (0, (1, 1, 1));
    final m = _mean[k.index];
    double by(double v, double mean) => (v / a / mean).clamp(0.2, 1.9);
    return (a, (by(r, m.$1), by(g, m.$2), by(b, m.$3)));
  }
}
