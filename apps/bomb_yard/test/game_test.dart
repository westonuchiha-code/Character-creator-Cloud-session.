import 'package:bomb_yard/src/sim/game.dart';
import 'package:bomb_yard/src/sim/level.dart';
import 'package:bomb_yard/src/sim/tuning.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/bot.dart';

/// An empty level with only its hard blocks, to put things in.
Game bare() {
  final l = Level.shuffled(levels.first, 1);
  for (var i = 0; i < l.cells.length; i++) {
    if (l.cells[i] == Cell.soft) l.cells[i] = Cell.floor;
  }
  l.hidden.clear();
  l.enemies.clear();
  return Game(l);
}

void set(Game g, Spot s, Cell c) =>
    g.level.cells[s.z * g.level.width + s.x] = c;

/// Runs on for [seconds]; everything that happened.
List<Event> run(
  Game g,
  double seconds, {
  double x = 0,
  double z = 0,
  bool bomb = false,
}) {
  final out = <Event>[];
  for (var t = 0.0; t < seconds; t += 1 / 60) {
    g.advance(1 / 60, x: x, z: z, bomb: bomb);
    bomb = false;
    out.addAll(g.events);
  }
  return out;
}

void main() {
  test('walls stop the player, open floor does not', () {
    final g = bare();
    run(g, 1, x: -1);
    expect(g.player.spot, Level.start);
    run(g, 10, x: 1);
    expect(g.player.x, closeTo(g.level.width - 1, 1e-6));
    run(g, 10, z: 1);
    expect(g.player.z, closeTo(g.level.depth - 1, 1e-6));
  });

  test('pushed at a block nearly beside a gap, the player slides into it', () {
    final g = bare();
    g.player.x = 1.7;
    run(g, 1, z: 1);
    expect(g.player.x, closeTo(2, 1e-6));
    expect(g.player.z, greaterThan(1));
    // Right before the middle of a block there is no sliding.
    final h = bare();
    h.player.x = 1;
    run(h, 1, z: 1);
    expect(h.player.spot, (x: 1, z: 0));
  });

  test('a blast goes four ways, stops at blocks and the first crate', () {
    final g = bare();
    set(g, (x: 3, z: 0), Cell.soft);
    set(g, (x: 4, z: 0), Cell.soft);
    g.player.blast = 5;
    g.player.x = 2;
    run(g, 0.02, bomb: true);
    g.player
      ..x = 6
      ..z = 4;
    final what = run(g, fuseTime);
    final b = what.whereType<Blast>().single;
    expect(b.reach, [1, 2, 5, 0]);
    expect(g.level.at((x: 3, z: 0)), Cell.floor);
    expect(g.level.at((x: 4, z: 0)), Cell.soft);
    expect(what.whereType<CrateBroken>().length, 1);
  });

  test('a bomb in a blast goes off with it', () {
    final g = bare();
    g.bombs.addAll([Bomb((x: 4, z: 0), 2), Bomb((x: 6, z: 0), 2)]);
    g.bombs.first.left = 0.1;
    g.player.z = 6;
    final what = run(g, 0.3).whereType<Blast>().toList();
    expect(what.length, 2);
    expect(g.bombs, isEmpty);
  });

  test('a bomb can be walked off but not back over', () {
    final g = bare();
    run(g, 0.02, bomb: true);
    run(g, 0.8, x: 1);
    expect(g.player.x, greaterThan(1));
    run(g, 0.8, x: -1);
    expect(g.player.x, closeTo(1, 1e-6));
  });

  test('one bomb at a time until there is a power-up', () {
    final g = bare();
    run(g, 0.02, bomb: true);
    run(g, 0.5, x: 1, bomb: true);
    run(g, 0.02, bomb: true);
    expect(g.bombs.length, 1);
    g.lying[g.player.spot] = PowerUp.bomb;
    run(g, 0.05);
    expect(g.player.bombs, 2);
    run(g, 0.02, bomb: true);
    expect(g.bombs.length, 2);
  });

  test('own blast costs a life, then back in the corner, safe a while', () {
    final g = bare();
    run(g, 0.02, bomb: true);
    final what = run(g, fuseTime + 0.1);
    expect(what.whereType<PlayerDown>().length, 1);
    expect(g.player.lives, startLives - 1);
    run(g, downTime);
    expect(g.player.up, isTrue);
    expect(g.player.spot, Level.start);
    expect(g.player.safe, greaterThan(0));
  });

  test('touching an enemy costs a life; with none left it is lost', () {
    final g = bare();
    g.player.lives = 1;
    g.enemies.add(Enemy('slow', (x: 0, z: 0)));
    expect(run(g, 0.05).whereType<PlayerDown>().length, 1);
    run(g, downTime + 0.1);
    expect(g.state, State.lost);
  });

  test('the exit opens when it is found and every enemy beaten', () {
    final g = bare();
    g.enemies.add(Enemy('slow', (x: 8, z: 8)));
    g.exitFound = true;
    run(g, 0.05);
    expect(g.exitOpen, isFalse);
    g.enemies.clear();
    expect(run(g, 0.05).whereType<ExitOpened>().length, 1);
    g.player
      ..x = g.level.exit.x.toDouble()
      ..z = g.level.exit.z.toDouble();
    run(g, 0.05);
    expect(g.state, State.won);
  });

  test('enemies keep to the open floor', () {
    for (final (i, rules) in levels.indexed) {
      final g = Game(Level.shuffled(rules, 40 + i));
      for (var k = 0; k < 60 * 60; k++) {
        g.advance(1 / 60);
        for (final e in g.enemies) {
          expect(g.level.at(e.spot), Cell.floor);
          expect(g.level.cores, isNot(contains(e.spot)));
        }
      }
    }
  });

  for (final (i, rules) in levels.indexed) {
    test('${rules.name} can be won: the test player tries 40 layouts', () {
      var won = 0;
      final times = <double>[];
      for (var seed = 0; seed < 40; seed++) {
        final g = Game(Level.shuffled(rules, seed));
        final bot = Bot(g);
        while (g.state == State.playing && g.time < 600) {
          final a = bot.play();
          g.advance(1 / 60, x: a.x, z: a.z, bomb: a.bomb);
        }
        if (g.state == State.won) {
          won++;
          times.add(g.time);
        }
      }
      times.sort();
      // ignore: avoid_print
      print(
        '${rules.name}: won $won of 40, '
        'middle time ${times.isEmpty ? '-' : times[times.length ~/ 2].round()} s',
      );
      expect(won, greaterThan(i == 0 ? 30 : 0));
    });
  }
}
