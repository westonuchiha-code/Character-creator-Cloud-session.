// Paintbrush move sheets and GIFs, every picture from the exported files
// on the GPU renderer: a character's exported .glb playing its brush
// clips with the brush's own .glb on its grip_R, and the paint laid
// where each clip's `paint` extras say (the marks pack's own masks,
// tinted with the brush's paint), on a wall or the ground put where the
// marks are.
//
//   cd apps/character_creator && flutter test tool/brush_moves_sheet_test.dart
//     --enable-impeller --enable-flutter-gpu
//     --dart-define=OUT=/some/dir
//     --dart-define=MOVES=brushStroke,brushDab     (default: every one)
//     --dart-define=BASES=1,7                      (default: every base)
//     --dart-define=GIF=true    (GIFs of two bases, not the sheets)
//     --dart-define=TIMES=0.1,0.2,0.3 --dart-define=FRONT=true  (a closer look)
//
// Writes brush_move_<id>.png: a row a base, the move through its frames
// with a brush of each size that plays it. With GIF: brush_<id>.gif.
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:character_creator/src/moves/moves_brush.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Action;

import '../test/brush_common.dart';
import '../test/equip_fit_common.dart' show equipBases;

const _out = String.fromEnvironment('OUT', defaultValue: 'build/paintbrush');
const _moves = String.fromEnvironment('MOVES');
const _bases = String.fromEnvironment('BASES');
const _gif = bool.fromEnvironment('GIF');

/// The moments shown, in place of each move's own (seconds, with commas),
/// and from the front in place of from behind the shoulder.
const _times = String.fromEnvironment('TIMES');
const _front = bool.fromEnvironment('FRONT');

/// Only the brushes of the kit whose name has this in it.
const _only = String.fromEnvironment('BRUSH');
const _bg = 0xFF3A3F47, _paper = 0xFF1C1F24, _wall = 0xFFD9D4C8;

GpuRenderer? _g;

TextPainter _text(String s, double size, double width) => TextPainter(
  text: TextSpan(
    text: s,
    style: TextStyle(
      fontFamily: 'Sheet',
      fontSize: size,
      color: const Color(0xFFF2F2F4),
    ),
  ),
  textDirection: TextDirection.ltr,
)..layout(maxWidth: width);

Vector3 _v3(Object? o) {
  final l = (o! as List).cast<num>();
  return Vector3(l[0].toDouble(), l[1].toDouble(), l[2].toDouble());
}

Mesh _quad(List<Vector3> p, List<double> uv) => Mesh(
  positions: Float32List.fromList([
    for (final v in p) ...[v.x, v.y, v.z],
  ]),
  normals: Float32List.fromList([
    for (var i = 0; i < 4; i++) ...[0, 0, -1],
  ]),
  uvs: Float32List.fromList(uv),
  indices: Uint32List.fromList([0, 1, 2, 0, 2, 3]),
);

/// The paint a brush is loaded with, as a tint for its marks.
PaintTint _tint(BrushInfo info) => switch (info.load) {
  'rainbow' => PaintTint.rainbow,
  'twoTone' => PaintTint.twoTone(info.colours[0], info.colours[1]),
  'none' => PaintTint.solid(0xFF2A2A30),
  _ => PaintTint.solid(info.colours.first),
};

final _markImages = <String, ui.Image>{};

/// Mark [id] in [tint], as a picture.
Future<ui.Image> _markImage(String id, PaintTint tint, String key) async {
  final m = paintMark(id)!;
  return _markImages['$id/$key'] ??= await imageFromArgb(
    tintPaintMark(m, tint),
    m.width,
    m.height,
  );
}

/// The paint of clip [id] of [x] as it is at [t]: each mark laid where
/// the clip's extras say, a stroke as far as the tip has come.
Future<List<Node>> _paint(BrushExport x, String id, double t) async {
  final marks = ((x.clipExtras[id]!['paint']! as Map)['marks']! as List)
      .cast<Map>();
  final heads = brushStrokes[x.info.stroke]!;
  final tint = _tint(x.info);
  final key = '${x.info.load}${x.info.colours}';
  final out = <Node>[];
  for (final m in marks) {
    final kind = m['kind'] as String;
    final surface = m['surface'] as String;
    final width = (m['width'] as num).toDouble();
    final mark = paintMark(heads[kind]!.first)!;
    final img = await _markImage(mark.id, tint, key);
    final surf = Surface(
      texture: img,
      lit: false,
      fogged: false,
      doubleSided: true,
    );
    // (a mark in the air is laid on a sheet through its path, facing the
    // character)
    final n = m['normal'] == null ? Vector3(0, 0, -1) : _v3(m['normal']);
    final tall = width / mark.breadth;
    final wide = tall * mark.width / mark.height;
    if (kind == 'stroke') {
      final from = (m['from'] as num).toDouble(),
          to = (m['to'] as num).toDouble();
      if (t < from) continue;
      final a = _v3(m['start']), b = _v3(m['end']);
      final path = (m['path']! as List).cast<List>();
      // (as far as the tip has come along it)
      var now = b;
      if (t < to) {
        for (final p in path) {
          if ((p[0] as num) <= t + 1e-6) now = _v3(p.sublist(1));
        }
      }
      final along = (b - a).normalized();
      final done = ((now - a).dot(along) / (b - a).length).clamp(0.02, 1.0);
      var side = n.cross(along);
      if (surface == 'air') side = Vector3(0, 1, 0).cross(along).cross(along);
      side.normalize();
      final (u0, v0) = mark.start;
      final u1 = mark.end.$1;
      final perU = (b - a).length / (u1 - u0);
      final uNow = u0 + (u1 - u0) * done + (done >= 1 ? 1 - u1 : 0.02);
      Vector3 at(double u, double v) =>
          a + along * ((u - u0) * perU) + side * ((v - v0) * tall) + n * 0.004;
      out.add(
        Node(
          mesh: _quad(
            [at(0, 0), at(uNow, 0), at(uNow, 1), at(0, 1)],
            [0, 0, uNow, 0, uNow, 1, 0, 1],
          ),
          material: surf,
        ),
      );
    } else {
      if (t < (m['t'] as num)) continue;
      if (surface == 'air') continue;
      final c = _v3(m['point']) + n * 0.004;
      final right = surface == 'ground' ? Vector3(1, 0, 0) : Vector3(-1, 0, 0);
      final up = surface == 'ground' ? Vector3(0, 0, 1) : Vector3(0, -1, 0);
      final k = kind == 'splatter' ? 2.2 : 1.0;
      final (cu, cv) = mark.start;
      Vector3 at(double u, double v) =>
          c + right * ((u - cu) * wide * k) + up * ((v - cv) * tall * k);
      out.add(
        Node(
          mesh: _quad(
            [at(0, 0), at(1, 0), at(1, 1), at(0, 1)],
            [0, 0, 1, 0, 1, 1, 0, 1],
          ),
          material: surf,
        ),
      );
    }
  }
  return out;
}

/// The wall the clip's wall marks are on (none: no wall mark), a little
/// behind them.
Node? _wallFor(BrushExport x, String id) {
  final marks = ((x.clipExtras[id]!['paint']! as Map)['marks']! as List)
      .cast<Map>();
  for (final m in marks) {
    if (m['surface'] != 'wall') continue;
    final p = _v3(m['start'] ?? m['point']);
    final h = x.spec.height;
    Vector3 at(double u, double v) =>
        Vector3((u - 0.5) * 2.6 * h, v * 1.45 * h, p.z + 0.006);
    return Node(
      mesh: _quad(
        [at(0, 0), at(1, 0), at(1, 1), at(0, 1)],
        [0, 0, 1, 0, 1, 1, 0, 1],
      ),
      material: Surface(color: _wall, lit: false, doubleSided: true),
    );
  }
  return null;
}

/// [x] at [t] of clip [id], with its paint, seen from behind its right
/// shoulder, or from the front when it paints no wall ([side]: from its
/// right side).
Future<ui.Image> _shot(
  BrushExport x,
  String id,
  double t,
  int w,
  int h, {
  bool side = false,
}) async {
  x.pose(id, t);
  updateSkins(x.model.node);
  final scene = Scene(sky: _bg)..root.add(x.model.node);
  final wall = _wallFor(x, id);
  // (from the front the wall would hide the figure)
  if (wall != null && (side || !_front)) scene.root.add(wall);
  final paint = await _paint(x, id, t);
  for (final p in paint) {
    scene.root.add(p);
  }
  final tall = x.spec.height;
  final staff = x.info.size == BrushSize.staff;
  const fov = 24.0;
  final cam = Camera(
    yaw: side
        ? -math.pi / 2 - 0.12
        : _front || wall == null
        ? -0.5
        : math.pi + 0.72,
    pitch: -0.14,
    fov: fov,
    near: 0.05,
  );
  final span = tall * (staff ? 2.1 : 1.5);
  final target = Vector3(0, tall * (staff ? 0.6 : 0.56), tall * 0.28);
  cam.position =
      target - cam.forward * (span / 2 / math.tan(fov / 2 * math.pi / 180));
  final img = await _g!.renderImage(
    scene,
    cam,
    FacetLook.ps1.render.copyWith(fog: false),
    width: w,
    height: h,
  );
  scene.root.children.remove(x.model.node);
  return img;
}

/// The moments of [id] a sheet shows: before the paint, at its start,
/// half way, at its end, after.
List<double> _moments(String id) {
  if (_times.isNotEmpty) {
    return [for (final t in _times.split(',')) double.parse(t)];
  }
  final use = brushPaint[id]!;
  final a = use.marks.first.from, b = use.marks.last.to;
  if (b - a < 0.08) return [a - 0.26, a - 0.1, a, a + 0.1, a + 0.3];
  return [a - 0.12, a, (a + b) / 2, b, b + 0.2];
}

Future<void> _save(ui.Picture pic, int w, int h, String name) async {
  final sheet = await pic.toImage(w, h);
  final png = await sheet.toByteData(format: ui.ImageByteFormat.png);
  Directory(_out).createSync(recursive: true);
  File('$_out/$name').writeAsBytesSync(png!.buffer.asUint8List());
  // ignore: avoid_print
  print('-> $_out/$name');
}

/// The brushes of the kit that play [id].
List<(String, WeaponDesign)> _brushesFor(String id) => [
  for (final b in brushKit)
    if (brushPlays(id, brushInfo(b.$2)!.size) && b.$1.contains(_only)) b,
];

Future<void> _sheet(String id, List<(String, CharacterDesign)> bases) async {
  // (a closer look is drawn twice the size)
  final big = _times.isNotEmpty;
  final cw = big ? 460 : 230, ch = big ? 600 : 300;
  const label = 34, gap = 3, head = 46;
  final brushes = _brushesFor(id);
  final times = _moments(id);
  // (each brush: its frames from behind the shoulder, then one from the
  // side at the middle of the work)
  final per = times.length + 1;
  final cols = brushes.length * per;
  final width = gap + cols * (cw + gap);
  final height = head + gap + bases.length * (ch + label + gap);
  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec)
    ..drawRect(
      ui.Rect.fromLTWH(0, 0, width + 0.0, height + 0.0),
      ui.Paint()..color = const ui.Color(_paper),
    );
  _text(
    '${moveLabel(id)}  ($id; the exported .glb, the brush\'s own .glb on '
    'grip_R, the paint where the clip\'s extras put it)',
    17,
    width - 12.0,
  ).paint(canvas, const ui.Offset(8, 6));
  for (final (r, (baseName, base)) in bases.indexed) {
    for (final (b, (brushName, brush)) in brushes.indexed) {
      final x = await exportWithBrush(base, brush);
      final paint = x.clipExtras[id]!['paint']! as Map;
      for (var c = 0; c < per; c++) {
        final side = c == per - 1;
        final t = side ? times[times.length ~/ 2] : times[c];
        final img = await _shot(x, id, t, cw * 2, ch * 2, side: side);
        final px = gap + (b * per + c) * (cw + gap) + 0.0;
        final py = head + gap + r * (ch + label + gap) + 0.0;
        canvas.drawImageRect(
          img,
          ui.Rect.fromLTWH(0, 0, cw * 2.0, ch * 2.0),
          ui.Rect.fromLTWH(px, py, cw + 0.0, ch + 0.0),
          ui.Paint()..filterQuality = ui.FilterQuality.medium,
        );
        _text(
          c == 0
              ? '$baseName, $brushName\n${t.toStringAsFixed(2)} s'
                    '${paint['fits'] == true ? '' : '  MARKED ${paint['why']}'}'
              : '${t.toStringAsFixed(2)} s${side ? ' (from the side)' : ''}',
          11.5,
          cw - 6.0,
        ).paint(canvas, ui.Offset(px + 3, py + ch + 2.0));
      }
    }
  }
  await _save(rec.endRecording(), width, height, 'brush_move_$id.png');
}

/// The move's label, without what it is played with.
String moveLabel(String id) =>
    brushMoves.firstWhere((m) => m.id == id).label.split(' (').first;

/// A GIF of [id]: two bases side by side, each with a brush that plays
/// it.
Future<void> _gifOf(String id, List<(String, CharacterDesign)> bases) async {
  const w = 300, h = 380, fps = 20;
  final brushes = _brushesFor(id);
  final cells = <BrushExport>[
    for (final (i, (_, base)) in bases.indexed)
      await exportWithBrush(base, brushes[i % brushes.length].$2),
  ];
  final d = brushMoves.firstWhere((m) => m.id == id).duration;
  final dir = Directory('$_out/frames/$id');
  if (dir.existsSync()) dir.deleteSync(recursive: true);
  dir.createSync(recursive: true);
  final n = ((d + 0.5) * fps).round();
  for (var f = 0; f < n; f++) {
    final t = math.min(f / fps, d);
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    for (final (i, x) in cells.indexed) {
      final img = await _shot(x, id, t, w, h);
      canvas.drawImage(img, ui.Offset(i * (w + 0.0), 0), ui.Paint());
    }
    final pic = await rec.endRecording().toImage(w * cells.length, h);
    final png = await pic.toByteData(format: ui.ImageByteFormat.png);
    File('${dir.path}/f${f.toString().padLeft(4, '0')}.png')
        .writeAsBytesSync(png!.buffer.asUint8List());
  }
  final gif = '$_out/brush_$id.gif';
  final res = Process.runSync('ffmpeg', [
    '-y',
    '-loglevel',
    'error',
    '-framerate',
    '$fps',
    '-i',
    '${dir.path}/f%04d.png',
    '-vf',
    'split[a][b];[a]palettegen=max_colors=128:stats_mode=diff[p];'
        '[b][p]paletteuse=dither=bayer:bayer_scale=4:diff_mode=rectangle',
    '-loop',
    '0',
    gif,
  ]);
  if (res.exitCode != 0) throw Exception('ffmpeg: ${res.stderr}');
  dir.deleteSync(recursive: true);
  // ignore: avoid_print
  print('-> $gif');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('paintbrush move sheets', () async {
    final l = FontLoader('Sheet');
    for (final f in [
      File(r'C:\Windows\Fonts\arial.ttf'),
      File('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'),
    ]) {
      if (f.existsSync()) {
        l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
        break;
      }
    }
    await l.load();
    expect(await GpuRenderer.prepare(), isTrue);
    _g = GpuRenderer();
    final ids = [
      for (final id in brushMoveIds)
        if (_moves.isEmpty || _moves.split(',').contains(id)) id,
    ];
    final bases = [
      for (final (i, b) in equipBases.indexed)
        if (_bases.isEmpty || _bases.split(',').contains('$i')) b,
    ];
    for (final id in ids) {
      if (_gif) {
        await _gifOf(
          id,
          _bases.isEmpty ? [equipBases[1], equipBases[7]] : bases,
        );
      } else {
        await _sheet(id, bases);
      }
    }
  }, timeout: Timeout.none);
}
