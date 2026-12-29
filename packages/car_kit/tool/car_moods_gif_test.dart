// Car mood GIFs (an experiment, to find the feel): a car acting a mood
// with nothing but what a car has: its body on its springs, its wheels,
// its lamps, its doors and lids, its exhaust.
//   happy.gif, attack.gif, hurt.gif, poisoned.gif, asleep.gif,
//   knocked_out.gif   one car each, 480 x 360, 20 frames a second, looping
//   strip_<mood>.png  every few frames side by side, to read the acting
//
// What is only here, not in the cars:
// - the body moving on its springs: the car's pieces that are not wheels
//   are put under one node, raised, pitched and rolled; each wheel stays
//   on the ground until the body has risen past its travel, then hangs
//   from it. How deep each wheel goes into its arch is checked against
//   car_kit's wheelRoom and printed;
// - each front wheel turned on its own (toe in, toe out);
// - the whole car tipped over as one piece (the knock-out);
// - the ground shadow, the lamps' glow (a soft disc over each lit lamp
//   that faces the camera) and the sleeper's bubble, all drawn flat;
// - the smoke, sparks, bubbles and stars are vfx_kit's flipbooks, drawn
//   as cards at their place in the scene.
// The light baked into the car's colours is not baked again as the body
// moves (it is right for a car standing level).
//
// Run: flutter test tool/car_moods_gif_test.dart
//        --enable-impeller --enable-flutter-gpu --dart-define=OUT=<dir>
//      (ACTS=happy,asleep to choose; STRIPS=<dir> for the strips;
//      BODY=<body id>: on that body instead of the act's own.)
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:car_kit/car_kit.dart';
import 'package:car_kit/src/acts/act_show.dart';
import 'package:car_kit/src/acts/acts.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:skid_kit/skid_kit.dart' as skid;
import 'package:vfx_kit/vfx_kit.dart' as vfx;

part 'car_moods_glass.dart';

const _out = String.fromEnvironment('OUT', defaultValue: '.');
const _strips = String.fromEnvironment('STRIPS', defaultValue: '');
const _acts = String.fromEnvironment('ACTS', defaultValue: '');
const _onBody = String.fromEnvironment('BODY');
const _fps = actRate;
const _w = 480, _h = 360;
const _floor = 0xFF7E7C8A, _line = 0xFF6E6C7A;
const _key = 0xFFFF00FF;
const _look = RenderOptions(lowRes: 0, wobble: false, fog: false);
const _fov = 14.0;

// ---------------------------------------------------------------- timing

// ------------------------------------------------------------------- rig

Mesh _flat(List<(double, double)> pts, {double y = 0}) {
  // A fan round the middle of [pts] (x, z), facing up.
  final n = pts.length;
  final pos = Float32List((n + 1) * 3), nor = Float32List((n + 1) * 3);
  final ix = Uint32List(n * 3);
  var mx = 0.0, mz = 0.0;
  for (final (x, z) in pts) {
    mx += x / n;
    mz += z / n;
  }
  pos[0] = mx;
  pos[2] = mz;
  for (var i = 0; i <= n; i++) {
    nor[i * 3 + 1] = 1;
    pos[i * 3 + 1] = y;
  }
  for (var i = 0; i < n; i++) {
    pos[(i + 1) * 3] = pts[i].$1;
    pos[(i + 1) * 3 + 2] = pts[i].$2;
    ix[i * 3] = 0;
    ix[i * 3 + 1] = 1 + (i + 1) % n;
    ix[i * 3 + 2] = 1 + i;
  }
  return Mesh(
    positions: pos,
    normals: nor,
    uvs: Float32List((n + 1) * 2),
    indices: ix,
  );
}

/// [v] turned by [q], the way a node with that rotation turns its
/// children.
Vector3 _turn(Quaternion q, Vector3 v) => q.asRotationMatrix().transformed(v);

int _mix(int a, int b, double k) {
  int ch(int s) =>
      (((a >> s) & 0xFF) + (((b >> s) & 0xFF) - ((a >> s) & 0xFF)) * k).round();
  return 0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0);
}

/// The kit's rig, with a shadow on the ground under it.
class Rig extends ActRig {
  Rig(super.car) {
    // The shadow on the ground under it.
    List<(double, double)> blob(double k) => [
      for (var i = 0; i < 28; i++)
        () {
          final a = i / 28 * 2 * math.pi;
          final c = math.cos(a), s = math.sin(a);
          double sq(double v) => v.sign * math.pow(v.abs(), 0.55);
          return (
            sq(c) * car.model.body.length / 2 * 1.0 * k,
            sq(s) * car.model.body.width / 2 * 1.04 * k,
          );
        }(),
    ];
    for (final (i, k) in [1.1, 0.98, 0.84].indexed) {
      shadow.add(
        Node(
          name: 'shadow.$i',
          mesh: _flat(blob(k), y: 0.002 + i * 0.001),
          material: Surface(
            color: _mix(_floor, 0xFF1C1C26, 0.28 + i * 0.2),
            lit: false,
            fogged: false,
            doubleSided: true,
          ),
          layer: -1,
        ),
      );
    }
  }
  final shadow = Node(name: 'shadow');

  @override
  void apply(Pose p) {
    super.apply(p);
    shadow
      ..position = where
      ..rotation = turned;
    final body = car.model.body;
    final si = math.sin(p.tip).abs(), co = math.cos(p.tip).abs();
    final high = math.max(0.0, (p.front + p.rear) / 2) + p.y;
    final double small = 1 - math.min(0.2, high * 0.3);
    shadow.scale = Vector3(
      small,
      1,
      small * (body.width * co + body.height * si) / body.width,
    );
  }
}

final _all = carActs;

// --------------------------------------------------------------- drawing

final _renderer = GpuRenderer();

Node _ground() {
  final n = Node(name: 'ground');
  n.add(
    Node(
      name: 'floor',
      mesh: planeMesh(60, 60, split: 30),
      material: Surface(color: _floor, lit: false, fogged: false),
      layer: -3,
    ),
  );
  // Seams a metre and a half apart: the car's travel reads against them.
  final seam = Surface(
    color: _line,
    lit: false,
    fogged: false,
    doubleSided: true,
  );
  for (var i = -8; i <= 8; i++) {
    final a = i * 1.5 + 0.75;
    for (final across in [false, true]) {
      const half = 0.012, far = 14.0;
      n.add(
        Node(
          name: 'seam',
          mesh: _flat([
            across ? (-far, a - half) : (a - half, -far),
            across ? (far, a - half) : (a + half, -far),
            across ? (far, a + half) : (a + half, far),
            across ? (-far, a + half) : (a - half, far),
          ], y: 0.001),
          material: seam,
          layer: -2,
        ),
      );
    }
  }
  return n;
}

final _groundNode = _ground();

Future<Uint8List> _shot(
  List<Node> nodes,
  Camera cam, {
  int sky = _floor,
}) async {
  final scene = Scene(
    sky: sky,
    fogNear: 150,
    fogFar: 200,
    ambient: 0xFF9098A0,
    sunDirection: Vector3(-0.5, -1, -0.45),
  );
  for (final n in nodes) {
    scene.root.add(n);
  }
  final image = await _renderer.renderImage(
    scene,
    cam,
    _look,
    width: _w,
    height: _h,
  );
  scene.root.children.clear();
  return (await image.toByteData())!.buffer.asUint8List();
}

final _cards = <(String, int), ui.Image>{};
final _books = <String, List<vfx.FxImage>>{};

/// Frame [k] of [fx] as a picture (premultiplied, as the canvas wants).
Future<ui.Image> _card(vfx.VfxEffect fx, int k) async {
  if (_cards[(fx.name, k)] case final c?) return c;
  final f = (_books[fx.name] ??= vfx.renderFrames(fx, size: 96, room: true))[k];
  final px = Uint32List(f.width * f.height);
  for (var i = 0; i < px.length; i++) {
    final a = f.rgba[i * 4 + 3];
    int pm(int c) => (c * a + 127) ~/ 255;
    px[i] =
        a << 24 |
        pm(f.rgba[i * 4]) << 16 |
        pm(f.rgba[i * 4 + 1]) << 8 |
        pm(f.rgba[i * 4 + 2]);
  }
  return _cards[(fx.name, k)] = await imageFromArgb(px, f.width, f.height);
}

final _emotes = <(String, int), ui.Image>{};

/// The emote [name], as far up as [k] (0..1) says.
Future<ui.Image> _emote(String name, double k) async {
  final frame = k > 0.9
      ? 3
      : k > 0.55
      ? 1
      : 0;
  if (_emotes[(name, frame)] case final c?) return c;
  const n = vfx.emoteSize;
  final sheet = vfx.emoteSheet(vfx.emoteSprite(name));
  final px = Uint32List(n * n);
  for (var y = 0; y < n; y++) {
    for (var x = 0; x < n; x++) {
      final i = (y * sheet.width + frame * n + x) * 4, a = sheet.rgba[i + 3];
      int pm(int c) => (c * a + 127) ~/ 255;
      px[y * n + x] =
          a << 24 |
          pm(sheet.rgba[i]) << 16 |
          pm(sheet.rgba[i + 1]) << 8 |
          pm(sheet.rgba[i + 2]);
    }
  }
  return _emotes[(name, frame)] = await imageFromArgb(px, n, n);
}

Future<ui.Image> _toImage(Uint8List rgba) async {
  final px = Uint32List(_w * _h);
  for (var i = 0; i < px.length; i++) {
    final a = rgba[i * 4 + 3];
    int pm(int c) => (c * a + 127) ~/ 255;
    px[i] =
        a << 24 |
        pm(rgba[i * 4]) << 16 |
        pm(rgba[i * 4 + 1]) << 8 |
        pm(rgba[i * 4 + 2]);
  }
  return imageFromArgb(px, _w, _h);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await GpuRenderer.prepare();
    Directory(_out).createSync(recursive: true);
    if (_strips.isNotEmpty) Directory(_strips).createSync(recursive: true);
  });

  test('car mood GIFs', () async {
    final want = _acts.isEmpty ? null : _acts.split(',');
    final rigs = <String, Rig>{};
    for (final act in _all) {
      if (want != null && !want.contains(act.name)) continue;
      final body = _onBody.isEmpty ? act.body : _onBody;
      final file = _onBody.isEmpty ? act.name : '${act.name}_$body';
      final rig = rigs['$body ${act.parts}'] ??= Rig(
        await instantiateCar(
          buildCarModel(
            CarKit.repair(
              CarDesign(
                name: body,
                parts: {'body': body, ...act.parts},
                colors: {'paint': act.paint},
              ),
            ),
          ),
        ),
      );
      rig.stance.spare = double.infinity;
      final b = rig.car.model.body;
      final cam = CarShot(
        act.target ?? Vector3(0, b.height * 0.5 + 0.02, 0),
        act.span,
        act.pitch,
        act.yaw,
      ).camera(fov: _fov);
      final view = ActView(cam, _w.toDouble(), _h.toDouble());
      final project = view.project;

      final frames = (act.seconds * _fps).round();
      final loops = act.dissolve == 0;
      Pose poseAt(double t) {
        final p = Pose();
        act.pose(p, t, rig.stance);
        return p;
      }

      // Where each effect starts: the car's point as it is then.
      final starts = <Fx, Vector3>{};
      for (final f in act.fx) {
        rig.apply(poseAt(f.at));
        starts[f] = rig.at(f.on, f.off);
      }
      final pictures = <Uint8List>[];
      for (var k = 0; k < frames; k++) {
        final t = k / _fps;
        final pose = poseAt(t);
        rig.apply(pose);
        final base = await _shot([
          _groundNode,
          if (pose.marks > 0)
            await _marks(rig, poseAt, pose.marksFrom, t, pose.marks),
          rig.shadow,
          rig.stage,
        ], cam);
        // The cards showing now, far ones first.
        final showing = <(Fx, ui.Image, Vector3)>[];
        for (final f in act.fx) {
          var age = t - f.at;
          // (One with an end has gone out by the time the act comes round.)
          if (loops && age < 0 && f.until.isInfinite) age += act.seconds;
          if (age < 0 || t > f.until) continue;
          final n = (age * f.fx.fps * f.rate).floor();
          if (!f.fx.loop && n >= f.fx.frames) continue;
          final at = f.stay
              ? rig.at(f.on, f.off)
              : starts[f]! + (f.drift ?? Vector3.zero()) * age;
          showing.add((f, await _card(f.fx, n % f.fx.frames), at));
        }
        showing.sort((a, b) => project(b.$3).$3.compareTo(project(a.$3).$3));
        ui.Image? mask;
        // (Hidden by the car: what lies on the ground, wherever the car is
        // over it, and what stands on the ground beyond it.)
        bool hidden((Fx, ui.Image, Vector3) s) {
          final f = s.$1;
          if (f.behind || f.fx.flat) return true;
          final off = f.off;
          return f.on == 'ground' &&
              f.stay &&
              off != null &&
              off.x * off.x + off.z * off.z > 1 &&
              project(s.$3).$3 > project(rig.at('ground')).$3;
        }

        if (showing.any(hidden) || pose.grey > 0 || pose.tintK > 0) {
          // (The car alone on a colour no car has: where it is, it hides
          // what is behind it.)
          final alone = await _shot([rig.stage], cam, sky: _key);
          final m = Uint8List(alone.length);
          for (var i = 0; i < alone.length; i += 4) {
            final isKey =
                alone[i] > 240 && alone[i + 1] < 16 && alone[i + 2] > 240;
            m[i + 3] = isKey ? 0 : 255;
          }
          mask = await _toImage(m);
          // (Its colour: drained, then laid over.)
          for (var i = 0; i < m.length; i += 4) {
            if (m[i + 3] == 0) continue;
            final l = 0.3 * base[i] + 0.59 * base[i + 1] + 0.11 * base[i + 2];
            for (final (c, shift) in const [(0, 16), (1, 8), (2, 0)]) {
              final v = base[i + c] + (l - base[i + c]) * pose.grey;
              final over = ((pose.tint >> shift) & 0xFF) * (0.45 + l / 340);
              base[i + c] = (v + (over - v) * pose.tintK).round().clamp(0, 255);
            }
          }
        }
        final rec = ui.PictureRecorder();
        final canvas = ui.Canvas(rec);
        final whole = ui.Rect.fromLTWH(0, 0, _w.toDouble(), _h.toDouble());
        canvas.drawImage(await _toImage(base), ui.Offset.zero, ui.Paint());
        void draw((Fx, ui.Image, Vector3) s) =>
            drawActEffect(canvas, view, rig, s.$1, s.$2, s.$3);

        if (mask != null) {
          canvas.saveLayer(whole, ui.Paint());
          showing.where(hidden).forEach(draw);
          canvas.drawImage(
            mask,
            ui.Offset.zero,
            ui.Paint()..blendMode = ui.BlendMode.dstOut,
          );
          canvas.restore();
        }
        // What is behind its glass, and what is on it.
        if (showing.any((s) => s.$1.inside)) {
          _inside(canvas, await rig.glassMask(cam), () {
            showing.where((s) => s.$1.inside).forEach(draw);
          });
        }
        if (pose.wash case final a?) {
          final n = ((a - washerWets) * vfx.washerDrops.fps).floor();
          final drops = n < 0 || n >= vfx.washerDrops.frames
              ? null
              : await _card(vfx.washerDrops, n);
          _inside(canvas, await rig.glassMask(cam, screenOnly: true), () {
            if (drops != null) drawWater(canvas, view, rig, drops, a);
          });
          drawJets(canvas, view, rig, a);
        }
        showing.where((s) => !hidden(s) && !s.$1.inside).forEach(draw);
        drawLampGlow(canvas, view, rig, pose);
        drawBubble(canvas, view, rig, pose, t);
        drawStrands(canvas, view, rig, pose);
        if (pose.emote != null && pose.emoteK > 0.05) {
          final card = await _emote(pose.emote!, pose.emoteK);
          final (ex, ey, _) = project(rig.at('roof', Vector3(0, 0.12, 0)));
          const side = 96.0, n = vfx.emoteSize;
          final left = ex - vfx.emoteAnchorX * side / n;
          final top = math.max(2.0, ey - vfx.emoteAnchorY * side / n);
          canvas.drawImageRect(
            card,
            const ui.Rect.fromLTWH(0, 0, 24, 24),
            ui.Rect.fromLTWH(
              left.roundToDouble(),
              top.roundToDouble(),
              side,
              side,
            ),
            ui.Paint()..filterQuality = ui.FilterQuality.none,
          );
        }
        if (pose.flash > 0) {
          canvas.drawRect(
            whole,
            ui.Paint()
              ..color = ui.Color.fromARGB(
                (pose.flash.clamp(0.0, 1.0) * 255).round(),
                255,
                255,
                255,
              ),
          );
        }
        final frame = await rec.endRecording().toImage(_w, _h);
        pictures.add((await frame.toByteData())!.buffer.asUint8List());
      }
      // An act that does not end where it began fades into its start.
      for (var i = 0; i < act.dissolve; i++) {
        final k = (i + 1) / (act.dissolve + 1);
        final a = pictures[frames - act.dissolve + i], z = pictures.first;
        for (var j = 0; j < a.length; j++) {
          a[j] = (a[j] + (z[j] - a[j]) * k).round();
        }
      }
      img.Image? anim;
      for (final px in pictures) {
        final im = img.Image.fromBytes(
          width: _w,
          height: _h,
          bytes: px.buffer,
          numChannels: 4,
        )..frameDuration = (1000 / _fps).round();
        if (anim == null) {
          anim = im;
        } else {
          anim.addFrame(im);
        }
      }
      final gif = img.encodeGif(
        anim!,
        // (Every pixel looked at: a small thing keeps its own colour.)
        samplingFactor: 1,
        dither: img.DitherKernel.none,
      );
      File('$_out/$file.gif').writeAsBytesSync(gif);
      // ignore: avoid_print
      print(
        'wrote $_out/$file.gif (${gif.length ~/ 1024} KB, $frames '
        'frames; ${b.label}: arch room ${rig.room.toStringAsFixed(3)} m, '
        'least to spare ${rig.stance.spare.toStringAsFixed(3)} m)',
      );
      if (_strips.isNotEmpty) {
        // Every [step]th frame, half size, in rows of eight.
        final step = math.max(1, (frames / 32).ceil());
        final picks = [for (var k = 0; k < frames; k += step) k];
        const cols = 8;
        final sw = _w ~/ 2, sh = _h ~/ 2;
        final sheet = img.Image(
          width: sw * cols,
          height: sh * (picks.length / cols).ceil(),
        );
        for (final (i, k) in picks.indexed) {
          final small = img.copyResize(
            img.Image.fromBytes(
              width: _w,
              height: _h,
              bytes: pictures[k].buffer,
              numChannels: 4,
            ),
            width: sw,
            height: sh,
            interpolation: img.Interpolation.average,
          );
          img.compositeImage(
            sheet,
            small,
            dstX: (i % cols) * sw,
            dstY: (i ~/ cols) * sh,
          );
        }
        File('$_strips/strip_$file.png').writeAsBytesSync(img.encodePng(sheet));
      }
    }
  }, timeout: const Timeout(Duration(minutes: 60)));
}
