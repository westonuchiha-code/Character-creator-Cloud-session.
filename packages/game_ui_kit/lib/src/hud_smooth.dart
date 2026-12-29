// The racing HUD styles that are not pixel art. Each style is its own
// visual language (lettering, line weight, plates or none, glow, glass)
// and gives the same kinds of pieces, so pieces of different styles work
// on one screen. A style draws a few things its own way (its lettering,
// what stands behind a number, its bars, its gauges, its map frames);
// every piece is put together here from those, with the game data.
//
// Pictures are drawn for a 720-line screen. Gauges are a face and a
// needle, or a track and a lit picture a game uncovers: never a picture
// a level.
import 'dart:math' as math;

import 'piece.dart';
import 'racing_hud.dart';
import 'racing_styles.dart';
import 'touch_controls.dart';
import 'touch_smooth.dart';
import 'vg.dart';

/// One thing a game writes on a plate: [name], the size of lettering
/// ([cls]: `big`, `mid`, `small`), the widest text it must hold.
typedef Field = ({String name, String cls, String room, String align});

Field field(String name, String cls, String room, [String align = 'left']) =>
    (name: name, cls: cls, room: room, align: align);

/// One variant of a plate.
typedef Variant = ({
  String name,
  String? label,
  String? suffix,
  String? icon,
  String state,
});

Variant variant(
  String name, {
  String? label,
  String? suffix,
  String? icon,
  String state = 'normal',
}) => (name: name, label: label, suffix: suffix, icon: icon, state: state);

/// What a style's gauge is asked to show.
class GaugeAsk {
  const GaugeAsk({
    required this.tacho,
    required this.majors,
    required this.labels,
    required this.hotFrom,
    this.unit,
  });
  final bool tacho;
  final int majors;
  final List<String> labels;

  /// From which part of the scale (0 to 1) it is in the red.
  final double hotFrom;
  final String? unit;
}

/// What a style's gauge is: [face], maybe a [lit] picture the same size
/// (a game uncovers it as the value grows), how it moves ([geo]), and
/// where numbers go.
class GaugeArt {
  GaugeArt(this.face, this.geo, {this.lit, this.slots = const []});
  final Vg face;
  final Vg? lit;
  final Map<String, Object?> geo;
  final List<(Field, double, double)> slots;
}

const hudRacers = [
  ('KEIKA', '', 0xFFE8433A),
  ('JUNO', '+1.24', 0xFF3A8CE8),
  ('YOU', '+2.80', 0xFFFFD23C),
  ('MARLO', '+3.15', 0xFF3ACB6A),
  ('TESS', '+4.02', 0xFFE87A2A),
  ('BRIX', '+6.48', 0xFFB45AE8),
  ('NOVA', '+7.90', 0xFF3AD6D0),
  ('DUKE', '+11.3', 0xFFB8B8C0),
];

abstract class SmoothStyle extends HudStyle {
  @override
  int get designHeight => 720;
  @override
  List<String> get themes => const ['own'];
  @override
  String pieceId(String kind) => '${id}_$kind';

  @override
  List<String> also(String kind) =>
      (kind == 'speedo' || kind == 'tacho') && needle() != null
      ? [pieceId('needle')]
      : const [];

  // ------------------------------------------------------- its language

  /// Meant for night scenes (the review sheets show it on one).
  bool get dusk => false;

  /// Lettering for words and for numbers.
  StrokeFont get font;
  StrokeFont get bold => font;

  /// Numbers of sizes `big` and `mid` in seven bars (a readout).
  bool get readout => false;

  /// Colours: lettering, labels, the style's two colours, alarm, gain.
  int get ink => 0xFFFFFFFF;
  int get dim => 0xB0FFFFFF;
  int get accent;
  int get accent2 => accent;
  int get warn => 0xFFFF3A2A;
  int get good => 0xFF58E07A;

  /// Light round everything (dots of blur; 0: none) and how strong.
  double get glowR => 0;
  double get glowK => 1;

  /// A soft dark shadow under everything, 0 to 1.
  double get shadow => 0;

  /// Cap heights.
  double sizeOf(String cls) => switch (cls) {
    'huge' => 110,
    'big' => 44,
    'mid' => 22,
    'label' => 10,
    _ => 12,
  };

  /// Room left round the art of every piece (for glow and shadow).
  int get m => (math.max(glowR * 2.4, shadow > 0 ? 6 : 2)).ceil() + 2;

  /// Letters of one size: [text] with its top left at ([x], [y]).
  void letters(
    Vg g,
    String text,
    double x,
    double y,
    double size,
    int colour, {
    bool heavy = false,
  }) => (heavy ? bold : font).draw(g, text, x, y, size, solid(colour));

  double lettersWide(String text, double size, {bool heavy = false}) =>
      (heavy ? bold : font).measure(text, size);

  bool _segClass(String cls) => readout && (cls == 'big' || cls == 'mid');
  bool _seg(String cls, String ch) =>
      _segClass(cls) && '0123456789:.- '.contains(ch);
  bool _heavy(String cls) => cls != 'label' && cls != 'small';

  /// How far the pen moves after [ch] in lettering [cls].
  double _adv(String ch, String cls) {
    final s = sizeOf(cls);
    if (_seg(cls, ch)) return s * (ch == ':' || ch == '.' ? 0.26 : 0.76);
    final f = _heavy(cls) ? bold : font;
    return lettersWide(ch, s, heavy: _heavy(cls)) + f.track * s;
  }

  /// How wide [text] is in lettering [cls].
  double wide(String text, String cls) {
    if (text.isEmpty) return 0;
    if (!_segClass(cls)) {
      return lettersWide(text, sizeOf(cls), heavy: _heavy(cls));
    }
    var v = 0.0;
    for (final ch in text.split('')) {
      v += _adv(ch, cls);
    }
    final last = text[text.length - 1], s = sizeOf(cls);
    return v -
        (_seg(cls, last)
            ? (last == ':' || last == '.' ? 0 : s * 0.24)
            : (_heavy(cls) ? bold : font).track * s);
  }

  /// The room [text] needs when its digits change (they share one
  /// width).
  double room(String text, String cls) =>
      wide(text.replaceAll(RegExp('[0-9]'), '0'), cls);

  /// Writes [text] in lettering [cls]; [align] -1, 0, 1 about [x].
  void word(
    Vg g,
    String text,
    double x,
    double y,
    String cls,
    int colour, {
    int align = -1,
  }) {
    final s = sizeOf(cls), tw = wide(text, cls);
    var pen = x - (align == 0 ? tw / 2 : (align == 1 ? tw : 0));
    if (!_segClass(cls)) {
      letters(g, text, pen, y, s, colour, heavy: _heavy(cls));
      return;
    }
    for (final ch in text.split('')) {
      if (_seg(cls, ch)) {
        sevenSeg(
          g,
          ch,
          pen,
          y,
          s,
          solid(colour),
          ghost: segGhost > 0 && ch != ':' && ch != '.'
              ? faded(colour, segGhost)
              : null,
        );
      } else {
        letters(g, ch, pen, y, s, colour, heavy: true);
      }
      pen += _adv(ch, cls);
    }
  }

  /// How strongly a readout's unlit bars show, 0 to 1.
  double get segGhost => 0;

  /// The kind of piece being drawn (for [backing] and the colours).
  String making = '';

  /// What stands behind a plate's content box ([x], [y], [w], [h]) in
  /// [state] (`normal`, `hot`, `player`, `accent`, `good`, `banner`).
  /// [split]: where the label's part ends, when the label is beside
  /// the numbers.
  void backing(
    Vg g,
    double x,
    double y,
    double w,
    double h,
    String state, {
    double? split,
  });

  /// Label beside the numbers (else above them).
  bool get labelBeside => false;

  /// Room between a plate's edge and its content.
  (double, double) get plateInset => (10, 7);

  /// The colour of what a game writes on a plate in [state].
  int fieldColour(String state) => ink;
  int labelColour(String state) => dim;

  /// The colour of a unit after the numbers.
  int suffixColour(String state) => labelColour(state);

  /// The colour of field [name] in [state], when fields differ.
  int slotColour(String state, String name) => fieldColour(state);

  /// What stands behind a whole bar piece (its label too), if anything.
  void barBase(Vg g, double x, double y, double w, double h) {}

  /// A bar's two pictures: the empty track and the full bar.
  void bar(
    Vg track,
    Vg lit,
    double x,
    double y,
    double w,
    double h, {
    int cells = 0,
    int Function(double t)? colour,
  });

  /// The colour of shift light at [t] (0 to 1 along the row).
  int revColour(double t) => t < 0.5 ? good : (t < 0.82 ? warn : 0xFF4A8CFF);

  /// The colours of a sector's mark.
  static const sectorFaster = 0xFF3ACB6A,
      sectorBest = 0xFFB23AE8,
      sectorSlower = 0xFFFFD23C;

  /// The speedometer or the tachometer.
  GaugeArt gauge(GaugeAsk a);

  /// The needle of a dial pointing right, turning about the middle of
  /// its square picture; null when no gauge is a dial.
  Vg? needle() => null;

  /// A map's back and its ring, about ([cx], [cy]), [rx] by [ry].
  void mapFrame(Vg back, Vg ring, double cx, double cy, double rx, double ry);

  /// The line a game draws a course's outline with.
  Map<String, Object?> get outline => {
    'lineWidth': 2.2,
    'colour': hex(ink),
    'casingWidth': 5,
    'casingColour': '#70000000',
  };

  /// Big words on something of the style's own: warnings, the finish.
  void callWord(
    Vg g,
    String text,
    double cx,
    double y,
    double size,
    int colour,
  ) {
    final tw = lettersWide(text, size, heavy: true);
    letters(g, text, cx - tw / 2, y, size, colour, heavy: true);
  }

  /// Big words standing alone: the countdown, the final lap.
  void shout(Vg g, String text, double cx, double y, double size, int colour) =>
      callWord(g, text, cx, y, size, colour);

  // ---------------------------------------------------- touch controls

  /// What a touch button is made of, see-through: it lies over the road.
  void touchPlate(Vg g, TouchBox b);

  /// The colour of the picture on touch button [b].
  int touchInk(TouchBox b) => ink;

  /// The rim of a button a cursor is on.
  int touchHover(TouchBox b) => touchInk(b);

  /// Touch pictures drawn as thin outlines (else filled).
  bool get touchLines => false;

  /// How round the corners of touch pictures are, 0 to 1.
  double get touchEase => 0.5;

  /// How thick the steering pad's track is, points.
  double get touchTrack => 7;

  /// Room round a touch control for its glow or shadow, dots.
  int get touchRoom => 10;

  /// Picture [icon] on touch button [b].
  void touchPicture(
    Vg g,
    String icon,
    double cx,
    double cy,
    double size,
    TouchBox b,
  ) => touchIcon(
    g,
    icon,
    cx,
    cy,
    size,
    solid(touchInk(b)),
    // (Thin lines run together in a small one.)
    line: touchLines && size > 30 * touchDots,
    ease: touchEase,
    alpha: b.off ? 0.4 : 1,
  );

  /// A finished touch picture: the style's glow and shadow, at the finer
  /// size touch pictures are drawn.
  Px touchFinish(Vg g) {
    const k = touchScreenHigh * touchDots / 720;
    if (glowR <= 0 && shadow <= 0) return g.toPx();
    final o = Vg(g.w, g.h);
    if (shadow > 0) {
      final sh = Vg(g.w, g.h);
      for (var i = 3; i < g.d.length; i += 4) {
        sh.d[i] = g.d[i] * shadow;
      }
      // Not under the piece: a see-through face stays clear.
      final under = sh.blurred(3 * k);
      for (var i = 0; i < under.d.length; i++) {
        under.d[i] *= 1 - math.min(1.0, g.d[i | 3] * 1.3);
      }
      o.over(under);
    }
    glowR > 0 ? o.glow(g, glowR * k, glowK) : o.over(g);
    return o.toPx();
  }

  // ------------------------------------------------------------- making

  /// A finished picture: glow and shadow added.
  Px fin(Vg g) {
    if (glowR <= 0 && shadow <= 0) return g.toPx();
    final o = Vg(g.w, g.h);
    if (shadow > 0) {
      final sh = Vg(g.w, g.h);
      for (var i = 3; i < g.d.length; i += 4) {
        sh.d[i] = g.d[i] * shadow;
      }
      o.over(sh.blurred(3));
    }
    if (glowR > 0) {
      o.glow(g, glowR, glowK);
    } else {
      o.over(g);
    }
    return o.toPx();
  }

  HudPiece _mk(
    String kind,
    List<Px> frames,
    String about,
    Map<String, Object?> hud, {
    UiKind? as,
    List<String>? names,
    String? glyphs,
    List<int>? glyphWidths,
    (int, int)? pivot,
  }) => HudPiece(
    id: pieceId(kind),
    style: id,
    smooth: true,
    frames: frames,
    kind: as ?? (frames.length > 1 ? UiKind.variants : UiKind.still),
    frameNames: names,
    glyphs: glyphs,
    glyphWidths: glyphWidths,
    pivot: pivot,
    about: about,
    hud: {'kind': kind, ...hud},
  );

  Map<String, Object?> _slot(Field f, double x, double y, {int? colour}) => {
    'name': f.name,
    'rect': [
      x.round(),
      y.round(),
      room(f.room, f.cls).ceil(),
      sizeOf(f.cls).ceil(),
    ],
    'font': pieceId(fontOf(f.cls)),
    'align': f.align,
    'example': f.room,
    'colour': hex(colour ?? ink),
  };

  /// The glyph set lettering [cls] is written with.
  String fontOf(String cls) => switch (cls) {
    'big' => 'digits_big',
    'mid' => 'digits',
    _ => 'text',
  };

  HudPiece _glyphs(String kind, String cls, String chars, String about) {
    final s = sizeOf(cls);
    final digit = wide('0', cls);
    final adv = <double>[
      for (final ch in chars.split(''))
        '0123456789'.contains(ch) ? _adv('0', cls) : _adv(ch, cls),
    ];
    final lean = (cls == 'small' ? font.slant : bold.slant).abs() * s;
    final cw = adv.reduce(math.max).ceil() + lean.ceil() + m * 2;
    final ch = s.ceil() + m * 2;
    final frames = <Px>[];
    for (final (i, c) in chars.split('').indexed) {
      final g = Vg(cw, ch);
      final own = wide(c, cls);
      // Digits stand in the middle of one shared width.
      final dx = '0123456789'.contains(c) ? (digit - own) / 2 : 0.0;
      word(g, c, m + dx, m.toDouble(), cls, 0xFFFFFFFF);
      frames.add(fin(g));
      assert(adv[i] > 0);
    }
    return _mk(
      kind,
      frames,
      about,
      {
        'capHeight': s,
        'origin': [m, m],
        'advances': [for (final a in adv) (a * 100).round() / 100],
        'spaceAdvance': (digit * 0.7 * 100).round() / 100,
        'colour': hex(ink),
        'use':
            'Put a glyph\'s frame with its "origin" dot on the pen, then '
            'move the pen right by its advance. Digits share one advance, '
            'so a changing number does not jiggle. Tint the frames to '
            'colour the text (the frames are white). A space moves the pen '
            'by "spaceAdvance".',
      },
      as: UiKind.glyphs,
      glyphs: chars,
      glyphWidths: [for (final a in adv) a.round()],
    );
  }

  /// A plate: one frame a variant, all one size, with their slots.
  HudPiece plate(
    String kind,
    String about,
    List<Variant> vs,
    List<Field> fields, {
    Map<String, Object?> more = const {},
    double gap = 8,
    double minWide = 0,
  }) {
    making = kind;
    final (px, py) = plateInset;
    double labelW = 0, sufW = 0;
    var icon = false;
    for (final v in vs) {
      if (v.label != null) labelW = math.max(labelW, wide(v.label!, 'label'));
      if (v.suffix != null) sufW = math.max(sufW, wide(v.suffix!, 'label'));
      icon = icon || v.icon != null;
    }
    final fh = fields.map((f) => sizeOf(f.cls)).reduce(math.max);
    final fw =
        fields.map((f) => room(f.room, f.cls)).reduce((a, b) => a + b) +
        gap * (fields.length - 1) +
        (sufW > 0 ? sufW + 5 : 0);
    final lh = sizeOf('label');
    final iw = icon ? math.max(fh, 20.0) + 6 : 0.0;
    final beside = labelBeside || labelW == 0;
    final cw = math.max(
      minWide,
      beside
          ? iw + (labelW > 0 ? labelW + px * 2 : 0) + fw
          : math.max(labelW, iw + fw),
    );
    final chh = beside ? math.max(fh, lh) : lh + 6 + fh;
    final w = (cw + px * 2).ceil() + m * 2, h = (chh + py * 2).ceil() + m * 2;
    final frames = <Px>[];
    List<Map<String, Object?>> slots = const [];
    for (final v in vs) {
      final g = Vg(w, h);
      final x0 = m + px, y0 = m + py;
      final split = beside && labelW > 0 ? x0 + iw + labelW + px : null;
      backing(
        g,
        m.toDouble(),
        m.toDouble(),
        w - m * 2.0,
        h - m * 2.0,
        v.state,
        split: split,
      );
      if (v.icon != null) {
        hudIcon(
          g,
          v.icon!,
          x0 + (iw - 6) / 2,
          m + (h - m * 2) / 2,
          math.max(fh, 20.0),
          iconColour(v.icon!, v.state),
        );
      }
      var fx = x0 + iw, fy = y0 + (beside ? (chh - fh) / 2 : lh + 6);
      if (v.label != null) {
        word(
          g,
          v.label!,
          x0 + iw,
          beside ? y0 + (chh - lh) / 2 : y0,
          'label',
          labelColour(v.state),
        );
      }
      if (beside && labelW > 0) fx += labelW + px * 2;
      final made = <Map<String, Object?>>[];
      for (final f in fields) {
        made.add(
          _slot(
            f,
            fx,
            fy + fh - sizeOf(f.cls),
            colour: slotColour(v.state, f.name),
          ),
        );
        fx += room(f.room, f.cls) + gap;
      }
      if (v.suffix != null) {
        word(
          g,
          v.suffix!,
          fx - gap + 5,
          fy + fh - lh,
          'label',
          suffixColour(v.state),
        );
      }
      if (identical(v, vs.first)) slots = made;
      frames.add(fin(g));
    }
    return _mk(
      kind,
      frames,
      about,
      {
        'slots': slots,
        'slotColours': {
          for (final v in vs)
            v.name: {
              for (final f in fields) f.name: hex(slotColour(v.state, f.name)),
            },
        },
        ...more,
      },
      as: vs.length > 1 ? UiKind.variants : UiKind.still,
      names: vs.length > 1 ? [for (final v in vs) v.name] : null,
    );
  }

  int iconColour(String icon, String state) => switch (icon) {
    'coin' || 'note' => 0xFFFFD23C,
    'heart' => 0xFFFF6AA8,
    'badge' => 0xFF5A9CFF,
    'done' => good,
    _ => ink,
  };

  /// A bar piece: `track`, `lit` and more lit frames in other colours.
  HudPiece barPiece(
    String kind,
    String about,
    double bw,
    double bh, {
    String? label,
    String? icon,
    int cells = 0,
    Map<String, int Function(double)> lits = const {},
    Map<String, Object?> more = const {},
  }) {
    making = kind;
    final (bx, by) = barInset;
    bh = bh * barFat;
    final lw = label == null ? 0.0 : wide(label, 'label') + 8;
    final iw = icon == null ? 0.0 : 22.0;
    final w = (iw + lw + bw + bx * 2).ceil() + m * 2;
    final h =
        (math.max(bh, icon == null ? sizeOf('label') : 18.0) + by * 2).ceil() +
        m * 2;
    final x = m + bx + iw + lw, y = (h - bh) / 2;
    Vg base() {
      final g = Vg(w, h);
      barBase(g, m.toDouble(), m.toDouble(), w - m * 2.0, h - m * 2.0);
      if (icon != null) {
        hudIcon(g, icon, m + bx + 9, h / 2, 18, iconColour(icon, 'bar'));
      }
      if (label != null) {
        word(
          g,
          label,
          m + bx + iw,
          (h - sizeOf('label')) / 2,
          'label',
          labelColour('normal'),
        );
      }
      return g;
    }

    final frames = <Px>[];
    final names = <String>['track'];
    final all = {'lit': null, ...lits};
    {
      final t = base(), l = Vg(w, h);
      bar(t, l, x, y, bw, bh, cells: cells);
      frames.add(fin(t));
    }
    for (final e in all.entries) {
      final t = Vg(w, h), l = base();
      bar(t, l, x, y, bw, bh, cells: cells, colour: e.value);
      frames.add(fin(l));
      names.add(e.key);
    }
    return _mk(kind, frames, about, {
      'form': 'bar',
      'fill': {
        'rect': [x.round(), 0, bw.round(), h],
        'grow': 'right',
        'cells': ?(cells > 0 ? cells : null),
      },
      'exampleValue': 0.7,
      'use':
          'Draw "track", then the part of a lit frame inside "fill" up '
          'to the value (snapped to "cells" when given).',
      ...more,
    }, names: names);
  }

  HudPiece _gauge(
    String kind,
    String about,
    List<(String, GaugeAsk)> vs,
    Map<String, Object?> scales,
  ) {
    making = kind;
    final frames = <Px>[];
    final names = <String>[];
    GaugeArt? first;
    for (final (name, ask) in vs) {
      final a = gauge(ask);
      first ??= a;
      frames.add(fin(a.face));
      names.add(name);
      if (a.lit != null) {
        frames.add(fin(a.lit!));
        names.add('${name}_lit');
      }
    }
    final a = first!;
    final dial = a.geo['form'] == 'dial';
    return _mk(kind, frames, about, {
      ...a.geo,
      if (dial) 'needle': pieceId('needle'),
      'scales': scales,
      'slots': [for (final (f, x, y) in a.slots) _slot(f, x, y)],
      'exampleValue': kind == 'tacho' ? 0.72 : 118 / 180,
      'use': dial
          ? 'Draw the face, then the needle with its middle on "pivot", '
                'turned to zeroAngle + sweep * value / max.'
          : a.geo['form'] == 'arc'
          ? 'Draw the face, then the "_lit" frame only between '
                'zeroAngle and zeroAngle + sweep * value / max, seen '
                'from "centre".'
          : 'Draw the face, then the "_lit" frame only inside "fill" '
                'up to value / max.',
    }, names: names);
  }

  List<HudPiece>? _made;

  @override
  List<UiPiece> pieces() => _made ??= [..._build(), ...touchSmoothPieces(this)];

  List<HudPiece> _build() {
    const digits = '0123456789';
    const punct = ':.\'/+-%';
    const caps = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
    final out = <HudPiece>[
      _glyphs(
        'digits_big',
        'big',
        readout ? '$digits:.-' : '$digits:.',
        'Big digits: the speed, the place',
      ),
      _glyphs(
        'digits',
        'mid',
        '$digits${punct}NR',
        'Digits: laps, times, scores',
      ),
      _glyphs(
        'text',
        'small',
        caps + digits + punct,
        'Small letters and digits: names, gaps, labels',
      ),
    ];
    // Gauges.
    out.add(
      _gauge(
        'speedo',
        'Speedometer: km/h to 180, mph to 120, or no numbers',
        [
          (
            'kmh',
            const GaugeAsk(
              tacho: false,
              majors: 10,
              labels: [
                '0',
                '20',
                '40',
                '60',
                '80',
                '100',
                '120',
                '140',
                '160',
                '180',
              ],
              hotFrom: 2,
              unit: 'KM/H',
            ),
          ),
          (
            'mph',
            const GaugeAsk(
              tacho: false,
              majors: 7,
              labels: ['0', '20', '40', '60', '80', '100', '120'],
              hotFrom: 2,
              unit: 'MPH',
            ),
          ),
          (
            'plain',
            const GaugeAsk(tacho: false, majors: 11, labels: [], hotFrom: 2),
          ),
        ],
        {
          'kmh': {'min': 0, 'max': 180},
          'mph': {'min': 0, 'max': 120},
          'plain': {'min': 0, 'max': 1},
        },
      ),
    );
    out.add(
      _gauge(
        'tacho',
        'Tachometer, in the red from 6500, with the gear',
        [
          (
            'rpm',
            const GaugeAsk(
              tacho: true,
              majors: 9,
              labels: ['0', '1', '2', '3', '4', '5', '6', '7', '8'],
              hotFrom: 6.5 / 8,
              unit: 'RPM',
            ),
          ),
        ],
        {
          'rpm': {'min': 0, 'max': 8000},
        },
      ),
    );
    final n = needle();
    if (n != null) {
      out.add(
        _mk(
          'needle',
          [fin(n)],
          'The dials\' needle, pointing right',
          {
            'pointsAt': 0,
            'use': 'Turn it about its middle, put on a dial\'s "pivot".',
          },
          pivot: (n.w ~/ 2, n.h ~/ 2),
        ),
      );
    }
    // Numbers on plates.
    out.addAll([
      plate(
        'speed_digital',
        'Digital speed',
        [variant('kmh', suffix: 'KM/H'), variant('mph', suffix: 'MPH')],
        [field('speed', 'big', '888', 'right')],
      ),
      plate(
        'gear',
        'The gear',
        [variant('gear', label: 'GEAR')],
        [field('gear', 'mid', 'N', 'center')],
      ),
      plate(
        'position',
        'Race position and the size of the field',
        [variant('position', label: 'POS')],
        [field('place', 'big', '8', 'right'), field('of', 'small', '/88')],
        gap: 3,
      ),
      plate(
        'leaderboard_row',
        'One row of the running order: place, name, gap',
        [
          variant('normal'),
          variant('player', state: 'player'),
          variant('leader', state: 'accent'),
        ],
        [
          field('place', 'small', '8', 'center'),
          field('name', 'small', 'MMMMMMM'),
          field('gap', 'small', '+88.88', 'right'),
        ],
        more: {
          'colourBar':
              'A game may draw a racer\'s colour 3 dots wide down '
              'the left edge.',
          'use': 'Stack rows "rowStep" dots apart.',
        },
      ),
      plate(
        'lap',
        'Lap counter; the alarmed one for the last lap',
        [
          variant('normal', label: 'LAP'),
          variant('final', label: 'LAP', state: 'hot'),
        ],
        [field('lap', 'mid', '2/3', 'center')],
      ),
      plate(
        'time',
        'A time: the race, the best lap, this lap, the gap, a sector, '
            'the last lap',
        [
          variant('time', label: 'TIME'),
          variant('best', label: 'BEST', state: 'accent'),
          variant('lap', label: 'LAP'),
          variant('gap', label: 'GAP'),
          variant('sector', label: 'SECTOR'),
          variant('last', label: 'LAST'),
        ],
        [field('time', 'mid', '1:17.42', 'right')],
      ),
      plate(
        'lap_row',
        'One row of a list of lap times',
        [variant('lap'), variant('best', state: 'accent')],
        [
          field('lap', 'small', '88', 'center'),
          field('time', 'small', '0:42.18', 'right'),
        ],
      ),
      plate(
        'stat',
        'A number with its name: progress, distance, time left, drift '
            'score, drift distance',
        [
          variant('progress', label: 'PROGRESS', suffix: '%'),
          variant('distance', label: 'DISTANCE', suffix: 'KM'),
          variant('time_left', label: 'TIME LEFT'),
          variant('drift', label: 'DRIFT', state: 'accent'),
          variant('drift_distance', label: 'DRIFT', suffix: 'M'),
        ],
        [field('value', 'mid', '0:08.81', 'right')],
      ),
      plate(
        'popup_money',
        'Money earned',
        [
          variant('coin', icon: 'coin', state: 'good'),
          variant('note', icon: 'note', state: 'good'),
        ],
        [field('amount', 'mid', '+12000')],
        more: const {
          'motion': {'riseDots': 42, 'ms': 1100, 'fadeLastMs': 250},
        },
      ),
      plate(
        'popup_rep',
        'Reputation or heat gained',
        [
          variant('community', icon: 'heart', suffix: 'REP'),
          variant('racing', icon: 'flag', suffix: 'REP'),
          variant('police', icon: 'badge', suffix: 'HEAT'),
        ],
        [field('amount', 'mid', '+888')],
        more: const {
          'motion': {'riseDots': 42, 'ms': 1100, 'fadeLastMs': 250},
        },
      ),
      plate(
        'objective',
        'One line of the objectives: to do, done',
        [
          variant('todo', icon: 'todo'),
          variant('done', icon: 'done', state: 'good'),
        ],
        [field('text', 'small', 'FINISH FIRST PLEASE')],
      ),
    ]);
    for (final p
        in out
            .where(
              (p) =>
                  p.hud['kind'] == 'leaderboard_row' ||
                  p.hud['kind'] == 'lap_row' ||
                  p.hud['kind'] == 'objective',
            )
            .toList()) {
      p.hud['rowStep'] = p.height - m * 2 + rowGap;
    }
    // Words.
    {
      final s = sizeOf('mid') * 0.7;
      final w = lettersWide('ND', s, heavy: true).ceil() + m * 2 + 8;
      out.add(
        _mk(
          'ordinal',
          [
            for (final t in const ['ST', 'ND', 'RD', 'TH'])
              fin(
                Vg(w, s.ceil() + m * 2)..let(
                  (g) => letters(
                    g,
                    t,
                    m.toDouble(),
                    m.toDouble(),
                    s,
                    0xFFFFFFFF,
                    heavy: true,
                  ),
                ),
              ),
          ],
          'ST, ND, RD, TH, to stand after the place',
          const {
            'use':
                'Frame by the place: 1, 2, 3, then TH. White: tint it '
                'like the digits.',
          },
          names: const ['st', 'nd', 'rd', 'th'],
        ),
      );
    }
    // Bars.
    int Function(double) one(int c) =>
        (t) => c;
    out.addAll([
      barPiece(
        'progress',
        'How far through the race',
        300,
        8,
        more: const {'exampleValue': 0.61},
      ),
      barPiece(
        'boost',
        'Boost; "burn" while it is used, "ready" a flash when full',
        200,
        12,
        icon: 'bolt',
        cells: boostCells,
        lits: {'burn': one(warn), 'ready': one(0xFFFFFFFF)},
      ),
      barPiece(
        'fuel',
        'Fuel; "low" when nearly out',
        90,
        8,
        label: 'FUEL',
        lits: {'low': one(warn)},
        more: const {'exampleValue': 0.64},
      ),
      barPiece(
        'temp',
        'Engine temperature; "hot" when too high',
        90,
        8,
        label: 'TEMP',
        lits: {'hot': one(warn)},
        more: const {'exampleValue': 0.45},
      ),
      barPiece(
        'damage',
        'Car damage; "bad" when nearly wrecked',
        90,
        8,
        label: 'DAMAGE',
        lits: {'bad': one(warn)},
        more: const {'exampleValue': 0.3},
      ),
      barPiece(
        'rev_lights',
        'Shift lights: green, then red, then blue',
        240,
        9,
        cells: 15,
        lits: const {},
        more: const {'exampleValue': 0.72},
      ),
    ]);
    {
      // Sector marks: one small bar a colour.
      making = 'sector';
      final (bx, by) = barInset;
      final w = (70 + bx * 2).ceil() + m * 2, h = (7 + by * 2).ceil() + m * 2;
      Px sec(int? c) {
        final t = Vg(w, h), l = Vg(w, h);
        for (final g in [t, l]) {
          barBase(g, m.toDouble(), m.toDouble(), w - m * 2.0, h - m * 2.0);
        }
        bar(t, l, m + bx, m + by, 70, 7, colour: c == null ? null : one(c));
        return fin(c == null ? t : l);
      }

      out.add(
        _mk(
          'sector',
          [sec(null), sec(sectorFaster), sec(sectorBest), sec(sectorSlower)],
          'A sector\'s mark: not yet, faster, the best of all, slower',
          const {'use': 'One a sector, side by side.'},
          names: const ['none', 'faster', 'best', 'slower'],
        ),
      );
    }
    out.addAll(_maps());
    out.addAll(_calls());
    return out;
  }

  /// Room round a bar inside its piece, and how many times fatter than
  /// the plain measure this style's bars are.
  (double, double) get barInset => (0, 0);
  double get barFat => 1;

  /// Room between stacked rows; how many cells the boost bar has.
  double get rowGap => 3;
  int get boostCells => 0;

  List<HudPiece> _maps() {
    HudPiece map(
      String kind,
      String about,
      double rx,
      double ry,
      Map<String, Object?> more,
    ) {
      making = kind;
      final w = (rx * 2).ceil() + m * 2 + 8, h = (ry * 2).ceil() + m * 2 + 8;
      final back = Vg(w, h), ring = Vg(w, h);
      mapFrame(back, ring, w / 2, h / 2, rx, ry);
      return _mk(
        kind,
        [fin(back), fin(ring)],
        about,
        {
          'mapArea': {
            'shape': mapShape,
            'centre': [w / 2, h / 2],
            'radii': [rx - 4, ry - 4],
          },
          'markers': [
            pieceId('map_player'),
            pieceId('map_rival'),
            pieceId('map_checkpoint'),
          ],
          'outline': outline,
          ...more,
        },
        names: const ['back', 'ring'],
      );
    }

    final lw = 420.0;
    final line = barPiece(
      'map_line',
      'The course as a line: everyone by how far round they are',
      lw,
      3,
      more: {
        'exampleValue': 0.44,
        'markers': [
          pieceId('map_player'),
          pieceId('map_rival'),
          pieceId('map_checkpoint'),
        ],
        'use':
            'Draw "track", the "lit" frame up to the player, then each '
            'marker at its share of the race along "fill".',
      },
    );
    Px mark(void Function(Vg g, double c) draw, [int s = 22]) {
      final g = Vg(s + m * 2, s + m * 2);
      draw(g, (s + m * 2) / 2);
      return fin(g);
    }

    return [
      map(
        'map_flat',
        'A flat map seen from above, north up: back and ring',
        84,
        84,
        const {
          'view': 'top',
          'use': 'Draw the back, your roads and the markers inside "mapArea", then the ring.',
        },
      ),
      map(
        'map_tilted',
        'A tilted map that turns with the car: back and ring',
        124,
        62,
        const {
          'view': 'tilted',
          'tiltDegrees': 60,
          'turnsWithCar': true,
          'use':
              'Draw the back, then the road ahead squashed to "radii" '
              'and turned so the car points up, the markers, then the ring.',
        },
      ),
      map(
        'map_outline',
        'The whole course as an outline: back and ring',
        96,
        78,
        const {
          'view': 'outline',
          'use':
              'Draw the course as one line (see "outline") fitted inside '
              '"mapArea", then the markers on it.',
        },
      ),
      line,
      _mk(
        'map_player',
        [mark((g, c) => marker(g, 'player', c, c, ink))],
        'The player on a map, pointing up',
        const {'turns': true},
      ),
      _mk(
        'map_rival',
        [
          for (final r in hudRacers)
            mark((g, c) => marker(g, 'rival', c, c, r.$3), 14),
        ],
        'A rival on a map, eight colours',
        const {},
        names: const [
          'red',
          'blue',
          'yellow',
          'green',
          'orange',
          'violet',
          'cyan',
          'grey',
        ],
      ),
      _mk(
        'map_checkpoint',
        [
          mark((g, c) => marker(g, 'next', c, c, accent)),
          mark((g, c) => marker(g, 'passed', c, c, dim)),
          mark((g, c) => marker(g, 'finish', c, c, ink)),
        ],
        'Checkpoints on a map: the next, one passed, the finish',
        const {},
        names: const ['next', 'passed', 'finish'],
      ),
    ];
  }

  String get mapShape => 'ellipse';

  /// A map marker of [kind] (`player`, `rival`, `next`, `passed`,
  /// `finish`) about ([x], [y]).
  void marker(Vg g, String kind, double x, double y, int colour) {
    switch (kind) {
      case 'player':
        g.poly(
          [x, y - 10, x + 8, y + 8, x, y + 3.5, x - 8, y + 8],
          solid(0xC0000000),
          grow: 1.6,
        );
        g.poly([
          x,
          y - 10,
          x + 8,
          y + 8,
          x,
          y + 3.5,
          x - 8,
          y + 8,
        ], solid(colour));
      case 'rival':
        g.disc(x, y, 5.5, solid(0xC0000000));
        g.disc(x, y, 4, solid(colour));
      case 'next':
        g.arc(x, y, 7, 3, solid(colour));
        g.disc(x, y, 2, solid(colour));
      case 'passed':
        g.disc(x, y, 3, solid(colour));
      default:
        for (var i = 0; i < 9; i++) {
          g.rect(
            x - 7.5 + (i % 3) * 5,
            y - 7.5 + (i ~/ 3) * 5,
            5,
            5,
            solid(i.isEven ? 0xFFFFFFFF : 0xFF14141C),
          );
        }
    }
  }

  /// The lamp of the start lights: [colour] or unlit when null.
  void lamp(Vg g, double x, double y, double r, int? colour) {
    g.disc(x, y, r, solid(0xFF14141C));
    g.disc(x, y, r - 2.5, solid(colour ?? 0xFF3A3A44));
  }

  List<HudPiece> _calls() {
    final huge = sizeOf('huge');
    final cw =
        (lettersWide('GO', huge, heavy: true) * 1.25).ceil() + m * 2 + 30;
    final chh = (huge * 1.3).ceil() + m * 2;
    Px call(String t, int c) {
      final g = Vg(cw, chh);
      shout(g, t, cw / 2, m + huge * 0.15, huge, c);
      return fin(g);
    }

    Px sign(
      String kind,
      String state,
      void Function(Vg g, double w, double h) draw,
      double w,
      double h,
    ) {
      making = kind;
      final g = Vg(w.ceil() + m * 2, h.ceil() + m * 2);
      backing(g, m.toDouble(), m.toDouble(), w, h, state);
      draw(g, w, h);
      return fin(g);
    }

    const title = 34.0;
    final ww =
        math.max(
          lettersWide('WRONG', title, heavy: true),
          lettersWide('WAY', title, heavy: true),
        ) +
        96;
    Px wrong(bool on) => sign(
      'wrong_way',
      'hot',
      (g, w, h) {
        final c = on ? fieldColour('hot') : faded(fieldColour('hot'), 0.45);
        hudIcon(g, 'uturn', m + 40, m + h / 2, 48, c);
        final cx = m + 72 + (w - 84) / 2;
        callWord(g, 'WRONG', cx, m + 12, title, c);
        callWord(g, 'WAY', cx, m + 20 + title, title, c);
      },
      ww,
      title * 2 + 34,
    );
    final fl = lettersWide('FINAL LAP', 40, heavy: true);
    final fw = lettersWide('FINISH', 54, heavy: true) + 90;
    return [
      _mk(
        'countdown',
        [
          call('3', warn),
          call('2', 0xFFFF9A2A),
          call('1', 0xFFFFD23C),
          call('GO', good),
        ],
        'The start countdown: 3, 2, 1, GO',
        const {
          'pop': {'fromScale': 0.5, 'ms': 130, 'holdMs': 870},
          'use':
              'One a second in the middle of the screen: grow each '
              'from half size as it appears.',
        },
        names: const ['3', '2', '1', 'go'],
      ),
      _mk(
        'start_lights',
        [
          for (var n = 0; n <= 4; n++)
            sign(
              'start_lights',
              'normal',
              (g, w, h) {
                for (var i = 0; i < 3; i++) {
                  lamp(
                    g,
                    m + 34.0 + i * 46,
                    m + h / 2,
                    17,
                    n == 4 ? good : (i < n ? warn : null),
                  );
                }
              },
              160,
              54,
            ),
        ],
        'Start lights: none, one, two, three red, then green',
        const {
          'sequenceMs': [0, 1000, 2000, 3000],
        },
        names: const ['off', 'red_1', 'red_2', 'red_3', 'green'],
      ),
      _mk(
        'wrong_way',
        [wrong(true), wrong(false)],
        'Wrong way: blink between the two',
        const {'blinkMs': 320},
        names: const ['on', 'off'],
      ),
      _mk(
        'final_lap',
        [
          for (final c in [accent, 0xFFFFFFFF])
            fin(
              Vg(fl.ceil() + m * 2 + 48, 40 + m * 2 + 40)
                ..let((g) => shout(g, 'FINAL LAP', g.w / 2, m + 20, 40, c)),
            ),
        ],
        'Final lap: flash once, then hold',
        const {'flashMs': 90, 'holdMs': 1600},
        names: const ['hold', 'flash'],
      ),
      _mk(
        'finish',
        [
          sign(
            'finish',
            'banner',
            (g, w, h) {
              callWord(
                g,
                'FINISH',
                m + w / 2,
                m + (h - 54) / 2,
                54,
                fieldColour('banner'),
              );
            },
            fw,
            100,
          ),
        ],
        'The finish banner',
        const {
          'pop': {'fromScale': 0.6, 'ms': 160},
        },
      ),
    ];
  }

  /// A layout line with everything a game can set.
  Map<String, Object?> at(
    String kind,
    String anchor,
    num dx,
    num dy, {
    String? frame,
    double scale = 1,
    double opacity = 1,
    int? rows,
  }) => {
    'kind': kind,
    'id': pieceId(kind),
    'anchor': anchor,
    'offset': [dx, dy],
    'scale': scale,
    'opacity': opacity,
    'show': true,
    'frame': ?frame,
    'rows': ?rows,
  };
}

extension _Let<T> on T {
  void let(void Function(T) f) => f(this);
}

String hex(int c) =>
    '#${(c & 0xFFFFFFFF).toRadixString(16).padLeft(8, '0').toUpperCase()}';

(double, double) hudPolar(double cx, double cy, double r, double deg) => (
  cx + math.cos(deg * math.pi / 180) * r,
  cy + math.sin(deg * math.pi / 180) * r,
);

/// A tick of a dial from radius [r0] to [r1] at angle [deg].
void hudTick(
  Vg g,
  double cx,
  double cy,
  double r0,
  double r1,
  double deg,
  double width,
  Paint p, {
  bool add = false,
  double alpha = 1,
}) {
  final (ax, ay) = hudPolar(cx, cy, r0, deg);
  final (bx, by) = hudPolar(cx, cy, r1, deg);
  g.stroke([ax, ay, bx, by], width, p, square: true, add: add, alpha: alpha);
}

/// An ellipse, filled, or only its edge [line] wide.
void hudEllipse(
  Vg g,
  double cx,
  double cy,
  double rx,
  double ry,
  Paint p, {
  double? line,
  double alpha = 1,
  double soft = 1,
  bool add = false,
}) {
  final k = math.min(rx, ry);
  g.shape(
    cx - rx,
    cy - ry,
    cx + rx,
    cy + ry,
    (x, y) {
      final dx = (x - cx) / rx, dy = (y - cy) / ry;
      final d = (math.sqrt(dx * dx + dy * dy) - 1) * k;
      return line == null ? d : (d + line / 2).abs() - line / 2;
    },
    p,
    alpha: alpha,
    soft: soft,
    add: add,
  );
}

/// The edge of a box, [line] wide, corners rounded by [r].
void hudFrame(
  Vg g,
  double x,
  double y,
  double w,
  double h,
  double line,
  Paint p, {
  double r = 0,
  double alpha = 1,
  bool add = false,
}) {
  final cx = x + w / 2, cy = y + h / 2;
  g.shape(
    x,
    y,
    x + w,
    y + h,
    (px, py) {
      final qx = (px - cx).abs() - w / 2 + r, qy = (py - cy).abs() - h / 2 + r;
      final ox = math.max(qx, 0.0), oy = math.max(qy, 0.0);
      final d =
          math.sqrt(ox * ox + oy * oy) + math.min(math.max(qx, qy), 0.0) - r;
      return (d + line / 2).abs() - line / 2;
    },
    p,
    alpha: alpha,
    add: add,
  );
}

/// A small picture of [kind] about ([cx], [cy]), [s] across.
void hudIcon(Vg g, String kind, double cx, double cy, double s, int c) {
  final p = solid(c), u = s / 20;
  List<double> pts(List<double> v) => [
    for (var i = 0; i < v.length; i += 2) ...[cx + v[i] * u, cy + v[i + 1] * u],
  ];
  switch (kind) {
    case 'bolt':
      g.poly(pts([2, -10, -6, 1, -1, 1, -3, 10, 6, -2, 1, -2]), p);
    case 'coin':
      g.disc(cx, cy, 9 * u, p);
      g.arc(cx, cy, 6 * u, 1.4 * u, solid(0x70000000));
      g.rect(cx - 1 * u, cy - 4 * u, 2 * u, 8 * u, solid(0x70000000));
    case 'note':
      g.rect(cx - 10 * u, cy - 6 * u, 20 * u, 12 * u, p, r: 2 * u);
      g.disc(cx, cy, 3.4 * u, solid(0x70000000));
    case 'heart':
      g.disc(cx - 4.4 * u, cy - 3 * u, 5 * u, p);
      g.disc(cx + 4.4 * u, cy - 3 * u, 5 * u, p);
      g.poly(pts([-9, -1, 9, -1, 0, 9.5]), p);
    case 'flag':
      for (var i = 0; i < 12; i++) {
        if ((i % 4 + i ~/ 4).isEven) {
          g.rect(
            cx - 8 * u + (i % 4) * 4 * u,
            cy - 7 * u + (i ~/ 4) * 4 * u,
            4 * u,
            4 * u,
            p,
          );
        }
      }
      g.rect(cx - 9 * u, cy - 8 * u, 1.6 * u, 17 * u, p);
    case 'badge':
      g.poly(pts([0, -10, 8, -6, 8, 2, 0, 10, -8, 2, -8, -6]), p);
      g.poly(
        pts([
          0,
          -5,
          1.6,
          -1.4,
          5,
          -1.4,
          2.4,
          1,
          3.4,
          5,
          0,
          2.6,
          -3.4,
          5,
          -2.4,
          1,
          -5,
          -1.4,
          -1.6,
          -1.4,
        ]),
        solid(0xFFFFFFFF),
      );
    case 'todo':
      g.rect(cx - 6 * u, cy - 6 * u, 12 * u, 12 * u, solid(0x00000000));
      g.stroke(
        pts([-6, -6, 6, -6, 6, 6, -6, 6]),
        1.6 * u,
        p,
        closed: true,
        square: true,
      );
    case 'done':
      g.rect(cx - 7 * u, cy - 7 * u, 14 * u, 14 * u, p, r: 2 * u);
      g.stroke(pts([-4, 0, -1, 3.4, 4.4, -3.6]), 2.2 * u, solid(0xFF14141C));
    case 'uturn':
      g.stroke(pts([4, 9, 4, -3]), 4.2 * u, p, square: true);
      g.arc(cx - 1 * u, cy - 3 * u, 5 * u, 4.2 * u, p, a0: 180, a1: 360);
      g.stroke(pts([-6, -3, -6, 3]), 4.2 * u, p, square: true);
      g.poly(pts([-12, 2, 0, 2, -6, 10]), p);
  }
}

// ------------------------------------------------------------- putting on

/// [src] over [dst] at ([x], [y]), [opacity] see-through, tinted [tint].
void hudBlit(Px dst, Px src, int x, int y, {double opacity = 1, int? tint}) {
  final tr = tint == null ? 255 : (tint >> 16) & 255;
  final tg = tint == null ? 255 : (tint >> 8) & 255;
  final tb = tint == null ? 255 : tint & 255;
  for (var j = 0; j < src.h; j++) {
    final yy = y + j;
    if (yy < 0 || yy >= dst.h) continue;
    for (var i = 0; i < src.w; i++) {
      final xx = x + i;
      if (xx < 0 || xx >= dst.w) continue;
      final c = src.px[j * src.w + i];
      final a = ((c >>> 24) & 255) / 255 * opacity;
      if (a <= 0) continue;
      final d = dst.px[yy * dst.w + xx];
      final da = ((d >>> 24) & 255) / 255;
      final oa = a + da * (1 - a);
      int ch(int s, int t) {
        final sc = ((c >> s) & 255) * t / 255, dc = (d >> s) & 255;
        return ((sc * a + dc * da * (1 - a)) / oa).round().clamp(0, 255);
      }

      dst.px[yy * dst.w + xx] =
          ((oa * 255).round() << 24) |
          (ch(16, tr) << 16) |
          (ch(8, tg) << 8) |
          ch(0, tb);
    }
  }
}

/// [p] made [k] times its size (smoothly, or dot by dot for pixel art).
Px hudScaled(Px p, double k, {bool smooth = true}) {
  if (k == 1) return p;
  final o = Px((p.w * k).round(), (p.h * k).round());
  for (var y = 0; y < o.h; y++) {
    for (var x = 0; x < o.w; x++) {
      if (!smooth) {
        o.px[y * o.w + x] =
            p.px[(y ~/ k).clamp(0, p.h - 1) * p.w + (x ~/ k).clamp(0, p.w - 1)];
        continue;
      }
      final fx = (x + 0.5) / k - 0.5, fy = (y + 0.5) / k - 0.5;
      o.px[y * o.w + x] = _sample(p, fx, fy);
    }
  }
  return o;
}

int _sample(Px p, double fx, double fy) {
  final x0 = fx.floor(), y0 = fy.floor();
  final tx = fx - x0, ty = fy - y0;
  var a = 0.0, r = 0.0, g = 0.0, b = 0.0;
  for (final (dx, dy, k) in [
    (0, 0, (1 - tx) * (1 - ty)),
    (1, 0, tx * (1 - ty)),
    (0, 1, (1 - tx) * ty),
    (1, 1, tx * ty),
  ]) {
    final c = p.get(x0 + dx, y0 + dy);
    final ca = ((c >>> 24) & 255) / 255 * k;
    a += ca;
    r += ((c >> 16) & 255) * ca;
    g += ((c >> 8) & 255) * ca;
    b += (c & 255) * ca;
  }
  if (a < 1 / 255) return 0;
  return ((a * 255).round().clamp(0, 255) << 24) |
      ((r / a).round().clamp(0, 255) << 16) |
      ((g / a).round().clamp(0, 255) << 8) |
      (b / a).round().clamp(0, 255);
}

/// [p] turned [deg] clockwise about its middle.
Px hudTurned(Px p, double deg) {
  final o = Px(p.w, p.h);
  final a = -deg * math.pi / 180, ca = math.cos(a), sa = math.sin(a);
  final cx = p.w / 2 - 0.5, cy = p.h / 2 - 0.5;
  for (var y = 0; y < p.h; y++) {
    for (var x = 0; x < p.w; x++) {
      final dx = x - cx, dy = y - cy;
      o.px[y * p.w + x] = _sample(
        p,
        cx + dx * ca - dy * sa,
        cy + dx * sa + dy * ca,
      );
    }
  }
  return o;
}

/// Writes [text] into [slot] of a smooth piece drawn on [dst] at ([ox],
/// [oy]) with glyph set [set], tinted [colour] (else the slot's own).
void hudWrite(
  Px dst,
  Map slot,
  HudPiece set,
  String text, {
  int ox = 0,
  int oy = 0,
  int? colour,
  double opacity = 1,
}) {
  final r = (slot['rect'] as List).cast<int>();
  final adv = (set.hud['advances'] as List).cast<num>();
  final origin = (set.hud['origin'] as List).cast<int>();
  final space = (set.hud['spaceAdvance'] as num).toDouble();
  final chars = set.glyphs!;
  double step(String ch) {
    final i = chars.indexOf(ch);
    return i < 0 ? space : adv[i].toDouble();
  }

  var total = 0.0;
  for (final ch in text.split('')) {
    total += step(ch);
  }
  var pen = switch (slot['align']) {
    'right' => r[0] + r[2] - total,
    'center' => r[0] + (r[2] - total) / 2,
    _ => r[0].toDouble(),
  };
  final tint =
      colour ?? int.parse((slot['colour'] as String).substring(1), radix: 16);
  for (final ch in text.split('')) {
    final i = chars.indexOf(ch);
    if (i >= 0) {
      hudBlit(
        dst,
        set.frames[i],
        ox + pen.round() - origin[0],
        oy + r[1] - origin[1],
        tint: tint,
        opacity: opacity,
      );
    }
    pen += step(ch);
  }
}

/// A smooth piece as a game would show it: its example numbers written
/// in, its gauge at [value] (else its example value). [frame]: a
/// variant's name.
Px hudShown(
  SmoothStyle s,
  String kind, {
  String? frame,
  Map<String, String> texts = const {},
  double? value,
}) {
  final all = {for (final p in s.pieces()) p.id: p as HudPiece};
  final p = all[s.pieceId(kind)]!;
  final names = p.frameNames ?? const <String>[];
  final form = p.hud['form'];
  final simpleBar = names.isNotEmpty && names.first == 'track';
  var k = frame == null ? 0 : names.indexOf(frame);
  if (k < 0) k = 0;
  final o = p.frames[simpleBar ? 0 : k].copy();
  final v = value ?? (p.hud['exampleValue'] as num?)?.toDouble() ?? 0.7;
  Px lit() => p.frames[simpleBar ? (k == 0 ? 1 : k) : k + 1];
  if (form == 'dial') {
    final n = all[p.hud['needle']]!.frames[0];
    final piv = (p.hud['pivot'] as List).cast<num>();
    final a = (p.hud['zeroAngle'] as num) + (p.hud['sweep'] as num) * v;
    hudBlit(
      o,
      hudTurned(n, a.toDouble()),
      (piv[0] - n.w / 2).round(),
      (piv[1] - n.h / 2).round(),
    );
  } else if (form == 'arc') {
    final l = lit();
    final c = (p.hud['centre'] as List).cast<num>();
    final a0 = (p.hud['zeroAngle'] as num).toDouble();
    final sw = (p.hud['sweep'] as num) * v;
    final part = Px(l.w, l.h);
    for (var y = 0; y < l.h; y++) {
      for (var x = 0; x < l.w; x++) {
        final a =
            (math.atan2(y + 0.5 - c[1], x + 0.5 - c[0]) * 180 / math.pi - a0) %
            360;
        if (a <= sw) part.px[y * l.w + x] = l.px[y * l.w + x];
      }
    }
    hudBlit(o, part, 0, 0);
  } else if (form == 'bar') {
    final l = lit();
    final fill = p.hud['fill'] as Map;
    final r = (fill['rect'] as List).cast<int>();
    final cells = fill['cells'] as int?;
    final up = fill['grow'] == 'up';
    var f = v;
    if (cells != null) f = (f * cells).round() / cells;
    final part = Px(l.w, l.h);
    for (var y = 0; y < l.h; y++) {
      for (var x = 0; x < l.w; x++) {
        final inX = x >= r[0] && x < r[0] + r[2];
        final inY = y >= r[1] && y < r[1] + r[3];
        final on =
            inX &&
            inY &&
            (up ? y >= r[1] + r[3] * (1 - f) : x < r[0] + r[2] * f);
        if (on) part.px[y * l.w + x] = l.px[y * l.w + x];
      }
    }
    hudBlit(o, part, 0, 0);
  }
  final colours = p.hud['slotColours'] as Map?;
  for (final sl in (p.hud['slots'] as List?) ?? const []) {
    final slot = sl as Map;
    final set = all[slot['font']]!;
    final of = colours?[frame ?? (names.isEmpty ? '' : names.first)] as Map?;
    final c = of?[slot['name']] == null
        ? null
        : int.parse((of![slot['name']] as String).substring(1), radix: 16);
    hudWrite(
      o,
      slot,
      set,
      texts[slot['name']] ?? slot['example'] as String,
      colour: c,
    );
  }
  return o;
}
