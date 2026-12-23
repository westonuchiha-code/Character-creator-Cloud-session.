import 'dart:convert';
import 'dart:io';

import 'package:game_ui_kit/game_ui_kit.dart';
import 'package:image/image.dart' as img;
import 'package:test/test.dart';

void main() {
  test('the racing HUD is in the kit\'s export and reads back', () {
    final hud = racingHudPieces();
    final all = allUiPieces().map((p) => p.name).toSet();
    for (final p in hud) {
      expect(all, contains(p.name));
    }
    final dir = Directory.systemTemp.createTempSync('racing_hud');
    addTearDown(() => dir.deleteSync(recursive: true));
    exportUiKit(dir.path, pieces: hud);
    for (final p in hud) {
      final side = jsonDecode(
        File('${dir.path}/${p.name}.ui.json').readAsStringSync(),
      ) as Map<String, Object?>;
      expect(side['format'], 'ui-piece/1', reason: p.name);
      expect(side['group'], racingGroup, reason: p.name);
      expect(side['hud'], isA<Map>(), reason: p.name);
      final png = img.decodePng(
        File('${dir.path}/${p.name}.png').readAsBytesSync(),
      )!;
      expect(png.width, p.width * p.frames.length, reason: p.name);
      expect(png.height, p.height, reason: p.name);
      // Every slot lies inside the frame and names a digit set in the
      // export, or a font for words.
      for (final s in ((side['hud']! as Map)['slots'] as List?) ?? const []) {
        final r = ((s as Map)['rect'] as List).cast<int>();
        expect(r[0] >= 0 && r[1] >= 0, isTrue, reason: p.name);
        expect(r[0] + r[2], lessThanOrEqualTo(p.width), reason: p.name);
        expect(r[1] + r[3], lessThanOrEqualTo(p.height), reason: p.name);
        if (s['digits'] != null) {
          expect(all, contains(s['digits']), reason: p.name);
        } else {
          // Words: written with a pixel font of font_kit.
          expect(s['font'], isA<String>(), reason: p.name);
          expect(s['colour'], startsWith('#'), reason: p.name);
        }
      }
    }
    // The dial's needle data, read back from the file.
    final dial =
        (jsonDecode(
              File('${dir.path}/race_speedo_dial_street.ui.json')
                  .readAsStringSync(),
            ) as Map)['hud']
            as Map;
    expect(dial['pivot'], [34, 34]);
    expect(dial['zeroAngle'], 150);
    expect(dial['sweep'], 240);
    expect(all, contains(dial['needleSteps']));
  });
}
