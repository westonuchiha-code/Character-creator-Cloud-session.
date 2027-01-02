/// A stand-in for the player: does a list of things one after the other,
/// with the same presses a person has.
library;

import 'dart:math' as math;

import 'package:creature_collector/src/game/battle_play.dart';
import 'package:creature_collector/src/game/input.dart';
import 'package:creature_collector/src/game/session.dart';
import 'package:creature_collector/src/world/boxes.dart';
import 'package:creature_collector/src/world/place.dart';
import 'package:creature_collector/src/world/world.dart';

sealed class Do {}

/// Walks to a spot in the place.
class Go extends Do {
  Go(this.x, this.z, {this.run = false});
  final double x, z;
  final bool run;
}

/// Turns to a thing and looks at it.
class LookAt extends Do {
  LookAt(this.name);
  final String name;
}

/// Waits, reads what is said to its end, picks a choice, sets the clock.
class Rest extends Do {
  Rest(this.seconds);
  final double seconds;
}

class Read extends Do {}

class Pick extends Do {
  Pick(this.word);
  final String word;

  /// The question it answers (the next one is not its own).
  Box? of;
}

/// Puts a name together.
class Spell extends Do {
  Spell(this.name);
  final String name;
}

/// Says how many.
class HowMany extends Do {
  HowMany(this.n);
  final int n;
}

/// Opens your own menu.
class OpenMenu extends Do {}

/// Something done to the world from outside.
class Then extends Do {
  Then(this.that);
  final void Function(World) that;
}

/// Goes up to someone and talks to them.
class TalkTo extends Do {
  TalkTo(this.id);
  final String id;
}

class SetTo extends Do {
  SetTo(this.hour, this.minute);
  final int hour, minute;
}

class Player {
  Player(this.world, this.todo);
  final World world;
  final List<Do> todo;
  double _in = 0, _pause = 0;
  Place? _from;
  bool _pressed = false;

  /// How long one thing may take before something is wrong.
  static const patience = 25.0;

  bool get done => todo.isEmpty;

  void _next() {
    todo.removeAt(0);
    _in = 0;
    _pause = 0;
  }

  /// One press of the button, let go again the next time.
  Asked _press() {
    _pressed = !_pressed;
    return Asked(use: _pressed);
  }

  Asked play(double dt) {
    if (done) return const Asked();
    _in += dt;
    final now = todo.first, w = world, you = w.you;
    if (w.acting && now is! Read) _in = math.min(_in, 1);
    if (_in > patience && now is! Rest) {
      throw StateError(
        'stuck at ${now.runtimeType}${now is LookAt ? " ${now.name}" : ""}, ${you.x.toStringAsFixed(2)} ${you.z.toStringAsFixed(2)}, in ${w.place.id}',
      );
    }
    if (_pressed) {
      _pressed = false;
      return const Asked();
    }
    switch (now) {
      case HowMany():
        final b = w.box;
        if (b is! Counting) {
          _next();
          break;
        }
        if ((_pause += dt) < 0.4) break;
        _pause = 0;
        if (b.n == now.n) return _press();
        _pressed = true;
        return Asked(z: b.n < now.n ? -1 : 1);
      case OpenMenu():
        if (w.box != null) {
          _next();
          break;
        }
        _pressed = true;
        return const Asked(menu: true);
      case Then():
        now.that(w);
        _next();
      case Rest():
        if (_in >= now.seconds) _next();
      case Go():
        if (w.acting && w.box == null) break;
        // (Something said, or a door gone through, ends the walk.)
        if (_in == dt) _from = w.place;
        if (w.box != null || !identical(_from, w.place)) {
          _next();
          break;
        }
        final dx = now.x - you.x, dz = now.z - you.z;
        final d = math.sqrt(dx * dx + dz * dz);
        if (d < 0.08) {
          _next();
          break;
        }
        final k = math.min(1, math.max(0.5, d * 3)) / d;
        return Asked(x: dx * k, z: dz * k, back: now.run);
      case LookAt():
        if (w.box != null) {
          _next();
          break;
        }
        final Thing t = w.place.thing(now.name)!;
        if (w.before?.name == now.name) {
          _pause += dt;
          return _pause > 0.25 ? _press() : const Asked();
        }
        final dx = t.x - you.x, dz = t.z - you.z;
        final d = math.sqrt(dx * dx + dz * dz);
        return Asked(x: dx / d * 0.5, z: dz / d * 0.5);
      case Read():
        final b = w.box;
        if (b == null && w.acting) break;
        if (b is! Saying) {
          _next();
          break;
        }
        if (!b.whole) {
          _pause = 0;
        } else if ((_pause += dt) > 1.1) {
          _pause = _in = 0;
          return _press();
        }
      case Pick():
        final b = w.box;
        now.of ??= b;
        if (b is! Choosing || !identical(b, now.of)) {
          _next();
          break;
        }
        if ((_pause += dt) < 0.7) break;
        final to = b.choices.indexOf(now.word);
        if (to < 0) throw StateError('no ${now.word} in ${b.choices}');
        if (to == b.chosen) return _press();
        _pause = 0.3;
        _pressed = true;
        return Asked(z: to > b.chosen ? 1 : -1);
      case TalkTo():
        if (w.box != null || w.acting) {
          _next();
          break;
        }
        final p = w.people.firstWhere((p) => p.id == now.id);
        final dx = p.x - you.x, dz = p.z - you.z;
        final d = math.sqrt(dx * dx + dz * dz);
        // (No answer: you look the other way, so a step toward them.)
        if (d < p.reach * 0.85 && (_in < 1.5 || _in % 1 > 0.2)) return _press();
        return Asked(x: dx / d * 0.6, z: dz / d * 0.6);
      case Spell():
        final b = w.box;
        if (b is! Spelling) {
          _next();
          break;
        }
        if ((_pause += dt) < 0.15) break;
        _pause = 0;
        _pressed = true;
        return spell(b, now.name);
      case SetTo():
        final b = w.box;
        if (b is! SettingClock) {
          _next();
          break;
        }
        if ((_pause += dt) < 0.12) break;
        _pause = 0;
        final size = b.minutes ? 60 : 24;
        final want = b.minutes ? now.minute : now.hour;
        final by = (want - (b.minutes ? b.minute : b.hour)) % size;
        if (by == 0) return _press();
        _pressed = true;
        return Asked(z: by <= size / 2 ? -1 : 1);
    }
    return const Asked();
  }
}

/// Plays a fight: the moves in [picks] in turn, over and over, with the
/// hand taken to each.
class Fighter {
  Fighter(this.picks, {this.says = const [], this.names = 'Soot'});
  final List<int> picks;
  int _at = 0;

  /// What it answers when one of these is offered (else the first), and
  /// the name it gives.
  final List<String> says;
  final String names;
  Box? _of;
  double _read = 0;
  double _pause = 0;
  bool _pressed = false;

  Asked play(BattlePlay b, double dt) {
    if (b.box case final box? when !_pressed) {
      if (!identical(box, _of)) _read = 0;
      _of = box;
      if ((_read += dt) < (box is Spelling ? 0.15 : 1.2)) return const Asked();
      _pressed = true;
      switch (box) {
        case Spelling():
          _read = 0;
          return spell(box, names);
        case Choosing():
          final to = math.max(0, box.choices.indexWhere(says.contains));
          if (to == box.chosen) return const Asked(use: true);
          _read = 0.8;
          return Asked(z: to > box.chosen ? 1 : -1);
        default:
          return const Asked(use: true);
      }
    }
    if (_pressed || !b.choosing) {
      _pressed = false;
      return const Asked();
    }
    if ((_pause += dt) < 0.6) return const Asked();
    _pressed = true;
    final to = picks[_at % picks.length];
    if (to == b.chosen) {
      _at++;
      _pause = 0;
      return const Asked(use: true);
    }
    _pause = 0.35;
    if (b.lists) {
      return Asked(z: to > b.chosen ? 1 : -1);
    }
    return to % 2 != b.chosen % 2
        ? Asked(x: to % 2 == 1 ? 1 : -1)
        : Asked(z: to > b.chosen ? 1 : -1);
  }
}

/// The stand-in goes by the world: how a person holds the stick for that,
/// as the camera stands now.
Asked asPushed(Asked a, Session s) {
  if (s.battle != null || s.asked != null) return a;
  final c = math.cos(s.heading), n = math.sin(s.heading);
  return Asked(
    x: a.x * c - a.z * n,
    z: a.x * n + a.z * c,
    use: a.use,
    back: a.back,
    menu: a.menu,
  );
}

/// The next press towards [name] on the letters' sheet.
Asked spell(Spelling b, String name) {
  var to = Spelling.finish;
  if (b.name != name) {
    to = [
      for (var i = 0; i < Spelling.shift; i++)
        if (b.letter(i).toUpperCase() == name[b.name.length].toUpperCase()) i,
    ].first;
    if (b.letter(to) != name[b.name.length]) to = Spelling.shift;
  }
  if (b.chosen == to) return const Asked(use: true);
  final row = to >= Spelling.shift ? 3 : to ~/ Spelling.across;
  final at = b.chosen >= Spelling.shift ? 3 : b.chosen ~/ Spelling.across;
  if (row != at) return Asked(z: row > at ? 1 : -1);
  return Asked(x: to > b.chosen ? 1 : -1);
}
