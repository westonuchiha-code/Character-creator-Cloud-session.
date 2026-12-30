// Touch controls for a phone, in every racing HUD style: a steering pad
// and its knob, gas, brake, drift, boost, back on the road, pause, and
// for any other game a thumb stick, blank buttons and jump, attack, use
// and talk. What each piece is and its size are here; the smooth styles
// draw theirs in touch_smooth.dart (each style's own `touchPlate`), the
// pixel style in touch_retro.dart; where they sit is touch_layout.dart.
//
// Sizes are points of a phone screen held sideways, [touchScreenHigh]
// points high.
import 'dart:math' as math;

import 'vg.dart';

const touchScreenHigh = 390;

/// Dots a point in the smooth styles: three, as a phone's screen has.
const touchDots = 3;

/// One control.
class TouchSpec {
  const TouchSpec(
    this.kind,
    this.about,
    this.w,
    this.h,
    this.states, {
    this.icon,
    this.set = 'racing',
    this.thumb = 'right',
    required this.use,
  });

  /// Its kind in `hudKinds`.
  final String kind;
  final String about;

  /// Its size in points.
  final int w, h;
  final List<String> states;

  /// Its picture ([touchIcon]).
  final String? icon;

  /// `racing`, `action`, or `any` (both).
  final String set;

  /// The thumb it lies under.
  final String thumb;
  final String use;

  bool get isKnob => kind.endsWith('_knob');
}

const _press = ['normal', 'pressed'];

/// Those a mouse or a menu's cursor may stop on too.
const _sign = ['normal', 'hover', 'pressed'];

const touchSpecs = <TouchSpec>[
  TouchSpec(
    'touch_steer',
    'Steering pad',
    236,
    104,
    ['normal', 'left', 'right'],
    thumb: 'left',
    use:
        'Show "left" or "right" while the thumb is on that half. Or steer '
        'by how far: draw touch_steer_knob on it, moved along "travel" '
        'with the thumb.',
  ),
  TouchSpec(
    'touch_steer_knob',
    'The knob that slides on the steering pad',
    56,
    56,
    ['normal', 'held'],
    thumb: 'left',
    use:
        'Its middle goes on the steering pad\'s "travel" line, at the '
        'middle when let go; "held" while a thumb is on it.',
  ),
  TouchSpec(
    'touch_gas',
    'Gas: go',
    112,
    112,
    _press,
    icon: 'gas',
    use: 'Held down to drive on.',
  ),
  TouchSpec(
    'touch_brake',
    'Brake and reverse: stop and back up',
    88,
    88,
    _press,
    icon: 'brake',
    use: 'Held down to stop, then to back up.',
  ),
  TouchSpec(
    'touch_drift',
    'Drift',
    88,
    88,
    _press,
    icon: 'drift',
    use: 'Held down through a bend.',
  ),
  TouchSpec(
    'touch_boost',
    'Boost: nitro',
    88,
    88,
    ['empty', 'ready', 'pressed'],
    icon: 'boost',
    use:
        '"empty" with nothing to burn, "ready" when it can be used. To show '
        'it filling, draw "empty", then the part of "ready" inside "fill" '
        'from the bottom up.',
  ),
  TouchSpec(
    'touch_reset',
    'Back on the road',
    48,
    48,
    _sign,
    icon: 'reset',
    thumb: 'none',
    use: 'Puts a stuck or lost car back on the road.',
  ),
  TouchSpec(
    'touch_change_car',
    'Change car',
    48,
    48,
    _sign,
    icon: 'change_car',
    thumb: 'none',
    use: 'Opens the choice of cars, or takes the next one.',
  ),
  TouchSpec(
    'touch_pause',
    'Pause',
    44,
    44,
    _press,
    icon: 'pause',
    set: 'any',
    thumb: 'none',
    use: 'Stops the game and opens its menu.',
  ),
  TouchSpec(
    'touch_stick',
    'Thumb stick, its base',
    132,
    132,
    ['normal', 'held'],
    set: 'action',
    thumb: 'left',
    use:
        'Draw touch_stick_knob on it, its middle within "travel" of the '
        'base\'s middle; "held" while a thumb is on it.',
  ),
  TouchSpec(
    'touch_stick_knob',
    'Thumb stick, its knob',
    60,
    60,
    ['normal', 'held'],
    set: 'action',
    thumb: 'left',
    use: 'Moves with the thumb over touch_stick, back to the middle after.',
  ),
  TouchSpec(
    'touch_button_big',
    'A blank button, big',
    88,
    88,
    _press,
    set: 'any',
    use: 'For anything else: put the game\'s own picture in the middle.',
  ),
  TouchSpec(
    'touch_button_small',
    'A blank button, small',
    64,
    64,
    _press,
    set: 'any',
    use: 'For anything else: put the game\'s own picture in the middle.',
  ),
  TouchSpec(
    'touch_jump',
    'Jump',
    88,
    88,
    _press,
    icon: 'jump',
    set: 'action',
    use: 'Jump.',
  ),
  TouchSpec(
    'touch_attack',
    'Attack',
    88,
    88,
    _press,
    icon: 'attack',
    set: 'action',
    use: 'Attack.',
  ),
  TouchSpec(
    'touch_use',
    'Use, pick up, open',
    64,
    64,
    _press,
    icon: 'use',
    set: 'action',
    use: 'Use, pick up, open.',
  ),
  TouchSpec(
    'touch_talk',
    'Talk',
    64,
    64,
    _press,
    icon: 'talk',
    set: 'action',
    use: 'Talk to someone near.',
  ),
  // (For the games that have them: `spare`.)
  TouchSpec(
    'touch_cast',
    'Cast a spell',
    88,
    88,
    _press,
    icon: 'cast',
    set: 'action',
    thumb: 'right',
    use: 'Held down to charge, let go to cast, or a tap.',
  ),
  TouchSpec(
    'touch_shoot',
    'Shoot',
    88,
    88,
    _press,
    icon: 'shoot',
    set: 'action',
    thumb: 'right',
    use: 'Held down to keep firing.',
  ),
  TouchSpec(
    'touch_aim',
    'Aim',
    64,
    64,
    _press,
    icon: 'aim',
    set: 'action',
    thumb: 'right',
    use: 'Held down, or tapped on and off, to look along the sights.',
  ),
  TouchSpec(
    'touch_reload',
    'Reload',
    64,
    64,
    _press,
    icon: 'reload',
    set: 'action',
    thumb: 'right',
    use: 'Reload.',
  ),
  TouchSpec(
    'touch_throw',
    'Throw',
    64,
    64,
    _press,
    icon: 'throw',
    set: 'action',
    thumb: 'right',
    use: 'Held down to aim the throw, let go to throw.',
  ),
  TouchSpec(
    'touch_guard',
    'Block, guard',
    64,
    64,
    _press,
    icon: 'guard',
    set: 'action',
    thumb: 'right',
    use: 'Held down to keep the guard up.',
  ),
  TouchSpec(
    'touch_dodge',
    'Dodge, roll',
    64,
    64,
    _press,
    icon: 'dodge',
    set: 'action',
    thumb: 'right',
    use: 'Dodge or roll the way the stick points.',
  ),
  TouchSpec(
    'touch_item',
    'Use an item',
    64,
    64,
    _press,
    icon: 'item',
    set: 'action',
    thumb: 'left',
    use: 'Uses the item in hand, or opens the bag.',
  ),
  TouchSpec(
    'touch_swap',
    'Swap weapon, spell or character',
    64,
    64,
    _press,
    icon: 'swap',
    set: 'action',
    thumb: 'left',
    use: 'Takes the next one.',
  ),
  TouchSpec(
    'touch_crouch',
    'Crouch, slide',
    64,
    64,
    _press,
    icon: 'crouch',
    set: 'action',
    thumb: 'left',
    use: 'Crouch, or slide while running.',
  ),
  TouchSpec(
    'touch_map',
    'Map',
    48,
    48,
    _press,
    icon: 'map',
    set: 'action',
    thumb: 'none',
    use: 'Opens the map.',
  ),
];

TouchSpec touchSpecOf(String kind) =>
    touchSpecs.firstWhere((s) => s.kind == kind);

/// The `hud` map of a control drawn with its picture's corner at
/// ([pad], [pad]) of the frame, [w] by [h] dots big.
Map<String, Object?> touchHud(TouchSpec s, int pad, int w, int h) {
  final cx = pad + w / 2, cy = pad + h / 2;
  return {
    'kind': s.kind,
    'touch': {
      'set': s.set,
      'thumb': s.thumb,
      // Its size on a phone, and where it is in the frame.
      'points': [s.w, s.h],
      'screenPointsHigh': touchScreenHigh,
      'rect': [pad, pad, w, h],
      if (s.kind == 'touch_steer') ...{
        'press': {
          'left': [pad, pad, w ~/ 2, h],
          'right': [pad + w ~/ 2, pad, w - w ~/ 2, h],
        },
        'knob': 'touch_steer_knob',
        'travel': {
          'from': [pad + h / 2, cy],
          'to': [pad + w - h / 2, cy],
        },
      } else if (s.kind == 'touch_stick') ...{
        'press': {
          'centre': [cx, cy],
          'radius': w / 2,
        },
        'knob': 'touch_stick_knob',
        'travel': {
          'centre': [cx, cy],
          'radius': (w * 0.32).round(),
        },
      } else if (!s.isKnob)
        'press': {
          'centre': [cx, cy],
          'radius': w / 2,
        },
      if (s.kind == 'touch_boost')
        'fill': {
          'rect': [pad, pad, w, h],
          'grow': 'up',
          'from': 'empty',
          'to': 'ready',
        },
    },
    'use': s.use,
  };
}

// ------------------------------------------------------------- pictures

// A picture's strokes on a grid from -10 to 10: a filled outline, a line,
// a disc, part of a ring. [cut]: taken out of what is under it.
class _S {
  const _S.poly(this.p, {this.cut = false}) : how = 0, w = 0;
  const _S.line(this.w, this.p) : how = 1, cut = false;
  const _S.disc(this.p, {this.cut = false}) : how = 2, w = 0;
  const _S.ring(this.w, this.p) : how = 3, cut = false;
  final int how;
  final double w;
  final List<double> p;
  final bool cut;
}

/// A car from above, turned, at the end of its tyre marks.
List<_S> _drift() {
  const turn = 24 * math.pi / 180;
  List<double> at(List<double> v) => [
    for (var i = 0; i < v.length; i += 2) ...[
      4.0 + v[i] * math.cos(turn) - v[i + 1] * math.sin(turn),
      -4.4 + v[i] * math.sin(turn) + v[i + 1] * math.cos(turn),
    ],
  ];
  return [
    for (final r in const [15.4, 10.4])
      for (var i = 0; i < 4; i++)
        _S.ring(2.5, [8.4, 8.2, r, 171 + i * 15.5, 171 + i * 15.5 + 12]),
    _S.poly(
      at(const [
        -6.6, -2.7, -5.6, -3.5, 4.4, -3.5, 6.6, -2.2, //
        6.6, 2.2, 4.4, 3.5, -5.6, 3.5, -6.6, 2.7,
      ]),
    ),
    _S.poly(at(const [1.2, -2.5, 3.2, -1.9, 3.2, 1.9, 1.2, 2.5]), cut: true),
    _S.poly(
      at(const [-4.6, -2.0, -3.2, -2.4, -3.2, 2.4, -4.6, 2.0]),
      cut: true,
    ),
  ];
}

final _icons = <String, List<_S>>{
  'left': const [
    _S.poly([-7, 0, 4, -8.4, 4, 8.4]),
  ],
  'right': const [
    _S.poly([7, 0, -4, 8.4, -4, -8.4]),
  ],
  'gas': const [
    _S.poly([
      0, -9, 8.4, 0.4, 3.4, 0.4, 3.4, 8.6, -3.4, 8.6, -3.4, 0.4, -8.4, 0.4, //
    ]),
  ],
  'brake': const [
    _S.poly([-7.4, -9, 7.4, -9, 7.4, -5.4, -7.4, -5.4]),
    _S.poly([
      0, 9.2, 8.4, 0.6, 3.4, 0.6, 3.4, -2.8, -3.4, -2.8, -3.4, 0.6, -8.4, //
      0.6,
    ]),
  ],
  'drift': _drift(),
  'boost': const [
    _S.line(1.9, [-3.6, -9, 3.6, -9]),
    _S.poly([-1.5, -9, 1.5, -9, 1.5, -5, -1.5, -5]),
    _S.poly([-5.4, -3.2, -3.2, -6, 3.2, -6, 5.4, -3.2, 5.4, 9.4, -5.4, 9.4]),
    _S.poly([
      1.4,
      -3.6,
      -3.3,
      2.8,
      -0.5,
      2.8,
      -1.5,
      7.6,
      3.4,
      0.8,
      0.6,
      0.8,
    ], cut: true),
  ],
  'reset': const [
    _S.ring(1.9, [0, 0.6, 8, -48, 218]),
    _S.poly([1.2, -9.6, 8.6, -7.6, 3.0, -2.2]),
    _S.poly([-1.5, -3.4, 1.5, -3.4, 4.2, 5.6, -4.2, 5.6]),
    _S.poly([-0.4, -2.4, 0.4, -2.4, 0.55, -0.2, -0.55, -0.2], cut: true),
    _S.poly([-0.6, 1.4, 0.6, 1.4, 0.8, 4.2, -0.8, 4.2], cut: true),
  ],
  'change_car': const [
    _S.line(1.7, [-6.6, -7.4, 3.4, -7.4]),
    _S.poly([3, -10.4, 7.8, -7.4, 3, -4.4]),
    _S.poly([
      -8.8, 3.6, -8.8, 0.4, -5.8, -0.4, -3.4, -3.6, 2.4, -3.6, 5.4, -0.4, //
      8.8, 0.6, 8.8, 3.6,
    ]),
    _S.poly([-3.9, -0.5, -2.6, -2.4, -0.7, -2.4, -0.7, -0.5], cut: true),
    _S.poly([0.7, -0.5, 0.7, -2.4, 1.8, -2.4, 3.5, -0.5], cut: true),
    _S.disc([-4.8, 3.6, 2.1]),
    _S.disc([4.8, 3.6, 2.1]),
    _S.line(1.7, [6.6, 8, -3.4, 8]),
    _S.poly([-3, 5, -7.8, 8, -3, 11]),
  ],
  'cast': const [
    _S.line(2.6, [-8, 8.4, 1.4, -1]),
    _S.poly([
      3.6, -10, 5, -5.2, 9.8, -3.8, 5, -2.4, 3.6, 2.4, 2.2, -2.4, -2.6, -3.8, //
      2.2, -5.2,
    ]),
    _S.poly([
      -5.6, -8.6, -4.8, -6, -2.2, -5.2, -4.8, -4.4, -5.6, -1.8, -6.4, -4.4, //
      -9, -5.2, -6.4, -6,
    ]),
    _S.poly([
      6,
      3.4,
      6.8,
      6,
      9.4,
      6.8,
      6.8,
      7.6,
      6,
      10.2,
      5.2,
      7.6,
      2.6,
      6.8,
      5.2,
      6, //
    ]),
  ],
  'shoot': const [
    _S.poly([
      -9.2, -6, 9, -6, 9, -1.4, 1.6, -1.4, 0.8, 2.2, -3.2, 2.2, -4.8, 8.6, //
      -9.6, 8.6, -7.4, -0.6, -9.2, -1.6,
    ]),
    _S.poly([-2.4, -1, 0, -1, -0.4, 0.8, -2.8, 0.8], cut: true),
    _S.poly([-7, -4.4, -2.4, -4.4, -2.4, -3.2, -7, -3.2], cut: true),
  ],
  'aim': const [
    _S.ring(1.9, [0, 0, 6.4, 0, 360]),
    _S.line(1.9, [0, -9.6, 0, -3.6]),
    _S.line(1.9, [0, 9.6, 0, 3.6]),
    _S.line(1.9, [-9.6, 0, -3.6, 0]),
    _S.line(1.9, [9.6, 0, 3.6, 0]),
    _S.disc([0, 0, 1.3]),
  ],
  'reload': const [
    _S.poly([-8.4, -6.4, -6.9, -9.6, -5.4, -6.4, -5.4, 6, -8.4, 6]),
    _S.poly([-3.6, -6.4, -2.1, -9.6, -0.6, -6.4, -0.6, 6, -3.6, 6]),
    _S.poly([-9, 7.2, 0, 7.2, 0, 9.4, -9, 9.4]),
    _S.line(2.2, [5.6, 9, 5.6, -3]),
    _S.poly([5.6, -9.2, 10, -2.8, 1.2, -2.8]),
  ],
  'throw': const [
    _S.disc([5, -5, 4.4]),
    _S.line(1.9, [0.4, -2.4, -7.6, 3.4]),
    _S.line(1.9, [1.6, 0.4, -4.6, 7]),
    _S.line(1.9, [4.4, 2.2, 1.2, 8.6]),
  ],
  'guard': const [
    _S.poly([
      0,
      -9.6,
      8,
      -6.8,
      8,
      0.4,
      5.4,
      5.8,
      0,
      9.8,
      -5.4,
      5.8,
      -8,
      0.4,
      -8,
      -6.8, //
    ]),
    _S.poly([0, -6.6, 5.2, -4.8, 5.2, 0, 3.4, 4, 0, 6.6], cut: true),
  ],
  'dodge': const [
    _S.disc([5.6, -6.6, 2.5]),
    _S.line(3.4, [3, -2.8, -1.4, 1.4]),
    _S.line(2.1, [3.2, -2.6, 7.4, 0.2]),
    _S.line(2.4, [-1.2, 1.8, 3.4, 4.4, 1.2, 8.6]),
    _S.line(2.4, [-1.6, 1.8, -4.6, 5.4, -8.8, 6.2]),
    _S.line(1.6, [-9.4, -6.4, -1.8, -6.4]),
    _S.line(1.6, [-9.4, -2.6, -4, -2.6]),
    _S.line(1.6, [-9.4, 1.2, -6, 1.2]),
  ],
  'item': const [
    _S.poly([-3.4, -9.4, 3.4, -9.4, 3.4, -6.8, -3.4, -6.8]),
    _S.poly([-2.1, -7, 2.1, -7, 2.1, -1.6, -2.1, -1.6]),
    _S.disc([0, 3, 6.8]),
    _S.poly([
      -4.9, 1.2, -1.6, 2.4, 1.6, 0.4, 4.9, 1.2, 4.4, -1, 1.2, -2.6, //
      -1.2, -2.6, -4.4, -1,
    ], cut: true),
  ],
  'swap': const [
    _S.ring(2.2, [0, 0, 7, 190, 322]),
    _S.poly([9.8, -5.4, 9, 1.8, 2.8, -1.8]),
    _S.ring(2.2, [0, 0, 7, 10, 142]),
    _S.poly([-9.8, 5.4, -9, -1.8, -2.8, 1.8]),
  ],
  'crouch': const [
    _S.disc([-0.8, -4.4, 2.5]),
    _S.line(3.4, [-2.8, -0.6, -6, 3.4]),
    _S.line(2.1, [-2.4, -0.4, 2.6, 1.8]),
    _S.line(2.4, [-5.8, 4, 0, 3.8, -1, 8.4]),
    _S.line(2.4, [-6.2, 4.2, -4.8, 8.4, -8.4, 8.4]),
    _S.line(1.8, [7, -9.2, 7, -3.4]),
    _S.poly([7, 1.4, 3.8, -3.4, 10.2, -3.4]),
  ],
  // A folded sheet, a way marked on it.
  'map': const [
    _S.line(1.6, [
      -8.4, -5.4, -2.8, -7.6, 2.8, -5.4, 8.4, -7.6, 8.4, 5.4, 2.8, 7.6, //
      -2.8, 5.4, -8.4, 7.6, -8.4, -5.4,
    ]),
    _S.line(1.4, [-2.8, -7.2, -2.8, 5.2]),
    _S.line(1.4, [2.8, -5.2, 2.8, 7.2]),
    _S.disc([5.6, -1.6, 1.5]),
    _S.disc([-5.6, 2.4, 1.1]),
  ],
  'pause': const [
    _S.poly([-6, -7.4, -2, -7.4, -2, 7.4, -6, 7.4]),
    _S.poly([2, -7.4, 6, -7.4, 6, 7.4, 2, 7.4]),
  ],
  'jump': const [
    _S.disc([2, -7, 2.4]),
    _S.line(3.2, [1.4, -2.8, 0, 1.6]),
    _S.line(2.1, [1.6, -3.2, 5.2, -5, 7.6, -8.4]),
    _S.line(2.1, [1, -3.2, -3, -3.4, -5.6, -6.4]),
    _S.line(2.4, [0.2, 2, 4.4, 2.8, 3.6, 6.4]),
    _S.line(2.4, [-0.2, 2, -4, 4.6, -7.2, 2.8]),
    _S.line(1.7, [-6, 9.3, 6, 9.3]),
  ],
  'attack': const [
    _S.poly([9.4, -9.4, 8.6, -4.8, -1.2, 5, -5, 1.2, 4.8, -8.6]),
    _S.line(2.4, [-7, 0.2, -0.2, 7]),
    _S.line(2.6, [-4.6, 4.6, -8, 8]),
  ],
  'use': const [
    _S.ring(1.4, [-1.6, -4.6, 5.2, 178, 362]),
    _S.line(3.4, [-1.6, -4.4, -1.6, 4]),
    _S.disc([1.7, 0.8, 1.7]),
    _S.disc([4.5, 1.5, 1.7]),
    _S.poly([-3.3, 1, 0, 1, 6.2, 1.6, 6.2, 6, 4.4, 9.4, -1.8, 9.4, -4.4, 6]),
    _S.line(2.7, [-3.2, 6, -6.4, 2.8]),
  ],
  'talk': const [
    _S.poly([
      -9, -5, -7, -7.6, 7, -7.6, 9, -5, 9, 1.8, 7, 4.4, -0.6, 4.4, -5.6, 9, //
      -5, 4.4, -7, 4.4, -9, 1.8,
    ]),
    _S.disc([-4.6, -1.6, 1.5], cut: true),
    _S.disc([0, -1.6, 1.5], cut: true),
    _S.disc([4.6, -1.6, 1.5], cut: true),
  ],
};

/// Picture [icon] about ([cx], [cy]), [s] across, in [p]. [line]: as an
/// outline of thin lines. [ease]: how round its corners are (parts of
/// its grid). [grow]: that many dots fatter, without its cuts (a dark
/// edge to put behind it).
void touchIcon(
  Vg g,
  String icon,
  double cx,
  double cy,
  double s,
  Paint p, {
  bool line = false,
  double ease = 0.5,
  double grow = 0,
  double alpha = 1,
}) {
  final u = s / 20;
  // The picture on its own, so a cut only cuts the picture.
  final n = (s * 1.2 + grow * 2).ceil() + 4;
  final x0 = (cx - n / 2).floor(), y0 = (cy - n / 2).floor();
  final o = Vg(n, n), mx = cx - x0, my = cy - y0;
  int ink(double x, double y) => p(x + x0, y + y0);
  for (final d in _icons[icon]!) {
    if (d.cut && grow > 0) continue;
    List<double> at() => [
      for (var i = 0; i < d.p.length; i += 2) ...[
        mx + d.p[i] * u,
        my + d.p[i + 1] * u,
      ],
    ];
    final to = d.cut && !line ? Vg(n, n) : o;
    final thin = 1.25 * u;
    switch (d.how) {
      case 0 when line:
        o.stroke(at(), thin, ink, closed: true);
      case 0:
        to.poly(at(), ink, grow: (d.cut ? 0 : ease * u) + grow);
      case 1:
        o.stroke(
          at(),
          (line ? math.min(d.w * u, thin * 1.15) : d.w * u) + grow * 2,
          ink,
        );
      case 2 when line:
        o.arc(mx + d.p[0] * u, my + d.p[1] * u, d.p[2] * u, thin, ink);
      case 2:
        to.disc(mx + d.p[0] * u, my + d.p[1] * u, d.p[2] * u + grow, ink);
      case 3:
        final wide = line ? thin : d.w * u;
        final more = grow / (d.p[2] * u) * 180 / math.pi;
        o.arc(
          mx + d.p[0] * u,
          my + d.p[1] * u,
          d.p[2] * u,
          wide + grow * 2,
          ink,
          a0: d.p[3] - more,
          a1: d.p[4] + more,
        );
    }
    if (d.cut && !line) {
      for (var i = 0; i < o.d.length; i += 4) {
        final k = 1 - to.d[i + 3].clamp(0.0, 1.0);
        if (k == 1) continue;
        o.d[i] *= k;
        o.d[i + 1] *= k;
        o.d[i + 2] *= k;
        o.d[i + 3] *= k;
      }
    }
  }
  for (var y = 0; y < n; y++) {
    for (var x = 0; x < n; x++) {
      final gx = x + x0, gy = y + y0;
      if (gx < 0 || gy < 0 || gx >= g.w || gy >= g.h) continue;
      final i = (y * n + x) * 4, j = (gy * g.w + gx) * 4;
      final k = 1 - o.d[i + 3] * alpha;
      for (var c = 0; c < 4; c++) {
        g.d[j + c] = o.d[i + c] * alpha + g.d[j + c] * k;
      }
    }
  }
}
