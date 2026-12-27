/// Armour bolted on: plates on the doors and the bonnet (a cab-over's
/// nose), guards before the windows, a ram at the front, studs and
/// spikes on the wheels, all in one finish. Every piece is shaped to
/// each of the nine bodies (armour_build.dart). What it does in a game
/// is the game's: the file says which pieces are fitted, what each one
/// covers and which nodes it is (EXPORTS.md, Cars: Armour).
library;

import '../damage/damage.dart' show damagePartOf, damagePartsFor;
import '../design.dart';
import '../model.dart';
import '../registry.dart' show CarOption, CarSlot;
import 'extras.dart' show hasBonnetPanel;
import 'tyres.dart' show tyreWheels;

/// Plates on every side door.
enum DoorArmour {
  none('None', ''),
  bolted(
    'Bolted plates',
    'A heavy riveted plate over each door, a small one beside its handle',
  ),
  scrap('Scrap plates', 'Odd plates bolted one over the other'),
  spiked('Spiked plates', 'A riveted plate with a row of spikes at its foot');

  const DoorArmour(this.label, this.note);
  final String label, note;
  static const slot = 'armourDoors';
  static DoorArmour of(CarDesign d) => _of(values, d.parts[slot]);
}

/// A plate on the bonnet (a cab-over's: on its nose panel).
enum BonnetArmour {
  none('None', ''),
  plate('Bolted plate', 'A riveted plate over the bonnet'),
  slotted('Plate with a slot', 'The same with a raised hood over a slot in it');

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

/// What all the plates, bars and mesh are finished in.
enum ArmourFinish {
  steel('Bare steel', 'Scratched grey metal'),
  rust('Rusty', 'Rusted through its old paint'),
  black('Black', 'Black paint worn off at the scratches'),
  olive('Olive', 'Drab green, chipped'),
  paint('As the car', 'The car\'s own colour and finish');

  const ArmourFinish(this.label, this.note);
  final String label, note;
  static const slot = 'armourFinish';
  static ArmourFinish of(CarDesign d) => _of(values, d.parts[slot]);
}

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
    ArmourFinish.slot,
    'Armour finish',
    [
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
    this.finish = ArmourFinish.steel,
  });
  factory ArmourSpec.of(CarDesign d) => ArmourSpec(
    doors: DoorArmour.of(d),
    bonnet: BonnetArmour.of(d),
    screen: WindowArmour.of(d, WindowArmour.screenSlot),
    sides: WindowArmour.of(d, WindowArmour.sideSlot),
    rear: WindowArmour.of(d, WindowArmour.rearSlot),
    ram: RamArmour.of(d),
    tyres: TyreArmour.of(d),
    finish: ArmourFinish.of(d),
  );
  final DoorArmour doors;
  final BonnetArmour bonnet;
  final WindowArmour screen, sides, rear;
  final RamArmour ram;
  final TyreArmour tyres;
  final ArmourFinish finish;

  /// Whether any plate, guard or ram is fitted (what wears the finish).
  bool get plated =>
      doors != DoorArmour.none ||
      bonnet != BonnetArmour.none ||
      screen != WindowArmour.none ||
      sides != WindowArmour.none ||
      rear != WindowArmour.none ||
      ram != RamArmour.none;

  bool get isEmpty => !plated && tyres == TyreArmour.none;
}

/// Whether the piece [name] is armour.
bool isArmour(String name) => name.startsWith('armour.');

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
    pieces.add({
      'id': id,
      'slot': slot,
      'option': option.name,
      'label': label,
      'covers': [
        for (final c in covers)
          if (parts.contains(c)) c,
      ],
      'nodes': nodes,
      'damagePart': part,
      'opensWith': ?p.mover,
    });
  }
  if (a.tyres != TyreArmour.none) {
    for (final w in tyreWheels) {
      pieces.add({
        'id': 'armour.wheel.$w',
        'slot': TyreArmour.slot,
        'option': a.tyres.name,
        'label': a.tyres.label,
        'covers': const <String>[],
        'wheel': w,
        'nodes': [
          for (final p in m.pieces)
            if (p.name.startsWith('wheel.$w') || p.name.startsWith('tyre.$w'))
              p.name,
        ],
      });
    }
  }
  return {'finish': a.finish.name, 'pieces': pieces};
}
