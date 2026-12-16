// The battle moves a JRPG fight needs (EXPORTS.md, the game set's battle
// clips) are in every base's .glb as named clips: each base (Juno, Kei,
// Bo) exported with a sword and a shield, read back with engine3d's glTF
// reader, has every battle clip under its name with the move's length and
// loop flag, its sword-and-shield variant beside it, and the steps, the
// flight and the item use say what a game needs (root motion, the potion).
import 'dart:convert';
import 'dart:typed_data';

import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/moves/moves.dart' show moveById;
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

/// Every battle move a fight needs: (clip name, loops, group).
const battleNeeds = <(String, bool, String)>[
  ('battleEnter', false, 'enter'),
  ('battleIdle', true, 'idle'),
  ('lowHealth', true, 'status'),
  ('stepForward', false, 'step'),
  ('stepBack', false, 'step'),
  ('attack', false, 'attack'),
  ('special', false, 'attack'),
  ('swordCut', false, 'attack'),
  ('punch', false, 'attack'),
  ('kick', false, 'attack'),
  ('castChant', true, 'magic'),
  ('castMagic', false, 'magic'),
  ('heal', false, 'magic'),
  ('defendMagic', false, 'magic'),
  ('summon', false, 'summon'),
  ('useItem', false, 'item'),
  ('throwItem', false, 'item'),
  ('guard', true, 'guard'),
  ('dodgeStep', false, 'dodge'),
  ('hit', false, 'damage'),
  ('hitHeavy', false, 'damage'),
  ('knockedBack', false, 'knockback'),
  ('ko', false, 'down'),
  ('koLying', true, 'down'),
  ('dead', true, 'down'),
  ('revive', false, 'down'),
  ('victory', false, 'victory'),
  ('flee', false, 'flee'),
  ('fleeRun', true, 'flee'),
];

Map<String, Object?> _json(Uint8List glb) {
  final len = ByteData.sublistView(glb).getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(glb.sublist(20, 20 + len)))
      as Map<String, Object?>;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final base in facetBaseDesigns) {
    test('${base.name}: every battle move is a named clip', () async {
      final d = base
          .withWeapon(WeaponCarry.rightHand, const WeaponDesign('shortSword'))
          .withWeapon(
            WeaponCarry.leftForearm,
            const WeaponDesign('roundShield'),
          );
      expect(designLoadout(d), Loadout.swordShield);
      final glb = facetGlbJob((d.toJson(), FacetLook.ps1.index));
      final json = _json(glb);
      final anims = {
        for (final a in json['animations'] as List)
          (a as Map)['name'] as String: a['extras'] as Map,
      };
      final side = {
        for (final c in (glbClipsSidecar(glb)!['clips'] as List).cast<Map>())
          c['name'] as String: c,
      };
      final loaded = await loadGltfModel(glb, name: base.name);

      for (final (id, loop, group) in battleNeeds) {
        final m = moveById(id)!;
        expect(m.loop, loop, reason: id);
        for (final name in [id, '$id@swordShield']) {
          // (Moves posed for no gear have no variant: punch, kick, dead,
          // revive.)
          if (name.contains('@') &&
              !hasLoadoutVariant(id, Loadout.swordShield)) {
            expect(anims.containsKey(name), isFalse, reason: name);
            continue;
          }
          final e = anims[name];
          expect(e, isNotNull, reason: name);
          expect(e!['loop'], loop, reason: name);
          expect(e['scene'], 'battle', reason: name);
          expect(e['group'], group, reason: name);
          expect(e['duration'] as num, closeTo(m.duration, 1e-3), reason: name);
          expect(side[name]?['loop'], loop, reason: name);
          final clip = loaded.animations[name];
          expect(clip, isNotNull, reason: name);
          expect(clip!.duration, closeTo(m.duration, 1e-3), reason: name);
        }
      }

      // The steps move the root ahead and back (0.4 m on Juno, scaled
      // with the body: the kid's are shorter); the flight turns it and
      // runs; the entry stays on the spot.
      final fwd = anims['stepForward']!['rootOffset'] as List;
      final back = anims['stepBack']!['rootOffset'] as List;
      expect((fwd[1] as num).toDouble(), inInclusiveRange(0.2, 0.5));
      expect((back[1] as num).toDouble(), inInclusiveRange(-0.5, -0.2));
      expect((fwd[0] as num).abs(), lessThan(0.05));
      expect(anims['flee']!['rootTurnDegrees'], 180);
      expect(anims['fleeRun']!['rootSpeed'] as num, greaterThan(1.8));
      expect(anims['battleEnter']!.containsKey('rootOffset'), isFalse);
      // The item use shows the potion in the left hand.
      final props = anims['useItem']!['props'] as List;
      expect((props.single as Map)['attach'], 'grip_L');
      final propSet = (json['extras'] as Map)['clipSet']['props'] as Map;
      expect(propSet['potionLeft']['clips'], ['useItem']);
    }, timeout: const Timeout(Duration(minutes: 5)));
  }

  test('two swords do not hold up an item; a wand chants with its hand', () {
    expect(hasLoadoutVariant('useItem', Loadout.dualSword), isFalse);
    expect(hasLoadoutVariant('fleeRun', Loadout.dualSword), isTrue);
    expect(hasLoadoutVariant('castChant', Loadout.vape), isTrue);
    expect(hasLoadoutVariant('castChant', Loadout.dualSword), isFalse);
    expect(hasLoadoutVariant('useItem', Loadout.vape), isTrue);
  });
}
