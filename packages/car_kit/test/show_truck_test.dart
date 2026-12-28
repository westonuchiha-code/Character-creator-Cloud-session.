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

  test('a car saved with a three-wheeler\'s nose loads as itself', () {
    for (final b in carBodies) {
      for (final nose in ['cowlTwin', 'cowlSingle']) {
        final old = CarDesign.fromJson({
          ..._car(b.id, {'artPanel': 'waves'}).toJson(),
          'parts': {
            ..._car(b.id, {'artPanel': 'waves'}).parts,
            'nose': nose,
          },
          'tyres': {'front.centre': 'flat', 'rear.left': 'flat'},
        });
        final d = CarKit.repair(old);
        expect(d.parts.containsKey('nose'), isFalse, reason: b.id);
        expect(d.parts['artPanel'], 'waves', reason: b.id);
        expect(d.tyres, {'rear.left': 'flat'}, reason: b.id);
        expect(CarKit.validate(d), isEmpty, reason: b.id);
        expect(
          buildCarModel(d).pieces.where((p) => p.wheel),
          hasLength(4),
          reason: b.id,
        );
      }
    }
  });

  test('a plain car carries none of it', () {
    for (final b in carBodies) {
      final m = buildCarModel(_car(b.id));
      expect(m.pieces.where((p) => p.wheel), hasLength(4));
      final extras = glbJson(exportCarGlb(m))!['extras'] as Map;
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
    final van = _car('keiVan', _show);
    final codes2 = {
      for (final x in theatreMarkers(van, CarKit.mountsOf(CarKit.bodyOf(van))))
        x['code'],
    };
    expect(codes2, contains('panelBehindSlidingDoor'));
  });
}
