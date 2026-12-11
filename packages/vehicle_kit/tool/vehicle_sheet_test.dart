// Approval sheets for the vehicles, drawn with engine3d's renderer (PS1
// look):
//   progress.png  every chassis, and every body on the kart frame
//   vehicles.png  each chassis, each body, the mix-and-match grid (every
//                 chassis with every body), colourways and the
//                 ready-made ones
//
//   flutter test tool/vehicle_sheet_test.dart --dart-define=OUT=/some/dir
import 'dart:io';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vehicle_kit/vehicle_kit.dart';

const _bg = 0xFF5A5470;

void _text(ui.Canvas c, String s, double x, double y, {double size = 18}) {
  final pb =
      ui.ParagraphBuilder(
          ui.ParagraphStyle(fontFamily: 'Inter', fontSize: size),
        )
        ..pushStyle(ui.TextStyle(color: const ui.Color(0xFFF4EFE2)))
        ..addText(s);
  final p = pb.build()..layout(const ui.ParagraphConstraints(width: 3000));
  c.drawParagraph(p, ui.Offset(x, y));
}

class _Sheet {
  _Sheet(this.w, this.h, String title) {
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, w, h),
      ui.Paint()..color = const ui.Color(_bg),
    );
    _text(canvas, title, 24, 16, size: 34);
  }
  final double w, h;
  final rec = ui.PictureRecorder();
  late final canvas = ui.Canvas(rec);
  final renderer = Renderer();

  Future<void> cell(
    VehicleDesign d,
    double x,
    double y,
    double cw,
    double ch, {
    String shot = 'full',
    String? label,
  }) async {
    final v = await buildVehicleNode(d);
    canvas.save();
    canvas.translate(x, y);
    canvas.clipRect(ui.Rect.fromLTWH(0, 0, cw, ch));
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, cw, ch),
      ui.Paint()..color = const ui.Color(0xFF6B6584),
    );
    final s = v.shot(shot);
    // (The shot's span fits a square: wider cells see more round it.)
    final fit = VehicleShot(s.target, s.span * 1.05, s.pitch, s.yaw);
    renderer.paint(
      canvas,
      ui.Size(cw, ch),
      Scene(sky: 0x00000000, fogNear: 50, fogFar: 90)..root.add(v.root),
      fit.camera(fov: 26 * (ch / cw).clamp(0.5, 1.0)),
      RenderOptions(lowRes: (ch / 1.6).round()),
    );
    canvas.restore();
    renderer.clearCache();
    v.dispose();
    if (label != null) _text(canvas, label, x + 10, y + ch - 30, size: 20);
  }

  void heading(String s, double y) => _text(canvas, s, 24, y, size: 26);

  Future<void> save(String path) async {
    final img = await rec.endRecording().toImage(w.round(), h.round());
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File(path).writeAsBytesSync(png!.buffer.asUint8List());
  }
}

Future<void> _fonts() async {
  final l = FontLoader('Inter');
  for (final path in [
    'C:/Windows/Fonts/arial.ttf',
    'C:/Windows/Fonts/arialbd.ttf',
    '/usr/share/fonts/opentype/inter/Inter-Regular.otf',
  ]) {
    final f = File(path);
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
  }
  await l.load();
}

VehicleDesign _d(String chassis, String body, {Map<String, String> parts = const {}, int way = 0}) =>
    vehicleColorways[way].applyTo(
      VehicleKit.repair(
        VehicleDesign(
          name: '$chassis+$body',
          parts: {'chassis': chassis, 'body': body, ...parts},
        ),
      ),
    );

const _natural = {'kart': 'kart', 'car': 'sports', 'monster': 'monster', 'boat': 'speedboat'};
const _chassisName = {'kart': 'Kart frame', 'car': 'Car', 'monster': 'Monster truck', 'boat': 'Boat hull'};
String _bodyName(String id) => VehicleKit.slot('body')!.option(id)!.label;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: '.');
  const which = String.fromEnvironment('SHEET', defaultValue: 'all');

  test('vehicle sheets', () async {
    await _fonts();
    Directory(out).createSync(recursive: true);

    if (which == 'all' || which == 'progress') {
      const cw = 480.0, ch = 340.0;
      final s = _Sheet(cw * 5, 80 + 40 + ch + 50 + ch * 2, 'Vehicle Creator - progress: chassis, and every body on a kart frame');
      s.heading('Chassis (each with its own body)', 70);
      for (final (i, c) in chassisIds.indexed) {
        await s.cell(_d(c, _natural[c]!, way: i + 1, parts: {'decal': 'number', 'stripes': 'racing'}), i * cw, 110, cw, ch, label: _chassisName[c]);
      }
      s.heading('Bodies on the kart frame', 110 + ch + 10);
      for (final (i, b) in bodyIds.indexed) {
        await s.cell(_d('kart', b, way: i % vehicleColorways.length, parts: {'stripes': 'side'}), (i % 5) * cw, 160 + ch + (i ~/ 5) * ch, cw, ch, label: _bodyName(b));
      }
      await s.save('$out/progress.png');
    }

    if (which == 'all' || which == 'final') {
      const cw = 400.0, ch = 290.0, sw = 260.0, sh = 190.0;
      final grid = chassisIds.length;
      final h = 80 + (40 + ch) + (40 + ch * 2) + (40 + sh * grid) + (40 + sh * 2) + (40 + ch * 3) + 40;
      final s = _Sheet(cw * 5 + 20, h + 40, 'Vehicle Creator: chassis, bodies, mix and match, colourways, ready-made');
      var y = 70.0;
      s.heading('Each chassis', y);
      for (final (i, c) in chassisIds.indexed) {
        await s.cell(_d(c, _natural[c]!, way: i + 2, parts: {'stripes': 'racing', 'decal': 'number'}), i * cw, y + 40, cw, ch, label: _chassisName[c]);
      }
      await s.cell(_d('kart', 'kart', way: 1), 4 * cw, y + 40, cw, ch, shot: 'cockpit', label: 'Cockpit (seat, wheel, pedals)');
      y += 40 + ch;
      s.heading('Each body (car chassis)', y);
      for (final (i, b) in bodyIds.indexed) {
        await s.cell(_d('car', b, way: (i + 3) % vehicleColorways.length, parts: {'stripes': 'side', 'decal': 'star'}), (i % 5) * cw, y + 40 + (i ~/ 5) * ch, cw, ch, label: _bodyName(b));
      }
      y += 40 + ch * 2;
      s.heading('Mix and match: every chassis (rows) with every body (columns)', y);
      for (final (r, c) in chassisIds.indexed) {
        for (final (k, b) in bodyIds.indexed) {
          final hl = c == 'monster' && b == 'speedboat';
          await s.cell(_d(c, b, way: (r + k) % vehicleColorways.length, parts: {'stripes': hl ? 'checker' : 'none'}), 10 + k * (sw - 60), y + 40 + r * sh, sw - 64, sh - 4, label: hl ? 'MONSTER + BOAT' : null);
        }
      }
      y += 40 + sh * grid;
      s.heading('Colourways (the world palette) with stripes and decals', y);
      const stripes = ['racing', 'side', 'flames', 'checker', 'retro', 'twoTone', 'wood', 'racing', 'flames', 'side'];
      const decals = ['number', 'star', 'bolt', 'heart', 'smile', 'wing', 'none', 'number', 'star', 'heart'];
      for (final (i, w) in vehicleColorways.indexed) {
        await s.cell(_d('car', 'sports', way: i, parts: {'stripes': stripes[i], 'decal': decals[i], 'number': raceNumbers[i]}), (i % 5) * cw, y + 40 + (i ~/ 5) * sh, cw, sh, label: w.label);
      }
      y += 40 + sh * 2;
      s.heading('Ready-made', y);
      for (final (i, d) in vehiclePresets.indexed) {
        await s.cell(d, (i % 5) * cw, y + 40 + (i ~/ 5) * ch, cw, ch, label: d.name);
      }
      await s.save('$out/vehicles.png');
    }
  }, timeout: const Timeout(Duration(minutes: 10)));
}
