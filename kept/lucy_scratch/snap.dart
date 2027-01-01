import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';
import 'ape_clash.dart';
const out = String.fromEnvironment('SNAP');
void main() => test('s', () {
  final m = buildMonsterModel(junkApeType.start); final b = StringBuffer();
  for (final c in m.clips) { for (var i = 0; i < c.times.length; i++) { final w = apeWorld(m, c, i);
    for (final j in m.joints) { b.writeln('${c.id} $i ${j.name} ${w[j.name]!.storage.map((v) => v.toStringAsFixed(4)).join(',')}'); } } }
  File(out).writeAsStringSync('$b');
});
