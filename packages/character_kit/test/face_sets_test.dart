// Faces over time, as a game gets them: a character's .glb carries each
// mood blinking (through the in-between lid levels, its brows, tears and
// blush kept) and talking with the lip-sync mouths, moods at part
// strength, and `faces.timing`. A reader that knows only the file picks
// the picture for a moment; it must be the picture the Creator's stage
// paints then (FacetCharacter.faceAt with no mood, moodFaceAt in one), on
// every base (faces differ per head).
import 'dart:convert';
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

/// The .glb's JSON and binary chunk.
(Map<String, Object?>, Uint8List) _chunks(Uint8List glb) {
  final bd = ByteData.sublistView(glb);
  final jsonLen = bd.getUint32(12, Endian.little);
  final json = jsonDecode(
    utf8.decode(glb.sublist(20, 20 + jsonLen)),
  ) as Map<String, Object?>;
  final o = 20 + jsonLen;
  final binLen = bd.getUint32(o, Endian.little);
  return (json, glb.sublist(o + 8, o + 8 + binLen));
}

/// A game: reads the face pictures and timing of one .glb, and nothing
/// else.
class _Game {
  _Game(Uint8List glb) {
    final (j, b) = _chunks(glb);
    json = j;
    bin = b;
    faces = (json['extras'] as Map)['faces'] as Map;
    timing = faces['timing'] as Map;
  }

  late final Map<String, Object?> json;
  late final Uint8List bin;
  late final Map faces, timing;
  final _pixels = <String, Uint32List>{};

  double _t(String k) => (timing[k] as num).toDouble();

  /// The picture of [mood] at [percent] (100: in full), from the file.
  String still(Mood mood, int percent) =>
      ((faces['moodStrengths'] as Map)['mood_${mood.name}'] as Map)['$percent']
          as String;

  /// The picture to show [time] seconds in: [mood] the still picture of a
  /// mood (null: none), [talking] or not. As `faces.timing.how` says.
  String at(double time, {String? mood, bool talking = false}) {
    final into = (time + _t('blinkPhase')) % _t('blinkEvery');
    final rate = _t('talkRate');
    if (mood != null) {
      final frames = (faces['moodBlink'] as Map?)?[mood] as List?;
      final len = _t('moodBlinkLength');
      if (frames != null && into < len) {
        return frames[(into / len * frames.length).floor()] as String;
      }
      if (!talking) return mood;
      final lip = (faces['moodLipSync'] as Map?)?[mood] as Map?;
      if (lip == null) return mood;
      final cycle = timing['moodTalkCycle'] as List;
      return lip[cycle[(time * rate).floor() % cycle.length]] as String;
    }
    if (into < _t('blinkLength')) return faces['blink'] as String;
    if (!talking) return faces['default'] as String;
    final cycle = timing['talkCycle'] as List;
    final f = cycle[(time * rate).floor() % cycle.length] as String;
    return f == 'default' ? faces['default'] as String : f;
  }

  /// The pixels (ARGB) of the picture called [name], decoded from the file.
  Uint32List pixels(String name) => _pixels.putIfAbsent(name, () {
    final t = (json['textures'] as List)[(faces['textures'] as Map)[name]];
    final im = (json['images'] as List)[(t as Map)['source'] as int] as Map;
    final v = (json['bufferViews'] as List)[im['bufferView'] as int] as Map;
    final off = (v['byteOffset'] as int?) ?? 0;
    final png = img.decodePng(
      bin.sublist(off, off + (v['byteLength'] as int)),
    )!;
    final out = Uint32List(png.width * png.height);
    for (final p in png) {
      final a = png.numChannels == 4 ? p.a.toInt() : 255;
      out[p.y * png.width + p.x] =
          a << 24 | p.r.toInt() << 16 | p.g.toInt() << 8 | p.b.toInt();
    }
    return out;
  });
}

/// Whether two face pictures are the same (fully clear texels alike).
bool _same(Uint32List a, Uint32List b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] == b[i]) continue;
    if ((a[i] >>> 24) == 0 && (b[i] >>> 24) == 0) continue;
    return false;
  }
  return true;
}

/// Every body at small, its own and big size, and one with every slider
/// at either end (the bases the Creator's fit checks use).
List<(String, CharacterDesign)> _bases() => [
  for (final d in facetBaseDesigns)
    for (final (size, p) in const [
      ('small', Proportions(height: 0.88, build: 0.88)),
      ('', Proportions()),
      ('big', Proportions(height: 1.1, build: 1.15)),
    ])
      (size.isEmpty ? d.body : '${d.body}, $size', d.copyWith(proportions: p)),
  (
    'extreme, tall',
    keiDesign.copyWith(
      proportions: const Proportions(
        height: Proportions.max,
        head: Proportions.min,
        legs: Proportions.max,
        shoulders: Proportions.max,
        build: Proportions.min,
      ),
    ),
  ),
  (
    'extreme, short',
    boDesign.copyWith(
      proportions: const Proportions(
        height: Proportions.min,
        head: Proportions.max,
        legs: Proportions.min,
        shoulders: Proportions.min,
        build: Proportions.max,
      ),
    ),
  ),
];

/// Moments that cover a blink frame by frame and a talk cycle mouth by
/// mouth, for a character whose blink is [phase] into its cycle: a list
/// of (time, blinking?).
List<(double, bool)> _moments(double phase) {
  // (The second blink: its start is where (t + phase) % every is 0.)
  final start = 2 * faceBlinkEvery - phase;
  return [
    for (var k = 0; k < blinkLevels.length; k++)
      (start + (k + 0.5) * blinkTime / blinkLevels.length, true),
    // (Talking, a second after the blink: every mouth of the cycle.)
    for (var k = 0; k < moodTalkCycle.length; k++)
      (start + 1 + (k + 0.5) / faceTalkRate, false),
  ];
}

/// Checks [design]'s file against the stage, for [sets] and [moods] at
/// [strengths] (percent).
Future<void> _check(
  String why,
  CharacterDesign design, {
  FaceSets sets = FaceSets.standard,
  Iterable<Mood> moods = Mood.values,
  List<int> strengths = const [100],
  bool moving = true,
}) async {
  final model = FacetModel.build(design.toSpec());
  final game = _Game(exportFacetGlb(model, faceSets: sets));
  final phase = faceBlinkPhase(model.spec.name);
  expect(game.timing['blinkPhase'], closeTo(phase, 1e-4), reason: why);
  final painted = <String, Uint32List>{};
  Uint32List paint(FaceState f) =>
      painted.putIfAbsent(f.key, () => model.paintState(f));

  // No mood: the stage's faceAt, blinking and talking.
  final c = await instantiateFacet(model);
  addTearDown(c.dispose);
  for (final talking in [false, true]) {
    for (var t = 0.0; t < 2 * faceBlinkEvery; t += 1 / 60) {
      final want = c.faceAt(t, talking: talking);
      final got = game.at(t, talking: talking);
      expect(got, 'face_${want.name}', reason: '$why $t talking $talking');
    }
  }
  for (final f in [FacetFace.blink, FacetFace.talk]) {
    expect(
      _same(game.pixels('face_${f.name}'), model.faces[f]!),
      isTrue,
      reason: '$why ${f.name}',
    );
  }

  // In a mood: the Mood page's blink and talk, frame by frame.
  for (final m in moods) {
    for (final pct in strengths) {
      final still = game.still(m, pct);
      final s = pct / 100;
      expect(
        _same(game.pixels(still), paint(FaceState.mood(m, s))),
        isTrue,
        reason: '$why $still',
      );
      if (!moving) continue;
      for (final (t, blinking) in _moments(phase)) {
        final want = moodFaceAt(
          m,
          s,
          t,
          talking: !blinking,
          blinking: true,
          phase: phase,
        );
        final name = game.at(t, mood: still, talking: !blinking);
        expect(
          _same(game.pixels(name), paint(want)),
          isTrue,
          reason: '$why ${m.name} $pct% at $t: $name',
        );
      }
    }
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final (why, d) in _bases()) {
    test(
      '$why: every mood blinks and talks from the file as on the stage',
      () async {
        await _check(why, d);
        // (And at half strength, still.)
        await _check(why, d, strengths: const [50], moving: false);
      },
      timeout: Timeout.none,
    );
  }

  test('full: part strengths blink and talk too', () async {
    await _check(
      'full',
      junoDesign,
      sets: FaceSets.full,
      moods: const [Mood.joy, Mood.anger, Mood.sadness, Mood.crying],
      strengths: const [25, 50, 75, 100],
    );
  }, timeout: Timeout.none);

  test('a mood blink keeps the mood: brows, tears and blush stay', () {
    final model = FacetModel.build(junoDesign.toSpec());
    final game = _Game(exportFacetGlb(model));
    final frames = ((game.faces['moodBlink'] as Map)['mood_sadness'] as List)
        .cast<String>();
    expect(frames, hasLength(blinkLevels.length));
    expect(frames.toSet(), hasLength(5)); // (shut twice)
    final shut = game.pixels('mood_sadness_blink');
    // Not the neutral blink, and not the open mood.
    expect(_same(shut, game.pixels('face_blink')), isFalse);
    expect(_same(shut, game.pixels('mood_sadness')), isFalse);
    // The top of the head (brows) is the mood's own, not the neutral's.
    final mood = game.pixels('mood_sadness'), plain = game.pixels('face_blink');
    var browsLikeMood = 0, browsLikePlain = 0;
    for (var i = 0; i < 64 * 24; i++) {
      if (shut[i] == mood[i]) browsLikeMood++;
      if (shut[i] == plain[i]) browsLikePlain++;
    }
    expect(browsLikeMood, greaterThan(browsLikePlain));
    // Eyes a blink leaves alone (drawn-on, happy arches): the mood itself.
    final happy = ((game.faces['moodBlink'] as Map)['mood_contentment'] as List)
        .toSet();
    expect(happy, {'mood_contentment'});
  });

  test('the emotion moves\' face names are in every set', () {
    final model = FacetModel.build(keiDesign.toSpec());
    for (final sets in FaceSets.named.values) {
      final info = exportFacetGlbInfo(model, faceSets: sets);
      final faces = (info.json['extras'] as Map)['faces'] as Map;
      final textures = faces['textures'] as Map;
      for (final m in Mood.values) {
        expect(textures, contains('mood_${m.name}'));
        expect(textures, contains('mood_${m.name}_talk'));
      }
      expect(FaceSets.fromJson(faces['sets']), sets);
      expect((faces['sets'] as Map)['preset'], sets.name);
      // Every name the maps give is a picture in the file.
      for (final map in [faces['moodLipSync'], faces['moodBlink']]) {
        for (final v in ((map as Map?) ?? const {}).values) {
          for (final n in v is Map ? v.values : v as List) {
            expect(textures, contains(n));
          }
        }
      }
    }
  });

  test('FaceSets read back, and small is the moods alone', () {
    for (final s in FaceSets.named.values) {
      expect(FaceSets.fromJson(s.toJson()), s);
      expect(FaceSets.fromJson(s.name), s);
    }
    expect(FaceSets.fromJson(null), FaceSets.standard);
    final small = moodFaceSet(FaceSets.small);
    expect(small.pictures, hasLength(2 * Mood.values.length));
    expect(small.blink, isEmpty);
    expect(small.lipSync, isEmpty);
  });
}
