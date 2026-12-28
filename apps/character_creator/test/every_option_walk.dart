// What the Character and Weapon Creators' "every option" tests share: a
// walk over the creator's own pages. Each choice of each row is made, the
// design it gives goes through the export, and its file is compared with
// the file without it. The design's own JSON and its name in the file do
// not count: a game does not run our code.
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_creator/src/rows.dart';
import 'package:flutter/widgets.dart' show BuildContext;
import 'package:flutter_test/flutter_test.dart';

/// A .glb's JSON.
Map<String, Object?> glbHeadOf(Uint8List glb) {
  final len = ByteData.sublistView(glb).getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(Uint8List.sublistView(glb, 20, 20 + len)))
      as Map<String, Object?>;
}

/// A .glb's binary part.
Uint8List glbBinOf(Uint8List glb) {
  final len = ByteData.sublistView(glb).getUint32(12, Endian.little);
  return Uint8List.sublistView(glb, 28 + len);
}

int hashOf(Uint8List b, [int h = 0x3bf29ce484222325]) {
  final whole = b.offsetInBytes % 4 == 0 ? b.length ~/ 4 : 0;
  if (whole > 0) {
    for (final w in Uint32List.view(b.buffer, b.offsetInBytes, whole)) {
      h = (h ^ w) * 0x100000001b3;
      h ^= h >>> 29;
    }
  }
  for (var i = whole * 4; i < b.length; i++) {
    h = (h ^ b[i]) * 0x100000001b3;
    h ^= h >>> 29;
  }
  return h;
}

/// A number for what a file draws and plays: meshes, materials, pictures,
/// nodes and clips, without its name. (Not the file's extras: an option
/// that only changes what they say is not drawn.)
int printOf(Uint8List glb) {
  final j = glbHeadOf(glb);
  j.remove('extras');
  for (final list in ['scenes', 'skins']) {
    for (final e in (j[list] as List?) ?? const []) {
      (e as Map).remove('name');
    }
  }
  ((j['nodes']! as List).first as Map).remove('name');
  return hashOf(utf8.encode(jsonEncode(j)), hashOf(glbBinOf(glb)));
}

/// Each mesh, picture and material of a file by name, as a number: what a
/// smaller export and the full one must agree on.
Map<String, int> piecesOf(Uint8List glb) {
  final j = glbHeadOf(glb);
  final bin = glbBinOf(glb);
  final views = (j['bufferViews']! as List).cast<Map>();
  final accessors = (j['accessors']! as List).cast<Map>();
  int view(int i) {
    final at = (views[i]['byteOffset'] as int?) ?? 0;
    return hashOf(
      Uint8List.fromList(
        Uint8List.sublistView(bin, at, at + (views[i]['byteLength']! as int)),
      ),
    );
  }

  int accessor(int i) => view(accessors[i]['bufferView']! as int);
  // (A material's picture by name: a file with more pictures numbers them
  // differently.)
  final textures = (j['textures'] as List? ?? const []).cast<Map>();
  String material(Map m) {
    final t = (m['pbrMetallicRoughness'] as Map?)?['baseColorTexture'] as Map?;
    if (t == null) return jsonEncode(m);
    final image = textures[t['index']! as int]['source']! as int;
    return jsonEncode({
      ...m,
      'pbrMetallicRoughness': {
        ...m['pbrMetallicRoughness']! as Map,
        'baseColorTexture': {
          ...t,
          'index': ((j['images']! as List)[image] as Map)['name'],
        },
      },
    });
  }

  return {
    for (final m in (j['meshes']! as List).cast<Map>())
      for (final (i, p) in (m['primitives']! as List).cast<Map>().indexed) ...{
        '${m['name']} $i faces': accessor(p['indices']! as int),
        for (final a in (p['attributes']! as Map).entries)
          '${m['name']} $i ${a.key}': accessor(a.value as int),
      },
    for (final i in (j['images']! as List).cast<Map>())
      'picture ${i['name']}': view(i['bufferView']! as int),
    for (final m in (j['materials']! as List).cast<Map>())
      'material ${m['name']}': hashOf(utf8.encode(material(m))),
  };
}

/// A context for the actions that ask for nothing.
class NoScreen extends Fake implements BuildContext {}

/// One design's JSON and the look (index) it is exported in.
typedef Shot = (Map<String, Object?> design, int look);

/// Makes files on a few isolates and keeps each one's number.
class Bench {
  Bench(this.print);

  /// A top-level function: a shot to its file's number.
  final int Function(Shot) print;
  final _have = <String, int>{};

  static String _key(Shot s) => '${s.$2}${jsonEncode(s.$1)}';
  int operator [](Shot s) => _have[_key(s)]!;

  /// How many files were made.
  int get files => _have.length;

  Future<void> make(Iterable<Shot> shots) async {
    final left = <String, Shot>{
      for (final s in shots)
        if (!_have.containsKey(_key(s))) _key(s): s,
    };
    final all = await spread(print, left.values.toList());
    for (final (i, k) in left.keys.indexed) {
      _have[k] = all[i];
    }
  }
}

/// A top-level function and what to give it.
typedef _Task = (Object? Function(Object?) job, Object? arg, SendPort back);

final _workers = <SendPort>[];

void _work(SendPort ready) {
  final tasks = ReceivePort();
  ready.send(tasks.sendPort);
  tasks.listen((m) {
    final (job, arg, back) = m as _Task;
    try {
      back.send((true, job(arg)));
    } on Object catch (e, s) {
      back.send((false, '$e\n$s'));
    }
  });
}

/// [job] over [list] on as many isolates as there are processors (four at
/// most; kept while the file runs, warmed up), in the list's order. [job]:
/// a top-level function.
Future<List<R>> spread<A, R>(R Function(A) job, List<A> list) async {
  if (list.isEmpty) return const [];
  while (_workers.length <
      math.max(1, math.min(4, Platform.numberOfProcessors))) {
    final ready = ReceivePort();
    await Isolate.spawn(_work, ready.sendPort);
    _workers.add(await ready.first as SendPort);
  }
  final call = _untyped(job);
  final out = List<R?>.filled(list.length, null);
  var next = 0;
  await Future.wait([
    for (final w in _workers)
      () async {
        while (next < list.length) {
          final i = next++;
          final back = ReceivePort();
          w.send((call, list[i], back.sendPort));
          final (ok, r) = await back.first as (bool, Object?);
          if (!ok) throw StateError('The export failed: $r');
          out[i] = r as R;
        }
      }(),
  ]);
  return out.cast<R>();
}

Object? Function(Object?) _untyped<A, R>(R Function(A) job) =>
    (a) => job(a as A);

/// A page opened on a design: its rows, and [after]: what a change makes
/// of the design (put back afterwards; null: refused).
typedef Opened<D> = ({
  List<PageRow> rows,
  D? Function(void Function() change) after,
});

/// One option on a design: what it makes of it.
class _Made<D> {
  _Made(this.choice, this.result, {this.note, this.on = false});
  final String choice;

  /// Whether the row says it is what the design has already.
  final bool on;

  /// The design with it (null: it cannot be chosen here, [note]).
  final D? result;
  final String? note;
}

/// A row met on a design.
class _Seen<D> {
  _Seen(this.key, this.state, this.options, {this.apart = true, this.asMade});
  final String key;

  /// Whether no two options may give the same file (not a number's two
  /// ends: a hue's are the same red).
  final bool apart;
  final D state;

  /// The choice that is the same as the row's first by what it is.
  final String? asMade;
  final List<_Made<D>> options;
}

/// The options of one page, walked: [open] opens it.
class OptionWalk<D> {
  OptionWalk({
    required this.page,
    required this.starts,
    required this.open,
    required this.json,
    required this.bench,
    this.context,
    this.put,
    this.asMade,
    this.flat = false,
    this.typed = const {},
    this.elsewhere = const [],
    this.others = const [],
    this.looks = const [0],
    this.exceptions = const {},
  });

  final String page;

  /// The designs the walk starts from: the first, then others for the
  /// rows and choices it does not have.
  final List<D> starts;
  final Opened<D> Function(D d) open;
  final Map<String, Object?> Function(D d) json;
  final Bench bench;

  /// What [row] belongs to (the hat its colours are of): the row is then
  /// checked for each. Null: once is enough.
  final String? Function(D d, List<PageRow> rows, PageRow row)? context;

  /// [d] with [of] (a [context]) put on, to look for its rows there (null:
  /// it does not go on this one).
  final D? Function(D d, String of)? put;

  /// The choice of a row that is by what it is the same as its first, "As
  /// made" (a part made in the main colour, set to the main colour): it may
  /// give the same file as that one. Told from the parts, never a list.
  final String? Function(D d, PageRow row)? asMade;

  /// Its one row's choices bring no rows of their own (whole outfits):
  /// the page is opened again on the last of them only, to see that this
  /// still holds, not on each (slow).
  final bool flat;

  /// The rows that open a screen to ask for something, and what an answer
  /// makes of the design.
  final Map<String, D Function(D d)> typed;

  /// More designs an option is looked for on when it does not show.
  final List<D> elsewhere;

  /// Designs the page is walked from again for what still does not show.
  final List<D> others;

  /// The looks tried, in order.
  final List<int> looks;

  /// `page | row` or `page | row | choice` to why it is not in the file.
  final Map<String, String> exceptions;

  /// The options that are the same as their row's first ([asMade]).
  final doubles = <String>{};

  /// How many options were checked, and what is wrong with them.
  int options = 0;
  final problems = <String>[];

  /// What does not show, with what it looks like.
  final missing = <String, String>{};

  String _key(D d) => jsonEncode(json(d));

  static int _far(int a, int b) => [
    for (final s in [16, 8, 0]) ((a >> s & 255) - (b >> s & 255)).abs(),
  ].fold(0, (x, y) => x + y);

  /// [want]: these choices of a choice row alone.
  List<_Made<D>> _optionsOf(
    D d,
    Opened<D> p,
    PageRow row, [
    Set<String>? want,
  ]) {
    _Made<D> made(String choice, void Function() change, {bool on = false}) =>
        _Made(choice, p.after(change), note: 'refused', on: on);
    switch (row) {
      case ChoiceRow():
        return [
          for (final (i, name) in _names(row).indexed)
            if (want?.contains(name) ?? true)
              () {
                final c = row.choices[i];
                final note = c.selected ? null : c.note;
                return note != null
                    ? _Made<D>(name, null, note: note)
                    : made(
                        name,
                        c.pick,
                        on: c.selected && row.kind == ChoiceKind.one,
                      );
              }(),
        ];
      case ColourRow():
        final now = row.value ?? row.noneShows;
        final to = [
          for (final c in row.palette)
            if (c.$2 != row.value) c.$2,
        ].reduce((a, b) => _far(b, now ?? 0) > _far(a, now ?? 0) ? b : a);
        return [
          made('another colour', () => row.onPick(to)),
          if (row.allowNone && row.value != null)
            made(row.noneLabel, () => row.onPick(null)),
        ];
      case NumberRow():
        return [
          made('low', () => row.onChanged(row.min)),
          made('high', () => row.onChanged(row.max)),
          made('middle', () => row.onChanged((row.min + row.max) / 2)),
        ];
      case SwitchRow():
        return [
          made(row.value ? 'off' : 'on', () => row.onChanged(!row.value)),
          made(row.value ? 'on' : 'off', () => row.onChanged(row.value)),
        ];
      case ActionRow():
        if (typed[row.id] case final answer?) {
          return [_Made('answered', answer(d))];
        }
        return [
          made('done', () {
            if (row.run(NoScreen()) is Future) {
              throw StateError(
                '$page | ${row.id} opens a screen: say in `typed` what an '
                'answer to it makes',
              );
            }
          }),
        ];
      default:
        throw StateError('$page: a kind of row the walk does not know: $row');
    }
  }

  String _name(D d, List<PageRow> rows, PageRow row) {
    final of = context?.call(d, rows, row);
    return of == null ? rowKey(row) : '${rowKey(row)} @ $of';
  }

  /// The rows of the page on [d]: with [met], only what is not in it yet
  /// (rows, and choices of a row that offers more here), put in it; with
  /// [only], those rows and choices alone.
  Iterable<_Seen<D>> _rowsOn(
    D d, {
    Map<String, Set<String>>? met,
    Map<String, Set<String>>? only,
  }) sync* {
    final p = open(d);
    final rows = uniqueRows(p.rows);
    for (final r in rows) {
      if (!r.selectable) continue;
      final key = _name(d, rows, r);
      Set<String>? want = only?[key];
      if (only != null && want == null) continue;
      if (met != null) {
        final names = r is ChoiceRow ? _names(r).toSet() : const {''};
        final had = met[key];
        want = had == null ? null : names.difference(had);
        if (want?.isEmpty ?? false) continue;
        (met[key] ??= {}).addAll(names);
      }
      yield _Seen(
        key,
        d,
        _optionsOf(d, p, r, want),
        apart: r is! NumberRow,
        asMade: asMade?.call(d, r),
      );
    }
  }

  /// A choice row's choices by name (a second of the same name numbered).
  static List<String> _names(ChoiceRow row) {
    final names = <String>{};
    return [
      for (final (i, c) in row.choices.indexed)
        names.add(c.label) ? c.label : '${c.label} ($i)',
    ];
  }

  /// The numbers of [s]'s options by choice that show in look [look]: their
  /// file is not the one without them nor another option's.
  Set<String> _shows(
    _Seen<D> s,
    int look,
    Map<String, String> why,
    Set<String> twins,
  ) {
    int print(D d) => bench[(json(d), look)];
    final was = print(s.state), wasKey = _key(s.state);
    final out = <String>{};
    final first = <int, String>{};
    for (final o in s.options) {
      final r = o.result;
      if (r == null) {
        why[o.choice] ??= 'cannot be chosen: ${o.note}';
        continue;
      }
      final n = print(r), key = _key(r);
      final twin = first[n];
      final same = o.on || key == wasKey;
      if (o.choice == s.asMade) {
        if (n == was || twin != null) doubles.add('${s.key} | ${o.choice}');
        out.add(o.choice);
        continue;
      }
      if (o.choice == 'middle' &&
          !s.apart &&
          s.options.any(
            (x) => x.result != null && print(x.result as D) != was,
          )) {
        // (Only for a number whose two ends look alike: else it may be
        // where the design is already.)
        out.add(o.choice);
        continue;
      }
      if (n == was && !same) {
        why[o.choice] = 'the file is as without it';
      } else if (twin != null && s.apart) {
        why[o.choice] = 'the file is as with "$twin"';
        twins.add(twin);
      } else if (n == was &&
          !s.options.any(
            (x) => x.result != null && print(x.result as D) != n,
          )) {
        why[o.choice] ??= 'nothing changes';
      } else {
        out.add(o.choice);
      }
      first[n] ??= o.choice;
    }
    return out;
  }

  Iterable<Shot> _shotsOf(_Seen<D> s, int look) => [
    (json(s.state), look),
    for (final o in s.options)
      if (o.result case final D r) (json(r), look),
  ];

  /// Every row met on the way from [from] and where it was met first, and
  /// every design made on the way.
  (List<_Seen<D>>, List<D>) _explore(List<D> from) {
    final met = <String, Set<String>>{};
    final seen = <_Seen<D>>[];
    final states = <String, D>{};
    var next = from;
    while (next.isNotEmpty) {
      final found = <D>[];
      for (final d in next) {
        for (final s in _rowsOn(d, met: met)) {
          seen.add(s);
          for (final o in s.options) {
            if (o.result case final D r) {
              final k = _key(r);
              if (!states.containsKey(k)) {
                states[k] = r;
                found.add(r);
              }
            }
          }
        }
      }
      next = flat && found.isNotEmpty ? [found.last] : found;
      if (flat && {for (final s in seen) s.key}.length != 1) {
        throw StateError('$page has other rows now: it is not flat');
      }
    }
    return (seen, [...states.values]);
  }

  /// Walks the page: every row met on the way is checked where it is met
  /// first; what does not show there is looked for on the other designs.
  Future<void> walk() async {
    final clock = Stopwatch()..start();
    final (seen, states) = _explore(starts);
    log('$page: explored in ${clock.elapsed}');
    // (What does not show yet, by row.)
    final left = <String, (Set<String>, Map<String, String>)>{};
    // (Whose file a choice's was the same as, and one that showed: a row
    // is looked at again with those only.)
    final with_ = <String, Set<String>>{};
    for (final s in seen) {
      (left[s.key] ??= (
        {},
        {},
      )).$1.addAll([for (final o in s.options) o.choice]);
    }
    options = left.values.fold(0, (a, r) => a + r.$1.length);
    // (How often a choice was looked for in one round: not for ever.)
    var tries = <(String, String), int>{};
    Future<void> look(Iterable<_Seen<D>> where, int look) async {
      // (Only where a choice still looked for changes the design, and not
      // for ever.)
      final use = [
        for (final s in where)
          if (left[s.key] case (final open, _)
              when s.options.any(
                (o) =>
                    open.contains(o.choice) &&
                    (o.result != null || identical(where, seen)) &&
                    (tries[(s.key, o.choice)] ?? 0) < 24,
              ))
            s,
      ];
      await bench.make([for (final s in use) ..._shotsOf(s, look)]);
      for (final s in use) {
        // (Looked at twice here, and all of it shown the first time.)
        final (open, why) = left[s.key] ?? (<String>{}, <String, String>{});
        if (open.isEmpty) continue;
        final shown = _shows(s, look, why, with_[s.key] ??= {});
        open.removeAll(shown);
        if (shown.isNotEmpty) with_[s.key]!.add(shown.first);
        if (open.isEmpty) left.remove(s.key);
        for (final c in open) {
          tries[(s.key, c)] = (tries[(s.key, c)] ?? 0) + 1;
        }
      }
    }

    // ([dress]: with the part a row belongs to put on each.)
    Future<void> on(Iterable<D> designs, {bool dress = false}) async {
      tries = {};
      for (final d in designs) {
        if (left.isEmpty) return;
        final only = {
          for (final e in left.entries)
            e.key: {...e.value.$1, ...?with_[e.key]},
        };
        final parts = {
          for (final k in only.keys)
            if (put != null && k.contains(' @ '))
              k.substring(k.indexOf(' @ ') + 3),
        };
        final here = [
          ..._rowsOn(d, only: only),
          if (dress)
            for (final of in parts)
              if (put!(d, of) case final D worn) ..._rowsOn(worn, only: only),
        ];
        for (final l in looks) {
          await look(here, l);
        }
      }
    }

    for (final l in looks) {
      await look(seen, l);
    }
    log(
      '$page: not at first: ${[for (final e in left.entries)
        if (!e.key.startsWith('Reset')) '${e.key} ${e.value.$1}']}',
    );
    log('$page: first looks by ${clock.elapsed}');
    // (First on what the row's own other options made: a colour put back to
    // its own where it was another.)
    await on([
      for (final s in seen)
        if (left.containsKey(s.key))
          for (final o in s.options.take(4)) ?o.result,
    ]);
    await on(elsewhere, dress: true);
    log('$page: elsewhere by ${clock.elapsed}');
    await on(states);
    for (final d in others) {
      tries = {};
      if (left.isEmpty) break;
      final (more, _) = _explore([d]);
      for (final l in looks) {
        await look(more, l);
      }
    }
    for (final MapEntry(key: k, value: (open, why)) in left.entries) {
      for (final c in open) {
        missing['$page | $k | $c'] = why[c] ?? '?';
      }
    }
    // Against the list: what is missing must be on it, what is on it must
    // be missing still.
    final used = <String>{};
    for (final MapEntry(key: k, value: v) in missing.entries) {
      final row = k.substring(0, k.lastIndexOf(' | '));
      final on = [k, row].where(exceptions.containsKey).firstOrNull;
      if (on == null) {
        problems.add('NOT IN THE FILE: $k ($v)');
      } else {
        used.add(on);
      }
    }
    for (final e in exceptions.keys) {
      if (!e.startsWith('$page | ')) continue;
      if (!used.contains(e)) {
        problems.add('OUT OF DATE, it shows now or is gone: $e');
        continue;
      }
      // (A whole row listed: every choice of it is missing.)
      for (final o in [
        for (final s in seen)
          if ('$page | ${s.key}' == e) ...s.options,
      ]) {
        if (!missing.containsKey('$e | ${o.choice}')) {
          problems.add('OUT OF DATE, it shows now: $e | ${o.choice}');
        }
      }
    }
  }

  static void log(String s) {
    // ignore: avoid_print
    if (Platform.environment['OPTIONS_LOG'] != null) print(s);
  }

  /// Prints the count and fails on what is wrong.
  void report() {
    // ignore: avoid_print
    print(
      '$page: $options options, ${missing.length} listed'
      '${doubles.isEmpty ? '' : ', ${doubles.length} the same as "As made"'}',
    );
    expect(problems, isEmpty, reason: problems.join('\n'));
  }
}
