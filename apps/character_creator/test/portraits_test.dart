import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:character_creator/src/portraits.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the set covers every basic emotion, each its own face', () {
    final ids = [for (final e in portraitEmotions) e.id];
    expect(ids, [
      'neutral', 'happy', 'laughing', 'sad', 'crying', 'angry', //
      'surprised', 'scared', 'worried', 'disgusted', 'embarrassed',
      'determined', 'smirk', 'wink', 'pout', 'sleepy', 'excited', 'thinking',
    ]);
    final moods = [for (final e in portraitEmotions) e.mood];
    expect(moods.toSet().length, moods.length, reason: 'no face twice');
    expect(moods.first, isNull, reason: 'neutral: no mood on');
    expect(moods.skip(1), everyElement(isNotNull));
    expect(portraitName('Juno', portraitEmotions[3]), 'Juno - Sad');
    expect(portraitName('  ', portraitEmotions[0]), 'Character - Neutral');
  });

  // Every body the creator offers, also at the ends of its sliders.
  final bases = [
    for (final d in facetBaseDesigns) ...[
      (d.body, d),
      ('${d.body} short, big head', d.copyWith(proportions: shortBig)),
      ('${d.body} tall, small head', d.copyWith(proportions: tallSmall)),
    ],
  ];
  for (final (name, d) in bases) {
    test('portraits of $name: a face in a clear frame, moods differ', () async {
      final rig = await PortraitRig.build(d, FacetLook.ps1);
      Future<ui.Image> decode(Uint8List png) async {
        final codec = await ui.instantiateImageCodec(png);
        return (await codec.getNextFrame()).image;
      }

      final seen = <String>{};
      for (final e in [portraitEmotions.first, portraitEmotions[4]]) {
        final png = await rig.portrait(e, size: 96);
        final img = await decode(png);
        expect((img.width, img.height), (96, 96));
        final px = (await img.toByteData())!;
        int alpha(int x, int y) => px.getUint8((y * 96 + x) * 4 + 3);
        expect(alpha(48, 40), greaterThan(0), reason: '${e.id}: face drawn');
        expect(alpha(0, 0), 0, reason: '${e.id}: corner transparent');
        // (The head fits: the top row stays mostly clear.)
        var top = 0;
        for (var x = 0; x < 96; x++) {
          if (alpha(x, 0) > 0) top++;
        }
        expect(top, lessThan(48), reason: '${e.id}: head not cut off');
        seen.add(String.fromCharCodes(px.buffer.asUint8List()));
        img.dispose();
      }
      expect(seen.length, 2, reason: 'neutral and crying look different');
      rig.dispose();
    });
  }
}

const shortBig = Proportions(
  height: Proportions.min,
  head: Proportions.max,
  legs: Proportions.min,
  shoulders: Proportions.min,
  build: Proportions.min,
);
const tallSmall = Proportions(
  height: Proportions.max,
  head: Proportions.min,
  legs: Proportions.max,
  shoulders: Proportions.max,
  build: Proportions.max,
);
