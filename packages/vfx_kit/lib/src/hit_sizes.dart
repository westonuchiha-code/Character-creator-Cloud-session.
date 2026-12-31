// The hit effects in three sizes, small, medium and large (about a
// person's height), as `<name>_small`, `<name>_medium`, `<name>_large`:
// the same drawing in the same time, drawn with as many pixels as its
// size needs, not a small picture stretched. The effect under its own
// name stays as made.
import 'dart:math' as math;

import 'effect.dart';
import 'library.dart';

/// The sizes a hit comes in: how many metres across (the longer way) what
/// is seen of it is at its biggest.
enum HitSize {
  small(0.6),
  medium(1.1),
  large(1.75);

  const HitSize(this.metres);
  final double metres;
}

/// The hits that come in [HitSize]s, with how many metres across each is
/// as made: measured, and held by test/hit_sizes_test.dart. All
/// are smaller than a person as made. (The claws, bites, whips and the
/// heavy stab and blow come light and heavy, up to a person's size and
/// more; blasts have sizes of their own.)
const hitMetres = <String, double>{
  'hit_spark': 1.2,
  'sword_slash': 1.2,
  'heavy_slash': 1.54,
  'pierce': 0.75,
  'blunt_hit': 1.05,
  'shield_block': 1.17,
  'parry_clang': 1.41,
  'punch_impact': 0.64,
  'kick_impact': 0.84,
  'poison_hit': 0.64,
  'sleep_hit': 0.59,
  'stun_hit': 0.65,
  'confuse_hit': 0.65,
  'burn_hit': 0.64,
  'freeze_hit': 0.64,
  'counter_flash': 1.17,
  'block_spark_big': 1.58,
  'crit_star_burst': 1.38,
  'spike_burst': 1.05,
  'ice_slash': 1.29,
};

/// Low-res pixels a metre in a sized hit; never fewer over its whole
/// drawing than [_least], what a small effect is drawn with.
const _perMetre = 32, _least = 32;

/// [fx], one of [hitMetres] (as made or tinted), in [size]: named
/// `<name>_<size>` (tint it after).
VfxEffect sizedHit(VfxEffect fx, HitSize size) {
  final k = size.metres / hitMetres[fx.name]!;
  // (Whole dither cells, four low-res pixels.)
  final cells = math.max(_least, fx.billboardMetres * k * _perMetre) / 4;
  final n = cells.ceil() * 4;
  return fx.scaled(
    k,
    name: '${fx.name}_${size.name}',
    pixels: n * fx.pixelScale,
    line: n / _least,
  );
}

/// Every sized hit, each hit's three together, in the library's order.
final sizedHits = [
  for (final fx in vfxLibrary)
    if (hitMetres.containsKey(fx.name))
      for (final s in HitSize.values) sizedHit(fx, s),
];

/// The hit [name] is a size of (also a tinted one's name), and which;
/// null for any other effect.
(String, HitSize)? hitSizeOf(String name) {
  for (final s in HitSize.values) {
    for (final hit in hitMetres.keys) {
      final own = '${hit}_${s.name}';
      if (name == own || name.startsWith('${own}_')) return (hit, s);
    }
  }
  return null;
}

/// What a hit's sidecar says of its sizes: in the one as made, `sizes`
/// (each one's name and metres); in a sized one also which it is.
Map<String, Object?> hitSizeJson(VfxEffect fx) {
  final own = hitSizeOf(fx.name);
  final hit = own?.$1 ?? fx.name;
  if (!hitMetres.containsKey(hit)) return const {};
  return {
    if (own != null) ...{
      'sizeOf': hit,
      'size': own.$2.name,
      'seenMetres': own.$2.metres,
    } else
      'seenMetres': hitMetres[hit],
    'sizes': {
      for (final s in HitSize.values)
        s.name: {'effect': '${hit}_${s.name}', 'seenMetres': s.metres},
    },
  };
}
