// Pictures of the Weapon Creator's guns, drawn from their exported files
// read back: each from both sides and at an angle, and in the hand of a
// non-anime character (the 'trigger' hand shown, the gun on its `grip_R`).
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/gun_sheet_test.dart --dart-define=OUT=/some/dir \
//     [--dart-define=TYPES=pistol] [--dart-define=WAYS=all]
//     [--dart-define=WHO=man,smallwoman,bigman] [--dart-define=ALONE=false]
//     [--dart-define=HELD=false] [--dart-define=NAME=guns]
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:character_creator/src/realistic_moves.dart';
import 'package:character_creator/src/render.dart' show buildModelJob;
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';

const _out = String.fromEnvironment('OUT', defaultValue: 'build/guns');
const _types = String.fromEnvironment('TYPES');
const _name = String.fromEnvironment('NAME', defaultValue: 'guns');
const _ways = String.fromEnvironment('WAYS');
const _alone = bool.fromEnvironment('ALONE', defaultValue: true);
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

/// The `gearScale` the file [glb] gives its right hand.
double _gripScale(Uint8List glb) {
  final nodes = (glbJson(glb)!['nodes']! as List).cast<Map>();
  final grip = nodes.firstWhere((n) => n['name'] == 'grip_R');
  return ((grip['extras'] as Map)['gearScale'] as num).toDouble();
}

/// The gun turned to stand up with its muzzle to the picture's right.
Node _upright(Node gun) => Node(
  rotation:
      Quaternion.axisAngle(Vector3(0, 1, 0), math.pi / 2) *
      Quaternion.axisAngle(Vector3(1, 0, 0), swordSeat - math.pi / 2),
  children: [gun],
);

/// How far ahead of the grip each gun's middle is, and how wide it is.
const _size = {
  'pistol': (0.05, 0.27),
  'revolver': (0.1, 0.37),
  'smallMachineGun': (0.04, 0.58),
  'pumpShotgun': (0.18, 0.56),
  'sciFiRifle': (0.07, 0.66),
};

/// Someone to hold a gun: the file, and how tall. As the creators export
/// a character that carries one: its hand closed, the gun's size on its
/// `grip_R`.
({Uint8List glb, double tall}) _holder(String who, WeaponDesign gun) {
  final k = who.contains('small')
      ? 0.86
      : who.contains('big')
      ? 1.14
      : 1.0;
  if (who.contains('anime')) {
    final kid = who.contains('kid');
    final d =
        (kid
                ? boDesign
                : who.contains('woman')
                ? junoDesign
                : keiDesign)
            .copyWith(proportions: Proportions(height: k))
            .withWeapon(WeaponCarry.rightHand, gun);
    final model = buildModelJob((d.toJson(), FacetLook.clean.index));
    return (glb: exportFacetGlb(model, faces: false), tall: d.toSpec().height);
  }
  final d =
      RealisticDesign.dressed(
            sex: who.contains('woman')
                ? RealisticSex.female
                : RealisticSex.male,
          )
          .copyWith(
            proportions: Proportions(height: k),
            tweaks: BodyTweaks(hands: (k - 1) * 7),
          )
          .withWeapon(WeaponCarry.rightHand, gun);
  final e = exportRealisticBody(
    d,
    picture: 512,
    faces: false,
    clips: [
      if (_stand)
        bakeRealisticClip('standEasy', realisticRig(RealisticBody.build(d))),
    ],
  );
  return (glb: e.glb, tall: d.spec.height);
}

const _whos = String.fromEnvironment('WHO', defaultValue: 'man');
const _stand = bool.fromEnvironment('STAND', defaultValue: true);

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
    const h = 270;
    // Each picture's place in the row and its width.
    final cells = [
      if (_alone) ...const [(0, 420), (420, 420), (840, 420)],
    ];
    var width = _alone ? 1260 : 0;
    final whos = _held ? _whos.split(',') : const <String>[];
    for (final _ in whos) {
      cells
        ..add((width, 420))
        ..addAll([if (_stand) (width + 420, 200)]);
      width += _stand ? 620 : 420;
    }
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec)
      ..drawColor(const ui.Color(_bg), ui.BlendMode.src);
    final people = [for (final who in whos) _holder(who, designs.first)];
    for (final (row, d) in designs.indexed) {
      var cell = 0;
      void put(ui.Image img) {
        canvas.drawImage(
          img,
          ui.Offset(cells[cell].$1 * 1.0, row * h * 1.0),
          ui.Paint(),
        );
        cell++;
      }

      final info = exportGearGlbInfo(d, look: FacetLook.clean)!;
      final triangles = (info.json['extras']! as Map)['triangles'] as int;
      // ignore: avoid_print
      print('${d.label}: $triangles triangles');
      Future<Node> gun() async =>
          (await loadGltfModel(info.bytes, name: d.label)).node;
      final (mid, wide) = _size[d.type]!;
      for (final (yaw, pitch) in [
        if (_alone) ...const [(0.0, 0.0), (math.pi, 0.0), (0.75, -0.45)],
      ]) {
        put(
          await _shot(
            r,
            _upright(await gun()),
            Vector3(mid, 0.025, 0),
            math.max(wide * h / 420, 0.21) * 1.08,
            yaw,
            420,
            h,
            pitch: pitch,
          ),
        );
      }
      for (final e in people) {
        for (final aim in [true, if (_stand) false]) {
          final m = await loadGltfModel(e.glb, name: 'holder');
          m.animations['standEasy']?.apply(0);
          if (aim) {
            // (Only to see it in the hand.)
            hangArms(m.node, 8);
            for (final (j, a) in const [
              ('upperArmR', -0.5),
              ('lowerArmR', -1.07),
              ('handR', 0.0),
            ]) {
              m.node.find(j)!.rotation = Quaternion.axisAngle(
                Vector3(1, 0, 0),
                a,
              );
            }
          }
          final grip = _all(m.node).firstWhere((n) => n.name == 'grip_R');
          final size = _gripScale(e.glb);
          grip.add(
            await gun()
              ..scale = Vector3.all(size),
          );
          // ignore: avoid_print
          if (aim && row == 0) print('held at ${size.toStringAsFixed(3)}');
          final at = <Node, Matrix4>{};
          m.node.visit(Matrix4.identity(), (n, w) => at[n] = w.clone());
          final hand = at[grip]!.getTranslation();
          final tall = e.tall;
          put(
            aim
                ? await _shot(
                    r,
                    m.node,
                    hand + Vector3(-0.02, 0.02, mid * 0.8) * math.max(size, 1),
                    math.max(wide * h / 420, 0.21) * 1.35 * math.max(size, 1),
                    -1.05,
                    420,
                    h,
                    pitch: -0.22,
                  )
                : await _shot(
                    r,
                    m.node,
                    Vector3(-0.05, tall / 2 + 0.02, 0),
                    tall * 1.12,
                    -0.5,
                    200,
                    h,
                    pitch: -0.05,
                  ),
          );
        }
      }
    }
    final out = await rec.endRecording().toImage(width, h * designs.length);
    final png = await out.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/$_name.png').writeAsBytesSync(png!.buffer.asUint8List());
  }, timeout: const Timeout(Duration(minutes: 10)));
}
