// Screen pieces for an RPG with guns and vehicles: more command icons
// (talk, look, use, get in, get out), item-kind icons, a wanted-poster
// frame, a vehicle status panel with its part icons and state lamps, a
// mail window, an envelope icon and a "new" badge.
//
// The poster and the panel are laid out: their descriptions carry
// `areas` (named boxes, in dots, for the game's own picture, words and
// numbers).
import 'dart:math' as math;

import 'arrows.dart' show shade;
import 'buttons.dart' show bevel, boxMask;
import 'draw.dart';
import 'icons.dart' show iconInk, iconInks;
import 'piece.dart';
import 'theme.dart';
import 'windows.dart' show windowPx;

part 'screens2.dart';

/// The groups this file adds.
const itemKindGroup = 'Item kinds';
const screenGroup = 'Screens';

/// A named box of a laid-out piece: left, top, width, height (dots).
typedef UiArea = ({int x, int y, int w, int h});

/// A piece with places for the game's own content: [areas] go into its
/// description as `areas`: `{name: [x, y, width, height]}`.
class LaidOutPiece extends UiPiece {
  LaidOutPiece({
    required super.id,
    required super.group,
    required super.frames,
    required this.areas,
    super.theme,
    super.kind,
    super.frameNames,
    super.slice,
    super.demoSize,
    super.about,
  });

  final Map<String, UiArea> areas;

  @override
  Map<String, Object?> get sidecar => {
    ...super.sidecar,
    'areas': {
      for (final e in areas.entries)
        e.key: [e.value.x, e.value.y, e.value.w, e.value.h],
    },
  };
}

Px _grid(List<String> rows, int size) {
  final p = Px(size, size);
  final w = rows.fold(0, (m, r) => r.length > m ? r.length : m);
  p.stamp(rows, iconInks, (size - w) ~/ 2, (size - rows.length) ~/ 2);
  return p..outline(iconInk);
}

/// More command icons (16 x 16), beside icons.dart's.
const moreCommandGrids = <String, List<String>>{
  'about': [
    '....bbbbbb....',
    '..bbccccccbb..',
    '.bccbbwwbbbbB.',
    '.bcbbbwwbbbbB.',
    'bcbbbbbbbbbbbB',
    'bcbbbwwwbbbbbB',
    'bcbbbbwwbbbbbB',
    'bbbbbbwwbbbbbB',
    'bbbbbbwwbbbbbB',
    'bbbbbbwwbbbbbB',
    '.bbbbwwwwbbbB.',
    '.bbbbbbbbbbBB.',
    '..BBbbbbbbBB..',
    '....BBBBBB....',
  ],
  'saved': [
    '.yyyyy........',
    'ytttttY.......',
    'yttttttYYYYYY.',
    'yYYYYYYYYYYYYN',
    'yYwwwwwwwwwwYN',
    'yYwllllllllwYN',
    'yyyyyyyyyyyyyY',
    'yttttttttttttY',
    'ytyyyyyyyyyyyY',
    'ytyyyyyyyyyyyY',
    'yyyyyyyyyyyyyY',
    'yyyyyyyyyyyyyY',
    '.YYYYYYYYYYYY.',
  ],
  'talk': [
    '..llllllllll..',
    '.lwwwwwwwwwwl.',
    'lwwwwwwwwwwwwg',
    'lwwwwwwwwwwwwg',
    'lwwddwddwddwwg',
    'lwwddwddwddwwg',
    'lwwwwwwwwwwwwg',
    'lwwwwwwwwwwwwg',
    '.lwwwwwwwwwwg.',
    '..gwwwgggggg..',
    '..gwwg........',
    '..gwg.........',
    '..gg..........',
  ],
  'look': [
    '....dddddd....',
    '..ddwwwwwwdd..',
    '.dwwwbbbbwwwd.',
    'dwwwbBkkBbwwwd',
    'dwwwbkkwkbwwwd',
    'dwwwbBkkBbwwwd',
    '.dwwwbbbbwwwd.',
    '..ddwwwwwwdd..',
    '....dddddd....',
  ],
  'use': [
    '.....tt.......',
    '....tttT......',
    '....tttT......',
    '....tttT......',
    '....tttTtt....',
    '....tttttTtt..',
    '.tt.tttttttTt.',
    '.ttTtttttttTT.',
    '..tttttttttTT.',
    '..tttttttttT..',
    '...ttttttttT..',
    '....ttttttT...',
    '....ttttttT...',
  ],
  'get_in': [
    '.....gggggggg.',
    '.....gkkkkkkd.',
    '.....gkkkkkkd.',
    '...e.gkkkkkkd.',
    '...ee.kkkkkkd.',
    'eeeeeekkkkkkd.',
    'efffffekkkkkd.',
    'eeeeeekkkkkkd.',
    '...ee.kkkkkkd.',
    '...e.gkkkkkkd.',
    '.....gkkkkkkd.',
    '.....gkkkkkkd.',
    '.....gddddddd.',
  ],
  'get_out': [
    'gggggggg......',
    'gkkkkkkd......',
    'gkkkkkkd......',
    'gkkkkkkd..o...',
    'gkkkkkk...oo..',
    'gkkkkoooooooo.',
    'gkkkkoyyyyyyoo',
    'gkkkkoooooooo.',
    'gkkkkkk...oo..',
    'gkkkkkkd..o...',
    'gkkkkkkd......',
    'gkkkkkkd......',
    'gddddddd......',
  ],
};

/// The envelope (16 x 16): closed, and open with the letter showing.
const mailGrids = <String, List<String>>{
  'closed': [
    'llllllllllllll',
    'lwgwwwwwwwwgwg',
    'lwwgwwwwwwgwwg',
    'lwwwgwwwwgwwwg',
    'lwwwwgwwgwwwwg',
    'lwwwwwggwwwwwg',
    'lwwwwwwwwwwwwg',
    'lwwwwwwwwwwwwg',
    'lwwwwwwwwwwwwg',
    'gggggggggggggg',
  ],
  'open': [
    '......ll......',
    '....lltTll....',
    '..llttttttll..',
    'lgtTTTTTTTttgl',
    'lwgttttttttgwg',
    'lwwgtTTTTtgwwg',
    'lwwwgttttgwwwg',
    'lwwwwggggwwwwg',
    'lwwwwwwwwwwwwg',
    'lwwwwwwwwwwwwg',
    'gggggggggggggg',
  ],
};

/// Item-kind icons (16 x 16): what sort of thing an item is.
const itemKindGrids = <String, List<String>>{
  'medicine': [
    '....gggggg....',
    '....g....g....',
    '.llllllllllll.',
    '.lwwwwwwwwwwg.',
    '.lwwwwrrwwwwg.',
    '.lwwwwrrwwwwg.',
    '.lwwrrrrrrwwg.',
    '.lwwrrrrrrwwg.',
    '.lwwwwrrwwwwg.',
    '.lwwwwrrwwwwg.',
    '.lwwwwwwwwwwg.',
    '.lggggggggggg.',
  ],
  'food': [
    '.......nnnn...',
    '.....nnooonn..',
    '....nooyoooon.',
    '....noyoooooN.',
    '...nooooooooN.',
    '...noooooooN..',
    '...nooooooNN..',
    '....nooooNN...',
    '...wwnNNNN....',
    '..wwl.........',
    'wwwl..........',
    'wlwl..........',
    '.ww...........',
  ],
  'drink': [
    '.....dddd.....',
    '.....gllg.....',
    '.....glwg.....',
    '....glwwlg....',
    '...gcwbbbBg...',
    '...gcwbbbBg...',
    '...gwwwwwwg...',
    '...gwrrrrwg...',
    '...gwwwwwwg...',
    '...gcwbbbBg...',
    '...gcwbbbBg...',
    '...gcbbbBBg...',
    '....gggggg....',
  ],
  'ammo': [
    '..o....o....o.',
    '.ooN..ooN..ooN',
    '.ooN..ooN..ooN',
    '.ddd..ddd..ddd',
    '.yyY..yyY..yyY',
    '.ywY..ywY..ywY',
    '.ywY..ywY..ywY',
    '.yyY..yyY..yyY',
    '.yyY..yyY..yyY',
    '.yyY..yyY..yyY',
    '.YYY..YYY..YYY',
  ],
  'gun': [
    '.dd.........d.',
    'dggggggggggggd',
    'dglllllllllgkd',
    'dggggggggggggd',
    '.ddddddddddnn.',
    '....dk.d.nnNn.',
    '....dkkd.nnNn.',
    '.....ddd.nnNn.',
    '.........nnNn.',
    '.........nnNn.',
    '.........nNNn.',
  ],
  'blade': [
    '......w.......',
    '.....wwl......',
    '.....wllg.....',
    '.....wllg.....',
    '.....wllg.....',
    '.....wllg.....',
    '.....wllg.....',
    '.....wllg.....',
    '...YyyyyyyY...',
    '.....nnN......',
    '.....nnN......',
    '.....nnN......',
    '.....YyY......',
  ],
  'armour': [
    '..bb......bb..',
    '.bcbb....bbbB.',
    '.bcbbb..bbbbB.',
    '.bcbbbbbbbbbB.',
    '..bcbbbbbbbB..',
    '..bcbbYYbbbB..',
    '..bcbbYYbbbB..',
    '..bcbbbbbbbB..',
    '..bcbbbbbbbB..',
    '..bbbbbbbbBB..',
    '..bBBBBBBBBB..',
  ],
  'hat': [
    '....gggggg....',
    '..gglwwlllgg..',
    '.glwwlllllldg.',
    '.glwllllllldg.',
    'glwlllllllllgd',
    'gllllllllllldd',
    'gkkkkkkkkkkkkd',
    'gkckkkkkkkkkkd',
    'ggggggggggdddd',
    '.dddddddd.....',
  ],
  'accessory': [
    '......cc......',
    '.....cwcb.....',
    '.....cbbB.....',
    '....yyBByy....',
    '...yY....Yy...',
    '..yY......Yy..',
    '..yY......Yy..',
    '..yY......Yy..',
    '..yY......Yy..',
    '...yY....Yy...',
    '....yYYYYy....',
    '.....YYYY.....',
  ],
  'key': [
    '....yyyy......',
    '...yY..Yy.....',
    '...yY..Yy.....',
    '...yY..Yy.....',
    '....yyyy......',
    '.....yY.......',
    '.....yY.......',
    '.....yY.......',
    '.....yY.......',
    '.....yYyy.....',
    '.....yY.......',
    '.....yYyy.....',
    '.....yY.......',
  ],
  'tool': [
    '.........l..l.',
    '........ll..lg',
    '........lllllg',
    '.........lllg.',
    '........llgg..',
    '.......llg....',
    '......llg.....',
    '.....llg......',
    '....llg.......',
    '..lllg........',
    '.lllg.........',
    'lg.lg.........',
    'l..g..........',
    '.gg...........',
  ],
  'part': [
    '.EEEEEEEEEEEE.',
    '.EeeeeeeeeeeE.',
    '.EeyyeeekkkeE.',
    '.EeyyeeekkkeE.',
    '.EeeeeeekkkeE.',
    '.EefeeeeeeeeE.',
    '.EefeffffeeeE.',
    '.EeeeeeeefeeE.',
    '.EekkeeeefeeE.',
    '.EekkeeyyeeeE.',
    '.EeeeeeyyeeeE.',
    '.EEEEEEEEEEEE.',
    '..y.y.y.y.y...',
  ],
  'fuel': [
    '..rrr...ddd...',
    '.rRRRr.dd.....',
    '.rrrrrrrrrrr..',
    '.rprrrrrrrrR..',
    '.rprRrrrRrrR..',
    '.rprrRrRrrrR..',
    '.rprrrRrrrrR..',
    '.rprrRrRrrrR..',
    '.rprRrrrRrrR..',
    '.rprrrrrrrrR..',
    '.rrrrrrrrrRR..',
    '.RRRRRRRRRRR..',
  ],
  'scrap': [
    '....gggggg....',
    '...gllllllg...',
    '..gllgddgllg..',
    '..glgd..dglg..',
    '..glgd..dglg..',
    '..gllgddgllg..',
    '...gllllldg...',
    '....gddddd.l..',
    '..........lgl.',
    '.dd......lgdgl',
    'dggd......lgl.',
    '.dd........l..',
  ],
  'bomb': [
    '.........o.y..',
    '........n.o...',
    '.......n......',
    '.....kkkk.....',
    '....kddddk....',
    '...kdgdddkk...',
    '..kdgwddddkk..',
    '..kdgdddddkk..',
    '..kddddddddk..',
    '..kddddddkkk..',
    '...kddddkkk...',
    '....kkkkkk....',
  ],
  'book': [
    '..BBBBBBBBBB..',
    '.BbbbbbbbbbBw.',
    '.BbcbbbbbbbBw.',
    '.BbbyyyybbbBw.',
    '.BbbyyyybbbBw.',
    '.BbbbbbbbbbBw.',
    '.BbbbbbbbbbBw.',
    '.BbbbbbbbbbBw.',
    '.BbbbbbbbbbBw.',
    '.BbbbbbbbbbBw.',
    '.BBBBBBBBBBBw.',
    '..wwwwwwwwwww.',
    '..llllllllll..',
  ],
  // A slice of toast, a pat of butter on it.
  'toast': [
    '..nnnn..nnnn..',
    '.nnTTnnnnTTnN.',
    'nnTttTTTTttTnN',
    'nTttttttttttTN',
    'nTttttttttttTN',
    '.nTttywyyttTN.',
    '.nTttwyyyYtTN.',
    '.nTttyyyyYtTN.',
    '.nTtttYYYYtTN.',
    '.nTttttttttTN.',
    '.nTTttttttTTN.',
    '.nnTTTTTTTTnN.',
    '..NNNNNNNNNN..',
  ],
  // A life: a heart.
  'life': [
    '..rrrr..rrrr..',
    '.rpwprrrrrrrR.',
    'rpwprrrrrrrrrR',
    'rppprrrrrrrrrR',
    'rpprrrrrrrrrrR',
    'rrrrrrrrrrrrrR',
    '.rrrrrrrrrrrR.',
    '..rrrrrrrrrR..',
    '...rrrrrrrR...',
    '....rrrrrR....',
    '.....rrrR.....',
    '......rR......',
  ],
  // Speed: a running shoe, the wind behind it.
  'speed': [
    '...bb...bb....',
    '...bbkkbbb....',
    'cc.bcbbbwbw...',
    '...bcbbbbwbbb.',
    'cc.bbbbbbbbbll',
    '...BBbbbbblwww',
    '...BBBBBBBlwww',
    'cc.yyyyyyyyyyy',
    '...wwwwwwwwwww',
    '...ggg.ggg.gg.',
  ],
};

/// A vehicle's parts (12 x 12), in the status panel's order.
const vehiclePartGrids = <String, List<String>>{
  'armour': [
    '.gggggggg.',
    'glllllllgd',
    'glwllllgdd',
    'gllllllgdd',
    'gllllllgdd',
    'gllllllgdd',
    '.gllllgdd.',
    '..gllgdd..',
    '...ggdd...',
    '....dd....',
  ],
  'main_gun': [
    'dddd......',
    'dggd....dd',
    'dglggggggl',
    'dglllllllw',
    'dglggggggl',
    'dggd....dd',
    'dddd......',
  ],
  'sub_gun': [
    'dggggggggl',
    'dgllgggggw',
    'ddgd......',
    '.dnd.d....',
    '.dnd..d...',
    '..d....d..',
  ],
  'special': [
    '....yy....',
    '....yy....',
    '...ywyy...',
    'yyyywyyyyy',
    '.yyyyyyYY.',
    '..yyyyYY..',
    '..yyyyYY..',
    '.yyYYyyYY.',
    '.yY....YY.',
  ],
  'engine': [
    '.llllllll.',
    '.gggggggg.',
    '.dddddddd.',
    '.gggggggg.',
    '...lggd...',
    '...lggd...',
    '..lgkkgd..',
    '..lgkkgd..',
    '...gggd...',
  ],
  'load': [
    'nnnnnnnnnn',
    'ntTttttTtN',
    'nTtTttTtTN',
    'nttTtTttTN',
    'ntttTtttTN',
    'nttTtTttTN',
    'nTtTttTtTN',
    'ntTttttTtN',
    'nNNNNNNNNN',
  ],
};

/// The vehicle panel's rows, in order: left column then right.
const vehiclePanelRows = [
  'armour',
  'main_gun',
  'sub_gun',
  'special',
  'engine',
  'load',
];

/// The pieces with their own colours that this file adds.
List<UiPiece> screenPlainPieces() {
  final lamp = boxMask(6, 6, cut: 2);
  Px lit(List<int> ramp) => shade(lamp, ramp, iconInk);
  return [
    for (final MapEntry(key: id, value: g) in moreCommandGrids.entries)
      UiPiece(
        id: 'icon_$id',
        group: 'Icons',
        frames: [_grid(g, 16)],
        about: switch (id) {
          'about' => 'About this game, information',
          'saved' => 'My saved things (a folder)',
          _ => 'Menu command: ${id.replaceAll('_', ' ')}',
        },
      ),
    UiPiece(
      id: 'icon_mail',
      group: 'Icons',
      frames: [for (final g in mailGrids.values) _grid(g, 16)],
      kind: UiKind.variants,
      frameNames: mailGrids.keys.toList(),
      about: 'Mail: an envelope, closed (unread) and open (read)',
    ),
    for (final MapEntry(key: id, value: g) in itemKindGrids.entries)
      UiPiece(
        id: 'item_$id',
        group: itemKindGroup,
        frames: [_grid(g, 16)],
        about: 'Item kind: ${id.replaceAll('_', ' ')}',
      ),
    for (final id in vehiclePanelRows)
      UiPiece(
        id: 'vehicle_$id',
        group: screenGroup,
        frames: [_grid(vehiclePartGrids[id]!, 12)],
        about: 'Vehicle part: ${id.replaceAll('_', ' ')}',
      ),
    UiPiece(
      id: 'vehicle_state',
      group: screenGroup,
      frames: [
        lit(const [0xFF1E7C3C, 0xFF3CB04E, 0xFF6EE07A, 0xFFD0FFC0]),
        lit(const [0xFF8A5600, 0xFFE0A020, 0xFFF8D858, 0xFFFFF8C8]),
        lit(const [0xFF9A2028, 0xFFD43434, 0xFFEE5A5A, 0xFFFFA8A8]),
        lit(const [0xFF2E2E36, 0xFF4E5462, 0xFF6E7684, 0xFF8E96A6]),
      ],
      kind: UiKind.variants,
      frameNames: const ['ok', 'damaged', 'broken', 'none'],
      about: 'A vehicle part\'s state lamp: ok, damaged, broken, not fitted',
    ),
    wantedPosterPiece(),
  ];
}

/// The poster papers: paper, its shade, its light, the ink, the header
/// band and the mark on the band.
const posterPapers = <String, List<int>>{
  'aged': [
    0xFFE2C890,
    0xFFC8AA70,
    0xFFF2E0B0,
    0xFF4A2E14,
    0xFF4A2E14,
    0xFFE2C890,
  ],
  'pale': [
    0xFFECE8DC,
    0xFFCEC9BA,
    0xFFFAF8F0,
    0xFF2A2A30,
    0xFF2A2A30,
    0xFFECE8DC,
  ],
  'red': [
    0xFFEAD8AC,
    0xFFCEB888,
    0xFFF6E8C4,
    0xFF3A1810,
    0xFFB0201C,
    0xFFFFE8B0,
  ],
};

int _hash(int a, int b) {
  var h = a * 374761393 + b * 668265263;
  h = (h ^ (h >> 13)) * 1274126177;
  return (h ^ (h >> 16)) & 0x7FFFFFFF;
}

/// The wanted poster's places for the game's own content.
const posterAreas = <String, UiArea>{
  'header': (x: 7, y: 8, w: 50, h: 11),
  'picture': (x: 13, y: 26, w: 38, h: 32),
  'name': (x: 8, y: 63, w: 48, h: 9),
  'reward': (x: 14, y: 77, w: 36, h: 7),
};

Px _poster(List<int> c) {
  const w = 64, h = 92;
  final [paper, shadeC, light, ink, band, mark] = c;
  final p = Px(w, h);
  // The sheet: a ragged bottom edge, a dog-eared corner.
  for (var x = 1; x < w - 1; x++) {
    final tear = 87 + _hash(x ~/ 2, 7) % 3 - (x % 9 == 4 ? 2 : 0);
    for (var y = 3; y <= tear; y++) {
      if (x + (h - y) < 0) continue;
      if (x > w - 9 && y < 3 + (x - (w - 9))) continue;
      p.set(x, y, paper);
    }
  }
  // The folded corner.
  for (var k = 0; k < 7; k++) {
    for (var j = 0; j <= k; j++) {
      p.set(w - 9 + j, 3 + k, j == k ? shadeC : light);
    }
  }
  // Light down the left, shade down the right and along the bottom.
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      if (!p.solid(x, y) || p.get(x, y) != paper) continue;
      if (!p.solid(x - 1, y) || !p.solid(x, y - 1)) {
        p.set(x, y, light);
      } else if (!p.solid(x + 1, y) || !p.solid(x, y + 1)) {
        p.set(x, y, shadeC);
      }
    }
  }
  // Two fold lines and a few specks, not an even grime.
  for (var x = 3; x < w - 3; x++) {
    if (p.get(x, 46) == paper && x % 3 != 0) p.set(x, 46, shadeC);
  }
  for (final (x, y) in [(5, 30), (57, 51), (9, 84), (50, 6), (30, 74)]) {
    if (p.get(x, y) == paper) p.set(x, y, shadeC);
  }
  // The band the game's headline goes on, a small star each end.
  p.box(6, 7, 57, 19, band);
  p.hline(6, 57, 7, ink);
  p.hline(6, 57, 19, ink);
  for (final x in [9, 54]) {
    for (var k = -2; k <= 2; k++) {
      p.hline(x - (2 - k.abs()), x + (2 - k.abs()), 13 + k, mark);
    }
  }
  // The picture window: a double border round a clear middle.
  p.box(9, 22, 54, 61, ink);
  p.box(10, 23, 53, 60, light);
  p.box(11, 24, 52, 59, ink);
  for (var y = 25; y <= 58; y++) {
    for (var x = 12; x <= 51; x++) {
      p.set(x, y, 0);
    }
  }
  // The rule under the name, the reward's plate.
  p.hline(8, 55, 73, ink);
  p.hline(20, 43, 75, shadeC);
  p.box(12, 76, 51, 84, ink);
  p.box(13, 77, 50, 83, light);
  p.hline(13, 50, 83, shadeC);
  p.outline(ink);
  // The nail.
  p.stamp(
    const ['.kk.', 'kwgk', 'kgdk', '.kk.'],
    {'k': iconInk, 'w': 0xFFFFFFFF, 'g': 0xFF8E96A6, 'd': 0xFF4E5462},
    30,
    1,
  );
  return p;
}

/// The wanted poster: a sheet with a headline band, a clear picture
/// window, a name line and a reward plate, all left empty.
UiPiece wantedPosterPiece() => LaidOutPiece(
  id: 'wanted_poster',
  group: screenGroup,
  frames: [for (final c in posterPapers.values) _poster(c)],
  kind: UiKind.variants,
  frameNames: posterPapers.keys.toList(),
  areas: posterAreas,
  about:
      'Wanted poster, empty: headline band, clear picture window, name '
      'line, reward plate (see areas); three papers',
);

/// The vehicle panel's size and where its rows sit.
const _vpW = 126, _vpH = 82, _vpPitch = 56;

/// The vehicle panel's places: the name line and each part's value slot
/// and lamp spot (its icon is drawn in).
Map<String, UiArea> vehiclePanelAreas() => {
  'name': (x: 8, y: 6, w: _vpW - 16, h: 9),
  for (final (i, id) in vehiclePanelRows.indexed) ...{
    id: (x: (i ~/ 3) * _vpPitch + 24, y: (i % 3) * 20 + 23, w: 27, h: 10),
    '${id}_lamp': (
      x: (i ~/ 3) * _vpPitch + 55,
      y: (i % 3) * 20 + 24,
      w: 8,
      h: 8,
    ),
  },
};

Px _vehiclePanel(UiTheme t) {
  final p = windowPx(t, _vpW, _vpH);
  // The line under the name.
  p.hline(7, _vpW - 8, 17, t.frame[1]);
  p.hline(7, _vpW - 8, 18, t.panelLine);
  final areas = vehiclePanelAreas();
  for (final id in vehiclePanelRows) {
    final a = areas[id]!;
    p.paste(_grid(vehiclePartGrids[id]!, 12), a.x - 15, a.y - 1);
    p.paste(
      bevel(
        boxMask(a.w + 4, a.h + 4, cut: 1),
        ink: t.ink,
        light: t.frame[2],
        dark: t.frame[0],
        top: scaleColour(t.panel[2], 0.8),
        bottom: scaleColour(t.panel[2], 0.8),
        sunk: true,
      ),
      a.x - 2,
      a.y - 2,
    );
  }
  return p;
}

/// The mail window's header strip height (its top inset has the frame
/// too).
const _mailHead = 13;

Px _mailWindow(UiTheme t, int edge) {
  const w = 56, h = 44;
  final p = windowPx(t, w, h);
  // The header strip in the accent, the envelope in its corner.
  for (var y = edge; y < edge + _mailHead; y++) {
    for (var x = edge; x < w - edge; x++) {
      if (!p.solid(x, y)) continue;
      p.set(x, y, y < edge + _mailHead ~/ 2 ? t.accent[1] : t.accent[0]);
    }
  }
  p.hline(edge, w - edge - 1, edge + _mailHead - 1, t.ink);
  p.hline(edge, w - edge - 1, edge + _mailHead, t.frame[2]);
  final env = Px(12, 9)
    ..stamp(
      const [
        'llllllllll',
        'lgwwwwwwgl',
        'lwgwwwwgwl',
        'lwwgwwgwwl',
        'lwwwggwwwl',
        'lwwwwwwwwl',
        'llllllllll',
      ],
      {'l': t.frame[3], 'w': t.frame[2], 'g': t.frame[0]},
      1,
      1,
    )
    ..outline(t.ink);
  p.paste(env, edge + 1, edge + 1);
  return p;
}

Px _badge(UiTheme t, String kind) {
  const w = 20, h = 13;
  final p = Px(w, h);
  final a = t.accent;
  switch (kind) {
    case 'dot':
      final m = Px(w, h);
      for (var y = 0; y < h; y++) {
        for (var x = 0; x < w; x++) {
          if (inDisc(x, y, 9.5, 6, 3.2)) m.set(x, y, 0xFFFFFFFF);
        }
      }
      p.paste(shade(m, a, t.ink, pad: 0), 0, 0);
      p.set(8, 4, a[3]);
    case 'burst':
      // A four-point sparkle: the plain "something new here" sign.
      for (var y = 0; y < h; y++) {
        for (var x = 0; x < w; x++) {
          final dx = (x - 9.5).abs() / 5.5, dy = (y - 6.0).abs() / 5.5;
          final v = math.pow(dx, 0.7) + math.pow(dy, 0.7);
          if (v <= 1.0) p.set(x, y, v < 0.62 ? a[3] : (y < 6 ? a[2] : a[1]));
        }
      }
    default:
      p.paste(shade(boxMask(w - 2, h - 2, cut: 2), a, t.ink, pad: 0), 1, 1);
      p.stamp(
        const [
          'X..X.XXX.X...X',
          'XX.X.X...X...X',
          'X.XX.XX..X.X.X',
          'X..X.X...XX.XX',
          'X..X.XXX.X...X',
        ],
        {'X': t.ink},
        3,
        4,
      );
  }
  return p..outline(t.ink);
}

/// The pieces drawn in theme [t]'s colours that this file adds.
List<UiPiece> screenThemedPieces(UiTheme t) {
  // (The frame's thickness: where the panel's own colour starts.)
  final probe = windowPx(t, 24, 24);
  var edge = 0;
  while (edge < 10 && probe.get(edge, 12) != t.panel[1]) {
    edge++;
  }
  return [
    LaidOutPiece(
      id: 'vehicle_panel',
      group: screenGroup,
      theme: t,
      frames: [_vehiclePanel(t)],
      areas: vehiclePanelAreas(),
      about:
          'Vehicle status panel: a name line, then armour, main gun, sub '
          'gun, special, engine and load, each an icon, a slot for its '
          'number or bar and a spot for its state lamp (see areas)',
    ),
    UiPiece(
      id: 'mail_window',
      group: screenGroup,
      theme: t,
      frames: [_mailWindow(t, edge)],
      kind: UiKind.nineSlice,
      slice: (
        left: edge + 16,
        top: edge + _mailHead + 2,
        right: edge + 3,
        bottom: edge + 3,
      ),
      demoSize: (112, 60),
      about:
          'Mail / message window (9-slice): the header strip (the top '
          'inset) for who it is from, the envelope in its corner, the '
          'message below',
    ),
    UiPiece(
      id: 'badge_new',
      group: screenGroup,
      theme: t,
      frames: [for (final k in _badgeKinds) _badge(t, k)],
      kind: UiKind.variants,
      frameNames: _badgeKinds,
      pivot: (10, 6),
      about:
          '"New" badge for a list row or an icon\'s corner: a dot, a '
          'sparkle, and the word NEW',
    ),
  ];
}

const _badgeKinds = ['dot', 'burst', 'word'];
