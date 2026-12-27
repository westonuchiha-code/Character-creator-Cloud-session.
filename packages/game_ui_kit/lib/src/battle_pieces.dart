// Pieces for a battle and menu screen with vehicles and guns in it, from
// the owner's JRPG pictures (2026-12-26): command icons (drive, weapon,
// ammo, repair, tow, mail, wanted), item-kind icons, more status icons
// (acid, down, paralysis, confusion), a row of trouble lamps (off and
// lit), a vehicle weapon slot (empty, loaded, picked, broken), a tag
// that says whether someone is on foot or driving, and faces for the
// turn order (person, beast, machine, vehicle, boss). Pictures only: no
// words on any of them.
import 'package:pixel_kit/pixel_kit.dart' show alphaOf;

import 'icons.dart' show iconInk, iconInks, statusGrids;
import 'piece.dart';

Px _grid(List<String> rows, int size) {
  final p = Px(size, size);
  final w = rows.fold(0, (m, r) => r.length > m ? r.length : m);
  p.stamp(rows, iconInks, (size - w) ~/ 2, (size - rows.length) ~/ 2);
  return p..outline(iconInk);
}

/// More command icons: name -> grid (at most 14 x 14).
const battleCommandGrids = <String, List<String>>{
  // A steering wheel.
  'drive': [
    '....gggggg....',
    '..ggllllllgg..',
    '.gll......llg.',
    '.gl........lg.',
    'gl..........lg',
    'gl....dd....lg',
    'gllllldddllllg',
    'gggggdddddgggg',
    'gl...ddddd..lg',
    'gl....gg....lg',
    '.gl...gg...lg.',
    '.gll..gg..llg.',
    '..ggllggllgg..',
    '....gggggg....',
  ],
  // A handgun, pointing right.
  'weapon': [
    '..............',
    '.gggggggggggd.',
    '.gllllllllllgd',
    '.gggggggggggd.',
    '.ddddddgdd....',
    '..nnnn.d.d....',
    '..nNNn.dd.....',
    '..nNNn........',
    '.nnNNn........',
    '.nNNNn........',
    '.nNNn.........',
    '.nnnn.........',
  ],
  // Three shells standing in a row.
  'ammo': [
    '..y....y....y.',
    '.yYy..yYy..yYy',
    '.yYy..yYy..yYy',
    '.yYy..yYy..yYy',
    '.nnn..nnn..nnn',
    '.tTT..tTT..tTT',
    '.tTT..tTT..tTT',
    '.tTT..tTT..tTT',
    '.tTT..tTT..tTT',
    '.tTT..tTT..tTT',
    '.NNN..NNN..NNN',
    '.tTT..tTT..tTT',
  ],
  // A spanner, head up.
  'repair': [
    '.........ll.l.',
    '........ll..ll',
    '........ll..ll',
    '........lllllg',
    '.......lllllg.',
    '......lllgg...',
    '.....lllg.....',
    '....lllg......',
    '...lllg.......',
    '..lllg........',
    '.lllg.........',
    'll.lg.........',
    'l.lg..........',
    'lgg...........',
  ],
  // A tow hook on a chain.
  'tow': [
    '.....gg.......',
    '....g..g......',
    '....g..g......',
    '.....gg.......',
    '....g..g......',
    '....g..g......',
    '.....gg.......',
    '.....ll.......',
    '.....ll.......',
    '.....ll....l..',
    '.....ll...ll..',
    '.....lll.llg..',
    '......lllllg..',
    '.......gggg...',
  ],
  // A sealed letter.
  'mail': [
    '..............',
    '..............',
    'wwwwwwwwwwwwww',
    'wgwwwwwwwwwwgw',
    'wwggwwwwwwggww',
    'wwwwggwwggwwww',
    'wwwwwwggwwwwww',
    'wwwwwwwwwwwwww',
    'wwwwwwwwwwwwww',
    'wwwwwwwwwwwwww',
    'llllllllllllll',
  ],
  // A letter that has just come: a red dot on its corner.
  'mail_new': [
    '...........rr.',
    '..........rppr',
    'wwwwwwwwwwrrrr',
    'wgwwwwwwwwwrrw',
    'wwggwwwwwwggww',
    'wwwwggwwggwwww',
    'wwwwwwggwwwwww',
    'wwwwwwwwwwwwww',
    'wwwwwwwwwwwwww',
    'wwwwwwwwwwwwww',
    'llllllllllllll',
  ],
  // A wanted poster: a sheet pinned at the top, a head on it, lines
  // under the head where a game writes.
  'wanted': [
    '.....rr.......',
    '.ttttrrttttt..',
    '.tTTTTTTTTTt..',
    '.tTTkkkkTTTt..',
    '.tTkkkkkkTTt..',
    '.tTkkkkkkTTt..',
    '.tTTkkkkTTTt..',
    '.tTkkkkkkTTt..',
    '.tkkkkkkkkTt..',
    '.tTTTTTTTTTt..',
    '.tTNNNNNNTTt..',
    '.tTTTTTTTTTt..',
    '.tTNNNNTTTTt..',
    '.ttttttttttt..',
  ],
};

/// Item kinds, for a list of goods: name -> grid (at most 14 x 14).
const battleItemKindGrids = <String, List<String>>{
  // A capsule, two colours.
  'medicine': [
    '..............',
    '.........www..',
    '........wwwww.',
    '.......wwwwwl.',
    '......wwwwwll.',
    '.....rwwwwll..',
    '....rrrwwll...',
    '...rprrrll....',
    '..rpprrrR.....',
    '..rprrrR......',
    '..rrrrR.......',
    '...RRR........',
  ],
  // A bowl of food, steam over it.
  'food': [
    '....w....w....',
    '...w....w.....',
    '....w....w....',
    '..............',
    '..yYyyoyyYy...',
    '.yyoyyyyyoyy..',
    'wwwwwwwwwwwwww',
    'wllllllllllllg',
    '.wllllllllllg.',
    '.wllllllllllg.',
    '..wllllllllg..',
    '...gggggggg...',
    '....gggggg....',
  ],
  // A padded vest.
  'armour': [
    '..ee......ee..',
    '.eeEe....eEee.',
    '.eeeEe..eEeee.',
    '.eeeeEEEEeeee.',
    '.eeeeeeeeeeee.',
    '.EEEEEEEEEEEE.',
    '.eeeeeeeeeeee.',
    '.eeeeeeeeeeee.',
    '.EEEEEEEEEEEE.',
    '.eeEEeeeeEEee.',
    '.eeEEeeeeEEee.',
    '.eeeeeeeeeeee.',
    '..EEEEEEEEEE..',
  ],
  // A machine part: a six-sided nut.
  'part': [
    '....llllll....',
    '...llllllll...',
    '..lllggggllg..',
    '.lllg....gllg.',
    'lllg......gllg',
    'lllg......gllg',
    'lllg......gllg',
    'lllg......gllg',
    '.lllg....gllg.',
    '..lllggggllg..',
    '...lllllllg...',
    '....gggggg....',
  ],
  // Something kept for the story: a tagged key.
  'key_item': [
    '..yyyy........',
    '.yy..yy.......',
    '.y....y.......',
    '.yy..yy.......',
    '..yyyyY.......',
    '....yY........',
    '....yY...rrrr.',
    '....yYrrrrppr.',
    '....yyY..rrrr.',
    '....yY........',
    '....yyyY......',
    '....yY........',
    '....yyyY......',
  ],
  // Scrap: a broken cog, rusty, and a loose bolt.
  'scrap': [
    '....nn..nn....',
    '....nNnnNn....',
    '.nn.nNNNNn.nn.',
    '.nNnNNnnNNnNn.',
    '..nNNn..nNNn..',
    '.nnNn....nNnn.',
    '.nNNn.........',
    '.nnNn.....ll..',
    '..nNNn...llll.',
    '.nNnNNnn..lg..',
    '.nn.nNNNn.lg..',
    '....nNnn..lg..',
    '....nn....g...',
  ],
};

/// More status icons: name -> grid (at most 10 x 10).
const battleStatusGrids = <String, List<String>>{
  // Acid: a green drop eating a hole.
  'acid': [
    '....e.....',
    '....e.....',
    '...efe....',
    '...eee....',
    '..efeee...',
    '..eeeeE...',
    '..eeeEE...',
    '...EEE....',
    'd..d..d..d',
    'ddd.dd.ddd',
  ],
  // Down: knocked over, an arrow to the ground.
  'down': [
    '....rr....',
    '....rr....',
    '....rr....',
    '....rr....',
    '.rrrrrrrr.',
    '..rrrrrr..',
    '...rrrr...',
    '....rr....',
    '..........',
    'dddddddddd',
  ],
  // Paralysis: a jagged bolt.
  'paralysis': [
    '.....yyy..',
    '....yyy...',
    '...yyy....',
    '..yyyyyy..',
    '....yyy...',
    '...yyy....',
    '..yyy.....',
    '.yy.......',
    '.y........',
  ],
  // Confusion: a swirl.
  'confusion': [
    '..mmmmm...',
    '.mm...mm..',
    'mm..vv.mm.',
    'm..v..v.m.',
    'm..v.vv.m.',
    'm..vv..mm.',
    'mm....mm..',
    '.mmmmmm...',
    '.......v..',
  ],
};

const _plate = 0xFF2A2C3A, _plateLit = 0xFF4A4E64, _plateDark = 0xFF16141E;
const _off = 0xFF5A5E70;

/// A small plate [w] x [h]: a dark panel with a lit top edge.
Px _panel(int w, int h, {int fill = _plate, int rim = _plateLit}) {
  final p = Px(w, h)
    ..box(0, 0, w - 1, h - 1, _plateDark)
    ..box(1, 1, w - 2, h - 2, fill)
    ..hline(1, w - 2, 1, rim);
  // (Corners cut.)
  for (final (x, y) in [(0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)]) {
    p.set(x, y, 0);
  }
  return p;
}

/// A trouble lamp: a plate with a status picture on it, lit, or dark
/// with the picture in grey.
Px _lamp(List<String> grid, bool lit) {
  final p = _panel(16, 16, fill: lit ? 0xFF3A2430 : _plate);
  final icon = Px(12, 12);
  final w = grid.fold(0, (m, r) => r.length > m ? r.length : m);
  icon.stamp(grid, iconInks, (12 - w) ~/ 2, (12 - grid.length) ~/ 2);
  if (!lit) {
    for (var i = 0; i < icon.px.length; i++) {
      if (alphaOf(icon.px[i]) != 0) icon.px[i] = _off;
    }
  } else {
    icon.outline(iconInk);
  }
  return p..paste(icon, 2, 2);
}

/// A vehicle weapon slot, 40 x 14: a socket on the left for the slot's
/// picture, a window on the right for the shells left (a game draws its
/// own digits there).
Px _slot(String state) {
  final picked = state == 'picked';
  final p = _panel(
    40,
    14,
    fill: picked ? 0xFF1E4A40 : _plate,
    rim: picked ? 0xFF6EE0B0 : _plateLit,
  );
  // (The socket.)
  p
    ..box(2, 3, 12, 11, _plateDark)
    ..box(3, 4, 11, 10, state == 'empty' ? 0xFF22222C : 0xFF8E96A6);
  if (state != 'empty') {
    // (A barrel in it.)
    p
      ..box(4, 6, 10, 8, 0xFF4E5462)
      ..hline(4, 10, 6, 0xFFD0D6E0);
  }
  // (The window.)
  p
    ..box(15, 3, 37, 11, _plateDark)
    ..box(16, 4, 36, 10, 0xFF12221E);
  if (state == 'empty') {
    for (final x in [19, 25, 31]) {
      p.hline(x, x + 3, 7, 0xFF2E5A4A);
    }
  }
  if (state == 'broken') {
    // (A red stroke across the socket.)
    for (var i = 0; i < 9; i++) {
      p
        ..set(3 + i, 4 + (i * 6) ~/ 8, 0xFFEE3E3E)
        ..set(3 + i, 5 + (i * 6) ~/ 8, 0xFF9A2028);
    }
    p.box(16, 4, 36, 10, 0xFF2A1218);
  }
  return p;
}

const _tagGrids = <String, List<String>>{
  // On foot: a walking figure.
  'on_foot': [
    '......ww......',
    '.....wwww.....',
    '......ww......',
    '.....llll.....',
    '....llllll....',
    '...ll.ll.ll...',
    '...l..ll..l...',
    '......ll......',
    '.....llll.....',
    '.....l..l.....',
    '....ll..ll....',
    '....l....l....',
  ],
  // Driving: a tank from the side, gun to the left.
  'driving': [
    '..............',
    '.......eeee...',
    'gggggggeEEee..',
    '.......eeeee..',
    '..eeeeeeeeeee.',
    '.eEEEEEEEEEEe.',
    'eeeeeeeeeeeeee',
    'dkdkdkdkdkdkdd',
    'dgdgdgdgdgdgdd',
    '.dddddddddddd.',
  ],
};

const _faceGrids = <String, List<String>>{
  // A person: a skull-like mask, for any enemy on two legs.
  'person': [
    '...wwwwww...',
    '..wwwwwwww..',
    '.wwwwwwwwww.',
    '.wkkwwwwkkw.',
    '.wkkwwwwkkw.',
    '.wwwwkkwwww.',
    '..wwwwwwww..',
    '..wkwkwkww..',
    '..wwwwwwww..',
    '...llllll...',
  ],
  // A beast: ears, eyes, fangs.
  'beast': [
    '.n........n.',
    '.nn......nn.',
    '.nNnnnnnnNn.',
    '.nnnnnnnnnn.',
    '.nyknnnnykn.',
    '.nnnnnnnnnn.',
    '..nnnkknnn..',
    '..nwnnnnwn..',
    '...wnnnnw...',
    '....nnnn....',
  ],
  // A machine: a boxy head, one red eye, a grille.
  'machine': [
    '.....gg.....',
    '.gggggggggg.',
    '.gllllllllg.',
    '.glkkkkkklg.',
    '.glkrrkkklg.',
    '.glkrrkkklg.',
    '.glkkkkkklg.',
    '.gllllllllg.',
    '.gdgdgdgdgg.',
    '.gggggggggg.',
  ],
  // A vehicle: a tank seen head on, its gun pointing at you.
  'vehicle': [
    '....oooo....',
    '...oOOOOo...',
    '...oOkkOo...',
    '...oOkkOo...',
    '.oooooooooo.',
    '.oOOOOOOOOo.',
    'kkkoooooookk',
    'kdkoyoooyokd',
    'kkkooooookkk',
    'kdk......kdk',
  ],
  // A boss: a crowned skull.
  'boss': [
    '.y..y..y..y.',
    '.yyyyyyyyyy.',
    '.yYYYYYYYYy.',
    '..rrrrrrrr..',
    '.rrrrrrrrrr.',
    '.rkkrrrrkkr.',
    '.rkkrrrrkkr.',
    '.rrrrkkrrrr.',
    '..rkrkrkrr..',
    '...RRRRRR...',
  ],
};

/// A turn-order face on its plate, 16 x 16.
Px _face(List<String> grid) {
  final p = _panel(16, 16, fill: 0xFF3A1E2A, rim: 0xFF7A3A4A);
  final icon = Px(14, 14);
  final w = grid.fold(0, (m, r) => r.length > m ? r.length : m);
  icon
    ..stamp(
      grid,
      {...iconInks, 'O': 0xFFB05A1A},
      (14 - w) ~/ 2,
      (14 - grid.length) ~/ 2,
    )
    ..outline(iconInk);
  return p..paste(icon, 1, 1);
}

/// The battle and vehicle pieces (their own colours, the same in every
/// theme).
List<UiPiece> battlePieces() {
  UiPiece one(String id, String group, Px p, String about) =>
      UiPiece(id: id, group: group, frames: [p], about: about);
  const lamps = ['burn', 'acid', 'poison', 'stun', 'down'];
  List<String> lampGrid(String id) => battleStatusGrids[id] ?? statusGrids[id]!;
  const slots = ['empty', 'loaded', 'picked', 'broken'];
  return [
    for (final MapEntry(key: id, value: g) in battleCommandGrids.entries)
      one(
        // (screens.dart has an envelope of its own, `icon_mail`.)
        id == 'mail' ? 'icon_mail_2' : 'icon_$id',
        'Icons',
        _grid(g, 16),
        'Menu command: ${id.replaceAll('_', ' ')}',
      ),
    for (final MapEntry(key: id, value: g) in battleItemKindGrids.entries)
      one(
        'kind_$id',
        'Item kinds',
        _grid(g, 16),
        'Kind of item: ${id.replaceAll('_', ' ')}',
      ),
    for (final MapEntry(key: id, value: g) in battleStatusGrids.entries)
      one(
        // (screens2.dart draws all of these but `down` its own way.)
        id == 'down' ? 'status_down' : 'status_${id}_2',
        'Status',
        _grid(g, 12),
        'Status: ${id.replaceAll('_', ' ')}',
      ),
    UiPiece(
      id: 'trouble_lamps',
      group: 'Battle',
      kind: UiKind.variants,
      frames: [
        for (final id in lamps) ...[
          _lamp(lampGrid(id), false),
          _lamp(lampGrid(id), true),
        ],
      ],
      frameNames: [
        for (final id in lamps) ...['${id}_off', '${id}_on'],
      ],
      about:
          'A row of trouble lamps for a vehicle or a fighter: fire, acid, '
          'poison, stun, down; each dark or lit',
    ),
    UiPiece(
      id: 'weapon_slot',
      group: 'Battle',
      kind: UiKind.variants,
      frames: [for (final s in slots) _slot(s)],
      frameNames: slots,
      about:
          'A vehicle weapon slot: a socket for its picture and a window '
          'for the shells left (draw digits_hud in the window, 21 x 7 '
          'dots at 16, 4)',
    ),
    UiPiece(
      id: 'ride_tag',
      group: 'Battle',
      kind: UiKind.variants,
      frames: [for (final g in _tagGrids.values) _grid(g, 16)],
      frameNames: _tagGrids.keys.toList(),
      about: 'Whether a fighter is on foot or driving',
    ),
    UiPiece(
      id: 'turn_faces',
      group: 'Battle',
      kind: UiKind.variants,
      frames: [for (final g in _faceGrids.values) _face(g)],
      frameNames: _faceGrids.keys.toList(),
      about:
          'Faces for enemies in the turn order: person, beast, machine, '
          'vehicle, boss',
    ),
  ];
}
