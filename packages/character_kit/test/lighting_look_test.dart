// The lighting look a character is shown in (EXPORTS.md, Lighting): kept
// by its design through every change, saved in its JSON, and named in
// its .glb's extras, read back from the file.
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a design without a look saves as before', () {
    const d = CharacterDesign();
    expect(d.lighting, isNull);
    expect(d.toJson().containsKey('lighting'), isFalse);
    expect(CharacterDesign.fromJson(d.toJson()).lighting, isNull);
  });

  test('the look stays with the design through its changes', () {
    final d = const CharacterDesign().withLighting('goldenHour');
    expect(d.lighting, 'goldenHour');
    expect(d.toJson()['lighting'], 'goldenHour');
    expect(CharacterDesign.fromJson(d.toJson()).lighting, 'goldenHour');
    expect(d.copyWith(hair: 'bob').lighting, 'goldenHour');
    expect(d.withoutOuter.lighting, 'goldenHour');
    expect(d.withWeapon(WeaponCarry.rightHand, null).lighting, 'goldenHour');
    expect(d.withLeftHand(null).lighting, 'goldenHour');
    expect(wardrobeOutfits.first.on(d).lighting, 'goldenHour');
    expect(d.withLighting(null).lighting, isNull);
    expect(d.withLighting('moonlight').lighting, 'moonlight');
  });

  test('the .glb names the look, read back from the file', () {
    final d = junoDesign.withLighting('neonNight');
    final model = FacetModel.build(d.toSpec(), FacetLook.ps1);
    final glb = exportFacetGlb(model, design: d.toJson());
    final extras = glbJson(glb)!['extras'] as Map;
    expect(extras['lighting'], 'neonNight');
    expect(CharacterDesign.fromJson(glbDesign(glb)).lighting, 'neonNight');
    // (None chosen: no key.)
    final plain = exportFacetGlb(model, design: junoDesign.toJson());
    expect((glbJson(plain)!['extras'] as Map).containsKey('lighting'), isFalse);
  });
}
