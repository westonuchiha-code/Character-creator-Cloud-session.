// Review sheets for the walking mushroom, every picture read back from
// the monster's exported .glb:
//   MODE=first    six clearly different ready-made ones, big
//   MODE=parts    each slot's options in a row, so every option is seen
//   MODE=presets  the ready-made ones
//   MODE=random   random mixes (MonsterKit.shuffle)
//   MODE=moves    a few builds posed in every move, from the .glb's clips
//   MODE=turn     a few builds from four sides
//   MODE=shots    the creator's camera shots of a few builds
//   MODE=sizes    the sliders' ends
//
//   flutter test tool/mushroom_monster_sheet_test.dart --enable-impeller \
//     --enable-flutter-gpu --dart-define=OUT=/some/dir --dart-define=MODE=parts
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_creator/src/graphics_safety.dart';
import 'package:character_creator/src/monsters/monster_render.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monster_kit/monster_kit.dart';

const _out = String.fromEnvironment('OUT', defaultValue: '.');
const _mode = String.fromEnvironment('MODE', defaultValue: 'parts');
const _seed = int.fromEnvironment('SEED', defaultValue: 1);
const _bg = 0xFF3A3F47;
const _tile = int.fromEnvironment('TILE', defaultValue: 220);
const _gap = 6, _left = 150, _top = 52, _labelH = 18;

void _text(
  ui.Canvas c,
  String t,
  double x,
  double y,
  double w,
  double size, {
  int color = 0xFFFFFFFF,
}) {
  final tp = TextPainter(
    text: TextSpan(
      text: t,
      style: TextStyle(
        fontFamily: 'Inter',
        fontSize: size,
        fontWeight: FontWeight.bold,
        color: Color(color),
      ),
    ),
    textDirection: TextDirection.ltr,
    maxLines: 2,
    ellipsis: '…',
  )..layout(maxWidth: w);
  tp.paint(c, ui.Offset(x + (w - tp.width) / 2, y));
}

/// The box round every mesh's positions as written (bind pose).
(Vector3, Vector3) _box(Uint8List glb) {
  final json = glbJson(glb)!;
  final acc = json['accessors']! as List;
  final lo = Vector3.all(1e9), hi = Vector3.all(-1e9);
  for (final mesh in json['meshes']! as List) {
    for (final p in (mesh as Map)['primitives']! as List) {
      final a =
          acc[((p as Map)['attributes']! as Map)['POSITION']! as int] as Map;
      final mn = (a['min']! as List).cast<num>();
      final mx = (a['max']! as List).cast<num>();
      for (var i = 0; i < 3; i++) {
        lo[i] = math.min(lo[i], mn[i].toDouble());
        hi[i] = math.max(hi[i], mx[i].toDouble());
      }
    }
  }
  return (lo, hi);
}

/// A row of a sheet: its label and its pictures (label, design, and a
/// move and time to pose it in).
typedef _Row = (String, List<(String, MonsterDesign, String?, double)>);

const _shotNames = [
  'full',
  'cap',
  'under',
  'face',
  'arms',
  'legs',
  'back',
  'moves',
];

MonsterDesign _with(MonsterDesign d, String slot, String o) =>
    MonsterKit.repair(d.copyWith(parts: {...d.parts, slot: o}));

MonsterDesign _named(String n) =>
    MonsterKit.repair(mushroomType.presets.firstWhere((p) => p.name == n));

const _firstSix = [
  'Toadstool Bruiser',
  'Ink Cap Stalker',
  'Veiled Lady',
  'Puffball Trotter',
  'Root Crawler',
  'Shag Brute',
];

List<_Row> _rows() {
  final t = mushroomType;
  final start = MonsterKit.repair(t.start);
  switch (_mode) {
    case 'first':
      // The six from the front, and from low down (their undersides).
      return [
        ('front', [for (final n in _firstSix) (n, _named(n), null, 0.0)]),
        ('low', [for (final n in _firstSix) (n, _named(n), null, 0.0)]),
      ];
    case 'presets':
      final list = [for (final p in t.presets) MonsterKit.repair(p)];
      return [
        for (var i = 0; i < list.length; i += 6)
          ('', [for (final d in list.skip(i).take(6)) (d.name, d, null, 0.0)]),
      ];
    case 'random':
      return [
        for (var r = 0; r < 5; r++)
          (
            '',
            [
              for (var k = 0; k < 6; k++)
                () {
                  final seed = _seed * 1000 + r * 6 + k;
                  return (
                    'Mix $seed',
                    MonsterKit.shuffle(start, null, seed),
                    null,
                    0.0,
                  );
                }(),
            ],
          ),
      ];
    case 'turn':
      return [
        for (final n in _firstSix)
          (n, [for (var k = 0; k < 4; k++) ('', _named(n), null, 0.0)]),
      ];
    case 'shots':
      return [
        for (final n in const [
          'Toadstool Bruiser',
          'Veiled Lady',
          'Root Crawler',
          'Bog King',
        ])
          (n, [for (final v in _shotNames) (v, _named(n), null, 0.0)]),
      ];
    case 'moves':
      final picks = [
        for (final n in const [
          'Toadstool Bruiser',
          'Ink Cap Stalker',
          'Veiled Lady',
          'Puffball Trotter',
          'Root Crawler',
          'Sprout Mother',
        ])
          _named(n),
      ];
      return [
        for (final m in mushroomMoves)
          for (final at in m.loop ? const [0.25, 0.75] : const [0.4, 0.9])
            (
              '${m.id} ${(at * 100).round()}%',
              [for (final d in picks) (d.name, d, m.id, at)],
            ),
      ];
    case 'sizes':
      return [
        for (final z in t.sliders)
          (
            z.label,
            [
              for (final base in [start, _named('Ink Cap Stalker')])
                for (final v in [z.min, z.max])
                  (
                    '${base.name}: ${v.toStringAsFixed(2)}',
                    MonsterKit.repair(
                      base.copyWith(sizes: {...base.sizes, z.id: v}),
                    ),
                    null,
                    0.0,
                  ),
            ],
          ),
      ];
    default:
      final rows = <_Row>[];
      final veiled = _named('Veiled Lady');
      for (final s in t.slots) {
        rows.add((
          s.label,
          [
            for (final o in s.options)
              (o.label, _with(start, s.id, o.id), null, 0.0),
          ],
        ));
      }
      // Again on other builds, so a part is seen on more than one body.
      for (final id in const ['cap', 'stem', 'arms', 'legs', 'eyes']) {
        final s = t.slot(id)!;
        rows.add((
          '${s.label} (on the Veiled Lady)',
          [
            for (final o in s.options)
              (o.label, _with(veiled, id, o.id), null, 0.0),
          ],
        ));
      }
      final crawler = _named('Root Crawler');
      for (final id in const [
        'cap',
        'stem',
        'legs',
        'ring',
        'drips',
        'topper',
      ]) {
        final s = t.slot(id)!;
        rows.add((
          '${s.label} (on the Root Crawler)',
          [
            for (final o in s.options)
              (o.label, _with(crawler, id, o.id), null, 0.0),
          ],
        ));
      }
      return rows;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('walking mushroom sheet: $_mode', () async {
    final l = FontLoader('Inter');
    final f = File('/usr/share/fonts/opentype/inter/Inter-Bold.otf');
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
    await l.load();
    await GpuRenderer.prepare();
    final r = GpuRenderer();
    final look = FacetLook.ps1;
    final rows = _rows();
    final across = rows.fold(0, (a, r) => math.max(a, r.$2.length));
    final left = rows.any((r) => r.$1.isNotEmpty) ? _left : _gap;
    final w = left + across * (_tile + _gap) + _gap;
    final ht = _top + rows.length * (_tile + _labelH * 2 + _gap) + _gap;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec)
      ..drawRect(
        ui.Rect.fromLTWH(0, 0, w.toDouble(), ht.toDouble()),
        ui.Paint()..color = const ui.Color(0xFF1C1F24),
      );
    _text(
      canvas,
      'Walking mushroom: $_mode (read back from each exported .glb)',
      0,
      14,
      w.toDouble(),
      20,
    );
    for (final (row, (label, tiles)) in rows.indexed) {
      final y = (_top + row * (_tile + _labelH * 2 + _gap)).toDouble();
      if (label.isNotEmpty) {
        _text(canvas, label, 4, y + _tile / 2 - 16, left - 8.0, 15);
      }
      for (final (k, (name, d, move, at)) in tiles.indexed) {
        final glb = monsterGlbVariantsJob((d.toJson(), look.index, false));
        final loaded = await loadGltfModel(glb, name: 'm');
        final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90)
          ..root.add(loaded.node);
        final (lo, hi) = _box(glb);
        if (move != null) {
          final clip = loaded.animations[move]!..loop = false;
          clip.apply(clip.duration * at);
        }
        final e = hi - lo;
        final room = move == null ? 1.0 : 1.35;
        final size = math.max(e.y, math.max(e.x, e.z) * 0.9) * room;
        final mid = (lo + hi) * 0.5;
        if (move == 'dodge') mid.x += e.x * 0.15;
        const fov = 24.0;
        final cam = _mode == 'shots'
            ? monsterShots(buildMonsterModel(d, look))[name]!.camera()
            : Camera(
                yaw: _mode == 'turn'
                    ? const [0.0, 1.5708, 3.1416, -0.8][k]
                    : 0.45,
                pitch: (_mode == 'turn' && k == 3) || label == 'low'
                    ? 0.42
                    : -0.2,
                fov: fov,
              );
        if (_mode != 'shots') {
          cam.position =
              mid -
              cam.forward * (size * 0.62 / math.tan(fov / 2 * math.pi / 180));
        }
        final img = await r.renderImage(
          scene,
          cam,
          GraphicsSafety.stage(look),
          width: _tile,
          height: _tile,
        );
        final x = (left + k * (_tile + _gap)).toDouble();
        canvas.drawImage(img, ui.Offset(x, y), ui.Paint());
        _text(
          canvas,
          name,
          x,
          y + _tile + 2,
          _tile.toDouble(),
          12,
          color: 0xFFE0B070,
        );
      }
    }
    final out = await rec.endRecording().toImage(w, ht);
    final png = await out.toByteData(format: ui.ImageByteFormat.png);
    Directory(_out).createSync(recursive: true);
    final file = File('$_out/mushroom_$_mode.png')
      ..writeAsBytesSync(png!.buffer.asUint8List());
    // ignore: avoid_print
    print(file.path);
  }, timeout: const Timeout(Duration(minutes: 30)));
}
