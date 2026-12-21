// The tread maps: whole, every id once, every car tyre and vehicle tread
// choice named by one map.
import 'package:flutter_test/flutter_test.dart';
import 'package:skid_kit/skid_kit.dart';

void main() {
  test('every map is whole and its id is its own', () {
    expect(
      treadPatterns.map((t) => t.id).toSet(),
      hasLength(treadPatterns.length),
    );
    for (final t in treadPatterns) {
      expect(t.lines, hasLength(TreadPattern.along), reason: t.id);
      for (final l in t.lines) {
        expect(l, hasLength(TreadPattern.across), reason: '${t.id} "$l"');
        expect(RegExp(r'^[#.:]+$').hasMatch(l), isTrue, reason: t.id);
      }
      expect(treadById(t.id), same(t));
      expect(t.ribs, hasLength(TreadPattern.across));
      expect(t.contact, inInclusiveRange(0.3, 1.0), reason: t.id);
    }
  });

  test('each tyre and tread choice has one map', () {
    final car = <String>{}, vehicle = <String>{};
    for (final t in treadPatterns) {
      for (final c in t.carTyres) {
        expect(car.add(c), isTrue, reason: c);
        expect(treadOfCarTyre(c), same(t));
      }
      for (final v in t.vehicleTreads) {
        expect(vehicle.add(v), isTrue, reason: v);
        expect(treadOfVehicleTread(v), same(t));
      }
    }
    for (final id in newTreadIds) {
      final t = treadById(id);
      expect(t.carTyres, [id]);
      expect(t.vehicleTreads, [id]);
    }
  });

  test('the treads differ from each other', () {
    for (var i = 0; i < treadPatterns.length; i++) {
      for (var j = i + 1; j < treadPatterns.length; j++) {
        expect(
          treadPatterns[i].lines,
          isNot(treadPatterns[j].lines),
          reason: '${treadPatterns[i].id} ${treadPatterns[j].id}',
        );
      }
    }
  });
}
