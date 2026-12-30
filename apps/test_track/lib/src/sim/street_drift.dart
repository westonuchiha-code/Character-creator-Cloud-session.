/// The street drift: thrown in, then held by the driver (the owner: "Make
/// the drift feel more like Need for Speed Carbon").
///
///  * The handbrake with the stick over, or lifting off or braking in a
///    hard turn, throws the tail out. The button can then be let go: the
///    slide goes on. Held, it keeps prying the tail out and drags the
///    speed down.
///  * From there the angle is the driver's: the stick into the turn opens
///    it, against it closes it, the gas holds the tail out, no gas lets it
///    come back. It has weight: it goes on a little past where it is
///    stopped. The deeper it is the tighter the car turns and the more
///    speed it costs.
///  * Too deep, it runs away by itself: steered against in time it is
///    caught, else the car spins.
///  * Steered across on the gas it swings straight into a drift the other
///    way.
///  * Nothing is given at its end: the speed carried through is the prize.
///
/// The numbers are the `street...` ones in `tuning.dart`.
library;

import 'dart:math' as math;

import 'drift.dart';

class StreetDrift extends Drift {
  StreetDrift(super.car, super.tuning);

  /// The angle now asked for on the drift's side, radians, and how fast it
  /// is changing (rad/s).
  double _angle = 0, _rate = 0;
  double _stick = 0, _slow = 0, _hard = 0, _loose = 0, _held = 0;
  bool _armed = true, _spent = false, _linked = false;
  double _drag = 0, _out = 0;

  @override
  double get built => 0;

  @override
  double get push => 0;

  /// How deep it is.
  @override
  double get strength => sliding ? (_out / tuning.streetEdge).clamp(0, 1) : 0;

  /// The angle at which it turns at [pull] g on ground of [grip], for
  /// whoever drives it by the numbers.
  double angleFor(double pull, {double grip = 1}) {
    final t = tuning;
    final s = (pull / (car.line * grip) - t.streetLine) / t.streetLineDeep;
    return math.asin(s.clamp(0.0, math.sin(t.streetEdge)));
  }

  /// How hard it turns at [angle] on its side with the stick [into] it, g.
  double lineAt(
    double angle,
    double into, {
    double brake = 0,
    double grip = 1,
  }) {
    final t = tuning;
    return math.min(
          t.streetLineMost,
          t.streetLine +
              t.streetLineDeep * math.sin(angle.clamp(0.0, math.pi / 2)) +
              t.streetLineStick * into +
              t.lineBrake * brake,
        ) *
        car.line *
        grip;
  }

  @override
  double get drag => _drag;

  @override
  void reset() {
    super.reset();
    _angle = _rate = _stick = _slow = _hard = _loose = _held = _drag = 0;
    _armed = true;
    _spent = false;
  }

  @override
  void knocked(double speed) {
    if (speed < tuning.driftKnock || mode == DriftMode.none) return;
    _spent = true;
    _become(DriftMode.recover);
  }

  void _become(DriftMode m) {
    mode = m;
    time = 0;
  }

  void _start(DriftMode m, int to, double angle, double rate) {
    side = to;
    _angle = math.max(0, angle * to);
    _rate = rate * car.quick;
    _linked = false;
    _become(m);
  }

  @override
  bool step(
    double dt, {
    required bool button,
    required double stick,
    required double throttle,
    required double brake,
    required double angle,
    required double speed,
    required double pull,
    required double grip,
    required bool grounded,
    required double airTime,
  }) {
    final t = tuning;
    time += dt;
    _held = button ? _held + dt : 0;
    if (!button) _spent = false;
    _slow += (stick - _slow) * math.min(1.0, dt / t.flickTime);
    _stick += (stick - _stick) * math.min(1.0, dt * t.streetAnswer);

    var started = false;
    final fast = speed > t.driftMinSpeed;
    final loose = mode == DriftMode.none || mode == DriftMode.recover;
    if (loose && button && !_spent && grounded && fast) {
      if (stick.abs() > t.driftStick) {
        final to = stick.sign.toInt();
        // (Thrown in, or the weight off the tail: it goes sooner.)
        final thrown = math.max(0.0, (stick - _slow) * to) * t.flickReach;
        final lift = throttle < 0.15 || brake > 0.2 ? t.flickLift : 0.0;
        final kick = math.min(1.0, thrown + lift);
        _start(
          DriftMode.button,
          to,
          angle,
          t.streetThrow * (1 - 0.5 * car.flick * (1 - kick)),
        );
        _stick = stick;
        started = true;
      }
    }
    final turned = _out = angle * side;
    switch (mode) {
      case DriftMode.none:
        final hard =
            grounded &&
            !button &&
            speed > t.liftOffSpeed &&
            stick.abs() > t.liftOffStick &&
            pull > t.liftOffPull * grip * car.line;
        _hard = hard ? _hard + dt : 0;
        if (throttle > 0.3 && brake < 0.1) _armed = true;
        final off = _armed && (throttle < 0.12 || brake > 0.25);
        _loose = _hard > t.liftOffTurn && off ? _loose + dt : 0;
        if (_loose > t.liftOffDelay) {
          _start(
            DriftMode.slide,
            stick.sign.toInt(),
            angle,
            t.streetLift * car.steps,
          );
          _hard = _loose = 0;
          _armed = false;
          _stick = stick;
          started = true;
        } else if (grounded && fast && angle.abs() > t.slideCaught) {
          _become(DriftMode.recover);
        }
      case DriftMode.button || DriftMode.slide:
        _hold(
          dt,
          turned: turned,
          button: button,
          throttle: throttle,
          brake: brake,
        );
        // (Let go or pulled again, it is the same slide.)
        final now = button ? DriftMode.button : DriftMode.slide;
        if (mode != now) mode = now;
        if (airTime > t.driftAirTime) {
          _become(DriftMode.recover);
        } else if (speed < t.driftEndSpeed && turned < t.streetSpin) {
          _become(DriftMode.recover);
        } else if (turned > t.streetSpin) {
          _become(DriftMode.spin);
        } else if (_angle <= 0) {
          if (_stick * side < -t.streetLinkStick &&
              throttle > 0.2 &&
              -_rate > t.streetLinkRate) {
            // Across, into the other side: with the swing it has.
            side = -side;
            _angle = -_angle;
            _rate = -_rate;
            time = 0;
            _linked = true;
            started = true;
          } else {
            _become(DriftMode.recover);
          }
        } else if (_linked &&
            (time < 0.5 || turned < 0.05) &&
            _stick * side < t.driftStick) {
          // (Let go on the way across: it was only straightened.)
          _become(DriftMode.recover);
        } else if (time > 0.7 &&
            turned < t.streetEnd &&
            _stick.abs() < t.driftStick) {
          _become(DriftMode.recover);
        }
      case DriftMode.recover:
        if (angle.abs() < 0.03 || time > 1.2) _become(DriftMode.none);
      case DriftMode.spin:
        if (speed.abs() < 3 && time > 0.4 || time > 1.6) {
          _become(DriftMode.none);
        }
    }

    if (sliding) {
      final into = (_stick * side).clamp(-1.0, 1.0);
      wantAngle = side * _angle;
      // How tight it turns: by how deep it is or is thrown, the stick
      // a little.
      line = lineAt(
        math.max(_angle, angle * side),
        into,
        brake: brake,
        grip: grip,
      );
    } else {
      wantAngle = 0;
      _angle = _rate = 0;
    }
    _drag = sliding && button ? t.streetHandbrake : 0;
    final rate =
        (sliding ? t.driftBreakAway : t.driftGripBack) * math.sqrt(car.quick);
    blend += ((sliding ? 1.0 : 0.0) - blend).clamp(-dt * rate, dt * rate);
    rearLocked = button && !_spent && (sliding || _held > t.handbrakeDelay);
    return started;
  }

  /// The slide's own balance, a step on.
  void _hold(
    double dt, {
    required double turned,
    required bool button,
    required double throttle,
    required double brake,
  }) {
    final t = tuning;
    final into = (_stick * side).clamp(-1.0, 1.0);
    // Where the tail stays with the stick let go: by the gas, and by which
    // wheels it drives.
    final (half, full) = car.frontDriven
        ? t.streetGasFront
        : car.allDriven
        ? t.streetGasAll
        : t.streetGasRear;
    var rest = throttle < 0.5
        ? half * throttle * 2
        : half + (full - half) * (throttle - 0.5) * 2;
    rest += t.driftBrakeAngle * brake;
    if (button) rest = math.max(rest, t.streetPull);
    rest *= car.angle;
    final steer =
        into *
        t.streetSteer *
        // (Catching it is never weaker for having lifted off.)
        (into < 0
            ? 1
            // (Nor for the car being heavy: that only opens slower.)
            : (0.4 + 0.6 * throttle) * math.min(1, math.sqrt(car.quick)));
    // (Steered against, the gas does not hold it out any more.)
    var draw = (rest - _angle) * t.streetSettle;
    if (into < 0 && draw > 0) draw *= 1 + into;
    var want = steer + draw;
    final past = _angle - t.streetEdge;
    if (past > 0) want += past * t.streetRunaway;
    _rate += (want - _rate) * math.min(1.0, dt * t.streetWeight * car.quick);
    // (A heavy car needs a longer pull to come round at all.)
    final ahead = math.min(t.streetAheadMost, t.streetAhead / car.quick);
    _angle = (_angle + _rate * dt).clamp(
      turned - ahead,
      math.max(0, turned) + ahead,
    );
  }
}
