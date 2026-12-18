// "The Summoning": a vertical scene. Midnight (a Character Creator cast
// member) stands in a Room Creator clearing at dusk with a vape wand
// (the Weapon Creator's skull box), draws on it and blows a cloud up
// into the air (the Character Creator's vapeSummon move). The cloud pours
// down onto the summoning spot and whirls there, then bursts apart as a
// spider (the Monster Creator's) materialises out of it from the ground
// up, and the spider's own moves bring it to life.
//
// The cloud is vfx_kit's summon family (summon_gather, summon_swirl,
// summon_materialise); the spider appears by summon_materialise's own
// `reveal` (what a game reads from its sidecar), drawn by engine3d's
// Dissolve (lib/src/fx_stage.dart).
//
//   flutter test tool/summon_movie_test.dart --enable-impeller \
//     --enable-flutter-gpu --dart-define=OUT=<dir> \
//     [--dart-define=SHEET=true]  (only the storyboard sheet)
//
// Writes summoning.mp4 (silent, 1080x1920) and summoning_shots.png (the
// storyboard: frames through every shot) to OUT.
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:character_creator/src/moves/gear_moves.dart';
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/moves_vape.dart'
    show cuePoint, vapeTiming;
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

const _out = String.fromEnvironment('OUT');
const _sheetOnly = bool.fromEnvironment('SHEET');
const _at = String.fromEnvironment('AT');
const _crf = int.fromEnvironment('CRF', defaultValue: 24);

const fps = 30, renderW = 540, renderH = 960;
const length = 21.0;

/// The summoning spot, and where Midnight stands (facing it).
final spot = Vector3.zero();
final stand = Vector3(-1.9, 0, 0.8);

// --- Timing ------------------------------------------------------------------

const summonAt = 3.4; // vapeSummon starts
final exhaleAt = summonAt + vapeTiming['vapeSummon']!.exhale;
const cloudAt = 5.35; // the blown cloud, drifting over the spot
const gatherAt = 6.0; // summon_gather
const swirlAt = 9.0; // summon_swirl (loops)
const materialiseAt = 12.4; // summon_materialise (its reveal: the spider)

/// The violet light of the summoning at [t] (0..1).
double glow(double t) {
  if (t < gatherAt) return 0;
  if (t < swirlAt) return 0.6 * (t - gatherAt) / (swirlAt - gatherAt);
  if (t < materialiseAt) return 0.6 + 0.1 * math.sin(t * 5);
  final k = t - materialiseAt;
  if (k < 1.0) return 0.6 + 0.8 * k;
  return math.max(0.45, 1.4 - 0.6 * (k - 1.0));
}

// --- Blending poses ------------------------------------------------------------

typedef Snap = Map<Node, (Quaternion, Vector3)>;

Snap snap(Iterable<Node> joints) => {
  for (final n in joints) n: (n.rotation.clone(), n.position.clone()),
};

void blend(Snap a, Snap b, double w) {
  for (final e in a.entries) {
    final (qa, pa) = e.value;
    final (qb, pb) = b[e.key]!;
    final q = _slerp(qa, qb, w);
    e.key
      ..rotation = q
      ..position = pa + (pb - pa) * w;
  }
}

Quaternion _slerp(Quaternion a, Quaternion b, double t) {
  var bx = b.x, by = b.y, bz = b.z, bw = b.w;
  var d = a.x * bx + a.y * by + a.z * bz + a.w * bw;
  if (d < 0) {
    d = -d;
    bx = -bx;
    by = -by;
    bz = -bz;
    bw = -bw;
  }
  double ka, kb;
  if (d > 0.9995) {
    ka = 1 - t;
    kb = t;
  } else {
    final th = math.acos(d), s = math.sin(th);
    ka = math.sin((1 - t) * th) / s;
    kb = math.sin(t * th) / s;
  }
  return Quaternion(
    a.x * ka + bx * kb,
    a.y * ka + by * kb,
    a.z * ka + bz * kb,
    a.w * ka + bw * kb,
  )..normalize();
}

/// A run of moves on one timeline: each from its start, the one before
/// fading into it over [fade] seconds.
class Track {
  Track(this.items, {this.fade = 0.25});
  final List<(double, String)> items;
  final double fade;

  /// (move, time into it) now, and the one being faded out with its
  /// weight left (null when none).
  ((String, double), (String, double, double)?) at(double t) {
    var i = 0;
    for (var k = 0; k < items.length; k++) {
      if (items[k].$1 <= t) i = k;
    }
    final (s, id) = items[i];
    final now = (id, t - s);
    if (i == 0 || t - s >= fade) return (now, null);
    final (ps, pid) = items[i - 1];
    return (now, (pid, t - ps, 1 - (t - s) / fade));
  }
}

// --- Midnight -------------------------------------------------------------------

typedef FaceCue = (double, ck.FaceState);

class Summoner {
  Summoner._(this.c, this.rig, this.wand, this.moves, this.cues);
  final ck.FacetCharacter c;
  final Character rig;
  final ck.Weapon wand;
  final Map<String, (Move, AnimationClip)> moves;

  /// The cue points on her head joint, measured on her (moves_vape.dart's
  /// cuePoint, as her .glb's events give them): 'mouth', 'castPoint'.
  final Map<String, Vector3> cues;
  final facing = math.atan2(spot.x - stand.x, spot.z - stand.z);
  late final track = Track([
    (0, 'battleIdle'),
    (summonAt, 'vapeSummon'),
    (summonAt + 3.3, 'battleIdle'),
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
    for (final id in ['battleIdle', 'vapeSummon']) {
      final m = gearMove(moveById(id)!, loadout: Loadout.vape);
      moves[id] = (m, buildClip(m, rig));
    }
    final cues = {
      for (final at in ['mouth', 'castPoint']) at: cuePoint(at, rig)!,
    };
    return Summoner._(c, rig, wand, moves, cues);
  }

  void _apply(String id, double t) {
    final (m, clip) = moves[id]!;
    restPose(rig);
    final d = m.duration;
    clip.apply(m.loop ? t % d : t.clamp(0.0, d - 1e-3));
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
    var since = 99.0;
    ck.FaceState was = ck.FaceState.neutral;
    for (final (at, s) in faces) {
      if (at <= t) {
        was = f;
        f = s;
        since = t - at;
      }
    }
    if (since < 0.2) return was.lerp(f, (since / 0.2 * 4).floor() / 4);
    return f;
  }

  Set<ck.FaceState> allFaces() {
    final out = <ck.FaceState>{ck.FaceState.neutral};
    var was = ck.FaceState.neutral;
    for (final (_, f) in faces) {
      for (var s = 0; s <= 4; s++) {
        out.add(was.lerp(f, s / 4));
      }
      was = f;
    }
    return out;
  }

  Map<Node, Matrix4> worlds() {
    final w = <Node, Matrix4>{};
    c.root.visit(Matrix4.identity(), (n, m) => w[n] = m.clone());
    return w;
  }

  Vector3 joint(String name) => worlds()[c.joints[name]!]!.getTranslation();

  /// Where move [id]'s blown smoke starts (EXPORTS.md, a clip's events):
  /// the cast point, or the lips themselves (the summon).
  Vector3 exhalePoint(String id) => worlds()[c.joints['head']!]!.transform3(
    cues[vapeTiming[id]!.at]!.clone(),
  );

  /// The lips, in the world.
  Vector3 mouth() =>
      worlds()[c.joints['head']!]!.transform3(cues['mouth']!.clone());

  /// A direction in her own axes, in the world.
  Vector3 toWorld(List<double> d) => Matrix4.compose(
    Vector3.zero(),
    Quaternion.axisAngle(Vector3(0, 1, 0), facing),
    Vector3.all(1),
  ).transform3(Vector3(d[0], d[1], d[2]));

  Vector3 get forward => toWorld([0, 0, 1]);
}

// --- The spider ------------------------------------------------------------------

class Summoned {
  Summoned._(this.m, this.walkSpeed);
  final Monster m;
  final double walkSpeed;

  static Future<Summoned> make() async {
    final base = spiderType.presets.firstWhere(
      (d) => d.name == 'Cobalt Tarantula',
    );
    final d = MonsterKit.repair(
      base.copyWith(
        sizes: {...base.sizes, 'size': 1.9},
        parts: {...base.parts, 'eyeLook': 'jewel'},
      ),
    );
    final m = await instantiateMonster(
      buildMonsterModel(d, ck.FacetLook.ps1),
      lit: true,
    );
    final (speed, _) = spiderRoot(SpiderSpec(d), 'walk');
    return Summoned._(m, speed ?? 0.6);
  }

  // Its moves: idle while it forms, rears up, walks forward, bites.
  static const victoryAt = 14.5, walkAt = 16.7, walkFor = 1.7;
  static const biteAt = walkAt + walkFor, guardAt = biteAt + 1.3;
  final track = Track([
    (0, 'idle'),
    (victoryAt, 'victory'),
    (walkAt, 'walk'),
    (biteAt, 'attack'),
    (guardAt, 'battleIdle'),
  ], fade: 0.3);

  void _apply(String id, double t) {
    final c = m.clips[id]!;
    c.apply(c.loop ? t % c.duration : t.clamp(0.0, c.duration - 1e-3));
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
    // Walks forward (+Z) for walkFor seconds, easing in and out.
    final k = ((t - walkAt) / walkFor).clamp(0.0, 1.0);
    final eased = k * k * (3 - 2 * k);
    m.root
      ..position = spot + Vector3(0, 0, walkSpeed * walkFor * 0.75 * eased)
      ..rotation = Quaternion.identity();
  }

  Vector3 joint(String name) {
    final w = <Node, Matrix4>{};
    m.root.visit(Matrix4.identity(), (n, x) => w[n] = x.clone());
    return w[m.joints[name]!]!.getTranslation();
  }
}

// --- The clearing ------------------------------------------------------------------

/// A clearing in a pine wood: meadow, a ring of standing stones round the
/// spot (open towards the camera and where Midnight stands), pines and
/// rocks behind.
RoomDesign clearing() {
  const w = 60, d = 60; // 30 m square
  var room = const RoomDesign(
    name: 'Summoning clearing',
    width: w,
    depth: d,
    outdoor: true,
    floor: 'phMeadow',
    sky: 0xFF2A2040,
  );
  void put(String type, double x, double z, int turn) {
    final (next, _) = placeObject(
      room,
      type,
      ((x + w * RoomDesign.cell / 2) / RoomDesign.cell).floor(),
      ((z + d * RoomDesign.cell / 2) / RoomDesign.cell).floor(),
      turn,
    );
    if (next != null) room = next;
  }

  // The stones: from behind-left round to behind-right.
  for (final a in [-100.0, -62.0, -24.0, 14.0, 52.0, 90.0]) {
    final r = a * math.pi / 180;
    put(
      'ntRockTall',
      3.3 * math.sin(r),
      -3.3 * math.cos(r),
      (a / 90).round() & 3,
    );
  }
  final rnd = math.Random(7);
  // Pines round the back and sides.
  for (var i = 0; i < 26; i++) {
    final a = (-115 + 230 * i / 25 + rnd.nextDouble() * 6) * math.pi / 180;
    final r = 8 + rnd.nextDouble() * 5;
    put(
      i % 3 == 1 ? 'ntTreeCypress' : 'ntTreePine',
      r * math.sin(a),
      -r * math.cos(a),
      rnd.nextInt(4),
    );
  }
  for (var i = 0; i < 14; i++) {
    final a = (-120 + 240 * rnd.nextDouble()) * math.pi / 180;
    final r = 5 + rnd.nextDouble() * 3;
    put(
      ['ntFern', 'ntRockMossy', 'ntGrassTall', 'ntRockSmall'][i % 4],
      r * math.sin(a),
      -r * math.cos(a),
      rnd.nextInt(4),
    );
  }
  return room;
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

Vector3 mix(Vector3 a, Vector3 b, double u) => a + (b - a) * u;
double ease(double u) => u * u * (3 - 2 * u);

late Summoner midnight;
late Summoned spider;

typedef Shot = (double, void Function(double t, double u));

final List<Shot> shots = [
  // 1. The clearing at dusk: Midnight before the empty spot.
  (
    0,
    (t, u) => look(
      mix(Vector3(-4.6, 2.3, 6.2), Vector3(-4.0, 2.0, 5.3), ease(u)),
      Vector3(-0.9, 0.95, 0.2),
      fov: 44,
    ),
  ),
  // 2. Medium: the wand comes up to her lips.
  (
    summonAt,
    (t, u) {
      final f = midnight.forward, left = midnight.toWorld([1, 0, 0]);
      final chest = midnight.joint('chest');
      look(
        stand + f * 1.6 + left * 0.9 + Vector3(0, 1.3, 0),
        mix(chest + Vector3(0, 0.15, 0), chest + Vector3(0, 0.3, 0), u),
        fov: 40,
      );
    },
  ),
  // 3. Close on her face: the mouthpiece at her lips, the draw.
  (
    summonAt + 0.45,
    (t, u) {
      final f = midnight.forward, left = midnight.toWorld([1, 0, 0]);
      final lips = midnight.mouth();
      look(
        lips + f * (0.95 - 0.1 * u) + left * 0.45 + Vector3(0, 0.02, 0),
        lips + Vector3(0, 0.07, 0),
        fov: 36,
      );
    },
  ),
  // 4. Beside her (the wand side), level with her face: the wand lowered, the cloud blown
  // up from her lips (the camera rising with it).
  (
    summonAt + 1.4,
    (t, u) {
      final f = midnight.forward, left = midnight.toWorld([1, 0, 0]);
      final head = midnight.joint('head');
      look(
        head + f * 1.0 - left * 1.15 + Vector3(0, 0.1 + 0.15 * ease(u), 0),
        head + f * 0.05 + Vector3(0, 0.3 + 0.3 * ease(u), 0),
        fov: 56,
      );
    },
  ),
  // 5. Wide and low: the cloud pours down onto the spot and gathers.
  (
    gatherAt + 0.2,
    (t, u) => look(
      mix(Vector3(0.9, 0.55, 6.4), Vector3(0.7, 0.6, 5.6), ease(u)),
      Vector3(-0.5, 1.45, 0),
      fov: 50,
    ),
  ),
  // 6. Round the whirling cloud, Midnight beyond it.
  (
    swirlAt + 0.4,
    (t, u) {
      final a = (35 - 50 * ease(u)) * math.pi / 180;
      look(
        spot + Vector3(4.1 * math.sin(a), 1.25, 4.1 * math.cos(a)),
        spot + Vector3(-0.3, 0.95, 0),
        fov: 46,
      );
    },
  ),
  // 7. Low: the spider materialises out of it.
  (
    materialiseAt,
    (t, u) => look(
      mix(Vector3(0.5, 0.45, 5.0), Vector3(0.4, 0.5, 4.3), ease(u)),
      Vector3(0, 0.75, 0),
      fov: 46,
    ),
  ),
  // 8. Close and low on the spider rearing up.
  (
    Summoned.victoryAt + 0.2,
    (t, u) {
      final body = spider.joint('body');
      look(
        body + Vector3(1.5 - 0.6 * u, 0.05, 3.6),
        body + Vector3(0, 0.3, 0),
        fov: 44,
      );
    },
  ),
  // 9. Both: it walks forward and bites at us; Midnight looks on.
  (
    Summoned.walkAt + 0.3,
    (t, u) => look(Vector3(2.7, 1.0, 4.6), Vector3(-0.8, 0.8, 0.7), fov: 50),
  ),
];

int shotAt(double t) {
  var k = 0;
  for (var i = 0; i < shots.length; i++) {
    if (shots[i].$1 <= t) k = i;
  }
  return k;
}

void aim(double t) {
  final k = shotAt(t);
  final start = shots[k].$1;
  final end = k + 1 < shots.length ? shots[k + 1].$1 : length;
  shots[k].$2(t, ((t - start) / (end - start)).clamp(0.0, 1.0));
}

// --- The frame ------------------------------------------------------------------------

late Scene scene;
late FxStage fxStage;
late Materialiser materialiser;
late PointLight summonLight;
final _renderer = GpuRenderer();

/// Everything where it is at [t].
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

Future<void> _png(String file, Uint8List px) async {
  final buf = await ui.ImmutableBuffer.fromUint8List(px);
  final desc = ui.ImageDescriptor.raw(
    buf,
    width: renderW,
    height: renderH,
    pixelFormat: ui.PixelFormat.rgba8888,
  );
  final img = (await (await desc.instantiateCodec()).getNextFrame()).image;
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  File(file).writeAsBytesSync(png!.buffer.asUint8List());
}

Future<void> sheet(String file, List<double> times) async {
  const cw = 270, ch = 480, cols = 6;
  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec);
  for (final (k, t) in times.indexed) {
    final px = await frame((t * fps).round());
    final buf = await ui.ImmutableBuffer.fromUint8List(px);
    final desc = ui.ImageDescriptor.raw(
      buf,
      width: renderW,
      height: renderH,
      pixelFormat: ui.PixelFormat.rgba8888,
    );
    final img = (await (await desc.instantiateCodec()).getNextFrame()).image;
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
  test('the summoning', () async {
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
      (materialiseAt + 0.6, ck.FaceState.mood(ck.Mood.awe, 0.7)),
      (Summoned.victoryAt + 0.6, ck.FaceState.mood(ck.Mood.smug, 0.8)),
    ]);
    await midnight.c.prepareFaces(midnight.allFaces());
    scene.root.add(midnight.c.root);

    spider = await Summoned.make();
    scene.root.add(spider.m.root);
    spider.pose(0);

    // The smoke and the summon (tinted a pale violet: the wand's magic).
    const tint = 0xFFD2BCFF;
    final jet = await FxBook.load(smokeJet.withTint(tint), size: 512);
    final puff = await FxBook.load(smokeCloudBig.withTint(tint), size: 256);
    final gather = await FxBook.load(summonGather.withTint(tint));
    final swirl = await FxBook.load(summonSwirl.withTint(tint));
    final burst = await FxBook.load(summonMaterialise.withTint(tint));
    materialiser = Materialiser(
      spider.m.root,
      summonMaterialise.reveal!,
      materialiseAt,
    );
    fxStage = FxStage();
    scene.root.add(fxStage.root);
    final dir = vapeTiming['vapeSummon']!.dir;
    Vector3? exhaled;
    Vector3 castAtExhale(double t) {
      if (exhaled == null) {
        midnight.pose(exhaleAt);
        exhaled = midnight.exhalePoint('vapeSummon');
      }
      return exhaled!;
    }

    fxStage
      ..add(
        FxCue(jet, exhaleAt, castAtExhale, aim: (t) => midnight.toWorld(dir)),
      )
      // The blown cloud drifts over the spot as it billows.
      ..add(
        FxCue(puff, cloudAt, (t) {
          final from = castAtExhale(t) + Vector3(0, 0.9, 0);
          final to = spot + Vector3(0, 2.3, 0);
          return mix(from, to, ease(((t - cloudAt) / 1.3).clamp(0.0, 1.0)));
        }, scale: 1.4),
      )
      ..add(FxCue(gather, gatherAt, (t) => spot))
      ..add(FxCue(swirl, swirlAt, (t) => spot, until: materialiseAt))
      ..add(FxCue(burst, materialiseAt, (t) => spot));

    stdout.writeln('ready in ${watch.elapsedMilliseconds} ms');
    if (_at.isNotEmpty) {
      // Frames at full size, to look at closely.
      for (final s in _at.split(',')) {
        final t = double.parse(s);
        final px = await frame((t * fps).round());
        await _png(p.join(_out, 'at_$s.png'), px);
      }
      return;
    }
    await sheet(p.join(_out, 'summoning_shots.png'), [
      1.0, 3.0, 3.9, 4.6, //
      exhaleAt - 0.3, exhaleAt + 0.15, exhaleAt + 0.5, 6.4, //
      7.5, 8.8, 9.8, 11.2, //
      12.5, 13.1, 13.6, 14.1, //
      14.8, 15.4, 16.2, 17.2, //
      18.2, 18.9, 19.6, 20.6,
    ]);
    stdout.writeln('sheet in ${watch.elapsedMilliseconds} ms');
    if (_sheetOnly) return;
    await encodeVideo(
      out: p.join(_out, 'summoning.mp4'),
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
