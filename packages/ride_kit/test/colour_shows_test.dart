// A colour is offered only where it shows: changing any one of a board's
// colours on offer changes its picture (steel wheels have no cores, the
// old kinds' bearings no shields, a snowboard no deck bolts).
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ride_kit/ride_kit.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  List<int> paint(ItemDesign d) => buildRideModel(d, FacetLook.r480).page;

  test('wheel, bearing and bolt colours on offer all show', () {
    final base = RideKit.repair(skateboardType.start);
    for (final (parts, compound) in [
      for (final w in ['street', 'cruiser', 'rollerSkate', 'conical'])
        ({'wheels': w}, 'hard'),
      ({'wheels': 'street'}, 'steel'),
      ({'rideOn': 'snow'}, 'hard'),
    ]) {
      final d = RideKit.repair(
        base.copyWith(
          parts: {...base.parts, ...parts},
          materials: {...base.materials, 'wheels': compound},
        ),
      );
      final was = paint(d);
      for (final id in ['wheel', 'core', 'bearing', 'bolt']) {
        final ch = skateboardType.channels.firstWhere((c) => c.id == id);
        final now = paint(
          d.copyWith(colors: {...d.colors, id: ch.valueIn(d) ^ 0x7F7F7F}),
        );
        var same = true;
        for (var i = 0; i < was.length && same; i++) {
          same = was[i] == now[i];
        }
        expect(
          ch.when?.call(d) ?? true,
          !same,
          reason: '$id on $parts, $compound wheels',
        );
      }
    }
  });
}
