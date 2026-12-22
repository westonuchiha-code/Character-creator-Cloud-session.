// Review sheet of the poke-through check (equip plan, build step 3):
// garments and the pieces under them posed in the game's moves, drawn
// on the graphics card, each in two colours (the one over light, the one
// under blue, the skin as it is), with every point that comes through
// marked red; each case close up where it is worst, and the whole body.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/equip_fit_sheet_test.dart --dart-define=OUT=../../review/equip
//   --dart-define=NAME=equip_fit_before.png names the file.
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test/equip_fit_common.dart';

const _out = String.fromEnvironment('OUT', defaultValue: '.');
const _name = String.fromEnvironment(
  'NAME',
  defaultValue: 'equip_fit_check.png',
);

// --dart-define=CASES='4|over|under|move|0.5;...' draws those instead
// (move '' for standing).
const _cases = String.fromEnvironment('CASES');

List<(int, String, String, String?, double)> get _chosen => _cases.isEmpty
    ? equipFitCases
    : [
        for (final c in _cases.split(';'))
          if (c.split('|') case [final b, final o, final u, final m, final t])
            (int.parse(b), o, u, m.isEmpty ? null : m, double.parse(t)),
      ];

const _bg = 0xFF3A3F47;
const _pw = 230, _ph = 300, _gap = 8, _labelH = 58;

/// The cases: (base, the garment over, what is under: a garment or
/// 'body', move, how far through it). First the ones that fit now (the
/// owner's Cola: tee sleeves under the track jacket; tops under jackets
/// and over trousers, let out to clear them), then listed clashes.
const equipFitCases = <(int, String, String, String?, double)>[
  (4, 'jacket jacket_track_stripe (open)', 'top tee_boxy_oversized', null, 0),
  (
    4,
    'jacket jacket_track_stripe (open)',
    'top tee_boxy_oversized',
    'run',
    0.3,
  ),
  (1, 'jacket jacket_crop_bomber', 'top sweat_crewneck_raglan', 'walk', 0.25),
  (7, 'jacket coat_long (open)', 'top shirt_flannel_tied', 'attack', 0.5),
  (5, 'top knit_crewneck_chunky', 'bottoms pants_cargo_baggy', 'kick', 0.5),
  (9, 'bottoms jeans_flared', 'socks tights_opaque', 'run', 0.3),
  (4, 'jacket jacket_bolero', 'top tee_long_pocket', null, 0),
  (8, 'jacket jacket_crop_moto (open)', 'top knit_crewneck_chunky', null, 0),
  (4, 'jacket jacket_track_stripe (open)', 'top jacket_crop_puffer', null, 0),
  (4, 'jacket jacket_windbreaker_colourblock', 'top jersey_hockey', null, 0),
  (4, 'jacket coat_long', 'top shirt_short_button', 'attack', 0.5),
  (10, 'bottoms leggings_plain', 'socks tights_opaque', 'walk', 0.75),
];

Camera _cam(Vector3 at, double span, double yaw) {
  const fov = 26.0;
  final dist = span / 2 / math.tan(fov / 2 * math.pi / 180);
  final cam = Camera(yaw: yaw, pitch: -0.05, fov: fov);
  cam.position = at - cam.forward * dist;
  return cam;
}

void _label(
  ui.Canvas c,
  String text,
  double x,
  double y,
  double w, {
  double size = 13,
  int colour = 0xFFFFFFFF,
}) {
  final tp = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        fontFamily: 'Inter',
        fontSize: size,
        fontWeight: FontWeight.bold,
        color: Color(colour),
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout(maxWidth: w);
  tp.paint(c, ui.Offset(x, y));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('poke-through cases', (t) async {
    await t.runAsync(() async {
      for (final w in ['Bold', 'Regular']) {
        final l = FontLoader('Inter');
        final f = File('/usr/share/fonts/opentype/inter/Inter-$w.otf');
        if (f.existsSync()) {
          l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
        }
        await l.load();
      }
      expect(await GpuRenderer.prepare(), isTrue);
      final r = GpuRenderer();
      final cells = <(String, ui.Image, ui.Image)>[];
      for (final (base, over, under, move, at) in _chosen) {
        final (baseName, d) = equipBases[base];
        final all = fitGarments(d);
        final pick = [
          for (final g in all)
            if (g.$1 == over || g.$1 == under) g,
        ];
        final fit = FitScene(d, pick);
        final i = pick.indexWhere((g) => g.$1 == over);
        final k = pick.indexWhere((g) => g.$1 == under);
        fit.pose(move, at);
        final hits = <Vector3>[];
        final s = fit.surface(i);
        final res = k < 0
            ? fit.bodyThrough(i, s, fit.zonePoints(), collect: hits)
            : fit.through(i, k, s, fit.points(k), collect: hits);
        // The look: skin as it is, under blue, over light; hidden zones
        // and what the one over covers left out.
        final hidden = {for (final g in pick) ...g.$3};
        final page = await imageFromArgb(
          fit.model.bodyPage,
          fit.model.pageSize,
          fit.model.pageSize,
        );
        for (final e in fit.zoneNodes.entries) {
          e.value
            ..visible = !hidden.contains(e.key)
            ..material = Surface(texture: page, lit: false);
        }
        fit.nodes[i].material = Surface(
          color: 0xFFE8E2D0,
          lit: false,
          doubleSided: true,
        );
        if (k >= 0) {
          final covered = pick[i].$5.covers.toSet();
          final keep = pick[k].$5.without(covered);
          fit.rig.root.children.remove(fit.nodes[k]);
          final n = fit.skinned(keep)
            ..material = Surface(color: 0xFF4A7BE0, lit: false);
          fit.pose(move, at);
          n.visible = true;
        }
        final dots = Node(name: 'dots');
        final dot = sphereMesh(0.006, segments: 6, rings: 4);
        for (final p in hits.take(400)) {
          dots.add(
            Node(
              mesh: dot,
              position: p,
              material: Surface(color: 0xFFFF2020, lit: false),
              depthBias: 0.01,
            ),
          );
        }
        fit.rig.root.add(dots);
        final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90)
          ..root.add(fit.rig.root);
        final h = fit.model.spec.height;
        final worst = res.where ?? Vector3(0, h * 0.5, 0);
        final yaw = math.atan2(worst.x, worst.z);
        final close = await r.renderImage(
          scene,
          _cam(worst, 0.45, yaw),
          FacetLook.ps1.render,
          width: _pw,
          height: _ph,
        );
        final whole = await r.renderImage(
          scene,
          _cam(Vector3(0, h * 0.5, 0), h * 1.15, yaw),
          FacetLook.ps1.render,
          width: _pw,
          height: _ph,
        );
        cells.add((
          '$baseName, ${move ?? 'standing'}\n$over\nover $under: '
              '${res.poked == 0 ? 'nothing comes through' : '${res.poked} of ${res.points} points, '
                        '${(res.deepest * 1000).toStringAsFixed(0)} mm'}'
              '${k >= 0 && pick[i].$5.clashes.contains(pick[k].$5.part.id) ? ' (listed clash)' : ''}',
          close,
          whole,
        ));
      }
      const per = 4;
      final rows = (cells.length / per).ceil();
      final w = per * (2 * _pw + 3 * _gap) + _gap;
      final h = rows * (_ph + _labelH + _gap) + 40;
      final rec = ui.PictureRecorder();
      final c = ui.Canvas(rec)
        ..drawRect(
          ui.Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
          ui.Paint()..color = const ui.Color(0xFF1C1F24),
        );
      _label(
        c,
        'Poke-through check: the garment over (light), what is under '
        '(blue: a piece, or the skin), what comes through (red)',
        10,
        8,
        w - 20.0,
        size: 18,
      );
      for (final (n, (text, a, b)) in cells.indexed) {
        final x = _gap + (n % per) * (2 * _pw + 3 * _gap);
        final y = 40 + (n ~/ per) * (_ph + _labelH + _gap);
        _label(c, text, x.toDouble(), y.toDouble(), 2 * _pw + _gap.toDouble());
        c.drawImage(
          a,
          ui.Offset(x.toDouble(), y + _labelH.toDouble()),
          ui.Paint(),
        );
        c.drawImage(
          b,
          ui.Offset((x + _pw + _gap).toDouble(), y + _labelH.toDouble()),
          ui.Paint(),
        );
      }
      final pic = rec.endRecording();
      final img = await pic.toImage(w, h);
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      Directory(_out).createSync(recursive: true);
      File('$_out/$_name').writeAsBytesSync(png!.buffer.asUint8List());
      // ignore: avoid_print
      print('wrote $_out/$_name');
      r.dispose();
    });
  });
}
