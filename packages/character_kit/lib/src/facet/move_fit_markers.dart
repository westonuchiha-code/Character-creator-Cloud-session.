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
