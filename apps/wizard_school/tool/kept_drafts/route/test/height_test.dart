import 'package:character_creator/src/moves/moves.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';
void main() {
  test('h', () {
    for (final d in facetBaseDesigns) { print('${d.name} ${d.toSpec().height}'); }
    for (final m in ['walk','run','jump','jumpBig','jumpBigForward','fall','land','ledgeGrab','ledgeClimbUp','vapeCast','vapeSummonGround','doubleJump','longJump','wallSlide','skid','teeter']) {
      final c = moveById(m); print('$m ${c?.duration}'); }
  });
}
