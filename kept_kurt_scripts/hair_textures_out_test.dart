// Put in packages/character_kit/tool/ and run from packages/character_kit:
//   flutter test --no-pub tool/hair_textures_out_test.dart --dart-define=OUT=<existing folder>
// Writes each haircut's grey 1024 picture and names.txt (id, label, its pieces).
import 'dart:io';
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

void main() => test('hair textures', () {
  const out = String.fromEnvironment('OUT');
  final names = <String>[];
  for (final p in lowParts) {
    if (p.slot != PartSlot.hair || !p.listed) continue;
    final d = RealisticDesign(
      sex: RealisticSex.female,
      outfit: ROutfit.of(RealisticSex.female),
      clothes: {'hair': p.id},
      colors: {for (final c in hairColors) c: 0xFFA0A0A0},
    );
    final m = RealisticBody.build(d).ps2!;
    final plain = m.hair.shape?.plain;
    if (plain?.block == null || LowHairPictures.kit.contains(p.id)) continue;
    final b = LowHeadPicture.of(m, RPage.hair, d.face).at(1024);
    File('$out/${p.id}.png').writeAsBytesSync(img.encodePng(img.Image.fromBytes(
      width: 1024, height: 1024, bytes: b.buffer, numChannels: 4)));
    final k = (p.paint as LowHairPaint).look!.sleek;
    names.add('${p.id}\t${p.label}\t${[for (final w in k?.pieces ?? const <LowWoven>[]) w.weave.name].join(', ')}');
  }
  File('$out/names.txt').writeAsStringSync(names.join('\n'));
  print('${names.length} pictures');
}, timeout: const Timeout(Duration(minutes: 20)));
