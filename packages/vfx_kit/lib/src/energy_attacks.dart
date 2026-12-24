// The energy attack table: each attack as the pieces it is made of
// (energy.dart), with what a real-time game needs (sizes, speeds, hit
// volumes) and the same attack as a timed sequence for a turn-based
// game. Written as `energy_attacks.json` beside the pieces
// (apps/character_creator/EXPORTS.md, "Energy attacks"). Nothing here is
// a rule: every number is a start a game can change.
import 'energy.dart';

/// Where an attack can start on a character (the origins its .glb
/// carries; `palms` is between both hands).
const energyOriginNames = [
  'palms',
  'palm_R',
  'fingertip_R',
  'chest_core',
  'mouth',
];

/// The character clips an attack is played with, by origin (the clips a
/// character's .glb carries; the Character Creator's energy_clips.dart
/// keeps the same table): both hands chain four clips, the others are
/// whole in one (`quick`: the short blast off the same origin).
const energyPoses = <String, Map<String, String>>{
  'palms': {
    'charge': 'energyCharge',
    'fire': 'energyFire',
    'hold': 'energyHold',
    'recoil': 'energyRecoil',
  },
  'palm_R': {'attack': 'energyHand', 'quick': 'energyBlast'},
  'fingertip_R': {'attack': 'energyFinger'},
  'chest_core': {'attack': 'energyChest'},
  'mouth': {'attack': 'energyMouth'},
};

/// One attack: what flies ([projectile]: a ball or a beam piece), the
/// glow it gathers from ([chargeRadius]: the charge piece scaled to it),
/// the burst where it lands, the origins it suits best (any will do),
/// and how long it gathers.
class EnergyAttack {
  const EnergyAttack(
    this.id,
    this.label,
    this.projectile,
    this.impact, {
    required this.chargeRadius,
    required this.chargeSeconds,
    required this.suits,
    this.sustainSeconds = 0,
    this.range = 12,
  });
  final String id, label;
  final EnergyPiece Function() projectile;
  final EnergyImpactSize impact;
  final double chargeRadius;

  /// The least a game should gather for, and a full charge.
  final (double, double) chargeSeconds;
  final List<String> suits;

  /// A beam: how long it stays on in a turn-based sequence.
  final double sustainSeconds;

  /// How far it reaches by default (metres).
  final double range;
}

EnergyPiece _thin() => energyBeam(EnergyBeamSize.thin);
EnergyPiece _medium() => energyBeam(EnergyBeamSize.medium);
EnergyPiece _wave() => energyBeam(EnergyBeamSize.wave);

/// The attacks, small to big.
const energyAttacks = <EnergyAttack>[
  EnergyAttack(
    'ball',
    'Energy ball',
    energyBall,
    EnergyImpactSize.small,
    chargeRadius: 0.07,
    chargeSeconds: (0.1, 0.4),
    suits: ['palm_R', 'fingertip_R', 'palms'],
  ),
  EnergyAttack(
    'flame_ball',
    'Flaming energy ball',
    energyFlameBall,
    EnergyImpactSize.medium,
    chargeRadius: 0.12,
    chargeSeconds: (0.2, 0.8),
    suits: ['palm_R', 'mouth', 'palms'],
  ),
  EnergyAttack(
    'beam_thin',
    'Thin beam',
    _thin,
    EnergyImpactSize.small,
    chargeRadius: 0.04,
    chargeSeconds: (0.1, 0.5),
    suits: ['fingertip_R', 'palm_R', 'mouth'],
    sustainSeconds: 0.5,
    range: 16,
  ),
  EnergyAttack(
    'beam_medium',
    'Beam',
    _medium,
    EnergyImpactSize.medium,
    chargeRadius: 0.1,
    chargeSeconds: (0.3, 1.0),
    suits: ['palm_R', 'palms', 'chest_core', 'mouth'],
    sustainSeconds: 0.8,
    range: 16,
  ),
  EnergyAttack(
    'beam_wave',
    'Big wave',
    _wave,
    EnergyImpactSize.big,
    chargeRadius: 0.16,
    chargeSeconds: (0.8, 1.6),
    suits: ['palms', 'chest_core', 'mouth'],
    sustainSeconds: 1.2,
    range: 24,
  ),
];

double _r(double v) => (v * 1000).round() / 1000;

/// [a] as the table gives it. [distance]: how far the target stands in
/// the turn-based sequence (metres); its travel time is worked out from
/// it, and `seconds` anywhere can be stretched by the game.
Map<String, Object?> energyAttackJson(EnergyAttack a, {double distance = 5}) {
  final p = a.projectile();
  final beam = p.kind == 'beam';
  final impact = energyImpact(a.impact);
  final charge = energyCharge();
  final chargeScale = a.chargeRadius / (charge.data['radius'] as double);
  final speed = (beam ? p.data['extendSpeed'] : p.data['speed']) as double;
  final travel = distance / speed;
  final burst = impact.anims.firstWhere((x) => x.name == 'burst').seconds;
  final release = charge.anims.firstWhere((x) => x.name == 'release').seconds;
  final end = beam ? p.anims.firstWhere((x) => x.name == 'end').seconds : 0.0;
  final gather = a.chargeSeconds.$2;
  var t = 0.0;
  Map<String, Object?> step(
    String name,
    double seconds,
    Map<String, Object?> more,
  ) {
    final s = {'step': name, 'at': _r(t), 'seconds': _r(seconds), ...more};
    t += seconds;
    return s;
  }

  return {
    'id': a.id,
    'label': a.label,
    'kind': beam ? 'beam' : 'ball',
    'pieces': {
      'charge': charge.name,
      'projectile': p.name,
      'impact': impact.name,
    },
    'suits': a.suits,
    'chargeScale': _r(chargeScale),
    // A real-time game moves the parts itself.
    'realtime': {
      'chargeSeconds': {
        'least': a.chargeSeconds.$1,
        'full': a.chargeSeconds.$2,
      },
      'radius': p.data['radius'],
      'hit': p.data['hit'],
      'range': a.range,
      if (beam) ...{
        'extendSpeed': speed,
        'stretch': p.data['stretch'],
        'hitEvery': 0.1,
        'endSeconds': end,
      } else ...{
        'speed': speed,
        'life': _r(a.range / speed),
      },
      'impact': {
        'piece': impact.name,
        'seconds': burst,
        'hit': impact.data['hit'],
      },
    },
    // A turn-based game plays this through: each step starts `at` seconds
    // in, at `where`, playing the piece's animation `play`.
    'turnBased': {
      'distance': distance,
      'sequence': [
        step('charge', gather, {
          'piece': charge.name,
          'play': 'gather',
          'then': 'hold',
          'where': 'origin',
          'scale': _r(chargeScale),
          'pose': 'charge',
        }),
        step('fire', release, {
          'piece': charge.name,
          'play': 'release',
          'where': 'origin',
          'scale': _r(chargeScale),
          'pose': 'fire',
        }),
        step('travel', travel, {
          'piece': p.name,
          'play': beam ? 'flow' : 'fly',
          'where': 'origin to target',
          'how': beam
              ? 'the beam\'s length grows from 0 to the distance'
              : 'the ball moves from the origin to the target',
          'pose': beam ? 'hold' : 'fire',
        }),
        if (beam)
          // (the burst is played again at the target while the beam is on)
          step('sustain', a.sustainSeconds, {
            'piece': p.name,
            'play': 'flow',
            'where': 'origin to target',
            'pose': 'hold',
            'with': {
              'piece': impact.name,
              'play': 'burst',
              'where': 'target',
              'every': burst,
            },
          }),
        if (beam)
          step('end', end, {
            'piece': p.name,
            'play': 'end',
            'where': 'origin to target',
            'pose': 'recoil',
          }),
        step('hit', burst, {
          'piece': impact.name,
          'play': 'burst',
          'where': 'target',
          'pose': beam ? 'recoil' : 'fire',
        }),
      ],
      'seconds': _r(t),
    },
  };
}

/// The whole table (`energy_attacks.json`).
Map<String, Object?> energyAttacksJson() => {
  'format': 'energy-attacks/1',
  'units':
      'metres and seconds, for a character of Juno\'s size (a '
      'character clip\'s `energy.scale` scales the pieces and distances)',
  'origins': energyOriginNames,
  'originNode': 'energy_origin',
  // The character clips by origin and role (a character's .glb,
  // `extras.clipSet.energy`; each clip's `energy` extras give its times).
  'poses': energyPoses,
  'pick': {
    'realtime':
        'play the pose clips, start the charge piece at the clip\'s '
        '`gatherAt`, let the projectile go at `releaseAt`, move or '
        'stretch it yourself with `realtime`, start the impact piece '
        'where it hits',
    'turnBased':
        'play `turnBased.sequence` in order; with a one-clip pose its '
        'own `gatherAt` and `releaseAt` time the charge and fire steps',
  },
  'attacks': [for (final a in energyAttacks) energyAttackJson(a)],
};
