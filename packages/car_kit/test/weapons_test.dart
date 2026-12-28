// The weapons (parts/weapons.dart) on every body: every option stands on
// the car, points forward, clears it at rest and with everything open;
// every one is in the exported file with its joints, muzzles, rockets and
// damage, read back.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:car_kit/car_kit.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'export_designs.dart';

/// Every option of the three places, alone.
final _options = [
  for (final s in CarKit.weaponSlots)
    if (s.id != WeaponFinish.slot)
      for (final o in s.options)
        if (o.id != s.start) (s.id, o.id),
];

/// Designs that between them have every option and finish.
List<CarDesign> _mixes(String body) => [
  for (var i = 0; i < 5; i++)
    CarKit.repair(
      plainCar(body)
          .withPart(RoofWeapon.slot, RoofWeapon.values[1 + i].name)
          .withPart(BonnetWeapon.slot, BonnetWeapon.values[1 + i % 3].name)
          .withPart(SideWeapon.slot, SideWeapon.values[1 + i % 2].name)
          .withPart(WeaponFinish.slot, WeaponFinish.values[i % 4].name),
    ),
];

/// The highest surface of [pieces] at or under [y] over ([x], [z]).
double? _under(List<CarPiece> pieces, double x, double y, double z) {
  double? best;
  for (final p in pieces) {
    final q = p.mesh.positions, ix = p.mesh.indices, o = p.position;
    for (var t = 0; t + 2 < ix.length; t += 3) {
      double c(int k, int a) =>
          q[ix[t + k] * 3 + a] + (a == 0 ? o.x : (a == 1 ? o.y : o.z));
      final d =
          (c(1, 2) - c(2, 2)) * (c(0, 0) - c(2, 0)) +
          (c(2, 0) - c(1, 0)) * (c(0, 2) - c(2, 2));
      if (d.abs() < 1e-12) continue;
      final a =
          ((c(1, 2) - c(2, 2)) * (x - c(2, 0)) +
              (c(2, 0) - c(1, 0)) * (z - c(2, 2))) /
          d;
      final b =
          ((c(2, 2) - c(0, 2)) * (x - c(2, 0)) +
              (c(0, 0) - c(2, 0)) * (z - c(2, 2))) /
          d;
      if (a < 0 || b < 0 || a + b > 1) continue;
      final h = a * c(0, 1) + b * c(1, 1) + (1 - a - b) * c(2, 1);
      if (h <= y + 1e-4 && (best == null || h > best)) best = h;
    }
  }
  return best;
}

Iterable<Vector3> _points(CarPiece p) sync* {
  final q = p.mesh.positions;
  for (var i = 0; i < q.length; i += 3) {
    yield Vector3(q[i], q[i + 1], q[i + 2]) + p.position;
  }
}

/// How close [weapon] comes to [car]: from its lowest points straight
/// down, and for a side gun or a nose shelf from its plate straight in.
double _gap(CarModel m, MountedWeapon w) {
  final base = m.pieces.firstWhere((p) => p.name == '${w.id}.base');
  final car = [
    for (final p in m.pieces)
      if (!isWeapon(p.name) && !p.wheel) p,
  ];
  var least = double.infinity;
  final seen = <String>{};
  for (final p in _points(base)) {
    final key = [p.x, p.y, p.z].map((v) => (v * 200).round()).join(',');
    if (!seen.add(key)) continue;
    // (Down, then in: the same probe with the axes turned.)
    if (_under(car, p.x, p.y, p.z) case final h?) {
      least = math.min(least, p.y - h);
    }
    for (final c in car) {
      final q = c.mesh.positions, o = c.position;
      // (A near corner or a near face: the plates lie 3 mm off the skin.)
      final b = c.mesh.bounds;
      if (p.x < b[0] + o.x - 0.02 ||
          p.x > b[3] + o.x + 0.02 ||
          p.y < b[1] + o.y - 0.02 ||
          p.y > b[4] + o.y + 0.02 ||
          p.z < b[2] + o.z - 0.02 ||
          p.z > b[5] + o.z + 0.02) {
        continue;
      }
      final ix = c.mesh.indices;
      for (var t = 0; t + 2 < ix.length; t += 3) {
        Vector3 v(int k) =>
            Vector3(
              q[ix[t + k] * 3],
              q[ix[t + k] * 3 + 1],
              q[ix[t + k] * 3 + 2],
            ) +
            o;
        final a = v(0), e1 = v(1) - a, e2 = v(2) - a;
        final n = e1.cross(e2);
        if (n.length < 1e-9) continue;
        final u = n.normalized();
        final d = (p - a).dot(u);
        if (d.abs() > 0.02) continue;
        final f = p - u * d - a;
        final d00 = e1.dot(e1), d01 = e1.dot(e2), d11 = e2.dot(e2);
        final den = d00 * d11 - d01 * d01;
        final y = (d11 * f.dot(e1) - d01 * f.dot(e2)) / den;
        final z = (d00 * f.dot(e2) - d01 * f.dot(e1)) / den;
        if (y < 0 || z < 0 || y + z > 1) continue;
        least = math.min(least, d.abs());
      }
    }
  }
  return least;
}

Map<String, Object?> _json(Uint8List glb) {
  final d = ByteData.sublistView(glb);
  final n = d.getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(Uint8List.sublistView(glb, 20, 20 + n)))
      as Map<String, Object?>;
}

Vector3 _v(Object? o) {
  final l = (o! as List).cast<num>();
  return Vector3(l[0].toDouble(), l[1].toDouble(), l[2].toDouble());
}

void main() {
  test('a gun on a roof cut for windows: a face of no size left by the cut '
      'does not stop the file', () {
    for (final b in carBodies) {
      for (final v in CarKit.slot('roofWindows')!.options) {
        final m = buildCarModel(
          CarKit.repair(
            plainCar(b.id)
                .withPart('roofWindows', v.id)
                .withPart(SideWeapon.slot, 'doorGuns'),
          ),
        );
        for (final w in m.weapons) {
          final l = weaponLimits(m, w);
          expect(l.yaw.$1.isFinite && l.yaw.$2.isFinite, isTrue);
        }
        expect(m.weapons, isNotEmpty);
        if (b.id == 'keiTruck') expect(exportCarGlb(m), isNotEmpty);
      }
    }
  }, timeout: Timeout.none);

  test('a shuffle of everything leaves them off, one of theirs fits them', () {
    for (final b in carBodies) {
      for (var seed = 0; seed < 6; seed++) {
        final d = CarKit.shuffle(plainCar(b.id), null, seed);
        expect(WeaponSpec.of(d).isEmpty, isTrue, reason: '${b.id} $seed');
        expect(d.parts[WeaponFinish.slot] ?? 'gunmetal', 'gunmetal');
      }
      final got = {
        for (var seed = 0; seed < 12; seed++)
          CarKit.shuffle(plainCar(b.id), 'weapons', seed),
      };
      expect(got.any((d) => !WeaponSpec.of(d).isEmpty), isTrue);
      expect(got.every((d) => CarKit.validate(d).isEmpty), isTrue);
    }
  });

  for (final b in carBodies) {
    test('${b.id}: every option stands on it, aimed and clear', () {
      for (final (slot, id) in _options) {
        final d = plainCar(b.id).withPart(slot, id);
        final what = '${b.id} $id';
        expect(CarKit.validate(d), isEmpty, reason: what);
        final m = buildCarModel(d);
        expect(m.weapons, isNotEmpty, reason: what);
        for (final w in m.weapons) {
          final at = '$what ${w.id}';
          expect(w.kind, id, reason: at);
          expect(_gap(m, w), lessThan(0.006), reason: '$at floats');
          expect(weaponInto(m, w), isEmpty, reason: '$at runs into the car');
          expect(
            weaponInto(m, w, open: 1),
            isEmpty,
            reason: '$at runs into it with everything open',
          );
          expect(w.muzzles, isNotEmpty, reason: at);
          // (The gun's front: no part of it is ahead of its muzzles.)
          final tip = [
            for (final p in m.pieces)
              if (p.name.startsWith('${w.id}.') &&
                  p.mover != null &&
                  !p.name.endsWith('.mount') &&
                  !p.name.endsWith('.base'))
                for (final q in _points(p)) q.x,
          ].reduce(math.max);
          for (final z in w.muzzles) {
            expect(z.way.x, 1, reason: at);
            expect(z.size, greaterThan(0.005), reason: at);
            expect(z.at.x, greaterThan(w.pivots['pitch']!.x), reason: at);
            expect(z.at.x, greaterThan(tip - 0.1), reason: at);
          }
          final lim = weaponLimits(m, w);
          expect(lim.yaw.$1, lessThanOrEqualTo(0), reason: at);
          expect(lim.yaw.$2, greaterThanOrEqualTo(0), reason: at);
          expect(lim.yaw.$2 - lim.yaw.$1, greaterThan(0.17), reason: at);
          expect(lim.pitch.$2 - lim.pitch.$1, greaterThan(0.17), reason: at);
          if (slot == RoofWeapon.slot) {
            // (On the roof it turns right round.)
            expect(lim.yaw.$2 - lim.yaw.$1, greaterThan(6.28), reason: at);
          }
          expect(w.rockets.length, switch (id) {
            'rocketRack' => anyOf(6, 8),
            'missiles' => 4,
            _ => 0,
          }, reason: at);
          expect(
            w.pivots.containsKey('spin'),
            const {'minigun', 'twinMiniguns', 'wingGatlings'}.contains(id),
            reason: at,
          );
        }
      }
    }, timeout: Timeout.none);

    test('${b.id}: with the top off the roof\'s stand on a post', () {
      for (final v in RoofWeapon.values.skip(1)) {
        final m = buildCarModel(
          CarKit.repair(
            plainCar(b.id)
                .withPart(CarTop.slot, CarTop.open.name)
                .withPart(RoofWeapon.slot, v.name),
          ),
        );
        final w = m.weapons.single;
        expect(_gap(m, w), lessThan(0.006), reason: '${b.id} ${v.name}');
        expect(weaponInto(m, w), isEmpty, reason: '${b.id} ${v.name}');
      }
    }, timeout: Timeout.none);

    test('${b.id}: in the file, read back', () {
      final kitted = CarKit.repair(
        kittedCar(b.id)
            .withPart(RoofWeapon.slot, 'heavyGun')
            .withPart(BonnetWeapon.slot, 'minigun')
            .withPart(SideWeapon.slot, 'doorGuns'),
      );
      for (final d in [..._mixes(b.id), kitted]) {
        final m = buildCarModel(d);
        final json = _json(exportCarGlb(m));
        final nodes = (json['nodes']! as List).cast<Map<String, Object?>>();
        final byName = <String, int>{}, parent = <int, int>{};
        for (final (i, n) in nodes.indexed) {
          byName[n['name']! as String] = i;
          for (final c in (n['children'] as List? ?? const []).cast<int>()) {
            parent[c] = i;
          }
        }
        Vector3 world(String name) {
          var at = Vector3.zero();
          for (int? i = byName[name]; i != null; i = parent[i]) {
            if (nodes[i]['translation'] case final t?) at += _v(t);
          }
          return at;
        }

        String? under(String name) {
          final p = parent[byName[name]];
          return p == null ? null : nodes[p]['name'] as String?;
        }

        final extras = (json['extras']! as Map).cast<String, Object?>();
        final list = (extras['weapons']! as List).cast<Map>();
        expect(list.length, m.weapons.length);
        final damage = (extras['damage'] as Map)['parts'] as Map;
        final off = [for (final p in _breakOff(extras)) (p! as Map)['id']];
        for (final (i, w) in list.indexed) {
          final at = '${d.name} ${w['mount']} ${w['id']}';
          final joints = (w['nodes'] as Map).cast<String, String>();
          final on = w['ridesOn'] as String?;
          // The joints: yaw on what it stands on, pitch on yaw, spin on
          // pitch, each where the list says.
          for (final e in joints.entries) {
            expect(byName, contains(e.value), reason: at);
            expect(
              (nodes[byName[e.value]!]['extras']! as Map)['joint'],
              e.key,
              reason: at,
            );
            expect(
              (nodes[byName[e.value]!]['extras']! as Map)['opens'],
              isNull,
              reason: at,
            );
            expect(
              (world(e.value) - _v((w['pivots'] as Map)[e.key])).length,
              lessThan(0.001),
              reason: at,
            );
          }
          if (on != null) expect(under(joints['yaw']!), on, reason: at);
          expect(under(joints['pitch']!), joints['yaw'], reason: at);
          if (joints['spin'] case final s?) {
            expect(under(s), joints['pitch'], reason: at);
          }
          for (final z in (w['muzzles'] as List).cast<Map>()) {
            expect(_v(z['direction']).z, closeTo(1, 1e-6), reason: at);
            expect(
              (world(z['node'] as String) + _v(z['at']) - _v(z['onCar']))
                  .length,
              lessThan(0.001),
              reason: at,
            );
          }
          expect(
            (w['rockets'] as List).length,
            m.weapons[i].rockets.length,
            reason: at,
          );
          for (final k in (w['rockets'] as List).cast<Map>()) {
            final n = k['node'] as String;
            expect(under(n), joints['pitch'], reason: at);
            expect((world(n) - _v(k['onCar'])).length, lessThan(0.001));
          }
          // Its pieces, and every stage of each.
          final part = w['damagePart'] as String;
          final stages = (damage[part] as Map)['nodes'] as Map;
          for (final p in (w['pieces'] as List).cast<String>()) {
            expect(nodes[byName[p]!]['mesh'], isNotNull, reason: '$at $p');
            for (final s in DamageStage.values.skip(1)) {
              expect(stages[s.name], contains('$p.${s.name}'), reason: at);
              expect(byName, contains('$p.${s.name}'), reason: at);
              expect(under('$p.${s.name}'), under(p), reason: at);
            }
          }
          expect(off, contains(part), reason: at);
          // (A marker for each thing of the car it runs through.)
          expect(
            [for (final k in w['markers'] as List) (k as Map)['node']],
            weaponInto(m, m.weapons[i]),
            reason: at,
          );
          expect(w['finish'], WeaponFinish.of(d).name);
        }
        expect(
          [for (final i in json['images']! as List) (i as Map)['name']]
              .join(' '),
          contains('car_weapons_${WeaponFinish.of(d).name}'),
        );
      }
    }, timeout: Timeout.none);
  }
}

/// The parts that come off, wherever the file's extras keep them.
List<Object?> _breakOff(Object? extras) {
  if (extras is! Map) return const [];
  if (extras['breakOff'] case {'pieces': final List l}) return l;
  for (final v in extras.values) {
    final l = _breakOff(v);
    if (l.isNotEmpty) return l;
  }
  return const [];
}
