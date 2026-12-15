// The outdoor plants and rocks (nature_objects.dart): all in the
// catalogue, light enough for a game, standing on the ground at the
// size they say, painted with textures that exist, every colour of
// theirs in a slot so each colourway repaints all of it.
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

int _triangles(Node n) {
  var t = n.mesh?.triangleCount ?? 0;
  for (final c in n.children) {
    t += _triangles(c);
  }
  return t;
}

void main() {
  test('the nature set is in the catalogue, five families of it', () {
    expect(roomObjects.toSet().containsAll(natureObjects), isTrue);
    expect({for (final t in natureObjects) t.id}.length, natureObjects.length);
    final families = <String, int>{};
    for (final t in natureObjects) {
      expect(t.id, startsWith('nt'));
      families[t.group] = (families[t.group] ?? 0) + 1;
    }
    expect(families.keys, ['Trees', 'Bushes', 'Rocks', 'Grass', 'Flowers']);
    for (final n in families.values) {
      expect(n, greaterThanOrEqualTo(5));
    }
  });

  test('each is game-light and stands on the ground at its size', () {
    for (final t in natureObjects) {
      final k = t.shape();
      var triangles = 0;
      var lo = double.infinity, hi = -double.infinity;
      for (final p in k.parts) {
        triangles += p.mesh.triangleCount;
        final b = p.mesh.bounds;
        if (b[1] < lo) lo = b[1];
        if (b[4] > hi) hi = b[4];
        if (p.tex != null) {
          expect(roomTexture(p.tex!), isNotNull, reason: '${t.id} ${p.tex}');
        }
      }
      expect(triangles, lessThanOrEqualTo(150), reason: t.id);
      expect(_triangles(objectNode(t)), triangles, reason: t.id);
      expect(lo, closeTo(0, 0.03), reason: t.id);
      expect(hi, closeTo(t.height, 0.12), reason: t.id);
    }
  });

  test('every colour is in a slot; each has four colourways of its own', () {
    for (final t in natureObjects) {
      final slotted = {for (final s in colourSlotsOf(t)) ...s.colours};
      final own = t.shape();
      expect(
        slotted.containsAll({for (final p in own.parts) p.colour}),
        isTrue,
        reason: t.id,
      );
      final ways = colourwaysOf(t);
      expect(ways, hasLength(5), reason: t.id);
      for (final w in ways.skip(1)) {
        final painted = colouredShape(t, w.id);
        for (final (i, p) in painted.parts.indexed) {
          expect(
            p.colour,
            isNot(own.parts[i].colour),
            reason: '${t.id} ${w.id}',
          );
          expect(p.tex, own.parts[i].tex, reason: '${t.id} ${w.id}');
        }
      }
    }
  });
}
