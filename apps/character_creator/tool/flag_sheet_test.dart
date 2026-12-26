// Race flag sheet: the chequered flag (character_kit's weapons: the
// 'raceFlag' design) in the right fist of every base character, standing
// and in a few moves, from the front and three-quarters, then with its
// cloth limp and flying out. (Its colourways alone:
// tool/weapon_sheet_test.dart with ONLY=raceFlag.)
//
//   cd apps/character_creator && flutter test tool/flag_sheet_test.dart
//     --dart-define=OUT=/some/dir --dart-define=TAG=after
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

const _out = String.fromEnvironment('OUT', defaultValue: 'build/gear-sheets');
const _tag = String.fromEnvironment('TAG', defaultValue: 'now');

const _cell = 360, _gap = 4, _head = 34, _label = 24;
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
    this.options = const {},
  });
  final String label, move, who;
  String get hand => '';
  String? get right => 'raceFlag';
  String? get left => null;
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
    FacetModel.holding(design.toSpec(), look, right: s.right != null),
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
    bigRight: gearBigness(carried.first.model),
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
    target = Vector3(0, h * 0.75, 0);
    span = h * 2.1;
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

Future<void> _sheet(String name, String title, List<_Shot> shots) async {
  const cols = 4;
  final rows = (shots.length / cols).ceil();
  final width = _gap + cols * (_cell + _gap);
  final height = _head + rows * (_cell + _label + _gap) + _gap;
  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec)
    ..drawRect(
      ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
      ui.Paint()..color = const ui.Color(0xFF1C1F24),
    );
  _text('$title   ($_tag)', 20).paint(canvas, const ui.Offset(8, 7));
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
  File('$_out/${name}_$_tag.png').writeAsBytesSync(bytes!.buffer.asUint8List());
  sheet.dispose();
  for (final i in keep) {
    i.dispose();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('flag sheet', () async {
    final l = FontLoader('Sheet');
    for (final path in const [
      '/usr/share/fonts/opentype/inter/Inter-Regular.otf',
      r'C:\Windows\Fonts\arial.ttf',
    ]) {
      final f = File(path);
      if (!f.existsSync()) continue;
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
      break;
    }
    await l.load();
    Directory(_out).createSync(recursive: true);
    for (final who in ['Juno', 'Kei', 'Bo']) {
      await _sheet('flag_$who', 'Race flag, $who', [
        for (final (label, move, t) in const [
          ('Standing', 'idle', 0.0),
          ('Gear page stance', 'gearStance', 0.0),
          ('Held up', 'battleIdleHigh', 0.0),
        ])
          for (final (yaw, v) in [(_front, 'front'), (_threeQ, '3/4')])
            _Shot('$label, $v', move, t, yaw, who: who),
        for (final (label, fly) in const [('Limp', 0.0), ('Flying', 1.0)])
          _Shot(
            '$label (Fly ${fly == 0 ? '0' : '100'}%), 3/4',
            'gearStance',
            0,
            _threeQ,
            who: who,
            options: {'blade.fly': fly},
          ),
      ]);
    }
  });
}
