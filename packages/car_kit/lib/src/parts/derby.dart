/// Derby parts: exhaust stacks up through the bonnet, a number board on
/// the roof, chains over the bonnet's corners. On every body, each its
/// own slot; built in derby_build.dart, in the file as `extras.derby`.
library;

import 'package:engine3d/engine3d.dart';

import '../design.dart';
import 'extras.dart';
import 'shell_cuts.dart';
import 'weapons.dart';

T _named<T extends Enum>(List<T> all, String? id) =>
    all.firstWhere((v) => v.name == id, orElse: () => all.first);

/// Open exhausts standing up through the panel over the engine.
enum BonnetStacks {
  none('None', 'No stacks'),
  two('Two stacks', 'Two thick bright pipes, side by side'),
  four('Four pipes', 'A row of four short open pipes'),
  eight('Eight pipes', 'Two rows of four short open pipes');

  const BonnetStacks(this.label, this.note);
  final String label, note;
  static const slot = 'bonnetStacks';
  static BonnetStacks of(CarDesign d) => _named(values, d.parts[slot]);
}

/// The race number on a board standing on the roof.
enum NumberBoard {
  none('None', 'No board'),
  flat('Flat board', 'The race number on one upright board, on both sides'),
  frame('A-frame', 'Two boards leant together, the number on each'),
  octagon('Octagon', 'An eight-sided board, the number on both sides');

  const NumberBoard(this.label, this.note);
  final String label, note;
  static const slot = 'numberBoard';
  static NumberBoard of(CarDesign d) => _named(values, d.parts[slot]);
}

/// Heavy chain holding the bonnet (a cab-over's nose panel) shut.
enum BonnetChains {
  none('None', 'No chains'),
  corners('Corners', 'A chain over each front corner of the bonnet'),
  three('Corners and middle', 'One over each corner, a third right across');

  const BonnetChains(this.label, this.note);
  final String label, note;
  static const slot = 'bonnetChains';
  static BonnetChains of(CarDesign d) => _named(values, d.parts[slot]);
}

/// All of them on a design.
class DerbySpec {
  const DerbySpec({
    this.stacks = BonnetStacks.none,
    this.board = NumberBoard.none,
    this.chains = BonnetChains.none,
  });
  factory DerbySpec.of(CarDesign d) => DerbySpec(
    stacks: BonnetStacks.of(d),
    board: NumberBoard.of(d),
    chains: BonnetChains.of(d),
  );
  final BonnetStacks stacks;
  final NumberBoard board;
  final BonnetChains chains;

  bool get isEmpty =>
      stacks == BonnetStacks.none &&
      board == NumberBoard.none &&
      chains == BonnetChains.none;
}

/// Whether the piece or node [name] is one of them.
bool isDerby(String name) => name.startsWith('derby.');

/// Bodies with their engine behind the cabin, under a lid of its own:
/// their stacks stand there, clear of a bonnet's guns.
const _enginesBehind = {'roadster', 'gullwingCoupe', 'retroCoupe'};

/// Why stacks do not go on [d] (null: they do).
String? stacksCombo(CarDesign d) {
  final gun = BonnetWeapon.of(d);
  return gun == BonnetWeapon.none || _enginesBehind.contains(d.body)
      ? null
      : 'The ${gun.label.toLowerCase()} is in its place: take it off first';
}

/// Why a number board does not go on [d] (null: it does).
String? numberBoardCombo(CarDesign d, {bool scoopOnRoof = false}) {
  final gun = RoofWeapon.of(d);
  if (gun != RoofWeapon.none) {
    return 'The ${gun.label.toLowerCase()} is in its place: take it off first';
  }
  if (CarTop.of(d).roofless) {
    return 'An open top has no roof to stand it on: put the top back first';
  }
  return roofPlaceCombo(d, NumberBoard.slot, scoopOnRoof: scoopOnRoof);
}

/// A pipe's open end, in car space with everything shut.
class PipeMouth {
  const PipeMouth(this.at, this.way, this.bore);
  final Vector3 at, way;
  final double bore;
}

/// The derby parts on a car as built.
class DerbyFit {
  const DerbyFit({
    this.mouths = const [],
    this.stacksOn,
    this.stacksPart,
    this.chainsOn,
  });
  static const none = DerbyFit();
  final List<PipeMouth> mouths;

  /// The part that opens which the stacks stand on, and the damage part
  /// they belong to.
  final String? stacksOn, stacksPart;

  /// The part that opens which the chains' links go up with.
  final String? chainsOn;
}

/// The file's `extras.derby` ([nodes]: every node's name; [at]: a point
/// or way in the file's axes; [pivot]: a part that opens' pivot; [into]:
/// what a part, by its nodes' stem, stands through).
Map<String, Object?> derbyGameData(
  CarDesign d,
  DerbyFit f, {
  required Iterable<String> nodes,
  required List<double> Function(Vector3) at,
  required Vector3 Function(String id) pivot,
  required List<String> Function(String stem) into,
}) {
  final s = DerbySpec.of(d);
  List<String> of(String stem) => [
    for (final n in nodes)
      if (n.startsWith('$stem.')) n,
  ];
  List<Object?> markers(String stem, String what) => [
    for (final p in into(stem))
      {
        'code': 'derbyInto',
        'level': 'yellow',
        'node': p,
        'text': 'the $what and $p stand through each other here',
      },
  ];
  return {
    if (s.stacks != BonnetStacks.none)
      'stacks': {
        'id': s.stacks.name,
        'nodes': of('derby.stacks'),
        // (As a gun's muzzles: the node it moves with, where on it, which
        // way it blows; `onCar`: on the car, everything shut.)
        'mouths': [
          for (final m in f.mouths)
            {
              'node': f.stacksOn,
              'at': at(f.stacksOn == null ? m.at : m.at - pivot(f.stacksOn!)),
              'direction': at(m.way),
              'bore': (m.bore * 10000).round() / 10000,
              'onCar': at(m.at),
            },
        ],
        'ridesOn': ?f.stacksOn,
        'damagePart': f.stacksPart,
        'markers': markers('derby.stacks', 'stacks'),
      },
    if (s.board != NumberBoard.none)
      'numberBoard': {
        'id': s.board.name,
        'nodes': of('derby.board'),
        'number': d.texts['number'] ?? '7',
        'damagePart': 'roofGear',
        'markers': markers('derby.board', 'number board'),
      },
    if (s.chains != BonnetChains.none)
      'chains': {
        'id': s.chains.name,
        'nodes': of('derby.chains'),
        // (The links; the bolts stay on the car.)
        'ridesOn': ?f.chainsOn,
        'damagePart': 'bonnet',
      },
  };
}
