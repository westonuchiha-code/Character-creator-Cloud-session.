import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:flutter_test/flutter_test.dart';
int h(Iterable<num> v) { var x = 17; for (final n in v) { x = (x * 31 + (n * 100000).round()) & 0x3fffffffffff; } return x; }
void main() { test('d', () {
  for (final sex in RealisticSex.values) for (final bottom in ['none', 'low_jeans_flared', 'low_skirt_tennis']) for (final bust in [-0.4, 0.4, 0.75]) for (final top in ['none', for (final p in FacetParts.lowIn(PartSlot.top)) p.id]) {
    final b = RealisticBody.build(RealisticDesign(sex: sex, outfit: ROutfit.of(sex), clothes: {'top': top, 'bottom': bottom}, tweaks: BodyTweaks(bust: bust)));
    print('H ${sex.name} $bottom $bust $top body ${h([for (final p in b.parts) ...[...p.pos, ...p.nor, ...p.uv, ...p.weights, ...p.idx]])} skirt ${b.skirt == null ? 0 : h([...b.skirt!.mesh.pos, ...b.skirt!.mesh.idx])}');
  } }, timeout: const Timeout(Duration(minutes: 9))); }
