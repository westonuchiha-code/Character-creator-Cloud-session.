// Writes the demo's assets with the creators' own exporters into
// ../../assets/exports. --dart-define=ONLY=yard,pieces writes some.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:character_creator/src/fonts/font_export.dart';
import 'package:character_creator/src/game_pack/game_pack.dart';
import 'package:character_creator/src/game_pack/pack_extras.dart';
import 'package:character_creator/src/items/item_render.dart';
import 'package:character_creator/src/monsters/monster_render.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:export_assets/slim.dart';
import 'package:export_assets/yard.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_kit/item_kit.dart';
import 'package:monster_kit/monster_kit.dart';
import 'package:room_kit/room_kit.dart';

const look = FacetLook.clean;

/// The enemies, ready-made monsters by name.
const enemies = {
  'slow': 'Green Blob',
  'quick': 'Red Rock Crab',
  'hunter': 'Rust Biter',
};

/// How big they are, by the Monster Creator's own Size slider: as they come,
/// they are lost among crates a metre high.
const enemySizes = {'slow': 0.85, 'quick': 0.85};

/// The player, one of the ready-made cast.
const player = String.fromEnvironment('PLAYER', defaultValue: 'Sparky');

const playerMoves = {'idle', 'walk', 'run', 'fallThrownBack', 'cheerFists'};

/// The power-ups. (The ring stands in for the longer blast until the
/// Item Creator has a flame.)
const pickups = {
  'pickSpeed': 'powerSneaker.sunset',
  'pickBlast': 'powerRing.gold',
};

/// The Game UI's pieces on the screen, in one theme, and the touch
/// controls in one style.
const uiTheme = 'candy';
const uiPieces = [
  'window_candy', 'button_candy', 'icon_party', 'item_bomb', //
  'status_burn', 'status_haste',
];
const touchStyle = 'retro';
const touchKinds = [
  'touch_stick', 'touch_stick_knob', 'touch_button_big', 'touch_pause', //
];

/// Tried for the blast, and what else flies about.
const effects = [
  'blast_small', 'blast_medium', 'vape_fire_small', 'gun_fire_hit', //
  'bomb_throw_explosion', 'wreck_fireball', 'debris_wood', 'smoke_puff',
  'item_pickup', 'enemy_fade', 'interact_sparkle',
];

void main() {
  const only = String.fromEnvironment('ONLY');
  final out = Directory('../../assets/exports')..createSync(recursive: true);
  void write(String id, String of, Future<Uint8List> Function() make) {
    if (only.isNotEmpty && !only.split(',').contains(of)) return;
    test(id, () async {
      final t = Stopwatch()..start();
      final bytes = await make();
      File('${out.path}/$id.glb').writeAsBytesSync(bytes);
      // ignore: avoid_print
      print('$id: ${bytes.length ~/ 1024} KB, ${t.elapsedMilliseconds} ms');
    }, timeout: const Timeout(Duration(minutes: 9)));
  }

  write('yard', 'yard', () async {
    final d = yard(), fixed = repairRoom(d);
    expect(fixed.objects.length, d.objects.length);
    return exportRoomGlb(fixed, look: look);
  });
  write('pieces', 'pieces', () async {
    final d = factoryPieces(), fixed = repairRoom(d);
    expect(fixed.objects.length, pieces.length);
    return exportRoomGlb(fixed, look: look);
  });
  for (final MapEntry(key: id, value: name) in enemies.entries) {
    write(id, 'enemies', () async {
      var d = MonsterKit.types.values
          .expand((t) => t.presets)
          .firstWhere((m) => m.name == name);
      if (enemySizes[id] case final size?) {
        d = d.copyWith(sizes: {...d.sizes, 'size': size});
      }
      return monsterGlbJob((d.toJson(), look.index));
    });
  }
  write('bomb', 'items', () async {
    // As big as the Item Creator makes it, to be seen from up here.
    final d = gameItemPresets
        .firstWhere((i) => i.name == 'Cartoon Bomb')
        .withSlider('spikeSize', 1);
    return itemGlbJob((d.toJson(), look.index));
  });
  for (final MapEntry(key: id, value: way) in pickups.entries) {
    write(id, 'items', () async {
      final d = plainPresets
          .firstWhere((i) => i.family == 'pickup')
          .withPart('pickupKind', way.split('.').first)
          .withPart('pickupWay', way);
      return itemGlbJob((d.toJson(), look.index));
    });
  }
  if (only.isEmpty || only.split(',').contains('effects')) {
    test('effects', () {
      final dir = Directory('${out.path}/effects')..createSync();
      for (final e in effects) {
        final made = packEffectJob(e);
        File('${dir.path}/$e.png').writeAsBytesSync(made.png);
        File('${dir.path}/$e.vfx.json').writeAsBytesSync(made.json);
        final j = jsonDecode(utf8.decode(made.json)) as Map;
        // ignore: avoid_print
        print(
          '$e: ${j['frameCount']} at ${j['fps']}, '
          '${j['billboardMetres']} m, pivot ${j['pivot']}, ${j['blend']}',
        );
      }
    });
  }
  void files(String of, Map<String, Uint8List> Function() make) {
    if (only.isNotEmpty && !only.split(',').contains(of)) return;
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
      styles: const [touchStyle],
      touch: const [],
    ));
    return {
      for (final n in uiPieces)
        for (final f in ['$n.png', '$n.ui.json']) f: kit[f]!,
    };
  });
  files('touch', () {
    final kit = packUiJob((
      themes: const [],
      styles: const [],
      touch: const [touchStyle],
    ));
    return {
      for (final k in touchKinds)
        for (final f in ['png', 'ui.json'])
          'race_${k}_$uiTheme.$f': kit['race_${k}_$uiTheme.$f']!,
    };
  });
  files('fonts', () => fontFilesJob('dialog'));
  write('player', 'player', () async {
    final d = castDesigns.firstWhere((c) => c.name == player);
    final whole = await facetGlbExportJob((
      d.toJson(),
      look.index,
      false,
      FaceSets.small.toJson(),
      false,
      0,
    ));
    return keepClips(whole, playerMoves);
  });
}
