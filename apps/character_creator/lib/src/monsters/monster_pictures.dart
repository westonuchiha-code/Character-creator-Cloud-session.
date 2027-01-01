// Pictures of a monster for a game's menus, drawn from its model on a
// transparent background: its picture (face and upper body, for a menu
// or a monster book) and its icon (small and square, for a turn-order
// bar), each in the PS1 and the clean look. The .glb export and the game
// pack write them beside the .glb (EXPORTS.md, "A monster's pictures").
//
// Each kind holds itself and is seen its own way, worked out from the
// design's own skeleton (so every option and size takes it): a spider's
// and a crab's long legs drawn up under them, a bat upright with its
// wings half shut, a rat from in front, its tail behind it. The camera is
// then as near as it can be with every corner of the model in view.
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:app_shell/app_shell.dart' show runInBackground;
import 'package:character_kit/facet.dart' show FacetLook, argbToPng;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:monster_kit/monster_kit.dart';

import '../graphics_safety.dart';
import '../icons.dart' show iconTurn;
import '../portraits.dart' show pngOf, renderPicture;
import 'monster_render.dart' show buildMonsterJob;

/// One way a monster holds itself for a picture, and where it is seen
/// from.
class MonsterView {
  const MonsterView({
    required this.yaw,
    required this.pitch,
    required this.fov,
    this.turns = const {},
    this.move,
    this.cut,
    this.near = 1.15,
    this.core,
    this.fill = monsterPictureFill,
  });

  /// The camera's turn round it and tilt (radians, as [MonsterShot]'s),
  /// and its field of view (degrees: wide brings the face forward).
  final double yaw, pitch, fov;

  /// Its joints' turns against their parents (one left out: as at rest).
  final Map<String, Quaternion> turns;

  /// Held as one of its own moves is at a moment of it (its id, seconds)
  /// instead of by [turns]: for one whose joints slide as well as turn (a
  /// junkyard bird's wings).
  final (String, double)? move;

  /// How far down the picture must show, as a joint and a place from it:
  /// the rest may run off the bottom edge (never the sides or the top),
  /// as a character's bust does. Null: all of it is in the picture.
  final (String, Vector3)? cut;

  /// All of it is shown anyway unless the [cut] brings the camera this
  /// many times nearer.
  final double near;

  /// An icon's middle: the pieces that must be whole in it (their names,
  /// or a joint's: that joint's own place), filling [fill] of it; wings,
  /// legs and tails may cross its edges. Null: an icon as [cut] says.
  final Set<String>? core;
  final double fill;
}

/// How [d] may be seen in [kind] (`picture` or `icon`): the one that
/// shows it biggest is used ([monsterImage]).
List<MonsterView> monsterViews(MonsterDesign d, String kind) {
  final icon = kind == 'icon';
  switch (d.type) {
    case 'bat':
      final rig = BatRig(BatSpec(d));
      // Upright, its belly and its face to the viewer: the wings half
      // shut in the icon (a bat's outline), hung like a cloak in the
      // picture.
      final up = icon ? 0.9 : 1.3;
      final (_, turns) = rig.local(
        BatPose(
          pitch: up,
          headPitch: -up,
          jaw: 0.3,
          ears: 0.3,
          left: icon
              ? const WingPose(fold: 0.7, sweep: 0.3, flap: 0.3)
              : const WingPose(fold: 0.9, sweep: 0.1, flap: -0.1),
          legL: const BatLegPose(raise: 0.2, spread: 0.2),
          tailCurl: 0.1,
        ),
      );
      return [
        MonsterView(
          yaw: 0.15,
          pitch: 0,
          fov: icon ? 60 : 40,
          turns: turns,
          cut: icon ? null : ('hips', Vector3.zero()),
          // (The icon: head, ears and shoulders; the wings run out of it.)
          core: icon
              ? const {'head', 'jaw', 'earL', 'earR', 'armL', 'armR'}
              : null,
        ),
      ];
    case 'rat':
      final rig = RatRig(RatSpec(d));
      // The icon square on, its head in front of the rest of it; the
      // picture sat up. The tail lies straight out behind.
      final (_, turns) = rig.local(
        icon
            ? RatPose(headPitch: -0.3, jaw: 0.3, ears: 0.3)
            : RatPose(
                pitch: 0.7,
                spine: 0.3,
                headPitch: -0.95,
                jaw: 0.3,
                ears: 0.3,
                hindL: const RatLegPose(swing: -0.7),
              ),
      );
      return [
        MonsterView(
          yaw: icon ? 0.4 : 0.35,
          pitch: icon ? -0.2 : -0.1,
          fov: icon ? 50 : 40,
          turns: turns,
          cut: icon
              ? null
              : ('body', (rig.bind['chest']! - rig.bind['body']!) * 0.9),
        ),
      ];
    case 'dog' || 'cat':
      // Sat up, facing the viewer; the icon its head and ears (a cat's
      // whiskers run out of it: their reach would make the cat small).
      return [
        MonsterView(
          yaw: icon ? 0.35 : 0.5,
          pitch: icon ? -0.05 : -0.08,
          fov: icon ? 45 : 35,
          move: const ('sit', 0),
          core: icon
              ? const {'head', 'jaw', 'lidL', 'lidR', 'earL', 'earR'}
              : null,
        ),
      ];
    case 'slime':
      // (Seen from a little above, more so the higher up it its face is.)
      final s = SlimeSpec(d);
      final up = s.point(s.faceT + 0.03, 0) - s.point(s.faceT - 0.03, 0);
      final faces = math.atan2(-up.z, up.y);
      final pitch = -0.1 - ((faces - 0.6) * 0.9).clamp(0.0, 0.8);
      return [
        // (An icon's tendrils run out of it where they would leave the body
        // small; a flat one is seen from higher up, where there is more.)
        for (final (more, tendrils) in [
          (0.0, true),
          if (icon) ...const [(0.0, false), (0.25, true), (0.25, false)],
          if (icon) ...const [(0.5, false), (0.75, false)],
        ])
          MonsterView(
            yaw: icon ? 0.15 : 0.25,
            pitch: math.max(pitch - more, -1),
            fov: 25,
            core: icon
                ? {'body', 'eyes', 'mouth', if (tendrils) 'tendrils'}
                : null,
          ),
      ];
    case 'scorpionCrab':
      final rig = ScorpionCrabRig(ScorpionCrabSpec(d));
      MonsterView view(
        Map<String, LegCommand> legs,
        ClawAngles claws, {
        required double yaw,
        required double pitch,
        double tailYaw = 0,
        Set<String>? core,
      }) => MonsterView(
        yaw: yaw,
        pitch: pitch,
        fov: 40,
        core: core,
        turns: rig
            .local(
              ScPose(
                pitch: 0.1,
                clawL: claws,
                clawWeight: 1,
                openL: 0.6,
                openR: 0.6,
                tailCurl: 0.3,
                tailYaw: tailYaw,
                legs: legs,
              ),
            )
            .$2,
      );
      if (!icon) {
        return [
          for (final legs in _drawnUp(rig.spec.legs, rig.restFoot))
            view(
              legs,
              const ClawAngles.deg(60, 30, 15, 55, -12, 65),
              yaw: 0.25,
              pitch: -0.3,
              // (Between the claws, not behind one.)
              tailYaw: -0.5,
            ),
        ];
      }
      // The icon: the shell, the eyes and the claws held close (and the
      // tail, where it leaves them big enough), from higher up for a flat
      // shell; the legs run out of it.
      const body = {
        'shell', 'back', 'eyeL', 'eyeR', //
        'armL', 'foreL', 'handL', 'fingerL',
        'armR', 'foreR', 'handR', 'fingerR',
      };
      final legs = _drawnUp(rig.spec.legs, rig.restFoot).first;
      return [
        for (final core in [
          {...body, for (final j in rig.tailJoints) j},
          body,
        ])
          for (final pitch in const [-0.5, -0.75, -1.0])
            for (final claws in const [
              ClawAngles.deg(50, 30, 5, 55, -20, 65),
              ClawAngles.deg(40, 10, -5, 30, -30, 40),
            ])
              view(legs, claws, yaw: 0.15, pitch: pitch, core: core),
      ];
    case 'mushroom':
      final s = MushroomSpec(d);
      // (Down to under its mouth: a tall one's legs run off the bottom.)
      final chin = s.yMouth - s.y0 - (icon ? 0.35 : 0.45) * s.u;
      return [
        MonsterView(
          yaw: icon ? 0.15 : 0.25,
          pitch: -0.05,
          fov: 25,
          cut: icon && s.growth == 'branch'
              ? null
              : ('body', Vector3(0, chin, s.stemR(s.yMouth))),
          // (A branch through its cap runs out of a small icon.)
          core: icon && s.growth == 'branch' ? const {'stem', 'cap'} : null,
        ),
      ];
    case 'fairy':
      // Hovering, her wings up behind her; for the icon, her face and what
      // grows on it, they are laid back (spread, they fill its corners).
      final (_, turns) = FairyRig(FairySpec(d))
          .local(FairyPose(wings: const FairyWings(back: 1.25, lift: -0.35)));
      return [
        MonsterView(
          yaw: icon ? 0.25 : 0.35,
          pitch: icon ? 0 : -0.05,
          fov: 30,
          turns: icon ? turns : const {},
          move: icon ? null : const ('idle', 0),
          core: icon ? const {'hair', 'ears'} : null,
        ),
      ];
    case 'junkApe':
      // (Its icon: the face, its shoulders running out of it.)
      return [
        MonsterView(
          yaw: icon ? 0.45 : 0.35,
          pitch: icon ? -0.05 : 0,
          fov: 35,
          fill: icon ? 0.76 : monsterPictureFill,
          move: const ('idle', 0),
          cut: icon ? null : ('body', Vector3.zero()),
          core: icon
              ? const {
                  'skull', 'face', 'brow', 'crown', 'jaw', 'neck', //
                  'cheek_L', 'cheek_R',
                }
              : null,
        ),
      ];
    case 'junkSnake':
      // Reared up, its hood spread.
      return [
        MonsterView(
          yaw: icon ? 0.35 : 0.5,
          pitch: icon ? 0 : -0.15,
          fov: 35,
          move: const ('battleIdle', 0),
          core: icon
              ? const {
                  'skull', 'crown', 'snout', 'lip', 'cheek_L', 'cheek_R', //
                  'eye_L', 'eye_R', 'fang_L', 'fang_R', 'tongue',
                  'jaw_side_L', 'jaw_side_R', 'jaw_bone', 'jaw_lip',
                  'hood_0_L', 'hood_0_R', 'hood_1_L', 'hood_1_R',
                }
              : null,
        ),
      ];
    case 'junkBird':
      // Its wings shut; the icon its hooked head, side on.
      return [
        MonsterView(
          yaw: icon ? 0.8 : 0.6,
          pitch: 0,
          fov: 35,
          move: const ('idle', 0),
          core: icon
              ? const {
                  'skull', 'crown', 'beak', 'beak_top', 'beak_low', //
                  'eye_L', 'eye_R', 'brow_L', 'brow_R',
                  'neck_tyre_2', 'neck_tyre_3',
                }
              : null,
        ),
      ];
    case 'junkCat':
      // Stood on all fours, turned to show its length; the icon its face
      // and ears.
      return [
        MonsterView(
          yaw: icon ? 0.45 : 0.75,
          pitch: icon ? 0 : -0.08,
          fov: 35,
          move: const ('idle', 0),
          core: icon
              ? const {
                  'skull', 'crown', 'muzzle', 'nose', 'jaw', 'jaw_bar', //
                  'cheek_L', 'cheek_R', 'eye_L', 'eye_R', 'ear_L', 'ear_R',
                  'fang_L', 'fang_R',
                }
              : null,
        ),
      ];
    case 'junkDog':
      // Stood on all fours, turned to show its length; the icon its face
      // and ears.
      return [
        MonsterView(
          yaw: icon ? 0.45 : 0.75,
          pitch: icon ? 0 : -0.08,
          fov: 35,
          move: const ('idle', 0),
          core: icon
              ? const {
                  'skull', 'crown', 'nose', 'jaw', 'jaw_bumper', //
                  'cheek_L', 'cheek_R', 'eye_L', 'eye_R', 'ear_L', 'ear_R',
                }
              : null,
        ),
      ];
    default:
      final rig = SpiderRig(SpiderSpec(d));
      return [
        for (final legs in _drawnUp(rig.spec.legs, rig.restFoot))
          MonsterView(
            yaw: icon ? 0.12 : 0.3,
            pitch: -0.2,
            fov: 40,
            // (Very long legs run off the bottom, under its jaws.)
            core: icon ? const {'front', 'jawL', 'jawR', 'abdomen'} : null,
            fill: icon ? 0.75 : monsterPictureFill,
            cut: (
              'body',
              Vector3(0, -1.5 * rig.spec.jawLength, rig.spec.jawLeft.z),
            ),
            near: 1.4,
            turns: rig
                .local(
                  SpiderPose(
                    pitch: 0.1,
                    abdomenPitch: 0.25,
                    jaws: 0.4,
                    palps: 0.1,
                    legs: legs,
                  ),
                )
                .$2,
          ),
      ];
  }
}

/// What is drawn for [d]'s [kind]: the icon leaves out a rat's whiskers
/// (at its size they are a grey haze, and their reach would make the
/// rat itself small).
MonsterDesign monsterPictured(MonsterDesign d, String kind) =>
    d.type == 'rat' && kind == 'icon'
    ? MonsterKit.repair(ratType.slot('whiskers')!.setIn(d, 'none'))
    : d;

/// Ways to draw the legs up under it, knees high and feet close in, the
/// front pair out to the sides, clear of the face: how steep suits a
/// design depends on how long its legs are.
Iterable<Map<String, LegCommand>> _drawnUp(
  List<LegSpec> legs,
  Map<String, Vector3> restFoot,
) sync* {
  for (final thigh in const [0.6, 0.8, 1.0, 1.2, 1.35]) {
    for (final shin in const [0.9, 1.1, 1.25, 1.4]) {
      yield {
        for (final l in legs)
          l.suffix: LegCommand(
            restFoot[l.suffix]!,
            weight: 1,
            angles: LegAngles(l.restYaw.clamp(1.1, 2.6), thigh, -shin, -1.5),
          ),
      };
    }
  }
}

/// Holds [m] as [v] says, seen from there: [m]'s own node in [stand],
/// turned for a camera looking down -Z ([frameMonster]).
void _hold(Monster m, Node stand, MonsterView v) {
  if (v.move case (final id, final t)?) {
    m.pose(id, t);
  } else {
    for (final j in m.model.joints) {
      m.joints[j.name]!.rotation = v.turns[j.name] ?? Quaternion.identity();
    }
  }
  stand.rotation = iconTurn(yaw: v.yaw, pitch: v.pitch);
}

/// Holds [m] in [stand] the way of [views] that shows it biggest (its
/// camera is the nearest); that camera.
Camera frameMonster(Monster m, Node stand, List<MonsterView> views) {
  if (views.first.core != null) return _frameCore(m, stand, views);
  (MonsterView, Camera)? whole, cut;
  for (final v in views) {
    _hold(m, stand, v);
    final corners = [for (final (_, c) in monsterCorners(m, stand)) ...c];
    final w = _fit(corners, v.fov);
    if (whole == null || w.position.z < whole.$2.position.z) whole = (v, w);
    if (v.cut == null) continue;
    final c = _cutCamera(m, stand, v, corners);
    if (c != null && (cut == null || c.position.z < cut.$2.position.z)) {
      cut = (v, c);
    }
  }
  final best =
      cut != null && cut.$2.position.z * cut.$1.near <= whole!.$2.position.z
      ? cut
      : whole!;
  _hold(m, stand, best.$1);
  return best.$2;
}

/// How much of an icon a monster's middle must cover at 32 pixels for the
/// first way of holding it to do (else the way that covers most).
const _enough = 0.4;

/// [frameMonster] for an icon with a middle ([MonsterView.core]): the
/// first of [views] whose middle covers [_enough] of it, or the one whose
/// middle covers the most.
Camera _frameCore(Monster m, Node stand, List<MonsterView> views) {
  (MonsterView, Camera, double)? best;
  for (final v in views) {
    _hold(m, stand, v);
    final pieces = monsterCorners(m, stand), joints = _joints(m, stand);
    final cam = _fit(
      [
        for (final (p, c) in pieces)
          if (v.core!.contains(p.name)) ...c,
        for (final n in v.core!)
          if (joints[n] case final j?) j.getTranslation(),
      ],
      v.fov,
      fill: v.fill,
      nearest: [
        for (final (_, c) in pieces)
          for (final p in c) p.z,
      ].reduce(math.max),
    );
    final share = _coreShare(pieces, v, cam);
    if (best == null || share > best.$3) best = (v, cam, share);
    if (share >= _enough) break;
  }
  _hold(m, stand, best!.$1);
  return best.$2;
}

/// How much of a 32-pixel icon through [cam] shows [v]'s middle, not
/// hidden behind the rest (0 to 1).
double _coreShare(
  List<(MonsterPiece, List<Vector3>)> pieces,
  MonsterView v,
  Camera cam,
) {
  const n = 32;
  final depth = Float64List(n * n)..fillRange(0, n * n, double.infinity);
  final core = Uint8List(n * n);
  final t = math.tan(v.fov / 2 * math.pi / 180), at = cam.position;
  for (final (p, c) in pieces) {
    final mark = v.core!.contains(p.name) ? 1 : 0;
    final xy = [
      for (final q in c)
        Vector3(
          (1 + (q.x - at.x) / (t * (at.z - q.z))) * n / 2,
          (1 - (q.y - at.y) / (t * (at.z - q.z))) * n / 2,
          at.z - q.z,
        ),
    ];
    final idx = p.mesh.indices;
    for (var i = 0; i + 2 < idx.length; i += 3) {
      final a = xy[idx[i]], b = xy[idx[i + 1]], d = xy[idx[i + 2]];
      final area = (b.x - a.x) * (d.y - a.y) - (b.y - a.y) * (d.x - a.x);
      if (area.abs() < 1e-9) continue;
      final x0 = math.max(0, [a.x, b.x, d.x].reduce(math.min).floor());
      final x1 = math.min(n - 1, [a.x, b.x, d.x].reduce(math.max).ceil());
      final y0 = math.max(0, [a.y, b.y, d.y].reduce(math.min).floor());
      final y1 = math.min(n - 1, [a.y, b.y, d.y].reduce(math.max).ceil());
      for (var y = y0; y <= y1; y++) {
        for (var x = x0; x <= x1; x++) {
          final px = x + 0.5, py = y + 0.5;
          final u =
              ((px - a.x) * (d.y - a.y) - (py - a.y) * (d.x - a.x)) / area;
          final w =
              ((b.x - a.x) * (py - a.y) - (b.y - a.y) * (px - a.x)) / area;
          if (u < 0 || w < 0 || u + w > 1) continue;
          final z = a.z + (b.z - a.z) * u + (d.z - a.z) * w;
          if (z < depth[y * n + x]) {
            depth[y * n + x] = z;
            core[y * n + x] = mark;
          }
        }
      }
    }
  }
  return core.fold(0, (sum, c) => sum + c) / (n * n);
}

/// Each joint's matrix as [stand] holds [m].
Map<String, Matrix4> _joints(Monster m, Node stand) {
  final out = <String, Matrix4>{};
  Matrix4 own(Node n) => Matrix4.compose(n.position, n.rotation, n.scale);
  final root = own(stand) * own(m.root) as Matrix4;
  for (final j in m.model.joints) {
    out[j.name] =
        (j.parent == null ? root : out[j.parent]!) * own(m.joints[j.name]!)
            as Matrix4;
  }
  return out;
}

/// Every corner of [m]'s pieces as [stand] holds it, bent skins and all.
List<(MonsterPiece, List<Vector3>)> monsterCorners(Monster m, Node stand) {
  final model = m.model, joints = _joints(m, stand);
  final all = <(MonsterPiece, List<Vector3>)>[];
  for (final p in model.pieces) {
    final out = <Vector3>[];
    all.add((p, out));
    final pos = p.mesh.positions, skin = p.skin;
    final at = model.joint(p.joint).bind;
    final bones = [
      if (skin != null)
        for (final j in skin.joints)
          joints[j]! * Matrix4.translation(-model.joint(j).bind) as Matrix4,
    ];
    for (var i = 0; i + 2 < pos.length; i += 3) {
      final v = Vector3(pos[i], pos[i + 1], pos[i + 2]);
      if (skin == null) {
        out.add(joints[p.joint]!.transformed3(v));
        continue;
      }
      v.add(at);
      final s = Vector3.zero();
      for (var k = i ~/ 3 * 4; k < i ~/ 3 * 4 + 4; k++) {
        final w = skin.weight[k];
        if (w > 0) s.add(bones[skin.index[k]].transformed3(v) * w);
      }
      out.add(s);
    }
  }
  return all;
}

/// How much of a picture the monster spans (the rest: an even margin).
const monsterPictureFill = 0.92;

/// The nearest camera with every one of [corners] that shows above [v]'s
/// cut in view (null: none settles).
Camera? _cutCamera(
  Monster m,
  Node stand,
  MonsterView v,
  List<Vector3> corners,
) {
  final cut = v.cut!;
  final floor = _joints(m, stand)[cut.$1]!.transformed3(cut.$2);
  final k = math.tan(v.fov / 2 * math.pi / 180);
  final shown = [
    for (final c in corners)
      if (c.y >= floor.y) c,
  ];
  // (What hangs under the cut may still show beside it: those corners
  // count too, till none is left that shows and was not counted.)
  for (var i = 0; i < 12; i++) {
    final cam = _fit(shown, v.fov, floor: floor);
    final p = cam.position;
    final more = [
      for (final c in corners)
        if (c.y < floor.y &&
            c.y > p.y - k * (p.z - c.z) &&
            (c.x - p.x).abs() > k * monsterPictureFill * (p.z - c.z) * 1.001)
          c,
    ];
    if (more.isEmpty) return cam;
    shown.addAll(more);
  }
  return null;
}

/// The nearest camera with [points] in its picture; with [floor], its
/// bottom edge is there and the points say nothing about it.
Camera _fit(
  List<Vector3> points,
  double fov, {
  Vector3? floor,
  double fill = monsterPictureFill,
  double? nearest,
}) {
  final t = math.tan(fov / 2 * math.pi / 180), k = t * fill;
  // (A corner is inside when |x - px| <= k (pz - z): straight lines in px
  // and pz, so the nearest camera is found at once.)
  var x0 = -double.infinity, x1 = double.infinity;
  var y0 = -double.infinity, y1 = double.infinity;
  var near = -double.infinity;
  for (final p in points) {
    x0 = math.max(x0, p.x + k * p.z);
    x1 = math.min(x1, p.x - k * p.z);
    y0 = math.max(y0, p.y + k * p.z);
    if (floor == null) y1 = math.min(y1, p.y - k * p.z);
    near = math.max(near, p.z);
  }
  if (nearest != null) near = math.max(near, nearest);
  // (py >= y0 - k pz; py <= y1 + k pz, or floor.y + t (pz - floor.z).)
  final ky = floor == null ? k : t;
  if (floor != null) y1 = floor.y - t * floor.z;
  final size = math.max(near.abs(), 1e-3);
  final z = [
    (x0 - x1) / (2 * k),
    (y0 - y1) / (k + ky),
    near + 0.02 * size,
  ].reduce(math.max);
  final low = y0 - k * z, high = y1 + ky * z;
  return Camera(fov: fov, near: math.max((z - near) * 0.5, 1e-4))
    ..position = Vector3(
      (x0 + x1) / 2,
      // (A cut one keeps its top at the top: more of it shows below.)
      floor == null ? (low + high) / 2 : low,
      z,
    );
}

/// [model]'s picture of [kind] (`picture`, `icon`), [size] pixels square,
/// transparent behind it; the caller disposes it.
Future<ui.Image> monsterImage(
  MonsterModel model,
  String kind, {
  required int size,
}) => GraphicsSafety.gpuWork(() async {
  final m = await instantiateMonster(model);
  try {
    // (The picture is of the monster, framed on it: sparks off it would
    // be cut at the edge, and are specks in an icon.)
    m.effectsShown = false;
    final stand = Node(name: 'picture', children: [m.root]);
    final cam = frameMonster(m, stand, monsterViews(model.design, kind));
    final scene = Scene(sky: 0x00000000, fogNear: 200, fogFar: 400)
      ..root.add(stand);
    return await renderPicture(
      GpuRenderer(),
      scene,
      cam,
      // (Drawn at the picture's own size: a PS1 pixel is a pixel of it.)
      GraphicsSafety.stage(model.look)
          .copyWith(lowRes: 0, drawDistance: math.max(40, cam.position.z * 3)),
      size,
      size,
    );
  } finally {
    m.dispose();
  }
});

/// The looks a monster's pictures are made in, whichever look its .glb is
/// exported in.
final monsterPictureLooks = [
  for (final id in monsterPictureLookIds) FacetLook.named(id),
];

/// [d]'s pictures as PNGs, by what replaces `.glb` in their names
/// ([monsterPictureSuffix]): the picture and the icons in each of
/// [monsterPictureLooks]. The models are built by [build] (off the UI
/// thread), the pictures drawn on this one (the graphics need it).
Future<Map<String, Uint8List>> monsterPictures(
  MonsterDesign d, {
  Future<MonsterModel> Function(MonsterDesign d, FacetLook look)? build,
}) async {
  build ??= (d, look) =>
      runInBackground(buildMonsterJob, (d.toJson(), look.index));
  final out = <String, Uint8List>{};
  final whole = MonsterKit.repair(d);
  for (final look in monsterPictureLooks) {
    final built = <MonsterDesign, MonsterModel>{};
    for (final kind in const ['picture', 'icon']) {
      final shown = monsterPictured(whole, kind);
      final model = built[shown] ??= await build(shown, look);
      final img = await monsterImage(
        model,
        kind,
        size: monsterPictureSizes[kind]!,
      );
      out[monsterPictureSuffix(kind, look.name)] = await pngOf(img);
      if (kind == 'icon') {
        final n = monsterPictureSizes['icon32']!;
        final px = await img.toByteData(
          format: ui.ImageByteFormat.rawStraightRgba,
        );
        out[monsterPictureSuffix('icon32', look.name)] = argbToPng(
          shrinkPicture(px!.buffer.asUint8List(), img.width, n),
          n,
          n,
        );
      }
      // (Never drawn on screen: safe to free at once.)
      img.dispose();
    }
  }
  return out;
}

/// A square picture ([rgba], straight alpha, [from] pixels across) made
/// [to] across ([from] a multiple of it), as opaque-to-clear ARGB: each
/// pixel the average of all it covers, in linear light and by how solid
/// each is, so neither the clear ground nor dark lines dirty the edges.
Uint32List shrinkPicture(Uint8List rgba, int from, int to) {
  final k = from ~/ to;
  final light = [
    for (var v = 0; v < 256; v++) math.pow(v / 255, 2.2).toDouble(),
  ];
  final out = Uint32List(to * to);
  for (var y = 0; y < to; y++) {
    for (var x = 0; x < to; x++) {
      var a = 0;
      final sum = [0.0, 0.0, 0.0];
      for (var j = y * k; j < (y + 1) * k; j++) {
        for (var i = x * k; i < (x + 1) * k; i++) {
          final o = (j * from + i) * 4, w = rgba[o + 3];
          a += w;
          for (var c = 0; c < 3; c++) {
            sum[c] += light[rgba[o + c]] * w;
          }
        }
      }
      if (a == 0) continue;
      int channel(int c) =>
          (math.pow(sum[c] / a, 1 / 2.2) * 255).round().clamp(0, 255);
      out[y * to + x] =
          (a / (k * k)).round() << 24 |
          channel(0) << 16 |
          channel(1) << 8 |
          channel(2);
    }
  }
  return out;
}
