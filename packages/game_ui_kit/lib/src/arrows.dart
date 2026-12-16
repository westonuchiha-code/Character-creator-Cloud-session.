// Arrows, pointing-hand cursors and selection marks.
import 'piece.dart';
import 'theme.dart';

/// A shape's mask (any colour) turned into a lit, outlined piece: the top
/// edge catches the light, the bottom edge is dark, the upper half is
/// lighter than the lower; [ramp] runs dark to highlight.
Px shade(Px mask, List<int> ramp, int ink, {int pad = 1}) {
  final out = Px(mask.w + pad * 2, mask.h + pad * 2);
  var top = mask.h, bottom = 0;
  for (var y = 0; y < mask.h; y++) {
    for (var x = 0; x < mask.w; x++) {
      if (!mask.solid(x, y)) continue;
      if (y < top) top = y;
      if (y > bottom) bottom = y;
    }
  }
  final mid = (top + bottom) / 2;
  for (var y = 0; y < mask.h; y++) {
    for (var x = 0; x < mask.w; x++) {
      if (!mask.solid(x, y)) continue;
      final int c;
      if (!mask.solid(x, y - 1)) {
        c = ramp[3];
      } else if (!mask.solid(x, y + 1)) {
        c = ramp[0];
      } else if (!mask.solid(x - 1, y)) {
        c = ramp[2];
      } else {
        c = y < mid ? ramp[2] : ramp[1];
      }
      out.set(x + pad, y + pad, c);
    }
  }
  return out..outline(ink);
}

const _on = 0xFFFFFFFF;

Px _mask(int w, int h, bool Function(int x, int y) f) {
  final m = Px(w, h);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      if (f(x, y)) m.set(x, y, _on);
    }
  }
  return m;
}

/// Right-pointing masks.
Px triangleMask() => _mask(7, 11, (x, y) => (y - 5).abs() <= 6 - x - 1);
Px chevronMask() => _mask(8, 11, (x, y) {
  final d = x - (5 - (y - 5).abs());
  return d >= 0 && d <= 2;
});
Px doubleChevronMask() {
  final m = Px(12, 11);
  m.paste(chevronMask(), 0, 0);
  m.paste(chevronMask(), 4, 0);
  return m;
}

Px blockArrowMask() => _mask(
  11,
  11,
  (x, y) => x <= 4 ? (y >= 3 && y <= 7) : (y - 5).abs() <= 10 - x,
);
Px smallTriangleMask() => _mask(4, 7, (x, y) => (y - 3).abs() <= 3 - x);

/// Turns of a right-pointing mask: right, down, left, up.
List<Px> _fourWays(Px right) {
  final down = right.turned();
  final left = down.turned();
  return [right, down, left, left.turned()];
}

const directionNames = ['right', 'down', 'left', 'up'];

UiPiece _directions(
  String id,
  Px rightMask,
  UiTheme t,
  String about, {
  List<int>? ramp,
}) {
  final masks = _fourWays(rightMask);
  // Every direction in the same square so they share a frame size.
  final n = (rightMask.w > rightMask.h ? rightMask.w : rightMask.h) + 2;
  final frames = <Px>[];
  for (final m in masks) {
    final f = Px(n, n);
    f.paste(
      shade(m, ramp ?? t.accent, t.ink),
      (n - m.w - 2) ~/ 2,
      (n - m.h - 2) ~/ 2,
    );
    frames.add(f);
  }
  return UiPiece(
    id: id,
    group: 'Arrows',
    theme: t,
    frames: frames,
    kind: UiKind.variants,
    frameNames: directionNames,
    about: about,
  );
}

/// [frame] moved through [offsets] (dx, dy) as an animation.
List<Px> bob(
  Px frame,
  int w,
  int h,
  List<(int, int)> offsets, {
  int x = 0,
  int y = 0,
}) => [for (final (dx, dy) in offsets) Px(w, h)..paste(frame, x + dx, y + dy)];

List<UiPiece> arrowPieces(UiTheme t) {
  final a = t.accent;
  final down = shade(smallTriangleMask().turned(), a, t.ink);
  final target = shade(
    _mask(13, 9, (x, y) => (x - 6).abs() <= 6 - (y * 6 ~/ 8)),
    a,
    t.ink,
  );
  final diamond = shade(
    _mask(7, 7, (x, y) => (x - 3).abs() + (y - 3).abs() <= 3),
    a,
    t.ink,
  );
  return [
    _directions(
      'arrow_triangle',
      triangleMask(),
      t,
      'Solid pointer, four ways',
    ),
    _directions('arrow_chevron', chevronMask(), t, 'Chevron, four ways'),
    _directions(
      'arrow_double',
      doubleChevronMask(),
      t,
      'Double chevron (fast / skip), four ways',
    ),
    _directions(
      'arrow_direction',
      blockArrowMask(),
      t,
      'Direction arrow, four ways',
    ),
    _directions(
      'arrow_scroll',
      smallTriangleMask(),
      t,
      'Small scroll arrow, four ways',
      ramp: t.frame,
    ),
    UiPiece(
      id: 'arrow_next',
      group: 'Arrows',
      theme: t,
      frames: bob(down, down.w, down.h + 3, [(0, 0), (0, 1), (0, 2), (0, 1)]),
      kind: UiKind.animation,
      durationsMs: const [160, 120, 160, 120],
      pivot: (down.w ~/ 2, down.h + 2),
      about: 'Bouncing "more text" arrow at the end of a dialog box',
    ),
    UiPiece(
      id: 'arrow_target',
      group: 'Arrows',
      theme: t,
      frames: bob(target, target.w, target.h + 4, [
        (0, 0),
        (0, 1),
        (0, 2),
        (0, 3),
        (0, 2),
        (0, 1),
      ]),
      kind: UiKind.animation,
      durationsMs: const [90, 80, 80, 110, 80, 80],
      pivot: (target.w ~/ 2, target.h + 3),
      about: 'Target arrow that bobs over a head (pivot: the tip)',
    ),
    UiPiece(
      id: 'marker_diamond',
      group: 'Arrows',
      theme: t,
      frames: [diamond],
      about: 'Small diamond marker or bullet',
    ),
  ];
}

// ------------------------------------------------------------- cursors

/// A gloved hand pointing right. Keys: o outline, w glove, l shade,
/// g deep shade, c cuff, C cuff shade.
const handGrid = [
  '....oooo........',
  '...owwwlo.......',
  'oooowwwwwoooooo.',
  'ocCowwwwwwwwwwwo',
  'ocCowwwwwwwwwwlo',
  'ocCowwwwwgllllo.',
  'ocCowwwwwwwlo...',
  'ocCowwwwwgllo...',
  'ocCowwwwwwwlo...',
  'ocCowwwwwgllo...',
  'ocCowwwwwwlo....',
  'ooooowwwllo.....',
  '.....oooo.......',
];
const handTip = (15, 4);

Px hand(Map<String, int> inks) {
  final p = Px(handGrid[0].length, handGrid.length);
  p.stamp(handGrid, inks);
  return p;
}

final _glove = {
  'o': 0xFF141420,
  'w': 0xFFFFFFFF,
  'l': 0xFFCDD2DE,
  'g': 0xFF8E96A8,
  'c': 0xFFE6EAF2,
  'C': 0xFFAEB6C6,
};
final _gauntlet = {
  'o': 0xFF101218,
  'w': 0xFFDCE2EC,
  'l': 0xFF98A2B2,
  'g': 0xFF5E6878,
  'c': 0xFFE0AE3A,
  'C': 0xFF94641A,
};

UiPiece _handPiece(String id, Map<String, int> inks, UiTheme? t, bool down) {
  var h = hand(inks);
  var (tx, ty) = handTip;
  if (down) {
    (tx, ty) = (h.h - 1 - ty, tx);
    h = h.turned();
  }
  final offs = down
      ? const [(0, 0), (0, 1), (0, 2), (0, 1)]
      : const [(0, 0), (1, 0), (2, 0), (1, 0)];
  return UiPiece(
    id: id,
    group: 'Cursors',
    theme: t,
    frames: bob(h, h.w + (down ? 0 : 2), h.h + (down ? 2 : 0), offs),
    kind: UiKind.animation,
    durationsMs: const [140, 110, 140, 110],
    pivot: down ? (tx, ty + 2) : (tx + 2, ty),
    about: down
        ? 'Pointing hand over a target, bobbing (pivot: the fingertip)'
        : 'Menu pointing hand, bobbing (pivot: the fingertip)',
  );
}

/// The unthemed hands (their own colours).
List<UiPiece> handPieces() => [
  _handPiece('hand_glove', _glove, null, false),
  _handPiece('hand_glove_down', _glove, null, true),
  _handPiece('hand_gauntlet', _gauntlet, null, false),
  _handPiece('hand_gauntlet_down', _gauntlet, null, true),
];

List<UiPiece> cursorPieces(UiTheme t) {
  final inks = {
    'o': t.ink,
    'w': t.accent[3],
    'l': t.accent[2],
    'g': t.accent[1],
    'c': t.frame[2],
    'C': t.frame[1],
  };
  // Corner brackets (the middle left clear).
  const n = 16;
  final br = shade(
    _mask(n - 2, n - 2, (x, y) {
      final ex = x < 2 || x > n - 5, ey = y < 2 || y > n - 5;
      final nx = x < 5 || x > n - 8, ny = y < 5 || y > n - 8;
      return (ex && ny) || (ey && nx);
    }),
    t.accent,
    t.ink,
  );
  // A row highlight: see-through accent, brighter top line and ends.
  final bar = Px(12, 12);
  for (var y = 0; y < 12; y++) {
    for (var x = 0; x < 12; x++) {
      final edge = x == 0 || x == 11;
      final c = y == 0
          ? t.accent[3]
          : y == 11
          ? t.accent[0]
          : t.accent[y < 6 ? 2 : 1];
      final alpha = y == 0 || y == 11 || edge ? 0xE0 : (y < 6 ? 0x78 : 0x60);
      bar.set(x, y, (alpha << 24) | (c & 0xFFFFFF));
    }
  }
  // A thin ring with an outline either side.
  final ring = Px(12, 12);
  for (var y = 0; y < 12; y++) {
    for (var x = 0; x < 12; x++) {
      final corner = (x == 0 || x == 11) && (y == 0 || y == 11);
      if (corner) continue;
      final outer = x == 0 || y == 0 || x == 11 || y == 11;
      final line = x == 1 || y == 1 || x == 10 || y == 10;
      final inner = x == 2 || y == 2 || x == 9 || y == 9;
      if (outer || inner) {
        ring.set(x, y, t.ink);
      } else if (line) {
        ring.set(x, y, y == 1 || x == 1 ? t.accent[3] : t.accent[2]);
      }
    }
  }
  for (final (x, y) in [(2, 2), (9, 2), (2, 9), (9, 9)]) {
    ring.set(x, y, 0);
  }
  return [
    _handPiece('hand_theme', inks, t, false),
    _handPiece('hand_theme_down', inks, t, true),
    UiPiece(
      id: 'select_brackets',
      group: 'Cursors',
      theme: t,
      frames: [br],
      kind: UiKind.nineSlice,
      slice: (left: 7, top: 7, right: 7, bottom: 7),
      demoSize: (48, 40),
      about: 'Corner brackets round a picked target (9-slice, clear middle)',
    ),
    UiPiece(
      id: 'select_frame',
      group: 'Cursors',
      theme: t,
      frames: [ring],
      kind: UiKind.nineSlice,
      slice: (left: 4, top: 4, right: 4, bottom: 4),
      demoSize: (56, 24),
      about: 'Thin frame round a picked slot (9-slice, clear middle)',
    ),
    UiPiece(
      id: 'select_bar',
      group: 'Cursors',
      theme: t,
      frames: [bar],
      kind: UiKind.nineSlice,
      slice: (left: 2, top: 2, right: 2, bottom: 2),
      demoSize: (80, 12),
      about: 'Highlight behind the picked menu row (9-slice, see-through)',
    ),
  ];
}
