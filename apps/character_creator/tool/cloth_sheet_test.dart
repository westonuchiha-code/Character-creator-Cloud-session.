// Cloth sheets (docs/cloth_design.md): the exported .glb (the app's own
// game export job) read back with engine3d and played, one sheet per
// outfit (a long coat, buttoned and open, a long skirt, baggy jeans,
// tassets): a row per base (the three frames at three sizes and both
// extreme sliders), a column per moment of a move (the climbs, kneeling,
// seiza and dogeza, sitting, running and jumping, a kick, crouching).
// STAGE=1 draws the stage's character instead, for comparison.
//
//   cd apps/character_creator && flutter test tool/cloth_sheet_test.dart
//     --dart-define=OUT=/some/dir [--dart-define=OUTFITS=coat,skirt]
//     [--dart-define=BODIES=0,1,2] [--dart-define=VIEW=-1.1]
//     [--dart-define=VIEWS=-1.15,0,2.4] (close-ups: each moment from each
//     of these turns) [--dart-define=CELL=360]
//     [--dart-define=MOVES=run,kneel@0.4] (a move at its usual moment, or at
//     a fraction of it)
//     [--enable-impeller --enable-flutter-gpu --dart-define=GPU=1]
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Action;

import '../test/equip_fit_common.dart' show equipBases;

const _out = String.fromEnvironment('OUT', defaultValue: 'build/cloth');
const _outfits = String.fromEnvironment('OUTFITS');
const _bodiesArg = String.fromEnvironment('BODIES');
const _movesArg = String.fromEnvironment('MOVES');
const _view = String.fromEnvironment('VIEW', defaultValue: '-1.15');
const _viewsArg = String.fromEnvironment('VIEWS');
const _stage = String.fromEnvironment('STAGE') == '1';
const _gpu = String.fromEnvironment('GPU') == '1';
const _cell = int.fromEnvironment('CELL', defaultValue: 190);
// ZOOM=1.6: closer in on the hips and legs, so the cloth is big enough to
// judge.
final _zoom = double.parse(
  const String.fromEnvironment('ZOOM', defaultValue: '1'),
);
const _gap = 3, _head = 30, _label = 16;
const _bg = 0xFF3A3F47;

/// The moments shown: (move, how far through it).
const _moments = <(String, double)>[
  ('ropeClimb', 0.3),
  ('wallClimb', 0.4),
  ('ledgeHang', 0.3),
  ('ledgeGrab', 0.6),
  ('kneel', 0.6),
  ('seizaBow', 0.5),
  ('dogeza', 0.5),
  ('sit', 0.95),
  ('crouch', 0.9),
  ('run', 0.3),
  ('jumpBig', 0.45),
  ('kick', 0.45),
];

final _looks = <String, CharacterDesign Function(CharacterDesign)>{
  'plain': (d) => d,
  'coat': (d) => d.copyWith(outer: 'coat_long', outerOpen: false),
  'coatOpen': (d) => d.copyWith(outer: 'coat_long', outerOpen: true),
  'skirt': (d) => d.copyWith(bottom: 'skirt_long_flowy'),
  'jeans': (d) => d.copyWith(bottom: 'jeans_baggy_wide'),
  'tassets': (d) => d.copyWith(bottom: 'armour_tassets'),
};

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
GpuRenderer? _g;

Future<ui.Image> _shot(Node root, double h, Vector3 hips, double yaw) async {
  final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90)..root.add(root);
  final floor = MeshBuilder();
  const f = 1.2;
  final i = floor.vertex(-f, 0, -f, 0, 1, 0, 0, 0);
  floor.vertex(f, 0, -f, 0, 1, 0, 1, 0);
  floor.vertex(f, 0, f, 0, 1, 0, 1, 1);
  floor.vertex(-f, 0, f, 0, 1, 0, 0, 1);
  floor.triangle(i, i + 2, i + 1);
  floor.triangle(i, i + 3, i + 2);
  scene.root.add(
    Node(mesh: floor.build(), material: Surface(color: 0xFF51565E), layer: -1),
  );
  final span = math.max(h * 1.25, _tall * 1.2) / _zoom;
  final target = hips - Vector3(0, _tall * 0.25 * (1 - 1 / _zoom), 0);
  const fov = 26.0;
  final cam = Camera(yaw: yaw, pitch: -0.12, fov: fov);
  cam.position =
      target - cam.forward * (span / 2 / math.tan(fov / 2 * math.pi / 180));
  final opts = FacetLook.ps1.render.copyWith(fog: false);
  final ui.Image img;
  final g = _g;
  if (g != null) {
    img = await g.renderImage(
      scene,
      cam,
      opts,
      width: _cell * 2,
      height: _cell * 2,
    );
  } else {
    final pr = ui.PictureRecorder();
    _r.paint(
      ui.Canvas(pr),
      const ui.Size(_cell * 2.0, _cell * 2.0),
      scene,
      cam,
      opts,
    );
    final pic = pr.endRecording();
    img = await pic.toImage(_cell * 2, _cell * 2);
    pic.dispose();
  }
  scene.root.children.remove(root);
  return img;
}

/// The middle of what is drawn (its skinned meshes' box).
Vector3 _hipsOf(Node root) {
  final lo = Vector3.all(1e9), hi = Vector3.all(-1e9);
  root.visit(Matrix4.identity(), (n, w) {
    final m = n.mesh;
    if (m == null || !n.visible) return;
    final p = m.positions;
    for (var i = 0; i < p.length; i += 3) {
      final q = n.skin != null
          ? Vector3(p[i], p[i + 1], p[i + 2])
          : w.transformed3(Vector3(p[i], p[i + 1], p[i + 2]));
      lo.x = math.min(lo.x, q.x);
      lo.y = math.min(lo.y, q.y);
      lo.z = math.min(lo.z, q.z);
      hi.x = math.max(hi.x, q.x);
      hi.y = math.max(hi.y, q.y);
      hi.z = math.max(hi.z, q.z);
    }
  });
  _tall = math.max(hi.y - lo.y, math.max(hi.x - lo.x, hi.z - lo.z) * 0.8);
  return (lo + hi) / 2.0;
}

/// How big the last [_hipsOf] figure is (its height, or its length lying).
double _tall = 0;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('cloth sheets', () async {
    if (_gpu) {
      expect(await GpuRenderer.prepare(), isTrue);
      _g = GpuRenderer();
    }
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
    Directory(_out).createSync(recursive: true);
    final bodies = _bodiesArg.isEmpty
        ? [for (var i = 0; i < equipBases.length; i++) i]
        : [for (final s in _bodiesArg.split(',')) int.parse(s)];
    final moments = _movesArg.isEmpty
        ? _moments
        : [
            for (final s in _movesArg.split(','))
              s.contains('@')
                  ? (s.split('@').first, double.parse(s.split('@').last))
                  : _moments.firstWhere(
                      (m) => m.$1 == s,
                      orElse: () => (s, 0.5),
                    ),
          ];
    final views = _viewsArg.isEmpty
        ? [double.parse(_view)]
        : [for (final v in _viewsArg.split(',')) double.parse(v)];
    final shots = [
      for (final m in moments)
        for (final v in views) (m, v),
    ];
    final outfits = _outfits.isEmpty
        ? _looks.keys.toList()
        : _outfits.split(',');
    for (final outfit in outfits) {
      final width = _gap + shots.length * (_cell + _gap);
      final height = _head + bodies.length * (_cell + _label + _gap) + _gap;
      final rec = ui.PictureRecorder();
      final canvas = ui.Canvas(rec)
        ..drawRect(
          ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
          ui.Paint()..color = const ui.Color(0xFF1C1F24),
        );
      _text(
        '$outfit: ${_stage ? 'the stage' : 'the exported .glb read back'}'
        '${_gpu ? ' (GPU)' : ''}',
        16,
        width - 10.0,
      ).paint(canvas, const ui.Offset(8, 6));
      final keep = <ui.Image>[];
      for (final (row, b) in bodies.indexed) {
        final (name, base) = equipBases[b];
        final design = _looks[outfit]!(base);
        final job = (design.toJson(), FacetLook.ps1.index);
        final model = buildModelJob(job);
        final h = model.spec.height;
        Node root;
        FacetCharacter? c;
        Character? rig;
        Map<String, AnimationClip>? anims;
        if (_stage) {
          c = await instantiateFacet(model);
          root = c.root;
          rig = Character(
            'human',
            c.root,
            c.joints,
            c.rest,
            c.hipsY,
            liftRef: FacetCharacter.liftRef,
          );
        } else {
          final loaded = await loadGltfModel(facetGlbJob(job), name: 'export');
          root = loaded.node;
          anims = loaded.animations;
        }
        final rest = <Node, (Vector3, Quaternion, Vector3)>{};
        root.visit(Matrix4.identity(), (n, _) {
          rest[n] = (n.position.clone(), n.rotation.clone(), n.scale.clone());
        });
        for (final (col, ((id, frac), yaw)) in shots.indexed) {
          for (final e in rest.entries) {
            e.key
              ..position = e.value.$1.clone()
              ..rotation = e.value.$2.clone()
              ..scale = e.value.$3.clone();
          }
          var label =
              '$id ${(frac * 100).round()}%'
              '${views.length > 1 ? ' (turn $yaw)' : ''}';
          if (_stage) {
            final m = moveById(id);
            if (m == null) continue;
            restPose(rig!);
            buildClip(
              m,
              rig,
            ).apply(math.min(frac * m.duration, m.duration - 1e-4));
            c!.animate(0);
          } else {
            final clip = anims![id];
            if (clip == null) {
              label = '$id: not in the export';
            } else {
              clip.apply(math.min(frac * clip.duration, clip.duration - 1e-4));
            }
          }
          updateSkins(root);
          final img = await _shot(root, h, _hipsOf(root), yaw);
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
            '${col == 0 ? '$name: ' : ''}$label',
            10,
            _cell - 2.0,
          ).paint(canvas, ui.Offset(x + 2, y + _cell + 1.0));
        }
        _r.clearCache();
        c?.dispose();
      }
      final sheet = await rec.endRecording().toImage(width, height);
      final bytes = await sheet.toByteData(format: ui.ImageByteFormat.png);
      final file =
          '$_out/cloth_$outfit${_stage ? '_stage' : ''}${_gpu ? '_gpu' : ''}.png';
      File(file).writeAsBytesSync(bytes!.buffer.asUint8List());
      sheet.dispose();
      for (final i in keep) {
        i.dispose();
      }
      // ignore: avoid_print
      print('-> $file');
    }
  }, timeout: const Timeout(Duration(minutes: 60)));
}
