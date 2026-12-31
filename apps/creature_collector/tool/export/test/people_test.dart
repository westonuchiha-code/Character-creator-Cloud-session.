// The people, as a game gets them: every move and every face in the file,
// and each made to fit the seat the room has for them.
//   flutter test test/people_test.dart --dart-define=GLB=<folder>
// writes the whole files too (every move: about a minute each).
import 'dart:io';

import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:export_assets/insides.dart';
import 'package:export_assets/people.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const _glb = String.fromEnvironment('GLB');

void main() {
  test("the rival's sister fits her chair and table", () {
    final file = realisticGlbJob((
      rivalSister().toJson(),
      const ['benchSit', 'tableTalk', 'tableListen', 'benchUp'],
      true,
      512,
    ));
    final j = glbJson(file);
    final clips = {
      for (final a in (j['animations']! as List).cast<Map<String, Object?>>())
        (a['extras']! as Map)['moveId']: a['extras']! as Map,
    };
    expect(
      clips.keys,
      containsAll(['benchSit', 'tableTalk', 'tableListen', 'benchUp']),
    );
    final d = rivalHouse();
    PlacedObject thing(String id) => d.objects.firstWhere((o) => o.id == id);
    final chair = objectPlacement(d, thing('table_chair_1'));
    final npc = d.marks.firstWhere((m) => m.kind == MarkKind.npc);
    expect((npc.x, npc.z), (chair.$1, chair.$3));
    for (final id in ['tableTalk', 'tableListen']) {
      final clip = clips[id]!;
      expect((clip['fit']! as Map)['marker'], 'green');
      final all = ((clip['everyday']! as Map)['furniture']! as List)
          .cast<Map<String, Object?>>();
      List<double> at(String kind) => [
        for (final v in all.firstWhere((f) => f['kind'] == kind)['at']! as List)
          (v as num).toDouble(),
      ];
      // (Within 2 cm: the chair's seat, 0.45 m; the table's top, 0.76 m.)
      expect(at('bench')[1], closeTo(0.45, 0.02));
      expect(at('table')[1], closeTo(0.76, 0.02));
    }
  });

  if (_glb.isNotEmpty) {
    for (final MapEntry(key: name, value: make) in townspeople.entries) {
      test('$name.glb', () {
        final file = realisticExportJob((make().toJson(), false));
        Directory(_glb).createSync(recursive: true);
        File('$_glb/$name.glb').writeAsBytesSync(file);
        final n = (glbJson(file)['animations']! as List).length;
        expect(n, greaterThan(100));
        printOnFailure('$n moves');
      }, timeout: const Timeout(Duration(minutes: 20)));
    }
  }
}
