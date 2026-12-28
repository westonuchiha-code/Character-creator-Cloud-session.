/// Wheels: rims, tyres and brakes, their size, width, offset and camber,
/// the ride height, and whether they fit a body's arches. Any body: a
/// wheel only reads the body's `arch` mounts.
///
/// A wheel is built round its hub with its axle along Z (its outer face
/// towards +Z on the right, -Z on the left), then tilted by its camber.
/// The rim's face is mapped by its polar picture (`Atlas.wheel`, painted
/// by wheel_paint.dart to match the geometry: spokes on spokes).
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';
import 'package:skid_kit/skid_kit.dart' show TreadPattern, treadOfCarTyre;

import 'armour.dart' show TyreArmour, WheelArmour;
import '../bodies/body.dart';
import '../design.dart';
import '../geometry.dart';
import '../model.dart';
import '../mounts.dart';
import '../paint/livery.dart' show Wear;
import '../paint/page.dart';
import '../paint/rim_split.dart';

/// The rim's style.
enum RimStyle {
  steelDome('Steel, dome cap', 0),
  steelCap('Steel, hubcap', 0),
  rally8('Rally 8-spoke', 8),
  spoke5('5-spoke', 5),
  spoke6('6-spoke', 6),
  split5('Split 5-spoke', 5),
  deepDish('Deep dish', 4),
  mesh('Mesh', 0),
  fineMesh('Fine mesh', 0),
  turbine('Turbine', 0),
  slotMag('Slot mag', 5),
  wire('Wire', 0);

  const RimStyle(this.label, this.spokes);
  final String label;

  /// Its spokes (0: a closed face: the brakes do not show).
  final int spokes;

  /// The brakes show between its spokes.
  bool get open => spokes > 0;

  /// The flat lip round its edge, radially (metres).
  double get lip => switch (this) {
    deepDish => 0.032,
    mesh || slotMag => 0.02,
    wire => 0.018,
    steelDome => 0.022,
    steelCap => 0.012,
    fineMesh => 0.013,
    _ => 0.011,
  };

  /// How far its face sits in from the lip (the dish).
  double get dish => switch (this) {
    deepDish => 0.064,
    mesh || slotMag || wire => 0.03,
    steelDome => 0.024,
    steelCap => 0.006,
    fineMesh => 0.014,
    turbine => 0.018,
    rally8 => 0.02,
    _ => 0.024,
  };

  /// Each spoke's width at the hub and at the rim.
  (double, double) get spokeWidth => switch (this) {
    rally8 => (0.022, 0.026),
    spoke5 => (0.034, 0.046),
    spoke6 => (0.03, 0.036),
    split5 => (0.013, 0.016),
    deepDish => (0.044, 0.058),
    // (Broad arms, a kidney slot between each two.)
    slotMag => (0.06, 0.105),
    _ => (0, 0),
  };

  /// A mesh rim's lattice: how many thin straight spokes lean each way
  /// round it, how far each leans from the cap to the lip (in steps
  /// between spokes: 1 crosses its neighbour once, 1.5 twice) and how
  /// wide each is. (0, 0, 0): not a mesh rim.
  (int, double, double) get lattice => switch (this) {
    mesh => (16, 1, 0.014),
    fineMesh => (22, 1.5, 0.009),
    // (Wire spokes: many, thin, crossing twice.)
    wire => (22, 2, 0.008),
    _ => (0, 0, 0),
  };

  /// Its centre cap's radius.
  double get cap => switch (this) {
    mesh => 0.058,
    wire => 0.046,
    _ => centreCap,
  };

  /// How much deeper the spokes sit at the hub than at the rim.
  double get concave => switch (this) {
    spoke5 || spoke6 => 0.008,
    split5 => 0.006,
    _ => 0,
  };

  /// Its spokes' angles (radians, about the axle; 0 along +X).
  List<double> get spokeAngles {
    if (this == split5) {
      return [
        for (var k = 0; k < 5; k++)
          for (final d in [-0.15, 0.15]) math.pi / 2 + 2 * math.pi * k / 5 + d,
      ];
    }
    return [
      for (var k = 0; k < spokes; k++) math.pi / 2 + 2 * math.pi * k / spokes,
    ];
  }
}

/// The rim's finish.
enum RimFinish {
  painted('Painted'),
  polishedLip('Painted, polished lip'),
  chrome('Chrome'),
  gold('Gold'),
  gunmetal('Gunmetal');

  const RimFinish(this.label);
  final String label;
}

/// The tyres. Each has a tread (skid_kit's `treadPatterns`: the map
/// its tread is painted from and its skid marks are drawn from): the
/// first five their own painters' (matched by the maps, tested), the
/// rest painted from their maps.
enum TyreKind {
  street('Street'),
  slick('Slick'),
  offroad('Chunky off-road'),
  whitewall('White wall'),
  stretched('Stretched'),
  // (The owner's kei van and truck tyre references, 2026-12-21.)
  keiVan('Kei van rib'),
  touring('Touring'),
  asymmetric('Asymmetric'),
  directional('Directional'),
  allTerrain('All-terrain'),
  mudLug('Mud lug');

  const TyreKind(this.label);
  final String label;

  /// The tyre called [id] (the street tyre if there is none).
  static TyreKind of(String? id) => _enum(values, id);

  /// Its tread (skid_kit's tread pattern).
  TreadPattern get tread => treadOfCarTyre(name);

  /// Whether it is a chunky tyre: taller, its tread in blocks standing
  /// proud of the grooves round it, blocks down its shoulders.
  bool get chunky => this == offroad || this == allTerrain || this == mudLug;
}

/// A tyre's state: as made, let down flat (sagging, its sidewalls
/// folded and bulging out where it meets the road), or gone (the bare
/// rim on the road, shreds of rubber left on it). Each wheel's is set on
/// its own (`CarDesign.tyres`); the .glb carries every state of every
/// wheel (EXPORTS.md, Cars: Tyres).
enum TyreState {
  good('Good'),
  flat('Flat'),
  rim('Bare rim');

  const TyreState(this.label);
  final String label;

  /// The state called [id] (good if there is none).
  static TyreState of(String? id) => _enum(values, id);
}

/// The brakes.
enum Brakes {
  drum('Drums', 0),
  disc('Discs', 0.105),
  big('Big brake kit', 0.145);

  const Brakes(this.label, this.discRadius);
  final String label;

  /// The disc's radius (drums: none).
  final double discRadius;
}

/// Rim sizes offered (inches) and tyre widths (mm).
const rimInches = [12, 13, 14, 15, 16, 17];
const tyreWidths = [135, 145, 155, 165, 175, 185, 195, 205];

/// Offsets by id: label, mm out from the stock place.
const wheelOffsets = <String, (String, int)>{
  'stock': ('Stock', 0),
  'in20': ('Tucked in 20 mm', -20),
  'in10': ('Tucked in 10 mm', -10),
  'out10': ('Out 10 mm', 10),
  'out20': ('Out 20 mm', 20),
  'out35': ('Poke 35 mm', 35),
};

/// Camber by id: label, degrees the top leans in.
const wheelCambers = <String, (String, double)>{
  'none': ('None', 0),
  'mild': ('Mild (1.5°)', 1.5),
  'stance': ('Stance (4°)', 4),
  'extreme': ('Extreme (8°)', 8),
};

/// Ride heights by id: label, mm over stock.
const rideHeights = <String, (String, int)>{
  'stock': ('Stock', 0),
  'lifted': ('Lifted', 70),
  'raised': ('Raised', 35),
  'lowered': ('Lowered', -20),
  'slammed': ('Slammed', -45),
  // (High on suspension of its own: parts/lift_kit.dart.)
  'high': ('High lift', 300),
  'sky': ('Sky lift', 370),
};

/// The least a car is lifted for its suspension to show (metres over
/// stock): under it, the arms of the underside (parts/engine_build.dart).
const liftKitFrom = 0.2;

/// The colour of its arms, springs and brackets.
const suspensionColour = 'suspension';

/// Tyre heights by id: label, mm more rubber all round.
const tyreHeights = <String, (String, int)>{
  'stock': ('Stock', 0),
  'tall': ('Tall', 20),
  'big': ('Big', 40),
};

/// The wheel slots' ids, as the registry names them.
abstract final class WheelSlots {
  static const rim = 'rim',
      finish = 'rimFinish',
      tyre = 'tyre',
      size = 'wheelSize',
      width = 'tyreWidth',
      height = 'tyreHeight',
      offset = 'offset',
      camber = 'camber',
      ride = 'ride',
      brakes = 'brakes';
}

T _enum<T extends Enum>(List<T> values, String? id) =>
    values.firstWhere((v) => v.name == id, orElse: () => values.first);

/// Gap kept between a tyre and the arch round it.
const archGap = 0.006;

/// How far a wheel may stand out past the body's side (a little poke).
const pokeAllowance = 0.012;

/// How far the front wheels steer each way at full lock (radians).
const steerLock = 35 * math.pi / 180;

/// Gap kept between a tyre and the arch round it while it steers (less
/// than [archGap]: it may come close, never touch).
const lockGap = 0.002;

/// Rim edge past the tyre's bead (the flange).
const _flange = 0.013;

/// A car's wheels as built: the choices of its design resolved on its
/// body (the 'stock' ones are the body's own).
class WheelSpec {
  WheelSpec({
    required this.rim,
    required this.finish,
    required this.tyre,
    required this.inch,
    required this.width,
    required this.offset,
    required this.camber,
    required this.ride,
    required this.brakes,
    required this.radius,
    this.rimFront,
    this.rimRear,
    this.armour = TyreArmour.none,
    this.cover = WheelArmour.none,
  });

  /// [d]'s wheels on [b].
  factory WheelSpec.of(CarDesign d, CarBody b) {
    final p = d.parts;
    final tyre = _enum(TyreKind.values, p[WheelSlots.tyre]);
    final size = p[WheelSlots.size] ?? 'stock';
    final inch = int.tryParse(size) ?? b.rimInch;
    final wid = p[WheelSlots.width] ?? 'stock';
    final mm = int.tryParse(wid);
    final width = mm == null ? b.wheelWidth : mm / 1000;
    final bead = inch * 0.0127;
    final stockLike = size == 'stock' && wid == 'stock';
    final finish = _enum(RimFinish.values, p[WheelSlots.finish]);
    final split =
        RimSplit.of(d) == RimSplit.own &&
        (finish == RimFinish.painted || finish == RimFinish.polishedLip) &&
        Wear.of(d) != Wear.barnFind;
    // Bigger rims: lower profiles, the same height near enough (a
    // little more each inch); chunky tyres stand taller; stretched ones
    // are low and pulled over a wide rim.
    var target = b.wheelRadius + 0.002 * (inch - b.rimInch);
    if (tyre.chunky) target += 0.028;
    final double wall = switch (tyre) {
      TyreKind.stretched => 0.36 * width,
      _ when tyre.chunky => (target - bead).clamp(0.4 * width, 1.0 * width),
      _ =>
        stockLike
            ? b.wheelRadius - bead
            : (target - bead).clamp(math.max(0.3 * width, 0.04), 0.85 * width),
    };
    return WheelSpec(
      rim: _enum(RimStyle.values, p[WheelSlots.rim]),
      finish: finish,
      tyre: tyre,
      inch: inch,
      width: width,
      offset: (wheelOffsets[p[WheelSlots.offset]]?.$2 ?? 0) / 1000,
      camber: (wheelCambers[p[WheelSlots.camber]]?.$2 ?? 0) * math.pi / 180,
      ride: (rideHeights[p[WheelSlots.ride]]?.$2 ?? 0) / 1000,
      brakes: _enum(Brakes.values, p[WheelSlots.brakes]),
      radius: bead + wall + (tyreHeights[p[WheelSlots.height]]?.$2 ?? 0) / 1000,
      // (Rear rims in a colour of their own: paint/rim_split.dart.)
      rimFront: split ? d.colors['rim'] ?? 0xFFC4C8CC : null,
      rimRear: split ? d.colors[RimSplit.channel] ?? 0xFFE8742A : null,
      armour: TyreArmour.of(d),
      cover: WheelArmour.of(d),
    );
  }

  /// The front and the rear rims' colours when the rear have their own
  /// (painted rims, not rusted away; null: all four the rims' colour).
  final int? rimFront, rimRear;

  /// Whether the lip is polished metal whatever the rims' paint.
  bool get polishedLip =>
      finish == RimFinish.polishedLip ||
      (finish == RimFinish.painted &&
          (rim == RimStyle.deepDish || rim == RimStyle.mesh));

  /// Studs in its tyre, a spike at its hub (parts/armour.dart).
  final TyreArmour armour;

  /// What covers its rim (the same).
  final WheelArmour cover;

  final RimStyle rim;
  final RimFinish finish;
  final TyreKind tyre;
  final int inch;

  /// The tyre's (and rim's) width, metres.
  final double width;

  /// Out from the stock place (+: out), metres.
  final double offset;

  /// The top's lean in (radians).
  final double camber;

  /// The body's height over stock (+: up), metres.
  final double ride;
  final Brakes brakes;

  /// The tyre's outer radius.
  final double radius;

  double get h => width / 2;

  /// The tread's half width (a stretched tyre's is narrower than its
  /// rim).
  double get treadH => tyre == TyreKind.stretched ? 0.82 * h : h;

  /// How far in from the tread's edge the tyre's shoulder starts to turn
  /// down to the sidewall, and how far down it has come at the edge.
  double get shoulder => switch (tyre) {
    TyreKind.slick => 0.018,
    _ when tyre.chunky => 0.006,
    _ => 0.012,
  };
  static const shoulderDrop = 0.016;

  /// The rim's bead seat and its lip's outer radius.
  double get bead => inch * 0.0127;
  double get rimRadius => bead + _flange;

  /// The inside of the barrel (the lip's inner edge).
  double get barrel => rimRadius - rim.lip;

  /// How far the hub stands off the ground; the top of the tyre is as
  /// far above it (camber tilts a shoulder up).
  double get reach => radius * math.cos(camber) + h * math.sin(camber.abs());

  // The rim's layers along the axle (z out from the wheel's middle).
  double get zLip => h - 0.006;
  static const _spokeT = 0.014, _caliperT = 0.022;

  /// How far in the face sits (less on a narrow rim: the brake must fit
  /// behind it).
  double get dish => rim.open
      ? math.min(rim.dish, 2 * h - 0.057 - _spokeT - rim.concave)
      : math.min(rim.dish, h);
  double get zFace => zLip - dish;
  double get zSpokeBack => zFace - rim.concave - _spokeT;
  double get zCaliperOut => zSpokeBack - 0.005;
  double get zCaliperIn => zCaliperOut - _caliperT;
  double get zDisc => zCaliperIn - 0.004;
  double get zBack => zDisc - 0.008;

  /// The brake's radius (a drum's face, else the disc's).
  double get brakeRadius =>
      brakes == Brakes.drum ? math.min(0.1, barrel - 0.03) : brakes.discRadius;

  /// The calliper's outer edge.
  double get caliperOuter => brakeRadius + 0.01;

  /// How far out from the hub a flat tyre's tread lies where it meets
  /// the road: the rim's lip, the folded sidewalls under it and the
  /// rubber of the tread (more on a tall tyre, never under 2 cm).
  /// (A little more than life, arcade style: the rim sits plainly low
  /// in it, so a flat reads at a glance from a game's distance.)
  double get flatRadius =>
      rimRadius + math.max(0.014, 0.1 * (radius - rimRadius) + 0.007);

  /// How far each flat tyre's sidewall bulges out along the axle where
  /// it meets the road, times the tyre's half width.
  static const flatBulge = 1.1;

  /// How much a flat tyre sags all round (its walls' height kept).
  static const flatSag = 0.82;

  /// The bare rim's barrel (the bead seat) and its flanges' thickness.
  static const flangeT = 0.006, flangeIn = 0.014;
}

/// What keeps a wheel from fitting, and by how much.
class WheelProblem {
  const WheelProblem(this.kind, this.by, this.message);

  /// 'tall', 'poke', 'inner', 'lock' or 'brakes'.
  final String kind;

  /// How far over (metres).
  final double by;
  final String message;
}

String _mm(double m) => '${(m * 1000).ceil()}';

/// How far [w]'s tyre on the steering arch [a] gets into the arch's
/// round ([lockGap] kept) as it steers to [steerLock] either way:
/// metres, at most 0 where it clears.
///
/// The wheel turns about an upright line through the stock hub, so a
/// wheel set further out (or in) swings on a longer arm; the tyre's
/// corners reach further along the car as it turns, and its top sits
/// higher in the arch on a lowered car. Measured over the arch's top and
/// shoulders (from 30° up each side, where the wing comes down over the
/// tyre); lower down, the opening's ends are left to the standing fit.
double lockRub(WheelSpec w, ArchMount a) {
  final limit = a.archRadius - lockGap;
  final centre = a.hub.y + w.ride, hub = w.reach;
  final cg = math.cos(w.camber), sg = math.sin(w.camber);
  const steps = 7, round = 36;
  var rub = double.negativeInfinity;
  for (var k = 1; k <= steps; k++) {
    // (Either way: the tyre's two ends swap.)
    final d = steerLock * k / steps;
    final cd = math.cos(d), sd = math.sin(d);
    // The tyre as built: the tread's edges and, lower, its shoulders'.
    for (final (rad, zl) in [
      (w.radius, w.treadH - w.shoulder),
      (w.radius, w.shoulder - w.treadH),
      (w.radius - WheelSpec.shoulderDrop, w.treadH),
      (w.radius - WheelSpec.shoulderDrop, -w.treadH),
    ]) {
      for (var i = 0; i < round; i++) {
        final t = 2 * math.pi * i / round;
        final xl = rad * math.cos(t), yl = rad * math.sin(t);
        // Leant by its camber, set out by its offset, then steered.
        final out = w.offset + zl * cg - yl * sg;
        final x = xl * cd + out * sd;
        final dy = hub + yl * cg + zl * sg - centre;
        if (dy > a.archRadius / 2) {
          rub = math.max(rub, math.sqrt(x * x + dy * dy) - limit);
        }
      }
    }
  }
  return rub;
}

/// Why [w] does not fit [arches] (empty: it fits). The tyre must clear
/// the arch's top (the hub rises with a bigger tyre, and drops with the
/// body), stand out no more than [pokeAllowance] past the side, and keep
/// clear of the arch's inner wall at the top (camber leans it in); the
/// front wheels must still clear their arches steered to full lock
/// either way ([lockRub]); big brakes must fit inside the rim.
///
/// [widen]: how much further out the arches' sides stand (overfenders);
/// [widest]: no overfender would make them wider still. [sill]: how high
/// the body's lower edge stands at stock ride: a car lifted till its hubs
/// are under it takes tyres bigger than its arches (only what of them is
/// up in the arch must clear it).
List<WheelProblem> wheelProblems(
  WheelSpec w,
  List<ArchMount> arches, {
  double widen = 0,
  bool widest = false,
  double? sill,
}) {
  var tall = 0.0, poke = 0.0, inner = 0.0;
  var lock = 0.0;
  for (final a in arches) {
    if (a.steers) lock = math.max(lock, lockRub(w, a));
    final hz = a.hub.z.abs();
    final skin = hz + a.maxWheelWidth / 2, wall = skin - a.archWidth;
    // The tyre's round must stay inside the arch's round: its hub sits
    // [WheelSpec.reach] up, the arch's centre at the body's hub height.
    final rise = math.max(0.0, w.reach - (a.hub.y + w.ride));
    final edge = (sill ?? 0) + w.ride - w.reach;
    final wide = edge <= 0
        ? w.reach
        : edge >= w.reach
        ? 0.0
        : math.sqrt(w.reach * w.reach - edge * edge);
    tall = math.max(tall, rise + wide - (a.archRadius - archGap));
    poke = math.max(poke, hz + w.offset + w.h - (skin + widen + pokeAllowance));
    final innerTop =
        hz +
        w.offset -
        (w.h * math.cos(w.camber) + w.radius * math.sin(w.camber));
    inner = math.max(inner, wall + archGap - innerTop);
  }
  return [
    if (tall > 1e-9)
      WheelProblem(
        'tall',
        tall,
        'Too tall for the arches by ${_mm(tall)} mm: needs more ride '
            'height or smaller wheels',
      ),
    if (poke > 1e-9)
      WheelProblem(
        'poke',
        poke,
        'Sticks out ${_mm(poke + pokeAllowance)} mm past the arches: needs '
            '${widest
                ? ''
                : widen > 0
                ? 'wider overfenders, '
                : 'overfenders, '}'
            'a narrower wheel or less offset',
      ),
    if (inner > 1e-9)
      WheelProblem(
        'inner',
        inner,
        'Rubs the inside of the arches by ${_mm(inner)} mm: needs less '
            'width or camber, or more offset',
      ),
    // (Only what steering adds: a wheel too tall standing straight is
    // said so above.)
    if (tall <= 1e-9 && lock > 1e-9)
      WheelProblem(
        'lock',
        lock,
        'Rubs the arch at full lock by ${_mm(lock)} mm: needs less offset, '
            'a narrower wheel or more ride height',
      ),
    if (w.brakes != Brakes.drum && w.caliperOuter + 0.004 > w.barrel)
      WheelProblem(
        'brakes',
        w.caliperOuter + 0.004 - w.barrel,
        'No room for the ${w.brakes.label.toLowerCase()} inside this rim: '
            'needs a bigger wheel',
      ),
  ];
}

/// A wheel's id: its arch's axle and side ('front.right', 'rear.left').
String wheelIdOf(ArchMount a) => '${a.axle.name}.${a.side.name}';

/// The four wheels (and the callipers behind open rims) of [w] on
/// [arches], standing on the ground, each at its tyre state in [states]
/// (by its id, [wheelIdOf]; a wheel left out is good). Each is named
/// after its arch ('wheel.front.right', 'caliper.front.right'; at its
/// other states see [wheelStatePieces]).
List<CarPiece> buildWheels(
  WheelSpec w,
  List<ArchMount> arches, {
  Map<String, TyreState> states = const {},
}) {
  final out = <CarPiece>[];
  for (final a in arches) {
    final id = wheelIdOf(a);
    final (at, kingpin, tilt) = _hubOf(w, a);
    out.addAll(_statePieces(w, a, states[id] ?? TyreState.good, at, kingpin));
    if (w.rim.open && w.brakes != Brakes.drum) {
      out.add(
        CarPiece(
          'caliper.$id',
          _tilted(caliperMesh(w, a.side.sign), tilt),
          position: at.clone(),
          unsprung: true,
          kingpin: kingpin?.clone(),
        ),
      );
    }
  }
  return out;
}

/// [a]'s wheel of [w] at the tyre state [state] (its calliper is the
/// same at every state: [buildWheels] adds it): the wheel that rolls
/// (`wheel.<id>`; flat or a bare rim, `wheel.<id>.flat` or
/// `wheel.<id>.rim`) and a flat tyre's carcass (`tyre.<id>.flat`, which
/// does not roll: its fold stays on the road while the rim turns in it).
/// Every state round the same hub, where the good wheel's is: a flat
/// tyre or a bare rim stands [tyreDrops] off the ground there, and the
/// car's corner sinks that much to put it on the road.
List<CarPiece> wheelStatePieces(WheelSpec w, ArchMount a, TyreState state) {
  final (at, kingpin, _) = _hubOf(w, a);
  return _statePieces(w, a, state, at, kingpin);
}

/// The name of [wheel]'s rolling piece at [state] ('wheel.front.right',
/// 'wheel.front.right.flat', 'wheel.front.right.rim').
String wheelPieceName(String wheel, TyreState state) =>
    state == TyreState.good ? 'wheel.$wheel' : 'wheel.$wheel.${state.name}';

/// The name of [wheel]'s flat tyre's carcass.
String flatTyreName(String wheel) => 'tyre.$wheel.flat';

/// The wheel and the tyre state a piece of a wheel is ([wheelStatePieces]),
/// by its name (null: not a wheel's).
(String, TyreState)? tyrePieceOf(String name) {
  final p = name.split('.');
  if (p.length < 3 || (p[0] != 'wheel' && p[0] != 'tyre')) return null;
  final id = '${p[1]}.${p[2]}';
  if (p.length == 3) return p[0] == 'wheel' ? (id, TyreState.good) : null;
  if (p.length != 4) return null;
  final s = TyreState.values.where((v) => v.name == p[3]).firstOrNull;
  if (s == null || s == TyreState.good) return null;
  if (p[0] == 'tyre' && s != TyreState.flat) return null;
  return (id, s);
}

/// Where [a]'s wheel of [w] stands (its hub, with the good tyre on the
/// ground), the line it steers about and its camber's turn.
(Vector3, Vector3?, Quaternion) _hubOf(WheelSpec w, ArchMount a) {
  // (A wheel on the centre line stands upright, where its hub is.)
  final sign = a.side.sign;
  final tilt = Quaternion.axisAngle(Vector3(1, 0, 0), sign * w.camber);
  final low = _lowest(w, TyreState.good, a.side.sign, tilt);
  final at = Vector3(a.hub.x, low, a.hub.z + sign * w.offset);
  // (A steering wheel turns about the upright line through its stock
  // hub: set out, it swings on that arm.)
  final kingpin = a.steers ? Vector3(a.hub.x, low, a.hub.z) : null;
  return (at, kingpin, tilt);
}

/// How far below the hub [w]'s wheel at [state] reaches (its meshes as
/// built, leant by [tilt]).
double _lowest(WheelSpec w, TyreState state, double sign, Quaternion tilt) {
  var low = double.infinity;
  for (final m in [
    wheelMesh(w, sign, state),
    if (state == TyreState.flat) flatTyreMesh(w, sign),
  ]) {
    low = math.min(low, _tilted(m, tilt).bounds[1]);
  }
  return -low;
}

/// How far each tyre state of [w] lets the hub down from where the good
/// tyre holds it (metres; good: 0): how far that corner of the car sinks.
/// The same either side.
Map<TyreState, double> tyreDrops(WheelSpec w) {
  final tilt = Quaternion.axisAngle(Vector3(1, 0, 0), w.camber);
  final good = _lowest(w, TyreState.good, 1, tilt);
  return {
    for (final s in TyreState.values)
      s: s == TyreState.good ? 0.0 : good - _lowest(w, s, 1, tilt),
  };
}

List<CarPiece> _statePieces(
  WheelSpec w,
  ArchMount a,
  TyreState state,
  Vector3 at,
  Vector3? kingpin,
) {
  final sign = a.side.sign;
  final id = wheelIdOf(a);
  final tilt = Quaternion.axisAngle(Vector3(1, 0, 0), a.side.sign * w.camber);
  final mesh = _tilted(wheelMesh(w, sign, state), tilt);
  if ((w.rimFront, w.rimRear) case (final front?, final rear?)) {
    tintRims(
      mesh,
      a.axle == Axle.rear ? rear : front,
      rimBase(front, rear),
      reach: (w.polishedLip ? w.barrel : w.rimRadius) / w.radius,
      lip: !w.polishedLip,
    );
  }
  return [
    CarPiece(
      wheelPieceName(id, state),
      mesh,
      position: at.clone(),
      wheel: true,
      axle: tilt.rotated(Vector3(0, 0, 1)),
      kingpin: kingpin?.clone(),
    ),
    if (state == TyreState.flat)
      CarPiece(
        flatTyreName(id),
        _tilted(flatTyreMesh(w, sign), tilt),
        position: at.clone(),
        unsprung: true,
        kingpin: kingpin?.clone(),
      ),
  ];
}

/// [m] turned by [q] about its origin, its light baked again.
Mesh _tilted(Mesh m, Quaternion q) {
  final p = m.positions, n = m.normals;
  for (var i = 0; i < p.length; i += 3) {
    final v = q.rotated(Vector3(p[i], p[i + 1], p[i + 2]));
    final k = q.rotated(Vector3(n[i], n[i + 1], n[i + 2]));
    p[i] = v.x;
    p[i + 1] = v.y;
    p[i + 2] = v.z;
    n[i] = k.x;
    n[i + 1] = k.y;
    n[i + 2] = k.z;
  }
  if (m.colors case final c?) {
    rebake(m, Uint32List.fromList(c), Quaternion.identity());
  }
  return m;
}

/// The page's map of a wheel's face for a tyre of [radius]: seen along
/// the axle, the tyre's edge at the region's edge.
UvMap wheelPolar(double radius) =>
    (p) => Atlas.wheel.at(0.5 + p.x / (2 * radius), 0.5 - p.y / (2 * radius));

/// The sides of every round part of a wheel.
const wheelSides = 12;

/// The radius of an open rim's centre cap.
const centreCap = 0.05;

/// How far behind a mesh rim's face its dark back lies.
const latticeDepth = 0.014;

/// One wheel: tyre, rim and (behind an open rim) the brake and the
/// barrel's inside, untilted, round its hub; [sign]: the outer side (-1
/// left, 1 right). At [state] flat: the rim alone (the carcass round it
/// is [flatTyreMesh]); a bare rim: the rim, the outside of its barrel
/// and flanges, and shreds of rubber left on it.
Mesh wheelMesh(WheelSpec w, double sign, [TyreState state = TyreState.good]) =>
    _Wheel(w, sign).build(state);

/// The sides of a flat tyre's carcass (finer than a wheel's: its fold).
const flatTyreSides = 24;

/// A flat tyre round its hub as [wheelMesh] is: sagging all round, flat
/// where it meets the road ([WheelSpec.flatRadius] below the hub), its
/// sidewalls folded and bulging out there. It does not roll.
Mesh flatTyreMesh(WheelSpec w, double sign) =>
    (_Wheel(w, sign)..flat()).f.build();

/// Where the page has the wheel covers' two metals, on a car with them
/// (room that is free on any other).
final coverTile = Tex(Atlas.free[0].x, Atlas.free[0].y, 38, 6);
final coverRim = Tex(Atlas.free[0].x + 38, Atlas.free[0].y, 26, 6);

class _Wheel {
  _Wheel(this.w, this.sign) : polar = Mapped(wheelPolar(w.radius));
  final WheelSpec w;
  final double sign;
  final f = Facets();
  final Cover polar;
  static const n = wheelSides;
  static final hidden = Mapped((_) => Atlas.well.mid);
  static final side = Fitted(Atlas.rimPaint, density: 90);
  static final deep = Fitted(Atlas.rimDeep, density: 90);
  static final dark = Fitted(Atlas.hubDark, density: 90);
  static final iron = Fitted(Atlas.disc, density: 90);
  static final lip = Fitted(Atlas.rimLip, density: 90);
  static final rubber = Fitted(Atlas.hubDark, density: 90);

  Vector3 p(double x, double y, double z) => Vector3(x, y, sign * z);
  Vector3 at(int i, double rad, double z, [int sides = n]) {
    final a = 2 * math.pi * i / sides;
    return p(rad * math.cos(a), rad * math.sin(a), z);
  }

  /// A band between two rings; (hr, hz): which way it faces, out along
  /// the radius and along the axle.
  void band(
    double r0,
    double z0,
    double r1,
    double z1,
    Cover cover,
    double hr,
    double hz, {
    int sides = n,
  }) {
    for (var i = 0; i < sides; i++) {
      final a = 2 * math.pi * (i + 0.5) / sides;
      f.face(
        [
          at(i, r0, z0, sides),
          at(i + 1, r0, z0, sides),
          at(i + 1, r1, z1, sides),
          at(i, r1, z1, sides),
        ],
        cover,
        toward: p(math.cos(a) * hr, math.sin(a) * hr, hz),
      );
    }
  }

  /// A cone of triangles from a ring to a centre point.
  void fan(double rad, double z, double zc, Cover cover, double hz) {
    for (var i = 0; i < n; i++) {
      f.face(
        [p(0, 0, zc), at(i, rad, z), at(i + 1, rad, z)],
        cover,
        toward: p(0, 0, hz),
      );
    }
  }

  Mesh build(TyreState state) {
    switch (state) {
      case TyreState.good:
        tyre();
      case TyreState.flat:
        // (The carcass is its own piece; the back, the rim's.)
        fan(w.rimRadius, -w.zLip, -w.zLip, hidden, -1);
      case TyreState.rim:
        bare();
    }
    rim();
    final z = w.cover == WheelArmour.none
        ? w.zFace
        : w.cover.index > WheelArmour.shields.index
        ? madeCover(state)
        : cover(state);
    if (w.armour.spiked) hubSpike(z);
    return f.build();
  }

  /// A bare rim's outside: each flange's edge and inner side, the barrel
  /// (the bead seat) between them, the back; and strips of the torn tyre
  /// left round the barrel, below the flanges (the flanges meet the
  /// road).
  void bare() {
    final rr = w.rimRadius, bead = w.bead, zl = w.zLip;
    const t = WheelSpec.flangeT, ins = WheelSpec.flangeIn;
    for (final k in [1.0, -1.0]) {
      band(rr, k * zl, rr, k * (zl - t), lip, 1, 0);
      band(rr, k * (zl - t), bead, k * (zl - ins), lip, 0.4, -k);
    }
    band(bead, zl - ins, bead, -(zl - ins), side, 1, 0);
    fan(rr, -zl, -zl, hidden, -1);
    // The shreds: rubber stuck to the barrel in strips, their free edge
    // torn ragged (the same strips on every wheel).
    const strips = [(0.35, 1.25), (2.3, 2.85), (3.9, 5.05)];
    const ragged = [0.55, 0.2, 0.75, 0.35, 0.6, 0.1, 0.45, 0.8, 0.3];
    final rs = bead + 0.005, z0 = -(zl - ins - 0.002);
    final span = 2 * (zl - ins - 0.002);
    var k = 0;
    for (final (a0, a1) in strips) {
      final steps = math.max(2, ((a1 - a0) / (2 * math.pi / 24)).round());
      for (var i = 0; i < steps; i++) {
        final b0 = a0 + (a1 - a0) * i / steps;
        final b1 = a0 + (a1 - a0) * (i + 1) / steps;
        final e0 = z0 + span * (0.35 + 0.6 * ragged[k % ragged.length]);
        final e1 = z0 + span * (0.35 + 0.6 * ragged[(k + 1) % ragged.length]);
        k++;
        Vector3 q(double a, double z) =>
            p(rs * math.cos(a), rs * math.sin(a), z);
        final m = (b0 + b1) / 2;
        f.face(
          [q(b0, z0), q(b1, z0), q(b1, e1), q(b0, e0)],
          rubber,
          toward: p(math.cos(m), math.sin(m), 0),
        );
      }
    }
  }

  /// A flat tyre's carcass ([flatTyreMesh]): its cross-section (the
  /// tread's edges, the shoulders, the sidewalls' middles, the rim's lip)
  /// sagged, and towards the road its walls bulged out and every point
  /// kept above the road's line, the tread flat on it.
  void flat() {
    final r = w.radius, rr = w.rimRadius, th = w.treadH, edge = w.shoulder;
    const wall = WheelSpec.shoulderDrop;
    final fr = w.flatRadius;
    const nf = flatTyreSides;
    double sag(double rad) => rr + (rad - rr) * WheelSpec.flatSag;
    // The cross-section, out side (z > 0) from the tread's middle to the
    // rim: (radius, z, how far it bulges, how far above the road it
    // stays). Towards the road the wall folds: its lower half bulges
    // out over the road, creased in again under the rim's lip.
    final zMid = (th + w.zLip) / 2 + 0.004;
    final low = (r - wall + rr) / 2;
    final profile = <(double, double, double, double)>[
      (sag(r), th - edge, 0.25, 0),
      (sag(r - wall), th, 0.7, 0.002),
      (sag(low), zMid, 1.0, 0.006),
      (sag((low + rr) / 2), (zMid + w.zLip) / 2, 0.3, 0.012),
      (rr, w.zLip, 0, 0),
    ];
    final last = profile.length - 1;
    final down = -math.pi / 2;
    Vector3 point(int i, int k, double side) {
      final a = 2 * math.pi * i / nf;
      var d = (a - down) % (2 * math.pi);
      if (d > math.pi) d -= 2 * math.pi;
      // (How near the road: 1 under the hub, 0 from 95 degrees round.)
      final near = 1 - (d.abs() / (95 * math.pi / 180)).clamp(0.0, 1.0);
      final s = near * near * (3 - 2 * near);
      final (rad0, z0, bulge, over) = profile[k];
      var rad = rad0;
      final z = z0 + bulge * WheelSpec.flatBulge * w.h * s;
      final sn = math.sin(a);
      // (Kept above the road's line, along its own radius.)
      if (k < last && rad * sn < -(fr - over)) rad = (fr - over) / -sn;
      // (Its edge on the rim's lip: on the lip's [wheelSides] sides.)
      if (k == last) {
        const step = 2 * math.pi / wheelSides;
        final off = (a / step - (a / step).floor() - 0.5).abs() * step;
        rad = rr * math.cos(step / 2) / math.cos(off);
      }
      return p(rad * math.cos(a), rad * sn, side * z);
    }

    Cover treadCover(int i) {
      final a0 = 2 * math.pi * i / nf, step = 2 * math.pi / nf;
      final half = th - edge;
      return Mapped((q) {
        var t = (math.atan2(q.y, q.x) - a0) % (2 * math.pi);
        if (t > math.pi) t -= 2 * math.pi;
        final u = ((i % 4) + (t / step).clamp(0.0, 1.0)) / 4;
        final v = ((sign * q.z + half) / (2 * half)).clamp(0.0, 1.0);
        return Atlas.tread.at(u, v);
      });
    }

    // (A face's way out: across its section, away from the middle of the
    // tyre's section.)
    final centre = ((r + rr) / 2, 0.0);
    Vector3 toward(int i, (double, double) a, (double, double) b) {
      final m = 2 * math.pi * (i + 0.5) / nf;
      var nr = b.$2 - a.$2, nz = -(b.$1 - a.$1);
      final mr = (a.$1 + b.$1) / 2 - centre.$1, mz = (a.$2 + b.$2) / 2;
      if (nr * mr + nz * mz < 0) {
        nr = -nr;
        nz = -nz;
      }
      return p(math.cos(m) * nr, math.sin(m) * nr, nz);
    }

    for (var i = 0; i < nf; i++) {
      final m = 2 * math.pi * (i + 0.5) / nf;
      f.face(
        [
          point(i, 0, -1),
          point(i + 1, 0, -1),
          point(i + 1, 0, 1),
          point(i, 0, 1),
        ],
        treadCover(i),
        toward: p(math.cos(m), math.sin(m), 0),
      );
      for (final side in [1.0, -1.0]) {
        for (var k = 0; k < last; k++) {
          final (ra, za, _, _) = profile[k];
          final (rb, zb, _, _) = profile[k + 1];
          final out = toward(i, (ra, side * za), (rb, side * zb));
          f.face(
            [
              point(i, k, side),
              point(i + 1, k, side),
              point(i + 1, k + 1, side),
              point(i, k + 1, side),
            ],
            polar,
            toward: out,
          );
        }
      }
    }
    // Its studs, but where it lies on the road.
    if (!w.armour.studded) return;
    for (var i = 0; i < nf; i += 2) {
      final m = 2 * math.pi * (i + 0.5) / nf;
      if (math.sin(m) < -0.62) continue;
      final o = p(math.cos(m), math.sin(m), 0);
      for (final t in const [0.15, 0.5, 0.85]) {
        final a = (point(i, 0, -1) + point(i + 1, 0, -1)) / 2.0;
        final b = (point(i, 0, 1) + point(i + 1, 0, 1)) / 2.0;
        stud(a + (b - a) * t, o, 0.009, 0.012);
      }
      final c = (point(i, 1, 1) + point(i + 1, 1, 1)) / 2.0;
      final d = (point(i, 2, 1) + point(i + 1, 2, 1)) / 2.0;
      final u = point(i + 1, 1, 1) - point(i, 1, 1);
      var out = u.cross(d - c).normalized();
      if (out.dot(p(0, 0, 1)) < 0) out = -out;
      stud(c + (d - c) * 0.35, out, 0.014, 0.015);
    }
  }

  void tyre() {
    final r = w.radius, th = w.treadH, edge = w.shoulder;
    const wall = WheelSpec.shoulderDrop, groove = 0.009;
    // The tread: each side of the wheel shows half the tread tile, so its
    // pattern runs on round the tyre. Chunky tyres: every other segment a
    // block standing proud of the groove between.
    final lug = w.tyre.chunky;
    double tread(int i) => lug && i.isOdd ? r - groove : r;
    Cover treadCover(int i) {
      final a0 = 2 * math.pi * i / n, step = 2 * math.pi / n;
      return Mapped((q) {
        var t = (math.atan2(q.y, q.x) - a0) % (2 * math.pi);
        if (t > math.pi) t -= 2 * math.pi;
        final u = (i.isEven ? 0.0 : 0.5) + (t / step).clamp(0.0, 1.0) * 0.5;
        return Atlas.tread.at(u, (sign * q.z + th - edge) / (2 * (th - edge)));
      });
    }

    for (var i = 0; i < n; i++) {
      final a = 2 * math.pi * (i + 0.5) / n, rt = tread(i);
      f.face(
        [
          at(i, rt, -th + edge),
          at(i + 1, rt, -th + edge),
          at(i + 1, rt, th - edge),
          at(i, rt, th - edge),
        ],
        treadCover(i),
        toward: p(math.cos(a), math.sin(a), 0),
      );
      // The shoulders, out and in.
      for (final k in [1.0, -1.0]) {
        f.face(
          [
            at(i, rt, k * (th - edge)),
            at(i + 1, rt, k * (th - edge)),
            at(i + 1, r - wall, k * th),
            at(i, r - wall, k * th),
          ],
          polar,
          toward: p(math.cos(a) * 0.6, math.sin(a) * 0.6, k * 0.8),
        );
      }
    }
    if (lug) {
      // The blocks' ends, and the bit of shoulder beside each.
      for (var i = 0; i < n; i++) {
        final a = 2 * math.pi * i / n;
        // Facing along the turn, away from the block, into the groove.
        final way = i.isEven ? -1.0 : 1.0;
        final t = p(-math.sin(a) * way, math.cos(a) * way, 0);
        f.face(
          [
            at(i, r - groove, -th + edge),
            at(i, r, -th + edge),
            at(i, r, th - edge),
            at(i, r - groove, th - edge),
          ],
          treadCover(i.isEven ? i : i - 1),
          toward: t,
        );
        for (final k in [1.0, -1.0]) {
          f.face(
            [
              at(i, r - groove, k * (th - edge)),
              at(i, r, k * (th - edge)),
              at(i, r - wall, k * th),
            ],
            polar,
            toward: t,
          );
        }
      }
    }
    // The sidewalls down to the rim; the back of the wheel.
    band(r - wall, th, w.rimRadius, w.zLip, polar, 0, 1);
    band(r - wall, -th, w.rimRadius, -w.zLip, polar, 0, -1);
    fan(w.rimRadius, -w.zLip, -w.zLip, hidden, -1);
    if (w.armour.studded) studs();
  }

  static final steel = Fitted(Atlas.chrome, density: 200);

  /// A stud at [c], out along [o]: a four-sided point, [r] at its foot.
  void stud(Vector3 c, Vector3 o, double high, double r) {
    var s = o.cross(p(0, 0, 1));
    if (s.length < 0.1) s = o.cross(Vector3(1, 0, 0));
    s.normalize();
    final t = o.cross(s).normalized();
    final q = [c + s * r, c + t * r, c - s * r, c - t * r];
    for (var i = 0; i < 4; i++) {
      final a = q[i], b = q[(i + 1) % 4];
      f.face([a, b, c + o * high], steel, toward: (a + b) / 2.0 - c + o * r);
    }
  }

  /// Studs all round the tyre: across the middle of each of its flat
  /// treads and on its outer shoulder. None reaches past the tread's
  /// corners: the wheel stands and turns as it did.
  void studs() {
    final r = w.radius, th = w.treadH, edge = w.shoulder;
    final mid = math.cos(math.pi / n);
    for (var i = 0; i < n; i++) {
      final a = 2 * math.pi * (i + 0.5) / n;
      final low = w.tyre.chunky && i.isOdd ? 0.009 : 0.0;
      final o = p(math.cos(a), math.sin(a), 0);
      final across = p(-math.sin(a), math.cos(a), 0);
      final foot = (r - low) * mid;
      final high = math.min(0.012, r * (1 - mid) - 0.0005);
      for (final (z, x) in const [(-0.72, 0.0), (0.0, 0.4), (0.72, 0.0)]) {
        final side = across * (x * r * 0.26);
        stud(o * foot + side + p(0, 0, z * (th - edge)), o, high, 0.012);
      }
      // (On the sidewall under the shoulder, looking out.)
      const wall = WheelSpec.shoulderDrop;
      final zr = (r - wall) * 0.82 + w.rimRadius * 0.18;
      final z = th + (w.zLip - th) * 0.18;
      stud(o * (zr * mid) + p(0, 0, z), p(0, 0, 1), 0.014, 0.015);
    }
  }

  /// The armour's two metals on the wheels' part of the page (painted
  /// there by `paintWheelArmour`, only on a car with covers).
  static final coverMetal = Fitted(coverTile, density: 110);
  static final coverTrim = Fitted(coverRim, density: 110);

  /// A disc bolted over the rim, or a round shield with its boss: just
  /// off the rim's lip, inside the tyre's bead. Returns how far out its
  /// middle is.
  double cover(TyreState state) {
    const s = 12;
    final shield = w.cover == WheelArmour.shields;
    // (A bare rim meets the road on its flanges, not on the shield.)
    final over = state == TyreState.rim ? 0.99 : 1.02;
    final r = w.rimRadius * (shield ? over : 0.97);
    final z0 = math.max(math.max(w.zLip, w.zFace + 0.02), w.treadH - 0.01);
    // Its rings: (radius, how far out), from the edge in.
    final rings = shield
        ? [
            (r, z0 + 0.004),
            (r, z0 + 0.016),
            (r * 0.9, z0 + 0.021),
            (r * 0.84, z0 + 0.014),
            (r * 0.55, z0 + 0.034),
            (r * 0.3, z0 + 0.042),
          ]
        : [
            (r, z0 + 0.004),
            (r, z0 + 0.016),
            (r * 0.7, z0 + 0.018),
            (r * 0.66, z0 + 0.028),
            (r * 0.34, z0 + 0.03),
          ];
    for (var k = 0; k + 1 < rings.length; k++) {
      final (ra, za) = rings[k];
      final (rb, zb) = rings[k + 1];
      for (var i = 0; i < s; i++) {
        final a = 2 * math.pi * (i + 0.5) / s;
        final o = p(math.cos(a), math.sin(a), 0);
        final trim = shield ? k < 3 : k == 0 || k == 2;
        f.face(
          [
            at(i, ra, za, s),
            at(i + 1, ra, za, s),
            at(i + 1, rb, zb, s),
            at(i, rb, zb, s),
          ],
          trim ? coverTrim : coverMetal,
          toward: k == 0 ? o : p(0, 0, 1) + o * 0.05,
        );
      }
    }
    // The boss, or a cap; bolts round it.
    final (ri, zi) = rings.last;
    final high = shield ? 0.03 : 0.012;
    for (var i = 0; i < s; i++) {
      final a = 2 * math.pi * (i + 0.5) / s;
      final o = p(math.cos(a), math.sin(a), 0);
      f
        ..face(
          [
            at(i, ri, zi, s),
            at(i + 1, ri, zi, s),
            at(i + 1, ri * 0.7, zi + high * 0.75, s),
            at(i, ri * 0.7, zi + high * 0.75, s),
          ],
          coverTrim,
          toward: o + p(0, 0, 0.3),
        )
        ..face(
          [
            at(i, ri * 0.7, zi + high * 0.75, s),
            at(i + 1, ri * 0.7, zi + high * 0.75, s),
            p(0, 0, zi + high),
          ],
          coverTrim,
          toward: p(0, 0, 1),
        );
    }
    final bolts = shield ? 6 : 8;
    final (rb, zb) = shield ? (r * 0.95, z0 + 0.019) : (r * 0.85, z0 + 0.0175);
    for (var i = 0; i < bolts; i++) {
      final a = 2 * math.pi * (i + 0.25) / bolts;
      stud(
        p(rb * math.cos(a), rb * math.sin(a), zb),
        p(0, 0, 1),
        shield ? 0.008 : 0.014,
        shield ? 0.009 : 0.017,
      );
    }
    return zi + high;
  }

  /// The covers of the made sets: each a few rings of points, every one
  /// with its own radius and height, on the same foot as [cover].
  double madeCover(TyreState state) {
    final kind = w.cover;
    final n = kind == WheelArmour.samurai || kind == WheelArmour.mail ? 12 : 16;
    final r = w.rimRadius * (state == TyreState.rim ? 0.98 : 1.0);
    final z0 = math.max(math.max(w.zLip, w.zFace + 0.02), w.treadH - 0.01);
    // (Its radius, its height off the foot, how far round it is turned.)
    (double, double, double) c(double r, double z, [double turn = 0]) =>
        (r, z, turn);
    bool odd(int i) => i.isOdd;
    // From the edge in: the points of each ring, and what lies between it
    // and the next.
    final rings = <((double, double, double) Function(int i), Cover)>[
      ...switch (kind) {
        WheelArmour.junkyard => [
          ((i) => c(odd(i) ? 0.84 : 1.0, 0.004, odd(i) ? 0.3 : 0), coverTrim),
          ((i) => c(odd(i) ? 0.84 : 1.0, 0.012, odd(i) ? 0.3 : 0), coverMetal),
          ((i) => c(0.46, 0.014), coverTrim),
          ((i) => c(0.42, 0.024), coverMetal),
          ((i) => c(0.2, 0.026), coverTrim),
        ],
        WheelArmour.mail => [
          ((i) => c(1, 0.004), coverTrim),
          ((i) => c(1, 0.016), coverTrim),
          ((i) => c(0.88, 0.02), coverMetal),
          ((i) => c(0.55, 0.036), coverMetal),
          ((i) => c(0.26, 0.044), coverTrim),
        ],
        WheelArmour.knight => [
          ((i) => c(1, 0.004), coverTrim),
          ((i) => c(1, 0.016), coverTrim),
          ((i) => c(0.9, 0.018), coverMetal),
          ((i) => c(0.82, odd(i) ? 0.012 : 0.034), coverMetal),
          ((i) => c(0.3, odd(i) ? 0.034 : 0.044), coverTrim),
          ((i) => c(0.26, 0.052), coverTrim),
        ],
        WheelArmour.samurai => [
          ((i) => c(odd(i) ? 0.84 : 1, 0.004), coverTrim),
          ((i) => c(odd(i) ? 0.84 : 1, 0.016), coverTrim),
          ((i) => c(odd(i) ? 0.74 : 0.9, 0.02), coverMetal),
          ((i) => c(0.44, odd(i) ? 0.014 : 0.036), coverTrim),
          ((i) => c(odd(i) ? 0.3 : 0.38, 0.044), coverTrim),
        ],
        WheelArmour.dragon => [
          ((i) => c(odd(i) ? 0.8 : 1, 0.004, odd(i) ? 1.1 : 0), coverTrim),
          ((i) => c(odd(i) ? 0.8 : 1, 0.014, odd(i) ? 1.1 : 0), coverTrim),
          ((i) => c(0.72, odd(i) ? 0.012 : 0.04, odd(i) ? 1.4 : 1), coverMetal),
          ((i) => c(0.34, odd(i) ? 0.024 : 0.05, 2.2), coverTrim),
          ((i) => c(0.2, 0.056, 2.4), coverTrim),
        ],
        _ => [
          ((i) => c(1, 0.004), coverTrim),
          ((i) => c(1, 0.018), coverTrim),
          ((i) => c(0.9, 0.02), coverMetal),
          ((i) => c(odd(i) ? 0.62 : 0.88, 0.022), coverTrim),
          ((i) => c(0.34, odd(i) ? 0.034 : 0.044), coverTrim),
          ((i) => c(0.3, 0.05), coverMetal),
        ],
      },
    ];
    Vector3 point(int k, int i) {
      final (x, z, turn) = rings[k].$1(i % n);
      final a = 2 * math.pi * (i + turn) / n;
      return p(r * x * math.cos(a), r * x * math.sin(a), z0 + z);
    }

    for (var k = 0; k + 1 < rings.length; k++) {
      for (var i = 0; i < n; i++) {
        final q = [
          point(k, i),
          point(k, i + 1),
          point(k + 1, i + 1),
          point(k + 1, i),
        ];
        final m = (q[0] + q[1]) / 2.0;
        final o = Vector3(m.x, m.y, 0);
        final way = k == 0 ? o : p(0, 0, 1);
        // (Two faces: its corners are not all in one plane.)
        final split = i.isOdd
            ? const [0, 1, 3, 1, 2, 3]
            : const [0, 1, 2, 0, 2, 3];
        f
          ..face(
            [for (var j = 0; j < 3; j++) q[split[j]]],
            rings[k].$2,
            toward: way,
          )
          ..face(
            [for (var j = 3; j < 6; j++) q[split[j]]],
            rings[k].$2,
            toward: way,
          );
      }
    }
    // Its middle: a cap up to a point (the royal one's, a cut jewel).
    final k = rings.length - 1;
    final top = z0 + rings[k].$1(0).$2;
    final high = kind == WheelArmour.junkyard ? 0.01 : 0.022;
    for (var i = 0; i < n; i++) {
      f.face(
        [point(k, i), point(k, i + 1), p(0, 0, top + high)],
        rings[k].$2,
        toward: p(0, 0, 1),
      );
    }
    if (kind == WheelArmour.mail) {
      // Straps from the rim to the boss.
      for (var i = 0; i < 6; i++) {
        final a = 2 * math.pi * (i + 0.5) / 6;
        final o = p(math.cos(a), math.sin(a), 0);
        final s = p(-math.sin(a), math.cos(a), 0) * 0.014;
        final up = p(0, 0, 1);
        final line = [
          o * (r * 0.92) + up * (z0 + 0.026),
          o * (r * 0.55) + up * (z0 + 0.043),
          o * (r * 0.24) + up * (z0 + 0.052),
        ];
        for (var j = 0; j < 2; j++) {
          f.face(
            [line[j] - s, line[j] + s, line[j + 1] + s, line[j + 1] - s],
            coverTrim,
            toward: up,
          );
          for (final e in [-1.0, 1.0]) {
            f.face(
              [
                line[j] + s * e,
                line[j + 1] + s * e,
                line[j + 1] + s * e - up * 0.012,
                line[j] + s * e - up * 0.012,
              ],
              coverTrim,
              toward: s * e,
            );
          }
        }
        stud(line[0] + (line[1] - line[0]) * 0.2, up, 0.008, 0.009);
      }
    }
    if (kind == WheelArmour.junkyard) {
      for (var i = 0; i < 4; i++) {
        final a = 2 * math.pi * (i + 0.5) / 4;
        stud(
          p(r * 0.31 * math.cos(a), r * 0.31 * math.sin(a), z0 + 0.0255),
          p(0, 0, 1),
          0.012,
          0.014,
        );
      }
    }
    return top + high;
  }

  /// A long spike out of the hub, on a collar.
  void hubSpike(double from) {
    const s = 8;
    final z0 = from + 0.002;
    final tip = math.max(math.max(w.treadH, w.zLip), from) + 0.085;
    const foot = 0.05, neck = 0.032;
    final zn = z0 + 0.022;
    for (var i = 0; i < s; i++) {
      final a = 2 * math.pi * (i + 0.5) / s;
      final o = p(math.cos(a), math.sin(a), 0);
      f.face(
        [
          at(i, foot, z0, s),
          at(i + 1, foot, z0, s),
          at(i + 1, neck, zn, s),
          at(i, neck, zn, s),
        ],
        steel,
        toward: o + p(0, 0, 1),
      );
      f.face(
        [at(i, neck, zn, s), at(i + 1, neck, zn, s), p(0, 0, tip)],
        steel,
        toward: o,
      );
    }
  }

  void rim() {
    final rb = w.barrel, zl = w.zLip, zf = w.zFace, rr = w.rimRadius;
    switch (w.rim) {
      case RimStyle.steelDome:
        // Pressed steel: the dish's wall, a domed disc, the hub cap.
        band(rr, zl, rb, zf, polar, -1, 0.3);
        band(rb, zf, 0.062, zf + 0.016, polar, 0, 1);
        fan(0.062, zf + 0.016, zf + 0.022, polar, 1);
      case RimStyle.steelCap:
        // A hubcap over the whole face, domed.
        band(rr, zl, rb, zl, polar, 0, 1);
        band(rb, zl, rb - 0.004, zf, polar, -1, 0.3);
        band(rb - 0.004, zf, 0.07, zf + 0.012, polar, 0.2, 1);
        fan(0.07, zf + 0.012, zf + 0.016, polar, 1);
      case RimStyle.mesh || RimStyle.fineMesh || RimStyle.wire:
        lattice();
      case RimStyle.turbine:
        // A lip, the dish's wall, the concave face, a centre cap.
        const crown = -0.01;
        band(rr, zl, rb, zl, polar, 0, 1);
        band(rb, zl, rb - 0.003, zf, polar, -1, 0.2);
        band(rb - 0.003, zf, 0.06, zf + crown, polar, 0, 1);
        band(0.06, zf + crown, 0.045, zf + 0.012, polar, 0.5, 1);
        fan(0.045, zf + 0.012, zf + 0.016, polar, 1);
      default:
        open();
    }
  }

  /// A mesh rim: a lip, the dish's shadowed wall down to a dark back, a
  /// centre cap, and over the back a lattice of thin straight spokes,
  /// half leaning one way in the face's plane, half the other way just
  /// behind them (a basket weave: they cross, never in one plane). Each
  /// stops just short of the cap and of the dish's flat sides.
  void lattice() {
    final rb = w.barrel, zl = w.zLip, zf = w.zFace;
    final (count, lean, wide) = w.rim.lattice;
    final rc = w.rim.cap, rw = rb - 0.003, zb = zf - latticeDepth;
    band(w.rimRadius, zl, rb, zl, lip, 0, 1);
    band(rb, zl, rw, zb, deep, -1, 0.2);
    fan(rw, zb, zb, dark, 1);
    band(rc, zf + 0.004, rc, zb, side, 1, 0);
    fan(rc, zf + 0.004, zf + 0.009, polar, 1);
    // How far out a spoke's corner may reach at the angle [a]: to the
    // dish's flat side there.
    final apothem = rw * math.cos(math.pi / n);
    double reach(double a) {
      final rel = a / (2 * math.pi / n);
      final d = (rel - rel.floor() - 0.5).abs() * 2 * math.pi / n;
      return apothem / math.cos(d) - 0.0015;
    }

    Vector3 polarAt(double rad, double a, double z) =>
        p(rad * math.cos(a), rad * math.sin(a), z);
    final step = 2 * math.pi / count;
    for (final way in [1.0, -1.0]) {
      final z = way > 0 ? zf : zf - flushGap;
      for (var k = 0; k < count; k++) {
        final a0 = math.pi / 2 + k * step, a1 = a0 + way * lean * step;
        // Its middle line, and how it lies to the radius at each end
        // (the spoke is [wide] across, wider measured round the rim).
        final ri = rc + 0.0015, ro = apothem - 0.0015;
        final dx = ro * math.cos(a1 - a0) - ri, dy = ro * math.sin(a1 - a0);
        final along = math.atan2(dy, dx).abs();
        final di = wide / 2 / (ri * math.cos(along));
        final dO = wide / 2 / (ro * math.cos((a1 - a0).abs() - along));
        final rin = rc / math.cos(di) + 0.001;
        f.face(
          [
            polarAt(rin, a0 - di, z),
            polarAt(reach(a1 - dO), a1 - dO, z),
            polarAt(reach(a1 + dO), a1 + dO, z),
            polarAt(rin, a0 + di, z),
          ],
          way > 0 ? polar : side,
          toward: p(0, 0, 1),
        );
      }
    }
  }

  /// An open rim: lip, barrel, the dark back and the brake behind, a
  /// centre cap and spokes.
  void open() {
    final rb = w.barrel, zl = w.zLip, zf = w.zFace;
    final zs = w.zSpokeBack, conc = w.rim.concave;
    // The lip, the barrel's inside, its dark back; the brake: a disc (or
    // a drum's face) on the hub.
    band(w.rimRadius, zl, rb, zl, polar, 0, 1);
    band(rb, zl, rb, w.zBack, deep, -1, 0);
    fan(rb, w.zBack, w.zBack, dark, 1);
    fan(w.brakeRadius, w.zDisc, w.zDisc, iron, 1);
    // The centre cap: proud of the face, its side back to the spokes'
    // backs.
    const rc = centreCap;
    band(rc, zf + 0.004, rc, zs, side, 1, 0, sides: 8);
    for (var i = 0; i < 8; i++) {
      f.face(
        [
          p(0, 0, zf + 0.008),
          at(i, rc, zf + 0.004, 8),
          at(i + 1, rc, zf + 0.004, 8),
        ],
        polar,
        toward: p(0, 0, 1),
      );
    }
    // The spokes: from the cap to the barrel, the front deeper at the
    // hub (concave). Their ends stop just inside the barrel's flat sides.
    final (wi, wo) = w.rim.spokeWidth;
    final flat = rb * math.cos(math.pi / n) - 0.0015;
    for (final phi in w.rim.spokeAngles) {
      final dir = p(math.cos(phi), math.sin(phi), 0);
      final across = p(-math.sin(phi), math.cos(phi), 0);
      var ro = flat;
      for (var k = 0; k < 3; k++) {
        var worst = 0.0;
        for (final s in [-1.0, 1.0]) {
          final a = phi + s * math.atan2(wo / 2, ro);
          final rel = (a % (2 * math.pi)) / (2 * math.pi / n);
          final d = (rel - rel.floor() - 0.5).abs() * 2 * math.pi / n;
          final allowed = flat / math.cos(d);
          worst = math.max(worst, math.sqrt(ro * ro + wo * wo / 4) - allowed);
        }
        ro -= worst;
      }
      final ri = rc + 0.001;
      Vector3 pt(double rad, double off, double z) =>
          dir * rad + across * off + p(0, 0, z);
      final fi = zf - conc, fo = zf;
      f.face(
        [
          pt(ri, -wi / 2, fi),
          pt(ro, -wo / 2, fo),
          pt(ro, wo / 2, fo),
          pt(ri, wi / 2, fi),
        ],
        polar,
        toward: p(0, 0, 1),
      );
      for (final s in [-1.0, 1.0]) {
        f.face(
          [
            pt(ri, s * wi / 2, fi),
            pt(ro, s * wo / 2, fo),
            pt(ro, s * wo / 2, fo - WheelSpec._spokeT),
            pt(ri, s * wi / 2, fi - WheelSpec._spokeT),
          ],
          side,
          toward: across * s,
        );
      }
    }
  }
}

/// The calliper of [w] (on the brake's edge, up and behind the hub; it
/// does not turn with the wheel), round the hub; [sign] as the wheel's.
Mesh caliperMesh(WheelSpec w, double sign) {
  final f = Facets();
  final r0 = w.brakeRadius - 0.03, r1 = w.caliperOuter;
  final z0 = w.zCaliperIn, z1 = w.zCaliperOut;
  const mid = 145 * math.pi / 180, half = 0.34;
  List<Vector3> ring(double a) {
    final c = math.cos(a), s = math.sin(a);
    return [
      Vector3(r0 * c, r0 * s, sign * z0),
      Vector3(r1 * c, r1 * s, sign * z0),
      Vector3(r1 * c, r1 * s, sign * z1),
      Vector3(r0 * c, r0 * s, sign * z1),
    ];
  }

  f.loft([
    for (var k = 0; k <= 2; k++) ring(mid - half + half * k),
  ], Fitted(Atlas.caliper, density: 120));
  return f.build();
}
