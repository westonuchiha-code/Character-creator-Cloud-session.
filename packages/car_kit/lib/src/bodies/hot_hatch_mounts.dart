/// The Hot Hatch's mounts, measured from its panels ([HatchShape]): the
/// same names and kinds as every body publishes, at the places its
/// sockets, cuts, hinges and cabin really are.
library;

import 'package:engine3d/engine3d.dart' show Vector3;

import '../mounts.dart';
import 'hot_hatch.dart';
import 'hot_hatch_shape.dart';

typedef _S = HatchShape;

/// The mounts measured from the Hot Hatch (right-hand drive). They take
/// the place of the worked-out ones with the same id.
List<CarMount> hotHatchMounts() {
  final out = <CarMount>[];
  void pair(CarMount right) => out
    ..add(right)
    ..add(right.mirrored());
  final front = Vector3(1, 0, 0), back = Vector3(-1, 0, 0);
  final up = Vector3(0, 1, 0);

  // Lamps and grille: the sockets in the nose and the tail.
  const hy = (_S.headY0 + _S.headY1) / 2, hz = (_S.headZ0 + _S.headZ1) / 2;
  pair(
    OpeningMount(
      MountKind.headSocket,
      CarSide.right,
      centre: _S.at(_S.panelS(hy), hy, hz),
      width: _S.headZ1 - _S.headZ0,
      height: _S.headY1 - _S.headY0,
      facing: front,
      depth: _S.socketDepth,
      lean: -_S.panelLean,
    ),
  );
  const ty = (_S.tailY0 + _S.tailY1) / 2, tz = (_S.tailZ0 + _S.tailZ1) / 2;
  pair(
    OpeningMount(
      MountKind.tailSocket,
      CarSide.right,
      centre: _S.at(_S.tailS(ty), ty, tz),
      width: _S.tailZ1 - _S.tailZ0,
      height: _S.tailY1 - _S.tailY0,
      facing: back,
      depth: _S.socketDepth,
      lean: -_S.tailLean,
    ),
  );
  const gy = (_S.grilleY0 + _S.grilleY1) / 2;
  out.add(
    OpeningMount(
      MountKind.grille,
      CarSide.centre,
      centre: _S.at(_S.panelS(gy), gy, 0),
      width: 2 * _S.grilleZ,
      height: _S.grilleY1 - _S.grilleY0,
      facing: front,
      depth: _S.grilleDepth,
      lean: -_S.panelLean,
    ),
  );

  // Bumpers: the body's section at the middle of each bumper's face,
  // side to side round the chamfered corners.
  const by = 0.33;
  List<BumperSection> sections(
    List<(double, double, double)> rings,
    double end,
    double sign,
  ) => [
    for (final (y, s, half) in rings)
      BumperSection(
        y,
        sign * (_S.length / 2 - s),
        half,
        _S.at(end, y, _S.sideZ(end, y)),
      ),
  ];
  out
    ..add(
      BumperMount(
        MountKind.bumperF,
        line: [
          _S.at(_S.cornerS, by, -_S.sideZ(_S.cornerS, by)),
          _S.at(0.004, by, -0.55),
          _S.at(0.004, by, 0),
          _S.at(0.004, by, 0.55),
          _S.at(_S.cornerS, by, _S.sideZ(_S.cornerS, by)),
        ],
        outward: front,
        groundHeight: _S.base,
        sections: sections(_S.bumperFront, _S.cornerS, 1),
      ),
    )
    ..add(
      BumperMount(
        MountKind.bumperR,
        line: [
          _S.at(_S.tailCornerS, by, -_S.sideZ(_S.tailCornerS, by)),
          _S.at(_S.length, by, -0.58),
          _S.at(_S.length, by, 0),
          _S.at(_S.length, by, 0.58),
          _S.at(_S.tailCornerS, by, _S.sideZ(_S.tailCornerS, by)),
        ],
        outward: back,
        groundHeight: _S.base,
        sections: sections(_S.bumperRear, _S.tailCornerS, -1),
      ),
    )
    ..add(
      OpeningMount(
        MountKind.plateF,
        CarSide.centre,
        centre: _S.at(0, 0.34, 0),
        width: 0.33,
        height: 0.165,
        facing: front,
      ),
    )
    ..add(
      OpeningMount(
        MountKind.plateR,
        CarSide.centre,
        centre: _S.at(_S.tailS(0.62), 0.62, 0),
        width: 0.33,
        height: 0.165,
        facing: back,
      ),
    );

  // Sills: arch to arch.
  const sy = 0.19;
  pair(
    LineMount(
      MountKind.sill,
      CarSide.right,
      line: [
        _S.at(_S.frontAxle + _S.archR, sy, _S.sideZ(1, sy)),
        _S.at(_S.rearAxle - _S.archR, sy, _S.sideZ(1, sy)),
      ],
      outward: Vector3(0, 0, 1),
      groundHeight: _S.base,
    ),
  );

  // Wheels: the arch's real room (out to the skin, in to the well's
  // wall).
  for (final (axle, s, track) in [
    (Axle.front, _S.frontAxle, hotHatch.trackF),
    (Axle.rear, _S.rearAxle, hotHatch.trackR),
  ]) {
    pair(
      ArchMount(
        CarSide.right,
        axle: axle,
        hub: _S.at(s, hotHatch.wheelRadius, track / 2),
        archRadius: _S.archR,
        archWidth: _S.w2 - _S.wellZ,
        maxWheelRadius: _S.archR - 0.025,
        maxWheelWidth: 2 * (_S.w2 - track / 2),
        wheelRadius: hotHatch.wheelRadius,
        wheelWidth: hotHatch.wheelWidth,
        steers: axle == Axle.front,
      ),
    );
  }

  // The bonnet: its outline (front corners cut off), hinged at the back.
  Vector3 b(double s, double z) => _S.at(s, _S.bonnetY(s), z);
  const b0 = _S.bonnetS0, b1 = _S.bonnetS1, bz = _S.bonnetZ;
  out.add(
    PanelMount(
      MountKind.bonnet,
      CarSide.centre,
      outline: [
        b(b0, -_S.bonnetNoseZ),
        b(b0, _S.bonnetNoseZ),
        b(_S.cornerS, bz),
        b(b1, bz),
        b(b1, -bz),
        b(_S.cornerS, -bz),
      ],
      normal: Vector3(0.16 / (b1 - b0), 1, 0)..normalize(),
      hingeFrom: b(b1, -bz),
      hingeTo: b(b1, bz),
    ),
  );
  // The roof's flat middle, and its back edge with the hatch's top
  // (where a wing's legs stand).
  Vector3 r(double s, double z) => _S.at(s, _S.roofY(s, z), z);
  out
    ..add(
      PanelMount(
        MountKind.roof,
        CarSide.centre,
        outline: [
          r(_S.headerS, -0.5),
          r(_S.headerS, 0.5),
          r(_S.roofRearS, 0.5),
          r(_S.roofRearS, -0.5),
        ],
        normal: up,
      ),
    )
    ..add(
      PanelMount(
        MountKind.deck,
        CarSide.centre,
        outline: [
          r(2.9, -0.5),
          r(2.9, 0.5),
          _S.at(_S.hatchS(1.335), 1.335, 0.5),
          _S.at(_S.hatchS(1.335), 1.335, -0.5),
        ],
        normal: up,
      ),
    );

  // Door mirrors, on the frame's front corner.
  pair(
    PointMount(
      MountKind.mirror,
      CarSide.right,
      at: _S.at(0.965, 0.86, _S.glassZ(0.86)),
      facing: back,
    ),
  );

  // The doors: the cut on the shell, hinged at the front edge.
  const d0 = _S.doorS0, d1 = _S.doorS1, dy = _S.doorY0;
  final t0 = _S.beltY(d0);
  pair(
    DoorMount(
      MountKind.door,
      CarSide.right,
      door: DoorKind.hinged,
      cut: [
        _S.at(d0, dy, _S.sideZ(d0, dy)),
        _S.at(d1, dy, _S.sideZ(d1, dy)),
        _S.at(d1, _S.frameTopY, _S.glassZ(_S.frameTopY)),
        _S.at(_S.frameTopS, _S.frameTopY, _S.glassZ(_S.frameTopY)),
        _S.at(d0, t0, _S.shoulderZ),
      ],
      hingeFrom: _S.at(d0, dy, _S.w2),
      hingeTo: _S.at(d0, t0, _S.w2),
      openAngle: _S.doorOpen,
    ),
  );

  // The hatch: wide over the lamps, narrow between them; hinged on the
  // roof's back edge.
  const hl = _S.hatchLowZ, h0 = _S.hatchY0, fy = _S.rearFootY, top = 1.335;
  Vector3 lo(double y, double z) => _S.at(_S.tailS(y), y, z);
  Vector3 hi(double y, double z) => _S.at(_S.hatchS(y), y, z);
  out.add(
    DoorMount(
      MountKind.hatch,
      CarSide.centre,
      door: DoorKind.liftgate,
      cut: [
        lo(h0, -hl),
        lo(h0, hl),
        lo(fy, hl),
        hi(fy, _S.hatchZ(fy)),
        hi(top, _S.hatchZ(top)),
        hi(top, -_S.hatchZ(top)),
        hi(fy, -_S.hatchZ(fy)),
        lo(fy, -hl),
      ],
      hingeFrom: _S.at(_S.roofRearS + 0.006, 1.36, -_S.hatchZ(top)),
      hingeTo: _S.at(_S.roofRearS + 0.006, 1.36, _S.hatchZ(top)),
      openAngle: _S.hatchOpen,
    ),
  );

  out.add(
    PointMount(
      MountKind.exhaust,
      CarSide.left,
      at: _S.at(3.285, 0.115, -0.39),
      facing: back,
      size: 0.052,
    ),
  );

  // Inside: the engine bay under the bonnet, the floor pan, the cabin.
  out
    ..add(
      BoxMount(
        MountKind.engineBay,
        min: _S.at(_S.bayS1, _S.bayY0, -_S.bayZ),
        max: _S.at(_S.bayS0, 0.62, _S.bayZ),
        place: EnginePlace.front,
      ),
    )
    ..add(
      PanelMount(
        MountKind.under,
        CarSide.centre,
        outline: [
          _S.at(0.075, _S.base, -0.49),
          _S.at(0.075, _S.base, 0.49),
          _S.at(3.225, _S.base, 0.5),
          _S.at(3.225, _S.base, -0.5),
        ],
        normal: Vector3(0, -1, 0),
      ),
    );
  const hip = _S.hipZ;
  out.add(
    CabinMount(
      driverSide: CarSide.right,
      floorY: _S.floorY,
      headroomY: _S.headlinerY,
      seats: [
        for (final (s, zs) in [
          (_S.frontHipS, [-hip, hip]),
          (_S.rearHipS, [-hip, hip]),
        ])
          for (final z in zs)
            SeatSpot(
              hip: _S.at(s, _S.hipY, z),
              cushionY: _S.cushionY,
              driver: s == _S.frontHipS && z > 0,
            ),
      ],
      columnFrom: _S.at(_S.columnS0, _S.columnY0, hip),
      columnTo: _S.at(_S.wheelS, _S.wheelY, hip),
      pedalMin: _S.at(0.95, _S.floorY, hip - 0.13),
      pedalMax: _S.at(0.78, 0.4, hip + 0.13),
    ),
  );
  return out;
}
