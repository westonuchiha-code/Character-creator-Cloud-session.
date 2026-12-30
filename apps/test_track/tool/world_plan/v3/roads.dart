// The third plan of the world: the same places as the second, every road
// composed corner by corner as a piece of race track.
//
// World metres, the middle at (0, 0), X east, Z south, +Y up. 1,920 x 1,728 m.
//
// GATES are the places roads meet: a point, the way the road runs through it
// (degrees: 0 north, 90 east, 180 south, 270 west) and a height. Roads only
// ever meet a gate along its line, so every junction is a fork or a merge
// and a race's line through it is smooth.
//
// A ROAD starts at a gate ('A': leaving the way the gate points; 'A~': the
// other way) and is a sequence of:
//   ['s', metres]                      a straight
//   ['l' | 'r', radius, degrees]       a bend left or right; a 4th item
//                                      'bank' marks it banked
//   ['p', x, z, heading(, y)]         two bends (or a straight, or a
//                                      hairpin) that bring it through that
//                                      point on that heading: legs and
//                                      hairpins are set out this way
//   ['to', gate]                       two bends (or a straight) that bring
//                                      it onto that gate along its line
//                                      ('B': arriving the way it points;
//                                      'B~': arriving the other way)
//   ['y', metres]                      its height here
//   ['mark', 'crest' | 'jump']         a crest or a jump here
// and ends with a 'to'.
library;

const size = [1920.0, 1728.0];

/// Racing widths, metres: room for several kei cars (1.48 m) side by side
/// and to slide in.
const widths = {
  'highway': 22.0, // two carriageways of 9 m and a divider
  'avenue': 14.0,
  'street': 11.0,
  'pass': 9.0,
  'link': 8.0,
  'shortcut': 5.0,
};

/// Gates: [x, z, heading, y].
const gates = <String, List<double>>{
  // Highway.
  'HW0': [-960, -215, 115, 22],
  'HA': [-640, -75, 95, 14],
  'HB': [-250, -122, 92, 9],
  'HC': [345, -122, 85, 9],
  'HD': [650, -45, 80, 10],
  'HW1': [960, -70, 95, 12],
  // Beach.
  'E1': [-760, 775, 90, 3],
  'E2': [-400, 775, 90, 3],
  'E3': [-470, 715, 270, 4],
  'E8': [-730, 715, 270, 4],
  'E4': [-760, 715, 270, 4],
  'EP': [-340, 690, 0, 4],
  'E5': [-370, 420, 0, 6],
  'E7': [-620, 330, 262, 9],
  'E10': [-730, 322, 255, 9],
  'E6': [-790, 318, 250, 8],
  'EA': [-675, 250, 200, 11],
  // Centre.
  'Q1': [-200, 365, 90, 5],
  'QW': [-140, 365, 90, 4],
  'QS': [-65, 365, 90, 4],
  'Q3': [200, 365, 90, 4],
  'QB': [255, 365, 90, 4],
  'QE': [345, 365, 90, 5],
  'W1': [-190, 140, 0, 16],
  'WN': [-190, -165, 0, 18],
  'N1': [-95, -262, 84, 19],
  'N3': [100, -272, 92, 19],
  'N2': [205, -268, 84, 19],
  'X1': [245, 300, 0, 5],
  'XS': [300, 300, 180, 6],
  'T1': [40, -95, 90, 29],
  'T2': [40, 55, 270, 29],
  'T3': [-35, -20, 0, 29],
  // Docks.
  'K2': [510, 70, 90, 5],
  'KY': [600, 70, 90, 5],
  'K3': [820, 70, 90, 5],
  'K4': [880, 130, 180, 4],
  'K5': [880, 560, 180, 4],
  'K6': [762, 708, 262, 4],
  'KS': [690, 702, 268, 4],
  'K7': [500, 700, 270, 4],
  'K8': [450, 650, 0, 4],
  'KW': [450, 315, 0, 5],
  'K9': [450, 130, 0, 5],
  'KF': [740, 540, 180, 4],
  // Foothills.
  'D1': [-510, -390, 0, 26],
  'D2': [-330, -480, 80, 38],
  'D4': [-125, -505, 100, 38],
  'DM': [80, -462, 78, 37],
  'D6': [330, -430, 95, 34],
  'D8': [620, -385, 70, 30],
  'U1': [545, -640, 320, 48],
  'U2': [200, -770, 265, 58],
  'U3': [-200, -775, 258, 58],
  'U4': [-560, -590, 200, 46],
  // Island.
  'F1': [-150, 690, 90, 5],
  'FW': [-150, 770, 270, 5],
  'FT': [80, 665, 180, 5],
  // The tops of the passes.
  'TOP_W': [-720, -836, 85, 148],
  'TOP_E': [850, -822, 90, 142],
};

const roads = <Map<String, Object>>[
  // The spine.
  {
    'id': 'highway',
    'kind': 'highway',
    'from': 'HW0',
    'seq': [
      ['to', 'HA'],
      ['to', 'HB'],
      ['to', 'HC'],
      ['to', 'HD'],
      ['to', 'HW1'],
    ],
    'spans': [
      [
        'bridge',
        [-300.0, -116.0],
        [-262.0, -121.0],
      ],
      [
        'tunnel',
        [-150.0, -122.0],
        [262.0, -122.0],
      ],
      [
        'bridge',
        [395.0, -112.0],
        [460.0, -95.0],
      ],
    ],
  },
  {
    'id': 'l_beach',
    'kind': 'link',
    'from': 'HA',
    'seq': [
      ['s', 20],
      ['r', 60, 90],
      ['s', 60],
      ['to', 'EA'],
    ],
  },
  {
    'id': 'l_woods',
    'kind': 'link',
    'from': 'HA',
    'seq': [
      ['s', 20],
      ['l', 70, 95],
      ['p', -490.0, -260.0, 350.0],
      ['to', 'D1'],
    ],
  },
  {
    'id': 'l_centre_w',
    'kind': 'link',
    'from': 'HB',
    'seq': [
      ['p', -240.0, -122.0, 90.0],
      ['to', 'WN'],
    ],
  },
  {
    'id': 'l_centre_e',
    'kind': 'link',
    'from': 'N2',
    'seq': [
      ['s', 70],
      ['r', 60, 90],
      ['to', 'HC'],
    ],
  },
  {
    'id': 'l_docks',
    'kind': 'link',
    'from': 'HD~',
    'seq': [
      ['p', 560.0, 25.0, 180.0],
      ['to', 'KY'],
    ],
  },
  {
    'id': 'l_gorge',
    'kind': 'link',
    'from': 'HD~',
    'seq': [
      ['s', 20],
      ['r', 55, 80],
      ['s', 150],
      ['to', 'D8'],
    ],
  },

  // BEACH: a seafront straight shared by three circuits; fingers folded
  // beside each other behind it; one fast outer lap.
  {
    'id': 'e_front',
    'kind': 'avenue',
    'from': 'E1',
    'seq': [
      ['to', 'E2'],
    ],
  },
  {
    'id': 'e_hair_e',
    'kind': 'avenue',
    'from': 'E2',
    'seq': [
      ['p', -400.0, 715.0, 270.0],
      ['mark', 'bank'],
      ['to', 'E3'],
    ],
  },
  {
    'id': 'e_back',
    'kind': 'avenue',
    'from': 'E3',
    'seq': [
      ['p', -540.0, 715.0, 270.0],
      ['p', -590.0, 728.0, 270.0],
      ['p', -640.0, 715.0, 270.0],
      ['to', 'E8'],
    ],
  },
  {
    'id': 'e_back2',
    'kind': 'avenue',
    'from': 'E8',
    'seq': [
      ['to', 'E4'],
    ],
  },
  {
    'id': 'e_hair_w',
    'kind': 'avenue',
    'from': 'E4',
    'seq': [
      ['mark', 'bank'],
      ['to', 'E1'],
    ],
  },
  {
    'id': 'e_finger',
    'kind': 'street',
    'from': 'E3',
    'seq': [
      ['p', -510.0, 675.0, 0.0],
      ['p', -535.0, 500.0, 345.0],
      ['mark', 'crest'],
      ['p', -470.0, 492.0, 170.0],
      ['mark', 'bank'],
      ['p', -452.0, 615.0, 178.0],
      ['p', -420.0, 650.0, 90.0],
      ['p', -370.0, 600.0, 0.0],
      ['to', 'E5'],
    ],
  },
  {
    'id': 'e_pier',
    'kind': 'avenue',
    'from': 'E2',
    'seq': [
      ['s', 15],
      ['p', -340.0, 715.0, 0.0],
      ['mark', 'bank'],
      ['to', 'EP'],
    ],
  },
  {
    'id': 'e_bay',
    'kind': 'avenue',
    'from': 'EP',
    'seq': [
      ['p', -332.0, 560.0, 5.0],
      ['p', -345.0, 480.0, 350.0],
      ['to', 'E5'],
    ],
  },
  {
    'id': 'e_top',
    'kind': 'avenue',
    'from': 'E5',
    'seq': [
      ['p', -400.0, 365.0, 320.0],
      ['p', -500.0, 322.0, 280.0],
      ['mark', 'crest'],
      ['to', 'E7'],
    ],
  },
  {
    'id': 'e_top2',
    'kind': 'avenue',
    'from': 'E7',
    'seq': [
      ['to', 'E10'],
    ],
  },
  {
    'id': 'e_top3',
    'kind': 'avenue',
    'from': 'E10',
    'seq': [
      ['to', 'E6'],
    ],
  },
  {
    'id': 'e_west',
    'kind': 'avenue',
    'from': 'E6',
    'seq': [
      ['p', -872.0, 400.0, 190.0],
      ['mark', 'bank'],
      ['p', -865.0, 500.0, 170.0],
      ['p', -890.0, 580.0, 195.0],
      ['p', -875.0, 650.0, 172.0],
      ['mark', 'jump'],
      ['to', 'E1'],
    ],
  },
  {
    'id': 'e_dune',
    'kind': 'street',
    'from': 'E7',
    'seq': [
      ['p', -672.0, 385.0, 175.0],
      ['p', -650.0, 470.0, 160.0],
      ['p', -690.0, 550.0, 205.0],
      ['p', -665.0, 610.0, 165.0],
      ['mark', 'crest'],
      ['p', -668.0, 652.0, 185.0],
      ['to', 'E8'],
    ],
  },
  {
    'id': 'e_gate',
    'kind': 'street',
    'from': 'EA',
    'seq': [
      ['to', 'E10'],
    ],
  },
  {
    'id': 'e_bridge',
    'kind': 'avenue',
    'from': 'E5',
    'seq': [
      ['p', -310.0, 362.0, 90.0],
      ['to', 'Q1'],
    ],
    'spans': [
      [
        'bridge',
        [-295.0, 362.0],
        [-215.0, 365.0],
      ],
    ],
  },

  // CENTRE: the bayfront straight; legs stacked up the hill's faces, a
  // banked ring on top; a fast belt round its foot.
  {
    'id': 'q_front1',
    'kind': 'avenue',
    'from': 'Q1',
    'seq': [
      ['to', 'QW'],
    ],
  },
  {
    'id': 'q_front2',
    'kind': 'avenue',
    'from': 'QW',
    'seq': [
      ['to', 'QS'],
    ],
  },
  {
    'id': 'q_front3',
    'kind': 'avenue',
    'from': 'QS',
    'seq': [
      ['to', 'Q3'],
    ],
  },
  {
    'id': 'q_front4',
    'kind': 'avenue',
    'from': 'Q3',
    'seq': [
      ['to', 'QB'],
    ],
  },
  {
    'id': 'q_front5',
    'kind': 'avenue',
    'from': 'QB',
    'seq': [
      ['to', 'QE'],
    ],
    'spans': [
      [
        'bridge',
        [285.0, 365.0],
        [340.0, 365.0],
      ],
    ],
  },
  {
    'id': 'q_bridge',
    'kind': 'avenue',
    'from': 'QE',
    'seq': [
      ['p', 400.0, 365.0, 90.0],
      ['to', 'KW'],
    ],
  },
  {
    'id': 'b_sw',
    'kind': 'avenue',
    'from': 'QW~',
    'seq': [
      ['p', -190.0, 315.0, 0.0],
      ['to', 'W1'],
    ],
  },
  {
    'id': 'b_w',
    'kind': 'avenue',
    'from': 'W1',
    'seq': [
      ['p', -190.0, 40.0, 0.0],
      ['p', -210.0, -30.0, 0.0],
      ['p', -190.0, -100.0, 0.0],
      ['mark', 'crest'],
      ['to', 'WN'],
    ],
  },
  {
    'id': 'b_nw',
    'kind': 'avenue',
    'from': 'WN',
    'seq': [
      ['mark', 'bank'],
      ['to', 'N1'],
    ],
  },
  {
    'id': 'b_n1',
    'kind': 'avenue',
    'from': 'N1',
    'seq': [
      ['to', 'N3'],
    ],
  },
  {
    'id': 'b_n2',
    'kind': 'avenue',
    'from': 'N3',
    'seq': [
      ['to', 'N2'],
    ],
  },
  {
    'id': 'b_e',
    'kind': 'avenue',
    'from': 'N2',
    'seq': [
      ['p', 312.0, -170.0, 176.0],
      ['mark', 'bank'],
      ['p', 300.0, -60.0, 184.0],
      ['p', 320.0, 20.0, 180.0],
      ['p', 300.0, 100.0, 180.0],
      ['mark', 'crest'],
      ['to', 'XS'],
    ],
  },
  {
    'id': 'x_west',
    'kind': 'avenue',
    'from': 'XS',
    'seq': [
      ['p', 300.0, 325.0, 180.0],
      ['to', 'QB~'],
    ],
  },
  {
    'id': 'x_east',
    'kind': 'avenue',
    'from': 'XS',
    'seq': [
      ['p', 300.0, 320.0, 180.0],
      ['to', 'QE'],
    ],
  },
  {
    'id': 'x_hair',
    'kind': 'street',
    'from': 'XS',
    'seq': [
      ['mark', 'bank'],
      ['to', 'X1'],
    ],
  },
  {
    'id': 'x_in',
    'kind': 'street',
    'from': 'Q3',
    'seq': [
      ['p', 245.0, 320.0, 0.0],
      ['to', 'X1'],
    ],
  },
  {
    'id': 'c_east',
    'kind': 'street',
    'from': 'X1',
    'seq': [
      ['p', 245.0, 95.0, 0.0, 14.0],
      ['p', 205.0, 55.0, 270.0],
      ['mark', 'bank'],
      ['to', 'T2'],
    ],
  },
  {
    'id': 't_sw',
    'kind': 'street',
    'from': 'T2',
    'seq': [
      ['mark', 'bank'],
      ['to', 'T3'],
    ],
  },
  {
    'id': 't_nw',
    'kind': 'street',
    'from': 'T3',
    'seq': [
      ['to', 'T1'],
    ],
  },
  {
    'id': 't_e',
    'kind': 'street',
    'from': 'T1',
    'seq': [
      ['p', 115.0, -20.0, 180.0],
      ['mark', 'bank'],
      ['to', 'T2'],
    ],
  },
  {
    'id': 'c_north',
    'kind': 'street',
    'from': 'T1',
    'seq': [
      ['p', 120.0, -95.0, 90.0],
      ['p', 160.0, -135.0, 0.0, 26.0],
      ['mark', 'jump'],
      ['p', 158.0, -215.0, 2.0],
      ['to', 'N2'],
    ],
  },
  {
    'id': 'c_west',
    'kind': 'street',
    'from': 'W1',
    'seq': [
      ['p', -150.0, 100.0, 90.0],
      ['p', -80.0, 100.0, 90.0],
      ['p', -80.0, 60.0, 270.0],
      ['mark', 'bank'],
      ['p', -130.0, 60.0, 270.0],
      ['p', -130.0, 20.0, 90.0],
      ['mark', 'bank'],
      ['p', -75.0, 20.0, 90.0],
      ['to', 'T3'],
    ],
  },
  {
    'id': 'c_south',
    'kind': 'street',
    'from': 'T2',
    'seq': [
      ['s', 30],
      ['p', -25.0, 90.0, 180.0],
      ['mark', 'jump'],
      ['p', -25.0, 200.0, 180.0, 16.0],
      ['p', -40.0, 265.0, 180.0],
      ['p', -25.0, 325.0, 180.0],
      ['to', 'QS~'],
    ],
  },
  {
    'id': 'd_town',
    'kind': 'street',
    'from': 'DM',
    'seq': [
      ['r', 50, 100],
      ['p', 60.0, -320.0, 180.0],
      ['mark', 'crest'],
      ['to', 'N3'],
    ],
  },

  // DOCKS: four hard straights round the quays; long fingers folded
  // between the container rows.
  {
    'id': 'k_n1',
    'kind': 'avenue',
    'from': 'K2',
    'seq': [
      ['to', 'KY'],
    ],
  },
  {
    'id': 'k_n2',
    'kind': 'avenue',
    'from': 'KY',
    'seq': [
      ['to', 'K3'],
    ],
  },
  {
    'id': 'k_ne',
    'kind': 'avenue',
    'from': 'K3',
    'seq': [
      ['mark', 'bank'],
      ['to', 'K4'],
    ],
  },
  {
    'id': 'k_e',
    'kind': 'avenue',
    'from': 'K4',
    'seq': [
      ['to', 'K5'],
    ],
  },
  {
    'id': 'k_se',
    'kind': 'avenue',
    'from': 'K5',
    'seq': [
      ['p', 850.0, 660.0, 215.0],
      ['mark', 'bank'],
      ['to', 'K6'],
    ],
  },
  {
    'id': 'k_s1',
    'kind': 'avenue',
    'from': 'K6',
    'seq': [
      ['to', 'KS'],
    ],
  },
  {
    'id': 'k_s2',
    'kind': 'avenue',
    'from': 'KS',
    'seq': [
      ['to', 'K7'],
    ],
  },
  {
    'id': 'k_sw',
    'kind': 'avenue',
    'from': 'K7',
    'seq': [
      ['to', 'K8'],
    ],
  },
  {
    'id': 'k_w1',
    'kind': 'avenue',
    'from': 'K8',
    'seq': [
      ['p', 450.0, 560.0, 0.0],
      ['p', 430.0, 500.0, 0.0],
      ['p', 450.0, 440.0, 0.0],
      ['to', 'KW'],
    ],
  },
  {
    'id': 'k_w2',
    'kind': 'avenue',
    'from': 'KW',
    'seq': [
      ['to', 'K9'],
    ],
  },
  {
    'id': 'k_nw',
    'kind': 'avenue',
    'from': 'K9',
    'seq': [
      ['to', 'K2'],
    ],
  },
  {
    'id': 'y_fingers',
    'kind': 'street',
    'from': 'KY',
    'seq': [
      ['p', 640.0, 110.0, 180.0],
      ['p', 625.0, 380.0, 185.0],
      ['p', 678.0, 386.0, 10.0],
      ['mark', 'bank'],
      ['p', 705.0, 215.0, 8.0],
      ['p', 760.0, 205.0, 172.0],
      ['mark', 'bank'],
      ['p', 770.0, 400.0, 180.0],
      ['to', 'KF'],
    ],
  },
  {
    'id': 'y_west',
    'kind': 'street',
    'from': 'KF',
    'seq': [
      ['p', 740.0, 560.0, 180.0],
      ['p', 700.0, 600.0, 270.0],
      ['p', 660.0, 600.0, 270.0],
      ['p', 630.0, 612.0, 270.0],
      ['p', 600.0, 600.0, 270.0],
      ['p', 560.0, 600.0, 270.0],
      ['p', 520.0, 560.0, 0.0],
      ['p', 520.0, 200.0, 0.0],
      ['p', 480.0, 160.0, 270.0],
      ['to', 'K9'],
    ],
  },
  {
    'id': 'y_south',
    'kind': 'street',
    'from': 'KF',
    'seq': [
      ['p', 738.0, 640.0, 185.0],
      ['to', 'KS'],
    ],
  },

  // FOOTHILLS: one long flowing lap of fast esses, crests and a hairpin,
  // with two cuts across it by the lake.
  {
    'id': 'd_a',
    'kind': 'avenue',
    'from': 'D1',
    'seq': [
      ['p', -500.0, -450.0, 25.0],
      ['mark', 'crest'],
      ['p', -420.0, -500.0, 80.0],
      ['to', 'D2'],
    ],
  },
  {
    'id': 'd_b',
    'kind': 'avenue',
    'from': 'D2',
    'seq': [
      ['p', -265.0, -455.0, 75.0],
      ['p', -200.0, -482.0, 105.0],
      ['mark', 'jump'],
      ['to', 'D4'],
    ],
  },
  {
    'id': 'd_dam',
    'kind': 'avenue',
    'from': 'D4',
    'seq': [
      ['to', 'DM'],
    ],
    'spans': [
      [
        'bridge',
        [-70.0, -495.0],
        [40.0, -470.0],
      ],
    ],
  },
  {
    'id': 'd_c',
    'kind': 'avenue',
    'from': 'DM',
    'seq': [
      ['p', 205.0, -452.0, 90.0],
      ['to', 'D6'],
    ],
  },
  {
    'id': 'd_d',
    'kind': 'avenue',
    'from': 'D6',
    'seq': [
      ['p', 470.0, -425.0, 85.0],
      ['mark', 'crest'],
      ['to', 'D8'],
    ],
    'spans': [
      [
        'bridge',
        [470.0, -425.0],
        [545.0, -410.0],
      ],
    ],
  },
  {
    'id': 'd_n1',
    'kind': 'avenue',
    'from': 'D8',
    'seq': [
      ['p', 650.0, -455.0, 350.0],
      ['mark', 'bank'],
      ['p', 612.0, -560.0, 330.0],
      ['to', 'U1'],
    ],
  },
  {
    'id': 'd_n2',
    'kind': 'avenue',
    'from': 'U1',
    'seq': [
      ['p', 480.0, -715.0, 300.0],
      ['p', 380.0, -745.0, 255.0],
      ['mark', 'crest'],
      ['p', 290.0, -752.0, 280.0],
      ['to', 'U2'],
    ],
  },
  {
    'id': 'd_n3',
    'kind': 'avenue',
    'from': 'U2',
    'seq': [
      ['p', 0.0, -790.0, 266.0],
      ['to', 'U3'],
    ],
  },
  {
    'id': 'd_n4',
    'kind': 'avenue',
    'from': 'U3',
    'seq': [
      ['p', -330.0, -790.0, 262.0],
      ['p', -420.0, -760.0, 225.0],
      ['p', -500.0, -680.0, 215.0],
      ['to', 'U4'],
    ],
  },
  {
    'id': 'd_n5',
    'kind': 'avenue',
    'from': 'U4',
    'seq': [
      ['p', -600.0, -480.0, 182.0],
      ['mark', 'crest'],
      ['p', -600.0, -380.0, 180.0],
      ['mark', 'bank'],
      ['to', 'D1'],
    ],
  },
  {
    'id': 'd_lake_w',
    'kind': 'street',
    'from': 'D4',
    'seq': [
      ['p', -70.0, -565.0, 350.0],
      ['p', -100.0, -680.0, 335.0],
      ['to', 'U3'],
    ],
  },
  {
    'id': 'd_lake_e',
    'kind': 'street',
    'from': 'D6',
    'seq': [
      ['p', 385.0, -485.0, 0.0],
      ['p', 372.0, -600.0, 340.0],
      ['p', 300.0, -715.0, 300.0],
      ['to', 'U2'],
    ],
  },

  // ISLAND: a small circuit of its own.
  {
    'id': 'f_a',
    'kind': 'street',
    'from': 'F1',
    'seq': [
      ['p', -110.0, 690.0, 90.0],
      ['p', -70.0, 650.0, 0.0],
      ['p', -30.0, 610.0, 90.0],
      ['p', 40.0, 610.0, 90.0],
      ['p', 80.0, 650.0, 180.0],
      ['mark', 'bank'],
      ['to', 'FT'],
    ],
  },
  {
    'id': 'f_b',
    'kind': 'street',
    'from': 'FT',
    'seq': [
      ['p', 80.0, 680.0, 180.0],
      ['p', 50.0, 710.0, 270.0],
      ['p', -20.0, 710.0, 270.0],
      ['p', -50.0, 740.0, 180.0],
      ['p', -80.0, 770.0, 270.0],
      ['to', 'FW'],
    ],
  },
  {
    'id': 'f_c',
    'kind': 'street',
    'from': 'FW',
    'seq': [
      ['mark', 'bank'],
      ['to', 'F1'],
    ],
  },
  {
    'id': 'f_bridge',
    'kind': 'avenue',
    'from': 'FW',
    'seq': [
      ['s', 70],
      ['y', 12.0],
      ['p', -290.0, 755.0, 300.0],
      ['to', 'EP'],
    ],
    'spans': [
      [
        'bridge',
        [-200.0, 770.0],
        [-325.0, 730.0],
      ],
    ],
  },
  {
    'id': 'f_tunnel',
    'kind': 'avenue',
    'from': 'FT~',
    'seq': [
      ['p', 120.0, 625.0, 90.0],
      ['p', 220.0, 640.0, 100.0, -8.0],
      ['p', 380.0, 700.0, 90.0, -6.0],
      ['to', 'K7~'],
    ],
    'spans': [
      [
        'tunnel',
        [150.0, 628.0],
        [440.0, 700.0],
      ],
    ],
  },

  // The passes: bottom to top. Legs that curve, hairpins of different
  // sizes, esses between.
  {
    'id': 'p_west',
    'kind': 'pass',
    'from': 'U4',
    'seq': [
      ['p', -640.0, -640.0, 290.0],
      ['p', -760.0, -655.0, 262.0],
      ['p', -850.0, -640.0, 285.0],
      ['p', -905.0, -650.0, 270.0],
      ['p', -905.0, -700.0, 90.0],
      ['mark', 'bank'],
      ['p', -800.0, -688.0, 78.0],
      ['p', -700.0, -718.0, 100.0],
      ['mark', 'crest'],
      ['p', -660.0, -726.0, 90.0],
      ['p', -660.0, -768.0, 270.0],
      ['mark', 'bank'],
      ['p', -760.0, -782.0, 262.0],
      ['p', -860.0, -760.0, 288.0],
      ['p', -905.0, -768.0, 270.0],
      ['p', -905.0, -830.0, 90.0],
      ['mark', 'bank'],
      ['p', -820.0, -838.0, 92.0],
      ['to', 'TOP_W'],
    ],
  },
  {
    'id': 'p_east',
    'kind': 'pass',
    'from': 'D8',
    'seq': [
      ['p', 740.0, -372.0, 92.0],
      ['p', 850.0, -392.0, 72.0],
      ['p', 895.0, -400.0, 90.0],
      ['p', 895.0, -452.0, 270.0],
      ['mark', 'bank'],
      ['p', 810.0, -456.0, 262.0],
      ['p', 750.0, -480.0, 295.0],
      ['p', 722.0, -498.0, 270.0],
      ['p', 722.0, -544.0, 90.0],
      ['mark', 'bank'],
      ['p', 790.0, -552.0, 82.0],
      ['p', 860.0, -578.0, 106.0],
      ['mark', 'crest'],
      ['p', 905.0, -590.0, 90.0],
      ['p', 905.0, -648.0, 270.0],
      ['mark', 'bank'],
      ['p', 810.0, -652.0, 270.0],
      ['p', 745.0, -685.0, 320.0],
      ['p', 725.0, -745.0, 5.0],
      ['p', 765.0, -805.0, 60.0],
      ['to', 'TOP_E'],
    ],
  },
];

/// The races: gates in order; each is driven both ways. `corners` is the
/// sequence a driver meets, the first way round.
const races = <Map<String, Object>>[
  {
    'n': 1,
    'name': 'Esplanade',
    'kind': 'circuit',
    'colour': 0xFFFF5FA2,
    'via': ['E1', 'E2', 'EP', 'E5', 'E7', 'E10', 'E6', 'E1'],
    'corners': 'Seafront straight 360 m, banked pier bend, bay straight, long left, top straight, square left, shore esses and a jump, a fast sweep back onto the seafront.',
  },
  {
    'n': 2,
    'name': 'Paperclip',
    'kind': 'circuit',
    'colour': 0xFFFF9A2E,
    'via': ['E1', 'E2', 'E3', 'E8', 'E4', 'E1'],
    'corners': 'Seafront straight, banked hairpin, back straight with a chicane, banked hairpin: a drag strip you slide at both ends.',
  },
  {
    'n': 3,
    'name': 'Crown',
    'kind': 'circuit',
    'colour': 0xFFE23A5A,
    'via': ['X1', 'T2', 'T3', 'T1', 'N2', 'XS', 'X1'],
    'corners': 'Climb straight, banked left onto the hill leg, half the ring, jump off the north side, banked right, downhill esses and a crest, hairpin at the bottom.',
  },
  {
    'n': 4,
    'name': 'Belt',
    'kind': 'circuit',
    'colour': 0xFF8A5CF0,
    'via': ['QW', 'W1', 'WN', 'N1', 'N3', 'N2', 'XS', 'QB', 'Q3', 'QS', 'QW'],
    'corners': 'Square right off the bayfront, west leg with a kink and a crest, banked right, the north straight, banked right, downhill esses, square right, the bayfront straight.',
  },
  {
    'n': 5,
    'name': 'Switchback',
    'kind': 'circuit',
    'colour': 0xFF18A999,
    'via': ['QW', 'W1', 'T3', 'T1', 'T2', 'QS', 'QW'],
    'corners': 'Two stacked hairpins up the west face, three quarters of the banked ring, a jump and esses down the south face, the bayfront.',
  },
  {
    'n': 6,
    'name': 'Container ring',
    'kind': 'circuit',
    'colour': 0xFF3F7BFF,
    'via': [
      'K2',
      'KY',
      'K3',
      'K4',
      'K5',
      'K6',
      'KS',
      'K7',
      'K8',
      'KW',
      'K9',
      'K2',
    ],
    'corners': 'Four hard straights (the east quay is 430 m), two square bends, one long banked double bend, a kink on the west quay.',
  },
  {
    'n': 7,
    'name': 'Yard',
    'kind': 'circuit',
    'colour': 0xFF00B3D4,
    'via': ['K9', 'K2', 'KY', 'KF', 'K9'],
    'corners': 'Square right, a 270 m finger, banked hairpin, back up, banked hairpin, a 360 m finger, square right, chicane, square right, the long run home, left-right.',
  },
  {
    'n': 8,
    'name': 'Forest ring',
    'kind': 'circuit',
    'colour': 0xFF2E9E4F,
    'via': ['D1', 'D2', 'D4', 'DM', 'D6', 'D8', 'U1', 'U2', 'U3', 'U4', 'D1'],
    'corners': 'Esses and a crest, flat out with a jump, the dam straight, the gorge bridge, banked left, high esses, the long back stretch, a banked 180 degree hairpin.',
  },
  {
    'n': 9,
    'name': 'Bay loop',
    'kind': 'circuit',
    'colour': 0xFFF2B705,
    'via': [
      'Q1',
      'E5',
      'EP',
      'FW',
      'FT',
      'K7',
      'KS',
      'K6',
      'K5',
      'K4',
      'K3',
      'KY',
      'K2',
      'K9',
      'KW',
      'QE',
      'QB',
      'Q3',
      'QS',
      'QW',
      'Q1',
    ],
    'corners': 'River bridge, bay straight, the bay bridge, the island twists, the tunnel dip, three quay straights, the inlet bridge, the bayfront straight.',
  },
  {
    'n': 10,
    'name': 'Highway run',
    'kind': 'sprint',
    'colour': 0xFF5B6770,
    'via': ['HW0', 'HA', 'HB', 'HC', 'HD', 'HW1'],
    'corners': 'Flat out: long bends, the river bridge, the tunnel, the second bridge.',
  },
  {
    'n': 11,
    'name': 'Cross town',
    'kind': 'sprint',
    'colour': 0xFFB5179E,
    'via': [
      'E1',
      'E2',
      'EP',
      'E5',
      'Q1',
      'QW',
      'QS',
      'Q3',
      'X1',
      'T2',
      'T3',
      'T1',
      'N2',
      'XS',
      'QE',
      'KW',
      'K9',
      'K2',
      'KY',
      'KF',
      'KS',
      'K7',
    ],
    'corners': 'Seafront, pier bend, river bridge, bayfront, up the hill leg, half the ring, jump off the north side, downhill esses, inlet bridge, the yard fingers, the far quay.',
  },
  {
    'n': 12,
    'name': 'Dam dash',
    'kind': 'sprint',
    'colour': 0xFF0077B6,
    'via': ['HA', 'D1', 'D2', 'D4', 'DM', 'N3', 'N2', 'HC'],
    'corners': 'Off the highway, esses and a crest, a jump, the dam, a crest down to the town, the north straight, back on the highway.',
  },
  {
    'n': 13,
    'name': 'Crown ring',
    'kind': 'circuit',
    'colour': 0xFFFF2E93,
    'via': ['T1', 'T2', 'T3', 'T1'],
    'corners':
        'One banked circle round the hilltop, 75 m radius: hold the slide.',
  },
  {
    'n': 14,
    'name': 'West pass',
    'kind': 'run',
    'colour': 0xFFE85D04,
    'via': ['U4', 'TOP_W'],
    'corners': 'Sweeping esses, three banked hairpins of different size, a crest, fast stretches between.',
  },
  {
    'n': 15,
    'name': 'East pass',
    'kind': 'run',
    'colour': 0xFFD00000,
    'via': ['D8', 'TOP_E'],
    'corners': 'Open bends first, then three banked hairpins with esses and a crest between them.',
  },
  {
    'n': 16,
    'name': 'Dune fingers',
    'kind': 'circuit',
    'colour': 0xFF9C6644,
    'via': ['E1', 'E2', 'E3', 'E5', 'E7', 'E8', 'E4', 'E1'],
    'corners': 'Seafront straight, hairpin, square right, a finger up to a crest, hairpin, back down, left-left, bay straight, long left, top straight, square left, dune esses and a crest, hairpin.',
  },
  {
    'n': 17,
    'name': 'Island',
    'kind': 'circuit',
    'colour': 0xFF6A4C93,
    'via': ['F1', 'FT', 'FW', 'F1'],
    'corners': 'Left-right esses, a short straight, banked right, right, left-right, a straight, a banked 180.',
  },
];

/// Land and water, for the drawing.
const coast = <List<double>>[
  [-960, 100],
  [-932, 170],
  [-938, 400],
  [-930, 650],
  [-880, 800],
  [-700, 838],
  [-470, 822],
  [-365, 800],
  [-300, 640],
  [-300, 470],
  [-288, 402],
  [-230, 400],
  [-100, 402],
  [60, 420],
  [200, 404],
  [285, 410],
  [335, 470],
  [352, 600],
  [400, 760],
  [482, 812],
  [700, 820],
  [900, 795],
  [960, 705],
];
const island = [-45.0, 665.0, 215.0, 122.0];
const rivers = <List<List<double>>>[
  [
    [20, -492],
    [-60, -462],
    [-200, -330],
    [-262, -150],
    [-262, 100],
    [-245, 402],
  ],
  [
    [560, -864],
    [520, -500],
    [450, -250],
    [430, -100],
    [340, 120],
    [300, 300],
    [285, 412],
  ],
];
const lake = [140.0, -575.0, 140.0, 70.0];
const districtNames = <List<Object>>[
  ['BEACH', -610.0, 470.0, 0xFFFFE9C7],
  ['CENTRE', 40.0, 200.0, 0xFFFFD9DE],
  ['DOCKS', 650.0, 420.0, 0xFFD9DEF2],
  ['FOOTHILLS', -60.0, -640.0, 0xFFCFE8C4],
  ['ISLAND', -45.0, 668.0, 0xFFFFF1B8],
  ['WEST PASS', -790.0, -560.0, 0xFFD8D2C0],
  ['EAST PASS', 800.0, -460.0, 0xFFD8D2C0],
];
