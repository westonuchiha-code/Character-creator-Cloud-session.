// The cheeses (cheese_objects.dart): each builds, stands on the floor at
// its true size, has its six looks and its rind colourways, and stays
// small.
import 'package:engine3d/flush_check.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

/// Each cheese's true height, in metres.
const _heights = {
  'chWheelCut': 0.1,
  'chWedge': 0.1,
  'chWheel': 0.1,
  'chWheelEdge': 0.246,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('every cheese is in the catalogue and builds', () {
    expect(cheeseObjects.length, 4);
    for (final t in cheeseObjects) {
      expect(roomObjectType(t.id), same(t));
      expect(t.small, isTrue);
      expect(t.tags.swap, 'Black wax');
      expect(t.tags.looks, hasLength(4));
      for (final state in [
        {'alt': false},
        {'alt': true},
        for (var l = 1; l <= 4; l++) {'look': l},
      ]) {
        expect(objectNode(t, state: state).children, isNotEmpty);
      }
    }
  });

  test('each stands on the floor at its true size', () {
    for (final t in cheeseObjects) {
      final b = visibleBounds(objectNode(t))!;
      expect(b[1], closeTo(0, 1e-4), reason: '${t.id} rests on y = 0');
      expect(b[4], closeTo(_heights[t.id]!, 0.003), reason: '${t.id} height');
      expect(t.height, closeTo(b[4], 0.001), reason: t.id);
      final w = b[3] - b[0], d = b[5] - b[2];
      expect(w < 0.26 && d < 0.26, isTrue, reason: '${t.id} $w x $d');
    }
  });

  test('every look has its pictures', () {
    for (final t in cheeseObjects) {
      for (final p in t.shape().parts) {
        for (final tex in [p.tex!, p.altTex!, ...p.lookTex!]) {
          expect(roomTexture(tex), isNotNull, reason: tex);
        }
      }
    }
  });

  test('the colourways turn the rind and keep the paste', () {
    for (final t in cheeseObjects) {
      final ways = colourwaysOf(t);
      expect(ways.length, 5, reason: t.id);
      final own = t.shape();
      for (final w in ways.skip(1)) {
        final k = colouredShape(t, w.id);
        for (final (i, p) in k.parts.indexed) {
          final paste = own.parts[i].tex!.endsWith('Paste');
          expect(p.tex == own.parts[i].tex, paste, reason: '${t.id} ${p.tex}');
        }
      }
    }
  });

  test('they stay small', () {
    for (final t in cheeseObjects) {
      var tris = 0;
      for (final p in t.shape().parts) {
        tris += p.mesh.triangleCount;
      }
      // ignore: avoid_print
      print('${t.id}: $tris triangles, ${t.height} m tall');
      expect(tris, lessThan(800), reason: t.id);
    }
  });
}
