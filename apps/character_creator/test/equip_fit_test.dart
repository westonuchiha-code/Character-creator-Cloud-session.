// The poke-through check of the garment pieces (equip plan, build step
// 3; character_kit's equip_check.dart): every garment on every body and
// size, posed through the game's moves, against the skin it leaves
// showing and against every piece of the layers under it. What comes
// through must be a listed clash (`equipClashes`), and every listed
// clash must still come through somewhere; no garment may let the skin
// through.
//
// Coming through: in the everyday poses (standing, walking, running)
// more than [everyday] (deepest, share of the points it covers, in one
// pose); in the fighting and other big moves, more than [bigMoves] (a
// deep bend may press a little through anything); three points at least. Where either
// piece has an open edge (hems, cuffs, collars, an open front: where one
// comes out from under the other) is left to the equip plan's step 4.
//
//   flutter test test/equip_fit_test.dart [--dart-define=OUT=dir]
//   (OUT: a report of every garment and pair, deepest first, and the
//   clashes found, as a list to paste into equip_pieces.dart)
//   --dart-define=BASES=0,4 checks only those bases (by number).
import 'dart:io';

import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';

import 'equip_fit_common.dart';

const _out = String.fromEnvironment('OUT');
const _only = String.fromEnvironment('BASES');

/// How far (metres) and how much (share of the points covered) may come
/// through in the everyday poses, and in the big moves.
const everyday = (0.005, 0.05), bigMoves = (0.010, 0.10);

class _Worst {
  double depth = 0;
  int poked = 0, points = 0;
  String where = '';
  final zones = <String?, int>{};

  /// The poses it comes through in.
  final through = <String>[];
}

/// Whether [r] (one pose) comes through by more than [limit].
bool _over(PokeResult r, (double, double) limit) =>
    r.deepest > limit.$1 && r.poked >= 3 && r.poked > limit.$2 * r.points;

bool _isEveryday(String? move) =>
    move == null || move == 'walk' || move == 'run';

void main() {
  test('garment pieces do not poke through', () {
    // Per base, pair (over | under) and pose set (everyday or not).
    final report = <String, _Worst>{};
    final bases = _only.isEmpty
        ? equipBases
        : [for (final i in _only.split(',')) equipBases[int.parse(i)]];
    final sw = Stopwatch()..start();
    final failing = <String, Set<String>>{}; // pair -> bases
    final parts = <String, (String, String)>{}; // pair -> part ids
    for (final (baseName, d) in bases) {
      final fit = FitScene(d, fitGarments(d));
      final garments = fit.garments;
      // ignore: avoid_print
      print('$baseName: ${garments.length} garments (${sw.elapsed})');
      final here = <String, _Worst>{};
      for (final (move, t) in equipPoses) {
        fit.pose(move, t);
        final set = _isEveryday(move) ? 'everyday' : 'big moves';
        final surfaces = [
          for (var i = 0; i < garments.length; i++) fit.surface(i),
        ];
        final points = [
          for (var i = 0; i < garments.length; i++) fit.points(i),
        ];
        final zonePoints = fit.zonePoints();
        void note(String pair, PokeResult r, Map<String?, int> zones) {
          final w = here.putIfAbsent('$pair || $set', _Worst.new);
          if (_over(r, set == 'everyday' ? everyday : bigMoves)) {
            w.through.add('${move ?? 'standing'}${move == null ? '' : ' $t'}');
          }
          w.points += r.points;
          w.poked += r.poked;
          if (r.deepest > w.depth) {
            w.depth = r.deepest;
            final p = r.where!;
            w.where =
                '${move ?? 'standing'}${move == null ? '' : ' $t'} '
                '(${p.x.toStringAsFixed(2)}, ${p.y.toStringAsFixed(2)}, '
                '${p.z.toStringAsFixed(2)})';
          }
          for (final e in zones.entries) {
            w.zones[e.key] = (w.zones[e.key] ?? 0) + e.value;
          }
        }

        for (final (i, g) in garments.indexed) {
          // The skin it leaves showing.
          note(
            '${g.$1} | body',
            fit.bodyThrough(i, surfaces[i], zonePoints),
            const {},
          );
          // Every piece of a layer under it.
          for (final (k, u) in garments.indexed) {
            if (u.$2 >= g.$2) continue;
            final pair = '${g.$1} | ${u.$1}';
            parts[pair] = (g.$5.part.id, u.$5.part.id);
            final z = <String?, int>{};
            note(pair, fit.through(i, surfaces[i], points[k], byZone: z), z);
          }
        }
      }
      for (final e in here.entries) {
        final [pair, _] = e.key.split(' || ');
        if (e.value.through.isNotEmpty) {
          (failing[pair] ??= {}).add(baseName);
        }
        report['$baseName: ${e.key}'] = e.value;
      }
    }

    final lines = [
      for (final e in report.entries)
        if (e.value.poked > 0) e,
    ]..sort((a, b) => b.value.depth.compareTo(a.value.depth));
    final text = StringBuffer()
      ..writeln('${report.length} checks, ${lines.length} with points through')
      ..writeln(
        '(deepest mm, points through / covered, base: pair || poses, '
        'where, by zone)',
      );
    for (final e in lines) {
      final w = e.value;
      text.writeln(
        '${(w.depth * 1000).toStringAsFixed(1).padLeft(6)} '
        '${w.poked}/${w.points}  ${e.key}  @ ${w.where}  ${w.zones}'
        '${w.through.isEmpty ? '' : '  THROUGH in ${w.through.join(', ')}'}',
      );
    }

    // What comes through, by the parts' ids.
    final bodyFails = [
      for (final p in failing.keys)
        if (p.endsWith('| body')) '$p (${failing[p]!.join(', ')})',
    ];
    final found = <(String, String)>{
      for (final p in failing.keys)
        if (!p.endsWith('| body')) parts[p]!,
    };
    final listed = equipClashes.toSet();
    final unlisted = [
      for (final p in failing.keys)
        if (!p.endsWith('| body') && !listed.contains(parts[p]))
          '$p (${failing[p]!.join(', ')})',
    ];
    final stale = [
      if (_only.isEmpty)
        for (final c in listed)
          if (!found.contains(c)) '$c',
    ];
    final ids = found.toList()
      ..sort((a, b) => '${a.$1} ${a.$2}'.compareTo('${b.$1} ${b.$2}'));
    text
      ..writeln()
      ..writeln('Clashes found (${ids.length}):')
      ..writeln('const equipClashes = <(String, String)>[')
      ..writeAll([for (final c in ids) "  ('${c.$1}', '${c.$2}'),\n"])
      ..writeln('];')
      ..writeln('Skin through: $bodyFails')
      ..writeln('Not listed: $unlisted')
      ..writeln('Listed but no longer coming through: $stale');
    if (_out.isNotEmpty) {
      Directory(_out).createSync(recursive: true);
      File('$_out/equip_fit_report.txt').writeAsStringSync(text.toString());
    }
    // ignore: avoid_print
    print('took ${sw.elapsed}; ${ids.length} clashes');
    expect(bodyFails, isEmpty, reason: 'skin comes through');
    expect(unlisted, isEmpty, reason: 'pairs that come through, not listed');
    expect(
      stale,
      isEmpty,
      reason: 'listed clashes that no longer come through',
    );
  }, timeout: const Timeout(Duration(hours: 2)));
}
