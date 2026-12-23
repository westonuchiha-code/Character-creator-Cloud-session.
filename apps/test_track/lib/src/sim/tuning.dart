/// Every number that sets how the cars feel, in one place. Change the
/// feel here; `car_body.dart` (the solver) only reads these. Each car's
/// own numbers (weight, balance, power, driven wheels, size, tyres) come
/// from its export and are not here: these are the rules that turn them
/// into handling, the same for every car, so cars differ by what they
/// are.
///
/// Units: metres, seconds, kilograms, newtons, radians unless a name
/// says otherwise.
library;

import 'ground.dart';

/// How one kind of ground treats a tyre.
class SurfaceTuning {
  const SurfaceTuning({required this.grip, this.drag = 0, this.rough = 0});

  /// Its grip against asphalt's 1.
  final double grip;

  /// How it holds a rolling wheel back: a deceleration in m/s² per m/s
  /// of speed on a wheel carrying its share (grass slows a car, tarmac
  /// does not).
  final double drag;

  /// Reserved for a rumble: 0 smooth .. 1 very rough. The solver does
  /// not use it; it is passed on with the wheel's state.
  final double rough;
}

class DrivingTuning {
  const DrivingTuning();

  // ---------------------------------------------------------------- time

  /// The fixed step of the simulation, seconds. Everything is worked out
  /// at this step whatever the frame rate, so a drive repeats exactly.
  double get step => 1 / 120;

  /// The most steps one call of `DrivingSim.advance` runs (a long
  /// stall does not make the cars leap).
  int get maxStepsPerAdvance => 8;

  /// Gravity, m/s². A little over the real 9.81: jumps come down
  /// sooner and feel snappier.
  double get gravity => 11.5;

  // ---------------------------------------------------------- suspension

  /// How fast the body bounces on its springs, cycles a second, front
  /// and rear. Lower is softer and wallows more; road cars are about
  /// 1.2-1.6, race cars over 2.5.
  double get frontBounceHz => 1.44;
  double get rearBounceHz => 1.6;

  /// How quickly a bounce dies away: 0 never, 1 with no overshoot at
  /// all. Under about 0.3 the car pogoes; over about 0.7 it looks dead.
  /// Squeezing (bump) and stretching back (rebound) apart.
  double get bumpDamping => 0.25;
  double get reboundDamping => 0.47;

  /// How far a wheel can rise from where the car stands still before
  /// the bump stop, and how far it can drop before it leaves the
  /// ground (as a share of how far the car's weight squeezes its
  /// spring: 1 lets the spring run out exactly as the wheel lifts).
  double get bumpTravel => 0.12;
  double get droopShare => 1.0;

  /// The bump stop: how many times stiffer than the spring.
  double get bumpStopStiffness => 12;

  /// The fastest a damper is asked to move, m/s. Caps the kick from a
  /// kerb or a hard landing.
  double get damperSpeedLimit => 2.2;

  /// The most a wheel pushes, as a multiple of the load it carries
  /// standing still (a hard landing).
  double get maxLoadFactor => 7;

  /// The anti-roll bars: how much of a spring's stiffness ties the two
  /// wheels of an axle together. More: flatter cornering.
  double get frontAntiRoll => 0.12;
  double get rearAntiRoll => 0.06;

  /// Where the tyres' sideways and lengthways forces act, between the
  /// road (1: the full real lean and dive, a tall van can tip) and the
  /// height of the car's weight (0: no lean at all). This is the
  /// "how much does it lean and nod" dial.
  double get rollLever => 0.79;
  double get pitchLever => 1;

  /// The furthest the body leans off the ground it stands on before it
  /// is pushed back upright (radians), how strongly (1/s²) and how much
  /// that lean's speed is calmed (1/s). This is what keeps a tall van
  /// from tipping over while it still leans and lifts a wheel.
  double get maxLean => 0.19;
  double get leanLimitPull => 80;
  double get leanLimitDamping => 6;

  /// How much the body weighs against turning, as a multiple of a plain
  /// box of its size: about its nose-up axis (pitch), its turning axis
  /// (yaw) and its lean axis (roll). More: slower, heavier movement.
  double get pitchInertia => 1.15;
  double get yawInertia => 1.25;
  double get rollInertia => 1.3;

  // ---------------------------------------------------------------- tyres

  /// The grip of every tyre on asphalt: about the sideways g a car
  /// corners at.
  double get grip => 1.12;

  /// How much a wider tyre grips more: at 1 a tyre twice the reference
  /// width has twice the grip, at 0 width does not matter.
  double get tyreWidthGrip => 0.28;
  double get referenceTyreWidth => 0.145;

  /// How much grip a tyre loses as it carries more than its share: the
  /// heavy end of a car slides first, so a nose-heavy car pushes wide
  /// and a tail-heavy one swings its tail. 0: balance does not matter.
  double get loadSensitivity => 0.2;

  /// A tyre grips fully up to [peakSlip] (the sideways slide as a share
  /// of the forward speed: 0.14 is about 8 degrees), then lets go
  /// gradually, down to [slideGrip] of its grip by [fullSlideSlip].
  /// A [slideGrip] near 1 makes slides easy to hold; lower makes them
  /// snap.
  double get peakSlip => 0.14;
  double get fullSlideSlip => 0.5;
  double get slideGrip => 0.88;

  /// How much of a sideways slip a tyre takes out in one step (0..1).
  /// Lower: lazier, softer turn-in.
  double get lateralResponse => 0.55;

  /// How much driving or braking a wheel takes away from its sideways
  /// grip (0: none, 1: the full friction circle). This is what lets
  /// the driven wheels push a car into a slide on the power.
  double get tractionCircle => 0.75;

  /// A spinning driven wheel: the share of grip it still pushes with,
  /// and the share of sideways grip it keeps.
  double get wheelspinGrip => 0.9;
  double get wheelspinSideGrip => 0.55;

  /// A locked wheel (the handbrake): its grip, sliding.
  double get lockedGrip => 0.7;

  /// Below this speed (m/s) forces that hold a wheel still fade in
  /// smoothly, so a parked car is at rest and does not shiver.
  double get restSpeed => 0.4;

  /// Rolling resistance, as a share of the load.
  double get rollingResistance => 0.014;

  /// With no pedal pressed and slower than this (m/s) the brakes hold
  /// the car (it stays where it is put on a hill).
  double get autoHoldSpeed => 0.6;

  // ------------------------------------------------------------- surfaces

  /// Each kind of ground (the exports' skid mark sets).
  SurfaceTuning surface(SurfaceKind k) => switch (k) {
    SurfaceKind.hard => const SurfaceTuning(grip: 1),
    SurfaceKind.turf => const SurfaceTuning(grip: 0.68, drag: 0.1, rough: 0.5),
    SurfaceKind.mud => const SurfaceTuning(grip: 0.55, drag: 0.16, rough: 0.6),
    SurfaceKind.sand => const SurfaceTuning(grip: 0.5, drag: 0.24, rough: 0.4),
    SurfaceKind.wetSand => const SurfaceTuning(
      grip: 0.62,
      drag: 0.14,
      rough: 0.3,
    ),
    SurfaceKind.gravel => const SurfaceTuning(
      grip: 0.66,
      drag: 0.07,
      rough: 0.8,
    ),
    SurfaceKind.snow => const SurfaceTuning(grip: 0.36, drag: 0.12, rough: 0.2),
    SurfaceKind.slush => const SurfaceTuning(grip: 0.45, drag: 0.1, rough: 0.3),
    SurfaceKind.slick => const SurfaceTuning(grip: 0.3),
  };

  // --------------------------------------------------------------- engine

  /// The engine's power as the game has it: the exported kilowatts times
  /// this. Kei cars are slow; this makes them fun.
  double get powerScale => 2.1;

  /// Below this speed (m/s) the engine pushes with a steady force (its
  /// power at this speed); above it the push falls as power / speed.
  /// Lower: a harder launch.
  double get launchSpeed => 11;

  /// Air drag: the force is `drag` x the car's frontal area (its width x
  /// height x [frontalShare]) x speed². With the power, this sets each
  /// car's top speed: a tall van's is lower than a low coupe's.
  double get drag => 0.52;
  double get frontalShare => 0.82;

  /// Coasting with the foot off: the engine holds the driven wheels
  /// back by this deceleration (m/s²) at speed.
  double get engineBraking => 0.9;

  /// Reverse: the share of the forward push, and the speed (m/s) it
  /// fades out at.
  double get reversePush => 0.55;
  double get reverseSpeed => 9;

  // --------------------------------------------------------------- brakes

  /// The most the brakes slow the car, m/s² (the tyres' grip caps it:
  /// the brakes never lock, the handbrake does).
  double get brakeDeceleration => 13;

  /// The share of the braking done by the front wheels.
  double get brakeFrontShare => 0.64;

  // ------------------------------------------------------------- steering

  /// The front wheels' most steer, standing still.
  double get steerLock => 0.56;

  /// At speed the steer is held to what corners at this many g, times
  /// [steerOverdrive]: over 1 the wheels can ask for more than the
  /// tyres have (a push wide, or the start of a slide).
  double get steerCornerG => 1.05;
  double get steerOverdrive => 1.6;

  /// How fast the wheels turn toward what is asked and back to straight,
  /// radians a second.
  double get steerRate => 2.8;
  double get steerReturnRate => 4.2;

  // ---------------------------------------------------------- drift help

  /// In a slide the front wheels turn this much of the slide's angle
  /// toward the way the car is really going, on their own. This is what
  /// makes a drift easy to hold and lets it come back when the stick is
  /// let go. 0: all up to the driver.
  double get counterSteerHelp => 0.55;

  /// A drift: it starts when the handbrake is pulled with the stick
  /// over, or when a slide opens past [driftStartAngle], faster than
  /// [driftMinSpeed]; it ends when the slide has closed to
  /// [driftEndAngle] with the stick back near the middle.
  double get driftMinSpeed => 8;
  double get driftStartAngle => 0.26;
  double get driftEndAngle => 0.06;

  /// In a drift the rear tyres keep this share of their sideways grip,
  /// so the tail stays out without needing the power a real car would.
  double get driftRearGrip => 0.88;

  /// In a drift the slide's angle is drawn toward what the stick asks:
  /// full stick asks for [driftAngle] with the power on, and
  /// [driftCoastShare] of it with the foot off; no stick asks for none,
  /// so letting go straightens the car. [driftHold] is how strongly
  /// (1/s²), [driftDamping] how much its turning is calmed (1/s).
  double get driftAngle => 0.7;
  double get driftCoastShare => 0.45;
  double get driftHold => 16;
  double get driftDamping => 2.2;

  /// Slides wider than this angle are pushed back toward it (no
  /// spinning out), this strongly (1/s²).
  double get maxSlideAngle => 0.85;
  double get slideLimitPull => 14;

  /// Turning is damped a little on the ground (1/s): steadier at speed.
  double get yawDamping => 0.9;

  // ------------------------------------------------------------------ air

  /// In the air the car's tumbling dies away (1/s) and it is turned
  /// gently level (1/s²), so it lands on its wheels.
  double get airSpinDamping => 1.4;
  double get airLevelling => 5.5;

  /// On its side or roof and nearly still, it is rolled back onto its
  /// wheels this strongly (1/s²). 0: it stays there until put back on
  /// the road.
  double get selfRighting => 9;

  // ------------------------------------------------------------ the body

  /// The room under the body, metres: its floor's corners touch the
  /// ground below this.
  double get groundClearance => 0.15;

  /// The body scraping the ground: its friction.
  double get bodyFriction => 0.14;

  /// Hitting a wall: how much it bounces back (0 dead, 1 all of it) and
  /// how much it rubs (0 slides freely along it).
  double get wallBounce => 0.03;
  double get wallFriction => 0.18;

  /// Ground and walls lower than this are steps a wheel climbs (kerbs),
  /// not walls.
  double get stepHeight => 0.3;
}
