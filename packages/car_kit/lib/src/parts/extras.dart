/// Small parts from the owner's photos of kei cars' faces: louvres on
/// the sides (over a quarter window, or as gills on the panel behind
/// the door), a tall whip aerial on the windscreen pillar and amber
/// indicators set in the front bumper's corners. With them, the parts
/// that used to need a bonnet or a hatch window go on every body
/// (extras_build.dart): fender mirrors on a cab-over's nose, a scoop on
/// its roof, vents in its nose panel, louvres over any back window.
library;

import 'dart:math' as math;

import '../design.dart';
import '../mounts.dart';
import 'aero.dart' show RoofRack;
import 'back_fit.dart' show overRoofCombo;
import 'engine.dart' show EngineSpec, Intercooler;
import 'kit.dart' show Grille;
import 'service.dart' show RoofSign;
import 'theatre.dart' show Decor, SignTopper;

T _named<T extends Enum>(List<T> values, String? name) {
  for (final v in values) {
    if (v.name == name) return v;
  }
  return values.first;
}

/// Louvres on the sides.
enum SideLouvres {
  none('None', ''),
  slats(
    'Side louvres',
    'Slats over the rear side windows; on a body without them, raked '
        'gills in the panel behind the doors',
  );

  const SideLouvres(this.label, this.note);
  final String label, note;
  static const slot = 'sideLouvres';
  static SideLouvres of(CarDesign d) => _named(values, d.parts[slot]);
}

/// The aerial.
enum Aerial {
  none('None', ''),
  whip(
    'Tall whip',
    'A long whip aerial on a sprung foot, on the windscreen pillar',
  );

  const Aerial(this.label, this.note);
  final String label, note;
  static const slot = 'aerial';
  static Aerial of(CarDesign d) => _named(values, d.parts[slot]);
}

/// Indicators in the front bumper.
enum CornerLamps {
  none('None', ''),
  amber(
    'Bumper corner indicators',
    'An amber lamp set in each corner of the front bumper',
  );

  const CornerLamps(this.label, this.note);
  final String label, note;
  static const slot = 'cornerLamps';
  static CornerLamps of(CarDesign d) => _named(values, d.parts[slot]);
}

/// What is hung under and before the front bumper (the kaido racers'
/// long chins, a time-attack car's splitter).
enum ChinSpoiler {
  none('None', ''),
  splitter(
    'Splitter on rods',
    'A flat blade under the bumper, held by two rods',
  ),
  deppa('Deppa shelf', 'A long flat chin standing far out ahead of the bumper'),
  deppaPoint('Deppa point', 'A long chin drawn out to a point, like a plough'),
  jaws('Jaw scoops', 'Two big open scoops ahead of the bumper'),
  tusks(
    'Tusk blocks',
    'Two squared blocks ahead of the bumper, a tusk on each',
  ),
  billboard(
    'Billboard nose',
    'A big upright board across the nose with the sign board\'s words',
  );

  const ChinSpoiler(this.label, this.note);
  final String label, note;
  static const slot = 'chin';
  static ChinSpoiler of(CarDesign d) => _named(values, d.parts[slot]);

  /// How far it stands out ahead of the bumper, metres (for a game's
  /// collision box).
  double get reach => switch (this) {
    none => 0,
    splitter => 0.1,
    deppa => 0.34,
    deppaPoint => 0.38,
    jaws => 0.24,
    tusks => 0.22,
    billboard => 0.16,
  };
}

/// Small wings on the front bumper's corners.
enum Canards {
  none('None', ''),
  single('Canards', 'A small wing on each front corner'),
  twin('Twin canards', 'Two small wings, one over the other, on each corner');

  const Canards(this.label, this.note);
  final String label, note;
  static const slot = 'canards';
  static Canards of(CarDesign d) => _named(values, d.parts[slot]);
}

/// An oil cooler out in the wind.
enum OilCooler {
  none('None', ''),
  front(
    'Exposed oil cooler',
    'A small cooler hung before the bumper, its two lines looping up '
        'into the nose',
  ),
  pipe(
    'Oil cooler pipe',
    'A short bright pipe sticking out of the bumper beside the plate '
        '(photo 29)',
  );

  const OilCooler(this.label, this.note);
  final String label, note;
  static const slot = 'oilCooler';
  static OilCooler of(CarDesign d) => _named(values, d.parts[slot]);
}

/// A spare wheel carried on the nose.
enum NoseSpare {
  none('None', ''),
  nose('Spare on the nose', 'A small spare wheel carried upright on the nose');

  const NoseSpare(this.label, this.note);
  final String label, note;
  static const slot = 'noseSpare';
  static NoseSpare of(CarDesign d) => _named(values, d.parts[slot]);
}

/// Flaps hung behind the wheels.
enum MudFlaps {
  none('None', ''),
  black('Mud flaps', 'A black rubber flap behind each wheel'),
  painted('Painted mud flaps', 'Long flaps in the body\'s colour');

  const MudFlaps(this.label, this.note);
  final String label, note;
  static const slot = 'mudFlaps';
  static MudFlaps of(CarDesign d) => _named(values, d.parts[slot]);
}

/// A strip along each side between the wheels.
enum SideMoulding {
  none('None', ''),
  rub('Rub strip', 'A black rubber strip along each side'),
  chrome('Chrome strip', 'A bright strip along each side');

  const SideMoulding(this.label, this.note);
  final String label, note;
  static const slot = 'sideMoulding';
  static SideMoulding of(CarDesign d) => _named(values, d.parts[slot]);
}

/// The lower sides' panels.
enum SidePanels {
  plain('Plain', ''),
  ribbed(
    'Ribbed sides',
    'Pressed ribs along the lower sides, like corrugated sheet',
  );

  const SidePanels(this.label, this.note);
  final String label, note;
  static const slot = 'sidePanels';
  static SidePanels of(CarDesign d) => _named(values, d.parts[slot]);
}

/// What stands on the roof for show.
enum RoofShow {
  none('None', ''),
  hornFins(
    'Roof horn fins',
    'Sculpted fins swept up off the roof\'s back corners, horns over '
        'the windscreen\'s',
  ),
  spikeCrown(
    'Spike crown',
    'Rows of sharp spikes and fins all over the roof, two chrome '
        'devil horns in front',
  ),
  mirrorBall('Mirror ball', 'A mirror ball on a post, in the roof\'s middle'),
  airHorns('Air horns', 'A row of five chrome trumpets across the roof'),
  hornRack(
    'Rainbow horn rack',
    'A frame of coloured trumpet horns across the roof\'s back',
  ),
  rollCage(
    'Outside roll cage',
    'Tube hoops over the roof on feet, joined along its edges, with a '
        'stay down each windscreen pillar',
  );

  const RoofShow(this.label, this.note);
  final String label, note;
  static const slot = 'roofShow';
  static RoofShow of(CarDesign d) => _named(values, d.parts[slot]);
}

/// Poles on the roof's back corners.
enum RoofPoles {
  none('None', ''),
  flags('Flags', 'Two flags on tall poles: a chequered one, a bolt'),
  whips('Whips', 'Two tall whip aerials bent back, a ball on each tip'),
  radio('Radio masts', 'Three radio masts down the roof, two with coils');

  const RoofPoles(this.label, this.note);
  final String label, note;
  static const slot = 'roofPoles';
  static RoofPoles of(CarDesign d) => _named(values, d.parts[slot]);
}

/// A load lashed on two bars across the roof.
enum RoofLoad {
  none('None', ''),
  pod('Cargo pod', 'A long white roof box'),
  luggage('Luggage', 'Two leather cases and a duffel'),
  kayak('Kayak', 'A kayak, its hull up'),
  surfboard('Surfboards', 'Two surfboards, fins up'),
  tentBox('Roof tent', 'A roof tent folded in its box, strapped shut'),
  boards('Recovery boards', 'Two ribbed traction boards, strapped flat');

  const RoofLoad(this.label, this.note);
  final String label, note;
  static const slot = 'roofLoad';
  static RoofLoad of(CarDesign d) => _named(values, d.parts[slot]);
}

/// What is over the windscreen's top.
enum SunVisor {
  none('None', ''),
  visor('Sun visor', 'A peak in the body\'s colour over the windscreen'),
  litSign(
    'Lit sign',
    'A sign box across the windscreen\'s top, its words lit at night '
        '(type them under Text)',
  );

  const SunVisor(this.label, this.note);
  final String label, note;
  static const slot = 'sunVisor';
  static SunVisor of(CarDesign d) => _named(values, d.parts[slot]);
}

/// Lights for the day, at the headlamps.
enum DayLights {
  none('None', ''),
  ledStrips('LED strips', 'A strip of white diodes under each headlamp'),
  halo('Halo rings', 'A ring of white light round each headlamp');

  const DayLights(this.label, this.note);
  final String label, note;
  static const slot = 'dayLights';
  static DayLights of(CarDesign d) => _named(values, d.parts[slot]);
}

/// What runs across the nose between the headlamps.
enum NoseStrip {
  none('None', ''),
  lightStrip('Light strip', 'A thin strip of light from lamp to lamp'),
  lampBand('Lamp band', 'A tall fluted lamp band from lamp to lamp'),
  redLamps(
    'Red front lamps',
    'Two round red lamps on the nose between the headlamps, flashing with '
        'the beacons (a fire or rescue van, photo 46)',
  );

  const NoseStrip(this.label, this.note);
  final String label, note;
  static const slot = 'noseStrip';
  static NoseStrip of(CarDesign d) => _named(values, d.parts[slot]);
}

/// What runs across the tail between the tail lamps.
enum RearBar {
  none('None', ''),
  lightBar('Light bar', 'A red bar of light from lamp to lamp'),
  louvres('Panel louvres', 'Slats in the body\'s colour between the lamps');

  const RearBar(this.label, this.note);
  final String label, note;
  static const slot = 'rearBar';
  static RearBar of(CarDesign d) => _named(values, d.parts[slot]);
}

/// Why what stands on the roof's middle ([own]: its slot, a show part
/// or a load) does not go on [d] (null: it does): something else has
/// the place.
String? roofPlaceCombo(CarDesign d, String own, {bool scoopOnRoof = false}) {
  String taken(String what) => 'The $what is in its place: take it off first';
  final rack = RoofRack.of(d);
  if (rack != RoofRack.none) return taken(rack.label.toLowerCase());
  final sign = RoofSign.of(d);
  if (sign != RoofSign.none) return taken(sign.label.toLowerCase());
  if (SignTopper.of(d) != SignTopper.none) return taken('sign board');
  if (Decor.of(d).hasGears) return taken('gear sculpture');
  if (own != RoofShow.slot && RoofShow.of(d) != RoofShow.none) {
    return taken(RoofShow.of(d).label.toLowerCase());
  }
  if (own != RoofLoad.slot && RoofLoad.of(d) != RoofLoad.none) {
    return taken(RoofLoad.of(d).label.toLowerCase());
  }
  if (scoopOnRoof) return taken('roof scoop');
  return overRoofCombo(d);
}

/// The doors of [m] that a load on the roof keeps shut ([load]: the
/// load; none: no door): doors that open up over the roof would swing
/// through it. In the car's file as `roofParts.roofLoad.keepsShut`.
List<String> roofLoadKeepsShut(RoofLoad load, CarMounts m) {
  final shut = <String>[];
  if (load == RoofLoad.none) return shut;
  // (A gull-wing hinged in over the roof, inside its door's top, swings
  // up through what is on the roof; one hinged out at its door's top,
  // at a hardtop's edge, swings out clear of it.)
  for (final d in m.all) {
    if (d is! DoorMount || d.door != DoorKind.gullwing) continue;
    final top = d.cut.map((p) => p.y).reduce(math.max);
    final edge = d.cut
        .where((p) => p.y > top - 0.05)
        .map((p) => p.z.abs())
        .reduce(math.max);
    if (d.hingeFrom.z.abs() < edge - 0.05) shut.add(d.id);
  }
  return shut;
}

/// Whether [d] carries any of them (they take damage as one part,
/// `roofGear`).
bool hasRoofGear(CarDesign d) =>
    RoofShow.of(d) != RoofShow.none ||
    RoofPoles.of(d) != RoofPoles.none ||
    RoofLoad.of(d) != RoofLoad.none ||
    SunVisor.of(d) != SunVisor.none;

/// All of them on a design.
class ExtrasSpec {
  const ExtrasSpec({
    this.sideLouvres = SideLouvres.none,
    this.aerial = Aerial.none,
    this.cornerLamps = CornerLamps.none,
    this.chin = ChinSpoiler.none,
    this.canards = Canards.none,
    this.oilCooler = OilCooler.none,
    this.noseSpare = NoseSpare.none,
    this.mudFlaps = MudFlaps.none,
    this.sideMoulding = SideMoulding.none,
    this.sidePanels = SidePanels.plain,
    this.roofShow = RoofShow.none,
    this.roofPoles = RoofPoles.none,
    this.roofLoad = RoofLoad.none,
    this.sunVisor = SunVisor.none,
    this.dayLights = DayLights.none,
    this.noseStrip = NoseStrip.none,
    this.rearBar = RearBar.none,
    this.frontCooler = false,
    this.grilleCore = false,
  });
  factory ExtrasSpec.of(CarDesign d) => ExtrasSpec(
    sideLouvres: SideLouvres.of(d),
    aerial: Aerial.of(d),
    cornerLamps: CornerLamps.of(d),
    chin: ChinSpoiler.of(d),
    canards: Canards.of(d),
    oilCooler: OilCooler.of(d),
    noseSpare: NoseSpare.of(d),
    mudFlaps: MudFlaps.of(d),
    sideMoulding: SideMoulding.of(d),
    sidePanels: SidePanels.of(d),
    roofShow: RoofShow.of(d),
    roofPoles: RoofPoles.of(d),
    roofLoad: RoofLoad.of(d),
    sunVisor: SunVisor.of(d),
    dayLights: DayLights.of(d),
    noseStrip: NoseStrip.of(d),
    rearBar: RearBar.of(d),
    frontCooler: EngineSpec.of(d).cooler == Intercooler.front,
    grilleCore: Grille.of(d) == Grille.intercooler,
  );

  /// This on a three-wheeler's cowl: what hangs on the front bumper
  /// gives way with it (layout.dart's `frontPartsGiveWay`).
  ExtrasSpec get onCowl => ExtrasSpec(
    sideLouvres: sideLouvres,
    aerial: aerial,
    cornerLamps: cornerLamps,
    mudFlaps: mudFlaps,
    sideMoulding: sideMoulding,
    sidePanels: sidePanels,
    roofShow: roofShow,
    roofPoles: roofPoles,
    roofLoad: roofLoad,
    sunVisor: sunVisor,
    dayLights: dayLights,
    noseStrip: noseStrip,
    rearBar: rearBar,
  );
  final SideLouvres sideLouvres;
  final Aerial aerial;
  final CornerLamps cornerLamps;
  final ChinSpoiler chin;
  final Canards canards;
  final OilCooler oilCooler;
  final NoseSpare noseSpare;
  final MudFlaps mudFlaps;
  final SideMoulding sideMoulding;
  final SidePanels sidePanels;
  final RoofShow roofShow;
  final RoofPoles roofPoles;
  final RoofLoad roofLoad;
  final SunVisor sunVisor;
  final DayLights dayLights;
  final NoseStrip noseStrip;
  final RearBar rearBar;

  /// A front-mount intercooler is chosen (on a body whose engine is not
  /// in front it is a show core out front, its hoses looping:
  /// nose_mods_build.dart), and whether the grille is its core.
  final bool frontCooler, grilleCore;

  /// Whether any show lamp is fitted (their lenses are on the page).
  bool get lampShow =>
      dayLights != DayLights.none ||
      noseStrip != NoseStrip.none ||
      rearBar != RearBar.none;
}

/// Whether [m] has a bonnet that a scoop, vents or fender mirrors can
/// stand on (else they go on the nose panel and the roof).
bool hasBonnetPanel(CarMounts m) {
  final b = m.find(MountKind.bonnet);
  return b is PanelMount && b.hingeFrom != null;
}

/// Whether [m]'s hatch has a window of its own (else louvres lie over
/// the cab's back window).
bool hasHatchWindow(CarMounts m) {
  final h = m.find(MountKind.hatch);
  return h is DoorMount && h.glass.length == 4;
}
