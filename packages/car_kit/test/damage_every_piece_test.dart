// Every piece on the outside of a car takes battle damage (owner,
// 2026-12-27: "as many pieces as possible have all the damage
// conditions"): on every body, with every option of every slot, each
// piece belongs to a part with the four stages; the parts the creator
// lists are the parts the car has; and on the plain and the fully fitted
// car every piece really changes, a little more at each stage.
import 'dart:math' as math;

import 'package:car_kit/car_kit.dart';
import 'package:car_kit/src/damage/damage.dart' show DamageSource;
import 'package:flutter_test/flutter_test.dart';

import 'export_designs.dart';

/// What takes none: the inside (it has its own condition), the wheels
/// (their tyres have their own states), the engine bay, the underside (and
/// a car's running gear, which shows when it is lifted high: its axles, arms,
/// springs and shafts, moved by the wheels they carry),
/// lights thrown on the road, and the load in the back.
bool _spared(CarPiece p) =>
    p.wheel ||
    p.cabin ||
    p.bay ||
    p.ground ||
    p.picture ||
    const {
      'bay',
      'cabin',
      'cowl',
      'dash',
      'dials',
      'headliner',
      'pedals',
      'under',
      'well',
      'chassis.spare',
    }.contains(p.name) ||
    p.name.startsWith('chassis.') ||
    p.name.startsWith('axle.') ||
    p.name.startsWith('lift.') ||
    p.name.startsWith('glow.') ||
    p.name.startsWith('back.');

/// How far [plan]'s stage moves the furthest corner of [p].
double _moved(CarPiece p, List<CarPiece> after) {
  final now = after.where((q) => (q.base ?? q.name) == p.name).toList();
  if (now.isEmpty) return double.infinity;
  final a = p.mesh.bounds;
  var most = 0.0;
  for (final q in now) {
    // (Its corners against the good piece's nearest ones.)
    final was = <(int, int, int)>{
      for (var i = 0; i < p.mesh.vertexCount; i++)
        (
          (p.mesh.positions[i * 3] * 1000).round(),
          (p.mesh.positions[i * 3 + 1] * 1000).round(),
          (p.mesh.positions[i * 3 + 2] * 1000).round(),
        ),
    };
    for (var i = 0; i < q.mesh.vertexCount; i++) {
      final k = (
        (q.mesh.positions[i * 3] * 1000).round(),
        (q.mesh.positions[i * 3 + 1] * 1000).round(),
        (q.mesh.positions[i * 3 + 2] * 1000).round(),
      );
      if (!was.contains(k)) most = math.max(most, 0.001);
    }
    final b = q.mesh.bounds;
    for (var k = 0; k < 6; k++) {
      most = math.max(most, (a[k] - b[k]).abs());
    }
  }
  return most;
}

void main() {
  for (final b in carBodies) {
    test('${b.id}: every option belongs to a part that takes damage', () {
      final bad = <String>{};
      void look(String why, CarDesign d) {
        final m = buildCarModel(d);
        final groups = damageGroups(m.undamaged, d.body);
        for (final p in m.undamaged) {
          if (!_spared(p) && damagePartOf(p, d.body) == null) {
            bad.add('${p.name}: no part ($why)');
          }
        }
        final listed = [for (final p in damagePartsFor(d)) p.id];
        if (listed.join(' ') != groups.keys.join(' ')) {
          final a = listed.toSet(), g = groups.keys.toSet();
          bad.add('$why: listed ${a.difference(g)}, has ${g.difference(a)}');
        }
      }

      final plain = plainCar(b.id);
      look('plain', plain);
      look('kitted', kittedCar(b.id));
      final seen = <String>{};
      for (final s in CarKit.slots) {
        if (s.id == 'body') continue;
        for (final o in s.options) {
          final d = CarKit.repair(
            plain.copyWith(parts: {...plain.parts, s.id: o.id}),
          );
          if (seen.add('${d.parts}')) look('${s.id} ${o.id}', d);
        }
      }
      expect(bad.toList(), isEmpty, reason: bad.join('\n'));
    }, timeout: Timeout.none);

    test('${b.id}: every piece changes', () {
      final bad = <String>{};
      for (final (why, d) in [
        ('plain', plainCar(b.id)),
        ('kitted', kittedCar(b.id)),
      ]) {
        final m = buildCarModel(d);
        final src = DamageSource(m.undamaged, d.body);
        for (final part in src.groups.keys) {
          final wrecked = src.stagePieces(part, DamageStage.wrecked.index);
          for (final p in src.groups[part]!) {
            if (p.mesh.vertexCount == 0) continue;
            // (Under a nose of armour only the lining of the lamps' openings
            // is left of the car's own: it stays as it is, out of sight.)
            if (p.name == 'panel.front' && BonnetArmour.of(d).whole) continue;
            if (_moved(p, wrecked) == 0) bad.add('$why $part ${p.name}');
          }
        }
      }
      expect(bad, isEmpty);
    }, timeout: Timeout.none);
  }
}
