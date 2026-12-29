// Car Dash: the instruments of a real car. Chrome-rimmed dials with a
// lit needle, amber readouts in dark windows, a sat-nav screen.
import 'hud_smooth.dart';
import 'touch_smooth.dart';
import 'vg.dart';

class DashStyle extends SmoothStyle {
  @override
  String get id => 'dash';
  @override
  String get name => 'Car Dash';
  @override
  String get about =>
      'A real car\'s instruments: chrome-rimmed dials with a lit needle, '
      'amber readouts in dark windows, a sat-nav screen';

  static const _f = StrokeFont(
    weight: 0.12,
    width: 0.56,
    round: 0.7,
    track: 0.14,
  );
  static const amber = 0xFFFFB03A;
  static const _chrome = [
    0xFFF4F6FA,
    0xFF8E949E,
    0xFF2E3238,
    0xFF9AA0AA,
    0xFF4A4E56,
  ];

  @override
  StrokeFont get font => _f;
  @override
  bool get readout => true;
  @override
  double get segGhost => 0.14;
  @override
  int get ink => amber;
  @override
  int get dim => 0xB0FFB03A;
  @override
  int get accent => amber;
  @override
  double sizeOf(String cls) => switch (cls) {
    'huge' => 96,
    'big' => 34,
    'mid' => 20,
    'label' => 8,
    _ => 11,
  };
  @override
  (double, double) get plateInset => (11, 9);
  @override
  (double, double) get barInset => (9, 8);
  @override
  double get rowGap => 1;
  @override
  int get boostCells => 10;
  @override
  String get mapShape => 'box';

  void _window(Vg g, double x, double y, double w, double h, {int lit = 0}) {
    g.rect(x, y, w, h, vBands(y, y + h, _chrome), r: 6);
    g.rect(x + 1.5, y + 1.5, w - 3, h - 3, solid(0xFF000000), r: 5);
    g.rect(
      x + 4,
      y + 4,
      w - 8,
      h - 8,
      vGrad(y, lit == 0 ? 0xFF1A1206 : lit, y + h, lit == 0 ? 0xFF2A1D08 : lit),
      r: 3,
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
  }) {
    _window(g, x, y, w, h, lit: state == 'player' ? 0xFF4A3308 : 0);
    if (state == 'hot') {
      g.disc(x + w - 11, y + 11, 4, solid(0xFF000000));
      g.disc(x + w - 11, y + 11, 3, solid(warn));
    }
    if (state == 'accent') g.rect(x + 5, y + 6, 2.5, h - 12, solid(amber));
  }

  @override
  void barBase(Vg g, double x, double y, double w, double h) =>
      _window(g, x, y, w, h);

  @override
  int fieldColour(String state) => switch (state) {
    'hot' => 0xFFFF6A4A,
    'good' => 0xFF8AE86A,
    _ => amber,
  };
  @override
  int iconColour(String icon, String state) => amber;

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
        colour ?? (making == 'rev_lights' ? revColour : (double t) => amber);
    final n = cells > 0 ? cells : (w / 9).round();
    final cw = w / n;
    for (var i = 0; i < n; i++) {
      track.rect(x + i * cw, y, cw - 2, h, solid(0xFF3A2C12), r: 1);
      lit.rect(x + i * cw, y, cw - 2, h, solid(c(i / n)), r: 1);
    }
  }

  static const _r = 104.0;

  @override
  GaugeArt gauge(GaugeAsk a) {
    final s = (_r + 12) * 2 + m * 2 + 8;
    final g = Vg(s.ceil(), s.ceil());
    final cx = s / 2, cy = s / 2 - 2;
    g.disc(cx + 3, cy + 7, _r + 11, solid(0x90000000), soft: 12);
    g.disc(cx, cy, _r + 9, vBands(cy - _r - 9, cy + _r + 9, _chrome));
    g.disc(cx, cy, _r + 3, solid(0xFF08080A));
    g.disc(cx, cy, _r, vGrad(cy - _r, 0xFF26272B, cy + _r, 0xFF0C0C0E));
    const a0 = 135.0, sweep = 270.0;
    for (var i = 0; i < a.majors; i++) {
      final fr = i / (a.majors - 1), ang = a0 + sweep * fr;
      final red = fr >= a.hotFrom;
      hudTick(
        g,
        cx,
        cy,
        _r - 15,
        _r - 3,
        ang,
        3,
        solid(red ? warn : 0xFFFFFFFF),
      );
      if (i < a.majors - 1) {
        for (var k = 1; k < 5; k++) {
          hudTick(
            g,
            cx,
            cy,
            _r - 9,
            _r - 3,
            ang + sweep / (a.majors - 1) * k / 5,
            1.3,
            solid(fr + 0.01 >= a.hotFrom ? warn : 0xFFB8BCC4),
          );
        }
      }
      if (i < a.labels.length) {
        final (lx, ly) = hudPolar(cx, cy, _r - 30, ang);
        _f.draw(
          g,
          a.labels[i],
          lx,
          ly - 6.5,
          13,
          solid(red ? 0xFFFF5A4A : 0xFFFFFFFF),
          align: 0,
        );
      }
    }
    if (a.unit != null) {
      final u = a.tacho ? 'RPM X1000' : a.unit!;
      _f.draw(g, u, cx, cy + _r * 0.46, 8, solid(0xFF9AA0AA), align: 0);
    }
    return GaugeArt(g, {
      'form': 'dial',
      'pivot': [cx, cy],
      'zeroAngle': a0,
      'sweep': sweep,
    });
  }

  @override
  Vg needle() {
    final s = ((_r - 8) * 2).ceil() + m * 2;
    final g = Vg(s, s), n = Vg(s, s);
    final c = s / 2;
    n.poly([
      c + _r - 12,
      c,
      c,
      c + 4.5,
      c - 20,
      c,
      c,
      c - 4.5,
    ], solid(0xFFFF4A1E));
    g.glow(n, 5, 0.5);
    g.disc(c, c, 14, solid(0xFF101114));
    g.arc(c, c, 13, 2, solid(0xFF5A5E66));
    return g;
  }

  @override
  void mapFrame(Vg back, Vg ring, double cx, double cy, double rx, double ry) {
    final x = cx - rx, y = cy - ry, w = rx * 2, h = ry * 2;
    back.rect(x, y, w, h, vGrad(y, 0xFF12202E, y + h, 0xFF0A141E), r: 8);
    hudFrame(ring, x - 3, y - 3, w + 6, h + 6, 6, solid(0xFF000000), r: 11);
    hudFrame(
      ring,
      x - 4,
      y - 4,
      w + 8,
      h + 8,
      1.5,
      vBands(y, y + h, _chrome),
      r: 12,
    );
  }

  @override
  Map<String, Object?> get outline => {
    'lineWidth': 5,
    'colour': hex(0xFFC8D0DC),
    'casingWidth': 9,
    'casingColour': hex(0xFF3A4A5C),
  };

  @override
  void marker(Vg g, String kind, double x, double y, int colour) =>
      super.marker(
        g,
        kind,
        x,
        y,
        kind == 'player' || kind == 'next' ? amber : colour,
      );

  @override
  void shout(Vg g, String text, double cx, double y, double size, int colour) {
    final tw = lettersWide(text, size, heavy: true);
    _window(g, cx - tw / 2 - 18, y - 14, tw + 36, size + 28);
    callWord(g, text, cx, y, size, colour);
  }

  @override
  int touchInk(TouchBox b) => b.lit ? 0xFFFFE0A0 : amber;

  /// A small instrument: a chrome rim round a dark window.
  @override
  void touchPlate(Vg g, TouchBox b) {
    final rim = b.u * (b.knob ? 3 : 4);
    final i = b.inset(rim);
    g.rect(
      i.x,
      i.y,
      i.w,
      i.h,
      b.lit
          ? vGrad(i.y, 0xE0704A0C, i.y + i.h, 0xE0A86A10)
          : vGrad(i.y, 0x9C1A1206, i.y + i.h, 0x9C2A1D08),
      r: i.r,
    );
    hudFrame(
      g,
      b.x,
      b.y,
      b.w,
      b.h,
      rim,
      vBands(b.y, b.y + b.h, _chrome),
      r: b.r,
    );
    hudFrame(g, i.x, i.y, i.w, i.h, b.u, solid(0xFF000000), r: i.r);
    if (b.lit || b.ready) {
      final k = b.inset(rim + b.u * 1.5);
      hudFrame(g, k.x, k.y, k.w, k.h, b.u * 1.4, solid(amber), r: k.r);
    }
  }

  @override
  List<Map<String, Object?>> layout() => [
    // (The dials in the corners: a car seen from behind is in the middle.)
    at('speedo', 'bottomLeft', 14, -4),
    at('tacho', 'bottomRight', -14, -4),
    at('speed_digital', 'bottom', -32, -14),
    at('gear', 'bottom', 70, -14),
    at('fuel', 'topLeft', 30, 214),
    at('temp', 'topLeft', 30, 250),
    at('position', 'topLeft', 30, 26),
    at('lap', 'topLeft', 130, 26),
    at('time', 'topLeft', 30, 100, frame: 'time'),
    at('time', 'topLeft', 30, 150, frame: 'best'),
    at('map_flat', 'topRight', -26, 22),
    at('boost', 'topRight', -30, 216),
  ];
}
