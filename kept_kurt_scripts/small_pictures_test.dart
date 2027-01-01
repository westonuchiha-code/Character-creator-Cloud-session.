// ignore_for_file: unused_element
// Paintbrush sheets, every picture from the exported files on the GPU
// renderer: the brushes from their own .glb (exportGearGlb) read back
// with engine3d, held brushes on a character's exported .glb (the brush
// on its grip_R), the paint marks from the marks pack's own PNGs' data.
//
//   cd apps/character_creator && flutter test tool/paintbrush_sheet_test.dart
//     --enable-impeller --enable-flutter-gpu
//     --dart-define=OUT=/some/dir
//     --dart-define=SHEET=parts,presets,held,marks   (default: all four)
//
// Writes brush_parts.png (every option of every part), brush_presets.png
// (each ready-made brush in its colourways), brush_held.png (a hand
// brush, a sword-length brush and a staff brush held, at true scale) and
// brush_marks.png (strokes, splatters and drips in a few paints).
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Action;

import '../test/equip_fit_common.dart' show equipBases;

const _out = String.fromEnvironment('OUT', defaultValue: 'build/paintbrush');
const _sheets = String.fromEnvironment(
  'SHEET',
  defaultValue: 'parts,presets,held,marks',
);
const _bg = 0xFF3A3F47, _paper = 0xFF1C1F24;

GpuRenderer? _g;
bool _old = false;
Node? _node;

TextPainter _text(
  String s,
  double size,
  double width, [
  int color = 0xFFF2F2F4,
]) => TextPainter(
  text: TextSpan(
    text: s,
    style: TextStyle(fontFamily: 'Sheet', fontSize: size, color: Color(color)),
  ),
  textDirection: TextDirection.ltr,
)..layout(maxWidth: width);

/// [d]'s exported .glb, read back.
Future<Node> _brush(WeaponDesign d) async =>
    (await loadGltfModel(exportGearGlb(d)!, name: d.type)).node;

/// A brush alone, lying across the picture (its tip to the right), seen
/// a little from above and from its tip's side: from [z0] to [z1] of it.
Future<ui.Image> _shot(
  WeaponDesign d,
  int w,
  int h, {
  double? z0,
  double? z1,
  double yaw = 0.32,
  double pitch = -0.3,
  double margin = 1.12,
  double tall = 0,
  bool flip = false,
}) async {
  final node = _old ? _node! : await _brush(d);
  final info = brushInfo(d)!;
  final lo =
      z0 ?? info.handleEnd - (info.length - (info.tip.z - info.handleEnd));
  final hi = z1 ?? info.tip.z;
  final scene = Scene(sky: _bg)..root.add(node);
  const fov = 20.0;
  // (The camera looks along -x, turned a little: z runs across.)
  // (flip: from the other side, the brush turned so its tip is still to
  // the right)
  if (flip) node.rotation = Quaternion.axisAngle(Vector3(0, 0, 1), math.pi);
  final cam = Camera(
    yaw: -math.pi / 2 + yaw,
    pitch: pitch,
    fov: fov,
    near: 0.01,
  );
  final target = Vector3(0, 0, (lo + hi) / 2);
  final across = (hi - lo) * margin;
  final up = math.max(across * h / w, tall * margin);
  cam.position =
      target - cam.forward * (up / 2 / math.tan(fov / 2 * math.pi / 180));
  if (_old) { final rec = ui.PictureRecorder(); final cv = ui.Canvas(rec); cv.scale(2); (Renderer()..keepOrder = true).draw(cv, w / 2, h / 2, scene, cam, FacetLook.ps1.render.copyWith(fog: false)); return rec.endRecording().toImage(w, h); }
  final img = await _g!.renderImage(
    scene,
    cam,
    FacetLook.ps1.render.copyWith(fog: false),
    width: w,
    height: h,
  );
  return img;
}

Future<void> _save(ui.Picture pic, int w, int h, String name) async {
  final sheet = await pic.toImage(w, h);
  final png = await sheet.toByteData(format: ui.ImageByteFormat.png);
  Directory(_out).createSync(recursive: true);
  File('$_out/$name').writeAsBytesSync(png!.buffer.asUint8List());
  // ignore: avoid_print
  print('-> $_out/$name');
}

WeaponDesign _with(
  String type,
  Map<String, String> parts, [
  Map<String, double> o = const {},
  String colourway = '',
]) => WeaponDesign(type, colourway, '', parts, o).normalized;

/// Every option of every part: a row a part, each on a plain brush.
Future<void> _parts() async {
  const cw = 250, ch = 170, label = 20, head = 30, gap = 4;
  final rows = <(String, List<(String, WeaponDesign, bool)>)>[
    (
      'Bristles (each with a dipped tip)',
      [
        for (final p in weaponPartsOf(WeaponSlot.bristles))
          (p.label, _with('flatBrush', {'bristles': p.id}), true),
      ],
    ),
    (
      'Paint: clean, dipped, two tones, rainbow; then runs and drops',
      [
        for (final p in weaponPartsOf(WeaponSlot.paint))
          (
            p.label,
            _with(
              'flatBrush',
              {'paint': p.id, 'bristles': 'filbert'},
              {'bristles.size': 1.6, 'paint.amount': 0.6},
            ),
            true,
          ),
        (
          'Rainbow, 5 runs, 3 drops',
          _with(
            'flatBrush',
            {'paint': 'rainbow', 'bristles': 'round'},
            {
              'bristles.size': 1.8,
              'paint.amount': 0.6,
              'paint.runs': 5,
              'paint.drops': 3,
            },
          ),
          true,
        ),
        (
          'Two tones on a block',
          _with(
            'flatBrush',
            {'paint': 'twoTone', 'bristles': 'block'},
            {'paint.amount': 0.7, 'paint.runs': 4, 'paint.drops': 2},
            'arcade',
          ),
          true,
        ),
      ],
    ),
    (
      'Ferrules (on a flat and on a round head)',
      [
        for (final p in weaponPartsOf(WeaponSlot.ferrule)) ...[
          ('${p.label}, flat', _with('flatBrush', {'ferrule': p.id}), true),
          (
            '${p.label}, round',
            _with(
              'flatBrush',
              {'ferrule': p.id, 'bristles': 'round'},
              {'bristles.size': 1.5},
              'lagoon',
            ),
            true,
          ),
        ],
      ],
    ),
    (
      'Handles',
      [
        for (final p in weaponPartsOf(WeaponSlot.handle))
          (
            p.label,
            _with(
              'flatBrush',
              {'handle': p.id, 'bristles': 'round'},
              {'handle.length': 0.3, 'handle.thick': 0.013},
              p.id == 'glass' ? 'bubblegum' : '',
            ),
            false,
          ),
        for (final (i, m) in const ['Waves', 'Ribbon', 'Lattice'].indexed)
          (
            'Carved: $m',
            _with(
              'flatBrush',
              {'handle': 'carved', 'bristles': 'round'},
              {
                'handle.length': 0.3,
                'handle.thick': 0.013,
                'handle.motif': i + 1.0,
              },
              const ['arcade', 'lagoon', 'bubblegum'][i],
            ),
            false,
          ),
      ],
    ),
    (
      'Ends',
      [
        for (final p in weaponPartsOf(WeaponSlot.handleEnd))
          (
            'End: ${p.label}',
            _with('flatBrush', {'handleEnd': p.id}, {}, 'bubblegum'),
            false,
          ),
      ],
    ),
    (
      'Faces and charms',
      [
        for (final p in weaponPartsOf(WeaponSlot.brushFace))
          if (p.id != 'none')
            (
              'Face: ${p.label}',
              _with(
                'flatBrush',
                {'brushFace': p.id, 'bristles': 'block'},
                {},
                'lagoon',
              ),
              true,
            ),
        for (final p in weaponPartsOf(WeaponSlot.charm))
          if (p.id != 'none')
            (
              'Charm: ${p.label}',
              _with('flatBrush', {'charm': p.id}, {}, 'arcade'),
              true,
            ),
      ],
    ),
  ];
  const most = 6;
  // (A row of whole brushes: half as many, each twice as wide.)
  int rowCols(List<(String, WeaponDesign, bool)> cells) =>
      cells.every((c) => !c.$3) ? most ~/ 2 : most;
  var height = gap;
  for (final (_, cells) in rows) {
    final cols = rowCols(cells);
    height += head + ((cells.length + cols - 1) ~/ cols) * (ch + label + gap);
  }
  final width = gap + most * (cw + gap);
  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec)
    ..drawRect(
      ui.Rect.fromLTWH(0, 0, width + 0.0, height + 0.0),
      ui.Paint()..color = const ui.Color(_paper),
    );
  var y = gap + 0.0;
  for (final (title, cells) in rows) {
    _text(title, 17, width - 12.0).paint(canvas, ui.Offset(8, y + 5));
    y += head;
    final cols = rowCols(cells);
    for (final (i, (name, d, close)) in cells.indexed) {
      final x = gap + (i % cols) * (width - gap) / cols;
      final yy = y + (i ~/ cols) * (ch + label + gap);
      final info = brushInfo(d)!;
      // (Close: the head and ferrule; else the whole brush.)
      final wide = !close;
      final w = wide ? cw * 2 + gap : cw;
      final img = close
          ? await _shot(
              d,
              w * 2,
              ch * 2,
              z0: info.root.z - (info.tip.z - info.root.z) * 0.9,
              z1: info.tip.z,
              tall: info.headWidth * 1.15,
              flip: name.startsWith('Face') || name.contains('Flower'),
            )
          : await _shot(
              d,
              w * 2,
              ch * 2,
              z0: info.handleEnd - 0.05,
              margin: 1.16,
            );
      canvas.drawImageRect(
        img,
        ui.Rect.fromLTWH(0, 0, w * 2.0, ch * 2.0),
        ui.Rect.fromLTWH(x, yy, w + 0.0, ch + 0.0),
        ui.Paint()..filterQuality = ui.FilterQuality.medium,
      );
      _text(name, 12, cw - 6.0).paint(canvas, ui.Offset(x + 3, yy + ch + 2.0));
    }
    y += ((cells.length + cols - 1) ~/ cols) * (ch + label + gap);
  }
  await _save(rec.endRecording(), width, height, 'brush_parts.png');
}

/// Each ready-made brush, a row, in each of its colourways.
Future<void> _presets() async {
  const cw = 420, ch = 130, label = 18, gap = 4, head = 30;
  final types = weaponTypesOf(WeaponKind.brush);
  final cols = types.map((t) => t.colourways.length).reduce(math.max);
  final width = gap + cols * (cw + gap);
  final height = head + gap + types.length * (ch + label + gap);
  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec)
    ..drawRect(
      ui.Rect.fromLTWH(0, 0, width + 0.0, height + 0.0),
      ui.Paint()..color = const ui.Color(_paper),
    );
  _text(
    'Ready-made brushes in their colourways (each drawn to fit its cell: '
    'see the held sheet for their sizes)',
    17,
    width - 12.0,
  ).paint(canvas, const ui.Offset(8, 6));
  for (final (r, t) in types.indexed) {
    for (final (c, cway) in t.colourways.indexed) {
      final d = WeaponDesign(t.id, cway.id);
      final info = brushInfo(d)!;
      final img = await _shot(
        d,
        cw * 2,
        ch * 2,
        z0: info.handleEnd - (info.length - (info.tip.z - info.handleEnd)),
        tall: info.headWidth * 1.3,
        margin: 1.3,
      );
      final x = gap + c * (cw + gap) + 0.0;
      final y = head + gap + r * (ch + label + gap) + 0.0;
      canvas.drawImageRect(
        img,
        ui.Rect.fromLTWH(0, 0, cw * 2.0, ch * 2.0),
        ui.Rect.fromLTWH(x, y, cw + 0.0, ch + 0.0),
        ui.Paint()..filterQuality = ui.FilterQuality.medium,
      );
      _text(
        '${t.label}: ${cway.label}  (${(info.length * 100).round()} cm, '
        '${info.size.name})',
        12,
        cw - 6.0,
      ).paint(canvas, ui.Offset(x + 3, y + ch + 1.0));
    }
  }
  await _save(rec.endRecording(), width, height, 'brush_presets.png');
}

/// A character's exported .glb holding each of [brushes] (its own .glb
/// on grip_R, scaled as a game scales it), in a sword move's pose, at
/// true scale: every cell the same metres a pixel.
Future<void> _held() async {
  const cw = 340, ch = 520, label = 48, gap = 4, head = 30;
  final brushes = <(String, WeaponDesign, String, double)>[
    (
      'Hand brush, held like a dagger',
      const WeaponDesign('flatBrush'),
      'swordStance',
      0.4,
    ),
    ('Sword-length brush', const WeaponDesign('inkBrush'), 'swordStance', 0.4),
    (
      'Glass quill (sword-length)',
      const WeaponDesign('glassQuill'),
      'attack',
      0.3,
    ),
    ('Giant staff brush', const WeaponDesign('giantBrush'), 'swordStance', 0.4),
    ('House brush', const WeaponDesign('houseBrush'), 'swordStance', 0.4),
    ('Mop staff', const WeaponDesign('mopStaff'), 'swordStance', 0.4),
  ];
  final bases = [equipBases[1], equipBases[7]];
  final width = gap + brushes.length * (cw + gap);
  final height = head + gap + bases.length * (ch + label + gap);
  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec)
    ..drawRect(
      ui.Rect.fromLTWH(0, 0, width + 0.0, height + 0.0),
      ui.Paint()..color = const ui.Color(_paper),
    );
  _text(
    'Held, at true scale (the character\'s exported .glb, the brush\'s own '
    '.glb on its grip_R)',
    17,
    width - 12.0,
  ).paint(canvas, const ui.Offset(8, 6));
  for (final (r, (baseName, base)) in bases.indexed) {
    for (final (c, (name, d, move, at)) in brushes.indexed) {
      final design = base.withWeapon(WeaponCarry.rightHand, d);
      final job = (design.toJson(), FacetLook.ps1.index);
      final spec = buildModelJob(job).spec;
      final loaded = await loadGltfModel(facetGlbJob(job), name: 'figure');
      final grip = loaded.node.find('grip_R');
      expect(grip, isNotNull, reason: 'grip_R in the export');
      final brush = await _brush(d);
      brush.scale = Vector3.all(weaponScale(spec));
      grip!.children.add(brush);
      final clip = loaded.animations[move] ?? loaded.animations.values.first;
      clip.apply(math.min(at, clip.duration - 1e-4));
      updateSkins(loaded.node);
      final scene = Scene(sky: _bg)..root.add(loaded.node);
      // (2.9 m of height in every cell: a staff brush fits.)
      const span = 2.5, fov = 22.0;
      final cam = Camera(yaw: -0.75, pitch: -0.06, fov: fov, near: 0.05);
      final target = Vector3(0, span * 0.46, 0.15);
      cam.position =
          target - cam.forward * (span / 2 / math.tan(fov / 2 * math.pi / 180));
      final img = await _g!.renderImage(
        scene,
        cam,
        FacetLook.ps1.render.copyWith(fog: false),
        width: cw * 2,
        height: ch * 2,
      );
      final x = gap + c * (cw + gap) + 0.0;
      final y = head + gap + r * (ch + label + gap) + 0.0;
      canvas.drawImageRect(
        img,
        ui.Rect.fromLTWH(0, 0, cw * 2.0, ch * 2.0),
        ui.Rect.fromLTWH(x, y, cw + 0.0, ch + 0.0),
        ui.Paint()..filterQuality = ui.FilterQuality.medium,
      );
      final info = brushInfo(d)!;
      _text(
        '$name\n$baseName, ${(info.length * 100).round()} cm, grip '
        '${(info.gripRadius * 2000).round()} mm thick, "$move"',
        12,
        cw - 6.0,
      ).paint(canvas, ui.Offset(x + 3, y + ch + 2.0));
    }
  }
  await _save(rec.endRecording(), width, height, 'brush_held.png');
}

/// The marks: strokes, dabs, splatters and drips, each in a paint.
Future<void> _marks() async {
  const gap = 10, head = 30, label = 16;
  final tints = <PaintTint>[
    PaintTint.solid(0xFFE8334A),
    PaintTint.solid(0xFF2F7BF0),
    PaintTint.rainbow,
    PaintTint.gold,
    PaintTint.solid(0xFF1B1A22),
    PaintTint.twoTone(0xFFFF4FD8, 0xFF38E8FF),
    PaintTint.solid(0xFF3CCB5A),
  ];
  const width = 1500;
  // (Laid out in rows by kind, as many to a row as fit.)
  final rows = <List<PaintMark>>[];
  for (final kind in PaintMarkKind.values) {
    var row = <PaintMark>[];
    var x = gap;
    for (final m in paintMarks.where((m) => m.kind == kind)) {
      if (x + m.width + gap > width && row.isNotEmpty) {
        rows.add(row);
        row = [];
        x = gap;
      }
      row.add(m);
      x += m.width + gap;
    }
    if (row.isNotEmpty) rows.add(row);
  }
  var height = head + gap;
  for (final r in rows) {
    height += r.map((m) => m.height).reduce(math.max) + label + gap;
  }
  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec)
    ..drawRect(
      ui.Rect.fromLTWH(0, 0, width + 0.0, height + 0.0),
      ui.Paint()..color = const ui.Color(0xFFD9D4C8),
    );
  _text(
    'Paint marks (each a mask that takes any paint: here solid colours, '
    'the rainbow and gold ramps, two tones)',
    17,
    width - 12.0,
    0xFF1C1F24,
  ).paint(canvas, const ui.Offset(8, 6));
  var y = head + gap + 0.0;
  var n = 0;
  for (final r in rows) {
    var x = gap + 0.0;
    final rh = r.map((m) => m.height).reduce(math.max);
    for (final m in r) {
      final tint = tints[n++ % tints.length];
      final img = await imageFromArgb(
        tintPaintMark(m, tint),
        m.width,
        m.height,
      );
      canvas.drawImage(img, ui.Offset(x, y + (rh - m.height) / 2), ui.Paint());
      _text(
        '${m.id} (${m.kind.name})',
        11,
        m.width + 0.0,
        0xFF1C1F24,
      ).paint(canvas, ui.Offset(x, y + rh + 1.0));
      x += m.width + gap;
    }
    y += rh + label + gap;
  }
  await _save(rec.endRecording(), width, height, 'brush_marks.png');
}


Future<void> _grid(String name, List<(String, WeaponDesign, bool)> rows, List<(double,double,bool)> views, int cw, int ch) async {
  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec)..drawRect(ui.Rect.fromLTWH(0,0, cw*views.length+0.0, (ch+18.0)*rows.length), ui.Paint()..color = const ui.Color(_paper));
  for (final (r,(label,d,close)) in rows.indexed) {
    final info = brushInfo(d)!;
    for (final (c,(yaw,pitch,flip)) in views.indexed) {
      final fl = info.root.z;
      final half = close ? info.headWidth*0.6+0.012 : 0.0;
      final im = await _shot(d, cw*2, ch*2, yaw: yaw, pitch: pitch, flip: flip,
        z0: close ? fl-half*1.4 : null, z1: close ? fl+half*0.6 : null);
      canvas.drawImageRect(im, ui.Rect.fromLTWH(0,0,cw*2.0,ch*2.0), ui.Rect.fromLTWH(c*cw+0.0, r*(ch+18.0)+18, cw-3.0, ch-3.0), ui.Paint()..filterQuality=ui.FilterQuality.medium);
    }
    _text(label, 12, cw*views.length+0.0).paint(canvas, ui.Offset(4, r*(ch+18.0)+1));
  }
  await _save(rec.endRecording(), cw*views.length, (ch+18)*rows.length, name);
}
Future<void> _mine() async {
  const cw = 300, ch = 260;
  final rows = [
    for (final (t, hs) in const [('flatBrush', 2.0), ('mopStaff', 2.0), ('inkBrush', 0.6), ('glassQuill', 0.6), ('fanBrush', 0.6), ('houseBrush', 0.6), ('striperBrush', 0.6)]) (t, hs)];
  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec)..drawRect(ui.Rect.fromLTWH(0, 0, cw * 6.0, (ch + 18.0) * rows.length), ui.Paint()..color = const ui.Color(_paper));
  for (final (r, (t, hs)) in rows.indexed) {
    var d = WeaponDesign(t).withPart(weaponPart(WeaponSlot.brushFace, 'button')!).withPart(weaponPart(WeaponSlot.ferrule, const String.fromEnvironment('FER', defaultValue: 'clear'))!);
    final br = d.partAt(WeaponSlot.bristles)!;
    if (hs != null) d = d.withOption(WeaponSlot.bristles, br.option('size')!, hs);
    final info = brushInfo(d)!; final fl = info.root.z; final half = info.headWidth * 0.6 + 0.012;
    for (final (c, (yaw, pitch)) in const [(0.0, 0.0), (0.5, -0.4), (1.0, -0.2)].indexed) {
      final im = await _shot(d, cw * 2, ch * 2, yaw: yaw, pitch: pitch, flip: true, z0: fl - half * 1.4, z1: fl + half * 0.6);
      canvas.drawImageRect(im, ui.Rect.fromLTWH(0, 0, cw * 2.0, ch * 2.0), ui.Rect.fromLTWH(c * cw + 0.0, r * (ch + 18.0) + 18, cw - 3.0, ch - 3.0), ui.Paint()..filterQuality = ui.FilterQuality.medium);
      // The Classic renderer, which sorts: the same view, from the model.
      _node = (await instantiateWeapon(buildWeaponModel(d)!)).node; _old = true;
      final b = await _shot(d, cw * 2, ch * 2, yaw: yaw, pitch: pitch, flip: true, z0: fl - half * 1.4, z1: fl + half * 0.6); _old = false;
      canvas.drawImageRect(b, ui.Rect.fromLTWH(0, 0, cw * 2.0, ch * 2.0), ui.Rect.fromLTWH((c + 3) * cw + 0.0, r * (ch + 18.0) + 18, cw - 3.0, ch - 3.0), ui.Paint()..filterQuality = ui.FilterQuality.medium);
    }
    _text('$t head ${hs ?? 'own'}, button eyes ($_tag): left three from the .glb, right three the Classic sorted renderer', 12, cw * 6.0).paint(canvas, ui.Offset(4, r * (ch + 18.0) + 1));
  }
  await _save(rec.endRecording(), cw * 6, (ch + 18) * rows.length, 'clear_button_$_tag.png');
}
const _tag = String.fromEnvironment('TAG');
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('paintbrush sheets', () async {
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
    await _mine();
  }, timeout: Timeout.none);
}
