// What moves a sound: envelopes, LFOs and drift. All are worked out once
// a control step and drawn straight between steps.
import 'dart:math' as math;

/// A small fast random source, the same from the same seed.
class Dice {
  Dice(int seed) : _s = (seed * 2654435761 + 12345) & 0xFFFFFFFF {
    if (_s == 0) _s = 1;
    for (var i = 0; i < 4; i++) {
      next();
    }
  }

  int _s;

  int next() {
    _s ^= (_s << 13) & 0xFFFFFFFF;
    _s ^= _s >> 17;
    _s ^= (_s << 5) & 0xFFFFFFFF;
    return _s;
  }

  double unit() => next() / 4294967296;
  double both() => next() / 2147483648 - 1;
}

/// Attack, decay, sustain, release, curved as a charging capacitor is.
class Envelope {
  double attack = 0.01, decay = 0.1, sustain = 1, release = 0.1;
  double value = 0;
  int _stage = 0;

  bool get done => _stage == 0;

  void start() => _stage = 1;
  void stop() {
    if (_stage != 0) _stage = 3;
  }

  void cut() {
    value = 0;
    _stage = 0;
  }

  /// Time to fall by 60 dB is the time written on the knob.
  static double _fall(double t, double dt) => 1 - math.exp(-dt * 6.9 / t);

  double next(double dt) {
    switch (_stage) {
      case 1:
        value += (1.25 - value) * (1 - math.exp(-dt * 1.61 / attack));
        if (value >= 1) {
          value = 1;
          _stage = 2;
        }
      case 2:
        value += (sustain - value) * _fall(decay, dt);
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

  double next(double dt) {
    _pull += -_pull * dt * 0.7 + _dice.both() * math.sqrt(dt) * 1.1;
    _at += (_pull - _at) * math.min(1, dt * 5);
    return _at;
  }
}
