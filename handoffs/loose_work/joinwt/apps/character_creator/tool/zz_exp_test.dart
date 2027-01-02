import 'dart:convert';
import 'dart:io';
import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:flutter_test/flutter_test.dart';
void main() => test('x', () {
  for (final n in Platform.environment['NAMES']!.split(',')) {
    final j = (jsonDecode(File('${Platform.environment['DIR']}/$n.json').readAsStringSync()) as Map).cast<String, Object?>();
    File('${Platform.environment['DIR']}/$n.glb').writeAsBytesSync(realisticExportJob((j, true)));
  }
}, timeout: const Timeout(Duration(minutes: 25)));
