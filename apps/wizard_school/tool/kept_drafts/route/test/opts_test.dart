import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';
void main() => test('opts', () {
  bool want(String l) => RegExp(r"wizard|chambray button|short-sleeved button|crop.*sweater|chunky patterned|wool coat|pleated mini|plaid mini|flowy|crew|tights|low heels|high-tops|platform trainers|skinny tie|swirl glasses|hex tort|round wood|mini suede|patent mini|round studded|long hime|side braid|choppy bob|flipped bob|pageboy|messy wavy|star chain|striped legg", caseSensitive: false).hasMatch(l);
  for (final s in PartSlot.values) for (final p in FacetParts.inSlot(s)) if (want(p.label)) {
    print('OPT ${s.name} ${p.id} "${p.label}" ch=${p.channels.map((c) => c).join(',')} cw=${p.colorways.map((c) => c.name).join(',')}');
  }
});
