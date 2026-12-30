// Room round a drawing. An effect is drawn in a square of its own
// (`VfxEffect.billboardMetres`, `pivotX`...); where something in
// it flies out of that square, its exported frame is bigger than the
// drawing, by the effect's [FrameRoom]. The drawing itself does not
// change: the same pixels at the same size, only no longer cut off, and
// the pivot still on the same drawn point.

/// How much wider than its drawing an effect's frame is on each side, in
/// pixels of a drawing [of] pixels square (the size it is exported at).
/// Whole dither cells (4 low-res pixels), so the dither falls as it did;
/// [left] + [right] = [top] + [bottom]: frames stay square.
class FrameRoom {
  final int of, left, top, right, bottom;

  const FrameRoom(this.of, this.left, this.top, this.right, this.bottom)
    : assert(left + right == top + bottom, 'a frame is square');

  static const none = FrameRoom(1, 0, 0, 0, 0);

  bool get isNone => across == 0;

  /// The room on both sides together.
  int get across => left + right;

  /// The rooms (left, top, all across) in low-res pixels, round a drawing
  /// [n] of them square.
  (int, int, int) cells(int n) => (
    (left * n / of).round(),
    (top * n / of).round(),
    (across * n / of).round(),
  );

  List<int> toJson() => [of, left, top, right, bottom];

  factory FrameRoom.fromJson(List<Object?> j) {
    final v = j.cast<num>();
    return FrameRoom(
      v[0].toInt(),
      v[1].toInt(),
      v[2].toInt(),
      v[3].toInt(),
      v[4].toInt(),
    );
  }
}

/// The effects that need room, by name (a recoloured one keeps its own's):
/// measured, and held by test/room_test.dart.
const vfxRooms = <String, FrameRoom>{
  'hit_spark': FrameRoom(64, 8, 8, 8, 8),
  'smoke_jet': FrameRoom(64, 8, 8, 8, 8),
  'smoke_haze': FrameRoom(64, 0, 8, 16, 8),
  'summon_materialise': FrameRoom(64, 8, 8, 8, 8),
  'summon_fog': FrameRoom(64, 8, 8, 8, 8),
  'summon_portal': FrameRoom(64, 8, 8, 8, 8),
  'vape_lightning': FrameRoom(64, 8, 8, 8, 8),
  'vape_water': FrameRoom(64, 8, 8, 8, 8),
  'vape_fire': FrameRoom(64, 8, 8, 8, 8),
  'vape_earth': FrameRoom(64, 8, 8, 24, 24),
  'vape_ice': FrameRoom(64, 16, 0, 16, 32),
  'vape_holy': FrameRoom(64, 8, 0, 8, 16),
  'vape_dark': FrameRoom(64, 8, 8, 8, 8),
  'vape_revive': FrameRoom(64, 8, 8, 8, 8),
  'level_up': FrameRoom(64, 8, 0, 8, 16),
  'vape_fire_big': FrameRoom(64, 8, 0, 8, 16),
  'vape_ice_big': FrameRoom(64, 24, 8, 24, 40),
  'vape_lightning_big': FrameRoom(64, 8, 8, 8, 8),
  'vape_water_big': FrameRoom(64, 24, 24, 24, 24),
  'vape_earth_big': FrameRoom(64, 40, 16, 24, 48),
  'confuse_swirl': FrameRoom(64, 8, 8, 8, 8),
  'teleport_in': FrameRoom(64, 8, 8, 8, 8),
  'teleport_out': FrameRoom(64, 8, 0, 8, 16),
  'vape_holy_big': FrameRoom(64, 8, 0, 8, 16),
  'vape_dark_big': FrameRoom(64, 16, 16, 16, 16),
  'miss_whiff': FrameRoom(64, 16, 8, 0, 8),
  'vape_blizzard': FrameRoom(64, 8, 8, 8, 8),
  'vape_radiant': FrameRoom(64, 8, 8, 8, 8),
  'vape_ring_shot_cast': FrameRoom(64, 8, 8, 8, 8),
  'vape_jellyfish_cast': FrameRoom(64, 8, 8, 8, 8),
  'ko_spiral': FrameRoom(64, 8, 8, 8, 8),
  'revive_beam': FrameRoom(64, 8, 0, 8, 16),
  'level_up_column': FrameRoom(64, 8, 8, 8, 8),
  'save_crystal_glow': FrameRoom(64, 8, 0, 8, 16),
  'fire_stream': FrameRoom(64, 8, 8, 8, 8),
  'energy_slash': FrameRoom(64, 8, 8, 8, 8),
  'energy_pillar': FrameRoom(64, 8, 8, 8, 8),
  'exit_column': FrameRoom(64, 8, 8, 8, 8),
  'fire_wood_ablaze': FrameRoom(64, 8, 8, 8, 8),
  'rim_sparks_light': FrameRoom(48, 8, 8, 8, 8),
  'rim_sparks': FrameRoom(96, 8, 8, 8, 8),
  'rim_sparks_shower': FrameRoom(176, 8, 4, 8, 12),
  'rim_sparks_light_end': FrameRoom(40, 4, 4, 4, 4),
  'rim_sparks_end': FrameRoom(80, 8, 8, 8, 8),
  'rim_sparks_shower_end': FrameRoom(128, 8, 0, 8, 16),
  'car_steam_puff': FrameRoom(64, 8, 8, 8, 8),
  'scrape_sparks_light': FrameRoom(64, 8, 8, 8, 8),
  'scrape_sparks_medium': FrameRoom(112, 8, 4, 8, 12),
  'scrape_sparks_heavy': FrameRoom(176, 16, 12, 16, 20),
  'scrape_sparks_light_end': FrameRoom(64, 8, 8, 8, 8),
  'scrape_sparks_medium_end': FrameRoom(80, 8, 8, 8, 8),
  'scrape_sparks_heavy_end': FrameRoom(112, 8, 8, 8, 8),
  'spray_dirt': FrameRoom(144, 8, 8, 8, 8),
  'spray_gravel': FrameRoom(144, 68, 40, 12, 40),
  'spray_grass': FrameRoom(144, 16, 12, 16, 20),
  'spray_dirt_end': FrameRoom(112, 8, 8, 8, 8),
  'spray_gravel_end': FrameRoom(112, 8, 4, 8, 12),
  'spray_grass_end': FrameRoom(112, 16, 8, 16, 24),
  'debris_glass': FrameRoom(160, 24, 16, 24, 32),
  'debris_plastic': FrameRoom(160, 68, 0, 60, 128),
  'debris_metal': FrameRoom(160, 56, 12, 56, 100),
  'debris_wood': FrameRoom(160, 64, 0, 64, 128),
  'wreck_flash': FrameRoom(192, 8, 0, 8, 16),
  'wreck_fireball': FrameRoom(192, 16, 32, 16, 0),
  'wreck_dust': FrameRoom(192, 8, 8, 8, 8),
  'wreck_debris': FrameRoom(192, 44, 12, 36, 68),
  'muzzle_flash_small': FrameRoom(64, 8, 8, 8, 8),
  'muzzle_flash_rapid': FrameRoom(64, 8, 8, 8, 8),
  'muzzle_flash_shotgun': FrameRoom(96, 8, 8, 8, 8),
  'blast_small': FrameRoom(96, 16, 8, 0, 8),
  'blast_medium': FrameRoom(128, 8, 8, 8, 8),
  'blast_large': FrameRoom(192, 8, 8, 8, 8),
  'bullet_hit_metal': FrameRoom(64, 8, 8, 8, 8),
  'bullet_hit_flesh': FrameRoom(64, 16, 8, 0, 8),
  'dust_devil': FrameRoom(128, 8, 8, 8, 8),
  'machine_die': FrameRoom(96, 24, 16, 8, 16),
  'acid_splash': FrameRoom(64, 8, 8, 8, 8),
  'casings_burst': FrameRoom(64, 8, 8, 8, 8),
  'casings_stream': FrameRoom(64, 8, 8, 8, 8),
  'sky_strike': FrameRoom(192, 24, 16, 8, 16),
  'wall_sparks': FrameRoom(96, 8, 8, 8, 8),
  'boss_end': FrameRoom(160, 8, 8, 8, 8),
  'vape_holy_small': FrameRoom(64, 8, 8, 8, 8),
  'vape_dark_small': FrameRoom(64, 8, 8, 8, 8),
  'junk_sparks': FrameRoom(96, 16, 0, 16, 32),
  'junk_sparks_heavy': FrameRoom(160, 40, 0, 24, 64),
  'oil_spurt': FrameRoom(96, 8, 0, 8, 16),
  'rust_puff': FrameRoom(128, 8, 0, 8, 16),
};
