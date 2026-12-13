/// The bigger audio gear (audio_objects.dart lists it): three boomboxes
/// (a navy ball with grilles at its ends, a black oval with a CD lid on
/// top, a wide double-deck blaster with chrome rings), a separates hi-fi
/// (graphic equaliser, tuner, amplifier with a big knob, CD player, a
/// five-disc changer with its tray out, a double tape deck; each a unit
/// of its own that takes one more on top, and a ready-made stack), a
/// mini system with two speakers, and CD storage (a tower rack, a
/// two-drawer cabinet with its drawers out).
///
/// Real sizes: full-width units are 43 cm wide and 30 cm deep. Mostly
/// blocks (build.dart cuts where they meet and keeps flush faces apart);
/// round things are lathes (audio_geo.dart) set on the face they touch.
/// No text and no logos: displays show segment digits and bars only.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'audio_geo.dart';
import 'audio_portable.dart' show AgCols;
import 'catalogue.dart';

const _ink = 0xFF1C1A20;
const _white = 0xFFFFFFFF;
const _cone = 0xFF3A3840;
const _case = 0xFFC8D4DC;

/// A picture once over a thin plate [w]×[h] on a front face at [z].
void _plate(
  ShapeKit k,
  double w,
  double h,
  String tex,
  double x,
  double y,
  double z, {
  double d = 0.003,
  int colour = _white,
}) => k.box(
  w,
  h,
  d,
  colour,
  x,
  y,
  z + d / 2,
  tex: tex,
  map: TexMap(w, h, u0: -w / 2, v0: h / 2),
);

/// A small rubber button on a front face at [z].
void _btn(
  ShapeKit k,
  double w,
  double h,
  int c,
  double x,
  double y,
  double z,
) => k.box(w, h, 0.005, c, x, y, z + 0.0025, tex: 'hh_rubber');

/// A knob of [r] standing [d] off a front face at [z].
void _knob(
  ShapeKit k,
  double r,
  double d,
  int c,
  double x,
  double y,
  double z, {
  double? ring,
  int? ringColour,
}) {
  final ps = <AgPiece>[];
  var z0 = 0.0;
  if (ring != null) {
    ps.add(
      AgPiece(
        agLathe([(0, ring), (0.004, ring), (0.004, r)], seg: 16),
        ringColour ?? c,
        'ag_brushed',
      ),
    );
    z0 = 0.004;
  }
  ps
    ..add(AgPiece(agLathe([(z0, r), (z0 + d, r)], seg: 16), c, 'ag_brushed'))
    ..add(
      AgPiece(
        agLathe([(z0 + d, r), (z0 + d, 0)], seg: 16, fitR: r),
        c,
        'ag_knob',
      ),
    );
  agAdd(k, ps, agOnFront(z, x: x, y: y));
}

/// A speaker on a front face at [z]: a ring, the cone with its surround
/// and dust cap; [r] the ring's outside.
void _speaker(
  ShapeKit k,
  double r,
  int ringColour,
  double x,
  double y,
  double z,
) {
  final c = r - 0.008, t = r * 0.12;
  agAdd(k, [
    AgPiece(
      agRing(
        agCircle(0, 0, r, seg: 16),
        agCircle(0, 0, c, seg: 16),
        0,
        0.002,
        t,
      ),
      ringColour,
      'ag_brushed',
    ),
    AgPiece(
      agLathe([
        (0.002, c),
        (t * 0.7, c * 0.95),
        (t * 0.9, c * 0.88),
        (0.004, c * 0.32),
        (0.004, c * 0.26),
        (t * 1.2, c * 0.2),
        (t * 1.3, 0),
      ], seg: 16),
      _cone,
      'hh_rubber',
    ),
  ], agOnFront(z, x: x, y: y));
}

/// The colours of a big piece: chassis (body), front (metal), buttons
/// and baffles (trim), rings, lids and keys (accent).
typedef HiCols = AgCols;

// ------------------------------------------------------------ boomboxes

/// The ball: a squashed sphere lying on its side, a raised control panel
/// across its front, speaker grilles in rings at both ends, a handle
/// arching over and two rubber feet.
void _ball(ShapeKit k, HiCols c) {
  const seg = 16, a0 = -math.pi / 2 + math.pi / seg;
  double rOf(double z) => 0.15 * math.sqrt(1 - (z / 0.19) * (z / 0.19));
  const zs = [-0.142, -0.12, -0.09, -0.05, 0.0, 0.05, 0.09, 0.12, 0.142];
  final r1 = rOf(0.142);
  const cy = 0.012 + 0.1316;
  final m =
      Matrix4.translation(Vector3(0, cy, 0)) * Matrix4.rotationY(math.pi / 2);
  final body = agLathe([for (final z in zs) (z, rOf(z))], seg: seg, a0: a0);
  final ps = <AgPiece>[
    AgPiece(body, c.body, 'hh_shell'),
    for (final s in [1.0, -1.0]) ...[
      AgPiece(
        agLathe(
          [
            if (s > 0) ...[
              (0.142, r1),
              (0.158, r1),
              (0.158, 0.085),
              (0.15, 0.085),
            ] else ...[
              (-0.15, 0.085),
              (-0.158, 0.085),
              (-0.158, r1),
              (-0.142, r1),
            ],
          ],
          seg: seg,
          a0: a0,
        ),
        c.accent,
        'hh_shell',
      ),
      AgPiece(
        agLathe(
          s > 0 ? [(0.15, 0.085), (0.15, 0)] : [(-0.15, 0), (-0.15, 0.085)],
          seg: seg,
          a0: a0,
          fitR: 0.085,
        ),
        c.trim,
        'ag_grille',
      ),
    ],
    // The panel: a patch of the shell raised 4 mm, its picture once over.
    AgPiece(
      _patch(zs.sublist(2, 7), rOf, a0, seg, 10, 13, 0.004),
      _white,
      'ag_ballpanel',
    ),
  ];
  agAdd(k, ps, m);
  // Feet and handle.
  for (final x in [-0.08, 0.08]) {
    k.box(0.035, 0.012, 0.09, _ink, x, 0.006, 0, tex: 'hh_rubber');
  }
  agAdd(k, [
    AgPiece(
      agTube(
        [
          for (final (x, y) in [
            (-0.158, 0.092),
            (-0.174, 0.1),
            (-0.182, 0.14),
            (-0.16, 0.19),
            (-0.09, 0.222),
            (0.0, 0.23),
            (0.09, 0.222),
            (0.16, 0.19),
            (0.182, 0.14),
            (0.174, 0.1),
            (0.158, 0.092),
          ])
            Vector3(x, cy + y, 0),
        ],
        0.006,
        r2: 0.016,
        sides: 8,
        up: Vector3(0, 0, 1),
        caps: false,
      ),
      c.accent,
      'hh_shell',
    ),
  ], Matrix4.identity());
}

/// A patch of a lathe (stations [zs], radius [rOf]) between facets [k0]
/// and [k1] round, raised [lift]: its face (its picture once over) and
/// its four walls down to the lathe.
AgGeo _patch(
  List<double> zs,
  double Function(double) rOf,
  double a0,
  int seg,
  int k0,
  int k1,
  double lift,
) {
  final g = AgGeo();
  double t(int k) => a0 + 2 * math.pi * k / seg;
  Vector3 p(double z, double r, double a) =>
      Vector3(r * math.cos(a), r * math.sin(a), z);
  final z0 = zs.first, z1 = zs.last;
  AgP uv(double z, int k) => ((z - z0) / (z1 - z0), (k - k0) / (k1 - k0));
  for (var i = 0; i + 1 < zs.length; i++) {
    final za = zs[i], zb = zs[i + 1];
    final ra = rOf(za) + lift, rb = rOf(zb) + lift;
    for (var k = k0; k < k1; k++) {
      final tm = (t(k) + t(k + 1)) / 2;
      g.quad(
        p(za, ra, t(k)),
        p(za, ra, t(k + 1)),
        p(zb, rb, t(k + 1)),
        p(zb, rb, t(k)),
        uv(za, k),
        uv(za, k + 1),
        uv(zb, k + 1),
        uv(zb, k),
        Vector3(math.cos(tm), math.sin(tm), 0),
      );
    }
    // The walls along its top and bottom edges.
    for (final (k, s) in [(k0, -1.0), (k1, 1.0)]) {
      final a = t(k);
      g.quad(
        p(za, rOf(za), a),
        p(zb, rOf(zb), a),
        p(zb, rb, a),
        p(za, ra, a),
        (0.5, 0.02),
        (0.5, 0.02),
        (0.5, 0.02),
        (0.5, 0.02),
        Vector3(-math.sin(a) * s, math.cos(a) * s, 0),
      );
    }
  }
  // The walls at its ends.
  for (final (z, s) in [(z0, -1.0), (z1, 1.0)]) {
    final r = rOf(z);
    for (var k = k0; k < k1; k++) {
      g.quad(
        p(z, r, t(k)),
        p(z, r, t(k + 1)),
        p(z, r + lift, t(k + 1)),
        p(z, r + lift, t(k)),
        (0.02, 0.5),
        (0.02, 0.5),
        (0.02, 0.5),
        (0.02, 0.5),
        Vector3(0, 0, s),
      );
    }
  }
  return g;
}

/// The oval: a rounded slab, speaker grilles in rings either side, a
/// panel between them with a display and buttons, the round CD lid on
/// top and a row of keys in front of it.
void _oval(ShapeKit k, HiCols c) {
  const zb = -0.11, zf = 0.11, top = 0.21;
  final o = agRR(0, 0.105, 0.40, top, 0.09, seg: 5);
  agAdd(k, [
    AgPiece(
      agPrism(o, zb, zf, bevel: 0.006, back: true, rep: 0.12),
      c.body,
      'hh_shell',
    ),
    for (final x in [-0.118, 0.118]) ...[
      AgPiece(
        agRing(
          agCircle(x, 0.105, 0.068, seg: 16),
          agCircle(x, 0.105, 0.061, seg: 16),
          zf,
          zf + 0.002,
          zf + 0.008,
        ),
        c.accent,
        'hh_shell',
      ),
      AgPiece(
        agPrism(
          agCircle(x, 0.105, 0.061, seg: 16),
          zf,
          zf + 0.002,
          fitTop: true,
        ),
        c.trim,
        'ag_grille',
      ),
    ],
    AgPiece(
      agPrism(agRR(0, 0.1, 0.08, 0.15, 0.01), zf, zf + 0.004, bevel: 0.0015),
      c.accent,
      'hh_shell',
    ),
    AgPiece(
      agPrism(
        agRR(0, 0.145, 0.062, 0.022, 0.002),
        zf + 0.004,
        zf + 0.005,
        fitTop: true,
      ),
      _white,
      'ag_vfd',
    ),
    for (final x in [-0.016, 0.016])
      for (final y in [0.108, 0.092, 0.076])
        AgPiece(
          agPrism(
            agPill(x, y, 0.024, 0.008),
            zf + 0.004,
            zf + 0.0055,
            bevel: 0.0004,
            rep: 0.05,
          ),
          c.metal,
          'hh_rubber',
        ),
    AgPiece(
      agPrism(
        agCircle(0, 0.048, 0.01, seg: 12),
        zf + 0.004,
        zf + 0.008,
        bevel: 0.001,
      ),
      c.metal,
      'ag_brushed',
    ),
  ], Matrix4.identity());
  agAdd(k, [
    AgPiece(
      agPrism(
        agCircle(0, 0, 0.072, seg: 24),
        0,
        0.004,
        bevel: 0.0015,
        fitTop: true,
      ),
      c.accent,
      'ag_lid',
    ),
    AgPiece(
      agPrism(agCircle(0, 0, 0.012, seg: 10), 0.004, 0.0055),
      _ink,
      'hh_rubber',
    ),
    for (var i = 0; i < 5; i++)
      AgPiece(
        agPrism(
          agPill(-0.05 + i * 0.025, -0.088, 0.018, 0.007),
          0,
          0.0025,
          bevel: 0.0006,
          rep: 0.05,
        ),
        c.metal,
        'hh_rubber',
      ),
  ], agOnTop(top));
}

/// The double-deck blaster: a wide box on rubber feet, big woofers and
/// tweeters in chrome rings, a brushed centre panel with two tape doors,
/// a radio dial and a level meter, keys along the top, a carry handle
/// on posts and the aerial lying along the back.
void _blaster(ShapeKit k, HiCols c) {
  const fy = 0.008, h = 0.25, cy = fy + h / 2, fz = 0.07;
  for (final x in [-0.24, 0.24]) {
    for (final z in [-0.04, 0.04]) {
      k.box(0.05, fy, 0.03, _ink, x, fy / 2, z, tex: 'hh_rubber');
    }
  }
  k.box(
    0.58,
    h,
    0.14,
    c.body,
    0,
    cy,
    0,
    tex: 'hh_shell',
    map: const TexMap(0.12, 0.12),
  );
  k.box(
    0.2,
    0.236,
    0.004,
    c.metal,
    0,
    cy,
    fz + 0.002,
    tex: 'ag_brushed',
    map: const TexMap(0.2, 0.2),
  );
  const pz = fz + 0.004;
  for (final s in [-1.0, 1.0]) {
    _speaker(k, 0.088, c.trim, s * 0.19, 0.115, fz);
    _speaker(k, 0.022, c.trim, s * 0.19, 0.232, fz);
    _plate(k, 0.085, 0.06, 'ag_deck', s * 0.048, 0.088, pz, d: 0.004);
  }
  _plate(k, 0.18, 0.028, 'ag_dial', 0, 0.172, pz);
  _plate(k, 0.14, 0.022, 'ag_spectrum', 0, 0.218, pz);
  for (var i = 0; i < 6; i++) {
    _btn(
      k,
      0.012,
      0.008,
      i == 2 ? c.accent : _ink,
      -0.075 + i * 0.03,
      0.036,
      pz,
    );
  }
  const ty = fy + h;
  for (var i = 0; i < 8; i++) {
    k.box(
      0.02,
      0.01,
      0.03,
      i == 2 ? c.accent : c.metal,
      -0.0875 + i * 0.025,
      ty + 0.003,
      0.045,
      tex: 'ag_brushed',
      map: const TexMap(0.1, 0.1),
    );
  }
  for (final x in [-0.2, 0.2]) {
    k.box(
      0.025,
      0.05,
      0.03,
      c.metal,
      x,
      ty + 0.024,
      -0.02,
      tex: 'ag_brushed',
      map: const TexMap(0.1, 0.1),
    );
  }
  k.box(
    0.45,
    0.024,
    0.034,
    c.accent,
    0,
    ty + 0.061,
    -0.02,
    tex: 'hh_rubber',
    map: const TexMap(0.1, 0.1),
  );
  k.box(
    0.46,
    0.008,
    0.008,
    c.metal,
    -0.01,
    ty + 0.004,
    -0.055,
    tex: 'ag_brushed',
    map: const TexMap(0.1, 0.1),
  );
  k.box(0.012, 0.012, 0.012, c.metal, 0.226, ty + 0.006, -0.055);
}

// ---------------------------------------------------------------- hi-fi

/// A separates unit's kind.
enum HiFi { eq, tuner, amp, cd, changer, tape }

const _w = 0.43, _d = 0.30;

double _heightOf(HiFi u) => switch (u) {
  HiFi.eq => 0.075,
  HiFi.tuner => 0.065,
  HiFi.amp => 0.12,
  HiFi.cd => 0.09,
  HiFi.changer => 0.11,
  HiFi.tape => 0.12,
};

/// Unit [u] standing at [y0] on its feet: the chassis, a brushed front
/// a little wider, and its own controls. A changer's tray is out if
/// [trayOut] (three discs in its front pockets).
void _unit(ShapeKit k, HiFi u, HiCols c, double y0, {bool trayOut = false}) {
  final h = _heightOf(u);
  const foot = 0.006;
  for (final x in [-0.18, 0.18]) {
    for (final z in [-0.11, 0.11]) {
      k.box(0.04, foot, 0.04, _ink, x, y0 + foot / 2, z, tex: 'hh_rubber');
    }
  }
  final bh = h - foot, yc = y0 + foot + bh / 2;
  k.box(
    _w,
    bh,
    _d,
    c.body,
    0,
    yc,
    0,
    tex: 'hh_shell',
    map: const TexMap(0.12, 0.12),
  );
  k.box(
    0.436,
    bh,
    0.006,
    c.metal,
    0,
    yc,
    _d / 2 + 0.003,
    tex: 'ag_brushed',
    map: const TexMap(0.25, 0.25),
  );
  const fz = _d / 2 + 0.006;
  void power(double y) => _btn(k, 0.016, 0.009, c.trim, -0.195, y, fz);
  switch (u) {
    case HiFi.eq:
      _plate(k, 0.12, 0.032, 'ag_spectrum', -0.11, yc + 0.007, fz);
      power(yc + 0.007);
      for (var i = 0; i < 3; i++) {
        _btn(k, 0.012, 0.005, c.trim, -0.15 + i * 0.04, yc - 0.021, fz);
      }
      for (var i = 0; i < 10; i++) {
        final x = 0.02 + i * 0.018;
        k.box(0.003, 0.046, 0.002, _ink, x, yc, fz + 0.001);
        final lift = 0.016 * math.cos((i - 4.5) / 4.5 * 2.2);
        k.box(
          0.010,
          0.007,
          0.008,
          c.trim,
          x,
          yc + lift,
          fz + 0.004,
          tex: 'hh_rubber',
        );
      }
    case HiFi.tuner:
      _plate(k, 0.16, 0.028, 'ag_vfd', -0.04, yc + 0.007, fz);
      power(yc + 0.007);
      for (var i = 0; i < 8; i++) {
        _btn(k, 0.012, 0.006, c.trim, -0.11 + i * 0.019, yc - 0.019, fz);
      }
      _knob(
        k,
        0.018,
        0.012,
        c.metal,
        0.16,
        yc,
        fz,
        ring: 0.022,
        ringColour: c.accent,
      );
      for (final x in [0.085, 0.105]) {
        _btn(k, 0.012, 0.006, c.trim, x, yc - 0.019, fz);
      }
    case HiFi.amp:
      _knob(
        k,
        0.041,
        0.02,
        c.metal,
        0.12,
        yc,
        fz,
        ring: 0.048,
        ringColour: c.accent,
      );
      _knob(k, 0.02, 0.012, c.metal, 0.0, yc - 0.004, fz);
      for (var i = 0; i < 4; i++) {
        _knob(k, 0.011, 0.01, c.metal, -0.14 + i * 0.035, yc - 0.03, fz);
      }
      for (var i = 0; i < 5; i++) {
        _btn(k, 0.016, 0.006, c.trim, -0.13 + i * 0.024, yc + 0.035, fz);
      }
      power(yc + 0.035);
      _knob(k, 0.004, 0.003, _ink, -0.185, yc - 0.03, fz);
      _plate(k, 0.05, 0.012, 'ag_vfd', 0.0, yc + 0.038, fz);
    case HiFi.cd:
      k.box(0.226, 0.02, 0.002, _ink, -0.07, yc + 0.018, fz + 0.001);
      k.box(
        0.22,
        0.014,
        0.003,
        c.metal,
        -0.07,
        yc + 0.018,
        fz + 0.0035,
        tex: 'ag_brushed',
        map: const TexMap(0.2, 0.2),
      );
      _plate(k, 0.12, 0.026, 'ag_vfd', 0.13, yc + 0.016, fz);
      for (var i = 0; i < 6; i++) {
        _btn(k, 0.014, 0.006, c.trim, 0.08 + i * 0.022, yc - 0.022, fz);
      }
      power(yc - 0.022);
    case HiFi.changer:
      final ty = yc - 0.018;
      k.box(0.39, 0.03, 0.002, _ink, 0, ty, fz + 0.001);
      _plate(k, 0.12, 0.022, 'ag_vfd', 0.1, yc + 0.026, fz);
      for (var i = 0; i < 5; i++) {
        _btn(k, 0.016, 0.008, c.trim, -0.16 + i * 0.024, yc + 0.026, fz);
      }
      power(yc + 0.026);
      if (!trayOut) {
        k.box(
          0.38,
          0.024,
          0.005,
          c.metal,
          0,
          ty,
          fz + 0.0045,
          tex: 'ag_brushed',
          map: const TexMap(0.2, 0.2),
        );
      } else {
        const front = 0.392, back = 0.11, cz = 0.225;
        k.box(
          0.38,
          0.014,
          front - back,
          _ink,
          0,
          ty,
          (front + back) / 2,
          tex: 'hh_shell',
          map: const TexMap(0.2, 0.2),
        );
        k.box(
          0.38,
          0.026,
          0.008,
          c.metal,
          0,
          ty,
          front + 0.004,
          tex: 'ag_brushed',
          map: const TexMap(0.2, 0.2),
        );
        for (final (i, a) in [0.0, 1.0, -1.0].indexed) {
          final ang = a * 2 * math.pi / 5;
          agAdd(
            k,
            [
              AgPiece(
                agPrism(
                  agCircle(0, 0, 0.058, seg: 20),
                  0,
                  0.0012,
                  fitTop: true,
                ),
                _white,
                'ag_disc$i',
              ),
            ],
            agOnTop(
              ty + 0.007,
              x: 0.1 * math.sin(ang),
              z: cz + 0.1 * math.cos(ang),
            ),
          );
        }
      }
    case HiFi.tape:
      for (final s in [-1.0, 1.0]) {
        _plate(k, 0.15, 0.075, 'ag_deck', s * 0.1, yc + 0.012, fz, d: 0.004);
        for (var i = 0; i < 6; i++) {
          _btn(
            k,
            0.016,
            0.007,
            i == 1 ? c.accent : c.trim,
            s * 0.1 - 0.05 + i * 0.02,
            yc - 0.04,
            fz,
          );
        }
      }
      _plate(k, 0.036, 0.02, 'ag_spectrum', 0, yc + 0.03, fz);
      _btn(k, 0.014, 0.009, c.trim, 0, yc - 0.04, fz);
  }
}

/// The ready-made stack: amplifier, changer, tape deck, tuner and
/// equaliser, each on the one below; its top.
double _stack(ShapeKit k, HiCols c) {
  var y = 0.0;
  for (final u in [HiFi.amp, HiFi.changer, HiFi.tape, HiFi.tuner, HiFi.eq]) {
    _unit(k, u, c, y);
    y += _heightOf(u);
  }
  return y;
}

/// The mini system: a tall middle unit (CD lid on top, a big display,
/// two jog knobs, two tape doors) between two speakers.
void _mini(ShapeKit k, HiCols c) {
  const foot = 0.004;
  // The middle unit.
  for (final x in [-0.1, 0.1]) {
    for (final z in [-0.1, 0.1]) {
      k.box(0.03, foot, 0.03, _ink, x, foot / 2, z, tex: 'hh_rubber');
    }
  }
  const h = 0.296, cy = foot + h / 2, fz = 0.146;
  k.box(
    0.26,
    h,
    0.28,
    c.body,
    0,
    cy,
    0,
    tex: 'hh_shell',
    map: const TexMap(0.12, 0.12),
  );
  k.box(
    0.262,
    h,
    0.006,
    c.metal,
    0,
    cy,
    0.143,
    tex: 'ag_brushed',
    map: const TexMap(0.25, 0.25),
  );
  agAdd(k, [
    AgPiece(
      agPrism(
        agCircle(0, 0, 0.1, seg: 24),
        0,
        0.004,
        bevel: 0.0015,
        fitTop: true,
      ),
      c.accent,
      'ag_lid',
    ),
  ], agOnTop(foot + h, z: -0.01));
  _plate(k, 0.2, 0.06, 'ag_spectrum', 0, 0.228, fz);
  _plate(k, 0.1, 0.02, 'ag_vfd', 0, 0.18, fz);
  for (final s in [-1.0, 1.0]) {
    _knob(
      k,
      0.026,
      0.014,
      c.metal,
      s * 0.085,
      0.13,
      fz,
      ring: 0.033,
      ringColour: c.accent,
    );
    _plate(k, 0.1, 0.055, 'ag_deck', s * 0.0625, 0.06, fz, d: 0.004);
  }
  for (var i = 0; i < 3; i++) {
    _btn(k, 0.03, 0.008, c.trim, 0, 0.15 - i * 0.02, fz);
  }
  // The speakers.
  for (final s in [-1.0, 1.0]) {
    final x = s * 0.255;
    for (final dx in [-0.08, 0.08]) {
      for (final z in [-0.09, 0.09]) {
        k.box(0.03, foot, 0.03, _ink, x + dx, foot / 2, z, tex: 'hh_rubber');
      }
    }
    k.box(
      0.22,
      h,
      0.24,
      c.body,
      x,
      cy,
      0,
      tex: 'hh_shell',
      map: const TexMap(0.12, 0.12),
    );
    k.box(
      0.22,
      h,
      0.006,
      c.trim,
      x,
      cy,
      0.123,
      tex: 'hh_shell',
      map: const TexMap(0.12, 0.12),
    );
    _speaker(k, 0.078, c.accent, x, 0.12, 0.126);
    _speaker(k, 0.022, c.accent, x, 0.245, 0.126);
  }
}

// -------------------------------------------------------------- storage

/// A jewel case lying flat at ([x], [y], [z]) (its bottom), turned
/// [yaw], spine to the front: a clear-grey body and its spine, row
/// [row] of the spines picture.
void _caseFlat(
  ShapeKit k,
  double x,
  double y,
  double z,
  int row, {
  double yaw = 0,
}) {
  const w = 0.142, h = 0.0104, d = 0.125, s = 0.0015;
  Vector3 at(double dx, double dz) =>
      Matrix4.rotationY(yaw).transformed3(Vector3(dx, 0, dz))
        ..add(Vector3(x, y + h / 2, z));
  final b = at(0, -s / 2);
  k.box(
    w,
    h,
    d - s,
    _case,
    b.x,
    b.y,
    b.z,
    turnY: yaw,
    tex: 'ph_acrylic',
    map: const TexMap(0.1, 0.1),
  );
  final f = at(0, d / 2 - s / 2);
  k.box(
    w,
    h,
    s,
    _white,
    f.x,
    f.y,
    f.z,
    turnY: yaw,
    tex: 'ag_spines',
    map: TexMap(w, h * 8, u0: -w / 2, v0: h / 2 + (row % 8) * h),
  );
}

/// A tower rack: a base, two posts at the back with ribs at every slot,
/// a top bar; fifteen cases in eighteen slots, two lying in front.
void _tower(ShapeKit k, HiCols c) {
  const base = 0.015, pitch = 0.0125, slots = 18;
  const top = base + slots * pitch + 0.004;
  k.box(
    0.17,
    base,
    0.15,
    c.body,
    0,
    base / 2,
    -0.02,
    tex: 'hh_shell',
    map: const TexMap(0.2, 0.2),
  );
  for (final x in [-0.074, 0.074]) {
    k.box(
      0.014,
      top - base,
      0.014,
      c.body,
      x,
      base + (top - base) / 2,
      -0.084,
      tex: 'hh_shell',
      map: const TexMap(0.2, 0.2),
    );
    for (var i = 0; i <= slots; i++) {
      k.box(
        0.018,
        0.003,
        0.018,
        c.accent,
        x,
        base + i * pitch + 0.0015,
        -0.084,
      );
    }
  }
  k.box(
    0.17,
    0.012,
    0.03,
    c.body,
    0,
    top + 0.006,
    -0.084,
    tex: 'hh_shell',
    map: const TexMap(0.2, 0.2),
  );
  const empty = {3, 9, 14};
  for (var i = 0; i < slots; i++) {
    if (empty.contains(i)) continue;
    _caseFlat(k, 0, base + i * pitch + 0.0032, -0.0135, i * 3);
  }
  _caseFlat(k, 0.03, 0, 0.16, 2, yaw: 0.35);
  _caseFlat(k, 0.05, 0.0115, 0.17, 5, yaw: -0.15);
}

/// A jewel case standing on its edge, spine up, at ([x], [z]) on [y].
void _caseStanding(ShapeKit k, double x, double y, double z, int row) {
  const w = 0.142, h = 0.0104, d = 0.125, s = 0.0015;
  // (Turned a quarter: the spine's picture runs along it.)
  k.box(
    w,
    d - s,
    h,
    _case,
    x,
    y + (d - s) / 2,
    z,
    turnY: math.pi / 2,
    tex: 'ph_acrylic',
    map: const TexMap(0.1, 0.1),
  );
  k.box(
    w,
    s,
    h,
    _white,
    x,
    y + d - s / 2,
    z,
    turnY: math.pi / 2,
    tex: 'ag_spines',
    map: TexMap(w, h * 8, u0: -w / 2, v0: -h / 2 - (row % 8) * h),
  );
}

/// A two-drawer cabinet: its drawers pulled out, cases standing in
/// them spine up, a pull and a little lock on each front.
void _drawers(ShapeKit k, HiCols c) {
  const w = 0.34, h = 0.16, d = 0.36, out = 0.17, rim = 0.03;
  const tm = TexMap(0.12, 0.12);
  // The case: a solid back, a frame round the two openings in front.
  const zf = d / 2 - rim / 2;
  k.box(w, h, d - rim, c.body, 0, h / 2, -rim / 2, tex: 'hh_shell', map: tm);
  k.box(
    w,
    h - 0.149,
    rim,
    c.body,
    0,
    (h + 0.149) / 2,
    zf,
    tex: 'hh_shell',
    map: tm,
  );
  k.box(w, 0.011, rim, c.body, 0, 0.0055, zf, tex: 'hh_shell', map: tm);
  for (final x in [-0.16325, 0.0, 0.16325]) {
    k.box(
      x == 0 ? 0.017 : 0.0135,
      0.138,
      rim,
      c.body,
      x,
      0.08,
      zf,
      tex: 'hh_shell',
      map: tm,
    );
  }
  for (final s in [-1.0, 1.0]) {
    final x = s * 0.0825;
    const front = d / 2 + out;
    // The dark opening, the drawer's bottom, sides and back.
    k.box(0.148, 0.138, 0.002, _ink, x, 0.08, d / 2 - rim + 0.001);
    const len = 0.32, by = 0.014;
    const zc = front - 0.012 - len / 2;
    k.box(
      0.132,
      0.006,
      len,
      c.body,
      x,
      by + 0.003,
      zc,
      tex: 'hh_shell',
      map: const TexMap(0.25, 0.25),
    );
    for (final sx in [-1.0, 1.0]) {
      k.box(
        0.006,
        0.09,
        len,
        c.body,
        x + sx * 0.069,
        by + 0.045,
        zc,
        tex: 'hh_shell',
        map: const TexMap(0.25, 0.25),
      );
    }
    // The front, its pull and lock.
    k.box(
      0.156,
      0.136,
      0.012,
      c.metal,
      x,
      0.08,
      front - 0.006,
      tex: 'hh_shell',
      map: const TexMap(0.2, 0.2),
    );
    k.box(0.07, 0.014, 0.012, c.trim, x, 0.06, front + 0.006, tex: 'hh_rubber');
    _knob(k, 0.006, 0.004, c.accent, x + 0.05, 0.115, front);
    // The cases, spine up, side by side.
    for (var i = 0; i < 9; i++) {
      final cx = x - 0.058 + i * 0.0145;
      _caseStanding(
        k,
        cx,
        by + 0.0075,
        front - 0.012 - 0.074,
        i + (s > 0 ? 3 : 0),
      );
    }
  }
}

// ------------------------------------------------------------ catalogue

const boomBallCols = HiCols(0xFF1E2A5A, 0xFFC8CCD4, 0xFFB8C0CC, 0xFFE8ECF0);
const boomOvalCols = HiCols(0xFF1E1C24, 0xFFC8CCD4, 0xFF3A3842, 0xFFD8303A);
const boomTapeCols = HiCols(0xFF26242C, 0xFFC4C8D0, 0xFFB0B4BC, 0xFFE8383A);
const hifiCols = HiCols(0xFF26242C, 0xFFC4C8D0, 0xFF34323A, 0xFF4A8CE0);
const miniCols = HiCols(0xFF3A3C44, 0xFFC8CCD4, 0xFF2A2830, 0xFF5AA8F0);
const towerCols = HiCols(0xFF26242C, 0xFFC8CCD4, 0xFF34323A, 0xFFD8303A);
const drawerCols = HiCols(0xFFAEB4B8, 0xFFBCC2C6, 0xFF8C9296, 0xFF6A6E72);

RoomObjectType _type(
  String id,
  String label,
  void Function(ShapeKit k) f, {
  String group = 'Electronics',
  int w = 1,
  RoomTags tags = const RoomTags(),
}) => RoomObjectType(
  id,
  label,
  group,
  w,
  1,
  agTop(f),
  f,
  small: true,
  tags: tags,
);

String _unitName(HiFi u) => switch (u) {
  HiFi.eq => 'Graphic equaliser',
  HiFi.tuner => 'Tuner',
  HiFi.amp => 'Amplifier',
  HiFi.cd => 'CD player (hi-fi)',
  HiFi.changer => 'Five-disc changer',
  HiFi.tape => 'Double tape deck',
};

String _unitId(HiFi u) =>
    'agHifi${u.name[0].toUpperCase()}${u.name.substring(1)}';

/// The bigger gear: (type, its colours).
final bigAudio = <(RoomObjectType, HiCols)>[
  (
    _type(
      'agBoomBall',
      'Ball boombox',
      (k) => _ball(k, boomBallCols),
      tags: const RoomTags(sound: 'boombox'),
    ),
    boomBallCols,
  ),
  (
    _type(
      'agBoomOval',
      'Oval CD boombox',
      (k) => _oval(k, boomOvalCols),
      tags: const RoomTags(sound: 'boombox'),
    ),
    boomOvalCols,
  ),
  (
    _type(
      'agBoomTape',
      'Double-deck boombox',
      (k) => _blaster(k, boomTapeCols),
      tags: const RoomTags(sound: 'boombox'),
    ),
    boomTapeCols,
  ),
  for (final u in HiFi.values)
    (
      _type(
        _unitId(u),
        _unitName(u),
        (k) => _unit(k, u, hifiCols, 0, trayOut: u == HiFi.changer),
        tags: RoomTags(sound: 'hifi', surfaceTop: _heightOf(u)),
      ),
      hifiCols,
    ),
  (
    _type(
      'agHifiStack',
      'Hi-fi stack',
      (k) => _stack(k, hifiCols),
      tags: const RoomTags(sound: 'hifi', surfaceTop: 0.49),
    ),
    hifiCols,
  ),
  (
    _type(
      'agHifiMini',
      'Mini hi-fi system',
      (k) => _mini(k, miniCols),
      w: 2,
      tags: const RoomTags(sound: 'hifi'),
    ),
    miniCols,
  ),
  (
    _type(
      'agCdTower',
      'CD tower',
      (k) => _tower(k, towerCols),
      group: 'Storage',
      tags: const RoomTags(storage: true),
    ),
    towerCols,
  ),
  (
    _type(
      'agCdDrawers',
      'CD drawers',
      (k) => _drawers(k, drawerCols),
      group: 'Storage',
      tags: const RoomTags(storage: true),
    ),
    drawerCols,
  ),
];
