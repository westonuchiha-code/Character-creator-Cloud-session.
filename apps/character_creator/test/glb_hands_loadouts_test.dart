// Hands and loadouts in the character .glb (EXPORTS.md, Hands; Loadouts):
// each clip names the hand shapes it is posed for (the character's own in
// its own clips; a fist where it holds a prop, as drinkPotion's bottle;
// the loadout's in another loadout's variants) and what gear it expects
// on which attach node; the "All loadouts" option adds every other
// loadout's `<id>@<loadout>` clips (a vape wand's spells too), posed as a
// character really carrying that gear is.
import 'dart:convert';
import 'dart:typed_data';

import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/moves/moves_vape.dart' show vapeTiming;
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> _json(Uint8List glb) {
  final len = ByteData.sublistView(glb).getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(glb.sublist(20, 20 + len)))
      as Map<String, Object?>;
}

const _sword = WeaponDesign('shortSword', 'steel');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test("a potion clip's hands say R fist; the rest the hands it has", () {
    for (final d in facetBaseDesigns) {
      final model = buildModelJob((d.toJson(), FacetLook.ps1.index));
      final clips = {for (final c in glbClips(model)) c.name: c};
      expect(clips['drinkPotion']!.extras['hands'], {'L': 'open', 'R': 'fist'});
      expect(clips['idle']!.extras['hands'], {'L': 'open', 'R': 'open'});
      expect(clips['idle']!.extras['carry'], isEmpty);
    }
  });

  test('the file names its hands and each clip\'s, armed', () {
    final d = junoDesign.withWeapon(WeaponCarry.rightHand, _sword);
    final glb = facetGlbJob((d.toJson(), FacetLook.ps1.index));
    final extras = _json(glb)['extras']! as Map;
    final hands = extras['hands']! as Map;
    expect(hands['default'], {'L': 'open', 'R': 'fist'});
    final clips = (extras['clips']! as Map).cast<String, Map>();
    expect(clips['battleIdle']!['hands'], {'L': 'open', 'R': 'fist'});
    expect(clips['battleIdle@sword']!['hands'], {'L': 'open', 'R': 'fist'});
    expect(clips['battleIdle@sword']!['carry'], {'grip_R': 'sword'});
    expect(clips['drinkPotion']!['hands'], {'L': 'open', 'R': 'fist'});
    // (Without the option, no other loadout's clips.)
    expect(clips.keys.where((n) => n.endsWith('@vape')), isEmpty);
    expect((extras['clipSet']! as Map).containsKey('allLoadouts'), isFalse);
  });

  test('all loadouts: every loadout\'s variants, its hands and gear', () {
    final d = junoDesign;
    final model = buildModelJob((d.toJson(), FacetLook.ps1.index));
    final own = glbClips(model);
    final every = glbClips(model, allLoadouts: true);
    final names = [for (final c in every) c.name];
    expect(names.toSet().length, names.length, reason: 'names unique');
    // The character's own clips come first, as they were.
    expect(names.take(own.length), [for (final c in own) c.name]);
    final byName = {for (final c in every) c.name: c};
    for (final l in Loadout.values) {
      if (l == Loadout.unarmed) continue;
      final ids = otherLoadoutIds(l);
      expect(ids, isNotEmpty, reason: l.name);
      for (final id in ids) {
        final c = byName['$id@${l.name}'];
        expect(c, isNotNull, reason: '$id@${l.name}');
        expect(c!.extras['loadout'], l.name);
        expect(c.extras['carry'], loadoutCarry(l));
        expect(c.extras['hands'], clipHands(id, loadoutHands(l)));
      }
    }
    // A vape wand's spells, posed for the wand, with their cues.
    for (final id in vapeTiming.keys) {
      final c = byName['$id@vape']!;
      expect(c.extras['hands'], {'L': 'open', 'R': 'claw'});
      expect(c.extras['carry'], {'grip_R': 'vapeWand'});
      expect(c.extras['events'], isNotNull);
    }
    expect(loadoutHands(Loadout.dualSword), {'L': 'fist', 'R': 'fist'});
    expect(loadoutHands(Loadout.swordShield), {'L': 'open', 'R': 'fist'});
    // A sword loadout's variant is posed as a character carrying a sword
    // has it.
    final armed = buildModelJob((
      d.withWeapon(WeaponCarry.rightHand, _sword).toJson(),
      FacetLook.ps1.index,
    ));
    final real = {
      for (final c in glbClips(armed, sword: true)) c.name: c,
    }['battleIdle@sword']!;
    final made = byName['battleIdle@sword']!;
    expect(made.times.length, real.times.length);
    for (final j in facetJoints) {
      final a = made.rotations[j]!, b = real.rotations[j]!;
      for (var i = 0; i < a.length; i++) {
        expect(a[i], closeTo(b[i], 0.02), reason: '$j $i');
      }
    }
    // The file says which clips each other loadout has.
    final set =
        glbClipSet(
              all: false,
              sword: false,
              shield: false,
              allLoadouts: true,
            )['clipSet']!
            as Map;
    final other = set['allLoadouts']! as Map;
    expect(other.keys, isNot(contains('unarmed')));
    expect((other['vape']! as Map)['hands'], {'L': 'open', 'R': 'claw'});
    expect(
      ((other['vape']! as Map)['clips']! as List),
      containsAll(vapeTiming.keys),
    );
  });
}
