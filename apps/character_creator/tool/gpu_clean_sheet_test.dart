// The clean look on the graphics card, "Dreamcast 2" (GPU job 4): each
// kind of thing the creators make drawn in the PS1 look and the clean one
// side by side (character, car, room, big hall, item, weapon, spider,
// clear plastic, a character mid-move), then close-ups of what the clean
// look adds (lamp light per pixel, textures far away, smooth edges), and
// the big hall's time a frame at the Room Creator's stage size.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/gpu_clean_sheet_test.dart --dart-define=OUT=../../review/gpu/job4_clean.png
//
// CRISP=true writes only the faces' close-up instead (clean look, 4x
// enlarged): the face smoothed as job 4 drew it, and crisp (Surface.crisp).
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:car_kit/car_kit.dart';
import 'package:character_creator/src/render.dart' show relaxArms;
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_kit/item_kit.dart';
import 'package:monster_kit/monster_kit.dart';
import 'package:room_kit/room_kit.dart';

const out = String.fromEnvironment(
  'OUT',
  defaultValue: 'build/gpu/job4_clean.png',
);
const flutterRoot = String.fromEnvironment(
  'FLUTTER_ROOT',
  defaultValue: '/opt/flutter',
);
const _w = 560, _h = 420, _gap = 6, _label = 24;
const _bg = 0xFF4A5058;
const _crispOnly = bool.fromEnvironment('CRISP');

/// The clean look before job 4 (no per-pixel light, mips or smoothing).
const _oldClean = RenderOptions(
  lowRes: 0,
  wobble: false,
  smoothTextures: true,
  drawDistance: 120,
);

Future<void> _fonts() async {
  const mf = '$flutterRoot/bin/cache/artifacts/material_fonts';
  final l = FontLoader('Roboto');
  final f = File('$mf/Roboto-Regular.ttf');
  if (f.existsSync()) {
    l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
  }
  await l.load();
}

/// A camera looking at [target] from [yaw]/[pitch], far enough to fit
/// [span] metres.
Camera _look(
  Vector3 target,
  double span,
  double yaw,
  double pitch, {
  double fov = 30,
}) {
  final cam = Camera(yaw: yaw, pitch: pitch, fov: fov, near: 0.02);
  final dist = span / 2 / math.tan(fov / 2 * math.pi / 180);
  cam.position = target - cam.forward * dist;
  return cam;
}

/// The world bounds of every mesh under [root].
(Vector3, Vector3) _bounds(Node root) {
  final lo = Vector3.all(1e9), hi = Vector3.all(-1e9);
  root.visit(Matrix4.identity(), (node, world) {
    final m = node.mesh;
    if (m == null) return;
    final p = m.positions;
    for (var i = 0; i < p.length; i += 3) {
      final v = world.transform3(Vector3(p[i], p[i + 1], p[i + 2]));
      lo.setValues(
        math.min(lo.x, v.x),
        math.min(lo.y, v.y),
        math.min(lo.z, v.z),
      );
      hi.setValues(
        math.max(hi.x, v.x),
        math.max(hi.y, v.y),
        math.max(hi.z, v.z),
      );
    }
  });
  return (lo, hi);
}

Camera _fit(Node root, double yaw, double pitch, {double k = 1.15}) {
  final (lo, hi) = _bounds(root);
  final size = hi - lo;
  final span = math.max(size.y, math.max(size.x, size.z)) * k;
  return _look((lo + hi) * 0.5, span, yaw, pitch);
}

Scene _stage(Node root, {int sky = _bg}) => Scene(
  sky: sky,
  ambient: 0xFF505868,
  sunDirection: Vector3(-0.4, -1, -0.6),
  fogNear: 60,
  fogFar: 90,
)..root.add(root);

/// A case: its title and, for a look, its scene and camera and what to
/// let go after.
typedef _Case = (
  String,
  Future<(Scene, Camera, void Function())> Function(FacetLook look),
);

/// A small lamp near [at] in front of the camera (so the stage shows
/// point light, as the Room Creator's lamps do).
PointLight _lamp(Vector3 at) =>
    PointLight(position: at, color: 0xFFFFC890, range: 1.6, intensity: 1.4);

/// A move made of keys: arms swinging, a step and a bent knee.
AnimationClip _stepClip(Map<String, Node> joints) {
  Float32List q(Vector3 axis, List<double> angles) => Float32List.fromList([
    for (final a in angles)
      ...() {
        final r = Quaternion.axisAngle(axis, a);
        return [r.x, r.y, r.z, r.w];
      }(),
  ]);
  final times = Float32List.fromList([0, 0.5, 1]);
  final x = Vector3(1, 0, 0), z = Vector3(0, 0, 1);
  Channel ch(String joint, Vector3 axis, List<double> a) =>
      Channel(joints[joint]!, AnimPath.rotation, times, q(axis, a));
  return AnimationClip('step', [
    ch('upperArmL', z, [1.1, 0.9, 1.1]),
    ch('upperArmR', z, [-1.1, -0.9, -1.1]),
    ch('lowerArmL', x, [-0.2, -1.2, -0.2]),
    ch('lowerArmR', x, [-1.2, -0.2, -1.2]),
    ch('upperLegL', x, [-0.6, 0.4, -0.6]),
    ch('upperLegR', x, [0.4, -0.6, 0.4]),
    ch('lowerLegL', x, [0.9, 0.1, 0.9]),
    ch('lowerLegR', x, [0.1, 0.9, 0.1]),
    ch('spine', Vector3(0, 1, 0), [0.25, -0.25, 0.25]),
  ]);
}

CharacterDesign _clearJacket() {
  const id = 'jacket_clear_vinyl';
  final jacket = FacetParts.top(id)!;
  final top = FacetParts.top('hoodie_pullover_kangaroo')!;
  return junoDesign.copyWith(
    top: 'hoodie_pullover_kangaroo',
    outer: id,
    clear: {CharacterDesign.outerClear: 'smoke'},
    colors: {
      ...junoDesign.colors,
      ...top.colorways[1].colors,
      ...jacket.colorways[3].colors,
    },
  );
}

Future<(Scene, Camera, void Function())> _room(RoomDesign d, double k) async {
  final v = await instantiateRoom(buildRoomModel(d));
  final (near, far) = roomFogRange(d);
  final scene = Scene(
    sky: 0xFF1A1C22,
    ambient: 0xFF6A6C74,
    sunDirection: Vector3(-0.3, -1, -0.5),
    sunColor: 0xFFE8E2D6,
    fogNear: near,
    fogFar: far,
  )..root.add(v.root);
  v.light(scene);
  final cam = Camera(fov: 40, pitch: -0.6, yaw: 0.75);
  final span = math.max(d.widthM, d.depthM);
  cam.position =
      Vector3(0, d.height * 0.3, 0) -
      cam.forward *
          ((span * 1.1 / 2 / math.tan(20 * math.pi / 180) + span * 0.25) * k);
  v.cutaway(cam.forward);
  return (scene, cam, v.dispose);
}

final _cases = <_Case>[
  (
    'Character',
    (look) async {
      final c = await buildFacet(junoDesign.toSpec(), look: look);
      relaxArms(c);
      final s = c.model.spec;
      final scene = _stage(c.root)
        ..lights.add(_lamp(Vector3(0.45, s.neckY, 0.6)));
      return (scene, _fit(c.root, 0.5, -0.05), c.dispose);
    },
  ),
  (
    'Car',
    (look) async {
      final car = await instantiateCar(buildCarModel(CarKit.start));
      final scene = _stage(car.root);
      return (scene, _fit(car.root, 2.4, -0.3, k: 1.0), car.dispose);
    },
  ),
  ('Room (living room)', (look) => _room(livingRoomSample, 0.7)),
  ('Room Creator: big hall', (look) => _room(bigHallSample, 0.45)),
  (
    'Item',
    (look) async {
      final it = await instantiateItem(buildItemModel(ItemKit.start, look));
      final scene = _stage(it.root);
      return (scene, _fit(it.root, 0.6, -0.3, k: 1.3), it.dispose);
    },
  ),
  (
    'Weapon',
    (look) async {
      final w = await instantiateWeapon(
        buildWeaponModel(const WeaponDesign('longSword'))!,
      );
      final root = Node()..add(w.node);
      w.node.rotation = Quaternion.axisAngle(Vector3(0, 0, 1), -0.6);
      final scene = _stage(root);
      return (scene, _fit(root, 0.4, -0.15, k: 1.1), w.dispose);
    },
  ),
  (
    'Monster (spider)',
    (look) async {
      final m = await instantiateMonster(
        buildMonsterModel(MonsterKit.repair(spiderStart), look),
      );
      m.pose('idle', 0);
      final scene = _stage(m.root);
      return (scene, _fit(m.root, 0.7, -0.35, k: 1.05), m.dispose);
    },
  ),
  (
    'Clear plastic (vinyl jacket)',
    (look) async {
      final c = await buildFacet(_clearJacket().toSpec(), look: look);
      relaxArms(c);
      final s = c.model.spec;
      final mid = (s.hipsY + s.neckY) / 2 + 0.02;
      final scene = _stage(c.root)
        ..lights.add(_lamp(Vector3(-0.5, s.neckY, 0.5)));
      final cam = _look(
        Vector3(0, mid, 0),
        (s.neckY - s.hipsY) * 2.6,
        0.6,
        -0.05,
      );
      return (scene, cam, c.dispose);
    },
  ),
  (
    'Character mid-move (skinned)',
    (look) async {
      final c = await buildFacet(keiDesign.toSpec(), look: look);
      Animator({'step': _stepClip(c.joints)})
        ..play('step', fade: 0)
        ..update(0)
        ..update(0.3);
      final scene = _stage(c.root);
      return (scene, _fit(c.root, -0.7, -0.1), c.dispose);
    },
  ),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  if (_crispOnly) {
    testWidgets('faces: smoothed vs crisp in the clean look', (t) async {
      await t.runAsync(() async {
        await _fonts();
        expect(await GpuRenderer.prepare(), isTrue);
        final r = GpuRenderer();
        final shots = <(String, List<ui.Image>)>[];
        for (final (name, d, yaw) in [
          ('Juno', junoDesign, 0.5),
          ('Kei', keiDesign, -0.4),
        ]) {
          final c = await buildFacet(d.toSpec(), look: FacetLook.clean);
          relaxArms(c);
          final s = c.model.spec;
          final scene = _stage(c.root);
          final faces = <Surface>[];
          c.root.visit(Matrix4.identity(), (n, _) {
            for (final m in [n.material, ...?n.parts?.map((p) => p.$3)]) {
              if (m != null && m.crisp) faces.add(m);
            }
          });
          final pics = <ui.Image>[];
          for (final crisp in [false, true]) {
            for (final f in faces) {
              f.crisp = crisp;
            }
            for (final (k, w, h) in [(3.2, _w ~/ 4, _h ~/ 4), (1.6, _w, _h)]) {
              final cam = _look(
                Vector3(0.02, s.neckY + s.head.height * 0.5, 0),
                s.head.height * k,
                yaw,
                -0.05,
              );
              pics.add(
                await r.renderImage(
                  scene,
                  cam,
                  RenderOptions.clean,
                  width: w,
                  height: h,
                ),
              );
            }
          }
          shots.add((name, pics));
          c.dispose();
        }
        const colW = _w + _gap, rowH = _h + _label + _gap, head = 40;
        final width = colW * 2 + _gap, height = head + rowH * 4;
        final rec = ui.PictureRecorder();
        final c = ui.Canvas(rec)
          ..drawRect(
            ui.Rect.fromLTWH(0, 0, width + 0.0, height + 0.0),
            ui.Paint()..color = const ui.Color(0xFF15161A),
          );
        void text(String s, double x, double y, {double size = 16}) =>
            (TextPainter(
              text: TextSpan(
                text: s,
                style: TextStyle(
                  fontFamily: 'Roboto',
                  fontSize: size,
                  color: const Color(0xFFF2F2F4),
                ),
              ),
              textDirection: TextDirection.ltr,
            )..layout(maxWidth: width - 12.0)).paint(c, Offset(x, y));
        text(
          'Clean look ("Dreamcast 2").  Left: face smoothed (job 4).  '
          'Right: face crisp',
          _gap + 0.0,
          10,
          size: 20,
        );
        var y = head + 0.0;
        for (final (name, pics) in shots) {
          for (final (row, label) in [
            (0, '$name, small picture enlarged 4x'),
            (1, '$name, close'),
          ]) {
            text(label, _gap + 0.0, y + 2);
            for (final k in [0, 1]) {
              final img = pics[k * 2 + row];
              c.drawImageRect(
                img,
                ui.Rect.fromLTWH(0, 0, img.width + 0.0, img.height + 0.0),
                ui.Rect.fromLTWH(
                  _gap + k * colW + 0.0,
                  y + _label,
                  _w + 0.0,
                  _h + 0.0,
                ),
                ui.Paint()..filterQuality = ui.FilterQuality.none,
              );
            }
            y += rowH;
          }
        }
        final sheet = await rec.endRecording().toImage(width, height);
        final png = await sheet.toByteData(format: ui.ImageByteFormat.png);
        File(out)
          ..parent.createSync(recursive: true)
          ..writeAsBytesSync(png!.buffer.asUint8List());
        for (final (_, pics) in shots) {
          for (final p in pics) {
            p.dispose();
          }
        }
        r.dispose();
      });
    });
    return;
  }

  testWidgets('PS1 vs clean ("Dreamcast 2") on the graphics card', (t) async {
    await t.runAsync(() async {
      await _fonts();
      expect(
        await GpuRenderer.prepare(),
        isTrue,
        reason: '${GpuRenderer.unavailableReason}',
      );
      // ignore: avoid_print
      print(
        'anti-aliasing ${GpuRenderer.antiAliasAvailable}, '
        'mip levels ${GpuRenderer.mipmapsAvailable}',
      );
      final r = GpuRenderer();
      final rows = <(String, List<ui.Image>)>[];
      for (final (title, make) in _cases) {
        final pics = <ui.Image>[];
        for (final look in [FacetLook.ps1, FacetLook.clean]) {
          final (scene, cam, done) = await make(look);
          pics.add(
            await r.renderImage(scene, cam, look.render, width: _w, height: _h),
          );
          done();
        }
        rows.add((title, pics));
      }

      // Close-ups: a lamp's light on the living room's floor and walls,
      // the big hall's floor running far away, a character's outline.
      final close = <(String, List<ui.Image>)>[];
      {
        final (scene, cam, done) = await _room(livingRoomSample, 0.32);
        close.add((
          'Close-up: lamp light, textures',
          [
            for (final o in [const RenderOptions(), RenderOptions.clean])
              await r.renderImage(scene, cam, o, width: _w, height: _h),
          ],
        ));
        done();
      }
      {
        final (scene, _, done) = await _room(bigHallSample, 1);
        final cam = Camera(fov: 50, pitch: -0.12, yaw: 0.75)
          ..position = Vector3(-6, 1.6, 6);
        close.add((
          'Close-up: floor far away (mip levels)',
          [
            for (final o in [const RenderOptions(), RenderOptions.clean])
              await r.renderImage(scene, cam, o, width: _w, height: _h),
          ],
        ));
        done();
      }
      ui.Image? edgeA, edgeB;
      {
        final c = await buildFacet(junoDesign.toSpec(), look: FacetLook.clean);
        relaxArms(c);
        final s = c.model.spec;
        final scene = _stage(c.root);
        final cam = _look(
          Vector3(0.05, s.neckY + s.head.height * 0.4, 0),
          s.head.height * 3.2,
          0.9,
          -0.05,
        );
        // Small, then enlarged 4x without smoothing: the edges' steps.
        edgeA = await r.renderImage(
          scene,
          cam,
          _oldClean,
          width: _w ~/ 4,
          height: _h ~/ 4,
        );
        edgeB = await r.renderImage(
          scene,
          cam,
          RenderOptions.clean,
          width: _w ~/ 4,
          height: _h ~/ 4,
        );
        c.dispose();
      }

      // The big hall at the Room Creator's stage size: time a frame.
      final timing = <String>[];
      {
        final (scene, cam, done) = await _room(bigHallSample, 0.45);
        for (final (name, o) in [
          ('PS1', const RenderOptions()),
          ('clean before job 4', _oldClean),
          ('clean "Dreamcast 2"', RenderOptions.clean),
        ]) {
          // Whole frames (Dart and the card, waited for).
          (await r.renderImage(
            scene,
            cam,
            o,
            width: 1280,
            height: 1080,
          )).dispose();
          var whole = 0.0, dart = 0.0;
          const n = 10;
          for (var i = 0; i < n; i++) {
            final w = Stopwatch()..start();
            final img = await r.renderImage(
              scene,
              cam,
              o,
              width: 1280,
              height: 1080,
            );
            whole += w.elapsedMicroseconds / 1000;
            dart += r.stats.ms;
            img.dispose();
          }
          timing.add(
            'Big hall 1280x1080, $name: ${(dart / n).toStringAsFixed(1)} ms '
            'Dart, ${(whole / n).toStringAsFixed(1)} ms whole frame '
            '(${r.stats.triangles} triangles, ${scene.lights.length} lamps)',
          );
        }
        done();
      }
      // ignore: avoid_print
      print(timing.join('\n'));

      // The sheet.
      const colW = _w + _gap, rowH = _h + _label + _gap, head = 40;
      final all = [...rows, ...close];
      final width = colW * 2 + _gap;
      final height =
          head + rowH * (all.length + 1) + 22 * (timing.length + 1) + _gap;
      final rec = ui.PictureRecorder();
      final c = ui.Canvas(rec)
        ..drawRect(
          ui.Rect.fromLTWH(0, 0, width + 0.0, height + 0.0),
          ui.Paint()..color = const ui.Color(0xFF15161A),
        );
      void text(String s, double x, double y, {double size = 16}) {
        (TextPainter(
          text: TextSpan(
            text: s,
            style: TextStyle(
              fontFamily: 'Roboto',
              fontSize: size,
              color: const Color(0xFFF2F2F4),
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout(maxWidth: width - 12.0)).paint(c, Offset(x, y));
      }

      void put(ui.Image img, double x, double y, {bool nearest = false}) =>
          c.drawImageRect(
            img,
            ui.Rect.fromLTWH(0, 0, img.width + 0.0, img.height + 0.0),
            ui.Rect.fromLTWH(x, y, _w + 0.0, _h + 0.0),
            ui.Paint()
              ..filterQuality = nearest
                  ? ui.FilterQuality.none
                  : ui.FilterQuality.medium,
          );

      text(
        'Left: PS1 look.   Right: clean look, "Dreamcast 2" (graphics card)',
        _gap + 0.0,
        10,
        size: 20,
      );
      var y = head + 0.0;
      for (final (title, pics) in all) {
        text(title, _gap + 0.0, y + 2);
        for (final (k, img) in pics.indexed) {
          put(img, _gap + k * colW + 0.0, y + _label);
        }
        y += rowH;
      }
      text(
        'Close-up: edges, 4x enlarged.  Left: clean before job 4.  '
        'Right: clean "Dreamcast 2" (smoothed)',
        _gap + 0.0,
        y + 2,
      );
      put(edgeA, _gap + 0.0, y + _label, nearest: true);
      put(edgeB, _gap + colW + 0.0, y + _label, nearest: true);
      y += rowH;
      for (final line in [
        'Software graphics card in this container: '
            'a real card is many times faster.',
        ...timing,
      ]) {
        text(line, _gap + 0.0, y, size: 14);
        y += 22;
      }
      final sheet = await rec.endRecording().toImage(width, height);
      final png = await sheet.toByteData(format: ui.ImageByteFormat.png);
      File(out)
        ..parent.createSync(recursive: true)
        ..writeAsBytesSync(png!.buffer.asUint8List());
      // ignore: avoid_print
      print('wrote $out');
      for (final (_, pics) in all) {
        for (final p in pics) {
          p.dispose();
        }
      }
      edgeA.dispose();
      edgeB.dispose();
      r.dispose();
    });
  }, timeout: const Timeout(Duration(minutes: 15)));
}
