part of 'road_signs.dart';

/// North America: the United States' signs, with Canada's and Mexico's
/// where they differ.

final _naDia = _regular(1.05, 4);
final _naSq = _board(.75, .75);
final _naTall = _board(.6, .75);

/// A yellow diamond ([c]: a work zone's orange) with [draw] on it.
SignDraw _dia(SignDraw draw, {int c = _yellow, double size = .5}) => (p) {
  _plate(p, _naDia, c, [(.05, _black), (.085, c)]);
  p.at(0, 0, size, () => draw(p));
};

/// A white sign with a black line round it.
SignDraw _rule(
  SignPlate s,
  SignDraw draw, {
  int c = _white,
  int line = _black,
}) => (p) {
  _plate(p, s, c, [(.05, line), (.09, c)]);
  draw(p);
};

/// A red ring with a stroke through it over what [draw] shows.
SignDraw _naNo(SignDraw draw) => _rule(_naSq, (p) {
  p.at(0, 0, .46, () => draw(p));
  p
    ..slash(_red, r: .72, t: .12)
    ..ring(0, 0, .8, .13, _red);
});

/// Rows of [lines] (each its words and height), top to bottom.
void _words(
  RsPaint p,
  List<(String, double)> lines,
  int c, {
  double fit = 1.6,
  double y = 0,
  double gap = .14,
  double t = .17,
}) {
  final all = lines.fold(0.0, (a, l) => a + l.$2) + gap * (lines.length - 1);
  var at = y + all / 2;
  for (final (s, h) in lines) {
    p.text(s, 0, at - h / 2, h, c, fit: fit, t: t);
    at -= h + gap;
  }
}

/// The turn arrows' paths, to the right; [flip] for the left.
const _pTurn = [(-.35, -.9), (-.35, .3), (.75, .3)];
const _pReverse = [(-.45, -.95), (-.45, -.05), (.35, -.05), (.35, .95)];
final _pCurve = RsPaint.curve(const [
  (-.35, -.95),
  (-.35, -.2),
  (.05, .4),
  (.62, .82),
]);
final _pReverseCurve = RsPaint.curve(const [
  (-.3, -.95),
  (-.3, -.5),
  (.3, 0),
  (.3, .45),
  (.02, .95),
]);
final _pWinding = RsPaint.curve(const [
  (-.1, -1),
  (-.3, -.6),
  (.3, -.2),
  (-.3, .25),
  (.2, .6),
  (.1, 1),
]);
final _pHairpin = RsPaint.curve(const [
  (-.5, -.95),
  (-.5, .3),
  (-.05, .75),
  (.45, .3),
  (.45, -.4),
]);
final _pUturn = [
  (.42, -.85),
  for (var i = 0; i <= 8; i++)
    (.42 * math.cos(i * math.pi / 8), .3 + .42 * math.sin(i * math.pi / 8)),
  (-.42, -.6),
];

SignDraw _path(
  List<RsPt> pts, {
  bool left = false,
  double t = .24,
  int c = _black,
}) =>
    (p) => p.at(0, 0, 1, () => p.arrow(pts, t, c), flip: left);

void _junction(RsPaint p, int c, List<List<RsPt>> roads, {double t = .26}) {
  for (final r in roads) {
    p.line(r, t, c);
  }
}

const _up = [(0.0, -.9), (0.0, .9)];

List<RoadSign> _naWarn(String id, String label, SignDraw draw) => [
  RoadSign(id, label, _naDia, _dia(draw)),
];

final _naRules = <RoadSign>[
  for (final (id, label, word) in const [
    ('stop', 'Stop', 'STOP'),
    ('stop_canada', 'Stop (French Canada)', 'ARRÊT'),
    ('stop_mexico', 'Stop (Mexico)', 'ALTO'),
  ])
    RoadSign(id, label, _naOct, (p) {
      _plate(p, _naOct, _white, [(.06, _red)]);
      p.text(word, 0, word == 'ARRÊT' ? -.06 : 0, .62, _white, fit: 1.62);
    }),
  for (final (id, label, words) in const [
    ('yield', 'Yield', [('YIELD', .2)]),
    ('yield_canada', 'Yield (Canada)', <(String, double)>[]),
    ('yield_mexico', 'Yield (Mexico)', [('CEDA EL', .15), ('PASO', .15)]),
  ])
    RoadSign(id, label, _naYield, (p) {
      _plate(p, _naYield, _white, [(.05, _red), (.34, _white)]);
      _words(
        p,
        words,
        _red,
        y: .38,
        fit: words.length > 1 ? .72 : .9,
        gap: .05,
      );
    }),
  RoadSign('all_way', 'All way (under a stop)', _board(.45, .2), (p) {
    _plate(p, _board(.45, .2), _white, [(.08, _red)]);
    p.text('ALL WAY', 0, 0, .85, _white, fit: 3.9);
  }),
  RoadSign('do_not_enter', 'Do not enter', _naSq, (p) {
    _plate(p, _naSq, _white, []);
    p
      ..disc(0, 0, .92, _red)
      ..rect(0, 0, 1.4, .26, _white)
      ..text('DO NOT', 0, .42, .27, _white, fit: 1.1)
      ..text('ENTER', 0, -.42, .27, _white, fit: 1);
  }),
  RoadSign('wrong_way', 'Wrong way', _board(.9, .6), (p) {
    _plate(p, _board(.9, .6), _white, [(.06, _red)]);
    _words(p, [('WRONG', .52), ('WAY', .52)], _white, fit: 2.4);
  }),
  for (final mph in const [
    15,
    20,
    25,
    30,
    35,
    40,
    45,
    50,
    55,
    60,
    65,
    70,
    75,
    80,
  ])
    RoadSign(
      'speed_$mph',
      'Speed limit $mph',
      _naTall,
      _rule(_naTall, (p) {
        _words(p, [('SPEED', .27), ('LIMIT', .27)], _black, y: .68, gap: .13);
        p.text('$mph', 0, -.42, .95, _black, fit: 1.5);
      }),
      value: mph,
      unit: 'mph',
    ),
  for (final kmh in const [30, 40, 50, 60, 70, 80, 90, 100, 110])
    RoadSign(
      'speed_canada_$kmh',
      'Maximum $kmh (Canada)',
      _naTall,
      _rule(_naTall, (p) {
        p
          ..text('MAXIMUM', 0, .85, .24, _black)
          ..text('$kmh', 0, .02, .95, _black, fit: 1.6)
          ..text('KM/H', 0, -.86, .22, _black, fit: 1);
      }),
      value: kmh,
      unit: 'km/h',
    ),
  for (final kmh in const [20, 30, 40, 60, 80, 100, 110])
    RoadSign(
      'speed_mexico_$kmh',
      'Speed $kmh (Mexico)',
      _naTall,
      _rule(_naTall, (p) {
        p
          ..ring(0, .22, .82, .16, _red)
          ..text('$kmh', 0, .22, .6, _black, fit: 1.12)
          ..text('KM/H', 0, -.92, .24, _black, fit: 1);
      }),
      value: kmh,
      unit: 'km/h',
    ),
  RoadSign(
    'speed_school',
    'School speed limit 20',
    _naTall,
    (p) {
      _rule(_naTall, (p) {
        _words(p, [('SPEED', .2), ('LIMIT', .2)], _black, y: .33, gap: .1);
        p.text('20', 0, -.58, .78, _black, fit: 1.4);
      })(p);
      p
        ..rect(0, .98, 1.78, .4, _lime, r: .05)
        ..text('SCHOOL', 0, .98, .26, _black);
    },
    value: 20,
    unit: 'mph',
  ),
  for (final (id, label, path) in [('no_turn', 'No turn to the', _pTurn)])
    ..._both(id, label, _naSq, (l) => _naNo(_path(path, left: l))),
  RoadSign('no_u_turn', 'No U-turn', _naSq, _naNo(_path(_pUturn))),
  RoadSign('no_straight', 'No straight on', _naSq, _naNo(_path(_up))),
  RoadSign(
    'no_trucks',
    'No trucks',
    _naSq,
    _naNo((p) => p.truck(_black, _white)),
  ),
  RoadSign(
    'no_bicycles',
    'No bicycles',
    _naSq,
    _naNo((p) => p.bicycle(_black)),
  ),
  RoadSign(
    'no_pedestrians',
    'No pedestrians',
    _naSq,
    _naNo((p) => p.walker(_black)),
  ),
  RoadSign(
    'no_parking',
    'No parking',
    _naSq,
    _naNo((p) => p.text('P', 0, 0, 1.7, _black, t: .2)),
  ),
  RoadSign('no_parking_hours', 'No parking, any time', _board(.3, .45), (p) {
    _plate(p, _board(.3, .45), _white, [(.07, _red), (.13, _white)]);
    _words(
      p,
      [('NO', .4), ('PARKING', .3), ('ANY', .28), ('TIME', .28)],
      _red,
      y: .3,
    );
    p
      ..arrow([(0, -1.12), (.7, -1.12)], .1, _red)
      ..arrow([(0, -1.12), (-.7, -1.12)], .1, _red);
  }),
  RoadSign('no_stopping', 'Tow-away zone', _board(.3, .45), (p) {
    _plate(p, _board(.3, .45), _white, [(.07, _red), (.13, _white)]);
    p
      ..rect(0, .82, 1.6, .9, _red)
      ..at(0, .82, .62, () => p.carSide(_white, _red));
    _words(p, [('TOW', .36), ('AWAY', .36), ('ZONE', .36)], _red, y: -.48);
  }),
  RoadSign('disabled_parking', 'Disabled parking', _board(.3, .45), (p) {
    _plate(p, _board(.3, .45), _white, [(.07, _green), (.13, _white)]);
    _words(p, [('RESERVED', .24), ('PARKING', .24)], _green, y: 1);
    p
      ..rect(0, -.3, 1.45, 1.45, _blue, r: .1)
      ..at(0, -.3, .58, () => p.wheelchair(_white));
  }),
  RoadSign(
    'no_passing',
    'Do not pass',
    _naTall,
    _rule(_naTall, (p) {
      _words(p, [('DO', .42), ('NOT', .42), ('PASS', .42)], _black, gap: .22);
    }),
  ),
  RoadSign(
    'pass_with_care',
    'Pass with care',
    _naTall,
    _rule(_naTall, (p) {
      _words(
        p,
        [('PASS', .42), ('WITH', .42), ('CARE', .42)],
        _black,
        gap: .22,
      );
    }),
  ),
  RoadSign(
    'slower_traffic',
    'Slower traffic keep right',
    _naTall,
    _rule(_naTall, (p) {
      _words(
        p,
        [('SLOWER', .3), ('TRAFFIC', .3), ('KEEP', .3), ('RIGHT', .3)],
        _black,
        gap: .2,
      );
    }),
  ),
  ..._both(
    'keep',
    'Keep',
    _naTall,
    (l) => _rule(_naTall, (p) {
      p.at(0, 0, 1, () {
        p
          ..poly([
            (-.62, -.9),
            (-.62, -.1),
            (-.4, .12),
            (-.18, -.1),
            (-.18, -.9),
          ], _black)
          ..arrow([(-.45, 1), (-.1, .5), (.4, .1), (.4, -.95)], .18, _black);
      }, flip: l);
    }),
  ),
  for (final (id, label, paths) in [
    ('lane_straight', 'Lane: straight only', [_up]),
    ('lane_right', 'Lane: right only', [_pTurn]),
    ('lane_left', 'Lane: left only', [_mirror(_pTurn)]),
    ('lane_straight_right', 'Lane: straight or right', [_up, _sideRight]),
    (
      'lane_straight_left',
      'Lane: straight or left',
      [_up, _mirror(_sideRight)],
    ),
  ])
    RoadSign(
      id,
      label,
      _naTall,
      _rule(_naTall, (p) {
        p.at(0, .28, .62, () {
          for (final path in paths) {
            p.arrow(path, .24, _black);
          }
        });
        if (paths.length == 1) p.text('ONLY', 0, -.82, .36, _black, fit: 1.4);
      }),
    ),
  RoadSign(
    'centre_turn_lane',
    'Centre lane: left turns only',
    _naTall,
    _rule(_naTall, (p) {
      p
        ..at(-.3, .42, .52, () => p.arrow(_mirror(_pTurn), .26, _black))
        ..at(
          .34,
          .3,
          .52,
          () => p.arrow([for (final (x, y) in _pTurn) (x, -y)], .26, _black),
        );
      _words(p, [('CENTER', .24), ('LANE', .24)], _black, y: -.76, gap: .1);
    }),
  ),
  for (final left in const [false, true])
    RoadSign(
      'one_way_${left ? 'left' : 'right'}',
      'One way ${left ? 'left' : 'right'}',
      _board(.9, .3),
      (p) {
        _plate(p, _board(.9, .3), _black, []);
        p
          ..at(
            0,
            0,
            1,
            () => p.poly([
              (-2.7, .52),
              (1.6, .52),
              (1.6, .84),
              (2.8, 0),
              (1.6, -.84),
              (1.6, -.52),
              (-2.7, -.52),
            ], _white),
            flip: left,
          )
          ..text('ONE WAY', left ? .35 : -.35, 0, .62, _black, fit: 3.4);
      },
    ),
  RoadSign(
    'roundabout_way',
    'Roundabout this way',
    _naSq,
    _rule(_naSq, (p) {
      p.at(0, 0, .85, () => p.roundabout(_black));
    }),
  ),
  RoadSign(
    'no_turn_on_red',
    'No turn on red',
    _naTall,
    _rule(_naTall, (p) {
      _words(p, [('NO TURN', .34), ('ON RED', .34)], _black, y: .5, gap: .2);
      p.disc(0, -.55, .4, _red);
    }),
  ),
  RoadSign(
    'stop_here_on_red',
    'Stop here on red',
    _naTall,
    _rule(_naTall, (p) {
      _words(
        p,
        [('STOP', .32), ('HERE ON', .28), ('RED', .32)],
        _black,
        y: .4,
        gap: .14,
      );
      p.arrow([(.55, -.35), (.4, -.7), (-.6, -.85)], .14, _black);
    }),
  ),
  RoadSign(
    'road_closed',
    'Road closed',
    _board(1, .65),
    _rule(_board(1, .65), (p) {
      _words(p, [('ROAD', .5), ('CLOSED', .5)], _black, fit: 2.5);
    }),
  ),
  RoadSign(
    'local_traffic',
    'Local traffic only',
    _board(1, .65),
    _rule(_board(1, .65), (p) {
      _words(
        p,
        [('ROAD CLOSED', .32), ('TO THRU', .32), ('TRAFFIC', .32)],
        _black,
        fit: 2.5,
      );
    }),
  ),
  RoadSign(
    'weight_limit',
    'Weight limit 10 tons',
    _naTall,
    _rule(_naTall, (p) {
      _words(
        p,
        [('WEIGHT', .28), ('LIMIT', .28), ('10', .6), ('TONS', .28)],
        _black,
        gap: .16,
      );
    }),
    value: 10,
    unit: 'short tons',
  ),
  RoadSign(
    'carpool_lane',
    'Carpool lane',
    _naTall,
    _rule(_naTall, (p) {
      p
        ..rect(0, .74, 1.76, .84, _black)
        ..poly([(0, 1.1), (.24, .74), (0, .38), (-.24, .74)], _white)
        ..poly([(0, .92), (.12, .74), (0, .56), (-.12, .74)], _black);
      _words(
        p,
        [('CARPOOLS', .24), ('2 OR MORE', .24), ('ONLY', .24)],
        _black,
        y: -.42,
        gap: .18,
      );
    }),
  ),
  RoadSign(
    'bike_lane',
    'Bike lane',
    _naTall,
    _rule(_naTall, (p) {
      p.at(0, .4, .66, () => p.bicycle(_black));
      _words(p, [('BIKE', .3), ('LANE', .3)], _black, y: -.62);
    }),
  ),
  RoadSign(
    'divided_highway',
    'Divided highway crossing',
    _naTall,
    _rule(_naTall, (p) {
      _words(p, [('DIVIDED', .26), ('HIGHWAY', .26)], _black, y: .72, gap: .12);
      p
        ..rect(0, -.05, 1.5, .16, _black)
        ..rect(0, -.42, 1.5, .16, _black)
        ..line([(0, -1.02), (0, .05)], .2, _black);
    }),
  ),
  RoadSign('railroad_crossing', 'Railroad crossing', _naCross, (p) {
    p.fill(_white);
    p
      ..at(
        0,
        0,
        1,
        () => p.text('RAIL   ROAD', 0, 0, .2, _black, fit: 2.1),
        turn: -math.pi / 4,
      )
      ..at(
        -.42,
        -.42,
        1,
        () => p.text('CROS', 0, 0, .2, _black, fit: .72),
        turn: math.pi / 4,
      )
      ..at(
        .42,
        .42,
        1,
        () => p.text('SING', 0, 0, .2, _black, fit: .72),
        turn: math.pi / 4,
      );
  }),
];

final _naOct = _regular(.75, 8, turn: math.pi / 8);
final _naYield = _tri(.9, down: true);

/// Two crossed boards.
final _naCross = () {
  const l = .98, t = .19;
  RsPt turn(double x, double y) => ((x - y) * .7071, (x + y) * .7071);
  return SignPlate(1, 1, [
    turn(l, -t),
    turn(l, t),
    turn(t, t),
    turn(t, l),
    turn(-t, l),
    turn(-t, t),
    turn(-l, t),
    turn(-l, -t),
    turn(-t, -t),
    turn(-t, -l),
    turn(t, -l),
    turn(t, -t),
  ], round: 0);
}();

List<RsPt> _mirror(List<RsPt> pts) => [for (final (x, y) in pts) (-x, y)];
const _sideRight = [(0.0, -.5), (0.0, -.05), (.75, -.05)];

final _naWarning = <RoadSign>[
  for (final (id, label, path) in [
    ('turn', 'Turn', _pTurn),
    ('curve', 'Curve', _pCurve),
    ('reverse_turn', 'Reverse turn', _pReverse),
    ('reverse_curve', 'Reverse curve', _pReverseCurve),
    ('winding', 'Winding road', _pWinding),
    ('hairpin', 'Hairpin', _pHairpin),
  ])
    ..._both(id, label, _naDia, (l) => _dia(_path(path, left: l))),
  ..._naWarn(
    'crossroad',
    'Crossroad',
    (p) => _junction(p, _black, const [
      _up,
      [(-.9, .1), (.9, .1)],
    ]),
  ),
  ..._both(
    'side_road',
    'Side road',
    _naDia,
    (l) => _dia(
      (p) => p.at(
        0,
        0,
        1,
        () => _junction(p, _black, const [
          _up,
          [(0, .1), (.85, .1)],
        ]),
        flip: l,
      ),
    ),
  ),
  ..._naWarn(
    't_junction',
    'T junction',
    (p) => _junction(p, _black, const [
      [(0, -.9), (0, .4)],
      [(-.9, .4), (.9, .4)],
    ]),
  ),
  ..._naWarn(
    'y_junction',
    'Y junction',
    (p) => _junction(p, _black, const [
      [(0, -.9), (0, -.1)],
      [(-.65, .75), (0, -.1), (.65, .75)],
    ]),
  ),
  ..._naWarn('roundabout', 'Roundabout', (p) => p.roundabout(_black)),
  ..._naWarn('stop_ahead', 'Stop ahead', (p) {
    p
      ..at(0, -.32, .56, () => p.poly(_naOct.outline(), _red))
      ..at(0, -.32, .56, () => p.text('STOP', 0, 0, .6, _white, fit: 1.6))
      ..arrow([(0, .38), (0, 1.1)], .22, _black);
  }),
  ..._naWarn('yield_ahead', 'Yield ahead', (p) {
    p.at(0, -.3, .52, () {
      p
        ..poly(_naYield.outline(), _red)
        ..poly(_naYield.outline(by: .36), _white);
    });
    p.arrow([(0, .38), (0, 1.1)], .22, _black);
  }),
  ..._naWarn('signal_ahead', 'Signal ahead', (p) => p.signal(_black)),
  ..._both(
    'merge',
    'Merge from the',
    _naDia,
    (l) => _dia(
      (p) => p.at(0, 0, 1, () {
        p
          ..arrow([(-.2, -.95), (-.2, .95)], .26, _black, head: .62)
          ..line([(.55, -.95), (.55, -.6), (-.16, .12)], .2, _black);
      }, flip: l),
    ),
  ),
  ..._both(
    'added_lane',
    'Added lane on the',
    _naDia,
    (l) => _dia(
      (p) => p.at(0, 0, 1, () {
        p
          ..arrow([(-.36, -.95), (-.36, .95)], .24, _black, head: .56)
          ..arrow(
            [(.75, -.95), (.75, -.6), (.32, -.1), (.32, .95)],
            .22,
            _black,
            head: .56,
          );
      }, flip: l),
    ),
  ),
  ..._both(
    'lane_ends',
    'Lane ends,',
    _naDia,
    (l) => _dia(
      (p) => p.at(0, 0, 1, () {
        p
          ..line([(-.5, -.95), (-.5, .95)], .16, _black)
          ..line([(.6, -.95), (.6, -.4), (.14, .25), (.14, .95)], .16, _black);
        for (final y in const [-.8, -.4]) {
          p.line([(.05, y), (.05, y + .22)], .1, _black);
        }
      }, flip: l),
    ),
  ),
  ..._naWarn('road_narrows', 'Road narrows', (p) {
    for (final s in const [-1.0, 1.0]) {
      p.line(
        [(.66 * s, -.95), (.66 * s, -.45), (.26 * s, .2), (.26 * s, .95)],
        .18,
        _black,
      );
    }
  }),
  ..._naWarn(
    'narrow_bridge',
    'Narrow bridge',
    (p) => _words(p, [('NARROW', .42), ('BRIDGE', .42)], _black, fit: 2.3),
  ),
  ..._naWarn(
    'one_lane_bridge',
    'One lane bridge',
    (p) => _words(p, [('ONE LANE', .4), ('BRIDGE', .4)], _black, fit: 2.4),
  ),
  ..._naWarn(
    'divided_begins',
    'Divided highway begins',
    (p) => _divided(p, true),
  ),
  ..._naWarn('divided_ends', 'Divided highway ends', (p) => _divided(p, false)),
  ..._naWarn('two_way', 'Two-way traffic', (p) => _twoWay(p, _black)),
  ..._naWarn('steep_hill', 'Steep hill', (p) => p.steep(_black, _yellow)),
  ..._naWarn(
    'bump',
    'Bump',
    (p) => _words(p, [('BUMP', .56)], _black, fit: 2.3),
  ),
  ..._naWarn('dip', 'Dip', (p) => _words(p, [('DIP', .62)], _black, fit: 2)),
  ..._naWarn(
    'pavement_ends',
    'Pavement ends',
    (p) => _words(p, [('PAVEMENT', .4), ('ENDS', .4)], _black, fit: 2.4),
  ),
  ..._naWarn(
    'soft_shoulder',
    'Soft shoulder',
    (p) => _words(p, [('SOFT', .4), ('SHOULDER', .4)], _black, fit: 2.4),
  ),
  ..._naWarn(
    'slippery',
    'Slippery when wet',
    (p) => p.skidCar(_black, _yellow),
  ),
  ..._naWarn('falling_rocks', 'Falling rocks', (p) => p.fallingRocks(_black)),
  ..._naWarn(
    'dead_end',
    'Dead end',
    (p) => _words(p, [('DEAD', .5), ('END', .5)], _black, fit: 2),
  ),
  ..._naWarn(
    'no_outlet',
    'No outlet',
    (p) => _words(p, [('NO', .5), ('OUTLET', .5)], _black, fit: 2.2),
  ),
  ..._naWarn('low_clearance', 'Low clearance', (p) {
    p
      ..text('12\'-6"', 0, 0, .5, _black, fit: 1.5)
      ..arrow([(0, .92), (0, .42)], .16, _black, head: .4)
      ..arrow([(0, -.92), (0, -.42)], .16, _black, head: .4);
  }),
  ..._naWarn('pedestrians', 'Pedestrians', (p) => p.walker(_black)),
  ..._naWarn('bicycles', 'Bicycles', (p) => p.bicycle(_black)),
  ..._naWarn('playground', 'Playground', (p) => p.children(_black)),
  ..._naWarn('deer', 'Deer', (p) => p.deer(_black)),
  ..._naWarn('cattle', 'Cattle', (p) => p.cow(_black)),
  ..._naWarn('horse_rider', 'Horse riders', (p) => p.horseRider(_black)),
  ..._naWarn('tractor', 'Farm tractors', (p) => p.tractor(_black, _yellow)),
  ..._naWarn('trucks', 'Trucks crossing', (p) => p.truck(_black, _yellow)),
  ..._naWarn('drawbridge', 'Drawbridge', (p) => p.openBridge(_black)),
  ..._naWarn('crosswind', 'Crosswinds', (p) => p.windsock(_black, _yellow)),
  RoadSign('school', 'School', _naSchool, (p) {
    _plate(p, _naSchool, _lime, [(.05, _black), (.09, _lime)]);
    p.at(0, -.12, .7, () => p.children(_black));
  }),
  RoadSign('railroad_ahead', 'Railroad crossing ahead', _round(.9), (p) {
    _plate(p, _round(.9), _yellow, [(.05, _black), (.09, _yellow)]);
    p
      ..slash(_black, r: .98, t: .16)
      ..slash(_black, r: .98, t: .16, up: true)
      ..text('R', -.6, 0, .5, _black)
      ..text('R', .6, 0, .5, _black);
  }),
  RoadSign('no_passing_zone', 'No passing zone', _naPennant, (p) {
    _plate(p, _naPennant, _yellow, [(.05, _black), (.1, _yellow)]);
    p
      ..text('NO', -.72, .4, .27, _black)
      ..text('PASSING', -.48, 0, .27, _black, fit: 1.2)
      ..text('ZONE', -.72, -.4, .27, _black, fit: .8);
  }),
  for (final (id, label, l, r) in const [
    ('arrow_right', 'Large arrow right', false, true),
    ('arrow_left', 'Large arrow left', true, false),
    ('arrow_both', 'Large arrow both ways', true, true),
  ])
    RoadSign(id, label, _board(1.05, .53), (p) {
      _plate(p, _board(1.05, .53), _yellow, [(.06, _black), (.11, _yellow)]);
      if (r) p.arrow([(l ? 0 : -1.5, 0), (1.55, 0)], .34, _black, head: 1);
      if (l) p.arrow([(r ? 0 : 1.5, 0), (-1.55, 0)], .34, _black, head: 1);
    }),
  ..._both(
    'chevron',
    'Chevron',
    _board(.45, .6),
    (l) => (p) {
      _plate(p, _board(.45, .6), _yellow, []);
      p.at(
        0,
        0,
        1,
        () => p.poly([
          (-.7, 1.15),
          (0, 1.15),
          (.72, 0),
          (0, -1.15),
          (-.7, -1.15),
          (.02, 0),
        ], _black),
        flip: l,
      );
    },
  ),
  for (final (id, label, l, r) in const [
    ('object_right', 'Object marker, pass on its right', true, false),
    ('object_left', 'Object marker, pass on its left', false, true),
    ('object_both', 'Object marker, pass either side', true, true),
  ])
    RoadSign(id, label, _board(.3, .9), (p) {
      p.fill(_yellow);
      for (var i = -7; i < 8; i++) {
        final y = i * .8;
        if (l && r) {
          p
            ..poly([
              (0, y + 1),
              (0, y + 1.4),
              (1.1, y + .3),
              (1.1, y - .1),
            ], _black)
            ..poly([
              (0, y + 1),
              (0, y + 1.4),
              (-1.1, y + .3),
              (-1.1, y - .1),
            ], _black);
        } else {
          final s = l ? 1.0 : -1.0;
          p.poly([
            (-1.1 * s, y + 1),
            (-1.1 * s, y + 1.4),
            (1.1 * s, y - .8),
            (1.1 * s, y - 1.2),
          ], _black);
        }
      }
    }),
];

void _divided(RsPaint p, bool begins) => p.at(0, 0, 1, () {
  final s = begins ? 1.0 : -1.0;
  p
    ..rect(0, .42 * s, .24, .62, _black, r: .12)
    ..arrow([(.5, begins ? -.85 : -.95), (.5, .95)], .2, _black, head: .5)
    ..arrow([(-.5, begins ? .95 : .85), (-.5, -.95)], .2, _black, head: .5);
});

void _twoWay(RsPaint p, int c, {int? up}) => p
  ..arrow([(.36, -.85), (.36, .85)], .24, up ?? c, head: .62)
  ..arrow([(-.36, .85), (-.36, -.85)], .24, c, head: .62);

final _naSchool = SignPlate(.8, .8, const [
  (-1, -1),
  (1, -1),
  (1, .1),
  (0, 1),
  (-1, .1),
]);
final _naPennant = SignPlate(1.1, .82, const [
  (-1.34, 1),
  (-1.34, -1),
  (1.34, 0),
]);

SignDraw _workWords(List<(String, double)> words) =>
    _dia((p) => _words(p, words, _black, fit: 2.45), c: _orange);

final _naWork = <RoadSign>[
  RoadSign(
    'workers',
    'Workers',
    _naDia,
    _dia((p) => p.worker(_black), c: _orange),
  ),
  RoadSign(
    'flagger',
    'Flagger ahead',
    _naDia,
    _dia((p) => p.flagger(_black), c: _orange),
  ),
  RoadSign(
    'road_work_ahead',
    'Road work ahead',
    _naDia,
    _workWords([('ROAD', .4), ('WORK', .4), ('AHEAD', .4)]),
  ),
  RoadSign(
    'detour_ahead',
    'Detour ahead',
    _naDia,
    _workWords([('DETOUR', .42), ('AHEAD', .42)]),
  ),
  RoadSign(
    'road_closed_ahead',
    'Road closed ahead',
    _naDia,
    _workWords([('ROAD', .4), ('CLOSED', .4), ('AHEAD', .4)]),
  ),
  for (final left in const [false, true])
    RoadSign(
      'lane_closed_${left ? 'left' : 'right'}',
      '${left ? 'Left' : 'Right'} lane closed',
      _naDia,
      _workWords([
        (left ? 'LEFT' : 'RIGHT', .38),
        ('LANE', .38),
        ('CLOSED', .38),
      ]),
    ),
  RoadSign(
    'one_lane_road',
    'One lane road ahead',
    _naDia,
    _workWords([('ONE LANE', .32), ('ROAD', .36), ('AHEAD', .32)]),
  ),
  RoadSign(
    'uneven_lanes',
    'Uneven lanes',
    _naDia,
    _workWords([('UNEVEN', .42), ('LANES', .42)]),
  ),
  RoadSign(
    'loose_gravel',
    'Loose gravel',
    _naDia,
    _workWords([('LOOSE', .42), ('GRAVEL', .42)]),
  ),
  RoadSign(
    'be_prepared',
    'Be prepared to stop',
    _naDia,
    _workWords([('BE', .34), ('PREPARED', .34), ('TO STOP', .34)]),
  ),
  ..._both(
    'lane_shift',
    'Lanes shift',
    _naDia,
    (l) => _dia(_path(_pReverse, left: l), c: _orange),
  ),
  ..._both(
    'detour',
    'Detour',
    _board(1.05, .6),
    (l) => (p) {
      _plate(p, _board(1.05, .6), _orange, [(.05, _black), (.1, _orange)]);
      p
        ..text('DETOUR', 0, .46, .5, _black, fit: 2.8)
        ..at(
          0,
          -.4,
          1,
          () => p.arrow([(-1.2, 0), (1.3, 0)], .26, _black, head: .74),
          flip: l,
        );
    },
  ),
  RoadSign('end_road_work', 'End road work', _board(1.05, .6), (p) {
    _plate(p, _board(1.05, .6), _orange, [(.05, _black), (.1, _orange)]);
    _words(p, [('END', .46), ('ROAD WORK', .46)], _black, fit: 2.9, gap: .24);
  }),
];

final _naService = _board(.6, .6);

SignDraw _tile(int c, SignDraw draw, {double size = .66, SignPlate? on}) =>
    (p) {
      _plate(p, on ?? _naService, c, [(.05, _white), (.09, c)]);
      p.at(0, 0, size, () => draw(p));
    };

final _naGuide = <RoadSign>[
  RoadSign(
    'hospital',
    'Hospital',
    _naService,
    _tile(_blue, (p) => p.text('H', 0, 0, 1.8, _white, t: .22)),
  ),
  RoadSign(
    'gas',
    'Gas',
    _naService,
    _tile(_blue, (p) => p.fuel(_white, _blue)),
  ),
  RoadSign(
    'charging',
    'Electric charging',
    _naService,
    _tile(_blue, (p) {
      p
        ..plug(_white)
        ..at(-.2, .1, .5, () => p.bolt(_blue));
    }),
  ),
  RoadSign('food', 'Food', _naService, _tile(_blue, (p) => p.cutlery(_white))),
  RoadSign(
    'lodging',
    'Lodging',
    _naService,
    _tile(_blue, (p) => p.bed(_white)),
  ),
  RoadSign('phone', 'Phone', _naService, _tile(_blue, (p) => p.phone(_white))),
  RoadSign(
    'information',
    'Information',
    _naService,
    _tile(_blue, (p) => p.text('?', 0, 0, 1.6, _white, t: .22)),
  ),
  RoadSign(
    'airport',
    'Airport',
    _naService,
    _tile(_green, (p) => p.plane(_white)),
  ),
  RoadSign(
    'train',
    'Train station',
    _naService,
    _tile(_green, (p) => p.loco(_white, _green)),
  ),
  RoadSign(
    'bus_station',
    'Bus station',
    _naService,
    _tile(_green, (p) => p.bus(_white, _green)),
  ),
  RoadSign(
    'parking',
    'Parking',
    _naService,
    _tile(_green, (p) => p.text('P', 0, 0, 1.8, _white, t: .22)),
  ),
  RoadSign(
    'bike_route',
    'Bike route',
    _naService,
    _tile(_green, (p) => p.bicycle(_white)),
  ),
  RoadSign(
    'camping',
    'Camping',
    _naService,
    _tile(_brown, (p) => p.tent(_white, _brown)),
  ),
  RoadSign(
    'picnic',
    'Picnic area',
    _naService,
    _tile(_brown, (p) => p.picnic(_white)),
  ),
  RoadSign(
    'hiking',
    'Hiking',
    _naService,
    _tile(_brown, (p) => p.walker(_white)),
  ),
  for (final n in const [7, 42, 95])
    RoadSign('interstate_$n', 'Interstate $n', _naShield, (p) {
      _plate(p, _naShield, _white, [(.06, _blue)]);
      p
        ..rect(0, .8, 2.4, .5, _red)
        ..rect(0, .5, 2.4, .07, _white)
        ..text('INTERSTATE', 0, .71, .2, _white, fit: 1.2)
        ..text('$n', 0, -.18, .84, _white, fit: 1.3);
    }, value: n),
  for (final n in const [9, 66, 101])
    RoadSign('us_route_$n', 'US route $n', _naService, (p) {
      _plate(p, _naService, _black, []);
      p
        ..poly([
          (-.55, .84),
          (-.3, .9),
          (0, .8),
          (.3, .9),
          (.55, .84),
          (.82, .5),
          (.72, .1),
          (.84, -.3),
          (.6, -.68),
          (.2, -.76),
          (0, -.92),
          (-.2, -.76),
          (-.6, -.68),
          (-.84, -.3),
          (-.72, .1),
          (-.82, .5),
        ], _white)
        ..text('$n', 0, -.02, .8, _black, fit: 1.2);
    }, value: n),
  for (final n in const [3, 28, 140])
    RoadSign('state_route_$n', 'State route $n', _naService, (p) {
      _plate(p, _naService, _black, []);
      p
        ..disc(0, 0, .9, _white)
        ..text('$n', 0, 0, .86, _black, fit: 1.35);
    }, value: n),
];

final _naShield = SignPlate(.6, .6, const [
  (-.62, .98),
  (0, .86),
  (.62, .98),
  (.92, .45),
  (.9, -.12),
  (.6, -.6),
  (0, -.98),
  (-.6, -.6),
  (-.9, -.12),
  (-.92, .45),
], round: .08);

SignDraw _lines(
  SignPlate s,
  int c,
  List<(String, double)> words, {
  int ink = _white,
  SignDraw? more,
  double y = 0,
  double gap = .14,
  double? fit,
}) => (p) {
  _plate(p, s, c, [(.04, ink), (.075, c)]);
  _words(p, words, ink, y: y, gap: gap, fit: fit ?? s.w / s.unit - .5);
  more?.call(p);
};

final _naWide = _board(2, 1);

final _naBoards = <RoadSign>[
  RoadSign(
    'exit_right',
    'Exit, up to the right',
    _naWide,
    _lines(
      _naWide,
      _green,
      [('EXIT 12', .5)],
      y: .3,
      fit: 2,
      more: (p) => p.arrow([(.95, -.72), (1.6, .3)], .22, _white),
    ),
  ),
  RoadSign(
    'exit_only',
    'Exit only lane',
    _naWide,
    _lines(
      _naWide,
      _green,
      [('DOWNTOWN', .5)],
      y: .45,
      more: (p) {
        p
          ..rect(0, -.5, 3.8, .7, _yellow, r: .06)
          ..text('EXIT', -.95, -.5, .4, _black)
          ..text('ONLY', .95, -.5, .4, _black)
          ..arrow([(0, -.24), (0, -.8)], .16, _black);
      },
    ),
  ),
  RoadSign(
    'exit_distance',
    'Exit in one mile',
    _naWide,
    _lines(_naWide, _green, [('LAKE ROAD', .46), ('EXIT 1 MILE', .4)], gap: .3),
  ),
  RoadSign(
    'two_places',
    'Two places, arrows',
    _naWide,
    _lines(
      _naWide,
      _green,
      const [],
      more: (p) {
        p
          ..text('HARBOR', .3, .44, .46, _white, fit: 2.4)
          ..text('OLD TOWN', .3, -.44, .46, _white, fit: 2.4)
          ..arrow([(-1.6, .15), (-1.6, .78)], .16, _white)
          ..arrow([(-1.3, -.44), (-1.85, -.44)], .16, _white);
      },
    ),
  ),
  RoadSign(
    'distances',
    'Distances',
    _naWide,
    _lines(
      _naWide,
      _green,
      const [],
      more: (p) {
        for (final (y, name, n) in const [
          (.5, 'NORTH BAY', '8'),
          (0.0, 'CEDAR', '27'),
          (-.5, 'MESA', '64'),
        ]) {
          p
            ..text(name, -.5, y, .34, _white, fit: 2.3)
            ..text(n, 1.45, y, .34, _white);
        }
      },
    ),
  ),
  RoadSign(
    'street_name',
    'Street name over a crossing',
    _naWide,
    _lines(_naWide, _green, [('MAIN ST', .8)]),
  ),
  RoadSign(
    'rest_area',
    'Rest area',
    _naWide,
    _lines(_naWide, _blue, [('REST AREA', .5), ('NEXT RIGHT', .4)], gap: .3),
  ),
  RoadSign(
    'services',
    'Services at the next exit',
    _naWide,
    _lines(
      _naWide,
      _blue,
      [('NEXT EXIT', .34)],
      y: -.62,
      more: (p) {
        for (final (i, d) in <SignDraw>[
          (p) => p.fuel(_white, _blue),
          (p) => p.cutlery(_white),
          (p) => p.bed(_white),
        ].indexed) {
          p.at(-1.2 + i * 1.2, .28, .46, () => d(p));
        }
      },
    ),
  ),
  RoadSign(
    'scenic',
    'Scenic overlook',
    _naWide,
    _lines(_naWide, _brown, [('SCENIC', .5), ('OVERLOOK', .5)], gap: .26),
  ),
  RoadSign(
    'welcome',
    'Welcome',
    _naWide,
    _lines(_naWide, _blue, [('WELCOME', .6), ('DRIVE SAFELY', .3)], gap: .3),
  ),
  RoadSign(
    'toll',
    'Toll plaza ahead',
    _naWide,
    _lines(_naWide, _green, [('TOLL PLAZA', .5), ('1 MILE', .4)], gap: .3),
  ),
  RoadSign(
    'weigh_station',
    'Weigh station',
    _naWide,
    _lines(_naWide, _green, [('WEIGH', .5), ('STATION', .5)], gap: .26),
  ),
];

final _naSets = <RoadSignSet>[
  RoadSignSet(
    'rsNaRules',
    'north_america',
    'rules',
    'Road sign: North America, rules',
    _naRules,
    post: SignPost.square,
  ),
  RoadSignSet(
    'rsNaWarning',
    'north_america',
    'warning',
    'Road sign: North America, warning',
    _naWarning,
    post: SignPost.square,
  ),
  RoadSignSet(
    'rsNaWork',
    'north_america',
    'road_work',
    'Road sign: North America, road work',
    _naWork,
    post: SignPost.square,
  ),
  RoadSignSet(
    'rsNaGuide',
    'north_america',
    'guide',
    'Road sign: North America, routes and services',
    _naGuide,
    post: SignPost.square,
  ),
  RoadSignSet(
    'rsNaBoard',
    'north_america',
    'board',
    'Road sign: North America, big board',
    _naBoards,
    top: 3.2,
    post: SignPost.pair,
  ),
];
