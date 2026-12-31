/// One car driving: a body on four sprung wheels, moved a fixed step at
/// a time by its controls over a [DriveGround]. Pure Dart, no Flutter;
/// the same inputs give the same drive, bit for bit.
///
/// How it works, briefly (the numbers are all in `tuning.dart`):
///  * the body is one rigid thing with a position, a rotation and their
///    speeds;
///  * each wheel looks down for the ground, and its spring and damper
///    push the body up by how far it is squeezed (bounce, nod, lean);
///  * each tyre pushes along and across the ground up to its grip; past
///    it the tyre slides, gripping a little less, and comes back when
///    the slide eases;
///  * in a drift (`drift.dart`) they slide as the driver asks instead:
///    across the car's path by how tight a line the stick wants, and
///    the car is swung to the angle it wants;
///  * the body's corners stop on the ground and three circles along it
///    stop on walls, sliding along them.
library;

import 'dart:math' as math;

import 'car_setup.dart';
import 'car_spec.dart';
import 'controls.dart';
import 'drift.dart';
import 'street_drift.dart';
import 'ground.dart';
import 'tuning.dart';
import 'vec.dart';

/// What a tyre is doing against the ground: the exports' skid mark
/// types follow from it (EXPORTS.md, Skid marks: `locked` leaves a
/// `brake` mark, `sideways` a `yaw` mark, `spinning` a `burnout`).
enum WheelSlip { none, locked, sideways, spinning }

/// One wheel as it is now: what skid marks, sound, smoke and the
/// drawing of the car need.
class WheelState {
  WheelState(this.spec, this.staticLoad);

  final WheelSpec spec;

  /// The load it carries with the car standing still, newtons.
  final double staticLoad;

  /// It is on the ground.
  bool contact = false;

  /// How hard it presses on the ground, newtons.
  double load = 0;

  /// How far its spring is squeezed from where the car stands still,
  /// metres (above 0 squeezed, below 0 dropped), and how fast.
  double compression = 0, compressionSpeed = 0;

  /// The same as a share of its travel: -1 hanging at full drop, 0
  /// standing, 1 on the bump stop.
  double travel = 0;

  /// How far it is steered, radians (left positive).
  double steer = 0;

  /// How fast it turns round its axle, radians a second (rolling
  /// forward positive), and how far it has turned in all: turn the
  /// wheel's node by [rotation] about its own +X (its axle), after
  /// turning it by [steer] about +Y.
  double spin = 0, rotation = 0;

  /// The tyre's slip over the ground, m/s: along its rolling direction
  /// (above 0 spinning faster than the road, below 0 slower or locked)
  /// and sideways (above 0 sliding to the car's left).
  double slipLong = 0, slipLat = 0;

  /// What that slip is, and how hard it slides: 0 gripping .. 1 fully
  /// sliding.
  WheelSlip slip = WheelSlip.none;
  double slide = 0;

  /// The ground it is on (null in the air).
  SurfaceInfo? surface;

  /// Where it touches the ground and that ground's normal, world space
  /// (as last touched, while in the air).
  Vec3 contactPoint = Vec3.zero, contactNormal = Vec3.unitY;

  /// The tyre's push along and across the ground, newtons.
  double forceLong = 0, forceLat = 0;

  /// Its hub in the car's own space now (the exported hub moved up or
  /// down by its spring).
  Vec3 get hub => Vec3(
    spec.hub.x,
    spec.hub.y + (compression > _hubLimit ? _hubLimit : compression),
    spec.hub.z,
  );

  static const _hubLimit = 0.16;
}

/// The car hit something this step: for sound, sparks and, later,
/// damage.
class CarImpact {
  const CarImpact({
    required this.kind,
    required this.source,
    required this.speed,
    required this.point,
    required this.normal,
    this.through = false,
  });

  /// What it hit (null: the ground, with the body).
  final WallKind? kind;

  /// The id of what it hit (a street, track, building or object).
  final String source;

  /// How fast it went into it, m/s.
  final double speed;

  /// Where on the car, in the car's own space, and the way the push
  /// came from, world space.
  final Vec3 point, normal;

  /// It broke, and the car goes on through.
  final bool through;
}

class CarBody {
  CarBody(this.spec, {this.tuning = const DrivingTuning()})
    : setup = CarSetup(spec, tuning) {
    wheels = [
      for (final (i, w) in spec.wheels.indexed)
        WheelState(w, setup.staticLoad[i]),
    ];
    _wallFrom = List.filled(setup.wallCircles.length * 2, 0);
    place(Vec3.zero, 0);
  }

  final CarSpec spec;
  final DrivingTuning tuning;
  final CarSetup setup;
  late final List<WheelState> wheels;

  /// What the driver asks: set it before each step.
  CarControls controls = CarControls.none;

  /// Where the car's weight is centred, world space, and how the car is
  /// turned.
  Vec3 position = Vec3.zero;
  Quat orientation = Quat.identity;

  /// Its speed (m/s) and how fast it turns (radians a second), world
  /// space.
  Vec3 velocity = Vec3.zero;
  Vec3 angularVelocity = Vec3.zero;

  /// The front wheels' steer now, radians (left positive).
  double steer = 0;

  /// Backing up (the brake pedal is the accelerator, see [CarControls]).
  bool reversing = false;

  /// The drift: its side, its angle, how much it has built, the push at
  /// its end. For effects and, later, drift scoring.
  late final Drift drift = switch (tuning.driftStyle) {
    DriftStyle.street => StreetDrift(setup.drift, tuning),
    DriftStyle.kart => Drift(setup.drift, tuning),
  };

  /// In a drift: held on the button, or the tail stepped out by itself.
  bool get drifting => drift.sliding;

  /// What it hit during the last step.
  final List<CarImpact> impacts = [];

  /// How many wheels are on the ground, and how long none has been
  /// (seconds; 0 on the ground).
  int wheelsOnGround = 0;
  double airTime = 0;

  /// The step before's position and rotation (for drawing between
  /// steps).
  Vec3 _prevPosition = Vec3.zero;
  Quat _prevOrientation = Quat.identity;

  /// How fast the way it is going turns, radians a second (left
  /// positive), smoothed over a few steps.
  double _pathTurn = 0;

  late final List<double> _wallFrom;
  final _ground = GroundHit();
  final _wall = WallHit();

  // ------------------------------------------------------------ reading

  Vec3 get forward => orientation.rotate(Vec3.unitZ);
  Vec3 get up => orientation.rotate(Vec3.unitY);
  Vec3 get left => orientation.rotate(Vec3.unitX);

  /// The car's own origin in the world: the point its export is built
  /// round (on the ground under its middle when it stands still). Put
  /// the car's model here, turned by [orientation].
  Vec3 get origin => position - orientation.rotate(setup.com);

  /// [p], a point in the car's own space, in the world.
  Vec3 toWorld(Vec3 p) => position + orientation.rotate(p - setup.com);

  /// Its speed along the way it points, m/s (backward below 0), and in
  /// km/h.
  double get speed => velocity.dot(forward);
  double get speedKmh => speed * 3.6;

  /// The angle between where it points and where it is going, radians
  /// (above 0: sliding with its nose turned to the right of its path).
  /// 0 when slow.
  double get slideAngle {
    final f = velocity.dot(forward);
    final l = velocity.dot(left);
    if (f * f + l * l < 9) return 0;
    return math.atan2(l, f.abs());
  }

  /// No wheel is on the ground.
  bool get airborne => wheelsOnGround == 0;

  /// The way it faces, radians round +Y from +Z toward +X.
  double get yaw => orientation.yaw;

  /// Where to draw it [alpha] of the way from the step before to this
  /// one (0..1): its origin and its rotation.
  (Vec3, Quat) drawn(double alpha) {
    final q = _prevOrientation.lerp(orientation, alpha);
    final p = _prevPosition + (position - _prevPosition) * alpha;
    return (p - q.rotate(setup.com), q);
  }

  // ------------------------------------------------------------ placing

  /// Puts the car with its origin at [at], facing [yaw] (radians round
  /// +Y from +Z toward +X), with [up] its up (level by default),
  /// standing still.
  void place(Vec3 at, double yaw, {Vec3 up = Vec3.unitY}) {
    final f = Vec3(math.sin(yaw), 0, math.cos(yaw));
    orientation = Quat.fromUpForward(up, f);
    position = at + orientation.rotate(setup.com);
    velocity = Vec3.zero;
    angularVelocity = Vec3.zero;
    steer = 0;
    reversing = false;
    drift.reset();
    _pathTurn = 0;
    airTime = 0;
    wheelsOnGround = 0;
    impacts.clear();
    for (final w in wheels) {
      w
        ..contact = false
        ..load = 0
        ..compression = 0
        ..compressionSpeed = 0
        ..travel = 0
        ..steer = 0
        ..spin = 0
        ..slipLong = 0
        ..slipLat = 0
        ..slip = WheelSlip.none
        ..slide = 0
        ..surface = null
        ..forceLong = 0
        ..forceLat = 0;
    }
    _prevPosition = position;
    _prevOrientation = orientation;
    _rememberWallCircles();
  }

  /// Puts the car on [ground] at ([x], [z]) facing [yaw], on the
  /// highest ground not above [below], leaning as that ground leans.
  /// False (and the car is not moved): there is no ground there.
  bool placeOn(
    DriveGround ground,
    double x,
    double z,
    double yaw, {
    double below = double.infinity,
  }) {
    if (!ground.surfaceBelow(x, z, below, _ground)) return false;
    final n = Vec3(_ground.nx, _ground.ny, _ground.nz);
    place(Vec3(x, _ground.y + 0.01, z), yaw, up: n);
    return true;
  }

  void _rememberWallCircles() {
    for (final (i, at) in setup.wallCircles.indexed) {
      final c = toWorld(Vec3(at.x, 0, at.z));
      _wallFrom[i * 2] = c.x;
      _wallFrom[i * 2 + 1] = c.z;
    }
  }

  // ------------------------------------------------------------ stepping

  /// Moves the car on by [dt] seconds (the simulation's fixed step).
  void step(double dt, DriveGround ground) {
    final t = tuning, s = setup;
    final g = t.gravity;
    _prevPosition = position;
    _prevOrientation = orientation;
    impacts.clear();

    final q = orientation;
    final fwd = q.rotate(Vec3.unitZ);
    final up = q.rotate(Vec3.unitY);
    final left = q.rotate(Vec3.unitX);
    final vF = velocity.dot(fwd);
    final vL = velocity.dot(left);
    final touching0 = wheelsOnGround;
    final grounded = touching0 >= 2;

    // ---- the pedals: forward, or backing up.
    final throttle = controls.throttle.clamp(0.0, 1.0);
    final brake = controls.brake.clamp(0.0, 1.0);
    if (!reversing) {
      if (brake > 0.1 && throttle < 0.1 && vF < 0.8) reversing = true;
    } else if (throttle > 0.1 && brake < 0.1 && vF > -0.8) {
      reversing = false;
    } else if (brake < 0.1 && throttle < 0.1 && vF > 0.8) {
      reversing = false;
    }
    final driveCmd = reversing ? brake : throttle;
    var brakeCmd = reversing ? throttle : brake;
    if (throttle < 0.02 &&
        brake < 0.02 &&
        grounded &&
        velocity.length < t.autoHoldSpeed) {
      brakeCmd = 1;
    }
    var engine = 0.0;
    if (driveCmd > 0) {
      if (!reversing) {
        engine = driveCmd * s.power / math.max(vF.abs(), t.launchSpeed);
      } else {
        final fade = ((t.reverseSpeed + vF) / 2).clamp(0.0, 1.0);
        engine = -driveCmd * s.power / t.launchSpeed * t.reversePush * fade;
      }
    }

    // ---- the steering: less lock at speed, some of a slide's angle
    // steered into on its own.
    final speedAbs = math.sqrt(vF * vF + vL * vL);
    var lock = t.steerLock;
    if (speedAbs > 1) {
      final byGrip =
          math.atan(
            spec.wheelbase * t.steerCornerG * g / (speedAbs * speedAbs),
          ) *
          t.steerOverdrive;
      lock = math.min(lock, byGrip);
    }
    final stick = controls.steer.clamp(-1.0, 1.0);
    var wantSteer = -stick * lock;
    final slide = slideAngle;

    // ---- the drift: which way, how far out, how tight.
    var grip = 1.0;
    if (touching0 > 0) {
      grip = 0;
      for (final w in wheels) {
        if (w.contact) grip += t.surface(w.surface!.kind).grip / touching0;
      }
    }
    final d = drift;
    final broke = d.step(
      dt,
      button: controls.handbrake > 0.5,
      stick: stick,
      throttle: throttle,
      brake: reversing ? 0 : brake,
      angle: slide,
      speed: vF,
      pull: _pathTurn.abs() * speedAbs / g,
      grip: grip,
      grounded: grounded,
      airTime: airTime,
    );
    if (broke) {
      angularVelocity -= fwd * (d.side * t.driftWeightShift);
    }
    final handbrake = d.rearLocked ? 1.0 : 0.0;
    if (d.sliding) {
      wantSteer = slide - stick * t.driftSteer;
    } else if (grounded && vF > 3 && d.mode != DriftMode.spin) {
      wantSteer += slide * t.counterSteerHelp;
    }
    wantSteer = wantSteer.clamp(-t.steerLock, t.steerLock);
    final toCentre = wantSteer.abs() < steer.abs() || wantSteer * steer < 0;
    final rate = (toCentre ? t.steerReturnRate : t.steerRate) * dt;
    steer += (wantSteer - steer).clamp(-rate, rate);

    // ---- each wheel finds the ground.
    final n = wheels.length;
    var touching = 0;
    var drivenTouching = 0;
    for (var i = 0; i < n; i++) {
      final w = wheels[i];
      final ws = w.spec;
      final foot = toWorld(Vec3(ws.hub.x, ws.hub.y - ws.radius, ws.hub.z));
      final at = foot + up * w.compression;
      final top = foot.y + up.y * t.bumpTravel + ws.radius;
      w.contact = false;
      if (ground.surfaceBelow(at.x, at.z, top, _ground) &&
          !_ground.surface.steep) {
        final gn = Vec3(_ground.nx, _ground.ny, _ground.nz);
        final un = up.dot(gn);
        if (un > 0.25) {
          final x = -(foot - Vec3(at.x, _ground.y, at.z)).dot(gn) / un;
          if (x > -s.droop[i]) {
            final xg = math.min(x, t.bumpTravel + 0.1);
            final p = foot + up * xg;
            final vp = velocity + angularVelocity.cross(p - position);
            w
              ..contact = true
              ..compression = x
              ..compressionSpeed = -vp.dot(gn) / un
              ..contactPoint = p
              ..contactNormal = gn
              ..surface = _ground.surface;
            touching++;
            if (ws.driven) drivenTouching++;
          }
        }
      }
      if (!w.contact) {
        w
          ..compression = -s.droop[i]
          ..compressionSpeed = 0
          ..surface = null;
      }
    }

    // ---- what a sliding tyre does in a drift, for each kilogram it
    // carries: across the car's path by the line asked for, along it by
    // the gas against what the sliding takes.
    final going = velocity.normalized(fwd);
    var driftAlong = 0.0;
    if (d.blend > 0) {
      final gas =
          math.min(
            throttle * s.power / (s.mass * math.max(speedAbs, t.launchSpeed)),
            0.7 * g,
          ) *
          t.driftGas;
      driftAlong =
          math.min(
            t.driftStyle == DriftStyle.street ? t.streetGain : t.driftGain,
            gas - t.driftScrub * g * math.sin(slide.abs()),
          ) -
          t.driftBrake * brake -
          d.drag -
          (throttle < 0.02 ? t.engineBraking : 0);
    }

    // ---- the forces.
    var force = Vec3(0, -s.mass * g, 0);
    var torque = Vec3.zero;
    for (var i = 0; i < n; i++) {
      final w = wheels[i];
      final ws = w.spec;
      w.steer = ws.steers ? steer : 0;
      if (!w.contact) {
        w
          ..load = 0
          ..travel = -1
          ..forceLong = 0
          ..forceLat = 0
          ..slipLat = 0
          ..slip = WheelSlip.none
          ..slide = 0;
        // A wheel in the air keeps turning, slowing; a driven one
        // revs with the engine.
        final free = ws.driven && driveCmd > 0
            ? (reversing ? -1 : 1) * (vF.abs() + 8 * driveCmd) / ws.radius
            : w.spin * (1 - 0.6 * dt);
        w.spin += (free - w.spin) * math.min(1.0, dt * 6);
        if (handbrake > 0.5 && !ws.steers) w.spin = 0;
        w.slipLong = 0;
        w.rotation += w.spin * dt;
        continue;
      }
      final gn = w.contactNormal;
      final x = w.compression;

      // The spring, the damper, the bump stop, the anti-roll bar.
      var push = s.springK[i] * (s.sag[i] + x);
      if (x > t.bumpTravel) {
        push += s.springK[i] * t.bumpStopStiffness * (x - t.bumpTravel);
      }
      final xd = w.compressionSpeed.clamp(
        -t.damperSpeedLimit,
        t.damperSpeedLimit,
      );
      push += (xd > 0 ? s.bumpDamper[i] : s.reboundDamper[i]) * xd;
      final mate = s.axleMate[i];
      if (mate >= 0) {
        push += s.antiRollK[i] * (x - wheels[mate].compression);
      }
      final load = push.clamp(0.0, w.staticLoad * t.maxLoadFactor);
      w
        ..load = load
        ..travel = x >= 0
            ? math.min(1.0, x / t.bumpTravel)
            : math.max(-1.0, x / s.droop[i]);
      final p = w.contactPoint;
      final arm = p - position;
      force += gn * load;
      torque += arm.cross(gn * load);

      // The tyre: which way it rolls and its side, on the ground.
      final sn = math.sin(w.steer), cs = math.cos(w.steer);
      var roll = fwd * cs + left * sn;
      roll = (roll - gn * roll.dot(gn)).normalized(fwd);
      final side = gn.cross(roll);
      final vp = velocity + angularVelocity.cross(arm);
      final vLong = vp.dot(roll), vLat = vp.dot(side);
      final st = t.surface(w.surface!.kind);
      final share = w.staticLoad / g;
      final loadRatio = load / w.staticLoad;
      final mu =
          t.grip *
          st.grip *
          s.gripFactor[i] *
          (1 - t.loadSensitivity * (loadRatio - 1)).clamp(0.6, 1.25);
      final most = mu * load;
      // (Along the car, off the road, it may pull harder than it holds
      // sideways.)
      final ground = w.surface!;
      final soft =
          !ground.road &&
          ground.kind != SurfaceKind.hard &&
          ground.kind != SurfaceKind.slick;
      final pull = soft ? most * math.max(1.0, t.offRoadPull / st.grip) : most;

      double fLong, fLat;
      var slip = WheelSlip.none;
      var sliding = 0.0;
      var spinTarget = vLong / ws.radius;
      if (handbrake > 0.5 && !ws.steers) {
        // Locked: it drags against the way it slides, whichever way.
        final cap = most * t.lockedGrip * handbrake;
        var nl = share * (-vLong * 0.5 / dt + g * roll.y);
        var ns = share * (-vLat * 0.5 / dt + g * side.y);
        final need = math.sqrt(nl * nl + ns * ns);
        if (need > cap && need > 0) {
          nl *= cap / need;
          ns *= cap / need;
        }
        fLong = nl;
        fLat = ns;
        spinTarget = 0;
        w.spin = 0;
        final vs = math.sqrt(vLong * vLong + vLat * vLat);
        if (vs > 1) {
          slip = WheelSlip.locked;
          sliding = ((vs - 1) / 4).clamp(0.0, 1.0);
        }
      } else {
        // Along: the engine, then what holds it back (brakes, rolling,
        // the engine with the foot off), up to its grip.
        final driven = ws.driven && drivenTouching > 0
            ? engine / drivenTouching
            : 0.0;
        final brakeShare =
            (ws.front ? t.brakeFrontShare : 1 - t.brakeFrontShare) /
            (ws.front ? _frontCount : n - _frontCount);
        var hold = brakeCmd * s.mass * t.brakeDeceleration * brakeShare;
        hold += t.rollingResistance * load;
        if (ws.driven && driveCmd == 0 && s.drivenCount > 0) {
          hold += s.mass * t.engineBraking / s.drivenCount;
        }
        final back = (share * (-vLong * 0.5 / dt + g * roll.y)).clamp(
          -hold,
          hold,
        );
        fLong = driven + back - st.drag * share * vLong;
        var spinning = false;
        if (fLong.abs() > pull) {
          if (driven.abs() > pull) {
            spinning = true;
            fLong = fLong.sign * pull * t.wheelspinGrip;
          } else {
            fLong = fLong.sign * pull;
          }
        }
        // Across: what stops its sideways slip, up to the grip left.
        final ratio = vLat.abs() / math.max(vLong.abs(), 3.0);
        var shape = 1.0;
        if (ratio > t.peakSlip) {
          final f = ((ratio - t.peakSlip) / (t.fullSlideSlip - t.peakSlip))
              .clamp(0.0, 1.0);
          shape = 1 - (1 - t.slideGrip) * f;
          sliding = f;
        }
        final used = pull > 0 ? t.tractionCircle * fLong / pull : 0.0;
        var cap = most * shape * math.sqrt(math.max(0.04, 1 - used * used));
        if (spinning) cap *= t.wheelspinSideGrip;
        final need = share * (-vLat * t.lateralResponse / dt + g * side.y);
        fLat = need.clamp(-cap, cap);
        if (spinning) {
          slip = WheelSlip.spinning;
          sliding = math.max(sliding, 0.6);
          spinTarget = (vLong + driven.sign * (4 + 6 * driveCmd)) / ws.radius;
        } else if (need.abs() > cap && vLat.abs() > 1.2) {
          slip = WheelSlip.sideways;
          sliding = math.max(sliding, ((vLat.abs() - 1.2) / 3).clamp(0, 1));
        } else {
          sliding = 0;
        }
      }
      // In a drift: its own share of the slide the driver asks for.
      if (d.blend > 0) {
        final along = (going - gn * going.dot(gn)).normalized(roll);
        final right = along.cross(gn);
        final kg = load / g;
        var out = along * (kg * driftAlong);
        // (And what holds it on a bank: the ground's own pull across.)
        out += right * (kg * (d.side * d.line * g + g * right.y));
        final asks = out.length;
        final has = most * 1.05;
        if (asks > has) out = out * (has / asks);
        fLong += (out.dot(roll) - fLong) * d.blend;
        fLat += (out.dot(side) - fLat) * d.blend;
        if (d.blend > 0.3 && slip != WheelSlip.locked) {
          final over = vLat.abs() - 1.2;
          slip = over > 0 ? WheelSlip.sideways : WheelSlip.none;
          sliding = (over / 3).clamp(0.0, 1.0);
          if (ws.driven && !reversing) {
            spinTarget = (vLong + 5 * throttle) / ws.radius;
          }
        }
      }
      w
        ..forceLong = fLong
        ..forceLat = fLat
        ..slipLat = vLat
        ..slip = slip
        ..slide = slip == WheelSlip.none ? 0 : sliding;
      w.spin += (spinTarget - w.spin) * math.min(1.0, dt * 25);
      w.slipLong = w.spin * ws.radius - vLong;
      w.rotation += w.spin * dt;

      // The tyre's forces act part way up toward the car's weight: the
      // lean and nod dials.
      final high = -arm.dot(up);
      final atLong = arm + up * (high * (1 - t.pitchLever));
      final atLat = arm + up * (high * (1 - t.rollLever));
      final fl = roll * fLong, fs = side * fLat;
      force += fl + fs;
      torque += atLong.cross(fl) + atLat.cross(fs);
    }

    // ---- the air.
    final sp = velocity.length;
    force -= velocity * (sp * s.dragK);

    // ---- help: steadier turning, no spinning out, level in the air.
    var spinUp = Vec3.zero;
    final yawRate = angularVelocity.dot(up);
    final swung = d.sliding || d.mode == DriftMode.recover;
    if (touching >= 2) {
      if (swung) {
        // The car is swung to the angle the drift asks for (or straight
        // again), on top of turning with its path.
        final quick = setup.drift.quick;
        final swing =
            t.driftSwing * quick * (d.sliding ? 1 : t.driftStraighten);
        // (The slide opens as the car turns right, against its yaw.)
        final want = _pathTurn - swing * (d.wantAngle - slide);
        final most = t.driftSwingMost * quick * math.min(1.0, grip + 0.2);
        spinUp +=
            up *
            (t.driftSettle * setup.drift.settle * (want - yawRate)).clamp(
              -most,
              most,
            );
      } else if (d.mode == DriftMode.spin) {
        final want = -d.side * math.min(3.2, speedAbs * 0.3);
        spinUp += up * (4 * (want - yawRate));
      } else {
        spinUp -= up * (t.yawDamping * yawRate);
        if (slide.abs() > t.maxSlideAngle && vF > 3) {
          spinUp +=
              up *
              (t.slideLimitPull * (slide.abs() - t.maxSlideAngle) * slide.sign);
        }
      }
      final push = d.push;
      if (push > 0) force += fwd * (push * s.mass);
    }
    if (touching > 0) {
      // Leaning further than the limit off the ground it stands on is
      // pushed back: a tall van leans and lifts a wheel, it does not
      // tip over.
      var gn = Vec3.zero;
      for (final w in wheels) {
        if (w.contact) gn += w.contactNormal;
      }
      gn = gn.normalized();
      final lean = math.asin(left.dot(gn).clamp(-1.0, 1.0));
      if (lean.abs() > t.maxLean) {
        final rollRate = angularVelocity.dot(fwd);
        spinUp -=
            fwd *
            (t.leanLimitPull * (lean.abs() - t.maxLean) * lean.sign +
                t.leanLimitDamping * rollRate);
      }
    }
    if (touching == 0) {
      spinUp += up.cross(Vec3.unitY) * t.airLevelling;
    }
    if (touching < 2 && up.y < 0.35 && sp < 3 && t.selfRighting > 0) {
      final over = up.cross(Vec3.unitY);
      final axis = over.length < 0.15 ? fwd : over.normalized(fwd);
      spinUp += axis * t.selfRighting;
    }

    // ---- move.
    velocity += force * (dt / s.mass);
    final local = q.unrotate(torque).scaled(s.inverseInertia);
    angularVelocity += (q.rotate(local) + spinUp) * dt;
    if (touching == 0) {
      angularVelocity = angularVelocity * (1 / (1 + t.airSpinDamping * dt));
    }
    final after = velocity;
    if (speedAbs > 3) {
      // (Level: from the turn of its speed this step.)
      final turn =
          (going.z * after.x - going.x * after.z) / math.max(after.length, 3);
      _pathTurn += (turn / dt - _pathTurn) * math.min(1.0, dt * 25);
    } else {
      _pathTurn = 0;
    }
    position += velocity * dt;
    orientation = q.integrated(angularVelocity, dt);

    wheelsOnGround = touching;
    airTime = touching == 0 ? airTime + dt : 0;

    _bodyOnGround(ground, dt);
    // (In the air only, and only when it was the walls' push that did it.)
    final clear = touching == 0 && _landOver(ground) == null;
    final before = position;
    _bodyOnWalls(ground);
    if (clear) _neverUnder(ground, before);
    for (final hit in impacts) {
      if (hit.kind != null) d.knocked(hit.speed);
    }
    if (!position.isFinite || !velocity.isFinite || !angularVelocity.isFinite) {
      // Numbers gone wrong (never seen; a guard): stand still where it
      // was a step ago instead of passing them on.
      assert(false, '${spec.id}: the step gave numbers that are not finite');
      position = _prevPosition;
      orientation = _prevOrientation;
      velocity = Vec3.zero;
      angularVelocity = Vec3.zero;
    }
  }

  late final int _frontCount = spec.wheels.where((w) => w.front).length;

  /// [v] (a turning push, world space) as the turning speed it gives.
  Vec3 _turned(Vec3 v) =>
      orientation.rotate(orientation.unrotate(v).scaled(setup.inverseInertia));

  /// The body's corners stop on the ground (a nose into a ramp, a
  /// landing past the springs, a car on its roof).
  void _bodyOnGround(DriveGround ground, double dt) {
    final t = tuning, s = setup;
    for (final c in s.bodyCorners) {
      final p = toWorld(c);
      final r = p - position;
      final vp = velocity + angularVelocity.cross(r);
      // (The ground is looked for from where the corner was a step ago:
      // a car falling fast moves more in a step than the 25 cm a corner
      // may be under the ground, and would be through it, or through a
      // bridge's deck onto the road below.)
      final fell = vp.y < 0 ? -vp.y * dt : 0.0;
      if (!ground.surfaceBelow(p.x, p.z, p.y + 0.25 + fell, _ground)) continue;
      final gn = Vec3(_ground.nx, _ground.ny, _ground.nz);
      final depth = (_ground.y - p.y) * gn.y;
      if (depth <= 0) continue;
      final vn = vp.dot(gn);
      if (vn < 0) {
        final k = 1 / s.mass + gn.dot(_turned(r.cross(gn)).cross(r));
        final j = -vn / k;
        var push = gn * j;
        final slideV = vp - gn * vn;
        final sl = slideV.length;
        if (sl > 1e-6) {
          final dir = slideV / sl;
          final kt = 1 / s.mass + dir.dot(_turned(r.cross(dir)).cross(r));
          push -= dir * math.min(t.bodyFriction * j, sl / kt);
        }
        velocity += push / s.mass;
        angularVelocity += _turned(r.cross(push));
        if (-vn > 1) {
          impacts.add(
            CarImpact(
              kind: null,
              source: _ground.surface.finish,
              speed: -vn,
              point: c,
              normal: gn,
            ),
          );
        }
      }
      // (Out of it: half way, and at least to within the 25 cm.)
      position += gn * math.max(math.min(depth, 0.3) * 0.5, depth - 0.2);
    }
    // And under what is overhead: a bridge's deck from below.
    for (final c in s.bodyCorners) {
      final p = toWorld(c);
      if (!ground.ceilingAbove(p.x, p.z, p.y - 0.3, _ground)) continue;
      if (_ground.y >= p.y) continue;
      final gn = Vec3(_ground.nx, _ground.ny, _ground.nz);
      final depth = (p.y - _ground.y) * -gn.y;
      final r = p - position;
      final vp = velocity + angularVelocity.cross(r);
      final vn = vp.dot(gn);
      if (vn < 0) {
        final k = 1 / s.mass + gn.dot(_turned(r.cross(gn)).cross(r));
        final push = gn * (-vn / k);
        velocity += push / s.mass;
        angularVelocity += _turned(r.cross(push));
        if (-vn > 1) {
          impacts.add(
            CarImpact(
              kind: WallKind.bridge,
              source: 'overhead',
              speed: -vn,
              point: c,
              normal: gn,
            ),
          );
        }
      }
      position += gn * (math.min(depth, 0.3) * 0.5);
    }
  }

  /// The height of the land over the car's middle, when that is under it
  /// (null: it is not). A bridge's deck overhead is no land it is under.
  double? _landOver(DriveGround ground) {
    final p = position;
    if (!ground.surfaceBelow(p.x, p.z, p.y + 2.2, _ground)) return null;
    final y = _ground.y;
    if (y <= p.y) return null;
    if (ground.ceilingAbove(p.x, p.z, p.y, _ground) && _ground.y < y) {
      return null;
    }
    return y;
  }

  /// The last guard: a falling car whose middle the walls' push has put
  /// under the land goes back to where it was [before] the push. (Landing
  /// on its nose between two steep banks, it is pushed sideways into a
  /// slope, where the land is higher than its corners look for it.)
  void _neverUnder(DriveGround ground, Vec3 before) {
    if (_landOver(ground) == null) return;
    position = before;
    if (velocity.y < 0) velocity = Vec3(velocity.x, 0, velocity.z);
  }

  /// The car goes into [wall] at [speed] along [way] (level, one long): when
  /// it breaks the car loses a part of that speed, and true.
  bool _breaks(BreakableWall wall, double speed, Vec3 way) {
    final t = tuning;
    // (By the energy: what a car twice the weight breaks at 0.7 of the
    // speed.)
    final k = math.sqrt(setup.mass / t.railCarKg) / t.railToughness;
    final took = wall.hit(speed * k);
    if (took == null) return false;
    final cost = math.min(speed, took / k * t.railCost);
    velocity -= way * (speed - math.sqrt(speed * speed - cost * cost));
    return true;
  }

  /// Three circles along the car, and one in each of its corners, stop on
  /// walls and slide along them. A
  /// guardrail (or anything that breaks) hit hard enough is gone instead.
  void _bodyOnWalls(DriveGround ground) {
    final t = tuning, s = setup;
    final iy = s.inertia.y;
    // How the car's floor climbs a metre along X and Z: a nose climbing
    // a ramp is over what the car's middle is still under.
    final u = up;
    final uy = math.max(u.y, 0.5);
    final leanX = -u.x / uy, leanZ = -u.z / uy;
    for (final (i, at) in s.wallCircles.indexed) {
      // (The corners are for a car on its wheels turned to a wall; nose
      // down over a bank they would only hook onto it.)
      if (at.x != 0 && u.y < t.wallCornerUpright) break;
      final radius = at.r;
      var broken = 0;
      for (var pass = 0; pass < 3; pass++) {
        final c = toWorld(Vec3(at.x, 0, at.z));
        _wall.depth = 0;
        final met = ground.deepestWall(
          _wallFrom[i * 2],
          _wallFrom[i * 2 + 1],
          c.x,
          c.z,
          radius,
          c.y + t.stepHeight,
          // (A hand over the roof: what hangs at the height of a leaning
          // or bouncing car's roof edge is met, not slipped under.)
          c.y + spec.height + 0.1,
          leanX,
          leanZ,
          _wall,
        );
        if (_wall.end case final end? when broken < 8) {
          // (The end of a rail beside the gap the car is in: torn as
          // well, or it lets the car by.)
          final level = Vec3(velocity.x, 0, velocity.z);
          final v = level.length;
          if (v > 1 && _breaks(end, v, level / v)) {
            broken++;
            pass--;
            continue;
          }
        }
        if (!met) break;
        final nx = _wall.nx, nz = _wall.nz;
        // (Bare land is met by the round ends, and by the body's corners
        // from above: a corner here would hook onto every step in it.)
        if (at.x != 0 && _wall.kind == WallKind.ground) break;
        if (at.x != 0) {
          // (A corner that came round a wall's end or over it is behind
          // it: it would push the car through. Out is only ever the side
          // the car's middle is on.)
          final o = toWorld(Vec3(0, 0, s.wallCircles[1].z));
          if ((o.x - c.x) * nx + (o.z - c.z) * nz + radius <= 0) break;
        }
        final pushed = position + Vec3(nx * _wall.depth, 0, nz * _wall.depth);
        // Where the circle touches, from the car's weight (level).
        final rx = c.x - nx * radius - pushed.x + nx * _wall.depth;
        final rz = c.z - nz * radius - pushed.z + nz * _wall.depth;
        final wy = angularVelocity.y;
        final vx = velocity.x + wy * rz, vz = velocity.z - wy * rx;
        final vn = vx * nx + vz * nz;
        final point =
            Vec3(at.x, spec.height / 2, at.z) -
            orientation.unrotate(Vec3(nx, 0, nz)) * radius;
        if (_wall.breakable case final wall? when vn < -0.5 && broken < 8) {
          if (_breaks(wall, -vn, Vec3(-nx, 0, -nz))) {
            impacts.add(
              CarImpact(
                kind: _wall.kind,
                source: _wall.source,
                speed: -vn,
                point: point,
                normal: Vec3(nx, 0, nz),
                through: true,
              ),
            );
            broken++;
            pass--;
            continue;
          }
        }
        position = pushed;
        if (vn >= 0) continue;
        final rn = rz * nx - rx * nz;
        final k = 1 / s.mass + rn * rn / iy;
        final j = -(1 + t.wallBounce) * vn / k;
        var px = nx * j, pz = nz * j;
        var turn = rn * j;
        final tx = -nz, tz = nx;
        final vt = vx * tx + vz * tz;
        final rt = rz * tx - rx * tz;
        final kt = 1 / s.mass + rt * rt / iy;
        final jt = (-vt / kt).clamp(-t.wallFriction * j, t.wallFriction * j);
        px += tx * jt;
        pz += tz * jt;
        turn += rt * jt;
        velocity += Vec3(px / s.mass, 0, pz / s.mass);
        angularVelocity += Vec3(0, turn / iy, 0);
        if (-vn > 0.5) {
          impacts.add(
            CarImpact(
              kind: _wall.kind,
              source: _wall.source,
              speed: -vn,
              point: point,
              normal: Vec3(nx, 0, nz),
            ),
          );
        }
      }
    }
    _rememberWallCircles();
  }
}
