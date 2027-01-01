/// Walking round a room (the Room Creator's walk mode, and any game that
/// plays a room): where a person can stand ([WalkMap]: the floor plan,
/// decks, stairs and ramps, kept clear of walls, furniture, columns and
/// parapets), what is in reach and what using it does ([walkActions],
/// [useThing]: the room's logic, links included), where a seat's sitter
/// goes, on a running ride too ([seatPose]), and how a character draws
/// in a room's sort ([joinRoomSort]).
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'build.dart' show roomClearanceOk, roomSortGroup;
import 'catalogue.dart';
import 'design.dart';
import 'logic.dart';
import 'rules.dart';
import 'walk_platforms.dart';

export 'walk_platforms.dart';

/// Where a person can stand in room [design], and how they move: a
/// circle [radius] wide that steps up or down at most [climb] at a time
/// (a stair's step; a parapet or a deck's edge is more).
class WalkMap {
  /// [from]: the map of the same room before something in it changed (its
  /// moving platforms go on from where they are).
  WalkMap(this.design, {WalkMap? from})
    : platforms = WalkPlatform.of(design, from?.platforms ?? const []) {
    final d = design;
    for (final o in d.objects) {
      // (A moving platform is wherever it is now.)
      if (o.platform != null) continue;
      final t = roomObjectType(o.type);
      if (t == null || !blocks(t) || o.on != null) continue;
      final cells = objectCells(o);
      (o.level == 0 ? _blocked0 : _blocked1).addAll(cells);
    }
    for (final k in d.decks) {
      _blocked0.addAll(deckColumnCells(d, k));
      // (Nothing under a solid ledge.)
      if (k.solid) {
        for (var x = k.x; x < k.x + k.width; x++) {
          for (var z = k.z; z < k.z + k.depth; z++) {
            _blocked0.add((x, z));
          }
        }
      }
      for (final s in k.stairs) {
        for (final c in s.cells(k)) {
          _stairs[c] = (k, s);
        }
      }
    }
    for (final p in d.pits) {
      for (final s in p.stairs) {
        final (k, f) = p.flight(s);
        for (final c in f.cells(k)) {
          _stairs[c] = (k, f);
        }
      }
    }
  }

  final RoomDesign design;

  /// The moving platforms, as they are now ([carried] moves them on).
  final List<WalkPlatform> platforms;
  final _blocked0 = <(int, int)>{}, _blocked1 = <(int, int)>{};
  final _stairs = <(int, int), (RoomDeck, RoomStair)>{};

  /// The person's half width, and the most they step up or down at once.
  static const radius = 0.2, climb = 0.3;

  /// Room under a deck a person needs to walk beneath it.
  static const headroom = 1.9;

  /// Whether a thing of type [t] is in the way (a rug, a decal, track or
  /// a rink's floor is walked over; wall and ceiling things are above).
  static bool blocks(RoomObjectType t) =>
      t.mount == RoomMount.floor && !t.cover && t.height > 0.15;

  /// The cell at room-space ([x], [z]).
  (int, int) cellAt(double x, double z) => (
    ((x + design.widthM / 2) / RoomDesign.cell).floor(),
    ((z + design.depthM / 2) / RoomDesign.cell).floor(),
  );

  /// Water in a pit up to this deep (metres) is waded in.
  static const wade = 0.9;

  /// Every height a person could stand at on ([x], [z]): the floor, a
  /// deck's top, a stair's step or a ramp, a pit's floor (dry, or in
  /// water shallow enough to wade in; never over a bottomless one), a
  /// moving platform's top; none with a platform on it or too low over it.
  List<double> surfaces(double x, double z) {
    final still = _surfaces(x, z);
    if (platforms.isEmpty) return still;
    if (platforms.any((p) => p.post(x, z))) return const [];
    final here = [
      for (final p in platforms)
        if (p.covers(x, z)) p,
    ];
    if (here.isEmpty) return still;
    return [
      for (final s in [...still, for (final p in here) p.top])
        if (!here.any((p) => p.top > s + 0.005 && p.under < s + headroom)) s,
    ];
  }

  /// Moves the platforms on by [dt] seconds with nobody on them.
  void unridden(double dt) {
    for (final p in platforms) {
      p.step(dt, false);
    }
  }

  /// Moves the platforms on by [dt] seconds with someone standing at ([x],
  /// [z], [y]), and says where that leaves them: carried by the one they
  /// are on, moved out of the way of one that comes at them, or with
  /// nothing under them ([WalkCarry.fell]).
  WalkCarry carried(double dt, double x, double z, double y) {
    if (platforms.isEmpty) return WalkCarry(x, z, y);
    WalkPlatform? on;
    for (final p in platforms) {
      if (p.covers(x, z) &&
          (p.top - y).abs() < 0.02 &&
          (on == null || p.top > on.top)) {
        on = p;
      }
    }
    for (final p in platforms) {
      p.step(dt, identical(p, on));
    }
    if (on != null && on.now.solid) {
      final (nx, nz, turned) = on.carry(x, z);
      return WalkCarry(nx, nz, on.top, turned: turned, launch: on.now.launch);
    }
    final h = standAt(x, z, y);
    if (h != null) return WalkCarry(x, z, h);
    // (Pushed aside, if there is floor beside them.)
    if (on == null) {
      final aside = nearestFit(x, z, y, reach: 1.5);
      if (aside != null && (aside.$3 - y).abs() <= climb) {
        return WalkCarry(aside.$1, aside.$2, aside.$3);
      }
    }
    return WalkCarry(x, z, y, fell: true);
  }

  /// Whether they stand on the room itself at ([x], [z], [y]), with room
  /// all round, not on something that moves.
  bool firm(double x, double z, double y) =>
      !platforms.any((p) => p.covers(x, z) && p.top <= y + 0.02) &&
      _surfaces(x, z).any((s) => (s - y).abs() < 0.02) &&
      fits(x, z, y);

  /// How deep the pit under ([x], [z]) is (metres; null: none, or no floor
  /// to it).
  double? pitUnder(double x, double z) {
    if (design.pits.isEmpty) return null;
    final (cx, cz) = cellAt(x, z);
    final p = design.pitAt(cx, cz);
    return p == null || p.bottomless ? null : p.deep;
  }

  List<double> _surfaces(double x, double z) {
    final d = design;
    final (cx, cz) = cellAt(x, z);
    if (!d.isFloor(cx, cz)) return const [];
    final stair = _stairs[(cx, cz)];
    final out = <double>[];
    final deck = d.deckAt(cx, cz);
    if (stair != null) {
      out.add(_stairHeight(stair.$1, stair.$2, x, z));
      // (Down on a floor or in a pit; one on a lower deck has that
      // deck's underneath under it.)
      if (stair.$2.base == 0) return out;
    }
    final under = deck == null || deck.height - RoomDeck.slab >= headroom;
    final pit = d.pits.isEmpty ? null : d.pitAt(cx, cz);
    if (pit != null) {
      if (!pit.bottomless &&
          pit.liquidDepth <= wade &&
          (stair == null || stair.$2.base > 0)) {
        out.add(-pit.deep);
      }
    } else if (under && !_blocked0.contains((cx, cz))) {
      out.add(groundHeight(d, x, z));
    }
    if (stair != null && stair.$2.base > 0) return out;
    if (deck != null && !_blocked1.contains((cx, cz))) out.add(deck.height);
    return out;
  }

  /// A stair's or ramp's height at ([x], [z]), on its cells.
  double _stairHeight(RoomDeck k, RoomStair s, double x, double z) {
    const c = RoomDesign.cell;
    final h = s.riseOf(k);
    final l =
        k.edgeLine(s.side) * c -
        (s.side.alongX ? design.depthM : design.widthM) / 2;
    final out = switch (s.side) {
      RoomWall.back => l - z,
      RoomWall.front => z - l,
      RoomWall.left => l - x,
      RoomWall.right => x - l,
    };
    final len = s.length(h) * c;
    final o = out.clamp(0.0, len);
    if (s.ramp) return s.base + h * (1 - o / len);
    final run = s.run(h), rise = s.rise(h);
    final j = (o / run).floor().clamp(0, s.steps(h) - 1);
    return s.base + h - j * rise;
  }

  /// The height to stand at on ([x], [z]) coming from height [y]: the
  /// nearest surface there within [climb] (null: nowhere to stand).
  double? standAt(double x, double z, double y) {
    double? best;
    for (final s in surfaces(x, z)) {
      final dy = (s - y).abs();
      if (dy <= climb && (best == null || dy < (best - y).abs())) best = s;
    }
    return best;
  }

  /// Whether a person fits at ([x], [z]) standing at [y]: every point
  /// round them has somewhere to stand within [climb] of it.
  bool fits(double x, double z, double y) {
    for (var i = 0; i < 8; i++) {
      final a = i * math.pi / 4;
      if (standAt(x + math.cos(a) * radius, z + math.sin(a) * radius, y) ==
          null) {
        return false;
      }
    }
    // (Rough rock bulges into the room: kept clear of it too.)
    if (!roomClearanceOk(design, x, z, radius, y: y)) return false;
    return standAt(x, z, y) != null;
  }

  /// Moves a person at ([x], [z], [y]) by ([dx], [dz]) metres, sliding
  /// along what is in the way; where they end up and the height there.
  (double, double, double) move(
    double x,
    double z,
    double y,
    double dx,
    double dz,
  ) {
    final n = math.max(1, (math.sqrt(dx * dx + dz * dz) / 0.08).ceil());
    final sx = dx / n, sz = dz / n;
    for (var i = 0; i < n; i++) {
      for (final (mx, mz) in [(sx, sz), (sx, 0.0), (0.0, sz)]) {
        if (mx == 0 && mz == 0) continue;
        final h = standAt(x + mx, z + mz, y);
        if (h != null && fits(x + mx, z + mz, h)) {
          x += mx;
          z += mz;
          y = h;
          break;
        }
      }
    }
    return (x, z, y);
  }

  /// The nearest place a person fits to ([x], [z]) at about height [y]
  /// (any height if none is near it), searched out to [reach] metres.
  (double, double, double)? nearestFit(
    double x,
    double z,
    double y, {
    double reach = 6,
  }) {
    (double, double, double)? any;
    for (var r = 0.0; r <= reach; r += 0.1) {
      final steps = r == 0 ? 1 : math.max(8, (r * 2 * math.pi / 0.1).ceil());
      for (var i = 0; i < steps; i++) {
        final a = i * 2 * math.pi / steps;
        final px = x + math.cos(a) * r, pz = z + math.sin(a) * r;
        for (final s in surfaces(px, pz)) {
          if (!fits(px, pz, s)) continue;
          if ((s - y).abs() <= climb) return (px, pz, s);
          any ??= (px, pz, s);
        }
      }
      if (any != null && r > 1) return any;
    }
    return any;
  }

  /// Where a person starts: just inside the first door, else the floor's
  /// middle (the nearest place that fits).
  (double, double, double) start() {
    final d = design;
    for (final o in d.openings) {
      if (o.kind != OpeningKind.door) continue;
      final cells = openingCells(d, o);
      final (cx, cz) = cells[cells.length ~/ 2];
      final (ix, iz) = o.wall.inward;
      final (x, z) = d.cellCentre(cx + ix * 1.5, cz + iz * 1.5);
      final p = nearestFit(x, z, d.floorOf(o), reach: 3);
      if (p != null) return p;
    }
    return nearestFit(0, 0, 0, reach: math.max(d.widthM, d.depthM)) ??
        (0.0, 0.0, 0.0);
  }
}

/// Something walk mode can do to a thing: [verb] (`use`, `sit`, `read`,
/// `ride`: sit on a ride's seat, `run`: start or stop a ride) and the
/// prompt shown for it.
class WalkAction {
  const WalkAction(this.id, this.verb, this.label);
  final String id, verb, label;

  @override
  String toString() => '$verb $id ($label)';
}

String _name(String label) =>
    label.isEmpty ? label : label[0].toLowerCase() + label.substring(1);

/// What thing [id] (an object or a door) offers, the main thing first
/// (none: nothing to do with it).
List<WalkAction> walkActions(RoomDesign d, String id) {
  final w = d.opening(id);
  if (w != null) {
    // (An open passage: nothing to open; a linked one leads on.)
    if (w.kind != OpeningKind.door || w.passage) return const [];
    final v = w.value;
    final what = w.roll ? 'shutter' : 'door';
    return [
      WalkAction(
        id,
        'use',
        v == 'locked'
            ? 'Try the $what'
            : v == 'open'
            ? 'Close the $what'
            : 'Open the $what',
      ),
    ];
  }
  final o = d.object(id);
  final t = o == null ? null : roomObjectType(o.type);
  if (o == null || t == null) return const [];
  final tags = t.tags;
  final name = _name(t.label);
  final v = o.value;
  final states = tags.states;
  final out = <WalkAction>[];
  if (tags.seats.isNotEmpty) {
    out.add(
      WalkAction(
        id,
        tags.ride != null ? 'ride' : 'sit',
        tags.ride != null ? 'Ride the $name' : 'Sit on the $name',
      ),
    );
  }
  if (tags.ride != null && states.contains('running')) {
    out.add(
      WalkAction(
        id,
        'run',
        v == 'running' ? 'Stop the $name' : 'Start the $name',
      ),
    );
  } else if (tags.readable != null) {
    out.add(WalkAction(id, 'read', 'Read the $name'));
  } else if (tags.trigger != null) {
    out.add(
      WalkAction(id, 'use', switch (tags.trigger) {
        'button' => 'Press the $name',
        'lever' => 'Pull the $name',
        'key' => 'Use the $name',
        _ => 'Flip the $name',
      }),
    );
  } else if (tags.holds) {
    out.add(
      WalkAction(id, 'use', switch (v) {
        'locked' => 'Try the $name',
        'open' => 'Close the $name',
        'empty' => 'Look in the $name',
        _ => 'Open the $name',
      }),
    );
  } else if (states.length >= 2) {
    out.add(
      WalkAction(id, 'use', switch (v) {
        'broken' => 'Try the $name',
        _ when v == states.first => 'Switch on the $name',
        _ => 'Switch off the $name',
      }),
    );
  }
  return out;
}

/// What a using of thing [id] changes: the room after it and what to
/// say (a locked door, a note's words, what a chest holds).
class WalkUse {
  const WalkUse(this.design, this.say, [this.changed = const []]);
  final RoomDesign design;
  final String? say;

  /// The things whose state changed (the thing itself and its links').
  final List<String> changed;
}

/// Uses thing [id]: a door opens or shuts, a lamp switches, a chest opens
/// (and says what is in it), a note is read, a switch, lever, button or
/// key works what it links to, a ride starts or stops ([verb] `run`).
WalkUse useThing(RoomDesign d, String id, {String verb = 'use'}) {
  final w = d.opening(id);
  if (w != null) {
    final v = w.value;
    if (v == null) return WalkUse(d, null);
    if (v == 'locked') return WalkUse(d, 'It is locked.');
    final next = v == 'open' ? 'closed' : 'open';
    return WalkUse(withValue(d, id, next), null, [id]);
  }
  final o = d.object(id);
  final t = o == null ? null : roomObjectType(o.type);
  if (o == null || t == null) return WalkUse(d, null);
  final tags = t.tags;
  final v = o.value;
  final states = tags.states;
  if (verb == 'read' || (tags.readable != null && verb == 'use')) {
    final text = o.text?.trim() ?? '';
    return WalkUse(d, text.isEmpty ? 'Nothing is written on it.' : text);
  }
  if (verb == 'run') {
    final next = v == 'running' ? 'off' : 'running';
    return WalkUse(withValue(d, id, next), null, [id]);
  }
  if (tags.trigger != null) {
    var out = d;
    final changed = <String>[];
    if (tags.trigger == 'button') {
      // (A button goes down and comes back up: it works its links each
      // press.)
    } else if (states.length >= 2) {
      out = withValue(out, id, v == states[1] ? states[0] : states[1]);
      changed.add(id);
    }
    final said = <String>[];
    for (final l in o.links) {
      final before = valueOf(out, l.target);
      out = _applyLink(out, l);
      if (valueOf(out, l.target) != before) {
        changed.add(l.target);
        if (tags.trigger == 'key') said.add(_thingName(out, l.target));
      }
    }
    if (tags.trigger == 'key') {
      return WalkUse(
        out,
        said.isEmpty
            ? 'Nothing here for this key.'
            : 'Unlocked: ${said.join(', ')}.',
        changed,
      );
    }
    return WalkUse(out, o.links.isEmpty ? 'Click.' : null, changed);
  }
  if (tags.holds) {
    if (v == 'locked') return WalkUse(d, 'It is locked.');
    final items = o.contents;
    final list = items.isEmpty
        ? 'It is empty.'
        : 'Inside: ${items.map((i) => i.count > 1 ? '${i.count} ${i.name}' : i.name).join(', ')}.';
    if (!states.contains('open')) return WalkUse(d, list);
    if (v == 'open' || v == 'empty') {
      return WalkUse(withValue(d, id, 'closed'), null, [id]);
    }
    return WalkUse(withValue(d, id, 'open'), list, [id]);
  }
  if (states.length >= 2) {
    if (v == 'broken') return WalkUse(d, 'It is broken.');
    final next = v == states.first ? states[1] : states.first;
    return WalkUse(withValue(d, id, next), null, [id]);
  }
  return WalkUse(d, null);
}

String _thingName(RoomDesign d, String id) {
  final o = d.object(id);
  if (o != null) return _name(roomObjectType(o.type)?.label ?? id);
  return d.opening(id)?.roll == true ? 'shutter' : 'door';
}

/// [d] after link [l] works its target.
RoomDesign _applyLink(RoomDesign d, RoomLink l) {
  final states = statesOf(d, l.target);
  final v = valueOf(d, l.target);
  if (states.isEmpty || v == null) return d;
  if (l.action == 'toggle') {
    if (states.length < 2 || v == 'locked' || v == 'broken') return d;
    return withValue(d, l.target, v == states[1] ? states[0] : states[1]);
  }
  if (l.action == 'unlock' && v != 'locked') return d;
  final to = linkActionState[l.action];
  return to == null ? d : withValue(d, l.target, to);
}

/// The thing in reach of a person at ([x], [z]) standing at [y] and
/// facing [facing] (radians about +y, 0 is +z) that has something to do
/// ([walkActions]), the nearest in front first; null: none within
/// [reach] metres.
String? thingInReach(
  RoomDesign d,
  double x,
  double z,
  double y,
  double facing, {
  double reach = 0.75,
}) {
  final fx = math.sin(facing), fz = math.cos(facing);
  String? best;
  var bestScore = double.infinity;
  void consider(String id, double x0, double z0, double x1, double z1) {
    if (walkActions(d, id).isEmpty) return;
    final px = x.clamp(x0, x1), pz = z.clamp(z0, z1);
    final dx = px - x, dz = pz - z;
    final dist = math.sqrt(dx * dx + dz * dz);
    if (dist > reach) return;
    // (Behind them counts for less: what they face wins.)
    final ahead = dist < 1e-6 ? 1.0 : (dx * fx + dz * fz) / dist;
    final score = dist + (1 - ahead) * 0.45;
    if (score < bestScore) {
      bestScore = score;
      best = id;
    }
  }

  (double, double, double, double) rect(int cx, int cz, int w, int dd) {
    final (x0, z0) = d.cellCentre(cx - 0.5, cz - 0.5);
    return (x0, z0, x0 + w * RoomDesign.cell, z0 + dd * RoomDesign.cell);
  }

  for (final o in d.objects) {
    final t = roomObjectType(o.type);
    // (A ceiling thing is out of reach: a wall switch works it.)
    if (t == null || t.mount == RoomMount.ceiling) continue;
    final h = standHeight(d, o);
    // (On its level: a thing on a deck from the deck, not from under it;
    // a wall or ceiling thing from the floor of its level.)
    final base = t.mount == RoomMount.floor
        ? h
        : levelHeight(d, o.level, o.x, o.z);
    if ((base - y).abs() > 1.2) continue;
    final (w, dd) = t.footprint(o.turn);
    final (x0, z0, x1, z1) = rect(o.x, o.z, w, dd);
    consider(o.id, x0, z0, x1, z1);
  }
  {
    for (final w in d.openings) {
      if (w.kind != OpeningKind.door) continue;
      // (Off a deck, from the deck.)
      if (w.level == 0 ? y >= 0.5 : (d.floorOf(w) - y).abs() > 0.5) continue;
      final cells = openingCells(d, w);
      final (ax, az) = cells.first;
      final (bx, bz) = cells.last;
      // (The row of floor inside it.)
      final (x0, z0, _, _) = rect(math.min(ax, bx), math.min(az, bz), 1, 1);
      final (_, _, x1, z1) = rect(math.max(ax, bx), math.max(az, bz), 1, 1);
      consider(w.id, x0, z0, x1, z1);
    }
  }
  return best;
}

final _moving = <String, Map<String, Movable>>{};

/// Object [o]'s moving part [part] (null: the body) as it is [t] seconds
/// into running (0: at rest), as a matrix from the object's own space
/// with every part at rest to room space.
Matrix4 objectPartMatrix(RoomDesign d, PlacedObject o, String? part, double t) {
  final (x, y, z, a) = objectPlacement(d, o);
  final m = Matrix4.compose(
    Vector3(x, y, z),
    Quaternion.axisAngle(Vector3(0, 1, 0), a),
    Vector3.all(1),
  );
  final type = roomObjectType(o.type);
  if (part == null || type == null) return m;
  final moving = _moving[type.id] ??= type.shape().moving;
  // (As the room builds and RoomView.setRide poses them: each part on
  // its pivot in its parent's.)
  Matrix4 move(String g) {
    final mv = moving[g];
    if (mv == null || !mv.rides) return Matrix4.identity();
    final (q, lift) = mv.poseAt(t);
    final own =
        Matrix4.translation(mv.pivot + Vector3(0, lift, 0)) *
        Matrix4.compose(Vector3.zero(), q, Vector3.all(1)) *
        Matrix4.translation(-mv.pivot);
    final p = mv.parent;
    return p == null || !moving.containsKey(p) ? own : move(p) * own;
  }

  return m * move(part);
}

/// Where the hips of whoever sits on seat [index] of object [id] go
/// (room space) and the way they face (radians about +y, 0 is +z), [t]
/// seconds into the ride's running (a ride that is off: at rest).
(Vector3, double)? seatPose(RoomDesign d, String id, int index, double t) {
  final o = d.object(id);
  final type = o == null ? null : roomObjectType(o.type);
  if (o == null || type == null) return null;
  final seats = type.tags.seats;
  if (index < 0 || index >= seats.length) return null;
  final s = seats[index];
  final m = objectPartMatrix(d, o, s.part, o.flag('running') ? t : 0);
  final at = m.transformed3(Vector3(s.x, s.y, s.z));
  final ahead = m.getRotation().transformed(
    Vector3(math.sin(s.facing), 0, math.cos(s.facing)),
  );
  return (at, math.atan2(ahead.x, ahead.z));
}

/// The seat of object [id] nearest ([x], [z]) [t] seconds into its ride.
int nearestSeat(RoomDesign d, String id, double x, double z, double t) {
  final type = roomObjectType(d.object(id)?.type ?? '');
  var best = -1;
  var bestD = double.infinity;
  for (var i = 0; i < (type?.tags.seats.length ?? 0); i++) {
    final p = seatPose(d, id, i, t);
    if (p == null) continue;
    final dx = p.$1.x - x, dz = p.$1.z - z;
    final dd = dx * dx + dz * dz;
    if (dd < bestD) {
      bestD = dd;
      best = i;
    }
  }
  return best;
}

/// Puts everything drawn under [root] (a character in the room) in the
/// room's sort group, so where it and the room's walls, decks and
/// objects overlap on screen the nearer is drawn over the farther, at
/// every angle (in a group of its own its triangles sorted by their
/// middles alone against the room's: a big wall or table triangle's
/// middle could put it over someone standing in front of it).
void joinRoomSort(Node root) {
  if (root.layer >= 0) root.sortGroup = roomSortGroup;
  for (final c in root.children) {
    joinRoomSort(c);
  }
}
