// The cookies (cookie_objects.dart): each builds, stands on the floor
// at its true size with a flat-enough top to pile on, and has its
// chocolate colourways.
import 'package:engine3d/flush_check.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

/// Each cookie's true size (width, depth across its footprint, height),
/// in metres, give or take [_tol].
const _sizes = {
  'ckSandwich': (0.064, 0.044, 0.0128),
  'ckPlate': (0.052, 0.052, 0.0075),
  'ckChip': (0.085, 0.085, 0.017),
  'ckFridgeCake': (0.2, 0.2, 0.071),
  'ckCoated': (0.067, 0.067, 0.011),
};
const _tol = 0.006;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('every cookie is in the catalogue and builds', () {
    expect(cookieObjects.length, 5);
    for (final t in cookieObjects) {
      expect(roomObjectType(t.id), same(t));
      expect(t.small, isTrue);
      expect(objectNode(t).children, isNotEmpty, reason: t.id);
    }
  });

  test('each stands on the floor at its true size', () {
    for (final t in cookieObjects) {
      // (Unturned: the bounds of its own blocks.)
      final b = visibleBounds(objectNode(t))!;
      final (w, d, h) = _sizes[t.id]!;
      final bw = b[3] - b[0], bd = b[5] - b[2];
      final big = bw > bd ? bw : bd, small = bw > bd ? bd : bw;
      expect(b[1], closeTo(0, 1e-4), reason: '${t.id} rests on y = 0');
      expect(b[4], closeTo(h, _tol / 2), reason: '${t.id} height');
      expect(t.height, closeTo(b[4], 0.001), reason: t.id);
      // (Turned a little on its spot: within the diagonal.)
      expect(
        big,
        inInclusiveRange(w > d ? w - _tol : d - _tol, w + d),
        reason: t.id,
      );
      expect(small, greaterThan((w < d ? w : d) - _tol), reason: t.id);
    }
  });

  test('each has its chocolate colourways', () {
    for (final t in cookieObjects) {
      final ways = colourwaysOf(t);
      expect(ways.first.isOriginal, isTrue);
      expect(ways.length, 4, reason: t.id);
      for (final w in ways.skip(1)) {
        expect(objectNode(t, colourway: w.id).children, isNotEmpty);
      }
    }
  });

  test('they stay small', () {
    for (final t in cookieObjects) {
      var tris = 0;
      for (final p in t.shape().parts) {
        tris += p.mesh.triangleCount;
      }
      // ignore: avoid_print
      print('${t.id}: $tris triangles, ${t.height} m tall');
      expect(
        tris,
        lessThan(t.id == 'ckFridgeCake' ? 1800 : 1600),
        reason: t.id,
      );
    }
  });
}
