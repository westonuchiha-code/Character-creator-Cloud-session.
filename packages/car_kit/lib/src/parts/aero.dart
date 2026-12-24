/// Sides and aero: side skirts, overfenders, mirrors, window visors,
/// bonnet add-ons, wings, rear window louvres, roof racks and lamps and
/// a snorkel. As the front and rear kits, every part reads only the
/// body's mounts (sills, arches, mirror points, the doors' and the
/// hatch's windows, the bonnet, the roof, the deck); one a body has no
/// room for says why ([CarOption.fit]).
library;

import '../design.dart';
import '../mounts.dart';

T _named<T extends Enum>(List<T> values, String? name) {
  for (final v in values) {
    if (v.name == name) return v;
  }
  return values.first;
}

/// The side skirts.
enum SideSkirts {
  none('None', ''),
  plain('Plain', 'A slab along the sill in the body colour'),
  aero('Aero', 'A deep skirt that kicks out, a fin before the rear wheel'),
  stepBar('Step bar', 'A steel tube on brackets with two tread pads'),
  rockSliders('Rock sliders', 'A steel rail under the sill, a tube kicked out');

  const SideSkirts(this.label, this.note);
  final String label, note;
  static const slot = 'skirts';
  static SideSkirts of(CarDesign d) => _named(values, d.parts[slot]);
}

/// The overfenders: each makes the arches wider by [widen], so wider
/// wheels and more offset fit.
enum Overfenders {
  none('None', '', 0),
  riveted('Bolt-on riveted', 'Wide box flares, their flanges riveted on', 0.05),
  bubble('Bubble flares', 'Round swollen arches', 0.035),
  offroad('Off-road flares', 'Square black plastic flares', 0.045);

  const Overfenders(this.label, this.note, this.widen);
  final String label, note;

  /// How much further out a wheel may stand (metres).
  final double widen;
  static const slot = 'overfenders';
  static Overfenders of(CarDesign d) => _named(values, d.parts[slot]);
}

/// The mirrors.
enum Mirrors {
  door('Door', 'The stock mirrors, on the doors\' front corners'),
  fender('Fender stalk', 'Chromed, on stalks on the wings: classic kei'),
  aero('Aero', 'Slim wedges on blade arms');

  const Mirrors(this.label, this.note);
  final String label, note;
  static const slot = 'mirrors';
  static Mirrors of(CarDesign d) => _named(values, d.parts[slot]);
}

/// The window visors.
enum Visors {
  none('None', ''),
  smoke('Smoke', 'Tinted clear deflectors over the door windows');

  const Visors(this.label, this.note);
  final String label, note;
  static const slot = 'visors';
  static Visors of(CarDesign d) => _named(values, d.parts[slot]);
}

/// What is on the bonnet.
enum BonnetStyle {
  stock('Stock', 'A plain bonnet'),
  scoop('Single scoop', 'One scoop in the middle, its mouth forward'),
  twinVents('Twin vents', 'Three raised louvres each side'),
  ventedRace('Vented race', 'A wide heat duct and louvres beside it'),
  pins('Bonnet pins', 'Two pins on scuff plates at the front corners');

  const BonnetStyle(this.label, this.note);
  final String label, note;
  static const slot = 'bonnet';
  static BonnetStyle of(CarDesign d) => _named(values, d.parts[slot]);
}

/// The rear wing.
enum Wing {
  none('None', ''),
  roofLip('Roof lip', 'A short lip carrying the roof line back'),
  ducktail('Ducktail', 'A lip that kicks up'),
  gtLow('Low GT wing', 'A blade on two short legs, end plates'),
  gtHigh('High GT wing', 'The blade up in clean air on tall legs'),
  swanNeck('Swan-neck', 'The legs curve over and hold the blade from above');

  const Wing(this.label, this.note);
  final String label, note;
  static const slot = 'wing';
  static Wing of(CarDesign d) => _named(values, d.parts[slot]);

  /// It is a blade on legs.
  bool get blade => this == gtLow || this == gtHigh || this == swanNeck;
}

/// The rear window's louvres.
enum Louvres {
  none('None', ''),
  slats('Slats', 'Five slats over the back glass');

  const Louvres(this.label, this.note);
  final String label, note;
  static const slot = 'louvres';
  static Louvres of(CarDesign d) => _named(values, d.parts[slot]);
}

/// What is on the roof.
enum RoofRack {
  none('None', ''),
  rack('Roof rack', 'Two cross bars on feet, side rails between them'),
  basket('Roof basket', 'A tray with a rail round it'),
  ladder(
    'Ladder rack',
    'A tall work rack over the cab: side rails on four posts, cross '
        'bars between them, a ladder lashed on',
  ),
  lightBar('Light bar', 'One long lamp over the windscreen'),
  podRack('Rally rack', 'Four round lamps on a bar over the windscreen');

  const RoofRack(this.label, this.note);
  final String label, note;
  static const slot = 'roofRack';
  static RoofRack of(CarDesign d) => _named(values, d.parts[slot]);
}

/// The snorkel.
enum Snorkel {
  none('None', ''),
  snorkel('Snorkel', 'A raised intake up the windscreen pillar');

  const Snorkel(this.label, this.note);
  final String label, note;
  static const slot = 'snorkel';
  static Snorkel of(CarDesign d) => _named(values, d.parts[slot]);
}

/// What the aero parts (wings, bonnet add-ons, aero skirts and mirrors,
/// riveted and bubble flares, louvres) are finished in.
enum AeroFinish {
  paint('Body colour', 'Painted with the body, in its finish'),
  black('Black', 'Plain black plastic'),
  carbon('Carbon', 'Bare carbon weave');

  const AeroFinish(this.label, this.note);
  final String label, note;
  static const slot = 'aeroFinish';
  static AeroFinish of(CarDesign d) => _named(values, d.parts[slot]);
}

/// A design's side and aero choices.
class AeroSpec {
  const AeroSpec({
    this.skirts = SideSkirts.none,
    this.overfenders = Overfenders.none,
    this.mirrors = Mirrors.door,
    this.visors = Visors.none,
    this.bonnet = BonnetStyle.stock,
    this.wing = Wing.none,
    this.louvres = Louvres.none,
    this.roof = RoofRack.none,
    this.snorkel = Snorkel.none,
    this.finish = AeroFinish.paint,
  });

  factory AeroSpec.of(CarDesign d) => AeroSpec(
    skirts: SideSkirts.of(d),
    overfenders: Overfenders.of(d),
    mirrors: Mirrors.of(d),
    visors: Visors.of(d),
    bonnet: BonnetStyle.of(d),
    wing: Wing.of(d),
    louvres: Louvres.of(d),
    roof: RoofRack.of(d),
    snorkel: Snorkel.of(d),
    finish: AeroFinish.of(d),
  );

  final SideSkirts skirts;
  final Overfenders overfenders;
  final Mirrors mirrors;
  final Visors visors;
  final BonnetStyle bonnet;
  final Wing wing;
  final Louvres louvres;
  final RoofRack roof;
  final Snorkel snorkel;
  final AeroFinish finish;

  /// Everything stock: only the door mirrors.
  bool get isStock =>
      skirts == SideSkirts.none &&
      overfenders == Overfenders.none &&
      mirrors == Mirrors.door &&
      visors == Visors.none &&
      bonnet == BonnetStyle.stock &&
      wing == Wing.none &&
      louvres == Louvres.none &&
      roof == RoofRack.none &&
      snorkel == Snorkel.none;
}

String _mm(double m) => '${(m * 1000).round()}';

/// The door on [side] (a body's front door where it has two a side).
DoorMount? sideDoor(CarMounts m, CarSide side) {
  DoorMount? found;
  for (final d in m.of(MountKind.door)) {
    if (d is! DoorMount || d.side != side) continue;
    if (found == null || d.tag == 'front') found = d;
  }
  return found;
}

/// The least a door window's top edge must run for a visor.
const visorEdge = 0.3;

/// Visors hang over a door window's top edge: the doors need windows
/// with a frame over them.
String? fitVisors(CarMounts m) {
  for (final side in [CarSide.right, CarSide.left]) {
    final d = sideDoor(m, side);
    if (d == null) continue;
    if (d.glass.length != 4) {
      return 'Needs door windows with a frame over them';
    }
    final edge = (d.glass[2] - d.glass[3]).length;
    if (edge < visorEdge) {
      return 'Needs a door window at least ${_mm(visorEdge)} mm long at '
          'the top (here: ${_mm(edge)} mm)';
    }
    return null;
  }
  return 'Needs doors';
}

/// Fender mirrors stand on the wings beside a bonnet.
String? fitFenderMirrors(CarMounts m) => m.has(MountKind.bonnet)
    ? null
    : 'Needs a bonnet: fender mirrors stand on the wings beside it';

/// The least bonnet a scoop, vents or a duct needs (hinge to nose).
const bonnetRoom = 0.4;

/// How long [m]'s bonnet is, hinge to nose (0: it has none).
double bonnetLength(CarMounts m) {
  final b = m.find(MountKind.bonnet);
  if (b is! PanelMount || b.hingeFrom == null) return 0;
  final hx = (b.hingeFrom!.x + b.hingeTo!.x) / 2;
  var far = 0.0;
  for (final p in b.outline) {
    final d = (p.x - hx).abs();
    if (d > far) far = d;
  }
  return far;
}

/// A scoop, vents or a duct need a bonnet long enough to stand on.
String? fitBonnetAddOn(CarMounts m) {
  final l = bonnetLength(m);
  return l + 1e-9 >= bonnetRoom
      ? null
      : 'Needs a bonnet at least ${_mm(bonnetRoom)} mm long '
            '(this one: ${_mm(l)} mm)';
}

/// The least deck a wing's legs need across the car.
const wingRoom = 0.7;

/// How wide [m]'s deck is (0: it has none).
double deckWidth(CarMounts m) {
  final d = m.find(MountKind.deck);
  if (d is! PanelMount) return 0;
  var lo = double.infinity, hi = -double.infinity;
  for (final p in d.outline) {
    if (p.z < lo) lo = p.z;
    if (p.z > hi) hi = p.z;
  }
  return hi - lo;
}

/// A wing needs a deck wide enough for its legs.
String? fitWing(CarMounts m) {
  final w = deckWidth(m);
  return w + 1e-9 >= wingRoom
      ? null
      : 'Needs a deck at least ${_mm(wingRoom)} mm wide for its legs '
            '(this one: ${_mm(w)} mm)';
}

/// Louvres lie over the back window of a lift-up hatch.
String? fitLouvres(CarMounts m) {
  final h = m.find(MountKind.hatch);
  return h is DoorMount && h.glass.length == 4
      ? null
      : 'Needs a lift-up hatch with a window in it';
}

/// The least flat roof a rack or a basket needs, front to back.
const rackRoom = 0.7;

/// How long [m]'s flat roof is (0: it has none).
double roofLength(CarMounts m) {
  final r = m.find(MountKind.roof);
  if (r is! PanelMount) return 0;
  var lo = double.infinity, hi = -double.infinity;
  for (final p in r.outline) {
    if (p.x < lo) lo = p.x;
    if (p.x > hi) hi = p.x;
  }
  return hi - lo;
}

/// A rack or a basket needs a flat roof long enough for its feet.
String? fitRack(CarMounts m) {
  final l = roofLength(m);
  return l + 1e-9 >= rackRoom
      ? null
      : 'Needs a flat roof at least ${_mm(rackRoom)} mm long '
            '(this one: ${_mm(l)} mm)';
}

/// A snorkel runs from the wing beside the bonnet up the windscreen
/// pillar: it needs a bonnet and a door window to follow.
String? fitSnorkel(CarMounts m) {
  if (!m.has(MountKind.bonnet)) {
    return 'Needs a bonnet: it starts on the wing beside it';
  }
  final d = sideDoor(m, CarSide.right) ?? sideDoor(m, CarSide.left);
  return d != null && d.glass.length == 4
      ? null
      : 'Needs a windscreen pillar beside a door window';
}
