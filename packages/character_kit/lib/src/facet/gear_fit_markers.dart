// Fit markers of what is carried (EXPORTS.md, Fit markers:
// `fitMarkers.gear`): gear that is not made for the body carrying it.
// Nothing is refused: the character carries it all the same, and the page
// and the files say so.
import 'weapons.dart';

/// The profile's name under `extras.fitMarkers`.
const gearFitProfile = 'gear';

/// Which bodies the guns are made for, as a gun's own file says it
/// (`extras.gun.bodies`).
const gunBodies = {'realistic': 'green', 'anime': 'red'};

/// What to say about [w] carried by an anime character; null when it is
/// made for one.
String? animeGearNote(WeaponDesign? w) =>
    w?.weaponTypeOf?.kind != WeaponKind.gun
    ? null
    : 'The ${w!.weaponTypeOf!.label} is not compatible with anime bodies.';

/// An anime character's `fitMarkers.gear` for what it carries ([carried],
/// by hand: `R`, `L`); null when all of it is made for an anime body.
Map<String, Object?>? animeGearFit(Map<String, WeaponDesign?> carried) {
  final conflicts = [
    for (final e in carried.entries)
      if (animeGearNote(e.value) case final says?)
        {
          'code': 'gunNotForAnimeBody',
          'level': gunBodies['anime'],
          'part': 'hand ${e.key}',
          'into': e.value!.type,
          'says': says,
        },
  ];
  if (conflicts.isEmpty) return null;
  return {
    'profile': gearFitProfile,
    'version': 'fit-profile/1',
    'blocks': false,
    'marker': 'red',
    'conflicts': conflicts,
  };
}
