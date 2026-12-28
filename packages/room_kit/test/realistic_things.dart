// Every thing of the catalogue in the realistic look (a third of them a
// file, side by side: realistic_things_<n>_test.dart).
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

void realisticThings(int part) {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('things in the realistic look, whole, pictures there: $part', () {
    for (final (i, t) in roomObjects.indexed) {
      if (i % 3 != part - 1) continue;
      final plain = <String, int>{};
      var before = 0, after = 0;
      void count(Node n, void Function(Node) each) {
        each(n);
        for (final c in n.children) {
          count(c, each);
        }
      }

      count(objectNode(t), (n) {
        plain[n.name] = n.children.length;
        before += n.mesh?.triangleCount ?? 0;
      });
      final names = <String>{};
      count(objectNode(t, realistic: true), (n) {
        names.add(n.name);
        final m = n.mesh;
        if (m == null) return;
        after += m.triangleCount;
        for (final v in m.positions) {
          expect(v.isFinite, isTrue, reason: '${t.id}: ${n.name}');
        }
        for (final v in m.normals) {
          expect(v.isFinite, isTrue, reason: '${t.id}: ${n.name}');
        }
        final name = n.material!.name;
        if (name.contains(':')) {
          expect(n.material!.texture, isNotNull, reason: '${t.id}: $name');
        }
      });
      // (Every part where it was: its box is its box, but for a round
      // side's few centimetres.)
      final was = visibleBounds(objectNode(t));
      final now = visibleBounds(objectNode(t, realistic: true));
      for (var k = 0; k < (was?.length ?? 0); k++) {
        expect(now![k], closeTo(was![k], 0.08), reason: '${t.id}: $was $now');
      }
      expect(names, containsAll(plain.keys), reason: t.id);
      expect(after, greaterThanOrEqualTo(before), reason: t.id);
      expect(after, lessThan(before * 4 + 1), reason: t.id);
    }
  }, timeout: const Timeout(Duration(minutes: 5)));
}
