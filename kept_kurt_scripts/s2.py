import re
ALL={}
bad=[]
def edit(p,rs):
    s=ALL.get(p) or open(p).read()
    for a,b in rs:
        if s.count(a)==1: s=s.replace(a,b); continue
        pat=r'\s+'.join(re.escape(t) for t in a.split())
        m=list(re.finditer(pat,s))
        if len(m)!=1: bad.append((p,a[:90],len(m))); continue
        s=s[:m[0].start()]+b.strip()+s[m[0].end():]
    ALL[p]=s
edit('lib/src/design.dart',[
("""    this.light,
    this.power = 1,
  });""","""    this.light,
    this.power = 1,
    this.level = 0,
  });"""),
("""  final int? light;
  final double power;
""","""  final int? light;
  final double power;

  /// The floor it is over: the room's (0), or the deck along its wall
  /// there (1: a door onto a gallery, a window over it): its heights are
  /// from that floor ([RoomDesign.floorOf]).
  final int level;
"""),
("""    int? Function()? light,
    double? power,
  }) => RoomOpening(""","""    int? Function()? light,
    double? power,
    int? level,
  }) => RoomOpening("""),
("""    power: power ?? this.power,
  );""","""    power: power ?? this.power,
    level: level ?? this.level,
  );"""),
("    if (shines) ...{'light': colourHex(light!), if (power != 1) 'power': power},","    if (shines) ...{'light': colourHex(light!), if (power != 1) 'power': power},\n    if (level != 0) 'level': level,"),
("""      power: (numOf(j['power'])?.toDouble() ?? 1).clamp(minPower, maxPower),
""","""      power: (numOf(j['power'])?.toDouble() ?? 1).clamp(minPower, maxPower),
      level: numOf(j['level']) == 1 ? 1 : 0,
"""),
("      other.power == power;","      other.power == power &&\n      other.level == level;"),
("Object.hash(tall, sillAt, glass, tint, light, power)","Object.hash(tall, sillAt, glass, tint, light, power, level)"),
("""  RoomDeck? deckAt(int x, int z) {""","""  /// How high the floor is that [o] is over (metres): 0, or the top of
  /// the deck along its wall there ([RoomOpening.level]).
  double floorOf(RoomOpening o) {
    if (o.level == 0) return 0;
    final l = lineOf(o);
    final (x, z) = switch (o.wall) {
      RoomWall.back => (o.at, l),
      RoomWall.front => (o.at, l - 1),
      RoomWall.left => (l, o.at),
      RoomWall.right => (l - 1, o.at),
    };
    return deckAt(x, z)?.height ?? 0;
  }

  RoomDeck? deckAt(int x, int z) {"""),
])
edit('lib/src/vault.dart',[
("""    if (o.wall.alongX == alongX) open = math.max(open, o.top);
""","""    // (One over a deck, in an end wall too: its corners under the arch;
    // a tall window there keeps its own shape clear of it.)
    if (o.wall.alongX == alongX ||
        (o.level == 1 && o.styleInfo?.tall == null)) {
      open = math.max(open, d.floorOf(o) + o.top);
    }
"""),
])
edit('lib/src/walk.dart',[
("""      final p = nearestFit(x, z, 0, reach: 3);""","""      final p = nearestFit(x, z, d.floorOf(o), reach: 3);"""),
("""  if (y < 0.5) {
    for (final w in d.openings) {
      if (w.kind != OpeningKind.door) continue;
""","""  {
    for (final w in d.openings) {
      if (w.kind != OpeningKind.door) continue;
      // (Off a deck, from the deck.)
      if (w.level == 0 ? y >= 0.5 : (d.floorOf(w) - y).abs() > 0.5) continue;
"""),
])
edit('lib/src/logic.dart',[
("""        t.height - 0.04,
        z + math.cos(a) * 0.12,""","""        y + t.height - 0.04,
        z + math.cos(a) * 0.12,"""),
("""    w.top - 0.2,
""","""    d.floorOf(w) + w.top - 0.2,
"""),
])
edit('lib/src/rules.dart',[
("""    } else {
      cy = 0;
    }
  } else if (t.mount == RoomMount.ceiling) {""","""    } else {
      // (The floor of its level: a deck's top, for a thing over one.)
      cy = y;
    }
  } else if (t.mount == RoomMount.ceiling) {"""),
("""/// front of it, or as deep as it is wide when it swings in.
Set<(int, int)> doorCells(RoomDesign d) {""","""/// front of it, or as deep as it is wide when it swings in; those of
/// the doors on [level] (0 the floor, 1 the decks).
Set<(int, int)> doorCells(RoomDesign d, [int level = 0]) {"""),
("""    if (o.kind != OpeningKind.door) continue;
    // (A roll-up""","""    if (o.kind != OpeningKind.door || o.level != level) continue;
    // (A roll-up"""),
("""  if (level == 0 && !t.cover && doorCells(d).intersection(cells).isNotEmpty) {""","""  if (!t.cover && doorCells(d, level).intersection(cells).isNotEmpty) {"""),
("""  if (level == 1) return _checkDeck(d, t, others, x, z, turn);
  if (t.mount == RoomMount.wall) return _checkWall(d, t, others, x, z, turn);
""","""  if (t.mount == RoomMount.wall) {
    return _checkWall(d, t, others, x, z, turn, level);
  }
  if (level == 1) return _checkDeck(d, t, others, x, z, turn);
"""),
("/// A thing on a deck: floor things only, its footprint on one deck, off\n/// the stairs' landings.","/// A thing standing on a deck: its footprint on one deck, off the\n/// stairs' landings (one on the wall over a deck: [_checkWall])."),
("    return const PlaceCheck.no('Only floor things go on a deck');","    return const PlaceCheck.no('Nothing hangs over a deck');"),
("""  int z,
  int turn,
) {
  String? problem;""","""  int z,
  int turn, [
  int level = 0,
]) {
  String? problem;"""),
("""    if (cells.any((c) => d.deckAt(c.$1, c.$2) != null)) {
      problem ??= 'The deck is in the way';
      continue;
    }
    // (Under""","""    var foot = 0.0;
    if (level == 1) {
      // (On the wall over a deck: all along one, under the ceiling.)
      final k = d.deckAt(cells.first.$1, cells.first.$2);
      if (k == null || !cells.every((c) => k.covers(c.$1, c.$2))) {
        problem ??= 'There is no deck along the wall there';
        continue;
      }
      foot = k.height;
      if (!d.outdoor && foot + t.height > d.wallHeight - 0.02) {
        problem ??= 'The ceiling is too low up there';
        continue;
      }
    } else if (cells.any((c) {
      // (Under a gallery: what is low enough to go under it.)
      final k = d.deckAt(c.$1, c.$2);
      return k != null &&
          (k.solid || t.height > k.height - RoomDeck.slab - 0.05);
    })) {
      problem ??= 'The deck is in the way';
      continue;
    }
    // (Under"""),
("        t.height > d.height - rise + 1e-6) {","        foot + t.height > d.height - rise + 1e-6) {"),
("    final why = _wallClash(d, t, others, x, z, at);\n    if (why == null) return PlaceCheck.ok(turn: at);","    final why = _wallClash(d, t, others, x, z, at, level);\n    if (why == null) return PlaceCheck.ok(turn: at, y: foot);"),
("""  int z,
  int at,
) {
  final wall = wallOfTurn(at);""","""  int z,
  int at,
  int level,
) {
  final wall = wallOfTurn(at);"""),
("""    if (o.wall == wall &&
        d.lineOf(o) == line &&
        o.at < a + n &&""","""    if (o.wall == wall &&
        o.level == level &&
        d.lineOf(o) == line &&
        o.at < a + n &&"""),
("""    if (ot?.mount != RoomMount.wall || wallOfTurn(o.turn) != wall) continue;
    if (wall""","""    if (ot?.mount != RoomMount.wall || wallOfTurn(o.turn) != wall) continue;
    if (o.level != level) continue;
    if (wall"""),
("""          x.wall == r.wall &&
          out.lineOf(x) == line &&""","""          x.wall == r.wall &&
          x.level == r.level &&
          out.lineOf(x) == line &&"""),
("""  out = out.copyWith(decks: _decks(out, d.decks, ids));
""","""  out = out.copyWith(decks: _decks(out, d.decks, ids));
  // (A door or window over a deck: with its deck along it, and room
  // under the ceiling.)
  if (openings.any((o) => o.level == 1 && raisedProblem(out, o) != null)) {
    out = out.copyWith(
      openings: [
        for (final o in openings)
          if (o.level == 0 || raisedProblem(out, o) == null) o,
      ],
    );
  }
"""),
("""      (o) =>
          o.top > under - 0.05 &&""","""      (o) =>
          o.level == 0 &&
          o.top > under - 0.05 &&"""),
("""/// [o] moved to where a cursor on cell ([x], [z]) puts it: on the
/// nearest run of wall, its first cell at the cursor's place along that
/// wall (kept off the corners).
RoomOpening openingAtCursor(RoomDesign d, RoomOpening o, int x, int z) {
  final r = nearestRun(d, x, z, o);
  if (r == null) return o;""","""/// The least height over a deck a door or window there needs (metres).
const raisedHeadroom = 2.2;

/// Why [o] cannot be over a deck ([RoomOpening.level] 1; null: it can).
String? raisedProblem(RoomDesign d, RoomOpening o) {
  if (d.outdoor) return 'Outdoors the walls are a fence';
  final cells = openingCells(d, o);
  final k = d.deckAt(cells.first.$1, cells.first.$2);
  if (k == null || !cells.every((c) => k.covers(c.$1, c.$2))) {
    return 'There is no deck along the wall there';
  }
  return k.height + raisedHeadroom > d.wallHeight + 1e-6
      ? 'The ceiling is too low up there'
      : null;
}

/// [o] moved to where a cursor on cell ([x], [z]) puts it: on the
/// nearest run of wall, its first cell at the cursor's place along that
/// wall (kept off the corners); over the deck there with [level] 1.
RoomOpening openingAtCursor(
  RoomDesign d,
  RoomOpening o,
  int x,
  int z, [
  int level = 0,
]) {
  o = o.copyWith(level: level);
  final r = nearestRun(d, x, z, o);
  if (r == null) return o;"""),
("""RoomOpening? openingAt(RoomDesign d, int x, int z) {
  for (final o in d.openings) {
    if (""","""/// ([level]: only one over that floor).
RoomOpening? openingAt(RoomDesign d, int x, int z, {int? level}) {
  for (final o in d.openings) {
    if (level != null && o.level != level) continue;
    if ("""),
("""  for (final x in others) {
    if (x.wall == o.wall &&
""","""  if (o.level == 1) {
    final why = raisedProblem(d, o);
    if (why != null) return (null, why);
  }
  for (final x in others) {
    if (x.wall == o.wall &&
        x.level == o.level &&
"""),
("""    return (null, 'It does not fit there');
  }
  if (r.objects.length""","""    return (null, 'It does not fit there');
  }
  if (r.decks.length != d.decks.length) {
    return (null, 'The deck is in the way');
  }
  if (r.objects.length"""),
])
edit('lib/src/openings.dart',[])
edit('lib/src/window_build.dart',[
("""/// How high the wall of [run] is over opening [o], its hole from [u0] to
/// [u1]: the wall's height; under""","""/// How high the wall of [run] is over the floor opening [o] is on
/// ([RoomDesign.floorOf]), its hole from [u0] to [u1]: the wall's
/// height; under"""),
("""  final h = d.wallHeight, shape = o.styleInfo?.tall;
  if (shape == null) return h;""","""  final foot = d.floorOf(o);
  final h = d.wallHeight - foot, shape = o.styleInfo?.tall;
  if (shape == null) return h;"""),
("""    return h - rise + rise * math.sqrt(1 - s * s);
  }
""","""    return h - rise + rise * math.sqrt(1 - s * s);
  }

  // (All of it over that floor: the arch springs that much lower.)
"""),
("""  final (y0, y1) = o.style == null
      ? (o.bottom, o.top)
      : openingSpan(o, u1 - u0, _roomOver(d, run, o, u0, u1));
  return (run""","""  final (y0, y1) = _spanOver(d, run, o, u0, u1);
  return (run"""),
("""/// Opening [o]'s place: its run""","""/// Opening [o]'s hole up the wall of [run] over the room's floor, its
/// bottom and top, from [u0] to [u1] along it.
(double, double) _spanOver(
  RoomDesign d,
  WallRun run,
  RoomOpening o,
  double u0,
  double u1,
) {
  final foot = d.floorOf(o);
  final (y0, y1) = o.style == null
      ? (o.bottom, o.top)
      : openingSpan(o, u1 - u0, _roomOver(d, run, o, u0, u1));
  return (foot + y0, foot + y1);
}

/// Opening [o]'s place: its run"""),
])
edit('lib/src/build.dart',[
("ob.on != null || ob.level != 0) continue;","ob.on != null || ob.level != o.level) continue;"),
("      final (y0, y1) = openingSpan(o, l, d.wallHeight);","      final (y0, y1) = openingSpan(o, l, d.wallHeight - d.floorOf(o));"),
("        ? Vector3(a - d.widthM / 2, 0, l - d.depthM / 2)\n        : Vector3(l - d.widthM / 2, 0, a - d.depthM / 2);","        ? Vector3(a - d.widthM / 2, d.floorOf(o), l - d.depthM / 2)\n        : Vector3(l - d.widthM / 2, d.floorOf(o), a - d.depthM / 2);"),
("""        final (y0, y1) = o.style == null
            ? (o.bottom, o.top)
            : openingSpan(o, b - a, _roomOver(d, run, o, a, b));
        return (a, b, y0, y1);""","""        final (y0, y1) = _spanOver(d, run, o, a, b);
        return (a, b, y0, y1);"""),
# columns
("""  final cols = <(double, double, RoomOpening?)>[];
  var u = convex ? -t : t;
  for (final (o, a, b) in openings) {
    if (a > u + 1e-6) cols.add((u, a, null));
    cols.add((a, b, o));
    u = b;
  }
  final end = f.len;
  if (end > u + 1e-6) cols.add((u, end, null));
""","""  // (Doors and windows over one another, off a deck and under it, are one
  // column, by its first: [stacked].)
  List<(double, double, RoomOpening?)> columns(
    List<(RoomOpening, double, double)> openings,
    double from,
    double to, {
    Map<RoomOpening, List<(RoomOpening, double, double)>>? stacks,
  }) {
    final cols = <(double, double, RoomOpening?)>[];
    var u = from;
    for (final (o, a, b) in openings) {
      if (a < u - 1e-6 && cols.isNotEmpty && cols.last.$3 != null) {
        final (p, _, first) = cols.removeLast();
        (stacks![first!] ??= [
          openings.firstWhere((x) => x.$1 == first),
        ]).add((o, a, b));
        u = math.max(u, b);
        cols.add((p, u, first));
        continue;
      }
      if (a > u + 1e-6) cols.add((u, a, null));
      cols.add((a, b, o));
      u = b;
    }
    if (to > u + 1e-6) cols.add((u, to, null));
    return cols;
  }

  final stacked = <RoomOpening, List<(RoomOpening, double, double)>>{};
  final start = convex ? -t : t, end = f.len;
  final cols = columns(openings, start, end, stacks: stacked);
"""),
("""  final doors = <RoomPart>[];
  for (final (i, (u0, u1, o)) in cols.indexed) {
    final prevOpen = i > 0 && cols[i - 1].$3 != null;
    final nextOpen = i < cols.length - 1 && cols[i + 1].$3 != null;
    if (o == null) {
      rect(
        u0,
        u1,
        0,
        h,
""","""  final doors = <RoomPart>[];
  // The columns [cols] of the wall from [low] up to [h].
  void build(
    List<(double, double, RoomOpening?)> cols,
    double low,
    double h, {
    bool whole = true,
  }) {
  for (final (i, (u0, u1, o)) in cols.indexed) {
    final prevOpen = i > 0 && cols[i - 1].$3 != null;
    final nextOpen = i < cols.length - 1 && cols[i + 1].$3 != null;
    if (o == null) {
      rect(
        u0,
        u1,
        low,
        h,
"""),
("        left: (i == 0 && convex) || prevOpen,","        left: (i == 0 && convex && whole) || prevOpen,"),
("""    if (d.outdoor) continue;
    final (y0, y1) = o.style == null
        ? (o.bottom, o.top)
        : openingSpan(o, u1 - u0, _roomOver(d, run, o, u0, u1));
    final shape = _holeShape(o, u0, u1 - u0, y0, y1);
    if (y0 > 0) {
      rect(
        u0,
        u1,
        0,
        y0,""","""    if (d.outdoor) continue;
    if (whole && stacked[o] != null) {
      // (One over another: the wall under the upper ones' floor, with
      // the lower ones in it, and the wall over it.)
      final all = stacked[o]!;
      final cut = all
          .where((x) => x.$1.level == 1)
          .map((x) => d.floorOf(x.$1))
          .reduce(math.min);
      for (final level in const [0, 1]) {
        build(
          columns([
            for (final x in all)
              if (x.$1.level == level) x,
          ], u0, u1),
          level == 0 ? 0 : cut,
          level == 0 ? cut : h,
          whole: false,
        );
      }
      continue;
    }
    final foot = d.floorOf(o);
    final (y0, y1) = _spanOver(d, run, o, u0, u1);
    final shape = _holeShape(o, u0, u1 - u0, y0, y1);
    if (y0 > low) {
      rect(
        u0,
        u1,
        low,
        y0,"""),
("""    doors.add(
      o.style == null
          ? _openingPart(o, u0, u1, doorSwingLimit(d, o))
          : _styledOpening(
              o,
              u0,
              u1,
              _roomOver(d, run, o, u0, u1),
              doorSwingLimit(d, o),
            ),
    );
  }
""","""    final part = o.style == null
          ? _openingPart(o, u0, u1, doorSwingLimit(d, o))
          : _styledOpening(
              o,
              u0,
              u1,
              _roomOver(d, run, o, u0, u1),
              doorSwingLimit(d, o),
            );
    // (Over a deck: up at its floor.)
    if (foot > 0) {
      part.position.y = foot;
      part.extras['floor'] = round4(foot);
    }
    doors.add(part);
  }
  }

  build(cols, 0, h);
"""),
("""  final stubB = MeshBuilder(), stubShell = MeshBuilder();
  final sh = math.min(stubHeight, h);
  for (final (i, (u0, u1, o)) in cols.indexed) {""","""  final stubB = MeshBuilder(), stubShell = MeshBuilder();
  final sh = math.min(stubHeight, h);
  // (Those over a deck do not come down to it.)
  final low = openings.every((x) => x.$1.level == 0)
      ? cols
      : columns([
          for (final x in openings)
            if (x.$1.level == 0) x,
        ], start, end);
  for (final (i, (u0, u1, o)) in low.indexed) {"""),
("    final prevDoor = i > 0 && cols[i - 1].$3?.kind == OpeningKind.door;","    final prevDoor = i > 0 && low[i - 1].$3?.kind == OpeningKind.door;"),
("""        i < cols.length - 1 && cols[i + 1].$3?.kind == OpeningKind.door;""","""        i < low.length - 1 && low[i + 1].$3?.kind == OpeningKind.door;"""),
])

if bad:
    for b in bad: print(b)
else:
    for p,t in ALL.items(): open(p,'w').write(t)
    print('ok')
