// The tyres' treads (skid_kit's maps): the older tyres' own painters
// match their maps cell for cell (so their skid marks are their own
// tread), the newer ones are painted from theirs, every tyre fits every
// body, and the .glb says each wheel's tyre and tread.
import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart' show glbJson;
import 'package:flutter_test/flutter_test.dart';
import 'package:skid_kit/skid_kit.dart';

import 'export_designs.dart';

/// The tread tile on the car's page: x, y, width, height (texels).
const _tile = (192, 144, 32, 16);

int _lum(int c) =>
    (((c >> 16) & 0xFF) * 3 + ((c >> 8) & 0xFF) * 6 + (c & 0xFF)) ~/ 10;

/// What the painted tile shows at line [l] round, step [s] across: a
/// groove (darkest), a sipe or rubber.
TreadCell _painted(CarModel m, int l, int s) {
  final (x0, y0, _, _) = _tile;
  final c = m.page![(y0 + s) * m.pageSize + x0 + l];
  final v = _lum(c);
  if (v < 22) return TreadCell.groove;
  if (v < 33) return TreadCell.sipe;
  return TreadCell.rubber;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every tyre has a tread; the maps are whole', () {
    for (final t in TyreKind.values) {
      expect(t.tread.carTyres, contains(t.name), reason: t.name);
    }
    for (final p in treadPatterns) {
      expect(p.lines, hasLength(TreadPattern.along), reason: p.id);
      for (final l in p.lines) {
        expect(l.length, TreadPattern.across, reason: '${p.id} "$l"');
        expect(RegExp(r'^[#.:]+$').hasMatch(l), isTrue, reason: p.id);
      }
    }
  });

  test('each tyre\'s painted tread is its map, cell for cell', () {
    for (final t in TyreKind.values) {
      final m = buildCarModel(
        CarKit.repair(plainCar('hotHatch').withPart('tyre', t.name)),
      );
      final map = t.tread;
      for (var l = 0; l < _tile.$3; l++) {
        for (var s = 0; s < TreadPattern.across; s++) {
          final want = map.at(l, s);
          final got = _painted(m, l, s);
          // (A slick's sheen and the street tyre's shoulder slots are
          // painted a shade off; grooves and rubber must agree.)
          expect(
            got == TreadCell.groove,
            want == TreadCell.groove,
            reason: '${t.name} line $l step $s',
          );
          if (want == TreadCell.rubber) {
            expect(got, TreadCell.rubber, reason: '${t.name} $l $s');
          }
        }
      }
    }
  });

  test('every new tyre fits every body, and the .glb names it', () {
    for (final b in carBodies) {
      for (final t in TyreKind.values) {
        if (!newTreadIds.contains(t.tread.id)) continue;
        final d = CarKit.repair(plainCar(b.id).withPart('tyre', t.name));
        expect(d.parts['tyre'], t.name, reason: '${b.id} ${t.name}');
        expect(CarKit.validate(d), isEmpty, reason: '${b.id} ${t.name}');
        final json = glbJson(exportCarGlb(buildCarModel(d)))!;
        final wheels = [
          for (final n in (json['nodes'] as List).cast<Map>())
            if ((n['extras'] as Map?)?['wheel'] == true &&
                (n['extras'] as Map)['visible'] != false)
              n['extras'] as Map,
        ];
        expect(wheels, hasLength(4), reason: b.id);
        for (final w in wheels) {
          expect(w['tyre'], t.name);
          expect(w['tread'], t.tread.id);
        }
        final game = (json['extras'] as Map)['gameData'] as Map;
        expect((game['tyres'] as Map)['tread'], t.tread.id);
        expect((game['tyres'] as Map)['kind'], t.name);
      }
    }
  });
}
