/// Weapons on a car (the owner's reference photos): one on the roof, one
/// on the bonnet, one on the sides, each a choice of its own, on every
/// body. On a cab with no bonnet the bonnet's stand on a shelf on its
/// nose, the wings' gatlings on arms off its roof's front corners; with
/// the top off, the roof's stand on a post through the cabin. Each gun
/// turns, tilts and spins on nodes of its own, and each rocket is one
/// ([weaponsGameData]). Only looks and where things are: nothing here is
/// game rules.
library;

import 'package:engine3d/engine3d.dart' show Vector3;

import '../design.dart';

T _named<T extends Enum>(List<T> values, String? name) =>
    values.firstWhere((v) => v.name == name, orElse: () => values.first);

/// What is mounted on the roof.
enum RoofWeapon {
  none('None', ''),
  heavyGun(
    'Heavy machine gun',
    'A heavy machine gun on a post in a ring on the roof, a belt running '
        'in from its ammunition box, two hand grips at the back',
  ),
  twinGuns(
    'Twin machine guns',
    'Two belt-fed machine guns side by side on one crossbar, turning and '
        'tilting together',
  ),
  turret(
    'Cannon turret',
    'A low armoured turret, a short thick cannon between its cheeks, a '
        'hatch and a sight on top, a bin behind',
  ),
  rocketRack(
    'Rocket rack',
    'Two boxes of four rockets either side of a post (on a roof too '
        'narrow for two: one box of six)',
  ),
  doubleCannon(
    'Double cannon',
    'Two big-bore cannons, one set a little higher and further forward, '
        'on a cluttered breech over a slatted deck',
  );

  const RoofWeapon(this.label, this.note);
  final String label, note;
  static const slot = 'roofWeapon';
  static RoofWeapon of(CarDesign d) => _named(values, d.parts[slot]);
}

/// What is mounted on the bonnet (a cab with none: on its nose).
enum BonnetWeapon {
  none('None', ''),
  minigun(
    'Minigun',
    'A six-barrel gun on a stand with four feet, a carry handle, its belt '
        'hanging down to a can',
  ),
  twinMiniguns('Twin miniguns', 'A six-barrel gun on each side of the bonnet'),
  missiles(
    'Missiles',
    'Four finned missiles on a launch rail at each side of the bonnet',
  );

  const BonnetWeapon(this.label, this.note);
  final String label, note;
  static const slot = 'bonnetWeapon';
  static BonnetWeapon of(CarDesign d) => _named(values, d.parts[slot]);
}

/// What is mounted on the sides (both).
enum SideWeapon {
  none('None', ''),
  doorGuns(
    'Door machine guns',
    'A machine gun with a drilled barrel sleeve under each front window, '
        'its ammunition box on the outside; it opens with the door',
  ),
  wingGatlings(
    'Wing gatlings',
    'A six-barrel gun on an arm out from each front wing (a cab over its '
        'wheels: from the roof\'s front corners)',
  );

  const SideWeapon(this.label, this.note);
  final String label, note;
  static const slot = 'sideWeapon';
  static SideWeapon of(CarDesign d) => _named(values, d.parts[slot]);
}

/// What the weapons are finished in.
enum WeaponFinish {
  gunmetal('Gunmetal', 'Dark blued metal, worn bright at its edges'),
  olive('Olive drab', 'Army green paint over dark metal, chipped'),
  scrap('Rusty scrap', 'Bare welded steel gone to rust'),
  painted('Painted', 'Painted in a colour of its own over dark metal');

  const WeaponFinish(this.label, this.note);
  final String label, note;
  static const slot = 'weaponFinish';
  static WeaponFinish of(CarDesign d) => _named(values, d.parts[slot]);

  /// The painted finish's colour (a colour channel).
  static const channel = 'weaponPaint';
}

/// All of them on a design.
class WeaponSpec {
  const WeaponSpec({
    this.roof = RoofWeapon.none,
    this.bonnet = BonnetWeapon.none,
    this.side = SideWeapon.none,
    this.finish = WeaponFinish.gunmetal,
  });
  factory WeaponSpec.of(CarDesign d) => WeaponSpec(
    roof: RoofWeapon.of(d),
    bonnet: BonnetWeapon.of(d),
    side: SideWeapon.of(d),
    finish: WeaponFinish.of(d),
  );
  final RoofWeapon roof;
  final BonnetWeapon bonnet;
  final SideWeapon side;
  final WeaponFinish finish;

  bool get isEmpty =>
      roof == RoofWeapon.none &&
      bonnet == BonnetWeapon.none &&
      side == SideWeapon.none;
}

/// Whether the piece, node or part [name] is a weapon's.
bool isWeapon(String name) => name.startsWith('weapon.');

/// The damage parts of [d]'s weapons: each place's its own.
List<String> weaponDamageParts(CarDesign d) {
  final s = WeaponSpec.of(d);
  return [
    if (s.roof != RoofWeapon.none) 'weapon.roof',
    if (s.bonnet != BonnetWeapon.none) 'weapon.bonnet',
    if (s.side != SideWeapon.none) ...const [
      'weapon.side.right',
      'weapon.side.left',
    ],
  ];
}

/// The damage part the weapon piece [name] belongs to.
String weaponPartOf(String name) {
  final n = name.split('.');
  return n[1] == 'side' ? 'weapon.side.${n[2]}' : 'weapon.${n[1]}';
}

/// A point on a weapon that moves with one of its joints: where it is and
/// which way it points, in car space at rest.
class WeaponPoint {
  const WeaponPoint(this.joint, this.at, this.way, {this.size = 0});

  /// The joint ('yaw', 'pitch' or 'spin') it moves with.
  final String joint;
  final Vector3 at, way;

  /// A muzzle's bore (metres across).
  final double size;
}

/// One rocket: its piece and where it is, in car space at rest.
class WeaponRocket {
  const WeaponRocket(this.piece, this.at, this.length);
  final String piece;
  final Vector3 at;
  final double length;
}

/// One weapon as built: a gun, a turret, a rack.
class MountedWeapon {
  MountedWeapon({
    required this.id,
    required this.kind,
    required this.label,
    required this.slot,
    required this.pivots,
    required this.muzzles,
    required this.ejects,
    required this.rockets,
    required this.pieces,
    this.on,
    this.tiltUp = 50,
  });

  /// Its nodes' stem ('weapon.roof', 'weapon.bonnet.right').
  final String id;

  /// The option it is of ('heavyGun') and that option's name and slot.
  final String kind, label, slot;

  /// Each joint's pivot in car space at rest, by 'yaw', 'pitch', 'spin'.
  final Map<String, Vector3> pivots;
  final List<WeaponPoint> muzzles, ejects;
  final List<WeaponRocket> rockets;
  final List<String> pieces;

  /// The part that opens it stands on (null: the body).
  final String? on;

  /// How far up it is made to tilt (degrees), where the car lets it.
  final double tiltUp;
}

/// The entries of the weapons [all] for the file's extras ([at]: a point
/// or a way in the file's axes; [limits], [into]: weapons_build.dart's
/// weaponLimits and weaponInto; [finish]: the finish they wear).
List<Map<String, Object?>> weaponsGameData(
  List<MountedWeapon> all,
  WeaponFinish finish, {
  required List<double> Function(Vector3) at,
  required ({(double, double) yaw, (double, double) pitch}) Function(
    MountedWeapon,
  )
  limits,
  required List<String> Function(MountedWeapon) into,
}) {
  double r(double v) => (v * 10000).round() / 10000;
  return [
    for (final w in all)
      {
        'id': w.kind,
        'label': w.label,
        'slot': w.slot,
        'mount': w.id,
        'finish': finish.name,
        'nodes': {for (final j in w.pivots.keys) j: '${w.id}.$j'},
        // (On the car, everything shut and at rest.)
        'pivots': {for (final e in w.pivots.entries) e.key: at(e.value)},
        // (Each joint turns about this through its node; yaw to the car's
        // left and pitch up are positive.)
        'axes': {
          for (final j in w.pivots.keys)
            j: at(switch (j) {
              'yaw' => Vector3(0, 1, 0),
              'pitch' => Vector3(0, 0, 1),
              _ => Vector3(1, 0, 0),
            }),
        },
        'limits': switch (limits(w)) {
          (:final yaw, :final pitch) => {
            'yaw': [r(yaw.$1), r(yaw.$2)],
            'pitch': [r(pitch.$1), r(pitch.$2)],
          },
        },
        'muzzles': [
          for (final p in w.muzzles)
            {
              'node': '${w.id}.${p.joint}',
              'at': at(p.at - w.pivots[p.joint]!),
              'direction': at(p.way),
              'bore': r(p.size),
              'onCar': at(p.at),
            },
        ],
        'ejects': [
          for (final p in w.ejects)
            {
              'node': '${w.id}.${p.joint}',
              'at': at(p.at - w.pivots[p.joint]!),
              'direction': at(p.way),
            },
        ],
        'rockets': [
          for (final p in w.rockets)
            {
              'node': p.piece,
              'at': at(p.at - w.pivots['pitch']!),
              'direction': at(Vector3(1, 0, 0)),
              'length': r(p.length),
              'onCar': at(p.at),
            },
        ],
        'pieces': w.pieces,
        'ridesOn': ?w.on,
        'damagePart': weaponPartOf(w.id),
        'markers': [
          for (final p in into(w))
            {
              'code': 'weaponInto',
              'level': 'yellow',
              'node': p,
              'text':
                  'the ${w.label.toLowerCase()} and $p stand through each '
                  'other here',
            },
        ],
      },
  ];
}
