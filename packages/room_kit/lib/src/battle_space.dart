/// Where a battle has room (battle.dart): what stands on a room's ground
/// (things, trees' crowns, buildings, fences, walls of cedars, guardrails,
/// bridges, decks), so nobody is put inside it, the battle camera neither,
/// and what the camera sees past it.
library;

import 'dart:math' as math;

import 'arena_data.dart';
import 'build.dart' show buildingsNear, roomClearanceOk;
import 'catalogue.dart';
import 'design.dart';
import 'rules.dart';
import 'street_objects.dart' show liningDepth;

/// What stands in a design's way of a battle (worked out once a design).
class BattleSpace {
  BattleSpace._(this.d) {
    for (final o in d.objects) {
      final t = roomObjectType(o.type);
      if (t == null || t.cover) continue;
      final hangs = t.mount == RoomMount.ceiling;
      if (!hangs && t.height <= 0.15) continue;
      final y = hangs ? d.height - t.height : standHeight(d, o);
      for (final c in objectCells(o)) {
        _put(c, y, y + t.height);
      }
      final crown = t.crown;
      if (crown == null) continue;
      for (final c in crownCells(t, o.x, o.z, o.turn)) {
        _put(c, y + crown.from, y + t.height);
      }
    }
    for (final k in d.decks) {
      for (var x = k.x; x < k.x + k.width; x++) {
        for (var z = k.z; z < k.z + k.depth; z++) {
          _put((x, z), k.solid ? 0 : k.height - RoomDeck.slab, k.height + 1);
        }
      }
      for (final c in deckColumnCells(d, k)) {
        _put(c, 0, k.height);
      }
      for (final s in k.stairs) {
        for (final c in s.cells(k)) {
          _put(c, 0, k.height);
        }
      }
    }
    if (d.outdoor) _land();
  }

  final RoomDesign d;

  /// What each cell holds: from how high to how high (metres).
  final _cells = <(int, int), List<(double, double)>>{};

  static final _spaces = Expando<BattleSpace>('battle space');

  /// [d]'s.
  static BattleSpace of(RoomDesign d) => _spaces[d] ??= BattleSpace._(d);

  void _put((int, int) c, double from, double to) =>
      (_cells[c] ??= []).add((from, to));

  (int, int) _cell(double x, double z) => (
    ((x + d.widthM / 2) / RoomDesign.cell).floor(),
    ((z + d.depthM / 2) / RoomDesign.cell).floor(),
  );

  /// A line on the ground from [a] to [b], [tall] high.
  void _line((double, double) a, (double, double) b, double tall) {
    final dx = b.$1 - a.$1, dz = b.$2 - a.$2;
    final n = math.max(1, (math.sqrt(dx * dx + dz * dz) / 0.2).ceil());
    (int, int)? last;
    for (var i = 0; i <= n; i++) {
      final x = a.$1 + dx * i / n, z = a.$2 + dz * i / n;
      final c = _cell(x, z);
      if (c == last) continue;
      last = c;
      final y = groundHeight(d, x, z);
      _put(c, y - 0.5, y + tall);
    }
  }

  /// What is laid along the land: fences, closed roads, walls of cedars
  /// and rock, guardrails and bridges.
  void _land() {
    for (final run in fenceLayout(d)) {
      for (final p in run.panels) {
        final h = roomObjectType(p.object)?.height ?? 1.2;
        _line((p.a.$1, p.a.$3), (p.b.$1, p.b.$3), h);
      }
    }
    for (final c in closureLayout(d)) {
      for (final p in c.pieces) {
        final t = roomObjectType(p.object);
        final half = p.length > 0 ? p.length / 2 : (t?.w ?? 2) / 4;
        final ux = math.cos(p.turn) * half, uz = -math.sin(p.turn) * half;
        _line((p.x - ux, p.z - uz), (p.x + ux, p.z + uz), t?.height ?? 1.2);
      }
    }
    for (final (_, things) in arenaThings(d)) {
      for (final p in things) {
        // (An arch is walked through, and a car's way in.)
        if (p.part == ArenaPart.arch) continue;
        final along = arenaAlong(p);
        final ux = along.$1 * p.length / 2, uz = along.$2 * p.length / 2;
        _line((p.x - ux, p.z - uz), (p.x + ux, p.z + uz), p.type.height);
      }
    }
    for (final run in liningLayout(d)) {
      final deep = liningDepth(run.lining.kind.object);
      for (final s in run.spans) {
        for (var i = 0; i + 1 < s.points.length; i++) {
          final a = s.points[i], b = s.points[i + 1];
          for (var o = 0.0; o <= deep; o += 0.4) {
            _line(
              (s.x + a.x + a.bx * o, s.z + a.z + a.bz * o),
              (s.x + b.x + b.bx * o, s.z + b.z + b.bz * o),
              run.lining.tall,
            );
          }
        }
      }
    }
    if (d.streets.isEmpty) return;
    final net = streetNetOf(d);
    for (var i = 0; i < net.streets.length; i++) {
      for (final r in streetRails(d, net, i)) {
        for (var k = 0; k + 1 < r.points.length; k++) {
          final a = r.points[k], b = r.points[k + 1];
          _line((a.$2, a.$4), (b.$2, b.$4), railHeight);
        }
      }
      for (final (a, b) in net.bridges(i)) {
        for (var s = a; s <= b; s += 0.4) {
          final (x, z, fx, fz) = net.frameAt(i, s);
          final (l, r) = bridgeEdges(net, i, s);
          for (var o = -l; o <= r; o += 0.4) {
            final y = streetSurfaceAt(d, net, i, s, o);
            _put(_cell(x - fz * o, z + fx * o), y - 1.2, y + 1.2);
          }
        }
      }
    }
  }

  /// How far someone's middle keeps from what stands there (metres).
  static const room = 0.45;

  /// How far spots keep from the area's edge (metres).
  double get _edge => d.outdoor ? 0.6 : 0.4;

  /// Whether someone fits at ([x], [z]) on the ground: on the floor, clear
  /// of what stands there, off a building's front steps, out of the water
  /// and not on a steep slope ([tall] metres free over it).
  bool clear(double x, double z, {double tall = 2}) {
    if (x.abs() > d.widthM / 2 - _edge + 1e-6 ||
        z.abs() > d.depthM / 2 - _edge + 1e-6) {
      return false;
    }
    final y = groundHeight(d, x, z);
    for (var i = 0; i < 9; i++) {
      final a = i * math.pi / 4, r = i == 8 ? 0.0 : room - 0.05;
      final px = x + math.cos(a) * r, pz = z + math.sin(a) * r;
      final c = _cell(px, pz);
      if (!d.isGround(c.$1, c.$2)) return false;
      if ((groundHeight(d, px, pz) - y).abs() > 0.3) return false;
      for (final (from, to) in _cells[c] ?? const <(double, double)>[]) {
        if (to > y + 0.15 && from < y + tall) return false;
      }
    }
    for (final b
        in d.outdoor ? buildingsNear(d, x, z) : const <AreaBuilding>[]) {
      if (buildingInside(d, b, x, z) > -room) return false;
    }
    if (d.waters.isNotEmpty && waterEdge(d, x, z).$1 < room) return false;
    return roomClearanceOk(d, x, z, room - 0.05);
  }

  final _clearCells = <(int, int, double), bool>{};

  /// Whether the ground all round ([x], [z]) that [inside] says (metres
  /// from it, at most [reach] away) is [clear], [tall] metres up, and
  /// about level.
  bool clearOver(
    double x,
    double z,
    double reach,
    bool Function(double dx, double dz) inside, {
    double tall = 2,
  }) {
    if (!clear(x, z, tall: tall)) return false;
    final from = _cell(x - reach, z - reach), to = _cell(x + reach, z + reach);
    final y = groundHeight(d, x, z);
    for (var i = from.$1; i <= to.$1; i++) {
      for (var j = from.$2; j <= to.$2; j++) {
        final cx = (i + 0.5) * RoomDesign.cell - d.widthM / 2;
        final cz = (j + 0.5) * RoomDesign.cell - d.depthM / 2;
        if (!inside(cx - x, cz - z)) continue;
        final ok = _clearCells[(i, j, tall)] ??= clear(cx, cz, tall: tall);
        if (!ok || (groundHeight(d, cx, cz) - y).abs() > 0.8) return false;
      }
    }
    return true;
  }

  /// Whether something [taken] is on the ground round ([x], [z]) that
  /// [inside] says (metres from it, at most [reach] away).
  bool takenOver(
    double x,
    double z,
    double reach,
    bool Function(double dx, double dz) inside,
  ) {
    if (taken(x, z)) return true;
    for (var dx = -reach; dx <= reach; dx += 0.25) {
      for (var dz = -reach; dz <= reach; dz += 0.25) {
        if (inside(dx, dz) && taken(x + dx, z + dz)) return true;
      }
    }
    return false;
  }

  /// Whether something is at ([x], [z]) where a person's body would be: a
  /// thing (not a rug, nor a lamp over their head), a building, water, or
  /// no floor.
  bool taken(double x, double z) {
    final c = _cell(x, z);
    if (!d.isGround(c.$1, c.$2)) return true;
    final y = groundHeight(d, x, z);
    for (final (from, to) in _cells[c] ?? const <(double, double)>[]) {
      if (to > y + 0.15 && from < y + 2) return true;
    }
    return waterSurfaceAt(d, x, z) != null ||
        buildingsNear(d, x, z).any((b) => buildingInside(d, b, x, z) > -0.2);
  }

  /// Whether the air at ([x], [y], [z]) is free: over the ground and
  /// inside no thing, building or wall ([wide]: this far round too).
  bool open(double x, double y, double z, {double wide = 0}) {
    if (wide > 0) {
      for (var i = 0; i < 8; i++) {
        final a = i * math.pi / 4;
        if (!open(x + math.cos(a) * wide, y, z + math.sin(a) * wide)) {
          return false;
        }
      }
    }
    final c = _cell(x, z);
    if (!d.isFloor(c.$1, c.$2)) return false;
    if (y < groundHeight(d, x, z) + wide) return false;
    for (final (from, to) in _cells[c] ?? const <(double, double)>[]) {
      if (y > from - wide && y < to + wide) return false;
    }
    for (final b
        in d.outdoor ? buildingsNear(d, x, z) : const <AreaBuilding>[]) {
      if (buildingInside(d, b, x, z) > 0) return false;
    }
    if (d.outdoor || !d.rough) return true;
    return roomClearanceOk(d, x, z, 0.02, y: y);
  }

  /// Whether [a] sees [b] (x, y, z) past what stands between them.
  bool sees((double, double, double) a, (double, double, double) b) {
    final dx = b.$1 - a.$1, dy = b.$2 - a.$2, dz = b.$3 - a.$3;
    final n = math.max(
      1,
      (math.sqrt(dx * dx + dy * dy + dz * dz) / 0.25).ceil(),
    );
    for (var i = 0; i < n; i++) {
      final t = i / n;
      if (!open(a.$1 + dx * t, a.$2 + dy * t, a.$3 + dz * t)) return false;
    }
    return true;
  }

  /// The clear ground nearest ([x], [z]), [apart] metres or more from
  /// each of [others] (null: none anywhere).
  BattleSpot? nearest(
    double x,
    double z,
    Iterable<BattleSpot> others, {
    double apart = 1.0,
  }) {
    return nearestWhere(
      x,
      z,
      (s) => _apart(s, others, apart) && clear(s.x, s.z),
    );
  }

  /// The place nearest ([x], [z]) that [fits], at most [reach] metres off
  /// (null: anywhere in the area; none: null).
  BattleSpot? nearestWhere(
    double x,
    double z,
    bool Function(BattleSpot s) fits, {
    double? reach,
  }) {
    final far = reach ?? d.widthM + d.depthM;
    for (var r = 0.0; r <= far; r += 0.25) {
      final n = r == 0 ? 1 : math.max(8, (r * 2 * math.pi / 0.4).ceil());
      for (var i = 0; i < n; i++) {
        final a = i * 2 * math.pi / n;
        final s = BattleSpot(
          ((x + math.cos(a) * r) * 100).round() / 100,
          ((z + math.sin(a) * r) * 100).round() / 100,
        );
        if (fits(s)) return s;
      }
    }
    return null;
  }
}

bool _apart(BattleSpot s, Iterable<BattleSpot> others, double apart) {
  for (final o in others) {
    final dx = o.x - s.x, dz = o.z - s.z;
    if (dx * dx + dz * dz < apart * apart - 1e-6) return false;
  }
  return true;
}

/// Whether [s] is [apart] metres or more from each of [others].
bool spotApart(BattleSpot s, Iterable<BattleSpot> others, double apart) =>
    _apart(s, others, apart);
