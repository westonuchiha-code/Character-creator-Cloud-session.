import 'package:character_creator/src/rooms/room_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

/// Every object of the catalogue in hand in the smallest room there is,
/// and in a room made that small meanwhile: one too big for it says so,
/// the cursor stays in the room, and nothing is lost unsaid.
void main() {
  const n = RoomDesign.minSize;
  final small = {
    'indoors': repairRoom(const RoomDesign(name: 'S', width: n, depth: n)),
    'outdoors': repairRoom(
      const RoomDesign(name: 'S', width: n, depth: n, outdoor: true),
    ),
  };

  /// The cursor in the room, and what is in hand in it or refused with
  /// a reason.
  void sane(RoomController c, String why) {
    final d = c.design;
    final (w, dp) = c.cursorSize;
    expect(c.cursorX, inInclusiveRange(0, d.width - 1), reason: why);
    expect(c.cursorZ, inInclusiveRange(0, d.depth - 1), reason: why);
    if (w > d.width || dp > d.depth) {
      expect(c.check!.fits, isFalse, reason: why);
      expect(c.check!.problem, isNotEmpty, reason: why);
    }
  }

  for (final MapEntry(key: where, value: room) in small.entries) {
    test('every object in hand, turned, moved and put down in the smallest '
        'room $where', () {
      final c = RoomController(room);
      var tooBig = 0, down = 0;
      for (final t in roomObjects) {
        for (var turn = 0; turn < 4; turn++) {
          final why = '${t.id}, turned $turn';
          c
            ..load(room)
            ..cursorX = n - 1
            ..cursorZ = n - 1
            ..hold(t.id);
          for (var i = 0; i < turn; i++) {
            c.turn(1);
          }
          sane(c, why);
          for (final (dx, dz) in const [(-9, 0), (0, -9), (9, 0), (0, 9)]) {
            c.moveCursor(dx, dz);
            sane(c, why);
          }
          final (w, dp) = c.cursorSize;
          final fits = c.check!.fits;
          expect(c.place(), fits, reason: why);
          if (fits) {
            down++;
            expect(c.design.objects, hasLength(1), reason: why);
            expect(repairRoom(c.design), c.design, reason: why);
          } else {
            expect(c.problem, isNotNull, reason: why);
            expect(c.held, isNotNull, reason: '$why: still in hand');
            expect(c.design.objects, isEmpty, reason: why);
            c.problem = null;
          }
          if (w > n || dp > n) tooBig++;
        }
      }
      expect(tooBig, greaterThan(0));
      expect(down, greaterThan(0));
    });
  }

  test(
    'a room made its smallest with an object in hand, or standing in it',
    () {
      for (final outdoor in [false, true]) {
        final big = repairRoom(
          RoomDesign(name: 'B', width: 60, depth: 60, outdoor: outdoor),
        );
        for (final t in roomObjects) {
          for (var turn = 0; turn < 2; turn++) {
            final why = '${t.id}, turned $turn, outdoor $outdoor';
            final c = RoomController(big)
              ..cursorX = 20
              ..cursorZ = 20
              ..hold(t.id);
            if (turn == 1) c.turn(1);
            void shrink() => c.set(c.design.copyWith(width: n, depth: n));
            shrink();
            expect((c.design.width, c.design.depth), (n, n), reason: why);
            expect(c.held?.type, t.id, reason: why);
            sane(c, why);
            c.undo();
            sane(c, why);

            // Standing in it: kept, or named as taken away, and back with
            // an undo.
            c
              ..drop()
              ..cursorX = 20
              ..cursorZ = 20
              ..hold(t.id);
            if (turn == 1) c.turn(1);
            if (!c.place()) continue;
            final had = c.design;
            c.notice = null;
            shrink();
            sane(c, why);
            if (c.design.objects.isEmpty) {
              expect(
                c.notice,
                contains(t.label.toLowerCase()),
                reason: '$why: said',
              );
            }
            c.undo();
            expect(c.design, had, reason: why);
          }
        }
      }
    },
  );
}
