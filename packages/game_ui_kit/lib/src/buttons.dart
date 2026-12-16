// Buttons (normal / hover / pressed / disabled), check boxes, radio
// buttons and toggles, in each theme.
import 'draw.dart';
import 'piece.dart';
import 'theme.dart';

/// A shape ([mask]'s solid dots) drawn as a raised button: an [ink] edge,
/// a rim lit top-left ([light]) and dark bottom-right ([dark]), and a
/// face shading from [top] to [bottom]. [sunk] swaps the rim (pressed in).
Px bevel(
  Px mask, {
  required int ink,
  required int light,
  required int dark,
  required int top,
  required int bottom,
  bool sunk = false,
}) {
  final out = Px(mask.w, mask.h);
  bool m(int x, int y) => mask.solid(x, y);
  bool edge(int x, int y) =>
      !m(x - 1, y) || !m(x + 1, y) || !m(x, y - 1) || !m(x, y + 1);
  var y0 = mask.h, y1 = 0;
  for (var y = 0; y < mask.h; y++) {
    for (var x = 0; x < mask.w; x++) {
      if (m(x, y)) {
        if (y < y0) y0 = y;
        if (y > y1) y1 = y;
      }
    }
  }
  for (var y = 0; y < mask.h; y++) {
    for (var x = 0; x < mask.w; x++) {
      if (!m(x, y)) continue;
      if (edge(x, y)) {
        out.set(x, y, ink);
        continue;
      }
      final up = edge(x, y - 1) || edge(x - 1, y);
      final down = edge(x, y + 1) || edge(x + 1, y);
      if (up && !down) {
        out.set(x, y, sunk ? dark : light);
      } else if (down && !up) {
        out.set(x, y, sunk ? light : dark);
      } else if (up && down) {
        out.set(x, y, mixColour(light, dark, 0.5));
      } else {
        final t = y1 > y0 ? (y - y0) / (y1 - y0) : 0.0;
        // Two hard bands and a seam: pixel art, not a smooth gradient.
        out.set(
          x,
          y,
          t < 0.5 ? top : (t < 0.62 ? mixColour(top, bottom, 0.5) : bottom),
        );
      }
    }
  }
  return out;
}

/// A box mask with its corners cut ([cut] dots).
Px boxMask(int w, int h, {int x = 0, int y = 0, int cut = 1, Px? into}) {
  final m = into ?? Px(w + x, h + y);
  for (var j = 0; j < h; j++) {
    for (var i = 0; i < w; i++) {
      final cx = i < cut ? cut - i : (i >= w - cut ? i - (w - cut - 1) : 0);
      final cy = j < cut ? cut - j : (j >= h - cut ? j - (h - cut - 1) : 0);
      if (cx + cy > cut) continue;
      m.set(x + i, y + j, 0xFFFFFFFF);
    }
  }
  return m;
}

/// A disc mask, radius [r], in a [size] square (shifted [dy] down).
Px discMask(int size, double r, {int dy = 0, int extra = 0}) {
  final m = Px(size, size + extra);
  final c = (size - 1) / 2;
  for (var y = 0; y < size; y++) {
    for (var x = 0; x < size; x++) {
      if (inDisc(x, y, c, c, r)) m.set(x, y + dy, 0xFFFFFFFF);
    }
  }
  return m;
}

/// A soft shadow row under a shape's bottom edge.
void underShadow(Px p, int ink) {
  final s = (0x70 << 24) | (ink & 0xFFFFFF);
  for (var x = 0; x < p.w; x++) {
    for (var y = p.h - 1; y > 0; y--) {
      if (p.solid(x, y - 1) && !p.solid(x, y)) {
        p.set(x, y, s);
        break;
      }
    }
  }
}

typedef _Look = (int light, int dark, int top, int bottom, bool sunk);

List<_Look> _states(UiTheme t) => [
  (t.frame[3], t.frame[0], t.panel[0], t.panel[2], false),
  (
    t.accent[3],
    t.accent[0],
    mixColour(t.panel[0], t.accent[2], 0.45),
    mixColour(t.panel[2], t.accent[1], 0.35),
    false,
  ),
  (t.frame[2], t.frame[0], t.panel[2], t.panel[1], true),
  (t.grey[2], t.grey[0], t.grey[1], t.grey[0], false),
];

const buttonStates = ['normal', 'hover', 'pressed', 'disabled'];

/// The four states of a shape: [mask] makes the shape (pressed sits one
/// dot lower, without its shadow).
List<Px> _stateFrames(UiTheme t, Px Function(int dy) mask) => [
  for (final (k, (light, dark, top, bottom, sunk)) in _states(t).indexed)
    () {
      final pressed = k == 2;
      final f = bevel(
        mask(pressed ? 1 : 0),
        ink: t.ink,
        light: light,
        dark: dark,
        top: top,
        bottom: bottom,
        sunk: sunk,
      );
      if (!pressed) underShadow(f, t.ink);
      return f;
    }(),
];

List<UiPiece> buttonPieces(UiTheme t) {
  const w = 24, h = 16;
  final check = Px(12, 12);
  // A tick, lit from the top.
  check.stamp(
    const [
      '.........3',
      '........32',
      '3......32.',
      '23....32..',
      '.23..32...',
      '..2332....',
      '...22.....',
    ],
    {'3': t.accent[3], '2': t.accent[2]},
    1,
    2,
  );
  final tick = check..outline(t.ink);
  Px box(bool on, bool off) {
    final f = bevel(
      boxMask(11, 11),
      ink: t.ink,
      light: off ? t.grey[2] : t.frame[2],
      dark: off ? t.grey[0] : t.frame[0],
      top: off ? t.grey[1] : t.panel[2],
      bottom: off ? t.grey[1] : t.panel[1],
      sunk: true,
    );
    final o = Px(12, 12)..paste(f, 0, 0);
    if (on) o.paste(tick, 0, -1);
    return o;
  }

  Px radio(bool on) {
    final f = bevel(
      discMask(11, 5),
      ink: t.ink,
      light: t.frame[2],
      dark: t.frame[0],
      top: t.panel[2],
      bottom: t.panel[1],
      sunk: true,
    );
    if (on) {
      for (var y = 0; y < 11; y++) {
        for (var x = 0; x < 11; x++) {
          if (inDisc(x, y, 5, 5, 2.2)) {
            f.set(x, y, y < 5 ? t.accent[3] : t.accent[2]);
          }
        }
      }
    }
    return f;
  }

  Px toggle(bool on) {
    final track = Px(22, 12);
    // Pill track.
    for (var y = 0; y < 11; y++) {
      for (var x = 0; x < 21; x++) {
        if (inDisc(x, y, 5, 5, 5) ||
            inDisc(x, y, 15, 5, 5) ||
            (x >= 5 && x <= 15)) {
          track.set(x, y, 0xFFFFFFFF);
        }
      }
    }
    final f = bevel(
      track,
      ink: t.ink,
      light: on ? t.accent[3] : t.grey[2],
      dark: on ? t.accent[0] : t.grey[0],
      top: on ? t.accent[1] : t.grey[1],
      bottom: on ? t.accent[0] : t.grey[0],
      sunk: true,
    );
    final knob = bevel(
      discMask(11, 4.6),
      ink: t.ink,
      light: t.frame[3],
      dark: t.frame[0],
      top: t.frame[2],
      bottom: t.frame[1],
    );
    f.paste(knob, on ? 10 : 0, 0);
    underShadow(f, t.ink);
    return f;
  }

  return [
    UiPiece(
      id: 'button',
      group: 'Buttons',
      theme: t,
      frames: _stateFrames(
        t,
        (dy) => boxMask(w, h - 1, y: dy, cut: 2, into: Px(w, h)),
      ),
      kind: UiKind.nineSlice,
      frameNames: buttonStates,
      slice: (left: 5, top: 5, right: 5, bottom: 5),
      demoSize: (64, 20),
      about: 'Menu button: normal, hover, pressed, disabled (9-slice)',
    ),
    UiPiece(
      id: 'button_round',
      group: 'Buttons',
      theme: t,
      frames: _stateFrames(t, (dy) => discMask(16, 7.4, dy: dy, extra: 1)),
      kind: UiKind.variants,
      frameNames: buttonStates,
      about: 'Round button: normal, hover, pressed, disabled',
    ),
    UiPiece(
      id: 'checkbox',
      group: 'Buttons',
      theme: t,
      frames: [box(false, false), box(true, false), box(false, true)],
      kind: UiKind.variants,
      frameNames: const ['off', 'on', 'disabled'],
      about: 'Check box: off, on, disabled',
    ),
    UiPiece(
      id: 'radio',
      group: 'Buttons',
      theme: t,
      frames: [radio(false), radio(true)],
      kind: UiKind.variants,
      frameNames: const ['off', 'on'],
      about: 'Radio button: off, on',
    ),
    UiPiece(
      id: 'toggle',
      group: 'Buttons',
      theme: t,
      frames: [toggle(false), toggle(true)],
      kind: UiKind.variants,
      frameNames: const ['off', 'on'],
      about: 'On/off switch',
    ),
  ];
}
