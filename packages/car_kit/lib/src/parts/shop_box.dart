/// The shop box (the owner's Japan photos, a kei truck with a mobile
/// shop's box on its bed): a tall box standing on the bed's sides, its
/// front reaching forward over the cab's roof, a big hatch in its kerb
/// side that lifts up on its top edge, a rolled awning's case over the
/// hatch, a stripe along its foot. A fill of the back ([BackFit.shopBox]),
/// made from the bed and the roof as the body's mounts give them, so it
/// goes on any body with an open bed. In the 'back2' colour (the box),
/// the 'back' colour (the hatch's panel, the lining inside) and the
/// accent (the stripe). Empty inside: what a shop sells is the game's.
/// No lettering, no marks.
///
/// On a body with no open bed it is a box back (the owner's delivery
/// and ice cream vans, photos 88, 91, 94, 97): it stands on the body's
/// belt from behind the front seats to the tail, as wide as the body,
/// everything of the body above the belt in there cut away. On the cars
/// and vans with room behind the seats it reaches out over the cab's
/// roof as on the truck; on the two-seaters (whose doors open up into
/// the roof) it is the rear-deck version, behind the cabin.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import '../design.dart';
import '../geometry.dart';
import '../model.dart';
import '../mounts.dart';
import '../paint/cabin_page.dart';
import '../paint/tiles.dart';
import 'back_fit.dart';

/// The hatch as a part that opens ([CarMover.id], its node in the
/// .glb).
const shopHatchId = 'box.hatch';

/// How far the hatch lifts (radians): up to a roof over the counter.
const shopHatchOpen = 82 * math.pi / 180;

/// How thick the box's walls are, how tall it stands over the cab's
/// roof, and how far its floor over the cab clears the roof.
/// The shop box's damage part (damage/damage.dart): its walls, hatch,
/// awning and doors, whatever they are drawn from.
const shopBoxPart = 'shopBox';

/// Whether [d] has a shop box to damage.
bool hasShopBox(CarDesign d) => BackFit.of(d) == BackFit.shopBox;

/// Whether the piece called [name] is the shop box's.
bool isShopBoxPiece(String name) => name.startsWith('back.box.');

/// How far a box back's rear doors swing open (radians).
const shopDoorOpen = 3.4;

const shopBoxWall = 0.03, shopBoxOverRoof = 0.5, shopBoxRoofGap = 0.025;

/// The box's shape on a body: where it stands and its hatch.
class ShopBoxPlan {
  const ShopBoxPlan({
    required this.rear,
    required this.front,
    required this.nose,
    required this.half,
    required this.foot,
    required this.shelf,
    required this.top,
    required this.side,
    required this.hatch,
    this.onBelt = false,
  });

  /// A box back on a body with no open bed: it stands on the belt and
  /// the body above the belt inside it is cut away ([cutsBody]).
  final bool onBelt;

  /// What the box back takes of the body: behind [front] (above 0:
  /// behind it) and over the belt (above 0: over it), car space at the
  /// stock ride height.
  double behind(double x) => onBelt ? front - x : -1;
  double over(double y) => y - foot;

  /// The box's own floor inside (a box back's: over the belt).
  double get floor => foot + shopBoxWall;

  /// Its back, its front behind the cab and the front of the part over
  /// the cab (x); its half width.
  final double rear, front, nose, half;

  /// Its foot on the bed's sides, the floor of the part over the cab
  /// and its top (y).
  final double foot, shelf, top;

  /// The side the hatch is on: the kerb's (-1 left, 1 right), away from
  /// the driver.
  final double side;

  /// The hatch's opening: from, to along the car; its sill, its top.
  final (double x0, double x1, double y0, double y1) hatch;

  /// The room inside (car space, as the body has it): what a game may
  /// fill.
  List<double> inside(double floor) => [
    rear + shopBoxWall,
    floor,
    -(half - shopBoxWall),
    front - shopBoxWall,
    top - shopBoxWall,
    half - shopBoxWall,
  ];

  /// The plan on a body with [m] (null: no open bed, or no roof to reach
  /// over).
  static ShopBoxPlan? of(CarMounts m) {
    final r = bedBack(m);
    final roof = m.find(MountKind.roof);
    if (roof is! PanelMount) return null;
    if (r == null) return _onBelt(m, roof);
    var roofTop = -double.infinity, roofFront = -double.infinity;
    for (final p in roof.outline) {
      roofTop = math.max(roofTop, p.y);
      roofFront = math.max(roofFront, p.x);
    }
    roofTop += roof.crownAt(0);
    final rear = r.rear - 0.06, front = r.front + 0.008;
    final foot = r.wall + 0.004;
    final shelf = math.max(roofTop, r.guard?.$2 ?? 0) + shopBoxRoofGap;
    final top = shelf + shopBoxOverRoof;
    return ShopBoxPlan(
      rear: rear,
      front: front,
      nose: math.max(front + 0.2, roofFront - 0.03),
      half: r.half + 0.055,
      foot: foot,
      shelf: shelf,
      top: top,
      side: -m.cabin.driverSide.sign,
      hatch: (rear + 0.14, front - 0.14, foot + 0.24, top - 0.24),
    );
  }

  /// A box back on [m]'s belt (no open bed).
  static ShopBoxPlan? _onBelt(CarMounts m, PanelMount roof) {
    final bumper = m.find(MountKind.bumperR);
    if (bumper is! BumperMount) return null;
    final c = m.cabin;
    var roofTop = -double.infinity, roofFront = -double.infinity;
    for (final p in roof.outline) {
      roofTop = math.max(roofTop, p.y);
      roofFront = math.max(roofFront, p.x);
    }
    roofTop += roof.crownAt(0);
    var rear = double.infinity, half = 0.0;
    for (final p in bumper.line) {
      rear = math.min(rear, p.x + 0.04);
      half = math.max(half, p.z.abs());
    }
    // (Out over the cab where there is room behind the seats; on a
    // two-seater, behind the cabin.)
    final over = cabinBack(c) != null;
    // (Behind the front doors: from the back edge of the foremost.)
    var front = c.rearX - 0.04;
    var doorFront = -double.infinity;
    for (final d in m.of(MountKind.door)) {
      if (d is! DoorMount || d.side != CarSide.right) continue;
      if (d.hingeFrom.x <= doorFront) continue;
      doorFront = d.hingeFrom.x;
      front = d.cut.map((p) => p.x).reduce(math.min) - 0.01;
    }
    final foot = c.sideY + 0.004;
    final top = over
        ? roofTop + shopBoxRoofGap + shopBoxOverRoof
        : roofTop + 0.3;
    // (Its hatch over the stripe at its foot; under a low top, close
    // to it.)
    final edge = over ? 0.24 : 0.12;
    return ShopBoxPlan(
      rear: rear,
      front: front,
      nose: over ? math.max(front + 0.2, roofFront - 0.03) : front,
      half: half + 0.025,
      foot: foot,
      shelf: over ? roofTop + shopBoxRoofGap : top,
      top: top,
      side: -c.driverSide.sign,
      hatch: (rear + 0.14, front - 0.14, foot + 0.24, top - edge),
      onBelt: true,
    );
  }
}

/// The shop box's tiles on the cabin page.
abstract final class ShopAtlas {
  /// The box's sheet (the 'back2' colour): one smooth sheet a wall,
  /// laid whole over it (its only seams are the box's own edges).
  static const panel = Tex(144, 112, 32, 16);

  /// The hatch's panel (the 'back' colour) in a bright frame, two
  /// latches at its foot.
  static const hatch = Tex(176, 112, 32, 16);

  /// The stripe (the accent), the awning's case, the lining inside.
  static const stripe = Tex(208, 112, 16, 8);
  static const awning = Tex(208, 120, 16, 8);
  static const lining = Tex(224, 112, 16, 16);
}

/// Paints the shop box's tiles on [page].
void paintShopBox(
  CabinPage page, {
  required int box,
  required int panel,
  required int stripe,
}) {
  final enamel = grain('enamel'), chrome = grain('chrome');
  final board = grain('board'), vinyl = grain('vinyl');
  page.fill(ShopAtlas.panel, (x, y, tx, ty) {
    // (Smooth paint: a soft sheen down the sheet, no seams.)
    return shade(enamel.tint(box, x, y, 0.03), 1.03 - 0.05 * ty / 15);
  });
  const frame = 0xFFC2C6CC;
  page.fill(ShopAtlas.hatch, (x, y, tx, ty) {
    if (tx == 0 || tx == 31 || ty == 0 || ty == 15) {
      return chrome.tint(frame, x, y, 0.1);
    }
    final c = enamel.tint(panel, x, y, 0.08);
    // Two latches at its foot, a pressed line across its middle.
    if (ty >= 13 && (tx == 7 || tx == 8 || tx == 23 || tx == 24)) {
      return ty == 13 ? 0xFF2A2C30 : chrome.tint(frame, x, y, 0.1);
    }
    if (ty == 7) return shade(c, 0.84);
    if (ty == 8) return shade(c, 1.12);
    if (tx == 1 || ty == 1) return shade(c, 0.8);
    return c;
  });
  page.fill(ShopAtlas.stripe, (x, y, tx, ty) {
    final c = enamel.tint(stripe, x, y, 0.06);
    return ty == 0 || ty == 7 ? shade(c, 0.78) : c;
  });
  page.fill(ShopAtlas.awning, (x, y, tx, ty) {
    // A rolled sheet in its case: dark, a bright end cap each end.
    if (tx == 0 || tx == 15) return chrome.tint(0xFF9A9EA6, x, y, 0.1);
    final c = vinyl.tint(0xFF34363C, x, y, 0.1);
    return ty == 1 ? shade(c, 1.5) : (ty >= 6 ? shade(c, 0.75) : c);
  });
  page.fill(ShopAtlas.lining, (x, y, tx, ty) {
    final c = board.tint(mix(panel, 0xFFE8E4DA, 0.72), x, y, 0.08);
    return tx == 0 ? shade(c, 0.82) : c;
  });
}

/// The shop box on a body with [m]: its pieces (skinned from the cabin
/// page) and its hatch as a part that opens. Empty: no bed to stand on.
(List<CarPiece>, List<CarMover>) buildShopBox(CarMounts m) {
  final p = ShopBoxPlan.of(m);
  if (p == null) return (const [], const []);
  final shell = Facets(page: cabinTexels.toDouble());
  final inner = Facets(page: cabinTexels.toDouble());
  final door = Facets(page: cabinTexels.toDouble());
  final roll = Facets(page: cabinTexels.toDouble());
  // (Set below, once the box's size is known: one sheet a wall.)
  late final Cover sheet, sheetAcross, sheetLevel;
  const stripe = Fitted(ShopAtlas.stripe, density: 50);
  const lining = Fitted(ShopAtlas.lining, density: 40);
  const t = shopBoxWall;
  final xr = p.rear, xf = p.front, xn = p.nose, zo = p.half;
  final y0 = p.foot, ys = p.shelf, y1 = p.top;
  final (hx0, hx1, hy0, hy1) = p.hatch;
  const tile = ShopAtlas.panel;
  sheet = Mapped(
    (q) => tile.at((q.x - xr) / (xn - xr), (y1 - q.y) / (y1 - y0)),
  );
  sheetAcross = Mapped(
    (q) => tile.at((q.z + zo) / (2 * zo), (y1 - q.y) / (y1 - y0)),
  );
  sheetLevel = Mapped(
    (q) => tile.at((q.x - xr) / (xn - xr), (q.z + zo) / (2 * zo)),
  );
  // The stripe: along the foot of the sides and the back.
  final sa = y0 + 0.09, sb = y0 + 0.15;

  // A rectangle of a wall standing at [z] (a side) from ([xa], [ya]) to
  // ([xb], [yb]).
  void side(
    Facets f,
    double z,
    double xa,
    double xb,
    double ya,
    double yb,
    Cover cover,
    double way,
  ) {
    if (xb - xa < 1e-6 || yb - ya < 1e-6) return;
    f.quad(
      Vector3(xa, ya, z),
      Vector3(xb, ya, z),
      Vector3(xb, yb, z),
      Vector3(xa, yb, z),
      cover,
      toward: Vector3(0, 0, way),
    );
  }

  // A rectangle of a wall standing at [x] (the back, a front).
  void cross(
    Facets f,
    double x,
    double za,
    double zb,
    double ya,
    double yb,
    Cover cover,
    double way,
  ) {
    if (yb - ya < 1e-6) return;
    f.quad(
      Vector3(x, ya, za),
      Vector3(x, ya, zb),
      Vector3(x, yb, zb),
      Vector3(x, yb, za),
      cover,
      toward: Vector3(way, 0, 0),
    );
  }

  // A level rectangle at [y] (the top, the floor over the cab).
  void level(
    Facets f,
    double y,
    double xa,
    double xb,
    double z,
    Cover cover,
    double way,
  ) {
    f.quad(
      Vector3(xa, y, -z),
      Vector3(xb, y, -z),
      Vector3(xb, y, z),
      Vector3(xa, y, z),
      cover,
      toward: Vector3(0, way, 0),
    );
  }

  // --- Outside ---------------------------------------------------------
  for (final k in [1.0, -1.0]) {
    final z = k * zo;
    side(shell, z, xr, xf, y0, sa, sheet, k);
    side(shell, z, xr, xf, sa, sb, stripe, k);
    if (k == p.side) {
      // Round the hatch's opening.
      side(shell, z, xr, xf, sb, hy0, sheet, k);
      side(shell, z, xr, hx0, hy0, hy1, sheet, k);
      side(shell, z, hx1, xf, hy0, hy1, sheet, k);
      side(shell, z, xr, xf, hy1, y1, sheet, k);
    } else {
      side(shell, z, xr, xf, sb, y1, sheet, k);
    }
    // Over the cab.
    side(shell, z, xf, xn, ys, y1, sheet, k);
  }
  cross(shell, xr, -zo, zo, y0, sa, sheetAcross, -1);
  cross(shell, xr, -zo, zo, sa, sb, stripe, -1);
  // (Its double doors' opening in the back wall.)
  final dz = zo - 0.04, by0 = sb + 0.02, by1 = y1 - 0.05;
  cross(shell, xr, -zo, zo, sb, by0, sheetAcross, -1);
  cross(shell, xr, -zo, zo, by1, y1, sheetAcross, -1);
  cross(shell, xr, -zo, -dz, by0, by1, sheetAcross, -1);
  cross(shell, xr, dz, zo, by0, by1, sheetAcross, -1);
  cross(shell, xf, -zo, zo, y0, ys, sheetAcross, 1);
  cross(shell, xn, -zo, zo, ys, y1, sheetAcross, 1);
  final nosed = xn - xf > 1e-6;
  if (nosed) level(shell, ys, xf, xn, zo, sheetLevel, -1);
  level(shell, y1, xr, xn, zo, sheetLevel, 1);
  // (A box back: closed underneath, where it stands out over the body.)
  if (p.onBelt) level(shell, y0, xr, xf, zo, sheetLevel, -1);

  // --- Inside (seen through the open hatch) ------------------------------
  final zi = zo - t;
  final far = -p.side * zi;
  side(inner, far, xr + t, xf - t, y0, y1 - t, lining, p.side);
  if (nosed) {
    side(inner, far, xf - t, xn - t, ys + t, y1 - t, lining, p.side);
  }
  // (The hatch's own wall inside: beside and over the opening.)
  final near = p.side * zi;
  side(inner, near, xr + t, hx0, y0, y1 - t, lining, -p.side);
  side(inner, near, hx1, xf - t, y0, y1 - t, lining, -p.side);
  side(inner, near, hx0, hx1, y0, hy0, lining, -p.side);
  side(inner, near, hx0, hx1, hy1, y1 - t, lining, -p.side);
  if (nosed) {
    side(inner, near, xf - t, xn - t, ys + t, y1 - t, lining, -p.side);
  }
  {
    cross(inner, xr + t, -zi, zi, y0, by0, lining, 1);
    cross(inner, xr + t, -zi, zi, by1, y1 - t, lining, 1);
    cross(inner, xr + t, -zi, -dz, by0, by1, lining, 1);
    cross(inner, xr + t, dz, zi, by0, by1, lining, 1);
    // The opening's edges, through the wall.
    for (final (a, b, way) in [
      (Vector3(0, by0, -dz), Vector3(0, by0, dz), Vector3(0, 1, 0)),
      (Vector3(0, by1, -dz), Vector3(0, by1, dz), Vector3(0, -1, 0)),
      (Vector3(0, by0, -dz), Vector3(0, by1, -dz), Vector3(0, 0, 1)),
      (Vector3(0, by0, dz), Vector3(0, by1, dz), Vector3(0, 0, -1)),
    ]) {
      inner.face(
        [
          Vector3(xr, a.y, a.z),
          Vector3(xr, b.y, b.z),
          Vector3(xr + t, b.y, b.z),
          Vector3(xr + t, a.y, a.z),
        ],
        const Fitted(CabinAtlas.chrome),
        toward: way,
      );
    }
  }
  cross(inner, xf - t, -zi, zi, y0, nosed ? ys + t : y1 - t, lining, -1);
  if (nosed) {
    cross(inner, xn - t, -zi, zi, ys + t, y1 - t, lining, -1);
    level(inner, ys + t, xf - t, xn - t, zi, lining, 1);
  }
  level(inner, y1 - t, xr + t, xn - t, zi, lining, -1);
  // (A box back's own floor, over the belt.)
  if (p.onBelt) level(inner, p.floor, xr + t, xf - t, zi, lining, 1);
  // The opening's edges, through the wall.
  final za = p.side * zo, zb = p.side * zi;
  void jamb(Vector3 a, Vector3 b, Vector3 way) => inner.face(
    [
      Vector3(a.x, a.y, za),
      Vector3(b.x, b.y, za),
      Vector3(b.x, b.y, zb),
      Vector3(a.x, a.y, zb),
    ],
    const Fitted(CabinAtlas.chrome),
    toward: way,
  );
  jamb(Vector3(hx0, hy0, 0), Vector3(hx1, hy0, 0), Vector3(0, 1, 0));
  jamb(Vector3(hx0, hy1, 0), Vector3(hx1, hy1, 0), Vector3(0, -1, 0));
  jamb(Vector3(hx0, hy0, 0), Vector3(hx0, hy1, 0), Vector3(1, 0, 0));
  jamb(Vector3(hx1, hy0, 0), Vector3(hx1, hy1, 0), Vector3(-1, 0, 0));

  // --- The hatch: in its opening, hung on its top edge -------------------
  const gap = shutGap, thick = 0.02;
  final dx0 = hx0 + gap, dx1 = hx1 - gap, dy0 = hy0 + gap, dy1 = hy1 - gap;
  final zd = p.side * (zo - thick);
  // (Its face shows its tile whole: its first edge the top, left to
  // right seen from outside.)
  final (la, lb) = p.side > 0 ? (dx0, dx1) : (dx1, dx0);
  door.face(
    [
      Vector3(la, dy1, za),
      Vector3(lb, dy1, za),
      Vector3(lb, dy0, za),
      Vector3(la, dy0, za),
    ],
    const Whole(ShopAtlas.hatch),
    toward: Vector3(0, 0, p.side),
  );
  side(door, zd, dx0, dx1, dy0, dy1, lining, -p.side);
  void edge(Vector3 a, Vector3 b, Vector3 way) => door.face(
    [
      Vector3(a.x, a.y, za),
      Vector3(b.x, b.y, za),
      Vector3(b.x, b.y, zd),
      Vector3(a.x, a.y, zd),
    ],
    const Fitted(CabinAtlas.chrome),
    toward: way,
  );
  edge(Vector3(dx0, dy0, 0), Vector3(dx1, dy0, 0), Vector3(0, -1, 0));
  edge(Vector3(dx0, dy1, 0), Vector3(dx1, dy1, 0), Vector3(0, 1, 0));
  edge(Vector3(dx0, dy0, 0), Vector3(dx0, dy1, 0), Vector3(-1, 0, 0));
  edge(Vector3(dx1, dy0, 0), Vector3(dx1, dy1, 0), Vector3(1, 0, 0));

  // --- The awning's case over the hatch -----------------------------------
  const rh = 0.045, rd = 0.075;
  final ry = hy1 + 0.035 + rh;
  final ring = [
    (0.0, -rh),
    (rd * 0.7, -rh),
    (rd, 0.0),
    (rd * 0.7, rh),
    (0.0, rh),
  ];
  List<Vector3> at(double x) => [
    for (final (out, up) in ring)
      Vector3(x, ry + up, p.side * (zo + flushGap + out)),
  ];
  final ra = at(hx0 - 0.02), rb = at(hx1 + 0.02);
  for (var i = 0; i + 1 < ring.length; i++) {
    final mid = (ra[i] + ra[i + 1]) / 2.0 - Vector3(ra[i].x, ry, p.side * zo);
    roll.quad(
      ra[i],
      rb[i],
      rb[i + 1],
      ra[i + 1],
      const Whole(ShopAtlas.awning),
      toward: mid,
      slab: 9,
    );
  }
  roll.face(ra, const Fitted(CabinAtlas.chrome), toward: Vector3(-1, 0, 0));
  roll.face(rb, const Fitted(CabinAtlas.chrome), toward: Vector3(1, 0, 0));

  final pivot = Vector3((hx0 + hx1) / 2, dy1, za);
  Mesh about(Facets f) {
    final mesh = f.build();
    final v = mesh.positions;
    for (var i = 0; i < v.length; i += 3) {
      v[i] -= pivot.x;
      v[i + 1] -= pivot.y;
      v[i + 2] -= pivot.z;
    }
    return mesh;
  }

  // --- The double doors at its back, hung on its rear corners -----------
  // (Photo 97: two tall doors, a latch where they meet.)
  final doors = <CarPiece>[];
  final doorMovers = <CarMover>[];
  {
    const thick = 0.016;
    final xo = xr - thick;
    for (final k in [1.0, -1.0]) {
      final f = Facets(page: cabinTexels.toDouble());
      // (Out to the box's corner: hung there, each swings right round
      // to stand out from the side.)
      final zEdge = k * (zo + 0.004), zMid = k * shutGap;
      final (za, zb) = k > 0 ? (zEdge, zMid) : (zMid, zEdge);
      // (Its face shows the panel tile whole: top first, left to right
      // seen from behind.)
      f.face(
        [
          Vector3(xo, by1, za),
          Vector3(xo, by1, zb),
          Vector3(xo, by0, zb),
          Vector3(xo, by0, za),
        ],
        const Whole(ShopAtlas.hatch),
        toward: Vector3(-1, 0, 0),
      );
      // (Its inside, lined: seen when it stands open.)
      f.face(
        [
          Vector3(xr - 0.004, by1, zb),
          Vector3(xr - 0.004, by1, za),
          Vector3(xr - 0.004, by0, za),
          Vector3(xr - 0.004, by0, zb),
        ],
        lining,
        toward: Vector3(1, 0, 0),
      );
      void rim(Vector3 a, Vector3 b, Vector3 way) => f.face(
        [
          Vector3(xo, a.y, a.z),
          Vector3(xo, b.y, b.z),
          Vector3(xr, b.y, b.z),
          Vector3(xr, a.y, a.z),
        ],
        const Fitted(CabinAtlas.chrome),
        toward: way,
      );
      rim(Vector3(0, by0, za), Vector3(0, by0, zb), Vector3(0, -1, 0));
      rim(Vector3(0, by1, za), Vector3(0, by1, zb), Vector3(0, 1, 0));
      rim(Vector3(0, by0, zEdge), Vector3(0, by1, zEdge), Vector3(0, 0, k));
      rim(Vector3(0, by0, zMid), Vector3(0, by1, zMid), Vector3(0, 0, -k));
      final id = 'box.door.${k > 0 ? 'right' : 'left'}';
      final hinge = Vector3(xo, (by0 + by1) / 2, zEdge);
      final mesh = f.build();
      final v = mesh.positions;
      for (var i = 0; i < v.length; i += 3) {
        v[i] -= hinge.x;
        v[i + 1] -= hinge.y;
        v[i + 2] -= hinge.z;
      }
      doors.add(
        CarPiece('back.$id', mesh, position: hinge, cabin: true, mover: id),
      );
      // (Each swings out about its outer edge, back along the box's side.)
      doorMovers.add(CarMover(id, hinge, Vector3(0, k, 0), shopDoorOpen));
    }
  }

  return (
    [
      CarPiece('back.box.shell', shell.build(), cabin: true),
      CarPiece('back.box.inside', inner.build(), cabin: true),
      CarPiece(
        'back.$shopHatchId',
        about(door),
        position: pivot,
        cabin: true,
        mover: shopHatchId,
      ),
      CarPiece('back.box.awning', roll.build(), cabin: true, extra: true),
      ...doors,
    ],
    [
      // (It lifts outwards: about the car's length, turned to its side.)
      CarMover(shopHatchId, pivot, Vector3(-p.side, 0, 0), shopHatchOpen),
      ...doorMovers,
    ],
  );
}

/// What a game needs to know of the shop box built on [m] (JSON; null:
/// none): its hatch (the node that opens, which side it is on, its
/// states), the opening and the room inside (car space at the stock
/// ride height: its floor is the bed's; `back.box` is what the box
/// itself builds, standing on the bed's walls).
Map<String, Object?>? shopBoxGameData(CarMounts m) {
  final p = ShopBoxPlan.of(m);
  if (p == null) return null;
  final (hx0, hx1, hy0, hy1) = p.hatch;
  final z = p.side * p.half;
  final room = p.inside(bedBack(m)?.floor ?? p.floor);
  return {
    'hatch': {
      'node': shopHatchId,
      'side': p.side < 0 ? 'left' : 'right',
      // (Shut in the file; open: turned about its node's 'axis' by its
      // 'openAngle'. Anything between is the game's.)
      'states': ['shut', 'open'],
      'state': 'shut',
      'openAngle': shopHatchOpen,
      'opening': {
        'min': [hx0, hy0, z],
        'max': [hx1, hy1, z],
      },
    },
    'inside': {
      'min': [room[0], room[1], room[2]],
      'max': [room[3], room[4], room[5]],
    },
    // (A box back: on the belt; what of the body was in 'cut' (behind
    // the front doors, above the belt) is cut away; its rear doors stand
    // on its back.)
    'on': p.onBelt ? 'belt' : 'bed',
    'doors': {
      'nodes': ['box.door.right', 'box.door.left'],
      'states': ['shut', 'open'],
      'state': 'shut',
      'openAngle': shopDoorOpen,
    },
    if (p.onBelt)
      'cut': {
        'min': [p.rear, p.foot, -p.half],
        'max': [p.front, p.top, p.half],
      },
  };
}
