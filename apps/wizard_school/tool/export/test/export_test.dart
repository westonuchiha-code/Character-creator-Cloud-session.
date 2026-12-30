// Writes the game's assets with the creators' own exporters into
// ../../assets/exports. ONLY=yard,wand writes some of them (yard, wand,
// girl, teacher, coins, ui, sounds, font). The people take about two
// minutes each; their whole files are kept in build/, and SLIM=true only
// picks the moves out of them again.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:car_kit/car_kit.dart';
import 'package:character_creator/src/cars/car_render.dart';
import 'package:character_creator/src/fonts/font_export.dart';
import 'package:character_creator/src/game_pack/game_pack.dart';
import 'package:character_creator/src/game_pack/pack_extras.dart';
import 'package:character_creator/src/items/item_render.dart';
import 'package:character_creator/src/monsters/monster_render.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_creator/src/sounds/sound_export.dart';
import 'package:character_kit/facet.dart';
import 'package:export_assets/morning_street.dart';
import 'package:export_assets/slim.dart';
import 'package:export_assets/school_yard.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_kit/item_kit.dart';
import 'package:lighting_kit/lighting_kit.dart';
import 'package:monster_kit/monster_kit.dart';
import 'package:room_kit/room_kit.dart';
import 'package:vfx_kit/vfx_kit.dart';

/// The moves the game plays (add one here when the game needs it).
const girlMoves = {
  'idle',
  'walk',
  'run',
  'jump',
  'longJump',
  'longJump@vape',
  'fall',
  'land',
  'vapeCast',
  'push',
  'ledgeJumpUp',
  'ledgeJumpUpRun',
  'fallThrownBack',
  'getUp',
};

/// The man with the monitors, one of the ready-made cast.
const carrierName = 'Wire';
const carrierMoves = {
  'idle', 'boxIdle', 'boxWalk', 'fallThrownBack', 'getUp', //
  'emoFrustration',
};

/// The animals of the street, ready-made ones by their names.
const dogs = {
  'dog1': 'Black and Tan Guard',
  'dog2': 'White Bulldog',
  'dog3': 'Lean Runner',
};
const dogMoves = {'idle', 'bark', 'threat', 'attack', 'lie', 'walk'};
const cats = {'cat': 'Marmalade Tom'};
const catMoves = {'idle', 'sit', 'creep', 'pounce', 'run', 'meow'};

/// The cars going by, the creators' ready-made ones.
const cars = {
  'car1': 'Hot Hatch',
  'car2': 'Kei Truck',
  'car3': 'Tall Wagon',
  'car4': 'Retro Coupe',
  'car5': 'Kei Van',
};
const teacherMoves = {'idle', 'talkCalm', 'talkExplain', 'listenNod'};

/// The coins lying about, by the Item Creator's own names.
const coins = {'coin': 'Gold Coin', 'coinRare': 'Holo Ghost POG'};

/// The Game UI's pieces on the screen, in one theme.
const uiTheme = 'candy';
const uiPieces = {
  'window', 'title_plate', 'dialog_tail', 'arrow_next', 'arrow_target', //
  'money_plate', 'icon_money_2', 'digits_hud', 'icon_talk',
  'icon_magic', 'race_stat', 'digits_race', 'digits_race_red', 'button',
  'bar_frame', 'bar_fill', 'item_food',
};

/// The touch controls: a style of the Game UI's, and what is used of it.
const touchStyle = 'retro';
const touchKinds = {
  'touch_stick', 'touch_stick_knob', 'touch_jump', //
  'touch_button_big', 'touch_pause',
};

/// The effects the game shows.
const effects = ['crit_star_burst', 'splash_small'];
const sharpEffects = ['blunt_heavy', 'landing_dust'];

/// Smoke in its violet version, the colour of her spell.
const violetSmoke = ['smoke_jet', 'smoke_burst_hand'];

/// The sounds the game plays.
const sounds = [
  'ui_coin', 'ui_pickup_rare_dry', 'ui_text_high', 'ui_text_low', //
  'ui_text_next', 'magic_wind_cast', 'magic_cast', 'magic_charge_loop',
  'world_crate_break', 'world_push_loop', 'world_button_floor', 'world_gate',
  'body_splash', 'body_grab', 'ui_move', 'ui_confirm', 'ui_count_beep',
  'thing_phone_ring_real', 'ui_quest_done', 'ui_level_up', 'ui_error',
  // The street.
  'creature_snarl',
  'creature_dog_bark',
  'creature_dog_bark_small',
  'creature_dog_growl',
  'creature_cat_meow', 'creature_cat_hiss', 'car_horn', 'car_horn_small',
  'car_engine_start', 'car_brake_squeal', 'car_pass_by', 'car_bump',
  'body_land_heavy', 'body_land', 'body_gear_rattle', 'world_glass_break',
  'place_city_loop',
];

void main() {
  const only = String.fromEnvironment('ONLY');
  final out = Directory('../../assets/exports')..createSync(recursive: true);
  bool wanted(String id) => only.isEmpty || only.split(',').contains(id);
  Future<void> write(
    String id,
    Future<Uint8List> Function() make, {
    String? of,
  }) async {
    if (!wanted(of ?? id)) return;
    final t = Stopwatch()..start();
    final bytes = await make();
    File('${out.path}/$id.glb').writeAsBytesSync(bytes);
    // ignore: avoid_print
    print('$id: ${bytes.length ~/ 1024} KB, ${t.elapsedMilliseconds} ms');
  }

  const look = FacetLook.clean;
  Map<String, Object?> saved(String name) => jsonDecode(
    File('../../characters/$name.character.json').readAsStringSync(),
  ) as Map<String, Object?>;

  test('exports', () async {
    await write('yard', () async {
      final d = schoolYard();
      // (Nothing dropped or moved by the creator's own rules.)
      final fixed = repairRoom(d);
      expect(fixed.decks.length, d.decks.length);
      expect(fixed.pits.length, d.pits.length);
      expect(fixed.objects.length, d.objects.length);
      return exportRoomGlb(fixed, look: look);
    });
    await write('street', () async {
      final d = morningStreet();
      final fixed = repairRoom(d);
      expect(fixed.buildings.length, 33);
      expect(fixed.objects.length, d.objects.length);
      return exportRoomGlb(fixed, look: look);
    });
    final girl = saved('heroine');
    await write('wand', () async {
      final d = CharacterDesign.fromJson(girl);
      return exportGearGlb(d.rightHand!, look: look)!;
    });
    for (final (id, design, moves) in [
      ('girl', girl, girlMoves),
      ('teacher', saved('teacher'), teacherMoves),
      (
        'carrier',
        castDesigns.firstWhere((c) => c.name == carrierName).toJson(),
        carrierMoves,
      ),
    ]) {
      await write(id, () async {
        final whole = File('build/${id}_whole.glb');
        if (!const bool.fromEnvironment('SLIM')) {
          whole.parent.createSync(recursive: true);
          whole.writeAsBytesSync(
            await facetGlbExportJob((
              design,
              look.index,
              false,
              FaceSets.small.toJson(),
              false,
              0,
            )),
          );
        }
        return keepClips(whole.readAsBytesSync(), moves);
      });
    }
    for (final (made, presets, moves) in [
      (dogs, dogPresets, dogMoves),
      (cats, catPresets, catMoves),
    ]) {
      for (final MapEntry(key: id, value: name) in made.entries) {
        await write(id, of: 'animals', () async {
          final d = presets.firstWhere((m) => m.name == name);
          return keepClips(monsterGlbJob((d.toJson(), look.index)), moves);
        });
      }
    }
    for (final MapEntry(key: id, value: name) in cars.entries) {
      await write(id, of: 'cars', () async {
        final d = CarKit.presets.firstWhere((c) => c.name == name);
        return carGlbDamageJob((d.toJson(), look.index, false));
      });
    }
    await write('things', () async {
      final d = streetThings();
      expect(d.objects.length, 2);
      return exportRoomGlb(d, look: look);
    });
    for (final MapEntry(key: id, value: name) in coins.entries) {
      await write(id, of: 'coins', () async {
        final d = coinPresets.firstWhere((c) => c.name == name);
        return itemGlbJob((d.toJson(), look.index));
      });
    }
    void files(String of, Map<String, Uint8List> made) {
      final dir = Directory('${out.path}/$of');
      dir.createSync();
      for (final f in dir.listSync().whereType<File>()) {
        if (!f.path.endsWith('README.md')) f.deleteSync();
      }
      for (final MapEntry(key: f, value: bytes) in made.entries) {
        File('${dir.path}/${f.split('/').last}').writeAsBytesSync(bytes);
      }
    }

    if (wanted('ui')) {
      final kit = packUiJob((
        themes: const [uiTheme],
        styles: const [touchStyle],
        touch: const [],
      ));
      final names = {
        for (final id in uiPieces)
          kit.containsKey('${id}_$uiTheme.png') ? '${id}_$uiTheme' : id,
      };
      files('ui', {
        for (final n in names)
          for (final f in ['$n.png', '$n.ui.json']) f: kit[f]!,
      });
    }
    if (wanted('touch')) {
      final kit = packUiJob((
        themes: const [],
        styles: const [],
        touch: const [touchStyle],
      ));
      final index = jsonDecode(utf8.decode(kit['racing_hud.json']!)) as Map;
      final style = (index['styles'] as List).cast<Map>().firstWhere(
        (s) => s['id'] == touchStyle,
      );
      final lines = [
        for (final l in (style['layout'] as List).cast<Map>())
          if (touchKinds.contains(l['kind'])) l,
      ];
      expect(lines.length, touchKinds.length);
      files('touch', {
        for (final l in lines)
          for (final f in ['png', 'ui.json'])
            '${l['id']}_$uiTheme.$f': kit['${l['id']}_$uiTheme.$f']!,
        // (Where they lie: the style's own lines.)
        'layout.json': utf8.encode(jsonEncode(lines)),
      });
    }
    if (wanted('sounds')) {
      final made = soundBatchJob((sounds, plainKnobs));
      files('sounds', {
        for (final s in made) ...s.files,
        'sounds.json': utf8.encode(jsonEncode([for (final s in made) s.entry])),
      });
    }
    if (wanted('effects')) {
      const enc = JsonEncoder.withIndent('  ');
      files('effects', {
        // (Drawn large, for the clean look: no blocks close up.)
        for (final f in vfxLibrary.where(
          (f) => sharpEffects.contains(f.name),
        )) ...{
          '${f.name}.png': encodePng(exportSheet(f, drawnSize: 288)),
          '${f.name}.vfx.json': utf8.encode(
            enc.convert(sidecar(f, drawnSize: 288)),
          ),
        },
        for (final e in effects) ...{
          '$e.png': packEffectJob(e).png,
          '$e.vfx.json': packEffectJob(e).json,
        },
        for (final f in vfxLibrary.where((f) => violetSmoke.contains(f.name)))
          for (final v in [
            f.withTint(smokeTints['violet']!, suffix: 'violet'),
          ]) ...{
            '${v.name}.png': encodePng(exportSheet(v)),
            '${v.name}.vfx.json': utf8.encode(enc.convert(sidecar(v))),
          },
        // (The soft shadow every game pack has.)
        'shadow_blots.png': shadowBlotsPng(),
        'shadow_blots.json': utf8.encode(
          jsonEncode(lightingSetJson()['shadow']),
        ),
      });
    }
    if (wanted('font')) files('fonts', fontFilesJob('dialog'));
  }, timeout: const Timeout(Duration(minutes: 20)));
}
