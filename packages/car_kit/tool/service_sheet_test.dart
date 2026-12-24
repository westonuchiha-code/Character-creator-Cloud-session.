// The taxi and patrol parts on every body, as exported: each .glb read
// back, switched by CarGlbSwitches and drawn by the GPU renderer, by day
// and at night, the sign and the beacons off, lit and flashing (a GIF).
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/service_sheet_test.dart --dart-define=OUT=/some/dir
//   (writes service_taxi.png, service_patrol.png, service_details.png,
//   service_flash_bar.gif, service_flash_beacon.gif; SHEETS=taxi,gif...
//   for some of them, ONLY=<body id> for one body)
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

const _out = String.fromEnvironment('OUT', defaultValue: '.');
const _only = String.fromEnvironment('ONLY');
final _renderer = GpuRenderer();

void _text(ui.Canvas c, String s, double x, double y, {double size = 12}) {
  final pb =
      ui.ParagraphBuilder(
          ui.ParagraphStyle(fontFamily: 'Inter', fontSize: size),
        )
        ..pushStyle(ui.TextStyle(color: const ui.Color(0xFFF2F2F4)))
        ..addText(s);
  final p = pb.build()..layout(const ui.ParagraphConstraints(width: 2400));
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

/// The blended materials of a read-back file drawn see-through.
void _blend(Node n) {
  n
    ..sortGroup = carSortGroup
    ..sortSlack = carSortSlack;
  for (final s in [n.material, ...?n.parts?.map((p) => p.$3)]) {
    if (s == null) continue;
    final clear = switch (s.name) {
      'glass' => carGlass,
      'lens' => carLens,
      'film' => carFilm,
      'plastic' => Clear.plastic,
      _ => null,
    };
    if (clear != null) {
      s
        ..clear = clear
        ..doubleSided = true
        ..color = s.color | 0xFF000000;
    }
  }
  for (final c in n.children) {
    _blend(c);
  }
}

/// A car read back from its file, to be switched and drawn.
class _Shown {
  _Shown(this.root, this.sw, this.top);

  /// The fare meter's middle (none: the dash's, near enough).
  late final Vector3 meter =
      centreOf('light.meter') ?? Vector3(0.2, top * 0.6, 0.5);
  final Node root;
  final CarGlbSwitches sw;
  final double top;
  late final baked = () {
    final out = <Surface>{};
    root.visit(Matrix4.identity(), (n, w) {
      final m = n.material;
      if (m != null && !m.lit && !n.name.endsWith('.lit')) out.add(m);
    });
    return out;
  }();

  static Future<_Shown> of(CarDesign d) async {
    final glb = exportCarGlb(buildCarModel(d), look: FacetLook.clean);
    final root = (await loadGltfModel(glb, name: d.body)).node;
    _blend(root);
    var top = 0.0;
    root.visit(Matrix4.identity(), (n, w) {
      final p = n.mesh?.positions;
      if (p == null || !n.visible) return;
      for (var i = 0; i + 2 < p.length; i += 3) {
        top = math.max(
          top,
          w.transformed3(Vector3(p[i], p[i + 1], p[i + 2])).y,
        );
      }
    });
    return _Shown(root, CarGlbSwitches(root, glb), top)..meter;
  }

  /// The middle of the node called [name], and the car's nose (the
  /// file's +Z).
  Vector3? centreOf(String name) {
    Vector3? lo, hi;
    root.visit(Matrix4.identity(), (n, w) {
      final p = n.mesh?.positions;
      if (p == null || n.name != name) return;
      for (var i = 0; i + 2 < p.length; i += 3) {
        final v = w.transformed3(Vector3(p[i], p[i + 1], p[i + 2]));
        if (lo == null) {
          lo = v.clone();
          hi = v.clone();
        } else {
          Vector3.min(lo!, v, lo!);
          Vector3.max(hi!, v, hi!);
        }
      }
    });
    return lo == null ? null : (lo! + hi!) / 2.0;
  }

  late final double nose = () {
    var z = 0.0;
    root.visit(Matrix4.identity(), (n, w) {
      final p = n.mesh?.positions;
      if (p == null || !n.visible) return;
      for (var i = 0; i + 2 < p.length; i += 3) {
        z = math.max(z, w.transformed3(Vector3(p[i], p[i + 1], p[i + 2])).z);
      }
    });
    return z;
  }();

  /// Drawn as [view] has it (the file's nose is +Z, its right -X).
  Future<ui.Image> draw(
    CarLights lights, {
    required bool night,
    int w = 300,
    int h = 225,
    _View view = _View.wide,
  }) async {
    sw.lights = lights;
    // (The car's own pages carry the sun baked in: at night a game
    // lights them by the scene; the lit lamps stay unlit.)
    for (final m in baked) {
      if (m.clear == null) m.lit = night;
    }
    final s = Scene(
      sky: night ? 0xFF0A0D18 : 0xFF9CB4CC,
      ambient: night ? 0xFF262A36 : 0xFFB0B4BC,
      sunColor: night ? 0xFF283040 : 0xFFE8E0D0,
      sunDirection: Vector3(-0.4, -1, 0.5),
      fogNear: 200,
      fogFar: 300,
    )..root.add(root);
    final (at, from) = switch (view) {
      _View.wide => _look(Vector3(0, top * 0.5, 0), -0.56, 0.36, 0.75, 6.4),
      _View.roof => _look(Vector3(0, top - 0.3, 0.2), -0.56, 0.3, 0.75, 2.6),
      _View.roofRear => _look(
        Vector3(0, top - 0.3, 0.2),
        -0.56,
        0.3,
        -0.75,
        2.6,
      ),
      _View.side => _look(Vector3(0, top * 0.45, 0), -1, 0.1, 0.12, 5.6),
      _View.nose => _look(
        Vector3(-0.12, 0.5, nose - 0.4),
        -0.62,
        0.3,
        0.72,
        2.9,
      ),
      _View.dash => (meter, meter + Vector3(-meter.x * 0.9, 0.1, -0.33)),
    };
    final dd = at - from;
    final cam = Camera(
      yaw: math.atan2(-dd.x, -dd.z),
      pitch: math.asin(dd.y / dd.length),
      fov: view == _View.dash ? 42 : 34,
      near: 0.05,
    )..position = from;
    final image = await _renderer.renderImage(
      s,
      cam,
      RenderOptions.clean,
      width: w,
      height: h,
    );
    s.root.children.clear();
    return image;
  }
}

enum _View { wide, roof, roofRear, side, nose, dash }

(Vector3, Vector3) _look(
  Vector3 at,
  double x,
  double y,
  double z,
  double far,
) => (at, at + (Vector3(x, y, z)..normalize()) * far);

CarDesign _car(
  CarDesign preset,
  CarColorway look, [
  Map<String, String>? parts,
]) => CarKit.repair(
  look
      .applyTo(preset)
      .copyWith(parts: {...look.applyTo(preset).parts, ...?parts}),
);

typedef _Cell = (
  String title,
  CarColorway Function(int row) look,
  Map<String, String> parts,
  CarLights lights,
  bool night,
  _View view,
);

/// A sheet: [cells] across, every body down, each car read back from its
/// exported file.
Future<void> _sheet(
  String file,
  String title,
  List<_Cell> cells, {
  double cw = 300,
  double ch = 225,
}) async {
  const head = 60.0, left = 110.0;
  final presets = [
    for (final p in CarKit.presets)
      if (_only.isEmpty || p.body == _only) p,
  ];
  final w = left + cw * cells.length, h = head + ch * presets.length;
  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec);
  canvas.drawRect(
    ui.Rect.fromLTWH(0, 0, w, h),
    ui.Paint()..color = const ui.Color(0xFF30323A),
  );
  _text(canvas, title, 12, 8, size: 18);
  for (final (c, cell) in cells.indexed) {
    _text(canvas, cell.$1, left + c * cw + 6, head - 20, size: 11);
  }
  for (final (r, preset) in presets.indexed) {
    final row = CarKit.presets.indexOf(preset);
    _text(canvas, CarKit.bodyOf(preset).label, 8, head + r * ch + ch / 2 - 8);
    _Shown? last;
    CarDesign? lastDesign;
    for (final (c, (_, look, parts, lights, night, view)) in cells.indexed) {
      final d = _car(preset, look(row), parts);
      for (final e in parts.entries) {
        expect(d.parts[e.key], e.value, reason: '${preset.body} ${e.key}');
      }
      final shown = d == lastDesign ? last! : await _Shown.of(d);
      last = shown;
      lastDesign = d;
      final image = await shown.draw(
        lights,
        night: night,
        view: view,
        w: cw.round(),
        h: ch.round(),
      );
      canvas.drawImage(
        image,
        ui.Offset(left + c * cw, head + r * ch),
        ui.Paint(),
      );
    }
  }
  final sheet = await rec.endRecording().toImage(w.round(), h.round());
  final png = await sheet.toByteData(format: ui.ImageByteFormat.png);
  File('$_out/$file').writeAsBytesSync(png!.buffer.asUint8List());
}

/// A GIF of every body with [parts] over its patrol look, at night, the
/// beacons going through [rounds] (a pattern and how many times round).
Future<void> _flash(
  String file,
  Map<String, String> parts,
  List<(BeaconPattern, int)> rounds,
) async {
  const gw = 220, gh = 150;
  final cars = [
    for (final (r, preset) in CarKit.presets.indexed)
      if (_only.isEmpty || preset.body == _only)
        await _Shown.of(
          _car(preset, patrolLooks[r % patrolLooks.length], parts),
        ),
  ];
  final across = cars.length < 3 ? cars.length : 3;
  final down = (cars.length / across).ceil();
  final gif = img.GifEncoder(repeat: 0);
  for (final (p, times) in rounds) {
    for (var step = 0; step < p.steps.length * times; step++) {
      final f = img.Image(width: gw * across, height: gh * down);
      for (final (i, shown) in cars.indexed) {
        final image = await shown.draw(
          p.lights(CarLights.night, step * p.stepMs),
          night: true,
          w: gw,
          h: gh,
          view: _View.roof,
        );
        final px = (await image.toByteData())!.buffer.asUint8List();
        img.compositeImage(
          f,
          img.Image.fromBytes(
            width: gw,
            height: gh,
            bytes: px.buffer,
            numChannels: 4,
          ),
          dstX: (i % across) * gw,
          dstY: (i ~/ across) * gh,
        );
      }
      gif.addFrame(f, duration: (p.stepMs / 10).round());
    }
  }
  File('$_out/$file').writeAsBytesSync(gif.finish()!);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(GpuRenderer.prepare);

  test(
    'taxi and patrol parts on every body',
    timeout: const Timeout(Duration(minutes: 60)),
    () async {
      await _fonts();
      Directory(_out).createSync(recursive: true);
      const off = CarLights.off;
      const dark = CarLights(beam: Beam.low);
      const litSign = CarLights(beam: Beam.low, sign: true, meter: true);
      const steady = CarLights(beam: Beam.low, beacon: true);
      CarColorway taxi(int i) => taxiLooks[i % taxiLooks.length];
      CarColorway taxi2(int i) => taxiLooks[(i + 3) % taxiLooks.length];
      CarColorway patrol(int i) => patrolLooks[i % patrolLooks.length];
      CarColorway patrol2(int i) => patrolLooks[(i + 2) % patrolLooks.length];
      CarColorway plain(int i) => const CarColorway('', {});
      const lantern = {'roofSign': 'taxiLantern', 'fareMeter': 'dash'};
      const globe = {'roofSign': 'taxiGlobe', 'fareMeter': 'dash'};
      const bar = {'roofSign': 'patrolBar', 'bumperF': 'pushBar'};
      const vee = {'roofSign': 'patrolVee', 'bumperF': 'pushBar'};
      const one = {'roofSign': 'beacon'};
      final which = const String.fromEnvironment('SHEETS', defaultValue: 'all');
      bool want(String s) => which == 'all' || which.split(',').contains(s);

      if (want('taxi')) {
        await _sheet(
          'service_taxi.png',
          'Taxi parts on every body: day and night, the sign off and lit '
              '(each car read back from its exported .glb)',
          [
            ('Taxi lantern: day, off', taxi, lantern, off, false, _View.wide),
            ('Night, sign off', taxi, lantern, dark, true, _View.wide),
            ('Night, sign lit', taxi, lantern, litSign, true, _View.wide),
            ('Lit, close', taxi, lantern, litSign, true, _View.roof),
            ('Taxi globe: day, off', taxi2, globe, off, false, _View.wide),
            ('Night, sign off', taxi2, globe, dark, true, _View.wide),
            ('Night, sign lit', taxi2, globe, litSign, true, _View.wide),
            ('Lit, close', taxi2, globe, litSign, true, _View.roof),
            ('Fare meter: day, off', taxi, lantern, off, false, _View.dash),
            ('Fare meter: night, on', taxi, lantern, litSign, true, _View.dash),
          ],
        );
      }
      if (want('patrol')) {
        final (l, r) = (
          BeaconPattern.alternate.lights(dark, 0),
          BeaconPattern.alternate.lights(dark, BeaconPattern.alternate.stepMs),
        );
        await _sheet(
          'service_patrol.png',
          'Patrol parts on every body: day and night, the beacons off, '
              'steady and flashing (each car read back from its exported .glb)',
          [
            (
              'Light bar, push bar: day, off',
              patrol,
              bar,
              off,
              false,
              _View.wide,
            ),
            (
              'Day, steady',
              patrol,
              bar,
              const CarLights(beacon: true),
              false,
              _View.wide,
            ),
            ('Night, off', patrol, bar, dark, true, _View.wide),
            ('Night, steady', patrol, bar, steady, true, _View.wide),
            ('Night, flashing: left', patrol, bar, l, true, _View.wide),
            ('Night, flashing: right', patrol, bar, r, true, _View.wide),
            ('Swept bar: day, off', patrol2, vee, off, false, _View.wide),
            (
              'Swept bar: night, steady',
              patrol2,
              vee,
              steady,
              true,
              _View.wide,
            ),
            ('Single beacon: day, off', plain, one, off, false, _View.wide),
            ('Single beacon: night, lit', plain, one, steady, true, _View.wide),
          ],
        );
      }
      if (want('details')) {
        CarColorway Function(int) at(List<CarColorway> looks, int k) =>
            (i) => looks[(i + k) % looks.length];
        await _sheet(
          'service_details.png',
          'The push bar and the door crests on every body '
              '(each car read back from its exported .glb)',
          [
            ('Push bar', patrol, bar, off, false, _View.nose),
            (
              'Push bar with rally pods',
              patrol2,
              {...bar, 'fogLamps': 'rallyPods'},
              off,
              false,
              _View.nose,
            ),
            for (final (k, crest) in serviceCrests.indexed)
              (
                crest.label,
                k < 2 ? at(taxiLooks, k) : at(patrolLooks, k),
                {
                  'roofSign': k < 2 ? 'taxiLantern' : 'patrolBar',
                  'doorCrest': crest.id,
                },
                off,
                false,
                _View.side,
              ),
          ],
        );
      }
      if (want('close')) {
        // (A close look at each roof part on each body, front and back.)
        await _sheet('zz_close.png', 'Close', [
          for (final sign in RoofSign.values.skip(1))
            for (final view in [_View.roof, _View.roofRear])
              (
                sign.label,
                sign.isTaxi ? taxi : patrol,
                {'roofSign': sign.name},
                off,
                false,
                view,
              ),
        ]);
      }
      if (want('gif')) {
        await _flash('service_flash_bar.gif', bar, [
          (BeaconPattern.doubleFlash, 1),
          (BeaconPattern.alternate, 2),
        ]);
        await _flash('service_flash_beacon.gif', one, [
          (BeaconPattern.sweep, 2),
          (BeaconPattern.together, 2),
        ]);
      }
    },
  );
}
