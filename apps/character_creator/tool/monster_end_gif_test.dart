// A monster's death as a game plays it, drawn from the exported files
// alone: its .glb (the clip and its `effects` list) and those effects'
// own sheets and .vfx.json, each frame on a square facing the camera.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/monster_end_gif_test.dart --dart-define=OUT=/some/dir \
//     [--dart-define=TYPE=junkApe] [--dart-define=DESIGN="Rust Kong"]
//     [--dart-define=SHEET=8]  (that many moments in one picture, of
//                               every ready-made one, no GIF)
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:monster_kit/monster_kit.dart';
import 'package:vfx_kit/vfx_kit.dart' show exportEffect, junkyardEffects;

const _out = String.fromEnvironment('OUT', defaultValue: 'build/end');
const _type = String.fromEnvironment('TYPE', defaultValue: 'junkApe');
const _design = String.fromEnvironment('DESIGN');
const _clip = String.fromEnvironment('CLIP', defaultValue: 'ko');
const _sheet = int.fromEnvironment('SHEET');
const _fps = 15, _w = 640, _h = 440;

/// See-through: drawn this many times, a pixel of an effect there in as
/// many of them as it is solid, and the pictures mixed (engine3d cuts a
/// picture's edge out, a game blends it).
const _passes = 16;

/// How long after the clip the last pose is held.
const _hold = 1.7;

final _renderer = GpuRenderer();

/// An effect read back from its files.
class _Book {
  _Book(this.json, this.frames);
  final Map<String, Object?> json;

  /// By frame, then by pass.
  final List<List<Surface>> frames;

  double n(String k) => (json[k]! as num).toDouble();

  static Future<_Book> read(String dir, String name) async {
    final j = jsonDecode(
      File('$dir/$name.vfx.json').readAsStringSync(),
    ) as Map<String, Object?>;
    final sheet = img.decodePng(File('$dir/$name.png').readAsBytesSync())!;
    final w = j['frameWidth']! as int, cols = j['columns']! as int;
    return _Book(j, [
      for (var k = 0; k < (j['frameCount']! as int); k++)
        [
          for (var pass = 0; pass < _passes; pass++)
            Surface(
              texture: await imageFromArgb(
                Uint32List.fromList([
                  for (var y = 0; y < w; y++)
                    for (var x = 0; x < w; x++)
                      () {
                        final p = sheet.getPixel(
                          k % cols * w + x,
                          k ~/ cols * w + y,
                        );
                        return p.a / 255 > (pass + 0.5) / _passes
                            ? 0xFF000000 |
                                  p.r.toInt() << 16 |
                                  p.g.toInt() << 8 |
                                  p.b.toInt()
                            : 0;
                      }(),
                ]),
                w,
                w,
              ),
              lit: false,
              fogged: false,
              doubleSided: true,
              name: name,
            ),
        ],
    ]);
  }
}

Camera _look(Vector3 from, Vector3 to, double fov) {
  final d = to - from;
  return Camera(
    yaw: math.atan2(-d.x, -d.z),
    pitch: math.asin(d.y / d.length),
    fov: fov,
    near: 0.2,
  )..position = from;
}

void main() {
  test('a monster ends, from its files', () async {
    await GpuRenderer.prepare();
    Directory(_out).createSync(recursive: true);
    final type = MonsterKit.of(_type)!;
    final designs = [
      if (_design.isEmpty) type.start,
      for (final d in type.presets)
        if (_design.isEmpty
            ? _sheet > 0 && d.name != type.start.name
            : d.name == _design)
          d,
    ];
    final rows = <List<ui.Image>>[];
    for (final d in designs) {
      final file = File('$_out/${d.name}.glb')
        ..writeAsBytesSync(
          exportMonsterGlb(buildMonsterModel(MonsterKit.repair(d))),
        );
      final glb = file.readAsBytesSync();
      final len = ByteData.sublistView(glb).getUint32(12, Endian.little);
      final extras =
          (jsonDecode(utf8.decode(glb.sublist(20, 20 + len))) as Map)['extras']
              as Map;
      final clip = (extras['clips'] as Map)[_clip] as Map;
      final cues = [
        for (final e in (clip['effects'] as List?) ?? const [])
          (e as Map).cast<String, Object?>(),
      ];
      final books = <String, _Book>{};
      for (final c in cues) {
        final name = c['effect']! as String;
        if (books.containsKey(name)) continue;
        exportEffect(junkyardEffects.firstWhere((e) => e.name == name), _out);
        books[name] = await _Book.read(_out, name);
      }
      final g = await loadGltfModel(glb, name: d.name);
      final anim = g.animations[_clip]!..loop = false;
      final fx = Node(name: 'fx');
      final scene =
          Scene(
              sky: 0xFF8FB4D8,
              skyHorizon: 0xFFE9D9B8,
              ambient: 0xFFFFFFFF,
              fogColor: 0xFFE9D9B8,
              fogNear: 80,
              fogFar: 260,
            )
            ..root.add(
              Node(
                mesh: planeMesh(240, 240),
                material: Surface(color: 0xFF8D8478, lit: false),
                layer: -1,
              ),
            )
            ..root.add(g.node)
            ..root.add(fx);
      final cam = _look(Vector3(13.5, 7.8, 22), Vector3(0, 4.6, 0.6), 38);
      // Where each effect starts, read off the nodes at that moment.
      final at = <int, Vector3>{};
      for (final (i, c) in cues.indexed) {
        anim.apply((c['time']! as num).toDouble());
        g.node.visit(Matrix4.identity(), (n, world) {
          if (n.name == c['at']) at[i] = world.getTranslation();
        });
        expect(at[i], isNotNull, reason: '${c['at']}');
      }
      Future<ui.Image> pass(double t, int turn) {
        anim.apply(math.min(t, anim.duration));
        fx.children.clear();
        final fwd = cam.forward;
        final right = fwd.cross(Vector3(0, 1, 0))..normalize();
        final up = right.cross(fwd)..normalize();
        for (final (i, c) in cues.indexed) {
          final b = books[c['effect']]!;
          final k = ((t - (c['time']! as num)) * b.n('fps')).floor();
          if (k < 0 || k >= b.frames.length) continue;
          final pivot = (b.json['pivot']! as List).cast<num>();
          final m = (c['metres']! as num).toDouble();
          final x0 = -pivot[0] * m, x1 = (1 - pivot[0]) * m;
          final y0 = -(1 - pivot[1]) * m, y1 = pivot[1] * m;
          final pos = Float32List(12), nrm = Float32List(12);
          for (final (q, (x, y)) in [
            (x0, y1),
            (x1, y1),
            (x1, y0),
            (x0, y0),
          ].indexed) {
            final p = at[i]! + right * x.toDouble() + up * y.toDouble();
            pos.setAll(q * 3, [p.x, p.y, p.z]);
            nrm.setAll(q * 3, [-fwd.x, -fwd.y, -fwd.z]);
          }
          fx.add(
            Node(
              name: 'fx$i',
              mesh: Mesh(
                positions: pos,
                normals: nrm,
                uvs: Float32List.fromList(const [0, 0, 1, 0, 1, 1, 0, 1]),
                indices: Uint32List.fromList(const [0, 1, 2, 0, 2, 3]),
              ),
              // (Each its own order, so that one behind another shows.)
              material: b.frames[k][(turn * 5 + i * 7) % _passes],
            ),
          );
        }
        return _renderer.renderImage(
          scene,
          cam,
          RenderOptions.clean.copyWith(drawDistance: 400),
          width: _w,
          height: _h,
        );
      }

      Future<ui.Image> shot(double t) async {
        final sum = Uint16List(_w * _h * 4);
        final any = cues.any((c) => t >= (c['time']! as num));
        final n = any ? _passes : 1;
        for (var turn = 0; turn < n; turn++) {
          final px = (await (await pass(
            t,
            turn,
          )).toByteData())!.buffer.asUint8List();
          for (var i = 0; i < px.length; i++) {
            sum[i] += px[i];
          }
        }
        final out = Uint32List(_w * _h);
        for (var i = 0; i < out.length; i++) {
          out[i] =
              0xFF000000 |
              sum[i * 4] ~/ n << 16 |
              sum[i * 4 + 1] ~/ n << 8 |
              sum[i * 4 + 2] ~/ n;
        }
        return imageFromArgb(out, _w, _h);
      }

      final end = anim.duration + _hold;
      if (_sheet > 0) {
        rows.add([
          for (var k = 0; k < _sheet; k++) await shot(end * k / (_sheet - 1)),
        ]);
        continue;
      }
      img.Image? gif;
      for (var k = 0; k <= end * _fps; k++) {
        final p = await (await shot(k / _fps)).toByteData();
        final f = img.Image.fromBytes(
          width: _w,
          height: _h,
          bytes: p!.buffer,
          numChannels: 4,
        ).convert(numChannels: 3)..frameDuration = 1000 ~/ _fps;
        if (gif == null) {
          gif = f;
        } else {
          gif.addFrame(f);
        }
      }
      File('$_out/${d.name}_$_clip.gif').writeAsBytesSync(
        img.encodeGif(gif!, repeat: 0, dither: img.DitherKernel.none),
      );
    }
    if (_sheet > 0) {
      const cw = _w * 0.7, ch = _h * 0.7;
      final rec = ui.PictureRecorder();
      final canvas = ui.Canvas(rec);
      const cols = 4;
      final per = (_sheet / cols).ceil();
      for (final (r, row) in rows.indexed) {
        for (final (k, i) in row.indexed) {
          canvas.drawImageRect(
            i,
            ui.Rect.fromLTWH(0, 0, _w * 1.0, _h * 1.0),
            ui.Rect.fromLTWH(k % cols * cw, (r * per + k ~/ cols) * ch, cw, ch),
            ui.Paint()..filterQuality = ui.FilterQuality.medium,
          );
        }
      }
      final one = await rec.endRecording().toImage(
        (cw * cols).round(),
        (ch * per * rows.length).round(),
      );
      final png = await one.toByteData(format: ui.ImageByteFormat.png);
      File('$_out/sheet.png').writeAsBytesSync(png!.buffer.asUint8List());
    }
  }, timeout: const Timeout(Duration(minutes: 10)));
}
