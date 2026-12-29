// Trip Computer: grey-cased liquid-crystal screens. Dark bars of digits
// on a grey-green glass, block bar graphs, a map in dots. One colour.
import 'hud_smooth.dart';
import 'touch_smooth.dart';
import 'vg.dart';

class LcdStyle extends SmoothStyle {
  @override
  String get id => 'lcd';
  @override
  String get name => 'Trip Computer';
  @override
  String get about =>
      'Grey-cased liquid-crystal screens: dark bar digits on grey-green '
      'glass, block bar graphs, a map in dots';

  static const _f = StrokeFont(
    weight: 0.13,
    width: 0.6,
    round: 0,
    track: 0.16,
    square: true,
  );
  static const dark = 0xFF1A2416, ghost = 0x1A1A2416, glass = 0xFFB8C4A0;

  @override
  StrokeFont get font => _f;
  @override
  bool get readout => true;
  @override
  double get segGhost => 0.1;
  @override
  int get ink => dark;
  @override
  int get dim => dark;
  @override
  int get accent => dark;
  @override
  double sizeOf(String cls) => switch (cls) {
    'huge' => 92,
    'big' => 40,
    'mid' => 22,
    'label' => 9,
    _ => 11,
  };
  @override
  (double, double) get plateInset => (13, 11);
  @override
  (double, double) get barInset => (12, 10);
  @override
  double get rowGap => -3;
  @override
  int get boostCells => 8;
  @override
  String get mapShape => 'box';

  /// A screen in its case; [lit]: the glass dark, for light figures.
  void screen(
    Vg g,
    double x,
    double y,
    double w,
    double h, {
    bool lit = false,
  }) {
    g.rect(x, y, w, h, vGrad(y, 0xFF3A3E44, y + h, 0xFF1E2024), r: 7);
    if (lit) {
      g.rect(x + 5, y + 5, w - 10, h - 10, solid(0xFF26301F), r: 3);
    } else {
      g.rect(
        x + 5,
        y + 5,
        w - 10,
        h - 10,
        vGrad(y, 0xFFAEBB96, y + h, 0xFFC2CCA8),
        r: 3,
      );
      g.rect(x + 5, y + 5, w - 10, 4, solid(0x30000000), r: 2, soft: 4);
    }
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
    final lit = state == 'player' || state == 'hot';
    screen(g, x, y, w, h, lit: lit);
    if (state == 'accent') g.rect(x + 7, y + 8, 3, h - 16, solid(dark));
  }

  @override
  void barBase(Vg g, double x, double y, double w, double h) =>
      screen(g, x, y, w, h);

  @override
  int fieldColour(String state) =>
      state == 'player' || state == 'hot' ? 0xFFC2CCA8 : dark;
  @override
  int labelColour(String state) => fieldColour(state);
  @override
  int iconColour(String icon, String state) => fieldColour(state);
  @override
  int revColour(double t) => dark;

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
    if (making == 'sector') {
      // One colour: a sector's mark tells by its pattern.
      final c = colour?.call(0);
      track.rect(x, y, w, h, solid(ghost));
      if (c == SmoothStyle.sectorBest) {
        lit.rect(x, y, w, h, solid(dark));
      } else if (c == SmoothStyle.sectorFaster) {
        for (var i = 0; i < 7; i++) {
          lit.rect(x + i * w / 7, y, w / 7 - 3, h, solid(dark));
        }
      } else {
        hudFrame(lit, x, y, w, h, 2, solid(dark));
      }
      return;
    }
    final n = cells > 0 ? cells : (w / 11).round();
    final cw = w / n;
    for (var i = 0; i < n; i++) {
      // Shift lights grow towards the end.
      final up = making == 'rev_lights' && i / n >= 0.8 ? 3.0 : 0.0;
      track.rect(x + i * cw, y - up, cw - 3, h + up, solid(ghost));
      lit.rect(x + i * cw, y - up, cw - 3, h + up, solid(dark));
    }
  }

  @override
  GaugeArt gauge(GaugeAsk a) {
    // A bar graph that climbs, the scale under it.
    const sw = 286.0, n = 26;
    final w = sw.ceil() + 28 + m * 2, h = 78 + m * 2;
    final face = Vg(w, h), lit = Vg(w, h);
    screen(face, m.toDouble(), m.toDouble(), w - m * 2.0, 78);
    final x0 = m + 14.0, base = m + 50.0;
    for (var i = 0; i < n; i++) {
      final fr = i / (n - 1);
      final bh = 12 + 24 * fr * fr + (fr >= a.hotFrom ? 4 : 0);
      face.rect(x0 + i * sw / n, base - bh, sw / n - 3, bh, solid(ghost));
      lit.rect(x0 + i * sw / n, base - bh, sw / n - 3, bh, solid(dark));
    }
    if (a.hotFrom < 1) {
      face.rect(
        x0 + sw * a.hotFrom,
        base + 3,
        sw * (1 - a.hotFrom) - 3,
        2.5,
        solid(dark),
      );
    }
    for (var i = 0; i < a.labels.length; i++) {
      if (a.labels.length > 9 && i.isOdd) continue;
      final fr = i / (a.majors - 1);
      _f.draw(
        face,
        a.labels[i],
        x0 + (sw - 3) * fr,
        base + 9,
        8,
        solid(dark),
        align: i == 0 ? -1 : (fr == 1 ? 1 : 0),
      );
    }
    if (a.unit != null) _f.draw(face, a.unit!, x0, m + 12.0, 8, solid(dark));
    return GaugeArt(face, {
      'form': 'bar',
      'fill': {
        'rect': [x0.round(), 0, sw.round(), h],
        'grow': 'right',
        'cells': n,
      },
    }, lit: lit);
  }

  @override
  void mapFrame(Vg back, Vg ring, double cx, double cy, double rx, double ry) {
    final x = cx - rx, y = cy - ry, w = rx * 2, h = ry * 2;
    back.rect(x, y, w, h, vGrad(y, 0xFFAEBB96, y + h, 0xFFC2CCA8), r: 3);
    hudFrame(
      ring,
      x - 4,
      y - 4,
      w + 8,
      h + 8,
      7,
      vGrad(y, 0xFF3A3E44, y + h, 0xFF1E2024),
      r: 8,
    );
    ring.rect(x, y, w, 4, solid(0x30000000), soft: 4);
  }

  @override
  Map<String, Object?> get outline => {
    'lineWidth': 4,
    'colour': hex(dark),
    'casingWidth': 0,
    'casingColour': hex(0x00000000),
    'dots': 5,
  };

  @override
  void marker(Vg g, String kind, double x, double y, int colour) {
    switch (kind) {
      case 'player':
        g.rect(x - 7, y - 7, 14, 14, solid(dark));
        g.rect(x - 3, y - 3, 6, 6, solid(glass));
      case 'rival':
        g.rect(x - 4, y - 4, 8, 8, solid(dark));
      case 'next':
        hudFrame(g, x - 7, y - 7, 14, 14, 3, solid(dark));
      case 'passed':
        g.rect(x - 2, y - 2, 4, 4, solid(dark));
      default:
        for (var i = 0; i < 9; i++) {
          if (i.isEven) {
            g.rect(
              x - 7.5 + (i % 3) * 5,
              y - 7.5 + (i ~/ 3) * 5,
              5,
              5,
              solid(dark),
            );
          }
        }
    }
  }

  @override
  void lamp(Vg g, double x, double y, double r, int? colour) => g.rect(
    x - r + 2,
    y - r + 2,
    r * 2 - 4,
    r * 2 - 4,
    solid(colour == null ? ghost : dark),
    r: 2,
  );

  @override
  void shout(Vg g, String text, double cx, double y, double size, int colour) {
    final tw = lettersWide(text, size, heavy: true), pad = size * 0.24 + 8;
    screen(g, cx - tw / 2 - pad, y - pad * 0.7, tw + pad * 2, size + pad * 1.4);
    callWord(g, text, cx, y, size, dark);
  }

  @override
  double get touchEase => 0;
  @override
  int touchInk(TouchBox b) => b.lit ? 0xFFC2CCA8 : dark;
  @override
  int touchHover(TouchBox b) => 0xFFF2F8DC;

  /// A key with a little screen in it: the glass goes dark when pressed.
  @override
  void touchPlate(Vg g, TouchBox b) {
    final rim = b.u * (b.h < 60 * b.u ? 2.6 : 4), r = b.u * 9;
    final i = b.inset(rim);
    g.rect(
      i.x,
      i.y,
      i.w,
      i.h,
      b.lit
          ? solid(0xDC26301F)
          : b.knob
          ? vGrad(i.y, 0xF0AEBB96, i.y + i.h, 0xF0C2CCA8)
          : vGrad(i.y, 0xA8AEBB96, i.y + i.h, 0xA8C2CCA8),
      r: r - rim,
    );
    g.rect(i.x, i.y, i.w, b.u * 3, solid(0x38000000), r: b.u, soft: b.u * 3);
    hudFrame(
      g,
      b.x,
      b.y,
      b.w,
      b.h,
      rim,
      vGrad(b.y, 0xFF3A3E44, b.y + b.h, 0xFF1E2024),
      r: r,
    );
    if (b.ready) {
      final k = b.inset(rim + b.u * 2.5);
      hudFrame(g, k.x, k.y, k.w, k.h, b.u * 1.6, solid(dark), r: b.u * 2);
    }
  }

  @override
  List<Map<String, Object?>> layout() => [
    at('position', 'topLeft', 30, 26),
    at('lap', 'topLeft', 136, 26),
    at('fuel', 'topLeft', 30, 112),
    at('time', 'topLeft', 30, 148, frame: 'time'),
    at('map_outline', 'topRight', -26, 22, scale: 0.9),
    at('tacho', 'bottomRight', -26, -112),
    at('speed_digital', 'bottomRight', -100, -28),
    at('gear', 'bottomRight', -26, -28),
    at('boost', 'bottomRight', -26, -196),
  ];
}
