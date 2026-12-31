// TV Broadcast: the graphics of a race on television. Flat slabs, white
// name boxes with dark lettering, a timing tower, sector colours,
// condensed heavy type.
import 'hud_smooth.dart';
import 'touch_smooth.dart';
import 'vg.dart';

class TvStyle extends SmoothStyle {
  @override
  String get id => 'tv';
  @override
  String get name => 'TV Broadcast';
  @override
  String get about =>
      'A race on television: flat dark slabs, white name boxes, a timing '
      'tower, condensed heavy type';

  static const _f = StrokeFont(
    weight: 0.17,
    width: 0.5,
    round: 0.18,
    track: 0.12,
    square: true,
  );
  static const slab = 0xF014141C, dark = 0xFF14141C;
  static const red = 0xFFE8102E, violet = 0xFFB23AE8, gold = 0xFFFFD23C;

  @override
  StrokeFont get font => _f.copy(weight: 0.11);
  @override
  StrokeFont get bold => _f;
  @override
  int get dim => 0xFFB8B8C0;
  @override
  int get accent => gold;
  @override
  int get warn => red;
  @override
  int get good => 0xFF3ACB6A;
  @override
  double sizeOf(String cls) => switch (cls) {
    'huge' => 96,
    'big' => 34,
    'mid' => 20,
    'label' => 11,
    _ => 12,
  };
  @override
  bool get labelBeside => true;
  @override
  (double, double) get plateInset => (10, 8);
  @override
  (double, double) get barInset => (8, 7);
  @override
  double get rowGap => 2;
  @override
  int get boostCells => 10;
  @override
  String get mapShape => 'box';

  bool get _row => making == 'leaderboard_row' || making == 'lap_row';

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
    final body = switch (state) {
      'player' => gold,
      'banner' => red,
      _ => slab,
    };
    g.rect(x, y, w, h, solid(body));
    if (_row) {
      // The place stands in its own box.
      final cw = wide('0', 'small') + plateInset.$1 + 4;
      g.rect(x, y, cw, h, solid(state == 'player' ? dark : 0xFFFFFFFF));
      if (state == 'accent') g.rect(x + w - 5, y, 5, h, solid(violet));
    } else if (split != null) {
      g.rect(x, y, split - x, h, solid(state == 'hot' ? red : 0xFFFFFFFF));
    } else if (state == 'hot') {
      g.rect(x, y, 6, h, solid(red));
    } else if (state == 'good') {
      g.rect(x, y, 5, h, solid(good));
    }
  }

  @override
  int labelColour(String state) => state == 'hot' ? 0xFFFFFFFF : dark;
  @override
  int suffixColour(String state) => state == 'player' ? dark : dim;
  @override
  int fieldColour(String state) => switch (state) {
    'player' => dark,
    'accent' => _row ? ink : violet,
    _ => ink,
  };
  @override
  int slotColour(String state, String name) =>
      _row && name == (making == 'lap_row' ? 'lap' : 'place')
      ? (state == 'player' ? 0xFFFFFFFF : dark)
      : fieldColour(state);

  @override
  void barBase(Vg g, double x, double y, double w, double h) =>
      g.rect(x, y, w, h, solid(slab));
  @override
  int iconColour(String icon, String state) =>
      state == 'bar' ? gold : super.iconColour(icon, state);
  @override
  int revColour(double t) => t < 1 / 3 ? good : (t < 2 / 3 ? red : 0xFF4A7AFF);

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
    final n = cells > 0 ? cells : 1;
    for (var i = 0; i < n; i++) {
      final x0 = x + w * i / n, cw = w / n - (cells > 0 ? 3 : 0);
      track.rect(x0, y, cw, h, solid(0xFF34343E));
      lit.rect(x0, y, cw, h, solid(c(i / n)));
    }
  }

  @override
  GaugeArt gauge(GaugeAsk a) {
    // A telemetry strip: a title box, a block bar, the scale under it.
    const sw = 300.0, tw = 64.0;
    final w = (sw + tw).ceil() + m * 2 + 20, h = 52 + m * 2;
    final face = Vg(w, h), lit = Vg(w, h);
    final x = m.toDouble(), y = m.toDouble();
    face.rect(x, y, w - m * 2.0, 52, solid(slab));
    face.rect(x, y, tw, 52, solid(0xFFFFFFFF));
    final t = a.tacho ? 'REV' : 'SPEED';
    _f.draw(face, t, x + tw / 2, y + 14, 12, solid(dark), align: 0);
    if (a.unit != null) {
      font.draw(face, a.unit!, x + tw / 2, y + 33, 8, solid(dark), align: 0);
    }
    final x0 = x + tw + 10;
    final n = a.tacho ? 24 : 36;
    for (var i = 0; i < n; i++) {
      final fr = i / n;
      final c = a.tacho
          ? (fr >= a.hotFrom ? red : (fr < 0.4 ? good : gold))
          : 0xFFFFFFFF;
      face.rect(x0 + sw * fr, y + 9, sw / n - 2, 18, solid(0xFF34343E));
      lit.rect(x0 + sw * fr, y + 9, sw / n - 2, 18, solid(c));
    }
    for (var i = 0; i < a.labels.length; i++) {
      final fr = i / (a.majors - 1);
      if (a.labels.length > 8 && i.isOdd) continue;
      font.draw(
        face,
        a.labels[i],
        x0 + (sw - 2) * fr,
        y + 34,
        9,
        solid(fr >= a.hotFrom ? 0xFFFF6A7A : dim),
        align: i == 0 ? -1 : (fr == 1 ? 1 : 0),
      );
    }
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
    back.rect(x, y, w, h, solid(slab));
    ring.rect(x, y, w, 5, solid(0xFFFFFFFF));
    ring.rect(x, y, 34, 5, solid(red));
  }

  @override
  Map<String, Object?> get outline => {
    'lineWidth': 4,
    'colour': hex(0xFFFFFFFF),
    'casingWidth': 4,
    'casingColour': hex(0xFFFFFFFF),
  };

  @override
  void marker(Vg g, String kind, double x, double y, int colour) {
    switch (kind) {
      case 'player':
        g.rect(x - 8, y - 8, 16, 16, solid(dark));
        g.rect(x - 6, y - 6, 12, 12, solid(gold));
      case 'rival':
        g.rect(x - 5.5, y - 5.5, 11, 11, solid(dark));
        g.rect(x - 4, y - 4, 8, 8, solid(colour));
      case 'next':
        g.rect(x - 2, y - 9, 4, 18, solid(violet));
      case 'passed':
        g.rect(x - 1.5, y - 6, 3, 12, solid(dim));
      default:
        super.marker(g, kind, x, y, colour);
    }
  }

  @override
  void lamp(Vg g, double x, double y, double r, int? colour) =>
      g.rect(x - r, y - r, r * 2, r * 2, solid(colour ?? 0xFF34343E));

  @override
  void shout(Vg g, String text, double cx, double y, double size, int colour) {
    final tw = lettersWide(text, size, heavy: true);
    final pad = size * 0.3;
    g.rect(
      cx - tw / 2 - pad,
      y - pad * 0.6,
      tw + pad * 2,
      size + pad * 1.2,
      solid(slab),
    );
    g.rect(
      cx - tw / 2 - pad,
      y + size + pad * 0.6 - 6,
      tw + pad * 2,
      6,
      solid(colour),
    );
    callWord(g, text, cx, y, size, 0xFFFFFFFF);
  }

  int _touchBand(TouchBox b) => switch (b.kind) {
    'touch_gas' || 'touch_jump' || 'touch_dodge' => good,
    'touch_brake' || 'touch_attack' || 'touch_shoot' => red,
    'touch_drift' || 'touch_talk' || 'touch_cast' => violet,
    'touch_boost' || 'touch_use' || 'touch_item' || 'touch_throw' => gold,
    _ => 0xFFFFFFFF,
  };
  @override
  double get touchEase => 0;
  @override
  int touchInk(TouchBox b) => b.lit ? dark : ink;

  /// A square slab with a coloured band at its foot; white when pressed.
  @override
  void touchPlate(Vg g, TouchBox b) {
    final band = b.u * (b.h < 60 * b.u ? 3.5 : 5);
    g.rect(
      b.x,
      b.y,
      b.w,
      b.h,
      solid(b.lit ? 0xEBFFFFFF : (b.knob ? 0xEB14141C : 0xA814141C)),
    );
    g.rect(
      b.x,
      b.y + b.h - band,
      b.w,
      band,
      solid(_touchBand(b)),
      alpha: b.off ? 0.4 : 1,
    );
    if (b.ready) {
      hudFrame(g, b.x, b.y, b.w, b.h, b.u * 2, solid(gold));
    }
  }

  @override
  List<Map<String, Object?>> layout() => [
    at('lap', 'topLeft', 38, 38),
    at('leaderboard_row', 'topLeft', 38, 76, rows: 8),
    at('time', 'topRight', -38, 38, frame: 'lap'),
    at('sector', 'topRight', -210, 76, frame: 'faster'),
    at('sector', 'topRight', -124, 76, frame: 'best'),
    at('sector', 'topRight', -38, 76, frame: 'slower'),
    at('time', 'topRight', -38, 102, frame: 'best'),
    // (One row under a car seen from behind.)
    at('position', 'bottom', -302, -30),
    at('gear', 'bottom', -190, -38),
    at('rev_lights', 'bottom', 12, -40, scale: 1.1),
    at('speed_digital', 'bottom', 236, -30),
  ];
}
