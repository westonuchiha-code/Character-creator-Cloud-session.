/// The game out of its fights: where you are, what you do there and what
/// is said. Nothing drawn: the picture asks it. Pure Dart.
library;

import 'dart:math' as math;

import 'boxes.dart';
import 'clock.dart';
import 'place.dart';
import 'things.dart';
import 'walker.dart';

/// Which door leads where: (place, door) to (place, the door you come out
/// of).
const ways = {
  ('bedroom', 'stairs'): ('downstairs', 'stairs'),
  ('downstairs', 'stairs'): ('bedroom', 'stairs'),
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
    _stand('bedroom', null);
    // You have just got up: beside the bed.
    final bed = place.thing('inBed');
    if (bed != null) _put(bed.x1 + 0.45, bed.z, math.pi / 2);
  }

  /// The places there are, by name.
  final Map<String, Place> places;
  final GameClock clock;
  final double walks, runs;

  late Place place;
  late Walker you;
  Box? box;

  /// The clock on the wall is going.
  bool clockSet = false;

  /// How black the picture is, 0 to 1.
  double black = 1;
  (String, String)? _going;

  /// A doorway stood in as you arrive, or that did not let you through:
  /// nothing until you are out of it.
  String? _spent;

  static const fadeTime = 0.3;

  void _stand(String id, String? door) {
    place = places[id]!;
    final d = place.doors.where((d) => d.id == door).firstOrNull;
    you = Walker(
      place.solids,
      x: d == null ? 0 : d.x + d.inX * 0.55,
      z: d == null ? 0 : d.z + d.inZ * 0.55,
      facing: d == null ? 0 : math.atan2(d.inX, d.inZ),
      step: place.extras['outdoor'] == true ? 0.3 : 0.06,
      walks: walks,
      runs: runs,
    );
    _spent = d?.id;
  }

  void _put(double x, double z, double facing) => you
    ..x = x
    ..z = z
    ..facing = facing;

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
    if (box case final b?) {
      you.speed = 0;
      _answer(b, dt, w);
      return;
    }
    if (w.use) {
      final t = place.before(you.x, you.z, you.facing, _says);
      if (t != null) return _look(t);
    }
    you.advance(dt, w.x, w.z, run: w.run);
    _doors();
  }

  void _doors() {
    final d = place.doors.where((d) => d.holds(you.x, you.z)).firstOrNull;
    if (d == null) {
      _spent = null;
      return;
    }
    if (d.id == _spent) return;
    _spent = d.id;
    final to = ways[(place.id, d.id)];
    if (to == null) return;
    if (!clockSet && place.id == 'bedroom') {
      say(const ["The clock on the wall has stopped. Better set it first."]);
      return;
    }
    if (places.containsKey(to.$1)) _going = to;
  }

  bool _says(Thing t) =>
      t.type == wallClock || (things[place.id]?.containsKey(t.type) ?? false);

  /// What is right before you to look at (null: nothing).
  Thing? get before => box == null && _going == null
      ? place.before(you.x, you.z, you.facing, _says)
      : null;

  void _look(Thing t) {
    if (t.type == wallClock) return _lookAtClock();
    say(things[place.id]![t.type]!);
  }

  void _lookAtClock() {
    if (!clockSet) {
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
        clockSet = true;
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
