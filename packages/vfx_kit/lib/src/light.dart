// What of an effect takes the scene's light and what glows by itself, so
// that at night smoke goes dark and fire does not (EXPORTS.md, Effects:
// Light). Every layer (emitter) has its own; it is worked out from what
// the layer is: first what its effect is made of (matter, energy, or a
// fire or shot with both in it), then its sprite, then, in fires and
// shots, its colours.
import 'dart:math' as math;
import 'dart:typed_data';

import 'effect.dart';
import 'render.dart';

/// Where the light on a layer comes from.
enum EffectLight {
  /// It takes the scene's light: smoke, dust, water, dirt, debris.
  scene,

  /// It glows by itself, day and night: fire, sparks, flashes, magic.
  glow,

  /// Smoke lit from inside by its own fire: it glows while it burns and
  /// takes the scene's light when it is only smoke ([LayerLight.over]).
  burning,
}

/// How one layer is lit.
class LayerLight {
  const LayerLight._(this.light, [this.over = const []]);
  static const scene = LayerLight._(EffectLight.scene);
  static const glow = LayerLight._(EffectLight.glow);

  final EffectLight light;

  /// [EffectLight.burning]: how much it glows (1: wholly, 0: it takes the
  /// scene's light) over each particle's life.
  final List<Key<double>> over;

  /// How much it glows at [life] (0..1).
  double at(double life) {
    switch (light) {
      case EffectLight.scene:
        return 0;
      case EffectLight.glow:
        return 1;
      case EffectLight.burning:
        if (life <= over.first.t) return over.first.value;
        for (var i = 1; i < over.length; i++) {
          final a = over[i - 1], b = over[i];
          if (life > b.t) continue;
          return b.t <= a.t
              ? b.value
              : a.value + (b.value - a.value) * (life - a.t) / (b.t - a.t);
        }
        return over.last.value;
    }
  }

  Map<String, Object?> toJson() => {
    'light': light.name,
    if (light == EffectLight.burning)
      'glowOverLife': [
        for (final k in over) [k.t, (k.value * 1000).round() / 1000],
      ],
  };
}

/// How a whole effect's picture is lit.
enum PictureLight {
  /// All of it takes the scene's light.
  scene,

  /// All of it glows.
  glow,

  /// Some of it glows: its glow picture says where ([FxImage.glow]).
  mixed,
}

/// Effects made of matter: nothing in them glows, whatever its colour.
final _matter = RegExp(
  '^(blood_|spray_|splash_|water_|trail_|tyre_|car_steam|car_oil|tears_|'
  'washer|rain|snow|blizzard|fog_|leaves_|step_|footstep|landing_|door_dust|'
  'confetti|dust_|sandstorm|skid_|oil_|casings_|bolts_|rust_|shadow_mist|'
  'steam_|food_steam|chimney|bin_flies|web_|spit_|stomp_|dive_|miss_|'
  'heat_shimmer|wreck_dust|debris_plastic|debris_glass|bullet_hit_flesh|'
  'acid_|smoke_|summon_|spore_|poison_breath|ice_breath|gun_smoke|'
  'vape_(water|earth|ice|blizzard|wind|poison|toxic|ring|jelly|french))',
);

/// Effects that are light or a sign over someone: all of them glows, a
/// dark line round it included.
final _energy = RegExp(
  '^(status_|buff_|debuff_|sleep_|poison_bubbles|boost_arrow|speed_lines|'
  'car_bonk|vape_holy|vape_radiant|muzzle_flash_energy|energy_|gun_charge|'
  'gun_flash|reload_glint|bullet_hit_shield|shield_|fireflies|door_light|'
  'stab_|claw_|bite_|whip_|blunt_heavy|drain_|roar_|boss_end|enemy_fade|'
  'machine_shock)',
);

/// Layers of an effect that are not what the rest of it is: its name's
/// start, the sprites, and what they are.
final _apart = <(RegExp, Set<SpriteShape>, LayerLight)>[
  // The glints a summoned monster comes out of the smoke with.
  (RegExp('^summon_'), {SpriteShape.star}, LayerLight.glow),
  // Torn metal and its shine (its sparks glow).
  (
    RegExp('^debris_metal'),
    {SpriteShape.shard, SpriteShape.star},
    LayerLight.scene,
  ),
  // The glow round an arc in a burning wire's smoke.
  (RegExp('^fire_(electrical|part_arcs)'), {SpriteShape.puff}, LayerLight.glow),
  // Feathers of fire.
  (RegExp('^phoenix'), {SpriteShape.feather}, LayerLight.glow),
  // The poison round's own glow, in its gas.
  (RegExp('^gun_poison_(shot|fly)'), {SpriteShape.dot}, LayerLight.glow),
];

/// The painted bodies of rockets, missiles and shells in flight (dots, as
/// their flames' cores are), by their colours.
final _shells = RegExp('^(rocket_|missile_|cannon_shell|sky_strike)');
const _painted = {
  0x7C8494, 0xF4F0E8, 0xE83828, // the rocket
  0x5C646C, 0xC8D2BC, 0xE8C020, 0x3C4250, // the missile
  0x3C3430, 0xF0D8A0, 0x3C4048, // the shells
};

/// Clouds: lit unless they burn.
const _clouds = {SpriteShape.billow, SpriteShape.puff, SpriteShape.torus};

/// Solid or wet things: lit whatever their colour.
const _solid = {
  SpriteShape.rock,
  SpriteShape.coin,
  SpriteShape.feather,
  SpriteShape.drop,
};

(double, double, double) _rgb(int c) =>
    ((c >> 16 & 255) / 255, (c >> 8 & 255) / 255, (c & 255) / 255);

/// How much a fire's colour glows: orange and yellow wholly, dull red
/// partly, grey not at all.
double _heat(int c) {
  final (r, g, b) = _rgb(c);
  if (r < 0.2 || r < g || g < b) return 0;
  final depth = (r - b) / r;
  if (depth < 0.45) return 0;
  if (r >= 0.85) return 1;
  return depth < 0.7 ? 0 : ((r - 0.2) / 0.6).clamp(0.0, 1.0);
}

bool _whiteHot(int c) {
  final (r, g, b) = _rgb(c);
  return r >= 0.95 && math.min(g, b) >= 0.6;
}

/// The keys of [em]'s colour that are seen.
Iterable<int> _seen(Emitter em) =>
    em.colour.map((k) => k.value).where((c) => c >>> 24 > 8);

/// Bright enough to be a light: hot, or near white, or a strong colour.
bool _bright(Emitter em) => _seen(em).any((c) {
  final (r, g, b) = _rgb(c);
  final most = math.max(r, math.max(g, b));
  final least = math.min(r, math.min(g, b));
  return _heat(c) >= 0.7 ||
      most >= 0.9 ||
      most >= 0.75 && (most - least) / most >= 0.7;
});

/// How a cloud is lit: by its fire while its colour is a fire's.
LayerLight _cloud(Emitter em) {
  if (!_seen(em).any((c) => _heat(c) > 0)) return LayerLight.scene;
  final over = [
    for (final k in em.colour)
      Key(k.t, _whiteHot(k.value) ? 1.0 : _heat(k.value)),
  ];
  if (over.every((k) => k.value >= 0.999)) return LayerLight.glow;
  return LayerLight._(EffectLight.burning, over);
}

/// How [em], a layer of [fx], is lit.
LayerLight layerLight(VfxEffect fx, Emitter em) {
  // (Added to the scene: light, by what it is; but clear water is drawn
  // so too.)
  if (fx.blend == BlendMode.additive) {
    return _matter.hasMatch(fx.name) ? LayerLight.scene : LayerLight.glow;
  }
  for (final (name, sprites, light) in _apart) {
    if (sprites.contains(em.sprite) && name.hasMatch(fx.name)) return light;
  }
  if (em.sprite == SpriteShape.dot &&
      _shells.hasMatch(fx.name) &&
      _painted.contains(em.colour.first.value & 0xFFFFFF)) {
    return LayerLight.scene;
  }
  if (_energy.hasMatch(fx.name)) return LayerLight.glow;
  // (Fire and lightning, in anything.)
  if (const {
    SpriteShape.flame,
    SpriteShape.bolt,
    SpriteShape.zap,
  }.contains(em.sprite)) {
    return LayerLight.glow;
  }
  if (_matter.hasMatch(fx.name) || _solid.contains(em.sprite)) {
    return LayerLight.scene;
  }
  if (_clouds.contains(em.sprite)) return _cloud(em);
  // (A wave's or a gust's curl; a fire's is a flame.)
  if (em.sprite == SpriteShape.crest) {
    return _seen(em).any((c) => _heat(c) > 0)
        ? LayerLight.glow
        : LayerLight.scene;
  }
  return _bright(em) ? LayerLight.glow : LayerLight.scene;
}

/// How [fx]'s picture is lit.
PictureLight pictureLight(VfxEffect fx) {
  final all = {for (final e in fx.emitters) layerLight(fx, e).light};
  if (all.length == 1 && all.first != EffectLight.burning) {
    return all.first == EffectLight.glow
        ? PictureLight.glow
        : PictureLight.scene;
  }
  return PictureLight.mixed;
}

/// [f], a picture of [fx], as it looks where the scene's light on things
/// is [light] (0xAARRGGBB: an area's `onThings.multiply`): what glows as
/// it is, the rest times the light.
FxImage litImage(VfxEffect fx, FxImage f, int light) {
  final how = pictureLight(fx);
  if (how == PictureLight.glow || light & 0xFFFFFF == 0xFFFFFF) return f;
  final out = FxImage(f.width, f.height)..glow = f.glow;
  final glow = f.glow;
  final by = [light >> 16 & 255, light >> 8 & 255, light & 255];
  for (var i = 0; i < f.width * f.height; i++) {
    final g = glow == null ? 0 : glow[i];
    for (var c = 0; c < 3; c++) {
      out.rgba[i * 4 + c] =
          (f.rgba[i * 4 + c] * (by[c] * (255 - g) + 255 * g) / 65025).round();
    }
    out.rgba[i * 4 + 3] = f.rgba[i * 4 + 3];
  }
  return out;
}

/// The glow picture of [f] (one with [FxImage.glow]): white where it
/// glows, black where it takes the scene's light; nothing where [f] is
/// not seen.
FxImage glowImage(FxImage f) {
  final out = FxImage(f.width, f.height);
  final glow = f.glow!;
  for (var i = 0; i < glow.length; i++) {
    if (f.rgba[i * 4 + 3] == 0) continue;
    out.rgba.fillRange(i * 4, i * 4 + 3, glow[i]);
    out.rgba[i * 4 + 3] = 255;
  }
  return out;
}

/// How much of what is seen of each [frames] glows, 0..1.
List<double> glowFrames(Iterable<FxImage> frames) => [
  for (final f in frames) _glows(f.rgba, f.glow!),
];

double _glows(Uint8List rgba, Uint8List glow) {
  var all = 0.0, on = 0.0;
  for (var i = 0; i < glow.length; i++) {
    final a = rgba[i * 4 + 3];
    all += a;
    on += a * glow[i] / 255;
  }
  return all == 0 ? 0 : (on / all * 1000).round() / 1000;
}
