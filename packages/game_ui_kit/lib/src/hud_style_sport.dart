// Angular Sport: red blocks cut on a slash with a white edge, sharp
// leaning lettering, a red disc of a gauge, boost in rows of dots.
import 'dart:math' as math;

import 'hud_smooth.dart';
import 'touch_smooth.dart';
import 'vg.dart';

class SportStyle extends SmoothStyle {
  @override
  String get id => 'sport';
  @override
  String get name => 'Angular Sport';
  @override
  String get about =>
      'Red blocks cut on a slash with a white edge, sharp leaning '
      'lettering, a red disc gauge, dots for bars';

  static const _f = StrokeFont(
    weight: 0.14,
    width: 0.56,
    slant: 0.14,
    round: 0,
    track: 0.14,
    square: true,
  );
  static const red = 0xFFD8121E, deep = 0xFF8A0A14, pale = 0xFFFFC8CC;

  @override
  StrokeFont get font => _f;
  @override
  StrokeFont get bold => _f.copy(weight: 0.18);
  @override
  int get dim => pale;
  @override
  int get accent => 0xFFFFFFFF;
  @override
  int get warn => 0xFFFFE23A;
  @override
  double sizeOf(String cls) => switch (cls) {
    'huge' => 104,
    'big' => 34,
    'mid' => 20,
    'label' => 10,
    _ => 12,
  };
  @override
  (double, double) get plateInset => (14, 8);
  @override
  (double, double) get barInset => (12, 7);
  @override
  double get rowGap => 3;
  @override
  int get boostCells => 10;

  /// A block with its right end cut on a slash, a white line along the
  /// cut and the foot.
  void block(
    Vg g,
    double x,
    double y,
    double w,
    double h,
    int fill, {
    int line = 0xFFFFFFFF,
  }) {
    final s = math.min(h * 0.5, 18.0);
    g.poly([x, y, x + w, y, x + w - s, y + h, x, y + h], solid(fill));
    g.stroke(
      [x + w, y, x + w - s, y + h, x, y + h],
      2.4,
      solid(line),
      square: true,
    );
  }

  @override
  void backing(
    Vg g,
    double x,
    double y,
    double w,
    double h,
    String state, {
    double? split,
  }) => switch (state) {
    'player' || 'hot' => block(g, x, y, w, h, 0xFFFFFFFF, line: red),
    'accent' => block(g, x, y, w, h, 0xF08A0A14),
    'good' => block(g, x, y, w, h, 0xF01A7A3A),
    _ => block(g, x, y, w, h, 0xF0D8121E),
  };

  @override
  int fieldColour(String state) =>
      state == 'player' || state == 'hot' ? red : ink;
  @override
  int labelColour(String state) =>
      state == 'player' || state == 'hot' ? deep : pale;
  @override
  int iconColour(String icon, String state) =>
      state == 'hot' || state == 'player' ? red : ink;
  @override
  int revColour(double t) => t >= 0.8 ? warn : ink;

  @override
  void barBase(Vg g, double x, double y, double w, double h) =>
      block(g, x, y, w + 8, h, 0xF0D8121E);

  @override
  void bar(
    Vg track,
    Vg lit,
    double x,
    double y,
    double w,
    double h, {
    int cells = 0,
    int Function(double t)? colour,
  }) {
    final c =
        colour ?? (making == 'rev_lights' ? revColour : (double t) => ink);
    final mid = y + h / 2;
    if (cells > 0) {
      final cw = w / cells, r = math.min(h / 2, cw / 2 - 1.5);
      for (var i = 0; i < cells; i++) {
        track.disc(x + (i + 0.5) * cw, mid, r, solid(deep));
        lit.disc(x + (i + 0.5) * cw, mid, r, solid(c(i / cells)));
      }
    } else {
      track.rect(x, mid - 1.5, w, 3, solid(deep));
      lit.rect(x, mid - 2.5, w, 5, solid(c(0)));
    }
  }

  @override
  GaugeArt gauge(GaugeAsk a) {
    const r = 108.0, a0 = 135.0, sweep = 270.0;
    final s = ((r + 6) * 2).ceil() + m * 2;
    final face = Vg(s, s), lit = Vg(s, s);
    final c = s / 2;
    face.disc(c, c, r + 4, solid(0xD0A80E18));
    face.arc(c, c, r, 3, solid(ink));
    face.arc(c, c, r - 16, 12, solid(deep), a0: a0, a1: a0 + sweep);
    if (a.hotFrom < 1) {
      face.arc(
        c,
        c,
        r - 16,
        12,
        solid(0xFF5A0008),
        a0: a0 + sweep * a.hotFrom,
        a1: a0 + sweep,
      );
    }
    lit.arc(c, c, r - 16, 12, solid(ink), a0: a0, a1: a0 + sweep);
    for (var i = 0; i < a.majors; i++) {
      final ang = a0 + sweep * i / (a.majors - 1);
      hudTick(face, c, c, r - 9, r - 2, ang, 2, solid(ink));
      if (i < a.labels.length && (a.labels.length <= 9 || i.isEven)) {
        final (x, y) = hudPolar(c, c, r - 36, ang);
        _f.draw(face, a.labels[i], x, y - 5.5, 11, solid(ink), align: 0);
      }
    }
    face.disc(c, c, 50, solid(red));
    face.arc(c, c, 50, 2.5, solid(ink));
    final cls = a.tacho ? 'mid' : 'big', room = a.tacho ? 'N' : '888';
    if (a.unit != null) {
      _f.draw(face, a.unit!, c, c + 22, 8, solid(pale), align: 0);
    }
    return GaugeArt(
      face,
      {
        'form': 'arc',
        'centre': [c, c],
        'zeroAngle': a0,
        'sweep': sweep,
      },
      lit: lit,
      slots: [
        (
          field(a.tacho ? 'gear' : 'speed', cls, room, 'center'),
          c - this.room(room, cls) / 2,
          c - sizeOf(cls) / 2 - 4,
        ),
      ],
    );
  }

  @override
  void mapFrame(Vg back, Vg ring, double cx, double cy, double rx, double ry) {
    hudEllipse(back, cx, cy, rx, ry, solid(0xD0A80E18));
    hudEllipse(ring, cx, cy, rx, ry, solid(ink), line: 3);
    ring.poly([
      cx - 7,
      cy - ry - 2,
      cx + 7,
      cy - ry - 2,
      cx,
      cy - ry + 10,
    ], solid(ink));
  }

  @override
  Map<String, Object?> get outline => {
    'lineWidth': 3,
    'colour': hex(0xFFFFFFFF),
    'casingWidth': 8,
    'casingColour': hex(deep),
  };

  @override
  void marker(Vg g, String kind, double x, double y, int colour) {
    switch (kind) {
      case 'player':
        g.poly([x, y - 12, x + 10, y, x, y + 12, x - 10, y], solid(deep));
        g.poly([x, y - 9, x + 7, y, x, y + 9, x - 7, y], solid(ink));
      case 'rival':
        g.poly([x, y - 7, x + 6, y + 5, x - 6, y + 5], solid(deep), grow: 1.5);
        g.poly([x, y - 7, x + 6, y + 5, x - 6, y + 5], solid(colour));
      case 'next':
        g.poly([
          x - 7,
          y - 8,
          x + 3,
          y - 8,
          x + 7,
          y,
          x + 3,
          y + 8,
          x - 7,
          y + 8,
          x - 3,
          y,
        ], solid(warn));
      case 'passed':
        g.poly([
          x - 4,
          y - 5,
          x + 2,
          y - 5,
          x + 4,
          y,
          x + 2,
          y + 5,
          x - 4,
          y + 5,
          x - 2,
          y,
        ], solid(pale));
      default:
        super.marker(g, kind, x, y, colour);
    }
  }

  @override
  void lamp(Vg g, double x, double y, double r, int? colour) {
    g.poly([
      x - r * 0.6,
      y - r,
      x + r,
      y - r,
      x + r * 0.6,
      y + r,
      x - r,
      y + r,
    ], solid(colour ?? deep));
    g.stroke(
      [x - r * 0.6, y - r, x + r, y - r, x + r * 0.6, y + r, x - r, y + r],
      2,
      solid(ink),
      closed: true,
      square: true,
    );
  }

  static const _big = StrokeFont(
    weight: 0.18,
    width: 0.56,
    slant: 0.14,
    round: 0.1,
    track: 0.14,
    square: true,
  );

  @override
  void callWord(
    Vg g,
    String text,
    double cx,
    double y,
    double size,
    int colour,
  ) => _big.draw(g, text, cx, y, size, solid(colour), align: 0);

  @override
  void shout(Vg g, String text, double cx, double y, double size, int colour) {
    final tw = _big.measure(text, size), pad = size * 0.28;
    final x0 = cx - tw / 2 - pad, x1 = cx + tw / 2 + pad;
    final y0 = y - pad * 0.6, y1 = y + size + pad * 0.6, s = (y1 - y0) * 0.3;
    g.poly([
      x0 + s,
      y0,
      x1 + s * 0.4,
      y0,
      x1 - s * 0.6,
      y1,
      x0,
      y1,
    ], solid(0xF0D8121E));
    g.stroke(
      [x1 + s * 0.4, y0, x1 - s * 0.6, y1, x0, y1],
      3,
      solid(0xFFFFFFFF),
      square: true,
    );
    callWord(g, text, cx, y, size, colour == 0xFFFFFFFF ? warn : 0xFFFFFFFF);
  }

  @override
  double get touchEase => 0;
  @override
  int touchInk(TouchBox b) => b.lit ? red : ink;

  /// A block with two corners cut on the slash, a white line round the
  /// lower cut.
  @override
  void touchPlate(Vg g, TouchBox b) {
    final s = b.h * 0.3, l = b.u * 1.5;
    final x0 = b.x + l, y0 = b.y + l, x1 = b.x + b.w - l, y1 = b.y + b.h - l;
    final fill = b.lit
        ? 0xF0FFFFFF
        : (b.off ? 0x808A0A14 : (b.ready || b.knob ? 0xF0E8202C : 0xA8D8121E));
    g.poly([
      x0 + s,
      y0,
      x1,
      y0,
      x1,
      y1 - s,
      x1 - s,
      y1,
      x0,
      y1,
      x0,
      y0 + s,
    ], solid(fill));
    final c = solid(b.lit ? red : 0xFFFFFFFF);
    g.stroke(
      [x1, y0 + b.h * 0.2, x1, y1 - s, x1 - s, y1, x0, y1],
      b.u * 2,
      c,
      square: true,
      alpha: b.off ? 0.5 : 1,
    );
    g.stroke(
      [x0, y0 + s + b.u * 5, x0, y0 + s, x0 + s, y0, x0 + s + b.u * 5, y0],
      b.u * 1.2,
      c,
      square: true,
      alpha: b.off ? 0.5 : 1,
    );
  }

  @override
  List<Map<String, Object?>> layout() => [
    at('position', 'topLeft', 0, 0),
    at('lap', 'topLeft', 96, 0),
    at('time', 'topLeft', 0, 78, frame: 'time'),
    at('time', 'topLeft', 0, 136, frame: 'best', scale: 0.8),
    at('time', 'topLeft', 0, 184, frame: 'gap', scale: 0.8),
    at('tacho', 'topRight', -16, 10),
    at('speed_digital', 'topRight', -240, 22),
    at('boost', 'bottomLeft', 0, -24, scale: 1.3),
    at('map_line', 'bottomRight', 0, -24, scale: 0.6),
    at('stat', 'bottomRight', 0, -70, frame: 'progress'),
  ];
}
