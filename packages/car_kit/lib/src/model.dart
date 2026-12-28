/// A car as plain data (buildable off the UI thread), and in a scene.
library;

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:room_kit/room_kit.dart'
    show
        RoomTexture,
        goodsColour,
        groundShade,
        realisticPage,
        roomTextureImage,
        roomTextures,
        softLight;

import 'bodies/body.dart';
import 'design.dart';
import 'geometry.dart';
import 'lights.dart';
import 'mounts.dart';
import 'paint/blood.dart';
import 'paint/finish.dart';
import 'paint/patterns.dart' show SecondFinish;
import 'paint/livery.dart';
import 'parts/back_fit.dart';
import 'parts/engine.dart';
import 'parts/interior.dart';
import 'parts/interior_wear.dart' show InteriorWearSource;
import 'parts/kit.dart' show lampLidsId;
import 'parts/wipers.dart' show wipersGameData;
import 'parts/service.dart';
import 'parts/tyres.dart' as tyres show tyreLean;
import 'parts/tyres.dart' hide tyreLean;
import 'parts/derby.dart' show DerbyFit;
import 'parts/weapons.dart' show MountedWeapon;
import 'parts/wheels.dart' show WheelSpec, tyreDrops, tyrePieceOf;
import 'pose.dart';
import 'registry.dart' show CarKit;
import 'window_fit.dart';
import 'windows.dart';

/// One piece of a car: a mesh with the light baked into its colours,
/// placed at [position] in car space.
class CarPiece {
  CarPiece(
    this.name,
    this.mesh, {
    Vector3? position,
    this.wheel = false,
    this.glass = false,
    this.mover,
    this.extra = false,
    this.tint,
    this.paint = false,
    Vector3? axle,
    this.unsprung = false,
    this.kingpin,
    this.cabin = false,
    this.plastic = false,
    this.engine = false,
    this.bay = false,
    this.ground = false,
    this.picture = false,
    this.damagePart,
    this.stage = 0,
    this.base,
    this.dark = false,
    this.room,
    this.wear = 0,
  }) : position = position ?? Vector3.zero(),
       axle = axle ?? Vector3(0, 0, 1);
  final String name;
  final Mesh mesh;

  /// The part that takes damage it belongs to (damage.dart: a bumper, a
  /// door, a window...), if any.
  final String? damagePart;

  /// Its damage stage (`DamageStage.index`: 0 good, 1 beat up, 2
  /// damaged, 3 wrecked). A piece at a stage above 0 is skinned from
  /// that stage's page ([CarModel.damagePages]).
  final int stage;

  /// The piece this one is a damaged version of (its name), if any.
  final String? base;

  /// A lamp broken past lighting (a wrecked lamp): drawn, never lit.
  final bool dark;

  /// The interior condition it is a version of (`InteriorWear.index`: 0
  /// the cabin as built; 1 used, 2 worn, 3 wrecked: skinned from that
  /// stage's page, [CarModel.wearPage]; parts/interior_wear.dart).
  final int wear;

  /// A Room Creator object's piece (a can, a monitor in the back): drawn
  /// with the room's material it names (`objects`: its colours alone;
  /// `tex:<id>`: room_kit's texture `<id>`; `glow:<id>` or `glow`: the
  /// same, unlit), not a page of the car's. Null: the car's own.
  final String? room;
  final Vector3 position;

  /// It rolls: turns about [axle] through its [position] (the hub).
  final bool wheel;

  /// The axis a wheel rolls round (its own Z, leant by its camber).
  final Vector3 axle;

  /// It stays with the wheels when the body is raised or lowered (a
  /// brake calliper), not with the body.
  final bool unsprung;

  /// It steers (a front wheel, its calliper): it turns about the upright
  /// line through this point. Null: it does not.
  final Vector3? kingpin;

  /// See-through (window glass).
  final bool glass;

  /// The moving part it belongs to ([CarMover.id]: a door, the bonnet,
  /// the hatch), if any.
  final String? mover;

  /// Outside the size a car is measured by (door mirrors).
  final bool extra;

  /// A see-through piece's own tint (null: the window glass's).
  final int? tint;

  /// A kit part that carries body paint: the finish is baked into it as
  /// into the body's panels.
  final bool paint;

  /// It is skinned from the interior parts' page ([CarModel.cabinPage]),
  /// not the body's.
  final bool cabin;

  /// A see-through piece of clear plastic (a clear knob): milkier than
  /// glass, and drawn over what is inside it.
  final bool plastic;

  /// An engine bay or underside part: skinned from the engine's tiles
  /// on the interior parts' page.
  final bool engine;

  /// It is in the engine bay: out of sight, and not drawn, until the
  /// bay's cover ([CarModel.bayAccess]) is open.
  final bool bay;

  /// It lies on the ground (an underglow's light): it stays there when
  /// the body is raised or lowered, is drawn on layer -1 (over the
  /// ground's base, -2), and only while the glow is on.
  final bool ground;

  /// It is skinned from the engine bay's picture
  /// ([CarModel.bayPicture]).
  final bool picture;

  /// The lamp it is (null: none), by its name (lights.dart).
  late final CarLamp? lamp = dark ? null : CarLamp.of(base ?? name);

  /// This piece moved by [by].
  CarPiece moved(Vector3 by) => _copy(by: by);

  /// This piece riding the part [mover].
  CarPiece on(String mover) => _copy(mover: mover);

  /// This piece called [name].
  CarPiece named(String name) => _copy(name: name);

  /// This piece with [mesh] for its own.
  CarPiece withMesh(Mesh mesh) => _copy(mesh: mesh);

  /// This piece in the damage part [part] (a piece whose name does not
  /// say it: half of one cut in two).
  CarPiece inPart(String part) => _copy(part: part);

  /// This piece riding no part: fixed to the body (a lid a box back
  /// stands over).
  CarPiece get fixed => _copy(fix: true);

  CarPiece _copy({
    Vector3? by,
    String? mover,
    bool fix = false,
    String? name,
    Mesh? mesh,
    String? part,
  }) => CarPiece(
    name ?? this.name,
    mesh ?? this.mesh,
    position: by == null ? position : position + by,
    wheel: wheel,
    glass: glass,
    mover: fix ? null : mover ?? this.mover,
    extra: extra,
    tint: tint,
    paint: paint,
    axle: axle,
    unsprung: unsprung,
    kingpin: kingpin == null || by == null ? kingpin : kingpin! + by,
    cabin: cabin,
    plastic: plastic,
    engine: engine,
    bay: bay,
    ground: ground,
    picture: picture,
    damagePart: part ?? damagePart,
    stage: stage,
    base: base,
    dark: dark,
    room: room,
    wear: wear,
  );
}

/// A part that opens: every piece of it turns about [pivot] round
/// [axis], by [angle] (radians) when fully open.
class CarMover {
  CarMover(
    this.id,
    this.pivot,
    this.axis,
    this.angle, {
    this.slide,
    this.on,
    this.sill,
    this.opensWith,
    this.joint,
  });

  /// Its mount's id: 'door.right', 'door.left', 'bonnet', 'hatch'.
  final String id;
  final Vector3 pivot, axis;
  final double angle;

  /// A sliding door: how far it has moved when fully open (out from the
  /// side and back along it; it does not turn). Null: it turns.
  final Vector3? slide;

  /// The part it is on, and moves with (a window: its door). Null: the
  /// body. With one, it may both turn and slide.
  final String? on;

  /// A window that winds down: up from its door's belt (unit, in the
  /// door's own space, through [pivot]). What of the window is under it
  /// once it has moved is inside the door.
  final Vector3? sill;

  /// The part it opens with, by the same amount (a pop-up top's canvas:
  /// its lid). Null: it opens as the pose says for [id].
  final String? opensWith;

  /// Not a part that opens but a joint a game turns (a weapon's 'yaw',
  /// 'pitch' or 'spin'). Null: it opens.
  final String? joint;

  /// This part moved by [by].
  CarMover moved(Vector3 by) => CarMover(
    id,
    pivot + by,
    axis,
    angle,
    slide: slide,
    on: on,
    sill: sill,
    opensWith: opensWith,
    joint: joint,
  );
}

/// A camera shot of a car: looking at [target] across [span] metres, from
/// [pitch] and [yaw] (yaw 0 looks along -Z, at the car's right side).
class CarShot {
  const CarShot(this.target, this.span, this.pitch, this.yaw);
  final Vector3 target;
  final double span, pitch, yaw;

  Camera camera({double fov = 26}) {
    final cam = Camera(yaw: yaw, pitch: pitch, fov: fov, near: 0.05);
    cam.position =
        target - cam.forward * (span / 2 / math.tan(fov / 2 * math.pi / 180));
    return cam;
  }
}

/// A car as plain data: its pieces and mounts. The same every time for
/// the same design. Car space: metres, front at +X, +Y up, right at +Z,
/// on the ground at y = 0, its length centred on x = 0.
/// Its exported files (when cars export) face +Z like every export:
/// turned on the way out by character_kit's `turnNoseXToZ`, as rides and
/// vehicles are (EXPORTS.md, "Forward").
class CarModel {
  CarModel({
    required this.design,
    required this.body,
    required this.pieces,
    required this.mounts,
    this.movers = const [],
    this.weapons = const [],
    this.derby = DerbyFit.none,
    this.windows = const [],
    this.shownWith = const {},
    this.page,
    this.pageSize = 0,
    this.glassTint = carStockGlass,
    this.lift = 0,
    this.cabinPage,
    this.cabinPageSize = 0,
    this.seats = const [],
    this.interior = const InteriorSpec(),
    this.upholstery = const {},
    this.back = const {},
    this.engine = const EngineSpec(),
    this.engineData = const {},
    this.litPage,
    this.litCabinPage,
    this.glowColor = 0xFF40F0FF,
    this.lightsData = const [],
    this.service = const ServiceSpec(),
    this.livery = const LiverySpec(),
    this.bayPicture,
    this.bayPictureSize = 0,
    List<CarPiece>? undamaged,
    this.damagePages = const {},
    this.blood = BloodLevel.none,
    this.overPage,
    this.layers = const {},
    this.bloodSource,
    this.wearStage = 0,
    this.wearPage,
    this.wearSource,
  }) : undamaged = undamaged ?? pieces,
       pictures = _picturesOf(undamaged ?? pieces);

  /// The car's own pictures its pieces are drawn from (`CarPiece.room`
  /// 'tex:car_...': armour, roof show parts, bed parts, art panels), by
  /// id: width, height, texels. They are made where the car is built,
  /// often another isolate, and go with it ([keepPictures]).
  final Map<String, (int, int, Uint32List)> pictures;

  static Map<String, (int, int, Uint32List)> _picturesOf(
    List<CarPiece> pieces,
  ) => {
    for (final id in {
      for (final p in pieces)
        if (p.room?.startsWith('tex:car_') ?? false) p.room!.substring(4),
    })
      if (roomTextures[id] case final t?) id: (t.w, t.h, t.pixels),
  };

  /// Puts [pictures] where this isolate looks for them (its own kept).
  void keepPictures() {
    for (final MapEntry(key: id, value: (w, h, px)) in pictures.entries) {
      roomTextures.putIfAbsent(id, () => RoomTexture.made(id, w, h, () => px));
    }
  }

  final CarDesign design;
  final CarBody body;

  /// What is drawn: every part at the damage stage the design gives it
  /// ([undamaged] with the damaged parts' pieces swapped for their
  /// stage's).
  final List<CarPiece> pieces;

  /// The pieces with nothing damaged and the inside like new (damage.dart
  /// makes every stage of every part from them, interior_wear.dart every
  /// stage of the inside: the .glb carries them all).
  final List<CarPiece> undamaged;

  /// The interior's condition ([InteriorWear.index]), the page its pieces
  /// at that stage are skinned from (the cabin page faded, stained, with
  /// the body's cabin tiles on it; null: like new) and what every stage
  /// is made from (null: no interior to wear).
  final int wearStage;
  final Uint32List? wearPage;
  final InteriorWearSource? wearSource;

  /// The pages of the damage stages [pieces] uses, by stage (1 beat up, 2
  /// damaged, 3 wrecked): [page] with that stage's scrapes and bare metal
  /// painted on every part that takes damage.
  final Map<int, Uint32List> damagePages;

  /// How much blood is on it (paint/blood.dart), that level's picture
  /// ([bloodTexels] square; null: none) and where every piece's corners
  /// are in it. The .glb carries all three levels' pictures.
  final BloodLevel blood;

  /// Which level of each layer (paint/layers.dart: 'mud', 'bullets',
  /// 'blood') it shows, by the layer's id; none: left out.
  final Map<String, String> layers;

  /// The layers it shows as one picture and its side (null: none).
  final (Uint32List, int)? overPage;
  final BloodSource? bloodSource;

  /// The body's mounts, where they are on the body: the body stands
  /// [lift] higher in the car than they say (its ride height).
  final CarMounts mounts;

  /// How much higher the body stands than stock (lowered: below 0).
  final double lift;

  /// The weapons on it (parts/weapons.dart), each with its joints,
  /// muzzles and limits.
  final List<MountedWeapon> weapons;

  /// The derby parts on it (parts/derby.dart): pipe mouths, what is held
  /// shut.
  final DerbyFit derby;

  /// What opens (empty for a grey box).
  final List<CarMover> movers;

  /// The side windows that wind down (each a part in [movers] too, on
  /// its door).
  final List<CarWindow> windows;

  /// Pieces that are inside the body until a part opens (a pop-up
  /// lamp's box under its lid): by name ([CarPiece.base] or its name),
  /// the part's id. They are not drawn while that part is shut.
  final Map<String, String> shownWith;

  /// The texture page: ARGB, [pageSize] square (null for a grey box:
  /// plain shaded solids).
  final Uint32List? page;
  final int pageSize;

  /// The window glass's tint.
  final int glassTint;

  /// The interior parts' texture page: ARGB, [cabinPageSize] square.
  final Uint32List? cabinPage;
  final int cabinPageSize;

  /// The pages with the lamps lit ([page]'s and [cabinPage]'s, the lamps'
  /// tiles as they look switched on): made once with the model; a lamp
  /// piece is skinned from one or the other by the lights ([CarLights]).
  final Uint32List? litPage, litCabinPage;

  /// The picture laid in the open engine bay ([CarPiece.picture]): ARGB,
  /// [bayPictureSize] square (null: the bay shows the modelled engine).
  final Uint32List? bayPicture;
  final int bayPictureSize;

  /// The underglow's and the under-dash glow's colour (the 'glow'
  /// channel).
  final int glowColor;

  /// Each light as a game needs it (`lightsGameData`).
  final List<Map<String, Object?>> lightsData;

  /// Its taxi and patrol parts (parts/service.dart).
  final ServiceSpec service;

  /// Its livery, stickers, plates and wear (painted into [page]).
  final LiverySpec livery;

  /// The lamps it has, each once (the creator offers only their
  /// switches).
  Set<LampKind> get lampKinds => {
    for (final p in pieces)
      if (p.lamp case final l?) l.kind,
  };

  /// The seats as built, in car space (the game data's seat spots): the
  /// driver's first.
  final List<CarSeat> seats;

  /// The interior it is built with.
  final InteriorSpec interior;

  /// What the seats are covered in, as a game needs it
  /// (`upholsteryGameData`).
  final Map<String, Object?> upholstery;

  /// What fills the back, as a game needs it (`backGameData`).
  final Map<String, Object?> back;

  /// The engine bay and underside it is built with, and what a game
  /// needs to know about them (`engineGameData`).
  final EngineSpec engine;
  final Map<String, Object?> engineData;

  /// What is opened to see the engine ([CarPose]'s id): the bonnet over
  /// an engine in front, else the engine's cover (a seat base, a lid;
  /// a body that does not model one yet has no such moving part, and
  /// shows its engine in a cut-away). The engine bay's pieces
  /// ([CarPiece.bay]) are not drawn while it is shut.
  String get bayAccess {
    final bay = mounts.find(MountKind.engineBay);
    final front = bay is! BoxMount || bay.place == EnginePlace.front;
    return front && movers.any((m) => m.id == 'bonnet')
        ? 'bonnet'
        : CarPose.engineCover;
  }

  /// The driver's seat.
  CarSeat get driverSeat => seats.firstWhere((s) => s.driver);

  /// What a game needs to know to put people in the car (JSON): which
  /// side it is driven from, and each seat spot (the hip point, the
  /// cushion's height, whether it is the driver's, how far the seat
  /// goes down and back, the tallest person who fits), the driver's
  /// first. Car space, at the ride height.
  ///
  /// And its drivetrain, engine and weight ('drivetrain': the layout's
  /// letters, the driven wheels, where the engine is; 'engine': what it
  /// is, cylinders, a rough power class, the class of its sound, its
  /// bay's box; 'mass': estimates of the kerb weight, the centre of
  /// mass and the front axle's share). Labels and estimates only.
  ///
  /// And its lights ('lights': each lamp's kind, side, where it is, which
  /// way it shines and its colour; 'glow': the underglow's kind, the
  /// under-dash glow, their colour).
  ///
  /// And, on a car that carries them, its taxi or patrol parts
  /// ('service': the sign's lamp and colours; the beacons' lamps by side,
  /// their colours, the modes and the flash patterns).
  ///
  /// And its livery ('livery': the livery's kind and colours, the race
  /// number, the plates' style and text, how worn and how dirty it is).
  ///
  /// And its tyres ('tyres': the tyre, its tread (skid_kit's id: the
  /// skid marks it leaves), its width in millimetres).
  ///
  /// And its seats' covers ('upholstery': the seats, the panels' cover
  /// and what it is made of, the sides' material, the three seat
  /// colours).
  ///
  /// And what fills the back ('back': the fill, in the cabin or the bed,
  /// the lining's and the fit-out's colours, about what it weighs,
  /// whether its fairy lights light, whether it lies over the engine's
  /// lid in a bed's floor, its box).
  ///
  /// And the side windows that wind down ('windows': each one's part and
  /// door, how far its pane goes down, the opening it leaves, whether
  /// someone beside it can lean out of it: window_fit.dart).
  Map<String, Object?> get gameData => {
    'drive': design.drive.name,
    'seats': [for (final s in seats) s.toJson()],
    ...engineData,
    'lights': lightsData,
    'glow': {
      'underglow': Underglow.of(design).name,
      'dash': DashGlow.of(design) == DashGlow.on,
      'color': glowColor,
    },
    'service': ?serviceGameData(service, [
      for (final p in pieces)
        if (p.lamp != null) p.name,
    ]),
    'paint': paintData,
    'livery': livery.gameData,
    'tyres': _tyres(WheelSpec.of(design, body)),
    'rims': rimsData,
    'upholstery': upholstery,
    'back': back,
    'windows': windowsGameData(this),
    'wipers': ?wipersGameData(this),
  };

  /// The paint ('paint'): its finish, its colours (opaque ARGB) and where
  /// the second one goes; a colour-shift paint's two ends ('shift': the
  /// page has the turn baked in by the way each panel faces; a game
  /// with a shader of its own can turn it by the view instead).
  Map<String, Object?> get paintData {
    int col(String id) => CarKit.channel(id)!.valueIn(design);
    final finish = PaintFinish.of(design);
    return {
      'finish': finish.name,
      'color': col('paint'),
      'twoTone': TwoTone.of(design).name,
      'second': col('paint2'),
      if (SecondFinish.of(design) != SecondFinish.same)
        'secondFinish': SecondFinish.of(design).name,
      if (finish == PaintFinish.shift)
        'shift': [col('paint'), col('paintShift')],
    };
  }

  /// The rims ('rims'): their finish and their colours front and rear
  /// (opaque ARGB; the same unless the rear rims have their own).
  Map<String, Object?> get rimsData {
    final w = WheelSpec.of(design, body);
    final all = CarKit.channel('rim')!.valueIn(design);
    return {
      'finish': w.finish.name,
      'front': w.rimFront ?? all,
      'rear': w.rimRear ?? all,
    };
  }

  Map<String, Object?> _tyres(WheelSpec w) => {
    'kind': w.tyre.name,
    'tread': w.tyre.tread.id,
    'widthMm': (w.width * 1000).round(),
    // (Each wheel's tyre as the design has it, and how far each state
    // lets its corner down: EXPORTS.md, Cars: Tyres.)
    'states': {for (final id in tyreWheels) id: tyreOf(design, id).name},
    'drops': {
      for (final e in tyreDrops(w).entries)
        e.key.name: (e.value * 10000).round() / 10000,
    },
  };

  /// How the body leans on its tyres (a flat or a bare rim lets its
  /// corner down; all good: not at all).
  late final TyreLean tyreLean = tyres.tyreLean(
    design,
    WheelSpec.of(design, body),
    mounts.arches,
  );

  /// The body's size: length (x), height (y), width (z).
  Vector3 get size => Vector3(body.length, body.height, body.width);

  /// The triangles drawn with everything shut: every piece but the
  /// engine bay's, which are out of sight (and not drawn) until its
  /// cover is open, and are counted by [bayTriangleCount].
  int get triangleCount =>
      pieces.fold(0, (n, p) => n + (p.bay ? 0 : p.mesh.triangleCount));

  /// The engine bay's triangles: drawn only while its cover is open.
  int get bayTriangleCount =>
      pieces.fold(0, (n, p) => n + (p.bay ? p.mesh.triangleCount : 0));

  /// The smallest box round every piece, as a car is measured (without
  /// its door mirrors; everything shut): (minX, minY, minZ, maxX, maxY,
  /// maxZ).
  List<double> get bounds {
    final b = [
      double.infinity,
      double.infinity,
      double.infinity,
      -double.infinity,
      -double.infinity,
      -double.infinity,
    ];
    for (final p in pieces) {
      if (p.extra) continue;
      final m = p.mesh.bounds;
      for (var k = 0; k < 3; k++) {
        b[k] = math.min(b[k], m[k] + p.position[k]);
        b[k + 3] = math.max(b[k + 3], m[k + 3] + p.position[k]);
      }
    }
    return b;
  }

  /// Its camera shots: 'full' (three-quarter front), 'front', 'side',
  /// 'back', 'wheel' (the front right wheel close up), 'cabin' (in at
  /// the driver's door), 'engine' (down into the engine bay), 'under'
  /// (up at the floor) and 'load' (in at the back, from behind and
  /// above: what fills the back, or the bed).
  Map<String, CarShot> get shots {
    final t = Vector3(0, body.height / 2, 0);
    final span = body.length * 1.25;
    final hub = pieces
        .firstWhere(
          (p) => p.name == 'wheel.front.right',
          orElse: () => pieces.first,
        )
        .position;
    // In at the driver's door, from a little ahead and above.
    final side = mounts.cabin.driverSide.sign;
    final driver = mounts.cabin.driverSeat.hip;
    // Down into the engine bay from the front corner, and up at the
    // floor from the same side.
    final box = mounts.find(MountKind.engineBay);
    final bay = box is BoxMount
        ? (box.min + box.max) * 0.5 + Vector3(0, lift, 0)
        : t;
    // In at the back: the bed, or the room behind the front seats.
    final bed = bedBack(mounts);
    final room = bed ?? cabinBack(mounts.cabin);
    final load = room == null
        ? Vector3(mounts.cabin.rearX + 0.4, mounts.cabin.floorY + lift + 0.4, 0)
        : Vector3((room.front + room.rear) / 2, room.floor + lift + 0.3, 0);
    return {
      'load': CarShot(
        load,
        body.width * 1.7,
        bed != null ? -0.7 : -0.42,
        -math.pi / 2 - 0.5,
      ),
      // (An engine behind the cabin: from the back corner.)
      'engine': CarShot(
        bay,
        body.width * 1.05,
        -0.78,
        box is BoxMount && box.place != EnginePlace.front
            ? -(math.pi / 2 - 0.45)
            : math.pi / 2 - 0.45,
      ),
      'under': CarShot(
        Vector3(0, body.clearance + lift, 0),
        span * 0.92,
        0.5,
        math.pi / 4,
      ),
      'cabin': CarShot(
        Vector3(driver.x + 0.15, driver.y + lift + 0.3, driver.z * 0.4),
        1.9,
        -0.32,
        side > 0 ? 0.5 : math.pi - 0.5,
      ),
      'wheel': CarShot(hub, 1.1, -0.12, 0.35),
      'full': CarShot(t, span, -0.25, math.pi / 4),
      'front': CarShot(t, body.width * 1.6, -0.05, math.pi / 2),
      'side': CarShot(t, span, -0.03, 0),
      // (The left side: a left-hand part's damage.)
      'sideLeft': CarShot(t, span, -0.03, math.pi),
      'back': CarShot(t, body.width * 1.6, -0.05, -math.pi / 2),
    };
  }
}

/// A car in a scene.
class Car {
  Car._(
    this.model,
    this.root,
    this.wheels,
    this._axles,
    this._movers,
    this._page,
    this._steered,
    this._cabinPage,
    this._named,
    this._litPage,
    this._litCabinPage,
    this._bayPicture,
    this._damagePages,
  );
  final CarModel model;

  /// The damage stages' pages in use.
  final List<ui.Image> _damagePages;
  final Node root;
  final List<Node> wheels;
  final List<Vector3> _axles;
  final Map<String, Node> _movers;
  final ui.Image? _page, _cabinPage, _litPage, _litCabinPage, _bayPicture;
  final Map<String, Node> _named;

  /// Each lamp's node, its lamp and the surface it is unlit in.
  late final _lamps = <(Node, CarLamp, Surface?, bool)>[
    for (final p in model.pieces)
      if ((p.lamp, _named[p.name]) case (final l?, final n?))
        (n, l, n.material, p.cabin),
  ];

  /// The glow's light on the ground.
  late final _ground = [
    for (final p in model.pieces)
      if (p.ground) ?_named[p.name],
  ];

  /// The lit looks: made the first time each is asked for, then kept (a
  /// light switched on swaps a node's surface, nothing more).
  final _litLooks = <(bool, LampLevel, int), Surface>{};

  Surface _lit(bool cabin, LampLevel level, int? glow) {
    final s = (level.shade * 255).round();
    final color = glow ?? (0xFF000000 | s << 16 | s << 8 | s);
    return _litLooks[(cabin, level, color)] ??= Surface(
      texture: cabin ? _litCabinPage : _litPage,
      color: color,
      lit: false,
      name: 'car lamp lit',
    );
  }

  CarLights _lights = CarLights.off;

  /// Which lights are on (the pose's: [pose] sets them too).
  CarLights get lights => _lights;
  set lights(CarLights l) {
    _lights = l;
    _pose = CarPose(_pose.open, l);
    for (final (n, lamp, off, cabin) in _lamps) {
      final level = l.level(lamp);
      final glow = lamp.kind == LampKind.glow || lamp.kind == LampKind.dashGlow;
      n.material = level == LampLevel.off
          ? off
          : _lit(cabin, level, glow ? model.glowColor : null);
    }
    for (final n in _ground) {
      n.visible = l.glow;
    }
    if (_movers.containsKey(lampLidsId)) {
      _setMovers();
      _showBehind();
    }
  }

  /// Where each named node stands as built.
  late final _home = <Node, Vector3>{
    for (final n in _named.values) n: n.position.clone(),
  };

  /// What steers: each node, where it stands straight ahead and the
  /// point it turns about.
  final List<(Node, Vector3, Vector3)> _steered;
  double _roll = 0, _steer = 0;

  /// Each mesh's colours as it was built (the light is baked again when
  /// a piece turns).
  final _built = <Mesh, Uint32List>{};

  CarPose _pose = CarPose.shut;
  CarPose get pose => _pose;

  /// Each wound-down window's piece as it was built (what is drawn is
  /// cut at the door's belt).
  final _whole = <Node, Mesh?>{};

  /// Where [m]'s node is when shut: its pivot, from the part it is on.
  Vector3 _restOf(CarMover m) {
    final on = model.movers.where((o) => o.id == m.on).firstOrNull;
    return on == null ? m.pivot : m.pivot - on.pivot;
  }

  void _rebake(Node n, Quaternion turn) {
    final m = n.mesh;
    if (m?.colors case final c?) {
      rebake(m!, _built[m] ??= Uint32List.fromList(c), turn);
    }
    for (final child in n.children) {
      _rebake(child, turn);
    }
  }

  /// Turns the wheels to [angle] (radians; rolling towards +X is
  /// negative).
  void roll(double angle) {
    _roll = angle;
    _turnWheels();
  }

  /// How far the front wheels are steered (radians).
  double get steering => _steer;

  /// Steers the front wheels (and their callipers) to [angle] (radians;
  /// to the car's left is positive), each about its kingpin. A view
  /// state: a design's wheels are checked to clear the arches up to
  /// `steerLock` either way.
  void steer(double angle) {
    _steer = angle;
    final q = Quaternion.axisAngle(Vector3(0, 1, 0), angle);
    final c = math.cos(angle), s = math.sin(angle);
    for (final (n, at, pivot) in _steered) {
      final d = at - pivot;
      n.position = pivot + Vector3(d.x * c + d.z * s, d.y, d.z * c - d.x * s);
      if (!wheels.contains(n)) {
        n.rotation = q;
        _rebake(n, q.conjugated());
      }
    }
    _turnWheels();
  }

  void _turnWheels() {
    final turn = Quaternion.axisAngle(Vector3(0, 1, 0), _steer);
    for (final (i, w) in wheels.indexed) {
      final spin = Quaternion.axisAngle(_axles[i], _roll);
      final q = _steered.any((s) => s.$1 == w) ? turn * spin : spin;
      w.rotation = q;
      // (The light is baked the way the node is drawn.)
      _rebake(w, q.conjugated());
    }
  }

  /// How far the part [id] stands open: as the pose says; pop-up lamp
  /// lids ([lampLidsId]) are also up whenever the head lamps behind them
  /// are lit (a lit lamp is never shown through a shut lid).
  double openOf(String id) {
    final open = _pose.of(id);
    if (id != lampLidsId) return open;
    final lit =
        _lights.level(const CarLamp(LampKind.head, 1)) != LampLevel.off ||
        _lights.level(const CarLamp(LampKind.high, 1)) != LampLevel.off;
    return lit ? 1 : open;
  }

  void _setMovers() {
    // (A wound-down window's pieces whole again, to be lit as they turn.)
    _whole.forEach((n, mesh) => n.mesh = mesh);
    for (final m in model.movers) {
      final node = _movers[m.id];
      if (node == null) continue;
      final open = openOf(m.opensWith ?? m.id);
      final q = Quaternion.axisAngle(m.axis, m.angle * open);
      if (m.slide case final by?) {
        node.position = _restOf(m) + by * open;
      }
      node.rotation = q;
      // (What is on a part that is on another is lit as both turn it.)
      if (m.on == null) _rebake(node, q);
      // (One that turns against it, a lamp's own lid, by both.)
      if (m.on == lampLidsId) {
        final under = model.movers.firstWhere((o) => o.id == m.on);
        _rebake(
          node,
          Quaternion.axisAngle(under.axis, under.angle * openOf(under.id)) * q,
        );
      }
    }
    // A window wound down: what of it is under the belt is inside its
    // door, and not drawn.
    for (final m in model.movers) {
      if (m.sill == null) continue;
      final open = openOf(m.id);
      for (final n in _movers[m.id]?.children ?? const <Node>[]) {
        final whole = _whole[n] ??= n.mesh;
        if (whole == null) continue;
        final cut = windowMeshAt(whole, m, open, at: n.position);
        n.mesh = cut ?? whole;
        n.visible = cut != null;
        // (Its blood goes down with the glass: shown while it is up.)
        for (final c in n.children) {
          if (c.name.endsWith(bloodNodeSuffix)) c.visible = open <= 0;
        }
      }
    }
  }

  /// Opens and shuts the doors, the bonnet and the hatch, and sets the
  /// lights ([lights]).
  set pose(CarPose pose) {
    _pose = pose;
    if (pose.lights != _lights) lights = pose.lights;
    _setMovers();
    final bay = pose.of(model.bayAccess) > 0;
    for (final p in model.pieces) {
      if (p.bay) _named[p.name]?.visible = bay;
    }
    _showBehind();
  }

  /// What is inside the body until a part opens: drawn while it is open
  /// (a pop-up lamp also while the lights raise it), unless its own part
  /// on that has turned it back in (a wink).
  void _showBehind() {
    for (final p in model.pieces) {
      final id = model.shownWith[p.base ?? p.name];
      if (id == null) continue;
      final own = model.movers.where((m) => m.id == p.mover).firstOrNull;
      _named[p.name]?.visible =
          openOf(id) > 0 && !(own?.on == id && openOf(own!.id) >= 1);
    }
  }

  /// Sets [seat] for a sitter: its cushion [drop] lower, its backrest
  /// leaning back by [recline] (radians; null: as built), the seat
  /// [slide] forward on its rails. A view state,
  /// as the pose; a fixed seat (a rear bench) stays as it is.
  void setSeat(
    CarSeat seat, {
    double drop = 0,
    double? recline,
    double slide = 0,
  }) {
    final down = Vector3(slide, -drop, 0);
    final cushion = _named[seat.cushion], back = _named[seat.back];
    if (cushion != null) cushion.position = _home[cushion]! + down;
    if (back != null) {
      final q = Quaternion.axisAngle(
        Vector3(0, 0, 1),
        (recline ?? seat.recline) - seat.recline,
      );
      back
        ..position = _home[back]! + down
        ..rotation = q;
      _rebake(back, q);
    }
  }

  void dispose() {
    for (final p in [
      _page,
      _cabinPage,
      _litPage,
      _litCabinPage,
      _bayPicture,
      ..._damagePages,
    ]) {
      if (p != null) releaseImage(p);
    }
  }
}

/// The sort group of a car's pieces: character_kit's `facetSortGroup`,
/// so a person sitting in it sorts truly with it (a test checks they
/// match).
const carSortGroup = 1;

/// Gaps between a car's layers that still decide the draw order (see
/// `Node.sortSlack`; the plan: 0.5 mm).
const carSortSlack = 0.0005;

/// Window glass: clear, with a soft glint (the sun full on a windscreen
/// would hide the cabin).
const carGlass = Clear(tint: 0.8, cover: 0.04, edge: 0.4, shine: 0.3);

/// A lamp's clear lens or cover: nearly colourless, a glint across it.
const carLens = Clear(tint: 0.35, cover: 0.05, edge: 0.5, shine: 0.45);

/// An underglow's light on the ground: its colour laid over it (the
/// page's fade tile says how much), no tint, no glint.
const carGlowLight = Clear(tint: 0, cover: 1, edge: 0, shine: 0);

/// Stock window glass's tint: a light green (the window tint 'Stock').
const carStockGlass = 0xFFB9D2CC;

/// A clear lens's tint: nearly colourless.
const carLensTint = 0xFFE4ECEE;

/// A coloured film or dark glass over a lamp (any other tint): what is
/// behind it takes its colour.
const carFilm = Clear(tint: 0.9, cover: 0.04, edge: 0.4, shine: 0.45);

/// Makes [model]'s texture and nodes. The car carries its own light
/// (baked into its colours) unless [lit] asks for the scene's. Each
/// moving part is its own node (named as its mount: 'door.right',
/// 'bonnet'...) with its pieces under it.
/// [realistic]: in the realistic look a room it stands in has (room_kit's
/// RoomStyle): its paint and pictures calmer, its light smooth.
Future<Car> instantiateCar(
  CarModel model, {
  bool lit = false,
  bool realistic = false,
}) async {
  Uint32List drawn(Uint32List page) => realistic ? realisticPage(page) : page;
  final page = model.page == null
      ? null
      : await imageFromArgb(drawn(model.page!), model.pageSize, model.pageSize);
  final surface = Surface(texture: page, lit: lit, name: 'car');
  final cabinPage = model.cabinPage == null
      ? null
      : await imageFromArgb(
          drawn(model.cabinPage!),
          model.cabinPageSize,
          model.cabinPageSize,
        );
  final cabin = Surface(texture: cabinPage, lit: lit, name: 'car cabin');
  // The engine bay's picture (when it shows one).
  final bayPicture = model.bayPicture == null
      ? null
      : await imageFromArgb(
          drawn(model.bayPicture!),
          model.bayPictureSize,
          model.bayPictureSize,
        );
  final picture = Surface(texture: bayPicture, lit: lit, name: 'car bay');
  // The lamps lit: their pages made once, now, beside the others.
  final litPage = model.litPage == null
      ? null
      : await imageFromArgb(
          drawn(model.litPage!),
          model.pageSize,
          model.pageSize,
        );
  final litCabinPage = model.litCabinPage == null
      ? null
      : await imageFromArgb(
          drawn(model.litCabinPage!),
          model.cabinPageSize,
          model.cabinPageSize,
        );
  // The glow's light on the ground: its colour laid over the ground,
  // fading out (the fade is the page's alpha).
  final glowGround = Surface(
    color: model.glowColor,
    texture: page,
    lit: false,
    doubleSided: true,
    clear: carGlowLight,
    name: 'car glow',
  );
  final glass = Surface(
    color: model.glassTint,
    lit: lit,
    doubleSided: true,
    clear: carGlass,
    name: 'car glass',
  );
  final tinted = <int, Surface>{};
  Surface clear(int tint) => tinted[tint] ??= Surface(
    color: tint,
    lit: lit,
    doubleSided: true,
    clear: tint == carLensTint ? carLens : carFilm,
    name: 'car lens',
  );
  final plastics = <int, Surface>{};
  Surface plastic(int tint) => plastics[tint] ??= Surface(
    color: tint,
    lit: lit,
    doubleSided: true,
    clear: Clear.plastic,
    name: 'car clear plastic',
  );
  // The damage stages' pages, each made once, now (only those in use).
  final damageImages = <ui.Image>[];
  final damaged = <int, Surface>{};
  for (final e in model.damagePages.entries) {
    final img = await imageFromArgb(
      drawn(e.value),
      model.pageSize,
      model.pageSize,
    );
    damageImages.add(img);
    damaged[e.key] = Surface(texture: img, lit: lit, name: 'car damage');
  }
  // The interior's condition: its stage's page (made once, now).
  Surface? worn;
  if (model.wearPage case final w?) {
    final img = await imageFromArgb(
      drawn(w),
      model.cabinPageSize,
      model.cabinPageSize,
    );
    damageImages.add(img);
    worn = Surface(texture: img, lit: lit, name: 'car cabin worn');
  }
  // Room Creator objects' materials: their own textures (room_kit's
  // pictures, made once and kept by room_kit), their light baked in as
  // the car's.
  model.keepPictures();
  final rooms = <String, Surface>{};
  Surface roomSurface(String m) => rooms[m] ??= () {
    final at = m.indexOf(':');
    final img = at < 0
        ? null
        : roomTextureImage('${realistic ? 'rp_' : ''}${m.substring(at + 1)}');
    return Surface(
      texture: img,
      lit: !m.startsWith('glow') && lit,
      name: 'room $m',
    );
  }();
  // The mud, blood and bullet holes: one picture, drawn over every piece
  // they land on.
  Surface? blood, bloodGlass;
  if (model.overPage case (final b, final side)?) {
    final img = await imageFromArgb(b, side * 2, side);
    damageImages.add(img);
    blood = Surface(texture: img, lit: lit, name: 'car over');
    // (On a window it is seen from both sides.)
    bloodGlass = Surface(
      texture: img,
      lit: lit,
      doubleSided: true,
      name: 'car over glass',
    );
  }
  final named = <String, Node>{};
  final top = Node(name: 'car');
  // (On a flat or a bare rim: the body leans on its tyres, under the
  // car's own node, each wheel let down by its suspension's share.)
  final lean = model.tyreLean;
  final root = lean.isNone
      ? top
      : top.add(
          Node(
            name: 'car.lean',
            position: Vector3(0, -lean.down, 0),
            rotation: lean.turn,
          ),
        );
  Vector3 corner(CarPiece p) {
    final n = p.name.split('.');
    final id =
        tyrePieceOf(p.name)?.$1 ??
        // (What stands on a wheel: its calliper, its half of an axle.)
        (n.length == 3 && (n[0] == 'caliper' || n[0] == 'axle')
            ? '${n[1]}.${n[2]}'
            : null);
    return Vector3(0, -(lean.wheel[id] ?? 0), 0);
  }

  final movers = <String, Node>{
    for (final m in model.movers)
      if (m.on == null)
        m.id: root.add(Node(name: m.id, position: m.pivot.clone())),
  };
  // (A part on another: under it, placed from its pivot.)
  for (final m in model.movers) {
    final on = model.movers.where((o) => o.id == m.on).firstOrNull;
    if (on == null || movers[on.id] == null) continue;
    movers[m.id] = movers[on.id]!.add(
      Node(name: m.id, position: m.pivot - on.pivot),
    );
  }
  final wheels = <Node>[];
  final axles = <Vector3>[];
  final steered = <(Node, Vector3, Vector3)>[];
  final ways = blood == null ? null : LayerWays.of(model.pieces);
  for (final p in model.pieces) {
    final mover = model.movers.where((m) => m.id == p.mover).firstOrNull;
    final n = (movers[p.mover] ?? root).add(
      Node(
        name: p.name,
        mesh: realistic ? realisticCarMesh(p) : p.mesh,
        material: p.room != null
            ? roomSurface(p.room!)
            : p.ground
            ? glowGround
            : p.plastic
            ? plastic(p.tint ?? carLensTint)
            : p.glass
            ? (p.tint == null ? glass : clear(p.tint!))
            : p.picture
            ? picture
            : p.wear > 0 && worn != null
            ? worn
            : p.cabin || p.engine
            ? cabin
            : (damaged[p.stage] ?? surface),
        // (Clear plastic is drawn over what is inside it.)
        depthBias: p.plastic ? 0.03 : 0,
        // (The glow's light lies on the ground, over its base.)
        layer: p.ground ? -1 : 0,
        position: mover == null
            ? p.position + corner(p)
            : p.position - mover.pivot,
        sortGroup: carSortGroup,
        sortSlack: carSortSlack,
      ),
    );
    named[p.name] = n;
    if (blood != null) {
      final (page, side) = model.overPage!;
      if (model.bloodSource?.overlay(p, page, side, ways) case final over?) {
        // (Its blood: the same faces again just over it, under its node,
        // so it moves, turns and hides with it.)
        n.add(
          Node(
            name: '${p.name}$bloodNodeSuffix',
            mesh: over,
            material: p.glass ? bloodGlass : blood,
            sortGroup: carSortGroup,
            sortSlack: carSortSlack,
          ),
        );
      }
    }
    // (The engine bay is shut, the glow off.)
    if (p.bay || p.ground) n.visible = false;
    // (Inside the body until its part opens.)
    if (model.shownWith.containsKey(p.base ?? p.name)) n.visible = false;
    if (p.wheel) {
      wheels.add(n);
      axles.add(p.axle);
    }
    if (p.kingpin case final k?) {
      steered.add((n, p.position + corner(p), k + corner(p)));
    }
  }
  return Car._(
    model,
    top,
    wheels,
    axles,
    movers,
    page,
    steered,
    cabinPage,
    named,
    litPage,
    litCabinPage,
    bayPicture,
    damageImages,
  );
}

/// Piece [p]'s mesh in the realistic look: its light smooth over its
/// curves, darker towards the ground, and the colours of what has no picture (a Room Creator
/// object's piece) as goods are.
Mesh realisticCarMesh(CarPiece p) {
  final m = groundShade(softLight(p.mesh), p.position.y, 1.5);
  final cols = m.colors;
  if (p.room != 'objects' || cols == null) return m;
  return Mesh(
    positions: m.positions,
    normals: m.normals,
    uvs: m.uvs,
    indices: m.indices,
    colors: Uint32List.fromList([for (final c in cols) goodsColour(c)]),
    sortOffsets: m.sortOffsets,
  );
}
