// Which moves a garment does not suit: every clothes piece asked for, on
// both non-anime bodies, played through every move a file can carry, and
// measured (move_fit.dart, cloth_markers.dart) against the same body
// without it. What the move does to the bare figure anyway is not the
// garment's.
//   flutter test tool/garment_fit_test.dart --dart-define=OUT=<dir> \
//     --dart-define=IDS=<id,id> [--dart-define=SEX=female]
// Writes <dir>/<id>.<sex>.json: what goes in, by move. (SEX=anime: a skirt of
// the Character Creator's, on its base bodies, by the cloth markers.)
//
// (PART=shapes writes <dir>/<sex>.shapes: a number for each one's shape.)
//
// Then PART=table with the same OUT writes them all into character_kit's
// clothes_fit_table.dart, beside what it already has: the labels a garment
// carries in the creator and in every file (clothes_fit_markers.dart).
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:character_creator/src/cloth_markers.dart';
import 'package:character_creator/src/glb_moves.dart' show glbMoveIds;
import 'package:character_creator/src/move_fit.dart';
import 'package:character_creator/src/realistic/realistic_cloth_markers.dart';
import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_creator/src/realistic_moves.dart';
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

const _out = String.fromEnvironment('OUT');
const _ids = String.fromEnvironment('IDS');
const _sex = String.fromEnvironment('SEX', defaultValue: 'female');
const _part = String.fromEnvironment('PART');
const _moves = String.fromEnvironment('MOVES');

/// The figure a garment is checked against: underwear, plain shoes, no
/// hair, nothing else on.
RealisticBody _body(RealisticSex sex, [Map<String, String> on = const {}]) =>
    RealisticBody.build(
      RealisticDesign(
        sex: sex,
        outfit: ROutfit.of(sex),
        clothes: {
          for (final s in LowWear.slots)
            if (!LowWear.neededOn(sex).contains(s.name)) s.name: LowWear.bare,
          'shoes': 'low_shoe_canvas',
          ...on,
        },
      ),
    );

/// How deep (metres) each kind goes in each clip, and when.
List<List<(MoveFitHit, double)>> _measure(
  RealisticBody body,
  List<FacetClip> clips,
) {
  final rig = realisticRig(body, worn: true);
  final nodes = <String, Node>{};
  rig.root.visit(Matrix4.identity(), (n, _) => nodes[n.name] = n);
  void pose(FacetClip c, double t) {
    var k = 0;
    for (var i = 1; i < c.times.length; i++) {
      if ((c.times[i] - t).abs() < (c.times[k] - t).abs()) k = i;
    }
    for (final j in facetJoints) {
      final v = c.rotations[j]!;
      nodes[j]!.rotation = Quaternion(
        v[k * 4],
        v[k * 4 + 1],
        v[k * 4 + 2],
        v[k * 4 + 3],
      );
    }
    final h = c.hips;
    nodes['hips']!.position = Vector3(h[k * 3], h[k * 3 + 1], h[k * 3 + 2]);
  }

  final fit = MoveFitBody(
    rig.root,
    size: body.spec.hipsY / FacetCharacter.liftRef,
    step: 0.03,
    clothes: true,
  );
  pose(clips.firstWhere((c) => c.name == 'idle'), 0);
  fit.rest = fit.measure();
  return [
    for (final c in clips) measureClipFit(fit, c.duration, (t) => pose(c, t)),
  ];
}

/// What a figure's shape is, whatever is painted on it: two garments of one
/// shape go in just as deep, so the second is not played again.
String _shapeOf(RealisticBody body, {bool worn = true}) {
  var h = 17;
  void add(int v) => h = (h * 1000003 + v) & 0x3fffffffffffff;
  final rig = realisticRig(body, worn: worn);
  rig.root.visit(Matrix4.identity(), (n, at) {
    add(n.name.hashCode);
    for (final v in at.storage) {
      add((v * 1e5).round());
    }
    if (n.mesh case final mesh?) {
      for (final v in mesh.positions) {
        add((v * 1e5).round());
      }
      mesh.indices.forEach(add);
    }
  });
  return '$h';
}

/// The conflict code of each of [moveFitClothesKinds].
const _clothesCodes = [
  'sleeveInHead',
  'armInWorn',
  'hemInLeg',
  'bagInLeg',
  'wornUnderFloor',
];

/// An anime skirt in every move, the worst of the two grown base bodies.
void _anime(String id) {
  final worst = <String, Object?>{};
  int mm(Object? m) => [
    for (final c in (m! as Map)['conflicts'] as List)
      ((c as Map)['level'] == 'red' ? 10000 : 0) + (c['mm'] as int),
  ].reduce(math.max);
  for (final d in facetBaseDesigns.where((d) => d.body != 'kid')) {
    final model = FacetModel.build(
      d.copyWith(bottom: id).toSpec(),
      FacetLook.ps1,
    );
    final found = clothMarkerMoves(model, glbMoveIds(all: true));
    for (final e in found.entries) {
      if (e.value == null) continue;
      if (worst[e.key] == null || mm(e.value) > mm(worst[e.key])) {
        worst[e.key] = e.value;
      }
    }
  }
  File('$_out/$id.anime.json')
      .writeAsStringSync(jsonEncode({'id': id, 'moves': {}, 'cloth': worst}));
}

/// Everything in OUT into the table.
void _table() {
  final table = {
    for (final e in clothesFitTable.entries) e.key: {...e.value},
  };
  final codes = [...moveFitCodes, ..._clothesCodes];
  const kinds = [...moveFitKinds, ...moveFitClothesKinds];
  for (final f in Directory(_out).listSync().whereType<File>()) {
    if (!f.path.endsWith('.json')) continue;
    final d = jsonDecode(f.readAsStringSync()) as Map;
    final body = f.path.split('.').reversed.elementAt(1);
    final rows = <String, List<(int, String)>>{};
    for (final m in (d['moves'] as Map).entries) {
      for (final h in (m.value as Map).entries) {
        final mm = (h.value as List).first as int;
        if (mm <= clothesFitYellowMm) continue;
        final level = mm > clothesFitRedMm ? 'red' : 'yellow';
        (rows['$level ${codes[kinds.indexOf(h.key as String)]}'] ??= []).add((
          mm,
          m.key as String,
        ));
      }
    }
    for (final m in ((d['cloth'] ?? const {}) as Map).entries) {
      for (final c in (m.value as Map)['conflicts'] as List) {
        (rows['${(c as Map)['level']} ${c['code']}'] ??= []).add((
          c['mm'] as int,
          m.key as String,
        ));
      }
    }
    (table[d['id'] as String] ??= {})[body] = {
      for (final k in rows.keys.toList()..sort())
        k: [
          for (final (mm, m)
              in rows[k]!..sort(
                (a, b) => a.$1 == b.$1 ? a.$2.compareTo(b.$2) : b.$1 - a.$1,
              ))
            '$m $mm',
        ].join(', '),
    };
  }
  final s = StringBuffer('''
// Written by the Character Creator's tool/garment_fit_test.dart
// (PART=table). Do not edit by hand.
//
// By garment and body (`female`, `male`, `anime`): what goes wrong
// (`<level> <code>`) in which moves, by how many millimetres, the worst
// first. A garment listed with nothing suits every move.
const clothesFitTable = <String, Map<String, Map<String, String>>>{
''');
  for (final id in table.keys.toList()..sort()) {
    s.writeln("  '$id': {");
    for (final body in table[id]!.keys.toList()..sort()) {
      final rows = table[id]![body]!;
      s.writeln("    '$body': {${rows.isEmpty ? '},' : ''}");
      if (rows.isEmpty) continue;
      for (final e in rows.entries) {
        s.writeln("      '${e.key}':");
        final parts = e.value.split(', ');
        var line = '';
        for (final (i, p) in parts.indexed) {
          final next = i < parts.length - 1 ? '$p, ' : p;
          if (line.length + next.length > 66) {
            s.writeln("          '$line'");
            line = '';
          }
          line += next;
        }
        s.writeln("          '$line',");
      }
      s.writeln('    },');
    }
    s.writeln('  },');
  }
  s.writeln('};');
  File('../../packages/character_kit/lib/src/facet/clothes_fit_table.dart')
      .writeAsStringSync('$s');
}

void main() {
  test('garments', () {
    if (_part == 'table') return _table();
    if (_sex == 'anime') return _ids.split(',').forEach(_anime);
    final sex = RealisticSex.values.byName(_sex);
    if (_part == 'shapes') {
      // (Which of them are one shape: to share them out, one of each.)
      File('$_out/$_sex.shapes').writeAsStringSync(
        [
          for (final id in _ids.split(','))
            if (lowParts.firstWhere((p) => p.id == id) case final p)
              '$id ${p.slot.name} ${_shapeOf(_body(sex, {p.slot.name: id}))}',
        ].join('\n'),
      );
      return;
    }
    final bare = _body(sex);
    final moves = _moves.isEmpty
        ? realisticMoveIds(all: true, design: bare.design.toJson())
        : _moves.split(',');
    List<FacetClip> bake(RealisticBody b) {
      final rig = realisticRig(b);
      return [for (final m in moves) bakeRealisticClip(m, rig)];
    }

    final clock = Stopwatch()..start();
    final plain = bake(bare);
    final baked = {_shapeOf(bare, worn: false): plain};
    final half = clock.elapsed;
    final base = _measure(bare, plain);
    // ignore: avoid_print
    print('BASE $_sex ${moves.length} moves $half ${clock.elapsed}');
    final shapes = <String, Map<String, Object?>>{};
    for (final id in _ids.split(',')) {
      final file = File('$_out/$id.$_sex.json');
      if (file.existsSync()) continue;
      clock.reset();
      final p = lowParts.firstWhere((p) => p.id == id);
      final body = _body(sex, {p.slot.name: id});
      // (A skirt's cloth has more to it than its shape.)
      final shape = body.skirt == null
          ? '${p.slot.name} ${_shapeOf(body)}'
          : id;
      if (shapes[shape] case final same?) {
        file.writeAsStringSync(jsonEncode({...same, 'id': id}));
        // ignore: avoid_print
        print('SAME $id $_sex as ${same['id']}');
        continue;
      }
      // (The moves are made round the figure's own skin: what is a piece
      // of its own leaves them as they are.)
      // (A hat presses hair flat: hair is not what a move is made round.)
      final own = {PartSlot.head, PartSlot.face}.contains(p.slot);
      final clips = own
          ? plain
          : baked[_shapeOf(body, worn: false)] ??= bake(body);
      final half = clock.elapsed;
      final found = _measure(body, clips);
      final size = body.spec.hipsY / FacetCharacter.liftRef;
      const kinds = [...moveFitKinds, ...moveFitClothesKinds];
      final out = <String, Object?>{};
      for (final (i, c) in clips.indexed) {
        final hits = <String, Object?>{};
        for (final (k, (h, t)) in found[i].indexed) {
          final mm = ((h.depth - math.max(0, base[i][k].$1.depth)) * 1000)
              .round();
          if (mm <= 15 || h.part < 0) continue;
          hits[kinds[k]] = [
            mm,
            (h.depth * 1000).round(),
            moveFitParts[h.part],
            h.into < 0 ? 'floor' : moveFitParts[h.into],
            (t * 1000).round() / 1000,
          ];
        }
        if (hits.isNotEmpty) out[c.name] = hits;
      }
      final skirt = body.skirt;
      final cloth = skirt == null
          ? const <String, Object?>{}
          : realisticClothMarkers(body, clips, [
              for (final c in clips) skirtClothKeys(skirt, c),
            ]);
      final all = shapes[shape] = {
        'id': id,
        'slot': p.slot.name,
        'size': size,
        'moves': out,
        'cloth': (cloth['clothMarkers'] as Map?)?['moves'],
      };
      file.writeAsStringSync(jsonEncode(all));
      // ignore: avoid_print
      print('DONE $id $_sex ${out.length} $half ${clock.elapsed}');
    }
  }, timeout: const Timeout(Duration(hours: 6)));
}
