part of 'road_signs.dart';

/// Japan: its warning diamonds, its red and blue rules, its blue squares
/// and its guide boards.

final _jpDia = _regular(.9, 4);
final _jpRound = _round(.6);
final _jpSq = _board(.6, .6);
final _jpStop = _tri(.8, down: true);

/// A black line in from a yellow edge.
SignDraw _jpWarn(SignDraw draw, {double size = .5}) => (p) {
  _plate(p, _jpDia, _yellow, [(.05, _black), (.12, _yellow)]);
  p.at(0, 0, size, () => draw(p));
};

RoadSign _jw(String id, String label, SignDraw draw, {double size = .5}) =>
    RoadSign(id, label, _jpDia, _jpWarn(draw, size: size));

List<RoadSign> _jwBoth(String id, String label, List<RsPt> path) => [
  for (final left in const [false, true])
    _jw(
      '${id}_${left ? 'left' : 'right'}',
      '$label ${left ? 'left' : 'right'}',
      _path(path, left: left, t: .28),
    ),
];

final _jpWarning = <RoadSign>[
  _jw(
    'crossroad',
    'Crossroad',
    (p) => _junction(p, _black, const [
      _up,
      [(-.9, 0), (.9, 0)],
    ], t: .32),
  ),
  for (final left in const [false, true])
    _jw(
      'side_road_${left ? 'left' : 'right'}',
      'Side road ${left ? 'left' : 'right'}',
      (p) => p.at(
        0,
        0,
        1,
        () => _junction(p, _black, const [
          _up,
          [(0, 0), (.85, 0)],
        ], t: .32),
        flip: left,
      ),
    ),
  _jw(
    't_junction',
    'T junction',
    (p) => _junction(p, _black, const [
      [(0, -.9), (0, .4)],
      [(-.9, .4), (.9, .4)],
    ], t: .32),
  ),
  _jw(
    'y_junction',
    'Y junction',
    (p) => _junction(p, _black, const [
      [(0, -.9), (0, -.1)],
      [(-.65, .75), (0, -.1), (.65, .75)],
    ], t: .32),
  ),
  _jw('roundabout', 'Roundabout', (p) => p.roundabout(_black, left: false)),
  ..._jwBoth('curve', 'Curve', _pCurve),
  ..._jwBoth('turn', 'Sharp turn', _pTurn),
  ..._jwBoth('double_curve', 'Two curves, first to the', _pReverseCurve),
  ..._jwBoth('double_turn', 'Two sharp turns, first to the', _pReverse),
  ..._jwBoth('winding', 'Winding road, first to the', _pWinding),
  _jw(
    'railway_train',
    'Level crossing (train)',
    (p) => p.tram(_black, _yellow),
  ),
  _jw(
    'railway',
    'Level crossing (steam engine)',
    (p) => p.loco(_black, _yellow),
  ),
  _jw('school', 'School or nursery', (p) => p.children(_black), size: .54),
  _jw(
    'signal',
    'Traffic lights',
    (p) => p.at(0, 0, 1, () => p.signal(_black), turn: math.pi / 2),
  ),
  _jw('slippery', 'Slippery', (p) => p.skidCar(_black, _yellow)),
  _jw('falling_rocks', 'Falling rocks', (p) => p.fallingRocks(_black)),
  _jw('bumps', 'Bumpy road', (p) => p.uneven(_black), size: .56),
  _jw(
    'merge',
    'Traffic joins',
    (p) => p
      ..arrow([(.2, -.95), (.2, .95)], .3, _black, head: .72)
      ..line([(-.55, -.95), (-.55, -.6), (.16, .12)], .2, _black),
  ),
  _jw(
    'lane_drop',
    'Fewer lanes',
    (p) => p
      ..line([(.6, -.95), (.6, .95)], .16, _black)
      ..line([(-.6, -.95), (-.6, -.35), (-.1, .25), (-.1, .95)], .16, _black)
      ..line([(0, -.95), (0, -.5)], .1, _black),
  ),
  _jw('narrows', 'Road narrows', (p) {
    for (final s in const [-1.0, 1.0]) {
      p.line(
        [(.66 * s, -.95), (.66 * s, -.45), (.26 * s, .2), (.26 * s, .95)],
        .18,
        _black,
      );
    }
  }),
  _jw(
    'two_way',
    'Two-way traffic',
    (p) => p
      ..arrow([(-.36, -.85), (-.36, .85)], .24, _black, head: .62)
      ..arrow([(.36, .85), (.36, -.85)], .24, _black, head: .62),
  ),
  _jw(
    'steep_up',
    'Steep hill up 10%',
    (p) => p.steep(_black, _yellow, up: true, grade: '10%'),
    size: .54,
  ),
  _jw(
    'steep_down',
    'Steep hill down 10%',
    (p) => p.steep(_black, _yellow, grade: '10%'),
    size: .54,
  ),
  _jw('road_works', 'Road works', (p) => p.worker(_black)),
  _jw('crosswind', 'Side wind', (p) => p.windsock(_black, _yellow)),
  _jw('deer', 'Animals (deer)', (p) => p.deer(_black)),
  _jw(
    'tanuki',
    'Animals (raccoon dog)',
    (p) => p.tanuki(_black, _yellow),
    size: .54,
  ),
  _jw(
    'danger',
    'Danger',
    (p) => p
      ..poly([(-.2, 1), (.2, 1), (.11, -.35), (-.11, -.35)], _black)
      ..disc(0, -.76, .2, _black),
  ),
  ..._both(
    'chevron',
    'Sharp bend',
    _board(.6, .6),
    (l) => (p) {
      _plate(p, _board(.6, .6), _yellow, []);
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
        ], _red),
        flip: l,
      );
    },
  ),
];

/// White in a red ring, the stroke under what it bans.
SignDraw _jpNo(SignDraw draw, {double size = .52, bool slash = true}) => (p) {
  p.fill(_red);
  p.disc(0, 0, .82, _white);
  if (slash) p.slash(_red, r: .86, t: .13);
  p.at(0, 0, size, () => draw(p));
};

/// A blue disc in a red ring.
SignDraw _jpBlueRed(SignDraw draw) => (p) {
  p.fill(_red);
  p.disc(0, 0, .82, _blue);
  draw(p);
};

const _jpInk = 0xFF1C3C90;

final _jpRules = <RoadSign>[
  RoadSign('stop', 'Stop', _jpStop, (p) {
    _plate(p, _jpStop, _white, [(.06, _red)]);
    p.text('止まれ', 0, .46, .46, _white, fit: 1.16, t: .13);
  }),
  RoadSign('stop_english', 'Stop (with STOP)', _jpStop, (p) {
    _plate(p, _jpStop, _white, [(.06, _red)]);
    p
      ..text('止まれ', 0, .5, .4, _white, fit: 1.1, t: .13)
      ..text('STOP', 0, .02, .26, _white, fit: .7);
  }),
  RoadSign('slow', 'Go slowly', _jpStop, (p) {
    _plate(p, _jpStop, _red, [(.16, _white)]);
    p.text('徐行', 0, .36, .5, _jpInk, fit: 1.1, t: .09);
  }),
  RoadSign(
    'closed',
    'Closed to everyone',
    _jpRound,
    _jpNo((p) => p.slash(_red, r: 1.62, t: .25, up: true)),
  ),
  RoadSign('closed_vehicles', 'Closed to vehicles', _jpRound, _jpNo((p) {})),
  RoadSign('no_entry', 'No entry', _jpRound, (p) {
    p.fill(_white);
    p
      ..disc(0, 0, .96, _red)
      ..rect(0, 0, 1.4, .32, _white);
  }),
  RoadSign('no_cars', 'No cars', _jpRound, _jpNo((p) => p.car(_jpInk, _white))),
  RoadSign(
    'no_trucks',
    'No large trucks',
    _jpRound,
    _jpNo((p) => p.truck(_jpInk, _white)),
  ),
  RoadSign(
    'no_buses',
    'No large buses',
    _jpRound,
    _jpNo((p) => p.bus(_jpInk, _white)),
  ),
  RoadSign(
    'no_motorcycles',
    'No motorcycles',
    _jpRound,
    _jpNo((p) => p.motorbike(_jpInk)),
  ),
  RoadSign(
    'no_bicycles',
    'No bicycles',
    _jpRound,
    _jpNo((p) => p.bicycle(_jpInk)),
  ),
  RoadSign(
    'no_pedestrians',
    'No pedestrians',
    _jpRound,
    _jpNo((p) => p.walker(_jpInk)),
  ),
  RoadSign('no_crossing', 'No crossing on foot', _jpSq, (p) {
    _plate(p, _jpSq, _white, [(.04, _red), (.18, _white)]);
    p
      ..slash(_red, r: 1.1, t: .13)
      ..at(0, 0, .6, () => p.walker(_jpInk));
  }),
  RoadSign(
    'no_dangerous_goods',
    'No dangerous goods',
    _jpRound,
    _jpNo(
      (p) => p
        ..truck(_jpInk, _white)
        ..rect(.24, .2, 1, .56, _yellow),
    ),
  ),
  for (final (id, label, paths) in [
    ('only_straight', 'Only straight on', [_pStraight]),
    ('only_right', 'Only right', [_pTurn]),
    ('only_left', 'Only left', [_mirror(_pTurn)]),
    ('only_straight_right', 'Only straight on or right', [_pStraight, _pOff]),
    (
      'only_straight_left',
      'Only straight on or left',
      [_pStraight, _mirror(_pOff)],
    ),
    ('only_left_right', 'Only left or right', [_pTee, _mirror(_pTee)]),
    (
      'keep_left',
      'Pass on the left',
      [
        [(.65, .65), (-.65, -.65)],
      ],
    ),
  ])
    RoadSign(
      id,
      label,
      _jpRound,
      _must((p) {
        for (final path in paths) {
          p.arrow(path, .26, _white);
        }
      }, size: .66),
    ),
  RoadSign(
    'no_crossing_over',
    'No turning across the road',
    _jpRound,
    _jpNo(
      (p) => p.arrow(
        [(-.3, -.9), (-.3, -.1), (.35, -.1), (.35, .85)],
        .22,
        _jpInk,
      ),
    ),
  ),
  RoadSign(
    'no_u_turn',
    'No U-turn',
    _jpRound,
    _jpNo(_path(_pUturn.map((e) => (-e.$1, e.$2)).toList(), c: _jpInk)),
  ),
  RoadSign(
    'no_overtaking',
    'No overtaking over the centre',
    _jpRound,
    _jpNo(
      (p) => p
        ..arrow([(-.36, -.9), (-.36, .9)], .2, _jpInk)
        ..arrow(
          [(.1, -.9), (.1, -.5), (.46, -.1), (.46, .3), (.05, .85)],
          .18,
          _jpInk,
        ),
    ),
  ),
  RoadSign(
    'no_parking',
    'No parking',
    _jpRound,
    _jpBlueRed((p) => p.slash(_red, r: .84, t: .17)),
  ),
  RoadSign(
    'no_stopping',
    'No parking or stopping',
    _jpRound,
    _jpBlueRed(
      (p) => p
        ..slash(_red, r: .84, t: .17)
        ..slash(_red, r: .84, t: .17, up: true),
    ),
  ),
  RoadSign(
    'no_parking_hours',
    'No parking 8 to 20',
    _jpRound,
    _jpBlueRed(
      (p) => p
        ..slash(_red, r: .84, t: .15)
        ..text('8-20', 0, .4, .3, _white, fit: 1),
    ),
  ),
  for (final v in const [20, 30, 40, 50, 60, 70, 80, 100, 110, 120])
    RoadSign(
      'speed_$v',
      'Speed limit $v',
      _jpRound,
      _jpNo((p) => p.text('$v', 0, 0, 1.4, _jpInk, fit: 2.5), slash: false),
      value: v,
      unit: 'km/h',
    ),
  RoadSign(
    'min_speed',
    'At least 50',
    _jpRound,
    _jpNo(
      (p) => p
        ..text('50', 0, .1, 1.3, _jpInk, fit: 2.3)
        ..rect(0, -.86, 1.5, .13, _jpInk),
      slash: false,
    ),
    value: 50,
    unit: 'km/h',
  ),
  RoadSign(
    'max_weight',
    'No heavier than 5.5 t',
    _jpRound,
    _jpNo((p) => p.text('5.5 T', 0, 0, .95, _jpInk, fit: 2.5), slash: false),
    value: 5.5,
    unit: 't',
  ),
  RoadSign(
    'max_height',
    'No higher than 3.3 m',
    _jpRound,
    _jpNo(
      (p) => p
        ..text('3.3 M', 0, 0, .85, _jpInk, fit: 2.4)
        ..poly([(-.32, 1.45), (.32, 1.45), (0, .85)], _jpInk)
        ..poly([(-.32, -1.45), (.32, -1.45), (0, -.85)], _jpInk),
      slash: false,
    ),
    value: 3.3,
    unit: 'm',
  ),
  RoadSign(
    'max_width',
    'No wider than 2.2 m',
    _jpRound,
    _jpNo(
      (p) => p
        ..text('2.2', 0, 0, .95, _jpInk, fit: 1.5)
        ..poly([(-1.5, .32), (-1.5, -.32), (-.95, 0)], _jpInk)
        ..poly([(1.5, .32), (1.5, -.32), (.95, 0)], _jpInk),
      slash: false,
    ),
    value: 2.2,
    unit: 'm',
  ),
  RoadSign(
    'cars_only',
    'Cars only',
    _jpRound,
    _must((p) => p.car(_white, _blue), size: .64),
  ),
  RoadSign(
    'bicycles_only',
    'Bicycles only',
    _jpRound,
    _must((p) => p.bicycle(_white), size: .64),
  ),
  RoadSign(
    'pedestrians_only',
    'Pedestrians only',
    _jpRound,
    _must((p) => p.parentChild(_white), size: .64),
  ),
  RoadSign(
    'shared_path',
    'Bicycles and pedestrians',
    _jpRound,
    _must(
      (p) => p
        ..at(0, .42, .62, () => p.parentChild(_white))
        ..at(0, -.62, .56, () => p.bicycle(_white)),
      size: .72,
    ),
  ),
  RoadSign(
    'roundabout',
    'Go round this way',
    _jpRound,
    _must((p) => p.roundabout(_white, left: false), size: .72),
  ),
  RoadSign(
    'horn',
    'Sound your horn',
    _jpRound,
    _must((p) => p.horn(_white), size: .6),
  ),
  for (final left in const [false, true])
    RoadSign(
      'one_way_${left ? 'left' : 'right'}',
      'One way ${left ? 'left' : 'right'}',
      _board(.9, .36),
      (p) {
        _plate(p, _board(.9, .36), _white, [(.06, _blue)]);
        p.at(
          0,
          0,
          1,
          () => p.arrow([(-2, 0), (2.1, 0)], .56, _white, head: 1.4),
          flip: left,
        );
      },
    ),
];

const _pTee = [(0.0, -.8), (0.0, .1), (.95, .1)];

SignDraw _jpBlue(SignDraw draw, {double size = .7, int c = _blue}) =>
    _info(draw, on: _jpSq, size: size, c: c);

/// A blue house shape with a white triangle in it.
SignDraw _jpCross(SignDraw draw) => (p) {
  _plate(p, _jpHouse, _white, [(.05, _blue)]);
  p.poly([(0, .74), (.8, -.78), (-.8, -.78)], _white);
  p.at(0, -.3, .42, () => draw(p));
};

final _jpHouse = SignPlate(.7, .7, const [
  (-1, -1),
  (1, -1),
  (1, .15),
  (0, 1),
  (-1, .15),
]);

/// A national road's rounded shield: three corners, one down.
final _jpRoute = SignPlate(.6, .54, const [
  (-1.1, .72),
  (0, 1),
  (1.1, .72),
  (.62, -.4),
  (0, -1),
  (-.62, -.4),
], round: .3);
final _jpHex = SignPlate(.6, .54, const [
  (-1.1, 0),
  (-.6, 1),
  (.6, 1),
  (1.1, 0),
  (.6, -1),
  (-.6, -1),
]);

final _jpGuide = <RoadSign>[
  RoadSign(
    'crossing',
    'Pedestrian crossing',
    _jpHouse,
    _jpCross((p) => p.walker(_black)),
  ),
  RoadSign(
    'crossing_school',
    'School crossing',
    _jpHouse,
    _jpCross((p) => p.children(_black)),
  ),
  RoadSign('crossing_bicycle', 'Bicycle crossing', _jpSq, (p) {
    _plate(p, _jpSq, _white, [(.05, _blue)]);
    p.poly([(0, .84), (.88, -.8), (-.88, -.8)], _white);
    p.at(0, -.34, .42, () => p.bicycle(_black));
  }),
  RoadSign(
    'parking',
    'Parking',
    _jpSq,
    _jpBlue((p) => p.text('P', 0, 0, 1.9, _white, t: .2)),
  ),
  RoadSign(
    'stopping_place',
    'Stopping allowed',
    _jpSq,
    _jpBlue((p) => p.text('停', 0, 0, 1.9, _white, t: .1, fit: 2.4)),
  ),
  RoadSign(
    'priority_road',
    'Priority road',
    _jpSq,
    _jpBlue(
      (p) => p
        ..arrow([(0, -.95), (0, 1)], .42, _white, head: 1)
        ..line([(-.8, -.25), (.8, -.25)], .14, _white),
    ),
  ),
  RoadSign(
    'bus_lane',
    'Bus lane',
    _jpSq,
    _jpBlue(
      (p) => p
        ..at(0, .3, .9, () => p.bus(_white, _blue))
        ..arrow([(0, -.28), (0, -1)], .16, _white),
    ),
  ),
  RoadSign(
    'lanes',
    'Lanes by direction',
    _board(1.1, .6),
    _info(
      (p) => p
        ..at(-1.2, 0, .6, () => p.arrow(_mirror(_pTurn), .24, _white))
        ..at(0, 0, .6, () => p.arrow(_pStraight, .24, _white))
        ..at(1.2, 0, .6, () => p.arrow(_pTurn, .24, _white))
        ..line([(-.62, -.8), (-.62, .8)], .05, _white)
        ..line([(.62, -.8), (.62, .8)], .05, _white),
      on: _board(1.1, .6),
      size: 1,
    ),
  ),
  for (final n in const [1, 16, 246])
    RoadSign('national_route_$n', 'National route $n', _jpRoute, (p) {
      _plate(p, _jpRoute, _white, [(.06, _blue)]);
      p
        ..text('国道', 0, .56, .3, _white, t: .09)
        ..text('$n', 0, .04, .5, _white, fit: 1)
        ..text('ROUTE', 0, -.4, .14, _white, fit: .6);
    }, value: n),
  for (final n in const [5, 38, 317])
    RoadSign('prefecture_route_$n', 'Prefecture route $n', _jpHex, (p) {
      _plate(p, _jpHex, _white, [(.06, _blue)]);
      p
        ..text('県道', 0, .58, .32, _white, t: .09)
        ..text('$n', 0, -.14, .66, _white, fit: 1.3);
    }, value: n),
  RoadSign(
    'expressway',
    'Expressway',
    _jpSq,
    _jpBlue((p) => p.motorway(_white, _greenJp), c: _greenJp, size: .85),
  ),
  RoadSign(
    'emergency_phone',
    'Emergency telephone',
    _jpSq,
    _jpBlue((p) => p.phone(_white), c: _greenJp),
  ),
  RoadSign(
    'emergency_bay',
    'Emergency bay',
    _jpSq,
    _jpBlue(
      (p) => p
        ..at(0, .28, .8, () => p.carSide(_white, _blue))
        ..text('SOS', 0, -.6, .5, _white),
    ),
  ),
  RoadSign(
    'service_area',
    'Service area',
    _jpSq,
    _jpBlue(
      (p) => p
        ..at(-.5, .5, .42, () => p.cutlery(_white))
        ..at(.5, .5, .42, () => p.fuel(_white, _greenJp))
        ..at(-.5, -.5, .42, () => p.text('P', 0, 0, 1.8, _white, t: .22))
        ..at(.5, -.5, .42, () => p.cup(_white)),
      c: _greenJp,
      size: .9,
    ),
  ),
  RoadSign('tunnel', 'Tunnel', _jpSq, _jpBlue((p) => p.tunnel(_white, _blue))),
  RoadSign(
    'dead_end',
    'No way through',
    _jpSq,
    _jpBlue(
      (p) => p
        ..rect(0, -.25, .4, 1.4, _white)
        ..rect(0, .6, 1.5, .42, _red),
    ),
  ),
  RoadSign('bus_stop', 'Bus stop', _jpSq, _jpBlue((p) => p.bus(_white, _blue))),
  RoadSign(
    'train_station',
    'Station',
    _jpSq,
    _jpBlue((p) => p.tram(_white, _blue)),
  ),
  RoadSign(
    'charging',
    'Electric charging',
    _jpSq,
    _jpBlue(
      (p) => p
        ..plug(_white)
        ..at(-.2, .1, .5, () => p.bolt(_blue)),
    ),
  ),
];

const _greenJp = 0xFF0A7850;
final _jpBig = _board(1.8, 1.2);

SignDraw _jpMap(int c, {bool route = true}) => _lines(
  _jpBig,
  c,
  const [],
  more: (p) {
    p
      ..line([(0, -.88), (0, 0)], .2, _white)
      ..arrow([(0, -.1), (0, .4)], .2, _white, head: .42)
      ..arrow([(0, -.2), (.6, -.2)], .18, _white, head: .4)
      ..arrow([(0, -.2), (-.6, -.2)], .18, _white, head: .4)
      ..text('MINATO', 0, .66, .26, _white, fit: 1.6)
      ..text('YAMANO', 1.04, -.2, .22, _white, fit: .62)
      ..text('HAMA', -1.04, -.2, .22, _white, fit: .62);
    if (route) {
      p.at(.5, -.57, .27, () {
        p
          ..poly(_jpRoute.outline(), _white)
          ..poly(_jpRoute.outline(by: .1), _blue)
          ..text('16', 0, .1, .8, _white, fit: 1.2);
      });
    }
  },
);

final _jpBoards = <RoadSign>[
  RoadSign('junction', 'Junction ahead', _jpBig, _jpMap(_blue)),
  RoadSign(
    'junction_expressway',
    'Expressway junction ahead',
    _jpBig,
    _jpMap(_greenJp, route: false),
  ),
  RoadSign(
    'distances',
    'Distances',
    _jpBig,
    _lines(
      _jpBig,
      _blue,
      const [],
      more: (p) {
        for (final (y, name, n) in const [
          (.52, 'YAMANO', '4'),
          (0.0, 'MINATO', '19'),
          (-.52, 'KAWABE', '62'),
        ]) {
          p
            ..text(name, -.4, y, .3, _white, fit: 1.6)
            ..text(n, .78, y, .32, _white, fit: .5)
            ..text('KM', 1.18, y - .05, .18, _white);
        }
      },
    ),
  ),
  RoadSign(
    'expressway_entrance',
    'Expressway entrance',
    _jpBig,
    _lines(
      _jpBig,
      _greenJp,
      const [],
      more: (p) => p
        ..text('MINATO', 0, .52, .36, _white, fit: 2.2)
        ..text('ENTRANCE', 0, .02, .28, _white, fit: 2.2)
        ..arrow([(-.7, -.56), (.8, -.56)], .2, _white),
    ),
  ),
  RoadSign(
    'exit',
    'Exit',
    _jpBig,
    _lines(
      _jpBig,
      _greenJp,
      const [],
      more: (p) => p
        ..text('YAMANO', -.3, .5, .34, _white, fit: 1.7)
        ..text('EXIT 4', -.3, -.06, .3, _white, fit: 1.5)
        ..arrow([(.75, -.6), (1.15, .5)], .2, _white)
        ..text('1 KM', -.3, -.56, .26, _white),
    ),
  ),
  RoadSign(
    'tollgate',
    'Toll gate',
    _jpBig,
    _lines(_jpBig, _greenJp, [('TOLL GATE', .4), ('500 M', .36)], gap: .28),
  ),
  RoadSign(
    'sights',
    'Sights (brown)',
    _jpBig,
    _lines(
      _jpBig,
      _brown,
      const [],
      more: (p) => p
        ..text('HILL SHRINE', 0, .42, .34, _white, fit: 2.4)
        ..arrow([(-.7, -.35), (.8, -.35)], .22, _white),
    ),
  ),
  ..._both(
    'detour',
    'Detour',
    _jpBig,
    (l) => (p) {
      _plate(p, _jpBig, _yellow, [(.04, _black), (.075, _yellow)]);
      p
        ..text('DETOUR', 0, .45, .4, _black, fit: 2.3)
        ..at(
          0,
          -.35,
          1,
          () => p.arrow([(-.9, 0), (1, 0)], .28, _black),
          flip: l,
        );
    },
  ),
];

final _jpSets = <RoadSignSet>[
  RoadSignSet(
    'rsJpRules',
    'japan',
    'rules',
    'Road sign: Japan, rules',
    _jpRules,
    top: 2.7,
  ),
  RoadSignSet(
    'rsJpWarning',
    'japan',
    'warning',
    'Road sign: Japan, warning',
    _jpWarning,
    top: 2.7,
  ),
  RoadSignSet(
    'rsJpGuide',
    'japan',
    'guide',
    'Road sign: Japan, guide',
    _jpGuide,
    top: 2.7,
  ),
  RoadSignSet(
    'rsJpBoard',
    'japan',
    'board',
    'Road sign: Japan, big board',
    _jpBoards,
    top: 3.2,
    post: SignPost.pair,
  ),
];
