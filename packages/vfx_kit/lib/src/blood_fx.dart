// Bloody battle effects: what a hit draws on a turn-based fight's target
// (a slash's spray, a stab's jet, a bite, a claw's rake, a shot, a
// critical hit, a burst with chunks), a wound that keeps dripping, a pool
// spreading under the fallen, a splash on the screen, and a cartoon set
// (a comic splat, big round drops, an ink blot, a silly fountain). Each
// in every colour of blood (spatter.dart's [bloodColours]: red, green,
// blue, yellow; [bloodEffect] makes any of them in a colour of a game's
// own), named `<effect>_<colour>`, and each naming the spatter textures
// that suit what it leaves behind ([bloodLeaves]; in its sidecar as
// `leaves`).
//
// Drawn with normal transparency, hard pixels; only the fine mist is
// dithered. Nothing here glows: blood is not a light.

import 'effect.dart';
import 'room.dart';
import 'spatter.dart';

/// The bloody effects, by their name without the colour.
const bloodEffectNames = [
  'blood_slash',
  'blood_stab',
  'blood_blunt',
  'blood_bite',
  'blood_claw',
  'blood_shot',
  'blood_crit',
  'blood_gore',
  'blood_drip',
  'blood_pool',
  'blood_screen',
  'blood_toon_splat',
  'blood_toon_drops',
  'blood_toon_ink',
  'blood_toon_fountain',
];

/// What each one says, for a list.
const bloodEffectLabels = <String, String>{
  'blood_slash': 'Slash: a spray thrown along the cut',
  'blood_stab': 'Stab: a tight jet out of the wound',
  'blood_blunt': 'Blunt hit: a short burst all round',
  'blood_bite': 'Bite: two rows of punctures squirting',
  'blood_claw': 'Claw rake: three torn lines',
  'blood_shot': 'Bullet hit: a puff in, a long spray out the back',
  'blood_crit': 'Critical hit: a big burst with long streaks',
  'blood_gore': 'Gory burst with chunks',
  'blood_drip': 'Bleeding: drops falling from a wound (loops)',
  'blood_pool': 'Pool spreading under the fallen',
  'blood_screen': 'Splash on the screen, running down',
  'blood_toon_splat': 'Cartoon: comic splat',
  'blood_toon_drops': 'Cartoon: big round drops',
  'blood_toon_ink': 'Cartoon: ink blot',
  'blood_toon_fountain': 'Cartoon: silly fountain (loops)',
};

/// The spatter textures (spatter.dart, by id) that suit what each effect
/// leaves on the ground or the wall behind its target: a game lays one
/// when the effect has played. First the likeliest.
const bloodLeaves = <String, List<String>>{
  'blood_slash': ['castoff_arc', 'castoff_line', 'castoff_whip', 'spray_cone'],
  'blood_stab': ['spray_jet', 'spray_arterial', 'drops_trail'],
  'blood_blunt': ['impact_star', 'impact_core_mist', 'mist_core'],
  'blood_bite': ['drops_cluster', 'print_dabs', 'drops_passive'],
  'blood_claw': ['smear_fingers', 'castoff_double', 'spray_streaks'],
  'blood_shot': ['impact_shot', 'impact_sunburst', 'spray_back', 'mist_cone'],
  'blood_crit': ['impact_rays', 'impact_converge', 'impact_sharp'],
  'blood_gore': ['impact_chunks', 'splat_gloop', 'pool_clots'],
  'blood_drip': ['drops_passive', 'drops_trail', 'pool_chain'],
  'blood_pool': ['pool_round', 'pool_spread', 'pool_kidney'],
  'blood_screen': ['run_splat', 'run_many', 'splat_fingers'],
  'blood_toon_splat': ['toon_splat', 'toon_burst', 'toon_crown'],
  'blood_toon_drops': ['toon_drops', 'toon_drop', 'toon_bubbles'],
  'blood_toon_ink': ['toon_ink', 'toon_blot', 'toon_puddle'],
  'blood_toon_fountain': ['toon_fountain', 'toon_spurt', 'toon_puddle'],
};

/// Where each one's pivot belongs (the others: the chest, where the hit
/// lands). `screen`: the middle of the screen, the frame over all of it.
const bloodAnchors = <String, String>{
  'blood_bite': 'chest',
  'blood_drip': 'chest',
  'blood_pool': 'feet',
  'blood_screen': 'screen',
  'blood_toon_fountain': 'feet',
};

int _a(int rgb, [int alpha = 255]) => (alpha << 24) | (rgb & 0xFFFFFF);

/// Flying drops: round, stretched along their flight, falling.
Emitter _drops(
  BloodTones c, {
  required int n,
  double dir = 90,
  double spread = 360,
  double s0 = 1.5,
  double s1 = 3.5,
  double size = 0.052,
  double gravity = -7,
  double drag = 0.6,
  double at = 0,
  double life0 = 0.4,
  double life1 = 0.7,
  double ox = 0,
  double oy = 0,
  double radius = 0,
  double width = 0,
  bool toon = false,
  double stretch = 0.1,
}) => Emitter(
  shape: width > 0
      ? EmitterShape.box
      : radius > 0
      ? EmitterShape.circle
      : EmitterShape.point,
  radius: radius,
  width: width,
  burst: toon ? n : n + n ~/ 2,
  burstAt: at,
  lifeMin: life0,
  lifeMax: life1,
  speedMin: s0,
  speedMax: s1,
  direction: dir,
  spread: spread,
  gravity: gravity,
  drag: drag,
  offsetX: ox,
  offsetY: oy,
  sprite: SpriteShape.dot,
  stretch: stretch,
  size: [Key(0, size), Key(0.75, size * 0.85), Key(1, size * 0.4)],
  sizeJitter: 0.55,
  colour: toon
      ? [Key(0, _a(c.toon)), Key(1, _a(c.toonShade))]
      : [Key(0, _a(c.body)), Key(0.6, _a(c.body)), Key(1, _a(c.deep))],
);

/// The last heavy drops: still falling when the effect ends.
Emitter _last(
  BloodTones c,
  double seconds, {
  int n = 7,
  double dir = 90,
  double spread = 360,
  double s0 = 0.8,
  double s1 = 2.2,
  double width = 0,
}) => _drops(
  c,
  n: n,
  dir: dir,
  spread: spread,
  s0: s0,
  s1: s1,
  size: 0.06,
  gravity: -5,
  width: width,
  life0: seconds * 1.1,
  life1: seconds * 1.3,
);

/// Thin fast streaks.
Emitter _streaks(
  BloodTones c, {
  required int n,
  double dir = 90,
  double spread = 360,
  double s0 = 3,
  double s1 = 6,
  double length = 0.22,
  double gravity = -3,
  double at = 0,
  double life0 = 0.25,
  double life1 = 0.45,
  double ox = 0,
  double oy = 0,
  double width = 0,
}) => Emitter(
  shape: width > 0 ? EmitterShape.box : EmitterShape.point,
  width: width,
  burst: n,
  burstAt: at,
  lifeMin: life0,
  lifeMax: life1,
  speedMin: s0,
  speedMax: s1,
  direction: dir,
  spread: spread,
  gravity: gravity,
  drag: 2.2,
  offsetX: ox,
  offsetY: oy,
  sprite: SpriteShape.streak,
  size: [Key(0, length), Key(0.6, length * 0.8), Key(1, length * 0.25)],
  sizeJitter: 0.4,
  colour: [Key(0, _a(c.body)), Key(0.7, _a(c.deep)), Key(1, _a(c.deep, 0))],
);

/// A fine red haze that hangs a moment (dithered).
Emitter _mist(
  BloodTones c, {
  required int n,
  double dir = 90,
  double spread = 360,
  double s0 = 0.4,
  double s1 = 1.4,
  double size = 0.12,
  double at = 0,
  double life0 = 0.3,
  double life1 = 0.55,
  double ox = 0,
  double oy = 0,
}) => Emitter(
  burst: n,
  burstAt: at,
  lifeMin: life0,
  lifeMax: life1,
  speedMin: s0,
  speedMax: s1,
  direction: dir,
  spread: spread,
  gravity: -0.6,
  drag: 3.5,
  offsetX: ox,
  offsetY: oy,
  sprite: SpriteShape.puff,
  size: [Key(0, size * 0.4), Key(0.4, size), Key(1, size * 1.3)],
  sizeJitter: 0.4,
  spinMin: 20,
  spinMax: 80,
  colour: [
    Key(0, _a(c.thin, 0xC0)),
    Key(0.5, _a(c.body, 0x70)),
    Key(1, _a(c.deep, 0)),
  ],
);

/// The wet blot where the hit lands: there at once, gone in a blink.
Emitter _blot(
  BloodTones c, {
  double size = 0.14,
  double life = 0.16,
  double at = 0,
  double ox = 0,
  double oy = 0,
}) => Emitter(
  burst: 1,
  burstAt: at,
  lifeMin: life,
  lifeMax: life,
  offsetX: ox,
  offsetY: oy,
  sprite: SpriteShape.dot,
  size: [Key(0, size * 0.5), Key(0.4, size), Key(1, size * 0.5)],
  colour: [Key(0, _a(c.thin)), Key(0.5, _a(c.body)), Key(1, _a(c.deep))],
);

/// Chunks: lumps of the dark tone, tumbling.
Emitter _chunks(
  BloodTones c, {
  required int n,
  double s0 = 1.6,
  double s1 = 4,
  double size = 0.07,
  double life0 = 0.6,
  double life1 = 0.95,
}) => Emitter(
  burst: n,
  lifeMin: life0,
  lifeMax: life1,
  speedMin: s0,
  speedMax: s1,
  direction: 90,
  spread: 250,
  gravity: -8,
  drag: 0.5,
  sprite: SpriteShape.rock,
  size: [Key(0, size), Key(0.8, size * 0.9), Key(1, size * 0.5)],
  sizeJitter: 0.5,
  spinMin: 200,
  spinMax: 620,
  colour: [Key(0, _a(c.body)), Key(1, _a(c.deep))],
);

/// A cartoon blot with its outline: a flat disc that pops out and a dark
/// ring round it.
List<Emitter> _toonBlot(
  BloodTones c, {
  double size = 0.3,
  double life = 0.5,
  double hold = 0.75,
  double ox = 0,
  double oy = 0,
}) => [
  Emitter(
    burst: 1,
    lifeMin: life,
    lifeMax: life,
    offsetX: ox,
    offsetY: oy,
    sprite: SpriteShape.dot,
    size: [
      Key(0, size * 0.3),
      Key(0.18, size * 1.12),
      Key(0.3, size),
      Key(hold, size),
      Key(1, size * 0.2),
    ],
    colour: [Key(0, _a(c.toon))],
  ),
  Emitter(
    burst: 1,
    lifeMin: life,
    lifeMax: life,
    offsetX: ox,
    offsetY: oy,
    sprite: SpriteShape.ring,
    size: [
      Key(0, size * 0.3 + 0.03),
      Key(0.18, size * 1.12 + 0.03),
      Key(0.3, size + 0.03),
      Key(hold, size + 0.03),
      Key(1, size * 0.2 + 0.02),
    ],
    colour: [Key(0, _a(c.outline))],
  ),
  // (Its glint, up and to the left.)
  Emitter(
    burst: 1,
    burstAt: life * 0.18,
    lifeMin: life * (hold - 0.18),
    lifeMax: life * (hold - 0.18),
    offsetX: ox - size * 0.36,
    offsetY: oy + size * 0.36,
    sprite: SpriteShape.dot,
    size: [Key(0, size * 0.16)],
    colour: [Key(0, _a(c.toonShine))],
  ),
];

/// One of the bloody effects ([bloodEffectNames]) in a colour, named by
/// the effect and then the colour's name (`blood_slash_green`).
VfxEffect bloodEffect(String name, BloodTones c) {
  final id = '${name}_${c.name}';
  final anchor = bloodAnchors[name] ?? 'chest';
  switch (name) {
    case 'blood_slash':
      // Along a cut from the lower left to the upper right: thrown the
      // way the blade went on.
      return VfxEffect(
        name: id,
        frames: 12,
        endingFrames: 6,
        room: const FrameRoom(64, 0, 8, 32, 24),
        fps: 20,
        blend: BlendMode.alpha,
        pixelScale: 1,
        dither: true,
        billboardMetres: 1.8,
        pivotX: 0.42,
        pivotY: 0.55,
        seed: 31,
        anchor: anchor,
        emitters: [
          _last(c, 0.6, dir: 40, spread: 60, s0: 1.2, s1: 3, width: 0.5),
          _streaks(c, n: 9, dir: 35, spread: 16, s0: 4, s1: 7.5, width: 0.5),
          _drops(
            c,
            n: 22,
            dir: 38,
            spread: 34,
            s0: 2.2,
            s1: 5.2,
            width: 0.55,
            life0: 0.4,
            life1: 0.6,
          ),
          _drops(c, n: 10, dir: 60, spread: 70, s0: 1, s1: 2.4, size: 0.070),
          _mist(c, n: 6, dir: 35, spread: 50, s0: 1, s1: 2.6),
          _blot(c, size: 0.140),
        ],
      );
    case 'blood_stab':
      // Out along +x (aimed): tight, fast, a little thrown back.
      return VfxEffect(
        name: id,
        frames: 12,
        endingFrames: 5,
        room: const FrameRoom(64, 8, 16, 48, 40),
        fps: 20,
        blend: BlendMode.alpha,
        pixelScale: 1,
        dither: true,
        billboardMetres: 1.8,
        pivotX: 0.24,
        pivotY: 0.46,
        seed: 32,
        aimDegrees: 0,
        anchor: anchor,
        emitters: [
          _last(c, 0.6, n: 5, dir: 8, spread: 24, s0: 1.5, s1: 3.5),
          _streaks(c, n: 8, dir: 4, spread: 10, s0: 5, s1: 8.5, gravity: -2),
          _drops(c, n: 16, dir: 6, spread: 15, s0: 3, s1: 6.5, gravity: -5),
          _drops(
            c,
            n: 8,
            dir: 8,
            spread: 12,
            s0: 2,
            s1: 4.5,
            at: 0.12,
            gravity: -5,
            life0: 0.35,
            life1: 0.48,
          ),
          _drops(c, n: 6, dir: 170, spread: 60, s0: 0.6, s1: 1.6, size: 0.042),
          _blot(c, size: 0.126),
        ],
      );
    case 'blood_blunt':
      return VfxEffect(
        name: id,
        frames: 10,
        endingFrames: 4,
        room: const FrameRoom(64, 16, 0, 16, 32),
        fps: 20,
        blend: BlendMode.alpha,
        pixelScale: 1,
        dither: true,
        billboardMetres: 1.6,
        seed: 33,
        anchor: anchor,
        emitters: [
          _last(c, 0.5),
          _mist(c, n: 12, s0: 0.8, s1: 2.4, size: 0.196, life1: 0.5),
          _drops(c, n: 26, s0: 1.4, s1: 3.6, size: 0.042, life1: 0.5),
          _drops(c, n: 7, s0: 0.8, s1: 2, size: 0.077, life1: 0.5),
          _blot(c, size: 0.224),
        ],
      );
    case 'blood_bite':
      // Two rows of teeth: the upper and the lower, each a row of
      // punctures that squirt and then drip.
      return VfxEffect(
        name: id,
        frames: 14,
        endingFrames: 7,
        room: const FrameRoom(64, 24, 0, 16, 40),
        fps: 18,
        blend: BlendMode.alpha,
        pixelScale: 1,
        dither: true,
        billboardMetres: 1.4,
        pivotY: 0.4,
        seed: 34,
        anchor: anchor,
        emitters: [
          for (final up in [true, false]) ...[
            _drops(
              c,
              n: 7,
              dir: up ? 90 : -90,
              spread: 50,
              s0: 0.8,
              s1: 2.2,
              width: 0.34,
              oy: up ? 0.11 : -0.11,
              size: 0.042,
              life0: 0.4,
              life1: 0.74,
            ),
            _streaks(
              c,
              n: 5,
              dir: up ? 90 : -90,
              spread: 36,
              s0: 1.5,
              s1: 3,
              length: 0.12,
              width: 0.34,
              oy: up ? 0.11 : -0.11,
            ),
          ],
          // (The punctures themselves, there to the end.)
          for (final (x, y) in [
            (-0.15, 0.1),
            (-0.05, 0.13),
            (0.05, 0.13),
            (0.15, 0.1),
            (-0.13, -0.1),
            (-0.04, -0.13),
            (0.04, -0.13),
            (0.13, -0.1),
          ])
            Emitter(
              burst: 1,
              lifeMin: 0.9,
              lifeMax: 0.9,
              offsetX: x,
              offsetY: y,
              sprite: SpriteShape.dot,
              size: const [Key(0, 0.045), Key(0.2, 0.03), Key(1, 0.026)],
              colour: [Key(0, _a(c.body)), Key(1, _a(c.deep))],
            ),
          _drops(
            c,
            n: 6,
            dir: -90,
            spread: 14,
            s0: 0.1,
            s1: 0.5,
            width: 0.3,
            oy: -0.12,
            at: 0.2,
            gravity: -4,
            size: 0.039,
            life0: 0.45,
            life1: 0.55,
          ),
        ],
      );
    case 'blood_claw':
      // Three torn lines, one under the other, each thrown on the way
      // the claws went (down and to the right).
      return VfxEffect(
        name: id,
        frames: 12,
        endingFrames: 4,
        room: const FrameRoom(64, 8, 0, 16, 24),
        fps: 20,
        blend: BlendMode.alpha,
        pixelScale: 1,
        dither: true,
        billboardMetres: 1.8,
        pivotX: 0.4,
        pivotY: 0.45,
        seed: 35,
        anchor: anchor,
        emitters: [
          _last(c, 0.6, dir: -20, spread: 50, s0: 1.2, s1: 2.8, width: 0.5),
          for (final (i, oy) in [0.2, 0.0, -0.2].indexed) ...[
            _streaks(
              c,
              n: 7,
              dir: -22,
              spread: 9,
              s0: 3.5,
              s1: 6.5,
              length: 0.3,
              width: 0.5,
              oy: oy,
              at: i * 0.03,
              gravity: -2,
            ),
            _drops(
              c,
              n: 8,
              dir: -20,
              spread: 30,
              s0: 1.6,
              s1: 4,
              width: 0.5,
              oy: oy,
              at: i * 0.03,
              size: 0.042,
              life0: 0.4,
              life1: 0.6,
            ),
          ],
          _mist(c, n: 5, dir: -20, spread: 60, s0: 0.8, s1: 2),
        ],
      );
    case 'blood_shot':
      // In at the pivot (a small puff back at the gun, to the left); out
      // the far side in a long fine cone (aimed along +x).
      return VfxEffect(
        name: id,
        frames: 12,
        endingFrames: 6,
        room: const FrameRoom(64, 8, 8, 24, 24),
        fps: 24,
        blend: BlendMode.alpha,
        pixelScale: 1,
        dither: true,
        billboardMetres: 2,
        pivotX: 0.26,
        pivotY: 0.48,
        seed: 36,
        aimDegrees: 0,
        anchor: anchor,
        emitters: [
          _last(c, 0.5, n: 6, dir: 0, spread: 40, s0: 1.5, s1: 4),
          _mist(c, n: 14, dir: 0, spread: 34, s0: 2.5, s1: 7, size: 0.182),
          _drops(
            c,
            n: 34,
            dir: 0,
            spread: 30,
            s0: 3,
            s1: 8,
            size: 0.031,
            gravity: -4,
            drag: 1.6,
            life0: 0.34,
            life1: 0.5,
          ),
          _streaks(c, n: 6, dir: 0, spread: 20, s0: 6, s1: 9, life1: 0.48),
          _drops(c, n: 5, dir: 180, spread: 70, s0: 0.6, s1: 1.8, size: 0.035),
          _blot(c, size: 0.098, life: 0.1),
        ],
      );
    case 'blood_crit':
      return VfxEffect(
        name: id,
        frames: 14,
        endingFrames: 4,
        room: const FrameRoom(64, 32, 24, 40, 48),
        fps: 20,
        blend: BlendMode.alpha,
        pixelScale: 1,
        dither: true,
        billboardMetres: 2.2,
        seed: 37,
        anchor: anchor,
        emitters: [
          _last(c, 0.7, n: 10, s1: 3),
          _mist(c, n: 14, s0: 1, s1: 3, size: 0.252, life1: 0.6),
          _streaks(c, n: 22, s0: 5, s1: 9.5, length: 0.34, life1: 0.5),
          _drops(c, n: 36, s0: 2, s1: 5.5, life0: 0.5, life1: 0.7),
          _drops(c, n: 10, s0: 1.2, s1: 3, size: 0.084, life0: 0.6, life1: 0.7),
          _blot(c, size: 0.336, life: 0.2),
        ],
      );
    case 'blood_gore':
      return VfxEffect(
        name: id,
        frames: 18,
        endingFrames: 4,
        room: const FrameRoom(64, 56, 16, 56, 96),
        fps: 18,
        blend: BlendMode.alpha,
        pixelScale: 1,
        dither: true,
        billboardMetres: 2.4,
        pivotY: 0.56,
        seed: 38,
        anchor: anchor,
        emitters: [
          _last(c, 1.0, n: 12, dir: 90, spread: 240, s0: 1.2, s1: 3.6),
          _mist(c, n: 18, s0: 0.8, s1: 3, size: 0.336, life0: 0.5, life1: 0.9),
          _drops(
            c,
            n: 46,
            dir: 90,
            spread: 300,
            s0: 2,
            s1: 6,
            life0: 0.7,
            life1: 1,
          ),
          _drops(
            c,
            n: 16,
            dir: 90,
            spread: 220,
            s0: 1.5,
            s1: 4,
            size: 0.091,
            life0: 0.8,
            life1: 1,
          ),
          _streaks(c, n: 14, s0: 4, s1: 8, length: 0.3),
          _chunks(c, n: 9, life0: 0.85, life1: 1),
          _blot(c, size: 0.420, life: 0.24),
        ],
      );
    case 'blood_drip':
      // Loops: drops welling at the wound and falling.
      return VfxEffect(
        name: id,
        frames: 12,
        room: const FrameRoom(64, 8, 0, 8, 16),
        fps: 12,
        loop: true,
        blend: BlendMode.alpha,
        pixelScale: 1,
        billboardMetres: 1.2,
        pivotY: 0.14,
        seed: 39,
        anchor: anchor,
        emitters: [
          Emitter(
            shape: EmitterShape.box,
            width: 0.16,
            rate: 5,
            lifeMin: 0.7,
            lifeMax: 0.9,
            speedMin: 0,
            speedMax: 0.15,
            direction: -90,
            spread: 10,
            gravity: -3.4,
            sprite: SpriteShape.dot,
            stretch: 0.4,
            size: const [Key(0, 0.012), Key(0.25, 0.034), Key(1, 0.026)],
            sizeJitter: 0.3,
            colour: [Key(0, _a(c.body)), Key(1, _a(c.deep))],
          ),
          // (The wound, wet.)
          Emitter(
            shape: EmitterShape.box,
            width: 0.12,
            rate: 4,
            lifeMin: 1,
            lifeMax: 1,
            sprite: SpriteShape.dot,
            size: const [Key(0, 0.03), Key(0.5, 0.04), Key(1, 0.03)],
            colour: [Key(0, _a(c.deep))],
          ),
        ],
      );
    case 'blood_pool':
      // Lies on the ground at the feet: spreads from the middle and
      // stays (hold the last frame, then lay a pool texture).
      return VfxEffect(
        name: id,
        frames: 16,
        fps: 8,
        blend: BlendMode.alpha,
        pixelScale: 1,
        billboardMetres: 2,
        pivotY: 0.6,
        seed: 40,
        anchor: anchor,
        emitters: [
          Emitter(
            burst: 1,
            lifeMin: 4,
            lifeMax: 4,
            sprite: SpriteShape.dot,
            size: const [Key(0, 0.04), Key(0.5, 0.2)],
            colour: [Key(0, _a(c.deep))],
          ),
          for (final (r, n, s, col) in [
            (0.2, 16, 0.14, c.deep),
            (0.46, 34, 0.13, c.body),
            (0.62, 40, 0.09, c.thin),
          ])
            Emitter(
              shape: EmitterShape.circle,
              radius: r,
              flatten: 0.34,
              rate: n / 1.5,
              emitFor: 1.5,
              lifeMin: 4,
              lifeMax: 4,
              sprite: SpriteShape.dot,
              size: [Key(0, 0.01), Key(0.2, s)],
              sizeJitter: 0.4,
              colour: [Key(0, _a(col))],
            ),
        ].reversed.toList(),
      );
    case 'blood_screen':
      // Over the whole screen: fat splashes land on the glass and run.
      return VfxEffect(
        name: id,
        frames: 18,
        endingFrames: 6,
        fps: 12,
        blend: BlendMode.alpha,
        pixelScale: 1,
        billboardMetres: 2,
        seed: 41,
        anchor: anchor,
        emitters: [
          Emitter(
            shape: EmitterShape.circle,
            radius: 0.8,
            burst: 26,
            outward: true,
            lifeMin: 1.6,
            lifeMax: 1.6,
            speedMin: 0.2,
            speedMax: 0.9,
            drag: 9,
            sprite: SpriteShape.dot,
            size: const [Key(0, 0.01), Key(0.04, 0.05), Key(1, 0.04)],
            sizeJitter: 0.6,
            colour: [Key(0, _a(c.body))],
          ),
          Emitter(
            shape: EmitterShape.circle,
            radius: 0.62,
            burst: 9,
            lifeMin: 1.6,
            lifeMax: 1.6,
            speedMin: 0,
            speedMax: 0.05,
            direction: -90,
            gravity: -0.5,
            drag: 0.6,
            sprite: SpriteShape.dot,
            size: const [Key(0, 0.03), Key(0.05, 0.17), Key(1, 0.11)],
            sizeJitter: 0.45,
            trail: 9,
            trailGap: 0.09,
            colour: [Key(0, _a(c.thin)), Key(0.1, _a(c.body))],
          ),
          Emitter(
            shape: EmitterShape.circle,
            radius: 0.5,
            burst: 4,
            lifeMin: 1.6,
            lifeMax: 1.6,
            sprite: SpriteShape.dot,
            size: const [Key(0, 0.04), Key(0.05, 0.1), Key(1, 0.08)],
            sizeJitter: 0.3,
            colour: [Key(0, _a(c.deep))],
          ),
        ],
      );
    case 'blood_toon_splat':
      return VfxEffect(
        name: id,
        frames: 12,
        endingFrames: 3,
        room: const FrameRoom(64, 72, 8, 88, 152),
        fps: 16,
        blend: BlendMode.alpha,
        pixelScale: 1,
        billboardMetres: 1.5,
        seed: 42,
        anchor: anchor,
        emitters: [
          _drops(
            c,
            n: 9,
            s0: 2.4,
            s1: 4.2,
            size: 0.119,
            gravity: -9,
            life0: 0.6,
            life1: 0.75,
            toon: true,
            stretch: 0.04,
          ),
          _drops(c, n: 8, s0: 1.4, s1: 3, size: 0.063, toon: true, life1: 0.75),
          // (Lobes round the middle, under it: one lumpy splat.)
          for (final (x, y, r) in [
            (-0.27, 0.1, 0.15),
            (0.2, 0.22, 0.13),
            (0.28, -0.12, 0.16),
            (-0.1, -0.28, 0.13),
            (-0.3, -0.16, 0.1),
            (0.02, 0.33, 0.09),
          ])
            ..._toonBlot(c, size: r, life: 0.75, ox: x, oy: y).take(2),
          ..._toonBlot(c, size: 0.3, life: 0.75),
        ],
      );
    case 'blood_toon_drops':
      // Three fat drops pop up one after another and fall.
      return VfxEffect(
        name: id,
        frames: 14,
        endingFrames: 3,
        room: const FrameRoom(64, 16, 8, 16, 24),
        fps: 16,
        blend: BlendMode.alpha,
        pixelScale: 1,
        billboardMetres: 1.6,
        pivotY: 0.6,
        seed: 43,
        anchor: anchor,
        emitters: [
          for (final (i, d) in [112.0, 84.0, 60.0].indexed) ...[
            Emitter(
              burst: 1,
              burstAt: i * 0.09,
              lifeMin: 0.9,
              lifeMax: 0.9,
              speedMin: 3.2 - i * 0.3,
              speedMax: 3.2 - i * 0.3,
              direction: d,
              gravity: -9,
              sprite: SpriteShape.ring,
              size: const [Key(0, 0.06), Key(0.15, 0.16), Key(1, 0.13)],
              colour: [Key(0, _a(c.outline))],
            ),
            Emitter(
              burst: 1,
              burstAt: i * 0.09,
              lifeMin: 0.9,
              lifeMax: 0.9,
              speedMin: 3.2 - i * 0.3,
              speedMax: 3.2 - i * 0.3,
              direction: d,
              gravity: -9,
              sprite: SpriteShape.dot,
              size: const [Key(0, 0.04), Key(0.15, 0.135), Key(1, 0.105)],
              colour: [Key(0, _a(c.toon))],
            ),
          ],
          _drops(c, n: 6, dir: 90, spread: 120, s0: 1, s1: 2.4, toon: true),
        ],
      );
    case 'blood_toon_ink':
      // A blot thrown flat: a fat middle and round blobs flung out on
      // stalks, which stop and stay.
      return VfxEffect(
        name: id,
        frames: 12,
        endingFrames: 3,
        room: const FrameRoom(64, 8, 8, 8, 8),
        fps: 16,
        blend: BlendMode.alpha,
        pixelScale: 1,
        billboardMetres: 1.5,
        seed: 44,
        anchor: anchor,
        emitters: [
          Emitter(
            burst: 11,
            outward: true,
            lifeMin: 0.75,
            lifeMax: 0.75,
            speedMin: 3.5,
            speedMax: 7,
            drag: 8,
            sprite: SpriteShape.dot,
            trail: 7,
            trailGap: 0.012,
            size: const [Key(0, 0.05), Key(0.2, 0.075), Key(1, 0.06)],
            sizeJitter: 0.4,
            colour: [Key(0, _a(c.toonShade))],
          ),
          ..._toonBlot(c, size: 0.364, life: 0.75, hold: 0.9),
        ],
      );
    case 'blood_toon_fountain':
      // Loops: a silly geyser straight up from the ground, falling back
      // in big round drops.
      return VfxEffect(
        name: id,
        frames: 12,
        room: const FrameRoom(64, 8, 0, 8, 16),
        fps: 12,
        loop: true,
        blend: BlendMode.alpha,
        pixelScale: 1,
        billboardMetres: 1.7,
        pivotY: 0.92,
        seed: 45,
        anchor: anchor,
        emitters: [
          Emitter(
            shape: EmitterShape.box,
            width: 0.1,
            rate: 30,
            lifeMin: 0.9,
            lifeMax: 1.15,
            speedMin: 4.6,
            speedMax: 5.4,
            direction: 90,
            spread: 15,
            gravity: -9.5,
            sprite: SpriteShape.dot,
            stretch: 0.05,
            size: const [Key(0, 0.11), Key(0.5, 0.1), Key(1, 0.07)],
            sizeJitter: 0.4,
            colour: [
              Key(0, _a(c.toonShade)),
              Key(0.3, _a(c.toon)),
              Key(1, _a(c.toonShade)),
            ],
          ),
          Emitter(
            shape: EmitterShape.box,
            width: 0.5,
            rate: 12,
            lifeMin: 0.3,
            lifeMax: 0.4,
            speedMin: 0.8,
            speedMax: 1.6,
            direction: 90,
            spread: 110,
            gravity: -6,
            sprite: SpriteShape.dot,
            size: const [Key(0, 0.05), Key(1, 0.02)],
            colour: [Key(0, _a(c.toon))],
          ),
        ],
      );
  }
  throw ArgumentError.value(name, 'name', 'not a blood effect');
}

/// Every bloody effect in every colour: `<effect>_<colour>`, one colour
/// after another.
final bloodEffects = <VfxEffect>[
  for (final c in bloodColours)
    for (final n in bloodEffectNames) bloodEffect(n, c),
];

/// The name without its colour (`blood_slash_green` -> `blood_slash`), or
/// null if [name] is not a blood effect's.
String? bloodEffectBase(String name) {
  for (final n in bloodEffectNames) {
    if (name.startsWith('${n}_')) return n;
  }
  return null;
}
