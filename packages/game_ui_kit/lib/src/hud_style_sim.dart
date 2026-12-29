// Clean Sim: thin white lettering straight on the picture, no boxes,
// hairline bars. Reads like a driving simulator's overlay.
import 'hud_smooth.dart';
import 'touch_smooth.dart';
import 'vg.dart';

class SimStyle extends SmoothStyle {
  @override
  String get id => 'sim';
  @override
  String get name => 'Clean Sim';
  @override
  String get about =>
      'Thin white lettering straight on the picture, no boxes, hairline '
      'bars and scales';

  static const _f = StrokeFont(
    weight: 0.075,
    width: 0.5,
    round: 0.55,
    track: 0.2,
  );
  @override
  StrokeFont get font => _f;
  @override
  StrokeFont get bold => _f.copy(weight: 0.1);
  @override
  int get accent => 0xFFFFFFFF;
  @override
  int get warn => 0xFFE8433A;
  @override
  double get shadow => 0.5;
  @override
  double sizeOf(String cls) => switch (cls) {
    'huge' => 96,
    'big' => 40,
    'mid' => 22,
    'label' => 9,
    _ => 10,
  };
  @override
  (double, double) get plateInset => (8, 5.5);
  @override
  double get rowGap => 4;

  static const _rows = {
    'leaderboard_row',
    'lap_row',
    'objective',
    'start_lights',
    'wrong_way',
  };
  static const _violet = 0xFFD9A8FF;

  @override
  void backing(
    Vg g,
    double x,
    double y,
    double w,
    double h,
    String state, {
    double? split,
  }) {
    final row = _rows.contains(making);
    if (state == 'player') {
      g.rect(x, y, w, h, solid(0xE0FFFFFF));
      return;
    }
    if (row || state == 'banner') g.rect(x, y, w, h, solid(0x59101418));
    if (state == 'banner') {
      g.rect(x, y, w, 1.5, solid(ink));
      g.rect(x, y + h - 1.5, w, 1.5, solid(ink));
    }
    if (state == 'hot') g.rect(x, y + h - 2, w, 2, solid(warn));
    if (state == 'accent' && row) g.rect(x, y, 3, h, solid(_violet));
  }

  @override
  int fieldColour(String state) => switch (state) {
    'player' => 0xFF101418,
    'hot' => warn,
    'accent' => _violet,
    'good' => good,
    _ => ink,
  };

  @override
  int revColour(double t) => t >= 0.8 ? warn : ink;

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
    final mid = y + h / 2;
    final c =
        colour ?? (making == 'rev_lights' ? revColour : (double t) => ink);
    if (cells > 0) {
      final cw = w / cells;
      for (var i = 0; i < cells; i++) {
        final p = solid(c(i / cells));
        track.rect(x + i * cw, mid - 1.5, cw - 3, 3, p, alpha: 0.35);
        lit.rect(x + i * cw, mid - 2.5, cw - 3, 5, p);
      }
    } else {
      track.rect(x, mid - 1, w, 2, solid(0x60FFFFFF));
      lit.rect(x, mid - 2, w, 4, solid(c(0)));
    }
  }

  @override
  GaugeArt gauge(GaugeAsk a) {
    // A straight scale: ticks, small numbers under them.
    const sw = 300.0;
    final w = sw.ceil() + m * 2 + 16, h = 34 + m * 2;
    final face = Vg(w, h), lit = Vg(w, h);
    final x0 = m + 8.0, y0 = m + 4.0;
    if (a.tacho) {
      const n = 24;
      for (var i = 0; i < n; i++) {
        final p = solid(i / n >= a.hotFrom ? warn : ink);
        face.rect(x0 + i * sw / n, y0 + 2, sw / n - 3, 3, p, alpha: 0.35);
        lit.rect(x0 + i * sw / n, y0, sw / n - 3, 6, p);
      }
    } else {
      face.rect(x0, y0 + 2.5, sw, 1.5, solid(0x70FFFFFF));
      lit.rect(x0, y0 + 1, sw, 4.5, solid(ink));
    }
    for (var i = 0; i < a.majors; i++) {
      final fr = i / (a.majors - 1), x = x0 + sw * fr;
      final c = fr >= a.hotFrom ? warn : ink;
      if (!a.tacho) face.rect(x - 0.75, y0, 1.5, 9, solid(c));
      if (i < a.labels.length) {
        font.draw(face, a.labels[i], x, y0 + 14, 8, solid(c), align: 0);
      }
    }
    if (a.unit != null) {
      font.draw(face, a.unit!, x0 + sw, y0 + 27, 7, solid(dim), align: 1);
    }
    return GaugeArt(face, {
      'form': 'bar',
      'fill': {
        'rect': [x0.round(), 0, sw.round(), h],
        'grow': 'right',
        'cells': ?(a.tacho ? 24 : null),
      },
    }, lit: lit);
  }

  @override
  void mapFrame(Vg back, Vg ring, double cx, double cy, double rx, double ry) {
    hudEllipse(back, cx, cy, rx, ry, solid(0x40101418));
    hudEllipse(ring, cx, cy, rx, ry, solid(ink), line: 1.4, alpha: 0.7);
    ring.rect(cx - 0.75, cy - ry - 3, 1.5, 7, solid(ink));
  }

  @override
  bool get touchLines => true;
  @override
  double get touchTrack => 8;
  @override
  int touchInk(TouchBox b) => b.lit ? 0xFF101418 : ink;

  /// A thin white ring on a breath of dark.
  @override
  void touchPlate(Vg g, TouchBox b) {
    g.rect(
      b.x,
      b.y,
      b.w,
      b.h,
      solid(b.lit ? 0xD8FFFFFF : (b.knob ? 0xC8101418 : 0x59101418)),
      r: b.r,
      alpha: b.off ? 0.6 : 1,
    );
    hudFrame(
      g,
      b.x,
      b.y,
      b.w,
      b.h,
      b.u * (b.ready ? 2.4 : 1.1),
      solid(ink),
      r: b.r,
      alpha: b.off ? 0.35 : 1,
    );
  }

  @override
  List<Map<String, Object?>> layout() => [
    at('position', 'topLeft', 30, 22),
    at('lap', 'topLeft', 136, 22),
    at('leaderboard_row', 'topLeft', 36, 112, rows: 8),
    at('time', 'top', 0, 16, frame: 'time'),
    at('time', 'top', 0, 70, frame: 'best', scale: 0.6),
    at('map_outline', 'topRight', -30, 16, scale: 0.9),
    at('stat', 'topRight', -70, 196, frame: 'progress', scale: 0.7),
    // (One row under a car seen from behind, two bars at its sides.)
    at('tacho', 'bottom', -190, -26),
    at('speed_digital', 'bottom', 60, -22),
    at('gear', 'bottom', 172, -22),
    at('fuel', 'bottom', -270, -90),
    at('boost', 'bottom', 300, -90),
  ];
}
