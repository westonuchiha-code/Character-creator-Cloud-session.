// Hats seen from behind in moves that tip the head: every hat (or HATS)
// over one hair (HAIR) on one body, a row a hat, a column a move's frame.
//
//   flutter test tool/hat_back_sheet_test.dart --dart-define=OUT=/some/dir
//     [--dart-define=HATS=hat_wizard,hat_top] [--dart-define=HAIR=bob]
//     [--dart-define=BODY=slim] [--dart-define=LOOK=ps1] [NAME=hat_backs]
//     [PITCH=-0.1] (the camera's, radians: below 0 looks down)
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_creator/src/graphics_safety.dart';
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

const _out = String.fromEnvironment('OUT', defaultValue: '.');
const _hats = String.fromEnvironment('HATS');
const _hair = String.fromEnvironment('HAIR', defaultValue: 'sideBraid');
const _body = String.fromEnvironment('BODY', defaultValue: 'slim');
const _look = String.fromEnvironment('LOOK', defaultValue: 'ps1');
const _name = String.fromEnvironment('NAME', defaultValue: 'hat_backs');
const _pitch = String.fromEnvironment('PITCH', defaultValue: '-0.1');
const _cell = 210;

/// (move, share of it, yaw of the view: 0 from the front)
const _shots = [
  ('run', 0.0, math.pi),
  ('run', 0.25, math.pi),
  ('run', 0.5, math.pi - 0.6),
  ('jumpBig', 0.3, math.pi),
  ('jumpBig', 0.5, math.pi),
  ('jumpBig', 0.7, math.pi + 0.6),
  ('run', 0.25, math.pi / 2),
  ('run', 0.25, 0.0),
];

Matrix4 _world(Node root, Node to) {
  var m = Matrix4.identity();
  root.visit(Matrix4.identity(), (n, w) {
    if (identical(n, to)) m = w;
  });
  return m;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('hats from behind', () async {
    final only = _hats.isEmpty ? null : _hats.split(',').toSet();
    final hats = [
      for (final p in FacetParts.inSlot(PartSlot.head))
        if (p is AccessoryPart && p.hatLine != null)
          if (only?.contains(p.id) ?? true) p,
    ];
    final base = facetBaseDesigns.firstWhere((d) => d.body == _body);
    final look = FacetLook.values.byName(_look);
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    for (final (row, hat) in hats.indexed) {
      final d = base.copyWith(
        hair: _hair,
        proportions: const Proportions(height: 0.94, head: 1.08),
        accessories: {PartSlot.head: hat.id},
      );
      final spec = d.toSpec();
      final c = await instantiateFacet(FacetModel.build(spec, look));
      final rig = Character(
        'human',
        c.root,
        c.joints,
        c.rest,
        c.hipsY,
        liftRef: FacetCharacter.liftRef,
      );
      for (final (col, (move, share, yaw)) in _shots.indexed) {
        final clip = buildClip(moveById(move)!, rig);
        restPose(rig);
        clip.apply(clip.duration * share);
        c.animate(0);
        final head = _world(c.root, c.joints['head']!).getTranslation();
        final span = spec.head.height * 2.2;
        const fov = 26.0;
        final cam = Camera(yaw: yaw, pitch: double.parse(_pitch), fov: fov);
        final at = head + Vector3(0, spec.head.height * 0.75, 0);
        cam.position =
            at - cam.forward * (span / 2 / math.tan(fov * math.pi / 360));
        final scene = Scene(sky: 0xFFE040E0, fogNear: 50, fogFar: 90)
          ..root.add(c.root);
        final r = Renderer();
        final img = await r.renderImage(
          scene,
          cam,
          GraphicsSafety.stage(look),
          width: _cell,
          height: _cell,
        );
        scene.root.children.remove(c.root);
        r.clearCache();
        canvas.drawImage(
          img,
          ui.Offset(col * _cell.toDouble(), row * _cell.toDouble()),
          ui.Paint(),
        );
      }
      c.dispose();
    }
    final img = await rec.endRecording().toImage(
      _cell * _shots.length,
      _cell * hats.length,
    );
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    Directory(_out).createSync(recursive: true);
    File('$_out/$_name.png').writeAsBytesSync(png!.buffer.asUint8List());
  }, timeout: const Timeout(Duration(minutes: 20)));
}
