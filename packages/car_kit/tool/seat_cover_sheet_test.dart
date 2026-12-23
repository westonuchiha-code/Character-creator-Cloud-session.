// Review sheets of the seat covers (parts/interior.dart's SeatCover and
// SeatSides, the 'seat', 'seat2' and 'seat3' colours), every picture
// read back from the exported .glb with engine3d's glTF reader:
//   MODE=close: every cover on the Hot Hatch's driver's seat, close up,
//     then the covers in other sides (bouclé in suede, tartan in
//     leather...).
//   MODE=cars: every body with a cover of its own, its body, glass and
//     doors left out so every seat shows (front and back), from the front
//     corner and from behind.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/seat_cover_sheet_test.dart --dart-define=OUT=/some/dir \
//     --dart-define=MODE=close
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:car_kit/car_kit.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _bg = 0xFF8C8C90, _floor = 0xFF76767C;

void _text(ui.Canvas c, String s, double x, double y, {double size = 12}) {
  final pb =
      ui.ParagraphBuilder(
          ui.ParagraphStyle(fontFamily: 'Inter', fontSize: size),
        )
        ..pushStyle(ui.TextStyle(color: const ui.Color(0xFFF2F2F4)))
        ..addText(s);
  final p = pb.build()..layout(const ui.ParagraphConstraints(width: 1600));
  c.drawParagraph(p, ui.Offset(x, y));
}

Future<void> _fonts() async {
  final l = FontLoader('Inter');
  for (final path in [
    '/usr/share/fonts/opentype/inter/Inter-Regular.otf',
    'C:/Windows/Fonts/arial.ttf',
  ]) {
    final f = File(path);
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
  }
  await l.load();
}

final _renderer = GpuRenderer();
final _floorNode = Node(
  name: 'floor',
  mesh: planeMesh(60, 60, split: 30),
  material: Surface(color: _floor, lit: false, fogged: false),
  layer: -1,
);

/// Hides every node of [n] whose name [keep] refuses (and keeps the ones
/// it takes whole, with what is under them).
void _only(Node n, bool Function(String name) keep) {
  for (final c in n.children) {
    if (keep(c.name)) continue;
    if (c.children.isEmpty) {
      c.visible = false;
    } else {
      if (c.mesh != null || c.parts != null) c.visible = false;
      _only(c, keep);
    }
  }
}

/// The car read back from [d]'s .glb.
Future<Node> _read(CarDesign d) async {
  final glb = exportCarGlb(buildCarModel(d), damage: false);
  final root = (await loadGltfModel(glb, name: d.name)).node;
  void sort(Node n) {
    n
      ..sortGroup = carSortGroup
      ..sortSlack = carSortSlack;
    n.children.forEach(sort);
  }

  sort(root);
  return root;
}

Future<void> _draw(
  ui.Canvas canvas,
  Node root,
  double x,
  double y,
  double w,
  double h,
  Camera cam,
) async {
  final scene =
      Scene(
          sky: _bg,
          fogNear: 150,
          fogFar: 200,
          ambient: 0xFF9098A0,
          sunDirection: Vector3(-0.5, -1, -0.45),
        )
        ..root.add(_floorNode)
        ..root.add(root);
  final img = await _renderer.renderImage(
    scene,
    cam,
    const RenderOptions(fog: false),
    width: w.round(),
    height: h.round(),
  );
  canvas.drawImage(img, ui.Offset(x, y), ui.Paint());
  scene.root.children.clear();
}

/// A camera from [yaw] (file space: nose +Z) at [pitch], [span] metres
/// across at [target].
Camera _cam(double yaw, double pitch, double span, Vector3 target) {
  const fov = 14.0;
  final cam = Camera(yaw: yaw, pitch: pitch, fov: fov, near: 0.2);
  cam.position =
      target - cam.forward * (span / 2 / math.tan(fov / 2 * math.pi / 180));
  return cam;
}

/// Each cover in colours of its own (sides, panels, pattern).
const _colours = <SeatCover, (int, int, int)>{
  SeatCover.plain: (0xFF2A2C30, 0xFF777A82, 0xFFF4ECD2),
  SeatCover.velour: (0xFF5A3E78, 0xFFC8B4E4, 0xFFF4ECD2),
  SeatCover.corduroy: (0xFF54565C, 0xFF777A82, 0xFFF4ECD2),
  SeatCover.quilted: (0xFF8C5A3A, 0xFFC8553A, 0xFFF4ECD2),
  SeatCover.check: (0xFF2E4A8C, 0xFFE0D8C8, 0xFFF4ECD2),
  SeatCover.leather: (0xFF141416, 0xFF2A2C30, 0xFFF4ECD2),
  SeatCover.pleated: (0xFFB87A48, 0xFFB87A48, 0xFFF4ECD2),
  SeatCover.tufted: (0xFF6E3A26, 0xFF8C5A3A, 0xFFF4ECD2),
  SeatCover.suede: (0xFF1E6E64, 0xFF3A8CA8, 0xFFF4ECD2),
  SeatCover.boucle: (0xFF8C5A3A, 0xFFF4ECD2, 0xFFE07890),
  SeatCover.shag: (0xFFF4ECD2, 0xFFF4ECD2, 0xFFF4ECD2),
  SeatCover.sportCloth: (0xFF2A2C30, 0xFF2E4A8C, 0xFF3A8CA8),
  SeatCover.tweed: (0xFF54565C, 0xFF777A82, 0xFFE0D8C8),
  SeatCover.tartan: (0xFF1E6E64, 0xFFB8A888, 0xFFC8553A),
  SeatCover.zebra: (0xFF54565C, 0xFFE0D8C8, 0xFF2E4A8C),
  SeatCover.harlequin: (0xFF54565C, 0xFFE0D8C8, 0xFF141416),
  SeatCover.stripes: (0xFFA8DCC8, 0xFFF2B8C8, 0xFFF4ECD2),
  SeatCover.motifs: (0xFFA8C8E8, 0xFFF2B8C8, 0xFFF2D640),
};

/// More colours for one cover alone (COVER=...).
const _more = <(int, int, int)>[
  (0xFFF2B8C8, 0xFFF2B8C8, 0xFFF4ECD2),
  (0xFF5A3E78, 0xFF5A3E78, 0xFFF4ECD2),
  (0xFF141416, 0xFF141416, 0xFFF4ECD2),
  (0xFFA8DCC8, 0xFFA8DCC8, 0xFFF4ECD2),
];

/// Covers in other sides, as the photos pair them and bolder.
const _pairs = <(SeatCover, SeatSides, int, int, int)>[
  (SeatCover.boucle, SeatSides.suede, 0xFF5A3E78, 0xFFF2B8C8, 0xFFF4ECD2),
  (SeatCover.tartan, SeatSides.leather, 0xFF141416, 0xFFE8742A, 0xFFF2D640),
  (SeatCover.sportCloth, SeatSides.cloth, 0xFF54565C, 0xFFE07890, 0xFF141416),
  (SeatCover.quilted, SeatSides.leather, 0xFFB87A48, 0xFF1E6E64, 0xFFF4ECD2),
  (SeatCover.harlequin, SeatSides.vinyl, 0xFF8C2A34, 0xFFF4ECD2, 0xFF8C2A34),
  (SeatCover.zebra, SeatSides.vinyl, 0xFF141416, 0xFFF4ECD2, 0xFF141416),
  (SeatCover.shag, SeatSides.vinyl, 0xFF5A3E78, 0xFFE07890, 0xFFF4ECD2),
  (SeatCover.pleated, SeatSides.suede, 0xFFA8DCC8, 0xFFF4ECD2, 0xFFF4ECD2),
];

CarDesign _design(
  String body,
  SeatCover c,
  SeatSides s,
  (int, int, int) k, {
  String seats = 'buckets',
  String rear = 'seat',
}) => CarKit.repair(
  CarDesign(
    name: '$body ${c.name}',
    parts: {
      'body': body,
      'seats': seats,
      'seatCover': c.name,
      'seatSides': s.name,
      'rearCabin': rear,
    },
    colors: {'seat': k.$1, 'seat2': k.$2, 'seat3': k.$3},
  ),
);

bool _seatOnly(String n) =>
    n.startsWith('seat.front.right') || n.startsWith('seatback.front.right');

bool _cabin(String n) =>
    n.startsWith('seat') ||
    n.startsWith('steering') ||
    n.startsWith('lever') ||
    n.startsWith('mats') ||
    n.startsWith('dash') ||
    n.startsWith('floor') ||
    n.startsWith('cabin') ||
    n.startsWith('wheel.') ||
    n.startsWith('tyre');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: '.');
  const mode = String.fromEnvironment('MODE', defaultValue: 'close');
  const cover = String.fromEnvironment('COVER');

  test('seat cover sheet: close', () async {
    await _fonts();
    const cw = 300.0, ch = 300.0, label = 34.0, head = 60.0, cols = 6;
    final cells = [
      for (final c in SeatCover.values) (c, SeatSides.match, _colours[c]!),
      for (final (c, s, a, b, p) in _pairs) (c, s, (a, b, p)),
      // (COVER=shag: only that cover, in more colours.)
      if (cover.isNotEmpty)
        for (final k in _more)
          (SeatCover.values.byName(cover), SeatSides.match, k),
    ].where((e) => cover.isEmpty || e.$1.name == cover).toList();
    final rows = (cells.length / cols).ceil();
    final w = cw * cols, h = head + rows * ch;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, w, h),
      ui.Paint()..color = const ui.Color(0xFF3A3A40),
    );
    _text(
      canvas,
      'Seat covers, close up (from the exported .glb)',
      12,
      8,
      size: 18,
    );
    _text(
      canvas,
      'Hot Hatch driver\'s bucket. First the ${SeatCover.values.length} '
      'covers with their own sides, then covers in other sides.',
      12,
      34,
    );
    for (final (i, (c, s, k)) in cells.indexed) {
      final x = (i % cols) * cw, y = head + (i ~/ cols) * ch;
      final root = await _read(_design('hotHatch', c, s, k));
      _only(root, _seatOnly);
      // The driver's seat (right-hand drive: file -X), seen from its
      // front left, a little above.
      final cam = _cam(
        -math.pi * 0.12,
        -0.42,
        1.05,
        Vector3(-0.36, 0.62, -0.05),
      );
      await _draw(canvas, root, x, y + label, cw - 2, ch - label - 2, cam);
      _text(canvas, c.label, x + 8, y + 2, size: 13);
      _text(
        canvas,
        s == SeatSides.match ? 'sides: as the cover' : 'sides: ${s.label}',
        x + 8,
        y + 18,
        size: 11,
      );
    }
    final img = await rec.endRecording().toImage(w.round(), h.round());
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$out/seat_covers_close${cover.isEmpty ? '' : '_$cover'}.png')
        .writeAsBytesSync(png!.buffer.asUint8List());
  }, skip: mode != 'close');

  test('seat cover sheet: cars', () async {
    await _fonts();
    const cw = 330.0, ch = 260.0, label = 34.0, head = 60.0;
    final views = [('front corner', math.pi / 4), ('behind', -3 * math.pi / 4)];
    final looks = [
      (SeatCover.tartan, SeatSides.match, 'buckets'),
      (SeatCover.tufted, SeatSides.match, 'bench'),
      (SeatCover.boucle, SeatSides.suede, 'buckets'),
      (SeatCover.zebra, SeatSides.match, 'buckets'),
      (SeatCover.motifs, SeatSides.match, 'splitBench'),
      (SeatCover.harlequin, SeatSides.cloth, 'buckets'),
      (SeatCover.pleated, SeatSides.match, 'captain'),
      (SeatCover.sportCloth, SeatSides.match, 'racing'),
      (SeatCover.shag, SeatSides.match, 'buckets'),
    ];
    final w = cw * carBodies.length, h = head + views.length * ch;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, w, h),
      ui.Paint()..color = const ui.Color(0xFF3A3A40),
    );
    _text(
      canvas,
      'Seat covers on every body (from the exported .glb)',
      12,
      8,
      size: 18,
    );
    _text(
      canvas,
      'Body, glass and doors left out so every seat shows, front and back.',
      12,
      34,
    );
    for (final (col, b) in carBodies.indexed) {
      final (c, s, seats) = looks[col % looks.length];
      var d = _design(b.id, c, s, _colours[c]!, seats: seats);
      if (d.parts['seats'] != seats) {
        d = _design(b.id, c, s, _colours[c]!);
      }
      final root = await _read(d);
      _only(root, _cabin);
      for (final (row, (_, yaw)) in views.indexed) {
        final x = col * cw, y = head + row * ch;
        final cam = _cam(
          yaw - math.pi / 2,
          -0.62,
          b.length * 0.62,
          Vector3(0, b.height * 0.35, 0),
        );
        await _draw(canvas, root, x, y + label, cw - 2, ch - label - 2, cam);
        _text(
          canvas,
          '${b.label}: ${d.parts['seats']}',
          x + 8,
          y + 2,
          size: 13,
        );
        _text(canvas, '${c.label}, sides ${s.label}', x + 8, y + 18, size: 11);
      }
    }
    final img = await rec.endRecording().toImage(w.round(), h.round());
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$out/seat_covers_cars.png')
        .writeAsBytesSync(png!.buffer.asUint8List());
  }, skip: mode != 'cars');
}
