// The racing HUD: speedometer and tachometer dials with their needle,
// a digital speed readout, gear, lap counter, race position, timers,
// mini-map frame and markers, start countdown and lights, boost meter,
// "wrong way", "final lap", the finish banner and the money / reputation
// pop-ups. Drawn for a 240-line screen (320 x 240, 427 x 240) and blown
// up whole dots at a time; every piece leans the way the cars go.
//
// What a game needs beyond the picture (a needle's pivot and sweep, where
// the digits go, what moves) is in each piece's `hud` map, written into
// its `.ui.json` beside the usual fields.
import 'dart:math' as math;

import 'draw.dart';
import 'numbers.dart' show NumberStyle;
import 'piece.dart';
import 'racing_draw.dart';
import 'theme.dart';
import 'touch_retro.dart';

const racingGroup = 'Racing HUD';

/// A loud theme of the racing HUD's own, beside the kit's: night-black
/// plates, taxi yellow, hot pink, and a white cut-out edge like a sticker.
final streetTheme = UiTheme(
  id: 'street',
  name: 'Street Sticker',
  ink: 0xFF14101C,
  frame: const [0xFF55505F, 0xFF9C98A8, 0xFFE4E2EC, 0xFFFFFFFF],
  panel: const [0xFF362A44, 0xFF271E33, 0xFF1A1424],
  panelLine: 0xFFF0288A,
  accent: const [0xFFA86A00, 0xFFFFC400, 0xFFFFE65A, 0xFFFFFBD0],
  label: 0xFFFFFFFF,
  grey: const [0xFF2C2834, 0xFF4E4A58, 0xFF7C7888, 0xFFA8A4B4],
);

/// The themes the racing HUD comes in: the kit's, then [streetTheme].
final racingThemes = <UiTheme>[...uiThemes, streetTheme];

/// A piece with the racing data a game reads ([hud], the `hud` map of
/// its `.ui.json`).
class HudPiece extends UiPiece {
  HudPiece({
    required super.id,
    required super.frames,
    required this.hud,
    this.style = 'retro',
    this.smooth = false,
    super.group = racingGroup,
    super.theme,
    super.kind,
    super.frameNames,
    super.glyphs,
    super.glyphWidths,
    super.durationsMs,
    super.loop,
    super.pivot,
    super.about,
  });

  /// Slots are `[x, y, width, height]` in dots of the frame; angles are
  /// degrees, clockwise on the screen, 0 pointing right.
  final Map<String, Object?> hud;

  /// The HUD style it belongs to (racing_styles.dart): a game uses the
  /// pieces of one style, in one theme.
  final String style;

  /// Drawn with soft edges on a 720-line screen (else pixel art on a
  /// 240-line one).
  final bool smooth;

  @override
  bool get pixelArt => !smooth;

  @override
  Map<String, Object?> get sidecar {
    final out = {
      ...super.sidecar,
      'hud': {'style': style, if (smooth) 'designHeight': 720, ...hud},
    };
    // (Soft pictures scale smoothly and have no Pixel Forge sprite.)
    if (smooth) {
      out['filter'] = 'linear';
      out.remove('editable');
    }
    return out;
  }
}

/// A racing piece drawn when its pictures are first asked for: a page
/// that lists many does not draw them all.
class LateHudPiece extends HudPiece {
  LateHudPiece({
    required super.id,
    required this.width,
    required this.height,
    required this.draw,
    required super.hud,
    super.style,
    super.smooth,
    super.theme,
    super.kind,
    super.frameNames,
    super.about,
  }) : super(frames: const []);

  final List<Px> Function() draw;

  /// The size of a frame, known before it is drawn.
  @override
  final int width, height;
  late final List<Px> _frames = draw();
  @override
  List<Px> get frames => _frames;
}

/// The colours a theme gives the HUD.
class HudLook {
  HudLook(this.t);
  final UiTheme t;

  int get ink => t.ink;
  List<int> get rim => t.frame;
  List<int> get face => t.panel;
  List<int> get pop => t.accent;
  int get text => t.label;

  /// The theme's second colour (boost, best laps), dark to light.
  List<int> get cool =>
      _cool[t.id] ?? const [0xFF1A4CA8, 0xFF2E8CF0, 0xFF7ACCFF, 0xFFD8F0FF];

  /// The white edge of the sticker theme.
  int? get keyline => t.id == 'street' ? 0xFFFFFFFF : null;

  /// The dark groove gauges and segments sit in.
  int get groove => 0xFF000000 | mixColour(face[2], ink, 0.55);
}

/// Redline, warnings, the final lap: dark to light.
const hudHot = [0xFF7A0C10, 0xFFD82830, 0xFFFF6A60, 0xFFFFD0C8];

const _cool = <String, List<int>>{
  'clean': [0xFF3A5A8A, 0xFF6A9AE0, 0xFFA8CCFF, 0xFFE4F0FF],
  'parchment': [0xFF1E5A4A, 0xFF2E8A6A, 0xFF6AC09A, 0xFFC8F0DC],
  'neon': [0xFF0A6A8A, 0xFF2AD8F0, 0xFF8AF0FF, 0xFFE0FCFF],
  'candy': [0xFF8A2A6A, 0xFFE0509A, 0xFFFF9AC8, 0xFFFFE0F0],
  'iron': [0xFF2A4A6A, 0xFF4A86B8, 0xFF8AC0E8, 0xFFD8ECFA],
  'street': [0xFF8A0A4A, 0xFFF0288A, 0xFFFF7ABE, 0xFFFFD4EA],
};

/// The clear dots round every themed piece's art (the shadow and the
/// sticker edge live there).
const hudPad = 2;

Px _done(Px art, HudLook l) => stickered(art, keyline: l.keyline, pad: hudPad);

List<int> _rect(int x, int y, int w, int h) => [x + hudPad, y + hudPad, w, h];

// ------------------------------------------------------------- plates

/// A leaning plate: an outline, a rim lit from the top left, a face in
/// bands; [tab] dots at the left in [tabRamp] (dark to light) for a label.
class _Plate {
  _Plate(
    this.w,
    this.h, {
    required int ink,
    required List<int> rim,
    required List<int> face,
    this.tab = 0,
    List<int>? tabRamp,
    this.k = 0.25,
  }) : px = Px(w, h) {
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final u = x - off(y);
        bool inside(int i) => y >= i && y < h - i && u >= i && u < flat - i;
        if (!inside(0)) continue;
        int c;
        if (!inside(1)) {
          c = ink;
        } else if (!inside(2)) {
          c = y == 1
              ? rim[3]
              : u == 1
              ? rim[2]
              : y == h - 2
              ? rim[0]
              : rim[1];
        } else if (u < tab && tabRamp != null) {
          final v = (y - 2) / (h - 4);
          c = y == 2
              ? tabRamp[3]
              : v < 0.55
              ? tabRamp[2]
              : tabRamp[1];
        } else if (u == tab && tabRamp != null) {
          c = ink;
        } else {
          final v = (y - 2) / (h - 4);
          c = v < 0.34 ? face[0] : (v < 0.67 ? face[1] : face[2]);
        }
        px.set(x, y, c);
      }
    }
  }

  final int w, h, tab;
  final double k;
  final Px px;

  /// How far row [y] leans.
  int off(int y) => ((h - 1 - y) * k).round();

  /// The width of each row.
  int get flat => w - off(0);

  /// [o] put at ([u], [y]) of the plate, moved with the lean of its
  /// middle row.
  void put(Px o, int u, int y) => px.paste(o, u + off(y + o.h ~/ 2), y);

  /// [o] in the middle of the tab.
  void onTab(Px o) => put(o, 2 + (tab - 2 - o.w) ~/ 2, (h - o.h) ~/ 2);

  /// Two racing stripes near the right end.
  void stripes(int a, int b) {
    for (var y = 2; y < h - 2; y++) {
      for (final (du, c) in [(9, a), (8, a), (6, b), (5, b)]) {
        px.set(flat - du + off(y), y, c);
      }
    }
  }
}

_Plate _tag(
  HudLook l,
  int w,
  int h, {
  int tab = 0,
  List<int>? tabRamp,
  List<int>? face,
}) => _Plate(
  w,
  h,
  ink: l.ink,
  rim: l.rim,
  face: face ?? l.face,
  tab: tab,
  tabRamp: tabRamp ?? l.pop,
);

// -------------------------------------------------------------- digits

/// The racing digit colours (top to bottom, a line, a shadow).
const raceStyles = <String, NumberStyle>{
  'white': (
    fill: [0xFFFFFFFF, 0xFFF0F2F8, 0xFFBEC6DA],
    outline: 0xFF14141C,
    shadow: 0xA0000000,
  ),
  'gold': (
    fill: [0xFFFFF6A0, 0xFFFFCC30, 0xFFFF8A10],
    outline: 0xFF4A1400,
    shadow: 0xA0200000,
  ),
  'green': (
    fill: [0xFFDAFFCA, 0xFF6EE070, 0xFF22A04A],
    outline: 0xFF06300E,
    shadow: 0xA0000000,
  ),
  'red': (
    fill: [0xFFFFD8CC, 0xFFFF7A5A, 0xFFE02A20],
    outline: 0xFF4A0000,
    shadow: 0xA0000000,
  ),
};

const raceChars = '0123456789:.\'"/+-';

int hudInkWidth(Px p) {
  for (var x = p.w - 1; x >= 0; x--) {
    for (var y = 0; y < p.h; y++) {
      if (p.solid(x, y)) return x + 1;
    }
  }
  return 1;
}

/// A set of leaning racing glyphs [h] dots high in a cell [w] wide,
/// strokes [t] thick.
HudPiece raceDigits(
  String id, {
  required int h,
  required int w,
  required int t,
  required String style,
  required String about,
  String chars = raceChars,
}) {
  final st = raceStyles[style]!;
  final frames = <Px>[], widths = <int>[];
  for (final ch in chars.split('')) {
    final g = strokeGlyph(ch, w, h, t);
    widths.add(hudInkWidth(g) + 2);
    final f = Px(w + leanOf(h) + 3, h + 3)
      ..paste(banded(lean(g), st.fill), 1, 1);
    f.outline(st.outline!, round: false);
    frames.add(f..dropShadow(st.shadow!));
  }
  return HudPiece(
    id: id,
    frames: frames,
    kind: UiKind.glyphs,
    glyphs: chars,
    glyphWidths: widths,
    about: about,
    hud: {
      'advance': w + 2,
      'lean': leanOf(h),
      'capHeight': h,
      'use':
          'Step every digit by "advance" dots so a changing number does '
          'not jiggle (the frames lean over each other: draw left to '
          'right); other glyphs step by their glyphWidth + 1.',
    },
  );
}

/// [text] set in the digit set [set] the way its `hud.use` says.
Px hudText(UiPiece set, String text) {
  final adv = set is HudPiece ? set.hud['advance'] as int? : null;
  final spots = <(int, int)>[];
  var x = 0;
  for (final ch in text.split('')) {
    final k = set.glyphs!.indexOf(ch);
    if (k < 0) {
      x += (adv ?? set.width) ~/ 2;
      continue;
    }
    spots.add((k, x));
    final digit = '0123456789'.contains(ch);
    x += digit && adv != null ? adv : set.glyphWidths![k] + 1;
  }
  final out = Px(spots.isEmpty ? 1 : spots.last.$2 + set.width, set.height);
  for (final (k, at) in spots) {
    out.paste(set.frames[k], at, 0);
  }
  return out;
}

// --------------------------------------------------------------- dials

/// Every dial's zero is at 150 degrees (down and left) and its needle
/// sweeps 240 degrees clockwise over the top.
const dialZero = 150.0, dialSweep = 240.0;
const _dial = 64;

Px _dialFace(
  HudLook l, {
  required int majors,
  List<String> labels = const [],
  double hotFrom = 2,
  List<int> zone = hudHot,
  String? unit,
  bool pod = false,
}) {
  final p = Px(_dial, _dial);
  const c = _dial / 2;
  for (var y = 0; y < _dial; y++) {
    for (var x = 0; x < _dial; x++) {
      final dx = x + 0.5 - c, dy = y + 0.5 - c;
      final r = math.sqrt(dx * dx + dy * dy);
      if (r > 31.6) continue;
      int col;
      if (r > 30.6 || (r > 26.4 && r <= 27.4)) {
        col = l.ink;
      } else if (r > 27.4) {
        // The bezel: lit from the top left, a groove turned the other way.
        var n = -(dx + dy) / (r * 1.4142);
        if (r <= 28.5) n = -n * 0.7;
        col = n > 0.55
            ? l.rim[3]
            : n > 0.05
            ? l.rim[2]
            : n > -0.5
            ? l.rim[1]
            : l.rim[0];
      } else {
        final v = (y - 5) / 54;
        col = v < 0.34 ? l.face[0] : (v < 0.67 ? l.face[1] : l.face[2]);
        // The band the ticks stand in.
        final f =
            ((math.atan2(dy, dx) * 180 / math.pi - dialZero) % 360) / dialSweep;
        if (r > 22.4 && r <= 25.4 && f <= 1.012) {
          col = f >= hotFrom ? (r > 24.4 ? zone[2] : zone[1]) : l.groove;
        }
      }
      p.set(x, y, col);
    }
  }
  (double, double) at(double f, double r) {
    final a = (dialZero + dialSweep * f) * math.pi / 180;
    return (c + math.cos(a) * r, c + math.sin(a) * r);
  }

  final soft = 0xFF000000 | mixColour(0xFFFFFFFF, l.groove, 0.5);
  for (var k = 0; k < majors; k++) {
    final f = k / (majors - 1);
    if (k < majors - 1) {
      final (x0, y0) = at(f + 0.5 / (majors - 1), 23.4);
      final (x1, y1) = at(f + 0.5 / (majors - 1), 25.0);
      strokePath(p, [x0, y0, x1, y1], 1.1, f >= hotFrom ? zone[3] : soft);
    }
    final (x0, y0) = at(f, 21.6);
    final (x1, y1) = at(f, 24.9);
    final hot = f >= hotFrom - 0.001;
    strokePath(p, [x0, y0, x1, y1], 1.9, 0xFFFFFFFF);
    if (k < labels.length && labels[k].isNotEmpty) {
      final tx = textPx(labels[k], 'small', hot ? zone[2] : l.text);
      final (lx, ly) = at(f, labels[k].length > 2 ? 14.0 : 16.0);
      p.paste(tx, (lx - tx.w / 2).round(), (ly - tx.h / 2).round());
    }
  }
  if (unit != null) {
    final tx = textPx(
      unit,
      'small',
      0xFF000000 | mixColour(l.text, l.face[1], 0.3),
    );
    p.paste(tx, ((_dial - tx.w) / 2).round(), pod ? 37 : 43);
  }
  if (pod) {
    // The gear's window, hung on the bottom of the dial.
    p.box(23, 45, 40, 61, l.ink);
    p.box(24, 46, 39, 60, l.rim[1]);
    p.hline(24, 39, 46, l.rim[3]);
    p.vline(24, 46, 60, l.rim[2]);
    p.hline(24, 39, 60, l.rim[0]);
    p.box(25, 47, 38, 59, l.ink);
    p.box(26, 48, 38, 59, 0xFF16161E);
  } else {
    // Three racing stripes in the gap.
    for (final (k, col) in [l.pop[1], l.pop[2], l.cool[2]].indexed) {
      strokePath(p, [26.0 + k * 5, 56.5, 28.0 + k * 5, 51.5], 2, col);
    }
  }
  return p;
}

/// The needle pointing [deg] (0 right, clockwise), turning about the
/// middle of a [size] x [size] frame, its hub on top.
Px needlePx(HudLook l, double deg, {int size = 56}) {
  final p = Px(size, size);
  final c = size / 2, a = deg * math.pi / 180;
  final ux = math.cos(a), uy = math.sin(a);
  for (var y = 0; y < size; y++) {
    for (var x = 0; x < size; x++) {
      final dx = x + 0.5 - c, dy = y + 0.5 - c;
      final along = dx * ux + dy * uy, across = dy * ux - dx * uy;
      if (along < -7.5 || along > 24.2) continue;
      final hw = along < 0 ? 2.0 : 2.3 - 1.7 * along / 24.2;
      if (across.abs() > hw) continue;
      p.set(
        x,
        y,
        along < -1
            ? l.rim[1]
            : along > 20
            ? l.pop[3]
            : (across * (ux - uy) > 0 ? l.pop[1] : l.pop[2]),
      );
    }
  }
  p.outline(l.ink);
  for (var y = 0; y < size; y++) {
    for (var x = 0; x < size; x++) {
      final dx = x + 0.5 - c, dy = y + 0.5 - c;
      final r = math.sqrt(dx * dx + dy * dy);
      if (r > 4.1) continue;
      p.set(
        x,
        y,
        r > 3.1 || r < 1
            ? l.ink
            : (dx + dy < -1.2
                  ? l.rim[3]
                  : (dx + dy < 2.4 ? l.rim[2] : l.rim[1])),
      );
    }
  }
  return p;
}

const needleStep = 5;

const hudAngles =
    'Degrees, clockwise on the screen, 0 pointing right. The needle '
    'for a value v is at zeroAngle + sweep * (v - min) / (max - min).';

Map<String, Object?> _dialHud(UiTheme t, Map<String, Object?> more) => {
  'pivot': [_dial / 2 + hudPad, _dial / 2 + hudPad],
  'zeroAngle': dialZero,
  'sweep': dialSweep,
  'clockwise': true,
  'angles': hudAngles,
  'needle': 'race_needle_${t.id}',
  'needleSteps': 'race_needle_steps_${t.id}',
  'animates': ['needle'],
  ...more,
};

// ---------------------------------------------------------------- icons

Px hudBolt(List<int> ramp, int ink) {
  final p = Px(9, 13);
  fillShape(p, [
    5.2,
    0,
    0.6,
    7.2,
    3.6,
    7.2,
    2.4,
    13,
    8.4,
    5,
    5,
    5,
    7.4,
    0,
  ], ramp[2]);
  for (var y = 0; y < 13; y++) {
    for (var x = 0; x < 9; x++) {
      if (p.solid(x, y) && !p.solid(x - 1, y)) p.set(x, y, ramp[3]);
    }
  }
  return padded(p, 1)..outline(ink);
}

Px hudCoin(String? sym) {
  final p = Px(13, 13);
  for (var y = 0; y < 13; y++) {
    for (var x = 0; x < 13; x++) {
      final dx = x - 6, dy = y - 6;
      final d = dx * dx + dy * dy;
      if (d > 38) continue;
      p.set(
        x,
        y,
        d > 27
            ? 0xFF4A1E00
            : d > 17
            ? (dx + dy < 0 ? 0xFFFFF2A0 : 0xFFD08A10)
            : 0xFFFFCC30,
      );
    }
  }
  const marks = {
    'yen': ['#...#', '.#.#.', '..#..', '#####', '..#..', '#####', '..#..'],
    'dollar': ['..#..', '.####', '#.#..', '.###.', '..#.#', '####.', '..#..'],
  };
  if (sym != null) p.stamp(marks[sym]!, const {'#': 0xFF6A2E00}, 4, 3);
  return p;
}

/// A bank note, a little turned.
Px hudNote() {
  final p = Px(13, 13);
  p.box(0, 2, 12, 10, 0xFF06300E);
  p.box(1, 3, 11, 9, 0xFF6EE070);
  p.hline(1, 11, 3, 0xFFDAFFCA);
  p.hline(1, 11, 9, 0xFF22A04A);
  for (var y = 4; y <= 8; y++) {
    for (var x = 4; x <= 8; x++) {
      final d = (x - 6) * (x - 6) + (y - 6) * (y - 6);
      if (d <= 5) p.set(x, y, d > 2 ? 0xFF167A36 : 0xFFDAFFCA);
    }
  }
  p.set(2, 4, 0xFF167A36);
  p.set(10, 8, 0xFF167A36);
  return p;
}

Px hudHeart() {
  final p = Px(13, 13);
  p.stamp(
    const [
      '..ooo...ooo..',
      '.o122o.o222o.',
      'o12222o22222o',
      'o22222222222o',
      'o22222222223o',
      'o22222222223o',
      '.o222222223o.',
      '..o2222223o..',
      '...o22223o...',
      '....o223o....',
      '.....o3o.....',
      '......o......',
    ],
    const {'o': 0xFF5A0A2A, '1': 0xFFFFE0EC, '2': 0xFFFF5A8E, '3': 0xFFC8285E},
  );
  return p;
}

/// A chequered flag on its pole.
Px hudFlag() {
  final p = Px(13, 13);
  p.vline(1, 0, 12, 0xFF14141C);
  p.vline(2, 0, 12, 0xFFB8B8C4);
  for (var x = 3; x < 13; x++) {
    final dy = x > 9 ? 1 : (x > 5 ? 0 : 1);
    for (var y = 0; y < 8; y++) {
      final dark = ((x - 3) ~/ 2 + y ~/ 2).isOdd;
      p.set(x, y + dy, dark ? 0xFF14141C : 0xFFFFFFFF);
    }
    p.set(x, 8 + dy, 0xFF14141C);
  }
  return p;
}

/// A five-point badge.
Px hudBadge() {
  final p = Px(13, 13);
  final pts = <double>[];
  for (var k = 0; k < 10; k++) {
    final a = -math.pi / 2 + k * math.pi / 5;
    final r = k.isEven ? 6.6 : 3.0;
    pts
      ..add(6.5 + math.cos(a) * r)
      ..add(7.0 + math.sin(a) * r);
  }
  fillShape(p, pts, 0xFFFFCC30);
  for (var y = 0; y < 13; y++) {
    for (var x = 0; x < 13; x++) {
      if (p.solid(x, y) && y < 6 && x < 7) p.set(x, y, 0xFFFFF2A0);
    }
  }
  p.box(5, 6, 7, 8, 0xFF2E6CE0);
  p.set(5, 6, 0xFFA8D0FF);
  return p..outline(0xFF4A1E00);
}

// -------------------------------------------------------- themed pieces

List<UiPiece> racingThemedPieces(UiTheme t) {
  final l = HudLook(t);
  final dim = 0xFF000000 | mixColour(l.text, l.face[1], 0.3);

  // Dials.
  final speedo = [
    _dialFace(
      l,
      majors: 10,
      labels: const ['0', '', '40', '', '80', '', '120', '', '160'],
      hotFrom: 7 / 9,
      zone: l.pop,
      unit: 'km/h',
    ),
    _dialFace(
      l,
      majors: 7,
      labels: const ['0', '', '40', '', '80', '', '120'],
      hotFrom: 5 / 6,
      zone: l.pop,
      unit: 'mph',
    ),
    _dialFace(l, majors: 11, hotFrom: 0.8, zone: l.pop),
  ];
  final tacho = _dialFace(
    l,
    majors: 10,
    labels: const ['0', '', '2', '', '4', '', '6', '', '8'],
    hotFrom: 7 / 9,
    unit: 'RPM',
    pod: true,
  );

  // The digital speed readout.
  Px digital(String unit) {
    final g = _tag(l, 98, 30);
    g.stripes(l.pop[1], l.cool[1]);
    g.put(textPx(unit, 'small', l.pop[2]), 62, 17);
    return g.px;
  }

  // The gear on its own.
  final gear = _tag(l, 23, 18).px;

  // Lap counter.
  Px lap(bool last) {
    final g = _tag(
      l,
      98,
      21,
      tab: 30,
      tabRamp: last ? hudHot : l.pop,
      face: last
          ? [
              for (final c in l.face)
                (c & 0xFF000000) | (mixColour(c, hudHot[0], 0.55) & 0xFFFFFF),
            ]
          : null,
    );
    g.onTab(textPx('LAP', 'comic', last ? 0xFFFFFFFF : l.ink));
    return g.px;
  }

  // Timers.
  const timeLabels = ['TIME', 'BEST', 'LAP', 'LAST'];
  Px time(int k) {
    final g = _tag(
      l,
      128,
      21,
      tab: 37,
      tabRamp: switch (k) {
        1 => l.cool,
        2 => l.rim,
        3 => t.grey,
        _ => l.pop,
      },
    );
    g.onTab(textPx(timeLabels[k], 'comic', l.ink));
    return g.px;
  }

  Px lapRow(bool best) {
    final g = _tag(l, 84, 15, tab: 18, tabRamp: best ? l.cool : t.grey);
    return g.px;
  }

  // Mini-map: the tinted back and the ring that goes over the game's map.
  Px map(bool round, bool ring) {
    const s = 72, c = s / 2;
    final p = Px(s, s);
    final back = (0xB8 << 24) | (l.face[2] & 0xFFFFFF);
    final grid = (0xB8 << 24) | (mixColour(l.face[2], l.text, 0.14) & 0xFFFFFF);
    for (var y = 0; y < s; y++) {
      for (var x = 0; x < s; x++) {
        final dx = x + 0.5 - c, dy = y + 0.5 - c;
        final ax = dx.abs(), ay = dy.abs();
        final r = round
            ? math.sqrt(dx * dx + dy * dy)
            : math.max(math.max(ax, ay), ax + ay - 27);
        if (r > 35.6) continue;
        if (!ring) {
          if (r > 31.5) continue;
          final line =
              (r - 16).abs() < 0.55 ||
              ((ax < 0.6 || ay < 0.6) && r < 31 && r > 3);
          p.set(x, y, line ? grid : back);
          continue;
        }
        if (r <= 30.6) continue;
        var n = -(dx + dy) / (math.sqrt(dx * dx + dy * dy) * 1.4142);
        if (r <= 32.6) n = -n * 0.7;
        p.set(
          x,
          y,
          r > 34.6 || r <= 31.6
              ? l.ink
              : n > 0.55
              ? l.rim[3]
              : n > 0.05
              ? l.rim[2]
              : n > -0.5
              ? l.rim[1]
              : l.rim[0],
        );
      }
    }
    if (ring) {
      // North, and a nick at each other side.
      fillShape(p, [36, 1, 32, 8, 40, 8], l.ink);
      fillShape(p, [36, 2.6, 33.6, 7, 38.4, 7], l.pop[2]);
      for (final (x, y) in [(68, 35), (35, 68), (2, 35)]) {
        p.box(x, y, x + 1, y + 1, l.pop[2]);
      }
    }
    return p;
  }

  // Boost meter: ten leaning segments.
  Px boost(int lit, {bool burn = false, bool flash = false}) {
    final g = _tag(l, 88, 15, tab: 15, tabRamp: flash ? l.rim : l.pop);
    g.onTab(hudBolt(flash ? l.pop : [l.ink, l.ink, l.ink, l.ink], l.ink));
    for (var k = 0; k < 10; k++) {
      final on = k < lit;
      final ramp = burn
          ? const [0xFFC82A10, 0xFFFF7A20, 0xFFFFD040, 0xFFFFFBC0]
          : (k >= 7 ? l.pop : l.cool);
      for (var y = 3; y <= 11; y++) {
        for (var u = 18 + k * 6; u < 23 + k * 6; u++) {
          final c = !on
              ? (y == 3 ? l.ink : l.groove)
              : flash
              ? (y < 8 ? 0xFFFFFFFF : ramp[3])
              : y == 3
              ? ramp[3]
              : y < 8
              ? ramp[2]
              : ramp[1];
          g.px.set(u + g.off(y), y, c);
        }
      }
    }
    return g.px;
  }

  // Pop-ups.
  Px popup(Px icon, List<int> ramp, {String? word}) {
    final g = _tag(l, 86, 21, tab: 20, tabRamp: ramp);
    g.onTab(icon);
    if (word != null) {
      final tx = textPx(word, 'small', dim);
      g.put(tx, 78 - tx.w, 7);
    }
    return g.px;
  }

  const moneyRamp = [0xFF0A5A20, 0xFF22A04A, 0xFF6EE070, 0xFFDAFFCA];
  const pinkRamp = [0xFF8A2A5A, 0xFFE8609A, 0xFFFFA8CC, 0xFFFFE4F0];
  const blueRamp = [0xFF16308A, 0xFF2E6CE0, 0xFF7AB0FF, 0xFFD8E8FF];

  const levels = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9', '10'];
  const meterUse =
      'Frame n is n tenths full: show frame (boost * 10).round(). '
      'race_boost_burn is the same meter while the boost is being used, '
      'race_boost_ready a flash to play when it is full.';
  return [
    HudPiece(
      id: 'race_speedo_dial',
      theme: t,
      frames: [for (final f in speedo) _done(f, l)],
      kind: UiKind.variants,
      frameNames: const ['kmh', 'mph', 'plain'],
      about: 'Speedometer dial: km/h to 180, mph to 120, or ticks only',
      hud: _dialHud(t, {
        'scales': {
          'kmh': {'min': 0, 'max': 180},
          'mph': {'min': 0, 'max': 120},
          'plain': {'min': 0, 'max': 1},
        },
        'use':
            'Pick a frame by unit; "plain" has ten even steps and no '
            'numbers for any top speed. Draw the needle over it, turning '
            'about "pivot".',
      }),
    ),
    HudPiece(
      id: 'race_tacho_dial',
      theme: t,
      frames: [_done(tacho, l)],
      about: 'Tachometer, redline from 7000, a window for the gear',
      hud: _dialHud(t, {
        'scales': {
          'rpm': {'min': 0, 'max': 9000},
        },
        'redlineFrom': 7000,
        'slots': [
          {
            'name': 'gear',
            'rect': _rect(25, 47, 14, 13),
            'digits': 'digits_gear',
            'align': 'center',
          },
        ],
        'animates': ['needle', 'gear'],
        'use':
            'Needle over the dial; the gear glyph (digits_gear) in the '
            '"gear" slot.',
      }),
    ),
    HudPiece(
      id: 'race_needle',
      theme: t,
      frames: [needlePx(l, 0)],
      pivot: (28, 28),
      about: 'Dial needle pointing right, for engines that turn sprites',
      hud: {
        'pivot': [28.0, 28.0],
        'pointsAt': 0,
        'length': 24,
        'angles': hudAngles,
        'use':
            'Turn it about "pivot" (put that on the dial\'s pivot). For '
            'crisp dots at every angle use race_needle_steps instead.',
      },
    ),
    HudPiece(
      id: 'race_needle_steps',
      theme: t,
      frames: [
        for (var a = 0; a < 360; a += needleStep) needlePx(l, a.toDouble()),
      ],
      kind: UiKind.variants,
      frameNames: [for (var a = 0; a < 360; a += needleStep) '$a'],
      pivot: (28, 28),
      about: 'The needle drawn at every 5 degrees (no sprite turning)',
      hud: {
        'pivot': [28.0, 28.0],
        'stepDegrees': needleStep,
        'angles': hudAngles,
        'use':
            'Frame = (angle / stepDegrees).round() % frameCount; put the '
            'frame\'s middle on the dial\'s pivot.',
      },
    ),
    HudPiece(
      id: 'race_speed_digital',
      theme: t,
      frames: [_done(digital('km/h'), l), _done(digital('mph'), l)],
      kind: UiKind.variants,
      frameNames: const ['kmh', 'mph'],
      about: 'Digital speed readout: three big digits and the unit',
      hud: {
        'slots': [
          {
            'name': 'speed',
            'rect': _rect(5, 2, 54, 25),
            'digits': 'digits_race_big',
            'align': 'right',
            'chars': 3,
          },
        ],
        'animates': ['speed'],
        'use':
            'Instead of the speedometer dial, or under the tachometer. '
            'The speed goes in the slot, right-aligned.',
      },
    ),
    HudPiece(
      id: 'race_gear_box',
      theme: t,
      frames: [_done(gear, l)],
      about: 'A window for the gear, for a HUD without the tachometer',
      hud: {
        'slots': [
          {
            'name': 'gear',
            'rect': _rect(4, 2, 14, 13),
            'digits': 'digits_gear',
            'align': 'center',
          },
        ],
        'animates': ['gear'],
      },
    ),
    HudPiece(
      id: 'race_lap_counter',
      theme: t,
      frames: [_done(lap(false), l), _done(lap(true), l)],
      kind: UiKind.variants,
      frameNames: const ['normal', 'final'],
      about: 'Lap counter ("LAP 2/3"); the red one for the last lap',
      hud: {
        'slots': [
          {
            'name': 'lap',
            'rect': _rect(34, 2, 58, 17),
            'digits': 'digits_race',
            'align': 'center',
            'example': '2/3',
          },
        ],
        'animates': ['lap'],
        'use':
            'Write "lap/laps" in the slot. Switch to the "final" frame '
            'on the last lap (race_final_lap can flash over the screen).',
      },
    ),
    HudPiece(
      id: 'race_time_plate',
      theme: t,
      frames: [for (var k = 0; k < 4; k++) _done(time(k), l)],
      kind: UiKind.variants,
      frameNames: const ['time', 'best', 'lap', 'last'],
      about: 'Timer plate: race time, best lap, this lap or the last lap',
      hud: {
        'slots': [
          {
            'name': 'time',
            'rect': _rect(41, 2, 80, 17),
            'digits': 'digits_race',
            'align': 'right',
            'example': '1:23.45',
          },
        ],
        'animates': ['time'],
        'use':
            'The frame is the label. digits_race has : . \' " so a game '
            'writes 1:23.45 or 1\'23"45.',
      },
    ),
    HudPiece(
      id: 'race_lap_row',
      theme: t,
      frames: [_done(lapRow(false), l), _done(lapRow(true), l)],
      kind: UiKind.variants,
      frameNames: const ['lap', 'best'],
      about: 'One row of a list of lap times; "best" marks the fastest',
      hud: {
        'slots': [
          {
            'name': 'lap',
            'rect': _rect(4, 1, 14, 12),
            'digits': 'digits_race_small',
            'align': 'center',
          },
          {
            'name': 'time',
            'rect': _rect(21, 1, 50, 12),
            'digits': 'digits_race_small',
            'align': 'left',
            'example': '0:42.18',
          },
        ],
        'rowStep': 15,
        'use': 'Stack rows "rowStep" dots apart under the timer.',
      },
    ),
    HudPiece(
      id: 'race_minimap',
      theme: t,
      frames: [
        for (final round in [true, false])
          for (final ring in [false, true]) _done(map(round, ring), l),
      ],
      kind: UiKind.variants,
      frameNames: const [
        'round_back',
        'round_ring',
        'square_back',
        'square_ring',
      ],
      about: 'Mini-map frame, round or square: a tinted back and a ring',
      hud: {
        'mapArea': {
          'round': {
            'shape': 'circle',
            'centre': [36 + hudPad, 36 + hudPad],
            'radius': 31,
          },
          'square': {
            'shape': 'cutSquare',
            'centre': [36 + hudPad, 36 + hudPad],
            'halfSize': 31,
            'cornerCut': 8,
          },
        },
        'north': 'up',
        'markers': ['race_map_player', 'race_map_rival', 'race_map_checkpoint'],
        'use':
            'Draw the back, then your own roads and the markers kept '
            'inside "mapArea", then the ring over them.',
      },
    ),
    HudPiece(
      id: 'race_boost_meter',
      theme: t,
      frames: [for (var k = 0; k <= 10; k++) _done(boost(k), l)],
      kind: UiKind.variants,
      frameNames: levels,
      about: 'Boost meter filling up, empty to full',
      hud: {
        'segments': 10,
        'animates': ['level'],
        'use': meterUse,
      },
    ),
    HudPiece(
      id: 'race_boost_burn',
      theme: t,
      frames: [for (var k = 0; k <= 10; k++) _done(boost(k, burn: true), l)],
      kind: UiKind.variants,
      frameNames: levels,
      about: 'Boost meter while boosting (hot colours), empty to full',
      hud: {
        'segments': 10,
        'animates': ['level'],
        'use': meterUse,
      },
    ),
    HudPiece(
      id: 'race_boost_ready',
      theme: t,
      frames: [_done(boost(10, flash: true), l), _done(boost(10), l)],
      kind: UiKind.animation,
      durationsMs: const [110, 110],
      about: 'Full boost meter flashing: ready',
      hud: {'use': meterUse},
    ),
    HudPiece(
      id: 'race_popup_money',
      theme: t,
      frames: [
        _done(popup(hudNote(), moneyRamp), l),
        _done(popup(hudCoin('yen'), moneyRamp), l),
        _done(popup(hudCoin('dollar'), moneyRamp), l),
        _done(popup(hudCoin(null), moneyRamp), l),
      ],
      kind: UiKind.variants,
      frameNames: const ['note', 'yen', 'dollar', 'coin'],
      about: 'Money pop-up (a fare, a delivery, a race purse)',
      hud: {
        'slots': [
          {
            'name': 'amount',
            'rect': _rect(24, 2, 56, 17),
            'digits': 'digits_race_gold',
            'align': 'left',
            'example': '+1200',
          },
        ],
        'motion': {'riseDots': 14, 'ms': 1100, 'fadeLastMs': 250},
        'use':
            'Pick the frame for the game\'s money. Gains in '
            'digits_race_gold or _green, losses in digits_race_red; '
            '"motion" is a rise and fade that suits it.',
      },
    ),
    HudPiece(
      id: 'race_popup_rep',
      theme: t,
      frames: [
        _done(popup(hudHeart(), pinkRamp, word: 'REP'), l),
        _done(popup(hudFlag(), l.pop, word: 'REP'), l),
        _done(popup(hudBadge(), blueRamp, word: 'HEAT'), l),
      ],
      kind: UiKind.variants,
      frameNames: const ['community', 'racing', 'police'],
      about: 'Reputation pop-up: community, racing, police heat',
      hud: {
        'slots': [
          {
            'name': 'amount',
            'rect': _rect(24, 2, 38, 17),
            'digits': 'digits_race',
            'align': 'left',
            'example': '+25',
          },
        ],
        'motion': {'riseDots': 14, 'ms': 1100, 'fadeLastMs': 250},
        'use':
            'One frame per reputation. Gains in digits_race_green, '
            'losses in digits_race_red.',
      },
    ),
  ];
}

// --------------------------------------------------------- plain pieces

/// Place colours: top to bottom, then the block's side.
const hudPlaceFill = <List<int>>[
  [0xFFFFFBC8, 0xFFFFD630, 0xFFFF9410, 0xFF8A3000],
  [0xFFFFFFFF, 0xFFD0DCF0, 0xFF8EA6CC, 0xFF2E4070],
  [0xFFFFE0BC, 0xFFF29A54, 0xFFC25E2A, 0xFF5E2008],
  [0xFFF6F2FF, 0xFFC6BEF4, 0xFF8C80D8, 0xFF2C2268],
];

const hudInk = 0xFF14101C;

/// "1st" to "8th": a big block numeral and its ending.
Px placePx(int n) {
  final c = hudPlaceFill[math.min(n, 4) - 1];
  final big = lean(strokeGlyph('$n', 21, 32, 7), 0.22);
  final end = switch (n) {
    1 => 'ST',
    2 => 'ND',
    3 => 'RD',
    _ => 'TH',
  };
  final sheet = Px(big.w + 22, 32)..paste(big, 0, 0);
  for (final (k, ch) in end.split('').indexed) {
    sheet.paste(lean(strokeGlyph(ch, 8, 12, 3), 0.22), big.w - 2 + k * 10, 0);
  }
  final art = blocked(banded(sheet, c.sublist(0, 3)), hudInk, c[3], 3);
  return stickered(art);
}

/// A bang to stand after a word [h] dots high, strokes [t] thick.
Px _bang(int h, int t) {
  final w = t + 2;
  final p = Px(w, h);
  final cut = h - t - (t * 0.6).round();
  fillShape(p, [
    0,
    0,
    w + 0.0,
    0,
    w - 1.2,
    cut + 0.0,
    1.2,
    cut + 0.0,
  ], 0xFFFFFFFF);
  p.box(1, h - t, w - 2, h - 1, 0xFFFFFFFF);
  return p;
}

/// [word] big, in block letters ([h] high in cells [w] wide, strokes
/// [t]), a bang after it if [bang]. [c]: top to bottom, then the side.
Px _shout(
  String word,
  List<int> c, {
  int w = 11,
  int h = 16,
  int t = 3,
  bool bang = false,
  int depth = 2,
  double k = 0.22,
}) {
  var shape = strokeWord(word, w, h, t);
  if (bang) {
    final b = _bang(h, t);
    shape = Px(shape.w + t + b.w, h)
      ..paste(shape, 0, 0)
      ..paste(b, shape.w + t, 0);
  }
  return blocked(banded(lean(shape, k), c.sublist(0, 3)), hudInk, c[3], depth);
}

/// A step of the countdown: pops in small, flashes white, holds.
HudPiece _count(String id, String say, List<int> c) {
  Px art(bool small) {
    if (say == 'GO') {
      return small
          ? _shout('GO', c, w: 14, h: 21, t: 5, bang: true, k: 0.2)
          : _shout('GO', c, w: 28, h: 42, t: 9, bang: true, depth: 4, k: 0.2);
    }
    final g = small ? strokeGlyph(say, 14, 21, 5) : strokeGlyph(say, 28, 42, 9);
    return blocked(
      banded(lean(g, 0.2), c.sublist(0, 3)),
      hudInk,
      c[3],
      small ? 2 : 4,
    );
  }

  final full = art(false);
  final w = say == 'GO' ? 120 : 60, h = 62;
  return HudPiece(
    id: id,
    frames: [
      centred(stickered(art(true), keyline: 0xFFFFFFFF), w, h),
      centred(
        stickered(flashed(full, 0xFFFFFFFF, hudInk), keyline: 0xFFFFFFFF),
        w,
        h,
      ),
      centred(stickered(full, keyline: 0xFFFFFFFF), w, h),
    ],
    kind: UiKind.animation,
    durationsMs: const [60, 70, 870],
    loop: false,
    about: 'Start countdown: "${say == 'GO' ? 'GO!' : say}" pops in and holds',
    hud: {
      'sequence': const [
        'race_countdown_3',
        'race_countdown_2',
        'race_countdown_1',
        'race_countdown_go',
      ],
      'use':
          'Play the four in turn, one a second, in the middle of the '
          'screen; the last frame is the one that holds.',
    },
  );
}

/// The lamps over the grid: [red] red ones lit, or all [green].
Px _lights(int red, bool green) {
  final g = _Plate(
    74,
    24,
    ink: hudInk,
    rim: const [0xFF2C2834, 0xFF4E4A58, 0xFF7C7888, 0xFFA8A4B4],
    face: const [0xFF2A2630, 0xFF201C26, 0xFF18141E],
    k: 0,
  );
  for (var k = 0; k < 3; k++) {
    final on = green || k < red;
    final ramp = !on
        ? const [0xFF0C0A10, 0xFF2A2630, 0xFF3A3642, 0xFF4E4A58]
        : green
        ? const [0xFF0A5A20, 0xFF30C850, 0xFF9CFF90, 0xFFFFFFFF]
        : const [0xFF6A0A10, 0xFFE8282A, 0xFFFF8A78, 0xFFFFFFFF];
    final cx = 15.0 + k * 22, cy = 12.0;
    for (var y = 2; y < 22; y++) {
      for (var x = 0; x < 74; x++) {
        final dx = x + 0.5 - cx, dy = y + 0.5 - cy;
        final r = math.sqrt(dx * dx + dy * dy);
        if (r > 8.6) continue;
        final hx = dx + 2.6, hy = dy + 2.8;
        g.px.set(
          x,
          y,
          r > 7.5
              ? ramp[0]
              : hx * hx + hy * hy < 4.4
              ? ramp[3]
              : r > 5.4 || dx + dy > 5
              ? ramp[1]
              : ramp[2],
        );
      }
    }
  }
  return stickered(g.px);
}

/// The arrow that says "turn round": up, over and back down.
Px hudUTurn(int c) {
  final p = Px(30, 34);
  strokePath(p, [22, 30, 22, 12, 19, 8, 13, 8, 10, 12, 10, 20], 6, c);
  fillShape(p, [1, 18, 19, 18, 10, 31], c);
  return p;
}

Px _wrongWay(bool lit) {
  final red = lit
      ? const [0xFFF03A30, 0xFFD82028, 0xFFB01020]
      : const [0xFF7A1418, 0xFF68101A, 0xFF540A18];
  final g = _Plate(
    142,
    56,
    ink: hudInk,
    rim: const [0xFF9A7A00, 0xFFE0B000, 0xFFFFD630, 0xFFFFFBC8],
    face: red,
    k: 0.2,
  );
  // Warning tape along the top and the bottom.
  for (var y = 2; y < 54; y++) {
    if (y > 6 && y < 49) continue;
    for (var u = 2; u < g.flat - 2; u++) {
      final dark = ((u + (y > 20 ? y - 49 : y)) ~/ 5).isEven;
      g.px.set(
        u + g.off(y),
        y,
        dark ? hudInk : (lit ? 0xFFFFD630 : 0xFFC89A10),
      );
    }
  }
  final words = lit
      ? const [0xFFFFFFFF, 0xFFFFFFFF, 0xFFFFE8D8, 0xFF4A0008]
      : const [0xFFFFF6A0, 0xFFFFD630, 0xFFFFA820, 0xFF300006];
  final arrow = padded(hudUTurn(words[1]), 1)..outline(hudInk);
  g.put(arrow, 6, 10);
  final a = _shout('WRONG', words, depth: 1, k: 0.2);
  final b = _shout('WAY', words, depth: 1, k: 0.2);
  g.px.paste(a, 48, 6);
  g.px.paste(b, 62, 27);
  return stickered(g.px);
}

Px _finish(int step) {
  const w = 174, h = 50;
  final g = _Plate(
    w,
    h,
    ink: hudInk,
    rim: const [0xFF55505F, 0xFF9C98A8, 0xFFE4E2EC, 0xFFFFFFFF],
    face: const [0xFF241C30, 0xFF1C1626, 0xFF14101C],
    k: 0.2,
  );
  // Chequers running along the top and the bottom.
  for (var y = 2; y < h - 2; y++) {
    final top = y < 10, bottom = y >= h - 10;
    if (!top && !bottom) continue;
    for (var u = 2; u < g.flat - 2; u++) {
      final row = (top ? y - 2 : y - (h - 10)) ~/ 4;
      final dark = ((u + (top ? step : -step) * 2 + 800) ~/ 4 + row).isEven;
      g.px.set(u + g.off(y), y, dark ? hudInk : 0xFFFFFFFF);
    }
  }
  final word = _shout(
    'FINISH',
    const [0xFFFFFBC8, 0xFFFFD630, 0xFFFF9410, 0xFFC82878],
    w: 14,
    h: 22,
    t: 4,
    bang: true,
    k: 0.2,
  );
  g.px.paste(word, (w - word.w) ~/ 2 + 1, (h - word.h) ~/ 2 + 1);
  return stickered(g.px, keyline: 0xFFFFFFFF);
}

/// The player's arrow on the map pointing [deg] clockwise from up.
Px hudPlayerMark(double deg) {
  final p = Px(13, 13);
  final a = deg * math.pi / 180, ca = math.cos(a), sa = math.sin(a);
  List<double> turn(List<double> pts) => [
    for (var k = 0; k < pts.length; k += 2) ...[
      6.5 + pts[k] * ca - pts[k + 1] * sa,
      6.5 + pts[k] * sa + pts[k + 1] * ca,
    ],
  ];
  fillShape(p, turn(const [0, -5.6, 4.4, 4.6, 0, 3, -4.4, 4.6]), 0xFFFFC400);
  fillShape(p, turn(const [0, -5.6, 0, 3, -4.4, 4.6]), 0xFFFFE65A);
  return p..outline(hudInk);
}

const hudRivalColours = <String, List<int>>{
  'red': [0xFFFFB0A8, 0xFFE8302A, 0xFF8A0E14],
  'blue': [0xFFB8D4FF, 0xFF2E6CE0, 0xFF16308A],
  'green': [0xFFC8FFB8, 0xFF3CC050, 0xFF14702A],
  'orange': [0xFFFFE0B0, 0xFFFF8A20, 0xFFA84A00],
  'purple': [0xFFE8C8FF, 0xFFA050E0, 0xFF54208A],
  'pink': [0xFFFFD8EA, 0xFFFF6AAE, 0xFFA8285E],
  'teal': [0xFFC8FFF6, 0xFF20B8A8, 0xFF0A645C],
  'white': [0xFFFFFFFF, 0xFFE0E4EC, 0xFF9098A8],
};

Px hudRivalDot(List<int> c) {
  final p = Px(9, 9);
  for (var y = 1; y < 8; y++) {
    for (var x = 1; x < 8; x++) {
      final dx = x - 4, dy = y - 4;
      final d = dx * dx + dy * dy;
      if (d > 10) continue;
      p.set(
        x,
        y,
        d > 5 ? hudInk : (dx + dy < -1 ? c[0] : (dx + dy > 1 ? c[2] : c[1])),
      );
    }
  }
  return p;
}

Px hudCheckpoint(String kind) {
  final p = Px(11, 11);
  if (kind == 'finish') {
    p.box(1, 1, 9, 9, hudInk);
    for (var y = 2; y < 9; y++) {
      for (var x = 2; x < 9; x++) {
        if (((x - 2) ~/ 2 + (y - 2) ~/ 2).isEven) p.set(x, y, 0xFFFFFFFF);
      }
    }
    return p;
  }
  final next = kind == 'next';
  for (var y = 0; y < 11; y++) {
    for (var x = 0; x < 11; x++) {
      final dx = x - 5, dy = y - 5;
      final d = dx * dx + dy * dy;
      if (next) {
        if (d <= 27 && d > 9) p.set(x, y, d > 20 ? hudInk : 0xFFFFE65A);
        if (d <= 2) p.set(x, y, 0xFFFFFFFF);
        if (d > 2 && d <= 5) p.set(x, y, hudInk);
      } else if (d <= 11 && d > 2) {
        p.set(x, y, d > 6 ? hudInk : 0xFFB8C0D0);
      }
    }
  }
  return p;
}

/// Eight shift lights, [lit] of them on ([lit] 9: all flashing "shift").
Px _revLights(int lit) {
  final g = _Plate(
    66,
    11,
    ink: hudInk,
    rim: const [0xFF2C2834, 0xFF4E4A58, 0xFF7C7888, 0xFFA8A4B4],
    face: const [0xFF201C26, 0xFF201C26, 0xFF18141E],
  );
  for (var k = 0; k < 8; k++) {
    final ramp = lit == 9
        ? const [0xFF7AB0FF, 0xFFFFFFFF]
        : k >= lit
        ? const [0xFF0C0A10, 0xFF34303C]
        : k < 3
        ? const [0xFF30C850, 0xFFC8FFB8]
        : k < 6
        ? const [0xFFFFC400, 0xFFFFFBD0]
        : const [0xFFE8282A, 0xFFFFC8C0];
    for (var y = 3; y <= 7; y++) {
      for (var u = 4 + k * 7; u < 9 + k * 7; u++) {
        g.px.set(u + g.off(y), y, y == 3 ? ramp[1] : ramp[0]);
      }
    }
  }
  return stickered(g.px);
}

List<UiPiece> racingPlainPieces() {
  const digitsOnly = '0123456789';
  return [
    raceDigits(
      'digits_race_big',
      h: 22,
      w: 14,
      t: 4,
      style: 'white',
      chars: digitsOnly,
      about: 'Big racing digits (the digital speed)',
    ),
    raceDigits(
      'digits_race_big_gold',
      h: 22,
      w: 14,
      t: 4,
      style: 'gold',
      chars: digitsOnly,
      about: 'Big racing digits, gold (top speed, boosting)',
    ),
    for (final s in raceStyles.keys)
      raceDigits(
        s == 'white' ? 'digits_race' : 'digits_race_$s',
        h: 14,
        w: 9,
        t: 2,
        style: s,
        about: switch (s) {
          'white' => 'Racing digits: laps, timers',
          'gold' => 'Racing digits, gold: money, a new record',
          'green' => 'Racing digits, green: gains, time made up',
          _ => 'Racing digits, red: losses, time lost',
        },
      ),
    raceDigits(
      'digits_race_small',
      h: 9,
      w: 6,
      t: 1,
      style: 'white',
      about: 'Small racing digits: lists of lap times, "/8"',
    ),
    raceDigits(
      'digits_gear',
      h: 10,
      w: 8,
      t: 2,
      style: 'gold',
      chars: 'RN123456',
      about: 'Gear glyphs: R, N, 1 to 6',
    ),
    HudPiece(
      id: 'race_position',
      frames: [for (var n = 1; n <= 8; n++) placePx(n)],
      kind: UiKind.variants,
      frameNames: const [
        '1st',
        '2nd',
        '3rd',
        '4th',
        '5th',
        '6th',
        '7th',
        '8th',
      ],
      about: 'Race position, 1st to 8th: gold, silver, bronze, then violet',
      hud: {
        'slots': [
          {
            'name': 'of',
            'rect': [36, 27, 26, 12],
            'digits': 'digits_race_small',
            'align': 'left',
            'example': '/8',
          },
        ],
        'animates': ['frame'],
        'use':
            'Frame = position - 1. The field\'s size ("/8") can go in the '
            '"of" slot under the ending.',
      },
    ),
    HudPiece(
      id: 'race_rev_lights',
      frames: [for (var k = 0; k <= 9; k++) _revLights(k)],
      kind: UiKind.variants,
      frameNames: const ['0', '1', '2', '3', '4', '5', '6', '7', '8', 'shift'],
      about: 'Shift lights: green, yellow, red, then all flash "shift"',
      hud: {
        'use':
            'Instead of (or over) the tachometer: frame = lights lit, '
            'from about 60% of the redline; blink "shift" at the redline.',
      },
    ),
    HudPiece(
      id: 'race_map_player',
      frames: [for (var k = 0; k < 16; k++) hudPlayerMark(k * 22.5)],
      kind: UiKind.variants,
      frameNames: [for (var k = 0; k < 16; k++) '${(k * 22.5).floor()}'],
      about: 'Mini-map: the player\'s arrow, 16 headings',
      hud: {
        'stepDegrees': 22.5,
        'use':
            'Frame 0 points up, then clockwise: frame = (heading / 22.5)'
            '.round() % 16. A map that turns with the car only needs '
            'frame 0.',
      },
    ),
    HudPiece(
      id: 'race_map_rival',
      frames: [for (final c in hudRivalColours.values) hudRivalDot(c)],
      kind: UiKind.variants,
      frameNames: hudRivalColours.keys.toList(),
      about: 'Mini-map: rival dots, eight colours',
      hud: {'use': 'One colour a rival (match their car\'s paint).'},
    ),
    HudPiece(
      id: 'race_map_checkpoint',
      frames: [
        for (final k in ['next', 'later', 'finish']) hudCheckpoint(k),
      ],
      kind: UiKind.variants,
      frameNames: const ['next', 'later', 'finish'],
      about: 'Mini-map: the next checkpoint, ones after it, the finish',
      hud: {'use': 'Blink "next" about twice a second.'},
    ),
    _count('race_countdown_3', '3', const [
      0xFFFFC8B8,
      0xFFFF5040,
      0xFFD01C20,
      0xFF6A0A14,
    ]),
    _count('race_countdown_2', '2', const [
      0xFFFFE8B0,
      0xFFFF9A2A,
      0xFFE8640A,
      0xFF7A2A00,
    ]),
    _count('race_countdown_1', '1', const [
      0xFFFFFBC8,
      0xFFFFE030,
      0xFFF0A810,
      0xFF8A5200,
    ]),
    _count('race_countdown_go', 'GO', const [
      0xFFE8FFC8,
      0xFF7AEA40,
      0xFF22B040,
      0xFF0A5A20,
    ]),
    HudPiece(
      id: 'race_start_lights',
      frames: [
        _lights(0, false),
        _lights(1, false),
        _lights(2, false),
        _lights(3, false),
        _lights(0, true),
      ],
      kind: UiKind.variants,
      frameNames: const ['off', 'red_1', 'red_2', 'red_3', 'green'],
      about: 'Start lights: three reds come on, then green',
      hud: {
        'use':
            'Another way to start a race than the 3-2-1 (or with it): '
            'a frame a second, "green" is go.',
      },
    ),
    HudPiece(
      id: 'race_boost_pip',
      frames: [
        centred(
          hudBolt(const [
            0xFF18141E,
            0xFF2C2834,
            0xFF2C2834,
            0xFF4E4A58,
          ], hudInk),
          13,
          17,
        ),
        centred(
          hudBolt(const [
            0xFFA86A00,
            0xFFFFC400,
            0xFFFFE65A,
            0xFFFFFBD0,
          ], hudInk),
          13,
          17,
        ),
      ],
      kind: UiKind.variants,
      frameNames: const ['empty', 'full'],
      about: 'A boost charge, spent or ready (for boosts counted, not metered)',
      hud: {'use': 'A row of these when boosts come in whole charges.'},
    ),
    HudPiece(
      id: 'race_wrong_way',
      frames: [_wrongWay(true), _wrongWay(false)],
      kind: UiKind.animation,
      durationsMs: const [260, 260],
      about: '"WRONG WAY" warning, flashing',
      hud: {'use': 'Top middle of the screen while the car faces back.'},
    ),
    HudPiece(
      id: 'race_final_lap',
      frames: [
        stickered(
          _shout('FINAL LAP', const [
            0xFFFFFBC8,
            0xFFFFD630,
            0xFFFF9410,
            0xFFB01020,
          ]),
          keyline: 0xFFFFFFFF,
        ),
        stickered(
          _shout('FINAL LAP', const [
            0xFFFFFFFF,
            0xFFFFFFFF,
            0xFFFFE8D8,
            0xFFB01020,
          ]),
          keyline: 0xFFFFFFFF,
        ),
      ],
      kind: UiKind.animation,
      durationsMs: const [160, 160],
      about: '"FINAL LAP" flashing as the last lap starts',
      hud: {'use': 'Show for about two seconds crossing the line.'},
    ),
    HudPiece(
      id: 'race_finish_banner',
      frames: [for (var k = 0; k < 4; k++) _finish(k)],
      kind: UiKind.animation,
      durationsMs: const [90, 90, 90, 90],
      about: '"FINISH!" banner, its chequers running',
      hud: {'use': 'Middle of the screen as the player crosses the line.'},
    ),
  ];
}

/// Every racing HUD piece: the themed ones in each of [racingThemes],
/// the others once.
List<UiPiece> racingHudPieces() => [
  for (final t in racingThemes) ...[
    ...racingThemedPieces(t),
    ...racingMoreThemedPieces(t),
  ],
  ...racingPlainPieces(),
];

/// Where [fillHudSlot] finds digit sets (racing_styles.dart sets it to
/// every style's).
List<UiPiece> Function()? hudDigitSets;

/// [text] drawn into slot [slot] of [piece], which sits at ([x], [y]) of
/// [dst], in the slot's own digit set or [digits].
void fillHudSlot(
  Px dst,
  HudPiece piece,
  String slot,
  String text, {
  int x = 0,
  int y = 0,
  String? digits,
}) {
  final s = (piece.hud['slots']! as List)
      .cast<Map<String, Object?>>()
      .firstWhere((s) => s['name'] == slot);
  final id = digits ?? s['digits']! as String;
  final set = (hudDigitSets ?? racingPlainPieces)().firstWhere(
    (p) => p.id == id,
  );
  final tx = hudText(set, text);
  final r = (s['rect']! as List).cast<int>();
  final dx = switch (s['align']) {
    'right' => r[2] - tx.w,
    'center' => (r[2] - tx.w) ~/ 2,
    _ => 0,
  };
  dst.paste(tx, x + r[0] + dx, y + r[1] + (r[3] - tx.h) ~/ 2);
}

// ---------------------------------------------------- the further kinds
//
// What the other styles also have: the running order, numbers with a
// name, bars for the race and the car, objectives, more kinds of map.

String _hex(int c) =>
    '#${(c & 0xFFFFFFFF).toRadixString(16).padLeft(8, '0').toUpperCase()}';

/// A map's back or ring, [w] by [h]: an oval, or a box with cut corners.
Px _mapShape(HudLook l, int w, int h, bool oval, bool ring) {
  final p = Px(w, h);
  final cx = w / 2, cy = h / 2, a = w / 2 - 0.4, b = h / 2 - 0.4;
  final back = (0xB8 << 24) | (l.face[2] & 0xFFFFFF);
  final grid = (0xB8 << 24) | (mixColour(l.face[2], l.text, 0.14) & 0xFFFFFF);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final dx = x + 0.5 - cx, dy = y + 0.5 - cy;
      // How far inside the edge.
      double d;
      if (oval) {
        final f = math.sqrt(dx * dx / (a * a) + dy * dy / (b * b));
        final gx = dx / (a * a), gy = dy / (b * b);
        final g = math.sqrt(gx * gx + gy * gy);
        d = g < 1e-9 ? b : (1 - f) * f / g;
      } else {
        final ax = dx.abs(), ay = dy.abs();
        d = math.min(math.min(a - ax, b - ay), (a + b - 9 - ax - ay) / 1.4142);
      }
      if (d < 0) continue;
      if (!ring) {
        if (d < 4) continue;
        final line = oval ? ((d - b * 0.5).abs() < 0.55) : false;
        p.set(x, y, line ? grid : back);
        continue;
      }
      if (d >= 5) continue;
      var n =
          -(dx / a + dy / b) /
          (math.sqrt(dx * dx / (a * a) + dy * dy / (b * b)) * 1.4142 + 1e-9);
      if (d >= 3) n = -n * 0.7;
      p.set(
        x,
        y,
        d < 1 || d >= 4
            ? l.ink
            : n > 0.55
            ? l.rim[3]
            : n > 0.05
            ? l.rim[2]
            : n > -0.5
            ? l.rim[1]
            : l.rim[0],
      );
    }
  }
  return p;
}

/// The pieces of the further kinds, in theme [t]'s colours.
List<UiPiece> racingMoreThemedPieces(UiTheme t) {
  final l = HudLook(t);
  final dim = 0xFF000000 | mixColour(l.text, l.face[1], 0.3);
  const green = [0xFF0A5A20, 0xFF22A04A, 0xFF6EE070, 0xFFDAFFCA];
  const violet = [0xFF4A1A8A, 0xFF8A3AE0, 0xFFC08AFF, 0xFFEAD8FF];
  const yellow = [0xFF8A5A0A, 0xFFE0A020, 0xFFFFD84A, 0xFFFFF6C8];

  // Leaning segments in a groove: [lit] of [n] lit in [ramp].
  void segs(
    _Plate g,
    int u0,
    int n,
    int sw,
    int lit,
    List<int> ramp, {
    int y0 = 3,
    int y1 = 11,
  }) {
    for (var k = 0; k < n; k++) {
      for (var y = y0; y <= y1; y++) {
        for (var u = u0 + k * (sw + 1); u < u0 + k * (sw + 1) + sw; u++) {
          final c = k >= lit
              ? (y == y0 ? l.ink : l.groove)
              : y == y0
              ? ramp[3]
              : y < (y0 + y1 + 1) / 2
              ? ramp[2]
              : ramp[1];
          g.px.set(u + g.off(y), y, c);
        }
      }
    }
  }

  Px row(List<int> tab) => _tag(l, 124, 15, tab: 18, tabRamp: tab).px;

  const statNames = ['PROGRESS', 'DISTANCE', 'TIME LEFT', 'DRIFT', 'DRIFT'];
  const statEnds = ['%', 'KM', '', '', 'M'];
  Px stat(int k) {
    final g = _tag(l, 168, 21, tab: 56, tabRamp: k >= 3 ? l.cool : l.pop);
    g.onTab(textPx(statNames[k], 'small', l.ink));
    if (statEnds[k].isNotEmpty) {
      final tx = textPx(statEnds[k], 'small', dim);
      g.put(tx, 158 - tx.w, 11);
    }
    return g.px;
  }

  Px meter(String name, int lit, List<int> ramp) {
    final g = _tag(l, 96, 15, tab: 30);
    g.onTab(textPx(name, 'small', l.ink));
    segs(g, 33, 8, 6, lit, ramp);
    return g.px;
  }

  Px progress(int lit) {
    final g = _tag(l, 128, 11);
    segs(g, 4, 20, 5, lit, l.pop, y1: 7);
    return g.px;
  }

  Px sector(List<int>? ramp) {
    final g = _tag(l, 30, 9);
    segs(g, 3, 1, 22, ramp == null ? 0 : 1, ramp ?? l.pop, y1: 5);
    return g.px;
  }

  Px objective(bool done) {
    final g = _tag(l, 156, 15, tab: 15, tabRamp: done ? green : t.grey);
    final box = Px(9, 9);
    box.box(0, 0, 8, 8, l.ink);
    box.box(1, 1, 7, 7, done ? green[2] : l.face[0]);
    if (done) {
      for (final (x, y) in [
        (2, 4),
        (3, 5),
        (4, 6),
        (5, 5),
        (6, 4),
        (6, 3),
        (7, 2),
      ]) {
        box.set(x, y, l.ink);
        box.set(x, y - 1, l.ink);
      }
    }
    g.onTab(box);
    return g.px;
  }

  Px line() {
    final g = _tag(l, 164, 11);
    for (var u = 5; u < 152; u++) {
      g.px.set(u + g.off(5), 5, l.groove);
      g.px.set(u + g.off(5), 4, l.ink);
    }
    // The finish, chequered.
    for (var y = 3; y <= 7; y++) {
      for (var u = 152; u < 158; u++) {
        g.px.set(u + g.off(y), y, (u + y).isEven ? 0xFFFFFFFF : l.ink);
      }
    }
    return g.px;
  }

  final levels8 = [for (var k = 0; k <= 8; k++) '$k'];
  HudPiece bar(String kind, String name, String alarm, String about) =>
      HudPiece(
        id: 'race_$kind',
        theme: t,
        frames: [
          for (var k = 0; k <= 8; k++) _done(meter(name, k, l.cool), l),
          for (var k = 0; k <= 8; k++) _done(meter(name, k, hudHot), l),
        ],
        kind: UiKind.variants,
        frameNames: [...levels8, for (final n in levels8) '${alarm}_$n'],
        about: about,
        hud: {
          'kind': kind,
          'segments': 8,
          'animates': ['level'],
          'use':
              'Frame n is n eighths full: show frame (value * 8).round(), '
              'or "${alarm}_n" in the alarm colours.',
        },
      );
  final markers = ['race_map_player', 'race_map_rival', 'race_map_checkpoint'];
  return [
    HudPiece(
      id: 'race_leaderboard_row',
      theme: t,
      frames: [
        _done(row(t.grey), l),
        _done(row(l.pop), l),
        _done(row(l.cool), l),
      ],
      kind: UiKind.variants,
      frameNames: const ['normal', 'player', 'leader'],
      about: 'One row of the running order: place, name, gap',
      hud: {
        'kind': 'leaderboard_row',
        'slots': [
          {
            'name': 'place',
            'rect': _rect(4, 1, 14, 12),
            'digits': 'digits_race_small',
            'align': 'center',
            'example': '3',
          },
          {
            'name': 'name',
            'rect': _rect(22, 4, 52, 7),
            'font': 'small',
            'colour': _hex(l.text),
            'align': 'left',
            'example': 'KEIKA',
          },
          {
            'name': 'gap',
            'rect': _rect(74, 1, 42, 12),
            'digits': 'digits_race_small',
            'align': 'right',
            'example': '+2.80',
          },
        ],
        'rowStep': 15,
        'use':
            'Stack rows "rowStep" dots apart. The name is written with '
            'the pixel font named in "font" (font_kit), in "colour".',
      },
    ),
    HudPiece(
      id: 'race_stat',
      theme: t,
      frames: [for (var k = 0; k < 5; k++) _done(stat(k), l)],
      kind: UiKind.variants,
      frameNames: const [
        'progress',
        'distance',
        'time_left',
        'drift',
        'drift_distance',
      ],
      about:
          'A number with its name: progress, distance, time left, drift '
          'score, drift distance',
      hud: {
        'kind': 'stat',
        'slots': [
          {
            'name': 'value',
            'rect': _rect(60, 2, 80, 17),
            'digits': 'digits_race',
            'align': 'right',
            'example': '61',
          },
        ],
        'animates': ['value'],
      },
    ),
    HudPiece(
      id: 'race_progress',
      theme: t,
      frames: [for (var k = 0; k <= 20; k++) _done(progress(k), l)],
      kind: UiKind.variants,
      frameNames: [for (var k = 0; k <= 20; k++) '$k'],
      about: 'How far through the race, empty to full',
      hud: {
        'kind': 'progress',
        'segments': 20,
        'animates': ['level'],
        'use': 'Frame n is n twentieths: show frame (progress * 20).round().',
      },
    ),
    bar('fuel', 'FUEL', 'low', 'Fuel; the "low" frames when nearly out'),
    bar('temp', 'TEMP', 'hot', 'Engine temperature; "hot" when too high'),
    bar('damage', 'DMG', 'bad', 'Car damage; "bad" when nearly wrecked'),
    HudPiece(
      id: 'race_sector',
      theme: t,
      frames: [
        _done(sector(null), l),
        _done(sector(green), l),
        _done(sector(violet), l),
        _done(sector(yellow), l),
      ],
      kind: UiKind.variants,
      frameNames: const ['none', 'faster', 'best', 'slower'],
      about: 'A sector\'s mark: not yet, faster, the best of all, slower',
      hud: {'kind': 'sector', 'use': 'One a sector, side by side.'},
    ),
    HudPiece(
      id: 'race_objective',
      theme: t,
      frames: [_done(objective(false), l), _done(objective(true), l)],
      kind: UiKind.variants,
      frameNames: const ['todo', 'done'],
      about: 'One line of the objectives: to do, done',
      hud: {
        'kind': 'objective',
        'slots': [
          {
            'name': 'text',
            'rect': _rect(19, 4, 128, 7),
            'font': 'small',
            'colour': _hex(l.text),
            'align': 'left',
            'example': 'FINISH TOP 3',
          },
        ],
        'rowStep': 15,
      },
    ),
    HudPiece(
      id: 'race_map_tilted',
      theme: t,
      frames: [
        _done(_mapShape(l, 104, 56, true, false), l),
        _done(_mapShape(l, 104, 56, true, true), l),
      ],
      kind: UiKind.variants,
      frameNames: const ['back', 'ring'],
      about: 'A tilted map that turns with the car: back and ring',
      hud: {
        'kind': 'map_tilted',
        'view': 'tilted',
        'tiltDegrees': 60,
        'turnsWithCar': true,
        'mapArea': {
          'shape': 'ellipse',
          'centre': [52 + hudPad, 28 + hudPad],
          'radii': [47, 23],
        },
        'markers': markers,
        'use':
            'Draw the back, then the road ahead squashed to "radii" and '
            'turned so the car points up, the markers, then the ring.',
      },
    ),
    HudPiece(
      id: 'race_map_outline',
      theme: t,
      frames: [
        _done(_mapShape(l, 96, 72, false, false), l),
        _done(_mapShape(l, 96, 72, false, true), l),
      ],
      kind: UiKind.variants,
      frameNames: const ['back', 'ring'],
      about: 'The whole course as an outline: back and ring',
      hud: {
        'kind': 'map_outline',
        'view': 'outline',
        'mapArea': {
          'shape': 'box',
          'centre': [48 + hudPad, 36 + hudPad],
          'radii': [42, 30],
        },
        'outline': {
          'lineWidth': 2,
          'colour': _hex(l.text),
          'casingWidth': 4,
          'casingColour': _hex(l.ink),
        },
        'markers': markers,
        'use':
            'Draw the back, the course as one line (see "outline") '
            'fitted inside "mapArea", the markers on it, then the ring.',
      },
    ),
    HudPiece(
      id: 'race_map_line',
      theme: t,
      frames: [_done(line(), l)],
      about: 'The course as a line: everyone by how far round they are',
      hud: {
        'kind': 'map_line',
        'line': {
          'from': [6 + hudPad, 5 + hudPad],
          'to': [152 + hudPad, 5 + hudPad],
        },
        'markers': markers,
        'use':
            'Put each marker at its share of the race between "from" '
            'and "to".',
      },
    ),
    // On a phone.
    ...touchRetroPieces(t),
  ];
}
