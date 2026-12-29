// Fit markers of the moves (EXPORTS.md, Fit markers: `fitMarkers.moves`):
// which of a character's clips run its body into itself or the floor
// more than the move does on the base bodies.
//
// Each clip's own marker is measured where the clips are baked (the
// Character Creator's move_fit.dart) and comes here in the clip's extras
// (`fit`); this gathers them into the file's block.

/// The profile's name under `extras.fitMarkers`.
const movesFitProfile = 'moves';

/// A clip deeper in than the move itself by more than this is yellow,
/// by more than [movesFitRedMm] red (millimetres).
const movesFitYellowMm = 25, movesFitRedMm = 60;

/// The file's `fitMarkers.moves` from each clip's own `fit` ([fits]: by
/// clip name; clips without one are left out); null without any.
Map<String, Object?>? movesFitFileExtras(
  Map<String, Map<String, Object?>> fits,
) {
  if (fits.isEmpty) return null;
  final counts = {'green': 0, 'yellow': 0, 'red': 0};
  for (final f in fits.values) {
    final m = f['marker'] as String;
    counts[m] = counts[m]! + 1;
  }
  return {
    'profile': movesFitProfile,
    'version': 'fit-profile/1',
    'blocks': false,
    'marker': counts['red']! > 0
        ? 'red'
        : counts['yellow']! > 0
        ? 'yellow'
        : 'green',
    'cutoffs': {'yellowClipMm': movesFitYellowMm, 'redClipMm': movesFitRedMm},
    'measuredOn':
        'the character\'s own skinned mesh at several moments of each '
        'clip, against what the same move does on the base bodies',
    'counts': counts,
    // (every yellow and red, with its reasons; the rest are green)
    'clips': {
      for (final e in fits.entries)
        if (e.value['marker'] != 'green')
          e.key: {
            'marker': e.value['marker'],
            'conflicts': e.value['conflicts'],
          },
    },
  };
}

/// The profile's name under `extras.fitMarkers` that says what a body is
/// meant for.
const bodyUseProfile = 'body';

/// The note on such a body, shown beside its size sliders and written in its
/// file.
const npcBodyNote =
    'Really only for certain types of NPCs (kids, goblins and the like): it '
    'doesn\'t work with everything. Some moves, clothes, spells and cars '
    'won\'t look right on it.';

/// The file's `fitMarkers.body` for the character [design] (its JSON): the
/// small body (children, goblins) and the sliders' far ends, short or tall,
/// are for background characters that do a few simple things, not for one
/// that is played; null for any other body.
Map<String, Object?>? bodyUseExtras(Map<String, Object?>? design) {
  if (design == null) return null;
  final p = design['proportions'];
  double slider(String k) => p is Map ? (p[k] as num?)?.toDouble() ?? 1 : 1;
  final height = slider('height'), legs = slider('legs');
  final String code;
  if (height <= 0.87 && legs <= 0.87) {
    code = 'veryShort';
  } else if (height >= 1.13 && legs >= 1.13) {
    code = 'veryTall';
  } else if (design['body'] == 'kid') {
    code = 'small';
  } else {
    return null;
  }
  return {
    'profile': bodyUseProfile,
    'version': 'fit-profile/1',
    'blocks': false,
    'marker': 'yellow',
    'use': 'npc',
    'conflicts': [
      {'code': code, 'level': 'yellow', 'says': npcBodyNote},
    ],
  };
}
