// A monster's rare colours as files beside its .glb (EXPORTS.md, Rare
// colours): a picture a look and one JSON a game reads; a look that
// changes the shape is refused; the ordinary .glb stays as it is.
import 'dart:convert';
import 'dart:typed_data';

import 'package:character_kit/facet.dart' show FacetLook, argbToPng, glbJson;
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';

/// A PNG's size, from its header.
(int, int) _pngSize(Uint8List png) {
  expect(png.sublist(0, 8), [137, 80, 78, 71, 13, 10, 26, 10]);
  final bd = ByteData.sublistView(png);
  return (bd.getUint32(16), bd.getUint32(20));
}

void main() {
  const look = FacetLook.clean;
  final d = monsterPreset('Fire Cat')!;
  final m = buildMonsterModel(d, look);
  const ash = RareLook(
    'testAsh',
    'Test ash',
    colors: {'coat': 0xFFF6F2EA, 'pattern': 0xFF30205A},
    about: 'A test look.',
  );

  test('a rare look comes out as a picture and a JSON', () {
    final glb = exportMonsterGlb(m);
    final rare = buildMonsterModel(ash.applyTo(d), look);
    final files = monsterRareFiles('fireCat', m, [(ash, rare)], glb: glb);
    final page = files['fireCat.rare_testAsh.png']!;
    expect(_pngSize(page), (m.pageSize, m.pageSize));
    expect(page, argbToPng(rare.page, rare.pageSize, rare.pageSize));
    final json = jsonDecode(utf8.decode(files['fireCat.rare.json']!)) as Map;
    expect(json['kind'], 'monsterRare');
    expect(json['version'], 1);
    expect(json['monster'], 'Fire Cat');
    expect(json['glb'], 'fireCat.glb');
    expect(json['use'], isNotEmpty);
    final l = (json['looks'] as List).single as Map;
    expect(l['id'], 'testAsh');
    expect(l['label'], 'Test ash');
    expect(l['about'], 'A test look.');
    expect(l['colors'], {'coat': 0xFFF6F2EA, 'pattern': 0xFF30205A});
    final textures = (l['textures'] as Map).cast<String, String>();
    expect(textures['monster'], 'fireCat.rare_testAsh.png');
    // Every picture named is a file, for a texture the .glb has or one
    // the look says it adds; every file is named.
    final names = {
      for (final t in glbJson(glb)!['textures']! as List)
        (t as Map)['name'] as String?,
    };
    for (final MapEntry(:key, :value) in textures.entries) {
      expect(files, contains(value));
      expect(
        names.contains(key) || ((l['adds'] as List?) ?? []).contains(key),
        isTrue,
        reason: key,
      );
    }
    expect(files.length, textures.length + 1);
    expect(
      MonsterDesign.fromJson((l['design'] as Map).cast<String, Object?>())!
          .colors['coat'],
      0xFFF6F2EA,
    );
    // Under another name: the files and what the JSON says of them.
    final as = monsterRareFilesAs(files, 'fireCat', 'id 7');
    expect(as.keys, {'id 7.rare.json', 'id 7.rare_testAsh.png'});
    final said = jsonDecode(utf8.decode(as['id 7.rare.json']!)) as Map;
    expect(said['glb'], 'id 7.glb');
    expect(
      (((said['looks'] as List).single as Map)['textures'] as Map)['monster'],
      'id 7.rare_testAsh.png',
    );
    expect(((said['looks'] as List).single as Map)['label'], 'Test ash');
    // The ordinary file is not touched by any of it.
    expect(exportMonsterGlb(m), glb);
  });

  test('a look that changes the shape is refused', () {
    const bad = RareLook('big', 'Big', parts: {'head': 'bigCat'});
    final other = buildMonsterModel(bad.applyTo(d), look);
    expect(monsterRareFits(m, other), isFalse);
    expect(
      () => monsterRareFiles('fireCat', m, [(bad, other)]),
      throwsArgumentError,
    );
  });

  test('every ready-made look in the list exports', () {
    // (One monster a kind: the families have their own tests of all.)
    final seen = <String>{};
    for (final MapEntry(key: name, value: looks) in rareLooks.entries) {
      final p = monsterPreset(name);
      expect(p, isNotNull, reason: name);
      if (looks.isEmpty || !seen.add(p!.type)) continue;
      final own = buildMonsterModel(p, look);
      final files = monsterRareFilesOf(
        'x',
        own,
        (l) => buildMonsterModel(l.applyTo(p), look),
      )!;
      final json = jsonDecode(utf8.decode(files['x.rare.json']!)) as Map;
      final list = (json['looks'] as List).cast<Map>();
      expect([for (final l in list) l['id']], [for (final l in looks) l.id]);
      for (final l in list) {
        expect(
          (l['textures'] as Map)['monster'],
          isNotNull,
          reason: '$name ${l['id']}: its page differs',
        );
      }
    }
  });
}
