/// Dungeon dressing ([dungeonObjects]), plain low-poly models in the
/// catalogue's way, for any room: a cave's stalagmites and crystal
/// clusters; a ruin's stone pillar, broken pillar, fallen blocks,
/// rubble and a crumbled wall; a sewer's wall pipes, a wheel valve and a
/// floor grate; a factory's press, a loaded pallet, a steel girder, a
/// control panel and a conveyor.
///
/// Rock and stone are faceted skins (nature_shapes.dart: one closed
/// skin each, standing clear of the next) in the painted rock grain;
/// built things are blocks pushed into each other where they meet (the
/// builder cuts what is inside), nothing under the floor.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'catalogue.dart';
import 'nature_shapes.dart';

const _rockTex = 'nt_rock';

// Cave.
const _limeDark = 0xFF5E5262, _lime = 0xFF8A7C8C, _limeLight = 0xFFB4A8B0;
const _crystalDark = 0xFF5A3A9C, _crystal = 0xFF9A6CE8;
const _crystalLight = 0xFFD2B8FF, _crystalTeal = 0xFF3CC8C0;
// Ruin (the ruin finishes' sandstone and rose).
const _stoneDark = 0xFF847862, _stone = 0xFFB4A88E, _stoneLight = 0xFFD8CCB0;
// Sewer and factory.
const _pipeGreen = 0xFF4E7A5E, _copper = 0xFFB06A3C, _iron = 0xFF4A4C56;
const _red = 0xFFD0343C, _yellow = 0xFFE8B830, _teal = 0xFF2E8C86;
const _steel = 0xFF8C929C, _dark = 0xFF2A2C34, _rubber = 0xFF24242A;
const _carton = 0xFFC49A62, _cartonDark = 0xFF9C7448, _wood = 0xFFB08050;
const _lamp = 0xFF5CF07A, _lampRed = 0xFFFF5A5A;
// (Sewage: dark murky water, its wet edge darker; the channel's stone.)
const _sewage = 0xFF383C30, _wetEdge = 0xFF22261E, _kerb = 0xFF7E7C72;

void _nt(ShapeKit k, void Function(NtKit n) make) {
  final n = NtKit(k);
  make(n);
  n.done();
}

/// A rough rock ring (cave and rubble), turned [turn].
NtRing _ring(
  double y,
  double r,
  int c, {
  double? rz,
  double cx = 0,
  double cz = 0,
  double turn = 0,
  double rough = 0.12,
  double lift = 0,
  double square = 0,
}) => NtRing(
  y,
  r,
  c,
  rz: rz,
  cx: cx,
  cz: cz,
  turn: turn,
  rough: rough,
  lift: lift,
  square: square,
  tex: _rockTex,
);

/// A flat-faced block [sx]×[sy]×[sz] standing on [y0] at ([x], [z]),
/// turned [turn] about y, in [c] (its top a shade lighter, its sides in
/// the rock grain).
void _block(
  NtKit n,
  double x,
  double y0,
  double z,
  double sx,
  double sy,
  double sz,
  double turn,
  int c,
  int top,
) {
  final cs = math.cos(turn), sn = math.sin(turn);
  Vector3 p(double a, double y, double b) =>
      Vector3(x + a * cs + b * sn, y0 + y, z - a * sn + b * cs);
  final hx = sx / 2, hz = sz / 2;
  final c0 = p(-hx, 0, -hz), c1 = p(hx, 0, -hz), c2 = p(hx, 0, hz);
  final c3 = p(-hx, 0, hz);
  final t0 = p(-hx, sy, -hz), t1 = p(hx, sy, -hz), t2 = p(hx, sy, hz);
  final t3 = p(-hx, sy, hz);
  void quad(
    Vector3 a,
    Vector3 b,
    Vector3 cc,
    Vector3 d,
    int col,
    double w,
    double h,
  ) {
    n.tri(a, b, cc, col, tex: _rockTex, ua: (0, h), ub: (w, h), uc: (w, 0));
    n.tri(a, cc, d, col, tex: _rockTex, ua: (0, h), ub: (w, 0), uc: (0, 0));
  }

  const m = 0.8;
  quad(c3, c2, t2, t3, c, sx / m, sy / m);
  quad(c1, c0, t0, t1, c, sx / m, sy / m);
  quad(c2, c1, t1, t2, c, sz / m, sy / m);
  quad(c0, c3, t3, t0, c, sz / m, sy / m);
  quad(t3, t2, t1, t0, top, sx / m, sz / m);
}

/// A crystal: a six-sided prism standing on ([x], [z]), [r] across, its
/// top [h] up and leaning by ([lx], [lz]) (sheared: its foot stays on
/// the floor), coming to a point; facets alternating [a] and [b].
void _crystalAt(
  NtKit n,
  double x,
  double z,
  double r,
  double h,
  double lx,
  double lz,
  int a,
  int b,
  int tip,
) {
  final foot = <Vector3>[], head = <Vector3>[];
  for (var i = 0; i < 6; i++) {
    final t = i / 6 * 2 * math.pi + 0.3;
    foot.add(Vector3(x + math.cos(t) * r, 0, z + math.sin(t) * r));
    head.add(
      Vector3(
        x + lx + math.cos(t) * r * 0.86,
        h,
        z + lz + math.sin(t) * r * 0.86,
      ),
    );
  }
  final apex = Vector3(x + lx * 1.25, h + r * 2.2, z + lz * 1.25);
  for (var i = 0; i < 6; i++) {
    final j = (i + 1) % 6;
    final c = i.isEven ? a : b;
    // (Counter-clockwise from outside.)
    n.tri(foot[i], head[j], foot[j], c);
    n.tri(foot[i], head[i], head[j], c);
    n.tri(head[i], apex, head[j], i.isEven ? tip : b);
  }
}

/// A mesh lying along +x from [x0] to [x0] + [len] (a cylinder of
/// radius [r]) at height [y], [z] off the wall.
void _barX(
  ShapeKit k,
  double r,
  double len,
  int c,
  double x0,
  double y,
  double z, {
  String? tex,
}) => k.parts.add(
  ShapePart(
    'body',
    cylinderMesh(r, len, segments: 8),
    c,
    Matrix4.compose(
      Vector3(x0, y, z),
      Quaternion.axisAngle(Vector3(0, 0, 1), -math.pi / 2),
      Vector3.all(1),
    ),
    tex: tex,
    map: tex == null ? null : _map,
  ),
);

/// A cylinder along +z (out of the wall) from [z0], [len] long.
void _barZ(
  ShapeKit k,
  double r,
  double len,
  int c,
  double x,
  double y,
  double z0, {
  String? tex,
}) => k.parts.add(
  ShapePart(
    'body',
    cylinderMesh(r, len, segments: 8),
    c,
    Matrix4.compose(
      Vector3(x, y, z0),
      Quaternion.axisAngle(Vector3(1, 0, 0), math.pi / 2),
      Vector3.all(1),
    ),
    tex: tex,
    map: tex == null ? null : _map,
  ),
);

/// The dressing's photo materials (dungeon_finishes.dart's
/// dungeonTextures), a metre a repeat.
const _map = TexMap(1, 1);
const _rust = 'dg_rust', _tread = 'dg_tread', _card = 'dg_cardboard';
const _plywood = 'dg_wood', _chip = 'dg_chip', _paint = 'dg_paint';
const _steelTex = 'dg_steel', _grime = 'dg_grime', _brass = 'ph_brass';
const _water = 'dg_water';
const _rubberTex = 'ph_rubber';

final dungeonObjects = <RoomObjectType>[
  // -------------------------------------------------------------- cave
  // Three stalagmites: a tall one and two short, rough cones of
  // limestone.
  RoomObjectType('dgStalagmites', 'Stalagmites', 'Dungeon', 2, 2, 1.5, (k) {
    _nt(k, (n) {
      for (final (x, z, h, r, s) in const [
        (-0.12, -0.1, 1.5, 0.26, 41),
        (0.3, 0.26, 0.8, 0.16, 42),
        (-0.32, 0.3, 0.55, 0.12, 43),
      ]) {
        n.skin(
          [
            _ring(0, r, _limeDark, cx: x, cz: z),
            _ring(h * 0.3, r * 0.72, _lime, cx: x, cz: z, turn: 0.4),
            _ring(h * 0.68, r * 0.4, _lime, cx: x + 0.02, cz: z, turn: 0.8),
            _ring(h * 0.9, r * 0.16, _limeLight, cx: x + 0.03, cz: z, rough: 0),
          ],
          6,
          seed: s,
          apex: h,
        );
      }
    });
  }),
  // A cluster of violet and teal crystals leaning out from a middle.
  RoomObjectType('dgCrystals', 'Crystal cluster', 'Dungeon', 2, 2, 1.3, (k) {
    _nt(k, (n) {
      _crystalAt(
        n,
        0,
        0,
        0.13,
        0.95,
        0.02,
        -0.03,
        _crystal,
        _crystalDark,
        _crystalLight,
      );
      _crystalAt(
        n,
        0.3,
        0.18,
        0.09,
        0.5,
        0.12,
        0.06,
        _crystalTeal,
        _crystalDark,
        _crystalLight,
      );
      _crystalAt(
        n,
        -0.28,
        0.2,
        0.08,
        0.45,
        -0.14,
        0.08,
        _crystal,
        _crystalDark,
        _crystalLight,
      );
      _crystalAt(
        n,
        0.06,
        -0.33,
        0.07,
        0.36,
        0.03,
        -0.14,
        _crystalTeal,
        _crystalDark,
        _crystalLight,
      );
    });
  }),
  // -------------------------------------------------------------- ruin
  // A stone pillar: a square base, a round shaft, a square capital.
  RoomObjectType('dgPillar', 'Stone pillar', 'Dungeon', 2, 2, 3.0, (k) {
    _nt(k, (n) {
      n.skin(
        [
          _ring(0, 0.46, _stoneDark, square: 1, rough: 0.02),
          _ring(0.3, 0.46, _stone, square: 1, rough: 0.02),
          _ring(0.3, 0.33, _stone, rough: 0.03),
          _ring(0.42, 0.31, _stone, rough: 0.03),
          _ring(2.58, 0.28, _stone, rough: 0.03, turn: 0.2),
          _ring(2.66, 0.42, _stoneLight, square: 1, rough: 0.02),
          _ring(3.0, 0.46, _stoneLight, square: 1, rough: 0.02),
        ],
        8,
        seed: 51,
        apex: 3.0,
      );
    });
  }),
  // A broken pillar: snapped off with a jagged top, a fallen drum of it
  // lying beside.
  RoomObjectType('dgPillarBroken', 'Broken pillar', 'Dungeon', 3, 2, 1.6, (k) {
    _nt(k, (n) {
      n.skin(
        [
          _ring(0, 0.4, _stoneDark, cx: -0.32, square: 1, rough: 0.02),
          _ring(0.3, 0.4, _stone, cx: -0.32, square: 1, rough: 0.02),
          _ring(0.3, 0.33, _stone, cx: -0.32, rough: 0.03),
          _ring(1.2, 0.31, _stone, cx: -0.32, rough: 0.05),
          _ring(1.38, 0.3, _stoneLight, cx: -0.32, rough: 0.12, lift: 0.18),
        ],
        8,
        seed: 52,
        apex: 1.5,
      );
      // (The drum: a short block of the shaft on its side.)
      _block(n, 0.45, 0, 0.02, 0.46, 0.46, 0.56, 0.25, _stone, _stoneLight);
    });
  }),
  // Fallen dressed blocks: two on the floor, a third tipped against
  // them.
  RoomObjectType('dgFallenBlocks', 'Fallen blocks', 'Dungeon', 3, 2, 0.75, (k) {
    _nt(k, (n) {
      _block(n, -0.38, 0, -0.1, 0.62, 0.38, 0.44, 0.15, _stone, _stoneLight);
      _block(n, 0.38, 0, 0.12, 0.56, 0.36, 0.4, -0.35, _stoneDark, _stone);
      // (Resting on the first.)
      _block(n, -0.36, 0.38, -0.08, 0.44, 0.34, 0.34, 0.6, _stone, _stoneLight);
    });
  }),
  // Rubble: a low heap of broken stone and a few chips round it.
  RoomObjectType('dgRubble', 'Rubble', 'Dungeon', 3, 2, 0.45, (k) {
    _nt(k, (n) {
      n.skin(
        [
          _ring(0, 0.6, _stoneDark, rz: 0.36, rough: 0.2),
          _ring(0.2, 0.42, _stone, rz: 0.26, rough: 0.22, turn: 0.5),
          _ring(0.36, 0.18, _stoneLight, rz: 0.12, rough: 0.2, turn: 0.9),
        ],
        7,
        seed: 61,
        apex: 0.45,
      );
      _block(n, 0.62, 0, 0.3, 0.16, 0.1, 0.12, 0.7, _stone, _stoneLight);
      _block(n, -0.64, 0, -0.28, 0.14, 0.08, 0.18, 0.2, _stoneDark, _stone);
      _block(n, 0.55, 0, -0.32, 0.12, 0.07, 0.12, 1.1, _stone, _stoneLight);
    });
  }),
  // A crumbled wall: courses of block broken down to a stepped top.
  RoomObjectType('dgRuinWall', 'Crumbled wall', 'Dungeon', 4, 1, 1.8, (k) {
    _nt(k, (n) {
      // (Steps along x: from, to, height.)
      const steps = [
        (-0.98, -0.6, 1.8),
        (-0.6, -0.2, 1.45),
        (-0.2, 0.15, 1.6),
        (0.15, 0.5, 1.0),
        (0.5, 0.78, 0.7),
        (0.78, 0.98, 0.35),
      ];
      const z0 = -0.18, z1 = 0.18, m = 0.8;
      void quad(Vector3 a, Vector3 b, Vector3 c, Vector3 d, int col) {
        n.tri(
          a,
          b,
          c,
          col,
          tex: _rockTex,
          ua: (a.x / m, -a.y / m),
          ub: (b.x / m, -b.y / m),
          uc: (c.x / m, -c.y / m),
        );
        n.tri(
          a,
          c,
          d,
          col,
          tex: _rockTex,
          ua: (a.x / m, -a.y / m),
          ub: (c.x / m, -c.y / m),
          uc: (d.x / m, -d.y / m),
        );
      }

      for (var i = 0; i < steps.length; i++) {
        final (x0, x1, h) = steps[i];
        // (Front, back, top.)
        quad(
          Vector3(x0, 0, z1),
          Vector3(x1, 0, z1),
          Vector3(x1, h, z1),
          Vector3(x0, h, z1),
          _stone,
        );
        quad(
          Vector3(x1, 0, z0),
          Vector3(x0, 0, z0),
          Vector3(x0, h, z0),
          Vector3(x1, h, z0),
          _stoneDark,
        );
        quad(
          Vector3(x0, h, z1),
          Vector3(x1, h, z1),
          Vector3(x1, h, z0),
          Vector3(x0, h, z0),
          _stoneLight,
        );
        // (The step down to the next, or the end.)
        final next = i + 1 < steps.length ? steps[i + 1].$3 : 0.0;
        if (next < h) {
          quad(
            Vector3(x1, next, z1),
            Vector3(x1, next, z0),
            Vector3(x1, h, z0),
            Vector3(x1, h, z1),
            _stone,
          );
        } else if (next > h) {
          quad(
            Vector3(x1, h, z0),
            Vector3(x1, h, z1),
            Vector3(x1, next, z1),
            Vector3(x1, next, z0),
            _stone,
          );
        }
      }
      final (s0, _, h0) = steps.first;
      quad(
        Vector3(s0, 0, z0),
        Vector3(s0, 0, z1),
        Vector3(s0, h0, z1),
        Vector3(s0, h0, z0),
        _stone,
      );
      // (A block fallen off its top, at its foot.)
      _block(n, 0.62, 0, 0.42, 0.34, 0.26, 0.22, 0.5, _stone, _stoneLight);
    });
  }, mount: RoomMount.floor),
  // ------------------------------------------------------------- sewer
  // Two pipes along the wall on brackets: a green main and a copper
  // line over it.
  RoomObjectType('dgPipes', 'Wall pipes', 'Dungeon', 4, 1, 2.2, (k) {
    // (Each pipe in lengths, a flange between: nothing runs through
    // anything.)
    const cuts = [(-0.98, -0.33), (-0.27, 0.32), (0.38, 0.98)];
    for (final (a, b) in cuts) {
      _barX(k, 0.1, b - a, _pipeGreen, a, 1.7, 0.18, tex: _paint);
      _barX(k, 0.06, b - a, _copper, a, 2.05, 0.14, tex: _brass);
    }
    for (final x in const [-0.33, 0.32]) {
      _barX(k, 0.125, 0.06, _iron, x, 1.7, 0.18, tex: _rust);
      _barX(k, 0.08, 0.06, _iron, x, 2.05, 0.14, tex: _rust);
    }
    // (Brackets: an upright on the wall, an arm under each pipe.)
    for (final x in const [-0.7, 0.7]) {
      k.box(0.06, 0.52, 0.05, _iron, x, 1.78, 0.03, tex: _rust, map: _map);
      k.box(0.06, 0.04, 0.24, _iron, x, 1.58, 0.17, tex: _rust, map: _map);
      k.box(0.06, 0.04, 0.16, _iron, x, 1.97, 0.13, tex: _rust, map: _map);
    }
  }, mount: RoomMount.wall),
  // A wheel valve on a pipe stub out of the wall.
  RoomObjectType('dgValve', 'Wheel valve', 'Dungeon', 1, 1, 1.45, (k) {
    k.box(0.16, 0.16, 0.04, _iron, 0, 1.2, 0.02, tex: _rust, map: _map);
    _barZ(k, 0.06, 0.16, _pipeGreen, 0, 1.2, 0.04, tex: _paint);
    k.box(0.1, 0.1, 0.04, _iron, 0, 1.2, 0.22, tex: _rust, map: _map);
    _barZ(k, 0.025, 0.03, _steel, 0, 1.2, 0.24, tex: _steelTex);
    // (The wheel: an eight-sided rim, four spokes from a hub to it.)
    _nt(k, (n) {
      const ro = 0.175, ri = 0.145, z0 = 0.273, z1 = 0.295, y = 1.2;
      Vector3 at(double r, int i, double z) {
        final t = (i + 0.5) / 8 * 2 * math.pi;
        return Vector3(math.cos(t) * r, y + math.sin(t) * r, z);
      }

      for (var i = 0; i < 8; i++) {
        final j = i + 1;
        void quad(Vector3 a, Vector3 b, Vector3 c, Vector3 d) {
          (double, double) uv(Vector3 p) => (p.x * 2 + p.z * 2, p.y * 2);
          n.tri(a, b, c, _red, tex: _chip, ua: uv(a), ub: uv(b), uc: uv(c));
          n.tri(a, c, d, _red, tex: _chip, ua: uv(a), ub: uv(c), uc: uv(d));
        }

        quad(at(ri, i, z1), at(ro, i, z1), at(ro, j, z1), at(ri, j, z1));
        quad(at(ro, i, z0), at(ri, i, z0), at(ri, j, z0), at(ro, j, z0));
        quad(at(ro, i, z1), at(ro, i, z0), at(ro, j, z0), at(ro, j, z1));
        quad(at(ri, i, z0), at(ri, i, z1), at(ri, j, z1), at(ri, j, z0));
      }
    });
    final edge = 0.145 * math.cos(math.pi / 8);
    final len = edge - 0.04;
    for (final (x, yy, w, h) in [
      (0.04 + len / 2, 0.0, len, 0.024),
      (-0.04 - len / 2, 0.0, len, 0.024),
      (0.0, 0.04 + len / 2, 0.024, len),
      (0.0, -0.04 - len / 2, 0.024, len),
    ]) {
      k.box(w, h, 0.02, _red, x, 1.2 + yy, 0.284, tex: _chip, map: _map);
    }
    k.box(0.08, 0.08, 0.034, _red, 0, 1.2, 0.284, tex: _chip, map: _map);
  }, mount: RoomMount.wall),
  // A floor grate: a rusted frame and bars over the dark drain.
  RoomObjectType('dgGrate', 'Floor grate', 'Dungeon', 2, 2, 0.03, (k) {
    for (final (w, d, x, z) in const [
      (0.92, 0.06, 0.0, 0.43),
      (0.92, 0.06, 0.0, -0.43),
      (0.06, 0.8, 0.43, 0.0),
      (0.06, 0.8, -0.43, 0.0),
    ]) {
      k.box(w, 0.03, d, _iron, x, 0.015, z, tex: _rust, map: _map);
    }
    for (var i = 0; i < 6; i++) {
      k.box(
        0.03,
        0.022,
        0.8,
        _iron,
        -0.35 + i * 0.14,
        0.011,
        0,
        tex: _rust,
        map: _map,
      );
    }
    k.box(0.8, 0.012, 0.8, _rubber, 0, 0.006, 0, tex: _grime, map: _map);
  }, cover: true),
  // Sewage: a spread of murky water lying on the floor, its edge
  // wandering, a few flecks of scum on it (a floor covering: set along a
  // channel, round a cistern's island).
  RoomObjectType('dgSewage', 'Sewage water', 'Dungeon', 8, 4, 0.02, (k) {
    _nt(k, (n) {
      // (A calm outline: a long oval swelling and narrowing gently.)
      const sides = 20, y = 0.012;
      final edge = <Vector3>[
        for (var i = 0; i < sides; i++)
          () {
            final t = i / sides * 2 * math.pi;
            final f =
                0.9 + 0.06 * math.sin(2 * t + 0.7) + 0.04 * math.sin(3 * t);
            return Vector3(math.cos(t) * 1.9 * f, y, math.sin(t) * 0.9 * f);
          }(),
      ];
      (double, double) uv(Vector3 p) => (p.x / 2, p.z / 2);
      final mid = Vector3(0, y, 0);
      for (var i = 0; i < sides; i++) {
        final a = edge[i], b = edge[(i + 1) % sides];
        // (Its still top, then a dark wet edge down to the floor.)
        n.tri(
          mid,
          b,
          a,
          _sewage,
          tex: _water,
          ua: uv(mid),
          ub: uv(b),
          uc: uv(a),
        );
        final a0 = Vector3(a.x, 0, a.z), b0 = Vector3(b.x, 0, b.z);
        n.tri(a0, a, b, _wetEdge);
        n.tri(a0, b, b0, _wetEdge);
      }
    });
  }, cover: true),
  // A length of sewer channel: still sewage a hand deep between stone
  // lips, a sill across each end (lengths laid end to end down a
  // tunnel between its walkways; the sills are its little weirs).
  RoomObjectType('dgChannel', 'Sewer channel', 'Dungeon', 8, 4, 0.2, (k) {
    k.box(3.98, 0.1, 1.98, _sewage, 0, 0.05, 0, tex: _water, map: _map);
    for (final z in const [-0.9, 0.9]) {
      k.box(3.98, 0.2, 0.16, _kerb, 0, 0.1, z, tex: _grime, map: _map);
    }
    for (final x in const [-1.9, 1.9]) {
      k.box(0.16, 0.2, 1.66, _kerb, x, 0.1, 0, tex: _grime, map: _map);
    }
  }),
  // ----------------------------------------------------------- factory
  // A press: a tread-plate base, a chipped teal body, the press head
  // over a hazard-yellow bed, a ram of bare steel, a box of lit buttons.
  RoomObjectType('dgPress', 'Press machine', 'Dungeon', 3, 3, 2.2, (k) {
    k.box(1.4, 0.16, 1.3, _dark, 0, 0.08, 0, tex: _tread, map: _map);
    k.box(1.2, 1.9, 0.5, _teal, 0, 1.1, -0.38, tex: _chip, map: _map);
    k.box(1.0, 0.12, 0.7, _yellow, 0, 0.6, 0.18, tex: _chip, map: _map);
    k.box(0.9, 0.42, 0.62, _iron, 0, 0.36, 0.18, tex: _rust, map: _map);
    k.box(0.8, 0.3, 0.6, _teal, 0, 1.55, 0.2, tex: _chip, map: _map);
    k.box(0.16, 0.7, 0.16, _steel, 0, 1.0, 0.2, tex: _steelTex, map: _map);
    k.box(1.3, 0.22, 0.56, _teal, 0, 2.08, -0.34, tex: _chip, map: _map);
    k.box(0.36, 0.3, 0.08, _dark, 0.5, 1.2, -0.1, tex: _paint, map: _map);
    k.box(0.06, 0.06, 0.03, _lamp, 0.42, 1.25, -0.05, lit: true);
    k.box(0.06, 0.06, 0.03, _lampRed, 0.58, 1.25, -0.05, lit: true);
    // (Its back: a hatch and vent slots in the body.)
    k.box(0.6, 0.8, 0.02, _iron, 0, 1.0, -0.635, tex: _rust, map: _map);
    for (var i = 0; i < 3; i++) {
      k.box(0.4, 0.03, 0.02, _dark, 0, 1.6 + i * 0.08, -0.635);
    }
  }),
  // A plywood pallet with cardboard cartons stacked on it.
  RoomObjectType('dgPallet', 'Loaded pallet', 'Dungeon', 2, 2, 1.05, (k) {
    for (final z in const [-0.36, 0.0, 0.36]) {
      k.box(0.9, 0.08, 0.1, _wood, 0, 0.04, z, tex: _plywood, map: _map);
    }
    for (final x in const [-0.38, -0.12, 0.12, 0.38]) {
      k.box(0.16, 0.025, 0.9, _wood, x, 0.0925, 0, tex: _plywood, map: _map);
    }
    // (Cartons square on the boards, a little apart.)
    for (final (x, y, z, h, c) in const [
      (-0.21, 0.305, -0.21, 0.4, _carton),
      (0.21, 0.305, -0.21, 0.4, _cartonDark),
      (-0.21, 0.285, 0.21, 0.36, _carton),
      (-0.21, 0.705, -0.21, 0.4, _cartonDark),
    ]) {
      k.box(0.4, h, 0.4, c, x, y, z, tex: _card, map: _map);
    }
  }, tags: const RoomTags(breaks: BreakTag('smashes', speed: 4))),
  // A steel I-beam standing on a bolted base plate, a cap plate on top.
  RoomObjectType('dgGirder', 'Steel girder', 'Dungeon', 1, 1, 3.4, (k) {
    k.box(0.42, 0.03, 0.42, _iron, 0, 0.015, 0, tex: _rust, map: _map);
    for (final (x, z) in const [
      (-0.16, -0.16),
      (0.16, -0.16),
      (-0.16, 0.16),
      (0.16, 0.16),
    ]) {
      k.box(0.04, 0.03, 0.04, _iron, x, 0.04, z, tex: _steelTex, map: _map);
    }
    // (The flanges left and right, the thin web between: an I, open
    // to the front and back.)
    const fl = 0.025, depth = 0.3, web = 0.016, h = 3.34;
    for (final x in const [-(depth - fl) / 2, (depth - fl) / 2]) {
      k.box(fl, h, 0.24, _yellow, x, 0.03 + h / 2, 0, tex: _paint, map: _map);
    }
    k.box(
      depth - fl * 2 + 0.004,
      h,
      web,
      _yellow,
      0,
      0.03 + h / 2,
      0,
      tex: _paint,
      map: _map,
    );
    k.box(0.34, 0.03, 0.3, _iron, 0, 3.385, 0, tex: _rust, map: _map);
  }),
  // A control panel on the wall: a steel cabinet (vents in its sides, a
  // door seam and hinges), two gauges, lit buttons, a shelf of switches.
  RoomObjectType('dgPanel', 'Control panel', 'Dungeon', 2, 1, 1.7, (k) {
    k.box(0.8, 1.0, 0.24, _steel, 0, 1.15, 0.13, tex: _paint, map: _map);
    k.box(0.7, 0.06, 0.1, _dark, 0, 0.92, 0.3, tex: _steelTex, map: _map);
    // (The door's seam and hinges on its face.)
    k.box(0.012, 0.9, 0.01, _dark, 0.33, 1.15, 0.254);
    for (final y in const [0.82, 1.48]) {
      k.box(0.03, 0.08, 0.02, _iron, -0.4, y, 0.24, tex: _steelTex, map: _map);
    }
    for (final x in const [-0.18, 0.18]) {
      _barZ(k, 0.1, 0.03, _dark, x, 1.42, 0.25, tex: _steelTex);
    }
    for (final (x, c) in const [
      (-0.24, _lamp),
      (-0.08, _yellow),
      (0.08, _lampRed),
      (0.24, _lamp),
    ]) {
      k.box(0.07, 0.05, 0.04, c, x, 1.08, 0.27, lit: c != _yellow);
    }
    // (Vent slots down both sides.)
    for (final side in const [-1.0, 1.0]) {
      for (var i = 0; i < 5; i++) {
        k.box(0.01, 0.025, 0.14, _dark, side * 0.405, 1.3 + i * 0.06, 0.13);
      }
    }
  }, mount: RoomMount.wall),
  // A conveyor: a painted frame on steel legs, a rubber belt between end
  // rollers, cartons riding it.
  RoomObjectType('dgConveyor', 'Conveyor', 'Dungeon', 6, 2, 1.1, (k) {
    for (final x in const [-1.3, 0.0, 1.3]) {
      for (final z in const [-0.32, 0.32]) {
        k.box(0.06, 0.73, 0.06, _iron, x, 0.365, z, tex: _steelTex, map: _map);
      }
    }
    k.box(2.9, 0.1, 0.08, _yellow, 0, 0.78, -0.36, tex: _paint, map: _map);
    k.box(2.9, 0.1, 0.08, _yellow, 0, 0.78, 0.36, tex: _paint, map: _map);
    k.box(2.7, 0.06, 0.64, _rubber, 0, 0.8, 0, tex: _rubberTex, map: _map);
    // (Its rollers at the ends, across between the frame's sides.)
    for (final x in const [-1.385, 1.385]) {
      k.parts.add(
        ShapePart(
          'body',
          cylinderMesh(0.04, 0.64, segments: 8),
          _steel,
          Matrix4.compose(
            Vector3(x, 0.8, -0.32),
            Quaternion.axisAngle(Vector3(1, 0, 0), math.pi / 2),
            Vector3.all(1),
          ),
          tex: _steelTex,
          map: _map,
        ),
      );
    }
    k.box(0.4, 0.26, 0.34, _carton, -0.6, 0.96, 0, tex: _card, map: _map);
    k.box(
      0.36,
      0.24,
      0.3,
      _cartonDark,
      0.7,
      0.95,
      0.04,
      turnY: 0.2,
      tex: _card,
      map: _map,
    );
  }),
];
