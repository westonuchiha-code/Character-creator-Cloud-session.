// The shell cuts (an open top first): each on every one of the nine
// bodies, the roof gone and the cut closed, what clashes refused, in the
// exported .glb with its nodes, damage stages and what it refuses.
import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart' show glbJson;
import 'package:flutter_test/flutter_test.dart';

CarDesign _car(String body, [Map<String, String> more = const {}]) =>
    CarKit.repair(CarDesign(parts: {'body': body, ...more}));

/// The highest point of [p] (car space).
double _top(CarPiece p) {
  final v = p.mesh.positions;
  var top = -1e9;
  for (var i = 1; i < v.length; i += 3) {
    if (v[i] + p.position.y > top) top = v[i] + p.position.y;
  }
  return top;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('an open top: no roof on any body, the cut closed', () {
    for (final b in carBodies) {
      final why = b.id;
      final d = _car(b.id, {'top': 'open'});
      expect(d.parts['top'], 'open', reason: why);
      expect(CarKit.validate(d), isEmpty, reason: why);
      final m = buildCarModel(d);
      final names = {for (final p in m.pieces) p.name};
      for (final gone in ['roof', 'headliner', 'glass.back', 'glass.hatch']) {
        expect(names, isNot(contains(gone)), reason: '$why $gone');
      }
      expect(names.where((n) => n.startsWith('glass.quarter')), isEmpty);
      expect(names, contains('glass.windscreen'), reason: why);
      expect(names, contains('top.header'), reason: why);
      expect(names, containsAll(['top.pillar.right', 'top.pillar.left']));
      expect(names.contains('top.folded'), b.id == 'roadster', reason: why);
      expect(m.mounts.cabin.roofless, isTrue, reason: why);
      expect(buildCarModel(_car(b.id)).mounts.cabin.roofless, isFalse);
      // Nothing of the body stands over the belt behind the windscreen
      // but the frameless door glass, a folded top and a truck's guard.
      final lines = ShellLines.of(b.id)!;
      final belt = lines.beltY(0);
      for (final p in m.pieces) {
        if (p.wheel || p.extra) continue;
        if (p.name.startsWith('glass.door.')) {
          expect(
            _top(p),
            lessThan(belt + openGlass + 0.06),
            reason: '$why ${p.name}',
          );
        }
      }
      // Every piece it adds is one game's AI can find.
      for (final p in m.pieces) {
        if (p.name.startsWith('top.')) {
          expect(isShellCutPiece(p.name), isTrue);
          expect(p.mesh.triangleCount, greaterThan(0), reason: p.name);
        }
      }
      // Gullwing doors hinge at the front instead of the roof.
      for (final v in m.movers) {
        if (v.id.startsWith('door.') && b.id == 'gullwingCoupe') {
          expect(v.axis.y.abs(), closeTo(1, 1e-6), reason: '$why ${v.id}');
        }
      }
      // The windows still wind down.
      expect(
        m.movers.where((v) => v.id.startsWith('window.')),
        isNotEmpty,
        reason: why,
      );
    }
  });

  test('what has no roof to stand on is refused, and says why', () {
    for (final b in carBodies) {
      final d = _car(b.id, {'top': 'open'});
      String? why(String slot, String id) =>
          CarKit.comboProblem(d, CarKit.slot(slot)!.option(id)!);
      expect(why('roofRack', 'basket'), contains('open top'), reason: b.id);
      expect(why('visors', 'smoke'), isNotNull, reason: b.id);
      expect(why('roofRack', 'none'), isNull, reason: b.id);
      // A repair takes them off; the top stays.
      final both = CarKit.repair(
        CarDesign(parts: {'body': b.id, 'roofRack': 'basket', 'top': 'open'}),
      );
      expect(both.parts['top'], 'open', reason: b.id);
      expect(both.parts['roofRack'], anyOf(isNull, 'none'), reason: b.id);
    }
  });

  test('in the .glb: its nodes, damage stages, what it refuses', () {
    for (final b in carBodies) {
      final why = b.id;
      final m = buildCarModel(_car(b.id, {'top': 'open'}));
      final json = glbJson(exportCarGlb(m))!;
      final nodes = {
        for (final n in (json['nodes'] as List).cast<Map>())
          n['name'] as String,
      };
      final extras =
          (json['extras'] ?? ((json['scenes'] as List).first as Map)['extras'])
              as Map;
      final shell = extras['shellParts'] as Map;
      expect(shell['top'], 'open', reason: why);
      expect(shell['roofless'], isTrue, reason: why);
      expect(shell['refuses'] as List, isNotEmpty, reason: why);
      expect(shell['nodes'] as List, isNotEmpty, reason: why);
      for (final n in shell['nodes'] as List) {
        expect(nodes, contains(n), reason: '$why $n');
      }
      expect(nodes, isNot(contains('roof')), reason: why);
      expect((extras['cabin'] as Map)['roofless'], isTrue, reason: why);
      // The ledges along the sides dent with the rear wings.
      final parts = (extras['damage'] as Map)['parts'] as Map;
      for (final s in ['right', 'left']) {
        final ledge = 'top.ledge.$s';
        if (!nodes.contains(ledge)) continue;
        final part = parts['wing.rear.$s'] as Map;
        for (final st in DamageStage.values.skip(1)) {
          expect(
            (part['nodes'] as Map)[st.name],
            contains('$ledge.${st.name}'),
            reason: '$why $ledge ${st.name}',
          );
        }
      }
      // The design comes back from the file.
      expect(CarDesign.fromJson(extras['design']).parts['top'], 'open');
      // A car as built says nothing.
      final stock = glbJson(exportCarGlb(buildCarModel(_car(b.id))))!;
      final se =
          (stock['extras'] ??
                  ((stock['scenes'] as List).first as Map)['extras'])
              as Map;
      expect(se.containsKey('shellParts'), isFalse, reason: why);
    }
  }, timeout: const Timeout(Duration(minutes: 20)));
}
