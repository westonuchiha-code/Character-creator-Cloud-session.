// Review sheets of the hands a game switches (EXPORTS.md, Hands;
// Loadouts): a character exported with other loadouts' clips, read back
// and played as a game plays it, each clip's hands shown as its extras
// say (`hands`: the shape's node made visible and given skin 0, the
// others hidden and on the hidden hands' skin). Per base a row; a column
// a clip: idle (open), drinkPotion (a fist round the bottle),
// battleIdle@sword (right fist), battleIdle@dualSword (two fists),
// vapeCast@vape (the claw).
//
//   flutter test tool/hands_sheet_test.dart --enable-impeller \
//     --enable-flutter-gpu --dart-define=OUT=/some/dir
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/graphics_safety.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _out = String.fromEnvironment('OUT', defaultValue: '.');

const _bg = 0xFF3A3F47;
const _tile = 200, _gap = 6, _top = 60, _left = 110;

void _text(
  ui.Canvas c,
  String t,
  double x,
  double y,
  double w,
  double size, {
  int color = 0xFFFFFFFF,
}) {
  final tp = TextPainter(
    text: TextSpan(
      text: t,
      style: TextStyle(
        fontFamily: 'Inter',
        fontSize: size,
        fontWeight: FontWeight.bold,
        color: Color(color),
      ),
    ),
    textDirection: TextDirection.ltr,
    maxLines: 1,
    ellipsis: '…',
  )..layout(maxWidth: w);
  tp.paint(c, ui.Offset(x + (w - tp.width) / 2, y));
}

Node? _find(Node n, String name) {
  if (n.name == name) return n;
  for (final c in n.children) {
    final f = _find(c, name);
    if (f != null) return f;
  }
  return null;
}

/// The clips shown: move id, the loadout of a variant (none: the
/// character's own), when in it (of its length).
const _clips = [
  ('idle', null, 0.3),
  ('drinkPotion', null, 0.45),
  ('battleIdle', Loadout.sword, 0.3),
  ('battleIdle', Loadout.dualSword, 0.3),
  ('vapeCast', Loadout.vape, 0.55),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('hands switched per clip, from the file', () async {
    final l = FontLoader('Inter');
    final f = File('/usr/share/fonts/opentype/inter/Inter-Bold.otf');
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
    await l.load();
    await GpuRenderer.prepare();
    final bases = [
      for (final d in facetBaseDesigns) (d.body, d),
      (
        'kei_extreme_tall',
        keiDesign.copyWith(
          proportions: const Proportions(
            height: Proportions.max,
            head: Proportions.min,
            legs: Proportions.max,
            build: Proportions.min,
          ),
        ),
      ),
    ];
    Directory(_out).createSync(recursive: true);
    final r = GpuRenderer();
    final w = _left + _clips.length * (_tile + _gap) + _gap;
    final ht = _top + bases.length * (_tile + _gap + 16) + _gap;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec)
      ..drawRect(
        ui.Rect.fromLTWH(0, 0, w.toDouble(), ht.toDouble()),
        ui.Paint()..color = const ui.Color(0xFF1C1F24),
      );
    _text(
      canvas,
      'Hands from the .glb, switched as each clip\'s extras say '
      '(bare-handed characters, all loadouts)',
      0,
      8,
      w.toDouble(),
      18,
    );
    for (final (k, (id, lo, _)) in _clips.indexed) {
      _text(
        canvas,
        lo == null ? id : '$id@${lo.name}',
        (_left + k * (_tile + _gap)).toDouble(),
        36,
        _tile.toDouble(),
        13,
      );
    }
    for (final (row, (name, d)) in bases.indexed) {
      final model = buildModelJob((d.toJson(), FacetLook.ps1.index));
      final rig = facetRig(model, skinned: true);
      final own = {'L': model.handL.name, 'R': model.handR.name};
      final clips = [
        for (final (id, lo, _) in _clips)
          lo == null
              ? bakeGlbClip(id, rig, handShapes: own)
              : bakeGlbClip(
                  id,
                  rig,
                  sword: lo != Loadout.vape,
                  loadout: lo,
                  named: true,
                ),
      ];
      final glb = exportFacetGlb(model, clips: clips);
      final loaded = await loadGltfModel(glb, name: name);
      final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90)
        ..root.add(loaded.node);
      // The two skins as the file has them: a shown hand's and a hidden
      // one's.
      Skin skinOf(String n) => _find(
        loaded.node,
        n,
      )!.children.firstWhere((c) => c.mesh != null).skin!;
      final shownSkin = skinOf('mesh_body');
      final hiddenSkin = skinOf(
        'mesh_hand_L_${model.handL == HandShape.fist ? 'open' : 'fist'}',
      );
      final skin0 = (
        [...shownSkin.joints],
        [for (final m in shownSkin.inverseBind) m.clone()],
      );
      final skin1 = (
        [...hiddenSkin.joints],
        [for (final m in hiddenSkin.inverseBind) m.clone()],
      );
      final extras =
          jsonDecode(
                utf8.decode(
                  glb.sublist(
                    20,
                    20 + ByteData.sublistView(glb).getUint32(12, Endian.little),
                  ),
                ),
              )['extras']
              as Map;
      final clipExtras = (extras['clips'] as Map).cast<String, Map>();
      final spec = d.toSpec();
      const fov = 30.0;
      final cam = Camera(yaw: 0.45, pitch: -0.08, fov: fov);
      final span = spec.height * 0.62;
      cam.position =
          Vector3(0, spec.height * 0.68, 0) -
          cam.forward * (span / 2 / math.tan(fov / 2 * math.pi / 180));
      final y = (_top + row * (_tile + _gap + 16)).toDouble();
      _text(canvas, d.name, 0, y + _tile / 2 - 8, _left - 4.0, 14);
      for (final (k, c) in clips.indexed) {
        // A game: show the clip's hands.
        final hands = (clipExtras[c.name]!['hands'] as Map)
            .cast<String, String>();
        for (final side in const ['L', 'R']) {
          for (final s in facetHandShapes) {
            final node = _find(loaded.node, 'mesh_hand_${side}_${s.name}')!;
            final show = hands[side] == s.name;
            node.visible = show;
            final skin = node.children.firstWhere((n) => n.mesh != null).skin!;
            final (joints, ibm) = show ? skin0 : skin1;
            skin.joints.setAll(0, joints);
            skin.inverseBind.setAll(0, ibm);
          }
        }
        final clip = loaded.animations[c.name]!..loop = false;
        clip.apply(c.duration * _clips[k].$3);
        final x = (_left + k * (_tile + _gap)).toDouble();
        final img = await r.renderImage(
          scene,
          cam,
          GraphicsSafety.stage(FacetLook.ps1),
          width: _tile,
          height: _tile,
        );
        canvas.drawImage(img, ui.Offset(x, y), ui.Paint());
        _text(
          canvas,
          'L ${hands['L']}, R ${hands['R']}',
          x,
          y + _tile + 1,
          _tile.toDouble(),
          11,
          color: 0xFFE0B070,
        );
      }
    }
    final pic = rec.endRecording();
    final out = await pic.toImage(w, ht);
    final png = await out.toByteData(format: ui.ImageByteFormat.png);
    final file = File('$_out/hands_switched.png')
      ..writeAsBytesSync(png!.buffer.asUint8List());
    // ignore: avoid_print
    print(file.path);
  }, timeout: const Timeout(Duration(minutes: 20)));
}
