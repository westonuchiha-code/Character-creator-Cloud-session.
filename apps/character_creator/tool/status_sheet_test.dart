// A sheet of the JRPG status moves (moves_remix.dart): per move, a row
// for each look asked for (who, loadout, front or three-quarter view),
// a few moments of the loop in each.
//
//   cd apps/character_creator && flutter test tool/status_sheet_test.dart
//     --dart-define=OUT=/some/dir/status.png
//     --dart-define=IDS=poisoned,dozing
//     --dart-define=ROWS=Juno:unarmed:front,Juno:swordShield:q,Bo:vape:q
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_creator/src/moves/gear_moves.dart';
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/moves_remix.dart';
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Action;

const _out = String.fromEnvironment('OUT', defaultValue: 'build/status.png');
const _ids = String.fromEnvironment('IDS');
const _rows = String.fromEnvironment(
  'ROWS',
  defaultValue: 'Juno:unarmed:q,Juno:swordShield:q,Bo:vape:q',
);
const _cols = int.fromEnvironment('COLS', defaultValue: 4);

const _cell = 240, _gap = 4, _head = 34, _label = 22;
const _bg = 0xFF3A3F47;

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

TextPainter _text(String s, double size) => TextPainter(
  text: TextSpan(
    text: s,
    style: TextStyle(
      fontFamily: 'Sheet',
      fontSize: size,
      color: const Color(0xFFF2F2F4),
    ),
  ),
  textDirection: TextDirection.ltr,
)..layout(maxWidth: _cell - 6.0);

final _r = Renderer();

/// [who] in [move] at [t] s, carrying [l]'s smallest gear, seen at [yaw].
Future<ui.Image> _shoot(
  String who,
  Loadout l,
  String move,
  double t,
  double yaw,
) async {
  final design = facetBaseDesigns.firstWhere((d) => d.name == who);
  final look = FacetLook.ps1;
  final held = l != Loadout.unarmed;
  final dual = l == Loadout.dualSword;
  final ch = await instantiateFacet(
    FacetModel.holding(design.toSpec(), look, right: held, left: dual),
  );
  final sword = WeaponDesign('shortSword', '', '', {}, {'blade.length': 0.6});
  final right = switch (l) {
    Loadout.unarmed => null,
    Loadout.vape => const WeaponDesign('steelPen', '', ''),
    _ => sword,
  };
  final left = switch (l) {
    Loadout.swordShield => const WeaponDesign('roundShield', '', '', {}, {
      'shape.size': 0.6,
    }),
    Loadout.dualSword => sword,
    _ => null,
  };
  final carried = <Weapon>[];
  if (right != null) {
    final w = await instantiateWeapon(buildWeaponModel(right)!);
    attachWeapon(ch, w);
    carried.add(w);
  }
  if (left != null) {
    final w = await instantiateWeapon(buildWeaponModel(left)!);
    attachWeapon(ch, w, left: dual);
    carried.add(w);
  }
  final rig = Character(
    'human',
    ch.root,
    ch.joints,
    ch.rest,
    ch.hipsY,
    liftRef: FacetCharacter.liftRef,
  );
  final m = gearMove(
    moveById(move)!,
    sword: held,
    shield: l == Loadout.swordShield,
    loadout: l,
  );
  final clip = buildClip(m, rig);
  restPose(rig);
  clip.apply(t);
  ch.animate(0);
  final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90)
    ..root.add(
      Node(
        mesh: _disc(1.6),
        material: Surface(color: 0xFF5A6070, lit: false),
        position: Vector3(0, -0.003, 0),
        layer: -1,
      ),
    )
    ..root.add(ch.root);
  final h = ch.model.spec.height;
  final target = Vector3(0, h * 0.55, 0);
  final span = h * 1.45;
  const fov = 26.0;
  final cam = Camera(yaw: yaw, pitch: -0.08, fov: fov);
  cam.position =
      target - cam.forward * (span / 2 / math.tan(fov / 2 * math.pi / 180));
  final pr = ui.PictureRecorder();
  _r.paint(
    ui.Canvas(pr),
    const ui.Size(_cell * 2.0, _cell * 2.0),
    scene,
    cam,
    look.render.copyWith(fog: false),
  );
  final pic = pr.endRecording();
  final img = await pic.toImage(_cell * 2, _cell * 2);
  pic.dispose();
  _r.clearCache();
  for (final w in carried) {
    w.dispose();
  }
  ch.dispose();
  return img;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('status sheet', () async {
    final fl = FontLoader('Sheet');
    final f = File(r'C:\Windows\Fonts\arial.ttf');
    if (f.existsSync()) {
      fl.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
    await fl.load();
    final ids = _ids.isEmpty
        ? [for (final m in remixStatus) m.id]
        : _ids.split(',');
    final looks = [
      for (final r in _rows.split(','))
        (
          r.split(':')[0],
          Loadout.values.byName(r.split(':')[1]),
          r.split(':')[2] == 'front' ? 0.0 : -0.65,
          r.split(':')[2],
        ),
    ];
    final rows = [
      for (final id in ids)
        for (final look in looks) (id, look),
    ];
    final width = _gap + _cols * (_cell + _gap);
    final height = _head + rows.length * (_cell + _label + _gap) + _gap;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec)
      ..drawRect(
        ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
        ui.Paint()..color = const ui.Color(0xFF1C1F24),
      );
    _text('JRPG status moves', 20).paint(canvas, const ui.Offset(8, 7));
    final keep = <ui.Image>[];
    for (final (r, (id, (who, l, yaw, view))) in rows.indexed) {
      final m = moveById(id)!;
      for (var i = 0; i < _cols; i++) {
        final t = m.duration * i / _cols;
        final img = await _shoot(who, l, id, t, yaw);
        keep.add(img);
        final x = _gap + i * (_cell + _gap) + 0.0;
        final y = _head + r * (_cell + _label + _gap) + 0.0;
        canvas.drawImageRect(
          img,
          ui.Rect.fromLTWH(0, 0, _cell * 2.0, _cell * 2.0),
          ui.Rect.fromLTWH(x, y, _cell + 0.0, _cell + 0.0),
          ui.Paint()..filterQuality = ui.FilterQuality.medium,
        );
        _text(
          '$id, $who, ${l.name}, $view, ${t.toStringAsFixed(2)} s',
          11,
        ).paint(canvas, ui.Offset(x + 3, y + _cell + 3.0));
      }
    }
    final sheet = await rec.endRecording().toImage(width, height);
    final bytes = await sheet.toByteData(format: ui.ImageByteFormat.png);
    File(_out).parent.createSync(recursive: true);
    File(_out).writeAsBytesSync(bytes!.buffer.asUint8List());
    sheet.dispose();
    for (final i in keep) {
      i.dispose();
    }
    // ignore: avoid_print
    print(_out);
  }, timeout: const Timeout(Duration(minutes: 30)));
}
