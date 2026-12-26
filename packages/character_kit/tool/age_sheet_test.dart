// Review sheets for the face's age (FaceDesign.age): every step on every
// base, across skin tones, moods and words, PS1 and clean.
//
//   flutter test tool/age_sheet_test.dart --dart-define=OUT=/some/dir
import 'dart:io';

import 'package:character_kit/facet.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'faces_sheet_test.dart'
    show Cell, clean, face, front, ps1, quarter, sheet;

CharacterDesign _skin(CharacterDesign d, String tone) => d.copyWith(
  colors: {
    ...d.colors,
    ColorChannel.skin: skinTones.firstWhere((t) => t.id == tone).color,
  }..remove(ColorChannel.skinShade),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: '.');
  const only = String.fromEnvironment('ONLY');
  final bases = {'Juno': junoDesign, 'Kei': keiDesign, 'Bo': boDesign};
  const ages = [0, 1, 2, 3, 4];
  setUpAll(() async {
    final l = FontLoader('Inter');
    final f = File('/usr/share/fonts/opentype/inter/Inter-Regular.otf');
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
    await l.load();
    Directory(out).createSync(recursive: true);
  });

  test('ages on every base', () async {
    if (only.isNotEmpty && only != 'bases') return;
    for (final look in [clean, ps1]) {
      await sheet(
        '$out/age_bases_${look == clean ? 'clean' : 'ps1'}.png',
        'Age 0-4 on every base (${look.label})',
        [
          for (final n in bases.keys)
            for (final t in ['front', '3/4']) '$n\n$t',
        ],
        [
          for (final d in bases.values)
            for (final turn in [front, quarter])
              [
                for (final a in ages)
                  (face(d, {'age': a}), look, null, turn, 'age $a') as Cell,
              ],
        ],
      );
    }
  }, timeout: const Timeout(Duration(minutes: 20)));

  test('ages by skin tone', () async {
    if (only.isNotEmpty && only != 'skin') return;
    const tones = ['porcelain', 'light', 'tan', 'brown', 'darkest', 'mint'];
    for (final (n, d) in [('Juno', junoDesign), ('Kei', keiDesign)]) {
      await sheet(
        '$out/age_skin_$n.png',
        'Age by skin tone ($n, front, clean)',
        tones,
        [
          for (final t in tones)
            [
              for (final a in ages)
                (face(_skin(d, t), {'age': a}), clean, null, front, 'age $a')
                    as Cell,
            ],
        ],
      );
    }
  }, timeout: const Timeout(Duration(minutes: 20)));

  test('ages through moods and words', () async {
    if (only.isNotEmpty && only != 'moods') return;
    final states = <(String, FaceState?)>[
      ('neutral', null),
      for (final m in [
        Mood.joy,
        Mood.anger,
        Mood.sadness,
        Mood.surprise,
        Mood.sleepiness,
      ])
        (m.name, FaceState.mood(m)),
      for (final f in [FacetFace.mouthA, FacetFace.mouthO, FacetFace.mouthE])
        (f.name, faceStateOf(f)),
    ];
    for (final (n, d) in [
      ('Juno', junoDesign),
      ('Kei', _skin(keiDesign, 'brown')),
      ('Bo', boDesign),
    ]) {
      await sheet(
        '$out/age_moods_$n.png',
        'Age through moods and words ($n, front, clean)',
        [
          for (final a in [0, 2, 4]) 'age $a',
        ],
        [
          for (final a in [0, 2, 4])
            [
              for (final (label, st) in states)
                (face(d, {'age': a}), clean, st, front, label) as Cell,
            ],
        ],
      );
    }
  }, timeout: const Timeout(Duration(minutes: 20)));
}
