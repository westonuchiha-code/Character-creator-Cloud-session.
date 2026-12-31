// Pictures of the first town for review, from its exported file:
// the plan from above and views from the street.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     test/town_view_test.dart --dart-define=OUT=<folder> \
//     --dart-define=ONLY=plan,lane --dart-define=LOOK=fog
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:export_assets/town.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lighting_kit/lighting_kit.dart';
import 'package:room_kit/room_kit.dart';

const _out = String.fromEnvironment('OUT', defaultValue: 'build/town');
const _only = String.fromEnvironment('ONLY');
const _look = String.fromEnvironment('LOOK', defaultValue: 'fog');
const _evening = bool.fromEnvironment('EVENING');
const _far = String.fromEnvironment('FAR', defaultValue: '85');

/// Views from a standing person's eyes: from (x, z), towards (x, z).
const views = {
  'lane': ((-41.0, 3.4), (-14.0, -3.0)),
  'square': ((5.0, 7.6), (-8.0, -8.0)),
  'neighbour': ((-1.5, 3.0), (-9.5, -10.0)),
  'grass': ((2.0, -21.0), (-2.0, -46.0)),
  'lake': ((19.5, 9.0), (28.0, 24.0)),
  'lab': ((19.0, -1.0), (28.0, -19.0)),
  'homes': ((3.0, -6.5), (-9.0, 11.0)),
};

void main() {
  test('the town', () async {
    final font = File('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf');
    if (font.existsSync()) {
      final l = FontLoader('Label')
        ..addFont(Future.value(ByteData.sublistView(font.readAsBytesSync())));
      await l.load();
    }
    Directory(_out).createSync(recursive: true);
    final d = firstTown();
    // ignore: avoid_print
    print(
      '${d.objects.length} things, ${d.buildings.map((b) => b.id).toList()}, '
      '${d.fenceRuns.length} fences, ${d.linings.length} woods',
    );
    final file = File('../../assets/exports/town.glb');
    if (!const bool.fromEnvironment('SAME') || !file.existsSync()) {
      file.writeAsBytesSync(exportRoomGlb(d, look: FacetLook.clean));
    }
    final Uint8List bytes = file.readAsBytesSync();
    final root = await loadGltf(bytes, name: 'town');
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
        walkSoilAtGrid(d, (x + townWide / 2) * 2, (z + townDeep / 2) * 2);

    if (wanted('plan')) {
      // From high up through a long lens, no fog.
      final s = Scene(
        sky: 0xFF30363A,
        ambient: 0xFF9AA0A4,
        sunDirection: Vector3(-0.4, -1, -0.5),
        sunColor: 0xFF8C8878,
        fogNear: 900,
        fogFar: 1000,
      );
      root.visit(Matrix4.identity(), (n, _) {
        if (n.name == 'area_sky' || n.name == 'area_backdrop') {
          n.visible = false;
        }
      });
      s.root.add(root);
      const size = 1500, up = 330.0;
      final c = Camera(
        pitch: -math.pi / 2 + 0.0001,
        fov: 2 * math.atan(71 / up) * 180 / math.pi,
        near: 50,
      )..position = Vector3(0, up, 0);
      final bare = await draw(s, c, size, size, 1000);
      await save(bare, 'plan_bare');
      final rec = ui.PictureRecorder();
      final on = ui.Canvas(rec)..drawImage(bare, ui.Offset.zero, ui.Paint());
      const perMetre = size / 142;
      void label(String text, double x, double z, [double fontSize = 26]) {
        final (px, pz) = placed(x, z);
        final b =
            ui.ParagraphBuilder(
                ui.ParagraphStyle(
                  fontFamily: 'Label',
                  fontSize: fontSize,
                  textAlign: ui.TextAlign.center,
                ),
              )
              ..pushStyle(
                ui.TextStyle(
                  color: const ui.Color(0xFFFFFFFF),
                  shadows: const [
                    ui.Shadow(blurRadius: 5),
                    ui.Shadow(blurRadius: 9),
                  ],
                ),
              )
              ..addText(text);
        final para = b.build()
          ..layout(const ui.ParagraphConstraints(width: 300));
        on.drawParagraph(
          para,
          ui.Offset(
            size / 2 + px * perMetre - 150,
            size / 2 + pz * perMetre - para.height / 2,
          ),
        );
      }

      for (final (text, x, z) in const [
        ('Your house', -23.0, 12.0),
        ("Rival's house", -3.5, 14.5),
        ("Gamer's house", -30.0, -15.0),
        ("Neighbour's", -9.0, -11.5),
        ("Old couple's", 13.5, -10.5),
        ('The lab', 28.0, -33.0),
        ('The dark lake', 28.0, 33.0),
        ('The square', 0.0, 4.0),
        ('Tall grass', -1.0, -45.0),
        ('Way out north', -2.0, -77.0),
        ('Lane west', -53.0, 0.5),
      ]) {
        label(text, x, z);
      }
      await save(await rec.endRecording().toImage(size, size), 'plan');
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
    final look = lightingLooks.firstWhere((l) => l.id == _look);
    for (final MapEntry(key: name, value: (from, to)) in views.entries) {
      if (!wanted(name)) continue;
      final s = Scene(fogNear: 3, fogFar: double.parse(_far));
      s.root.add(root);
      final (x, z) = placed(from.$1, from.$2);
      final (tx, tz) = placed(to.$1, to.$2);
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
      final eye = Vector3(x, ground(x, z) + 1.7, z);
      final aim = Vector3(tx, ground(tx, tz) + 1.9, tz);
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
