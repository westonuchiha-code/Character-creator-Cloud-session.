/// What a car is made of: its slots and their options, colour channels,
/// colourways and the creator's categories; and what makes a design
/// buildable ([CarKit.validate], [CarKit.repair], [CarKit.shuffle]).
library;

import 'dart:math' as math;

import 'package:character_kit/facet.dart' show clearTint, clearTints;

import 'bodies/bodies.dart';
import 'body_mounts.dart';
import 'damage/damage.dart' show damageProblems, repairDamage;
import 'parts/armour.dart'
    show armourColourChannel, armourColourStart, armourSlots;
import 'parts/tyres.dart' show repairTyres, tyreProblems;
import 'design.dart';
import 'lights.dart';
import 'model.dart' show carStockGlass;
import 'mounts.dart';
import 'paint/finish.dart';
import 'paint/lettering.dart';
import 'paint/livery.dart';
import 'paint/patterns.dart';
import 'paint/rim_split.dart';
import 'paint/wrap.dart';
import 'paint/service_crests.dart';
import 'paint/stickers.dart';
import 'parts/aero.dart';
import 'parts/back_fit.dart';
import 'parts/bed_gear.dart';
import 'parts/engine.dart';
import 'parts/engine_picture.dart';
import 'parts/interior.dart';
import 'paint/blood.dart';
import 'parts/interior_wear.dart' show InteriorWear;
import 'parts/kit.dart';
import 'parts/extras.dart';
import 'parts/theatre.dart';
import 'parts/work_load.dart';
import 'parts/lights_build.dart';
import 'parts/service.dart';
import 'parts/shell_cuts.dart';
import 'parts/derby.dart';
import 'parts/weapons.dart';
import 'bodies/shell_lines.dart';
import 'parts/wheels.dart';

/// One choice in a slot.
class CarOption {
  const CarOption(
    this.id,
    this.label, {
    this.note = '',
    this.needs = const {},
    this.bodies = const [],
    this.fit,
    this.requires = const {},
    this.requiresAny = const {},
    this.requiresWhy = '',
    this.combo,
    this.rare = false,
  });
  final String id, label, note;

  /// Left out of a shuffle of everything (a car lifted sky high): only
  /// by shuffling its own area.
  final bool rare;

  /// Why it does not go with [d]'s other choices, where that takes more
  /// than [requires] can say (null: it does).
  final String? Function(CarDesign d)? combo;

  /// The mounts a body must publish for it to fit (a GT wing: a deck).
  final Set<MountKind> needs;

  /// Only on these bodies (empty: any that has its [needs]).
  final List<String> bodies;

  /// Why it cannot go on a body with these mounts, measured from them
  /// (null: it fits; no check: it fits wherever its [needs] are).
  final String? Function(CarMounts mounts)? fit;

  /// Choices in other slots it goes with, by slot id (a harness: the
  /// racing buckets), and what it says without them ([requiresWhy]).
  final Map<String, String> requires;

  /// The same, where any of several choices will do (an exhaust tip:
  /// any engine that burns fuel).
  final Map<String, Set<String>> requiresAny;
  final String requiresWhy;
}

/// A slot: one thing to choose.
class CarSlot {
  const CarSlot(
    this.id,
    this.label,
    this.options, {
    required this.area,
    this.keep = false,
    this.sparse = false,
  });
  final String id, label;
  final List<CarOption> options;

  /// A shuffle leaves it at its start half the time (stickers, a
  /// livery, wear: a car covered in all of them at once is rare).
  final bool sparse;

  /// The category ([CarArea.id]) the creator shows it under.
  final String area;

  /// Not changed by a shuffle of everything (the body, the drive side):
  /// only by shuffling its own area.
  final bool keep;

  /// What a design without a choice here is built with.
  String get start => options.first.id;

  bool has(String id) => options.any((o) => o.id == id);

  CarOption? option(String id) {
    for (final o in options) {
      if (o.id == id) return o;
    }
    return null;
  }

  /// The choice [d] makes here (its [start] if it makes none or one that
  /// does not exist).
  String valueIn(CarDesign d) {
    final v = d.parts[id];
    return v != null && has(v) ? v : start;
  }

  CarDesign setIn(CarDesign d, String option) => d.withPart(id, option);
}

/// A colour the owner picks (opaque ARGB).
class CarChannel {
  const CarChannel(
    this.id,
    this.label,
    this.start,
    this.swatches, {
    required this.area,
  });
  final String id, label;
  final int start;

  /// Colours to offer first (any colour is allowed).
  final List<int> swatches;
  final String area;

  int valueIn(CarDesign d) => 0xFF000000 | (d.colors[id] ?? start);
}

/// Words the owner types on the car (its plate, its race number, its
/// banner): what may be typed and how much fits.
class CarText {
  const CarText(
    this.id,
    this.label,
    this.start, {
    required this.allowed,
    required this.maxWidth,
    this.maxLength = 99,
    this.canBeEmpty = true,
    this.caps = true,
  });
  final String id, label, start;

  /// The characters it may hold (typed in capitals).
  final String allowed;

  /// How wide it may be typed in the Small font (texels), and how many
  /// characters at most.
  final int maxWidth, maxLength;
  final bool canBeEmpty;

  /// Typed in capitals (a script keeps its small letters).
  final bool caps;

  /// [text] as it can be typed here: in capitals, what is not allowed
  /// left out, cut to what fits.
  String clean(String text) {
    final b = StringBuffer();
    for (final ch in (caps ? text.toUpperCase() : text).split('')) {
      if (!allowed.contains(ch)) continue;
      if (b.length >= maxLength || typedWidth('$b$ch') > maxWidth) break;
      b.write(ch);
    }
    final out = b.toString().trim();
    return out.isEmpty && !canBeEmpty ? start : out;
  }

  String valueIn(CarDesign d) => clean(d.texts[id] ?? start);
}

/// A named set of colours by channel id, and the paint's choices (its
/// finish, two-tone and trim) by slot id.
class CarColorway {
  const CarColorway(
    this.label,
    this.colors, {
    this.parts = const {},
    this.faithful = false,
  });
  final String label;
  final Map<String, int> colors;

  /// Paint slots it sets ('paintFinish', 'twoTone', 'trimStyle').
  final Map<String, String> parts;

  /// The one colourway that copies a real car's usual look (at most one;
  /// the rest are our own pairings).
  final bool faithful;

  CarDesign applyTo(CarDesign d) => d.copyWith(
    colors: {...d.colors, ...colors},
    parts: {...d.parts, ...parts},
  );
}

/// A category of the creator, and the camera shot that shows it.
class CarArea {
  const CarArea(this.id, this.label, this.shot);
  final String id, label, shot;
}

/// The words for what a part needs when a body lacks it ("needs a boot
/// lid or hatch top").
String mountNeed(MountKind k) => switch (k) {
  MountKind.headSocket => 'headlight sockets',
  MountKind.tailSocket => 'taillight sockets',
  MountKind.grille => 'a grille opening',
  MountKind.bumperF => 'a front bumper line',
  MountKind.bumperR => 'a rear bumper line',
  MountKind.sill => 'sills',
  MountKind.arch => 'wheel arches',
  MountKind.bonnet => 'a bonnet',
  MountKind.roof => 'a roof',
  MountKind.deck => 'a boot lid or hatch top',
  MountKind.mirror => 'mirror mounts',
  MountKind.door => 'doors',
  MountKind.hatch => 'a back opening',
  MountKind.exhaust => 'an exhaust cut-out',
  MountKind.engineBay => 'an engine bay',
  MountKind.cabin => 'a cabin',
  MountKind.cargo => 'a bed or cargo floor',
  MountKind.plateF => 'a front plate',
  MountKind.plateR => 'a rear plate',
  MountKind.under => 'a floor',
};

/// The car's slots, colours and rules.
abstract final class CarKit {
  static const areas = [
    CarArea('body', 'Body', 'side'),
    CarArea('front', 'Front', 'front'),
    CarArea('rear', 'Rear', 'back'),
    CarArea('lights', 'Lights', 'front'),
    CarArea('sides', 'Sides', 'side'),
    CarArea('aero', 'Aero', 'full'),
    CarArea('roof', 'Roof and off-road', 'full'),
    CarArea('service', 'Taxi and patrol', 'full'),
    // (A show truck's and a work truck's parts:
    // an area of their own, so that shuffling the front, the sides or
    // the roof never turns a car into one.)
    CarArea('special', 'Show and work parts', 'full'),
    CarArea('armour', 'Armour', 'full'),
    CarArea('wheels', 'Wheels', 'wheel'),
    CarArea('interior', 'Interior', 'cabin'),
    CarArea('engine', 'Engine', 'engine'),
    CarArea('under', 'Underside', 'under'),
    CarArea('paint', 'Paint', 'full'),
    CarArea('livery', 'Livery and wear', 'full'),
    // (An area of their own: only a shuffle of the weapons fits one.)
    CarArea('weapons', 'Weapons', 'full'),
    CarArea('derby', 'Derby', 'full'),
  ];

  static final List<CarSlot> slots = [
    CarSlot(
      'body',
      'Body',
      [for (final b in carBodies) CarOption(b.id, b.label, note: b.note)],
      area: 'body',
      keep: true,
    ),
    CarSlot(
      'drive',
      'Drive side',
      [
        CarOption(Drive.rhd.name, Drive.rhd.label),
        CarOption(Drive.lhd.name, Drive.lhd.label),
      ],
      area: 'body',
      keep: true,
    ),
    // (The engine first: other parts go with it. A shuffle picks it
    // before them.)
    ...engineSlots,
    bayViewSlot,
    ...kitSlots,
    ...lightSlots,
    ...aeroSlots,
    ...serviceSlots,
    ...wheelSlots,
    ...interiorSlots,
    ...backSlots,
    ...paintSlots,
    ...liverySlots,
    // (After the rest: a shuffle picks the others as it did before
    // these were added.)
    cabGuardSlot,
    ...theatreSlots,
    ...extraSlots,
    bedTopSlot,
    ...shellSlots,
    mudSlot,
    splashSlot,
    snowSlot,
    bloodSlot,
    bulletSlot,
    ...insideSlots,
    ...weaponSlots,
    ...armourSlots,
    ...derbySlots,
  ];

  /// What cuts into the shell (parts/shell_cuts.dart): on every body,
  /// kept by a shuffle of everything.
  static final List<CarSlot> shellSlots = [
    CarSlot(
      CarTop.slot,
      'Top',
      [for (final v in CarTop.values) CarOption(v.name, v.label, note: v.note)],
      area: 'body',
      keep: true,
      sparse: true,
    ),
    CarSlot(
      Bubbles.slot,
      'Bubble windows',
      [
        for (final v in Bubbles.values)
          CarOption(v.name, v.label, note: v.note),
      ],
      area: 'body',
      keep: true,
      sparse: true,
    ),
    CarSlot(
      RearDoors.slot,
      'Rear doors',
      [
        for (final v in RearDoors.values)
          CarOption(v.name, v.label, note: v.note),
      ],
      area: 'body',
      keep: true,
      sparse: true,
    ),
    CarSlot(
      RoofWindows.slot,
      'Roof windows',
      [
        for (final v in RoofWindows.values)
          CarOption(v.name, v.label, note: v.note),
      ],
      area: 'body',
      keep: true,
      sparse: true,
    ),
  ];

  /// The slot each option is in.
  static final Map<CarOption, String> _slotOf = Map.identity()
    ..addAll({
      for (final s in slots)
        for (final o in s.options) o: s.id,
    });

  static CarOption _kit(
    Enum e,
    String label,
    String note, {
    Set<MountKind> needs = const {},
    String? Function(CarMounts)? fit,
    Map<String, String> requires = const {},
    Map<String, Set<String>> requiresAny = const {},
    String requiresWhy = '',
    String? Function(CarDesign)? combo,
  }) => CarOption(
    e.name,
    label,
    note: note,
    needs: needs,
    fit: fit,
    combo: combo,
    requires: requires,
    requiresAny: requiresAny,
    requiresWhy: requiresWhy,
  );

  /// The engine bay's and the underside's slots (parts/engine.dart). As
  /// the kits: each part reads only the body's mounts (the engine bay's
  /// box, the floor, the arches); what a body has no room for says why.
  /// An intercooler goes with a turbo engine, a pod filter and an
  /// exhaust tip with an engine that burns fuel ([comboProblem]).
  static final List<CarSlot> engineSlots = [
    CarSlot(Engine.slot, 'Engine', [
      for (final v in Engine.values)
        _kit(
          v,
          v.label,
          v.note,
          needs: const {MountKind.engineBay},
          fit: v == Engine.fourSwap ? fitFourSwap : null,
        ),
    ], area: 'engine'),
    CarSlot(Intake.slot, 'Intake', [
      for (final v in Intake.values)
        _kit(
          v,
          v.label,
          v.note,
          requiresAny: v == Intake.pod
              ? {Engine.slot: Engine.burning}
              : const {},
          requiresWhy: 'An electric motor breathes no air',
        ),
    ], area: 'engine'),
    CarSlot(Intercooler.slot, 'Intercooler', [
      for (final v in Intercooler.values)
        _kit(
          v,
          v.label,
          v.note,
          needs: v == Intercooler.front ? const {MountKind.grille} : const {},
          requiresAny: v == Intercooler.none
              ? const {}
              : {Engine.slot: Engine.turbos},
          requiresWhy: 'Needs a turbo engine',
        ),
    ], area: 'engine'),
    CarSlot(StrutBrace.slot, 'Strut brace', [
      for (final v in StrutBrace.values)
        _kit(v, v.label, v.note, fit: v == StrutBrace.bar ? fitFrontBay : null),
    ], area: 'engine'),
    CarSlot(CarBattery.slot, 'Battery', [
      for (final v in CarBattery.values) _kit(v, v.label, v.note),
    ], area: 'engine'),
    CarSlot(Radiator.slot, 'Radiator', [
      for (final v in Radiator.values)
        _kit(v, v.label, v.note, fit: v == Radiator.race ? fitFrontBay : null),
    ], area: 'engine'),
    CarSlot(SkidPlates.slot, 'Skid plates', [
      for (final v in SkidPlates.values)
        _kit(
          v,
          v.label,
          v.note,
          needs: v == SkidPlates.none ? const {} : const {MountKind.under},
        ),
    ], area: 'under'),
    CarSlot(SpareWheel.slot, 'Spare wheel', [
      for (final v in SpareWheel.values)
        _kit(
          v,
          v.label,
          v.note,
          needs: v == SpareWheel.none ? const {} : const {MountKind.under},
          fit: v == SpareWheel.under ? fitSpare : null,
        ),
    ], area: 'under'),
  ];

  /// What the open engine bay shows: a drawn picture (2D, the start) or
  /// the modelled engine (3D). Kept by a shuffle of everything.
  static final CarSlot bayViewSlot = CarSlot(
    BayView.slot,
    'Engine bay',
    [
      for (final v in BayView.values)
        _kit(v, v.label, v.note, needs: const {MountKind.engineBay}),
    ],
    area: 'engine',
    keep: true,
  );

  /// [d]'s engine bay and underside choices.
  static EngineSpec engineOf(CarDesign d) => EngineSpec.of(d);

  /// The front and rear kits' slots (parts/kit.dart). Each part reads
  /// only the body's mounts; what a body has no room for says why.
  static final List<CarSlot> kitSlots = [
    CarSlot(FrontBumper.slot, 'Front bumper', [
      for (final b in FrontBumper.values)
        _kit(b, b.label, b.note, needs: const {MountKind.bumperF}),
    ], area: 'front'),
    CarSlot(Grille.slot, 'Grille', [
      for (final g in Grille.values)
        _kit(
          g,
          g.label,
          g.note,
          needs: const {MountKind.grille},
          // (The core that shows is the front-mount intercooler's.)
          requires: g == Grille.intercooler
              ? {Intercooler.slot: Intercooler.front.name}
              : const {},
          requiresWhy: 'Needs the front-mount intercooler',
        ),
    ], area: 'front'),
    CarSlot(TowHook.slot, 'Tow hook', [
      for (final h in TowHook.values)
        _kit(
          h,
          h.label,
          h.note,
          needs: h == TowHook.none ? const {} : const {MountKind.bumperF},
        ),
    ], area: 'front'),
    CarSlot(Headlights.slot, 'Headlights', [
      for (final h in Headlights.values)
        _kit(h, h.label, h.note, needs: const {MountKind.headSocket}),
    ], area: 'lights'),
    CarSlot(LightCovers.slot, 'Light covers', [
      for (final c in LightCovers.values)
        _kit(
          c,
          c.label,
          c.note,
          needs: c == LightCovers.none
              ? const {}
              : const {MountKind.headSocket},
        ),
    ], area: 'lights'),
    CarSlot(FogLamps.slot, 'Fog lamps', [
      for (final f in FogLamps.values)
        _kit(
          f,
          f.label,
          f.note,
          needs: f == FogLamps.none ? const {} : const {MountKind.bumperF},
          fit: f == FogLamps.rallyPods ? fitPods : null,
        ),
    ], area: 'lights'),
    CarSlot(Taillights.slot, 'Taillights', [
      for (final t in Taillights.values)
        _kit(t, t.label, t.note, needs: const {MountKind.tailSocket}),
    ], area: 'lights'),
    CarSlot(RearBumper.slot, 'Rear bumper', [
      for (final b in RearBumper.values)
        _kit(
          b,
          b.label,
          b.note,
          needs: const {MountKind.bumperR},
          // (The hitch's receiver is where a centre exhaust's middle tip
          // comes out.)
          combo: switch (b) {
            RearBumper.towHitch =>
              (d) => Exhaust.of(d) == Exhaust.centre
                  ? 'The centre exhaust comes out where its receiver '
                        'goes: take another exhaust first'
                  : null,
            RearBumper.longTail => longTailCombo,
            _ => null,
          },
        ),
    ], area: 'rear'),
    CarSlot(Exhaust.slot, 'Exhaust', [
      for (final e in Exhaust.values)
        _kit(
          e,
          e.label,
          e.note,
          needs: {
            MountKind.exhaust,
            if (e.atSill) MountKind.sill,
            if (e.atCorner) MountKind.arch,
          },
          // (Side pipes hang where a step bar or a rock slider runs.)
          combo: e == Exhaust.centre
              ? (d) => RearBumper.of(d) == RearBumper.towHitch
                    ? 'Its middle tip comes out where the tow hitch\'s '
                          'receiver is: take the hitch off first'
                    : null
              : e != Exhaust.sidePipes
              ? null
              : (d) => switch (SideSkirts.of(d)) {
                  SideSkirts.stepBar || SideSkirts.rockSliders =>
                    'Side pipes hang along the sills, where the '
                        '${SideSkirts.of(d).label.toLowerCase()} run: take those '
                        'off first',
                  _ => null,
                },
          requiresAny: e == Exhaust.stock
              ? const {}
              : {Engine.slot: Engine.burning},
          requiresWhy: 'An electric motor has no exhaust',
        ),
    ], area: 'rear'),
  ];

  /// The glow's slots (lights.dart, parts/lights_build.dart): the
  /// underglow's tubes run under the sills (and across the ends for a
  /// full set), the under-dash glow under the dash. Their colour is the
  /// 'glow' channel; whether they are on is the lights' (a view state).
  static final List<CarSlot> lightSlots = [
    CarSlot(Underglow.slot, 'Underglow', [
      for (final u in Underglow.values)
        _kit(
          u,
          u.label,
          u.note,
          needs: u == Underglow.none ? const {} : const {MountKind.sill},
          fit: switch (u) {
            Underglow.none => null,
            Underglow.sides => fitSideGlow,
            Underglow.full => fitFullGlow,
          },
        ),
    ], area: 'lights'),
    CarSlot(DashGlow.slot, 'Under-dash glow', [
      for (final g in DashGlow.values)
        _kit(
          g,
          g.label,
          g.note,
          needs: g == DashGlow.none ? const {} : const {MountKind.cabin},
          fit: g == DashGlow.none ? null : fitDashGlow,
        ),
    ], area: 'lights'),
  ];

  /// The sides' and aero parts' slots (parts/aero.dart). As the kits:
  /// each part reads only the body's mounts; what a body has no room for
  /// says why. Overfenders make the arches wider for the wheels
  /// ([wheelFit]).
  static final List<CarSlot> aeroSlots = [
    CarSlot(SideSkirts.slot, 'Side skirts', [
      for (final s in SideSkirts.values)
        _kit(
          s,
          s.label,
          s.note,
          needs: s == SideSkirts.none ? const {} : const {MountKind.sill},
        ),
    ], area: 'sides'),
    CarSlot(Overfenders.slot, 'Overfenders', [
      for (final o in Overfenders.values)
        _kit(
          o,
          o.label,
          o.note,
          needs: o == Overfenders.none ? const {} : const {MountKind.arch},
        ),
    ], area: 'sides'),
    CarSlot(Mirrors.slot, 'Mirrors', [
      for (final v in Mirrors.values)
        _kit(
          v,
          v.label,
          v.note,
          // (Fender mirrors with no bonnet: on stalks on the nose's
          // corners, parts/extras_build.dart.)
          needs: const {MountKind.mirror},
        ),
    ], area: 'sides'),
    CarSlot(Visors.slot, 'Window visors', [
      for (final v in Visors.values)
        _kit(v, v.label, v.note, fit: v == Visors.none ? null : fitVisors),
    ], area: 'sides'),
    CarSlot(BonnetStyle.slot, 'Bonnet', [
      for (final b in BonnetStyle.values)
        _kit(
          b,
          b.label,
          b.note,
          // (A scoop and vents go on every body: sized to a short
          // bonnet; with none, the scoop on the roof's front and the
          // vents in the nose panel, parts/extras_build.dart. Pins hold
          // a bonnet down.)
          needs: b == BonnetStyle.pins ? const {MountKind.bonnet} : const {},
          combo: b != BonnetStyle.scoop
              ? null
              : (d) =>
                    !hasBonnetPanel(mountsOf(bodyOf(d))) &&
                        (SignTopper.of(d) != SignTopper.none ||
                            RoofRack.of(d) != RoofRack.none)
                    ? 'With no bonnet the scoop stands on the roof\'s '
                          'front: take the roof\'s rack or sign off first'
                    : null,
        ),
    ], area: 'aero'),
    CarSlot(Wing.slot, 'Wing', [
      for (final w in Wing.values)
        _kit(
          w,
          w.label,
          w.note,
          // (A show wing stands on any tail: a deck, or a bed's rails.)
          needs: w == Wing.none || w.show ? const {} : const {MountKind.deck},
          fit: w.blade ? fitWing : null,
          combo: w == Wing.none
              ? null
              : (d) => _wingUnderBedTop(w, d) ?? _boxBackOnTail(d),
        ),
    ], area: 'aero'),
    CarSlot(Louvres.slot, 'Rear window louvres', [
      for (final l in Louvres.values)
        _kit(
          l,
          l.label,
          l.note,
          // (Over the hatch's window, or the cab's back window where
          // the hatch has none, parts/extras_build.dart.)
        ),
    ], area: 'aero'),
    CarSlot(AeroFinish.slot, 'Aero finish', [
      for (final f in AeroFinish.values) _kit(f, f.label, f.note),
    ], area: 'aero'),
    CarSlot(RoofRack.slot, 'Roof', [
      for (final r in RoofRack.values)
        _kit(
          r,
          r.label,
          r.note,
          needs: r == RoofRack.none ? const {} : const {MountKind.roof},
          // (A shop box reaches over the cab: the roof is its; bed parts
          // on a car's roof have its back half.)
          combo: r == RoofRack.none
              ? null
              : (d) => overRoofCombo(d) ?? _bedOnRoof(d),
        ),
    ], area: 'roof'),
    CarSlot(Snorkel.slot, 'Snorkel', [
      for (final s in Snorkel.values)
        _kit(s, s.label, s.note, fit: s == Snorkel.none ? null : fitSnorkel),
    ], area: 'roof'),
  ];

  /// [d]'s side and aero choices.
  static AeroSpec aeroOf(CarDesign d) => AeroSpec.of(d);

  /// The interior's slots (parts/interior.dart). As the kits: each part
  /// reads only the body's cabin mount; what a cabin has no room for
  /// says why. A harness goes with the racing buckets ([comboProblem]).
  static final List<CarSlot> interiorSlots = [
    CarSlot(Seats.slot, 'Seats', [
      for (final v in Seats.values)
        _kit(
          v,
          v.label,
          v.note,
          needs: const {MountKind.cabin},
          fit: switch (v) {
            Seats.bench => fitBench,
            Seats.splitBench => fitSplitBench,
            Seats.captain => fitCaptain,
            _ => null,
          },
        ),
    ], area: 'interior'),
    CarSlot(SeatCover.slot, 'Seat cover', [
      for (final v in SeatCover.values) _kit(v, v.label, v.note),
    ], area: 'interior'),
    CarSlot(SeatSides.slot, 'Seat sides', [
      for (final v in SeatSides.values) _kit(v, v.label, v.note),
    ], area: 'interior'),
    CarSlot(SteeringWheel.slot, 'Steering wheel', [
      for (final v in SteeringWheel.values) _kit(v, v.label, v.note),
    ], area: 'interior'),
    CarSlot(Shifter.slot, 'Gear lever', [
      for (final v in Shifter.values)
        _kit(
          v,
          v.label,
          v.note,
          fit: v == Shifter.column ? null : fitFloorLever,
        ),
    ], area: 'interior'),
    CarSlot(ShiftKnob.slot, 'Gear knob', [
      for (final v in ShiftKnob.values) _kit(v, v.label, v.note),
    ], area: 'interior'),
    CarSlot(Dash.slot, 'Dash', [
      for (final v in Dash.values) _kit(v, v.label, v.note),
    ], area: 'interior'),
    // (An ornament and curtains: every body has a dash, a mirror's
    // place and glass behind the seats, so every body takes them.)
    CarSlot(DashOrnament.slot, 'Dash ornament', [
      for (final v in DashOrnament.values) _kit(v, v.label, v.note),
    ], area: 'interior'),
    CarSlot(Curtains.slot, 'Curtains', [
      for (final v in Curtains.values) _kit(v, v.label, v.note),
    ], area: 'interior'),
    CarSlot(Mats.slot, 'Mats', [
      for (final v in Mats.values) _kit(v, v.label, v.note),
    ], area: 'interior'),
    CarSlot(RollCage.slot, 'Roll cage', [
      for (final v in RollCage.values)
        _kit(
          v,
          v.label,
          v.note,
          fit: switch (v) {
            RollCage.none => null,
            RollCage.half => fitCage,
            RollCage.full => fitFullCage,
          },
        ),
    ], area: 'interior'),
    CarSlot(Harness.slot, 'Harness', [
      for (final v in Harness.values)
        v == Harness.none
            ? _kit(v, v.label, v.note)
            : CarOption(
                v.name,
                v.label,
                note: v.note,
                requires: {Seats.slot: Seats.racing.name},
                requiresWhy: 'Needs racing buckets',
              ),
    ], area: 'interior'),
    CarSlot(RearCabin.slot, 'Rear', [
      for (final v in RearCabin.values)
        _kit(v, v.label, v.note, fit: v == RearCabin.seat ? null : fitRearRow),
    ], area: 'interior'),
    // (The inside's condition, like new to wrecked: parts/interior_wear.dart.
    // A shuffle leaves it like new half the time.)
    CarSlot(
      InteriorWear.slot,
      'Condition',
      [for (final v in InteriorWear.values) _kit(v, v.label, v.note)],
      area: 'interior',
      sparse: true,
    ),
  ];

  /// Mud on the outside (paint/layers.dart). A shuffle leaves it off.
  static final mudSlot = CarSlot(
    mudLayer.id,
    mudLayer.label,
    [
      const CarOption('none', 'None', note: 'Clean'),
      for (final l in mudLayer.levels) CarOption(l.id, l.label, note: l.note),
    ],
    area: 'livery',
    keep: true,
  );

  /// Paint thrown over the car (paint/layers.dart). A shuffle leaves it
  /// off.
  static final splashSlot = CarSlot(
    splashLayer.id,
    splashLayer.label,
    [
      const CarOption('none', 'None', note: 'Clean'),
      for (final l in splashLayer.levels)
        CarOption(l.id, l.label, note: l.note),
    ],
    area: 'livery',
    keep: true,
  );

  /// Frost, ice and snow (paint/layers.dart). A shuffle leaves it off.
  static final snowSlot = CarSlot(
    snowLayer.id,
    snowLayer.label,
    [
      const CarOption('none', 'None', note: 'Clean'),
      for (final l in snowLayer.levels) CarOption(l.id, l.label, note: l.note),
    ],
    area: 'livery',
    keep: true,
  );

  /// Blood and mud inside (paint/inside.dart), whatever the outside is
  /// like. A shuffle leaves them off.
  static final insideSlots = [
    for (final layer in [bloodInsideLayer, mudInsideLayer])
      CarSlot(
        layer.id,
        layer.label,
        [
          const CarOption('none', 'None', note: 'Clean'),
          for (final l in layer.levels) CarOption(l.id, l.label, note: l.note),
        ],
        area: 'livery',
        keep: true,
      ),
  ];

  /// Derby parts (parts/derby.dart): on every body, kept by a shuffle of
  /// everything.
  static final derbySlots = [
    CarSlot(
      BonnetStacks.slot,
      'Bonnet stacks',
      [
        for (final v in BonnetStacks.values)
          CarOption(
            v.name,
            v.label,
            note: v.note,
            combo: v == BonnetStacks.none ? null : stacksCombo,
          ),
      ],
      area: 'derby',
      keep: true,
    ),
    CarSlot(
      NumberBoard.slot,
      'Roof number board',
      [
        for (final v in NumberBoard.values)
          CarOption(
            v.name,
            v.label,
            note: v.note,
            combo: v == NumberBoard.none
                ? null
                : (d) =>
                      numberBoardCombo(d, scoopOnRoof: _scoopOnRoof(d)) ??
                      _bedOnRoof(d),
          ),
      ],
      area: 'derby',
      keep: true,
    ),
    CarSlot(
      BonnetChains.slot,
      'Bonnet chains',
      [
        for (final v in BonnetChains.values)
          CarOption(v.name, v.label, note: v.note),
      ],
      area: 'derby',
      keep: true,
    ),
  ];

  /// Weapons (parts/weapons.dart): on every body, kept by a shuffle of
  /// everything.
  static final weaponSlots = [
    CarSlot(
      RoofWeapon.slot,
      'Roof weapon',
      [
        for (final v in RoofWeapon.values)
          CarOption(v.name, v.label, note: v.note),
      ],
      area: 'weapons',
      keep: true,
    ),
    CarSlot(
      BonnetWeapon.slot,
      'Bonnet weapon',
      [
        for (final v in BonnetWeapon.values)
          CarOption(v.name, v.label, note: v.note),
      ],
      area: 'weapons',
      keep: true,
    ),
    CarSlot(
      SideWeapon.slot,
      'Side weapons',
      [
        for (final v in SideWeapon.values)
          CarOption(v.name, v.label, note: v.note),
      ],
      area: 'weapons',
      keep: true,
    ),
    CarSlot(
      WeaponFinish.slot,
      'Weapon finish',
      [
        for (final v in WeaponFinish.values)
          CarOption(v.name, v.label, note: v.note),
      ],
      area: 'weapons',
      keep: true,
    ),
  ];

  /// Bullet holes (paint/layers.dart). A shuffle leaves them off.
  static final bulletSlot = CarSlot(
    bulletLayer.id,
    bulletLayer.label,
    [
      const CarOption('none', 'None', note: 'Clean'),
      for (final l in bulletLayer.levels)
        CarOption(l.id, l.label, note: l.note),
    ],
    area: 'livery',
    keep: true,
  );

  /// Blood on the outside (paint/blood.dart): none, light, medium or
  /// heavy at the front, or on every side; on every body. A shuffle leaves it off.
  static const bloodSlot = CarSlot(
    BloodLevel.slot,
    'Blood',
    [
      CarOption('none', 'None', note: 'Clean'),
      CarOption(
        'light',
        'Light',
        note: 'A few drops and a splat or two on the nose and the bonnet',
      ),
      CarOption(
        'medium',
        'Medium',
        note: 'Splats and runs over the front, the windscreen smeared',
      ),
      CarOption(
        'heavy',
        'Heavy',
        note: 'The front drenched, runs down every panel, the sills sprayed',
      ),
      CarOption(
        'allOver',
        'All over',
        note:
            'Splats and runs on every side, the roof, the back and '
            'underneath too',
      ),
      CarOption(
        'drenched',
        'Drenched all over',
        note: 'Every part covered, front to back, roof and underside',
      ),
    ],
    area: 'livery',
    keep: true,
  );

  /// [d]'s interior choices.
  static InteriorSpec interiorOf(CarDesign d) => InteriorSpec.of(d);

  /// What fills the back (parts/back_fit.dart): behind the front seats
  /// where there are none behind them, or in a truck's bed. Each fill
  /// reads only the body's mounts; one a body has no room for says why,
  /// and one that does not go with the rest of the interior (the rear
  /// seat in, a roll cage) says that.
  static final List<CarSlot> backSlots = [
    CarSlot(BackFit.slot, 'Back', [
      for (final v in BackFit.values)
        CarOption(
          v.name,
          v.label,
          note: v.note,
          fit: v == BackFit.none ? null : (m) => fitBack(v, m),
          combo: v == BackFit.none
              ? null
              : (d) {
                  final m = mountsOf(bodyOf(d));
                  final rack = RoofRack.of(d), sign = RoofSign.of(d);
                  final onRoof = rack != RoofRack.none
                      ? rack.label.toLowerCase()
                      : (sign != RoofSign.none
                            ? sign.label.toLowerCase()
                            : null);
                  final bed = BedTop.of(d);
                  return underRoofCombo(v, onRoof) ??
                      // (A box back stands on the tail a wing would.)
                      (v == BackFit.shopBox &&
                              bedBack(m) == null &&
                              Wing.of(d) != Wing.none
                          ? 'The wing is on the tail: take it off first'
                          : null) ??
                      (bedPlaceOf(m) == BedPlace.bed &&
                              bedTopLoadCombo(bed, v) != null
                          ? 'The ${bed.label.toLowerCase()} is on the bed: '
                                'take it off first'
                          : null) ??
                      backCombo(
                        v,
                        d,
                        m,
                        hasRearRow: rearRow(m.cabin).isNotEmpty,
                      );
                },
        ),
    ], area: 'interior'),
  ];

  /// Why [o] does not go with [d]'s other choices (null: it does): the
  /// creator greys such an option out with this reason.
  static String? comboProblem(CarDesign d, CarOption o) {
    for (final e in o.requires.entries) {
      final s = slot(e.key);
      if (s != null && s.valueIn(d) != e.value) return o.requiresWhy;
    }
    for (final e in o.requiresAny.entries) {
      final s = slot(e.key);
      if (s != null && !e.value.contains(s.valueIn(d))) return o.requiresWhy;
    }
    // (What has no place with the shell's cuts: an open top's missing
    // roof.)
    // (A part that cuts the shell asks too: twin rear doors and a wing.)
    final shellSlot = _slotOf[o];
    if (CarTop.of(d) != CarTop.stock ||
        Bubbles.of(d) != Bubbles.none ||
        RearDoors.of(d) != RearDoors.none ||
        shellSlot == RearDoors.slot) {
      final slotId = shellSlot;
      if (slotId != null) {
        final body = bodyOf(d);
        if (shellClash(
              d,
              slotId,
              o.id,
              o.needs,
              back: ShellLines.of(body.id)?.back,
              bedOnRoof: bedPlaceOf(mountsOf(body)) == BedPlace.roof,
              scoopOnRoof: _scoopOnRoof(d),
            )
            case final why?) {
          return why;
        }
      }
    }
    return o.combo?.call(d);
  }

  /// The paint's slots (paint/finish.dart); its colours are [channels].
  static final List<CarSlot> paintSlots = [
    CarSlot(PaintFinish.slot, 'Finish', [
      for (final f in PaintFinish.values)
        CarOption(f.name, f.label, note: f.note),
    ], area: 'paint'),
    CarSlot(TwoTone.slot, 'Two-tone', [
      for (final t in TwoTone.values) CarOption(t.name, t.label, note: t.note),
    ], area: 'paint'),
    // (The second colour's own finish: a carbon roof, a satin bonnet.)
    CarSlot(
      SecondFinish.slot,
      'Second paint finish',
      [
        for (final f in SecondFinish.values)
          CarOption(f.name, f.label, note: f.note),
      ],
      area: 'paint',
      sparse: true,
    ),
    CarSlot(TrimStyle.slot, 'Trim', [
      for (final t in TrimStyle.values)
        CarOption(t.name, t.label, note: t.note),
    ], area: 'paint'),
    // (Custom paintwork under the livery, in 'pattern1' and 'pattern2':
    // paint/patterns.dart. A shuffle leaves it plain half the time.)
    CarSlot(
      BodyPattern.slot,
      'Pattern',
      [
        for (final p in BodyPattern.values)
          CarOption(p.name, p.label, note: p.note),
      ],
      area: 'paint',
      sparse: true,
    ),
    windowTintSlot,
  ];

  /// The window tint's slot: the stock glass, or any of the suite's
  /// see-through tints (character_kit's `clearTints`, by their ids). It
  /// colours all the car's window glass; lamp lenses keep their own.
  static const windowTint = 'windowTint';
  static final CarSlot windowTintSlot = CarSlot(
    windowTint,
    'Window tint',
    [
      const CarOption('stock', 'Stock', note: 'Plain glass, a light green'),
      for (final t in clearTints) CarOption(t.id, t.label),
    ],
    area: 'paint',
    sparse: true,
  );

  /// The colour [d]'s window glass tints with (ARGB).
  static int windowTintOf(CarDesign d) =>
      clearTint(windowTintSlot.valueIn(d))?.color ?? carStockGlass;

  /// The taxi and patrol parts' slots (parts/service.dart): what stands
  /// on the roof in the rack's place, in an area of their own
  /// ('service'). Their colours are the channels 'sign', 'signMark',
  /// 'beacon' and 'beacon2'. Kept by a shuffle of everything (a car
  /// picked at random is no taxi): shuffled with their own area.
  static final List<CarSlot> serviceSlots = [
    CarSlot(
      RoofSign.slot,
      'Taxi and patrol',
      [
        for (final s in RoofSign.values)
          CarOption(
            s.name,
            s.label,
            note: s.note,
            needs: s == RoofSign.none ? const {} : const {MountKind.roof},
            fit: s == RoofSign.none ? null : fitRoofSign,
            combo: s == RoofSign.none
                ? null
                : (d) => roofSignCombo(d) ?? overRoofCombo(d) ?? _bedOnRoof(d),
          ),
      ],
      area: 'service',
      keep: true,
    ),
    // (A crest on the middle of each front door, painted with the
    // stickers; a race number has that place first.)
    CarSlot(
      StickerSlots.crest,
      'Door crest',
      [
        const CarOption('none', 'None'),
        for (final s in serviceCrests) CarOption(s.id, s.label, note: s.note),
      ],
      area: 'service',
      keep: true,
    ),
    CarSlot(
      FareMeter.slot,
      'Fare meter',
      [
        for (final v in FareMeter.values)
          CarOption(
            v.name,
            v.label,
            note: v.note,
            needs: v == FareMeter.none ? const {} : const {MountKind.cabin},
          ),
      ],
      area: 'service',
      keep: true,
    ),
  ];

  /// The livery's, the stickers', the plates' and the wear's slots
  /// (paint/livery.dart, paint/stickers.dart): all painted into the
  /// car's page when it is built. The livery's colours are the channels
  /// 'livery1' to 'livery3'; the words on the plate, the number and the
  /// banner are [texts].
  static final List<CarSlot> liverySlots = [
    CarSlot(
      Livery.slot,
      'Livery',
      [for (final l in Livery.values) CarOption(l.name, l.label, note: l.note)],
      area: 'livery',
      sparse: true,
    ),
    // (The itasha wrap: its backdrop here, its character's picture in
    // the design's pictures; paint/wrap.dart.)
    CarSlot(
      WrapStyle.slot,
      'Itasha wrap',
      [
        for (final w in WrapStyle.values)
          CarOption(w.name, w.label, note: w.note),
      ],
      area: 'livery',
      sparse: true,
    ),
    CarSlot(
      RaceNumber.slot,
      'Race number',
      [
        for (final n in RaceNumber.values)
          CarOption(n.name, n.label, note: n.note),
      ],
      area: 'livery',
      sparse: true,
    ),
    CarSlot(
      NumberTop.slot,
      'Number on top',
      [
        for (final n in NumberTop.values)
          CarOption(n.name, n.label, note: n.note),
      ],
      area: 'livery',
      sparse: true,
    ),
    CarSlot(
      ScriptStyle.slot,
      'Side script',
      [
        for (final n in ScriptStyle.values)
          CarOption(n.name, n.label, note: n.note),
      ],
      area: 'livery',
      sparse: true,
    ),
    CarSlot(
      SignStyle.slot,
      'Signwriting',
      [
        for (final n in SignStyle.values)
          CarOption(n.name, n.label, note: n.note),
      ],
      area: 'livery',
      sparse: true,
    ),
    CarSlot(
      StickerSlots.door,
      'Door stickers',
      [
        const CarOption('none', 'None'),
        for (final e in makerRows.entries)
          CarOption(e.key, e.value.$1, note: "A row of makers' labels"),
      ],
      area: 'livery',
      sparse: true,
    ),
    CarSlot(
      StickerSlots.quarter,
      'Rear quarter sticker',
      [
        const CarOption('none', 'None'),
        for (final e in makerStacks.entries)
          CarOption(e.key, e.value.$1, note: "Two makers' labels"),
        for (final s in sceneStickers) CarOption(s.id, s.label, note: s.note),
      ],
      area: 'livery',
      sparse: true,
    ),
    CarSlot(
      StickerSlots.bonnet,
      'Bonnet sticker',
      [
        const CarOption('none', 'None'),
        for (final s in sceneStickers) CarOption(s.id, s.label, note: s.note),
      ],
      area: 'livery',
      sparse: true,
    ),
    CarSlot(
      StickerSlots.banner,
      'Windscreen banner',
      [
        const CarOption('none', 'None'),
        for (final id in bannerIds)
          CarOption(id, bannerLabels[id]!.$1, note: bannerLabels[id]!.$2),
      ],
      area: 'livery',
      sparse: true,
    ),
    CarSlot(
      StickerSlots.rear,
      'Back window sticker',
      [
        const CarOption('none', 'None'),
        const CarOption(
          LiverySpec.rearPictureId,
          'Your picture',
          note:
              'The wrap\'s picture (Livery, Wrap) filling the back '
              'window: a mural',
        ),
        for (final s in rearStickers) CarOption(s.id, s.label, note: s.note),
        for (final s in sceneStickers) CarOption(s.id, s.label, note: s.note),
      ],
      area: 'livery',
      sparse: true,
    ),
    CarSlot(
      StickerSlots.window,
      'Side window stickers',
      [
        const CarOption('none', 'None'),
        for (final s in windowStickers) CarOption(s.id, s.label, note: s.note),
      ],
      area: 'livery',
      sparse: true,
    ),
    CarSlot(PlateStyle.slot, 'Plates', [
      for (final p in PlateStyle.values)
        CarOption(p.name, p.label, note: p.note),
    ], area: 'livery'),
    CarSlot(
      FrontPlate.slot,
      'Front plate',
      [
        for (final p in FrontPlate.values)
          CarOption(p.name, p.label, note: p.note),
      ],
      area: 'livery',
      sparse: true,
    ),
    CarSlot(
      Wear.slot,
      'Wear',
      [for (final w in Wear.values) CarOption(w.name, w.label, note: w.note)],
      area: 'livery',
      sparse: true,
    ),
    CarSlot(
      Dirt.slot,
      'Dirt',
      [for (final w in Dirt.values) CarOption(w.name, w.label, note: w.note)],
      area: 'livery',
      sparse: true,
    ),
  ];

  /// The words typed on a car: the plate's (made-up: numerals, capitals,
  /// a dash), the race number (one or two numerals) and the banner's.
  static const texts = [
    CarText(
      CarTexts.plate,
      'Plate',
      '58-21',
      allowed: 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789- ',
      maxWidth: 25,
    ),
    CarText(
      CarTexts.number,
      'Race number',
      '7',
      allowed: '0123456789',
      maxWidth: 99,
      maxLength: 2,
      canBeEmpty: false,
    ),
    CarText(
      CarTexts.banner,
      'Banner',
      'KEI CLUB',
      allowed: 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-.! ',
      maxWidth: 60,
    ),
    // (The sign board's, parts/theatre.dart.)
    CarText(
      SignTopper.text,
      'Sign board',
      'SHOW TONIGHT',
      allowed: 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-.! ',
      maxWidth: 70,
    ),
    // (The side script keeps its small letters; the signwriting's name
    // too. A menu board's lines are the trade's words between commas.)
    CarText(
      CarTexts.script,
      'Side script',
      'Night Runner',
      allowed:
          'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz'
          "0123456789-.!&' ",
      maxWidth: 999,
      maxLength: 14,
      caps: false,
    ),
    CarText(
      CarTexts.signName,
      'Sign name',
      'Sunny Bakery',
      allowed:
          'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz'
          "0123456789-.!&' ",
      maxWidth: 999,
      maxLength: 14,
      caps: false,
    ),
    CarText(
      CarTexts.signLine,
      'Sign line',
      'FRESH EVERY DAY',
      allowed: "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-.!&', ",
      maxWidth: 999,
      maxLength: 32,
    ),
  ];

  static CarText? text(String id) {
    for (final t in texts) {
      if (t.id == id) return t;
    }
    return null;
  }

  /// [d]'s livery, stickers, plates and wear.
  static LiverySpec liveryOf(CarDesign d) => LiverySpec.of(
    d,
    colors: [
      for (final c in ['livery1', 'livery2', 'livery3']) channel(c)!.valueIn(d),
    ],
    patternColors: [
      for (final c in ['pattern1', 'pattern2']) channel(c)!.valueIn(d),
    ],
    numberColors: [
      for (final c in ['number1', 'number2']) channel(c)!.valueIn(d),
    ],
    letterColors: [
      for (final c in ['lettering1', 'lettering2']) channel(c)!.valueIn(d),
    ],
    wrapColors: [
      for (final c in ['wrap1', 'wrap2']) channel(c)!.valueIn(d),
    ],
  );

  /// The wheels' slots (parts/wheels.dart): what fits a body's arches is
  /// checked by [wheelFit], not per option.
  static final List<CarSlot> wheelSlots = [
    CarSlot(WheelSlots.rim, 'Rims', [
      for (final r in RimStyle.values) CarOption(r.name, r.label),
    ], area: 'wheels'),
    CarSlot(WheelSlots.finish, 'Rim finish', [
      for (final f in RimFinish.values) CarOption(f.name, f.label),
    ], area: 'wheels'),
    // (Rear rims in the colour 'rimRear': paint/rim_split.dart.)
    CarSlot(
      RimSplit.slot,
      'Rear rims',
      [
        for (final r in RimSplit.values)
          CarOption(r.name, r.label, note: r.note),
      ],
      area: 'wheels',
      sparse: true,
    ),
    CarSlot(WheelSlots.tyre, 'Tyres', [
      for (final t in TyreKind.values) CarOption(t.name, t.label),
    ], area: 'wheels'),
    CarSlot(WheelSlots.size, 'Wheel size', [
      const CarOption('stock', 'Stock'),
      for (final i in rimInches) CarOption('$i', '$i inch'),
    ], area: 'wheels'),
    CarSlot(WheelSlots.width, 'Width', [
      const CarOption('stock', 'Stock'),
      for (final w in tyreWidths) CarOption('$w', '$w mm'),
    ], area: 'wheels'),
    CarSlot(
      WheelSlots.height,
      'Tyre height',
      [for (final e in tyreHeights.entries) CarOption(e.key, e.value.$1)],
      area: 'wheels',
      sparse: true,
    ),
    CarSlot(WheelSlots.offset, 'Offset', [
      for (final e in wheelOffsets.entries) CarOption(e.key, e.value.$1),
    ], area: 'wheels'),
    CarSlot(WheelSlots.camber, 'Camber', [
      for (final e in wheelCambers.entries) CarOption(e.key, e.value.$1),
    ], area: 'wheels'),
    CarSlot(WheelSlots.ride, 'Ride height', [
      for (final e in rideHeights.entries)
        CarOption(
          e.key,
          e.value.$1,
          rare: e.value.$2 >= liftKitFrom * 1000,
          note: e.value.$2 >= liftKitFrom * 1000
              ? 'The suspension shows under it'
              : '',
        ),
    ], area: 'wheels'),
    CarSlot(WheelSlots.brakes, 'Brakes', [
      for (final b in Brakes.values) CarOption(b.name, b.label),
    ], area: 'wheels'),
  ];

  /// What stands on the bed, or a car's boot or roof's back
  /// (parts/bed_gear.dart): one at a time, on every body. Kept by a
  /// shuffle of everything.
  static final CarSlot bedTopSlot = CarSlot(
    BedTop.slot,
    'Bed parts',
    [
      for (final v in BedTop.values)
        CarOption(
          v.name,
          v.label,
          note: v.note,
          combo: v == BedTop.none ? null : (d) => _bedTopCombo(v, d),
        ),
    ],
    area: 'special',
    keep: true,
    sparse: true,
  );

  /// Why [v] does not go with [d]'s other choices (null: it does): a
  /// load in the bed, a wing where it stands, what has the roof's place.
  static String? _bedTopCombo(BedTop v, CarDesign d) {
    final m = mountsOf(bodyOf(d));
    final wing = Wing.of(d);
    String taken(String what) => 'The $what is in its place: take it off first';
    switch (bedPlaceOf(m)) {
      case BedPlace.bed:
        final load = BackFit.of(d);
        if (bedTopLoadCombo(v, load) case final why?) return why;
        if (wing.show) return taken(wing.label.toLowerCase());
        if (wing != Wing.none && (v == BedTop.bedRack || v == BedTop.workBox)) {
          return taken(wing.label.toLowerCase());
        }
      case BedPlace.deck:
        if (wing != Wing.none) return taken(wing.label.toLowerCase());
      case BedPlace.roof:
        if (wing.show) return taken(wing.label.toLowerCase());
        if (roofPlaceCombo(d, BedTop.slot, scoopOnRoof: _scoopOnRoof(d))
            case final why?) {
          return why;
        }
        final poles = RoofPoles.of(d);
        if (poles != RoofPoles.none) return taken(poles.label.toLowerCase());
    }
    return null;
  }

  /// Why something on the roof does not go on [d] (null: it does): bed
  /// parts on its roof's back half have the place.
  /// Why nothing stands on [d]'s tail (null: something may): a box
  /// back (the shop box on a body with no bed) stands there.
  static String? _boxBackOnTail(CarDesign d) =>
      BackFit.of(d) == BackFit.shopBox && bedBack(mountsOf(bodyOf(d))) == null
      ? 'The box back stands on the tail: take it off first'
      : null;

  static String? _bedOnRoof(CarDesign d) {
    final bed = BedTop.of(d);
    if (bed == BedTop.none ||
        bedPlaceOf(mountsOf(bodyOf(d))) != BedPlace.roof) {
      return null;
    }
    return 'The ${bed.label.toLowerCase()} is on the roof: take it off first';
  }

  /// Why the wing [w] does not go on [d] (null: it does): bed parts stand
  /// where it would.
  static String? _wingUnderBedTop(Wing w, CarDesign d) {
    final bed = BedTop.of(d);
    if (bed == BedTop.none) return null;
    final why =
        'The ${bed.label.toLowerCase()} stands there: take it off '
        'first';
    return switch (bedPlaceOf(mountsOf(bodyOf(d)))) {
      BedPlace.bed =>
        w.show || bed == BedTop.bedRack || bed == BedTop.workBox ? why : null,
      BedPlace.deck => why,
      BedPlace.roof => w.show ? why : null,
    };
  }

  /// The guard frame behind the cab (parts/work_load.dart). Kept by a
  /// shuffle of everything.
  static final CarSlot cabGuardSlot = CarSlot(
    CabGuard.slot,
    'Cab guard',
    [
      for (final g in CabGuard.values)
        CarOption(
          g.name,
          g.label,
          note: g.note,
          fit: g == CabGuard.none ? null : fitCabGuard,
          // (A shop box stands where it would.)
          combo: g == CabGuard.none
              ? null
              : (d) => BackFit.of(d) == BackFit.shopBox
                    ? 'The shop box stands there: take it off first'
                    : null,
        ),
    ],
    area: 'special',
    keep: true,
    sparse: true,
  );

  /// The show truck's add-ons (parts/theatre.dart): painted panels on
  /// the sides, a sign board over the cab, decorations. On every body;
  /// kept by a shuffle of everything.
  static final List<CarSlot> theatreSlots = [
    CarSlot(
      ArtPanel.slot,
      'Painted panels',
      [
        for (final a in ArtPanel.values)
          CarOption(a.name, a.label, note: a.note),
      ],
      area: 'special',
      keep: true,
      sparse: true,
    ),
    CarSlot(
      SignTopper.slot,
      'Sign board',
      [
        for (final t in SignTopper.values)
          CarOption(t.name, t.label, note: t.note),
      ],
      area: 'special',
      keep: true,
      sparse: true,
    ),
    CarSlot(
      Decor.slot,
      'Decorations',
      [for (final v in Decor.values) CarOption(v.name, v.label, note: v.note)],
      area: 'special',
      keep: true,
      sparse: true,
    ),
  ];

  /// Small parts on every body (parts/extras.dart): louvres on the
  /// sides, a whip aerial, indicators in the front bumper's corners.
  static final List<CarSlot> extraSlots = [
    CarSlot(
      PipeFinish.slot,
      'Pipe finish',
      [
        for (final v in PipeFinish.values)
          CarOption(v.name, v.label, note: v.note),
      ],
      area: 'rear',
      sparse: true,
    ),
    CarSlot(
      MudFlaps.slot,
      'Mud flaps',
      [
        for (final v in MudFlaps.values)
          CarOption(
            v.name,
            v.label,
            note: v.note,
            needs: v == MudFlaps.none ? const {} : const {MountKind.arch},
          ),
      ],
      area: 'sides',
      sparse: true,
    ),
    CarSlot(
      SideMoulding.slot,
      'Side strip',
      [
        for (final v in SideMoulding.values)
          CarOption(
            v.name,
            v.label,
            note: v.note,
            needs: v == SideMoulding.none ? const {} : const {MountKind.arch},
          ),
      ],
      area: 'sides',
      sparse: true,
    ),
    CarSlot(
      SidePanels.slot,
      'Side panels',
      [
        for (final v in SidePanels.values)
          CarOption(
            v.name,
            v.label,
            note: v.note,
            needs: v == SidePanels.plain ? const {} : const {MountKind.arch},
          ),
      ],
      area: 'sides',
      sparse: true,
    ),
    CarSlot(
      RoofShow.slot,
      'Roof show parts',
      [
        for (final v in RoofShow.values)
          CarOption(
            v.name,
            v.label,
            note: v.note,
            needs: v == RoofShow.none ? const {} : const {MountKind.roof},
            combo: v == RoofShow.none
                ? null
                : (d) =>
                      roofPlaceCombo(
                        d,
                        RoofShow.slot,
                        scoopOnRoof: _scoopOnRoof(d),
                      ) ??
                      _bedOnRoof(d),
          ),
      ],
      area: 'roof',
      sparse: true,
    ),
    CarSlot(
      RoofPoles.slot,
      'Poles and whips',
      [
        for (final v in RoofPoles.values)
          CarOption(
            v.name,
            v.label,
            note: v.note,
            needs: v == RoofPoles.none ? const {} : const {MountKind.roof},
            // (Their place is the roof's back corners.)
            combo: v == RoofPoles.none ? null : _bedOnRoof,
          ),
      ],
      area: 'roof',
      sparse: true,
    ),
    CarSlot(
      RoofLoad.slot,
      'Roof load',
      [
        for (final v in RoofLoad.values)
          CarOption(
            v.name,
            v.label,
            note: v.note,
            needs: v == RoofLoad.none ? const {} : const {MountKind.roof},
            combo: v == RoofLoad.none
                ? null
                : (d) =>
                      roofPlaceCombo(
                        d,
                        RoofLoad.slot,
                        scoopOnRoof: _scoopOnRoof(d),
                      ) ??
                      _bedOnRoof(d),
          ),
      ],
      area: 'roof',
      sparse: true,
    ),
    CarSlot(
      SunVisor.slot,
      'Over the windscreen',
      [
        for (final v in SunVisor.values)
          CarOption(v.name, v.label, note: v.note),
      ],
      area: 'roof',
      sparse: true,
    ),
    CarSlot(
      ChinSpoiler.slot,
      'Chin',
      [
        for (final v in ChinSpoiler.values)
          CarOption(
            v.name,
            v.label,
            note: v.note,
            needs: v == ChinSpoiler.none ? const {} : const {MountKind.bumperF},
          ),
      ],
      area: 'front',
      sparse: true,
    ),
    CarSlot(
      Canards.slot,
      'Canards',
      [
        for (final v in Canards.values)
          CarOption(
            v.name,
            v.label,
            note: v.note,
            needs: v == Canards.none ? const {} : const {MountKind.bumperF},
          ),
      ],
      area: 'front',
      sparse: true,
    ),
    CarSlot(
      OilCooler.slot,
      'Oil cooler',
      [
        for (final v in OilCooler.values)
          CarOption(
            v.name,
            v.label,
            note: v.note,
            needs: v == OilCooler.none ? const {} : const {MountKind.bumperF},
          ),
      ],
      area: 'front',
      sparse: true,
    ),
    CarSlot(
      NoseSpare.slot,
      'Nose spare',
      [
        for (final v in NoseSpare.values)
          CarOption(
            v.name,
            v.label,
            note: v.note,
            needs: v == NoseSpare.none ? const {} : const {MountKind.bumperF},
          ),
      ],
      area: 'front',
      sparse: true,
    ),
    CarSlot(
      SideLouvres.slot,
      'Side louvres',
      [
        for (final v in SideLouvres.values)
          CarOption(v.name, v.label, note: v.note),
      ],
      area: 'sides',
      sparse: true,
    ),
    CarSlot(
      Aerial.slot,
      'Aerial',
      [for (final v in Aerial.values) CarOption(v.name, v.label, note: v.note)],
      area: 'sides',
      sparse: true,
    ),
    CarSlot(
      CornerLamps.slot,
      'Bumper indicators',
      [
        for (final v in CornerLamps.values)
          CarOption(
            v.name,
            v.label,
            note: v.note,
            needs: v == CornerLamps.none ? const {} : const {MountKind.bumperF},
          ),
      ],
      area: 'lights',
      sparse: true,
    ),
    CarSlot(
      DayLights.slot,
      'Day lights',
      [
        for (final v in DayLights.values)
          CarOption(
            v.name,
            v.label,
            note: v.note,
            needs: v == DayLights.none
                ? const {}
                : const {MountKind.headSocket},
            // (A ring lies on the lamp's face: lids over the lamps have
            // none while they are shut.)
            combo: v != DayLights.halo
                ? null
                : (d) => Headlights.of(d).lids
                      ? 'Not with pop-up lids: the lamps are under them'
                      : null,
          ),
      ],
      area: 'lights',
      sparse: true,
    ),
    CarSlot(
      NoseStrip.slot,
      'Across the nose',
      [
        for (final v in NoseStrip.values)
          CarOption(
            v.name,
            v.label,
            note: v.note,
            needs: v == NoseStrip.none
                ? const {}
                : const {MountKind.headSocket},
          ),
      ],
      area: 'lights',
      sparse: true,
    ),
    CarSlot(
      RearBar.slot,
      'Across the tail',
      [
        for (final v in RearBar.values)
          CarOption(
            v.name,
            v.label,
            note: v.note,
            needs: v == RearBar.none ? const {} : const {MountKind.tailSocket},
          ),
      ],
      area: 'lights',
      sparse: true,
    ),
  ];

  static const _swatches = [
    0xFFE8742A, 0xFF1E8C8A, 0xFF9EDFC0, 0xFF5B2E5E, 0xFFF2D640, //
    0xFF1D2B5C, 0xFFF07C6C, 0xFF4A5560, 0xFFB8A2E0, 0xFFB6E04A,
    0xFFF0F0EC, 0xFF2A2C30, 0xFFC8302C, 0xFF3C6E3A, 0xFFD8B47A,
  ];

  static const channels = [
    CarChannel('paint', 'Body colour', 0xFFF0F0EC, _swatches, area: 'paint'),
    CarChannel('paint2', 'Second colour', 0xFF2A2C30, _swatches, area: 'paint'),
    // (What a colour-shift paint turns to.)
    CarChannel('paintShift', 'Shift colour', 0xFF2AA89A, [
      0xFF2AA89A,
      0xFF7848B8,
      0xFFD8B04A,
      0xFFE0408C,
      0xFF2A62D8,
      0xFFB6E04A,
      0xFFE8742A,
      0xFF38C0D8,
      0xFF8C2A34,
      0xFF1D2B5C,
    ], area: 'paint'),
    CarChannel(
      'pattern1',
      'Pattern colour',
      0xFFF4F1E6,
      _patternSwatches,
      area: 'paint',
    ),
    CarChannel(
      'pattern2',
      'Pattern second colour',
      0xFFE0408C,
      _patternSwatches,
      area: 'paint',
    ),
    CarChannel('accent', 'Accent', 0xFFC8302C, [
      0xFFC8302C,
      0xFFF2D640,
      0xFF1E8C8A,
      0xFFF4F1E6,
      0xFFE0408C,
      0xFF2240B0,
      0xFFD8B04A,
      0xFFB6E04A,
      0xFF202226,
    ], area: 'paint'),
    CarChannel('trim', 'Trim colour', 0xFF202226, [
      0xFF202226,
      0xFFC4C8CC,
      0xFFDCDCE0,
      0xFF1D2B5C,
      0xFF2A2440,
    ], area: 'paint'),
    CarChannel('rim', 'Rims', 0xFFC4C8CC, [
      0xFFC4C8CC,
      0xFFF4F1E6,
      0xFF202226,
      ..._swatches,
    ], area: 'wheels'),
    CarChannel(RimSplit.channel, 'Rear rims', 0xFFE8742A, [
      0xFFE8742A,
      0xFFF4F1E6,
      0xFF202226,
      ..._swatches,
    ], area: 'wheels'),
    CarChannel('caliper', 'Callipers', 0xFFC8302C, [
      0xFFC8302C,
      0xFFF2D640,
      0xFF1E5CB8,
      0xFFE8742A,
      0xFF202226,
      0xFFB6E04A,
      0xFFB8A2E0,
      0xFFC4C8CC,
    ], area: 'wheels'),
    CarChannel('interior', 'Interior', 0xFF4A4C50, [
      0xFF4A4C50,
      0xFF3A2F4A,
      0xFF2E2A30,
      0xFF26304A,
      0xFF5C4038,
      0xFF3A3050,
      0xFF8C6A48,
      0xFF4A1C22,
      0xFF1E3A3C,
      0xFFB8B0A0,
    ], area: 'paint'),
    CarChannel(Curtains.channel, 'Curtains', 0xFFE8C860, [
      0xFFE8C860,
      0xFFF4F1E6,
      0xFFD85A8A,
      0xFF3FA8A0,
      0xFF7A4AB8,
      0xFFE8742A,
      0xFF2E5AA8,
      0xFF8A1E2C,
    ], area: 'interior'),
    CarChannel('seat', 'Seats', 0xFF54565C, _seatSwatches, area: 'interior'),
    CarChannel(
      'seat2',
      'Seat panels',
      0xFF777A82,
      _seatSwatches,
      area: 'interior',
    ),
    CarChannel(
      'seat3',
      'Seat pattern',
      0xFFF4ECD2,
      _seatSwatches,
      area: 'interior',
    ),
    CarChannel(
      'back',
      'Back lining',
      0xFF8C6A48,
      _backSwatches,
      area: 'interior',
    ),
    CarChannel(
      'back2',
      'Back fit-out',
      0xFFE8742A,
      _fitOutSwatches,
      area: 'interior',
    ),
    CarChannel('glow', 'Glow', 0xFF40F0FF, [
      0xFF40F0FF,
      0xFFFF3CC8,
      0xFF8A50FF,
      0xFF50FF78,
      0xFFFF5A28,
      0xFF3C78FF,
      0xFFFFE640,
      0xFFF4F4FF,
      0xFFFF2840,
    ], area: 'lights'),
    // A taxi sign's lens and its mark; a patrol car's beacons (a bar's
    // left half and a single beacon, then a bar's right half).
    CarChannel('sign', 'Taxi sign', ServiceSpec.signStart, [
      0xFFF2D640,
      0xFFF4F1E6,
      0xFF58C878,
      0xFF38C0D8,
      0xFFE8742A,
      0xFFE0408C,
      0xFFB8A2E0,
      0xFFB6E04A,
    ], area: 'service'),
    CarChannel('signMark', 'Sign mark', ServiceSpec.signMarkStart, [
      0xFF202226,
      0xFFC8302C,
      0xFF1D2B5C,
      0xFF1E6E64,
      0xFF5B2E5E,
      0xFFF4F1E6,
    ], area: 'service'),
    CarChannel(
      'beacon',
      'Beacon',
      ServiceSpec.beaconStart,
      _beaconSwatches,
      area: 'service',
    ),
    CarChannel(
      'beacon2',
      'Beacon second colour',
      ServiceSpec.beaconStart,
      _beaconSwatches,
      area: 'service',
    ),
    CarChannel('camCover', 'Engine cover', 0xFF2A2C30, [
      0xFF2A2C30,
      0xFFC8302C,
      0xFF1E5CB8,
      0xFFD8B04A,
      0xFF7A3FA8,
      0xFF1E8C8A,
      0xFFE8742A,
      0xFFB8BCC0,
      0xFFB6E04A,
      0xFFE0408C,
    ], area: 'engine'),
    CarChannel(
      'livery1',
      'Livery colour',
      0xFF1D2B5C,
      _liverySwatches,
      area: 'livery',
    ),
    CarChannel(
      'livery2',
      'Livery second colour',
      0xFFE8742A,
      _liverySwatches,
      area: 'livery',
    ),
    CarChannel(
      'livery3',
      'Livery third colour',
      0xFFF2D640,
      _liverySwatches,
      area: 'livery',
    ),
    CarChannel(
      'number1',
      'Number ground',
      0xFFF2D640,
      _liverySwatches,
      area: 'livery',
    ),
    CarChannel(
      'number2',
      'Numerals',
      0xFF141418,
      _liverySwatches,
      area: 'livery',
    ),
    CarChannel(
      'wrap1',
      'Wrap colour',
      0xFFF8B8D0,
      _patternSwatches,
      area: 'livery',
    ),
    CarChannel(
      'wrap2',
      'Wrap second colour',
      0xFFD8306C,
      _patternSwatches,
      area: 'livery',
    ),
    CarChannel(
      'lettering1',
      'Lettering',
      0xFFF4F1E6,
      _liverySwatches,
      area: 'livery',
    ),
    CarChannel(
      'lettering2',
      'Lettering shadow',
      0xFF1D2B5C,
      _liverySwatches,
      area: 'livery',
    ),
    CarChannel('plugLeads', 'Plug leads', 0xFF202226, [
      0xFF202226,
      0xFFC8302C,
      0xFF2A62D8,
      0xFFF2D640,
      0xFFE8742A,
      0xFF6FD070,
      0xFFB8A2E0,
    ], area: 'engine'),
    CarChannel(suspensionColour, 'Suspension', 0xFFF2C230, [
      0xFFF2C230, 0xFFE8742A, 0xFFC8302C, 0xFF3C6EE0, 0xFF8CCB3C, //
      0xFFD8306C, 0xFF2AA8A0, 0xFF7A4AD8, 0xFFF2EEE4, 0xFF2E3036,
    ], area: 'wheels'),
    CarChannel(WeaponFinish.channel, 'Weapon paint', 0xFFE8742A, [
      0xFFE8742A, 0xFFF2C230, 0xFFD8306C, 0xFF7A4AD8, 0xFF2AA8A0, //
      0xFF3C6EE0, 0xFF8CCB3C, 0xFFC8302C, 0xFFF2EEE4, 0xFF2E3036,
    ], area: 'weapons'),
    CarChannel('paintSplash', 'Splattered paint', 0xFFFF4FA0, [
      0xFFFF4FA0, 0xFFFFD42A, 0xFF2AD0C8, 0xFFFF7A1E, 0xFF7ADC3C, //
      0xFF8A5CF0, 0xFF3C7CF4, 0xFFE8322C, 0xFFFFFFFF, 0xFF33343A,
    ], area: 'livery'),
    CarChannel(
      armourColourChannel,
      'Armour colour',
      armourColourStart,
      _patternSwatches,
      area: 'armour',
    ),
  ];

  static const _beaconSwatches = [
    0xFFD8201C, 0xFF2A62D8, 0xFFF2A018, 0xFF30B050, 0xFFE0408C, //
    0xFF8A50FF, 0xFFF4F4FF,
  ];

  /// Paint for patterns: brights, pastels, a silver and a gold for
  /// lines, two woods.
  static const _patternSwatches = [
    0xFFF4F1E6, 0xFFE0408C, 0xFFF2D640, 0xFF38C0D8, 0xFFE8742A, //
    0xFF7848B8, 0xFFB6E04A, 0xFFC8302C, 0xFF1D2B5C, 0xFF202226,
    0xFFF2B8C8, 0xFFA8DCC8, 0xFFC4C8CC, 0xFFD8B04A, 0xFF7A4A2A,
    0xFFD8B47A,
  ];

  static const _liverySwatches = [
    0xFFF4F1E6, 0xFF202226, 0xFFC8302C, 0xFFE8742A, 0xFFF2D640, //
    0xFF1D2B5C, 0xFF1E8C8A, 0xFFE0408C, 0xFF7848B8, 0xFFB6E04A,
    0xFF38C0D8, 0xFFD8B04A,
  ];

  static const _seatSwatches = [
    0xFF54565C, 0xFF777A82, 0xFF2A2C30, 0xFFB8A888, 0xFF8C5A3A, //
    0xFF1E6E64, 0xFFC8553A, 0xFF5A3E78, 0xFFD8B04A, 0xFF2E4A8C,
    0xFF8C2A34, 0xFF6E8C4A, 0xFFE0D8C8, 0xFFE07890, 0xFF3A8CA8,
    // Pastels, cognac, black and brights (the owner's interior photos,
    // and bolder pairings).
    0xFFF4ECD2, 0xFFF2B8C8, 0xFFA8DCC8, 0xFFA8C8E8, 0xFFC8B4E4,
    0xFFB87A48, 0xFF141416, 0xFFF2D640, 0xFFE8742A,
  ];

  /// The back's lining: wood stains, carpets, bolder pairings.
  static const _backSwatches = [
    0xFF8C6A48, 0xFFC8975E, 0xFF5C4038, 0xFF2A2C30, 0xFF54565C, //
    0xFFE0D8C8, 0xFFF4ECD2, 0xFF8C2A34, 0xFF5A3E78, 0xFF1E6E64,
    0xFF2E4A8C, 0xFFE07890, 0xFFB8A888, 0xFF3A3050, 0xFF1E3A3C,
  ];

  /// The fit-out's own colour: a couch, a blanket, crates, a bike.
  static const _fitOutSwatches = [
    0xFFE8742A, 0xFFF2D640, 0xFFC8302C, 0xFF2240B0, 0xFF1E8C8A, //
    0xFFE0408C, 0xFFB6E04A, 0xFF7848B8, 0xFFF4ECD2, 0xFF202226,
    0xFFA8DCC8, 0xFFF2B8C8, 0xFF9EDFC0,
  ];

  /// The generic colourways: any body, bold pairings first (the owner's
  /// rule), one faithful look last.
  static const colorways = [
    CarColorway('Tangerine Teal', {
      'paint': 0xFFE8742A,
      'paint2': 0xFF1E8C8A,
      'accent': 0xFF1E8C8A,
      'trim': 0xFF202226,
      'rim': 0xFFF4F1E6,
      'interior': 0xFF3A2F4A,
      'seat': 0xFF1E6E64,
      'seat2': 0xFFE8B45A,
      'seat3': 0xFFF4ECD2,
      'back': 0xFF5C4038,
      'back2': 0xFF1E8C8A,
    }),
    CarColorway(
      'Mint Plum',
      {
        'paint': 0xFF9EDFC0,
        'paint2': 0xFF5B2E5E,
        'accent': 0xFF5B2E5E,
        'trim': 0xFFDCDCE0,
        'rim': 0xFF5B2E5E,
        'interior': 0xFF2E2A30,
        'seat': 0xFF5B2E5E,
        'seat2': 0xFFE8E0C8,
        'seat3': 0xFF9EDFC0,
        'back': 0xFF3A3050,
        'back2': 0xFF9EDFC0,
      },
      parts: {'paintFinish': 'pearl'},
    ),
    CarColorway('Lemon Navy', {
      'paint': 0xFFF2D640,
      'paint2': 0xFF1D2B5C,
      'accent': 0xFFC8302C,
      'trim': 0xFF1D2B5C,
      'rim': 0xFFF4F1E6,
      'interior': 0xFF26304A,
      'seat': 0xFF1D2B5C,
      'seat2': 0xFFF2D640,
      'seat3': 0xFFC8302C,
      'back': 0xFF26304A,
      'back2': 0xFFF2D640,
    }),
    CarColorway(
      'Coral Slate',
      {
        'paint': 0xFFF07C6C,
        'paint2': 0xFF4A5560,
        'accent': 0xFFF4F1E6,
        'trim': 0xFF202226,
        'rim': 0xFFC4C8CC,
        'interior': 0xFF5C4038,
        'seat': 0xFF6E4A3A,
        'seat2': 0xFFF0C8B0,
        'seat3': 0xFF3A8CA8,
        'back': 0xFF8C6A48,
        'back2': 0xFFE07890,
      },
      parts: {'paintFinish': 'metallic'},
    ),
    CarColorway(
      'Lilac Lime',
      {
        'paint': 0xFFB8A2E0,
        'paint2': 0xFFB6E04A,
        'accent': 0xFFB6E04A,
        'trim': 0xFF2A2440,
        'rim': 0xFFB6E04A,
        'interior': 0xFF3A3050,
        'seat': 0xFF3A3050,
        'seat2': 0xFFB6E04A,
        'seat3': 0xFFE0408C,
        'back': 0xFF1E3A3C,
        'back2': 0xFFB6E04A,
      },
      parts: {'paintFinish': 'satin'},
    ),
    CarColorway(
      'Showroom White',
      {
        'paint': 0xFFF0F0EC,
        'paint2': 0xFF2A2C30,
        'accent': 0xFFC8302C,
        'trim': 0xFF202226,
        'rim': 0xFFC4C8CC,
        'interior': 0xFF4A4C50,
        'seat': 0xFF54565C,
        'seat2': 0xFF777A82,
        'seat3': 0xFFB8BCC0,
        'back': 0xFF54565C,
        'back2': 0xFFC8302C,
      },
      parts: {'paintFinish': 'solid'},
      faithful: true,
    ),
  ];

  /// The Hot Hatch's own colourways: era palettes and odd pairings, each
  /// with its finish, two-tone and trim; one faithful look last.
  static const hatchColorways = [
    CarColorway(
      'Grape Soda',
      {
        'paint': 0xFF6A3FA0,
        'paint2': 0xFF9EE6C8,
        'accent': 0xFF9EE6C8,
        'trim': 0xFF2A2440,
        'rim': 0xFFF4F1E6,
        'caliper': 0xFF9EE6C8,
        'interior': 0xFF3A3050,
        'seat': 0xFF3A3050,
        'seat2': 0xFF9EE6C8,
        'seat3': 0xFFF2D640,
      },
      parts: {'paintFinish': 'pearl', 'twoTone': 'sills'},
    ),
    CarColorway(
      'Tangerine Cream',
      {
        'paint': 0xFFE8601C,
        'paint2': 0xFFF4ECD2,
        'accent': 0xFF1E8C8A,
        'trim': 0xFF202226,
        'rim': 0xFFF4ECD2,
        'caliper': 0xFF1E8C8A,
        'interior': 0xFF1E3A3C,
        'seat': 0xFF1E5A58,
        'seat2': 0xFFF4ECD2,
        'seat3': 0xFFE8601C,
      },
      parts: {'paintFinish': 'candy', 'twoTone': 'roof', 'trimStyle': 'chrome'},
    ),
    CarColorway(
      'Arcade Night',
      {
        'paint': 0xFF2BB5B0,
        'paint2': 0xFFE0408C,
        'accent': 0xFFF2D640,
        'trim': 0xFF202226,
        'rim': 0xFFF4F1E6,
        'caliper': 0xFFF2D640,
        'interior': 0xFF3A2F4A,
        'seat': 0xFF3A2F4A,
        'seat2': 0xFFE0408C,
        'seat3': 0xFF40F0FF,
      },
      parts: {'paintFinish': 'metallic', 'twoTone': 'halves'},
    ),
    CarColorway(
      'Mustard Brick',
      {
        'paint': 0xFFD8A21E,
        'paint2': 0xFF8C3A26,
        'accent': 0xFFF4ECD2,
        'trim': 0xFF202226,
        'rim': 0xFFF4F1E6,
        'caliper': 0xFF202226,
        'interior': 0xFF5C4038,
        'seat': 0xFF6E3A26,
        'seat2': 0xFFD8A21E,
        'seat3': 0xFF1E8C8A,
      },
      parts: {
        'paintFinish': 'solid',
        'twoTone': 'halves',
        'trimStyle': 'chrome',
      },
    ),
    CarColorway(
      'Primer Racer',
      {
        'paint': 0xFF8E8C88,
        'paint2': 0xFF2A2C30,
        'accent': 0xFFF26A1E,
        'trim': 0xFF202226,
        'rim': 0xFFB0782E,
        'caliper': 0xFFF26A1E,
        'interior': 0xFF2E2A30,
        'seat': 0xFF2A2C30,
        'seat2': 0xFFF26A1E,
        'seat3': 0xFFF4F1E6,
      },
      parts: {'paintFinish': 'primer', 'twoTone': 'roof'},
    ),
    CarColorway(
      'Lilac Lime',
      {
        'paint': 0xFFB8A2E0,
        'paint2': 0xFFB6E04A,
        'accent': 0xFFB6E04A,
        'trim': 0xFF2A2440,
        'rim': 0xFFB6E04A,
        'caliper': 0xFF2A2440,
        'interior': 0xFF3A3050,
        'seat': 0xFF2A2440,
        'seat2': 0xFFB8A2E0,
        'seat3': 0xFFB6E04A,
      },
      parts: {'paintFinish': 'matte', 'twoTone': 'sills', 'trimStyle': 'body'},
    ),
    CarColorway(
      'Midnight Cherry',
      {
        'paint': 0xFF9C1430,
        'paint2': 0xFF16161A,
        'accent': 0xFFD8B04A,
        'trim': 0xFF202226,
        'rim': 0xFFD8B04A,
        'caliper': 0xFFD8B04A,
        'interior': 0xFF4A1C22,
        'seat': 0xFF2A1418,
        'seat2': 0xFFB89048,
        'seat3': 0xFF9C1430,
      },
      parts: {
        'paintFinish': 'candy',
        'twoTone': 'roofSills',
        'trimStyle': 'chrome',
      },
    ),
    CarColorway(
      'Seafoam Coral',
      {
        'paint': 0xFF9EDFC8,
        'paint2': 0xFFF07C6C,
        'accent': 0xFFF07C6C,
        'trim': 0xFF202226,
        'rim': 0xFFF4F1E6,
        'caliper': 0xFFF07C6C,
        'interior': 0xFF8C4A44,
        'seat': 0xFFE8DCC8,
        'seat2': 0xFFF07C6C,
        'seat3': 0xFF2E4A8C,
      },
      parts: {'paintFinish': 'solid', 'twoTone': 'roof', 'trimStyle': 'chrome'},
    ),
    CarColorway(
      'Tricolour',
      {
        'paint': 0xFFF2F0EA,
        'paint2': 0xFF2240B0,
        'accent': 0xFFD8302C,
        'trim': 0xFF1D2B5C,
        'rim': 0xFFF4F1E6,
        'caliper': 0xFFD8302C,
        'interior': 0xFF26304A,
        'seat': 0xFF26304A,
        'seat2': 0xFFD8302C,
        'seat3': 0xFFF2F0EA,
      },
      parts: {'paintFinish': 'pearl', 'twoTone': 'halves'},
    ),
    CarColorway(
      'Olive Tangerine',
      {
        'paint': 0xFF6E7438,
        'paint2': 0xFFE8742A,
        'accent': 0xFFE8742A,
        'trim': 0xFF202226,
        'rim': 0xFF202226,
        'caliper': 0xFFE8742A,
        'interior': 0xFF3A3A2E,
        'seat': 0xFF4A4A30,
        'seat2': 0xFFE8742A,
        'seat3': 0xFFF2D640,
      },
      parts: {'paintFinish': 'satin', 'twoTone': 'sills'},
    ),
    CarColorway(
      'Showroom White',
      {
        'paint': 0xFFF0F0EC,
        'paint2': 0xFF2A2C30,
        'accent': 0xFFC8302C,
        'trim': 0xFF202226,
        'rim': 0xFFC4C8CC,
        'caliper': 0xFFC8302C,
        'interior': 0xFF4A4C50,
        'seat': 0xFF54565C,
        'seat2': 0xFF777A82,
        'seat3': 0xFFB8BCC0,
      },
      parts: {
        'paintFinish': 'solid',
        'twoTone': 'sills',
        'trimStyle': 'plastic',
      },
      faithful: true,
    ),
  ];

  /// The colourways offered for the body [bodyId]: its own where it has
  /// them, else the generic set.
  static List<CarColorway> colorwaysFor(String bodyId) =>
      bodyId == 'hotHatch' ? hatchColorways : colorways;

  static CarSlot? slot(String id) {
    for (final s in slots) {
      if (s.id == id) return s;
    }
    return null;
  }

  static CarChannel? channel(String id) {
    for (final c in channels) {
      if (c.id == id) return c;
    }
    return null;
  }

  /// What a new car starts as.
  static CarDesign get start => repair(
    CarDesign(name: carBodies.first.label, parts: {'body': carBodies.first.id}),
  );

  /// One ready-made car per body, each in a colourway.
  static List<CarDesign> get presets => [
    for (final (i, b) in carBodies.indexed)
      repair(
        colorwaysFor(b.id)[i % colorwaysFor(b.id).length].applyTo(
          CarDesign(name: b.label, parts: {'body': b.id}),
        ),
      ),
  ];

  static final _mounts = <String, CarMounts>{};

  /// The mounts [b] publishes (right-hand drive; the drive side moves
  /// only the cabin).
  static CarMounts mountsOf(CarBody b) =>
      _mounts[b.id] ??= mountsFor(b, Drive.rhd);

  /// Why [o] cannot go on [b] in words (null: it fits).
  static String? fitProblem(CarOption o, CarBody b) {
    if (o.bodies.isNotEmpty && !o.bodies.contains(b.id)) {
      return 'Not made for the ${b.label}';
    }
    final m = mountsOf(b);
    for (final k in o.needs) {
      if (!m.has(k)) return 'Needs ${mountNeed(k)}';
    }
    return o.fit?.call(m);
  }

  /// [d]'s front and rear kit choices.
  static KitSpec kitOf(CarDesign d) => KitSpec.of(d);

  /// The body [d] is built on.
  /// Whether [d]'s bonnet scoop stands on its roof (a body without a
  /// bonnet).
  static bool _scoopOnRoof(CarDesign d) =>
      BonnetStyle.of(d) == BonnetStyle.scoop &&
      !hasBonnetPanel(mountsOf(bodyOf(d)));

  static CarBody bodyOf(CarDesign d) => carBody(d.body) ?? carBodies.first;

  /// The pictures a car's design may carry ([CarDesign.pictures]):
  /// 'wrap', the character on its itasha wrap (paint/wrap.dart).
  static const pictureIds = ['wrap'];

  /// What is wrong with [d] in words (empty: it can be built). A slot or
  /// colour left out is fine (it is built with the slot's start); one
  /// that does not exist, or a part that does not fit the body, is not.
  static List<String> validate(CarDesign d) {
    final out = <String>[];
    final body = bodyOf(d);
    for (final e in d.parts.entries) {
      final s = slot(e.key);
      if (s == null) {
        out.add('A car has no part "${e.key}"');
        continue;
      }
      final o = s.option(e.value);
      if (o == null) {
        out.add('Unknown ${s.label.toLowerCase()}: ${e.value}');
      } else if (fitProblem(o, body) case final why?) {
        out.add('${o.label} on the ${body.label}: $why');
      } else if (comboProblem(d, o) case final why?) {
        out.add('${o.label}: $why');
      }
    }
    for (final p in wheelFit(d)) {
      out.add('Wheels on the ${body.label}: ${p.message}');
    }
    for (final e in d.colors.entries) {
      if (channel(e.key) == null) {
        out.add('A car has no colour "${e.key}"');
      } else if ((e.value >> 24) & 255 != 255) {
        out.add('The colour "${e.key}" must be solid');
      }
    }
    for (final e in d.texts.entries) {
      final t = text(e.key);
      if (t == null) {
        out.add('A car has no words "${e.key}"');
      } else if (t.clean(e.value) != e.value) {
        out.add('The ${t.label.toLowerCase()} cannot read "${e.value}"');
      }
    }
    for (final id in d.pictures.keys) {
      if (!pictureIds.contains(id)) out.add('A car has no picture "$id"');
    }
    out.addAll(damageProblems(d, body.id));
    out.addAll(tyreProblems(d));
    return out;
  }

  /// [d] made buildable and complete: every slot and colour filled in,
  /// anything that does not exist or does not fit the body swapped for
  /// the first option that does, unknown keys dropped.
  static CarDesign repair(CarDesign d) {
    final body = bodyOf(d);
    final parts = <String, String>{};
    for (final s in slots) {
      if (s.id == 'body') {
        parts['body'] = body.id;
        continue;
      }
      final v = s.option(s.valueIn(d))!;
      parts[s.id] = fitProblem(v, body) == null
          ? v.id
          : s.options.firstWhere((o) => fitProblem(o, body) == null).id;
    }
    // What does not go with the other choices (a harness without the
    // racing buckets): the first option that does.
    // (Again while anything changes: a grille that shows an intercooler
    // goes when the intercooler does.)
    for (var round = 0, changed = true; changed && round < 6; round++) {
      changed = false;
      for (final s in slots) {
        final now = CarDesign(parts: parts);
        final v = s.option(parts[s.id]!)!;
        if (comboProblem(now, v) == null) continue;
        parts[s.id] = s.options
            .firstWhere(
              (o) =>
                  fitProblem(o, body) == null && comboProblem(now, o) == null,
            )
            .id;
        changed = true;
      }
    }
    return _fitWheels(
      CarDesign(
        name: d.name,
        parts: parts,
        colors: {for (final c in channels) c.id: c.valueIn(d)},
        texts: {for (final t in texts) t.id: t.valueIn(d)},
        // (Its exhaust takes damage only while it wears one.)
        damage: repairDamage(d.copyWith(parts: parts), body.id),
        tyres: repairTyres(d),
        lighting: d.lighting,
        pictures: {
          for (final e in d.pictures.entries)
            if (pictureIds.contains(e.key)) e.key: e.value,
        },
      ),
    );
  }

  /// [d]'s wheels resolved on its body.
  static WheelSpec wheelsOf(CarDesign d) => WheelSpec.of(d, bodyOf(d));

  /// Why [d]'s wheels do not fit its body's arches (empty: they do).
  /// Overfenders make the arches wider: a wheel may stand that much
  /// further out.
  static List<WheelProblem> wheelFit(CarDesign d) {
    final flares = Overfenders.of(d);
    final w = wheelsOf(d);
    return wheelProblems(
      w,
      mountsOf(bodyOf(d)).arches,
      widen: flares.widen,
      widest: Overfenders.values.every((o) => o.widen <= flares.widen),
      sill: bodyOf(d).clearance,
    );
  }

  /// Why choosing [option] in the wheel slot [slot] would not fit [d]'s
  /// body with the rest of [d]'s wheels (null: it fits). The creator
  /// greys such an option out with this reason.
  static String? wheelProblem(CarDesign d, String slot, String option) {
    final p = wheelFit(d.withPart(slot, option));
    return p.isEmpty ? null : p.first.message;
  }

  /// The slots that can cure each kind of wheel problem, in the order
  /// they are tried.
  static const _cures = {
    'tall': [
      WheelSlots.height,
      WheelSlots.size,
      WheelSlots.ride,
      WheelSlots.tyre,
    ],
    'poke': [WheelSlots.offset, WheelSlots.width, WheelSlots.camber],
    'inner': [WheelSlots.camber, WheelSlots.offset, WheelSlots.width],
    'lock': [
      WheelSlots.offset,
      WheelSlots.width,
      WheelSlots.ride,
      WheelSlots.height,
      WheelSlots.size,
      WheelSlots.tyre,
      WheelSlots.camber,
    ],
    'brakes': [WheelSlots.brakes, WheelSlots.size, WheelSlots.rim],
  };

  /// How far [id] is from [d]'s choice in the slot [s]: wheel sizes,
  /// widths, offsets, camber and ride heights by how much they change;
  /// brakes by their place in the list; rims and tyres stock first, then
  /// by their place.
  static double _distance(CarDesign d, CarSlot s, String id) {
    final body = bodyOf(d);
    double v(String o) {
      final w = WheelSpec.of(d.withPart(s.id, o), body);
      return switch (s.id) {
        WheelSlots.size => w.inch.toDouble(),
        WheelSlots.width => w.width * 1000,
        WheelSlots.offset => w.offset * 1000,
        WheelSlots.ride => w.ride * 1000,
        WheelSlots.height => w.radius * 1000,
        WheelSlots.camber => w.camber * 180 / math.pi,
        _ => s.options.indexWhere((x) => x.id == o).toDouble(),
      };
    }

    final numeric = s.id != WheelSlots.rim && s.id != WheelSlots.tyre;
    final now = s.valueIn(d);
    if (!numeric && id == s.start) return id == now ? 0 : 0.5;
    // (Equally near: the smaller first.)
    return (v(id) - v(now)).abs() * 2 + (v(id) < v(now) ? 0 : 1) + 1;
  }

  static double _over(List<WheelProblem> p) => p.fold(0.0, (a, b) => a + b.by);

  /// [d] with wheels that fit: for each problem, the nearest choice (the
  /// largest wheel that fits, the least change of offset...) of the
  /// slots that can cure it; stock wheels if nothing else does.
  static CarDesign _fitWheels(CarDesign d) {
    var out = d;
    for (var round = 0; round < 8; round++) {
      final problems = wheelFit(out);
      if (problems.isEmpty) return out;
      final first = problems.first;
      CarDesign? best;
      var bestOver = _over(problems);
      for (final id in _cures[first.kind]!) {
        final s = slot(id)!;
        final options = [...s.options]
          ..sort(
            (a, b) =>
                _distance(out, s, a.id).compareTo(_distance(out, s, b.id)),
          );
        for (final o in options) {
          // (Never sky high to make room for a wheel: that is asked for.)
          if (o.rare) continue;
          final t = out.withPart(id, o.id);
          final p = wheelFit(t);
          final cured = !p.any((x) => x.kind == first.kind);
          if (cured && _over(p) < bestOver) {
            best = t;
            bestOver = _over(p);
            break;
          }
        }
        if (best != null) break;
      }
      if (best == null) break;
      out = best;
    }
    if (wheelFit(out).isEmpty) return out;
    // Stock wheels fit every body.
    return out.copyWith(
      parts: {
        ...out.parts,
        for (final s in wheelSlots)
          if (s.id != WheelSlots.rim && s.id != WheelSlots.finish)
            s.id: s.start,
      },
    );
  }

  /// [d] with the choices and colours of [area] (a [CarArea.id], or
  /// null: everything but the [CarSlot.keep] slots) picked at random; the
  /// same for the same [seed]. Only options that fit the body and go with
  /// the choices already made are picked.
  static CarDesign shuffle(CarDesign d, String? area, int seed) {
    final r = math.Random(seed);
    var out = repair(d);
    for (final s in slots) {
      if (area == null ? s.keep : s.area != area) continue;
      final body = bodyOf(out);
      // (What goes with the choices made so far; the engine's slots
      // are picked first.)
      final pool = [
        for (final o in s.options)
          if (!(area == null && o.rare) &&
              fitProblem(o, body) == null &&
              comboProblem(out, o) == null)
            o,
      ];
      // (A sparse slot: left at its start half the time.)
      final pick = pool[r.nextInt(pool.length)].id;
      out = s.setIn(out, s.sparse && r.nextBool() ? pool.first.id : pick);
    }
    if (area == null || area == 'livery') {
      // A made-up plate and a number.
      int n(int max) => r.nextInt(max);
      out = out.copyWith(
        texts: {
          ...out.texts,
          CarTexts.plate: '${n(10)}${n(10)}-${n(10)}${n(10)}',
          CarTexts.number: '${1 + n(99)}',
        },
      );
    }
    if (area == null || channels.any((c) => c.area == area)) {
      final colors = {...out.colors};
      for (final c in channels) {
        // (Everything: not the weapons' or the armour's, left alone.)
        if (area == null
            ? c.area == 'weapons' || c.area == 'armour'
            : c.area != area) {
          continue;
        }
        colors[c.id] = c.swatches[r.nextInt(c.swatches.length)];
      }
      out = out.copyWith(colors: colors);
      // Half the time a whole colourway instead.
      if ((area == null || area == 'paint') && r.nextBool()) {
        final ways = colorwaysFor(out.body);
        out = ways[r.nextInt(ways.length)].applyTo(out);
      }
    }
    return repair(out);
  }
}
