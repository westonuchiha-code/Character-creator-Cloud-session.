// Reads a creator's own pages, row by row and choice by choice, for the
// catalogue (catalogue.dart): what each choice is called on screen and
// what it is called in the design's JSON.
import 'dart:convert';

import 'package:character_creator/src/rows.dart';

/// A choice of a row: its name on the page and what the design then has at
/// each place of its JSON.
class SeenChoice {
  SeenChoice(this.label, this.after, this.changed);
  final String label;
  final Map<String, Object> after;
  final Set<String> changed;
}

/// A row of a page, with every choice any design was offered.
class SeenRow {
  SeenRow(this.page, this.row, this.shownWith);
  final String page;
  final PageRow row;

  /// The choice that brought the row up (null: a ready-made design has it).
  final String? shownWith;
  final choices = <String, SeenChoice>{};

  late final _best = _bestPlace();

  /// Where in the design's JSON the row's choice is kept (null: not one
  /// place that tells its choices apart).
  String? get place => _best;

  /// What [c] is called in the code (null: nothing but its name).
  String? idOf(SeenChoice c) {
    final p = _best;
    final v = p == null ? null : c.after[p];
    // (Whole numbers are a part's numbered options; big ones, colours.)
    final id = switch (v) {
      String() => v,
      int() when v.abs() < 1000 => '$v',
      _ => null,
    };
    if (id == null || id.isEmpty || id == c.label) return null;
    // (A choice that did not go on with the rest left another's there.)
    final first = choices.values.firstWhere((o) => o.after[p] == v);
    return identical(first, c) ? id : null;
  }

  String? _bestPlace() {
    final all = choices.values.toList();
    if (all.length < 2) {
      final c = all.firstOrNull?.changed ?? const <String>{};
      return c.length == 1 ? c.first : null;
    }
    // (A ready-made one changes nearly everything: it is kept nowhere.)
    final much = [for (final c in all) c.changed.length]..sort();
    if (much[much.length ~/ 2] > 12) return null;
    final places = {for (final c in all) ...c.changed};
    String? best;
    var most = 0.0;
    for (final p in places) {
      if (p == 'name') continue;
      final values = {for (final c in all) c.after[p]};
      final set = all.where((c) => c.after[p] != null).length;
      final texts = all.where((c) => c.after[p] is String).length;
      // (Words before numbers, then the shortest way there.)
      final tail = p.split('.').last.toLowerCase();
      final own = {row.label, rowKey(row).split(':').last};
      final score =
          values.length * 100 +
          (own.any((o) => o.toLowerCase() == tail) ? 60 : 0) +
          set * 10 +
          (texts > 0 ? 5 : 0) -
          p.length / 50;
      if (values.length >= 2 && score > most) (best, most) = (p, score);
    }
    if (best == null) return null;
    final values = {for (final c in all) c.after[best]}.length;
    return values * 10 >= all.length * 7 ? best : null;
  }
}

/// [x] as `a.b.0` to value.
Map<String, Object> flat(Object? x) {
  final out = <String, Object>{};
  void go(String at, Object? v) {
    switch (v) {
      case Map():
        for (final MapEntry(:key, :value) in v.entries) {
          go(at.isEmpty ? '$key' : '$at.$key', value);
        }
      case List():
        for (final (i, e) in v.indexed) {
          go('$at.$i', e);
        }
      case final Object o:
        out[at] = o;
      default:
    }
  }

  go('', x);
  return out;
}

/// Opens every page on each of [starts], and again after every choice not
/// met before, so rows that only come up with a choice are met too.
/// [skip]: rows left out. [deep] off: the pages of the starts alone.
/// [samePage]: after a choice only the page it is on. [flatPage]: a page
/// whose choices bring up no rows of their own. [idOf]: what a row is met
/// once by.
List<SeenRow> walkPages<D extends Object>({
  required List<D> starts,
  required void Function(D d) load,
  required D Function() design,
  required List<(String, List<PageRow> Function())> Function() pages,
  required Map<String, Object?> Function(D d) json,
  bool Function(String page, PageRow row)? skip,
  bool deep = true,
  bool samePage = false,
  bool Function(String page)? flatPage,
  String Function(PageRow row) idOf = rowKey,
}) {
  final rows = <String, SeenRow>{};
  final todo = [for (final d in starts) (d, null as String?, null as String?)];
  final states = {for (final d in starts) '|${jsonEncode(json(d))}'};
  for (var at = 0; at < todo.length; at++) {
    final (d, by, only) = todo[at];
    load(d);
    final now = design();
    Map<String, Object>? was;
    for (final (page, build) in pages()) {
      if (samePage && only != null && page != only) continue;
      for (final r in uniqueRows(build())) {
        if (!r.selectable || (skip?.call(page, r) ?? false)) continue;
        // (A colour's name on the page may change with the part: once.)
        final key = '$page|${idOf(r)}|${r is ChoiceRow ? '' : r.label}';
        final fresh = !rows.containsKey(key);
        final seen = rows[key] ??= SeenRow(page, r, by);
        switch (r) {
          case ChoiceRow():
            final names = <String, int>{};
            for (final c in r.choices) {
              final n = names[c.label] = (names[c.label] ?? 0) + 1;
              final id = n > 1 ? '${c.label} ($n)' : c.label;
              if (seen.choices.containsKey(id)) continue;
              was ??= flat(json(now));
              c.pick();
              final next = design();
              final j = json(next);
              final after = flat(j);
              seen.choices[id] = SeenChoice(id, after, {
                for (final k in {...after.keys, ...was.keys})
                  if (after[k] != was[k]) k,
              });
              if (deep &&
                  !(flatPage?.call(page) ?? false) &&
                  states.add('${samePage ? page : ''}|${jsonEncode(j)}')) {
                todo.add((next, '${r.label}: $id', page));
              }
              load(d);
            }
          case NumberRow() when fresh:
            was ??= flat(json(now));
            for (final v in [r.min, r.max]) {
              r.onChanged(v);
              final after = flat(json(design()));
              seen.choices['$v'] = SeenChoice('$v', after, {
                for (final k in {...after.keys, ...was.keys})
                  if (after[k] != was[k]) k,
              });
              load(d);
            }
          case SwitchRow() when fresh:
            was ??= flat(json(now));
            r.onChanged(!r.value);
            final next = design();
            final after = flat(json(next));
            seen.choices['${!r.value}'] = SeenChoice('${!r.value}', after, {
              for (final k in {...after.keys, ...was.keys})
                if (after[k] != was[k]) k,
            });
            if (deep &&
                states.add(
                  '${samePage ? page : ''}|${jsonEncode(json(next))}',
                )) {
              todo.add((next, r.label, page));
            }
            load(d);
          default:
        }
      }
    }
  }
  return rows.values.toList();
}
