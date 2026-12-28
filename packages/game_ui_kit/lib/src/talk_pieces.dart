// Pieces for talking, choosing and keeping count, from the owner's JRPG
// pictures (2026-12-26): a pointed name tag for a speech box, a
// two-choice box, a place-name plate, an enemy's name tag with a bar, a
// command row with a socket for a button, a timing gauge and its
// marker, a burst plate for a hit count, an order tag, a money plate, a
// pause badge, a floor badge and a bubble to hang over a parked ride.
// Every plate is blank: a game writes its own words and numbers.
import 'icons.dart' show iconInk, iconInks;
import 'piece.dart';

const _ink = iconInk;
const _plate = 0xFF2A2C3A, _plateLit = 0xFF4A4E64, _deep = 0xFF16141E;
const _gold = 0xFFFFE14A, _goldDark = 0xFFD49A22;
const _paper = 0xFFF2DCA6, _paperDark = 0xFFD6B474;

/// A plate [w] x [h] with rounded corners: an ink edge, a [rim], a
/// [fill] and a lighter top line.
Px _plateOf(int w, int h, int rim, int fill, {int? top}) {
  final p = Px(w, h)
    ..box(1, 0, w - 2, h - 1, _ink)
    ..box(0, 1, w - 1, h - 2, _ink)
    ..box(1, 1, w - 2, h - 2, rim)
    ..box(2, 2, w - 3, h - 3, fill);
  if (top != null) p.hline(2, w - 3, 2, top);
  return p;
}

/// A name tag, 48 x 13, its point on the [right] or the left: for the
/// corner of a speech box.
Px _nameTag(bool right) {
  final p = Px(48, 13);
  for (var y = 0; y < 13; y++) {
    // (The point: six dots long, to the middle row.)
    final cut = (y - 6).abs();
    final x0 = right ? 0 : 6 - (6 - cut), x1 = right ? 41 + (6 - cut) : 47;
    p.hline(x0, x1, y, _ink);
    if (y > 0 && y < 12) {
      p.hline(x0 + 1, x1 - 1, y, y == 1 ? _paper : _paperDark);
      if (y > 1 && y < 11) p.hline(x0 + 2, x1 - 2, y, _paper);
    }
  }
  return p;
}

/// A two-choice box, 56 x 30: two rows (52 x 11 at 2, 3 and 2, 16), the
/// [picked] one lit.
Px _choiceBox(int picked) {
  final p = _plateOf(56, 30, _plateLit, _plate);
  for (final (i, y) in const [3, 16].indexed) {
    final on = i == picked;
    p
      ..box(2, y, 53, y + 10, on ? _gold : _ink)
      ..box(3, y + 1, 52, y + 9, on ? 0xFF3A3420 : _deep);
    if (on) {
      // (A small arrow at its left.)
      for (var k = 0; k < 3; k++) {
        p.vline(5 + k, y + 3 + k, y + 7 - k, _gold);
      }
    }
  }
  return p;
}

/// A place-name plate, 96 x 16: a banner with notched ends.
Px _placePlate() {
  final p = Px(96, 16);
  for (var y = 0; y < 16; y++) {
    final cut = y < 8 ? (7 - y) ~/ 2 : (y - 8) ~/ 2;
    final nick = 3 - cut;
    p.hline(nick, 95 - nick, y, _ink);
    if (y > 0 && y < 15) {
      p.hline(
        nick + 1,
        94 - nick,
        y,
        y == 1 ? 0xFF5C6CA8 : (y == 14 ? 0xFF1E2A5C : 0xFF34447C),
      );
    }
  }
  // (A gold line along the top and the bottom.)
  p
    ..hline(6, 89, 3, _gold)
    ..hline(6, 89, 12, _goldDark);
  return p;
}

/// An enemy's tag, 56 x 12: a name plate (52 x 5 at 2, 2) over a bar's
/// track (52 x 2 at 2, 9), [fill] dots of it filled.
Px _enemyTag(int fill) {
  final p = Px(56, 12)
    ..box(1, 0, 54, 11, _ink)
    ..box(0, 1, 55, 10, _ink)
    ..box(1, 1, 54, 7, 0xFF7A2A34)
    ..box(2, 2, 53, 6, 0xFF4A1A24)
    ..box(2, 9, 53, 10, _deep);
  if (fill > 0) {
    final c = fill > 26 ? 0xFF52D262 : (fill > 12 ? _gold : 0xFFEE3E3E);
    p.box(2, 9, 1 + fill, 10, c);
    p.hline(2, 1 + fill, 9, 0xFFFFFFFF & (c | 0x00606060));
  }
  return p;
}

/// A command row, 64 x 14: a round socket for a button's glyph (12 x 12
/// at 1, 1) and a plate for the command's name (46 x 10 at 16, 2).
Px _commandRow(String state) {
  final (rim, fill) = switch (state) {
    'picked' => (_gold, 0xFF3A3420),
    'off' => (0xFF34343E, 0xFF22222A),
    _ => (_plateLit, _plate),
  };
  final p = Px(64, 14)
    ..box(15, 1, 62, 12, _ink)
    ..box(14, 2, 63, 11, _ink)
    ..box(15, 2, 62, 11, rim)
    ..box(16, 3, 61, 10, fill);
  // (The socket: a disc.)
  const rows = [3, 2, 1, 0, 0, 0, 0, 0, 0, 1, 2, 3];
  for (var y = 0; y < 12; y++) {
    p.hline(1 + rows[y], 12 - rows[y], 1 + y, _ink);
  }
  for (var y = 1; y < 11; y++) {
    final c = rows[y] + 1;
    p.hline(1 + c, 12 - c, 1 + y, state == 'off' ? 0xFF2A2A34 : _deep);
  }
  if (state == 'off') {
    for (var x = 16; x <= 61; x++) {
      for (var y = 3; y <= 10; y++) {
        if ((x + y) % 3 == 0) p.set(x, y, 0xFF2C2C36);
      }
    }
  }
  return p;
}

/// A timing gauge, 64 x 10: a track with a wide good zone and a narrow
/// best zone in its middle; the marker runs along it.
Px _timingGauge() {
  final p = Px(64, 10)
    ..box(1, 1, 62, 8, _ink)
    ..box(0, 2, 63, 7, _ink)
    ..box(2, 2, 61, 7, 0xFF3A1E26)
    ..box(18, 2, 45, 7, _goldDark)
    ..box(19, 3, 44, 6, _gold)
    ..box(28, 2, 35, 7, 0xFF1E7C3C)
    ..box(29, 3, 34, 6, 0xFF52D262)
    ..hline(2, 61, 2, 0x40FFFFFF);
  return p;
}

/// The gauge's marker, 5 x 12: a pointer down onto the track.
Px _timingMarker() => Px(5, 12)
  ..stamp(const [
    'kkkkk',
    'kwwwk',
    'kwwwk',
    'kwwwk',
    '.kwk.',
    '.kwk.',
    '.kwk.',
    '.kwk.',
    '.kwk.',
    '.kwk.',
    '.kwk.',
    '..k..',
  ], iconInks);

/// A burst plate for a hit count, 44 x 24: a jagged star, [hot] in
/// red and gold.
Px _hitPlate(bool hot) {
  final p = Px(44, 24);
  final (rim, fill) = hot ? (_gold, 0xFFEE3E3E) : (0xFF92E2FF, 0xFF3E7CEA);
  // (Spikes round a lozenge: each row's reach, in and out.)
  for (var y = 1; y < 23; y++) {
    final t = (y - 11.5).abs() / 11.5;
    final half = (20 * (1 - t * t * 0.75)).round();
    final spike = y % 4 < 2 ? 0 : 2;
    p.hline(22 - half + spike, 21 + half - spike, y, rim);
  }
  for (var y = 3; y < 21; y++) {
    final t = (y - 11.5).abs() / 9.5;
    final half = (16 * (1 - t * t * 0.8)).round();
    p.hline(22 - half, 21 + half, y, fill);
  }
  return p..outline(_ink);
}

/// An order tag, 22 x 9, in [c]: for a number under a fighter's panel.
Px _orderTag(int c, int dark) => Px(22, 9)
  ..box(1, 0, 20, 8, _ink)
  ..box(0, 1, 21, 7, _ink)
  ..box(1, 1, 20, 7, dark)
  ..box(2, 1, 19, 6, c)
  ..hline(2, 19, 1, 0xFFFFFFFF & (c | 0x00505050));

/// A money plate, 56 x 14: a socket for the coin (12 x 12 at 1, 1) and
/// a window for the count (38 x 8 at 15, 3).
Px _moneyPlate() => _plateOf(56, 14, _goldDark, 0xFF3A3420)
  ..box(14, 2, 53, 11, _ink)
  ..box(15, 3, 52, 10, _deep);

/// A pause badge, 16 x 16: two bars, or with [playing] a triangle.
Px _pauseBadge(bool playing) {
  final p = _plateOf(16, 16, _plateLit, _plate, top: 0xFF343848);
  if (playing) {
    for (var k = 0; k < 5; k++) {
      p.vline(6 + k, 4 + k, 11 - k, 0xFF52D262);
    }
  } else {
    p
      ..box(5, 4, 6, 11, 0xFFFFFFFF)
      ..box(9, 4, 10, 11, 0xFFFFFFFF);
  }
  return p;
}

/// A floor badge, 20 x 20: a plate for a floor's number (12 x 10 at 4,
/// 3) with, for `up` and `down`, an arrow along its foot.
Px _floorBadge(String way) {
  final p = _plateOf(20, 20, 0xFF5C6CA8, 0xFF1E2A5C)
    ..box(3, 2, 16, 13, _ink)
    ..box(4, 3, 15, 12, _deep);
  if (way != 'plain') {
    final up = way == 'up';
    for (var k = 0; k < 3; k++) {
      final y = up ? 15 + k : 17 - k;
      p.hline(9 - k, 10 + k, y, up ? 0xFF92E2FF : 0xFFFFA2AE);
    }
  }
  return p;
}

/// A bubble to hang over a parked ride or a waiting helper, 24 x 22: a
/// speech bubble with a small picture in it.
Px _rideBubble(List<String> picture) {
  final p = Px(24, 22)
    ..box(2, 0, 21, 16, _ink)
    ..box(0, 2, 23, 14, _ink)
    ..box(1, 1, 22, 15, _ink)
    ..box(2, 1, 21, 15, 0xFFFFFFFF)
    ..box(1, 2, 22, 14, 0xFFFFFFFF)
    ..hline(2, 21, 15, 0xFFD0D6E0);
  // (Its tail, down from the middle.)
  for (var k = 0; k < 5; k++) {
    p
      ..hline(9 + k, 14 - k, 16 + k, _ink)
      ..hline(10 + k, 13 - k, 16 + k, 0xFFFFFFFF);
  }
  p.hline(10, 13, 16, 0xFFFFFFFF);
  final w = picture.fold(0, (m, r) => r.length > m ? r.length : m);
  p.stamp(picture, iconInks, (24 - w) ~/ 2, 2 + (13 - picture.length) ~/ 2);
  return p;
}

const _tankPicture = [
  '....dddd........',
  '...dggggdkkkkkkk',
  '...dggggd.......',
  '.dddddddddddd...',
  'dgggggggggggggd.',
  'dggggggggggggggd',
  '.kkkkkkkkkkkkkk.',
  'kdkkdkkdkkdkkdkk',
  '.kkkkkkkkkkkkkk.',
];

const _carPicture = [
  '....rrrrrrr.....',
  '...rcccrcccr....',
  '..rrcccrcccrr...',
  'rrrrrrrrrrrrrrr.',
  'rRRrrrrrrrrrRRry',
  'rRkkRrrrrrRkkRrr',
  '..kddk....kddk..',
  '...kk......kk...',
];

const _pawPicture = [
  '..nn....nn..',
  '..nn....nn..',
  'nn..nnnn..nn',
  'nn.nnnnnn.nn',
  '...nnnnnn...',
  '..nnnnnnnn..',
  '..nnnnnnnn..',
  '...nn..nn...',
];

/// The talking, choosing and counting pieces (their own colours, the
/// same in every theme).
List<UiPiece> talkPieces() => [
  UiPiece(
    id: 'name_tag',
    group: 'Talk',
    kind: UiKind.variants,
    frames: [_nameTag(true), _nameTag(false)],
    frameNames: const ['point_right', 'point_left'],
    about:
        'A name tag for the corner of a speech box, its point on the '
        'right or the left: the name goes in 38 x 9 at 3, 2 (7, 2 on '
        'the left one)',
  ),
  UiPiece(
    id: 'choice_box',
    group: 'Talk',
    kind: UiKind.variants,
    frames: [_choiceBox(-1), _choiceBox(0), _choiceBox(1)],
    frameNames: const ['none', 'first', 'second'],
    about:
        'A two-choice box: rows 50 x 9 at 3, 4 and 3, 17; none picked, '
        'the first, the second',
  ),
  UiPiece(
    id: 'place_plate',
    group: 'Talk',
    frames: [_placePlate()],
    about:
        "A place's name plate, shown on arriving: the name goes in "
        '84 x 7 at 6, 5',
  ),
  UiPiece(
    id: 'enemy_tag',
    group: 'Battle',
    kind: UiKind.variants,
    frames: [_enemyTag(0), _enemyTag(52), _enemyTag(24), _enemyTag(9)],
    frameNames: const ['track', 'full', 'half', 'low'],
    about:
        "An enemy's tag: its name in 52 x 5 at 2, 2; a bar's track "
        '52 x 2 at 2, 9 (empty for a game to fill, and three fills as '
        'drawn)',
  ),
  UiPiece(
    id: 'command_row',
    group: 'Battle',
    kind: UiKind.variants,
    frames: [
      for (final s in const ['idle', 'picked', 'off']) _commandRow(s),
    ],
    frameNames: const ['idle', 'picked', 'off'],
    about:
        "A command with its button: a button's glyph in the socket "
        '(10 x 10 at 2, 2), the name in 46 x 8 at 16, 3; idle, picked, '
        'cannot be used',
  ),
  UiPiece(
    id: 'timing_gauge',
    group: 'Battle',
    frames: [_timingGauge()],
    about:
        'A timing gauge: 60 dots of track from 2; good from 18 to 45, '
        'best from 28 to 35. timing_marker runs along it',
  ),
  UiPiece(
    id: 'timing_marker',
    group: 'Battle',
    frames: [_timingMarker()],
    pivot: (2, 11),
    about: "The timing gauge's marker: its point at 2, 11",
  ),
  UiPiece(
    id: 'hit_plate',
    group: 'Battle',
    kind: UiKind.variants,
    frames: [_hitPlate(false), _hitPlate(true)],
    frameNames: const ['cool', 'hot'],
    about:
        'A burst behind a hit count or a damage total (digits in '
        '22 x 10 at 11, 7): cool, and hot for a long chain',
  ),
  UiPiece(
    id: 'order_tag',
    group: 'Battle',
    kind: UiKind.variants,
    frames: [
      _orderTag(_gold, _goldDark),
      _orderTag(0xFF92E2FF, 0xFF3E7CEA),
      _orderTag(0xFF8E96A6, 0xFF4E5462),
      _orderTag(0xFFEE3E3E, 0xFF9A2028),
    ],
    frameNames: const ['now', 'next', 'later', 'foe'],
    about:
        "A tag for a fighter's place in the order (a number in 18 x 6 "
        'at 2, 1): acting now, next, later, a foe',
  ),
  UiPiece(
    id: 'money_plate',
    group: 'Icons',
    frames: [_moneyPlate()],
    about:
        'A money counter: icon_money_2 in the socket (at 0, 0, or a '
        "game's own coin 12 x 12 at 1, 1), digits in 38 x 8 at 15, 3",
  ),
  UiPiece(
    id: 'pause_badge',
    group: 'Icons',
    kind: UiKind.variants,
    frames: [_pauseBadge(false), _pauseBadge(true)],
    frameNames: const ['paused', 'playing'],
    about: 'A badge for a paused game, and for one running',
  ),
  UiPiece(
    id: 'floor_badge',
    group: 'Maps',
    kind: UiKind.variants,
    frames: [
      for (final w in const ['plain', 'up', 'down']) _floorBadge(w),
    ],
    frameNames: const ['plain', 'up', 'down'],
    about:
        "A floor's number on a map (12 x 10 at 4, 3): plain, with the "
        'way up, with the way down',
  ),
  UiPiece(
    id: 'ride_bubble',
    group: 'Maps',
    kind: UiKind.variants,
    frames: [
      _rideBubble(_tankPicture),
      _rideBubble(_carPicture),
      _rideBubble(_pawPicture),
      _rideBubble(const []),
    ],
    frameNames: const ['tank', 'car', 'animal', 'blank'],
    pivot: (11, 21),
    about:
        'A bubble over a parked ride or a waiting helper, its tail '
        "ending at 11, 21: a tank, a car, an animal, or blank for a "
        "game's own picture (20 x 13 at 2, 2)",
  ),
];
