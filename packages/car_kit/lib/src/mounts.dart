/// Mount points: how any part fits any body. Each body publishes a fixed
/// list of named mounts; parts never know which body they are on, they
/// only read mounts. A part is drawn in a unit space and fitted to its
/// mount, or grown from the mount's line (a lip follows the bumper's
/// section).
///
/// Car space: metres, front at +X, +Y up, the right side at +Z; the
/// ground is y = 0 and the car's length is centred on x = 0.
library;

import 'package:engine3d/engine3d.dart' show Vector3;

/// The kinds of mount (the plan's table).
enum MountKind {
  /// Headlights: a recessed opening.
  headSocket,

  /// Taillights: a recessed opening.
  tailSocket,

  /// Grille, intercooler face: an opening.
  grille,

  /// Bumpers, lips, diffusers, bull bars: the body's section line.
  bumperF,
  bumperR,

  /// Side skirts, step bars, rock sliders, underglow: front arch to rear.
  sill,

  /// Wheels, overfenders, flares.
  arch,

  /// Bonnet, scoop, vents, pins: a panel and its hinge.
  bonnet,

  /// Roof spoiler, rack, sunroof, light bar: the roof's flat area.
  roof,

  /// GT wing, ducktail: the boot lid or hatch top.
  deck,

  /// Door or fender mirrors: a point and facing.
  mirror,

  /// A door: its cut line, hinge and kind.
  door,

  /// Tailgate, barn doors, drop sides, boot lid.
  hatch,

  /// Exhaust tips: a cut-out in the rear valance.
  exhaust,

  /// The engine and its dress-up: a box and where it is.
  engineBay,

  /// Seats, dash, wheel, cage.
  cabin,

  /// Truck bed loads, camper and house boxes, a van's cargo floor.
  cargo,

  /// Number plates.
  plateF,
  plateR,

  /// Tank, spare, exhaust run, skid plates: the floor outline.
  under,
}

/// Which side of the car a mount is on (seen from the driver's seat).
enum CarSide {
  /// -Z.
  left,

  /// On the centre line (or across the car).
  centre,

  /// +Z.
  right;

  /// The sign of z on this side (0 on the centre line).
  double get sign => switch (this) {
    left => -1,
    centre => 0,
    right => 1,
  };

  CarSide get mirrored => switch (this) {
    left => right,
    centre => centre,
    right => left,
  };
}

/// Where the arch is.
enum Axle { front, rear }

/// How a door (or hatch) opens.
enum DoorKind {
  hinged,
  sliding,
  gullwing,
  scissor,
  dropSide,
  barn,
  liftgate,
  bootLid,
}

/// Where the engine sits.
enum EnginePlace {
  front('Front'),
  underSeat('Under the seats'),
  mid('Middle'),
  rear('Rear');

  const EnginePlace(this.label);
  final String label;
}

/// Which wheels the engine drives.
enum DrivenWheels { front, rear, all }

/// A mount a body publishes.
sealed class CarMount {
  const CarMount(this.kind, this.side, {this.tag = ''});
  final MountKind kind;
  final CarSide side;

  /// Which one of its kind on its side ('front' or 'rear' for arches and
  /// doors; '' when there is only one).
  final String tag;

  /// Its name in game data and tests ('arch.front.right').
  String get id => [
    kind.name,
    if (tag.isNotEmpty) tag,
    if (side != CarSide.centre) side.name,
  ].join('.');

  /// Every point it is made of (to check it lies on the car).
  List<Vector3> get points;

  /// This mount mirrored to the other side (z negated).
  CarMount mirrored();
}

Vector3 _mz(Vector3 v) => Vector3(v.x, v.y, -v.z);
List<Vector3> _mzs(List<Vector3> l) => [for (final v in l) _mz(v)];

/// A recessed opening (lamp sockets) or a flat one (grille, plates).
class OpeningMount extends CarMount {
  const OpeningMount(
    super.kind,
    super.side, {
    required this.centre,
    required this.width,
    required this.height,
    required this.facing,
    this.depth = 0,
    this.lean = 0,
    this.panel = const [],
  });

  /// The flat panel it is cut in (the nose's face, published with the
  /// grille), bottom to top: each row's height, how far along [facing]
  /// the panel is there and its half width; straight between the rows.
  /// Empty: not given.
  final List<(double y, double out, double half)> panel;

  /// The opening's middle on the body's surface.
  final Vector3 centre;

  /// Across (along the surface, horizontally) and up.
  final double width, height;

  /// Out of the surface (unit).
  final Vector3 facing;

  /// How far a lens may sit back behind the rim (0: flat).
  final double depth;

  /// How the surface leans: how far it moves along [facing] for each
  /// metre up (a nose that leans back: below 0).
  final double lean;

  @override
  List<Vector3> get points => [centre];

  @override
  OpeningMount mirrored() => OpeningMount(
    kind,
    side.mirrored,
    centre: _mz(centre),
    width: width,
    height: height,
    facing: _mz(facing),
    depth: depth,
    lean: lean,
    panel: panel,
  );
}

/// A line on the body: a bumper's section (left to right) or a sill
/// (front arch to rear arch).
class LineMount extends CarMount {
  const LineMount(
    super.kind,
    super.side, {
    required this.line,
    required this.outward,
    this.groundHeight = 0,
  });

  /// The body's surface along the line, in order.
  final List<Vector3> line;

  /// Out of the body (unit).
  final Vector3 outward;

  /// How high the body's bottom is there.
  final double groundHeight;

  double get length {
    var l = 0.0;
    for (var i = 1; i < line.length; i++) {
      l += (line[i] - line[i - 1]).length;
    }
    return l;
  }

  @override
  List<Vector3> get points => line;

  @override
  LineMount mirrored() => LineMount(
    kind,
    side.mirrored,
    line: _mzs(line),
    outward: _mz(outward),
    groundHeight: groundHeight,
  );
}

/// One height of a bumper's section: where its flat face is and where it
/// ends on the body's side.
class BumperSection {
  const BumperSection(this.y, this.out, this.half, this.end);

  /// Its height above the ground.
  final double y;

  /// How far along the bumper's `outward` its flat face is (the front
  /// bumper's: car x; the rear's: minus car x).
  final double out;

  /// The flat face's half width.
  final double half;

  /// Where it meets the body's side, on the right (the left mirrors it).
  final Vector3 end;
}

/// A bumper: its line, and the body's own section there, bottom to top,
/// so a bumper, a lip or a bar grows from the body's lines.
class BumperMount extends LineMount {
  const BumperMount(
    MountKind kind, {
    required super.line,
    required super.outward,
    required this.sections,
    super.groundHeight,
    this.own = false,
  }) : super(kind, CarSide.centre);

  /// The stock bumper's section, bottom to top.
  final List<BumperSection> sections;

  /// The body draws its own bumper there (a grey box): a kit bumper is
  /// laid over it; else the kit builds the bumper.
  final bool own;

  @override
  BumperMount mirrored() => this;
}

/// A wheel arch: the wheel's space.
class ArchMount extends CarMount {
  const ArchMount(
    CarSide side, {
    required this.axle,
    required this.hub,
    required this.archRadius,
    required this.archWidth,
    required this.maxWheelRadius,
    required this.maxWheelWidth,
    required this.wheelRadius,
    required this.wheelWidth,
    required this.steers,
    this.skin = const [],
  }) : super(MountKind.arch, side);

  final Axle axle;

  @override
  String get tag => axle.name;

  /// The stock wheel's hub (its middle).
  final Vector3 hub;

  /// The opening's radius round the hub, and how far in it reaches from
  /// the body's side.
  final double archRadius, archWidth;

  /// The largest wheel that fits at full steer and full bump.
  final double maxWheelRadius, maxWheelWidth;

  /// The stock wheel (tyre's outer radius, tread width).
  final double wheelRadius, wheelWidth;

  /// Whether this wheel steers.
  final bool steers;

  /// The body's side round the arch, low to high: its half width at each
  /// height (empty: as wide as [maxWheelWidth] says all the way up).
  final List<(double y, double z)> skin;

  /// The body's half width at height [y] round the arch (0: [skin] is
  /// empty).
  double skinAt(double y) {
    if (skin.isEmpty) return 0;
    if (y <= skin.first.$1) return skin.first.$2;
    for (var i = 0; i + 1 < skin.length; i++) {
      final (y0, z0) = skin[i];
      final (y1, z1) = skin[i + 1];
      if (y <= y1) return z0 + (z1 - z0) * (y - y0) / (y1 - y0);
    }
    return skin.last.$2;
  }

  @override
  List<Vector3> get points => [hub];

  @override
  ArchMount mirrored() => ArchMount(
    side.mirrored,
    axle: axle,
    hub: _mz(hub),
    archRadius: archRadius,
    archWidth: archWidth,
    maxWheelRadius: maxWheelRadius,
    maxWheelWidth: maxWheelWidth,
    wheelRadius: wheelRadius,
    wheelWidth: wheelWidth,
    steers: steers,
    skin: skin,
  );
}

/// An area on the body (bonnet, roof, deck, under): its outline and,
/// for a panel that opens, its hinge line.
class PanelMount extends CarMount {
  const PanelMount(
    super.kind,
    super.side, {
    required this.outline,
    required this.normal,
    this.hingeFrom,
    this.hingeTo,
    this.crown = const [],
  });

  /// The outline, in order round the area.
  final List<Vector3> outline;

  /// Out of the surface (unit).
  final Vector3 normal;
  final Vector3? hingeFrom, hingeTo;

  /// How far the panel stands over its outline across the car (a crowned
  /// bonnet): (how far from the middle, how high), from the middle out;
  /// straight between them. Empty: flat.
  final List<(double, double)> crown;

  /// The panel's height over its outline [z] from the middle.
  double crownAt(double z) {
    if (crown.isEmpty) return 0;
    final a = z.abs();
    if (a <= crown.first.$1) return crown.first.$2;
    for (var i = 0; i + 1 < crown.length; i++) {
      final (z0, h0) = crown[i];
      final (z1, h1) = crown[i + 1];
      if (a <= z1) return h0 + (h1 - h0) * (a - z0) / (z1 - z0);
    }
    return crown.last.$2;
  }

  @override
  List<Vector3> get points => outline;

  @override
  PanelMount mirrored() => PanelMount(
    kind,
    side.mirrored,
    outline: _mzs(outline),
    normal: _mz(normal),
    hingeFrom: hingeFrom == null ? null : _mz(hingeFrom!),
    hingeTo: hingeTo == null ? null : _mz(hingeTo!),
    crown: crown,
  );
}

/// A point that faces a way (a mirror, an exhaust tip).
class PointMount extends CarMount {
  const PointMount(
    super.kind,
    super.side, {
    required this.at,
    required this.facing,
    this.size = 0,
  });
  final Vector3 at, facing;

  /// How big the cut-out is (an exhaust's), across.
  final double size;

  @override
  List<Vector3> get points => [at];

  @override
  PointMount mirrored() => PointMount(
    kind,
    side.mirrored,
    at: _mz(at),
    facing: _mz(facing),
    size: size,
  );
}

/// A door or the hatch: the cut line on the shell, the hinge axis (a
/// sliding door's: its track) and how far it can swing.
class DoorMount extends CarMount {
  const DoorMount(
    super.kind,
    super.side, {
    required this.door,
    required this.cut,
    required this.hingeFrom,
    required this.hingeTo,
    required this.openAngle,
    this.slide = 0,
    this.glass = const [],
    super.tag,
  });
  final DoorKind door;

  /// The window in it, on the panel's outer face: its foot (front, back;
  /// a hatch's: left, right), then its top (back, front; a hatch's:
  /// right, left). Empty: it has none.
  final List<Vector3> glass;

  /// The cut line on the shell, in order round the panel.
  final List<Vector3> cut;
  final Vector3 hingeFrom, hingeTo;

  /// How far it swings open (radians; 0 for a sliding door).
  final double openAngle;

  /// How far a sliding door slides back (metres).
  final double slide;

  @override
  List<Vector3> get points => [...cut, ...glass, hingeFrom, hingeTo];

  @override
  DoorMount mirrored() => DoorMount(
    kind,
    side.mirrored,
    door: door,
    cut: _mzs(cut),
    hingeFrom: _mz(hingeFrom),
    hingeTo: _mz(hingeTo),
    openAngle: openAngle,
    slide: slide,
    glass: _mzs(glass),
    tag: tag,
  );
}

/// A box inside the car (engine bay, cargo).
class BoxMount extends CarMount {
  const BoxMount(
    MountKind kind, {
    required this.min,
    required this.max,
    this.place,
    this.driven = DrivenWheels.front,
    this.railHeight,
    this.tieDowns = const [],
    this.guard,
    this.lid,
  }) : super(kind, CarSide.centre);
  final Vector3 min, max;

  /// A bed's guard frame behind the cab: where it stands along the car
  /// and the top of its rail (cargo only; null: none).
  final (double x, double y)? guard;

  /// A lid in a bed's floor (the engine's, under it): from, to along the
  /// car, its half width (cargo only; null: none).
  final (double x0, double x1, double z)? lid;

  /// Where an engine sits (engine bays only).
  final EnginePlace? place;

  /// The wheels it drives (engine bays only).
  final DrivenWheels driven;

  /// A bed's rail height above the ground (cargo only).
  final double? railHeight;

  /// Where loads are strapped (cargo only).
  final List<Vector3> tieDowns;

  Vector3 get size => max - min;

  @override
  List<Vector3> get points => [min, max, ...tieDowns];

  @override
  BoxMount mirrored() => BoxMount(
    kind,
    min: Vector3(min.x, min.y, -max.z),
    max: Vector3(max.x, max.y, -min.z),
    place: place,
    driven: driven,
    railHeight: railHeight,
    tieDowns: _mzs(tieDowns),
    guard: guard,
    lid: lid,
  );
}

/// A seat spot: where a sitter's hip joint goes.
class SeatSpot {
  const SeatSpot({
    required this.hip,
    required this.cushionY,
    required this.driver,
    this.floorY,
  });
  final Vector3 hip;
  final double cushionY;
  final bool driver;

  /// The floor this seat stands on where it is not the cabin's (a step
  /// over the wheels); null: the cabin's.
  final double? floorY;

  SeatSpot mirrored() => SeatSpot(
    hip: _mz(hip),
    cushionY: cushionY,
    driver: driver,
    floorY: floorY,
  );
}

/// The cabin: floor, seats, steering column, pedal box and headroom, and
/// the room the interior parts are fitted to (the walls, the dash, the
/// roof lining). The driver's side follows the design's drive side.
class CabinMount extends CarMount {
  const CabinMount({
    required this.driverSide,
    required this.floorY,
    required this.headroomY,
    required this.seats,
    required this.columnFrom,
    required this.columnTo,
    required this.pedalMin,
    required this.pedalMax,
    required this.halfWidth,
    required this.doorHalfWidth,
    required this.roofHalfWidth,
    required this.sideY,
    required this.dashX,
    required this.dashTopY,
    required this.dashLowY,
    required this.headerX,
    required this.roofRearX,
    required this.rearX,
    this.screenFootX,
    this.backFoot,
    this.loadStep,
    this.roofless = false,
  }) : super(MountKind.cabin, CarSide.centre);

  /// The car has no roof over its cabin (an open top): [headroomY] and
  /// the lining are where the roof would be (what is built inside to the
  /// roof's height still is), but nothing is there over a head
  /// ([ceilingAt]).
  final bool roofless;

  /// How far over the roof's height the sky is, for a cabin with none.
  static const openSky = 5.0;

  /// What a head, hair or an arm can reach up to at [x]: the roof's
  /// underside, or with no roof the open sky.
  double ceilingAt(double x) => roofless ? headroomY + openSky : headroomAt(x);

  /// The same over the whole cabin.
  double get ceilingY => roofless ? headroomY + openSky : headroomY;

  /// This cabin with its roof taken off.
  CabinMount roofOff() => CabinMount(
    driverSide: driverSide,
    floorY: floorY,
    headroomY: headroomY,
    seats: seats,
    columnFrom: columnFrom,
    columnTo: columnTo,
    pedalMin: pedalMin,
    pedalMax: pedalMax,
    halfWidth: halfWidth,
    doorHalfWidth: doorHalfWidth,
    roofHalfWidth: roofHalfWidth,
    sideY: sideY,
    dashX: dashX,
    dashTopY: dashTopY,
    dashLowY: dashLowY,
    headerX: headerX,
    roofRearX: roofRearX,
    rearX: rearX,
    screenFootX: screenFootX,
    backFoot: backFoot,
    loadStep: loadStep,
    roofless: true,
  );

  /// Where the floor behind the front seats is raised (a step over the
  /// engine or the rear wheels that runs on to the cabin's back): its
  /// front edge (x) and its height. Null: the floor is [floorY] there.
  final (double x, double y)? loadStep;

  /// The floor's height at [x] behind the front seats.
  double floorAt(double x) => switch (loadStep) {
    (final sx, final sy) when x <= sx => sy,
    _ => floorY,
  };

  /// Where the back glass (or a folding top's back) comes down behind
  /// the roof: its foot (x, y), where a body gives it.
  final (double x, double y)? backFoot;

  /// The roof's underside at [x]: [headroomY] under the roof, lower
  /// under the back's slope behind it.
  double headroomAt(double x) {
    final foot = backFoot;
    if (foot == null || x >= roofRearX || foot.$1 >= roofRearX) {
      return headroomY;
    }
    final t = ((roofRearX - x) / (roofRearX - foot.$1)).clamp(0.0, 1.0);
    return headroomY + (foot.$2 - headroomY) * t;
  }

  /// The windscreen's foot at the dash's top, where a body gives it
  /// (what stands on the dash keeps clear of the glass).
  final double? screenFootX;

  /// How far forward the glass is at [h] over the dash's top (null: not
  /// given).
  double? glassX(double h) => switch (screenFootX) {
    final foot? =>
      foot - (foot - headerX) * (h / (headroomY - dashTopY)).clamp(0.0, 1.0),
    null => null,
  };

  /// [CarSide.right] for right-hand drive.
  final CarSide driverSide;

  /// The cabin floor's height and the roof's underside (a car with no
  /// roof: the windscreen's top).
  final double floorY, headroomY;
  final List<SeatSpot> seats;

  /// The steering column, from the bulkhead to the wheel's hub.
  final Vector3 columnFrom, columnTo;

  /// The pedal box.
  final Vector3 pedalMin, pedalMax;

  /// The cabin's inner half width: between the trim walls (over the
  /// wheel arches), between the door cards (beside the front seats) and
  /// under the roof lining.
  final double halfWidth, doorHalfWidth, roofHalfWidth;

  /// The top of the trim walls behind the doors (where a cage's rear
  /// stays land).
  final double sideY;

  /// The dash: its face (x), its top and its lower edge.
  final double dashX, dashTopY, dashLowY;

  /// The roof lining: its front edge (at the windscreen's header) and
  /// its back edge.
  final double headerX, roofRearX;

  /// The back end of the cabin's floor.
  final double rearX;

  SeatSpot get driverSeat => seats.firstWhere((s) => s.driver);

  /// The seats in rows, front first (each row from the left).
  List<List<SeatSpot>> get rows {
    final out = <List<SeatSpot>>[];
    final sorted = [...seats]..sort((a, b) => b.hip.x.compareTo(a.hip.x));
    for (final s in sorted) {
      if (out.isNotEmpty && (out.last.first.hip.x - s.hip.x).abs() < 0.2) {
        out.last.add(s);
      } else {
        out.add([s]);
      }
    }
    for (final r in out) {
      r.sort((a, b) => a.hip.z.compareTo(b.hip.z));
    }
    return out;
  }

  @override
  List<Vector3> get points => [
    for (final s in seats) s.hip,
    columnFrom,
    columnTo,
    pedalMin,
    pedalMax,
  ];

  @override
  CabinMount mirrored() => CabinMount(
    driverSide: driverSide.mirrored,
    floorY: floorY,
    headroomY: headroomY,
    seats: [for (final s in seats) s.mirrored()],
    columnFrom: _mz(columnFrom),
    columnTo: _mz(columnTo),
    pedalMin: Vector3(pedalMin.x, pedalMin.y, -pedalMax.z),
    pedalMax: Vector3(pedalMax.x, pedalMax.y, -pedalMin.z),
    halfWidth: halfWidth,
    doorHalfWidth: doorHalfWidth,
    roofHalfWidth: roofHalfWidth,
    sideY: sideY,
    dashX: dashX,
    dashTopY: dashTopY,
    dashLowY: dashLowY,
    headerX: headerX,
    roofRearX: roofRearX,
    rearX: rearX,
    screenFootX: screenFootX,
    backFoot: backFoot,
    loadStep: loadStep,
    roofless: roofless,
  );
}

/// Every mount a body publishes.
class CarMounts {
  CarMounts(this.all);
  final List<CarMount> all;

  /// The mounts of [kind].
  Iterable<CarMount> of(MountKind kind) => all.where((m) => m.kind == kind);

  /// The mount of [kind] on [side] (null: the body has none).
  CarMount? find(MountKind kind, [CarSide side = CarSide.centre]) {
    for (final m in all) {
      if (m.kind == kind && m.side == side) return m;
    }
    return null;
  }

  bool has(MountKind kind) => all.any((m) => m.kind == kind);

  CabinMount get cabin => of(MountKind.cabin).first as CabinMount;

  List<ArchMount> get arches => [
    for (final m in of(MountKind.arch)) m as ArchMount,
  ];

  /// The mount called [id] (`CarMount.id`).
  CarMount? byId(String id) {
    for (final m in all) {
      if (m.id == id) return m;
    }
    return null;
  }
}
