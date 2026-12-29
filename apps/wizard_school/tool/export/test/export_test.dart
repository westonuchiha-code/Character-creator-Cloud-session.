// Writes the game's assets with the creators' own exporters into
// ../../assets/exports. ONLY=yard,girl,wand writes some of them. The girl
// takes about two minutes; her whole file is kept in build/, and
// SLIM=true only picks the moves out of it again.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:export_assets/slim.dart';
import 'package:export_assets/try_out_yard.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

/// The moves the game plays (add one here when the game needs it).
const girlMoves = {'idle', 'walk', 'run', 'jumpBig', 'fall', 'land'};

void main() {
  const only = String.fromEnvironment('ONLY');
  final out = Directory('../../assets/exports')..createSync(recursive: true);
  Future<void> write(String id, Future<Uint8List> Function() make) async {
    if (only.isNotEmpty && !only.split(',').contains(id)) return;
    final t = Stopwatch()..start();
    final bytes = await make();
    File('${out.path}/$id.glb').writeAsBytesSync(bytes);
    // ignore: avoid_print
    print('$id: ${bytes.length ~/ 1024} KB, ${t.elapsedMilliseconds} ms');
  }

  // (The PS1 look: the engine's default, and this game's.)
  const look = FacetLook.ps1;
  Map<String, Object?> saved(String name) => jsonDecode(
    File('../../characters/$name.character.json').readAsStringSync(),
  ) as Map<String, Object?>;

  test('exports', () async {
    await write('yard', () async {
      final d = tryOutYard();
      // (Nothing dropped or moved by the creator's own rules.)
      final fixed = repairRoom(d);
      expect(fixed.landforms.length, d.landforms.length);
      return exportRoomGlb(fixed, look: look);
    });
    final girl = saved('heroine');
    await write('wand', () async {
      final d = CharacterDesign.fromJson(girl);
      return exportGearGlb(d.rightHand!, look: look)!;
    });
    await write('girl', () async {
      final whole = File('build/girl_whole.glb');
      if (!const bool.fromEnvironment('SLIM')) {
        whole.parent.createSync(recursive: true);
        whole.writeAsBytesSync(
          await facetGlbExportJob((
            girl,
            look.index,
            false,
            FaceSets.small.toJson(),
            false,
            0,
          )),
        );
      }
      return keepClips(whole.readAsBytesSync(), girlMoves);
    });
  }, timeout: const Timeout(Duration(minutes: 9)));
}
