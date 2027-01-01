/// One level being played: walking, bombs, blasts, enemies, the exit.
/// Pure Dart: what happened is told in [events], for whoever draws it.
library;

import 'dart:math';

import 'level.dart';
import 'tuning.dart';

sealed class Event {
  const Event(this.at);
  final Spot at;
}

class Lit extends Event {
  const Lit(super.at);
}

/// A bomb gone off at [at]; [reach] is how far each arm goes
/// (right, left, front, back).
class Blast extends Event {
  const Blast(super.at, this.reach);
  final List<int> reach;
}

class CrateBroken extends Event {
  const CrateBroken(super.at, this.fromX, this.fromZ);

  /// Which way the blast went through it.
  final int fromX, fromZ;
}

class CoreBroken extends Event {
  const CoreBroken(super.at, this.fromX, this.fromZ);
  final int fromX, fromZ;
}

class EnemyBeaten extends Event {
  const EnemyBeaten(super.at, this.enemy);
  final Enemy enemy;
}

class Taken extends Event {
  const Taken(super.at, this.what);
  final PowerUp what;
}

class PlayerDown extends Event {
  const PlayerDown(super.at);
}

class ExitOpened extends Event {
  const ExitOpened(super.at);
}

class Bomb {
  Bomb(this.at, this.reach);
  final Spot at;
  final int reach;
  double left = fuseTime;

  /// The player still stands on it and can walk off it.
  bool under = true;
}

class Walker {
  Walker(Spot at) : x = at.x.toDouble(), z = at.z.toDouble();
  double x, z;

  /// Which way it looks (radians about up, 0 to the front of the screen).
  double facing = 0;
  bool moving = false;
  Spot get spot => (x: x.round(), z: z.round());
}

class Player extends Walker {
  Player() : super(Level.start);
  int lives = startLives, bombs = startBombs, blast = startBlast;
  double speed = walkSpeed;

  /// Seconds left lying down, and seconds nothing can hurt.
  double down = 0, safe = 0;
  bool get up => down <= 0;
}

class Enemy extends Walker {
  Enemy(this.kind, super.at) : from = at, to = at;
  final String kind;
  Spot from, to;
  double get speed => enemySpeeds[kind]!;
}

enum State { playing, won, lost }

class Game {
  Game(this.level, {int? seed})
    : _rng = Random(seed ?? level.seed),
      enemies = [for (final e in level.enemies) Enemy(e.kind, e.at)],
      coresLeft = level.cores.length;

  final Level level;
  final Random _rng;
  final Player player = Player();
  final List<Enemy> enemies;
  final List<Bomb> bombs = [];

  /// Squares on fire and for how long yet.
  final Map<Spot, double> fire = {};

  /// Power-ups lying open.
  final Map<Spot, PowerUp> lying = {};
  int coresLeft;
  bool exitFound = false, exitOpen = false;
  State state = State.playing;
  double time = 0;

  /// Since the last [advance].
  final List<Event> events = [];

  bool get _goalDone => switch (level.rules.goal) {
    Goal.enemies => enemies.isEmpty,
    Goal.cores => coresLeft == 0,
    Goal.both => enemies.isEmpty && coresLeft == 0,
  };

  Bomb? bombAt(Spot s) {
    for (final b in bombs) {
      if (b.at == s) return b;
    }
    return null;
  }

  bool _open(Spot s) => level.at(s) == Cell.floor && !level.cores.contains(s);

  /// Whether the player can be on [s].
  bool free(Spot s) => _open(s) && !(bombAt(s)?.under == false);

  /// [x], [z]: which way the player pushes (right, to the front), at most
  /// 1 long; [bomb]: put one down now.
  void advance(double dt, {double x = 0, double z = 0, bool bomb = false}) {
    events.clear();
    if (state != State.playing) return;
    // (A slow picture must not carry anyone through a wall.)
    for (var left = dt.clamp(0.0, 0.25); left > 0; left -= 1 / 60) {
      _step(min(left, 1 / 60), x, z, bomb);
      bomb = false;
      if (state != State.playing) return;
    }
  }

  void _step(double dt, double x, double z, bool bomb) {
    time += dt;
    final p = player;
    if (p.down > 0) {
      p.moving = false;
      p.down -= dt;
      if (p.down <= 0) {
        if (p.lives <= 0) {
          state = State.lost;
          return;
        }
        p
          ..x = Level.start.x.toDouble()
          ..z = Level.start.z.toDouble()
          ..facing = 0
          ..safe = safeTime;
      }
    } else {
      p.safe = max(0, p.safe - dt);
      _walk(dt, x, z);
      if (bomb) _putDown();
    }
    for (final b in bombs) {
      if (b.under &&
          (!p.up || max((p.x - b.at.x).abs(), (p.z - b.at.z).abs()) > 0.55)) {
        b.under = false;
      }
      b.left -= dt;
    }
    for (final s in [...fire.keys]) {
      if ((fire[s] = fire[s]! - dt) <= 0) fire.remove(s);
    }
    while (true) {
      final due = bombs.where((b) => b.left <= 0).firstOrNull;
      if (due == null) break;
      _explode(due);
    }
    for (final e in enemies) {
      _wander(e, dt);
    }
    for (final e in [...enemies]) {
      if (!fire.containsKey(e.spot)) continue;
      enemies.remove(e);
      events.add(EnemyBeaten(e.spot, e));
    }
    if (p.up) {
      if (lying.remove(p.spot) case final what?) _take(what);
      final touched = enemies.any(
        (e) =>
            (e.x - p.x) * (e.x - p.x) + (e.z - p.z) * (e.z - p.z) <
            touchDistance * touchDistance,
      );
      if (p.safe <= 0 && (touched || fire.containsKey(p.spot))) {
        p
          ..lives -= 1
          ..down = downTime;
        events.add(PlayerDown(p.spot));
      }
    }
    if (exitFound && !exitOpen && _goalDone) {
      exitOpen = true;
      events.add(ExitOpened(level.exit));
    }
    if (exitOpen &&
        p.up &&
        (p.x - level.exit.x).abs() < 0.3 &&
        (p.z - level.exit.z).abs() < 0.3) {
      state = State.won;
    }
  }

  void _take(PowerUp what) {
    final p = player;
    switch (what) {
      case PowerUp.bomb:
        p.bombs = min(mostBombs, p.bombs + 1);
      case PowerUp.blast:
        p.blast = min(mostBlast, p.blast + 1);
      case PowerUp.speed:
        p.speed = min(topSpeed, p.speed + speedStep);
    }
    events.add(Taken(p.spot, what));
  }

  void _putDown() {
    final p = player, s = p.spot;
    if (bombs.length >= p.bombs || !_open(s) || bombAt(s) != null) return;
    // (Not on the exit: it could never be gone down.)
    if (exitFound && s == level.exit) return;
    bombs.add(Bomb(s, p.blast));
    events.add(Lit(s));
  }

  /// Along one row or column at a time; pushed against a corner it slides
  /// round it into the way that is open.
  void _walk(double dt, double x, double z) {
    final p = player;
    p.moving = false;
    if (x * x + z * z < 0.04) return;
    final across = x.abs() >= z.abs();
    if (_go(dt, across, across ? x : z)) return;
    // The other way of a slanting push, if the first is shut.
    final other = across ? z : x;
    if (other.abs() > 0.35) _go(dt, !across, other);
  }

  bool _go(double dt, bool across, double push) {
    final p = player;
    final way = push > 0 ? 1 : -1;
    var along = across ? p.x : p.z, aside = across ? p.z : p.x;
    Spot spot(int along, int aside) =>
        across ? (x: along, z: aside) : (x: aside, z: along);
    final lane = aside.round(), here = along.round();
    var step = p.speed * dt;
    final from = (along, aside);
    p.facing = across ? way * pi / 2 : (way > 0 ? 0 : pi);
    // Ahead of the middle of this square only if the next one is free.
    bool ahead(int lane) => free(spot(here + way, lane));
    final past = (along - here) * way;
    if (past >= -1e-9 && !ahead(lane)) {
      // Shut. Nearly beside an open way: slide over to it.
      final off = aside - lane;
      if (off.abs() < 0.25) return false;
      final next = lane + (off > 0 ? 1 : -1);
      if (!ahead(next) || !free(spot(here, next))) return false;
      aside += (off > 0 ? 1 : -1) * min(step, (next - aside).abs());
    } else {
      // Into the middle of the lane first, then on.
      final off = lane - aside;
      if (off != 0) {
        final slide = min(step, off.abs());
        aside += off.sign * slide;
        step -= slide;
      }
      along += way * step;
      final most = ahead(lane) ? double.infinity : 0.0;
      if ((along - here) * way > most) along = here.toDouble();
    }
    if (across) {
      p
        ..x = along
        ..z = aside;
    } else {
      p
        ..z = along
        ..x = aside;
    }
    return p.moving = (along, aside) != from;
  }

  void _explode(Bomb first) {
    final due = [first];
    while (due.isNotEmpty) {
      final b = due.removeLast();
      if (!bombs.remove(b)) continue;
      fire[b.at] = blastTime;
      final reach = <int>[];
      for (final (dx, dz) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
        var n = 0;
        while (n < b.reach) {
          final s = (x: b.at.x + dx * (n + 1), z: b.at.z + dz * (n + 1));
          final cell = level.at(s);
          if (cell == Cell.hard) break;
          n++;
          if (level.cores.remove(s)) {
            coresLeft--;
            // What is left of it stays in the way.
            level.cells[s.z * level.width + s.x] = Cell.hard;
            fire[s] = blastTime;
            events.add(CoreBroken(s, dx, dz));
            break;
          }
          if (cell == Cell.soft) {
            level.cells[s.z * level.width + s.x] = Cell.floor;
            fire[s] = blastTime;
            events.add(CrateBroken(s, dx, dz));
            if (s == level.exit) exitFound = true;
            if (level.hidden.remove(s) case final what?) lying[s] = what;
            break;
          }
          fire[s] = blastTime;
          // Another bomb goes off with it.
          if (bombAt(s) case final next?) due.add(next);
        }
        reach.add(n);
      }
      events.add(Blast(b.at, reach));
    }
  }

  bool _enemyFree(Spot s) => _open(s) && bombAt(s) == null;

  void _wander(Enemy e, double dt) {
    var step = e.speed * dt;
    e.moving = false;
    while (step > 0) {
      final dx = e.to.x - e.x, dz = e.to.z - e.z;
      final far = dx.abs() + dz.abs();
      if (far < 1e-9) {
        final next = _choose(e);
        if (next == null) return;
        e
          ..from = e.to
          ..to = next;
        continue;
      }
      // A bomb put down in its way: back where it came from.
      if (bombAt(e.to) != null && e.from != e.to && far > 0.5) {
        final back = e.from;
        e
          ..from = e.to
          ..to = back;
        if (bombAt(back) != null) return;
        continue;
      }
      final go = min(step, far);
      e
        ..moving = true
        ..facing = atan2(dx, dz)
        ..x += dx.sign * min(go, dx.abs())
        ..z += dz.sign * min(go, dz.abs());
      if (go >= far) {
        e
          ..x = e.to.x.toDouble()
          ..z = e.to.z.toDouble();
      }
      step -= go;
    }
  }

  Spot? _choose(Enemy e) {
    final here = e.to;
    final ways = Level.around(here).where(_enemyFree).toList();
    if (ways.isEmpty) return null;
    if (e.kind == 'hunter' && player.up) {
      if (_towards(here, player.spot) case final next?) return next;
    }
    // Mostly straight on; back only when there is nothing else.
    final on = (x: 2 * here.x - e.from.x, z: 2 * here.z - e.from.z);
    if (e.from != here && ways.contains(on) && _rng.nextDouble() < 0.7) {
      return on;
    }
    final fresh = ways.where((s) => s != e.from).toList();
    final from = fresh.isEmpty ? ways : fresh;
    return from[_rng.nextInt(from.length)];
  }

  /// The first step of the shortest way to [goal], if it is near.
  Spot? _towards(Spot from, Spot goal) {
    if (from == goal) return null;
    final steps = {goal: 0};
    final queue = [goal];
    for (var i = 0; i < queue.length; i++) {
      final d = steps[queue[i]]!;
      if (d >= hunterReach) break;
      for (final n in Level.around(queue[i])) {
        if (n == from) return queue[i];
        if (steps.containsKey(n) || !_enemyFree(n)) continue;
        steps[n] = d + 1;
        queue.add(n);
      }
    }
    return null;
  }
}
