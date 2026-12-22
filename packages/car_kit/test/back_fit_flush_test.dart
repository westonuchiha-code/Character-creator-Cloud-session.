// Flush check for what fills the back (package:engine3d/flush_check.dart):
// every fill on every body that takes it, cut away (the roof, its
// lining, the glass and the back door off) and seen from above and
// behind; no two triangles may lie flat on each other.
// BACK_FLUSH_OUT=<file> writes the numbers there too.
import 'dart:io';

import 'package:car_kit/car_kit.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter_test/flutter_test.dart';

/// Wrong pixels per 10000, at most (as the interior's).
const _limit = 15;

const _top = ['roof', 'headliner', 'glass', 'visor', 'louvre', 'hatch'];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final slot = CarKit.slot(BackFit.slot)!;

  test('every fill draws in order', () async {
    final out = StringBuffer();
    final bad = <String>[];
    for (final b in carBodies) {
      for (final o in slot.options) {
        if (o.id == 'none' || CarKit.fitProblem(o, b) != null) continue;
        final d = CarKit.repair(
          CarDesign(
            parts: {'body': b.id, 'rearCabin': 'cargoFloor', 'backFit': o.id},
          ),
        );
        final car = await buildCar(d);
        final scene = Scene(sky: 0xFF000000)..root.add(car.root);
        final name = '${b.id}.${o.id}';
        final whole = flushCheck(name, scene, subject: car.root);
        final cop = coplanarLayers(car.root).values.fold(0.0, (a, b) => a + b);
        final off = [
          for (final p in car.root.byName().entries)
            if (_top.any(p.key.startsWith) && p.value.visible) p.value,
        ];
        for (final n in off) {
          n.visible = false;
        }
        final cut = flushCheck(
          '$name.cut',
          scene,
          subject: car.root,
          views: flushViews(pitches: const [-0.9, -0.5], turns: 8),
        );
        out.writeln(
          '$name\t${whole.per10k.toStringAsFixed(1)}\t'
          '${cut.per10k.toStringAsFixed(1)}\t${(cop * 1e4).toStringAsFixed(2)}',
        );
        if (whole.per10k > _limit) bad.add('$whole');
        if (cut.per10k > _limit) bad.add('$cut');
        if (cop > 0) bad.add('$name: coplanar ${cop * 1e4} cm²');
        car.dispose();
      }
    }
    final path = Platform.environment['BACK_FLUSH_OUT'];
    if (path != null) File(path).writeAsStringSync(out.toString());
    // ignore: avoid_print
    print(out);
    expect(bad, isEmpty, reason: bad.join('\n'));
  }, timeout: const Timeout(Duration(minutes: 45)));
}
