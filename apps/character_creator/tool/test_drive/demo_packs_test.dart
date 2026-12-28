// The two demos' packs, made with the app's own Game pack code as its
// page makes them: a JRPG's (four kinds of people, gear, items, a dog and
// the scrap ape, a town, a battle place, a dungeon, every effect, menus,
// fonts, a fight's sounds) and a racing game's (a plain, an armed and a
// damaged car, a driver, a track, a street, the HUD). Prints how long each
// thing took and writes it all to `<OUT>/<pack>.times.json`;
// demo_packs_read_test.dart reads the packs back.
//
//   cd apps/character_creator && flutter test
//     tool/test_drive/demo_packs_test.dart --dart-define=OUT=/some/dir
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:app_shell/app_shell.dart';
import 'package:car_kit/car_kit.dart';
import 'package:character_creator/src/cars/car_controller.dart';
import 'package:character_creator/src/game_pack/game_pack.dart';
import 'package:character_creator/src/game_pack/pack_extras.dart';
import 'package:character_creator/src/items/item_controller.dart';
import 'package:character_creator/src/library.dart';
import 'package:character_creator/src/monsters/monster_controller.dart';
import 'package:character_creator/src/realistic/realistic_home.dart'
    show realisticBytes;
import 'package:character_creator/src/sounds/sound_export.dart';
import 'package:character_creator/src/weapons/weapon_controller.dart';
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_ui_kit/game_ui_kit.dart' show racingStyles, uiThemes;
import 'package:item_kit/item_kit.dart';
import 'package:monster_kit/monster_kit.dart';
import 'package:room_kit/room_kit.dart';
import 'package:sfx_kit/sfx_kit.dart' as kit;

const _out = String.fromEnvironment('OUT', defaultValue: 'build/demo_packs');

/// The look the app starts in.
const _look = FacetLook.clean;

/// Writes as the app does, and notes when each file was written.
class _TimedFs extends IoLockerFs {
  _TimedFs(super.root, this.clock);
  final Stopwatch clock;
  final written = <(String, int, int)>[];
  @override
  Future<void> write(String path, List<int> bytes) async {
    await super.write(path, bytes);
    written.add((path, bytes.length, clock.elapsedMilliseconds));
  }
}

PackSource _src(String kind, String name, List<int> b) =>
    (name: name, kind: kind, design: Uint8List.fromList(b));

Map<String, Object?> _sample(String path) => (jsonDecode(
  File('../../packages/room_kit/samples/$path.room.json').readAsStringSync(),
) as Map).cast<String, Object?>();

PackSource _room(String path) {
  final j = _sample(path);
  return _src('room', j['name']! as String, utf8.encode(jsonEncode(j)));
}

CharacterDesign _old() {
  final j = (jsonDecode(
    File('exports/random_cast/08_hana.character.json').readAsStringSync(),
  ) as Map).cast<String, Object?>();
  j['name'] = 'Hana, old';
  j['face'] = {...(j['face']! as Map), 'age': 3};
  return CharacterDesign.fromJson(j);
}

Future<void> _pack(
  String name,
  Future<PackResult> Function(LockerFs fs, PackBuilder build) make,
) async {
  final clock = Stopwatch()..start();
  final fs = _TimedFs(Directory(_out)..createSync(recursive: true), clock);
  final jobs = <Map<String, Object?>>[];
  final r = await make(fs, (job) async {
    final t = clock.elapsedMilliseconds;
    PackFiles? f;
    try {
      return f = await packInBackground(job);
    } finally {
      jobs.add({
        'kind': job.$1,
        'name': (jsonDecode(utf8.decode(job.$2)) as Map)['name'],
        'ms': clock.elapsedMilliseconds - t,
        'glb': f?.glb.length,
      });
      // ignore: avoid_print
      print('@@ ${jsonEncode(jobs.last)}');
    }
  });
  // ignore: avoid_print
  print('@@ $name ${clock.elapsed}, packed ${r.packed}, failed ${r.failed}');
  File('$_out/$name.times.json').writeAsStringSync(
    const JsonEncoder.withIndent(' ').convert({
      'folder': r.folder,
      'ms': clock.elapsedMilliseconds,
      'failed': r.failed,
      'jobs': jobs,
      'written': [
        for (final (p, n, t) in fs.written) [p, n, t],
      ],
    }),
  );
  // (Where the test drive's other parts look for it, with OUT=<this>.)
  File('$_out/$name at/pack_at.txt')
    ..parent.createSync()
    ..writeAsStringSync('$_out/${r.folder}');
  expect(r.failed, isEmpty);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the JRPG demo pack', () async {
    const sword = WeaponDesign('shortSword'), katana = WeaponDesign('katana');
    const shield = WeaponDesign('roundShield');
    final hero = junoDesign
        .withWeapon(WeaponCarry.rightHand, sword)
        .withWeapon(WeaponCarry.leftForearm, shield);
    final people = [hero, _old(), boDesign];
    await _pack(
      'JRPG demo',
      (fs, build) => writeGamePack(
        fs,
        parent: '',
        name: 'JRPG demo',
        look: _look,
        build: build,
        things: [
          for (final d in people) _src('character', d.name, characterBytes(d)),
          _src(
            'character',
            'Rae',
            realisticBytes(
              RealisticDesign.dressed(name: 'Rae', sex: RealisticSex.female),
            ),
          ),
          _src('weapon', 'Short sword', weaponBytes(sword)),
          _src('weapon', 'Katana', weaponBytes(katana)),
          _src('weapon', 'Round shield', weaponBytes(shield)),
          for (final d in [
            dogPresets.firstWhere((d) => d.name == 'Golden Dog'),
            MonsterKit.types['junkApe']!.presets.first,
          ])
            _src('monster', d.name, monsterBytes(d)),
          for (final n in [
            'Health Potion', 'Mana Vial', 'Pirate Chest', 'Cartoon Bomb', //
          ])
            _src(
              'item',
              n,
              itemBytes(gameItemPresets.firstWhere((d) => d.name == n)),
            ),
          _room('town_square'),
          _room('the_desert_road'),
        ],
        equipSets: [_src('character', hero.name, characterBytes(hero))],
        places: [dungeonOf('cave')],
        effects: [for (final (n, _) in allPackEffects()) n],
        energy: true,
        fonts: true,
        uiThemes: [uiThemes.first.id],
        portraits: (c) => packPortraitsOf(c.design, _look),
        icons: (kind, design) => packIconOf(kind, design, _look),
      ),
    );
  }, timeout: const Timeout(Duration(minutes: 55)));

  test('the sounds of a fight', () async {
    final clock = Stopwatch()..start();
    final list = [
      for (final s in kit.allSfx)
        if (const {'ui', 'battle', 'magic', 'step', 'world'}.contains(s.group))
          s,
    ];
    final n = await exportSounds((
      fs: IoLockerFs(Directory(_out)..createSync(recursive: true)),
      parent: '',
      shown: _out,
    ), list);
    // ignore: avoid_print
    print('@@ sounds ${list.length}, $n files, ${clock.elapsed}');
  }, timeout: const Timeout(Duration(minutes: 30)));

  test('the racing demo pack', () async {
    CarDesign car(String body, String name, Map<String, String> parts) {
      var d = CarKit.presets.firstWhere((c) => c.body == body);
      for (final e in parts.entries) {
        d = d.withPart(e.key, e.value);
      }
      d = d.copyWith(name: name);
      expect(CarKit.validate(d), isEmpty, reason: name);
      return d;
    }

    final cars = [
      car('hotHatch', 'Plain Hatch', const {}),
      car('kei4x4', 'Armed 4x4', const {
        'armourDoors': 'riveted',
        'armourBonnet': 'riveted',
        'armourWheels': 'riveted',
        'armourRam': 'scoop',
        'roofWeapon': 'turret',
      }),
      damageAll(
        car('retroCoupe', 'Wrecked Coupe', const {
          'livery': 'rallySplit',
          'pattern': 'starField',
          'number': 'roundel',
        }),
        DamageStage.values[2],
      ),
    ];
    await _pack(
      'Racing demo',
      (fs, build) => writeGamePack(
        fs,
        parent: '',
        name: 'Racing demo',
        look: _look,
        build: build,
        things: [
          for (final d in cars) _src('car', d.name, carBytes(d)),
          _src('character', keiDesign.name, characterBytes(keiDesign)),
          _room('track_kit_circuit'),
          _room('town_streets'),
        ],
        uiStyles: [racingStyles.first.id],
        icons: (kind, design) => packIconOf(kind, design, _look),
      ),
    );
  }, timeout: const Timeout(Duration(minutes: 55)));
}
