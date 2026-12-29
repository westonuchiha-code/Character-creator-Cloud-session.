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
    this.leaves,
  });

  /// The gun's own part that leaves with the shot (a rocket): gone until
  /// it is loaded again.
  final String? leaves;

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
    'leaves': ?leaves,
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
    const {'rocket', 'rockets'}.contains(barrel)
    ? 'rocket'
    : barrel == 'twin'
    ? 'shell'
    : const {'cell', 'cartridge', 'hopper'}.contains(magazine) ||
          const {'flared', 'prongs', 'coils'}.contains(barrel)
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

GunShot _gunShot(
  String ammo,
  String barrel,
  String magazine,
  Set<String> moving,
) {
  final spins = barrel == 'spinning',
      quiet = barrel == 'silencer' || barrel == 'popgun';
  // (Fed from a belt it goes on for as long as the trigger is held.)
  final belt = magazine == 'belt';
  final auto = ammo == 'smg' || spins || belt;
  // (Four barrels go off at once.)
  final four = barrel == 'fan' || barrel == 'four';
  final flashes = quiet
      ? const ['gun_mist']
      : four
      ? const ['gun_flash_wide']
      : barrel == 'brake'
      // (Thrown out at both sides by its slots.)
      ? const ['gun_flash_split', 'gun_flash_jets']
      : _tornFlashes;
  // The trigger is pulled just before, and let go after.
  const pulled = [(-0.05, 0.0), (0.0, 1.0), (0.06, 1.0), (0.13, 0.0)];
  // A slide or a bolt, back and home by itself.
  const cycled = [(0.0, 0.0), (0.03, 1.0), (0.045, 1.0), (0.09, 0.0)];
  final own = <String, List<(double, double)>>{
    'trigger': pulled,
    if (ammo != 'cell') ...{
      if (ammo != 'rocket' && barrel != 'twin') ...{
        'slide': cycled,
        'bolt': cycled,
        'cylinder': const [(-0.12, 0), (-0.03, 1)],
      },
      // Drawn back by the trigger, and down on the round.
      'hammer': const [(-0.12, 0), (-0.02, 1), (0, 0)],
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
      pellets: four ? 4 : 1,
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
    'rocket' => GunShot(
      ammo: ammo,
      round: 'rocket',
      every: 1.2,
      flash: const ['gun_flash_wide'],
      flashScale: 1,
      leaves: 'rocket',
      pellets: barrel == 'rockets' ? 4 : 1,
      shot: barrel == 'rockets'
          ? const ['rocket_salvo']
          : const ['rocket_shot'],
      fly: const ['rocket_fly'],
      thickness: 1,
      hits: const {
        'metal': 'blast_medium',
        'earth': 'blast_medium',
        'flesh': 'blast_medium',
        'shield': 'blast_medium',
        'miss': 'blast_small',
      },
      parts: parts,
      climb: 12,
      back: 0.06,
      up: 0.08,
      settle: 0.4,
    ),
    'shell' => GunShot(
      ammo: ammo,
      round: 'shell',
      every: barrel == 'twin' ? 0.32 : 0.75,
      pellets: 9,
      flash: const ['gun_flash_wide'],
      flashScale: 0.7,
      parts: parts,
      // (Two barrels keep theirs until they are tipped open.)
      casing: barrel == 'twin'
          ? GunCasing('shotgunHull', thrown(0.15, 1.2, 1.1), spin: 3)
          : GunCasing('shotgunHull', thrown(1.6, 1.5, 0.3), at: 0.39, spin: 5),
      climb: 20,
      back: 0.06,
      up: 0.08,
      settle: 0.24,
    ),
    'revolver' => GunShot(
      ammo: ammo,
      pellets: four ? 4 : 1,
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
      pellets: four ? 4 : 1,
      round: ammo == 'rifle' ? 'cartridge' : '${ammo}Round',
      every: ammo == 'pistol' && !spins && !belt ? 0.2 : 0.095,
      auto: auto,
      flash: flashes,
      flashScale: const {'pistol': 0.7, 'smg': 0.8}[ammo] ?? 1.1,
      parts: parts,
      casing: GunCasing('${ammo}Casing', thrown(1.5, 2.1, 0.7), at: 0.03),
      // (One that goes on by itself is over each kick before the next.)
      climb: auto ? 4 : (ammo == 'pistol' ? 14 : 9),
      back: ammo == 'pistol' && !auto ? 0.02 : 0.015,
      up: auto ? 0.03 : 0.06,
      settle: auto ? 0.09 : 0.2,
    ),
  };
}

/// How a gun is loaded again: by its magazine, its cylinder swung out, or
/// one round after another.
enum GunLoad { magazine, cylinder, shells }

/// What goes into a gun and how, in its own axes (metres).
class GunReload {
  const GunReload({
    required this.kind,
    required this.home,
    required this.turn,
    required this.out,
    required this.hand,
    required this.gripAlong,
    this.node,
    this.item,
    this.spent,
    this.rack,
    this.rounds = 1,
  });
  final GunLoad kind;

  /// The gun's own part that comes off (its magazine's node); or none, and
  /// item_kit's [item] goes in, [spent] what drops out.
  final String? node, item, spent;

  /// Where that sits once it is in (its origin and turn), how far and which
  /// way it comes [out], and where a hand holds it.
  final Vector3 home, out, hand;
  final Quaternion turn;

  /// The way the holding hand's thumb points.
  final Vector3 gripAlong;

  /// The part drawn back to load the first round (`slide`, `bolt`,
  /// `pump`), if it has one.
  final String? rack;

  /// How many rounds the hand puts in at once, side by side.
  final int rounds;

  Map<String, Object?> toJson() => {
    'kind': kind.name,
    'node': ?node,
    'item': ?item,
    'spent': ?spent,
    'rack': ?rack,
    if (rounds > 1) 'rounds': rounds,
  };
}

/// How far two barrels side by side tip down to be loaded (degrees), and
/// how far each is from the middle.
const gunTipDegrees = 40.0, gunTwinApart = 0.0124;

/// Where barrels tipped [k] of the way (0 to 1) about [pivot] have gone.
Matrix4 gunTip(Vector3 pivot, double k) =>
    Matrix4.translation(pivot) *
            Matrix4.compose(
              Vector3.zero(),
              Quaternion.axisAngle(
                Vector3(1, 0, 0),
                k * gunTipDegrees * math.pi / 180,
              ),
              Vector3.all(1),
            ) *
            Matrix4.translation(-pivot)
        as Matrix4;

/// How far a revolver's cylinder swings out (degrees), and about what
/// point of the frame.
const gunCraneDegrees = 82.0;
final Vector3 gunCrane = _g(0.045, 0.052);

/// Where a cylinder [k] of the way out (0 to 1) has gone, from where it
/// sits: a turn about the crane, to the gun's left.
Matrix4 gunSwing(double k) =>
    Matrix4.translation(gunCrane) *
            Matrix4.compose(
              Vector3.zero(),
              Quaternion.axisAngle(
                _g(1, 0),
                -k * gunCraneDegrees * math.pi / 180,
              ),
              Vector3.all(1),
            ) *
            Matrix4.translation(-gunCrane)
        as Matrix4;

Quaternion _gunAxes(Vector3 x, Vector3 y) {
  final z = x.cross(y);
  return Quaternion.fromRotation(
    Matrix4(
      x.x,
      x.y,
      x.z,
      0, //
      y.x,
      y.y,
      y.z,
      0,
      z.x,
      z.y,
      z.z,
      0,
      0,
      0,
      0,
      1,
    ).getRotation(),
  )..normalize();
}

GunReload _gunReload(
  String magazine,
  GunShot shot,
  Map<String, Vector3> pivots,
  Map<String, GunMove> moves, {
  required bool sideways,
}) {
  final rack = const [
    'slide',
    'bolt',
    'pump',
  ].where(pivots.containsKey).firstOrNull;
  final left = Vector3(1, 0, 0);
  if (pivots['rocket'] case final at?) {
    // (Its own part, put in from ahead by its neck.)
    return GunReload(
      kind: GunLoad.shells,
      node: 'rocket',
      home: at,
      turn: Quaternion.identity(),
      out: _g(0.13, 0),
      hand: at + _g(0.024, 0),
      gripAlong: _g(1, 0),
    );
  }
  if (pivots['tipping'] case final at?) {
    // (Two at once from behind, the barrels tipped open.)
    final open = gunTip(at, 1), way = open.rotated3(_g(1, 0));
    final home = open.transformed3(at + _g(-0.0145, 0.02));
    return GunReload(
      kind: GunLoad.shells,
      item: shot.round,
      rounds: 2,
      home: home,
      turn: _gunAxes(left, way),
      out: way * -0.075,
      hand: home - way * 0.004,
      gripAlong: -way,
    );
  }
  if (pivots['magazine'] case final at?) {
    final way = moves['magazine']!.axis;
    if (sideways) {
      return GunReload(
        kind: GunLoad.magazine,
        node: 'magazine',
        home: at,
        turn: Quaternion.identity(),
        out: way * 0.1,
        hand: at + left * 0.045,
        gripAlong: _g(0, 1),
        rack: rack,
      );
    }
    // (Only its foot shows under a grip: the whole one is item_kit's.)
    final whole = magazine == 'inGrip' && way.z == -1;
    return GunReload(
      kind: GunLoad.magazine,
      node: whole ? null : 'magazine',
      item: whole ? 'pistolMagazine' : null,
      spent: whole ? 'pistolMagazineEmpty' : null,
      home: whole ? at - way * 0.0475 - left * 0.013 : at,
      turn: whole ? _gunAxes(-way, left) : Quaternion.identity(),
      out: way * (whole ? 0.13 : 0.11),
      hand:
          at +
          way *
              switch (magazine) {
                'curved' => 0.082,
                'drum' => 0.05,
                'cell' => 0.045,
                'cartridge' => 0.05,
                _ => 0.035,
              } +
          // (A curved one has gone ahead by there.)
          _g(1, 0) * (magazine == 'curved' ? 0.021 : 0),
      gripAlong: -way,
      rack: rack,
    );
  }
  final ahead = _g(1, 0), across = _gunAxes(left, ahead);
  if (pivots.containsKey('cylinder')) {
    // (Where they sit with the cylinder shut; both swing out with it.)
    return GunReload(
      kind: GunLoad.cylinder,
      node: 'cylinder',
      item: 'speedLoader',
      spent: 'speedLoaderEmpty',
      home: _g(-0.012, 0.0875),
      turn: across,
      out: ahead * -0.075,
      hand: _g(-0.018, 0.0875),
      gripAlong: ahead,
    );
  }
  return GunReload(
    kind: GunLoad.shells,
    item: shot.round,
    home: _g(0.098, 0.056),
    turn: across,
    out: _g(-0.02, -0.06),
    hand: _g(0.104, 0.05),
    gripAlong: ahead,
    rack: rack,
  );
}
