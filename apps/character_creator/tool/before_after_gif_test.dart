// Before/after GIFs: a character in a move, from the exported .glb (the
// app's own game export job) read back with engine3d and played, drawn from
// one fixed camera. Run it once on the old code and once on the new for the
// frames, then join the two into one labelled GIF.
//
// Frames (in each checkout; copy this file into the old one):
//   cd apps/character_creator && flutter test tool/before_after_gif_test.dart
//     --dart-define=OUT=/some/dir --dart-define=NAME=coat_kick_before
//     --dart-define=MOVE=kick [--dart-define=BODY=1]
//     [--dart-define=LOOK=outer:coat_long,outerOpen:false]
//     [--dart-define=FROM=0 --dart-define=TO=1 --dart-define=FRAMES=40]
//     [--dart-define=VIEW=-1.15 --dart-define=ZOOM=1.4 --dart-define=LOW=0.25]
//     (LOW: how far below the figure's middle the camera looks, as a share
//     of its height: 0.4 for the feet)
// The GIF:
//   ... --dart-define=OUT=/some/dir --dart-define=NAME=coat_kick
//     --dart-define=JOIN=/some/dir/coat_kick_before.frames,/some/dir/coat_kick_after.frames
//     --dart-define=CAPTION="Kick in a long coat: ..."
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Action;
import 'package:pixel_kit/pixel_kit.dart' show Frame, Sprite, spriteToGif;

import '../test/equip_fit_common.dart' show equipBases;

const _out = String.fromEnvironment('OUT', defaultValue: 'build/gifs');
const _name = String.fromEnvironment('NAME', defaultValue: 'clip');
const _move = String.fromEnvironment('MOVE');
const _look = String.fromEnvironment('LOOK');
const _join = String.fromEnvironment('JOIN');
const _caption = String.fromEnvironment('CAPTION');
const _body = int.fromEnvironment('BODY', defaultValue: 1);
const _frames = int.fromEnvironment('FRAMES', defaultValue: 40);
const _size = int.fromEnvironment('SIZE', defaultValue: 320);
const _ms = int.fromEnvironment('MS', defaultValue: 70);
final _from = double.parse(
  const String.fromEnvironment('FROM', defaultValue: '0'),
);
final _to = double.parse(const String.fromEnvironment('TO', defaultValue: '1'));
final _view = double.parse(
  const String.fromEnvironment('VIEW', defaultValue: '-1.15'),
);
final _zoom = double.parse(
  const String.fromEnvironment('ZOOM', defaultValue: '1.3'),
);
final _low = double.parse(
  const String.fromEnvironment('LOW', defaultValue: '0.12'),
);
const _bg = 0xFF3A3F47;

/// The figure's box (its skinned meshes as they stand).
(Vector3, Vector3) _box(Node root) {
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
  return (lo, hi);
}

Future<void> _font() async {
  final l = FontLoader('Sheet');
  for (final f in [
    File(r'C:\Windows\Fonts\arialbd.ttf'),
    File('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'),
    File('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'),
  ]) {
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
      break;
    }
  }
  await l.load();
}

TextPainter _text(String s, double size, double width, int colour) =>
    TextPainter(
      text: TextSpan(
        text: s,
        style: TextStyle(
          fontFamily: 'Sheet',
          fontSize: size,
          color: Color(colour),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: width);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('frames', () async {
    if (_move.isEmpty) return;
    final (_, base) = equipBases[_body];
    final json = Map<String, Object?>.from(base.toJson());
    for (final pair in _look.split(',')) {
      if (!pair.contains(':')) continue;
      final k = pair.split(':').first, v = pair.split(':').last;
      json[k] = v == 'true'
          ? true
          : v == 'false'
          ? false
          : v;
    }
    final design = CharacterDesign.fromJson(json);
    final job = (design.toJson(), FacetLook.ps1.index);
    final loaded = await loadGltfModel(facetGlbJob(job), name: 'export');
    final root = loaded.node;
    final clip = loaded.animations[_move];
    expect(clip, isNotNull, reason: '$_move is not in the export');
    updateSkins(root);
    final (lo, hi) = _box(root);
    final tall = hi.y - lo.y;
    final target = (lo + hi) / 2.0 - Vector3(0, tall * _low, 0);
    final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90)..root.add(root);
    final floor = MeshBuilder();
    const f = 1.6;
    final i = floor.vertex(-f, 0, -f, 0, 1, 0, 0, 0);
    floor.vertex(f, 0, -f, 0, 1, 0, 1, 0);
    floor.vertex(f, 0, f, 0, 1, 0, 1, 1);
    floor.vertex(-f, 0, f, 0, 1, 0, 0, 1);
    floor.triangle(i, i + 2, i + 1);
    floor.triangle(i, i + 3, i + 2);
    scene.root.add(
      Node(
        mesh: floor.build(),
        material: Surface(color: 0xFF51565E),
        layer: -1,
      ),
    );
    const fov = 26.0;
    final cam = Camera(yaw: _view, pitch: -0.12, fov: fov);
    final span = tall * 1.3 / _zoom;
    cam.position =
        target - cam.forward * (span / 2 / math.tan(fov / 2 * math.pi / 180));
    final opts = FacetLook.ps1.render.copyWith(fog: false);
    final r = Renderer();
    final bytes = BytesBuilder();
    for (var k = 0; k < _frames; k++) {
      final frac = _from + (_to - _from) * k / math.max(1, _frames - 1);
      clip!.apply(math.min(frac * clip.duration, clip.duration - 1e-4));
      updateSkins(root);
      final img = await r.renderImage(
        scene,
        cam,
        opts,
        width: _size * 2,
        height: _size * 2,
      );
      // Halved for smooth edges.
      final rec = ui.PictureRecorder();
      ui.Canvas(rec).drawImageRect(
        img,
        ui.Rect.fromLTWH(0, 0, _size * 2.0, _size * 2.0),
        ui.Rect.fromLTWH(0, 0, _size + 0.0, _size + 0.0),
        ui.Paint()..filterQuality = ui.FilterQuality.medium,
      );
      final small = await rec.endRecording().toImage(_size, _size);
      bytes.add((await small.toByteData())!.buffer.asUint8List());
      small.dispose();
      img.dispose();
    }
    Directory(_out).createSync(recursive: true);
    File('$_out/$_name.frames').writeAsBytesSync(bytes.takeBytes());
  }, timeout: const Timeout(Duration(minutes: 30)));

  test('gif', () async {
    if (_join.isEmpty) return;
    await _font();
    final sides = [for (final f in _join.split(',')) File(f).readAsBytesSync()];
    const labels = ['Before', 'After'];
    const n = _size * _size * 4;
    final count = sides.first.length ~/ n;
    const head = 44, foot = 56, gap = 6;
    final w = _size * sides.length + gap * (sides.length - 1);
    const h = head + _size + foot;
    final sprite = Sprite.blank(w, h);
    sprite.frames.clear();
    for (var f = 0; f < count; f++) {
      final rec = ui.PictureRecorder();
      final canvas = ui.Canvas(rec)
        ..drawRect(
          ui.Rect.fromLTWH(0, 0, w + 0.0, h + 0.0),
          ui.Paint()..color = const ui.Color(0xFF1C1F24),
        );
      final keep = <ui.Image>[];
      for (final (k, s) in sides.indexed) {
        final buffer = await ui.ImmutableBuffer.fromUint8List(
          Uint8List.sublistView(s, f * n, (f + 1) * n),
        );
        final codec = await ui.ImageDescriptor.raw(
          buffer,
          width: _size,
          height: _size,
          pixelFormat: ui.PixelFormat.rgba8888,
        ).instantiateCodec();
        final img = (await codec.getNextFrame()).image;
        keep.add(img);
        final x = k * (_size + gap) + 0.0;
        canvas.drawImage(img, ui.Offset(x, head + 0.0), ui.Paint());
        _text(
          labels[k % labels.length],
          30,
          _size + 0.0,
          k == 0 ? 0xFFFF8A70 : 0xFF8AE08A,
        ).paint(canvas, ui.Offset(x + 10, 4));
      }
      _text(
        _caption,
        15,
        w - 16.0,
        0xFFF2F2F4,
      ).paint(canvas, ui.Offset(8, head + _size + 6.0));
      final img = await rec.endRecording().toImage(w, h);
      final px = (await img.toByteData())!.buffer.asUint8List();
      // A GIF frame holds 256 colours: the 255 most used (at 5 bits a
      // channel) are kept, the rest go to the nearest of those.
      final out = Uint32List(w * h);
      final used = <int, int>{};
      for (var p = 0; p < w * h; p++) {
        final c =
            0xFF000000 |
            (px[p * 4] & 0xF8) << 16 |
            (px[p * 4 + 1] & 0xF8) << 8 |
            (px[p * 4 + 2] & 0xF8);
        out[p] = c;
        used[c] = (used[c] ?? 0) + 1;
      }
      final byUse = used.keys.toList()
        ..sort((a, b) => used[b]!.compareTo(used[a]!));
      final kept = byUse.take(255).toList();
      final near = <int, int>{for (final c in kept) c: c};
      for (var p = 0; p < w * h; p++) {
        final c = out[p];
        out[p] = near[c] ??= () {
          var best = kept.first, bestD = 1 << 30;
          for (final k in kept) {
            final dr = (c >> 16 & 255) - (k >> 16 & 255);
            final dg = (c >> 8 & 255) - (k >> 8 & 255);
            final db = (c & 255) - (k & 255);
            final d = dr * dr + dg * dg + db * db;
            if (d < bestD) {
              bestD = d;
              best = k;
            }
          }
          return best;
        }();
      }
      sprite.frames.add(Frame([out], durationMs: _ms));
      img.dispose();
      for (final i in keep) {
        i.dispose();
      }
    }
    Directory(_out).createSync(recursive: true);
    File('$_out/$_name.gif').writeAsBytesSync(spriteToGif(sprite));
    // ignore: avoid_print
    print('-> $_out/$_name.gif');
  }, timeout: const Timeout(Duration(minutes: 30)));
}
