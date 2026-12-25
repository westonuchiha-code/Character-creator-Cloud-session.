/// Parts that cut into the car's shell (the owner's Japan photos: a
/// chopped-top sedan and a roadster with its top down, open to the sky
/// over the seats). Options on the nine bodies as they are, never new
/// bodies: the body is built, then cut and closed again
/// (shell_cuts_build.dart). Only looks: nothing here is game rules.
library;

import '../bodies/shell_lines.dart';
import '../design.dart';
import '../mounts.dart';
import 'aero.dart';
import 'back_fit.dart';
import 'bed_gear.dart';
import 'interior.dart';
import 'theatre.dart';

/// The car's top.
enum CarTop {
  stock('As built', 'The body\'s own roof'),
  open(
    'Open top',
    'The roof cut away over the seats: the windscreen in its frame, '
        'everything above the doors\' tops gone, the door windows '
        'frameless (on the Roadster: its soft top folded down)',
  );

  const CarTop(this.label, this.note);
  final String label, note;
  static const slot = 'top';
  static CarTop of(CarDesign d) =>
      values.firstWhere((v) => v.name == d.parts[slot], orElse: () => stock);

  /// It takes the roof away.
  bool get roofless => this == open;
}

/// What a design's shell cuts are.
class ShellSpec {
  const ShellSpec({this.top = CarTop.stock});
  factory ShellSpec.of(CarDesign d) => ShellSpec(top: CarTop.of(d));
  final CarTop top;

  bool get isStock => top == CarTop.stock;
}

/// [m] as [s] leaves it: an open top's cabin has no roof.
CarMounts shellMounts(CarMounts m, ShellSpec s) {
  if (!s.top.roofless) return m;
  return CarMounts([for (final x in m.all) x is CabinMount ? x.roofOff() : x]);
}

/// The slots of other parts that stand where an open top has nothing,
/// and why ([shellClash]). Options that need the roof's mount are
/// refused by that alone.
const _openTopRefuses = {
  Louvres.slot: 'The open top has no back window',
  Visors.slot: 'The open top has no window frames for them',
  Curtains.slot: 'The open top has nothing to hang them from',
  Decor.slot: 'The open top has no roof',
  BedTop.slot: 'The open top has no roof',
  BackFit.slot: 'The open top has no roof',
  Wing.slot: 'The open top has no roof',
  BonnetStyle.slot: 'The open top has no roof',
};

/// Why the option [option] of the slot [slot] (which needs the mounts
/// [needs]) does not go with [d]'s shell (null: it does). One way only:
/// the shell's own choice is never refused, what clashes with it is (the
/// creator greys it out; repair takes it off). [back]: what is behind
/// the body's cabin; [bedOnRoof]: its bed parts stand on its roof.
String? shellClash(
  CarDesign d,
  String slot,
  String option,
  Set<MountKind> needs, {
  required ShellBack? back,
  required bool bedOnRoof,
  required bool scoopOnRoof,
}) {
  final top = CarTop.of(d);
  if (!top.roofless || slot == CarTop.slot) return null;
  if (needs.contains(MountKind.roof)) return 'The open top has no roof';
  final why = _openTopRefuses[slot];
  if (why == null) return null;
  switch (slot) {
    case Louvres.slot when option == Louvres.none.name:
    case Visors.slot when option == Visors.none.name:
    case Curtains.slot when option == Curtains.none.name:
      return null;
    case Decor.slot:
      // (The ivy runs round the roof's edge, the gears stand on it.)
      return option == Decor.ivy.name || option == Decor.gears.name
          ? why
          : null;
    case BedTop.slot:
      return option != BedTop.none.name && bedOnRoof ? why : null;
    case BackFit.slot:
      return option == BackFit.shopBox.name
          ? 'The open top has no roof for the shop box to reach over'
          : null;
    case Wing.slot:
      // (A wing on a deck stays: on a hatch's top or a roof's back edge
      // it has nothing under it; a show wing on a truck's bed rails
      // stays.)
      if (option == Wing.none.name || back == ShellBack.deck) return null;
      final w = Wing.values.firstWhere((v) => v.name == option);
      return back == ShellBack.cab && w.show ? null : why;
    case BonnetStyle.slot:
      return option == BonnetStyle.scoop.name && scoopOnRoof ? why : null;
  }
  return why;
}

/// What a game needs of [s] (JSON; null: nothing cut): the top, the
/// nodes the cut added ([nodes]) and what it refuses.
Map<String, Object?>? shellGameData(
  ShellSpec s, {
  List<String> nodes = const [],
}) {
  if (s.isStock) return null;
  return {
    'top': s.top.name,
    'nodes': nodes,
    if (s.top.roofless) ...{
      'roofless': true,
      // (What a game should not fit on this car: the creator refuses
      // these with the open top.)
      'refuses': const [
        'roof parts (rack, basket, ladder, signs, roof show parts, poles, '
            'roof loads)',
        'rear window louvres and mesh guard',
        'window visors',
        'curtains',
        'ivy and gear decorations',
        'a shop box over the cab',
        'bed parts on a roof',
        'a wing on a hatch top or a roof edge',
        'a roof scoop',
      ],
    },
  };
}
