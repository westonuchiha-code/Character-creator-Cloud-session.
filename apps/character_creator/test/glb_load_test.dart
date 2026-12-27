import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:character_creator/src/exports.dart';
import 'package:character_creator/src/glb_files.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_creator/src/rides/ride_render.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:ride_kit/ride_kit.dart';

import 'cast/cast_harness.dart';

void main() {
  testWidgets('Load .glb lists the exported files in the app and loads one '
      'as a new unsaved design', (tester) async {
    final folder = Directory.systemTemp.createTempSync('glb_load');
    addTearDown(() => folder.deleteSync(recursive: true));
    Exports.folderOverride = folder;
    addTearDown(() => Exports.folderOverride = null);
    final juno = CharacterDesign.random(5).copyWith(name: 'Juno');
    final board = skateboardPresets.first.copyWith(name: 'My board');
    await tester.runAsync(() async {
      File(p.join(folder.path, 'Juno.glb'))
          .writeAsBytesSync(facetGlbJob((juno.toJson(), 0)));
      Directory(p.join(folder.path, 'Juno equipment')).createSync();
      File(p.join(folder.path, 'Juno equipment', 'My board.glb'))
          .writeAsBytesSync(rideGlbJob((board.toJson(), 0, null)));
      // (No design in it: left out.)
      File(p.join(folder.path, 'junk.glb')).writeAsBytesSync(Uint8List(40));
      final found = await scanGlbFiles(folder);
      expect(found.map((f) => f.name).toSet(), {'Juno', 'My board'});
      expect(found.map((f) => f.kind).toSet(), {'character', 'ride'});
    });

    final home = await pumpCast(tester);
    home.savedId = 'keep-me';
    final load = home.loadGlbFile();
    for (var i = 0; i < 20 && find.text('LOAD .GLB').evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.textContaining('Juno  '), findsOneWidget);
    expect(find.textContaining('My board'), findsNothing); // its own tab
    await tester.tap(find.textContaining('Juno  '));
    await tester.pump(const Duration(milliseconds: 300));
    await load;
    expect(home.ctl.design.name, 'Juno');
    expect(home.savedId, isNull, reason: 'a new design, never a saved one');
  });

  test('Load .glb lists only what it can load', () async {
    final folder = Directory.systemTemp.createTempSync('glb_list');
    addTearDown(() => folder.deleteSync(recursive: true));
    void put(String name, Map<String, Object?> design) {
      final json = utf8.encode(
        jsonEncode({
          'asset': {'version': '2.0'},
          'extras': {'design': design},
        }),
      );
      final b = BytesBuilder();
      void u32(int v) => b.add(
        (ByteData(4)..setUint32(0, v, Endian.little)).buffer.asUint8List(),
      );
      u32(0x46546C67);
      u32(2);
      u32(20 + json.length);
      u32(json.length);
      u32(0x4E4F534A);
      b.add(json);
      File(p.join(folder.path, '$name.glb')).writeAsBytesSync(b.takeBytes());
    }

    final juno = junoDesign.toJson();
    put('Juno', juno);
    put('My board', skateboardPresets.first.toJson());
    // A car (its creator's own), a garment of an equip set, and a
    // character that is not a base-set one.
    put('My car', {'kind': 'car', 'version': 1, 'name': 'My car'});
    put('Jacket', {'slot': 'top', 'part': 'jacket', 'character': juno});
    put('Old', {'kind': 'character', 'version': 1});
    final found = await scanGlbFiles(folder);
    expect(found.map((f) => f.name).toSet(), {'Juno', 'My board'});
  });
}
