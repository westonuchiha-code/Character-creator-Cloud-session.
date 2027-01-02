// Films monsters changing form, each scene of the creators' file, for
// looking at (nothing is changed):
//   OUT=<folder> [SCENES=cocoon,shed] [PAIRS=fireCat:burningPanther] \
//     [KEEP=2.5] flutter test --enable-impeller --enable-flutter-gpu \
//     tool/form_change_film_test.dart
// Each gets a folder <scene>_<kind> of f*.png, 15 a second. KEEP: the
// change is stopped that many seconds in.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:creature_collector/src/game/play_page.dart';
import 'package:creature_collector/src/scene/form_change_view.dart';
import 'package:creature_collector/src/scene/monster_view.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test/support/files.dart';

final out = Platform.environment['OUT'] ?? 'build/form_change';
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('films the changes', () async {
    await GpuRenderer.prepare();
    final r = GpuRenderer();
    final forms = (await FormChangeView.load(exported))!;
    final pairs = [
      for (final p
          in (Platform.environment['PAIRS'] ??
                  'fireCat:burningPanther,waterCrab:giantCrab,'
                      'poisonMushroom:thornyGiant')
              .split(','))
        (p.split(':')[0], p.split(':')[1]),
    ];
    final scenes = Platform.environment['SCENES']?.split(',') ?? forms.names;
    final keep = double.tryParse(Platform.environment['KEEP'] ?? '');
    final views = <String, MonsterView>{};
    Future<MonsterView> view(String kind) async =>
        views[kind] ??= await MonsterView.load(await exported('$kind.glb'));
    const wide = 480, high = 418;
    for (final (i, name) in scenes.indexed) {
      final (from, to) = pairs[i % pairs.length];
      final old = await view(from), next = await view(to);
      final scene = Scene(sky: 0xFF141B4A, fogNear: 200, fogFar: 400);
      final camera = Camera(near: 0.05);
      for (final v in [old, next]) {
        v
          ..play('battleIdle', fade: 0)
          ..advance(0);
      }
      scene.root.add(old.root);
      forms
        ..always = name
        ..begin(from, old, next, scene);
      final dir = Directory('$out/${name}_$from')..createSync(recursive: true);
      var clock = 0.0, k = 0;
      while (true) {
        forms.look(camera, wide / high, const []);
        final img = await r.renderImage(
          scene,
          camera,
          worldOptions.copyWith(drawDistance: 200, fog: false),
          width: wide,
          height: high,
        );
        File('${dir.path}/f${(k++).toString().padLeft(3, '0')}.png')
            .writeAsBytesSync(
              (await img.toByteData(format: ui.ImageByteFormat.png))!.buffer
                  .asUint8List(),
            );
        if (forms.over) break;
        clock += 1 / 15;
        if (keep != null && clock >= keep) forms.keep();
        old.advance(1 / 15);
        forms.advance(clock, camera);
      }
      forms.end();
      scene.root.children.clear();
      // ignore: avoid_print
      print('$name $from -> $to: $k frames');
    }
  }, timeout: const Timeout.factor(20));
}
