// Effects + emote bubbles export: flipbook PNG sheets + JSON sidecars (see
// EXPORTS.md, "Effects"), the hits in every size, plus preview sheets fx.png, smoke.png and
// emotes.png. Smoke is also exported tinted (`<name>_cyan`, `_violet`).
//   flutter test tool/fx_export_test.dart --dart-define=OUT=/dir
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vfx_kit/vfx_kit.dart';

void main() {
  const out = String.fromEnvironment('OUT', defaultValue: 'build/fx');
  const frame = int.fromEnvironment('FRAME', defaultValue: 64);
  // (FRAME given: every effect at it; else each at its own size.)
  const given = bool.hasEnvironment('FRAME');
  test('fx export', () {
    for (final fx in vfxLibrary) {
      final png = exportEffect(fx, out, drawnSize: given ? frame : null);
      expect(png.lengthSync(), greaterThan(0));
    }
    for (final fx in sizedHits) {
      expect(exportEffect(fx, out).lengthSync(), greaterThan(0));
    }
    for (final fx in smokeVariants().where((f) => f.tint != 0xFFFFFFFF)) {
      expect(
        exportEffect(fx, out, drawnSize: frame).lengthSync(),
        greaterThan(0),
      );
    }
    File('$out/smoke.png').writeAsBytesSync(
      encodePng(contactSheet(smokeVariants(), frameSize: frame)),
    );
    exportEmotes(out);
    File(
      '$out/fx.png',
    ).writeAsBytesSync(encodePng(contactSheet(vfxLibrary, frameSize: frame)));
    File(
      '$out/spells.png',
    ).writeAsBytesSync(encodePng(contactSheet(spellEffects, frameSize: frame)));
    File('$out/status.png').writeAsBytesSync(
      encodePng(contactSheet(statusEffects, frameSize: frame)),
    );
    File('$out/emotes.png').writeAsBytesSync(encodePng(emoteContactSheet()));
  });
}
