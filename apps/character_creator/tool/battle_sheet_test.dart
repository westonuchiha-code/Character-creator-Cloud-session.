// The battle moves review sheet: every move a JRPG fight needs (EXPORTS.md,
// the game set's battle clips), one row each, a few moments of it on
// every base (Juno, Kei, Bo), as the stage plays it with a sword and a
// shield (gearMove; a punch and a kick with bare hands; the item held up
// with the potion in the left hand).
//
//   cd apps/character_creator && flutter test tool/battle_sheet_test.dart
//     [--dart-define=OUT=../../review/moves] [--dart-define=ONLY=flee,useItem]
//     [--dart-define=NAME=battle_sheet]
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_creator/src/moves/gear_moves.dart';
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/potion_prop.dart';
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Action;

const _out = String.fromEnvironment('OUT', defaultValue: '../../review/moves');
const _only = String.fromEnvironment('ONLY');
const _name = String.fromEnvironment('NAME', defaultValue: 'battle_sheet');
const _atList = String.fromEnvironment('AT');
const _big = bool.fromEnvironment('BIG');
// (VAPE=true: a vape wand in the right hand, nothing on the left.)
const _vape = bool.fromEnvironment('VAPE');

/// The battle moves, in the order a fight uses them.
const battleSheetMoves = [
  'battleEnter', 'battleIdle', 'stepForward', 'attack', 'special', //
  'punch', 'castChant', 'castMagic', 'heal', 'useItem', 'throwItem',
  'guard', 'dodgeStep', 'hit', 'knockedBack', 'lowHealth', 'ko', 'revive',
  'stepBack', 'victory', 'flee', 'fleeRun',
];

/// Moves played with bare hands on the sheet.
const _bare = {'punch'};

/// The moments shown, as a share of the move.
final _at = _atList.isEmpty
    ? const [0.0, 0.3, 0.55, 0.8]
    : [for (final v in _atList.split(',')) double.parse(v)];

const _cell = 210, _gap = 3, _head = 34, _rowHead = 22, _label = 16;
const _bg = 0xFF3A3F47;
const _bases = ['Juno', 'Kei', 'Bo'];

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

TextPainter _text(
  String s,
  double size, {
  Color color = const Color(0xFFF2F2F4),
}) => TextPainter(
  text: TextSpan(
    text: s,
    style: TextStyle(fontFamily: 'Sheet', fontSize: size, color: color),
  ),
  textDirection: TextDirection.ltr,
)..layout();

final _r = Renderer();

/// [move] on [who] at [share] of the way through, three-quarters on.
Future<ui.Image> _shoot(String who, String move, double share) async {
  final design = facetBaseDesigns.firstWhere((d) => d.name == who);
  final look = FacetLook.ps1;
  final armed = !_bare.contains(move);
  final c = await instantiateFacet(
    FacetModel.holding(design.toSpec(), look, right: armed),
  );
  final models = [
    if (armed) ...[
      buildWeaponModel(
        _vape
            ? WeaponDesign(_big ? 'axeWand' : 'steelPen', '', '', const {}, {
                'body.size': _big ? 2.2 : 0.7,
                'body.length': _big ? 1.4 : 0.7,
              })
            : _big
            ? const WeaponDesign('longSword', '', '', {}, {
                'blade.length': 1.5,
                'guard.width': 1.8,
              })
            : const WeaponDesign('shortSword'),
      )!,
      if (!_vape)
        buildWeaponModel(
          _big
              ? const WeaponDesign('kiteShield', '', '', {}, {
                  'shape.size': 1.35,
                })
              : const WeaponDesign('roundShield'),
        )!,
    ],
  ];
  final carried = <Weapon>[for (final w in models) await instantiateWeapon(w)];
  for (final w in carried) {
    attachWeapon(c, w);
  }
  if (potionLeftMoves.contains(move)) {
    holdPotion(c, potionBottle(), left: true);
  }
  final rig = Character(
    'human',
    c.root,
    c.joints,
    c.rest,
    c.hipsY,
    liftRef: FacetCharacter.liftRef,
  );
  final m = gearMove(
    moveById(move)!,
    sword: armed,
    shield: armed && !_vape,
    loadout: !armed
        ? Loadout.unarmed
        : _vape
        ? Loadout.vape
        : Loadout.swordShield,
    bigRight: armed ? gearBigness(models[0]) : 0,
    bigLeft: armed && !_vape ? gearBigness(models[1]) : 0,
  );
  final clip = buildClip(m, rig);
  restPose(rig);
  clip.apply(m.loop ? m.duration * share : (m.duration - 1e-6) * share);
  c.animate(0);
  final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90)
    ..root.add(
      Node(
        mesh: _disc(1.6),
        material: Surface(color: 0xFF5A6070, lit: false),
        position: Vector3(0, -0.003, 0),
        layer: -1,
      ),
    )
    ..root.add(c.root);
  // (Framed on Juno's size, so the bases compare.)
  const h = 1.7;
  final target = Vector3(0, h * 0.53, 0.1);
  const span = h * 1.2, fov = 26.0;
  final cam = Camera(yaw: -0.6, pitch: -0.12, fov: fov);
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
  c.dispose();
  return img;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('battle moves sheet', () async {
    final l = FontLoader('Sheet');
    for (final p in [
      r'C:\Windows\Fonts\arial.ttf',
      '/usr/share/fonts/opentype/inter/Inter-Regular.otf',
      '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',
    ]) {
      final f = File(p);
      if (f.existsSync()) {
        l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
        break;
      }
    }
    await l.load();
    Directory(_out).createSync(recursive: true);
    final list = [
      for (final id in battleSheetMoves)
        if (_only.isEmpty || _only.split(',').contains(id)) id,
    ];
    final cols = _bases.length * _at.length;
    final rowH = _rowHead + _cell + _label + _gap;
    final width = _gap + cols * (_cell + _gap) + 2 * _gap * (_bases.length - 1);
    final height = _head + list.length * rowH + _gap;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec)
      ..drawRect(
        ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
        ui.Paint()..color = const ui.Color(0xFF1C1F24),
      );
    _text(
      'Battle moves on every base (${_bases.join(', ')}): '
      'sword + shield as the stage plays them',
      18,
    ).paint(canvas, const ui.Offset(8, 7));
    final keep = <ui.Image>[];
    for (final (row, id) in list.indexed) {
      final m = moveById(id)!;
      final y = _head + row * rowH + 0.0;
      _text(
        '$id   ${m.label}   ${m.duration.toStringAsFixed(2)} s, '
        '${m.loop ? 'loop' : 'once'}',
        14,
      ).paint(canvas, ui.Offset(8, y + 2));
      for (final (b, who) in _bases.indexed) {
        for (final (k, share) in _at.indexed) {
          final img = await _shoot(who, id, share);
          keep.add(img);
          final x =
              _gap + (b * _at.length + k) * (_cell + _gap) + b * 2 * _gap + 0.0;
          canvas.drawImageRect(
            img,
            ui.Rect.fromLTWH(0, 0, _cell * 2.0, _cell * 2.0),
            ui.Rect.fromLTWH(x, y + _rowHead, _cell + 0.0, _cell + 0.0),
            ui.Paint()..filterQuality = ui.FilterQuality.medium,
          );
          _text(
            '$who ${(m.duration * share).toStringAsFixed(2)} s',
            11,
            color: const Color(0xFFB8BCC4),
          ).paint(canvas, ui.Offset(x + 3, y + _rowHead + _cell + 1.0));
        }
      }
    }
    final sheet = await rec.endRecording().toImage(width, height);
    final bytes = await sheet.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/$_name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    sheet.dispose();
    for (final i in keep) {
      i.dispose();
    }
  }, timeout: const Timeout(Duration(minutes: 30)));
}
