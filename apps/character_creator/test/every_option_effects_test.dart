// Every option of the Effects page reaches its files: each effect in each
// colour it can be given, flat and in voxels, every emote and every paint
// and mud splatter in every colour, exported as the page does and read
// back. Each has something drawn, no two are the same picture, no file is
// written over by another's, and every file one names is there. (Tyre
// tracks: effects_page_test.dart reads every tread in every colour.) A
// new effect or colour is covered the day it is added. One group alone:
// --plain-name 'Magic'.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:app_shell/app_shell.dart';
import 'package:character_creator/main.dart';
import 'package:character_creator/src/effects_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vfx_kit/vfx_kit.dart'
    show HitSize, mudColours, mudDataFile, paintColours, paintDataFile;

import 'every_option_common.dart' show printOfGlb;

/// A picture's size and dots (straight colour).
Future<(int, int, Uint8List)> readPng(File f) async {
  final codec = await ui.instantiateImageCodec(f.readAsBytesSync());
  final img = (await codec.getNextFrame()).image;
  final px = (await img.toByteData(
    format: ui.ImageByteFormat.rawStraightRgba,
  ))!;
  final out = (img.width, img.height, px.buffer.asUint8List());
  img.dispose();
  codec.dispose();
  return out;
}

/// How many dots of [px] show.
int inkOf(Uint8List px) {
  var n = 0;
  for (var i = 3; i < px.length; i += 4) {
    if (px[i] != 0) n++;
  }
  return n;
}

/// The files [json] names, anywhere in it (a sentence is not a name).
Iterable<String> filesNamed(Object? json) sync* {
  if (json is String &&
      RegExp(r'^[\w./-]+\.(png|json|glb|vox)$').hasMatch(json)) {
    yield json;
  } else if (json is Map) {
    for (final v in json.values) {
      yield* filesNamed(v);
    }
  } else if (json is List) {
    for (final v in json) {
      yield* filesNamed(v);
    }
  }
}

/// What was exported, checked as it is written.
class _Files {
  _Files(this.dir);
  final Directory dir;
  final problems = <String>[];

  /// Each picture seen: what it is of.
  final _pictures = <String, String>{};

  /// Each file: what it is of, and its bytes.
  final _written = <String, (String, Uint8List)>{};

  String path(String name) => '${dir.path}/$name';

  /// Notes [name], a file of [what]: there, and no other thing's.
  File? file(String name, String what) {
    final f = File(path(name));
    if (!f.existsSync()) {
      problems.add('$what: no $name');
      return null;
    }
    final bytes = f.readAsBytesSync();
    final was = _written[name];
    if (was != null && was.$1 != what && !_same(was.$2, bytes)) {
      problems.add('$name is ${was.$1} and $what');
    }
    _written[name] = (what, bytes);
    return f;
  }

  static bool _same(Uint8List a, Uint8List b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  /// Notes the picture [print] of [what]: nothing else's. ([made]: what
  /// it is as made: one of its colours can be the one it is made in.)
  void picture(String print, String what, {String? made}) {
    final was = _pictures[print];
    if (was != null && was != what && was != made) {
      problems.add('$what looks as $was');
    }
    _pictures[print] = what;
  }

  /// The flipbook [name] of [what].
  Future<void> flipbook(String name, String what, {String? made}) async {
    final png = file('$name.png', what), side = file('$name.vfx.json', what);
    if (png == null || side == null) return;
    final j = jsonDecode(side.readAsStringSync()) as Map;
    final (w, h, px) = await readPng(png);
    final size = [
      (j['frameWidth'] as int) * (j['columns'] as int),
      (j['frameHeight'] as int) * (j['rows'] as int),
    ];
    if (j['name'] != name || j['image'] != '$name.png') {
      problems.add('$what: its description is ${j['name']}, ${j['image']}');
    }
    if (size[0] != w || size[1] != h) {
      problems.add('$what: $w x $h, described as $size');
    }
    if (inkOf(px) < 20) problems.add('$what: nothing drawn');
    picture('$w ${base64Encode(px)}', what, made: made);
    for (final f in filesNamed(j)) {
      if (!File(path(f)).existsSync()) {
        problems.add('$what: names $f, not there');
      }
    }
  }
}

Future<EffectsPageState> _open(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1280, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final dir = Directory.systemTemp.createTempSync('fx_page');
  addTearDown(() => dir.deleteSync(recursive: true));
  final services = (await tester.runAsync(
    () => ShellServices.create(appConfig, root: dir),
  ))!;
  await tester.pumpWidget(
    ShellApp(
      services: services,
      home: (_) => const Scaffold(body: EffectsPage()),
    ),
  );
  await tester.pump(const Duration(milliseconds: 50));
  return tester.state<EffectsPageState>(find.byType(EffectsPage));
}

_Files _into() {
  final dir = Directory.systemTemp.createTempSync('fx_every');
  addTearDown(() => dir.deleteSync(recursive: true));
  return _Files(dir);
}

void main() {
  // (Paint and mud: the test below.)
  for (final group in effectGroups) {
    if (group == 'Paint' || group == 'Mud') continue;
    testWidgets(group, (tester) async {
      final page = await _open(tester);
      final out = _into();
      var n = 0;
      // (What a Blood effect names as what it leaves goes with it.)
      if (group == 'Blood') {
        await tester.runAsync(() async {
          await page.exportSpatterTextures(into: out.dir);
          await page.exportBodyBlood(into: out.dir);
        });
      }
      for (final i in page.items.where((i) => i.group == group)) {
        if (i.fx == null && !i.name.startsWith('emote_')) continue;
        page.pick(i.name);
        final tints = i.tintable ? i.tints.keys.toList() : ['as made'];
        for (final t in tints) {
          page.tintAt = tints.indexOf(t);
          for (final (size, voxel) in [
            for (final z in [null, if (i.sized) ...HitSize.values])
              for (final v in [false, if (EffectsPageState.hasVoxels(i)) true])
                (z, v),
          ]) {
            page.voxel = voxel;
            page.hitSize = size;
            final what =
                '${i.name}, $t${size == null ? '' : ', ${size.name}'}'
                '${voxel ? ', voxel' : ''}';
            final made = '${i.name}, ${tints.first}${voxel ? ', voxel' : ''}';
            await tester.runAsync(() async {
              expect(await page.exportList([i], into: out.dir), 1);
              // (As made: the effect's own name; else its colour after it.)
              final name = i.tintable && i.tints[t] != null
                  ? i.fx!.withTint(i.tints[t]!, suffix: t).name
                  : size == null
                  ? i.name
                  : '${i.name}_${size.name}';
              if (!voxel) return out.flipbook(name, what, made: made);
              final glb = out.file('$name.voxel.glb', what);
              final vox = out.file('$name.vox', what);
              final side = out.file('$name.voxel.json', what);
              if (glb == null || vox == null || side == null) return;
              if (ascii.decode(vox.readAsBytesSync().sublist(0, 4)) != 'VOX ') {
                out.problems.add('$what: its .vox is no .vox');
              }
              final bytes = glb.readAsBytesSync();
              final j = jsonDecode(
                utf8.decode(
                  Uint8List.sublistView(
                    bytes,
                    20,
                    20 +
                        ByteData.sublistView(bytes)
                            .getUint32(12, Endian.little),
                  ),
                ),
              ) as Map;
              if ((j['meshes'] as List).isEmpty) {
                out.problems.add('$what: nothing drawn');
              }
              out.picture('glb ${printOfGlb(bytes).drawn}', what, made: made);
              for (final f in filesNamed(jsonDecode(side.readAsStringSync()))) {
                if (!File(out.path(f)).existsSync()) {
                  out.problems.add('$what: names $f, not there');
                }
              }
            });
            n++;
          }
        }
      }
      expect(n, greaterThan(0));
      // ignore: avoid_print
      print('$group: $n options read back');
      expect(out.problems, isEmpty, reason: out.problems.join('\n'));
      await tester.pumpWidget(const SizedBox());
    }, timeout: const Timeout(Duration(minutes: 15)));
  }

  testWidgets('paint and mud: every splatter in every colour, wet and dried', (
    tester,
  ) async {
    final page = await _open(tester);
    final out = _into();
    await tester.runAsync(() async {
      await page.exportPaintTextures(into: out.dir);
      await page.exportMudTextures(into: out.dir);
      for (final (folder, list, colours) in [
        (paintFolder, paintDataFile, paintColours),
        (mudFolder, mudDataFile, mudColours),
      ]) {
        final j = jsonDecode(
          File(out.path('$folder/$list')).readAsStringSync(),
        ) as Map;
        final splats = {
          for (final s in (j['splatters'] as List).cast<Map>())
            (s['id'] ?? s['name']) as String: s,
        };
        final offered = [
          for (final i in page.items)
            if (i.splat != null && (folder == mudFolder) == i.splat!.mud) i,
        ];
        expect(splats.keys.toSet(), {for (final i in offered) i.name});
        for (final i in offered) {
          expect(i.tints.keys, [for (final c in colours) c.name]);
          final files = splats[i.name]!['files'] as Map;
          for (final c in i.tints.keys) {
            final of = files.values.whereType<Map>().where(
              (m) => m.values.any((v) => '$v'.contains(c)),
            );
            if (of.isEmpty && files[c] == null) {
              out.problems.add('${i.name}: no $c');
            }
          }
          for (final f in filesNamed(files)) {
            final what = '${i.name}: $f';
            final png = out.file('$folder/$f', what);
            if (png == null) continue;
            final (w, _, px) = await readPng(png);
            if (inkOf(px) < 5) out.problems.add('$what: nothing drawn');
            // (A flat grey splatter to tint is the same grey dry: the
            // colours it dries to, in the list file, are what differ.)
            out.picture(
              '$w ${base64Encode(px)}',
              what,
              made: f.endsWith('_tint_dried.png')
                  ? what.replaceFirst('_dried', '')
                  : null,
            );
          }
        }
      }
    });
    expect(out.problems, isEmpty, reason: out.problems.join('\n'));
    await tester.pumpWidget(const SizedBox());
  }, timeout: const Timeout(Duration(minutes: 5)));
}
