/// Every kind against every other, many times, both sides with a good head:
/// how often each wins. `dart run tool/balance.dart [level] [fights]`
/// (`moves`: how often each move is used and how it does).
library;

import 'dart:io';
import 'dart:math';

import 'package:creature_collector/src/battle/battle.dart';
import 'package:creature_collector/src/battle/monsters.dart';

void main(List<String> args) {
  final level = int.parse(args.elementAtOrNull(0) ?? '20');
  final each = int.parse(args.elementAtOrNull(1) ?? '20');
  // At this level, as they are then: what would have changed is left out.
  final changed = {
    for (final k in kinds.values)
      if (k.becomes case (final at, final to)) to: at,
  };
  final in_ = [
    for (final MapEntry(key: id, value: k) in kinds.entries)
      if ((changed[id] ?? 0) <= level &&
          !(k.becomes != null && k.becomes!.$1 <= level))
        id,
  ];
  final won = {for (final k in in_) k: 0}, of = {for (final k in in_) k: 0};
  final against = <(String, String), int>{};
  var seed = 0, turns = 0, fights = 0, stuck = 0;
  for (final a in in_) {
    for (final b in in_) {
      if (a == b) continue;
      for (var n = 0; n < each; n++) {
        final r = Random(seed++);
        final f = Battle(
          Monster(a, level, born: r.nextInt(65536)),
          Monster(b, level, born: r.nextInt(65536)),
          seed: seed,
          wild: false,
        );
        var t = 0;
        while (!f.over && t++ < 200) {
          f.turn(f.goesOn(Side.mine) ? null : f.sensible(Side.mine));
        }
        fights++;
        turns += t;
        if (!f.over) {
          stuck++;
          continue;
        }
        of[a] = of[a]! + 1;
        of[b] = of[b]! + 1;
        final w = f.won == Side.mine ? a : b, l = f.won == Side.mine ? b : a;
        won[w] = won[w]! + 1;
        against[(w, l)] = (against[(w, l)] ?? 0) + 1;
      }
    }
  }
  final by = in_.toList()
    ..sort((a, b) => (won[b]! / of[b]!).compareTo(won[a]! / of[a]!));
  stdout.writeln(
    'level $level: $fights fights, ${(turns / fights).toStringAsFixed(1)} '
    'turns each, $stuck without an end',
  );
  for (final k in by) {
    final beats = in_
        .where((o) => o != k && (against[(k, o)] ?? 0) > each * 1.2)
        .length;
    stdout.writeln(
      '${(100 * won[k]! / of[k]!).round().toString().padLeft(3)} $k '
      '(beats $beats of ${in_.length - 1}; ${kinds[k]!.total}) '
      '${Monster(k, level).moveIds.join(' ')}',
    );
  }
}
