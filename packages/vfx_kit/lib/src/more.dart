// The later groups of effects made like the shooting ones, by the name
// of their group on the Effects screen, and what the exporter needs to
// know of them.
part of 'shooting.dart';

/// The later groups, in the order they are shown.
final moreEffectGroups = <String, List<VfxEffect>>{
  'Driving': drivingEffects,
  'Walking': walkingEffects,
  'Battle': battleMoreEffects,
  'Hits': hitEffects,
  'Monster attacks': monsterEffects,
  'Junkyard': junkyardEffects,
  'Magic sizes': smallSpells,
  'Weather': weatherEffects,
  'Guns': gunEffects,
  'Row blast': rowBlasts,
  'On a creature': wornEffects,
  'Catching': catchEffects,
  'A rare one appears': rareAppearEffects,
};

/// The group of the [moreEffectGroups] effect called [name], or null.
String? moreGroupOf(String name) {
  for (final g in moreEffectGroups.entries) {
    if (g.value.any((e) => e.name == name)) return g.key;
  }
  return null;
}

/// The tyre smoke effects of the racing set, which come in
/// [tyreSmokeTints] too.
final tyreSmokeNames = {
  for (final fx in [...tyreSmokes, tyreSmokePuff]) fx.name,
};

/// Every effect of [moreEffectGroups].
final moreEffects = [for (final g in moreEffectGroups.values) ...g];

/// The [moreEffectGroups] effects that can be recoloured with
/// [shootingTints].
final moreTintable = {
  for (final fx in [
    ...hitEffects,
    ...monsterEffects,
    ...smallSpells,
    ...weatherEffects,
    ...rowBlasts,
    ...wornEffects,
  ])
    fx.name,
  ...gunTintable,
};

/// Those of [moreTintable] a game wants in several colours at once (a hit
/// for each element, say): their colours go into a game pack.
final morePackTinted = [
  ...hitEffects,
  fireBreath,
  spitBlob,
  spitSplat,
  drainLife,
  ...rowBlasts,
  ...wornEffects,
];

/// Colour versions that go into a game pack beside the library, each
/// with its group.
List<(VfxEffect, String)> moreVariants() => [
  for (final (fx, _) in tyreSmokeColours()) (fx, 'Driving'),
  for (final fx in morePackTinted)
    for (final e in shootingTints.entries)
      (fx.withTint(e.value, suffix: e.key), moreGroupOf(fx.name)!),
  // (The clean looks, as made and in the same colours.)
  for (final MapEntry(key: name, value: clean) in cleanLooks.entries) ...[
    (clean, moreGroupOf(name)!),
    if (morePackTinted.any((fx) => fx.name == name))
      for (final e in shootingTints.entries)
        (clean.withTint(e.value, suffix: e.key), moreGroupOf(name)!),
  ],
];

/// The frame size of a [moreEffectGroups] effect, of one of them in one
/// of [shootingTints], or of one of [moreVariants]; null for any other
/// effect.
int? moreFrame(VfxEffect fx) {
  if (cleanLookSource(fx.name) != null) return cleanFrameSize;
  for (final e in moreEffects) {
    if (e.name == fx.name) return shootingFrame(fx);
    if (moreTintable.contains(e.name) &&
        shootingTints.keys.any((t) => fx.name == '${e.name}_$t')) {
      return shootingFrame(e);
    }
  }
  for (final (tinted, base) in tyreSmokeColours()) {
    if (tinted.name == fx.name) return racingFrame(base);
  }
  return null;
}
