import 'dart:convert';
import 'dart:io';
import 'package:character_kit/realistic.dart';
import 'package:flutter_test/flutter_test.dart';
void main() => test('x', () {
  final out = {};
  for (final sex in RealisticSex.values) {
    final d = RealisticDesign.dressed(name: sex.label, sex: sex);
    final low = exportRealisticBody(d, faces: false).body.ps2!;
    final (at, _) = low.place(d.spec);
    List dump(Iterable s) => [
      for (final (k, sh) in s.indexed)
        if (!sh.twin) () {
          final t = low.triangles(sh, at);
          return [for (var n = 0; n < t.length; n += 3) [k, sh.name, t[n] ~/ sh.cols, t[n] % sh.cols, for (var q = 0; q < 3; q++) [at[sh.ids[t[n+q]]].$1, at[sh.ids[t[n+q]]].$2, at[sh.ids[t[n+q]]].$3]]];
        }(),
    ].expand((l) => l as List).toList();
    out[sex.name] = {'arm': dump(low.sheets.where((s) => s.name == 'arm')), for (final e in low.handSheets.entries) e.key: dump(e.value)};
  }
  File(const String.fromEnvironment('OUT')).writeAsStringSync(jsonEncode(out));
});
