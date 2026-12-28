/// Armour bolted on: plates on the doors and the bonnet (a cab-over's
/// nose), guards before the windows, a ram at the front, studs and
/// spikes on the wheels, all in one finish. Every piece is shaped to
/// each of the nine bodies (armour_build.dart). What it does in a game
/// is the game's: the file says which pieces are fitted, what each one
/// covers and which nodes it is (EXPORTS.md, Cars: Armour).
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart' show Mesh;

import '../damage/damage.dart' show damagePartOf, damagePartsFor;
import '../design.dart';
import '../model.dart';
import '../registry.dart' show CarOption, CarSlot;
import 'extras.dart' show hasBonnetPanel;
import 'tyres.dart' show tyreWheels;
import 'wheels.dart' show WheelSpec, wheelMesh;

/// Plates on every side door.
enum DoorArmour {
  none('None', ''),
  bolted(
    'Bolted plates',
    'A heavy riveted plate over each door, a small one beside its handle',
  ),
  scrap('Scrap plates', 'Odd plates bolted one over the other'),
  spiked('Spiked plates', 'A riveted plate with a row of spikes at its foot'),
  riveted(
    'Riveted steel doors',
    'Whole doors of heavy plate: bands, big rivets, a lever for a handle',
  ),
  shields(
    'Shield doors',
    'Whole doors of old shields, cut and beaten to shape and welded together',
  ),
  junkyard(
    'Junkyard doors',
    'Whole doors of scrap: corrugated iron, a washing machine\'s door, a '
        'cut-up road sign',
  ),
  mail(
    'Chainmail doors',
    'Whole doors hung with chainmail under iron straps, its hem in points',
  ),
  knight(
    'Knight\'s doors',
    'Whole doors of fluted plate over pointed lames, like a suit of armour',
  ),
  samurai(
    'Samurai doors',
    'Whole doors of lacquered lames, each laced to the one over it',
  ),
  dragon(
    'Dragon scale doors',
    'Whole doors of overlapping keeled scales, three claws across them',
  ),
  royal(
    'Royal doors',
    'Whole doors of polished plate: a raised border, fluted columns, a '
        'jewel in a sunburst',
  );

  /// The whole door is replaced, not plated over.
  bool get whole => index >= riveted.index;

  const DoorArmour(this.label, this.note);
  final String label, note;
  static const slot = 'armourDoors';
  static DoorArmour of(CarDesign d) => _of(values, d.parts[slot]);
}

/// A plate on the bonnet (a cab-over's: on its nose panel).
enum BonnetArmour {
  none('None', ''),
  plate('Bolted plate', 'A riveted plate over the bonnet'),
  slotted('Plate with a slot', 'The same with a raised hood over a slot in it'),
  riveted(
    'Riveted steel bonnet',
    'A whole bonnet of heavy plate: bands, big rivets, a bolted hatch',
  ),
  shields(
    'Shield bonnet',
    'A whole bonnet of old shields, cut and beaten to shape and welded '
        'together, a scrap-metal coat of arms on the biggest',
  ),
  junkyard(
    'Junkyard bonnet',
    'A whole bonnet of scrap: corrugated iron, tread plate, a road sign, a '
        'drum\'s lid',
  ),
  mail(
    'Chainmail bonnet',
    'A whole bonnet of chainmail on an iron spine, its hem in points',
  ),
  knight(
    'Knight\'s visor',
    'A whole bonnet like a helmet\'s visor: a keel, flutes, breathing slots',
  ),
  samurai(
    'Samurai helmet bonnet',
    'A whole bonnet like a ribbed helmet, two tall horns on its brow',
  ),
  dragon(
    'Dragon bonnet',
    'A whole bonnet of scales, spines down its middle, two eyes at its front',
  ),
  royal('Royal bonnet', 'A whole bonnet with a jewelled crown over a sunburst');

  /// The whole bonnet (a cab-over's nose panel) is replaced.
  bool get whole => index >= riveted.index;

  const BonnetArmour(this.label, this.note);
  final String label, note;
  static const slot = 'armourBonnet';
  static BonnetArmour of(CarDesign d) => _of(values, d.parts[slot]);
}

/// What stands before a window.
enum WindowArmour {
  none('None', ''),
  mesh('Wire mesh', 'Wire mesh in a frame, stood off the glass'),
  bars('Bars', 'Steel rods in a frame, up and across'),
  slats('Slats', 'Steel slats, tipped to see out between them'),
  slit('Plate with a slit', 'Steel plate with a slit to see through');

  const WindowArmour(this.label, this.note);
  final String label, note;

  /// The slots: the windscreen, the side windows, the rear window.
  static const screenSlot = 'armourScreen',
      sideSlot = 'armourSides',
      rearSlot = 'armourRear';
  static WindowArmour of(CarDesign d, String slot) =>
      _of(values, d.parts[slot]);
}

/// What is on the nose.
enum RamArmour {
  none('None', ''),
  scoop(
    'Scoop ram',
    'A ribbed blade low before the nose, on a slotted plate and two posts',
  ),
  cage(
    'Bar cage',
    'Tubes round the whole nose, before the lamps and the grille',
  );

  const RamArmour(this.label, this.note);
  final String label, note;
  static const slot = 'armourRam';
  static RamArmour of(CarDesign d) => _of(values, d.parts[slot]);
}

/// Studs in the tyres, spikes at the hubs.
enum TyreArmour {
  none('None', ''),
  studs('Metal studs', 'Steel studs all round the tread and its shoulder'),
  spikes('Hub spikes', 'A long steel spike out of each wheel\'s middle'),
  both('Studs and spikes', 'Studded tyres and a spike at each hub');

  const TyreArmour(this.label, this.note);
  final String label, note;
  static const slot = 'armourTyres';
  static TyreArmour of(CarDesign d) => _of(values, d.parts[slot]);

  bool get studded => this == studs || this == both;
  bool get spiked => this == spikes || this == both;
}

/// The bumpers, front and rear.
enum BumperArmour {
  none('None', ''),
  riveted(
    'Riveted girders',
    'Both bumpers of heavy plate, a riveted girder across each',
  ),
  junkyard('Crash barrier', 'A length of old crash barrier bolted across each'),
  mail('Mail fringe', 'A thick iron bar across each, hung with chainmail'),
  knight('Knight\'s lames', 'Overlapping polished lames across each'),
  samurai('Samurai lames', 'Lacquered lames across each, laced with cord'),
  dragon('Dragon jaws', 'Two scaled jaws across each, teeth between them'),
  royal('Royal bumpers', 'Gold rails across each, a row of jewels between');

  const BumperArmour(this.label, this.note);
  final String label, note;
  static const slot = 'armourBumpers';
  static BumperArmour of(CarDesign d) => _of(values, d.parts[slot]);
  bool get whole => this != none;
}

/// What covers the wheels' faces (a hub spike comes out of its middle).
enum WheelArmour {
  none('None', ''),
  riveted('Riveted discs', 'A thick steel disc bolted over each rim'),
  shields('Round shields', 'A domed round shield with a boss on each wheel'),
  junkyard('Saw blades', 'A big old saw blade bolted on each wheel'),
  mail('Strapped discs', 'A domed disc under six iron straps'),
  knight('Fluted rondels', 'A round plate fluted from its middle'),
  samurai('Petal guards', 'A six-petalled guard with a flower at its middle'),
  dragon('Dragon claws', 'Eight claws curling out from the hub'),
  royal('Sun wheels', 'A golden sun with a jewel at its middle');

  const WheelArmour(this.label, this.note);
  final String label, note;
  static const slot = 'armourWheels';
  static WheelArmour of(CarDesign d) => _of(values, d.parts[slot]);
}

/// The coat of arms on the shields that carry one: our own, cut out of
/// scrap and welded on.
enum CoatOfArms {
  spanners('Crossed spanners', 'Two spanners crossed behind a cog'),
  pistons('Crossed pistons', 'Two pistons crossed under a bolt\'s head'),
  wheel('Winged wheel', 'A spoked wheel between two wings'),
  ram('Ram\'s head', 'A ram with curled horns'),
  hound('Hound\'s head', 'A bristling hound'),
  plain('Plain', 'No arms: a boss in its middle');

  const CoatOfArms(this.label, this.note);
  final String label, note;
  static const slot = 'armourArms';
  static CoatOfArms of(CarDesign d) => _of(values, d.parts[slot]);
}

/// What the armour is made of. [density]: kilos a cubic metre (a made-up
/// one for the crystal), for a piece's weight in the file.
enum ArmourFinish {
  steel('Bare steel', 'Scratched grey metal', 7850),
  rust('Rusty', 'Rusted through its old paint', 7600),
  black('Blackened steel', 'Black, worn off at the scratches', 7850),
  olive('Olive', 'Drab green, chipped', 7850),
  paint('As the car', 'The car\'s own colour and finish', 7850),
  iron('Dark iron', 'Hammered, nearly black, brown at its edges', 7300),
  bronze('Bronze', 'Warm brown metal, green in its corners', 8800),
  lacquer('Lacquer', 'Deep glossy red over iron', 6200),
  silver('Silver', 'Bright white metal, polished', 10500),
  gold('Gold', 'Rich yellow metal, polished', 19300),
  crystal('Crystal metal', 'A made-up metal, cut and glowing cold', 3200);

  const ArmourFinish(this.label, this.note, this.density);
  final String label, note;
  final double density;
  static const slot = 'armourFinish';
  static ArmourFinish of(CarDesign d) => _of(values, d.parts[slot]);
}

/// The groups of pieces that may each be of a material of their own (the
/// slot; its start: the same as the rest).
const armourMetalSlots = {
  'armourDoorsMetal': 'Door armour material',
  'armourBonnetMetal': 'Bonnet armour material',
  'armourWindowsMetal': 'Window armour material',
  'armourRamMetal': 'Front ram material',
  'armourBumpersMetal': 'Bumper armour material',
  'armourWheelsMetal': 'Wheel armour material',
};

/// Rims, rivets, bosses and arms: which material (its start: one that
/// goes with the plates').
const armourTrimSlot = 'armourTrim';

/// Whether the armour is dyed the colour of the channel of this name.
const armourColourSlot = 'armourColour', armourColourChannel = 'armour';

/// A material with its rims' and, dyed, its colour.
class ArmourMetal {
  const ArmourMetal(this.finish, [this.trim, this.colour]);

  /// What [group] (a slot of [armourMetalSlots]) is made of on [d].
  factory ArmourMetal.of(CarDesign d, String group) {
    ArmourFinish? named(String? id) =>
        ArmourFinish.values.where((v) => v.name == id).firstOrNull;
    return ArmourMetal(
      named(d.parts[group]) ?? ArmourFinish.of(d),
      named(d.parts[armourTrimSlot]),
      d.parts[armourColourSlot] == 'dyed'
          ? 0xFF000000 | (d.colors[armourColourChannel] ?? armourColourStart)
          : null,
    );
  }
  final ArmourFinish finish;
  final ArmourFinish? trim;
  final int? colour;
}

const armourColourStart = 0xFF2E5AA8;

/// A set of armour: its place in the order they get better in (1 to 8),
/// and what it fits in the armour's slots ([applyTo]). Any piece may be
/// changed after. What a game gives when, and for what, is the game's.
class ArmourSet {
  const ArmourSet(this.id, this.label, this.grade, this.note, this.parts);
  final String id, label, note;
  final int grade;
  final Map<String, String> parts;

  /// [d] in this set: every armour slot as the set has it (a slot it
  /// does not name: none).
  CarDesign applyTo(CarDesign d) => d.copyWith(
    parts: {
      ...d.parts,
      for (final s in armourSlots) s.id: parts[s.id] ?? s.start,
    },
  );
}

const armourSets = [
  ArmourSet(
    'junkyard',
    'Junkyard',
    1,
    'Whatever was lying about: corrugated iron, road signs, saw blades',
    {
      'armourDoors': 'junkyard',
      'armourBonnet': 'junkyard',
      'armourBumpers': 'junkyard',
      'armourWheels': 'junkyard',
      'armourScreen': 'mesh',
      'armourSides': 'mesh',
      'armourRear': 'mesh',
      'armourFinish': 'rust',
      'armourTrim': 'steel',
    },
  ),
  ArmourSet(
    'riveted',
    'Riveted',
    2,
    'Doors, bonnet and bumpers replaced by heavy riveted steel',
    {
      'armourDoors': 'riveted',
      'armourBonnet': 'riveted',
      'armourBumpers': 'riveted',
      'armourWheels': 'riveted',
      'armourScreen': 'slats',
      'armourSides': 'slit',
      'armourRear': 'slats',
      'armourTyres': 'studs',
      'armourFinish': 'steel',
      'armourTrim': 'iron',
    },
  ),
  ArmourSet(
    'chainmail',
    'Chainmail',
    3,
    'Chainmail over every panel under iron straps',
    {
      'armourDoors': 'mail',
      'armourBonnet': 'mail',
      'armourBumpers': 'mail',
      'armourWheels': 'mail',
      'armourScreen': 'mesh',
      'armourSides': 'mesh',
      'armourRear': 'mesh',
      'armourFinish': 'steel',
      'armourTrim': 'iron',
    },
  ),
  ArmourSet(
    'shieldWall',
    'Shield wall',
    4,
    'A bonnet and doors made of old shields cut up and welded together, a '
        'coat of arms on the bonnet, round shields on the wheels',
    {
      'armourDoors': 'shields',
      'armourBonnet': 'shields',
      'armourWheels': 'shields',
      'armourScreen': 'bars',
      'armourSides': 'bars',
      'armourRear': 'bars',
      'armourFinish': 'steel',
      'armourTrim': 'bronze',
    },
  ),
  ArmourSet('knight', 'Knight', 5, 'Fluted plate and pointed lames, polished', {
    'armourDoors': 'knight',
    'armourBonnet': 'knight',
    'armourBumpers': 'knight',
    'armourWheels': 'knight',
    'armourScreen': 'slit',
    'armourSides': 'slit',
    'armourRear': 'slit',
    'armourFinish': 'silver',
    'armourTrim': 'bronze',
  }),
  ArmourSet(
    'samurai',
    'Samurai',
    6,
    'Lacquered lames laced with cord, horns on the bonnet',
    {
      'armourDoors': 'samurai',
      'armourBonnet': 'samurai',
      'armourBumpers': 'samurai',
      'armourWheels': 'samurai',
      'armourScreen': 'slats',
      'armourSides': 'slats',
      'armourRear': 'slats',
      'armourFinish': 'lacquer',
      'armourTrim': 'gold',
    },
  ),
  ArmourSet('dragon', 'Dragon', 7, 'Scales, spines, claws and teeth', {
    'armourDoors': 'dragon',
    'armourBonnet': 'dragon',
    'armourBumpers': 'dragon',
    'armourWheels': 'dragon',
    'armourScreen': 'bars',
    'armourSides': 'bars',
    'armourRear': 'bars',
    'armourFinish': 'crystal',
    'armourTrim': 'gold',
    'armourTyres': 'spikes',
  }),
  ArmourSet(
    'royal',
    'Royal',
    8,
    'Silver and gold with jewels, a crown on the bonnet',
    {
      'armourDoors': 'royal',
      'armourBonnet': 'royal',
      'armourBumpers': 'royal',
      'armourWheels': 'royal',
      'armourScreen': 'bars',
      'armourSides': 'bars',
      'armourRear': 'bars',
      'armourFinish': 'silver',
      'armourTrim': 'gold',
    },
  ),
];

/// The set each piece belongs to and its grade, by slot and option (a
/// set's own parts may borrow another's: this is where the piece is
/// from).
final _pieceSets = {
  for (final (option, set, grade) in const [
    ('junkyard', 'junkyard', 1),
    ('mail', 'chainmail', 3),
    ('knight', 'knight', 5),
    ('samurai', 'samurai', 6),
    ('dragon', 'dragon', 7),
    ('royal', 'royal', 8),
  ])
    for (final s in [
      'armourDoors',
      'armourBonnet',
      'armourBumpers',
      'armourWheels',
    ])
      '$s.$option': (set, grade),
  'armourDoors.scrap': ('junkyard', 1),
  'armourDoors.bolted': ('riveted', 2),
  'armourDoors.spiked': ('riveted', 2),
  'armourDoors.riveted': ('riveted', 2),
  'armourDoors.shields': ('shieldWall', 4),
  'armourBonnet.plate': ('riveted', 2),
  'armourBonnet.slotted': ('riveted', 2),
  'armourBonnet.riveted': ('riveted', 2),
  'armourBonnet.shields': ('shieldWall', 4),
  'armourBumpers.riveted': ('riveted', 2),
  'armourWheels.riveted': ('riveted', 2),
  'armourWheels.shields': ('shieldWall', 4),
  'armourRam.scoop': ('riveted', 2),
  'armourRam.cage': ('junkyard', 1),
  'armourTyres.studs': ('riveted', 2),
  'armourTyres.spikes': ('riveted', 2),
  'armourTyres.both': ('riveted', 2),
  for (final s in ['armourScreen', 'armourSides', 'armourRear']) ...{
    '$s.mesh': ('junkyard', 1),
    '$s.bars': ('shieldWall', 4),
    '$s.slats': ('riveted', 2),
    '$s.slit': ('riveted', 2),
  },
};

/// The set's id and the grade of [option] in [slot].
(String, int) armourSetOf(String slot, String option) =>
    _pieceSets['$slot.$option'] ?? ('riveted', 2);

T _of<T extends Enum>(List<T> values, String? id) =>
    values.firstWhere((v) => v.name == id, orElse: () => values.first);

/// The armour's slots, in the order the creator lists them. A shuffle of
/// everything leaves them as they are.
final List<CarSlot> armourSlots = [
  CarSlot(
    DoorArmour.slot,
    'Door armour',
    [
      for (final v in DoorArmour.values)
        CarOption(v.name, v.label, note: v.note),
    ],
    area: 'armour',
    keep: true,
  ),
  CarSlot(
    BonnetArmour.slot,
    'Bonnet armour',
    [
      for (final v in BonnetArmour.values)
        CarOption(v.name, v.label, note: v.note),
    ],
    area: 'armour',
    keep: true,
  ),
  for (final (id, label) in const [
    (WindowArmour.screenSlot, 'Windscreen armour'),
    (WindowArmour.sideSlot, 'Side window armour'),
    (WindowArmour.rearSlot, 'Rear window armour'),
  ])
    CarSlot(
      id,
      label,
      [
        for (final v in WindowArmour.values)
          CarOption(v.name, v.label, note: v.note),
      ],
      area: 'armour',
      keep: true,
    ),
  CarSlot(
    RamArmour.slot,
    'Front ram',
    [
      for (final v in RamArmour.values)
        CarOption(v.name, v.label, note: v.note),
    ],
    area: 'armour',
    keep: true,
  ),
  CarSlot(
    TyreArmour.slot,
    'Tyre armour',
    [
      for (final v in TyreArmour.values)
        CarOption(v.name, v.label, note: v.note),
    ],
    area: 'armour',
    keep: true,
  ),
  CarSlot(
    BumperArmour.slot,
    'Bumper armour',
    [
      for (final v in BumperArmour.values)
        CarOption(v.name, v.label, note: v.note),
    ],
    area: 'armour',
    keep: true,
  ),
  CarSlot(
    WheelArmour.slot,
    'Wheel covers',
    [
      for (final v in WheelArmour.values)
        CarOption(v.name, v.label, note: v.note),
    ],
    area: 'armour',
    keep: true,
  ),
  CarSlot(
    CoatOfArms.slot,
    'Coat of arms',
    [
      for (final v in CoatOfArms.values)
        CarOption(v.name, v.label, note: v.note),
    ],
    area: 'armour',
    keep: true,
  ),
  CarSlot(
    ArmourFinish.slot,
    'Armour material',
    [
      for (final v in ArmourFinish.values)
        CarOption(v.name, v.label, note: v.note),
    ],
    area: 'armour',
    keep: true,
  ),
  CarSlot(
    armourTrimSlot,
    'Rims and rivets',
    [
      const CarOption('match', 'To match', note: 'What goes with the plates'),
      for (final v in ArmourFinish.values)
        CarOption(v.name, v.label, note: v.note),
    ],
    area: 'armour',
    keep: true,
  ),
  const CarSlot(
    armourColourSlot,
    'Armour colour',
    [
      CarOption('own', 'The material\'s own'),
      CarOption('dyed', 'Coloured', note: 'In the armour colour'),
    ],
    area: 'armour',
    keep: true,
  ),
  for (final MapEntry(:key, :value) in armourMetalSlots.entries)
    CarSlot(
      key,
      value,
      [
        const CarOption('same', 'As the rest'),
        for (final v in ArmourFinish.values)
          CarOption(v.name, v.label, note: v.note),
      ],
      area: 'armour',
      keep: true,
    ),
];

/// All of it on a design.
class ArmourSpec {
  const ArmourSpec({
    this.doors = DoorArmour.none,
    this.bonnet = BonnetArmour.none,
    this.screen = WindowArmour.none,
    this.sides = WindowArmour.none,
    this.rear = WindowArmour.none,
    this.ram = RamArmour.none,
    this.tyres = TyreArmour.none,
    this.bumpers = BumperArmour.none,
    this.wheels = WheelArmour.none,
    this.arms = CoatOfArms.spanners,
    this.metals = const {},
  });
  factory ArmourSpec.of(CarDesign d) => ArmourSpec(
    doors: DoorArmour.of(d),
    bonnet: BonnetArmour.of(d),
    screen: WindowArmour.of(d, WindowArmour.screenSlot),
    sides: WindowArmour.of(d, WindowArmour.sideSlot),
    rear: WindowArmour.of(d, WindowArmour.rearSlot),
    ram: RamArmour.of(d),
    tyres: TyreArmour.of(d),
    bumpers: BumperArmour.of(d),
    wheels: WheelArmour.of(d),
    arms: CoatOfArms.of(d),
    metals: {for (final g in armourMetalSlots.keys) g: ArmourMetal.of(d, g)},
  );
  final DoorArmour doors;
  final BonnetArmour bonnet;
  final WindowArmour screen, sides, rear;
  final RamArmour ram;
  final TyreArmour tyres;
  final BumperArmour bumpers;
  final WheelArmour wheels;
  final CoatOfArms arms;

  /// What each group of pieces is made of ([armourMetalSlots]).
  final Map<String, ArmourMetal> metals;

  /// Whether any plate, guard or ram is fitted (what wears the finish).
  bool get plated =>
      doors != DoorArmour.none ||
      bonnet != BonnetArmour.none ||
      screen != WindowArmour.none ||
      sides != WindowArmour.none ||
      rear != WindowArmour.none ||
      ram != RamArmour.none ||
      bumpers != BumperArmour.none;

  /// Whether anything of [group] (a slot of [armourMetalSlots]) is fitted:
  /// what its material shows on.
  bool has(String group) => switch (group) {
    'armourDoorsMetal' => doors != DoorArmour.none,
    'armourBonnetMetal' => bonnet != BonnetArmour.none,
    'armourWindowsMetal' =>
      screen != WindowArmour.none ||
          sides != WindowArmour.none ||
          rear != WindowArmour.none,
    'armourRamMetal' => ram != RamArmour.none,
    'armourBumpersMetal' => bumpers != BumperArmour.none,
    'armourWheelsMetal' => wheels != WheelArmour.none,
    _ => false,
  };

  bool get isEmpty =>
      !plated && tyres == TyreArmour.none && wheels == WheelArmour.none;
}

/// Whether the piece [name] is armour.
bool isArmour(String name) => name.startsWith('armour.');

/// Whether the armour piece [name] is a whole door, bonnet or bumper of
/// its own (`armour.whole.door.right`): it is the panel, and bends as it
/// does.
bool isWholeArmour(String name) => name.startsWith('armour.whole.');

/// The damage parts of the armour that is not on a door or the bonnet:
/// it takes its damage apart from the glass or the bumper behind it.
const armourScreenPart = 'guard.windscreen',
    armourRearPart = 'guard.rear',
    armourSidePart = 'guard.side',
    armourRamPart = 'ram';

/// The damage part the armour piece [p] belongs to: what is on a door or
/// the bonnet (a cab-over's nose), that part; else a part of its own.
String? armourPartOf(CarPiece p) {
  final n = p.name;
  if (isWholeArmour(n)) return n.substring('armour.whole.'.length);
  if (n == 'armour.bonnet') return 'bonnet';
  if (n.startsWith('armour.door.')) return n.substring('armour.'.length);
  if (n.startsWith('armour.window.')) {
    return n.substring('armour.window.'.length);
  }
  if (n == 'armour.windscreen') return armourScreenPart;
  if (n == 'armour.rear') return armourRearPart;
  if (n.startsWith('armour.side.')) {
    return '$armourSidePart.${n.split('.').last}';
  }
  return n == 'armour.ram' ? armourRamPart : null;
}

/// The armour's own damage parts on [d], whose other parts are [ids] (no
/// guard where there is no such window).
List<String> armourPartsFor(CarDesign d, List<String> ids) {
  final a = ArmourSpec.of(d);
  return [
    if (a.screen != WindowArmour.none && ids.contains('windscreen'))
      armourScreenPart,
    if (a.rear != WindowArmour.none && ids.contains('window.rear'))
      armourRearPart,
    if (a.sides != WindowArmour.none)
      for (final s in const ['right', 'left'])
        if (ids.contains('window.quarter.$s')) '$armourSidePart.$s',
    if (a.ram != RamArmour.none) armourRamPart,
  ];
}

/// The armour for the file's extras (`extras.armour`; null: none): the
/// finish, and each piece fitted: its option ([CarSlot] and id), its
/// name, the damage parts it covers, its nodes, the damage part it is
/// itself in and the part it opens with. A wheel's: its wheel (its nodes
/// the wheel's own at every tyre state shown).
Map<String, Object?>? armourGameData(CarModel m) {
  final a = ArmourSpec.of(m.design);
  if (a.isEmpty) return null;
  final parts = {for (final p in damagePartsFor(m.design)) p.id};
  final pieces = <Map<String, Object?>>[];
  final seen = <String>{};
  for (final p in m.pieces) {
    final n = p.base ?? p.name;
    if (!isArmour(n)) continue;
    final part = damagePartOf(p, m.design.body);
    // (Twin rear doors: a guard in two halves, one entry.)
    final id = n.startsWith('armour.rear') ? 'armour.rear' : n;
    final nodes = [
      for (final q in m.pieces)
        if (id == 'armour.rear'
            ? (q.base ?? q.name).startsWith(id)
            : (q.base ?? q.name) == id)
          q.name,
    ];
    if (!seen.add(id)) continue;
    final (
      String slot,
      Enum option,
      String label,
      List<String> covers,
    ) = switch (id) {
      'armour.bonnet' => (
        BonnetArmour.slot,
        a.bonnet,
        a.bonnet.label,
        ['bonnet'],
      ),
      'armour.windscreen' => (
        WindowArmour.screenSlot,
        a.screen,
        a.screen.label,
        ['windscreen'],
      ),
      'armour.rear' => (
        WindowArmour.rearSlot,
        a.rear,
        a.rear.label,
        ['window.rear'],
      ),
      'armour.ram' => (
        RamArmour.slot,
        a.ram,
        a.ram.label,
        [
          'bumper.front',
          if (a.ram == RamArmour.cage) ...[
            hasBonnetPanel(m.mounts) ? 'panel.front' : 'bonnet',
            'headlight.right',
            'headlight.left',
          ],
        ],
      ),
      _ when id.startsWith('armour.whole.bumper.') => (
        BumperArmour.slot,
        a.bumpers,
        a.bumpers.label,
        [id.substring('armour.whole.'.length)],
      ),
      'armour.whole.bonnet' => (
        BonnetArmour.slot,
        a.bonnet,
        a.bonnet.label,
        ['bonnet'],
      ),
      _ when id.startsWith('armour.whole.door.') => (
        DoorArmour.slot,
        a.doors,
        a.doors.label,
        [id.substring('armour.whole.'.length)],
      ),
      _ when id.startsWith('armour.door.') => (
        DoorArmour.slot,
        a.doors,
        a.doors.label,
        [id.substring('armour.'.length)],
      ),
      _ when id.startsWith('armour.window.') => (
        WindowArmour.sideSlot,
        a.sides,
        a.sides.label,
        [id.substring('armour.'.length)],
      ),
      _ => (
        WindowArmour.sideSlot,
        a.sides,
        a.sides.label,
        ['window.quarter.${id.split('.').last}'],
      ),
    };
    final metal =
        a.metals[switch (slot) {
          DoorArmour.slot => 'armourDoorsMetal',
          BonnetArmour.slot => 'armourBonnetMetal',
          RamArmour.slot => 'armourRamMetal',
          BumperArmour.slot => 'armourBumpersMetal',
          _ => 'armourWindowsMetal',
        }]!;
    final (set, grade) = armourSetOf(slot, option.name);
    pieces.add({
      'id': id,
      'slot': slot,
      'option': option.name,
      'label': label,
      'covers': [
        for (final c in covers)
          if (parts.contains(c)) c,
      ],
      'set': set,
      'grade': grade,
      'material': metal.finish.name,
      if (metal.trim case final t?) 'trim': t.name,
      if (metal.colour case final c?) 'colour': _hex(c),
      'kg': _kilos([
        for (final q in m.pieces)
          if (nodes.contains(q.name)) q.mesh,
      ], metal.finish),
      if (isWholeArmour(id)) 'replaces': true,
      if (id.endsWith('.bonnet') && a.bonnet == BonnetArmour.shields)
        'arms': a.arms.name,
      'nodes': nodes,
      'damagePart': part,
      'opensWith': ?p.mover,
    });
  }
  for (final (slot, option, label) in [
    if (a.tyres != TyreArmour.none)
      (TyreArmour.slot, a.tyres.name, a.tyres.label),
    if (a.wheels != WheelArmour.none)
      (WheelArmour.slot, a.wheels.name, a.wheels.label),
  ]) {
    final cover = slot == WheelArmour.slot;
    final (set, grade) = armourSetOf(slot, option);
    final metal = cover
        ? a.metals['armourWheelsMetal']!
        : const ArmourMetal(ArmourFinish.steel);
    // (What a wheel weighs more with it than without.)
    double heavy(CarDesign d) =>
        _kilos([wheelMesh(WheelSpec.of(d, m.body), 1)], metal.finish);
    final kg =
        ((heavy(m.design) - heavy(m.design.withPart(slot, 'none'))) * 10)
            .roundToDouble() /
        10;
    for (final w in tyreWheels) {
      pieces.add({
        'id': cover ? 'armour.cover.$w' : 'armour.wheel.$w',
        'slot': slot,
        'option': option,
        'label': label,
        'covers': const <String>[],
        'set': set,
        'grade': grade,
        'material': metal.finish.name,
        if (metal.trim case final t?) 'trim': t.name,
        if (metal.colour case final c?) 'colour': _hex(c),
        'kg': kg,
        'wheel': w,
        'nodes': [
          for (final p in m.pieces)
            if (p.name.startsWith('wheel.$w') || p.name.startsWith('tyre.$w'))
              p.name,
        ],
      });
    }
  }
  return {'finish': ArmourFinish.of(m.design).name, 'pieces': pieces};
}

String _hex(int c) =>
    '#${(c & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

/// Roughly what [meshes] weigh in [f]: their faces, 5 mm thick between
/// front and back.
double _kilos(List<Mesh> meshes, ArmourFinish f) {
  var area = 0.0;
  for (final m in meshes) {
    final v = m.positions, ix = m.indices;
    for (var t = 0; t + 2 < ix.length; t += 3) {
      final a = ix[t] * 3, b = ix[t + 1] * 3, c = ix[t + 2] * 3;
      final ux = v[b] - v[a],
          uy = v[b + 1] - v[a + 1],
          uz = v[b + 2] - v[a + 2];
      final wx = v[c] - v[a],
          wy = v[c + 1] - v[a + 1],
          wz = v[c + 2] - v[a + 2];
      final x = uy * wz - uz * wy, y = uz * wx - ux * wz, z = ux * wy - uy * wx;
      area += math.sqrt(x * x + y * y + z * z) / 2;
    }
  }
  return (area * 0.0025 * f.density * 10).roundToDouble() / 10;
}
