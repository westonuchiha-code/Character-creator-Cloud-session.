import 'dart:io';
import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_kit/realistic.dart';
import 'package:flutter_test/flutter_test.dart';
const _out = String.fromEnvironment('OUT'), _wear = String.fromEnvironment('WEAR'), _ids = String.fromEnvironment('IDS');
void main() { test('x', () { for (final sex in RealisticSex.values) {
  final d = RealisticDesign(sex: sex, outfit: ROutfit.of(sex), clothes: {for (final w in _wear.split(',')) w.split(':').first: w.split(':').last});
  Directory(_out).createSync(recursive: true);
  File('$_out/ps2_moves_${sex.name}.glb').writeAsBytesSync(realisticGlbJob((d.toJson(), _ids.split(','), false, 512)));
}}, timeout: const Timeout(Duration(minutes: 10))); }
