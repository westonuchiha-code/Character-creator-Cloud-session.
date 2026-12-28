// The creators start in the Clean look, until another is chosen.
import 'package:app_shell/app_shell.dart';
import 'package:character_creator/src/look_setting.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the look starts Clean, and a chosen one is kept', () {
    expect(lookSetting.decode(null), 'clean');
    expect(FacetLook.named(lookSetting.defaultValue), FacetLook.clean);
    for (final l in FacetLook.values) {
      expect(lookSetting.decode(lookSetting.encode(l.name)), l.name);
      expect(lookSetting.choices[l.name], l.label);
    }
  });
}
