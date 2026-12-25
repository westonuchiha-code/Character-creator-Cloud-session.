/// Parts that cut into the car's shell (the owner's Japan photos: a
/// chopped-top sedan and a roadster with its top down, open to the sky
/// over the seats). Options on the nine bodies as they are, never new
/// bodies: the body is built, then cut and closed again
/// (shell_cuts_build.dart). Only looks: nothing here is game rules.
library;

import 'package:engine3d/engine3d.dart' show Vector3;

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
  ),
  popTop(
    'Pop-up top',
    'A camper\'s lid on the roof, hinged at the front: it lifts at the '
        'back on a canvas tent (opens with the doors and lids)',
  ),
  highRoof(
    'High roof',
    'A raised box roof with a peak over the windscreen and small side '
        'windows; what stands on the roof stands on top of it',
  );

  const CarTop(this.label, this.note);
  final String label, note;
  static const slot = 'top';
  static CarTop of(CarDesign d) =>
      values.firstWhere((v) => v.name == d.parts[slot], orElse: () => stock);

  /// It takes the roof away.
  bool get roofless => this == open;

  /// It adds a part on the roof (damage part [shellTopPart]).
  bool get onRoof => this == popTop || this == highRoof;
}

/// The part that opens of a pop-up top: its lid, hinged at the front.
const popTopLid = 'top.lid';

/// How far a pop-up top's back rises over the roof, open (metres; on a
/// short roof less: it opens at most about 35 degrees).
const popTopRise = 0.72;

/// How tall a high roof stands over the roof (metres); what stands on
/// the roof stands this much higher.
const highRoofRise = 0.3;

/// The damage part of a pop-up top or a high roof.
const shellTopPart = 'top';

/// Whether [d] has a part on its roof from its top ([CarTop.onRoof]).
bool hasShellTop(CarDesign d) => CarTop.of(d).onRoof;

/// Bubble windows: domed glass in the car's side windows behind the
/// doors (the owner's custom-van photos).
enum Bubbles {
  none('None', ''),
  bubble(
    'Bubble windows',
    'Domed glass bulging out of the side windows behind the doors (on a '
        'body with none there, the back window; on the Micro Van, smoked '
        'domes on its panel sides)',
  );

  const Bubbles(this.label, this.note);
  final String label, note;
  static const slot = 'bubbles';
  static Bubbles of(CarDesign d) =>
      values.firstWhere((v) => v.name == d.parts[slot], orElse: () => none);
}

/// Roof windows: a row of small glass panes along each edge of the roof.
enum RoofWindows {
  none('None', ''),
  strip(
    'Roof window strip',
    'A row of small glass panes along each edge of the roof, black '
        'rubber round each',
  );

  const RoofWindows(this.label, this.note);
  final String label, note;
  static const slot = 'roofWindows';
  static RoofWindows of(CarDesign d) =>
      values.firstWhere((v) => v.name == d.parts[slot], orElse: () => none);
}

/// Twin rear doors: the rear lid made two doors (the owner's van photo:
/// barn doors in place of a liftgate).
enum RearDoors {
  none('None', ''),
  twin(
    'Twin rear doors',
    'The rear lid as two doors hinged at its sides, opening out (barn '
        'doors); on a car with a deck lid, its two halves lift to the sides',
  );

  const RearDoors(this.label, this.note);
  final String label, note;
  static const slot = 'rearDoors';
  static RearDoors of(CarDesign d) =>
      values.firstWhere((v) => v.name == d.parts[slot], orElse: () => none);
}

/// How a body's twin rear doors open.
enum TwinStyle {
  /// Each turns out about its outer edge (a hatch, a tailgate, a side
  /// hinged back door).
  barn,

  /// Each lifts to its side about its outer edge (a deck lid).
  butterfly,
}

/// The rear lid the twin doors are made of on [body] (the part's id, as
/// the pose has it), and how they open.
(String lid, TwinStyle style) twinLidOf(String body) => switch (body) {
  'roadster' ||
  'gullwingCoupe' ||
  'retroCoupe' => ('engineCover', TwinStyle.butterfly),
  _ => ('hatch', TwinStyle.barn),
};

/// The ids of [body]'s twin rear doors: right, then left.
List<String> twinDoorIds(String body) => [
  for (final s in const ['right', 'left']) '${twinLidOf(body).$1}.twin.$s',
];

/// The bodies whose wing stands on the rear lid (a hatch's top, a boot
/// lid): with twin rear doors it would be cut in two
/// (test/shell_cuts_test.dart builds every wing to check it).
const wingOnRearLid = {'hotHatch', 'keiVan', 'tallWagon', 'retroCoupe'};

/// Which glass a body's bubble windows are.
enum BubblePlace {
  /// The fixed side windows behind the doors.
  quarter,

  /// The back window (a body with no side window behind its doors).
  back,

  /// Smoked domes on the panel sides behind the doors (a panel van).
  panel,
}

/// Where the body [body]'s bubble windows go.
BubblePlace bubblePlaceOf(String body) => switch (body) {
  'keiTruck' || 'roadster' || 'gullwingCoupe' => BubblePlace.back,
  'microVan' => BubblePlace.panel,
  _ => BubblePlace.quarter,
};

/// The damage part of the roof windows.
const roofWindowsPart = 'window.roof';

/// Whether [d] has roof windows.
bool hasRoofWindows(CarDesign d) => RoofWindows.of(d) != RoofWindows.none;

/// What a design's shell cuts are.
class ShellSpec {
  const ShellSpec({
    this.top = CarTop.stock,
    this.bubbles = Bubbles.none,
    this.roofWindows = RoofWindows.none,
    this.rearDoors = RearDoors.none,
  });
  factory ShellSpec.of(CarDesign d) => ShellSpec(
    top: CarTop.of(d),
    bubbles: Bubbles.of(d),
    roofWindows: RoofWindows.of(d),
    rearDoors: RearDoors.of(d),
  );
  final CarTop top;
  final Bubbles bubbles;
  final RoofWindows roofWindows;
  final RearDoors rearDoors;

  bool get isStock =>
      top == CarTop.stock &&
      bubbles == Bubbles.none &&
      roofWindows == RoofWindows.none &&
      rearDoors == RearDoors.none;
}

/// [m] as [s] leaves it: an open top's cabin has no roof.
CarMounts shellMounts(CarMounts m, ShellSpec s, ShellLines? lines) {
  if (s.top.roofless) {
    return CarMounts([
      for (final x in m.all) x is CabinMount ? x.roofOff() : x,
    ]);
  }
  // (A high roof: what stands on the roof stands on top of it.)
  if (s.top == CarTop.highRoof && lines != null) {
    // (Its top is flat across: the roof's middle line, raised.)
    return CarMounts([
      for (final x in m.all)
        if (x is PanelMount && x.kind == MountKind.roof)
          PanelMount(
            x.kind,
            x.side,
            outline: [
              for (final p in x.outline)
                Vector3(p.x, lines.roofY(p.x, 0) + highRoofRise, p.z),
            ],
            normal: x.normal,
            hingeFrom: x.hingeFrom,
            hingeTo: x.hingeTo,
          )
        else
          x,
    ]);
  }
  return m;
}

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
  // (The windows: with what has their place.)
  if (_windowClash(d, slot, option, top, back) case final why?) return why;
  if (top == CarTop.stock || slot == CarTop.slot) return null;
  if (top == CarTop.highRoof) {
    return _highRoofClash(slot, option, back: back, scoopOnRoof: scoopOnRoof);
  }
  final name = top == CarTop.open ? 'The open top' : 'The pop-up top';
  final noRoof = top == CarTop.open
      ? 'The open top has no roof'
      : 'The pop-up top has the roof';
  if (needs.contains(MountKind.roof)) return noRoof;
  switch (slot) {
    case Louvres.slot when top == CarTop.open && option != Louvres.none.name:
      return '$name has no back window';
    case Visors.slot when top == CarTop.open && option != Visors.none.name:
      return '$name has no window frames for them';
    case Curtains.slot when top == CarTop.open && option != Curtains.none.name:
      return '$name has nothing to hang them from';
    case Decor.slot:
      // (The ivy runs round the roof's edge, the gears stand on it.)
      return option == Decor.ivy.name || option == Decor.gears.name
          ? noRoof
          : null;
    case BedTop.slot:
      return option != BedTop.none.name && bedOnRoof ? noRoof : null;
    case BackFit.slot:
      return option == BackFit.shopBox.name
          ? top == CarTop.open
                ? 'The open top has no roof for the shop box to reach over'
                : 'The pop-up top has the roof the shop box reaches over'
          : null;
    case Wing.slot:
      return _wingClash(option, back, noRoof);
    case BonnetStyle.slot:
      return option == BonnetStyle.scoop.name && scoopOnRoof ? noRoof : null;
  }
  return null;
}

/// Why [option] of [slot] does not go with [d]'s bubble or roof windows
/// (null: it does). One way: the top refuses the windows, the windows
/// refuse louvres over a bubble back window.
String? _windowClash(
  CarDesign d,
  String slot,
  String option,
  CarTop top,
  ShellBack? back,
) {
  switch (slot) {
    case Bubbles.slot when option != Bubbles.none.name:
      return top == CarTop.open ? 'The open top has no side windows' : null;
    case RoofWindows.slot when option != RoofWindows.none.name:
      return switch (top) {
        CarTop.open => 'The open top has no roof',
        CarTop.popTop => 'The pop-up top covers the roof',
        CarTop.highRoof => 'The high roof covers the roof',
        CarTop.stock => null,
      };
    case Wing.slot
        when option != Wing.none.name &&
            RearDoors.of(d) == RearDoors.twin &&
            wingOnRearLid.contains(d.body):
      return 'It stands on the rear lid, which the twin rear doors split';
    case RearDoors.slot
        when option != RearDoors.none.name &&
            wingOnRearLid.contains(d.body) &&
            (d.parts[Wing.slot] ?? Wing.none.name) != Wing.none.name:
      return 'The wing stands on the rear lid they would split';
    case Louvres.slot when option != Louvres.none.name:
      if (Bubbles.of(d) == Bubbles.bubble &&
          bubblePlaceOf(d.body) == BubblePlace.back) {
        return 'The bubble back window is in their place';
      }
  }
  return null;
}

/// (A wing on a deck stays: on a hatch's top or a roof's back edge it
/// has the top in its place; a show wing on a truck's bed rails stays.)
String? _wingClash(String option, ShellBack? back, String why) {
  if (option == Wing.none.name || back == ShellBack.deck) return null;
  final w = Wing.values.firstWhere((v) => v.name == option);
  return back == ShellBack.cab && w.show ? null : why;
}

/// What a high roof has in its place: what runs round the roof's edge
/// or stands at its back edge. What stands on the roof goes on top.
String? _highRoofClash(
  String slot,
  String option, {
  required ShellBack? back,
  required bool scoopOnRoof,
}) {
  const why = 'The high roof is in its place';
  return switch (slot) {
    Decor.slot when option == Decor.ivy.name => why,
    BackFit.slot when option == BackFit.shopBox.name =>
      'The high roof has the room the shop box reaches over',
    Wing.slot => _wingClash(option, back, why),
    BonnetStyle.slot when option == BonnetStyle.scoop.name && scoopOnRoof =>
      why,
    _ => null,
  };
}

/// What a game needs of [s] (JSON; null: nothing cut): the top, the
/// nodes the cut added ([nodes]), the parts that open ([opens]) and what
/// it refuses.
Map<String, Object?>? shellGameData(
  ShellSpec s, {
  String body = '',
  List<String> nodes = const [],
  List<String> bubbleNodes = const [],
  List<String> doorNodes = const [],
  List<String> opens = const [],
}) {
  if (s.isStock) return null;
  if (s.top == CarTop.stock) {
    return {
      'top': s.top.name,
      'nodes': nodes,
      ..._windowData(s, body, bubbleNodes, doorNodes),
      'refuses': [
        if (s.bubbles != Bubbles.none &&
            bubblePlaceOf(body) == BubblePlace.back)
          'rear window louvres and mesh guard',
        if (s.rearDoors != RearDoors.none && wingOnRearLid.contains(body))
          'a wing (it stands on the rear lid)',
      ],
    };
  }
  const roofParts =
      'roof parts (rack, basket, ladder, signs, roof show parts, poles, '
      'roof loads, the sun visor or lit sign over the windscreen)';
  return {
    'top': s.top.name,
    'nodes': nodes,
    if (opens.isNotEmpty) 'opens': opens,
    if (s.top.onRoof) 'damagePart': shellTopPart,
    if (s.top == CarTop.highRoof) 'roofRaisedBy': highRoofRise,
    if (s.top.roofless) 'roofless': true,
    ..._windowData(s, body, bubbleNodes, doorNodes),
    // (What a game should not fit on this car: the creator refuses these
    // with this top.)
    'refuses': switch (s.top) {
      CarTop.open => const [
        roofParts,
        'bubble windows and roof windows',
        'rear window louvres and mesh guard',
        'window visors',
        'curtains',
        'ivy and gear decorations',
        'a shop box over the cab',
        'bed parts on a roof',
        'a wing on a hatch top or a roof edge',
        'a roof scoop',
      ],
      CarTop.popTop => const [
        roofParts,
        'roof windows',
        'ivy and gear decorations',
        'a shop box over the cab',
        'bed parts on a roof',
        'a wing on a hatch top or a roof edge',
        'a roof scoop',
      ],
      CarTop.highRoof => const [
        'roof windows',
        'ivy decorations',
        'a shop box over the cab',
        'a wing on a hatch top or a roof edge',
        'a roof scoop',
      ],
      CarTop.stock => const <String>[],
    },
  };
}

/// The bubble and roof windows' part of [shellGameData].
Map<String, Object?> _windowData(
  ShellSpec s,
  String body,
  List<String> nodes,
  List<String> doorNodes,
) => {
  if (s.bubbles != Bubbles.none)
    'bubbles': {
      'id': s.bubbles.name,
      'place': bubblePlaceOf(body).name,
      // (The glass made domes: a window's own node, or its own on a
      // panel van.)
      'nodes': nodes,
      'damagePart': switch (bubblePlaceOf(body)) {
        BubblePlace.quarter => 'window.quarter.<side>',
        BubblePlace.back => 'window.rear',
        BubblePlace.panel => 'wing.rear.<side>',
      },
    },
  if (s.roofWindows != RoofWindows.none)
    'roofWindows': {'id': s.roofWindows.name, 'damagePart': roofWindowsPart},
  if (s.rearDoors != RearDoors.none)
    'rearDoors': {
      'id': s.rearDoors.name,
      'style': twinLidOf(body).$2.name,
      // (Each door a part that opens; the pose's key for both.)
      'doors': twinDoorIds(body),
      'opensWith': twinLidOf(body).$1,
      'nodes': doorNodes,
      'damagePart': 'boot',
    },
};
