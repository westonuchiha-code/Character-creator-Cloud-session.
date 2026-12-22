// Approval sheets for the snowboards (ride_kit's skateboard on snow),
// each board drawn as a game gets it: exported to .glb, read back by
// engine3d's loader, drawn by the GPU renderer.
//   MODE=shapes    every snowboard shape on snow (top, underside, side),
//                  the five bends side on, the four lengths
//   MODE=bindings  the three bindings close up, the snow extras, every
//                  snowboard graphic in each colourway, the twin-ski's
//                  ready-made boards
//   MODE=mixes     snowboard shapes on trucks, street decks on snow, the
//                  ready-made snowboards
//
//   flutter test tool/snow_sheet_test.dart --enable-impeller \
//     --enable-flutter-gpu --dart-define=OUT=/some/dir --dart-define=MODE=..
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ride_kit/ride_kit.dart';

const _out = String.fromEnvironment('OUT', defaultValue: 'build/snow');
const _mode = String.fromEnvironment('MODE', defaultValue: 'shapes');
const _grey = 0xFF8C8C96;

Future<void> _fonts() async {
  final l = FontLoader('Inter');
  for (final path in [
    '/usr/share/fonts/opentype/inter/Inter-Regular.otf',
    '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',
    'C:/Windows/Fonts/arial.ttf',
  ]) {
    final f = File(path);
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
  }
  await l.load();
}

void _text(ui.Canvas c, String s, double x, double y, {double size = 13}) {
  final pb =
      ui.ParagraphBuilder(
          ui.ParagraphStyle(fontFamily: 'Inter', fontSize: size),
        )
        ..pushStyle(ui.TextStyle(color: const ui.Color(0xFFF2F2F4)))
        ..addText(s);
  final p = pb.build()..layout(const ui.ParagraphConstraints(width: 2000));
  c.drawParagraph(p, ui.Offset(x, y));
}

ItemDesign _set(ItemDesign d, RideSlotKind kind, String slot, String o) =>
    skateboardType.slot(kind, slot)!.setIn(d, o);

/// [d] on snow.
ItemDesign _snow(ItemDesign d) => _set(d, RideSlotKind.part, 'rideOn', 'snow');

/// The board as a game gets it: its .glb read back.
Future<(Node, RideModel)> _fromGlb(ItemDesign d) async {
  final m = buildRideModel(RideKit.repair(d), FacetLook.ps1);
  final node = await loadGltf(exportRideGlb(m), name: d.name);
  // (The file has the nose at +Z: turned back to the model's +X, so the
  // model's shots frame it.)
  return (
    Node(
      name: 'turned',
      rotation: Quaternion.axisAngle(Vector3(0, 1, 0), math.pi / 2),
      children: [node],
    ),
    m,
  );
}

class _Pic {
  _Pic(this.label, this.image);
  final String label;
  final ui.Image image;
}

Future<void> _sheet(
  String name,
  String title,
  List<_Pic> pics, {
  required int cols,
  required int cw,
  required int ch,
}) async {
  final rows = (pics.length / cols).ceil();
  const head = 40.0;
  final w = cw * cols, h = head + ch * rows;
  final rec = ui.PictureRecorder();
  final c = ui.Canvas(rec);
  c.drawRect(
    ui.Rect.fromLTWH(0, 0, w.toDouble(), h),
    ui.Paint()..color = const ui.Color(0xFF3A3A44),
  );
  _text(c, title, 10, 10, size: 17);
  for (final (i, p) in pics.indexed) {
    final x = (i % cols) * cw.toDouble(), y = head + (i ~/ cols) * ch;
    c.drawImage(p.image, ui.Offset(x, y), ui.Paint());
    _text(c, p.label, x + 6, y + ch - 20, size: 12);
  }
  final img = await rec.endRecording().toImage(w, h.round());
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  Directory(_out).createSync(recursive: true);
  File('$_out/$name').writeAsBytesSync(png!.buffer.asUint8List());
  for (final p in pics) {
    p.image.dispose();
  }
}

Future<ui.Image> _draw(
  GpuRenderer r,
  Node n,
  RideShot shot,
  int w,
  int h, {
  bool ps1 = true,
  bool across = true,
}) async {
  final scene = Scene(sky: _grey, fogNear: 60, fogFar: 90)..root.add(n);
  // (The shot's span is across the picture; the camera's is its height.)
  // (A narrow lens from further off: less perspective on a long board.)
  final cam = across
      ? RideShot(
          shot.target,
          shot.span * h / w,
          shot.pitch,
          shot.yaw,
        ).camera(fov: 12)
      : shot.camera(fov: 12);
  final img = await r.renderImage(
    scene,
    cam,
    ps1 ? RenderOptions(lowRes: h ~/ 2) : RenderOptions.clean,
    width: w,
    height: h,
  );
  scene.root.children.remove(n);
  return img;
}

/// Views of a board lying along the picture.
const _flat = math.pi / 2 - 0.001;
RideShot _top(RideModel m) =>
    RideShot(Vector3(0, 0.02, 0), _len(m) * 1.08, -_flat, 0);
RideShot _under(RideModel m) =>
    RideShot(Vector3(0, 0.02, 0), _len(m) * 1.08, _flat, 0);
RideShot _side(RideModel m) =>
    RideShot(Vector3(0, 0.05, 0), _len(m) * 1.08, -0.03, 0);
RideShot _above(RideModel m) =>
    RideShot(Vector3(0, 0.05, 0), _len(m) * 0.9, -0.45, 0.55);
double _len(RideModel m) => BoardSpec(m.design).shape.length;

ItemDesign get _base =>
    _snow(skateboardType.presets.firstWhere((p) => p.name == 'Park Rat'));

Future<void> _shapes(GpuRenderer r) async {
  final pics = <_Pic>[];
  for (final s in snowShapes) {
    final d = _set(_base, RideSlotKind.part, 'shape', s.id);
    final (n, m) = await _fromGlb(d);
    pics.add(_Pic('${s.label}: top', await _draw(r, n, _top(m), 520, 150)));
    pics.add(_Pic('underside', await _draw(r, n, _under(m), 520, 150)));
    pics.add(_Pic('from above', await _draw(r, n, _above(m), 520, 150)));
  }
  await _sheet(
    'snow_shapes.png',
    'Snowboard shapes on snow (medium, camber, two-strap; read back from .glb)',
    pics,
    cols: 3,
    cw: 520,
    ch: 150,
  );
  final bends = <_Pic>[];
  for (final o in skateboardType.slot(RideSlotKind.part, 'profile')!.options) {
    for (final shape in ['twinTip', 'swallowPowder']) {
      final d = _set(
        _set(_base, RideSlotKind.part, 'shape', shape),
        RideSlotKind.part,
        'profile',
        o.id,
      );
      final (n, m) = await _fromGlb(d);
      bends.add(
        _Pic('${o.label} ($shape)', await _draw(r, n, _side(m), 780, 200)),
      );
    }
  }
  for (final l in snowLengths) {
    final d = _set(_base, RideSlotKind.part, 'length', l.id);
    final (n, m) = await _fromGlb(d);
    bends.add(
      _Pic(
        '${l.label} ${l.length} m (same zoom as medium)',
        await _draw(
          r,
          n,
          RideShot(Vector3(0, 0.02, 0), 1.75, -_flat, 0),
          780,
          200,
        ),
      ),
    );
  }
  for (final o in skateboardType.slot(RideSlotKind.style, 'setback')!.options) {
    final d = _set(_base, RideSlotKind.style, 'setback', o.id);
    final (n, m) = await _fromGlb(d);
    bends.add(
      _Pic(
        'Stance: ${o.label}',
        await _draw(
          r,
          n,
          RideShot(Vector3(0, 0.02, 0), 1.75, -_flat, 0),
          780,
          200,
        ),
      ),
    );
  }
  await _sheet(
    'snow_bends.png',
    'Bends side on (exaggerated a little to read), lengths, setbacks',
    bends,
    cols: 2,
    cw: 780,
    ch: 200,
  );
}

Future<void> _bindings(GpuRenderer r) async {
  final pics = <_Pic>[];
  for (final o in skateboardType.slot(RideSlotKind.part, 'bindings')!.options) {
    final d = _set(_base, RideSlotKind.part, 'bindings', o.id);
    final (n, m) = await _fromGlb(d);
    final t = m.shots['bindings']!.target;
    for (final (yaw, pitch) in [(0.6, -0.45), (2.4, -0.35), (-1.2, -0.7)]) {
      pics.add(
        _Pic(
          o.label,
          await _draw(r, n, RideShot(t, 0.5, pitch, yaw), 360, 300),
        ),
      );
    }
    pics.add(_Pic('${o.label}: both', await _draw(r, n, _above(m), 360, 300)));
  }
  final extras = _set(
    _set(
      _set(_base, RideSlotKind.part, 'shape', 'finBoard'),
      RideSlotKind.addOn,
      'snow',
      'fins',
    ),
    RideSlotKind.addOn,
    'snow',
    'stomp',
  );
  final (n, m) = await _fromGlb(extras);
  pics.add(_Pic('Fins + stomp mat', await _draw(r, n, _above(m), 360, 300)));
  pics.add(
    _Pic(
      'Fins from below',
      await _draw(r, n, RideShot(Vector3(-0.5, 0, 0), 0.7, 0.4, 0.9), 360, 300),
    ),
  );
  await _sheet(
    'snow_bindings.png',
    'Bindings: two-strap, shell, plate and rubber straps; snow extras',
    pics,
    cols: 4,
    cw: 360,
    ch: 300,
  );

  final g = <_Pic>[];
  for (final gr in snowGraphics) {
    for (final (name, k) in gr.ways) {
      final d = _base.copyWith(
        parts: {..._base.parts, 'graphic': gr.id},
        colors: {
          ..._base.colors,
          'deck': k.deck,
          'art1': k.a,
          'art2': k.b,
          'art3': k.c,
        },
      );
      final (n, m) = await _fromGlb(d);
      g.add(
        _Pic(
          '${gr.label}: $name',
          await _draw(
            r,
            n,
            RideShot(Vector3(0, 0, 0), _len(m) * 1.04, _flat, math.pi / 2),
            130,
            520,
            across: false,
          ),
        ),
      );
    }
  }
  await _sheet(
    'snow_graphics.png',
    'Snowboard graphics, each colourway (base; nose up)',
    g,
    cols: 9,
    cw: 130,
    ch: 520,
  );

  final twin = <_Pic>[];
  for (final p in skateboardType.presets) {
    if (p.parts['shape'] != 'twinSki') continue;
    final (n, m) = await _fromGlb(p);
    twin.add(_Pic('${p.name}: top', await _draw(r, n, _top(m), 520, 170)));
    twin.add(_Pic('base', await _draw(r, n, _under(m), 520, 170)));
    twin.add(_Pic('from above', await _draw(r, n, _above(m), 520, 170)));
  }
  final stripes = snowGraphics.firstWhere((x) => x.id == 'skiStripes');
  final oak = skateboardType.presets.firstWhere((p) => p.name == 'Candy Twins');
  for (final (name, k) in stripes.ways) {
    final d = oak.copyWith(
      colors: {
        ...oak.colors,
        'deck': k.deck,
        'art1': k.a,
        'art2': k.b,
        'art3': k.c,
      },
    );
    final (n, m) = await _fromGlb(d);
    twin.add(_Pic('Twin-ski: $name', await _draw(r, n, _above(m), 520, 170)));
  }
  await _sheet(
    'snow_twinski.png',
    'The twin-ski prototype: ready-made boards and the stripes colourways',
    twin,
    cols: 3,
    cw: 520,
    ch: 170,
  );
}

Future<void> _mixes(GpuRenderer r) async {
  // Each row: the shape as it was made (top), the mix seen from the top
  // (its outline), and the mix from above.
  final pics = <_Pic>[];
  for (final s in snowShapes) {
    if (s.snowOnly) continue;
    final d = _set(
      _set(skateboardType.start, RideSlotKind.part, 'shape', s.id),
      RideSlotKind.part,
      'rideOn',
      'wheels',
    );
    final (n0, m0) = await _fromGlb(
      _set(_base, RideSlotKind.part, 'shape', s.id),
    );
    pics.add(
      _Pic('${s.label} on snow: top', await _draw(r, n0, _top(m0), 390, 150)),
    );
    final (n, m) = await _fromGlb(d);
    pics.add(_Pic('on trucks: top', await _draw(r, n, _top(m), 390, 150)));
    pics.add(
      _Pic(
        'on trucks',
        await _draw(
          r,
          n,
          RideShot(Vector3(0, 0.06, 0), 0.9, -0.45, 0.55),
          390,
          150,
        ),
      ),
    );
  }
  for (final s in deckShapes) {
    final (n0, m0) = await _fromGlb(
      _set(skateboardType.start, RideSlotKind.part, 'shape', s.id),
    );
    pics.add(
      _Pic('${s.label} on wheels: top', await _draw(r, n0, _top(m0), 390, 150)),
    );
    final d = _snow(_set(_base, RideSlotKind.part, 'shape', s.id));
    final (n, m) = await _fromGlb(d);
    pics.add(_Pic('on snow: top', await _draw(r, n, _top(m), 390, 150)));
    pics.add(_Pic('on snow', await _draw(r, n, _above(m), 390, 150)));
  }
  await _sheet(
    'snow_mixes.png',
    'Mixes: snowboard shapes on trucks (a street deck\'s size), street '
        'decks on snow (longer, thinner, bent, bindings)',
    pics,
    cols: 3,
    cw: 390,
    ch: 150,
  );
  final ready = <_Pic>[];
  for (final p in skateboardType.presets) {
    if (p.parts['rideOn'] == null) continue;
    final (n, m) = await _fromGlb(p);
    ready.add(_Pic(p.name, await _draw(r, n, _above(m), 390, 220)));
    ready.add(_Pic('${p.name}: top', await _draw(r, n, _top(m), 390, 220)));
  }
  await _sheet(
    'snow_ready.png',
    'Ready-made snowboards (and the street mix)',
    ready,
    cols: 4,
    cw: 390,
    ch: 220,
  );
}

void main() {
  testWidgets('snow sheets', (tester) async {
    await tester.runAsync(() async {
      await _fonts();
      await GpuRenderer.prepare();
      final r = GpuRenderer();
      switch (_mode) {
        case 'bindings':
          await _bindings(r);
        case 'mixes':
          await _mixes(r);
        default:
          await _shapes(r);
      }
    });
  }, timeout: const Timeout(Duration(minutes: 30)));
}
