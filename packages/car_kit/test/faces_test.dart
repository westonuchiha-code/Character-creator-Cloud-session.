// The whole fronts (round eyes, frog eyes, pop-up lids, cut-in lamps, a
// box of four, slim lamps; the chrome bar grille; the chrome blade and
// the wide mouth bumpers) on every body, read back from the exported
// .glb: the design, the pieces, the lids' part that opens, the lamps'
// data, and the number plate standing before whichever bumper is fitted.
library;

import 'dart:math' as math;

import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart' show glbJson;
import 'package:flutter_test/flutter_test.dart';

import 'support/car_cache.dart';

CarDesign _car(String body, [Map<String, String> more = const {}]) =>
    CarKit.repair(CarDesign(parts: {'body': body, ...more}));

/// The pieces each new lamp adds (beside the lamps themselves).
const _lampAdds = {
  'roundEyes': ['pod.right', 'pod.left', 'lamp.head.right', 'lamp.head.left'],
  'frogEye': ['pod.right', 'pod.left', 'lamp.head.right', 'lamp.head.left'],
  'boxFour': [
    'pod.right',
    'pod.left',
    'lamp.head.right',
    'lamp.head.left',
    'light.head.right.high',
    'light.head.left.high',
  ],
  'slim': ['pod.right', 'pod.left', 'lamp.head.right', 'lamp.head.left'],
  'cutIn': ['pod.right', 'pod.left'],
  'popUp': [
    'lid.head.right',
    'lid.head.left',
    'lid.head.right.under',
    'lid.head.left.under',
  ],
};

/// The foremost point of the pieces named [name], and of the bumper's
/// skin where it crosses the plate.
(double plate, double skin) _plateAndSkin(CarModel m) {
  final plate = m.pieces.firstWhere((p) => p.name == 'plate.front');
  final v = plate.mesh.positions;
  var x = -1e9, y0 = 1e9, y1 = -1e9, z0 = 1e9, z1 = -1e9;
  for (var i = 0; i < v.length; i += 3) {
    x = math.max(x, v[i] + plate.position.x);
    y0 = math.min(y0, v[i + 1] + plate.position.y);
    y1 = math.max(y1, v[i + 1] + plate.position.y);
    z0 = math.min(z0, v[i + 2] + plate.position.z);
    z1 = math.max(z1, v[i + 2] + plate.position.z);
  }
  var skin = -1e9;
  for (final p in m.pieces.where((p) => p.name == 'bumper.front.nose')) {
    final q = p.mesh.positions, ix = p.mesh.indices;
    for (var t = 0; t + 2 < ix.length; t += 3) {
      var tx = -1e9, ty0 = 1e9, ty1 = -1e9, tz0 = 1e9, tz1 = -1e9;
      for (var c = 0; c < 3; c++) {
        final i = ix[t + c] * 3;
        tx = math.max(tx, q[i] + p.position.x);
        ty0 = math.min(ty0, q[i + 1] + p.position.y);
        ty1 = math.max(ty1, q[i + 1] + p.position.y);
        tz0 = math.min(tz0, q[i + 2] + p.position.z);
        tz1 = math.max(tz1, q[i + 2] + p.position.z);
      }
      if (ty1 > y0 + 0.004 &&
          ty0 < y1 - 0.004 &&
          tz1 > z0 + 0.004 &&
          tz0 < z1 - 0.004) {
        skin = math.max(skin, tx);
      }
    }
  }
  return (x, skin);
}

void main() {
  test('every new front part is an option on every body', () {
    for (final b in carBodies) {
      for (final (slot, ids) in [
        ('headlights', _lampAdds.keys),
        ('grille', ['chromeBar']),
        ('bumperF', ['overrider', 'wideMouth']),
      ]) {
        for (final id in ids) {
          final d = _car(b.id, {slot: id});
          expect(d.parts[slot], id, reason: '${b.id} $slot');
          expect(
            CarKit.fitProblem(CarKit.slot(slot)!.option(id)!, b),
            isNull,
            reason: '${b.id} $slot $id',
          );
        }
      }
    }
  });

  for (final b in carBodies) {
    test('${b.id}: the new lamps are in the .glb', () {
      for (final e in _lampAdds.entries) {
        final m = sharedCarModel(_car(b.id, {'headlights': e.key}));
        final json = glbJson(sharedCarGlbOf(m))!;
        final extras = json['extras'] as Map;
        expect(
          (extras['design'] as Map)['parts'],
          containsPair('headlights', e.key),
        );
        final nodes = (json['nodes'] as List).cast<Map>();
        for (final n in [
          ...e.value,
          'light.head.right',
          'light.head.left',
          'light.head.right.ind',
          'light.head.left.ind',
        ]) {
          final node = nodes.where((x) => x['name'] == n);
          expect(node, isNotEmpty, reason: '${b.id} ${e.key} $n');
          expect(node.first['mesh'], isNotNull, reason: '${b.id} ${e.key} $n');
        }
        // The lids: one part that opens, the lids its children; each
        // head lamp says it is behind it.
        final lids = nodes.where((x) => x['name'] == lampLidsId);
        final heads = [
          for (final l
              in ((extras['gameData'] as Map)['lights'] as List).cast<Map>())
            if (l['kind'] == 'head') l,
        ];
        expect(heads, isNotEmpty, reason: b.id);
        if (e.key == 'popUp') {
          expect(lids.length, 1, reason: b.id);
          final x = lids.first['extras'] as Map;
          expect(x['opens'], true);
          expect(
            (x['openAngle'] as num).abs(),
            anyOf(
              closeTo(lampBoxHoodOpen, 1e-3),
              closeTo(lampBoxNoseOpen, 1e-3),
            ),
          );
          // (Under it each side's own lid, and its box under that.)
          final kids = [
            for (final i in lids.first['children'] as List)
              for (final j in nodes[i as int]['children'] as List)
                nodes[j as int]['name'],
          ];
          expect(
            kids,
            containsAll(['lid.head.right', 'lid.head.left']),
            reason: b.id,
          );
          for (final l in heads) {
            expect(l['behind'], lampLidsId, reason: b.id);
          }
        } else {
          expect(lids, isEmpty, reason: '${b.id} ${e.key}');
          for (final l in heads) {
            expect(l.containsKey('behind'), isFalse, reason: b.id);
          }
        }
      }
    });

    test('${b.id}: the chrome bars and the new bumpers are in the .glb', () {
      for (final (slot, id, adds) in [
        ('grille', 'chromeBar', ['grille']),
        ('bumperF', 'overrider', ['bumper.front.nose']),
        ('bumperF', 'wideMouth', ['bumper.front.nose']),
      ]) {
        final plain = sharedCarModel(_car(b.id));
        final m = sharedCarModel(_car(b.id, {slot: id}));
        final json = glbJson(sharedCarGlbOf(m))!;
        expect(
          ((json['extras'] as Map)['design'] as Map)['parts'],
          containsPair(slot, id),
        );
        final nodes = (json['nodes'] as List).cast<Map>();
        for (final n in adds) {
          final node = nodes.where((x) => x['name'] == n);
          expect(node, isNotEmpty, reason: '${b.id} $id $n');
          expect(node.first['mesh'], isNotNull, reason: '${b.id} $id $n');
        }
        // (It is a part of its own: not the stock car again.)
        int tris(CarModel c) =>
            c.pieces.fold(0, (a, p) => a + p.mesh.indices.length ~/ 3);
        expect(tris(m), isNot(tris(plain)), reason: '${b.id} $id');
      }
    });

    test('${b.id}: the plate stands before every bumper, in the .glb too', () {
      final stock = _plateAndSkin(sharedCarModel(_car(b.id))).$1;
      for (final o in CarKit.slot('bumperF')!.options) {
        final d = _car(b.id, {'bumperF': o.id});
        if (d.parts['bumperF'] != o.id) continue;
        final m = sharedCarModel(d);
        final (plate, skin) = _plateAndSkin(m);
        expect(plate, greaterThan(skin + 0.001), reason: '${b.id} ${o.id}');
        // (Never further back than the stock car's.)
        expect(plate, greaterThan(stock - 1e-6), reason: '${b.id} ${o.id}');
        // The file: its plate where the model's is (the file's nose is +Z).
        final json = glbJson(sharedCarGlbOf(m))!;
        final nodes = (json['nodes'] as List).cast<Map>();
        final node = nodes.firstWhere((x) => x['name'] == 'plate.front');
        final mesh = (json['meshes'] as List)[node['mesh'] as int] as Map;
        final at =
            ((mesh['primitives'] as List).first as Map)['attributes'] as Map;
        final acc = (json['accessors'] as List)[at['POSITION'] as int] as Map;
        final t = (node['translation'] as List?)?.cast<num>() ?? [0, 0, 0];
        // (Its node may hang under others: only its own shape is read.)
        final depth =
            ((acc['max'] as List)[2] as num) - ((acc['min'] as List)[2] as num);
        expect(depth.abs(), lessThan(0.002), reason: '${b.id} ${o.id}');
        final z = ((acc['max'] as List)[2] as num) + t[2];
        expect(z, closeTo(plate, 0.002), reason: '${b.id} ${o.id}');
      }
    });
  }
}
