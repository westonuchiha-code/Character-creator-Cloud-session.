// Every row a creator's pages offer changes the model, or its page says
// why it does not: walks the pages of many designs without a screen.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_creator/src/rows.dart';
import 'package:engine3d/engine3d.dart' show Mesh;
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

/// What [meshes] wear of their page ([page], [size] square): every texel
/// under one of their triangles, by its place (a tile no piece wears is
/// not seen, a rivet half a texel wide is).
int wornLook(Iterable<Mesh> meshes, List<int> page, int size) {
  final worn = Uint8List(size * size);
  for (final m in meshes) {
    final uv = m.uvs, ix = m.indices;
    for (var t = 0; t + 2 < ix.length; t += 3) {
      final [ax, ay, bx, by, cx, cy] = [
        for (var k = 0; k < 3; k++) ...[
          uv[ix[t + k] * 2] * size,
          uv[ix[t + k] * 2 + 1] * size,
        ],
      ];
      int low(double a, double b, double c) =>
          math.min(a, math.min(b, c)).floor().clamp(0, size - 1);
      int high(double a, double b, double c) =>
          math.max(a, math.max(b, c)).floor().clamp(0, size - 1);
      double side(double px, double py, double qx, double qy, int x, int y) =>
          (qx - px) * (y + 0.5 - py) - (qy - py) * (x + 0.5 - px);
      for (var y = low(ay, by, cy); y <= high(ay, by, cy); y++) {
        for (var x = low(ax, bx, cx); x <= high(ax, bx, cx); x++) {
          final a = side(ax, ay, bx, by, x, y);
          final b = side(bx, by, cx, cy, x, y);
          final c = side(cx, cy, ax, ay, x, y);
          if ((a >= 0 && b >= 0 && c >= 0) || (a <= 0 && b <= 0 && c <= 0)) {
            worn[y * size + x] = 1;
          }
        }
      }
    }
  }
  var h = 7;
  for (var i = 0; i < worn.length; i++) {
    if (worn[i] != 0) h = (h * 31 + page[i] + i) & 0x3FFFFFFFFFFFFF;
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
/// says why. [asMade]: choices (`row id/choice`) that are how the part
/// starts, under another name. [refused]: whether the change just asked
/// for was turned down with a reason on screen. [everyChoice] off: only each row, not each
/// of its choices (looked at on another design).
void walkRows<D extends Object>({
  required List<(String, D)> designs,
  required void Function(D d) load,
  required D Function() design,
  required List<(String, List<PageRow> Function())> Function() pages,
  required Map<String, Object?> Function(D d) json,
  required int Function(D d) look,
  bool Function(PageRow row, String page) preview = _never,
  List<Said> said = const [],
  RegExp? asMade,
  bool everyChoice = true,
  bool Function()? refused,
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
          final yes =
              (key(now) != key(d) && lookOf(now) != was) ||
              (refused?.call() ?? false);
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
                if (seen.contains(id) == fresh ||
                    ((!fresh || !everyChoice) && works)) {
                  continue;
                }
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
            // (The far ends, and a step each way: an end may not fit.)
            for (final v in [
              r.max,
              r.min,
              math.min(r.max, r.shownValue + (r.max - r.min) / r.count),
              math.max(r.min, r.shownValue - (r.max - r.min) / r.count),
            ]) {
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
    if (everyChoice)
      for (final MapEntry(:key, :value) in tried.entries)
        if (!seen.contains(key) && !(asMade?.hasMatch(key) ?? false))
          key: value,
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
