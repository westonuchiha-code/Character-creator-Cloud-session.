// Fit markers of what a low-poly figure wears (EXPORTS.md, Fit markers:
// `fitMarkers.clothes`): two pieces that run through each other as it
// moves. Nothing is refused: it wears both all the same.
import 'low_parts.dart';
import 'ps2_shape.dart';

/// The profile's name under `extras.fitMarkers`.
const clothesFitProfile = 'clothes';

/// The file's `fitMarkers.clothes` for what is worn ([wear]); null when
/// it all goes together.
Map<String, Object?>? clothesFitExtras(LowWear? wear) {
  final coat = wear?.top, skirt = wear?.skirt;
  if (coat == null || skirt == null) return null;
  if ((coat.cut as LowTopCut).shape?.tails == null) return null;
  // (A short one is in under the coat, out of sight.)
  if (!(skirt.cut as LowBottomCut).skirt!.long) return null;
  return {
    'profile': clothesFitProfile,
    'version': 'fit-profile/1',
    'blocks': false,
    'marker': 'red',
    'conflicts': [
      {
        'code': 'longSkirtThroughCoat',
        'level': 'red',
        'part': skirt.id,
        'into': coat.id,
        'says':
            '${skirt.label} comes through ${coat.label} when it walks, runs '
            'or sits (standing it is fine): wear trousers or a short skirt '
            'with the coat.',
      },
    ],
  };
}
