// Key-pose strips of the JRPG moves (moves_jrpg.dart): one PNG per move,
// Juno on a floor, eight moments across the move in big labelled cells,
// with a short sword in the right hand and a round shield on the left
// arm for the battle and down moves (the world moves hold nothing).
//
//   cd apps/character_creator && flutter test tool/jrpg_sheet_test.dart
//     --dart-define=OUT=/some/dir [--dart-define=ONLY=attack,guard]
//     [--dart-define=FRAMES=8] [--dart-define=BARE=true]
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/moves_jrpg.dart';
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Action;

const _out = String.fromEnvironment('OUT', defaultValue: 'jrpg-moves');
const _only = String.fromEnvironment('ONLY');
const _frames = int.fromEnvironment('FRAMES', defaultValue: 8);
const _bare = bool.fromEnvironment('BARE');
const _lookName = String.fromEnvironment('LOOK', defaultValue: 'ps1');

const _cellW = 300, _cellH = 400, _gap = 4, _head = 34, _foot = 22;
const _bg = 0xFF3A3F47;

Camera _camera(Vector3 target, double span, double yaw, {double fov = 26}) {
  final dist = span / 2 / math.tan(fov / 2 * math.pi / 180);
  final cam = Camera(yaw: yaw, pitch: -0.1, fov: fov);
  cam.position = target - cam.forward * dist;
  return cam;
}

TextPainter _text(String s, double size, {double? maxWidth}) => TextPainter(
  text: TextSpan(
    text: s,
    style: TextStyle(
      fontFamily: 'Sheet',
      fontSize: size,
      color: const Color(0xFFF2F2F4),
    ),
  ),
  textDirection: TextDirection.ltr,
)..layout(maxWidth: maxWidth ?? double.infinity);

Mesh _disc(double r, [int n = 28]) {
  final b = MeshBuilder();
  final c = b.vertex(0, 0, 0, 0, 1, 0, 0, 0);
  for (var i = 0; i <= n; i++) {
    final a = 2 * math.pi * i / n;
    b.vertex(math.cos(a) * r, 0, -math.sin(a) * r, 0, 1, 0, 0, 0);
  }
  for (var i = 0; i < n; i++) {
    b.triangle(c, c + 2 + i, c + 1 + i);
  }
  return b.build();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('jrpg move sheets', () async {
    final l = FontLoader('Sheet');
    for (final p in [
      r'C:\Windows\Fonts\arial.ttf',
      '/usr/share/fonts/opentype/inter/Inter-Regular.otf',
    ]) {
      final f = File(p);
      if (f.existsSync()) {
        l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
        break;
      }
    }
    await l.load();
    Directory(_out).createSync(recursive: true);

    final look = FacetLook.named(_lookName);
    final o = look.render.copyWith(fog: false);
    final design = facetBaseDesigns.firstWhere((d) => d.name == 'Juno');
    final r = Renderer();
    final groups = [
      ('battle', jrpgBattle, true),
      ('down', jrpgDown, true),
      ('limit', jrpgLimit, false),
      ('world', jrpgWorld, false),
    ];
    for (final (group, list, armedGroup) in groups) {
      for (final keyed in list) {
        if (_only.isNotEmpty && !_only.split(',').contains(keyed.id)) {
          continue;
        }
        final m = moveById(keyed.id)!;
        final armed = armedGroup && !_bare;
        final c = await instantiateFacet(
          FacetModel.holding(design.toSpec(), look, right: armed),
        );
        final carried = <Weapon>[
          if (armed) ...[
            await instantiateWeapon(
              buildWeaponModel(const WeaponDesign('shortSword'))!,
            ),
            await instantiateWeapon(
              buildWeaponModel(const WeaponDesign('roundShield'))!,
            ),
          ],
        ];
        for (final w in carried) {
          attachWeapon(c, w);
        }
        final rig = Character(
          'human',
          c.root,
          c.joints,
          c.rest,
          c.hipsY,
          liftRef: FacetCharacter.liftRef,
        );
        final clip = buildClip(m, rig);
        final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90);
        scene.root.add(
          Node(
            mesh: _disc(1.6),
            material: Surface(color: 0xFF5A6070, lit: false),
            position: Vector3(0, -0.003, 0),
            layer: -1,
          ),
        );
        scene.root.add(c.root);
        final h = c.model.spec.height;
        final lying = onFloorMoves.contains(m.id);

        final width = _gap + _frames * (_cellW + _gap);
        final height = _head + _cellH + _foot + _gap;
        final rec = ui.PictureRecorder();
        final canvas = ui.Canvas(rec)
          ..drawRect(
            ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
            ui.Paint()..color = const ui.Color(0xFF1C1F24),
          );
        _text(
          '${m.label}   [${m.id}]   ${m.duration.toStringAsFixed(2)} s, '
          '${m.loop ? 'loop' : 'once'}'
          '${armed ? ', sword + shield' : ''}',
          20,
        ).paint(canvas, const ui.Offset(8, 7));
        final keep = <ui.Image>[];
        for (var i = 0; i < _frames; i++) {
          final t = m.loop
              ? m.duration * i / _frames
              : m.duration * i / (_frames - 1);
          restPose(rig);
          clip.apply(t);
          c.animate(0);
          final pr = ui.PictureRecorder();
          r.paint(
            ui.Canvas(pr),
            const ui.Size(_cellW * 2.0, _cellH * 2.0),
            scene,
            _camera(
              Vector3(0, lying ? h * 0.3 : h * 0.52, 0),
              lying ? h * 1.6 : h * 1.3,
              armed ? -0.6 : 0.6,
            ),
            o,
          );
          final pic = pr.endRecording();
          final img = await pic.toImage(_cellW * 2, _cellH * 2);
          pic.dispose();
          keep.add(img);
          final x = _gap + i * (_cellW + _gap) + 0.0;
          canvas.drawImageRect(
            img,
            ui.Rect.fromLTWH(0, 0, _cellW * 2.0, _cellH * 2.0),
            ui.Rect.fromLTWH(x, _head + 0.0, _cellW + 0.0, _cellH + 0.0),
            ui.Paint()..filterQuality = ui.FilterQuality.medium,
          );
          _text(
            '${t.toStringAsFixed(2)} s',
            15,
          ).paint(canvas, ui.Offset(x + 4, _head + _cellH + 3.0));
          r.clearCache();
        }
        final sheet = await rec.endRecording().toImage(width, height);
        final bytes = await sheet.toByteData(format: ui.ImageByteFormat.png);
        File(
          '$_out/${group}_${m.id}.png',
        ).writeAsBytesSync(bytes!.buffer.asUint8List());
        sheet.dispose();
        for (final i in keep) {
          i.dispose();
        }
        for (final w in carried) {
          w.dispose();
        }
        c.dispose();
      }
    }
  }, timeout: const Timeout(Duration(minutes: 20)));
}
