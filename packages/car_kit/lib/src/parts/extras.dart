/// Small parts from the owner's photos of kei cars' faces: louvres on
/// the sides (over a quarter window, or as gills on the panel behind
/// the door), a tall whip aerial on the windscreen pillar and amber
/// indicators set in the front bumper's corners. With them, the parts
/// that used to need a bonnet or a hatch window go on every body
/// (extras_build.dart): fender mirrors on a cab-over's nose, a scoop on
/// its roof, vents in its nose panel, louvres over any back window.
library;

import '../design.dart';
import '../mounts.dart';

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
