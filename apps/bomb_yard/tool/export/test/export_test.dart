// Writes the demo's assets with the creators' own exporters into
// ../../assets/exports. --dart-define=ONLY=yard,pieces writes some.
import 'dart:io';
import 'dart:typed_data';

import 'package:character_creator/src/items/item_render.dart';
import 'package:character_creator/src/monsters/monster_render.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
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
    final d = gameItemPresets.firstWhere((i) => i.name == 'Cartoon Bomb');
    return itemGlbJob((d.toJson(), look.index));
  });
  write('player', 'player', () async {
    final d = castDesigns.firstWhere((c) => c.name == player);
    return facetGlbExportJob((
      d.toJson(),
      look.index,
      false,
      FaceSets.small.toJson(),
      false,
      0,
    ));
  });
}
