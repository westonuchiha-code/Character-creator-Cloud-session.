// Which faces of a room object make its flush-check misses
// (test/flush_test.dart): the wrong pixels by the face shown and the
// face really in front (each by its middle, in the object's own
// metres), worst first, and its flat layers by pair of nodes.
//
//   ONLY=avChest,vgStall flutter test tool/flush_blame_test.dart
import 'dart:io';

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/flush_subjects.dart';

String _where(DrawnTriangle t) {
  final m = t.node.mesh!;
  final p = m.positions, ix = m.indices;
  var x = 0.0, y = 0.0, z = 0.0;
  for (var k = 0; k < 3; k++) {
    final i = ix[t.triangle * 3 + k];
    x += p[i * 3] / 3;
    y += p[i * 3 + 1] / 3;
    z += p[i * 3 + 2] / 3;
  }
  String f(double v) => v.toStringAsFixed(2);
  return '(${f(x)},${f(y)},${f(z)})';
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('blame', () async {
    final only = Platform.environment['ONLY']?.split(',') ?? const [];
    for (final s in objectSubjects()) {
      final id = s.name.substring(4).split(RegExp('[:@]')).first;
      if (only.contains(id)) {
        final pairs = <String, int>{};
        final r = flushCheck(
          s.name,
          s.scene,
          subject: s.subject,
          views: flushViews(pitches: flushRoomPitches),
          size: 128,
          prepare: s.prepare,
          blame: (a, b) {
            final k = '${_where(a)} over ${_where(b)}';
            pairs[k] = (pairs[k] ?? 0) + 1;
          },
        );
        final flat = coplanarLayers(s.subject);
        r.coplanar = flat.values.fold(0.0, (a, b) => a + b);
        // ignore: avoid_print
        print('== $r');
        for (final e in flat.entries) {
          // ignore: avoid_print
          print('  flat ${(e.value * 1e4).toStringAsFixed(1)} cm²\t${e.key}');
        }
        for (final e
            in (pairs.entries.toList()
                  ..sort((a, c) => c.value.compareTo(a.value)))
                .take(24)) {
          // ignore: avoid_print
          print('  px ${e.value}\t${e.key}');
        }
      }
      s.dispose?.call();
    }
  }, timeout: const Timeout(Duration(minutes: 20)));
}
