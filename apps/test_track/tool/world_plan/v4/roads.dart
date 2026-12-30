// The fourth plan of the world: roads only. The second plan's density and
// winding with the third plan's race track (straights, hairpins, folded
// legs, forks), turned to odd angles, with dirt, cliff roads and shortcuts.
//
// World metres, X east, Z south, +Y up. From `west` (x) to x = 960: 2,208 m;
// from `north` (z) to z = 864: 2,016 m; 23 x 21 tiles of 96 m. (0, 0) is
// where it was in the earlier plans; the map grew north for the mountains
// and west, over open sea, for the sky track.
//
// A city with mountains round it and the sea side open. The ground between
// the roads is playing space too: `rocks` and the built-up blocks are the
// only walls; the mountain faces are steep but can be plunged down, from one
// leg of a pass to the leg below.
//
// GATES are the places roads meet: a point, the way the road runs through it
// (degrees: 0 north, 90 east, 180 south, 270 west) and a height. Roads only
// meet a gate along its line, so every junction is a fork or a merge.
//
// FRAMES turn a whole circuit about a pivot: gates named in `gateFrames`
// and the points of a road with a `frame` are given as if the circuit lay
// square, and are turned by the frame's degrees (clockwise) to where they
// really lie. So no circuit is square to the map or to its neighbour.
//
// A ROAD starts at a gate ('A': leaving the way the gate points; 'A~': the
// other way) and is a sequence of:
//   ['s', metres]                 a straight
//   ['l' | 'r', radius, degrees]  a bend left or right
//   ['p', x, z, heading(, y)]     two bends (or a straight, or a hairpin)
//                                 that bring it through that point on that
//                                 heading: legs and hairpins are set out so
//   ['to', gate]                  the same, onto a gate ('B~': arriving
//                                 against the way it points). 'road@0.4' is
//                                 a fork on that road's own line, that far
//                                 along it; also as a road's 'from'.
//   ['y', metres]                 its height here
//   ['mark', 'bank' | 'crest' | 'jump' | 'arch']
// and ends with a 'to'.
library;

const size = [2208.0, 2016.0];
const north = -1152.0;
const west = -1248.0;

/// Racing widths, metres.
const widths = {
  'highway': 22.0,
  'avenue': 14.0,
  'street': 11.0,
  'pass': 9.0,
  'link': 8.0,
  'dirt': 8.0,
  'sky': 10.0,
};

/// Frames: [pivot x, pivot z, degrees clockwise].
const frames = <String, List<double>>{
  'beach': [-600, 560, -7],
  'centre': [40, 60, 8],
  'docks': [665, 400, 11],
  'yard': [640, 380, 4],
};

const openEnds = {'HW0', 'HW1', 'TOP_E', 'TOP_N'};

/// Gates: [x, z, heading, y].
const gates = <String, List<double>>{
  // Highway.
  'HW0': [-960, -215, 115, 22],
  'HA': [-640, -75, 95, 14],
  'HB': [-255, -122, 92, 9],
  'HC': [412, -106, 76, 9],
  'HD': [650, -45, 80, 10],
  'HW1': [960, -70, 95, 12],
  // Beach (frame beach).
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
  'E11': [-868, 400, 190, 7],
  'EA': [-675, 250, 200, 11],
  // Centre (frame centre).
  'Q1': [-175, 365, 90, 5],
  'QW': [-130, 365, 90, 4],
  'QS': [-65, 365, 90, 4],
  'Q3': [200, 365, 90, 4],
  'QB': [245, 365, 90, 4],
  'QE': [335, 365, 90, 5],
  'W1': [-190, 140, 0, 16],
  'WN': [-190, -165, 0, 18],
  'N1': [-95, -262, 84, 19],
  'N3': [100, -272, 92, 19],
  'N2': [205, -268, 84, 19],
  'BE1': [328, -165, 172, 16],
  'X1': [240, 300, 0, 5],
  'XM': [240, 200, 0, 9],
  'XS': [288, 300, 184, 6],
  'S1': [-25, 205, 180, 16],
  'T1': [40, -95, 90, 29],
  'T2': [40, 55, 270, 29],
  'T3': [-35, -20, 0, 29],
  // Docks (frame docks; KM and KF: frame yard).
  'K2': [510, 70, 90, 5],
  'KY': [600, 70, 90, 5],
  'K3': [820, 70, 90, 5],
  'K4': [880, 130, 180, 4],
  'K5': [880, 540, 180, 4],
  'K6': [770, 700, 255, 4],
  'KS': [690, 672, 248, 4],
  'K7': [560, 628, 252, 4],
  'K8': [462, 548, 0, 4],
  'KW': [450, 315, 0, 5],
  'K9': [450, 130, 0, 5],
  'KM': [630, 330, 183, 4],
  'KF': [765, 520, 182, 4],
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
  // The cliff rally (dirt).
  'R1': [-800, 60, 110, 20],
  // The tops of the passes.
  'MB': [-500, 110, 110, 5],
  // The tops: the west pass and the sky track share theirs.
  'TOP_W': [-940, -1075, 270, 190],
  'TOP_E': [900, -1100, 20, 185],
  'TOP_N': [150, -1115, 85, 200],
  'SK1': [-1140, -420, 190, 122],
};

const gateFrames = <String, String>{
  'E1': 'beach',
  'E2': 'beach',
  'E3': 'beach',
  'E8': 'beach',
  'E4': 'beach',
  'EP': 'beach',
  'E5': 'beach',
  'E7': 'beach',
  'E10': 'beach',
  'E6': 'beach',
  'E11': 'beach',
  'EA': 'beach',
  'Q1': 'centre',
  'QW': 'centre',
  'QS': 'centre',
  'Q3': 'centre',
  'QB': 'centre',
  'QE': 'centre',
  'W1': 'centre',
  'WN': 'centre',
  'N1': 'centre',
  'N3': 'centre',
  'N2': 'centre',
  'BE1': 'centre',
  'X1': 'centre',
  'XM': 'centre',
  'XS': 'centre',
  'S1': 'centre',
  'T1': 'centre',
  'T2': 'centre',
  'T3': 'centre',
  'K2': 'docks',
  'KY': 'docks',
  'K3': 'docks',
  'K4': 'docks',
  'K5': 'docks',
  'K6': 'docks',
  'KS': 'docks',
  'K7': 'docks',
  'K8': 'docks',
  'KW': 'docks',
  'K9': 'docks',
  'KM': 'yard',
  'KF': 'yard',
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
      ['p', -150.0, -126.0, 92.0],
      ['p', 262.0, -126.0, 86.0],
      ['to', 'HC'],
      ['to', 'HD'],
      ['to', 'HW1'],
    ],
    'spans': [
      [
        'bridge',
        [-300.0, -118.0],
        [-262.0, -122.0],
      ],
      [
        'tunnel',
        [-130.0, -126.0],
        [262.0, -126.0],
      ],
      [
        'bridge',
        [395.0, -110.0],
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
    'spans': [
      [
        'bridge',
        [-562.0, 40.0],
        [-568.0, 85.0],
      ],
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
      ['to', 'WN'],
    ],
  },
  {
    'id': 'l_centre_e',
    'kind': 'link',
    'from': 'BE1',
    'seq': [
      ['to', 'HC'],
    ],
  },
  {
    'id': 'l_docks',
    'kind': 'link',
    'from': 'HD~',
    'seq': [
      ['l', 40, 80],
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

  // BEACH: the seafront straight shared by four circuits; fingers folded
  // behind it; the lighthouse fold; the palm esses down the middle.
  {
    'id': 'e_front',
    'kind': 'avenue',
    'frame': 'beach',
    'from': 'E1',
    'seq': [
      ['to', 'E2'],
    ],
  },
  {
    'id': 'e_hair_e',
    'kind': 'avenue',
    'frame': 'beach',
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
    'frame': 'beach',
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
    'frame': 'beach',
    'from': 'E8',
    'seq': [
      ['to', 'E4'],
    ],
  },
  {
    'id': 'e_hair_w',
    'kind': 'avenue',
    'frame': 'beach',
    'from': 'E4',
    'seq': [
      ['mark', 'bank'],
      ['to', 'E1'],
    ],
  },
  {
    'id': 'e_finger',
    'kind': 'street',
    'frame': 'beach',
    'from': 'E3',
    'seq': [
      ['p', -510.0, 675.0, 0.0],
      ['p', -535.0, 500.0, 345.0],
      ['mark', 'crest'],
      ['p', -470.0, 492.0, 170.0],
      ['mark', 'bank'],
      ['p', -452.0, 615.0, 178.0],
      ['p', -420.0, 650.0, 90.0],
      ['p', -372.0, 600.0, 0.0],
      ['p', -385.0, 500.0, 350.0],
      ['to', 'E5'],
    ],
  },
  {
    'id': 'e_pier',
    'kind': 'avenue',
    'frame': 'beach',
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
    'frame': 'beach',
    'from': 'EP',
    'seq': [
      ['p', -330.0, 560.0, 8.0],
      ['p', -340.0, 480.0, 345.0],
      ['to', 'E5'],
    ],
  },
  {
    'id': 'e_top',
    'kind': 'avenue',
    'frame': 'beach',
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
    'frame': 'beach',
    'from': 'E7',
    'seq': [
      ['to', 'E10'],
    ],
  },
  {
    'id': 'e_top3',
    'kind': 'avenue',
    'frame': 'beach',
    'from': 'E10',
    'seq': [
      ['to', 'E6'],
    ],
  },
  {
    'id': 'e_west',
    'kind': 'street',
    'frame': 'beach',
    'from': 'E6',
    'seq': [
      ['to', 'E11'],
      ['mark', 'bank'],
      ['p', -860.0, 500.0, 170.0],
      ['p', -888.0, 590.0, 195.0],
      ['p', -892.0, 690.0, 180.0],
      ['p', -852.0, 690.0, 0.0],
      ['mark', 'bank'],
      ['p', -846.0, 610.0, 8.0],
      ['p', -804.0, 606.0, 172.0],
      ['mark', 'bank'],
      ['p', -806.0, 690.0, 178.0],
      ['mark', 'jump'],
      ['to', 'E1'],
    ],
  },
  {
    'id': 'e_dune',
    'kind': 'street',
    'frame': 'beach',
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
    'id': 'e_palm',
    'kind': 'street',
    'frame': 'beach',
    'from': 'E10',
    'seq': [
      ['p', -762.0, 400.0, 172.0],
      ['p', -775.0, 470.0, 200.0],
      ['p', -740.0, 545.0, 150.0],
      ['p', -752.0, 625.0, 195.0],
      ['p', -748.0, 668.0, 180.0],
      ['to', 'E4'],
    ],
  },
  {
    'id': 'e_gate',
    'kind': 'street',
    'frame': 'beach',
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
      ['to', 'Q1'],
    ],
    'spans': [
      [
        'bridge',
        [-300.0, 345.0],
        [-235.0, 332.0],
      ],
    ],
  },

  // The cliff rally: dirt, along the cliff edge above the sea, a jump.
  {
    'id': 'r_cliff',
    'kind': 'dirt',
    'from': 'E6',
    'seq': [
      ['p', -868.0, 235.0, 330.0],
      ['p', -895.0, 150.0, 355.0],
      ['p', -878.0, 70.0, 12.0],
      ['p', -892.0, -10.0, 350.0],
      ['mark', 'crest'],
      ['p', -862.0, -62.0, 70.0],
      ['mark', 'bank'],
      ['to', 'R1'],
    ],
  },
  {
    'id': 'r_scrub',
    'kind': 'dirt',
    'from': 'R1',
    'seq': [
      ['p', -755.0, 105.0, 165.0],
      ['p', -770.0, 215.0, 175.0],
      ['p', -745.0, 265.0, 150.0],
      ['to', 'E10'],
    ],
  },
  // Down a ravine under the slip road's bridge, a big jump, and round the
  // mud bowl (the derby ground), then back to the beach.
  {
    'id': 'r_ravine',
    'kind': 'dirt',
    'from': 'R1',
    'seq': [
      ['p', -735.0, 40.0, 100.0, 14.0],
      ['mark', 'jump'],
      ['p', -650.0, 60.0, 80.0, 6.0],
      ['p', -570.0, 68.0, 95.0, 5.0],
      ['to', 'MB'],
    ],
  },
  {
    'id': 'r_bowl',
    'kind': 'dirt',
    'from': 'MB',
    'seq': [
      ['p', -420.0, 70.0, 70.0, 5.0],
      ['p', -335.0, 125.0, 170.0, 5.0],
      ['mark', 'bank'],
      ['p', -400.0, 195.0, 265.0, 5.0],
      ['p', -480.0, 190.0, 262.0, 6.0],
      ['to', 'l_beach@0.8'],
    ],
  },

  // CENTRE: wraps its hill. The bayfront straight; legs up three faces to
  // the banked ring; a fast belt round the foot; the terrace esses across
  // the south face.
  {
    'id': 'q_front1',
    'kind': 'avenue',
    'frame': 'centre',
    'from': 'Q1',
    'seq': [
      ['to', 'QW'],
    ],
  },
  {
    'id': 'q_front2',
    'kind': 'avenue',
    'frame': 'centre',
    'from': 'QW',
    'seq': [
      ['to', 'QS'],
    ],
  },
  {
    'id': 'q_front3',
    'kind': 'avenue',
    'frame': 'centre',
    'from': 'QS',
    'seq': [
      ['to', 'Q3'],
    ],
  },
  {
    'id': 'q_front4',
    'kind': 'avenue',
    'frame': 'centre',
    'from': 'Q3',
    'seq': [
      ['to', 'QB'],
    ],
  },
  {
    'id': 'q_front5',
    'kind': 'avenue',
    'frame': 'centre',
    'from': 'QB',
    'seq': [
      ['to', 'QE'],
    ],
    'spans': [
      [
        'bridge',
        [262.0, 398.0],
        [300.0, 404.0],
      ],
    ],
  },
  {
    'id': 'q_bridge',
    'kind': 'avenue',
    'from': 'QE',
    'seq': [
      ['p', 400.0, 380.0, 60.0],
      ['to', 'KW'],
    ],
  },
  {
    'id': 'b_sw',
    'kind': 'avenue',
    'frame': 'centre',
    'from': 'QW~',
    'seq': [
      ['p', -175.0, 340.0, 330.0],
      ['p', -196.0, 270.0, 355.0],
      ['mark', 'bank'],
      ['to', 'W1'],
    ],
  },
  {
    'id': 'b_w',
    'kind': 'avenue',
    'frame': 'centre',
    'from': 'W1',
    'seq': [
      ['p', -186.0, 60.0, 5.0],
      ['p', -212.0, -20.0, 350.0],
      ['p', -196.0, -100.0, 12.0],
      ['mark', 'crest'],
      ['to', 'WN'],
    ],
  },
  {
    'id': 'b_nw',
    'kind': 'avenue',
    'frame': 'centre',
    'from': 'WN',
    'seq': [
      ['p', -170.0, -225.0, 35.0],
      ['mark', 'bank'],
      ['to', 'N1'],
    ],
  },
  {
    'id': 'b_n1',
    'kind': 'avenue',
    'frame': 'centre',
    'from': 'N1',
    'seq': [
      ['p', -20.0, -258.0, 95.0],
      ['p', 30.0, -278.0, 80.0],
      ['to', 'N3'],
    ],
  },
  {
    'id': 'b_n2',
    'kind': 'avenue',
    'frame': 'centre',
    'from': 'N3',
    'seq': [
      ['to', 'N2'],
    ],
  },
  {
    'id': 'b_ne',
    'kind': 'avenue',
    'frame': 'centre',
    'from': 'N2',
    'seq': [
      ['mark', 'bank'],
      ['to', 'BE1'],
    ],
  },
  {
    'id': 'b_e',
    'kind': 'avenue',
    'frame': 'centre',
    'from': 'BE1',
    'seq': [
      ['p', 332.0, -60.0, 186.0],
      ['p', 305.0, 40.0, 200.0],
      ['p', 300.0, 120.0, 170.0],
      ['mark', 'crest'],
      ['p', 296.0, 220.0, 188.0],
      ['to', 'XS'],
    ],
  },
  {
    'id': 'x_west',
    'kind': 'avenue',
    'frame': 'centre',
    'from': 'XS',
    'seq': [
      ['to', 'QB~'],
    ],
  },
  {
    'id': 'x_hair',
    'kind': 'street',
    'frame': 'centre',
    'from': 'XS',
    'seq': [
      ['mark', 'bank'],
      ['to', 'X1'],
    ],
  },
  {
    'id': 'x_in',
    'kind': 'street',
    'frame': 'centre',
    'from': 'Q3',
    'seq': [
      ['to', 'X1'],
    ],
  },
  {
    'id': 'c_east1',
    'kind': 'street',
    'frame': 'centre',
    'from': 'X1',
    'seq': [
      ['to', 'XM'],
    ],
  },
  {
    'id': 'c_east2',
    'kind': 'street',
    'frame': 'centre',
    'from': 'XM',
    'seq': [
      ['p', 236.0, 120.0, 355.0, 13.0],
      ['p', 200.0, 62.0, 285.0],
      ['mark', 'bank'],
      ['p', 110.0, 50.0, 265.0],
      ['to', 'T2'],
    ],
  },
  {
    'id': 't_sw',
    'kind': 'street',
    'frame': 'centre',
    'from': 'T2',
    'seq': [
      ['mark', 'bank'],
      ['to', 'T3'],
    ],
  },
  {
    'id': 't_nw',
    'kind': 'street',
    'frame': 'centre',
    'from': 'T3',
    'seq': [
      ['to', 'T1'],
    ],
  },
  {
    'id': 't_e',
    'kind': 'street',
    'frame': 'centre',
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
    'frame': 'centre',
    'from': 'T1',
    'seq': [
      ['p', 115.0, -98.0, 85.0],
      ['p', 165.0, -140.0, 10.0, 26.0],
      ['mark', 'jump'],
      ['p', 150.0, -215.0, 350.0],
      ['to', 'N2'],
    ],
  },
  {
    'id': 'c_nw',
    'kind': 'street',
    'frame': 'centre',
    'from': 'T3',
    'seq': [
      ['p', -40.0, -90.0, 350.0, 27.0],
      ['p', -95.0, -150.0, 300.0],
      ['mark', 'crest'],
      ['p', -160.0, -205.0, 250.0],
      ['to', 'WN~'],
    ],
  },
  {
    'id': 'c_west',
    'kind': 'street',
    'frame': 'centre',
    'from': 'W1',
    'seq': [
      ['p', -150.0, 100.0, 90.0],
      ['p', -78.0, 108.0, 80.0],
      ['p', -74.0, 66.0, 262.0],
      ['mark', 'bank'],
      ['p', -135.0, 56.0, 275.0],
      ['p', -132.0, 16.0, 95.0],
      ['mark', 'bank'],
      ['p', -75.0, 20.0, 90.0],
      ['to', 'T3'],
    ],
  },
  {
    'id': 'c_south1',
    'kind': 'street',
    'frame': 'centre',
    'from': 'T2',
    'seq': [
      ['s', 30],
      ['p', -25.0, 90.0, 180.0],
      ['mark', 'jump'],
      ['to', 'S1'],
    ],
  },
  {
    'id': 'c_south2',
    'kind': 'street',
    'frame': 'centre',
    'from': 'S1',
    'seq': [
      ['p', -42.0, 265.0, 190.0],
      ['p', -25.0, 325.0, 172.0],
      ['to', 'QS~'],
    ],
  },
  {
    'id': 't_mid',
    'kind': 'street',
    'frame': 'centre',
    'from': 'S1',
    'seq': [
      ['p', 10.0, 245.0, 95.0],
      ['p', 70.0, 228.0, 70.0],
      ['p', 130.0, 250.0, 110.0],
      ['p', 190.0, 245.0, 75.0],
      ['mark', 'arch'],
      ['to', 'XM'],
    ],
  },
  {
    'id': 'd_town',
    'kind': 'street',
    'from': 'D6~',
    'seq': [
      ['s', 30],
      ['l', 90, 40],
      ['p', 130.0, -325.0, 180.0],
      ['mark', 'crest'],
      ['to', 'N3'],
    ],
  },
  // Streets through the hearts of the blocks.
  {
    'id': 'c_market',
    'kind': 'street',
    'from': 'b_sw@0.5',
    'seq': [
      ['p', -160.0, 200.0, 75.0],
      ['p', -100.0, 215.0, 110.0],
      ['to', 'c_south2@0.4'],
    ],
  },
  {
    'id': 'c_lantern',
    'kind': 'street',
    'from': 'c_south2@0.62',
    'seq': [
      ['p', 20.0, 305.0, 95.0],
      ['p', 100.0, 312.0, 90.0],
      ['p', 160.0, 305.0, 70.0],
      ['to', 'c_east1@0.5'],
    ],
  },
  {
    'id': 'c_temple',
    'kind': 'street',
    'from': 'c_east2@0.12',
    'seq': [
      ['p', 262.0, 110.0, 30.0],
      ['p', 268.0, 20.0, 350.0],
      ['p', 240.0, -70.0, 345.0],
      ['p', 235.0, -150.0, 10.0],
      ['to', 'b_ne@0.5'],
    ],
  },
  {
    'id': 'c_north2',
    'kind': 'street',
    'from': 'b_nw@0.6',
    'seq': [
      ['p', -60.0, -215.0, 110.0],
      ['p', 20.0, -190.0, 95.0],
      ['p', 90.0, -200.0, 70.0],
      ['to', 'c_north@0.72'],
    ],
  },

  // DOCKS: hard straights and square bends at angles to each other; the
  // yard's fingers between the container rows; a ramp over them.
  {
    'id': 'k_n1',
    'kind': 'avenue',
    'frame': 'docks',
    'from': 'K2',
    'seq': [
      ['to', 'KY'],
    ],
  },
  {
    'id': 'k_n2',
    'kind': 'avenue',
    'frame': 'docks',
    'from': 'KY',
    'seq': [
      ['p', 710.0, 54.0, 90.0],
      ['to', 'K3'],
    ],
  },
  {
    'id': 'k_ne',
    'kind': 'avenue',
    'frame': 'docks',
    'from': 'K3',
    'seq': [
      ['mark', 'bank'],
      ['to', 'K4'],
    ],
  },
  {
    'id': 'k_e',
    'kind': 'avenue',
    'frame': 'docks',
    'from': 'K4',
    'seq': [
      ['p', 902.0, 330.0, 180.0],
      ['to', 'K5'],
    ],
  },
  {
    'id': 'k_crane',
    'kind': 'street',
    'frame': 'docks',
    'from': 'k_n2@0.78',
    'seq': [
      ['p', 818.0, 125.0, 180.0],
      ['p', 800.0, 220.0, 190.0],
      ['p', 838.0, 320.0, 170.0],
      ['p', 808.0, 430.0, 188.0],
      ['to', 'k_se@0.3'],
    ],
  },
  {
    'id': 'k_se',
    'kind': 'avenue',
    'frame': 'docks',
    'from': 'K5',
    'seq': [
      ['p', 860.0, 640.0, 205.0],
      ['mark', 'bank'],
      ['to', 'K6'],
    ],
  },
  {
    'id': 'k_s1',
    'kind': 'avenue',
    'frame': 'docks',
    'from': 'K6',
    'seq': [
      ['to', 'KS'],
    ],
  },
  {
    'id': 'k_s2',
    'kind': 'avenue',
    'frame': 'docks',
    'from': 'KS',
    'seq': [
      ['to', 'K7'],
    ],
  },
  {
    'id': 'k_sw',
    'kind': 'street',
    'frame': 'docks',
    'from': 'K7',
    'seq': [
      ['p', 508.0, 612.0, 272.0],
      ['mark', 'bank'],
      ['to', 'K8'],
    ],
  },
  {
    'id': 'k_w1',
    'kind': 'avenue',
    'frame': 'docks',
    'from': 'K8',
    'seq': [
      ['p', 462.0, 480.0, 355.0],
      ['p', 440.0, 420.0, 345.0],
      ['p', 446.0, 360.0, 8.0],
      ['to', 'KW'],
    ],
  },
  {
    'id': 'k_w2',
    'kind': 'avenue',
    'frame': 'docks',
    'from': 'KW',
    'seq': [
      ['to', 'K9'],
    ],
  },
  {
    'id': 'k_nw',
    'kind': 'avenue',
    'frame': 'docks',
    'from': 'K9',
    'seq': [
      ['to', 'K2'],
    ],
  },
  {
    'id': 'y_f1',
    'kind': 'street',
    'frame': 'yard',
    'from': 'KY',
    'seq': [
      ['p', 642.0, 130.0, 180.0],
      ['to', 'KM'],
    ],
  },
  {
    'id': 'y_f2',
    'kind': 'street',
    'frame': 'yard',
    'from': 'KM',
    'seq': [
      ['p', 625.0, 400.0, 185.0],
      ['p', 678.0, 406.0, 10.0],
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
    'frame': 'yard',
    'from': 'KF',
    'seq': [
      ['p', 760.0, 560.0, 190.0],
      ['p', 715.0, 600.0, 265.0],
      ['p', 665.0, 592.0, 280.0],
      ['p', 630.0, 606.0, 258.0],
      ['p', 590.0, 590.0, 285.0],
      ['p', 545.0, 570.0, 320.0],
      ['p', 520.0, 500.0, 355.0],
      ['p', 535.0, 330.0, 8.0],
      ['p', 520.0, 210.0, 350.0],
      ['p', 485.0, 168.0, 280.0],
      ['to', 'K9'],
    ],
  },
  {
    'id': 'y_south',
    'kind': 'street',
    'from': 'KF',
    'seq': [
      ['to', 'KS'],
    ],
  },
  {
    'id': 'k_ramp',
    'kind': 'street',
    'from': 'KW',
    'seq': [
      ['p', 540.0, 245.0, 80.0, 11.0],
      ['mark', 'jump'],
      ['p', 600.0, 262.0, 115.0, 11.0],
      ['to', 'KM'],
    ],
  },

  // FOOTHILLS: one long flowing lap; two cuts across it by the lake.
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
    'kind': 'dirt',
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

  {
    'id': 'd_glen',
    'kind': 'street',
    'from': 'd_b@0.5',
    'seq': [
      ['l', 40, 95],
      ['p', -235.0, -570.0, 345.0],
      ['mark', 'crest'],
      ['p', -285.0, -640.0, 320.0],
      ['p', -272.0, -710.0, 10.0],
      ['to', 'd_n4@0.25'],
    ],
  },

  // The woods west of the river and the quarry east of the gorge.
  {
    'id': 'w_orchard',
    'kind': 'street',
    'from': 'l_woods@0.35',
    'seq': [
      ['p', -430.0, -205.0, 80.0],
      ['p', -330.0, -255.0, 60.0],
      ['mark', 'crest'],
      ['p', -232.0, -262.0, 88.0],
      ['to', 'b_nw@0.6'],
    ],
    'spans': [
      [
        'bridge',
        [-262.0, -262.0],
        [-205.0, -262.0],
      ],
    ],
  },
  {
    'id': 'w_mill',
    'kind': 'dirt',
    'from': 'w_orchard@0.45',
    'seq': [
      ['l', 30, 70],
      ['p', -350.0, -335.0, 355.0],
      ['p', -352.0, -410.0, 5.0],
      ['mark', 'jump'],
      ['to', 'd_b@0.15'],
    ],
  },
  {
    'id': 'g_quarry',
    'kind': 'street',
    'from': 'l_gorge@0.35',
    'seq': [
      ['r', 40, 75],
      ['p', 765.0, -215.0, 75.0],
      ['p', 858.0, -265.0, 5.0],
      ['mark', 'bank'],
      ['p', 800.0, -345.0, 282.0],
      ['to', 'p_east@0.035~'],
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
      ['p', -275.0, 745.0, 300.0],
      ['to', 'EP'],
    ],
    'spans': [
      [
        'bridge',
        [-200.0, 770.0],
        [-305.0, 715.0],
      ],
    ],
  },
  {
    'id': 'f_tunnel',
    'kind': 'avenue',
    'from': 'FT~',
    'seq': [
      ['p', 120.0, 625.0, 90.0],
      ['p', 250.0, 645.0, 100.0, -8.0],
      ['p', 370.0, 672.0, 100.0, -6.0],
      ['to', 'K7~'],
    ],
    'spans': [
      [
        'tunnel',
        [150.0, 628.0],
        [400.0, 672.0],
      ],
    ],
  },

  // The mountain runs, bottom to top: two lanes cut into the hillside, legs
  // stacked up the slope so a car through the rail lands on the leg below.
  // West pass: five legs that converge and part, tight and wide hairpins.
  {
    'id': 'p_west',
    'kind': 'pass',
    'from': 'U4',
    'seq': [
      ['p', -650.0, -655.0, 285.0],
      ['p', -750.0, -660.0, 262.0],
      ['p', -850.0, -690.0, 292.0],
      ['mark', 'bank'],
      ['p', -872.0, -768.0, 80.0],
      ['p', -790.0, -762.0, 100.0],
      ['p', -700.0, -775.0, 75.0],
      ['p', -610.0, -770.0, 95.0],
      ['p', -565.0, -778.0, 80.0],
      ['p', -565.0, -822.0, 268.0],
      ['p', -650.0, -815.0, 275.0],
      ['mark', 'crest'],
      ['p', -760.0, -835.0, 262.0],
      ['p', -860.0, -850.0, 285.0],
      ['p', -905.0, -868.0, 290.0],
      ['mark', 'bank'],
      ['p', -915.0, -940.0, 85.0],
      ['p', -830.0, -925.0, 75.0],
      ['p', -730.0, -930.0, 100.0],
      ['p', -630.0, -915.0, 80.0],
      ['p', -585.0, -918.0, 90.0],
      ['p', -585.0, -975.0, 272.0],
      ['p', -680.0, -985.0, 262.0],
      ['p', -780.0, -1010.0, 290.0],
      ['p', -870.0, -1060.0, 285.0],
      ['to', 'TOP_W'],
    ],
  },
  // East pass: three long fast legs on a cliff face; the drop between them
  // grows to 40 m.
  {
    'id': 'p_east',
    'kind': 'pass',
    'from': 'D8',
    'seq': [
      ['p', 690.0, -400.0, 50.0],
      ['p', 718.0, -480.0, 355.0],
      ['p', 700.0, -580.0, 350.0],
      ['p', 722.0, -680.0, 10.0],
      ['p', 705.0, -790.0, 352.0],
      ['p', 715.0, -880.0, 5.0],
      ['mark', 'bank'],
      ['p', 785.0, -880.0, 180.0],
      ['p', 800.0, -780.0, 172.0],
      ['mark', 'arch'],
      ['p', 778.0, -680.0, 188.0],
      ['p', 800.0, -580.0, 170.0],
      ['p', 790.0, -490.0, 182.0],
      ['p', 840.0, -490.0, 0.0],
      ['p', 862.0, -590.0, 10.0],
      ['p', 850.0, -700.0, 350.0],
      ['mark', 'crest'],
      ['p', 880.0, -800.0, 15.0],
      ['p', 868.0, -900.0, 350.0],
      ['p', 885.0, -1000.0, 10.0],
      ['to', 'TOP_E'],
    ],
  },
  // Ridge run: the long fast one, down the north ridge into the foothills
  // and on to the Centre.
  {
    'id': 'p_ridge',
    'kind': 'pass',
    'from': 'U2',
    'seq': [
      ['p', 120.0, -805.0, 300.0],
      ['p', 20.0, -850.0, 275.0],
      ['p', -110.0, -862.0, 262.0],
      ['p', -240.0, -880.0, 280.0],
      ['p', -330.0, -895.0, 275.0],
      ['mark', 'bank'],
      ['p', -340.0, -965.0, 90.0],
      ['p', -230.0, -955.0, 80.0],
      ['p', -100.0, -945.0, 100.0],
      ['mark', 'jump'],
      ['p', 40.0, -940.0, 80.0],
      ['p', 180.0, -930.0, 100.0],
      ['p', 300.0, -925.0, 85.0],
      ['p', 400.0, -930.0, 95.0],
      ['p', 400.0, -990.0, 270.0],
      ['p', 290.0, -1000.0, 262.0],
      ['p', 160.0, -1020.0, 280.0],
      ['mark', 'crest'],
      ['p', 30.0, -1030.0, 265.0],
      ['p', -80.0, -1040.0, 275.0],
      ['mark', 'bank'],
      ['p', -85.0, -1100.0, 90.0],
      ['p', 20.0, -1095.0, 80.0],
      ['to', 'TOP_N'],
    ],
  },
  // The sky track: a ribbon in the air from the west summit, out over the
  // open sea and down to the beach. Nothing under it but water.
  {
    'id': 'sky_a',
    'kind': 'sky',
    'from': 'TOP_W',
    'seq': [
      ['s', 60],
      ['mark', 'jump'],
      ['p', -1090.0, -1040.0, 235.0],
      ['p', -1190.0, -930.0, 185.0],
      ['p', -1170.0, -800.0, 160.0],
      ['p', -1090.0, -700.0, 150.0],
      ['p', -1060.0, -600.0, 185.0],
      ['p', -1100.0, -500.0, 205.0],
      ['to', 'SK1'],
    ],
  },
  {
    'id': 'sky_b',
    'kind': 'sky',
    'from': 'SK1',
    'seq': [
      ['l', 55, 360, 1],
      ['y', 97.0],
      ['s', 40],
      ['p', -1150.0, -180.0, 175.0],
      ['p', -1120.0, -20.0, 170.0],
      ['mark', 'jump'],
      ['p', -1090.0, 100.0, 185.0],
      ['p', -1050.0, 200.0, 140.0],
      ['p', -990.0, 290.0, 130.0],
      ['to', 'E11'],
    ],
  },
];

/// Shortcuts: [id, kind, from road, how far along it (0..1), to road, how far
/// along it, how far it bows to one side (metres)]. Kinds: dirt, stairs,
/// yard, jump, arch, riverbed, shore.
const shortcuts = <List<Object>>[
  ['s1', 'shore', 'e_front', 0.25, 'e_west', 0.9, -20],
  ['s2', 'yard', 'e_back', 0.5, 'e_front', 0.62, 10],
  ['s3', 'dirt', 'e_finger', 0.22, 'e_dune', 0.75, 12],
  ['s4', 'dirt', 'e_finger', 0.5, 'e_bay', 0.45, -10],
  ['s5', 'stairs', 'e_palm', 0.45, 'e_dune', 0.45, 8],
  ['s6', 'dirt', 'e_west', 0.2, 'e_palm', 0.3, -12],
  ['s7', 'jump', 'r_cliff', 0.35, 'r_scrub', 0.5, 15],
  ['s8', 'riverbed', 'e_bridge', 0.15, 'b_sw', 0.7, 30],
  ['s9', 'stairs', 'c_west', 0.35, 'c_south1', 0.6, -10],
  ['s10', 'arch', 't_mid', 0.5, 'q_front3', 0.55, 12],
  ['s11', 'stairs', 'c_east2', 0.25, 't_mid', 0.8, 10],
  ['s12', 'yard', 'b_e', 0.45, 'c_east2', 0.1, -14],
  ['s13', 'jump', 'c_north', 0.45, 'b_ne', 0.4, 12],
  ['s14', 'dirt', 'c_nw', 0.55, 'b_n1', 0.35, -15],
  ['s15', 'stairs', 'b_w', 0.35, 'c_west', 0.55, 10],
  ['s16', 'yard', 'k_w1', 0.5, 'y_west', 0.62, 8],
  ['s17', 'yard', 'y_f2', 0.2, 'y_west', 0.72, -10],
  ['s18', 'yard', 'y_f2', 0.62, 'k_e', 0.3, 12],
  ['s19', 'jump', 'y_west', 0.2, 'k_s2', 0.5, 10],
  ['s20', 'arch', 'k_n2', 0.6, 'y_f2', 0.45, -12],
  ['s21', 'riverbed', 'd_dam', 0.3, 'l_centre_w', 0.5, -30],
  ['s22', 'shore', 'd_c', 0.4, 'd_lake_e', 0.45, 20],
  ['s23', 'dirt', 'd_a', 0.35, 'd_n5', 0.35, 10],
  ['s24', 'dirt', 'd_n4', 0.35, 'd_lake_w', 0.7, 25],
  ['s25', 'riverbed', 'r_bowl', 0.35, 'e_bridge', 0.5, 20],
  ['s26', 'dirt', 'r_bowl', 0.15, 'l_woods', 0.3, -20],
  ['s27', 'dirt', 'p_ridge', 0.12, 'd_n3', 0.6, 8],
  ['s28', 'dirt', 'p_east', 0.05, 'd_n1', 0.5, 8],
  ['s30', 'dirt', 'g_quarry', 0.3, 'g_quarry', 0.8, 10],
  ['s31', 'dirt', 'w_orchard', 0.2, 'l_centre_w', 0.1, 25],
  ['s29', 'shore', 'f_a', 0.2, 'f_b', 0.75, 6],
];

/// The races: gates in order; each is driven both ways. `corners` is the
/// sequence a driver meets, the first way round.
const races = <Map<String, Object>>[
  {
    'n': 1,
    'name': 'Esplanade',
    'kind': 'circuit',
    'suits': 'race',
    'colour': 0xFFFF5FA2,
    'via': ['E1', 'E2', 'EP', 'E5', 'E7', 'E10', 'E6', 'E11', 'E1'],
    'idea': 'The seaside grand prix: flat out along the front, then the lighthouse fold.',
    'corners': 'Seafront straight, banked pier bend, bay esses, a long left over a crest, banked right, shore esses, two banked hairpins, a jump onto the front.',
  },
  {
    'n': 2,
    'name': 'Dune fingers',
    'kind': 'circuit',
    'suits': 'time trial',
    'colour': 0xFF9C6644,
    'via': ['E1', 'E2', 'E3', 'E5', 'E7', 'E8', 'E4', 'E1'],
    'idea': 'A paperclip that keeps folding: legs side by side through the dunes, each hairpin different.',
    'corners': 'Seafront straight, hairpin, a finger up to a crest, banked hairpin, back down, left-left, bay esses, dune esses and a crest, hairpin.',
  },
  {
    'n': 3,
    'name': 'Cliff rally',
    'kind': 'circuit',
    'suits': 'race, time trial',
    'colour': 0xFF7F5539,
    'via': ['E6', 'R1', 'MB', 'l_beach@0.8', 'EA', 'E10', 'E6'],
    'idea': 'All dirt: the cliff edge above the sea, a jump into a ravine, a slide round the mud bowl.',
    'corners': 'Sweepers on the cliff edge, a crest, banked right at the top, big jump down into the ravine, under the plank bridge, the long muddy bowl bend, back to the beach.',
  },
  {
    'n': 4,
    'name': 'Crown',
    'kind': 'circuit',
    'suits': 'race',
    'colour': 0xFFE23A5A,
    'via': ['X1', 'XM', 'T2', 'T3', 'T1', 'N2', 'BE1', 'XS', 'X1'],
    'idea': 'Up the hill, half round its crown, and a jump off the far side.',
    'corners': 'Climb straight, a tightening banked left, half the ring, jump off the north side, banked right that opens, downhill esses over a crest, banked hairpin.',
  },
  {
    'n': 5,
    'name': 'Belt',
    'kind': 'circuit',
    'suits': 'chase, race',
    'colour': 0xFF8A5CF0,
    'via': [
      'QW',
      'W1',
      'WN',
      'b_nw@0.6',
      'c_north@0.72',
      'N2',
      'BE1',
      'XS',
      'QB',
      'Q3',
      'QS',
      'QW',
    ],
    'idea': 'Round the foot of the hill and through the back streets, with a side street to dive into at every bend.',
    'corners': 'Double-apex right off the bayfront, west esses and a crest, a dive right into the back-street esses, long banked right, river esses over a crest, the bayfront straight.',
  },
  {
    'n': 6,
    'name': 'Switchback',
    'kind': 'circuit',
    'suits': 'drift',
    'colour': 0xFF18A999,
    'via': ['QW', 'W1', 'T3', 'T1', 'T2', 'S1', 'QS', 'QW'],
    'idea': 'Stacked hairpins up one face of the hill, a jump down the other.',
    'corners': 'Two stacked banked hairpins up the west face, three quarters of the ring, a jump and esses down the south face, the bayfront.',
  },
  {
    'n': 7,
    'name': 'Crown ring',
    'kind': 'circuit',
    'suits': 'drift',
    'colour': 0xFFFF2E93,
    'via': ['T1', 'T2', 'T3', 'T1'],
    'idea': 'One banked circle on the hilltop: hold a single slide all the way round.',
    'corners': 'A 75 m banked circle; three ways in and out.',
  },
  {
    'n': 8,
    'name': 'Container ring',
    'kind': 'circuit',
    'suits': 'race',
    'colour': 0xFF3F7BFF,
    'via': [
      'K2',
      'KY',
      'k_n2@0.78',
      'k_se@0.3',
      'K6',
      'KS',
      'K7',
      'K8',
      'KW',
      'K9',
      'K2',
    ],
    'idea': 'A flat-out quay straight, then esses under the cranes: slipstream and late braking.',
    'corners': 'North straight with a kink, hard right off the quay, five esses under the cranes, a long banked bend, the slanting south straight, banked hairpin, west quay esses.',
  },
  {
    'n': 9,
    'name': 'Yard',
    'kind': 'circuit',
    'suits': 'time trial, chase',
    'colour': 0xFF00B3D4,
    'via': ['K9', 'K2', 'KY', 'KM', 'KF', 'K9'],
    'idea': 'Fingers between the container rows: you see the car ahead coming back the other way.',
    'corners': 'Square right, a long finger, banked hairpin, back up, banked hairpin, a 300 m finger, a right that tightens, esses, the long run home.',
  },
  {
    'n': 10,
    'name': 'Forest ring',
    'kind': 'circuit',
    'suits': 'race',
    'colour': 0xFF2E9E4F,
    'via': ['D1', 'D2', 'D4', 'DM', 'D6', 'D8', 'U1', 'U2', 'U3', 'U4', 'D1'],
    'idea': 'The big fast lap: esses, crests, a jump, the dam and the gorge bridge.',
    'corners': 'Esses and a crest, flat out with a jump, the dam straight, the gorge bridge, banked left, high esses, the long back stretch, a banked 180.',
  },
  {
    'n': 11,
    'name': 'West pass',
    'kind': 'downhill',
    'suits': 'drift',
    'colour': 0xFFE85D04,
    'via': ['TOP_W', 'U4'],
    'idea': 'Five legs stacked on the mountain: through the rail and you land on the leg below.',
    'corners': 'From the summit: sweepers, tight left hairpin, a wavy leg, wide banked right, a crest, the tightest hairpin, long esses, a wide banked hairpin, the run-out.',
  },
  {
    'n': 12,
    'name': 'East pass',
    'kind': 'downhill',
    'suits': 'drift, race',
    'colour': 0xFFD00000,
    'via': ['TOP_E', 'D8'],
    'idea': 'Three long legs on a cliff face: fast linked sweepers, two hairpins, a 40 m drop beside you.',
    'corners': 'From the top: 600 m of sweepers over a crest, tight hairpin, sweepers through a rock arch, wide banked hairpin, the long leg down to the gorge.',
  },
  {
    'n': 13,
    'name': 'Ridge run',
    'kind': 'downhill',
    'suits': 'race, time trial',
    'colour': 0xFF0077B6,
    'via': ['TOP_N', 'U2', 'D6', 'N3', 'N2'],
    'idea': 'The fast one: off the north ridge, past the reservoir and into town in one breath.',
    'corners': 'Banked hairpin, a crest, a 750 m leg with a jump, banked hairpin, the long leg above the ring road, lake-side sweepers, a crest into the Centre.',
  },
  {
    'n': 14,
    'name': 'Sky ribbon',
    'kind': 'downhill',
    'suits': 'drift, time trial',
    'colour': 0xFFB5179E,
    'via': ['TOP_W', 'SK1', 'E11'],
    'idea': 'A road in the air: off the summit, out over the open sea, a full corkscrew, and down to the beach.',
    'corners': 'A leap off the summit, the wave (three long bends), the banked corkscrew, the dive with a gap to jump, a last long bend in over the shore. No rails.',
  },
  {
    'n': 15,
    'name': 'Bay loop',
    'kind': 'circuit',
    'suits': 'chase',
    'colour': 0xFFF2B705,
    'via': [
      'Q1',
      'E5',
      'EP',
      'FW',
      'FT',
      'K7',
      'KS',
      'KF',
      'KM',
      'KW',
      'QE',
      'QB',
      'Q3',
      'QS',
      'QW',
      'Q1',
    ],
    'idea': 'The long way round the bay: three districts, two bridges, a tunnel and a ramp jump.',
    'corners': 'River bridge, bay esses, the curving bay bridge, the island twists, the tunnel dip, the yard fingers, the ramp jump, the inlet bridge, the bayfront straight.',
  },
  {
    'n': 16,
    'name': 'Mud bowl',
    'kind': 'arena',
    'suits': 'derby',
    'colour': 0xFF6B4F2A,
    'arena': [-410.0, 130.0, 105.0, 85.0],
    'idea': 'An open bowl of mud with banked edges, four ways in and nowhere to hide.',
    'corners': '210 x 170 m of open ground. The rally runs round its rim; the ravine, the riverbed and two dirt cuts lead in and out.',
  },
];

/// Land and water, for the drawing.
const coast = <List<double>>[
  [-1248, -1152],
  [-1010, -1152],
  [-990, -900],
  [-1002, -600],
  [-985, -300],
  [-978, -150],
  [-960, -70],
  [-915, 10],
  [-925, 170],
  [-950, 300],
  [-938, 420],
  [-945, 650],
  [-905, 800],
  [-700, 842],
  [-470, 830],
  [-350, 790],
  [-300, 640],
  [-300, 470],
  [-288, 402],
  [-250, 388],
  [-100, 385],
  [60, 410],
  [200, 428],
  [290, 445],
  [335, 480],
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
    [-250, 392],
  ],
  [
    [600, -1152],
    [560, -864],
    [520, -500],
    [450, -250],
    [430, -100],
    [340, 120],
    [300, 300],
    [292, 446],
  ],
];
const lake = [140.0, -575.0, 140.0, 70.0];
const districtNames = <List<Object>>[
  ['BEACH', -590.0, 440.0, 0xFFFFE9C7],
  ['CENTRE', 60.0, 150.0, 0xFFFFD9DE],
  ['DOCKS', 655.0, 420.0, 0xFFD9DEF2],
  ['FOOTHILLS', -60.0, -640.0, 0xFFCFE8C4],
  ['ISLAND', -45.0, 668.0, 0xFFFFF1B8],
];

/// High ground: [x, z, radius]. Steep faces: they can be plunged down.
const hills = <List<double>>[
  [-780, -880, 250],
  [-860, -520, 150],
  [-900, -250, 90],
  [-350, -1010, 190],
  [0, -1000, 200],
  [330, -1010, 190],
  [560, -1090, 120],
  [800, -900, 230],
  [810, -600, 210],
  [900, -330, 130],
  [930, -130, 80],
];

/// Rock walls and crags, the world's true edge: polygons.
const rocks = <List<List<double>>>[
  [
    [-1010, -1152],
    [960, -1152],
    [960, -1125],
    [700, -1140],
    [420, -1128],
    [260, -1142],
    [-250, -1138],
    [-520, -1120],
    [-800, -1140],
    [-1000, -1120],
  ],
  [
    [960, -1152],
    [960, 40],
    [935, 20],
    [945, -150],
    [930, -300],
    [948, -520],
    [938, -800],
    [950, -1000],
    [930, -1130],
  ],
  [
    [-1000, -1120],
    [-985, -900],
    [-998, -600],
    [-980, -310],
    [-968, -160],
    [-950, -150],
    [-962, -330],
    [-975, -600],
    [-965, -900],
    [-978, -1125],
  ],
  [
    [-930, 20],
    [-915, 10],
    [-925, 170],
    [-950, 300],
    [-940, 310],
    [-912, 170],
    [-905, 40],
  ],
  [
    [590, -960],
    [640, -1000],
    [660, -940],
    [625, -900],
  ],
  [
    [-470, -905],
    [-420, -935],
    [-390, -900],
    [-440, -880],
  ],
  [
    [820, -420],
    [870, -440],
    [880, -390],
    [835, -370],
  ],
];

/// Built-up ground (buildings, stacks): [x, z, rx, rz, tint, turn]. Away from the
/// roads and cuts inside these it is solid.
const built = <List<num>>[
  [40, 60, 300, 345, 0xFFE2A3AE, 8],
  [668, 400, 250, 340, 0xFFAEB7DA, 11],
  [-600, 545, 300, 240, 0xFFE9C084, -7],
  [-45, 690, 120, 60, 0xFFE3D389, 0],
];

/// The first piece to build: a whole little game by itself.
const firstPiece = <List<double>>[
  [-285, -300],
  [60, -310],
  [215, -470],
  [250, -700],
  [130, -770],
  [-400, -850],
  [-405, -1140],
  [460, -1140],
  [455, -880],
  [410, -700],
  [420, -420],
  [330, -290],
  [385, -100],
  [365, 440],
  [-250, 405],
  [-290, 100],
];
const home = [-130.0, 300.0];
const jobs = <List<double>>[
  [-150, -200],
  [250, -190],
  [275, 150],
  [60, 320],
  [-140, 130],
  [40, -20],
  [110, -330],
  [180, 250],
];
const labels = <List<Object>>[
  ['HIGHWAY', -430.0, -52.0],
  ['hill tunnel', 60.0, -100.0],
  ['bay bridge', -255.0, 800.0],
  ['bay tunnel', 290.0, 622.0],
  ['the dam', -20.0, -520.0],
  ['goes on', -930.0, -262.0],
  ['goes on', 905.0, -100.0],
  ['west summit', -900.0, -1108.0],
  ['SKY RIBBON', -1130.0, -690.0],
  ['MUD BOWL', -410.0, 130.0],
  ['RIDGE RUN', 40.0, -985.0],
  ['WEST PASS', -740.0, -872.0],
  ['EAST PASS', 800.0, -640.0],
  ['open sea', -1120.0, 520.0],
];
