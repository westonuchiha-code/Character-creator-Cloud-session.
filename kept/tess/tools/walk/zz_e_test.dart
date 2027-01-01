import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:creature_collector/src/battle/battle.dart';
import 'package:creature_collector/src/battle/monsters.dart';
import 'package:creature_collector/src/battle/moves.dart';
import 'package:creature_collector/src/game/play_page.dart';
import 'package:creature_collector/src/scene/battle_view.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
const dir = String.fromEnvironment('DIR'), out = String.fromEnvironment('OUT');
Future<Uint8List> from(String p) async => File('$dir/$p').readAsBytesSync();
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('e', () async {
    await GpuRenderer.prepare(); final gpu = GpuRenderer(); Directory(out).createSync(recursive: true);
    final v = await BattleView.load(from, const ['fireCat', 'waterCrab', 'poisonMushroom', 'burningPanther', 'giantCrab', 'thornyGiant']);
    v.frame(900 / 560, const []);
    Future<void> shot(String n) async { await gpu.renderImage(v.scene, v.camera, worldOptions, width: 900, height: 560); final i = await gpu.renderImage(v.scene, v.camera, worldOptions, width: 900, height: 560); File('$out/$n.png').writeAsBytesSync((await i.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List()); }
    Iterable<String> names() => v.scene.root.children.where((n) => n.name == 'effects').expand((e) => e.children).map((n) => n.name);
    const clings = {'coat_embers', 'coat_drips', 'mouth_froth', 'mouth_drool', 'coat_spores'};
    final seen = <String>{};
    Future<void> stage(String tag, String mine, String theirs, List<Happening> Function(Battle) what) async {
      final b = Battle(Monster(mine, 15), Monster(theirs, 15), seed: 1);
      v.begin(b); for (var i = 0; i < 300; i++) { v.advance(1 / 60); }
      expect(names().where((n) => !clings.contains(n)), isEmpty);
      seen.addAll(names()); v.show(what(b));
      var since = -1, t = 0;
      while ((v.busy || since >= 0) && t++ < 1500) {
        v.advance(1 / 60); final on = names().where((n) => !clings.contains(n)).toSet(); seen.addAll(on);
        if (since < 0 && on.isNotEmpty) since = 0;
        if (since >= 0) { if (const [4, 12, 22].contains(since)) await shot('$tag-${since.toString().padLeft(2, '0')}'); if (++since > 22) break; }
      }
      if (since < 0) print('EE $tag: no effect of its own'); 
    }
    List<Happening> use(String name, {bool hurts = true}) => [Used(Side.mine, moves.values.firstWhere((m) => m.name == name)), if (hurts) const Hurt(Side.theirs, 4, 20)];
    await stage('claw', 'fireCat', 'waterCrab', (_) => use('Claw'));
    await stage('pinch', 'waterCrab', 'fireCat', (_) => use('Pinch'));
    await stage('thump', 'poisonMushroom', 'waterCrab', (_) => use('Thump'));
    await stage('silt', 'waterCrab', 'fireCat', (_) => use('Kick Silt', hurts: false));
    await stage('reek', 'poisonMushroom', 'fireCat', (_) => use('Reek', hurts: false));
    await stage('spores', 'poisonMushroom', 'fireCat', (_) => use('Bad Spores', hurts: false));
    await stage('up', 'fireCat', 'poisonMushroom', (_) => [Shifted(Side.mine, Stat.values.first, 1)]);
    await stage('down', 'fireCat', 'poisonMushroom', (_) => [Shifted(Side.theirs, Stat.values.first, -1)]);
    await stage('poisoned', 'poisonMushroom', 'fireCat', (_) => [const Caught(Side.theirs, Status.poisoned)]);
    await stage('level', 'waterCrab', 'fireCat', (b) => [Rose(Side.mine, b.monster(Side.mine), 16, const [('Health', 40, 2)])]);
    await stage('grown_a', 'burningPanther', 'giantCrab', (_) => use('Claw'));
    await stage('grown_b', 'thornyGiant', 'giantCrab', (_) => use('Reek', hurts: false));
    final b = Battle(Monster('fireCat', 16), Monster('waterCrab', 15), seed: 1);
    v.begin(b); v.change(b.monster(Side.mine)); var since = -1;
    for (var t = 0; t < 1500; t++) { v.advance(1 / 60); if (since < 0 && names().contains('level_up_column')) since = 0; if (since >= 0) { seen.add('level_up_column'); if (const [10, 35, 60].contains(since)) await shot('change-$since'); if (++since > 60) break; } }
    print('EE seen ${seen.toList()..sort()}');
  }, timeout: const Timeout(Duration(minutes: 9)));
}
