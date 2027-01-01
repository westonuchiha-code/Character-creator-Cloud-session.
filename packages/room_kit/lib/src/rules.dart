/// Where things can go: the grid, stacking on surfaces, the cap on
/// objects, doors kept clear, and repairing a design read from a file.
///
/// Stacking: a [RoomObjectType.small] object (a lamp, a mug, a TV) put
/// where a surface stands (a table, a desk, a crate) stands on it, if its
/// footprint fits inside the surface's; one level only (nothing stands on
/// something that stands on something). Anything else stands on the
/// floor, and floor things do not overlap, except a rug, which lies
/// under them. The cells a door needs to open stay clear.
library;

import 'dart:math' as math;

import 'build.dart' show buildingsNear;
import 'catalogue.dart';
import 'design.dart';
import 'finishes.dart' show FinishUse, roomFinish;
import 'logic.dart' show statesOf;
import 'object_index.dart';
import 'room_cars.dart' show isCarType;
import 'platform_fit.dart' show platformIn, platformTypeAt;
import 'platforms.dart' show isPlatformType, platformFramePit, platformOverPit;
import 'room_items.dart' show isItemType, roomItemDesign;
import 'vault.dart';
import 'windows.dart' show windowGlass, windowTints;
import 'read.dart';

/// The cells [o] covers.
Set<(int, int)> objectCells(PlacedObject o) {
  final t = roomObjectType(o.type);
  if (t == null) return const {};
  return footprintCells(t, o.x, o.z, o.turn);
}

Set<(int, int)> footprintCells(RoomObjectType t, int x, int z, int turn) {
  final (w, d) = t.footprint(turn);
  return {
    for (var i = 0; i < w; i++)
      for (var j = 0; j < d; j++) (x + i, z + j),
  };
}

/// The cells a crowned thing (a tree, [RoomObjectType.crown]) of [t]
/// at ([x], [z]) turned [turn] reaches over (empty: no crown): every
/// cell its crown's reach runs into by more than a few centimetres.
Set<(int, int)> crownCells(RoomObjectType t, int x, int z, int turn) {
  final c = t.crown;
  if (c == null) return const {};
  final (w, dd) = t.footprint(turn);
  // (Its middle, in cells; its reach turned as the object turns: a
  // quarter turn takes (x, z) to (z, -x).)
  final mx = x + w / 2, mz = z + dd / 2;
  var (ax, az, bx, bz) = (c.x0, c.z0, c.x1, c.z1);
  for (var i = 0; i < turn % 4; i++) {
    (ax, az, bx, bz) = (az, -bx, bz, -ax);
  }
  const cell = RoomDesign.cell, give = 0.03;
  final x0 = (mx + (ax + give) / cell).floor();
  final x1 = (mx + (bx - give) / cell).ceil();
  final z0 = (mz + (az + give) / cell).floor();
  final z1 = (mz + (bz - give) / cell).ceil();
  return {
    for (var i = x0; i < x1; i++)
      for (var j = z0; j < z1; j++) (i, j),
    ...footprintCells(t, x, z, turn),
  };
}

/// [o] as the Creator holds it: an object with states but none set (a
/// design written by hand or by a game) starts in its type's starting
/// state, with the flags that go with it, as [repairRoom] sets it. One
/// whose state is set is [o] itself, unchanged.
PlacedObject startedObject(RoomObjectType t, PlacedObject o) {
  final states = t.tags.states;
  if (states.isEmpty || states.contains(o.value)) return o;
  final flags = {...o.state};
  for (final e in t.tags.startState.entries) {
    if (flags[e.key] is! bool) flags[e.key] = e.value;
  }
  return o.copyWith(state: flags).withValue(t.tags.valueFor(flags));
}

/// [d] with each object [startedObject] ([d] itself when every object
/// with states has one set).
RoomDesign withStartStates(RoomDesign d) {
  var changed = false;
  final objects = [
    for (final o in d.objects)
      if (roomObjectType(o.type) case final t?)
        () {
          final s = startedObject(t, o);
          if (!identical(s, o)) changed = true;
          return s;
        }()
      else
        o,
  ];
  return changed ? d.copyWith(objects: objects) : d;
}

/// Where [o] stands in the room: its middle on the floor or on what it
/// stands on (x, y, z, metres) and its turn (radians about +y).
(double, double, double, double) objectPlacement(RoomDesign d, PlacedObject o) {
  final t = roomObjectType(o.type);
  if (t == null) {
    final (x, z) = d.cellCentre(o.x, o.z);
    return (x, 0, z, turnAngle(o.turn));
  }
  return objectPose(d, t, o.x, o.z, o.turn, standHeight(d, o));
}

/// Where an object of type [t] at ([x], [z]) turned [turn] stands, its
/// feet at [y] (what it stands on): the footprint's middle; a wall
/// thing's back on its wall; a ceiling thing hanging from the ceiling.
(double, double, double, double) objectPose(
  RoomDesign d,
  RoomObjectType t,
  int x,
  int z,
  int turn,
  double y,
) {
  final (w, dd) = t.footprint(turn);
  var (cx, cz) = d.cellCentre(x + (w - 1) / 2, z + (dd - 1) / 2);
  var cy = y;
  if (t.mount == RoomMount.wall) {
    // (Back half a cell: the wall's face.)
    const h = RoomDesign.cell / 2;
    switch (turn % 4) {
      case 0:
        cz -= h;
      case 1:
        cx -= h;
      case 2:
        cz += h;
      case 3:
        cx += h;
    }
    // (On a fence: the fence's foot there (it follows the ground), and
    // lowered to the fence's top if it is taller: fenceFit.)
    if (d.outdoor) {
      final (ground, drop) = fenceFit(d, t, cx, cz, turn) ?? (0.0, 0.0);
      cy = ground - drop;
    } else {
      // (The floor of its level: a deck's top, for a thing over one.)
      cy = y;
    }
  } else if (t.mount == RoomMount.ceiling) {
    cy = d.height;
  }
  return (cx, cy, cz, turnAngle(turn));
}

/// The wall a wall thing turned [turn] hangs on (its back to it).
RoomWall wallOfTurn(int turn) => switch (turn % 4) {
  0 => RoomWall.back,
  1 => RoomWall.left,
  2 => RoomWall.front,
  _ => RoomWall.right,
};

/// Whether a wall thing of [t] at ([x], [z]) turned [turn] has its back
/// row along a wall of that turn's side (every cell of the row with no
/// floor behind it: one run of wall).
bool _onItsWall(RoomDesign d, RoomObjectType t, int x, int z, int turn) {
  if (!d.hasWalls) return false;
  final (w, dd) = t.footprint(turn);
  final (a, n) = _alongWall(t, x, z, turn);
  for (var i = a; i < a + n; i++) {
    final behind = switch (turn % 4) {
      0 => d.isFloor(i, z - 1),
      1 => d.isFloor(x - 1, i),
      2 => d.isFloor(i, z + dd),
      _ => d.isFloor(x + w, i),
    };
    if (behind) return false;
  }
  return true;
}

/// The grid line of the wall a wall thing turned [turn] hangs on.
int wallLineOf(RoomObjectType t, int x, int z, int turn) {
  final (w, dd) = t.footprint(turn);
  return switch (turn % 4) {
    0 => z,
    1 => x,
    2 => z + dd,
    _ => x + w,
  };
}

/// The run of wall a placed wall thing [o] hangs on (null: none, or not
/// a wall thing).
WallRun? wallRunOfObject(RoomDesign d, PlacedObject o) {
  final t = roomObjectType(o.type);
  if (t == null || t.mount != RoomMount.wall) return null;
  final (a, _) = _alongWall(t, o.x, o.z, o.turn);
  return d.runAt(wallOfTurn(o.turn), wallLineOf(t, o.x, o.z, o.turn), a);
}

/// The cells along its wall a wall thing covers ([at], [at] + [n]).
(int, int) _alongWall(RoomObjectType t, int x, int z, int turn) {
  final (w, dd) = t.footprint(turn);
  return turn.isEven ? (x, w) : (z, dd);
}

/// How high [o]'s feet are: the top of what it stands on, or the floor
/// of its level (0, or its deck's top).
double standHeight(RoomDesign d, PlacedObject o) =>
    levelHeight(d, o.level, o.x, o.z) + _groundOf(d, o) + _surfaceUnder(d, o);

/// The ground under a floor thing on level 0 (or under the thing it
/// stands on): the middle of its footprint (ground.dart).
double _groundOf(RoomDesign d, PlacedObject o) {
  if (o.level != 0 || !hasGround(d)) return 0;
  final b = o.on == null ? o : (d.object(o.on!) ?? o);
  final t = roomObjectType(b.type);
  if (t?.mount != RoomMount.floor) return 0;
  return footingUnder(d, t!, objectCells(b));
}

/// Where a floor thing of [t] on [cells] of [d] stands: the ground under
/// it ([groundUnder]), or, for a thing that floats ([RoomTags.afloat])
/// with water under any of its cells, the water's surface less its
/// draft (never under the ground there).
double footingUnder(
  RoomDesign d,
  RoomObjectType t,
  Iterable<(int, int)> cells,
) {
  final g = groundUnder(d, cells);
  final draft = t.tags.afloat;
  if (draft == null) return g;
  final s = waterUnder(d, cells);
  return s == null ? g : math.max(g, s - draft);
}

/// The highest water surface over the middle of any of [cells] of [d]
/// (null: none of them is in a lake or a river).
double? waterUnder(RoomDesign d, Iterable<(int, int)> cells) {
  if (d.waters.isEmpty) return null;
  double? best;
  for (final (x, z) in cells) {
    final (cx, cz) = d.cellCentre(x, z);
    final s = waterSurfaceAt(d, cx, cz);
    if (s != null && (best == null || s > best)) best = s;
  }
  return best;
}

/// How far the ground may rise across a floor thing's footprint before
/// it will not stand there (a step or a steep slope under it).
const maxGroundTilt = 0.26;

/// How far the ground may rise across [t]'s footprint in [d]: on a
/// terrain, trees, bushes, rocks and the rest of the nature set settle
/// into a slope up to [maxNatureTilt]; everything else [maxGroundTilt].
double groundTiltFor(RoomDesign d, RoomObjectType t) =>
    d.terrain != null && t.id.startsWith('nt') ? maxNatureTilt : maxGroundTilt;

/// See [groundTiltFor].
const maxNatureTilt = 0.7;

double _surfaceUnder(RoomDesign d, PlacedObject o) {
  final base = o.on == null ? null : d.object(o.on!);
  if (base == null) return 0;
  return roomObjectType(base.type)?.tags.surfaceTop ?? 0;
}

/// The floor's height at [level] over cell ([x], [z]): 0, or the top of
/// the deck there.
double levelHeight(RoomDesign d, int level, int x, int z) =>
    level == 0 ? 0 : (d.deckAt(x, z)?.height ?? 0);

/// The cells under deck [k] that its columns stand in: its corners and
/// every [columnEvery] cells along an open edge (floor beyond it), each
/// on such an edge, none on a stairs' landing nor in a pit it spans.
List<(int, int)> deckColumnCells(RoomDesign d, RoomDeck k) {
  // (A solid ledge stands on its own: none.)
  if (k.solid) return const [];
  final x1 = k.x + k.width - 1, z1 = k.z + k.depth - 1;
  bool open(int x, int z) =>
      (z == k.z && d.isFloor(x, z - 1)) ||
      (z == z1 && d.isFloor(x, z + 1)) ||
      (x == k.x && d.isFloor(x - 1, z)) ||
      (x == x1 && d.isFloor(x + 1, z));
  final landing = {for (final s in k.stairs) ...landingCells(k, s)};
  final out = <(int, int)>{};
  void at(int x, int z) {
    if (open(x, z) && !landing.contains((x, z)) && d.isGround(x, z)) {
      out.add((x, z));
    }
  }

  for (var x = k.x; x <= x1; x++) {
    if ((x - k.x) % columnEvery == 0 || x == x1) {
      at(x, k.z);
      at(x, z1);
    }
  }
  for (var z = k.z; z <= z1; z++) {
    if ((z - k.z) % columnEvery == 0 || z == z1) {
      at(k.x, z);
      at(x1, z);
    }
  }
  return out.toList()..sort((a, b) => a.$2 != b.$2 ? a.$2 - b.$2 : a.$1 - b.$1);
}

/// Cells between a deck's columns.
const columnEvery = 6;

/// The floor cells taken by stairs and ramps.
Set<(int, int)> stairCells(RoomDesign d) => {
  for (final k in d.decks)
    for (final s in k.stairs)
      if (s.base <= 0) ...s.cells(k),
};

/// The decks' cells taken by the stairs and ramps that come down on them
/// from a higher deck ([RoomStair.base]).
Set<(int, int)> deckStairCells(RoomDesign d) => {
  for (final k in d.decks)
    for (final s in k.stairs)
      if (s.base > 0) ...s.cells(k),
};

/// The row of cells just past the foot of flight [s] from [k] (kept
/// clear of pits and other flights: where someone steps off).
Set<(int, int)> stairFoot(RoomDeck k, RoomStair s) {
  final n = s.length(s.riseOf(k)), l = k.edgeLine(s.side);
  return {
    for (var a = s.at; a < s.at + s.width; a++)
      switch (s.side) {
        RoomWall.back => (a, l - 1 - n),
        RoomWall.front => (a, l + n),
        RoomWall.left => (l - 1 - n, a),
        RoomWall.right => (l + n, a),
      },
  };
}

/// Why pit [p] cannot be in [d]'s floor where it is (null: it can);
/// objects aside, which refuse to stand over it. A pit of the same id in
/// [d] does not count against it.
String? pitProblem(RoomDesign d, RoomPit p) {
  if (d.outdoor) return 'Pits are for indoor rooms';
  final cells = p.cells;
  if (!cells.every((c) => d.isFloor(c.$1, c.$2))) return 'Off the floor';
  if (doorCells(d).any(cells.contains)) return 'A door needs that space';
  for (final k in d.decks) {
    if (k.solid && cells.any((c) => k.covers(c.$1, c.$2))) {
      return 'A solid ledge stands there';
    }
    for (final s in k.stairs) {
      if (s.base > 0) continue;
      if (s.cells(k).any(cells.contains) ||
          stairFoot(k, s).any(cells.contains)) {
        return 'Stairs stand there';
      }
    }
  }
  for (final o in d.pits) {
    if (o.id == p.id) continue;
    if (p.overlaps(o)) return 'Another pit is there';
    if (p.spills(o)) return 'The liquid would run into the pit beside it';
    if (o.stairs.any((s) => o.stairTop(s).any(cells.contains))) {
      return 'The stairs beside it need that space';
    }
  }
  return null;
}

/// Why flight [s] cannot go down into pit [p] of [d] (null: it can).
String? pitStairProblem(RoomDesign d, RoomPit p, RoomStair s) {
  if (p.bottomless) return 'A bottomless pit has no floor to go down to';
  final (a0, a1) = p.edgeSpan(s.side);
  if (s.width > a1 - a0 || s.at < a0 || s.at + s.width > a1) {
    return 'Wider than the edge';
  }
  final run = s.length(p.deep);
  if (run >= (s.side.alongX ? p.depth : p.width)) {
    return 'The pit is too short for a flight that deep';
  }
  final solid = {
    for (final k in d.decks) ...[
      if (k.solid)
        for (var i = k.x; i < k.x + k.width; i++)
          for (var j = k.z; j < k.z + k.depth; j++) (i, j),
    ],
    ...stairCells(d),
  };
  for (final (x, z) in p.stairTop(s)) {
    if (!d.isGround(x, z) || solid.contains((x, z))) {
      return 'No floor at its top';
    }
  }
  final cells = {...p.stairCells(s)};
  for (final o in p.stairs) {
    if (o.id != s.id && p.stairCells(o).any(cells.contains)) {
      return 'Other stairs are there';
    }
  }
  return null;
}

/// Pits made whole: inside the room, sizes and depths in range and in
/// steps, known finishes, none where it cannot be ([pitProblem]), their
/// flights where they fit.
List<RoomPit> _pits(RoomDesign d, List<RoomPit> pits, Set<String> ids) {
  double steps(double v, double lo, double hi, double by) =>
      ((v.clamp(lo, hi) / by).round() * by * 1000).round() / 1000;
  String? finish(String? id) =>
      id != null &&
          (roomFinish(id, FinishUse.walls).id == id ||
              roomFinish(id, FinishUse.floor).id == id)
      ? id
      : null;
  var out = d.copyWith(pits: const []);
  final stairs = <String, List<RoomStair>>{};
  for (final p in pits) {
    if (out.pits.length >= RoomDesign.maxPits || !ids.add(p.id)) continue;
    final w = p.width.clamp(1, d.width), dp = p.depth.clamp(1, d.depth);
    final deep = steps(
      p.deep,
      RoomPit.minDeep,
      RoomPit.maxDeep,
      RoomPit.deepStep,
    );
    final r = p.copyWith(
      x: p.x.clamp(0, d.width - w),
      z: p.z.clamp(0, d.depth - dp),
      width: w,
      depth: dp,
      deep: deep,
      walls: () => finish(p.walls),
      floor: () => finish(p.floor),
      level: steps(p.level, RoomPit.minLevel, deep - 0.1, RoomPit.levelStep),
      stairs: const [],
    );
    if (pitProblem(out, r) != null) continue;
    stairs[r.id] = p.stairs;
    out = out.copyWith(pits: [...out.pits, r]);
  }
  // (Their flights once every pit is known: a flight's top is floor.)
  for (final p in out.pits) {
    for (final s in stairs[p.id] ?? const <RoomStair>[]) {
      final now = out.pit(p.id)!;
      if (now.stairs.length >= RoomPit.maxStairs || !ids.add(s.id)) continue;
      final (a0, a1) = p.edgeSpan(s.side);
      final sw = s.width.clamp(RoomStair.minWidth, RoomStair.maxWidth);
      if (sw > a1 - a0) continue;
      final t = s.copyWith(width: sw, at: s.at.clamp(a0, a1 - sw), base: 0);
      if (pitStairProblem(out, now, t) != null) continue;
      out = out.withPit(now.copyWith(stairs: [...now.stairs, t]));
    }
  }
  return out.pits;
}

/// The cells inside the room that each door needs clear: a cell deep in
/// front of it, or as deep as it is wide when it swings in; those of
/// the doors on [level] (0 the floor, 1 the decks).
Set<(int, int)> doorCells(RoomDesign d, [int level = 0]) {
  final out = <(int, int)>{};
  for (final o in d.openings) {
    if (o.kind != OpeningKind.door || o.level != level) continue;
    // (A roll-up shutter needs a cell in front; a leaf its swing.)
    final deep = o.swingIn && o.hinged && !d.outdoor ? o.width : 1;
    final l = d.lineOf(o);
    for (var a = o.at; a < o.at + o.width; a++) {
      for (var k = 0; k < deep; k++) {
        out.add(switch (o.wall) {
          RoomWall.back => (a, l + k),
          RoomWall.front => (a, l - 1 - k),
          RoomWall.left => (l + k, a),
          RoomWall.right => (l - 1 - k, a),
        });
      }
    }
  }
  return out;
}

/// Whether an object can go somewhere, and on what.
class PlaceCheck {
  const PlaceCheck.ok({this.on, this.y = 0, this.turn}) : problem = null;
  const PlaceCheck.no(String this.problem) : on = null, y = 0, turn = null;

  /// The turn it goes down at (a wall thing faces out from its wall;
  /// null: as asked).
  final int? turn;

  /// What is wrong, in words (null: it fits).
  final String? problem;

  /// The object it would stand on (null: the floor).
  final String? on;

  /// How high its feet would be.
  final double y;

  bool get fits => problem == null;
}

/// Whether an object of type [type] can go at ([x], [z]) turned [turn]
/// quarter turns on [level] (0 the floor, 1 a deck) ([moving]: the id of
/// an object being moved, which does not count against itself or the
/// cap; [among]: [d]'s objects, indexed already).
PlaceCheck checkPlace(
  RoomDesign d,
  String type,
  int x,
  int z,
  int turn, {
  String? moving,
  int level = 0,
  ObjectIndex? among,
}) {
  final t = roomObjectType(type);
  if (t == null) return const PlaceCheck.no('Unknown object');
  final index = among ?? ObjectIndex.of(d.objects);
  final count = moving == null
      ? index.length
      : d.objects.where((o) => o.id != moving).length;
  if (count >= d.objectCap) {
    return const PlaceCheck.no('The room is full');
  }
  if (t.mount == RoomMount.wall) {
    return _checkWall(
      d,
      t,
      [
        for (final o in index.onWalls)
          if (o.id != moving) o,
      ],
      x,
      z,
      turn,
      level,
    );
  }
  final cells = footprintCells(t, x, z, turn);
  // (What stands near enough to be in its way, or it in theirs.)
  final others = index.near([
    ...cells,
    ...crownCells(t, x, z, turn),
  ], but: moving);
  if (level == 1) return _checkDeck(d, t, others, x, z, turn);
  for (final (cx, cz) in cells) {
    if (!d.isFloor(cx, cz)) return const PlaceCheck.no('Off the floor');
  }
  if (t.mount == RoomMount.ceiling) {
    if (d.hasSky) return const PlaceCheck.no('There is no ceiling');
    if (cells.any((c) => d.deckAt(c.$1, c.$2) != null)) {
      return const PlaceCheck.no('The deck is in the way');
    }
    // (Only other ceiling things are in its way.)
    for (final o in others) {
      if (roomObjectType(o.type)?.mount != RoomMount.ceiling) continue;
      if (objectCells(o).intersection(cells).isNotEmpty) {
        return const PlaceCheck.no('Something hangs there');
      }
    }
    // (Its cursor stays on the floor; it hangs from the ceiling.)
    return const PlaceCheck.ok();
  }
  if (d.pits.isNotEmpty) {
    // (A platform may hang in the air over one.)
    if (!platformOverPit(type) &&
        cells.any((c) => d.pitAt(c.$1, c.$2) != null)) {
      return PlaceCheck.no(
        isPlatformType(type) ? platformFramePit : 'There is a pit there',
      );
    }
    if (d.pits.any(
      (p) => p.stairs.any((s) => p.stairTop(s).any(cells.contains)),
    )) {
      return const PlaceCheck.no('The stairs need that space');
    }
  }
  if (stairCells(d).intersection(cells).isNotEmpty) {
    return const PlaceCheck.no('The stairs are there');
  }
  for (final k in d.decks) {
    if (deckColumnCells(d, k).any(cells.contains)) {
      return const PlaceCheck.no('A column is there');
    }
    if (k.solid && level == 0 && cells.any((c) => k.covers(c.$1, c.$2))) {
      return const PlaceCheck.no('The ledge is solid there');
    }
  }
  for (final (cx, cz) in cells) {
    final k = d.deckAt(cx, cz);
    if (k != null && k.height - RoomDeck.slab < _underDeck) {
      return const PlaceCheck.no('The deck is too low over there');
    }
  }
  final (lo, hi) = groundSpan(d, cells);
  // (A thing afloat on water does not stand on the bed: however it
  // falls away under the water, it is not too steep.)
  final floats = t.tags.afloat != null && waterUnder(d, cells) != null;
  if (!floats && hi - lo > groundTiltFor(d, t)) {
    return const PlaceCheck.no('The ground is too steep there');
  }
  return _crowned(
    d,
    t,
    others,
    x,
    z,
    turn,
    0,
    _onFloorOrSurface(d, t, others, cells, 0, footingUnder(d, t, cells)),
  );
}

/// [fits] unless a crown is in the way: [t]'s own (on the floor, clear
/// of walls, decks, doors, tall things and other crowns), or another
/// thing's crown over where [t] would stand taller than its underside.
PlaceCheck _crowned(
  RoomDesign d,
  RoomObjectType t,
  List<PlacedObject> others,
  int x,
  int z,
  int turn,
  int level,
  PlaceCheck fits,
) {
  if (!fits.fits || t.mount != RoomMount.floor) return fits;
  final cells = footprintCells(t, x, z, turn);
  final mine = crownCells(t, x, z, turn);
  final under = t.crown == null ? 0.0 : fits.y + t.crown!.from;
  final top = fits.y + t.height;
  if (mine.isNotEmpty) {
    final own = level == 1 ? d.deckAt(x, z) : null;
    for (final (cx, cz) in mine) {
      if (!d.isFloor(cx, cz)) {
        return const PlaceCheck.no('No room for its crown');
      }
      final k = d.deckAt(cx, cz);
      if (level == 1 && (own == null || !own.covers(cx, cz))) {
        return const PlaceCheck.no('Its crown is off the deck');
      }
      if (level == 0 && k != null && k.height - RoomDeck.slab < top) {
        return const PlaceCheck.no('The deck is in the way of its crown');
      }
    }
    if (level == 0 && under < 2.2 && doorCells(d).any(mine.contains)) {
      return const PlaceCheck.no('A door needs that space');
    }
  }
  for (final o in others) {
    final ot = roomObjectType(o.type);
    if (ot == null || ot.mount == RoomMount.ceiling || ot.cover) continue;
    // (A wall thing hangs high on its wall: always in a crown's way.
    // How high the others stand is worked out only where they meet: it
    // reads the land, and a wood has hundreds.)
    if (mine.isNotEmpty &&
        objectCells(o).any(mine.contains) &&
        (ot.mount == RoomMount.wall || standHeight(d, o) + ot.height > under)) {
      return const PlaceCheck.no('Something tall is under its crown');
    }
    final c = ot.crown;
    if (c == null || ot.mount != RoomMount.floor) continue;
    final reach = crownCells(ot, o.x, o.z, o.turn);
    if (mine.isNotEmpty && reach.any(mine.contains)) {
      return const PlaceCheck.no('Two crowns would meet');
    }
    if (reach.any(cells.contains) && top > standHeight(d, o) + c.from) {
      return const PlaceCheck.no("A tree's crown is in the way");
    }
  }
  return fits;
}

/// Headroom an object needs to go under a deck (metres).
const _underDeck = 2.0;

/// On a surface standing on [level] (feet at [y]) if it is small and one
/// is under it, else on that level's floor, clear of other things.
PlaceCheck _onFloorOrSurface(
  RoomDesign d,
  RoomObjectType t,
  List<PlacedObject> others,
  Set<(int, int)> cells,
  int level,
  double y,
) {
  others = [
    for (final o in others)
      if (o.level == level) o,
  ];
  // On a surface?
  if (t.small) {
    for (final b in others) {
      final bt = roomObjectType(b.type);
      if (bt?.tags.surfaceTop == null || b.on != null || bt!.cover) continue;
      if (bt.mount != RoomMount.floor) continue;
      final under = objectCells(b);
      if (!under.containsAll(cells)) continue;
      for (final o in others) {
        if (o.on == b.id && objectCells(o).intersection(cells).isNotEmpty) {
          return const PlaceCheck.no('Something is there');
        }
      }
      return PlaceCheck.ok(on: b.id, y: y + bt.tags.surfaceTop!);
    }
  }
  // On the floor.
  for (final o in others) {
    if (o.on != null) continue;
    final ot = roomObjectType(o.type);
    if (ot == null || ot.mount != RoomMount.floor) continue;
    // (A rug lies under things; two rugs do not overlap.)
    if (ot.cover != t.cover) continue;
    if (objectCells(o).intersection(cells).isNotEmpty) {
      return const PlaceCheck.no('Something is in the way');
    }
  }
  if (!t.cover && doorCells(d, level).intersection(cells).isNotEmpty) {
    return const PlaceCheck.no('A door needs that space');
  }
  // (Outdoors: the way into a building kept clear.)
  if (level == 0 && !t.cover && d.buildings.isNotEmpty) {
    for (final (cx, cz) in cells) {
      final (x, z) = d.cellCentre(cx, cz);
      if (inDoorway(d, x, z, margin: RoomDesign.cell / 2 - 0.01)) {
        return const PlaceCheck.no('The way into a building is there');
      }
    }
  }
  return PlaceCheck.ok(y: y);
}

/// How far out (metres) in front of a building's ground-floor door, and
/// past either side of it, nothing may stand: the way in kept clear.
const doorwayClearDepth = 1.5, doorwayClearSide = 0.3;

/// Whether room-space ([x], [z]) of [d] lies in front of one of its
/// buildings' ground-floor doors (a gate, a garage door), where nothing
/// may stand; [margin] (metres) widens it.
bool inDoorway(RoomDesign d, double x, double z, {double margin = 0}) {
  for (final b in buildingsNear(d, x, z)) {
    for (final pc in buildingPieces(b)) {
      if (pc.onTop) continue;
      final body = pc.body;
      final (x0, z0, x1, z1) = buildingRect(d, body);
      final s = math.sin(body.facing.yaw), c = math.cos(body.facing.yaw);
      final dx = x - (x0 + x1) / 2, dz = z - (z0 + z1) / 2;
      // (Into its own space: its front toward +z.)
      final lx = dx * c - dz * s, lz = dx * s + dz * c;
      final plan = BuildingPlan(body);
      for (final o in buildingDoors(body)) {
        if (o.floor != 0) continue;
        if (o.side != DoorSide.front) {
          // (Out past its step.)
          final a = o.side.along(lx - o.x, lz - o.z);
          final out = o.side.out(lx - o.x, lz - o.z);
          if (a.abs() <= o.width / 2 + doorwayClearSide + margin &&
              out >= -margin &&
              out <=
                  (plan.lift > 0 ? doorStep(plan.lift).reach : 0) +
                      doorwayClearDepth +
                      margin) {
            return true;
          }
          continue;
        }
        // (From the foot of a porch's steps.)
        final out = plan.porch ? plan.dz / 2 : o.z;
        if ((lx - o.x).abs() <= o.width / 2 + doorwayClearSide + margin &&
            lz >= o.z - margin &&
            lz <= out + doorwayClearDepth + margin) {
          return true;
        }
      }
    }
  }
  return false;
}

/// A thing standing on a deck: its footprint on one deck, off the
/// stairs' landings (one on the wall over a deck: [_checkWall]).
PlaceCheck _checkDeck(
  RoomDesign d,
  RoomObjectType t,
  List<PlacedObject> others,
  int x,
  int z,
  int turn,
) {
  if (t.mount != RoomMount.floor) {
    return const PlaceCheck.no('Nothing hangs over a deck');
  }
  final cells = footprintCells(t, x, z, turn);
  final k = d.deckAt(x, z);
  if (k == null || !cells.every((c) => k.covers(c.$1, c.$2))) {
    return const PlaceCheck.no('Off the deck');
  }
  for (final s in k.stairs) {
    if (landingCells(k, s).intersection(cells).isNotEmpty) {
      return const PlaceCheck.no('The stairs need that space');
    }
  }
  if (deckStairCells(d).intersection(cells).isNotEmpty) {
    return const PlaceCheck.no('The stairs are there');
  }
  return _crowned(
    d,
    t,
    others,
    x,
    z,
    turn,
    1,
    _onFloorOrSurface(d, t, others, cells, 1, k.height),
  );
}

/// The deck's cells at the top of stairs [s] (kept clear).
Set<(int, int)> landingCells(RoomDeck k, RoomStair s) {
  final l = k.edgeLine(s.side);
  return {
    for (var a = s.at; a < s.at + s.width; a++)
      switch (s.side) {
        RoomWall.back => (a, l),
        RoomWall.front => (a, l - 1),
        RoomWall.left => (l, a),
        RoomWall.right => (l - 1, a),
      },
  };
}

/// A wall thing: its back row along a wall (the turn asked for if that
/// wall is there and clear, else the turn of another wall it touches
/// that is), clear of doors, windows and other wall things on it.
PlaceCheck _checkWall(
  RoomDesign d,
  RoomObjectType t,
  List<PlacedObject> others,
  int x,
  int z,
  int turn, [
  int level = 0,
]) {
  String? problem;
  for (final at in [turn % 4, (turn + 1) % 4, (turn + 3) % 4, (turn + 2) % 4]) {
    final cells = footprintCells(t, x, z, at);
    if (!cells.every((c) => d.isFloor(c.$1, c.$2))) continue;
    if (!_onItsWall(d, t, x, z, at)) continue;
    if (d.outdoor) {
      final (cx, _, cz, _) = objectPose(d, t, x, z, at, 0);
      if (fenceFit(d, t, cx, cz, at) == null) {
        problem ??= 'Too tall for the fence there';
        continue;
      }
    }
    var foot = 0.0;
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
    // (Under an arched ceiling, on a wall it springs from: below where
    // it springs.)
    final (alongX, rise) = vaultRise(d);
    if (rise > 0 &&
        wallOfTurn(at).alongX == alongX &&
        foot + t.height > d.height - rise + 1e-6) {
      problem ??= 'The arched ceiling is in the way';
      continue;
    }
    final why = _wallClash(d, t, others, x, z, at, level);
    if (why == null) return PlaceCheck.ok(turn: at, y: foot);
    problem ??= why;
  }
  return PlaceCheck.no(problem ?? 'It goes on a wall');
}

/// What is in the way of a wall thing turned [at] (null: nothing).
String? _wallClash(
  RoomDesign d,
  RoomObjectType t,
  List<PlacedObject> others,
  int x,
  int z,
  int at,
  int level,
) {
  final wall = wallOfTurn(at);
  final line = wallLineOf(t, x, z, at);
  final (a, n) = _alongWall(t, x, z, at);
  for (final o in d.openings) {
    // (Wall cells count along the grid: x for the back and front, z for
    // the sides; the openings count the same way.)
    if (o.wall == wall &&
        o.level == level &&
        d.lineOf(o) == line &&
        o.at < a + n &&
        a < o.at + o.width) {
      return 'A door or window is there';
    }
  }
  for (final o in others) {
    final ot = roomObjectType(o.type);
    if (ot?.mount != RoomMount.wall || wallOfTurn(o.turn) != wall) continue;
    if (o.level != level) continue;
    if (wallLineOf(ot!, o.x, o.z, o.turn) != line) continue;
    final (b, m) = _alongWall(ot, o.x, o.z, o.turn);
    if (b < a + n && a < b + m) return 'Something hangs there';
  }
  return null;
}

/// [d] with a new object of [type] at ([x], [z]), or the reason it
/// cannot go there. Its flags are [state] (null: its type's start); with
/// [from] (the object picked up, or copied) it keeps that one's state,
/// links, contents and text.
(RoomDesign?, String?) placeObject(
  RoomDesign d,
  String type,
  int x,
  int z,
  int turn, {
  String? id,
  Map<String, Object?>? state,
  PlacedObject? from,
  int level = 0,
}) {
  if (isPlatformType(type) && from?.platform == null) {
    return (null, 'A platform needs its numbers');
  }
  if (isPlatformType(type)) {
    type = platformTypeAt(d, from!, x, z, turn: turn, level: level);
  }
  final c = checkPlace(d, type, x, z, turn, moving: id, level: level);
  if (!c.fits) return (null, c.problem);
  final t = roomObjectType(type)!;
  final flags = from?.state ?? state ?? t.tags.startState;
  final states = t.tags.states;
  var o = PlacedObject(
    id:
        id ??
        d.freeId(
          isItemType(type)
              ? 'item'
              : isPlatformType(type)
              ? 'platform'
              : type,
        ),
    type: type,
    x: x,
    z: z,
    turn: (c.turn ?? turn) % 4,
    on: c.on,
    tags: t.tags.names,
    state: flags,
    links: from?.links ?? const [],
    contents: from?.contents ?? const [],
    text: from?.text,
    level: level,
    colourway: from?.colourway,
    item: from?.item,
    car: from?.car,
    platform: from?.platform,
  );
  // (A platform is measured to the room where it goes.)
  if (o.platform case final p?) {
    final q = platformIn(d, o, p);
    o = o.copyWith(type: q.typeId, platform: () => q);
    // (Its chains no longer reach the ceiling: its frame's posts would
    // stand in a pit.)
    if (level == 0 &&
        !platformOverPit(q.typeId) &&
        objectCells(o).any((c) => d.pitAt(c.$1, c.$2) != null)) {
      return (null, platformFramePit);
    }
  }
  if (states.isNotEmpty) {
    o = o.withValue(
      states.contains(from?.value) ? from!.value : t.tags.valueFor(flags),
    );
  }
  return (
    d.copyWith(
      objects: [
        for (final x in d.objects)
          if (x.id != o.id) x,
        o,
      ],
    ),
    null,
  );
}

/// The objects whose footprint covers ([x], [z]), the top one first
/// ([level]: only those on that level).
List<PlacedObject> objectsAt(RoomDesign d, int x, int z, {int? level}) {
  final hits = [
    for (final o in d.objects)
      if ((level == null || o.level == level) &&
          objectCells(o).contains((x, z)))
        o,
  ];
  int rank(PlacedObject o) {
    if (o.on != null) return 0;
    final t = roomObjectType(o.type);
    // (Wall and ceiling things first: they are hard to reach otherwise.)
    if (t != null && t.mount != RoomMount.floor) return 0;
    return t?.cover ?? false ? 2 : 1;
  }

  hits.sort((a, b) => rank(a).compareTo(rank(b)));
  return hits;
}

/// [d] without object [id], or why not (something stands on it).
(RoomDesign?, String?) removeObject(RoomDesign d, String id) {
  if (d.objects.any((o) => o.on == id)) {
    return (null, 'Take what is on it off first');
  }
  return (
    d.copyWith(
      objects: [
        for (final o in d.objects)
          if (o.id != id) o,
      ],
    ),
    null,
  );
}

/// [d] made whole: sizes in range, known finishes kept as they are (the
/// builder falls back for unknown ones), openings inside their walls and
/// not overlapping, objects of known types where they fit (in order:
/// floor things first), with their type's tags and every state key.
RoomDesign repairRoom(RoomDesign d) {
  final big = RoomDesign.maxSizeFor(d.outdoor);
  final w = d.width.clamp(RoomDesign.minSize, big);
  final dp = d.depth.clamp(RoomDesign.minSize, big);
  final limits = AreaLimits.of(w, dp, d.outdoor);
  // (The plan inside the grid, and whole: else the full rectangle.)
  var cut = {
    for (final c in d.cut)
      if (c.$1 >= 0 && c.$2 >= 0 && c.$1 < w && c.$2 < dp) c,
  };
  if (planProblem(cut, w, dp) != null) cut = const {};
  var out = d.copyWith(
    name: d.name.trim().isEmpty ? 'Room' : d.name.trim(),
    width: w,
    depth: dp,
    height: d.height.clamp(RoomDesign.minHeight, RoomDesign.maxHeight),
    cut: cut.length == d.cut.length ? d.cut : cut,
    fence: d.outdoor ? fenceHeight(d.fence) : 0,
    sky: 0xFF000000 | d.sky,
    // (A sky's fade is for what has a sky; streets are outdoors only.)
    openSky: d.openSky && !d.outdoor,
    skyFade: () => d.hasSky ? d.skyFade : null,
    streets: d.outdoor
        ? [
            for (final s in d.streets.take(limits.streets))
              _near(s, w, dp).fittedIn(limits),
          ]
        : const [],
    // (Race tracks: outdoors only, each starting inside the area.)
    tracks: d.outdoor
        ? [
            for (final t in d.tracks.take(limits.tracks))
              t.fittedTo(d.copyWith(width: w, depth: dp)),
          ]
        : const [],
    buildings: d.outdoor
        ? [
            // (Kept on the land as it is after the size is repaired.)
            for (final b in d.buildings.take(limits.buildings))
              b.fittedTo(d.copyWith(width: w, depth: dp)),
          ]
        : const [],
    // (Fence runs: outdoors only, each id once.)
    fenceRuns: d.outdoor
        ? [
            for (final (i, f) in d.fenceRuns.take(limits.fenceRuns).indexed)
              if (d.fenceRuns.indexWhere((g) => g.id == f.id) == i) f,
          ]
        : const [],
    // (Closed roads: outdoors only, each id once, on a street it has.)
    closures: d.outdoor
        ? [
            for (final (i, c) in d.closures.take(limits.closures).indexed)
              if (d.closures.indexWhere((g) => g.id == c.id) == i &&
                  d.streets.any((s) => s.id == c.street))
                c,
          ]
        : const [],
    // (Linings: outdoors only, each id once, along a street it has or a
    // line of at least two cells.)
    linings: d.outdoor
        ? [
            for (final (i, l) in d.linings.take(limits.linings).indexed)
              if (d.linings.indexWhere((g) => g.id == l.id) == i &&
                  (l.street == null
                      ? l.points.length >= 2
                      : d.streets.any((s) => s.id == l.street)))
                l.fitted(limits),
          ]
        : const [],
    wires: d.outdoor && d.wires,
    // (Levels and ramps stand on a terrain.)
    landforms: d.outdoor && d.terrain != null
        ? [for (final f in d.landforms.take(limits.landforms)) f.fittedTo(d)]
        : const [],
    objects: const [],
    openings: const [],
    decks: const [],
    pits: const [],
    areas: const [],
    paths: const [],
    // (Arenas are worked into a terrain; each id once.)
    arenas: d.outdoor && d.sculpted != null
        ? [
            for (final (i, a) in d.arenas.take(limits.arenas).indexed)
              if (d.arenas.indexWhere((b) => b.id == a.id) == i)
                a.fittedTo(d.copyWith(width: w, depth: dp)),
          ]
        : const [],
    // (A terrain is outdoors only, fitted to the area's size.)
    terrain: () => d.outdoor ? d.sculpted?.fittedTo(w, dp) : null,
  );
  // (The battle's spots kept inside the area.)
  final battle = d.battle?.fittedTo(out);
  if (battle != d.battle) out = out.copyWith(battle: () => battle);
  // (The marked spots too.)
  final marks = fitMarks(out, d.marks);
  if (!identical(marks, out.marks)) out = out.copyWith(marks: marks);
  // (Rough rock is for indoor rooms: outdoors has no walls to roughen.)
  if (out.outdoor && out.rough) out = out.copyWith(rough: false);
  if (out.outdoor && out.crumbled) out = out.copyWith(crumbled: false);
  if (out.hasSky && out.vaulted) out = out.copyWith(vaulted: false);
  if (out.outdoor && !out.trim.plain) out = out.copyWith(trim: WallTrim.none);
  if (out.outdoor && out.lamps != RoomLamps.standard) {
    out = out.copyWith(lamps: RoomLamps.standard);
  }
  // (A yard's own light is its sky's; its lamps are as any room's.)
  if (out.openSky && out.lamps.daylight != 1) {
    out = out.copyWith(lamps: out.lamps.copyWith(daylight: 1));
  }
  // (Lakes and rivers: on an outdoor terrain only, inside the area.)
  final waters = _waters(out, d.waters);
  if (!_sameWaters(waters, out.waters)) out = out.copyWith(waters: waters);
  final openings = <RoomOpening>[];
  final ids = <String>{};
  // (Outdoor ground first: what stands on it goes by its height.)
  if (out.outdoor) {
    out = withRoadLand(out);
    out = out.copyWith(
      // (A terrain takes the place of the patches.)
      areas: out.terrain != null ? const [] : _areas(out, d.areas, ids),
      paths: _paths(out, d.paths, ids),
    );
  }
  final cap = out.openingCap;
  for (final o in d.openings) {
    if (openings.length >= cap || !ids.add(o.id)) continue;
    // (Outdoors, a fence takes gateways only.)
    if (out.outdoor && o.kind != OpeningKind.door) continue;
    final line = out.lineOf(o);
    WallRun? run;
    for (final r in out.wallRuns) {
      if (r.side == o.wall && r.line == line && r.from <= o.at && o.at < r.to) {
        run = r;
      }
    }
    if (run == null || run.length < 3) continue;
    final len = run.length;
    final style = o.styleInfo;
    // (A styled one keeps its size, or it does not fit.)
    // (A tall window is as wide as it is made, as its style allows.)
    final tall = style?.tall != null;
    if (style != null && (tall ? style.minCells : style.cells) > len - 2) {
      continue;
    }
    final int width = tall
        ? o.width.clamp(style!.minCells, math.min(style.maxCells, len - 2))
        : style?.cells ?? o.width.clamp(1, len - 2);
    final at = o.at.clamp(run.from + 1, run.to - 1 - width);
    final r = o.copyWith(
      width: width,
      at: at,
      kind: style?.kind,
      lift: o.roll ? (o.lift * 2).round() / 2 : 0,
      line: () => line == out.outerLine(o.wall) ? null : line,
      tall: () => !tall || o.tall == null
          ? null
          : _step(o.tall!, RoomOpening.minTall, RoomOpening.maxTall),
      sillAt: () => !tall || o.sillAt == null
          ? null
          : _step(o.sillAt!, RoomOpening.minSill, RoomOpening.maxSill),
      glass: () =>
          tall && windowGlass.any((g) => g.$1 == o.glass) ? o.glass : null,
      tint: () =>
          tall && windowTints.any((t) => t.$1 == o.tint) ? o.tint : null,
      light: () => (style?.kind ?? o.kind) == OpeningKind.window && !out.outdoor
          ? o.light
          : null,
      power: o.light == null
          ? 1
          : o.power.clamp(RoomOpening.minPower, RoomOpening.maxPower),
    );
    final clash = openings.any(
      (x) =>
          x.wall == r.wall &&
          x.level == r.level &&
          out.lineOf(x) == line &&
          x.at < r.at + r.width &&
          r.at < x.at + x.width,
    );
    if (!clash) openings.add(r);
  }
  out = out.copyWith(openings: openings);
  out = out.copyWith(decks: _decks(out, d.decks, ids));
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
  if (d.pits.isNotEmpty && !out.outdoor) {
    out = out.copyWith(pits: _pits(out, d.pits, ids));
    // (No marked spot in the air over a bottomless one.)
    final clear = marksOffPits(out, out.marks);
    if (!identical(clear, out.marks)) out = out.copyWith(marks: clear);
  }
  final ordered = [
    for (final o in d.objects)
      if (o.on == null) o,
    for (final o in d.objects)
      if (o.on != null) o,
  ];
  // (Still the land it was, if nothing of it had to change.)
  out = out.keptFrom(d);
  // (One list the whole way, each that fits added to it and to the
  // index.)
  final fitted = <PlacedObject>[], index = ObjectIndex();
  out = out.copyWith(objects: fitted);
  for (final o in ordered) {
    final t = roomObjectType(o.type);
    if (t == null || ids.contains(o.id)) continue;
    // (An item needs a design it can be built from.)
    if (isItemType(o.type) && roomItemDesign(o.item) == null) continue;
    // (A placed car carries its design.)
    if (isCarType(o.type) && o.car == null) continue;
    // (A moving platform its numbers.)
    if (isPlatformType(o.type) && o.platform == null) continue;
    final c = checkPlace(
      out,
      o.type,
      o.x,
      o.z,
      o.turn,
      level: o.level,
      among: index,
    );
    if (!c.fits) continue;
    ids.add(o.id);
    final state = {...t.tags.startState};
    for (final k in state.keys.toList()) {
      if (o.state[k] is bool) state[k] = o.state[k];
    }
    // (Its more looks past the swap: which one, kept while the type has it.)
    final more = t.tags.swap == null ? 0 : t.tags.looks?.length ?? 0;
    final look = numOf(o.state['look'])?.toInt() ?? 0;
    if (look > 0 && look <= more) state['look'] = look;
    // (Its state one of its type's, or what a version 1 file's flags
    // meant; the flags follow it.)
    final states = t.tags.states;
    var r = o.copyWith(
      on: () => c.on,
      tags: t.tags.names,
      state: state,
      turn: (c.turn ?? o.turn) % 4,
      value: () => null,
      contents: t.tags.holds ? _items(o.contents) : const [],
      item: () => isItemType(o.type) ? o.item : null,
      car: () => isCarType(o.type) ? o.car : null,
      platform: () => isPlatformType(o.type) ? o.platform : null,
      text: () => t.tags.readable == null ? null : cleanText(o.text),
    );
    if (states.isNotEmpty) {
      r = r.withValue(
        states.contains(o.value) ? o.value : t.tags.valueFor(o.state),
      );
    }
    if (r.platform case final p?) {
      final q = platformIn(out, r, p);
      r = r.copyWith(type: q.typeId, platform: () => q);
    }
    fitted.add(r);
    index.add(r);
  }
  // (The file's order back, so a design that was whole reads back equal.)
  final order = {for (final (i, o) in d.objects.indexed) o.id: i};
  final objs = [...fitted]
    ..sort((a, b) => (order[a.id] ?? 0).compareTo(order[b.id] ?? 0));
  out = out.copyWith(objects: objs);
  // Links only to things in the room that have states to change: one a
  // target, never to itself, each action one its target can take.
  return out.copyWith(
    objects: [
      for (final o in out.objects)
        o.links.isEmpty ? o : o.copyWith(links: _links(out, o)),
    ],
  );
}

/// [v] metres in whole steps of 0.2, in [lo]..[hi].
double _step(double v, double lo, double hi) =>
    (v.clamp(lo, hi) * 5).round() / 5;

/// How far (cells) past an area's edge a street's points may lie.
const streetOverrun = 200;

/// [s] with no point further off a [w] by [d] area than [streetOverrun]
/// (a damaged file: a street a million metres long is never done being
/// worked out); a street may run on past the edge.
RoomStreet _near(RoomStreet s, int w, int d) {
  const far = streetOverrun;
  (int, int) near((int, int) p) =>
      (p.$1.clamp(-far, w + far), p.$2.clamp(-far, d + far));
  if (s.points.every((p) => near(p) == p)) return s;
  return s.copyWith(points: [for (final p in s.points) near(p)]);
}

/// Ground patches made whole: inside the grid, at least a cell, heights
/// and rises in steps and in range, at most [AreaLimits.areas].
List<GroundArea> _areas(RoomDesign d, List<GroundArea> areas, Set<String> ids) {
  double steps(double v, double lo, double hi) =>
      (v.clamp(lo, hi) / GroundArea.step).round() * GroundArea.step;
  return [
    for (final a in areas)
      if (ids.add(a.id))
        () {
          final x = a.x.clamp(0, d.width - GroundArea.minSize);
          final z = a.z.clamp(0, d.depth - GroundArea.minSize);
          return a.copyWith(
            x: x,
            z: z,
            width: a.width.clamp(GroundArea.minSize, d.width - x),
            depth: a.depth.clamp(GroundArea.minSize, d.depth - z),
            height: steps(a.height, GroundArea.minHeight, GroundArea.maxHeight),
            rise: steps(a.rise, GroundArea.minRise, GroundArea.maxRise),
          );
        }(),
  ].take(d.limits.areas).toList();
}

/// Paths made whole: widths in range, points inside the grid, none the
/// same as the one before, at least two, at most [AreaLimits.pathPoints];
/// at most [AreaLimits.paths].
List<RoomPath> _paths(RoomDesign d, List<RoomPath> paths, Set<String> ids) {
  final limits = d.limits;
  final out = <RoomPath>[];
  for (final p in paths) {
    if (out.length >= limits.paths || ids.contains(p.id)) continue;
    final pts = <(int, int)>[];
    for (final (x, z) in p.points) {
      final q = (x.clamp(0, d.width - 1), z.clamp(0, d.depth - 1));
      if (pts.isEmpty || pts.last != q) pts.add(q);
      if (pts.length >= limits.pathPoints) break;
    }
    if (pts.length < 2) continue;
    ids.add(p.id);
    out.add(
      p.copyWith(
        points: pts,
        width: p.width.clamp(RoomPath.minWidth, RoomPath.maxWidth),
      ),
    );
  }
  return out;
}

/// A fence's height: none (0), or [RoomDesign.minFence] to
/// [RoomDesign.maxFence] in tenths.
double fenceHeight(double v) => v <= 0
    ? 0
    : ((v.clamp(RoomDesign.minFence, RoomDesign.maxFence) * 10).round() / 10);

/// Decks made whole: inside the room on floor, not overlapping, at most
/// [AreaLimits.decks], heights in steps with headroom under the
/// ceiling, clear of the doors and windows they would cut; each one's
/// stairs on its edge, on floor that is free (no deck over it, no other
/// stairs, no door's space). [ids]: the ids used so far.
List<RoomDeck> _decks(RoomDesign d, List<RoomDeck> decks, Set<String> ids) {
  final limits = d.limits;
  final out = <RoomDeck>[];
  final doors = doorCells(d);
  final taken = <(int, int)>{};
  for (final k in decks) {
    if (out.length >= limits.decks || !ids.add(k.id)) continue;
    var h =
        (k.height.clamp(RoomDeck.minHeight, RoomDeck.maxHeight) * 5).round() /
        5;
    if (!d.outdoor) {
      // (A yard has nothing over it: up to its walls' tops.)
      final over = d.openSky ? 0 : RoomDeck.headroom;
      final top = ((d.height - over) * 5 + 1e-6).floor() / 5;
      if (h > top) h = top;
    }
    if (h < RoomDeck.minHeight - 1e-9) continue;
    final w = k.width.clamp(RoomDeck.minSize, d.width);
    final dd = k.depth.clamp(RoomDeck.minSize, d.depth);
    final r = k.copyWith(
      x: k.x.clamp(0, d.width - w),
      z: k.z.clamp(0, d.depth - dd),
      width: w,
      depth: dd,
      height: h,
      stairs: const [],
      // (Its own sides' finish: a solid ledge's only, one walls take.)
      finish: () =>
          k.solid &&
              k.finish != null &&
              roomFinish(k.finish!, FinishUse.walls).id == k.finish &&
              roomFinish(
                k.finish!,
                FinishUse.walls,
              ).uses.contains(FinishUse.walls)
          ? k.finish
          : null,
      lip: () => k.solid && k.lip != null
          ? ((k.lip!.clamp(0.0, RoomDeck.parapet)) * 20).round() / 20
          : null,
      columns: () => k.solid ? null : k.columns,
      arches: () => k.solid ? null : k.arches,
    );
    final cells = {
      for (var i = r.x; i < r.x + w; i++)
        for (var j = r.z; j < r.z + dd; j++) (i, j),
    };
    if (!cells.every((c) => d.isFloor(c.$1, c.$2))) continue;
    if (out.any((o) => cells.any((c) => o.covers(c.$1, c.$2)))) continue;
    if (taken.intersection(cells).isNotEmpty) continue;
    // (Its slab may not cut through a door or window.)
    final under = h - RoomDeck.slab;
    if (d.openings.any(
      (o) =>
          o.level == 0 &&
          o.top > under - 0.05 &&
          openingCells(d, o).any((c) => cells.contains(c)),
    )) {
      continue;
    }
    final stairs = <RoomStair>[];
    for (final s in k.stairs) {
      // (One down to a lower deck: when every deck is known, below.)
      if (s.base > 0) continue;
      if (stairs.length >= RoomDeck.maxStairs || !ids.add(s.id)) continue;
      final sw = s.width.clamp(RoomStair.minWidth, RoomStair.maxWidth);
      final (a0, a1) = r.edgeSpan(s.side);
      if (sw > a1 - a0) continue;
      final t = s.copyWith(width: sw, at: s.at.clamp(a0, a1 - sw));
      final sc = t.cells(r);
      final ok = sc.every(
        (c) =>
            d.isFloor(c.$1, c.$2) &&
            !taken.contains(c) &&
            !doors.contains(c) &&
            d.deckAt(c.$1, c.$2) == null &&
            !out.any((o) => o.covers(c.$1, c.$2)),
      );
      if (!ok) continue;
      taken.addAll(sc);
      stairs.add(t);
    }
    out.add(r.copyWith(stairs: stairs));
  }
  // The flights that come down on a lower deck: on whichever deck lies
  // just outside their edge, all of the flight and the step off it on
  // that deck, clear of its other flights and their landings. (The
  // deck gone: down to the floor, if that is free.)
  for (final k in decks) {
    if (!k.stairs.any((s) => s.base > 0)) continue;
    final i = out.indexWhere((o) => o.id == k.id);
    if (i < 0) continue;
    for (final s in k.stairs) {
      final r = out[i];
      if (s.base <= 0 || r.stairs.length >= RoomDeck.maxStairs) continue;
      if (!ids.add(s.id)) continue;
      final sw = s.width.clamp(RoomStair.minWidth, RoomStair.maxWidth);
      final (a0, a1) = r.edgeSpan(s.side);
      if (sw > a1 - a0) continue;
      final t = deckFlight(
        d.copyWith(decks: out),
        r,
        s.copyWith(width: sw, at: s.at.clamp(a0, a1 - sw)),
      );
      if (t == null || t.cells(r).any(doors.contains) && t.base <= 0) continue;
      out[i] = r.copyWith(
        stairs: [...r.stairs, t]
          ..sort((a, b) {
            int at(RoomStair x) => k.stairs.indexWhere((y) => y.id == x.id);
            return at(a).compareTo(at(b));
          }),
      );
    }
  }
  return out;
}

/// Flight [s] from deck [k] of [d] with its foot on what lies just
/// outside that edge: a lower deck's top, or the floor ([RoomStair.base]
/// set to it); null: it does not fit there (all of it and the step off
/// it must be on that one deck, or on free floor, clear of other
/// flights and their landings).
RoomStair? deckFlight(RoomDesign d, RoomDeck k, RoomStair s) {
  final l = k.edgeLine(s.side);
  final (ox, oz) = switch (s.side) {
    RoomWall.back => (s.at, l - 1),
    RoomWall.front => (s.at, l),
    RoomWall.left => (l - 1, s.at),
    RoomWall.right => (l, s.at),
  };
  final low = d.deckAt(ox, oz);
  if (low != null && low.height > k.height - RoomDeck.heightStep + 1e-6) {
    return null;
  }
  final t = s.copyWith(base: low?.height ?? 0);
  final cells = t.cells(k), foot = stairFoot(k, t);
  for (final (x, z) in cells) {
    if (low == null
        ? !d.isGround(x, z) || d.deckAt(x, z) != null
        : !low.covers(x, z)) {
      return null;
    }
  }
  if (low != null && !foot.every((c) => low.covers(c.$1, c.$2))) return null;
  final all = {...cells, if (low != null) ...foot};
  // (A door on that deck needs its way clear.)
  if (low != null && doorCells(d, 1).any(all.contains)) return null;
  for (final o in d.decks) {
    for (final x in o.stairs) {
      if (x.id == s.id) continue;
      if (x.cells(o).any(cells.contains)) return null;
      if (low != null &&
          o.id == low.id &&
          landingCells(o, x).any(all.contains)) {
        return null;
      }
    }
  }
  if (low == null &&
      d.pits.any((p) => p.stairs.any((x) => p.stairTop(x).any(all.contains)))) {
    return null;
  }
  return t;
}

List<RoomLink> _links(RoomDesign d, PlacedObject o) {
  final out = <RoomLink>[];
  final seen = <String>{};
  for (final l in o.links) {
    if (out.length >= PlacedObject.maxLinks) break;
    if (l.target == o.id || !seen.add(l.target)) continue;
    final acts = linkActionsFor(statesOf(d, l.target));
    if (acts.isEmpty) continue;
    out.add(acts.contains(l.action) ? l : l.withAction(acts.first));
  }
  return out;
}

/// Contents kept whole: named, counted, one entry an id, a dozen at
/// most.
List<RoomItem> _items(List<RoomItem> items) {
  final out = <RoomItem>[];
  final ids = <String>{};
  for (final i in items) {
    if (out.length >= RoomItem.maxItems) break;
    if (i.name.trim().isEmpty || !ids.add(i.id)) continue;
    out.add(RoomItem(i.id, i.name.trim(), i.count.clamp(1, RoomItem.maxCount)));
  }
  return out;
}

/// A readable thing's text: trimmed, [PlacedObject.maxText] at most,
/// null when empty.
String? cleanText(String? s) {
  final t = s?.trim() ?? '';
  if (t.isEmpty) return null;
  return t.length > PlacedObject.maxText
      ? t.substring(0, PlacedObject.maxText)
      : t;
}

// ---------------------------------------------------------- openings

/// The run of wall nearest cell ([x], [z]) that has room for [o] (its
/// own wall wins a tie).
WallRun? nearestRun(RoomDesign d, int x, int z, RoomOpening o) {
  WallRun? best;
  var bestD = 1 << 30;
  final line = d.lineOf(o);
  for (final r in d.wallRuns) {
    if (r.length - 2 < o.width) continue;
    final a = (r.side.alongX ? x : z).clamp(r.from, r.to - 1);
    final (cx, cz) = r.insideCell(a);
    final dist = (cx - x).abs() + (cz - z).abs();
    final mine = r.side == o.wall && r.line == line;
    if (dist < bestD || (dist == bestD && mine)) {
      best = r;
      bestD = dist;
    }
  }
  return best;
}

/// The least height over a deck a door or window there needs (metres).
const raisedHeadroom = 2.2;

/// Why [o] cannot be over a deck ([RoomOpening.level] 1; null: it can).
String? raisedProblem(RoomDesign d, RoomOpening o) {
  if (d.outdoor) return 'Outdoors the walls are a fence';
  final cells = openingCells(d, o);
  final k = d.deckAt(cells.first.$1, cells.first.$2);
  if (k == null || !cells.every((c) => k.covers(c.$1, c.$2))) {
    return 'There is no deck along the wall there';
  }
  if (k.height + raisedHeadroom > d.wallHeight + 1e-6) {
    return 'The ceiling is too low up there';
  }
  // (A higher deck's flight comes down on this one there.)
  return o.kind == OpeningKind.door &&
          doorCells(
            d.copyWith(openings: [o]),
            1,
          ).any(deckStairCells(d).contains)
      ? 'Stairs come down there'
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
  if (r == null) return o;
  final along = r.side.alongX ? x : z;
  final at = along
      .clamp(r.from + 1, math.max(r.from + 1, r.to - 1 - o.width))
      .toInt();
  return o.copyWith(
    wall: r.side,
    at: at,
    line: () => r.line == d.outerLine(r.side) ? null : r.line,
  );
}

/// The floor cells along its wall that [o] covers (the row inside the
/// wall, [o.at] to [o.at] + [o.width]).
List<(int, int)> openingCells(RoomDesign d, RoomOpening o) {
  final l = d.lineOf(o);
  return [
    for (var a = o.at; a < o.at + o.width; a++)
      switch (o.wall) {
        RoomWall.back => (a, l),
        RoomWall.front => (a, l - 1),
        RoomWall.left => (l, a),
        RoomWall.right => (l - 1, a),
      },
  ];
}

/// The opening whose wall row covers cell ([x], [z]), if any.
/// ([level]: only one over that floor).
RoomOpening? openingAt(RoomDesign d, int x, int z, {int? level}) {
  for (final o in d.openings) {
    if (level != null && o.level != level) continue;
    if (openingCells(d, o).contains((x, z))) return o;
  }
  return null;
}

/// [d] with [o] in it (replacing the opening with its id), or why it
/// cannot go there: off its wall or over another door or window, in
/// the way of something (a wall thing on its cells, furniture where a
/// door swings), or too many.
(RoomDesign?, String?) placeOpening(RoomDesign d, RoomOpening o) {
  final others = [
    for (final x in d.openings)
      if (x.id != o.id) x,
  ];
  if (others.length >= d.openingCap) {
    return (null, 'The room has all the doors and windows it can');
  }
  if (d.outdoor && o.kind != OpeningKind.door) {
    return (null, 'Outdoors the walls are a fence: it takes gateways only');
  }
  final run = d.runOf(o);
  if (run == null || o.at < run.from + 1 || o.at + o.width > run.to - 1) {
    return (null, 'It does not fit on that wall');
  }
  if (o.level == 1) {
    final why = raisedProblem(d, o);
    if (why != null) return (null, why);
  }
  for (final x in others) {
    if (x.wall == o.wall &&
        x.level == o.level &&
        d.lineOf(x) == d.lineOf(o) &&
        x.at < o.at + o.width &&
        o.at < x.at + x.width) {
      return (null, 'Another door or window is there');
    }
  }
  final next = d.copyWith(
    openings: others.length == d.openings.length
        ? [...d.openings, o]
        : [for (final x in d.openings) x.id == o.id ? o : x],
  );
  final r = repairRoom(next);
  if (r.openings.length != next.openings.length) {
    return (null, 'It does not fit there');
  }
  if (r.decks.length != d.decks.length) {
    return (null, 'The deck is in the way');
  }
  if (r.objects.length != d.objects.length) {
    return (null, 'Something is in the way');
  }
  return (r, null);
}

/// A wall thing's lowest and highest point (metres over its foot), from
/// its built shape; worked out once a type.
(double, double) wallThingSpan(RoomObjectType t) => _wallSpans[t.id] ??= () {
  final k = t.shape();
  var lo = double.infinity, hi = double.negativeInfinity;
  for (final p in [...k.parts, ...k.inside]) {
    final m = p.transform.storage, pos = p.mesh.positions;
    for (var v = 0; v < pos.length; v += 3) {
      final y = m[1] * pos[v] + m[5] * pos[v + 1] + m[9] * pos[v + 2] + m[13];
      lo = math.min(lo, y);
      hi = math.max(hi, y);
    }
  }
  return lo.isFinite ? (lo, hi) : (0.0, t.height);
}();
final _wallSpans = <String, (double, double)>{};

/// How a wall thing of [t] hangs on an outdoor fence with its back's
/// middle at room-space ([cx], [cz]), turned [turn]: the ground there
/// (the fence's foot) and how far it hangs lower than on a room's wall,
/// so its top is no higher than the fence's top anywhere along it.
/// Null: lowered that far its bottom would reach into the ground (or
/// there is no fence): it does not fit there.
(double, double)? fenceFit(
  RoomDesign d,
  RoomObjectType t,
  double cx,
  double cz,
  int turn,
) {
  if (d.fence <= 0) return null;
  final (lo, hi) = wallThingSpan(t);
  final (w, dd) = t.footprint(turn);
  final half = (turn.isEven ? w : dd) * RoomDesign.cell / 2;
  final mid = groundHeight(d, cx, cz);
  var gLo = mid, gHi = mid;
  if (hasGround(d)) {
    // (The ground along the fence under it, every quarter metre.)
    final n = math.max(2, (half * 8).ceil());
    for (var i = 0; i <= n; i++) {
      final a = -half + 2 * half * i / n;
      final g = turn.isEven
          ? groundHeight(d, cx + a, cz)
          : groundHeight(d, cx, cz + a);
      gLo = math.min(gLo, g);
      gHi = math.max(gHi, g);
    }
  }
  final drop = math.max(0.0, mid + hi - (gLo + d.fence));
  if (mid + lo - drop < gHi - 0.005) return null;
  return (mid, drop);
}

/// The most lakes and rivers in one area up to 100 m a side (more in a
/// bigger one: [AreaLimits.waters]).
const maxWaters = 8;

/// [waters] made whole for [d]: none without an outdoor terrain; each
/// fitted ([RoomWater.fitted]), its points inside the area, its id its
/// own; at most [AreaLimits.waters].
List<RoomWater> _waters(RoomDesign d, List<RoomWater> waters) {
  if (!d.outdoor || d.terrain == null) return const [];
  final ids = <String>{};
  final limits = d.limits;
  final out = <RoomWater>[];
  for (final w in waters) {
    if (out.length >= limits.waters || !ids.add(w.id)) continue;
    // (One sea.)
    if (w.kind == WaterKind.sea && out.any((o) => o.kind == WaterKind.sea)) {
      continue;
    }
    final f = w
        .copyWith(
          points: [
            for (final (x, z) in w.points)
              (x.clamp(0, d.width - 1), z.clamp(0, d.depth - 1)),
          ],
          // (A sea comes in no farther than the area goes.)
          sides: {
            for (final MapEntry(:key, :value) in w.sides.entries)
              key: math.min(
                value,
                key == RoomWall.left || key == RoomWall.right
                    ? d.widthM
                    : d.depthM,
              ),
          },
          // (A shore in a ground there is: pebbles otherwise.)
          shore:
              w.shore.isEmpty ||
                  roomFinish(w.shore, FinishUse.floor).id == w.shore
              ? w.shore
              : 'phPebbles',
        )
        .fittedIn(limits);
    if (f != null) out.add(f);
  }
  return out;
}

bool _sameWaters(List<RoomWater> a, List<RoomWater> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
