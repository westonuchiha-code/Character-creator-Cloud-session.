/// The game out of its fights: where you are, what you do there and what
/// is said. Nothing drawn: the picture asks it. Pure Dart.
library;

import 'dart:math' as math;

import 'boxes.dart';
import 'clock.dart';
import 'place.dart';
import 'story.dart';
import 'things.dart';
import 'walker.dart';

/// Where you come out, by where you came from and where you go (else at a
/// place's first start).
const comesOut = {
  ('home_downstairs', 'home_bedroom'): 'start_1',
  ('town', 'home_downstairs'): 'start_1',
  ('home_downstairs', 'town'): 'home_door_out',
  ('lab_inside', 'town'): 'lab_door_out',
};

/// What the player asks for in one step: pushed to the right and to the
/// front of the picture; [use], [up], [down] and [back] only as they are
/// pressed, [run] while held.
class Wish {
  const Wish({
    this.x = 0,
    this.z = 0,
    this.run = false,
    this.use = false,
    this.back = false,
    this.up = false,
    this.down = false,
  });
  final double x, z;
  final bool run, use, back, up, down;
}

class World {
  World(this.places, {GameClock? clock, this.walks = 1.5, this.runs = 3.6})
    : clock = clock ?? GameClock() {
    _stand('home_bedroom', 'start_0');
  }

  /// The places there are, by name.
  final Map<String, Place> places;
  final GameClock clock;
  final double walks, runs;

  late Place place;
  late Walker you;
  Box? box;

  final story = Story();

  /// How long the phone has been ringing (null: it is not).
  double? ringing;

  /// On the telephone.
  bool calling = false;

  /// How black the picture is, 0 to 1.
  double black = 1;
  (String, String)? _going;

  /// A way out that did not let you through: nothing until you are off it.
  String? _spent;

  static const fadeTime = 0.3;

  void _stand(String id, String at) {
    place = places[id]!;
    final s = place.spot(at)!;
    you = Walker(
      place.solids,
      x: s.x,
      y: s.y,
      z: s.z,
      facing: s.facing,
      keepsOff: place.waters.isEmpty ? null : place.deep,
      step: place.outdoor
          ? 0.3
          : place.climbs
          ? 0.22
          : 0.06,
      walks: walks,
      runs: runs,
    );
    _spent = null;
    // The first time down, the phone rings.
    if (id == 'home_downstairs' && !story.momCalled) ringing = 0;
  }

  /// Puts you in place [id] at its spot [at], as it is.
  void goTo(String id, String at) => _stand(id, at);

  void say(List<String> pages, {void Function()? then}) =>
      box = Saying(pages, then: then);

  void advance(double dt, Wish w) {
    if (_going case final (String, String) to?) {
      you.speed = 0;
      black = math.min(1, black + dt / fadeTime);
      if (black == 1) {
        _going = null;
        _stand(to.$1, to.$2);
      }
      return;
    }
    black = math.max(0, black - dt / fadeTime);
    if (ringing case final r?) ringing = r + dt;
    if (box case final b?) {
      you.speed = 0;
      _answer(b, dt, w);
      return;
    }
    if (w.use) {
      final t = place.before(you.x, you.y, you.z, you.facing, _says);
      if (t != null) return _look(t);
    }
    you.advance(dt, w.x, w.z, run: w.run);
    _doors();
  }

  void _doors() {
    final d = place.spots
        .where((s) => s.to != null && s.holds(you.x, you.y, you.z))
        .firstOrNull;
    if (d == null) {
      _spent = null;
      return;
    }
    if (d.name == _spent) return;
    _spent = d.name;
    final stay = _stay(d);
    if (stay != null) return say(stay);
    final to = places.values.where((p) => p.called == d.to).firstOrNull;
    if (to == null) return;
    _going = (to.id, comesOut[(place.id, to.id)] ?? 'start_0');
  }

  /// What keeps you from going out by [d] (null: nothing).
  List<String>? _stay(Spot d) => switch (place.id) {
    'home_bedroom' when !story.clockSet => clockStopped,
    'home_downstairs' when ringing != null => phoneFirst,
    _ => null,
  };

  bool _says(Thing t) =>
      t.name == wallClock || (things[place.id]?.containsKey(t.name) ?? false);

  /// What is right before you to look at (null: nothing).
  Thing? get before => box == null && _going == null
      ? place.before(you.x, you.y, you.z, you.facing, _says)
      : null;

  void _look(Thing t) {
    if (t.name == wallClock) return _lookAtClock();
    if (t.name == phone && ringing != null) return _answerPhone(t);
    say(things[place.id]![t.name]!);
  }

  void _answerPhone(Thing t) {
    you.facing = math.atan2(t.x - you.x, t.z - you.z);
    ringing = null;
    calling = true;
    say(
      momsCall,
      then: () {
        calling = false;
        story.momCalled = true;
      },
    );
  }

  void _lookAtClock() {
    if (!story.clockSet) {
      say(const ['The clock has stopped.'], then: _setClock);
      return;
    }
    say(
      ["It's ${clock.said}."],
      then: () => box = Choosing('Set the clock?', const ['No', 'Yes'], (i) {
        if (i == 1) _setClock();
      }),
    );
  }

  void _setClock() {
    // (It starts from the time it is.)
    final now = clock.time;
    _ask(now.hour, now.minute);
  }

  void _ask(int hour, int minute) => box = SettingClock(hour, minute, (h, m) {
    box = Choosing(
      '${GameClock.say(h, m)}. Is that right?',
      const ['Yes', 'No'],
      (i) {
        if (i == 1) return _ask(h, m);
        clock.set(h, m);
        story.clockSet = true;
        say(['You set the clock to ${GameClock.say(h, m)}.', 'It ticks.']);
      },
    );
  });

  void _answer(Box b, double dt, Wish w) {
    switch (b) {
      case Saying():
        b.advance(dt);
        if ((w.use || w.back) && b.press()) _shut(b, b.then);
      case Choosing():
        if (w.up) b.move(-1);
        if (w.down) b.move(1);
        if (w.use) _shut(b, () => b.then(b.chosen));
      case SettingClock():
        if (w.up) b.move(1);
        if (w.down) b.move(-1);
        if (w.back) {
          b.minutes = false;
        } else if (w.use) {
          if (b.minutes) {
            _shut(b, () => b.then(b.hour, b.minute));
          } else {
            b.minutes = true;
          }
        }
    }
  }

  /// [b] is over: gone, unless what follows puts up another.
  void _shut(Box b, void Function()? then) {
    box = null;
    then?.call();
  }
}
