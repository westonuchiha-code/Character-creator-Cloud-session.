import 'package:car_kit/acts.dart' show carActs;
import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart' show FacetLook;
import 'package:material_ui/material_ui.dart';

import '../rows.dart';
import 'car_controller.dart';
import 'car_render.dart';

/// What a car page needs: the car, how to change it, the look its
/// pictures are drawn in and what draws them, the night preview, how
/// the taxi and patrol lamps show, and a way to type the words on the
/// car.
class CarCtx {
  CarCtx(
    this.controller,
    this.look,
    this.thumbs, {
    this.night = false,
    this.onNight,
    this.service = const CarServiceShow(),
    this.onService,
    this.windows = const {},
    this.onWindows,
    this.act,
    this.onAct,
    this.typeText,
    this.pickPicture,
  });
  final CarController controller;
  final FacetLook look;
  final CarThumbs thumbs;
  final bool night;
  final ValueChanged<bool>? onNight;
  final CarServiceShow service;
  final ValueChanged<CarServiceShow>? onService;

  /// How far down each side window is shown (by its part, 'window.door.right':
  /// 0 shut to 1 down; none: shut), and a way to set them.
  final Map<String, double> windows;
  final ValueChanged<Map<String, double>>? onWindows;

  /// The feeling or status effect playing (its name; null: none), and a
  /// way to play another.
  final String? act;
  final ValueChanged<String?>? onAct;

  /// Asks for the words of [t] (null: nothing typed).
  final Future<String?> Function(BuildContext context, CarText t)? typeText;

  /// Asks for a picture for the car: a saved character's portrait
  /// ([character]) or a picture from the Locker (null: none picked).
  final Future<CarPicture?> Function(
    BuildContext context, {
    required bool character,
  })?
  pickPicture;

  CarDesign get d => controller.design;
  void set(CarDesign next, {String? group}) =>
      controller.set(next, group: group);
}

/// One page of a category: its name, the view the camera goes to (see
/// [carShotOf]: the Engine page's opens the bonnet, the Interior's the
/// doors), its rows.
class CarPage {
  const CarPage(this.label, this.view, this.rows);
  final String label, view;
  final List<PageRow> Function(CarCtx ctx) rows;
}

/// A category of the top bar, with its pages; [areas]: the car_kit areas
/// "shuffle" changes here.
class CarCategory {
  const CarCategory(this.id, this.label, this.icon, this.pages, this.areas);
  final String id, label;
  final IconData icon;
  final List<CarPage> pages;
  final List<String> areas;
}

/// The Car Creator's categories: one per group of car_kit's parts.
final List<CarCategory> carCategories = [
  CarCategory(
    'body',
    'Body',
    Icons.directions_car_filled_outlined,
    [
      CarPage(
        'Body',
        'side',
        (c) => [
          ?_slot(c, 'body', 'full'),
          ?_slot(c, 'drive', 'cabin@doors'),
          if (!modelledBodies.containsKey(c.d.body))
            NoteRow('This body is a grey box at its true size for now.'),
        ],
      ),
      const CarPage('Windows', 'side', _windows),
      CarPage(
        'Top & back',
        'full',
        (c) => [?_slot(c, 'top', 'full'), ?_slot(c, 'rearDoors', 'back')],
      ),
    ],
    const ['body'],
  ),
  CarCategory(
    'wheels',
    'Wheels',
    Icons.trip_origin,
    [
      CarPage(
        'Rims',
        'wheel',
        (c) => [
          ?_slot(c, 'rim', 'wheel'),
          ?_slot(c, 'rimFinish', 'wheel'),
          ..._colours(c, const ['rim']),
          if (carColourShows(c.d, 'rimRear')) ?_slot(c, 'rimRear', 'wheel'),
          if (RimSplit.of(c.d) == RimSplit.own)
            ..._colours(c, const ['rimRear']),
          if (Wear.of(c.d) == Wear.barnFind && carColourShows(c.d, 'rimRear'))
            NoteRow(
              'A barn find\'s wheels all wear the front rims\' colour, '
              'under the rust.',
            ),
          if (WheelSpec.of(c.d, CarKit.bodyOf(c.d)).rim.open) ...[
            ?_slot(c, 'brakes', 'wheel'),
            ..._colours(c, const ['caliper']),
          ] else
            NoteRow(
              'These rims cover the brakes: pick one with open spokes to '
              'choose them.',
            ),
        ],
      ),
      CarPage(
        'Fitment',
        'side',
        (c) => [
          ?_slot(c, 'tyre', 'wheel'),
          ?_slot(c, 'wheelSize', 'side'),
          ?_slot(c, 'tyreWidth', 'front'),
          ?_slot(c, 'tyreHeight', 'side'),
          ?_slot(c, 'offset', 'front'),
          ?_slot(c, 'camber', 'front'),
          ?_slot(c, 'ride', 'side'),
          if (carColourShows(c.d, 'suspension'))
            ..._colours(c, const ['suspension']),
        ],
      ),
    ],
    const ['wheels'],
  ),
  CarCategory(
    'paint',
    'Paint',
    Icons.palette_outlined,
    [
      const CarPage('Colourway', 'full', _colourway),
      CarPage(
        'Finish',
        'full',
        (c) => [
          ?_slot(c, 'paintFinish', 'full'),
          ?_slot(c, 'twoTone', 'full'),
          if (carColourShows(c.d, 'paint2')) ?_slot(c, 'finish2', 'full'),
          ?_paint2Note(c),
          ?_slot(c, 'trimStyle', 'full'),
        ],
      ),
      CarPage(
        'Pattern',
        'full',
        (c) => [
          ?_slot(c, 'pattern', 'full'),
          ..._colours(c, const ['pattern1', 'pattern2']),
          // (A show paint job is painted over the whole car.)
          if (Livery.of(c.d).job)
            NoteRow('The paint job goes over the pattern and may hide it.'),
        ],
      ),
      CarPage(
        'Colours',
        'full',
        (c) => [
          ..._colours(c, const [
            'paint',
            'paint2',
            'paintShift',
            'accent',
            'trim',
            'interior',
          ]),
          ?_paint2Note(c),
          ?_slot(c, 'windowTint', 'side'),
        ],
      ),
    ],
    const ['paint'],
  ),
  CarCategory(
    'front',
    'Front',
    Icons.arrow_upward,
    [
      CarPage(
        'Front',
        'front',
        (c) => [
          ?_slot(c, 'bumperF', 'front'),
          ?_slot(c, 'grille', 'front'),
          ?_slot(c, 'towHook', 'front'),
          ?_slot(c, 'chin', 'front'),
          ?_slot(c, 'canards', 'front'),
          ?_slot(c, 'oilCooler', 'front'),
          ?_slot(c, 'noseSpare', 'front'),
        ],
      ),
    ],
    const ['front'],
  ),
  CarCategory(
    'rear',
    'Rear',
    Icons.arrow_downward,
    [
      CarPage(
        'Rear',
        'back',
        (c) => [
          ?_slot(c, 'bumperR', 'back'),
          ?_slot(c, 'exhaust', 'back'),
          if (KitSpec.of(c.d).exhaust.custom &&
              !EngineSpec.of(c.d).engine.isElectric)
            ?_slot(c, 'pipeFinish', 'back')
          else
            NoteRow('Pipe finishes are for the show exhausts.'),
        ],
      ),
    ],
    const ['rear'],
  ),
  CarCategory(
    'aero',
    'Aero',
    Icons.air,
    [
      CarPage(
        'Sides',
        'side',
        (c) => [
          ?_slot(c, 'skirts', 'side'),
          ?_slot(c, 'overfenders', 'full'),
          ?_slot(c, 'mudFlaps', 'side'),
          ?_slot(c, 'sideMoulding', 'side'),
          ?_slot(c, 'sidePanels', 'side'),
          ?_slot(c, 'mirrors', 'full'),
          ?_slot(c, 'visors', 'side'),
        ],
      ),
      CarPage(
        'Aero',
        'full',
        (c) => [
          ?_slot(c, 'bonnet', 'full'),
          ?_slot(c, 'wing', 'back'),
          ?_slot(c, 'louvres', 'back'),
          if (carAeroFinishShows(c.d))
            ?_slot(c, 'aeroFinish', 'full')
          else
            NoteRow(
              'Aero finish (body colour, black or carbon) shows once it '
              'wears a wing, a bonnet part, flares or another aero part.',
            ),
        ],
      ),
      CarPage(
        'Roof',
        'full',
        (c) => [
          ?_slot(c, 'roofRack', 'full'),
          ?_slot(c, 'snorkel', 'full'),
          ?_slot(c, 'roofShow', 'full'),
          ?_slot(c, 'roofPoles', 'full'),
          ?_slot(c, 'roofLoad', 'full'),
          ?_slot(c, 'sunVisor', 'front'),
        ],
      ),
    ],
    const ['sides', 'aero', 'roof'],
  ),
  // A show truck's add-ons, a working truck's
  // guard frame, the bed parts (EXPORTS.md, Cars).
  CarCategory(
    'special',
    'Special',
    Icons.auto_awesome_outlined,
    [
      CarPage(
        'Show and work',
        'full',
        (c) => [
          ?_slot(c, 'sideLouvres', 'side'),
          ?_slot(c, 'aerial', 'full'),
          ?_slot(c, 'artPanel', 'side'),
          ?_slot(c, 'topper', 'full'),
          _text(c, SignTopper.text),
          ?_slot(c, 'decor', 'full'),
          ?_slot(c, 'cabGuard', 'full'),
        ],
      ),
      // Side tool boxes, a bed rack, a hard cover, a gull-wing work box:
      // on a truck's bed, or a car's boot or roof's back.
      CarPage('Bed parts', 'full', (c) => [?_slot(c, 'bedTop', 'full')]),
    ],
    const ['special'],
  ),
  // Plates, mesh, bars, a ram, studs (EXPORTS.md, Cars: Armour).
  CarCategory(
    'armour',
    'Armour',
    Icons.shield_outlined,
    [
      CarPage(
        'Sets',
        'full',
        (c) => [
          NoteRow(
            'A set fills every row of the Armour pages; change any of them '
            'after.',
          ),
          for (final v in armourSets)
            ActionRow(
              v.label,
              id: 'armour:set:${v.id}',
              icon: Icons.shield_outlined,
              value: 'Grade ${v.grade}',
              help: v.note,
              run: (_) => c.set(v.applyTo(c.d), group: 'armour set'),
            ),
          ActionRow(
            'Take all armour off',
            id: 'armour:set:none',
            icon: Icons.remove_moderator_outlined,
            enabled: !ArmourSpec.of(c.d).isEmpty,
            run: (_) => c.set(
              c.d.copyWith(
                parts: {
                  ...c.d.parts,
                  for (final s in armourSlots)
                    if (s.options.first.id == 'none') s.id: 'none',
                },
              ),
              group: 'armour set',
            ),
          ),
        ],
      ),
      CarPage(
        'Panels',
        'full',
        (c) => [
          ?_slot(c, 'armourDoors', 'side'),
          ?_slot(c, 'armourBonnet', 'front'),
          if (BonnetArmour.of(c.d) == BonnetArmour.shields)
            ?_slot(c, 'armourArms', 'front'),
          ?_slot(c, 'armourBumpers', 'full'),
          ?_slot(c, 'armourRam', 'front'),
          ?_slot(c, 'armourTyres', 'side'),
          ?_slot(c, 'armourWheels', 'side'),
        ],
      ),
      CarPage(
        'Windows',
        'full',
        (c) => [
          ?_slot(c, 'armourScreen', 'front'),
          ?_slot(c, 'armourSides', 'side'),
          ?_slot(c, 'armourRear', 'back'),
        ],
      ),
      CarPage(
        'Materials',
        'full',
        (c) => [
          // (Only what shows: each piece's own once it is fitted.)
          if (armourMetalSlots.keys.any(ArmourSpec.of(c.d).has)) ...[
            ?_slot(c, 'armourFinish', 'full'),
            ?_slot(c, 'armourTrim', 'full'),
            ?_slot(c, 'armourColour', 'full'),
            ..._colours(c, const [armourColourChannel]),
            for (final id in armourMetalSlots.keys)
              if (ArmourSpec.of(c.d).has(id)) ?_slot(c, id, 'full'),
          ] else
            NoteRow('Put some armour on first: a set, or a panel.'),
        ],
      ),
    ],
    const ['armour'],
  ),
  // A taxi's sign and meter, a patrol car's lights; the doors' crest
  // (EXPORTS.md, Cars: Taxi and patrol parts).
  CarCategory(
    'service',
    'Taxi & patrol',
    Icons.local_taxi_outlined,
    [
      CarPage(
        'Parts',
        'full',
        (c) => [
          ?_slot(c, 'roofSign', 'full'),
          ..._colours(c, const ['sign', 'signMark', 'beacon', 'beacon2']),
          ?_slot(c, 'doorCrest', 'side'),
          if (RaceNumber.of(c.d) != RaceNumber.none)
            NoteRow('The race number has the crest\'s place on the doors.'),
          ?_slot(c, 'fareMeter', 'cabin@doors'),
        ],
      ),
      CarPage(
        'Looks',
        'full',
        (c) => [
          _looks(c, 'Taxi looks', taxiLooks, 'looks:taxi'),
          _looks(c, 'Patrol looks', patrolLooks, 'looks:patrol'),
        ],
      ),
      const CarPage('Lamps', 'full', _serviceLamps),
    ],
    const ['service'],
  ),
  CarCategory(
    'lights',
    'Lights',
    Icons.highlight_outlined,
    [
      CarPage(
        'Lamps',
        'front@lit',
        (c) => [
          _night(c),
          ?_slot(c, 'headlights', 'front@lit'),
          ?_slot(c, 'cornerLamps', 'front@lit'),
          if (const {
            'overrider',
            'wideMouth',
            'steelBar',
            'micro',
          }.contains(c.d.parts['bumperF']))
            NoteRow(
              'A bumper with no flat corner (a wide mouth, overriders, some '
              'bars) has no place for bumper indicators: they are left off.',
            ),
          ?_slot(c, 'dayLights', 'front@lit'),
          ?_slot(c, 'noseStrip', 'front@lit'),
          ?_slot(c, 'lightCovers', 'front@lit'),
          ?_slot(c, 'fogLamps', 'front@lit'),
          ?_slot(c, 'taillights', 'back@lit'),
          ?_slot(c, 'rearBar', 'back@lit'),
        ],
      ),
      CarPage(
        'Glow',
        'side@lit',
        (c) => [
          _night(c),
          ?_slot(c, 'underglow', 'side@lit'),
          ?_slot(c, 'dashGlow', 'cabin@doors'),
          ..._colours(c, const ['glow']),
        ],
      ),
    ],
    const ['lights'],
  ),
  CarCategory(
    'interior',
    'Interior',
    Icons.event_seat_outlined,
    [
      CarPage(
        'Seats',
        'cabin@doors',
        (c) => [
          ?_slot(c, 'seats', 'cabin@doors'),
          ?_slot(c, 'seatCover', 'cabin@doors'),
          ?_slot(c, 'seatSides', 'cabin@doors'),
          ..._colours(c, const ['seat', 'seat2', 'seat3']),
          ?_slot(c, 'harness', 'cabin@doors'),
          ?_slot(c, 'rearCabin', 'cabin@doors'),
        ],
      ),
      CarPage(
        'Cabin',
        'cabin@doors',
        (c) => [
          ?_slot(c, 'steering', 'cabin@doors'),
          ?_slot(c, 'shifter', 'cabin@doors'),
          ?_slot(c, 'shiftKnob', 'cabin@doors'),
          ?_slot(c, 'dash', 'cabin@doors'),
          ?_slot(c, 'mats', 'cabin@doors'),
          ?_slot(c, 'ornament', 'cabin@doors'),
          ?_slot(c, 'curtains', 'cabin@doors'),
          ..._colours(c, const ['curtain']),
          ?_slot(c, 'rollCage', 'cabin@doors'),
        ],
      ),
      // How worn the inside is (EXPORTS.md, Cars: Interior condition).
      CarPage(
        'Condition',
        'cabin@doors',
        (c) => [
          ?_slot(c, 'interiorWear', 'cabin@doors'),
          ?_slot(c, 'bloodInside', 'cabin@doors'),
          ?_slot(c, 'mudInside', 'cabin@doors'),
        ],
      ),
      CarPage(
        'Back',
        'load@back',
        (c) => [
          ?_slot(c, 'backFit', 'load@back'),
          ..._colours(c, const ['back', 'back2']),
          if (!carColourShows(c.d, 'back') && !carColourShows(c.d, 'back2'))
            NoteRow('Nothing in the back wears a colour of yours yet.'),
        ],
      ),
    ],
    const ['interior'],
  ),
  CarCategory(
    'engine',
    'Engine',
    Icons.settings_outlined,
    [
      CarPage(
        'Engine',
        'engine@bay',
        (c) => [
          ?_slot(c, 'engineView', 'engine@bay'),
          ?_slot(c, 'engine', 'engine@bay'),
          if (BayView.of(c.d).isPicture)
            NoteRow(
              'The bay shows a picture. These are kept with the car; pick '
              '${BayView.model.label} above to see them.',
            ),
          ?_slot(c, 'intake', 'engine@bay'),
          ?_slot(c, 'intercooler', 'engine@bay'),
          ?_slot(c, 'strutBrace', 'engine@bay'),
          ?_slot(c, 'battery', 'engine@bay'),
          ?_slot(c, 'radiator', 'engine@bay'),
          ..._colours(c, const ['camCover', 'plugLeads']),
        ],
      ),
      CarPage(
        'Under',
        'under',
        (c) => [
          ?_slot(c, 'skidPlates', 'under'),
          ?_slot(c, 'spareWheel', 'under'),
        ],
      ),
    ],
    const ['engine', 'under'],
  ),
  CarCategory(
    'livery',
    'Livery',
    Icons.brush_outlined,
    [
      CarPage(
        'Livery',
        'side',
        (c) => [
          ?_slot(c, 'livery', 'full'),
          _looks(c, 'Paint jobs', paintJobLooks, 'looks:paint'),
          ..._colours(c, const ['livery1', 'livery2', 'livery3']),
          ?_slot(c, 'number', 'side'),
          _text(c, CarTexts.number),
          if (RaceNumber.of(c.d) != RaceNumber.none)
            ?_slot(c, 'numberTop', 'full'),
          ..._colours(c, const ['number1', 'number2']),
          if (Livery.of(c.d) != Livery.none &&
              WrapStyle.of(c.d) != WrapStyle.none)
            NoteRow('The wrap goes over the livery and may hide it.'),
        ],
      ),
      CarPage(
        'Wrap',
        'side',
        (c) => [
          ?_slot(c, 'wrap', 'side'),
          ..._colours(c, const ['wrap1', 'wrap2']),
          _wrapPicture(c, character: true),
          _wrapPicture(c, character: false),
          if (c.d.pictures.containsKey(WrapStyle.pictureId))
            ActionRow(
              'Take the picture off',
              id: 'wrap:clear',
              icon: Icons.hide_image_outlined,
              run: (_) => c.set(
                c.d.withPicture(WrapStyle.pictureId, null),
                group: 'wrap picture',
              ),
            ),
        ],
      ),
      CarPage(
        'Lettering',
        'side',
        (c) => [
          ?_slot(c, 'script', 'side'),
          _text(c, CarTexts.script),
          ?_slot(c, 'signwriting', 'side'),
          _text(c, CarTexts.signName),
          _text(c, CarTexts.signLine),
          ..._colours(c, const ['lettering1', 'lettering2']),
        ],
      ),
      CarPage(
        'Stickers',
        'full',
        (c) => [
          ?_slot(c, 'stickerDoor', 'side'),
          ?_slot(c, 'stickerQuarter', 'side'),
          ?_slot(c, 'stickerBonnet', 'full'),
          if (RaceNumber.of(c.d) != RaceNumber.none &&
              NumberTop.of(c.d).onBonnet)
            NoteRow('The race number has the sticker\'s place on the bonnet.'),
          ?_slot(c, 'stickerWindow', 'side'),
          ?_slot(c, 'stickerRear', 'back'),
        ],
      ),
      CarPage(
        'Plates',
        'back',
        (c) => [
          ?_slot(c, 'plate', 'back'),
          _text(c, CarTexts.plate),
          ?_slot(c, 'plateFront', 'front'),
          ?_slot(c, 'banner', 'front'),
          _text(c, CarTexts.banner),
        ],
      ),
      CarPage(
        'Wear',
        'full',
        (c) => [?_slot(c, 'wear', 'full'), ?_slot(c, 'dirt', 'full')],
      ),
    ],
    const ['livery'],
  ),
  CarCategory(
    'damage',
    'Damage',
    Icons.car_crash_outlined,
    [
      CarPage(
        'Panels',
        'full',
        (c) => [
          _wholeDamage(c),
          for (final p in damagePartsFor(c.d))
            if (!_glassOrLamp(p)) _damage(c, p),
        ],
      ),
      CarPage(
        'Glass & lights',
        'front',
        (c) => [
          for (final p in damagePartsFor(c.d))
            if (_glassOrLamp(p)) _damage(c, p),
        ],
      ),
      // (Popped tyres: each wheel good, flat or on its bare rim.)
      CarPage(
        'Tyres',
        'wheel',
        (c) => [_allTyres(c), for (final w in tyreWheels) _tyre(c, w)],
      ),
      // (On the outside, over everything: blood, mud, paint, snow, bullet holes. One of
      // each can be on at once.)
      CarPage(
        'Blood, mud, paint & snow',
        'full',
        (c) => [
          ?_slot(c, 'blood', 'full'),
          ?_slot(c, 'mud', 'full'),
          ?_slot(c, 'paintSplash', 'full'),
          ..._colours(c, const ['paintSplash']),
          ?_slot(c, 'snow', 'full'),
          ?_slot(c, 'bullets', 'full'),
        ],
      ),
    ],
    const [carDamageArea],
  ),
  CarCategory(carActsCategory, 'Feelings', Icons.mood_outlined, [
    CarPage('Feelings', 'full', (c) => _acts(c, 'Feeling', 'feeling')),
    CarPage('Status effects', 'full', (c) => _acts(c, 'Status', 'status')),
    CarPage('Battle moves', 'full', (c) => _acts(c, 'Move', 'battle')),
    CarPage('Stunts', 'full', (c) => _acts(c, 'Stunt', 'stunt')),
  ], const []),
  CarCategory(
    'weapons',
    'Weapons',
    Icons.gps_fixed,
    [
      CarPage(
        'Weapons',
        'full',
        (c) => [
          ?_slot(c, RoofWeapon.slot, 'full'),
          ?_slot(c, BonnetWeapon.slot, 'full'),
          ?_slot(c, SideWeapon.slot, 'full'),
          if (!WeaponSpec.of(c.d).isEmpty) ...[
            ?_slot(c, WeaponFinish.slot, 'full'),
            ..._colours(c, const [WeaponFinish.channel]),
          ],
        ],
      ),
    ],
    const ['weapons'],
  ),
  CarCategory(
    'derby',
    'Derby',
    Icons.sports_motorsports_outlined,
    [
      CarPage(
        'Derby parts',
        'full',
        (c) => [
          ?_slot(c, BonnetStacks.slot, 'full'),
          ?_slot(c, NumberBoard.slot, 'full'),
          if (NumberBoard.of(c.d) != NumberBoard.none) ...[
            _text(c, CarTexts.number),
            ..._colours(c, const ['number1', 'number2']),
          ],
          ?_slot(c, BonnetChains.slot, 'full'),
        ],
      ),
    ],
    const ['derby'],
  ),
];

// ------------------------------------------------------------ damage

bool _glassOrLamp(DamagePart p) =>
    p.kind == DamageKind.glass ||
    p.kind == DamageKind.headlight ||
    p.kind == DamageKind.taillight;

/// Every part at one stage at once.
ChoiceRow _wholeDamage(CarCtx ctx) {
  final parts = damagePartsFor(ctx.d);
  return _row(
    ctx,
    'Whole car',
    [
      for (final s in DamageStage.values)
        (
          s.label,
          damageAll(ctx.d, s),
          parts.every((p) => damageOf(ctx.d, p.id) == s),
          null,
        ),
    ],
    view: 'full',
    id: 'damage:all',
  );
}

/// One part's stage, seen from where it shows.
ChoiceRow _damage(CarCtx ctx, DamagePart p) => _row(
  ctx,
  p.label,
  [
    for (final s in DamageStage.values)
      (s.label, damagePart(ctx.d, p.id, s), damageOf(ctx.d, p.id) == s, null),
  ],
  view: p.view,
  id: 'damage:${p.id}',
);

// ------------------------------------------------------------ tyres

/// Every tyre at one state at once.
ChoiceRow _allTyres(CarCtx ctx) => _row(
  ctx,
  'All tyres',
  [
    for (final s in TyreState.values)
      (
        s.label,
        withAllTyres(ctx.d, s),
        tyreWheels.every((w) => tyreOf(ctx.d, w) == s),
        null,
      ),
  ],
  view: 'full',
  id: 'tyres:all',
);

/// One wheel's tyre: good, flat or the bare rim, seen from its side.
ChoiceRow _tyre(CarCtx ctx, String wheel) => _row(
  ctx,
  '${tyreWheelLabel(wheel)} tyre',
  [
    for (final s in TyreState.values)
      (s.label, withTyre(ctx.d, wheel, s), tyreOf(ctx.d, wheel) == s, null),
  ],
  view: wheel == 'front.right'
      ? 'wheel'
      : wheel.endsWith('.right')
      ? 'side'
      : 'sideLeft',
  id: 'tyres:$wheel',
);

// ------------------------------------------------------------ helpers

/// A row choosing from [results]: left and right step through them (over
/// the ones that cannot be chosen), A opens a grid of pictures of the car
/// with each one from [view]; a choice that cannot be chosen shows why.
ChoiceRow _row(
  CarCtx ctx,
  String label,
  List<(String, CarDesign, bool, String?)> results, {
  required String view,
  String? id,
  List<String?>? tips,
}) => ChoiceRow(
  label,
  [
    for (final (i, (name, result, on, why)) in results.indexed)
      Choice(
        name,
        selected: on,
        tip: tips?[i],
        blocked: why == null ? null : () => why,
        pick: () => ctx.set(result),
        preview: why != null ? null : () => ctx.controller.startPreview(result),
        picture: () => CarThumb(
          thumbs: ctx.thumbs,
          design: result,
          view: view,
          look: ctx.look,
        ),
      ),
  ],
  id: id,
  endPreview: ctx.controller.endPreview,
);

ChoiceRow? _slot(CarCtx ctx, String id, String view) {
  final slot = CarKit.slot(id);
  if (slot == null) return null;
  final d = ctx.d;
  final on = slot.valueIn(d);
  return _row(
    ctx,
    slot.label,
    [
      for (final o in slot.options)
        (
          o.label,
          slot.setIn(d, o.id),
          o.id == on,
          carOptionProblem(d, slot, o),
        ),
    ],
    tips: [
      for (final o in slot.options)
        o.note.isEmpty ? o.label : '${o.label} – ${o.note}',
    ],
    view: view,
    id: 'part:$id',
  );
}

ColourRow _channel(CarCtx ctx, CarChannel ch) {
  CarDesign with_(int? c) => c == null
      ? ctx.d
      : ctx.d.copyWith(colors: {...ctx.d.colors, ch.id: 0xFF000000 | c});
  return ColourRow(
    ch.label,
    id: 'colour:${ch.id}',
    value: ch.valueIn(ctx.d),
    palette: [for (final c in ch.swatches) ('', c)],
    help: ch.id == 'accent'
        ? 'Straps, bumper bars, knobs, a helmet, signs: some cars wear '
              'nothing in it until you add one.'
        : null,
    onPick: (c) {
      if (c != null) ctx.set(with_(c), group: 'colour ${ch.id}');
    },
    onPreview: (c) => ctx.controller.startPreview(with_(c)),
    endPreview: ctx.controller.endPreview,
  );
}

/// Whether [d] wears the colour [id] anywhere: a livery's colours are
/// offered once there is a livery, the shift colour on a colour shift.
bool carColourShows(CarDesign d, String id) => switch (id) {
  'curtain' => Curtains.of(d) != Curtains.none,
  suspensionColour => CarKit.wheelsOf(d).ride >= liftKitFrom,
  'paintSplash' => const {
    'splats',
    'barrel',
    'left',
    'right',
    'covered',
  }.contains(d.parts['paintSplash']),
  WeaponFinish.channel =>
    WeaponFinish.of(d) == WeaponFinish.painted && !WeaponSpec.of(d).isEmpty,
  'seat3' => const {
    SeatCover.boucle,
    SeatCover.sportCloth,
    SeatCover.tweed,
    SeatCover.tartan,
    SeatCover.zebra,
    SeatCover.harlequin,
    SeatCover.stripes,
    SeatCover.motifs,
  }.contains(SeatCover.of(d)),
  'back' || 'back2' => _backShows(d, id),
  'caliper' => WheelSpec.of(d, CarKit.bodyOf(d)).brakes != Brakes.drum,
  'pattern1' => BodyPattern.of(d).colours >= 1,
  'pattern2' => BodyPattern.of(d).colours >= 2,
  'livery1' => Livery.of(d).colours >= 1,
  'livery2' => Livery.of(d).colours >= 2,
  'livery3' => Livery.of(d).colours >= 3,
  // (The other numbers are black, white or silver.)
  'number1' || 'number2' =>
    NumberBoard.of(d) != NumberBoard.none ||
        const {
          RaceNumber.disc,
          RaceNumber.board,
          RaceNumber.shadowed,
          RaceNumber.sprayed,
        }.contains(RaceNumber.of(d)),
  'wrap1' || 'wrap2' => !const {
    WrapStyle.none,
    WrapStyle.picture,
    WrapStyle.mural,
  }.contains(WrapStyle.of(d)),
  'paint2' => TwoTone.of(d) != TwoTone.mono,
  armourColourChannel =>
    ArmourMetal.of(d, 'armourDoorsMetal').colour != null &&
        !ArmourSpec.of(d).isEmpty,
  'trim' => TrimStyle.of(d) == TrimStyle.plastic,
  // (Chrome, gold and gunmetal are the metal's own colour.)
  'rim' || 'rimRear' => const {
    RimFinish.painted,
    RimFinish.polishedLip,
  }.contains(WheelSpec.of(d, CarKit.bodyOf(d)).finish),
  'lettering1' || 'lettering2' =>
    ScriptStyle.of(d) != ScriptStyle.none || SignStyle.of(d) != SignStyle.none,
  'paintShift' => PaintFinish.of(d) == PaintFinish.shift,
  'sign' || 'signMark' => RoofSign.of(d).isTaxi,
  // (The red lamps on the nose are in the beacons' colours too.)
  'beacon' => RoofSign.of(d).isPatrol || ServiceSpec.of(d).frontLamps,
  'beacon2' => RoofSign.of(d).isBar || ServiceSpec.of(d).frontLamps,
  'glow' => Underglow.of(d) != Underglow.none || DashGlow.of(d) == DashGlow.on,
  _ => true,
};

/// Whether what is in the back wears the colour [id]: in a cabin its
/// lining ('back') and the things; on an open bed the things alone.
bool _backShows(CarDesign d, String id) {
  final f = BackFit.of(d);
  // (Rubbish keeps its own pictures; crates of bottles have no
  // lining behind them.)
  if (const {BackFit.none, BackFit.paper, BackFit.trash}.contains(f)) {
    return false;
  }
  if (f == BackFit.bottleCrates) return id == 'back2';
  if (bedBack(CarKit.mountsOf(CarKit.bodyOf(d))) == null) {
    return id == 'back' || f != BackFit.lined;
  }
  const both = {
    BackFit.bikes,
    BackFit.campKit,
    BackFit.camper,
    BackFit.computers,
    BackFit.shopBox,
    BackFit.skatePile,
  };
  const things = {
    BackFit.atv,
    BackFit.canopy,
    BackFit.crates,
    BackFit.soundWall,
    BackFit.tarp,
    BackFit.tools,
  };
  return both.contains(f) || (id == 'back2' && things.contains(f));
}

/// Whether [d] wears a part made in the aero finish.
bool carAeroFinishShows(CarDesign d) =>
    Wing.of(d) != Wing.none ||
    Louvres.of(d) != Louvres.none ||
    SideLouvres.of(d) != SideLouvres.none ||
    Canards.of(d) != Canards.none ||
    ChinSpoiler.of(d) != ChinSpoiler.none ||
    RoofPoles.of(d) == RoofPoles.flags ||
    SideSkirts.of(d) == SideSkirts.aero ||
    Mirrors.of(d) == Mirrors.aero ||
    !const {BonnetStyle.stock, BonnetStyle.pins}.contains(BonnetStyle.of(d)) ||
    !const {Overfenders.none, Overfenders.offroad}.contains(Overfenders.of(d));

List<PageRow> _colours(CarCtx ctx, List<String> ids) => [
  for (final id in ids)
    if (CarKit.channel(id) case final ch?)
      if (carColourShows(ctx.d, id)) _channel(ctx, ch),
];

/// Whether [d] wears the colourway [w] (its colours and paint choices).
bool carWears(CarDesign d, CarColorway w) =>
    w.colors.entries.every(
      (e) => CarKit.channel(e.key)?.valueIn(d) == (0xFF000000 | e.value),
    ) &&
    w.parts.entries.every((e) => CarKit.slot(e.key)?.valueIn(d) == e.value);

List<PageRow> _colourway(CarCtx ctx) => [
  _row(
    ctx,
    'Colourway',
    [
      for (final w in CarKit.colorwaysFor(ctx.d.body))
        (w.label, w.applyTo(ctx.d), carWears(ctx.d, w), null),
    ],
    view: 'full',
    id: 'colourway',
  ),
  ..._colours(ctx, const ['paint', 'paint2']),
  ?_paint2Note(ctx),
];

/// A show paint job is painted over the whole car, the second colour's
/// part too.
NoteRow? _paint2Note(CarCtx c) =>
    Livery.of(c.d).job && carColourShows(c.d, 'paint2')
    ? NoteRow('The paint job goes over the second colour and may hide it.')
    : null;

/// Ready-made looks ([taxiLooks], [patrolLooks], [paintJobLooks]): each a
/// colourway with
/// the parts that make it, repaired for the body (a part that does not
/// fit it is left off).
ChoiceRow _looks(
  CarCtx ctx,
  String label,
  List<CarColorway> looks,
  String id,
) => _row(
  ctx,
  label,
  [
    for (final w in looks)
      if (CarKit.repair(w.applyTo(ctx.d)) case final r)
        (w.label, r, r == ctx.d, null),
  ],
  view: 'full',
  id: id,
);

/// The taxi and patrol lamps' switches: the sign lit, the meter on, the
/// beacons off, steady or flashing, and the flash pattern. They show the
/// car as a game may (a game sets them itself; the car's file carries
/// every pattern).
List<PageRow> _serviceLamps(CarCtx ctx) {
  final s = ServiceSpec.of(ctx.d), show = ctx.service;
  void set(CarServiceShow next) => ctx.onService?.call(next);
  return [
    _night(ctx),
    if (s.roof.isTaxi)
      SwitchRow(
        'Sign lit',
        id: 'lamp:sign',
        value: show.sign,
        onChanged: (v) => set(show.copyWith(sign: v)),
      ),
    if (s.hasMeter)
      SwitchRow(
        'Meter on',
        id: 'lamp:meter',
        value: show.meter,
        onChanged: (v) => set(show.copyWith(meter: v)),
      ),
    if (s.roof.isPatrol) ...[
      ChoiceRow('Beacons', [
        for (final b in BeaconShow.values)
          Choice(
            b.label,
            selected: show.beacons == b,
            pick: () => set(show.copyWith(beacons: b)),
          ),
      ], id: 'lamp:beacons'),
      // (Picking a pattern flashes it.)
      ChoiceRow('Flash pattern', [
        for (final p in BeaconPattern.all)
          Choice(
            p.label,
            selected: show.patternFor(ctx.d) == p,
            pick: () =>
                set(show.copyWith(pattern: p.id, beacons: BeaconShow.flash)),
          ),
      ], id: 'lamp:pattern'),
    ],
    if (!s.roof.isTaxi && !s.hasMeter && !s.roof.isPatrol)
      NoteRow('This car has no taxi sign, fare meter or patrol light.')
    else
      NoteRow(
        'A preview: in a game the game switches these, and the car\'s '
        'file carries every flash pattern.',
      ),
  ];
}

/// The id of the category whose pages play the car's feelings.
const carActsCategory = 'feelings';

/// The feelings (or the status effects, the battle moves or the stunts) of
/// [group], each played on the car when picked. A preview: the car's file carries them all as clips.
List<PageRow> _acts(CarCtx ctx, String label, String group) => [
  ChoiceRow(label, [
    Choice(
      'None',
      selected: ctx.act == null,
      pick: () => ctx.onAct?.call(null),
    ),
    for (final a in carActs)
      if (a.group == group)
        Choice(
          a.label,
          selected: ctx.act == a.name,
          pick: () => ctx.onAct?.call(a.name),
        ),
  ], id: 'act:$group'),
  NoteRow(
    'A preview: the car plays it here, over and over. In a game the game '
    'says when. They are in the car\'s file when it is saved with '
    'feelings.',
  ),
];

/// The side windows' switches: all of them, and each one, shut, half
/// down or down. They show the car as a game may (a game winds them
/// itself; the car's file carries each window as a part of its own).
List<PageRow> _windows(CarCtx ctx) {
  final ids = windowIdsFor(CarKit.bodyOf(ctx.d));
  const stops = [('Shut', 0.0), ('Half', 0.5), ('Down', 1.0)];
  double at(String id) => ctx.windows[id] ?? 0;
  void set(Map<String, double> next) => ctx.onWindows?.call({
    for (final e in next.entries)
      if (e.value > 0) e.key: e.value,
  });
  return [
    // (Glass cut into the shell: domed side windows, a strip in the roof.)
    ?_slot(ctx, 'bubbles', 'side'),
    ?_slot(ctx, 'roofWindows', 'full'),
    if (ids.isEmpty)
      NoteRow('This body has no side windows that wind down.')
    else ...[
      ChoiceRow('All windows', [
        for (final (label, by) in stops)
          Choice(
            label,
            selected: ids.every((id) => at(id) == by),
            pick: () => set({for (final id in ids) id: by}),
          ),
      ], id: 'window:all'),
      for (final id in ids)
        ChoiceRow(windowLabel(id), [
          for (final (label, by) in stops)
            Choice(
              label,
              selected: at(id) == by,
              pick: () => set({...ctx.windows, id: by}),
            ),
        ], id: id),
      NoteRow(
        'A preview: in a game the game winds them, and the car\'s file '
        'carries each window as a part with how far it goes down. A door '
        'too shallow for its whole pane takes as much as it can.',
      ),
    ],
  ];
}

/// The night preview: the scene dark, the car's lamps and glow on.
SwitchRow _night(CarCtx ctx) => SwitchRow(
  'Night preview',
  id: 'night',
  value: ctx.night,
  onChanged: (v) => ctx.onNight?.call(v),
);

/// Words typed on the car ("Plate  58-21"): A opens the keyboard.
ActionRow _text(CarCtx ctx, String id) {
  final t = CarKit.text(id)!;
  final now = t.valueIn(ctx.d);
  return ActionRow(
    t.label,
    id: 'text:$id',
    icon: Icons.keyboard_outlined,
    value: now.isEmpty ? '—' : now,
    enabled: ctx.typeText != null,
    run: (context) async {
      final typed = await ctx.typeText?.call(context, t);
      if (typed == null) return;
      ctx.set(ctx.d.withText(id, t.clean(typed)), group: 'text $id');
    },
  );
}

/// The wrap's picture: a saved character's portrait, or a picture from
/// the Locker. Picking one puts a wrap on a car that has none.
ActionRow _wrapPicture(CarCtx ctx, {required bool character}) {
  final has = ctx.d.pictures.containsKey(WrapStyle.pictureId);
  return ActionRow(
    character ? 'Character on the wrap' : 'Picture on the wrap',
    id: character ? 'wrap:character' : 'wrap:picture',
    icon: character ? Icons.face_outlined : Icons.image_outlined,
    value: has ? 'Change…' : 'Pick…',
    enabled: ctx.pickPicture != null,
    help: character
        ? 'A portrait of one of your saved characters, die-cut on each '
              'side and big on the bonnet'
        : 'Any picture from the Asset Locker (its clear parts are cut '
              'away)',
    run: (context) async {
      final pic = await ctx.pickPicture?.call(context, character: character);
      if (pic == null) return;
      var next = ctx.d.withPicture(WrapStyle.pictureId, pic);
      if (WrapStyle.of(next) == WrapStyle.none) {
        next = next.withPart(WrapStyle.slot, WrapStyle.petals.name);
      }
      ctx.set(next, group: 'wrap picture');
    },
  );
}

/// The ready-made cars, and whether [d] is each.
List<(String, CarDesign, bool)> readyCars(CarDesign d) => [
  for (final r in CarKit.presets) (r.name, r, sameCar(d, r)),
];
