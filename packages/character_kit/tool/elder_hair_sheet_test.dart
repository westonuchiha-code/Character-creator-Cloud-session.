// Review sheet for the older heads' hair (thinning on top, a bun at the
// back, short set curls) in the grey, salt-and-pepper, white and blue
// rinse colours, on every base: front, three-quarter and back.
//
//   flutter test tool/elder_hair_sheet_test.dart --dart-define=OUT=/some/dir
import 'dart:io';

import 'package:character_kit/facet.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'faces_sheet_test.dart' show Cell, clean, ps1, sheet;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: '.');
  setUpAll(() async {
    final l = FontLoader('Inter');
    final f = File('/usr/share/fonts/opentype/inter/Inter-Regular.otf');
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
    await l.load();
    Directory(out).createSync(recursive: true);
  });

  test('older hair on every base', () async {
    const styles = ['thinningTop', 'lowBun', 'setCurls'];
    const ways = ['Steel grey', 'Salt and pepper', 'Snow white', 'Blue rinse'];
    for (final look in [clean, ps1]) {
      await sheet(
        '$out/elder_hair_${look == clean ? 'clean' : 'ps1'}.png',
        'Older hair on every base (${look.label}): front, 3/4, side, back',
        [
          for (final id in styles)
            for (final d in facetBaseDesigns) '$id\n${d.name}',
        ],
        [
          for (final (i, id) in styles.indexed)
            for (final (j, d) in facetBaseDesigns.indexed)
              () {
                final way = hairColorways.firstWhere(
                  (w) => w.name == ways[(i + j) % ways.length],
                );
                final aged = d
                    .copyWith(
                      hair: id,
                      face: FaceDesign.fromJson({
                        ...d.face.toJson(),
                        'age': 3,
                        'ears': true,
                      }),
                      accessories: {
                        for (final e in d.accessories.entries)
                          if (e.key != PartSlot.head) e.key: e.value,
                      },
                    )
                    .copyWith(
                      colors: {
                        for (final e in d.colors.entries)
                          if (!const {
                            ColorChannel.hairShade,
                            ColorChannel.hairLight,
                            ColorChannel.hairRoots,
                          }.contains(e.key))
                            e.key: e.value,
                        ...way.colors,
                      },
                    );
                return [
                  for (final (turn, name) in [
                    (0.0, 'front'),
                    (38.0, '3/4'),
                    (90.0, 'side'),
                    (180.0, 'back'),
                  ])
                    (aged, look, null, turn, '${way.name} · $name') as Cell,
                ];
              }(),
        ],
      );
    }
  }, timeout: const Timeout(Duration(minutes: 20)));
}
