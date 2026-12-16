// Menu command icons (16 x 16) and status icons (12 x 12), drawn as
// pixel grids (or simple shapes) and outlined.
import 'dart:math' as math;

import 'arrows.dart' show shade;
import 'piece.dart';

const iconInk = 0xFF16141E;

/// Grid keys of the icons.
const iconInks = <String, int>{
  'w': 0xFFFFFFFF,
  'l': 0xFFD0D6E0,
  'g': 0xFF8E96A6,
  'd': 0xFF4E5462,
  'k': 0xFF22222C,
  'y': 0xFFFFE14A,
  'Y': 0xFFD49A22,
  'n': 0xFFA06836,
  'N': 0xFF5E3818,
  't': 0xFFF2DCA6,
  'T': 0xFFD6B474,
  'r': 0xFFEE3E3E,
  'R': 0xFF9A2028,
  'p': 0xFFFFA2AE,
  'b': 0xFF3E7CEA,
  'B': 0xFF1E3C92,
  'c': 0xFF92E2FF,
  'v': 0xFFA464EA,
  'V': 0xFF5C2C92,
  'm': 0xFFDAB0FF,
  'e': 0xFF52D262,
  'E': 0xFF1E7C3C,
  'f': 0xFFBCF8A4,
  'o': 0xFFFF8C2C,
};

Px _grid(List<String> rows, int size) {
  final p = Px(size, size);
  final w = rows.fold(0, (m, r) => r.length > m ? r.length : m);
  p.stamp(rows, iconInks, (size - w) ~/ 2, (size - rows.length) ~/ 2);
  return p..outline(iconInk);
}

Px _mask(int n, bool Function(int x, int y) f) {
  final m = Px(n, n);
  for (var y = 0; y < n; y++) {
    for (var x = 0; x < n; x++) {
      if (f(x, y)) m.set(x, y, 0xFFFFFFFF);
    }
  }
  return m;
}

Px _shaped(Px mask, List<int> ramp) => shade(mask, ramp, iconInk);

const _redRamp = [0xFF9A2028, 0xFFD43434, 0xFFEE5A5A, 0xFFFFA8A8];
const _greenRamp = [0xFF1E7C3C, 0xFF3CB04E, 0xFF6EE07A, 0xFFD0FFC0];
const _greyRamp = [0xFF4E5462, 0xFF8E96A6, 0xFFD0D6E0, 0xFFFFFFFF];

/// Command icons: name -> grid (at most 14 x 14, outlined into 16 x 16).
const commandGrids = <String, List<String>>{
  'attack': [
    '............ww',
    '...........wlg',
    '..........wlg.',
    '.........wlg..',
    '........wlg...',
    '.......wlg....',
    '......wlg.....',
    '..YY.wlg......',
    '...YYlg.......',
    '....YY........',
    '...nNYY.......',
    '..nN..YY......',
    '.nN...........',
    'yY............',
  ],
  'magic': [
    '......w.......',
    '......c.......',
    '.....cwc......',
    '.....cwc...y..',
    '....ccwcc.yYy.',
    '..cccwwwccc.y.',
    'wcwwwwwwwwwcw.',
    '..cccwwwccc...',
    '....ccwcc.....',
    '.....cwc......',
    '.y...cwc......',
    'yYy...c.......',
    '.y....w.......',
  ],
  'skills': [
    '.......yyyyy..',
    '......wyyyyY..',
    '.....wyyyyY...',
    '....wyyyyY....',
    '...wyyyyyyyyy.',
    '..wyyyyyyyyY..',
    '......yyyyY...',
    '.....wyyyY....',
    '....wyyyY.....',
    '...wyyyY......',
    '..wyyY........',
    '..yyY.........',
    '.yyY..........',
    '.yY...........',
  ],
  'items': [
    '.....NnnN.....',
    '.....nnnn.....',
    '......ww......',
    '......lw......',
    '.....llwl.....',
    '...llwrrrll...',
    '..lwrrrrrrrl..',
    '..wrprrrrrRl..',
    '.lwpprrrrrRRl.',
    '.lrprrrrrrrRl.',
    '.lrrrrrrrrRRl.',
    '..lrrrrrrRRl..',
    '...llRRRRll...',
    '.....llll.....',
  ],
  'defend': [
    '.llllllllllll.',
    '.lwwwwwwwwwgl.',
    '.lwbbbbbbbbBg.',
    '.lwbcbYYbbbBg.',
    '.lwbcbYYbbbBg.',
    '.lwbYYYYYYbBg.',
    '.lwbYYYYYYbBg.',
    '.lwbbbYYbbbBg.',
    '..lwbbYYbbBg..',
    '..lwbbYYbbBg..',
    '...lwbbbbBg...',
    '....lwbbBg....',
    '.....lwBg.....',
    '......lg......',
  ],
  'run': [
    '......nnnn....',
    '......nnnN....',
    '......nnnN....',
    '......nnnN....',
    '.gg...nnnN....',
    '......nnnnN...',
    'ggg..nnnnnnN..',
    '.....nnnnnnnN.',
    '.g..nnnnnnnnnN',
    '....NNNNNNNNNN',
    '....dddddddddd',
  ],
  'equip': [
    '......rr......',
    '.....rRrr.....',
    '....llllll....',
    '...lwwlllllg..',
    '..lwwllllllgg.',
    '.lwllllllllgg.',
    '.lwlllllllllg.',
    '.llkkkkkkkkkg.',
    '.lllllllllllg.',
    '.lglllllllglg.',
    '.llllllllllgg.',
    '.gllllllllggg.',
    '..gggggggggg..',
  ],
  'status': [
    '.....bbbb.....',
    '....bccbbb....',
    '....bcbbbB....',
    '....bbbbbB....',
    '.....bbbB.....',
    '..............',
    '...bbbbbbbB...',
    '..bccbbbbbbB..',
    '.bcbbbbbbbbbB.',
    '.bbbbbbbbbbbB.',
    '.bbbbbbbbbbbB.',
    '.BBBBBBBBBBBB.',
  ],
  'save': [
    '.bbbbbbbbbbb..',
    '.bbbllllllbbb.',
    '.bbblllldlbbb.',
    '.bbblllldlbbb.',
    '.bbbllllllbbb.',
    '.bbbbbbbbbbbb.',
    '.bbwwwwwwwwbb.',
    '.bbwwwwwwwwbb.',
    '.bbwgggggwwbb.',
    '.bbwwwwwwwwbb.',
    '.bbwgggwwwwbb.',
    '.BBBBBBBBBBBB.',
  ],
  'map': [
    '.ttttTTTTtttt.',
    '.tteeTTTTtttt.',
    '.teeeeTTTtrtr.',
    '.tteeTTTTttrt.',
    '.ttttTrTTtrtr.',
    '.ttttrTTTtttt.',
    '.tttrTTTTtttt.',
    '.ttrtTTTTbbbt.',
    '.tttTTTTTbbbb.',
    '.ttttTTTTtttt.',
  ],
};

/// Status icons: name -> grid (at most 10 x 10, outlined into 12 x 12).
const statusGrids = <String, List<String>>{
  'poison': [
    '....v.....',
    '....v.....',
    '...vmv....',
    '...vvv....',
    '..vmvvv...',
    '..vmvvvV..',
    '.vmvvvvvV.',
    '.vvvvvvvV.',
    '..vvvvvV..',
    '...VVVV...',
  ],
  'sleep': [
    '.....cccc.',
    '.......c..',
    '......c...',
    '.....cccc.',
    'bbbbb.....',
    '...b......',
    '..b.......',
    '.b........',
    'bbbbb.....',
  ],
  'stun': [
    '..y.......',
    '.yyy......',
    'yywyy.....',
    '.yyy...y..',
    '.y.y..yyy.',
    '.....yywyy',
    '......yyy.',
    '..y...y.y.',
    '.yyy......',
    '..y.......',
  ],
  'burn': [
    '....o.....',
    '...oo.....',
    '...ooo..o.',
    '..oooo.oo.',
    '..ooyoooo.',
    '.oooyyooo.',
    '.ooyyyyoo.',
    '.ooyywyoo.',
    '..oyyyyo..',
    '...oooo...',
  ],
  'freeze': [
    '....c....',
    '.c..c..c.',
    '..c.c.c..',
    '...cwc...',
    'ccccwcccc',
    '...cwc...',
    '..c.c.c..',
    '.c..c..c.',
    '....c....',
  ],
  'silence': [
    '.wwwwwww..',
    'wwwwwwwrr.',
    'wwgggwrrw.',
    'wwwwwrrww.',
    'wwggrrgww.',
    'wwwrrwwww.',
    '.wrrwwww..',
    'rrww......',
    'rw........',
  ],
  'blind': [
    '........r.',
    '..wwwww.r.',
    '.wwwbbwrw.',
    'wwwbkkrbww',
    'wwwbkrkbww',
    '.wwwbrbww.',
    '..wwrww...',
    '...r......',
    '..r.......',
  ],
  'regen': [
    '...eee....',
    '...efe....',
    '...efe....',
    'eeeefeeee.',
    'efffffffE.',
    'eeeefeeEE.',
    '...efE....',
    '...efE....',
    '...EEE....',
  ],
  'hourglass': [
    'NNNNNNNN',
    '.tyyyyt.',
    '.tyyyyt.',
    '..tyyt..',
    '...yt...',
    '...tt...',
    '..tyyt..',
    '.tyyyyt.',
    '.yyyyyy.',
    'NNNNNNNN',
  ],
  'sword': [
    '.......ww',
    '......wlg',
    '.....wlg.',
    '....wlg..',
    '.YYwlg...',
    '..YYg....',
    '..nYY....',
    '.nN.YY...',
    'yY.......',
  ],
  'shield': [
    'lllllllll',
    'lwbbbbbBg',
    'lwbbYbbBg',
    'lwbYYYbBg',
    'lwbbYbbBg',
    '.lwbbbBg.',
    '..lwbBg..',
    '...lwg...',
  ],
};

const _up = ['..e..', '.eee.', 'eeeee', '.eee.', '.eee.'];
const _down = ['.rrr.', '.rrr.', 'rrrrr', '.rrr.', '..r..'];

/// [base] with a small up (green) or down (red) arrow in its corner.
Px _withArrow(Px base, bool up) {
  final a = Px(7, 7)
    ..stamp(up ? _up : _down, iconInks, 1, 1)
    ..outline(iconInk);
  return base.copy()..paste(a, base.w - 7, base.h - 7);
}

List<UiPiece> iconPieces() {
  UiPiece cmd(String id, Px p) => UiPiece(
    id: 'icon_$id',
    group: 'Icons',
    frames: [p],
    about: 'Menu command: ${id.replaceAll('_', ' ')}',
  );
  UiPiece st(String id, Px p) => UiPiece(
    id: 'status_$id',
    group: 'Status',
    frames: [p],
    about: 'Status: ${id.replaceAll('_', ' ')}',
  );

  // A gear: eight teeth round a hub, a hole in the middle.
  final gear = _shaped(
    _mask(14, (x, y) {
      final dx = x - 6.5, dy = y - 6.5;
      final r = math.sqrt(dx * dx + dy * dy);
      final a = (math.atan2(dy, dx) / (2 * math.pi) * 8 + 8.25) % 1;
      final outer = a < 0.5 ? 6.9 : 5.2;
      return r <= outer && r > 2.0;
    }),
    _greyRamp,
  );

  // The party: three heads and shoulders, the middle one in front.
  Px party() {
    final p = Px(16, 16);
    void bust(int x, int y, String c, String dark, String hi) {
      final b = Px(16, 16)
        ..stamp(
          [
            '..$c$c$c.',
            '.$c$hi$c$c$dark',
            '.$c$c$c$c$dark',
            '..$c$c$dark.',
            '.......',
            '.$c$c$c$c$dark.',
            '$c$hi$c$c$c$c$dark',
            '$c$c$c$c$c$c$dark',
            '$c$c$c$c$c$c$dark',
          ],
          iconInks,
          x,
          y,
        )
        ..outline(iconInk);
      p.paste(b, 0, 0);
    }

    bust(0, 2, 'b', 'B', 'c');
    bust(9, 2, 'r', 'R', 'p');
    bust(4, 5, 'e', 'E', 'f');
    return p;
  }

  final back = _shaped(
    _mask(14, (x, y) {
      // An arrow pointing left that curls round and back.
      final head = x <= 4 && (y - 4).abs() <= x;
      final top = y >= 3 && y <= 5 && x >= 4 && x <= 9;
      final dx = x - 9.0, dy = y - 7.5;
      final r = math.sqrt(dx * dx + dy * dy);
      final curl = x >= 9 && r >= 2.4 && r <= 4.6;
      final foot = y >= 10 && y <= 12 && x >= 3 && x <= 9;
      return head || top || curl || foot;
    }),
    _greyRamp,
  );
  final close = _shaped(
    _mask(14, (x, y) {
      final a = (x - y).abs(), b = (x + y - 13).abs();
      return (a <= 1 || b <= 1) && x >= 1 && x <= 12 && y >= 1 && y <= 12;
    }),
    _redRamp,
  );
  final confirm = _shaped(
    _mask(14, (x, y) {
      final short = (x - y + 3).abs() <= 1 && x >= 1 && x <= 6;
      final long = (x + y - 15).abs() <= 1 && x >= 5 && x <= 13 && y >= 1;
      return short || long;
    }),
    _greenRamp,
  );

  return [
    for (final MapEntry(key: id, value: g) in commandGrids.entries)
      cmd(id, _grid(g, 16)),
    cmd('settings', gear),
    cmd('party', party()),
    cmd('back', back),
    cmd('close', close),
    cmd('confirm', confirm),
    for (final id in [
      'poison',
      'sleep',
      'stun',
      'burn',
      'freeze',
      'silence',
      'blind',
      'regen',
    ])
      st(id, _grid(statusGrids[id]!, 12)),
    st('haste', _withArrow(_grid(statusGrids['hourglass']!, 12), true)),
    st('slow', _withArrow(_grid(statusGrids['hourglass']!, 12), false)),
    st('attack_up', _withArrow(_grid(statusGrids['sword']!, 12), true)),
    st('attack_down', _withArrow(_grid(statusGrids['sword']!, 12), false)),
    st('defense_up', _withArrow(_grid(statusGrids['shield']!, 12), true)),
    st('defense_down', _withArrow(_grid(statusGrids['shield']!, 12), false)),
  ];
}
