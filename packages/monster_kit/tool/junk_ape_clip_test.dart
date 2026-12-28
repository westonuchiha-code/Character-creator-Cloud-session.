// Lists the junkyard ape's pieces that cut into each other while it
// moves (an edge of one more than 3 cm through a face of the other, and
// deeper than the two do at rest), move by move, worst first. Pieces on
// the same body joint never move against each other, so only pieces on
// different ones are looked at, and only where a clash would show (not
// dark frame in dark frame); its death is left out after the first
// piece lets go (falling scrap may cross).
//
//   flutter test tool/junk_ape_clip_test.dart [--dart-define=MOVES=idle]
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';

import '../test/ape_clash.dart';

const _moves = String.fromEnvironment('MOVES');
const _top = int.fromEnvironment('TOP', defaultValue: 12);

/// DESIGN=name: one of the ready-made ones instead of the start.
const _design = String.fromEnvironment('DESIGN');

/// PAIR=a,b: only pieces whose name starts with a against ones starting
/// with b (either may be several, split by |).
const _pair = String.fromEnvironment('PAIR');
const _step = int.fromEnvironment('STEP', defaultValue: 3);

void main() {
  test('junkyard ape: pieces cutting into each other in its moves', () {
    final m = buildMonsterModel(
      _design.isEmpty
          ? junkApeType.start
          : junkApeType.presets.firstWhere((d) => d.name == _design),
    );
    final parent = {for (final j in m.joints) j.name: j.parent};
    String body(MonsterPiece p) =>
        p.joint.startsWith('p_') || p.joint.startsWith('f_')
        ? parent[p.joint]!
        : p.joint;
    // (The cuffs are rings round the wrists: they are meant to be
    // crossed by what goes through them.)
    final pieces = [
      for (final p in m.pieces)
        if (!p.clear &&
            !p.name.startsWith('wrist_band') &&
            // (Stowed inside its chest until it is thrown.)
            p.name != 'scrap_lump')
          p,
    ];
    // (The frame and the tyres are one dark colour: where two of them
    // meet at a joint nothing shows, so those pairs are left out.)
    bool dark(MonsterPiece p) =>
        !p.joint.startsWith('p_') ||
        p.name.contains('_tyre_') ||
        p.name.startsWith('stack_tip');
    bool asked(MonsterPiece a, MonsterPiece b) {
      if (_pair.isEmpty) return true;
      final [x, y] = [for (final s in _pair.split(',')) s.split('|')];
      return x.any(a.name.startsWith) && y.any(b.name.startsWith) ||
          x.any(b.name.startsWith) && y.any(a.name.startsWith);
    }

    final pairs = <(int, int)>[
      for (var i = 0; i < pieces.length; i++)
        for (var j = i + 1; j < pieces.length; j++)
          if (asked(pieces[i], pieces[j]) &&
              body(pieces[i]) != body(pieces[j]) &&
              !(dark(pieces[i]) && dark(pieces[j])))
            (i, j),
    ];
    final rest = apePosed(pieces, apeWorld(m, null, 0));
    final atRest = {
      for (final (i, j) in pairs) (i, j): apeClash(rest[i], rest[j]),
    };
    final want = _moves.isEmpty ? null : _moves.split(',');
    var total = 0;
    for (final c in m.clips) {
      if (want != null && !want.contains(c.id)) continue;
      final worst = <(int, int), (double, double)>{};
      for (var k = 0; k < c.times.length; k += _step) {
        if (c.id == 'ko' && c.times[k] > 0.55) break;
        final posed = apePosed(pieces, apeWorld(m, c, k));
        for (final (i, j) in pairs) {
          final d = apeClash(posed[i], posed[j]);
          if (d > 0.03 && d > atRest[(i, j)]! + 0.03) {
            if (d > (worst[(i, j)]?.$1 ?? 0)) worst[(i, j)] = (d, c.times[k]);
          }
        }
      }
      final lines = worst.entries.toList()
        ..sort((a, b) => b.value.$1.compareTo(a.value.$1));
      total += lines.length;
      // ignore: avoid_print
      print('CLIP ${c.id}: ${lines.length} pairs');
      for (final e in lines.take(_top)) {
        // ignore: avoid_print
        print(
          'CLIP   ${(e.value.$1 * 100).round()} cm at '
          '${e.value.$2.toStringAsFixed(2)} s  '
          '${pieces[e.key.$1].name} x ${pieces[e.key.$2].name}',
        );
      }
    }
    // ignore: avoid_print
    print('CLIP total $total');
  }, timeout: const Timeout(Duration(minutes: 30)));
}
