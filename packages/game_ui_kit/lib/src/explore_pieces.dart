// Pieces for aiming at things and finding the way, from the owner's
// second set of JRPG pictures (2026-12-26): lock-on brackets that close
// in, an arrow with a small bar to hang over a fighter, a ring to lay
// under one, a range circle for the ground, map tiles and map markers
// for a room-by-room map, a round radar, a compass, a time-of-day
// badge, an item slot for a hotbar, a party panel (a socket for a face
// and three bar tracks) and a money icon. Pictures only: no words or
// letters on any of them.
import 'dart:math' as math;

import 'package:pixel_kit/pixel_kit.dart' show alphaOf;

import 'icons.dart' show iconInk, iconInks;
import 'piece.dart';

const _ink = iconInk;
const _plate = 0xFF2A2C3A, _plateLit = 0xFF4A4E64;
const _white = 0xFFFFFFFF;

/// The colours a marker comes in: a foe's, a friend's, a third party's
/// and the one picked.
const _sides = <String, (int, int)>{
  'foe': (0xFFEE3E3E, 0xFF9A2028),
  'friend': (0xFF52D262, 0xFF1E7C3C),
  'other': (0xFFFFE14A, 0xFFD49A22),
  'picked': (0xFF92E2FF, 0xFF3E7CEA),
};

/// Lock-on brackets, 24 x 24: four corners, [gap] dots in from the edge.
Px _brackets(int gap, int c, int dark) {
  final p = Px(24, 24);
  const arm = 6;
  for (final (sx, sy) in const [(0, 0), (1, 0), (0, 1), (1, 1)]) {
    final x = sx == 0 ? gap : 23 - gap, y = sy == 0 ? gap : 23 - gap;
    final dx = sx == 0 ? 1 : -1, dy = sy == 0 ? 1 : -1;
    for (var i = 0; i < arm; i++) {
      p
        ..set(x + dx * i, y, c)
        ..set(x + dx * i, y + dy, i == 0 ? c : dark)
        ..set(x, y + dy * i, c)
        ..set(x + dx, y + dy * i, i == 0 ? c : dark);
    }
  }
  return p..outline(_ink);
}

/// An arrow pointing down with a bar's track over it, 16 x 14: a game
/// fills the track (12 x 2 dots at 2, 1).
Px _arrowBar(int c, int dark) {
  final p = Px(16, 14)
    ..box(1, 0, 14, 3, _ink)
    ..box(2, 1, 13, 2, 0xFF22222C);
  for (var i = 0; i < 6; i++) {
    p.hline(2 + i, 13 - i, 6 + i, i == 0 ? _white : (i < 3 ? c : dark));
  }
  final arrow = Px(16, 14);
  for (var y = 6; y < 12; y++) {
    for (var x = 0; x < 16; x++) {
      arrow.set(x, y, p.get(x, y));
    }
  }
  arrow.outline(_ink);
  return arrow
    ..box(1, 0, 14, 3, _ink)
    ..box(2, 1, 13, 2, 0xFF22222C);
}

/// An ellipse ring [w] x [h] seen from above and in front: a band
/// [thick] dots wide in [c], its far side thinner and in [dark]; [fill]
/// (see-through) inside it.
Px _groundRing(int w, int h, int thick, int c, int dark, {int fill = 0}) {
  final p = Px(w, h);
  final cx = (w - 1) / 2, cy = (h - 1) / 2;
  final rx = w / 2 - 0.5, ry = h / 2 - 0.5;
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final nx = (x - cx) / rx, ny = (y - cy) / ry;
      final d = math.sqrt(nx * nx + ny * ny);
      if (d > 1) continue;
      // (The band is thinner on the far side, as a ring lying flat is.)
      final band = (thick / rx) * (y < cy ? 0.6 : 1.0);
      final bandY = (thick / ry) * (y < cy ? 0.5 : 0.9);
      final inner = math.sqrt(
        nx * nx / ((1 - band) * (1 - band)) +
            ny * ny / ((1 - bandY) * (1 - bandY)),
      );
      if (inner >= 1) {
        p.set(x, y, y < cy ? dark : c);
      } else if (fill != 0) {
        p.set(x, y, fill);
      }
    }
  }
  return p;
}

const _mapInks = <String, int>{
  ...iconInks,
  '#': 0xFF3E5C8C, // a room's floor
  '=': 0xFF2C3E64, // its shade
  'W': 0xFF9CC4F0, // its lit edge
  '?': 0xFF343848, // a room not seen yet
};

/// Map tiles, 8 x 8, for a map built room by room: name -> grid.
const mapTileGrids = <String, List<String>>{
  'room': [
    'WWWWWWW=',
    'W######=',
    'W######=',
    'W######=',
    'W######=',
    'W######=',
    'W######=',
    '========',
  ],
  'room_here': [
    'yyyyyyyY',
    'y######Y',
    'y######Y',
    'y######Y',
    'y######Y',
    'y######Y',
    'y######Y',
    'YYYYYYYY',
  ],
  'room_unseen': [
    '?.?.?.?.',
    '.??????.',
    '??????.?',
    '.??????.',
    '??????.?',
    '.??????.',
    '??????.?',
    '.?.?.?.?',
  ],
  'hall_across': [
    '........',
    '........',
    'WWWWWWWW',
    '########',
    '########',
    '========',
    '........',
    '........',
  ],
  'hall_up': [
    '..W##=..',
    '..W##=..',
    '..W##=..',
    '..W##=..',
    '..W##=..',
    '..W##=..',
    '..W##=..',
    '..W##=..',
  ],
  'door': [
    '........',
    '..nnnn..',
    '.nNNNNn.',
    '.nNNNNn.',
    '.nNNyNn.',
    '.nNNNNn.',
    '.nNNNNn.',
    '.nnnnnn.',
  ],
  'door_locked': [
    '........',
    '..dddd..',
    '.dggggd.',
    '.dgyygd.',
    '.dgyYgd.',
    '.dgyygd.',
    '.dggggd.',
    '.dddddd.',
  ],
  'stairs_up': [
    '......ww',
    '......ll',
    '....wwll',
    '....llgg',
    '..wwllgg',
    '..llgggg',
    'wwllgggg',
    'llgggggg',
  ],
  'stairs_down': [
    'ww......',
    'll......',
    'ggww....',
    'ddll....',
    'ddggww..',
    'kdddll..',
    'kkddggww',
    'kkkdddll',
  ],
  'chest': [
    '........',
    '.nnnnnn.',
    'nNNNNNNn',
    'nyyyyyyn',
    'nNNyYNNn',
    'nNNNNNNn',
    'nnnnnnnn',
    '........',
  ],
  'exit': [
    '...ee...',
    '..eeee..',
    '.eeffee.',
    'eeeffeee',
    '...ff...',
    '...ff...',
    '...ee...',
    '...EE...',
  ],
};

/// Map markers, 7 x 7: name -> grid.
const mapMarkerGrids = <String, List<String>>{
  // The player: an arrowhead pointing up (turn it to face).
  'you': [
    '...w...',
    '..www..',
    '..wcw..',
    '.wwcww.',
    '.wcccw.',
    'wwcccww',
    'ww...ww',
  ],
  'friend': [
    '.......',
    '..eee..',
    '.efeee.',
    '.eeeeE.',
    '.eeeEE.',
    '..EEE..',
    '.......',
  ],
  'foe': [
    '.......',
    '..rrr..',
    '.rprrr.',
    '.rrrrR.',
    '.rrrRR.',
    '..RRR..',
    '.......',
  ],
  'boss': [
    'r..r..r',
    'rrrrrrr',
    '.rkrkr.',
    '.rrrrr.',
    '..rkr..',
    '..RRR..',
    '.......',
  ],
  // Where to go: a flag.
  'goal': [
    '.yyyy..',
    '.yyyyyy',
    '.yyyy..',
    '.yY....',
    '.y.....',
    '.y.....',
    'ddd....',
  ],
  // A shop: a bag.
  'shop': [
    '..ooo..',
    '.o...o.',
    'ooooooo',
    'oyyyyyo',
    'oyyYyyo',
    'oyyyyyo',
    '.ooooo.',
  ],
  // A place to save: a small star.
  'save': [
    '...c...',
    '...c...',
    '.ccwcc.',
    'ccwwwcc',
    '.ccwcc.',
    '...c...',
    '...c...',
  ],
  // A place to rest: a bed.
  'rest': [
    '.......',
    'b......',
    'bww....',
    'bwwvvvv',
    'bbbbbbb',
    'b.....b',
    '.......',
  ],
};

/// A round radar, 48 x 48: a dark dish with two range rings, a cross
/// and a notch at the top (the way the player faces).
Px _radar() {
  final p = Px(48, 48);
  for (var y = 0; y < 48; y++) {
    for (var x = 0; x < 48; x++) {
      final dx = x - 23.5, dy = y - 23.5;
      final r = math.sqrt(dx * dx + dy * dy);
      if (r > 23.5) continue;
      int c;
      if (r > 21.5) {
        c = dy < -dx.abs() * 0.2 ? 0xFF9CC4F0 : 0xFF3E5C8C;
      } else if ((r - 14).abs() < 0.6 || (r - 7).abs() < 0.6) {
        c = 0xC02E6A5A;
      } else if (dx.abs() < 0.6 || dy.abs() < 0.6) {
        c = 0xC0244E48;
      } else {
        c = 0xC012221E;
      }
      p.set(x, y, c);
    }
  }
  // (The notch.)
  p
    ..box(22, 0, 25, 3, 0xFFFFE14A)
    ..box(23, 4, 24, 5, 0xFFD49A22);
  return p..outline(_ink);
}

/// A compass, 32 x 32, its needle turned to step [k] of eight (0: north
/// up, clockwise): a ring with a tick at each quarter, north's the big
/// red one, and a needle red at its north end.
Px _compass(int k) {
  final p = Px(32, 32);
  for (var y = 0; y < 32; y++) {
    for (var x = 0; x < 32; x++) {
      final dx = x - 15.5, dy = y - 15.5;
      final r = math.sqrt(dx * dx + dy * dy);
      if (r > 15.5) continue;
      p.set(
        x,
        y,
        r > 12.5
            ? (dy < 0 ? 0xFFD49A22 : 0xFFA06836)
            : (dy < 0 ? 0xFFF2DCA6 : 0xFFD6B474),
      );
    }
  }
  final a = k * math.pi / 4;
  // (The ticks turn with the dial; north's is red.)
  for (var q = 0; q < 4; q++) {
    final t = a + q * math.pi / 2;
    final sx = math.sin(t), sy = -math.cos(t);
    for (var i = 0; i < (q == 0 ? 3 : 2); i++) {
      final x = (15.5 + sx * (13.5 - i)).round();
      final y = (15.5 + sy * (13.5 - i)).round();
      p.set(x, y, q == 0 ? 0xFFEE3E3E : 0xFF5E3818);
      if (q == 0) {
        p.set(
          x + (sy.abs() > 0.5 ? 1 : 0),
          y + (sx.abs() > 0.5 ? 1 : 0),
          0xFFEE3E3E,
        );
      }
    }
  }
  // (The needle: red to north, white to south, a diamond.)
  for (var y = 0; y < 32; y++) {
    for (var x = 0; x < 32; x++) {
      final dx = x - 15.5, dy = y - 15.5;
      // (Along and across the needle.)
      final along = dx * math.sin(a) - dy * math.cos(a);
      final across = dx * math.cos(a) + dy * math.sin(a);
      if (along.abs() <= 10 && across.abs() <= 2.6 * (1 - along.abs() / 10.5)) {
        p.set(
          x,
          y,
          along > 0
              ? (across > 0 ? 0xFF9A2028 : 0xFFEE3E3E)
              : (across > 0 ? 0xFF8E96A6 : _white),
        );
      }
    }
  }
  p.box(15, 15, 16, 16, 0xFF22222C);
  return p..outline(_ink);
}

const _timeGrids = <String, List<String>>{
  // Morning: the sun half up over a line.
  'morning': [
    '..............',
    '......y.......',
    '..y...y...y...',
    '...y.....y....',
    '.....yyyy.....',
    '....yywwyy....',
    '.y.yywwwwyy.y.',
    '...yywwwwyy...',
    'oooooooooooooo',
    '..............',
    '..oooooooooo..',
    '..............',
  ],
  'day': [
    '......y.......',
    '..y...y...y...',
    '...y.....y....',
    '.....yyyy.....',
    '....yywwyy....',
    'yy.yywwwwyy.yy',
    '...yywwwwyy...',
    '....yywwyy....',
    '.....yyyy.....',
    '...y.....y....',
    '..y...y...y...',
    '......y.......',
  ],
  // Evening: the sun low and orange.
  'evening': [
    '..............',
    '..............',
    '......o.......',
    '..o.......o...',
    '.....oooo.....',
    '....ooyyoo....',
    '.o.ooyyyyoo.o.',
    'rrrrrrrrrrrrrr',
    '..............',
    '...rrrrrrrr...',
    '..............',
    '.....rrrr.....',
  ],
  'night': [
    '..........c...',
    '....www...c...',
    '...wwl..ccccc.',
    '..wwl.....c...',
    '..wwl.....c...',
    '..wwl.........',
    '..wwwl....w...',
    '...wwwlllw....',
    '....wwwww.....',
    '.c............',
    'ccc......c....',
    '.c............',
  ],
};

/// A time-of-day badge, 20 x 20: a round plate, the sky's colour, with
/// its picture on it.
Px _timeBadge(String name) {
  final sky = switch (name) {
    'morning' => 0xFF5C9CD8,
    'day' => 0xFF3E7CEA,
    'evening' => 0xFF7A3A6A,
    _ => 0xFF1E2452,
  };
  final p = Px(20, 20);
  for (var y = 0; y < 20; y++) {
    for (var x = 0; x < 20; x++) {
      final dx = x - 9.5, dy = y - 9.5;
      final r = math.sqrt(dx * dx + dy * dy);
      if (r <= 9.5) p.set(x, y, r > 8.3 ? 0xFFD49A22 : sky);
    }
  }
  final g = _timeGrids[name]!;
  final icon = Px(20, 20)..stamp(g, iconInks, 3, 4);
  // (Only what falls on the plate.)
  for (var i = 0; i < icon.px.length; i++) {
    if (alphaOf(icon.px[i]) != 0 && p.px[i] == sky) p.px[i] = icon.px[i];
  }
  return p..outline(_ink);
}

/// An item slot, 20 x 20.
Px _itemSlot(String state) {
  final picked = state == 'picked';
  final p = Px(20, 20)
    ..box(1, 0, 18, 19, _ink)
    ..box(0, 1, 19, 18, _ink)
    ..box(1, 1, 18, 18, picked ? 0xFFFFE14A : _plateLit)
    ..box(2, 2, 17, 17, picked ? 0xFF3A3420 : _plate)
    ..hline(2, 17, 2, picked ? 0xFF5E5430 : 0xFF343848);
  if (state == 'cooling') {
    // (A see-through shade over its lower two thirds.)
    for (var y = 7; y <= 17; y++) {
      for (var x = 2; x <= 17; x++) {
        p.over(x, y, 0xA016141E);
      }
    }
    p.hline(2, 17, 7, 0xFF92E2FF);
  }
  if (state == 'locked') {
    p.box(2, 2, 17, 17, 0xFF1E1E26);
    for (var i = 0; i < 16; i++) {
      p
        ..set(2 + i, 2 + i, 0xFF4E5462)
        ..set(17 - i, 2 + i, 0xFF4E5462);
    }
  }
  return p;
}

/// A party panel, 64 x 24: a socket for a face (20 x 20 at 2, 2) and
/// three bar tracks (36 x 3 at 25, 5 / 12 / 18).
Px _partyPanel(String state) {
  final (fill, rim) = switch (state) {
    'turn' => (0xFF2A3E5C, 0xFFFFE14A),
    'down' => (0xFF3A1E26, 0xFF7A3A4A),
    _ => (_plate, _plateLit),
  };
  final p = Px(64, 24)
    ..box(1, 0, 62, 23, _ink)
    ..box(0, 1, 63, 22, _ink)
    ..box(1, 1, 62, 22, rim)
    ..box(2, 2, 61, 21, fill);
  // (The face's socket.)
  p
    ..box(2, 2, 22, 21, _ink)
    ..box(2, 2, 21, 21, 0xFF16141E);
  for (final (i, y) in const [5, 12, 18].indexed) {
    p
      ..box(24, y - 1, 61, y + 3, _ink)
      ..box(25, y, 60, y + 2, i == 2 ? 0xFF22222C : 0xFF1A1A22);
  }
  if (state == 'down') {
    for (var y = 2; y <= 21; y++) {
      for (var x = 2; x <= 61; x++) {
        if ((x + y).isEven) p.over(x, y, 0x60100810);
      }
    }
  }
  return p;
}

/// The aiming and way-finding pieces (their own colours, the same in
/// every theme).
List<UiPiece> explorePieces() {
  Px grid(List<String> rows, int size, {Map<String, int>? inks}) {
    final p = Px(size, size);
    final w = rows.fold(0, (m, r) => r.length > m ? r.length : m);
    p.stamp(rows, inks ?? iconInks, (size - w) ~/ 2, (size - rows.length) ~/ 2);
    return p;
  }

  const red = 0xFFEE3E3E, redDark = 0xFF9A2028;
  const times = ['morning', 'day', 'evening', 'night'];
  const slots = ['empty', 'picked', 'cooling', 'locked'];
  const panels = ['idle', 'turn', 'down'];
  return [
    UiPiece(
      id: 'lock_brackets',
      group: 'Targets',
      kind: UiKind.animation,
      frames: [
        _brackets(0, _white, 0xFFD0D6E0),
        _brackets(2, _white, 0xFFFFA8A8),
        _brackets(4, red, redDark),
        _brackets(3, red, redDark),
      ],
      durationsMs: const [70, 70, 90, 400],
      loop: false,
      about:
          'Lock-on brackets: four corners that close in on a target and '
          'turn red (hold the last frame while locked)',
    ),
    UiPiece(
      id: 'target_bar',
      group: 'Targets',
      kind: UiKind.variants,
      frames: [for (final (c, d) in _sides.values) _arrowBar(c, d)],
      frameNames: _sides.keys.toList(),
      pivot: (8, 13),
      about:
          'An arrow to hang over a fighter, a bar track on top of it '
          '(fill 12 x 2 dots at 2, 1)',
    ),
    UiPiece(
      id: 'ground_ring',
      group: 'Targets',
      kind: UiKind.variants,
      frames: [
        for (final (c, d) in _sides.values)
          _groundRing(32, 14, 3, c, d)..outline(_ink),
      ],
      frameNames: _sides.keys.toList(),
      about: 'A ring to lay on the ground under a fighter',
    ),
    UiPiece(
      id: 'range_circle',
      group: 'Targets',
      kind: UiKind.variants,
      frames: [
        for (final (c, d) in _sides.values)
          _groundRing(64, 28, 2, c, d, fill: (c & 0x00FFFFFF) | 0x50000000),
      ],
      frameNames: _sides.keys.toList(),
      about:
          'A see-through circle for the ground: how far a move reaches '
          '(stretch it to the size needed)',
    ),
    UiPiece(
      id: 'map_tiles',
      group: 'Maps',
      kind: UiKind.variants,
      frames: [for (final g in mapTileGrids.values) grid(g, 8, inks: _mapInks)],
      frameNames: mapTileGrids.keys.toList(),
      about:
          'Tiles for a map built room by room, 8 x 8 each, laid edge to '
          'edge',
    ),
    UiPiece(
      id: 'map_markers',
      group: 'Maps',
      kind: UiKind.variants,
      frames: [
        for (final g in mapMarkerGrids.values) grid(g, 9)..outline(_ink),
      ],
      frameNames: mapMarkerGrids.keys.toList(),
      about: 'Markers to put on a map or a radar',
    ),
    UiPiece(
      id: 'radar',
      group: 'Maps',
      frames: [_radar()],
      about:
          'A round radar: put map_markers on it, the player in the '
          'middle facing the notch',
    ),
    UiPiece(
      id: 'compass',
      group: 'Maps',
      kind: UiKind.variants,
      frames: [for (var k = 0; k < 8; k++) _compass(k)],
      frameNames: const [
        'north',
        'north_east',
        'east',
        'south_east',
        'south',
        'south_west',
        'west',
        'north_west',
      ],
      about:
          'A compass: the frame named for where its red end points on '
          'the screen',
    ),
    UiPiece(
      id: 'time_badge',
      group: 'Maps',
      kind: UiKind.variants,
      frames: [for (final t in times) _timeBadge(t)],
      frameNames: times,
      about: 'The time of day: morning, day, evening, night',
    ),
    UiPiece(
      id: 'item_slot',
      group: 'Battle',
      kind: UiKind.variants,
      frames: [for (final s in slots) _itemSlot(s)],
      frameNames: slots,
      about:
          'A slot for a row of items or skills (a 16 x 16 icon at 2, 2): '
          'empty, picked, cooling down, locked',
    ),
    UiPiece(
      id: 'party_panel',
      group: 'Battle',
      kind: UiKind.variants,
      frames: [for (final s in panels) _partyPanel(s)],
      frameNames: panels,
      about:
          'A fighter panel: a face at 2, 2 (20 x 20) and three bar '
          'tracks 36 x 3 at 25, 5 / 12 / 18; idle, its turn, down',
    ),
    UiPiece(
      id: 'icon_money_2',
      group: 'Icons',
      frames: [
        grid(const [
          '....yyyyyy....',
          '..yyyyyyyyyy..',
          '.yyyYYYYYYyyy.',
          '.yyYyyyyyyYyy.',
          'yyYyyywwyyyYyy',
          'yyYyywYYwyyYyy',
          'yyYywYYYYwyYyy',
          'yyYyywYYwyyYyy',
          'yyYyyywwyyyYyy',
          '.yyYyyyyyyYyy.',
          '.yyyYYYYYYyyy.',
          '..yyyyyyyyyy..',
          '....YYYYYY....',
        ], 16)..outline(_ink),
      ],
      about: 'Menu command: money (one coin)',
    ),
  ];
}
