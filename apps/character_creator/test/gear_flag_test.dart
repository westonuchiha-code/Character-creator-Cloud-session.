// Every exported clip says whether the carried gear is shown (EXPORTS.md
// "Gear held or stowed"), by the one rule the Creator's stage uses to put
// it away: `gearStowed` (stage.dart `_play`).
import 'dart:convert';
import 'dart:typed_data';

import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/moves/gear_can.g.dart';
import 'package:character_creator/src/moves/gear_moves.dart';
import 'package:character_creator/src/moves/gear_state.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';

import 'gear_can_common.dart';

Map<String, Object?> _json(Uint8List glb) {
  final len = ByteData.sublistView(glb).getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(glb.sublist(20, 20 + len)))
      as Map<String, Object?>;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the rule is the stage\'s: put away unless the loadout plays it', () {
    for (final l in Loadout.values) {
      for (final id in glbMoveIds(all: true, loadout: l)) {
        expect(
          gearStowed(id, l),
          id != gearStanceId && !gearSafe(id, l),
          reason: '$id $l',
        );
      }
    }
    // The stage puts it away for walking, dancing and drinking; a battle
    // move the loadout plays holds it.
    expect(gearStowed('walk', Loadout.sword), isTrue);
    expect(gearStowed('idle', Loadout.swordShield), isTrue);
    expect(gearStowed('drinkPotion', Loadout.sword), isTrue);
    expect(gearStowed('guard', Loadout.swordShield), isFalse);
    expect(gearStowed(gearStanceId, Loadout.swordShield), isFalse);
  });

  test('what the hands can keep is measured clear of the body', () async {
    const ids = ['idle', 'walk', 'run', 'fall', 'land'];
    for (final l in [Loadout.sword, Loadout.vape]) {
      for (final id in ids) {
        expect(gearCan(id, l), isTrue, reason: '$id $l');
      }
      for (final who in gearCanBodies) {
        final hits = await gearCanMeasure(who, l, ids);
        for (final e in hits.entries) {
          expect(
            e.value.$2,
            lessThanOrEqualTo(gearCanSlack),
            reason: '$who ${e.key}: ${e.value}',
          );
        }
      }
    }
    // Every move the stage holds the gear in, it can be held in.
    for (final l in gearCanLoadouts) {
      for (final id in glbMoveIds(all: true, loadout: l)) {
        if (!gearStowed(id, l)) expect(gearCan(id, l), isTrue);
      }
      // (a move gone or renamed: run tool/gear_can_test.dart again)
      expect(
        gearCanAsked(l).toSet(),
        containsAll(gearClear[l]!),
        reason: l.name,
      );
    }
  }, timeout: const Timeout(Duration(minutes: 5)));

  test('every exported clip carries gear held or stowed, as the stage', () {
    final sword = weaponTypesOf(WeaponKind.sword).first;
    final design = junoDesign.withWeapon(
      WeaponCarry.rightHand,
      WeaponDesign(sword.id),
    );
    final glb = facetGlbAllMovesJob((design.toJson(), FacetLook.ps1.index));
    final json = _json(glb);
    final clips = ((json['extras'] as Map)['clips'] as Map).cast<String, Map>();
    final set = ((json['extras'] as Map)['clipSet'] as Map);
    final l = Loadout.sword;
    var held = 0, stowed = 0;
    for (final e in clips.entries) {
      final id = e.value['moveId'] as String?;
      if (id == null) {
        // (A clip that is no move: the car seats a character sits in,
        // and the driver moves in them.)
        expect(e.key, anyOf(startsWith('carSeat_'), startsWith('carDrive_')));
        expect(e.value['gear'], 'stowed', reason: e.key);
        continue;
      }
      final want = gearStowed(id, l) ? 'stowed' : 'held';
      expect(e.value['gear'], want, reason: e.key);
      expect(
        e.value['gearCan'],
        gearCan(id, l) ? 'held' : 'stowed',
        reason: e.key,
      );
      want == 'held' ? held++ : stowed++;
    }
    expect(held, greaterThan(0));
    expect(stowed, greaterThan(0));
    expect(clips['walk']!['gear'], 'stowed');
    expect(clips['drinkPotion']!['gear'], 'stowed');
    expect(clips['guard']!['gear'], 'held');
    // Put away on our stage, but a game may keep it in the hand.
    for (final id in ['idle', 'walk', 'run', 'fall', 'land']) {
      expect(clips[id]!['gear'], 'stowed', reason: id);
      expect(clips[id]!['gearCan'], 'held', reason: id);
      expect((set['gear'] as Map)['canHold'], contains(id));
    }
    for (final id in ['drinkPotion', 'ledgeHang', 'swimForward', 'pushUp']) {
      expect(clips[id]!['gearCan'], 'stowed', reason: id);
      expect((set['gear'] as Map)['canHold'], isNot(contains(id)));
    }
    // The clipSet lists the same, by move id.
    final g = (set['gear'] as Map).cast<String, List>();
    for (final e in clips.values) {
      final id = e['moveId'];
      if (id == null) continue;
      expect(g[e['gear']], contains(id), reason: '$id');
    }
  });
}
