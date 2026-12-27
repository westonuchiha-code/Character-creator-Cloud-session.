// A car's colours are offered where they show: with no livery, pattern,
// wrap, number, lettering, sign, beacon or glow on it, their colours
// change nothing and are not offered; with one on, they are, and show.
import 'package:car_kit/car_kit.dart';
import 'package:character_creator/src/cars/car_tabs.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// What the model wears of its pages (by day and lit), at five points
  /// of every triangle, and its corners' own colours: a page's tile that
  /// no piece wears is not seen.
  List<int> look(CarDesign d) {
    final m = buildCarModel(CarKit.repair(d));
    final out = <int>[];
    for (final p in m.pieces) {
      final mesh = p.mesh, uv = mesh.uvs;
      out.addAll(mesh.colors ?? const []);
      final cabin = p.cabin || p.engine;
      final size = cabin ? m.cabinPageSize : m.pageSize;
      for (final page
          in cabin ? [m.cabinPage, m.litCabinPage] : [m.page, m.litPage]) {
        if (page == null) continue;
        for (var t = 0; t < mesh.indices.length; t += 3) {
          for (final (a, b, c) in const [
            (.98, .01, .01),
            (.01, .98, .01),
            (.01, .01, .98),
            (.34, .33, .33),
            (.5, .3, .2),
          ]) {
            double at(int k) =>
                uv[mesh.indices[t] * 2 + k] * a +
                uv[mesh.indices[t + 1] * 2 + k] * b +
                uv[mesh.indices[t + 2] * 2 + k] * c;
            final x = (at(0) * size).floor().clamp(0, size - 1);
            final y = (at(1) * size).floor().clamp(0, size - 1);
            out.add(page[y * size + x]);
          }
        }
      }
    }
    return out;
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
    'noseStrip': 'none',
  };
  const sets = {
    'pattern': ['pattern1', 'pattern2'],
    'livery': ['livery1', 'livery2', 'livery3'],
    'number': ['number1', 'number2'],
    'wrap': ['wrap1', 'wrap2'],
    'script': ['lettering1', 'lettering2'],
    'signwriting': ['lettering1', 'lettering2'],
    'roofSign': ['sign', 'signMark', 'beacon', 'beacon2'],
    'noseStrip': ['beacon', 'beacon2'],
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
      expect(same(was, look(recoloured(d, id))), isTrue, reason: id);
    }
  });

  for (final MapEntry(key: slot, value: ids) in sets.entries) {
    test('$slot: each choice offers every colour it wears', () {
      final s = CarKit.slot(slot)!, seen = <String>{};
      for (final o in s.options) {
        final d = wearing({slot: o.id});
        if (s.valueIn(d) != o.id) continue; // (Not on this body.)
        final was = look(d);
        for (final id in ids) {
          final offered = carColourShows(d, id);
          if (offered && seen.contains(id)) continue;
          final shows = !same(was, look(recoloured(d, id)));
          // (One with fewer colours still lists them all.)
          expect(
            shows && !offered,
            isFalse,
            reason: '$id shows with ${o.label}',
          );
          if (offered && shows) seen.add(id);
        }
      }
      expect(seen, ids.toSet());
    });
  }
}
