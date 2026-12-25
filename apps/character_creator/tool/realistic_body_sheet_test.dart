// Review sheets of the realistic bodies (master list 10n): the man and
// the woman in their underwear, drawn from their exported .glb files
// read back, on the graphics card; the body sliders' ends; the moves
// (two dances and a walk) as GIFs, played from the files' own
// animations.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/realistic_body_sheet_test.dart --dart-define=OUT=/some/dir \
//     [--dart-define=SHEETS=views,close,sliders,refs,moves]
//     [--dart-define=REFS=/folder/of/style/references]
//     [--dart-define=MOVES=runningMan,cabbagePatch,walk]
import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:character_creator/src/realistic_moves.dart';
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixel_kit/pixel_kit.dart' as px;

const _out = String.fromEnvironment('OUT', defaultValue: 'build/realistic');
const _refs = String.fromEnvironment('REFS');
const _only = String.fromEnvironment(
  'SHEETS',
  defaultValue: 'first,views,close,sliders,refs,moves',
);
const _moves = String.fromEnvironment(
  'MOVES',
  defaultValue: 'runningMan,cabbagePatch,walk',
);
const _who = String.fromEnvironment('WHO', defaultValue: 'male,female');
// (For the moves sheet: what the body wears, 'top=r_tee_white,bottom=...'.)
const _wear = String.fromEnvironment('WEAR');
const _fine = int.fromEnvironment('FINE', defaultValue: 2);
const _hang = int.fromEnvironment('HANG', defaultValue: 9);
const _gifs = bool.fromEnvironment('GIFS', defaultValue: true);
const _size = int.fromEnvironment('SIZE', defaultValue: 1024);
const _bg = 0xFF2F3A3C;

void _text(ui.Canvas c, String t, double x, double y, double w, double size) {
  final tp = TextPainter(
    text: TextSpan(
      text: t,
      style: TextStyle(
        fontFamily: 'Inter',
        fontSize: size,
        fontWeight: FontWeight.bold,
        color: const Color(0xFFFFFFFF),
      ),
    ),
    textDirection: TextDirection.ltr,
    maxLines: 1,
  )..layout(maxWidth: w);
  tp.paint(c, ui.Offset(x + (w - tp.width) / 2, y));
}

Node? _find(Node n, String name) {
  if (n.name == name) return n;
  for (final c in n.children) {
    final f = _find(c, name);
    if (f != null) return f;
  }
  return null;
}

/// A picture of [node]: the camera looks at [target] from [yaw] round,
/// [span] metres of the scene up the picture.
const _below = 0.8;

Future<ui.Image> _shot(
  GpuRenderer r,
  Node node,
  FacetLook look,
  Vector3 target,
  double span,
  double yaw,
  int w,
  int h, {
  double pitch = -0.03,
  bool floor = false,
}) async {
  const fov = 22.0;
  final cam = Camera(yaw: yaw, pitch: pitch, fov: fov, near: 0.02);
  cam.position =
      target - cam.forward * (span / 2 / math.tan(fov / 2 * math.pi / 180));
  final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90)..root.add(node);
  Node? ground;
  if (floor) {
    ground = Node(
      name: 'floor',
      layer: -1,
      mesh: Mesh(
        positions: Float32List.fromList([
          -3, 0, -3, 3, 0, -3, 3, 0, 3, -3, 0, 3, //
        ]),
        normals: Float32List.fromList([0, 1, 0, 0, 1, 0, 0, 1, 0, 0, 1, 0]),
        uvs: Float32List(8),
        indices: Uint32List.fromList([0, 2, 1, 0, 3, 2]),
      ),
      material: Surface(color: 0xFF3B4648, lit: false),
    );
    scene.root.add(ground);
  }
  final img = await r.renderImage(
    scene,
    cam,
    look.render.copyWith(fog: false),
    width: w,
    height: h,
  );
  scene.root.children.remove(node);
  if (ground != null) scene.root.children.remove(ground);
  r.clearCache();
  return img;
}

class _Sheet {
  _Sheet(this.width, this.height, String title) {
    canvas = ui.Canvas(rec)
      ..drawRect(
        ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
        ui.Paint()..color = const ui.Color(0xFF1C1F24),
      );
    _text(canvas, title, 0, 12, width.toDouble(), 22);
  }
  final int width, height;
  final rec = ui.PictureRecorder();
  late final ui.Canvas canvas;

  void put(
    ui.Image img,
    double x,
    double y,
    String label, {
    double? w,
    double? h,
  }) {
    var dw = w ?? img.width.toDouble();
    var dh = dw * img.height / img.width;
    if (h != null && dh > h) {
      dh = h;
      dw = dh * img.width / img.height;
    }
    canvas.drawImageRect(
      img,
      ui.Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
      ui.Rect.fromLTWH(x + ((w ?? dw) - dw) / 2, y, dw, dh),
      ui.Paint()..filterQuality = ui.FilterQuality.medium,
    );
    _text(canvas, label, x, y + (h ?? dh) + 3, w ?? dw, 15);
  }

  Future<void> save(String name) async {
    final out = await rec.endRecording().toImage(width, height);
    final png = await out.toByteData(format: ui.ImageByteFormat.png);
    Directory(_out).createSync(recursive: true);
    File('$_out/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
    // ignore: avoid_print
    print('-> $_out/$name.png');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('realistic body sheets', () async {
    final l = FontLoader('Inter');
    final f = File('/usr/share/fonts/opentype/inter/Inter-Bold.otf');
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
    await l.load();
    expect(await GpuRenderer.prepare(), isTrue);
    final r = GpuRenderer();
    final which = _only.split(',').toSet();
    const clean = FacetLook.clean, ps1 = FacetLook.ps1;
    Directory(_out).createSync(recursive: true);

    final sexes = [
      for (final s in RealisticSex.values)
        if (_who.split(',').contains(s.name)) s,
    ];
    // Each body's pictures, painted once (they do not change with the
    // sliders).
    final pictures = <RealisticSex, RealisticPictures>{};
    for (final s in sexes) {
      final t = Stopwatch()..start();
      pictures[s] = RealisticPictures.paint(s, size: _size, fine: _fine);
      // ignore: avoid_print
      print('${s.name}: pictures painted in ${t.elapsedMilliseconds} ms');
      File('$_out/realistic_${s.name}_skin.png')
          .writeAsBytesSync(rPng(pictures[s]!.skin, _size, _size));
      File('$_out/realistic_${s.name}_under.png')
          .writeAsBytesSync(rPng(pictures[s]!.under, _size, _size));
    }

    /// A body exported to a file and read back.
    Future<(Node, Map<String, AnimationClip>, RealisticBodyExport)> body(
      RealisticDesign d, {
      String? file,
      List<FacetClip> clips = const [],
      bool hang = true,
    }) async {
      final e = exportRealisticBody(d, pictures: pictures[d.sex], clips: clips);
      final path = '$_out/${file ?? 'realistic_${d.sex.name}'}.glb';
      File(path).writeAsBytesSync(e.glb);
      final model = await loadGltfModel(
        File(path).readAsBytesSync(),
        name: d.name,
      );
      for (final j in facetJoints) {
        expect(_find(model.node, j), isNotNull, reason: j);
      }
      // (The file's own rest has the arms out in an A, as the skin is
      // bound; for the still pictures they hang.)
      for (final (j, side) in const [('upperArmL', 1.0), ('upperArmR', -1.0)]) {
        if (!hang) {
          // (Up out of the way.)
          _find(model.node, j)!.rotation = Quaternion.axisAngle(
            Vector3(0, 0, 1),
            side * -95 * math.pi / 180,
          );
          continue;
        }
        _find(model.node, j)!.rotation = Quaternion.axisAngle(
          Vector3(0, 0, 1),
          side * _hang * math.pi / 180,
        );
      }
      return (model.node, model.animations, e);
    }

    RealisticDesign of(RealisticSex s) =>
        RealisticDesign(name: s.label, sex: s);

    // First: each body's outline beside the straight-on drawing it was
    // measured from, at the same height.
    if (which.contains('first') && _refs.isNotEmpty) {
      const w = 400, h = 860, span = 1.95;
      final codec = await ui.instantiateImageCodec(
        File('$_refs/1_anatomy_sketch.jpg').readAsBytesSync(),
      );
      final sketch = (await codec.getNextFrame()).image;
      final sheet = _Sheet(
        12 + 8 * (w + 12),
        50 + h + 34,
        'The realistic bodies beside the drawing they were measured from, '
        'at the same height (ours from the exported .glb files)',
      );
      // (In the drawing: each figure's crown, soles, left and right.)
      const where = {
        RealisticSex.female: (70.0, 403.0, 55.0, 226.0),
        RealisticSex.male: (41.0, 405.0, 216.0, 392.0),
      };
      var x = 12.0;
      for (final s in [RealisticSex.female, RealisticSex.male]) {
        if (!sexes.contains(s)) continue;
        final (_, _, e) = await body(of(s));
        final tall = e.body.spec.height;
        final mid = Vector3(0, tall / 2 + 0.01, 0);
        final (crown, sole, left, right) = where[s]!;
        // The drawing, its figure as tall on the sheet as ours.
        final k = tall / span * h / (sole - crown);
        final top = 50 + h / 2 - (tall / 2 - 0.01) / span * h;
        final cx = x + w / 2;
        sheet.canvas.save();
        sheet.canvas.clipRect(
          ui.Rect.fromLTWH(x, 50, w.toDouble(), h.toDouble()),
        );
        sheet.canvas.drawRect(
          ui.Rect.fromLTWH(x, 50, w.toDouble(), h.toDouble()),
          ui.Paint()..color = const ui.Color(0xFFFFFFFF),
        );
        sheet.canvas.drawImageRect(
          sketch,
          ui.Rect.fromLTRB(left, crown - 40, right, sole + 30),
          ui.Rect.fromLTRB(
            cx - (right - left) / 2 * k,
            top - 40 * k,
            cx + (right - left) / 2 * k,
            top + (sole - crown + 30) * k,
          ),
          ui.Paint()..filterQuality = ui.FilterQuality.medium,
        );
        sheet.canvas.restore();
        _text(sheet.canvas, 'the drawing', x, 53.0 + h, w.toDouble(), 15);
        x += w + 12;
        for (final (label, yaw, shape) in const [
          ('ours: outline', 0.0, true),
          ('ours: front', 0.0, false),
          ('ours: side', 1.5708, false),
        ]) {
          final (node, _, _) = await body(of(s));
          var img = await _shot(r, node, clean, mid, span, yaw, w, h, pitch: 0);
          if (shape) {
            final px = (await img.toByteData())!.buffer.asUint8List();
            final b0 = px[0], b1 = px[1], b2 = px[2];
            for (var i = 0; i < px.length; i += 4) {
              final bg =
                  (px[i] - b0).abs() +
                      (px[i + 1] - b1).abs() +
                      (px[i + 2] - b2).abs() <
                  12;
              px[i] = px[i + 1] = px[i + 2] = bg ? 255 : 40;
              px[i + 3] = 255;
            }
            final done = Completer<ui.Image>();
            ui.decodeImageFromPixels(
              px,
              w,
              h,
              ui.PixelFormat.rgba8888,
              done.complete,
            );
            img = await done.future;
          }
          sheet.put(img, x, 50, '${s.label.toLowerCase()}, $label');
          x += w + 12;
        }
      }
      await sheet.save('body_0_outlines_beside_drawing');
    }

    const views = [
      ('front', 0.0),
      ('three-quarter', 0.62),
      ('side', 1.5708),
      ('back', 3.14159),
    ];

    // Front and side of both, and the places a body most easily goes
    // wrong, close.
    if (which.contains('check')) {
      const w = 300, h = 640;
      final sheet = _Sheet(
        12 + 13 * (w + 12),
        50 + sexes.length * (h + 34),
        'The realistic bodies: all round, and the face, the joints, the '
        'seat and the ankles close (from the exported .glb files)',
      );
      for (final (ri, s) in sexes.indexed) {
        final (_, _, e) = await body(of(s));
        final sp = e.body.spec;
        final mid = Vector3(0, sp.height / 2 + 0.01, 0);
        final shots = <(String, Vector3, double, double)>[
          ('front', mid, 1.95, 0.0),
          ('three-quarter', mid, 1.95, 0.62),
          ('side', mid, 1.95, 1.5708),
          ('back', mid, 1.95, 3.14159),
          ('face', Vector3(0, sp.chinY + 0.1, 0), 0.4, 0.0),
          ('face, side', Vector3(0, sp.chinY + 0.08, 0.01), 0.66, 1.5708),
          ('knees', Vector3(0, sp.kneeY, 0), 0.62, 0.5),
          (
            'elbow',
            Vector3(sp.shoulderX + 0.04, sp.shoulderY - sp.upperArm, 0),
            0.5,
            0.9,
          ),
          ('seat', Vector3(0, sp.hipsY - 0.08, 0), 0.62, 2.3),
          ('face, three-quarter', Vector3(0, sp.chinY + 0.1, 0), 0.4, 0.5),
          ('seat, side', Vector3(0, sp.hipsY - 0.08, 0), 0.62, 1.5708),
          ('ankles', Vector3(0, 0.1, 0.03), 0.36, 1.0),
          ('ankles, behind', Vector3(0, 0.1, 0), 0.36, 2.6),
        ];
        for (final (ci, (label, at, span, yaw)) in shots.indexed) {
          final (node, _, _) = await body(of(s));
          sheet.put(
            await _shot(r, node, clean, at, span, yaw, w, h, pitch: 0),
            12.0 + ci * (w + 12),
            50.0 + ri * (h + 34),
            '${s.label.toLowerCase()}: $label',
          );
        }
      }
      await sheet.save('body_0_check');
    }

    // The hips close: the waist down to the thighs' tops, all round and
    // from below, in the underwear and without (the arms left out in
    // the A the skin is bound in, so they hide nothing).
    if (which.contains('hips')) {
      const w = 400, h = 430;
      final sheet = _Sheet(
        12 + 6 * (w + 12),
        50 + sexes.length * 2 * (h + 34),
        'The realistic bodies: the waist, hips and crotch close, in the '
        'underwear and bare (from the exported .glb files)',
      );
      var ri = 0;
      for (final s in sexes) {
        for (final under in const [true, false]) {
          final d = of(s).copyWith(underwear: under);
          final (_, _, e) = await body(d, file: 'realistic_${s.name}_hips');
          final sp = e.body.spec;
          final at = Vector3(0, sp.legTopY - 0.03, 0);
          final shots = <(String, double, double)>[
            ('front', 0.0, 0.0),
            ('three-quarter', 0.62, 0.0),
            ('side', 1.5708, 0.0),
            ('back', 3.14159, 0.0),
            ('from below, front', 0.45, _below),
            ('from below, behind', 2.6, _below),
          ];
          for (final (ci, (label, yaw, pitch)) in shots.indexed) {
            final (node, _, _) = await body(
              d,
              file: 'realistic_${s.name}_hips',
              hang: false,
            );
            sheet.put(
              await _shot(r, node, clean, at, 0.6, yaw, w, h, pitch: pitch),
              12.0 + ci * (w + 12),
              50.0 + ri * (h + 34),
              '${s.label.toLowerCase()}${under ? '' : ', bare'}: $label',
            );
          }
          ri++;
        }
      }
      await sheet.save('body_7_hips');
    }

    if (which.contains('views')) {
      for (final s in sexes) {
        const w = 330, h = 720;
        final (_, _, e) = await body(of(s));
        final sheet = _Sheet(
          12 + 4 * (w + 12),
          50 + 2 * (h + 34),
          'Realistic ${s.label.toLowerCase()}: drawn from the exported '
          '.glb (${e.body.triangles} triangles, ${e.glb.length ~/ 1024} KB)',
        );
        // ignore: avoid_print
        print(
          '${s.name}: ${e.body.triangles} triangles ${e.json['extras'] is Map ? (e.json['extras']! as Map)['pieces'] : ''}',
        );
        final mid = Vector3(0, e.body.spec.height / 2 + 0.01, 0);
        for (final (ri, look) in [clean, ps1].indexed) {
          for (final (ci, (label, yaw)) in views.indexed) {
            final (node, _, _) = await body(of(s));
            final img = await _shot(r, node, look, mid, 1.95, yaw, w, h);
            sheet.put(
              img,
              12.0 + ci * (w + 12),
              50.0 + ri * (h + 34),
              '${look.label}: $label',
            );
          }
        }
        await sheet.save('body_${s.name}_1_views');
      }
    }

    if (which.contains('close')) {
      for (final s in sexes) {
        const w = 400, h = 400;
        final sp = of(s).spec;
        final sheet = _Sheet(
          12 + 4 * (w + 12),
          50 + 3 * (h + 34),
          'Realistic ${s.label.toLowerCase()}, close up (from the exported '
          '.glb)',
        );
        final at = facetBindJoints(sp);
        final hand = at['handL']! + Vector3(0, -sp.handLen / 2, 0);
        final foot = Vector3(0, 0.05, 0.07);
        final shots = <(String, Vector3, double, double, double)>[
          ('face', Vector3(0, sp.chinY + 0.105, 0), 0.34, 0.0, -0.03),
          (
            'face, three-quarter',
            Vector3(0, sp.chinY + 0.105, 0),
            0.34,
            0.6,
            -0.03,
          ),
          ('face, side', Vector3(0, sp.chinY + 0.105, 0), 0.34, 1.5708, -0.03),
          ('head and shoulders', Vector3(0, sp.chinY, 0), 0.62, -0.4, -0.03),
          (
            'chest and belly',
            Vector3(0, (sp.shoulderY + sp.hipsY) / 2, 0),
            0.72,
            0.25,
            -0.03,
          ),
          (
            'back',
            Vector3(0, (sp.shoulderY + sp.hipsY) / 2, 0),
            0.72,
            3.4,
            -0.03,
          ),
          ('left hand, back', hand, 0.3, 1.5708, -0.03),
          ('left hand, palm', hand, 0.3, -1.3, -0.03),
          ('left hand, from in front', hand, 0.3, 0.3, -0.03),
          ('knees', Vector3(0, sp.kneeY, 0), 0.5, 0.35, -0.03),
          ('feet, from in front', foot, 0.36, 0.5, -0.5),
          ('feet, from the side', foot, 0.36, 1.75, -0.12),
        ];
        for (final (i, (label, target, span, yaw, pitch)) in shots.indexed) {
          final (node, _, _) = await body(of(s));
          final img = await _shot(
            r,
            node,
            clean,
            target,
            span,
            yaw,
            w,
            h,
            pitch: pitch,
            floor: label.startsWith('feet'),
          );
          sheet.put(
            img,
            12.0 + (i % 4) * (w + 12),
            50.0 + (i ~/ 4) * (h + 34),
            label,
          );
        }
        await sheet.save('body_${s.name}_2_close');
      }
    }

    if (which.contains('sliders')) {
      for (final s in sexes) {
        const w = 230, h = 520;
        final cases = <(String, RealisticDesign)>[
          ('as measured', of(s)),
          (
            'short (height 0.85)',
            of(s).copyWith(proportions: const Proportions(height: 0.85)),
          ),
          (
            'tall (height 1.15)',
            of(s).copyWith(proportions: const Proportions(height: 1.15)),
          ),
          (
            'slim (build 0.85)',
            of(s).copyWith(proportions: const Proportions(build: 0.85)),
          ),
          (
            'heavy (build 1.15)',
            of(s).copyWith(proportions: const Proportions(build: 1.15)),
          ),
          (
            'long legs, small head',
            of(
              s,
            ).copyWith(proportions: const Proportions(legs: 1.15, head: 0.88)),
          ),
          (
            'short legs, big head',
            of(
              s,
            ).copyWith(proportions: const Proportions(legs: 0.85, head: 1.12)),
          ),
          (
            'wide shoulders',
            of(s).copyWith(proportions: const Proportions(shoulders: 1.15)),
          ),
          (
            'narrow shoulders',
            of(s).copyWith(proportions: const Proportions(shoulders: 0.85)),
          ),
          (
            'every part +1',
            of(s).copyWith(
              tweaks: BodyTweaks.fromJson({
                for (final id in BodyTweaks.ids) id: 1.0,
              }),
            ),
          ),
          (
            'every part -1',
            of(s).copyWith(
              tweaks: BodyTweaks.fromJson({
                for (final id in BodyTweaks.ids) id: -1.0,
              }),
            ),
          ),
          (
            'hips +1, torso width -1',
            of(s).copyWith(tweaks: const BodyTweaks(hips: 1, torsoWidth: -1)),
          ),
          (
            'torso width +1, arms +1',
            of(s).copyWith(
              tweaks: const BodyTweaks(
                torsoWidth: 1,
                armWidth: 1,
                neckWidth: 1,
              ),
            ),
          ),
          (
            'long torso, neck and arms',
            of(s).copyWith(
              tweaks: const BodyTweaks(
                torsoLength: 1,
                neckLength: 1,
                armLength: 1,
              ),
            ),
          ),
          (
            'big hands and feet',
            of(s).copyWith(tweaks: const BodyTweaks(hands: 1, feet: 1)),
          ),
          ('thick legs', of(s).copyWith(tweaks: const BodyTweaks(legWidth: 1))),
        ];
        final sheet = _Sheet(
          12 + 8 * (w + 12),
          50 + 2 * (h + 34),
          'Realistic ${s.label.toLowerCase()}: the body sliders (the same '
          'ones as every character\'s), each from its own exported .glb',
        );
        for (final (i, (label, d)) in cases.indexed) {
          final (node, _, _) = await body(d, file: 'slider_${s.name}_$i');
          File('$_out/slider_${s.name}_$i.glb').deleteSync();
          final img = await _shot(
            r,
            node,
            clean,
            Vector3(0, 1.02, 0),
            2.2,
            i.isEven ? 0.35 : -0.35,
            w,
            h,
          );
          sheet.put(
            img,
            12.0 + (i % 8) * (w + 12),
            50.0 + (i ~/ 8) * (h + 34),
            label,
          );
        }
        await sheet.save('body_${s.name}_3_sliders');
      }
    }

    if (which.contains('accessories')) {
      // The base set's accessories on the realistic heads and bodies:
      // each from its own exported .glb, from the front and turned.
      const sets = <(String, Map<String, String>)>[
        ('snapback (kept)', {'head': 'k_snapback_navy'}),
        ('bucket hat (kept)', {'head': 'k_bucket_khaki'}),
        ('fedora (kept)', {'head': 'k_fedora_brown'}),
        (
          'hoops, round glasses (kept)',
          {'ears': 'k_hoops', 'face': 'k_glasses_round'},
        ),
        ('knit beanie (new)', {'head': 'r_beanie_charcoal'}),
        ('rust beanie (new)', {'head': 'r_beanie_rust'}),
        ('black cap (new)', {'head': 'r_cap_black'}),
        ('olive cap (new)', {'head': 'r_cap_olive'}),
        ('sunglasses (new)', {'face': 'r_shades_black'}),
        ('diamond studs (new)', {'ears': 'r_studs_diamond'}),
        ('steel watch (new)', {'wrists': 'r_watch_steel'}),
        ('leather watch (new)', {'wrists': 'r_watch_leather'}),
        ('gold bracelet (new)', {'wrists': 'r_bracelet_gold'}),
        (
          'cap, shades, studs, chain',
          {
            'head': 'r_cap_black',
            'face': 'r_shades_black',
            'ears': 'r_studs_gold',
            'neck': 'r_chain_gold',
          },
        ),
      ];
      const w = 230, h = 260;
      for (final s in sexes) {
        final sheet = _Sheet(
          12 + sets.length * (w + 12),
          50 + 3 * (h + 34),
          'Realistic ${s.label.toLowerCase()}: accessories, each from its '
          'own exported .glb',
        );
        for (final (i, (label, acc)) in sets.indexed) {
          // (BUILD=big or slight: every part-by-part slider at that end.)
          const build = String.fromEnvironment('BUILD');
          final d = of(s).copyWith(
            accessories: acc,
            tweaks: build.isEmpty
                ? null
                : BodyTweaks.fromJson({
                    for (final id in BodyTweaks.ids)
                      if (id != 'neckLength') id: build == 'big' ? 1.0 : -1.0,
                  }),
          );
          final (node, _, _) = await body(d, file: 'acc_${s.name}_$i');
          File('$_out/acc_${s.name}_$i.glb').deleteSync();
          final top = d.spec.height;
          final wrist = acc.containsKey('wrists') && acc.length == 1;
          final man = s == RealisticSex.male;
          final at = wrist
              ? Vector3(
                  (man ? 0.27 : 0.23) *
                      (acc['wrists'] == 'r_bracelet_gold' ? -1 : 1),
                  man ? 0.926 : 0.88,
                  0,
                )
              : Vector3(0, top - 0.17, 0);
          for (final (k, yaw) in [0.0, 0.8, 1.5708].indexed) {
            sheet.put(
              await _shot(
                r,
                node,
                clean,
                at,
                wrist ? 0.34 : 0.62,
                wrist
                    ? yaw * (acc['wrists'] == 'r_bracelet_gold' ? -1 : 1)
                    : yaw,
                w,
                h,
              ),
              12.0 + i * (w + 12),
              50.0 + k * (h + 34),
              label,
            );
          }
        }
        await sheet.save(
          'body_${s.name}_5_accessories'
          '${const String.fromEnvironment('BUILD').isEmpty ? '' : '_${const String.fromEnvironment('BUILD')}'}',
        );
      }
    }

    if (which.contains('heads')) {
      // The head's size against the body: as it is, and smaller.
      const sizes = [1.0, 0.95, 0.91, 0.87];
      const w = 300, h = 620;
      for (final s in sexes) {
        final sheet = _Sheet(
          12 + sizes.length * (w + 12),
          50 + h + 34,
          'Realistic ${s.label.toLowerCase()}: the head as it is, and smaller',
        );
        for (final (i, size) in sizes.indexed) {
          final d = of(s).copyWith(proportions: Proportions(head: size));
          final (node, _, _) = await body(d, file: 'head_${s.name}_$i');
          File('$_out/head_${s.name}_$i.glb').deleteSync();
          sheet.put(
            await _shot(
              r,
              node,
              clean,
              Vector3(0, d.spec.height / 2, 0),
              d.spec.height * 1.08,
              0.25,
              w,
              h,
            ),
            12.0 + i * (w + 12),
            50,
            size == 1 ? 'as it is now' : 'head ${(size * 100).round()}%',
          );
        }
        await sheet.save('body_${s.name}_7_head_size');
      }
    }

    if (which.contains('clothes')) {
      // The realistic style's clothes, each outfit from its own
      // exported .glb.
      const outfits = <(String, Map<String, String>)>[
        ('blue jeans alone', {'bottom': 'r_jeans_blue'}),
        (
          'white T-shirt, blue jeans',
          {'top': 'r_tee_white', 'bottom': 'r_jeans_blue'},
        ),
        (
          'black T-shirt, black jeans, sneakers',
          {
            'top': 'r_tee_black',
            'bottom': 'r_jeans_black',
            'shoes': 'r_sneaker_white',
          },
        ),
        (
          'white T-shirt, jeans, boots, cap, chain',
          {
            'top': 'r_tee_white',
            'bottom': 'r_jeans_blue',
            'shoes': 'r_boot_tan',
            'head': 'r_cap_black',
            'neck': 'r_chain_gold',
          },
        ),
      ];
      const w = 300, h = 600;
      for (final s in sexes) {
        final sheet = _Sheet(
          12 + outfits.length * 4 * (w + 12),
          50 + h + 34,
          'Realistic ${s.label.toLowerCase()}: clothes, each outfit from its '
          'own exported .glb',
        );
        for (final (i, (label, worn)) in outfits.indexed) {
          final d = of(s).copyWith(accessories: worn);
          final (node, _, _) = await body(d, file: 'outfit_${s.name}_$i');
          File('$_out/outfit_${s.name}_$i.glb').deleteSync();
          for (final (k, yaw) in const [0.3, 1.5708, 3.4].indexed) {
            sheet.put(
              await _shot(
                r,
                node,
                clean,
                Vector3(0, d.spec.height / 2, 0),
                d.spec.height * 1.08,
                yaw,
                w,
                h,
              ),
              12.0 + (i * 4 + k) * (w + 12),
              50,
              label,
            );
          }
          // (The waist close: where the shirt's hem meets the jeans.)
          sheet.put(
            await _shot(
              r,
              node,
              clean,
              Vector3(0, d.spec.hipsY - 0.06, 0),
              0.62,
              i.isEven ? 3.6 : 0.5,
              w,
              h,
            ),
            12.0 + (i * 4 + 3) * (w + 12),
            50,
            'waist, close',
          );
        }
        await sheet.save('body_${s.name}_8_clothes');
      }
    }

    if (which.contains('hair')) {
      // Every haircut of the realistic style, each from its own
      // exported .glb: front, side, back, and the last under a cap.
      const w = 220, h = 250;
      for (final s in sexes) {
        final all = [
          for (final a in RAccessory.all)
            if (a.slot == 'hair') a,
        ];
        final sheet = _Sheet(
          12 + all.length * (w + 8),
          50 + 4 * (h + 30),
          'Realistic ${s.label.toLowerCase()}: every haircut, each from its '
          'own exported .glb (last row: under a cap)',
        );
        for (final (i, a) in all.indexed) {
          for (final capped in const [false, true]) {
            final d = of(s).copyWith(
              accessories: {
                'hair': a.id,
                'top': 'r_tee_black',
                if (capped) 'head': 'r_cap_olive',
              },
            );
            final (node, _, _) = await body(d, file: 'hair_${s.name}_$i');
            File('$_out/hair_${s.name}_$i.glb').deleteSync();
            final at = Vector3(0, d.spec.height - 0.17, 0);
            for (final (k, yaw)
                in (capped ? const [0.5] : const [0.25, 1.5708, 3.3]).indexed) {
              sheet.put(
                await _shot(r, node, clean, at, 0.66, yaw, w, h),
                12.0 + i * (w + 8),
                50.0 + (capped ? 3 : k) * (h + 30),
                a.label,
              );
            }
          }
        }
        await sheet.save('body_${s.name}_11_hair');
      }
    }

    if (which.contains('wardrobe')) {
      // Every top and every bottom of the realistic style, each from
      // its own exported .glb: front and back.
      const w = 230, h = 460;
      for (final s in sexes) {
        final all = [
          for (final a in RAccessory.all)
            if (a.slot == 'top' || a.slot == 'bottom') a,
        ];
        final sheet = _Sheet(
          12 + all.length * (w + 8),
          50 + 2 * (h + 30),
          'Realistic ${s.label.toLowerCase()}: every top and bottom, each '
          'from its own exported .glb',
        );
        for (final (i, a) in all.indexed) {
          final d = of(s).copyWith(
            accessories: {
              'top': a.slot == 'top' ? a.id : 'r_tee_white',
              'bottom': a.slot == 'bottom' ? a.id : 'r_jeans_blue',
              'shoes': 'r_sneaker_white',
            },
          );
          final (node, _, _) = await body(d, file: 'wardrobe_${s.name}_$i');
          File('$_out/wardrobe_${s.name}_$i.glb').deleteSync();
          for (final (k, yaw) in const [0.35, 3.5].indexed) {
            sheet.put(
              await _shot(
                r,
                node,
                clean,
                Vector3(0, d.spec.height / 2, 0),
                d.spec.height * 1.08,
                yaw,
                w,
                h,
              ),
              12.0 + i * (w + 8),
              50.0 + k * (h + 30),
              a.label,
            );
          }
        }
        await sheet.save('body_${s.name}_10_wardrobe');
      }
    }

    if (which.contains('shoes')) {
      // The realistic style's shoes, each from its own exported .glb.
      const w = 250, h = 250;
      final ids = [
        for (final a in RAccessory.all)
          if (a.slot == 'shoes') a,
      ];
      for (final s in sexes) {
        final sheet = _Sheet(
          12 + ids.length * (w + 12),
          50 + 4 * (h + 34),
          'Realistic ${s.label.toLowerCase()}: shoes, each from its own '
          'exported .glb',
        );
        for (final (i, a) in ids.indexed) {
          final d = of(s).copyWith(accessories: {'shoes': a.id});
          final (node, _, _) = await body(d, file: 'shoe_${s.name}_$i');
          File('$_out/shoe_${s.name}_$i.glb').deleteSync();
          for (final (k, (yaw, pitch, span)) in const [
            (0.5, -0.25, 0.5),
            (1.5708, -0.05, 0.5),
            (3.6, -0.3, 0.5),
            (0.4, -0.12, 2.0),
          ].indexed) {
            sheet.put(
              await _shot(
                r,
                node,
                clean,
                Vector3(0, span > 1 ? d.spec.height / 2 : 0.09, 0.03),
                span,
                yaw,
                w,
                h,
                pitch: pitch,
              ),
              12.0 + i * (w + 12),
              50.0 + k * (h + 34),
              a.label,
            );
          }
        }
        await sheet.save('body_${s.name}_6_shoes');
      }
    }

    if (which.contains('build')) {
      // The bust, the belly and the muscle: each at -1 and +1 beside the
      // body as measured, from the front of the side and from the side.
      for (final s in sexes) {
        const w = 230, h = 520;
        final cases = <(String, BodyTweaks)>[
          ('as measured', const BodyTweaks()),
          ('bust -1', const BodyTweaks(bust: -1)),
          ('bust +1', const BodyTweaks(bust: 1)),
          ('belly -1', const BodyTweaks(belly: -1)),
          ('belly +1', const BodyTweaks(belly: 1)),
          ('muscle -1', const BodyTweaks(muscle: -1)),
          ('muscle +1', const BodyTweaks(muscle: 1)),
          ('all three +1', const BodyTweaks(bust: 1, belly: 1, muscle: 1)),
        ];
        final sheet = _Sheet(
          12 + cases.length * (w + 12),
          50 + 2 * (h + 34),
          'Realistic ${s.label.toLowerCase()}: bust, belly and muscle '
          'sliders, each from its own exported .glb',
        );
        for (final (i, (label, t)) in cases.indexed) {
          final (node, _, _) = await body(
            of(s).copyWith(tweaks: t),
            file: 'build_${s.name}_$i',
          );
          File('$_out/build_${s.name}_$i.glb').deleteSync();
          for (final (k, yaw) in [0.45, 1.5708].indexed) {
            sheet.put(
              await _shot(r, node, clean, Vector3(0, 1.02, 0), 2.2, yaw, w, h),
              12.0 + i * (w + 12),
              50.0 + k * (h + 34),
              label,
            );
          }
        }
        await sheet.save('body_${s.name}_4_build');
      }
    }

    Future<ui.Image?> ref(String name) async {
      final file = File('$_refs/$name');
      if (_refs.isEmpty || !file.existsSync()) return null;
      final codec = await ui.instantiateImageCodec(file.readAsBytesSync());
      return (await codec.getNextFrame()).image;
    }

    if (which.contains('refs') && sexes.length == 2) {
      const w = 360, h = 760;
      final sheet = _Sheet(
        12 + 5 * (w + 12),
        50 + h + 34,
        'The realistic bodies beside the style aimed at (ours from the '
        'exported .glb files; the references for comparison only)',
      );
      final (man, _, _) = await body(of(RealisticSex.male));
      final (woman, _, _) = await body(of(RealisticSex.female));
      final a = await ref('2_ps2_male_body.jpg');
      final b = await ref('6_woman_trackpants.jpg');
      final c = await ref('4_girl_croptop.jpg');
      sheet.put(
        await _shot(r, man, clean, Vector3(0, 0.9, 0), 1.95, 0.4, w, h),
        12,
        50,
        'ours: the man',
      );
      if (a != null) {
        sheet.put(
          a,
          24.0 + w,
          50,
          'reference',
          w: w.toDouble(),
          h: h.toDouble(),
        );
      }
      sheet.put(
        await _shot(r, woman, clean, Vector3(0, 0.84, 0), 1.95, -0.4, w, h),
        36.0 + 2 * w,
        50,
        'ours: the woman',
      );
      if (b != null) {
        sheet.put(
          b,
          48.0 + 3 * w,
          50,
          'reference',
          w: w.toDouble(),
          h: h.toDouble(),
        );
      }
      if (c != null) {
        sheet.put(
          c,
          60.0 + 4 * w,
          50,
          'reference',
          w: w.toDouble(),
          h: h.toDouble(),
        );
      }
      await sheet.save('body_4_beside_refs');
    }

    if (which.contains('pair') && sexes.length == 2) {
      // The woman beside the man, view by view, over the references for
      // her shape.
      const w = 226, h = 520, rh = 400.0;
      final sheet = _Sheet(
        12 + 8 * (w + 8),
        50 + h + 34 + (_refs.isEmpty ? 0 : rh.toInt() + 34),
        'The woman beside the man (both from their exported .glb files), '
        'over the references for her shape',
      );
      for (final (vi, (label, yaw)) in views.indexed) {
        for (final (si, s) in [
          RealisticSex.female,
          RealisticSex.male,
        ].indexed) {
          final (node, _, _) = await body(of(s));
          final img = await _shot(
            r,
            node,
            clean,
            Vector3(0, 0.9, 0),
            1.95,
            yaw,
            w,
            h,
          );
          sheet.put(
            img,
            12.0 + (vi * 2 + si) * (w + 8),
            50,
            '${s.label.toLowerCase()}: $label',
          );
        }
      }
      var x = 12.0;
      for (final name in const [
        '1_anatomy_sketch.jpg',
        'female/f13.jpg',
        'female/f6.jpg',
        'female/f7.jpg',
        'female/f12.jpg',
        'female/f9.jpg',
        'female/f3.jpg',
      ]) {
        final img = await ref(name);
        if (img == null) continue;
        final dw = rh * img.width / img.height;
        if (x + dw > sheet.width) break;
        sheet.put(img, x, 50.0 + h + 34, 'reference', w: dw, h: rh);
        x += dw + 8;
      }
      await sheet.save('body_6_woman_beside_man');
    }

    if (which.contains('moves')) {
      for (final s in sexes) {
        final d = _wear.isEmpty
            ? of(s)
            : of(s).copyWith(
                accessories: {
                  for (final w in _wear.split(','))
                    w.split('=').first: w.split('=').last,
                },
              );
        final rig = realisticRig(RealisticBody.build(d));
        final ids = _moves.split(',');
        final clips = [for (final id in ids) bakeRealisticClip(id, rig)];
        final (node, anims, e) = await body(
          d,
          file: 'realistic_${s.name}_moves',
          clips: clips,
        );
        // ignore: avoid_print
        print(
          '${s.name}: ${anims.keys.toList()} in ${e.glb.length ~/ 1024} KB',
        );
        // Stills of each move, to look at closely.
        {
          const w = 250, h = 400, n = 7;
          final sheet = _Sheet(
            12 + n * (w + 8),
            50 + ids.length * (h + 30),
            'Realistic ${s.label.toLowerCase()}: the moves, played from the '
            'exported .glb\'s own animations',
          );
          for (final (mi, id) in ids.indexed) {
            final clip = anims[id]!;
            for (var k = 0; k < n; k++) {
              clip.apply(k * clip.duration / n);
              final img = await _shot(
                r,
                node,
                clean,
                Vector3(0, d.spec.height / 2, 0),
                2.3,
                k.isEven ? 0.45 : -2.5,
                w,
                h,
                pitch: -0.08,
                floor: true,
              );
              sheet.put(
                img,
                12.0 + k * (w + 8),
                50.0 + mi * (h + 30),
                '$id ${(k * clip.duration / n).toStringAsFixed(2)} s',
              );
            }
          }
          await sheet.save(
            _wear.isEmpty
                ? 'body_${s.name}_5_moves'
                : 'body_${s.name}_9_clothes_moves',
          );
        }
        if (_wear.isNotEmpty) continue;
        if (!_gifs) continue;
        for (final id in ids) {
          final clip = anims[id]!;
          const w = 300, h = 420, fps = 15;
          final sprite = px.Sprite.blank(2 * w, h);
          sprite.frames.clear();
          final frames = (clip.duration * fps).round().clamp(8, 90);
          for (var k = 0; k < frames; k++) {
            clip.apply(k * clip.duration / frames);
            final rec = ui.PictureRecorder();
            final c = ui.Canvas(rec);
            for (final (vi, yaw) in const [0.35, 2.3].indexed) {
              final img = await _shot(
                r,
                node,
                clean,
                Vector3(0, d.spec.height / 2, 0),
                2.5,
                yaw,
                w,
                h,
                pitch: -0.08,
                floor: true,
              );
              c.drawImage(img, ui.Offset(vi * w + 0.0, 0), ui.Paint());
              img.dispose();
            }
            _text(
              c,
              '${s.label}: $id (from the .glb\'s own animation)',
              0,
              h - 22.0,
              2.0 * w,
              14,
            );
            final out = await rec.endRecording().toImage(2 * w, h);
            final bytes = (await out.toByteData())!.buffer.asUint8List();
            final cel = Uint32List(2 * w * h);
            for (var i = 0; i < cel.length; i++) {
              cel[i] = px.argb(
                255,
                bytes[i * 4] & 0xF8,
                bytes[i * 4 + 1] & 0xF8,
                bytes[i * 4 + 2] & 0xF8,
              );
            }
            final pal = px.medianCut(cel, 255);
            final near = <int, int>{};
            for (var i = 0; i < cel.length; i++) {
              cel[i] = near.putIfAbsent(cel[i], () {
                var best = pal.first, bd = 1 << 62;
                for (final p in pal) {
                  final dd = px.colorDistance(cel[i], p);
                  if (dd < bd) {
                    bd = dd;
                    best = p;
                  }
                }
                return best | 0xFF000000;
              });
            }
            sprite.frames.add(px.Frame([cel], durationMs: 1000 ~/ fps));
          }
          File('$_out/move_${s.name}_$id.gif')
              .writeAsBytesSync(px.spriteToGif(sprite));
          // ignore: avoid_print
          print('-> $_out/move_${s.name}_$id.gif');
        }
      }
    }
  }, timeout: const Timeout(Duration(minutes: 40)));
}
