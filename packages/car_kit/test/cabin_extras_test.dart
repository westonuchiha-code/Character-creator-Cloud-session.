// The dash ornaments (the 'ornament' slot: a helmet, a nodding dog, a
// hanging charm) and the curtains (the 'curtains' slot, the 'curtain'
// colour) on every body: every body takes them, they stay inside the
// cabin (on the dash under the glass, under the roof, inside the
// walls), their tiles are painted only on a car that has them, and
// they, their colour and where they hang are read back from the
// exported .glb.
import 'dart:typed_data';

import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart' show glbJson;
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

CarDesign _car(String body, Map<String, String> parts, {int? curtain}) =>
    CarKit.repair(
      CarDesign(parts: {'body': body, ...parts}, colors: {'curtain': ?curtain}),
    );

Iterable<Vector3> _points(CarPiece p) sync* {
  final v = p.mesh.positions;
  for (var i = 0; i < v.length; i += 3) {
    yield Vector3(v[i], v[i + 1], v[i + 2]) + p.position;
  }
}

/// The 16 x 16 tile at [x0], [y0] of [m]'s cabin page.
Uint32List _tile(CarModel m, int x0, int y0, [int size = 16]) =>
    Uint32List.fromList([
      for (var y = y0; y < y0 + size; y++)
        for (var x = x0; x < x0 + size; x++) m.cabinPage![y * 256 + x],
    ]);

int _near(Uint32List t, int c) => t.where((q) {
  int d(int s) => ((q >> s & 255) - (c >> s & 255)).abs();
  return d(16) + d(8) + d(0) < 90;
}).length;

/// Where each body's curtains hang.
const _place = {
  'hotHatch': 'sides',
  'keiTruck': 'back',
  'keiVan': 'sides',
  'tallWagon': 'sides',
  'roadster': 'back',
  'gullwingCoupe': 'back',
  'microVan': 'back',
  'retroCoupe': 'sides',
  'kei4x4': 'sides',
};

void main() {
  test('the slots, their options and the colour are in the registry', () {
    expect(
      [for (final o in CarKit.slot('ornament')!.options) o.id],
      [for (final v in DashOrnament.values) v.name],
    );
    expect(
      [for (final o in CarKit.slot('curtains')!.options) o.id],
      [for (final v in Curtains.values) v.name],
    );
    expect([for (final c in CarKit.channels) c.id], contains('curtain'));
  });

  for (final b in carBodies) {
    final c = CarKit.mountsOf(b).cabin;

    test('${b.id}: takes every ornament and curtain', () {
      for (final slot in ['ornament', 'curtains']) {
        for (final o in CarKit.slot(slot)!.options) {
          expect(CarKit.fitProblem(o, b), isNull, reason: '${b.id} ${o.id}');
          final d = _car(b.id, {slot: o.id});
          expect(d.parts[slot], o.id, reason: '${b.id} ${o.id}');
        }
      }
    });

    test('${b.id}: a bare car has neither, and none of their tiles', () {
      final m = buildCarModel(_car(b.id, {}));
      expect(
        m.pieces.where(
          (p) =>
              p.name.startsWith('curtain') ||
              p.name.startsWith('dash.ornament'),
        ),
        isEmpty,
      );
      expect(_tile(m, 80, 48).toSet(), hasLength(1));
      expect(_tile(m, 96, 48).toSet(), hasLength(1));
      final g = m.gameData['upholstery'] as Map;
      expect(g['ornament'], 'none');
      expect((g['curtains'] as Map)['style'], 'none');
      expect((g['curtains'] as Map)['place'], isNull);
    });

    test('${b.id}: each ornament is on the dash (the charm under the '
        'mirror), inside the cabin, and in the .glb', () {
      for (final o in DashOrnament.values.skip(1)) {
        final why = '${b.id} ${o.name}';
        final m = buildCarModel(_car(b.id, {'ornament': o.name}));
        final ps = m.pieces
            .where((p) => p.name.startsWith('dash.ornament'))
            .toList();
        expect(ps, isNotEmpty, reason: why);
        expect(ps.every((p) => p.cabin), isTrue, reason: why);
        final tris = ps.fold(0, (a, p) => a + p.mesh.triangleCount);
        expect(tris, lessThanOrEqualTo(80), reason: why);
        for (final p in ps) {
          for (final q in _points(p)) {
            final at = '$why ${p.name} $q';
            final y = q.y - m.lift;
            expect(q.z.abs(), lessThan(c.halfWidth), reason: at);
            expect(y, lessThanOrEqualTo(c.headroomY + 0.001), reason: at);
            if (o == DashOrnament.charm) {
              // Under the header, in the middle, clear of the dash.
              expect(q.x, closeTo(c.headerX - 0.035, 0.03), reason: at);
              expect(q.z.abs(), lessThan(0.03), reason: at);
              expect(y, greaterThan(c.headroomY - 0.22), reason: at);
              expect(y, greaterThan(c.dashTopY), reason: at);
            } else {
              // On the dash's top, on the passenger's side, behind the
              // glass.
              expect(y, greaterThanOrEqualTo(c.dashTopY), reason: at);
              expect(y, lessThan(c.dashTopY + 0.13), reason: at);
              expect(q.x, greaterThan(c.dashX), reason: at);
              expect(q.z * c.driverSeat.hip.z, lessThan(0), reason: at);
              if (c.glassX(y - c.dashTopY) case final glass?) {
                expect(q.x, lessThan(glass), reason: at);
              }
            }
          }
        }
        // A nodding dog's head and a charm turn on their own origin.
        if (o == DashOrnament.figure) {
          final head = ps.firstWhere((p) => p.name == 'dash.ornament.head');
          expect(head.position.y - m.lift, greaterThan(c.dashTopY + 0.03));
        }
        if (o == DashOrnament.charm) {
          expect(ps.single.position.y - m.lift, closeTo(c.headroomY, 0.02));
        }
        // Its tiles are painted (a charm uses the accent's own; the air
        // horns are bare chrome, no tile of their own).
        if (o != DashOrnament.charm && o != DashOrnament.airHorns) {
          final y0 = o == DashOrnament.helmet ? 48 : 56;
          expect(
            _tile(m, 96, y0, 8).toSet().length,
            greaterThan(2),
            reason: why,
          );
        }
        final nodes = {
          for (final n in glbJson(exportCarGlb(m))!['nodes'] as List)
            (n as Map)['name'],
        };
        expect(nodes, containsAll([for (final p in ps) p.name]), reason: why);
        expect((m.gameData['upholstery'] as Map)['ornament'], o.name);
      }
    });

    test('${b.id}: curtains hang under the roof inside the glass, in '
        'their colour, and are in the .glb', () {
      const colour = 0xFFD85A8A;
      for (final v in Curtains.values.skip(1)) {
        final why = '${b.id} ${v.name}';
        final m = buildCarModel(
          _car(b.id, {'curtains': v.name}, curtain: colour),
        );
        final ps = m.pieces.where((p) => p.name.startsWith('curtain')).toList();
        final place = _place[b.id]!;
        expect(
          {for (final p in ps) p.name},
          place == 'sides'
              ? {'curtain.left', 'curtain.right'}
              : {'curtain.back'},
          reason: why,
        );
        final tris = ps.fold(0, (a, p) => a + p.mesh.triangleCount);
        expect(tris, lessThanOrEqualTo(260), reason: why);
        final seatBack = c.driverSeat.hip.x - 0.33;
        var low = double.infinity, high = -double.infinity;
        for (final p in ps) {
          for (final q in _points(p)) {
            final at = '$why ${p.name} $q';
            final y = q.y - m.lift;
            low = y < low ? y : low;
            high = y > high ? y : high;
            expect(y, lessThanOrEqualTo(c.headroomAt(q.x)), reason: at);
            expect(y, greaterThan(c.sideY), reason: at);
            expect(q.z.abs(), lessThan(c.roofHalfWidth), reason: at);
            // Behind the front seats' backs (a two-seater with no room
            // there: flat against the cab's back), ahead of the back end.
            expect(
              q.x,
              lessThanOrEqualTo(
                seatBack > c.rearX + 0.08 ? seatBack : c.rearX + 0.08,
              ),
              reason: at,
            );
            expect(q.x, greaterThan(c.rearX), reason: at);
            if (place == 'sides') {
              // Against the glass, out of the sitters' way.
              expect(
                q.z.abs(),
                greaterThan(c.roofHalfWidth - 0.06),
                reason: at,
              );
            }
          }
        }
        // A real drop of cloth: a hand and more.
        expect(high - low, greaterThan(0.15), reason: why);
        // The cloth's tile is in the colour picked.
        expect(_near(_tile(m, 80, 48), colour), greaterThan(120), reason: why);
        final nodes = {
          for (final n in glbJson(exportCarGlb(m))!['nodes'] as List)
            (n as Map)['name'],
        };
        expect(nodes, containsAll([for (final p in ps) p.name]), reason: why);
        final g = (m.gameData['upholstery'] as Map)['curtains'] as Map;
        expect(g['style'], v.name, reason: why);
        expect(g['place'], place, reason: why);
        expect(g['color'], colour, reason: why);
      }
    });
  }

  test('drawn curtains cover the glass; tied ones leave it open', () {
    double area(String style) {
      final m = buildCarModel(_car('keiVan', {'curtains': style}));
      var a = 0.0;
      for (final p in m.pieces.where((p) => p.name == 'curtain.left')) {
        final v = p.mesh.positions, ix = p.mesh.indices;
        for (var i = 0; i < ix.length; i += 3) {
          Vector3 at(int k) => Vector3(v[k * 3], v[k * 3 + 1], v[k * 3 + 2]);
          final p0 = at(ix[i]), p1 = at(ix[i + 1]), p2 = at(ix[i + 2]);
          a += (p1 - p0).cross(p2 - p0).length / 2;
        }
      }
      return a;
    }

    expect(area('drawn'), greaterThan(area('tied') * 1.5));
  });
}
