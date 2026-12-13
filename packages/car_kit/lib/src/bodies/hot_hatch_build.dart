/// The Hot Hatch, built: body panels with shut lines between them, glass,
/// lamps set back in their sockets, steel wheels, a plain cabin (driver
/// on the design's side), an engine bay and a boot, and the doors, bonnet
/// and hatch as moving parts. Every number is from [HatchShape].
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import '../design.dart';
import '../geometry.dart';
import '../model.dart';
import '../paint/page.dart';
import '../parts/wheels.dart';
import 'hot_hatch.dart';
import 'hot_hatch_shape.dart';

typedef _S = HatchShape;

/// The frame the Hot Hatch's paint is mapped over.
const hatchPaintFrame = PaintFrame(
  length: _S.length,
  halfWidth: _S.w2,
  y0: _S.base,
  y1: _S.height,
  frontY1: 0.8,
);

/// The Hot Hatch's pieces and moving parts for [drive].
(List<CarPiece>, List<CarMover>) buildHotHatch(Drive drive) {
  final b = _Build(drive)..all();
  return (b.finish(), b.movers);
}

final _up = Vector3(0, 1, 0), _down = Vector3(0, -1, 0);
final _fwd = Vector3(1, 0, 0), _aft = Vector3(-1, 0, 0);

final _trim = Fitted(Atlas.trim), _dark = Fitted(Atlas.dark);
final _under = Fitted(Atlas.under, density: 40), _bay = Fitted(Atlas.bay);
final _alloy = Fitted(Atlas.alloy), _iron = Fitted(Atlas.iron);
final _chrome = Fitted(Atlas.chrome), _well = Fitted(Atlas.well);
final _jamb = Fitted(Atlas.jamb), _seal = Fitted(Atlas.seal);
final _plastic = Fitted(Atlas.plastic), _grip = Fitted(Atlas.grip);
final _carpet = Fitted(Atlas.carpet, density: 55);
final _seat = Fitted(Atlas.seat, density: 64);
final _liner = Fitted(Atlas.headliner, density: 50);
final _none = Mapped((_) => (0.0, 0.0));

class _Build {
  _Build(this.drive);
  final Drive drive;

  final _facets = <String, Facets>{};
  final _mover = <String, String>{};
  final _glass = <String>{}, _extra = <String>{};
  final _wheels = <CarPiece>[];

  Facets f(
    String name, {
    String? mover,
    bool glass = false,
    bool extra = false,
  }) {
    if (mover != null) _mover[name] = mover;
    if (glass) _glass.add(name);
    if (extra) _extra.add(name);
    return _facets[name] ??= Facets(page: pageTexels.toDouble())
      ..byNormal = hatchPaintFrame.byNormal;
  }

  /// The driver's side: 1 right, -1 left.
  double get d => drive == Drive.rhd ? 1 : -1;

  late final movers = <CarMover>[
    for (final k in [1.0, -1.0])
      CarMover(
        k > 0 ? 'door.right' : 'door.left',
        _S.at(_S.doorS0, 0, k * _S.w2),
        Vector3(0, 1, 0),
        k * _S.doorOpen,
      ),
    CarMover(
      'bonnet',
      _S.at(_S.bonnetS1, _S.bonnetY(_S.bonnetS1), 0),
      Vector3(0, 0, 1),
      _S.bonnetOpen,
    ),
    CarMover(
      'hatch',
      _S.at(_S.roofRearS + 0.006, 1.36, 0),
      Vector3(0, 0, 1),
      -_S.hatchOpen,
    ),
  ];

  List<CarPiece> finish() => [
    for (final e in _facets.entries)
      if (!e.value.isEmpty)
        CarPiece(
          e.key,
          e.value.build(),
          glass: _glass.contains(e.key),
          mover: _mover[e.key],
          extra: _extra.contains(e.key),
        ),
    ..._wheels,
  ];

  void all() {
    for (final k in [1.0, -1.0]) {
      side(k);
      glasshouse(k);
      door(k);
      well(k, _S.frontAxle);
      well(k, _S.rearAxle);
    }
    nose();
    bonnet();
    screen();
    roof();
    tail();
    hatch();
    underside();
    cabin();
    dash();
    seats();
    controls();
    bay();
    wheels();
  }

  // --- The sides --------------------------------------------------------

  void side(double k) {
    final name = k > 0 ? 'right' : 'left';
    Vector3 p(double s, double y, double z) => _S.at(s, y, k * z);
    Vector3 ps(double s, double y) => p(s, y, _S.sideZ(s, y));
    final out = Vector3(0, 0, k);
    final wing = f('wing.$name'), quarter = f('quarter.$name');
    final sill = f('sill.$name');
    final bumperF = f('bumper.front'), bumperR = f('bumper.rear');

    // One band of the side's skin between two stations.
    void band(
      Facets f,
      double sa,
      double sb,
      double a0,
      double b0,
      double a1,
      double b1,
    ) {
      a0 = math.min(a0, a1);
      b0 = math.min(b0, b1);
      if (a1 - a0 < 1e-6 && b1 - b0 < 1e-6) return;
      f.face(
        [ps(sa, a0), ps(sb, b0), ps(sb, b1), ps(sa, a1)],
        null,
        toward: out,
      );
    }

    // A column of the skin from its bottom ([ba] at [sa], [bb] at [sb]:
    // the sill line or the arch) to the belt, in two bands that meet on
    // the crease.
    void column(
      Facets? lower,
      Facets? upper,
      double sa,
      double sb,
      double ba,
      double bb,
    ) {
      const c = _S.crease;
      if ((ba - c) * (bb - c) < -1e-9) {
        final sm = sa + (sb - sa) * (c - ba) / (bb - ba);
        column(lower, upper, sa, sm, ba, c);
        column(lower, upper, sm, sb, c, bb);
        return;
      }
      if (lower != null) band(lower, sa, sb, ba, bb, c, c);
      if (upper != null) {
        band(
          upper,
          sa,
          sb,
          math.max(ba, c),
          math.max(bb, c),
          _S.beltY(sa),
          _S.beltY(sb),
        );
      }
    }

    final fa = _S.arch(_S.frontAxle), ra = _S.arch(_S.rearAxle);
    const above = _S.doorY0 - 0.001;
    // The nose's side, the front arch, on to the door.
    column(bumperF, wing, _S.cornerS, fa.first.$1, _S.base, _S.base);
    for (var i = 0; i + 1 < fa.length; i++) {
      final ahead = (fa[i].$1 + fa[i + 1].$1) / 2 < _S.frontAxle;
      column(
        ahead ? bumperF : wing,
        wing,
        fa[i].$1,
        fa[i + 1].$1,
        fa[i].$2,
        fa[i + 1].$2,
      );
    }
    column(wing, wing, fa.last.$1, _S.doorS0 - shutGap, above, above);
    // Behind the door, the rear arch.
    const q0 = _S.doorS1 + shutGap;
    column(quarter, quarter, q0, 2.3, above, above);
    column(quarter, quarter, 2.3, ra.first.$1, above, above);
    for (var i = 0; i + 1 < ra.length; i++) {
      final ahead = (ra[i].$1 + ra[i + 1].$1) / 2 < _S.rearAxle;
      column(
        ahead ? quarter : bumperR,
        quarter,
        ra[i].$1,
        ra[i + 1].$1,
        ra[i].$2,
        ra[i + 1].$2,
      );
    }
    // The sill under the door, arch to arch.
    final sills = [fa.last.$1, 1.2, 1.6, 2.0, 2.3, ra.first.$1];
    for (var i = 0; i + 1 < sills.length; i++) {
      band(sill, sills[i], sills[i + 1], _S.base, _S.base, _S.sillY, _S.sillY);
    }

    // The wing's top beside the bonnet, and the belt under the glass.
    const edge = _S.bonnetZ + shutGap, sh = _S.shoulderZ;
    final tops = [_S.cornerS, 0.42, _S.bonnetS1, _S.cowlS];
    for (var i = 0; i + 1 < tops.length; i++) {
      final sa = tops[i], sb = tops[i + 1];
      wing.face(
        [
          p(sa, _S.beltY(sa), edge),
          p(sb, _S.beltY(sb), edge),
          p(sb, _S.beltY(sb), sh),
          p(sa, _S.beltY(sa), sh),
        ],
        null,
        toward: _up,
      );
    }
    const w1 = _S.doorS0 - shutGap;
    wing.face(
      [
        p(_S.cowlS, _S.cowlY, _S.glassZ(_S.cowlY)),
        p(w1, _S.beltY(w1), _S.glassZ(_S.beltY(w1))),
        p(w1, _S.beltY(w1), sh),
        p(_S.cowlS, _S.cowlY, sh),
      ],
      null,
      toward: _up,
    );
    final belts = [q0, 2.6, _S.tailCornerS];
    for (var i = 0; i + 1 < belts.length; i++) {
      final sa = belts[i], sb = belts[i + 1];
      final ya = _S.beltY(sa), yb = _S.beltY(sb);
      quarter.face(
        [
          p(sa, ya, _S.glassZ(ya)),
          p(sb, yb, _S.glassZ(yb)),
          p(sb, yb, sh),
          p(sa, ya, sh),
        ],
        null,
        toward: _up,
      );
    }
    const tc = _S.tailCornerS, ty = _S.rearFootY;
    quarter.face(
      [
        p(tc, _S.beltY(tc), _S.glassZ(_S.beltY(tc))),
        p(_S.rearFootS, ty, _S.glassZ(ty)),
        p(_S.rearFootS, ty, _S.tailZ(ty)),
        p(tc, _S.beltY(tc), sh),
      ],
      null,
      toward: _up,
    );

    // The nose's corner: the wing wraps it above the bumper.
    const cs = _S.cornerS, y0 = _S.panelY0, y1 = _S.panelY1;
    final wingFront = p(_S.panelS(y1), y1, _S.panelZ(y1));
    wing.bent(
      p(_S.panelS(y0), y0, _S.panelZ(y0)),
      ps(cs, y0),
      p(cs, _S.beltY(cs), sh),
      wingFront,
      null,
      toward: Vector3(1, 0, k),
    );
    wing.bent(
      p(
        _S.bonnetS0 - 0.0035,
        _S.bonnetY(_S.bonnetS0) - 0.002,
        _S.bonnetNoseZ + 0.003,
      ),
      p(cs, _S.beltY(cs), edge),
      p(cs, _S.beltY(cs), sh),
      wingFront,
      null,
      toward: _up,
    );
    // The tail's corner.
    quarter.bent(
      ps(tc, y0),
      p(_S.tailS(y0), y0, _S.tailZ(y0)),
      p(_S.tailS(ty), ty, _S.tailZ(ty)),
      p(tc, _S.beltY(tc), sh),
      null,
      toward: Vector3(-1, 0, k),
    );

    // The bumpers: rings round the nose and the tail (height, how far
    // along, the flat face's half width), each ending on the side.
    void bumper(
      Facets f,
      List<(double, double, double)> rings,
      double end,
      Vector3 face,
    ) {
      for (var i = 0; i + 1 < rings.length; i++) {
        final (ya, sa, za) = rings[i];
        final (yb, sb, zb) = rings[i + 1];
        final tilt = i == 0 ? -1.0 : (i == rings.length - 2 ? 4.0 : 0.0);
        f.face(
          [p(sa, ya, 0), p(sa, ya, za), p(sb, yb, zb), p(sb, yb, 0)],
          null,
          toward: face + Vector3(0, tilt, 0),
        );
        f.bent(
          p(sa, ya, za),
          ps(end, ya),
          ps(end, yb),
          p(sb, yb, zb),
          null,
          toward: face + Vector3(0, tilt, k),
        );
      }
    }

    bumper(
      bumperF,
      const [
        (_S.base, 0.075, 0.49),
        (0.215, 0.01, 0.545),
        (0.445, 0.004, 0.55),
        (_S.crease, 0.04, 0.553),
      ],
      cs,
      _fwd,
    );
    bumper(
      bumperR,
      const [
        (_S.base, 3.225, 0.5),
        (0.2, 3.289, 0.575),
        (0.445, _S.length, 0.58),
        (_S.crease, 3.255, 0.583),
      ],
      tc,
      _aft,
    );
  }

  // --- The glasshouse's sides -------------------------------------------

  void glasshouse(double k) {
    final name = k > 0 ? 'right' : 'left';
    Vector3 g(double s, double y, [double inset = 0]) =>
        _S.at(s, y, k * (_S.glassZ(y) - inset));
    final out = Vector3(0, 0, k), inn = Vector3(0, 0, -k);
    final body = f('body');
    const top = _S.roofEdgeY, lip = 0.03;
    const a1 = _S.doorS0 - shutGap;
    final aTop = _S.frameTopS - shutGap, railY = _S.frameTopY + shutGap;
    // The A pillar, between the windscreen and the door's frame.
    final pillarA = [
      (_S.cowlS, _S.cowlY),
      (a1, _S.beltY(a1)),
      (aTop, railY),
      (aTop, top),
      (_S.screenS(top), top),
    ];
    // The rail over the door, the B pillar.
    const b0 = _S.doorS1 + shutGap, b1 = _S.quarterS0;
    final rail = [(aTop, railY), (b0, railY), (b0, top), (aTop, top)];
    final pillarB = [
      (b0, _S.beltY(b0)),
      (b1, _S.beltY(b1)),
      (b1, top),
      (b0, top),
    ];
    // The quarter window, the rail over it and the C pillar.
    const gt = _S.glassTopY;
    final q1y = _S.beltY(b1) + 0.003;
    const q2s = _S.rearFootS - _S.pillarC - 0.002;
    final q2y = _S.beltY(q2s) + 0.003;
    final q3s = _S.hatchS(gt) - _S.pillarC;
    final glass = [(b1, q1y), (q2s, q2y), (q3s, gt), (b1, gt)];
    final railQ = [(b1, gt), (q3s, gt), (q3s, top), (b1, top)];
    final pillarC = [
      (q2s, q2y),
      (_S.rearFootS, _S.rearFootY),
      (_S.hatchS(top), top),
      (q3s, top),
      (q3s, gt),
    ];
    for (final poly in [pillarA, rail, pillarB, railQ, pillarC]) {
      body.face([for (final (s, y) in poly) g(s, y)], null, toward: out);
    }
    // Their inner faces (the cabin's trim).
    for (final poly in [pillarA, pillarB, railQ, pillarC]) {
      body.face(
        [for (final (s, y) in poly) g(s, y, lip)],
        _plastic,
        toward: inn,
      );
    }
    // The door opening's edges: the A pillar's, the B pillar's.
    body.face(
      [
        g(a1, _S.beltY(a1)),
        g(aTop, railY),
        g(aTop, railY, lip),
        g(a1, _S.beltY(a1), lip),
      ],
      _jamb,
      toward: Vector3(-1, -1, 0),
    );
    body.face(
      [
        g(b0, _S.beltY(b0)),
        g(b0, railY),
        g(b0, railY, lip),
        g(b0, _S.beltY(b0), lip),
      ],
      _jamb,
      toward: _fwd,
    );
    f(
      'glass.quarter.$name',
      glass: true,
    ).face([for (final (s, y) in glass) g(s, y, 0.015)], _none, toward: out);
    // The C pillar's back edge, beside the hatch.
    Vector3 h(double y, double z) => _S.at(_S.hatchS(y), y, k * z);
    body.face(
      [
        h(_S.rearFootY, _S.hatchZ(_S.rearFootY) + shutGap),
        h(_S.rearFootY, _S.glassZ(_S.rearFootY)),
        h(top, _S.glassZ(top)),
        h(top, _S.hatchZ(top) + shutGap),
      ],
      null,
      toward: _aft,
    );
  }

  // --- The doors --------------------------------------------------------

  void door(double k) {
    final name = k > 0 ? 'right' : 'left';
    final id = 'door.$name';
    Vector3 p(double s, double y, double z) => _S.at(s, y, k * z);
    Vector3 ps(double s, double y) => p(s, y, _S.sideZ(s, y));
    Vector3 g(double s, double y, [double inset = 0]) =>
        p(s, y, _S.glassZ(y) - inset);
    final out = Vector3(0, 0, k), inn = Vector3(0, 0, -k);
    final door = f(id, mover: id);
    const s0 = _S.doorS0, s1 = _S.doorS1, y0 = _S.doorY0;
    const card = _S.doorCardZ, sh = _S.shoulderZ, c = _S.crease;
    // The skin.
    final at = [s0, s0 + (s1 - s0) / 3, s0 + (s1 - s0) * 2 / 3, s1];
    for (var i = 0; i + 1 < at.length; i++) {
      final sa = at[i], sb = at[i + 1];
      door.face(
        [ps(sa, y0), ps(sb, y0), ps(sb, c), ps(sa, c)],
        null,
        toward: out,
      );
      door.face(
        [ps(sa, c), ps(sb, c), ps(sb, _S.beltY(sb)), ps(sa, _S.beltY(sa))],
        null,
        toward: out,
      );
    }
    // Its top (the window's seal), its card, its edges.
    final t0 = _S.beltY(s0), t1 = _S.beltY(s1);
    door.face(
      [p(s0, t0, card), p(s1, t1, card), p(s1, t1, sh), p(s0, t0, sh)],
      _seal,
      toward: _up,
    );
    door.face(
      [p(s0, t0, card), p(s1, t1, card), p(s1, y0, card), p(s0, y0, card)],
      Whole(Atlas.doorCard),
      toward: inn,
    );
    for (final (s, t, way) in [(s0, t0, _fwd), (s1, t1, _aft)]) {
      door.face(
        [ps(s, y0), ps(s, c), p(s, t, sh), p(s, t, card), p(s, y0, card)],
        _jamb,
        toward: way,
      );
    }
    door.face(
      [ps(s0, y0), ps(s1, y0), p(s1, y0, card), p(s0, y0, card)],
      _jamb,
      toward: _down,
    );
    // The window frame and its glass.
    const ft = _S.frameTopY, gt = _S.glassTopY;
    final o1 = (s0, t0), o2 = (s1, t1), o3 = (s1, ft), o4 = (_S.frameTopS, ft);
    final g1 = (_S.frameFrontS(t0 + 0.003) + 0.04, t0 + 0.003);
    final g2 = (s1 - 0.035, _S.beltY(s1 - 0.035) + 0.003);
    final g3 = (s1 - 0.035, gt), g4 = (_S.frameFrontS(gt) + 0.04, gt);
    for (final q in [
      [o1, g1, g4, o4],
      [o4, g4, g3, o3],
      [o3, g3, g2, o2],
    ]) {
      door.face([for (final (s, y) in q) g(s, y)], _trim, toward: out);
      door.face([for (final (s, y) in q) g(s, y, 0.03)], _trim, toward: inn);
    }
    f('glass.$id', mover: id, glass: true).face(
      [
        for (final (s, y) in [g1, g2, g3, g4]) g(s, y, 0.015),
      ],
      _none,
      toward: out,
    );
    // The mirror: a stalk on the frame's front corner, the housing, the
    // glass facing back.
    final mirror = f('mirror.$name', mover: id, extra: true);
    final z0 = _S.glassZ(0.86) + 0.002;
    mirror.box(
      p(0.945, 0.845, z0),
      p(0.985, 0.875, 0.672),
      _trim,
      skip: const {'-z', '+z'},
    );
    mirror.box(p(0.93, 0.83, 0.672), p(1.0, 0.925, 0.8), _trim);
    mirror.face(
      [
        p(1.003, 0.912, 0.685),
        p(1.003, 0.912, 0.787),
        p(1.003, 0.843, 0.787),
        p(1.003, 0.843, 0.685),
      ],
      Fitted(Atlas.mirror),
      toward: _aft,
    );
  }

  // --- The wheel wells --------------------------------------------------

  void well(double k, double axle) {
    Vector3 p(double s, double y, double z) => _S.at(s, y, k * z);
    Vector3 lipAt(double s, double y) => p(s, y, _S.sideZ(s, y) - 0.004);
    final body = f('well');
    final a = _S.arch(axle);
    final hub = _S.at(axle, _S.hubY, 0);
    const w = _S.wellZ, base = _S.base;
    // The tunnel over the wheel, and its ends down to the floor pan.
    for (var i = 0; i + 1 < a.length; i++) {
      final (sa, ya) = a[i];
      final (sb, yb) = a[i + 1];
      final mid = _S.at((sa + sb) / 2, (ya + yb) / 2, 0);
      body.face(
        [p(sa, ya, w), p(sb, yb, w), lipAt(sb, yb), lipAt(sa, ya)],
        _well,
        toward: Vector3(hub.x - mid.x, hub.y - mid.y, 0),
      );
    }
    for (final (s, way) in [(a.first.$1, _aft), (a.last.$1, _fwd)]) {
      body.face(
        [p(s, base, w), p(s, _S.hubY, w), lipAt(s, _S.hubY), lipAt(s, base)],
        _well,
        toward: way,
      );
    }
    // Its inner wall.
    body.face(
      [
        p(a.first.$1, base, w),
        for (final (s, y) in a) p(s, y, w),
        p(a.last.$1, base, w),
      ],
      _well,
      toward: Vector3(0, 0, k),
    );
  }

  // --- The nose ---------------------------------------------------------

  void nose() {
    final panel = f('panel.front');
    Vector3 q(double y, double z, [double depth = 0]) =>
        _S.at(_S.panelS(y) + depth, y, z);
    const y0 = _S.panelY0, y1 = _S.panelY1;
    const hy0 = _S.headY0, hy1 = _S.headY1, hz0 = _S.headZ0, hz1 = _S.headZ1;
    const gz = _S.grilleZ, gy0 = _S.grilleY0, gy1 = _S.grilleY1;
    void flat(double ya, double yb, double za, double zb, double k) {
      panel.face(
        [q(ya, k * za), q(ya, k * zb), q(yb, k * zb), q(yb, k * za)],
        null,
        toward: _fwd,
      );
    }

    for (final k in [1.0, -1.0]) {
      final name = k > 0 ? 'right' : 'left';
      // The panel round the lamp socket and the grille slot.
      panel.face(
        [
          q(y0, 0),
          q(y0, k * _S.panelZ(y0)),
          q(hy0, k * _S.panelZ(hy0)),
          q(hy0, 0),
        ],
        null,
        toward: _fwd,
      );
      panel.face(
        [
          q(hy1, 0),
          q(hy1, k * _S.panelZ(hy1)),
          q(y1, k * _S.panelZ(y1)),
          q(y1, 0),
        ],
        null,
        toward: _fwd,
      );
      panel.face(
        [
          q(hy0, k * hz1),
          q(hy0, k * _S.panelZ(hy0)),
          q(hy1, k * _S.panelZ(hy1)),
          q(hy1, k * hz1),
        ],
        null,
        toward: _fwd,
      );
      flat(hy0, hy1, gz, hz0, k);
      flat(hy0, gy0, 0, gz, k);
      flat(gy1, hy1, 0, gz, k);
      // The socket's walls, and the lamp set back in it.
      const sd = _S.socketDepth;
      void wall(double ya, double za, double yb, double zb, Vector3 way) {
        panel.face(
          [q(ya, k * za), q(yb, k * zb), q(yb, k * zb, sd), q(ya, k * za, sd)],
          _chrome,
          toward: way,
        );
      }

      wall(hy0, hz0, hy0, hz1, _up);
      wall(hy1, hz0, hy1, hz1, _down);
      wall(hy0, hz0, hy1, hz0, Vector3(0, 0, k));
      wall(hy0, hz1, hy1, hz1, Vector3(0, 0, -k));
      f('light.head.$name').face(
        [
          q(hy1, k * hz1, sd),
          q(hy1, k * hz0, sd),
          q(hy0, k * hz0, sd),
          q(hy0, k * hz1, sd),
        ],
        Whole(Atlas.head),
        toward: _fwd,
        lamp: true,
      );
      // The grille slot's side wall.
      const gd = _S.grilleDepth;
      panel.face(
        [
          q(gy0, k * gz),
          q(gy1, k * gz),
          q(gy1, k * gz, gd),
          q(gy0, k * gz, gd),
        ],
        _trim,
        toward: Vector3(0, 0, -k),
      );
    }
    const gd = _S.grilleDepth;
    panel.face(
      [q(gy0, -gz), q(gy0, gz), q(gy0, gz, gd), q(gy0, -gz, gd)],
      _trim,
      toward: _up,
    );
    panel.face(
      [q(gy1, -gz), q(gy1, gz), q(gy1, gz, gd), q(gy1, -gz, gd)],
      _trim,
      toward: _down,
    );
    panel.face(
      [q(gy1, gz, gd), q(gy1, -gz, gd), q(gy0, -gz, gd), q(gy0, gz, gd)],
      Whole(Atlas.grille),
      toward: _fwd,
    );
    // The number plate, standing off the bumper.
    f('plate.front').face(
      [
        _S.at(0, 0.4225, 0.165),
        _S.at(0, 0.4225, -0.165),
        _S.at(0, 0.2575, -0.165),
        _S.at(0, 0.2575, 0.165),
      ],
      Whole(Atlas.plate),
      toward: _fwd,
    );
    // The scuttle between the bonnet and the windscreen.
    f('cowl').quad(
      _S.at(_S.bonnetS1 + shutGap, _S.cowlY, -_S.bonnetZ),
      _S.at(_S.bonnetS1 + shutGap, _S.cowlY, _S.bonnetZ),
      _S.at(_S.cowlS, _S.cowlY, _S.bonnetZ),
      _S.at(_S.cowlS, _S.cowlY, -_S.bonnetZ),
      Fitted(Atlas.cowl, turn: true),
      toward: _up,
    );
  }

  // --- The bonnet -------------------------------------------------------

  void bonnet() {
    final lid = f('bonnet', mover: 'bonnet');
    const s0 = _S.bonnetS0, s1 = _S.bonnetS1, bz = _S.bonnetZ;
    const nz = _S.bonnetNoseZ, cs = _S.cornerS;
    Vector3 t(double s, double z) =>
        _S.at(s, _S.bonnetY(s) + _S.bonnetCrown(z), z);
    const thick = 0.025;
    Vector3 u(double s, double z) => _S.at(s, _S.bonnetY(s) - thick, z);
    for (final k in [1.0, -1.0]) {
      // The skin: crowned along its middle.
      final rows = [s0, cs, 0.42, s1];
      for (var i = 0; i + 1 < rows.length; i++) {
        final sa = rows[i], sb = rows[i + 1];
        lid.face(
          [t(sa, 0), t(sa, k * 0.3), t(sb, k * 0.3), t(sb, 0)],
          null,
          toward: _up,
        );
        lid.face(
          [
            t(sa, k * 0.3),
            t(sa, k * (i == 0 ? nz : bz)),
            t(sb, k * bz),
            t(sb, k * 0.3),
          ],
          null,
          toward: _up,
        );
      }
      // Its underside and its edges (seen when it is open).
      const i0 = s0 + 0.014, i1 = s1 - 0.01, iz = bz - 0.015;
      lid.face(
        [
          u(i0, 0),
          u(i0, k * (nz - 0.01)),
          u(cs + 0.005, k * iz),
          u(i1, k * iz),
          u(i1, 0),
        ],
        _bay,
        toward: _down,
      );
      lid.face(
        [t(s0, 0), t(s0, k * nz), u(i0, k * (nz - 0.01)), u(i0, 0)],
        _bay,
        toward: Vector3(1, -1, 0),
      );
      lid.face(
        [
          t(s0, k * nz),
          t(cs, k * bz),
          u(cs + 0.005, k * iz),
          u(i0, k * (nz - 0.01)),
        ],
        _bay,
        toward: Vector3(1, -1, k),
      );
      lid.face(
        [t(cs, k * bz), t(s1, k * bz), u(i1, k * iz), u(cs + 0.005, k * iz)],
        _bay,
        toward: Vector3(0, -1, k),
      );
    }
  }

  // --- The windscreen and the roof ----------------------------------------

  Vector3 _w(double y, double z) => _S.at(_S.screenS(y), y, z);

  void screen() {
    final body = f('body');
    final way = Vector3(1, 1.2, 0);
    const y0 = _S.cowlY, y1 = 0.835, y2 = 1.335, hs = _S.headerS;
    const pillar = 0.045;
    for (final k in [1.0, -1.0]) {
      double gz(double y) => k * _S.glassZ(y);
      body.face(
        [_w(y0, 0), _w(y0, gz(y0)), _w(y1, gz(y1)), _w(y1, 0)],
        _trim,
        toward: way,
      );
      body.face(
        [
          _w(y1, gz(y1) - k * pillar),
          _w(y1, gz(y1)),
          _w(y2, gz(y2)),
          _w(y2, gz(y2) - k * pillar),
        ],
        null,
        toward: way,
      );
      body.face(
        [
          _w(y2, 0),
          _w(y2, k * 0.5),
          _w(_S.roofY(hs, 0.5), k * 0.5),
          _w(_S.roofY(hs, 0), 0),
        ],
        null,
        toward: way,
      );
      body.face(
        [
          _w(y2, k * 0.5),
          _w(y2, gz(y2)),
          _w(_S.roofEdgeY, gz(_S.roofEdgeY)),
          _w(_S.roofY(hs, 0.5), k * 0.5),
        ],
        null,
        toward: way,
      );
    }
    f('glass.windscreen', glass: true).quad(
      _w(y1, -(_S.glassZ(y1) - pillar)),
      _w(y1, _S.glassZ(y1) - pillar),
      _w(y2, _S.glassZ(y2) - pillar),
      _w(y2, -(_S.glassZ(y2) - pillar)),
      _none,
      toward: way,
    );
  }

  void roof() {
    final roof = f('roof');
    const hs = _S.headerS, zs = [0.0, 0.5, 0.585];
    Vector3 r(double s, double z) =>
        s == hs ? _w(_S.roofY(hs, z), z) : _S.at(s, _S.roofY(s, z), z);
    final rows = [hs, 1.9, 2.6, _S.roofRearS];
    for (final k in [1.0, -1.0]) {
      for (var i = 0; i + 1 < rows.length; i++) {
        for (var j = 0; j + 1 < zs.length; j++) {
          roof.bent(
            r(rows[i], k * zs[j]),
            r(rows[i], k * zs[j + 1]),
            r(rows[i + 1], k * zs[j + 1]),
            r(rows[i + 1], k * zs[j]),
            null,
            toward: _up,
          );
        }
      }
    }
  }

  // --- The tail ---------------------------------------------------------

  Vector3 _t(double y, double z, [double depth = 0]) =>
      _S.at(_S.tailS(y) - depth, y, z);

  void tail() {
    final panel = f('panel.rear');
    const y0 = _S.panelY0, yh = _S.hatchY0 - shutGap, top = _S.rearFootY;
    const lz = _S.hatchLowZ + shutGap;
    const tz0 = _S.tailZ0, tz1 = _S.tailZ1, ty0 = _S.tailY0, ty1 = _S.tailY1;
    for (final k in [1.0, -1.0]) {
      final name = k > 0 ? 'right' : 'left';
      void flat(
        double ya,
        double yb,
        double za,
        double zb,
        double zc,
        double zd,
      ) {
        panel.face(
          [_t(ya, k * za), _t(ya, k * zb), _t(yb, k * zc), _t(yb, k * zd)],
          null,
          toward: _aft,
        );
      }

      // Under the hatch; round the lamp's socket.
      flat(y0, yh, 0, lz, lz, 0);
      flat(y0, ty0, lz, _S.tailZ(y0), _S.tailZ(ty0), lz);
      flat(ty0, ty1, lz, tz0, tz0, lz);
      flat(ty0, ty1, tz1, _S.tailZ(ty0), _S.tailZ(ty1), tz1);
      flat(ty1, top, lz, _S.tailZ(ty1), _S.tailZ(top), lz);
      const sd = _S.socketDepth;
      void wall(double ya, double za, double yb, double zb, Vector3 way) {
        panel.face(
          [
            _t(ya, k * za),
            _t(yb, k * zb),
            _t(yb, k * zb, sd),
            _t(ya, k * za, sd),
          ],
          _chrome,
          toward: way,
        );
      }

      wall(ty0, tz0, ty0, tz1, _up);
      wall(ty1, tz0, ty1, tz1, _down);
      wall(ty0, tz0, ty1, tz0, Vector3(0, 0, k));
      wall(ty0, tz1, ty1, tz1, Vector3(0, 0, -k));
      f('light.tail.$name').face(
        [
          _t(ty1, k * tz1, sd),
          _t(ty1, k * tz0, sd),
          _t(ty0, k * tz0, sd),
          _t(ty0, k * tz1, sd),
        ],
        Whole(Atlas.tail),
        toward: _aft,
        lamp: true,
      );
    }
    // The exhaust's tip under the bumper.
    List<Vector3> ring(double s) => [
      for (var i = 0; i < 6; i++)
        _S.at(
          s,
          0.115 + 0.026 * math.sin(i * math.pi / 3),
          -0.39 + 0.026 * math.cos(i * math.pi / 3),
        ),
    ];
    f('exhaust').loft([ring(3.1), ring(3.285)], _chrome, cap: _well);
  }

  // --- The hatch --------------------------------------------------------

  void hatch() {
    final lid = f('hatch', mover: 'hatch');
    Vector3 h(double y, double z, [double depth = 0]) =>
        _S.at(_S.hatchS(y) - depth, y, z);
    const y0 = _S.hatchY0, yb = _S.rearFootY, lz = _S.hatchLowZ - shutGap;
    const g0 = 0.9, g1 = 1.3, g2 = 1.335, rail = 0.04, low = 0.035, in3 = 0.03;
    final up = yb + shutGap;
    double hz(double y) => _S.hatchZ(y);
    double roofEnd(double z) => _S.roofY(_S.roofRearS, z) - 0.004;
    for (final k in [1.0, -1.0]) {
      // Below the belt: the skin, its edges and its inner face.
      lid.face(
        [_t(y0, 0), _t(y0, k * lz), _t(yb, k * lz), _t(yb, 0)],
        null,
        toward: _aft,
      );
      lid.face(
        [
          _t(y0, 0, low),
          _t(y0, k * lz, low),
          _t(yb, k * lz, low),
          _t(yb, 0, low),
        ],
        _plastic,
        toward: _fwd,
      );
      lid.face(
        [_t(y0, 0), _t(y0, k * lz), _t(y0, k * lz, low), _t(y0, 0, low)],
        _jamb,
        toward: _down,
      );
      lid.face(
        [
          _t(y0, k * lz),
          _t(yb, k * lz),
          _t(yb, k * lz, low),
          _t(y0, k * lz, low),
        ],
        _jamb,
        toward: Vector3(0, 0, k),
      );
      // Above it: the frame round the glass, and its inner faces.
      final frame = [
        [h(up, 0), h(up, k * hz(up)), h(g0, k * hz(g0)), h(g0, 0)],
        [
          h(g0, k * (hz(g0) - rail)),
          h(g0, k * hz(g0)),
          h(g1, k * hz(g1)),
          h(g1, k * (hz(g1) - rail)),
        ],
        [h(g1, 0), h(g1, k * hz(g1)), h(g2, k * hz(g2)), h(g2, 0)],
      ];
      for (final q in frame) {
        lid.face(q, _trim, toward: _aft);
      }
      for (final (ya, yc) in [(up, g0), (g1, g2)]) {
        lid.face(
          [
            h(ya, 0, in3),
            h(ya, k * (hz(ya) - 0.01), in3),
            h(yc, k * (hz(yc) - 0.01), in3),
            h(yc, 0, in3),
          ],
          _plastic,
          toward: _fwd,
        );
      }
      lid.face(
        [
          h(g0, k * (hz(g0) - rail), in3),
          h(g0, k * (hz(g0) - 0.01), in3),
          h(g1, k * (hz(g1) - 0.01), in3),
          h(g1, k * (hz(g1) - rail), in3),
        ],
        _plastic,
        toward: _fwd,
      );
      // Its shoulder's underside, where it widens over the lamps.
      lid.face(
        [
          h(up, k * lz),
          h(up, k * hz(up)),
          h(up, k * (hz(up) - 0.01), in3),
          h(up, k * lz, in3),
        ],
        _jamb,
        toward: _down,
      );
      // Its top, up to the roof's edge.
      const front = _S.roofRearS + 0.006;
      final zs = [0.0, 0.5, hz(g2)];
      for (var j = 0; j + 1 < zs.length; j++) {
        final za = zs[j], zb = zs[j + 1];
        lid.bent(
          h(g2, k * za),
          h(g2, k * zb),
          _S.at(front, roofEnd(zb), k * zb),
          _S.at(front, roofEnd(za), k * za),
          null,
          toward: Vector3(-0.3, 1, 0),
        );
      }
    }
    f('glass.hatch', mover: 'hatch', glass: true).quad(
      h(g0, -(hz(g0) - rail), 0.012),
      h(g0, hz(g0) - rail, 0.012),
      h(g1, hz(g1) - rail, 0.012),
      h(g1, -(hz(g1) - rail), 0.012),
      _none,
      toward: _aft,
    );
    // The number plate and the grip over it.
    f('plate.rear', mover: 'hatch').face(
      [
        _t(0.7025, -0.165, -0.004),
        _t(0.7025, 0.165, -0.004),
        _t(0.5375, 0.165, -0.004),
        _t(0.5375, -0.165, -0.004),
      ],
      Whole(Atlas.plate),
      toward: _aft,
    );
  }

  // --- The underside ----------------------------------------------------

  void underside() {
    final u = f('under');
    const y = _S.base, w = _S.wellZ;
    const z = _S.w2 - 0.02;
    const f0 = _S.frontAxle - _S.archR, f1 = _S.frontAxle + _S.archR;
    const r0 = _S.rearAxle - _S.archR, r1 = _S.rearAxle + _S.archR;
    void rect(double sa, double sb, double half) => u.quad(
      _S.at(sa, y, -half),
      _S.at(sa, y, half),
      _S.at(sb, y, half),
      _S.at(sb, y, -half),
      _under,
      toward: _down,
      slab: 0.75,
    );
    rect(f0, f1, w);
    rect(f1, r0, z);
    rect(r0, r1, w);
    for (final k in [1.0, -1.0]) {
      u.face(
        [
          _S.at(0.075, y, 0),
          _S.at(0.075, y, k * 0.49),
          _S.at(_S.cornerS, y, k * z),
          _S.at(f0, y, k * z),
          _S.at(f0, y, 0),
        ],
        _under,
        toward: _down,
      );
      u.face(
        [
          _S.at(r1, y, 0),
          _S.at(r1, y, k * z),
          _S.at(3.225, y, k * 0.5),
          _S.at(3.225, y, 0),
        ],
        _under,
        toward: _down,
      );
    }
  }

  // --- The cabin's floor, walls and roof lining -----------------------------

  void cabin() {
    final c = f('cabin');
    const fy = _S.floorY, tz = _S.trimZ, b0 = _S.bulkheadS, b1 = _S.bootEndS;
    const j0 = _S.doorS0 - 0.002, j1 = _S.doorS1 + shutGap;
    const kickY = 0.79, trimY = 0.82;
    c.quad(
      _S.at(b0, fy, -tz),
      _S.at(b0, fy, tz),
      _S.at(b1, fy, tz),
      _S.at(b1, fy, -tz),
      _carpet,
      toward: _up,
      slab: 0.55,
    );
    c.quad(
      _S.at(b0, fy, -tz),
      _S.at(b0, fy, tz),
      _S.at(b0, 0.795, tz),
      _S.at(b0, 0.795, -tz),
      _dark,
      toward: _aft,
    );
    f('headliner').quad(
      _S.at(1.41, _S.headlinerY, -0.553),
      _S.at(1.41, _S.headlinerY, 0.553),
      _S.at(3.03, _S.headlinerY, 0.553),
      _S.at(3.03, _S.headlinerY, -0.553),
      _liner,
      toward: _down,
    );
    // The boot's end: under the hatch's opening and beside it.
    const sillTop = 0.515, hz = _S.hatchLowZ + shutGap;
    c.quad(
      _S.at(b1, fy, -tz),
      _S.at(b1, fy, tz),
      _S.at(b1, sillTop, tz),
      _S.at(b1, sillTop, -tz),
      _plastic,
      toward: _fwd,
    );
    c.quad(
      _S.at(b1, sillTop, -hz),
      _S.at(b1, sillTop, hz),
      _S.at(3.253, sillTop, hz),
      _S.at(3.253, sillTop, -hz),
      _jamb,
      toward: _up,
    );
    for (final k in [1.0, -1.0]) {
      Vector3 p(double s, double y, double z) => _S.at(s, y, k * z);
      final inn = Vector3(0, 0, -k);
      const sillZ = _S.w2 - 0.015;
      // Beside the seats: carpet out to the door, the sill's top.
      c.quad(
        p(j0, fy, tz),
        p(j1, fy, tz),
        p(j1, fy, 0.6),
        p(j0, fy, 0.6),
        _carpet,
        toward: _up,
        slab: 0.55,
      );
      c.quad(
        p(j0, fy, 0.6),
        p(j1, fy, 0.6),
        p(j1, fy, sillZ),
        p(j0, fy, sillZ),
        _trim,
        toward: _up,
      );
      // Ahead of the door: the footwell's side and the door's front
      // post.
      c.face(
        [p(b0, fy, tz), p(j0, fy, tz), p(j0, kickY, tz), p(b0, kickY, tz)],
        _plastic,
        toward: inn,
      );
      c.face(
        [
          p(j0, fy, tz),
          p(j0, fy, sillZ),
          p(j0, kickY, sillZ),
          p(j0, kickY, tz),
        ],
        _jamb,
        toward: _aft,
      );
      // Behind it: the back post, the side trim over the wheel arch and
      // its top under the quarter window.
      final jy = _S.beltY(j1) - 0.004;
      c.face(
        [p(j1, fy, tz), p(j1, fy, sillZ), p(j1, jy, sillZ), p(j1, jy, tz)],
        _jamb,
        toward: _fwd,
      );
      c.quad(
        p(j1, fy, tz),
        p(b1, fy, tz),
        p(b1, trimY, tz),
        p(j1, trimY, tz),
        _plastic,
        toward: inn,
      );
      double shelfZ(double s) => _S.glassZ(_S.beltY(s)) - 0.02;
      c.bent(
        p(j1, trimY, tz),
        p(b1, trimY, tz),
        p(b1, _S.beltY(b1) + 0.001, shelfZ(b1)),
        p(j1, _S.beltY(j1) + 0.001, shelfZ(j1)),
        _plastic,
        toward: _up,
      );
      // Beside the hatch's opening.
      c.face(
        [
          p(b1, sillTop, hz),
          p(b1, sillTop, tz),
          p(b1, trimY, tz),
          p(b1, trimY, hz),
        ],
        _plastic,
        toward: _fwd,
      );
      c.face(
        [
          p(b1, sillTop, hz),
          p(_S.tailS(sillTop) - 0.002, sillTop, hz),
          p(_S.tailS(_S.rearFootY) - 0.002, _S.rearFootY, hz),
          p(b1, _S.rearFootY, hz),
        ],
        _jamb,
        toward: inn,
      );
    }
  }

  // --- The dash ---------------------------------------------------------

  void dash() {
    final dash = f('dash');
    const b0 = _S.bulkheadS, j0 = _S.doorS0 + 0.006, ds = _S.dashS;
    const half = 0.585, brow = 1.03, topY = 0.8, browY = 0.74, lowY = 0.6;
    double shelfY(double s) => 0.797 + (s - b0) * 0.003 / (brow - b0);
    // Its top, from the windscreen's foot back to the brow (wider ahead
    // of the doors).
    dash.quad(
      _S.at(b0, shelfY(b0), -half),
      _S.at(b0, shelfY(b0), half),
      _S.at(brow, topY, half),
      _S.at(brow, topY, -half),
      _dark,
      toward: _up,
    );
    const j = _S.doorS0 - shutGap;
    for (final k in [1.0, -1.0]) {
      dash.face(
        [
          _S.at(b0, shelfY(b0), k * half),
          _S.at(b0, shelfY(b0), k * 0.645),
          _S.at(j, shelfY(j), k * 0.645),
          _S.at(j, shelfY(j), k * half),
        ],
        _dark,
        toward: _up,
      );
      dash.face(
        [
          _S.at(j0, shelfY(j0), k * half),
          _S.at(brow, topY, k * half),
          _S.at(ds, browY, k * half),
          _S.at(ds, lowY, k * half),
          _S.at(j0, 0.56, k * half),
        ],
        _dark,
        toward: Vector3(0, 0, k),
      );
    }
    dash.quad(
      _S.at(brow, topY, -half),
      _S.at(brow, topY, half),
      _S.at(ds, browY, half),
      _S.at(ds, browY, -half),
      _dark,
      toward: Vector3(-1, 1, 0),
    );
    // Its face: the dials on the driver's side.
    dash.face(
      [
        _S.at(ds, browY, -half),
        _S.at(ds, browY, half),
        _S.at(ds, lowY, half),
        _S.at(ds, lowY, -half),
      ],
      Whole(Atlas.dash, flip: d < 0),
      toward: _aft,
    );
    dash.quad(
      _S.at(ds, lowY, -half),
      _S.at(ds, lowY, half),
      _S.at(j0, 0.56, half),
      _S.at(j0, 0.56, -half),
      _dark,
      toward: _down,
    );
    // The hood over the dials.
    final zd = d * _S.hipZ;
    dash.box(
      _S.at(brow, topY + 0.0008, zd - 0.14),
      _S.at(0.95, 0.84, zd + 0.14),
      _dark,
      skip: {'-y'},
    );
  }

  // --- The seats --------------------------------------------------------

  void seats() {
    void seat(
      String name,
      double hipS,
      double zc,
      double half, {
      required double topY,
      bool head = false,
    }) {
      final s = f(name);
      final front = hipS - 0.33, back = hipS + 0.15;
      // A plinth, the cushion (pleated on top).
      s.box(
        _S.at(back - 0.04, _S.floorY + 0.0006, zc - half + 0.05),
        _S.at(front + 0.06, 0.27, zc + half - 0.05),
        _dark,
        skip: {'+y', '-y'},
      );
      s.box(
        _S.at(back, 0.27, zc - half),
        _S.at(front, _S.cushionY, zc + half),
        _seat,
        covers: {'+y': Whole(Atlas.insert)},
      );
      // The backrest, leaning back.
      const by = _S.cushionY + 0.005;
      final ht = half - 0.02;
      Vector3 fb(double z) => _S.at(hipS + 0.11, by, zc + z);
      Vector3 bb(double z) => _S.at(hipS + 0.21, by, zc + z);
      Vector3 ft(double z) => _S.at(hipS + 0.25, topY, zc + z);
      Vector3 bt(double z) => _S.at(hipS + 0.33, topY, zc + z);
      s.face(
        [ft(-ht), fb(-half), fb(half), ft(ht)],
        Whole(Atlas.insert),
        toward: Vector3(1, 0.3, 0),
      );
      s.face([bt(ht), bt(-ht), bb(-half), bb(half)], _seat, toward: _aft);
      for (final k in [1.0, -1.0]) {
        s.face(
          [ft(k * ht), fb(k * half), bb(k * half), bt(k * ht)],
          _seat,
          toward: Vector3(0, 0, k),
        );
      }
      s.face([ft(-ht), ft(ht), bt(ht), bt(-ht)], _seat, toward: _up);
      if (head) {
        s.box(
          _S.at(hipS + 0.325, topY + 0.005, zc - 0.11),
          _S.at(hipS + 0.255, topY + 0.17, zc + 0.11),
          _seat,
          skip: {'-y'},
        );
      }
    }

    seat(
      'seat.front.right',
      _S.frontHipS,
      _S.hipZ,
      0.22,
      topY: 0.95,
      head: true,
    );
    seat(
      'seat.front.left',
      _S.frontHipS,
      -_S.hipZ,
      0.22,
      topY: 0.95,
      head: true,
    );
    seat('seat.rear', _S.rearHipS, 0, 0.47, topY: 0.84);
  }

  // --- The steering wheel, the pedals, the gear lever ----------------------

  void controls() {
    final zd = d * _S.hipZ;
    final st = f('steering');
    final hub = _S.at(_S.wheelS, _S.wheelY, zd);
    final axis = (hub - _S.at(_S.columnS0, _S.columnY0, zd)).normalized();
    final across = Vector3(0, 0, 1), upw = across.cross(axis).normalized();
    const r = _S.wheelR, rim = 0.03, n = 8, t = 0.012;
    Vector3 on(int i, double rad, double off) {
      final a = 2 * math.pi * (i + 0.5) / n;
      return hub +
          across * (rad * math.cos(a)) +
          upw * (rad * math.sin(a)) +
          axis * off;
    }

    for (var i = 0; i < n; i++) {
      final a = 2 * math.pi * (i + 1) / n;
      final radial = across * math.cos(a) + upw * math.sin(a);
      st.face(
        [
          on(i, r - rim, t),
          on(i, r, t),
          on(i + 1, r, t),
          on(i + 1, r - rim, t),
        ],
        _grip,
        toward: axis,
      );
      st.face(
        [
          on(i, r - rim, -t),
          on(i, r, -t),
          on(i + 1, r, -t),
          on(i + 1, r - rim, -t),
        ],
        _grip,
        toward: -axis,
      );
      st.face(
        [on(i, r, t), on(i + 1, r, t), on(i + 1, r, -t), on(i, r, -t)],
        _grip,
        toward: radial,
      );
      st.face(
        [
          on(i, r - rim, t),
          on(i + 1, r - rim, t),
          on(i + 1, r - rim, -t),
          on(i, r - rim, -t),
        ],
        _grip,
        toward: -radial,
      );
    }
    // Two spokes and the pad over the hub.
    Vector3 sp(double x, double y, double off) =>
        hub + across * x + upw * y + axis * off;
    const reach = (r - rim) * 0.9;
    for (final off in [0.008, -0.008]) {
      st.face(
        [
          sp(-reach, 0.012, off),
          sp(reach, 0.012, off),
          sp(reach, -0.04, off),
          sp(-reach, -0.04, off),
        ],
        _dark,
        toward: axis * off.sign,
      );
    }
    st.loft(
      [
        [
          sp(-0.06, 0.035, 0.01),
          sp(0.06, 0.035, 0.01),
          sp(0.06, -0.05, 0.01),
          sp(-0.06, -0.05, 0.01),
        ],
        [
          sp(-0.05, 0.028, 0.035),
          sp(0.05, 0.028, 0.035),
          sp(0.05, -0.042, 0.035),
          sp(-0.05, -0.042, 0.035),
        ],
      ],
      _dark,
      open: 'first',
    );
    // The column, from the dash to the wheel.
    final from = _S.dashS + 0.014;
    final fy =
        _S.columnY0 +
        (from - _S.columnS0) *
            (_S.wheelY - _S.columnY0) /
            (_S.wheelS - _S.columnS0);
    st.bar(_S.at(from, fy, zd), hub - axis * 0.02, 0.045, _dark);

    // The pedals: clutch, brake, accelerator.
    final pedals = f('pedals');
    for (final (z, w, top) in [
      (-0.1, 0.03, 0.36),
      (0.0, 0.035, 0.36),
      (0.1, 0.022, 0.39),
    ]) {
      pedals.box(
        _S.at(0.815, 0.29, zd + z - w),
        _S.at(0.8, top, zd + z + w),
        Fitted(Atlas.pedal),
      );
    }

    // The gear lever: a gaiter, the stick, the knob.
    final lever = f('lever');
    List<Vector3> sq(double s, double y, double h) => [
      _S.at(s - h, y, -h),
      _S.at(s - h, y, h),
      _S.at(s + h, y, h),
      _S.at(s + h, y, -h),
    ];
    lever.loft(
      [sq(1.45, _S.floorY + 0.0006, 0.055), sq(1.45, 0.3, 0.014)],
      _dark,
      open: 'both',
    );
    lever.loft(
      [sq(1.45, 0.3, 0.011), sq(1.44, 0.47, 0.011)],
      _chrome,
      open: 'both',
    );
    lever.loft([sq(1.44, 0.47, 0.022), sq(1.44, 0.515, 0.022)], _dark);
  }

  // --- The engine bay ---------------------------------------------------

  void bay() {
    final bay = f('bay');
    const z = _S.bayZ, s0 = _S.bayS0, s1 = _S.bayS1, y0 = _S.bayY0;
    double lid(double s) => _S.bonnetY(math.min(s, _S.bonnetS1)) - 0.03;
    const slamY = 0.612;
    // Its floor, the bulkhead, the slam panel and the ledge behind the
    // nose.
    bay.quad(
      _S.at(s0, y0, -z),
      _S.at(s0, y0, z),
      _S.at(s1, y0, z),
      _S.at(s1, y0, -z),
      _under,
      toward: _up,
    );
    bay.quad(
      _S.at(s1, y0, -z),
      _S.at(s1, y0, z),
      _S.at(s1, 0.78, z),
      _S.at(s1, 0.78, -z),
      _bay,
      toward: _fwd,
    );
    bay.quad(
      _S.at(s0, y0, -z),
      _S.at(s0, y0, z),
      _S.at(s0, slamY, z),
      _S.at(s0, slamY, -z),
      _bay,
      toward: _aft,
    );
    bay.quad(
      _S.at(0.072, slamY, -z),
      _S.at(0.072, slamY, z),
      _S.at(s0, slamY, z),
      _S.at(s0, slamY, -z),
      _bay,
      toward: _up,
    );
    bay.quad(
      _S.at(0.04, 0.63, -0.52),
      _S.at(0.04, 0.63, 0.52),
      _S.at(0.072, slamY, z),
      _S.at(0.072, slamY, -z),
      _bay,
      toward: _up,
    );
    for (final k in [1.0, -1.0]) {
      Vector3 p(double s, double y, double zz) => _S.at(s, y, k * zz);
      final inn = Vector3(0, 0, -k);
      // The inner wing: its wall, its ledge under the bonnet's edge.
      bay.face(
        [
          p(s0, y0, z),
          p(s1, y0, z),
          p(s1, lid(s1), z),
          p(_S.cornerS, lid(_S.cornerS), z),
          p(s0, slamY, z),
        ],
        _bay,
        toward: inn,
      );
      const e = _S.bonnetZ + 0.002;
      const c = _S.cornerS, b1 = _S.bonnetS1;
      bay.face(
        [
          p(c, lid(c), z),
          p(b1, lid(b1), z),
          p(b1, lid(b1), e),
          p(c, lid(c), e),
        ],
        _bay,
        toward: _up,
      );
      bay.face(
        [
          p(c, lid(c), e),
          p(b1, lid(b1), e),
          p(b1, lid(b1) + 0.028, e),
          p(c, lid(c) + 0.028, e),
        ],
        _bay,
        toward: inn,
      );
    }
    // A plain stock engine, across the car: block, cam cover, gearbox,
    // battery, air box, radiator.
    final e = f('engine');
    const sit = y0 + 0.0006;
    e.box(_S.at(0.56, sit, -0.3), _S.at(0.3, 0.5, 0.12), _iron, skip: {'-y'});
    e.box(
      _S.at(0.5, 0.5006, -0.28),
      _S.at(0.34, 0.56, 0.1),
      Fitted(Atlas.cover),
      skip: {'-y'},
    );
    e.box(
      _S.at(0.53, sit, 0.125),
      _S.at(0.33, 0.44, 0.38),
      _alloy,
      skip: {'-y'},
    );
    e.box(
      _S.at(0.72, sit, -0.46),
      _S.at(0.58, 0.44, -0.3),
      Fitted(Atlas.battery),
      skip: {'-y'},
    );
    e.box(_S.at(0.28, sit, 0.2), _S.at(0.14, 0.46, 0.46), _trim, skip: {'-y'});
    e.box(
      _S.at(0.14, sit, -0.3),
      _S.at(0.115, 0.55, 0.18),
      Fitted(Atlas.radiator),
      skip: {'-y'},
    );
  }

  // --- The wheels -------------------------------------------------------

  void wheels() {
    for (final (axle, s, track) in [
      ('front', hotHatch.frontAxleS, hotHatch.trackF),
      ('rear', hotHatch.rearAxleS, hotHatch.trackR),
    ]) {
      for (final (side, sign) in [('left', -1.0), ('right', 1.0)]) {
        _wheels.add(
          CarPiece(
            'wheel.$axle.$side',
            steelWheel(
              radius: hotHatch.wheelRadius,
              width: hotHatch.wheelWidth,
              sign: sign,
            ),
            position: Vector3(
              hotHatch.x(s),
              hotHatch.wheelRadius,
              sign * track / 2,
            ),
            wheel: true,
          ),
        );
      }
    }
  }
}
