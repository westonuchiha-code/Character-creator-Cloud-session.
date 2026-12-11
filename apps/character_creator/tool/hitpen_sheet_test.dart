// Hit reactions at the battle camera's distance (three-quarters, from
// above, the camera still so a skid shows) and the slim pen wand at its
// largest in the fist.
//
//   cd apps/character_creator && flutter test tool/hitpen_sheet_test.dart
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

const _out = String.fromEnvironment('OUT', defaultValue: 'build/hitpen');
const _tag = String.fromEnvironment('TAG', defaultValue: 'now');

const _cell = 240, _gap = 4, _head = 34, _label = 22, _cols = 6;
const _bg = 0xFF3A3F47;

class _Shot {
  const _Shot(
    this.label,
    this.move,
    this.t, {
    this.who = 'Juno',
    this.pen = false,
    this.hand = false,
    this.yaw = -0.75,
  });
  final String label, move, who;
  final double t, yaw;
  final bool pen, hand;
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

Future<ui.Image?> _shoot(_Shot s) async {
  final m0 = moveById(s.move);
  if (m0 == null) return null;
  final design = facetBaseDesigns.firstWhere((d) => d.name == s.who);
  final look = FacetLook.ps1;
  final c = await instantiateFacet(
    FacetModel.holding(design.toSpec(), look, right: true),
  );
  final right = await instantiateWeapon(
    buildWeaponModel(
      s.pen
          ? const WeaponDesign(
              'steelPen',
              '',
              '',
              {'body': 'pen'},
              {'body.size': 2.2, 'body.width': 1.5, 'body.rings': 4},
            ).normalized
          : const WeaponDesign('shortSword'),
    )!,
  );
  final left = s.pen
      ? null
      : await instantiateWeapon(
          buildWeaponModel(const WeaponDesign('roundShield'))!,
        );
  attachWeapon(c, right);
  if (left != null) attachWeapon(c, left);
  final rig = Character(
    'human',
    c.root,
    c.joints,
    c.rest,
    c.hipsY,
    liftRef: FacetCharacter.liftRef,
  );
  final m = gearMove(
    m0,
    sword: true,
    shield: !s.pen,
    loadout: s.pen ? Loadout.vape : Loadout.swordShield,
    bigRight: gearBigness(right.model),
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
    // A mark where the feet started, so a skid shows.
    ..root.add(
      Node(
        mesh: _disc(0.05),
        material: Surface(color: 0xFFE0B040, lit: false),
        position: Vector3(0, 0.001, 0),
        layer: -1,
      ),
    )
    ..root.add(c.root);
  final h = c.model.spec.height;
  Vector3 target;
  double span, pitch;
  if (s.hand) {
    Matrix4? at;
    c.root.visit(Matrix4.identity(), (n, w) {
      if (identical(n, c.joints['handR'])) at = w.clone();
    });
    target = at!.getTranslation();
    span = h * 0.3;
    pitch = -0.08;
  } else {
    // The battle camera: back and up, the whole fighter small in frame.
    target = Vector3(0, h * 0.5, 0);
    span = h * 2.0;
    pitch = -0.32;
  }
  const fov = 26.0;
  final cam = Camera(yaw: s.yaw, pitch: pitch, fov: fov);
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
  right.dispose();
  left?.dispose();
  c.dispose();
  return img;
}

Future<void> _sheet(String name, String title, List<_Shot> shots) async {
  final rows = (shots.length / _cols).ceil();
  final width = _gap + _cols * (_cell + _gap);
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
    final x = _gap + (i % _cols) * (_cell + _gap) + 0.0;
    final y = _head + (i ~/ _cols) * (_cell + _label + _gap) + 0.0;
    final img = await _shoot(s);
    if (img != null) {
      keep.add(img);
      canvas.drawImageRect(
        img,
        ui.Rect.fromLTWH(0, 0, _cell * 2.0, _cell * 2.0),
        ui.Rect.fromLTWH(x, y, _cell + 0.0, _cell + 0.0),
        ui.Paint()..filterQuality = ui.FilterQuality.medium,
      );
    }
    _text(
      img == null ? '${s.label} (none)' : s.label,
      13,
    ).paint(canvas, ui.Offset(x + 3, y + _cell + 3.0));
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

  test('hit and pen sheet', () async {
    final l = FontLoader('Sheet');
    final f = File(r'C:\Windows\Fonts\arial.ttf');
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
    await l.load();
    Directory(_out).createSync(recursive: true);
    List<_Shot> row(String id, List<double> ts) => [
      for (final t in ts) _Shot('$id ${t.toStringAsFixed(2)} s', id, t),
    ];
    await _sheet('hitpen', 'Hits, battle camera; pen max', [
      ...row('hit', [0, 0.05, 0.1, 0.18, 0.34, 0.6]),
      ...row('hurt', [0, 0.1, 0.2, 0.35, 0.55, 0.9]),
      ...row('hitHeavy', [0, 0.06, 0.15, 0.26, 0.46, 0.7]),
      const _Shot(
        'pen max, idle, front',
        'battleIdle',
        0,
        pen: true,
        hand: true,
        yaw: 0,
      ),
      const _Shot('pen max, idle, 3/4', 'battleIdle', 0, pen: true, hand: true),
      const _Shot(
        'pen max, side',
        'battleIdle',
        0,
        pen: true,
        hand: true,
        yaw: -1.57,
      ),
      const _Shot(
        'pen max, Bo, 3/4',
        'battleIdle',
        0,
        pen: true,
        hand: true,
        who: 'Bo',
      ),
      const _Shot(
        'pen max, Bo, below',
        'battleIdle',
        0,
        pen: true,
        hand: true,
        who: 'Bo',
        yaw: 1.2,
      ),
      const _Shot('pen max, battle cam', 'battleIdle', 0, pen: true),
    ]);
  }, timeout: const Timeout(Duration(minutes: 20)));
}
