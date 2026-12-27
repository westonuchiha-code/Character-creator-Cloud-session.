// What goes through what in the dances: every dance on every base
// character, the two slider extremes and the realistic bodies, measured
// on the skin itself (clothes and all). A point of a fore arm, hand,
// shin or foot inside the torso, the head, a thigh or the other limb is
// a hit; its depth is how far it is from the surface it went through,
// less what the same point is in standing still.
//
//   flutter test tool/dance_body_scan_test.dart --dart-define=OUT=<dir>
//       (--dart-define=ONLY=creep,wop   these dances
//        --dart-define=BODY='Juno;Bo'    these bodies
//        --dart-define=FPS=15
//        --dart-define=SHOW='creep:Juno:0.4,...'  draws those moments
//          instead, each from the front, the side and close to the hit,
//          to <dir>/dance_look.png
//        --dart-define=NAME=dance_look)
//
// Writes <dir>/dance_clips.tsv: dance, body, pair, depth in cm, when; and
// <dir>/dance_motion.tsv: what making room must not spoil: the lowest any
// shoe goes (cm), how far the feet travel while they are down (cm), and
// the sharpest jolt of an arm or a leg (degrees a frame, a frame).
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/moves_dance.dart';
import 'package:character_creator/src/moves_picker.dart' show rigOf;
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test/dance_body_common.dart';
import '../test/equip_fit_common.dart' show equipBases;

const _out = String.fromEnvironment('OUT');
const _only = String.fromEnvironment('ONLY');
const _body = String.fromEnvironment('BODY');
const _show = String.fromEnvironment('SHOW');
const _name = String.fromEnvironment('NAME', defaultValue: 'dance_look');
const _fps = int.fromEnvironment('FPS', defaultValue: 15);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('the moments asked for', () async {
    if (_show.isEmpty) return;
    const cell = 230.0, cols = 9;
    final shots = [for (final e in _show.split(',')) e.split(':')];
    final designs = {
      for (final d in facetBaseDesigns) d.name: d,
      for (final (name, d) in equipBases) name: d,
    };
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    final rows = (shots.length * 3 / cols).ceil();
    final r = Renderer();
    for (final (i, s) in shots.indexed) {
      final c = await buildFacet(designs[s[1].replaceAll(';', ',')]!.toSpec());
      final rig = rigOf(c);
      restPose(rig);
      buildClip(moveById(s[0])!, rig).apply(double.parse(s[2]));
      final scene = Scene(
        sky: 0xFF8A8FA0,
        ambient: 0xFFB4B4B8,
        sunDirection: Vector3(0.45, -0.6, -0.66),
        sunColor: 0xFF5C5A54,
        fogNear: 50,
        fogFar: 90,
      )..root.add(c.root);
      final tall = c.hipsY / 0.865;
      for (final (k, (deg, y, dist)) in [
        (0.0, 0.9, 3.6),
        (90.0, 0.9, 3.6),
        (35.0, 0.65, 1.7),
      ].indexed) {
        final n = i * 3 + k;
        final a = deg * math.pi / 180;
        final at = Vector3(0, y * tall, 0);
        canvas.save();
        canvas.translate((n % cols) * cell, (n ~/ cols) * cell);
        canvas.clipRect(const ui.Rect.fromLTWH(0, 0, cell - 2, cell - 2));
        r.paint(
          canvas,
          const ui.Size(cell - 2, cell - 2),
          scene,
          Camera(
            position:
                at +
                Vector3(math.sin(a) * dist, 0.1, math.cos(a) * dist) * tall,
            yaw: a,
            pitch: -0.03,
            fov: 34,
          ),
          FacetLook.clean.render.copyWith(fog: false),
        );
        canvas.restore();
      }
      scene.root.children.remove(c.root);
      r.clearCache();
      c.dispose();
    }
    final img = await rec.endRecording().toImage(
      (cell * cols).round(),
      (cell * rows).round(),
    );
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/$_name.png').writeAsBytesSync(png!.buffer.asUint8List());
  }, timeout: Timeout.none);

  test('what goes through what in the dances', () {
    if (_show.isNotEmpty) return;
    final rows = <(String, String, String, double, double)>[];
    final motion = <String>[];
    for (final MapEntry(key: name, value: make) in danceBodies().entries) {
      if (_body.isNotEmpty && !_body.split(';').contains(name)) continue;
      final body = DanceBody(make());
      for (final m in danceMoves) {
        if (_only.isNotEmpty && !_only.split(',').contains(m.id)) continue;
        final clip = buildClip(m, body.c);
        final (low, slide, jolt, where) = danceMotion(body, clip);
        motion.add(
          '${m.id}\t$name\t${low.toStringAsFixed(2)}\t'
          '${slide.toStringAsFixed(1)}\t${jolt.toStringAsFixed(1)}\t$where',
        );
        final deep = <String, (double, double)>{};
        final n = (m.duration * _fps).ceil();
        for (var i = 0; i < n; i++) {
          final t = m.duration * i / n;
          restPose(body.c);
          clip.apply(t);
          for (final e in body.check().entries) {
            if (e.value > (deep[e.key]?.$1 ?? 0)) deep[e.key] = (e.value, t);
          }
        }
        for (final e in deep.entries) {
          rows.add((m.id, name, e.key, e.value.$1 * 100, e.value.$2));
        }
      }
    }
    rows.sort((a, b) => b.$4.compareTo(a.$4));
    final text = [
      'dance\tid\tbody\twhat\tcm\tat',
      for (final r in rows)
        '${danceLabel(r.$1)}\t${r.$1}\t${r.$2}\t${r.$3}\t'
            '${r.$4.toStringAsFixed(1)}\t${r.$5.toStringAsFixed(2)}',
    ].join('\n');
    if (_out.isNotEmpty) {
      final tag = _body.isEmpty
          ? ''
          : '_${_body.replaceAll(RegExp(r'\W+'), '_')}';
      File('$_out/dance_clips$tag.tsv').writeAsStringSync('$text\n');
      File('$_out/dance_motion$tag.tsv')
          .writeAsStringSync('${motion.join('\n')}\n');
    }
    // ignore: avoid_print
    print(text.split('\n').take(25).join('\n'));
  }, timeout: Timeout.none);
}
