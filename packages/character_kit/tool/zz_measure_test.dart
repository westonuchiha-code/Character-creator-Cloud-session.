import 'dart:convert'; import 'dart:io';
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:flutter_test/flutter_test.dart';
import 'zz_measure.dart';
void main() => test('m', () {
  const dir = '/tmp/claude-0/s/458543304456/scratchpad/body2';
  for (final sex in ['man', 'woman']) {
    final cols = <String, Map<String, double>>{};
    for (final n in Directory(dir).listSync().whereType<File>().where((f) => f.path.contains('/${sex}_') && f.path.endsWith('_bare.json')).toList()..sort((a, b) => a.path.compareTo(b.path))) {
      final j = jsonDecode(n.readAsStringSync()) as Map<String, dynamic>;
      cols[j['name'] as String] = measure(RealisticDesign.fromJson(j));
      cols['0 middle'] ??= measure(RealisticDesign.fromJson({...j, 'proportions': {}, 'tweaks': {}, 'shape': {}}));
    }
    print('$sex ${cols.keys.join(' | ')}');
    for (final k in cols.values.first.keys) print('${k.padRight(9)} ${cols.values.map((c) => c[k]!.toStringAsFixed(1).padLeft(7)).join()}');
  }
});
