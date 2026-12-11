// A small battle party for a game engine, headless: Juno (sword and
// shield), Kei (sword) and Bo (a ready-made vape wand) plus one random
// crowd enemy, each as a .glb through the app's own export (facetGlbJob:
// the game clips baked), and the sword, shield and wand on their own
// (exportGearGlb). Writes only into OUT.
//
//   cd apps/character_creator && flutter test tool/godot_party_test.dart
//     --dart-define=OUT=/some/dir [--dart-define=SEED=1000]
//     [--dart-define=SWORD=shortSword] [--dart-define=SHIELD=roundShield]
//     [--dart-define=VAPE=steelPen]
import 'dart:convert';
import 'dart:io';

import 'package:character_creator/src/catalog.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';

const _out = String.fromEnvironment('OUT', defaultValue: 'party');
const _seed = int.fromEnvironment('SEED', defaultValue: 1000);
const _sword = String.fromEnvironment('SWORD', defaultValue: 'shortSword');
const _shield = String.fromEnvironment('SHIELD', defaultValue: 'roundShield');
const _vape = String.fromEnvironment('VAPE', defaultValue: 'steelPen');
const _maxTris = 1000;

CharacterDesign _base(String name) =>
    facetBaseDesigns.firstWhere((d) => d.name.toLowerCase() == name);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('godot party', () async {
    final out = Directory(_out)..createSync(recursive: true);
    final sword = WeaponDesign(_sword);
    final shield = WeaponDesign(_shield);
    final vape = WeaponDesign(_vape);
    final index = <Map<String, Object?>>[];

    void character(CharacterDesign d, String role) {
      final job = (d.toJson(), FacetLook.ps1.index);
      final glb = facetGlbJob(job);
      File('${out.path}/${d.name}.glb').writeAsBytesSync(glb);
      File(
        '${out.path}/${d.name}$clipsSidecarSuffix',
      ).writeAsBytesSync(glbClipsSidecarBytes(glb)!);
      File('${out.path}/${d.name}.character.json').writeAsStringSync(
        const JsonEncoder.withIndent('  ').convert(d.toJson()),
      );
      index.add({'name': d.name, 'role': role, 'glb': '${d.name}.glb', 'bytes': glb.length});
    }

    void gear(WeaponDesign w, String file) {
      final glb = exportGearGlb(w);
      expect(glb, isNotNull, reason: 'gear ${w.type}');
      File('${out.path}/$file.glb').writeAsBytesSync(glb!);
      index.add({'name': file, 'role': 'gear', 'type': w.type, 'glb': '$file.glb', 'bytes': glb.length});
    }

    character(
      _base('juno')
          .withWeapon(WeaponCarry.rightHand, sword)
          .withWeapon(WeaponCarry.leftForearm, shield),
      'party',
    );
    character(
      _base('kei')
          .withWeapon(WeaponCarry.rightHand, sword)
          .withWeapon(WeaponCarry.leftForearm, null),
      'party',
    );
    character(
      _base('bo')
          .withWeapon(WeaponCarry.rightHand, vape)
          .withWeapon(WeaponCarry.leftForearm, null),
      'party',
    );

    // The enemy: a crowd character (crowd_test's shuffle, kept under its
    // triangle budget), unarmed.
    final base = facetBaseDesigns.first;
    var s = _seed;
    CharacterDesign enemy;
    while (true) {
      final d = shuffle(base, Shuffle.all, ++s);
      if (d.validate().isNotEmpty) continue;
      final j = d.toJson()
        ..remove('outer')
        ..remove('accessories')
        ..remove('necklaces');
      final light = CharacterDesign.fromJson(j);
      if (light.validate().isNotEmpty) continue;
      final tris = buildModelJob((light.toJson(), FacetLook.ps1.index)).triangleCount;
      if (tris > _maxTris) continue;
      enemy = light
          .copyWith(name: 'Grunt')
          .withWeapon(WeaponCarry.rightHand, null)
          .withWeapon(WeaponCarry.leftForearm, null);
      break;
    }
    character(enemy, 'enemy');

    gear(sword, 'sword');
    gear(shield, 'shield');
    gear(vape, 'vape');

    File('${out.path}/index.json').writeAsStringSync(
      const JsonEncoder.withIndent('  ').convert(index),
    );
    // ignore: avoid_print
    print('godot party: ${index.length} files in ${out.absolute.path}');
    expect(index.length, 7);
  }, timeout: const Timeout(Duration(minutes: 20)));
}
