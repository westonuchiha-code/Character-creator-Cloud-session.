/// EVERY number that sets how the game feels, in one place. Change one
/// here and nothing else needs changing. Metres, seconds, radians.
/// (Where they come from: PLAN.md, "Movement numbers".)
library;

class Tuning {
  const Tuning({
    this.radius = 0.36,
    this.height = 1.55,
    this.walkSpeed = 2.6,
    this.runSpeed = 5.5,
    this.speedUp = 27,
    this.slowDown = 23,
    this.airSteer = 13,
    this.turnRate = 14,
    this.jumpSpeed = 7.2,
    this.gravity = 13.6,
    this.fallFaster = 1.25,
    this.shortHop = 0.5,
    this.fastestFall = 14,
    this.edgeGrace = 0.10,
    this.earlyPress = 0.12,
    this.stepUp = 0.4,
    this.airStepUp = 0.25,
    this.steepest = 0.72,
    this.slideSpeed = 5,
    this.edgeStand = 0.14,
    this.fallenWait = 0.45,
    this.cameraBack = 3.6,
    this.cameraAim = 1.4,
    this.cameraPitch = -0.26,
    this.cameraFov = 58,
    this.lookSpeed = 2.7,
    this.cameraRise = 4.5,
    this.cameraDropBelow = 0.6,
    this.cameraJumpRoom = 0.7,
    this.hatTip = 2.1,
    this.cameraOut = 3,
    this.cameraBehindTime = 0.22,
    this.sprintSpeed = 5.5,
    this.sprintIn = 1.6,
    this.sprintTurnCost = 0,
    this.sprintFov = 0,
    this.sprintBack = 0,
    this.stumbleTime = 0.5,
    this.stumbleKeeps = 0.3,
    this.stumbleShove = 2.2,
    this.fallShown = 1.45,
    this.fallRate = 1,
    this.getUpRate = 1,
    this.cameraFollow = 0,
    this.cameraWait = 1.2,
  });

  /// Late for Class, since its feel was gone over: she builds up to a
  /// sprint and the view stretches with it, the jump is quick and
  /// springy (1.45 m up, 0.62 s in the air; the fences are 1.13 m), a
  /// car's fall is got up from sooner, and the camera eases round behind
  /// her. `Tuning()` itself is what there was before, and the yard's.
  static const late = Tuning(
    runSpeed: 5.0,
    sprintSpeed: 7.2,
    sprintIn: 1.6,
    sprintTurnCost: 5,
    sprintFov: 9,
    sprintBack: 0.6,
    slowDown: 30,
    jumpSpeed: 8.7,
    gravity: 26,
    fallFaster: 1.35,
    fastestFall: 18,
    edgeGrace: 0.12,
    earlyPress: 0.15,
    fallShown: 1.3,
    fallRate: 1.4,
    getUpRate: 1.9,
    cameraFollow: 1.5,
  );

  // --- Her size ---
  /// How wide (from the middle) and how tall she is to walls.
  final double radius, height;

  // --- On the ground ---
  /// A stick pushed a little walks, all the way runs (metres a second).
  final double walkSpeed, runSpeed;

  /// How quickly she gets going, stops, and steers in the air (metres a
  /// second, each second). Higher is snappier.
  final double speedUp, slowDown, airSteer;

  /// How quickly her body turns to where she is going.
  final double turnRate;

  // --- The jump ---
  /// How hard she pushes off, how hard she is pulled down, and how much
  /// harder once she is falling. Together: 1.9 m up, 1.0 s in the air
  /// (in [late]: 1.45 m and 0.62 s).
  final double jumpSpeed, gravity, fallFaster;

  /// Letting go of the button early keeps this much of the rise.
  final double shortHop;
  final double fastestFall;

  /// A jump still counts this long after running off an edge, and this
  /// long before landing.
  final double edgeGrace, earlyPress;

  // --- Ground and edges ---
  /// The highest thing she steps onto, walking and out of the air.
  final double stepUp, airStepUp;

  /// The steepest ground she stands on: how much its face points up
  /// (0.72: about 44 degrees). Steeper, she slides, this fast.
  final double steepest, slideSpeed;

  /// How far her middle may be over an edge before she falls.
  final double edgeStand;

  /// How long after a fall into a pit she is put back.
  final double fallenWait;

  // --- The camera ---
  /// How far behind her, how high on her it looks, and how far down it
  /// tilts to begin with; the view's height in degrees.
  final double cameraBack, cameraAim, cameraPitch, cameraFov;

  /// How fast the player turns it (all the way on the stick).
  final double lookSpeed;

  /// How quickly it follows her up to higher ground. It does not follow
  /// a hop: only below the ground she left by more than
  /// [cameraDropBelow], or above it by more than [cameraJumpRoom] (the
  /// top of a full jump, so her head stays in the picture).
  final double cameraRise, cameraDropBelow, cameraJumpRoom;

  /// How high her hat reaches, arms and all, over her feet.
  final double hatTip;

  /// How quickly it moves back out after something was in its way.
  final double cameraOut;

  /// How long it takes to swing behind her when asked.
  final double cameraBehindTime;

  // --- The sprint ---
  /// Held all the way, the stick takes her from [runSpeed] up to this
  /// over [sprintIn] seconds of steady running (the same as [runSpeed]:
  /// no sprint).
  final double sprintSpeed, sprintIn;

  /// How much of the build-up a turn costs: all of it for each
  /// 1/[sprintTurnCost] s spent running square across the way she is
  /// asked (0: none).
  final double sprintTurnCost;

  /// How much wider the view gets (degrees) and how much further back
  /// the camera goes (metres) at the full sprint.
  final double sprintFov, sprintBack;

  // --- Knocks ---
  /// A small knock: how long she stumbles, how much of her speed she
  /// keeps, and how fast it shoves her away.
  final double stumbleTime, stumbleKeeps, stumbleShove;

  /// The big fall: how much of the fall's move is played, and how much
  /// faster than made the fall and the getting up are.
  final double fallShown, fallRate, getUpRate;

  // --- The camera by itself ---
  /// How fast it eases round behind where she runs, at most (radians a
  /// second; 0: it never turns by itself), and how long it waits after
  /// the player last turned it.
  final double cameraFollow, cameraWait;

  /// The top of a full jump, and its time in the air on level ground.
  double get jumpHeight => jumpSpeed * jumpSpeed / (2 * gravity);
}
