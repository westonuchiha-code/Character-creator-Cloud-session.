/// The cars of a world, moved together at the fixed step: the one
/// clock everything that drives runs on (the player's car now; traffic,
/// rivals and the police are more [CarBody]s in the same list later).
/// Deterministic: the same controls at the same steps give the same
/// drive.
library;

import 'car_body.dart';
import 'car_spec.dart';
import 'ground.dart';
import 'tuning.dart';

class DrivingSim {
  DrivingSim(this.ground, {this.tuning = const DrivingTuning()});

  final DriveGround ground;
  final DrivingTuning tuning;
  final List<CarBody> cars = [];

  /// Steps run since the start.
  int tick = 0;

  double _owed = 0;

  /// The simulation's time, seconds.
  double get time => tick * tuning.step;

  /// How far the time asked of [advance] is past the last step, as a
  /// share of a step (0..1): pass it to [CarBody.drawn] to draw the
  /// cars smoothly at any frame rate.
  double get alpha => _owed / tuning.step;

  /// A car of [spec] added to the world (place it with
  /// [CarBody.placeOn]); [tuning]: its own feel, when it is not the
  /// world's.
  CarBody addCar(CarSpec spec, {DrivingTuning? tuning}) {
    final car = CarBody(spec, tuning: tuning ?? this.tuning);
    cars.add(car);
    return car;
  }

  /// One fixed step for every car (each with the controls it holds).
  void step() {
    final dt = tuning.step;
    for (final c in cars) {
      c.step(dt, ground);
    }
    tick++;
  }

  /// Runs the steps [seconds] of real time are owed (a frame's worth);
  /// answers how many it ran.
  int advance(double seconds) {
    _owed += seconds;
    final dt = tuning.step;
    var ran = 0;
    while (_owed >= dt && ran < tuning.maxStepsPerAdvance) {
      step();
      _owed -= dt;
      ran++;
    }
    if (_owed >= dt) _owed = 0; // a stall: drop what cannot be caught up
    return ran;
  }
}
