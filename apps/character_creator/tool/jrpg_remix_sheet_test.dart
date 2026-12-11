// Sheets of the JRPG battle moves cut from the grooves and dances
// (moves_remix.dart), and the battle moves re-keyed to keep the gear off
// the body: four moments of each move, a row with the sword and the
// shield (when the move is posed for them) and a row empty-handed.
//
//   cd apps/character_creator && flutter test tool/jrpg_remix_sheet_test.dart
//     --dart-define=OUT=/some/dir --dart-define=TAG=after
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

const _out = String.fromEnvironment('OUT', defaultValue: 'build/jrpg-remix');
const _tag = String.fromEnvironment('TAG', defaultValue: 'now');

const _cell = 300, _gap = 4, _head = 34, _label = 24;
const _bg = 0xFF3A3F47;
const _yaw = -0.65;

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

/// Juno in [move] at [t] s, holding a short sword and a round shield if
/// [gear] (only the sword for a sword move), else empty-handed.
Future<ui.Image> _shoot(String move, double t, bool gear) async {
  final design = facetBaseDesigns.firstWhere((d) => d.name == 'Juno');
  final look = FacetLook.ps1;
  final c = weaponClass(move);
  final sword = gear && c != WeaponClass.unarmed;
  final shield = gear && c != WeaponClass.unarmed;
  final ch = await instantiateFacet(
    FacetModel.holding(design.toSpec(), look, right: sword),
  );
  final carried = <Weapon>[
    if (sword)
      await instantiateWeapon(
        buildWeaponModel(const WeaponDesign('shortSword', '', ''))!,
      ),
    if (shield)
      await instantiateWeapon(
        buildWeaponModel(const WeaponDesign('roundShield', '', ''))!,
      ),
  ];
  for (final w in carried) {
    attachWeapon(ch, w);
  }
  final rig = Character(
    'human',
    ch.root,
    ch.joints,
    ch.rest,
    ch.hipsY,
    liftRef: FacetCharacter.liftRef,
  );
  final m = gearMove(moveById(move)!, sword: sword, shield: shield);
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
  final cam = Camera(yaw: _yaw, pitch: -0.08, fov: fov);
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

/// One sheet: per move, four moments with gear (if it holds any) and
/// four empty-handed.
Future<String> _sheet(String name, String title, List<String> ids) async {
  const cols = 4;
  final rows = <(String, bool)>[
    for (final id in ids) ...[
      if (weaponClass(id) != WeaponClass.unarmed) (id, true),
      (id, false),
    ],
  ];
  final width = _gap + cols * (_cell + _gap);
  final height = _head + rows.length * (_cell + _label + _gap) + _gap;
  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec)
    ..drawRect(
      ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
      ui.Paint()..color = const ui.Color(0xFF1C1F24),
    );
  _text(title, 20).paint(canvas, const ui.Offset(8, 7));
  final keep = <ui.Image>[];
  for (final (r, (id, gear)) in rows.indexed) {
    final m = moveById(id)!;
    for (var i = 0; i < cols; i++) {
      // Four moments through the move (a loop: a quarter apart).
      final t = m.loop
          ? m.duration * i / cols
          : m.duration * (0.08 + 0.84 * i / (cols - 1));
      final img = await _shoot(id, t, gear);
      keep.add(img);
      final x = _gap + i * (_cell + _gap) + 0.0;
      final y = _head + r * (_cell + _label + _gap) + 0.0;
      canvas.drawImageRect(
        img,
        ui.Rect.fromLTWH(0, 0, _cell * 2.0, _cell * 2.0),
        ui.Rect.fromLTWH(x, y, _cell + 0.0, _cell + 0.0),
        ui.Paint()..filterQuality = ui.FilterQuality.medium,
      );
      final what = gear ? weaponClass(id).label : 'empty-handed';
      _text(
        '$id, $what, ${t.toStringAsFixed(2)} s',
        12,
      ).paint(canvas, ui.Offset(x + 3, y + _cell + 3.0));
    }
  }
  final sheet = await rec.endRecording().toImage(width, height);
  final bytes = await sheet.toByteData(format: ui.ImageByteFormat.png);
  final path = '$_out/${name}_$_tag.png';
  File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
  sheet.dispose();
  for (final i in keep) {
    i.dispose();
  }
  return path;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('JRPG remix sheets', () async {
    final l = FontLoader('Sheet');
    final f = File(r'C:\Windows\Fonts\arial.ttf');
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
    await l.load();
    Directory(_out).createSync(recursive: true);
    List<String> ids(List<Move> l) => [for (final m in l) m.id];
    final made = [
      await _sheet('idle', 'Battle idles', ids(remixIdle)),
      await _sheet('hit', 'Damage and knocked back', [
        ...ids(remixDamage),
        ...ids(remixKnockedBack),
      ]),
      await _sheet('dodge_summon_confused', 'Dodges, summon, confused', [
        ...ids(remixDodge),
        ...ids(remixSummon),
        ...ids(remixConfused),
      ]),
      await _sheet('victory', 'Victories', ids(remixVictory)),
      await _sheet('reworked', 'Re-keyed battle moves', [
        'victory',
        'special',
        'swordCut',
        'attack',
        'hit',
      ]),
    ];
    // ignore: avoid_print
    print(made.join('\n'));
  }, timeout: const Timeout(Duration(minutes: 30)));
}
