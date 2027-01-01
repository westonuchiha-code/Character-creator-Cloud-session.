import re
p='lib/src/facet/body.dart'; s=open(p).read()
a=s.index("/// The cupped hand ([HandShape.claw])"); b=s.index("  final rings = <List<int>>[];\n  final along = <int, double>{};\n  for (final (j, (drop, half, thick)) in levels.indexed) {\n    final c = centres[j]")
new='''/// The cup hand's levels (its half thickness there, how far that ring is
/// turned toward the palm) and their centres, from the wrist: +x the back
/// of the hand, -x the palm, for a hand [len] long and [handW] wide.
({List<(double, double, double)> levels, List<double> turn, List<Vector3> at})
_cupBones(double len, double handW) {
  final hw = handW / 2, th = handW * 0.24;
  const deg = math.pi / 180;
  // The open mitt's levels: (drop, half width, half thickness), and how
  // far each section is turned toward the palm.
  final levels = [
    (0.0, hw * 0.62, th * 0.9),
    (0.5, hw * 1.08, th * 1.05),
    (0.82, hw * 1.0, th * 0.9),
    (1.0, hw * 0.72, th * 0.6),
  ];
  const lean = -_cupLean * deg,
      knuckle = _cupKnuckle * deg,
      tips = _cupTips * deg;
  // Each section's turn: the wrist square to the arm, then half way
  // round each bend.
  const turn = [0.0, (lean + knuckle) / 2, (knuckle + tips) / 2, tips];
  // Each stretch's direction (the wrist to the knuckles, the knuckles to
  // the middle joint, on to the tips): down, turned toward the palm (-x).
  final at = <Vector3>[Vector3.zero()];
  for (final (j, a) in [lean, knuckle, tips].indexed) {
    final stretch = (levels[j + 1].$1 - levels[j].$1) * len;
    at.add(at.last + Vector3(-math.sin(a), -math.cos(a), 0) * stretch);
  }
  return (levels: levels, turn: turn, at: at);
}

/// The inside of the cup hand's C, for a hand [len] long and [handW] wide:
/// the faces of its palm, its fingers and its tips, each as (nx, ny, c)
/// about the point [fistGrip] is at on the right hand (+x out of the
/// palm, +y up to the wrist): what is in the C, touching none of them,
/// has nx * x + ny * y >= c for all three.
List<(double, double, double)> cupInside(double len, double handW) {
  final b = _cupBones(len, handW);
  final th = handW * 0.24;
  // (each ring's palm corner, the right hand's palm toward +x)
  final inner = [
    for (final (j, (_, _, thick)) in b.levels.indexed)
      (
        -(b.at[j].x - math.cos(b.turn[j]) * thick) - th,
        b.at[j].y + math.sin(b.turn[j]) * thick + 0.56 * len,
      ),
  ];
  return [
    for (var j = 0; j + 1 < inner.length; j++)
      () {
        final (x0, y0) = inner[j];
        final (x1, y1) = inner[j + 1];
        final l = math.sqrt((x1 - x0) * (x1 - x0) + (y1 - y0) * (y1 - y0));
        // (down the palm and round to the tips the C is on the left)
        final nx = -(y1 - y0) / l, ny = (x1 - x0) / l;
        return (nx, ny, nx * x0 + ny * y0);
      }(),
  ];
}

/// The cupped hand ([HandShape.claw]): [buildHand]'s open mitt, its
/// levels, sizes, picture and weights unchanged, with the palm leaning
/// back off [fistGrip] and the finger block bent toward the palm at the
/// knuckle line, then again at the middle joint, curling under the grip.
/// The finger tips stop short of the palm, leaving a C-shaped opening on
/// the palm side, so what is held shows.
void buildClaw(FacetBuilder b, FacetSpec s, double side) {
  final wrist = Vector3(s.shoulderX, s.shoulderY - s.upperArm - s.foreArm, 0);
  final len = s.handLen, hw = s.handW / 2;
  const w = Wt(FJ.handL);
  Vector3 out(double a) => Vector3(math.cos(a), -math.sin(a), 0);
  final (:levels, :turn, :at) = _cupBones(len, s.handW);
  final centres = [for (final p in at) wrist + p];
'''
s=s[:a]+new+s[b:]
open(p,'w').write(s)

p='lib/src/facet/weapons_vape.dart'; s=open(p).read()
s=s.replace('''  var lean = 0;
  try {
    for (; lean < _leanMost; lean++) {
      _lean = lean;
      final dry = _Builder()
        ..design = b.design
        ..zones = b.zones;
      _buildVapeAt(dry, _leaner(d), colors);
      if (dry.build().indices.length ~/ 3 <= vapeTriangleBudget) break;
    }
    _lean = lean;
    return _buildVapeAt(b, _leaner(d), colors);
  } finally {
''','''  var lean = 0;
  try {
    late Mesh dry;
    for (; ; lean++) {
      _lean = lean;
      final by = _Builder()
        ..design = b.design
        ..zones = b.zones;
      _buildVapeAt(by, _leaner(d), colors);
      dry = by.build();
      if (lean == _leanMost) break;
      if (dry.indices.length ~/ 3 <= vapeTriangleBudget) break;
    }
    late (_Paint?, bool, WeaponColors) out;
    b.with_(
      () => out = _buildVapeAt(b, _leaner(d), colors),
      warp: _cupSeat(dry),
    );
    return out;
  } finally {
''')
s=s.replace('''/// How a body sits in the fist (the fist''','''/// How far a wand is turned back in the hand from the slant a sword's
/// grip has there ([swordSeat], how whatever is on a figure's `grip_R` is
/// turned): all of it, so the wand runs straight along the cup hand's C,
/// lying in it from the little finger to the first.
const _cupTurn = swordSeat;

/// The hands a wand is seated for: as long for their width as the
/// slimmest and the broadest figures' (a wand is made for a hand 10.5 cm
/// wide, [weaponScale]).
const _cupHands = [1.18 * 0.105, 1.76 * 0.105];

/// Lays the wand built as [m] (about the point a fist closes round) in
/// the cup hand: turned to run along the C ([_cupTurn]), then down and in
/// as far as it goes, until it lies on two of the C's faces (the palm,
/// the fingers, the tips: [cupInside]) and stands through none of them,
/// whatever its body's thickness. So on a figure's `grip_R` a slim pen
/// and a big box both sit in the cup, in the creator, in every clip and
/// in a game.
Vector3 Function(Vector3) _cupSeat(Mesh m) {
  Vector3 turned(Vector3 p, double a) {
    final c = math.cos(a), s = math.sin(a);
    return Vector3(p.x, p.y * c - p.z * s, p.y * s + p.z * c);
  }

  // What of it is between the hand's edges, seen along the C.
  const wide = 0.105 * 0.54;
  final pts = <(double, double)>[];
  Vector3 at(int c) {
    final i = m.indices[c] * 3;
    return turned(
      Vector3(m.positions[i], m.positions[i + 1], m.positions[i + 2]),
      swordSeat - _cupTurn,
    );
  }

  for (var t = 0; t + 2 < m.indices.length; t += 3) {
    for (var k = 0; k < 3; k++) {
      final a = at(t + k), e = at(t + (k + 1) % 3);
      if (a.z.abs() <= wide) pts.add((a.x, a.y));
      for (final z in const [-wide, wide]) {
        if ((a.z - z) * (e.z - z) >= 0) continue;
        final p = a + (e - a) * ((z - a.z) / (e.z - a.z));
        pts.add((p.x, p.y));
      }
    }
  }
  var dx = 0.0, dy = 0.0;
  if (pts.isNotEmpty) {
    // Each face of the C, as far as it reaches in on any hand: how far
    // the wand must go off it.
    final hands = [for (final len in _cupHands) cupInside(len, 0.105)];
    final off = [
      for (final h in hands)
        for (final (nx, ny, c) in h)
          (
            nx,
            ny,
            c - pts.map((p) => nx * p.$1 + ny * p.$2).reduce(math.min),
          ),
    ];
    // (the lowest and furthest in of the places where it lies on two)
    var least = double.infinity;
    for (final (i, (ax, ay, ac)) in off.indexed) {
      for (final (bx, by, bc) in off.skip(i + 1)) {
        final det = ax * by - ay * bx;
        if (det.abs() < 1e-3) continue;
        final x = (ac * by - ay * bc) / det, y = (ax * bc - ac * bx) / det;
        if (off.any((o) => o.$1 * x + o.$2 * y < o.$3 - 1e-6)) continue;
        final cost = 0.8 * x + 0.6 * y;
        if (cost < least) (least, dx, dy) = (cost, x, y);
      }
    }
  }
  final move = turned(Vector3(dx, dy, 0), -swordSeat);
  return (p) => turned(p, -_cupTurn)..add(move);
}

/// How a body sits in the fist (the fist''')
open(p,'w').write(s)
