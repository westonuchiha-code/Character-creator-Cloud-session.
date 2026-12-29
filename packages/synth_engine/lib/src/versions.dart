// A sound several times over, each a little different: a game that plays the
// same step or hit again and again uses another one each time.
import 'dart:math' as math;

import 'links.dart';
import 'params.dart';
import 'patch.dart';

/// One of several versions: the sound, the seed to play it with, and how
/// hard its notes are struck beside the first one's.
typedef Version = ({Patch patch, int seed, double touch});

/// [many] versions of [p]. The first is the sound as it is; the others
/// differ in pitch, brightness, length and touch, by up to a semitone and a
/// half when [apart] is 1. They are spread out, so that no two are close.
List<Version> versionsOf(
  Patch p,
  int many, {
  double apart = 0.4,
  int seed = 1,
}) {
  if (many < 2) return [(patch: p, seed: seed, touch: 1)];
  final dice = math.Random(seed);
  // For each thing that differs: places evenly from -1 to 1, without the
  // middle one, where the first version is, dealt out among the others.
  List<double> deal() {
    final n = many - 1;
    final skip = many.isOdd ? n ~/ 2 : n ~/ 2 + dice.nextInt(2);
    return [
      for (var i = 0; i < many; i++)
        if (i != skip) 2 * i / n - 1,
    ]..shuffle(dice);
  }

  final pitch = deal(), bright = deal(), long = deal(), touch = deal();
  return [
    (patch: p, seed: seed, touch: 1),
    for (var i = 0; i < many - 1; i++)
      (
        patch: _each(p, (s) {
          double turned(String id, double turn) =>
              turn == 0 ? s[id] : Link.moved(paramById[id]!, s[id], turn);
          return {
            'voice.tune': (s['voice.tune'] + pitch[i] * apart * 1.5).clamp(
              -24.0,
              24.0,
            ),
            'filter.cutoff': turned('filter.cutoff', bright[i] * apart * 0.08),
            for (final id in const [
              'amp.decay',
              'amp.release',
              'fenv.decay',
              'menv.decay',
            ])
              id: turned(id, long[i] * apart * 0.06),
          };
        }),
        seed: seed + (i + 1) * 101,
        touch: 1 - (touch[i] + 1) / 2 * apart * 0.3,
      ),
  ];
}

/// [p] with a change to it, its second sound and its layers.
Patch _each(Patch p, Map<String, double> Function(Patch) change) {
  Patch both(Patch s) {
    final other = s.second;
    return s
        .copyWith(change: change(s))
        .withSecond(other?.copyWith(change: change(other)));
  }

  return both(p).withLayers([for (final l in p.layers) both(l)]);
}

/// Every [every]th key from [low] to [high].
List<int> keysAcross(int low, int high, int every) => [
  for (var k = low; k <= high; k += every) k,
];

/// `C#3` as part of a file's name: `Cs3`.
String noteFileName(int key) => noteName(key).replaceFirst('#', 's');
