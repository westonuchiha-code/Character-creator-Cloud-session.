// Effects in action: short GIFs of characters playing moves with the
// vfx_kit flipbooks laid over them as camera-facing billboards, placed
// and timed by the clips' cues (a vape spell's exhale from the mouth, a
// limit break's hits), a second character opposite taking the blows.
//
//   cd apps/character_creator && flutter test tool/showcase_gif_test.dart
//     --dart-define=OUT=C:/some/dir --dart-define=ONLY=vape_fire
//
// Options (--dart-define=...):
//   OUT=dir      where the GIFs go (frames go in OUT/frames)
//   ONLY=name    one GIF (vape_fire, vape_lightning, vape_heal,
//                limit_sword, status, emote); default all
//   FPS=15       frames a second
// Needs ffmpeg on the PATH.
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:character_creator/src/moves/gear_moves.dart';
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/moves_limit.dart' show limitEvents;
import 'package:character_creator/src/moves/moves_vape.dart'
    show cuePoint, vapeEvents;
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vfx_kit/vfx_kit.dart';

const _out = String.fromEnvironment('OUT', defaultValue: 'build/showcase');
const _only = String.fromEnvironment('ONLY');
const _fps = int.fromEnvironment('FPS', defaultValue: 15);
const _w = 960, _h = 640;
const _bg = 0xFF2A2E35;
const _fov = 26.0;

final _r = Renderer();

final _effects = <String, VfxEffect>{
  for (final fx in [
    healSparkles,
    ...castEffects,
    ...elementEffects,
    ...spellEffects,
    ...statusEffects,
    ...batch3Effects,
    ...batch3Spells,
    ...smokeEffects,
  ])
    fx.name: fx,
};

/// Each effect's frames, made into images once.
final _frames = <String, List<ui.Image>>{};

Future<ui.Image> _image(int w, int h, Uint8List straight) async {
  final p = Uint8List.fromList(straight);
  for (var i = 0; i < p.length; i += 4) {
    final a = p[i + 3];
    p[i] = p[i] * a ~/ 255;
    p[i + 1] = p[i + 1] * a ~/ 255;
    p[i + 2] = p[i + 2] * a ~/ 255;
  }
  final buf = await ui.ImmutableBuffer.fromUint8List(p);
  final desc = ui.ImageDescriptor.raw(
    buf,
    width: w,
    height: h,
    pixelFormat: ui.PixelFormat.rgba8888,
  );
  final codec = await desc.instantiateCodec();
  final f = await codec.getNextFrame();
  return f.image;
}

Future<List<ui.Image>> _flipbook(VfxEffect fx) async {
  final have = _frames[fx.name];
  if (have != null) return have;
  final list = <ui.Image>[
    for (final f in renderFrames(fx, size: 128, room: true))
      await _image(f.width, f.height, f.rgba),
  ];
  return _frames[fx.name] = list;
}

/// A character on the stage.
class _Actor {
  _Actor(this.c, this.rig, this.carried);
  final FacetCharacter c;
  final Character rig;
  final List<Weapon> carried;
  Vector3 at = Vector3.zero();
  double facing = 0; // radians about +Y; 0 faces +Z

  dynamic _clip;
  String? _clipOf;

  static Future<_Actor> make(String who, {String? right, String? left}) async {
    final design = facetBaseDesigns.firstWhere((d) => d.name == who);
    final c = await instantiateFacet(
      FacetModel.holding(design.toSpec(), FacetLook.ps1, right: right != null),
    );
    final carried = <Weapon>[
      if (right != null)
        await instantiateWeapon(buildWeaponModel(WeaponDesign(right))!),
      if (left != null)
        await instantiateWeapon(buildWeaponModel(WeaponDesign(left))!),
    ];
    for (final w in carried) {
      attachWeapon(c, w);
    }
    final rig = Character(
      'human',
      c.root,
      c.joints,
      c.rest,
      c.hipsY,
      liftRef: FacetCharacter.liftRef,
    );
    return _Actor(c, rig, carried);
  }

  /// Plays [m] at [t] (a loop wraps).
  void pose(Move m, double t) {
    if (_clipOf != '${m.id}@${identityHashCode(m)}') {
      _clip = buildClip(m, rig);
      _clipOf = '${m.id}@${identityHashCode(m)}';
    }
    restPose(rig);
    final d = m.duration;
    _clip!.apply(m.loop ? t % d : t.clamp(0.0, d - 1e-3));
    c.root
      ..position = at
      ..rotation = Quaternion.axisAngle(Vector3(0, 1, 0), facing);
    c.animate(0);
  }

  Map<Node, Matrix4> worlds() {
    final w = <Node, Matrix4>{};
    c.root.visit(Matrix4.identity(), (n, m) => w[n] = m.clone());
    return w;
  }

  Vector3 joint(String name) => worlds()[c.joints[name]!]!.getTranslation();

  /// The cue points on the head joint, measured on the figure (as the clip
  /// cues say: moves_vape.dart's cuePoint), read once at rest.
  late final Map<String, Vector3> _cues = () {
    final keep = {
      for (final e in c.joints.entries) e.key: e.value.rotation.clone(),
    };
    final out = {
      for (final at in ['mouth', 'castPoint']) at: cuePoint(at, rig)!,
    };
    for (final e in keep.entries) {
      c.joints[e.key]!.rotation = e.value;
    }
    return out;
  }();

  /// The lips: where the wand's mouthpiece meets them.
  Vector3 mouth() =>
      worlds()[c.joints['head']!]!.transform3(_cues['mouth']!.clone());

  /// The cast point: ahead of the lips.
  Vector3 castPoint() =>
      worlds()[c.joints['head']!]!.transform3(_cues['castPoint']!.clone());

  /// A direction in the character's own axes, in the world.
  Vector3 toWorld(List<double> d) => Quaternion.axisAngle(
    Vector3(0, 1, 0),
    facing,
  ).rotated(Vector3(d[0], d[1], d[2]));

  double get height => c.model.spec.height;

  /// The body point an effect's `anchor` names (its pivot goes here).
  Vector3 anchor(String name) => switch (name) {
    'mouth' => mouth(),
    'castPoint' => castPoint(),
    'feet' => at.clone(),
    'hips' => joint('hips'),
    'chest' => joint('chest'),
    'head' => joint('head') + Vector3(0, height * 0.12, 0),
    'hand' => joint('handR'),
    _ => throw ArgumentError(name),
  };

  void dispose() {
    for (final w in carried) {
      w.dispose();
    }
    c.dispose();
  }
}

/// An effect playing: from [t0], at a world point, optionally aimed.
class _Fx {
  _Fx(this.fx, this.t0, this.where, {this.aim, this.scale = 1});
  final VfxEffect fx;
  final double t0, scale;
  final Vector3 Function() where;
  final Vector3 Function()? aim;
}

/// An emote bubble popping in over a head from [t0] to [t1].
class _Emote {
  _Emote(this.name, this.t0, this.t1, this.where);
  final String name;
  final double t0, t1;
  final Vector3 Function() where;
}

class _Cam {
  _Cam(Vector3 target, double spanV, double yaw, {double pitch = -0.1})
    : cam = Camera(yaw: yaw, pitch: pitch, fov: _fov) {
    cam.position =
        target - cam.forward * (spanV / 2 / math.tan(_fov / 2 * math.pi / 180));
  }
  final Camera cam;

  double get _f => (_h / 2) / math.tan(_fov * math.pi / 360);

  /// Screen point and pixels per metre there (null behind the camera).
  (ui.Offset, double)? project(Vector3 p) {
    final v = cam.view.transform3(p.clone());
    if (v.z > -0.05) return null;
    final k = _f / -v.z;
    return (ui.Offset(_w / 2 + v.x * k, _h / 2 - v.y * k), k);
  }
}

Mesh _disc(double r, [int n = 36]) {
  final b = MeshBuilder();
  final c = b.vertex(0, 0, 0, 0, 1, 0, 0, 0);
  for (var i = 0; i <= n; i++) {
    final a = 2 * math.pi * i / n;
    b.vertex(math.cos(a) * r, 0, -math.sin(a) * r, 0, 1, 0, 0, 0);
  }
  for (var i = 0; i < n; i++) {
    b.triangle(c, c + 2 + i, c + 1 + i);
  }
  return b.build();
}

Future<void> _drawFx(ui.Canvas canvas, _Cam cam, _Fx e, double t) async {
  final fx = e.fx;
  final local = t - e.t0;
  if (local < 0) return;
  var i = (local * fx.fps).floor();
  if (fx.loop) {
    i %= fx.frames;
  } else if (i >= fx.frames) {
    return;
  }
  final frames = await _flipbook(fx);
  final img = frames[i];
  final at = e.where();
  final p = cam.project(at);
  if (p == null) return;
  final (o, k) = p;
  final size = fx.frameMetres * e.scale * k;
  var angle = 0.0;
  if (e.aim != null && fx.aimDegrees != null) {
    final q = cam.project(at + e.aim!().normalized() * 0.5);
    if (q != null) {
      final d = q.$1 - o;
      // Screen y is down: counter-clockwise up is -dy.
      final want = math.atan2(-d.dy, d.dx) * 180 / math.pi;
      angle = -(want - fx.aimDegrees!) * math.pi / 180;
      // Facing left: flip the art over rather than turn it upside down.
    }
  }
  canvas.save();
  canvas.translate(o.dx, o.dy);
  var flip = false;
  if (angle.abs() > math.pi / 2 && angle.abs() < 3 * math.pi / 2) {
    flip = true;
    angle = angle > 0 ? angle - math.pi : angle + math.pi;
  }
  canvas.rotate(angle);
  if (flip) canvas.scale(-1, 1);
  final dst = ui.Rect.fromLTWH(
    -fx.framePivotX * size,
    -fx.framePivotY * size,
    size,
    size,
  );
  canvas.drawImageRect(
    img,
    ui.Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
    dst,
    ui.Paint()
      ..filterQuality = ui.FilterQuality.none
      ..blendMode = fx.blend == BlendMode.additive
          ? ui.BlendMode.plus
          : ui.BlendMode.srcOver,
  );
  canvas.restore();
}

final _emoteImgs = <String, (ui.Image, List<int>)>{};

Future<void> _drawEmote(ui.Canvas canvas, _Cam cam, _Emote e, double t) async {
  if (t < e.t0 || t >= e.t1) return;
  var have = _emoteImgs[e.name];
  if (have == null) {
    final s = emoteSprite(e.name);
    final sheet = emoteSheet(s);
    have = (
      await _image(sheet.width, sheet.height, sheet.rgba),
      [for (final f in s.frames) f.durationMs],
    );
    _emoteImgs[e.name] = have;
  }
  final (img, ms) = have;
  var left = (t - e.t0) * 1000;
  var i = 0;
  while (i < ms.length - 1 && left >= ms[i]) {
    left -= ms[i];
    i++;
  }
  final p = cam.project(e.where());
  if (p == null) return;
  final (o, k) = p;
  // 24 px bubble about 0.45 m across.
  final px = 0.45 * k / emoteSize;
  canvas.drawImageRect(
    img,
    ui.Rect.fromLTWH(i * emoteSize + 0.0, 0, emoteSize + 0.0, emoteSize + 0.0),
    ui.Rect.fromLTWH(
      o.dx - emoteAnchorX * px,
      o.dy - emoteAnchorY * px,
      emoteSize * px,
      emoteSize * px,
    ),
    ui.Paint()..filterQuality = ui.FilterQuality.none,
  );
}

/// Renders [seconds] of a scene to [name].gif: [step] poses everyone at
/// t, then the effects and emotes go over the picture.
Future<void> _gif(
  String name,
  double seconds,
  List<_Actor> actors,
  _Cam Function() camera,
  void Function(double t) step, {
  List<_Fx> fx = const [],
  List<_Emote> emotes = const [],
}) async {
  if (_only.isNotEmpty && _only != name) return;
  final dir = Directory('$_out/frames/$name');
  if (dir.existsSync()) dir.deleteSync(recursive: true);
  dir.createSync(recursive: true);
  final n = (seconds * _fps).round();
  for (var f = 0; f < n; f++) {
    final t = f / _fps;
    step(t);
    final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90)
      ..root.add(
        Node(
          mesh: _disc(3.2),
          material: Surface(color: 0xFF4A505C, lit: false),
          position: Vector3(0, -0.003, 0),
          layer: -1,
        ),
      );
    for (final a in actors) {
      scene.root.add(a.c.root);
    }
    final cam = camera();
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    _r.paint(
      canvas,
      const ui.Size(_w + 0.0, _h + 0.0),
      scene,
      cam.cam,
      FacetLook.ps1.render.copyWith(fog: false),
    );
    for (final e in fx) {
      await _drawFx(canvas, cam, e, t);
    }
    for (final e in emotes) {
      await _drawEmote(canvas, cam, e, t);
    }
    final pic = rec.endRecording();
    final img = await pic.toImage(_w, _h);
    pic.dispose();
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    img.dispose();
    File('${dir.path}/f${f.toString().padLeft(4, '0')}.png')
        .writeAsBytesSync(png!.buffer.asUint8List());
    for (final a in actors) {
      scene.root.children.remove(a.c.root);
    }
    _r.clearCache();
  }
  final gif = '$_out/$name.gif';
  final res = Process.runSync('ffmpeg', [
    '-y',
    '-loglevel',
    'error',
    '-framerate',
    '$_fps',
    '-i',
    '${dir.path}/f%04d.png',
    '-vf',
    'scale=480:-1:flags=lanczos,split[a][b];[a]palettegen=max_colors=128:stats_mode=diff[p];[b][p]paletteuse=dither=bayer:bayer_scale=4:diff_mode=rectangle',
    '-loop',
    '0',
    gif,
  ]);
  if (res.exitCode != 0) throw Exception('ffmpeg: ${res.stderr}');
  // ignore: avoid_print
  print('GIF $gif ${(File(gif).lengthSync() / 1024).round()} KB, $n frames');
}

Move _gear(
  String id, {
  bool sword = false,
  bool shield = false,
  bool vape = false,
}) => gearMove(
  moveById(id)!,
  sword: sword,
  shield: shield,
  loadout: loadoutOf(
    sword: sword,
    shield: shield,
    leftSword: false,
    vape: vape,
  ),
);

/// Caster and target facing each other along X.
void _face(_Actor a, _Actor b, double gap) {
  a
    ..at = Vector3(-gap / 2, 0, 0)
    ..facing = math.pi / 2;
  b
    ..at = Vector3(gap / 2, 0, 0)
    ..facing = -math.pi / 2;
}

_Cam Function() _twoShot(_Actor a, double gap) =>
    () => _Cam(Vector3(0, 0.88, 0), gap * 0.4 + 1.65, 0.32);

/// A vape spell from Bo at Kei: [cast] from the cast point at the exhale,
/// [impact] on Kei at the impact's own `anchor`, as many seconds later as
/// the cast's `travelSeconds`, Kei reacting with [react] (none: Kei keeps
/// idling).
Future<void> _vape(
  String name,
  String move,
  String cast,
  String impact, {
  String? react = 'hurt',
  bool aimAtTarget = true,
}) async {
  if (_only.isNotEmpty && _only != name) return;
  final bo = await _Actor.make('Bo', right: 'steelPen');
  final kei = await _Actor.make('Kei');
  const gap = 2.3;
  _face(bo, kei, gap);
  final m = _gear(move, vape: true);
  final ev = vapeEvents(move)!.first;
  final te = (ev['t'] as num).toDouble();
  final dir = [for (final v in ev['dir'] as List) (v as num).toDouble()];
  final idle = moveById('battleIdle')!;
  final hurt = react == null ? null : moveById(react)!;
  final ti = te + (_effects[cast]!.travelSeconds ?? 0.4);
  final seconds = math.max(m.duration, ti + 1.6) + 0.3;
  Vector3? castAtExhale;
  void step(double t) {
    bo.pose(m, t);
    if (t <= te + 0.01) castAtExhale = bo.castPoint();
    if (hurt != null && t >= ti) {
      kei.pose(hurt, t - ti);
    } else {
      kei.pose(idle, t);
    }
  }

  final ifx = _effects[impact]!;
  await _gif(
    name,
    seconds,
    [bo, kei],
    _twoShot(bo, gap),
    step,
    fx: [
      _Fx(
        _effects[cast]!,
        te,
        () => castAtExhale ?? bo.castPoint(),
        aim: () => aimAtTarget
            ? (kei.at + Vector3(0, kei.height * 0.55, 0)) -
                  (castAtExhale ?? bo.castPoint())
            : bo.toWorld(dir),
      ),
      _Fx(ifx, ti, () => kei.anchor(ifx.anchorName) + Vector3(-0.1, 0, 0)),
    ],
  );
  bo.dispose();
  kei.dispose();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('showcase gifs', () async {
    Directory(_out).createSync(recursive: true);

    // 1-3: vape spells.
    await _vape('vape_fire', 'vapeCast', 'vape_fire_cast', 'vape_fire');
    await _vape(
      'vape_lightning',
      'vapeCastBig',
      'vape_lightning_cast',
      'vape_lightning_big',
    );
    await _vape(
      'vape_heal',
      'vapeHeal',
      'vape_heal_cast',
      'vape_heal',
      react: null,
    );

    // 4: Juno's Overdrive with sword and shield, Kei taking the hits.
    if (_only.isEmpty || _only == 'limit_sword') {
      final juno = await _Actor.make(
        'Juno',
        right: 'shortSword',
        left: 'roundShield',
      );
      final kei = await _Actor.make('Kei');
      const gap = 1.5;
      _face(juno, kei, gap);
      final lo = loadoutOf(
        sword: true,
        shield: true,
        leftSword: false,
        vape: false,
      );
      final m = gearMove(
        moveById('limitOverdrive')!,
        sword: true,
        shield: true,
        loadout: lo,
      );
      final hits = [
        for (final e in limitEvents('limitOverdrive', lo)!)
          if (e['event'] == 'hit') (e['t'] as num).toDouble(),
      ];
      // ignore: avoid_print
      print('overdrive ${m.duration} s, hits $hits');
      final idle = moveById('battleIdle')!;
      final hurt = moveById('hurt')!;
      final hit = moveById('hit')!;
      void step(double t) {
        juno.pose(m, t);
        final last = hits.lastWhere((h) => h <= t, orElse: () => -1);
        if (last < 0) {
          kei.pose(idle, t);
        } else if (last == hits.last) {
          kei.pose(hurt, t - last);
        } else {
          kei.pose(hit, t - last);
        }
      }

      final fx = <_Fx>[
        for (final (i, h) in hits.indexed)
          _Fx(
            _effects[i == hits.length - 1
                ? 'heavy_slash'
                : i % 3 == 2
                ? 'shield_block'
                : 'sword_slash']!,
            h,
            () => kei.anchor('chest') + Vector3(-0.15, 0, 0),
          ),
      ];
      await _gif(
        'limit_sword',
        m.duration + 0.8,
        [juno, kei],
        _twoShot(juno, gap),
        step,
        fx: fx,
      );
      juno.dispose();
      kei.dispose();
    }

    // 5: status loops side by side.
    if (_only.isEmpty || _only == 'status') {
      final a = await _Actor.make('Juno');
      final b = await _Actor.make('Kei');
      final c = await _Actor.make('Bo');
      a.at = Vector3(-1.2, 0, 0);
      c.at = Vector3(1.2, 0, 0);
      final ms = [
        moveById('poisoned')!,
        moveById('dozing')!,
        moveById('stunned')!,
      ];
      final sec = ms.map((m) => m.duration).reduce(math.max).clamp(2.5, 4.0);
      await _gif(
        'status',
        sec,
        [a, b, c],
        () => _Cam(Vector3(0, a.height * 0.6, 0), 2.6, 0.0, pitch: -0.08),
        (t) {
          a.pose(ms[0], t);
          b.pose(ms[1], t);
          c.pose(ms[2], t);
        },
        fx: [
          for (final (who, name) in [
            (a, 'poison_bubbles'),
            (b, 'sleep_zzz'),
            (c, 'stun_stars'),
          ])
            _Fx(
              _effects[name]!,
              0,
              () => who.anchor(_effects[name]!.anchorName),
            ),
        ],
      );
      a.dispose();
      b.dispose();
      c.dispose();
    }

    // 6: "!" on a startled jump back, then "?" looking around.
    if (_only.isEmpty || _only == 'emote') {
      final j = await _Actor.make('Juno');
      j.facing = 0.5;
      final jb = moveById('jumpBack')!;
      final look = moveById('lookAround')!;
      // Where the jump back leaves her: the root takes it after.
      j.pose(jb, 0);
      final h0 = j.c.joints['hips']!.position.clone();
      j.pose(jb, jb.duration);
      final h1 = j.c.joints['hips']!.position.clone();
      final shift = j.toWorld([h1.x - h0.x, 0, h1.z - h0.z]);
      final start = Vector3.zero();
      final tl = jb.duration + 0.3;
      void step(double t) {
        if (t < tl) {
          j.at = start;
          j.pose(t < jb.duration ? jb : jb, t);
        } else {
          j.at = start + shift;
          j.pose(look, t - tl);
        }
      }

      Vector3 over() => j.joint('head') + Vector3(0, j.height * 0.2, 0);
      await _gif(
        'emote',
        tl + 3.0,
        [j],
        () => _Cam(Vector3(0, j.height * 0.6, -0.4), 2.2, -0.2, pitch: -0.08),
        step,
        emotes: [
          _Emote('exclaim', 0.05, jb.duration * 0.9, over),
          _Emote('question', tl + 0.5, tl + 3.0, over),
        ],
      );
      j.dispose();
    }
  }, timeout: const Timeout(Duration(minutes: 30)));
}
