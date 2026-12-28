// Skid marks on a room's grounds (skid_grounds.dart, master list step
// 10f): every floor finish has its set (or none), and a room's .glb says
// which set goes on each ground and material, its terrain's set at every
// point and each set's layout; the pictures beside it read back.
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';
import 'package:skid_kit/skid_kit.dart';

Map<String, Object?> _extras(Uint8List glb) {
  final len = ByteData.sublistView(glb).getUint32(12, Endian.little);
  final json = jsonDecode(utf8.decode(glb.sublist(20, 20 + len))) as Map;
  return (json['extras'] as Map).cast<String, Object?>();
}

List<String> _materials(Uint8List glb) {
  final len = ByteData.sublistView(glb).getUint32(12, Endian.little);
  final json = jsonDecode(utf8.decode(glb.sublist(20, 20 + len))) as Map;
  return [for (final m in json['materials'] as List) (m as Map)['name']];
}

/// A PNG's width and height (its header).
(int, int) _pngSize(Uint8List png) {
  expect(png.sublist(1, 4), utf8.encode('PNG'));
  final b = ByteData.sublistView(png);
  return (b.getUint32(16), b.getUint32(20));
}

/// An outdoor area: grass, a road, a sandy patch and a gravel path,
/// painted dirt on its terrain; [snow] deep.
RoomDesign _area({double snow = 0}) {
  var d = RoomDesign(
    name: 'Skids',
    width: 40,
    depth: 40,
    floor: 'grass',
    outdoor: true,
    snow: snow,
  );
  var t = RoomTerrain.flat(d);
  for (var k = 0; k < 2; k++) {
    t = t.brush(
      TerrainTool.paint,
      6,
      6,
      4,
      10,
      ground: 'phDirt',
      base: 'grass',
    )!;
  }
  d = d.copyWith(
    terrain: () => t,
    streets: const [
      RoomStreet(id: 'main', points: [(0, 20), (39, 20)], width: 6.5),
    ],
  );
  return d;
}

void main() {
  test('every floor finish has its set of marks (or none)', () {
    for (final f in finishesFor(FinishUse.floor)) {
      expect(
        groundSkidSets.containsKey(f.id),
        isTrue,
        reason: '${f.id} has no skid marks entry',
      );
    }
    for (final e in groundSkidSets.entries) {
      if (e.value case final s?) {
        expect(skidSetById(s), isNotNull, reason: '${e.key}: $s');
      }
    }
    // (The owner's examples: rubber on asphalt and sidewalks, dirt on
    // grass.)
    expect(groundSkidSets['asphalt'], 'rubber');
    expect(groundSkidSets['phPavement'], 'rubber');
    expect(groundSkidSets['grass'], 'turf');
  });

  test('a room says its floor\'s marks and carries their pictures', () {
    for (final d in roomSamples) {
      final glb = exportRoomGlb(d);
      final skid = (_extras(glb)['skidMarks']! as Map).cast<String, Object?>();
      final mats = skid['materials']! as Map;
      // (Under snow the ground's marks are snow's: the kit's own rule.)
      expect(mats['floor'], roomGroundSkidSet(d, d.floor), reason: d.name);
      if (!d.snowy) {
        expect(mats['floor'], groundSkidSets[d.floor], reason: d.name);
      }
      expect(skid['treads'], hasLength(treadPatterns.length));
      final sets = (skid['sets']! as Map).cast<String, Map>();
      for (final v in mats.values) {
        if (v != null) expect(sets, contains(v), reason: d.name);
      }
      final files = roomSkidCompanions(glb);
      expect(files.keys.toSet(), {
        for (final s in sets.keys) ...[skidSuffix(s), skidBloodSuffix(s)],
      });
      // (Each set's marks in blood: its own picture beside the file, laid
      // out as the file says, every mark of every tread in six pieces.)
      for (final e in sets.entries) {
        final set = skidSetById(e.key)!;
        final blood = (e.value['blood']! as Map).cast<String, Object?>();
        expect(blood['suffix'], skidBloodSuffix(e.key));
        expect(blood['pieces'], bloodPieces);
        expect(blood['wetness'], bloodWetness);
        final size = (blood['size']! as List).cast<int>();
        expect(_pngSize(files[skidBloodSuffix(e.key)]!), (size[0], size[1]));
        expect(size, [bloodWidth(set), bloodHeight(set)]);
        final rects = (blood['rects']! as Map).cast<String, Map>();
        expect(rects.keys.toSet(), {for (final t in treadPatterns) t.id});
        for (final byMark in rects.values) {
          expect(byMark.keys.toSet(), {for (final m in set.marks) m.name});
          for (final pieces in byMark.values.cast<Map>()) {
            expect(pieces.keys, bloodPieces);
            for (final r in pieces.values.cast<List>()) {
              expect(r[0] + r[2] <= size[0], isTrue);
              expect(r[1] + r[3] <= size[1], isTrue);
            }
          }
        }
      }
      for (final e in sets.entries) {
        final set = skidSetById(e.key)!;
        expect(e.value['suffix'], skidSuffix(e.key));
        expect(_pngSize(files[skidSuffix(e.key)]!), (set.width, set.height));
        final size = (e.value['size']! as List).cast<int>();
        final rects = (e.value['rects']! as Map).cast<String, Map>();
        expect(rects.keys.toSet(), {for (final t in treadPatterns) t.id});
        for (final byMark in rects.values) {
          for (final pieces in byMark.values.cast<Map>()) {
            for (final r in pieces.values.cast<List>()) {
              expect(r[0] + r[2] <= size[0], isTrue);
              expect(r[1] + r[3] <= size[1], isTrue);
            }
          }
        }
      }
    }
  });

  test('an outdoor area: every ground, its road and its terrain', () {
    final d = _area();
    final glb = exportRoomGlb(d);
    final skid = (_extras(glb)['skidMarks']! as Map).cast<String, Object?>();
    final grounds = (skid['grounds']! as Map).cast<String, Object?>();
    expect(grounds['grass'], 'turf');
    expect(grounds['phDirt'], 'mud');
    final mats = (skid['materials']! as Map).cast<String, Object?>();
    // (Every ground material in the file has its entry.)
    for (final n in _materials(glb)) {
      if (n == 'floor' ||
          (n.startsWith('ground:') && !n.endsWith('~side')) ||
          n.startsWith('street:')) {
        expect(mats.containsKey(n), isTrue, reason: n);
      }
    }
    expect(mats.values, contains('rubber'), reason: 'the road');
    final terrain = (skid['terrain']! as Map).cast<String, Object?>();
    final t = d.terrain!;
    expect(terrain['grounds'], [d.floor, ...t.grounds]);
    final rows = (terrain['grid']! as List).cast<String>();
    expect(rows, hasLength(t.nz));
    expect(rows.every((r) => r.length == t.nx), isTrue);
    // (Where the dirt was painted the mud's set; far from it the grass's.)
    final sets = (terrain['sets']! as List).cast<String?>();
    final dirt = sets[int.parse(rows[6][6])];
    final far = sets[int.parse(rows[18][18])];
    expect((dirt, far), ('mud', 'turf'));
    expect((skid['sets']! as Map).keys, containsAll(['mud', 'turf', 'rubber']));
  });

  test('under snow the road takes slush and the rest snow', () {
    final d = _area(snow: 0.6);
    final skid = (_extras(exportRoomGlb(d))['skidMarks']! as Map)
        .cast<String, Object?>();
    final grounds = (skid['grounds']! as Map).cast<String, Object?>();
    expect(grounds['grass'], 'snow');
    expect(roomGroundSkidSet(d, 'phAsphalt'), 'slush');
    expect(roomGroundSkidSet(d, 'snowIce'), 'ice');
    // (Thin snow: the ground under it shows in the tracks, and the file
    // brings that ground's own set.)
    final thin = _area(snow: 0.3);
    for (final (ground, set) in [
      ('grass', 'snowGrass'),
      ('phDirt', 'snowDirt'),
      ('phSand', 'snowSand'),
      ('phGravel', 'snowGravel'),
      ('phPavement', 'snowConcrete'),
      ('terracotta', 'snowBrick'),
      ('oak', 'snowWood'),
      ('phAsphalt', 'slush'),
      ('snowPacked', 'snowPacked'),
      ('greyCarpet', null),
    ]) {
      expect(roomGroundSkidSet(thin, ground), set, reason: ground);
    }
    final thinGlb = exportRoomGlb(thin);
    final files = roomSkidCompanions(thinGlb);
    for (final id in ['snowGrass', 'snowDirt', 'slush']) {
      expect(files, contains(skidSuffix(id)));
      expect(files, contains(skidBloodSuffix(id)));
    }
    final mats = (skid['materials']! as Map).cast<String, Object?>();
    for (final e in mats.entries) {
      if (e.key.startsWith('street:')) expect(e.value, 'slush');
    }
  });

  test('a ground\'s wet and lamp-lit looks take the marks it takes dry', () {
    // (A wet road, a lamp's pool on it: `ground:<id>~wet`, `~lit`,
    // `~wet~lit`. They are the same ground: none may lose its marks.)
    final seen = <String>{};
    for (final d in [
      for (final n in ['Track kit circuit', 'Road network', 'Town streets'])
        roomSamples
            .firstWhere((s) => s.name == n)
            .copyWith(time: () => DayTime.night),
    ]) {
      final skid = _extras(exportRoomGlb(d))['skidMarks']! as Map;
      final mats = (skid['materials']! as Map).cast<String, Object?>();
      for (final e in mats.entries) {
        if (!e.key.startsWith('ground:') || !e.key.contains('~')) continue;
        final id = e.key.substring(7).split('~').first;
        expect(groundSkidSets, contains(id), reason: e.key);
        expect(
          e.value,
          roomGroundSkidSet(d, id),
          reason: '${d.name}: ${e.key}',
        );
        seen.add(e.key.substring(e.key.indexOf('~')));
      }
      // (No look is listed as a ground of its own.)
      expect(
        (skid['grounds']! as Map).keys.where((k) => '$k'.contains('~')),
        isEmpty,
        reason: d.name,
      );
    }
    expect(seen, containsAll(['~wet', '~lit']));
  });
}
