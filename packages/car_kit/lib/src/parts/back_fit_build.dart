/// What fills the back, built: plain models from the room behind the
/// front seats ([cabinBack]) or the bed ([bedBack]), so one builder
/// serves every body that takes them. Everything stands inside the room:
/// clear of the walls, the glass, the roof (lower under a sloping back),
/// the back doors, the tailgate and the seats leant back.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import '../geometry.dart';
import '../model.dart';
import '../mounts.dart';
import '../paint/cabin_page.dart';
import 'back_fit.dart';
import 'back_props.dart';
import 'interior.dart';
import 'shop_box.dart';
import 'work_load_build.dart';

/// What [buildBack] makes: the pieces, where they are (null: nowhere)
/// and the box round them (car space, as the body has it).
class BackBuild {
  const BackBuild(
    this.pieces,
    this.place,
    this.box, {
    this.overEngineLid = false,
    this.roomItems = const [],
    this.roomTriangles = 0,
    this.movers = const [],
  });
  final List<CarPiece> pieces;

  /// What of it opens (the shop box's hatch).
  final List<CarMover> movers;
  final BackPlace? place;
  final List<double>? box;

  /// The Room Creator's things in it (their ids, each once).
  final List<String> roomItems;

  /// The triangles those things draw.
  final int roomTriangles;

  /// It lies over a lid in the bed's floor (the engine's, under it).
  final bool overEngineLid;

  static const empty = BackBuild([], null, null);
}

/// The fill [f] in a body with the mounts [m] and the interior [s] (in
/// a cabin with a cargo floor it stands on that).
BackBuild buildBack(BackFit f, CarMounts m, InteriorSpec s) {
  if (f == BackFit.none || fitBack(f, m) != null) return BackBuild.empty;
  final bed = bedBack(m);
  // (A box back: on the belt of a body with no bed.)
  if (f == BackFit.shopBox && bed == null) {
    final (pieces, movers) = buildShopBox(m);
    if (pieces.isEmpty) return BackBuild.empty;
    return BackBuild(pieces, BackPlace.belt, _bounds(pieces), movers: movers);
  }
  final room = bed ?? cabinBack(m.cabin);
  if (room == null) return BackBuild.empty;
  var floor = room.floor;
  if (bed == null &&
      rearRow(m.cabin).isNotEmpty &&
      s.rear == RearCabin.cargoFloor) {
    // (The cargo floor's board and its runners.)
    floor = math.max(floor, m.cabin.floorY + 0.07 + 0.016);
  }
  final b = _Back(room, floor);
  var movers = const <CarMover>[];
  switch (f) {
    case BackFit.none:
      break;
    case BackFit.lined:
      b.lining(Fitted(BackAtlas.carpet, density: 40), sides: true);
    case BackFit.camper:
      b.camper();
    case BackFit.tools:
      room.bed ? b.bedTools() : b.tools();
    case BackFit.bikes:
      b.bikes();
    case BackFit.skatePile:
      b.skatePile();
    case BackFit.lounge:
      b.lounge();
    case BackFit.parts:
      b.carParts();
    case BackFit.atv:
      b.atv();
    case BackFit.lumber:
      b.lumber();
    case BackFit.crates:
      b.crates();
    case BackFit.hay:
      b.hay();
    case BackFit.sacks:
      b.sacks();
    case BackFit.firewood:
      b.firewood();
    case BackFit.trash:
      b.trash();
    case BackFit.computers:
      b.computers();
    case BackFit.tinyRoom:
      b.tinyRoom();
    case BackFit.bottleCrates:
      b.bottleCrates();
    case BackFit.bar:
      b.bar();
    case BackFit.showVan:
      b.showVan();
    case BackFit.campKit:
      b.campKit();
    case BackFit.soundWall:
      b.soundWall();
    case BackFit.tarp:
      b.tarp();
    case BackFit.canopy:
      b.canopy();
    case BackFit.paper:
    case BackFit.shopBox:
      // (A box of its own: parts/shop_box.dart.)
      break;
  }
  var pieces = b.finish();
  if (f == BackFit.shopBox) (pieces, movers) = buildShopBox(m);
  // (Its own pictures: parts/work_load_build.dart.)
  if (f == BackFit.paper) pieces = buildPaperLoad(room, floor);
  if (pieces.isEmpty) return BackBuild.empty;
  return BackBuild(
    pieces,
    room.bed ? BackPlace.bed : BackPlace.cabin,
    _bounds(pieces),
    overEngineLid: room.bed && room.lid != null,
    roomItems: b.props.ids.toList()..sort(),
    roomTriangles: b.props.triangles,
    movers: movers,
  );
}

/// The box round [pieces]: its least x, y, z, then its most.
List<double> _bounds(List<CarPiece> pieces) {
  final lo = [double.infinity, double.infinity, double.infinity];
  final hi = [-double.infinity, -double.infinity, -double.infinity];
  for (final p in pieces) {
    final v = p.mesh.positions;
    for (var i = 0; i < v.length; i++) {
      final k = i % 3;
      lo[k] = math.min(lo[k], v[i] + p.position[k]);
      hi[k] = math.max(hi[k], v[i] + p.position[k]);
    }
  }
  return [...lo, ...hi];
}

const _dark = Fitted(CabinAtlas.dark), _chrome = Fitted(CabinAtlas.chrome);
final _up = Vector3(0, 1, 0);

/// The way a strap running [d] (across the car, down a side) faces: out
/// to the side [k], its width along the car.
Vector3 _out(Vector3 d, double k) {
  final n = d.cross(Vector3(1, 0, 0)).normalized();
  return n.z * k < 0 ? -n : n;
}

class _Back {
  _Back(this.r, this.floor);
  final BackRoom r;

  /// What everything stands on.
  final double floor;

  final _facets = <String, Facets>{};
  final _lamps = <String>{};

  Facets f(String name, {bool lamp = false}) {
    if (lamp) _lamps.add(name);
    return _facets[name] ??= Facets(page: cabinTexels.toDouble());
  }

  /// Room Creator objects set in it.
  final props = BackProps();

  List<CarPiece> finish() => [
    for (final e in _facets.entries)
      if (!e.value.isEmpty) CarPiece(e.key, e.value.build(), cabin: true),
    ...props.pieces(),
  ];

  /// The floor's top once lined (or the floor: nothing laid).
  double base = 0;

  double _least(double x0, double x1) {
    var t = double.infinity;
    for (var i = 0; i <= 6; i++) {
      t = math.min(t, r.top(x0 + (x1 - x0) * i / 6));
    }
    return t;
  }

  /// A box from (x0, y0, z0) to (x1, y1, z1).
  void box(
    String name,
    double x0,
    double y0,
    double z0,
    double x1,
    double y1,
    double z1,
    Cover cover, {
    Map<String, Cover> covers = const {},
    Set<String> skip = const {},
    bool lamp = false,
  }) => f(name, lamp: lamp).box(
    Vector3(x0, y0, z0),
    Vector3(x1, y1, z1),
    cover,
    covers: covers,
    skip: skip,
    lamp: lamp,
  );

  /// A prism of [sides] round the line [a] to [b], [rad] out ([squash]:
  /// how much flatter it is along [up]), its ends [cap] (null: as
  /// [cover]; a cap's cover is laid on it whole).
  void rod(
    String name,
    Vector3 a,
    Vector3 b,
    double rad,
    Cover cover, {
    int sides = 6,
    Tex? cap,
    Vector3? up,
    double squash = 1,
    double turn = 0,
    String open = '',
  }) {
    final d = (b - a).normalized();
    var u = up ?? (d.cross(_up).length < 0.2 ? Vector3(1, 0, 0) : _up);
    u = (u - d * u.dot(d)).normalized();
    final w = d.cross(u).normalized();
    List<Vector3> ring(Vector3 c) => [
      for (var i = 0; i < sides; i++)
        c +
            u * (math.cos(turn + 2 * math.pi * i / sides) * rad * squash) +
            w * (math.sin(turn + 2 * math.pi * i / sides) * rad),
    ];
    final g = f(name);
    final ra = ring(a), rb = ring(b);
    for (var k = 0; k < sides; k++) {
      final k1 = (k + 1) % sides;
      final q = [ra[k], ra[k1], rb[k1], rb[k]];
      final m = (ra[k] + ra[k1] + rb[k1] + rb[k]) / 4.0;
      final mid = (a + b) / 2.0;
      g.face(q, cover, toward: m - mid);
    }
    for (final (c, ring2, way) in [
      if (open != 'a' && open != 'both') (a, ra, -d),
      if (open != 'b' && open != 'both') (b, rb, d),
    ]) {
      final Cover cc = cap == null
          ? cover
          : Mapped(
              (q) => cap.at(
                0.5 + (q - c).dot(u) / (2 * rad * squash),
                0.5 + (q - c).dot(w) / (2 * rad),
              ),
            );
      g.face(ring2, cc, toward: way);
    }
  }

  /// A board from [a] to [b] (its underside's middle line), [w] across
  /// (along z), [t] thick, its long faces tiled in [cover], its ends
  /// [end] whole.
  void plank(
    String name,
    Vector3 a,
    Vector3 b,
    double w,
    double t,
    Cover cover,
    Tex end, {
    bool under = true,
  }) {
    final d = (b - a).normalized();
    final side = Vector3(0, 0, 1);
    final n = side.cross(d).normalized();
    final g = f(name);
    Vector3 p(Vector3 o, double across, double up) =>
        o + side * across + n * up;
    final h = w / 2;
    for (final (s0, u0, s1, u1, way) in [
      (-h, t, h, t, n),
      if (under) (h, 0.0, -h, 0.0, -n),
      (h, t, h, 0.0, side),
      (-h, 0.0, -h, t, -side),
    ]) {
      g.quad(
        p(a, s0, u0),
        p(a, s1, u1),
        p(b, s1, u1),
        p(b, s0, u0),
        cover,
        toward: way,
        slab: 1.2,
      );
    }
    for (final (o, way) in [(a, -d), (b, d)]) {
      g.face(
        [p(o, -h, t), p(o, h, t), p(o, h, 0), p(o, -h, 0)],
        Whole(end),
        toward: way,
      );
    }
  }

  /// A flat strip from [a] to [b] lying on whatever faces [n], [w] wide
  /// and [t] thick (a strap, a net's cord).
  void strip(
    String name,
    Vector3 a,
    Vector3 b,
    Vector3 n,
    double w,
    double t,
    Cover cover,
  ) {
    final d = (b - a).normalized();
    final s = d.cross(n).normalized() * (w / 2);
    final up = n.normalized() * t;
    final g = f(name);
    final c = [a - s, a + s, b + s, b - s];
    g.face([for (final q in c) q + up], cover, toward: n);
    g.face(c, cover, toward: -n);
    for (var k = 0; k < 4; k++) {
      final p0 = c[k], p1 = c[(k + 1) % 4];
      final m = (p0 + p1) / 2.0 - (a + b) / 2.0;
      g.face([p0, p1, p1 + up, p0 + up], cover, toward: m);
    }
  }

  // --- The linings ----------------------------------------------------------

  /// The floor laid from the back to the front of the room in [cover],
  /// and, [sides]: panels up the side walls to the glass.
  void lining(Cover cover, {bool sides = false, Cover? side}) {
    const t = 0.02;
    box(
      'back.floor',
      r.rear,
      floor + 0.002,
      -r.half,
      r.lowFront,
      floor + t,
      r.half,
      cover,
      covers: {'+x': _dark, '-x': _dark, '+z': _dark, '-z': _dark},
      skip: {'-y'},
    );
    base = floor + t;
    if (!sides) return;
    final top = math.min(r.wall - 0.02, _least(r.rear, r.front) - 0.02);
    if (top - base < 0.1) return;
    for (final k in [1.0, -1.0]) {
      final z0 = k * (r.half - 0.025), z1 = k * r.half;
      box(
        'back.sides',
        r.rear,
        base + 0.002,
        math.min(z0, z1),
        r.front,
        top,
        math.max(z0, z1),
        side ?? cover,
        skip: {'-y'},
      );
    }
  }

  /// The flat face a b c d laid with [tile] whole, over and over, each
  /// no bigger than [size] (a checker floor, padded panels).
  void tiles(
    String name,
    Vector3 a,
    Vector3 b,
    Vector3 c,
    Vector3 d,
    Tex tile,
    double size,
    Vector3 toward,
  ) => f(name).quad(a, b, c, d, Whole(tile), toward: toward, slab: size);

  // --- A show van -------------------------------------------------------------

  /// A custom van's inside: padded all round, a checker floor, a bed
  /// along the left, cabinets and a control panel along the right.
  void showVan() {
    const t = 0.02;
    // The floor: a board, checker tiles on it.
    box(
      'back.floor',
      r.rear,
      floor + 0.002,
      -r.half,
      r.lowFront,
      floor + t,
      r.half,
      _dark,
      skip: {'-y', '+y'},
    );
    base = floor + t;
    tiles(
      'back.floor',
      Vector3(r.rear, base, r.half),
      Vector3(r.lowFront, base, r.half),
      Vector3(r.lowFront, base, -r.half),
      Vector3(r.rear, base, -r.half),
      BackAtlas.checker,
      0.24,
      _up,
    );
    // The walls: padded panels up to the glass.
    final top = math.min(r.wall - 0.02, _least(r.rear, r.front) - 0.02);
    if (top - base >= 0.1) {
      for (final k in [1.0, -1.0]) {
        final z = k * (r.half - 0.025);
        box(
          'back.sides',
          r.rear,
          base + 0.002,
          math.min(z, k * r.half),
          r.front,
          top,
          math.max(z, k * r.half),
          _dark,
          skip: {'-y', k > 0 ? '-z' : '+z'},
        );
        tiles(
          'back.sides',
          Vector3(r.rear, base + 0.002, z),
          Vector3(r.front, base + 0.002, z),
          Vector3(r.front, top, z),
          Vector3(r.rear, top, z),
          BackAtlas.tufted,
          0.22,
          Vector3(0, 0, -k),
        );
      }
    }
    // The ceiling: padded too, in steps under a sloping back.
    final cw = math.min(r.half, r.roofHalf ?? r.half) - 0.06;
    const steps = 4;
    for (var i = 0; i < steps; i++) {
      final xa = r.rear + (r.front - r.rear) * i / steps;
      final xb = r.rear + (r.front - r.rear) * (i + 1) / steps;
      final y = _least(xa, xb) - 0.004;
      if (y - base < 0.55) continue;
      box(
        'back.ceiling',
        xa,
        y - 0.02,
        -cw,
        xb,
        y,
        cw,
        _dark,
        skip: {'+y', '-y'},
      );
      tiles(
        'back.ceiling',
        Vector3(xa, y - 0.02, -cw),
        Vector3(xb, y - 0.02, -cw),
        Vector3(xb, y - 0.02, cw),
        Vector3(xa, y - 0.02, cw),
        BackAtlas.tufted,
        0.22,
        -_up,
      );
    }
    final hw = r.half - 0.03;
    final x0 = r.rear + 0.01;
    // The bed along the left: a padded base, a mattress, a bolster at
    // its head and two pillows.
    final x1 = math.min(r.front - 0.02, x0 + 1.8);
    final bedZ = -hw + 2 * hw * 0.54;
    final by = base + 0.24;
    box(
      'back.bed',
      x0,
      base + 0.002,
      -hw,
      x1,
      by,
      bedZ,
      const Fitted(BackAtlas.counterFront, density: 60),
      skip: {'-y', '+y', '-z'},
    );
    const velvet = Fitted(BackAtlas.couch, density: 56);
    box(
      'back.mattress',
      x0,
      by,
      -hw,
      x1,
      by + 0.1,
      bedZ + 0.01,
      velvet,
      skip: {'-y'},
    );
    box(
      'back.pillows',
      x1 - 0.14,
      by + 0.102,
      -hw + 0.02,
      x1 - 0.01,
      by + 0.2,
      bedZ - 0.02,
      velvet,
      skip: {'-y'},
    );
    final pw = (bedZ + hw - 0.1) / 2;
    for (var i = 0; i < 2; i++) {
      final z = -hw + 0.04 + i * (pw + 0.02);
      box(
        'back.pillows',
        x1 - 0.4,
        by + 0.102,
        z,
        x1 - 0.16,
        by + 0.17,
        z + pw,
        const Fitted(BackAtlas.pillow, density: 40),
        covers: {'+y': const Whole(BackAtlas.pillow)},
        skip: {'-y'},
      );
    }
    // The cabinets along the right: doors with portholes, a polished
    // top, the control panel standing on its front end.
    const depth = 0.27;
    final cz = hw - depth;
    final cx1 = math.min(r.front - 0.02, x0 + 1.14);
    final head = _least(x0, cx1) - base;
    final ch = math.min(0.46, head - 0.34);
    if (ch < 0.2 || bedZ + 0.12 > cz) return;
    final n = math.max(1, ((cx1 - x0) / 0.38).round());
    final dw = (cx1 - x0) / n;
    for (var i = 0; i < n; i++) {
      box(
        'back.cabinets',
        x0 + dw * i,
        base + 0.002,
        cz,
        x0 + dw * (i + 1),
        base + ch - 0.025,
        hw,
        _dark,
        covers: {'-z': const Whole(BackAtlas.porthole)},
        skip: {'-y', '+y', '+z'},
      );
    }
    box(
      'back.cabinets',
      x0 - 0.004,
      base + ch - 0.025,
      cz - 0.015,
      cx1 + 0.006,
      base + ch,
      hw,
      const Fitted(BackAtlas.counterTop, density: 64),
      skip: {'+z'},
    );
    final ph = math.min(0.15, head - ch - 0.12);
    if (ph >= 0.08) {
      final pl = math.min(0.3, cx1 - x0 - 0.04);
      box(
        'back.panel',
        cx1 - 0.02 - pl,
        base + ch,
        hw - 0.1,
        cx1 - 0.02,
        base + ch + ph,
        hw - 0.01,
        _dark,
        covers: {'-z': const Whole(BackAtlas.panel)},
        skip: {'-y'},
      );
    }
  }

  // --- A camp kitchen ---------------------------------------------------------

  /// A fitted camp interior: a cushioned bench along the left, a
  /// kitchen unit along the right, cupboards over it.
  void campKit() {
    const boards = Fitted(BackAtlas.boards, density: 48);
    if (r.bed) {
      base = floor;
    } else {
      lining(boards, sides: true);
    }
    final hw = r.half - 0.03;
    final x0 = r.rear + 0.01;
    const ply = Fitted(BackAtlas.boards, density: 40);
    const cloth = Fitted(BackAtlas.couch, density: 56);
    // The bench: a locker to sit on, a cushion, a back cushion against
    // the wall.
    final bx1 = math.min(r.front - 0.02, x0 + 1.3);
    final bz = -hw + math.min(0.4, 2 * hw * 0.4);
    final sy = base + 0.28;
    final n = math.max(1, ((bx1 - x0) / 0.42).round());
    final dw = (bx1 - x0) / n;
    for (var i = 0; i < n; i++) {
      box(
        'back.bench',
        x0 + dw * i,
        base + 0.002,
        -hw,
        x0 + dw * (i + 1),
        sy,
        bz,
        ply,
        covers: {'+z': const Whole(BackAtlas.cupboard)},
        skip: {'-y', '-z'},
      );
    }
    box(
      'back.cushions',
      x0 + 0.005,
      sy + 0.002,
      -hw + 0.07,
      bx1 - 0.005,
      sy + 0.07,
      bz + 0.01,
      cloth,
      skip: {'-y'},
    );
    final backTop = math.min(sy + 0.34, _least(x0, bx1) - 0.04);
    if (backTop - sy > 0.14) {
      box(
        'back.cushions',
        x0 + 0.005,
        sy + 0.002,
        -hw,
        bx1 - 0.005,
        backTop,
        -hw + 0.068,
        cloth,
        skip: {'-y', '-z'},
      );
    }
    // The kitchen unit: doors below, a sink and a hob in its top.
    const depth = 0.32;
    final kz = hw - depth;
    if (bz + 0.12 > kz) return;
    final kx1 = math.min(r.front - 0.02, x0 + 0.96);
    final head = _least(x0, kx1) - base;
    final kh = math.min(0.54, head - 0.3);
    if (kh < 0.25) return;
    final kn = math.max(1, ((kx1 - x0) / 0.4).round());
    final kw = (kx1 - x0) / kn;
    for (var i = 0; i < kn; i++) {
      box(
        'back.kitchen',
        x0 + kw * i,
        base + 0.002,
        kz,
        x0 + kw * (i + 1),
        base + kh - 0.025,
        hw,
        ply,
        covers: {'-z': const Whole(BackAtlas.cupboard)},
        skip: {'-y', '+y', '+z'},
      );
    }
    // (The top: the sink and the hob at its back end, worktop on.)
    final hl = math.min(0.56, kx1 - x0);
    final top = base + kh;
    box(
      'back.kitchen',
      x0 - 0.004,
      top - 0.025,
      kz - 0.012,
      kx1 + 0.006,
      top,
      hw,
      const Fitted(BackAtlas.counterTop, density: 64),
      skip: {'+z', '+y'},
    );
    final g = f('back.kitchen');
    g.face(
      [
        Vector3(x0 - 0.004, top, hw),
        Vector3(x0 - 0.004 + hl, top, hw),
        Vector3(x0 - 0.004 + hl, top, kz - 0.012),
        Vector3(x0 - 0.004, top, kz - 0.012),
      ],
      const Whole(BackAtlas.hob),
      toward: _up,
    );
    if (kx1 + 0.006 - (x0 - 0.004 + hl) > 0.01) {
      g.face(
        [
          Vector3(x0 - 0.004 + hl, top, hw),
          Vector3(kx1 + 0.006, top, hw),
          Vector3(kx1 + 0.006, top, kz - 0.012),
          Vector3(x0 - 0.004 + hl, top, kz - 0.012),
        ],
        const Fitted(BackAtlas.counterTop, density: 64),
        toward: _up,
      );
    }
    // A tap over the sink.
    final tapX = x0 + hl * 0.2, tapZ = hw - 0.05;
    rod(
      'back.tap',
      Vector3(tapX, top, tapZ),
      Vector3(tapX, top + 0.13, tapZ),
      0.012,
      _chrome,
      sides: 5,
    );
    rod(
      'back.tap',
      Vector3(tapX, top + 0.125, tapZ),
      Vector3(tapX, top + 0.125, tapZ - 0.1),
      0.01,
      _chrome,
      sides: 5,
    );
    // Cupboards on the wall over the unit, where the roof is high.
    // (Up there the sides have leant in: they hang from the roof's
    // edge, over the glass.)
    final lockerTop = _least(x0, kx1) - 0.03;
    final lz = math.min(hw, (r.roofHalf ?? hw) - 0.01);
    if (!r.bed && lockerTop - top >= 0.62) {
      for (var i = 0; i < kn; i++) {
        box(
          'back.cupboards',
          x0 + kw * i,
          lockerTop - 0.2,
          lz - 0.2,
          x0 + kw * (i + 1),
          lockerTop,
          lz,
          ply,
          covers: {'-z': const Whole(BackAtlas.cupboard)},
          skip: {'+z'},
        );
      }
    }
  }

  // --- A sound wall -----------------------------------------------------------

  /// Speakers stacked right across, their faces to the back: behind the
  /// seats in a cabin, against the cab in a bed.
  void soundWall() {
    if (r.bed) {
      base = floor;
    } else {
      lining(const Fitted(BackAtlas.carpet, density: 40));
    }
    const depth = 0.26;
    final x1 = r.front - 0.01, x0 = x1 - depth;
    final hw = r.half - 0.01;
    final high = r.bed ? 0.98 : math.min(1.1, _least(x0, x1) - base - 0.03);
    // Square boxes, two to four across; as many rows as stand under the
    // roof; a row of horns on top where there is room left.
    final across = (2 * hw / 0.36).floor().clamp(2, 4);
    final w = 2 * hw / across;
    final rows = (high / w).floor().clamp(1, 3);
    final bh = math.min(w, high / rows);
    void row(double y0, double y1, Tex face) {
      for (var i = 0; i < across; i++) {
        box(
          'back.speakers',
          x0,
          y0,
          -hw + w * i + 0.003,
          x1,
          y1 - 0.004,
          -hw + w * (i + 1) - 0.003,
          _dark,
          covers: {'-x': Whole(face)},
          skip: {if (y0 <= base + 0.01) '-y'},
        );
      }
    }

    for (var j = 0; j < rows; j++) {
      row(
        base + 0.002 + bh * j,
        base + 0.002 + bh * (j + 1),
        BackAtlas.speaker,
      );
    }
    final left = high - rows * bh;
    if (left >= 0.14) {
      final y0 = base + 0.002 + bh * rows;
      row(y0, y0 + math.min(left, w * 0.55), BackAtlas.horns);
    }
  }

  // --- The camper -------------------------------------------------------------

  void camper() {
    const boards = Fitted(BackAtlas.boards, density: 48);
    // (In a truck's bed: the platform on the bed's floor, no lining.)
    if (r.bed) {
      base = floor;
    } else {
      lining(boards, sides: true);
    }
    final hw = r.half - 0.03;
    // The bed: as long as a bed and no longer than the room; high
    // enough for tubs under it, low enough to sit up on it.
    final xr = r.rear + 0.005, xp = math.min(r.front - 0.02, xr + 1.85);
    final head = _least(xr + 0.25, xp) - base;
    final ph = (head - 0.62).clamp(0.2, 0.32);
    final top = base + ph;
    const ply = Fitted(BackAtlas.boards, density: 40);
    box('back.bed', xr, top - 0.025, -hw, xp, top, hw, ply);
    box('back.bed', xp - 0.025, top - 0.09, -hw, xp, top - 0.026, hw, ply);
    for (final z in [-hw + 0.02, 0.0, hw - 0.02]) {
      box(
        'back.bed',
        xp - 0.045,
        base + 0.002,
        z - 0.02,
        xp - 0.005,
        top - 0.091,
        z + 0.02,
        ply,
      );
    }
    // Storage tubs under it, their lids on.
    final n = math.max(1, ((2 * hw - 0.06) / 0.42).floor());
    final w = (2 * hw - 0.06) / n;
    final th = math.min(0.25, ph - 0.12);
    for (var i = 0; i < n; i++) {
      final z0 = -hw + 0.03 + w * i + 0.02, z1 = z0 + w - 0.04;
      final x1 = xp - 0.07, x0 = x1 - 0.46;
      box(
        'back.tubs',
        x0,
        base + 0.002,
        z0,
        x1,
        base + th - 0.02,
        z1,
        const Fitted(BackAtlas.tub, density: 60),
        covers: {'+x': const Whole(BackAtlas.tub)},
        skip: {'-y'},
      );
      box(
        'back.tubs',
        x0 - 0.01,
        base + th - 0.018,
        z0 - 0.01,
        x1 + 0.01,
        base + th,
        z1 + 0.01,
        const Whole(BackAtlas.tubLid),
      );
    }
    // The mattress, a gingham blanket over its back two thirds with its
    // end turned down, pillows at its head.
    final mw = hw - 0.02, my = top + 0.1;
    box(
      'back.mattress',
      xr + 0.02,
      top + 0.002,
      -mw,
      xp - 0.02,
      my,
      mw,
      const Fitted(BackAtlas.mattress, density: 40),
      skip: {'-y'},
    );
    final bx = xr + 0.02 + (xp - xr - 0.04) * 0.64;
    const blanket = Fitted(BackAtlas.blanket, density: 64);
    box(
      'back.blanket',
      xr + 0.012,
      top + 0.03,
      -mw - 0.008,
      bx,
      my + 0.008,
      mw + 0.008,
      blanket,
      skip: {'-y'},
    );
    box(
      'back.blanket',
      bx,
      my + 0.002,
      -mw - 0.004,
      bx + 0.07,
      my + 0.026,
      mw + 0.004,
      blanket,
      skip: {'-y'},
    );
    final pz = mw > 0.42 ? [-mw / 2, mw / 2] : [0.0];
    final pw = mw > 0.42 ? mw / 2 - 0.04 : mw - 0.08;
    for (final z in pz) {
      box(
        'back.pillows',
        xp - 0.36,
        my + 0.002,
        z - pw,
        xp - 0.06,
        my + 0.075,
        z + pw,
        const Fitted(BackAtlas.pillow, density: 40),
        covers: {'+y': const Whole(BackAtlas.pillow)},
        skip: {'-y'},
      );
    }
    // A teddy on the blanket, against the side, where the roof is high.
    teddy(bx - 0.14, my + 0.008, -(mw - 0.12));
  }

  void teddy(double x, double y, double z) {
    const fur = Fitted(BackAtlas.fur, density: 90);
    const g = 'back.teddy';
    box(g, x - 0.07, y + 0.002, z - 0.06, x + 0.05, y + 0.06, z + 0.06, fur);
    box(g, x - 0.045, y + 0.06, z - 0.055, x + 0.035, y + 0.17, z + 0.055, fur);
    box(g, x - 0.05, y + 0.172, z - 0.055, x + 0.04, y + 0.26, z + 0.055, fur);
    // Its muzzle, ears and arms.
    box(
      g,
      x + 0.04,
      y + 0.19,
      z - 0.022,
      x + 0.065,
      y + 0.225,
      z + 0.022,
      const Fitted(BackAtlas.mattress),
    );
    for (final k in [1.0, -1.0]) {
      box(
        g,
        x - 0.02,
        y + 0.255,
        z + k * 0.03 - 0.018,
        x + 0.01,
        y + 0.29,
        z + k * 0.03 + 0.018,
        fur,
      );
      final za = z + k * 0.057, zb = z + k * 0.087;
      box(
        g,
        x - 0.02,
        y + 0.07,
        math.min(za, zb),
        x + 0.04,
        y + 0.15,
        math.max(za, zb),
        fur,
      );
      box(
        g,
        x + 0.05,
        y + 0.004,
        z + k * 0.035 - 0.028,
        x + 0.13,
        y + 0.05,
        z + k * 0.035 + 0.028,
        fur,
      );
    }
  }

  // --- The tools --------------------------------------------------------------

  void tools() {
    lining(const Fitted(BackAtlas.rubber, density: 48));
    final hw = r.half;
    // A pegboard across behind the seats, hung with tools.
    final pt = math.min(base + 0.78, r.top(r.front) - 0.02);
    box(
      'back.pegboard',
      r.front - 0.016,
      base + 0.002,
      -hw,
      r.front,
      pt,
      hw,
      _dark,
      covers: {'-x': const Whole(BackAtlas.pegboard)},
      skip: {'-y'},
    );
    // The rolling chest against the right side, its drawers to the
    // middle; a toolbox on the floor across from it; a fuel can behind.
    final cx1 = r.front - 0.06, cx0 = cx1 - 0.5;
    chest(cx0, cx1, hw - 0.36, hw - 0.01, 1);
    final tx = r.rear + (r.front - r.rear) * 0.55;
    toolbox(tx - 0.23, tx + 0.23, -hw + 0.04, base);
    if (cx0 - 0.42 >= r.rear + 0.02) can(cx0 - 0.42, hw - 0.2, base);
  }

  /// A rolling tool chest from [x0] to [x1] and [z0] to [z1], its
  /// drawers facing the middle ([side]: which wall it stands at).
  void chest(double x0, double x1, double z0, double z1, double side) {
    final h = math.min(0.62, _least(x0, x1) - base - 0.04);
    const g = 'back.chest';
    final y0 = base + 0.07;
    box(
      g,
      x0,
      y0,
      z0,
      x1,
      base + h,
      z1,
      const Fitted(BackAtlas.chestSide, density: 60),
      covers: {
        side > 0 ? '-z' : '+z': const Whole(BackAtlas.chest),
        '+y': const Whole(BackAtlas.chestTop),
      },
    );
    // Its wheels, its handle.
    for (final x in [x0 + 0.04, x1 - 0.04]) {
      for (final z in [z0 + 0.04, z1 - 0.04]) {
        box(
          g,
          x - 0.025,
          base + 0.004,
          z - 0.015,
          x + 0.025,
          y0 - 0.002,
          z + 0.015,
          _dark,
        );
      }
    }
    final hy = base + h - 0.08;
    for (final z in [z0 + 0.05, z1 - 0.05]) {
      box(
        g,
        x0 - 0.05,
        hy - 0.012,
        z - 0.012,
        x0 - 0.002,
        hy + 0.012,
        z + 0.012,
        _chrome,
      );
    }
    box(
      g,
      x0 - 0.074,
      hy - 0.012,
      z0 + 0.03,
      x0 - 0.05,
      hy + 0.012,
      z1 - 0.03,
      _chrome,
    );
  }

  void toolbox(double x0, double x1, double z0, double y) {
    const g = 'back.toolbox';
    box(
      g,
      x0,
      y + 0.002,
      z0,
      x1,
      y + 0.2,
      z0 + 0.21,
      const Fitted(BackAtlas.toolbox, density: 60),
      covers: {
        '+z': const Whole(BackAtlas.toolbox),
        '-z': const Whole(BackAtlas.toolbox),
      },
    );
    final zc = z0 + 0.105;
    for (final x in [x0 + 0.08, x1 - 0.08]) {
      box(
        g,
        x - 0.012,
        y + 0.2,
        zc - 0.012,
        x + 0.012,
        y + 0.25,
        zc + 0.012,
        _dark,
      );
    }
    box(
      g,
      x0 + 0.06,
      y + 0.25,
      zc - 0.015,
      x1 - 0.06,
      y + 0.272,
      zc + 0.015,
      _dark,
    );
  }

  /// A fuel can, its wide side to the middle, from [x0] at the wall
  /// side [z] (its middle across).
  void can(double x0, double z, double y) {
    const g = 'back.can';
    final zc = z, x1 = x0 + 0.34;
    box(
      g,
      x0,
      y + 0.002,
      zc - 0.085,
      x1,
      y + 0.36,
      zc + 0.085,
      const Fitted(BackAtlas.can, density: 40),
      covers: {
        '+z': const Whole(BackAtlas.can),
        '-z': const Whole(BackAtlas.can),
      },
    );
    // Three handles on top, the spout at the front corner.
    for (var i = 0; i < 3; i++) {
      final x = x0 + 0.08 + i * 0.07;
      box(
        g,
        x - 0.012,
        y + 0.36,
        zc - 0.012,
        x + 0.012,
        y + 0.41,
        zc + 0.012,
        const Fitted(BackAtlas.can),
      );
    }
    box(
      g,
      x0 + 0.06,
      y + 0.41,
      zc - 0.012,
      x0 + 0.24,
      y + 0.43,
      zc + 0.012,
      const Fitted(BackAtlas.can),
    );
    box(
      g,
      x1 - 0.07,
      y + 0.36,
      zc - 0.03,
      x1 - 0.01,
      y + 0.4,
      zc + 0.03,
      _dark,
    );
  }

  /// The bed's tools: a cross-bed box behind the cab, the chest at the
  /// back on one side, the fuel can and the toolbox across from it.
  void bedTools() {
    base = floor;
    final hw = r.half;
    const plate = Fitted(BackAtlas.plate, density: 64);
    final top = r.wall + 0.13;
    box(
      'back.crossbox',
      r.front - 0.42,
      floor + 0.003,
      -hw + 0.005,
      r.front,
      top,
      hw - 0.005,
      plate,
      skip: {'-y'},
    );
    // Its lid's seam and lock.
    box(
      'back.crossbox',
      r.front - 0.43,
      top - 0.03,
      -hw + 0.015,
      r.front - 0.421,
      top - 0.004,
      hw - 0.015,
      _dark,
    );
    box(
      'back.crossbox',
      r.front - 0.436,
      top - 0.07,
      -0.03,
      r.front - 0.421,
      top - 0.035,
      0.03,
      _chrome,
    );
    chest(r.rear + 0.1, r.rear + 0.6, hw - 0.36, hw - 0.02, 1);
    can(r.rear + 0.7, hw - 0.12, floor);
    toolbox(r.rear + 0.1, r.rear + 0.56, -hw + 0.04, floor);
  }

  // --- Bikes and boards -------------------------------------------------------

  void bikes() {
    if (r.bed) {
      base = floor;
    } else {
      lining(const Fitted(BackAtlas.carpet, density: 40));
    }
    final hw = r.half;
    const rw = 0.25;
    final zb = -(hw - 0.33);
    final xa = r.rear + rw + 0.02;
    bike(xa, base, zb);
    // A board on the floor, one leant on the side, a helmet.
    final zs = hw - 0.14;
    skateboard(
      Vector3(r.rear + 0.45, base, zs),
      Vector3(1, 0, 0),
      _up,
      'back.board',
    );
    if (r.bed) {
      // (A bed's sides are low: the second lies flat too.)
      skateboard(
        Vector3(r.rear + 1.3, base, zs),
        Vector3(1, 0, 0),
        _up,
        'back.board2',
      );
    } else {
      // Standing on its tail at the side, leant on the wall, its wheels
      // to the middle.
      const lean = 0.2;
      final a = Vector3(0, math.cos(lean), math.sin(lean));
      final u = Vector3(0, -math.sin(lean), math.cos(lean));
      final at = Vector3(
        r.rear + 0.98,
        base + 0.39 * math.cos(lean) + 0.14 * math.sin(lean) + 0.006,
        r.half - 0.005 - 0.39 * math.sin(lean) - 0.155 * math.cos(lean),
      );
      skateboard(at, a, u, 'back.board2');
    }
    helmet(Vector3(r.rear + 1.25, base, zb + 0.27));
  }

  /// Skateboards as they really sit: on their edges, leant against a
  /// side and against each other (each one's wheels on the grip of the
  /// one before), a row along each side; in a tall enough cabin one
  /// stood on its tail against the side instead; a helmet.
  void skatePile() {
    if (r.bed) {
      base = floor;
    } else {
      lining(const Fitted(BackAtlas.carpet, density: 40));
    }
    final tall =
        !r.bed &&
        r.length > 1.25 &&
        _least(r.rear + 0.9, r.rear + 1.2) - base > 0.86;
    for (final (k, count) in [(-1.0, 3), (1.0, tall ? 0 : 2)]) {
      for (var i = 0; i < count; i++) {
        // (Each the other way round, a little along from the last.)
        final x = r.rear + 0.47 + (i.isOdd ? 0.05 : 0) + (k > 0 ? 0.06 : 0);
        leanBoard(k, i, x, i.isOdd ? -1.0 : 1.0);
      }
    }
    if (tall) {
      const lean = 0.2;
      final a = Vector3(0, math.cos(lean), math.sin(lean));
      final u = Vector3(0, -math.sin(lean), math.cos(lean));
      skateboard(
        Vector3(
          r.rear + 0.6,
          base + 0.39 * math.cos(lean) + 0.14 * math.sin(lean) + 0.006,
          r.half - 0.005 - 0.39 * math.sin(lean) - 0.155 * math.cos(lean),
        ),
        a,
        u,
        'back.pile',
      );
    }
    if (r.length > 1.25) helmet(Vector3(r.rear + 1.1, base, 0));
  }

  /// A skateboard on its edge against side [k]'s wall, [i] boards out
  /// from it (each leant on the one before), its middle at [x], its nose
  /// toward [way] (+1 forward).
  void leanBoard(double k, int i, double x, double way) {
    // (Its deck all but upright, the top leant in to the wall; its grip
    // out from the wall, its wheels to it.)
    const tilt = 0.26;
    final a = Vector3(way, 0, 0);
    final u = Vector3(0, math.sin(tilt), -k * math.cos(tilt));
    final s = a.cross(u).normalized();
    // Its box's corners (along, up from the wheels' feet, across).
    var lo = double.infinity, out = -double.infinity;
    for (final ax in [-0.39, 0.39]) {
      for (final h in [0.0, 0.154]) {
        for (final w in [-0.112, 0.112]) {
          final q = a * ax + u * h + s * w;
          lo = math.min(lo, q.y);
          out = math.max(out, q.z * k);
        }
      }
    }
    // (Grip to wheels it is 0.154 through, plus a hair.)
    final at = Vector3(
      x,
      base + 0.003 - lo,
      k * (r.half - 0.005 - i * 0.166 - out),
    );
    skateboard(at, a, u, 'back.pile');
  }

  /// A BMX standing along the car, its back wheel's axle at [xa], on
  /// [y], its middle across at [z].
  void bike(double xa, double y, double z) {
    const rw = 0.25, wb = 0.9;
    final yc = y + rw + 0.002, xf = xa + wb;
    const frame = Fitted(BackAtlas.frame, density: 80);
    const g = 'back.bike';
    Vector3 p(double x, double h, [double dz = 0]) =>
        Vector3(x, yc + h, z + dz);
    // The wheels: a tyre round each, spokes to the hub.
    for (final x in [xa, xf]) {
      wheel(Vector3(x, yc, z), rw);
    }
    final bb = p(xa + 0.39, -0.02), st = p(xa + 0.3, 0.33);
    final ht = p(xf - 0.17, 0.4), hb = p(xf - 0.12, 0.24);
    void tube(Vector3 a, Vector3 b, [double t = 0.028]) =>
        f(g).bar(a, b, t, frame, open: 'both');
    tube(st, ht);
    tube(hb, bb);
    // (A size thicker: where it meets the others no faces lie flat on
    // each other.)
    tube(st, bb, 0.034);
    tube(hb, ht, 0.034);
    for (final k in [1.0, -1.0]) {
      tube(bb + Vector3(0, 0, k * 0.03), p(xa + 0.02, 0, k * 0.05), 0.02);
      tube(st + Vector3(0, 0, k * 0.02), p(xa + 0.02, 0.01, k * 0.05), 0.018);
      // The fork's legs.
      tube(hb + Vector3(0, 0, k * 0.03), p(xf, 0.01, k * 0.05), 0.022);
    }
    // The bars, the grips, the saddle.
    final stem = p(xf - 0.2, 0.62);
    f(g).bar(ht, stem, 0.026, _chrome);
    for (final k in [1.0, -1.0]) {
      f(g).bar(
        stem + Vector3(0, 0, -k * 0.01),
        stem + Vector3(-0.06, 0.03, k * 0.29),
        0.022,
        _chrome,
      );
      f(g).bar(
        stem + Vector3(-0.06, 0.03, k * 0.2),
        stem + Vector3(-0.065, 0.032, k * 0.31),
        0.03,
        const Fitted(BackAtlas.grips),
      );
    }
    f(g).bar(
      stem + Vector3(0, 0, -0.12),
      stem + Vector3(0, 0, 0.12),
      0.018,
      _chrome,
    );
    f(g).bar(st, st + Vector3(-0.02, 0.07, 0), 0.022, _chrome);
    box(
      g,
      st.x - 0.13,
      st.y + 0.07,
      z - 0.05,
      st.x + 0.1,
      st.y + 0.11,
      z + 0.05,
      const Fitted(BackAtlas.saddle, density: 60),
    );
    // The cranks, the pedals, the chain ring.
    rod(
      g,
      bb + Vector3(0, 0, 0.035),
      bb + Vector3(0, 0, 0.045),
      0.085,
      _chrome,
      sides: 8,
    );
    for (final k in [1.0, -1.0]) {
      final e = bb + Vector3(k * 0.1, -k * 0.13, k * 0.07);
      f(g).bar(bb + Vector3(0, 0, k * 0.05), e, 0.02, _chrome);
      box(
        g,
        e.x - 0.05,
        e.y - 0.012,
        e.z + k * 0.005 - 0.05,
        e.x + 0.05,
        e.y + 0.012,
        e.z + k * 0.005 + 0.05,
        _dark,
      );
    }
  }

  /// A bike's wheel at [c] (its axle across the car), [rw] to the tyre's
  /// outside.
  void wheel(Vector3 c, double rw) {
    const n = 10, t = 0.03;
    final g = f('back.wheels');
    final rm = rw - t / 2;
    Vector3 at(double a, double rad, double dz) =>
        c + Vector3(math.cos(a) * rad, math.sin(a) * rad, dz);
    // The tyre: a ring of square section.
    for (var i = 0; i < n; i++) {
      final a0 = 2 * math.pi * i / n, a1 = 2 * math.pi * (i + 1) / n;
      final sec = [
        (rm + t / 2, t / 2),
        (rm + t / 2, -t / 2),
        (rm - t / 2, -t / 2),
        (rm - t / 2, t / 2),
      ];
      for (var k = 0; k < 4; k++) {
        final (ra, za) = sec[k];
        final (rb, zb) = sec[(k + 1) % 4];
        final q = [
          at(a0, ra, za),
          at(a0, rb, zb),
          at(a1, rb, zb),
          at(a1, ra, za),
        ];
        final mid = at((a0 + a1) / 2, rm, 0);
        final m = (q[0] + q[1] + q[2] + q[3]) / 4.0;
        g.face(q, const Fitted(BackAtlas.tyre, density: 90), toward: m - mid);
      }
    }
    // The hub, the spokes.
    rod(
      'back.wheels',
      c + Vector3(0, 0, -0.04),
      c + Vector3(0, 0, 0.04),
      0.022,
      _chrome,
      sides: 4,
    );
    // (Three spokes right across: six from the hub, each a little to one
    // side where they cross.)
    for (var i = 0; i < 3; i++) {
      final a = math.pi * (i + 0.25) / 3;
      final dz = (i - 1) * 0.004;
      g.bar(
        at(a, rm - t / 2, dz),
        at(a + math.pi, rm - t / 2, dz),
        0.007,
        _chrome,
        open: 'both',
      );
    }
  }

  /// A skateboard: its middle under the deck at [at] (the wheels' feet),
  /// along [along], its top facing [up].
  void skateboard(Vector3 at, Vector3 along, Vector3 up, String g) {
    final a = along.normalized(), u = up.normalized();
    final s = a.cross(u).normalized();
    const half = 0.39, flat = 0.27, w = 0.105, t = 0.014, kick = 0.055;
    final deckY = 0.085;
    Vector3 p(double x, double h, double z) => at + a * x + u * h + s * z;
    // The deck: four sections along it, the kicktails up.
    final stations = [
      (-half, deckY + kick),
      (-flat, deckY),
      (flat, deckY),
      (half, deckY + kick),
    ];
    final ring = [
      for (final (x, h) in stations)
        [p(x, h + t, -w), p(x, h + t, w), p(x, h, w), p(x, h, -w)],
    ];
    final gg = f(g);
    for (var i = 0; i + 1 < ring.length; i++) {
      final ra = ring[i], rb = ring[i + 1];
      for (var k = 0; k < 4; k++) {
        final k1 = (k + 1) % 4;
        final Cover cover = switch (k) {
          0 => const Fitted(BackAtlas.grip, density: 60),
          2 => Mapped(
            (q) => BackAtlas.deck.at(
              ((q - at).dot(a) + half) / (2 * half),
              ((q - at).dot(s) + w) / (2 * w),
            ),
          ),
          _ => const Fitted(BackAtlas.plankEnd),
        };
        final n = switch (k) {
          0 => u,
          2 => -u,
          1 => s,
          _ => -s,
        };
        gg.face([ra[k], ra[k1], rb[k1], rb[k]], cover, toward: n);
      }
      if (i == 0) gg.face(ra, const Fitted(BackAtlas.plankEnd), toward: -a);
      if (i == ring.length - 2) {
        gg.face(rb, const Fitted(BackAtlas.plankEnd), toward: a);
      }
    }
    // The trucks and wheels.
    for (final x in [-0.2, 0.2]) {
      final base = p(x, deckY - 0.001, 0);
      gg.bar(base, p(x, 0.045, 0), 0.03, _chrome, open: 'first');
      gg.bar(p(x, 0.03, -0.08), p(x, 0.03, 0.08), 0.016, _chrome);
      for (final k in [1.0, -1.0]) {
        rod(
          g,
          p(x, 0.028, k * 0.08),
          p(x, 0.028, k * 0.112),
          0.027,
          const Fitted(BackAtlas.urethane),
          sides: 5,
          up: a,
        );
      }
    }
  }

  /// A helmet on the floor at [at].
  void helmet(Vector3 at) {
    const rings = 4, n = 8, rad = 0.13;
    final g = f('back.helmet');
    List<Vector3> ring(int i) {
      final e = math.pi / 2 * i / rings;
      final rr = rad * math.cos(e), h = 0.01 + rad * 1.05 * math.sin(e);
      return [
        for (var k = 0; k < n; k++)
          at +
              Vector3(
                rr * 1.15 * math.cos(2 * math.pi * k / n),
                h,
                rr * math.sin(2 * math.pi * k / n),
              ),
      ];
    }

    final rs = [for (var i = 0; i < rings; i++) ring(i)];
    final tip = at + Vector3(0, 0.01 + rad * 1.05, 0);
    const cover = Fitted(BackAtlas.helmet, density: 50);
    for (var i = 0; i + 1 < rs.length; i++) {
      for (var k = 0; k < n; k++) {
        final k1 = (k + 1) % n;
        final q = [rs[i][k], rs[i][k1], rs[i + 1][k1], rs[i + 1][k]];
        final m = (q[0] + q[1] + q[2] + q[3]) / 4.0;
        g.face(q, cover, toward: m - at);
      }
    }
    for (var k = 0; k < n; k++) {
      final q = [rs.last[k], rs.last[(k + 1) % n], tip];
      g.face(q, cover, toward: (q[0] + q[1] + tip) / 3.0 - at);
    }
    g.face(rs.first, _dark, toward: -_up);
  }

  // --- The lounge -------------------------------------------------------------

  void lounge() {
    const shag = Fitted(BackAtlas.shag, density: 128);
    lining(shag, sides: true);
    final hw = r.half - 0.03;
    const cloth = Fitted(BackAtlas.couch, density: 56);
    const g = 'back.couch';
    // A couch across the back: its base, its back against the doors,
    // its arms, two seat cushions.
    final x0 = r.rear + 0.005, depth = math.min(0.64, r.length * 0.5);
    final x1 = x0 + depth;
    final seatY = base + 0.24, cushY = base + 0.38;
    final backTop = math.min(base + 0.76, _least(x0, x0 + 0.17) - 0.02);
    final armTop = math.min(base + 0.52, backTop - 0.02);
    box(g, x0, base + 0.002, -hw, x1, seatY, hw, cloth, skip: {'-y'});
    box(g, x0, seatY + 0.002, -hw, x0 + 0.16, backTop, hw, cloth);
    for (final k in [1.0, -1.0]) {
      final za = k * hw, zb = k * (hw - 0.12);
      box(
        g,
        x0 + 0.162,
        seatY + 0.002,
        math.min(za, zb),
        x1,
        armTop,
        math.max(za, zb),
        cloth,
      );
    }
    final inner = hw - 0.122;
    for (final k in [1.0, -1.0]) {
      final za = k * 0.006, zb = k * inner;
      box(
        'back.cushions',
        x0 + 0.164,
        seatY + 0.004,
        math.min(za, zb),
        x1 + 0.02,
        cushY,
        math.max(za, zb),
        cloth,
      );
    }
    // Two patterned cushions leant on its back.
    final ct = math.min(cushY + 0.24, backTop - 0.01);
    for (final k in [1.0, -1.0]) {
      final zc = k * inner * 0.55;
      box(
        'back.pillows',
        x0 + 0.164,
        cushY + 0.004,
        zc - 0.15,
        x0 + 0.27,
        ct,
        zc + 0.15,
        const Fitted(BackAtlas.cushion),
        covers: {'+x': const Whole(BackAtlas.cushion)},
      );
    }
    fairyLights();
  }

  /// Fairy lights along each side under the roof, and across behind the
  /// front seats: a wire hung in loops, a bulb at each low point and
  /// each hook.
  void fairyLights() {
    final z = r.half;
    const loop = 0.4, sag = 0.06;
    void run(
      Vector3 Function(double t) along,
      double length, {
      bool ends = true,
    }) {
      final n = math.max(2, (length / loop).round());
      final pts = [
        for (var i = 0; i <= n * 2; i++)
          along(i / (n * 2)) - Vector3(0, i.isOdd ? sag : 0, 0),
      ];
      // (Each length of wire stops a hair short of the next: where they
      // meet no faces lie flat on each other.)
      for (var i = 0; i + 1 < pts.length; i++) {
        final d = (pts[i + 1] - pts[i]).normalized() * 0.002;
        f('back.lights').bar(
          pts[i] + d,
          pts[i + 1] - d,
          0.006,
          const Fitted(BackAtlas.wire),
          open: 'both',
        );
      }
      for (final (i, p) in pts.indexed) {
        if (!ends && (i == 0 || i == pts.length - 1)) continue;
        final c = p - Vector3(0, 0.017, 0);
        box(
          'light.fairy',
          c.x - 0.012,
          c.y - 0.012,
          c.z - 0.012,
          c.x + 0.012,
          c.y + 0.012,
          c.z + 0.012,
          const Whole(BackAtlas.bulb),
          skip: {'+y'},
          lamp: true,
        );
      }
    }

    double hook(double x) => r.top(x) - 0.02;
    for (final k in [1.0, -1.0]) {
      run((t) {
        final x = r.front - 0.04 - (r.front - r.rear - 0.12) * t;
        return Vector3(x, hook(x), k * z);
      }, r.length);
    }
    final x = r.front - 0.04;
    // (A little under the side runs where it crosses them.)
    run(
      (t) => Vector3(x - 0.01, hook(x) - 0.006, -z + 2 * z * t),
      2 * z,
      ends: false,
    );
  }

  // --- The bed's loads --------------------------------------------------------

  /// Brake discs in stacks over the front of the bed, suspension arms
  /// and an axle with its drums behind them.
  void carParts() {
    base = floor;
    final hw = r.half;
    const g = 'back.discs';
    var i = 0;
    for (var row = 0; row < 3; row++) {
      for (var col = 0; col < 3; col++) {
        final c = Vector3(
          r.front - 0.2 - row * 0.32,
          floor,
          -hw + 0.24 + col * (2 * hw - 0.48) / 2,
        );
        final stack = 1 + (i * 7 + 3) % 2;
        i++;
        var y = floor + 0.003;
        for (var k = 0; k < stack; k++) {
          rod(
            g,
            Vector3(c.x, y, c.z),
            Vector3(c.x, y + 0.028, c.z),
            0.13,
            const Fitted(BackAtlas.discEdge, density: 60),
            sides: 8,
            cap: BackAtlas.disc,
            up: Vector3(1, 0, 0),
            turn: k * 0.4,
            open: 'a',
          );
          y += 0.032;
        }
        // The top one's hat.
        rod(
          g,
          Vector3(c.x, y - 0.007, c.z),
          Vector3(c.x, y + 0.03, c.z),
          0.075,
          const Fitted(BackAtlas.rust),
          sides: 6,
          cap: BackAtlas.disc,
          up: Vector3(1, 0, 0),
          open: 'a',
        );
      }
    }
    // Arms: steel triangles lying flat; an axle across the back with a
    // drum at each end.
    const rust = Fitted(BackAtlas.rust, density: 60);
    final ax = r.rear + 0.2;
    for (var k = 0; k < 3; k++) {
      final x0 = r.front - 1.08 - (k % 2) * 0.1;
      final z0 = -hw + 0.12 + k * 0.42;
      final y = floor + 0.003 + 0.0125;
      final a = Vector3(x0, y, z0), b = Vector3(x0 - 0.36, y, z0 + 0.05);
      final c = Vector3(x0 - 0.2, y, z0 + 0.32);
      // (Each side a size apart: where they meet no faces lie flat on
      // each other.)
      f('back.arms').bar(a, b, 0.025, rust);
      f('back.arms').bar(b + Vector3(0.012, 0, 0.012), c, 0.029, rust);
      f('back.arms').bar(
        c + Vector3(0.012, 0, -0.012),
        a + Vector3(-0.012, 0, 0.012),
        0.021,
        rust,
      );
    }
    rod(
      'back.axle',
      Vector3(ax, floor + 0.1, -hw + 0.13),
      Vector3(ax, floor + 0.1, hw - 0.13),
      0.04,
      rust,
      sides: 6,
      open: 'both',
    );
    for (final k in [1.0, -1.0]) {
      rod(
        'back.axle',
        Vector3(ax, floor + 0.1, k * (hw - 0.13)),
        Vector3(ax, floor + 0.1, k * (hw - 0.02)),
        0.097,
        rust,
        sides: 8,
        cap: BackAtlas.disc,
        up: Vector3(1, 0, 0),
      );
    }
  }

  /// A small four-wheeler in the middle of the bed, facing forward.
  void atv() {
    base = floor;
    final cx = (r.front + r.rear) / 2, y = floor + 0.003;
    const plastic = Fitted(BackAtlas.plastic, density: 60);
    const g = 'back.atv';
    void b(
      double x0,
      double y0,
      double z0,
      double x1,
      double y1,
      double z1,
      Cover c,
    ) => box(g, cx + x0, y + y0, z0, cx + x1, y + y1, z1, c);
    const wr = 0.19, ww = 0.16, wz = 0.31, wbase = 0.39;
    for (final x in [-wbase, wbase]) {
      for (final k in [1.0, -1.0]) {
        final c = Vector3(cx + x, y + wr, k * wz);
        rod(
          'back.atv.wheels',
          c - Vector3(0, 0, ww / 2),
          c + Vector3(0, 0, ww / 2),
          wr,
          const Fitted(BackAtlas.knobbly, density: 70),
          sides: 10,
          cap: BackAtlas.tyre,
          up: _up,
        );
        rod(
          'back.atv.wheels',
          c + Vector3(0, 0, k * ww / 2),
          c + Vector3(0, 0, k * (ww / 2 + 0.012)),
          0.09,
          plastic,
          sides: 6,
          up: _up,
        );
      }
      // The axle.
      f(g).bar(
        Vector3(cx + x, y + wr, -wz + ww / 2),
        Vector3(cx + x, y + wr, wz - ww / 2),
        0.035,
        _dark,
      );
    }
    // The frame, the engine, the footrests.
    for (final k in [1.0, -1.0]) {
      b(-0.36, 0.17, k * 0.1, 0.36, 0.25, k * 0.13, _dark);
    }
    b(-0.16, 0.18, -0.09, 0.14, 0.355, 0.09, const Fitted(BackAtlas.rust));
    for (final k in [1.0, -1.0]) {
      b(-0.2, 0.2, k * 0.14, 0.12, 0.23, k * 0.26, _dark);
    }
    // The plastics: front and back fenders over the wheels, the nose,
    // the tank between them; the seat; racks.
    b(0.16, 0.41, -0.41, 0.64, 0.47, 0.41, plastic);
    b(0.46, 0.28, -0.2, 0.66, 0.405, 0.2, plastic);
    b(-0.64, 0.42, -0.42, -0.14, 0.48, 0.42, plastic);
    b(-0.08, 0.36, -0.17, 0.155, 0.55, 0.17, plastic);
    b(
      -0.5,
      0.481,
      -0.15,
      -0.085,
      0.6,
      0.15,
      const Fitted(BackAtlas.seat, density: 60),
    );
    for (final x in [0.3, 0.52]) {
      b(x - 0.012, 0.471, -0.3, x + 0.012, 0.49, 0.3, _dark);
    }
    for (final x in [-0.6, -0.54]) {
      b(x - 0.012, 0.481, -0.32, x + 0.012, 0.5, 0.32, _dark);
    }
    // The bars.
    final stem = Vector3(cx + 0.27, y + 0.55, 0);
    final top = Vector3(cx + 0.23, y + 0.74, 0);
    f(g).bar(stem, top, 0.035, _dark);
    f(
      g,
    ).bar(top + Vector3(0, 0, -0.3), top + Vector3(0, 0, 0.3), 0.025, _chrome);
    for (final k in [1.0, -1.0]) {
      f(g).bar(
        top + Vector3(0, 0, k * 0.2),
        top + Vector3(0, 0, k * 0.31),
        0.034,
        const Fitted(BackAtlas.grips),
      );
    }
  }

  /// Long boards from the floor at the tailgate up onto the guard frame
  /// behind the cab, under a net, two straps over them to the rails.
  void lumber() {
    base = floor;
    final (gx, gy) = r.guard ?? (r.front + 0.03, r.wall + 0.6);
    final a0 = Vector3(r.rear + 0.06, floor + 0.003, 0);
    // (The rail is 30 mm square: the boards lie on its back edge.)
    final b0 = Vector3(gx - 0.015, gy + 0.002, 0);
    final d = (b0 - a0).normalized();
    final n = Vector3(0, 0, 1).cross(d).normalized();
    // (Lying on the rail: the bottom board's underside reaches it a
    // little behind its end.)
    final run = (b0 - a0).length;
    final end = a0 + d * (run + 0.045);
    const w = 0.14, t = 0.038, across = 4, layers = 3;
    const wood = Fitted(BackAtlas.plank, density: 50);
    for (var l = 0; l < layers; l++) {
      for (var i = 0; i < across; i++) {
        final z = (i - (across - 1) / 2) * (w + 0.008);
        final o = n * (l * (t + 0.003)) + Vector3(0, 0, z);
        // (The ones on top a little shorter, their ends staggered.)
        final more = l == 0 ? 0.0 : ((i * 5 + l * 3) % 4) * 0.03;
        plank(
          'back.lumber',
          a0 + o + d * more,
          end + o - d * (l * 0.02),
          w,
          t,
          wood,
          BackAtlas.plankEnd,
          under: l == 0,
        );
      }
    }
    // The net over the top: cords along and across.
    final half = across * (w + 0.008) / 2;
    final top = n * (layers * (t + 0.003) - 0.002);
    const cord = Fitted(BackAtlas.wire);
    final len = run - 0.3;
    for (var i = 0; i <= 4; i++) {
      final z = -half + 0.04 + (2 * half - 0.08) * i / 4;
      strip(
        'back.net',
        a0 + d * 0.25 + top + Vector3(0, 0, z),
        a0 + d * (0.25 + len) + top + Vector3(0, 0, z),
        n,
        0.012,
        0.004,
        cord,
      );
    }
    for (var i = 0; i <= 8; i++) {
      final s = 0.25 + len * i / 8;
      strip(
        'back.net',
        a0 + d * s + top + n * 0.005 + Vector3(0, 0, -half),
        a0 + d * s + top + n * 0.005 + Vector3(0, 0, half),
        n,
        0.012,
        0.004,
        cord,
      );
    }
    // Two ratchet straps: over the top, down to the rails.
    for (final s in [0.45, 1.25]) {
      final c = a0 + d * s + top + n * 0.011;
      const strap = Fitted(BackAtlas.strap, density: 50);
      strip(
        'back.straps',
        c + Vector3(0, 0, -half),
        c + Vector3(0, 0, half),
        n,
        0.04,
        0.004,
        strap,
      );
      for (final k in [1.0, -1.0]) {
        final edge = c + Vector3(0, 0, k * half);
        final rail = Vector3(c.x, r.wall + 0.003, k * (r.half + 0.03));
        strip(
          'back.straps',
          edge,
          rail,
          _out(rail - edge, k),
          0.04,
          0.004,
          strap,
        );
      }
      box(
        'back.straps',
        c.x - 0.04,
        c.y + 0.004,
        half - 0.2,
        c.x + 0.04,
        c.y + 0.03,
        half - 0.1,
        const Whole(CabinAtlas.buckle),
      );
    }
  }

  /// Plastic crates stacked two high over the bed, two straps over them.
  void crates() {
    base = floor;
    const cx = 0.5, cz = 0.34, ch = 0.28, gap = 0.01;
    final nx = ((r.length + gap) / (cx + gap)).floor().clamp(1, 3);
    final nz = ((2 * r.half + gap) / (cz + gap)).floor().clamp(1, 3);
    final x0 = r.front - nx * (cx + gap);
    final z0 = -(nz * (cz + gap) - gap) / 2;
    const side = Whole(BackAtlas.crate);
    for (var l = 0; l < 2; l++) {
      for (var i = 0; i < nx; i++) {
        for (var k = 0; k < nz; k++) {
          final xa = x0 + i * (cx + gap) + gap, za = z0 + k * (cz + gap);
          final ya = floor + 0.003 + l * (ch + 0.004);
          box(
            'back.crates',
            xa,
            ya,
            za,
            xa + cx,
            ya + ch,
            za + cz,
            side,
            covers: {'+y': const Whole(BackAtlas.crateTop)},
            skip: {'-y', if (l == 0) '+y'},
          );
        }
      }
    }
    final top = floor + 0.003 + 2 * ch + 0.004;
    for (var i = 0; i < nx; i++) {
      final x = x0 + i * (cx + gap) + gap + cx / 2;
      strap(x, top, -z0);
    }
  }

  /// A ratchet strap over a load at [x]: across its top at [y], [half]
  /// each side, then down to the rails.
  void strap(double x, double y, double half) {
    const strap = Fitted(BackAtlas.strap, density: 50);
    strip(
      'back.straps',
      Vector3(x, y, -half - 0.006),
      Vector3(x, y, half + 0.006),
      _up,
      0.04,
      0.004,
      strap,
    );
    for (final k in [1.0, -1.0]) {
      final a = Vector3(x, y + 0.002, k * (half + 0.006));
      final b = Vector3(x, r.wall + 0.003, k * (r.half + 0.03));
      strip('back.straps', a, b, _out(b - a, k), 0.04, 0.004, strap);
    }
    box(
      'back.straps',
      x - 0.04,
      y + 0.004,
      half - 0.25,
      x + 0.04,
      y + 0.03,
      half - 0.15,
      const Whole(CabinAtlas.buckle),
    );
  }

  /// Straw bales: a layer over the bed, three more on top at the front.
  void hay() {
    base = floor;
    const bl = 0.85, bw = 0.44, bh = 0.36, gap = 0.008;
    final nx = ((r.length + gap) / (bl + gap)).floor().clamp(1, 2);
    final nz = ((2 * r.half + gap) / (bw + gap)).floor().clamp(1, 3);
    final x0 = r.front - nx * (bl + gap) + gap;
    final z0 = -(nz * (bw + gap) - gap) / 2;
    const straw = Fitted(Tex(0, 225, 32, 7), density: 40);
    void bale(double xa, double ya, double za) => box(
      'back.hay',
      xa,
      ya,
      za,
      xa + bl,
      ya + bh,
      za + bw,
      straw,
      covers: {
        '+y': const Whole(BackAtlas.hay),
        '+x': const Whole(BackAtlas.hayEnd),
        '-x': const Whole(BackAtlas.hayEnd),
      },
      skip: {'-y'},
    );
    for (var i = 0; i < nx; i++) {
      for (var k = 0; k < nz; k++) {
        bale(x0 + i * (bl + gap), floor + 0.003, z0 + k * (bw + gap));
      }
    }
    for (var k = 0; k < nz; k++) {
      bale(x0 + (nx - 1) * (bl + gap), floor + 0.007 + bh, z0 + k * (bw + gap));
    }
  }

  /// Full sacks lying in rows, a second layer in the hollows between
  /// them, two straps over.
  void sacks() {
    base = floor;
    const sl = 0.72, sw = 0.42, sh = 0.18, gap = 0.012;
    final nx = ((r.length + gap) / (sl + gap)).floor().clamp(1, 2);
    final nz = ((2 * r.half + gap) / (sw + gap)).floor().clamp(1, 3);
    final x0 = r.front - nx * (sl + gap) + gap;
    final z0 = -(nz * (sw + gap) - gap) / 2;
    for (var i = 0; i < nx; i++) {
      for (var k = 0; k < nz; k++) {
        sack(
          x0 + i * (sl + gap),
          floor + 0.003,
          z0 + k * (sw + gap) + sw / 2,
          sl,
          sw,
          sh,
        );
      }
      for (var k = 0; k + 1 < nz; k++) {
        sack(
          x0 + i * (sl + gap) + 0.04,
          floor + 0.003 + sh + 0.008,
          z0 + (k + 1) * (sw + gap) - gap / 2,
          sl - 0.08,
          sw,
          sh,
        );
      }
    }
    final top = floor + 0.003 + 2 * sh + 0.012;
    for (var i = 0; i < nx; i++) {
      strap(x0 + i * (sl + gap) + sl * 0.5, top, -z0);
    }
  }

  /// A sack from [x0], [sl] long, lying on [y], its middle across at [z].
  void sack(double x0, double y, double z, double sl, double sw, double sh) {
    const sec = [
      (0.38, 0.0),
      (0.5, 0.35),
      (0.34, 0.9),
      (0.0, 1.0),
      (-0.34, 0.9),
      (-0.5, 0.35),
      (-0.38, 0.0),
    ];
    // (Fat in the middle, tied off at each end.)
    final along = [
      (0.0, 0.3, 0.6),
      (0.12, 0.92, 0.95),
      (0.88, 0.92, 0.95),
      (1.0, 0.35, 0.62),
    ];
    final rings = [
      for (final (u, kw, kh) in along)
        [
          for (final (a, b) in sec)
            Vector3(
              x0 + u * sl,
              y + b * sh * kh + (1 - kh) * sh * 0.3,
              z + a * sw * kw,
            ),
        ],
    ];
    // (The bottom points sit on the floor at every ring.)
    for (final ring in rings) {
      ring[0].y = y;
      ring[ring.length - 1].y = y;
    }
    f('back.sacks').loft(rings, const Fitted(BackAtlas.sack, density: 70));
  }

  /// Logs piled over the bed and up past its sides, in two lengths.
  void firewood() {
    base = floor;
    const gap = 0.012;
    final rows = ((r.length + gap) / (0.82 + gap)).floor().clamp(1, 2);
    final ll = (r.length - (rows - 1) * gap) / rows - 0.02;
    const rad = 0.115;
    final n0 = ((2 * r.half) / (2 * rad + 0.01)).floor().clamp(2, 6);
    var i = 0;
    for (var s = 0; s < rows; s++) {
      final xa = r.rear + 0.01 + s * (ll + gap + 0.02 / rows);
      for (var l = 0; l < 3; l++) {
        final count = n0 - l;
        final span = 2 * rad + 0.01;
        for (var k = 0; k < count; k++) {
          final z = (k - (count - 1) / 2) * span;
          final y = floor + 0.003 + rad + l * span * 0.866;
          final shrink = ((i * 7 + 1) % 5) * 0.004;
          final rr = rad - shrink;
          final dx = ((i * 3) % 4) * 0.015;
          i++;
          rod(
            'back.logs',
            Vector3(xa + dx, y - shrink, z),
            Vector3(xa + ll - 0.04 + dx * 0.5, y - shrink, z),
            rr,
            const Fitted(BackAtlas.bark, density: 60),
            sides: 7,
            cap: BackAtlas.logEnd,
            up: _up,
            turn: i * 0.6,
          );
        }
      }
    }
  }

  // --- Room Creator things ---------------------------------------------------

  /// What is set so far: each thing's box (car space).
  final _taken = <(Vector3, Vector3)>[];

  /// What each room thing costs, in triangles.
  static final _costs = <String, int>{};

  /// How high a load may go in a bed (it has no roof).
  static const _bedTop = 0.75;

  /// What the Room Creator's things in one fill may cost at most, in
  /// triangles (about one more car).
  static const _propTriangles = 3200;

  /// Room object [id] turned by [turn] (null: [yaw] about up; 0 faces the
  /// car's right, -pi/2 the back), its box's middle at ([x], [z]) and its
  /// foot on [y] (null: [base]), if it fits there: inside the room,
  /// under the roof, clear of everything set before (unless it stands on
  /// it). [dry]: only finds whether it fits. [clip]: its triangles under that height are left out (hidden
  /// in what it stands in). Returns its box, null if it did not fit.
  (Vector3, Vector3)? prop(
    String name,
    String id,
    double x,
    double z, {
    double yaw = 0,
    Quaternion? turn,
    double? y,
    Map<String, Object?>? state,
    double? clip,
    bool check = true,
    bool dry = false,
  }) {
    final q = turn ?? Quaternion.axisAngle(_up, yaw);
    final (lo, hi) = propBox(id, state: state);
    final mn = Vector3.all(double.infinity);
    final mx = Vector3.all(-double.infinity);
    for (final cx in [lo.x, hi.x]) {
      for (final cy in [lo.y, hi.y]) {
        for (final cz in [lo.z, hi.z]) {
          final v = q.rotated(Vector3(cx, cy, cz));
          mn.setValues(
            math.min(mn.x, v.x),
            math.min(mn.y, v.y),
            math.min(mn.z, v.z),
          );
          mx.setValues(
            math.max(mx.x, v.x),
            math.max(mx.y, v.y),
            math.max(mx.z, v.z),
          );
        }
      }
    }
    final at = Vector3(
      x - (mn.x + mx.x) / 2,
      (y ?? base) + 0.002 - mn.y,
      z - (mn.z + mx.z) / 2,
    );
    final a = at + mn, b = at + mx;
    if (check) {
      if (a.x < r.rear + 0.01 || b.x > r.front - 0.005) return null;
      if (a.z < -r.half + 0.005 || b.z > r.half - 0.005) return null;
      final top = r.bed ? floor + _bedTop : _least(a.x, b.x) - 0.02;
      if (b.y > top) return null;
      for (final (c, d) in _taken) {
        final apart = a.x >= d.x || b.x <= c.x || a.z >= d.z || b.z <= c.z;
        final stacked = a.y >= d.y - 0.004 || b.y <= c.y + 0.004;
        if (!apart && !stacked) return null;
      }
    }
    if (dry) return (a, b);
    // (Within what the fill's room things may cost.)
    final cost = _costs['$id$state'] ??=
        (BackProps()..put('x', id, Vector3.zero(), state: state)).triangles;
    if (clip == null && props.triangles + cost > _propTriangles) return null;
    _taken.add((a, b));
    props.put(name, id, at, turn: q, state: state, clipBelow: clip);
    return (a, b);
  }

  /// [id]'s size turned by [yaw] (along, up, across).
  Vector3 sizeOf(String id, [double yaw = 0, Map<String, Object?>? state]) {
    final (lo, hi) = propBox(id, state: state);
    final q = Quaternion.axisAngle(_up, yaw);
    final mn = Vector3.all(double.infinity);
    final mx = Vector3.all(-double.infinity);
    for (final cx in [lo.x, hi.x]) {
      for (final cz in [lo.z, hi.z]) {
        final v = q.rotated(Vector3(cx, 0, cz));
        mn.setValues(math.min(mn.x, v.x), 0, math.min(mn.z, v.z));
        mx.setValues(math.max(mx.x, v.x), 0, math.max(mx.z, v.z));
      }
    }
    return Vector3(mx.x - mn.x, hi.y - lo.y, mx.z - mn.z);
  }

  /// Turned [yaw] about up after laid on its side (a can, a bottle).
  Quaternion lying(double yaw) =>
      Quaternion.axisAngle(_up, yaw) *
      Quaternion.axisAngle(Vector3(1, 0, 0), math.pi / 2);

  /// Room object [id] as near as it fits to [t] of the way along the
  /// room from the back and [s] of the way across (-1 the left wall, 1
  /// the right), searching out from there, its foot on [y]; null if it
  /// fits nowhere. [dry]: only finds where.
  (Vector3, Vector3)? near(
    String name,
    String id,
    double t,
    double s, {
    double yaw = 0,
    Quaternion? turn,
    Map<String, Object?>? state,
    double? y,
    bool dry = false,
  }) {
    for (final (x, z) in _spots(t, s)) {
      final b = prop(
        name,
        id,
        x,
        z,
        yaw: yaw,
        turn: turn,
        state: state,
        y: y,
        dry: dry,
      );
      if (b != null) return b;
    }
    return null;
  }

  /// Spots on the floor nearest first to [t] of the way along the room
  /// from the back and [s] of the way across.
  List<(double, double)> _spots(double t, double s) {
    const step = 0.025;
    final tx = r.rear + (r.front - r.rear) * t, tz = s * r.half;
    double d((double, double) p) =>
        (p.$1 - tx) * (p.$1 - tx) + (p.$2 - tz) * (p.$2 - tz);
    return [
      for (var x = r.rear; x <= r.front; x += step)
        for (var z = -r.half; z <= r.half; z += step) (x, z),
    ]..sort((a, b) => d(a).compareTo(d(b)));
  }

  /// Room object [top] on [under], as near to [t], [s] as they fit
  /// ([near]): where [top] fits at [under]'s height with [under] fitting
  /// below it. False if they fit nowhere (nothing set).
  bool stack(
    String name,
    String under,
    String top,
    double t,
    double s, {
    double yaw = 0,
  }) {
    final h = base + 0.002 + sizeOf(under, yaw).y;
    for (final (x, z) in _spots(t, s)) {
      if (prop(name, top, x, z, yaw: yaw, y: h, dry: true) == null ||
          prop(name, under, x, z, yaw: yaw, dry: true) == null) {
        continue;
      }
      final below = prop(name, under, x, z, yaw: yaw)!;
      prop(name, top, x, z, yaw: yaw, y: below.$2.y, check: false);
      return true;
    }
    return false;
  }

  /// Trash: a pile of bin bags, cans crushed, open and rolled about, a
  /// bottle on its side, snack wrappers, a fries tray.
  void trash() {
    base = floor;
    const g = 'back.trash';
    // Bin bags where the room is long enough to leave space for the rest
    // (turned a little, else square).
    if (r.length >= 1.2) {
      near(g, 'sfBinBags', 0.35, -0.4, yaw: 0.4) ??
          near(g, 'sfBinBags', 0.35, -0.4);
    }
    for (final (id, turn, t, s) in [
      ('sdCanCrushed', Quaternion.axisAngle(_up, 0.7), 0.8, 0.6),
      ('sdCan', lying(1.1), 0.15, 0.7),
      ('sdCanOpen', Quaternion.axisAngle(_up, 2.0), 0.9, -0.7),
      ('sdCan', lying(-0.4), 0.55, 0.2),
      ('sdCanCrushed', Quaternion.axisAngle(_up, 2.2), 0.3, 0.45),
      ('sdBottle', lying(0.3), 0.7, -0.1),
      ('cnOpenBar', Quaternion.axisAngle(_up, 0.9), 0.6, 0.65),
      ('cnBar', Quaternion.axisAngle(_up, -1.2), 0.1, 0.1),
      ('cnOpenBar', Quaternion.axisAngle(_up, 2.6), 0.85, 0.1),
      ('fdFries', Quaternion.axisAngle(_up, 0.5), 0.45, 0.75),
    ]) {
      near(g, id, t, s, turn: turn);
    }
  }

  /// Old computer gear: a CRT and monitors facing out the back, a carton
  /// of tapes with a box of disks on it, a computer on a storage box,
  /// drives, a console.
  void computers() {
    base = floor;
    const g = 'back.computers';
    const out = -math.pi / 2;
    near(g, 'skCrt', 1, -1, yaw: out);
    // (Square to the back, the way they take the least floor: the model
    // itself stands turned a little.)
    final first = near(g, 'sgMonitor', 1, 1, yaw: out + 0.1);
    stack(g, 'sgTapeBox', 'sgFloppyBox', 0, -1, yaw: out);
    stack(g, 'skBox', 'sgComputer', 0, 1, yaw: out);
    final second = near(g, 'sgMonitor', 0.5, 0, yaw: out + 0.1);
    near(g, 'sgDrive525', 0.3, 0.2, yaw: out + 0.6);
    near(g, 'sgHardDrive', 0.7, -0.3, yaw: 1.2);
    near(g, 'sgHardDrive', 0.2, 0, yaw: -0.5);
    near(g, 'skConsole', 0.7, 0.5, yaw: out + 0.2);
    near(g, 'ctMouse', 0.4, -0.5, yaw: 2.2);
    // No floor left for the second monitor: on top of the first.
    if (second == null && first != null) {
      final (a, b) = first;
      prop(
        g,
        'sgMonitor',
        (a.x + b.x) / 2,
        (a.z + b.z) / 2,
        yaw: out + 0.1,
        y: b.y,
      );
    }
  }

  /// The world's smallest room: carpet and side panels, a poster on each
  /// side, a TV on a box with a console, a beanbag facing it, a lamp, a
  /// plant, books and a mug.
  void tinyRoom() {
    lining(const Fitted(BackAtlas.carpet, density: 40), sides: true);
    const g = 'back.room';
    // Posters on the side panels, at the middle of the wall's height.
    final wallTop = math.min(r.wall, _least(r.rear, r.front)) - 0.04;
    for (final (k, id, t) in [
      (-1.0, 'skPoster_cat', 0.45),
      (1.0, 'skPoster_bolt', 0.6),
    ]) {
      final (lo, hi) = propBox(id);
      final h = hi.y - lo.y;
      if (wallTop - base < h + 0.06) continue;
      final x = r.rear + (r.front - r.rear) * t;
      // (Its back to the panel, a hair off it.)
      props.put(
        g,
        id,
        Vector3(
          x,
          base + (wallTop - base - h) / 2 + 0.03 - lo.y,
          k * (r.half - 0.025 - 0.004 - lo.z),
        ),
        yaw: k < 0 ? 0 : math.pi,
      );
    }
    // The TV at the front, facing back: on a box where the roof is high
    // enough, else on the floor; the console before it.
    const back = -math.pi / 2;
    if (!stack(g, 'skBox', 'skCrt', 1, 1, yaw: back)) {
      near(g, 'skCrt', 1, 1, yaw: back);
    }
    near(g, 'skConsole', 0.7, 0.6, yaw: back);
    // A beanbag at the back, facing the TV (the tallest that fits).
    for (final id in ['skBeanbag', 'skBeanbagCube', 'skBeanbagLeather']) {
      if (near(g, id, 0.25, -0.5, yaw: math.pi / 2) != null) break;
    }
    near(g, 'skConeLamp', 1, -1);
    near(g, 'skPlant', 0, 1);
    near(g, 'vrRecordBin', 0.5, -1, yaw: math.pi / 2);
    near(g, 'books', 0.5, 0.3, yaw: 0.5);
    near(g, 'mug', 0.35, 0.5, yaw: 1.0);
  }

  /// Crates of soda bottles from the Room Creator, two high where there
  /// is room: the top row at the back open (the bottles' necks and caps
  /// out over the rim, the rest of them hidden in the crate), the others
  /// shut; strapped down in a bed.
  void bottleCrates() {
    base = r.bed ? floor : floor;
    const cx = 0.3, cz = 0.22, ch = 0.2, gap = 0.012;
    // (The open ones are shallow, the bottles' labels over their rims.)
    const oh = 0.1;
    final bottle = sizeOf('sdGlass').y;
    final opened = <int>{};
    final nx = ((r.length - 0.02 + gap) / (cx + gap)).floor().clamp(1, 5);
    final nz = ((2 * r.half - 0.02 + gap) / (cz + gap)).floor().clamp(1, 5);
    final x0 = r.front - 0.01 - nx * (cx + gap) + gap;
    final z0 = -(nz * (cz + gap) - gap) / 2;
    // (Two high where the roof leaves room for the necks too.)
    final room = r.bed ? 1.0 : _least(x0, r.front) - base;
    final layers = room > 2 * ch + 0.1 ? 2 : 1;
    const side = Whole(BackAtlas.crate);
    for (var l = 0; l < layers; l++) {
      for (var i = 0; i < nx; i++) {
        for (var k = 0; k < nz; k++) {
          final xa = x0 + i * (cx + gap), za = z0 + k * (cz + gap);
          final ya = base + 0.003 + l * (ch + 0.004);
          // (The open ones: on top, from the back, while the bottles
          // stay within [_propTriangles].)
          final opens =
              l == layers - 1 &&
              props.triangles + 900 < _propTriangles &&
              (r.bed || _least(xa, xa + cx) - 0.02 > ya + 0.012 + bottle);
          if (!opens) {
            box(
              'back.crates',
              xa,
              ya,
              za,
              xa + cx,
              ya + ch,
              za + cz,
              side,
              covers: {'+y': const Whole(BackAtlas.crateTop)},
              skip: {'-y', if (l < layers - 1) '+y'},
            );
            continue;
          }
          opened.add(i);
          openCrate(xa, ya, za, xa + cx, ya + oh, za + cz);
          for (var bx = 0; bx < 3; bx++) {
            for (var bz = 0; bz < 2; bz++) {
              prop(
                'back.bottles',
                'sdGlass',
                xa + 0.06 + bx * 0.09,
                za + 0.06 + bz * 0.1,
                yaw: (bx * 2 + bz) * 0.9,
                y: ya + 0.012,
                clip: ya + oh - 0.004,
                check: false,
              );
            }
          }
        }
      }
    }
    if (r.bed) {
      final top = base + 0.003 + layers * (ch + 0.004);
      for (var i = 0; i < nx; i++) {
        if (opened.contains(i)) continue;
        strap(x0 + i * (cx + gap) + cx / 2, top, -z0);
      }
    }
  }

  /// An open crate from ([x0], [y0], [z0]) to ([x1], [y1], [z1]): its
  /// slatted sides, the rim, and inside its walls and floor.
  void openCrate(
    double x0,
    double y0,
    double z0,
    double x1,
    double y1,
    double z1,
  ) {
    const side = Whole(BackAtlas.crate), t = 0.012;
    box('back.crates', x0, y0, z0, x1, y1, z1, side, skip: {'-y', '+y'});
    final g = f('back.crates');
    final ix0 = x0 + t, ix1 = x1 - t, iz0 = z0 + t, iz1 = z1 - t;
    // The rim.
    for (final (a, b, c, d) in [
      ((x0, z0), (x1, z0), (x1, iz0), (x0, iz0)),
      ((x0, iz1), (x1, iz1), (x1, z1), (x0, z1)),
      ((x0, iz0), (ix0, iz0), (ix0, iz1), (x0, iz1)),
      ((ix1, iz0), (x1, iz0), (x1, iz1), (ix1, iz1)),
    ]) {
      g.face(
        [
          for (final (x, z) in [a, b, c, d]) Vector3(x, y1, z),
        ],
        _dark,
        toward: _up,
      );
    }
    // Inside: the walls facing in, the floor up.
    final yf = y0 + t;
    g.face(
      [
        Vector3(ix0, yf, iz0),
        Vector3(ix1, yf, iz0),
        Vector3(ix1, yf, iz1),
        Vector3(ix0, yf, iz1),
      ],
      _dark,
      toward: _up,
    );
    for (final (a, b, n) in [
      ((ix0, iz0), (ix1, iz0), Vector3(0, 0, 1)),
      ((ix1, iz1), (ix0, iz1), Vector3(0, 0, -1)),
      ((ix0, iz1), (ix0, iz0), Vector3(1, 0, 0)),
      ((ix1, iz0), (ix1, iz1), Vector3(-1, 0, 0)),
    ]) {
      g.face(
        [
          Vector3(a.$1, yf, a.$2),
          Vector3(b.$1, yf, b.$2),
          Vector3(b.$1, y1, b.$2),
          Vector3(a.$1, y1, a.$2),
        ],
        side,
        toward: n,
      );
    }
  }

  /// A little bar along the left side: a counter (boards in front, a
  /// dark wood top with a chrome edge), a dark panel behind it, bottles
  /// on a shelf (or the counter, under a low roof), a glass, two taps
  /// over a drip tray, bulbs hung from the roof, a stool where there is
  /// room.
  void bar() {
    lining(const Fitted(BackAtlas.boards, density: 48));
    const g = 'back.bar';
    const depth = 0.3;
    final x0 = r.rear + 0.04;
    final x1 = math.min(r.front - 0.02, x0 + 1.2);
    final roof = _least(x0, x1);
    final h = math.min(0.62, roof - base - 0.28);
    final z0 = -r.half, z1 = -r.half + depth;
    final yt = base + h;
    box(
      g,
      x0,
      base + 0.002,
      z0 + 0.003,
      x1,
      yt - 0.03,
      z1,
      _dark,
      covers: {'+z': const Fitted(BackAtlas.counterFront, density: 60)},
      skip: {'-y', '-z', '+y'},
    );
    box(
      g,
      x0 - 0.012,
      yt - 0.03,
      z0 + 0.003,
      x1 + 0.012,
      yt,
      z1 + 0.025,
      const Fitted(BackAtlas.counterTop, density: 64),
      skip: {'-z'},
    );
    _taken.add((
      Vector3(x0 - 0.02, base, z0),
      Vector3(x1 + 0.02, yt, z1 + 0.03),
    ));
    // The panel behind, up from the counter.
    final panelTop = math.min(roof - 0.04, yt + 0.42);
    box(
      g,
      x0,
      yt,
      z0 + 0.003,
      x1,
      panelTop,
      z0 + 0.013,
      const Fitted(BackAtlas.shelfBack, density: 50),
      skip: {'-z', '-y'},
    );
    // Bottles: on a shelf on the panel where there is room over them,
    // else along the back of the counter.
    final (bl, bh) = propBox('sdGlass');
    final tall = bh.y - bl.y;
    final shelfY = yt + 0.2;
    final shelf = panelTop - shelfY > tall + 0.03;
    final by = shelf ? shelfY + 0.018 : yt;
    if (shelf) {
      box(
        g,
        x0 + 0.04,
        shelfY,
        z0 + 0.013,
        x1 - 0.04,
        shelfY + 0.018,
        z0 + 0.12,
        const Fitted(BackAtlas.counterTop, density: 64),
      );
    }
    final n = ((x1 - x0 - 0.1) / 0.16).floor().clamp(1, 3);
    for (var i = 0; i < n; i++) {
      final x = x0 + 0.1 + i * 0.16;
      prop(
        'back.bottles',
        i.isOdd ? 'sdBottle' : 'sdGlass',
        x,
        z0 + 0.07,
        yaw: i * 1.3,
        y: by,
        check: false,
      );
    }
    // The taps over their drip tray, and a glass by them.
    final tx = (x0 + x1) / 2 + 0.12;
    box(
      g,
      tx - 0.09,
      yt,
      z0 + 0.12,
      tx + 0.09,
      yt + 0.02,
      z0 + 0.22,
      _chrome,
      skip: {'-y'},
    );
    for (final dx in [-0.045, 0.045]) {
      f(g).bar(
        Vector3(tx + dx, yt + 0.02, z0 + 0.16),
        Vector3(tx + dx, yt + 0.2, z0 + 0.16),
        0.022,
        _chrome,
        open: 'first',
      );
      f(g).bar(
        Vector3(tx + dx, yt + 0.19, z0 + 0.16),
        Vector3(tx + dx, yt + 0.17, z0 + 0.22),
        0.016,
        _chrome,
        open: 'first',
      );
      box(
        g,
        tx + dx - 0.012,
        yt + 0.2,
        z0 + 0.148,
        tx + dx + 0.012,
        yt + 0.26,
        z0 + 0.172,
        _dark,
        skip: {'-y'},
      );
    }
    prop(
      'back.glasses',
      'fdDrink',
      tx - 0.22,
      z0 + 0.2,
      yaw: 0.4,
      y: yt,
      check: false,
    );
    // Bulbs hung from the roof over the counter.
    for (var i = 0; i < 3; i++) {
      final x = x0 + (x1 - x0) * (i + 0.5) / 3;
      final top = r.top(x) + 0.03;
      final drop = math.min(0.16, top - panelTop - 0.06);
      if (drop < 0.05) continue;
      final z = z0 + 0.2;
      f('back.lights').bar(
        Vector3(x, top, z),
        Vector3(x, top - drop, z),
        0.006,
        const Fitted(BackAtlas.wire),
        open: 'both',
      );
      final y = top - drop - 0.014;
      box(
        'light.fairy',
        x - 0.014,
        y - 0.014,
        z - 0.014,
        x + 0.014,
        y + 0.014,
        z + 0.014,
        const Whole(BackAtlas.bulb),
        skip: {'+y'},
        lamp: true,
      );
    }
    // A stool before it.
    near('back.stool', 'skStool', 0.45, (z1 + 0.22) / r.half);
  }

  /// A tarp strapped flat over the bed: lumpy over the load under it,
  /// over the rails and the tailgate and down their outsides, roped to
  /// the hooks under them, two straps across.
  void tarp() {
    base = floor;
    final g = f('back.tarp');
    const cover = Fitted(BackAtlas.tarp, density: 40);
    // (The bed's sides and tailgate are about 3 cm thick: the tarp hangs
    // just outside them.)
    final zOut = r.half + 0.055, xOut = r.rear - 0.06;
    final xf = r.front + 0.01;
    const nx = 8, nz = 6;
    final rim = r.wall + 0.015;
    double lump(double u, double v) {
      // (High over the load, down to the rails at the edges.)
      final e = math.sin(math.pi * u) * math.sin(math.pi * v);
      final w = 0.8 + 0.2 * math.sin(u * 4.1 + 1.3) * math.sin(v * 3.3 + 0.4);
      return rim + 0.12 * math.pow(e, 0.7) * w;
    }

    final rows = [
      for (var i = 0; i <= nx; i++)
        [
          for (var k = 0; k <= nz; k++)
            Vector3(
              xOut + (xf - xOut) * i / nx,
              (i == 0 || k == 0 || k == nz) ? rim : lump(i / nx, k / nz),
              -zOut + 2 * zOut * k / nz,
            ),
        ],
    ];
    for (var i = 0; i < nx; i++) {
      for (var k = 0; k < nz; k++) {
        final q = [
          rows[i][k],
          rows[i + 1][k],
          rows[i + 1][k + 1],
          rows[i][k + 1],
        ];
        final n = (q[2] - q[0]).cross(q[1] - q[3]);
        g.face(q, cover, toward: n.y < 0 ? -n : n);
      }
    }
    // Down the sides and over the tailgate.
    final low = r.wall - 0.1;
    for (var i = 0; i < nx; i++) {
      for (final k in [0, nz]) {
        final a = rows[i][k], b = rows[i + 1][k];
        g.face(
          [a, b, Vector3(b.x, low, b.z), Vector3(a.x, low, a.z)],
          cover,
          toward: Vector3(0, 0, k == 0 ? -1 : 1),
        );
      }
    }
    for (var k = 0; k < nz; k++) {
      final a = rows[0][k], b = rows[0][k + 1];
      g.face(
        [a, b, Vector3(b.x, low, b.z), Vector3(a.x, low, a.z)],
        cover,
        toward: Vector3(-1, 0, 0),
      );
    }
    // Ropes from the hem to the hooks under the rails, zigzag.
    const rope = Fitted(BackAtlas.rope);
    for (final k in [1.0, -1.0]) {
      // (Flat against the side: the body's width is close.)
      final z = k * (zOut + 0.0015);
      for (var i = 0; i < 5; i++) {
        final xa = xOut + 0.12 + i * (xf - xOut - 0.24) / 4;
        final xb = xa + (i.isEven ? 0.14 : -0.14);
        if (xb < xOut + 0.04 || xb > xf - 0.04) continue;
        strip(
          'back.ropes',
          Vector3(xa, low + 0.01, z),
          Vector3(xb, r.floor + 0.03, z),
          Vector3(0, 0, k),
          0.012,
          0.002,
          rope,
        );
      }
    }
    // Two straps across over it.
    for (final t in [0.3, 0.7]) {
      final i = (t * nx).round();
      for (var k = 0; k < nz; k++) {
        final a = rows[i][k] + Vector3(0, 0.006, 0);
        final b = rows[i][k + 1] + Vector3(0, 0.006, 0);
        strip(
          'back.straps',
          a,
          b,
          (b - a).cross(Vector3(1, 0, 0)).normalized() *
              ((b - a).cross(Vector3(1, 0, 0)).y < 0 ? -1.0 : 1.0),
          0.04,
          0.003,
          const Fitted(BackAtlas.strap, density: 50),
        );
      }
    }
  }

  /// A tall cover on a frame over the bed (as high as the guard over the
  /// cab and a little more): its sides down over the bed's, a front
  /// behind the guard, a back with a clear window, roped down along the
  /// sides.
  void canopy() {
    base = floor;
    final g = f('back.canopy');
    const cover = Fitted(BackAtlas.tarp, density: 32);
    final zOut = r.half + 0.055, xOut = r.rear - 0.06;
    final xf = r.front + 0.008;
    final top = (r.guard?.$2 ?? r.wall + 0.7) + 0.08;
    final low = r.wall - 0.08;
    const bevel = 0.06;
    // The sides.
    for (final k in [1.0, -1.0]) {
      final z = k * zOut;
      g.face(
        [
          Vector3(xOut, low, z),
          Vector3(xf, low, z),
          Vector3(xf, top - bevel, z),
          Vector3(xOut, top - bevel, z),
        ],
        cover,
        toward: Vector3(0, 0, k),
      );
    }
    // The top: sagging a little between the frame's hoops, which show
    // as ridges.
    final bays = math.max(2, ((xf - xOut) / 0.42).round());
    const sag = 0.04;
    final xs = [
      for (var i = 0; i <= bays * 2; i++) xOut + (xf - xOut) * i / (bays * 2),
    ];
    for (var i = 0; i + 1 < xs.length; i++) {
      final ya = i.isOdd ? top - sag : top, yb = i.isOdd ? top : top - sag;
      final za = zOut - bevel - (i.isOdd ? 0.02 : 0);
      final zb = zOut - bevel - (i.isOdd ? 0 : 0.02);
      final q = [
        Vector3(xs[i], ya, -za),
        Vector3(xs[i + 1], yb, -zb),
        Vector3(xs[i + 1], yb, zb),
        Vector3(xs[i], ya, za),
      ];
      final n = (q[1] - q[0]).cross(q[3] - q[0]);
      g.face(q, cover, toward: n.y < 0 ? -n : n);
      // The bevel's edge follows it down to the sides.
      for (final k in [1.0, -1.0]) {
        final e = [
          Vector3(xs[i], ya, k * za),
          Vector3(xs[i + 1], yb, k * zb),
          Vector3(xs[i + 1], top - bevel, k * zOut),
          Vector3(xs[i], top - bevel, k * zOut),
        ];
        g.face(e, cover, toward: Vector3(0, 1, k).normalized());
      }
    }
    // The front and the back, with the bevel's corners.
    for (final (x, way) in [(xf, 1.0), (xOut, -1.0)]) {
      g.face(
        [
          Vector3(x, x == xf ? r.wall : low, -zOut),
          Vector3(x, x == xf ? r.wall : low, zOut),
          Vector3(x, top - bevel, zOut),
          Vector3(x, top, zOut - bevel),
          Vector3(x, top, -(zOut - bevel)),
          Vector3(x, top - bevel, -zOut),
        ],
        cover,
        toward: Vector3(way, 0, 0),
      );
    }
    // The back's clear window.
    final wy = top - 0.36, wz = 0.24;
    g.face(
      [
        Vector3(xOut - 0.004, wy, -wz),
        Vector3(xOut - 0.004, wy, wz),
        Vector3(xOut - 0.004, wy + 0.3, wz),
        Vector3(xOut - 0.004, wy + 0.3, -wz),
      ],
      const Whole(BackAtlas.tarpWindow),
      toward: Vector3(-1, 0, 0),
    );
    // Ropes zigzag down the sides to the hooks, and across the back.
    const rope = Fitted(BackAtlas.rope);
    for (final k in [1.0, -1.0]) {
      // (Flat against the side: the body's width is close.)
      final z = k * (zOut + 0.0015);
      for (var i = 0; i < 6; i++) {
        final xa = xOut + 0.1 + i * (xf - xOut - 0.2) / 5;
        final xb = xa + (i.isEven ? 0.16 : -0.16);
        if (xb < xOut + 0.04 || xb > xf - 0.04) continue;
        strip(
          'back.ropes',
          Vector3(xa, low + 0.02, z),
          Vector3(xb, r.floor + 0.03, z),
          Vector3(0, 0, k),
          0.012,
          0.002,
          rope,
        );
      }
    }
    for (final z in [-0.45, 0.45]) {
      f('back.ropes').bar(
        Vector3(xOut - 0.006, low + 0.02, z * zOut),
        Vector3(xOut - 0.006, r.floor + 0.03, z * zOut + 0.12),
        0.008,
        rope,
      );
    }
  }
}
