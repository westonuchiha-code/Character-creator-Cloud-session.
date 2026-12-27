// The armour (parts/armour.dart) on all nine bodies: every option can be
// chosen and is built; its plates and guards stand just off what they
// cover, neither sunk in it nor floating; they are clear of the car with
// the doors open; and the .glb has them, on the right hinges, with their
// damage stages, their picture and `extras.armour`.
import 'dart:math' as math;

import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart' show glbJson;
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'export_designs.dart';

typedef _Tri = (Vector3, Vector3, Vector3);

List<_Tri> _tris(Iterable<CarPiece> pieces) => [
  for (final p in pieces)
    for (var i = 0; i + 2 < p.mesh.indices.length; i += 3)
      (
        _at(p, p.mesh.indices[i]),
        _at(p, p.mesh.indices[i + 1]),
        _at(p, p.mesh.indices[i + 2]),
      ),
];

Vector3 _at(CarPiece p, int i) =>
    Vector3(
      p.mesh.positions[i * 3],
      p.mesh.positions[i * 3 + 1],
      p.mesh.positions[i * 3 + 2],
    ) +
    p.position;

Iterable<Vector3> _points(CarPiece p) =>
    Iterable.generate(p.mesh.vertexCount, (i) => _at(p, i));

/// How far along [d] from [from] each of [tris] is hit (either way).
Iterable<double> _hits(Vector3 from, Vector3 d, List<_Tri> tris) sync* {
  for (final (a, b, c) in tris) {
    final e = b - a, f = c - a, h = d.cross(f);
    final det = e.dot(h);
    if (det.abs() < 1e-10) continue;
    final s = from - a, u = s.dot(h) / det;
    if (u < -1e-6 || u > 1 + 1e-6) continue;
    final q = s.cross(e), v = d.dot(q) / det;
    if (v < -1e-6 || u + v > 1 + 1e-6) continue;
    yield f.dot(q) / det;
  }
}

/// How far out along [out] each point of [p] stands from the nearest face
/// of [host] behind or before it (points beside the host left out).
List<double> _gaps(CarPiece p, List<_Tri> host, Vector3 out) => [
  for (final v in _points(p))
    if (_hits(v, out * -1.0, host).toList() case final h when h.isNotEmpty)
      h.reduce((a, b) => a.abs() < b.abs() ? a : b),
];

/// Which way the pane or panel [p] looks: its faces' mean, turned out.
Vector3 _outOf(CarPiece p, Vector3 way) {
  var n = Vector3.zero();
  for (final (a, b, c) in _tris([p])) {
    final x = (b - a).cross(c - a);
    n += x.dot(way) < 0 ? -x : x;
  }
  return n.normalized();
}

CarDesign _with(CarDesign d, Map<String, String> parts) =>
    d.copyWith(parts: {...d.parts, ...parts});

final _slots = [
  for (final s in CarKit.slots)
    if (s.area == 'armour') s,
];

const _all = {
  'armourDoors': 'spiked',
  'armourBonnet': 'slotted',
  'armourScreen': 'mesh',
  'armourSides': 'slats',
  'armourRear': 'bars',
  'armourRam': 'cage',
  'armourTyres': 'both',
  'armourFinish': 'rust',
};

/// What the armour [name] lies on, and the way it stands out from it.
(List<CarPiece>, Vector3) _host(String name, List<CarPiece> all) {
  List<CarPiece> of(bool Function(String n) f) => [
    for (final p in all)
      if (f(p.name)) p,
  ];
  if (name == 'armour.bonnet') {
    final b = of((n) => n == 'bonnet');
    return b.isNotEmpty
        ? (b, _outOf(b.first, Vector3(0, 1, 0)))
        : (of((n) => n == 'panel.front'), Vector3(1, 0, 0));
  }
  if (name.startsWith('armour.door.')) {
    final d = of((n) => n == name.substring('armour.'.length));
    return (d, Vector3(0, 0, name.endsWith('left') ? -1 : 1));
  }
  final (glass, way) = switch (name) {
    'armour.windscreen' => (
      of((n) => n == 'glass.windscreen'),
      Vector3(1, 0.2, 0),
    ),
    _ when name.startsWith('armour.rear') => (
      of((n) => n == 'glass.hatch' || n == 'glass.back'),
      Vector3(-1, 0.2, 0),
    ),
    _ when name.startsWith('armour.window.') => (
      of((n) => n == 'glass.${name.substring('armour.window.'.length)}'),
      Vector3(0, 0, name.endsWith('left') ? -1 : 1),
    ),
    _ => (
      of((n) => n.startsWith('glass.quarter.${name.split('.').last}')),
      Vector3(0, 0, name.endsWith('left') ? -1 : 1),
    ),
  };
  return (glass, _outOf(glass.first, way));
}

void main() {
  for (final b in carBodies) {
    test('${b.id}: every option is built and sits on the car', () {
      final plain = plainCar(b.id);
      final parts = {for (final p in damagePartsFor(plain)) p.id};
      final bad = <String>[];
      for (final s in _slots) {
        for (final o in s.options.skip(1)) {
          // (The finish needs something to be on.)
          final d = _with(plain, {
            if (s.id == ArmourFinish.slot) 'armourDoors': 'bolted',
            s.id: o.id,
          });
          final why = '${b.id} ${s.id} ${o.id}';
          expect(CarKit.validate(d), isEmpty, reason: why);
          expect(CarKit.repair(d).parts[s.id], o.id, reason: why);
          final m = buildCarModel(d);
          final armour = [
            for (final p in m.pieces)
              if (isArmour(p.name)) p,
          ];
          final names = {for (final p in armour) p.name};
          final want = switch (s.id) {
            'armourDoors' || ArmourFinish.slot => {
              for (final x in parts)
                if (x.startsWith('door.')) 'armour.$x',
            },
            'armourBonnet' => {'armour.bonnet'},
            'armourScreen' => {'armour.windscreen'},
            'armourSides' => {
              for (final x in parts)
                if (x.startsWith('window.door.'))
                  'armour.$x'
                else if (x.startsWith('window.quarter.'))
                  'armour.side.${x.split('.').last}',
            },
            'armourRear' => {if (parts.contains('window.rear')) 'armour.rear'},
            'armourRam' => {'armour.ram'},
            _ => <String>{},
          };
          expect(names, want, reason: why);
          for (final p in armour) {
            expect(p.room, startsWith('tex:car_armour_'), reason: why);
            if (p.name == 'armour.ram') continue;
            final (host, out) = _host(p.name, m.pieces);
            final g = _gaps(p, _tris(host), out);
            if (g.length < p.mesh.vertexCount * 0.6) {
              bad.add(
                '$why ${p.name}: ${g.length} of '
                '${p.mesh.vertexCount} points over it',
              );
              continue;
            }
            final lo = g.reduce(math.min);
            final near = g.where((x) => x < 0.04).length / g.length;
            final hi = g.reduce(math.max);
            // (A plate's edges turn down to the skin.)
            if (lo < -0.004 || near < 0.2 || hi > 0.2) {
              bad.add(
                '$why ${p.name}: ${lo.toStringAsFixed(4)} to '
                '${hi.toStringAsFixed(4)}, near ${near.toStringAsFixed(2)}',
              );
            }
          }
        }
      }
      expect(bad, isEmpty, reason: bad.join('\n'));
    }, timeout: Timeout.none);

    test('${b.id}: the ram leaves lamps and plate in sight, off the road', () {
      for (final o in RamArmour.values.skip(1)) {
        final why = '${b.id} ${o.name}';
        final m = buildCarModel(_with(plainCar(b.id), {'armourRam': o.name}));
        final ram = m.pieces.singleWhere((p) => p.name == 'armour.ram');
        final road = m.pieces
            .where((p) => p.wheel)
            .map((p) => p.mesh.bounds[1] + p.position.y)
            .reduce(math.min);
        final low = ram.mesh.bounds[1] + ram.position.y;
        expect(low, greaterThan(road + 0.02), reason: why);
        // Joined to the car: something of it reaches back to the nose.
        final nose = m.pieces
            .where((p) => p.name.startsWith('bumper.front'))
            .map((p) => p.mesh.bounds[3] + p.position.x)
            .reduce(math.max);
        expect(
          ram.mesh.bounds[0] + ram.position.x,
          lessThan(nose + 0.01),
          reason: why,
        );
        // The number plate: one, before the ram's own face.
        final plates = m.pieces.where((p) => p.name == 'plate.front').toList();
        expect(plates, hasLength(1), reason: why);
        final tris = _tris([ram]);
        final pb = plates.single.mesh.bounds, po = plates.single.position;
        var shown = 0;
        for (var i = 0; i < 9; i++) {
          final v = Vector3(
            pb[3] + po.x + 0.002,
            pb[1] + (pb[4] - pb[1]) * (0.2 + 0.3 * (i ~/ 3)) + po.y,
            pb[2] + (pb[5] - pb[2]) * (0.2 + 0.3 * (i % 3)) + po.z,
          );
          if (!_hits(v, Vector3(1, 0, 0), tris).any((h) => h > 0)) shown++;
        }
        expect(shown, greaterThanOrEqualTo(8), reason: '$why plate');
        // Most of each head lamp is not behind it.
        for (final l in m.pieces) {
          if (l.lamp?.kind != LampKind.head) continue;
          final lb = l.mesh.bounds, lo = l.position;
          final pts = [
            for (var i = 0; i < 100; i++)
              Vector3(
                lb[3] + lo.x,
                lb[1] + (lb[4] - lb[1]) * (0.05 + 0.1 * (i ~/ 10)) + lo.y,
                lb[2] + (lb[5] - lb[2]) * (0.05 + 0.1 * (i % 10)) + lo.z,
              ),
          ];
          final hid = pts.where(
            (v) => _hits(v, Vector3(1, 0, 0), tris).any((h) => h > 0),
          );
          expect(
            hid.length,
            lessThan(pts.length * 0.35),
            reason: '$why ${l.name}',
          );
        }
      }
    });

    test('${b.id}: clear of the car with the doors open', () {
      final bad = <String>[];
      for (final doors in ['bolted', 'scrap', 'spiked']) {
        for (final glass in ['slats', 'slit']) {
          final m = buildCarModel(
            _with(plainCar(b.id), {
              ..._all,
              'armourDoors': doors,
              'armourSides': glass,
            }),
          );
          for (final mv in m.movers) {
            if (!mv.id.startsWith('door.') || mv.on != null) continue;
            final side = mv.id.endsWith('left') ? -1.0 : 1.0;
            // The body's side: what does not open, the armour on it too.
            final body = _tris([
              for (final p in m.pieces)
                if (p.mover == null &&
                    !p.wheel &&
                    !p.cabin &&
                    !p.ground &&
                    !p.bay &&
                    !p.engine &&
                    !p.picture)
                  p,
            ]);
            for (final t in const [0.25, 0.5, 0.75, 1.0]) {
              // (vector_math's `rotated` turns the other way round from a
              // node's rotation.)
              final q = Quaternion.axisAngle(mv.axis, -mv.angle * t);
              for (final p in m.pieces) {
                if (p.mover != mv.id || !isArmour(p.name)) continue;
                final (host, out) = _host(p.name, m.pieces);
                final skin = _tris(host);
                Vector3 open(Vector3 v) => switch (mv.slide) {
                  final s? => v + s * t,
                  null => q.rotated(v - mv.pivot) + mv.pivot,
                };
                // How far in the body it is: its side is further out than the
                // point, and not by much (else it is the far side, or a door
                // that lifts over the roof).
                double deep(Vector3 w) => _hits(
                  w,
                  Vector3(0, 0, side),
                  body,
                ).where((h) => h > 0.004 && h < 0.12).fold(0, math.max);
                for (final v in _points(p)) {
                  final w = open(v), d = deep(w);
                  if (d == 0) continue;
                  // (Where the door's own skin or glass goes in under the
                  // pillar as it opens, what lies on it goes too.)
                  final under = _hits(v, out * -1.0, skin).toList();
                  var own = 0.0;
                  if (under.isNotEmpty) {
                    final g = under.reduce((a, b) => a.abs() < b.abs() ? a : b);
                    own = deep(open(v - out * g));
                  }
                  if (d < own + 0.01) continue;
                  bad.add(
                    '${b.id} $doors $glass ${mv.id} open $t: ${p.name} '
                    '${(d * 1000).round()} mm in at $v (its door '
                    '${(own * 1000).round()})',
                  );
                }
              }
            }
          }
        }
      }
      expect(bad, isEmpty, reason: bad.take(12).join('\n'));
    }, timeout: Timeout.none);

    test('${b.id}: the file has it all', () {
      for (final (kind, d) in [
        ('plain', _with(plainCar(b.id), _all)),
        ('kitted', kittedCar(b.id)),
      ]) {
        final why = '${b.id} $kind';
        final m = buildCarModel(d);
        final json = glbJson(exportCarGlb(m))!;
        final extras = json['extras'] as Map;
        final nodes = (json['nodes'] as List).cast<Map>();
        final byName = <String, List<int>>{};
        final parent = <int, int>{};
        for (final (i, n) in nodes.indexed) {
          (byName[n['name'] as String] ??= []).add(i);
          for (final c in (n['children'] as List?) ?? const []) {
            parent[c as int] = i;
          }
        }
        final armour = extras['armour'] as Map;
        final damage = (extras['damage'] as Map)['parts'] as Map;
        expect(armour['finish'], d.parts['armourFinish'], reason: why);
        final pieces = (armour['pieces'] as List).cast<Map>();
        // Every armour piece of the model is listed, once.
        final listed = [
          for (final p in pieces) ...(p['nodes'] as List).cast<String>(),
        ];
        expect(listed.toSet().length, listed.length, reason: why);
        expect(
          listed.toSet(),
          containsAll([
            for (final p in m.pieces)
              if (isArmour(p.name)) p.name,
          ]),
          reason: why,
        );
        for (final p in pieces) {
          final id = p['id'] as String, says = '$why $id';
          final slot = CarKit.slot(p['slot'] as String)!;
          final option = slot.options.singleWhere((o) => o.id == p['option']);
          expect(p['label'], option.label, reason: says);
          expect(d.parts[slot.id], option.id, reason: says);
          expect(p['nodes'] as List, isNotEmpty, reason: says);
          for (final n in p['nodes'] as List) {
            final at = byName[n];
            expect(at, isNotNull, reason: '$says: no node $n');
            expect(
              at!.any((i) => nodes[i]['mesh'] != null),
              isTrue,
              reason: '$says: $n has no mesh',
            );
            // On its hinge.
            if (id.startsWith('armour.wheel.')) continue;
            final on = parent[at.single];
            final hinge = on != null && nodes[on]['extras'] is Map
                ? (nodes[on]['extras'] as Map)['opens'] == true
                      ? nodes[on]['name']
                      : null
                : null;
            if ('$n' == id) {
              expect(hinge, p['opensWith'], reason: '$says: hinge of $n');
            }
          }
          if (id.startsWith('armour.wheel.')) {
            expect(p['wheel'], id.substring('armour.wheel.'.length));
            continue;
          }
          expect(p['covers'] as List, isNotEmpty, reason: says);
          for (final c in p['covers'] as List) {
            expect(damage.keys, contains(c), reason: says);
          }
          if (id.startsWith('armour.door.')) {
            expect(p['opensWith'], id.substring('armour.'.length));
            expect(p['covers'], [p['opensWith']], reason: says);
          }
          if (id.startsWith('armour.window.')) {
            expect('window.${p['opensWith']}', (p['covers'] as List).single);
          }
          // Its damage: a node at every stage of its part.
          final part = damage[p['damagePart']] as Map;
          for (final MapEntry(:key, :value) in (part['nodes'] as Map).entries) {
            for (final n in p['nodes'] as List) {
              expect(
                value as List,
                contains(key == 'good' ? n : '$n.$key'),
                reason: '$says at $key',
              );
            }
          }
        }
        final images = [
          for (final i in json['images'] as List) (i as Map)['name'],
        ];
        expect(
          images.where((i) => '$i'.startsWith('room:car_armour_')),
          hasLength(1),
          reason: why,
        );
      }
    }, timeout: Timeout.none);

    test('${b.id}: studs and spikes at every tyre state', () {
      final plain = plainCar(b.id);
      int count(String armour, String state) {
        final m = buildCarModel(
          _with(plain, {
            'armourTyres': armour,
          }).copyWith(tyres: {for (final w in tyreWheels) w: state}),
        );
        return m.pieces
            // (A flat tyre's carcass does not turn with its rim.)
            .where((p) => p.wheel || p.name.startsWith('tyre.'))
            .fold(0, (n, p) => n + p.mesh.triangleCount);
      }

      for (final s in TyreState.values) {
        final bare = count('none', s.name);
        final why = '${b.id} ${s.name}';
        final studs = count('studs', s.name), spikes = count('spikes', s.name);
        expect(spikes, greaterThan(bare), reason: why);
        // (A bare rim has no tyre to stud.)
        expect(
          studs,
          s == TyreState.rim ? bare : greaterThan(bare),
          reason: why,
        );
        expect(count('both', s.name), studs + spikes - bare, reason: why);
      }
      // The wheel's own size in the file is the bare wheel's.
      List<Object?> sizes(String armour) {
        final json = glbJson(
          exportCarGlb(buildCarModel(_with(plain, {'armourTyres': armour}))),
        )!;
        return [
          for (final n in (json['nodes'] as List).cast<Map>())
            if (n['extras'] case {'radius': final r, 'width': final w}) ...[
              r,
              w,
            ],
        ];
      }

      expect(sizes('both'), sizes('none'), reason: b.id);
    }, timeout: Timeout.none);
  }

  test('a car starts without armour, a shuffle of everything leaves it', () {
    for (final b in carBodies) {
      final plain = plainCar(b.id);
      expect(ArmourSpec.of(plain).isEmpty, isTrue);
      expect(
        (glbJson(exportCarGlb(buildCarModel(plain)))!['extras'] as Map)
            .containsKey('armour'),
        isFalse,
      );
      for (var seed = 0; seed < 12; seed++) {
        expect(
          ArmourSpec.of(CarKit.shuffle(plain, null, seed)).isEmpty,
          isTrue,
        );
      }
      final some = {
        for (var seed = 0; seed < 12; seed++)
          '${CarKit.shuffle(plain, 'armour', seed).parts}',
      };
      expect(some.length, greaterThan(4));
    }
  });
}
