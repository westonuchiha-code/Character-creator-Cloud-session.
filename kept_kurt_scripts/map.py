import sys
t=open('test/hair_over_clothes_test.dart').read()
a="  return columns * _step;"
t=t.replace(a,"""  final im = StringBuffer();
  for (var y = 0; y < _tall; y += 1) { final row = StringBuffer(); var hit = false; for (var x = 0; x < _wide; x++) { final o = y*_wide+x; if (what[o]==2&&hair[o]==1) hit = true; row.write(what[o] == 1 ? '#' : what[o] == 3 ? 'H' : what[o] == 2 ? (hair[o] == 1 ? 'o' : '.') : ' '); } if (hit) im.write('\\nzz $row ${((top - y*_step - f.chinY)/f.headH).toStringAsFixed(2)}'); }
  if (columns > 7) print(im);
"""+a)
i=t.index("  for (final sex in RealisticSex.values) {\n    test('${sex.label}: and on"); 
t=t[:i]+"""  test('map', () {
    for (final (sex, hair, w, tw) in const [(RealisticSex.female, 'low_hair_curly_fringe', 1.0, 0.0), (RealisticSex.male, 'low_hair_long_fade', 1.15, 1.0),(RealisticSex.female, 'low_hair_long_fade', 1.15, 1.0)]) {
      for (final hat in const [null, 'low_hat_melon']) {
      final b = RealisticBody.build(RealisticDesign(sex: sex, outfit: ROutfit.of(sex), proportions: Proportions(build: w), tweaks: BodyTweaks(torsoWidth: tw, belly: tw, torsoLength: -tw), clothes: {'hair': hair, 'top': 'low_hoodie_raglan', 'head': ?hat}));
      print('zz $sex $hair $hat ${_band(b, _placed(b), 180)}');
    }}
  });
}
"""
open('test/zz_h_test.dart','w').write(t)
