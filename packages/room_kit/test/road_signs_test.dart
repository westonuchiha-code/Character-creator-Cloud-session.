// The road signs (road_signs.dart): every region has its signs, no two
// the same; each set is one object that stands on y = 0, every plate's
// top at its height, clear of the ground; each sign's picture is there
// and is its own; in an area's .glb, loaded back, every sign is there to
// switch to: its node, its picture and what it is.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart' show Node, loadGltf;
import 'package:engine3d/flush_check.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

Node? _find(Node n, String name) {
  if (n.name == name) return n;
  for (final c in n.children) {
    if (_find(c, name) case final f?) return f;
  }
  return null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('each region has every kind, each sign its own name and picture', () {
    for (final region in const ['north_america', 'europe', 'japan']) {
      final kinds = {
        for (final s in roadSignSets)
          if (s.region == region) s.kind,
      };
      expect(kinds, containsAll(['rules', 'warning', 'guide', 'board']));
    }
    for (final set in roadSignSets) {
      final ids = [for (final s in set.signs) s.id];
      expect(ids.toSet().length, ids.length, reason: set.object);
      final names = [for (final s in set.signs) s.label];
      expect(names.toSet().length, names.length, reason: set.object);
      final seen = <String, String>{};
      for (final s in set.signs) {
        expect(s.id, matches(RegExp(r'^[a-z0-9_]+$')));
        final t = roomTexture(set.texture(s))!;
        expect(math.min(t.w, t.h), 80, reason: s.id);
        expect(t.pixels.toSet().length, greaterThan(1), reason: s.id);
        final key = '${s.plate.w} ${s.plate.h} ${Object.hashAll(t.pixels)}';
        expect(seen[key], isNull, reason: '${s.id} looks like ${seen[key]}');
        seen[key] = s.id;
        // (A number it says is a number a game can read.)
        if (s.id.startsWith('speed_') && !s.id.endsWith('left')) {
          expect(s.value, isNotNull, reason: s.id);
        }
      }
    }
  });

  test('each stands on y = 0, every plate up at its top, in all colours', () {
    for (final (i, t) in roadSignObjects.indexed) {
      final set = roadSignSets[i];
      expect(roomObjectType(t.id), same(t));
      expect(lookCount(t), set.signs.length);
      expect(colourwaysOf(t).length, 5);
      for (final (l, s) in set.signs.indexed) {
        final b = visibleBounds(objectNode(t, state: lookFlags(l)))!;
        expect(b[1], closeTo(0, 0.002), reason: s.id);
        expect(b[4], closeTo(set.top, 0.03), reason: s.id);
        expect(b[3] - b[0], greaterThan(s.plate.w * 0.8), reason: s.id);
        expect(set.top - s.plate.h, greaterThan(1.8), reason: s.id);
        final reach = math.max(t.w * 0.25, t.crown?.x1 ?? 0) + 1e-3;
        expect(b[3], lessThan(reach), reason: s.id);
        expect(b[5], lessThan(t.d * 0.25), reason: s.id);
      }
      for (final w in colourwaysOf(t).skip(1)) {
        final k = objectNode(t, colourway: w.id);
        expect(k.children, isNotEmpty, reason: '${t.id} ${w.id}');
      }
    }
  });

  test('in the town edge: the .glb, loaded back', () async {
    var d = townEdgeSample;
    final placed = <(String, RoadSignSet, int)>[];
    for (final (i, t) in roadSignObjects.indexed) {
      final id = 'sign$i', look = 3 + i;
      var done = false;
      for (var z = 50; z < d.depth - 4 && !done; z += 2) {
        for (var x = 4; x < d.width - 6 && !done; x += 2) {
          final (next, _) = placeObject(d, t.id, x, z, 0, id: id);
          if (next == null) continue;
          final o = next.object(id)!;
          d = next.withObject(o.withState('look', lookFlags(look)['look']));
          done = true;
        }
      }
      expect(done, isTrue, reason: '${t.id} fits');
      placed.add((id, roadSignSets[i], look));
    }
    // (Saved and opened again it is still that sign.)
    d = RoomDesign.fromJson(d.toJson())!;
    final glb = exportRoomGlb(d);
    final json = glbJson(glb);
    final nodes = (json['nodes']! as List).cast<Map<String, Object?>>();
    final byName = {for (final n in nodes) n['name']: n};
    final images = {
      for (final m in (json['images']! as List).cast<Map>()) '${m['name']}',
    };
    final root = await loadGltf(Uint8List.fromList(glb));
    for (final (id, set, look) in placed) {
      final e = byName['obj_$id']!['extras']! as Map;
      expect(e['tags'] as List, contains('sign'));
      final tag = (e['logic']! as Map)['sign']! as Map;
      expect(tag['region'], set.region);
      expect(tag['kind'], set.kind);
      final signs = (tag['signs']! as List).cast<Map>();
      expect(
        [for (final s in signs) s['sign']],
        [for (final s in set.signs) s.id],
      );
      final sw = e['switch']! as Map;
      expect(sw['lookNow'], look);
      final looks = (sw['looks']! as List).cast<Map>();
      expect(looks.length, set.signs.length);
      for (final (l, s) in set.signs.indexed) {
        final n = _find(root, '${looks[l]['node']}');
        expect(n, isNotNull, reason: '$id ${s.id}');
        expect(n!.visible, l == look, reason: '$id ${s.id}');
        // (Its plate: as big as it says, on its own node, off the post.)
        n.visible = true;
        final b = visibleBounds(n)!;
        final ys = [for (final p in s.plate.outline()) p.$2 * s.plate.unit];
        final tall = ys.reduce(math.max) - ys.reduce(math.min);
        expect(b[4] - b[1], closeTo(tall, 0.02), reason: s.id);
        expect(images, contains(contains(set.texture(s))));
      }
    }
  }, timeout: const Timeout(Duration(minutes: 5)));
}
