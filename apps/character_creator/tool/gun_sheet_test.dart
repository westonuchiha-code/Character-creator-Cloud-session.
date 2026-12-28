// Pictures of the Weapon Creator's guns, drawn from their exported files
// read back: each from both sides and at an angle, and in the hand of a
// non-anime character (the 'trigger' hand shown, the gun on its `grip_R`).
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/gun_sheet_test.dart --dart-define=OUT=/some/dir \
//     [--dart-define=TYPES=pistol] [--dart-define=WAYS=all]
//     [--dart-define=HELD=false] [--dart-define=NAME=guns]
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_creator/src/realistic_moves.dart';
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';

const _out = String.fromEnvironment('OUT', defaultValue: 'build/guns');
const _types = String.fromEnvironment('TYPES');
const _name = String.fromEnvironment('NAME', defaultValue: 'guns');
const _ways = String.fromEnvironment('WAYS');
const _held = bool.fromEnvironment('HELD', defaultValue: true);
const _bg = 0xFF9A9CA2;

Iterable<Node> _all(Node n) sync* {
  yield n;
  for (final c in n.children) {
    yield* _all(c);
  }
}

Future<ui.Image> _shot(
  GpuRenderer r,
  Node node,
  Vector3 target,
  double span,
  double yaw,
  int w,
  int h, {
  double pitch = 0,
}) async {
  const fov = 22.0;
  final cam = Camera(yaw: yaw, pitch: pitch, fov: fov, near: 0.02);
  cam.position =
      target - cam.forward * (span / 2 / math.tan(fov / 2 * math.pi / 180));
  final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90)..root.add(node);
  final img = await r.renderImage(
    scene,
    cam,
    FacetLook.clean.render.copyWith(fog: false),
    width: w,
    height: h,
  );
  scene.root.children.remove(node);
  r.clearCache();
  return img;
}

/// Shows the hand [shape] on [side], as a game does.
void _show(Node root, String side, String shape) {
  final hands = [
    for (final n in _all(root))
      if (n.name.startsWith('mesh_hand_${side}_')) n,
  ];
  final own = hands.firstWhere((n) => n.name == 'mesh_hand_${side}_open');
  for (final n in hands) {
    final on = n.name == 'mesh_hand_${side}_$shape';
    n.visible = on;
    if (!on || identical(n, own)) continue;
    final from = _all(own).firstWhere((x) => x.skin != null).skin!;
    final m = _all(n).firstWhere((x) => x.skin != null);
    m.skin = Skin(
      joints: from.joints,
      inverseBind: from.inverseBind,
      jointIndices: m.skin!.jointIndices,
      weights: m.skin!.weights,
      mesh: m.mesh!,
    );
  }
}

/// The gun turned to stand up with its muzzle to the picture's right.
Node _upright(Node gun) => Node(
  rotation:
      Quaternion.axisAngle(Vector3(0, 1, 0), math.pi / 2) *
      Quaternion.axisAngle(Vector3(1, 0, 0), swordSeat - math.pi / 2),
  children: [gun],
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the guns sheet', () async {
    expect(await GpuRenderer.prepare(), isTrue);
    final r = GpuRenderer();
    Directory(_out).createSync(recursive: true);
    final types = [
      for (final t in weaponTypesOf(WeaponKind.gun))
        if (_types.isEmpty || _types.split(',').contains(t.id)) t,
    ];
    final designs = [
      for (final t in types)
        for (final c in _ways.isEmpty ? t.colourways.take(1) : t.colourways)
          WeaponDesign(t.id, c.id),
    ];
    const w = 440, h = 320;
    const cols = 3;
    const rows = _held ? 2 : 1;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec)
      ..drawColor(const ui.Color(_bg), ui.BlendMode.src);
    final man = exportRealisticBody(
      RealisticDesign.dressed(),
      picture: 512,
      clips: _held
          ? [
              bakeRealisticClip(
                'standEasy',
                realisticRig(RealisticBody.build(RealisticDesign.dressed())),
              ),
            ]
          : const [],
    );
    for (final (row, d) in designs.indexed) {
      final info = exportGearGlbInfo(d, look: FacetLook.clean)!;
      // ignore: avoid_print
      print(
        '${d.label}: ${(info.json['extras']! as Map)['triangles']} triangles',
      );
      Future<Node> gun() async =>
          (await loadGltfModel(info.bytes, name: d.label)).node;
      final size = (info.json['extras']! as Map)['triangles'] as int;
      expect(size, greaterThan(50));
      final wide = d.type == 'pistol' ? 0.3 : 0.62;
      for (final (i, (yaw, pitch)) in const [
        (0.0, 0.0),
        (math.pi, 0.0),
        (0.75, -0.45),
      ].indexed) {
        final img = await _shot(
          r,
          _upright(await gun()),
          Vector3(0.05, 0.02, 0),
          wide * h / w * 1.05,
          yaw,
          w,
          h,
          pitch: pitch,
        );
        canvas.drawImage(
          img,
          ui.Offset(i * w * 1.0, row * rows * h * 1.0),
          ui.Paint(),
        );
      }
      if (!_held) continue;
      Future<(Node, Vector3)> holder({bool aim = false}) async {
        final m = await loadGltfModel(man.glb, name: 'man');
        m.animations['standEasy']!.apply(0);
        if (aim) {
          // (Only to see it in the hand from the side.)
          hangArms(m.node, 8);
          m.node.find('upperArmR')!.rotation = Quaternion.axisAngle(
            Vector3(1, 0, 0),
            -0.5,
          );
          m.node.find('lowerArmR')!.rotation = Quaternion.axisAngle(
            Vector3(1, 0, 0),
            -1.07,
          );
          m.node.find('handR')!.rotation = Quaternion.identity();
        }
        _show(m.node, 'R', 'trigger');
        final grip = _all(m.node).firstWhere((n) => n.name == 'grip_R');
        final g = await gun()
          ..scale = Vector3.all(ps2GunScale(man.body.ps2!));
        grip.add(g);
        final at = <Node, Matrix4>{};
        m.node.visit(Matrix4.identity(), (n, world) => at[n] = world.clone());
        return (m.node, at[grip]!.getTranslation());
      }

      for (final (i, (aim, yaw, pitch, span)) in const [
        (true, -math.pi / 2, 0.0, 0.42),
        (true, 0.6, -0.35, 0.42),
        (false, 0.45, -0.06, 2.0),
      ].indexed) {
        final (node, at) = await holder(aim: aim);
        final img = await _shot(
          r,
          node,
          span > 1 ? Vector3(0, 0.95, 0) : at + Vector3(0, 0.02, 0.05),
          span,
          yaw,
          w,
          h,
          pitch: pitch,
        );
        canvas.drawImage(
          img,
          ui.Offset(i * w * 1.0, (row * rows + 1) * h * 1.0),
          ui.Paint(),
        );
      }
    }
    final out = await rec.endRecording().toImage(
      w * cols,
      h * rows * designs.length,
    );
    final png = await out.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/$_name.png').writeAsBytesSync(png!.buffer.asUint8List());
  }, timeout: const Timeout(Duration(minutes: 10)));
}
