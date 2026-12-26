/// Parts that cut into the car's shell (the owner's Japan photos: a
/// chopped-top sedan and a roadster with its top down, open to the sky
/// over the seats). Options on the nine bodies as they are, never new
/// bodies: the body is built, then cut and closed again
/// (shell_cuts_build.dart). Only looks: nothing here is game rules.
library;

import 'dart:math' as math;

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
        'back on a canvas tent (opens with the doors and lids). On the '
        'Roadster, the Gullwing Coupe and the Retro Coupe it comes with a '
        'hardtop: a hard body-colour roof, the lid across all of it',
  ),
  highRoof(
    'High roof',
    'A raised box roof with a peak over the windscreen and small side '
        'windows; what stands on the roof stands on top of it. On the '
        'Roadster, the Gullwing Coupe and the Retro Coupe it comes with a '
        'hardtop: the whole roof raised, its sides and back running on '
        'from the glass',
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

/// Whether a pop-up top or a high roof on the body [body] comes with a
/// hardtop (the owner, on the sports cars: "Hardtop first"): the bodies
/// with a deck behind the cabin (the Roadster, the Gullwing Coupe, the
/// Retro Coupe), whose roof is a car's, not a van's. With either top the
/// roof is hard and body-colour all over (the Roadster's fabric top
/// goes; the Gullwing Coupe's doors give their roof glass to a fixed
/// roof and hinge at the front), and the top is built across the whole
/// roof: a pop-up lid out to its edges, a high roof that is the roof
/// itself raised, its sides leaning in with the side glass, its back
/// with the back glass.
bool hardtopOn(String body) => ShellLines.of(body)?.back == ShellBack.deck;

/// Whether [d] wears a hardtop ([hardtopOn]).
bool hasHardtop(CarDesign d) => CarTop.of(d).onRoof && hardtopOn(d.body);

/// How far in a hardtop's high roof leans at its back: by this share of
/// the back glass's own lean (1: the back glass's plane runs on up).
const hardtopBackLean = 0.6;

/// A hardtop's high roof along the car (car x): its foot's back and
/// front, and its top's back and front (the front leans out over the
/// windscreen, the back in with the back glass).
// ignore: non_constant_identifier_names
({double footBack, double footFront, double topBack, double topFront})
hardtopHighSpan(ShellLines L) {
  final footFront = L.headerX - 0.01, footBack = L.roofRearX;
  // (The back glass's lean: how far forward it comes per metre up.)
  final lean =
      (L.backX(L.roofEdgeY) - L.rearFootX) / (L.roofEdgeY - L.rearFootY);
  return (
    footBack: footBack,
    footFront: footFront,
    topBack: footBack + lean * highRoofRise * hardtopBackLean,
    topFront: footFront + highRoofPeak,
  );
}

/// How far a high roof's front leans out over the windscreen at its top
/// (metres).
const highRoofPeak = 0.06;

/// A high roof's top at [x], [z] on the body with the lines [L] (a
/// hardtop's follows the roof's crown, raised; any other is flat
/// across).
// ignore: non_constant_identifier_names
double highRoofTop(ShellLines L, double x, double z, {bool hardtop = false}) =>
    L.roofY(x, hardtop ? z : 0) + highRoofRise;

/// Bubble windows: domed glass in the car's side windows behind the
/// doors (the owner's custom-van photos).
enum Bubbles {
  none('None', ''),
  bubble(
    'Bubble windows',
    'Domed glass bulging out of the side windows behind the doors (on a '
        'body with none there, the back window; on the Micro Van, smoked '
        'domes on its panel sides)',
  ),
  porthole(
    'Porthole',
    'A round domed window in a body-colour panel where the side window '
        'behind the doors was (the back window, or the panel side, the '
        'same way as the bubble windows)',
  ),
  teardrop(
    'Teardrop',
    'A teardrop-shaped domed window, round at the back and pointed to the '
        'front, in a body-colour panel (placed as the bubble windows)',
  );

  /// A shaped window in a panel, not the whole window made a dome.
  bool get shaped => this == porthole || this == teardrop;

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
  // (Gullwing doors that have lost their roof to an open top hinge at
  // their front like any other door; under a hardtop they stay
  // gull-wings, hinged along the hard roof's edge.)
  if (lines != null &&
      (s.top.roofless || (s.top.onRoof && lines.back == ShellBack.deck))) {
    m = CarMounts([
      for (final x in m.all)
        if (x is DoorMount && x.door == DoorKind.gullwing)
          s.top.roofless ? frontHingedDoor(x, lines) : roofEdgeDoor(x, lines)
        else
          x,
    ]);
  }
  if (s.top.roofless) {
    return CarMounts([
      for (final x in m.all) x is CabinMount ? x.roofOff() : x,
    ]);
  }
  // (A high roof: what stands on the roof stands on top of it.)
  if (s.top == CarTop.highRoof && lines != null) {
    // (Its top is flat across, the roof's middle line raised; a
    // hardtop's follows the roof's crown, and what stands on it stands
    // within its top, which leans in at the front and the back.)
    final hard = lines.back == ShellBack.deck;
    final span = hardtopHighSpan(lines);
    double along(double x) => hard
        ? x.clamp(span.topBack + 0.04, span.topFront - highRoofPeak - 0.03)
        : x;
    return CarMounts([
      for (final x in m.all)
        if (x is PanelMount && x.kind == MountKind.roof)
          PanelMount(
            x.kind,
            x.side,
            outline: [
              for (final p in x.outline)
                Vector3(
                  along(p.x),
                  highRoofTop(lines, along(p.x), p.z, hardtop: hard),
                  p.z,
                ),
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

/// A gullwing door [d] hinged at its front instead, upright, as a
/// hinged door swings (an open top or a hardtop takes its roof hinge).
DoorMount frontHingedDoor(DoorMount d, ShellLines lines) {
  final k = d.cut.first.z.sign;
  final front = d.cut.map((p) => p.x).reduce(math.max);
  final low = d.cut.map((p) => p.y).reduce(math.min);
  final belt = lines.beltY(front);
  return DoorMount(
    d.kind,
    d.side,
    door: DoorKind.hinged,
    cut: d.cut,
    hingeFrom: Vector3(front, low, k * lines.w2),
    hingeTo: Vector3(front, belt, k * lines.w2),
    openAngle: frontHingedOpen,
    glass: d.glass,
    tag: d.tag,
  );
}

/// How far a gullwing door that hinges at its front swings open
/// (radians).
const frontHingedOpen = 62 * math.pi / 180;

/// Where a gull-wing door under a hardtop hinges, across the car (y up,
/// z out to the right): along the hard roof's edge, just over and out
/// from the door's top, so the whole door turns out and up clear of the
/// roof.
// ignore: non_constant_identifier_names
({double y, double z}) roofEdgeHinge(ShellLines L) =>
    (y: L.roofEdgeY + 0.003, z: L.roofEdgeZ + 0.005);

/// How far a gull-wing door hinged at the hard roof's edge lifts
/// (radians): up past level, about as high as the doors stand open on
/// their stock roof hinge.
const roofEdgeOpen = 95 * math.pi / 180;

/// A gullwing door [d] under a hardtop: still a gull-wing, hinged along
/// the hard roof's edge ([roofEdgeHinge]) and lifting [roofEdgeOpen].
DoorMount roofEdgeDoor(DoorMount d, ShellLines lines) {
  final k = d.cut.first.z.sign;
  final xs = d.cut.map((p) => p.x);
  final h = roofEdgeHinge(lines);
  return DoorMount(
    d.kind,
    d.side,
    door: DoorKind.gullwing,
    cut: d.cut,
    hingeFrom: Vector3(xs.reduce(math.max), h.y, k * h.z),
    hingeTo: Vector3(xs.reduce(math.min), h.y, k * h.z),
    openAngle: roofEdgeOpen,
    glass: d.glass,
    tag: d.tag,
  );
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
      if (Bubbles.of(d) != Bubbles.none &&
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
  List<String> bubblePanels = const [],
  List<String> doorNodes = const [],
  List<String> opens = const [],
}) {
  if (s.isStock) return null;
  if (s.top == CarTop.stock) {
    return {
      'top': s.top.name,
      'nodes': nodes,
      ..._windowData(s, body, bubbleNodes, bubblePanels, doorNodes),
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
    // (On a sports car or coupe the top comes with a hardtop: the roof
    // hard and body-colour, the top across all of it.)
    if (s.top.onRoof && hardtopOn(body)) 'hardtop': true,
    // (Gullwing doors that lost their roof hinge to an open top: at the
    // front now; under a hardtop: along the hard roof's edge.)
    if ((s.top.onRoof && hardtopOn(body)) &&
        (ShellLines.of(body)?.doors.any((d) => d.gullwing) ?? false))
      'doorsHingeAtRoofEdge': [
        for (final d in ShellLines.of(body)!.doors) ...[
          d.id,
          d.id.replaceAll('.right', '.left'),
        ],
      ],
    if (s.top.roofless &&
        (ShellLines.of(body)?.doors.any((d) => d.gullwing) ?? false))
      'doorsHingeAtFront': [
        for (final d in ShellLines.of(body)!.doors) ...[
          d.id,
          d.id.replaceAll('.right', '.left'),
        ],
      ],
    ..._windowData(s, body, bubbleNodes, bubblePanels, doorNodes),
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
  List<String> panels,
  List<String> doorNodes,
) => {
  if (s.bubbles != Bubbles.none)
    'bubbles': {
      'id': s.bubbles.name,
      'place': bubblePlaceOf(body).name,
      // (The glass made domes: a window's own node, or its own on a
      // panel van.)
      'nodes': nodes,
      // (A porthole's or teardrop's painted panel round its dome.)
      if (panels.isNotEmpty) 'panels': panels,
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
