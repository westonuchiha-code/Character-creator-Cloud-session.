// Every body's .glb says where the wreck and racing effects sit on it
// (extras.racing.seats: the panel smoke rises off, each exhaust tip or
// why it has none, the road under the engine, each tyre's patch, the low
// edges that drag, the wreck's middle) and which pieces come off in a
// wreck (extras.racing.breakOff), read back from the file alone and
// checked against the file's own nodes as engine3d loads them.
import 'dart:math' as math;

import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart' show glbJson;
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vfx_kit/vfx_kit.dart' show racingRigs;

import 'export_designs.dart';
import 'support/car_cache.dart';

Vector3 _v(Object? l) {
  final n = (l as List).cast<num>();
  return Vector3(n[0].toDouble(), n[1].toDouble(), n[2].toDouble());
}

/// The bounds of the loaded nodes called one of [names] (with what is
/// under them).
(Vector3, Vector3)? _box(Node root, Set<String> names) {
  Vector3? lo, hi;
  void walk(Node n, Matrix4 parent, bool inside) {
    final world = parent * n.local;
    final take = inside || names.contains(n.name);
    final p = n.mesh?.positions;
    if (take && p != null) {
      for (var i = 0; i + 2 < p.length; i += 3) {
        final v = world.transformed3(Vector3(p[i], p[i + 1], p[i + 2]));
        lo ??= v.clone();
        hi ??= v.clone();
        lo!.setValues(
          math.min(lo!.x, v.x),
          math.min(lo!.y, v.y),
          math.min(lo!.z, v.z),
        );
        hi!.setValues(
          math.max(hi!.x, v.x),
          math.max(hi!.y, v.y),
          math.max(hi!.z, v.z),
        );
      }
    }
    for (final c in n.children) {
      walk(c, world, take);
    }
  }

  walk(root, Matrix4.identity(), false);
  return lo == null ? null : (lo!, hi!);
}

void _axes(Map s, String why) {
  final x = _v(s['x']), y = _v(s['y']), z = _v(s['z']);
  for (final a in [x, y, z]) {
    expect(a.length, closeTo(1, 3e-4), reason: why);
  }
  expect(x.dot(y).abs(), lessThan(3e-4), reason: why);
  expect(y.dot(z).abs(), lessThan(3e-4), reason: why);
  expect(x.dot(z).abs(), lessThan(3e-4), reason: why);
}

void _inside(Vector3 o, Vector3 lo, Vector3 hi, String why) {
  for (var a = 0; a < 3; a++) {
    expect(o[a], inInclusiveRange(lo[a] - 0.25, hi[a] + 0.25), reason: why);
  }
}

/// A seat on the road: at its foot, things thrown back.
void _road(Map s, String why) {
  _axes(s, why);
  expect(_v(s['origin']).y, 0, reason: why);
  expect(_v(s['y']), Vector3(0, 1, 0), reason: why);
  expect(_v(s['z']), Vector3(0, 0, -1), reason: why);
}

void main() {
  for (final body in carBodies) {
    _body(body.id);
  }
}

void _body(String id) {
  final designs = [
    for (final body in carBodies.where((b) => b.id == id)) ...[
      plainCar(body.id),
      kittedCar(body.id),
      for (final k in ['twin', 'sideExit', 'highExit'])
        plainCar(body.id)
            .withPart('exhaust', k)
            .copyWith(name: '${body.id} $k'),
    ],
  ];

  test('$id: its files hold their racing seats', () async {
    final seatsForRigs = {for (final r in racingRigs) r.seat};
    for (final d in designs) {
      final glb = sharedCarGlbOf(sharedCarModel(d));
      final json = glbJson(glb)!;
      final root = (await loadGltfModel(glb, name: d.name)).node;
      final extras = json['extras']! as Map;
      final b = extras['bounds'] as Map;
      final lo = _v(b['min']), hi = _v(b['max']);
      final why = d.name;
      final racing = extras['racing'] as Map;
      expect(racing['space'], isNotEmpty, reason: why);
      final seats = racing['seats'] as Map;

      // The panel: the bonnet, or a cab-over's grille.
      final panel = seats['panel'] as Map;
      _axes(panel, '$why panel');
      _inside(_v(panel['origin']), lo, hi, '$why panel');
      final engine = ((extras['fire'] as Map)['seats'] as Map)['engine'] as Map;
      if (engine['underRoof'] == true) {
        expect(panel['from'], 'grille', reason: why);
        expect(panel['vent'], isTrue, reason: why);
        expect(_v(panel['origin']).z, greaterThan(hi.z - 0.3), reason: why);
      } else {
        expect(panel['from'], 'fire.seats.engine', reason: why);
        expect(panel['origin'], engine['origin'], reason: why);
      }
      expect(panel['width'], greaterThan(0.3), reason: why);

      // The exhaust: each tip at the end of the file's `exhaust` node,
      // pointing out the way its kind leaves; an electric car none.
      final pipe = seats['pipe'] as Map;
      final kind =
          ((extras['gameData'] as Map)['engine'] as Map)['exhaust'] as String;
      final tips = (pipe['tips'] as List).cast<Map>();
      if (kind == 'none') {
        expect(pipe['none'], 'electric', reason: why);
        expect(tips, isEmpty, reason: why);
        expect(_box(root, {'exhaust'}), isNull, reason: why);
      } else {
        expect(pipe['kind'], kind, reason: why);
        expect(tips, hasLength(kind == 'twin' ? 2 : 1), reason: why);
        final (elo, ehi) = _box(root, {'exhaust'})!;
        for (final t in tips) {
          _axes(t, '$why tip');
          final o = _v(t['origin']), dir = _v(t['dir']);
          expect(dir, _v(t['z']), reason: why);
          for (var a = 0; a < 3; a++) {
            expect(
              o[a],
              inInclusiveRange(elo[a] - 1e-4, ehi[a] + 1e-4),
              reason: '$why tip',
            );
          }
          // (Its mouth is the node's far end the way it points.)
          final far = switch (kind) {
            'sideExit' => dir.x > 0 ? ehi.x : -elo.x,
            'highExit' => ehi.y,
            _ => -elo.z,
          };
          expect(o.dot(dir), closeTo(far, 0.04), reason: '$why tip end');
          expect(t['width'], inInclusiveRange(0.02, 0.15), reason: why);
          if (kind == 'sideExit') expect(dir.x.abs(), 1, reason: why);
          if (kind == 'highExit') expect(dir.y, 1, reason: why);
          if (!{'sideExit', 'highExit'}.contains(kind)) {
            expect(dir.z, -1, reason: why);
          }
        }
      }

      // Under the engine.
      final under = seats['under'] as Map;
      _axes(under, '$why under');
      expect(_v(under['origin']).y, 0, reason: why);
      _inside(_v(under['origin']), lo, hi, '$why under');

      // Each tyre's patch: under its hub, on the road.
      final wheels = ((extras['tyres'] as Map)['wheels'] as Map)
          .cast<String, Map>();
      final tyres = (seats['tyre'] as Map).cast<String, Map>();
      expect(tyres.keys.toSet(), wheels.keys.toSet(), reason: why);
      for (final e in tyres.entries) {
        final hub = _v(wheels[e.key]!['hub']);
        _road(e.value, '$why tyre ${e.key}');
        final o = _v(e.value['origin']);
        expect(o.x, hub.x, reason: why);
        expect(o.z, hub.z, reason: why);
        expect(_v(e.value['x']).x, hub.x < 0 ? -1 : 1, reason: why);
        expect(e.value['width'], inInclusiveRange(0.1, 0.35), reason: why);
        expect(e.value['radius'], greaterThan(0.2), reason: why);
      }

      // The low edges: front and back, both sills; skid plates when
      // fitted; each on the road under its edge, off the road by its
      // clearance.
      final scrape = (seats['scrape'] as Map).cast<String, Map>();
      for (final k in ['frontLip', 'rearValance', 'sill.right', 'sill.left']) {
        expect(scrape[k], isNotNull, reason: '$why $k');
      }
      final skid = d.parts['skidPlates'] == 'plates';
      expect(scrape.containsKey('skidPlate'), skid, reason: '$why skid');
      for (final e in scrape.entries) {
        final s = e.value;
        _road(s, '$why ${e.key}');
        _inside(_v(s['origin']), lo, hi, '$why ${e.key}');
        // (Half a metre at most, over what its ride height adds.)
        final ride = math.max(0.0, CarKit.wheelsOf(d).ride);
        expect(s['clearance'], inInclusiveRange(0.05, 0.5 + ride), reason: why);
        expect(s['width'], greaterThan(0.05), reason: why);
      }
      // (From the front bumper, not the car's end: a gun on a short nose
      // stands out over it.)
      final nose = _box(root, {'bumper.front', 'armour.whole.bumper.front'})!;
      expect(
        _v(scrape['frontLip']!['origin']).z,
        greaterThan(nose.$2.z - 0.4),
        reason: why,
      );
      // (The bumper's own low edge at the back, not the car's end: a Long
      // tail's deck stands out behind, higher up. An armoured bumper is
      // one piece with that deck: it drags where the same car's plain
      // bumper does.)
      final valance = scrape['rearValance']!;
      final rear = _box(root, {'bumper.rear', 'bumper.rear.tail'});
      if (rear != null) {
        expect(_v(valance['origin']).z, lessThan(rear.$1.z + 0.4), reason: why);
        expect(valance['clearance'], closeTo(rear.$1.y, 0.01), reason: why);
      } else {
        expect(d.parts['armourBumpers'], isNot('none'), reason: why);
        final plain =
            glbJson(
                  sharedCarGlbOf(
                    sharedCarModel(
                      d
                          .withPart('armourBumpers', 'none')
                          .copyWith(name: '${d.name} plain bumpers'),
                    ),
                  ),
                )!['extras']!
                as Map;
        final was =
            ((((plain['racing'] as Map)['seats'] as Map)['scrape']
                    as Map)['rearValance'])
                as Map;
        expect(
          (_v(valance['origin']) - _v(was['origin'])).length,
          lessThan(0.05),
          reason: why,
        );
        expect(
          valance['clearance'],
          closeTo((was['clearance'] as num).toDouble(), 0.02),
          reason: why,
        );
      }
      expect(_v(scrape['sill.right']!['origin']).x, lessThan(0), reason: why);
      expect(_v(scrape['sill.right']!['x']).x, -1, reason: why);
      expect(_v(scrape['sill.left']!['origin']).x, greaterThan(0));
      expect(scrape['sill.left']!['length'], greaterThan(0.8), reason: why);

      // The wreck's middle.
      final wreck = seats['wreck'] as Map;
      _axes(wreck, '$why wreck');
      expect(wreck['length'], closeTo(hi.z - lo.z, 1e-4), reason: why);
      expect(wreck['height'], closeTo(hi.y - lo.y, 1e-4), reason: why);

      // The rigs for every seat, by vfx_kit's names: a seat's prefix
      // picks out exactly the rigs laid out for it.
      final rigs = (racing['rigs'] as Map).cast<String, String>();
      expect(rigs.keys.toSet(), seatsForRigs, reason: why);
      for (final r in racingRigs) {
        for (final e in rigs.entries) {
          expect(
            r.name.startsWith(e.value),
            e.key == r.seat,
            reason: '$why ${r.name} ${e.key}',
          );
        }
      }
      expect(racing['rigFiles'], contains('.racingrig.json'));
    }
  }, timeout: const Timeout.factor(6));

  test('$id: its files say which pieces come off in a wreck', () async {
    for (final d in designs) {
      final glb = sharedCarGlbOf(sharedCarModel(d));
      final json = glbJson(glb)!;
      final root = (await loadGltfModel(glb, name: d.name)).node;
      final extras = json['extras']! as Map;
      final why = d.name;
      final b = extras['bounds'] as Map;
      final lo = _v(b['min']), hi = _v(b['max']);
      final names = {
        for (final n in (json['nodes'] as List).cast<Map>()) n['name'],
      };
      final parts = ((extras['damage'] as Map)['parts'] as Map)
          .cast<String, Map>();
      final off = (extras['racing'] as Map)['breakOff'] as Map;
      expect(off['how'], isNotEmpty);
      final pieces = (off['pieces'] as List).cast<Map>();
      final ids = [for (final p in pieces) p['id'] as String];
      expect(ids.toSet().length, ids.length, reason: why);
      // Bumpers, the bonnet, the boot, every door, every lamp and every
      // wheel, on every body.
      for (final id in [
        'bumper.front',
        'bumper.rear',
        'bonnet',
        'boot',
        'headlight.right',
        'headlight.left',
        'taillight.right',
        'taillight.left',
        for (final w in [
          'front.right',
          'front.left',
          'rear.right',
          'rear.left',
        ])
          'wheel.$w',
      ]) {
        expect(ids, contains(id), reason: '$why $id');
      }
      expect(ids.where((i) => i.startsWith('door.')), isNotEmpty);
      // An exhaust's broken-off pipes: the loose nodes of its part.
      if (parts['exhaust']?['loose'] case {'nodes': final List loose}) {
        final pipes = pieces.where((p) => p['looseOf'] == 'exhaust');
        expect(
          [for (final p in pipes) ...(p['nodes'] as List)],
          unorderedEquals(loose),
          reason: why,
        );
        for (final p in pipes) {
          expect(p['id'], startsWith('exhaust'), reason: why);
          expect(p['stage'], 'wrecked', reason: why);
          expect(p['debris'], 'metal', reason: why);
        }
      } else {
        expect(parts.containsKey('exhaust'), isFalse, reason: why);
      }
      // First to go first.
      final orders = [for (final p in pieces) p['order'] as int];
      expect(orders, [...orders]..sort(), reason: why);
      for (final p in pieces) {
        final id = p['id'] as String;
        final nodes = (p['nodes'] as List).cast<String>();
        expect(nodes, isNotEmpty, reason: '$why $id');
        for (final n in nodes) {
          expect(names, contains(n), reason: '$why $id $n');
        }
        if (p['part'] case final String part) {
          // (The part's own nodes at its wrecked stage.)
          final wrecked = ((parts[part]!['nodes'] as Map)['wrecked'] as List)
              .cast<String>();
          expect(wrecked, containsAll(nodes), reason: '$why $id');
          expect(p['stage'], 'wrecked', reason: why);
        }
        // (A gun with its mount weighs more than any panel.)
        expect(
          p['massKg'],
          id.startsWith('weapon.')
              ? inInclusiveRange(15, 80)
              : inInclusiveRange(0.5, 40),
          reason: '$why $id',
        );
        expect(['glass', 'plastic', 'metal'], contains(p['debris']));
        final out = _v(p['out']);
        expect(out.length, closeTo(1, 3e-4), reason: why);
        expect(out.y, greaterThan(0.3), reason: why);
        // Its middle: where its nodes are, as engine3d loads them.
        final (nlo, nhi) = _box(root, nodes.toSet())!;
        final c = _v(p['centre']);
        expect((c - (nlo + nhi) * 0.5).length, lessThan(1e-3), reason: id);
        for (var a = 0; a < 3; a++) {
          expect(c[a], inInclusiveRange(lo[a] - 0.3, hi[a] + 0.3));
        }
        _axes(p['impact'] as Map, '$why $id impact');
        expect(p['impact']['origin'], p['centre'], reason: why);
      }
    }
  }, timeout: const Timeout.factor(6));
}
