// The hits' sizes (vfx_kit's hit_sizes.dart) in the creator: picked on the
// Effects screen by hand and with a controller, exported as picked, and in
// a game pack, read back.
import 'dart:convert';
import 'dart:io';

import 'package:app_shell/app_shell.dart';
import 'package:character_creator/main.dart';
import 'package:character_creator/src/effects_page.dart';
import 'package:character_creator/src/game_pack/game_pack.dart';
import 'package:character_creator/src/game_pack/pack_extras.dart';
import 'package:character_creator/src/pad_core.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pad_input/pad_input.dart';
import 'package:vfx_kit/vfx_kit.dart' hide BlendMode, Key;

void main() {
  testWidgets('a hit is picked in a size, by hand and with the pad, and '
      'exports in it', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final dir = Directory.systemTemp.createTempSync('fx_sizes');
    addTearDown(() => dir.deleteSync(recursive: true));
    final services = (await tester.runAsync(
      () => ShellServices.create(appConfig, root: dir),
    ))!;
    await tester.pumpWidget(
      ShellApp(services: services, home: (_) => const EffectsPage()),
    );
    await tester.pump(const Duration(milliseconds: 50));
    final page = tester.state<EffectsPageState>(find.byType(EffectsPage));

    page.pick('heal_sparkles');
    await tester.pump();
    expect(find.text('Large'), findsNothing);
    page.pick('crit_star_burst');
    await tester.pump();
    for (final t in ['As made', 'Small', 'Medium', 'Large']) {
      expect(find.text(t), findsOneWidget);
    }
    await tester.tap(find.text('Large'));
    await tester.pump();
    expect(page.hitSize, HitSize.large);
    expect(find.textContaining('about 1.75 m across'), findsOneWidget);

    Future<Map> export() async {
      await tester.runAsync(() => page.exportList([page.selected], into: dir));
      final size = page.hitSize;
      final name =
          '${page.selected.name}${size == null ? '' : '_${size.name}'}';
      expect(File('${dir.path}/$name.png').existsSync(), isTrue);
      return jsonDecode(File('${dir.path}/$name.vfx.json').readAsStringSync())
          as Map;
    }

    var j = await export();
    expect((j['name'], j['size']), ('crit_star_burst_large', 'large'));
    // The pad: right from Large is as made again, left is Large.
    for (final (b, size) in [
      (PadButton.right, null),
      (PadButton.right, 'small'),
      (PadButton.right, 'medium'),
      (PadButton.left, 'small'),
      (PadButton.left, null),
      (PadButton.left, 'large'),
    ]) {
      padScopes.last(b);
      await tester.pump();
      expect(page.hitSize?.name, size);
      j = await export();
      expect(j['size'], size);
    }
    // An effect without sizes is as it was, whatever size is picked.
    page.pick('heal_sparkles');
    await tester.pump();
    await tester.runAsync(() => page.exportList([page.selected], into: dir));
    expect(File('${dir.path}/heal_sparkles.png').existsSync(), isTrue);
    await tester.pumpWidget(const SizedBox());
  });

  test('a game pack holds every size; they read back', () async {
    final tmp = await Directory.systemTemp.createTemp('pack_sizes');
    addTearDown(() => tmp.delete(recursive: true));
    final byName = {for (final fx in sizedHits) fx.name: fx};
    expect([
      for (final (n, _) in allPackEffects()) n,
    ], containsAll(byName.keys));
    final r = await writeGamePack(
      IoLockerFs(tmp),
      parent: '',
      name: 'Sizes',
      things: const [],
      effects: byName.keys.toList(),
      look: FacetLook.ps1,
      buildEffect: (n) async => packEffectJob(n),
    );
    expect(r.failed, isEmpty);
    final found = <String>{};
    for (final f in tmp.listSync(recursive: true).whereType<File>()) {
      if (!f.path.endsWith('.vfx.json')) continue;
      final j = jsonDecode(f.readAsStringSync()) as Map;
      final fx = byName[j['name']]!;
      expect(j['frameWidth'], exportFrameSize(fx));
      expect(j['billboardMetres'], closeTo(fx.frameMetres, 1e-9));
      expect(j['seenMetres'], hitSizeOf(fx.name)!.$2.metres);
      final png = File(f.path.replaceFirst('.vfx.json', '.png'));
      expect(png.readAsBytesSync(), encodePng(exportSheet(fx)));
      found.add(fx.name);
    }
    expect(found, byName.keys.toSet());
  });
}
