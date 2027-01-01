// Flush-surface check for rooms (package:engine3d/flush_check.dart):
// every catalogue object shut and open, room shells with each kind of
// opening and every finish, and the ready-made rooms
// (test/flush_subjects.dart: a new object, finish or sample is in it by
// itself), each drawn from 16 turns at 3 heights from above, the
// engine's order against a depth-buffered drawing of the same
// triangles. Wrong pixels per 10000 of the model's must stay under its
// limit (measured 2026-12-09 after the sort groups and the flush fixes;
// before them the TV was at 620, the bed 944, the mug 1887), and no two
// triangles of an object or a shell may lie flat on each other
// (docs/MODEL_RULES.md). tool/flush_measure_test.dart prints them all.
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart'
    show apartmentBuilding, dungeonBuildings;

import 'flush_subjects.dart';

/// Wrong pixels per 10000, at most (the rest: [_newLimit]).
const _limits = <String, int>{
  'obj:plant': 13,
  'obj:crate:open': 7,
  // (Shells measured again 2026-12-09 after the walls closed all four
  // corners (bigger spaces): every one the same or lower.)
  'shell:start:concrete': 4,
  'shell:doorOpenIn:cream': 9,
  'shell:doorOpenOut:white': 5,
  'shell:windows:mint': 5,
  'shell:wideWindow:stripes': 5,
  'shell:doorsAround:brick': 13,
  // (The same four doors on the photo enamel tiles, whose grout shows
  // the doors' edges as brick does: 12.6, 2026-12-13.)
  'shell:doorsAround:phEnamelTiles': 13,
  // (The same four plain doors on the paper ceiling's pattern, a pairing
  // the shell list reached once the dungeon finishes made it longer:
  // 12.6 again, 2026-12-20.)
  'shell:doorsAround:phPaperCeiling': 13,
  // (The same four plain doors on the stripes wallpaper, a pairing the
  // shell list reached once the beach sands made the finishes longer:
  // 12.6 again, 2026-12-21.)
  'shell:doorsAround:stripes': 13,
  // (The plain door shell open again, on the star wallpaper: the plain
  // door's own numbers, 9 on cream above.)
  'shell:doorOpenIn:pkPaperStars': 9,
  'shell:start:whitePlaster': 4,
  'shell:start:pkPaperOrbit': 4,
  'room:Living room': 6,
  'room:Office lobby': 4,
  'room:Bedroom': 14,
  // (The biplane rides, measured 2026-12-09: six planes' struts, rails
  // and arm lamps seen small from the check's distance; each plane by
  // itself is under 1.)
  'obj:rdBiplanes': 6,
  'obj:rdBiplanesB': 7,
  // (The dark woods, measured 2026-12-30: blades, needles and bare
  // branches that go through each other, as in a real clump. Every pair
  // of faces is sorted already; two that cut through each other, or a
  // ring of leaves each in front of the next, have no right order. To
  // cut them all where they cross would be about four times the
  // triangles in every patch, for the depth-buffered picture too, which
  // needs none of it. Of the pixels these pieces cover 0.1 to 0.7 in a
  // hundred show a clearly other shade; looked at close, turning, beside
  // the depth-buffered picture. The knee grass was 565 before its lawn
  // sorted under it and its blades started where they leave it.)
  'obj:ntdPineTall': 130,
  'obj:ntdPineBroad': 114,
  'obj:ntdPineLean': 119,
  // (A young one, as its elders; measured 2026-12-31.)
  'obj:ntdPineYoung': 115,
  'obj:ntdPineWall': 58,
  'obj:ntdDeadClaw': 158,
  'obj:ntdDeadForked': 187,
  'obj:ntdDeadLean': 140,
  'obj:ntdGrassKnee': 38,
  'obj:ntdGrassKnee2': 28,
  'obj:ntdGrassDeep': 112,
  'obj:ntdGrassDeep2': 89,
  'obj:ntdGrassHead': 97,
  'obj:ntdGrassHead2': 76,
  'obj:ntdCattails': 483,
  'obj:ntdReedClump': 170,
  'obj:ntdCattailBank': 155,
  // (The grass along its lip, measured 2026-12-31: blades through blades,
  // as above; its soil and turf by themselves draw in order.)
  'obj:ntdEarthBank': 55,
};

/// A subject not in [_limits]: an object or a shell, a full room.
int _newLimit(String name) => name.startsWith('room:') ? 25 : 5;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('rooms and their objects draw their layers in order', () async {
    final bad = <String>[];
    for (final s in [...objectSubjects(), ...await roomSubjects()]) {
      final r = checkSubject(s);
      if (r.per10k > (_limits[s.name] ?? _newLimit(s.name)) ||
          r.coplanar * 1e4 > 0.5) {
        bad.add('$r');
      }
      s.dispose?.call();
    }
    expect(bad, isEmpty);
  }, timeout: const Timeout(Duration(minutes: 25)));

  // The building generator's rooms (Sunny Court: 24 units, halls and
  // stairwells), each a full room.
  test("the apartment building's rooms draw in order", () async {
    final bad = <String>[];
    for (final r in apartmentBuilding.rooms) {
      final s = await roomSubject('room:${r.design.name}', r.design);
      final res = checkSubject(s);
      if (res.per10k > _newLimit(s.name)) bad.add('$res');
      s.dispose?.call();
    }
    expect(bad, isEmpty);
  }, timeout: const Timeout(Duration(minutes: 10)));

  // The dungeons' rooms (caves, ruins, sewers, factories): every room a
  // full room, its ledge, passages and chests too.
  test("the dungeons' rooms draw in order", () async {
    final bad = <String>[];
    for (final b in dungeonBuildings) {
      for (final r in b.rooms) {
        final s = await roomSubject('room:${r.design.name}', r.design);
        final res = checkSubject(s);
        if (res.per10k > _newLimit(s.name) || res.coplanar * 1e4 > 0.5) {
          bad.add('$res');
        }
        s.dispose?.call();
      }
    }
    expect(bad, isEmpty);
  }, timeout: const Timeout(Duration(minutes: 10)));
}
