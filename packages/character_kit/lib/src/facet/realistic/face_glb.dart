// The face pictures a realistic character's export carries: the very
// names every character's export has (`face_neutral`, `face_blink`, the
// lip-sync mouths, the named faces, every mood: EXPORTS.md, Faces), each
// the nearest of the owner's eyes and mouths, and after them the
// realistic style's own sets by name: the 16 eyes, the 16 expression
// mouths and the two sets of 16 speech mouths.
import 'dart:typed_data';

import '../emotion.dart';
import '../face.dart' show faceStateOf;
import '../face_sets.dart';
import '../gltf_export.dart' show facetFaceOrder;
import 'body_spec.dart' show RealisticSex;
import 'face_look.dart';
import 'face_paint.dart';

/// The realistic style's own face pictures: (name, what it shows), the
/// 16 eyes (`eyes_<name>`, the mouth at rest), the 16 expression mouths
/// (`mouth_<name>`, the eyes at rest), the English and the Japanese
/// speech mouths (`en_<name>`, `ja_<name>`).
final List<(String, RFaceParts)> realisticFaceSets = [
  for (final (i, n) in realisticEyeNames.indexed)
    ('eyes_$n', RFaceParts(eyeR: i, eyeL: i)),
  for (final (i, n) in realisticMouthNames.indexed)
    ('mouth_$n', RFaceParts(mouthSet: RMouthSet.mouths, mouth: i)),
  for (final (i, (n, _)) in realisticSpeechEn.indexed)
    ('en_$n', RFaceParts(mouthSet: RMouthSet.en, mouth: i)),
  for (final (i, (n, _)) in realisticSpeechJa.indexed)
    ('ja_$n', RFaceParts(mouthSet: RMouthSet.ja, mouth: i)),
];

/// Every face picture of [look] by name, in the order an export writes
/// them, each as what it shows: `face_neutral` first, the named faces,
/// the moods of [sets] ([moodFaceSet]), then [realisticFaceSets].
List<(String, RFaceParts)> realisticFaceList([
  FaceSets sets = FaceSets.standard,
  MoodFaceSet? moods,
]) => [
  for (final f in facetFaceOrder)
    ('face_${f.name}', RFaceParts.of(faceStateOf(f))),
  for (final (n, s) in (moods ?? moodFaceSet(sets)).pictures)
    (n, RFaceParts.of(s.quantised)),
  ...realisticFaceSets,
];

/// Every face picture of [look] by name (RGBA, [RFacePainter.size]
/// square), in file order.
List<(String, Uint8List)> realisticFacePictures(
  RFaceLook look, [
  FaceSets sets = FaceSets.standard,
  RealisticSex? sex,
]) {
  final p = RFacePainter.of(look, sex);
  return [
    for (final (n, parts) in realisticFaceList(sets)) (n, p.picture(parts)),
  ];
}

/// The realistic sets as the file's `extras.faces` names them: which
/// picture is which eyes and mouth, the speech mouths with their
/// sounds, and how they chain (the owner's key).
Map<String, Object?> realisticFaceSetsJson() => {
  'eyes': {for (final n in realisticEyeNames) n: 'eyes_$n'},
  'mouths': {for (final n in realisticMouthNames) n: 'mouth_$n'},
  'speech': {
    'en': [
      for (final (n, sounds) in realisticSpeechEn)
        {'face': 'en_$n', 'sounds': sounds},
    ],
    'ja': [
      for (final (n, sounds) in realisticSpeechJa)
        {'face': 'ja_$n', 'sounds': sounds},
    ],
    'enChains': {
      'AY': ['en_aa', 'en_iy'],
      'EY': ['en_eh', 'en_iy'],
      'OY': ['en_ao', 'en_iy'],
      'AW': ['en_aa', 'en_uw'],
      'OW': ['en_ao', 'en_uw'],
      'ER': ['en_ah', 'en_r'],
    },
    'how':
        'English: H takes the next vowel; TH covers thin and this. '
        'Japanese: the consonant, then the vowel (H follows the vowel); '
        'hold long vowels; for the small tsu hold the next consonant; '
        'for N use ja_pbm before P/B/M, ja_tdn before T/D, ja_kg before '
        'K/G, ja_n otherwise.',
  },
  // A blink through the lids' own pictures.
  'blinkChain': [
    'eyes_neutral',
    'eyes_drowsy',
    'eyes_closed',
    'eyes_drowsy',
    'eyes_neutral',
  ],
};

/// Which eyes and mouth [state] is shown with (by the sets' names): for
/// a game that lays the layers itself.
Map<String, Object?> realisticFacePartsJson(FaceState state) {
  final p = RFaceParts.of(state);
  String eye(int i) => i < 0 ? 'own' : realisticEyeNames[i];
  return {
    'eyeR': eye(p.eyeR),
    'eyeL': eye(p.eyeL),
    'mouth': switch (p.mouthSet) {
      RMouthSet.own => 'own',
      RMouthSet.mouths => 'mouth_${realisticMouthNames[p.mouth]}',
      RMouthSet.en => 'en_${realisticSpeechEn[p.mouth].$1}',
      RMouthSet.ja => 'ja_${realisticSpeechJa[p.mouth].$1}',
    },
  };
}
