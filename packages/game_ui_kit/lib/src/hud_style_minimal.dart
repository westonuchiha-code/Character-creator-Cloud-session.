// Minimal: as little as can still tell the race. Hairlines, small thin
// rounded lettering, one colour, no boxes; numbers without their names
// where they can do without.
import 'hud_smooth.dart';
import 'touch_smooth.dart';
import 'vg.dart';

class MinimalStyle extends SmoothStyle {
  @override
  String get id => 'minimal';
  @override
  String get name => 'Minimal';
  @override
  String get about =>
      'Hairlines and small thin lettering in one colour, no boxes: as '
      'little as can still tell the race';

  static const _f = StrokeFont(
    weight: 0.06,
    width: 0.5,
    round: 0.9,
    track: 0.24,
  );
  static const _blue = 0xFF7AD8FF;

  @override
  StrokeFont get font => _f;
  @override
  StrokeFont get bold => _f.copy(weight: 0.085);
  @override
  int get dim => 0xB8FFFFFF;
  @override
  int get accent => 0xFFFFFFFF;
  @override
  int get warn => 0xFFFF6A5A;
  @override
  double get shadow => 0.5;
  @override
  double sizeOf(String cls) => switch (cls) {
    'huge' => 72,
    'big' => 28,
    'mid' => 18,
    'label' => 8,
    _ => 9,
  };
  @override
  (double, double) get plateInset => (9, 5);
  @override
  double get rowGap => 2;
  @override
  int get boostCells => 0;

  static const _rows = {'leaderboard_row', 'lap_row', 'objective'};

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
    final c = switch (state) {
      'hot' => warn,
      'accent' => _blue,
      'good' => good,
      _ => 0xFFFFFFFF,
    };
    if (_rows.contains(making)) {
      g.rect(x, y + h - 1, w, 1, solid(c), alpha: state == 'normal' ? 0.3 : 1);
      if (state == 'player') g.disc(x + 3, y + h / 2, 2.4, solid(c));
    } else if (state == 'hot' || state == 'banner') {
      g.rect(x, y + h - 1.4, w, 1.4, solid(c));
      if (state == 'banner') g.rect(x, y, w, 1.4, solid(c));
    }
  }

  @override
  int fieldColour(String state) => switch (state) {
    'hot' => warn,
    'accent' => _blue,
    'good' => good,
    'normal' when _rows.contains(making) => 0xC8FFFFFF,
    _ => ink,
  };
  @override
  int iconColour(String icon, String state) => ink;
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
        colour ??
        (making == 'rev_lights'
            ? revColour
            : (double t) => making == 'boost' ? _blue : ink);
    if (cells > 0) {
      final cw = w / cells;
      for (var i = 0; i < cells; i++) {
        final p = solid(c(i / cells));
        track.disc(x + (i + 0.5) * cw, mid, 1.5, p, alpha: 0.5);
        lit.disc(x + (i + 0.5) * cw, mid, 2.8, p);
      }
    } else {
      track.rect(x, mid - 0.7, w, 1.4, solid(0x80FFFFFF));
      lit.rect(x, mid - 1.5, w, 3, solid(c(0)));
    }
  }

  @override
  GaugeArt gauge(GaugeAsk a) {
    const r = 62.0, a0 = 150.0, sweep = 240.0;
    final s = ((r + 6) * 2).ceil() + m * 2;
    final face = Vg(s, s), lit = Vg(s, s);
    final c = s / 2;
    face.arc(c, c, r, 1.4, solid(0x70FFFFFF), a0: a0, a1: a0 + sweep);
    if (a.hotFrom < 1) {
      face.arc(
        c,
        c,
        r,
        1.4,
        solid(warn),
        a0: a0 + sweep * a.hotFrom,
        a1: a0 + sweep,
      );
    }
    lit.arc(c, c, r, 4, solid(ink), a0: a0, a1: a0 + sweep);
    if (a.labels.isNotEmpty) {
      for (final (i, fr) in [(0, 0.0), (a.labels.length - 1, 1.0)]) {
        final (x, y) = hudPolar(c, c, r - 12, a0 + sweep * fr);
        _f.draw(face, a.labels[i], x, y - 3, 6.5, solid(dim), align: 0);
      }
    }
    final cls = a.tacho ? 'mid' : 'big', room = a.tacho ? 'N' : '888';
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
          c - sizeOf(cls) / 2,
        ),
      ],
    );
  }

  @override
  void mapFrame(Vg back, Vg ring, double cx, double cy, double rx, double ry) {
    hudEllipse(back, cx, cy, rx, ry, solid(0x26000000));
    hudEllipse(ring, cx, cy, rx, ry, solid(ink), line: 1, alpha: 0.5);
  }

  @override
  Map<String, Object?> get outline => {
    'lineWidth': 1.6,
    'colour': hex(ink),
    'casingWidth': 4,
    'casingColour': hex(0x50000000),
  };

  @override
  void marker(Vg g, String kind, double x, double y, int colour) {
    switch (kind) {
      case 'player':
        g.disc(x, y, 6, solid(ink));
      case 'rival':
        g.disc(x, y, 2.6, solid(0xC0FFFFFF));
      case 'next':
        g.arc(x, y, 5, 1.2, solid(ink));
      case 'passed':
        g.disc(x, y, 1.6, solid(dim));
      default:
        g.rect(x - 0.7, y - 7, 1.4, 14, solid(ink));
    }
  }

  @override
  void lamp(Vg g, double x, double y, double r, int? colour) {
    if (colour == null) {
      g.arc(x, y, r * 0.5, 1.2, solid(0xA0FFFFFF));
    } else {
      g.disc(x, y, r * 0.55, solid(colour));
    }
  }

  @override
  bool get touchLines => true;
  @override
  int touchInk(TouchBox b) => b.ready ? _blue : ink;

  /// No button at all: two hairline brackets round the picture.
  @override
  void touchPlate(Vg g, TouchBox b) {
    final p = solid(b.ready ? _blue : ink);
    final r = b.r - b.u, line = b.u * (b.lit ? 2.6 : 0.9);
    if (b.lit) {
      g.rect(b.x, b.y, b.w, b.h, solid(0x47FFFFFF), r: b.r);
    }
    // (A little dark behind, or thin white is lost on a bright road.)
    g.rect(
      b.x,
      b.y,
      b.w,
      b.h,
      solid(b.knob ? 0x90000000 : 0x24000000),
      r: b.r,
      soft: b.u * 5,
    );
    final a = b.off ? 0.4 : 0.9, l = b.x + b.r, q = b.x + b.w - b.r;
    g.arc(l, b.cy, r, line, p, a0: 125, a1: 235, alpha: a);
    g.arc(q, b.cy, r, line, p, a0: -55, a1: 55, alpha: a);
  }

  @override
  List<Map<String, Object?>> layout() => [
    at('map_line', 'top', 0, 14, scale: 1.4),
    at('position', 'topLeft', 36, 14),
    at('lap', 'topRight', -36, 14),
    at('time', 'top', 0, 44, frame: 'time', scale: 0.7),
    at('tacho', 'bottomRight', -40, -22),
    at('speed_digital', 'bottomRight', -190, -40),
    at('boost', 'bottomRight', -44, -14, scale: 0.6),
  ];
}
