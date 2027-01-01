// What the "every option" tests share: each choice of each row of a
// creator's own pages is made on a design, the design goes through the
// real export job, and the files are compared. The design's own JSON in
// the file does not count: a game does not run our code.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_creator/src/rows.dart';
import 'package:flutter/widgets.dart' show BuildContext, SizedBox;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Builder;

/// A .glb's JSON.
Map<String, Object?> glbHead(Uint8List glb) {
  final len = ByteData.sublistView(glb).getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(Uint8List.sublistView(glb, 20, 20 + len)))
      as Map<String, Object?>;
}

/// A .glb's binary part.
Uint8List glbBody(Uint8List glb) {
  final len = ByteData.sublistView(glb).getUint32(12, Endian.little);
  return Uint8List.sublistView(glb, 28 + len);
}

int _hash(List<int> bytes, [int h = 0x3bf29ce484222325]) {
  for (final b in bytes) {
    h = (h ^ b) * 0x100000001b3;
  }
  return h;
}

/// What a file is, as numbers to compare: [drawn], everything a viewer
/// draws or switches (meshes, materials, pictures, nodes and whether they
/// show); [data], what its extras say (the design left out); [pieces],
/// each mesh's and each picture's own bytes.
typedef GlbPrint = ({int drawn, int data, List<int> pieces});

GlbPrint printOfGlb(Uint8List glb, {bool pieces = false}) {
  final json = glbHead(glb), bin = glbBody(glb);
  final said = <Object?>[];
  Object? drawn(Object? v) => switch (v) {
    final Map m => {
      for (final e in m.entries)
        if (e.key == 'extras')
          'extras': () {
            said.add({...e.value as Map}..remove('design'));
            return null;
          }()
        else
          e.key: drawn(e.value),
    },
    final List l => [for (final x in l) drawn(x)],
    _ => v,
  };
  final look = drawn(json);
  final views = (json['bufferViews'] as List).cast<Map>();
  Uint8List view(int i) {
    final at = views[i]['byteOffset'] as int? ?? 0;
    return Uint8List.sublistView(bin, at, at + (views[i]['byteLength'] as int));
  }

  int accessor(int i) =>
      _hash(view(((json['accessors'] as List)[i] as Map)['bufferView'] as int));
  return (
    drawn: _hash(bin, _hash(utf8.encode(jsonEncode(look)))),
    data: _hash(utf8.encode(jsonEncode(said))),
    pieces: !pieces
        ? const []
        : [
            for (final m in json['meshes'] as List)
              for (final p in (m as Map)['primitives'] as List)
                [
                  accessor((p as Map)['indices'] as int),
                  for (final a in const [
                    'POSITION',
                    'NORMAL',
                    'TEXCOORD_0',
                    'COLOR_0',
                  ])
                    // (None is told apart: a lamp's halo has no picture,
                    // so no TEXCOORD_0.)
                    switch ((p['attributes'] as Map)[a]) {
                      final int i => accessor(i),
                      _ => _hash(utf8.encode('no $a')),
                    },
                ].fold(0, (h, x) => (h ^ x) * 0x100000001b3),
            for (final i in json['images'] as List? ?? const [])
              _hash(view((i as Map)['bufferView'] as int)),
          ],
  );
}

/// What an export of several files is: each file's own print, by its name
/// ([files]: a .glb's or a picture's bytes, by the name's ending).
GlbPrint printOfFiles(Map<String, Uint8List> files) {
  var drawn = 0, data = 0;
  for (final MapEntry(key: name, value: bytes) in files.entries) {
    final p = name.endsWith('.glb')
        ? printOfGlb(bytes)
        : (drawn: _hash(bytes), data: 0, pieces: const <int>[]);
    drawn = _hash(utf8.encode('$name ${p.drawn}'), drawn);
    data = _hash(utf8.encode('$name ${p.data}'), data);
  }
  return (drawn: drawn, data: data, pieces: const []);
}

/// Exports designs on a few isolates and keeps each file's [GlbPrint].
/// [job]: a top-level function, a design's JSON to its .glb, or to all
/// its files by name.
class ExportBench {
  ExportBench(this.job, {int? workers})
    : workers =
          workers ?? math.max(1, math.min(4, Platform.numberOfProcessors));
  final Object Function(Map<String, Object?>) job;
  final int workers;
  final _done = <String, Future<GlbPrint>>{};
  final _idle = <SendPort>[];
  final _waiting = <Completer<SendPort>>[];
  final _isolates = <Isolate>[];
  bool _started = false;

  /// How many files were written.
  int get files => _done.length;

  static void _work((SendPort, Object Function(Map<String, Object?>)) a) {
    final jobs = ReceivePort();
    a.$1.send(jobs.sendPort);
    jobs.listen((m) {
      final (Map<String, Object?> design, bool pieces, SendPort back) =
          m as (Map<String, Object?>, bool, SendPort);
      try {
        final made = a.$2(design);
        back.send(
          made is Map<String, Uint8List>
              ? printOfFiles(made)
              : printOfGlb(made as Uint8List, pieces: pieces),
        );
      } catch (e, s) {
        back.send('$e\n$s');
      }
    });
  }

  Future<SendPort> _worker() async {
    if (!_started) {
      _started = true;
      for (var i = 0; i < workers; i++) {
        final ready = ReceivePort();
        _isolates.add(await Isolate.spawn(_work, (ready.sendPort, job)));
        _free(await ready.first as SendPort);
      }
    }
    if (_idle.isNotEmpty) return _idle.removeLast();
    final c = Completer<SendPort>();
    _waiting.add(c);
    return c.future;
  }

  void _free(SendPort p) =>
      _waiting.isEmpty ? _idle.add(p) : _waiting.removeAt(0).complete(p);

  /// What the file of the design [json] holds.
  Future<GlbPrint> export(Map<String, Object?> json, {bool pieces = false}) =>
      _done['$pieces${jsonEncode(json)}'] ??= () async {
        final w = await _worker();
        final back = ReceivePort();
        w.send((json, pieces, back.sendPort));
        final r = await back.first;
        _free(w);
        if (r is String) throw StateError('The export failed: $r');
        return r as GlbPrint;
      }();

  void close() {
    for (final i in _isolates) {
      i.kill(priority: Isolate.immediate);
    }
  }
}

/// A context for a row's action that only hands it on.
final BuildContext rowContext = Builder(builder: (_) => const SizedBox())
    .createElement();

/// A page open on a design: its rows, the design as it is now, and
/// whether a row only changed how the creator shows it.
typedef OpenPage<D> = ({
  List<PageRow> rows,
  D Function() design,
  bool Function() showed,
});

/// A creator whose every option is checked.
abstract class EveryOption<D> {
  /// Its pages' names ("Wheels / Rims").
  List<String> get pages;

  /// Page [page] opened on [d].
  OpenPage<D> open(int page, D d);

  /// The designs the options are tried on: the plain ones first (every
  /// base), then ones with a single option chosen, then mixes.
  List<D> get states;

  /// How many of [states] are the plain ones.
  int get plain;

  Map<String, Object?> json(D d);

  /// [picked] with only what the row [id] sets changed from [from] (a
  /// choice may bring others along); null: it cannot stand alone.
  D? alone(D from, D picked, String id) => picked;

  /// The variants an [ActionRow] makes of [d] (those that ask for
  /// something); null: just run it.
  List<(String, FutureOr<D> Function())>? asked(int page, D d, ActionRow row) =>
      null;

  /// Rows that only change how the creator shows the thing, by id (a
  /// trailing '*': any id that starts so): why, and what in the file a
  /// game does the same with (checked by [proof]).
  Map<String, (String why, bool Function(Map<String, Object?> file) proof)>
  get previews;

  /// Options that change nothing drawn, only a field of the extras: by
  /// 'row' or 'row = choice', where a game reads it.
  Map<String, String> get dataOnly;

  /// Options whose only trace is the design's own JSON: why.
  Map<String, String> get missing;

  ExportBench get bench;

  /// A real file of [d] (for the previews' proof).
  Uint8List file(D d);

  // ---------------------------------------------------------- the check

  /// The rows ('page/id') that only changed the view.
  final _views = <String>{};
  String _key(D d) => jsonEncode(json(d));

  /// What else than its name tells one list of choices of the row [id]
  /// from another (a graphic's own colourways: the graphic).
  String within(D d, String id) => '';

  /// Where each row of each page is shown: page, then row id (and the
  /// choices it offers: a row that offers others elsewhere is checked
  /// there too), then the states (indices of [states]).
  late final List<Map<(String, String), List<int>>> shown = [
    for (var p = 0; p < pages.length; p++)
      () {
        final out = <(String, String), List<int>>{};
        for (final (i, d) in states.indexed) {
          for (final r in uniqueRows(open(p, d).rows)) {
            if (!r.selectable) continue;
            final id = rowKey(r);
            final offers = r is ChoiceRow
                ? r.choices.map((c) => c.label).join('|')
                : '';
            (out[(id, '${within(d, id)}|$offers')] ??= []).add(i);
          }
        }
        return out;
      }(),
  ];

  /// The choices [row] offers on [d]: a name, and the design each makes
  /// (null: it cannot be made here).
  List<(String, FutureOr<D?> Function())> variants(
    int page,
    D d,
    PageRow row,
    String id,
  ) {
    // (Each on a page opened afresh: a row's closures change its page.)
    // ([already]: it is what the design has now.)
    D? made(
      void Function(PageRow row) change, {
      String? choice,
      bool? already,
    }) {
      final p = open(page, d);
      PageRow? of(List<PageRow> rows) =>
          uniqueRows(rows).where((r) => rowKey(r) == id).firstOrNull;
      change(of(p.rows)!);
      final now = p.design();
      if (_key(now) == _key(d)) {
        if (p.showed()) {
          _views.add('$page/$id');
          return now;
        }
        // (Turned down: not made here either.)
        return already == false ? null : now;
      }
      // (Put right to something else: not made here.)
      if (choice != null) {
        final after = of(open(page, now).rows);
        if (after is ChoiceRow &&
            after.kind == ChoiceKind.one &&
            !after.choices.any((c) => c.label == choice && c.selected)) {
          return null;
        }
      }
      return alone(d, now, id);
    }

    switch (row) {
      case ChoiceRow():
        final names = <String>{};
        return [
          for (final (i, c) in row.choices.indexed)
            (
              names.add(c.label) ? c.label : '${c.label} (${i + 1})',
              () => c.note != null
                  ? null
                  : made(
                      (r) => (r as ChoiceRow).choices[i].pick(),
                      choice: c.label,
                      already: row.kind == ChoiceKind.one ? c.selected : null,
                    ),
            ),
        ];
      case ColourRow():
        // (The swatch furthest from the colour now.)
        final now = row.value ?? 0;
        int far(int c) => [
          for (final s in [16, 8, 0]) ((c >> s & 255) - (now >> s & 255)).abs(),
        ].fold(0, (a, b) => a + b);
        final to = [for (final c in row.palette) c.$2]
            .reduce((a, b) => far(b) > far(a) ? b : a);
        return [
          (
            'another colour',
            () => made((r) => (r as ColourRow).onPick(0xFF000000 | to)),
          ),
        ];
      case NumberRow():
        return [
          for (final (name, v) in [('low', row.min), ('high', row.max)])
            (
              name,
              () => made(
                (r) => (r as NumberRow).onChanged(v),
                already: row.value == v,
              ),
            ),
        ];
      case SwitchRow():
        return [
          (
            'switched',
            () => made((r) => (r as SwitchRow).onChanged(!row.value)),
          ),
        ];
      case ActionRow():
        if (!row.enabled) {
          // (Off on this one; [check] fails if it is off on every one.)
          if (asked(page, d, row) != null) {
            fail('$id is off on ${pages[page]}');
          }
          return [('done', () async => null)];
        }
        return asked(page, d, row) ??
            [('done', () => made((r) => (r as ActionRow).run(rowContext)))];
      default:
        fail('${pages[page]}: a kind of row this test does not know: $id');
    }
  }

  /// The rule of [rules] for the row [id] (what it is [within] can stand
  /// after it: 'colourway [sofa] = Mint'), or for its [choice].
  String? _rule(
    Iterable<String> rules,
    String id, [
    String? choice,
    String within = '',
  ]) {
    if (within != '') {
      final own = '$id [$within]';
      for (final r in rules) {
        if (r == own || (choice != null && r == '$own = $choice')) return r;
      }
    }
    for (final r in rules) {
      final hit = r.endsWith('*')
          ? id.startsWith(r.substring(0, r.length - 1))
          : r == id || (choice != null && r == '$id = $choice');
      if (hit) return r;
    }
    return null;
  }

  /// The order the states are tried in for a row of [page]: the plain
  /// ones, the mixes (most things are on one of them), those that change
  /// this page's own rows, the rest.
  List<int> _order(int page, List<int> where) {
    final own = <int>[], mixed = <int>[], rest = <int>[], first = <int>[];
    for (final i in where) {
      if (i < plain) {
        first.add(i);
      } else {
        final on = statePage(i);
        (on == page
                ? own
                : on < 0
                ? mixed
                : rest)
            .add(i);
      }
    }
    return [...first, ...mixed, ...own, ...rest];
  }

  /// The page state [i]'s single option is chosen on (-1: a mix).
  int statePage(int i);

  /// Checks every row of [page]; what does not reach the file fails.
  Future<void> check(int page) async {
    var options = 0;
    final wrong = <String>[], notes = <String>[], single = <String>{};
    // (A choice listed by name can be drawn where the row offers other
    // choices: out of date only if no such row needs the listing.)
    final needed = <String>{}, late = <String, String>{};
    void outOfDate(String rule, String why) =>
        rule.contains(' = ') ? late[rule] = why : wrong.add(why);
    // (The rows side by side: the exports run on several isolates.)
    Future<void> row(String id, List<int> where) async {
      final first = states[where.first];
      final kind = within(first, id);
      // (One choice only, and it is on wherever the row is shown so:
      // nothing to choose there.)
      if (where.every((i) {
        final r = uniqueRows(open(page, states[i]).rows)
            .firstWhere((r) => rowKey(r) == id);
        return r is ChoiceRow &&
            r.kind == ChoiceKind.one &&
            r.choices.length == 1 &&
            r.choices.single.selected;
      })) {
        single.add(id);
        return;
      }
      final names = {
        for (final (n, _) in variants(
          page,
          first,
          uniqueRows(open(page, first).rows).firstWhere((r) => rowKey(r) == id),
          id,
        ))
          n,
      };
      options += names.length;
      final undrawn = {...names}; // (Not yet drawn differently.)
      final said = <String>{}; // (Different in the extras.)
      final made = <String>{}; // (Exported at least once.)
      final tied = <String, Set<String>>{};
      final listed = {
        for (final n in names) n: ?_rule(dataOnly.keys, id, n, kind),
      };
      final lost = {
        for (final n in names) n: ?_rule(missing.keys, id, n, kind),
      };
      bool settled(String n) =>
          !undrawn.contains(n) || (listed.containsKey(n) && said.contains(n));
      var tries = 0;
      for (final i in _order(page, where)) {
        // (What is listed as missing is looked for on the plain designs
        // and this page's own.)
        final left = [
          for (final n in names)
            if (!settled(n) &&
                (!lost.containsKey(n) || i < plain || statePage(i) == page))
              n,
        ];
        if (left.isEmpty) break;
        final d = states[i];
        final at = uniqueRows(open(page, d).rows)
            .firstWhere((r) => rowKey(r) == id);
        final can = <String, D>{};
        for (final (n, make) in variants(page, d, at, id)) {
          final fresh = left.any((x) => !made.contains(x));
          // (Those alike before: only against each other.)
          if (!fresh &&
              !left.contains(n) &&
              !left.any((x) => tied[x]?.contains(n) ?? false)) {
            continue;
          }
          final r = await make();
          if (r != null) can[n] = r;
        }
        if (_views.contains('$page/$id') &&
            can.values.every((r) => _key(r) == _key(d))) {
          break;
        }
        if (!can.keys.any(left.contains)) continue;
        if (!can.keys.any((n) => left.contains(n) && !made.contains(n)) &&
            ++tries > 150) {
          break;
        }
        final all = [
          ...can.entries.map((e) => (e.key, e.value)),
          if (!can.values.any((r) => _key(r) == _key(d))) ('(as it was)', d),
        ];
        if (all.length < 2) continue;
        final prints = await Future.wait([
          for (final (_, r) in all) bench.export(json(r)),
        ]);
        for (final (a, (n, _)) in all.indexed) {
          if (!undrawn.contains(n)) continue;
          made.add(n);
          bool alike(int b, bool data) =>
              prints[a].drawn == prints[b].drawn &&
              (!data || prints[a].data == prints[b].data);
          final same = [
            for (var b = 0; b < all.length; b++)
              if (b != a && alike(b, false)) all[b].$1,
          ];
          tied[n] = same.toSet();
          if (same.isEmpty) {
            undrawn.remove(n);
          } else if (![
            for (var b = 0; b < all.length; b++) b != a && alike(b, true),
          ].contains(true)) {
            said.add(n);
          }
        }
      }
      // A row that only changes the view.
      if (_views.contains('$page/$id')) {
        final rule = _rule(previews.keys, id);
        if (rule == null) {
          wrong.add('$id only changes the view and is not in `previews`');
        } else if (!previews[rule]!.$2(glbHead(file(states[where.first])))) {
          wrong.add('$id: the file does not carry what `previews` says');
        }
        return;
      }
      if (_rule(previews.keys, id) case final r?) {
        wrong.add('`previews` is out of date: $r changes the design');
      }
      for (final r in [...dataOnly.keys, ...missing.keys]) {
        if ((r.startsWith('$id = ') || r.startsWith('$id [$kind] = ')) &&
            !names.contains(r.split(' = ').last)) {
          outOfDate(
            r,
            'out of date: "$r" is listed, but there is no such choice',
          );
        }
      }
      for (final n in names) {
        final name = '$id${kind == '' ? '' : ' [$kind]'} = $n';
        if (!made.contains(n)) {
          wrong.add('$name: no design found it can be chosen on');
        } else if (!undrawn.contains(n)) {
          if (listed[n] ?? lost[n] case final r?) {
            outOfDate(r, 'out of date: "$r" is listed, but $name is drawn');
          }
        } else if (said.contains(n)) {
          if (lost[n] case final r?) {
            outOfDate(r, 'out of date: "$r" is listed missing, $name is not');
          } else if (listed[n] == null) {
            wrong.add(
              '$name: only in the extras (like ${tied[n]}); if a '
              'game reads it there, list it in `dataOnly`',
            );
          } else {
            needed.add(listed[n]!);
            notes.add('$name (data)');
          }
        } else if (lost[n] == null) {
          wrong.add('$name: NOT IN THE FILE (like ${tied[n]})');
        } else {
          needed.add(lost[n]!);
        }
      }
    }

    await Future.wait([
      for (final MapEntry(:key, :value) in shown[page].entries)
        row(key.$1, value),
    ]);
    wrong.addAll([
      for (final e in late.entries)
        if (!needed.contains(e.key)) e.value,
    ]);
    // ignore: avoid_print
    print(
      '${pages[page]}: ${rowsOf(page).length} rows, $options options'
      '${notes.isEmpty ? '' : '; in the extras only: ${notes.join(', ')}'}'
      '${single.isEmpty ? '' : '; one choice (at times): ${single.join(', ')}'}',
    );
    expect(wrong, isEmpty, reason: '${pages[page]}\n${wrong.join('\n')}');
  }

  /// The ids of the rows [page] ever shows.
  Set<String> rowsOf(int page) => {for (final k in shown[page].keys) k.$1};

  /// Rules no row matches any more.
  List<String> get staleRules => [
    for (final r in [...previews.keys, ...dataOnly.keys, ...missing.keys])
      if (![
        for (var p = 0; p < pages.length; p++)
          for (final (id, offers) in shown[p].keys)
            r.endsWith('*')
                ? id.startsWith(r.substring(0, r.length - 1))
                : r == id ||
                      r.startsWith('$id = ') ||
                      r.startsWith('$id [${offers.split('|').first}]'),
      ].contains(true))
        r,
  ];
}
