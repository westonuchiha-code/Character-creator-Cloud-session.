// The catching looks reach a game: every effect they use is in a game
// pack, and carries the one file that says how each look is played.
import 'dart:convert';

import 'package:character_creator/src/game_pack/pack_extras.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vfx_kit/vfx_kit.dart'
    show catchLookEffects, catchLooks, catchLooksFile;

void main() {
  test('the looks are exported with the effects they use', () {
    final inPack = {for (final (name, _) in allPackEffects()) name};
    for (final e in catchLookEffects()) {
      expect(inPack, contains(e));
      final made = packEffectJob(e);
      expect(made.png, isNotEmpty);
      expect(jsonDecode(utf8.decode(made.json)), containsPair('name', e));
      final file = made.rigs[catchLooksFile]!;
      expect(file.effects, catchLookEffects());
      final j = jsonDecode(utf8.decode(file.bytes)) as Map;
      final looks = (j['looks'] as List).cast<Map>();
      expect(looks.map((l) => l['name']), catchLooks.map((l) => l.name));
      for (final l in looks) {
        expect(l['in'], isNotNull);
        expect(l['out'], isNotNull);
      }
    }
    // (An effect no look uses has no such file.)
    expect(packEffectJob('smoke_puff').rigs, isNot(contains(catchLooksFile)));
  });
}
