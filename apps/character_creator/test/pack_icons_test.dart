// Inventory icons in the game pack: each weapon and item packed gets its
// icon beside it (the picture the creators' "Make inventory icon"
// draws), and so does each weapon a character carries; pack.json names
// each, and a game reads them back as square pictures of the thing.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:app_shell/app_shell.dart';
import 'package:character_creator/src/game_pack/game_pack.dart';
import 'package:character_creator/src/game_pack/pack_extras.dart';
import 'package:character_creator/src/graphics_safety.dart';
import 'package:character_creator/src/icons.dart';
import 'package:character_creator/src/items/item_controller.dart';
import 'package:character_creator/src/library.dart';
import 'package:character_creator/src/weapons/weapon_controller.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_kit/item_kit.dart';

import 'inventory_icon_test.dart' show checkIcon;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final sword = WeaponDesign(weaponTypesOf(WeaponKind.sword).first.id);
  final shield = WeaponDesign(weaponTypesOf(WeaponKind.shield).first.id);
  final potion = gameItemPresets.first;
  final things = <PackSource>[
    (
      name: 'Hero',
      kind: 'character',
      design: Uint8List.fromList(
        characterBytes(
          junoDesign
              .withWeapon(WeaponCarry.rightHand, sword)
              .withWeapon(WeaponCarry.leftForearm, shield),
        ),
      ),
    ),
    (
      name: 'Sword',
      kind: 'weapon',
      design: Uint8List.fromList(weaponBytes(sword)),
    ),
    (
      name: 'Potion',
      kind: 'item',
      design: Uint8List.fromList(itemBytes(potion)),
    ),
  ];
  // (The models are not what is checked here: small stand-ins, but real
  // extras so the list reads them.)
  Future<PackFiles> build(PackJob job) async {
    final (kind, design, look) = job;
    if (kind == 'character') {
      return (
        glb: _glb('character'),
        sidecars: const <String, Uint8List>{},
        companions: <PackCompanion>[
          for (final slot in ['rightHand', 'leftArm'])
            (
              suffix: ' - carried $slot.glb',
              role: 'weapon',
              slot: slot,
              bytes: _glb('weapon'),
            ),
        ],
      );
    }
    return (
      glb: _glb(kind),
      sidecars: const <String, Uint8List>{},
      companions: const <PackCompanion>[],
    );
  }

  Future<Map<String, Uint8List>> none() async => {};

  test('icons ticked: beside each weapon, item and carried weapon', () async {
    final tmp = await Directory.systemTemp.createTemp('pack_icons');
    addTearDown(() => tmp.delete(recursive: true));
    final r = await writeGamePack(
      IoLockerFs(tmp),
      parent: '',
      name: 'Icons',
      things: things,
      look: FacetLook.ps1,
      build: build,
      buildFitProfiles: none,
      buildEnergy: () async => {'energy_attacks.json': Uint8List(2)},
      icons: (kind, design) => packIconOf(kind, design, FacetLook.ps1),
    );
    expect(r.failed, isEmpty);
    final root = '${tmp.path}/${r.folder}';
    final list = jsonDecode(File('$root/pack.json').readAsStringSync());
    final byName = {
      for (final t in (list['things'] as List).cast<Map>()) t['name']: t,
    };
    // A game reads each icon from the list alone.
    Future<Uint8List> read(Map icon, String what) async {
      expect(icon['size'], inventoryIconSize, reason: what);
      final f = File('$root/${icon['file']}');
      expect(f.existsSync(), isTrue, reason: '$what: ${icon['file']}');
      final png = f.readAsBytesSync();
      expect(png.length, icon['bytes'], reason: what);
      await checkIcon(what, png);
      return png;
    }

    final swordIcon = byName['Sword']!['icon'] as Map;
    expect(swordIcon['file'], 'weapons/Sword icon.png');
    final swordPng = await read(swordIcon, 'sword');
    final potionIcon = byName['Potion']!['icon'] as Map;
    expect(potionIcon['file'], 'items/Potion icon.png');
    final potionPng = await read(potionIcon, 'potion');
    // They are the creators' own icons of those designs.
    final render = GraphicsSafety.stage(FacetLook.ps1);
    expect(swordPng, await weaponIconPng(buildWeaponModel(sword)!, render));
    expect(potionPng, await itemIconPng(buildItemModel(potion), render));
    // The character has none of its own; each weapon it carries has.
    final hero = byName['Hero']!;
    expect(hero.containsKey('icon'), isFalse);
    expect(hero.containsKey('iconError'), isFalse);
    final carried = (hero['carried'] as List).cast<Map>();
    expect([for (final c in carried) c['slot']], ['rightHand', 'leftArm']);
    expect(
      (carried[0]['icon'] as Map)['file'],
      'characters/Hero - carried rightHand icon.png',
    );
    expect(await read(carried[0]['icon'] as Map, 'carried sword'), swordPng);
    final shieldPng = await read(carried[1]['icon'] as Map, 'carried shield');
    expect(shieldPng, isNot(swordPng));
    // Every icon file on disk is one the list names.
    final named = {
      swordIcon['file'],
      potionIcon['file'],
      for (final c in carried) (c['icon'] as Map)['file'],
    };
    final onDisk = {
      for (final f in Directory(
        root,
      ).listSync(recursive: true).whereType<File>())
        if (f.path.endsWith(packIconSuffix))
          f.path.substring(root.length + 1).replaceAll('\\', '/'),
    };
    expect(onDisk, named);
  });

  test('icons not ticked: none written, none listed', () async {
    final tmp = await Directory.systemTemp.createTemp('pack_icons');
    addTearDown(() => tmp.delete(recursive: true));
    final r = await writeGamePack(
      IoLockerFs(tmp),
      parent: '',
      name: 'Plain',
      things: things,
      look: FacetLook.ps1,
      build: build,
      buildFitProfiles: none,
      buildEnergy: () async => {'energy_attacks.json': Uint8List(2)},
    );
    final root = '${tmp.path}/${r.folder}';
    final text = File('$root/pack.json').readAsStringSync();
    expect(text.contains('icon'), isFalse);
    expect(
      Directory(root)
          .listSync(recursive: true)
          .where((f) => f.path.endsWith(packIconSuffix)),
      isEmpty,
    );
  });

  test(
    'an icon that cannot be drawn is said so, the thing still packed',
    () async {
      final tmp = await Directory.systemTemp.createTemp('pack_icons');
      addTearDown(() => tmp.delete(recursive: true));
      final r = await writeGamePack(
        IoLockerFs(tmp),
        parent: '',
        name: 'Broken',
        things: [things[1]],
        look: FacetLook.ps1,
        build: build,
        icons: (kind, design) => throw StateError('no graphics'),
      );
      expect(r.failed, isEmpty);
      final list = jsonDecode(
        File('${tmp.path}/${r.folder}/pack.json').readAsStringSync(),
      );
      final t = (list['things'] as List).single as Map;
      expect(t['file'], 'weapons/Sword.glb');
      expect(t.containsKey('icon'), isFalse);
      expect(t['iconError'], contains('no graphics'));
    },
  );
}

/// A smallest .glb whose file extras say its [kind].
Uint8List _glb(String kind) {
  final text = utf8.encode(
    jsonEncode({
      'asset': {'version': '2.0'},
      'extras': {'kind': kind},
    }),
  );
  final json = [...text, ...List.filled((4 - text.length % 4) % 4, 0x20)];
  final b = BytesBuilder()
    ..add(_u32(0x46546C67))
    ..add(_u32(2))
    ..add(_u32(20 + json.length))
    ..add(_u32(json.length))
    ..add(_u32(0x4E4F534A))
    ..add(json);
  return b.toBytes();
}

Uint8List _u32(int v) =>
    (ByteData(4)..setUint32(0, v, Endian.little)).buffer.asUint8List();
