// The catching looks as a game plays them, drawn from exported files
// alone: a monster's .glb, catch_looks.json and the flipbooks it names
// (written to OUT/files first, as a game pack holds them, and read back).
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/catch_looks_sheet_test.dart --dart-define=OUT=/some/dir
//     [--dart-define=MONSTERS=fireCat,meatCube]  (ids of .glb files in DIR)
//     [--dart-define=DIR=../creature_collector/assets/exports]
//     [--dart-define=LOOKS=light,dark]   (default: every look)
//     [--dart-define=MOMENTS=4] [--dart-define=ROWS=4]  (looks a picture)
//     [--dart-define=GIF=true]  (no sheets: <monster>_<look>.gif of each,
//                                in, a pause, out)
//
// Sheets: <monster>_<n>.png, per look a row of moments of the way in and
// a row of the way out. Every look is also checked to leave the model
// exactly as it was.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:character_creator/src/game_pack/pack_extras.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:vfx_kit/vfx_kit.dart' show catchLooksFile;

const _out = String.fromEnvironment('OUT', defaultValue: 'build/catch_looks');
const _dir = String.fromEnvironment(
  'DIR',
  defaultValue: '../creature_collector/assets/exports',
);
const _monsters = String.fromEnvironment(
  'MONSTERS',
  defaultValue: 'poisonMushroom',
);
const _looks = String.fromEnvironment('LOOKS');
const _moments = int.fromEnvironment('MOMENTS', defaultValue: 4);
const _rows = int.fromEnvironment('ROWS', defaultValue: 4);
const _gif = bool.fromEnvironment('GIF');

/// A cell of a sheet (a picture is 1080 wide: a phone's), and how many
/// times finer it is drawn.
const _cw = 1080 ~/ _moments, _ch = _cw * 9 ~/ 10, _fine = 2;

/// The moments of a way in a sheet shows, as parts of its length: the
/// start, the change, the crossing to the point and the end (the way out:
/// the same moments, mirrored).
double _when(int k) =>
    _moments == 4 ? const [0.15, 0.45, 0.68, 0.88][k] : (k + 0.6) / _moments;

/// A GIF's frame.
const _gw = 360, _gh = 326, _fps = 15;

final _renderer = GpuRenderer();

/// A flipbook read back from its files.
class _Book {
  _Book(this.json, this.sheet);
  final Map<String, Object?> json;
  final ui.Image sheet;

  double n(String k) => (json[k]! as num).toDouble();

  ui.Rect frame(int k) {
    final w = n('frameWidth'), cols = json['columns']! as int;
    return ui.Rect.fromLTWH(k % cols * w, k ~/ cols * w, w, w);
  }

  /// Its frames as pictures of their own, cut out where they are not
  /// solid: for one that lies on the ground, drawn in the scene under
  /// the model (the engine cuts a picture's edge out, a game blends it).
  final cut = <int, Surface>{};
  late final img.Image _png;

  Future<Surface> frameSurface(int k, int tint) async {
    final w = n('frameWidth').toInt(), at = frame(k);
    return cut[k * 31 + tint] ??= Surface(
      color: tint | 0xFF000000,
      texture: await imageFromArgb(
        Uint32List.fromList([
          for (var y = 0; y < w; y++)
            for (var x = 0; x < w; x++)
              () {
                final p = _png.getPixel(
                  at.left.toInt() + x,
                  at.top.toInt() + y,
                );
                return p.a > 110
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
    );
  }

  static Future<_Book> read(String dir, String name) async {
    final j = jsonDecode(
      File('$dir/$name.vfx.json').readAsStringSync(),
    ) as Map<String, Object?>;
    final p = img.decodePng(File('$dir/$name.png').readAsBytesSync())!;
    final px = Uint32List(p.width * p.height);
    var i = 0;
    for (final c in p) {
      // (Premultiplied.)
      final a = c.a.toInt();
      px[i++] =
          a << 24 |
          c.r.toInt() * a ~/ 255 << 16 |
          c.g.toInt() * a ~/ 255 << 8 |
          c.b.toInt() * a ~/ 255;
    }
    return _Book(j, await imageFromArgb(px, p.width, p.height)).._png = p;
  }
}

Camera _look(Vector3 from, Vector3 to, double fov) {
  final d = to - from;
  return Camera(
    yaw: math.atan2(-d.x, -d.z),
    pitch: math.asin(d.y / d.length),
    fov: fov,
    near: 0.02,
  )..position = from;
}

Future<void> _fonts() async {
  final l = FontLoader('Inter');
  for (final path in [
    '/usr/share/fonts/opentype/inter/Inter-Regular.otf',
    'C:/Windows/Fonts/arial.ttf',
  ]) {
    final f = File(path);
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
  }
  await l.load();
}

void _text(ui.Canvas c, String s, double x, double y, {double size = 18}) {
  final pb =
      ui.ParagraphBuilder(
          ui.ParagraphStyle(fontFamily: 'Inter', fontSize: size),
        )
        ..pushStyle(ui.TextStyle(color: const ui.Color(0xFFF2F2F4)))
        ..addText(s);
  final p = pb.build()..layout(const ui.ParagraphConstraints(width: 1800));
  c.drawParagraph(p, ui.Offset(x, y));
}

/// A node's state, to see that a look leaves it as it was.
List<Object?> _state(Node root) => [
  root.name,
  root.mesh,
  root.material,
  root.parts,
  root.visible,
  ...root.position.storage,
  ...root.rotation.storage,
  ...root.scale.storage,
  for (final c in root.children) _state(c),
];

void main() {
  test('the catching looks, from their files', () async {
    await GpuRenderer.prepare();
    await _fonts();
    final files = '$_out/files';
    Directory(files).createSync(recursive: true);

    // The files, as a game pack holds them; from here on only they are
    // read.
    final made = packEffectJob('catch_mote').rigs[catchLooksFile]!;
    File('$files/$catchLooksFile').writeAsBytesSync(made.bytes);
    for (final e in made.effects) {
      final fx = packEffectJob(e);
      File('$files/$e.png').writeAsBytesSync(fx.png);
      File('$files/$e.vfx.json').writeAsBytesSync(fx.json);
    }
    final file = jsonDecode(
      File('$files/$catchLooksFile').readAsStringSync(),
    ) as Map<String, Object?>;
    final books = <String, _Book>{
      for (final e in (file['effects']! as List).cast<String>())
        e: await _Book.read(files, e),
    };
    final all = (file['looks']! as List).cast<Map>();
    final looks = [
      for (final l in all)
        if (_looks.isEmpty || _looks.split(',').contains(l['name'])) l,
    ];
    double seconds(Map l, bool out) =>
        (((l[out ? 'out' : 'in'] as Map)['seconds'])! as num).toDouble();

    for (final id in _monsters.split(',')) {
      final g = await loadGltfModel(
        File('$_dir/$id.glb').readAsBytesSync(),
        name: id,
      );
      g.animations['idle']?.apply(0);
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
                material: Surface(color: 0xFF626874, lit: false),
                layer: -1,
              ),
            )
            ..root.add(g.node);
      final flats = scene.root.add(Node(name: 'flats'));
      final before = _state(g.node);
      // (Its blob shadow is a mesh of its own beside its body.)
      final shadows = <Node>[];
      void find(Node n) {
        if (n.name.endsWith('_shadow')) shadows.add(n);
        n.children.forEach(find);
      }

      find(g.node);

      // The point: up and to the side of it, as far as it is big. (A
      // player made only to measure it.)
      final size = CatchLookPlayer(
        file,
        all.first['name'] as String,
        g.node,
        point: Vector3.zero(),
        shadows: shadows,
      ).size;
      // (Seen from its front and a little to one side, the point to
      // the right of it.)
      final from = Vector3(2.2, 1.1, 3.6) * size;
      final across = Vector3(from.z, 0, -from.x)..normalize();
      final point = across * (1.65 * size) + Vector3(0, 0.95 * size, 0);
      final to = across * (0.8 * size) + Vector3(0, 0.65 * size, 0);
      final cam = _look(to + from, to, 38);
      final fwd = cam.forward;
      final right = fwd.cross(Vector3(0, 1, 0))..normalize();
      final up = right.cross(fwd)..normalize();
      final view = cam.view;
      final tan = math.tan(cam.fov * math.pi / 360);

      /// The picture [t] seconds into [p], [w] x [h].
      Future<ui.Image> shot(CatchLookPlayer p, double t, int w, int h) async {
        p.apply(t);
        final cues = p.cues(t);
        flats.children.clear();
        for (final cue in cues) {
          final b = books[cue.effect]!;
          if (b.json['flat'] == null) continue;
          final pivot = (b.json['pivot']! as List).cast<num>();
          final pos = Float32List(12), nrm = Float32List(12);
          for (final (q, v)
              in cue
                  .corners(
                    right,
                    up,
                    billboardMetres: b.n('billboardMetres'),
                    pivotX: pivot[0].toDouble(),
                    pivotY: pivot[1].toDouble(),
                    flat: true,
                  )
                  .indexed) {
            pos.setAll(q * 3, [v.x, v.y + 0.01 * size, v.z]);
            nrm.setAll(q * 3, [0, 1, 0]);
          }
          flats.add(
            Node(
              mesh: Mesh(
                positions: pos,
                normals: nrm,
                uvs: Float32List.fromList(const [0, 0, 1, 0, 1, 1, 0, 1]),
                indices: Uint32List.fromList(const [0, 1, 2, 0, 2, 3]),
              ),
              material: await b.frameSurface(
                cue.frame(b.json['frameCount']! as int, b.n('fps')),
                cue.tint,
              ),
            ),
          );
        }
        final model = await _renderer.renderImage(
          scene,
          cam,
          RenderOptions.clean.copyWith(drawDistance: 400),
          width: w,
          height: h,
        );
        final rec = ui.PictureRecorder();
        final c = ui.Canvas(rec)..drawImage(model, ui.Offset.zero, ui.Paint());
        ui.Offset screen(Vector3 v) {
          final q = view.transformed3(v);
          return ui.Offset(
            w / 2 + q.x / -q.z / tan * h / 2,
            h / 2 - q.y / -q.z / tan * h / 2,
          );
        }

        for (final cue in cues) {
          final b = books[cue.effect]!;
          if (b.json['flat'] != null) continue;
          final pivot = (b.json['pivot']! as List).cast<num>();
          final corners = cue.corners(
            right,
            up,
            billboardMetres: b.n('billboardMetres'),
            pivotX: pivot[0].toDouble(),
            pivotY: pivot[1].toDouble(),
            aimDegrees: (b.json['aimDegrees'] as num?)?.toDouble(),
          );
          final at = b.frame(
            cue.frame(b.json['frameCount']! as int, b.n('fps')),
          );
          c.drawVertices(
            ui.Vertices(
              ui.VertexMode.triangles,
              [for (final v in corners) screen(v)],
              textureCoordinates: [
                at.topLeft,
                at.topRight,
                at.bottomRight,
                at.bottomLeft,
              ],
              indices: const [0, 1, 2, 0, 2, 3],
            ),
            ui.BlendMode.srcOver,
            ui.Paint()
              ..shader = ui.ImageShader(
                b.sheet,
                ui.TileMode.clamp,
                ui.TileMode.clamp,
                Matrix4.identity().storage,
                filterQuality: ui.FilterQuality.none,
              )
              ..colorFilter = ui.ColorFilter.mode(
                ui.Color(cue.tint),
                ui.BlendMode.modulate,
              ),
          );
        }
        return rec.endRecording().toImage(w, h);
      }

      CatchLookPlayer player(Map l, bool out) => CatchLookPlayer(
        file,
        l['name'] as String,
        g.node,
        point: point,
        out: out,
        shadows: shadows,
      );

      if (_gif) {
        for (final l in looks) {
          img.Image? gif;
          Future<void> add(CatchLookPlayer p, double t) async {
            final px = await (await shot(p, t, _gw, _gh)).toByteData();
            final f = img.Image.fromBytes(
              width: _gw,
              height: _gh,
              bytes: px!.buffer,
              numChannels: 4,
            ).convert(numChannels: 3)..frameDuration = 1000 ~/ _fps;
            gif == null ? gif = f : gif!.addFrame(f);
          }

          for (final out in [false, true]) {
            final p = player(l, out), n = seconds(l, out) * _fps;
            // (A pause before: on the way in the creature as it stands,
            // on the way out nothing there.)
            for (var k = -(_fps ~/ 2); k <= n + (out ? _fps * 0.8 : 0); k++) {
              await add(p, k / _fps);
            }
            p.restore();
          }
          File('$_out/${id}_${l['name']}.gif').writeAsBytesSync(
            img.encodeGif(gif!, repeat: 0, dither: img.DitherKernel.none),
          );
          expect(_state(g.node), before, reason: '${l['name']} on $id');
        }
        continue;
      }

      const bar = 30.0;
      for (var first = 0; first < looks.length; first += _rows) {
        final some = looks.skip(first).take(_rows).toList();
        final rec = ui.PictureRecorder();
        final c = ui.Canvas(rec);
        final w = _cw * _moments, h = some.length * (bar + _ch * 2);
        c.drawRect(
          ui.Rect.fromLTWH(0, 0, w * 1.0, h),
          ui.Paint()..color = const ui.Color(0xFF1C1C24),
        );
        for (final (r, l) in some.indexed) {
          final y = r * (bar + _ch * 2);
          final elements = (l['elements'] as List).join(', ');
          _text(
            c,
            '${l['name']}${elements.isEmpty ? '' : '   ($elements)'}',
            8,
            y + 3,
            size: 21,
          );
          for (final out in [false, true]) {
            final p = player(l, out), n = seconds(l, out);
            for (var k = 0; k < _moments; k++) {
              final at = ui.Rect.fromLTWH(
                k * _cw * 1.0,
                y + bar + (out ? _ch : 0),
                _cw - 2,
                _ch - 2,
              );
              c.drawImageRect(
                await shot(
                  p,
                  n * (out ? 1 - _when(_moments - 1 - k) : _when(k)),
                  _cw * _fine,
                  _ch * _fine,
                ),
                ui.Rect.fromLTWH(0, 0, _cw * _fine * 1.0, _ch * _fine * 1.0),
                at,
                ui.Paint()..filterQuality = ui.FilterQuality.medium,
              );
            }
            final top = y + bar + (out ? _ch : 0);
            c.drawRect(
              ui.Rect.fromLTWH(0, top, out ? 46 : 28, 22),
              ui.Paint()..color = const ui.Color(0xC01C1C24),
            );
            _text(c, out ? 'OUT' : 'IN', 5, top + 2, size: 15);
            p.restore();
            expect(_state(g.node), before, reason: '${l['name']} on $id');
          }
        }
        final one = await rec.endRecording().toImage(w, h.round());
        final png = await one.toByteData(format: ui.ImageByteFormat.png);
        File('$_out/${id}_${first ~/ _rows + 1}.png')
            .writeAsBytesSync(png!.buffer.asUint8List());
      }
    }
  }, timeout: const Timeout(Duration(minutes: 20)));
}
