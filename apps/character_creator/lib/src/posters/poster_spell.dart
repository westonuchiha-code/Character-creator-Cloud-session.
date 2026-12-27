// The spells a magic-wand ad can show: the vape magic of packages/vfx_kit
// (a cast blown from the mouth and its impact where it lands), each taken
// at the frame where it looks its fullest and cut to what was drawn, so a
// layout can lay the real game effect over the art.
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart' show imageFromArgb;
import 'package:vfx_kit/vfx_kit.dart';

/// A spell an ad can show: its cast (blown from the mouth, aimed right)
/// and its impact, the times each is taken at, and its colours (a [glow]
/// round it, a [core] for words and sparks).
class PosterSpell {
  const PosterSpell(
    this.id,
    this.label, {
    required this.cast,
    required this.impact,
    required this.castAt,
    required this.impactAt,
    required this.glow,
    required this.core,
  });

  final String id, label;
  final VfxEffect Function() cast, impact;
  final double castAt, impactAt;
  final ui.Color glow, core;
}

final posterSpells = <PosterSpell>[
  PosterSpell(
    'fire',
    'Fire',
    cast: () => vapeFireCast,
    impact: () => vapeFire,
    castAt: 0.66,
    impactAt: 0.5,
    glow: const ui.Color(0xFFFF5A1E),
    core: const ui.Color(0xFFFFE08A),
  ),
  PosterSpell(
    'ice',
    'Ice',
    cast: () => vapeIceCast,
    impact: () => vapeIce,
    castAt: 0.7,
    impactAt: 0.69,
    glow: const ui.Color(0xFF6ED0FF),
    core: const ui.Color(0xFFE8FAFF),
  ),
  PosterSpell(
    'lightning',
    'Lightning',
    cast: () => vapeLightningCast,
    impact: () => vapeLightning,
    castAt: 0.5,
    impactAt: 0.56,
    glow: const ui.Color(0xFFFFE04A),
    core: const ui.Color(0xFFFFFFE0),
  ),
  PosterSpell(
    'water',
    'Water',
    cast: () => vapeWaterCast,
    impact: () => vapeWater,
    castAt: 0.7,
    impactAt: 0.56,
    glow: const ui.Color(0xFF2A7CF0),
    core: const ui.Color(0xFFC8E8FF),
  ),
  PosterSpell(
    'earth',
    'Earth',
    cast: () => vapeEarthCast,
    impact: () => vapeEarth,
    castAt: 0.6,
    impactAt: 0.62,
    glow: const ui.Color(0xFFC89058),
    core: const ui.Color(0xFFF4E2C4),
  ),
  PosterSpell(
    'wind',
    'Wind',
    cast: () => vapeWindCast,
    impact: () => vapeWind,
    castAt: 0.5,
    impactAt: 0.44,
    glow: const ui.Color(0xFF7CF0C0),
    core: const ui.Color(0xFFF0FFF8),
  ),
  PosterSpell(
    'holy',
    'Holy',
    cast: () => vapeHolyCast,
    impact: () => vapeHoly,
    castAt: 0.7,
    impactAt: 0.75,
    glow: const ui.Color(0xFFFFE89A),
    core: const ui.Color(0xFFFFFFF4),
  ),
  PosterSpell(
    'dark',
    'Dark',
    cast: () => vapeDarkCast,
    impact: () => vapeDark,
    castAt: 0.72,
    impactAt: 0.5,
    glow: const ui.Color(0xFF9A5AF0),
    core: const ui.Color(0xFFE8D0FF),
  ),
  PosterSpell(
    'poison',
    'Poison',
    cast: () => vapePoisonCast,
    impact: () => vapePoison,
    castAt: 0.72,
    impactAt: 0.56,
    glow: const ui.Color(0xFF9CE030),
    core: const ui.Color(0xFFF0FFC0),
  ),
  PosterSpell(
    'heal',
    'Heal',
    cast: () => vapeHealCast,
    impact: () => vapeHeal,
    castAt: 0.8,
    impactAt: 0.71,
    glow: const ui.Color(0xFF6CF09A),
    core: const ui.Color(0xFFF0FFF0),
  ),
];

/// The spell [id] (null: none, or not one of [posterSpells]).
PosterSpell? posterSpell(String id) {
  for (final s in posterSpells) {
    if (s.id == id) return s;
  }
  return null;
}

/// One frame of an effect, cut to what was drawn: [pivot] is where the
/// effect's origin is (the mouth for a cast, the target for an impact)
/// and [metres] how many metres the picture's width covers.
class SpellCut {
  SpellCut(this.image, this.pivot, this.metres);
  final ui.Image image;
  final ui.Offset pivot;
  final double metres;

  /// Poster units per metre when drawn [width] units wide.
  double perMetre(double width) => width / metres;
}

/// A spell's two pictures.
class SpellShot {
  SpellShot(this.spell, this.cast, this.impact);
  final PosterSpell spell;
  final SpellCut cast, impact;

  void dispose() {
    cast.image.dispose();
    impact.image.dispose();
  }
}

/// [fx] at [t] seconds, its drawing [size] pixels square, cut to its drawn pixels.
Future<SpellCut> _cut(VfxEffect fx, double t, int size) async {
  final f = renderFrame(fx, t, size: size, room: true);
  // (The whole frame: the drawing and the room round it.)
  size = f.width;
  var x0 = size, y0 = size, x1 = -1, y1 = -1;
  for (var y = 0; y < size; y++) {
    for (var x = 0; x < size; x++) {
      if (f.rgba[(y * size + x) * 4 + 3] > 0) {
        if (x < x0) x0 = x;
        if (x > x1) x1 = x;
        if (y < y0) y0 = y;
        if (y > y1) y1 = y;
      }
    }
  }
  if (x1 < 0) (x0, y0, x1, y1) = (0, 0, 1, 1);
  final w = x1 - x0 + 1, h = y1 - y0 + 1;
  final px = Uint32List(w * h);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final i = ((y + y0) * size + x + x0) * 4;
      final a = f.rgba[i + 3];
      int p(int v) => (v * a + 127) ~/ 255;
      px[y * w + x] =
          a << 24 |
          p(f.rgba[i]) << 16 |
          p(f.rgba[i + 1]) << 8 |
          p(f.rgba[i + 2]);
    }
  }
  return SpellCut(
    await imageFromArgb(px, w, h),
    ui.Offset(fx.framePivotX * size - x0, fx.framePivotY * size - y0),
    fx.frameMetres * w / size,
  );
}

/// The pictures of spell [id] (null: no spell).
Future<SpellShot?> shootSpell(String id, {int size = 640}) async {
  final s = posterSpell(id);
  if (s == null) return null;
  return SpellShot(
    s,
    await _cut(s.cast(), s.castAt, size),
    await _cut(s.impact(), s.impactAt, size),
  );
}
