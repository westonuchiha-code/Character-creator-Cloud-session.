// The people, as a game gets them: every move and every face in the file,
// and each made to fit the seat the room has for them.
//   flutter test test/people_test.dart --dart-define=GLB=<folder>
// writes the whole files too (every move: about a minute each).
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:engine3d/engine3d.dart';
import 'package:export_assets/insides.dart';
import 'package:export_assets/people.dart';
import 'package:export_assets/road.dart';
import 'package:export_assets/town_2.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const _glb = String.fromEnvironment('GLB');

double tall(Uint8List glb) {
  var top = 0.0;
  final j = glbJson(glb);
  for (final m in (j['meshes']! as List).cast<Map>()) {
    for (final p in (m['primitives'] as List).cast<Map>()) {
      final a =
          (j['accessors']! as List)[(p['attributes'] as Map)['POSITION'] as int]
              as Map;
      top = math.max(top, ((a['max'] as List)[1] as num).toDouble());
    }
  }
  return top;
}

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

  test("the first town's four and the two on the road: true size, their own "
      'moves, told apart', () {
    for (final (name, low, high) in [
      for (final name in [...labFolk, ...townFolk]) (name, 1.5, 2.05),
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

  test(
    'the second town: true size, their own moves, made of what is there',
    () {
      for (final (i, name) in town2Folk.indexed) {
        final d = townspeople[name]!();
        for (final v in d.clothes.values) {
          expect(v, isNot(contains('skirt')), reason: name);
          expect(v, isNot(contains('dress')), reason: name);
        }
        final file = realisticGlbJob((
          d.toJson(),
          peopleMoves[name]!,
          false,
          256,
        ));
        expect([
          for (final a in (glbJson(file)['animations']! as List).cast<Map>())
            (a['extras']! as Map)['moveId'],
        ], unorderedEquals(peopleMoves[name]!));
        expect(tall(file), inInclusiveRange(1.5, 2.05), reason: name);
        expect(town2People.length, greaterThan(i));
      }
    },
  );

  for (final MapEntry(key: room, value: folk) in insideFolk.entries) {
    test('$room: its people fit it, with their own moves', () {
      final d = insides[room]!();
      final marks = [
        for (final m in d.marks)
          if (m.kind == MarkKind.npc) m,
      ];
      expect(marks, hasLength(folk.length));
      for (final (i, name) in folk.indexed) {
        final who = townspeople[name]!();
        for (final v in who.clothes.values) {
          expect(v, isNot(contains('skirt')), reason: name);
          expect(v, isNot(contains('dress')), reason: name);
        }
        final file = realisticGlbJob((
          who.toJson(),
          peopleMoves[name]!,
          false,
          256,
        ));
        final clips = {
          for (final a in (glbJson(file)['animations']! as List).cast<Map>())
            (a['extras']! as Map)['moveId'] as String: a['extras']! as Map,
        };
        expect(clips.keys, unorderedEquals(peopleMoves[name]!));
        expect(tall(file), inInclusiveRange(1.5, 2.05), reason: name);
        // Seated: on a seat as high as theirs, where the mark is.
        final day = clips[peopleMoves[name]!.first]!['everyday'] as Map?;
        final rests = ((day?['furniture'] as List?) ?? const [])
            .cast<Map>()
            .where((f) => f['rests'] == true);
        if (rests.isEmpty) continue;
        final m = marks[i];
        final near = [
          for (final o in d.objects)
            for (final s in roomObjectType(o.type)!.tags.seats)
              if (objectPlacement(d, o) case (final x, _, final z, final a))
                (
                  x + s.x * math.cos(a) + s.z * math.sin(a) - m.x,
                  z - s.x * math.sin(a) + s.z * math.cos(a) - m.z,
                  s.y,
                ),
        ].where((v) => math.sqrt(v.$1 * v.$1 + v.$2 * v.$2) < 0.05);
        expect(near, hasLength(1), reason: '$name has no seat there');
        expect(
          (rests.first['at']! as List)[1] as num,
          closeTo(near.first.$3, 0.02),
          reason: name,
        );
      }
    });
  }

  test('the old man asleep lies right across the road', () async {
    final m = await loadGltfModel(
      realisticGlbJob((oldSleeper().toJson(), const ['sleep'], false, 256)),
      name: 'sleeper',
    );
    Animator(m.animations)
      ..play(m.animations.keys.first, fade: 0)
      ..update(1);
    final at = <String, Vector3>{};
    m.node.visit(Matrix4.identity(), (n, w) {
      at[n.name] = w.transformed3(Vector3.zero());
    });
    final (x, u, facing) = town2People.first;
    // (Facing 0: his own x is the road's width.)
    expect(facing % 180, 0);
    final (head, foot) = (at['head_top']!, at['footL']!);
    expect(foot.x - head.x, greaterThan(1.25));
    expect((foot.z - head.z).abs(), lessThan(0.3));
    expect(head.y, lessThan(0.45));
    // Neither side leaves room for a body.
    var left = 0.0, right = 0.0;
    while (insideTown2(x - left, u) > 0) {
      left += 0.05;
    }
    while (insideTown2(x + right, u) > 0) {
      right += 0.05;
    }
    expect(left + head.x, lessThan(0.6));
    expect(right - foot.x, lessThan(0.6));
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
