// What happens when a gun is fired, as data for its file: the effects a
// shot is made of, the parts that move and when, the empty case it throws
// and how it kicks. Worked out from the parts the gun is built of, so a
// mix of parts has its own.
part of 'weapons.dart';

/// One shot of a gun. Times are in seconds from the moment it goes off
/// (before it: negative); directions are in the gun's own axes.
class GunShot {
  const GunShot({
    required this.ammo,
    required this.round,
    required this.every,
    required this.flash,
    required this.flashScale,
    required this.climb,
    required this.back,
    required this.up,
    required this.settle,
    this.auto = false,
    this.pellets = 1,
    this.parts = const {},
    this.casing,
    this.shot = const ['tracer_shot'],
    this.fly = const ['tracer_fly'],
    this.thickness = 0.35,
    this.hits = _leadHits,
    this.smokes = true,
  });

  /// What it fires: item_kit's ammunition ([ammo] its kind, [round] the
  /// item of one round).
  final String ammo, round;

  /// The least time between two shots; it goes on by itself while the
  /// trigger is held when it is [auto].
  final double every;
  final bool auto;

  /// How many leave it at once.
  final int pellets;

  /// The flashes to pick from, and how big they are drawn.
  final List<String> flash;
  final double flashScale;

  /// It makes gun smoke (and light smoke thread off a hot barrel).
  final bool smokes;

  /// The shot flying: as one picture to its target, and as a loop to move.
  final List<String> shot, fly;

  /// How thick the shot is drawn beside its own height (its length stays):
  /// a bullet's streak is no thicker than the barrel.
  final double thickness;

  /// The hit, by what is struck.
  final Map<String, String> hits;

  /// How far each part has moved, 0 (at rest) to 1 (all of its move), at
  /// each time. (An automatic's trigger is held for as long as it fires.)
  final Map<String, List<(double, double)>> parts;

  /// The empty case it throws.
  final GunCasing? casing;

  /// The kick: degrees the muzzle climbs and metres the gun comes back,
  /// by [up] seconds, over again by [settle].
  final double climb, back, up, settle;

  Map<String, Object?> toJson() => {
    'ammo': ammo,
    'round': round,
    'every': every,
    'auto': auto,
    'pellets': pellets,
    'flash': {
      'pick': flash,
      'behind': 'gun_flash_behind',
      'light': 'gun_ground_light',
      'scale': flashScale,
    },
    if (smokes)
      'smoke': {
        'shot': 'gun_smoke_puff',
        'hot': 'gun_smoke_thread',
        'ring': 'gun_smoke_ring',
        'silenced': 'gun_mist',
      },
    'tracer': {'shot': shot, 'fly': fly, 'thickness': thickness},
    'hits': hits,
    'special': {
      for (final k in const ['electric', 'fire', 'poison'])
        k: {
          for (final p in const ['flash', 'shot', 'fly', 'hit'])
            p: 'gun_${k}_$p',
        },
    },
    'parts': {
      for (final e in parts.entries)
        e.key: [
          for (final (t, k) in e.value) [t, k],
        ],
    },
    if (casing != null) 'casing': casing!.toJson(),
    'recoil': {
      'climbDegrees': climb,
      'backMetres': back,
      'up': up,
      'settle': settle,
    },
  };
}

/// The empty case a gun throws: item_kit's [item], out of `eject` at [at]
/// seconds after the shot (null: not when it is fired but when it is
/// loaded), at [velocity] metres a second, turning [spin] times a second.
class GunCasing {
  const GunCasing(this.item, this.velocity, {this.at, this.spin = 9});
  final String item;
  final double? at;
  final Vector3 velocity;
  final double spin;

  Map<String, Object?> toJson() => {
    'item': item,
    'when': at == null ? 'reload' : 'shot',
    'at': ?at,
    'velocity': [
      for (final v in [velocity.x, velocity.y, velocity.z])
        (v * 1000).round() / 1000,
    ],
    'turnsPerSecond': spin,
    'gravity': 9.8,
    'bounce': 0.35,
    'bounces': 2,
  };
}

const _leadHits = {
  'metal': 'bullet_hit_metal',
  'earth': 'bullet_hit_earth',
  'flesh': 'bullet_hit_flesh',
  'shield': 'bullet_hit_shield',
  'miss': 'bullet_miss',
};

const _tornFlashes = [
  'gun_flash_ball',
  'gun_flash_tongue',
  'gun_flash_jets',
  'gun_flash_split',
  'gun_flash_hook',
  'gun_flash_star',
];

/// What a gun of this body, barrel and magazine fires.
String _gunAmmo(String body, String barrel, String magazine) =>
    magazine == 'cell' || barrel == 'flared'
    ? 'cell'
    : barrel == 'pump'
    ? 'shell'
    : body == 'revolver'
    ? 'revolver'
    : body == 'receiver'
    ? 'rifle'
    : body == 'box' || magazine == 'curved' || magazine == 'drum'
    ? 'smg'
    : 'pistol';

GunShot _gunShot(String ammo, String barrel, Set<String> moving) {
  final spins = barrel == 'spinning', quiet = barrel == 'silencer';
  final flashes = quiet ? const ['gun_mist'] : _tornFlashes;
  // The trigger is pulled just before, and let go after.
  const pulled = [(-0.05, 0.0), (0.0, 1.0), (0.06, 1.0), (0.13, 0.0)];
  // A slide or a bolt, back and home by itself.
  const cycled = [(0.0, 0.0), (0.03, 1.0), (0.045, 1.0), (0.09, 0.0)];
  final own = <String, List<(double, double)>>{
    'trigger': pulled,
    if (ammo != 'cell') ...{
      'slide': cycled,
      'bolt': cycled,
      // Drawn back by the trigger, and down on the round.
      'hammer': const [(-0.12, 0), (-0.02, 1), (0, 0)],
      'cylinder': const [(-0.12, 0), (-0.03, 1)],
    },
    // On by one barrel for the next shot.
    'barrels': const [(0.0, 0.0), (0.08, 1.0)],
    'pump': const [(0.24, 0), (0.4, 1), (0.48, 1), (0.64, 0)],
  };
  final parts = {
    for (final e in own.entries)
      if (moving.contains(e.key)) e.key: e.value,
  };
  // To its right, up and a little back.
  Vector3 thrown(double right, double up, double back) => _g(-back, up, -right);
  return switch (ammo) {
    'cell' => GunShot(
      ammo: ammo,
      round: 'energyCell',
      every: 0.24,
      flash: const ['muzzle_flash_energy'],
      flashScale: 0.7,
      smokes: false,
      shot: const ['energy_bolt_shot', 'gun_electric_shot'],
      fly: const ['gun_electric_fly'],
      thickness: 0.6,
      hits: const {
        'metal': 'gun_electric_hit',
        'earth': 'bullet_hit_earth',
        'flesh': 'gun_electric_hit',
        'shield': 'bullet_hit_shield',
        'miss': 'bullet_miss',
      },
      parts: parts,
      climb: 5,
      back: 0.02,
      up: 0.05,
      settle: 0.2,
    ),
    'shell' => GunShot(
      ammo: ammo,
      round: 'shell',
      every: 0.75,
      pellets: 9,
      flash: const ['gun_flash_wide'],
      flashScale: 0.7,
      parts: parts,
      casing: GunCasing(
        'shotgunHull',
        thrown(1.6, 1.5, 0.3),
        at: 0.39,
        spin: 5,
      ),
      climb: 20,
      back: 0.06,
      up: 0.08,
      settle: 0.24,
    ),
    'revolver' => GunShot(
      ammo: ammo,
      round: 'revolverRound',
      every: 0.36,
      flash: flashes,
      flashScale: 0.95,
      parts: parts,
      casing: GunCasing('revolverCasing', thrown(0.1, 0.2, 0.9), spin: 2),
      climb: 26,
      back: 0.03,
      up: 0.09,
      settle: 0.34,
    ),
    _ => GunShot(
      ammo: ammo,
      round: ammo == 'rifle' ? 'cartridge' : '${ammo}Round',
      every: ammo == 'pistol' && !spins ? 0.2 : 0.095,
      auto: ammo == 'smg' || spins,
      flash: flashes,
      flashScale: const {'pistol': 0.7, 'smg': 0.8}[ammo] ?? 1.1,
      parts: parts,
      casing: GunCasing('${ammo}Casing', thrown(1.5, 2.1, 0.7), at: 0.03),
      climb: const {'pistol': 14.0, 'smg': 4.0}[ammo] ?? 9,
      back: ammo == 'pistol' ? 0.02 : 0.015,
      up: ammo == 'smg' ? 0.03 : 0.06,
      settle: ammo == 'smg' ? 0.09 : 0.2,
    ),
  };
}
