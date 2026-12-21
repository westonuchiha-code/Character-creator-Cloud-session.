// Where a rider stands (stance.dart): every deck shape is in one stance
// class, its decks' bolts within stanceClassSpread of each other, a
// stance that fits every one of them; each deck's foot zones run from
// its bolts inward (on a short deck a few centimetres, on a long one to
// a 0.30 m stance), and its .glb says both.
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:ride_kit/ride_kit.dart';

ItemDesign _deck(String shape) => skateboardType.start.copyWith(
  parts: {...skateboardType.start.parts, 'shape': shape},
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every deck is in one stance class that fits it', () {
    for (final s in deckShapes) {
      // (On wheels; on snow every shape is in each bound class.)
      final inClasses = rideStances.where(
        (c) => !c.bound && c.shapes.contains(s.id),
      );
      expect(inClasses, hasLength(1), reason: s.id);
      final c = inClasses.single;
      final base = deckWheelbase(s);
      expect(c.widest, lessThanOrEqualTo(base + 1e-9), reason: s.id);
      expect(base - c.widest, lessThanOrEqualTo(stanceClassSpread + 1e-9));
      expect(
        c.narrowest,
        greaterThanOrEqualTo(base - 2 * footZoneDepth(base) - 1e-9),
      );
      expect(c.narrowest, lessThanOrEqualTo(c.widest));
      expect(c.popDegrees, inInclusiveRange(10, 40), reason: s.id);
    }
    // A long deck lets a small rider stand inside its bolts.
    final long = stanceOfShape('longboard');
    expect(long.stanceFor(0.25), closeTo(minStance, 1e-9));
    expect(long.stanceFor(0.5), 0.5);
  });

  test('foot zones run from the bolts inward, and the .glb says so', () {
    for (final s in deckShapes) {
      final m = buildRideModel(_deck(s.id));
      final a = m.attach;
      expect(a.frontInner.x, lessThan(a.frontFoot.x), reason: s.id);
      expect(a.backInner.x, greaterThan(a.backFoot.x), reason: s.id);
      expect(a.frontInner.x, greaterThan(a.backInner.x), reason: s.id);
      expect(a.stance, stanceOfShape(s.id).id);
      final glb = exportRideGlb(m);
      final len = ByteData.sublistView(glb).getUint32(12, Endian.little);
      final extras =
          (jsonDecode(utf8.decode(glb.sublist(20, 20 + len))) as Map)['extras']
              as Map;
      expect(extras['stance'], a.stance);
      // (the look's numbers, so a game can match them)
      expect((extras['render'] as Map?)?['textureFilter'], isNotNull);
      final zones = extras['footZones'] as Map;
      // [outer (the bolts), inner], turned as every point in the file.
      expect((zones['front'] as List).first, extras['frontFoot']);
      expect((zones['back'] as List).first, extras['backFoot']);
      expect((zones['front'] as List).last, hasLength(3));
    }
  });
}
