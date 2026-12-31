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

/// One body's own touch on how it drifts (see
/// [DrivingTuning.driftTouch]).
class DriftTouch {
  const DriftTouch({
    this.quick = 1,
    this.angle = 1,
    this.line = 1,
    this.flick = 0,
    this.liftOff = 1,
  });
  final double quick, angle, line, flick, liftOff;
}

/// Which drift the cars have.
enum DriftStyle {
  /// Thrown in with the handbrake and held by the driver, on the gas and
  /// the stick; it can be lost (`street_drift.dart`).
  street,

  /// Held on the button: the game keeps the angle, the stick shapes the
  /// line, and it ends with a push (`drift.dart`).
  kart,
}

/// The same cars with the kart drift.
class KartTuning extends DrivingTuning {
  const KartTuning();
  @override
  DriftStyle get driftStyle => DriftStyle.kart;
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

  /// Off the road, on ground that is neither hard nor ice, the tyres pull
  /// and brake along the car with at least this share of asphalt's grip
  /// (1: it climbs what it would on asphalt, so it is not stuck there).
  /// Sideways they keep the table's grip: loose and slidy. 0: the table
  /// both ways. A dirt track counts as road.
  double get offRoadPull => 1;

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

  // ------------------------------------------------- a slide, no drift

  /// In a slide that is no drift (a knock, grass, a spin caught) the
  /// front wheels turn this much of the slide's angle toward the way the
  /// car is really going, on their own. 0: all up to the driver.
  double get counterSteerHelp => 0.75;

  /// A slide the driver did not ask for (a wall brushed, a kerb) that
  /// opens past this angle (radians) is helped straight again.
  double get slideCaught => 0.26;

  /// Slides wider than this angle are pushed back toward it (no
  /// spinning out), this strongly (1/s²).
  double get maxSlideAngle => 0.85;
  double get slideLimitPull => 14;

  // ------------------------------------------------- which drift, street

  DriftStyle get driftStyle => DriftStyle.street;

  /// How fast the handbrake, and lifting off in a hard turn, throw the
  /// tail out (radians a second).
  double get streetThrow => 2.3;
  double get streetLift => 1.3;

  /// The stick's say over the angle: full over it opens or closes this
  /// fast (radians a second), and how soon it answers (1/s).
  double get streetSteer => 0.98;
  double get streetAnswer => 12;

  /// Where the tail stays with the stick let go, at half and at full gas
  /// (radians), by the wheels that drive; with no gas it comes straight.
  /// How strongly it is drawn there (1/s): less, more is up to the driver.
  (double, double) get streetGasRear => (0.4, 0.52);
  (double, double) get streetGasFront => (0.36, 0.24);
  (double, double) get streetGasAll => (0.38, 0.44);
  double get streetSettle => 1.45;

  /// How quickly the angle's movement follows all that (1/s): less, a
  /// heavier tail that swings on further.
  double get streetWeight => 6.5;

  /// The angle asked for is never further than this from the one the car
  /// has (radians): a heavy car answers late, but does not go on long after
  /// the driver has steered against it.
  double get streetAhead => 0.2;
  double get streetAheadMost => 0.3;

  /// The handbrake held in a slide keeps the tail this far out at least
  /// (radians) and drags the car back (m/s²).
  double get streetPull => 0.52;
  double get streetHandbrake => 3.5;

  /// Past this angle it runs away by itself, this strongly (1/s²), and
  /// past the next it is lost.
  double get streetEdge => 0.85;
  double get streetRunaway => 3.2;
  double get streetSpin => 1.2;

  /// It swings through straight into the other side when it closes at
  /// least this fast (radians a second) with the stick this far over there,
  /// and kept there.
  double get streetLinkRate => 0.12;
  double get streetLinkStick => 0.5;

  /// Closed to this angle (radians) and not steered across, it is over.
  double get streetEnd => 0.13;

  /// How hard it turns, in g: with no angle, more by the sine of the angle,
  /// by the stick (so it aims the car too, and turns in at once), and at
  /// most.
  double get streetLine => 0.55;
  double get streetLineDeep => 0.95;
  double get streetLineStick => 0.34;
  double get streetLineMost => 1.25;

  /// The most speed the gas gains in a slide (m/s²): a shallow one is
  /// still quick, a deep one costs speed ([driftScrub]).
  double get streetGain => 1.6;

  // ---------------------------------------------- the drift: its shape

  /// The button starts a drift faster than [driftMinSpeed] (m/s) with
  /// the stick over by [driftStick]; it ends by itself under
  /// [driftEndSpeed].
  double get driftMinSpeed => 7.5;
  double get driftStick => 0.3;

  /// A thumb still on its way over when the button goes down: the stick
  /// may cross to the other side this long (seconds) and the drift goes
  /// there. After that the side is set.
  double get driftSideSet => 0.2;

  /// Linked from one side straight into the other, the car has this long
  /// (seconds) to swing across.
  double get driftLinks => 0.9;
  double get driftEndSpeed => 5;

  /// How far the tail hangs out (radians between where the car points
  /// and where it goes) with the stick away from the turn, let go, and
  /// into the turn. Further apart: the stick changes the angle more.
  double get driftWide => 0.23;
  double get driftMiddle => 0.42;
  double get driftTight => 0.63;

  /// How hard it turns for each, in g: the radius is speed² / (g x
  /// this). About 0.9 is what a car corners at gripping, so a tight
  /// drift takes a corner a gripping car would, and a wide one runs out
  /// over twice as far. This is the "stick shapes the line" dial.
  double get lineWide => 0.4;
  double get lineMiddle => 0.7;
  double get lineTight => 1.06;

  /// The brake in a drift: how much tighter (g) and deeper (radians) it
  /// makes it, and how much it slows it (m/s²).
  double get lineBrake => 0.1;
  double get driftBrakeAngle => 0.07;
  double get driftBrake => 5;

  /// The gas in a drift: on the full pedal against half, how much
  /// further out a rear-driven tail goes, and how much a front-driven
  /// car pulls itself straighter (radians). A 4x4 keeps its angle.
  double get driftGasRear => 0.08;
  double get driftGasFront => 0.07;

  /// Speed in a drift: sliding takes [driftScrub] g times the sine of
  /// the angle; the gas gives [driftGas] of what the engine has; the two
  /// together never gain more than [driftGain] m/s², so on the gas a
  /// drift holds the speed it came in with, and with less it slows.
  double get driftScrub => 0.5;
  double get driftGas => 0.62;
  double get driftGain => 0.6;

  // --------------------------------------------- the drift: its movement

  /// How quickly the tail goes toward the angle asked for (1/s), how
  /// quickly the car's turning follows that (1/s; near the first number
  /// it swings past and comes back, far over it it stops dead), and the
  /// hardest it is swung (radians/s²).
  double get driftSwing => 5.2;
  double get driftSettle => 10.5;

  /// How much later a slow car settles than it swings (a power of how
  /// quick it is): heavy tails swing past and come back.
  double get driftHeavySettle => 1.5;
  double get driftSwingMost => 17;

  /// How quickly the car answers the stick in a drift (1/s).
  double get driftAnswer => 7;

  /// How quickly the tyres let go into a drift and grip again after it
  /// (1/s; a quick car's sooner).
  double get driftBreakAway => 7;
  double get driftGripBack => 3.6;

  /// Coming straight after a drift: how much quicker than a drift's own
  /// swing.
  double get driftStraighten => 1.5;

  /// The rear wheels lock for this long as the button throws the tail
  /// out; held with the stick straight it is a plain handbrake after
  /// [handbrakeDelay] seconds.
  double get driftPull => 0.16;
  double get handbrakeDelay => 0.22;

  /// The weight thrown over as the tail breaks away (radians a second of
  /// lean): it leans, comes back and settles. 0: none.
  double get driftWeightShift => 0.4;

  /// In a drift the front wheels point the way the car is going, plus
  /// this much of the stick (radians).
  double get driftSteer => 0.17;

  /// Further round than this (radians) the car is lost and spins.
  double get spinAngle => 1.05;

  /// A drift is over when its angle has closed to this (radians), when
  /// the car has been in the air this long (seconds), or when it hits a
  /// wall harder than this (m/s).
  double get driftLeastAngle => 0.09;
  double get driftAirTime => 0.3;
  double get driftKnock => 2;

  // ------------------------------------------------ without the button

  /// The tail steps out when, over [liftOffSpeed] m/s with the stick
  /// past [liftOffStick], the car has cornered at over [liftOffPull] of
  /// its grip for [liftOffTurn] seconds and the gas is let go or the
  /// brake pressed for [liftOffDelay] (once, until the gas is pressed
  /// again). It goes [liftOffAngle] out
  /// (radians), and with no gas is back by itself in [liftOffLasts]
  /// seconds.
  double get liftOffSpeed => 12.5;
  double get liftOffStick => 0.6;
  double get liftOffPull => 0.58;
  double get liftOffTurn => 0.25;
  double get liftOffDelay => 0.07;
  double get liftOffAngle => 0.36;
  double get liftOffLasts => 1.5;

  /// The gas flat down with the stick into such a slide pushes a
  /// rear-driven tail further and further (radians a second): this is
  /// how it is lost.
  double get powerOver => 0.3;

  /// How hard such a slide turns, in g, and how much the stick changes
  /// it.
  double get lineSlide => 0.68;
  double get lineSlideStick => 0.2;

  // ------------------------------------------------- the push at its end

  /// Let go cleanly, a drift pushes the car along: nothing before it has
  /// built for [pushAfter] seconds, all of it at [pushFull] (seconds at
  /// the car's middle angle; deeper builds quicker). The full push is
  /// [pushStrength] m/s² for about [pushTime] seconds: some 10 km/h.
  double get pushAfter => 0.5;
  double get pushFull => 2.3;
  double get pushStrength => 4.6;
  double get pushTime => 0.8;

  // ------------------------------------------ each car's own way with it

  /// The rules that turn a car's exported numbers into how it drifts,
  /// against a car of [driftReferenceMass] kg with its weight
  /// [driftReferenceHeight] m up. Heavier and taller swing and settle
  /// slower (the powers [driftWeightLag], [driftHeightLag]).
  double get driftReferenceMass => 780;
  double get driftReferenceHeight => 0.5;
  double get driftWeightLag => 1.7;
  double get driftHeightLag => 0.7;

  /// Weight behind the middle hangs the tail out further (times this,
  /// for its share past half). Front-driven and four-wheel-driven cars
  /// drift shallower.
  double get driftTailHeavy => 0.6;
  double get driftFrontDriven => 0.95;
  double get driftAllDriven => 0.82;

  /// The same for how readily the tail steps out without the button.
  double get liftOffTailHeavy => 1.5;

  /// What a flick is: the stick thrown further than where it was
  /// [flickTime] seconds ago (all of it at 1 / [flickReach]); lifting the
  /// gas counts for [flickLift] of one. A car that needs a flick and does
  /// not get one takes [flickLag] seconds to come round.
  double get flickTime => 0.16;
  double get flickReach => 1.1;
  double get flickLift => 0.6;
  double get flickLag => 1.5;

  /// What a car's exported numbers cannot tell (the exports give every
  /// car the same engine, length and springs), by its body: small
  /// corrections on what the numbers say, 1 (or 0 for `flick`) where
  /// they are right already. An unknown body has none.
  ///  * `quick`: how quickly it swings. `angle`: how far. `line`: how
  ///    tight. `liftOff`: how readily the tail steps out by itself.
  ///  * `flick`: how much it wants throwing in.
  DriftTouch driftTouch(String body) => switch (body) {
    // Nose-heavy and front-driven: wants a flick; then lively and tight,
    // and quick to step out when the gas is let go.
    'hotHatch' => const DriftTouch(
      quick: 1.12,
      line: 1.14,
      flick: 0.85,
      liftOff: 1.25,
    ),
    // Nothing in the bed: the tail goes the furthest of all, and takes
    // its time going and coming back.
    'keiTruck' => const DriftTouch(
      quick: 0.9,
      angle: 1.24,
      line: 0.9,
      liftOff: 1.1,
    ),
    // A heavy box: the slowest swing and the widest line.
    'keiVan' => const DriftTouch(quick: 0.88, angle: 0.96, line: 0.79),
    // The nimbler of the vans: its weight further back brings it round
    // sooner.
    'microVan' => const DriftTouch(quick: 1.06, angle: 0.98, line: 0.84),
    // Front-driven and tall: leans on its nose, hardly any angle, wide.
    'tallWagon' => const DriftTouch(angle: 0.84, flick: 0.45, line: 0.84),
    // The nimblest: quick, neat, the tightest line.
    'roadster' => const DriftTouch(quick: 1.08, angle: 0.94, line: 1.2),
    // Its near twin in numbers: a big, showy angle on a longer line.
    'gullwingCoupe' => const DriftTouch(quick: 0.95, angle: 1.2),
    // The engine behind the rear axle: a pendulum, out in a snap.
    'retroCoupe' => const DriftTouch(
      quick: 1.2,
      angle: 0.94,
      line: 0.92,
      liftOff: 1.3,
    ),
    // Four driven wheels: never far out, a tidy line, hard to upset.
    'kei4x4' => const DriftTouch(
      quick: 1.3,
      angle: 0.88,
      line: 1.12,
      liftOff: 0.6,
    ),
    _ => const DriftTouch(),
  };

  // --------------------------------------------------------------- turning

  /// Turning is damped a little on the ground (1/s): steadier at speed.
  double get yawDamping => 1.6;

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
  double get wallFriction => 0.19;

  /// How round the body's corners are against walls, metres (the bodies'
  /// own: 0.17, the Kei 4x4's, to 0.4).
  double get wallCorner => 0.2;

  /// They count while the car stands at least this upright (1: level).
  double get wallCornerUpright => 0.8;

  /// How tough guardrails, bridge walls, concrete and fences are, of what
  /// the export says each takes (1: as exported; 2: a hit must be twice as
  /// fast; endless: nothing ever breaks).
  double get railToughness => 1;

  /// The weight of car (kg) the export's speeds are for: a lighter one must
  /// hit faster, a heavier one goes through slower (by the energy).
  double get railCarKg => 850;

  /// What breaking through takes out of the car, as a share of the speed
  /// that section takes to break: 0 nothing.
  double get railCost => 0.6;

  /// Ground and walls lower than this are steps a wheel climbs (kerbs),
  /// not walls.
  double get stepHeight => 0.3;
}
