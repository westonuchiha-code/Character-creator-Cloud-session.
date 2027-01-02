import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:app_shell/app_shell.dart';
import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monster_kit/monster_kit.dart';

import '../graphics_safety.dart';
import 'monster_worker.dart';

/// What a monster may draw on the preview (its triangle tally's budget):
/// a battle's enemy, a few on screen at once.
const monsterTriangleBudget = 3200;

/// How far the stage draws (metres): past the furthest camera on the
/// biggest boss.
const monsterDrawDistance = 400.0;

/// Builds a monster's model (meshes, painted page and baked moves) from
/// its design's JSON and the look's index: the slow part, run in the
/// background.
MonsterModel buildMonsterJob((Map<String, Object?>, int) job) =>
    buildMonsterModel(
      MonsterKit.repair(MonsterDesign.fromJson(job.$1) ?? spiderType.start),
      FacetLook.values[job.$2],
    );

/// A monster's .glb file (monster_kit's `exportMonsterGlb`: facing +Z,
/// skinned, every move as a named clip), built off the UI thread.
Uint8List monsterGlbJob((Map<String, Object?>, int) job) =>
    exportMonsterGlb(buildMonsterJob(job));

/// Whether a monster's .glb carries its kind's colourways as other
/// colour sets of it (master list step 5; EXPORTS.md, Colour variants):
/// the Save menu's "Colourways in .glb".
const monsterColourwaysSetting = BoolSetting(
  key: 'monsterGlbColourways',
  title: 'Colourways in monster exports',
  subtitle:
      'Every colourway of the monster\'s kind in its .glb as another '
      'colour set of it, for a game\'s enemy variants: switch them in the '
      'game',
  section: 'Exports',
  defaultValue: false,
);

/// [monsterGlbJob] with its kind's colourways in the file as colour
/// variants ([monsterColourwayVariants]) when the third value is true.
Uint8List monsterGlbVariantsJob((Map<String, Object?>, int, bool) job) {
  final m = buildMonsterJob((job.$1, job.$2));
  if (!job.$3) return exportMonsterGlb(m);
  final look = FacetLook.values[job.$2];
  return exportMonsterGlb(
    m,
    colourVariants: [
      for (final (name, d) in monsterColourwayVariants(m.design))
        (name, buildMonsterModel(d, look)),
    ],
  );
}

/// A ready-made monster's rare colours as the files that go beside its
/// `<stem>.glb` (monster_kit's `monsterRareFiles`; EXPORTS.md, Rare
/// colours), by file name: design, look, stem. Empty where it has none.
Map<String, Uint8List> monsterRareJob((Map<String, Object?>, int, String) job) {
  final m = buildMonsterJob((job.$1, job.$2));
  final look = FacetLook.values[job.$2];
  return monsterRareFilesOf(
        job.$3,
        m,
        (l) => buildMonsterModel(l.applyTo(m.design), look),
      ) ??
      const {};
}

/// Whether [d] is a ready-made monster that has rare colours.
bool monsterHasRare(MonsterDesign d) => rareLooksOf(d).isNotEmpty;

/// [monsterRareJob]'s files for the same .glb saved as `<to>.glb`.
Map<String, Uint8List> monsterRareAs(
  Map<String, Uint8List> files,
  String from,
  String to,
) => monsterRareFilesAs(files, from, to);

/// A camera shot of a monster: what it looks at, how much it shows
/// across, and from where.
class MonsterShot {
  const MonsterShot(this.target, this.span, this.pitch, this.yaw);
  final Vector3 target;
  final double span, pitch, yaw;

  static const fov = 28.0;

  Camera camera({double fov = fov, double room = 1}) {
    final cam = Camera(yaw: yaw, pitch: pitch, fov: fov, near: 0.01);
    cam.position =
        target -
        cam.forward * (span * room / 2 / math.tan(fov / 2 * math.pi / 180));
    return cam;
  }
}

/// The shots of [m]: 'full' (front three-quarter), 'top' (from above:
/// the markings), 'face' (close on the eyes and jaws), 'side' (the legs)
/// and 'back' (the abdomen).
Map<String, MonsterShot> monsterShots(MonsterModel m) {
  if (m.design.type == 'bat') return _batShots(m);
  if (m.design.type == 'rat') return _ratShots(m);
  if (m.design.type == 'dog' || m.design.type == 'cat') return _dogShots(m);
  if (m.design.type == 'slime') return _slimeShots(m);
  if (m.design.type == 'scorpionCrab') return _scorpionCrabShots(m);
  if (m.design.type == 'mushroom') return _mushroomShots(m);
  if (m.design.type == 'fairy') return _fairyShots(m);
  if (m.design.type == 'junkApe') return _junkApeShots(m);
  if (m.design.type == 'junkSnake') return _junkSnakeShots(m);
  if (m.design.type == 'junkBird') return _junkBirdShots(m);
  if (m.design.type == 'junkCat') return _junkCatShots(m);
  if (m.design.type == 'junkDog') return _junkDogShots(m);
  final (lo, hi) = m.bounds;
  final mid = Vector3((lo.x + hi.x) / 2, hi.y * 0.35, (lo.z + hi.z) / 2);
  final span = math.max(hi.x - lo.x, math.max(hi.z - lo.z, hi.y)) * 1.05;
  final s = SpiderSpec(m.design);
  final c = s.carapace;
  final body = m.joint('body').bind;
  final faceSpan = math.max(c.width, c.height) * 2.1 + s.jawLength * 0.8;
  final abSpan = math.max(s.abdomen.width, s.abdomen.length) * 2.2;
  return {
    'full': MonsterShot(mid, span, -0.5, 0.7),
    'top': MonsterShot(mid, span * 0.92, -1.15, 0.35),
    'side': MonsterShot(mid, span, -0.3, math.pi / 2 - 0.15),
    'face': MonsterShot(
      body + Vector3(0, -s.jawLength * 0.35, c.length * 0.42),
      faceSpan,
      -0.22,
      0.45,
    ),
    'back': MonsterShot(
      body + s.abdomenJoint + Vector3(0, 0, -s.abdomen.length * 0.4),
      math.max(abSpan, faceSpan),
      -0.55,
      math.pi - 0.6,
    ),
  };
}

/// A bat's shots: 'full' (wings spread, from in front and above), 'top'
/// (the wings' shape), 'side', 'face' (head, ears and nose), 'back' (the
/// tail and its membrane) and 'moves' (from the ground up to where it
/// flies: a move that lands, hangs or crawls stays in view).
Map<String, MonsterShot> _batShots(MonsterModel m) {
  final s = BatSpec(m.design);
  final body = m.joint('body').bind;
  final u = s.u;
  final head = body + s.head.centre;
  // (Room round the head: the preview plays its hover, which bobs.)
  final faceSpan =
      math.max(s.head.length * 1.5, s.ear.height * 0.9 + s.hu * 1.6) * 1.5;
  final hang = (m.facts['hangHeight'] as num?)?.toDouble() ?? s.flyHeight;
  final top = math.max(s.flyHeight + 0.2 * u, hang + 0.1 * u);
  return {
    'full': MonsterShot(body, u * 0.95, -0.7, 0.4),
    'top': MonsterShot(body, u * 1.05, -1.4, 0),
    'side': MonsterShot(body, u * 0.6, -0.2, math.pi / 2 - 0.2),
    'face': MonsterShot(
      head + Vector3(0, s.ear.height * 0.3, 0),
      faceSpan,
      -0.1,
      0.3,
    ),
    'back': MonsterShot(
      body + Vector3(0, 0, -0.16 * u),
      u * 0.75,
      -1.2,
      math.pi - 0.4,
    ),
    'moves': MonsterShot(
      Vector3(0, top * 0.5, 0),
      math.max(u * 1.15, top * 1.3),
      -0.25,
      0.6,
    ),
  };
}

/// A rat's shots: 'full' (front three-quarter, its tail in view), 'top'
/// (the markings), 'side' (the legs), 'face', 'back' (the tail, from
/// behind and above) and 'moves' (room for it to rear up and hop).
Map<String, MonsterShot> _ratShots(MonsterModel m) {
  final s = RatSpec(m.design);
  final body = m.joint('body').bind;
  final u = s.u;
  final mid = body + s.torso.centre;
  final tail = s.tailPoints.first.z - s.tailPoints.last.z;
  final whole = u * 1.05 + tail * 0.25;
  final faceSpan = math.max(
    s.head.length * 1.7,
    s.ear.height * 2.4 + s.hu * 2.4,
  );
  return {
    'full': MonsterShot(mid + Vector3(0, 0, -0.05 * u), whole, -0.35, 0.7),
    'top': MonsterShot(
      mid + Vector3(0, 0, -tail * 0.25),
      u * 0.9 + tail * 0.5,
      -1.3,
      0.3,
    ),
    'side': MonsterShot(
      mid + Vector3(0, 0, -tail * 0.3),
      (u + tail) * 0.6,
      -0.1,
      math.pi / 2 - 0.25,
    ),
    'face': MonsterShot(
      body + s.head.centre + Vector3(0, s.ear.height * 0.45, 0),
      faceSpan,
      -0.12,
      0.3,
    ),
    'back': MonsterShot(
      mid + Vector3(0, 0, -0.35 * u),
      u * 0.8 + tail * 0.8,
      -0.75,
      math.pi - 0.6,
    ),
    'moves': MonsterShot(
      Vector3(0, u * 0.3, body.z),
      u * 1.4 + tail * 0.2,
      -0.25,
      1.0,
    ),
  };
}

/// A dog's or cat's shots: 'full' (front three-quarter), 'side' (its build and
/// legs), 'top' (from above), 'face', 'back' (the tail, from behind) and
/// 'moves' (room for it to run, rear up and roll over).
Map<String, MonsterShot> _dogShots(MonsterModel m) {
  final s = DogSpec(m.design);
  final (lo, hi) = m.bounds;
  final mid = Vector3(0, (lo.y + hi.y) / 2, (lo.z + hi.z) / 2);
  final long = hi.z - lo.z, tall = hi.y - lo.y;
  final whole = math.max(long * 1.05, tall * 1.5);
  final head = m.joint('head').bind;
  return {
    'full': MonsterShot(mid, whole, -0.3, 0.7),
    'side': MonsterShot(mid, whole * 1.05, -0.05, math.pi / 2 - 0.12),
    'top': MonsterShot(mid, long * 1.1, -1.3, 0.3),
    'face': MonsterShot(
      head + Vector3(0, -s.hu * 0.3, s.hu * 0.6),
      s.hu * 7 + s.ear.height * 1.2,
      -0.1,
      0.4,
    ),
    'back': MonsterShot(mid, whole, -0.45, math.pi - 0.6),
    'moves': MonsterShot(
      Vector3(0, tall * 0.5, mid.z),
      math.max(long * 1.6, tall * 2.2),
      -0.2,
      1.0,
    ),
  };
}

/// A slime's shots: 'full' (front three-quarter, a little from above),
/// 'face', 'side', 'top', 'back', 'inside' (from the side and a little
/// above, through the jelly: what floats in it) and 'moves' (room for it
/// to hop and dodge).
Map<String, MonsterShot> _slimeShots(MonsterModel m) {
  final s = SlimeSpec(m.design);
  final (lo, hi) = m.bounds;
  final mid = (lo + hi) / 2;
  final d = hi - lo;
  final span = math.max(d.y * 1.45, math.max(d.x, d.z) * 1.1);
  final wide = math.max(d.y, math.max(d.x, d.z)) * 1.15;
  final face = s.point(s.faceT - 0.08, 0) - Vector3(0, 0, s.faceU * 0.2);
  final inside = s.insideAt;
  return {
    'full': MonsterShot(mid, span, -0.32, 0.6),
    'face': MonsterShot(face, s.faceU * 1.9, -0.12, 0.3),
    'side': MonsterShot(mid, wide, -0.1, math.pi / 2 - 0.2),
    'top': MonsterShot(mid, math.max(d.x, d.z) * 1.15, -1.3, 0.3),
    'back': MonsterShot(mid, span, -0.35, math.pi - 0.5),
    'inside': MonsterShot(
      Vector3(inside.x, math.max(inside.y, mid.y * 0.8), inside.z),
      wide,
      -0.45,
      math.pi / 2 - 0.5,
    ),
    'moves': MonsterShot(
      Vector3(0, s.height * 0.6, 0),
      math.max(s.height * 2.0, math.max(d.x, d.z) * 1.4 + s.u * 0.6),
      -0.2,
      1.0,
    ),
  };
}

/// A scorpion or crab's shots: 'full' (front three-quarter), 'top' (the
/// shell's markings), 'side' and 'legs' (the legs), 'body' (the shell and back, from
/// behind and above: a spiral shell or a scorpion's segments), 'claws'
/// (both claws, from in front), 'tail', 'face' (eyes, stalks and
/// feelers), 'back' and 'moves' (room to lunge, dodge and roll over).
Map<String, MonsterShot> _scorpionCrabShots(MonsterModel m) {
  final s = ScorpionCrabSpec(m.design);
  final (lo, hi) = m.bounds;
  final d = hi - lo;
  final mid = Vector3((lo.x + hi.x) / 2, hi.y * 0.35, (lo.z + hi.z) / 2);
  final span = math.max(d.x, math.max(d.z, d.y)) * 1.05;
  final body = m.joint('body').bind;
  final u = s.u;
  final sh = s.shell;

  /// The middle of [points] (body space) and how much they span.
  (Vector3, double) around(List<Vector3> points, double least) {
    final a = Vector3.all(double.infinity), b = Vector3.all(-double.infinity);
    for (final p in points) {
      for (var i = 0; i < 3; i++) {
        a[i] = math.min(a[i], p[i]);
        b[i] = math.max(b[i], p[i]);
      }
    }
    final e = b - a;
    return (
      body + (a + b) / 2,
      math.max(least, math.max(e.x, math.max(e.y, e.z)) * 1.7),
    );
  }

  final front = sh.centre + Vector3(0, sh.height * 0.3, sh.length * 0.5);
  final (face, faceSpan) = around([
    front,
    for (final e in s.eyes) e.at,
    for (final st in s.stalks) st.end,
    for (final f in s.feelers) (f.base + f.end) / 2,
  ], math.max(sh.width, sh.height * 2) * 1.1 + 0.1 * u);
  final (claws, clawSpan) = s.claws.isEmpty
      ? (body + front, faceSpan)
      : around([
          for (final c in s.claws) ...[
            c.shoulder,
            c.points(c.rest).knuckle,
            ...c.points(c.rest).fixed,
            ...c.points(c.rest).moving,
          ],
        ], 0.3 * u);
  final tail = s.tail;
  final (tailAt, tailSpan) = tail == null
      ? (body + sh.centre - Vector3(0, 0, sh.length * 0.4), span * 0.7)
      : around(tail.points, 0.3 * u);
  final backLen = math.max(sh.length, s.backLength + sh.length * 0.5);
  return {
    'full': MonsterShot(mid, span, -0.5, 0.7),
    'top': MonsterShot(mid, span * 0.92, -1.15, 0.35),
    'side': MonsterShot(mid, span, -0.3, math.pi / 2 - 0.15),
    'legs': MonsterShot(mid, span, -0.2, math.pi / 2 - 0.4),
    'body': MonsterShot(
      body +
          sh.centre +
          Vector3(0, sh.height, -sh.length * 0.25 - s.backLength * 0.4),
      math.max(backLen * 2.0, sh.width * 1.8),
      -0.6,
      math.pi - 0.7,
    ),
    'claws': MonsterShot(claws, clawSpan, -0.4, 0.35),
    // (Room for its thickness and the tip past its last joint.)
    'tail': MonsterShot(tailAt, tailSpan * 1.3, -0.3, math.pi / 2 + 0.5),
    // (From above: claws held in front of the face never block it.)
    'face': MonsterShot(face, faceSpan, -0.8, 0.3),
    'back': MonsterShot(mid, span, -0.5, math.pi - 0.6),
    'moves': MonsterShot(
      mid + Vector3(0, s.height * 0.3, 0),
      span * 1.3,
      -0.35,
      0.7,
    ),
  };
}

/// The junkyard bird's shots: 'full' (front three-quarter), 'face' (its
/// lamps and beak), 'side', 'back', 'top' and 'moves' (room to fly,
/// leap and fall apart).
Map<String, MonsterShot> _junkBirdShots(MonsterModel m) {
  final (lo, hi) = m.bounds;
  final mid = (lo + hi) / 2;
  final d = hi - lo;
  final span = math.max(d.y, math.max(d.x, d.z));
  final head = m.joint('head').bind;
  return {
    'full': MonsterShot(mid, span * 0.95, -0.2, 0.7),
    'face': MonsterShot(head + Vector3(0, -0.2, 0.9), d.y * 0.6, -0.05, 0.5),
    'side': MonsterShot(mid, span * 1.05, -0.1, math.pi / 2 - 0.15),
    'back': MonsterShot(mid, span * 0.95, -0.35, math.pi - 0.7),
    'top': MonsterShot(mid, span * 1.1, -1.2, 0.3),
    'moves': MonsterShot(Vector3(0, d.y * 0.55, 0), span * 1.2, -0.25, 0.7),
  };
}

/// The junkyard snake's shots: 'full' (front three-quarter), 'face' (its
/// lamps and fangs), 'side', 'back', 'top' and 'moves' (room to strike,
/// sweep its tail and fall apart).
Map<String, MonsterShot> _junkSnakeShots(MonsterModel m) {
  final (lo, hi) = m.bounds;
  final mid = (lo + hi) / 2;
  final d = hi - lo;
  final span = math.max(d.y, math.max(d.x, d.z));
  final head = m.joint('head').bind;
  return {
    'full': MonsterShot(mid, span * 0.95, -0.2, 0.7),
    'face': MonsterShot(head + Vector3(0, -0.2, 0.9), d.y * 0.7, -0.05, 0.5),
    'side': MonsterShot(mid, span * 1.05, -0.1, math.pi / 2 - 0.15),
    'back': MonsterShot(mid, span * 0.95, -0.35, math.pi - 0.7),
    'top': MonsterShot(mid, span * 1.1, -1.2, 0.3),
    'moves': MonsterShot(Vector3(0, d.y * 0.3, mid.z), span * 1.35, -0.3, 0.7),
  };
}

/// The junkyard ape's shots: 'full' (front three-quarter), 'face' (its
/// lamps and teeth), 'fists', 'side', 'back' (the cones down its spine),
/// 'top' and 'moves' (room to rear up, swing and fall apart).
Map<String, MonsterShot> _junkApeShots(MonsterModel m) {
  final (lo, hi) = m.bounds;
  final mid = (lo + hi) / 2;
  final d = hi - lo;
  final span = math.max(d.y, math.max(d.x, d.z)) * 1.1;
  final head = m.joint('head').bind;
  final fist = m.joint('fist_L').bind;
  return {
    'full': MonsterShot(mid, span, -0.18, 0.6),
    'face': MonsterShot(head + Vector3(0, -0.1, 0.9), d.y * 0.42, -0.05, 0.35),
    'fists': MonsterShot(
      Vector3(0, fist.y, fist.z + 0.4),
      d.x * 0.95,
      -0.2,
      0.3,
    ),
    'side': MonsterShot(mid, span, -0.1, math.pi / 2 - 0.15),
    'back': MonsterShot(mid, span, -0.35, math.pi - 0.6),
    'top': MonsterShot(mid, span, -1.15, 0.35),
    'moves': MonsterShot(Vector3(0, d.y * 0.4, 0), span * 1.75, -0.2, 0.7),
  };
}

/// The junkyard cat's shots: 'full' (front three-quarter), 'face',
/// 'paws', 'side', 'back' (its tail), 'top' and 'moves' (room to pounce
/// and fall apart).
Map<String, MonsterShot> _junkCatShots(MonsterModel m) {
  final (lo, hi) = m.bounds;
  final mid = (lo + hi) / 2;
  final d = hi - lo;
  final span = d.z * 0.95;
  final head = m.joint('head').bind;
  final paw = m.joint('pawF_L').bind;
  // (Along the tail.)
  final tail = (m.joint('tail_1').bind + m.joint('tail_7').bind) / 2;
  return {
    'full': MonsterShot(mid, span, -0.18, 0.7),
    // (Room for the head held high and, stalking, low.)
    'face': MonsterShot(head + Vector3(0, 0, 0.45), d.y * 0.72, -0.05, 0.4),
    'paws': MonsterShot(Vector3(0, 0.7, paw.z), d.x * 1.25, -0.25, 0.4),
    'side': MonsterShot(mid, span, -0.1, math.pi / 2 - 0.15),
    'back': MonsterShot(tail, d.z * 0.62, -0.3, math.pi - 0.9),
    'top': MonsterShot(mid, span, -1.15, 0.35),
    'moves': MonsterShot(Vector3(0, d.y * 0.35, 1.0), span * 1.35, -0.25, 0.9),
  };
}

/// The junkyard dog's shots: 'full' (front three-quarter), 'face',
/// 'side', 'back' (its tail and haunches), 'top' and 'moves' (room to
/// leap and fall apart).
Map<String, MonsterShot> _junkDogShots(MonsterModel m) {
  final (lo, hi) = m.bounds;
  final mid = (lo + hi) / 2;
  final d = hi - lo;
  final span = math.max(d.y, d.z) * 1.1;
  final head = m.joint('head').bind;
  return {
    'full': MonsterShot(mid, span, -0.18, 0.6),
    'face': MonsterShot(head + Vector3(0, 0.02, 0.2), d.y * 0.6, -0.05, 0.5),
    'side': MonsterShot(mid, span, -0.1, math.pi / 2 - 0.15),
    'back': MonsterShot(mid, span, -0.25, math.pi - 0.6),
    'top': MonsterShot(mid, span, -1.15, 0.35),
    'moves': MonsterShot(Vector3(0, d.y * 0.4, 0), span * 1.75, -0.25, 0.7),
  };
}

/// A walking mushroom's shots: 'full' (front three-quarter), 'cap' (the
/// cap's top, from above), 'under' (up under the cap: gills, pores,
/// teeth), 'face' (close on the eyes and mouth), 'arms', 'legs', 'side',
/// 'back' and 'moves' (room to slam, hop aside and wilt over).
Map<String, MonsterShot> _mushroomShots(MonsterModel m) {
  final s = MushroomSpec(m.design);
  final (lo, hi) = m.bounds;
  final d = hi - lo;
  final mid = Vector3((lo.x + hi.x) / 2, hi.y * 0.5, (lo.z + hi.z) / 2);
  final span = math.max(d.x, math.max(d.z, d.y)) * 1.08;
  final u = s.u;
  final capMid = Vector3(0, (s.rimLow + s.height) / 2, s.capJoint.z);
  final capSpan = math.max(2 * s.capR, s.height - s.rimLow) * 1.5;
  // The face: the eyes (on the stem, or the one on the cap) and mouth.
  var faceLo = s.yMouth - 0.2 * u, faceHi = s.yMouth + 0.2 * u;
  var faceWide = 2 * s.stemR(s.yMouth);
  var faceZ = s.stemR(s.yMouth);
  for (final e in s.eyes) {
    faceLo = math.min(faceLo, e.at.y - e.radius);
    faceHi = math.max(faceHi, e.at.y + e.radius);
    faceWide = math.max(faceWide, 2 * (e.at.x.abs() + e.radius));
    faceZ = math.max(faceZ, e.at.z);
  }
  final face = Vector3(0, (faceLo + faceHi) / 2, faceZ * 0.5);
  final faceSpan = math.max(faceHi - faceLo, faceWide) * 1.5 + 0.1 * u;
  // The arms, hanging; with none, where they would be.
  var armLo = s.yMid - 0.2 * u, armHi = s.yMid + 0.15 * u;
  var armWide = 2 * s.stemR(s.yMid) + 0.3 * u;
  for (final a in s.arms) {
    final (elbow, wrist, hand) = a.points(ArmPose.rest);
    for (final p in [a.shoulder, elbow, wrist, hand]) {
      armLo = math.min(armLo, p.y - a.reach);
      armHi = math.max(armHi, p.y + a.handR);
      armWide = math.max(armWide, 2 * (p.x.abs() + a.reach));
    }
  }
  var legWide = 2 * s.stemR(s.y0);
  for (final l in s.legs) {
    legWide = math.max(legWide, 2 * (l.restFoot.x.abs() + l.footLength));
    legWide = math.max(legWide, 2 * (l.restFoot.z.abs() + l.footLength));
  }
  final legTop = s.y0 + 0.15 * u;
  return {
    'full': MonsterShot(mid, span, -0.22, 0.5),
    'cap': MonsterShot(capMid, capSpan, -0.75, 0.4),
    'under': MonsterShot(
      Vector3(0, s.rimLow - 0.1 * s.capR, s.capJoint.z),
      math.max(2 * s.capR, 0.6 * u) * 1.25,
      0.6,
      0.4,
    ),
    'face': MonsterShot(face, faceSpan, -0.05, 0.25),
    'arms': MonsterShot(
      Vector3(0, (armLo + armHi) / 2, 0),
      math.max(armHi - armLo, armWide) * 1.3,
      -0.15,
      0.3,
    ),
    'legs': MonsterShot(
      Vector3(0, legTop / 2, 0),
      math.max(legTop, legWide) * 1.5,
      -0.2,
      0.6,
    ),
    'side': MonsterShot(mid, span, -0.15, math.pi / 2 - 0.1),
    'back': MonsterShot(mid, span, -0.25, math.pi - 0.5),
    'moves': MonsterShot(mid, span * 1.45, -0.25, 0.6),
  };
}

/// A fairy's shots, where she hovers: 'full' (front three-quarter), 'face',
/// 'crown' (her hair and what grows on her head), 'side', 'back' (her
/// wings, from behind) and 'moves' (down to the ground, where she falls).
Map<String, MonsterShot> _fairyShots(MonsterModel m) {
  final s = FairySpec(m.design);
  final (lo, hi) = m.bounds;
  final up = s.flyHeight;
  final h = hi.y - lo.y;
  final mid = Vector3(0, up + hi.y / 2, (lo.z + hi.z) / 2);
  // (Her wings beat wider than they rest.)
  final span = math.max(hi.x - lo.x, h) * 1.15;
  final head = Vector3(0, up + s.height * 0.92, 0.05 * s.height);
  return {
    'full': MonsterShot(mid, span, -0.12, 0.5),
    'face': MonsterShot(head, s.height * 0.32, -0.04, 0.3),
    'crown': MonsterShot(
      Vector3(0, up + (s.height * 0.8 + hi.y) / 2, 0),
      math.max(hi.y - s.height * 0.7, s.height * 0.4) * 1.15,
      -0.1,
      0.45,
    ),
    'side': MonsterShot(mid, span, -0.1, math.pi / 2 - 0.15),
    'back': MonsterShot(mid, span, -0.15, math.pi - 0.35),
    'moves': MonsterShot(
      Vector3(0, (up + hi.y) / 2, 0),
      math.max((up + hi.y) * 1.35, span * 1.45),
      -0.15,
      0.6,
    ),
  };
}

/// Builds monster models in the background ([inline] in tests: on this
/// thread), keeping the last few: an option's thumbnail and its preview
/// on the big model share one build.
class MonsterFactory {
  MonsterFactory({this.inline = false, this.keep = 24});
  final bool inline;
  final int keep;
  final _recent = <String, Future<MonsterModel>>{};

  static String keyOf(MonsterDesign d, FacetLook look) =>
      '${look.name}|${jsonEncode(MonsterKit.repair(d).toJson()..remove('name'))}';

  /// The background builders: one for the monster being made and one for
  /// its options' pictures, so neither waits for the other.
  late final makers = [
    for (var i = 0; i < 2; i++) MonsterWorker(buildMonsterJob),
  ];

  /// Whether the page is open: its builders stay while it is, and end
  /// once they have nothing left to do when it is not.
  set open(bool on) {
    for (final m in makers) {
      m.stay = on;
    }
  }

  Future<MonsterModel> build(
    MonsterDesign d,
    FacetLook look, {
    bool thumb = false,
  }) {
    final key = keyOf(d, look);
    final have = _recent.remove(key);
    if (have != null) return _recent[key] = have;
    final job = (d.toJson(), look.index);
    final f = inline
        ? Future.sync(() => buildMonsterJob(job))
        : makers[thumb ? 1 : 0].run(job);
    _recent[key] = f;
    f.catchError((Object _) {
      _recent.remove(key);
      return Future<MonsterModel>.error('');
    }).ignore();
    while (_recent.length > keep) {
      _recent.remove(_recent.keys.first);
    }
    return f;
  }
}

/// Pictures of options on the monster being made, rendered from models
/// built in the background and kept (the newest [keep]) by what they
/// show.
class MonsterThumbs {
  MonsterThumbs(this.factory, {this._enabled = true, this.keep = 300});
  final MonsterFactory factory;

  /// False: nothing is rendered (widget tests, or CREATOR_THUMBS=0).
  bool get enabled => _enabled && GraphicsSafety.thumbsEnabled;
  final bool _enabled;
  final int keep;

  /// Side of a picture in pixels.
  static const size = 176;

  final _done = <String, ui.Image>{};
  final _waiting = <String, _Job>{};
  final _order = <String>[];
  int _running = 0;
  static const _parallel = 1;
  final _renderer = Renderer();

  static String keyOf(MonsterDesign d, String view, FacetLook look) =>
      '$view|${MonsterFactory.keyOf(d, look)}';

  ui.Image? peek(String key) {
    final i = _done.remove(key);
    if (i != null) _done[key] = i;
    return i;
  }

  /// The picture of [d] from [view], when it is ready.
  Future<ui.Image>? request(MonsterDesign d, String view, FacetLook look) {
    if (!enabled) return null;
    final key = keyOf(d, view, look);
    final have = peek(key);
    if (have != null) return Future.value(have);
    final w = _waiting[key];
    if (w != null) return w.done.future;
    final job = _Job(d, view, look);
    _waiting[key] = job;
    _order.add(key);
    _pump();
    return job.done.future;
  }

  /// Drops a request nobody waits for any more (not started yet).
  void cancel(String key) {
    final w = _waiting[key];
    if (w == null || w.started) return;
    _waiting.remove(key);
    _order.remove(key);
    w.done.future.ignore();
    w.done.completeError(StateError('cancelled'));
  }

  void _pump() {
    while (_running < _parallel && _order.isNotEmpty) {
      final key = _order.removeAt(0);
      final job = _waiting[key];
      if (job == null || job.started) continue;
      job.started = true;
      _running++;
      _render(job)
          .then(
            (img) {
              _done[key] = img;
              while (_done.length > keep) {
                // (Not disposed: a picture may still be on screen.)
                _done.remove(_done.keys.first);
              }
              job.done.complete(img);
            },
            onError: (Object e) {
              job.done.future.ignore();
              job.done.completeError(e);
            },
          )
          .whenComplete(() {
            _waiting.remove(key);
            _running--;
            _pump();
          });
    }
  }

  Future<ui.Image> _render(_Job j) async {
    final model = await factory.build(j.design, j.look, thumb: true);
    await GraphicsSafety.beforeThumb();
    return GraphicsSafety.gpuWork(() => _draw(j, model));
  }

  Future<ui.Image> _draw(_Job j, MonsterModel model) async {
    final m = await instantiateMonster(model);
    try {
      final pose = MonsterKit.of(model.design.type)?.picturePose;
      if (pose != null) m.pose(pose, 0);
      final scene = Scene(sky: 0x00000000, fogNear: 200, fogFar: 400)
        ..root.add(m.root);
      final shot = monsterShots(model)[j.view] ?? monsterShots(model)['full']!;
      final cam = shot.camera();
      m.faceEffects(cam);
      final rec = ui.PictureRecorder();
      final canvas = ui.Canvas(rec);
      _renderer.paint(
        canvas,
        const ui.Size(size + 0.0, size + 0.0),
        scene,
        cam,
        j.look.render.copyWith(
          fog: false,
          lowRes: GraphicsSafety.thumbLowRes(j.look, 120),
        ),
      );
      _renderer.clearCache();
      return await rec.endRecording().toImage(size, size);
    } finally {
      m.dispose();
    }
  }
}

class _Job {
  _Job(this.design, this.view, this.look);
  final MonsterDesign design;
  final String view;
  final FacetLook look;
  final done = Completer<ui.Image>();
  bool started = false;
}

/// A picture of [design] from [view]; the last picture stays up while a
/// new one is made.
class MonsterThumb extends StatefulWidget {
  const MonsterThumb({
    super.key,
    required this.thumbs,
    required this.design,
    required this.view,
    required this.look,
  });
  final MonsterThumbs thumbs;
  final MonsterDesign design;
  final String view;
  final FacetLook look;

  @override
  State<MonsterThumb> createState() => _MonsterThumbState();
}

class _MonsterThumbState extends State<MonsterThumb> {
  ui.Image? _image;
  String? _key;

  @override
  void initState() {
    super.initState();
    _ask();
  }

  @override
  void didUpdateWidget(MonsterThumb old) {
    super.didUpdateWidget(old);
    if (old.thumbs != widget.thumbs && _key != null) {
      old.thumbs.cancel(_key!);
      _key = null;
    }
    _ask();
  }

  void _ask() {
    final cache = widget.thumbs;
    final key = MonsterThumbs.keyOf(widget.design, widget.view, widget.look);
    if (key == _key) return;
    if (_key != null) cache.cancel(_key!);
    _key = key;
    final have = cache.peek(key);
    if (have != null) {
      _image = have;
      return;
    }
    cache.request(widget.design, widget.view, widget.look)?.then((img) {
      if (mounted && _key == key) setState(() => _image = img);
    }, onError: (Object _) {});
  }

  @override
  void dispose() {
    if (_key != null) widget.thumbs.cancel(_key!);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final img = _image;
    if (img == null) {
      return Center(
        child: Icon(
          Icons.bug_report_outlined,
          size: 26,
          color: Colors.white.withValues(alpha: 0.12),
        ),
      );
    }
    return RawImage(image: img, fit: BoxFit.contain);
  }
}
