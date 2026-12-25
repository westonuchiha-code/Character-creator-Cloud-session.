// The shell cuts (an open top, a pop-up top, a high roof): each on every
// one of the nine bodies, what clashes refused, in the exported .glb
// with its nodes, parts that open, damage stages and what it refuses.
import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart' show glbJson;
import 'package:flutter_test/flutter_test.dart';

CarDesign _car(String body, [Map<String, String> more = const {}]) =>
    CarKit.repair(CarDesign(parts: {'body': body, ...more}));

/// The highest point of [p] (car space).
/// The highest point of [pieces] (car space; a part that opens shut).
double _topOf(Iterable<CarPiece> pieces) =>
    pieces.map(_top).fold(-1e9, (a, b) => a > b ? a : b);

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

  test('a pop-up top: a lid that opens on a canvas tent, every body', () {
    for (final b in carBodies) {
      final why = b.id;
      final d = _car(b.id, {'top': 'popTop'});
      expect(d.parts['top'], 'popTop', reason: why);
      expect(CarKit.validate(d), isEmpty, reason: why);
      final m = buildCarModel(d);
      final names = {for (final p in m.pieces) p.name};
      // The roof stays under it; the seats keep their roof.
      expect(names, contains('roof'), reason: why);
      expect(m.mounts.cabin.roofless, isFalse, reason: why);
      expect(names, containsAll([popTopLid, 'top.canvas.0']), reason: why);
      final lid = m.movers.firstWhere((v) => v.id == popTopLid);
      expect(lid.axis.z.abs(), closeTo(1, 1e-9), reason: why);
      // It lifts at the back, at a tent's angle, never straight up.
      expect(-lid.angle, inInclusiveRange(0.15, 0.75), reason: why);
      // The canvas: a fan of wedges, each turning with the lid by its
      // share, shown only with it open.
      final canvas = [
        for (final v in m.movers)
          if (v.id.startsWith('top.canvas.')) v,
      ];
      expect(canvas, isNotEmpty, reason: why);
      for (final v in canvas) {
        expect(v.opensWith, popTopLid, reason: '$why ${v.id}');
        expect(v.angle.sign, lid.angle.sign, reason: '$why ${v.id}');
        expect(v.angle.abs(), lessThan(lid.angle.abs()), reason: why);
        expect(names, contains(v.id), reason: why);
      }
      for (final n in names.where((n) => n.startsWith('top.canvas'))) {
        expect(m.shownWith[n], popTopLid, reason: '$why $n');
      }
      expect(CarPose.allOpen.of(popTopLid), 1);
      // Shut, it lies low on the roof.
      final roofTop = _top(m.pieces.firstWhere((p) => p.name == 'roof'));
      expect(
        _topOf(m.pieces.where((p) => p.name.startsWith('top.lid'))),
        lessThan(roofTop + 0.3),
        reason: why,
      );
      for (final p in m.pieces.where((p) => isShellTopGear(p.name))) {
        expect(damagePartOf(p, b.id), shellTopPart, reason: '$why ${p.name}');
      }
    }
  });

  test('a high roof: a box on the roof, what stands on it on top', () {
    for (final b in carBodies) {
      final why = b.id;
      final d = _car(b.id, {'top': 'highRoof'});
      expect(CarKit.validate(d), isEmpty, reason: why);
      final m = buildCarModel(d);
      final names = {for (final p in m.pieces) p.name};
      expect(names, containsAll(['roof', 'top.high', 'top.high.inside']));
      expect(
        names,
        containsAll(['top.high.glass.right', 'top.high.glass.left']),
        reason: why,
      );
      for (final s in ['right', 'left']) {
        expect(
          m.pieces.firstWhere((p) => p.name == 'top.high.glass.$s').glass,
          isTrue,
        );
      }
      final roof = _top(m.pieces.firstWhere((p) => p.name == 'roof'));
      final box = _top(m.pieces.firstWhere((p) => p.name == 'top.high'));
      expect(box, greaterThan(roof + highRoofRise - 0.02), reason: why);
      for (final p in m.pieces.where((p) => isShellTopGear(p.name))) {
        expect(damagePartOf(p, b.id), shellTopPart, reason: '$why ${p.name}');
      }
      // The roof's mount is on its top: a basket stands on it.
      final mount = m.mounts.find(MountKind.roof)! as PanelMount;
      final lines = ShellLines.of(b.id)!;
      for (final p in mount.outline) {
        expect(
          p.y,
          closeTo(lines.roofY(p.x, 0) + highRoofRise, 1e-6),
          reason: why,
        );
      }
      // (Where the body as built takes one: not the Roadster's soft top.)
      if (_car(b.id, {'roofRack': 'basket'}).parts['roofRack'] != 'basket') {
        continue;
      }
      final rack = _car(b.id, {'top': 'highRoof', 'roofRack': 'basket'});
      expect(rack.parts['roofRack'], 'basket', reason: why);
      final rm = buildCarModel(rack);
      final basket = [
        for (final p in rm.pieces)
          if (p.extra && !isShellCutPiece(p.name) && _top(p) > box) p,
      ];
      expect(basket, isNotEmpty, reason: '$why basket over the box');
    }
  });

  test('each top refuses what has its place, and says why', () {
    for (final b in carBodies) {
      String? why(String top, String slot, String id) => CarKit.comboProblem(
        _car(b.id, {'top': top}),
        CarKit.slot(slot)!.option(id)!,
      );
      expect(why('popTop', 'roofRack', 'basket'), contains('pop-up top'));
      expect(why('popTop', 'visors', 'smoke'), isNull, reason: b.id);
      expect(why('highRoof', 'roofRack', 'basket'), isNull, reason: b.id);
      expect(why('highRoof', 'decor', 'ivy'), contains('high roof'));
    }
  });

  test('a top on the roof is a damage part only with it on', () {
    for (final t in ['popTop', 'highRoof']) {
      final d = _car('keiVan', {'top': t});
      expect(damagePartsFor(d).any((p) => p.id == shellTopPart), isTrue);
    }
    expect(
      damagePartsFor(_car('keiVan')).any((p) => p.id == shellTopPart),
      isFalse,
    );
    expect(
      CarKit.repair(_car('keiVan').copyWith(damage: {shellTopPart: 'wrecked'}))
          .damage,
      isEmpty,
    );
  });

  test('in the .glb: the pop-up top and the high roof', () {
    for (final b in carBodies) {
      for (final t in ['popTop', 'highRoof']) {
        final why = '${b.id} $t';
        final m = buildCarModel(_car(b.id, {'top': t}));
        final json = glbJson(exportCarGlb(m))!;
        final nodes = <String, Map>{};
        for (final n in (json['nodes'] as List).cast<Map>()) {
          final name = n['name'] as String;
          if ((nodes[name]?['extras'] as Map?)?['opens'] == true) continue;
          nodes[name] = n;
        }
        final extras =
            (json['extras'] ??
                    ((json['scenes'] as List).first as Map)['extras'])
                as Map;
        final shell = extras['shellParts'] as Map;
        expect(shell['top'], t, reason: why);
        expect(shell['damagePart'], shellTopPart, reason: why);
        expect(shell['refuses'] as List, isNotEmpty, reason: why);
        final part =
            ((extras['damage'] as Map)['parts'] as Map)[shellTopPart] as Map;
        for (final n in shell['nodes'] as List) {
          expect(nodes.keys, contains(n), reason: '$why $n');
          for (final s in DamageStage.values.skip(1)) {
            expect(
              (part['nodes'] as Map)[s.name],
              contains('$n.${s.name}'),
              reason: '$why $n ${s.name}',
            );
          }
        }
        final images = [
          for (final i in (json['images'] as List? ?? const []))
            (i as Map)['name'],
        ];
        expect(images, contains('room:$shellTopTexture'), reason: why);
        if (t == 'popTop') {
          final opens = (shell['opens'] as List).cast<String>();
          expect(opens.first, popTopLid, reason: why);
          for (final o in opens) {
            final e = nodes[o]?['extras'] as Map?;
            expect(e?['opens'], isTrue, reason: '$why $o');
            if (o != popTopLid) {
              expect(e?['opensWith'], popTopLid, reason: '$why $o');
            }
          }
          for (final n in nodes.keys.where((n) => n.startsWith('top.canvas'))) {
            if (nodes[n]?['mesh'] == null) continue;
            expect(
              (nodes[n]!['extras'] as Map)['showsWith'],
              popTopLid,
              reason: '$why $n',
            );
          }
        } else {
          expect(shell['roofRaisedBy'], highRoofRise, reason: why);
          expect(shell.containsKey('opens'), isFalse, reason: why);
        }
        expect(CarDesign.fromJson(extras['design']).parts['top'], t);
      }
    }
  }, timeout: const Timeout(Duration(minutes: 20)));
}
