// What a character's face does over time (its blinks and its talking) and
// which face pictures a character export carries for it: every mood can
// blink through the in-between lid levels and talk with the lip-sync
// mouths, and moods can go in at part strength too (EXPORTS.md, Faces).
// The stage's faces (FacetCharacter.faceAt, moodFaceAt) and the file's
// `faces.timing` both come from here, so a game plays them as the
// Creator shows them.
import 'emotion.dart';
import 'face.dart' show faceStateOf;
import 'gltf_export.dart' show facetLipSync, moodTalkFace;
import 'spec.dart' show FacetFace;

/// A blink comes every this many seconds.
const faceBlinkEvery = 3.7;

/// How long the plain face's blink ([FacetFace.blink]) is shown (seconds).
/// A mood's blink runs over [blinkTime] through [blinkLevels].
const faceBlinkLength = 0.12;

/// Mouth changes a second while talking.
const faceTalkRate = 6.5;

/// The lip-sync mouths a mood's talking runs through, [faceTalkRate] a
/// second (the Mood page's Talk).
const moodTalkCycle = [
  FacetFace.mouthA,
  FacetFace.mouthClosed,
  FacetFace.mouthE,
  FacetFace.mouthO,
  FacetFace.talk,
  FacetFace.mouthClosed,
];

/// How far into its blink cycle the character called [name] starts
/// (seconds), so people side by side do not blink together: a blink
/// shows while `(time + phase) % faceBlinkEvery` is under its length.
double faceBlinkPhase(String name) => name.length * 0.37;

/// The face of [mood] at [strength], [time] seconds in, as the Mood page
/// shows it: talking runs the mouth through [moodTalkCycle]; blinking
/// closes open eyes through [blinkLevels] every [faceBlinkEvery] seconds,
/// [phase] into the cycle ([faceBlinkPhase]). Drawn-on eyes and eyes
/// already squeezed shut are left alone.
FaceState moodFaceAt(
  Mood mood,
  double strength,
  double time, {
  bool talking = false,
  bool blinking = false,
  double phase = 0,
}) {
  var f = FaceState.mood(mood, strength);
  if (talking) {
    final shape = moodTalkCycle[moodTalkStep(time)];
    f = f.withMouthOf(faceStateOf(shape));
  }
  if (blinking) f = f.blinking(blinkOpen((time + phase) % faceBlinkEvery));
  return f;
}

/// The place in [moodTalkCycle] [time] seconds into talking.
int moodTalkStep(double time) =>
    (time * faceTalkRate).floor() % moodTalkCycle.length;

/// Which face pictures a character export carries beyond the plain faces
/// (neutral, blink, the lip-sync mouths, the named faces) and every mood
/// in full with its talking picture, which always go in. Each picture is
/// the face's size (64 px square for the PS1 look), so each set costs
/// file size and textures: a game picks what it uses.
class FaceSets {
  const FaceSets({
    this.moodBlink = true,
    this.moodTalk = true,
    this.strengths = const [50],
    this.strengthsMove = false,
  });

  /// Every mood blinks in its own face: `mood_<name>_blink` (shut) and
  /// `mood_<name>_lids<percent>` (the in-between lid levels).
  final bool moodBlink;

  /// Every mood talks with each lip-sync mouth: `mood_<name>_<mouth>`
  /// (`mouthA`, `mouthClosed`, `mouthE`, `mouthO`; `_talk` always goes
  /// in).
  final bool moodTalk;

  /// Part strengths (percent, 1..99) every mood also goes in at:
  /// `mood_<name>@<percent>`.
  final List<int> strengths;

  /// Moods at the part [strengths] blink and talk too (with [moodBlink]
  /// and [moodTalk]): `mood_<name>@<percent>_blink`, ...
  final bool strengthsMove;

  /// The default: what most games use (every mood blinking and talking
  /// in its own face, and each at half strength).
  static const standard = FaceSets();

  /// The smallest: each mood in full with one talking picture.
  static const small = FaceSets(
    moodBlink: false,
    moodTalk: false,
    strengths: [],
  );

  /// Everything: each mood at a quarter, half and three quarters too,
  /// every one of them blinking and talking.
  static const full = FaceSets(strengths: [25, 50, 75], strengthsMove: true);

  /// The presets by name, smallest first.
  static const named = {'small': small, 'standard': standard, 'full': full};

  /// Its name in [named] (null: not a preset).
  String? get name {
    for (final e in named.entries) {
      if (e.value == this) return e.key;
    }
    return null;
  }

  Map<String, Object?> toJson() => {
    'moodBlink': moodBlink,
    'moodTalk': moodTalk,
    'strengths': strengths,
    'strengthsMove': strengthsMove,
  };

  /// Read from [toJson] or a preset's name; anything else: [standard].
  factory FaceSets.fromJson(Object? json) {
    if (json is String) return named[json] ?? standard;
    if (json is! Map) return standard;
    return FaceSets(
      moodBlink: json['moodBlink'] != false,
      moodTalk: json['moodTalk'] != false,
      strengths: [
        for (final s in (json['strengths'] as List?) ?? const [50])
          if (s is num && s > 0 && s < 100) s.round(),
      ],
      strengthsMove: json['strengthsMove'] == true,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is FaceSets &&
      other.moodBlink == moodBlink &&
      other.moodTalk == moodTalk &&
      other.strengthsMove == strengthsMove &&
      other.strengths.join(',') == strengths.join(',');

  @override
  int get hashCode =>
      Object.hash(moodBlink, moodTalk, strengthsMove, strengths.join(','));
}

/// The mood pictures of an export for some [FaceSets] ([moodFaceSet]):
/// what to paint, and which picture is which.
class MoodFaceSet {
  MoodFaceSet._();

  /// Every mood picture by name, in file order: each mood in full, each
  /// mood's talking picture, then the sets asked for. Faces that come
  /// out the same in a mood (a mood whose eyes a blink leaves alone) are
  /// one picture: the maps below name the first.
  final pictures = <(String, FaceState)>[];

  /// Each mood (`mood_<name>`) at each strength it is in, by percent
  /// (`'100'`: the mood in full).
  final strengths = <String, Map<String, String>>{};

  /// Each mood picture that talks: which picture is each lip-sync mouth
  /// (`face_mouthA`... as `faces.lipSync` names them) in that mood.
  final lipSync = <String, Map<String, String>>{};

  /// Each mood picture that blinks: its blink, frame by frame, one
  /// picture per entry of [blinkLevels] (shown evenly over [blinkTime]).
  final blink = <String, List<String>>{};
}

/// The mood pictures [sets] asks for (see [MoodFaceSet]).
MoodFaceSet moodFaceSet([FaceSets sets = FaceSets.standard]) {
  final out = MoodFaceSet._();
  for (final m in Mood.values) {
    out.pictures.add(('mood_${m.name}', FaceState.mood(m, 1)));
    out.strengths['mood_${m.name}'] = {'100': 'mood_${m.name}'};
  }
  for (final m in Mood.values) {
    out.pictures.add(('mood_${m.name}_talk', moodTalkFace(m)));
  }

  // One picture (its blink frames and mouths) at a time.
  void moving(String still, FaceState face, Map<String, String> known) {
    String pick(String name, FaceState f) {
      final had = known[f.key];
      if (had != null) return had;
      out.pictures.add((name, f));
      return known[f.key] = name;
    }

    if (sets.moodTalk) {
      out.lipSync[still] = {
        for (final (f, _) in facetLipSync)
          'face_${f.name}': pick(
            f == FacetFace.talk ? '${still}_talk' : '${still}_${f.name}',
            face.withMouthOf(faceStateOf(f)),
          ),
      };
    }
    if (sets.moodBlink) {
      out.blink[still] = [
        for (final l in blinkLevels)
          pick(
            l == 0 ? '${still}_blink' : '${still}_lids${(l * 100).round()}',
            face.blinking(l),
          ),
      ];
    }
  }

  for (final m in Mood.values) {
    final still = 'mood_${m.name}', face = FaceState.mood(m, 1);
    moving(still, face, {
      face.key: still,
      moodTalkFace(m).key: '${still}_talk',
    });
  }
  for (final pct in sets.strengths) {
    for (final m in Mood.values) {
      final still = 'mood_${m.name}@$pct';
      final face = FaceState.mood(m, pct / 100);
      out.pictures.add((still, face));
      out.strengths['mood_${m.name}']!['$pct'] = still;
      if (sets.strengthsMove) moving(still, face, {face.key: still});
    }
  }
  return out;
}

/// The file's `faces.timing`: when the pictures change, for the
/// character called [name].
Map<String, Object?> faceTimingJson(String name) => {
  'blinkEvery': faceBlinkEvery,
  'blinkPhase': double.parse(faceBlinkPhase(name).toStringAsFixed(4)),
  'blinkLength': faceBlinkLength,
  'moodBlinkLength': blinkTime,
  'blinkLevels': blinkLevels,
  'talkRate': faceTalkRate,
  'talkCycle': ['face_talk', 'default'],
  'moodTalkCycle': [for (final f in moodTalkCycle) 'face_${f.name}'],
  'how':
      'A blink starts whenever (seconds + blinkPhase) % blinkEvery is 0. '
      'With no mood, face_blink shows for blinkLength. In a mood, its '
      'moodBlink frames (one per blinkLevels entry: how open the eyes are) '
      'show evenly over moodBlinkLength. Talking changes the mouth '
      'talkRate times a second: with no mood through talkCycle (default: '
      'the face shown without talking), in a mood through moodTalkCycle, '
      "each lip-sync face swapped for the mood's own (moodLipSync). A "
      'blink frame wins over a talking one.',
};
