// A crowd of NPC townsfolk and enemy colour variants, headless: random
// characters under a triangle budget, each as a .glb (+ design JSON) and
// optionally a neutral face portrait. Each .glb goes through the app's own
// export (facetGlbJob: the game clips baked), with its clips sidecar
// (<name>.clips.json). Writes only into OUT.
//
//   cd apps/character_creator && flutter test tool/crowd_test.dart
//     --dart-define=OUT=/some/dir [--dart-define=COUNT=20]
//     [--dart-define=SEED=1000] [--dart-define=MAXTRIS=1000]
//     [--dart-define=VARIANTS=2] [--dart-define=PORTRAITS=1]
//
// VARIANTS=n adds n recoloured copies of every character (same design,
// other cloth/hair/jewel colours; skin, eyes and face lines kept). Names
// are generated and never an origin's or one in the Asset Locker.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:character_creator/src/catalog.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';

import 'portraits_lib.dart';

const _count = int.fromEnvironment('COUNT', defaultValue: 20);
const _seed = int.fromEnvironment('SEED', defaultValue: 1000);
const _out = String.fromEnvironment('OUT', defaultValue: 'crowd');
const _maxTris = int.fromEnvironment('MAXTRIS', defaultValue: 1000);
const _variants = int.fromEnvironment('VARIANTS', defaultValue: 0);
const _portraits = int.fromEnvironment('PORTRAITS', defaultValue: 0);
const _locker = String.fromEnvironment('LOCKER');

const _pool = [
  'Ash', 'Bree', 'Cato', 'Dex', 'Elio', 'Fern', 'Gus', 'Hana', 'Iggy',
  'Jules', 'Kit', 'Lark', 'Milo', 'Nova', 'Otis', 'Pip', 'Quinn', 'Rue',
  'Sol', 'Tavi', 'Uma', 'Vex', 'Wren', 'Xan', 'Zed', 'Cass', 'Dot', 'Ezra',
  'Fitz', 'Gem', 'Hux', 'Ivy', 'Jax', 'Kai', 'Lux', 'Moss', 'Nell', 'Orin',
  'Perrin', 'Rowan', 'Sage', 'Thea', 'Ulf', 'Vera', 'Wick', 'Yarrow',
  'Alder', 'Briar', 'Clove', 'Dara', 'Edda', 'Finn', 'Garr', 'Hollis',
  'Isla', 'Joss', 'Kell', 'Lena', 'Marn', 'Nico', 'Odo', 'Pria', 'Ren',
  'Sabe', 'Tobin', 'Una', 'Vail', 'Wade', 'Yoren', 'Zola',
];
const _banned = {'juno', 'kei', 'bo', 'yaba', 'bic'};
// Kept in a recolour: who the person is.
const _keep = {'skin', 'skinShade', 'eye', 'blush', 'line'};

Set<String> _lockerNames() {
  final home = Platform.environment['USERPROFILE'] ?? Platform.environment['HOME'];
  final root = _locker.isNotEmpty ? _locker : '$home/Documents/Asset Locker';
  final names = <String>{};
  final dir = Directory('$root/Presets');
  if (!dir.existsSync()) return names;
  for (final f in dir.listSync().whereType<File>()) {
    if (!f.path.endsWith('.info.json')) continue;
    try {
      final j = jsonDecode(f.readAsStringSync());
      if (j is Map) names.add(j['name'].toString().toLowerCase());
    } on FormatException {
      continue;
    }
  }
  return names;
}

FacetModel _model(CharacterDesign d) =>
    buildModelJob((d.toJson(), FacetLook.ps1.index));

/// [d], then cheaper versions of it: no outer layer, then no accessories
/// or necklaces either.
Iterable<CharacterDesign> _lighter(CharacterDesign d) sync* {
  yield d;
  final j = d.toJson();
  j.remove('outer');
  yield CharacterDesign.fromJson(j);
  j
    ..remove('accessories')
    ..remove('necklaces');
  yield CharacterDesign.fromJson(j);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('crowd', () async {
    final sw = Stopwatch()..start();
    final out = Directory(_out)..createSync(recursive: true);
    final taken = {..._banned, ..._lockerNames()};
    for (final d in facetBaseDesigns) {
      taken.add(d.name.toLowerCase());
    }
    final pool = [..._pool.where((n) => !taken.contains(n.toLowerCase()))]
      ..shuffle(math.Random(_seed));
    String nameFor(int i) {
      final n = pool[i % pool.length];
      return i >= pool.length ? '$n${i ~/ pool.length + 1}' : n;
    }

    final base = facetBaseDesigns.first;
    final index = <Map<String, Object?>>[];
    var s = _seed;

    Future<void> emit(
      CharacterDesign d,
      String name,
      int seed,
      int variant,
    ) async {
      final dir = Directory('${out.path}/$name')..createSync(recursive: true);
      final model = _model(d);
      final glb = facetGlbJob((d.toJson(), FacetLook.ps1.index));
      File('${dir.path}/$name.glb').writeAsBytesSync(glb);
      File(
        '${dir.path}/$name$clipsSidecarSuffix',
      ).writeAsBytesSync(glbClipsSidecarBytes(glb)!);
      File('${dir.path}/$name.character.json').writeAsStringSync(
        const JsonEncoder.withIndent('  ').convert(d.toJson()),
      );
      String? portrait;
      if (_portraits != 0) {
        final rig = await PortraitRig.build(d, FacetLook.ps1);
        await rig.setMood(null);
        final img = await rig.shot(bust: false, w: 256, h: 256);
        File('${dir.path}/$name.png').writeAsBytesSync(await rig.png(img));
        img.dispose();
        rig.dispose();
        portrait = '$name/$name.png';
      }
      index.add({
        'name': name,
        'seed': seed,
        'variant': variant,
        'triangles': model.triangleCount,
        'height': double.parse(model.spec.height.toStringAsFixed(3)),
        'glb': '$name/$name.glb',
        'clips': '$name/$name$clipsSidecarSuffix',
        'design': '$name/$name.character.json',
        if (portrait != null) 'portrait': portrait,
      });
    }

    for (var i = 0; i < _count; i++) {
      CharacterDesign? best;
      var bestTris = 1 << 30, bestSeed = s;
      for (var tries = 0; tries < 60 && bestTris > _maxTris; tries++) {
        CharacterDesign d;
        do {
          d = shuffle(base, Shuffle.all, ++s);
        } while (d.validate().isNotEmpty);
        for (final l in _lighter(d)) {
          if (l.validate().isNotEmpty) continue;
          final t = _model(l).triangleCount;
          if (t < bestTris) {
            best = l;
            bestTris = t;
            bestSeed = s;
          }
          if (t <= _maxTris) break;
        }
      }
      if (bestTris > _maxTris) {
        // ignore: avoid_print
        print('crowd: #$i over budget ($bestTris > $_maxTris), kept anyway');
      }
      final name = nameFor(i);
      final d = best!.copyWith(name: name);
      await emit(d, name, bestSeed, 0);
      for (var v = 1; v <= _variants; v++) {
        final other = CharacterDesign.random(bestSeed * 7919 + v * 104729);
        final colors = {...d.colors};
        for (final e in other.colors.entries) {
          if (!_keep.contains(e.key)) colors[e.key] = e.value;
        }
        final vn = '${name}_v$v';
        await emit(d.copyWith(name: vn, colors: colors), vn, bestSeed, v);
      }
    }
    File('${out.path}/index.json').writeAsStringSync(
      const JsonEncoder.withIndent('  ').convert(index),
    );
    // ignore: avoid_print
    print('crowd: ${index.length} models in ${sw.elapsed.inSeconds}s');
    expect(index.length, _count * (_variants + 1));
  }, timeout: const Timeout(Duration(minutes: 30)));
}
