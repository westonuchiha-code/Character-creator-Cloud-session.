// Glass: leaning panes of tinted glass with a lit top edge, sharp
// italic lettering, a half ring of glass blocks for a gauge. A future
// racer's cockpit.
import 'dart:math' as math;

import 'hud_smooth.dart';
import 'touch_smooth.dart';
import 'vg.dart';

class GlassStyle extends SmoothStyle {
  @override
  String get id => 'glass';
  @override
  String get name => 'Glass';
  @override
  String get about =>
      'Leaning panes of tinted glass with a lit edge, sharp italic '
      'lettering, gauges of glass blocks: a future racer';

  static const _f = StrokeFont(
    weight: 0.11,
    width: 0.64,
    slant: 0.22,
    round: 0,
    track: 0.18,
    square: true,
  );
  static const teal = 0xFF58F0D8, edge = 0xFFC8FFF6, gold = 0xFFFFE25A;

  @override
  StrokeFont get font => _f;
  @override
  StrokeFont get bold => _f.copy(weight: 0.15);
  @override
  bool get dusk => true;
  @override
  int get dim => edge;
  @override
  int get accent => teal;
  @override
  int get warn => 0xFFFF5A6A;
  @override
  int get good => 0xFF58F08A;
  @override
  double sizeOf(String cls) => switch (cls) {
    'huge' => 100,
    'big' => 40,
    'mid' => 20,
    'label' => 9,
    _ => 12,
  };
  @override
  (double, double) get plateInset => (20, 9);
  @override
  (double, double) get barInset => (0, 3);
  @override
  double get rowGap => 8;
  @override
  int get boostCells => 12;
  @override
  String get mapShape => 'box';

  /// A leaning pane: tinted, brighter above, a lit top edge.
  void pane(
    Vg g,
    double x,
    double y,
    double w,
    double h, {
    int tint = 0xFF0C5A66,
    int top = edge,
  }) {
    final s = math.min(h * 0.3, 16.0);
    g.poly([
      x + s,
      y,
      x + w,
      y,
      x + w - s,
      y + h,
      x,
      y + h,
    ], vGrad(y, faded(tint, 0.66), y + h, faded(tint, 0.34)));
    final k = h * 0.4, ks = s * 0.4;
    g.poly([
      x + s,
      y,
      x + w,
      y,
      x + w - ks,
      y + k,
      x + s - ks,
      y + k,
    ], solid(0x16FFFFFF));
    g.stroke([x + s, y + 1, x + w, y + 1], 2, solid(top), square: true);
    g.stroke(
      [x, y + h - 0.5, x + w - s, y + h - 0.5],
      1,
      solid(faded(edge, 0.4)),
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
    'player' => pane(g, x, y, w, h, tint: 0xFF6A5A0C, top: gold),
    'hot' => pane(g, x, y, w, h, tint: 0xFF6A0C22, top: warn),
    'accent' => pane(g, x, y, w, h, tint: 0xFF14306A),
    'good' => pane(g, x, y, w, h, tint: 0xFF0C5A2E, top: good),
    _ => pane(g, x, y, w, h),
  };

  @override
  int fieldColour(String state) => switch (state) {
    'player' => gold,
    'hot' => 0xFFFFB0B8,
    'accent' => teal,
    _ => ink,
  };
  @override
  int iconColour(String icon, String state) => icon == 'done'
      ? good
      : (state == 'bar' ? teal : super.iconColour(icon, state));
  @override
  int revColour(double t) => t >= 0.8 ? warn : teal;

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
        colour ?? (making == 'rev_lights' ? revColour : (double t) => teal);
    final n = cells > 0 ? cells : (w / 20).round();
    final cw = w / n, s = h * 0.45;
    for (var i = 0; i < n; i++) {
      final x0 = x + i * cw;
      final pts = [
        x0 + s,
        y,
        x0 + cw - 3 + s,
        y,
        x0 + cw - 3,
        y + h,
        x0,
        y + h,
      ];
      track.poly(pts, solid(0x700C5A66));
      lit.poly(pts, solid(c(i / n)));
      lit.stroke(
        [x0 + s, y + 0.5, x0 + cw - 3 + s, y + 0.5],
        1.2,
        solid(0xC0FFFFFF),
        square: true,
      );
    }
  }

  @override
  GaugeArt gauge(GaugeAsk a) {
    // A half ring of glass blocks.
    const r = 112.0, a0 = 180.0, sweep = 180.0, n = 24;
    final w = ((r + 16) * 2).ceil() + m * 2, h = (r + 16).ceil() + 26 + m * 2;
    final face = Vg(w, h), lit = Vg(w, h);
    final cx = w / 2, cy = m + r + 16;
    for (var i = 0; i < n; i++) {
      final b0 = a0 + sweep * i / n + 0.9, b1 = a0 + sweep * (i + 1) / n - 0.9;
      final hot = (i + 0.5) / n >= a.hotFrom;
      face.arc(cx, cy, r, 20, solid(0x700C5A66), a0: b0, a1: b1);
      lit.arc(cx, cy, r, 20, solid(hot ? warn : teal), a0: b0, a1: b1);
      lit.arc(cx, cy, r + 9, 2, solid(0xC0FFFFFF), a0: b0, a1: b1);
    }
    face.arc(cx, cy, r + 14, 1.5, solid(edge), a0: a0, a1: a0 + sweep);
    for (var i = 0; i < a.labels.length; i += a.labels.length > 8 ? 3 : 2) {
      final (x, y) = hudPolar(cx, cy, r - 26, a0 + sweep * i / (a.majors - 1));
      _f.draw(face, a.labels[i], x, y - 5, 10, solid(edge), align: 0);
    }
    final cls = a.tacho ? 'mid' : 'big', room = a.tacho ? 'N' : '888';
    pane(face, cx - 62, cy - 50, 124, 62);
    if (a.unit != null) {
      _f.draw(face, a.unit!, cx, cy + 16, 9, solid(teal), align: 0);
    }
    return GaugeArt(
      face,
      {
        'form': 'arc',
        'centre': [cx, cy],
        'zeroAngle': a0,
        'sweep': sweep,
        'steps': n,
      },
      lit: lit,
      slots: [
        (
          field(a.tacho ? 'gear' : 'speed', cls, room, 'center'),
          cx - this.room(room, cls) / 2,
          cy - 19 - sizeOf(cls) / 2,
        ),
      ],
    );
  }

  @override
  void mapFrame(Vg back, Vg ring, double cx, double cy, double rx, double ry) {
    final x = cx - rx, y = cy - ry, w = rx * 2, h = ry * 2;
    back.rect(x, y, w, h, vGrad(y, 0xA80C2A46, y + h, 0x560C2A46));
    back.rect(x, y, w, h * 0.4, solid(0x12FFFFFF));
    ring.rect(x, y, w, 2, solid(edge));
    ring.rect(x, y + h - 1, w, 1, solid(faded(edge, 0.4)));
    ring.poly([x, y, x + 16, y, x, y + 16], solid(edge));
  }

  @override
  Map<String, Object?> get outline => {
    'lineWidth': 3,
    'colour': hex(teal),
    'casingWidth': 9,
    'casingColour': hex(0x4058F0D8),
  };

  // Big words with their corners a little eased: sharp ones spike.
  static const _big = StrokeFont(
    weight: 0.15,
    width: 0.64,
    slant: 0.22,
    round: 0.12,
    track: 0.18,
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
  void marker(Vg g, String kind, double x, double y, int colour) {
    switch (kind) {
      case 'player':
        g.poly([
          x,
          y - 10,
          x + 8,
          y + 8,
          x,
          y + 3.5,
          x - 8,
          y + 8,
        ], solid(gold));
      case 'rival':
        g.poly([x, y - 5, x + 5, y, x, y + 5, x - 5, y], solid(colour));
      case 'next':
        g.poly([x, y - 8, x + 8, y, x, y + 8, x - 8, y], solid(teal));
        g.poly([x, y - 4, x + 4, y, x, y + 4, x - 4, y], solid(0xFF0C2A46));
      case 'passed':
        g.poly(
          [x, y - 4, x + 4, y, x, y + 4, x - 4, y],
          solid(edge),
          alpha: 0.6,
        );
      default:
        super.marker(g, kind, x, y, colour);
    }
  }

  @override
  void lamp(Vg g, double x, double y, double r, int? colour) {
    final pts = <double>[
      for (var k = 0; k < 6; k++) ...[
        x + math.cos((k * 60 + 30) * math.pi / 180) * r,
        y + math.sin((k * 60 + 30) * math.pi / 180) * r,
      ],
    ];
    g.poly(pts, solid(colour ?? 0x900C5A66));
    g.stroke(pts, 1.5, solid(edge), closed: true);
  }

  @override
  double get touchEase => 0;
  @override
  int touchInk(TouchBox b) =>
      b.lit ? 0xFF06363C : (b.ready ? gold : 0xFFF2FFFD);

  /// A six-sided pane, lit along its upper edge like the others.
  @override
  void touchPlate(Vg g, TouchBox b) {
    final o = b.inset(b.u * 0.8), p = o.hexagon;
    final tint = b.lit ? teal : 0xFF0C5A66;
    final top = b.lit || b.knob ? 0.92 : 0.66,
        foot = b.lit ? 0.72 : (b.knob ? 0.8 : 0.36);
    g.poly(p, vGrad(b.y, faded(tint, top), b.y + b.h, faded(tint, foot)));
    final q = o.h * 0.27, k = 0.42;
    g.poly([
      o.x + q * (1 - k * 2 * 0.5),
      o.y + o.h * k * 0.5,
      o.x + q,
      o.y,
      o.x + o.w - q,
      o.y,
      o.x + o.w - q * (1 - k),
      o.y + o.h * k * 0.5,
    ], solid(0x26FFFFFF));
    final c = b.ready ? gold : edge;
    g.stroke(p, b.u * 0.7, solid(faded(c, b.off ? 0.3 : 0.55)), closed: true);
    g.stroke(
      [p[0], p[1], p[2], p[3], p[4], p[5], p[6], p[7]],
      b.u * 1.6,
      solid(faded(c, b.off ? 0.5 : 1)),
    );
  }

  @override
  List<Map<String, Object?>> layout() => [
    at('position', 'topLeft', 30, 28),
    at('progress', 'top', 0, 34),
    at('lap', 'top', -110, 62, scale: 0.8),
    at('time', 'top', 100, 62, frame: 'time', scale: 0.8),
    at('leaderboard_row', 'topLeft', 30, 150, rows: 4),
    at('objective', 'right', -30, -20, frame: 'todo'),
    at('objective', 'right', -30, 22, frame: 'done'),
    at('gear', 'bottomLeft', 30, -34),
    at('speed_digital', 'bottomLeft', 96, -34),
    at('rev_lights', 'bottomLeft', 100, -14),
    at('map_outline', 'bottomRight', -30, -30),
    at('boost', 'bottom', 0, -34),
  ];
}
