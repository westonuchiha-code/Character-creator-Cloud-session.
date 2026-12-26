// Every move on the hard cases: each character of the spread
// (test/move_fit_common.dart) exported with every move, read back, and
// measured at several moments of every clip for where it runs into
// itself or the floor (lib/src/move_fit.dart). In parts of about a
// minute, one character each, so it can be run again:
//
//   cd apps/character_creator
//   flutter test tool/move_fit_test.dart --dart-define=OUT=/some/dir
//       --dart-define=PART=juno     (one of the spread; writes juno.json)
//   flutter test tool/move_fit_test.dart --dart-define=PART=base
//       (writes lib/src/move_fit_base.dart: what the export's fit
//        markers measure every character against)
//   flutter test tool/move_fit_test.dart --dart-define=OUT=/some/dir
//       --dart-define=PART=report   (reads every .json there: worst.md,
//                                    worst.json for move_fit_sheet_test)
//
// MOVES=a,b: just those moves. MOMENTS=12: moments a move. WORST=40.
import 'dart:convert';
import 'dart:io';

import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/move_fit.dart';
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test/move_fit_common.dart';

const _out = String.fromEnvironment('OUT', defaultValue: 'build/move_fit');
const _part = String.fromEnvironment('PART');
const _only = String.fromEnvironment('MOVES');
const _moments = int.fromEnvironment('MOMENTS', defaultValue: 12);
const _worst = int.fromEnvironment('WORST', defaultValue: 40);

Future<void> _measure(String name) async {
  final design = moveFitSpread.firstWhere((c) => c.$1 == name).$2;
  final watch = Stopwatch()..start();
  final x = await MoveFitExport.of(design, cache: _cached(name));
  final exported = watch.elapsedMilliseconds;
  final rows = <Map<String, Object?>>[];
  final ids = _only.isEmpty ? x.moveIds : _only.split(',');
  for (final id in ids) {
    final d = moveById(id)!.duration;
    for (final (k, kind) in moveFitKinds.indexed) {
      var worst = 0.0, at = 0.0, count = 0;
      MoveFitHit? hit;
      for (var i = 0; i < _moments; i++) {
        final t = d * i / _moments;
        x.pose(id, t);
        // (measured once a moment; kept for every kind)
        final all = _cache(x, id, i);
        final h = all[k];
        final over = h.depth - x.body.rest[k].depth.clamp(0, 1);
        if (over > worst) {
          worst = over;
          at = t;
          hit = h;
          count = h.count;
        }
      }
      if (hit == null || worst < 0.004 * x.size) continue;
      rows.add({
        'character': name,
        'move': id,
        'kind': kind,
        'mm': double.parse((worst / x.size * 1000).toStringAsFixed(1)),
        't': double.parse(at.toStringAsFixed(3)),
        'samples': count,
        'part': moveFitParts[hit.part],
        'into': hit.into < 0 ? 'floor' : moveFitParts[hit.into],
        'at': [
          for (final v in [hit.at.x, hit.at.y, hit.at.z])
            double.parse(v.toStringAsFixed(3)),
        ],
      });
    }
    _hits.clear();
  }
  Directory(_out).createSync(recursive: true);
  File('$_out/$name.json').writeAsStringSync(
    const JsonEncoder.withIndent(' ').convert({
      'character': name,
      'size': x.size,
      'moves': ids.length,
      'moments': _moments,
      'rest': {
        for (final (k, kind) in moveFitKinds.indexed)
          kind: double.parse(
            (x.body.rest[k].depth / x.size * 1000).toStringAsFixed(1),
          ),
      },
      'restWhere': {
        for (final (k, kind) in moveFitKinds.indexed)
          if (x.body.rest[k].part >= 0)
            kind:
                '${moveFitParts[x.body.rest[k].part]} in '
                '${x.body.rest[k].into < 0 ? 'floor' : moveFitParts[x.body.rest[k].into]} '
                'at ${x.body.rest[k].at} (${x.body.rest[k].count})',
      },
      'samples': {
        for (final (i, n) in x.body.samples.indexed) moveFitParts[i]: n,
      },
      'rows': rows,
    }),
  );
  // ignore: avoid_print
  print(
    '$name: ${ids.length} moves, ${rows.length} rows; export '
    '$exported ms, measuring ${watch.elapsedMilliseconds - exported} ms',
  );
}

final _hits = <int, List<MoveFitHit>>{};
List<MoveFitHit> _cache(MoveFitExport x, String id, int i) =>
    _hits[i] ??= x.body.measure();

void _report() {
  final rows = <Map<String, Object?>>[];
  final heads = <String>[];
  for (final f in Directory(_out).listSync().whereType<File>()) {
    if (!f.path.endsWith('.json') || f.path.endsWith('worst.json')) continue;
    final j = jsonDecode(f.readAsStringSync());
    if (j is! Map<String, Object?> || j['rows'] == null) continue;
    rows.addAll((j['rows'] as List).cast());
    heads.add('- ${j['character']}: standing ${j['rest']}');
  }
  rows.sort((a, b) => (b['mm'] as num).compareTo(a['mm'] as num));
  final md = StringBuffer()
    ..writeln('# Move fit: every move on the hard cases')
    ..writeln()
    ..writeln(
      'mm at Juno\'s size, over what already touches standing '
      '(below); the worst moment of each.',
    )
    ..writeln()
    ..writeln(heads.join('\n'))
    ..writeln();
  // By kind: how many moves over 1, 2, 4 cm.
  md.writeln('| kind | rows | >10 mm | >20 mm | >40 mm |');
  md.writeln('|---|---|---|---|---|');
  for (final kind in moveFitKinds) {
    final of = rows.where((r) => r['kind'] == kind).toList();
    int over(num mm) => of.where((r) => (r['mm'] as num) > mm).length;
    md.writeln(
      '| $kind | ${of.length} | ${over(10)} | ${over(20)} | ${over(40)} |',
    );
  }
  // The worst: one a (move, kind), on the character it is worst on.
  final seen = <String>{};
  final worst = <Map<String, Object?>>[];
  final perKind = <String, int>{};
  for (final r in rows) {
    if (!seen.add('${r['move']} ${r['kind']}')) continue;
    worst.add(r);
  }
  md
    ..writeln()
    ..writeln('## Worst, one a move and kind (${worst.length})')
    ..writeln()
    ..writeln(
      '| mm | kind | move | character | t | part | into | samples | on how many |',
    )
    ..writeln('|---|---|---|---|---|---|---|---|---|');
  for (final r in worst.take(400)) {
    final others = rows
        .where(
          (o) =>
              o['move'] == r['move'] &&
              o['kind'] == r['kind'] &&
              (o['mm'] as num) > 10,
        )
        .length;
    md.writeln(
      '| ${r['mm']} | ${r['kind']} | ${r['move']} | ${r['character']} | '
      '${r['t']} | ${r['part']} | ${r['into']} | ${r['samples']} | $others |',
    );
    perKind[r['kind'] as String] = (perKind[r['kind']] ?? 0) + 1;
  }
  File('$_out/worst.md').writeAsStringSync(md.toString());
  File('$_out/worst.json').writeAsStringSync(
    const JsonEncoder.withIndent(' ').convert(worst.take(_worst).toList()),
  );
  File('$_out/all.json').writeAsStringSync(jsonEncode(rows));
  // ignore: avoid_print
  print(md.toString().split('## Worst').first);
}

/// CACHE=dir: the exports are kept there (`name.glb`) and read back the
/// next time; empty it when a design, a move or the exporter changes.
const _glbCache = String.fromEnvironment('CACHE');
File? _cached(String name) {
  if (_glbCache.isEmpty) return null;
  Directory(_glbCache).createSync(recursive: true);
  return File('$_glbCache/$name.glb');
}

/// The base bodies the fit markers measure every character against.
const _bases = ['juno', 'kei'];

/// Writes lib/src/move_fit_base.dart: what every clip (every loadout's)
/// measures on the base bodies, the worst of them, as the export itself
/// measures it (glb_moves.dart's bakeGlbClip).
void _base() {
  moveFitKeepMeasured = true;
  final worst = <String, List<int>>{};
  for (final name in _bases) {
    final design = moveFitSpread.firstWhere((c) => c.$1 == name).$2;
    final model = buildModelJob((design.toJson(), FacetLook.ps1.index));
    final clips = glbClips(
      model,
      loadout: designLoadout(design),
      all: true,
      allLoadouts: true,
    );
    for (final c in clips) {
      final m = ((c.extras['fit'] as Map?)?['measured'] as List?)?.cast<int>();
      if (m == null) continue;
      final had = worst[c.name];
      worst[c.name] = [
        for (final (k, v) in m.indexed) had == null || v > had[k] ? v : had[k],
      ];
    }
  }
  moveFitKeepMeasured = false;
  final names = worst.keys.toList()..sort();
  File('lib/src/move_fit_base.dart').writeAsStringSync('''
// Written by tool/move_fit_test.dart (PART=base). Do not edit by hand.
//
// How deep each move goes into the body on the base bodies, the worst of
// them (${_bases.join(', ')}), for each of move_fit.dart's moveFitKinds,
// in thousandths of the figure's size (millimetres on a body of Juno's
// size): what a character's own clips are measured against for their fit
// markers. Write it again when a move, a base body or the measuring
// changes.
const moveFitBase = <String, List<int>>{
${[for (final n in names) "  '$n': ${worst[n]},"].join('\n')}
};
''');
  // ignore: avoid_print
  print('${names.length} clips');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('move fit: $_part', () async {
    if (_part == 'report') {
      _report();
    } else if (_part == 'base') {
      _base();
    } else if (_part.isEmpty) {
      // ignore: avoid_print
      print(
        'PART=one of ${moveFitSpread.map((c) => c.$1).join(', ')}, '
        'or report',
      );
    } else {
      await _measure(_part);
    }
  }, timeout: const Timeout(Duration(minutes: 30)));
}
