// The bakery (bakery_objects.dart): each model builds, stands on the
// floor at its true size, stays low-poly, and only the ones made in
// flavours have colourways.
import 'package:engine3d/flush_check.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

/// Each model's true size: its longest and shortest side across, and
/// its height (metres), give or take 8 mm (turned a little on its spot).
const _sizes = {
  'bkCurryBread': (0.12, 0.08, 0.046),
  'bkSausageDanish': (0.13, 0.064, 0.042),
  'bkCheeseBun': (0.096, 0.096, 0.044),
  'bkAnpan': (0.092, 0.092, 0.04),
  'bkCreamPan': (0.11, 0.055, 0.052),
  'bkMelonPan': (0.1, 0.1, 0.043),
  'bkBrioche': (0.082, 0.082, 0.049),
  'bkSugarRoll': (0.14, 0.07, 0.048),
  'bkFlourBun': (0.096, 0.096, 0.036),
  'bkButterRoll': (0.095, 0.05, 0.038),
  'bkScone': (0.08, 0.08, 0.048),
  'bkCroissant': (0.15, 0.072, 0.052),
  'bkTwinCroissant': (0.135, 0.13, 0.05),
  'bkTwist': (0.17, 0.05, 0.04),
  'bkCustardDanish': (0.09, 0.09, 0.033),
  'bkKouignAmann': (0.092, 0.092, 0.065),
  'bkPoundCake': (0.18, 0.085, 0.079),
  'bkCitrusLoaf': (0.082, 0.082, 0.075),
  'bkCrepeSlice': (0.11, 0.075, 0.06),
  'bkFruitSando': (0.1, 0.048, 0.056),
  'bkButterBun': (0.092, 0.092, 0.067),
  'bkBasket': (0.368, 0.268, 0.092),
  'bkTray': (0.34, 0.25, 0.02),
  'bkRack': (0.4, 0.3, 0.0225),
  'bkPriceTag': (0.07, 0.025, 0.092),
};
const _tol = 0.008;

/// The ones a bakery makes in flavours (and the price card's colours).
const _flavoured = {
  'bkAnpan',
  'bkCreamPan',
  'bkMelonPan',
  'bkCrepeSlice',
  'bkFruitSando',
  'bkButterBun',
  'bkPriceTag',
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('every bakery model is in the catalogue and builds', () {
    expect(bakeryObjects.length, _sizes.length);
    for (final t in bakeryObjects) {
      expect(roomObjectType(t.id), same(t));
      expect(t.small, isTrue);
      expect(objectNode(t).children, isNotEmpty, reason: t.id);
    }
  });

  test('each stands on the floor at its true size', () {
    for (final t in bakeryObjects) {
      final b = visibleBounds(objectNode(t))!;
      final (long, short, h) = _sizes[t.id]!;
      final bw = b[3] - b[0], bd = b[5] - b[2];
      final big = bw > bd ? bw : bd, small = bw > bd ? bd : bw;
      expect(b[1], closeTo(0, 1e-4), reason: '${t.id} rests on y = 0');
      expect(b[4], closeTo(h, _tol / 2), reason: '${t.id} height');
      expect(big, inInclusiveRange(long - _tol, long + short), reason: t.id);
      expect(small, greaterThan(short - _tol), reason: t.id);
    }
  });

  test('flavours as colourways, the rest their own colours', () {
    for (final t in bakeryObjects) {
      final ways = colourwaysOf(t);
      expect(
        ways.length,
        _flavoured.contains(t.id) ? greaterThan(3) : 1,
        reason: t.id,
      );
    }
    expect(
      [for (final w in colourwaysOf(roomObjectType('bkCrepeSlice')!)) w.id],
      ['original', 'chocolate', 'matcha', 'mango', 'ube'],
    );
  });

  test('they stay low-poly', () {
    for (final t in bakeryObjects) {
      var tris = 0;
      for (final p in t.shape().parts) {
        tris += p.mesh.triangleCount;
      }
      // ignore: avoid_print
      print('${t.id}: $tris triangles, ${t.height} m tall');
      expect(tris, lessThan(2000), reason: t.id);
    }
  });
}
