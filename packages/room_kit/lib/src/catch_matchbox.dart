/// A catching thing: a matchbox whose drawer slides out, takes the
/// creature in on its bedding and slides shut ([catchMatchbox]). Four
/// grades: a small paper box; a bigger one with tin corners and a ribbon
/// pull; a board box bound in brass with a knob; a lacquered casket on
/// feet with a carrying loop on a crest plate. About 6 to 8 cm long.
///
/// Lying as on a table, front +z; the drawer (`tray`) goes out +x. The
/// sleeve is four thin walls, the drawer five, with its bedding: the
/// inside is all there, and the clear colourway's sleeve shows it shut.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'catalogue.dart';
import 'catch_things.dart';
import 'colourways.dart';
import 'photo_tiles.dart' show photoTexId;

const _dims = [
  (0.056, 0.016, 0.036),
  (0.062, 0.018, 0.040),
  (0.068, 0.022, 0.044),
  (0.076, 0.026, 0.048),
];

/// Sleeve, drawer, bedding, accent, metal.
const _cols = [
  (0xFF1E9C9C, 0xFFF08A2A, 0xFFF4E2B0, 0xFF6A3A2A, 0xFFB8BCC4),
  (0xFFD8308C, 0xFFF0E040, 0xFF7AE0BC, 0xFF5A3CC0, 0xFFC8CCD4),
  (0xFF6A2A90, 0xFF3ED8D0, 0xFFF08CC0, 0xFFF06A28, 0xFFC89A48),
  (0xFF26242E, 0xFFA8E040, 0xFFD82A44, 0xFFE83C8C, 0xFFE0BC50),
];

const _wall = 0.0012, _lift = 0.002;
const _small = TexMap(0.05, 0.05);

double _feet(int g) => g == 3 ? 0.004 : 0;

void _shape(ShapeKit k, int g) {
  final (w, h, d) = _dims[g];
  final (sleeve, tray, bed, accent, metal) = _cols[g];
  final y0 = _feet(g);
  final skin = photoTexId(switch (g) {
    0 || 1 => 'paper',
    2 => 'board',
    _ => 'enamel',
  });
  final metalTex = photoTexId(
    g == 3
        ? 'gold'
        : g == 2
        ? 'brass'
        : 'silver_chrome',
  );
  // (Long faces next to small pieces sort badly: the sleeve's walls and
  // the strips on it are cut in short lengths.)
  const cuts = 4;
  void s(double bw, double bh, double bd, double x, double y, double z) {
    for (var i = 0; i < cuts; i++) {
      k.box(
        bw / cuts,
        bh,
        bd,
        sleeve,
        x + bw * ((i + 0.5) / cuts - 0.5),
        y,
        z,
        tex: skin,
        map: _small,
      );
    }
  }

  s(w, _wall, d, 0, y0 + _wall / 2, 0);
  s(w, _wall, d, 0, y0 + h - _wall / 2, 0);
  s(w, h - 2 * _wall, _wall, 0, y0 + h / 2, d / 2 - _wall / 2);
  s(w, h - 2 * _wall, _wall, 0, y0 + h / 2, -d / 2 + _wall / 2);
  // The striking strip, on the front and the back (raised pieces: what
  // lies on a face stands [_lift] off it).
  final strike =
      w *
      (g >= 2
          ? 0.8
          : g == 1
          ? 0.72
          : 0.84);
  for (final side in [1.0, -1.0]) {
    for (var i = 0; i < 3; i++) {
      k.box(
        strike / 3,
        h * 0.56,
        _lift,
        accent,
        strike * ((i + 0.5) / 3 - 0.5),
        y0 + h / 2,
        side * (d / 2 + _lift / 2),
        tex: photoTexId('rubber'),
        map: _small,
      );
    }
  }

  // The drawer.
  final tw = w - 0.001;
  final th = h - 2 * _wall - 0.0016, td = d - 2 * _wall - 0.0016;
  final ty = y0 + _wall + 0.0008;
  void t(
    double bw,
    double bh,
    double bd,
    double x,
    double y,
    double z, {
    int? c,
    String? tex,
  }) => k.box(
    bw,
    bh,
    bd,
    c ?? tray,
    x,
    y,
    z,
    group: 'tray',
    tex: tex ?? photoTexId('paper'),
    map: _small,
  );
  final wy = ty + _wall + (th - _wall) / 2;
  t(tw, _wall, td, 0, ty + _wall / 2, 0);
  for (final side in [1.0, -1.0]) {
    t(tw, th - _wall, _wall, 0, wy, side * (td / 2 - _wall / 2));
    t(_wall, th - _wall, td - 2 * _wall, side * (tw / 2 - _wall / 2), wy, 0);
  }
  t(
    tw - 4 * _wall,
    0.002,
    td - 4 * _wall,
    0,
    ty + _wall + 0.001,
    0,
    c: bed,
    tex: photoTexId('foam_teal'),
  );
  k.movable('tray', Movable(Vector3.zero(), slide: Vector3(w * 0.74, 0, 0)));

  void m(
    double bw,
    double bh,
    double bd,
    double x,
    double y,
    double z, {
    String group = 'body',
    double turnX = 0,
  }) => k.box(
    bw,
    bh,
    bd,
    metal,
    x,
    y,
    z,
    group: group,
    turnX: turnX,
    tex: metalTex,
    map: _small,
  );
  // A band over the sleeve at [x], [bw] wide: its top strip and the
  // plates down the front and the back meet at their edges.
  void band(double x, double bw) {
    final l = (d + 2 * _lift) / 3;
    for (final i in [-1, 0, 1]) {
      m(bw, _lift, l, x, y0 + h + _lift / 2, i * l);
    }
    for (final side in [1.0, -1.0]) {
      m(bw, h, _lift, x, y0 + h / 2, side * (d / 2 + _lift / 2));
    }
  }

  if (g == 1) {
    // Tin corners on the sleeve, a ribbon to pull the drawer by.
    band(w / 2 - 0.0035, 0.007);
    band(-w / 2 + 0.0035, 0.007);
    t(
      0.014,
      0.0008,
      0.009,
      tw / 2 + 0.007,
      ty + th * 0.55,
      0,
      c: accent,
      tex: photoTexId('taffeta_smooth'),
    );
  }
  if (g >= 2) {
    // Bands round the sleeve (clear of the striking strip's ends).
    for (final bx in g == 2 ? [-0.455, 0.455] : [-0.46, 0.46]) {
      band(w * bx, 0.005);
    }
    // The drawer's end plate and its knob.
    m(0.0016, th, td, tw / 2 + 0.0008, ty + th / 2, 0, group: 'tray');
    if (g == 2) {
      m(0.005, 0.005, 0.005, tw / 2 + 0.0041, ty + th / 2, 0, group: 'tray');
    } else {
      m(
        0.006,
        0.006,
        0.006,
        tw / 2 + 0.0058,
        ty + th / 2,
        0,
        group: 'tray',
        turnX: math.pi / 4,
      );
    }
  }
  if (g == 3) {
    for (final sx in [1.0, -1.0]) {
      for (final sz in [1.0, -1.0]) {
        m(
          0.007,
          0.004,
          0.007,
          sx * (w / 2 - 0.006),
          0.002,
          sz * (d / 2 - 0.006),
        );
      }
      // The carrying loop's posts.
      m(0.002, 0.009, 0.002, sx * 0.015, y0 + h + 0.0045, 0);
    }
    m(0.032, 0.002, 0.002, 0, y0 + h + 0.010, 0);
    // A crest plate on the lid, under the loop.
    m(0.018, _lift, 0.018, 0, y0 + h + _lift / 2, 0);
  }
}

List<ColourSlot> _slots(int g) {
  final (sleeve, tray, bed, accent, metal) = _cols[g];
  return [
    ColourSlot('body', [sleeve]),
    ColourSlot('trim', [tray]),
    ColourSlot('accent', [accent]),
    ColourSlot('fabric', [bed]),
    if (g > 0) ColourSlot('metal', [metal]),
  ];
}

const _ways = [
  RoomColourway(
    'clearCherry',
    'Clear cherry sleeve, lime drawer',
    colours: {
      'body': 0xFFF08A9A,
      'trim': 0xFFA8E040,
      'accent': 0xFF26306E,
      'fabric': 0xFFF4E2B0,
    },
    clear: {'body'},
  ),
  RoomColourway(
    'cobaltTangerine',
    'Cobalt and tangerine',
    colours: {
      'body': 0xFF2E50C8,
      'trim': 0xFFF08A1E,
      'accent': 0xFFF4D838,
      'fabric': 0xFFE83C8C,
    },
  ),
  RoomColourway(
    'ashBone',
    'Ash and bone',
    colours: {
      'body': 0xFF6E6C74,
      'trim': 0xFFD8D0BC,
      'accent': 0xFF3E3C46,
      'fabric': 0xFF8A6A5A,
    },
    muted: true,
  ),
];

List<CatchClip> _clips(int g) {
  // (A heavier box moves a little slower.)
  final slow = 1 + g * 0.06;
  double s(double t) => t * slow;
  return [
    CatchClip(catchHeld, 1.6, {
      catchBody: [
        const CatchKey(0, at: [0, 0, 0], turn: [0, 0, 0]),
        const CatchKey(0.8, at: [0, 0.002, 0], turn: [0, 0, 3], ease: true),
        const CatchKey(1.6, at: [0, 0, 0], turn: [0, 0, 0], ease: true),
      ],
    }, loop: true),
    CatchClip(
      catchThrown,
      s(0.8),
      {
        catchBody: [
          const CatchKey(0, at: [0, 0, 0], turn: [0, 0, 0]),
          CatchKey(s(0.6), at: [0, 0, 0], turn: [0, 540, -720]),
          CatchKey(s(0.68), at: [0, 0.012, 0], turn: [0, 540, -720]),
          CatchKey(s(0.8), at: [0, 0, 0], turn: [0, 540, -720]),
        ],
      },
      marks: {'land': s(0.6)},
    ),
    CatchClip(catchOpen, s(0.45), {
      'tray': [
        const CatchKey(0, open: 0),
        CatchKey(s(0.08), open: -0.03),
        CatchKey(s(0.3), open: 1.07, ease: true),
        CatchKey(s(0.45), open: 1, ease: true),
      ],
      catchBody: [
        const CatchKey(0, at: [0, 0, 0]),
        CatchKey(s(0.3), at: [-0.004, 0, 0]),
        CatchKey(s(0.45), at: [0, 0, 0]),
      ],
    }),
    CatchClip(
      catchTakeIn,
      s(1.0),
      {
        'tray': [
          const CatchKey(0, open: 1),
          CatchKey(s(0.55), open: 1, turn: [0, 0, -3]),
          CatchKey(s(0.62), open: 1.05, turn: [0, 0, 0]),
          CatchKey(s(0.8), open: 0, turn: [0, 0, 0]),
          CatchKey(s(0.86), open: 0.05),
          CatchKey(s(1.0), open: 0),
        ],
        catchBody: [
          const CatchKey(0, turn: [0, 0, 0], at: [0, 0, 0]),
          CatchKey(s(0.2), turn: [0, 0, 2]),
          CatchKey(s(0.4), turn: [0, 0, -2]),
          CatchKey(s(0.55), turn: [0, 0, 4]),
          CatchKey(s(0.8), turn: [0, 0, 0], at: [-0.006, 0, 0]),
          CatchKey(s(1.0), turn: [0, 0, 0], at: [0, 0, 0]),
        ],
      },
      marks: {'in': s(0.55), 'snap': s(0.8)},
    ),
    // The drawer is pushed at from inside and slammed back, three ways.
    for (final (i, (out, lean, yaw)) in const [
      (0.16, 14.0, 0.0),
      (0.22, -18.0, 12.0),
      (0.3, 22.0, -20.0),
    ].indexed)
      CatchClip(
        'shake${i + 1}',
        0.7,
        {
          'tray': [
            const CatchKey(0, open: 0),
            CatchKey(0.12, open: out),
            const CatchKey(0.2, open: 0),
            CatchKey(0.3, open: out * 0.5),
            const CatchKey(0.38, open: 0),
          ],
          catchBody: [
            const CatchKey(0, at: [0, 0, 0], turn: [0, 0, 0]),
            CatchKey(0.12, at: [0.003, 0.004, 0], turn: [0, yaw * 0.5, lean]),
            CatchKey(0.24, at: [-0.002, 0, 0], turn: [0, yaw, -lean * 0.5]),
            CatchKey(0.36, at: [0.001, 0.002, 0], turn: [0, yaw, lean * 0.3]),
            CatchKey(0.5, at: [0, 0, 0], turn: [0, yaw, 0], ease: true),
            CatchKey(0.7, at: [0, 0, 0], turn: [0, 0, 0], ease: true),
          ],
        },
        marks: const {'tick1': 0.12, 'tick2': 0.2, 'tick3': 0.38},
      ),
    const CatchClip(
      catchHold,
      0.6,
      {
        'tray': [
          CatchKey(0, open: 0),
          CatchKey(0.1, open: 0.04),
          CatchKey(0.18, open: -0.02),
          CatchKey(0.3, open: 0),
        ],
        catchBody: [
          CatchKey(0, at: [0, 0, 0]),
          CatchKey(0.18, at: [-0.002, 0, 0]),
          CatchKey(0.3, at: [0, 0, 0]),
          CatchKey(0.6, at: [0, 0, 0]),
        ],
      },
      marks: {'snap': 0.18},
    ),
    CatchClip(
      catchBreakOpen,
      s(0.9),
      {
        'tray': [
          const CatchKey(0, open: 0),
          CatchKey(s(0.06), open: -0.03),
          CatchKey(s(0.16), open: 1.28),
          CatchKey(s(0.4), open: 1.2, turn: [0, 0, -10]),
          CatchKey(s(0.9), open: 1.2, turn: [0, 0, -14], ease: true),
        ],
        catchBody: [
          const CatchKey(0, at: [0, 0, 0], turn: [0, 0, 0]),
          CatchKey(s(0.16), at: [-0.012, 0.03, 0], turn: [0, -30, 35]),
          CatchKey(s(0.4), at: [-0.02, 0.0, 0], turn: [0, -70, 0]),
          CatchKey(s(0.5), at: [-0.022, 0.008, 0], turn: [0, -80, 0]),
          CatchKey(s(0.62), at: [-0.024, 0, 0], turn: [0, -86, 0]),
          CatchKey(s(0.9), at: [-0.024, 0, 0], turn: [0, -86, 0]),
        ],
      },
      marks: {'burst': s(0.12), 'out': s(0.2)},
    ),
    CatchClip(
      catchLetOut,
      s(1.3),
      {
        'tray': [
          const CatchKey(0, open: 0),
          CatchKey(s(0.3), open: 0),
          CatchKey(s(0.5), open: 0.3, ease: true),
          CatchKey(s(0.62), open: 0.28),
          CatchKey(s(0.85), open: 1, ease: true),
          CatchKey(s(1.3), open: 1),
        ],
        catchBody: [
          const CatchKey(0, at: [0, 0, 0], turn: [0, 0, 0]),
          // (Tipped up on its far end, so what is in it slides out.)
          CatchKey(s(0.3), at: [0, 0.006, 0], turn: [0, 0, -16], ease: true),
          CatchKey(s(0.85), at: [0, 0.006, 0], turn: [0, 0, -16]),
          CatchKey(s(0.95), at: [0, 0.008, 0], turn: [0, 0, -20]),
          CatchKey(s(1.3), at: [0, 0, 0], turn: [0, 0, 0], ease: true),
        ],
      },
      marks: {'out': s(0.85)},
    ),
  ];
}

final catchMatchbox = CatchThing(
  id: 'ctMatchbox',
  label: 'Matchbox',
  idea:
      'A matchbox: the drawer slides out, the creature goes in on the '
      'bedding, the drawer slides shut. It pushes the drawer from inside.',
  grades: const ['Paper', 'Ribbon', 'Brass-bound', 'Casket'],
  gradeLooks: const [
    'small and plain, teal paper',
    'bigger, tin corners and a ribbon pull, pink',
    'board bound in two brass bands, a knob, plum',
    'black lacquer on feet, a carrying loop on a crest plate, gold bands',
  ],
  shape: _shape,
  slots: _slots,
  ways: (_) => _ways,
  clips: _clips,
  mouth: const [0.05, 0.012, 0],
  mouthWay: const [0, 1, 0],
  grip: const [-0.01, 0.01, 0],
  middle: const [0, 0.01, 0],
);
