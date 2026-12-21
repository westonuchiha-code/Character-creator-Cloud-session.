// Review sheets for the scorpion / crab, every picture read back from the
// monster's exported .glb:
//   MODE=parts    each slot's options in a row (on a scorpion, and the
//                 crab-shell rows on a crab), so every option is seen
//   MODE=presets  the ready-made scorpions, crabs and mixes
//   MODE=random   random mixes (MonsterKit.shuffle)
//   MODE=moves    a few builds posed in every move, from the .glb's clips
//   MODE=spiral   spiral shells from four sides
//   MODE=shots    the creator's camera shots of a few builds
//   MODE=close    a few builds big (TILE=440)
//
//   flutter test tool/scorpion_crab_sheet_test.dart --enable-impeller \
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
  'body',
  'claws',
  'tail',
  'legs',
  'face',
  'top',
  'back',
  'moves',
];

MonsterDesign _with(MonsterDesign d, String slot, String o) =>
    MonsterKit.repair(d.copyWith(parts: {...d.parts, slot: o}));

List<_Row> _rows() {
  final t = scorpionCrabType;
  final start = MonsterKit.repair(t.start);
  final crab = MonsterKit.repair(
    t.presets.firstWhere((p) => p.name == 'Red Rock Crab'),
  );
  switch (_mode) {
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
    case 'close':
      // A few builds big (TILE=420).
      return [
        (
          '',
          [
            ('Scorpion', start, null, 0.0),
            for (final n in const [
              'Red Rock Crab',
              'Hermit Crab',
              'Horseshoe Crab',
            ])
              (
                n,
                MonsterKit.repair(t.presets.firstWhere((p) => p.name == n)),
                null,
                0.0,
              ),
          ],
        ),
      ];
    case 'spiral':
      // Spiral shells from four sides: the presets, the mixes that had
      // one, and every shell under one at the back slider's ends.
      final list = [
        for (final n in const ['Hermit Crab', 'Hermit Stinger'])
          MonsterKit.repair(t.presets.firstWhere((p) => p.name == n)),
        for (final seed in const [1009, 1011, 1022, 1027])
          MonsterKit.shuffle(start, null, seed).copyWith(name: 'Mix $seed'),
        for (final o in t.slot('shell')!.options)
          for (final b in const [0.5, 1.6])
            MonsterKit.repair(
              _with(crab, 'back', 'spiral').copyWith(
                name: '${o.label}, back $b',
                parts: {..._with(crab, 'back', 'spiral').parts, 'shell': o.id},
                sizes: {...crab.sizes, 'back': b},
              ),
            ),
      ];
      return [
        for (final d in list)
          (d.name, [for (var k = 0; k < 4; k++) ('', d, null, 0.0)]),
      ];
    case 'shots':
      // The creator's camera shots (monsterShots), one per tile.
      return [
        for (final n in const [
          'Emperor Scorpion',
          'Red Rock Crab',
          'Hermit Crab',
          'Tailless Whip',
        ])
          (
            n,
            [
              for (final v in _shotNames)
                (
                  v,
                  MonsterKit.repair(t.presets.firstWhere((p) => p.name == n)),
                  null,
                  0.0,
                ),
            ],
          ),
      ];
    case 'moves':
      final names = [
        'Emperor Scorpion',
        'Red Rock Crab',
        'Hermit Stinger',
        'Horseshoe Crab',
        'Fiddler Crab',
      ];
      final picks = [
        for (final n in names)
          MonsterKit.repair(t.presets.firstWhere((p) => p.name == n)),
      ];
      return [
        for (final m in scorpionCrabMoves)
          (
            m.id,
            [for (final d in picks) (d.name, d, m.id, m.loop ? 0.3 : 0.45)],
          ),
      ];
    default:
      final rows = <_Row>[];
      for (final s in t.slots) {
        final base = switch (s.id) {
          'clawHold' || 'eyes' || 'feelers' || 'stance' => crab,
          _ => start,
        };
        rows.add((
          '${s.label}${identical(base, crab) ? ' (on a crab)' : ''}',
          [
            for (final o in s.options)
              (o.label, _with(base, s.id, o.id), null, 0.0),
          ],
        ));
      }
      // The shells and backs again on a crab build.
      for (final id in const ['shell', 'back', 'claws', 'tail']) {
        final s = t.slot(id)!;
        rows.add((
          '${s.label} (on a crab)',
          [
            for (final o in s.options)
              (o.label, _with(crab, id, o.id), null, 0.0),
          ],
        ));
      }
      return rows;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('scorpion / crab sheet: $_mode', () async {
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
      'Scorpion / crab: $_mode (read back from each exported .glb)',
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
        final size = math.max(e.y, math.max(e.x, e.z) * 0.8) * room;
        final mid = (lo + hi) * 0.5;
        if (move == 'dodge') mid.x += e.x * 0.15;
        const fov = 24.0;
        final cam = _mode == 'shots'
            ? monsterShots(buildMonsterModel(d, look))[name]!.camera()
            : Camera(
                yaw: _mode == 'spiral'
                    ? const [0.55, 1.5708, 3.1416, -0.9][k]
                    : 0.55,
                pitch: _mode == 'spiral' && k == 1 ? -0.05 : -0.42,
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
    final file = File('$_out/scorpion_crab_$_mode.png')
      ..writeAsBytesSync(png!.buffer.asUint8List());
    // ignore: avoid_print
    print(file.path);
  }, timeout: const Timeout(Duration(minutes: 30)));
}
