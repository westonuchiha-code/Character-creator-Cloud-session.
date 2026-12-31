// The people, as a game gets them: every move and every face in the file,
// and each made to fit the seat the room has for them.
//   flutter test test/people_test.dart --dart-define=GLB=<folder>
// writes the whole files too (every move: about a minute each).
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:export_assets/insides.dart';
import 'package:export_assets/people.dart';
import 'package:export_assets/road.dart';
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

  test('the old walker fits the log', () {
    final d = firstRoad();
    final log = d.objects.singleWhere((o) => o.type == 'ntfLogSeat');
    final (x, y, z, _) = objectPlacement(d, log);
    final seat = roomObjectType('ntfLogSeat')!.tags.seats.first;
    final npc = d.marks.firstWhere((m) => m.kind == MarkKind.npc);
    expect(npc.x, closeTo(x + seat.x, 0.01));
    expect(npc.z, closeTo(z + seat.z, 0.01));
    final file = realisticGlbJob((
      roadWalker().toJson(),
      const ['benchIdle', 'benchTalk'],
      false,
      256,
    ));
    for (final a in (glbJson(file)['animations']! as List).cast<Map>()) {
      final bench =
          (((a['extras']! as Map)['everyday']! as Map)['furniture']! as List)
                  .cast<Map>()
                  .firstWhere((f) => f['kind'] == 'bench')['at']
              as List;
      expect(bench[1] as num, closeTo(seat.y, 0.02));
      // (Their feet on ground as high as the log's, within a step.)
      final feet = groundHeight(d, npc.x, npc.z - (bench[2] as num));
      expect(feet, closeTo(y, 0.05));
    }
  });

  test('the two on the road: true size, their own moves, told apart', () {
    double tall(Uint8List glb) {
      var top = 0.0;
      final j = glbJson(glb);
      for (final m in (j['meshes']! as List).cast<Map>()) {
        for (final p in (m['primitives'] as List).cast<Map>()) {
          final a =
              (j['accessors']! as List)[(p['attributes'] as Map)['POSITION']
                      as int]
                  as Map;
          top = math.max(top, ((a['max'] as List)[1] as num).toDouble());
        }
      }
      return top;
    }

    for (final (name, low, high) in const [
      ('road_walker', 1.7, 1.9),
      ('road_jumper', 1.48, 1.65),
    ]) {
      final file = realisticGlbJob((
        townspeople[name]!().toJson(),
        peopleMoves[name]!,
        false,
        256,
      ));
      expect([
        for (final a in (glbJson(file)['animations']! as List).cast<Map>())
          (a['extras']! as Map)['moveId'],
      ], unorderedEquals(peopleMoves[name]!));
      expect(tall(file), inInclusiveRange(low, high), reason: name);
    }
  });

  if (_glb.isNotEmpty) {
    for (final MapEntry(key: name, value: make) in townspeople.entries) {
      test('$name.glb', () {
        final few = peopleMoves[name];
        final file = few == null
            ? realisticExportJob((make().toJson(), false))
            : realisticGlbJob((make().toJson(), few, true, 1024));
        Directory(_glb).createSync(recursive: true);
        File('$_glb/$name.glb').writeAsBytesSync(file);
        final n = (glbJson(file)['animations']! as List).length;
        expect(n, few?.length ?? greaterThan(100));
        printOnFailure('$n moves');
      }, timeout: const Timeout(Duration(minutes: 20)));
    }
  }
}
