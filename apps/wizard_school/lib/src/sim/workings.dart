/// What a place does when she pushes and stands on things: crates that
/// slide a step at a time, plates that go down under a weight, gates that
/// open. Pure Dart.
library;

import 'dart:math' as math;

import 'hero.dart';
import 'moving.dart';
import 'platform_motion.dart';
import 'solids.dart';

/// A crate or block she can push, a metre at a time.
class PushBlock {
  PushBlock(this.box) : _start = (box.x, box.y, box.z);
  final MovingBox box;
  final (double, double, double) _start;

  /// Where it is being pushed to (null: it stands).
  (double, double)? to;

  /// On its plate for good.
  bool home = false;

  void reset() {
    box
      ..x = _start.$1
      ..y = _start.$2
      ..z = _start.$3;
    to = null;
    home = false;
  }
}

/// A plate and the gate it opens.
class PlateGate {
  PlateGate({
    required this.plate,
    required this.gate,
    required this.plateDown,
    required this.gateUp,
  }) : _plateAt = plate.y,
       _gateAt = gate.y;
  final MovingBox plate, gate;

  /// How far the plate sinks and the gate rises (metres).
  final double plateDown, gateUp;
  final double _plateAt, _gateAt;

  /// 0 shut to 1 open.
  double open = 0, down = 0;

  /// Something heavy stays on it: open for good.
  bool held = false;
  bool _told = false;

  void reset() {
    open = down = 0;
    held = _told = false;
    plate.y = _plateAt;
    gate.y = _gateAt;
  }
}

/// A platform that moves by itself, by the creators' own sums
/// (platform_motion.dart, as it is in room_kit).
class Rider {
  Rider(
    this.motion,
    this.box, {
    required this.x,
    required this.y,
    required this.z,
    required this.turn,
  }) : _state = PlatformState(motion) {
    advance(0, false);
    box.mark();
  }
  final PlatformMotion motion;
  final MovingBox box;

  /// Where it rests, and how its object stands turned.
  final double x, y, z, turn;
  PlatformState _state;
  late PlatformNow now;

  void reset() {
    _state = PlatformState(motion);
    advance(0, false);
  }

  void advance(double dt, bool ridden) {
    now = platformAt(motion, _state, dt, ridden);
    final (ox, oy, oz) = now.offset;
    final c = math.cos(turn), s = math.sin(turn);
    box
      ..x = x + ox * c + oz * s
      ..y = y + oy
      ..z = z - ox * s + oz * c
      ..turn = turn + now.turn
      ..gone = !now.solid;
  }
}

class Workings {
  Workings(
    this.solids, {
    this.blocks = const [],
    this.gates = const [],
    this.platforms = const [],
  });

  final Solids solids;
  final List<PushBlock> blocks;
  final List<PlateGate> gates;
  final List<Rider> platforms;

  /// What happens, for sounds and pictures: `push`, `pushed`, `plate`,
  /// `gate`.
  void Function(String what, MovingBox at) tell = (_, _) {};

  static const pushStep = 1.0, pushSpeed = 1.1, pushAfter = 0.18;
  static const gateTime = 1.4;

  /// The block she is pushing now.
  PushBlock? pushing;
  PushBlock? _against;

  /// The one she leans on: pushing it, or about to.
  PushBlock? get against => pushing ?? _against;
  double _for = 0;

  /// Everything where it was at first.
  void reset() {
    pushing = _against = null;
    _for = 0;
    for (final b in blocks) {
      b.reset();
    }
    for (final g in gates) {
      g.reset();
    }
    for (final p in platforms) {
      p.reset();
    }
    for (final m in solids.moving) {
      m.mark();
    }
  }

  /// One step on, before she takes hers.
  void advance(double dt, Hero h, HeroWish w) {
    for (final m in solids.moving) {
      m.mark();
    }
    for (final p in platforms) {
      final still = p.now.shake == (0.0, 0.0);
      p.advance(dt, identical(h.on, p.box));
      if (still && p.now.shake != (0.0, 0.0)) tell('shake', p.box);
    }
    _push(dt, h, w);
    for (final g in gates) {
      _gate(g, dt, h);
    }
  }

  void _push(double dt, Hero h, HeroWish w) {
    if (pushing case final PushBlock b) {
      final m = b.box;
      final (tx, tz) = b.to!;
      final dx = tx - m.x, dz = tz - m.z;
      final d = math.sqrt(dx * dx + dz * dz), go = pushSpeed * dt;
      // (She comes in behind its middle, so she never slides off its side.)
      final toMiddle = 1 - math.exp(-8 * dt);
      if (dx.abs() > dz.abs()) {
        h.z += (m.z - h.z) * toMiddle;
      } else if (d > 0) {
        h.x += (m.x - h.x) * toMiddle;
      }
      if (d > go) {
        m.x += dx / d * go;
        m.z += dz / d * go;
      } else {
        m.x = tx;
        m.z = tz;
        b.to = pushing = null;
        _for = 0;
        tell('pushed', m);
      }
      // (Onto a plate, off a rim: it lies on what is under it.)
      m.y = _under(m) ?? m.y;
      return;
    }
    for (final b in blocks) {
      if (b.home) continue;
      final way = _wayOf(b.box, h, w);
      if (way == null) continue;
      _for = identical(_against, b) ? _for + dt : 0;
      _against = b;
      if (_for < pushAfter || !_free(b.box, way.$1, way.$2)) return;
      b.to = (b.box.x + way.$1 * pushStep, b.box.z + way.$2 * pushStep);
      pushing = b;
      tell('push', b.box);
      return;
    }
    _against = null;
    _for = 0;
  }

  double? _under(MovingBox m) {
    final was = m.gone;
    m.gone = true;
    final y = solids.floorBelow(m.x, m.z, m.y + 0.3)?.y;
    m.gone = was;
    return y;
  }

  /// Which way she pushes [m], or null: on her feet beside it, at it.
  (double, double)? _wayOf(MovingBox m, Hero h, HeroWish w) {
    if (!h.grounded || (h.y - m.bottom).abs() > 0.3) return null;
    final dx = m.x - h.x, dz = m.z - h.z;
    final alongX = dx.abs() / m.halfX > dz.abs() / m.halfZ;
    final gap = alongX ? dx.abs() - m.halfX : dz.abs() - m.halfZ;
    final beside = alongX ? dz.abs() : dx.abs();
    if (gap > h.tuning.radius + 0.06) return null;
    // (Not from its corner.)
    if (beside > (alongX ? m.halfZ : m.halfX)) return null;
    final way = alongX ? (dx.sign, 0.0) : (0.0, dz.sign);
    final asked = w.x * way.$1 + w.z * way.$2;
    final length = math.sqrt(w.x * w.x + w.z * w.z);
    return length > 0.3 && asked > length * 0.8 ? way : null;
  }

  /// Whether it can go that way, and she could still get behind it after:
  /// so it is never stuck in a corner or over an edge.
  bool _free(MovingBox m, double dx, double dz) {
    final was = m.gone;
    m.gone = true;
    var free = true;
    final reach = pushStep + m.halfX + behind;
    for (final side in [-0.9, 0.0, 0.9]) {
      final sx = m.x + dz * side * m.halfX, sz = m.z + dx * side * m.halfZ;
      for (final up in [0.35, 0.9]) {
        final y = m.bottom + up;
        final way = solids.clear(
          sx,
          y,
          sz,
          sx + dx * reach,
          y,
          sz + dz * reach,
        );
        if (way < 1) free = false;
      }
      for (var s = 0.5; s <= reach; s += 0.5) {
        final f = solids.floorBelow(sx + dx * s, sz + dz * s, m.bottom + 0.3);
        if (f == null || f.y < m.bottom - 0.25) free = false;
      }
    }
    m.gone = was;
    return free;
  }

  /// The room she needs behind it.
  static const behind = 0.8;

  void _gate(PlateGate g, double dt, Hero h) {
    final p = g.plate;
    bool on(double x, double z, double y) =>
        p.covers(x, z) && (y - p.top).abs() < 0.2;
    for (final b in blocks) {
      if (b.to == null && !b.home && on(b.box.x, b.box.z, b.box.bottom)) {
        b.home = g.held = true;
      }
    }
    final weight = g.held || (h.grounded && on(h.x, h.z, h.y));
    if (weight && g.down == 0) tell('plate', p);
    g.down = (g.down + (weight ? dt : -dt) / 0.15).clamp(0.0, 1.0);
    p.y = g._plateAt - g.plateDown * g.down;
    // (It opens a hand's breadth for her weight; only a crate holds it.)
    final to = g.held
        ? 1.0
        : weight
        ? 0.12
        : 0.0;
    if (g.held && !g._told) {
      g._told = true;
      tell('gate', g.gate);
    }
    if (g.open < to) g.open = math.min(to, g.open + dt / gateTime);
    if (g.open > to) g.open = math.max(to, g.open - dt / gateTime * 2);
    g.gate.y = g._gateAt + g.gateUp * g.open;
  }
}
