// Every row a creator's pages offer changes the model, or its page says
// why it does not: walks the pages of many designs without a screen.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:character_creator/src/rows.dart';
import 'package:flutter_test/flutter_test.dart';

/// What a .glb shows: its pictures, shapes and settings, without its name
/// and the data beside the model.
int glbLook(Uint8List b) {
  final jl = ByteData.sublistView(b).getUint32(12, Endian.little);
  Object? strip(Object? x) => switch (x) {
    Map() => {
      for (final MapEntry(:key, :value) in x.entries)
        if (!const {'name', 'extras', 'asset'}.contains(key)) key: strip(value),
    },
    List() => [for (final e in x) strip(e)],
    _ => x,
  };
  final json = strip(jsonDecode(utf8.decode(b.sublist(20, 20 + jl))));
  return Object.hash(jsonEncode(json), bytesLook(b, 20 + jl));
}

int bytesLook(Uint8List b, [int from = 0]) {
  var h = 0x811C9DC5;
  for (var i = from; i < b.length; i++) {
    h = ((h ^ b[i]) * 0x01000193) & 0xFFFFFFFF;
  }
  return h;
}

/// A row that changes nothing on some designs, and the note its page has
/// then: `(the row's id, words of the note)`.
typedef Said = (String, String);

/// Walks every page of every one of [designs]. Each row must change the
/// model on each design (a choice that is not on, a colour, a slider's
/// end), and each choice of each row on one of them at least.
///
/// [preview]: ids of rows that play a move or show a state, no part of
/// the design. [said]: rows that may change nothing where their page
/// says why. [data]: choices that only a game's data tells apart
/// (`row id/choice`), with a reason beside each in the test.
void walkRows<D extends Object>({
  required List<(String, D)> designs,
  required void Function(D d) load,
  required D Function() design,
  required List<(String, List<PageRow> Function())> Function() pages,
  required Map<String, Object?> Function(D d) json,
  required int Function(D d) look,
  bool Function(PageRow row, String page) preview = _never,
  List<Said> said = const [],
  Set<String> data = const {},
}) {
  final looks = <String, int>{};
  String key(D d) => jsonEncode({...json(d)}..remove('name'));
  int lookOf(D d) => looks[key(d)] ??= look(d);

  final seen = <String>{}, tried = <String, String>{};
  final dead = <String, List<String>>{};
  for (final (name, d0) in designs) {
    load(d0);
    final d = design();
    final was = lookOf(d);
    for (final (page, build) in pages()) {
      final rows = build();
      final notes = [
        for (final r in rows) ...[if (r is NoteRow) r.label, ?r.help],
      ].join('\n');
      for (final r in rows) {
        if (preview(r, page)) continue;
        bool shows(void Function() pick) {
          pick();
          final now = design();
          final yes = key(now) != key(d) && lookOf(now) != was;
          load(d);
          return yes;
        }

        var works = false, any = false;
        switch (r) {
          case ChoiceRow():
            // (The ones not seen to work yet first.)
            final open = [
              for (final c in r.choices)
                if (!c.selected && c.note == null) c,
            ];
            for (final fresh in [true, false]) {
              for (final c in open) {
                final id = '${r.id}/${c.label}';
                if (seen.contains(id) == fresh || (!fresh && works)) continue;
                any = true;
                if (shows(c.pick)) {
                  works = true;
                  seen.add(id);
                } else {
                  tried[id] ??= '$page, $name';
                }
              }
            }
          case ColourRow():
            final other = [
              for (final c in r.cells)
                if (c != null && c != r.value && c != r.noneShows) c,
            ];
            for (final c in other.take(3)) {
              any = true;
              if (works = shows(() => r.onPick(c))) break;
            }
          case NumberRow():
            for (final v in [r.max, r.min]) {
              if ((v - r.shownValue).abs() < 1e-9) continue;
              any = true;
              if (works = shows(() => r.onChanged(v))) break;
            }
          case SwitchRow():
            any = true;
            works = shows(() => r.onChanged(!r.value));
          default:
        }
        if (works || !any) continue;
        if (said.any((s) => s.$1 == r.id && notes.contains(s.$2))) continue;
        (dead['$page > ${r.label} (${r.id})'] ??= []).add(name);
      }
    }
  }
  final idle = {
    for (final MapEntry(:key, :value) in tried.entries)
      if (!seen.contains(key) && !data.contains(key)) key: value,
  };
  final report = Platform.environment['ROWS_OUT'];
  if (report != null) {
    File(report).writeAsStringSync(
      [
        for (final MapEntry(:key, :value) in dead.entries)
          'ROW $key: ${value.length} of ${designs.length}: $value',
        for (final MapEntry(:key, :value) in idle.entries)
          'CHOICE $key ($value)',
        '${looks.length} models',
      ].join('\n'),
    );
  }
  expect(dead, isEmpty, reason: 'rows that change nothing and do not say why');
  expect(idle, isEmpty, reason: 'choices that never change anything');
}

bool _never(PageRow _, String _) => false;
