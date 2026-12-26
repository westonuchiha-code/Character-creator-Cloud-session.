// The later groups of effects made like the shooting ones, by the name
// of their group on the Effects screen, and what the exporter needs to
// know of them.
part of 'shooting.dart';

/// The later groups, in the order they are shown.
final moreEffectGroups = <String, List<VfxEffect>>{
  'Driving': drivingEffects,
  'Walking': walkingEffects,
  'Battle': battleMoreEffects,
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

/// Colour versions that go into a game pack beside the library, each
/// with its group.
List<(VfxEffect, String)> moreVariants() => [
  for (final (fx, _) in tyreSmokeColours()) (fx, 'Driving'),
];

/// The frame size of a [moreEffectGroups] effect or of one of
/// [moreVariants]; null for any other effect.
int? moreFrame(VfxEffect fx) {
  if (moreEffects.any((e) => e.name == fx.name)) return shootingFrame(fx);
  for (final (tinted, base) in tyreSmokeColours()) {
    if (tinted.name == fx.name) return racingFrame(base);
  }
  return null;
}
