/// A body's mounts, measured from its [Shape]: the same names and kinds
/// as every body publishes, at the places its sockets, cuts, hinges and
/// cabin really are.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart' show Vector3;

import '../geometry.dart' show shutGap;
import '../mounts.dart';
import 'shell.dart';

/// The mounts measured from [S] (right-hand drive). They take the place
/// of the worked-out ones with the same id.
// ignore: non_constant_identifier_names
List<CarMount> shellMounts(Shape S) {
  final out = <CarMount>[];
  void pair(CarMount right) => out
    ..add(right)
    ..add(right.mirrored());
  final front = Vector3(1, 0, 0), back = Vector3(-1, 0, 0);
  final up = Vector3(0, 1, 0);
  final b = S.body, C = S.cabin;

  // Lamps and grille: the sockets in the nose and the tail.
  final hy = (S.head.y0 + S.head.y1) / 2, hz = (S.head.z0 + S.head.z1) / 2;
  pair(
    OpeningMount(
      MountKind.headSocket,
      CarSide.right,
      centre: S.at(S.panelS(hy), hy, hz),
      width: S.head.z1 - S.head.z0,
      height: S.head.y1 - S.head.y0,
      facing: front,
      depth: S.socketDepth,
      lean: -S.panelLean,
    ),
  );
  final tl = S.tailLamp;
  final ty = (tl.y0 + tl.y1) / 2, tz = (tl.z0 + tl.z1) / 2;
  pair(
    OpeningMount(
      MountKind.tailSocket,
      CarSide.right,
      centre: S.at(S.tailS(ty), ty, tz),
      width: tl.z1 - tl.z0,
      height: tl.y1 - tl.y0,
      facing: back,
      depth: S.socketDepth,
      lean: -S.tailLean,
    ),
  );
  final gy = (S.grille.y0 + S.grille.y1) / 2;
  out.add(
    OpeningMount(
      MountKind.grille,
      CarSide.centre,
      centre: S.at(S.panelS(gy), gy, 0),
      width: 2 * S.grille.z,
      height: S.grille.y1 - S.grille.y0,
      facing: front,
      depth: S.grilleDepth,
      lean: -S.panelLean,
      panel: [for (final (y, s, z) in S.nose) (y, S.at(s, y, 0).x, z)],
    ),
  );

  // Bumpers: the body's section at the middle of each bumper's face,
  // side to side round the chamfered corners.
  final by = (S.base + S.crease) / 2 + 0.02;
  List<BumperSection> sections(
    List<(double, double, double)> rings,
    double end,
    double sign,
  ) => [
    for (final (y, s, half) in rings)
      BumperSection(
        y,
        sign * (S.length / 2 - s),
        half,
        S.at(end, y, S.sideZ(end, y)),
      ),
  ];
  double face(List<(double, double, double)> rings, bool rear) {
    var s = rings.first.$2;
    for (final r in rings) {
      s = rear ? math.max(s, r.$2) : math.min(s, r.$2);
    }
    return s;
  }

  final fs = face(S.bumperFront, false), rs = face(S.bumperRear, true);
  final fh = S.bumperFront[S.bumperFront.length - 2].$3;
  final rh = S.bumperRear[S.bumperRear.length - 2].$3;
  out
    ..add(
      BumperMount(
        MountKind.bumperF,
        line: [
          S.at(S.cornerS, by, -S.sideZ(S.cornerS, by)),
          S.at(fs, by, -fh),
          S.at(fs, by, 0),
          S.at(fs, by, fh),
          S.at(S.cornerS, by, S.sideZ(S.cornerS, by)),
        ],
        outward: front,
        groundHeight: S.base,
        sections: sections(S.bumperFront, S.cornerS, 1),
      ),
    )
    ..add(
      BumperMount(
        MountKind.bumperR,
        line: [
          S.at(S.tailCornerS, by, -S.sideZ(S.tailCornerS, by)),
          S.at(rs, by, -rh),
          S.at(rs, by, 0),
          S.at(rs, by, rh),
          S.at(S.tailCornerS, by, S.sideZ(S.tailCornerS, by)),
        ],
        outward: back,
        groundHeight: S.base,
        sections: sections(S.bumperRear, S.tailCornerS, -1),
      ),
    )
    ..add(
      OpeningMount(
        MountKind.plateF,
        CarSide.centre,
        centre: S.at(0, S.plateFY, 0),
        width: 0.33,
        height: 0.165,
        facing: front,
      ),
    )
    ..add(
      OpeningMount(
        MountKind.plateR,
        CarSide.centre,
        centre: S.at(S.tailS(S.plateRY), S.plateRY, 0),
        width: 0.33,
        height: 0.165,
        facing: back,
      ),
    );

  // Sills: arch to arch.
  final sy = (S.base + S.sillY) / 2;
  final sm = (S.frontAxle + S.rearAxle) / 2;
  pair(
    LineMount(
      MountKind.sill,
      CarSide.right,
      line: [
        S.at(S.frontAxle + S.archR, sy, S.sideZ(sm, sy)),
        S.at(S.rearAxle - S.archR, sy, S.sideZ(sm, sy)),
      ],
      outward: Vector3(0, 0, 1),
      groundHeight: S.base,
    ),
  );

  // Wheels: the arch's real room (out to the skin, in to the well's
  // wall).
  for (final (axle, s, track) in [
    (Axle.front, S.frontAxle, b.trackF),
    (Axle.rear, S.rearAxle, b.trackR),
  ]) {
    final skin = S.sideZ(s, S.hubY + S.archR);
    pair(
      ArchMount(
        CarSide.right,
        axle: axle,
        hub: S.at(s, b.wheelRadius, track / 2),
        archRadius: S.archR,
        archWidth: skin - S.wellZ,
        maxWheelRadius: S.archR - 0.025,
        maxWheelWidth: 2 * (skin - track / 2),
        wheelRadius: b.wheelRadius,
        wheelWidth: b.wheelWidth,
        steers: axle == Axle.front,
        // (Its widest along the arch and the flare round it.)
        skin: [
          for (var i = 0; i <= 6; i++)
            (
              S.base + (S.hubY + S.archR - S.base) * i / 6,
              [
                for (var j = -4; j <= 4; j++)
                  S.sideZ(
                    s + (S.archR + 0.08) * j / 4,
                    S.base + (S.hubY + S.archR - S.base) * i / 6,
                  ),
              ].reduce(math.max),
            ),
        ],
      ),
    );
  }

  // The bonnet: its outline (front corners cut off), hinged at the back.
  if (S.hasBonnet) {
    Vector3 bn(double s, double z) => S.at(s, S.bonnetY(s), z);
    final b0 = S.bonnetS0, b1 = S.bonnetS1, bz = S.bonnetZ;
    out.add(
      PanelMount(
        MountKind.bonnet,
        CarSide.centre,
        // (Its edge through the rows its skin is lofted on.)
        outline: [
          bn(b0, -S.bonnetNoseZ),
          bn(b0, S.bonnetNoseZ),
          bn(S.cornerS, bz),
          for (final (s, _) in S.bonnetLine!)
            if (s > S.cornerS + 0.02 && s < b1 - 0.02) bn(s, bz),
          bn(b1, bz),
          bn(b1, -bz),
          for (final (s, _) in S.bonnetLine!.reversed)
            if (s > S.cornerS + 0.02 && s < b1 - 0.02) bn(s, -bz),
          bn(S.cornerS, -bz),
        ],
        normal: Vector3((S.bonnetY(b1) - S.bonnetY(b0)) / (b1 - b0), 1, 0)
          ..normalize(),
        hingeFrom: bn(b1, -bz),
        hingeTo: bn(b1, bz),
        crown: [(0, 0.012), (0.3, 0.01), (bz, 0)],
      ),
    );
  }
  // The roof's flat middle (its edges where the skin is cut, so a rack's
  // feet find its crown).
  Vector3 r(double s, double z) => (s - S.headerS).abs() < 1e-9
      ? S.at(S.screenS(S.roofY(s, z)), S.roofY(s, z), z)
      : S.at(s, S.roofY(s, z), z);
  final rows = [for (final (s, _) in S.roof) s];
  final fz = S.roofFlatZ;
  out.add(
    PanelMount(
      MountKind.roof,
      CarSide.centre,
      outline: [
        for (final s in rows) r(s, -fz),
        for (final s in rows.reversed) r(s, fz),
      ],
      normal: up,
      // (Its skin rises to its middle: what stands between the feet's
      // lines finds it.)
      crown: [(0, S.roofFall), (fz, 0)],
    ),
  );
  // The roof's back edge, where a wing stands on a body whose tail has
  // no lid to carry one (side-hung doors, a pickup's cab): it is fixed,
  // on no part that opens.
  void roofDeck() {
    final s1 = S.roofRearS - 0.012;
    final s0 = math.max(s1 - 0.12, (rows.first + s1) / 2);
    // (Across: the roof's flat middle, and on a narrow, rounded roof on
    // out over its shoulders, as far as a wing's legs stand apart.)
    final ez = math.max(fz, math.min(S.roofEdgeZ - 0.05, 0.36));
    final wide = ez > fz + 1e-6;
    // (Each point on the roof's own skin: it rises to its middle, and
    // over a shoulder it is the roof's faces there, which fold along
    // their higher diagonal between its rows.)
    Vector3 on(double s, double z) {
      final a = z.abs();
      if (a <= fz + 1e-9) return r(s, z);
      var i = 0;
      while (i + 2 < rows.length && rows[i + 1] < s) {
        i++;
      }
      final ra = rows[i], rb = rows[i + 1], zb = S.roofEdgeZ;
      final u = ((s - ra) / (rb - ra)).clamp(0.0, 1.0);
      final v = ((a - fz) / (zb - fz)).clamp(0.0, 1.0);
      final ya = S.roofY(ra, fz), yb = S.roofY(ra, zb);
      final yc = S.roofY(rb, zb), yd = S.roofY(rb, fz);
      final one = u >= v
          ? ya + u * (yd - ya) + v * (yc - yd)
          : ya + v * (yb - ya) + u * (yc - yb);
      final other = u + v <= 1
          ? ya + u * (yd - ya) + v * (yb - ya)
          : yc + (1 - u) * (yb - yc) + (1 - v) * (yd - yc);
      return S.at(s, math.max(one, other), z);
    }

    final zs = [if (wide) -ez, -fz, 0.0, fz, if (wide) ez];
    out.add(
      PanelMount(
        MountKind.deck,
        CarSide.centre,
        outline: [
          for (final z in zs) on(s0, z),
          for (final z in zs.reversed) on(s1, z),
        ],
        normal: up,
      ),
    );
  }

  switch (S.rear) {
    case HatchRear() when S.body.deck == null:
      // (Side-hung doors: their top is no place for a wing's legs.)
      roofDeck();
    case HatchRear():
      // The hatch's top behind the roof (where a wing's legs stand: it
      // lifts with the hatch).
      final deckS = S.roofRearS + 0.006, deckY = S.roofEdgeY - 0.005;
      Vector3 deckF(double z) =>
          S.at(deckS, S.roofY(S.roofRearS, z) - 0.004, z);
      Vector3 deckR(double z) => S.at(S.backS(deckY), deckY, z);
      final ez = S.hatchZ(deckY) - 0.025;
      out.add(
        PanelMount(
          MountKind.deck,
          CarSide.centre,
          outline: [
            for (final z in [-ez, -fz, fz, ez]) deckF(z),
            for (final z in [ez, fz, -fz, -ez]) deckR(z),
          ],
          normal: Vector3(
            S.roofEdgeY - S.rearFootY,
            S.rearFootS - S.backTopS,
            0,
          )..normalize(),
        ),
      );
    case BootRear r:
      // The lid behind the back glass.
      final a = r.s0 + shutGap, e = r.s1 - shutGap, z = r.lidZ - shutGap;
      out.add(
        PanelMount(
          MountKind.deck,
          CarSide.centre,
          outline: [
            S.at(a, S.beltY(a), -z),
            S.at(a, S.beltY(a), z),
            S.at(e, S.beltY(e), z),
            S.at(e, S.beltY(e), -z),
          ],
          normal: Vector3((S.beltY(e) - S.beltY(a)) / (e - a), 1, 0)
            ..normalize(),
        ),
      );
    case BedRear():
      // (A pickup: on the cab's roof, over the bed's front.)
      roofDeck();
    case DeckRear r:
      // The deck's end behind the lid (where a wing's legs stand).
      final s1 = S.tailS(S.tailY1);
      final (d0, d1) = b.deck ?? (r.lid.$2 + 0.05, s1 - 0.03);
      final dz = S.tailZ(S.tailY1) - 0.05;
      Vector3 dk(double s, double z) =>
          S.at(s, s >= s1 ? S.tailY1 : S.beltY(s), z);
      out.add(
        PanelMount(
          MountKind.deck,
          CarSide.centre,
          outline: [dk(d0, -dz), dk(d0, dz), dk(d1, dz), dk(d1, -dz)],
          normal: up,
        ),
      );
    case PanelDeckRear r:
      // The deck behind the lid (where a wing's legs stand).
      final d0 = r.lid.$2 + 0.02, d1 = S.tailS(S.tailY1) - 0.012;
      final dz = S.glassZ(S.beltY(d0)) - 0.02;
      out.add(
        PanelMount(
          MountKind.deck,
          CarSide.centre,
          outline: [
            S.at(d0, S.beltY(d0), -dz),
            S.at(d0, S.beltY(d0), dz),
            S.at(d1, S.beltY(d1), dz),
            S.at(d1, S.beltY(d1), -dz),
          ],
          normal: up,
        ),
      );
  }

  // Door mirrors, on the first door's frame.
  final d0 = S.doors.first;
  final (ms, my) = S.mirror ?? (d0.s0 + 0.065, S.beltY(d0.s0) + 0.06);
  pair(
    PointMount(
      MountKind.mirror,
      CarSide.right,
      at: S.at(ms, my, S.glassZ(my)),
      facing: back,
    ),
  );

  // The doors: the cut on the shell.
  Vector3 g(double s, double y) => S.at(s, y, S.glassZ(y));
  for (final d in S.doors) {
    final t0 = S.beltY(d.s0), ft = S.frameTopY, gt = S.glassTopY;
    final topS = d.topS ?? d.s0;
    double frontS(double y) => d.s0 + (y - t0) * (topS - d.s0) / (ft - t0);
    pair(
      DoorMount(
        MountKind.door,
        CarSide.right,
        door: d.kind,
        cut: [
          S.at(d.s0, d.y0, S.sideZ(d.s0, d.y0)),
          S.at(d.s1, d.y0, S.sideZ(d.s1, d.y0)),
          S.at(d.s1, ft, S.glassZ(ft)),
          S.at(topS, ft, S.glassZ(ft)),
          S.at(d.s0, t0, S.shoulderZ(d.s0)),
        ],
        hingeFrom: d.kind == DoorKind.gullwing
            ? S.at(topS, S.roofEdgeY, S.roofEdgeZ - d.roofZ)
            : S.at(d.s0, d.y0, S.w2),
        hingeTo: d.kind == DoorKind.gullwing
            ? S.at(d.s1, S.roofEdgeY, S.roofEdgeZ - d.roofZ)
            : S.at(d.s0, t0, S.w2),
        openAngle: d.kind == DoorKind.sliding ? 0 : d.open,
        slide: d.kind == DoorKind.sliding ? d.open : 0,
        glass: d.framed
            ? [
                g(frontS(t0 + 0.003) + 0.04, t0 + 0.003),
                g(d.s1 - 0.035, S.beltY(d.s1 - 0.035) + 0.003),
                g(d.s1 - 0.035, gt),
                g(frontS(gt) + 0.04, gt),
              ]
            : const [],
        tag: d.tag,
      ),
    );
  }

  // The back opening.
  switch (S.rear) {
    case HatchRear r:
      final hl = r.lowZ, h0 = r.y0, fy = S.rearFootY, top = S.roofEdgeY - 0.005;
      Vector3 lo(double y, double z) => S.at(S.tailS(y), y, z);
      Vector3 hi(double y, double z) => S.at(S.backS(y), y, z);
      final g0 = fy + 0.04, g1 = S.roofEdgeY - 0.04;
      final hingeS = S.roofRearS + 0.006, hingeY = S.roofEdgeY + 0.02;
      out.add(
        DoorMount(
          MountKind.hatch,
          CarSide.centre,
          door: r.kind,
          cut: [
            lo(h0, -hl),
            lo(h0, hl),
            lo(fy, hl),
            hi(fy, S.hatchZ(fy)),
            hi(top, S.hatchZ(top)),
            hi(top, -S.hatchZ(top)),
            hi(fy, -S.hatchZ(fy)),
            lo(fy, -hl),
          ],
          hingeFrom: r.kind == DoorKind.barn
              ? lo(h0, S.hatchZ(fy))
              : S.at(hingeS, hingeY, -S.hatchZ(top)),
          hingeTo: r.kind == DoorKind.barn
              ? hi(top, S.hatchZ(top))
              : S.at(hingeS, hingeY, S.hatchZ(top)),
          openAngle: r.open,
          // (The back glass, inside its rails.)
          glass: [
            hi(g0, -(S.hatchZ(g0) - 0.04)),
            hi(g0, S.hatchZ(g0) - 0.04),
            hi(g1, S.hatchZ(g1) - 0.04),
            hi(g1, -(S.hatchZ(g1) - 0.04)),
          ],
        ),
      );
    case BootRear r:
      // The lid, hinged along its front edge.
      final a = r.s0 + shutGap, e = r.s1 - shutGap, z = r.lidZ - shutGap;
      out.add(
        DoorMount(
          MountKind.hatch,
          CarSide.centre,
          door: DoorKind.bootLid,
          cut: [
            S.at(a, S.beltY(a), -z),
            S.at(a, S.beltY(a), z),
            S.at(e, S.beltY(e), z),
            S.at(e, S.beltY(e), -z),
          ],
          hingeFrom: S.at(a, S.beltY(a), -z),
          hingeTo: S.at(a, S.beltY(a), z),
          openAngle: r.open,
        ),
      );
    case BedRear r:
      // The tailgate, hinged along its foot; the bed.
      final s1 = S.tailS(S.tailY1);
      final zo = S.w2 - r.inset, zi = zo - r.wall, gz = zi - shutGap;
      out
        ..add(
          DoorMount(
            MountKind.hatch,
            CarSide.centre,
            door: DoorKind.dropSide,
            cut: [
              S.at(s1, r.floorY, -gz),
              S.at(s1, r.floorY, gz),
              S.at(s1, r.railY, gz),
              S.at(s1, r.railY, -gz),
            ],
            hingeFrom: S.at(s1, r.floorY, -gz),
            hingeTo: S.at(s1, r.floorY, gz),
            openAngle: math.pi / 2,
          ),
        )
        ..add(
          BoxMount(
            MountKind.cargo,
            min: S.at(s1 - r.wall, r.floorY, -zi),
            max: S.at(r.s0 + r.wall, r.railY, zi),
            railHeight: r.railY,
            tieDowns: [
              for (final s in [r.s0 + r.wall, s1 - r.wall])
                for (final z in [-zo, zo]) S.at(s, r.railY, z),
            ],
            // (shell_build.dart's guard frame: its rail's top.)
            guard: (S.at(r.s0 + r.wall / 2, 0, 0).x, S.roofEdgeY - 0.03),
            lid: switch (r.lid) {
              (final l0, final l1, final lz) => (
                S.at(l1, 0, 0).x,
                S.at(l0, 0, 0).x,
                lz,
              ),
              null => null,
            },
          ),
        );
    case DeckRear():
    case PanelDeckRear():
      break;
  }

  out.add(
    PointMount(
      MountKind.exhaust,
      CarSide.left,
      at: S.at(S.bumperRear[1].$2 - 0.004, S.base - 0.035, S.exhaustZ),
      facing: back,
      size: 0.052,
    ),
  );

  // Inside: the engine's box, the floor pan, the cabin.
  final (bs0, bs1, by0, by1, bz) =
      S.bay ??
      (b.bay.fromS, b.bay.toS, b.bay.bottomY, b.bay.topY, S.wellZ - 0.01);
  out
    ..add(
      BoxMount(
        MountKind.engineBay,
        min: S.at(bs1, by0, -bz),
        max: S.at(bs0, by1, bz),
        place: b.engine,
        driven: b.fourWheelDrive
            ? DrivenWheels.all
            : (b.engine == EnginePlace.front
                  ? DrivenWheels.front
                  : DrivenWheels.rear),
      ),
    )
    ..add(
      PanelMount(
        MountKind.under,
        CarSide.centre,
        outline: [
          S.at(S.bumperFront.first.$2, S.base, -S.bumperFront.first.$3),
          S.at(S.bumperFront.first.$2, S.base, S.bumperFront.first.$3),
          S.at(S.bumperRear.first.$2, S.base, S.bumperRear.first.$3),
          S.at(S.bumperRear.first.$2, S.base, -S.bumperRear.first.$3),
        ],
        normal: Vector3(0, -1, 0),
      ),
    );
  final hip = C.hipZ;
  final zd = hip;
  out.add(
    CabinMount(
      driverSide: CarSide.right,
      floorY: C.floorY,
      headroomY: C.headlinerY,
      seats: [
        for (final (i, s) in C.hips.indexed)
          for (final z in [-hip, hip])
            SeatSpot(
              hip: S.at(s, C.hipY, z),
              cushionY: C.cushionY,
              driver: i == 0 && z > 0,
              floorY: switch (C.seatBox) {
                (final bs, final by) when s >= bs => by,
                _ => null,
              },
            ),
      ],
      columnFrom: S.at(C.bulkheadS, C.columnY0, zd),
      columnTo: S.at(C.wheelS, C.wheelY, zd),
      pedalMin: S.at(C.bulkheadS + 0.185, C.floorY, zd - 0.13),
      pedalMax: S.at(C.bulkheadS + 0.015, C.floorY + 0.165, zd + 0.13),
      halfWidth: S.cabinHalfWidth,
      doorHalfWidth: S.w2 - C.doorCard,
      roofHalfWidth: S.roofEdgeZ - 0.032,
      sideY: math.min(S.beltY(C.hips.last), S.beltY(C.endS)) - 0.02,
      dashX: S.at(C.dashS, 0, 0).x,
      screenFootX: S.at(S.screenS(C.dashTopY), 0, 0).x,
      dashTopY: C.dashTopY,
      dashLowY: C.dashTopY - 0.2,
      headerX: S.at(S.headerS - 0.04, 0, 0).x,
      roofRearX: S.at(S.roofRearS + 0.01, 0, 0).x,
      rearX: S.at(C.endS, 0, 0).x,
      backFoot: (S.at(S.rearFootS, 0, 0).x, S.rearFootY),
      loadStep: switch (C.seatBox) {
        (final bs, final by) => (S.at(bs, 0, 0).x, by),
        null => null,
      },
    ),
  );
  return out;
}
