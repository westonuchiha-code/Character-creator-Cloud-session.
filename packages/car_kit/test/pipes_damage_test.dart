// A fitted exhaust takes battle damage like the rest of the car (EXPORTS.md,
// Cars: Damage): every exhaust but the stock one, on every body, beat up
// (dented, leaning, sooty), damaged (kinked or hanging, its finish worn)
// and wrecked (broken off: a stub left, the pipes a loose piece the file
// keeps hidden for a game to drop).
import 'package:car_kit/car_kit.dart';
import 'package:car_kit/src/damage/damage.dart' show DamageSource;
import 'package:character_kit/facet.dart' show glbJson;
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

CarDesign _car(String body, [Map<String, String> more = const {}]) =>
    CarKit.repair(CarDesign(parts: {'body': body, ...more}));

const _fitted = Exhaust.values;

List<double> _box(List<CarPiece> pieces) {
  final b = [1e9, 1e9, 1e9, -1e9, -1e9, -1e9];
  for (final p in pieces) {
    final m = p.mesh.bounds;
    for (var k = 0; k < 3; k++) {
      if (m[k] + p.position[k] < b[k]) b[k] = m[k] + p.position[k];
      if (m[k + 3] + p.position[k] > b[k + 3]) {
        b[k + 3] = m[k + 3] + p.position[k];
      }
    }
  }
  return b;
}

/// The edges of [m] only one triangle has (by place).
int _openEdges(Mesh m) {
  String key(int i) =>
      [for (var a = 0; a < 3; a++) (m.positions[i * 3 + a] * 1e4).round()]
          .join(',');
  final count = <String, int>{};
  for (var t = 0; t + 2 < m.indices.length; t += 3) {
    final v = [for (var k = 0; k < 3; k++) key(m.indices[t + k])];
    for (var k = 0; k < 3; k++) {
      final a = v[k], b = v[(k + 1) % 3];
      if (a == b) continue;
      final e = a.compareTo(b) < 0 ? '$a|$b' : '$b|$a';
      count[e] = (count[e] ?? 0) + 1;
    }
  }
  return count.values.where((n) => n == 1).length;
}

int _tris(List<CarPiece> pieces) =>
    pieces.fold(0, (n, p) => n + p.mesh.triangleCount);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every fitted exhaust on every body at every stage', () {
    for (final b in carBodies) {
      for (final e in _fitted) {
        final why = '${b.id} ${e.name}';
        final d = _car(b.id, {'exhaust': e.name, 'engine': 'stockThree'});
        expect(d.parts['exhaust'], e.name, reason: why);
        expect(hasExhaustPart(d), isTrue, reason: why);
        expect(
          [for (final p in damagePartsFor(d)) p.id],
          contains('exhaust'),
          reason: why,
        );
        final m = buildCarModel(d);
        final src = DamageSource(m.undamaged, b.id);
        final good = src.stagePieces('exhaust', 0);
        expect(good, isNotEmpty, reason: why);
        final was = _box(good);
        final sums = <double>{};
        for (final s in DamageStage.values.skip(1)) {
          final w = '$why ${s.name}';
          final pieces = src.stagePieces('exhaust', s.index);
          expect(pieces, isNotEmpty, reason: w);
          for (final p in pieces) {
            expect(p.name, 'exhaust.${s.name}', reason: w);
            expect(p.damagePart, 'exhaust', reason: w);
            expect(p.stage, s.index, reason: w);
          }
          final now = _box(pieces);
          // Still on the car: off the ground, nothing flung off.
          expect(now[1], greaterThan(0.005), reason: '$w low');
          for (var k = 0; k < 6; k++) {
            final grew = k < 3 ? was[k] - now[k] : now[k] - was[k];
            expect(grew, lessThan(0.35), reason: '$w [$k]');
          }
          // Each stage its own shape.
          var sum = 0.0;
          for (final p in pieces) {
            for (var i = 0; i < p.mesh.positions.length; i++) {
              sum += p.mesh.positions[i] * (1 + i % 3);
            }
          }
          expect(sums.add((sum * 1e3).roundToDouble()), isTrue, reason: w);
          // Sooty: darker than it was.
          double light(List<CarPiece> ps) {
            var t = 0.0, n = 0;
            for (final p in ps) {
              for (final c in p.mesh.colors!) {
                t += (c >> 8) & 255;
                n++;
              }
            }
            return t / n;
          }

          expect(light(pieces), lessThan(light(good)), reason: '$w soot');
          final loose = src.plan('exhaust', s.index).loosePieces(good);
          if (s != DamageStage.wrecked) {
            expect(loose, isEmpty, reason: w);
            continue;
          }
          // Wrecked: broken off. A stub stays, smaller than the pipes
          // were; the rest is the loose piece, where it was.
          expect(loose, isNotEmpty, reason: w);
          final cut = src.stagePieces('exhaust', 2);
          expect(_tris(pieces), lessThan(_tris(cut)), reason: '$w stub');
          expect(_tris(loose), greaterThan(0), reason: w);
          final lb = _box(loose);
          for (var k = 0; k < 3; k++) {
            // (Kinked as it was before it broke: near where it was.)
            expect(lb[k], greaterThan(was[k] - 0.35), reason: '$w loose');
            expect(lb[k + 3], lessThan(was[k + 3] + 0.35), reason: '$w loose');
          }
          for (final l in loose) {
            final lw = '$w ${l.name}';
            expect(l.name, startsWith('exhaust.loose'), reason: lw);
            // A whole object of its own: closed all round (every edge
            // has two faces), its place its middle.
            expect(_openEdges(l.mesh), 0, reason: '$lw closed');
            final mb = l.mesh.bounds;
            for (var k = 0; k < 3; k++) {
              expect(mb[k] + mb[k + 3], closeTo(0, 1e-4), reason: '$lw middle');
            }
          }
          expect(
            {for (final l in loose) l.name}.length,
            loose.length,
            reason: '$w names',
          );
          // (A tall pipe: most of its height gone.)
          if (e.tall) {
            final sb = _box(pieces);
            expect(
              sb[4] - sb[1],
              lessThan((was[4] - was[1]) * 0.5),
              reason: '$w gone',
            );
          }
          expect(
            src.plan('exhaust', s.index).breakPoints,
            isNotEmpty,
            reason: w,
          );
        }
      }
    }
  });

  test(
    'in the .glb: every stage, and the broken-off pipes hidden',
    timeout: const Timeout(Duration(minutes: 15)),
    () async {
      for (final (b, e) in [
        for (final b in carBodies) (b.id, Exhaust.takeyariTall),
        for (final e in _fitted) ('hotHatch', e),
        ('keiVan', Exhaust.takeyariRoof),
        ('roadster', Exhaust.sidePipes),
      ]) {
        final why = '$b ${e.name}';
        final d = _car(b, {'exhaust': e.name, 'engine': 'stockThree'});
        final m = buildCarModel(d);
        final glb = exportCarGlb(m);
        final json = glbJson(glb)!;
        final extras =
            (json['extras'] ??
                    ((json['scenes'] as List).first as Map)['extras'])
                as Map;
        final part =
            ((extras['damage'] as Map)['parts'] as Map)['exhaust'] as Map;
        expect(part['kind'], 'exhaust', reason: why);
        final nodes = {
          for (final n in json['nodes'] as List) (n as Map)['name']: n,
        };
        for (final s in DamageStage.values) {
          final list = (part['nodes'] as Map)[s.name] as List;
          expect(list, isNotEmpty, reason: '$why ${s.name}');
          for (final n in list) {
            expect(nodes, contains(n), reason: '$why $n');
          }
        }
        final loose = part['loose'] as Map;
        expect(loose['stage'], 'wrecked', reason: why);
        expect(loose['brokeAt'], isNotEmpty, reason: why);
        for (final n in loose['nodes'] as List) {
          final x = (nodes[n] as Map)['extras'] as Map;
          expect(x['looseOf'], 'exhaust', reason: why);
          expect(x['visible'], false, reason: why);
          expect(x['massKg'] as num, greaterThan(0.05), reason: why);
          expect(x['massKg'] as num, lessThan(40), reason: why);
          expect((x['size'] as List).cast<num>().every((c) => c > 0), isTrue);
          // Its node stands at its middle.
          expect((nodes[n] as Map)['translation'], isNotNull, reason: why);
        }
        expect(
          (loose['pieces'] as List).length,
          (loose['nodes'] as List).length,
        );
        // Switched: the stage's pipes shown, the loose piece never.
        final loaded = await loadGltfModel(glb, name: why);
        final sw = CarGlbSwitches(loaded.node, glb);
        expect(sw.damageParts, contains('exhaust'), reason: why);
        expect(sw.looseOf('exhaust'), isNotEmpty, reason: why);
        expect(sw.looseOf('bonnet'), isEmpty, reason: why);
        Set<String> shown() {
          final out = <String>{};
          void walk(Node n) {
            if (!n.visible) return;
            if (n.mesh != null) out.add(n.name);
            n.children.forEach(walk);
          }

          walk(loaded.node);
          return out;
        }

        expect(shown(), contains('exhaust'), reason: why);
        for (final s in DamageStage.values.skip(1)) {
          sw.setDamage('exhaust', s);
          final now = shown();
          expect(now, contains('exhaust.${s.name}'), reason: '$why ${s.name}');
          expect(now, isNot(contains('exhaust')), reason: '$why ${s.name}');
          expect(now.where((n) => n.contains('loose')), isEmpty, reason: why);
          // The creator draws the same.
          final mc = buildCarModel(damagePart(d, 'exhaust', s));
          expect(
            mc.pieces.where((p) => p.name == 'exhaust.${s.name}'),
            isNotEmpty,
            reason: '$why ${s.name} creator',
          );
          expect(
            mc.pieces.where((p) => p.name.contains('loose')),
            isEmpty,
            reason: why,
          );
          // A file of that design alone names the stage's node.
          if (e.custom && s == DamageStage.wrecked) {
            final one = glbJson(exportCarGlb(mc, damage: false))!;
            final x =
                (one['extras'] ??
                        ((one['scenes'] as List).first as Map)['extras'])
                    as Map;
            expect(
              (x['showExhaust'] as Map)['node'],
              'exhaust.wrecked',
              reason: why,
            );
          }
        }
        sw.damage = {};
        expect(shown(), contains('exhaust'), reason: why);
      }
    },
  );

  test('every finish is worn and sooty', () {
    for (final f in PipeFinish.values) {
      final d = _car('hotHatch', {
        'exhaust': 'takeyari',
        'engine': 'stockThree',
        'pipeFinish': f.name,
      });
      final m = buildCarModel(d);
      final src = DamageSource(m.undamaged, 'hotHatch');
      final good = src.stagePieces('exhaust', 0).single;
      for (final s in [1, 2]) {
        final p = src.stagePieces('exhaust', s).single;
        // Patches of bare steel: texels the good pipe does not use.
        final had = {
          for (var i = 0; i < good.mesh.uvs.length; i += 2)
            (
              (good.mesh.uvs[i] * 4096).round(),
              (good.mesh.uvs[i + 1] * 4096).round(),
            ),
        };
        var worn = 0;
        for (var i = 0; i < p.mesh.uvs.length; i += 2) {
          if (!had.contains((
            (p.mesh.uvs[i] * 4096).round(),
            (p.mesh.uvs[i + 1] * 4096).round(),
          ))) {
            worn++;
          }
        }
        expect(worn, greaterThan(0), reason: '${f.name} stage $s');
      }
    }
  });

  test('only a car that burns fuel has the part', () {
    final plain = _car('hotHatch');
    expect(hasExhaustPart(plain), isTrue);
    expect([for (final p in damagePartsFor(plain)) p.id], contains('exhaust'));
    final worn = _car('hotHatch', {
      'exhaust': 'takeyari',
      'engine': 'stockThree',
    }).copyWith(damage: {'exhaust': 'wrecked', 'bonnet': 'beatUp'});
    expect(CarKit.validate(worn), isEmpty);
    expect(CarKit.repair(worn).damage, worn.damage);
    expect(damageAll(worn, DamageStage.damaged).damage['exhaust'], 'damaged');
    // (A motor has no pipes to damage.)
    final asked = worn.withPart('engine', 'electric');
    final motor = CarKit.repair(asked);
    if (motor.parts['engine'] == 'electric') {
      expect(hasExhaustPart(motor), isFalse);
      expect(
        buildCarModel(motor).pieces.where((p) => p.name.startsWith('exhaust')),
        isEmpty,
      );
      expect(motor.damage, {'bonnet': 'beatUp'});
      expect(
        [for (final p in damagePartsFor(motor)) p.id],
        [for (final p in damagePartsOf('hotHatch')) p.id],
      );
      expect(
        CarKit.validate(motor.copyWith(damage: {'exhaust': 'damaged'})),
        isNotEmpty,
      );
    }
  });
}
