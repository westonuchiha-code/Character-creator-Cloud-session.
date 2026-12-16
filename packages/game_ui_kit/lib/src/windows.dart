// Windows and panels (9-slice), portrait frames, turn-order slots, HP /
// MP / time bars, and the loading and "press" animations.
import 'dart:math' as math;

import 'buttons.dart';
import 'draw.dart';
import 'piece.dart';
import 'prompts.dart' show faceButton, faceColours;
import 'theme.dart';

/// The rings of a window's edge, outside in, for theme [t]: each ring's
/// colour for the top/left side and for the bottom/right side.
List<(int, int)> _rings(UiTheme t) => switch (t.id) {
  // Thin and modern: one pale line.
  'clean' => [
    (t.ink, t.ink),
    (t.frame[2], t.frame[1]),
    (t.panelLine, t.panelLine),
  ],
  // A thick carved wood frame.
  'parchment' => [
    (t.ink, t.ink),
    (t.frame[3], t.frame[1]),
    (t.frame[2], t.frame[0]),
    (t.frame[1], t.frame[0]),
    (t.ink, t.ink),
    (t.panelLine, t.panelLine),
  ],
  // A hot rim, a dark gap and a glowing inner line.
  'neon' => [
    (t.ink, t.ink),
    (t.frame[3], t.frame[2]),
    (t.frame[1], t.frame[0]),
    (t.ink, t.ink),
    (t.panelLine, t.panelLine),
  ],
  'candy' => [
    (t.ink, t.ink),
    (t.frame[3], t.frame[1]),
    (t.frame[2], t.frame[1]),
    (t.frame[1], t.frame[0]),
    (t.panelLine, t.panelLine),
  ],
  'iron' => [
    (t.ink, t.ink),
    (t.frame[3], t.frame[1]),
    (t.frame[2], t.frame[0]),
    (t.ink, t.ink),
    (t.panelLine, t.panelLine),
  ],
  // The classic silver bevel.
  _ => [
    (t.ink, t.ink),
    (t.frame[3], t.frame[1]),
    (t.frame[2], t.frame[0]),
    (t.panelLine, t.panelLine),
  ],
};

int _cut(UiTheme t) => switch (t.id) {
  'candy' => 4,
  'clean' => 1,
  'parchment' => 2,
  _ => 2,
};

/// A window of [w] x [h]: the theme's rings, the panel inside shading top
/// to bottom ([fill] false leaves the middle clear).
Px windowPx(
  UiTheme t,
  int w,
  int h, {
  bool fill = true,
  List<(int, int)>? rings,
}) {
  final rs = rings ?? _rings(t);
  final cut = _cut(t);
  final out = Px(w, h);
  bool inShape(int x, int y, int inset) {
    if (x < inset || y < inset || x >= w - inset || y >= h - inset) {
      return false;
    }
    final c = math.max(0, cut - inset);
    final cx = x < inset + c
        ? inset + c - x
        : (x > w - 1 - inset - c ? x - (w - 1 - inset - c) : 0);
    final cy = y < inset + c
        ? inset + c - y
        : (y > h - 1 - inset - c ? y - (h - 1 - inset - c) : 0);
    return cx + cy <= c;
  }

  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      if (!inShape(x, y, 0)) continue;
      var ring = 0;
      for (var k = 0; k < rs.length; k++) {
        if (inShape(x, y, k + 1)) ring = k + 1;
      }
      if (ring < rs.length) {
        final (lit, dark) = rs[ring];
        // Lit on the top and left, dark on the bottom and right.
        final fromBottom = h - 1 - y, fromRight = w - 1 - x;
        final low = math.min(fromBottom, fromRight) < math.min(y, x);
        out.set(x, y, low ? dark : lit);
      } else if (fill) {
        final inner = h - 2 * rs.length;
        final t0 = (y - rs.length) / math.max(1, inner - 1);
        out.set(
          x,
          y,
          t0 < 0.34 ? t.panel[0] : (t0 < 0.67 ? t.panel[1] : t.panel[2]),
        );
      }
    }
  }
  // Rivets on iron; knots on wood.
  if (t.id == 'iron' || t.id == 'parchment') {
    const o = 2;
    for (final (x, y) in [
      (o, o),
      (w - 1 - o, o),
      (o, h - 1 - o),
      (w - 1 - o, h - 1 - o),
    ]) {
      out.set(x, y, t.id == 'iron' ? t.frame[3] : t.accent[1]);
      out.set(x + 1, y + 1, t.id == 'iron' ? t.ink : t.accent[0]);
    }
  }
  return out;
}

int _edge(UiTheme t) => _rings(t).length;

List<UiPiece> windowPieces(UiTheme t) {
  final e = _edge(t);
  final n = e * 2 + 8;
  final s = e + 3;
  final slice = (left: s, top: s, right: s, bottom: s);

  // A sunk panel inside a window (lists, stats).
  final inset = bevel(
    boxMask(12, 12, cut: 1),
    ink: t.ink,
    light: t.frame[2],
    dark: t.frame[0],
    top: scaleColour(t.panel[2], 0.8),
    bottom: scaleColour(t.panel[2], 0.8),
    sunk: true,
  );

  // A title plate.
  final title = windowPx(
    t,
    16,
    12,
    rings: [(t.ink, t.ink), (t.accent[3], t.accent[1])],
  );
  for (var y = 2; y < 10; y++) {
    for (var x = 2; x < 14; x++) {
      if (title.get(x, y) != 0 && y >= 2 && y <= 9) {
        title.set(
          x,
          y,
          y < 5 ? t.accent[2] : (y < 8 ? t.accent[1] : t.accent[0]),
        );
      }
    }
  }
  // The speech tail that hangs under a dialog window's bottom edge.
  final rs = _rings(t);
  final tail = Px(10, 8);
  for (var y = 0; y < 8; y++) {
    final xl = (1 + y * 0.45).round(), xr = 8 - y;
    if (xr < xl) {
      tail.set(xl, y, t.ink);
      continue;
    }
    for (var x = xl - 1; x <= xr + 1; x++) {
      final edge = x < xl || x > xr || y == 7;
      final rim = !edge && (x == xl || x == xr) && y > 0;
      tail.set(
        x,
        y,
        edge ? t.ink : (rim ? (x == xl ? rs[1].$1 : rs[1].$2) : t.panel[2]),
      );
    }
  }

  // Portrait frame: a thicker frame round a clear middle, gems at the
  // corners.
  final pf = windowPx(t, 24, 24, fill: false);
  for (final (x, y) in [(1, 1), (20, 1), (1, 20), (20, 20)]) {
    pf.stamp(
      const ['.oo.', 'o12o', 'o21o', '.oo.'],
      {'o': t.ink, '1': t.accent[3], '2': t.accent[1]},
      x,
      y,
    );
  }

  // Turn-order slots: a small frame (clear middle) per side.
  Px slot(List<int> ramp) {
    final p = windowPx(
      t,
      16,
      16,
      fill: false,
      rings: [
        (t.ink, t.ink),
        (ramp[3], ramp[1]),
        (ramp[2], ramp[0]),
        (t.ink, t.ink),
      ],
    );
    return p;
  }

  return [
    UiPiece(
      id: 'window',
      group: 'Windows',
      theme: t,
      frames: [windowPx(t, n, n)],
      kind: UiKind.nineSlice,
      slice: slice,
      demoSize: (96, 48),
      about: 'Window / panel (9-slice)',
    ),
    UiPiece(
      id: 'window_frame',
      group: 'Windows',
      theme: t,
      frames: [windowPx(t, n, n, fill: false)],
      kind: UiKind.nineSlice,
      slice: slice,
      demoSize: (96, 48),
      about: 'Window border only, clear inside (9-slice)',
    ),
    UiPiece(
      id: 'panel_inset',
      group: 'Windows',
      theme: t,
      frames: [inset],
      kind: UiKind.nineSlice,
      slice: (left: 3, top: 3, right: 3, bottom: 3),
      demoSize: (64, 24),
      about: 'Sunk panel inside a window, for lists and stats (9-slice)',
    ),
    UiPiece(
      id: 'title_plate',
      group: 'Windows',
      theme: t,
      frames: [title],
      kind: UiKind.nineSlice,
      slice: (left: 4, top: 4, right: 4, bottom: 4),
      demoSize: (56, 12),
      about: 'Title plate or name tag (9-slice)',
    ),
    UiPiece(
      id: 'dialog_tail',
      group: 'Windows',
      theme: t,
      frames: [tail],
      pivot: (4, 7),
      about: 'Speech tail: put its top row over a window\'s bottom edge',
    ),
    UiPiece(
      id: 'portrait_frame',
      group: 'Windows',
      theme: t,
      frames: [pf],
      kind: UiKind.nineSlice,
      slice: (left: 6, top: 6, right: 6, bottom: 6),
      demoSize: (40, 40),
      about: 'Portrait frame, clear middle (9-slice)',
    ),
    UiPiece(
      id: 'turn_slot',
      group: 'Windows',
      theme: t,
      frames: [
        slot(t.frame),
        slot(t.accent),
        slot(const [0xFF6A0E14, 0xFFC0242E, 0xFFF0545E, 0xFFFFB0B4]),
      ],
      kind: UiKind.variants,
      frameNames: const ['ally', 'current', 'enemy'],
      about: 'Turn-order slot for a face: ally, the one acting now, enemy',
    ),
  ];
}

// ---------------------------------------------------------------- bars

/// Bar fill colours, highlight to dark.
const barFills = <String, List<int>>{
  'hp': [0xFFDCFFD4, 0xFF8CF08C, 0xFF3CC85A, 0xFF1E8A3A],
  'hp_low': [0xFFFFD8CC, 0xFFFF8A6A, 0xFFE83A2A, 0xFF9A1A14],
  'mp': [0xFFD8F0FF, 0xFF7ACCFF, 0xFF2E8CF0, 0xFF1A4CA8],
  'time': [0xFFFFF8C8, 0xFFFFE060, 0xFFF0B020, 0xFFA86A0A],
  'exp': [0xFFF4DAFF, 0xFFCC8AF8, 0xFF9A4ADC, 0xFF5C2496],
};

Px barFill(List<int> c) {
  final p = Px(6, 4);
  for (var x = 0; x < 6; x++) {
    p.set(x, 0, c[0]);
    p.set(x, 1, c[1]);
    p.set(x, 2, c[2]);
    p.set(x, 3, c[3]);
  }
  // The leading edge is brighter.
  p.set(5, 1, c[0]);
  p.set(5, 2, c[1]);
  return p;
}

/// The bar's frame: an outline, a rim, a dark track (the fill goes at
/// 2, 2, four dots high).
Px barFrame(UiTheme t, int w) {
  final p = Px(w, 8);
  for (var y = 0; y < 8; y++) {
    for (var x = 0; x < w; x++) {
      final corner = (x == 0 || x == w - 1) && (y == 0 || y == 7);
      if (corner) continue;
      final edge = x == 0 || y == 0 || x == w - 1 || y == 7;
      final rim = x == 1 || y == 1 || x == w - 2 || y == 6;
      p.set(
        x,
        y,
        edge
            ? t.ink
            : rim
            ? (y == 1 || x == 1 ? t.frame[3] : t.frame[1])
            : (y == 2 ? 0xFF0C0C10 : 0xFF1C1E24),
      );
    }
  }
  return p;
}

List<UiPiece> barPieces(UiTheme t) => [
  UiPiece(
    id: 'bar_frame',
    group: 'Bars',
    theme: t,
    frames: [barFrame(t, 12)],
    kind: UiKind.nineSlice,
    slice: (left: 3, top: 3, right: 3, bottom: 3),
    demoSize: (80, 8),
    about: 'Bar frame (9-slice); the fill goes 2 dots in, 4 high',
  ),
];

/// The bar fills (their own colours, every theme).
UiPiece barFillPiece() => UiPiece(
  id: 'bar_fill',
  group: 'Bars',
  frames: [for (final c in barFills.values) barFill(c)],
  kind: UiKind.nineSlice,
  frameNames: barFills.keys.toList(),
  slice: (left: 0, top: 0, right: 1, bottom: 0),
  demoSize: (40, 4),
  about: 'Bar fills: HP, low HP, MP, time, EXP (stretch across)',
);

// ---------------------------------------------------------- animations

List<UiPiece> animationPieces(UiTheme t) {
  // Eight dots round a ring; the bright one goes round with a tail.
  final spinner = <Px>[];
  for (var f = 0; f < 8; f++) {
    final p = Px(16, 16);
    for (var k = 0; k < 8; k++) {
      final a = k / 8 * 2 * math.pi - math.pi / 2;
      final cx = 7.5 + math.cos(a) * 5.4, cy = 7.5 + math.sin(a) * 5.4;
      final age = (f - k) % 8;
      final c = age == 0
          ? t.accent[3]
          : age == 1
          ? t.accent[2]
          : age == 2
          ? t.accent[1]
          : t.grey[1];
      final r = age == 0 ? 1.7 : (age < 3 ? 1.4 : 1.1);
      for (var y = 0; y < 16; y++) {
        for (var x = 0; x < 16; x++) {
          if (inDisc(x, y, cx, cy, r)) p.set(x, y, c);
        }
      }
    }
    spinner.add(p..outline(t.ink));
  }

  // A ring arrow going round.
  final arrow = <Px>[];
  for (var f = 0; f < 8; f++) {
    final p = Px(18, 18);
    final start = f / 8 * 2 * math.pi;
    const span = 1.45 * math.pi;
    for (var y = 0; y < 18; y++) {
      for (var x = 0; x < 18; x++) {
        final dx = x - 8.5, dy = y - 8.5;
        final r = math.sqrt(dx * dx + dy * dy);
        final a = (math.atan2(dy, dx) - start) % (2 * math.pi);
        final inBody = a <= span && r >= 4.6 && r <= 7.0;
        final into = a - span;
        final inHead =
            into > 0 &&
            into < 0.62 &&
            (r - 5.8).abs() <= 3.2 * (1 - into / 0.62);
        if (!inBody && !inHead) continue;
        // The tail fades; lit above, darker below.
        final c = a < span * 0.3
            ? t.accent[0]
            : (dy < 0 ? (r > 5.8 ? t.accent[3] : t.accent[2]) : t.accent[1]);
        p.set(x, y, c);
      }
    }
    arrow.add(p..outline(t.ink));
  }

  return [
    UiPiece(
      id: 'loading_spinner',
      group: 'Animations',
      theme: t,
      frames: spinner,
      kind: UiKind.animation,
      durationsMs: List.filled(8, 80),
      about: 'Loading: dots going round',
    ),
    UiPiece(
      id: 'loading_arrow',
      group: 'Animations',
      theme: t,
      frames: arrow,
      kind: UiKind.animation,
      durationsMs: List.filled(8, 70),
      about: 'Loading: a ring arrow going round',
    ),
  ];
}

/// "Press a button": a blank face button pressed in turn, with a ring
/// going out from it.
UiPiece pressBlinkPiece() {
  final c = faceColours['amber']!;
  final frames = <Px>[];
  const steps = [
    (false, 0),
    (false, 0),
    (true, 1),
    (false, 2),
    (false, 3),
    (false, 4),
  ];
  for (final (down, ring) in steps) {
    final p = Px(28, 28);
    if (ring > 0) {
      final r = 8.0 + ring * 1.6;
      final col = mixColour(0xFFFFFFFF, c, ring / 5);
      for (var y = 0; y < 28; y++) {
        for (var x = 0; x < 28; x++) {
          final dx = x - 13.5, dy = y - 13.5;
          final d = math.sqrt(dx * dx + dy * dy);
          if ((d - r).abs() <= 0.7) {
            p.set(x, y, (((5 - ring) * 50 + 30) << 24) | (col & 0xFFFFFF));
          }
        }
      }
    }
    p.paste(faceButton(c, null, pressed: down), 6, 6);
    frames.add(p);
  }
  return UiPiece(
    id: 'press_blink',
    group: 'Animations',
    frames: frames,
    kind: UiKind.animation,
    durationsMs: const [300, 200, 120, 80, 80, 80],
    about: '"Press a button" prompt: pressed, with a ring going out',
  );
}
