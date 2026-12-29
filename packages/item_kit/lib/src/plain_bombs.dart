/// Grenades and mines (plain items, family `bomb`): three to throw and
/// three to put down. What moves on one is a piece of its own (the pull
/// ring, the lever, the pressure plate, the lamp), so a game can take it
/// off or press it. Real sizes; parts stand on each other or a little
/// apart (docs/MODEL_RULES.md).
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'geometry.dart';
import 'model.dart';
import 'paint.dart';
import 'plain_build.dart';
import 'plain_items.dart';
import 'plain_shapes.dart';

const _ink = 0xFF26262B, _steel = 0xFFB9BEC6, _dark = 0xFF1B1A1F;
const _cream = 0xFFEDE8DA;

// c: body, band, handle, metal.
const _sticks = [
  PlainWay('teal', 'Teal and orange', [
    0xFF1F8C8A,
    0xFFFF8A1F,
    0xFFC98A4B,
    _steel,
  ]),
  PlainWay('plum', 'Plum and lime', [0xFF6A3A8C, 0xFFB6F03C, _ink, 0xFFD9A93D]),
  PlainWay('red', 'Red and cream', [0xFFC8323C, _cream, 0xFF8A5A34, _steel]),
  PlainWay('olive', 'Olive and yellow', [
    0xFF5E6B3A,
    0xFFF2C81E,
    0xFFC98A4B,
    0xFF6E727A,
  ]),
];

// c: body, smoke, metal.
const _cans = [
  PlainWay('pink', 'Pink smoke', [0xFF3A3D55, 0xFFFF5FA8, _steel]),
  PlainWay('green', 'Green smoke', [_cream, 0xFF3FCB5E, _steel]),
  PlainWay('violet', 'Violet smoke', [0xFF1F6F78, 0xFF9A5CFF, 0xFFD9A93D]),
  PlainWay('orange', 'Orange smoke', [0xFF26305E, 0xFFFF8A1F, _steel]),
  PlainWay('grey', 'Grey smoke', [0xFF5E6B3A, 0xFFC4C6CC, _steel]),
];

// c: body, trim, glow.
const _energies = [
  PlainWay('cyan', 'Navy, cyan light', [0xFF2A3A7A, 0xFFFF8A1F, 0xFF4DF2F0]),
  PlainWay('lime', 'Grape, lime light', [0xFF5A2F8C, 0xFFC8CDD6, 0xFFB6F03C]),
  PlainWay('pink', 'White, pink light', [_cream, 0xFF26262B, 0xFFFF5FC8]),
  PlainWay('amber', 'Black, amber light', [0xFF33343C, 0xFFE8304E, 0xFFFFC23D]),
];

// c: body, plate, mark.
const _treads = [
  PlainWay('rust', 'Rust and teal', [0xFFB5532E, 0xFF1F8C8A, 0xFFF2C81E]),
  PlainWay('olive', 'Olive and orange', [0xFF5E6B3A, 0xFF7E8C4E, 0xFFFF8A1F]),
  PlainWay('sand', 'Sand and red', [0xFFD0B27E, 0xFFB89560, 0xFFC8323C]),
  PlainWay('navy', 'Navy and pink', [0xFF26305E, 0xFF3E5AA8, 0xFFFF5FA8]),
];

const bombKinds = <PlainKind>[
  PlainKind(
    'stickGrenade',
    'Stick grenade',
    'bomb',
    'throw',
    'metal',
    _sticks,
    note: 'A can on a wooden handle, a pull cord at its end',
    rests: 'side',
  ),
  PlainKind(
    'smokeGrenade',
    'Smoke grenade',
    'bomb',
    'throw',
    'metal',
    _cans,
    note: 'A can with a pull ring and a lever; its band is its smoke',
  ),
  PlainKind(
    'energyGrenade',
    'Energy grenade',
    'bomb',
    'throw',
    'metal',
    _energies,
    note: 'Two shells round a light, a button on top',
    rarity: 3,
  ),
  PlainKind(
    'stepMine',
    'Step mine',
    'bomb',
    'place',
    'metal',
    _treads,
    note: 'A flat disc with a plate that is trodden on',
  ),
  PlainKind(
    'wireMine',
    'Mine on legs',
    'bomb',
    'place',
    'plastic',
    _treads,
    note: 'A bowed box on four legs, set off by a wire; it blasts forward',
  ),
  PlainKind(
    'beamMine',
    'Beam mine',
    'bomb',
    'place',
    'metal',
    _energies,
    note: 'Sticks to a floor or a wall, a beam out of its middle',
    rarity: 3,
  ),
];

final Map<String, PlainBuilder> bombBuilders = {
  'stickGrenade': _stick,
  'smokeGrenade': _smoke,
  'energyGrenade': _energy,
  'stepMine': _step,
  'wireMine': _wire,
  'beamMine': _beam,
};

/// What a game is told of a grenade or a mine. `goesOff`: what sets it
/// off (`fuse`: a while after it is thrown, `step`, `wire`, `beam`);
/// `effects`: the effects it plays, by their exported names. The seconds
/// and the metres are suggestions.
class BombFacts {
  const BombFacts(
    this.goesOff,
    this.effects, {
    this.fuse,
    this.reach,
    this.lasts,
    this.front = false,
  });
  final String goesOff;
  final List<String> effects;
  final double? fuse, reach, lasts;

  /// It blasts out of its front (+Z), not all round.
  final bool front;

  Map<String, Object?> toJson() => {
    'goesOff': goesOff,
    'effects': effects,
    'blasts': front ? 'forward' : 'round',
    'fuseSeconds': ?fuse,
    'reachMetres': ?reach,
    'lastsSeconds': ?lasts,
  };
}

const Map<String, BombFacts> bombFacts = {
  'stickGrenade': BombFacts('fuse', ['blast_medium'], fuse: 3, reach: 5),
  'smokeGrenade': BombFacts(
    'fuse',
    ['smoke_jet', 'smoke_cloud_big'],
    fuse: 1.5,
    reach: 4,
    lasts: 12,
  ),
  'energyGrenade': BombFacts('fuse', ['lightning_dome'], fuse: 2, reach: 4),
  'stepMine': BombFacts('step', ['blast_medium'], reach: 3),
  'wireMine': BombFacts('wire', ['blast_medium'], reach: 8, front: true),
  'beamMine': BombFacts('beam', ['lightning_dome'], reach: 4),
};

String _hex(int c) =>
    '#${(c & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

/// Which way up a hand holds it: [up] on the thumb's side, [side] (square
/// to it) out of the palm, where the other hand takes the ring.
void _held(PlainBuild b, Vector3 up, Vector3 side) {
  List<double> r(Vector3 v) => [
    for (final x in v.storage) (x * 10000).round() / 10000,
  ];
  b.game['holdUp'] = r(up);
  b.game['holdSide'] = r(side);
}

Facets _piece(PlainBuild b, String name) => b.parts.of(name, Surf.solid);

/// On its side, the can to +X, resting on the can's back rim and on the
/// cap at the handle's end.
void _stick(PlainBuild b) {
  final c = b.c;
  const rim = (-0.004, 0.034), foot = (-0.196, 0.0158);
  final lean = math.atan2(rim.$2 - foot.$2, rim.$1 - foot.$1);
  final co = math.cos(lean), si = math.sin(lean);
  Vector3 at(Vector3 p) =>
      v3(p.x * co - p.y * si + 0.055, p.x * si + p.y * co, p.z);
  final lift = -at(v3(rim.$1, -rim.$2, 0)).y;
  Vector3 to(Vector3 p) => at(p) + v3(0, lift, 0);
  final x = v3(1, 0, 0);
  placed(b.s, to, () {
    final metal = b.mat('metal', c[3], w: 16, h: 16, edge: 'none');
    // The can: a rolled rim at each end, a band round it.
    turned(
      b.s,
      Vector3.zero(),
      const [
        (0.034, -0.004),
        (0.034, 0.001),
        (0.032, 0.003),
        (0.032, 0.071),
        (0.034, 0.073),
        (0.034, 0.078),
        (0.029, 0.081),
      ],
      b.art('paint', c[0], 64, 32, (a) {
        a
          ..rect(0, 9, 64, 7, c[1])
          ..rect(0, 8, 64, 1, shade(c[0], 0.6))
          ..rect(0, 16, 64, 1, shade(c[0], 0.6));
        for (var i = 0; i < 64; i += 8) {
          a.line(i, 15, i + 5, 10, shade(c[0], 0.8));
        }
      }, edge: 'none'),
      axis: x,
      cap0: metal,
      cap1: b.art('metal', c[3], 32, 32, (a) {
        a
          ..ring(16, 16, 14, 2, shade(c[3], 0.7))
          ..ring(16, 16, 8, 1, shade(c[3], 0.75));
      }, edge: 'none'),
    );
    // The collar the handle screws into, the handle, its cap.
    turned(
      b.s,
      Vector3.zero(),
      const [(0.0155, -0.02), (0.018, -0.017), (0.018, -0.004)],
      metal,
      axis: x,
      cap0: metal,
      end1: false,
    );
    turned(
      b.s,
      Vector3.zero(),
      const [(0.0132, -0.182), (0.0116, -0.1), (0.0132, -0.02)],
      b.mat('wood', c[2], w: 32, h: 48, edge: 'none'),
      axis: x,
      sides: 8,
      end0: false,
      end1: false,
      along: true,
    );
  });
  final cap = _piece(b, 'pin');
  placed(cap, to, () {
    turned(
      cap,
      Vector3.zero(),
      const [(0.013, -0.199), (0.0158, -0.196), (0.0158, -0.182)],
      b.art('metal', c[3], 32, 8, (a) {
        for (var i = 0; i < 32; i += 3) {
          a.rect(i, 1, 1, 6, shade(c[3], 0.6));
        }
      }, edge: 'none'),
      axis: x,
      cap0: b.mat('metal', c[1], w: 16, h: 16, edge: 'none'),
      cap1: b.mat('metal', shade(c[3], 0.6), w: 8, h: 8, edge: 'none'),
    );
  });
  b.hold = to(v3(-0.1, 0, 0));
  b.holdRadius = 0.0125;
  b.points['pin'] = to(v3(-0.19, 0, 0));
  b.points['head'] = to(v3(0.038, 0, 0));
  _held(b, v3(co, si, 0), v3(0, 0, 1));
}

/// A can standing up: the lever down its right side, the ring on its left.
void _smoke(PlainBuild b) {
  final c = b.c;
  final metal = b.mat('metal', c[2], w: 16, h: 16, edge: 'none');
  turned(
    b.s,
    Vector3.zero(),
    const [
      (0.028, 0),
      (0.031, 0.003),
      (0.031, 0.104),
      (0.029, 0.108),
      (0.017, 0.113),
    ],
    b.art('paint', c[0], 64, 64, (a) {
      a
        ..rect(0, 14, 64, 12, c[1])
        ..rect(0, 29, 64, 2, c[1])
        ..rect(0, 13, 64, 1, shade(c[0], 0.6))
        ..rect(0, 26, 64, 1, shade(c[0], 0.6))
        ..print(8, 38, 18, 4, shade(c[0], 1.6), gap: 3)
        ..print(40, 38, 18, 4, shade(c[0], 1.6), gap: 3)
        ..rect(0, 57, 64, 1, shade(c[0], 0.6));
    }, edge: 'none'),
    sides: 12,
    cap0: b.art('metal', shade(c[2], 0.8), 32, 32, (a) {
      // (The holes the smoke comes out of.)
      for (var i = 0; i < 4; i++) {
        final t = i * math.pi / 2 + math.pi / 4;
        a.disc(16 + 8 * math.sin(t), 16 + 8 * math.cos(t), 2.4, _dark);
      }
    }, edge: 'none'),
    cap1: metal,
  );
  turned(
    b.s,
    Vector3.zero(),
    const [(0.0125, 0.113), (0.0125, 0.128), (0.0095, 0.132)],
    metal,
    sides: 8,
    end0: false,
    cap1: metal,
  );
  final lever = _piece(b, 'lever');
  extrude(
    lever,
    const [
      (-0.0105, 0.1328),
      (0.017, 0.1328),
      (0.0345, 0.112),
      (0.0345, 0.034),
      (0.0372, 0.031),
      (0.0372, 0.1132),
      (0.0182, 0.1358),
      (-0.0105, 0.1358),
    ],
    const [(-0.0065, 1), (0.0065, 1)],
    frameFwd(),
    side: b.mat('metal', c[2], w: 16, h: 48),
    cap0: b.mat('metal', shade(c[2], 0.85), w: 24, h: 48, edge: 'none'),
    cap1: b.mat('metal', shade(c[2], 0.85), w: 24, h: 48, edge: 'none'),
  );
  final pin = _piece(b, 'pin');
  final wire = b.mat('metal', _steel, w: 8, h: 8, edge: 'none');
  const ring = 0.0125;
  pipe(
    pin,
    [v3(-0.0127, 0.1205, 0), v3(-0.0185, 0.1205, 0)],
    0.0014,
    wire,
    sides: 5,
  );
  pipe(
    pin,
    [
      for (var i = 0; i < 12; i++)
        v3(
          -0.0195 - ring + ring * math.cos(i * math.pi / 6),
          0.1205 + ring * math.sin(i * math.pi / 6),
          0,
        ),
    ],
    0.0014,
    wire,
    sides: 5,
    loop: true,
    normal: v3(0, 0, 1),
  );
  b.hold = v3(0, 0.055, 0);
  b.holdRadius = 0.031;
  b.points['pin'] = v3(-0.0195 - ring, 0.1205, 0);
  b.points['lever'] = v3(0.036, 0.07, 0);
  b.points['smoke'] = Vector3.zero();
  _held(b, v3(0, 1, 0), v3(-1, 0, 0));
  b.game['smokeColour'] = _hex(c[1]);
}

Tex _glowTex(PlainBuild b, int glow, {int w = 48, int h = 16}) =>
    b.art('flat', glow, w, h, (a) {
      a.rect(0, h ~/ 3, w, h ~/ 3, mix(glow, 0xFFFFFFFF, 0.6));
    }, edge: 'none');

/// Two shells held apart by four posts, the light between them.
void _energy(PlainBuild b) {
  final c = b.c;
  Tex shell(bool up) => b.art('paint', c[0], 64, 24, (a) {
    a
      ..rect(0, up ? 16 : 3, 64, 4, c[1])
      ..rect(0, up ? 15 : 7, 64, 1, shade(c[0], 0.6));
    for (var i = 4; i < 64; i += 16) {
      a.rect(i, up ? 4 : 12, 7, 5, shade(c[0], 0.7));
    }
  }, edge: 'none');
  final lid = b.mat('metal', shade(c[1], 0.7), w: 24, h: 24, edge: 'none');
  turned(
    b.s,
    Vector3.zero(),
    const [(0.023, 0), (0.035, 0.013), (0.035, 0.028), (0.032, 0.031)],
    shell(false),
    sides: 12,
    cap0: lid,
    cap1: lid,
  );
  turned(
    b.s,
    Vector3.zero(),
    const [(0.032, 0.055), (0.035, 0.058), (0.035, 0.073), (0.021, 0.087)],
    shell(true),
    sides: 12,
    cap0: lid,
    cap1: b.art('metal', c[0], 32, 32, (a) {
      a.ring(16, 16, 12, 2, c[1]);
    }, edge: 'none'),
  );
  final post = b.mat('metal', c[1], w: 8, h: 24);
  for (var i = 0; i < 4; i++) {
    final a = i * math.pi / 2 + math.pi / 4;
    placed(b.s, xf(ry: a), () {
      pbox(b.s, v3(-0.004, 0.0312, 0.0235), v3(0.004, 0.0548, 0.0305), post);
    });
  }
  final glow = _piece(b, 'glow');
  turned(
    glow,
    Vector3.zero(),
    const [(0.02, 0.0312), (0.0222, 0.036), (0.0222, 0.05), (0.02, 0.0548)],
    _glowTex(b, c[2]),
    end0: false,
    end1: false,
  );
  final button = _piece(b, 'button');
  turned(
    button,
    Vector3.zero(),
    const [(0.0105, 0.0872), (0.0105, 0.093), (0.0085, 0.095)],
    b.mat('plastic', c[1], w: 16, h: 8, edge: 'none'),
    sides: 8,
    end0: false,
    cap1: b.mat('flat', c[2], w: 8, h: 8, edge: 'none'),
  );
  b.hold = v3(0, 0.043, 0);
  b.holdRadius = 0.035;
  b.points['button'] = v3(0, 0.095, 0);
  _held(b, v3(0, 1, 0), v3(-1, 0, 0));
  b.points['light'] = v3(0, 0.043, 0);
  b.game['glowColour'] = _hex(c[2]);
}

/// A flat disc with a plate standing in a ring on top.
void _step(PlainBuild b) {
  final c = b.c;
  final under = b.mat('metal', shade(c[0], 0.6), w: 32, h: 32, edge: 'none');
  turned(
    b.s,
    Vector3.zero(),
    const [(0.142, 0), (0.15, 0.007), (0.15, 0.04), (0.126, 0.054)],
    b.art('paint', c[0], 96, 24, (a) {
      a
        ..rect(0, 9, 96, 1, shade(c[0], 0.6))
        ..rect(0, 17, 96, 3, c[2]);
      for (var i = 4; i < 96; i += 12) {
        a.disc(i, 4, 1.6, shade(c[0], 0.55));
      }
    }, edge: 'none'),
    sides: 16,
    cap0: under,
    cap1: b.art('paint', shade(c[0], 0.85), 96, 96, (a) {
      // (Bolts round the ring, a dark well under the plate.)
      a
        ..ring(48, 48, 46, 2, shade(c[0], 0.6))
        ..disc(48, 48, 35, _dark);
      for (var i = 0; i < 8; i++) {
        final t = i * math.pi / 4;
        final x = 48 + 40.5 * math.sin(t), y = 48 + 40.5 * math.cos(t);
        a
          ..disc(x, y, 3, shade(_steel, 0.6))
          ..disc(x, y, 2, _steel);
      }
    }, edge: 'none'),
  );
  final plate = _piece(b, 'plate');
  turned(
    plate,
    Vector3.zero(),
    const [(0.086, 0.0555), (0.086, 0.063), (0.08, 0.067)],
    b.mat('metal', shade(c[1], 0.8), w: 48, h: 8, edge: 'none'),
    sides: 16,
    cap0: b.mat('metal', _dark, w: 8, h: 8, edge: 'none'),
    cap1: b.art('paint', c[1], 80, 80, (a) {
      a
        ..ring(40, 40, 37, 4, c[2])
        ..ring(40, 40, 24, 1.5, shade(c[1], 0.65));
      for (var i = 0; i < 6; i++) {
        final t = i * math.pi / 3;
        a.line(
          40 + 14 * math.sin(t),
          40 + 14 * math.cos(t),
          40 + 31 * math.sin(t),
          40 + 31 * math.cos(t),
          shade(c[1], 0.65),
        );
      }
    }, edge: 'none'),
  );
  turned(
    plate,
    Vector3.zero(),
    const [(0.02, 0.067), (0.02, 0.071), (0.016, 0.074)],
    b.mat('metal', c[2], w: 24, h: 8, edge: 'none'),
    end0: false,
    cap1: b.mat('metal', c[2], w: 16, h: 16, edge: 'none'),
  );
  // A carrying handle at the back.
  pipe(
    b.s,
    [
      v3(-0.03, 0.024, -0.1455),
      v3(-0.03, 0.024, -0.163),
      v3(-0.024, 0.024, -0.17),
      v3(0.024, 0.024, -0.17),
      v3(0.03, 0.024, -0.163),
      v3(0.03, 0.024, -0.1455),
    ],
    0.0045,
    b.mat('metal', _steel, w: 16, h: 16, edge: 'none'),
  );
  b.hold = v3(0, 0.024, -0.17);
  b.holdRadius = 0.0045;
  b.points['plate'] = v3(0, 0.074, 0);
  b.game['pressMetres'] = 0.0015;
}

/// A box bowed toward +Z on two pairs of legs, a peg for a wire on each
/// end of its top and a sight between them.
void _wire(PlainBuild b) {
  final c = b.c;
  const lo = 0.07, hi = 0.205, half = 0.146, deep = 0.044;
  double bow(double x) => 0.036 * (1 - (x / half) * (x / half));
  const steps = 8;
  final front = [for (var i = 0; i <= steps; i++) -half + 2 * half * i / steps];
  // (Seen from above; b runs to -Z.)
  final plan = <P2>[
    for (final x in front) (x, -bow(x) - deep / 2),
    for (final x in front.reversed) (x, -bow(x) + deep / 2),
  ];
  final n = plan.length;
  Tex face(bool out) => b.art('plastic', c[0], 48, 48, (a) {
    a
      ..rect(0, 4, 48, 1, shade(c[0], 0.6))
      ..rect(0, 43, 48, 1, shade(c[0], 0.6))
      ..rect(0, out ? 32 : 8, 48, 5, c[2]);
    if (out) {
      for (var i = 0; i < 48; i += 8) {
        a.rect(i, 8, 1, 21, shade(c[0], 0.72));
      }
    } else {
      a.print(8, 18, 32, 5, shade(c[0], 0.55), gap: 3);
    }
  }, edge: 'none');
  final f = face(true), k = face(false);
  final end = b.mat('plastic', shade(c[0], 0.85), w: 16, h: 32);
  extrude(
    b.s,
    plan,
    const [(lo, 1), (hi, 1)],
    frameUp(),
    side: end,
    sides: [
      for (var i = 0; i < n; i++)
        i < steps ? f : (i == steps || i == n - 1 ? end : k),
    ],
    cap0: b.mat('plastic', shade(c[0], 0.7), w: 48, h: 16, edge: 'none'),
    cap1: b.mat('plastic', shade(c[0], 1.05), w: 48, h: 16, edge: 'none'),
  );
  final steel = b.mat('metal', _steel, w: 8, h: 24, edge: 'none');
  final foot = b.mat('rubber', _ink, w: 8, h: 8, edge: 'none');
  for (final s in const [-1.0, 1.0]) {
    final x = s * 0.1, z = bow(0.1);
    pbox(
      b.s,
      v3(x - 0.008, lo - 0.008, z - 0.008),
      v3(x + 0.008, lo - 0.0003, z + 0.008),
      steel,
    );
    for (final t in const [-1.0, 1.0]) {
      final out = z + t * 0.05;
      pipe(
        b.s,
        [
          v3(x + s * 0.001, lo - 0.0085, z + t * 0.004),
          v3(x + s * 0.012, 0.008, out),
        ],
        0.0028,
        steel,
        sides: 5,
      );
      pbox(
        b.s,
        v3(x + s * 0.012 - 0.006, 0, out - 0.006),
        v3(x + s * 0.012 + 0.006, 0.0062, out + 0.006),
        foot,
      );
    }
  }
  final peg = _piece(b, 'pin');
  for (final (name, s) in const [('wireLeft', -1.0), ('wireRight', 1.0)]) {
    final o = v3(s * 0.1, 0, bow(0.1));
    turned(
      peg,
      o,
      const [
        (0.0075, hi + 0.0003),
        (0.0075, hi + 0.012),
        (0.004, hi + 0.014),
        (0.004, hi + 0.024),
      ],
      b.mat('metal', c[1], w: 16, h: 16, edge: 'none'),
      sides: 8,
      cap0: steel,
      cap1: steel,
    );
    b.points[name] = o + v3(0, hi + 0.02, 0);
  }
  final sight = b.mat('plastic', _ink, w: 8, h: 8);
  for (final s in const [-1.0, 1.0]) {
    pbox(
      b.s,
      v3(s * 0.007 - 0.003, hi + 0.0003, bow(0) - 0.012),
      v3(s * 0.007 + 0.003, hi + 0.013, bow(0) + 0.012),
      sight,
    );
  }
  b.hold = v3(0, (lo + hi) / 2, bow(0));
  b.holdRadius = deep / 2;
  b.points['front'] = v3(0, (lo + hi) / 2, bow(0) + deep / 2);
}

/// A low drum with three claws, its lamp in the middle of its top; its
/// underside goes against a floor or a wall.
void _beam(PlainBuild b) {
  // (As wide as the hands hold a mine.)
  const k = 1.4;
  Vector3 big(Vector3 p) => p * k;
  final c = b.c;
  final dark = b.mat('metal', shade(c[0], 0.6), w: 24, h: 24, edge: 'none');
  b.s.transform = big;
  turned(
    b.s,
    Vector3.zero(),
    const [
      (0.066, 0),
      (0.07, 0.004),
      (0.07, 0.02),
      (0.052, 0.034),
      (0.03, 0.036),
    ],
    b.art('paint', c[0], 96, 32, (a) {
      a
        ..rect(0, 14, 96, 3, c[1])
        ..rect(0, 13, 96, 1, shade(c[0], 0.6))
        ..rect(0, 17, 96, 1, shade(c[0], 0.6));
      for (var i = 4; i < 96; i += 16) {
        a
          ..rect(i, 22, 8, 5, _dark)
          ..rect(i + 1, 23, 6, 1, shade(c[0], 1.3));
      }
    }, edge: 'none'),
    sides: 12,
    cap0: dark,
    cap1: dark,
  );
  b.s.transform = null;
  final claw = b.mat('metal', c[1], w: 16, h: 16);
  for (var i = 0; i < 3; i++) {
    final a = i * 2 * math.pi / 3;
    final turn = xf(ry: a);
    placed(b.s, (p) => big(turn(p)), () {
      extrude(
        b.s,
        const [(0.0705, 0.003), (0.1, 0), (0.1, 0.006), (0.0705, 0.017)],
        const [(-0.011, 1), (0.011, 1)],
        (x, y, z) => v3(z, y, x),
        side: claw,
        cap0: claw,
        cap1: claw,
      );
    });
  }
  final lamp = _piece(b, 'glow');
  lamp.transform = big;
  turned(
    lamp,
    Vector3.zero(),
    const [(0.021, 0.0363), (0.021, 0.041), (0.014, 0.048), (0.005, 0.0505)],
    _glowTex(b, c[2], w: 32),
    end0: false,
    cap1: b.mat('flat', mix(c[2], 0xFFFFFFFF, 0.7), w: 8, h: 8, edge: 'none'),
  );
  lamp.transform = null;
  b.hold = v3(0, 0.02 * k, 0);
  b.holdRadius = 0.07 * k;
  b.points['beam'] = v3(0, 0.0505 * k, 0);
  b.points['light'] = v3(0, 0.043 * k, 0);
  b.game['glowColour'] = _hex(c[2]);
  b.game['sticksTo'] = 'walls';
}
