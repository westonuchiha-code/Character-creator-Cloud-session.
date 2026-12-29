// The game pack's characters are made by the Save menu's own job, on every
// core, with the face pictures its "Faces in .glb" asks for: with the
// standard ones, file for file what the pack makes one at a time.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:app_shell/app_shell.dart';
import 'package:character_creator/src/game_pack/game_pack.dart';
import 'package:character_creator/src/library.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_creator/src/weapons/weapon_controller.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final juno = junoDesign.withWeapon(
    WeaponCarry.rightHand,
    const WeaponDesign('shortSword'),
  );
  // (Hanging cloth: its moves and markers are shared out too.)
  final skirt = keiDesign.copyWith(bottom: 'skirt_long_flowy');
  PackSource source(CharacterDesign d) => (
    name: d.name,
    kind: 'character',
    design: Uint8List.fromList(characterBytes(d)),
  );

  /// Every file of a pack of [things], by path.
  Future<Map<String, Uint8List>> pack(
    List<PackSource> things, {
    PackBuilder? build,
    Map<String, Object?>? faceSets,
  }) async {
    final tmp = await Directory.systemTemp.createTemp('pack_faces');
    try {
      final r = await writeGamePack(
        IoLockerFs(tmp),
        parent: '',
        name: 'Faces',
        things: things,
        look: FacetLook.clean,
        build: build,
        faceSets: faceSets,
        made: DateTime.utc(2000),
      );
      expect(r.failed, isEmpty);
      final root = '${tmp.path}/${r.folder}/';
      return {
        for (final f in Directory(
          root,
        ).listSync(recursive: true).whereType<File>())
          f.path.substring(root.length): f.readAsBytesSync(),
      };
    } finally {
      await tmp.delete(recursive: true);
    }
  }

  test('as set at first: every file the same as one at a time', () async {
    final things = [
      source(juno),
      source(skirt),
      (
        name: 'Katana',
        kind: 'weapon',
        design: Uint8List.fromList(weaponBytes(const WeaponDesign('katana'))),
      ),
    ];
    final before = await pack(things, build: (j) async => packThingJob(j));
    for (final faces in [null, FaceSets.standard.toJson()]) {
      final now = await pack(things, faceSets: faces);
      expect(now.keys.toSet(), before.keys.toSet());
      for (final e in before.entries) {
        expect(now[e.key], e.value, reason: e.key);
      }
    }
  }, timeout: const Timeout(Duration(minutes: 15)));

  test('Small: the file the Save menu writes with it', () async {
    final small = FaceSets.small.toJson();
    final now = await pack([source(juno)], faceSets: small);
    final glb = now.entries
        .singleWhere(
          (e) => e.key.startsWith('characters/') && e.key.endsWith('Juno.glb'),
        )
        .value;
    expect(
      glb,
      await facetGlbExportJob((
        juno.toJson(),
        FacetLook.clean.index,
        false,
        small,
        false,
        0,
      )),
    );
    expect(
      glb.length,
      lessThan(facetGlbJob((juno.toJson(), FacetLook.clean.index)).length),
    );
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('an equip set\'s body carries the same faces', () async {
    final tmp = await Directory.systemTemp.createTemp('pack_faces');
    addTearDown(() => tmp.delete(recursive: true));
    final glb = exportFacetGlb(
      buildModelJob((juno.toJson(), FacetLook.ps1.index)),
      faceSets: FaceSets.small,
    );
    final asked = <Map<String, Object?>?>[];
    for (final faces in [null, FaceSets.small.toJson()]) {
      await writeGamePack(
        IoLockerFs(tmp),
        parent: '',
        name: 'Sets',
        things: const [],
        equipSets: [source(juno)],
        look: FacetLook.ps1,
        faceSets: faces,
        buildEquip: (job) async {
          asked.add(job.$5);
          return {
            'body.glb': glb,
            equipSetFile: utf8.encode(
              jsonEncode({
                'look': 'ps1',
                'body': {'file': 'body.glb'},
                'items': <Object?>[],
                'slots': <String>[],
                'outfits': <Object?>[],
              }),
            ),
          };
        },
      );
    }
    expect(asked, [null, FaceSets.small.toJson()]);
  });
}
