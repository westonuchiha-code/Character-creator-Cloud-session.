// Whether the carried gear is shown while a move plays: the one rule the
// Creator's stage and the exported clips share (EXPORTS.md "Gear held or
// stowed"). The stage puts the gear away for every move the loadout does
// not play ([gearSafe] false: dances, bows, drinking, sitting, and the
// field moves tagged unarmed, walk, run and idle among them); the .glb
// says the same in each clip's extras `gear` and in the `clipSet`.
import 'gear_moves.dart';

/// Whether the gear a character carrying [l] holds is put away while move
/// [id] plays. The Gear page's showcase keeps it in the hands.
bool gearStowed(String id, Loadout l) => id != gearStanceId && !gearSafe(id, l);

/// `held` or `stowed`: a clip's extras `gear`.
String gearState(String id, Loadout l) => gearStowed(id, l) ? 'stowed' : 'held';

/// The `clipSet` list: the move ids ([ids]) whose clips show the gear
/// (`held`) and those that put it away (`stowed`), for loadout [l].
Map<String, List<String>> gearClipSet(Iterable<String> ids, Loadout l) => {
  'held': [
    for (final id in ids)
      if (!gearStowed(id, l)) id,
  ],
  'stowed': [
    for (final id in ids)
      if (gearStowed(id, l)) id,
  ],
};
