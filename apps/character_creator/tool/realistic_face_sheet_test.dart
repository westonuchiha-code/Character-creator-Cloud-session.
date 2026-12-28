// Review sheets of the realistic faces (master list 10n), drawn from
// the exported .glb files read back, on the graphics card: the heads
// front, three-quarter, side and back beside the owner's target; faces
// mixed from the parts; every expression; the speech mouths.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/realistic_face_sheet_test.dart --dart-define=OUT=/some/dir \
//     [--dart-define=SHEETS=views,mix,expressions,visemes,moods]
//     [--dart-define=REFS=/folder/of/the/face/sheets]
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _out = String.fromEnvironment('OUT', defaultValue: 'build/realistic');
const _refs = String.fromEnvironment('REFS');
const _only = String.fromEnvironment(
  'SHEETS',
  defaultValue: 'views,mix,expressions,visemes,moods',
);
const _size = int.fromEnvironment('SIZE', defaultValue: 1024);
const _fine = int.fromEnvironment('FINE', defaultValue: 1);
const _bg = 0xFF2F3A3C;

/// GEARHEADS=23,31,4: more heads for the 'gear' sheet.
const _gearHeadsText = String.fromEnvironment('GEARHEADS');
final _gearHeads = [
  for (final t in _gearHeadsText.split(','))
    if (int.tryParse(t) != null) int.parse(t),
];

Map<String, Object?> _json(Uint8List glb) {
  final len = ByteData.sublistView(glb).getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(glb.sublist(20, 20 + len)))
      as Map<String, Object?>;
}

Uint8List _image(Map<String, Object?> json, Uint8List glb, int i) {
  final len = ByteData.sublistView(glb).getUint32(12, Endian.little);
  final bin = 20 + len + 8;
  final im = (json['images'] as List)[i] as Map;
  final v = (json['bufferViews'] as List)[im['bufferView'] as int] as Map;
  final off = bin + ((v['byteOffset'] as int?) ?? 0);
  return glb.sublist(off, off + (v['byteLength'] as int));
}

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

  void put(ui.Image img, double x, double y, String label, double w) {
    final h = w * img.height / img.width;
    canvas.drawImageRect(
      img,
      ui.Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
      ui.Rect.fromLTWH(x, y, w, h),
      ui.Paint()..filterQuality = ui.FilterQuality.medium,
    );
    _text(canvas, label, x, y + h + 2, w, 13);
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

/// A character's file, read back: its head to look at, and its faces.
class _Read {
  _Read(this.glb, this.json, this.node, this.spec);
  final Uint8List glb;
  final Map<String, Object?> json;
  final Node node;
  final FacetSpec spec;

  Map get faces => (json['extras'] as Map)['faces'] as Map;
  Map<String, int> get textures => (faces['textures'] as Map).cast();

  final _shown = <ui.Image>{};

  Surface get face {
    Surface? under(Node n) {
      if (n.material != null) return n.material;
      for (final c in n.children) {
        final m = under(c);
        if (m != null) return m;
      }
      return null;
    }

    return under(_find(node, 'body_face')!)!;
  }

  /// Puts the face picture called [name] on the face.
  Future<void> show(String name) async {
    final source =
        ((json['textures'] as List)[textures[name]!] as Map)['source'] as int;
    final was = face.texture;
    face.texture = await imageFromBytes(_image(json, glb, source));
    if (was != null && _shown.remove(was)) releaseImage(was);
    _shown.add(face.texture!);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('realistic face sheets', timeout: const Timeout(Duration(minutes: 30)), () async {
    final l = FontLoader('Inter');
    final f = File('/usr/share/fonts/opentype/inter/Inter-Bold.otf');
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
    await l.load();
    expect(await GpuRenderer.prepare(), isTrue);
    final r = GpuRenderer();
    final which = _only.split(',').toSet();
    const look = FacetLook.clean;
    Directory(_out).createSync(recursive: true);

    Future<_Read> read(
      RealisticDesign d, {
      String? file,
      bool faces = true,
    }) async {
      final t = Stopwatch()..start();
      final e = exportRealisticBody(
        d,
        picture: _size,
        fine: _fine,
        faces: faces,
        faceSets: FaceSets.small,
      );
      if (file != null) {
        File('$_out/$file.glb').writeAsBytesSync(e.glb);
        // ignore: avoid_print
        print(
          '$file.glb: ${e.glb.length ~/ 1024} KB, '
          '${(e.json['images'] as List).length} pictures, '
          '${t.elapsedMilliseconds} ms',
        );
      }
      final model = await loadGltfModel(e.glb, name: d.name);
      // (The file's rest has the arms out in an A; here they hang.)
      for (final (j, side) in const [('upperArmL', 1.0), ('upperArmR', -1.0)]) {
        _find(model.node, j)!.rotation = Quaternion.axisAngle(
          Vector3(0, 0, 1),
          side * 9 * math.pi / 180,
        );
      }
      return _Read(e.glb, _json(e.glb), model.node, e.body.spec);
    }

    Future<ui.Image> shot(
      _Read c,
      double yaw,
      int w, {
      double zoom = 1,
      double drop = 0.52,
      bool whole = false,
    }) async {
      // (A close-up is taken from a little way off, as a portrait is.)
      final fov = whole ? 20.0 : 12.0;
      final s = c.spec;
      final cam = Camera(yaw: yaw, pitch: -0.02, fov: fov, near: 0.02);
      final span = whole ? s.height * 1.06 : s.head.height * 1.42 / zoom;
      cam.position =
          Vector3(
            0,
            whole ? s.height * 0.5 : s.height - s.head.height * drop,
            0,
          ) -
          cam.forward * (span / 2 / math.tan(fov / 2 * math.pi / 180));
      final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90)..root.add(c.node);
      final img = await r.renderImage(
        scene,
        cam,
        look.render.copyWith(fog: false),
        width: w,
        height: w,
      );
      scene.root.children.remove(c.node);
      r.clearCache();
      return img;
    }

    RealisticDesign man([RFaceLook? face]) =>
        RealisticDesign(name: 'Man', sex: RealisticSex.male, face: face);
    RealisticDesign woman([RFaceLook? face]) =>
        RealisticDesign(name: 'Woman', sex: RealisticSex.female, face: face);
    const views = [
      ('front', 0.0),
      ('three-quarter', 0.7),
      ('side', 1.5708),
      ('back', 3.14159),
    ];

    if (which.contains('ps2')) {
      // The low-poly figures' faces, swapped on the exported file as a
      // game does: the same pictures' names as every character's.
      const w = 220.0, across = 7;
      for (final sex in RealisticSex.values) {
        final c = await read(
          RealisticDesign.dressed(sex: sex),
          file: 'nonanime_ps2_faces_${sex.name}',
        );
        final names = [
          for (final n in c.textures.keys)
            if (!n.startsWith('en_') && !n.startsWith('ja_')) n,
        ];
        final show = <String>[
          'face_neutral',
          'face_blink',
          for (final n in names)
            if (n.startsWith('face_') &&
                n != 'face_neutral' &&
                n != 'face_blink')
              n,
        ].take(16).toList();
        for (final p in const ['eyes_', 'mouth_', 'en_']) {
          show.addAll(
            c.textures.keys
                .where((n) => n.startsWith(p))
                .take(p == 'en_' ? 5 : 7),
          );
        }
        final rows = (show.length / across).ceil();
        final sheet = _Sheet(
          (12 + across * (w + 8)).round(),
          (50 + rows * (w + 26)).round(),
          '${sex.label}: the PS2-look face, swapped in the exported file',
        );
        for (final (i, n) in show.indexed) {
          await c.show(n);
          sheet.put(
            await shot(c, i.isEven ? 0 : 0.45, 440, zoom: 1.15),
            12 + (i % across) * (w + 8),
            50 + (i ~/ across) * (w + 26),
            n,
            w,
          );
        }
        await sheet.save('ps2_faces_${sex.name}');
      }
    }

    if (which.contains('heads')) {
      // Ours beside the owner's heads: each head's own three pictures,
      // then the same head read back from its exported file.
      const w = 204.0;
      const heads = [20, 23, 27, 31, 0, 4, 10, 13];
      final refs = <ui.Image>[];
      for (final n in const ['f_heads', 'm_heads']) {
        // (The owner's sheets are not in git: without them the sheet
        // is made without that column.)
        if (_refs.isEmpty || !File('$_refs/$n.png').existsSync()) break;
        final codec = await ui.instantiateImageCodec(
          File('$_refs/$n.png').readAsBytesSync(),
        );
        refs.add((await codec.getNextFrame()).image);
      }
      final sheet = _Sheet(
        (12 + 6 * (w + 8)).round(),
        (50 + heads.length * (w + 26)).round(),
        "The owner's heads (left three) and ours, from the exported .glb "
        'files (right three)',
      );
      var y = 50.0;
      for (final h in heads) {
        final ref = refs[h ~/ 20];
        final k = h % 20;
        final cw = ref.width / 6, ch = ref.height / 10;
        for (var v = 0; v < 3; v++) {
          final dst = ui.Rect.fromLTWH(12 + v * (w + 8), y, w, w);
          sheet.canvas.drawRect(dst, ui.Paint()..color = const ui.Color(_bg));
          sheet.canvas.drawImageRect(
            ref,
            ui.Rect.fromLTWH((k % 2 * 3 + v) * cw, (k ~/ 2) * ch, cw, ch),
            ui.Rect.fromLTWH(
              dst.left + (w - w * cw / ch * 0.9) / 2,
              y + w * 0.05,
              w * cw / ch * 0.9,
              w * 0.9,
            ),
            ui.Paint()..filterQuality = ui.FilterQuality.medium,
          );
        }
        final look = RFaceLook(head: h);
        final c = await read(
          h < 20 ? woman(look) : man(look),
          file: h % 20 == 0 ? 'realistic_face_head_$h' : null,
        );
        for (final (v, yaw) in const [0.0, -1.5708 + 0.38, 3.14159].indexed) {
          sheet.put(
            await shot(c, yaw, 408, zoom: 1.12),
            12 + (3 + v) * (w + 8),
            y,
            v == 1 ? 'head $h, from the exported file' : '',
            w,
          );
        }
        y += w + 26;
      }
      await sheet.save('face_0_heads');
    }

    if (which.contains('bodies')) {
      // The realistic heads on their bodies: the whole character, then
      // head and shoulders from four sides, each read back from its
      // exported file.
      const w = 280.0;
      const heads = [20, 23, 27, 31, 0, 4, 10, 13];
      final sheet = _Sheet(
        (12 + w * 0.5 + 8 + 4 * (w + 8)).round(),
        (50 + heads.length * (w + 26)).round(),
        'The realistic heads on the realistic bodies, from the exported '
        '.glb files',
      );
      var y = 50.0;
      for (final h in heads) {
        final look = RFaceLook(head: h);
        final c = await read(
          h < 20 ? woman(look) : man(look),
          file: h % 20 == 0 ? 'realistic_face_head_$h' : null,
        );
        final all = await shot(c, 0, 1120, whole: true);
        sheet.canvas.drawImageRect(
          all,
          const ui.Rect.fromLTWH(280, 0, 560, 1120),
          ui.Rect.fromLTWH(12, y, w * 0.5, w),
          ui.Paint()..filterQuality = ui.FilterQuality.medium,
        );
        _text(
          sheet.canvas,
          'head $h on the ${h < 20 ? 'woman' : 'man'}',
          12,
          y + w + 2,
          w * 2,
          13,
        );
        for (final (k, (name, yaw)) in views.indexed) {
          sheet.put(
            await shot(c, yaw, 560, zoom: 0.72, drop: 0.8),
            12 + w * 0.5 + 8 + k * (w + 8),
            y,
            k == 0 ? '' : name,
            w,
          );
        }
        y += w + 26;
      }
      await sheet.save('face_0_bodies');
    }

    if (which.contains('overlay')) {
      // Ours under the owner's own camera for each of their three
      // pictures of the head: theirs, ours, and the two laid one over
      // the other (half and half), with how much of the two outlines
      // is shared (above the neck, which their pictures do not have).
      const w = 250.0, px = 640;
      final sheet = _Sheet(
        (12 + 9 * (w + 6)).round(),
        (50 + 2 * (w + 26)).round(),
        "Ours against the owner's pictures, from the exported .glb files: "
        'theirs, ours, and one over the other',
      );
      var y = 50.0;
      for (final (d, file, ref) in [
        (man(), 'realistic_face_man', 20),
        (woman(), 'realistic_face_woman', 0),
      ]) {
        final c = await read(d, file: file);
        final codec = await ui.instantiateImageCodec(
          File('$_refs/${ref < 20 ? 'f_heads' : 'm_heads'}.png')
              .readAsBytesSync(),
        );
        final im = (await codec.getNextFrame()).image;
        final raw = (await im.toByteData())!.buffer.asUint8List();
        final k = ref % 20;
        final cw = im.width ~/ 6, ch = im.height ~/ 10;
        final f = RForm.of(d.sex, ref).f;
        // (The head fills two thirds of the picture's height.)
        final tall = px / 1.5, chin = px / 2 + tall / 2;
        for (final (v, (name, yaw)) in const [
          ('front', 0.0),
          ('side', -1.5708 + 0.38397),
          ('back', 3.14159),
        ].indexed) {
          const fov = 5.0;
          final s = c.spec;
          final cam = Camera(yaw: yaw, pitch: 0, fov: fov, near: 0.02);
          cam.position =
              Vector3(0, f.chinY + f.headH / 2, f.headZ) -
              cam.forward *
                  (f.headH * 1.5 / 2 / math.tan(fov / 2 * math.pi / 180));
          expect(s.height, greaterThan(0));
          final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90)
            ..root.add(c.node);
          final ours = await r.renderImage(
            scene,
            cam,
            look.render.copyWith(fog: false),
            width: px,
            height: px,
          );
          scene.root.children.remove(c.node);
          r.clearCache();
          final mine = (await ours.toByteData())!.buffer.asUint8List();
          // The owner's picture of this side: its own outline.
          final x0 = (k % 2 * 3 + v) * cw, y0 = (k ~/ 2) * ch;
          bool theirs(int x, int y) =>
              x >= 0 &&
              y >= 0 &&
              x < cw &&
              y < ch &&
              raw[((y0 + y) * im.width + x0 + x) * 4 + 3] > 128;
          var top = ch, bottom = 0, left = cw, right = 0;
          for (var yy = 0; yy < ch; yy++) {
            for (var xx = 0; xx < cw; xx++) {
              if (!theirs(xx, yy)) continue;
              top = math.min(top, yy);
              bottom = math.max(bottom, yy);
              left = math.min(left, xx);
              right = math.max(right, xx);
            }
          }
          final scale = tall / (bottom - top + 1);
          // (The side's upright line is where the heads' tiles have
          // it; the front's and back's the outline's middle.)
          final mid = v == 1
              ? left + (right - left + 1) * 0.43 / 0.94
              : (left + right + 1) / 2;
          final to = ui.Rect.fromLTWH(
            px / 2 - mid * scale,
            chin - (bottom + 1) * scale,
            cw * scale,
            ch * scale,
          );
          // How much of the two outlines is shared, from the crown
          // down to the jaw.
          var both = 0, either = 0;
          bool me(int x, int y) {
            final o = (y * px + x) * 4;
            return (mine[o] - 0x2F).abs() +
                    (mine[o + 1] - 0x3A).abs() +
                    (mine[o + 2] - 0x3C).abs() >
                18;
          }

          for (var yy = 0; yy < (chin - 0.14 * tall).round(); yy++) {
            for (var xx = 0; xx < px; xx++) {
              final a = me(xx, yy);
              final b = theirs(
                ((xx + 0.5 - to.left) / scale).floor(),
                ((yy + 0.5 - to.top) / scale).floor(),
              );
              if (a && b) both++;
              if (a || b) either++;
            }
          }
          final shared = both / math.max(either, 1);
          // ignore: avoid_print
          print(
            'OUTLINE head $ref $name: '
            '${(shared * 100).toStringAsFixed(1)}% shared',
          );
          final src = ui.Rect.fromLTWH(
            x0.toDouble(),
            y0.toDouble(),
            cw.toDouble(),
            ch.toDouble(),
          );
          final whole = ui.Rect.fromLTWH(0, 0, px + 0.0, px + 0.0);
          for (var p = 0; p < 3; p++) {
            final rec = ui.PictureRecorder();
            final cv = ui.Canvas(rec);
            cv.drawRect(whole, ui.Paint()..color = const ui.Color(_bg));
            if (p > 0) cv.drawImage(ours, ui.Offset.zero, ui.Paint());
            if (p != 1) {
              cv.drawImageRect(
                im,
                src,
                to,
                ui.Paint()
                  ..filterQuality = ui.FilterQuality.medium
                  ..color = ui.Color.fromRGBO(0, 0, 0, p == 2 ? 0.5 : 1),
              );
            }
            final one = await rec.endRecording().toImage(px, px);
            sheet.put(
              one,
              12 + (v * 3 + p) * (w + 6),
              y,
              p == 0
                  ? "the owner's head $ref, $name"
                  : p == 1
                  ? 'ours'
                  : 'one over the other: '
                        '${(shared * 100).round()}% shared',
              w,
            );
          }
        }
        y += w + 26;
      }
      await sheet.save('face_overlay');
    }

    if (which.contains('pair')) {
      // One man and one woman: each whole, then head and shoulders
      // from four sides, read back from its exported file, beside the
      // owner's closest head.
      const w = 300.0;
      final refs = <ui.Image>[];
      for (final n in const ['f_heads', 'm_heads']) {
        // (The owner's sheets are not in git: without them the sheet
        // is made without that column.)
        if (_refs.isEmpty || !File('$_refs/$n.png').existsSync()) break;
        final codec = await ui.instantiateImageCodec(
          File('$_refs/$n.png').readAsBytesSync(),
        );
        refs.add((await codec.getNextFrame()).image);
      }
      final sheet = _Sheet(
        (12 + w * 0.5 + 8 + 6 * (w + 8)).round(),
        (50 + 2 * (w + 26)).round(),
        'The realistic man and woman, from the exported .glb files, each '
        "beside the owner's closest head",
      );
      var y = 50.0;
      for (final (d, file, ref) in [
        (man(), 'realistic_face_man', 20),
        (woman(), 'realistic_face_woman', 0),
      ]) {
        final c = await read(d, file: file);
        final all = await shot(c, 0, 1200, whole: true);
        sheet.canvas.drawImageRect(
          all,
          const ui.Rect.fromLTWH(300, 0, 600, 1200),
          ui.Rect.fromLTWH(12, y, w * 0.5, w),
          ui.Paint()..filterQuality = ui.FilterQuality.medium,
        );
        for (final (k, (name, yaw)) in views.indexed) {
          sheet.put(
            await shot(c, yaw, 600, zoom: 0.8, drop: 0.72),
            12 + w * 0.5 + 8 + k * (w + 8),
            y,
            'the ${d.name.toLowerCase()}, $name',
            w,
          );
        }
        // (The owner's side pictures are taken from a little behind
        // the side: ours from there too, to set beside them.)
        sheet.put(
          await shot(c, -1.5708 + 0.38, 600, zoom: 0.8, drop: 0.72),
          12 + w * 0.5 + 8 + 4 * (w + 8),
          y,
          "from where the owner's side picture is taken",
          w,
        );
        if (refs.length < 2) {
          y += w + 26;
          continue;
        }
        final im = refs[ref ~/ 20];
        final k = ref % 20;
        final cw = im.width / 6, ch = im.height / 10;
        final x = 12 + w * 0.5 + 8 + 5 * (w + 8);
        sheet.canvas.drawRect(
          ui.Rect.fromLTWH(x, y, w, w),
          ui.Paint()..color = const ui.Color(_bg),
        );
        for (var v = 0; v < 2; v++) {
          sheet.canvas.drawImageRect(
            im,
            ui.Rect.fromLTWH((k % 2 * 3 + v) * cw, (k ~/ 2) * ch, cw, ch),
            ui.Rect.fromLTWH(
              x + v * w / 2,
              y + w * 0.22,
              w / 2,
              w / 2 * ch / cw,
            ),
            ui.Paint()..filterQuality = ui.FilterQuality.medium,
          );
        }
        _text(sheet.canvas, "the owner's head $ref", x, y + w + 2, w, 13);
        y += w + 26;
      }
      await sheet.save('face_pair');
    }

    if (which.contains('ears')) {
      // Every whole head's ear, from the side and from behind the
      // side, read back from its exported file.
      const w = 150.0;
      final sheet = _Sheet(
        (12 + 10 * (w + 6)).round(),
        (50 + 8 * (w + 22)).round(),
        "Every whole head's ear from the exported .glb files: from the "
        'side, and from the front of the side',
      );
      for (var h = 0; h < RFaceArt.heads; h++) {
        final c = await read(
          (h < 20 ? woman : man)(RFaceLook(head: h)),
          faces: false,
        );
        for (final (k, yaw) in const [1.5708, 0.9].indexed) {
          sheet.put(
            await shot(c, yaw, 450, zoom: 1.15, drop: 0.5),
            12 + ((h % 5) * 2 + k) * (w + 6),
            50 + (h ~/ 5) * (w + 22),
            'head $h',
            w,
          );
        }
      }
      await sheet.save('face_ears');
    }

    if (which.contains('beards')) {
      // Every beard style, without and with the moustache, on four of
      // the men's heads: front and turned.
      const w = 300.0;
      final looks = [
        for (final b in RBeard.values)
          for (final m in [false, true])
            if (b != RBeard.none || m) (b, m),
      ];
      const heads = [20, 23, 27, 31];
      final sheet = _Sheet(
        (12 + looks.length * (w + 8)).round(),
        (50 + heads.length * 2 * (w + 26)).round(),
        'Beard styles and the moustache, from the exported .glb files',
      );
      var y = 50.0;
      for (final h in heads) {
        for (final yaw in [0.0, 0.7]) {
          for (final (k, (b, m)) in looks.indexed) {
            final c = await read(
              man(RFaceLook(head: h, beard: b, moustache: m)),
            );
            sheet.put(
              await shot(c, yaw, 600, zoom: 1.25, drop: 0.5),
              12 + k * (w + 8),
              y,
              'head $h: ${[if (b != RBeard.none) b.label, if (m) 'Moustache'].join(' + ')}',
              w,
            );
          }
          y += w + 26;
        }
      }
      await sheet.save('face_beards');
    }

    if (which.contains('gear')) {
      // What is worn on the face, close, turned step by step: the
      // glasses' frame and arms, the beard's edge.
      const w = 420.0;
      const yaws = [0.0, 0.35, 0.7, 1.1, 1.5708, 2.2];
      final rows = [
        (
          'the man, beard and glasses',
          man(
            RFaceLook.man.copyWith(
              beard: RBeard.circle,
              moustache: true,
              glasses: true,
            ),
          ),
        ),
        ('the woman, glasses', woman(RFaceLook.woman.copyWith(glasses: true))),
        for (final h in _gearHeads)
          (
            'head $h, glasses',
            (h < 20 ? woman : man)(
              RFaceLook(
                head: h,
                glasses: true,
                beard: h >= 20 ? RBeard.values[1 + h % 3] : RBeard.none,
              ),
            ),
          ),
      ];
      final sheet = _Sheet(
        (12 + yaws.length * (w + 8)).round(),
        (50 + rows.length * (w + 26)).round(),
        'Glasses and beard from the exported .glb files, turned step by step',
      );
      var y = 50.0;
      for (final (label, d) in rows) {
        final c = await read(d);
        for (final (k, yaw) in yaws.indexed) {
          sheet.put(
            await shot(c, yaw, 840, zoom: 1.25, drop: 0.5),
            12 + k * (w + 8),
            y,
            '$label, ${(yaw * 180 / math.pi).round()}°',
            w,
          );
        }
        y += w + 26;
      }
      await sheet.save('face_gear');
    }

    if (which.contains('views')) {
      const w = 330.0;
      final rows = [
        (
          'the man with the beard and the glasses',
          man(
            RFaceLook.man.copyWith(
              beard: RBeard.circle,
              moustache: true,
              glasses: true,
            ),
          ),
          'realistic_face_man_beard',
        ),
        ('the man', man(), 'realistic_face_man'),
        ('the woman', woman(), 'realistic_face_woman'),
      ];
      ui.Image? target;
      if (_refs.isNotEmpty) {
        final codec = await ui.instantiateImageCodec(
          File('$_refs/parts/13.png').readAsBytesSync(),
        );
        target = (await codec.getNextFrame()).image;
      }
      final sheet = _Sheet(
        (12 + 4 * (w + 12)).round(),
        (50 +
                (target == null ? 0 : 3 * (w + 12) / 3 + 40) +
                rows.length * (w + 30))
            .round(),
        'The realistic heads, from the exported .glb files'
        '${target == null ? '' : ', under the owner\'s target'}',
      );
      var y = 50.0;
      if (target != null) {
        final tw = 3 * (w + 12) - 12;
        sheet.canvas.drawImageRect(
          target,
          ui.Rect.fromLTWH(
            0,
            0,
            target.width.toDouble(),
            target.height.toDouble(),
          ),
          ui.Rect.fromLTWH(12, y, tw, tw / 3),
          ui.Paint()..filterQuality = ui.FilterQuality.medium,
        );
        _text(sheet.canvas, "the owner's target", 12, y + tw / 3 + 2, tw, 13);
        y += tw / 3 + 40;
      }
      for (final (label, d, file) in rows) {
        final c = await read(d, file: file);
        for (final (k, (name, yaw)) in views.indexed) {
          sheet.put(
            await shot(c, yaw, 660),
            12 + k * (w + 12),
            y,
            '$label, $name',
            w,
          );
        }
        y += w + 30;
      }
      await sheet.save('face_1_views');
    }

    if (which.contains('mix')) {
      // Faces mixed from the parts: any bare face, tone, nose, eyes,
      // lips and brows together.
      const M = RealisticSex.male, F = RealisticSex.female;
      const set = (eyes: 9, nose: 15, lips: 3, brows: 40);
      RFaceLook parts(RFaceLook l) => l.copyWith(
        eyes: () => set.eyes,
        nose: () => set.nose,
        lips: () => set.lips,
        brows: () => set.brows,
      );
      final looks = <(String, RealisticSex, RFaceLook)>[
        // One head, one part changed at a time, then all.
        ('head 20, all its own', M, const RFaceLook(head: 20)),
        ('head 20, eyes 5', M, const RFaceLook(head: 20, eyes: 5)),
        ('head 20, nose 22', M, const RFaceLook(head: 20, nose: 22)),
        ('head 20, lips 30', M, const RFaceLook(head: 20, lips: 30)),
        ('head 20, brows 12', M, const RFaceLook(head: 20, brows: 12)),
        ('head 20, ears of head 31', M, const RFaceLook(head: 20, ears: 31)),
        ('head 20, skin tone 25', M, const RFaceLook(head: 20, tone: 25)),
        ('head 20, skin tone 2', M, const RFaceLook(head: 20, tone: 2)),
        (
          'head 20, all changed, beard, glasses',
          M,
          const RFaceLook(
            head: 20,
            tone: 14,
            eyes: 5,
            nose: 22,
            lips: 30,
            brows: 12,
            ears: 31,
            beard: RBeard.circle,
            moustache: true,
            glasses: true,
          ),
        ),
        // One set of parts on several heads and tones.
        (
          'head 23, eyes 9 nose 15 lips 3 brows 40',
          M,
          parts(const RFaceLook(head: 23)),
        ),
        ('head 27, the same parts', M, parts(const RFaceLook(head: 27))),
        (
          'head 31 in tone 4, the same parts',
          M,
          parts(const RFaceLook(head: 31, tone: 4)),
        ),
        ('head 0, the same parts', F, parts(const RFaceLook(head: 0))),
        (
          'head 4 in tone 30, the same parts',
          F,
          parts(const RFaceLook(head: 4, tone: 30)),
        ),
        (
          'head 13 in tone 8, the same parts',
          F,
          parts(const RFaceLook(head: 13, tone: 8)),
        ),
        // The bare faces still start a look too.
        (
          'bare face 40, beard, glasses',
          M,
          const RFaceLook(
            face: 40,
            beard: RBeard.circle,
            moustache: true,
            glasses: true,
          ),
        ),
        (
          'bare face 12 in tone 30, the same parts',
          M,
          parts(const RFaceLook(face: 12, tone: 30)),
        ),
        ('bare face 5, the same parts', F, parts(const RFaceLook(face: 5))),
      ];
      const w = 236.0, cols = 3;
      final rowsN = (looks.length / cols).ceil();
      final sheet = _Sheet(
        (12 + cols * (2 * w + 20)).round(),
        (50 + rowsN * (w + 30)).round(),
        'Realistic heads mixed from the parts: one head with a part changed '
        'at a time, then one set of parts on several heads and tones (from '
        'the exported .glb files)',
      );
      for (final (k, (label, sex, face)) in looks.indexed) {
        final d = sex == RealisticSex.male ? man(face) : woman(face);
        final c = await read(d);
        final x = 12 + (k % cols) * (2 * w + 20),
            y = 50 + (k ~/ cols) * (w + 30);
        sheet.put(await shot(c, 0, 472), x, y, label, w);
        sheet.put(await shot(c, 0.7, 472), x + w + 4, y, sex.label, w);
      }
      await sheet.save('face_2_mix');
    }

    Future<void> grid(
      String file,
      String title,
      List<(String, RealisticDesign, List<(String, String)>)> blocks, {
      int cols = 8,
      double w = 196,
      double yaw = 0,
    }) async {
      var rows = 0;
      for (final b in blocks) {
        rows += (b.$3.length / cols).ceil();
      }
      final sheet = _Sheet(
        (12 + cols * (w + 8)).round(),
        (50 + blocks.length * 30 + rows * (w + 24)).round(),
        title,
      );
      var y = 50.0;
      for (final (label, d, names) in blocks) {
        final c = await read(d);
        _text(sheet.canvas, label, 0, y, sheet.width.toDouble(), 17);
        y += 30;
        for (final (k, (name, caption)) in names.indexed) {
          await c.show(name);
          sheet.put(
            await shot(c, yaw, 392, zoom: 1.12),
            12 + (k % cols) * (w + 8),
            y + (k ~/ cols) * (w + 24),
            caption,
            w,
          );
        }
        y += (names.length / cols).ceil() * (w + 24);
      }
      await sheet.save(file);
    }

    if (which.contains('expressions')) {
      for (final (id, d) in [('man', man()), ('woman', woman())]) {
        await grid(
          'face_3_expressions_$id',
          'The ${d.name.toLowerCase()}\'s expressions, each a picture of '
              'the exported .glb put on its face',
          [
            (
              'The 16 eyes (eyes_<name>)',
              d,
              [for (final n in realisticEyeNames) ('eyes_$n', n)],
            ),
            (
              'The 16 expression mouths (mouth_<name>)',
              d,
              [for (final n in realisticMouthNames) ('mouth_$n', n)],
            ),
            (
              'The named faces every character has (face_<name>)',
              d,
              [
                for (final f in facetFaceOrder)
                  ('face_${f.name}', 'face_${f.name}'),
              ],
            ),
          ],
        );
      }
    }

    if (which.contains('visemes')) {
      for (final (id, d) in [('man', man()), ('woman', woman())]) {
        await grid(
          'face_4_visemes_$id',
          'The ${d.name.toLowerCase()}\'s speech mouths, from the exported '
              '.glb',
          [
            (
              'English (en_<name>)',
              d,
              [for (final (n, s) in realisticSpeechEn) ('en_$n', s)],
            ),
            (
              'Japanese (ja_<name>)',
              d,
              [
                // (The sheet's letters have no kana.)
                for (final (n, s) in realisticSpeechJa)
                  ('ja_$n', s.replaceAll(RegExp(r'[^\x20-\x7e]'), '').trim()),
              ],
            ),
          ],
        );
      }
    }

    if (which.contains('moods')) {
      await grid(
        'face_5_moods',
        'Every mood of the shared face system on the realistic man '
            '(mood_<name>, from the exported .glb)',
        [
          (
            'The moods',
            man(),
            [for (final m in Mood.values) ('mood_${m.name}', m.name)],
          ),
        ],
        cols: 12,
        w: 150,
      );
    }
  });
}
