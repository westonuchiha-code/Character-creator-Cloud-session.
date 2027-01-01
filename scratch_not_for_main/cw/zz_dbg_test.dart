import 'dart:convert'; import 'dart:typed_data';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'hands_shown.dart';
import '../test/equip_fit_common.dart' show equipBases;
void main() {
  test('d', () {
    final d = equipBases.firstWhere((e) => e.$1 == 'Small frame, small').$2;
    final glb = withHands(facetGlbJob((d.toJson(), FacetLook.ps1.index)), {'L': 'flat', 'R': 'flat'});
    final j = jsonDecode(utf8.decode(Uint8List.sublistView(glb, 20, 20 + ByteData.sublistView(glb).getUint32(12, Endian.little)))) as Map;
    for (final n in j['nodes']) if ('${n['name']}'.contains(RegExp('mesh_hand_._(open|flat|wave)'))) print('DBG $n');
  });
}
