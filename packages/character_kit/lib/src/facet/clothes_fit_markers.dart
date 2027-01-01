// Fit markers of the clothes (EXPORTS.md, Fit markers:
// `fitMarkers.clothes`): which moves a garment does not suit. Nothing is
// refused: the character wears it all the same, and the page and the files
// say so.
//
// What each garment does in each move is measured once
// (tool/garment_fit_test.dart of the Character Creator) and kept in
// clothes_fit_table.dart.
import 'clothes_fit_table.dart';
import 'parts.dart';

/// The profile's name under `extras.fitMarkers`.
const clothesFitProfile = 'clothes';

/// A garment this far into something (millimetres) more than the body goes
/// without it is yellow, by more than [clothesFitRedMm] red. (A skirt a leg
/// comes through has the cloth markers' own cut-offs.)
const clothesFitYellowMm = 25, clothesFitRedMm = 60;

/// The label of a garment that hangs long over the legs.
enum LongGarment {
  skirt('longSkirt', 'Long skirt'),
  coat('longCoat', 'Long coat');

  const LongGarment(this.code, this.label);

  /// What the files call it.
  final String code;
  final String label;
}

/// The long skirts and long coats there are, by part id. A skirt whose hem
/// comes near the knee or below it, and a coat, cape or robe that hangs
/// down the thighs, has to be in here (test/long_garment_test.dart).
const longGarments = <String, LongGarment>{
  'low_skirt_full': LongGarment.skirt,
  'low_dress_denim': LongGarment.skirt,
  'low_skirt_kilt': LongGarment.skirt,
  'low_skirt_ruffle_dip': LongGarment.skirt,
  'skirt_long_flowy': LongGarment.skirt,
};

/// The hats whose brim or goggles stand where pushed-up glasses go, so the
/// glasses float out before them.
const glassesUpNotWith = {
  'low_hat_tricorn',
  'low_hat_sun_huge',
  'low_hat_top_goggles',
};

/// What else of [worn] the garment [part] does not go with.
List<FacetPart> clothesNotWith(FacetPart part, Iterable<FacetPart> worn) => [
  if (part.slot == PartSlot.face && part.id.endsWith('_up'))
    for (final p in worn)
      if (glassesUpNotWith.contains(p.id)) p,
];

/// [clothesNotWith] in words; null when it goes with all of it.
String? clothesNotWithNote(FacetPart part, Iterable<FacetPart> worn) {
  final not = clothesNotWith(part, worn);
  return not.isEmpty
      ? null
      : 'Does not go with: ${[for (final p in not) p.label].join(', ')}. '
            'It floats before it.';
}

/// One thing a garment does wrong in a move.
class ClothesFitHit {
  const ClothesFitHit(this.move, this.code, this.mm, this.red);
  final String move, code;
  final int mm;
  final bool red;

  String get level => red ? 'red' : 'yellow';

  /// In words, of the garment called [label].
  String says(String label) =>
      '$label: ${_says[code]!.replaceFirst('#', '$mm mm')}';
}

const _says = {
  'armInTrunk': 'an arm goes # into the body',
  'armInHead': 'a fore arm or its sleeve goes # into the head',
  'armInLeg': 'an arm and a leg go # into each other',
  'legInLeg': 'the legs go # into each other',
  'handInHand': 'a hand or sleeve goes # into the other arm',
  'underFloor': 'it goes # under the floor',
  'hairInBody': 'it goes # into the body or an arm',
  'bagInBody': 'the bag and the body or an arm go # into each other',
  'sleeveInHead': 'a full sleeve goes # into the head',
  'armInWorn': 'an arm goes # into it',
  'hemInLeg': 'the hem and a thigh go # into each other',
  'bagInLeg': 'the bag and a leg go # into each other',
  'wornUnderFloor': 'it goes # under the floor',
  'legThroughCloth': 'a leg shows # through the cloth',
  'clothOffFloor': 'the cloth rests # off the floor',
};

/// The codes a garment can have.
Iterable<String> get clothesFitCodes => _says.keys;

/// Whether [id] has been checked against the moves on [body] (`female`,
/// `male`; an anime character: `anime`).
bool clothesFitChecked(String id, String body) =>
    clothesFitTable[id]?.containsKey(body) ?? false;

/// What [id] does wrong on [body], by move, the worst first in each.
Map<String, List<ClothesFitHit>> clothesFitOf(String id, String body) {
  final row = clothesFitTable[id]?[body];
  if (row == null) return const {};
  final out = <String, List<ClothesFitHit>>{};
  for (final e in row.entries) {
    // ('red armInWorn', 'yellow armInWorn': 'move 42, move 31'.)
    final [level, code] = e.key.split(' ');
    for (final m in e.value.split(', ')) {
      final [move, mm] = m.split(' ');
      (out[move] ??= []).add(
        ClothesFitHit(move, code, int.parse(mm), level == 'red'),
      );
    }
  }
  for (final l in out.values) {
    l.sort((a, b) => a.red == b.red ? b.mm - a.mm : (a.red ? -1 : 1));
  }
  return out;
}

/// The moves [id] is not compatible with on [body]: the red ones.
List<String> clothesNotFor(String id, String body) => [
  for (final e in clothesFitOf(id, body).entries)
    if (e.value.first.red) e.key,
];

/// What a creator writes under [part] worn on [body]: its label, and the
/// moves it is not compatible with ([moveLabel]: a move's name in words);
/// null when there is nothing to say.
String? clothesFitNote(
  FacetPart part,
  String body, {
  String Function(String move)? moveLabel,
}) {
  final long = longGarments[part.id];
  final hits = clothesFitOf(part.id, body);
  final not = clothesNotFor(part.id, body);
  if (long == null && hits.isEmpty) return null;
  final names = {for (final m in not) moveLabel?.call(m) ?? m};
  final slight = hits.length - not.length;
  return [
    if (long != null)
      '${long.label.toUpperCase()}: only for a character that never does '
          'the moves it is not compatible with.',
    if (not.isNotEmpty)
      'Not compatible with ${not.length} '
          'move${not.length == 1 ? '' : 's'}: ${names.join(', ')}.',
    if (slight > 0)
      'Clips a little in $slight ${not.isEmpty ? '' : 'more '}'
          'move${slight == 1 ? '' : 's'}.',
  ].join(' ');
}

/// A character's `fitMarkers.clothes` for what it wears ([worn]) on [body],
/// with the clips [clips] in its file; null when all of it suits every move.
Map<String, Object?>? clothesFitExtras(
  Iterable<FacetPart> worn,
  String body,
  Iterable<String> clips,
) {
  final garments = <String, Object?>{};
  var red = false;
  for (final p in worn) {
    final long = longGarments[p.id];
    final hits = clothesFitOf(p.id, body);
    final apart = clothesNotWith(p, worn);
    if (long == null && hits.isEmpty && apart.isEmpty) continue;
    final not = clothesNotFor(p.id, body);
    red |= not.isNotEmpty;
    garments[p.slot.name] = {
      'id': p.id,
      'name': p.label,
      'label': ?long?.code,
      'marker': not.isNotEmpty ? 'red' : 'yellow',
      // (Of every move there is, in this file or not.)
      'notCompatibleWith': not,
      if (apart.isNotEmpty) 'notWith': [for (final a in apart) a.id],
      'clips': {
        for (final c in clips)
          if (hits[c] case final l?)
            c: {
              'marker': l.first.level,
              'conflicts': [
                for (final h in l)
                  {
                    'code': h.code,
                    'level': h.level,
                    'part': p.slot.name,
                    'mm': h.mm,
                    'says': h.says(p.label),
                  },
              ],
            },
      },
    };
  }
  if (garments.isEmpty) return null;
  return {
    'profile': clothesFitProfile,
    'version': 'fit-profile/1',
    'blocks': false,
    'marker': red ? 'red' : 'yellow',
    'cutoffs': {
      'yellowClipMm': clothesFitYellowMm,
      'redClipMm': clothesFitRedMm,
    },
    'measuredOn':
        'each garment by itself on the usual body, against the same body '
        'without it, in every move there is',
    'garments': garments,
  };
}
