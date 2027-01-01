import 'package:car_kit/car_kit.dart';
import 'package:car_kit/src/lamp_halo.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('time', timeout: const Timeout(Duration(minutes: 5)), () {
    for (final b in ['hotHatch', 'hotHatch', 'keiVan', 'microVan']) {
      for (final p in [
        <String, String>{},
        {
          'headlights': 'roundTwin',
          'dayLights': 'halo',
          'fogLamps': 'rallyPods',
          'roofRack': 'podRack',
          'rearBar': 'lightBar',
        },
      ]) {
        final m = buildCarModel(
          CarKit.repair(CarDesign(parts: {'body': b, ...p})),
        );
        final w = Stopwatch()..start();
        exportCarGlb(m);
        final all = w.elapsedMilliseconds;
        w.reset();
        final body = HaloBody(m, m.pieces);
        var n = 0;
        for (final q in m.pieces) {
          if (body.of(q, 0xFFFFFFFF) != null) n++;
        }
        // ignore: avoid_print
        print('$b ${p.length}: export $all ms, of it $n halos '
            '${w.elapsedMilliseconds} ms');
      }
    }
  });
}
