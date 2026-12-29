/// The engine bay and the underside, built. Every part is made from the
/// body's mounts alone: the engine and its dress-up from the engine
/// bay's box (drawn for the Hot Hatch's bay and made smaller where a
/// box is: [bayScale]), a front-mount intercooler from the grille's
/// opening too, and what hangs under the floor from the floor's
/// outline, the arches and the exhaust's cut-out ([UnderPlan]).
///
/// Nothing in the bay can be seen while its cover is shut (it is a
/// closed box: floor, walls, bulkhead, slam panel), so its pieces are
/// marked [CarPiece.bay]: a car in a scene hides them until the bonnet
/// (or the engine cover) is open, and they are counted by themselves
/// (`CarModel.bayTriangleCount`).
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import '../geometry.dart';
import '../model.dart';
import '../mounts.dart';
import '../paint/cabin_page.dart';
import '../paint/page.dart';
import 'engine.dart';
import 'kit.dart';
import 'kit_build.dart' show centrePairs;
import 'wheels.dart';

typedef _A = EngineAtlas;

const _iron = Fitted(_A.iron), _alloy = Fitted(_A.alloy);
const _camSide = Fitted(_A.camSide), _rubber = Fitted(_A.rubber);
const _plastic = Fitted(_A.plastic), _core = Fitted(_A.core);
const _heat = Fitted(_A.heat), _polished = Fitted(_A.polished);
const _cooler = Fitted(_A.cooler), _motor = Fitted(_A.motor);
const _cable = Fitted(_A.cable), _lead = Fitted(_A.lead);
const _tank = Fitted(_A.tank), _silencer = Fitted(_A.silencer);
const _skid = Fitted(_A.skid), _chassis = Fitted(_A.chassis);
const _pack = Fitted(_A.pack);

/// How far a part stands off the face it sits on (more than the sort
/// slack).
const _sit = 0.0006;

/// The engine bay's and the underside's pieces for [s] on a body with
/// the mounts [m], in the body's own space (it is lifted with the
/// body). [wheels]: the wheels it stands on (the arms reach them);
/// [kit]: its exhaust tip (the run joins it); [modelled]: the body
/// draws its own tail pipe.
List<CarPiece> buildEngine(
  EngineSpec s,
  CarMounts m, {
  required WheelSpec wheels,
  KitSpec kit = const KitSpec(),
  bool modelled = false,
}) {
  final b = _Build(s, m, wheels, kit, modelled);
  b.bay();
  b.under();
  return b.finish();
}

/// Where the exhaust run meets [k]'s tip on [m]: the point, the way the
/// gas goes there, and how far the pipe goes on into the tip (below 0:
/// it stops short of a closed end). Null: no cut-out.
/// Where a tail pipe's tip comes out on a body with [m]: the middle of
/// its mouth, the way the gas goes, and the stock tip's radius (under a
/// bumper of the kit's own: hung below it). Null: no cut-out.
({Vector3 at, Vector3 way, double r})? tailPipeAt(CarMounts m) {
  final mount =
      m.find(MountKind.exhaust, CarSide.left) ??
      m.find(MountKind.exhaust, CarSide.right) ??
      m.find(MountKind.exhaust);
  if (mount is! PointMount) return null;
  final r = mount.size / 2;
  final tailB = m.find(MountKind.bumperR);
  final at = tailB is BumperMount && tailB.own
      ? Vector3(
          mount.at.x,
          math.min(mount.at.y, tailB.sections.first.y - 1.4 * r - 0.006),
          mount.at.z,
        )
      : mount.at;
  return (at: at, way: mount.facing.normalized(), r: r);
}

(Vector3 at, Vector3 way, double into)? exhaustInlet(
  KitSpec k,
  CarMounts m, {
  bool modelled = false,
}) {
  final mount =
      m.find(MountKind.exhaust, CarSide.left) ??
      m.find(MountKind.exhaust, CarSide.right) ??
      m.find(MountKind.exhaust);
  if (mount is! PointMount) return null;
  final d = mount.facing.normalized();
  final tailB = m.find(MountKind.bumperR);
  final at = tailPipeAt(m)!.at;
  switch (k.exhaust) {
    case Exhaust.stock:
      // (A grey box draws no stock tip: the run ends in a plain cut.)
      return modelled ? (at - d * 0.17, d, 0.012) : (at - d * 0.03, d, 0.0);
    case Exhaust.singleRound ||
        Exhaust.oval ||
        Exhaust.takeyariCross ||
        Exhaust.takeyariOrgan ||
        Exhaust.takeyariSingle:
      return (at - d * 0.16, d, 0.012);
    case Exhaust.centre:
      // (Into a tip of the pair on the run's own side: under a rear
      // engine the middle is the gearbox's.)
      final rb = m.find(MountKind.bumperR);
      final half = rb is BumperMount ? rb.sections.first.half : 0.5;
      // (Into the pair's outer tip, as into a single tip.)
      final r = tailPipeAt(m)!.r;
      final z = at.z.sign * (centrePairs * half + r + 0.003);
      final c = Vector3(at.x, at.y, z);
      return (c - d * 0.16, d, 0.012);
    case Exhaust.twin ||
        Exhaust.quad ||
        Exhaust.takeyari ||
        Exhaust.takeyariTall ||
        Exhaust.takeyariRoof:
      return (at - d * 0.16, d, -0.045);
    case Exhaust.sideExit || Exhaust.sidePipes:
      final sill = m.find(MountKind.sill, mount.side);
      if (sill is! LineMount) return null;
      final out = sill.outward.normalized();
      final along = (sill.line.last - sill.line.first).normalized();
      final c =
          sill.line.last -
          along * 0.1 +
          Vector3(0, sill.groundHeight - 0.036 - sill.line.last.y, 0);
      final way = (out + along * 0.35).normalized();
      return (c - way * 0.14, way, 0.012);
    case Exhaust.highExit || Exhaust.takeyariZigzag:
      ArchMount? arch;
      for (final a in m.arches) {
        if (a.axle == Axle.rear && a.side == mount.side) arch = a;
      }
      if (arch == null) return null;
      final side = arch.side.sign;
      const rr = 0.027, t = 2 * rr;
      final x = arch.hub.x + d.x.sign * (arch.archRadius + 0.05);
      var zBody = arch.hub.z.abs() + arch.maxWheelWidth / 2, yb = at.y;
      if (tailB is BumperMount) {
        final xf = x - d.x.sign * t / 2;
        zBody = 0;
        for (final sec in tailB.sections) {
          final cx = tailB.outward.x.sign * sec.out;
          final kk = (sec.end.x - cx).abs() < 1e-6
              ? 0.0
              : ((sec.end.x - xf) / (sec.end.x - cx)).clamp(0.0, 1.0);
          zBody = math.max(zBody, sec.end.z + (sec.half - sec.end.z) * kk);
        }
        yb = tailB.sections.first.y - flushGap - t / 2;
      }
      final z0 = zBody + 0.018 + rr;
      return (Vector3(x, yb, side * (z0 - 0.2)), Vector3(0, 0, side), -0.002);
  }
}

class _Build {
  _Build(this.s, this.m, this.w, this.kit, this.modelled);

  final EngineSpec s;
  final CarMounts m;
  final WheelSpec w;
  final KitSpec kit;
  final bool modelled;

  final _facets = <String, Facets>{};
  final _bayed = <String>{}, _body = <String>{};

  /// A piece on the engine's tiles. [bay]: in the engine bay; [body]:
  /// on the body's page (a spare wheel wears the wheels' tiles).
  Facets f(String name, {bool bay = false, bool body = false}) {
    if (bay) _bayed.add(name);
    if (body) _body.add(name);
    return _facets[name] ??= Facets(
      page: (body ? pageTexels : cabinTexels).toDouble(),
    );
  }

  List<CarPiece> finish() => [
    for (final e in _facets.entries)
      if (!e.value.isEmpty)
        CarPiece(
          e.key,
          e.value.build(),
          engine: !_body.contains(e.key),
          bay: _bayed.contains(e.key),
        ),
  ];

  // --- Shapes ---------------------------------------------------------------

  /// A tube of [n] sides and radius [r] along [path], mitred at its
  /// corners; its ends closed where asked.
  void tube(
    Facets f,
    List<Vector3> path,
    double r,
    Cover cover, {
    int n = 4,
    bool capStart = false,
    bool capEnd = false,
    double turn = 0,
  }) {
    final rings = <List<Vector3>>[];
    Vector3 dir(int i) => (path[i + 1] - path[i]).normalized();
    Vector3? u;
    for (var i = 0; i < path.length; i++) {
      final tin = i > 0 ? dir(i - 1) : dir(i);
      final tout = i + 1 < path.length ? dir(i) : tin;
      var t = tin + tout;
      t = t.length < 1e-6 ? tout : t.normalized();
      // The frame carried along the path.
      var ref = u ?? (t.y.abs() > 0.9 ? Vector3(1, 0, 0) : Vector3(0, 1, 0));
      ref = ref - t * ref.dot(t);
      if (ref.length < 1e-6) ref = t.cross(Vector3(0, 0, 1));
      u = ref.normalized();
      final v = t.cross(u);
      // Wider across a corner, so the tube keeps its size round it.
      final bend = tout - tin;
      final stretch = bend.length < 1e-6
          ? 0.0
          : 1 / math.max(0.5, tin.dot(t)) - 1;
      final across = bend.length < 1e-6 ? Vector3.zero() : bend.normalized();
      rings.add([
        for (var k = 0; k < n; k++)
          () {
            final a = turn + (k + 0.5) * 2 * math.pi / n;
            final o = u! * (r * math.cos(a)) + v * (r * math.sin(a));
            return path[i] + o + across * (o.dot(across) * stretch);
          }(),
      ]);
    }
    final open = capStart
        ? (capEnd ? '' : 'last')
        : (capEnd ? 'first' : 'both');
    f.loft(rings, cover, open: open);
  }

  /// A prism of [n] sides round the line from [a] to [b]: [rx] across
  /// ([side]) and [ry] the other way. Its ends closed with [capA] and
  /// [capB] (null: left open).
  void prism(
    Facets f,
    Vector3 a,
    Vector3 b,
    double rx,
    double ry,
    Cover cover, {
    int n = 8,
    Cover? capA,
    Cover? capB,
    Vector3? side,
    double taper = 1,
  }) {
    final d = (b - a).normalized();
    var sx = side ?? (d.y.abs() > 0.9 ? Vector3(1, 0, 0) : Vector3(0, 1, 0));
    sx = (sx - d * sx.dot(d)).normalized();
    final sy = d.cross(sx);
    List<Vector3> ring(Vector3 c, double k) => [
      for (var i = 0; i < n; i++)
        c +
            sx * (rx * k * math.cos((i + 0.5) * 2 * math.pi / n)) +
            sy * (ry * k * math.sin((i + 0.5) * 2 * math.pi / n)),
    ];
    final ra = ring(a, 1), rb = ring(b, taper);
    f.loft([ra, rb], cover, open: 'both');
    if (capA != null) f.face(ra, capA, toward: a - b);
    if (capB != null) f.face(rb, capB, toward: b - a);
  }

  /// [tex] laid flat over a round face at [c], [r] across.
  Cover disc(Tex tex, Vector3 c, Vector3 ex, Vector3 ey, double r) => Mapped(
    (p) => tex.at(
      0.5 + (p - c).dot(ex) / (2 * r),
      0.5 + (p - c).dot(ey) / (2 * r),
    ),
  );

  /// A rectangle's corners in the plane across [axis] at [at]: (a0..a1)
  /// by (b0..b1).
  List<Vector3> rect(
    Vector3 Function(double a, double b) p,
    double a0,
    double a1,
    double b0,
    double b1,
  ) => [p(a0, b0), p(a1, b0), p(a1, b1), p(a0, b1)];

  // --- The engine bay ---------------------------------------------------------

  void bay() {
    final box = m.find(MountKind.engineBay);
    if (box is! BoxMount) return;
    final k = bayScale(box);
    final x0 = box.min.x + (box.size.x - bayLength * k) / 2;
    final y0 = box.min.y + _sit;
    final zc = (box.min.z + box.max.z) / 2;
    final front = box.place == EnginePlace.front;
    // A point of the bay: [u] forward from its back, [y] up from its
    // floor, [z] across (as drawn for the Hot Hatch's bay).
    Vector3 p(double u, double y, double z) =>
        Vector3(x0 + u * k, y0 + y * k, zc + z * k);
    double sz(double v) => v * k;
    Facets part(String name) => f('engine.$name', bay: true);
    final e = s.engine;
    final four = e.cylinders == 4;
    // The engine's ends across the car (the belts' end, the gearbox's).
    final zA = four ? -0.33 : -0.30, zB = four ? 0.13 : 0.06;

    // What every bay has: the battery, the bottles, and in a front bay
    // the strut towers and the radiator.
    final small = s.battery == CarBattery.race;
    final bat = part('battery');
    final (b0, b1) = small
        ? (p(0.48, 0, -0.46), p(0.58, 0.13, -0.36))
        : (p(0.45, 0, -0.47), p(0.6, 0.2, -0.33));
    bat.box(
      b0,
      b1,
      _plastic,
      skip: {'-y'},
      covers: {'+y': const Whole(_A.battery)},
    );
    if (small) {
      // Its clamp: a polished strap over the top.
      bat.box(
        p(0.52, 0.13 + _sit, -0.468),
        p(0.54, 0.142, -0.352),
        _polished,
        skip: {'-y'},
      );
    }
    final bottles = part('bottles');
    for (final (lo, hi, washer) in [
      (p(0.02, 0.06, -0.46), p(0.085, 0.22, -0.34), false),
      (p(0.02, 0.03, 0.33), p(0.085, 0.2, 0.46), true),
    ]) {
      final side = Whole(
        Tex(_A.bottle.x + (washer ? 8 : 0), _A.bottle.y, 8, 16),
      );
      final cap = Whole(Tex(_A.bottle.x + (washer ? 8 : 0), _A.bottle.y, 8, 2));
      bottles.box(lo, hi, side, covers: {'+y': cap, '-y': cap});
    }
    if (front) {
      final towers = part('towers');
      for (final side in [1.0, -1.0]) {
        towers.box(
          p(0.11, 0.18, side * 0.375),
          p(0.225, 0.297, side * (0.485 - _sit)),
          _plastic,
          skip: {'-y', side > 0 ? '+z' : '-z'},
        );
        // The strut's top: a domed cap with its nuts.
        final c = p(0.1675, 0.297 + _sit, side * 0.43);
        prism(
          towers,
          c,
          c + Vector3(0, sz(0.026), 0),
          sz(0.042),
          sz(0.042),
          _alloy,
          n: 6,
          capB: disc(
            _A.pulley,
            c,
            Vector3(1, 0, 0),
            Vector3(0, 0, 1),
            sz(0.042),
          ),
          taper: 0.8,
        );
      }
      if (s.brace == StrutBrace.bar) {
        final brace = part('brace');
        for (final side in [1.0, -1.0]) {
          brace.box(
            p(0.13, 0.3243, side * 0.385),
            p(0.205, 0.3284, side * 0.475),
            _polished,
          );
        }
        brace.box(p(0.152, 0.329, -0.44), p(0.183, 0.352, 0.44), _polished);
      }
      // The radiator: its core, its tanks, a fan behind it, a cap.
      final race = s.radiator == Radiator.race;
      final rad = part('radiator');
      final ru = race ? 0.578 : 0.585;
      rad.box(
        p(ru, 0.03, -0.3),
        p(0.61, 0.3, 0.18),
        race ? _polished : _plastic,
        covers: {'+x': _core, '-x': race ? _core : const Whole(_A.fan)},
      );
      final cap = p((ru + 0.61) / 2, 0.3 + _sit, 0.14);
      prism(
        rad,
        cap,
        cap + Vector3(0, sz(0.014), 0),
        sz(0.017),
        sz(0.017),
        _polished,
        n: 6,
        capB: const Fitted(_A.radCap),
      );
    }

    if (e.isElectric) {
      _motor3(part, p, sz);
      return;
    }

    // The block, the head, the gearbox.
    final eng = part('block');
    eng.box(p(0.2, 0, zA), p(0.42, 0.2, zB), _iron, skip: {'-y'});
    eng.box(p(0.19, 0.2 + _sit, zA), p(0.43, 0.27, zB), _alloy, skip: {'-y'});
    Vector3 g(double z, double u, double y) => p(u, y, z);
    final gEnd = zB + 0.28;
    eng.loft(
      [
        rect((a, b) => g(zB + 0.004, a, b), 0.205, 0.415, 0.01, 0.2),
        rect((a, b) => g(zB + 0.1, a, b), 0.23, 0.39, 0.01, 0.17),
        rect((a, b) => g(gEnd, a, b), 0.26, 0.36, 0.02, 0.13),
      ],
      _alloy,
      open: 'first',
    );

    // Belts and pulleys at the other end: the crank's pulley, the
    // alternator and its pulley, the belt's two runs, a cover over the
    // cam belt.
    final belts = part('belts');
    belts.box(
      p(0.215, 0.17, zA - 0.028),
      p(0.405, 0.268, zA - _sit),
      _plastic,
      skip: {'+z'},
    );
    final ex = Vector3(1, 0, 0), ey = Vector3(0, 1, 0);
    void pulley(double u, double y, double r, double z0, double z1) {
      final a = p(u, y, z0), b = p(u, y, z1);
      prism(
        belts,
        a,
        b,
        sz(r),
        sz(r),
        _iron,
        capB: disc(_A.pulley, b, ex, ey, sz(r)),
        side: ex,
      );
    }

    pulley(0.31, 0.055, 0.045, zA - _sit, zA - 0.03);
    final alt0 = p(0.15, 0.15, zA + 0.09), alt1 = p(0.15, 0.15, zA + 0.01);
    prism(
      belts,
      alt0,
      alt1,
      sz(0.04),
      sz(0.04),
      _alloy,
      capA: _alloy,
      capB: _alloy,
      side: ex,
    );
    pulley(0.15, 0.15, 0.028, zA + 0.01 - _sit, zA - 0.028);
    for (final (ua, ya, yb) in [(0.31, 0.107, 0.185), (0.258, 0.055, 0.115)]) {
      belts.bar(
        p(ua, ya, zA - 0.016),
        p(0.15, yb, zA - 0.016),
        sz(0.008),
        _rubber,
      );
    }

    // The cam cover in its colour, the oil cap on it, the leads from the
    // plugs along it to the coil pack at the gearbox's end.
    final cover = part('cover');
    final zc0 = zA + 0.012, zc1 = zB - 0.05;
    List<Vector3> at(double u0, double u1, double y) => [
      p(u0, y, zc0),
      p(u1, y, zc0),
      p(u1, y, zc1),
      p(u0, y, zc1),
    ];
    List<Vector3> inset(double u0, double u1, double y, double by) => [
      p(u0 + by, y, zc0 + by),
      p(u1 - by, y, zc0 + by),
      p(u1 - by, y, zc1 - by),
      p(u0 + by, y, zc1 - by),
    ];
    const base = 0.27 + _sit;
    final lanes = four
        ? const [0.287, 0.303, 0.319, 0.335]
        : (e.twinCam
              ? const [0.293, 0.311, 0.329]
              : const [0.275, 0.291, 0.307]);
    final double plugY, runY, capU, capY;
    if (e.twinCam) {
      // Two humps, the plugs in the valley between them.
      for (final (u0, u1) in [(0.21, 0.275), (0.347, 0.41)]) {
        cover.loft(
          [at(u0, u1, base), at(u0, u1, 0.322), inset(u0, u1, 0.335, 0.012)],
          _camSide,
          cap: Whole(Tex(_A.cam.x, _A.cam.y, 32, 8)),
          open: 'first',
        );
      }
      cover.box(
        p(0.275, base, zc0),
        p(0.347, 0.3, zc1),
        _camSide,
        skip: {'-y', '-x', '+x'},
      );
      plugY = 0.3 + _sit;
      runY = 0.318;
      capU = 0.3785;
      capY = 0.335 + _sit;
    } else {
      cover.loft(
        [
          at(0.235, 0.385, base),
          at(0.235, 0.385, 0.315),
          inset(0.235, 0.385, 0.33, 0.015),
        ],
        _camSide,
        cap: const Whole(_A.cam),
        open: 'first',
      );
      plugY = 0.33 + _sit;
      runY = 0.342;
      capU = 0.345;
      capY = 0.33 + _sit;
    }
    final oil = p(capU, capY, zc0 + (e.twinCam ? 0.06 : 0.05));
    prism(
      cover,
      oil,
      oil + Vector3(0, sz(0.015), 0),
      sz(0.02),
      sz(0.02),
      _plastic,
      n: 6,
      capB: const Fitted(_A.oilCap),
    );
    final leads = part('leads');
    final packZ0 = zB - 0.044, packZ1 = zB - 0.004;
    leads.box(
      p(0.262, base, packZ0),
      p(0.352, runY + 0.016, packZ1),
      _plastic,
      skip: {'-y'},
    );
    final n = e.cylinders;
    for (var i = 0; i < n; i++) {
      final z = zc0 + 0.045 + (zc1 - zc0 - 0.09) * i / (n - 1);
      tube(
        leads,
        [
          p(lanes[i], plugY, z),
          p(lanes[i], runY, z),
          p(lanes[i], runY, packZ0 - 0.003),
        ],
        sz(0.0065),
        _lead,
        turn: math.pi / 4,
      );
    }

    // The inlet side, behind the head: a plenum on its runners, the
    // throttle at its end.
    final intake = part('intake');
    final pl0 = zA + 0.1, pl1 = zB - 0.06;
    intake.box(p(0.085, 0.19, pl0), p(0.145, 0.27, pl1), _alloy);
    for (var i = 0; i < n; i++) {
      final z = pl0 + 0.03 + (pl1 - pl0 - 0.06) * i / (n - 1);
      intake.box(
        p(0.145 + _sit, 0.22, z - 0.015),
        p(0.19 - _sit, 0.25, z + 0.015),
        _alloy,
        skip: {'-x', '+x'},
      );
    }
    prism(
      intake,
      p(0.115, 0.23, pl1 + _sit),
      p(0.115, 0.23, zB - 0.02),
      sz(0.026),
      sz(0.026),
      _alloy,
      n: 6,
      capB: _plastic,
      side: ex,
    );
    final throttle = p(0.115, 0.23, zB - 0.017);

    // The exhaust side, ahead of it: the manifold under its shield, the
    // pipe down through the floor.
    final hot = part('manifold');
    hot.box(
      p(0.43 + _sit, 0.1, zA + 0.04),
      p(0.462, 0.262, zB - 0.04),
      _heat,
      skip: {'-x'},
    );
    // The thermostat on the head's end, and the top hose from the
    // radiator.
    hot.box(
      p(0.43 + _sit, 0.2, zA + 0.004),
      p(0.455, 0.25, zA + 0.035),
      _alloy,
      skip: {'-x'},
    );
    if (front) {
      tube(
        part('radiator'),
        [p(0.582, 0.27, -0.285), p(0.458, 0.228, zA + 0.02)],
        sz(0.015),
        _rubber,
      );
    }

    final zr = math.min(zB + 0.26, 0.33);
    if (!e.turbo) {
      final zm = (zA + zB) / 2;
      hot.box(
        p(0.432, 0, zm - 0.02),
        p(0.462, 0.1 - _sit, zm + 0.02),
        _heat,
        skip: {'-y', '+y'},
      );
      // The air box (or a pod filter) on a hose to the throttle.
      tube(
        intake,
        [
          throttle,
          p(0.115, 0.25, math.min(zB + 0.2, 0.3)),
          p(0.3, 0.25, zr),
          p(s.intake == Intake.pod ? 0.47 : 0.462, 0.225, zr),
        ],
        sz(0.024),
        _rubber,
        turn: math.pi / 4,
      );
      if (s.intake == Intake.pod) {
        _pod(intake, p(0.472, 0.225, zr), p(0.6, 0.225, zr), sz);
      }
    } else {
      // The turbo on the manifold: the hot side, the core, the
      // compressor; its pipe down.
      final boost = part('turbo');
      Vector3 t(double z) => p(0.52, 0.215, z);
      prism(
        boost,
        t(-0.215),
        t(-0.15),
        sz(0.048),
        sz(0.048),
        _heat,
        capA: _heat,
        capB: _heat,
        side: ex,
      );
      prism(
        boost,
        t(-0.15 + _sit),
        t(-0.13 - _sit),
        sz(0.028),
        sz(0.028),
        _iron,
        n: 6,
        side: ex,
      );
      prism(
        boost,
        t(-0.13),
        t(-0.07),
        sz(0.052),
        sz(0.052),
        _polished,
        capA: _polished,
        capB: disc(_A.pulley, t(-0.07), ex, ey, sz(0.052)),
        side: ex,
      );
      boost.box(
        p(0.5, 0, -0.2),
        p(0.54, 0.16, -0.165),
        _heat,
        skip: {'-y', '+y'},
      );
      // The suction pipe from the air box (or a pod filter on its end).
      final pod = s.intake == Intake.pod;
      tube(
        intake,
        [t(-0.067), t(pod ? 0.14 : 0.2 - 0.003)],
        sz(0.022),
        _rubber,
        turn: math.pi / 4,
      );
      if (pod) _pod(intake, t(0.143), t(0.27), sz);
      // The pressure pipe: from the compressor, through an intercooler
      // where there is one, round the gearbox's end to the throttle.
      final a = p(0.52, 0.27, -0.1);
      final end = p(0.115, 0.23, zB - 0.017);
      // (A front-mount core on a body whose engine is not in front is
      // a show core out on the nose, its hoses looping: extras. Here
      // the pipe runs as with none.)
      switch (front || s.cooler != Intercooler.front
          ? s.cooler
          : Intercooler.none) {
        case Intercooler.none:
          tube(
            boost,
            [
              a,
              p(0.52, 0.31, -0.1),
              p(0.52, 0.31, 0.14),
              p(0.115, 0.25, 0.14),
              end,
            ],
            sz(0.02),
            _polished,
            turn: math.pi / 4,
            capStart: true,
          );
        case Intercooler.top:
          final ic = part('intercooler');
          ic.box(
            p(0.44, 0.29, -0.02),
            p(0.575, 0.345, 0.2),
            _alloy,
            skip: {'-z', '+z'},
            covers: {'+y': _cooler, '-y': _cooler},
          );
          for (final (za, zb) in [
            (-0.055, -0.02 - _sit),
            (0.2 + _sit, 0.235),
          ]) {
            ic.box(p(0.44, 0.29, za), p(0.575, 0.345, zb), _polished);
          }
          tube(
            boost,
            [a, p(0.52, 0.3175, -0.1), p(0.52, 0.3175, -0.058)],
            sz(0.02),
            _polished,
            turn: math.pi / 4,
            capStart: true,
          );
          tube(
            boost,
            [
              p(0.437, 0.3175, 0.2175),
              p(0.4, 0.27, 0.2175),
              p(0.115, 0.25, 0.2175),
              end,
            ],
            sz(0.02),
            _polished,
            turn: math.pi / 4,
          );
        case Intercooler.front:
          // The core stands behind the grille's opening, as wide as it.
          final grille = m.find(MountKind.grille);
          final gw = grille is OpeningMount ? grille.width / 2 : 0.24 * k;
          final gz = grille is OpeningMount ? grille.centre.z : zc;
          var top = grille is OpeningMount
              ? grille.centre.y + grille.height / 2 + 0.005
              : y0 + 0.345 * k;
          top = math.min(top, box.max.y - 0.02);
          final low = math.max(top - 0.17 * k, y0 + 0.03 * k);
          final xa = x0 + 0.617 * k, xb = x0 + 0.641 * k;
          final ic = part('intercooler');
          ic.box(
            Vector3(xa, low, gz - gw),
            Vector3(xb, top, gz + gw),
            _alloy,
            skip: {'-z', '+z'},
            covers: {'+x': _cooler, '-x': _cooler},
          );
          final tw = 0.03 * k;
          for (final side in [1.0, -1.0]) {
            ic.box(
              Vector3(xa, low, gz + side * (gw + _sit)),
              Vector3(xb, top, gz + side * (gw + tw)),
              _polished,
            );
          }
          // (The pipes meet the tanks' backs, over the radiator.)
          final py = math.min(top - 0.022 * k, y0 + 0.325 * k);
          Vector3 tank(double side, double u) =>
              Vector3(x0 + u * k, py, gz + side * (gw + tw / 2));
          final yr = (py - y0) / k;
          tube(
            boost,
            [a, p(0.52, yr, -0.1), tank(-1, 0.56), tank(-1, 0.614)],
            sz(0.017),
            _polished,
            turn: math.pi / 4,
            capStart: true,
          );
          tube(
            boost,
            [
              tank(1, 0.614),
              tank(1, 0.56),
              p(0.52, 0.31, 0.14),
              p(0.115, 0.25, 0.14),
              end,
            ],
            sz(0.017),
            _polished,
            turn: math.pi / 4,
          );
      }
    }
    if (s.intake == Intake.box) {
      part('airbox').box(
        p(0.465, 0, 0.2),
        p(0.605, 0.26, 0.46),
        _plastic,
        skip: {'-y'},
        covers: {'+y': const Whole(_A.airBox)},
      );
    }
  }

  /// A pod filter from [a] to [b]: a cone of pleats, a bright end.
  void _pod(Facets f, Vector3 a, Vector3 b, double Function(double) sz) {
    prism(
      f,
      a,
      b,
      sz(0.058),
      sz(0.058),
      const Fitted(_A.filter, turn: true),
      capA: _polished,
      capB: _polished,
      taper: 0.74,
    );
  }

  /// An electric motor across the car: the motor, its reduction box, the
  /// inverter over it, orange cables between them and down to the pack.
  void _motor3(
    Facets Function(String) part,
    Vector3 Function(double u, double y, double z) p,
    double Function(double) sz,
  ) {
    final ex = Vector3(1, 0, 0);
    final mo = part('motor');
    prism(
      mo,
      p(0.31, 0.13, -0.27),
      p(0.31, 0.13, 0),
      sz(0.115),
      sz(0.115),
      _motor,
      capA: _alloy,
      side: ex,
    );
    mo.box(p(0.2, 0, _sit), p(0.42, 0.24, 0.13), _alloy, skip: {'-y', '-z'});
    final inv = part('cover');
    inv.box(
      p(0.19, 0.2456, -0.29),
      p(0.43, 0.335, 0.09),
      _camSide,
      skip: {'-y'},
      covers: {'+y': const Whole(_A.inverter)},
    );
    final cables = part('cables');
    for (final z in [-0.2, -0.14, -0.08]) {
      tube(
        cables,
        [p(0.431, 0.3, z), p(0.475, 0.285, z), p(0.4285, 0.14, z)],
        sz(0.011),
        _cable,
        turn: math.pi / 4,
      );
    }
    for (final z in [-0.05, 0.0]) {
      tube(
        cables,
        [p(0.189, 0.3, z), p(0.12, 0.3, z), p(0.1, 0.02, z)],
        sz(0.011),
        _cable,
        turn: math.pi / 4,
      );
    }
    // The charger's box where an air box would be.
    part('airbox').box(
      p(0.465, 0, 0.2),
      p(0.605, 0.16, 0.44),
      _alloy,
      skip: {'-y'},
      covers: {'+y': _motor},
    );
  }

  // --- The underside ----------------------------------------------------------

  void under() {
    final plan = UnderPlan.of(m);
    if (plan == null) return;
    final e = plan.side, fy = plan.floorY;
    final electric = s.engine.isElectric;
    final top = fy - _sit;
    Facets part(String name) => f('chassis.$name');
    final xs = plan.sumpX;
    // The shafts' line: a little off the middle, away from the exhaust.
    final c = -e * 0.03;
    final liveF = plan.live(Axle.front), liveR = plan.live(Axle.rear);
    final long = plan.propshaft && !liveF;

    // Under the engine: the sump and the gearbox (a motor's casing).
    final sump = part('sump');
    double shaftFrom = xs;
    if (!liveF) {
      if (electric) {
        sump.box(
          Vector3(xs - 0.11, fy - 0.035, -0.17),
          Vector3(xs + 0.11, top, 0.22),
          _alloy,
        );
        // (The shaft starts at the casing's face toward the rear axle.)
        shaftFrom = xs + (plan.rear.hub.x < xs ? -0.113 : 0.113);
      } else if (long) {
        // (Driving the rear wheels from ahead of them: in line.)
        sump.box(
          Vector3(xs - 0.14, fy - 0.035, c - 0.09),
          Vector3(xs + 0.1, top, c + 0.09),
          _iron,
        );
        sump.box(
          Vector3(xs - 0.3, fy - 0.03, c - 0.06),
          Vector3(xs - 0.14 - 0.003, top, c + 0.06),
          _alloy,
        );
        shaftFrom = xs - 0.303;
      } else {
        sump.box(
          Vector3(xs - 0.11, fy - 0.035, math.min(e * 0.17, -e * 0.05)),
          Vector3(xs + 0.11, top, math.max(e * 0.17, -e * 0.05)),
          _iron,
        );
        sump.box(
          Vector3(xs - 0.09, fy - 0.028, math.min(-e * 0.08, -e * 0.22)),
          Vector3(xs + 0.09, top, math.max(-e * 0.08, -e * 0.22)),
          _alloy,
        );
      }
    }

    // Axles and arms (a car lifted high has its own: lift_kit.dart).
    final lifted = w.ride >= liftKitFrom;
    final frame = part('frame');
    final bay = m.find(MountKind.engineBay) as BoxMount;
    if (liveF) {
      // A transfer box behind the engine, a shaft each way.
      final t1 = bay.min.x - 0.02, t0 = t1 - 0.2;
      sump.box(
        Vector3(t0, fy - 0.04, c - 0.07),
        Vector3(t1, top, c + 0.07),
        _alloy,
      );
      shaftFrom = t0 - 0.003;
      if (!lifted) _axle(frame, plan.front, c, fy, 1, to: t1 + 0.003);
    }
    if (liveR && !lifted) _axle(frame, plan.rear, c, fy, -1, to: shaftFrom);
    for (final a in [plan.front, plan.rear]) {
      if (lifted || plan.live(a.axle)) continue;
      final trailing = a.axle == Axle.rear && plan.driven == DrivenWheels.front;
      for (final side in [1.0, -1.0]) {
        // The wheel's inner face, and how high the arm meets the hub:
        // under the body however low it rides.
        final zi = a.hub.z.abs() + w.offset - w.width / 2 - 0.015;
        final hubY = w.radius;
        if (trailing) {
          const t = 0.024;
          final yo = math.min(hubY - 0.1, fy + w.ride - 0.014 - t / 2) - w.ride;
          final z = side * (zi - 0.025);
          frame.loft([
            for (final (x, y) in [
              (a.hub.x + 0.28, fy - 0.012 - t / 2),
              (a.hub.x, yo),
            ])
              [
                Vector3(x, y - t / 2, z - 0.015),
                Vector3(x, y - t / 2, z + 0.015),
                Vector3(x, y + t / 2, z + 0.015),
                Vector3(x, y + t / 2, z - 0.015),
              ],
          ], _chassis);
        } else {
          const t = 0.018;
          final yo =
              math.min(hubY - 0.13, fy + w.ride - 0.014 - t / 2) - w.ride;
          final yi = fy - 0.012 - t / 2;
          frame.loft([
            for (final (z, y, half) in [(0.27, yi, 0.09), (zi, yo, 0.025)])
              [
                Vector3(a.hub.x - half, y - t / 2, side * z),
                Vector3(a.hub.x + half, y - t / 2, side * z),
                Vector3(a.hub.x + half, y + t / 2, side * z),
                Vector3(a.hub.x - half, y + t / 2, side * z),
              ],
          ], _chassis);
        }
      }
    }

    // The tank (a motor's pack), a spare wheel behind it.
    final spare = s.spare == SpareWheel.under && fitSpare(m) == null;
    final r = plan.spareRadius;
    var z0 = plan.zoneRear + UnderPlan.gap;
    final store = part('tank');
    if (spare) {
      final cx = z0 + r, cz = -e * (0.02 + r);
      final wheel = f('chassis.spare', body: true);
      final a = Vector3(cx, top, cz), b = Vector3(cx, fy - 0.05, cz);
      prism(
        wheel,
        a,
        b,
        r,
        r,
        const Fitted(Atlas.tread, turn: true),
        n: 10,
        capB: disc(Atlas.wheel, b, Vector3(1, 0, 0), Vector3(0, 0, 1), r),
        side: Vector3(1, 0, 0),
      );
      // Its cradle: a bar under it.
      frame.box(
        Vector3(cx - 0.012, fy - 0.062, cz - r - 0.02),
        Vector3(cx + 0.012, fy - 0.0535, cz + r + 0.02),
        _chassis,
      );
      z0 += 2 * r + UnderPlan.gap;
    }
    void tray(double xa, double xb, double za, double zb, double deep) {
      store.loft(
        [
          [
            Vector3(xa, top, za),
            Vector3(xb, top, za),
            Vector3(xb, top, zb),
            Vector3(xa, top, zb),
          ],
          [
            Vector3(xa + 0.03, fy - deep, za + 0.03),
            Vector3(xb - 0.03, fy - deep, za + 0.03),
            Vector3(xb - 0.03, fy - deep, zb - 0.03),
            Vector3(xa + 0.03, fy - deep, zb - 0.03),
          ],
        ],
        electric ? _pack : _tank,
        open: 'first',
      );
      if (s.skid == SkidPlates.plates) {
        part('skid').box(
          Vector3(xa - 0.02, fy - deep - 0.01, za - 0.02),
          Vector3(xb + 0.02, fy - deep - 0.004, zb + 0.02),
          _skid,
        );
      }
    }

    final room = plan.zoneFront - z0;
    if (electric) {
      final hw = math.min(0.42, plan.halfWidth - 0.07);
      final len = math.min(room, 1.3);
      if (len > 0.3) {
        tray(z0, z0 + len, -hw, hw, 0.04);
        // The cable from the pack to the motor.
        final x1 = xs + (xs > z0 ? -0.113 : 0.113);
        final from = xs > z0 ? z0 + len + 0.003 : z0 - 0.003;
        if ((x1 - from).abs() > 0.06) {
          tube(
            store,
            [Vector3(from, fy - 0.02, 0.1), Vector3(x1, fy - 0.02, 0.1)],
            0.012,
            _cable,
            turn: math.pi / 4,
          );
        }
      }
    } else if (room > 0.25) {
      final len = math.min(room, UnderPlan.tankLength);
      final zin = 0.08, zout = math.min(0.5, plan.halfWidth - 0.1);
      tray(
        z0,
        z0 + len,
        math.min(-e * zin, -e * zout),
        math.max(-e * zin, -e * zout),
        0.05,
      );
    }

    // A plate under the engine, bent up at its front.
    if (s.skid == SkidPlates.plates) {
      final y = fy - (liveF ? 0.078 : 0.041);
      final x = liveF ? plan.front.hub.x : xs;
      final plate = part('skid');
      List<Vector3> ring(double px, double py) => [
        Vector3(px, py - 0.006, -0.25),
        Vector3(px, py - 0.006, 0.25),
        Vector3(px, py, 0.25),
        Vector3(px, py, -0.25),
      ];
      // (It stops short of the exhaust's start.)
      final pipe = electric ? null : exhaustInlet(kit, m, modelled: modelled);
      final ahead = pipe != null && _pipeAhead(pipe, xs);
      plate.loft([
        if (ahead && !liveF) ...[
          ring(x + 0.09, y),
        ] else ...[
          ring(x + 0.24, y + 0.022),
          ring(x + 0.18, y),
        ],
        ring(x - (liveF || ahead || pipe == null ? 0.2 : 0.09), y),
      ], _skid);
    }

    if (!electric) _exhaust(part('exhaust'), plan, xs, long, liveR);
  }

  /// A beam axle on [a]'s line: a differential on the shafts' line [c],
  /// a tube each side to the wheels, and the shaft to [to] (its snout
  /// faces [way]: 1 forward).
  void _axle(
    Facets f,
    ArchMount a,
    double c,
    double fy,
    double way, {
    required double to,
  }) {
    final hx = a.hub.x;
    List<Vector3> ring(double dx, double hz, double lo, double hi) => [
      Vector3(hx + way * dx, fy - lo, c - hz),
      Vector3(hx + way * dx, fy - lo, c + hz),
      Vector3(hx + way * dx, fy - hi, c + hz),
      Vector3(hx + way * dx, fy - hi, c - hz),
    ];
    f.loft([
      ring(-0.11, 0.025, 0.045, 0.008),
      ring(-0.055, 0.07, 0.07, 0.004),
      ring(0.055, 0.07, 0.07, 0.004),
      ring(0.075, 0.04, 0.055, 0.008),
    ], _iron);
    final zi = a.hub.z.abs() + w.offset - w.width / 2 - 0.004;
    for (final side in [1.0, -1.0]) {
      tube(
        f,
        [
          Vector3(hx, fy - 0.024, c + side * 0.073),
          Vector3(hx, fy - 0.024, side * zi),
        ],
        0.02,
        _chassis,
        turn: math.pi / 4,
      );
    }
    final from = hx - way * 0.113;
    if ((to - from).abs() > 0.03) {
      tube(
        f,
        [Vector3(from, fy - 0.024, c), Vector3(to, fy - 0.024, c)],
        0.016,
        _polished,
        turn: math.pi / 4,
      );
    }
  }

  /// Whether the exhaust leaves the engine (its sump at [xs]) forward:
  /// to a tip ahead of it.
  bool _pipeAhead((Vector3, Vector3, double) inlet, double xs) =>
      (inlet.$1 - inlet.$2 * 0.1).x > xs;

  /// The exhaust run: from under the engine along the floor, through a
  /// silencer, to the tip.
  void _exhaust(Facets f, UnderPlan plan, double xs, bool long, bool liveR) {
    final inlet = exhaustInlet(kit, m, modelled: modelled);
    if (inlet == null) return;
    final (at, way, into) = inlet;
    final e = plan.side, fy = plan.floorY;
    // (Four sides: a pipe is seen from far off, if at all. Slim enough
    // that mud or blood lying on it is clear of the tip it goes into.)
    const r = 0.0215;
    final z = e * 0.14;
    // (Under a beam axle: lower.)
    final y = fy - (liveR ? 0.064 : 0.035);
    final bay = m.find(MountKind.engineBay) as BoxMount;
    final ax = plan.live(Axle.front)
        ? bay.min.x - 0.02
        : xs + (_pipeAhead(inlet, xs) ? 1 : -1) * (long ? 0.15 : 0.12);
    final a = Vector3(ax, y, z);
    final j = at - way * 0.1;
    // The bend out to the tip, as late as it can be.
    var mx = j.x + math.max((j.z - z).abs(), 0.15);
    if (liveR && j.x < plan.rear.hub.x - 0.1) {
      mx = math.min(mx, plan.rear.hub.x - 0.06);
    }
    final end = at + way * into;
    // Under a car lifted high, its straights in short lengths: a renderer
    // that sorts by each face's middle draws it in order beside the axles
    // and arms it passes (lift_kit.dart).
    int lengths(Vector3 p, Vector3 q) =>
        w.ride < liftKitFrom ? 1 : math.max(1, ((q - p).length / 0.24).ceil());
    List<Vector3> short(List<Vector3> path) => [
      path.first,
      for (var i = 0; i + 1 < path.length; i++) ...[
        for (var k = 1, n = lengths(path[i], path[i + 1]); k < n; k++)
          path[i] + (path[i + 1] - path[i]) * (k / n),
        path[i + 1],
      ],
    ];
    final pipe = Fitted(_A.heat, density: 40);
    if (mx > ax - 0.08) {
      // (The engine is behind the bend: straight to the tip; to a tip
      // out of the side, along the floor first, then out.)
      final out = way.z.abs() > 0.7 && (j.x - ax).abs() > 0.1;
      tube(
        f,
        short([a, if (out) Vector3(j.x, y, z), j, end]),
        r,
        pipe,
        n: 4,
        capStart: true,
        capEnd: into <= 0,
      );
    } else {
      final bend = Vector3(mx, y, z);
      // The silencer on the straight, as far back as it goes.
      final run = ax - mx;
      final len = math.min(0.36, run - 0.1);
      if (len >= 0.18) {
        final s0 = mx + 0.05 + len, s1 = mx + 0.05;
        final half = math.min(0.034, fy - y - 0.005);
        tube(
          f,
          short([a, Vector3(s0 + _sit, y, z)]),
          r,
          pipe,
          n: 4,
          capStart: true,
        );
        prism(
          f,
          Vector3(s0, y, z),
          Vector3(s1, y, z),
          half,
          0.08,
          _silencer,
          n: 6,
          capA: _silencer,
          capB: _silencer,
        );
        tube(
          f,
          short([Vector3(s1 - _sit, y, z), bend, j, end]),
          r,
          pipe,
          n: 4,
          capEnd: into <= 0,
        );
      } else {
        tube(
          f,
          short([a, bend, j, end]),
          r,
          pipe,
          n: 4,
          capStart: true,
          capEnd: into <= 0,
        );
      }
    }
    if (kit.exhaust.paired) {
      // Two tips: a collector across the pipe's end.
      final across = way.cross(Vector3(0, 1, 0)).normalized();
      final c = at - way * 0.024;
      final hw = Vector3(
        across.x.abs() * 0.058 + way.x.abs() * 0.018,
        0.02,
        across.z.abs() * 0.058 + way.z.abs() * 0.018,
      );
      f.box(c - hw, c + hw, _polished);
    }
  }
}
