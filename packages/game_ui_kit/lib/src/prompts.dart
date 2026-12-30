// Button prompts as generic shapes: round face buttons, shoulder and
// trigger buttons, a d-pad, a stick, a small pill button, and keyboard
// key caps. Plain letters only; no console's own symbols or marks.
import 'buttons.dart';
import 'draw.dart';
import 'piece.dart';

const _ink = 0xFF14141C;
const _white = 0xFFFFFFFF;

/// The face buttons' colours (generic; no console's own colour scheme).
const faceColours = <String, int>{
  'amber': 0xFFF2A63A,
  'teal': 0xFF2DB8A6,
  'rose': 0xFFE6507E,
  'violet': 0xFF8C62E6,
};

/// Letter -> colour of the lettered face buttons.
const faceLetters = <String, String>{
  'A': 'amber',
  'B': 'teal',
  'X': 'rose',
  'Y': 'violet',
};

// A dark plastic for the shoulder buttons, d-pad and stick.
const _plastic = (
  light: 0xFF8C92A2,
  dark: 0xFF24262E,
  top: 0xFF585D6A,
  bottom: 0xFF40434E,
);

Px _withLetter(
  Px body,
  String letter,
  int shadow, {
  int dy = 0,
  int ox = 0,
  int oy = 0,
}) {
  final t = textPx(letter, 'arcade', _white);
  final x = (body.w - t.w) ~/ 2 + ox, y = (body.h - 1 - t.h) ~/ 2 + dy + oy;
  body.paste(silhouette(t, shadow), x + 1, y + 1);
  body.paste(t, x, y);
  return body;
}

Px faceButton(int c, String? letter, {bool pressed = false}) {
  final dy = pressed ? 1 : 0;
  final f = bevel(
    discMask(16, 7.4, dy: dy, extra: 1),
    ink: _ink,
    light: mixColour(c, _white, 0.45),
    dark: scaleColour(c, 0.55),
    top: pressed ? scaleColour(c, 0.85) : c,
    bottom: scaleColour(c, pressed ? 0.7 : 0.8),
  );
  if (!pressed) underShadow(f, _ink);
  if (letter != null) _withLetter(f, letter, scaleColour(c, 0.4), dy: dy);
  return f;
}

Px _plasticShape(Px mask) => bevel(
  mask,
  ink: _ink,
  light: _plastic.light,
  dark: _plastic.dark,
  top: _plastic.top,
  bottom: _plastic.bottom,
);

/// Lights the inside (not the edge) of [p] where [where] says, white.
void _light(Px p, bool Function(int x, int y) where) {
  for (var y = 0; y < p.h; y++) {
    for (var x = 0; x < p.w; x++) {
      final c = p.get(x, y);
      if (c == 0 || c == _ink || !where(x, y)) continue;
      p.set(x, y, y > 0 && p.get(x, y - 1) == _ink ? _white : 0xFFDCE0EA);
    }
  }
}

List<UiPiece> promptPieces() {
  final pieces = <UiPiece>[
    for (final MapEntry(key: letter, value: colour) in faceLetters.entries)
      UiPiece(
        id: 'face_${letter.toLowerCase()}',
        group: 'Prompts',
        frames: [
          faceButton(faceColours[colour]!, letter),
          faceButton(faceColours[colour]!, letter, pressed: true),
        ],
        kind: UiKind.variants,
        frameNames: const ['up', 'pressed'],
        about: 'Face button "$letter" ($colour): up, pressed',
      ),
    UiPiece(
      id: 'face_blank',
      group: 'Prompts',
      frames: [for (final c in faceColours.values) faceButton(c, null)],
      kind: UiKind.variants,
      frameNames: faceColours.keys.toList(),
      about: 'Unlettered face buttons, four colours (put your own mark on)',
    ),
  ];

  // Which of the four face buttons: a diamond of dots, one lit.
  Px layout(int lit) {
    final p = Px(21, 21);
    const spots = [(10, 4), (16, 10), (10, 16), (4, 10)];
    for (final (k, (cx, cy)) in spots.indexed) {
      final m = Px(9, 9);
      for (var y = 0; y < 9; y++) {
        for (var x = 0; x < 9; x++) {
          if (inDisc(x, y, 4, 4, 3.9)) m.set(x, y, _white);
        }
      }
      final on = k == lit;
      p.paste(
        bevel(
          m,
          ink: _ink,
          light: on ? 0xFFFFE6B0 : 0xFF6A7080,
          dark: on ? 0xFF9A5A10 : 0xFF2A2C34,
          top: on ? 0xFFF2A63A : 0xFF4A4E5A,
          bottom: on ? 0xFFD08420 : 0xFF3A3E48,
        ),
        cx - 4,
        cy - 4,
      );
    }
    return p;
  }

  pieces.add(
    UiPiece(
      id: 'face_layout',
      group: 'Prompts',
      frames: [for (var k = 0; k < 4; k++) layout(k)],
      kind: UiKind.variants,
      frameNames: const ['north', 'east', 'south', 'west'],
      about: 'Which face button: the one lit in a diamond of four',
    ),
  );

  // Shoulder (bumper) and trigger buttons with L / R.
  Px bumper(String l, bool pressed) {
    final dy = pressed ? 1 : 0;
    final f = _plasticShape(boxMask(22, 10, y: dy, cut: 3, into: Px(22, 12)));
    if (!pressed) underShadow(f, _ink);
    return _withLetter(f, l, _plastic.dark, dy: dy);
  }

  Px trigger(String l, bool pressed) {
    final dy = pressed ? 1 : 0;
    final m = Px(16, 19);
    for (var y = 0; y < 17; y++) {
      for (var x = 0; x < 16; x++) {
        if (inDisc(x, y, 7.5, 7, 7.4) ||
            (y >= 7 && y <= 16 && x >= 1 && x <= 14)) {
          m.set(x, y + dy, _white);
        }
      }
    }
    final f = _plasticShape(m);
    if (!pressed) underShadow(f, _ink);
    return _withLetter(f, l, _plastic.dark, dy: dy, oy: 1);
  }

  for (final l in ['L', 'R']) {
    pieces.add(
      UiPiece(
        id: 'shoulder_${l.toLowerCase()}',
        group: 'Prompts',
        frames: [bumper(l, false), bumper(l, true)],
        kind: UiKind.variants,
        frameNames: const ['up', 'pressed'],
        about: 'Shoulder button "$l": up, pressed',
      ),
    );
  }
  for (final l in ['L', 'R']) {
    pieces.add(
      UiPiece(
        id: 'trigger_${l.toLowerCase()}',
        group: 'Prompts',
        frames: [trigger(l, false), trigger(l, true)],
        kind: UiKind.variants,
        frameNames: const ['up', 'pressed'],
        about: 'Trigger "$l": up, pressed',
      ),
    );
  }

  // D-pad: the cross, with the pressed arm(s) lit.
  const dpadNames = [
    'neutral',
    'up',
    'right',
    'down',
    'left',
    'up_down',
    'left_right',
  ];
  Px dpad(String name) {
    final m = Px(19, 20);
    for (var y = 0; y < 19; y++) {
      for (var x = 0; x < 19; x++) {
        if ((x - 9).abs() <= 3 || (y - 9).abs() <= 3) m.set(x, y, _white);
      }
    }
    final f = _plasticShape(m);
    bool arm(String d, int x, int y) => switch (d) {
      'up' => y < 6 && (x - 9).abs() <= 3,
      'down' => y > 12 && (x - 9).abs() <= 3,
      'left' => x < 6 && (y - 9).abs() <= 3,
      'right' => x > 12 && (y - 9).abs() <= 3,
      _ => false,
    };
    final lit = name.split('_');
    _light(f, (x, y) => lit.any((d) => arm(d, x, y)));
    // Little arrows pressed into each arm, and a dimple in the middle.
    const marks = [
      ['...#...', '..###..'],
    ];
    for (final (k, (ax, ay)) in [(9, 2), (16, 9), (9, 16), (2, 9)].indexed) {
      var g = Px(7, 2)..stamp(marks[0], {'#': _plastic.dark});
      for (var i = 0; i < k; i++) {
        g = g.turned();
      }
      f.paste(g, ax - g.w ~/ 2, ay - g.h ~/ 2);
    }
    f.box(8, 8, 10, 10, _plastic.bottom);
    f.set(9, 9, _plastic.dark);
    underShadow(f, _ink);
    return f;
  }

  pieces.add(
    UiPiece(
      id: 'dpad',
      group: 'Prompts',
      frames: [for (final n in dpadNames) dpad(n)],
      kind: UiKind.variants,
      frameNames: dpadNames,
      about: 'D-pad with the pressed direction lit',
    ),
  );

  // Stick, seen from above: the base, the cap pushed over, a mark lit.
  const stickNames = ['neutral', 'up', 'right', 'down', 'left', 'press'];
  Px stick(int k) {
    final f = Px(23, 23);
    final base = Px(23, 23);
    for (var y = 0; y < 23; y++) {
      for (var x = 0; x < 23; x++) {
        if (inDisc(x, y, 11, 11, 10.6)) base.set(x, y, _white);
      }
    }
    f.paste(
      bevel(
        base,
        ink: _ink,
        light: 0xFF4A4E5A,
        dark: 0xFF1C1D22,
        top: 0xFF2C2E36,
        bottom: 0xFF24262C,
        sunk: true,
      ),
      0,
      0,
    );
    const dirs = [(0, 0), (0, -1), (1, 0), (0, 1), (-1, 0), (0, 0)];
    final (dx, dy) = dirs[k];
    // Direction marks on the base.
    for (final (j, (mx, my)) in [(0, -1), (1, 0), (0, 1), (-1, 0)].indexed) {
      final on = j + 1 == k;
      final c = on ? _white : 0xFF5A5E6A;
      final x = 11 + mx * 9, y = 11 + my * 9;
      f.set(x, y, c);
      f.set(x - my, y - mx, c);
      f.set(x + my, y + mx, c);
      f.set(x - mx, y - my, c);
    }
    final press = k == 5;
    final cap = discMask(15, press ? 6.0 : 6.6);
    final capPx = bevel(
      cap,
      ink: _ink,
      light: press ? 0xFFAAB0C0 : 0xFFC4CAD8,
      dark: 0xFF30333C,
      top: press ? 0xFF6A707E : 0xFF7E8494,
      bottom: press ? 0xFF555A66 : 0xFF666B7A,
    );
    // A dished top: a ring a shade darker.
    for (var y = 0; y < 15; y++) {
      for (var x = 0; x < 15; x++) {
        final d = (x - 7) * (x - 7) + (y - 7) * (y - 7);
        if (d >= 9 && d <= 14 && capPx.get(x, y) != _ink) {
          capPx.set(x, y, y < 7 ? 0xFF555A66 : 0xFF8C92A2);
        }
      }
    }
    f.paste(capPx, 4 + dx * 3, 4 + dy * 3);
    if (press) {
      for (var y = 0; y < 23; y++) {
        for (var x = 0; x < 23; x++) {
          final d = (x - 11) * (x - 11) + (y - 11) * (y - 11);
          if (d >= 64 && d <= 72) f.set(x, y, _white);
        }
      }
    }
    return f;
  }

  pieces.add(
    UiPiece(
      id: 'stick',
      group: 'Prompts',
      frames: [for (var k = 0; k < stickNames.length; k++) stick(k)],
      kind: UiKind.variants,
      frameNames: stickNames,
      about: 'Stick from above: neutral, pushed four ways, pressed in',
    ),
  );

  // A small pill button (start / select style, unmarked).
  Px pill(bool pressed) {
    final dy = pressed ? 1 : 0;
    final m = Px(15, 9);
    for (var y = 0; y < 7; y++) {
      for (var x = 0; x < 15; x++) {
        if (inDisc(x, y, 3, 3, 3.2) ||
            inDisc(x, y, 11, 3, 3.2) ||
            (x >= 3 && x <= 11)) {
          m.set(x, y + dy, _white);
        }
      }
    }
    final f = _plasticShape(m);
    if (!pressed) underShadow(f, _ink);
    return f;
  }

  pieces.add(
    UiPiece(
      id: 'pill',
      group: 'Prompts',
      frames: [pill(false), pill(true)],
      kind: UiKind.variants,
      frameNames: const ['up', 'pressed'],
      about: 'Small unmarked pill button: up, pressed',
    ),
  );

  // Start and Select: longer pills, told apart by their marks (no words).
  Px marked(bool start, bool pressed) {
    final dy = pressed ? 1 : 0;
    final m = Px(23, 13);
    for (var y = 0; y < 11; y++) {
      for (var x = 0; x < 23; x++) {
        if (inDisc(x, y, 5, 5, 5.3) ||
            inDisc(x, y, 17, 5, 5.3) ||
            (x >= 5 && x <= 17)) {
          m.set(x, y + dy, _white);
        }
      }
    }
    final f = _plasticShape(m);
    f.stamp(
      start
          ? const [
              '##...',
              '####.',
              '#####',
              '#####',
              '#####',
              '####.',
              '##...',
            ]
          : const [
              '#####..',
              '#...#..',
              '#.#####',
              '#.#...#',
              '###...#',
              '..#...#',
              '..#####',
            ],
      const {'#': 0xFFF4F6FA},
      start ? 9 : 8,
      2 + dy,
    );
    if (!pressed) underShadow(f, _ink);
    return f;
  }

  for (final start in const [true, false]) {
    pieces.add(
      UiPiece(
        id: start ? 'start_button' : 'select_button',
        group: 'Prompts',
        frames: [marked(start, false), marked(start, true)],
        kind: UiKind.variants,
        frameNames: const ['up', 'pressed'],
        about: start
            ? 'Start button (a triangle): up, pressed'
            : 'Select button (two squares): up, pressed',
      ),
    );
  }

  // Keyboard key caps.
  Px cap({int w = 15, bool pressed = false}) {
    final dy = pressed ? 1 : 0;
    final f = bevel(
      boxMask(w, 15, y: dy, cut: 2, into: Px(w, 17)),
      ink: _ink,
      light: 0xFFF4F6FA,
      dark: 0xFF7C8090,
      top: 0xFFC8CCD6,
      bottom: 0xFFA8ACBA,
    );
    // The flat top, lighter, a little above the middle.
    for (var y = 2; y <= 11; y++) {
      for (var x = 2; x <= w - 3; x++) {
        final c = y == 2 ? 0xFFFFFFFF : (y == 11 ? 0xFFB8BCC8 : 0xFFE8EAF0);
        f.set(x, y + dy, (x == 2 || x == w - 3) && y != 2 ? 0xFFD4D8E2 : c);
      }
    }
    if (!pressed) underShadow(f, _ink);
    return f;
  }

  Px lettered(String ch) {
    final f = cap();
    final t = textPx(ch, 'arcade', 0xFF2A2C38);
    f.paste(t, (15 - t.w) ~/ 2, 2 + (10 - t.h) ~/ 2);
    return f;
  }

  const keys = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
  pieces.add(
    UiPiece(
      id: 'keys',
      group: 'Prompts',
      frames: [for (final ch in keys.split('')) lettered(ch)],
      kind: UiKind.glyphs,
      glyphs: keys,
      glyphWidths: List.filled(keys.length, 15),
      about: 'Key caps A-Z and 0-9, one frame each',
    ),
  );
  Px arrowKey(int k) {
    final f = cap();
    var g = Px(4, 7)
      ..stamp(
        const ['#...', '##..', '###.', '####', '###.', '##..', '#...'],
        {'#': 0xFF2A2C38},
      );
    for (var i = 0; i < k; i++) {
      g = g.turned();
    }
    f.paste(g, (15 - g.w) ~/ 2 + (k == 0 ? 1 : 0), 2 + (10 - g.h) ~/ 2);
    return f;
  }

  pieces.addAll([
    UiPiece(
      id: 'key_arrows',
      group: 'Prompts',
      frames: [for (var k = 0; k < 4; k++) arrowKey(k)],
      kind: UiKind.variants,
      frameNames: const ['right', 'down', 'left', 'up'],
      about: 'Arrow keys',
    ),
    UiPiece(
      id: 'key_wide',
      group: 'Prompts',
      frames: [cap(w: 24), cap(w: 24, pressed: true)],
      kind: UiKind.nineSlice,
      frameNames: const ['up', 'pressed'],
      slice: (left: 4, top: 4, right: 4, bottom: 6),
      demoSize: (48, 17),
      about: 'Blank wide key (9-slice) for any label: up, pressed',
    ),
  ]);
  return pieces;
}
