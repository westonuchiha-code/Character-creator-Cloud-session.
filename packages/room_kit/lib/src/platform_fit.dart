/// A moving platform in its room: measured to it ([platformIn]: under
/// the ceiling, its chains made fast to it), its way kept clear of the
/// walls, floors and things ([platformMotionIn]) and what a game reads
/// of it ([platformExtras], `extras.motion`).
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart' show Vector3;

import 'build.dart' show buildingBase, roomClearanceOk, roughSag;
import 'catalogue.dart';
import 'design.dart';
import 'platform_motion.dart';
import 'platforms.dart';
import 'rules.dart';
import 'vault.dart';

/// A box in room space: from (x, y, z) to (x, y, z).
typedef _Box = (double, double, double, double, double, double);

bool _meet(_Box a, _Box b) =>
    a.$1 < b.$4 &&
    b.$1 < a.$4 &&
    a.$2 < b.$5 &&
    b.$2 < a.$5 &&
    a.$3 < b.$6 &&
    b.$3 < a.$6;

/// How high the ceiling is over room-space ([x], [z]) (null: open sky):
/// the lowest it comes there (an arch, rough rock's lumps).
double? _ceilingAt(RoomDesign d, double x, double z) {
  if (d.hasSky || d.crumbled) return null;
  if (d.rough) {
    return d.height - math.min(roughSag, math.max(0, d.height - 2.3));
  }
  final (alongX, rise) = vaultRise(d);
  if (rise <= 0) return d.height;
  final half = (alongX ? d.depthM : d.widthM) / 2;
  final s = ((alongX ? z : x) / half).clamp(-1.0, 1.0);
  return d.height - rise + rise * math.sqrt(1 - s * s);
}

/// The floor's height under room-space ([x], [z]): the ground's, or down
/// in a pit its floor's (a bottomless one has none).
double _floorAt(RoomDesign d, double x, double z) {
  if (d.pits.isNotEmpty) {
    final p = d.pitAt(
      ((x + d.widthM / 2) / RoomDesign.cell).floor(),
      ((z + d.depthM / 2) / RoomDesign.cell).floor(),
    );
    if (p != null) return p.bottomless ? double.negativeInfinity : -p.deep;
  }
  return groundHeight(d, x, z);
}

/// The cells room-space box [b] is over.
Iterable<(int, int)> _cells(RoomDesign d, _Box b) sync* {
  int at(double v, double half) => ((v + half) / RoomDesign.cell).floor();
  final x1 = at(b.$4, d.widthM / 2), z1 = at(b.$6, d.depthM / 2);
  for (var x = at(b.$1, d.widthM / 2); x <= x1; x++) {
    for (var z = at(b.$3, d.depthM / 2); z <= z1; z++) {
      yield (x, z);
    }
  }
}

/// The lowest the underside of [p], the platform of [o], may rest in [d]
/// (metres from what it stands over): that itself (0), or, all of it over
/// pits, the floor of the shallowest (a bottomless one: as deep as a pit
/// can be); stairs down into one keep it up over them.
double platformLowest(RoomDesign d, PlacedObject o, RoomPlatform p) {
  if (o.level != 0 || d.pits.isEmpty) return 0;
  final (w, dd) = o.turn.isOdd ? (p.depth, p.width) : (p.width, p.depth);
  var low = -RoomPit.maxDeep;
  for (var x = o.x; x < o.x + w; x++) {
    for (var z = o.z; z < o.z + dd; z++) {
      final k = d.pitAt(x, z);
      if (k == null || _onFlight(k, x, z)) return 0;
      if (!k.bottomless) low = math.max(low, -k.deep);
    }
  }
  return low;
}

/// Whether stairs or a ramp down into [k] are on cell ([x], [z]).
bool _onFlight(RoomPit k, int x, int z) => k.stairs.any((s) {
  final (deck, f) = k.flight(s);
  return f.cells(deck).contains((x, z));
});

/// [p], the platform of [o] in [d], measured to the room: its top (and
/// what it hangs from) under the ceiling or the deck over it. A hung
/// one whose chains reach the ceiling is hung from it; the rest have a
/// frame.
RoomPlatform platformIn(RoomDesign d, PlacedObject o, RoomPlatform p) {
  p = p.tidied();
  // (Its cells from its own size: its type may be its old one's.)
  final (w, dd) = o.turn.isOdd ? (p.depth, p.width) : (p.width, p.depth);
  var over = d.hasSky || d.crumbled ? null : d.height;
  if (o.level == 0) {
    for (final k in d.decks) {
      if (o.x < k.x + k.width &&
          k.x < o.x + w &&
          o.z < k.z + k.depth &&
          k.z < o.z + dd) {
        over = math.min(over ?? double.infinity, k.height - RoomDeck.slab);
      }
    }
  }
  double cm(double v) => (v * 100 + 1e-6).floor() / 100;
  // (Its top no lower than what it is over lets its underside be.)
  final least = ((platformLowest(d, o, p) + p.thick) * 100).round() / 100;
  if (over == null) {
    return p.copyWith(top: math.max(least, p.top), ceiling: false);
  }
  final h = over - standHeight(d, o);
  final m = p.motion;
  if (!p.hung) {
    return p.copyWith(
      top: cm(math.max(least, math.min(p.top, h - 0.05))),
      ceiling: false,
    );
  }
  final swings = m.kind == PlatformKind.swing;
  final chain = swings ? PlatformMotion.minHang : RoomPlatform.dropChain;
  final top = cm(math.max(least, math.min(p.top, h - chain)));
  p = p.copyWith(top: top);
  // (A frame's bar stands 8 cm over its chains.)
  if (p.pivot < h - 0.1) return p.copyWith(ceiling: false);
  return p.copyWith(
    ceiling: true,
    motion: swings
        ? m.copyWith(hang: cm(math.max(chain, h - top)))
        : m.copyWith(rise: cm(math.max(0, h - top - chain))),
  );
}

/// The type platform [o] would be at cell ([x], [z]) of [d]: what
/// `checkPlace` goes by (whether its chains reach the ceiling there).
String platformTypeAt(
  RoomDesign d,
  PlacedObject o,
  int x,
  int z, {
  int? turn,
  int level = 0,
}) => platformIn(
  d,
  PlacedObject(
    id: o.id,
    type: o.type,
    x: x,
    z: z,
    turn: turn ?? o.turn,
    level: level,
  ),
  o.platform!,
).typeId;

/// A new platform [p] to put down in [d] (for `placeObject`'s `from`),
/// its numbers as they are.
PlacedObject platformObject(RoomPlatform p, {String id = ''}) {
  final q = p.tidied();
  final t = platformObjectType(q.typeId)!;
  return PlacedObject(
    id: id,
    type: q.typeId,
    tags: t.tags.names,
    state: t.tags.startState,
    x: 0,
    z: 0,
    value: q.motion.on ? 'on' : 'off',
    platform: q,
  );
}

/// [d] with platform [id] changed to [p], measured to the room; or why
/// it cannot be (it no longer fits where it stands).
(RoomDesign?, String?) changePlatform(RoomDesign d, String id, RoomPlatform p) {
  final o = d.object(id);
  if (o?.platform == null) return (null, 'That is not a platform');
  final q = platformIn(d, o!, p);
  // (Another kind: at the state that kind starts in.)
  final value = q.motion.kind == o.platform!.motion.kind
      ? o.value
      : q.motion.on
      ? 'on'
      : 'off';
  return placeObject(
    d,
    q.typeId,
    o.x,
    o.z,
    o.turn,
    id: id,
    from: o.withValue(value).copyWith(platform: () => q),
    level: o.level,
  );
}

/// How [o] moves in [d]: its motion with its way as long as the room
/// lets it be. Unless it may go through things
/// ([RoomPlatform.throughWalls]), a way that would run into a wall, the
/// floor, the ceiling, a deck, stairs, a building, a fence or another
/// thing is made shorter until it is clear. (Other platforms are not
/// looked at: two whose ways cross are for whoever sets them to time.)
/// Null: not a platform.
PlatformMotion? platformMotionIn(RoomDesign d, PlacedObject o) =>
    _fitted(d, o)?.$1;

/// How much room there is over its top along its way (metres; null: the
/// open sky, or nothing within 10 m).
double? platformHeadroom(RoomDesign d, PlacedObject o) => _fitted(d, o)?.$2;

/// How much of its way it kept (1: all).
double platformKept(RoomDesign d, PlacedObject o) => _fitted(d, o)?.$3 ?? 1;

final _fits = Expando<Map<PlacedObject, (PlatformMotion, double?, double)>>(
  'platforms',
);

(PlatformMotion, double?, double)? _fitted(RoomDesign d, PlacedObject o) {
  final p = o.platform;
  if (p == null) return null;
  final had = _fits[d] ??= Map.identity();
  return had[o] ??= _fit(d, o, p);
}

(PlatformMotion, double?, double) _fit(
  RoomDesign d,
  PlacedObject o,
  RoomPlatform p,
) {
  final m = p.motion.copyWith(on: o.value != 'off');
  final (x, y, z, a) = objectPlacement(d, o);
  final c = math.cos(a), s = math.sin(a);
  final (w, thick, dd) = p.size;
  // (A centimetre in: what it only touches is not in its way.)
  const give = 0.01;
  // What is looked at of it, in its own space (its middle, half across,
  // half along): all of it; of a round one and one that turns, patches
  // all along its edge (nothing gets under it but over its edge).
  final turns = m.kind == PlatformKind.turn;
  final patches = <(double, double, double, double)>[];
  if (p.round) {
    final r = w / 2 - 0.1, n = (2 * math.pi * r / 0.14).ceil();
    for (var i = 0; i < n; i++) {
      final a = 2 * math.pi * i / n;
      patches.add((r * math.sin(a), r * math.cos(a), 0.06, 0.06));
    }
  } else if (turns) {
    const e = 0.1;
    void edge(double long, void Function(double at, double half) add) {
      final n = (long / (2 * e)).ceil(), one = long / n;
      for (var i = 0; i < n; i++) {
        add((i + 0.5) * one - long / 2, one / 2);
      }
    }

    edge(w, (at, half) {
      patches
        ..add((at, dd / 2 - e, half, e))
        ..add((at, e - dd / 2, half, e));
    });
    edge(dd, (at, half) {
      patches
        ..add((w / 2 - e, at, e, half))
        ..add((e - w / 2, at, e, half));
    });
  } else {
    patches.add((0, 0, w / 2, dd / 2));
  }
  List<_Box> boxes((PlatformPoint, double) pose) {
    final (at, by) = pose;
    final px = x + at.$1 * c + at.$3 * s, pz = z - at.$1 * s + at.$3 * c;
    final t = y + p.top + at.$2;
    final cc = math.cos(a + by), ss = math.sin(a + by);
    return [
      for (final (qx, qz, qw, qd) in patches)
        () {
          final mx = px + qx * cc + qz * ss, mz = pz - qx * ss + qz * cc;
          // (A round one's patches are as wide whichever way it faces.)
          final hw = (p.round ? qw : qw * cc.abs() + qd * ss.abs()) - give;
          final hd = (p.round ? qd : qw * ss.abs() + qd * cc.abs()) - give;
          return (
            mx - hw,
            t - thick + give,
            mz - hd,
            mx + hw,
            t - give,
            mz + hd,
          );
        }(),
    ];
  }

  final rest = boxes((const (0, 0, 0), 0));
  final things = p.throughWalls
      ? const <_Box>[]
      : [
          for (final b in _things(d, o, _reachOf(m)))
            if (!rest.any((r) => _meet(b, r))) b,
        ];

  List<(double, double)> corners(_Box b) => [
    (b.$1, b.$3),
    (b.$1, b.$6),
    (b.$4, b.$3),
    (b.$4, b.$6),
    ((b.$1 + b.$4) / 2, (b.$3 + b.$6) / 2),
  ];
  // (No deeper in the ground than where it rests: a slope, a bump. And
  // where it rests against rough rock, the rock is not looked at.)
  var dug = -give + 0.001, rock = true;
  for (final b in rest) {
    for (final (px, pz) in corners(b)) {
      if (o.level == 0) dug = math.max(dug, _floorAt(d, px, pz) - b.$2);
      if (!roomClearanceOk(d, px, pz, 0.02, y: b.$2)) rock = false;
    }
  }

  bool clear(_Box b) {
    for (final (cx, cz) in _cells(d, b)) {
      if (!d.isFloor(cx, cz)) return false;
      // (Down in a pit: the floor round it is its sides.)
      if (o.level == 0 &&
          d.pits.isNotEmpty &&
          -b.$2 > dug &&
          d.pitAt(cx, cz) == null) {
        return false;
      }
    }
    for (final t in things) {
      if (_meet(t, b)) return false;
    }
    for (final (px, pz) in corners(b)) {
      if (_ceilingAt(d, px, pz) case final h? when b.$5 > h) return false;
      if (o.level == 0 && _floorAt(d, px, pz) - b.$2 > dug) return false;
      if (rock && !roomClearanceOk(d, px, pz, 0.02, y: b.$2)) return false;
    }
    return true;
  }

  bool wayClear(PlatformMotion m) {
    // (Its far end first: that is where most run into something.)
    for (final at in _poses(m, p).toList().reversed) {
      if (!boxes(at).every(clear)) return false;
    }
    return true;
  }

  var kept = 1.0;
  var out = m;
  if (!p.throughWalls) {
    // (Down in fiftieths to the longest that is clear.)
    for (var i = 50; i >= 0; i--) {
      kept = i / 50;
      out = i == 50 ? m : m.scaled(kept);
      if (i == 0 || wayClear(out)) break;
      // (One that turns goes all the way round or not at all.)
      if (turns) i = 1;
    }
  }
  // (Room over it.)
  double? over;
  for (final b in _poses(out, p).expand(boxes)) {
    var h = double.infinity;
    for (final (px, pz) in corners(b)) {
      h = math.min(h, _ceilingAt(d, px, pz) ?? h);
    }
    for (final (cx, cz) in _cells(d, b)) {
      final k = d.deckAt(cx, cz);
      if (k != null && k.height - RoomDeck.slab >= b.$5) {
        h = math.min(h, k.height - RoomDeck.slab);
      }
    }
    final room = h - b.$5 - give;
    if (room < 10 && (over == null || room < over)) over = room;
  }
  return (out, over == null ? null : round4(math.max(0, over)), kept);
}

/// The poses [m] takes [p] through, each about a tenth of a metre from
/// the one before: where it is, and how far it is turned.
Iterable<(PlatformPoint, double)> _poses(
  PlatformMotion m,
  RoomPlatform p,
) sync* {
  if (m.kind != PlatformKind.turn) {
    yield* _steps(m).map((at) => (at, 0.0));
    return;
  }
  final (w, _, dd) = p.size;
  final (ax, _, az) = m.about;
  final far =
      math.sqrt(ax * ax + az * az) +
      (p.round ? w / 2 : math.sqrt(w * w + dd * dd) / 2);
  // (Round about its own middle it is always where it was.)
  final still = m.spin == 0 || (p.round && ax == 0 && az == 0);
  final n = still ? 1 : (2 * math.pi * far / 0.1).ceil();
  for (var i = 0; i < n; i++) {
    final a = 2 * math.pi * i / n;
    yield (m.spin == 0 ? const (0, 0, 0) : m.turnedBy(a), a);
  }
}

/// Points along [m]'s way at most a tenth of a metre apart, its ends
/// among them.
Iterable<PlatformPoint> _steps(PlatformMotion m) sync* {
  final way = m.way;
  yield way.first;
  final n = m.closed ? way.length : way.length - 1;
  for (var i = 0; i < n; i++) {
    final a = way[i], b = way[(i + 1) % way.length];
    final (dx, dy, dz) = (b.$1 - a.$1, b.$2 - a.$2, b.$3 - a.$3);
    final parts = math.max(
      1,
      (math.sqrt(dx * dx + dy * dy + dz * dz) / 0.1).ceil(),
    );
    for (var k = 1; k <= parts; k++) {
      final f = k / parts;
      yield (a.$1 + dx * f, a.$2 + dy * f, a.$3 + dz * f);
    }
  }
}

/// How far [m] goes from where it rests (metres across the floor).
double _reachOf(PlatformMotion m) {
  var r = 0.0;
  for (final (x, _, z) in m.way) {
    r = math.max(r, math.sqrt(x * x + z * z));
  }
  return r;
}

/// What stands in [d] that platform [o] could run into within [reach]
/// of it: decks and their stairs, things, buildings, fences.
Iterable<_Box> _things(RoomDesign d, PlacedObject o, double reach) sync* {
  final (ox, _, oz, _) = objectPlacement(d, o);
  final p = o.platform!;
  final far = reach + (p.width + p.depth) * RoomDesign.cell;
  bool near(_Box b) =>
      b.$1 < ox + far && b.$4 > ox - far && b.$3 < oz + far && b.$6 > oz - far;
  const cell = RoomDesign.cell;
  final hw = d.widthM / 2, hd = d.depthM / 2;
  for (final k in d.decks) {
    final x0 = k.x * cell - hw, z0 = k.z * cell - hd;
    // (Its parapet stands round its edge.)
    final b = (
      x0,
      k.solid ? 0.0 : k.height - RoomDeck.slab,
      z0,
      x0 + k.width * cell,
      k.height,
      z0 + k.depth * cell,
    );
    if (!near(b)) continue;
    if (o.level == 0) yield b;
    const t = RoomDeck.parapetThickness;
    final top = k.height + k.parapetHeight;
    if (k.parapetHeight > 0) {
      yield (b.$1, k.height, b.$3, b.$4, top, b.$3 + t);
      yield (b.$1, k.height, b.$6 - t, b.$4, top, b.$6);
      yield (b.$1, k.height, b.$3, b.$1 + t, top, b.$6);
      yield (b.$4 - t, k.height, b.$3, b.$4, top, b.$6);
    }
    for (final (cx, cz) in deckColumnCells(d, k)) {
      final x = cx * cell - hw, z = cz * cell - hd;
      yield (x, 0, z, x + cell, k.height, z + cell);
    }
    for (final s in k.stairs) {
      for (final (cx, cz) in s.cells(k)) {
        final x = cx * cell - hw, z = cz * cell - hd;
        yield (x, 0, z, x + cell, k.height, z + cell);
      }
    }
  }
  // (Stairs down into a pit, under the floor.)
  for (final k in d.pits) {
    for (final s in k.stairs) {
      final (deck, f) = k.flight(s);
      for (final (cx, cz) in f.cells(deck)) {
        final x = cx * cell - hw, z = cz * cell - hd;
        yield (x, -k.deep, z, x + cell, 0, z + cell);
      }
    }
  }
  for (final q in d.objects) {
    if (q.id == o.id || q.platform != null) continue;
    final t = roomObjectType(q.type);
    if (t == null || t.cover) continue;
    final b = _objectBox(d, q, t);
    if (near(b)) yield b;
  }
  if (!d.outdoor) return;
  for (final b in d.buildings) {
    final (x0, z0, x1, z1) = buildingRect(d, b);
    if (!near((x0, 0, z0, x1, 0, z1))) continue;
    final (floor, low) = buildingBase(d, b);
    yield (x0, low - 1, z0, x1, floor + b.floors * b.storey + 0.6, z1);
  }
  for (final run in fenceLayout(d)) {
    for (final f in run.panels) {
      final t = roomObjectType(f.object);
      yield (
        math.min(f.a.$1, f.b.$1) - 0.05,
        math.min(f.a.$2, f.b.$2) - 0.2,
        math.min(f.a.$3, f.b.$3) - 0.05,
        math.max(f.a.$1, f.b.$1) + 0.05,
        math.max(f.a.$2, f.b.$2) + (t?.height ?? 1.8),
        math.max(f.a.$3, f.b.$3) + 0.05,
      );
    }
  }
}

final _bounds = <String, (Vector3, Vector3)>{};

/// [o]'s box in room space: its shape's (in its own space, once a type),
/// turned as it stands; a car's or an item's its footprint and height.
_Box _objectBox(RoomDesign d, PlacedObject o, RoomObjectType t) {
  final (lo, hi) = _bounds[t.id] ??= () {
    final lo = Vector3.all(double.infinity), hi = Vector3.all(-1e9);
    for (final p in t.shape().parts) {
      final pos = p.mesh.positions;
      for (var i = 0; i < pos.length; i += 3) {
        final v = p.transform.transformed3(
          Vector3(pos[i], pos[i + 1], pos[i + 2]),
        );
        Vector3.min(lo, v, lo);
        Vector3.max(hi, v, hi);
      }
    }
    if (lo.x.isFinite) return (lo, hi);
    final w = t.w * RoomDesign.cell / 2, dd = t.d * RoomDesign.cell / 2;
    return (Vector3(-w, 0, -dd), Vector3(w, t.height, dd));
  }();
  final (x, y, z, a) = objectPlacement(d, o);
  final c = math.cos(a), s = math.sin(a);
  var (x0, z0, x1, z1) = (1e9, 1e9, -1e9, -1e9);
  for (final (px, pz) in [
    (lo.x, lo.z),
    (lo.x, hi.z),
    (hi.x, lo.z),
    (hi.x, hi.z),
  ]) {
    final rx = px * c + pz * s, rz = -px * s + pz * c;
    x0 = math.min(x0, x + rx);
    x1 = math.max(x1, x + rx);
    z0 = math.min(z0, z + rz);
    z1 = math.max(z1, z + rz);
  }
  return (x0, y + lo.y, z0, x1, y + hi.y, z1);
}

/// What a game reads of platform [o] of [d] (its node's `extras.motion`;
/// EXPORTS.md, "Moving platforms"). [node]: the names of the things that
/// link to it.
Map<String, Object?>? platformExtras(
  RoomDesign d,
  PlacedObject o,
  String Function(String id) node,
) {
  final p = o.platform, m = platformMotionIn(d, o);
  if (p == null || m == null) return null;
  final (w, t, dd) = p.size;
  double r(double v) => round4(v);
  return {
    ...m.toJson(),
    'node': '${o.id}_platform',
    'rest': [0, r(p.top), 0],
    'way': [
      for (final (x, y, z) in m.way) [r(x), r(y), r(z)],
    ],
    if (m.closed) 'closed': true,
    'solid': {
      if (p.round) 'round': true,
      'min': [r(-w / 2), r(-t), r(-dd / 2)],
      'max': [r(w / 2), 0, r(dd / 2)],
    },
    'carries': true,
    'headroom': ?platformHeadroom(d, o),
    if (p.throughWalls) 'throughWalls': true,
    if (m.kind == PlatformKind.swing)
      'chains': {
        'nodes': ['${o.id}_chain0', '${o.id}_chain1'],
        'axis': [0, 0, 1],
      },
    'triggers': [
      for (final (from, l) in d.linksTo(o.id))
        {'node': node(from), 'action': l.action},
    ],
  };
}
