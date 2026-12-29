// What moves a sound: envelopes, LFOs and drift. All are worked out once
// a control step and drawn straight between steps.
import 'dart:math' as math;

/// A small fast random source, the same from the same seed.
class Dice {
  Dice(int seed) : place = (seed * 2654435761 + 12345) & 0xFFFFFFFF {
    if (place == 0) place = 1;
    for (var i = 0; i < 4; i++) {
      next();
    }
  }

  /// Where it is: set to another's, both throw the same from there on.
  int place;

  int next() {
    place ^= (place << 13) & 0xFFFFFFFF;
    place ^= place >> 17;
    place ^= (place << 5) & 0xFFFFFFFF;
    return place;
  }

  double unit() => next() / 4294967296;
  double both() => next() / 2147483648 - 1;
}

/// Attack, decay, sustain, release, curved as a charging capacitor is; with
/// a wait before it, a hold at the top and rounds.
class Envelope {
  double attack = 0.01, decay = 0.1, sustain = 1, release = 0.1;
  double delay = 0, hold = 0, rise = 0;
  bool loop = false;
  double value = 0;

  // 4 waits, 1 rises, 5 holds, 2 falls to the sustain level and stays, 3
  // is let go.
  int _stage = 0;
  double _been = 0;

  bool get done => _stage == 0;

  void start() {
    _stage = 4;
    _been = 0;
  }

  void stop() {
    if (_stage != 0) _stage = 3;
  }

  void cut() {
    value = 0;
    _stage = 0;
  }

  /// Goes on from where [e] is.
  void take(Envelope e) {
    value = e.value;
    _stage = e._stage;
    _been = e._been;
  }

  /// Time to fall by 60 dB is the time written on the knob.
  static double _fall(double t, double dt) => 1 - math.exp(-dt * 6.9 / t);

  /// The next step of the rise.
  double _up(double dt) {
    if (rise.abs() < 0.01) {
      return value + (1.25 - value) * (1 - math.exp(-dt * 1.61 / attack));
    }
    // How far along it is follows from where it is, so that it can be
    // turned and started again from anywhere.
    final k = rise * 6, whole = math.exp(k) - 1;
    final along = math.log(1 + value.clamp(0.0, 1.0) * whole) / k + dt / attack;
    return along >= 1 ? 1 : (math.exp(k * along) - 1) / whole;
  }

  double next(double dt) {
    if (_stage == 4) {
      if (_been < delay) {
        _been += dt;
        return value;
      }
      _stage = 1;
      _been = 0;
    }
    switch (_stage) {
      case 1:
        value = _up(dt);
        if (value >= 1) {
          value = 1;
          _stage = hold > 0 ? 5 : 2;
          _been = 0;
        }
      case 5:
        _been += dt;
        if (_been >= hold) _stage = 2;
      case 2:
        value += (sustain - value) * _fall(decay, dt);
        if (loop && value - sustain <= 0.001 * (1 - sustain)) _stage = 1;
      case 3:
        value -= value * _fall(release, dt);
        if (value < 2e-5) cut();
    }
    return value;
  }
}

class Lfo {
  Lfo(this._dice);

  final Dice _dice;
  double _phase = 0, _age = 0, _from = 0, _to = 0, _far = 0;

  void start({required bool restart}) {
    _age = 0;
    _phase = restart ? 0 : _dice.unit();
    _from = _dice.both();
    _to = _dice.both();
    _far = _dice.both();
  }

  /// Goes on from where [l] is.
  void take(Lfo l) {
    _phase = l._phase;
    _age = l._age;
    _from = l._from;
    _to = l._to;
    _far = l._far;
  }

  /// Comes in again as slowly as it is told to.
  void fadeAgain() => _age = 0;

  /// Where it is at this moment.
  double value(int shape, double fade) {
    final p = _phase;
    final v = switch (shape) {
      0 => math.sin(2 * math.pi * p),
      1 =>
        p < 0.25
            ? 4 * p
            : p < 0.75
            ? 2 - 4 * p
            : 4 * p - 4,
      2 => 2 * p - 1,
      3 => 1 - 2 * p,
      4 => p < 0.5 ? 1.0 : -1.0,
      5 => _from,
      _ => _from + (_to - _from) * p * p * (3 - 2 * p),
    };
    return fade <= 0 ? v : v * math.min(1, _age / fade);
  }

  double next(double dt, int shape, double rate, double fade) {
    final v = value(shape, 0);
    _phase += rate * dt;
    while (_phase >= 1) {
      _phase -= 1;
      _from = _to;
      _to = _far;
      _far = _dice.both();
    }
    _age += dt;
    return fade <= 0 ? v : v * math.min(1, _age / fade);
  }
}

/// A slow aimless wander, about -1 to 1.
class Drift {
  Drift(this._dice);

  final Dice _dice;
  double _at = 0, _pull = 0;

  void start() {
    _at = _dice.both() * 0.6;
    _pull = _at;
  }

  double get now => _at;

  /// Goes on from where [d] is.
  void take(Drift d) {
    _at = d._at;
    _pull = d._pull;
  }

  double next(double dt) {
    _pull += -_pull * dt * 0.7 + _dice.both() * math.sqrt(dt) * 1.1;
    _at += (_pull - _at) * math.min(1, dt * 5);
    return _at;
  }
}
