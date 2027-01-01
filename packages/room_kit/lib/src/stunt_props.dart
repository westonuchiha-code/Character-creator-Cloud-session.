part of 'street_objects.dart';

// Ramps and road blocks (master list 10j5, step 3; owner, 2026-12-22:
// "make these roads more fun like ramps and closed off sections that you
// can break through and you know interesting short cuts ... and
// obviously all this stuff would have to be done in multiple states of
// Destruction"). Plain street-set models (chunky low-poly blocks, the
// boards, concrete, steel and rubber photo tiles tinted by each part's
// colour, no words or logos), group `Stunts` (the ramps) and `Roadblock`
// (what closes a road off). Each stands on y = 0, its front +z.
//
// A ramp rises toward its front: a car comes at it from -z and leaves
// it off its lip at its front edge, along +z. [rampSpecOf] gives its
// lip's height and place, its angle and width for a game's jump
// (road_stunts.dart works out where it lands at a range of speeds).
//
// A road block has damage states, each one's parts shown only in it
// (`intact`, `damaged`, `broken`; a plank ramp `intact`, `cracked`,
// `broken`, a steel ramp `intact`, `bent`), and its [BreakTag] lists
// the chunks it is made of (each a catalogue object of its own, shaped
// as it sits: placed at `at` turned `yaw`), together the whole thing,
// with their mass and the states they are gone in, in the fences'
// format: a game swaps the state, or throws the chunks.

/// A ramp's jump data: its lip's height (top of the surface at its
/// front edge, metres), how far forward of its middle the lip is, the
/// angle it leaves at (degrees up), the width a car can use, and where
/// its run-up leaves the ground ([foot], back of its middle).
class RampSpec {
  const RampSpec(
    this.lip,
    this.lipZ,
    this.angle,
    this.width,
    this.foot, {
    this.ways = 1,
  });
  final double lip, lipZ, angle, width, foot;

  /// How many sides it is jumped from, evenly round it (1: along +z).
  final int ways;
}

// ---------------------------------------------------------- helpers

/// A box [w] by [h] by [d] round the origin, each face cut into cells
/// no more than [cell] a side (long planks and plates sort beside the
/// small parts on them at their own short lengths, not one far middle).
AgGeo _cellBox(double w, double h, double d, {double cell = 0.3}) {
  final g = AgGeo();
  int n(double l) => math.max(1, (l / cell).ceil());
  // Each face: its corner, its two edges, its outward normal.
  final faces = [
    (
      Vector3(-w / 2, -h / 2, d / 2),
      Vector3(w, 0, 0),
      Vector3(0, h, 0),
      Vector3(0, 0, 1),
    ),
    (
      Vector3(w / 2, -h / 2, -d / 2),
      Vector3(-w, 0, 0),
      Vector3(0, h, 0),
      Vector3(0, 0, -1),
    ),
    (
      Vector3(-w / 2, h / 2, d / 2),
      Vector3(w, 0, 0),
      Vector3(0, 0, -d),
      Vector3(0, 1, 0),
    ),
    (
      Vector3(-w / 2, -h / 2, -d / 2),
      Vector3(w, 0, 0),
      Vector3(0, 0, d),
      Vector3(0, -1, 0),
    ),
    (
      Vector3(w / 2, -h / 2, d / 2),
      Vector3(0, 0, -d),
      Vector3(0, h, 0),
      Vector3(1, 0, 0),
    ),
    (
      Vector3(-w / 2, -h / 2, -d / 2),
      Vector3(0, 0, d),
      Vector3(0, h, 0),
      Vector3(-1, 0, 0),
    ),
  ];
  for (final (o, du, dv, out) in faces) {
    final nu = n(du.length), nv = n(dv.length);
    for (var i = 0; i < nu; i++) {
      for (var j = 0; j < nv; j++) {
        Vector3 at(int a, int b) => o + du * (a / nu) + dv * (b / nv);
        AgP uv(int a, int b) => (du.length * a / nu, dv.length * b / nv);
        g.quad(
          at(i, j),
          at(i + 1, j),
          at(i + 1, j + 1),
          at(i, j + 1),
          uv(i, j),
          uv(i + 1, j),
          uv(i + 1, j + 1),
          uv(i, j + 1),
          out,
        );
      }
    }
  }
  return g;
}

/// A box turned [pitch] degrees about +X (its +z end up), its middle at
/// ([x], [y], [z]), in cells ([_cellBox]).
void _pitched(
  ShapeKit k,
  double w,
  double h,
  double d,
  int c,
  double x,
  double y,
  double z,
  double pitch, {
  String tile = 'np_boards',
  double yaw = 0,
  double roll = 0,
}) => _geo(
  k,
  _cellBox(w, h, d),
  Matrix4.translationValues(x, y, z)
      .multiplied(Matrix4.rotationY(yaw * math.pi / 180))
      .multiplied(Matrix4.rotationX(-pitch * math.pi / 180))
      .multiplied(Matrix4.rotationZ(roll * math.pi / 180)),
  c,
  tile,
);

/// [k]'s parts that are the same in several states made one part shown
/// in all of them: two copies of one block would be pushed off each
/// other (the builder lifts a face lying on an as-big block's, worked
/// out over every state's parts at once) and stand out of place.
void _oneCopy(ShapeKit k) {
  final out = <ShapePart>[];
  final seen = <String, int>{};
  for (final p in k.parts) {
    if (p.inStates == null) {
      out.add(p);
      continue;
    }
    final key = [
      p.group,
      p.colour,
      p.tex,
      p.lit,
      p.half,
      p.inLooks,
      p.transform.storage.join(','),
      p.mesh.positions.join(','),
      p.mesh.indices.join(','),
    ].join('|');
    final at = seen[key];
    if (at == null) {
      seen[key] = out.length;
      out.add(p);
      continue;
    }
    final q = out[at];
    out[at] = ShapePart(
      q.group,
      q.mesh,
      q.colour,
      q.transform,
      half: q.half,
      tex: q.tex,
      altTex: q.altTex,
      lookTex: q.lookTex,
      map: q.map,
      lit: q.lit,
      inLooks: q.inLooks,
      inStates: {...q.inStates!, ...p.inStates!},
    );
  }
  k.parts
    ..clear()
    ..addAll(out);
}

/// The middle of what [build] makes (a chunk's centre of mass on its
/// own, before it is placed).
(double, double, double) _middleOf(void Function(ShapeKit) build) {
  final k = ShapeKit();
  build(k);
  final lo = Vector3.all(1e9), hi = Vector3.all(-1e9);
  for (final part in k.parts) {
    final ps = part.mesh.positions;
    for (var i = 0; i + 2 < ps.length; i += 3) {
      final v = part.transform.transform3(Vector3(ps[i], ps[i + 1], ps[i + 2]));
      lo.setValues(
        math.min(lo.x, v.x),
        math.min(lo.y, v.y),
        math.min(lo.z, v.z),
      );
      hi.setValues(
        math.max(hi.x, v.x),
        math.max(hi.y, v.y),
        math.max(hi.z, v.z),
      );
    }
  }
  return ((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, (lo.z + hi.z) / 2);
}

// ---------------------------------------------------------- plank ramp

const _prBoard = 0xFFC8A070, _prBearer = 0xFF8A6A48;
const _prL = 3.2, _prW = 2.0, _prT = 0.045, _prLip = 0.9;
const _prTan = (_prLip - _prT) / _prL;
final _prPitch = math.atan(_prTan) * 180 / math.pi;
final _prCos = math.cos(math.atan(_prTan));
final _prSlope = _prL / _prCos;
const _prXs = [-0.83, -0.5, -0.17, 0.17, 0.5, 0.83];

/// Where its two trestles stand (z): one under the lip, one under the
/// middle of the run-up.
const _prLipZ = _prL / 2 - 0.2, _prMidZ = -0.15;

/// The planks' underside's height at [z].
double _prUnder(double z) =>
    _prLip / 2 - _prT / 2 + z * _prTan - _prT / 2 / _prCos;

/// A trestle's beam top, just clear of the planks over its back edge.
double _prTop(double zc) => _prUnder(zc - 0.05) - 0.006;

/// One of the ramp's planks at [x], as it lies on the ramp ([len] along
/// it, its middle at [z]).
void _prPlank(ShapeKit k, double x, {double len = 0, double z = 0}) {
  _pitched(
    k,
    0.3,
    _prT,
    len == 0 ? _prSlope : len,
    _prBoard,
    x,
    _prLip / 2 - _prT / 2 + z * _prTan,
    z,
    _prPitch,
  );
}

/// A timber trestle at [zc], its beam's top at [top]: the beam across
/// the ramp's width, two splayed legs at each end.
void _prTrestle(ShapeKit k, double zc, double top) {
  _geo(
    k,
    _cellBox(_prW - 0.1, 0.08, 0.1),
    Matrix4.translationValues(0, top - 0.04, zc),
    _prBearer,
    'np_boards',
  );
  for (final x in const [-0.82, 0.82]) {
    for (final s in const [-1.0, 1.0]) {
      final z0 = zc + s * 0.085, z1 = zc + s * (0.12 + top * 0.25);
      _tube(
        k,
        [
          for (var i = 0; i <= 4; i++)
            Vector3(
              x,
              (top - 0.08) * (1 - i / 4) + 0.02 * i / 4,
              z0 + (z1 - z0) * i / 4,
            ),
        ],
        0.03,
        _prBearer,
        'np_boards',
        sides: 4,
      );
    }
  }
}

final _prLipTop = _prTop(_prLipZ), _prMidTop = _prTop(_prMidZ);

void _prTrestles(ShapeKit k) {
  _prTrestle(k, _prLipZ, _prLipTop);
  _prTrestle(k, _prMidZ, _prMidTop);
}

List<BreakPiece> _plankRamp(ShapeKit k) {
  _stated(k, {'intact'}, (t) {
    for (final x in _prXs) {
      _prPlank(t, x);
    }
  });
  _stated(k, {'intact', 'cracked'}, _prTrestles);
  // Cracked: the two middle planks snapped between the trestles, each
  // half sagging down to the break off the trestle it rests on.
  _stated(k, {'cracked'}, (t) {
    for (final x in _prXs) {
      if (x.abs() > 0.3) _prPlank(t, x);
    }
    const snap = 0.6, gap = 0.015;
    for (final x in const [-0.17, 0.17]) {
      final lo = ShapeKit(), hi = ShapeKit();
      _prPlank(
        lo,
        x,
        len: (snap - gap + _prL / 2) / _prCos,
        z: (snap - gap - _prL / 2) / 2,
      );
      _prPlank(
        hi,
        x,
        len: (_prL / 2 - snap - gap) / _prCos,
        z: (_prL / 2 + snap + gap) / 2,
      );
      for (final p in lo.parts) {
        t.parts.add(_moved(p, _tipX(4, y: _prUnder(_prMidZ), z: _prMidZ)));
      }
      for (final p in hi.parts) {
        t.parts.add(_moved(p, _tipX(-6, y: _prUnder(_prLipZ), z: _prLipZ)));
      }
    }
  });
  // Broken: knocked down: two planks left lying on the ground, the
  // trestles knocked over on their faces, front and back.
  _stated(k, {'broken'}, (t) {
    for (final (x, z, yaw) in const [(-0.45, 0.0, 8.0), (0.55, -0.3, -14.0)]) {
      _box(
        t,
        0.3,
        _prT,
        _prSlope,
        _prBoard,
        x,
        _prT / 2 + 0.002,
        z,
        turnY: yaw * math.pi / 180,
        tile: 'np_boards',
      );
    }
  });
  _stated(
    k,
    {'broken'},
    (t) => _prTrestle(t, 1.8, _prLipTop),
    m: _tipX(80, z: 1.8),
    rest: true,
  );
  _stated(
    k,
    {'broken'},
    (t) => _prTrestle(t, -1.75, _prMidTop),
    m: _tipX(-80, z: -1.75),
    rest: true,
  );
  // (Each chunk's model stands on y = 0 as it sits here: `at` puts it.)
  return [
    for (final (i, x) in _prXs.indexed)
      BreakPiece(
        'rpPlankBoard',
        (x, 0, 0),
        14,
        goneIn: i == 1 || i == 4 ? const [] : const ['broken'],
      ),
    const BreakPiece('rpTrestle', (0, 0, _prLipZ), 18),
    const BreakPiece('rpTrestleLow', (0, 0, _prMidZ), 12),
  ];
}

// ---------------------------------------------------------- dirt kicker

const _dkDirt = 0xFF8A6A4A;

/// The dirt kicker's long section (z, height): a run-up curving up to a
/// steep lip, a flat top, a short back slope.
const _dkProfile = [
  (-2.3, 0.0),
  (-1.3, 0.12),
  (-0.3, 0.36),
  (0.6, 0.68),
  (1.3, 1.02),
  (1.5, 1.02),
  (2.5, 0.0),
];
const _dkW = 3.0, _dkSide = 0.7;

void _dirtKicker(ShapeKit k) {
  final g = AgGeo();
  // (Each station: its top's height; the top [_dkW] wide, the sides
  // sloping out to the ground [_dkSide] a metre of height.)
  Vector3 p(double x, double y, double z) => Vector3(x, y, z);
  for (var i = 0; i + 1 < _dkProfile.length; i++) {
    final (z0, h0) = _dkProfile[i];
    final (z1, h1) = _dkProfile[i + 1];
    final w0 = _dkW / 2, w1 = _dkW / 2;
    final s0 = w0 + _dkSide * h0, s1 = w1 + _dkSide * h1;
    final up = Vector3(0, 1, 0);
    g.quad(
      p(-w0, h0, z0),
      p(w0, h0, z0),
      p(w1, h1, z1),
      p(-w1, h1, z1),
      (-w0, z0),
      (w0, z0),
      (w1, z1),
      (-w1, z1),
      up,
    );
    for (final sx in const [-1.0, 1.0]) {
      g.quad(
        p(sx * w0, h0, z0),
        p(sx * s0, 0.0, z0),
        p(sx * s1, 0.0, z1),
        p(sx * w1, h1, z1),
        (z0, h0),
        (z0, 0),
        (z1, 0),
        (z1, h1),
        Vector3(sx, 0.6, 0),
      );
    }
  }
  k.mesh(
    g.build(Matrix4.identity()),
    _dkDirt,
    tex: _tex('np_rock'),
    map: const TexMap.mesh(),
  );
}

// ---------------------------------------------------------- steel ramp

const _srPlate = 0xFF9AA0A8, _srFrame = 0xFF4A4E56, _srLip = 0xFFE8C83A;
const _srL = 3.0, _srW = 2.2, _srH = 0.9, _srT = 0.03;
final _srPitch = math.atan2(_srH - _srT, _srL) * 180 / math.pi;
final _srSlope = math.sqrt(_srL * _srL + (_srH - _srT) * (_srH - _srT));

/// The steel ramp: a chequer plate on two side channels, legs and a
/// brace under its high end, a yellow toothed lip plate. [bend]: buckled
/// (the plate sagging in the middle, one leg folded under).
void _steelRampBody(ShapeKit k, {bool bend = false}) {
  final tan = math.tan(_srPitch * math.pi / 180);
  final mid = _srH / 2 - _srT / 2;
  if (!bend) {
    _pitched(
      k,
      _srW - 0.16,
      _srT,
      _srSlope,
      _srPlate,
      0,
      mid,
      0,
      _srPitch,
      tile: 'gunmetal',
    );
  } else {
    final half = _srSlope / 2 - 0.02;
    final lo = ShapeKit(), hi = ShapeKit();
    _pitched(
      lo,
      _srW - 0.16,
      _srT,
      half,
      _srPlate,
      0,
      mid - _srL / 4 * tan,
      -_srL / 4,
      _srPitch,
      tile: 'gunmetal',
    );
    _pitched(
      hi,
      _srW - 0.16,
      _srT,
      half,
      _srPlate,
      0,
      mid + _srL / 4 * tan,
      _srL / 4,
      _srPitch,
      tile: 'gunmetal',
    );
    for (final p in lo.parts) {
      k.parts.add(_moved(p, _tipX(6, z: -_srL / 2)));
    }
    for (final p in hi.parts) {
      k.parts.add(_moved(p, _tipX(-6, y: _srH, z: _srL / 2)));
    }
  }
  // The side channels, along its edges.
  // (Starting half a metre up, so their foot stays above the ground.)
  final cs = math.cos(_srPitch * math.pi / 180);
  for (final x in const [-_srW / 2 + 0.04, _srW / 2 - 0.04]) {
    _pitched(
      k,
      0.07,
      0.14,
      _srSlope - 0.5,
      _srFrame,
      x,
      mid - 0.04 / cs + 0.25 * tan * cs,
      0.25 * cs,
      _srPitch,
      tile: 'gunmetal',
    );
  }
  // The lip plate.
  // (Lying on the plate's top at its high end, 4 mm over it.)
  final sn = math.sin(_srPitch * math.pi / 180);
  final cn = math.cos(_srPitch * math.pi / 180);
  const along = 0.08, lt = 0.012;
  final up = _srT / 2 + 0.004 + lt / 2;
  _pitched(
    k,
    _srW - 0.2,
    lt,
    0.15,
    _srLip,
    0,
    mid + (_srSlope / 2 - along) * sn + up * cn,
    (_srSlope / 2 - along) * cn - up * sn,
    _srPitch,
    tile: 'enamel',
  );
  // Legs and their brace under its high end.
  const lz = _srL / 2 - 0.25;
  final legH = _srH - 0.12;
  for (final (i, x) in const [-_srW / 2 + 0.2, _srW / 2 - 0.2].indexed) {
    if (bend && i == 1) {
      _box(
        k,
        0.07,
        legH,
        0.07,
        _srFrame,
        x + 0.2,
        0.04,
        lz - legH / 2,
        turnX: math.pi / 2,
        tile: 'gunmetal',
      );
    } else {
      _box(k, 0.07, legH, 0.07, _srFrame, x, legH / 2, lz, tile: 'gunmetal');
    }
  }
  _box(
    k,
    _srW - 0.5,
    0.05,
    0.05,
    _srFrame,
    0,
    legH * 0.45,
    lz,
    tile: 'gunmetal',
  );
}

List<BreakPiece> _steelRamp(ShapeKit k) {
  _stated(k, {'intact'}, _steelRampBody);
  _stated(k, {'bent'}, (t) => _steelRampBody(t, bend: true));
  return const [];
}

// --------------------------------------------- half-built road end

const _reDeck = 0xFF3A3A40, _reSide = 0xFFB8B2A6, _reBar = 0xFF8A5A3E;
const _reL = 7.0, _reW = 6.0, _reH = 1.5, _reT = 0.4;
final _rePitch = math.atan2(_reH, _reL) * 180 / math.pi;

/// A half-built road (or a bridge's unfinished end): its asphalt deck
/// rising off the ground to a sudden end, concrete sides and a pier
/// under its end, steel bars sticking out of the broken face.
void _roadEnd(ShapeKit k) {
  final tan = _reH / _reL;
  // The deck: a concrete wedge, its top asphalt.
  final g = AgGeo();
  Vector3 p(double x, double y, double z) => Vector3(x, y, z);
  const hw = _reW / 2, z0 = -_reL / 2, z1 = _reL / 2;
  // (In five lengths so its long faces sort beside the bars.)
  const n = 5;
  for (var i = 0; i < n; i++) {
    final za = z0 + _reL * i / n, zb = z0 + _reL * (i + 1) / n;
    final ya = (za - z0) * tan, yb = (zb - z0) * tan;
    final ba = math.max(0.0, ya - _reT), bb = math.max(0.0, yb - _reT);
    for (final sx in const [-1.0, 1.0]) {
      g.quad(
        p(sx * hw, ba, za),
        p(sx * hw, ya, za),
        p(sx * hw, yb, zb),
        p(sx * hw, bb, zb),
        (za, ba),
        (za, ya),
        (zb, yb),
        (zb, bb),
        Vector3(sx, 0, 0),
      );
    }
    if (bb > 0.001) {
      g.quad(
        p(-hw, ba, za),
        p(hw, ba, za),
        p(hw, bb, zb),
        p(-hw, bb, zb),
        (-hw, za),
        (hw, za),
        (hw, zb),
        (-hw, zb),
        Vector3(0, -1, 0),
      );
    }
  }
  // (Its broken end.)
  g.quad(
    p(-hw, _reH - _reT, z1),
    p(hw, _reH - _reT, z1),
    p(hw, _reH, z1),
    p(-hw, _reH, z1),
    (-hw, 0),
    (hw, 0),
    (hw, _reT),
    (-hw, _reT),
    Vector3(0, 0, 1),
  );
  k.mesh(
    g.build(Matrix4.identity()),
    _reSide,
    tex: _tex('concrete'),
    map: const TexMap.mesh(),
  );
  final top = AgGeo();
  for (var i = 0; i < n; i++) {
    final za = z0 + _reL * i / n, zb = z0 + _reL * (i + 1) / n;
    final ya = (za - z0) * tan + 0.003, yb = (zb - z0) * tan + 0.003;
    top.quad(
      p(-hw + 0.05, ya, za),
      p(hw - 0.05, ya, za),
      p(hw - 0.05, yb, zb),
      p(-hw + 0.05, yb, zb),
      (-hw, za),
      (hw, za),
      (hw, zb),
      (-hw, zb),
      Vector3(0, 1, 0),
    );
  }
  k.mesh(
    top.build(Matrix4.identity()),
    _reDeck,
    tex: _tex('rubber'),
    map: const TexMap.mesh(),
  );
  // The pier under its end: two columns on a footing.
  for (final x in const [-1.8, 1.8]) {
    _box(
      k,
      0.6,
      _reH - _reT - 0.004,
      0.6,
      _reSide,
      x,
      (_reH - _reT) / 2,
      z1 - 0.6,
      tile: 'concrete',
    );
  }
  // Steel bars out of its broken face, bent this way and that.
  for (var i = 0; i < 9; i++) {
    final x = -hw + 0.4 + i * (_reW - 0.8) / 8;
    final y = _reH - _reT / 2 + (i.isEven ? 0.08 : -0.08);
    final bend = (i % 3 - 1) * 0.12;
    _tube(
      k,
      [
        Vector3(x, y, z1 - 0.02),
        Vector3(x, y, z1 + 0.2),
        Vector3(x + bend, y + bend.abs(), z1 + 0.38),
      ],
      0.012,
      _reBar,
      'gunmetal',
      sides: 4,
    );
  }
}

// ------------------------------------------------------ road barrier

const _bkStripe = 0xFFEE6A1E, _bkWhite = 0xFFF4F2EA, _bkLeg = 0xFF5A5E66;
const _bkLamp = 0xFFFFB02A;
const _bkW = 1.6;

/// A striped board across [w] at height [y] (its middle), [t] thick at
/// z = 0, stripes slanting.
void _bkBoard(ShapeKit k, double w, double y) {
  const t = 0.024, slant = 0.5, gap = 0.17;
  // (A white board, its stripes painted on each face 6 mm out.)
  _box(k, w, 0.2, t, _bkWhite, 0, y, 0, tile: 'enamel');
  final n = (w / gap).ceil() + 2;
  for (var i = -1; i < n; i += 2) {
    final lo = -w / 2 - 0.1 + i * gap, hi = lo + gap;
    var poly = _rect(0, 0, w - 0.01, 0.19);
    poly = _clipPoly(poly, (x, y) => x - slant * y - lo);
    poly = _clipPoly(poly, (x, y) => hi - (x - slant * y));
    if (poly.length < 3) continue;
    _mark(k, poly, Matrix4.translationValues(0, y, t / 2 + 0.006), _bkStripe);
    _mark(
      k,
      [for (final (x, yy) in poly.reversed) (-x, yy)],
      Matrix4.translationValues(
        0,
        y,
        -t / 2 - 0.006,
      ).multiplied(Matrix4.rotationY(math.pi)),
      _bkStripe,
    );
  }
}

/// One A-frame leg at [x].
void _bkLegAt(ShapeKit k, double x) {
  for (final dz in const [-1.0, 1.0]) {
    _tube(
      k,
      [
        for (var i = 0; i <= 4; i++)
          Vector3(x, 0.07 + 0.93 * i / 4, dz * (0.27 - 0.22 * i / 4)),
      ],
      0.025,
      _bkLeg,
      'gunmetal',
      sides: 4,
    );
  }
  _box(k, 0.06, 0.04, 0.62, _bkLeg, x, 0.02, 0, tile: 'rubber');
}

void _bkLampAt(ShapeKit k, double x) {
  _box(k, 0.04, 0.1, 0.04, _bkLeg, x, 1.07, 0, tile: 'gunmetal');
  _box(k, 0.14, 0.12, 0.07, _bkLamp, x, 1.18, 0, group: 'glow');
}

const _bkX = _bkW / 2 - 0.08;

List<BreakPiece> _barrier(ShapeKit k) {
  void whole(ShapeKit t) {
    _bkLegAt(t, -_bkX);
    _bkLegAt(t, _bkX);
    _bkBoard(t, _bkW, 0.55);
    _bkBoard(t, _bkW, 0.88);
    _bkLampAt(t, _bkX);
  }

  _stated(k, {'intact'}, whole);
  // Damaged: racked back, its top board snapped off one leg and hanging
  // from the other, the lamp knocked off.
  _stated(k, {'damaged'}, (t) {
    _bkLegAt(t, -_bkX);
    _bkLegAt(t, _bkX);
    _bkBoard(t, _bkW, 0.55);
    final b = ShapeKit();
    _bkBoard(b, _bkW - 0.1, 0.88);
    for (final p in b.parts) {
      t.parts.add(
        _moved(
          p,
          Matrix4.translationValues(
            0,
            0,
            0.13,
          ).multiplied(_turnZ(-28, -_bkX + 0.05, 0.88)),
        ),
      );
    }
  });
  // Broken: knocked flat on its back, the top board and the lamp gone.
  _stated(
    k,
    {'broken'},
    (t) {
      _bkLegAt(t, -_bkX);
      _bkLegAt(t, _bkX);
      _bkBoard(t, _bkW, 0.55);
    },
    m: _tipX(-90),
    rest: true,
  );
  return [
    const BreakPiece('cbBarrierBoard', (0, 0.78, 0), 3, goneIn: ['broken']),
    const BreakPiece('cbBarrierBoard', (0, 0.45, 0), 3),
    const BreakPiece('cbBarrierLeg', (-_bkX, 0, 0), 4),
    const BreakPiece('cbBarrierLeg', (_bkX, 0, 0), 4),
    const BreakPiece(
      'cbBarrierLamp',
      (_bkX, 1.02, 0),
      1,
      goneIn: ['damaged', 'broken'],
    ),
  ];
}

// ------------------------------------------------------ hoarding

const _hdSheet = 0xFF4A6AB8, _hdPost = 0xFF8A6A48, _hdBand = 0xFFF2C434;
const _hdH = 2.1, _hdPost0 = 0.1, _hdT = 0.018;
const _hdZ = 0.0, _hdRails = [0.35, 1.75];

/// The gap a broken hoarding panel leaves at least (metres): a car's
/// width with room either side.
const _hdGap = 2.2;

/// A builder's hoarding's default panel.
const hoardingLength = 2.4;

void _hdPostAt(ShapeKit k, double x) => _slim(
  k,
  _hdPost0,
  _hdH + 0.1,
  _hdPost0,
  _hdPost,
  x,
  (_hdH + 0.1) / 2,
  -0.07,
);

/// A plywood strip from [x0] to [x1], [y0] to [y1], its band painted
/// across it (a jagged top [jag] when torn).
void _hdStrip(
  ShapeKit k,
  double x0,
  double x1,
  double y0,
  double y1, {
  bool jag = false,
  double dz = 0,
}) {
  if (jag) {
    // (Torn: its top a zigzag, the sheet built as columns of trapezoids,
    // each one convex.)
    final n = math.max(2, ((x1 - x0) / 0.12).round());
    final top = [
      for (var i = 0; i <= n; i++)
        (x0 + (x1 - x0) * i / n, y1 - (i.isOdd ? 0.12 : 0.0) - (i % 3) * 0.04),
    ];
    final g = AgGeo();
    final za = _hdZ + dz, zb = _hdZ + _hdT + dz;
    Vector3 v(double x, double y, double z) => Vector3(x, y, z);
    for (var i = 0; i < n; i++) {
      final (xa, ya) = top[i];
      final (xb, yb) = top[i + 1];
      for (final (z, out) in [(zb, 1.0), (za, -1.0)]) {
        g.quad(
          v(xa, y0, z),
          v(xb, y0, z),
          v(xb, yb, z),
          v(xa, ya, z),
          (xa, y0),
          (xb, y0),
          (xb, yb),
          (xa, ya),
          Vector3(0, 0, out),
        );
      }
      // (Its torn top edge and its bottom edge.)
      final dx = xb - xa, dy = yb - ya;
      g
        ..quad(
          v(xa, ya, za),
          v(xb, yb, za),
          v(xb, yb, zb),
          v(xa, ya, zb),
          (0, 0),
          (dx, 0),
          (dx, _hdT),
          (0, _hdT),
          Vector3(-dy, dx, 0),
        )
        ..quad(
          v(xa, y0, za),
          v(xb, y0, za),
          v(xb, y0, zb),
          v(xa, y0, zb),
          (0, 0),
          (dx, 0),
          (dx, _hdT),
          (0, _hdT),
          Vector3(0, -1, 0),
        );
    }
    for (final (x, y, out) in [
      (x0, top.first.$2, -1.0),
      (x1, top.last.$2, 1.0),
    ]) {
      g.quad(
        v(x, y0, za),
        v(x, y, za),
        v(x, y, zb),
        v(x, y0, zb),
        (0, 0),
        (y - y0, 0),
        (y - y0, _hdT),
        (0, _hdT),
        Vector3(out, 0, 0),
      );
    }
    _geo(k, g, Matrix4.identity(), _hdSheet, 'board');
  } else {
    _slab(
      k,
      [(x0, y0), (x1, y0), (x1, y1), (x0, y1)],
      _hdZ + dz,
      _hdZ + _hdT + dz,
      _hdSheet,
      tile: 'board',
    );
  }
  // (The band: a strip painted on its front, 2 mm off it.)
  const b0 = 1.0, b1 = 1.18;
  if (y0 < b1 && y1 > b0 && !jag) {
    _mark(
      k,
      _rect(
        (x0 + x1) / 2,
        (math.max(y0, b0) + math.min(y1, b1)) / 2,
        x1 - x0,
        math.min(y1, b1) - math.max(y0, b0),
      ),
      Matrix4.translationValues(0, 0, _hdZ + _hdT + dz + 0.006),
      _hdBand,
    );
  }
}

/// How far out the sheet in column [i], row [r] stands: never two
/// neighbours in one plane (sheets are never quite flush).
double _hdDz(int i, int r) => (i % 2) * 0.005 + r * 0.0025;

/// A hoarding's rails between [a] and [b] (behind its sheets).
void _hdRail(ShapeKit k, double a, double b, double y) => _geo(
  k,
  _cellBox(b - a, 0.07, 0.045),
  Matrix4.translationValues((a + b) / 2, y, -0.0285),
  _hdPost,
  'np_boards',
);

List<BreakPiece> _hoardingPanel(
  ShapeKit k,
  double length, {
  bool left = true,
  bool right = true,
}) {
  final pieces = <BreakPiece>[];
  for (final (on, x) in [(left, -length / 2), (right, length / 2)]) {
    if (!on) continue;
    _hdPostAt(k, x);
    pieces.add(BreakPiece('cbHoardingPost', (x, 0, 0), 8, part: 'post'));
  }
  final a = -length / 2 + _hdPost0 / 2 + 0.004;
  final b = length / 2 - _hdPost0 / 2 - 0.004;
  final xs = _along(a, b, 0.6);
  final sw = (b - a) / xs.length;
  void strips(
    ShapeKit t, {
    Set<int> gone = const {},
    Set<int> torn = const {},
  }) {
    for (final (i, x) in xs.indexed) {
      for (final (r, y0, y1) in const [(0, 0.05, 1.05), (1, 1.05, _hdH)]) {
        final key = i * 2 + r;
        if (gone.contains(key)) continue;
        _hdStrip(
          t,
          x - sw / 2 + 0.002,
          x + sw / 2 - 0.002,
          y0 + 0.002,
          y1,
          jag: torn.contains(key),
          dz: _hdDz(i, r),
        );
      }
    }
  }

  _stated(k, {'intact'}, (t) {
    for (final y in _hdRails) {
      _hdRail(t, a, b, y);
    }
    strips(t);
  });
  // Damaged: a hole punched low in the middle, the strips round it
  // pushed back, the bottom rail cracked back.
  final midI = xs.length ~/ 2;
  _stated(k, {'damaged'}, (t) {
    _hdRail(t, a, b, _hdRails[1]);
    final rl = ShapeKit(), rr = ShapeKit();
    final xm = xs[midI];
    _hdRail(rl, a, xm - 0.02, _hdRails[0]);
    _hdRail(rr, xm + 0.02, b, _hdRails[0]);
    for (final p in rl.parts) {
      t.parts.add(_moved(p, _turnY(9, a, -0.051)));
    }
    for (final p in rr.parts) {
      t.parts.add(_moved(p, _turnY(-9, b, -0.051)));
    }
    strips(t, gone: {midI * 2, (midI - 1) * 2}, torn: {});
    // (The strip above the hole torn at its foot, hanging back from
    // the middle rail: built torn at its top, turned upside down.)
    final hang = ShapeKit();
    _hdStrip(
      hang,
      -(xs[midI] + sw / 2 - 0.002),
      -(xs[midI] - sw / 2 + 0.002),
      -1.04,
      -0.45,
      jag: true,
    );
    for (final p in hang.parts) {
      t.parts.add(
        _moved(
          p,
          _tipX(25, y: 1.04, z: _hdZ).multiplied(Matrix4.rotationZ(math.pi)),
        ),
      );
    }
  });
  // Broken: a car-wide gap, the top strips left hanging torn off the top
  // rail, the rest gone; on a panel long enough, its end strips still
  // standing either side of the gap.
  final keepEnds = xs.length > 2 && (b - a) - 2 * sw >= _hdGap;
  _stated(k, {'broken'}, (t) {
    _hdRail(t, a, b, _hdRails[1]);
    for (final (i, x) in xs.indexed) {
      final end = (i == 0 || i == xs.length - 1) && keepEnds;
      if (end) {
        _hdStrip(
          t,
          x - sw / 2 + 0.002,
          x + sw / 2 - 0.002,
          0.05 + 0.002,
          1.05,
          dz: _hdDz(i, 0),
        );
        _hdStrip(
          t,
          x - sw / 2 + 0.002,
          x + sw / 2 - 0.002,
          1.05 + 0.002,
          _hdH,
          dz: _hdDz(i, 1),
        );
      } else {
        // (Each hanging a little out from the rail, at its own angle.)
        _stated(
          t,
          null,
          (u) => _hdStrip(
            u,
            x - sw / 2 + 0.002,
            x + sw / 2 - 0.002,
            1.45,
            _hdH,
            jag: true,
          ),
          m: _tipX(-(4.0 + 3 * (i % 2)), y: _hdH, z: _hdZ),
        );
      }
    }
  });
  for (final (i, x) in xs.indexed) {
    final end = (i == 0 || i == xs.length - 1) && keepEnds;
    for (final (r, y) in const [(0, 0.05), (1, 1.05)]) {
      pieces.add(
        BreakPiece(
          r == 0 ? 'cbHoardingStrip' : 'cbHoardingStripTop',
          (x, y, _hdZ),
          r == 0 ? 6 : 7,
          goneIn: end
              ? const []
              : r == 0 && (i == midI || i == midI - 1)
              ? const ['damaged', 'broken']
              : const ['broken'],
        ),
      );
    }
  }
  pieces.add(
    BreakPiece(
      'cbHoardingRail',
      (0, _hdRails[0] - 0.035, 0),
      6,
      goneIn: const ['broken'],
    ),
  );
  return pieces;
}

// ------------------------------------------------------ crates

const _ctWood = 0xFFB08A58, _ctBand = 0xFF6E5236;
const _ctS = 0.58;

/// A crate standing at ([x], [y] its foot, [z]), turned [yaw] (radians),
/// tipped [tip] about +X.
void _ctCrate(
  ShapeKit k,
  double x,
  double y,
  double z, {
  double yaw = 0,
  double tip = 0,
}) {
  final t = ShapeKit();
  _box(t, _ctS, _ctS, _ctS, _ctWood, 0, _ctS / 2, 0, tile: 'np_boards');
  // (Its corner battens: strips on its front and back, 2 mm out.)
  for (final zz in const [_ctS / 2 + 0.005, -_ctS / 2 - 0.005]) {
    for (final xx in const [-_ctS / 2 + 0.035, _ctS / 2 - 0.035]) {
      _mark(
        t,
        _rect(xx, _ctS / 2, 0.06, _ctS),
        zz > 0
            ? Matrix4.translationValues(0, 0, zz)
            : Matrix4.translationValues(
                0,
                0,
                zz,
              ).multiplied(Matrix4.rotationY(math.pi)),
        _ctBand,
      );
    }
  }
  final m = Matrix4.translationValues(x, y, z)
      .multiplied(Matrix4.rotationY(yaw))
      .multiplied(_tipX(tip * 180 / math.pi, y: 0, z: 0));
  for (final p in t.parts) {
    k.parts.add(_moved(p, m));
  }
}

/// Where each crate of the stack sits: two by two, two high.
// (Not quite in line, as a stack is: no two crates' faces in one plane.)
const _ctSpots = [
  (-0.31, 0.0, -0.32),
  (0.3, 0.0, -0.3),
  (-0.32, 0.0, 0.31),
  (0.31, 0.0, 0.33),
  (-0.28, _ctS + 0.004, -0.31),
  (0.33, _ctS + 0.007, -0.28),
  (-0.3, _ctS + 0.005, 0.32),
  (0.29, _ctS + 0.006, 0.35),
];

/// Each crate's slight turn (radians).
const _ctYaw = [0.03, -0.04, 0.05, -0.02, -0.06, 0.04, 0.02, -0.05];

/// A crate crushed flat at ([x], [z]), turned [yaw]: its sides burst
/// out low, a broken lid board lying across it.
void _ctCrushed(ShapeKit t, double x, double z, double yaw) {
  final k = ShapeKit();
  _box(k, 0.66, 0.16, 0.62, _ctWood, 0, 0.08, 0, tile: 'np_boards');
  _box(
    k,
    0.7,
    0.02,
    0.12,
    _ctBand,
    0.05,
    0.172,
    0.08,
    turnY: 0.5,
    tile: 'np_boards',
  );
  final m = Matrix4.translationValues(
    x,
    0,
    z,
  ).multiplied(Matrix4.rotationY(yaw));
  for (final p in k.parts) {
    t.parts.add(_moved(p, m));
  }
}

List<BreakPiece> _crates(ShapeKit k) {
  // (Which crates each state has lost: the damaged stack its top front
  // two; the broken one all but its back bottom two.)
  const damagedGone = {6, 7};
  const brokenGone = {2, 3, 4, 5, 6, 7};
  for (final (state, gone) in const [
    ('intact', <int>{}),
    ('damaged', damagedGone),
    ('broken', brokenGone),
  ]) {
    _stated(k, {state}, (t) {
      for (final (i, (x, y, z)) in _ctSpots.indexed) {
        if (gone.contains(i)) continue;
        _ctCrate(t, x, y, z, yaw: _ctYaw[i]);
      }
      if (state == 'damaged') {
        // (The two knocked off the top, on the road in front.)
        _ctCrate(t, 0.55, 0, 1.0, yaw: 0.6);
        _ctCrate(t, -0.6, 0, 1.15, yaw: -0.35);
      }
      if (state == 'broken') {
        // Two crates crushed flat in front of what still stands, and the
        // boards of the rest scattered round across the road.
        for (final (x, z, yaw) in const [
          (-0.43, 0.46, 0.15),
          (0.46, 0.5, -0.2),
        ]) {
          _ctCrushed(t, x, z, yaw);
        }
        for (var i = 0; i < 10; i++) {
          final a = 0.4 + i * 0.63, r = const [1.15, 1.3, 1.45][i % 3];
          _box(
            t,
            0.6,
            0.02,
            0.12,
            _ctWood,
            r * math.sin(a),
            0.012,
            r * math.cos(a),
            turnY: a + math.pi / 2 + (i.isEven ? 0.25 : -0.3),
            tile: 'np_boards',
          );
        }
      }
    });
  }
  return [
    for (final (i, (x, y, z)) in _ctSpots.indexed)
      BreakPiece(
        'cbCrate',
        (x, y, z),
        12,
        yaw: _ctYaw[i] * 180 / math.pi,
        goneIn: damagedGone.contains(i)
            ? const ['damaged', 'broken']
            : brokenGone.contains(i)
            ? const ['broken']
            : const [],
      ),
  ];
}

// ------------------------------------------------------ registry

/// A stunt or road-block model: its builder (its pieces from it), its
/// states, its stages and its size.
typedef _StuntDef = (
  String label,
  String group,
  int w,
  int d,
  double h,
  List<BreakPiece> Function(ShapeKit),
  List<String>? states,
  List<BreakStage> stages,
);

List<BreakPiece> _none(ShapeKit k, void Function(ShapeKit) b) {
  b(k);
  return const [];
}

final _stuntDefs = <String, _StuntDef>{
  'rpPlank': (
    'Plank ramp',
    'Stunts',
    4,
    10,
    _prLip + 0.02,
    _plankRamp,
    const ['intact', 'cracked', 'broken'],
    const [
      BreakStage('cracked', 9, ['intact']),
      BreakStage('broken', 16, ['intact', 'cracked']),
    ],
  ),
  'rpDirt': (
    'Dirt kicker',
    'Stunts',
    9,
    10,
    1.02,
    (k) => _none(k, _dirtKicker),
    null,
    const [],
  ),
  'rpSteel': (
    'Steel loading ramp',
    'Stunts',
    5,
    6,
    _srH,
    _steelRamp,
    const ['intact', 'bent'],
    const [
      BreakStage('bent', 14, ['intact']),
    ],
  ),
  'rpRoadEnd': (
    'Half-built road end',
    'Stunts',
    12,
    15,
    _reH + 0.2,
    (k) => _none(k, _roadEnd),
    null,
    const [],
  ),
  'cbBarrier': (
    'Road-works barrier',
    'Roadblock',
    4,
    2,
    1.24,
    _barrier,
    const ['intact', 'damaged', 'broken'],
    const [
      BreakStage('damaged', 2, ['intact']),
      BreakStage('broken', 5, ['intact', 'damaged']),
    ],
  ),
  'cbHoarding': (
    'Builder\'s hoarding',
    'Roadblock',
    5,
    1,
    _hdH + 0.1,
    (k) => _hoardingPanel(k, hoardingLength),
    const ['intact', 'damaged', 'broken'],
    const [
      BreakStage('damaged', 4, ['intact']),
      BreakStage('broken', 8, ['intact', 'damaged']),
    ],
  ),
  'cbCrates': (
    'Stacked crates',
    'Roadblock',
    7,
    7,
    _ctS * 2 + 0.01,
    _crates,
    const ['intact', 'damaged', 'broken'],
    const [
      BreakStage('damaged', 3, ['intact']),
      BreakStage('broken', 7, ['intact', 'damaged']),
    ],
  ),
};

/// The ramps' jump data (see [RampSpec]).
final _rampSpecs = <String, RampSpec>{
  'rpPlank': RampSpec(_prLip, _prL / 2, _prPitch, _prW - 0.1, -_prL / 2),
  'rpDirt': RampSpec(
    1.02,
    1.3,
    math.atan2(1.02 - 0.68, 0.7) * 180 / math.pi,
    _dkW,
    -2.3,
  ),
  'rpSteel': RampSpec(_srH, _srL / 2, _srPitch, _srW - 0.16, -_srL / 2),
  'rpRoadEnd': RampSpec(_reH, _reL / 2, _rePitch, _reW - 0.1, -_reL / 2),
  'arRamp': _arRampSpec,
};

/// [id]'s jump data (null: not a ramp).
RampSpec? rampSpecOf(String id) => _rampSpecs[id];

/// The chunks that fly off them: (name, width in cells, height, shape
/// as it sits in its model at x = 0 (each one's `at`)).
final _stuntPieceDefs =
    <String, (String, int, double, void Function(ShapeKit))>{
      'rpPlankBoard': ('Ramp plank (loose)', 1, 0.6, (k) => _prPlank(k, 0)),
      'rpTrestle': (
        'Ramp trestle (loose)',
        4,
        _prLipTop,
        (k) => _prTrestle(k, 0, _prLipTop),
      ),
      'rpTrestleLow': (
        'Ramp trestle, low (loose)',
        4,
        _prMidTop,
        (k) => _prTrestle(k, 0, _prMidTop),
      ),
      'cbBarrierBoard': (
        'Barrier board (loose)',
        4,
        0.2,
        (k) => _bkBoard(k, _bkW, 0.1),
      ),
      'cbBarrierLeg': ('Barrier leg (loose)', 1, 1.0, (k) => _bkLegAt(k, 0)),
      'cbBarrierLamp': (
        'Barrier lamp (loose)',
        1,
        0.22,
        (k) => _stated(
          k,
          null,
          (t) => _bkLampAt(t, 0),
          m: Matrix4.translationValues(0, -1.02, 0),
        ),
      ),
      'cbHoardingStrip': (
        'Hoarding strip (loose)',
        2,
        1.0,
        (k) => _hdStrip(k, -0.3, 0.3, 0.0, 1.0),
      ),
      'cbHoardingStripTop': (
        'Hoarding strip, top (loose)',
        2,
        _hdH - 1.05,
        (k) => _hdStrip(k, -0.3, 0.3, 0.0, _hdH - 1.05),
      ),
      'cbHoardingRail': (
        'Hoarding rail (loose)',
        5,
        0.07,
        (k) => _hdRail(k, -1.1, 1.1, 0.035),
      ),
      'cbHoardingPost': (
        'Hoarding post (loose)',
        1,
        _hdH + 0.1,
        (k) => _hdPostAt(k, 0),
      ),
      'cbCrate': ('Crate (loose)', 2, _ctS, (k) => _ctCrate(k, 0, 0, 0)),
    };

/// The road block [id] (cbHoarding: a hoarding) built [length] long with
/// or without its posts, like a fence panel ([fencePanelType]).
RoomObjectType hoardingPanelType(
  double length, {
  bool left = true,
  bool right = true,
}) {
  final def = _stuntDefs['cbHoarding']!;
  return _stuntType(
    'cbHoarding',
    def,
    (k) => _hoardingPanel(k, length, left: left, right: right),
    w: math.max(1, ((length + _hdPost0) / RoomDesign.cell - 1e-6).ceil()),
  );
}

RoomObjectType _stuntType(
  String id,
  _StuntDef def,
  List<BreakPiece> Function(ShapeKit) build, {
  int? w,
}) {
  final (label, group, w0, d, h, _, states, stages) = def;
  final pieces = [
    for (final p in build(ShapeKit()))
      p.withCentre(() {
        final c = _middleOf(_stuntPieceDefs[p.object]!.$4);
        final a = p.yaw * math.pi / 180;
        final cs = math.cos(a), sn = math.sin(a);
        return (
          p.at.$1 + c.$1 * cs + c.$3 * sn,
          p.at.$2 + c.$2,
          p.at.$3 - c.$1 * sn + c.$3 * cs,
        );
      }()),
  ];
  var mass = 0.0;
  for (final p in pieces) {
    if (p.part == null) mass += p.mass;
  }
  return RoomObjectType(
    id,
    label,
    group,
    w ?? w0,
    d,
    h,
    (k) {
      build(k);
      _oneCopy(k);
    },
    tags: RoomTags(
      stateList: states,
      breaks: stages.isEmpty
          ? null
          : BreakTag(
              'smashes',
              speed: stages.first.speed,
              stages: stages,
              pieces: pieces,
              mass: (mass * 10).round() / 10,
            ),
    ),
  );
}

/// The ramps, the road blocks and their loose pieces.
final stuntObjects = <RoomObjectType>[
  for (final e in _stuntDefs.entries) _stuntType(e.key, e.value, e.value.$6),
  for (final MapEntry(key: id, value: (label, w, h, shape))
      in _stuntPieceDefs.entries)
    RoomObjectType(
      id,
      label,
      'Roadblock',
      w,
      1,
      h,
      shape,
      tags: const RoomTags(breaks: BreakTag('knocks', speed: 1)),
    ),
];

const _stuntCols = <String, _Cols>{
  'rpPlank': _Cols(body: _prBoard, trim: _prBearer),
  'rpPlankBoard': _Cols(body: _prBoard),
  'rpTrestle': _Cols(body: _prBearer),
  'rpTrestleLow': _Cols(body: _prBearer),
  'rpDirt': _Cols(body: _dkDirt),
  'rpSteel': _Cols(body: _srPlate, trim: _srFrame, accent: _srLip),
  'rpRoadEnd': _Cols(body: _reSide, trim: _reDeck),
  'cbBarrier': _Cols(body: _bkStripe, trim: _bkWhite, metal: _bkLeg),
  'cbBarrierBoard': _Cols(body: _bkStripe, trim: _bkWhite),
  'cbBarrierLeg': _Cols(body: _bkLeg),
  'cbHoarding': _Cols(body: _hdSheet, trim: _hdPost, accent: _hdBand),
  'cbHoardingStrip': _Cols(body: _hdSheet, accent: _hdBand),
  'cbHoardingStripTop': _Cols(body: _hdSheet),
  'cbHoardingRail': _Cols(body: _hdPost),
  'cbHoardingPost': _Cols(body: _hdPost),
  'cbCrates': _Cols(body: _ctWood, trim: _ctBand),
  'cbCrate': _Cols(body: _ctWood, trim: _ctBand),
};

final _hoardingWays = [
  _way(
    'teal',
    'Teal, pink band',
    body: 0xFF2E8C8A,
    trim: _hdPost,
    accent: 0xFFF2A0C0,
  ),
  _way(
    'tangerine',
    'Tangerine, navy band',
    body: 0xFFE8742A,
    trim: _hdPost,
    accent: 0xFF2E3A66,
  ),
  _way(
    'white',
    'White, red band',
    body: 0xFFF0ECE2,
    trim: _hdPost,
    accent: 0xFFC8282A,
  ),
  _way(
    'ply',
    'Bare plywood',
    body: 0xFFC8A878,
    trim: _hdPost,
    accent: 0xFFB89868,
    muted: true,
  ),
];
final _crateWays = [
  _way('red', 'Red painted', body: 0xFFB83A30, trim: 0xFF6A2420),
  _way('green', 'Army green', body: 0xFF5A6A3A, trim: 0xFF3A4428),
  _way('blue', 'Blue painted', body: 0xFF3A62A8, trim: 0xFF243E6A),
  _way('pine', 'Bare pine', body: 0xFFC8A878, trim: 0xFF8A6A48, muted: true),
];
final _barrierWays = [
  _way('red', 'Red and white', body: 0xFFC8282A, trim: _bkWhite, metal: _bkLeg),
  _way(
    'yellow',
    'Yellow and black',
    body: 0xFFF2C434,
    trim: 0xFF1E1E22,
    metal: _bkLeg,
  ),
  _way(
    'blue',
    'Blue and white',
    body: 0xFF2E5AB8,
    trim: _bkWhite,
    metal: _bkLeg,
  ),
  _way(
    'orange',
    'Orange and white',
    body: _bkStripe,
    trim: _bkWhite,
    metal: _bkLeg,
    muted: true,
  ),
];

final _stuntWays = <String, List<RoomColourway>>{
  'rpPlank': [
    _way('pine', 'Pine', body: 0xFFD8B880, trim: 0xFF8A6A48),
    _way('painted', 'Painted blue', body: 0xFF4A7AC8, trim: 0xFF2E3A66),
    _way('red', 'Painted red', body: 0xFFC8443A, trim: 0xFF5A2E2A),
    _way('old', 'Weathered', body: 0xFFA8A49C, trim: 0xFF7A7670, muted: true),
  ],
  'rpSteel': [
    // (A yellow lip on a dark frame is its own look, "As made".)
    _way(
      'orange',
      'Orange frame',
      body: _srPlate,
      trim: 0xFFE8742A,
      accent: 0xFF1E1E22,
    ),
    _way(
      'red',
      'Red frame',
      body: _srPlate,
      trim: 0xFFB8342A,
      accent: 0xFFF4F2EA,
    ),
    _way(
      'blue',
      'Blue frame',
      body: _srPlate,
      trim: 0xFF2E5AB8,
      accent: _srLip,
    ),
    _way(
      'rust',
      'Rusted',
      body: 0xFF8A6A58,
      trim: 0xFF6A4A3A,
      accent: 0xFF9A8A4A,
      muted: true,
    ),
  ],
  'cbBarrier': _barrierWays,
  'cbBarrierBoard': _barrierWays,
  'cbHoarding': _hoardingWays,
  'cbHoardingStrip': _hoardingWays,
  'cbCrates': _crateWays,
  'cbCrate': _crateWays,
};
