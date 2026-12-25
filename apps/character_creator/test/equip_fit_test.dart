// The poke-through check of the garment pieces (equip plan, build steps
// 3 and 4; character_kit's equip_check.dart): every garment (see-through
// jackets too) on every body and size, posed through the game's moves,
// against the bare body it leaves showing and against every piece of the
// layers under it: necks, thighs and open edges (hems, cuffs, collars,
// open fronts) included. What comes through must be a listed clash
// (`equipClashes`; the bare body as `clashBody`), and every listed
// clash must still come through somewhere.
//
// Coming through: in the everyday poses (standing, walking, running)
// more than [everyday] (deepest, share of the points it covers, in one
// pose); in the fighting and other big moves, more than [bigMoves] (a
// deep bend may press a little through anything); three points at least.
// Within `openEdgeBand` of a garment's open edge what is under may come
// out from beneath it; a hand comes out of a sleeve through its end.
// Under a jacket a top's hood is the hood piece over the jacket's collar
// (owner, 2026-12-17): the top is checked without its own hood, and each
// hood piece against its jacket (the jacket coming through it is listed
// as (the top, the jacket)). A zipped jacket is worn as the top (the
// top comes off: `EquipPiece.replacesTop`), so no top is checked under it.
// Over bottoms a coat with a skirt of its own (`TopPart.hangsOverLegs`)
// is the file cut over them (the set's `overBottoms`): each is checked
// against its bottoms, under the coat's own name.
// Under armour worn over a top (`TopPart.overTop`) the top is its sleeves
// (the armour is its body): each top's sleeves are checked under each
// armour, listed as (the armour, the top).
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
        // (Under a jacket: without its own hood.)
        final unhooded = [
          for (var i = 0; i < garments.length; i++)
            garments[i].$5.hoodTriangles > 0
                ? fit.points(i, hood: false)
                : points[i],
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
          // A hood over a jacket's collar: against that jacket alone.
          if (hoodPartner(g.$1) case final partner?) {
            final k = garments.indexWhere((u) => u.$1 == partner);
            final pair = '${g.$1} | jacket';
            parts[pair] = (g.$5.part.id, garments[k].$5.part.id);
            final z = <String?, int>{};
            note(pair, fit.through(i, k, surfaces[i], points[k], byZone: z), z);
            continue;
          }
          if (isHoodPartner(g.$1)) continue;
          // A coat cut over some bottoms: over those (glass or not).
          if (bottomsPartner(g.$1) case (final coat, final bottoms)?) {
            for (final (k, u) in garments.indexed) {
              if (u.$5.slot != pieceBottoms || u.$5.part.id != bottoms) {
                continue;
              }
              final pair = '$coat | ${u.$1}';
              parts[pair] = (g.$5.part.id, u.$5.part.id);
              final z = <String?, int>{};
              note(
                pair,
                fit.through(i, k, surfaces[i], points[k], byZone: z),
                z,
              );
            }
            continue;
          }
          // A top's sleeves under armour: that armour over them alone.
          if (sleevesPartner(g.$1) case final partner?) {
            final k = garments.indexWhere((u) => u.$1 == partner);
            final pair = '$partner | ${g.$1}';
            parts[pair] = (garments[k].$5.part.id, g.$5.part.id);
            final z = <String?, int>{};
            note(pair, fit.through(k, i, surfaces[k], points[i], byZone: z), z);
            continue;
          }
          // (Armour over a top: the top under it is its sleeves, above.)
          final overTop =
              g.$5.part is TopPart && (g.$5.part as TopPart).overTop;
          // The skin it leaves showing.
          parts['${g.$1} | body'] = (g.$5.part.id, clashBody);
          note(
            '${g.$1} | body',
            fit.bodyThrough(i, surfaces[i], zonePoints),
            const {},
          );
          // Every piece of a layer under it.
          for (final (k, u) in garments.indexed) {
            if (u.$2 >= g.$2 || isHoodPartner(u.$1)) continue;
            if (sleevesPartner(u.$1) != null) continue;
            if (bottomsPartner(u.$1) != null) continue;
            // (Over bottoms it is the coat cut over them, above.)
            if (u.$5.slot == pieceBottoms &&
                g.$5.part is TopPart &&
                (g.$5.part as TopPart).hangsOverLegs) {
              continue;
            }
            if (overTop && u.$5.slot == pieceTop) continue;
            // (Zipped, a jacket is the top: the top is off under it.)
            if (g.$5.replacesTop && u.$5.slot == pieceTop) continue;
            final pair = '${g.$1} | ${u.$1}';
            parts[pair] = (g.$5.part.id, u.$5.part.id);
            final z = <String?, int>{};
            final under = g.$5.slot == pieceOuter ? unhooded[k] : points[k];
            note(pair, fit.through(i, k, surfaces[i], under, byZone: z), z);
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
    final found = <(String, String)>{for (final p in failing.keys) parts[p]!};
    final listed = equipClashes.toSet();
    final unlisted = [
      for (final p in failing.keys)
        if (!listed.contains(parts[p])) '$p (${failing[p]!.join(', ')})',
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
      ..writeln('Not listed: $unlisted')
      ..writeln('Listed but no longer coming through: $stale');
    if (_out.isNotEmpty) {
      Directory(_out).createSync(recursive: true);
      File('$_out/equip_fit_report.txt').writeAsStringSync(text.toString());
    }
    // ignore: avoid_print
    print('took ${sw.elapsed}; ${ids.length} clashes');
    expect(unlisted, isEmpty, reason: 'pairs that come through, not listed');
    expect(
      stale,
      isEmpty,
      reason: 'listed clashes that no longer come through',
    );
  }, timeout: const Timeout(Duration(hours: 2)));
}
