/// The sides' and aero parts' tiles on the car's page: what the aero
/// parts are finished in (the body's paint, black plastic or the carbon
/// weave photo tile), the same with a flange's rivets on it, and a roof
/// lamp's lens (unlit). Nothing here is lettering or a badge.
library;

import '../paint/finish.dart';
import '../paint/page.dart';
import '../paint/tiles.dart';
import 'aero.dart';

/// A grey box's grey (its aero parts' paint).
const _greyBody = 0xFFB4B4B8;

/// Paints [a]'s tiles on [page]. [coat]: the body's paint (null on a
/// grey box, which has no page of its own: the mirror's glass is painted
/// too).
void paintAero(Page page, AeroSpec a, {Coat? coat}) {
  final plastic = grain('plastic'), carbon = grain('carbon');
  int fin(int x, int y) => switch (a.finish) {
    AeroFinish.paint => coat == null ? _greyBody : coat.at(x, y, 0.6),
    AeroFinish.black => plastic.tint(0xFF222327, x, y, 0.1),
    AeroFinish.carbon => carbon.tint(0xFF34373D, x, y, 0.3),
  };
  page.fill(Atlas.aero, (x, y, u, v) => fin(x, y));
  // A flange: its outer edge in shadow along the top, two rivets (a
  // bright head, its shadow under it).
  final rv = Atlas.rivet;
  page.fill(rv, (x, y, u, v) {
    final tx = x - rv.x.toInt(), ty = y - rv.y.toInt();
    final c = fin(x, y);
    if (ty == 0) return shade(c, 0.6);
    final lx = tx % 8;
    if ((lx == 3 || lx == 4) && (ty == 3 || ty == 4)) {
      return lx == 3 && ty == 3 ? 0xFFF4F6F8 : 0xFFB4BAC2;
    }
    if ((lx == 3 || lx == 4) && ty == 5) return shade(c, 0.55);
    if (lx == 5 && (ty == 4 || ty == 5)) return shade(c, 0.7);
    return c;
  });
  // A roof lamp's lens, unlit: a pale fluted glass in a dark rim, the
  // bulb's cap in its middle.
  final rl = Atlas.roofLamp;
  page.fill(rl, (x, y, u, v) {
    final tx = x - rl.x.toInt(), ty = y - rl.y.toInt();
    if (tx == 0 || ty == 0 || tx == 7 || ty == 7) return 0xFF6E747C;
    if ((tx == 3 || tx == 4) && (ty == 3 || ty == 4)) return 0xFFFFFFFF;
    var c = tx.isEven ? 0xFFDCE2E8 : 0xFFC2CAD2;
    if (ty > 4) c = shade(c, 0.9);
    return c;
  });
  if (coat == null) {
    page.fill(Atlas.mirror, (x, y, u, v) => mix(0xFFC4D8E4, 0xFF7890A4, v));
  }
}
