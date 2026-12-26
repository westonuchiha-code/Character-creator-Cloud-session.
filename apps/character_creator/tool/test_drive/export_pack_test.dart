// The export test drive, step 1: writes everything a small JRPG needs
// into OUT with the app's own export code (the game pack, the Game UI
// screen's export, the inventory icons): four party characters, three
// monsters, a town street, two rooms, a cave, a dozen items, effects, an
// equip set. Step 2 (play_test.dart) loads it back as a game would.
//
//   cd apps/character_creator && flutter test
//     tool/test_drive/export_pack_test.dart --dart-define=OUT=/some/dir
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:app_shell/app_shell.dart';
import 'package:character_creator/src/game_pack/game_pack.dart';
import 'package:character_creator/src/game_pack/pack_extras.dart';
import 'package:character_creator/src/graphics_safety.dart';
import 'package:character_creator/src/icons.dart';
import 'package:character_creator/src/items/item_controller.dart';
import 'package:character_creator/src/items/item_render.dart';
import 'package:character_creator/src/library.dart';
import 'package:character_creator/src/monsters/monster_controller.dart';
import 'package:character_creator/src/weapons/weapon_controller.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_ui_kit/game_ui_kit.dart' show allUiPieces, exportPiece;
import 'package:item_kit/item_kit.dart';
import 'package:monster_kit/monster_kit.dart';

const _out = String.fromEnvironment('OUT', defaultValue: 'build/test_drive');

/// The battle effects a first fight needs, by the names EXPORTS.md gives.
const driveEffects = [
  'hit_spark', 'sword_slash', 'punch_impact', 'heal_sparkles', //
  'vape_fire_cast', 'vape_fire', 'lightning_strike', 'cast_circle',
  'poison_bubbles', 'sleep_zzz', 'stun_stars', 'poison_hit',
  'summon_materialise', 'ko_spiral', 'level_up', 'chest_open_sparkle',
  'item_pickup', 'save_point_glow', 'emote_exclaim', 'emote_question',
];

const driveItems = [
  'Health Potion', 'Mana Vial', 'Boba Milk Tea', 'Fly Agaric', //
  'Cartoon Bomb', 'Pirate Chest', 'Supply Crate',
];

const _samples = '../../packages/room_kit/samples';

Map<String, Object?> _room(String path) =>
    (jsonDecode(File('$_samples/$path.room.json').readAsStringSync()) as Map)
        .cast<String, Object?>();

/// The town: the sample streets, its doors linked to the two rooms and
/// the way out to the cave marked, as the Room Creator's pages do.
Map<String, Object?> _town() {
  final d = _room('town_streets');
  final b = (d['buildings']! as List).cast<Map<String, Object?>>();
  b.firstWhere((x) => x['id'] == 'b3')['rooms'] = {'door': 'Living room'};
  b.firstWhere((x) => x['id'] == 'b1')['rooms'] = {
    'door': 'Corner shop stock room',
  };
  d['marks'] = [
    {'kind': 'start', 'x': 22.0, 'z': 5.5, 'facing': 0},
    {'kind': 'npc', 'x': 25.0, 'z': 5.5, 'facing': 270},
    {
      'kind': 'exit',
      'x': 49.0,
      'z': 5.0,
      'facing': 90,
      'to': 'Echo Cave: Mouth',
    },
  ];
  return d;
}

Map<String, Object?> _living() => _room('living_room')
  ..['marks'] = [
    {'kind': 'start', 'x': -2.0, 'z': 0.75, 'facing': 90},
    {'kind': 'exit', 'x': -2.5, 'z': 0.75, 'facing': 270, 'to': 'Town streets'},
    {'kind': 'npc', 'x': 1.5, 'z': 0.0, 'facing': 270},
    {'kind': 'chest', 'x': 2.0, 'z': 1.75, 'facing': 270},
  ];

/// The cave's deep chamber with a battle set up in it.
Map<String, Object?> _deep() => _room('dungeons/cave/deep')
  ..['battle'] = {
    'party': [
      {'x': 2.6, 'z': -0.9},
      {'x': 2.9, 'z': -0.1},
      {'x': 2.9, 'z': 0.7},
      {'x': 2.5, 'z': 1.5},
    ],
    'enemies': [
      {'x': -1.6, 'z': -2.2},
      {'x': -2.4, 'z': -1.4},
      {'x': -2.9, 'z': -0.5},
    ],
  };

CharacterDesign _cast(String file) => CharacterDesign.fromJson(
  (jsonDecode(
    File('exports/random_cast/$file.character.json').readAsStringSync(),
  ) as Map).cast<String, Object?>(),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the pack', () async {
    final out = Directory(_out)..createSync(recursive: true);
    Uint8List json(Object o) => utf8.encode(jsonEncode(o));
    const sword = WeaponDesign('shortSword'), katana = WeaponDesign('katana');
    const shield = WeaponDesign('roundShield');
    const vape = WeaponDesign('steelPen'), brush = WeaponDesign('flatBrush');

    CharacterDesign armed(
      CharacterDesign d,
      WeaponDesign w, [
      WeaponDesign? s,
    ]) => d
        .withWeapon(WeaponCarry.rightHand, w)
        .withWeapon(WeaponCarry.leftForearm, s);
    final party = [
      armed(junoDesign, sword, shield),
      armed(keiDesign, katana),
      armed(boDesign, vape),
      armed(_cast('08_hana'), brush),
    ];
    final monsters = [
      ratPresets.firstWhere((m) => m.name == 'Plague King'),
      slimePresets.firstWhere((m) => m.name == 'Blue Blob'),
      batPresets.firstWhere((m) => m.name == 'Red Bat'),
    ];
    final items = <GameItemDesign>[
      for (final n in driveItems)
        gameItemPresets.firstWhere((d) => d.name == n),
      keyPresets.first,
      coinPresets.first,
      gemPresets.first,
      bookPresets.first,
      orbPresets.first,
    ];

    PackSource src(String kind, String name, List<int> b) =>
        (name: name, kind: kind, design: Uint8List.fromList(b));
    final r = await writeGamePack(
      IoLockerFs(out),
      parent: '',
      name: 'Drive',
      look: FacetLook.ps1,
      things: [
        for (final d in party) src('character', d.name, characterBytes(d)),
        for (final (n, w) in [
          ('Katana', katana),
          ('Short sword', sword),
          ('Kopis', const WeaponDesign('kopis')),
        ])
          src('weapon', n, weaponBytes(w)),
        for (final d in monsters) src('monster', d.name, monsterBytes(d)),
        for (final d in items) src('item', d.name, itemBytes(d)),
        for (final d in [
          _town(),
          _living(),
          _room('corner_shop_stock_room'),
          for (final k in ['mouth', 'gallery', 'nook', 'drop'])
            _room('dungeons/cave/$k'),
          _deep(),
          _room('dungeons/cave/hoard'),
        ])
          src('room', d['name']! as String, json(d)),
      ],
      equipSets: [
        src('character', party.first.name, characterBytes(party.first)),
      ],
      effects: driveEffects,
      portraits: (t) => packPortraitsOf(t.design, FacetLook.ps1),
      onProgress: (d, of) {
        // ignore: avoid_print
        print('${DateTime.now().toIso8601String()} $d of $of');
      },
    );
    expect(r.failed, isEmpty);
    final root = '${out.path}/${r.folder}';

    // The Game UI screen's "Export all".
    for (final p in allUiPieces()) {
      exportPiece(p, '$root/../Game UI');
    }
    // The Item Creator's "Make icon".
    final render = GraphicsSafety.stage(FacetLook.ps1);
    Directory('$root/../icons').createSync();
    for (final d in items) {
      final m = buildItemJob((d.toJson(), FacetLook.ps1.index));
      File('$root/../icons/${d.name}.png')
          .writeAsBytesSync(await itemIconPng(m, render));
    }
    // (A second pack of the same name goes beside the first, as "Drive 2".)
    File('$_out/pack_at.txt').writeAsStringSync(root);
    // ignore: avoid_print
    print('pack: $root');
  }, timeout: const Timeout(Duration(minutes: 60)));
}
