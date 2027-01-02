// Writes the demo's assets with the creators' own exporters into
// ../../assets/exports: all the game reads. --dart-define=ONLY=people,effects
// writes some.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:character_creator/src/fonts/font_export.dart';
import 'package:character_creator/src/game_pack/game_pack.dart';
import 'package:character_creator/src/game_pack/pack_extras.dart';
import 'package:character_creator/src/held_props.dart' show realisticPropFiles;
import 'package:character_creator/src/monsters/monster_render.dart';
import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:creature_collector/src/world/place.dart' show Place;
import 'package:export_assets/insides.dart';
import 'package:export_assets/icons.dart';
import 'package:export_assets/people.dart';
import 'package:export_assets/slim.dart';
import 'package:export_assets/road.dart';
import 'package:export_assets/town.dart';
import 'package:export_assets/town_2.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_kit/item_kit.dart';
import 'package:monster_kit/monster_kit.dart';
import 'package:room_kit/room_kit.dart' show exportRoomGlb;
import 'package:vfx_kit/vfx_kit.dart'
    show
        catchLookEffects,
        catchLooksFile,
        encodePng,
        exportSheet,
        moreEffects,
        shootingTints,
        sidecar;
import 'package:vfx_kit/vfx_kit.dart' as spotted show spottedMarkFiles;

import 'package:vfx_kit/vfx_kit.dart'
    as vfx
    show
        momentEffects,
        momentsFile,
        momentsJson,
        encodePng,
        exportSheet,
        sidecar;

import 'package:vfx_kit/vfx_kit.dart' as form_change;

import 'package:vfx_kit/vfx_kit.dart' as fightOpenings show fightOpeningFiles;

const look = FacetLook.clean;

/// The monsters, ready-made ones by name.
const monsters = {
  'fireCat': 'Fire Cat',
  'waterCrab': 'Water Crab',
  'poisonMushroom': 'Poison Mushroom',
  // What they grow into.
  'burningPanther': 'Burning Panther',
  'giantCrab': 'Giant Armoured Crab',
  'thornyGiant': 'Thorny Giant',
  // The wild ones, and the Wardens'.
  'hoodedRat': 'Hooded Rat',
  'plagueKing': 'Plague King',
  'fiddlerCrab': 'Fiddler Crab',
  'hermitCrab': 'Hermit Crab',
  'kingCrab': 'King Crab',
  'ghostCrab': 'Ghost Crab',
  'geodeCrab': 'Geode Crab',
  'desertScorpion': 'Desert Scorpion',
  'emperorScorpion': 'Emperor Scorpion',
  'stoneScorpion': 'Stone Scorpion',
  'stormScorpion': 'Storm Scorpion',
  'crystalStinger': 'Blue Crystal Stinger',
  'gardenWriter': 'Garden Writer',
  'cobaltTarantula': 'Cobalt Tarantula',
  'pondStrider': 'Pond Strider',
  'bandedGhost': 'Banded Ghost',
  'caveCrusher': 'Cave Crusher',
  'tabbyKitten': 'Tabby Kitten',
  'alleyBoss': 'Alley Boss',
  'blackCat': 'Black Cat',
  'templeCat': 'Temple Cat',
  'emberProwler': 'Ember Prowler',
  'scruffyTerrier': 'Scruffy Terrier',
  'whiteBulldog': 'White Bulldog',
  'lightningHound': 'Lightning Hound',
  'snowFoxDog': 'Snow Fox Dog',
  'woollyDog': 'Woolly Water Dog',
  'meatCube': 'Meat Cube',
  'brainCube': 'Brain Cube',
  'mouthCube': 'Mouth Cube',
  'toxicPuddle': 'Toxic Puddle',
  'iceCube': 'Ice Cube',
  'butterflyFairy': 'Butterfly Fairy',
  'rootFairy': 'Root Fairy',
  'rottenFairy': 'Rotten Fairy',
  'coalFairy': 'Coal Fairy',
  'lanternFairy': 'Lantern Fairy',
};

/// The Game UI's pieces on the screen, in one theme, and the touch controls
/// in one style.
const uiTheme = 'ps1';
const uiPieces = [
  'window',
  'arrow_next',
  'hand_theme',
  'select_bar',
  'bar_frame',
  'bar_fill',
];

/// What clings to the monsters, what their moves do and what they leave.
const effects = [
  'coat_embers', 'coat_drips', 'mouth_froth', 'coat_spores', 'mouth_drool', //
  'claw_light',
  'bite_light',
  'blunt_heavy',
  // What each type of attack does to the one it hits.
  'vape_fire', 'vape_water', 'vape_lightning', 'vape_ice', 'vape_earth', //
  'vape_wind', 'vape_dark', 'vape_holy',
  'spore_cloud',
  'poison_breath',
  'dive_dust',
  'emote_exclaim', 'buff_up', 'debuff_down', 'poison_hit',
  'level_up', 'level_up_column', 'heal_sparkles',
];
const touchStyle = 'retro';
const touchKinds = [
  'touch_stick', 'touch_stick_knob', 'touch_button_big', 'touch_pause', //
];

/// What is put in your hand, by its name in your bag: the Item Creator's own
/// ready-made ones.
const handed = {'potion': 'Health Potion', 'parcel': 'Tied parcel'};

/// The rooms one can go into.
const openRooms = [
  'home_bedroom', 'home_downstairs', 'lab_inside', //
  'rival_house', 'rival_bedroom', //
  'gamer_house', 'neighbour_house', 'couple_house', 'couple_bedroom',
  'heal_inside', 'store_inside', //
  'ochre_house', 'plum_house', 'plum_bedroom',
];

void main() {
  const only = String.fromEnvironment('ONLY');
  final out = Directory('../../assets/exports')..createSync(recursive: true);
  bool wanted(String of) => only.isEmpty || only.split(',').contains(of);
  void write(String id, String of, Uint8List Function() make) {
    if (!wanted(of) && !wanted(id)) return;
    test(id, () {
      final t = Stopwatch()..start();
      final bytes = make();
      File('${out.path}/$id.glb').writeAsBytesSync(bytes);
      // ignore: avoid_print
      print('$id: ${bytes.length ~/ 1024} KB, ${t.elapsedMilliseconds} ms');
    }, timeout: const Timeout(Duration(minutes: 30)));
  }

  write('town', 'town', () => exportRoomGlb(firstTown(), look: look));
  write('road_1', 'road', () => exportRoomGlb(firstRoad(), look: look));
  write('town_2', 'town2', () => exportRoomGlb(secondTown(), look: look));
  for (final id in openRooms) {
    final make = insides[id]!;
    write(id, 'insides', () => exportRoomGlb(make(), look: look));
  }
  for (final MapEntry(key: id, value: (design, moves)) in people.entries) {
    write(id, 'people', () {
      // (Read back, a design keeps only what the creator knows.)
      final d = RealisticDesign.fromJson(design);
      return keepUsed(
        realisticGlbJob((d.toJson(), moves.toList(), true, 1024)),
        moves,
      );
    });
  }
  // Everyone else, out of doors and in.
  for (final id in [
    ...labFolk,
    ...roadWardens,
    ...townFolk,
    ...town2Folk,
    for (final l in insideFolk.values) ...l,
  ]) {
    write(id, 'people', () {
      final moves = peopleMoves[id]!;
      return keepUsed(
        realisticGlbJob((townspeople[id]!().toJson(), moves, true, 1024)),
        moves.toSet(),
      );
    });
  }
  for (final MapEntry(key: id, value: name) in handed.entries) {
    write('item_$id', 'items', () {
      final d = gameItemPresets.firstWhere((p) => p.name == name);
      return exportItemGlb(buildItemModel(d, look));
    });
  }
  // What the game knows of a place before it has read it.
  for (final id in ['town', 'road_1', 'town_2', ...openRooms]) {
    test('$id marks', () {
      final glb = File('${out.path}/$id.glb');
      if (!glb.existsSync()) return;
      File('${out.path}/$id.marks.json').writeAsStringSync(
        jsonEncode(Place.read(id, glb.readAsBytesSync()).marks),
      );
    });
  }
  // What they hold in those moves: `<who>_<prop>.glb`.
  if (wanted('people') || wanted('props')) {
    test('props', () {
      for (final MapEntry(key: id, value: (design, moves)) in people.entries) {
        final d = RealisticDesign.fromJson(design);
        for (final (suffix, bytes) in realisticPropFiles(d, moves)) {
          final name = suffix.split(' - ').last;
          File('${out.path}/${id}_$name').writeAsBytesSync(bytes);
        }
      }
    });
  }
  for (final MapEntry(key: id, value: name) in monsters.entries) {
    write(id, 'monsters', () {
      final d = MonsterKit.types.values
          .expand((t) => t.presets)
          .firstWhere((m) => m.name == name);
      return monsterGlbJob((d.toJson(), look.index));
    });
  }
  void files(String of, Map<String, Uint8List> Function() make) {
    if (!wanted(of)) return;
    test(of, () {
      final dir = Directory('${out.path}/$of')..createSync();
      for (final MapEntry(key: f, value: bytes) in make().entries) {
        File('${dir.path}/${f.split('/').last}').writeAsBytesSync(bytes);
      }
    });
  }

  files('ui', () {
    final kit = packUiJob((
      themes: const [uiTheme],
      styles: const [],
      touch: const [touchStyle],
    ));
    return {
      for (final n in uiPieces)
        for (final f in ['png', 'ui.json'])
          '$n.$f': kit['${n}_$uiTheme.$f'] ?? kit['$n.$f']!,
      for (final k in touchKinds)
        for (final f in ['png', 'ui.json'])
          '$k.$f': kit['race_${k}_$uiTheme.$f'] ?? kit['race_${k}_candy.$f']!,
    };
  });
  if (wanted('lighting')) {
    test('lighting', () {
      File(
        '${(Directory('${out.path}/lighting')..createSync()).path}/shadow_blots.png',
      ).writeAsBytesSync(packLightingFiles()['shadow_blots.png']!);
    });
  }
  if (wanted('effects')) {
    test('effects', () {
      final dir = Directory('${out.path}/effects')..createSync();
      for (final e in [...effects, ...catchLookEffects()]) {
        final made = packEffectJob(e);
        // (How a monster is caught and comes out again: one file.)
        if (made.rigs[catchLooksFile] case final looks?) {
          File('${dir.path}/$catchLooksFile').writeAsBytesSync(looks.bytes);
        }
        File('${dir.path}/$e.png').writeAsBytesSync(made.png);
        File('${dir.path}/$e.vfx.json').writeAsBytesSync(made.json);
      }
      // The spores in the Effects page's green, not their own orange.
      final green = moreEffects
          .firstWhere((e) => e.name == 'spore_cloud')
          .withTint(shootingTints['green']!, suffix: 'green');
      File('${dir.path}/${green.name}.png')
          .writeAsBytesSync(encodePng(exportSheet(green)));
      File('${dir.path}/${green.name}.vfx.json')
          .writeAsStringSync(jsonEncode(sidecar(green)));
    });
  }
  if (wanted('moments')) {
    // How a fight ends and the small rewards: one file and its flipbooks.
    test('moments', () {
      final dir = Directory('${out.path}/effects')..createSync();
      for (final e in vfx.momentEffects) {
        File('${dir.path}/${e.name}.png')
            .writeAsBytesSync(vfx.encodePng(vfx.exportSheet(e)));
        File('${dir.path}/${e.name}.vfx.json')
            .writeAsStringSync(jsonEncode(vfx.sidecar(e)));
      }
      File('${dir.path}/${vfx.momentsFile}')
          .writeAsStringSync(jsonEncode(vfx.momentsJson()));
    });
  }
  if (wanted('formChange')) {
    // A monster changing form on a screen of its own: one file and its
    // flipbooks.
    test('formChange', () {
      final dir = Directory('${out.path}/effects')..createSync();
      for (final e in form_change.formChangeEffects) {
        File('${dir.path}/${e.name}.png')
            .writeAsBytesSync(form_change.encodePng(form_change.exportSheet(e)));
        File('${dir.path}/${e.name}.vfx.json')
            .writeAsStringSync(jsonEncode(form_change.sidecar(e)));
      }
      File('${dir.path}/${form_change.formChangesFile}')
          .writeAsStringSync(jsonEncode(form_change.formChangesJson()));
    });
  }
  if (wanted('icons')) {
    test('icons', () async {
      final made = await itemIcons();
      final dir = Directory('${out.path}/ui')..createSync();
      File('${dir.path}/items.png').writeAsBytesSync(made.png);
      File('${dir.path}/items.json').writeAsBytesSync(made.json);
    });
  }
  files('fonts', () => fontFilesJob('dialog'));
  // How the screen goes from walking to fighting: one file and its sheets.
  files('fightOpenings', fightOpenings.fightOpeningFiles);
  if (wanted('spottedMarks')) {
    // The marks over someone who sees you: one file and its flipbooks.
    test('spottedMarks', () {
      final dir = Directory('${out.path}/effects')..createSync();
      for (final f in spotted.spottedMarkFiles().entries) {
        File('${dir.path}/${f.key}').writeAsBytesSync(f.value);
      }
    });
  }
}
