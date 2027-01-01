// The other looks an effect comes in, beside its own. An effect listed in
// [cleanLooks] also comes clean: the same effect drawn at full resolution
// with smooth edges ([VfxEffect.smooth]), for a game with a clean look.
// Its own look stays the default; both are always exported.
part of 'shooting.dart';

/// What the clean look of an effect has after the effect's name (a colour
/// follows it: `blunt_heavy_clean_gold`).
const cleanSuffix = '_clean';

/// The clean looks there are, by the name of the effect each is of. To
/// give another effect one: draw it with `smooth: true`, `pixelScale: 1`
/// and the name `<effect>_clean`, and list it here. The Effects screen,
/// the exports, the game packs and the catalogue take it from here.
final cleanLooks = <String, VfxEffect>{'blunt_heavy': bluntHeavyClean};

/// The pixels a side a clean look is exported at: a [VfxEffect.smooth]
/// drawing has no pixels to keep, so it is as big as looks clean near the
/// camera.
const cleanFrameSize = 256;

/// The name of the clean look of the effect [name], in the same colour if
/// it is a colour version (`<name>_<colour>`); null when it has none.
String? cleanLookName(String name) {
  for (final MapEntry(key: base, value: clean) in cleanLooks.entries) {
    if (name == base) return clean.name;
    for (final tint in shootingTints.keys) {
      if (name == '${base}_$tint') return '${clean.name}_$tint';
    }
  }
  return null;
}

/// The clean look of [fx], in its colour; null when it has none.
VfxEffect? cleanLookOf(VfxEffect fx) {
  final name = cleanLookName(fx.name);
  if (name == null) return null;
  final clean = cleanLooks.values.firstWhere((c) => name.startsWith(c.name));
  return clean.withTint(
    fx.tint,
    suffix: name == clean.name ? null : name.substring(clean.name.length + 1),
  );
}

/// The effect the clean look [name] is of, in the same colour; null when
/// it is no clean look.
String? cleanLookSource(String name) {
  for (final MapEntry(key: base, value: clean) in cleanLooks.entries) {
    if (name == clean.name) return base;
    for (final tint in shootingTints.keys) {
      if (name == '${clean.name}_$tint') return '${base}_$tint';
    }
  }
  return null;
}
