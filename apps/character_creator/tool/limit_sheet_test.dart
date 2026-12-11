// ignore_for_file: unused_element, unused_element_parameter
// Limit break sheets: each limit break as each loadout plays it (bare
// hands, a sword, two swords, a sword and a shield, a vape wand), its
// key frames from three-quarters.
//
//   cd apps/character_creator && flutter test tool/limit_sheet_test.dart
//     --dart-define=OUT=/some/dir --dart-define=SHEET=one|half|final
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_creator/src/moves/gear_moves.dart';
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Action;

const _out = String.fromEnvironment('OUT', defaultValue: 'build/limits');
const _which = String.fromEnvironment('SHEET', defaultValue: 'final');
const _tag = '';

const _cell = 250, _gap = 4, _head = 34, _label = 24;
const _bg = 0xFF3A3F47;
const _front = 0.0, _threeQ = -0.65;

/// One picture: [who] holding [right] and [left], in move [move] at
/// [t] seconds, seen from [yaw]; [hand] frames the right hand (or the
/// left with 'L'), else the whole body.
class _Shot {
  const _Shot(
    this.label,
    this.move,
    this.t,
    this.yaw, {
    this.who = 'Juno',
    this.right = 'shortSword',
    this.left = 'roundShield',
    this.leftSword,
    this.hand = '',
    this.options = const {},
  });
  final String label, move, who, hand;
  final String? right, left, leftSword;
  final double t, yaw;
  final Map<String, double> options;
}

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

Future<ui.Image> _shoot(_Shot s) async {
  final design = facetBaseDesigns.firstWhere((d) => d.name == s.who);
  final look = FacetLook.ps1;
  final c = await instantiateFacet(
    FacetModel.holding(
      design.toSpec(),
      look,
      right: s.right != null,
      left: s.leftSword != null,
    ),
  );
  final carried = <Weapon>[
    if (s.right != null)
      await instantiateWeapon(
        buildWeaponModel(WeaponDesign(s.right!, '', '', const {}, s.options))!,
      ),
    if (s.left != null)
      await instantiateWeapon(buildWeaponModel(WeaponDesign(s.left!))!),
  ];
  for (final w in carried) {
    attachWeapon(c, w);
  }
  if (s.leftSword != null) {
    final w = await instantiateWeapon(
      buildWeaponModel(WeaponDesign(s.leftSword!))!,
    );
    attachWeapon(c, w, left: true);
    carried.add(w);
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
    moveById(s.move)!,
    sword: s.right != null,
    shield: s.left != null,
    loadout: loadoutOf(
      sword: s.right != null,
      shield: s.left != null,
      leftSword: s.leftSword != null,
      vape: weaponType(s.right)?.kind == WeaponKind.vape,
    ),
  );
  final clip = buildClip(m, rig);
  restPose(rig);
  clip.apply(s.t);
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
  final h = c.model.spec.height;
  Vector3 target;
  double span;
  if (s.hand.isNotEmpty) {
    Matrix4? at;
    c.root.visit(Matrix4.identity(), (n, w) {
      if (identical(n, c.joints['hand${s.hand}'])) at = w.clone();
    });
    target = at!.getTranslation();
    span = h * 0.28;
  } else {
    target = Vector3(0, h * 0.55, 0);
    span = h * 1.25;
  }
  const fov = 26.0;
  final cam = Camera(yaw: s.yaw, pitch: -0.08, fov: fov);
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

Future<void> _sheet(
  String name,
  String title,
  List<_Shot> shots, {
  int cols = 4,
}) async {
  final rows = (shots.length / cols).ceil();
  final width = _gap + cols * (_cell + _gap);
  final height = _head + rows * (_cell + _label + _gap) + _gap;
  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec)
    ..drawRect(
      ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
      ui.Paint()..color = const ui.Color(0xFF1C1F24),
    );
  _text(title, 20).paint(canvas, const ui.Offset(8, 7));
  final keep = <ui.Image>[];
  for (final (i, s) in shots.indexed) {
    final img = await _shoot(s);
    keep.add(img);
    final x = _gap + (i % cols) * (_cell + _gap) + 0.0;
    final y = _head + (i ~/ cols) * (_cell + _label + _gap) + 0.0;
    canvas.drawImageRect(
      img,
      ui.Rect.fromLTWH(0, 0, _cell * 2.0, _cell * 2.0),
      ui.Rect.fromLTWH(x, y, _cell + 0.0, _cell + 0.0),
      ui.Paint()..filterQuality = ui.FilterQuality.medium,
    );
    _text(s.label, 14).paint(canvas, ui.Offset(x + 3, y + _cell + 3.0));
  }
  final sheet = await rec.endRecording().toImage(width, height);
  final bytes = await sheet.toByteData(format: ui.ImageByteFormat.png);
  File('$_out/$name$_tag.png').writeAsBytesSync(bytes!.buffer.asUint8List());
  sheet.dispose();
  for (final i in keep) {
    i.dispose();
  }
}

/// A loadout's gear: (label, right, left shield, left sword).
const _kits = <(String, String?, String?, String?)>[
  ('bare hands', null, null, null),
  ('sword', 'shortSword', null, null),
  ('two swords', 'shortSword', null, 'shortSword'),
  ('sword, shield', 'shortSword', 'roundShield', null),
  ('vape', 'steelPen', null, null),
];

/// Each limit's key frames (seconds): the wind-up, the blows, the big
/// one, the finishing pose. The vape's start with its draw, the rest a
/// second later.
const _frames = {
  'limitOverdrive': [0.6, 0.9, 1.12, 1.9, 2.2, 3.1],
  'limitSteelRush': [0.6, 1.0, 1.58, 2.12, 2.42, 3.3],
  'limitStarfall': [0.6, 1.05, 1.3, 1.62, 2.0, 3.05],
  'limitWildWings': [0.6, 0.85, 1.15, 1.4, 2.45, 3.35],
};

List<_Shot> _row(String id, (String, String?, String?, String?) k) {
  final vape = k.$2 == 'steelPen';
  final ts = [
    for (final (i, t) in _frames[id]!.indexed)
      (vape ? (i == 0 ? 1.0 : t + 1.0) : t) + (i == 0 ? 0 : 0.05),
  ];
  return [
    for (final t in ts)
      _Shot(
        '${k.$1}: ${id.substring(5)} ${t.toStringAsFixed(2)} s',
        id,
        t,
        _threeQ,
        right: k.$2,
        left: k.$3,
        leftSword: k.$4,
      ),
  ];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('limit sheets', () async {
    final l = FontLoader('Sheet');
    final f = File(r'C:\Windows\Fonts\arial.ttf');
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
    await l.load();
    Directory(_out).createSync(recursive: true);
    const ids = [
      'limitOverdrive',
      'limitSteelRush',
      'limitStarfall',
      'limitWildWings',
    ];
    if (_which == 'one') {
      await _sheet(
        'progress_1',
        'Juno, sword+shield: Overdrive',
        _row('limitOverdrive', _kits[3]),
        cols: 6,
      );
    } else if (_which == 'half') {
      await _sheet('progress_2', 'Halfway: sword; sword+shield', [
        for (final id in ids) ..._row(id, _kits[1]),
        for (final id in ids) ..._row(id, _kits[3]),
      ], cols: 6);
    } else {
      await _sheet('limits', 'Limit breaks per loadout', [
        for (final id in ids)
          for (final k in _kits) ..._row(id, k),
      ], cols: 6);
    }
    for (final id in ids) {
      for (final lo in Loadout.values) {
        final m = gearMove(moveById(id)!, sword: true, loadout: lo);
        // ignore: avoid_print
        print('$id@${lo.name}: ${m.duration.toStringAsFixed(2)} s, ${m.label}');
      }
    }
  }, timeout: const Timeout(Duration(minutes: 20)));
}
