import re
p='buildings.dart'; s=open(p).read()
def r(a,b,n=1):
    global s
    assert s.count(a)>=1,(a,s.count(a))
    if n==1: assert s.count(a)==1,(a,s.count(a))
    s=s.replace(a,b)
r("  bays('Service bays'),\n","""  bays('Service bays'),

  /// Wide glass double doors that open, side by side in the middle of the
  /// front (one pair on a narrow building), under a concrete canopy on two
  /// posts, up two low steps: a school's front doors. Behind them a plain
  /// entry [BuildingPlan.entryDepth] deep.
  entrance('School entrance'),
""")
r("  glass('Glass curtain wall'),\n","""  glass('Glass curtain wall'),

  /// Wide sliding windows in rows, a pier between each two and a thin
  /// concrete ledge over them.
  classrooms('Classroom windows'),
""")
r("    this.crown = false,\n    this.paving","    this.crown = false,\n    this.clockTower = false,\n    this.roofFence = false,\n    this.paving")
r("  /// A walled compound's round corner towers.\n  final bool corners;","""  /// A tower in the middle of the front, standing a little out from it and
  /// up over a flat roof, with a plain round clock (no numbers) on its
  /// face (a boxy building 10 m wide or more, with no outside walkways).
  /// The clock's hands are parts of their own a game can turn.
  final bool clockTower;

  /// A bar fence round a flat roof, inside its parapet.
  final bool roofFence;

  /// A walled compound's round corner towers.
  final bool corners;""")
r("    bool? crown,\n","    bool? crown,\n    bool? clockTower,\n    bool? roofFence,\n")
r("    crown: crown ?? this.crown,\n","    crown: crown ?? this.crown,\n    clockTower: clockTower ?? this.clockTower,\n    roofFence: roofFence ?? this.roofFence,\n")
r("    'crown': crown,\n","    'crown': crown,\n    if (clockTower) 'clockTower': true,\n    if (roofFence) 'roofFence': true,\n")
r("      crown: j['crown'] == true,\n","      crown: j['crown'] == true,\n      clockTower: j['clockTower'] == true,\n      roofFence: j['roofFence'] == true,\n")
r("      other.crown == crown &&\n","      other.crown == crown &&\n      other.clockTower == clockTower &&\n      other.roofFence == roofFence &&\n")
r("      crown,\n      paving,\n","      crown,\n      clockTower,\n      roofFence,\n      paving,\n")
r("  /// How high its ground floor stands over the pavement (a deck's).\n  double get lift => deck ? AreaBuilding.deckHeight : 0;",
"""  /// Whether it has a school entrance ([GroundFloor.entrance]), and
  /// whether that has its porch (a slab, two steps, a canopy): not over a
  /// deck, nor on a building too shallow for it.
  bool get entrance => b.form.fronted && b.ground == GroundFloor.entrance;
  bool get porch => entrance && !deck && dz >= 7;

  /// Whether a clock tower stands in the middle of its front.
  bool get clockTower =>
      b.clockTower &&
      b.form == BuildingForm.box &&
      b.roof == BuildingRoof.flat &&
      !walkways &&
      w >= 10 &&
      dz >= 7;

  /// Whether a fence stands round its roof.
  bool get roofFence =>
      b.roofFence &&
      b.form == BuildingForm.box &&
      b.roof == BuildingRoof.flat;

  /// How high its ground floor stands over the pavement (a deck's, a
  /// porch's).
  double get lift => deck
      ? AreaBuilding.deckHeight
      : porch
      ? porchHeight
      : 0;

  /// A porch's height (two steps), how far its slab runs out from the
  /// doors and its lower step past that; how high its canopy hangs.
  static const porchHeight = 0.3, porchDepth = 2.2, porchStep = 0.4;
  static const canopyHeight = 2.95;

  /// How far a clock tower stands out from the front, and how high it goes
  /// over the roof.
  static const towerOut = 0.8, towerUp = 3.4;

  /// How far the front walls stand back from the footprint's front.
  double get setBack {
    if (deck) return AreaBuilding.deckDepth;
    final out = clockTower ? towerOut : 0.0;
    return porch ? out + porchDepth + porchStep : out;
  }

  /// A school entrance's doors: each pair's key and middle along the
  /// front, the middle one 'door' (three pairs where there is room, one
  /// on a narrow front), each [pairWidth] wide with a post between.
  List<(String, double)> get entryPairs {
    if (!entrance) return const [];
    final (x0, x1, _, _) = body(0);
    final c = (x0 + x1) / 2;
    const step = pairWidth + pairPost;
    return [
      ('door', c),
      if (x1 - x0 >= 9.5) ...[('door_left', c - step), ('door_right', c + step)],
    ];
  }

  static const pairWidth = 1.8, pairPost = 0.2;

  /// The entrance's opening: its left and right ends along the front.
  (double, double) get entrySpan {
    final pairs = entryPairs;
    final c = pairs.first.$2;
    final half = pairs.length * (pairWidth + pairPost) / 2 - pairPost / 2;
    return (c - half, c + half);
  }

  /// Where the entrance's doors stand (z), how high they are, and how far
  /// in the entry behind them goes.
  double get entryFront => body(0).$4 + (clockTower ? towerOut : 0);
  double get entryHeight => math.min(2.3, b.storey - 0.35);
  double get entryDepth => math.min(3.0, entryFront + dz / 2 - 0.6);

  /// The clock tower's sides (x).
  (double, double) get tower {
    final (x0, x1, _, _) = body(0);
    final c = (x0 + x1) / 2;
    final half = math.min(3.8, (x1 - x0) / 2 - 1.2);
    return (c - half, c + half);
  }

  /// Where the roof stairs come up through the parapet (z; both 0:
  /// none).
  (double, double) get roofGap {
    if (!b.roofStairs) return (0, 0);
    final steps = (wallTop / 0.2).ceil();
    final run = math.min(0.3, (front + dz / 2 - 1.2) / steps);
    final z = front - 0.2 - steps * run;
    return (z - 0.9, z);
  }

  /// The roof fence's straight runs (x0, z0, x1, z1), just inside the
  /// parapet: open where roof stairs come up, and in front of a clock
  /// tower's sides.
  List<(double, double, double, double)> get fenceRuns {
    if (!roofFence) return const [];
    const i = 0.34;
    final x0 = -w / 2 + i, x1 = w / 2 - i, z0 = -dz / 2 + i, z1 = front - i;
    final (g0, g1) = roofGap;
    final (t0, t1) = clockTower ? tower : (0.0, 0.0);
    return [
      (x0, z0, x1, z0),
      if (clockTower) ...[
        (x0, z1, t0, z1),
        (t1, z1, x1, z1),
      ] else
        (x0, z1, x1, z1),
      (x0, z0, x0, z1),
      if (g1 > g0) ...[
        (x1, z0, x1, g0),
        (x1, g1, x1, z1),
      ] else
        (x1, z0, x1, z1),
    ];
  }

  static const fenceHeight = 1.9;""")
r("  double get front => dz / 2 - (deck ? AreaBuilding.deckDepth : 0);","  double get front => dz / 2 - setBack;")
r("  /// Where its body's front stands with no walkways (a deck's back).","  /// Where its body's front stands with no walkways (a deck's or a\n  /// porch's back).")
r("    final shopFront = level == 0 && b.ground == GroundFloor.shop;","    final shopFront =\n        level == 0 &&\n        (b.ground == GroundFloor.shop || b.ground == GroundFloor.entrance);")
r("""    case GroundFloor.plain:
      break;
  }
  if (p.walkways) {""","""    case GroundFloor.entrance:
      for (final (key, x) in p.entryPairs) {
        doors.add(
          BuildingDoor(key, 0, x, 0, p.entryFront, BuildingPlan.pairWidth),
        );
      }
    case GroundFloor.plain:
      break;
  }
  if (p.walkways) {""")
r("""      ? math.min(p.w / 2 - lx.abs(), math.min(p.dz / 2 - lz, lz - p.front))
      : double.negativeInfinity;""","""      ? math.min(p.w / 2 - lx.abs(), math.min(p.dz / 2 - lz, lz - p.front))
      : math.max(
          // (A porch's slab, a clock tower's foot.)
          p.porch
              ? math.min(
                  p.porchSide.$2 - lx,
                  math.min(
                    lx - p.porchSide.$1,
                    math.min(
                      p.entryFront + BuildingPlan.porchDepth - lz,
                      lz + p.dz / 2,
                    ),
                  ),
                )
              : double.negativeInfinity,
          p.clockTower
              ? math.min(
                  p.tower.$2 - lx,
                  math.min(
                    lx - p.tower.$1,
                    math.min(
                      p.front + BuildingPlan.towerOut - lz,
                      lz + p.dz / 2,
                    ),
                  ),
                )
              : double.negativeInfinity,
        );""")
r("  static const pairWidth = 1.8, pairPost = 0.2;","""  static const pairWidth = 1.8, pairPost = 0.2;

  /// The porch's slab's sides (x).
  (double, double) get porchSide {
    final (a, c) = entrySpan;
    final (x0, x1, _, _) = body(0);
    return (math.max(x0, a - 0.9), math.min(x1, c + 0.9));
  }""")
r("  autoShop('Auto shop'),\n","  autoShop('Auto shop'),\n  school('Japanese school (anime)'),\n")
r("      shack => b.copyWith(\n","""      school => b.copyWith(
        width: 68,
        depth: 26,
        floors: 3,
        storey: 3.6,
        ground: GroundFloor.entrance,
        upper: UpperFloors.classrooms,
        roof: BuildingRoof.flat,
        wall: WallFinish.stucco,
        wallColour: () => 0xFFF4ECD8,
        trim: 0xFFFFFFFF,
        accent: 0xFF2E7C8C,
        roofColour: 0xFF8C9C9A,
        clockTower: true,
        roofFence: true,
        sign: false,
      ),
      shack => b.copyWith(
""")
open(p,'w').write(s)

p='building_build.dart'; s=open(p).read()
r("  if (p.deck) rect(-p.w / 2, p.w / 2, p.front, p.dz / 2);\n","""  if (p.deck) rect(-p.w / 2, p.w / 2, p.front, p.dz / 2);
  // (Under a porch's slab, under a clock tower's foot.)
  if (p.porch) {
    final (a, c) = p.porchSide;
    rect(a, c, p.front, p.entryFront + BuildingPlan.porchDepth);
  }
  if (p.clockTower && !p.deck) {
    final (a, c) = p.tower;
    final z1 = p.front + BuildingPlan.towerOut;
    if (p.porch) {
      final (pa, pc) = p.porchSide;
      rect(a, pa, p.front, z1);
      rect(pc, c, p.front, z1);
    } else {
      rect(a, c, p.front, z1);
    }
  }
""")
r("  final bayDoors = <(_BMesh, _BMesh, _BMesh)>[];","""  final bayDoors = <(_BMesh, _BMesh, _BMesh)>[];
  // (A school entrance's entry, by day and lit; its doors' leaves.)
  (_BMesh, _BMesh)? entry;
  final leaves = <_Leaf>[];""")
r("      if (q.kind == 'breach') continue;","      if (q.kind == 'breach' || q.kind == 'gap') continue;")
r("          : shop\n          ? 0.18\n          : 0.14;","          : shop\n          ? 0.18\n          : q.kind == 'entry'\n          ? 0.24\n          : 0.14;")
# bay room -> function
a=s.index("          // (Open: the bay itself, a room a car drives into"); 
e=s.index("          bayDoors.add((shut, dark, glowIn));")
body=s[a:e]
s=s[:a]+"          final (dark, glowIn) = bayRoom(q, dd);\n"+s[e:]
r("""          final inF = finishes[buildingMaterial('cast', 0xFF2A2A30)] ??=
              buildingFinish('cast', 0xFF2A2A30);
""","")
body='\n'.join(l[4:] if l.startswith('          ') else l for l in body.split('\n')).rstrip()+'\n'
body=body.replace("final dark = _BMesh(inF.metres);","final colour = entry ? _entryColour : 0xFF2A2A30;\n      final inF = finishes[buildingMaterial('cast', colour)] ??= buildingFinish(\n        'cast',\n        colour,\n      );\n      final dark = _BMesh(inF.metres);")
body=body.replace("final deep = math.min(6.5, dz - 2.0);","final deep = entry ? p.entryDepth : math.min(6.5, dz - 2.0);")
body=body.replace("final oil =\n","final oil =\n              !entry &&\n",1)
fn="""    // The room behind an opening a car or a person goes in by: a service
    // bay's, or a school entrance's ([entry]).
    (_BMesh, _BMesh) bayRoom(_Opening q, double dd, {bool entry = false}) {
"""+body+"      return (dark, glowIn);\n    }\n\n"
r("    for (final q in openings) {\n      if (q.kind == 'breach'",fn+"    for (final q in openings) {\n      if (q.kind == 'breach'")
r("        case 'stall':\n          // (Open","""        case 'entry':
          // (A school entrance: the entry behind it, a post between each
          // two pairs of doors, each pair's leaves hung just inside.)
          entry = bayRoom(q, dd, entry: true);
          final pairs = p.entryPairs;
          final h = q.v1 - q.v0;
          const half = BuildingPlan.pairWidth / 2;
          const post = BuildingPlan.pairPost / 2;
          final mids = [for (final (_, x) in pairs) x]..sort();
          for (final m in mids.skip(1)) {
            final x = m - half - post;
            accent.box(x - post, 0, o.z - 0.2, x + post, q.v1, o.z - 0.02);
          }
          for (final (key, x) in pairs) {
            for (final left in [true, false]) {
              leaves.add(
                _Leaf(
                  key,
                  left: left,
                  hinge: V(x + (left ? -half : half), 0, o.z - 0.1),
                  width: half - 0.012,
                  height: h - 0.02,
                ),
              );
            }
          }
        case 'stall':
          // (Open""")
r("q.kind == 'band' || q.kind == 'curtain'\n                  ? litRowOffice","q.kind == 'band' ||\n                        q.kind == 'curtain' ||\n                        q.kind == 'class'\n                  ? litRowOffice")
r("""                ? ((q.u1 - q.u0) / 1.5).round()
""","""                ? ((q.u1 - q.u0) / 1.5).round()
                : q.kind == 'class'
                ? math.max(2, ((q.u1 - q.u0) / 0.8).round())
""")
r("if (q.kind == 'window' && !arched && q.v1 - q.v0 > 1.0) {","if ((q.kind == 'window' && !arched || q.kind == 'class') &&\n              q.v1 - q.v0 > 1.0) {")
r("      if (q.kind == 'window' || q.kind == 'band') {\n        final a0","      if (q.kind == 'window' || q.kind == 'band' || q.kind == 'class') {\n        final a0")
r("          q.kind == 'window' || q.kind == 'band'\n","          q.kind == 'window' || q.kind == 'band' || q.kind == 'class'\n")
r("  // An arched porch round a door at x 0 whose","""  // Classroom windows along a wall from [a] to [c], on a floor from [v0]:
  // wide, a pier between each two.
  List<_Opening> classrooms(double a, double c, [double v0 = 0]) {
    final n = ((c - a) / 3.1).floor();
    if (n < 1) return const [];
    final step = (c - a) / n;
    return [
      for (var k = 0; k < n; k++)
        _Opening(
          a + step * k + 0.3,
          a + step * (k + 1) - 0.3,
          v0 + 0.9,
          v0 + math.min(2.9, s - 0.45),
          'class',
        ),
    ];
  }

  // An arched porch round a door at x 0 whose""")
r("          case GroundFloor.plain:\n            front.addAll(windows(len, 0));\n","""          case GroundFloor.entrance:
            // (Classroom windows either side of it; the doors themselves in
            // the clock tower's foot when it has one.)
            final (e0, e1) = p.entrySpan;
            final (a, c) = p.clockTower ? p.tower : (e0 - 0.6, e1 + 0.6);
            front
              ..addAll(classrooms(0.3, a - x0 - 0.1))
              ..addAll(classrooms(c - x0 + 0.1, len - 0.3));
            if (!p.clockTower) {
              front.add(_Opening(e0 - x0, e1 - x0, 0, p.entryHeight, 'entry'));
            }
          case GroundFloor.plain:
            front.addAll(windows(len, 0));
""")
r("          case UpperFloors.glass:\n            front.addAll(curtain(len));\n","""          case UpperFloors.glass:
            front.addAll(curtain(len));
          case UpperFloors.classrooms:
            if (p.clockTower) {
              front
                ..addAll(classrooms(0.3, p.tower.$1 - x0 - 0.1))
                ..addAll(classrooms(p.tower.$2 - x0 + 0.1, len - 0.3));
            } else {
              front.addAll(classrooms(0.3, len - 0.3));
            }
""")
r("        front.removeWhere((o) => behindScreen(x0, yf, o));\n      }\n","""        front.removeWhere((o) => behindScreen(x0, yf, o));
      }
      if (p.clockTower) {
        // (Open to the tower in front of it.)
        final (a, c) = p.tower;
        front
          ..removeWhere((o) => o.u1 > a - x0 - 0.05 && o.u0 < c - x0 + 0.05)
          ..add(_Opening(a - x0, c - x0, y0 - yf, y1 - yf, 'gap'));
      }
      // (A thin ledge over classroom windows.)
      for (final o in front.where((o) => o.kind == 'class')) {
        trim.box(
          x0 + o.u0 - 0.3,
          yf + o.v1 + 0.08,
          zf,
          x0 + o.u1 + 0.3,
          yf + o.v1 + 0.18,
          zf + 0.4,
          under: true,
        );
      }
""")
r("""                }(),
            ]
          : windows(len, 0);""","""                }(),
            ]
          : (f == 0
                ? b.ground == GroundFloor.entrance
                : b.upper == UpperFloors.classrooms)
          ? classrooms(0.3, len - 0.3)
          : windows(len, 0);""")
r("    wall = fin(b.wall.tile, b.colour);\n\n    // A deck along the front","    wall = fin(b.wall.tile, b.colour);\n    if (p.clockTower) clockTower();\n    if (p.entrance) schoolPorch();\n\n    // A deck along the front")
r("          height = top + ph + 0.06;\n","          height = top + ph + 0.06;\n          if (p.clockTower) height = top + BuildingPlan.towerUp + 0.3;\n          roofFence();\n")
r("    // Timber framing over a wall laid out as facade()",open('/dev/stdin').read() if False else """    // The clock tower: its front and sides out from the wall, floor by
    // floor, then all round over the roof, a cap on it and its clock.
    void clockTower() {
      final (a, c) = p.tower;
      final len = c - a;
      const out = BuildingPlan.towerOut;
      final zf = p.front, zo = zf + out, zb = zf - 4.6;
      final up = top + BuildingPlan.towerUp;
      final mid = (a + c) / 2;
      for (var f = 0; f < b.floors; f++) {
        final yf = f * s;
        final va = f == 0 ? foot : 0.0;
        final ops = <_Opening>[];
        if (f == 0 && p.entrance) {
          final (e0, e1) = p.entrySpan;
          ops.add(_Opening(e0 - a, e1 - a, 0, p.entryHeight, 'entry'));
        } else if (f > 0 && b.upper != UpperFloors.plain) {
          // (Its stairs' windows: one wide bay of glass.)
          ops.add(
            _Opening(len / 2 - 1.5, len / 2 + 1.5, 0.6, s - 0.45, 'class'),
          );
        }
        facade(V(a, yf, zo), V(1, 0, 0), V(0, 0, 1), len, va, s, ops);
        facade(V(a, yf, zf), V(0, 0, 1), V(-1, 0, 0), out, va, s, const []);
        facade(V(c, yf, zo), V(0, 0, -1), V(1, 0, 0), out, va, s, const []);
      }
      if (!p.entrance) {
        concrete.box(a - 0.04, foot, zf, c + 0.04, 0.25, zo + 0.04);
      }
      const h = BuildingPlan.towerUp;
      final deep = zo - zb;
      facade(V(a, top, zo), V(1, 0, 0), V(0, 0, 1), len, 0, h, const []);
      facade(V(c, top, zb), V(-1, 0, 0), V(0, 0, -1), len, 0, h, const []);
      facade(V(a, top, zb), V(0, 0, 1), V(-1, 0, 0), deep, 0, h, const []);
      facade(V(c, top, zo), V(0, 0, -1), V(1, 0, 0), deep, 0, h, const []);
      trim.box(
        a - 0.2,
        up,
        zb - 0.2,
        c + 0.2,
        up + 0.24,
        zo + 0.2,
        under: true,
      );
      roof().box(a - 0.05, up + 0.24, zb - 0.05, c + 0.05, up + 0.3, zo + 0.05);
      // The clock: a rim, a white face, a mark at each hour (longer ones
      // at the quarters); its hands are their own parts.
      final cy = top + h * 0.52;
      const r = 1.05, n = 24;
      Vector3 at(double t, double rr, double z) =>
          V(mid + math.sin(t) * rr, cy + math.cos(t) * rr, zo + z);
      final face = fin('stucco', 0xFFFFFDF4);
      List<Vector3> disc(double z) => [
        for (var k = 0; k < n; k++) at(k / n * math.pi * 2, r, z),
      ];
      face.face(disc(0.06), V(0, 0, 1));
      lit.colour = 0xFFFFF2C8;
      lit.face(disc(0.065), V(0, 0, 1));
      for (var k = 0; k < n; k++) {
        final t0 = k / n * math.pi * 2, t1 = (k + 1) / n * math.pi * 2;
        final tm = (t0 + t1) / 2;
        final o = V(math.sin(tm), math.cos(tm), 0);
        const ro = r + 0.14;
        accent
          ..face([
            at(t0, r, 0.12),
            at(t1, r, 0.12),
            at(t1, ro, 0.12),
            at(t0, ro, 0.12),
          ], V(0, 0, 1))
          ..face([at(t0, ro, 0), at(t1, ro, 0), at(t1, ro, 0.12), at(t0, ro, 0.12)], o)
          ..face([at(t0, r, 0.06), at(t1, r, 0.06), at(t1, r, 0.12), at(t0, r, 0.12)], -o);
      }
      for (var k = 0; k < 12; k++) {
        final t = k * math.pi / 6;
        final o = V(math.sin(t), math.cos(t), 0), q = V(o.y, -o.x, 0);
        final wd = k % 3 == 0 ? 0.045 : 0.025, r0 = k % 3 == 0 ? 0.76 : 0.86;
        final m = V(mid, cy, zo + 0.07);
        metal().face([
          m + o * r0 - q * wd,
          m + o * r0 + q * wd,
          m + o * 0.97 + q * wd,
          m + o * 0.97 - q * wd,
        ], V(0, 0, 1));
      }
      clockAt = V(mid, cy, zo + 0.08);
    }

    // A school entrance's porch: a slab and a step down along its front, a
    // canopy on two posts over it.
    void schoolPorch() {
      final (a, c) = p.porchSide;
      final z0 = p.entryFront, z1 = z0 + BuildingPlan.porchDepth;
      const under = BuildingPlan.porchHeight / 2, step = BuildingPlan.porchStep;
      if (p.porch) {
        final ground = fin('cast', 0xFFC4BEB2);
        ground.box(a, foot, z0, c, 0, z1);
        ground.box(a, foot, z1, c, -under, z1 + step);
      }
      final y = math.min(BuildingPlan.canopyHeight, s - 0.4);
      final zc = p.porch ? z1 + 0.1 : z0 + 1.5;
      trim.box(a - 0.25, y, z0, c + 0.25, y + 0.26, zc, under: true);
      accent.box(a - 0.29, y + 0.08, z0, c + 0.29, y + 0.18, zc + 0.04);
      if (p.porch) {
        for (final x in [a + 0.1, c - 0.42]) {
          trim.box(x, 0, z1 - 0.5, x + 0.32, y, z1 - 0.18);
        }
      }
      // (A lamp under it, lit at night.)
      lit.colour = 0xFFFFF0D0;
      final m = (a + c) / 2, zl = (z0 + zc) / 2;
      trim.box(m - 0.6, y - 0.07, zl - 0.16, m + 0.6, y, zl + 0.16);
      lit.face([
        V(m - 0.55, y - 0.075, zl - 0.12),
        V(m + 0.55, y - 0.075, zl - 0.12),
        V(m + 0.55, y - 0.075, zl + 0.12),
        V(m - 0.55, y - 0.075, zl + 0.12),
      ], V(0, -1, 0));
    }

    // The fence round the roof: posts, rails, upright bars (flat, seen
    // from both sides).
    void roofFence() {
      final m = fin('cast', b.accent);
      for (final (xa, za, xb, zb) in p.fenceRuns) {
        final len = (xb - xa) + (zb - za);
        if (len < 0.5) continue;
        final u = V((xb - xa) / len, 0, (zb - za) / len);
        final nn = V(u.z, 0, -u.x);
        final o = V(xa, top, za);
        void strip(double a, double c, double v0, double v1) {
          final pts = [
            o + u * a + V(0, v0, 0),
            o + u * c + V(0, v0, 0),
            o + u * c + V(0, v1, 0),
            o + u * a + V(0, v1, 0),
          ];
          m.face(pts, nn);
          m.face(pts, -nn);
        }

        const h = BuildingPlan.fenceHeight;
        final posts = math.max(1, (len / 2.4).ceil());
        for (var k = 0; k <= posts; k++) {
          final q = o + u * (len * k / posts);
          m.box(q.x - 0.04, top, q.z - 0.04, q.x + 0.04, top + h, q.z + 0.04);
        }
        for (var k = 0; k < posts; k++) {
          final a = len * k / posts, c = len * (k + 1) / posts;
          strip(a, c, h - 0.1, h - 0.04);
          strip(a, c, _parapet + 0.14, _parapet + 0.19);
          for (var j = 1; j < 8; j++) {
            final t = a + (c - a) * j / 8;
            strip(t - 0.015, t + 0.015, _parapet + 0.14, h - 0.04);
          }
        }
      }
    }

    // Timber framing over a wall laid out as facade()""")
r("  Map<String, Object?>? signInfo, screenInfo;","  Vector3? clockAt;\n  Map<String, Object?>? signInfo, screenInfo;")
r("    for (final (shut, dark, glowIn) in bayDoors) ...[shut, dark, glowIn],","    for (final (shut, dark, glowIn) in bayDoors) ...[shut, dark, glowIn],\n    if (entry case final e?) ...[e.$1, e.$2],")
r("  for (final (name, bb) in breachBuilds) {\n    kids.add","""  // (A school entrance: the entry by day and lit, and its doors' leaves,
  // each a node at its hinge.)
  if (entry case (final day, final night)) {
    for (final (name, mesh, glow) in [
      ('entry', day, false),
      ('entry_lit', night, true),
    ]) {
      kids.add(
        RoomPart(
          '${b.id}_$name',
          mesh: mesh.build(),
          material: glow ? 'glow' : buildingMaterial('cast', _entryColour),
          extras: {
            'state': 'lit',
            'litWhen': glow,
            if (glow != b.lit) 'visible': false,
          },
        ),
      );
    }
  }
  for (final l in leaves) {
    kids.add(_leafPart(b, l, prefix, finishes));
  }
  if (clockAt case final at?) kids.addAll(_clockHands(b, at, finishes));
  for (final (name, bb) in breachBuilds) {
    kids.add""")
r("    if (bayDoors.isNotEmpty && b.breakWalls != BreakWalls.none)\n","""    if (leaves.isNotEmpty && b.breakWalls != BreakWalls.none)
      {
        'kind': 'entranceDoors',
        'note':
            'its front doors do not break: they open (each leaf turns at its '
            'hinge)',
      },
    if (bayDoors.isNotEmpty && b.breakWalls != BreakWalls.none)
""")
r("        'open': b.shutter != ShutterState.closed,\n      },\n","""        'open': b.shutter != ShutterState.closed,
      },
      // (A school entrance's pair of doors: its doorway, its leaves.)
      if (p.entrance && o.floor == 0) ...{
        'kind': 'doubleDoor',
        'height': round4(p.entryHeight),
        'depth': round4(p.entryDepth),
        'leaves': [
          for (final side in ['left', 'right'])
            '${b.id}_$prefix${o.key}_leaf_$side',
        ],
        'open': b.shutter == ShutterState.open,
      },
""")
r("    'sign': ?signInfo,\n    'screen': ?screenInfo,\n","""    'sign': ?signInfo,
    'screen': ?screenInfo,
    if (clockAt != null)
      'clock': {
        'hour': '${b.id}_clock_hour',
        'minute': '${b.id}_clock_minute',
        'shows': _clockShows,
      },
""")
s+="""
/// A school entrance's entry's colour by day.
const _entryColour = 0xFFA49E92;

/// One leaf of a school entrance's doors: which pair's ([key]), hung at
/// its left or right end, its hinge (at its foot), its size.
class _Leaf {
  const _Leaf(
    this.key, {
    required this.left,
    required this.hinge,
    required this.width,
    required this.height,
  });
  final String key;
  final bool left;
  final Vector3 hinge;
  final double width, height;
}

/// How far an entrance's leaves turn, in from the porch (radians: just
/// short of square, clear of the next pair's).
const _leafAngle = 1.5;

/// Leaf [l] of [b]'s front doors as a node at its hinge: a frame in the
/// accent colour, glass over a kick plate and a push bar, turned in by
/// `openAngle` about its upright axis.
RoomPart _leafPart(
  AreaBuilding b,
  _Leaf l,
  String prefix,
  Map<String, RoomFinish> finishes,
) {
  final name = '${b.id}_$prefix${l.key}_leaf_${l.left ? 'left' : 'right'}';
  final d = l.left ? 1.0 : -1.0;
  _BMesh fin(String tile, int colour) => _BMesh(
    (finishes[buildingMaterial(tile, colour)] ??= buildingFinish(tile, colour))
        .metres,
  );
  final frame = fin('cast', b.accent), bar = fin('cast', 0xFFD8DCE0);
  final glass = fin('glass', 0xFF46566C);
  final lit = _BMesh(1, tint: true, plainUv: _litPlainUv);
  void box(_BMesh m, double a, double y0, double c, double y1, double t) => m.box(
    math.min(a * d, c * d),
    y0,
    -t,
    math.max(a * d, c * d),
    y1,
    t,
    under: true,
  );
  final w = l.width, h = l.height;
  const st = 0.09, kick = 0.32, t = 0.025, y = 0.015;
  box(frame, 0, y, st, h, t);
  box(frame, w - st, y, w, h, t);
  box(frame, st, y, w - st, kick, t);
  box(frame, st, h - st, w - st, h, t);
  for (final side in [1.0, -1.0]) {
    final pts = [
      Vector3(st * d, kick, 0.008 * side),
      Vector3((w - st) * d, kick, 0.008 * side),
      Vector3((w - st) * d, h - st, 0.008 * side),
      Vector3(st * d, h - st, 0.008 * side),
    ];
    final n = Vector3(0, 0, side);
    glass.face(pts, n);
    lit.colour = 0xFFFFF0D0;
    lit.face(pts, n);
    // (The push bar, on both faces.)
    final za = 0.03 * side, zb = 0.075 * side;
    bar.box(
      math.min(0.12 * d, (w - 0.12) * d),
      1.0,
      math.min(za, zb),
      math.max(0.12 * d, (w - 0.12) * d),
      1.05,
      math.max(za, zb),
      under: true,
    );
  }
  // (Turned in, away from the porch: the left leaf's free end is at +x.)
  final open = _leafAngle * d;
  return RoomPart(
    name,
    position: l.hinge.clone(),
    rotation: Quaternion.axisAngle(
      Vector3(0, 1, 0),
      b.shutter == ShutterState.open ? open : 0,
    ),
    extras: {
      'door': '$prefix${l.key}',
      'leaf': l.left ? 'left' : 'right',
      'opens': true,
      'axis': 'Y',
      'openAngle': round4(open),
      'width': round4(w),
      'height': round4(h),
      'open': b.shutter == ShutterState.open,
    },
    children: [
      RoomPart(
        '${name}_frame',
        mesh: frame.build(),
        material: buildingMaterial('cast', b.accent),
      ),
      RoomPart(
        '${name}_bar',
        mesh: bar.build(),
        material: buildingMaterial('cast', 0xFFD8DCE0),
      ),
      RoomPart(
        '${name}_glass',
        mesh: glass.build(),
        material: buildingMaterial('glass', 0xFF46566C),
        extras: {
          'state': 'lit',
          'litWhen': false,
          if (b.lit) 'visible': false,
        },
      ),
      RoomPart(
        '${name}_glass_lit',
        mesh: lit.build(),
        material: litWindowsMaterial,
        extras: {
          'door': '$prefix${l.key}',
          'state': 'lit',
          'litWhen': true,
          if (!b.lit) 'visible': false,
        },
      ),
    ],
  );
}

/// The time a building's clock shows as built (hours, minutes).
const _clockShows = [8, 25];

/// The two hands of [b]'s clock at [at] (its middle, on its face), each a
/// node turning about its own z: up at 12, clockwise as seen from the
/// front (a negative turn).
List<RoomPart> _clockHands(
  AreaBuilding b,
  Vector3 at,
  Map<String, RoomFinish> finishes,
) {
  const colour = 0xFF3C3E44;
  final material = buildingMaterial('cast', colour);
  final f = finishes[material] ??= buildingFinish('cast', colour);
  final minutes = _clockShows[1] / 60, hours = (_clockShows[0] + minutes) / 12;
  return [
    for (final (name, turn, long, half, z) in [
      ('hour', hours, 0.55, 0.05, 0.0),
      ('minute', minutes, 0.86, 0.035, 0.015),
    ])
      RoomPart(
        '${b.id}_clock_$name',
        mesh: (_BMesh(f.metres)..face([
              Vector3(-half, -0.12, 0),
              Vector3(half, -0.12, 0),
              Vector3(half * 0.6, long, 0),
              Vector3(-half * 0.6, long, 0),
            ], Vector3(0, 0, 1)))
            .build(),
        material: material,
        position: at + Vector3(0, 0, z),
        rotation: Quaternion.axisAngle(
          Vector3(0, 0, 1),
          -turn * 2 * math.pi,
        ),
        extras: {'clock': name, 'axis': 'Z', 'turn': -1},
      ),
  ];
}
"""
open(p,'w').write(s)

p='solids.dart'; s=open(p).read()
r("      while (from < b.floors) {\n        final body = p.body(from);","""      if (p.entrance) {
        out.addAll(_entranceSolids(b, p, foot, prefix));
        from = 1;
      }
      if (p.clockTower) {
        // (Out from the front, over the entrance if it has one, and up
        // over the roof.)
        final (a, c) = p.tower;
        final zf = p.front, zo = zf + BuildingPlan.towerOut;
        out
          ..add(
            Solid.box(a, zf, c, zo, p.entrance ? b.storey : foot, p.wallTop),
          )
          ..add(
            Solid.box(
              a,
              zf - 4.6,
              c,
              zo,
              p.wallTop,
              p.wallTop + BuildingPlan.towerUp,
            ),
          );
      }
      for (final (xa, za, xb, zb) in p.fenceRuns) {
        if (xb - xa + zb - za < 0.5) continue;
        out.add(
          Solid.box(
            xa - 0.04,
            za - 0.04,
            xb + 0.04,
            zb + 0.04,
            p.wallTop,
            p.wallTop + BuildingPlan.fenceHeight,
          ),
        );
      }
      while (from < b.floors) {
        final body = p.body(from);""")
r("List<Solid> buildingSolids(","""List<Solid> buildingSolids(""")
s+="""
/// A school entrance's ground floor ([GroundFloor.entrance]): the walls
/// round the open entry behind its doors, a shut leaf's space for each
/// pair (`door`: there only while that door is shut), the porch's slab and
/// step, its posts and its canopy overhead.
List<Solid> _entranceSolids(
  AreaBuilding b,
  BuildingPlan p,
  double foot,
  String prefix,
) {
  final (x0, x1, zb, zf) = p.body(0);
  final (e0, e1) = p.entrySpan;
  final z = p.entryFront, back = z - p.entryDepth, h = p.entryHeight;
  const half = BuildingPlan.pairWidth / 2, post = BuildingPlan.pairPost;
  final (a, c) = p.clockTower ? p.tower : (e0, e1);
  final mids = [for (final (_, x) in p.entryPairs) x]..sort();
  final (pa, pc) = p.porchSide;
  final z1 = z + BuildingPlan.porchDepth;
  final canopy = math.min(BuildingPlan.canopyHeight, b.storey - 0.4);
  return [
    Solid.box(x0, zb, x1, back, foot, b.storey),
    Solid.box(x0, back, e0, zf, foot, b.storey),
    Solid.box(e1, back, x1, zf, foot, b.storey),
    if (p.clockTower) ...[
      Solid.box(a, zf, e0, z, foot, b.storey),
      Solid.box(e1, zf, c, z, foot, b.storey),
    ],
    Solid.box(e0, back, e1, z, h, b.storey),
    // (The entry's floor.)
    Solid.box(e0, back, e1, z, foot, 0),
    for (final m in mids.skip(1))
      Solid.box(m - half - post, z - 0.2, m - half, z - 0.02, 0, h),
    for (final (key, x) in p.entryPairs)
      Solid.box(x - half, z - 0.14, x + half, z - 0.06, 0, h, door: '$prefix$key'),
    if (p.porch) ...[
      Solid.box(pa, z, pc, z1, foot, 0),
      Solid.box(
        pa,
        z1,
        pc,
        z1 + BuildingPlan.porchStep,
        foot,
        -BuildingPlan.porchHeight / 2,
        steps: true,
      ),
      for (final x in [pa + 0.1, pc - 0.42])
        Solid.box(x, z1 - 0.5, x + 0.32, z1 - 0.18, 0, canopy),
    ],
    Solid.box(
      pa - 0.29,
      z,
      pc + 0.29,
      (p.porch ? z1 + 0.1 : z + 1.5) + 0.04,
      canopy,
      canopy + 0.26,
    ),
  ];
}
"""
open(p,'w').write(s)
