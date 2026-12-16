// The candy and ice cream (candy_objects.dart): each builds in every
// wrapper, stands on the floor at its size, every picture exists, and
// they stay small.
import 'package:engine3d/flush_check.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

/// Each one's height, in metres.
const _heights = {
  'cnBar': 0.014,
  'cnBoxBar': 0.022,
  'cnOpenBar': 0.012,
  'cnTin': 0.075,
  'cnDisplay': 0.16,
  'cnPint': 0.098,
  'cnPintOpen': 0.0865,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('each is in the catalogue and builds in every wrapper', () {
    expect(candyObjects.length, 7);
    for (final t in candyObjects) {
      expect(roomObjectType(t.id), same(t));
      expect(t.small, isTrue);
      final looks = candyLookNames[t.id]!;
      expect(looks.length, greaterThanOrEqualTo(4), reason: t.id);
      for (var l = 0; l < looks.length; l++) {
        final n = objectNode(
          t,
          state: {'alt': l == 1, 'look': l >= 2 ? l - 1 : 0},
        );
        expect(n.children, isNotEmpty);
      }
      expect(colourwaysOf(t), hasLength(1), reason: '${t.id}: art only');
    }
  });

  test('every wrapper has its pictures', () {
    for (final t in candyObjects) {
      for (final p in t.shape().parts) {
        for (final tex in [p.tex!, p.altTex!, ...p.lookTex!]) {
          expect(roomTexture(tex), isNotNull, reason: '${t.id} $tex');
        }
        expect(p.lookTex!.length, candyLookNames[t.id]!.length - 2);
      }
    }
  });

  test('each stands on the floor at its size', () {
    for (final t in candyObjects) {
      final b = visibleBounds(objectNode(t))!;
      expect(b[1], closeTo(0, 1e-4), reason: '${t.id} rests on y = 0');
      expect(b[4], closeTo(_heights[t.id]!, 0.003), reason: '${t.id} height');
      expect(b[3] - b[0], lessThan(0.3), reason: t.id);
      expect(b[5] - b[2], lessThan(0.3), reason: t.id);
    }
  });

  test('they stay small', () {
    for (final t in candyObjects) {
      var tris = 0;
      for (final p in t.shape().parts) {
        tris += p.mesh.triangleCount;
      }
      // ignore: avoid_print
      print('${t.id}: $tris triangles, ${t.height} m tall');
      expect(tris, lessThan(1200), reason: t.id);
    }
  });
}
