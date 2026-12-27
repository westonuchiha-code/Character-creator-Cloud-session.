// The Item Creator's pocket things (item_kit carried.g.dart) are the Room
// Creator's own objects, baked. Here each is baked again from the object
// as it stands: the file must be what that gives, so a changed object
// never leaves the item showing an old one.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:item_kit/item_kit.dart';
import 'package:room_kit/room_kit.dart';

import '../tool/carried_bake.dart';

void main() {
  test("the carried items are the room's objects as they stand", () {
    expect(
      File(carriedFile).readAsStringSync() == bakeCarried(),
      isTrue,
      reason:
          'packages/item_kit/lib/src/carried.g.dart is stale: one of its '
          'objects changed. Run in packages/room_kit: '
          'flutter test tool/carried_bake_test.dart',
    );
  });

  test('each carried item has its object, its colourways and its size', () {
    for (final (id, object, _) in carriedObjects) {
      final (baked, ids) = carriedThing(id);
      expect(baked, object);
      final k = plainKind(id)!;
      expect([for (final w in k.ways) w.id], ids, reason: id);
      final type = roomObjectType(object)!;
      final room = {for (final w in colourwaysOf(type)) w.id: w};
      for (final w in k.ways) {
        expect(w.clear, room[w.id]!.isClear, reason: '$id ${w.id}');
        final m = buildItemModel(
          ItemKit.repair(
            GameItemDesign(
              name: id,
              family: k.family,
              parts: {'${k.family}Kind': id, '${k.family}Way': '$id.${w.id}'},
            ),
          ),
        );
        final (lo, hi) = m.info.bounds;
        // (The object's height is rounded up to a millimetre, and a face
        // laid on another is built flushGap in front of it.)
        // (The player is carried without its cord, which stands higher.)
        final tall = hi.y - lo.y;
        if (carriedWithin.containsKey(id)) {
          expect(tall, lessThan(type.height), reason: id);
        } else {
          expect(tall, closeTo(type.height, flushGap + 0.001), reason: id);
        }
        // ignore: avoid_print
        if (w == k.ways.first) print('$id ${hi - lo}');
        expect(m.info.icon, isNotNull);
        expect(m.info.game['roomObject'], object);
      }
    }
  });
}
