import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:creature_collector/src/battle/journal.dart';
import 'package:creature_collector/src/battle/monsters.dart';
import 'package:creature_collector/src/battle/moves.dart';
import 'package:creature_collector/src/battle/team.dart';
import 'package:creature_collector/src/battle/wild.dart';
import 'package:creature_collector/src/world/place.dart';
import 'package:creature_collector/src/world/road_wardens.dart';
import 'package:creature_collector/src/world/world.dart';
import 'package:flutter_test/flutter_test.dart';

/// What can be had, who lives where, and who stands beside the road.
void main() {
  test('each thing has a picture, a name of its own and a use', () {
    final about = jsonDecode(
      File('assets/exports/ui/items.json').readAsStringSync(),
    ) as Map;
    expect({...about['names'] as List}, containsAll(items.keys));
    expect({for (final i in items.values) i.name}.length, items.length);
    for (final i in items.values) {
      if (i.teaches case final m?) {
        expect(i.name, endsWith(': ${moves[m]!.name}'));
        expect(i.about, contains(moves[m]!.name));
        expect(
          kinds.values.where((k) => k.canLearn(m)).length,
          greaterThan(2),
          reason: '${i.name}: hardly anyone can learn it',
        );
      }
    }
    for (final k in World.stock.values.expand((s) => s)) {
      expect(items, contains(k));
    }
  });

  test('every kind is whole and can be found or grown into', () {
    final home = {
      for (final a in areas.values)
        for (final (k, _) in [...a.lives, ...a.atNight]) k,
      for (final w in roadWardens()) ...[for (final (k, _) in w.has) k],
    };
    for (final MapEntry(key: id, value: k) in kinds.entries) {
      for (final (_, m) in k.learns) {
        expect(moves, contains(m), reason: id);
      }
      for (final to in k.into) {
        expect(kinds, contains(to), reason: id);
      }
      for (final t in k.turns) {
        if (t.with_ case final w?) expect(items[w]?.turns, isTrue, reason: w);
      }
      for (final (i, _) in k.carries) {
        expect(items, contains(i), reason: id);
      }
      expect(
        Monster(id, 5).moveIds.any((m) => moves[m]!.strikes),
        isTrue,
        reason: '$id has nothing to hit with at level 5',
      );
    }
    for (final a in areas.values) {
      expect(a.lives.length, 10);
      expect(a.atNight.length, 10);
    }
    expect(home.every(kinds.containsKey), isTrue);
    expect(Journal.all.toSet(), kinds.keys.toSet());
    expect(Journal.all.length, kinds.length);
  });

  test('the Wardens stand on the ground and see the road', () {
    final r = Place.read(
      'road_1',
      File('assets/exports/road_1.glb').readAsBytesSync(),
    );
    for (final p in roadWardens()) {
      expect(r.solids.floorBelow(p.x, p.z, 60)!.y, closeTo(p.y, 0.05));
      for (var d = 0.5; d < p.sight; d += 0.5) {
        final x = p.x + math.sin(p.facing) * d;
        final z = p.z + math.cos(p.facing) * d;
        final y = r.solids.floorBelow(x, z, 60)!.y;
        expect(
          r.solids.clear(p.x, p.y + 0.4, p.z, x, y + 0.4, z),
          1,
          reason: '${p.id} at $d m',
        );
      }
    }
  });
}
