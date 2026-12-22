// The equip set page (Save page, "Export equip set"): it lists the saved
// characters on a phone, the Retroid and a desktop, and its button writes
// the set (equip.json and every file it lists) into a folder of its own.
import 'dart:convert';
import 'dart:io';

import 'package:app_shell/app_shell.dart';
import 'package:character_creator/src/game_pack/equip_set.dart';
import 'package:character_creator/src/library.dart';
import 'package:character_creator/src/theme.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final size in const [Size(360, 640), Size(451, 393), Size(1280, 720)]) {
    testWidgets('the page lists outfits and makes a set at $size', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final tmp = (await t.runAsync(
        () => Directory.systemTemp.createTemp('equip_set'),
      ))!;
      final locker = AssetLocker.atDirectory(
        'character_creator',
        Directory('${tmp.path}/locker'),
      );
      await t.runAsync(() async {
        for (final d in [keiDesign, boDesign]) {
          await locker.save(
            type: AssetType.preset,
            name: d.name,
            bytes: characterBytes(d),
            extension: 'json',
            tags: const ['character', 'character creator'],
            extra: const {'kind': 'character'},
          );
        }
      });
      final out = Directory('${tmp.path}/out');
      await t.pumpWidget(
        MaterialApp(
          theme: Cc.theme(),
          home: EquipSetPage(
            locker: locker,
            player: junoDesign,
            look: FacetLook.ps1,
            place: () async => (fs: IoLockerFs(out), parent: '', shown: 'out'),
            make: (j) async => equipSetJob(j),
          ),
        ),
      );
      final state = t.state<EquipSetPageState>(find.byType(EquipSetPage));
      await t.runAsync(state.reload);
      await t.pump();
      expect(t.takeException(), isNull);
      expect(find.text('Equip set'), findsOneWidget);
      expect(find.text(keiDesign.name), findsOneWidget);
      await t.tap(find.text(keiDesign.name));
      await t.pump();
      expect(state.picked, hasLength(1));
      await t.runAsync(state.make);
      await t.pump();
      expect(state.done, startsWith('Saved'), reason: state.done);
      final index = jsonDecode(
        File(
          '${out.path}/${equipFolderName(junoDesign.name)}/'
          '$equipSetFile',
        ).readAsStringSync(),
      ) as Map;
      expect(
        [for (final o in index['outfits'] as List) (o as Map)['name']],
        [junoDesign.name, keiDesign.name],
      );
      expect((index['body'] as Map)['underclothes'], state.under.name);
      await t.runAsync(() => tmp.delete(recursive: true));
    });
  }
}
