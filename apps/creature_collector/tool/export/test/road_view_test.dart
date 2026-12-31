// Pictures of the first road for review, from its exported file: from
// above, and from behind somebody walking it.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     test/road_view_test.dart --dart-define=OUT=<folder> \
//     --dart-define=ONLY=plan,gate --dart-define=LOOK=fog
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_creator/src/realistic_moves.dart' show hangArms;
import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:character_kit/realistic.dart' show RealisticDesign;
import 'package:export_assets/people.dart';
import 'package:export_assets/road.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lighting_kit/lighting_kit.dart';
import 'package:room_kit/room_kit.dart';

const _out = String.fromEnvironment('OUT', defaultValue: 'build/road');
const _only = String.fromEnvironment('ONLY');
const _look = String.fromEnvironment('LOOK', defaultValue: 'fog');
const _evening = bool.fromEnvironment('EVENING');
const _far = String.fromEnvironment('FAR', defaultValue: '85');

/// Views over somebody's shoulder: they stand at (x, u) looking towards
/// (x, u), the camera behind them and higher.
const views = {
  'gate': ((0.3, 4.5), (-6.0, 24.0)),
  'sign': ((1.2, 2.0), (3.4, 14.0)),
  'up1': ((-23.0, 20.0), (-26.0, 36.0)),
  'rest': ((-24.0, 43.0), (-10.0, 53.0)),
  'pocket': ((24.0, 82.0), (36.0, 92.0)),
  'band': ((-21.0, 104.0), (-8.0, 122.0)),
  'jump': ((13.0, 133.0), (0.0, 105.0)),
  'dead': ((-20.0, 129.0), (-36.0, 133.0)),
  'fork': ((26.0, 142.0), (20.0, 160.0)),
  'short': ((27.0, 148.0), (20.0, 163.0)),
  'top': ((6.0, 184.0), (0.0, 205.0)),
  'back': ((2.0, 172.0), (0.0, 130.0)),
  'gift': ((-20.6, 46.2), (-21.5, 49.2)),
  'told': ((15.6, 129.2), (13.5, 131.5)),
};

void main() {
  test('the road', () async {
    final font = File('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf');
    if (font.existsSync()) {
      final l = FontLoader('Label')
        ..addFont(Future.value(ByteData.sublistView(font.readAsBytesSync())));
      await l.load();
    }
    Directory(_out).createSync(recursive: true);
    final d = firstRoad();
    // ignore: avoid_print
    print(
      '${d.objects.length} things, ${d.fenceRuns.length} fences, ${d.linings.length} woods',
    );
    final file = File('../../assets/exports/road_1.glb');
    if (!const bool.fromEnvironment('SAME') || !file.existsSync()) {
      file.writeAsBytesSync(exportRoomGlb(d, look: FacetLook.clean));
    }
    final Uint8List bytes = file.readAsBytesSync();
    final root = await loadGltf(bytes, name: 'road');
    var tris = 0;
    root.visit(Matrix4.identity(), (n, _) {
      tris += n.mesh?.triangleCount ?? 0;
    });
    // ignore: avoid_print
    print('${bytes.length ~/ 1024} KB, $tris triangles');
    // The lamps' light, from the file's own notes.
    final jsonLength = ByteData.sublistView(bytes).getUint32(12, Endian.little);
    final json = jsonDecode(
      utf8.decode(bytes.sublist(20, 20 + jsonLength)),
    ) as Map<String, Object?>;
    final lamps = <PointLight>[];
    for (final n in (json['nodes']! as List).cast<Map<String, Object?>>()) {
      if ((n['extras'] as Map?)?['logic'] case {'light': final Map l}) {
        final at = (n['translation']! as List).cast<num>();
        final g = (l['glow'] as List).cast<num>();
        lamps.add(
          PointLight(
            position: Vector3(
              at[0].toDouble(),
              at[1] + g[1].toDouble(),
              at[2].toDouble(),
            ),
            color:
                0xFF000000 |
                int.parse((l['colour'] as String).substring(1), radix: 16),
            range: (l['range'] as num) * 1.4,
          ),
        );
      }
    }
    // ignore: avoid_print
    print('${lamps.length} lamps');
    expect(await GpuRenderer.prepare(), isTrue);
    final r = GpuRenderer();
    Future<ui.Image> draw(Scene s, Camera c, int w, int h, double far) async {
      late ui.Image img;
      for (var i = 0; i < 2; i++) {
        img = await r.renderImage(
          s,
          c,
          RenderOptions.clean.copyWith(drawDistance: far),
          width: w,
          height: h,
        );
      }
      return img;
    }

    Future<void> save(ui.Image img, String name) async {
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      File('$_out/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
    }

    bool wanted(String n) => _only.isEmpty || _only.split(',').contains(n);
    double ground(double x, double z) =>
        walkSoilAtGrid(d, (x + roadWide / 2) * 2, (z + roadDeep / 2) * 2);

    if (wanted('plan')) {
      // From high up through a long lens, no fog.
      final s = Scene(
        sky: 0xFF30363A,
        ambient: 0xFF9AA0A4,
        sunDirection: Vector3(-0.4, -1, -0.5),
        sunColor: 0xFF8C8878,
        fogNear: 1900,
        fogFar: 2000,
      );
      root.visit(Matrix4.identity(), (n, _) {
        if (n.name == 'area_sky' || n.name == 'area_backdrop') {
          n.visible = false;
        }
      });
      s.root.add(root);
      const size = 1800, up = 700.0;
      final c = Camera(
        pitch: -math.pi / 2 + 0.0001,
        fov: 2 * math.atan(roadDeep / 2 / up) * 180 / math.pi,
        near: 50,
      )..position = Vector3(0, up, 0);
      final bare = await draw(s, c, size ~/ 2, size, 2000);
      await save(bare, 'plan');
      s.root.children.remove(root);
      root.visit(Matrix4.identity(), (n, _) {
        if (n.name == 'area_sky' || n.name == 'area_backdrop') {
          n.visible = true;
        }
      });
    }

    // (In fog this thick nothing far off is seen: no hills, no clouds.)
    root.visit(Matrix4.identity(), (n, _) {
      if (n.name == 'area_backdrop' || n.name.startsWith('sky_')) {
        n.visible = false;
      }
    });
    // (An ordinary grown figure, to give the size of it: not the player,
    // who is not made yet.)
    final walker = (await loadGltfModel(
      realisticGlbJob((
        RealisticDesign.dressed().toJson(),
        const [],
        false,
        512,
      )),
      name: 'walker',
    )).node;
    hangArms(walker, 9);
    // The two who are there, each at their own mark.
    final there = <Node>[];
    for (final (i, name, move, at) in const [
      (0, 'road_walker', 'benchTalk', 1.0),
      (1, 'road_jumper', 'talkExplain', 1.0),
    ]) {
      final file = realisticGlbJob((
        townspeople[name]!().toJson(),
        [move],
        false,
        1024,
      ));
      final model = await loadGltfModel(file, name: name);
      Animator(model.animations)
        ..play(model.animations.keys.first, fade: 0)
        ..update(at);
      final m = d.marks.where((m) => m.kind == MarkKind.npc).elementAt(i);
      final turn = Quaternion.axisAngle(
        Vector3(0, 1, 0),
        m.facing * math.pi / 180,
      );
      // (Seated: their seat over the mark, not their feet.)
      final clip = (glbJson(file)['animations']! as List).first as Map;
      final seat =
          (((clip['extras']! as Map)['everyday'] as Map?)?['furniture']
                      as List?)
                  ?.cast<Map>()
                  .where((f) => f['kind'] == 'bench')
                  .firstOrNull?['at']
              as List?;
      final back = turn.rotated(
        Vector3(0, 0, -((seat?[2] as num?)?.toDouble() ?? 0)),
      );
      model.node
        ..rotation = turn
        ..position = Vector3(m.x + back.x, ground(m.x, m.z), m.z + back.z);
      there.add(model.node);
    }
    final look = lightingLooks.firstWhere((l) => l.id == _look);
    for (final MapEntry(key: name, value: (from, to)) in views.entries) {
      if (!wanted(name)) continue;
      final s = Scene(fogNear: 3, fogFar: double.parse(_far));
      s.root.add(root);
      final (x, z) = onRoad(from.$1, from.$2);
      final (tx, tz) = onRoad(to.$1, to.$2);
      applyLook(s, look);
      s.lights.addAll(lamps);
      if (!_evening) {
        // (The Fog look a little darker, as a game may set it.)
        s
          ..sky = 0xFF8E9698
          ..skyHorizon = 0xFFA2A9A8
          ..fogColor = 0xFFA2A9A8
          ..ambient = 0xFF6E767C
          ..sunColor = 0xFF45463F;
      }
      if (_evening) {
        // The same fog as the light goes.
        s
          ..sky = 0xFF3E474C
          ..skyHorizon = 0xFF59636A
          ..fogColor = 0xFF59636A
          ..ambient = 0xFF5A646C
          ..sunColor = 0xFF2C3234;
      }
      s
        ..fogNear = 9
        ..fogFar = double.parse(_far);
      // (3.4 m behind them, over the right shoulder.)
      final far = math.sqrt((tx - x) * (tx - x) + (tz - z) * (tz - z));
      final (fx, fz) = ((tx - x) / far, (tz - z) / far);
      final (ex, ez) = (x - fx * 3.4 - fz * 0.7, z - fz * 3.4 + fx * 0.7);
      final eye = Vector3(
        ex,
        math.max(ground(x, z) + 2.3, ground(ex, ez) + 0.8),
        ez,
      );
      final aim = Vector3(tx, ground(tx, tz) + 1.2, tz);
      walker.position = Vector3(x, ground(x, z), z);
      walker.rotation = Quaternion.axisAngle(
        Vector3(0, 1, 0),
        math.atan2(fx, fz),
      );
      s.root.add(walker);
      there.forEach(s.root.add);
      final v = (aim - eye).normalized();
      final c = Camera(
        yaw: math.atan2(-v.x, -v.z),
        pitch: math.asin(v.y),
        fov: 58,
        near: 0.1,
      )..position = eye;
      final img = await draw(s, c, 1280, 960, 160);
      final rec = ui.PictureRecorder();
      paintGraded(
        ui.Canvas(rec),
        img,
        const ui.Rect.fromLTWH(0, 0, 1280, 960),
        const LookGrade(saturation: 0.72, contrast: 1.06, vignette: 0.25),
      );
      await save(await rec.endRecording().toImage(1280, 960), '${name}_$_look');
      s.root.children.remove(root);
    }
  }, timeout: const Timeout(Duration(minutes: 9)));
}
