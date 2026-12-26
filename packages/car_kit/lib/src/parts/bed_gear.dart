/// Truck bed parts (the owner's Japan photos: a kei truck with long
/// tread-plate tool boxes along its bed's sides, a bed rack carrying a
/// roof tent and recovery boards, a hard cover over the bed with a
/// raised middle, a tall work box whose sides lift up like gull wings).
/// One at a time ([BedTop]), on every body: on an open bed they stand on
/// its sides; a car with no bed takes the same part reworked for its
/// back, on the boot or the tail's deck where it has one low behind the
/// cabin, else on the roof's back half. Only looks: nothing here is
/// game rules.
library;

import 'dart:math' as math;

import '../design.dart';
import '../mounts.dart';
import 'back_fit.dart';

/// What stands on the bed (or a car's back).
enum BedTop {
  none('None', ''),
  toolBoxes(
    'Side tool boxes',
    'Long tread-plate boxes along both sides of the bed, a lid on top of '
        'each (with no bed: along both sides of the boot, or of the '
        'roof\'s back half)',
  ),
  bedRack(
    'Bed rack',
    'A black tube frame over the bed, as high as the cab\'s roof, bars '
        'across its top (with no bed: a low rack over the boot, or the '
        'roof\'s back half)',
  ),
  hardCover(
    'Hard bed cover',
    'A hard black cover over the bed on its sides, a raised middle with '
        'a vent (with no bed: over the boot, or the roof\'s back half)',
  ),
  workBox(
    'Gull-wing work box',
    'A tall box in the body\'s colour on the bed: both its sides lift up '
        'on hinges along its top (with no bed: a smaller one on the boot, '
        'or the roof\'s back half)',
  );

  const BedTop(this.label, this.note);
  final String label, note;
  static const slot = 'bedTop';
  static BedTop of(CarDesign d) =>
      values.firstWhere((v) => v.name == d.parts[slot], orElse: () => none);

  /// It takes the whole bed: no load goes in it as well.
  bool get fillsBed => this == hardCover || this == workBox;
}

/// Where a body's bed parts stand.
enum BedPlace {
  /// On an open bed's sides.
  bed,

  /// On the boot or the tail's deck, low behind the cabin.
  deck,

  /// On the roof's back half (a hatchback, a van: their tail's top is
  /// the roof's end).
  roof,
}

/// Where the bed parts stand on a body with the mounts [m].
BedPlace bedPlaceOf(CarMounts m) {
  if (bedBack(m) != null) return BedPlace.bed;
  final deck = m.find(MountKind.deck), roof = m.find(MountKind.roof);
  if (deck is! PanelMount || roof is! PanelMount) return BedPlace.roof;
  final deckTop = deck.outline.map((p) => p.y).reduce(math.max);
  final roofTop = roof.outline.map((p) => p.y).reduce(math.max);
  // (A hatch's top just behind the roof, a van's roof end: the roof.)
  return deckTop > roofTop - 0.25 ? BedPlace.roof : BedPlace.deck;
}

/// The two sides of the work box that open, as parts ([CarPose]): each
/// lifts out about its top edge by [workBoxOpen] radians.
const workBoxRight = 'bedTop.wing.right', workBoxLeft = 'bedTop.wing.left';
const workBoxOpen = 80 * math.pi / 180;

/// Whether [d] carries a bed part (they take damage as one part,
/// `bedTop`).
bool hasBedTop(CarDesign d) => BedTop.of(d) != BedTop.none;

/// The loads in a bed that lie over its sides (a bed part on the sides
/// has no room beside them).
const _overSides = {
  BackFit.tarp,
  BackFit.canopy,
  BackFit.shopBox,
  BackFit.firewood,
  BackFit.lumber,
  BackFit.hay,
};

/// Why [t] does not go with the load [f] in a bed (null: it does): the
/// cover and the work box take the whole bed; the boxes and the rack
/// stand on its sides, where a load over them would be.
String? bedTopLoadCombo(BedTop t, BackFit f) {
  if (t == BedTop.none || f == BackFit.none) return null;
  if (t.fillsBed || _overSides.contains(f)) {
    return 'Not with ${f.label.toLowerCase()} in the bed: take '
        '${t.fillsBed ? 'it' : 'the load'} out first';
  }
  return null;
}

/// What a game needs of the bed part [t] on a body with [m] (JSON; null:
/// none): which it is, where it stands, its nodes, the parts that open
/// and the part its damage is.
Map<String, Object?>? bedTopGameData(
  BedTop t,
  CarMounts m, {
  required List<String> nodes,
  String? ridesOn,
}) {
  if (t == BedTop.none) return null;
  return {
    'id': t.name,
    'place': bedPlaceOf(m).name,
    'nodes': nodes,
    if (t == BedTop.workBox) 'opens': const [workBoxRight, workBoxLeft],
    'ridesOn': ?ridesOn,
    'damagePart': 'bedTop',
  };
}
