// Mobile Arcade: loud and fat. Leaning block letters with a dark
// outline, bright chips with a colour tab, a thick ring of a gauge, a
// fat leaning boost bar.
import 'dart:math' as math;

import 'hud_smooth.dart';
import 'touch_controls.dart';
import 'touch_smooth.dart';
import 'vg.dart';

class ArcadeStyle extends SmoothStyle {
  @override
  String get id => 'arcade';
  @override
  String get name => 'Mobile Arcade';
  @override
  String get about =>
      'Fat leaning letters with a dark outline, bright chips with a '
      'colour tab, a thick ring gauge: loud and quick to read';

  static const _f = StrokeFont(
    weight: 0.24,
    width: 0.62,
    slant: 0.24,
    round: 0.4,
    track: 0.1,
  );
  static const yellow = 0xFFFFE23A, pink = 0xFFFF2E88, dark = 0xFF14102A;

  @override
  StrokeFont get font => _f.copy(weight: 0.2);
  @override
  StrokeFont get bold => _f;
  @override
  int get dim => 0xFFFFFFFF;
  @override
  int get accent => yellow;
  @override
  int get accent2 => pink;
  @override
  int get m => 14;
  @override
  double sizeOf(String cls) => switch (cls) {
    'huge' => 120,
    'big' => 52,
    'mid' => 22,
    'label' => 12,
    _ => 13,
  };
  @override
  bool get labelBeside => true;
  @override
  (double, double) get plateInset => (12, 8);
  @override
  (double, double) get barInset => (4, 5);
  @override
  double get barFat => 1.8;
  @override
  double get rowGap => 3;

  bool _plain = false;

  @override
  void letters(
    Vg g,
    String text,
    double x,
    double y,
    double size,
    int colour, {
    bool heavy = false,
  }) {
    final f = heavy ? bold : font;
    if (_plain || size < 16) {
      f.draw(g, text, x, y, size, solid(colour));
      return;
    }
    f.draw(
      g,
      text,
      x + size * 0.06,
      y + size * 0.08,
      size,
      solid(0xB0000000),
      grow: size * 0.05,
    );
    f.draw(g, text, x, y, size, solid(dark), grow: size * 0.05);
    f.draw(
      g,
      text,
      x,
      y,
      size,
      vGrad(y, colour, y + size, lerpColour(colour, 0xFF000000, 0.25)),
    );
  }

  void _chip(Vg g, double x, double y, double w, double h, Paint p) {
    final s = h * 0.28;
    g.poly([x + s, y, x + w, y, x + w - s, y + h, x, y + h], p);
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
    final (a, b) = switch (state) {
      'hot' => (0xFFFF2E4A, 0xFFC0102E),
      'player' => (pink, 0xFFC0106A),
      'accent' => (0xFF9A5AFF, 0xFF6A2AE0),
      'good' => (0xFF3AD86A, 0xFF1A9A48),
      _ => (0xFF3AC8FF, 0xFF2A7AF0),
    };
    if (state == 'banner' || state == 'player') {
      final (c0, c1) = state == 'banner' ? (0xFFFF2E4A, 0xFFC0102E) : (a, b);
      _chip(g, x, y, w, h, hGrad(x, c0, x + w, c1));
      _chip(g, x, y, w, h * 0.34, solid(0x38FFFFFF));
      return;
    }
    _chip(g, x, y, w, h, solid(0xD814102A));
    final tw = split == null ? 8.0 : split - x;
    final s = h * 0.28;
    g.poly([
      x + s,
      y,
      x + tw + s,
      y,
      x + tw,
      y + h,
      x,
      y + h,
    ], hGrad(x, a, x + tw, b));
  }

  @override
  int fieldColour(String state) => switch (state) {
    'player' || 'banner' => 0xFFFFFFFF,
    'hot' => 0xFFFFFFFF,
    _ => yellow,
  };
  @override
  int labelColour(String state) => 0xFFFFFFFF;
  @override
  int get ink => 0xFFFFFFFF;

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
    final s = h * 0.4;
    void lean(Vg g, double x0, double x1, double y0, double y1, Paint p) {
      final k = s / h;
      g.poly([
        x0 + (y + h - y0) * k,
        y0,
        x1 + (y + h - y0) * k,
        y0,
        x1 + (y + h - y1) * k,
        y1,
        x0 + (y + h - y1) * k,
        y1,
      ], p);
    }

    lean(track, x - 4, x + w + 4, y - 4, y + h + 4, solid(dark));
    final n = cells > 0 ? cells : 1;
    for (var i = 0; i < n; i++) {
      final x0 = x + w * i / n, x1 = x + w * (i + 1) / n - (cells > 0 ? 3 : 0);
      final Paint p;
      if (colour != null || making == 'rev_lights') {
        final c = (colour ?? revColour)(i / n);
        p = vGrad(y, c, y + h, lerpColour(c, 0xFF000000, 0.3));
      } else {
        p = hGrad(x, 0xFF7A3AFF, x + w, pink);
      }
      lean(track, x0, x1, y, y + h, solid(0xFF2E2850));
      lean(lit, x0, x1, y, y + h, p);
      lean(lit, x0, x1, y, y + h * 0.36, solid(0x60FFFFFF));
    }
  }

  @override
  int revColour(double t) =>
      t < 0.5 ? 0xFF3AD86A : (t < 0.8 ? yellow : 0xFFFF2E4A);

  @override
  GaugeArt gauge(GaugeAsk a) {
    const r = 92.0, a0 = 150.0, sweep = 240.0;
    final s = ((r + 42) * 2).ceil() + m * 2;
    final face = Vg(s, s), lit = Vg(s, s);
    final c = s / 2;
    face.arc(
      c + 3,
      c + 5,
      r,
      34,
      solid(0x90000000),
      a0: a0 - 2,
      a1: a0 + sweep + 2,
    );
    face.arc(c, c, r, 34, solid(dark), a0: a0 - 2, a1: a0 + sweep + 2);
    face.arc(c, c, r, 22, solid(0xFF2E2850), a0: a0, a1: a0 + sweep);
    const n = 48;
    for (var i = 0; i < n; i++) {
      final fr = i / n;
      final col = fr >= a.hotFrom
          ? 0xFFFF2E4A
          : lerpColour(yellow, pink, fr / math.min(a.hotFrom, 1.0));
      lit.arc(
        c,
        c,
        r,
        22,
        solid(col),
        a0: a0 + sweep * fr,
        a1: a0 + sweep * (i + 1.2) / n,
      );
    }
    lit.arc(c, c, r + 7, 4, solid(0x60FFFFFF), a0: a0, a1: a0 + sweep);
    _plain = true;
    for (var i = 0; i < a.majors; i++) {
      final ang = a0 + sweep * i / (a.majors - 1);
      hudTick(face, c, c, r - 17, r - 11, ang, 3, solid(0xFFFFFFFF));
      if (i < a.labels.length && (a.labels.length <= 9 || i.isEven)) {
        final (x, y) = hudPolar(c, c, r + 30, ang);
        final fr = i / (a.majors - 1);
        _f.draw(
          face,
          a.labels[i],
          x,
          y - 6,
          12,
          solid(dark),
          align: 0,
          grow: 2.5,
        );
        _f.draw(
          face,
          a.labels[i],
          x,
          y - 6,
          12,
          solid(fr >= a.hotFrom ? 0xFFFF6A7A : 0xFFFFFFFF),
          align: 0,
        );
      }
    }
    _plain = false;
    final cls = a.tacho ? 'mid' : 'big', room = a.tacho ? 'N' : '888';
    if (a.unit != null) {
      letters(
        face,
        a.unit!,
        c - lettersWide(a.unit!, 13) / 2,
        c + 46,
        13,
        0xFFFFFFFF,
      );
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
          c - sizeOf(cls) / 2 + (a.tacho ? 0 : -6),
        ),
      ],
    );
  }

  @override
  void mapFrame(Vg back, Vg ring, double cx, double cy, double rx, double ry) {
    hudEllipse(back, cx, cy, rx, ry, solid(0xB014102A));
    hudEllipse(ring, cx, cy, rx + 2, ry + 2, solid(dark), line: 12);
    hudEllipse(ring, cx, cy, rx, ry, solid(0xFFFFFFFF), line: 8);
    final clip = Vg(ring.w, ring.h);
    hudEllipse(clip, cx, cy, rx, ry, solid(pink), line: 8);
    // A pink stretch of the ring, upper left.
    for (var y = 0; y < ring.h; y++) {
      for (var x = 0; x < ring.w; x++) {
        final a = math.atan2(y - cy, x - cx) * 180 / math.pi;
        if (a > -160 && a < -60) continue;
        final i = (y * ring.w + x) * 4;
        clip.d[i] = clip.d[i + 1] = clip.d[i + 2] = clip.d[i + 3] = 0;
      }
    }
    ring.over(clip);
  }

  @override
  Map<String, Object?> get outline => {
    'lineWidth': 7,
    'colour': hex(0xFFFFFFFF),
    'casingWidth': 12,
    'casingColour': hex(dark),
  };

  @override
  void marker(Vg g, String kind, double x, double y, int colour) {
    switch (kind) {
      case 'player':
        g.disc(x, y, 10, solid(dark));
        g.disc(x, y, 7, solid(yellow));
      case 'rival':
        g.disc(x, y, 6.5, solid(dark));
        g.disc(x, y, 4.5, solid(colour));
      case 'next':
        g.disc(x, y, 9, solid(dark));
        g.arc(x, y, 5.5, 3.4, solid(pink));
      case 'passed':
        g.disc(x, y, 4.5, solid(dark));
        g.disc(x, y, 2.5, solid(0xFFFFFFFF));
      default:
        g.rect(x - 9.5, y - 9.5, 19, 19, solid(dark), r: 3);
        super.marker(g, kind, x, y, colour);
    }
  }

  @override
  void lamp(Vg g, double x, double y, double r, int? colour) {
    g.disc(x, y, r, solid(dark));
    final c = colour ?? 0xFF3A3458;
    g.disc(x, y, r - 3, vGrad(y - r, c, y + r, lerpColour(c, 0xFF000000, 0.3)));
    g.disc(x - r * 0.25, y - r * 0.3, r * 0.26, solid(0x70FFFFFF), soft: 3);
  }

  @override
  int get touchRoom => 20;
  @override
  double get touchEase => 0.9;
  @override
  double get touchTrack => 9;

  (int, int) _touchPaint(TouchBox b) => switch (b.kind) {
    'touch_gas' || 'touch_jump' || 'touch_dodge' => (0xFF4AE87A, 0xFF16A04A),
    'touch_brake' ||
    'touch_attack' ||
    'touch_shoot' => (0xFFFF5A6A, 0xFFD0142E),
    'touch_drift' || 'touch_talk' || 'touch_cast' => (0xFFB07AFF, 0xFF6A2AE0),
    'touch_boost' when b.off => (0xFF8A84A8, 0xFF565076),
    'touch_boost' => (0xFFFFB03A, pink),
    'touch_use' || 'touch_item' || 'touch_throw' => (yellow, 0xFFFFA01A),
    'touch_steer' || 'touch_stick' => (0xFF4A4478, 0xFF2A2450),
    _ => (0xFF5AD4FF, 0xFF2A7AF0),
  };

  /// A fat button with a dark edge that sinks when it is pressed.
  @override
  void touchPlate(Vg g, TouchBox b) {
    final base = b.wide || b.kind == 'touch_stick';
    final e = b.u * 3.4, deep = base ? 0.0 : b.u * 4;
    final up = base ? 0.0 : (b.lit ? deep * 0.8 : 0.0);
    final h = b.h - deep;
    final (c0, c1) = _touchPaint(b);
    final a = base ? 0.62 : 0.74;
    if (!base) {
      // Its side: only the lip under the face, so the road shows through
      // the face itself.
      final lip = Vg(g.w, g.h), face = Vg(g.w, g.h);
      lip.rect(b.x, b.y + deep, b.w, h, solid(0xE614102A), r: h / 2);
      face.rect(b.x, b.y + up, b.w, h, solid(0xFFFFFFFF), r: h / 2);
      for (var i = 0; i < lip.d.length; i++) {
        lip.d[i] *= 1 - face.d[i | 3];
      }
      g.over(lip);
    }
    hudFrame(g, b.x, b.y + up, b.w, h, e, solid(0xF214102A), r: h / 2);
    final top = b.lit ? lerpColour(c0, 0xFFFFFFFF, 0.45) : c0;
    final foot = b.lit ? c0 : c1;
    final y = b.y + up + e * 0.8, ih = h - e * 1.6;
    final x = b.x + e * 0.8, iw = b.w - e * 1.6;
    g.rect(
      x,
      y,
      iw,
      ih,
      vGrad(y, faded(top, a), y + ih, faded(foot, a)),
      r: ih / 2,
    );
    final gh = ih * 0.36;
    g.rect(
      x + ih * 0.2,
      y + ih * 0.05,
      iw - ih * 0.4,
      gh,
      vGrad(y, 0x70FFFFFF, y + gh, 0x10FFFFFF),
      r: gh / 2,
    );
    if (b.ready) {
      hudFrame(g, x, y, iw, ih, b.u * 2, solid(yellow), r: ih / 2);
    }
  }

  @override
  void touchPicture(
    Vg g,
    String icon,
    double cx,
    double cy,
    double size,
    TouchBox b,
  ) {
    // White with a dark edge, like the letters; it sinks with its button.
    final y = cy + (b.wide ? 0 : b.u * (b.lit ? 1.6 : -2));
    touchIcon(
      g,
      icon,
      cx,
      y,
      size,
      solid(dark),
      ease: touchEase,
      grow: b.u * 1.7,
      alpha: b.off ? 0.5 : 1,
    );
    final c = b.wide && b.lit ? yellow : 0xFFFFFFFF;
    touchIcon(
      g,
      icon,
      cx,
      y,
      size,
      vGrad(y - size / 2, c, y + size / 2, lerpColour(c, 0xFF000000, 0.16)),
      ease: touchEase,
      alpha: b.off ? 0.6 : 1,
    );
  }

  @override
  List<Map<String, Object?>> layout() => [
    at('speedo', 'topRight', -4, -18),
    at('time', 'topRight', -30, 222, frame: 'time'),
    at('position', 'topLeft', 16, 12),
    at('lap', 'topLeft', 16, 96),
    at('stat', 'topLeft', 16, 138, frame: 'progress'),
    at('boost', 'top', 0, 14, scale: 1.5),
    at('stat', 'top', 0, 100, frame: 'drift', scale: 1.3),
    at('map_flat', 'bottomRight', -20, -16),
    at('gear', 'bottomLeft', 16, -20, scale: 1.4),
  ];
}
