part of 'street_objects.dart';

// Fences that break (master list step 10j5, step 1; owner, 2026-12-22:
// "destructible fences like metal gated fences as well as like wooden
// like Farm fences and like house you know picket fences, and obviously
// all this stuff would have to be done in multiple states of
// Destruction"), group `Fence`: a house's picket fence, a farm's
// post-and-rail fence, a steel bar fence and its double gate. Plain
// everyday fences, built in the street set's way (chunky low-poly
// blocks, the board and enamel photo tiles tinted by the part's colour,
// no words or logos).
//
// Each one is a panel: its post at its left end (-x) and its infill (the
// pickets and rails, the rails, the bars) to its right one, the front +z.
// The panel's states are its damage, each one's parts shown only in it
// ([ShapePart.inStates]): `intact`; `leaning` (dented, pushed back: a
// picket fence leans back, a farm fence's middle rail cracks back and its
// top rail drops off one end, a bar fence bows back, a gate's leaves are
// forced back); `broken` (broken through: a car-sized gap between the
// posts, stubs left on them); `flat` (smashed flat: the infill lying on
// the ground behind); and `leaningFront`, `flatFront` (the same, hit from
// behind). A gate also has `open` (its leaves swung back). The posts
// stand in every state (a game can knock one out too: its loose piece).
// The loose pieces that fly off (a picket, a rail, a bar section, a gate
// leaf, a post) are objects of their own, and each panel's [BreakTag]
// says where each one sits, its mass, the states it is gone in, and
// which states follow which at what speed of hit. The game does the
// hitting and the flying.
//
// fences.dart lays them along streets and round building lots, a panel
// at a time, following curves and slopes ([fencePanelType]: a panel of
// any length, with or without its posts).

/// A fence panel's states (fence_props.dart), and a gate's.
const fenceStates = [
  'intact',
  'leaning',
  'broken',
  'flat',
  'leaningFront',
  'flatFront',
];
const gateStates = [
  'intact',
  'open',
  'leaning',
  'broken',
  'flat',
  'leaningFront',
  'flatFront',
];

// ---------------------------------------------------------- helpers

/// A thin box (one face a side, no cells: a picket, a bar) of [tile].
void _slim(
  ShapeKit k,
  double w,
  double h,
  double d,
  int c,
  double x,
  double y,
  double z, {
  String tile = 'np_boards',
  double turnY = 0,
  double turnZ = 0,
}) => k.parts.add(
  ShapePart(
    'body',
    boxMesh(w, h, d, split: 1),
    c,
    Matrix4.compose(
      Vector3(x, y, z),
      Quaternion.axisAngle(Vector3(0, 1, 0), turnY) *
          Quaternion.axisAngle(Vector3(0, 0, 1), turnZ),
      Vector3.all(1),
    ),
    half: Vector3(w / 2, h / 2, d / 2),
    tex: _tex(tile),
    map: const TexMap(0.4, 0.4),
  ),
);

/// A slab of outline [o] (its own x, y) from [z0] to [z1], placed by
/// [at] (a pointed picket, a rail's snapped end).
void _slab(
  ShapeKit k,
  List<AgP> o,
  double z0,
  double z1,
  int c, {
  String tile = 'np_boards',
  Matrix4? at,
}) => _geo(
  k,
  agPrism(o, z0, z1, rep: 0.4, back: true),
  at ?? Matrix4.identity(),
  c,
  tile,
);

/// The parts [build] makes, moved by [m] (rested on the ground, its
/// lowest point 2 mm over y = 0, with [rest]) and shown only in [states]
/// (null: in every state).
void _stated(
  ShapeKit k,
  Set<String>? states,
  void Function(ShapeKit) build, {
  Matrix4? m,
  bool rest = false,
}) {
  final t = ShapeKit();
  build(t);
  var mm = m ?? Matrix4.identity();
  if (rest) {
    var lo = double.infinity;
    for (final p in t.parts) {
      final x = mm.multiplied(p.transform);
      final pos = p.mesh.positions;
      for (var i = 0; i < pos.length; i += 3) {
        lo = math.min(
          lo,
          x.transform3(Vector3(pos[i], pos[i + 1], pos[i + 2])).y,
        );
      }
    }
    mm = Matrix4.translationValues(0, 0.002 - lo, 0).multiplied(mm);
  }
  for (final p in t.parts) {
    k.parts.add(
      ShapePart(
        p.group,
        p.mesh,
        p.colour,
        mm.multiplied(p.transform),
        half: p.half,
        tex: p.tex,
        map: p.map,
        inStates: states,
      ),
    );
  }
}

/// Turned [deg] degrees about +X through (0, [y], [z]).
Matrix4 _tipX(double deg, {double y = 0, double z = 0}) =>
    Matrix4.translationValues(0, y, z)
        .multiplied(Matrix4.rotationX(deg * math.pi / 180))
        .multiplied(Matrix4.translationValues(0, -y, -z));

/// Turned [deg] degrees about +Y through ([x], 0, [z]).
Matrix4 _turnY(double deg, double x, double z) =>
    Matrix4.translationValues(x, 0, z)
        .multiplied(Matrix4.rotationY(deg * math.pi / 180))
        .multiplied(Matrix4.translationValues(-x, 0, -z));

/// Turned [deg] degrees about +Z through ([x], [y], 0).
Matrix4 _turnZ(double deg, double x, double y) =>
    Matrix4.translationValues(x, y, 0)
        .multiplied(Matrix4.rotationZ(deg * math.pi / 180))
        .multiplied(Matrix4.translationValues(-x, -y, 0));

/// [n] spots evenly along [a]..[b] (each piece's middle).
List<double> _along(double a, double b, double piece) {
  final n = math.max(1, ((b - a) / piece).round());
  return [for (var i = 0; i < n; i++) a + (b - a) * (i + 0.5) / n];
}

/// The usual stages of a fence that breaks: dented at [lean], broken
/// through at [gap], smashed flat at [flat] (m/s).
List<BreakStage> _stages(
  double lean,
  double gap,
  double flat, {
  bool gate = false,
}) => [
  BreakStage('leaning', lean, ['intact', if (gate) 'open']),
  BreakStage('leaningFront', lean, ['intact']),
  BreakStage('broken', gap, [
    'intact',
    if (gate) 'open',
    'leaning',
    'leaningFront',
  ]),
  BreakStage('flat', flat, ['intact', if (gate) 'open', 'leaning', 'broken']),
  BreakStage('flatFront', flat, ['intact', 'leaningFront', 'broken']),
];

const _broken = ['broken'];

// ------------------------------------------------------ picket fence

const _fpBody = 0xFFF0ECE2, _fpPost = 0xFFE2DCCC;
const _pkPost = 0.09, _pkPostZ = -0.02, _pkPostH = 1.0;
const _pkRailH = 0.085, _pkRailZ0 = -0.051, _pkRailZ1 = -0.011;
const _pkRails = [0.24, 0.78];
const _pkW = 0.075, _pkZ0 = -0.009, _pkZ1 = 0.011;
const _pkBottom = 0.07, _pkTop = 0.98;

/// A house's picket fence's default panel (post middle to post middle).
const picketLength = 2.4;

void _picketPost(ShapeKit k, double x) {
  _slim(k, _pkPost, _pkPostH, _pkPost, _fpPost, x, _pkPostH / 2, _pkPostZ);
  _slim(k, 0.11, 0.03, 0.11, _fpPost, x, _pkPostH + 0.015, _pkPostZ);
}

/// The pickets' middles between posts [length] apart: evenly, about
/// 6 cm between them.
List<double> _picketXs(double length) {
  final span = length - _pkPost;
  final n = math.max(2, ((span - 0.06) / 0.135).round());
  final g = (span - n * _pkW) / (n + 1);
  return [
    for (var i = 0; i < n; i++) -span / 2 + g * (i + 1) + _pkW * (i + 0.5),
  ];
}

/// One picket at [x]: pointed, or snapped off at [snap] (its jagged
/// top's height).
void _picketBoard(ShapeKit k, double x, {double? snap}) {
  const w = _pkW / 2;
  _slab(
    k,
    snap != null
        ? [
            (-w, _pkBottom),
            (w, _pkBottom),
            (w, snap - 0.09),
            (0.012, snap),
            (-w, snap - 0.04),
          ]
        : const [
            (-w, _pkBottom),
            (w, _pkBottom),
            (w, _pkTop - 0.06),
            (0, _pkTop),
            (-w, _pkTop - 0.06),
          ],
    _pkZ0,
    _pkZ1,
    _fpBody,
    at: Matrix4.translationValues(x, 0, 0),
  );
}

/// A picket rail from [x0] to [x1] at [y] (its middle): snapped at its
/// right end ([jag] 1), its left (-1) or whole (0).
void _picketRail(ShapeKit k, double x0, double x1, double y, {int jag = 0}) {
  const h = _pkRailH / 2;
  if (jag == 0) {
    _box(
      k,
      x1 - x0,
      _pkRailH,
      _pkRailZ1 - _pkRailZ0,
      _fpBody,
      (x0 + x1) / 2,
      y,
      (_pkRailZ0 + _pkRailZ1) / 2,
      tile: 'np_boards',
    );
    return;
  }
  _slab(
    k,
    jag > 0
        ? [(x0, y - h), (x1, y - h), (x1 - 0.09, y + h), (x0, y + h)]
        : [(x0, y - h), (x1, y - h), (x1, y + h), (x0 + 0.09, y + h)],
    _pkRailZ0,
    _pkRailZ1,
    _fpBody,
  );
}

/// A picket fence's infill: its two rails and its pickets, whole, or
/// [broken] through: jagged stubs of rail on each post (the bottom
/// rail's longer, the top one's right stub hanging down), a whole picket
/// on each and two snapped off lower and lower towards the gap.
void _picketInfill(
  ShapeKit k,
  double length, {
  bool broken = false,
  bool dented = false,
}) {
  final xa = -length / 2 + _pkPost / 2 + 0.002;
  final xb = length / 2 - _pkPost / 2 - 0.002;
  final xs = _picketXs(length);
  for (final (i, y) in _pkRails.indexed) {
    if (broken) {
      final stub = _pkStubs[i];
      _picketRail(k, xa, xa + stub, y, jag: 1);
      final r = ShapeKit();
      _picketRail(r, xb - stub, xb, y, jag: -1);
      for (final p in r.parts) {
        // (Turned about its bottom corner at the post, so it hangs
        // clear of the post it is nailed to.)
        k.parts.add(i == 1 ? _moved(p, _turnZ(18, xb, y - _pkRailH / 2)) : p);
      }
    } else {
      _picketRail(k, xa, xb, y);
    }
  }
  final n = xs.length;
  // (Dented: two pickets knocked out a third of the way along, the one
  // beyond them hanging askew from its top nail, and one more near the
  // other end swung the other way; each hangs just in front of the rest.)
  final gone = dented ? {n ~/ 3, n ~/ 3 + 1} : const <int>{};
  final hang = dented ? {n ~/ 3 + 2: -24.0, n - 4: 17.0} : const {};
  for (var i = 0; i < n; i++) {
    final fromEnd = math.min(i, n - 1 - i);
    if (gone.contains(i)) continue;
    if (hang[i] case final double deg) {
      final t = ShapeKit();
      _picketBoard(t, xs[i]);
      final nail = _pkRails[1];
      for (final p in t.parts) {
        k.parts.add(
          _moved(
            p,
            Matrix4.translationValues(
              0,
              0,
              _pkHang,
            ).multiplied(_turnZ(deg, xs[i], nail)),
          ),
        );
      }
    } else if (!broken || fromEnd == 0) {
      _picketBoard(k, xs[i]);
    } else if (fromEnd <= 2) {
      // (Snapped: the left side's a little higher than the right's.)
      _picketBoard(
        k,
        xs[i],
        snap: (fromEnd == 1 ? 0.62 : 0.34) + (i < n / 2 ? 0.04 : 0),
      );
    }
  }
}

/// A loose section of picket fence (rails and pickets), as long.
const _pkSection = 0.6;

/// A loose section of picket fence, its middle at x = 0: its two rails
/// and four pickets.
void _picketSection(ShapeKit k) {
  const h = _pkSection / 2;
  for (final y in _pkRails) {
    _picketRail(k, -h, h, y);
  }
  for (var i = 0; i < 4; i++) {
    _picketBoard(k, -h + _pkSection * (i + 0.5) / 4);
  }
}

/// How far in front of the rest a picket hanging loose hangs.
const _pkHang = _pkZ1 - _pkZ0 + 0.004;

/// How long the stubs left on the posts of a broken picket fence are:
/// the bottom rail's, the top's.
const _pkStubs = [0.38, 0.2];

/// A picket fence panel [length] long, its posts at each end it has.
List<BreakPiece> _picketPanel(
  ShapeKit k,
  double length, {
  bool left = true,
  bool right = true,
}) {
  final pieces = <BreakPiece>[];
  for (final (on, x) in [(left, -length / 2), (right, length / 2)]) {
    if (!on) continue;
    _picketPost(k, x);
    pieces.add(BreakPiece('fcPicketPost', (x, 0, _pkPostZ), 4.2, part: 'post'));
  }
  void infill(ShapeKit t) => _picketInfill(t, length);
  _stated(k, {'intact'}, infill);
  void dented(ShapeKit t) => _picketInfill(t, length, dented: true);
  _stated(k, {'leaning'}, dented, m: _tipX(-22));
  _stated(k, {'leaningFront'}, dented, m: _tipX(22));
  _stated(k, {'broken'}, (t) => _picketInfill(t, length, broken: true));
  _stated(k, {'flat'}, infill, m: _tipX(-90), rest: true);
  _stated(k, {'flatFront'}, infill, m: _tipX(90), rest: true);
  // (Its chunks: the infill in sections of rail and pickets, the posts
  // above; together the whole panel. The middle ones fly when it is
  // broken through, the end ones are the stubs it keeps.)
  final xa = -length / 2 + _pkPost / 2 + 0.002;
  final xb = length / 2 - _pkPost / 2 - 0.002;
  final xs = _along(xa, xb, _pkSection);
  for (final (i, x) in xs.indexed) {
    final end = i == 0 || i == xs.length - 1;
    pieces.add(
      BreakPiece(
        'fcPicketSection',
        (x, 0, 0),
        5,
        goneIn: end ? const [] : _broken,
      ),
    );
  }
  return pieces;
}

// -------------------------------------------------------- farm fence

const _ffRail = 0xFFA08868, _ffPost = 0xFF7C6650;
const _fmPostW = 0.13, _fmPostH = 1.24;
const _ffRailH = 0.14, _ffRailZ0 = 0.067, _ffRailZ1 = 0.107;
const _ffRails = [0.38, 0.72, 1.06];

/// How long a broken farm fence's stubs are, each rail from the bottom:
/// on its left post, on its right.
const _ffStubs = [(0.55, 0.3), (0.42, 0.42), (0.3, 0.36)];

/// A farm's post-and-rail fence's default panel.
const farmLength = 2.8;

/// A farm fence post at [x]: square, its top cut sloping to the back.
void _farmPost(ShapeKit k, double x) {
  const h = _fmPostW / 2;
  _slab(
    k,
    const [(-h, 0), (h, 0), (h, _fmPostH), (-h, _fmPostH - 0.04)],
    -h,
    h,
    _ffPost,
    at: Matrix4.translationValues(
      x,
      0,
      0,
    ).multiplied(Matrix4.rotationY(math.pi / 2)),
  );
}

/// A farm rail from [x0] to [x1] at height [y] (its middle), [dz] off
/// its place in front of the posts: whole, or snapped at its right end
/// ([jag] 1) or its left (-1).
void _farmRail(
  ShapeKit k,
  double x0,
  double x1,
  double y, {
  int jag = 0,
  double dz = 0,
}) {
  const h = _ffRailH / 2;
  if (jag == 0) {
    _box(
      k,
      x1 - x0,
      _ffRailH,
      _ffRailZ1 - _ffRailZ0,
      _ffRail,
      (x0 + x1) / 2,
      y,
      (_ffRailZ0 + _ffRailZ1) / 2 + dz,
      tile: 'np_boards',
    );
    return;
  }
  _slab(
    k,
    jag > 0
        ? [(x0, y - h), (x1, y - h), (x1 - 0.13, y + h), (x0, y + h)]
        : [(x0, y - h), (x1, y - h), (x1, y + h), (x0 + 0.13, y + h)],
    _ffRailZ0 + dz,
    _ffRailZ1 + dz,
    _ffRail,
  );
}

/// A farm fence panel [length] long.
List<BreakPiece> _farmPanel(
  ShapeKit k,
  double length, {
  bool left = true,
  bool right = true,
}) {
  final pieces = <BreakPiece>[];
  for (final (on, x) in [(left, -length / 2), (right, length / 2)]) {
    if (!on) continue;
    _farmPost(k, x);
    pieces.add(BreakPiece('fcFarmPost', (x, 0, 0), 14, part: 'post'));
  }
  final xa = -length / 2 + 0.003, xb = length / 2 - 0.003;
  _stated(k, {'intact'}, (t) {
    for (final y in _ffRails) {
      _farmRail(t, xa, xb, y);
    }
  });
  // Dented ([s] 1: pushed back; -1: hit from behind): the bottom rail
  // whole, the middle one cracked and bent back in a V (pulled off the
  // posts a little), the top one dropped off its right end, hanging
  // from its left to the ground (in front of the rest, or behind the
  // posts).
  for (final s in const [1.0, -1.0]) {
    _stated(k, {s > 0 ? 'leaning' : 'leaningFront'}, (t) {
      _farmRail(t, xa, xb, _ffRails[0]);
      final y = _ffRails[1];
      final dz = s > 0 ? 0.012 : 0.0;
      final zc = (_ffRailZ0 + _ffRailZ1) / 2 + dz;
      final half = (xb - xa) / 2;
      final beta = math.atan(0.2 / half) * 180 / math.pi;
      final len = half / math.cos(beta * math.pi / 180) - 0.02;
      final r = ShapeKit();
      _farmRail(r, xa, xa + len, y, dz: dz);
      for (final p in r.parts) {
        t.parts.add(_moved(p, _turnY(beta * s, xa, zc)));
      }
      final r2 = ShapeKit();
      _farmRail(r2, xb - len, xb, y, dz: dz);
      for (final p in r2.parts) {
        t.parts.add(_moved(p, _turnY(-beta * s, xb, zc)));
      }
      final top = _ffRails[2];
      final phi =
          math.asin((top - _ffRailH / 2 - 0.01) / (xb - xa)) * 180 / math.pi;
      final hang = ShapeKit();
      _farmRail(hang, xa, xb, top, dz: s > 0 ? 0.058 : -0.177);
      for (final p in hang.parts) {
        t.parts.add(_moved(p, _turnZ(-phi, xa, top)));
      }
    });
  }
  // Broken through: a jagged stub of each rail on each post, uneven,
  // the middle one's right stub and the top one's left hanging down.
  _stated(k, {'broken'}, (t) {
    for (final (i, y) in _ffRails.indexed) {
      final (sl, sr) = _ffStubs[i];
      final l = ShapeKit();
      _farmRail(l, xa, xa + sl, y, jag: 1);
      for (final p in l.parts) {
        t.parts.add(i == 2 ? _moved(p, _turnZ(-9, xa, y)) : p);
      }
      final r = ShapeKit();
      _farmRail(r, xb - sr, xb, y, jag: -1);
      for (final p in r.parts) {
        t.parts.add(i == 1 ? _moved(p, _turnZ(14, xb, y)) : p);
      }
    }
  });
  // Smashed flat: the rails knocked off, lying on the ground behind the
  // posts (in front of them, hit from behind).
  for (final s in const [1.0, -1.0]) {
    _stated(k, {s > 0 ? 'flat' : 'flatFront'}, (t) {
      for (final (z, yaw) in const [(0.42, 3.0), (0.74, -2.0), (1.06, 2.0)]) {
        _box(
          t,
          xb - xa,
          _ffRailZ1 - _ffRailZ0,
          _ffRailH,
          _ffRail,
          0,
          0.022,
          -z * s,
          tile: 'np_boards',
          turnY: yaw * s * math.pi / 180,
        );
      }
    });
  }
  // (Its chunks: each rail in pieces, the posts above; together the
  // whole panel. The middle ones fly when it is broken through, the end
  // ones are the stubs it keeps.)
  for (final y in _ffRails) {
    final xs = _along(xa, xb, 1.0);
    for (final (i, x) in xs.indexed) {
      final end = i == 0 || i == xs.length - 1;
      pieces.add(
        BreakPiece(
          'fcFarmRail',
          (x, y - _ffRailH / 2, (_ffRailZ0 + _ffRailZ1) / 2),
          4.5,
          goneIn: end && xs.length > 1 ? const [] : _broken,
        ),
      );
    }
  }
  return pieces;
}

/// [p] moved by [m].
ShapePart _moved(ShapePart p, Matrix4 m) => ShapePart(
  p.group,
  p.mesh,
  p.colour,
  m.multiplied(p.transform),
  half: p.half,
  tex: p.tex,
  map: p.map,
  inStates: p.inStates,
);

// --------------------------------------------------- steel bar fence

const _fmBar = 0xFF2C2E34, _fmPost = 0xFF3A3C44, _fmTip = 0xFF4E5058;
const _fmMetal = 0xFF8E949C;
const _mbPost = 0.08, _mbPostZ = -0.02, _mbPostH = 1.55;
const _mbRail = 0.04, _mbRailZ = -0.022;
const _mbRails = [0.16, 1.30];
const _mbBar = 0.02, _mbBarZ = 0.01, _mbBarBottom = 0.06, _mbBarTop = 1.42;
const _mbStub = 0.25;

/// A steel bar fence's default panel.
const metalLength = 2.4;

void _metalPost(ShapeKit k, double x) {
  _slim(
    k,
    _mbPost,
    _mbPostH,
    _mbPost,
    _fmPost,
    x,
    _mbPostH / 2,
    _mbPostZ,
    tile: 'enamel',
  );
  _slim(
    k,
    0.1,
    0.025,
    0.1,
    _fmPost,
    x,
    _mbPostH + 0.0125,
    _mbPostZ,
    tile: 'enamel',
  );
}

/// One bar at ([x], [z] its front-to-back middle) with its spear tip.
void _metalBar(ShapeKit k, double x, double z) {
  _slim(
    k,
    _mbBar,
    _mbBarTop - _mbBarBottom,
    _mbBar,
    _fmBar,
    x,
    (_mbBarBottom + _mbBarTop) / 2,
    z,
    tile: 'enamel',
  );
  _lathe(
    k,
    const [(_mbBarTop, 0), (_mbBarTop, 0.0226), (_mbBarTop + 0.08, 0)],
    _fmTip,
    'enamel',
    seg: 4,
    a0: math.pi / 4,
    at: Matrix4.translationValues(x, 0, z),
  );
}

/// The bars' middles between [a] and [b] (about 10 cm apart).
List<double> _barXs(double a, double b) {
  final span = b - a;
  final n = math.max(1, ((span - 0.1) / 0.12).round());
  final g = (span - n * _mbBar) / (n + 1);
  return [for (var i = 0; i < n; i++) a + g * (i + 1) + _mbBar * (i + 0.5)];
}

/// A bar fence's infill between [a] and [b] (its rails' ends): its two
/// rails and its bars, bowed back [bow] metres in the middle (rails in
/// short straight lengths, the bars on them).
void _metalInfill(ShapeKit k, double a, double b, {double bow = 0}) {
  const segs = 10;
  final xs = [for (var i = 0; i <= segs; i++) a + (b - a) * i / segs];
  final zs = [for (final x in xs) -bow * math.sin(math.pi * (x - a) / (b - a))];
  double zAt(double x) {
    final f = ((x - a) / (b - a) * segs).clamp(0.0, segs - 1e-9);
    final i = f.floor();
    return zs[i] + (zs[i + 1] - zs[i]) * (f - i);
  }

  for (final y in _mbRails) {
    if (bow == 0) {
      _box(
        k,
        b - a,
        _mbRail,
        _mbRail,
        _fmBar,
        (a + b) / 2,
        y,
        _mbRailZ,
        tile: 'enamel',
      );
      continue;
    }
    for (var i = 0; i < segs; i++) {
      final dx = xs[i + 1] - xs[i], dz = zs[i + 1] - zs[i];
      _slim(
        k,
        math.sqrt(dx * dx + dz * dz) - 0.002,
        _mbRail,
        _mbRail,
        _fmBar,
        (xs[i] + xs[i + 1]) / 2,
        y,
        _mbRailZ + (zs[i] + zs[i + 1]) / 2,
        tile: 'enamel',
        turnY: -math.atan2(dz, dx),
      );
    }
  }
  for (final x in _barXs(a, b)) {
    _metalBar(k, x, _mbBarZ + zAt(x));
  }
}

/// A bar fence's broken-through infill between [a] and [b]: a stub of
/// each rail torn off at each post and bent back, two bars on each (the
/// inner one snapped off short).
void _metalStubs(ShapeKit k, double a, double b) {
  final xs = _barXs(a, b);
  for (final (left, x0, x1, bars) in [
    (true, a, a + _mbStub, [xs[0], xs[1]]),
    (false, b - _mbStub, b, [xs[xs.length - 1], xs[xs.length - 2]]),
  ]) {
    final t = ShapeKit();
    for (final y in _mbRails) {
      _slim(
        t,
        x1 - x0,
        _mbRail,
        _mbRail,
        _fmBar,
        (x0 + x1) / 2,
        y,
        _mbRailZ,
        tile: 'enamel',
      );
    }
    _metalBar(t, bars[0], _mbBarZ);
    // (Snapped off above the bottom rail, its end bent out.)
    _slim(
      t,
      _mbBar,
      0.62,
      _mbBar,
      _fmBar,
      bars[1],
      _mbBarBottom + 0.31,
      _mbBarZ,
      tile: 'enamel',
    );
    _slim(
      t,
      _mbBar,
      0.16,
      _mbBar,
      _fmBar,
      bars[1] + (left ? 0.034 : -0.034),
      _mbBarBottom + 0.62 + 0.074,
      _mbBarZ,
      tile: 'enamel',
      turnZ: (left ? -25 : 25) * math.pi / 180,
    );
    // (Bent back about its post end, round the rail's back edge so it
    // stays clear of the post.)
    final pivot = left ? a : b;
    for (final p in t.parts) {
      k.parts.add(
        _moved(p, _turnY(left ? 28 : -28, pivot, _mbRailZ - _mbRail / 2)),
      );
    }
  }
}

/// A steel bar fence panel [length] long.
List<BreakPiece> _metalPanel(
  ShapeKit k,
  double length, {
  bool left = true,
  bool right = true,
}) {
  final pieces = <BreakPiece>[];
  for (final (on, x) in [(left, -length / 2), (right, length / 2)]) {
    if (!on) continue;
    _metalPost(k, x);
    pieces.add(BreakPiece('fcMetalPost', (x, 0, _mbPostZ), 7, part: 'post'));
  }
  final a = -length / 2 + _mbPost / 2 + 0.002;
  final b = length / 2 - _mbPost / 2 - 0.002;
  _stated(k, {'intact'}, (t) => _metalInfill(t, a, b));
  _stated(
    k,
    {'leaning'},
    (t) => _metalInfill(t, a, b, bow: 0.22),
    m: _tipX(-6),
  );
  _stated(
    k,
    {'leaningFront'},
    (t) => _metalInfill(t, a, b, bow: -0.22),
    m: _tipX(6),
  );
  _stated(k, {'broken'}, (t) => _metalStubs(t, a, b));
  _stated(k, {'flat'}, (t) => _metalInfill(t, a, b), m: _tipX(-90), rest: true);
  _stated(
    k,
    {'flatFront'},
    (t) => _metalInfill(t, a, b),
    m: _tipX(90),
    rest: true,
  );
  // (Its chunks: the infill in sections, the posts above; together the
  // whole panel. The middle ones fly when it is broken through, the end
  // ones are the stubs it keeps.)
  final xs = _along(a, b, 0.6);
  for (final (i, x) in xs.indexed) {
    final end = i == 0 || i == xs.length - 1;
    pieces.add(
      BreakPiece(
        'fcMetalSection',
        (x, 0, 0),
        8,
        goneIn: end && xs.length > 1 ? const [] : _broken,
      ),
    );
  }
  return pieces;
}

// ---------------------------------------------------------- the gate

const _gtPost = 0.12, _gtPostH = 1.72, _gtGap = 0.045;

/// The double gate's opening, post middle to post middle (wide enough
/// for any car).
const gateLength = 3.2;

/// Each leaf's width.
const _gtLeaf = (gateLength - _gtPost - 2 * _gtGap - 0.02) / 2;

void _gatePost(ShapeKit k, double x) {
  _slim(
    k,
    _gtPost,
    _gtPostH,
    _gtPost,
    _fmPost,
    x,
    _gtPostH / 2,
    _mbPostZ,
    tile: 'enamel',
  );
  _slim(
    k,
    0.15,
    0.03,
    0.15,
    _fmPost,
    x,
    _gtPostH + 0.015,
    _mbPostZ,
    tile: 'enamel',
  );
  _lathe(
    k,
    const [(_gtPostH + 0.03, 0), (_gtPostH + 0.03, 0.07), (_gtPostH + 0.1, 0)],
    _fmTip,
    'enamel',
    seg: 4,
    a0: math.pi / 4,
    at: Matrix4.translationValues(x, 0, _mbPostZ),
  );
}

/// A gate leaf, its hinge side at x = 0 and the rest along +x (its
/// hinge line through z = [_gtHingeZ]): a frame of two stiles and two
/// rails, bars with spear tips, two hinges, a latch on its far stile.
void _gateLeaf(ShapeKit k, [double dir = 1]) {
  const w = _gtLeaf, z = _mbRailZ;
  for (final x in const [0.02, w - 0.02]) {
    _slim(k, 0.04, 1.38, 0.04, _fmBar, x * dir, 0.79, z, tile: 'enamel');
  }
  for (final y in const [0.14, 1.44]) {
    _box(
      k,
      w - 0.084,
      _mbRail,
      _mbRail,
      _fmBar,
      w / 2 * dir,
      y,
      z,
      tile: 'enamel',
    );
  }
  for (final x in _barXs(0.04, w - 0.04)) {
    _slim(
      k,
      _mbBar,
      1.40,
      _mbBar,
      _fmBar,
      x * dir,
      0.82,
      _mbBarZ,
      tile: 'enamel',
    );
    _lathe(
      k,
      const [(1.52, 0), (1.52, 0.0226), (1.60, 0)],
      _fmTip,
      'enamel',
      seg: 4,
      a0: math.pi / 4,
      at: Matrix4.translationValues(x * dir, 0, _mbBarZ),
    );
  }
  for (final y in const [0.3, 1.3]) {
    _slim(
      k,
      0.041,
      0.06,
      0.05,
      _fmMetal,
      -0.0225 * dir,
      y,
      z,
      tile: 'gunmetal',
    );
  }
  _slim(
    k,
    0.03,
    0.08,
    0.014,
    _fmMetal,
    (w - 0.02) * dir,
    0.95,
    0.008,
    tile: 'gunmetal',
  );
}

/// Where the gate's leaves hinge, front to back.
const _gtHingeZ = -0.011;

/// The double steel gate [length] (post middle to post middle; the
/// leaves are always as wide, the posts keep the rest).
List<BreakPiece> _gatePanel(
  ShapeKit k,
  double length, {
  void Function(ShapeKit, [double]) leafOf = _gateLeaf,
  void Function(ShapeKit, double) postOf = _gatePost,
  String leafPiece = 'fcGateLeaf',
  String postPiece = 'fcGatePost',
  double leafMass = 28,
  double postMass = 14,
  void Function(ShapeKit k, double hl, double hr)? broken,
}) {
  final pieces = <BreakPiece>[];
  for (final x in [-length / 2, length / 2]) {
    postOf(k, x);
    pieces.add(BreakPiece(postPiece, (x, 0, _mbPostZ), postMass, part: 'post'));
  }
  final hl = -length / 2 + _gtPost / 2 + _gtGap;
  final hr = length / 2 - _gtPost / 2 - _gtGap;
  // A leaf hinged at [hx], [dir] 1 along +x (the left one) or -1 (the
  // right), swung [deg] degrees back (to -z), sagging [sag].
  Matrix4 leaf(double hx, double dir, double deg, {double sag = 0}) =>
      Matrix4.translationValues(hx, 0, _gtHingeZ)
          .multiplied(Matrix4.rotationY(dir * deg * math.pi / 180))
          .multiplied(Matrix4.rotationZ(-dir * sag * math.pi / 180))
          .multiplied(Matrix4.translationValues(0, 0, -_gtHingeZ));
  void both(String state, double deg) {
    _stated(k, {state}, leafOf, m: leaf(hl, 1, deg));
    _stated(k, {state}, (t) => leafOf(t, -1), m: leaf(hr, -1, deg));
  }

  both('intact', 0);
  both('open', 90);
  both('leaning', 20);
  both('leaningFront', -20);
  // Broken through: the right leaf torn off, the left one hanging from
  // its hinges, swung right back and sagging (or as [broken] draws it).
  if (broken != null) {
    broken(k, hl, hr);
  } else {
    _stated(k, {'broken'}, leafOf, m: leaf(hl, 1, 70, sag: 3));
  }
  // (The right leaf's hinges torn off it, left on its post.)
  if (broken == null) {
    _stated(k, {'broken'}, (t) {
      for (final (y, h) in const [(0.3, 0.06), (1.27, 0.04)]) {
        _slim(
          t,
          0.026,
          h,
          0.05,
          _fmMetal,
          hr + _gtGap - 0.015,
          y,
          _mbRailZ,
          tile: 'gunmetal',
        );
      }
    });
  }
  // Smashed flat: both leaves lying on the ground behind (in front).
  for (final s in const [1.0, -1.0]) {
    for (final (hx, dir) in [(hl, 1.0), (hr, -1.0)]) {
      _stated(
        k,
        {s > 0 ? 'flat' : 'flatFront'},
        (t) => leafOf(t, dir),
        m: _tipX(-90 * s, z: _gtHingeZ).multiplied(leaf(hx, dir, 0)),
        rest: true,
      );
    }
  }
  // (The leaves: the right one flies when it is broken through.)
  pieces
    ..add(
      BreakPiece(
        leafPiece,
        (hl + _gtLeaf / 2, 0, _gtHingeZ),
        leafMass,
        part: 'leaf',
      ),
    )
    ..add(
      BreakPiece(
        leafPiece,
        (hr - _gtLeaf / 2, 0, _gtHingeZ),
        leafMass,
        // (The loose leaf is the left one: turned half round, its hinges
        // on the right.)
        yaw: 180,
        goneIn: _broken,
      ),
    );
  return pieces;
}

// -------------------------------------------------- chain-link fence

// A chain-link fence (step 10j5, step 3: closing off a road or an alley,
// a lot's fence): galvanised round posts, a top rail, the diamond mesh
// of thin wires crossing (each a strip with a face to each side, cut
// short of every crossing: nothing lies over anything), and its double
// gate of tube-framed mesh leaves.

const _clWire = 0xFFB4BAC0, _clPost = 0xFF9AA0A8;
const _clPostW = 0.07, _clPostH = 2.0, _clPostZ = -0.04;
const _clTop = 1.9, _clBottom = 0.05, _clRailY = 1.93;
const _clGap = 0.25, _clWireW = 0.014;

/// A chain-link fence's default panel.
const chainLength = 2.6;

/// A straight tube from [p] to [q] in short lengths (each its own
/// faces: they sort beside the mesh's short wires, not at a far middle).
void _clTube(ShapeKit k, Vector3 p, Vector3 q, double r) {
  final n = math.max(1, ((q - p).length / 0.2).ceil());
  _tube(
    k,
    [for (var i = 0; i <= n; i++) p + (q - p) * (i / n)],
    r,
    _clPost,
    'silver_chrome',
  );
}

void _chainPost(ShapeKit k, double x) {
  _lathe(
    k,
    const [
      (0, 0),
      (0, _clPostW / 2),
      (_clPostH, _clPostW / 2),
      (_clPostH, 0.045),
      (_clPostH + 0.04, 0.045),
      (_clPostH + 0.06, 0),
    ],
    _clPost,
    'silver_chrome',
    seg: 6,
    at: Matrix4.translationValues(x, 0, _clPostZ),
  );
}

/// One wire face-strip from ([x0], [y0]) to ([x1], [y1]) at depth [z]
/// into [g], a face to the front and one to the back (2 mm either side).
void _clWirePair(
  AgGeo g,
  double x0,
  double y0,
  double x1,
  double y1,
  double z,
) {
  final dx = x1 - x0, dy = y1 - y0;
  final l = math.sqrt(dx * dx + dy * dy);
  if (l < 0.01) return;
  final px = -dy / l * _clWireW / 2, py = dx / l * _clWireW / 2;
  for (final (zz, out) in [
    (z + 0.002, Vector3(0, 0, 1)),
    (z - 0.002, Vector3(0, 0, -1)),
  ]) {
    g.quad(
      Vector3(x0 + px, y0 + py, zz),
      Vector3(x0 - px, y0 - py, zz),
      Vector3(x1 - px, y1 - py, zz),
      Vector3(x1 + px, y1 + py, zz),
      (0, 0),
      (0, 0.1),
      (l, 0.1),
      (l, 0),
      out,
    );
  }
}

/// The mesh between [a] and [b] from [y0] to [y1], at depth [z]: wires
/// at 45 degrees each way, [_clGap] apart, clipped to the rectangle.
void _chainMesh(
  ShapeKit k,
  double a,
  double b,
  double y0,
  double y1, {
  double z = 0,
}) {
  final w = b - a, h = y1 - y0;
  final g = AgGeo();
  // (Each way's lines x = cc + dir·y, across the whole rectangle.)
  final ccs = {
    for (final dir in const [1.0, -1.0])
      dir: [
        for (var c = -h - _clGap / 2; c < w + h; c += _clGap)
          dir > 0 ? c : c - h,
      ],
  };
  for (final dir in const [1.0, -1.0]) {
    for (final cc in ccs[dir]!) {
      final pts = <(double, double)>[];
      void add(double x, double y) {
        if (x >= -1e-9 && x <= w + 1e-9 && y >= -1e-9 && y <= h + 1e-9) {
          pts.add((x, y));
        }
      }

      // (x = cc + dir·y meets the edges.)
      add(cc, 0);
      add(cc + dir * h, h);
      add(0, (0 - cc) / dir);
      add(w, (w - cc) / dir);
      if (pts.length < 2) continue;
      pts.sort((p, q) => p.$2.compareTo(q.$2));
      final (x0, yy0) = pts.first;
      final (x1, yy1) = pts.last;
      // (One layer: cut where it crosses the other way's wires, each
      // piece stopping just short of the crossing, so no two wires lie
      // over each other anywhere and every piece is short.)
      const t = 0.009;
      // (Where the other way's line x = o - dir·y meets this one.)
      final cuts = <double>[
        yy0,
        ...[
          for (final o in ccs[-dir]!)
            if ((o - cc) / (2 * dir) case final y
                when y > yy0 + 1e-6 && y < yy1 - 1e-6)
              y,
        ]..sort(),
        yy1,
      ];
      for (var i = 0; i + 1 < cuts.length; i++) {
        // (Its ends at the edge too: two wires can meet there.)
        final ya = cuts[i] + t;
        final yb = cuts[i + 1] - t;
        if (yb - ya < 0.01) continue;
        final xa = x0 + (x1 - x0) * (ya - yy0) / (yy1 - yy0);
        final xb = x0 + (x1 - x0) * (yb - yy0) / (yy1 - yy0);
        _clWirePair(g, a + xa, y0 + ya, a + xb, y0 + yb, z);
      }
    }
  }
  k.mesh(g.build(Matrix4.identity()), _clWire);
}

/// A chain-link infill between [a] and [b] (the rail's ends): its top
/// rail and the mesh under it, bowed back [bow] (the mesh in straight
/// lengths) when dented.
void _chainInfill(ShapeKit k, double a, double b, {double bow = 0}) {
  final rail = ShapeKit();
  _clTube(
    rail,
    Vector3(a, _clRailY, _clPostZ),
    Vector3(b, _clRailY, _clPostZ),
    0.02,
  );
  k.parts.addAll(rail.parts);
  if (bow == 0) {
    _chainMesh(k, a, b, _clBottom, _clTop);
    return;
  }
  // (Dented: the mesh pushed back in the middle, in three lengths.)
  const n = 3;
  for (var i = 0; i < n; i++) {
    final x0 = a + (b - a) * i / n, x1 = a + (b - a) * (i + 1) / n;
    final z = -bow * math.sin(math.pi * (i + 0.5) / n);
    _stated(
      k,
      null,
      (t) =>
          _chainMesh(t, x0 + 0.004, x1 - 0.004, _clBottom, _clTop - 0.1, z: z),
    );
  }
}

/// A chain-link infill broken through: the mesh torn from the middle,
/// a flap of it left hanging off each post, the top rail snapped.
void _chainStubs(ShapeKit k, double a, double b) {
  for (final (x0, x1, pivot, deg) in [
    (a, a + 0.45, a, 22.0),
    (b - 0.45, b, b, -22.0),
  ]) {
    _stated(k, null, (t) {
      _chainMesh(t, x0 + 0.004, x1 - 0.004, 0.4, _clTop);
      _clTube(
        t,
        Vector3(x0, _clRailY, _clPostZ),
        Vector3(x1, _clRailY, _clPostZ),
        0.02,
      );
    }, m: _turnY(deg, pivot, _clPostZ - 0.03));
  }
}

/// A chain-link fence panel [length] long.
List<BreakPiece> _chainPanel(
  ShapeKit k,
  double length, {
  bool left = true,
  bool right = true,
}) {
  final pieces = <BreakPiece>[];
  for (final (on, x) in [(left, -length / 2), (right, length / 2)]) {
    if (!on) continue;
    _chainPost(k, x);
    pieces.add(BreakPiece('fcChainPost', (x, 0, _clPostZ), 6, part: 'post'));
  }
  final a = -length / 2 + _clPostW / 2 + 0.004;
  final b = length / 2 - _clPostW / 2 - 0.004;
  _stated(k, {'intact'}, (t) => _chainInfill(t, a, b));
  _stated(k, {'leaning'}, (t) => _chainInfill(t, a, b, bow: 0.3));
  _stated(k, {'leaningFront'}, (t) => _chainInfill(t, a, b, bow: -0.3));
  _stated(k, {'broken'}, (t) => _chainStubs(t, a, b));
  _stated(k, {'flat'}, (t) => _chainInfill(t, a, b), m: _tipX(-90), rest: true);
  _stated(
    k,
    {'flatFront'},
    (t) => _chainInfill(t, a, b),
    m: _tipX(90),
    rest: true,
  );
  final xs = _along(a, b, 0.6);
  for (final (i, x) in xs.indexed) {
    final end = i == 0 || i == xs.length - 1;
    pieces.add(
      BreakPiece(
        'fcChainSection',
        (x, 0, 0),
        3,
        goneIn: end && xs.length > 1 ? const [] : _broken,
      ),
    );
  }
  return pieces;
}

/// A chain-link gate leaf (hinge side at x = 0, along +x [dir]): a tube
/// frame round the mesh, a latch.
void _chainLeaf(ShapeKit k, [double dir = 1, bool ripped = false]) {
  const w = _gtLeaf, z = _mbRailZ;
  final x1 = (w - 0.02) * dir, x0 = 0.02 * dir;
  final lo = math.min(x0, x1), hi = math.max(x0, x1);
  _clTube(k, Vector3(x0, 0.1, z), Vector3(x0, 1.86, z), 0.018);
  _clTube(k, Vector3(x1, 0.1, z), Vector3(x1, 1.86, z), 0.018);
  for (final y in const [0.12, 1.84]) {
    _clTube(k, Vector3(lo + 0.022, y, z), Vector3(hi - 0.022, y, z), 0.016);
  }
  if (!ripped) {
    _chainMesh(k, lo + 0.03, hi - 0.03, 0.16, 1.8, z: z + 0.03);
  } else {
    // (Ripped through: a hole torn across its middle, a flap of the
    // mesh left hanging from the top half, bent back.)
    _chainMesh(k, lo + 0.03, hi - 0.03, 0.16, 0.62, z: z + 0.03);
    _chainMesh(k, lo + 0.03, hi - 0.03, 1.3, 1.8, z: z + 0.03);
    _stated(
      k,
      null,
      (t) => _chainMesh(
        t,
        lo + 0.03 + (hi - lo) * 0.3,
        hi - 0.03,
        0.86,
        1.27,
        z: z + 0.03,
      ),
      m: _tipX(35, y: 1.28, z: z + 0.03),
    );
  }
  _slim(
    k,
    0.03,
    0.08,
    0.014,
    _fmMetal,
    (w - 0.02) * dir,
    0.95,
    z + 0.03,
    tile: 'gunmetal',
  );
}

/// A chain-link double gate.
List<BreakPiece> _chainGatePanel(ShapeKit k, double length) => _gatePanel(
  k,
  length,
  leafOf: _chainLeaf,
  postOf: (t, x) {
    _chainPost(t, x);
    // (A taller gate post: a second cap up top.)
  },
  leafPiece: 'fcChainLeaf',
  postPiece: 'fcChainPost',
  leafMass: 14,
  postMass: 6,
  // Broken: the right leaf torn off its hinges (it flies: a chunk), the
  // left one folded back down off its bottom hinge, its mesh ripped.
  broken: (t, hl, hr) => _stated(
    t,
    {'broken'},
    (u) => _chainLeaf(u, 1, true),
    m: Matrix4.translationValues(hl, 0, 0).multiplied(_tipX(-72, y: 0.1)),
  ),
);

/// A loose chain-link gate leaf (its middle at x = 0).
void _chainLeafPiece(ShapeKit k) => _stated(
  k,
  null,
  _chainLeaf,
  m: Matrix4.translationValues(-_gtLeaf / 2, 0, -_gtHingeZ),
);

// ------------------------------------------------------------ pieces

/// A loose gate leaf (on its own, its middle at x = 0).
void _gateLeafPiece(ShapeKit k) => _stated(
  k,
  null,
  _gateLeaf,
  m: Matrix4.translationValues(-_gtLeaf / 2, 0, -_gtHingeZ),
);

/// A loose section of bar fence, 0.6 m: its rails and five bars.
void _metalSection(ShapeKit k) => _metalInfill(k, -0.3, 0.3);

// ---------------------------------------------------------- registry

/// The panel's shape and its break data, [length] long, with or without
/// its posts ([left], [right]).
typedef _Panel = List<BreakPiece> Function(
  ShapeKit k,
  double length,
  bool l,
  bool r,
);

final _panels = <String, (_Panel, List<BreakStage>, double)>{
  'fcPicket': (
    (k, l, a, b) => _picketPanel(k, l, left: a, right: b),
    _stages(2.5, 5, 9),
    picketLength,
  ),
  'fcFarm': (
    (k, l, a, b) => _farmPanel(k, l, left: a, right: b),
    _stages(3, 6, 11),
    farmLength,
  ),
  'fcMetal': (
    (k, l, a, b) => _metalPanel(k, l, left: a, right: b),
    _stages(4, 9, 15),
    metalLength,
  ),
  'fcMetalGate': (
    (k, l, a, b) => _gatePanel(k, l),
    _stages(4, 10, 16, gate: true),
    gateLength,
  ),
  'fcChain': (
    (k, l, a, b) => _chainPanel(k, l, left: a, right: b),
    _stages(3, 7, 12),
    chainLength,
  ),
  'fcChainGate': (
    (k, l, a, b) => _chainGatePanel(k, l),
    _stages(3, 8, 13, gate: true),
    gateLength,
  ),
};

/// The gate panels' ids.
const fenceGates = {'fcMetalGate', 'fcChainGate'};

/// Whether [id] is a fence panel (or the gate): fences.dart's runs.
bool isFencePanel(String id) => _panels.containsKey(id);

/// A fence panel's default length (post middle to post middle).
double fenceDefaultLength(String id) => _panels[id]!.$3;

/// The fence panel (or gate) [id] built [length] long (post middle to
/// post middle), with its left and right posts or not (a run's panels
/// share theirs: each has its left one, the run's last its right one
/// too; a gate always has both), and its break data for that length.
/// Its id, name and colourways are the catalogue's.
RoomObjectType fencePanelType(
  String id,
  double length, {
  bool left = true,
  bool right = true,
}) {
  final (build, stages, _) = _panels[id]!;
  final base = _fenceBase[id]!;
  final pieces = [
    for (final p in build(ShapeKit(), length, left, right))
      p.withCentre(_pieceCentre(p)),
  ];
  var mass = 0.0;
  for (final p in pieces) {
    if (p.part == null || p.part == 'leaf') mass += p.mass;
  }
  return RoomObjectType(
    id,
    base.$1,
    'Fence',
    math.max(1, ((length + base.$3) / RoomDesign.cell - 1e-6).ceil()),
    1,
    base.$2,
    (k) => build(k, length, left, right),
    tags: RoomTags(
      stateList: fenceGates.contains(id) ? gateStates : fenceStates,
      breaks: BreakTag(
        'smashes',
        speed: stages.first.speed,
        stages: stages,
        pieces: pieces,
        mass: (mass * 10).round() / 10,
      ),
    ),
  );
}

/// Each panel's name, height and its posts' width.
const _fenceBase = <String, (String, double, double)>{
  'fcPicket': ('Picket fence', _pkPostH + 0.03, _pkPost),
  'fcFarm': ('Farm fence', _fmPostH, _fmPostW),
  'fcMetal': ('Steel bar fence', _mbPostH + 0.025, _mbPost),
  'fcMetalGate': ('Steel double gate', _gtPostH + 0.1, _gtPost),
  'fcChain': ('Chain-link fence', _clPostH + 0.06, _clPostW),
  'fcChainGate': ('Chain-link double gate', _clPostH + 0.06, _clPostW),
};

/// The loose pieces (chunks) a fence breaks into: (name, width in cells,
/// height, shape). Each is shaped where it sits on its panel at x = 0
/// (a post's foot, a section's or rail's middle).
final _pieceDefs = <String, (String, int, double, void Function(ShapeKit))>{
  'fcPicketSection': (
    'Picket fence section (loose)',
    2,
    _pkTop,
    _picketSection,
  ),
  'fcPicketPost': (
    'Picket fence post',
    1,
    _pkPostH + 0.03,
    (k) {
      _slim(k, _pkPost, _pkPostH, _pkPost, _fpPost, 0, _pkPostH / 2, 0);
      _slim(k, 0.11, 0.03, 0.11, _fpPost, 0, _pkPostH + 0.015, 0);
    },
  ),
  'fcFarmRail': (
    'Farm rail (loose)',
    2,
    _ffRailH,
    (k) {
      const h = _ffRailH / 2, t = (_ffRailZ1 - _ffRailZ0) / 2;
      _slab(
        k,
        const [(-0.5, 0), (0.5, 0), (0.43, 2 * h), (-0.5, 2 * h)],
        -t,
        t,
        _ffRail,
      );
    },
  ),
  'fcFarmPost': ('Farm fence post', 1, _fmPostH, (k) => _farmPost(k, 0)),
  'fcMetalSection': (
    'Bar fence section (loose)',
    2,
    _mbBarTop + 0.08,
    _metalSection,
  ),
  'fcMetalPost': (
    'Bar fence post',
    1,
    _mbPostH + 0.025,
    (k) => _stated(
      k,
      null,
      (t) => _metalPost(t, 0),
      m: Matrix4.translationValues(0, 0, -_mbPostZ),
    ),
  ),
  'fcGateLeaf': ('Gate leaf (loose)', 3, 1.6, _gateLeafPiece),
  'fcChainSection': (
    'Chain-link section (loose)',
    2,
    _clRailY + 0.02,
    (k) => _chainInfill(k, -0.3, 0.3),
  ),
  'fcChainPost': (
    'Chain-link post',
    1,
    _clPostH + 0.06,
    (k) => _stated(
      k,
      null,
      (t) => _chainPost(t, 0),
      m: Matrix4.translationValues(0, 0, -_clPostZ),
    ),
  ),
  'fcChainLeaf': ('Chain-link gate leaf (loose)', 3, 1.9, _chainLeafPiece),
  'fcGatePost': (
    'Gate post',
    1,
    _gtPostH + 0.1,
    (k) => _stated(
      k,
      null,
      (t) => _gatePost(t, 0),
      m: Matrix4.translationValues(0, 0, -_mbPostZ),
    ),
  ),
};

final _centres = <String, (double, double, double)>{};

/// Where [p]'s middle is on its panel: the middle of its shape's bounds,
/// turned by its yaw and moved to where it sits (a game's centre of
/// mass for it).
(double, double, double) _pieceCentre(BreakPiece p) {
  final c = _centres[p.object] ??= () {
    final k = ShapeKit();
    _pieceDefs[p.object]!.$4(k);
    final lo = Vector3.all(1e9), hi = Vector3.all(-1e9);
    for (final part in k.parts) {
      final ps = part.mesh.positions;
      for (var i = 0; i + 2 < ps.length; i += 3) {
        final v = part.transform.transform3(
          Vector3(ps[i], ps[i + 1], ps[i + 2]),
        );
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
  }();
  final a = p.yaw * math.pi / 180;
  final cs = math.cos(a), sn = math.sin(a);
  return (
    p.at.$1 + c.$1 * cs + c.$3 * sn,
    p.at.$2 + c.$2,
    p.at.$3 - c.$1 * sn + c.$3 * cs,
  );
}

/// The fences and their loose pieces (see the top of fence_props.dart).
final fenceObjects = <RoomObjectType>[
  for (final id in _panels.keys) fencePanelType(id, _panels[id]!.$3),
  for (final MapEntry(key: id, value: (label, w, h, shape))
      in _pieceDefs.entries)
    RoomObjectType(
      id,
      label,
      'Fence',
      w,
      1,
      h,
      shape,
      // (Knocked about whole: it is what flew off a fence.)
      tags: const RoomTags(breaks: BreakTag('knocks', speed: 1)),
    ),
];

const _fenceCols = <String, _Cols>{
  'fcPicket': _Cols(body: _fpBody, trim: _fpPost),
  'fcPicketSection': _Cols(body: _fpBody),
  'fcPicketPost': _Cols(body: _fpPost),
  'fcFarm': _Cols(body: _ffRail, trim: _ffPost),
  'fcFarmRail': _Cols(body: _ffRail),
  'fcFarmPost': _Cols(body: _ffPost),
  'fcMetal': _Cols(body: _fmBar, trim: _fmPost, accent: _fmTip),
  'fcMetalSection': _Cols(body: _fmBar, accent: _fmTip),
  'fcMetalPost': _Cols(body: _fmPost),
  'fcMetalGate': _Cols(
    body: _fmBar,
    trim: _fmPost,
    accent: _fmTip,
    metal: _fmMetal,
  ),
  'fcGateLeaf': _Cols(body: _fmBar, accent: _fmTip, metal: _fmMetal),
  'fcGatePost': _Cols(body: _fmPost, accent: _fmTip),
  'fcChain': _Cols(body: _clWire, trim: _clPost),
  'fcChainGate': _Cols(body: _clWire, trim: _clPost, metal: _fmMetal),
  'fcChainSection': _Cols(body: _clWire, trim: _clPost),
  'fcChainLeaf': _Cols(body: _clWire, trim: _clPost, metal: _fmMetal),
  'fcChainPost': _Cols(body: _clPost),
};

// -------------------------------------------------------- colourways

final _picketWays = [
  _way('mint', 'Mint pickets, white posts', body: 0xFF9EE6C8, trim: 0xFFF4F0E6),
  _way(
    'bubblegum',
    'Bubblegum pickets, white posts',
    body: 0xFFF2A0C0,
    trim: 0xFFF4F0E6,
  ),
  _way(
    'skyNavy',
    'Sky blue pickets, navy posts',
    body: 0xFF8CC4F0,
    trim: 0xFF2E3A66,
  ),
  _way('bare', 'Bare pine', body: 0xFFC8A878, trim: 0xFFA8865A, muted: true),
];

final _farmWays = [
  _way('white', 'Painted white', body: 0xFFF0ECE2, trim: 0xFFE2DCCC),
  _way('barnRed', 'Barn red, white posts', body: 0xFFA8382E, trim: 0xFFF0ECE2),
  _way('black', 'Black stain', body: 0xFF3A3432, trim: 0xFF2A2624),
  _way(
    'silvered',
    'Silvered old wood',
    body: 0xFFA8A49C,
    trim: 0xFF8A8680,
    muted: true,
  ),
];

final _metalWays = [
  _way(
    'racing',
    'Racing green, gold tips',
    body: 0xFF2E5A3E,
    trim: 0xFF24483A,
    accent: 0xFFD9A23A,
    metal: 0xFFD9A23A,
  ),
  _way(
    'teal',
    'Teal, white tips',
    body: 0xFF2E8C8A,
    trim: 0xFF246E6C,
    accent: 0xFFF0ECE2,
    metal: 0xFFC8CCD2,
  ),
  _way(
    'white',
    'White, silver tips',
    body: 0xFFF0ECE2,
    trim: 0xFFE2DCCC,
    accent: 0xFFB4BAC2,
    metal: 0xFF8E949C,
  ),
  _way(
    'galvanised',
    'Galvanised',
    body: 0xFFA8ACB0,
    trim: 0xFF989CA2,
    accent: 0xFFB8BCC0,
    metal: 0xFF8E949C,
    muted: true,
  ),
];

final _chainWays = [
  // (Galvanised is its own look, "As made".)
  _way(
    'blue',
    'Blue coated',
    body: 0xFF3A62A8,
    trim: 0xFF2A4A86,
    metal: 0xFF8E949C,
  ),
  _way(
    'green',
    'Green coated',
    body: 0xFF3E8A4E,
    trim: 0xFF2E6A3C,
    metal: 0xFF8E949C,
  ),
  _way(
    'black',
    'Black coated',
    body: 0xFF2A2C30,
    trim: 0xFF222428,
    metal: 0xFF8E949C,
  ),
  _way(
    'rusty',
    'Rusted',
    body: 0xFF8A5A3E,
    trim: 0xFF7A5038,
    metal: 0xFF6A6058,
    muted: true,
  ),
];

/// [ways] for a piece whose own body is the fence's [slot] (a post: the
/// fence's trim), the rest as they are: the same ids, so a piece is
/// painted in its fence's colourway.
List<RoomColourway> _asPiece(List<RoomColourway> ways, String slot) => [
  for (final w in ways)
    RoomColourway(
      w.id,
      w.label,
      colours: {...w.colours, 'body': w.colours[slot]!},
      muted: w.muted,
    ),
];

final _fenceWays = <String, List<RoomColourway>>{
  'fcPicket': _picketWays,
  'fcPicketSection': _picketWays,
  'fcPicketPost': _asPiece(_picketWays, 'trim'),
  'fcFarm': _farmWays,
  'fcFarmRail': _farmWays,
  'fcFarmPost': _asPiece(_farmWays, 'trim'),
  'fcMetal': _metalWays,
  'fcMetalSection': _metalWays,
  'fcMetalPost': _asPiece(_metalWays, 'trim'),
  'fcMetalGate': _metalWays,
  'fcGateLeaf': _metalWays,
  'fcGatePost': _asPiece(_metalWays, 'trim'),
  'fcChain': _chainWays,
  'fcChainGate': _chainWays,
  'fcChainSection': _chainWays,
  'fcChainLeaf': _chainWays,
  'fcChainPost': _asPiece(_chainWays, 'trim'),
};
