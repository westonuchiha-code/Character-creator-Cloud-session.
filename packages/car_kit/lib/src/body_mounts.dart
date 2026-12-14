/// The mounts a body publishes, worked out from its size and outline.
/// (When a body's panels are modelled its mounts are measured from them;
/// these keep the same names and kinds.)
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart' show Vector3;

import 'bodies/bodies.dart';
import 'design.dart';
import 'mounts.dart';

/// Every mount of [b], its cabin on the [drive] side.
CarMounts mountsFor(CarBody b, Drive drive) {
  final w2 = b.width / 2, clr = b.clearance, l = b.length;
  final out = <CarMount>[];
  // Both sides of a mount made on the right.
  void pair(CarMount right) => out
    ..add(right)
    ..add(right.mirrored());
  final front = Vector3(1, 0, 0), back = Vector3(-1, 0, 0);
  final up = Vector3(0, 1, 0), rightOut = Vector3(0, 0, 1);

  // Lights, grille, bumpers, plates.
  final headY = math.max(clr + 0.15, b.lowerTop(0) - 0.14);
  pair(
    OpeningMount(
      MountKind.headSocket,
      CarSide.right,
      centre: Vector3(b.x(0), headY, w2 - 0.22),
      width: 0.2,
      height: 0.12,
      facing: front,
      depth: 0.04,
    ),
  );
  final tailY = math.max(clr + 0.2, math.min(b.lowerTop(l) - 0.15, clr + 0.55));
  pair(
    OpeningMount(
      MountKind.tailSocket,
      CarSide.right,
      centre: Vector3(b.x(l), tailY, w2 - 0.16),
      width: 0.16,
      height: 0.14,
      facing: back,
      depth: 0.03,
    ),
  );
  out.add(
    OpeningMount(
      MountKind.grille,
      CarSide.centre,
      centre: Vector3(b.x(0), headY, 0),
      width: b.width * 0.35,
      height: 0.1,
      facing: front,
    ),
  );
  List<Vector3> across(double x, double y) => [
    for (var i = 0; i <= 4; i++) Vector3(x, y, -w2 + b.width * i / 4),
  ];
  // A box's bumpers are part of it (`own`): a flat face up to under the
  // lamps.
  List<BumperSection> face(double x, double sign, double top) => [
    for (final y in [clr, top])
      BumperSection(y, sign * x, w2, Vector3(x, y, w2)),
  ];
  double bumperTop(double lampY) =>
      math.min(clr + 0.3, math.max(clr + 0.08, lampY));
  final bumperTopF = bumperTop(headY - 0.075);
  final bumperTopR = bumperTop(tailY - 0.085);
  out
    ..add(
      BumperMount(
        MountKind.bumperF,
        line: across(b.x(0), clr + 0.12),
        outward: front,
        groundHeight: clr,
        sections: face(b.x(0), 1, bumperTopF),
        own: true,
      ),
    )
    ..add(
      BumperMount(
        MountKind.bumperR,
        line: across(b.x(l), clr + 0.12),
        outward: back,
        groundHeight: clr,
        sections: face(b.x(l), -1, bumperTopR),
        own: true,
      ),
    )
    ..add(
      OpeningMount(
        MountKind.plateF,
        CarSide.centre,
        centre: Vector3(b.x(0), clr + 0.16, 0),
        width: 0.33,
        height: 0.165,
        facing: front,
      ),
    )
    ..add(
      OpeningMount(
        MountKind.plateR,
        CarSide.centre,
        centre: Vector3(b.x(l), clr + 0.25, 0),
        width: 0.33,
        height: 0.165,
        facing: back,
      ),
    );

  // Wheels and sills.
  final r = b.archRadius;
  for (final (axle, s, track) in [
    (Axle.front, b.frontAxleS, b.trackF),
    (Axle.rear, b.rearAxleS, b.trackR),
  ]) {
    pair(
      ArchMount(
        CarSide.right,
        axle: axle,
        hub: Vector3(b.x(s), b.wheelRadius, track / 2),
        archRadius: r,
        // (Out to the side, in past the stock wheel's back by a well's
        // room.)
        archWidth: w2 - (track / 2 - b.wheelWidth / 2) + 0.04,
        maxWheelRadius: r - 0.025,
        maxWheelWidth: 2 * (w2 - track / 2),
        wheelRadius: b.wheelRadius,
        wheelWidth: b.wheelWidth,
        steers: axle == Axle.front,
      ),
    );
  }
  pair(
    LineMount(
      MountKind.sill,
      CarSide.right,
      line: [
        Vector3(b.x(b.frontAxleS + r), clr + 0.04, w2),
        Vector3(b.x(b.rearAxleS - r), clr + 0.04, w2),
      ],
      outward: rightOut,
      groundHeight: clr,
    ),
  );

  // Panels on top.
  final cabinFoot = b.cabin.first.$1;
  if (b.bonnet) {
    const s0 = 0.03;
    final s1 = cabinFoot - 0.02, hw = w2 - 0.06;
    final y0 = b.lowerTop(s0), y1 = b.lowerTop(s1);
    out.add(
      PanelMount(
        MountKind.bonnet,
        CarSide.centre,
        outline: [
          Vector3(b.x(s0), y0, -hw),
          Vector3(b.x(s0), y0, hw),
          Vector3(b.x(s1), y1, hw),
          Vector3(b.x(s1), y1, -hw),
        ],
        normal: Vector3((y1 - y0) / (s1 - s0), 1, 0)..normalize(),
        hingeFrom: Vector3(b.x(s1), y1, -hw),
        hingeTo: Vector3(b.x(s1), y1, hw),
      ),
    );
  }
  final (r0, r1) = b.roofSpan;
  final roofW = b.cabinHalfWidth(1) - 0.02;
  final roofY = b.cabinTop((r0 + r1) / 2)!;
  out.add(
    PanelMount(
      MountKind.roof,
      CarSide.centre,
      outline: [
        Vector3(b.x(r0), roofY, -roofW),
        Vector3(b.x(r0), roofY, roofW),
        Vector3(b.x(r1), roofY, roofW),
        Vector3(b.x(r1), roofY, -roofW),
      ],
      normal: up,
    ),
  );
  if (b.deck case (final d0, final d1)) {
    final hw = w2 - 0.12;
    out.add(
      PanelMount(
        MountKind.deck,
        CarSide.centre,
        outline: [
          Vector3(b.x(d0), b.top(d0), -hw),
          Vector3(b.x(d0), b.top(d0), hw),
          Vector3(b.x(d1), b.top(d1), hw),
          Vector3(b.x(d1), b.top(d1), -hw),
        ],
        normal: up,
      ),
    );
  }

  // Mirrors.
  final ms = b.mirrorS ?? cabinFoot + 0.05;
  pair(
    PointMount(
      MountKind.mirror,
      CarSide.right,
      at: Vector3(b.x(ms), b.lowerTop(ms) + 0.08, w2),
      facing: back,
    ),
  );

  // Doors.
  final sillY = clr + 0.08;
  // The glasshouse's half width at a point of its side (as the grey box
  // is built: leaning in to the roof).
  final roofTop = b.cabin.map((p) => p.$2).reduce(math.max);
  double half(double s, double y) {
    final foot = b.lowerTop(s);
    return b.cabinHalfWidth(
      roofTop - foot < 1e-6 ? 0 : (y - foot) / (roofTop - foot),
    );
  }

  for (final (i, d) in b.doors.indexed) {
    final tag = b.doors.length == 1 ? '' : (i == 0 ? 'front' : 'rear');
    final x0 = b.x(d.fromS), x1 = b.x(d.toS);
    // (Its top corners lean in with the glasshouse.)
    Vector3 topAt(double s) {
      final y = b.top(s) - 0.03;
      return Vector3(b.x(s), y, y > b.lowerTop(s) ? half(s, y) : w2);
    }

    final cut = [
      Vector3(x0, sillY, w2),
      Vector3(x1, sillY, w2),
      topAt(d.toS),
      topAt(d.fromS),
    ];
    // Its window: on the glasshouse's side, clear of the windscreen's
    // slope, under the roof's edge.
    final sa = d.fromS + 0.05, sb = d.toS - 0.05;
    final st = d.fromS + 0.35 * (d.toS - d.fromS);
    var glass = const <Vector3>[];
    final ta = b.cabinTop(st), tb = b.cabinTop(sb);
    if (ta != null && tb != null && b.cabinTop(sa) != null) {
      final top = math.min(ta, tb) - 0.07;
      final foot = math.max(b.lowerTop(sa), b.lowerTop(sb)) + 0.02;
      if (top - foot >= 0.2) {
        Vector3 g(double s, double y) => Vector3(b.x(s), y, half(s, y));
        glass = [g(sa, foot), g(sb, foot), g(sb, top), g(st, top)];
      }
    }
    final belt = b.lowerTop(d.fromS);
    final DoorMount right = switch (d.kind) {
      DoorKind.sliding => DoorMount(
        MountKind.door,
        CarSide.right,
        door: d.kind,
        cut: cut,
        hingeFrom: Vector3(x0, sillY, w2),
        hingeTo: Vector3(b.x(d.toS + (d.toS - d.fromS)), sillY, w2),
        openAngle: 0,
        slide: d.toS - d.fromS,
        glass: glass,
        tag: tag,
      ),
      DoorKind.gullwing => DoorMount(
        MountKind.door,
        CarSide.right,
        door: d.kind,
        cut: cut,
        hingeFrom: Vector3(x0, b.height - 0.01, 0.15),
        hingeTo: Vector3(x1, b.height - 0.01, 0.15),
        openAngle: 80 * math.pi / 180,
        glass: glass,
        tag: tag,
      ),
      _ => DoorMount(
        MountKind.door,
        CarSide.right,
        door: d.kind,
        cut: cut,
        hingeFrom: Vector3(x0, sillY, w2),
        hingeTo: Vector3(x0, belt, w2),
        openAngle: (d.kind == DoorKind.scissor ? 80 : 70) * math.pi / 180,
        glass: glass,
        tag: tag,
      ),
    };
    if (d.oneSide == CarSide.left) {
      out.add(right.mirrored());
    } else if (d.oneSide == CarSide.right) {
      out.add(right);
    } else {
      pair(right);
    }
  }

  // The back opening.
  if (b.hatch case final h?) {
    final hw = w2 - 0.1, xr = b.x(l);
    final top = h.topY ?? b.top(l - 0.06) - 0.03;
    final rect = [
      Vector3(xr, h.bottomY, -hw),
      Vector3(xr, h.bottomY, hw),
      Vector3(xr, top, hw),
      Vector3(xr, top, -hw),
    ];
    // A lift-up hatch's window: the glasshouse's back face, inside its
    // edges.
    List<Vector3> backGlass() {
      final c = b.cabin;
      final (sp, yp) = c[c.length - 2];
      final sq = c.last.$1, yq = b.lowerTop(c.last.$1);
      // (A boot lid behind the cabin has no window in it.)
      if (h.kind != DoorKind.liftgate || yp - yq < 0.3 || l - sq > 0.12) {
        return const [];
      }
      Vector3 g(double t, double side) {
        final s = sq + (sp - sq) * t, y = yq + (yp - yq) * t;
        return Vector3(b.x(s), y, side * (half(s, y) - 0.07));
      }

      return [g(0.2, -1), g(0.2, 1), g(0.85, 1), g(0.85, -1)];
    }

    out.add(switch (h.kind) {
      DoorKind.dropSide => DoorMount(
        MountKind.hatch,
        CarSide.centre,
        door: h.kind,
        cut: rect,
        hingeFrom: rect[0],
        hingeTo: rect[1],
        openAngle: math.pi / 2,
      ),
      DoorKind.barn => DoorMount(
        MountKind.hatch,
        CarSide.centre,
        door: h.kind,
        cut: rect,
        hingeFrom: rect[1],
        hingeTo: rect[2],
        openAngle: math.pi / 2,
      ),
      DoorKind.bootLid => () {
        final (d0, d1) = b.deck ?? (l - 0.35, l - 0.05);
        final lid = [
          Vector3(b.x(d0), b.top(d0), -hw),
          Vector3(b.x(d0), b.top(d0), hw),
          Vector3(b.x(d1), b.top(d1), hw),
          Vector3(b.x(d1), b.top(d1), -hw),
        ];
        return DoorMount(
          MountKind.hatch,
          CarSide.centre,
          door: h.kind,
          cut: lid,
          hingeFrom: lid[0],
          hingeTo: lid[1],
          openAngle: 70 * math.pi / 180,
        );
      }(),
      _ => DoorMount(
        MountKind.hatch,
        CarSide.centre,
        door: h.kind,
        cut: rect,
        hingeFrom: rect[3],
        hingeTo: rect[2],
        openAngle: 85 * math.pi / 180,
        glass: backGlass(),
      ),
    });
  }

  out.add(
    PointMount(
      MountKind.exhaust,
      CarSide.left,
      at: Vector3(b.x(l), clr + 0.06, -b.width * 0.28),
      facing: back,
      size: 0.07,
    ),
  );

  // Inside.
  final bay = b.bay;
  final bayW = w2 - (b.engine == EnginePlace.front ? 0.18 : 0.25);
  out.add(
    BoxMount(
      MountKind.engineBay,
      min: Vector3(b.x(bay.toS), bay.bottomY, -bayW),
      max: Vector3(b.x(bay.fromS), bay.topY, bayW),
      place: b.engine,
      driven: b.fourWheelDrive
          ? DrivenWheels.all
          : (b.engine == EnginePlace.front
                ? DrivenWheels.front
                : DrivenWheels.rear),
    ),
  );
  if (b.cargo case final c?) {
    final hw = w2 - 0.04;
    out.add(
      BoxMount(
        MountKind.cargo,
        min: Vector3(b.x(c.toS), c.bottomY, -hw),
        max: Vector3(b.x(c.fromS), c.topY, hw),
        railHeight: c.topY,
        tieDowns: [
          for (final s in [c.fromS, c.toS])
            for (final z in [-hw, hw]) Vector3(b.x(s), c.topY, z),
        ],
      ),
    );
  }
  final ux0 = b.x(0.1), ux1 = b.x(l - 0.1), uw = w2 - 0.05;
  out.add(
    PanelMount(
      MountKind.under,
      CarSide.centre,
      outline: [
        Vector3(ux0, clr, -uw),
        Vector3(ux0, clr, uw),
        Vector3(ux1, clr, uw),
        Vector3(ux1, clr, -uw),
      ],
      normal: Vector3(0, -1, 0),
    ),
  );
  out.add(_cabin(b));
  // A modelled body's own measurements take the worked-out ones' places.
  if (modelledBodies[b.id] case final m?) {
    for (final own in m.mounts()) {
      final i = out.indexWhere((x) => x.id == own.id);
      i < 0 ? out.add(own) : out[i] = own;
    }
  }
  if (drive == Drive.lhd) {
    final i = out.indexWhere((x) => x is CabinMount);
    out[i] = out[i].mirrored();
  }
  return CarMounts(out);
}

/// The cabin of a right-hand-drive [b].
CabinMount _cabin(CarBody b) {
  final seats = <SeatSpot>[];
  for (final (i, row) in b.rows.indexed) {
    final zs = row.count == 1
        ? [b.width * 0.2]
        : [
            for (var k = 0; k < row.count; k++)
              b.width * 0.42 * (k / (row.count - 1) - 0.5),
          ];
    for (final z in zs) {
      seats.add(
        SeatSpot(
          hip: Vector3(b.x(row.s), b.hipY, z),
          cushionY: b.hipY - 0.08,
          driver: i == 0 && z > 0,
        ),
      );
    }
  }
  final hipS = b.rows.first.s, zd = seats.firstWhere((s) => s.driver).hip.z;
  final floorY = math.max(b.clearance + 0.1, b.hipY - 0.3);
  final p0 = math.max(0.06, hipS - 0.95), p1 = math.max(0.2, hipS - 0.6);
  // The dash's face a little ahead of the wheel's hub; the cabin's floor
  // ends at the back glass's foot (or a cab's back wall).
  final dashS = math.max(0.1, hipS - 0.55);
  final (roof0, roof1) = b.roofSpan;
  final rearS = b.cabin.last.$1 - 0.05;
  return CabinMount(
    driverSide: CarSide.right,
    floorY: floorY,
    headroomY: b.roofUnderside,
    seats: seats,
    columnFrom: Vector3(b.x(math.max(0.05, hipS - 0.75)), b.hipY + 0.15, zd),
    columnTo: Vector3(b.x(hipS - 0.42), b.hipY + 0.3, zd),
    pedalMin: Vector3(b.x(p1), floorY, zd - 0.13),
    pedalMax: Vector3(b.x(p0), floorY + 0.15, zd + 0.13),
    halfWidth: b.width / 2 - 0.2,
    doorHalfWidth: b.width / 2 - 0.09,
    roofHalfWidth: b.cabinHalfWidth(1) - 0.04,
    sideY: math.min(b.lowerTop(b.rows.last.s), b.hipY + 0.4),
    dashX: b.x(dashS),
    dashTopY: math.min(b.hipY + 0.36, b.lowerTop(dashS) + 0.02),
    dashLowY: b.hipY + 0.14,
    headerX: b.x(roof0 + 0.02),
    roofRearX: b.x(math.max(roof0 + 0.1, roof1 - 0.02)),
    rearX: b.x(rearS),
  );
}
