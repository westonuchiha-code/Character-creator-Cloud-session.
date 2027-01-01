// Neon Night: nothing but glowing lines. Thin leaning lettering in cyan
// and magenta light, a ticked rev arc, a tilted map that turns with the
// car. For street racing after dark.
import 'hud_smooth.dart';
import 'touch_smooth.dart';
import 'vg.dart';

class NeonStyle extends SmoothStyle {
  @override
  String get id => 'neon';
  @override
  String get name => 'Neon Night';
  @override
  String get about =>
      'Glowing cyan and magenta lines, thin leaning lettering, a ticked '
      'rev arc: street racing after dark';

  static const _f = StrokeFont(
    weight: 0.07,
    width: 0.6,
    slant: 0.18,
    round: 0.25,
    track: 0.2,
  );
  static const cyan = 0xFF4AF2FF, pink = 0xFFFF4AD0;

  @override
  StrokeFont get font => _f;
  @override
  StrokeFont get bold => _f.copy(weight: 0.09);
  @override
  bool get dusk => true;
  @override
  int get ink => cyan;
  @override
  int get dim => pink;
  @override
  int get accent => pink;
  @override
  int get warn => 0xFFFF3A5A;
  @override
  double get glowR => 8;
  @override
  double get glowK => 1.4;
  @override
  double sizeOf(String cls) => switch (cls) {
    'huge' => 104,
    'big' => 40,
    'mid' => 22,
    'label' => 11,
    _ => 11,
  };
  @override
  (double, double) get plateInset => (16, 6);
  @override
  double get rowGap => 4;
  @override
  int get boostCells => 14;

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
      'player' => 0xFFFFFFFF,
      'hot' => warn,
      'accent' => pink,
      'good' => good,
      _ => cyan,
    };
    if (_rows.contains(making)) {
      g.rect(
        x + 2,
        y + h / 2 - 4,
        8,
        8,
        solid(c),
        alpha: state == 'normal' ? 0.7 : 1,
      );
    } else if (state == 'banner' ||
        making == 'start_lights' ||
        making == 'wrong_way') {
      g.rect(x, y, w, h, solid(0x66060A1E));
      hudFrame(g, x, y, w, h, 2, solid(state == 'hot' ? warn : cyan));
    } else if (state == 'hot') {
      g.rect(x, y + h - 2, w, 2, solid(warn));
    }
  }

  @override
  int fieldColour(String state) => switch (state) {
    'player' => 0xFFFFFFFF,
    'hot' => warn,
    'accent' => pink,
    'good' => good,
    _ => cyan,
  };
  @override
  int iconColour(String icon, String state) => pink;
  @override
  int revColour(double t) => t >= 0.8 ? pink : cyan;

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
        colour ??
        (making == 'rev_lights'
            ? revColour
            : (double t) => making == 'boost' ? pink : cyan);
    if (cells > 0) {
      final cw = w / cells, s = h * 0.4;
      for (var i = 0; i < cells; i++) {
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
        track.poly(pts, solid(c(i / cells)), alpha: 0.22);
        lit.poly(pts, solid(c(i / cells)));
      }
    } else {
      track.rect(x, y + h / 2 - 0.8, w, 1.6, solid(c(0)), alpha: 0.45);
      lit.rect(x, y + h / 2 - 1.7, w, 3.4, solid(c(0)));
    }
  }

  @override
  GaugeArt gauge(GaugeAsk a) {
    const r = 104.0, a0 = 135.0, sweep = 270.0;
    final s = ((r + 14) * 2).ceil() + m * 2;
    final face = Vg(s, s), lit = Vg(s, s);
    final c = s / 2;
    face.arc(c, c, r + 12, 2, solid(cyan), a0: a0, a1: a0 + sweep);
    const n = 36;
    for (var i = 0; i <= n; i++) {
      final fr = i / n, ang = a0 + sweep * fr;
      final col = solid(fr >= (a.tacho ? a.hotFrom : 0.86) ? pink : cyan);
      final r0 = r - (i % 4 == 0 ? 16 : 9);
      hudTick(face, c, c, r0, r, ang, 1.6, col, alpha: 0.45);
      hudTick(lit, c, c, r0, r, ang, 3.4, col);
    }
    for (var i = 0; i < a.labels.length; i += a.labels.length > 8 ? 2 : 1) {
      final (x, y) = hudPolar(c, c, r - 30, a0 + sweep * i / (a.majors - 1));
      _f.draw(face, a.labels[i], x, y - 6, 12, solid(cyan), align: 0);
    }
    if (a.unit != null) {
      _f.draw(face, a.unit!, c, c + r * 0.72, 10, solid(pink), align: 0);
    }
    return GaugeArt(
      face,
      {
        'form': 'arc',
        'centre': [c, c],
        'zeroAngle': a0 - 1.5,
        'sweep': sweep + 3,
        'steps': n,
      },
      lit: lit,
      slots: [
        (
          field(
            a.tacho ? 'gear' : 'speed',
            a.tacho ? 'mid' : 'big',
            a.tacho ? 'N' : '888',
            'center',
          ),
          c - room(a.tacho ? 'N' : '888', a.tacho ? 'mid' : 'big') / 2,
          c - sizeOf(a.tacho ? 'mid' : 'big') / 2,
        ),
      ],
    );
  }

  @override
  void mapFrame(Vg back, Vg ring, double cx, double cy, double rx, double ry) {
    hudEllipse(back, cx, cy, rx, ry, solid(0x66060A1E));
    hudEllipse(ring, cx, cy, rx, ry, solid(cyan), line: 2, alpha: 0.85);
  }

  @override
  Map<String, Object?> get outline => {
    'lineWidth': 3,
    'colour': hex(cyan),
    'casingWidth': 12,
    'casingColour': hex(0x594AF2FF),
  };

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
        ], solid(0xFFFFFFFF));
      case 'rival':
        g.disc(x, y, 4, solid(colour));
      case 'next':
        g.arc(x, y, 7, 2, solid(pink));
      case 'passed':
        g.disc(x, y, 2.5, solid(cyan));
      default:
        hudFrame(g, x - 6, y - 6, 12, 12, 2, solid(0xFFFFFFFF));
        g.rect(x - 2, y - 2, 4, 4, solid(0xFFFFFFFF));
    }
  }

  @override
  void lamp(Vg g, double x, double y, double r, int? colour) {
    g.arc(
      x,
      y,
      r - 2,
      2,
      solid(colour ?? cyan),
      alpha: colour == null ? 0.5 : 1,
    );
    if (colour != null) g.disc(x, y, r - 7, solid(colour));
  }

  int _touchLight(TouchBox b) => switch (b.kind) {
    'touch_brake' => warn,
    'touch_drift' ||
    'touch_boost' ||
    'touch_attack' ||
    'touch_cast' ||
    'touch_shoot' ||
    'touch_throw' => pink,
    _ => cyan,
  };
  @override
  int get touchRoom => 36;
  @override
  bool get touchLines => true;
  @override
  int touchInk(TouchBox b) => b.lit ? 0xFFFFFFFF : _touchLight(b);

  /// A tube bent round eight corners, a second thin one inside it.
  @override
  void touchPlate(Vg g, TouchBox b) {
    final c = _touchLight(b), a = b.off ? 0.35 : 1.0;
    final o = b.inset(b.u * 1.5), i = b.inset(b.u * 6);
    g.poly(o.cutCorners(), solid(b.knob ? 0xD8060A1E : 0x6E060A1E));
    if (b.lit || b.ready) {
      g.poly(o.cutCorners(), solid(c), alpha: b.lit ? 0.5 : 0.16);
    }
    g.stroke(o.cutCorners(), b.u * 1.7, solid(c), closed: true, alpha: a);
    g.stroke(
      i.cutCorners(),
      b.u * 0.7,
      solid(b.lit ? 0xFFFFFFFF : c),
      closed: true,
      alpha: a * 0.6,
    );
  }

  @override
  List<Map<String, Object?>> layout() => [
    at('lap', 'topLeft', 18, 12),
    at('position', 'topRight', -18, 12),
    at('leaderboard_row', 'topLeft', 20, 120, rows: 5),
    at('time', 'top', 0, 10, frame: 'time'),
    at('map_tilted', 'bottomLeft', 20, -30),
    at('tacho', 'bottomRight', -24, -6),
    at('speed_digital', 'bottomRight', -270, -30),
    at('boost', 'bottom', 0, -22),
  ];
}
