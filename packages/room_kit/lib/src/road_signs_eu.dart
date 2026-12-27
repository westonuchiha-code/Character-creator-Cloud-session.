part of 'road_signs.dart';

/// Europe: the Vienna convention's signs, as most countries paint them,
/// with the yellow ground some use (Sweden, Finland, Poland, Greece,
/// Iceland) and the boards' different colours.

final _euTri = _tri(.9);
final _euYield = _tri(.9, down: true);
final _euRound = _round(.64);
final _euSq = _board(.64, .64);
final _euTall = _board(.64, .9);
final _euWide = _board(.9, .6);

/// The pointed warning triangle; its sign's symbol sits low in it.
SignDraw _euDanger(SignDraw draw, int c, double size, double y) => (p) {
  _plate(p, _euTri, _red, [(.24, c)]);
  p.at(0, _triMid - .1 + y, size, () => draw(p));
};

/// (id, name, what is painted, its size, how much higher it sits.)
typedef _EuWarn = (String, String, SignDraw, double, double);

List<_EuWarn> _euBoth(
  String id,
  String label,
  SignDraw draw, {
  double size = .42,
  double y = 0,
}) => [
  for (final left in const [false, true])
    (
      '${id}_${left ? 'left' : 'right'}',
      '$label ${left ? 'left' : 'right'}',
      (p) => p.at(0, 0, 1, () => draw(p), flip: left),
      size,
      y,
    ),
];

const _pBend = [(-.35, -.95), (-.35, 0.0), (.5, .85)];
const _pDoubleBend = [(-.4, -1.0), (-.4, -.45), (.35, 0.1), (.05, .95)];

List<_EuWarn> _euWarnings(int bg) => [
  (
    'other_danger',
    'Danger',
    (p) {
      p
        ..poly([(-.2, 1), (.2, 1), (.11, -.35), (-.11, -.35)], _black)
        ..disc(0, -.76, .2, _black);
    },
    .5,
    .06,
  ),
  ..._euBoth(
    'bend',
    'Bend to the',
    (p) => p.arrow(_pBend, .28, _black, head: .7),
  ),
  ..._euBoth(
    'double_bend',
    'Double bend, first to the',
    (p) => p.arrow(_pDoubleBend, .26, _black, head: .66),
    size: .44,
  ),
  (
    'steep_down',
    'Steep hill down 10%',
    (p) => p.steep(_black, bg, grade: '10%'),
    .5,
    -.02,
  ),
  (
    'steep_up',
    'Steep hill up 12%',
    (p) => p.steep(_black, bg, up: true, grade: '12%'),
    .5,
    -.02,
  ),
  (
    'road_narrows',
    'Road narrows',
    (p) {
      for (final s in const [-1.0, 1.0]) {
        p.line(
          [(.62 * s, -.9), (.62 * s, -.35), (.24 * s, .15), (.24 * s, .9)],
          .2,
          _black,
        );
      }
    },
    .44,
    .04,
  ),
  ..._euBoth(
    'road_narrows',
    'Road narrows on the',
    (p) => p
      ..line([(-.42, -.9), (-.42, .9)], .2, _black)
      ..line([(.55, -.9), (.55, -.35), (.12, .15), (.12, .9)], .2, _black),
    size: .44,
    y: .04,
  ),
  ('uneven', 'Uneven road', (p) => p.uneven(_black), .6, -.02),
  ('hump', 'Speed hump', (p) => p.bump(_black), .6, 0),
  ('dip', 'Dip', (p) => p.dip(_black), .6, 0),
  ('slippery', 'Slippery road', (p) => p.skidCar(_black, bg), .48, .02),
  ('loose_stones', 'Loose stones', (p) => p.looseStones(_black, bg), .5, .04),
  ('falling_rocks', 'Falling rocks', (p) => p.fallingRocks(_black), .42, .02),
  (
    'pedestrian_crossing',
    'Pedestrian crossing ahead',
    (p) {
      p.at(0, .12, .9, () => p.walker(_black));
      for (var i = 0; i < 5; i++) {
        final x = -.8 + i * .4;
        p.poly([
          (x - .12, -1),
          (x + .12, -1),
          (x * .84 + .1, -.76),
          (x * .84 - .1, -.76),
        ], _black);
      }
    },
    .5,
    .08,
  ),
  ('pedestrians', 'Pedestrians', (p) => p.walker(_black), .48, .06),
  ('children', 'Children', (p) => p.children(_black), .5, .03),
  ('cyclists', 'Cyclists', (p) => p.bicycle(_black), .48, 0),
  ('cattle', 'Farm animals', (p) => p.cow(_black), .5, .02),
  ('deer', 'Wild animals', (p) => p.deer(_black), .46, .02),
  ('horse_riders', 'Horse riders', (p) => p.horseRider(_black), .46, .04),
  ('tractors', 'Farm vehicles', (p) => p.tractor(_black, bg), .46, .04),
  ('road_works', 'Road works', (p) => p.worker(_black), .5, .04),
  ('signals', 'Traffic lights', (p) => p.signal(_black), .5, .06),
  ('two_way', 'Two-way traffic', (p) => _twoWay(p, _black), .46, .04),
  ('queue', 'Queues', (p) => p.queue(_black, bg), .5, .04),
  (
    'crossroads',
    'Crossroads',
    (p) => p
      ..slash(_black, r: 1, t: .3)
      ..slash(_black, r: 1, t: .3, up: true),
    .46,
    0,
  ),
  (
    'minor_crossroads',
    'Crossroads, you go first',
    (p) => p
      ..arrow([(0, -.95), (0, 1)], .32, _black, head: .8)
      ..line([(-.75, -.1), (.75, -.1)], .16, _black),
    .46,
    .06,
  ),
  ..._euBoth(
    'minor_road',
    'Side road, you go first, on the',
    (p) => p
      ..arrow([(0, -.95), (0, 1)], .32, _black, head: .8)
      ..line([(0, -.1), (.75, -.1)], .16, _black),
    size: .46,
    y: .06,
  ),
  ('roundabout', 'Roundabout', (p) => p.roundabout(_black), .46, 0),
  (
    'level_crossing_gate',
    'Level crossing with a gate',
    (p) => p.gate(_black),
    .5,
    .02,
  ),
  (
    'level_crossing',
    'Level crossing, no gate',
    (p) => p.loco(_black, bg),
    .46,
    0,
  ),
  ('tram', 'Trams', (p) => p.tram(_black, bg), .46, .06),
  (
    'aircraft',
    'Low aircraft',
    (p) => p.at(0, 0, 1, () => p.plane(_black), turn: -.8),
    .48,
    .02,
  ),
  ('crosswind', 'Side wind', (p) => p.windsock(_black, bg), .42, .02),
  ('ice', 'Snow or ice', (p) => p.snowflake(_black), .48, .02),
  ('quay', 'Quayside or river bank', (p) => p.quay(_black, bg), .46, .02),
  ('opening_bridge', 'Opening bridge', (p) => p.openBridge(_black), .48, .06),
  ('tunnel', 'Tunnel', (p) => p.tunnel(_black, bg), .46, .06),
];

List<RoadSign> _euWarn(int bg) => [
  for (final (id, label, draw, size, y) in _euWarnings(bg))
    RoadSign(id, label, _euTri, _euDanger(draw, bg, size, y)),
  RoadSign('level_crossing_cross', 'Level crossing (cross)', _naCross, (p) {
    _plate(p, _naCross, _red, [(.06, _white)]);
  }),
  for (final n in const [3, 2, 1])
    RoadSign(
      'level_crossing_$n',
      'Level crossing in ${n * 80} m',
      _board(.3, 1),
      (p) {
        p.fill(_white);
        for (var i = 0; i < n; i++) {
          final y = -1.6 + i * 1.5;
          p.poly([
            (-1.1, y),
            (1.1, y + .9),
            (1.1, y + 1.5),
            (-1.1, y + .6),
          ], _red);
        }
      },
      value: n * 80,
      unit: 'm',
    ),
  ..._both(
    'chevron',
    'Sharp bend',
    _board(.64, .64, round: 0),
    (l) => (p) {
      p.fill(_red);
      p.at(
        0,
        0,
        1,
        () => p.poly([
          (-.7, 1.1),
          (.02, 1.1),
          (.74, 0),
          (.02, -1.1),
          (-.7, -1.1),
          (.02, 0),
        ], _white),
        flip: l,
      );
    },
  ),
];

/// White in a red ring; [cross]: struck out.
SignDraw _ring(
  SignDraw draw, {
  double size = .5,
  bool cross = false,
  bool dark = false,
}) => (p) {
  _euDisc(p, _red, _white);
  if (dark) p.disc(0, 0, .96, _red);
  if (dark) p.disc(0, 0, .74, _white);
  p.at(0, 0, size, () => draw(p));
  if (cross) p.slash(_red, r: .84, t: .14);
};

void _euDisc(RsPaint p, int edge, int c) {
  p.fill(edge);
  p.disc(0, 0, .8, c);
}

/// White on blue.
SignDraw _must(SignDraw draw, {double size = .58}) => (p) {
  p.fill(_white);
  p.disc(0, 0, .95, _blue);
  p.at(0, 0, size, () => draw(p));
};

/// The end of a rule: grey, struck through.
SignDraw _ended(SignDraw draw, {double size = .5}) => (p) {
  p.fill(_black);
  p.disc(0, 0, .95, _white);
  p.at(0, 0, size, () => draw(p));
  for (final o in const [-.2, -.1, 0.0, .1, .2]) {
    p.line([(-.68 + o, -.68 - o), (.68 + o, .68 - o)], .035, _black);
  }
};

void _twoCars(RsPaint p, int left, int right) => p
  ..at(-.52, 0, .52, () => p.car(left, _white))
  ..at(.52, 0, .52, () => p.car(right, _white));

void _truckCar(RsPaint p, int left, int right) => p
  ..at(-.5, .1, .6, () {
    p
      ..rect(0, .1, 1.3, 1.3, left)
      ..rect(-.42, -.66, .26, .3, left)
      ..rect(.42, -.66, .26, .3, left);
  })
  ..at(.52, 0, .5, () => p.car(right, _white));

final _euRules = <RoadSign>[
  RoadSign('stop', 'Stop', _naOct, (p) {
    _plate(p, _naOct, _white, [(.06, _red)]);
    p.text('STOP', 0, 0, .62, _white, fit: 1.62);
  }),
  RoadSign(
    'yield',
    'Give way',
    _euYield,
    (p) => _plate(p, _euYield, _red, [(.26, _white)]),
  ),
  RoadSign(
    'priority_road',
    'Priority road',
    _euPrio,
    (p) => _plate(p, _euPrio, _black, [(.02, _white), (.22, _yellow)]),
  ),
  RoadSign('priority_road_end', 'End of priority road', _euPrio, (p) {
    _plate(p, _euPrio, _black, [(.02, _white), (.22, _yellow)]);
    for (final o in const [-.14, 0.0, .14]) {
      p.line([(-.5 + o, -.5 - o), (.5 + o, .5 - o)], .06, _black);
    }
  }),
  RoadSign(
    'give_way_oncoming',
    'Give way to oncoming traffic',
    _euRound,
    _ring((p) => _twoWay(p, _red, up: _red), size: .56).then((p) {
      p.at(
        0,
        0,
        .56,
        () => p.arrow([(-.36, .85), (-.36, -.85)], .24, _black, head: .62),
      );
    }),
  ),
  RoadSign('no_entry', 'No entry', _euRound, (p) {
    p.fill(_white);
    p
      ..disc(0, 0, .96, _red)
      ..rect(0, 0, 1.4, .32, _white);
  }),
  RoadSign('closed', 'Closed to all vehicles', _euRound, _ring((p) {})),
  RoadSign(
    'no_motor_vehicles',
    'No motor vehicles',
    _euRound,
    _ring(
      (p) => p
        ..at(0, .52, .62, () => p.motorbike(_black))
        ..at(0, -.5, .66, () => p.car(_black, _white)),
      size: .54,
    ),
  ),
  RoadSign(
    'no_cars',
    'No cars',
    _euRound,
    _ring((p) => p.car(_black, _white), size: .62),
  ),
  RoadSign(
    'no_motorcycles',
    'No motorcycles',
    _euRound,
    _ring((p) => p.motorbike(_black), size: .56),
  ),
  RoadSign(
    'no_lorries',
    'No lorries',
    _euRound,
    _ring((p) => p.truck(_black, _white), size: .58),
  ),
  RoadSign(
    'no_buses',
    'No buses',
    _euRound,
    _ring((p) => p.bus(_black, _white), size: .56),
  ),
  RoadSign(
    'no_tractors',
    'No tractors',
    _euRound,
    _ring((p) => p.tractor(_black, _white), size: .56),
  ),
  RoadSign(
    'no_trailers',
    'No trailers',
    _euRound,
    _ring((p) {
      p
        ..rect(.1, .1, 1.4, .7, _black)
        ..line([(-.6, -.2), (-1, -.2)], .12, _black)
        ..disc(.1, -.36, .3, _white)
        ..disc(.1, -.38, .22, _black);
    }, size: .6),
  ),
  RoadSign(
    'no_bicycles',
    'No bicycles',
    _euRound,
    _ring((p) => p.bicycle(_black), size: .58),
  ),
  RoadSign(
    'no_pedestrians',
    'No pedestrians',
    _euRound,
    _ring((p) => p.walker(_black), size: .6),
  ),
  RoadSign(
    'no_horses',
    'No horse riders',
    _euRound,
    _ring((p) => p.horseRider(_black), size: .56),
  ),
  RoadSign(
    'no_dangerous_goods',
    'No dangerous goods',
    _euRound,
    _ring((p) {
      p
        ..truck(_black, _white)
        ..rect(.24, .16, 1.2, .7, _orange);
    }, size: .58),
  ),
  RoadSign(
    'max_width',
    'No wider than 2.3 m',
    _euRound,
    _ring(
      (p) => p
        ..text('2.3 M', 0, 0, .46, _black, fit: .9)
        ..poly([(-.78, .2), (-.78, -.2), (-.5, 0)], _black)
        ..poly([(.78, .2), (.78, -.2), (.5, 0)], _black),
      size: 1,
    ),
    value: 2.3,
    unit: 'm',
  ),
  RoadSign(
    'max_height',
    'No higher than 3.5 m',
    _euRound,
    _ring(
      (p) => p
        ..text('3.5 M', 0, 0, .46, _black, fit: 1.3)
        ..poly([(-.2, .78), (.2, .78), (0, .48)], _black)
        ..poly([(-.2, -.78), (.2, -.78), (0, -.48)], _black),
      size: 1,
    ),
    value: 3.5,
    unit: 'm',
  ),
  RoadSign(
    'max_length',
    'No longer than 10 m',
    _euRound,
    _ring(
      (p) => p
        ..at(0, .26, .46, () => p.truck(_black, _white))
        ..text('10 M', 0, -.28, .3, _black)
        ..line([(-.5, -.56), (.5, -.56)], .06, _black),
      size: 1,
    ),
    value: 10,
    unit: 'm',
  ),
  RoadSign(
    'max_weight',
    'No heavier than 5.5 t',
    _euRound,
    _ring((p) => p.text('5.5 T', 0, 0, .5, _black, fit: 1.3), size: 1),
    value: 5.5,
    unit: 't',
  ),
  RoadSign(
    'max_axle',
    'No axle heavier than 8 t',
    _euRound,
    _ring(
      (p) => p
        ..text('8 T', 0, .22, .46, _black, fit: 1.2)
        ..line([(-.4, -.4), (.4, -.4)], .08, _black)
        ..rect(-.44, -.4, .14, .36, _black)
        ..rect(.44, -.4, .14, .36, _black),
      size: 1,
    ),
    value: 8,
    unit: 't',
  ),
  RoadSign(
    'min_distance',
    'Keep 70 m apart',
    _euRound,
    _ring(
      (p) => p
        ..at(0, .42, .34, () => p.car(_black, _white))
        ..text('70 M', 0, .02, .26, _black)
        ..at(0, -.42, .34, () => p.car(_black, _white)),
      size: 1,
    ),
    value: 70,
    unit: 'm',
  ),
  ..._both(
    'no_turn',
    'No turn to the',
    _euRound,
    (l) => _ring(_path(_pTurn, left: l), size: .56, cross: true),
  ),
  RoadSign(
    'no_u_turn',
    'No U-turn',
    _euRound,
    _ring(_path(_pUturn), size: .6, cross: true),
  ),
  RoadSign(
    'no_overtaking',
    'No overtaking',
    _euRound,
    _ring((p) => _twoCars(p, _red, _black), size: .66),
  ),
  RoadSign(
    'no_overtaking_lorries',
    'No overtaking by lorries',
    _euRound,
    _ring((p) => _truckCar(p, _red, _black), size: .66),
  ),
  for (final v in const [
    10,
    20,
    30,
    40,
    50,
    60,
    70,
    80,
    90,
    100,
    110,
    120,
    130,
  ])
    RoadSign(
      'speed_$v',
      'Speed limit $v',
      _euRound,
      _ring((p) => p.text('$v', 0, 0, .74, _black, fit: 1.26), size: 1),
      value: v,
    ),
  RoadSign(
    'no_horn',
    'No horn',
    _euRound,
    _ring((p) => p.horn(_black), size: .52, cross: true),
  ),
  RoadSign(
    'customs',
    'Stop: customs',
    _euRound,
    _ring(
      (p) => p
        ..rect(0, 0, 1.56, .1, _black)
        ..text('DOUANE', 0, .3, .28, _black, fit: 1.1)
        ..text('CUSTOMS', 0, -.3, .28, _black, fit: 1.1),
      size: 1,
    ),
  ),
  RoadSign('no_parking', 'No parking', _euRound, (p) {
    _euDisc(p, _red, _blue);
    p.slash(_red, r: .84, t: .2);
  }),
  RoadSign('no_stopping', 'No stopping', _euRound, (p) {
    _euDisc(p, _red, _blue);
    p
      ..slash(_red, r: .84, t: .2)
      ..slash(_red, r: .84, t: .2, up: true);
  }),
  RoadSign(
    'speed_end_50',
    'End of speed limit 50',
    _euRound,
    _ended((p) => p.text('50', 0, 0, 1.4, _grey, fit: 2.4)),
    value: 50,
  ),
  RoadSign(
    'no_overtaking_end',
    'End of no overtaking',
    _euRound,
    _ended((p) => _twoCars(p, _grey, _grey), size: .66),
  ),
  RoadSign('all_end', 'End of all limits', _euRound, _ended((p) {})),
  RoadSign('zone_30', 'Zone 30', _euTall, (p) {
    _plate(p, _euTall, _black, [(.03, _white)]);
    p
      ..disc(0, .4, .8, _red)
      ..disc(0, .4, .62, _white)
      ..text('30', 0, .4, .56, _black, fit: 1)
      ..text('ZONE', 0, -.88, .44, _black, fit: 1.6);
  }, value: 30),
  RoadSign('zone_30_end', 'End of zone 30', _euTall, (p) {
    _plate(p, _euTall, _black, [(.03, _white)]);
    p
      ..disc(0, .4, .8, _grey)
      ..disc(0, .4, .66, _white)
      ..text('30', 0, .4, .56, _grey, fit: 1)
      ..text('ZONE', 0, -.88, .44, _grey, fit: 1.6);
    for (final o in const [-.16, 0.0, .16]) {
      p.line([(-.85 + o, -1.25), (.75 + o, 1.25)], .05, _black);
    }
  }, value: 30),
  RoadSign('no_parking_zone', 'No parking zone', _euTall, (p) {
    _plate(p, _euTall, _black, [(.03, _white)]);
    p
      ..disc(0, .4, .8, _red)
      ..disc(0, .4, .62, _blue)
      ..at(0, .4, .74, () => p.slash(_red, r: .9, t: .2))
      ..text('ZONE', 0, -.88, .44, _black, fit: 1.6);
  }),
];

final _euPrio = _regular(.85, 4);

extension on SignDraw {
  /// This, then [next] over it.
  SignDraw then(SignDraw next) => (p) {
    this(p);
    next(p);
  };
}

/// Straight on with a turn off it to the right.
const _pOff = [(0.0, -.35), (0.0, 0.0), (.8, 0.0)];
const _pStraight = [(0.0, -.95), (0.0, .95)];

final _euMust = <RoadSign>[
  RoadSign(
    'straight',
    'Straight on only',
    _euRound,
    _must(_path(_pStraight, c: _white, t: .28), size: .7),
  ),
  ..._both(
    'turn',
    'Turn',
    _euRound,
    (l) => _must(_path(_pTurn, left: l, c: _white, t: .28), size: .62),
  ),
  ..._both(
    'turn_here',
    'Turn here, to the',
    _euRound,
    (l) => _must(
      _path(const [(-.95, 0), (.95, 0)], left: l, c: _white, t: .28),
      size: .7,
    ),
  ),
  ..._both(
    'straight_or',
    'Straight on or',
    _euRound,
    (l) => _must(
      (p) => p.at(-.2, 0, 1, () {
        p
          ..arrow(_pStraight, .24, _white)
          ..arrow(_pOff, .24, _white);
      }, flip: l),
      size: .7,
    ),
  ),
  RoadSign(
    'left_or_right',
    'Left or right',
    _euRound,
    _must(
      (p) => p
        ..line([(0, -.9), (0, .1)], .26, _white)
        ..arrow([(0, .1), (.95, .1)], .26, _white)
        ..arrow([(0, .1), (-.95, .1)], .26, _white),
      size: .7,
    ),
  ),
  ..._both(
    'keep',
    'Keep',
    _euRound,
    (l) => _must(
      _path(const [(-.65, .65), (.65, -.65)], left: l, c: _white, t: .28),
      size: .75,
    ),
  ),
  RoadSign(
    'either_side',
    'Pass either side',
    _euRound,
    _must(
      (p) => p
        ..arrow([(0, .85), (.62, -.6)], .24, _white)
        ..arrow([(0, .85), (-.62, -.6)], .24, _white),
      size: .75,
    ),
  ),
  RoadSign(
    'roundabout',
    'Roundabout',
    _euRound,
    _must((p) => p.roundabout(_white), size: .72),
  ),
  RoadSign(
    'cycle_path',
    'Cycle path',
    _euRound,
    _must((p) => p.bicycle(_white), size: .66),
  ),
  RoadSign(
    'footpath',
    'Footpath',
    _euRound,
    _must((p) => p.parentChild(_white), size: .62),
  ),
  RoadSign(
    'horse_path',
    'Horse riders',
    _euRound,
    _must((p) => p.horseRider(_white), size: .6),
  ),
  RoadSign(
    'shared_path',
    'Shared by walkers and cyclists',
    _euRound,
    _must(
      (p) => p
        ..at(0, .52, .52, () => p.parentChild(_white))
        ..rect(0, -.02, 1.3, .06, _white)
        ..at(0, -.52, .54, () => p.bicycle(_white)),
      size: .72,
    ),
  ),
  RoadSign(
    'split_path',
    'Walkers and cyclists apart',
    _euRound,
    _must(
      (p) => p
        ..at(-.52, 0, .5, () => p.parentChild(_white))
        ..rect(0, 0, .06, 1.9, _white)
        ..at(.52, 0, .46, () => p.bicycle(_white)),
      size: .8,
    ),
  ),
  RoadSign(
    'bus_lane',
    'Buses only',
    _euRound,
    _must((p) => p.bus(_white, _blue), size: .62),
  ),
  RoadSign(
    'min_speed',
    'At least 30',
    _euRound,
    _must((p) => p.text('30', 0, 0, .8, _white, fit: 1.3), size: 1),
    value: 30,
  ),
  RoadSign(
    'min_speed_end',
    'End of at least 30',
    _euRound,
    _must(
      (p) => p
        ..text('30', 0, 0, .8, _white, fit: 1.3)
        ..slash(_red, r: .95, t: .14, up: true),
      size: 1,
    ),
    value: 30,
  ),
  RoadSign(
    'snow_chains',
    'Snow chains',
    _euRound,
    _must((p) => p.chains(_white), size: .62),
  ),
];

/// A blue square's (or a green one's) picture.
SignDraw _info(
  SignDraw draw, {
  int c = _blue,
  double size = .7,
  SignPlate? on,
  bool end = false,
}) => (p) {
  _plate(p, on ?? _euSq, _white, [(.05, c)]);
  p.at(0, 0, size, () => draw(p));
  if (end) {
    final s = on ?? _euSq;
    final x = s.w / 2 / s.unit * .92, y = s.h / 2 / s.unit * .92;
    p.line([(-x, -y), (x, y)], .15, _red);
  }
};

/// A service: a white square in a blue board.
SignDraw _service(SignDraw draw) => (p) {
  _plate(p, _euTall, _white, [(.05, _blue)]);
  p.rect(0, .1, 1.5, 1.5, _white);
  p.at(0, .1, .6, () => draw(p));
};

final _euInfo = <RoadSign>[
  RoadSign(
    'priority_over_oncoming',
    'You go before oncoming traffic',
    _euSq,
    _info((p) => _twoWay(p, _red, up: _white)),
  ),
  RoadSign(
    'one_way',
    'One way',
    _euSq,
    _info(_path(_pStraight, c: _white, t: .34), size: .8),
  ),
  ..._both(
    'one_way',
    'One way, to the',
    _board(.9, .3),
    (l) => (p) {
      _plate(p, _board(.9, .3), _white, [(.08, _blue)]);
      p.at(
        0,
        0,
        1,
        () => p.arrow([(-2.4, 0), (2.5, 0)], .44, _white, head: 1.2),
        flip: l,
      );
    },
  ),
  RoadSign(
    'dead_end',
    'Dead end',
    _euSq,
    _info(
      (p) => p
        ..rect(0, -.25, .4, 1.4, _white)
        ..rect(0, .6, 1.5, .42, _red),
    ),
  ),
  RoadSign('pedestrian_crossing', 'Pedestrian crossing', _euSq, (p) {
    _plate(p, _euSq, _white, [(.05, _blue)]);
    p.poly([(0, .86), (.92, -.72), (-.92, -.72)], _white);
    p.at(0, -.16, .46, () => p.walker(_black));
    for (var i = 0; i < 4; i++) {
      final x = -.48 + i * .32;
      p.poly([
        (x - .09, -.68),
        (x + .09, -.68),
        (x * .85 + .07, -.56),
        (x * .85 - .07, -.56),
      ], _black);
    }
  }),
  for (final (id, name, c) in const [
    ('motorway', 'Motorway', _blue),
    ('motorway_green', 'Motorway (green countries)', _greenEu),
  ]) ...[
    RoadSign(
      id,
      name,
      _euSq,
      _info((p) => p.motorway(_white, c), c: c, size: .85),
    ),
    RoadSign(
      '${id}_end',
      'End: ${name.toLowerCase()}',
      _euSq,
      _info((p) => p.motorway(_white, c), c: c, size: .85, end: true),
    ),
  ],
  for (final end in const [false, true]) ...[
    RoadSign(
      'motor_road${end ? '_end' : ''}',
      '${end ? 'End: m' : 'M'}otor vehicles only',
      _euSq,
      _info((p) => p.car(_white, _blue), end: end),
    ),
    RoadSign(
      'living_street${end ? '_end' : ''}',
      '${end ? 'End: l' : 'L'}iving street',
      _euWide,
      _info(
        (p) => p
          ..at(-.85, .05, .72, () => p.walker(_white))
          ..at(-.1, -.3, .42, () => p.child(_white))
          ..at(.85, .16, .8, () => p.house(_white, _blue))
          ..at(.6, -.62, .34, () => p.carSide(_white, _blue)),
        on: _euWide,
        size: 1,
        end: end,
      ),
    ),
    RoadSign(
      'town${end ? '_end' : ''}',
      '${end ? 'End of a t' : 'T'}own',
      _euBoardS,
      (p) {
        _plate(p, _euBoardS, _red, [(.12, _white)]);
        p.text('ALTDORF', 0, 0, .74, _black, fit: 4.6);
        if (end) p.line([(-2.9, -.85), (2.9, .85)], .14, _red);
      },
    ),
    RoadSign(
      'town_yellow${end ? '_end' : ''}',
      '${end ? 'End of a t' : 'T'}own (yellow board)',
      _euBoardS,
      (p) {
        _plate(p, _euBoardS, _black, [(.06, _yellow)]);
        p.text('ALTDORF', 0, 0, .74, _black, fit: 4.6);
        if (end) p.line([(-2.9, -.85), (2.9, .85)], .14, _red);
      },
    ),
  ],
  RoadSign('tunnel', 'Tunnel', _euSq, _info((p) => p.tunnel(_white, _blue))),
  RoadSign(
    'parking',
    'Parking',
    _euSq,
    _info((p) => p.text('P', 0, 0, 1.9, _white, t: .2)),
  ),
  RoadSign(
    'disabled_parking',
    'Disabled parking',
    _euTall,
    _info(
      (p) => p
        ..text('P', 0, .72, 1.1, _white, t: .2)
        ..at(0, -.62, .62, () => p.wheelchair(_white)),
      on: _euTall,
      size: 1,
    ),
  ),
  RoadSign(
    'park_and_ride',
    'Park and ride',
    _euTall,
    _info(
      (p) => p
        ..text('P+R', 0, .72, .9, _white, t: .2, fit: 1.5)
        ..at(0, -.6, .66, () => p.bus(_white, _blue)),
      on: _euTall,
      size: 1,
    ),
  ),
  RoadSign('bus_stop', 'Bus stop', _euSq, _info((p) => p.bus(_white, _blue))),
  RoadSign('bus_stop_h', 'Bus or tram stop (H)', _euRound, (p) {
    p.fill(_greenEu);
    p
      ..disc(0, 0, .82, _yellow)
      ..text('H', 0, 0, 1, _greenEu, t: .2);
  }),
  RoadSign(
    'tram_stop',
    'Tram stop',
    _euSq,
    _info((p) => p.tram(_white, _blue)),
  ),
  RoadSign(
    'taxi',
    'Taxi rank',
    _euSq,
    _info((p) => p.text('TAXI', 0, 0, .9, _white, fit: 2.2)),
  ),
  RoadSign(
    'hospital',
    'Hospital',
    _euSq,
    _info((p) => p.text('H', 0, 0, 1.8, _white, t: .22)),
  ),
  RoadSign(
    'first_aid',
    'First aid',
    _euTall,
    _service(
      (p) => p
        ..rect(0, 0, 1.6, .56, _red)
        ..rect(0, 0, .56, 1.6, _red),
    ),
  ),
  RoadSign(
    'repairs',
    'Breakdown service',
    _euTall,
    _service((p) => p.spanner(_black, _white)),
  ),
  RoadSign('phone', 'Telephone', _euTall, _service((p) => p.phone(_black))),
  RoadSign(
    'fuel',
    'Filling station',
    _euTall,
    _service((p) => p.fuel(_black, _white)),
  ),
  RoadSign(
    'charging',
    'Electric charging',
    _euTall,
    _service(
      (p) => p
        ..plug(_black)
        ..at(-.2, .1, .5, () => p.bolt(_white)),
    ),
  ),
  RoadSign('hotel', 'Hotel', _euTall, _service((p) => p.bed(_black))),
  RoadSign(
    'restaurant',
    'Restaurant',
    _euTall,
    _service((p) => p.cutlery(_black)),
  ),
  RoadSign('cafe', 'Cafe', _euTall, _service((p) => p.cup(_black))),
  RoadSign(
    'picnic',
    'Picnic place',
    _euTall,
    _service((p) => p.picnic(_black)),
  ),
  RoadSign(
    'camping',
    'Camp site',
    _euTall,
    _service((p) => p.tent(_black, _white)),
  ),
  RoadSign(
    'toilets',
    'Toilets',
    _euTall,
    _service(
      (p) => p
        ..at(-.5, 0, .85, () => p.man(_black))
        ..rect(0, 0, .06, 1.8, _black)
        ..at(.5, 0, .85, () => p.woman(_black)),
    ),
  ),
  RoadSign(
    'information',
    'Information',
    _euTall,
    _service(
      (p) => p
        ..rect(0, -.28, .4, 1.1, _black)
        ..disc(0, .66, .26, _black),
    ),
  ),
];

const _greenEu = 0xFF0C8048;
final _euBoardS = _board(1.2, .4);
final _euPoint = _pointer(1.7, .4), _euPointL = _pointer(1.7, .4, left: true);
final _euBig = _board(1.7, 1.1);

final _euBoards = <RoadSign>[
  for (final (id, label, c, ink, name) in const [
    ('blue', 'blue', _blue, _white, 'LINDEN 12'),
    ('green', 'green', _greenEu, _white, 'MARENNA 45'),
    ('yellow', 'yellow', _yellow, _black, 'KIRCHBERG 8'),
    ('white', 'white', _white, _black, 'STATION'),
    ('brown', 'brown, sights', _brown, _white, 'OLD CASTLE'),
    ('detour', 'detour', _orange, _black, 'DETOUR'),
  ])
    for (final left in const [false, true])
      RoadSign(
        'to_${id}_${left ? 'left' : 'right'}',
        'Direction, $label, ${left ? 'left' : 'right'}',
        left ? _euPointL : _euPoint,
        (p) {
          _plate(p, left ? _euPointL : _euPoint, c, [(.07, ink), (.14, c)]);
          p.text(name, left ? .2 : -.2, 0, .8, ink, fit: 6.4);
        },
      ),
  for (final (id, label, c, ink) in const [
    ('blue', 'blue', _blue, _white),
    ('green', 'green', _greenEu, _white),
    ('yellow', 'yellow', _yellow, _black),
    ('white', 'white', _white, _black),
  ]) ...[
    RoadSign(
      'ahead_$id',
      'Junction ahead, $label',
      _euBig,
      _lines(
        _euBig,
        c,
        const [],
        ink: ink,
        more: (p) => p
          ..line([(0, -.85), (0, .1)], .18, ink)
          ..arrow([(0, -.1), (0, .42)], .18, ink, head: .4)
          ..arrow([(0, -.35), (.62, -.35)], .16, ink, head: .4)
          ..text('MARENNA', 0, .68, .28, ink, fit: 2.2)
          ..text('PORT', 1.04, -.35, .24, ink, fit: .7),
      ),
    ),
    RoadSign(
      'exit_$id',
      'Exit, $label',
      _euBig,
      _lines(
        _euBig,
        c,
        const [],
        ink: ink,
        more: (p) => p
          ..text('LINDEN', -.3, .5, .34, ink, fit: 1.9)
          ..text('PORT', -.3, 0, .34, ink, fit: 1.9)
          ..text('EXIT 7', -.3, -.56, .28, ink, fit: 1.5)
          ..arrow([(.8, -.6), (1.2, .55)], .18, ink),
      ),
    ),
  ],
  RoadSign(
    'roundabout_ahead',
    'Roundabout ahead',
    _euBig,
    _lines(
      _euBig,
      _greenEu,
      const [],
      more: (p) => p
        ..ring(0, 0, .34, .16, _white)
        ..line([(0, -.9), (0, -.3)], .16, _white)
        ..arrow([(0, .28), (0, .62)], .13, _white, head: .32)
        ..arrow([(.28, 0), (.66, 0)], .13, _white, head: .32)
        ..arrow([(-.28, 0), (-.66, 0)], .13, _white, head: .32)
        ..text('MARENNA', 0, .78, .2, _white, fit: 1.8)
        ..text('PORT', 1.08, 0, .22, _white, fit: .7)
        ..text('LINDEN', -1.08, 0, .22, _white, fit: .7),
    ),
  ),
  RoadSign(
    'distances',
    'Distances',
    _euBig,
    _lines(
      _euBig,
      _blue,
      const [],
      more: (p) {
        for (final (y, name, n) in const [
          (.5, 'LINDEN', '12'),
          (0.0, 'PORT', '38'),
          (-.5, 'MARENNA', '105'),
        ]) {
          p
            ..text(name, -.4, y, .3, _white, fit: 1.7)
            ..text(n, 1.1, y, .3, _white, fit: .6);
        }
      },
    ),
  ),
  RoadSign(
    'lanes_merge',
    'One lane ends',
    _euBig,
    _lines(
      _euBig,
      _blue,
      const [],
      more: (p) => p
        ..arrow([(-.5, -.8), (-.5, .8)], .2, _white)
        ..arrow([(.5, -.8), (.5, -.3), (-.36, .3)], .2, _white),
    ),
  ),
  RoadSign(
    'countdown',
    'Services in 2 km',
    _euBig,
    _lines(
      _euBig,
      _blue,
      const [],
      more: (p) => p
        ..at(-.95, .3, .4, () => p.fuel(_white, _blue))
        ..at(0, .3, .4, () => p.cutlery(_white))
        ..at(.95, .3, .4, () => p.bed(_white))
        ..text('2 KM', 0, -.55, .4, _white),
    ),
  ),
];

final _euSets = <RoadSignSet>[
  RoadSignSet(
    'rsEuWarning',
    'europe',
    'warning',
    'Road sign: Europe, warning',
    _euWarn(_white),
  ),
  RoadSignSet(
    'rsEuWarningYellow',
    'europe',
    'warning',
    'Road sign: Europe, warning on yellow',
    _euWarn(_yellow),
  ),
  RoadSignSet(
    'rsEuRules',
    'europe',
    'rules',
    'Road sign: Europe, rules',
    _euRules,
  ),
  RoadSignSet(
    'rsEuMust',
    'europe',
    'directions',
    'Road sign: Europe, must do',
    _euMust,
  ),
  RoadSignSet(
    'rsEuInfo',
    'europe',
    'guide',
    'Road sign: Europe, information',
    _euInfo,
  ),
  RoadSignSet(
    'rsEuBoard',
    'europe',
    'board',
    'Road sign: Europe, direction board',
    _euBoards,
    top: 3,
    post: SignPost.pair,
  ),
];
