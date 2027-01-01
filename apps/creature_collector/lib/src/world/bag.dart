/// How the bag and the team are listed, in a fight and out of it.
library;

import '../battle/monsters.dart';
import '../battle/moves.dart';
import '../battle/team.dart';
import 'boxes.dart';

List<Entry> bagRows(Team t) => [
  for (final MapEntry(key: id, value: n) in t.bag.entries)
    (what: items[id]!.name, much: items[id]!.key ? '' : 'x$n', dull: false),
];

List<Entry> monsterRows(List<Monster> all) => [
  for (final m in all)
    (what: '${m.name} L${m.level}', much: '${m.hp}/${m.maxHp}', dull: !m.up),
];

/// How [m] is, in words.
String stateOf(Monster m) => !m.up
    ? '${m.name} has fainted.'
    : '${m.name} is ${m.status?.label ?? 'well'}.';

/// Asked with the hand on [m].
String onWhich(Monster m) => [
  'Use it on which one?',
  if (!m.up)
    '${m.name} has fainted.'
  else if (m.status case final s?)
    '${m.name} is ${s.label}.',
].join('\n');

/// What [m] knows, and how often each can still be used.
List<Entry> moveRows(Monster m) => [
  for (final (i, id) in m.moveIds.indexed)
    (
      what: moves[id]!.name,
      much: '${m.left[i]}/${moves[id]!.uses}',
      dull: m.left[i] == 0,
    ),
];

/// Asks which of [m]'s moves [item] is for.
Listing whichMove(
  Item item,
  Monster m,
  void Function(int) then,
  void Function() back,
) => Listing(moveRows(m), (_) => 'Use it on which move?', then, back: back);

const noEffect = ['It would have no effect.'];
