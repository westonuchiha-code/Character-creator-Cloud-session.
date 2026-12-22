// Two more ways to summon with the vape wand, as vertical scenes in the
// summoning clearing (tool/summon_movie_test.dart's), Midnight with the
// skull box calling up the Monster Creator's spider:
//
//   KIND=ground  vapeSummonGround: she bends over and blows the cloud down
//                at the ground; it rolls out as a fog (her clip's second
//                cue: summon_fog where her breath hits) and the spider
//                rises out of it (summon_rise and its reveal).
//   KIND=ring    vapeSummonRing: she pops one fat smoke ring at the spot
//                (summon_ring, her clip's cue); there it opens into a
//                portal (summon_portal) and the spider walks out through
//                it on its own walk (its .glb's 'walk'), shown front first
//                by the portal's reveal (from the front, the walk paced to
//                it: its own length in the reveal's seconds).
//
// Every cue is placed from the exported data: her clip's events (the
// effect, where it starts: cuePoint, the way it is blown) and the effects'
// sidecars (the reveals).
//
//   flutter test tool/summon_kinds_test.dart --enable-impeller \
//     --enable-flutter-gpu --dart-define=OUT=<dir> --dart-define=KIND=ring
//     [--dart-define=SHEET=true] [--dart-define=AT=t1,t2]
//
// Writes summon_<kind>.mp4 (silent, 1080x1920) and summon_<kind>_shots.png.
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:character_creator/src/moves/gear_moves.dart';
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/moves_vape.dart'
    show cuePoint, vapeEvents, vapeTiming;
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_kit/facet.dart' as ck;
import 'package:clip_studio/src/drive.dart' show imageBytes;
import 'package:clip_studio/src/fx_stage.dart';
import 'package:clip_studio/src/render.dart' show encodeVideo;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';
import 'package:path/path.dart' as p;
import 'package:room_kit/room_kit.dart';
import 'package:vfx_kit/vfx_kit.dart' hide BlendMode, Key;

import 'summon_movie_test.dart' show Track, blend, clearing, snap;

const _out = String.fromEnvironment('OUT');
const _kind = String.fromEnvironment('KIND', defaultValue: 'ring');
const _sheetOnly = bool.fromEnvironment('SHEET');
const _at = String.fromEnvironment('AT');
const _crf = int.fromEnvironment('CRF', defaultValue: 24);

const fps = 30, renderW = 540, renderH = 960;
bool get ring => _kind == 'ring';
String get moveId => ring ? 'vapeSummonRing' : 'vapeSummonGround';

/// The summoning spot, and where Midnight stands (facing it; a little
/// further off for the portal, the spider walking out towards her).
final spot = Vector3.zero();
final stand = Vector3(-1.9, 0, 0.8) * (ring ? 1.3 : 1.0);

// --- Timing ------------------------------------------------------------------

const summonAt = 2.0;
double get moveEnd => summonAt + moveById(moveId)!.duration;
double get exhaleAt => summonAt + vapeTiming[moveId]!.exhale;

/// Her clip's cues (as exported): (time, effect, at, dir).
List<Map<String, Object?>> get events => vapeEvents(moveId)!;

/// Ground: the fog (her second cue), then the spider rising out of it.
double get fogAt => summonAt + (events[1]['t'] as num).toDouble();
double get riseAt => fogAt + 1.6;

/// Ring: the portal opens as the ring reaches the spot.
double get portalAt => exhaleAt + 1.1;

/// When the spider is revealed, and when it is whole.
Reveal get reveal => (ring ? summonPortal : summonRise).reveal!;
double get revealAt => (ring ? portalAt : riseAt) + reveal.start;
double get wholeAt => revealAt + reveal.seconds;
double get length => wholeAt + 5.2;

double glow(double t) {
  final from = ring ? portalAt : fogAt;
  if (t < from) return 0;
  final k = t - from;
  if (t < wholeAt) return math.min(1.0, 0.3 + 0.5 * k);
  return math.max(0.45, 1.0 - 0.4 * (t - wholeAt));
}

double ease(double u) => u * u * (3 - 2 * u);
Vector3 mix(Vector3 a, Vector3 b, double u) => a + (b - a) * u;

// --- Midnight -------------------------------------------------------------------

typedef FaceCue = (double, ck.FaceState);

class Summoner {
  Summoner._(this.c, this.rig, this.moves, this.cues);
  final ck.FacetCharacter c;
  final Character rig;
  final Map<String, (Move, AnimationClip)> moves;
  final Map<String, Vector3> cues;
  final facing = math.atan2(spot.x - stand.x, spot.z - stand.z);
  late final track = Track([
    (0, 'battleIdle'),
    (summonAt, moveId),
    (moveEnd, 'battleIdle'),
  ], fade: 0.3);
  final faces = <FaceCue>[];

  static Future<Summoner> make() async {
    const wandDesign = ck.WeaponDesign('skullBox', 'gunmetal');
    final d = ck.castDesigns
        .firstWhere((d) => d.name == 'Midnight')
        .withWeapon(ck.WeaponCarry.rightHand, wandDesign);
    final c = await ck.instantiateFacet(
      ck.FacetModel.holding(
        d.toSpec(),
        ck.FacetLook.ps1,
        right: true,
        rightHand: ck.HandShape.claw,
      ),
    );
    final wand = await ck.instantiateWeapon(ck.buildWeaponModel(wandDesign)!);
    ck.attachWeapon(c, wand);
    final rig = Character(
      'human',
      c.root,
      c.joints,
      c.rest,
      c.hipsY,
      liftRef: ck.FacetCharacter.liftRef,
    );
    final moves = <String, (Move, AnimationClip)>{};
    for (final id in ['battleIdle', moveId]) {
      final m = gearMove(moveById(id)!, loadout: Loadout.vape);
      moves[id] = (m, buildClip(m, rig));
    }
    final cues = {
      for (final at in ['mouth', 'castPoint', 'ground']) at: cuePoint(at, rig)!,
    };
    return Summoner._(c, rig, moves, cues);
  }

  void _apply(String id, double t) {
    final (m, clip) = moves[id]!;
    restPose(rig);
    clip.apply(m.loop ? t % m.duration : t.clamp(0.0, m.duration - 1e-3));
  }

  void pose(double t) {
    final (now, was) = track.at(t);
    if (was == null) {
      _apply(now.$1, now.$2);
    } else {
      _apply(was.$1, was.$2);
      final a = snap(c.joints.values);
      _apply(now.$1, now.$2);
      final b = snap(c.joints.values);
      blend(b, a, was.$3);
    }
    c.root
      ..position = stand.clone()
      ..rotation = Quaternion.axisAngle(Vector3(0, 1, 0), facing);
    c.animate(t);
    final f = faceAt(t);
    if (c.faceState.key != f.key) c.showFace(f);
  }

  ck.FaceState faceAt(double t) {
    ck.FaceState f = ck.FaceState.neutral;
    for (final (at, s) in faces) {
      if (at <= t) f = s;
    }
    return f;
  }

  Map<Node, Matrix4> worlds() {
    final w = <Node, Matrix4>{};
    c.root.visit(Matrix4.identity(), (n, m) => w[n] = m.clone());
    return w;
  }

  Vector3 joint(String name) => worlds()[c.joints[name]!]!.getTranslation();

  /// Where a cue [at] is now (EXPORTS.md, a clip's events): on her head
  /// ('mouth', 'castPoint'), or on the ground before her feet ('ground').
  Vector3 cueAt(String at) {
    if (at == 'ground') {
      return Matrix4.compose(
        stand,
        Quaternion.axisAngle(Vector3(0, 1, 0), facing),
        Vector3.all(1),
      ).transform3(cues['ground']!.clone());
    }
    return worlds()[c.joints['head']!]!.transform3(cues[at]!.clone());
  }

  Vector3 toWorld(List<double> d) => Matrix4.compose(
    Vector3.zero(),
    Quaternion.axisAngle(Vector3(0, 1, 0), facing),
    Vector3.all(1),
  ).transform3(Vector3(d[0], d[1], d[2]));

  Vector3 get forward => toWorld([0, 0, 1]);
}

// --- The spider ------------------------------------------------------------------

class Summoned {
  Summoned._(
    this.m,
    this.walkSpeed,
    this.back,
    this.front,
    this.width,
    this.height,
  );
  final Monster m;

  /// Its walk's own speed (the .glb's rootSpeed), and its length: from
  /// its back to its front (+Z), at rest.
  final double walkSpeed, back, front;

  /// How wide and tall it is (metres, at rest): the portal is played big
  /// enough for it to walk through (its reveal's `doorway`).
  final double width, height;

  /// It faces Midnight.
  final heading = math.atan2(stand.x - spot.x, stand.z - spot.z);

  static Future<Summoned> make() async {
    final base = spiderType.presets.firstWhere(
      (d) => d.name == 'Cobalt Tarantula',
    );
    final d = MonsterKit.repair(
      base.copyWith(
        // (through the portal: about as wide as its ring)
        sizes: {...base.sizes, 'size': ring ? 1.4 : 1.9},
        parts: {...base.parts, 'eyeLook': 'jewel'},
      ),
    );
    final model = buildMonsterModel(d, ck.FacetLook.ps1);
    final m = await instantiateMonster(model, lit: true);
    final (speed, _) = spiderRoot(SpiderSpec(d), 'walk');
    final (lo, hi) = model.bounds;
    return Summoned._(
      m,
      speed ?? 0.6,
      lo[2],
      hi[2],
      hi[0] - lo[0],
      hi[1] - lo[1],
    );
  }

  /// Ring: walking out through the portal at the pace of its reveal (its
  /// length in the reveal's seconds), its front at the ring when the
  /// reveal starts; a little further, then it rears up and bites.
  double get pace => (front - back) / reveal.seconds;
  double get stopAt => wholeAt + 0.25;
  late final track = Track(
    ring
        ? [
            (0, 'walk'),
            (stopAt, 'battleIdle'),
            (stopAt + 0.6, 'victory'),
            (stopAt + 2.6, 'attack'),
            (stopAt + 3.9, 'battleIdle'),
          ]
        : [
            (0, 'idle'),
            (wholeAt + 0.2, 'victory'),
            (wholeAt + 2.2, 'attack'),
            (wholeAt + 3.5, 'battleIdle'),
          ],
    fade: 0.3,
  );

  void _apply(String id, double t) {
    final c = m.clips[id]!;
    // (the walk played at the pace it goes)
    final k = id == 'walk' ? t * pace / walkSpeed : t;
    c.apply(c.loop ? k % c.duration : k.clamp(0.0, c.duration - 1e-3));
  }

  void pose(double t) {
    final (now, was) = track.at(t);
    if (was == null) {
      _apply(now.$1, now.$2);
    } else {
      _apply(was.$1, was.$2);
      final a = snap(m.joints.values);
      _apply(now.$1, now.$2);
      final b = snap(m.joints.values);
      blend(b, a, was.$3);
    }
    final dir = Vector3(math.sin(heading), 0, math.cos(heading));
    final ahead = ring ? pace * (math.min(t, stopAt) - revealAt) - front : 0.0;
    m.root
      ..position = spot + dir * ahead
      ..rotation = Quaternion.axisAngle(Vector3(0, 1, 0), heading);
  }

  Vector3 joint(String name) {
    final w = <Node, Matrix4>{};
    m.root.visit(Matrix4.identity(), (n, x) => w[n] = x.clone());
    return w[m.joints[name]!]!.getTranslation();
  }
}

// --- Cameras ------------------------------------------------------------------------

final _cam = Camera(fov: 45, near: 0.05);

void look(Vector3 from, Vector3 at, {double fov = 45}) {
  final d = at - from;
  _cam
    ..position = from
    ..yaw = math.atan2(-d.x, -d.z)
    ..pitch = math.asin(d.y / d.length)
    ..fov = fov;
}

late Summoner midnight;
late Summoned spider;

/// Where a shot's camera is: from, at, and its field of view.
typedef View = (Vector3, Vector3, {num fov});

/// A shot: when it starts and its camera at a time.
typedef Shot = (double, View Function(double t, double u));

/// The shots that frame the summoned one: her body must not cross them
/// (see [aim]).
final _onSpider = <Object>{};
Shot onSpider(Shot s) {
  _onSpider.add(s.$2);
  return s;
}

List<Shot> shots() {
  Vector3 f() => midnight.forward;
  Vector3 left() => midnight.toWorld([1, 0, 0]);
  final wide = (
    0.0,
    (double t, double u) => (
      mix(Vector3(-4.6, 2.3, 6.2), Vector3(-4.0, 2.0, 5.3), ease(u)),
      Vector3(-0.9, 0.95, 0.2),
      fov: 44,
    ),
  );
  final draw = (
    summonAt + 0.4,
    (double t, double u) {
      final lips = midnight.cueAt('mouth');
      return (
        lips + f() * (0.95 - 0.1 * u) + left() * 0.45 + Vector3(0, 0.02, 0),
        lips + Vector3(0, 0.07, 0),
        fov: 36,
      );
    },
  );
  final spiderClose = onSpider((
    wholeAt + 0.4,
    (double t, double u) {
      final body = spider.joint('body');
      final to = (midnight.joint('hips') - body)..y = 0;
      to.normalize();
      final side = Vector3(to.z, 0, -to.x);
      return (
        body + to * 3.0 + side * (2.0 - 0.6 * u) + Vector3(0, 0.15, 0),
        body + Vector3(0, 0.3, 0),
        fov: 44,
      );
    },
  ));
  final both = (
    wholeAt + 2.4,
    (double t, double u) {
      final mid = (stand + spot) * 0.5;
      final to = (stand - spot)..normalize();
      final side = Vector3(to.z, 0, -to.x);
      return (
        mid + side * 6.4 + Vector3(0, 1.3, 0),
        mid + Vector3(0, 0.8, 0),
        fov: 52,
      );
    },
  );
  if (!ring) {
    return [
      wide,
      draw,
      // Side on, level with her hips: she bends over and blows it down.
      (
        summonAt + 1.45,
        (t, u) {
          final hips = midnight.joint('hips');
          return (
            hips + f() * 0.7 - left() * 2.8 + Vector3(0, 0.25, 0),
            hips + f() * 0.35 + Vector3(0, -0.1, 0),
            fov: 50,
          );
        },
      ),
      // Low and wide: the fog rolls out over the ground.
      (
        fogAt + 0.3,
        (t, u) => (
          mix(Vector3(0.6, 0.35, 5.4), Vector3(0.4, 0.45, 4.6), ease(u)),
          Vector3(-0.7, 0.5, 0),
          fov: 52,
        ),
      ),
      // Low: the spider rises out of it.
      onSpider((
        riseAt,
        (t, u) => (
          mix(Vector3(0.5, 0.4, 4.6), Vector3(0.4, 0.5, 4.0), ease(u)),
          Vector3(0, 0.6, 0),
          fov: 46,
        ),
      )),
      spiderClose,
      both,
    ];
  }
  return [
    wide,
    draw,
    // Side on (her wand side): the ring popped out, drifting at the spot.
    (
      summonAt + 1.4,
      (t, u) {
        final head = midnight.joint('head');
        final mid = mix(head, spot + Vector3(0, 1.2, 0), 0.45);
        return (
          mid - left() * 2.7 + Vector3(0, 0.1, 0),
          mid + Vector3(0, -0.05, 0),
          fov: 48,
        );
      },
    ),
    // Over her shoulder: the ring opens into a portal.
    (
      portalAt + 0.15,
      (t, u) {
        final head = midnight.joint('head');
        return (
          head - f() * (1.3 - 0.2 * u) - left() * 0.55 + Vector3(0, 0.15, 0),
          spot + Vector3(0, 1.0, 0),
          fov: 46,
        );
      },
    ),
    // Low, before the portal on her side: the spider walks out of it.
    onSpider((
      revealAt - 0.3,
      (t, u) {
        final to = (stand - spot)..y = 0;
        to.normalize();
        final side = Vector3(to.z, 0, -to.x);
        return (
          spot + to * (3.0 - 0.3 * u) + side * 3.0 + Vector3(0, 0.7, 0),
          spot + to * 0.5 + Vector3(0, 0.8, 0),
          fov: 50,
        );
      },
    )),
    spiderClose,
    both,
  ];
}

final List<Shot> _shots = shots();

void aim(double t) {
  var k = 0;
  for (var i = 0; i < _shots.length; i++) {
    if (_shots[i].$1 <= t) k = i;
  }
  final start = _shots[k].$1;
  final end = k + 1 < _shots.length ? _shots[k + 1].$1 : length;
  final shot = _shots[k].$2;
  final u = ((t - start) / (end - start)).clamp(0.0, 1.0);
  var (from, at, fov: fov) = shot(t, u);
  if (_onSpider.contains(shot)) {
    from = at + _turn(from - at, _clearTurn(k, start, end, t));
  }
  look(from, at, fov: fov.toDouble());
}

/// [v] turned by [degrees] round the upright.
Vector3 _turn(Vector3 v, double degrees) =>
    Quaternion.axisAngle(Vector3(0, 1, 0), degrees * math.pi / 180).rotated(v);

/// Whether any of her body (her joints, the middles of her limbs, the
/// wand) is in the picture, or just outside it, in front of what the
/// camera at [from] frames at [at]: an arm across the spider. The shot's turn round the subject is chosen so
/// it never is ([_clearTurn]).
bool herInTheWay(Vector3 from, Vector3 at, double fov) {
  final fwd = (at - from)..normalize();
  final right = fwd.cross(Vector3(0, 1, 0))..normalize();
  final up = right.cross(fwd);
  final far = (at - from).length - 0.4;
  final tanV = math.tan(fov * math.pi / 360) * 1.3;
  final tanH = tanV * renderW / renderH;
  final w = midnight.worlds();
  final js = {
    for (final e in midnight.c.joints.entries)
      e.key: w[e.value]!.getTranslation(),
  };
  final pts = [
    ...js.values,
    for (final s in ['L', 'R']) ...[
      for (final (a, b) in [
        ('upperArm', 'lowerArm'),
        ('lowerArm', 'hand'),
        ('upperLeg', 'lowerLeg'),
      ])
        if (js['$a$s'] != null && js['$b$s'] != null)
          (js['$a$s']! + js['$b$s']!) * 0.5,
      // (the wand or the open hand, out past the wrist)
      if (js['hand$s'] != null && js['lowerArm$s'] != null)
        js['hand$s']! + (js['hand$s']! - js['lowerArm$s']!) * 0.6,
    ],
  ];
  for (final p in pts) {
    final v = p - from;
    final z = v.dot(fwd);
    if (z < 0.05 || z > far) continue;
    if ((v.dot(right) / z).abs() < tanH && (v.dot(up) / z).abs() < tanV) {
      return true;
    }
  }
  return false;
}

/// The turn (degrees round the subject) that keeps her body out of shot
/// [k] all the way through it: the smallest that is clear at every tenth
/// of a second (worked out once per shot, then she is posed back at [t]).
double _clearTurn(int k, double start, double end, double t) =>
    _turns[k] ??= () {
      final shot = _shots[k].$2;
      final turns = [
        0.0,
        for (var d = 10.0; d <= 120; d += 10) ...[d, -d],
      ];
      var best = 0.0;
      for (final turn in turns) {
        var clear = true;
        for (var s = start; s < end && clear; s += 0.1) {
          midnight.pose(s);
          spider.pose(s);
          final (from, at, fov: fov) = shot(s, ((s - start) / (end - start)));
          clear = !herInTheWay(at + _turn(from - at, turn), at, fov.toDouble());
        }
        if (clear) {
          best = turn;
          break;
        }
      }
      midnight.pose(t);
      spider.pose(t);
      stdout.writeln(
        'shot $k: turned ${best.toStringAsFixed(0)} degrees to keep her out',
      );
      return best;
    }();
final _turns = <int, double>{};

// --- The frame ------------------------------------------------------------------------

late Scene scene;
late FxStage fxStage;
late Materialiser materialiser;
late PointLight summonLight;
final _renderer = GpuRenderer();

void place(double t) {
  midnight.pose(t);
  spider.pose(t);
  materialiser.at(t);
  summonLight.intensity = 1.6 * glow(t);
  aim(t);
  fxStage.place(_cam, t);
}

Future<Uint8List> frame(int i) async {
  place(i / fps);
  final img = await _renderer.renderImage(
    scene,
    _cam,
    ck.FacetLook.ps1.render.copyWith(lowRes: 480),
    width: renderW,
    height: renderH,
  );
  final px = await imageBytes(img);
  img.dispose();
  return px;
}

Future<ui.Image> _image(Uint8List px) async {
  final buf = await ui.ImmutableBuffer.fromUint8List(px);
  final desc = ui.ImageDescriptor.raw(
    buf,
    width: renderW,
    height: renderH,
    pixelFormat: ui.PixelFormat.rgba8888,
  );
  return (await (await desc.instantiateCodec()).getNextFrame()).image;
}

Future<void> sheet(String file, List<double> times) async {
  const cw = 270, ch = 480, cols = 6;
  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec);
  for (final (k, t) in times.indexed) {
    final img = await _image(await frame((t * fps).round()));
    canvas.drawImageRect(
      img,
      ui.Rect.fromLTWH(0, 0, renderW * 1.0, renderH * 1.0),
      ui.Rect.fromLTWH(
        (k % cols) * cw * 1.0,
        (k ~/ cols) * ch * 1.0,
        cw - 2.0,
        ch - 2.0,
      ),
      ui.Paint()..filterQuality = ui.FilterQuality.medium,
    );
  }
  final rows = (times.length / cols).ceil();
  final out = await rec.endRecording().toImage(cw * cols, ch * rows);
  final png = await out.toByteData(format: ui.ImageByteFormat.png);
  File(file).writeAsBytesSync(png!.buffer.asUint8List());
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('summon: $_kind', () async {
    if (_out.isEmpty) fail('Give --dart-define=OUT=<dir>');
    Directory(_out).createSync(recursive: true);
    await GpuRenderer.prepare();
    final watch = Stopwatch()..start();

    scene = Scene(
      sky: 0xFF241C3A,
      skyHorizon: 0xFFB86A7E,
      ambient: 0xFF6A6280,
      sunDirection: Vector3(0.6, -0.35, 0.7),
      sunColor: 0xFFE8A894,
      fogColor: 0xFF3E2E50,
      fogNear: 12,
      fogFar: 34,
    );
    summonLight = PointLight(
      position: spot + Vector3(0, 1.0, 0),
      color: 0xFFB884FF,
      range: 6,
      intensity: 0,
    );
    scene.lights.add(summonLight);
    final room = await instantiateRoom(buildRoomModel(clearing()));
    scene.root.add(room.root);

    midnight = await Summoner.make();
    midnight.faces.addAll([
      (0.0, ck.FaceState.mood(ck.Mood.determination, 0.35)),
      (summonAt + 0.4, ck.FaceState.mood(ck.Mood.determination, 0.8)),
      (
        exhaleAt - 0.05,
        ck.FaceState.mood(
          ck.Mood.determination,
          0.6,
        ).say(ck.Viseme.o, big: true),
      ),
      (exhaleAt + 0.7, ck.FaceState.mood(ck.Mood.determination, 0.9)),
      (wholeAt + 0.6, ck.FaceState.mood(ck.Mood.smug, 0.8)),
    ]);
    final faces = <ck.FaceState>{
      ck.FaceState.neutral,
      for (final (_, f) in midnight.faces) f,
    };
    await midnight.c.prepareFaces(faces);
    scene.root.add(midnight.c.root);

    spider = await Summoned.make();
    scene.root.add(spider.m.root);
    spider.pose(0);
    materialiser = Materialiser(
      spider.m.root,
      reveal,
      ring ? portalAt : riseAt,
    );

    // The smoke and the summon (tinted a pale violet: the wand's magic),
    // each cue from her clip's events.
    const tint = 0xFFD2BCFF;
    fxStage = FxStage();
    scene.root.add(fxStage.root);
    final byName = {for (final fx in vfxLibrary) fx.name: fx};
    for (final e in events) {
      final fx = byName[e['effect'] as String]!;
      final t0 = summonAt + (e['t'] as num).toDouble();
      final at = e['at'] as String;
      final dir = (e['dir'] as List?)?.cast<num>();
      Vector3? where;
      // (where it starts, as she is at the cue)
      Vector3 start(double t) {
        if (where == null) {
          midnight.pose(t0);
          where = midnight.cueAt(at);
        }
        return where!;
      }

      final book = await FxBook.load(
        fx.withTint(tint),
        size: fx.name == 'summon_fog' ? 384 : 256,
      );
      fxStage.add(
        FxCue(
          book,
          t0,
          start,
          aim: dir == null
              ? null
              : (t) => midnight.toWorld([for (final v in dir) v.toDouble()]),
          // (the ring hands over to the portal at the spot)
          until: fx.name == 'summon_ring' ? portalAt + 0.25 : null,
        ),
      );
    }
    final spotFx = ring ? summonPortal : summonRise;
    stdout.writeln(
      'spider ${spider.width.toStringAsFixed(2)} x '
      '${spider.height.toStringAsFixed(2)} m, the effect played '
      '${spotFx.reveal!.fitScale(spider.width, spider.height).toStringAsFixed(2)}x',
    );
    fxStage.add(
      FxCue(
        await FxBook.load(spotFx.withTint(tint), size: 256),
        ring ? portalAt : riseAt,
        (t) => spot,
        // (big enough for the spider to come through the ring)
        scale: spotFx.reveal!.fitScale(spider.width, spider.height),
      ),
    );

    stdout.writeln('ready in ${watch.elapsedMilliseconds} ms');
    if (_at.isNotEmpty) {
      for (final s in _at.split(',')) {
        final t = double.parse(s);
        final img = await _image(await frame((t * fps).round()));
        final png = await img.toByteData(format: ui.ImageByteFormat.png);
        File(p.join(_out, '${_kind}_at_$s.png'))
            .writeAsBytesSync(png!.buffer.asUint8List());
      }
      return;
    }
    final times = [for (var i = 0; i < 24; i++) 0.6 + (length - 1.0) * i / 23];
    await sheet(p.join(_out, 'summon_${_kind}_shots.png'), times);
    stdout.writeln('sheet in ${watch.elapsedMilliseconds} ms');
    if (_sheetOnly) return;
    await encodeVideo(
      out: p.join(_out, 'summon_$_kind.mp4'),
      count: (length * fps).floor(),
      frame: frame,
      width: renderW,
      height: renderH,
      outWidth: 1080,
      outHeight: 1920,
      fps: fps,
      crf: _crf,
      log: stdout.writeln,
    );
    stdout.writeln('done in ${watch.elapsedMilliseconds} ms');
  }, timeout: const Timeout(Duration(hours: 2)));
}
