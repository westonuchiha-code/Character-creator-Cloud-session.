/// Plays a level by itself, seeing only what a player sees: for the
/// tests and the films.
library;

import 'dart:math';

import 'package:bomb_yard/src/sim/game.dart';
import 'package:bomb_yard/src/sim/level.dart';
import 'package:bomb_yard/src/sim/tuning.dart';

typedef Push = ({double x, double z, bool bomb});

class Bot {
  Bot(this.game);
  final Game game;

  /// Squares a blast from [at] would reach.
  Set<Spot> _blastOf(Spot at, int reach) {
    final out = {at};
    for (final (dx, dz) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
      for (var n = 1; n <= reach; n++) {
        final s = (x: at.x + dx * n, z: at.z + dz * n);
        if (game.level.at(s) == Cell.hard) break;
        out.add(s);
        if (game.level.at(s) == Cell.soft || game.level.cores.contains(s)) {
          break;
        }
      }
    }
    return out;
  }

  Set<Spot> get _danger => {
    ...game.fire.keys,
    for (final b in game.bombs) ..._blastOf(b.at, b.reach),
  };

  /// Where an enemy is or may soon be.
  Set<Spot> get _enemies => {
    for (final e in game.enemies) ...[
      e.spot, e.to, ...Level.around(e.to), //
    ],
  };

  /// The way to the nearest square that [wanted] says yes to.
  List<Spot>? _way(
    bool Function(Spot) wanted, {
    Set<Spot> avoid = const {},
    int most = 999,
  }) {
    final from = game.player.spot;
    final came = <Spot, Spot?>{from: null};
    final queue = [(from, 0)];
    for (var i = 0; i < queue.length; i++) {
      final (s, d) = queue[i];
      if (wanted(s)) {
        final way = <Spot>[];
        for (Spot? k = s; k != null; k = came[k]) {
          way.insert(0, k);
        }
        return way;
      }
      if (d >= most) continue;
      for (final n in Level.around(s)) {
        if (came.containsKey(n) || !game.free(n) || avoid.contains(n)) continue;
        came[n] = s;
        queue.add((n, d + 1));
      }
    }
    return null;
  }

  Push _along(List<Spot> way) {
    final p = game.player;
    var to = way.length > 1 ? way[1] : way[0];
    // (To the middle of this square before turning.)
    final here = way[0];
    if (way.length > 1) {
      final aside = to.x == here.x
          ? (p.x - here.x).abs()
          : (p.z - here.z).abs();
      if (aside > 0.1) to = here;
    }
    final dx = to.x - p.x, dz = to.z - p.z;
    if (max(dx.abs(), dz.abs()) < 0.06) return (x: 0, z: 0, bomb: false);
    return dx.abs() > dz.abs()
        ? (x: dx.sign.toDouble(), z: 0, bomb: false)
        : (x: 0, z: dz.sign.toDouble(), bomb: false);
  }

  static const Push _still = (x: 0, z: 0, bomb: false);

  Push play() {
    final p = game.player, l = game.level, danger = _danger, bad = _enemies;
    if (!p.up) return _still;
    final here = p.spot;
    // Out of a blast's way first, and out of an enemy's.
    if (danger.contains(here) || bad.contains(here)) {
      final way =
          _way(
            (s) => !danger.contains(s) && !bad.contains(s),
            avoid: {...game.fire.keys, ...bad}..remove(here),
          ) ??
          _way((s) => !danger.contains(s), avoid: game.fire.keys.toSet());
      if (way != null) return _along(way);
      return _still;
    }
    final avoid = {...danger, ...bad};
    if (game.exitOpen) {
      if (_way((s) => s == l.exit, avoid: avoid) case final way?) {
        return _along(way);
      }
    }
    if (_way(game.lying.containsKey, avoid: avoid) case final way?) {
      return _along(way);
    }
    if (game.bombs.isNotEmpty) return _still;
    // A square to bomb from: it gets something, and leaves a way out.
    int worth(Spot s) {
      if (game.exitFound && s == l.exit) return 0;
      final hit = _blastOf(s, p.blast);
      var n = 0;
      for (final h in hit) {
        if (l.at(h) == Cell.soft) n += 1;
        if (l.cores.contains(h)) n += 5;
      }
      for (final e in game.enemies) {
        // (Near enough to walk into it.)
        final d = (e.x - s.x).abs() + (e.z - s.z).abs();
        if (d < 4) n += 3;
      }
      return n;
    }

    bool leaves(Spot s) {
      final hit = _blastOf(s, p.blast);
      final steps = {s: 0};
      final queue = [s];
      final far = (fuseTime * p.speed * 0.6).floor();
      for (var i = 0; i < queue.length; i++) {
        if (!hit.contains(queue[i])) return true;
        if (steps[queue[i]]! >= far) continue;
        for (final n in Level.around(queue[i])) {
          if (steps.containsKey(n) || !game.free(n) || bad.contains(n)) {
            continue;
          }
          steps[n] = steps[queue[i]]! + 1;
          queue.add(n);
        }
      }
      return false;
    }

    final way = _way((s) => worth(s) > 0 && leaves(s), avoid: avoid);
    if (way == null) return _still;
    final middle = (p.x - here.x).abs() < 0.12 && (p.z - here.z).abs() < 0.12;
    if (way.length == 1 && middle) return (x: 0, z: 0, bomb: true);
    return _along(way);
  }
}
