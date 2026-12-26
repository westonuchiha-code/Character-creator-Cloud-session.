// Flush check for the shell cuts (package:engine3d/flush_check.dart):
// each on every body, shut, open and (an open top) with the windows down.
// Each car is judged whole (every wrong pixel counts); close round what
// the cut added, the wrong pixels it is in (the first number; the second
// is every wrong pixel of those views); no two triangles may lie flat on
// each other. SHELL_FLUSH_OUT=<file> writes the numbers there too.
import 'dart:io';

import 'package:car_kit/car_kit.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter_test/flutter_test.dart';

/// Wrong pixels per 10000, at most.
const _limit = 15;

/// The shell cuts checked, by slot.
const _cuts = [
  {'top': 'open'},
  {'top': 'popTop'},
  {'top': 'highRoof'},
  {'bubbles': 'bubble'},
  {'bubbles': 'porthole'},
  {'bubbles': 'teardrop'},
  {'roofWindows': 'strip'},
  {'rearDoors': 'twin', 'wing': 'none'},
];

bool _isOwn(Node n) => isShellCutPiece(n.name);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every shell cut draws in order', () async {
    final out = StringBuffer();
    final bad = <String>[];
    for (final preset in CarKit.presets) {
      for (final cut in _cuts) {
        final d = CarKit.repair(
          preset.copyWith(parts: {...preset.parts, ...cut}),
        );
        for (final e in cut.entries) {
          expect(d.parts[e.key], e.value, reason: '${preset.body} $cut');
        }
        final car = await buildCar(d);
        final scene = Scene(sky: 0xFF000000)..root.add(car.root);
        // (And everything on a twin rear door.)
        final doors = [
          for (final n in car.root.byName().values)
            if (n.name.contains('.twin.')) ...n.children,
        ];
        final own = [
          for (final n in car.root.byName().values)
            if (_isOwn(n) || doors.contains(n)) n,
        ];
        for (final (label, pose) in [
          ('shut', CarPose.shut),
          ('open', CarPose.allOpen),
          ('down', CarPose.windowsDown),
        ]) {
          car.pose = pose;
          final name = '${preset.body}.${cut.values.join('.')}.$label';
          final whole = flushCheck(name, scene, subject: car.root);
          final close = <String>[];
          for (final n in own) {
            if (!n.visible) continue;
            var mine = 0;
            final r = flushCheck(
              '$name.${n.name}',
              scene,
              subject: n,
              views: flushViews(pitches: const [-0.35, 0.05, 0.6], turns: 8),
              blame: (shown, nearest) {
                bool mineOf(Node n) => _isOwn(n) || doors.contains(n);
                if (mineOf(shown.node) || mineOf(nearest.node)) mine++;
              },
            );
            final per = r.covered == 0 ? 0.0 : mine * 1e4 / r.covered;
            close.add(
              '${n.name} ${per.toStringAsFixed(1)}/'
              '${r.per10k.toStringAsFixed(1)}',
            );
            if (per > _limit) bad.add('$name.${n.name}: $per/10k in its own');
          }
          final cop = coplanarLayers(car.root).values
              .fold(0.0, (a, b) => a + b);
          out.writeln(
            '$name\t${whole.per10k.toStringAsFixed(1)}\t'
            '${close.join('\t')}\t${(cop * 1e4).toStringAsFixed(2)}',
          );
          if (whole.per10k > _limit) bad.add('$whole');
          if (cop > 0) {
            bad.add(
              '$name: coplanar ${cop * 1e4} cm² ${coplanarLayers(car.root).keys.toList()}',
            );
          }
        }
        car.dispose();
      }
    }
    final path = Platform.environment['SHELL_FLUSH_OUT'];
    if (path != null) File(path).writeAsStringSync(out.toString());
    // ignore: avoid_print
    print(out);
    expect(bad, isEmpty, reason: bad.join('\n'));
  }, timeout: const Timeout(Duration(minutes: 60)));
}
