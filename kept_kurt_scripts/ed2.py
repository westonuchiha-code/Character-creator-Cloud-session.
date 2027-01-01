p='packages/character_kit/lib/src/facet/weapons_vape.dart'; s=open(p).read()
i=s.index("  var dx = 0.0, dy = 0.0;\n  if (pts.isNotEmpty) {"); j=s.index("  final move = turned(Vector3(dx, dy, 0), -swordSeat);")
s=s[:i]+"  final (dx, dy) = cupRest(pts);\n"+s[j:]
i=s.index("/// The hands a wand is seated for:"); j=s.index("/// Lays the wand built as [m]")
s=s[:i]+s[j:]
open(p,'w').write(s)
p='packages/character_kit/lib/src/facet/weapons.dart'; s=open(p).read()
s=s.replace("""/// Where a shield's strap sits on""","""/// The hands [cupRest] seats a thing for: as long for their width as the
/// slimmest and the broadest figures' (gear is made for a hand 10.5 cm
/// wide, [weaponScale]).
const _cupHands = [1.18 * 0.105, 1.76 * 0.105];

/// Where a thing held in the cup hand (`HandShape.cup`), running straight
/// along its C, comes to rest: [section] is its outline seen along the C
/// (x out of the palm, y up to the wrist, metres for a hand 10.5 cm wide),
/// and what is given back is how far it goes from the point a fist closes
/// round (`fistGrip`; the `grip_R` node): down and in until it lies on two
/// of the C's faces (the palm, the fingers, the tips: `cupInside`) and
/// stands through none of them, on any figure's hand.
(double, double) cupRest(Iterable<(double, double)> section) {
  if (section.isEmpty) return (0, 0);
  // Each face of the C: how far the thing must go off it.
  final off = [
    for (final len in _cupHands)
      for (final (nx, ny, c) in cupInside(len, 0.105))
        (
          nx,
          ny,
          c - section.map((p) => nx * p.$1 + ny * p.$2).reduce(math.min),
        ),
  ];
  // (the lowest and furthest in of the places where it lies on two)
  var least = double.infinity;
  var at = (0.0, 0.0);
  for (final (i, (ax, ay, ac)) in off.indexed) {
    for (final (bx, by, bc) in off.skip(i + 1)) {
      final det = ax * by - ay * bx;
      if (det.abs() < 1e-3) continue;
      final x = (ac * by - ay * bc) / det, y = (ax * bc - ac * bx) / det;
      if (off.any((o) => o.$1 * x + o.$2 * y < o.$3 - 1e-6)) continue;
      final cost = 0.8 * x + 0.6 * y;
      if (cost < least) (least, at) = (cost, (x, y));
    }
  }
  return at;
}

/// Where a shield's strap sits on""",1)
open(p,'w').write(s)
p='apps/character_creator/lib/src/moves/hand_place.dart'; s=open(p).read()
s=s.replace("""  final tip = inHand == null
      ? grip + seat * (_lipsToWand * size)
      : hang""","""  // (it runs straight along the cup hand's C, lying in it: cupRest)
  final (cupX, cupY) = cupRest(const [
    (-_slimPen, 0), (_slimPen, 0), (0, -_slimPen), (0, _slimPen), //
    (-_slimPen * 0.707, -_slimPen * 0.707),
  ]);
  final inCup = Vector3(cupX, cupY, 0) * (handW / 0.105);
  final tip = inHand == null
      ? grip + inCup + seat * (_lipsToWand * size)
      : hang""",1)
s=s.replace("""  final seat = Vector3(
    0,
    -math.sin(20 * math.pi / 180),
    math.cos(20 * math.pi / 180),
  );
  final fistAt = fistGripOf(root, arm.hand, rest);
  final grip =
      fistAt?.grip ?? Vector3(0.025""","""  final seat = Vector3(0, 0, 1);
  final fistAt = fistGripOf(root, arm.hand, rest);
  final grip =
      fistAt?.grip ?? Vector3(0.025""",1)
s=s.replace("a pen's length along the fist's grip, as a wand sits in it.)","a pen's length along the cup hand's C, as a wand lies in it.)")
i=s.index("/// From the lips to the middle of the fist that holds a vape wand to")
s=s[:i]+"/// Half a slim vape wand's thickness (metres, in a hand 10.5 cm wide).\nconst _slimPen = 0.0119;\n\n"+s[i:]
open(p,'w').write(s)
