// The derby parts (parts/derby.dart) on every body: every option goes on
// and is in the exported file with its pipe mouths,
// number, the lid the chains hold shut and its damage, read back.
import 'dart:convert';
import 'dart:typed_data';

import 'package:car_kit/car_kit.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'export_designs.dart';

CarDesign _with(String body, Map<String, String> parts) {
  var d = plainCar(body);
  for (final e in parts.entries) {
    d = d.withPart(e.key, e.value);
  }
  return CarKit.repair(d.copyWith(texts: {...d.texts, 'number': '35'}));
}

List<CarDesign> _mixes(String body) => [
  for (var i = 1; i < 4; i++)
    _with(body, {
      BonnetStacks.slot: BonnetStacks.values[i].name,
      NumberBoard.slot: NumberBoard.values[i].name,
      BonnetChains.slot: BonnetChains.values[1 + i % 2].name,
      RaceNumber.slot: RaceNumber.sprayed.name,
    }),
];

Map<String, Object?> _json(Uint8List glb) {
  final n = ByteData.sublistView(glb).getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(glb.sublist(20, 20 + n)))
      as Map<String, Object?>;
}

Vector3 _v(Object? l) {
  final v = (l! as List).cast<num>();
  return Vector3(v[0].toDouble(), v[1].toDouble(), v[2].toDouble());
}

void main() {
  test('a shuffle of everything leaves them off, one of its own does not', () {
    var some = 0;
    for (final b in carBodies) {
      for (var seed = 0; seed < 6; seed++) {
        expect(
          DerbySpec.of(CarKit.shuffle(plainCar(b.id), null, seed)).isEmpty,
          isTrue,
        );
        final d = CarKit.shuffle(plainCar(b.id), 'derby', seed);
        if (!DerbySpec.of(d).isEmpty) some++;
      }
    }
    expect(some, greaterThan(20));
  });

  test('what is in their place is said, not refused by body', () {
    for (final b in carBodies) {
      final gun = plainCar(b.id)
          .withPart(RoofWeapon.slot, 'heavyGun')
          .withPart(BonnetWeapon.slot, 'minigun');
      expect(numberBoardCombo(gun), contains('take it off first'));
      expect(numberBoardCombo(plainCar(b.id)), isNull, reason: b.id);
      expect(stacksCombo(plainCar(b.id)), isNull, reason: b.id);
    }
  });

  test('the sprayed number is its own, in both colours', () {
    final a = sprayedNumerals('35', 0xFF112233, 0xFF445566);
    expect(a.px.toSet(), {0, 0xFF112233, 0xFF445566});
    expect(sprayedNumerals('35', 0xFF112233, 0xFF445566).px, a.px);
  });

  for (final b in carBodies) {
    test('${b.id}: every option, in the file, read back', () {
      for (final d in _mixes(b.id)) {
        final s = DerbySpec.of(d), m = buildCarModel(d);
        final at = '${b.id} ${s.stacks.name}';
        expect(s.stacks, isNot(BonnetStacks.none), reason: at);
        expect(s.board, isNot(NumberBoard.none), reason: at);
        expect(s.chains, isNot(BonnetChains.none), reason: at);

        final json = _json(exportCarGlb(m));
        final nodes = (json['nodes']! as List).cast<Map<String, Object?>>();
        final byName = <String, int>{}, parent = <int, int>{};
        for (final (i, n) in nodes.indexed) {
          byName[n['name']! as String] = i;
          for (final c in (n['children'] as List? ?? const []).cast<int>()) {
            parent[c] = i;
          }
        }
        Vector3 world(String? name) {
          var at = Vector3.zero();
          for (int? i = byName[name]; i != null; i = parent[i]) {
            if (nodes[i]['translation'] case final t?) at += _v(t);
          }
          return at;
        }

        final extras = json['extras']! as Map;
        final file = extras['derby']! as Map;
        final damage = (extras['damage'] as Map)['parts'] as Map;
        for (final key in ['stacks', 'numberBoard', 'chains']) {
          final part = file[key] as Map;
          final stages = (damage[part['damagePart']] as Map)['nodes'] as Map;
          expect(part['nodes'], isNotEmpty, reason: '$at $key');
          for (final n in (part['nodes'] as List).cast<String>()) {
            expect(nodes[byName[n]!]['mesh'], isNotNull, reason: '$at $n');
            for (final g in DamageStage.values.skip(1)) {
              expect(stages[g.name], contains('$n.${g.name}'), reason: at);
              expect(byName, contains('$n.${g.name}'), reason: at);
            }
          }
          // (On a plain car nothing is in their way.)
          // (The Micro Van's bonnet is too short for a chain behind them.)
          expect(
            [
              for (final k in part['markers'] as List? ?? const [])
                if (b.id != 'microVan' ||
                    (k as Map)['node'] != 'derby.chains.links')
                  k,
            ],
            isEmpty,
            reason: '$at $key',
          );
        }

        final stacks = file['stacks'] as Map;
        final mouths = (stacks['mouths'] as List).cast<Map>();
        expect(mouths.length, switch (s.stacks) {
          BonnetStacks.two => 2,
          BonnetStacks.four => 4,
          _ => 8,
        });
        final on = stacks['ridesOn'] as String?;
        if (on != null) {
          for (final n in (stacks['nodes'] as List).cast<String>()) {
            expect(parent[byName[n]], byName[on], reason: at);
          }
        }
        for (final z in mouths) {
          expect(z['node'], on);
          expect(_v(z['direction']).y, greaterThan(0.9), reason: at);
          expect(z['bore'], greaterThan(0.03));
          expect(
            (world(on) + _v(z['at']) - _v(z['onCar'])).length,
            lessThan(0.001),
            reason: at,
          );
        }
        expect((file['numberBoard'] as Map)['number'], '35');
        // (The links go up with a bonnet that opens; the bolts stay.)
        final lid = m.movers.any((v) => v.id == 'bonnet') ? 'bonnet' : null;
        expect((file['chains'] as Map)['ridesOn'], lid, reason: at);
        expect(parent[byName['derby.chains.bolts']], isNot(byName['bonnet']));
        if (lid != null) {
          expect(parent[byName['derby.chains.links']], byName[lid], reason: at);
        }
        expect(
          ((extras['gameData'] as Map)['livery'] as Map)['numberStyle'],
          'sprayed',
        );
        expect(
          [for (final i in json['images']! as List) (i as Map)['name']]
              .join(' '),
          contains('car_derby'),
        );

        // Small.
        for (final stem in ['stacks', 'board', 'chains']) {
          final of = [
            for (final p in m.pieces)
              if (p.name.startsWith('derby.$stem.')) p,
          ];
          expect(
            of.fold(0, (n, p) => n + p.mesh.indices.length ~/ 3),
            lessThan(700),
            reason: '$at $stem',
          );
        }
      }
    }, timeout: Timeout.none);
  }

  testWidgets('the chains stay on and go up with the bonnet', (tester) async {
    await tester.runAsync(() async {
      for (final b in carBodies) {
        for (final v in BonnetChains.values.skip(1)) {
          final car = await buildCar(_with(b.id, {BonnetChains.slot: v.name}));
          final parts = <String, Node>{};
          void find(Node n) {
            if (n.name.startsWith('derby.chains')) parts[n.name] = n;
            n.children.forEach(find);
          }

          find(car.root);
          final links = parts['derby.chains.links']!;
          final bolts = parts['derby.chains.bolts']!;
          // (The links' foremost corner, on the car.)
          final q = links.mesh!.positions;
          var tip = Vector3(q[0], q[1], q[2]);
          for (var i = 0; i + 2 < q.length; i += 3) {
            if (q[i] > tip.x) tip = Vector3(q[i], q[i + 1], q[i + 2]);
          }
          Matrix4 world(Node of) {
            late Matrix4 out;
            car.root.visit(Matrix4.identity(), (n, w) {
              if (n == of) out = w;
            });
            return out;
          }

          Vector3 at() => world(links).transform3(tip.clone());
          Vector3 bolt() => world(bolts).getTranslation();
          final low = at(), held = bolt();
          final opens = car.model.movers.any((m) => m.id == 'bonnet');
          var last = low.y;
          for (final open in [0.1, 0.4, 1.0]) {
            car.pose = CarPose({'bonnet': open});
            expect(links.visible && bolts.visible, isTrue, reason: b.id);
            expect((bolt() - held).length, lessThan(1e-6), reason: b.id);
            if (opens) {
              expect(at().y, greaterThan(last + 0.01), reason: '${b.id} $open');
            } else {
              expect((at() - low).length, lessThan(1e-6), reason: b.id);
            }
            last = at().y;
          }
          car.pose = CarPose.shut;
          expect((at() - low).length, lessThan(1e-5), reason: b.id);
          car.dispose();
        }
      }
    });
  }, timeout: Timeout.none);
}
