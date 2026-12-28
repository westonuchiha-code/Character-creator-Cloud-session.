// The three-wheeler nose and the show truck's add-ons (painted panels,
// sign board, ivy, gears): on every body, what they build, and all of
// it read back from the exported .glb (the three wheels' nodes and
// their tyre data, the fork that steers with the front wheel, the
// closed front arches, no front plate, the add-ons' nodes, pictures
// and markers); a car without them is as it was.
import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart' show glbJson;
import 'package:flutter_test/flutter_test.dart';

CarDesign _car(String body, [Map<String, String> more = const {}]) =>
    CarKit.repair(CarDesign(parts: {'body': body, ...more}));

const _show = {'artPanel': 'waves', 'topper': 'crest', 'decor': 'both'};

Set<String> _names(Map json) => {
  for (final n in (json['nodes'] as List).cast<Map>()) n['name'] as String,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the slots are offered on every body', () {
    for (final b in carBodies) {
      for (final (slot, n) in const [
        ('nose', 3),
        ('artPanel', 6),
        ('topper', 3),
        ('decor', 4),
      ]) {
        final s = CarKit.slot(slot)!;
        expect(s.options.length, n);
        for (final o in s.options) {
          final d = _car(b.id, {slot: o.id});
          expect(d.parts[slot], o.id, reason: '${b.id} $slot ${o.id}');
          expect(CarKit.validate(d), isEmpty, reason: '${b.id} ${o.id}');
        }
      }
    }
  });

  test('a three-wheeler on every body, read back from the .glb', () {
    for (final b in carBodies) {
      for (final nose in ['cowlTwin', 'cowlSingle']) {
        final d = _car(b.id, {'nose': nose, 'bumperF': 'bullBar'});
        final m = buildCarModel(d);
        final wheels = [
          for (final p in m.pieces)
            if (p.wheel) p.name,
        ];
        expect(wheels, hasLength(3), reason: b.id);
        expect(wheels, contains('wheel.front.centre'));
        // On the centre line, upright, on the road, before the rear ones.
        final front = m.pieces.firstWhere(
          (p) => p.name == 'wheel.front.centre',
        );
        expect(front.position.z, 0);
        expect(front.kingpin, isNotNull);
        final rear = m.pieces.firstWhere((p) => p.name == 'wheel.rear.right');
        expect(front.position.x, greaterThan(rear.position.x + 1.5));
        final lo = front.mesh.bounds[1] + front.position.y;
        expect(lo.abs(), lessThan(0.002), reason: '${b.id} on the road');
        // As big as the rear ones, whole ahead of the cabin and the cut,
        // under the cowl.
        double ext(CarPiece p, int i) => p.mesh.bounds[i] + p.position[i % 3];
        expect(
          ext(front, 4) - ext(front, 1),
          closeTo(ext(rear, 4) - ext(rear, 1), 1e-4),
        );
        final cut = noseCut(m.mounts);
        final c = m.mounts.cabin;
        expect(cut, greaterThan(c.dashX), reason: b.id);
        expect(cut, greaterThan(c.pedalMax.x), reason: b.id);
        expect(ext(front, 0), greaterThan(cut + 0.05), reason: b.id);
        final cowl = m.pieces.firstWhere((p) => p.name == 'nose.cowl');
        expect(cowl.paint, isTrue);
        expect(ext(cowl, 3), greaterThan(ext(front, 3)), reason: '$b.id over');
        expect(ext(cowl, 4), greaterThan(ext(front, 4)), reason: '$b.id above');
        // Nothing of the body's own nose is left ahead of the cut, and
        // nothing opens there.
        for (final p in m.pieces) {
          if (p.wheel || p.unsprung || p.ground) continue;
          if (p.name.startsWith('nose.') ||
              p.name.startsWith('pod.') ||
              // (The washers' nozzles: on the cowl.)
              p.name.startsWith('washer.') ||
              p.name.startsWith('light.head.')) {
            continue;
          }
          if (p.mesh.vertexCount == 0) continue;
          expect(ext(p, 3), lessThan(cut + 0.01), reason: '${b.id} ${p.name}');
        }
        expect(m.movers.any((x) => x.id == 'bonnet'), isFalse, reason: b.id);
        expect(m.pieces.any((p) => p.name == 'bullbar'), isFalse);
        // Its own lamps light as head lamps and indicators.
        final lamps = {
          for (final p in m.pieces)
            if (p.name.startsWith('light.head.')) p.name,
        };
        expect(
          lamps,
          nose == 'cowlTwin'
              ? {
                  'light.head.right',
                  'light.head.left',
                  'light.head.right.ind',
                  'light.head.left.ind',
                }
              : {
                  'light.head.centre',
                  'light.head.right.ind',
                  'light.head.left.ind',
                },
          reason: b.id,
        );
        for (final p in m.pieces.where((p) => lamps.contains(p.name))) {
          expect(p.lamp, isNotNull, reason: p.name);
        }
        expect(m.pieces.any((p) => p.name == 'plate.front'), isFalse);
        expect(tyreWheelsOf(d), WheelLayout.three.wheels);
        expect(CarKit.wheelFit(d), isEmpty, reason: b.id);

        final json = glbJson(exportCarGlb(m))!;
        final names = _names(json);
        expect(
          names,
          containsAll([
            'wheel.front.centre',
            'wheel.rear.right',
            'wheel.rear.left',
            'fork.front.centre',
            'nose.cowl',
            'nose.cowl.strip',
            ...lamps,
          ]),
          reason: b.id,
        );
        expect(names.contains('wheel.front.right'), isFalse);
        expect(names.contains('plate.front'), isFalse);
        final extras = json['extras'] as Map;
        final layout = extras['wheelLayout'] as Map;
        expect(layout['id'], 'three');
        expect(layout['wheels'], WheelLayout.three.wheels);
        expect(layout['fork'], 'fork.front.centre');
        expect(layout['nose'], nose);
        expect(layout['cowl'], 'nose.cowl');
        expect(layout['bonnet'], isFalse);
        expect(names, containsAll((layout['blanks'] as List).cast<String>()));
        expect({
          for (final x in (layout['markers'] as List).cast<Map>()) x['code'],
        }, containsAll(['noBonnet', 'frontPartsGiveWay']));
        expect(names.contains('bonnet'), isFalse);
        expect(layout['markers'], isA<List>());
        final tyres = (extras['tyres'] as Map)['wheels'] as Map;
        expect(tyres.keys.toSet(), WheelLayout.three.wheels.toSet());
        final ft = tyres['front.centre'] as Map;
        expect(ft['steers'], isTrue);
        expect((ft['hub'] as List)[0], 0, reason: 'on the centre line');
        expect(ft['room'], threeWheelRoom);
        // The fork steers and sinks with the wheel: it carries its data.
        final fork = (json['nodes'] as List).cast<Map>().firstWhere(
          (n) => n['name'] == 'fork.front.centre',
        );
        expect((fork['extras'] as Map?)?['steer'], isNotNull, reason: b.id);
        expect((extras['design'] as Map)['parts']['nose'], nose);
      }
    }
  });

  test('flat tyres and damage on a three-wheeler', () {
    for (final b in carBodies) {
      var d = _car(b.id, {'nose': 'cowlTwin'});
      d = withAllTyres(d, TyreState.flat);
      expect(d.tyres.keys.toSet(), WheelLayout.three.wheels.toSet());
      expect(CarKit.validate(d), isEmpty, reason: b.id);
      final m = buildCarModel(damageAll(d, DamageStage.wrecked));
      expect(m.tyreLean.isNone, isFalse);
      final json = glbJson(exportCarGlb(m))!;
      expect(_names(json), contains('tyre.front.centre.flat'));
    }
  });

  test('a four-wheeler is as it was', () {
    for (final b in carBodies) {
      final m = buildCarModel(_car(b.id));
      expect(m.pieces.where((p) => p.wheel), hasLength(4));
      expect(m.wheelArches, m.mounts.arches);
      final extras = glbJson(exportCarGlb(m))!['extras'] as Map;
      expect(extras.containsKey('wheelLayout'), isFalse);
      expect(extras.containsKey('showParts'), isFalse);
      for (final p in m.pieces) {
        expect(
          p.name.startsWith('art.') ||
              p.name.startsWith('sign.') ||
              p.name.startsWith('decor.') ||
              p.name.startsWith('blank.') ||
              p.name.startsWith('nose.') ||
              p.name.startsWith('fork.'),
          isFalse,
        );
      }
    }
  });

  test('the add-ons on every body, read back from the .glb', () {
    for (final b in carBodies) {
      final d = _car(b.id, _show).copyWith(texts: {'sign': 'OPEN LATE'});
      expect(CarKit.validate(d), isEmpty, reason: b.id);
      final m = buildCarModel(d);
      final json = glbJson(exportCarGlb(m))!;
      final names = _names(json);
      for (final side in ['right', 'left']) {
        expect(
          names.any((n) => n == 'art.$side' || n.startsWith('art.$side.')),
          isTrue,
          reason: '${b.id}: a painted panel on the $side',
        );
      }
      expect(
        names,
        containsAll([
          'sign.board',
          'sign.scroll',
          'sign.crest',
          'decor.ivy',
          'decor.gear.0',
          'decor.gear.1',
          'decor.gear.2',
        ]),
        reason: b.id,
      );
      // The panels are a good size on every body.
      for (final side in ['right', 'left']) {
        var x0 = 9.0, x1 = -9.0, y0 = 9.0, y1 = -9.0;
        for (final p in m.pieces) {
          if (!p.name.startsWith('art.$side') || p.name.endsWith('.frame')) {
            continue;
          }
          final bb = p.mesh.bounds;
          x0 = x0 < bb[0] ? x0 : bb[0];
          x1 = x1 > bb[3] ? x1 : bb[3];
          y0 = y0 < bb[1] ? y0 : bb[1];
          y1 = y1 > bb[4] ? y1 : bb[4];
        }
        expect(x1 - x0, greaterThan(0.5), reason: '${b.id} $side long');
        expect(y1 - y0, greaterThan(0.25), reason: '${b.id} $side tall');
      }
      // Their pictures are in the file.
      final images = {
        for (final i in (json['images'] as List).cast<Map>()) i['name'],
      };
      expect(
        images,
        containsAll(['room:car_art_waves', 'room:car_ivy', 'room:ph_brass']),
        reason: b.id,
      );
      final show = (json['extras'] as Map)['showParts'] as Map;
      expect(show['artPanel'], 'waves');
      expect(show['topper'], 'crest');
      expect(show['decor'], 'both');
      expect(show['sign'], 'OPEN LATE');
      expect((show['nodes'] as List).toSet().difference(names), isEmpty);
      expect(show['markers'], isA<List>());
    }
  });

  test('a rear door carries its part of the panel', () {
    for (final b in carBodies) {
      final m = buildCarModel(_car(b.id, _show));
      final rear = {
        for (final d in m.mounts.of(MountKind.door).whereType<DoorMount>())
          if (d.tag == 'rear') d.id,
      };
      final moving = {
        for (final p in m.pieces)
          if (p.name.startsWith('art.') && p.mover != null) p.mover!,
      };
      expect(moving, rear, reason: b.id);
    }
  });

  test('on a shop box: on its wall and its hatch', () {
    final d = _car('keiTruck', {..._show, 'backFit': 'shopBox'});
    expect(d.parts['backFit'], 'shopBox');
    final m = buildCarModel(d);
    final hatch = [
      for (final p in m.pieces)
        if (p.name.startsWith('art.') && p.mover == shopHatchId) p,
    ];
    expect(hatch, isNotEmpty);
    final plan = ShopBoxPlan.of(m.mounts)!;
    final sign = m.pieces.firstWhere((p) => p.name == 'sign.board');
    expect(sign.mesh.bounds[1], greaterThan(plan.top), reason: 'on the box');
  });

  test('the sign\'s words are painted on its tile', () {
    final blank = buildCarModel(_car('keiTruck'));
    final a = buildCarModel(_car('keiTruck', {'topper': 'board'}));
    final b = buildCarModel(
      _car('keiTruck', {'topper': 'board'}).copyWith(texts: {'sign': 'RAMEN'}),
    );
    int diff(CarModel p, CarModel q) {
      var n = 0;
      for (var y = 0; y < signTile.h; y++) {
        for (var x = 0; x < signTile.w; x++) {
          final i =
              (signTile.y.toInt() + y) * p.cabinPageSize +
              signTile.x.toInt() +
              x;
          if (p.cabinPage![i] != q.cabinPage![i]) n++;
        }
      }
      return n;
    }

    expect(diff(blank, a), greaterThan(300));
    expect(diff(a, b), greaterThan(20));
  });

  test('what does not work well is marked, not refused', () {
    final d = _car('hotHatch', {
      'nose': 'cowlTwin',
      'bumperF': 'bullBar',
      'engineView': 'model',
    });
    expect(d.parts['nose'], 'cowlTwin');
    expect(d.parts['bumperF'], 'bullBar');
    final m = buildCarModel(d);
    final codes = {for (final x in threeWheelMarkers(d, m.mounts)) x['code']};
    expect(
      codes,
      containsAll(['noBonnet', 'frontPartsGiveWay', 'engineNotShown']),
    );
    expect(threeWheelMarkers(_car('hotHatch'), m.mounts), isEmpty);
    final van = _car('keiVan', _show);
    final codes2 = {
      for (final x in theatreMarkers(van, CarKit.mountsOf(CarKit.bodyOf(van))))
        x['code'],
    };
    expect(codes2, contains('panelBehindSlidingDoor'));
  });
}
