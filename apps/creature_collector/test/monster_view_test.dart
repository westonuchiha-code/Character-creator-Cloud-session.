import 'dart:convert';
import 'dart:io';

import 'package:creature_collector/src/battle/monsters.dart';
import 'package:creature_collector/src/scene/monster_view.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/files.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  rareTests();

  test('one that falls stays down', () async {
    for (final kind in kinds.keys) {
      final file = File('assets/exports/$kind.glb');
      if (!file.existsSync()) return markTestSkipped('not exported');
      final m = await MonsterView.load(file.readAsBytesSync());
      expect(m.clips['ko']!.loops, isFalse);
      m.play('ko', fade: 0);
      m.advance(m.clips['ko']!.lasts);
      final down = m.where('head_top');
      for (var i = 0; i < 20; i++) {
        m.advance(0.23);
        expect(
          (m.where('head_top') - down).length,
          lessThan(1e-6),
          reason: kind,
        );
      }
    }
  });
}

/// The pictures [m] is painted with, by its materials' names.
Future<Map<String, List<int>>> _paint(MonsterView m) async {
  final all = <String, List<int>>{};
  Future<void> of(Surface? s) async {
    final t = s?.texture;
    if (s == null || t == null || all.containsKey(s.name)) return;
    all[s.name] = (await t.toByteData())!.buffer.asUint8List();
  }

  final nodes = <Node>[];
  m.root.visit(Matrix4.identity(), (n, _) => nodes.add(n));
  for (final n in nodes) {
    await of(n.material);
    for (final p in n.parts ?? const <(int, int, Surface)>[]) {
      await of(p.$3);
    }
  }
  return all;
}

void rareTests() {
  test('a rare one says so to whoever draws it', () {
    expect(Monster('fireCat', 5, born: 0xAAAA).looks, 'fireCat*');
    expect(
      Monster('fireCat', 5, born: 0xAAAA).looksAs('burningPanther'),
      'burningPanther*',
    );
    expect(Monster('fireCat', 5, born: 1).looks, 'fireCat');
    expect(
      Monster('fireCat', 5, born: 1).looksAs('burningPanther'),
      'burningPanther',
    );
  });

  test('a rare one is seen in its rare colours, as its files say', () async {
    var seen = 0;
    for (final kind in kinds.keys) {
      final said = File('assets/exports/$kind.rare.json');
      if (!said.existsSync() ||
          !File('assets/exports/$kind.glb').existsSync()) {
        continue;
      }
      seen++;
      final look =
          ((jsonDecode(said.readAsStringSync()) as Map)['looks'] as List).first
              as Map;
      final page = (look['textures'] as Map)['monster'] as String;
      final own = await _paint(await MonsterView.read(exported, kind));
      final rare = await _paint(await MonsterView.read(exported, '$kind*'));
      expect(rare.keys, own.keys, reason: kind);
      expect(rare['monster'], isNot(own['monster']), reason: kind);
      final picture = await imageFromBytes(await exported(page));
      expect(
        rare['monster'],
        (await picture.toByteData())!.buffer.asUint8List(),
        reason: '$kind: the picture its file names',
      );
      // An export without them: its own colours, and nothing breaks.
      final without = await _paint(
        await MonsterView.read(
          (path) => path.contains('.rare')
              ? throw FileSystemException('none', path)
              : exported(path),
          '$kind*',
        ),
      );
      expect(without['monster'], own['monster'], reason: kind);
    }
    if (seen == 0) markTestSkipped('no rare colours exported');
  });
}
