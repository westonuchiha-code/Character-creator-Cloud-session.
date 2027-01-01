// A car's colours are offered where they show: with no livery, pattern,
// wrap, number, lettering, sign, beacon or glow on it, their colours
// change nothing and are not offered; with one on, they are, and show.
import 'package:car_kit/car_kit.dart';
import 'package:character_creator/src/cars/car_tabs.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // (Every picture of the model and its corners' colours.)
  List<int> look(CarDesign d) {
    final m = buildCarModel(CarKit.repair(d));
    return [
      for (final p in [m.page, m.cabinPage, m.litPage, m.litCabinPage]) ...?p,
      for (final p in m.pieces) ...?p.mesh.colors,
    ];
  }

  bool same(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  const bare = {
    'livery': 'none',
    'pattern': 'none',
    'wrap': 'none',
    'number': 'none',
    'script': 'none',
    'signwriting': 'none',
    'roofSign': 'none',
    'curtains': 'none',
    'underglow': 'none',
    'dashGlow': 'off',
    'paintFinish': 'solid',
    'roofRack': 'none',
  };
  const sets = {
    'pattern': ['pattern1', 'pattern2'],
    'livery': ['livery1', 'livery2', 'livery3'],
    'number': ['number1', 'number2'],
    'wrap': ['wrap1', 'wrap2'],
    'script': ['lettering1', 'lettering2'],
    'signwriting': ['lettering1', 'lettering2'],
    'roofSign': ['sign', 'signMark', 'beacon', 'beacon2'],
    'paintFinish': ['paintShift'],
  };

  CarDesign wearing(Map<String, String> parts) {
    final d = CarKit.presets.first;
    return CarKit.repair(d.copyWith(parts: {...d.parts, ...bare, ...parts}));
  }

  CarDesign recoloured(CarDesign d, String id) => d.copyWith(
    colors: {...d.colors, id: CarKit.channel(id)!.valueIn(d) ^ 0x7F7F7F},
  );

  test('colours not offered change nothing', () {
    final d = wearing(const {});
    final ids = {for (final s in sets.values) ...s};
    for (final id in ids) {
      expect(carColourShows(d, id), isFalse, reason: id);
    }
    final was = look(d);
    for (final id in ids) {
      if (!same(was, look(recoloured(d, id)))) debugPrint('CHANGES $id');
    }
  });

  for (final MapEntry(key: slot, value: ids) in sets.entries) {
    test('$slot: each choice offers every colour it wears', () {
      final s = CarKit.slot(slot)!;
      for (final o in s.options) {
        final d = wearing({slot: o.id});
        if (s.valueIn(d) != o.id) continue; // (Not on this body.)
        final hidden = [
          for (final id in ids)
            if (!carColourShows(d, id)) id,
        ];
        if (hidden.isEmpty) continue;
        expect(
          same(look(d), look(hidden.fold(d, recoloured))),
          isTrue,
          reason: '${o.label} hides $hidden',
        );
      }
    });
  }
}
