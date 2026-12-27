// Pictures of moves on the spread's characters (test/move_fit_common.dart),
// from the exported .glb read back: each case from the front, the side
// and the back, one strip a case, to look at what tool/move_fit_test.dart
// measured.
//
//   cd apps/character_creator
//   flutter test tool/move_fit_sheet_test.dart
//       --dart-define=CASES=/some/dir/worst.json   (move_fit_test's)
//       --dart-define=OUT=/some/dir/before
//   (or --dart-define=LIST=juno:mixSky:0.8,kei:sadKneel:1.1)
//
// Writes <character>_<move>_<t>.png (the whole figure three ways, then close on the spot four ways;
// CELL=300 wide each) and
// cases.json (what each strip shows). FROM=0 COUNT=40: a part of the list.
//
// FILM=juno:sadKneel:0.9-2.4 instead: that stretch of the move frame by
// frame (FPS=15) from the side (YAW=-90) with a camera that stays put, what
// is under the floor in the shade: <n>.png, to make a moving picture of.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test/move_fit_common.dart';

const _out = String.fromEnvironment('OUT', defaultValue: 'build/move_fit');
const _cases = String.fromEnvironment('CASES');
const _list = String.fromEnvironment('LIST');
const _from = int.fromEnvironment('FROM');
const _count = int.fromEnvironment('COUNT', defaultValue: 40);
const _cell = int.fromEnvironment('CELL', defaultValue: 300);
const _film = String.fromEnvironment('FILM');
const _fps = int.fromEnvironment('FPS', defaultValue: 15);
const _yaw = int.fromEnvironment('YAW', defaultValue: -90);
const _bg = 0xFF3A3F47;

Mesh _disc(double r, [int n = 28]) {
  final b = MeshBuilder();
  final c = b.vertex(0, 0, 0, 0, 1, 0, 0, 0);
  for (var i = 0; i <= n; i++) {
    final a = 2 * math.pi * i / n;
    b.vertex(math.cos(a) * r, 0, -math.sin(a) * r, 0, 1, 0, 0, 0);
  }
  for (var i = 0; i < n; i++) {
    b.triangle(c, c + 2 + i, c + 1 + i);
  }
  return b.build();
}

final _r = Renderer();

Future<void> _strip(
  MoveFitExport x,
  String file,
  Vector3? at, {
  bool floor = false,
}) async {
  x.body.measure();
  final (lo, hi) = x.body.bounds;
  final whole = (lo + hi) / 2;
  final wide =
      math.max(hi.y - lo.y, math.max(hi.x - lo.x, hi.z - lo.z)) * 1.12 + 0.1;
  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec);
  final keep = <ui.Image>[];
  // (the whole figure from the front, the side and the back; then close
  // on the spot measured, from the front, both sides and the back)
  final views = <(double, bool)>[
    (0, false),
    (-math.pi / 2, false),
    (math.pi, false),
    if (at != null) ...[
      (0, true),
      (-math.pi / 2, true),
      (math.pi / 2, true),
      (math.pi, true),
    ],
  ];
  for (final (i, (yaw, close)) in views.indexed) {
    // (Under the floor: looked at along the floor itself, so the floor is
    // the line across the middle and what is under it is in the shade.)
    final level = close && floor;
    final target = level
        ? Vector3(at!.x, 0, at.z)
        : close
        ? at!
        : whole;
    final span = close ? 0.5 * x.size : wide;
    final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90)
      ..root.add(
        Node(
          mesh: _disc(1.6),
          material: Surface(color: 0xFF5A6070, lit: false),
          position: Vector3(target.x, -0.003, target.z),
          layer: -1,
        ),
      )
      ..root.add(x.model.node);
    const fov = 26.0;
    final cam = Camera(yaw: yaw, pitch: level ? 0 : -0.12, fov: fov);
    cam.position =
        target - cam.forward * (span / 2 / math.tan(fov / 2 * math.pi / 180));
    final pr = ui.PictureRecorder();
    _r.paint(
      ui.Canvas(pr),
      ui.Size(_cell * 1.0, _cell * 1.0),
      scene,
      cam,
      FacetLook.ps1.render.copyWith(fog: false),
    );
    final pic = pr.endRecording();
    final img = await pic.toImage(_cell, _cell);
    pic.dispose();
    keep.add(img);
    canvas.drawImage(img, ui.Offset(i * _cell * 1.0, 0), ui.Paint());
    if (level) {
      canvas.drawRect(
        ui.Rect.fromLTWH(i * _cell * 1.0, _cell / 2, _cell * 1.0, _cell / 2),
        ui.Paint()..color = const ui.Color(0x99000000),
      );
    }
    scene.root.children.remove(x.model.node);
  }
  final strip = await rec.endRecording().toImage(_cell * views.length, _cell);
  final bytes = await strip.toByteData(format: ui.ImageByteFormat.png);
  File(file).writeAsBytesSync(bytes!.buffer.asUint8List());
  strip.dispose();
  for (final i in keep) {
    i.dispose();
  }
  _r.clearCache();
}

/// The figure as it is posed now, from a camera that stays put ([tall]
/// metres of height shown, the floor a sixth up), to [file].
Future<void> _frame(MoveFitExport x, String file, double tall) async {
  updateSkins(x.model.node);
  const fov = 8.0;
  final cam = Camera(yaw: _yaw * math.pi / 180, pitch: 0, fov: fov);
  cam.position =
      Vector3(0, tall / 3, 0) -
      cam.forward * (tall / 2 / math.tan(fov / 2 * math.pi / 180));
  final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90)
    ..root.add(x.model.node);
  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec);
  _r.paint(
    canvas,
    ui.Size(_cell * 1.0, _cell * 1.0),
    scene,
    cam,
    FacetLook.ps1.render.copyWith(fog: false),
  );
  canvas.drawRect(
    ui.Rect.fromLTRB(0, _cell * 5 / 6, _cell * 1.0, _cell * 1.0),
    ui.Paint()..color = const ui.Color(0xAA000000),
  );
  final img = await rec.endRecording().toImage(_cell, _cell);
  final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
  File(file).writeAsBytesSync(bytes!.buffer.asUint8List());
  img.dispose();
  scene.root.children.remove(x.model.node);
  _r.clearCache();
}

Future<void> _filmOf(String what) async {
  final [name, id, span] = what.split(':');
  final [from, to] = [for (final v in span.split('-')) double.parse(v)];
  Directory(_out).createSync(recursive: true);
  final x = await MoveFitExport.of(
    moveFitSpread.firstWhere((c) => c.$1 == name).$2,
    cache: _cached(name),
  );
  x.pose('idle');
  x.body.measure();
  final (lo, hi) = x.body.bounds;
  for (var i = 0; from + i / _fps <= to + 1e-6; i++) {
    x.pose(id, from + i / _fps);
    final n = i.toString().padLeft(3, '0');
    await _frame(x, '$_out/$n.png', (hi.y - lo.y) * 1.35);
  }
}

/// CACHE=dir: the exports are kept there (`name.glb`) and read back the
/// next time; empty it when a design, a move or the exporter changes.
const _glbCache = String.fromEnvironment('CACHE');
File? _cached(String name) {
  if (_glbCache.isEmpty) return null;
  Directory(_glbCache).createSync(recursive: true);
  return File('$_glbCache/$name.glb');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('move fit pictures', () async {
    if (_film.isNotEmpty) return _filmOf(_film);
    final cases = <Map<String, Object?>>[
      if (_cases.isNotEmpty)
        ...(jsonDecode(File(_cases).readAsStringSync()) as List)
            .cast<Map<String, Object?>>()
            .skip(_from)
            .take(_count),
      if (_list.isNotEmpty)
        for (final c in _list.split(','))
          {
            'character': c.split(':')[0],
            'move': c.split(':')[1],
            't': double.parse(c.split(':')[2]),
          },
    ];
    Directory(_out).createSync(recursive: true);
    final done = <Map<String, Object?>>[];
    for (final name in {for (final c in cases) c['character'] as String}) {
      final x = await MoveFitExport.of(
        moveFitSpread.firstWhere((c) => c.$1 == name).$2,
        cache: _cached(name),
      );
      for (final c in cases.where((c) => c['character'] == name)) {
        final t = (c['t'] as num).toDouble();
        final id = c['move'] as String;
        x.pose(id, t);
        final file = '${name}_${id}_${t.toStringAsFixed(2)}.png';
        final at = c['at'] as List?;
        await _strip(
          x,
          '$_out/$file',
          at == null
              ? null
              : Vector3(
                  (at[0] as num).toDouble(),
                  (at[1] as num).toDouble(),
                  (at[2] as num).toDouble(),
                ),
          floor: c['kind'] == 'floor',
        );
        done.add({...c, 'file': file});
      }
    }
    File('$_out/cases.json')
        .writeAsStringSync(const JsonEncoder.withIndent(' ').convert(done));
  }, timeout: const Timeout(Duration(minutes: 60)));
}
