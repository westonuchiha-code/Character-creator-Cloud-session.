// A review sheet of the non-anime creator's parts in one slot, each on both
// bodies, front and back, drawn from the exported .glb files read back.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/realistic_parts_sheet_test.dart --dart-define=OUT=/some/dir \
//     --dart-define=SLOT=bottom --dart-define=ONLY=jeans_star,capri
//
// WITH: other clothes for both, `slot:id,slot:id`. WAYS=true: each part's
// colourways instead. BUST=true: her with the chest at its smallest, middle
// and biggest (COLS=3). SIZE=small|large: the body sliders at that end.
// ABOVE=true: seen from over the shoulders. ZOOM=true: only that part of the body, larger.
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _out = String.fromEnvironment('OUT', defaultValue: 'build/ps2');
const _slot = String.fromEnvironment('SLOT', defaultValue: 'bottom');
const _only = String.fromEnvironment('ONLY');
const _with = String.fromEnvironment('WITH');
const _name = String.fromEnvironment('NAME', defaultValue: 'parts');
const _ways = bool.fromEnvironment('WAYS');
const _zoom = bool.fromEnvironment('ZOOM');
const _cols = int.fromEnvironment('COLS', defaultValue: 4);
// The body sliders at one end, for both bodies: small or large.
const _size = String.fromEnvironment('SIZE');
const _bustAt = [-1.0, 0.0, 1.0];
const _bg = 0xFF9A9CA2;

// Seen from over the shoulders.
const _above = bool.fromEnvironment('ABOVE');

// Her alone, a row of views for the chest slider at each end and the
// middle.
const _bust = bool.fromEnvironment('BUST');

RealisticDesign _sized(RealisticDesign d) {
  if (_size.isEmpty) return d;
  final v = _size == 'large' ? 1.0 : -1.0;
  return d.copyWith(
    tweaks: BodyTweaks.fromJson({
      for (final k in const ['bust', 'belly', 'muscle', 'legWidth']) k: v,
    }),
    shape: RBodyShape(waist: v, seat: v, thighs: v, calves: v),
  );
}

Node? _find(Node n, String name) {
  if (n.name == name) return n;
  for (final c in n.children) {
    final f = _find(c, name);
    if (f != null) return f;
  }
  return null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the parts of a slot on both bodies', () async {
    final l = FontLoader('Inter');
    final f = File('/usr/share/fonts/opentype/inter/Inter-Bold.otf');
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
    await l.load();
    expect(await GpuRenderer.prepare(), isTrue);
    final r = GpuRenderer();
    Directory(_out).createSync(recursive: true);
    final slot = PartSlot.values.byName(_slot);
    final want = _only.split(',').where((s) => s.isNotEmpty);
    final parts = [
      for (final p in lowParts)
        if (p.slot == slot && (want.isEmpty || want.any(p.id.contains)))
          for (var i = 0; i < (_bust ? 3 : 1); i++) p,
    ];
    final others = {
      for (final e in _with.split(',').where((s) => s.contains(':')))
        e.split(':').first: e.split(':').last,
    };

    // Where each slot is on the figure, and how much round it is seen.
    final (at, span) = !_zoom
        ? (0.5, 1.98)
        : switch (slot) {
            PartSlot.bottom || PartSlot.waist => (0.3, 1.16),
            PartSlot.underpants => (0.5, 0.72),
            PartSlot.shoes || PartSlot.socks => (0.07, 0.42),
            PartSlot.top || PartSlot.neck || PartSlot.bra => (0.7, 0.86),
            PartSlot.hair || PartSlot.head || PartSlot.face => (0.88, 0.56),
            _ => (0.5, 1.98),
          };
    const w = 190, h = 390, pad = 8.0, k = 2;
    // Each part: her front and back, his front and back.
    const cell = 4 * w + pad * 2;
    final cols = math.min(_cols, parts.length);
    final rows = (parts.length / cols).ceil();
    final width = cols * cell + pad, height = rows * (h + 34) + pad;
    final rec = ui.PictureRecorder();
    final c = ui.Canvas(rec)
      ..scale(k + 0.0)
      ..drawRect(
        ui.Rect.fromLTWH(0, 0, width, height),
        ui.Paint()..color = const ui.Color(_bg),
      );
    for (final (n, p) in parts.indexed) {
      final x0 = pad + (n % cols) * cell, y0 = pad + (n ~/ cols) * (h + 34);
      final notes = <int>[];
      for (var i = 0; i < 4; i++) {
        final sex = _ways
            ? (i.isEven ? RealisticSex.female : RealisticSex.male)
            : (i < 2 ? RealisticSex.female : RealisticSex.male);
        final way = _ways && i > 0 && i <= p.colorways.length
            ? p.colorways[i - 1].colors
            : const <String, int>{};
        final d = _sized(
          RealisticDesign(
            sex: _bust ? RealisticSex.female : sex,
            outfit: ROutfit.of(_bust ? RealisticSex.female : sex),
            tweaks: BodyTweaks(bust: _bust ? _bustAt[n % 3] : 0),
            clothes: {...others, p.slot.name: p.id},
            colors: way,
          ),
        );
        final e = exportRealisticBody(d, picture: 512, faces: false);
        notes.add((e.json['extras']! as Map)['triangles'] as int);
        final model = await loadGltfModel(e.glb, name: p.id);
        for (final (j, side) in const [
          ('upperArmL', 1.0),
          ('upperArmR', -1.0),
        ]) {
          _find(model.node, j)!.rotation = Quaternion.axisAngle(
            Vector3(0, 0, 1),
            side *
                (_zoom &&
                        const {
                          PartSlot.bottom,
                          PartSlot.underpants,
                        }.contains(slot)
                    ? 30
                    : 8) *
                math.pi /
                180,
          );
        }
        const fov = 22.0;
        final yaw = _bust
            ? const [0.0, 0.5, 1.0, math.pi / 2][i]
            : _ways || i.isEven
            ? 0.42
            : math.pi + 0.42;
        final cam = Camera(
          yaw: yaw,
          pitch: _above ? -0.95 : -0.05,
          fov: fov,
          near: 0.02,
        );
        cam.position =
            Vector3(0, d.spec.height * (_above ? 0.78 : at), 0) -
            cam.forward * (span / 2 / math.tan(fov / 2 * math.pi / 180));
        final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90)
          ..root.add(model.node);
        final img = await r.renderImage(
          scene,
          cam,
          FacetLook.clean.render.copyWith(fog: false),
          width: w * k,
          height: h * k,
        );
        r.clearCache();
        c.drawImageRect(
          img,
          ui.Rect.fromLTWH(0, 0, w * k + 0.0, h * k + 0.0),
          ui.Rect.fromLTWH(x0 + i * w, y0, w + 0.0, h + 0.0),
          ui.Paint()..filterQuality = ui.FilterQuality.medium,
        );
      }
      TextPainter(
          text: TextSpan(
            text:
                '${p.label}${_bust ? ', chest ${const ['smallest', 'medium', 'biggest'][n % 3]}' : ''}  (${notes.reduce(math.max)})',
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 17,
              color: Color(0xFF1C1F24),
            ),
          ),
          textDirection: TextDirection.ltr,
        )
        ..layout(maxWidth: 4.0 * w)
        ..paint(c, ui.Offset(x0 + 4, y0 + h + 4));
    }
    final out = await rec.endRecording().toImage(
      (width * k).round(),
      (height * k).round(),
    );
    final png = await out.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/$_name.png').writeAsBytesSync(png!.buffer.asUint8List());
  }, timeout: const Timeout(Duration(minutes: 10)));
}
