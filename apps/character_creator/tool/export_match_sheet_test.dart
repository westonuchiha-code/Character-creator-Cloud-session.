// Stage against export: a few moves whose hands the stage fits to the
// figure (kneel, clap, leanWall, drinkPotion, swordCut), each at a few
// moments, on the Small, Large and Mini frames: the stage's character
// playing the move, beside the exported .glb (the app's own export job)
// read back with engine3d and playing its clip of the same name.
//
//   cd apps/character_creator && flutter test tool/export_match_sheet_test.dart
//     --dart-define=OUT=/some/dir [--dart-define=MOVES=kneel,clap]
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/moves/gear_moves.dart' show gearMove;
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Action;

import '../test/equip_fit_common.dart' show equipBases;

const _out = String.fromEnvironment('OUT', defaultValue: 'build/export_match');
const _only = String.fromEnvironment('MOVES');
const _cell = 230, _gap = 4, _head = 30, _label = 18;
const _bg = 0xFF3A3F47;

/// The moves (a row each), the moment shown (seconds) and the camera's
/// yaw.
const _moves = <String, (double, double)>{
  'kneel': (1.2, -1.1),
  'clap': (0.3, -0.5),
  'leanWall': (3.37, -0.6),
  'drinkPotion': (0.87, -0.9),
  'swordCut': (0.8, -0.7),
};

const _bodies = ['Small frame', 'Large frame', 'Mini frame'];

TextPainter _text(String s, double size, double width) => TextPainter(
  text: TextSpan(
    text: s,
    style: TextStyle(
      fontFamily: 'Sheet',
      fontSize: size,
      color: const Color(0xFFF2F2F4),
    ),
  ),
  textDirection: TextDirection.ltr,
)..layout(maxWidth: width);

final _r = Renderer();

Future<ui.Image> _shot(Node root, double h, double yaw) async {
  final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90)..root.add(root);
  final target = Vector3(0, h * 0.45, 0.1 * h);
  final span = h * 1.15;
  const fov = 26.0;
  final cam = Camera(yaw: yaw, pitch: -0.1, fov: fov);
  cam.position =
      target - cam.forward * (span / 2 / math.tan(fov / 2 * math.pi / 180));
  final pr = ui.PictureRecorder();
  _r.paint(
    ui.Canvas(pr),
    const ui.Size(_cell * 2.0, _cell * 2.0),
    scene,
    cam,
    FacetLook.ps1.render.copyWith(fog: false),
  );
  final pic = pr.endRecording();
  final img = await pic.toImage(_cell * 2, _cell * 2);
  pic.dispose();
  scene.root.children.remove(root);
  return img;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('stage against export sheet', () async {
    final l = FontLoader('Sheet');
    for (final f in [
      File(r'C:\Windows\Fonts\arial.ttf'),
      File('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'),
    ]) {
      if (f.existsSync()) {
        l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
        break;
      }
    }
    await l.load();
    final ids = _only.isEmpty ? _moves.keys.toList() : _only.split(',');
    // Rows: the moves; columns: per body, the stage then the export.
    final width = _gap + _bodies.length * 2 * (_cell + _gap);
    final height = _head + ids.length * (_cell + _label + _gap) + _gap;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec)
      ..drawRect(
        ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
        ui.Paint()..color = const ui.Color(0xFF1C1F24),
      );
    _text(
      'Each pair: the stage (left), the exported .glb read back (right; '
      'its sword is a .glb of its own, not drawn)',
      16,
      width - 10.0,
    ).paint(canvas, const ui.Offset(8, 6));
    final keep = <ui.Image>[];
    for (final (body, name) in _bodies.indexed) {
      final bare = equipBases.firstWhere((b) => b.$1 == name).$2;
      // (swordCut with a sword in the hand, the rest bare-handed)
      final armed = bare.withWeapon(
        WeaponCarry.rightHand,
        const WeaponDesign('shortSword', 'steel'),
      );
      for (final design in [bare, armed]) {
        final job = (design.toJson(), FacetLook.ps1.index);
        final model = buildModelJob(job);
        final c = await instantiateFacet(model);
        final weapon = design.rightHand == null
            ? null
            : await instantiateWeapon(buildWeaponModel(design.rightHand!)!);
        if (weapon != null) attachWeapon(c, weapon);
        final rig = Character(
          'human',
          c.root,
          c.joints,
          c.rest,
          c.hipsY,
          liftRef: FacetCharacter.liftRef,
        );
        final loaded = await loadGltfModel(
          facetGlbAllMovesJob(job),
          name: 'export',
        );
        final h = model.spec.height;
        for (final (row, id) in ids.indexed) {
          if ((id == 'swordCut') != (weapon != null)) continue;
          final (t, yaw) = _moves[id]!;
          for (final exported in [false, true]) {
            final ui.Image img;
            if (exported) {
              final clip = loaded.animations[id]!;
              clip.apply(math.min(t, clip.duration - 1e-4));
              updateSkins(loaded.node);
              img = await _shot(loaded.node, h, yaw);
            } else {
              final m = gearMove(
                moveById(id)!,
                sword: weapon != null,
                shield: false,
                loadout: designLoadout(design),
              );
              restPose(rig);
              buildClip(m, rig).apply(math.min(t, m.duration - 1e-4));
              c.animate(0);
              img = await _shot(c.root, h, yaw);
            }
            keep.add(img);
            final col = body * 2 + (exported ? 1 : 0);
            final x = _gap + col * (_cell + _gap) + 0.0;
            final y = _head + row * (_cell + _label + _gap) + 0.0;
            canvas.drawImageRect(
              img,
              ui.Rect.fromLTWH(0, 0, _cell * 2.0, _cell * 2.0),
              ui.Rect.fromLTWH(x, y, _cell + 0.0, _cell + 0.0),
              ui.Paint()..filterQuality = ui.FilterQuality.medium,
            );
            _text(
              '$name, $id ${t.toStringAsFixed(2)} s: '
              '${exported ? 'export' : 'stage'}',
              11,
              _cell - 4.0,
            ).paint(canvas, ui.Offset(x + 2, y + _cell + 2.0));
          }
        }
        _r.clearCache();
        weapon?.dispose();
        c.dispose();
      }
    }
    final sheet = await rec.endRecording().toImage(width, height);
    final bytes = await sheet.toByteData(format: ui.ImageByteFormat.png);
    Directory(_out).createSync(recursive: true);
    File('$_out/export_match.png')
        .writeAsBytesSync(bytes!.buffer.asUint8List());
    sheet.dispose();
    for (final i in keep) {
      i.dispose();
    }
    // ignore: avoid_print
    print('-> $_out/export_match.png');
  }, timeout: const Timeout(Duration(minutes: 20)));
}
