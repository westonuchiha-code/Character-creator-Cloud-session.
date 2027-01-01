/// The game a spell is learned by: a ring of buttons, a spark going round
/// it, each button pressed as the spark passes. Three rounds, each quicker
/// and with more buttons; a miss starts that round again, no other. Only
/// the rules: nothing drawn here.
library;

/// The four a button can ask for, as they lie on a controller.
enum RingButton { south, east, west, north }

class RingRound {
  const RingRound(this.buttons, this.lap);

  /// Spaced evenly, the first a step from the top, the last at the top.
  final List<RingButton> buttons;

  /// Seconds once round.
  final double lap;

  /// Where button [i] is, 0..1 round from the top.
  double at(int i) => (i + 1) / buttons.length;
}

enum RingStep { ready, going, missed, passed, learned }

/// What happened, for sounds and the look.
enum RingEvent { go, hit, miss, passed, learned }

class SpellRing {
  SpellRing(this.rounds);
  final List<RingRound> rounds;

  /// A press this near its button counts, seconds either way: the same
  /// kindness at any speed.
  static const window = 0.16;

  /// Before a round, after a miss, and after a round done.
  static const readyTime = 1.0, missTime = 0.9, passTime = 0.8;

  int round = 0;

  /// Buttons done in this round, and tries it has taken.
  int done = 0, tries = 1;
  RingStep step = RingStep.ready;
  double _in = 0;

  RingRound get now => rounds[round];

  /// The spark, 0..1 round from the top.
  double get spark => switch (step) {
    RingStep.ready => 0,
    RingStep.passed || RingStep.learned => 1,
    _ => (_going / now.lap).clamp(0.0, 1.0),
  };
  double _going = 0;

  /// The one to press next, or null.
  RingButton? get next => step == RingStep.going && done < now.buttons.length
      ? now.buttons[done]
      : null;

  /// [dt] on, with what was pressed since.
  List<RingEvent> advance(double dt, [Set<RingButton> pressed = const {}]) {
    final out = <RingEvent>[];
    switch (step) {
      case RingStep.ready:
        _in += dt;
        if (_in >= readyTime) {
          _to(RingStep.going);
          _going = 0;
          out.add(RingEvent.go);
        }
      case RingStep.going:
        _going += dt;
        final r = now;
        for (final b in pressed) {
          final off = _going - r.at(done) * r.lap;
          // (The wrong one, or far too soon.)
          if (b != r.buttons[done] || off < -window) {
            _miss(out);
            return out;
          }
          done++;
          out.add(RingEvent.hit);
          if (done == r.buttons.length) {
            final last = round == rounds.length - 1;
            _to(last ? RingStep.learned : RingStep.passed);
            out.add(last ? RingEvent.learned : RingEvent.passed);
            return out;
          }
        }
        if (_going > r.at(done) * r.lap + window) _miss(out);
      case RingStep.missed:
        _in += dt;
        if (_in >= missTime) {
          done = 0;
          tries++;
          _to(RingStep.ready);
        }
      case RingStep.passed:
        _in += dt;
        if (_in >= passTime) {
          round++;
          done = 0;
          tries = 1;
          _to(RingStep.ready);
        }
      case RingStep.learned:
        break;
    }
    return out;
  }

  void _miss(List<RingEvent> out) {
    _to(RingStep.missed);
    out.add(RingEvent.miss);
  }

  void _to(RingStep s) {
    step = s;
    _in = 0;
  }
}

/// The spider's spell: 4, 6 and 8 buttons, from a slow walk to a run.
const spiderRounds = [
  RingRound([
    RingButton.south, RingButton.south, RingButton.east, RingButton.south, //
  ], 4.8),
  RingRound([
    RingButton.south, RingButton.west, RingButton.south, RingButton.east, //
    RingButton.east, RingButton.north,
  ], 5.4),
  RingRound([
    RingButton.west, RingButton.south, RingButton.east, RingButton.south, //
    RingButton.north, RingButton.north, RingButton.east, RingButton.south,
  ], 5.6),
];
