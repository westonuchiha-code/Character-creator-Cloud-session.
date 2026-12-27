// An equip set's bare body carries the face pictures the Save menu's
// "Faces in character exports" asks for, as the character's own .glb does:
// the page hands its face sets to the job, and the job's bare body has
// them (export gap list: faceSets wiring).
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:app_shell/app_shell.dart';
import 'package:character_creator/src/game_pack/equip_set.dart';
import 'package:character_creator/src/theme.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vfx_kit/vfx_kit.dart' show bodyBloods;

int _images(Uint8List glb) {
  final len = ByteData.sublistView(glb).getUint32(12, Endian.little);
  final json = jsonDecode(utf8.decode(glb.sublist(20, 20 + len))) as Map;
  return (json['images'] as List).length;
}

int _bodyImages(Map<String, Uint8List> files) {
  final index = jsonDecode(utf8.decode(files[equipSetFile]!)) as Map;
  return _images(files[(index['body'] as Map)['file'] as String]!);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the job makes the bare body with the face sets asked for', () {
    final player = junoDesign.toJson();
    final small = _bodyImages(
      equipSetJob((player, const [], null, 0, FaceSets.small.toJson())),
    );
    final standard = _bodyImages(
      equipSetJob((player, const [], null, 0, null)),
    );
    final model = FacetModel.build(
      bareBodyDesign(
        junoDesign,
        Underclothes.worn(junoDesign) ?? Underclothes.boxerShorts,
      ).toSpec(),
    );
    // (the same pictures as the bare body's own export with that set, and
    // the blood it can be given with its shoe prints: body_blood_test.dart)
    final blood = bodyBloods.length + 1;
    expect(
      small,
      _images(
            exportFacetGlb(model, faceSets: FaceSets.small, bareZones: true),
          ) +
          blood,
    );
    expect(standard, _images(exportFacetGlb(model, bareZones: true)) + blood);
    expect(small, lessThan(standard));
  }, timeout: const Timeout(Duration(minutes: 6)));

  testWidgets('the page hands its face sets to the job', (t) async {
    final tmp = (await t.runAsync(
      () => Directory.systemTemp.createTemp('equip_faces'),
    ))!;
    final locker = AssetLocker.atDirectory(
      'character_creator',
      Directory('${tmp.path}/locker'),
    );
    EquipSetJob? sent;
    await t.pumpWidget(
      MaterialApp(
        theme: Cc.theme(),
        home: EquipSetPage(
          locker: locker,
          player: junoDesign,
          look: FacetLook.ps1,
          faceSets: FaceSets.full.toJson(),
          place: () async => (
            fs: IoLockerFs(Directory('${tmp.path}/out')),
            parent: '',
            shown: 'out',
          ),
          make: (j) async {
            sent = j;
            return {equipSetFile: utf8.encode('{}')};
          },
        ),
      ),
    );
    final state = t.state<EquipSetPageState>(find.byType(EquipSetPage));
    await t.runAsync(state.reload);
    await t.pump();
    await t.runAsync(state.make);
    await t.pump();
    expect(sent, isNotNull);
    expect(jsonEncode(sent!.$5), jsonEncode(FaceSets.full.toJson()));
    await t.runAsync(() => tmp.delete(recursive: true));
  });
}
