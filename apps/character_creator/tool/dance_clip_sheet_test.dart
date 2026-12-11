// Dance clip sheet: the worst clothes at the waist (top over trousers,
// the thighs) and the ankles (hems over shoes), in the dance frames that
// bend them most: to see where cloth cuts through cloth (sorted
// triangles, no depth buffer). Close up, PS1 and clean, four a row.
//
//   flutter test tool/dance_clip_sheet_test.dart --dart-define=OUT=/some/dir
//       (--dart-define=OUTFITS=Kei:top:bottom:shoes,...
//        --dart-define=WAIST=runningMan:1.93,...  the waist's frames
//        --dart-define=ANKLE=creep:0.13,...       the ankles'
//          (stand:0 is the rest pose; a column per frame)
//        --dart-define=VIEW=90: the ankles seen from that many degrees
//          round from the front (55 by default; 90 the side)
//        --dart-define=COLS=4: at most this many frames a row (more
//          frames go on to the next row)
//        --dart-define=SCAN=frames: prints the dance frames that cut
//          most, for the first outfit, instead
//        --dart-define=SCAN=tops: prints every top over the first
//          outfit's trousers, the worst at the waist first)
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/moves_dance.dart';
import 'package:character_creator/src/moves_picker.dart';
import 'package:character_kit/facet.dart';
import 'package:character_kit/src/facet/ankle_check.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const cell = 0.0 + int.fromEnvironment('CELL', defaultValue: 260);
const sky = 0xFF2B44C8; // a loud blue, so holes show.

const _outfits = String.fromEnvironment(
  'OUTFITS',
  defaultValue:
      'Kei:hoodie:baggyPants:skate,'
      'Juno:tee:jeans_flared:platform,'
      'Juno:tee:pants_jogger_cuffed:shoe_skate_puffy,'
      'Juno:tee:jeans_skinny:shoe_work_boot_timber',
);
const _waist = String.fromEnvironment(
  'WAIST',
  defaultValue: 'runningMan:1.93,cabbagePatch:0.97,creep:0.13,bizMarkie:0.9',
);
const _ankle = String.fromEnvironment(
  'ANKLE',
  defaultValue: 'runningMan:1.93,cabbagePatch:0.97,creep:0.13,bizMarkie:0.9',
);

const _view = 0.0 + int.fromEnvironment('VIEW', defaultValue: 55);
const _cols = int.fromEnvironment('COLS', defaultValue: 4);

List<(String, double)> _frames(String s) => [
  for (final e in s.split(','))
    (e.split(':')[0], double.parse(e.split(':')[1])),
];

CharacterDesign _design(List<String> p) {
  var d = facetBaseDesigns.firstWhere((d) => d.name == p[0]);
  if (p[1] != '-') d = d.copyWith(top: p[1]);
  return d.copyWith(bottom: p[2], shoes: p[3]);
}

void _pose(FacetCharacter c, String move, double at) {
  c.restPose();
  // ('stand': the rest pose, to see the normal look beside the dances.)
  if (move.isEmpty || move == 'stand') return;
  final m = moveById(move)!;
  Animator({m.id: buildClip(m, rigOf(c))})
    ..play(m.id, fade: 0, from: at)
    ..update(0);
}

Camera _orbit(Vector3 t, double deg, double lift, double dist) {
  final a = deg * math.pi / 180;
  return Camera(
    position: t + Vector3(math.sin(a) * dist, lift, math.cos(a) * dist),
    yaw: a,
    pitch: -math.atan2(lift, dist),
    fov: 30,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: '.');
  const scan = String.fromEnvironment('SCAN');
  final outfits = [for (final e in _outfits.split(',')) e.split(':')];

  test('scan frames', () async {
    if (scan != 'frames') return;
    final c = await buildFacet(_design(outfits.first).toSpec());
    c.restPose();
    final w0 = waistCrossing(c), a0 = hemShoeCrossing(c);
    final waist = <(double, String)>[], ankle = <(double, String)>[];
    for (final m in danceMoves) {
      for (var t = 0.0; t < m.duration - 1e-6; t += 0.1) {
        _pose(c, m.id, t);
        final at = '${m.id}:${t.toStringAsFixed(2)}';
        waist.add((waistCrossing(c) - w0, at));
        ankle.add((hemShoeCrossing(c) - a0, at));
      }
    }
    for (final l in [waist, ankle]) {
      l.sort((a, b) => b.$1.compareTo(a.$1));
    }
    String top(List<(double, String)> l) => [
      for (final (v, at) in l.take(12)) '$at (${(v * 100).round()} cm)',
    ].join('\n  ');
    // ignore: avoid_print
    print('${outfits.first.join(' ')}\nwaist:\n  ${top(waist)}\n'
        'ankle:\n  ${top(ankle)}');
  }, timeout: const Timeout(Duration(minutes: 30)));

  test('scan tops', () async {
    if (scan != 'tops') return;
    final p = outfits.first;
    final base = facetBaseDesigns.firstWhere((d) => d.name == p[0]);
    final rows = <(double, String)>[];
    for (final t in FacetParts.fitting(PartSlot.top, base.body)) {
      final d = _design([p[0], t.id, p[2], p[3]]);
      if (d.validate().isNotEmpty) continue;
      final c = await buildFacet(d.toSpec());
      c.restPose();
      final w0 = waistCrossing(c);
      var sum = 0.0;
      for (final (m, at) in _frames(_waist)) {
        _pose(c, m, at);
        sum += (waistCrossing(c) - w0) * 100;
      }
      rows.add((sum, '${t.id}  ${sum.toStringAsFixed(0)} cm'));
      c.dispose();
    }
    rows.sort((a, b) => b.$1.compareTo(a.$1));
    // ignore: avoid_print
    print(rows.take(25).map((r) => r.$2).join('\n'));
  }, timeout: const Timeout(Duration(minutes: 30)));

  test('dance clip sheet', () async {
    if (scan.isNotEmpty) return;
    final l = FontLoader('Inter');
    var f = File('/usr/share/fonts/opentype/inter/Inter-Regular.otf');
    if (!f.existsSync()) f = File(r'C:\Windows\Fonts\segoeui.ttf');
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
    await l.load();
    final waist = _frames(_waist), ankle = _frames(_ankle);
    final cols = math.min(_cols, math.max(waist.length, ankle.length));
    // (Frames past [cols] go on to rows of their own, under the first.)
    int rowsOf(List<(String, double)> f) => (f.length / cols).ceil();
    final perOutfit = rowsOf(waist) + rowsOf(ankle);
    const label = 16.0;
    for (final look in [FacetLook.ps1, FacetLook.clean]) {
      // Each outfit: a row (or more) of the waist, then of the ankles.
      final rows = outfits.length * perOutfit;
      final w = cell * cols, h = rows * (cell + label);
      final rec = ui.PictureRecorder();
      final canvas = ui.Canvas(rec)
        ..drawRect(
          ui.Rect.fromLTWH(0, 0, w, h),
          ui.Paint()..color = const ui.Color(0xFF101014),
        );
      final r = Renderer();
      final o = look.render.copyWith(fog: false);
      for (final (i, p) in outfits.indexed) {
        final d = _design(p);
        expect(d.validate(), isEmpty, reason: p.join(' '));
        final c = await buildFacet(d.toSpec(), look: look);
        final scene = Scene(
          sky: sky,
          ambient: 0xFFB4B4B8,
          sunDirection: Vector3(0.45, -0.6, -0.66),
          sunColor: 0xFF5C5A54,
          fogNear: 50,
          fogFar: 90,
        )..root.add(c.root);
        c.restPose();
        final w0 = waistCrossing(c), a0 = hemShoeCrossing(c);
        for (final (row, frames, atWaist) in [
          (i * perOutfit, waist, true),
          (i * perOutfit + rowsOf(waist), ankle, false),
        ]) {
          final cm = <String>[];
          for (final (k, (move, at)) in frames.indexed) {
            _pose(c, move, at);
            cm.add(
              '$move ${at.toStringAsFixed(2)}: '
              '${((atWaist ? waistCrossing(c) - w0 : hemShoeCrossing(c) - a0) * 100).round()}',
            );
            final target = atWaist
                ? waistCentre(c)
                : shoesCentre(c, side: 1) + Vector3(0, 0.07, 0);
            canvas.save();
            canvas.translate(
              (k % cols) * cell,
              (row + k ~/ cols) * (cell + label) + label,
            );
            canvas.clipRect(ui.Rect.fromLTWH(0, 0, cell - 2, cell - 2));
            r.paint(
              canvas,
              ui.Size(cell - 2, cell - 2),
              scene,
              atWaist
                  ? _orbit(target, 35, 0.1, 1.25)
                  : _orbit(target, _view, 0.25, 1.0),
              o,
            );
            canvas.restore();
          }
          if (look == FacetLook.ps1) {
            // ignore: avoid_print
            print('${atWaist ? 'WAIST' : 'ANKLE'} ${p.join(' ')}: ${cm.join(', ')}');
          }
          final pb =
              ui.ParagraphBuilder(
                  ui.ParagraphStyle(fontFamily: 'Inter', fontSize: 10),
                )
                ..pushStyle(ui.TextStyle(color: const ui.Color(0xFFF2F2F4)))
                ..addText(
                  '${atWaist ? 'WAIST' : 'ANKLE'}  ${p.join(' / ')}   '
                  '(cut beyond standing, cm) ${cm.join(', ')}',
                );
          final para = pb.build()
            ..layout(ui.ParagraphConstraints(width: w - 8));
          canvas.drawParagraph(para, ui.Offset(4, row * (cell + label) + 2));
        }
        r.clearCache();
        scene.root.children.remove(c.root);
        c.dispose();
      }
      final img = await rec.endRecording().toImage(w.round(), h.round());
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      Directory(out).createSync(recursive: true);
      final name = look == FacetLook.ps1 ? 'ps1' : 'clean';
      File('$out/dance_clip_$name.png')
          .writeAsBytesSync(png!.buffer.asUint8List());
    }
  }, timeout: const Timeout(Duration(minutes: 20)));
}
