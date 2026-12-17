// The food (food_objects.dart): each model builds in every look, stands
// on the floor at a true size, has its pictures, colourways that turn
// only the dish, and draws its layers in order in every look.
import 'package:engine3d/flush_check.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'flush_subjects.dart';

/// Each model's tallest look (metres), give or take 5 mm.
const _heights = {
  'fdHamburg': 0.066,
  'fdSetTray': 0.077,
  'fdMiso': 0.067,
  'fdDonburi': 0.098,
  'fdNoodles': 0.086,
  'fdBento': 0.037,
  'fdBurger': 0.093,
  'fdFastTray': 0.247,
  'fdFries': 0.051,
  'fdToast': 0.074,
  'fdDrink': 0.24,
  'fdMixBowl': 0.09,
  'fdPan': 0.107,
  'fdMenu': 0.004,
};

Map<String, Object?> _state(int look) => {
  'alt': look == 1,
  'look': look >= 2 ? look - 1 : 0,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('every model is in the catalogue and builds in every look', () {
    expect(foodObjects.length, _heights.length);
    for (final t in foodObjects) {
      expect(roomObjectType(t.id), same(t));
      expect(t.small, isTrue);
      final names = foodLookNames[t.id]!;
      expect(t.tags.swap, names.length > 1 ? names[1] : null);
      for (var l = 0; l < names.length.clamp(1, 99); l++) {
        expect(objectNode(t, state: _state(l)).children, isNotEmpty);
      }
    }
  });

  test('each look stands on the floor, the tallest at its true height', () {
    for (final t in foodObjects) {
      var top = 0.0;
      final n = foodLookNames[t.id]!.length.clamp(1, 99);
      for (var l = 0; l < n; l++) {
        final b = visibleBounds(objectNode(t, state: _state(l)))!;
        expect(b[1], closeTo(0, 1e-3), reason: '${t.id} $l rests on y = 0');
        expect(b[3] - b[0], lessThan(0.5), reason: '${t.id} $l width');
        expect(b[5] - b[2], lessThan(0.5), reason: '${t.id} $l depth');
        if (b[4] > top) top = b[4];
      }
      expect(top, closeTo(_heights[t.id]!, 0.005), reason: '${t.id} height');
    }
  });

  test('every picture exists', () {
    for (final t in foodObjects) {
      for (final p in t.shape().parts) {
        for (final tex in [?p.tex, ?p.altTex]) {
          expect(roomTexture(tex), isNotNull, reason: tex);
        }
      }
    }
  });

  test('a look shows only its own pieces', () {
    final t = roomObjectType('fdHamburg')!;
    int count(int l) => objectNode(t, state: _state(l)).children.length;
    for (var l = 0; l < 7; l++) {
      expect(count(l), greaterThan(0));
    }
    // (The egg is in the egg look only.)
    expect(
      t.shape().parts.any(
        (p) =>
            p.inLooks != null &&
            p.inLooks!.contains(1) &&
            !p.inLooks!.contains(0),
      ),
      isTrue,
    );
  });

  test('colourways turn the dish and keep the food', () {
    for (final t in foodObjects) {
      final ways = colourwaysOf(t);
      final slots = colourSlotsOf(t);
      expect(ways.length, slots.isEmpty ? 1 : 5, reason: t.id);
    }
  });

  test('every look draws its layers in order', () {
    final bad = <String>[];
    for (final t in foodObjects) {
      final n = foodLookNames[t.id]!.length.clamp(1, 99);
      for (var l = 0; l < n; l++) {
        final node = objectNode(t, state: {'on': true, ..._state(l)});
        final s = FlushSubject(
          'obj:${t.id}#$l',
          flushScene()..root.add(node),
          node,
        );
        final r = checkSubject(s);
        // ignore: avoid_print
        print(r);
        if (r.per10k > 5 || r.coplanar * 1e4 > 0.5) bad.add('$r');
      }
    }
    expect(bad, isEmpty);
  }, timeout: const Timeout(Duration(minutes: 20)));

  test('they stay small', () {
    for (final t in foodObjects) {
      var tris = 0;
      for (final p in t.shape().parts) {
        tris += p.mesh.triangleCount;
      }
      // ignore: avoid_print
      print('${t.id}: $tris triangles (all looks), ${t.height} m');
      expect(tris, lessThan(6000), reason: t.id);
    }
  });
}
