// Chests (treasure chests, trunks, coffers, crates, barrels): every kind
// builds with what it takes; the lid is its own node on its hinge, turned
// by its state; and the export carries what a game needs to open one
// (the lid's pivot, axis and angles, the states, the lock, the loot spot
// and room) in the .glb and the sidecar.
import 'dart:convert';
import 'dart:math' as math;

import 'package:character_kit/facet.dart' show glbJson;
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_kit/item_kit.dart';

void main() {
  test('every ready-made chest is valid, builds and rests on the floor', () {
    expect(familyOf('chest').ready, isTrue);
    final presets = ItemKit.presetsOf('chest');
    expect(
      {for (final d in presets) d.part('chestType')},
      {for (final k in chestSpecs) k.id},
    );
    for (final d in presets) {
      expect(ItemKit.validate(d), isEmpty, reason: d.name);
      final m = buildItemModel(d);
      final names = m.pieces.map((p) => p.name).toList();
      expect(names, containsAll(['body', 'lid']), reason: d.name);
      final (lo, _) = m.info.bounds;
      expect(lo.y, closeTo(0, 1e-6), reason: d.name);
      expect(names.contains('padlock'), d.part('chestLock') == 'padlock');
      expect(names.contains('loot'), d.part('chestLoot') != 'empty');
    }
  });

  test('every kind takes its own lids, bodies, trims and locks', () {
    for (final k in chestSpecs) {
      for (final lid in k.lids) {
        for (final body in k.bodies) {
          final d = ItemKit.repair(
            ItemKit.startOf('chest')
                .withPart('chestType', k.id)
                .withPart('chestLid', lid)
                .withPart('chestBody', body),
          );
          expect(d.part('chestLid'), lid);
          expect(d.part('chestBody'), body);
          expect(k.trims, contains(d.part('chestTrim')));
          expect(k.locks, contains(d.part('chestLock')));
          expect(buildItemModel(d).triangleCount, greaterThan(50));
        }
      }
    }
    // (A crate takes no dome; a barrel no lock.)
    final crate = ItemKit.repair(
      ItemKit.startOf('chest').withPart('chestType', 'crate'),
    );
    expect(crate.part('chestLid'), 'flat');
    final barrel = ItemKit.repair(
      ItemKit.startOf('chest').withPart('chestType', 'barrel'),
    );
    expect(barrel.part('chestLock'), 'none');
    expect(ItemKit.sliderApplies(barrel, 'chestDepth'), isFalse);
  });

  test('the lid turns on its hinge: shut, ajar, open', () {
    final base = ItemKit.presetsOf('chest').first;
    double lidTop(String state) {
      final m = buildItemModel(
        ItemKit.repair(base.withPart('chestState', state)),
      );
      final lid = m.pieces.firstWhere((p) => p.name == 'lid');
      final q = Quaternion.axisAngle(
        Vector3(1, 0, 0),
        chestLidAngles[state]! * math.pi / 180,
      );
      expect(lid.rotation!.x, closeTo(q.x, 1e-9), reason: state);
      // (The lid's front edge, where it opens.)
      var front = -double.infinity;
      final ps = lid.mesh.positions;
      for (var i = 0; i < ps.length; i += 3) {
        front = math.max(front, ps[i + 2]);
      }
      final v =
          lid.rotation!.asRotationMatrix().transformed(Vector3(0, 0, front)) +
          lid.position;
      return v.y;
    }

    final shut = lidTop('closed'), ajar = lidTop('ajar'), open = lidTop('open');
    expect(ajar, greaterThan(shut + 0.05));
    expect(open, greaterThan(ajar));
    // (A shut lid sits on the body.)
    final m = buildItemModel(
      ItemKit.repair(base.withPart('chestState', 'closed')),
    );
    final lid = m.pieces.firstWhere((p) => p.name == 'lid');
    final body = m.pieces.firstWhere((p) => p.name == 'body');
    expect(body.mesh.bounds[4], closeTo(lid.position.y - 0.0015, 1e-5));
  });

  test("a barrel's lid hangs on a real hinge: its knuckle on the axis", () {
    for (final d in ItemKit.presetsOf('chest')) {
      if (d.part('chestType') != 'barrel') continue;
      final m = buildItemModel(d);
      final lid = m.pieces.firstWhere((p) => p.name == 'lid');
      final ps = lid.mesh.positions;
      var near = 0;
      for (var i = 0; i < ps.length; i += 3) {
        if (ps[i + 1].abs() < 0.01 && ps[i + 2].abs() < 0.01) near++;
      }
      expect(near, greaterThan(6), reason: d.name);
    }
  });

  test('shuffles and colourways build', () {
    for (var s = 0; s < 12; s++) {
      final d = ItemKit.shuffle(ItemKit.startOf('chest'), null, s);
      expect(ItemKit.validate(d), isEmpty);
      expect(buildItemModel(d).triangleCount, greaterThan(50));
    }
    final pages = <String>{};
    for (final w in chestColorways) {
      final d = ItemKit.repair(w.applyTo(ItemKit.startOf('chest')));
      pages.add(base64Encode(buildItemModel(d).page.buffer.asUint8List()));
    }
    expect(pages, hasLength(chestColorways.length));
  });

  test('a chest exports what a game needs to open it', () {
    for (final d in ItemKit.presetsOf('chest')) {
      final m = buildItemModel(d);
      final glb = exportItemGlb(m);
      final json = glbJson(glb)!;
      final extras = json['extras'] as Map;
      final side = jsonDecode(itemSidecar(m)) as Map;
      for (final j in [extras, itemGameJson(m), side]) {
        expect(j['family'], 'chest', reason: d.name);
        expect(j['itemKind'], d.part('chestType'));
        expect(j['use'], 'container');
        expect(j['state'], d.part('chestState'));
        expect(j['contents'], d.part('chestLoot'));
        final lid = j['lid'] as Map;
        expect(lid['node'], 'lid');
        expect(lid['axis'], [1, 0, 0]);
        expect(lid['angleDeg'], chestLidAngles[d.part('chestState')]);
        expect(lid['openAngleDeg'], chestLidAngles['open']);
        expect(
          (lid['angles'] as Map).keys,
          containsAll(['closed', 'ajar', 'open']),
        );
        expect(lid['pivot'], hasLength(3));
        final loot = j['loot'] as Map;
        expect(loot['point'], hasLength(3));
        expect((loot['room'] as Map).keys, containsAll(['min', 'max']));
        expect(loot['node'], d.part('chestLoot') == 'empty' ? isNull : 'loot');
        final lock = j['lock'] as Map;
        expect(lock['kind'], d.part('chestLock'));
        expect(
          lock['node'],
          d.part('chestLock') == 'padlock' ? 'padlock' : isNull,
        );
        expect(j['lootSpot'], hasLength(3));
        expect(j['front'], hasLength(3));
      }
      // The lid's node: at its pivot, turned by its state's angle.
      final nodes = [for (final n in json['nodes'] as List) n as Map];
      final lidNode = nodes.firstWhere((n) => n['name'] == 'lid');
      final pivot = (extras['lid'] as Map)['pivot'] as List;
      for (var k = 0; k < 3; k++) {
        expect(
          (lidNode['translation'] as List)[k],
          closeTo(pivot[k] as num, 1e-3),
        );
      }
      final angle = chestLidAngles[d.part('chestState')]!;
      if (angle == 0) {
        expect(lidNode['rotation'], anyOf(isNull, [0, 0, 0, 1]));
      } else {
        final r = lidNode['rotation'] as List;
        expect(r[0] as num, closeTo(math.sin(angle * math.pi / 360), 1e-3));
        expect(r[3] as num, closeTo(math.cos(angle * math.pi / 360), 1e-3));
      }
      final names = {for (final n in nodes) n['name']};
      expect(names, containsAll(['body', 'lid', 'lootSpot', 'front', 'grip']));
      if (d.part('chestLock') == 'padlock') expect(names, contains('padlock'));
      if (d.part('chestLock') != 'none') expect(names, contains('keyhole'));
      expect(json['images'], hasLength(1));
      final back = GameItemDesign.fromJson(side['design']);
      expect(ItemKit.repair(back).parts, ItemKit.repair(d).parts);
    }
  });

  test('the loot sits inside the chest, under a shut lid', () {
    for (final d in ItemKit.presetsOf('chest')) {
      final m = buildItemModel(
        ItemKit.repair(d.withPart('chestState', 'closed')),
      );
      final room = (m.info.game['loot'] as Map)['room'] as Map;
      final lo = room['min'] as List, hi = room['max'] as List;
      final lid = m.pieces.firstWhere((p) => p.name == 'lid');
      for (final p in m.pieces.where((p) => p.name == 'loot')) {
        final b = p.mesh.bounds;
        expect(b[0], greaterThan((lo[0] as num) - 2e-4), reason: d.name);
        expect(b[3], lessThan((hi[0] as num) + 2e-4), reason: d.name);
        expect(b[2], greaterThan((lo[2] as num) - 2e-4), reason: d.name);
        expect(b[5], lessThan((hi[2] as num) + 2e-4), reason: d.name);
        expect(b[1], greaterThan((lo[1] as num) - 2e-4), reason: d.name);
        expect(b[4], lessThan(lid.position.y), reason: d.name);
      }
    }
  });
}
