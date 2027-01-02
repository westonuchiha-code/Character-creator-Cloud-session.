import 'dart:convert';
import 'dart:io';
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:character_kit/src/facet/realistic/ps2_paint.dart';
import 'package:flutter_test/flutter_test.dart';
int h(List<num> l) { var x = 17; for (final v in l) { x = (x * 1000003 + (v * 1e6).round()) & 0x3fffffffffff; } return x; }
void main() { test('d', () {
  final out = <String, Object?>{};
  final tops = [for (final p in FacetParts.lowIn(PartSlot.top)) p.id, 'none', 'low_tank_crop'];
  for (final sex in RealisticSex.values) for (final t in tops) for (final b in [-1.0, 0.0, .4, 1.0]) {
    if (sex == RealisticSex.female && t != 'none') continue;
    final d = RealisticDesign(sex: sex, outfit: ROutfit.cropTank, tweaks: BodyTweaks(bust: b), clothes: {'top': t, if (t=='none') 'bottom': 'none', if (sex==RealisticSex.female) ...{'bra':'low_bra_tshirt','underpants':'low_under_everyday'}});
    final body = RealisticBody.build(d);
    final part = body.parts.first;
    final pic = sex == RealisticSex.male && b == 0.0 ? h(Ps2Picture.of(body.ps2!, d.face, size: 256).rgba) : 0;
    out['${sex.name} $t $b'] = '${part.pos.length} ${h(part.pos)} ${h(part.uv)} $pic';
  }
  File(const String.fromEnvironment('OUT')).writeAsStringSync(const JsonEncoder.withIndent(' ').convert(out));
}, timeout: const Timeout(Duration(minutes: 9))); }
