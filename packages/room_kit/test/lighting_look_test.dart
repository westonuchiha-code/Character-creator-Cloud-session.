// The lighting look a room or an outdoor area is shown in (EXPORTS.md,
// Lighting): kept by its design, saved in its JSON, and named in its
// .glb's extras, read back from the file.
import 'package:character_kit/facet.dart' show glbDesign;
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final (what, base) in [
    ('room', const RoomDesign(name: 'Room')),
    ('area', const RoomDesign(name: 'Area', outdoor: true)),
  ]) {
    test('$what: a design without a look saves as before', () {
      expect(base.lighting, isNull);
      expect(base.toJson().containsKey('lighting'), isFalse);
      expect(RoomDesign.fromJson(base.toJson())!.lighting, isNull);
    });

    test('$what: the look stays with the design', () {
      final d = base.copyWith(lighting: () => 'torchlight');
      expect(d.toJson()['lighting'], 'torchlight');
      expect(RoomDesign.fromJson(d.toJson())!.lighting, 'torchlight');
      expect(d.copyWith(name: 'Other').lighting, 'torchlight');
      expect(d.copyWith(lighting: () => null).lighting, isNull);
      // (A change like any other: not the same design.)
      expect(d == base, isFalse);
      expect(d.copyWith(lighting: () => null), base);
    });

    test('$what: the .glb names the look, read back', () {
      final d = base.copyWith(lighting: () => 'moonlight');
      final glb = exportRoomGlb(d);
      expect((glbJson(glb)!['extras'] as Map)['lighting'], 'moonlight');
      expect(RoomDesign.fromJson(glbDesign(glb))!.lighting, 'moonlight');
      final plain = exportRoomGlb(base);
      expect(
        (glbJson(plain)!['extras'] as Map).containsKey('lighting'),
        isFalse,
      );
    });
  }
}
