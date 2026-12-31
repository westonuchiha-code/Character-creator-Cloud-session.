// Writes the demo's assets with the creators' own exporters into
// ../../assets/exports. --dart-define=ONLY=bedroom,people writes some.
import 'dart:io';
import 'dart:typed_data';

import 'package:character_creator/src/fonts/font_export.dart';
import 'package:character_creator/src/game_pack/game_pack.dart';
import 'package:character_creator/src/monsters/monster_render.dart';
import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:export_assets/people.dart';
import 'package:export_assets/slim.dart';
import 'package:export_assets/stand_in_rooms.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';
import 'package:room_kit/room_kit.dart';

const look = FacetLook.clean;

/// The monsters, ready-made ones by name.
const monsters = {
  'fireCat': 'Fire Cat',
  'waterCrab': 'Water Crab',
  'poisonMushroom': 'Poison Mushroom',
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
const touchStyle = 'retro';
const touchKinds = [
  'touch_stick', 'touch_stick_knob', 'touch_button_big', 'touch_pause', //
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
    }, timeout: const Timeout(Duration(minutes: 9)));
  }

  for (final MapEntry(key: id, value: make) in {'bedroom': bedroom}.entries) {
    write(id, 'rooms', () {
      final d = make(), fixed = repairRoom(d);
      expect(fixed.objects.length, d.objects.length);
      return exportRoomGlb(fixed, look: look);
    });
  }
  for (final MapEntry(key: id, value: (design, moves)) in people.entries) {
    write(id, 'people', () {
      // (Read back, a design keeps only what the creator knows.)
      final d = RealisticDesign.fromJson(design);
      return keepClips(
        realisticGlbJob((d.toJson(), moves.toList(), true, 1024)),
        moves,
      );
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
  files('fonts', () => fontFilesJob('dialog'));
}
