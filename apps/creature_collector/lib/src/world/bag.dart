/// How the bag and the team are listed, in a fight and out of it.
library;

import '../battle/monsters.dart';
import '../battle/team.dart';
import 'boxes.dart';

List<Entry> bagRows(Team t) => [
  for (final MapEntry(key: id, value: n) in t.bag.entries)
    (what: items[id]!.name, much: 'x$n', dull: false),
];

List<Entry> monsterRows(Team t) => [
  for (final m in t.mine)
    (what: '${m.name} L${m.level}', much: '${m.hp}/${m.maxHp}', dull: !m.up),
];

/// Asked with the hand on [m].
String onWhich(Monster m) => [
  'Use it on which one?',
  if (!m.up)
    '${m.name} has fainted.'
  else if (m.status case final s?)
    '${m.name} is ${s.label}.',
].join('\n');

const noEffect = ['It would have no effect.'];
