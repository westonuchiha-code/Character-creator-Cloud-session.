// The effect description. Plain data with JSON round-trip, so a game can
// rebuild an exported effect as real particles in its own engine.
//
// Space: a flat 2D plane facing the camera (a billboard), in metres.
// +x is right, +y is up, the origin is the effect's pivot. Angles are in
// degrees, 0 = right, 90 = up. Times are in seconds.

import 'dart:math' as math;

import 'anchors.dart';
import 'endings.dart';
import 'light.dart';
import 'reveal.dart';
import 'room.dart';

/// Where new particles appear, relative to the effect origin.
enum EmitterShape {
  /// Everything starts at the origin.
  point,

  /// Anywhere inside a circle of [Emitter.radius].
  circle,

  /// On the edge of a circle of [Emitter.radius].
  ring,

  /// Anywhere in a [Emitter.width] x [Emitter.height] box centred on the
  /// origin (height 0 makes it a horizontal line).
  box,
}

/// The sprite each particle is drawn with. All are drawn in code.
enum SpriteShape {
  /// Hard-edged round dot.
  dot,

  /// Four-armed twinkle (a plus sign with a bright core); spins.
  star,

  /// Line stretched along the particle's motion, bright head, fading tail.
  streak,

  /// Soft round puff with a slightly lumpy edge; spins.
  puff,

  /// Thin hollow circle.
  ring,

  /// Fat cloud: a cluster of round lobes, lit from above (bright core,
  /// grey shaded undersides). Rolls with spin; lighting stays fixed.
  billow,

  /// Smoke ring: a thick shaded doughnut.
  torus,

  /// Flame tongue: teardrop with a bright core, tip along its motion.
  flame,

  /// Crystal shard: faceted kite, tip along its motion.
  shard,

  /// Jagged lightning bolt hanging up from the origin (length = 2 x size).
  bolt,

  /// Rock chunk: lumpy faceted polygon, lit from the upper left; spins.
  rock,

  /// Feather: curved spine with a tapered vane; spins slowly.
  feather,

  /// Arrow (chevron plus shaft), tip along its motion.
  arrow,

  /// Coin: tumbling disc with a rim (squashes as it flips; spin = flip).
  coin,

  /// Woodblock wave/flame curl: a hooked crescent tapering to a claw tip,
  /// dark body with a bright rim; the hook leads along its motion.
  crest,

  /// Hexagon: faint fill with a bright outline; spins.
  hex,

  /// Chunky solid arrow (filled head and shaft, dark rim), tip along its
  /// motion.
  bigArrow,

  /// Chunky letter Z (the sleep emote), upright with a gentle sway.
  letterZ,

  /// Electric arc: a short thin jagged crackle centred on the particle,
  /// along its motion (each particle jags its own way).
  zap,

  /// Drop of water: round, its tail pointing back along its motion, with a
  /// pale rim and a glint.
  drop,

  /// Hard square, upright whatever its spin (a pixel, a tile).
  square,

  /// Pen scribble: a zigzag of thin strokes, each particle its own.
  scrawl,

  /// Grasping hand: a palm and four long fingers reaching along its
  /// motion, a thumb to one side.
  hand,

  /// Moth: two wings either side of a thin body, upright; its spin is
  /// its wing beat.
  moth,

  /// Card: an upright oblong with a rim that tumbles about its own
  /// upright axis (spin = flip), leaning a little.
  card,

  /// Thread: a thin wavy line trailing back along its motion, waving
  /// wider towards its loose end.
  thread,

  /// Drip: a run hanging straight down from the particle (1.4 x its
  /// size long) with a bead at its end.
  drip,

  /// Crack: thin jagged lines branching out from the particle to its
  /// size, each particle its own.
  crack,

  /// Eye: a level almond with an iris and a pupil; its spin is its
  /// blinking.
  eye,

  /// Cog: a toothed wheel with a hole; spins.
  cog,

  /// Cobweb: spokes and sagging rings of thin line.
  web,

  /// Spiral: a thin line winding out from the middle; spins.
  spiral,

  /// Level bar, upright whatever its spin: as long as its size, thin (a
  /// line of static, a strip of tape).
  bar,

  /// Blot: a splat with uneven lobes and loose drops round it.
  blot,

  /// Made-up sign: a few strokes of a square grid, upright, each particle
  /// its own.
  sign,

  /// Soap bubble: a thin round line, all but clear inside, with a glint.
  bubble,
}

/// How a frame is meant to be composited in the game.
enum BlendMode {
  /// Colours add up (glows, sparks, magic). In the PNG the alpha channel
  /// holds the brightness, so it also looks right with plain alpha blending
  /// over dark scenes; use additive blending for the real look.
  additive,

  /// Normal transparency (smoke, dust).
  alpha,
}

/// One key of a curve over a particle's life: [t] goes 0 (born) .. 1 (dies).
class Key<T> {
  final double t;
  final T value;
  const Key(this.t, this.value);
}

/// One particle emitter. An effect can stack several.
class Emitter {
  final EmitterShape shape;
  final double radius, width, height;

  /// Particles all born at [burstAt].
  final int burst;
  final double burstAt;

  /// Particles per second, spread evenly over the effect's duration.
  final double rate;

  final double lifeMin, lifeMax;
  final double speedMin, speedMax;

  /// Launch direction and the total spread around it, in degrees.
  final double direction, spread;

  /// Launch away from the origin instead of along [direction].
  final bool outward;

  /// Acceleration on y in m/s^2 (negative falls, positive rises).
  final double gravity;

  /// Velocity loss per second (0 = none; 5 = stops almost at once).
  final double drag;

  final SpriteShape sprite;

  /// Sprite radius in metres over life (for [SpriteShape.streak]: length).
  final List<Key<double>> size;

  /// Random size scale per particle: 0.3 = each one is 70%..100% size.
  final double sizeJitter;

  /// Colour over life, 0xAARRGGBB.
  final List<Key<int>> colour;

  /// Spin speed range in degrees per second (random sign).
  final double spinMin, spinMax;

  /// Brightness flicker: [twinkle] 0..1 depth at [twinkleHz].
  final double twinkle, twinkleHz;

  /// Keeps its own colours when the effect is recoloured
  /// ([VfxEffect.tint] leaves it alone, but for its opacity): a white-hot
  /// core inside a coloured glow.
  final bool ownColour;

  /// The tint this emitter's colours were chosen for: a flame's yellow
  /// heart inside an orange tint, a red cloud. Under that very tint they
  /// show as they are; under any other each is turned to the new colour,
  /// keeping its own light and how strong it was, so a blue fire is blue
  /// all through and its hottest part stays the palest. Null = the
  /// colours are white and grey, simply multiplied by the tint. Not used
  /// with [ownColour].
  final int? homeTint;

  /// Stretch along the motion: the sprite is (1 + stretch * speed m/s)
  /// times longer along its velocity (fast streams, jets).
  final double stretch;

  /// Swirl: each particle also circles with a radius growing to [curl]
  /// metres at [curlHz] turns per second (curling tendrils).
  final double curl, curlHz;

  /// Trail: also draws [trail] older copies [trailGap] seconds apart along
  /// the path, smaller and fainter (wisps).
  final int trail;
  final double trailGap;

  /// Emit the [rate] particles only during the first [emitFor] seconds
  /// (0 = the whole effect).
  final double emitFor;

  /// Moving source: the spawn point circles with radius [orbit] metres at
  /// [orbitHz] turns per second (starting at the origin) while sliding
  /// right at [drift] m/s. Slow particles then hold the path in the air
  /// (smoke-trick ropes and loops).
  final double orbit, orbitHz, drift;

  /// Shifts the whole emitter (spawn point) by this many metres.
  final double offsetX, offsetY;

  /// For [EmitterShape.circle] and [EmitterShape.ring]: squashes the
  /// spawn area's height to this fraction (0 = round), so a circle lies
  /// on the ground as a game camera sees it (0.3 = an ellipse 30% as
  /// tall as it is wide).
  final double flatten;

  /// Vortex: each particle also circles round the pivot's upright axis,
  /// [swirl] metres out at birth and [swirlEnd] times that when it dies
  /// (below 1 it is drawn in), at [swirlHz] turns a second, all the same
  /// way. Seen side on the circle is an ellipse [swirlTilt] as tall as it
  /// is wide (a whirl lying on the ground as a game camera sees it). The
  /// particle's start on the circle is random.
  final double swirl, swirlHz, swirlTilt, swirlEnd;

  const Emitter({
    this.shape = EmitterShape.point,
    this.radius = 0,
    this.width = 0,
    this.height = 0,
    this.burst = 0,
    this.burstAt = 0,
    this.rate = 0,
    this.lifeMin = 1,
    this.lifeMax = 1,
    this.speedMin = 0,
    this.speedMax = 0,
    this.direction = 90,
    this.spread = 0,
    this.outward = false,
    this.gravity = 0,
    this.drag = 0,
    this.sprite = SpriteShape.dot,
    this.size = const [Key(0, 0.05)],
    this.sizeJitter = 0,
    this.colour = const [Key(0, 0xFFFFFFFF)],
    this.spinMin = 0,
    this.spinMax = 0,
    this.twinkle = 0,
    this.twinkleHz = 0,
    this.ownColour = false,
    this.homeTint,
    this.stretch = 0,
    this.curl = 0,
    this.curlHz = 0,
    this.trail = 0,
    this.trailGap = 0,
    this.emitFor = 0,
    this.orbit = 0,
    this.orbitHz = 0,
    this.drift = 0,
    this.offsetX = 0,
    this.offsetY = 0,
    this.flatten = 0,
    this.swirl = 0,
    this.swirlHz = 0,
    this.swirlTilt = 0.3,
    this.swirlEnd = 1,
  });

  /// The same emitter [k] times as big in every direction, in the same
  /// time (hit_sizes.dart).
  Emitter scaled(double k) => Emitter(
    shape: shape,
    radius: radius * k,
    width: width * k,
    height: height * k,
    burst: burst,
    burstAt: burstAt,
    rate: rate,
    lifeMin: lifeMin,
    lifeMax: lifeMax,
    speedMin: speedMin * k,
    speedMax: speedMax * k,
    direction: direction,
    spread: spread,
    outward: outward,
    gravity: gravity * k,
    drag: drag,
    sprite: sprite,
    size: [for (final s in size) Key(s.t, s.value * k)],
    sizeJitter: sizeJitter,
    colour: colour,
    spinMin: spinMin,
    spinMax: spinMax,
    twinkle: twinkle,
    twinkleHz: twinkleHz,
    ownColour: ownColour,
    homeTint: homeTint,
    // (Longer by its speed, which is [k] times as fast.)
    stretch: stretch / k,
    curl: curl * k,
    curlHz: curlHz,
    trail: trail,
    trailGap: trailGap,
    emitFor: emitFor,
    orbit: orbit * k,
    orbitHz: orbitHz,
    drift: drift * k,
    offsetX: offsetX * k,
    offsetY: offsetY * k,
    flatten: flatten,
    swirl: swirl * k,
    swirlHz: swirlHz,
    swirlTilt: swirlTilt,
    swirlEnd: swirlEnd,
  );

  double sizeAt(double t) => _curve(size, t, (a, b, f) => a + (b - a) * f);
  int colourAt(double t) => _curve(colour, t, _lerpArgb);

  Map<String, Object?> toJson() => {
    'shape': shape.name,
    'radius': radius,
    'width': width,
    'height': height,
    'burst': burst,
    'burstAt': burstAt,
    'rate': rate,
    'life': [lifeMin, lifeMax],
    'speed': [speedMin, speedMax],
    'direction': direction,
    'spread': spread,
    'outward': outward,
    'gravity': gravity,
    'drag': drag,
    'sprite': sprite.name,
    'size': [
      for (final k in size) [k.t, k.value],
    ],
    'sizeJitter': sizeJitter,
    'colour': [
      for (final k in colour) [k.t, argbHex(k.value)],
    ],
    'spin': [spinMin, spinMax],
    'twinkle': twinkle,
    'twinkleHz': twinkleHz,
    if (ownColour) 'ownColour': true,
    if (homeTint != null) 'homeTint': argbHex(homeTint!),
    if (stretch != 0) 'stretch': stretch,
    if (curl != 0) 'curl': [curl, curlHz],
    if (trail != 0) 'trail': [trail, trailGap],
    if (emitFor != 0) 'emitFor': emitFor,
    if (orbit != 0 || drift != 0) 'orbit': [orbit, orbitHz, drift],
    if (offsetX != 0 || offsetY != 0) 'offset': [offsetX, offsetY],
    if (flatten != 0) 'flatten': flatten,
    if (swirl != 0) 'swirl': [swirl, swirlHz, swirlTilt, swirlEnd],
  };

  factory Emitter.fromJson(Map<String, Object?> j) {
    List<num> pair(String k) => (j[k] as List).cast<num>();
    double d(String k) => (j[k] as num? ?? 0).toDouble();
    return Emitter(
      shape: EmitterShape.values.byName(j['shape'] as String),
      radius: d('radius'),
      width: d('width'),
      height: d('height'),
      burst: (j['burst'] as num? ?? 0).toInt(),
      burstAt: d('burstAt'),
      rate: d('rate'),
      lifeMin: pair('life')[0].toDouble(),
      lifeMax: pair('life')[1].toDouble(),
      speedMin: pair('speed')[0].toDouble(),
      speedMax: pair('speed')[1].toDouble(),
      direction: d('direction'),
      spread: d('spread'),
      outward: j['outward'] as bool? ?? false,
      gravity: d('gravity'),
      drag: d('drag'),
      sprite: SpriteShape.values.byName(j['sprite'] as String),
      size: [
        for (final k in (j['size'] as List).cast<List>())
          Key((k[0] as num).toDouble(), (k[1] as num).toDouble()),
      ],
      sizeJitter: d('sizeJitter'),
      colour: [
        for (final k in (j['colour'] as List).cast<List>())
          Key((k[0] as num).toDouble(), parseArgbHex(k[1] as String)),
      ],
      spinMin: pair('spin')[0].toDouble(),
      spinMax: pair('spin')[1].toDouble(),
      twinkle: d('twinkle'),
      twinkleHz: d('twinkleHz'),
      ownColour: j['ownColour'] as bool? ?? false,
      homeTint: j['homeTint'] == null
          ? null
          : parseArgbHex(j['homeTint'] as String),
      stretch: d('stretch'),
      curl: j['curl'] == null ? 0 : pair('curl')[0].toDouble(),
      curlHz: j['curl'] == null ? 0 : pair('curl')[1].toDouble(),
      trail: j['trail'] == null ? 0 : pair('trail')[0].toInt(),
      trailGap: j['trail'] == null ? 0 : pair('trail')[1].toDouble(),
      emitFor: d('emitFor'),
      orbit: j['orbit'] == null ? 0 : pair('orbit')[0].toDouble(),
      orbitHz: j['orbit'] == null ? 0 : pair('orbit')[1].toDouble(),
      drift: j['orbit'] == null ? 0 : pair('orbit')[2].toDouble(),
      offsetX: j['offset'] == null ? 0 : pair('offset')[0].toDouble(),
      offsetY: j['offset'] == null ? 0 : pair('offset')[1].toDouble(),
      flatten: d('flatten'),
      swirl: j['swirl'] == null ? 0 : pair('swirl')[0].toDouble(),
      swirlHz: j['swirl'] == null ? 0 : pair('swirl')[1].toDouble(),
      swirlTilt: j['swirl'] == null ? 0.3 : pair('swirl')[2].toDouble(),
      swirlEnd: j['swirl'] == null ? 1 : pair('swirl')[3].toDouble(),
    );
  }
}

/// A whole effect: one or more emitters plus how it is framed and played.
class VfxEffect {
  /// File-safe id, e.g. `heal_sparkles`.
  final String name;

  /// Flipbook length and speed. The effect lasts [frames] / [fps] seconds.
  /// [frames] is the authored length ([ownFrames]) and the [ending].
  int get frames => ownFrames + ending;

  /// The authored frames, the ones particles are given off in.
  final int ownFrames;
  final double fps;

  /// Frames added to a one-shot after its [ownFrames] so that what is
  /// still on screen finishes instead of vanishing (endings.dart). Null =
  /// looked up by name in [vfxEndings].
  final int? endingFrames;

  /// [endingFrames], or the ones listed for this effect's name (most
  /// need none; loops have none).
  int get ending => loop ? 0 : endingFrames ?? vfxEndings[name] ?? 0;

  /// Looping effects repeat seamlessly (particles from the previous cycle
  /// are still alive at the start); one-shots start empty.
  final bool loop;

  final BlendMode blend;

  /// How many metres the square frame covers; also the suggested billboard
  /// size in the game.
  final double billboardMetres;

  /// Where the origin sits in the frame, 0..1 (0,0 = top-left).
  final double pivotX, pivotY;

  /// Chunky look: the frame is drawn at 1/[pixelScale] resolution, then
  /// scaled up with hard pixels.
  final int pixelScale;

  /// A clean look: every pixel is the average of [smoothSamples] x
  /// [smoothSamples] finer ones, so edges are smooth, and colours are not
  /// cut down to 15 bits. For an effect drawn at full resolution
  /// ([pixelScale] 1) in solid shapes (dots, shards, rocks...): sprites
  /// one pixel thin (streaks, stars) and [edge] come out finer still.
  final bool smooth;

  /// Ordered (Bayer) dithering of transparency, PS1 style.
  final bool dither;

  /// Alpha steps the dither works between (more = smoother haze).
  final int ditherLevels;

  /// A dark outline, 0 (none) .. 1 (solid), one low-res pixel wide: round
  /// the whole shape, and round each hard sprite (flame, shard, bolt,
  /// rock, dot, star) where it stands in front of its own cloud. It is
  /// each part's own colour darkened, so a pale effect still reads on a
  /// bright scene. Only [BlendMode.alpha]; voxels have no outline.
  final double edge;

  /// Random seed: the same seed always gives the same frames.
  final int seed;

  final List<Emitter> emitters;

  /// Colour multiplied into every particle (0xAARRGGBB; white = as
  /// authored). Shaded sprites keep a whiter core, like lit smoke.
  final int tint;

  /// Which way the effect points as authored, in degrees (0 = right). Set
  /// for aimed effects (jets): rotate the billboard about the pivot by
  /// (wanted direction - aimDegrees). Null = not aimed.
  final double? aimDegrees;

  /// Where on a character the pivot belongs: `mouth`, `castPoint`, `feet`,
  /// `hips`, `chest`, `head` or `hand`. Null = looked up by name in [vfxAnchors].
  final String? anchor;

  /// For jets that travel to a target (the `_cast` effects): how far the
  /// front reaches from the pivot, and how long it takes to get there.
  /// A game starts the impact [travelSeconds] after the cast.
  final double? reachMetres, travelSeconds;

  /// For effects a model appears out of (a summon's cloud): when and how
  /// the model materialises while the effect plays ([Reveal]). Null for
  /// every other effect.
  final Reveal? reveal;

  /// Weather that covers an area (rain, snow): the frame is one tile of
  /// it. Particles wrap round the frame's edges (and, in voxels, round a
  /// cube of [billboardMetres] a side), every particle lives exactly one
  /// loop, and its travel over the loop is rounded to whole tiles, so
  /// frames laid side by side and stacked meet without seams and the loop
  /// has no seam either. Drag and gravity are not used.
  final bool tile;

  /// The room its exported frame leaves round the drawing (room.dart).
  /// Null = looked up by name in [vfxRooms].
  final FrameRoom? room;

  /// With [tile]: a strip lying on the ground (splashes under rain), not
  /// a volume. Only the sideways wraps hold (x; x and z in voxels): it is
  /// laid once at ground level, not stacked. Its particles move and live
  /// as in any loop (each lives at most two loops).
  final bool strip;

  /// Weather that covers a volume: [tile] and not [strip].
  bool get tileVolume => tile && !strip;

  /// It lies on the ground, not upright facing the camera: the frame is
  /// seen from straight above (its right along +x, its up away along -z)
  /// and is laid down flat at the pivot. What stands on the ground hides
  /// it, as it hides the ground.
  final bool flat;

  /// The side of its drawing in pixels, for one of a hit's sizes
  /// (hit_sizes.dart). Null: what [drawnFrameSize] says.
  final int? drawnPixels;

  /// How many low-res pixels a thin line in it (a star's arm, a streak)
  /// is wide, over what it is as made: a drawing with more pixels keeps
  /// its weight.
  final double line;

  const VfxEffect({
    required this.name,
    required this.emitters,
    int frames = 12,
    this.endingFrames,
    this.fps = 12,
    this.loop = false,
    this.blend = BlendMode.additive,
    this.billboardMetres = 1,
    this.pivotX = 0.5,
    this.pivotY = 0.5,
    this.pixelScale = 2,
    this.smooth = false,
    this.dither = false,
    this.ditherLevels = 4,
    this.edge = 0,
    this.seed = 1,
    this.tint = 0xFFFFFFFF,
    this.aimDegrees,
    this.anchor,
    this.reachMetres,
    this.travelSeconds,
    this.reveal,
    this.room,
    this.tile = false,
    this.strip = false,
    this.flat = false,
    this.drawnPixels,
    this.line = 1,
  }) : assert(!smooth || pixelScale == 1, 'smooth: at full resolution'),
       assert(!smooth || !dither, 'smooth: no dither'),
       ownFrames = frames;

  /// [room], or the one listed for this effect's name (most: none).
  FrameRoom get frameRoom => room ?? vfxRooms[name] ?? FrameRoom.none;

  /// Metres the exported frame covers (a billboard's size in a game).
  double get frameMetres =>
      billboardMetres * (frameRoom.of + frameRoom.across) / frameRoom.of;

  /// Where the origin sits in the exported frame, 0..1.
  double get framePivotX => _in(pivotX, frameRoom.left);
  double get framePivotY => _in(pivotY, frameRoom.top);

  double _in(double pivot, int before) => frameRoom.isNone
      ? pivot
      : (pivot * frameRoom.of + before) / (frameRoom.of + frameRoom.across);

  /// The frame's side in pixels when the drawing is [size] pixels square.
  int frameSizeAt(int size) {
    if (frameRoom.isNone) return size;
    final n = (size / pixelScale).ceil();
    return (n + frameRoom.cells(n).$3) * pixelScale;
  }

  /// [anchor], or the one listed for this effect's name.
  String get anchorName => anchor ?? vfxAnchors[name] ?? 'feet';

  /// The same effect recoloured; the name becomes `<name>_<suffix>`.
  VfxEffect withTint(int colour, {String? suffix}) =>
      _copy(suffix == null ? name : '${name}_$suffix', colour, edge);

  /// The same effect with this much [edge].
  VfxEffect withEdge(double edge) => _copy(name, tint, edge);

  /// The same effect [k] times as big, in the same time, drawn [pixels]
  /// square with its thin lines [line] low-res pixels wide.
  VfxEffect scaled(
    double k, {
    required String name,
    required int pixels,
    required double line,
  }) => _copy(name, tint, edge, k: k, drawnPixels: pixels, line: line);

  VfxEffect _copy(
    String name,
    int colour,
    double edge, {
    double k = 1,
    int? drawnPixels,
    double? line,
  }) => VfxEffect(
    name: name,
    emitters: k == 1 ? emitters : [for (final e in emitters) e.scaled(k)],
    frames: ownFrames,
    endingFrames: ending,
    fps: fps,
    loop: loop,
    blend: blend,
    billboardMetres: billboardMetres * k,
    pivotX: pivotX,
    pivotY: pivotY,
    pixelScale: pixelScale,
    smooth: smooth,
    dither: dither,
    ditherLevels: ditherLevels,
    edge: edge,
    seed: seed,
    tint: colour,
    aimDegrees: aimDegrees,
    anchor: anchorName,
    reachMetres: reachMetres == null ? null : reachMetres! * k,
    travelSeconds: travelSeconds,
    reveal: reveal,
    room: frameRoom.isNone ? null : frameRoom,
    tile: tile,
    strip: strip,
    flat: flat,
    drawnPixels: drawnPixels ?? this.drawnPixels,
    line: line ?? this.line,
  );

  double get duration => frames / fps;

  /// Seconds of its [ownFrames]: particles are given off in these, and
  /// after them a one-shot only ends.
  double get ownDuration => ownFrames / fps;

  /// A loop that plays on without a seam: the last frame runs into the
  /// first as any frame into the next (every particle lives at most two
  /// loops, so the frames hold exactly what the endless loop shows).
  bool get seamless =>
      loop && emitters.every((e) => tile || e.lifeMax <= 2 * duration + 1e-9);

  Map<String, Object?> toJson() => {
    'name': name,
    'frames': frames,
    if (ending > 0) 'endingFrames': ending,
    'fps': fps,
    'loop': loop,
    'blend': blend.name,
    'billboardMetres': billboardMetres,
    'pivot': [pivotX, pivotY],
    'anchor': anchorName,
    if (reachMetres != null) 'reachMetres': reachMetres,
    if (travelSeconds != null) 'travelSeconds': travelSeconds,
    'pixelScale': pixelScale,
    if (smooth) 'smooth': true,
    'dither': dither,
    if (ditherLevels != 4) 'ditherLevels': ditherLevels,
    if (edge != 0) 'edge': edge,
    'seed': seed,
    if (tint != 0xFFFFFFFF) 'tint': argbHex(tint),
    if (aimDegrees != null) 'aimDegrees': aimDegrees,
    if (reveal != null) 'reveal': reveal!.toJson(),
    if (!frameRoom.isNone) 'room': frameRoom.toJson(),
    if (tile) 'tile': true,
    if (strip) 'strip': true,
    if (flat) 'flat': true,
    if (drawnPixels != null) 'drawnPixels': drawnPixels,
    if (line != 1) 'line': line,
    'emitters': [
      for (final e in emitters)
        {...e.toJson(), ...layerLight(this, e).toJson()},
    ],
  };

  factory VfxEffect.fromJson(Map<String, Object?> j) {
    final pivot = (j['pivot'] as List).cast<num>();
    return VfxEffect(
      name: j['name'] as String,
      frames:
          (j['frames'] as num).toInt() -
          (j['endingFrames'] as num? ?? 0).toInt(),
      endingFrames: (j['endingFrames'] as num? ?? 0).toInt(),
      fps: (j['fps'] as num).toDouble(),
      loop: j['loop'] as bool,
      blend: BlendMode.values.byName(j['blend'] as String),
      billboardMetres: (j['billboardMetres'] as num).toDouble(),
      pivotX: pivot[0].toDouble(),
      pivotY: pivot[1].toDouble(),
      pixelScale: (j['pixelScale'] as num? ?? 2).toInt(),
      smooth: j['smooth'] as bool? ?? false,
      dither: j['dither'] as bool? ?? false,
      ditherLevels: (j['ditherLevels'] as num? ?? 4).toInt(),
      edge: (j['edge'] as num? ?? 0).toDouble(),
      seed: (j['seed'] as num? ?? 1).toInt(),
      tint: j['tint'] == null ? 0xFFFFFFFF : parseArgbHex(j['tint'] as String),
      aimDegrees: (j['aimDegrees'] as num?)?.toDouble(),
      anchor: j['anchor'] as String?,
      reachMetres: (j['reachMetres'] as num?)?.toDouble(),
      travelSeconds: (j['travelSeconds'] as num?)?.toDouble(),
      reveal: j['reveal'] == null
          ? null
          : Reveal.fromJson((j['reveal'] as Map).cast<String, Object?>()),
      room: j['room'] == null ? null : FrameRoom.fromJson(j['room'] as List),
      tile: j['tile'] as bool? ?? false,
      strip: j['strip'] as bool? ?? false,
      flat: j['flat'] as bool? ?? false,
      drawnPixels: (j['drawnPixels'] as num?)?.toInt(),
      line: (j['line'] as num? ?? 1).toDouble(),
      emitters: [
        for (final e in (j['emitters'] as List).cast<Map<String, Object?>>())
          Emitter.fromJson(e),
      ],
    );
  }
}

/// The colour (0..1) an emitter's [c] shows as under an effect's [tint]
/// (its red, green and blue; the opacities are not touched): see
/// [Emitter.ownColour] and [Emitter.homeTint].
(double, double, double) tinted(Emitter em, int c, int tint) {
  final r = ((c >> 16) & 0xFF) / 255, g = ((c >> 8) & 0xFF) / 255;
  final b = (c & 0xFF) / 255;
  final home = em.homeTint;
  if (em.ownColour ||
      (home != null && (home & 0xFFFFFF) == (tint & 0xFFFFFF))) {
    return (r, g, b);
  }
  final tr = ((tint >> 16) & 0xFF) / 255, tg = ((tint >> 8) & 0xFF) / 255;
  final tb = (tint & 0xFF) / 255;
  if (home == null) return (r * tr, g * tg, b * tb);
  double strength(double r, double g, double b) {
    final hi = math.max(r, math.max(g, b)), lo = math.min(r, math.min(g, b));
    return hi <= 0 ? 0 : (hi - lo) / hi;
  }

  final full = strength(
    ((home >> 16) & 0xFF) / 255,
    ((home >> 8) & 0xFF) / 255,
    (home & 0xFF) / 255,
  );
  final k = full <= 0
      ? 1.0
      : (strength(r, g, b) / full).clamp(0.0, 1.0).toDouble();
  final v = math.max(r, math.max(g, b));
  return (
    v * (1 + (tr - 1) * k),
    v * (1 + (tg - 1) * k),
    v * (1 + (tb - 1) * k),
  );
}

String argbHex(int c) =>
    '#${c.toRadixString(16).padLeft(8, '0').toUpperCase()}';

int parseArgbHex(String s) => int.parse(s.replaceFirst('#', ''), radix: 16);

int _lerpArgb(int a, int b, double f) {
  int ch(int s) {
    final x = (a >> s) & 0xFF, y = (b >> s) & 0xFF;
    return (x + (y - x) * f).round().clamp(0, 255) << s;
  }

  return ch(24) | ch(16) | ch(8) | ch(0);
}

T _curve<T>(List<Key<T>> keys, double t, T Function(T, T, double) lerp) {
  if (t <= keys.first.t) return keys.first.value;
  for (var i = 1; i < keys.length; i++) {
    final b = keys[i];
    if (t <= b.t) {
      final a = keys[i - 1];
      final span = b.t - a.t;
      return lerp(a.value, b.value, span <= 0 ? 1 : (t - a.t) / span);
    }
  }
  return keys.last.value;
}
