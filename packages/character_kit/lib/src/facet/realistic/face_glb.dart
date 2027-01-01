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
/// them ([moves]: for a face whose eyes blink and glance with pictures
/// of their own, [RFaceLook.eyesMove]), each as what it shows: `face_neutral` first, the named faces,
/// the moods of [sets] ([moodFaceSet]), then [realisticFaceSets].
List<(String, RFaceParts)> realisticFaceList([
  FaceSets sets = FaceSets.standard,
  MoodFaceSet? moods,
  RealisticSex sex = RealisticSex.female,
  bool moves = false,
]) => [
  for (final f in facetFaceOrder)
    ('face_${f.name}', RFaceParts.of(faceStateOf(f), moves: moves)),
  for (final (n, s) in (moods ?? moodFaceSet(sets)).pictures)
    (n, _moodParts(n, s, sex, moves)),
  ...realisticFaceSets,
  if (moves)
    for (final (i, n) in realisticEyeMoves.indexed)
      ('eyes_$n', RFaceParts(eyeR: i + 16, eyeL: i + 16)),
  if (RFaceParts.hasHalves(sex)) ...[
    for (final (i, n) in realisticEyeNames.indexed)
      ('eyes_$n@50', RFaceParts(eyeR: i, eyeL: i, eyesHalf: true)),
    for (final (i, n) in realisticMouthNames.indexed)
      (
        'mouth_$n@50',
        RFaceParts(mouthSet: RMouthSet.mouths, mouth: i, mouthHalf: true),
      ),
  ],
];

// The mood picture [name] shows [s]. A mood at part strength on a body
// with halfway pictures has the mood's own eyes and mouth halfway there
// (the nearest whole tile would jump from rest straight to the full
// expression), its brows at that strength.
RFaceParts _moodParts(String name, FaceState s, RealisticSex sex, bool moves) {
  final p = RFaceParts.of(s.quantised, moves: moves);
  final part = RegExp(r'^mood_([A-Za-z]+)@\d+(.*)$').firstMatch(name);
  if (part == null || !RFaceParts.hasHalves(sex)) return p;
  final (mood, moving) = (part[1]!, part[2]!);
  // (A blink's lids are its own pictures.)
  if (moving.startsWith('_blink') || moving.startsWith('_lids')) return p;
  final full = RFaceParts.of(
    FaceState.mood(Mood.values.byName(mood), 1).quantised,
    moves: moves,
  );
  return p.halfwayTo(full, mouth: moving.isEmpty);
}

/// Every face picture of [look] by name (RGBA, [RFacePainter.size]
/// square), in file order.
List<(String, Uint8List)> realisticFacePictures(
  RFaceLook look, [
  FaceSets sets = FaceSets.standard,
  RealisticSex? sex,
]) {
  final p = RFacePainter.of(look, sex);
  return [
    for (final (n, parts) in realisticFaceList(
      sets,
      null,
      p.sex,
      look.eyesMove,
    ))
      (n, p.picture(parts)),
  ];
}

/// The realistic sets as the file's `extras.faces` names them: which
/// picture is which eyes and mouth, the speech mouths with their
/// sounds, and how they chain (the owner's key).
Map<String, Object?> realisticFaceSetsJson([
  RealisticSex sex = RealisticSex.female,
  bool moves = false,
]) => {
  'eyes': {
    for (final n in realisticEyeNames) n: 'eyes_$n',
    if (moves)
      for (final n in realisticEyeMoves) n: 'eyes_$n',
  },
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
  // From rest to each expression by way of its halfway picture.
  if (RFaceParts.hasHalves(sex))
    'halfway': {
      'eyes': {for (final n in realisticEyeNames) n: 'eyes_$n@50'},
      'mouths': {for (final n in realisticMouthNames) n: 'mouth_$n@50'},
      'how':
          'To change a face without a jump, show the old mood at 50, the '
          'new mood at 50, then the new mood (faces.moodStrengths names '
          'them), about 0.06 seconds each. From rest: the new mood at 50 '
          'first. The same with the eyes and mouths on their own.',
    },
  // A blink through the lids' own pictures.
  'blinkChain': [
    'eyes_neutral',
    if (moves) ...['eyes_blink1', 'eyes_blink2', 'eyes_blink3'],
    if (!moves) 'eyes_drowsy',
    'eyes_closed',
    if (moves) ...['eyes_blink3', 'eyes_blink2', 'eyes_blink1'],
    if (!moves) 'eyes_drowsy',
    'eyes_neutral',
  ],
};

/// Which eyes and mouth [state] is shown with (by the sets' names): for
/// a game that lays the layers itself.
Map<String, Object?> realisticFacePartsJson(
  FaceState state, {
  bool moves = false,
}) {
  final p = RFaceParts.of(state, moves: moves);
  String eye(int i) => i < 0 ? 'own' : realisticEyeName(i);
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
