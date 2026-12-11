import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';

import '../tool/portraits_lib.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a portrait renders: right size, a face in a clear frame', () async {
    final (d, name) = findCharacter('Juno');
    expect(name, 'Juno');
    final rig = await PortraitRig.build(d, FacetLook.clean);
    await rig.setMood(Mood.values.first);
    final img = await rig.shot(bust: false, w: 64, h: 64);
    expect((img.width, img.height), (64, 64));
    final px = (await img.toByteData())!;
    int alpha(int x, int y) => px.getUint8((y * 64 + x) * 4 + 3);
    expect(alpha(32, 32), greaterThan(0), reason: 'the face is drawn');
    expect(alpha(0, 0), 0, reason: 'the corner stays transparent');
    img.dispose();
    rig.dispose();
  });
}
