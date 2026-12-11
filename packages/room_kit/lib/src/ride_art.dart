part of 'skater_art.dart';

/// The fun park's ride pictures (ride_graphics.dart): each an editable
/// Pixel Forge file in assets/art (`rd_*.pixelforge.json`).
final Map<String, RoomTexture> _rideTextures = {
  'rd_checks': _drawn('rd_checks', 16, 16, rideChecksArt),
  'rd_plat': _drawn(
    'rd_plat',
    16,
    16,
    () => rideChecksArt(dark: rideLilacDark, light: 0xFFC8B8E0),
  ),
  'rd_bulbs': _drawn('rd_bulbs', 8, 4, bulbTrimArt),
  'rd_skirt': _drawn('rd_skirt', 16, 8, skirtLampsArt),
  'rd_valance': _drawn('rd_valance', 48, 24, valanceArt),
  'rd_scallop': _drawn('rd_scallop', 48, 8, scallopArt),
  'rd_crown': _drawn('rd_crown', 24, 12, crownArt),
  'rd_canopy': _drawn('rd_canopy', 16, 16, canopyArt),
  'rd_column': _drawn('rd_column', 24, 48, columnArt),
  'rd_deck': _drawn('rd_deck', 32, 32, deckPlanksArt),
  'rd_chariot': _drawn('rd_chariot', 40, 24, chariotSideArt),
  'rd_fin': _drawn('rd_fin', 20, 16, dragonFinArt),
  'rd_car_side': _drawn('rd_car_side', 72, 16, carSideArt),
  'rd_car_end': _drawn(
    'rd_car_end',
    34,
    16,
    () => carSideArt(w: 34, medallions: 1),
  ),
  'rd_arch': _drawn('rd_arch', 16, 20, archArt),
  'rd_frame': _drawn('rd_frame', 32, 8, engineFrameArt),
  'rd_pilot': _drawn('rd_pilot', 8, 16, pilotArt),
  // (Plane n's sides in the nth colourway; the first's wing and tail
  // keep their old names.)
  for (var n = 1; n <= 6; n++)
    'rd_plane_$n': _drawn(
      'rd_plane_$n',
      40,
      16,
      () => planeSideArt(n, planeLooks[n - 1]),
    ),
  'rd_wing': _drawn('rd_wing', 32, 16, wingArt),
  'rd_tail': _drawn('rd_tail', 16, 16, tailArt),
  for (final l in planeLooks.skip(1)) ...{
    'rd_wing_${l.id}': _drawn('rd_wing_${l.id}', 32, 16, () => wingArt(l)),
    'rd_tail_${l.id}': _drawn('rd_tail_${l.id}', 16, 16, () => tailArt(l)),
  },
  'rd_ring': _drawn('rd_ring', 16, 16, planeRingArt),
  'rd_ribs': _drawn('rd_ribs', 16, 16, seatRibsArt),
  'rd_grille': _drawn('rd_grille', 20, 16, grilleArt),
  'rd_plate': _drawn('rd_plate', 20, 8, plateArt),
  'rd_rink': _drawn('rd_rink', 64, 64, rinkFloorArt),
  'rd_lane': _drawn('rd_lane', 32, 32, laneArt),
};
