// The toaster (hmToaster) in a room's exported file: its toast down,
// popped up and taken out, each look's own parts there to switch to
// (EXPORTS.md, "Room object states").
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

void main() {
  test('the toaster exports its toast down, popped up and taken out', () {
    final t = roomObjectType('hmToaster')!;
    expect(t.small, isTrue);
    expect(colourwaysOf(t).length, greaterThanOrEqualTo(4));
    for (final (state, shown) in [
      (<String, Object?>{}, 0),
      (<String, Object?>{'alt': true}, 1),
      (<String, Object?>{'look': 1}, 2),
    ]) {
      final (d, why) = placeObject(
        const RoomDesign(name: 'Kitchen', width: 6, depth: 6),
        'hmToaster',
        2,
        2,
        0,
        id: 't',
        state: state,
      );
      expect(d, isNotNull, reason: '$why');
      final j = glbJson(exportRoomGlb(d!));
      final nodes = (j['nodes'] as List).cast<Map>();
      final tops = <int, double>{};
      double top(Map n) {
        var y = 0.0;
        if (n['mesh'] case final int m) {
          for (final p in (j['meshes'] as List)[m]['primitives'] as List) {
            final a = ((p as Map)['attributes'] as Map)['POSITION'] as int;
            final max = (j['accessors'] as List)[a]['max'] as List;
            final v = (max[1] as num).toDouble();
            if (v > y) y = v;
          }
        }
        for (final c in (n['children'] as List? ?? const []).cast<int>()) {
          final v = top(nodes[c]);
          if (v > y) y = v;
        }
        return y;
      }

      for (var l = 0; l < 3; l++) {
        final n = nodes.firstWhere((n) => n['name'] == 't_look_$l');
        final v = (n['extensions'] as Map?)?['KHR_node_visibility'] as Map?;
        expect(v?['visible'] != false, l == shown, reason: 'look $l, $state');
        tops[l] = top(n);
      }
      // The slices: their crusts at the slots, well out, not there.
      expect(tops[0], closeTo(0.198, 0.004));
      expect(tops[1], closeTo(0.24, 0.004));
      expect(tops[2], lessThan(0.192));
    }
  });
}
