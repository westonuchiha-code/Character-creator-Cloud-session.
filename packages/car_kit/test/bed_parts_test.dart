// The truck bed parts (side tool boxes, a bed rack, a hard cover, a
// gull-wing work box): each on every one of the nine bodies, on its bed
// or reworked for its boot or roof's back, in the exported .glb with its
// damage stages and (the work box) its sides that open.
import 'dart:math' as math;

import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart' show glbJson;
import 'package:engine3d/engine3d.dart' show Vector3;
import 'package:flutter_test/flutter_test.dart';

CarDesign _car(String body, [Map<String, String> more = const {}]) =>
    CarKit.repair(CarDesign(parts: {'body': body, ...more}));

const _options = ['toolBoxes', 'bedRack', 'hardCover', 'workBox'];

/// The box round [pieces] (car space): min x, y, z, max x, y, z.
List<double> _bounds(Iterable<CarPiece> pieces) {
  final b = [1e9, 1e9, 1e9, -1e9, -1e9, -1e9];
  for (final p in pieces) {
    final v = p.mesh.positions;
    for (var i = 0; i < v.length; i += 3) {
      for (var k = 0; k < 3; k++) {
        final c = v[i + k] + p.position[k];
        if (c < b[k]) b[k] = c;
        if (c > b[k + 3]) b[k + 3] = c;
      }
    }
  }
  return b;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('each fits every body, at its back, and says where', () {
    final places = <String, String>{};
    for (final b in carBodies) {
      final bare = buildCarModel(_car(b.id));
      final body = _bounds([
        for (final p in bare.pieces)
          if (!p.wheel && !p.extra) p,
      ]);
      final place = bedPlaceOf(bare.mounts);
      places[b.id] = place.name;
      for (final id in _options) {
        final why = '${b.id} $id';
        final d = _car(b.id, {'bedTop': id});
        expect(d.parts['bedTop'], id, reason: why);
        expect(CarKit.validate(d), isEmpty, reason: why);
        final m = buildCarModel(d);
        final own = [
          for (final p in m.pieces)
            if (isBedGear(p.name)) p,
        ];
        expect(own, isNotEmpty, reason: why);
        for (final p in own) {
          expect(p.mesh.triangleCount, greaterThan(0), reason: why);
          expect(damagePartOf(p, b.id), 'bedTop', reason: '$why ${p.name}');
        }
        final box = _bounds(own);
        // At the back half of the car, about its middle, within its
        // width (a little out over a bed's sides at most).
        final mid = (body[0] + body[3]) / 2;
        expect(box[3], lessThan(mid + 0.45), reason: '$why front');
        expect(box[0], greaterThan(body[0] - 0.02), reason: '$why back');
        expect((box[2] + box[5]).abs(), lessThan(0.02), reason: '$why middle');
        expect(box[5], lessThan(body[5] + 0.03), reason: '$why wide');
        // Standing on the car: up near its back's top, never far over
        // it; a rack and a work box on a bed as high as the cab.
        if (place == BedPlace.bed) {
          final rail =
              (m.mounts.find(MountKind.cargo)! as BoxMount).railHeight!;
          expect(box[1], greaterThan(rail - 0.01), reason: '$why low');
          if (id == 'bedRack' || id == 'workBox') {
            expect(box[4], greaterThan(body[4]), reason: '$why high');
          }
        } else {
          expect(box[4], lessThan(body[4] + 0.42), reason: '$why floats');
          expect(box[4], greaterThan(box[1] + 0.03), reason: '$why flat');
        }
        // The work box's sides open; nothing else does.
        final opens = {
          for (final v in m.movers)
            if (v.id.startsWith('bedTop.')) v.id,
        };
        expect(
          opens,
          id == 'workBox' ? {workBoxRight, workBoxLeft} : isEmpty,
          reason: why,
        );
      }
    }
    // The truck on its bed, the coupes on their decks, the rest on the
    // roof's back.
    expect(places, {
      'hotHatch': 'roof',
      'retroCoupe': 'deck',
      'roadster': 'deck',
      'gullwingCoupe': 'deck',
      'keiTruck': 'bed',
      'keiVan': 'roof',
      'kei4x4': 'roof',
      'microVan': 'roof',
      'tallWagon': 'roof',
    });
  });

  test('one at a time with what has its place, and says why', () {
    // A load in the bed: the cover and the work box take the whole bed.
    final loaded = _car('keiTruck', {'backFit': 'crates'});
    final slot = CarKit.slot('bedTop')!;
    String? why(String id, CarDesign d) =>
        CarKit.comboProblem(d, slot.option(id)!);
    expect(why('hardCover', loaded), contains('crates'));
    expect(why('workBox', loaded), contains('crates'));
    expect(why('toolBoxes', loaded), isNull);
    expect(why('bedRack', loaded), isNull);
    // ...and the other way round.
    final covered = _car('keiTruck', {'bedTop': 'hardCover'});
    final back = CarKit.slot('backFit')!;
    expect(
      CarKit.comboProblem(covered, back.option('crates')!),
      contains('hard bed cover'),
    );
    // A tarp lies over the bed's sides.
    expect(why('toolBoxes', _car('keiTruck', {'backFit': 'tarp'})), isNotNull);
    // On a van's roof: what has the roof's middle, and the other way.
    expect(why('workBox', _car('keiVan', {'roofLoad': 'kayak'})), isNotNull);
    final vanBox = _car('keiVan', {'bedTop': 'workBox'});
    expect(
      CarKit.comboProblem(vanBox, CarKit.slot('roofLoad')!.option('kayak')!),
      contains('work box'),
    );
    // On a coupe's deck: a wing stands there.
    expect(why('bedRack', _car('retroCoupe', {'wing': 'ducktail'})), isNotNull);
    // A repair takes off what does not go.
    final both = CarKit.repair(
      CarDesign(
        parts: {'body': 'keiTruck', 'backFit': 'crates', 'bedTop': 'workBox'},
      ),
    );
    expect(
      both.parts['bedTop'] == 'workBox' && both.parts['backFit'] == 'crates',
      isFalse,
    );
  });

  test('a car has the part "bedTop" only with a bed part on', () {
    expect(
      damagePartsFor(_car('keiTruck')).any((p) => p.id == 'bedTop'),
      isFalse,
    );
    final d = _car('keiTruck', {'bedTop': 'toolBoxes'});
    expect(damagePartsFor(d).any((p) => p.id == 'bedTop'), isTrue);
    expect(
      CarKit.repair(_car('keiTruck').copyWith(damage: {'bedTop': 'wrecked'}))
          .damage,
      isEmpty,
    );
  });

  test('in the .glb: its nodes, every damage stage, the sides that open', () {
    for (final b in carBodies) {
      for (final id in _options) {
        final why = '${b.id} $id';
        final d = _car(b.id, {'bedTop': id});
        final m = buildCarModel(d);
        final json = glbJson(exportCarGlb(m))!;
        // (A part that opens and its piece share a name: its hinge node
        // is the one that opens.)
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
        final bed = extras['bedParts'] as Map;
        expect(bed['id'], id, reason: why);
        expect(bed['place'], bedPlaceOf(m.mounts).name, reason: why);
        expect(bed['damagePart'], 'bedTop', reason: why);
        final part =
            ((extras['damage'] as Map)['parts'] as Map)['bedTop'] as Map;
        expect(bed['nodes'] as List, isNotEmpty, reason: why);
        for (final n in bed['nodes'] as List) {
          expect(nodes.keys, contains(n), reason: '$why $n');
          for (final s in DamageStage.values.skip(1)) {
            expect(
              (part['nodes'] as Map)[s.name],
              contains('$n.${s.name}'),
              reason: '$why $n ${s.name}',
            );
          }
        }
        if (id == 'workBox') {
          expect(bed['opens'], [workBoxRight, workBoxLeft], reason: why);
          for (final o in [workBoxRight, workBoxLeft]) {
            final e = nodes[o]?['extras'] as Map?;
            expect(e?['opens'], isTrue, reason: '$why $o');
            expect(e?['openAngle'], closeTo(workBoxOpen, 1e-3), reason: why);
          }
          // (A box on a lid that opens rides on it.)
          if (bed['ridesOn'] case final String lid) {
            expect(nodes.keys, contains(lid), reason: why);
          }
        } else {
          expect(bed.containsKey('opens'), isFalse, reason: why);
        }
        final images = [
          for (final i in (json['images'] as List? ?? const []))
            (i as Map)['name'],
        ];
        expect(images, contains('room:$bedGearTexture'), reason: why);
        // The design comes back from the file.
        final back = CarDesign.fromJson(extras['design']);
        expect(back.parts['bedTop'], id, reason: why);
      }
    }
  }, timeout: const Timeout(Duration(minutes: 20)));

  test('a lid with a bed part on it opens only as far as that clears the '
      'cabin', () {
    for (final b in carBodies) {
      final lines = ShellLines.of(b.id);
      if (lines == null) continue;
      final stock = {for (final v in buildCarModel(_car(b.id)).movers) v.id: v};
      for (final id in _options) {
        final why = '${b.id} $id';
        final m = buildCarModel(_car(b.id, {'bedTop': id}));
        final lift = Vector3(0, CarKit.wheelsOf(m.design).ride, 0);
        for (final v in m.movers) {
          final load = [
            for (final p in m.pieces)
              if (p.mover == v.id && isBedGear(p.name)) p,
          ];
          final was = stock[v.id];
          if (load.isEmpty || was == null) {
            // (Nothing on it: it opens as the stock car's.)
            if (was != null) expect(v.angle, was.angle, reason: why);
            continue;
          }
          // Open, what is on it stays behind the back glass.
          expect(v.angle.abs(), lessThanOrEqualTo(was.angle.abs() + 1e-9));
          expect(v.angle.abs(), greaterThan(0.3), reason: '$why ${v.id}');
          for (final p in load) {
            final vs = p.mesh.positions;
            for (var i = 0; i < vs.length; i += 3) {
              final q =
                  Vector3(vs[i], vs[i + 1], vs[i + 2]) + p.position - v.pivot;
              final c = math.cos(v.angle), s = math.sin(v.angle);
              final r =
                  v.pivot +
                  q * c +
                  v.axis.cross(q) * s +
                  v.axis * (v.axis.dot(q) * (1 - c)) -
                  lift;
              if (r.y < lines.rearFootY) continue;
              expect(
                r.x,
                lessThan(lines.backX(math.min(r.y, lines.roofEdgeY)) - 0.02),
                reason: '$why ${p.name}',
              );
            }
          }
          // In the file as it opens.
          final json = glbJson(exportCarGlb(m))!;
          final node = (json['nodes'] as List).cast<Map>().firstWhere(
            (n) => n['name'] == v.id && (n['extras'] as Map?)?['opens'] == true,
          );
          expect(
            (node['extras'] as Map)['openAngle'],
            closeTo(v.angle, 1e-3),
            reason: why,
          );
        }
      }
    }
    // (The Retro Coupe's work box on its short boot lid: the lid stops
    // short of the back glass.)
    final retro = {
      for (final v in buildCarModel(
        _car('retroCoupe', {'bedTop': 'workBox'}),
      ).movers)
        v.id: v.angle.abs(),
    };
    final open = {
      for (final v in buildCarModel(_car('retroCoupe')).movers)
        v.id: v.angle.abs(),
    };
    expect(retro['engineCover'], lessThan(open['engineCover']!));
  });

  test('damage dents it, stage by stage, its foot where it was', () {
    for (final b in carBodies) {
      for (final id in _options) {
        final why = '${b.id} $id';
        List<CarPiece> own(String stage) => [
          for (final p in buildCarModel(
            _car(b.id, {
              'bedTop': id,
            }).copyWith(damage: {if (stage != 'good') 'bedTop': stage}),
          ).pieces)
            if (isBedGear(p.name)) p,
        ];
        final good = own('good');
        final box = _bounds(good);
        // How high its surface is on average (each triangle by its
        // area, so a stage's finer cuts count for nothing): caved in, it
        // is lower.
        double mean(List<CarPiece> pieces) {
          var y = 0.0, area = 0.0;
          for (final p in pieces) {
            final v = p.mesh.positions, ix = p.mesh.indices;
            Vector3 at(int k) =>
                Vector3(v[k * 3], v[k * 3 + 1], v[k * 3 + 2]) + p.position;
            for (var t = 0; t + 2 < ix.length; t += 3) {
              final a = at(ix[t]), b = at(ix[t + 1]), c = at(ix[t + 2]);
              final w = (b - a).cross(c - a).length / 2;
              y += w * (a.y + b.y + c.y) / 3;
              area += w;
            }
          }
          return y / area;
        }

        expect(mean(own('wrecked')), lessThan(mean(good) - 0.004), reason: why);
        // Never up over where it was, at any stage.
        for (final s in ['beatUp', 'damaged', 'wrecked']) {
          expect(
            _bounds(own(s))[4],
            lessThanOrEqualTo(box[4] + 1e-6),
            reason: '$why $s',
          );
        }
      }
    }
  });
}
