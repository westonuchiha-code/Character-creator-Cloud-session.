/// The drift: what mode of sliding a car is in, the angle and the line
/// its driver asks of it, how the drift builds and what it gives back.
/// `car_body.dart` asks this each step and turns the answers into tyre
/// forces and a turning push; the numbers are in `tuning.dart`.
///
/// How it drives, in short:
///  * the drift button with the stick over starts a drift to that side,
///    and it keeps to that side until the button is let go. The stick
///    into the turn: a deeper angle and a tighter line; away from it: a
///    shallower angle and a wider line; let go: the middle one.
///  * without the button, lifting off the gas or braking in a hard turn
///    at speed makes the tail step out. Some gas holds it there; none
///    lets it come back by itself; too much spins a rear-driven car
///    round and pulls a front-driven one straight.
///  * letting the button go straightens the car and pushes it out of
///    the corner, the harder the longer and deeper the drift was.
library;

import 'dart:math' as math;

import 'car_spec.dart';
import 'tuning.dart';

enum DriftMode {
  /// Gripping.
  none,

  /// Held on the drift button.
  button,

  /// The tail stepped out on its own (lift-off, the brake).
  slide,

  /// Coming straight again.
  recover,

  /// Lost: going round.
  spin,
}

/// How one car drifts: worked out from its exported numbers and the
/// tuning's rules, then its body's own touch ([DrivingTuning.driftTouch]).
class DriftCharacter {
  DriftCharacter(CarSpec spec, DrivingTuning t, double grip) {
    final touch = t.driftTouch(spec.body);
    final light = t.driftReferenceMass / spec.massKg;
    final low = t.driftReferenceHeight / spec.centreOfMass.y;
    quick =
        math.pow(light, t.driftWeightLag) *
        math.pow(low, t.driftHeightLag) *
        touch.quick;
    settle = math.pow(quick, t.driftHeavySettle).toDouble();
    final tailHeavy = 0.5 - spec.frontShare;
    final driven = spec.drivenWheels;
    frontDriven = driven == 'front';
    allDriven = driven == 'all';
    angle =
        (1 + t.driftTailHeavy * tailHeavy) *
        (frontDriven
            ? t.driftFrontDriven
            : allDriven
            ? t.driftAllDriven
            : 1) *
        touch.angle;
    line = grip * touch.line;
    flick = touch.flick;
    steps = (1 + t.liftOffTailHeavy * tailHeavy) * touch.liftOff;
  }

  /// How quickly it swings, against the middle of the field's 1.
  late final double quick;

  /// How quickly its turning settles, the same way.
  late final double settle;

  /// How far its tail hangs out, and how tight its line is, against 1.
  late final double angle, line;

  /// How much it needs throwing into a drift: 0 swings on the button
  /// alone, 1 hardly without a flick of the stick or a lift of the gas.
  late final double flick;

  /// How readily and how far the tail steps out without the button.
  late final double steps;
  late final bool frontDriven, allDriven;
}

class Drift {
  Drift(this.car, this.tuning);

  final DriftCharacter car;
  final DrivingTuning tuning;

  DriftMode mode = DriftMode.none;

  /// The side it turns to: 1 right, -1 left.
  int side = 0;

  /// How long this mode has gone on, seconds.
  double time = 0;

  /// 0: the tyres grip as ever, 1: they slide as the drift asks.
  double blend = 0;

  /// The angle asked for now (radians, as the car's slide angle: above 0
  /// nose to the right) and the pull across the car's path, in g.
  double wantAngle = 0, line = 0;

  /// How much the drift has built (0..1): the strength of the push it
  /// would give if let go now.
  double get built {
    final t = tuning;
    return ((_charge - t.pushAfter) / (t.pushFull - t.pushAfter)).clamp(0, 1);
  }

  /// The push out of the corner now: its strength (0..1, the drift's
  /// [built]) and how much of it is left (1 at first .. 0).
  double pushLevel = 0, pushLeft = 0;

  /// The push now, m/s² along the car.
  double get push {
    if (pushLeft <= 0) return 0;
    // (Full at once, easing off at its end.)
    final ease = math.min(1.0, pushLeft * 2.5);
    return tuning.pushStrength * pushLevel * ease;
  }

  /// How thick it smokes (0..1): with what it has built.
  double get strength => built;

  /// Whether it ends in a push (and shows how much of one it holds).
  bool get pushes => tuning.driftStyle == DriftStyle.kart;

  /// What holds the car back on top of the sliding, m/s² (the handbrake).
  double get drag => 0;

  /// The rear wheels lock now (the pull that throws the tail out, or
  /// the button held going straight on, or slow).
  bool rearLocked = false;

  bool get sliding => mode == DriftMode.button || mode == DriftMode.slide;

  double _charge = 0;
  double _held = 0;
  bool _spent = false;
  double _stick = 0, _slowStick = 0;
  double _entry = 1;
  double _hard = 0, _loose = 0;
  bool _armed = true;

  /// The drift began with the stick resting on that side, not thrown to
  /// it: it may still be on its way over to the other.
  bool _crossing = false;
  double _over = 0, _rest = 1;

  void reset() {
    _become(DriftMode.none);
    side = 0;
    blend = 0;
    wantAngle = line = 0;
    _charge = 0;
    pushLevel = pushLeft = 0;
    rearLocked = false;
    _held = 0;
    _spent = false;
    _stick = _slowStick = 0;
    _hard = _loose = 0;
    _armed = true;
  }

  void _become(DriftMode m) {
    mode = m;
    time = 0;
  }

  /// The car ran into a wall at [speed] m/s: a real knock ends a drift
  /// with nothing for it.
  void knocked(double speed) {
    if (speed < tuning.driftKnock) return;
    pushLeft = 0;
    if (mode == DriftMode.none) return;
    _drop();
  }

  void _drop() {
    _charge = 0;
    _spent = true;
    _become(DriftMode.recover);
  }

  void _start(DriftMode m, int to, {required double kick}) {
    side = to;
    _become(m);
    _charge = 0;
    _over = 0;
    _rest = 1;
    _entry = 1 - car.flick * (1 - kick);
    pushLeft = 0;
  }

  /// How much of a flick the car is getting now (0..1).
  double _kick(double stick, double throttle, double brake) {
    final t = tuning;
    final thrown = math.max(0.0, (stick - _slowStick) * side) * t.flickReach;
    final lift = throttle < 0.15 || brake > 0.2 ? t.flickLift : 0.0;
    return math.min(1.0, thrown + lift);
  }

  /// One step on. [angle] is the car's slide angle, [speed] its speed
  /// along its nose, [pull] what it corners at now (g), [grip] the
  /// ground's grip; true when a drift starts (the car's weight is thrown
  /// over).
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
    if (pushLeft > 0) {
      pushLeft = brake > 0.2 ? 0 : math.max(0.0, pushLeft - dt / t.pushTime);
    }
    // The stick as the car answers it, and where it was a moment ago (a
    // flick is a stick far from there).
    _slowStick += (stick - _slowStick) * math.min(1.0, dt / t.flickTime);
    final ease = math.min(1.0, dt * t.driftAnswer * car.quick);
    _stick += (stick - _stick) * ease;

    // ---- where it goes from here.
    var started = false;
    final fast = speed > t.driftMinSpeed;
    if (button && !_spent && mode != DriftMode.button && grounded && fast) {
      final to = mode == DriftMode.slide
          ? side
          : (stick.abs() > t.driftStick ? stick.sign.toInt() : 0);
      if (to != 0 && mode != DriftMode.spin) {
        side = to;
        _crossing = (stick - _slowStick) * to < 0.15;
        _start(DriftMode.button, to, kick: _kick(stick, throttle, brake));
        _stick = stick;
        started = true;
      }
    }
    final turned = angle * side;
    switch (mode) {
      case DriftMode.none:
        // A hard turn, and the weight coming off the tail in it.
        final hard =
            grounded &&
            !button &&
            speed > t.liftOffSpeed &&
            stick.abs() > t.liftOffStick &&
            pull > t.liftOffPull * grip * car.line;
        _hard = hard ? _hard + dt : 0;
        if (throttle > 0.3 && brake < 0.1) _armed = true;
        final loose = _armed && (throttle < 0.12 || brake > 0.25);
        _loose = _hard > t.liftOffTurn && loose ? _loose + dt : 0;
        if (_loose > t.liftOffDelay) {
          _start(DriftMode.slide, stick.sign.toInt(), kick: 1);
          _hard = _loose = 0;
          _armed = false;
          _stick = stick;
          started = true;
        } else if (grounded &&
            speed > t.driftMinSpeed &&
            angle.abs() > t.slideCaught) {
          // Knocked sideways, not drifting: it is helped straight.
          _become(DriftMode.recover);
        }
      case DriftMode.button:
        if (airTime > t.driftAirTime) {
          _drop();
        } else if (turned > t.spinAngle ||
            (time > t.driftLinks && turned < -t.spinAngle * 0.4)) {
          _drop();
          _become(DriftMode.spin);
        } else if (!button || speed < t.driftEndSpeed) {
          if (turned > t.driftLeastAngle && speed > t.driftEndSpeed) {
            pushLevel = built;
            pushLeft = pushLevel > 0 ? 1 : 0;
          }
          _charge = 0;
          _become(DriftMode.recover);
        } else if (_crossing &&
            time < t.driftSideSet &&
            stick * side < -t.driftStick) {
          _crossing = false;
          _start(DriftMode.button, -side, kick: 1);
          _stick = stick;
          started = true;
        } else {
          if (time < t.driftSideSet) {
            // (The flick may come with the button.)
            final kick = _kick(stick, throttle, brake);
            _entry = math.max(_entry, 1 - car.flick * (1 - kick));
          }
          // Deeper than the car's middle angle builds quicker, shallower
          // slower; hardly at all when slow.
          final deep = turned / (t.driftMiddle * car.angle);
          if (deep > 0.4) {
            _charge +=
                dt *
                deep.clamp(0.0, 1.5) *
                ((speed - t.driftEndSpeed) / 4).clamp(0.0, 1.0);
          }
        }
      case DriftMode.slide:
        if (airTime > t.driftAirTime || speed < t.driftEndSpeed) {
          _become(DriftMode.recover);
        } else if (turned > t.spinAngle) {
          _become(DriftMode.spin);
        } else if (_stick * side < -0.25 ||
            (time > 0.3 && wantAngle * side < t.driftLeastAngle)) {
          _become(DriftMode.recover);
        }
      case DriftMode.recover:
        if (angle.abs() < 0.03 || time > 1.2) _become(DriftMode.none);
      case DriftMode.spin:
        if (speed.abs() < 3 && time > 0.4 || time > 1.6) {
          _become(DriftMode.none);
        }
    }

    // ---- what it asks of the tyres.
    final into = (_stick * side).clamp(-1.0, 1.0);
    double between(double wide, double middle, double tight) => into > 0
        ? middle + (tight - middle) * into
        : middle + (middle - wide) * into;
    switch (mode) {
      case DriftMode.button:
        // Not thrown in, the tail only comes round slowly.
        _entry = math.min(1.0, _entry + dt / t.flickLag);
        var a = between(t.driftWide, t.driftMiddle, t.driftTight);
        a += car.frontDriven
            ? -t.driftGasFront * (throttle - 0.5)
            : car.allDriven
            ? 0
            : t.driftGasRear * (throttle - 0.5);
        a += t.driftBrakeAngle * brake;
        wantAngle = side * a * car.angle * _entry;
        line =
            (between(t.lineWide, t.lineMiddle, t.lineTight) +
                t.lineBrake * brake) *
            car.line *
            grip;
      case DriftMode.slide:
        // No gas: it comes back by itself in a while. Some gas: it stays.
        _rest = throttle < 0.15
            ? math.max(0.0, _rest - dt / t.liftOffLasts)
            : math.min(1.0, _rest + dt * 2);
        final rear = !car.frontDriven && !car.allDriven;
        final much = throttle > 0.85 && into > 0.35;
        _over = rear && much
            ? _over + t.powerOver * into * dt
            : math.max(0.0, _over - t.powerOver * 5 * dt);
        var a = t.liftOffAngle * car.steps * _rest * (0.75 + 0.25 * into);
        a *= car.frontDriven
            ? 1 - 0.95 * math.max(0.0, throttle - 0.3) / 0.7
            : car.allDriven
            ? 1 - 0.4 * throttle
            : 1 + 0.35 * throttle;
        wantAngle = side * (a + _over);
        line = (t.lineSlide + t.lineSlideStick * into) * car.line * grip;
      case DriftMode.none || DriftMode.recover || DriftMode.spin:
        wantAngle = 0;
    }
    final most = sliding ? 1.0 : 0.0;
    final rate =
        (sliding ? t.driftBreakAway : t.driftGripBack) * math.sqrt(car.quick);
    blend += (most - blend).clamp(-dt * rate, dt * rate);

    rearLocked =
        button &&
        !_spent &&
        (mode == DriftMode.button
            ? time < t.driftPull
            : _held > t.handbrakeDelay || !fast);
    return started;
  }
}
