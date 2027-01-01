// A non-anime character in a game pack (game_pack.dart): the file its own
// creator writes, and nothing it lacks (portraits, an equip set) spoils
// the pack or the other characters' equip sets.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:app_shell/app_shell.dart';
import 'package:character_creator/src/game_pack/game_pack.dart';
import 'package:character_creator/src/game_pack/pack_extras.dart';
import 'package:character_creator/src/library.dart';
import 'package:character_creator/src/realistic/realistic_home.dart';
import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_creator/src/render.dart'
    show buildModelJob, gearGlbJob;
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final rae = RealisticDesign.dressed(name: 'Rae', sex: RealisticSex.female);
  final PackSource raeSource = (
    name: 'Rae',
    kind: 'character',
    design: realisticBytes(rae),
  );

  test('packed as its own creator exports it', () async {
    final tmp = await Directory.systemTemp.createTemp('pack_non_anime');
    addTearDown(() => tmp.delete(recursive: true));
    final r = await writeGamePack(
      IoLockerFs(tmp),
      parent: '',
      name: 'Non-anime',
      things: [raeSource],
      look: FacetLook.clean,
      build: (j) async => packThingJob(j),
      portraits: (c) => packPortraitsOf(c.design, FacetLook.clean),
      icons: (kind, design) => packIconOf(kind, design, FacetLook.clean),
    );
    expect(r.failed, isEmpty);
    final root = '${tmp.path}/${r.folder}';
    final list = jsonDecode(File('$root/$packListFile').readAsStringSync());
    final t = ((list as Map)['things'] as List).first as Map;
    expect(t['name'], 'Rae');
    expect(t['kind'], 'character');
    expect(t['error'], isNull);
    expect(t['portraitsError'], isNull);
    expect(t['clips'], contains('battleIdle'));
    final glb = File('$root/${t['file']}').readAsBytesSync();
    expect(glb.length, t['bytes']);
    expect(glb, realisticExportJob((rae.toJson(), false)));
    final clips = (t['sidecars'] as Map)['clips'] as Map;
    expect(
      File('$root/${clips['file']}').readAsBytesSync(),
      glbClipsSidecarBytes(glb),
    );
  }, timeout: const Timeout(Duration(minutes: 5)));

  test('what it carries is packed beside it, as its Save page writes it', () {
    const gun = WeaponDesign('pistol'), shield = WeaponDesign('roundShield');
    final look = FacetLook.clean.index;
    final armed = rae
        .withWeapon(WeaponCarry.rightHand, gun)
        .withWeapon(WeaponCarry.leftForearm, shield);
    final files = packThingJob(('character', realisticBytes(armed), look));
    expect(
      [for (final c in files.companions) (c.suffix, c.role, c.slot)],
      [
        // (The props its clips show, in the same files.)
        (' - prop - potion.glb', 'prop', null),
        (' - prop - potionLeft.glb', 'prop', null),
        (' - prop - phoneHandset.glb', 'prop', null),
        (' - prop - phoneHandsetLeft.glb', 'prop', null),
        (' - prop - monitor.glb', 'prop', null),
        (' - carried rightHand.glb', 'weapon', 'rightHand'),
        (' - carried leftArm.glb', 'weapon', 'leftArm'),
      ],
    );
    // (And each has its icon's design.)
    expect(carriedWeaponDesigns(realisticBytes(armed)).keys, [
      'rightHand',
      'leftArm',
    ]);
    final props = realisticPropsJob((armed.toJson(), false));
    expect(props, hasLength(5));
    for (final (i, (suffix, bytes)) in props.indexed) {
      expect(files.companions[i].suffix, suffix);
      expect(files.companions[i].bytes, bytes, reason: suffix);
    }
    expect(files.companions[5].bytes, gearGlbJob((gun.toJson(), look)));
    expect(files.companions[6].bytes, gearGlbJob((shield.toJson(), look)));
  }, timeout: const Timeout(Duration(minutes: 5)));

  test('no equip set is offered for one', () {
    AssetInfo saved(Map<String, Object?> extra) => AssetInfo(
      id: 'a',
      type: AssetType.preset,
      name: 'A',
      app: 'character_creator',
      extension: 'json',
      created: DateTime(2000),
      extra: extra,
    );
    expect(hasEquipSet(saved(realisticLockerExtra)), isFalse);
    expect(hasEquipSet(saved(const {'kind': 'character'})), isTrue);
  });

  test('beside a character with an equip set: the set is made', () async {
    final tmp = await Directory.systemTemp.createTemp('pack_non_anime');
    addTearDown(() => tmp.delete(recursive: true));
    final PackSource juno = (
      name: 'Juno',
      kind: 'character',
      design: Uint8List.fromList(characterBytes(junoDesign)),
    );
    List<Map<String, Object?>>? outfits;
    final glb = exportFacetGlb(buildModelJob((junoDesign.toJson(), 4)));
    final r = await writeGamePack(
      IoLockerFs(tmp),
      parent: '',
      name: 'Sets',
      things: [juno, raeSource],
      equipSets: [juno, raeSource],
      look: FacetLook.clean,
      build: (j) async => (
        glb: glb,
        sidecars: const <String, Uint8List>{},
        companions: const <PackCompanion>[],
      ),
      buildEquip: (job) async {
        outfits = job.$2;
        return {
          'body.glb': glb,
          equipSetFile: utf8.encode(
            jsonEncode({
              'look': 'clean',
              'body': {'file': 'body.glb'},
              'items': <Object?>[],
              'slots': <String>[],
              'outfits': <Object?>[],
            }),
          ),
        };
      },
    );
    // (Its clothes are its own skin: no outfit for the others, no set.)
    expect(outfits, isEmpty);
    expect(r.failed, ['Rae (equip set)']);
  }, timeout: const Timeout(Duration(minutes: 5)));
}
