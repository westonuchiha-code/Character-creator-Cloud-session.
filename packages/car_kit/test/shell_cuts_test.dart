// The shell cuts (an open top, a pop-up top, a high roof): each on every
// one of the nine bodies, what clashes refused, in the exported .glb
// with its nodes, parts that open, damage stages and what it refuses.
import 'dart:math' as math;

import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart' show glbJson;
import 'package:engine3d/engine3d.dart' show Matrix4, Vector3;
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
      // The roof's mount is on its top: a basket stands on it (on a
      // hardtop's, within its top, on its crown).
      final mount = m.mounts.find(MountKind.roof)! as PanelMount;
      final lines = ShellLines.of(b.id)!;
      final hard = hardtopOn(b.id);
      final span = hardtopHighSpan(lines);
      for (final p in mount.outline) {
        expect(
          p.y,
          closeTo(lines.roofY(p.x, hard ? p.z : 0) + highRoofRise, 1e-6),
          reason: why,
        );
        if (hard) {
          expect(p.x, inInclusiveRange(span.topBack, span.topFront));
        }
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

  test('on the sports cars and the coupe the tops come with a hardtop', () {
    // (The owner: "it looks really stupid on the sports car ... a fabric
    // Hood ... with like a plastic piece on it"; "Hardtop first".)
    final hardtops = {'roadster', 'gullwingCoupe', 'retroCoupe'};
    for (final b in carBodies) {
      expect(hardtopOn(b.id), hardtops.contains(b.id), reason: b.id);
    }
    // (Dark fabric-grey texels of the body's page.)
    int fabric(CarModel m) {
      var n = 0;
      for (final c in m.page!) {
        final r = c >> 16 & 255, g = c >> 8 & 255, bl = c & 255;
        if (r >= 0x22 && r <= 0x36 && (g - r).abs() <= 3 && bl >= r) {
          if (bl - r <= 10) n++;
        }
      }
      return n;
    }

    for (final b in hardtops) {
      final lines = ShellLines.of(b)!;
      final stock = buildCarModel(_car(b));
      for (final t in ['popTop', 'highRoof']) {
        final why = '$b $t';
        final d = _car(b, {'top': t});
        expect(hasHardtop(d), isTrue, reason: why);
        final m = buildCarModel(d);
        final names = {for (final p in m.pieces) p.name};
        // The Roadster's fabric top is gone: its roof, its sides behind
        // the doors and its back are the body's paint.
        if (b == 'roadster') {
          expect(fabric(m), lessThan(fabric(stock) * 0.5), reason: why);
        }
        // A gullwing door gives its roof to the fixed roof and stays a
        // gull-wing, hinged along the hard roof's edge (the owner: "Keep
        // gull-wings"); its mount says so.
        final gullwing = lines.doors.any((x) => x.gullwing);
        expect(
          names.any((n) => n.endsWith('.roof') && n.startsWith('glass.')),
          isFalse,
          reason: why,
        );
        expect(names.contains('top.roof.right'), gullwing, reason: why);
        expect(names.contains('top.roof.left'), gullwing, reason: why);
        final lift = CarKit.wheelsOf(m.design).ride;
        final hinge = roofEdgeHinge(lines);
        final stockDoors = {
          for (final v in stock.movers)
            if (v.id.startsWith('door.')) v.id: v,
        };
        for (final v in m.movers.where((v) => v.id.startsWith('door.'))) {
          if (!gullwing) {
            // (Other doors as built.)
            expect(v.axis, stockDoors[v.id]!.axis, reason: '$why ${v.id}');
            expect(v.angle, stockDoors[v.id]!.angle, reason: '$why ${v.id}');
            continue;
          }
          final k = v.id.endsWith('.right') ? 1.0 : -1.0;
          expect(v.axis.x, closeTo(1, 1e-9), reason: '$why ${v.id}');
          expect(v.pivot.y, closeTo(hinge.y + lift, 1e-6), reason: why);
          expect(v.pivot.z, closeTo(k * hinge.z, 1e-6), reason: why);
          expect(v.angle, closeTo(-k * roofEdgeOpen, 1e-9), reason: why);
          // Open, the door lifts out and up clear of the hard roof and
          // the top on it: nothing of it inside the roof's edge over it.
          final c = math.cos(v.angle), sn = math.sin(v.angle);
          for (final p in m.pieces.where((p) => p.mover == v.id)) {
            final vs = p.mesh.positions;
            var high = -1e9;
            for (var i = 0; i < vs.length; i += 3) {
              final y = vs[i + 1] + p.position.y - v.pivot.y;
              final z = vs[i + 2] + p.position.z - v.pivot.z;
              final ry = y * c - z * sn, rz = y * sn + z * c;
              high = math.max(high, ry + v.pivot.y);
              if (ry + v.pivot.y > hinge.y + lift + 0.005) {
                expect(
                  (rz + v.pivot.z).abs(),
                  greaterThan(lines.roofEdgeZ - 0.005),
                  reason: '$why ${p.name}',
                );
              }
            }
            // (It lifts past level: the door's foot well over the roof's
            // edge, as the stock gull-wings stand open.)
            if (p.name == v.id) {
              expect(high, greaterThan(hinge.y + lift + 0.15), reason: why);
            }
          }
        }
        for (final x in m.mounts.of(MountKind.door).cast<DoorMount>()) {
          if (!gullwing) continue;
          expect(x.door, DoorKind.gullwing, reason: why);
          expect(x.hingeFrom.z.abs(), closeTo(hinge.z, 1e-6), reason: why);
          expect(x.hingeFrom.y, closeTo(hinge.y, 1e-6), reason: why);
          expect(x.openAngle, roofEdgeOpen, reason: why);
        }
        for (final p in m.pieces.where(
          (p) => p.mover?.startsWith('door.') ?? false,
        )) {
          expect(
            _top(p),
            lessThan(lines.roofEdgeY + lift + 0.01),
            reason: '$why ${p.name}',
          );
        }
        // The top is across the whole roof: out to its edges, from the
        // windscreen's header to the back glass.
        final own = m.pieces.where(
          (p) => p.name == popTopLid || p.name == 'top.high',
        );
        expect(own, hasLength(1), reason: why);
        final v = own.single.mesh.positions, o = own.single.position;
        var zmax = 0.0, xmin = 1e9, xmax = -1e9;
        for (var i = 0; i < v.length; i += 3) {
          zmax = math.max(zmax, (v[i + 2] + o.z).abs());
          xmin = math.min(xmin, v[i] + o.x);
          xmax = math.max(xmax, v[i] + o.x);
        }
        expect(zmax, greaterThan(lines.roofEdgeZ - 0.02), reason: why);
        expect(xmin, lessThan(lines.roofRearX + 0.02), reason: why);
        // (A pop-up lid's hinge is behind the roof's curved brow, in its
        // front third at most.)
        final run = lines.headerX - lines.roofRearX;
        expect(
          xmax,
          greaterThan(lines.headerX - (t == 'popTop' ? run * 0.32 : 0.02)),
          reason: why,
        );
        // A basket on a high roof leaves the doors free.
        if (t == 'highRoof') {
          final load = buildCarModel(_car(b, {'top': t, 'roofLoad': 'pod'}));
          expect(roofLoadKeepsShut(RoofLoad.pod, load.mounts), isEmpty);
        }
        // In the file: it says so, and which doors hinge at the roof's
        // edge.
        final json = glbJson(exportCarGlb(m))!;
        final extras =
            (json['extras'] ??
                    ((json['scenes'] as List).first as Map)['extras'])
                as Map;
        final shell = extras['shellParts'] as Map;
        expect(shell['hardtop'], isTrue, reason: why);
        expect(shell['doorsHingeAtFront'], isNull, reason: why);
        expect(
          shell['doorsHingeAtRoofEdge'],
          gullwing ? ['door.right', 'door.left'] : isNull,
          reason: why,
        );
        for (final n in names.where((n) => n.startsWith('top.roof.'))) {
          expect(shell['nodes'] as List, contains(n), reason: why);
        }
      }
    }
    // The other bodies keep their tops as they were.
    for (final b in carBodies.where((b) => !hardtops.contains(b.id))) {
      final json = glbJson(
        exportCarGlb(buildCarModel(_car(b.id, {'top': 'highRoof'}))),
      )!;
      final extras =
          (json['extras'] ?? ((json['scenes'] as List).first as Map)['extras'])
              as Map;
      expect((extras['shellParts'] as Map).containsKey('hardtop'), isFalse);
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
          // (A hardtop's roof panels are the roof, which takes no damage,
          // as the body's own roof; everything else is the top's.)
          if (n.startsWith('top.roof.')) {
            expect(hardtopOn(b.id), isTrue, reason: '$why $n');
            continue;
          }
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

  test('bubble windows: domed glass on every body, where it has room', () {
    for (final b in carBodies) {
      final why = b.id;
      final bare = buildCarModel(_car(b.id));
      final d = _car(b.id, {'bubbles': 'bubble'});
      expect(d.parts['bubbles'], 'bubble', reason: why);
      expect(CarKit.validate(d), isEmpty, reason: why);
      final m = buildCarModel(d);
      final place = bubblePlaceOf(b.id);
      final domes = [
        for (final p in m.pieces)
          if (p.glass &&
              switch (place) {
                BubblePlace.quarter => p.name.startsWith('glass.quarter.'),
                BubblePlace.back => p.name == 'glass.back',
                BubblePlace.panel => p.name.startsWith('bubble.'),
              })
            p,
      ];
      expect(domes, isNotEmpty, reason: why);
      for (final p in domes) {
        final was = bare.pieces.where((q) => q.name == p.name).firstOrNull;
        // Bulging out of where the flat glass was (or the side), along
        // the way the glass faces.
        final outward = place == BubblePlace.back
            ? Vector3(-1, 0, 0)
            : Vector3(0, 0, p.name.contains('right') ? 1 : -1);
        final n = paneNormal(was ?? p, outward);
        double far(CarPiece q) {
          final v = q.mesh.positions;
          var best = -1e9;
          for (var i = 0; i < v.length; i += 3) {
            best = math.max(
              best,
              (Vector3(v[i], v[i + 1], v[i + 2]) + q.position).dot(n),
            );
          }
          return best;
        }

        final base = was == null
            ? ShellLines.of(b.id)!.glassZ(1.2) * outward.z * n.z
            : far(was);
        expect(far(p), greaterThan(base + 0.02), reason: '$why ${p.name}');
        expect(p.mesh.triangleCount, greaterThan(40), reason: why);
      }
      final seals = m.pieces.where((p) => p.name.startsWith('bubble.seal.'));
      expect(seals, isNotEmpty, reason: why);
      for (final p in [...domes, ...seals]) {
        expect(damagePartOf(p, b.id), switch (place) {
          BubblePlace.back => 'window.rear',
          BubblePlace.panel => startsWith('wing.rear.'),
          BubblePlace.quarter => startsWith('window.quarter.'),
        }, reason: '$why ${p.name}');
      }
      // Louvres over a bubble back window are refused.
      final louvres = CarKit.slot('louvres')!.options
          .firstWhere((o) => o.id != 'none');
      expect(
        CarKit.comboProblem(d, louvres) != null,
        place == BubblePlace.back,
        reason: why,
      );
    }
  });

  test('roof windows: a row of panes along each roof edge, every body', () {
    for (final b in carBodies) {
      final why = b.id;
      final d = _car(b.id, {'roofWindows': 'strip'});
      expect(d.parts['roofWindows'], 'strip', reason: why);
      expect(CarKit.validate(d), isEmpty, reason: why);
      final m = buildCarModel(d);
      final glass = m.pieces.firstWhere((p) => p.name == 'glass.roof');
      expect(glass.glass, isTrue, reason: why);
      expect(glass.mesh.triangleCount, greaterThan(16), reason: why);
      expect(m.pieces.any((p) => p.name == 'glass.roof.seal'), isTrue);
      // The roof is cut away under the panes.
      double area(CarPiece p) {
        final v = p.mesh.positions, ix = p.mesh.indices;
        var a = 0.0;
        for (var t = 0; t < ix.length; t += 3) {
          Vector3 q(int k) => Vector3(
            v[ix[t + k] * 3],
            v[ix[t + k] * 3 + 1],
            v[ix[t + k] * 3 + 2],
          );
          a += (q(1) - q(0)).cross(q(2) - q(0)).length / 2;
        }
        return a;
      }

      final roof = m.pieces.firstWhere((p) => p.name == 'roof');
      final was = buildCarModel(_car(b.id)).pieces
          .firstWhere((p) => p.name == 'roof');
      expect(area(roof), lessThan(area(was) - 0.02), reason: why);
      for (final p in m.pieces.where((p) => p.name.startsWith('glass.roof'))) {
        expect(damagePartOf(p, b.id), roofWindowsPart, reason: why);
      }
      expect(damagePartsFor(d).any((p) => p.id == roofWindowsPart), isTrue);
    }
    expect(
      damagePartsFor(_car('keiVan')).any((p) => p.id == roofWindowsPart),
      isFalse,
    );
  });

  test('the tops refuse the windows that have nowhere to go', () {
    for (final b in carBodies) {
      String? why(String top, String slot, String id) => CarKit.comboProblem(
        _car(b.id, {'top': top}),
        CarKit.slot(slot)!.option(id)!,
      );
      expect(why('open', 'bubbles', 'bubble'), isNotNull, reason: b.id);
      expect(why('open', 'roofWindows', 'strip'), isNotNull, reason: b.id);
      expect(why('popTop', 'roofWindows', 'strip'), isNotNull, reason: b.id);
      expect(why('highRoof', 'roofWindows', 'strip'), isNotNull);
      expect(why('popTop', 'bubbles', 'bubble'), isNull, reason: b.id);
      expect(why('stock', 'roofWindows', 'strip'), isNull, reason: b.id);
    }
  });

  test('in the .glb: the bubble and roof windows', () {
    for (final b in carBodies) {
      final why = b.id;
      final m = buildCarModel(
        _car(b.id, {'bubbles': 'bubble', 'roofWindows': 'strip'}),
      );
      final json = glbJson(exportCarGlb(m))!;
      final nodes = {
        for (final n in (json['nodes'] as List).cast<Map>())
          n['name'] as String,
      };
      final extras =
          (json['extras'] ?? ((json['scenes'] as List).first as Map)['extras'])
              as Map;
      final shell = extras['shellParts'] as Map;
      final bubbles = shell['bubbles'] as Map;
      expect(bubbles['place'], bubblePlaceOf(b.id).name, reason: why);
      expect(bubbles['nodes'] as List, isNotEmpty, reason: why);
      for (final n in [
        ...bubbles['nodes'] as List,
        ...shell['nodes'] as List,
      ]) {
        expect(nodes, contains(n), reason: '$why $n');
      }
      expect(shell['nodes'], containsAll(['glass.roof', 'glass.roof.seal']));
      expect((shell['roofWindows'] as Map)['damagePart'], roofWindowsPart);
      final parts = (extras['damage'] as Map)['parts'] as Map;
      expect(parts.containsKey(roofWindowsPart), isTrue, reason: why);
      final design = CarDesign.fromJson(extras['design']);
      expect(design.parts['bubbles'], 'bubble', reason: why);
      expect(design.parts['roofWindows'], 'strip', reason: why);
    }
  }, timeout: const Timeout(Duration(minutes: 20)));

  test('twin rear doors: the rear lid as two doors, every body', () async {
    for (final b in carBodies) {
      final why = b.id;
      final d = _car(b.id, {'rearDoors': 'twin'});
      expect(d.parts['rearDoors'], 'twin', reason: why);
      expect(CarKit.validate(d), isEmpty, reason: why);
      final (lid, style) = twinLidOf(b.id);
      final m = buildCarModel(d);
      // The lid is gone as one part; two doors open with its pose key.
      expect(m.movers.any((mv) => mv.id == lid), isFalse, reason: why);
      final ids = twinDoorIds(b.id);
      for (final (i, id) in ids.indexed) {
        final mv = m.movers.firstWhere((mv) => mv.id == id);
        final k = i == 0 ? 1.0 : -1.0;
        expect(mv.opensWith, lid, reason: '$why $id');
        // Hinged at its own side's edge, up it or along the car.
        expect(mv.pivot.z * k, greaterThan(0.25), reason: '$why $id');
        expect(mv.axis.z, 0, reason: '$why $id');
        expect(
          style == TwinStyle.barn ? mv.axis.y : mv.axis.x,
          greaterThan(0.9),
          reason: '$why $id',
        );
        final on = m.pieces.where((p) => p.mover == id).toList();
        expect(on, isNotEmpty, reason: '$why $id');
        // Each door on its own side of the seam, except what goes whole
        // to the right door.
        for (final p in on) {
          // (The plate, the rear sticker and the seam's rubber: on the
          // right door, across the middle.)
          if (p.name == 'plate.rear' || p.name == 'sticker.rear') continue;
          if (p.name == '$lid.seam') {
            expect(i, 0, reason: why);
            expect(damagePartOf(p, b.id), 'boot', reason: why);
            continue;
          }
          if (p.lamp != null) continue;
          final v = p.mesh.positions;
          for (var j = 2; j < v.length; j += 3) {
            expect(
              (v[j] + p.position.z) * k,
              greaterThan(twinGap - 1e-4),
              reason: '$why ${p.name}',
            );
          }
          expect(damagePartOf(p, b.id), isNotNull, reason: '$why ${p.name}');
        }
      }
      // Opening it: each door turns away from the car (out and back for
      // barn doors, up for a lid).
      final car = await instantiateCar(m);
      final onDoors = {
        for (final n in car.root.byName().values)
          if (n.name.contains('.twin.')) ...n.children,
      };
      double reach(int axis, double sign) {
        var best = -1e9;
        car.root.visit(Matrix4.identity(), (n, world) {
          final v = n.mesh?.positions;
          if (v == null || !onDoors.contains(n)) return;
          for (var j = 0; j < v.length; j += 3) {
            final q = world.transformed3(Vector3(v[j], v[j + 1], v[j + 2]));
            best = math.max(best, sign * q[axis]);
          }
        });
        return best;
      }

      final (ax, sign) = style == TwinStyle.barn ? (0, -1.0) : (1, 1.0);
      final before = reach(ax, sign);
      car.pose = CarPose.allOpen;
      expect(reach(ax, sign), greaterThan(before + 0.2), reason: why);
      // The pieces on the lid go to its doors: the rear damage part.
      expect(damagePartsFor(d).any((p) => p.id == 'boot'), isTrue);
    }
  });

  test('twin rear doors refuse a wing where it stands on the rear lid', () {
    for (final b in carBodies) {
      for (final w in Wing.values.skip(1)) {
        final withWing = _car(b.id, {'wing': w.name});
        if (withWing.parts['wing'] != w.name) continue;
        final onLid = buildCarModel(withWing).pieces.any(
          (p) => p.name.startsWith('rearWing') && p.mover == twinLidOf(b.id).$1,
        );
        final twin = CarKit.slot('rearDoors')!.option('twin')!;
        expect(
          CarKit.comboProblem(withWing, twin) != null,
          onLid,
          reason: '${b.id} ${w.name}',
        );
        expect(
          CarKit.comboProblem(
                _car(b.id, {'rearDoors': 'twin'}),
                CarKit.slot('wing')!.option(w.name)!,
              ) !=
              null,
          onLid,
          reason: '${b.id} ${w.name}',
        );
      }
    }
  }, timeout: const Timeout(Duration(minutes: 20)));

  test('in the .glb: the twin rear doors', () {
    for (final b in carBodies) {
      final why = b.id;
      final m = buildCarModel(_car(b.id, {'rearDoors': 'twin'}));
      final json = glbJson(exportCarGlb(m))!;
      final named = {
        for (final n in (json['nodes'] as List).cast<Map>())
          n['name'] as String: n,
      };
      final extras =
          (json['extras'] ?? ((json['scenes'] as List).first as Map)['extras'])
              as Map;
      final doors = (extras['shellParts'] as Map)['rearDoors'] as Map;
      expect(doors['style'], twinLidOf(b.id).$2.name, reason: why);
      expect(doors['opensWith'], twinLidOf(b.id).$1, reason: why);
      expect(doors['doors'], twinDoorIds(b.id), reason: why);
      for (final id in twinDoorIds(b.id)) {
        final e = named[id]!['extras'] as Map;
        expect(e['opens'], isTrue, reason: '$why $id');
        expect(e['opensWith'], twinLidOf(b.id).$1, reason: '$why $id');
        expect(named[id]!['children'], isNotEmpty, reason: '$why $id');
      }
      for (final n in doors['nodes'] as List) {
        expect(named.keys, contains(n), reason: '$why $n');
      }
      final parts = (extras['damage'] as Map)['parts'] as Map;
      expect(parts.containsKey('boot'), isTrue, reason: why);
      final design = CarDesign.fromJson(extras['design']);
      expect(design.parts['rearDoors'], 'twin', reason: why);
    }
  }, timeout: const Timeout(Duration(minutes: 20)));
}
