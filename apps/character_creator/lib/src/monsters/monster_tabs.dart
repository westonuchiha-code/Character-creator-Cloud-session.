import 'package:character_kit/facet.dart' show FacetLook;
import 'package:material_ui/material_ui.dart';
import 'package:monster_kit/monster_kit.dart';

import '../rows.dart';
import 'monster_controller.dart';
import 'monster_render.dart';

/// What a monster page needs: the monster, how to change it, the look its
/// pictures are drawn in and what draws them, and the move on show.
class MonsterCtx {
  MonsterCtx(
    this.controller,
    this.look,
    this.thumbs, {
    this.move = 'idle',
    this.onMove,
  });
  final MonsterController controller;
  final FacetLook look;
  final MonsterThumbs thumbs;

  /// The move the preview plays, and how to play another.
  final String move;
  final ValueChanged<String>? onMove;

  MonsterDesign get d => controller.design;
  MonsterType get type => controller.type;
  void set(MonsterDesign next, {String? group}) =>
      controller.set(next, group: group);
}

/// One page of a category: its name, the camera shot it opens on (see
/// [monsterShots]), its rows.
class MonsterPage {
  const MonsterPage(this.label, this.view, this.rows);
  final String label, view;
  final List<PageRow> Function(MonsterCtx ctx) rows;
}

/// A category of the top bar, with its pages; [areas]: the monster_kit
/// areas "shuffle" changes here (none: it plays a move at random).
class MonsterCategory {
  const MonsterCategory(this.id, this.label, this.icon, this.pages, this.areas);
  final String id, label;
  final IconData icon;
  final List<MonsterPage> pages;
  final List<String> areas;
}

/// The categories of [t]'s monster (each kind has its own body, so its
/// own pages).
List<MonsterCategory> monsterCategoriesOf(MonsterType t) => switch (t.id) {
  'bat' => batCategories,
  'rat' => ratCategories,
  'dog' => dogCategories,
  'cat' => catCategories,
  'slime' => slimeCategories,
  'scorpionCrab' => scorpionCrabCategories,
  'mushroom' => mushroomCategories,
  'fairy' => fairyCategories,
  'junkApe' => junkApeCategories,
  'junkSnake' => junkSnakeCategories,
  'junkBird' => junkBirdCategories,
  'junkCat' => junkCatCategories,
  'junkDog' => junkDogCategories,
  _ => monsterCategories,
};

/// The Monster Creator's categories for the junkyard bird (a boss): its
/// swappable parts, its paints and its moves.
final List<MonsterCategory> junkBirdCategories = [
  MonsterCategory(
    'parts',
    'Parts',
    Icons.build_outlined,
    [
      MonsterPage(
        'Parts',
        'full',
        (c) => [
          _kind(c),
          ?_slot(c, 'tips', 'full'),
          ?_slot(c, 'crest', 'face'),
          ?_slot(c, 'wear', 'full'),
        ],
      ),
    ],
    const ['parts'],
  ),
  MonsterCategory(
    'colours',
    'Colours',
    Icons.palette_outlined,
    [
      MonsterPage('Colourway', 'full', (c) => _colourway(c)),
      MonsterPage(
        'Colours',
        'full',
        (c) => [for (final ch in c.type.channels) _channel(c, ch)],
      ),
    ],
    const ['colours'],
  ),
  MonsterCategory('moves', 'Moves', Icons.directions_run, [
    MonsterPage('Moves', 'moves', _moves),
  ], const []),
];

/// The Monster Creator's categories for the junkyard snake (a boss): its
/// swappable parts, its paints and its moves.
final List<MonsterCategory> junkSnakeCategories = [
  MonsterCategory(
    'parts',
    'Parts',
    Icons.build_outlined,
    [
      MonsterPage(
        'Parts',
        'full',
        (c) => [
          _kind(c),
          ?_slot(c, 'hood', 'full'),
          ?_slot(c, 'tail', 'back'),
          ?_slot(c, 'wear', 'full'),
        ],
      ),
    ],
    const ['parts'],
  ),
  MonsterCategory(
    'colours',
    'Colours',
    Icons.palette_outlined,
    [
      MonsterPage('Colourway', 'full', (c) => _colourway(c)),
      MonsterPage(
        'Colours',
        'full',
        (c) => [for (final ch in c.type.channels) _channel(c, ch)],
      ),
    ],
    const ['colours'],
  ),
  MonsterCategory('moves', 'Moves', Icons.directions_run, [
    MonsterPage('Moves', 'moves', _moves),
  ], const []),
];

/// The Monster Creator's categories for the junkyard ape (a boss): its
/// swappable parts, its three paints and its moves.
final List<MonsterCategory> junkApeCategories = [
  MonsterCategory(
    'parts',
    'Parts',
    Icons.build_outlined,
    [
      MonsterPage(
        'Back',
        'back',
        (c) => [?_slot(c, 'spine', 'back'), ?_slot(c, 'stacks', 'back')],
      ),
      MonsterPage(
        'Arms',
        'fists',
        (c) => [?_slot(c, 'shoulders', 'full'), ?_slot(c, 'knuckles', 'fists')],
      ),
      MonsterPage('Head', 'face', (c) => [?_slot(c, 'teeth', 'face')]),
      MonsterPage('Wear', 'full', (c) => [?_slot(c, 'wear', 'full')]),
    ],
    const ['parts'],
  ),
  MonsterCategory(
    'colours',
    'Colours',
    Icons.palette_outlined,
    [
      MonsterPage('Colourway', 'full', (c) => [_kind(c), ..._colourway(c)]),
      MonsterPage(
        'Colours',
        'full',
        (c) => [for (final ch in c.type.channels) _channel(c, ch)],
      ),
    ],
    const ['colours'],
  ),
  MonsterCategory('moves', 'Moves', Icons.directions_run, [
    MonsterPage('Moves', 'moves', _moves),
  ], const []),
];

/// The Monster Creator's categories for the junkyard dog: its swappable
/// parts, its three paints and its moves.
final List<MonsterCategory> junkDogCategories = [
  MonsterCategory(
    'parts',
    'Parts',
    Icons.build_outlined,
    [
      MonsterPage(
        'Head',
        'face',
        (c) => [?_slot(c, 'ears', 'face'), ?_slot(c, 'collar', 'face')],
      ),
      MonsterPage('Tail', 'back', (c) => [?_slot(c, 'tail', 'back')]),
      MonsterPage('Wear', 'full', (c) => [?_slot(c, 'wear', 'full')]),
    ],
    const ['parts'],
  ),
  MonsterCategory(
    'colours',
    'Colours',
    Icons.palette_outlined,
    [
      MonsterPage('Colourway', 'full', (c) => [_kind(c), ..._colourway(c)]),
      MonsterPage(
        'Colours',
        'full',
        (c) => [for (final ch in c.type.channels) _channel(c, ch)],
      ),
    ],
    const ['colours'],
  ),
  MonsterCategory('moves', 'Moves', Icons.directions_run, [
    MonsterPage('Moves', 'moves', _moves),
  ], const []),
];

/// The Monster Creator's categories for the junkyard cat: its swappable
/// parts, its three paints and headlamps, and its moves.
final List<MonsterCategory> junkCatCategories = [
  MonsterCategory(
    'parts',
    'Parts',
    Icons.build_outlined,
    [
      MonsterPage('Head', 'face', (c) => [?_slot(c, 'ears', 'face')]),
      MonsterPage('Tail', 'back', (c) => [?_slot(c, 'tail', 'back')]),
      MonsterPage('Wear', 'full', (c) => [?_slot(c, 'wear', 'full')]),
    ],
    const ['parts'],
  ),
  MonsterCategory(
    'colours',
    'Colours',
    Icons.palette_outlined,
    [
      MonsterPage('Colourway', 'full', (c) => [_kind(c), ..._colourway(c)]),
      MonsterPage(
        'Colours',
        'full',
        (c) => [for (final ch in c.type.channels) _channel(c, ch)],
      ),
    ],
    const ['colours'],
  ),
  MonsterCategory('moves', 'Moves', Icons.directions_run, [
    MonsterPage('Moves', 'moves', _moves),
  ], const []),
];

/// The Monster Creator's categories for a walking mushroom: its cap,
/// stem, legs, arms, face and extras all swap with each other.
final List<MonsterCategory> mushroomCategories = [
  MonsterCategory(
    'cap',
    'Cap',
    Icons.beach_access_outlined,
    [
      MonsterPage(
        'Cap',
        'cap',
        (c) => [
          _kind(c),
          ?_slot(c, 'cap', 'full'),
          ?_slot(c, 'pattern', 'cap'),
        ],
      ),
      MonsterPage('Underside', 'under', (c) => [?_slot(c, 'under', 'under')]),
      MonsterPage(
        'Sizes',
        'full',
        (c) => [
          ?_slider(c, 'capSize'),
          ?_slider(c, 'capHeight'),
          ?_slider(c, 'capTilt'),
        ],
      ),
    ],
    const ['cap'],
  ),
  MonsterCategory(
    'body',
    'Stem',
    Icons.egg_outlined,
    [
      MonsterPage(
        'Stem',
        'full',
        (c) => [
          ?_slot(c, 'stem', 'full'),
          ?_slider(c, 'size'),
          ?_slider(c, 'stemHeight'),
          ?_slider(c, 'stemWidth'),
        ],
      ),
    ],
    const ['body'],
  ),
  MonsterCategory(
    'face',
    'Face',
    Icons.face_outlined,
    [
      MonsterPage(
        'Face',
        'face',
        (c) => [
          ?_slot(c, 'eyes', 'face'),
          ?_slot(c, 'mouth', 'face'),
          // (Its own eyes, or those all over its cap.)
          if (_has(c, 'eyes') || c.d.parts['topper'] == 'eyes')
            ?_slider(c, 'eyeSize'),
        ],
      ),
    ],
    const ['face'],
  ),
  MonsterCategory(
    'arms',
    'Arms',
    Icons.back_hand_outlined,
    [
      MonsterPage(
        'Arms',
        'arms',
        (c) => [
          ?_slot(c, 'arms', 'arms'),
          if (_has(c, 'arms')) ?_slider(c, 'armLength'),
        ],
      ),
    ],
    const ['arms'],
  ),
  MonsterCategory(
    'legs',
    'Legs',
    Icons.directions_walk,
    [
      MonsterPage(
        'Legs',
        'legs',
        (c) => [
          ?_slot(c, 'legCount', 'full'),
          ?_slot(c, 'legs', 'legs'),
          ?_slider(c, 'legLength'),
          ?_slider(c, 'legThickness'),
        ],
      ),
    ],
    const ['legs'],
  ),
  MonsterCategory(
    'extras',
    'Extras',
    Icons.auto_awesome_outlined,
    [
      MonsterPage(
        'Extras',
        'full',
        (c) => [
          ?_slot(c, 'ring', 'full'),
          ?_slot(c, 'drips', 'cap'),
          ?_slot(c, 'topper', 'cap'),
          ?_slot(c, 'thorns', 'full'),
          ?_slot(c, 'growth', 'full'),
          ?_slot(c, 'glow', 'under'),
        ],
      ),
    ],
    const ['extras'],
  ),
  poisonElementCategory,
  MonsterCategory(
    'colours',
    'Colours',
    Icons.palette_outlined,
    [
      const MonsterPage('Colourway', 'full', _colourway),
      MonsterPage(
        'Colours',
        'full',
        (c) => [
          for (final ch in c.type.channels)
            // (The glow's colour shows on one that glows.)
            if (!_elementColour(c, ch.id) &&
                (ch.id != 'glow' || _has(c, 'glow')))
              _channel(c, ch),
        ],
      ),
    ],
    const ['colours'],
  ),
  MonsterCategory('moves', 'Moves', Icons.directions_run, [
    MonsterPage('Moves', 'moves', _moves),
  ], const []),
];

/// The Monster Creator's categories for a fairy: her face, wings, body and
/// clothes.
final List<MonsterCategory> fairyCategories = [
  MonsterCategory(
    'head',
    'Head',
    Icons.face_outlined,
    [
      MonsterPage(
        'Face',
        'face',
        (c) => [
          _kind(c),
          ?_slot(c, 'face', 'face'),
          ?_slot(c, 'eyes', 'face'),
          ?_slot(c, 'ears', 'face'),
          ?_slider(c, 'head'),
        ],
      ),
      MonsterPage(
        'Hair and horns',
        'crown',
        (c) => [
          ?_slot(c, 'hair', 'crown'),
          ?_slot(c, 'crown', 'crown'),
          if (_has(c, 'crown')) ?_slider(c, 'crown'),
        ],
      ),
    ],
    const ['head'],
  ),
  MonsterCategory(
    'wings',
    'Wings',
    Icons.flutter_dash_outlined,
    [
      MonsterPage(
        'Wings',
        'back',
        (c) => [
          ?_slot(c, 'wings', 'back'),
          ?_slot(c, 'wingSkin', 'back'),
          ?_slot(c, 'wingWear', 'back'),
          ?_slider(c, 'wings'),
        ],
      ),
    ],
    const ['wings'],
  ),
  MonsterCategory(
    'body',
    'Body',
    Icons.accessibility_new,
    [
      MonsterPage('Skin', 'full', (c) => [?_slot(c, 'skin', 'full')]),
      MonsterPage(
        'Clothes',
        'full',
        (c) => [
          ?_slot(c, 'clothes', 'full'),
          ?_slot(c, 'skirt', 'full'),
          ?_slot(c, 'clothWear', 'full'),
        ],
      ),
      MonsterPage(
        'Worn',
        'full',
        (c) => [?_slot(c, 'neck', 'full'), ?_slot(c, 'belt', 'full')],
      ),
      MonsterPage(
        'Hands, legs and tail',
        'side',
        (c) => [
          ?_slot(c, 'hands', 'full'),
          ?_slot(c, 'legs', 'full'),
          ?_slot(c, 'tail', 'side'),
        ],
      ),
      MonsterPage(
        'Sizes',
        'full',
        (c) => [?_slider(c, 'size'), ?_slider(c, 'build'), ?_slider(c, 'legs')],
      ),
    ],
    const ['body'],
  ),
  MonsterCategory(
    'colours',
    'Colours',
    Icons.palette_outlined,
    [
      const MonsterPage('Colourway', 'full', _colourway),
      MonsterPage(
        'Colours',
        'full',
        (c) => [
          for (final ch in c.type.channels)
            if (_fairyShows(c, ch.id)) _channel(c, ch),
        ],
      ),
    ],
    const ['colours'],
  ),
  MonsterCategory('moves', 'Moves', Icons.directions_run, [
    MonsterPage('Moves', 'moves', _moves),
  ], const []),
];

/// Whether a fairy's colour [channel] shows on her as she is.
bool _fairyShows(MonsterCtx c, String channel) => switch (channel) {
  'hair' =>
    _has(c, 'hair') ||
        const {'lion', 'fox', 'plume'}.contains(c.d.parts['tail']) ||
        c.d.parts['hands'] == 'fur' ||
        c.d.parts['face'] == 'beast' ||
        const {'faun', 'bird'}.contains(c.d.parts['legs']),
  _ => true,
};

/// The Monster Creator's categories for a scorpion / crab: every part
/// swaps with every other (a crab's shell with a scorpion's tail...).
final List<MonsterCategory> scorpionCrabCategories = [
  MonsterCategory(
    'body',
    'Shell & back',
    Icons.shield_outlined,
    [
      MonsterPage(
        'Shell',
        'full',
        (c) => [
          _kind(c),
          ?_slot(c, 'shell', 'full'),
          ?_slot(c, 'back', 'body'),
          ?_slot(c, 'plates', 'body'),
        ],
      ),
      MonsterPage('Markings', 'top', (c) => [?_slot(c, 'pattern', 'top')]),
      MonsterPage(
        'Sizes',
        'side',
        (c) => [
          ?_slider(c, 'size'),
          ?_slider(c, 'shell'),
          // (A crab's is tucked under it.)
          if (c.d.parts['back'] != 'tucked') ?_slider(c, 'back'),
        ],
      ),
    ],
    const ['body'],
  ),
  MonsterCategory(
    'claws',
    'Claws',
    Icons.back_hand_outlined,
    [
      MonsterPage(
        'Claws',
        'claws',
        (c) => [
          ?_slot(c, 'claws', 'claws'),
          if (_has(c, 'claws')) ?_slot(c, 'clawHold', 'claws'),
        ],
      ),
      MonsterPage(
        'Sizes',
        'claws',
        (c) => [
          if (_has(c, 'claws')) ...[
            ?_slider(c, 'clawSize'),
            ?_slider(c, 'armLength'),
          ] else
            NoteRow('It has no claws: pick some on the Claws page.'),
        ],
      ),
    ],
    const ['claws'],
  ),
  MonsterCategory(
    'tail',
    'Tail',
    Icons.gesture,
    [
      MonsterPage(
        'Tail',
        'tail',
        (c) => [
          ?_slot(c, 'tail', 'tail'),
          if (_has(c, 'tail')) ...[
            // (A thread or a spike has no tip of its own.)
            if (const {'curled', 'straight'}.contains(c.d.parts['tail']))
              ?_slot(c, 'tailTip', 'tail'),
            ?_slider(c, 'tailLength'),
            ?_slider(c, 'tailThickness'),
          ],
        ],
      ),
    ],
    const ['tail'],
  ),
  MonsterCategory(
    'legs',
    'Legs',
    Icons.pest_control_outlined,
    [
      MonsterPage(
        'Legs',
        'full',
        (c) => [
          ?_slot(c, 'legCount', 'full'),
          ?_slot(c, 'legType', 'side'),
          ?_slot(c, 'stance', 'side'),
        ],
      ),
      MonsterPage(
        'Leg look',
        'side',
        (c) => [
          ?_slot(c, 'legMarks', 'side'),
          ..._legFinish(c),
          ?_slider(c, 'legLength'),
          ?_slider(c, 'legThickness'),
        ],
      ),
    ],
    const ['legs'],
  ),
  MonsterCategory(
    'head',
    'Eyes, jaws & feelers',
    Icons.visibility_outlined,
    [
      MonsterPage(
        'Eyes',
        'face',
        (c) => [
          ?_slot(c, 'eyes', 'face'),
          ?_slot(c, 'eyeLook', 'face'),
          ?_slot(c, 'feelers', 'face'),
        ],
      ),
      MonsterPage('Jaws', 'face', (c) => [?_slot(c, 'jaws', 'face')]),
    ],
    const ['head'],
  ),
  waterElementCategory,
  MonsterCategory(
    'colours',
    'Colours',
    Icons.palette_outlined,
    [
      const MonsterPage('Colourway', 'full', _colourway),
      MonsterPage(
        'Colours',
        'full',
        (c) => [
          for (final ch in c.type.channels)
            if (!_elementColour(c, ch.id)) _channel(c, ch),
        ],
      ),
    ],
    const ['colours'],
  ),
  MonsterCategory('moves', 'Moves', Icons.directions_run, [
    MonsterPage('Moves', 'moves', _moves),
  ], const []),
];

/// The Monster Creator's categories for a spider.
final List<MonsterCategory> monsterCategories = [
  MonsterCategory(
    'body',
    'Body',
    Icons.egg_outlined,
    [
      MonsterPage(
        'Shape',
        'full',
        (c) => [
          _kind(c),
          ?_slot(c, 'carapace', 'full'),
          ?_slot(c, 'waist', 'side'),
          ?_slot(c, 'abdomen', 'full'),
          ?_slot(c, 'fan', 'back'),
          ?_slot(c, 'hair', 'full'),
        ],
      ),
      MonsterPage(
        'Sizes',
        'side',
        (c) => [
          ?_slider(c, 'size'),
          ?_slider(c, 'carapace'),
          ?_slider(c, 'abdomen'),
        ],
      ),
      MonsterPage(
        'Markings',
        'top',
        (c) => [?_slot(c, 'carapaceMark', 'top'), ?_slot(c, 'pattern', 'top')],
      ),
    ],
    const ['body'],
  ),
  MonsterCategory(
    'legs',
    'Legs',
    Icons.pest_control_outlined,
    [
      MonsterPage(
        'Legs',
        'full',
        (c) => [
          ?_slot(c, 'legCount', 'full'),
          ?_slot(c, 'legType', 'side'),
          ?_slot(c, 'frontLegs', 'full'),
          ?_slot(c, 'stance', 'side'),
        ],
      ),
      MonsterPage(
        'Leg look',
        'side',
        (c) => [
          ?_slot(c, 'legMarks', 'side'),
          ?_slot(c, 'legFinish', 'side'),
          ?_slider(c, 'legLength'),
          ?_slider(c, 'legThickness'),
        ],
      ),
    ],
    const ['legs'],
  ),
  MonsterCategory(
    'head',
    'Eyes & jaws',
    Icons.visibility_outlined,
    [
      MonsterPage(
        'Eyes',
        'face',
        (c) => [?_slot(c, 'eyes', 'face'), ?_slot(c, 'eyeLook', 'face')],
      ),
      MonsterPage(
        'Jaws',
        'face',
        (c) => [
          ?_slot(c, 'jaws', 'face'),
          ?_slider(c, 'jaws'),
          ?_slot(c, 'palps', 'face'),
        ],
      ),
    ],
    const ['head'],
  ),
  MonsterCategory(
    'colours',
    'Colours',
    Icons.palette_outlined,
    [
      const MonsterPage('Colourway', 'full', _colourway),
      MonsterPage(
        'Colours',
        'full',
        (c) => [for (final ch in c.type.channels) _channel(c, ch)],
      ),
    ],
    const ['colours'],
  ),
  MonsterCategory('moves', 'Moves', Icons.directions_run, [
    MonsterPage('Moves', 'full', _moves),
  ], const []),
];

/// The Monster Creator's categories for a bat.
final List<MonsterCategory> batCategories = [
  MonsterCategory(
    'head',
    'Head',
    Icons.face_outlined,
    [
      MonsterPage(
        'Head',
        'face',
        (c) => [
          _kind(c),
          ?_slot(c, 'head', 'face'),
          ?_slot(c, 'eyes', 'face'),
          ?_slot(c, 'eyeLook', 'face'),
        ],
      ),
      MonsterPage(
        'Ears & nose',
        'face',
        (c) => [
          ?_slot(c, 'ears', 'face'),
          ?_slot(c, 'tragus', 'face'),
          ?_slot(c, 'nose', 'face'),
          ?_slot(c, 'teeth', 'face'),
        ],
      ),
      MonsterPage(
        'Sizes',
        'face',
        (c) => [
          ?_slider(c, 'head'),
          ?_slider(c, 'ears'),
          ?_slider(c, 'nose'),
          if (_has(c, 'teeth')) ?_slider(c, 'fangs'),
        ],
      ),
    ],
    const ['head'],
  ),
  MonsterCategory(
    'wings',
    'Wings',
    Icons.flight_outlined,
    [
      MonsterPage(
        'Wings',
        'top',
        (c) => [
          ?_slot(c, 'wingShape', 'top'),
          ?_slot(c, 'wingEdge', 'top'),
          ?_slot(c, 'thumb', 'top'),
          ?_slider(c, 'size'),
          ?_slider(c, 'wingWidth'),
        ],
      ),
      MonsterPage(
        'Wing look',
        'top',
        (c) => [?_slot(c, 'membraneLook', 'top'), ?_slot(c, 'membrane', 'top')],
      ),
    ],
    const ['wings'],
  ),
  MonsterCategory(
    'body',
    'Body',
    Icons.pets_outlined,
    [
      MonsterPage(
        'Body',
        'side',
        (c) => [
          ?_slot(c, 'build', 'side'),
          ?_slot(c, 'fur', 'side'),
          ?_slot(c, 'furLook', 'top'),
        ],
      ),
      MonsterPage(
        'Tail & feet',
        'back',
        (c) => [?_slot(c, 'tail', 'back'), ?_slot(c, 'feet', 'back')],
      ),
      MonsterPage(
        'Sizes',
        'side',
        (c) => [
          ?_slider(c, 'body'),
          ?_slider(c, 'legs'),
          if (_has(c, 'tail')) ?_slider(c, 'tail'),
        ],
      ),
    ],
    const ['body'],
  ),
  MonsterCategory(
    'colours',
    'Colours',
    Icons.palette_outlined,
    [
      const MonsterPage('Colourway', 'full', _colourway),
      MonsterPage(
        'Colours',
        'full',
        (c) => [for (final ch in c.type.channels) _channel(c, ch)],
      ),
    ],
    const ['colours'],
  ),
  MonsterCategory('moves', 'Moves', Icons.directions_run, [
    MonsterPage('Moves', 'moves', _moves),
  ], const []),
];

/// The Monster Creator's categories for a rat.
final List<MonsterCategory> ratCategories = [
  MonsterCategory(
    'head',
    'Head',
    Icons.face_outlined,
    [
      MonsterPage(
        'Head',
        'face',
        (c) => [
          _kind(c),
          ?_slot(c, 'head', 'face'),
          ?_slot(c, 'nose', 'face'),
          ?_slot(c, 'eyes', 'face'),
          ?_slot(c, 'eyeLook', 'face'),
        ],
      ),
      MonsterPage(
        'Ears & teeth',
        'face',
        (c) => [
          ?_slot(c, 'ears', 'face'),
          ?_slot(c, 'teeth', 'face'),
          ?_slot(c, 'whiskers', 'face'),
        ],
      ),
      MonsterPage(
        'Sizes',
        'face',
        (c) => [
          ?_slider(c, 'head'),
          ?_slider(c, 'ears'),
          ?_slider(c, 'whiskers'),
          ?_slider(c, 'teeth'),
        ],
      ),
    ],
    const ['head'],
  ),
  MonsterCategory(
    'body',
    'Body',
    Icons.pets_outlined,
    [
      MonsterPage(
        'Body',
        'side',
        (c) => [?_slot(c, 'build', 'side'), ?_slot(c, 'coat', 'side')],
      ),
      MonsterPage(
        'Markings',
        'top',
        (c) => [?_slot(c, 'marking', 'top'), ?_slot(c, 'furLook', 'top')],
      ),
      MonsterPage(
        'Sizes',
        'side',
        (c) => [?_slider(c, 'size'), ?_slider(c, 'body')],
      ),
    ],
    const ['body'],
  ),
  MonsterCategory(
    'tail',
    'Legs & tail',
    Icons.gesture,
    [
      MonsterPage(
        'Legs',
        'side',
        (c) => [?_slot(c, 'legs', 'side'), ?_slider(c, 'legs')],
      ),
      MonsterPage(
        'Tail',
        'back',
        (c) => [
          ?_slot(c, 'tail', 'back'),
          if (_has(c, 'tail')) ...[
            ?_slot(c, 'tailLook', 'back'),
            ?_slider(c, 'tail'),
          ],
        ],
      ),
    ],
    const ['tail'],
  ),
  MonsterCategory(
    'colours',
    'Colours',
    Icons.palette_outlined,
    [
      const MonsterPage('Colourway', 'full', _colourway),
      MonsterPage(
        'Colours',
        'full',
        (c) => [for (final ch in c.type.channels) _channel(c, ch)],
      ),
    ],
    const ['colours'],
  ),
  MonsterCategory('moves', 'Moves', Icons.directions_run, [
    MonsterPage('Moves', 'moves', _moves),
  ], const []),
];

/// The Monster Creator's categories for a dog, and for a cat: the same
/// pages, each kind's own options on them.
final List<MonsterCategory> dogCategories = [
  MonsterCategory(
    'head',
    'Head',
    Icons.face_outlined,
    [
      MonsterPage(
        'Head',
        'face',
        (c) => [_kind(c), ?_slot(c, 'head', 'face'), ?_slot(c, 'eyes', 'face')],
      ),
      MonsterPage('Ears', 'face', (c) => [?_slot(c, 'ears', 'face')]),
      MonsterPage(
        'Sizes',
        'face',
        (c) => [
          ?_slider(c, 'head'),
          ?_slider(c, 'muzzle'),
          ?_slider(c, 'ears'),
          ?_slider(c, 'neck'),
        ],
      ),
    ],
    const ['head'],
  ),
  MonsterCategory(
    'body',
    'Body',
    Icons.pets_outlined,
    [
      MonsterPage(
        'Body',
        'side',
        (c) => [?_slot(c, 'build', 'side'), ?_slot(c, 'coat', 'side')],
      ),
      MonsterPage(
        'Markings',
        'full',
        (c) => [?_slot(c, 'pattern', 'full'), ?_slot(c, 'points', 'full')],
      ),
      MonsterPage('Collar', 'face', (c) => [?_slot(c, 'collar', 'full')]),
      MonsterPage(
        'Sizes',
        'side',
        (c) => [
          ?_slider(c, 'size'),
          ?_slider(c, 'bulk'),
          ?_slider(c, 'length'),
          ?_slider(c, 'muscle'),
        ],
      ),
    ],
    const ['body'],
  ),
  MonsterCategory(
    'tail',
    'Legs & tail',
    Icons.gesture,
    [
      MonsterPage(
        'Legs',
        'side',
        (c) => [?_slider(c, 'legs'), ?_slider(c, 'paws')],
      ),
      MonsterPage(
        'Tail',
        'back',
        (c) => [?_slot(c, 'tail', 'back'), ?_slider(c, 'tail')],
      ),
    ],
    const ['tail'],
  ),
  electricElementCategory,
  MonsterCategory(
    'colours',
    'Colours',
    Icons.palette_outlined,
    [
      const MonsterPage('Colourway', 'full', _colourway),
      MonsterPage(
        'Colours',
        'full',
        (c) => [
          for (final ch in c.type.channels)
            // (A colour nothing on it wears says so instead.)
            if (_dogColourOff(c, ch.id) case final why?)
              ?(why.isEmpty ? null : NoteRow(why))
            else
              _channel(c, ch),
        ],
      ),
    ],
    const ['colours'],
  ),
  MonsterCategory('moves', 'Moves', Icons.directions_run, [
    MonsterPage('Moves', 'moves', _moves),
  ], const []),
];

/// A cat's: the dog's pages, and an element for it.
final List<MonsterCategory> catCategories = [
  for (final c in dogCategories)
    if (c.id == 'element') elementCategory else c,
];

/// The element of a monster that can have one (monster_kit's
/// elements.dart): its skin, its parts and the effect that stays on it,
/// each picked on its own.
final elementCategory = _element(Icons.local_fire_department_outlined);

/// Whether channel [id] is a colour of the element: on its own page, not
/// with the monster's. (A mushroom has a glow that is not one.)
bool _elementColour(MonsterCtx c, String id) => switch (id) {
  'elementGlow' || 'elementHot' || 'glowHot' || 'ore' => true,
  'glow' => c.type.channel('glowHot') != null,
  _ => false,
};

/// A poison one's.
final poisonElementCategory = _element(Icons.coronavirus_outlined);

/// A water one's.
final waterElementCategory = _element(Icons.water_drop_outlined);

/// An electric one's.
final electricElementCategory = _element(Icons.bolt_outlined);

MonsterCategory _element(IconData icon) => MonsterCategory(
  'element',
  'Element',
  icon,
  [
    MonsterPage('Skin', 'full', (c) => [?_slot(c, 'elementSkin', 'full')]),
    MonsterPage(
      'Parts',
      'full',
      (c) => [
        ?_slot(c, 'elementParts', 'full'),
        if (_has(c, 'elementParts')) ?_slider(c, 'elementSize'),
      ],
    ),
    MonsterPage('Effect', 'full', (c) => [?_slot(c, 'elementEffect', 'full')]),
    MonsterPage(
      'Colours',
      'full',
      (c) => [
        if (hasElement(c.d)) ...[
          for (final ch in c.type.channels)
            if (_elementColour(c, ch.id) && elementColourWorn(c.d, ch.id))
              _channel(c, ch),
          // (The others are still there to set, and say what they wait for.)
          if (c.type.channels.any(
            (ch) => _elementColour(c, ch.id) && !elementColourWorn(c.d, ch.id),
          ))
            NoteRow('Nothing on it wears these now, only other element parts:'),
          for (final ch in c.type.channels)
            if (_elementColour(c, ch.id) && !elementColourWorn(c.d, ch.id))
              _channel(c, ch),
        ] else
          NoteRow('It has no element: pick a skin, parts or an effect.'),
      ],
    ),
  ],
  const ['element'],
);

/// Whether a slime has nothing in the colour [id]: fat shows in flesh, gums
/// in a big mouth, veins on raised ones, flesh and a bloodshot eye.
bool _fleshColourOff(MonsterCtx c, String id) {
  final parts = c.d.parts;
  final skin = parts['surface'];
  final flesh = skin == 'meat' || skin == 'brain' || skin == 'raw';
  return switch (id) {
    'fat' => !flesh,
    'gum' => parts['mouth'] != 'maw',
    'vein' =>
      parts['veins'] != 'raised' &&
          parts['eyes'] != 'bloodshot' &&
          skin != 'brain' &&
          skin != 'raw',
    _ => false,
  };
}

/// The Monster Creator's categories for a slime.
final List<MonsterCategory> slimeCategories = [
  MonsterCategory(
    'body',
    'Body',
    Icons.bubble_chart_outlined,
    [
      MonsterPage(
        'Shape',
        'full',
        (c) => [
          _kind(c),
          ?_slot(c, 'shape', 'full'),
          ?_slot(c, 'surface', 'full'),
        ],
      ),
      MonsterPage(
        'Finish',
        'full',
        (c) => [
          ?_slot(c, 'finish', 'full'),
          ?_slot(c, 'base', 'side'),
          ?_slot(c, 'veins', 'full'),
        ],
      ),
      MonsterPage(
        'Sizes',
        'side',
        (c) => [
          ?_slider(c, 'size'),
          ?_slider(c, 'height'),
          ?_slider(c, 'width'),
        ],
      ),
    ],
    const ['body'],
  ),
  MonsterCategory(
    'face',
    'Face',
    Icons.face_outlined,
    [
      MonsterPage(
        'Face',
        'face',
        (c) => [?_slot(c, 'eyes', 'face'), ?_slot(c, 'mouth', 'face')],
      ),
      MonsterPage(
        'Sizes',
        'face',
        (c) => [
          ?_slider(c, 'face'),
          if (_has(c, 'eyes')) ?_slider(c, 'eyeSize'),
          // (One eye, eyes all over or on stalks are not a pair apart.)
          if (!const {
            'none',
            'cyclops',
            'bloodshot',
            'many',
            'stalks',
          }.contains(c.d.parts['eyes']))
            ?_slider(c, 'eyeGap'),
          ?_slider(c, 'mouthSize'),
        ],
      ),
    ],
    const ['face'],
  ),
  MonsterCategory(
    'extras',
    'Tendrils & top',
    Icons.gesture,
    [
      MonsterPage(
        'Tendrils',
        'full',
        (c) => [
          ?_slot(c, 'tendrils', 'full'),
          if (_has(c, 'tendrils')) ?_slider(c, 'tendrilLength'),
        ],
      ),
      MonsterPage('On top', 'full', (c) => [?_slot(c, 'top', 'full')]),
    ],
    const ['extras'],
  ),
  MonsterCategory(
    'inside',
    'Inside',
    Icons.blur_circular,
    [
      MonsterPage(
        'Inside',
        'inside',
        (c) => [
          ?_slot(c, 'inside', 'inside'),
          if (_has(c, 'inside')) ?_slot(c, 'digest', 'inside'),
          if (_has(c, 'inside')) ?_slot(c, 'skullJaw', 'inside'),
          if (_has(c, 'inside')) ?_slider(c, 'insideSize'),
        ],
      ),
    ],
    const ['inside'],
  ),
  electricElementCategory,
  MonsterCategory(
    'colours',
    'Colours',
    Icons.palette_outlined,
    [
      const MonsterPage('Colourway', 'full', _colourway),
      MonsterPage(
        'Colours',
        'full',
        (c) => [
          for (final ch in c.type.channels)
            // (An element's colours are on its own page.)
            if (!_elementColour(c, ch.id) && !_fleshColourOff(c, ch.id))
              _channel(c, ch),
        ],
      ),
    ],
    const ['colours'],
  ),
  MonsterCategory('moves', 'Moves', Icons.directions_run, [
    MonsterPage('Moves', 'moves', _moves),
  ], const []),
];

// ------------------------------------------------------------ helpers

/// A row choosing from [results]: left and right step through them (over
/// the ones that cannot be chosen), A opens a grid of pictures of the
/// monster with each one from [view]; a choice that cannot be chosen
/// shows why.
ChoiceRow _row(
  MonsterCtx ctx,
  String label,
  List<(String, MonsterDesign, bool, String?)> results, {
  required String view,
  String? id,
  List<String?>? tips,
}) => ChoiceRow(
  label,
  [
    for (final (i, (name, result, on, why)) in results.indexed)
      Choice(
        name,
        selected: on,
        tip: tips?[i],
        blocked: why == null ? null : () => why,
        pick: () => ctx.set(result),
        preview: why != null ? null : () => ctx.controller.startPreview(result),
        picture: () => MonsterThumb(
          thumbs: ctx.thumbs,
          design: result,
          view: view,
          look: ctx.look,
        ),
      ),
  ],
  id: id,
  endPreview: ctx.controller.endPreview,
);

ChoiceRow? _slot(MonsterCtx ctx, String id, String view) {
  final slot = ctx.type.slot(id);
  if (slot == null) return null;
  final d = ctx.d;
  final on = slot.valueIn(d);
  return _row(
    ctx,
    slot.label,
    [
      for (final o in slot.options)
        (
          o.label,
          slot.setIn(d, o.id),
          o.id == on,
          o.id == on ? null : slot.whyNot(d, o.id),
        ),
    ],
    tips: [
      for (final o in slot.options)
        o.note.isEmpty ? o.label : '${o.label} – ${o.note}',
    ],
    view: view,
    id: 'part:$id',
  );
}

/// Whether the monster has a part of [slot] at all (a tail, tendrils): what
/// changes that part is offered only then.
bool _has(MonsterCtx ctx, String slot) =>
    !const {'none', 'hidden', 'off'}.contains(ctx.d.parts[slot]);

/// Why the colour [channel] shows on nothing of this dog or cat (empty:
/// the row before says it); null when it shows.
String? _dogColourOff(MonsterCtx c, String channel) => switch (channel) {
  'points' when !_has(c, 'points') =>
    'It has no ${c.type.channel('points')!.label.toLowerCase()}: pick some '
        'on the Markings page (Body).',
  'collar' when !_has(c, 'collar') =>
    'It has no collar: pick one on the Collar page (Body).',
  'tag' when !_has(c, 'collar') => '',
  // (An element's colours are on its own page.)
  'glow' || 'glowHot' => '',
  'collar' when c.d.parts['collar'] == 'chain' =>
    'A chain collar is all metal: Tag and studs colours it.',
  _ => null,
};

NumberRow? _slider(MonsterCtx ctx, String id) {
  final s = ctx.type.slider(id);
  if (s == null) return null;
  return NumberRow(
    s.label,
    id: 'size:$id',
    value: s.valueIn(ctx.d),
    min: s.min,
    max: s.max,
    rest: s.start,
    steps: 20,
    format: (v) =>
        s.unit == 'm' ? '${v.toStringAsFixed(2)} m' : '${(v * 100).round()}%',
    onChanged: (v) => ctx.set(s.setIn(ctx.d, v), group: 'size $id'),
  );
}

ColourRow _channel(MonsterCtx ctx, MonsterChannel ch) {
  MonsterDesign with_(int? c) => c == null
      ? ctx.d
      : ctx.d.copyWith(colors: {...ctx.d.colors, ch.id: 0xFF000000 | c});
  return ColourRow(
    ch.label,
    id: 'colour:${ch.id}',
    value: ch.valueIn(ctx.d),
    palette: [for (final c in ch.swatches) ('', c)],
    onPick: (c) {
      if (c != null) ctx.set(with_(c), group: 'colour ${ch.id}');
    },
    onPreview: (c) => ctx.controller.startPreview(with_(c)),
    endPreview: ctx.controller.endPreview,
  );
}

/// Whether [d] wears the colourway [w] (its colours and finishes).
bool monsterWears(MonsterType t, MonsterDesign d, MonsterColorway w) =>
    w.colors.entries.every(
      (e) => t.channel(e.key)?.valueIn(d) == (0xFF000000 | e.value),
    ) &&
    w.parts.entries.every((e) => t.slot(e.key)?.valueIn(d) == e.value);

List<PageRow> _colourway(MonsterCtx ctx) => [
  _row(
    ctx,
    'Colourway',
    [
      for (final w in ctx.type.colorways)
        (w.label, w.applyTo(ctx.d), monsterWears(ctx.type, ctx.d, w), null),
    ],
    view: 'full',
    id: 'colourway',
  ),
  ?_rareColours(ctx),
  ..._legFinish(ctx),
  ?_slot(ctx, 'membrane', 'top'),
];

/// The rare colours of this kind's ready-made monsters (monster_kit's
/// `rareLooks`), each laid over the monster as a colourway is: its
/// colours and the finishes that are only painted (null: the kind has
/// none).
ChoiceRow? _rareColours(MonsterCtx ctx) {
  final looks = [
    for (final p in ctx.type.presets)
      for (final l in rareLooksOf(p)) (p.name, l),
  ];
  if (looks.isEmpty) return null;
  return _row(
    ctx,
    'Rare colours',
    [
      for (final (name, l) in looks)
        (
          '$name: ${l.label}',
          l.applyTo(ctx.d),
          monsterWears(ctx.type, ctx.d, l.colorway),
          null,
        ),
    ],
    view: 'full',
    id: 'rareColours',
    tips: [for (final (_, l) in looks) l.about.isEmpty ? null : l.about],
  );
}

/// How its legs are finished, and why that waits on one made out of stones.
List<PageRow> _legFinish(MonsterCtx c) => [
  if (c.type.slot('legFinish') != null &&
      c.d.parts['elementSkin'] == 'rockMade')
    NoteRow('Rock is not clear: its legs are stone while its skin is.'),
  ?_slot(c, 'legFinish', 'side'),
];

/// Which kind of monster it is: each starts from its own first monster
/// (undo brings the last one back).
ChoiceRow _kind(MonsterCtx ctx) => _row(
  ctx,
  'Monster',
  [
    for (final t in MonsterKit.types.values)
      (
        t.label,
        t.id == ctx.d.type ? ctx.d : MonsterKit.repair(t.start),
        t.id == ctx.d.type,
        null,
      ),
  ],
  view: 'full',
  id: 'kind',
);

/// The moves the preview plays (every one goes into the .glb).
List<PageRow> _moves(MonsterCtx ctx) => [
  ChoiceRow(
    'Move',
    [
      for (final m in ctx.type.moves)
        Choice(
          m.label,
          selected: m.id == ctx.move,
          pick: () => ctx.onMove?.call(m.id),
        ),
    ],
    id: 'move',
    grid: false,
  ),
  NoteRow('Every move goes into the exported .glb as a named clip.'),
];

/// The ready-made monsters, and whether [d] is each.
List<(String, MonsterDesign, bool)> readyMonsters(MonsterDesign d) => [
  for (final r in (MonsterKit.of(d.type) ?? spiderType).presets)
    (r.name, r, sameMonster(d, r)),
];
