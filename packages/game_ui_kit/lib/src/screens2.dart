// More screen pieces: status icons (paralysis, confusion, acid, part
// broken, out of shells), a money counter, shop rows and tabs with buy
// and sell icons, equipment slots with the kinds' ghost icons, a
// place-name banner, save slots, map markers (shop kinds, save, exit,
// wanted) and screen changes into and out of battle.
part of 'screens.dart';

/// The group the map markers are in.
const markerGroup = 'Map markers';

/// More status icons (12 x 12), beside icons.dart's.
const moreStatusGrids = <String, List<String>>{
  'paralysis': [
    '.....yyy..',
    '....yyY...',
    '...yyY....',
    '..yyyyyy..',
    '....yyY...',
    '...yyY....',
    '..yyY.....',
    '.yyY......',
    '.yY.......',
    '.Y........',
  ],
  'confusion': [
    '..mvvvv...',
    '.mv....v..',
    'mv..vv..v.',
    'v..v..v.v.',
    'v.v.mv.v.v',
    'v.v..v.v.v',
    'v..vv..v.v',
    '.v....v.y.',
    '..vvvv.yyy',
    '........y.',
  ],
  'acid': [
    '....e.....',
    '...efe....',
    '...eee....',
    '..efeeE...',
    '..eeeeE...',
    '...eEE....',
    '.f......f.',
    'lllg.eglll',
    'ggd...dggg',
    'dddd.ddddd',
  ],
  'part_broken': [
    '...gllg...',
    '.g.gllg.g.',
    '.gglrlggg.',
    'ggllrkllgg',
    'lllkr.klll',
    'lllk.rklll',
    'ggllkrllgg',
    '.ggglrlgg.',
    '.g.glrg.g.',
    '...gllg...',
  ],
  'out_of_shells': [
    'r...yy...r',
    '.r.yYYy.r.',
    '..ryYYyr..',
    '...rYYr...',
    '...yrry...',
    '...yrry...',
    '..ryYYyr..',
    '.r.nnnn.r.',
    'r..nNNn..r',
    '...nnnn...',
  ],
};

/// Shop and money icons (16 x 16).
const shopIconGrids = <String, List<String>>{
  'buy': [
    '...NNNN.......',
    '..N....N......',
    '.nnnnnnnn.....',
    'nttttttttn....',
    'nttttttttn....',
    'ntttttttTn.ee.',
    'ntttttttTn.ee.',
    'nttttttTTeeeee',
    'nttttttTTeeeee',
    'nTTTTTTTTn.ee.',
    '.nnnnnnnn..ee.',
  ],
  'sell': [
    '.......ooooo..',
    '........oooo..',
    '.......ooooo..',
    '......ooo.oo..',
    '..YYYYoo......',
    '.YyyyyyY......',
    'YyyYYyyyY.....',
    'YyyYyyyyY.....',
    'YyyYYyyyY.....',
    '.YyyyyyY......',
    '..YYYYY.......',
  ],
  'money': [
    '....YYYYY.....',
    '...YyyyyyY....',
    '...YyyyyyY....',
    '.YYYYYYYYY....',
    'YyyyyyyYyYYYY.',
    'YyyyyyyYYyyyyY',
    '.YYYYYYYyyyyyY',
    'YyyyyyyYYYYYY.',
    'YyyyyyyYyyyyyY',
    '.YYYYYYYyyyyyY',
    '........YYYYY.',
  ],
};

/// What an empty equipment slot is for: grey ghosts (12 x 12), in this
/// order in `equip_ghost`.
const equipGhostGrids = <String, List<String>>{
  'weapon': [
    '.......gg.',
    '......ggg.',
    '.....ggg..',
    '....ggg...',
    '.d.ggg....',
    '.ddgg.....',
    '..ddd.....',
    '.dd.dd....',
    'dd........',
    'd.........',
  ],
  'head': [
    '..gggggg..',
    '.gggggggg.',
    'gggggggggg',
    'gggggggggg',
    'gggggggggg',
    'dddddddddd',
    'gg......gg',
    'gg......gg',
    '.g......g.',
    '..........',
  ],
  'body': [
    'gg..gg..gg',
    'gggggggggg',
    'gggggggggg',
    '.gggggggg.',
    '.gggggggg.',
    '.gggggggg.',
    '.gggggggg.',
    '.gggggggg.',
    '.dddddddd.',
    '..........',
  ],
  'hands': [
    '..g.g.g...',
    '..g.g.g.g.',
    '..g.g.g.g.',
    'g.ggggggg.',
    'g.ggggggg.',
    'ggggggggg.',
    '.gggggggg.',
    '..gggggg..',
    '..dddddd..',
    '..gggggg..',
  ],
  'feet': [
    '..ggg.....',
    '..ggg.....',
    '..ggg.....',
    '..ggg.....',
    '..gggg....',
    '..ggggggg.',
    '..gggggggg',
    '..gggggggg',
    '.ddddddddd',
    '..........',
  ],
  'accessory': [
    '....gg....',
    '...gddg...',
    '....gg....',
    '..gggggg..',
    '.gg....gg.',
    'gg......gg',
    'gg......gg',
    '.gg....gg.',
    '..gggggg..',
    '..........',
  ],
};

/// The map markers: each a disc in its own colour (dark, mid, light,
/// highlight) with a white sign (7 x 7; `k` is cut out dark).
const markerSigns = <String, (List<int>, List<String>)>{
  'shop_items': (
    [0xFF1E7C3C, 0xFF36A84C, 0xFF52D262, 0xFFBCF8A4],
    [
      '..www..',
      '.w...w.',
      'wwwwwww',
      'wwwwwww',
      'wwwwwww',
      'wwwwwww',
      '.wwwww.',
    ],
  ),
  'shop_weapons': (
    [0xFF9A2028, 0xFFC83030, 0xFFEE3E3E, 0xFFFFA2AE],
    [
      '..www..',
      '.w.w.w.',
      'w..w..w',
      'wwwwwww',
      'w..w..w',
      '.w.w.w.',
      '..www..',
    ],
  ),
  'shop_armour': (
    [0xFF1E3C92, 0xFF2E5CC0, 0xFF3E7CEA, 0xFF92E2FF],
    [
      'wwwwwww',
      'wwwwwww',
      'wwwwwww',
      'wwwwwww',
      '.wwwww.',
      '..www..',
      '...w...',
    ],
  ),
  'shop_parts': (
    [0xFF9A4A10, 0xFFD06A18, 0xFFFF8C2C, 0xFFFFD08A],
    [
      '.ww....',
      'w......',
      'w.ww...',
      '.wwww..',
      '...www.',
      '....www',
      '.....ww',
    ],
  ),
  'inn': (
    [0xFF5C2C92, 0xFF8048C0, 0xFFA464EA, 0xFFDAB0FF],
    [
      'w......',
      'w......',
      'www....',
      'wwwwwww',
      'wwwwwww',
      'w.....w',
      'w.....w',
    ],
  ),
  'bar': (
    [0xFF5E3818, 0xFF8A5426, 0xFFA06836, 0xFFF2DCA6],
    [
      'wwwww..',
      'wwwwwww',
      'wwwww.w',
      'wwwww.w',
      'wwwwwww',
      'wwwww..',
      '.www...',
    ],
  ),
  'medic': (
    [0xFF8E96A6, 0xFFD0D6E0, 0xFFFFFFFF, 0xFFFFFFFF],
    [
      '..rrr..',
      '..rrr..',
      'rrrrrrr',
      'rrrrrrr',
      'rrrrrrr',
      '..rrr..',
      '..rrr..',
    ],
  ),
  'fuel': (
    [0xFF22222C, 0xFF3A3C48, 0xFF4E5462, 0xFF8E96A6],
    [
      '...y...',
      '..yyy..',
      '..yyy..',
      '.yyyyy.',
      'yyyyyyy',
      'yyyyyyy',
      '.yyyyy.',
    ],
  ),
  'save': (
    [0xFF0E6A6A, 0xFF18989A, 0xFF30C8C8, 0xFFA8F4F0],
    [
      'wwwwww.',
      'wkkkwww',
      'wkkkwww',
      'wwwwwww',
      'wwkkkww',
      'wwkkkww',
      'wwwwwww',
    ],
  ),
  'exit': (
    [0xFF4E5462, 0xFF6E7686, 0xFF8E96A6, 0xFFD0D6E0],
    [
      'www....',
      'w.w.y..',
      'w.w..y.',
      'w.yyyyy',
      'w.w..y.',
      'w.w.y..',
      'www....',
    ],
  ),
  'wanted': (
    [0xFF22222C, 0xFF3A3C48, 0xFF4E5462, 0xFF8E96A6],
    [
      '...r...',
      '...r...',
      'rrrrrrr',
      '.rrrrr.',
      '..rrr..',
      '.rr.rr.',
      '.r...r.',
    ],
  ),
};

Px _marker(List<int> ramp, List<String> sign) {
  final m = Px(11, 11);
  for (var y = 0; y < 11; y++) {
    for (var x = 0; x < 11; x++) {
      if (inDisc(x, y, 5, 5, 5.4)) m.set(x, y, 0xFFFFFFFF);
    }
  }
  final p = shade(m, ramp, iconInk);
  p.stamp(
    sign,
    {'w': 0xFFFFFFFF, 'k': ramp[0], 'r': 0xFFEE3E3E, 'y': 0xFFFFE14A},
    3,
    3,
  );
  return p;
}

/// The colour a screen change covers the screen with.
const transitionInk = 0xFF101018;

/// The screen changes into battle: how much of the screen each covers
/// at [p] (0..1), by dot of a 48 x 27 screen.
final transitionKinds = <String, bool Function(int x, int y, double p)>{
  // A ring of dark closing on the middle.
  'iris': (x, y, p) {
    final dx = x - 23.5, dy = y - 13;
    return math.sqrt(dx * dx + dy * dy) >= 28 * (1 - p);
  },
  // Slanting slashes that widen as they sweep across.
  'slash': (x, y, p) {
    final u = x + y * 0.8;
    final local = (p * 1.9 - u / 78).clamp(0.0, 1.0);
    return (u % 10) / 10 < local;
  },
  // Bars shutting from both sides, turn about.
  'blinds': (x, y, p) {
    final band = y * 9 ~/ 27;
    final u = band.isEven ? x / 48 : 1 - x / 48;
    return u < p * 1.02;
  },
  // Squares growing in a scatter until they meet.
  'squares': (x, y, p) {
    const order = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];
    final cx = x ~/ 6, cy = y ~/ 6;
    final late = order[(cy % 4) * 4 + cx % 4] / 15;
    final size = ((p * 1.55 - late * 0.7).clamp(0.0, 1.0) * 3.0);
    return ((x % 6) - 2.5).abs() < size && ((y % 6) - 2.5).abs() < size;
  },
};

const _transitionFrames = 8;

List<Px> _transition(bool Function(int, int, double) covers) => [
  for (var k = 1; k <= _transitionFrames; k++)
    () {
      final p = Px(48, 27);
      for (var y = 0; y < 27; y++) {
        for (var x = 0; x < 48; x++) {
          if (k == _transitionFrames || covers(x, y, k / _transitionFrames)) {
            p.set(x, y, transitionInk);
          }
        }
      }
      return p;
    }(),
];

/// The screen change out of battle: the dark tears down the middle along
/// a jagged line and its two halves pull apart. Starts with the screen
/// covered, ends with the last scraps at its sides.
List<Px> _tearOpen() {
  // How far down the tear has run, and half its width, frame by frame.
  const run = [0, 17, 27, 27, 27, 27, 27, 27];
  const wide = [0.0, 0.9, 1.6, 4.0, 9.0, 15.0, 21.0, 27.0];
  // The jagged line: how far right of the middle it is, row by row.
  const jag = [6, 5, 3, 2, 0, 2, 4, 5, 3, 1, -1, -3, -4, -2, 0, 2, 3, 1, -1];
  const jagEnd = [-3, -5, -3, -1, -2, -4, -6, -7];
  final line = [...jag, ...jagEnd];
  return [
    for (var k = 0; k < _transitionFrames; k++)
      () {
        final p = Px(48, 27);
        for (var y = 0; y < 27; y++) {
          for (var x = 0; x < 48; x++) {
            final off = (x - 23.5 - line[y]).abs();
            if (y < run[k] && off < wide[k]) continue;
            p.set(x, y, transitionInk);
          }
        }
        return p;
      }(),
  ];
}

/// A screen change, dark as drawn or all [white]: the one a game tints,
/// since a tint multiplies and the dark one stays dark under any.
UiPiece _screenChange(
  String id,
  List<Px> frames,
  String about, {
  required bool white,
}) => UiPiece(
  id: 'transition_$id${white ? '_white' : ''}',
  group: screenGroup,
  frames: [
    for (final f in frames)
      if (white)
        Px(f.w, f.h)
          ..px.setAll(0, [for (final c in f.px) c >>> 24 == 0 ? c : 0xFFFFFFFF])
      else
        f,
  ],
  kind: UiKind.animation,
  durationsMs: List.filled(_transitionFrames, 50),
  loop: false,
  about: white ? '$about. White: a flash, or tint it any colour' : about,
);

/// The pieces with their own colours that this file adds.
List<UiPiece> screens2PlainPieces() => [
  for (final MapEntry(key: id, value: g) in moreStatusGrids.entries)
    UiPiece(
      id: 'status_$id',
      group: 'Status',
      frames: [_grid(g, 12)],
      about: 'Status: ${id.replaceAll('_', ' ')}',
    ),
  for (final MapEntry(key: id, value: g) in shopIconGrids.entries)
    UiPiece(
      id: 'icon_$id',
      group: 'Icons',
      frames: [_grid(g, 16)],
      about: switch (id) {
        'buy' => 'Shop: buy (a bag, a plus)',
        'sell' => 'Shop: sell (a coin, an arrow out)',
        _ => 'Money (coins)',
      },
    ),
  UiPiece(
    id: 'equip_ghost',
    group: screenGroup,
    frames: [for (final g in equipGhostGrids.values) _grid(g, 12)],
    kind: UiKind.variants,
    frameNames: equipGhostGrids.keys.toList(),
    about:
        'What an empty equipment slot is for (grey ghosts): '
        '${equipGhostGrids.keys.join(', ')}',
  ),
  for (final MapEntry(key: id, value: (ramp, sign)) in markerSigns.entries)
    UiPiece(
      id: 'marker_$id',
      group: markerGroup,
      frames: [_marker(ramp, sign)],
      about: 'Map marker: ${id.replaceAll('_', ' ')}',
    ),
  for (final white in const [false, true]) ...[
    for (final MapEntry(key: id, value: covers) in transitionKinds.entries)
      _screenChange(
        id,
        _transition(covers),
        'Screen change into battle ($id): stretch each frame over the '
        'whole screen (48 x 27, 16:9); the last frame covers it all',
        white: white,
      ),
    _screenChange(
      'out_tear',
      _tearOpen(),
      'Screen change out of battle (tear): the dark splits along a '
          'jagged line and pulls apart; the first frame covers the whole '
          'screen, the last leaves only scraps at the sides (then take '
          'it away)',
      white: white,
    ),
  ],
];

/// A field let into a panel, [w] x [h].
Px _sunk(UiTheme t, int w, int h, {double floor = 0.8, int cut = 1}) => bevel(
  boxMask(w, h, cut: cut),
  ink: t.ink,
  light: t.frame[2],
  dark: t.frame[0],
  top: scaleColour(t.panel[2], floor),
  bottom: scaleColour(t.panel[2], floor),
  sunk: true,
);

/// A raised plate, [w] x [h], in colours [top] over [bottom].
Px _plate(UiTheme t, int w, int h, int top, int bottom, {int cut = 2}) => bevel(
  boxMask(w, h, cut: cut),
  ink: t.ink,
  light: t.frame[3],
  dark: t.frame[0],
  top: top,
  bottom: bottom,
);

const _coinDot = ['.YYYY.', 'YyyyyY', 'YyYYyY', 'YyYYyY', 'YyyyyY', '.YYYY.'];

/// The money counter's places.
const moneyCounterAreas = <String, UiArea>{
  'amount': (x: 13, y: 4, w: 43, h: 8),
};

Px _moneyCounter(UiTheme t) {
  final p = _sunk(t, 60, 16, floor: 0.7, cut: 2);
  p.stamp(_coinDot, iconInks, 4, 5);
  return p;
}

const _rowStates = ['normal', 'selected', 'disabled'];

/// The shop row's places (as drawn, 112 wide: the name's box grows with
/// the row, the price's keeps to the right end).
const shopRowAreas = <String, UiArea>{
  'icon': (x: 3, y: 3, w: 16, h: 16),
  'name': (x: 24, y: 7, w: 46, h: 8),
  'price': (x: 84, y: 7, w: 21, h: 8),
};

Px _shopRow(UiTheme t, String state) {
  const w = 112, h = 22;
  final (top, bottom) = switch (state) {
    'selected' => (t.accent[2], t.accent[1]),
    'disabled' => (t.grey[2], t.grey[1]),
    _ => (t.panel[0], t.panel[1]),
  };
  final p = _plate(t, w, h, top, bottom);
  p.paste(_sunk(t, 18, 18, floor: state == 'disabled' ? 0.55 : 0.75), 2, 2);
  p.paste(_sunk(t, 36, 14, floor: state == 'disabled' ? 0.55 : 0.7), 73, 4);
  p.stamp(
    _coinDot,
    state == 'disabled' ? {'Y': t.grey[0], 'y': t.grey[2]} : iconInks,
    76,
    8,
  );
  return p;
}

Px _shopTab(UiTheme t, bool on) {
  const w = 30, h = 15;
  final m = Px(w, h);
  boxMask(w, h + 3, cut: 3, into: m);
  final p = bevel(
    m,
    ink: t.ink,
    light: t.frame[3],
    dark: t.frame[0],
    top: on ? t.accent[2] : t.panel[1],
    bottom: on ? t.accent[1] : t.panel[2],
  );
  // The tab joins the panel under it: no rim along the bottom.
  for (var x = 1; x < w - 1; x++) {
    p.set(x, h - 1, on ? t.accent[1] : t.panel[2]);
  }
  if (!on) p.hline(0, w - 1, h - 1, t.ink);
  return p;
}

const _slotStates = ['empty', 'filled', 'selected', 'locked'];

Px _equipSlot(UiTheme t, String state) {
  const n = 22;
  final p = Px(n, n);
  if (state == 'selected') {
    p.paste(
      bevel(
        boxMask(n, n, cut: 2),
        ink: t.ink,
        light: t.accent[3],
        dark: t.accent[1],
        top: t.accent[2],
        bottom: t.accent[2],
      ),
      0,
      0,
    );
  } else {
    p.paste(_plate(t, n, n, t.frame[2], t.frame[1]), 0, 0);
  }
  final floor = switch (state) {
    'empty' => 0.6,
    'locked' => 0.45,
    _ => 0.9,
  };
  p.paste(_sunk(t, 18, 18, floor: floor), 2, 2);
  if (state == 'locked') {
    p.stamp(
      const [
        '..llll..',
        '.l....l.',
        '.l....l.',
        'gggggggg',
        'gggkkggg',
        'gggkkggg',
        'gggggggg',
      ],
      {'l': t.grey[3], 'g': t.grey[2], 'k': t.ink},
      7,
      7,
    );
  }
  return p;
}

Px _placeBanner(UiTheme t) {
  const w = 56, h = 20;
  final m = Px(w, h);
  // A plate with swallow-tail ends.
  for (var y = 0; y < h; y++) {
    final notch = 5 - ((y - (h - 1) / 2).abs()).round().clamp(0, 5);
    for (var x = notch; x < w - notch; x++) {
      m.set(x, y, 0xFFFFFFFF);
    }
  }
  final p = bevel(
    m,
    ink: t.ink,
    light: t.frame[3],
    dark: t.frame[0],
    top: t.panel[0],
    bottom: t.panel[1],
  );
  for (var x = 8; x < w - 8; x++) {
    p.set(x, 3, t.accent[2]);
    p.set(x, h - 4, t.accent[1]);
  }
  for (final x in [10, w - 13]) {
    p.stamp(
      const ['.a.', 'aAa', '.a.'],
      {'a': t.accent[2], 'A': t.accent[3]},
      x,
      8,
    );
  }
  return p;
}

const _saveStates = ['empty', 'filled', 'selected'];

/// The save slot's places (as drawn, 104 wide: the three lines' boxes
/// grow with the slot).
const saveSlotAreas = <String, UiArea>{
  'picture': (x: 8, y: 8, w: 24, h: 24),
  'title': (x: 38, y: 4, w: 60, h: 10),
  'place': (x: 38, y: 18, w: 60, h: 10),
  'time': (x: 38, y: 28, w: 60, h: 9),
};

Px _saveSlot(UiTheme t, String state) {
  const w = 104, h = 40;
  final (top, bottom) = switch (state) {
    'selected' => (t.accent[2], t.accent[1]),
    'empty' => (scaleColour(t.panel[1], 0.8), scaleColour(t.panel[2], 0.8)),
    _ => (t.panel[0], t.panel[1]),
  };
  final p = _plate(t, w, h, top, bottom);
  p.paste(_sunk(t, 28, 28, floor: state == 'empty' ? 0.5 : 0.75), 6, 6);
  if (state == 'empty') {
    // Nothing saved here: a dashed line where the words would go.
    for (var x = 38; x < w - 8; x += 4) {
      p.hline(x, x + 1, 20, t.frame[1]);
    }
  } else {
    p.hline(37, w - 6, 15, state == 'selected' ? t.accent[0] : t.frame[1]);
    p.hline(37, w - 6, 16, state == 'selected' ? t.accent[3] : t.panelLine);
  }
  return p;
}

/// The pieces drawn in theme [t]'s colours that this file adds.
List<UiPiece> screens2ThemedPieces(UiTheme t) => [
  LaidOutPiece(
    id: 'money_counter',
    group: screenGroup,
    theme: t,
    frames: [_moneyCounter(t)],
    areas: moneyCounterAreas,
    about: 'Money counter: a coin and a field for the amount (see areas)',
  ),
  LaidOutPiece(
    id: 'shop_row',
    group: screenGroup,
    theme: t,
    frames: [for (final s in _rowStates) _shopRow(t, s)],
    kind: UiKind.nineSlice,
    frameNames: _rowStates,
    slice: (left: 22, top: 4, right: 41, bottom: 4),
    demoSize: (150, 22),
    areas: shopRowAreas,
    about:
        'Shop row (9-slice: normal, selected, disabled): a slot for the '
        'item\'s icon, room for its name, a price field with a coin '
        '(see areas)',
  ),
  UiPiece(
    id: 'shop_tab',
    group: screenGroup,
    theme: t,
    frames: [_shopTab(t, false), _shopTab(t, true)],
    kind: UiKind.nineSlice,
    frameNames: const ['off', 'on'],
    slice: (left: 5, top: 5, right: 5, bottom: 2),
    demoSize: (44, 15),
    about: 'Tab over a list (9-slice: off, on): Buy / Sell, or any others',
  ),
  LaidOutPiece(
    id: 'equip_slot',
    group: screenGroup,
    theme: t,
    frames: [for (final s in _slotStates) _equipSlot(t, s)],
    kind: UiKind.variants,
    frameNames: _slotStates,
    areas: const {'item': (x: 3, y: 3, w: 16, h: 16)},
    about:
        'Equipment slot: empty, filled, selected, locked; a 16 x 16 '
        'icon goes in it (see areas), or an equip_ghost when empty',
  ),
  UiPiece(
    id: 'place_banner',
    group: screenGroup,
    theme: t,
    frames: [_placeBanner(t)],
    kind: UiKind.nineSlice,
    slice: (left: 16, top: 9, right: 16, bottom: 9),
    demoSize: (120, 20),
    about:
        'Place-name banner (9-slice, stretch it sideways): the name '
        'goes between the two studs',
  ),
  LaidOutPiece(
    id: 'save_slot',
    group: screenGroup,
    theme: t,
    frames: [for (final s in _saveStates) _saveSlot(t, s)],
    kind: UiKind.nineSlice,
    frameNames: _saveStates,
    slice: (left: 36, top: 5, right: 6, bottom: 5),
    demoSize: (150, 40),
    areas: saveSlotAreas,
    about:
        'Save / load slot (9-slice: empty, filled, selected): a field '
        'for a picture, lines for the title, the place and the time '
        '(see areas)',
  ),
];
