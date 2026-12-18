// Vape puff sheets: each vape move (the puffs, the summons) on several
// bases, at the draw (the wand at the lips; whole, then the face close)
// and at the exhale, with the
// exported cue drawn as a stick: from where its smoke starts (the lips,
// or the cast point), the way it is blown.
//
//   cd apps/character_creator && flutter test tool/vape_puff_sheet_test.dart
//     --dart-define=OUT=/some/dir [--dart-define=IDS=vapePuffLean,...]
//     [--dart-define=BASES=0,7,9] [--dart-define=NAME=puffs]
//     [--dart-define=AT=extra seconds after the exhale, e.g. 0,0.6]
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_creator/src/moves/gear_moves.dart';
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/moves_vape.dart';
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Action;

import '../test/equip_fit_common.dart' show equipBases;

const _out = String.fromEnvironment('OUT', defaultValue: 'build/puffs');
const _ids = String.fromEnvironment('IDS');
const _bases = String.fromEnvironment('BASES', defaultValue: '1,6,9');
const _name = String.fromEnvironment('NAME', defaultValue: 'puffs');
const _after = String.fromEnvironment('AT', defaultValue: '0.05');
const _cell = 300, _gap = 4, _head = 34, _label = 34;
const _bg = 0xFF3A3F47;
final _yaw = double.parse(
  const String.fromEnvironment('YAW', defaultValue: '0.6'),
);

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

/// A thin stick from [a] to [b] (a cue's way).
Mesh _stick(Vector3 a, Vector3 b, double r) {
  final m = MeshBuilder();
  final d = (b - a).normalized();
  var s = d.cross(Vector3(0, 1, 0));
  if (s.length < 0.1) s = d.cross(Vector3(1, 0, 0));
  s = s.normalized() * r;
  final u = d.cross(s).normalized() * r;
  const n = 6;
  final base = m.vertex(a.x, a.y, a.z, 0, 1, 0, 0, 0);
  for (var i = 0; i < n; i++) {
    final t = 2 * math.pi * i / n;
    final o = s * math.cos(t) + u * math.sin(t);
    m.vertex(a.x + o.x, a.y + o.y, a.z + o.z, 0, 1, 0, 0, 0);
    m.vertex(b.x + o.x, b.y + o.y, b.z + o.z, 0, 1, 0, 0, 0);
  }
  for (var i = 0; i < n; i++) {
    final j = (i + 1) % n;
    final a0 = base + 1 + i * 2, b0 = a0 + 1;
    final a1 = base + 1 + j * 2, b1 = a1 + 1;
    m.triangle(a0, a1, b1);
    m.triangle(a0, b1, b0);
  }
  return m.build();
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
)..layout(maxWidth: size > 16 ? 1600 : _cell - 6.0);

final _r = Renderer();

Future<ui.Image> _shoot(
  CharacterDesign design,
  String id,
  double t, {
  bool close = false,
}) async {
  const look = FacetLook.ps1;
  const pen = WeaponDesign(
    String.fromEnvironment('WAND', defaultValue: 'skullBox'),
  );
  final c = await instantiateFacet(
    FacetModel.holding(design.toSpec(), look, right: true),
  );
  final wand = await instantiateWeapon(buildWeaponModel(pen)!);
  attachWeapon(c, wand);
  final rig = Character(
    'human',
    c.root,
    c.joints,
    c.rest,
    c.hipsY,
    liftRef: FacetCharacter.liftRef,
  );
  final v = vapeTiming[id]!;
  final cue = cuePoint(v.at, rig)!;
  final m = gearMove(
    moveById(id)!,
    loadout: Loadout.vape,
    bigRight: gearBigness(wand.model),
  );
  final clip = buildClip(m, rig);
  restPose(rig);
  clip.apply(t);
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
  // The cue, at and after the exhale: from its start, the way it is blown.
  if (t >= v.exhale - 0.01) {
    Matrix4? head;
    c.root.visit(Matrix4.identity(), (n, w) {
      if (identical(n, c.joints['head'])) head = w.clone();
    });
    final a = head!.transformed3(cue.clone());
    final dir = Vector3(v.dir[0], v.dir[1], v.dir[2]).normalized();
    scene.root.add(
      Node(
        mesh: _stick(a, a + dir * 0.45, 0.008),
        material: Surface(color: 0xFFFFE070, lit: false),
        depthBias: 0.3,
      ),
    );
  }
  final h = c.model.spec.height;
  var target = Vector3(0, h * 0.58, 0);
  var span = h * 1.12;
  if (close) {
    // The face and the hand at it.
    c.root.visit(Matrix4.identity(), (n, w) {
      if (identical(n, c.joints['head'])) {
        target = w.transformed3(Vector3(0, c.model.spec.head.height * 0.3, 0));
      }
    });
    span = c.model.spec.head.height * 2.6;
  }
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
  wand.dispose();
  c.dispose();
  return img;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('vape puff sheet', () async {
    final l = FontLoader('Sheet');
    for (final p in [
      r'C:\Windows\Fonts\arial.ttf',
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
    final ids = _ids.isEmpty ? vapePuffIds : _ids.split(',');
    final bases = [for (final i in _bases.split(',')) equipBases[int.parse(i)]];
    final after = [for (final a in _after.split(',')) double.parse(a)];
    final cols = bases.length * (2 + after.length);
    final rows = ids.length;
    final width = _gap + cols * (_cell + _gap);
    final height = _head + rows * (_cell + _label + _gap) + _gap;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec)
      ..drawRect(
        ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
        ui.Paint()..color = const ui.Color(0xFF1C1F24),
      );
    _text(
      'Vape moves: the draw, then the exhale (yellow: the cue)',
      20,
    ).paint(canvas, const ui.Offset(8, 7));
    final keep = <ui.Image>[];
    for (final (row, id) in ids.indexed) {
      final v = vapeTiming[id]!;
      var col = 0;
      for (final (name, design) in bases) {
        final draw = (v.mouthFrom + v.mouthTo) / 2;
        for (final (t, close) in [
          (draw, false),
          (draw, true),
          for (final a in after) (v.exhale + a, false),
        ]) {
          final img = await _shoot(design, id, t, close: close);
          keep.add(img);
          final x = _gap + col * (_cell + _gap) + 0.0;
          final y = _head + row * (_cell + _label + _gap) + 0.0;
          canvas.drawImageRect(
            img,
            ui.Rect.fromLTWH(0, 0, _cell * 2.0, _cell * 2.0),
            ui.Rect.fromLTWH(x, y, _cell + 0.0, _cell + 0.0),
            ui.Paint()..filterQuality = ui.FilterQuality.medium,
          );
          _text(
            '${id.replaceFirst('vape', '')} ${t.toStringAsFixed(2)} s\n$name',
            12,
          ).paint(canvas, ui.Offset(x + 3, y + _cell + 2.0));
          col++;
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
