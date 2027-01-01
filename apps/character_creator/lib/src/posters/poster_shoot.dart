// The poster's photography: a character held in a pose, a car or a ride,
// each rendered alone on a clear ground from the angle a layout asks for
// and cut to what was drawn, so a layout can place it like a cut-out. A
// layout's whole "photo" (a backdrop, a Locker picture) and a film or
// signal look (video_kit) over it are made here too.
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:app_shell/app_shell.dart';
import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:ride_kit/ride_kit.dart';
import 'package:room_kit/room_kit.dart'
    show
        RoomDesign,
        RoomObjectType,
        buildRoomModel,
        foodObjects,
        instantiateRoom,
        objectNode,
        roomSkyOn;
import 'package:video_kit/video_kit.dart';

import 'poster_design.dart' show PosterDish;

import '../backdrops/backdrop.dart';
import '../cars/car_render.dart' show buildCarJob;
import '../moves/moves.dart';
import '../moves/rig.dart';
import '../moves_picker.dart' show portraitPoseById;
import '../portraits.dart' show renderPicture;
import '../render.dart' show buildModelJob;
import '../rooms/room_stage.dart' show roomScene;
import '../weapons/weapon_render.dart' show WeaponDisplay, weaponFaceYaw;

/// A rendered subject cut to what was drawn, and where on it the feet
/// (the lowest drawn point's middle) are, as a share of its size.
class Cutout {
  Cutout(this.image, this.foot, [this.metres = 1.7, this.marks = const {}]);
  final ui.Image image;
  final ui.Offset foot;

  /// Points on the ground worked out in 3D and seen from the shot, as
  /// shares of the cut's size (they may lie outside it): a car's
  /// 'shadow' (its footprint's corners).
  final Map<String, List<ui.Offset>> marks;

  /// How tall the subject stands (metres): a child is drawn smaller.
  final double metres;
  double get aspect => image.width / image.height;
}

/// The angle a subject is seen from: [yaw] round it (0: its front, pi:
/// its back), [pitch] (negative: from above), [fov] the lens.
class ShotView {
  const ShotView(this.yaw, this.pitch, {this.fov = 24});
  final double yaw, pitch, fov;
}

/// Builds models on this thread ([inline]: tests and tools) or in the
/// background, keeping the last few.
class PosterModels {
  PosterModels({this.inline = false});
  final bool inline;
  final _chars = <String, Future<FacetModel>>{};
  final _cars = <String, Future<CarModel>>{};

  Future<FacetModel> character(CharacterDesign d, FacetLook look) {
    final job = (d.toJson(), look.index);
    final key = '${look.index}|${d.toJson()}';
    return _keep(
      _chars,
      key,
      () => inline
          ? Future.sync(() => buildModelJob(job))
          : runInBackground(buildModelJob, job),
    );
  }

  Future<CarModel> car(CarDesign d) {
    final job = d.toJson();
    return _keep(
      _cars,
      '$job',
      () => inline
          ? Future.sync(() => buildCarJob(job))
          : runInBackground(buildCarJob, job),
    );
  }

  Future<T> _keep<T>(
    Map<String, Future<T>> m,
    String key,
    Future<T> Function() make,
  ) {
    final f = m.remove(key) ?? make();
    m[key] = f;
    f.catchError((Object _) {
      m.remove(key);
      return Future<T>.error('');
    }).ignore();
    while (m.length > 6) {
      m.remove(m.keys.first);
    }
    return f;
  }
}

/// The light characters are shot in: soft, from the front and above.
Scene _scene() => Scene(
  sky: 0x00000000,
  ambient: 0xFFB8B6B4,
  sunDirection: Vector3(0.35, -0.75, -0.55),
  sunColor: 0xFF5E5A52,
  fogNear: 80,
  fogFar: 120,
);

/// A camera at [v] round the box [b] (minX, minY, minZ, maxX, maxY,
/// maxZ), far enough for all of it to fit.
Camera _frame(List<double> b, ShotView v) {
  final c = Vector3((b[0] + b[3]) / 2, (b[1] + b[4]) / 2, (b[2] + b[5]) / 2);
  final r =
      math.sqrt(
        math.pow(b[3] - b[0], 2) +
            math.pow(b[4] - b[1], 2) +
            math.pow(b[5] - b[2], 2),
      ) /
      2;
  final cam = Camera(yaw: v.yaw, pitch: v.pitch, fov: v.fov, near: 0.05);
  final dist = r / math.sin(v.fov / 2 * math.pi / 180) * 1.02;
  cam.position = c - cam.forward * dist;
  return cam;
}

/// The render the poster's subjects are drawn with: the look's own, at
/// [lines] lines, with no fog.
RenderOptions posterRender(FacetLook look, int lines) => look.render.copyWith(
  fog: false,
  lowRes: look.render.lowRes == 0 ? 0 : lines,
);

/// Cuts [img] to its drawn pixels (a margin of [pad] pixels round them);
/// disposes [img].
Future<Cutout> cutOut(
  ui.Image img, {
  int pad = 2,
  double metres = 1.7,
  Map<String, List<ui.Offset>> marks = const {},
}) async {
  final w = img.width, h = img.height;
  final px = (await img.toByteData())!;
  var x0 = w, y0 = h, x1 = -1, y1 = -1;
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      if (px.getUint8((y * w + x) * 4 + 3) > 8) {
        if (x < x0) x0 = x;
        if (x > x1) x1 = x;
        if (y < y0) y0 = y;
        if (y > y1) y1 = y;
      }
    }
  }
  if (x1 < 0) {
    return Cutout(img, const ui.Offset(0.5, 1), metres, {
      for (final e in marks.entries)
        e.key: [for (final p in e.value) p.scale(1 / w, 1 / h)],
    });
  }
  // (The feet: the middle of the drawn pixels in the lowest few rows.)
  var sx = 0, n = 0;
  for (var y = math.max(y0, y1 - 3); y <= y1; y++) {
    for (var x = x0; x <= x1; x++) {
      if (px.getUint8((y * w + x) * 4 + 3) > 8) {
        sx += x;
        n++;
      }
    }
  }
  x0 = math.max(0, x0 - pad);
  y0 = math.max(0, y0 - pad);
  x1 = math.min(w - 1, x1 + pad);
  y1 = math.min(h - 1, y1 + pad);
  final cw = x1 - x0 + 1, ch = y1 - y0 + 1;
  final rec = ui.PictureRecorder();
  ui.Canvas(rec).drawImageRect(
    img,
    ui.Rect.fromLTWH(
      x0.toDouble(),
      y0.toDouble(),
      cw.toDouble(),
      ch.toDouble(),
    ),
    ui.Rect.fromLTWH(0, 0, cw.toDouble(), ch.toDouble()),
    ui.Paint()..filterQuality = ui.FilterQuality.none,
  );
  final pic = rec.endRecording();
  final out = await pic.toImage(cw, ch);
  pic.dispose();
  img.dispose();
  return Cutout(
    out,
    ui.Offset(((n == 0 ? cw / 2 : sx / n - x0) / cw), 1 - pad / ch),
    metres,
    {
      for (final e in marks.entries)
        e.key: [
          for (final p in e.value)
            ui.Offset((p.dx - x0) / cw, (p.dy - y0) / ch),
        ],
    },
  );
}

/// Holds [c] in [poseId] (a portrait pose, or one of [posterPoses]) and
/// skins it.
void holdPose(FacetCharacter c, String poseId) => _hold(c, poseId);

void _hold(FacetCharacter c, String poseId) {
  final own = posterPoses[poseId];
  final pose = portraitPoseById(poseId) ?? portraitPoseById('stand')!;
  final move =
      _posterMoves[own?.$1] ??
      moveById(own?.$1 ?? pose.move) ??
      moveById('idle')!;
  final rig = Character(
    'human',
    c.root,
    c.joints,
    c.rest,
    c.hipsY,
    liftRef: FacetCharacter.liftRef,
  );
  final clip = buildClip(move, rig);
  // (A move laid over the upper body: built first, as building poses
  // the figure.)
  final over = own == null ? null : moveById(own.$3);
  AnimationClip? top;
  if (own != null && over != null) {
    final names = {
      for (final j in _upper)
        if (c.joints[j] != null) c.joints[j]!: j,
    };
    final full = buildClip(over, rig);
    top = AnimationClip(over.id, [
      for (final ch in full.channels)
        if (names.containsKey(ch.target)) ch,
    ], duration: full.duration);
  }
  restPose(rig);
  clip.apply(own?.$2 ?? pose.at);
  top?.apply(own!.$4);
  c.animate(0);
}

/// [d] held in [poseId] (a portrait pose, or one of [posterPoses]), seen
/// from [v], [size] pixels before cutting. What it carries in its hands
/// is put in them; with a vape wand held, the cut's 'mouth' mark is where
/// its lips are (for a layout to blow a cloud from).
Future<Cutout> shootCharacter(
  PosterModels models,
  CharacterDesign d,
  FacetLook look,
  String poseId,
  ShotView v, {
  int size = 900,
  int lines = 480,
}) async {
  final model = await models.character(d, look);
  final c = await instantiateFacet(model);
  final held = <Weapon>[];
  try {
    for (final w in [d.rightHand, d.leftArm, d.leftHand]) {
      final m = w == null ? null : buildWeaponModel(w);
      if (m == null) continue;
      final weapon = await instantiateWeapon(m);
      held.add(weapon);
      attachWeapon(c, weapon, left: identical(w, d.leftHand));
    }
    _hold(c, poseId);
    final scene = _scene()..root.add(c.root);
    final b = boundsOf(c.root)!;
    final cam = _frame(b, v);
    final img = await renderPicture(
      GpuRenderer(),
      scene,
      cam,
      posterRender(look, lines),
      size,
      size,
    );
    final marks = <String, List<ui.Offset>>{};
    if (d.rightHand?.weaponTypeOf?.kind == WeaponKind.vape) {
      // (The lips: just ahead of the head joint, scaled to the figure.)
      final head = c.joints['head'];
      final k = (b[4] - b[1]) / 1.7;
      Vector3? lips;
      c.root.visit(Matrix4.identity(), (n, world) {
        if (identical(n, head)) {
          lips = world.transformed3(Vector3(0, -0.01 * k, 0.14 * k));
        }
      });
      final p = lips == null ? null : _project(cam, lips!, size);
      if (p != null) marks['mouth'] = [p];
    }
    return await cutOut(img, metres: b[4] - b[1], marks: marks);
  } finally {
    for (final w in held) {
      w.dispose();
    }
    c.dispose();
  }
}

/// Where a figure is put with a car: sitting on the bonnet's leading
/// edge (facing the way the car does), leaning back against its side, or
/// standing free beside it.
enum CarSpot { bonnet, side, beside }

/// A place a car and a figure are shot in: a room or an outdoor area
/// (room_kit), where in it the car stands ([x], [z]: metres from its
/// middle) and which way it faces ([turn]: 0 faces +z).
class PosterSetting {
  const PosterSetting(
    this.id,
    this.label,
    this.room, {
    this.x = 0,
    this.z = 0,
    this.turn = 0,
  });
  final String id, label;
  final RoomDesign Function() room;
  final double x, z, turn;
}

/// A car and a figure shot together (one scene, one camera): where the
/// figure is ([spot]), the pose it holds, the angle ([view]: yaw 0 sees
/// the car's front). [side]: which side of the car the figure is on (1:
/// its left as the camera in front sees it); [along]: how far from the
/// car's middle toward its front (metres; the side and beside spots);
/// [out]: how far off its side (beside); [face]: the figure's own turn
/// on top of the spot's. [aspect]: the scene picture's width over its
/// height; [zoom]: how much closer than the whole of both; [aim]: the
/// camera's target moved right and up (metres).
class DuoShot {
  const DuoShot(
    this.spot,
    this.pose,
    this.view, {
    this.carPose,
    this.side = 1,
    this.along = 0,
    this.out = 0.5,
    this.face = 0,
    this.aspect = 1,
    this.zoom = 1,
    this.aim = (0, 0),
  });
  final CarSpot spot;
  final String pose;
  final ShotView view;
  final CarPose? carPose;
  final int side;
  final double along, out, face, aspect, zoom;
  final (double, double) aim;
}

/// A car and a figure shot together: cut out ([cut], its 'shadow' mark
/// the car's footprint) and, in a setting, the whole picture ([scene]).
class DuoCut {
  DuoCut(this.cut, this.scene);
  final Cutout cut;
  final ui.Image? scene;
}

/// Every triangle under [root] in world space (nine numbers each).
List<double> _triangles(Node root) {
  final out = <double>[];
  final v = Vector3.zero();
  root.visit(Matrix4.identity(), (n, world) {
    final m = n.mesh;
    if (m == null) return;
    final p = m.positions;
    for (final i in m.indices) {
      v.setValues(p[i * 3], p[i * 3 + 1], p[i * 3 + 2]);
      world.transform3(v);
      out
        ..add(v.x)
        ..add(v.y)
        ..add(v.z);
    }
  });
  return out;
}

/// The highest point of [tris] straight over ([x], [z]) (null: nothing
/// there).
double? _topAt(List<double> tris, double x, double z) {
  double? best;
  for (var i = 0; i < tris.length; i += 9) {
    final ax = tris[i], az = tris[i + 2];
    final bx = tris[i + 3], bz = tris[i + 5];
    final cx = tris[i + 6], cz = tris[i + 8];
    final d = (bz - cz) * (ax - cx) + (cx - bx) * (az - cz);
    if (d.abs() < 1e-9) continue;
    final u = ((bz - cz) * (x - cx) + (cx - bx) * (z - cz)) / d;
    final w = ((cz - az) * (x - cx) + (ax - cx) * (z - cz)) / d;
    if (u < 0 || w < 0 || u + w > 1) continue;
    final y = u * tris[i + 1] + w * tris[i + 4] + (1 - u - w) * tris[i + 7];
    if (best == null || y > best) best = y;
  }
  return best;
}

/// How far out [tris] reach at height [y]: to the side ([forward]
/// false; [side]: 1 toward +x) at [along] down the car, or to the front
/// at [along] across it (null: nothing there).
double? _reachAt(
  List<double> tris,
  double y,
  double along, {
  int side = 1,
  bool forward = false,
}) {
  // (The axis it reaches along, and the one [along] is measured on.)
  final o = forward ? 2 : 0, p = forward ? 0 : 2;
  double? best;
  for (var i = 0; i < tris.length; i += 9) {
    final ay = tris[i + 1], az = tris[i + p];
    final by = tris[i + 4], bz = tris[i + 3 + p];
    final cy = tris[i + 7], cz = tris[i + 6 + p];
    final d = (bz - cz) * (ay - cy) + (cy - by) * (az - cz);
    if (d.abs() < 1e-9) continue;
    final u = ((bz - cz) * (y - cy) + (cy - by) * (along - cz)) / d;
    final w = ((cz - az) * (y - cy) + (ay - cy) * (along - cz)) / d;
    if (u < 0 || w < 0 || u + w > 1) continue;
    final x =
        u * tris[i + o] + w * tris[i + 3 + o] + (1 - u - w) * tris[i + 6 + o];
    if (best == null || x * side > best * side) best = x;
  }
  return best;
}

/// [car] and [who] shot together as [shot] asks (see [DuoShot]): the
/// figure really sits on the bonnet or leans on the side (found on the
/// car's own shape, so it holds on every body), both drawn by one
/// camera. In [setting] the car stands in that room or area and the
/// whole picture comes back too.
Future<DuoCut> shootDuo(
  PosterModels models,
  CarDesign car,
  CharacterDesign? who,
  FacetLook look,
  DuoShot shot, {
  String? pose,
  PosterSetting? setting,
  int size = 1100,
  int lines = 560,
}) async {
  final carModel = await models.car(car);
  final vehicle = await instantiateCar(carModel);
  final c = who == null
      ? null
      : await instantiateFacet(await models.character(who, look));
  final view = setting == null
      ? null
      : await instantiateRoom(buildRoomModel(setting.room()));
  try {
    vehicle.pose = shot.carPose ?? CarPose.shut;
    // The car turned to face +z, standing on the ground with its middle
    // over the origin.
    final stand = Node(
      rotation: Quaternion.axisAngle(Vector3(0, 1, 0), -_carFront(carModel)),
      children: [vehicle.root],
    );
    final cb = boundsOf(stand)!;
    stand.position = Vector3(-(cb[0] + cb[3]) / 2, -cb[1], -(cb[2] + cb[5]) / 2);
    final halfLong = (cb[5] - cb[2]) / 2, halfWide = (cb[3] - cb[0]) / 2;
    final tris = _triangles(stand);
    // DEBUGPROFILE
    print('PROFILE ${car.body} L=${(halfLong*2).toStringAsFixed(2)} W=${(halfWide*2).toStringAsFixed(2)} H=${(cb[4]-cb[1]).toStringAsFixed(2)}: ${[for (var z = halfLong; z > halfLong - 1.6; z -= 0.08) (_topAt(tris, 0, z) ?? 0).toStringAsFixed(2)].join(' ')}');
    final figure = c?.root;
    if (c != null && figure != null) {
      // The bonnet's level (a little way back from the nose), then its
      // leading edge: the first place from the front nearly that high.
      // A car with no bonnet to sit on (a van's flat nose) is leant on.
      final level = _topAt(tris, 0, halfLong - 0.85) ?? 9;
      final sits = shot.spot == CarSpot.bonnet && level < 1.05;
      _hold(
        c,
        shot.spot == CarSpot.bonnet && !sits ? 'carLean' : pose ?? shot.pose,
      );
      final fb0 = boundsOf(figure)!;
      final k = (fb0[4] - fb0[1]) / 1.7;
      final turn = Quaternion.axisAngle(Vector3(0, 1, 0), shot.face);
      switch (shot.spot) {
        case CarSpot.bonnet when sits:
          var edge = halfLong - 0.85;
          for (var z = halfLong; z > halfLong - 0.85; z -= 0.02) {
            if ((_topAt(tris, 0, z) ?? 0) >= level - 0.1) {
              edge = z;
              break;
            }
          }
          final seatZ = edge - 0.1 * k;
          final seat = _topAt(tris, 0, seatZ) ?? level;
          // (The figure's own seat: the lowest of it right under its
          // hips.)
          Vector3? hips;
          figure.visit(Matrix4.identity(), (n, world) {
            if (identical(n, c.joints['hips'])) {
              hips = world.transformed3(Vector3.zero());
            }
          });
          final h = hips ?? Vector3(0, 0.9, 0);
          var under = h.y;
          final ft = _triangles(figure);
          for (var i = 0; i < ft.length; i += 3) {
            if ((ft[i] - h.x).abs() < 0.16 * k &&
                (ft[i + 2] - h.z).abs() < 0.12 * k &&
                ft[i + 1] < under) {
              under = ft[i + 1];
            }
          }
          figure
            ..rotation = turn
            ..position = Vector3(-h.x, seat - under + 0.004, seatZ - h.z);
        case CarSpot.bonnet:
          // (Its back on the nose, at hip height.)
          figure.rotation = turn;
          final fb = boundsOf(figure)!;
          final nose =
              _reachAt(tris, 0.8 * k, 0, forward: true) ?? halfLong;
          figure.position = Vector3(
            -(fb[0] + fb[3]) / 2,
            -fb[1],
            nose - fb[2] - 0.04,
          );
        case CarSpot.side:
          figure.rotation = Quaternion.axisAngle(
            Vector3(0, 1, 0),
            shot.side * math.pi / 2 + shot.face,
          );
          final fb = boundsOf(figure)!;
          final z = shot.along;
          // (The car's side at hip height, and the figure's own back.)
          final wall =
              _reachAt(tris, 0.8 * k, z, side: shot.side) ??
              shot.side * halfWide;
          final back = shot.side > 0 ? fb[0] : fb[3];
          figure.position = Vector3(
            wall - back - shot.side * 0.04,
            -fb[1],
            z - (fb[2] + fb[5]) / 2,
          );
        case CarSpot.beside:
          figure.rotation = turn;
          final fb = boundsOf(figure)!;
          figure.position = Vector3(
            shot.side * (halfWide + shot.out) - (fb[0] + fb[3]) / 2,
            -fb[1],
            shot.along - (fb[2] + fb[5]) / 2,
          );
      }
    }
    final both = Node(children: [stand, ?figure]);
    final b = boundsOf(both)!;
    Camera frame(double aspect) {
      final cam = _frame(b, shot.view);
      // (A tall picture sees less across: stand back for it.)
      final dist = (cam.position -
              Vector3((b[0] + b[3]) / 2, (b[1] + b[4]) / 2, (b[2] + b[5]) / 2))
          .length;
      final right = Vector3(math.cos(cam.yaw), 0, -math.sin(cam.yaw));
      cam.position +=
          cam.forward *
              (dist * (1 - math.max(1.0, 1 / aspect) / shot.zoom)) +
          right * shot.aim.$1 +
          Vector3(0, shot.aim.$2, 0);
      return cam;
    }

    // The cut-out: the two alone.
    final scene = _scene()..root.add(both);
    final cam = frame(1);
    final img = await renderPicture(
      GpuRenderer(),
      scene,
      cam,
      posterRender(look, lines),
      size,
      size,
    );
    final corners = [
      for (final (a, d) in [(1, 1), (1, -1), (-1, -1), (-1, 1)])
        _project(
          cam,
          Vector3(halfWide * 0.86 * d, 0, halfLong * 0.92 * a),
          size,
        ),
    ];
    final cut = await cutOut(
      img,
      metres: b[4] - b[1],
      marks: {if (corners.every((p) => p != null)) 'shadow': corners.cast()},
    );
    scene.root.children.clear();
    if (view == null || setting == null) return DuoCut(cut, null);
    // The whole picture: the two where the setting has the car.
    both
      ..rotation = Quaternion.axisAngle(Vector3(0, 1, 0), setting.turn)
      ..position = Vector3(setting.x, 0, setting.z);
    final d = view.model.design;
    final place = roomScene();
    roomSkyOn(place, d);
    place.root
      ..add(view.root)
      ..add(both);
    view.light(place);
    final wide = frame(shot.aspect);
    final turned = Quaternion.axisAngle(Vector3(0, 1, 0), setting.turn);
    wide
      ..yaw += setting.turn
      ..position =
          turned.rotated(wide.position) + Vector3(setting.x, 0, setting.z);
    view.cutawayAt(wide.position);
    final w = (size * math.min(1.0, shot.aspect)).round();
    final h = (size * math.min(1.0, 1 / shot.aspect)).round();
    final picture = await renderPicture(
      GpuRenderer(),
      place,
      wide,
      posterRender(look, (lines * h / size).round()),
      w,
      h,
    );
    place.root.children.clear();
    return DuoCut(cut, picture);
  } finally {
    view?.dispose();
    c?.dispose();
    vehicle.dispose();
  }
}

/// Poses only posters use (by id): each a move and its time for the
/// whole body, then a move and time laid over the upper body only.
/// 'walkVape': a stride, the right hand at the lips mid-draw (the vape
/// draw's arm, solved to the lips on every body). 'asleep': lying on its
/// side, dozed off. 'drawVape': standing, drawing on the wand (its
/// mouthpiece at the lips, breathing in). 'proneRead': lying on the
/// stomach across a bed, propped on the elbows, the head up to the
/// camera, the knees bent and the feet up behind, the right hand raised
/// by the face.
const posterPoses = <String, (String, double, String, double)>{
  'walkVape': ('walk', 0, 'vapeCast', 1.5),
  'standVape': ('idle', 0, 'vapeCast', 1.5),
  'drawVape': ('idle', 0, 'vapeCast', 1.0),
  'asleep': ('sleep', 0, 'sleep', 0),
  'proneRead': ('proneRead', 0, '', 0),
  'bonnetSit': ('bonnetSit', 0, '', 0),
  'carLean': ('carLean', 0, '', 0),
  'wheelSquat': ('squatLow', 0, 'openChest', 0.9),
};

/// The vape poses an ad's cast can take (id, label).
const posterVapePoses = [
  ('standVape', 'Blowing a cloud (vape)'),
  ('drawVape', 'Drawing in (vape)'),
];

/// Moves only posters hold (by id), keyed as posed.
final _posterMoves = <String, Move>{
  'proneRead': const Move('proneRead', 'Lying on the stomach, reading', 1, [
    (0, _proneRead),
    (1, _proneRead),
  ], loop: false),
  'bonnetSit': const Move('bonnetSit', 'Sitting on a bonnet', 1, [
    (0, _bonnetSit),
    (1, _bonnetSit),
  ], loop: false),
  'carLean': const Move('carLean', 'Leaning back on a car', 1, [
    (0, _carLean),
    (1, _carLean),
  ], loop: false),
  'wheelCheck': const Move('wheelCheck', 'Crouched at a wheel', 1, [
    (0, _wheelCheck),
    (1, _wheelCheck),
  ], loop: false),
};

/// Crouched low at a wheel: on the balls of the feet, one knee higher
/// than the other, leaning in, the right hand on the tyre, the left
/// forearm on the knee, the head tipped to look at the wheel.
const _wheelCheck = <String, (double, double, double)>{
  'spine': (24, 0, 0),
  'chest': (10, 0, 0),
  'neck': (6, 0, 0),
  'head': (12, 0, 6),
  'upperLegL': (-112, 0, 8),
  'lowerLegL': (138, 0, 0),
  'footL': (-26, 0, 0),
  'upperLegR': (-84, 0, -10),
  'lowerLegR': (132, 0, 0),
  'footR': (-40, 0, 0),
  'upperArmR': (-58, 0, -8),
  'lowerArmR': (-18, 0, 0),
  'upperArmL': (-30, 0, 14),
  'lowerArmL': (-70, 0, 0),
};

/// Sitting on a bonnet's edge: the thighs forward and a little down,
/// the shins hanging, the ankles crossed, the hands flat on the bonnet
/// beside the hips, the head tipped a little.
const _bonnetSit = <String, (double, double, double)>{
  'spine': (4, 0, 0),
  'chest': (2, 0, 0),
  'neck': (2, 0, 0),
  'head': (4, 0, 4),
  'upperLegL': (-76, 0, 5),
  'upperLegR': (-78, 0, -3),
  'lowerLegL': (82, 0, 0),
  'lowerLegR': (74, 0, 0),
  'footL': (14, 0, 0),
  'footR': (10, 0, 0),
  'upperArmL': (22, 0, 16),
  'lowerArmL': (-6, 0, 0),
  'upperArmR': (22, 0, -16),
  'lowerArmR': (-6, 0, 0),
};

/// Leaning back on a car's side: the weight on one leg, the other
/// crossed in front, the arms folded, the head turned to the camera.
const _carLean = <String, (double, double, double)>{
  'spine': (-4, 0, 0),
  'chest': (-3, 0, 0),
  'neck': (0, -10, 0),
  'head': (2, -16, 3),
  'upperLegL': (-10, 0, 2),
  'lowerLegL': (8, 0, 0),
  'upperLegR': (-16, 0, 8),
  'lowerLegR': (22, 0, 0),
  'upperArmL': (-34, 0, -22),
  'lowerArmL': (-96, 0, -30),
  'upperArmR': (-38, 0, 22),
  'lowerArmR': (-98, 0, 30),
};

const _proneRead = <String, (double, double, double)>{
  'hips': (84, 0, 0),
  'lift': (-0.62, 0, 0),
  'spine': (-16, 0, 0),
  'chest': (-20, 0, 0),
  'neck': (-14, 14, 0),
  'head': (-18, 20, 4),
  'upperArmL': (-38, -45, 8),
  'lowerArmL': (-95, 0, 0),
  'handL': (0, 0, 0),
  'upperArmR': (-42, 0, -12),
  'lowerArmR': (-135, 0, 0),
  'handR': (-10, 0, 0),
  'upperLegL': (4, 0, -5),
  'lowerLegL': (72, 0, 0),
  'upperLegR': (2, 0, 5),
  'lowerLegR': (88, 0, 0),
  'footL': (30, 0, 0),
  'footR': (30, 0, 0),
};

/// The joints an overlaid move sets: the head and the right arm (the
/// other arm keeps swinging with the stride).
const _upper = {'neck', 'head', 'upperArmR', 'lowerArmR', 'handR'};

/// The yaw (as [ShotView.yaw] counts it: 0 sees its front) of [m]'s front
/// shot: cars may face any way in their own space.
double _carFront(CarModel m) => m.shots['front']!.yaw;

/// [p] (world) as a pixel on a [size]-square picture from [cam], or null
/// behind it.
ui.Offset? _project(Camera cam, Vector3 p, int size) {
  final q = cam.view.transformed3(p);
  if (q.z > -cam.near) return null;
  final t = math.tan(cam.fov * math.pi / 360);
  final half = size / 2;
  return ui.Offset(half + q.x / -q.z / t * half, half - q.y / -q.z / t * half);
}

/// [m]'s footprint on the ground seen from [cam].
Map<String, List<ui.Offset>> _carMarks(CarModel m, Camera cam, int size) {
  final b = m.bounds;
  final ground = b[1];
  final fy = _carFront(m);
  final front = Vector3(math.sin(fy), 0, math.cos(fy));
  final side = Vector3(front.z, 0, -front.x);
  ui.Offset? at(Vector3 p) => _project(cam, p, size);
  final marks = <String, List<ui.Offset>>{};
  // (The footprint: the body's box on the ground, its corners turned
  // with the car.)
  final mid = Vector3((b[0] + b[3]) / 2, ground, (b[2] + b[5]) / 2);
  var halfLong = 0.0, halfWide = 0.0;
  for (final x in [b[0], b[3]]) {
    for (final z in [b[2], b[5]]) {
      final d = Vector3(x, ground, z) - mid;
      halfLong = math.max(halfLong, d.dot(front).abs());
      halfWide = math.max(halfWide, d.dot(side).abs());
    }
  }
  final corners = [
    for (final (a, c) in [(1, 1), (1, -1), (-1, -1), (-1, 1)])
      at(mid + front * (halfLong * 0.92 * a) + side * (halfWide * 0.86 * c)),
  ];
  if (corners.every((p) => p != null)) marks['shadow'] = corners.cast();
  return marks;
}

/// [d] seen from [v] (yaw 0: its front, pi/2: its right side...), in
/// [pose] (doors open, lights on; [lit]: low beam). With lights on, the
/// cut's 'lamps' marks are the lit lamps' pixels (the shot against the
/// same shot with the lights off), for a layout to make them glow.
Future<Cutout> shootCar(
  PosterModels models,
  CarDesign d,
  FacetLook look,
  ShotView v, {
  int size = 1000,
  int lines = 520,
  bool lit = false,
  CarPose? pose,
}) async {
  final model = await models.car(d);
  final car = await instantiateCar(model);
  try {
    final p =
        pose ??
        (lit
            ? const CarPose(
                {},
                CarLights(
                  beam: Beam.low,
                  fogs: false,
                  roof: false,
                  dials: true,
                ),
              )
            : CarPose.shut);
    final scene = Scene(sky: 0x00000000, fogNear: 80, fogFar: 120)
      ..root.add(car.root);
    final b = model.bounds;
    final cam = _frame(
      b,
      ShotView(_carFront(model) + v.yaw, v.pitch, fov: v.fov),
    );
    Future<ui.Image> shot() => renderPicture(
      GpuRenderer(),
      scene,
      cam,
      posterRender(look, lines),
      size,
      size,
    );
    final marks = _carMarks(model, cam, size);
    if (p.lights != CarLights.off) {
      car.pose = CarPose(p.open);
      final dark = await shot();
      car.pose = p;
      final img = await shot();
      marks['lamps'] = await _lampPixels(dark, img);
      dark.dispose();
      return await cutOut(img, marks: marks);
    }
    car.pose = p;
    return await cutOut(await shot(), marks: marks);
  } finally {
    car.dispose();
  }
}

/// The pixels where [lit] is much brighter than [dark] (the lit lamps),
/// at most every second pixel each way.
Future<List<ui.Offset>> _lampPixels(ui.Image dark, ui.Image lit) async {
  final a = (await dark.toByteData())!, b = (await lit.toByteData())!;
  final w = lit.width, h = lit.height;
  final out = <ui.Offset>[];
  for (var y = 0; y < h; y += 2) {
    for (var x = 0; x < w; x += 2) {
      final i = (y * w + x) * 4;
      if (b.getUint8(i + 3) < 128) continue;
      var d = 0;
      for (var k = 0; k < 3; k++) {
        d += b.getUint8(i + k) - a.getUint8(i + k);
      }
      if (d > 90) out.add(ui.Offset(x.toDouble(), y.toDouble()));
    }
  }
  return out;
}

/// A rider on [board]: [d] in [poseId] stood over the board, the board
/// kicked up at its nose a little (a trick caught in the air).
Future<Cutout> shootRider(
  PosterModels models,
  CharacterDesign d,
  ItemDesign board,
  FacetLook look,
  String poseId,
  ShotView v, {
  int size = 900,
  int lines = 480,
}) async {
  final model = await models.character(d, look);
  final c = await instantiateFacet(model);
  final ride = await instantiateRide(buildRideModel(board, look));
  try {
    final pose = portraitPoseById(poseId) ?? portraitPoseById('crouch')!;
    final move = moveById(pose.move) ?? moveById('idle')!;
    final rig = Character(
      'human',
      c.root,
      c.joints,
      c.rest,
      c.hipsY,
      liftRef: FacetCharacter.liftRef,
    );
    final clip = buildClip(move, rig);
    restPose(rig);
    clip.apply(pose.at);
    c.animate(0);
    final b = boundsOf(c.root)!;
    final rb = boundsOf(ride.root)!;
    // The board under the feet, along the stance (side on to the
    // character, as boards are ridden), its nose up a little.
    final holder = Node(name: 'board')
      ..position = Vector3(
        (b[0] + b[3]) / 2,
        b[1] - (rb[4] - rb[1]) - 0.03,
        (b[2] + b[5]) / 2,
      )
      ..rotation =
          Quaternion.axisAngle(Vector3(0, 1, 0), math.pi / 2) *
          Quaternion.axisAngle(Vector3(0, 0, 1), 0.22);
    holder.add(ride.root);
    final scene = _scene()
      ..root.add(c.root)
      ..root.add(holder);
    final all = boundsOf(scene.root)!;
    final img = await renderPicture(
      GpuRenderer(),
      scene,
      _frame(all, v),
      posterRender(look, lines),
      size,
      size,
    );
    return await cutOut(img, metres: all[4] - all[1]);
  } finally {
    c.dispose();
    ride.dispose();
  }
}

/// A product shot: the weapon [d] (a vape wand) standing on its own as
/// the Weapon Creator shows it, seen from [v] ([ShotView.yaw] 0: its
/// face, as the Creator's flat-side camera), in a bright studio light.
/// The cut's 'tip' mark is the middle of its top (where a vape wand's
/// mouthpiece is, for a layout to curl a wisp from).
Future<Cutout> shootProduct(
  WeaponDesign d,
  FacetLook look,
  ShotView v, {
  int size = 900,
  int lines = 520,
}) async {
  final model = buildWeaponModel(d);
  if (model == null) {
    // (Not a weapon this kit knows: an empty cut.)
    final rec = ui.PictureRecorder();
    ui.Canvas(rec);
    final pic = rec.endRecording();
    final blank = await pic.toImage(2, 2);
    pic.dispose();
    return Cutout(blank, const ui.Offset(0.5, 1), 0.2);
  }
  final show = WeaponDisplay(await instantiateWeapon(model));
  try {
    final scene = Scene(
      sky: 0x00000000,
      ambient: 0xFFC8C6C4,
      sunDirection: Vector3(0.45, -0.6, -0.65),
      sunColor: 0xFF6A665E,
      fogNear: 80,
      fogFar: 120,
    )..root.add(show.root);
    final b = boundsOf(show.root)!;
    final cam = _frame(b, ShotView(weaponFaceYaw + v.yaw, v.pitch, fov: v.fov));
    final img = await renderPicture(
      GpuRenderer(),
      scene,
      cam,
      posterRender(look, lines),
      size,
      size,
    );
    // (The mouthpiece: the point of the tip's triangles farthest from
    // the middle; with no tip, the top's middle.)
    final mouth = _mouthpiece(model);
    Vector3? at;
    if (mouth != null) {
      show.root.visit(Matrix4.identity(), (n, world) {
        if (identical(n, show.weapon.node)) at = world.transformed3(mouth);
      });
    }
    final top = _project(
      cam,
      at ?? Vector3((b[0] + b[3]) / 2, b[4], (b[2] + b[5]) / 2),
      size,
    );
    return await cutOut(
      img,
      metres: b[4] - b[1],
      marks: {
        if (top != null) 'tip': [top],
      },
    );
  } finally {
    show.dispose();
  }
}

/// The Room Creator food model [id] (null: not one).
RoomObjectType? posterFoodType(String id) {
  for (final t in foodObjects) {
    if (t.id == id) return t;
  }
  return null;
}

/// How much lower than a plate a tall food model is seen (a share of
/// the shot's pitch).
const _tallFood = {'fdBurger': 0.42, 'fdDrink': 0.38, 'fdFastTray': 0.85};

/// A food shot: the Room Creator food [d] (its look and colourway) on its
/// own, seen from [v] ([ShotView.yaw] 0: its front; a dish reads best
/// from above, [ShotView.pitch] about -0.6), in a warm, bright
/// restaurant light. The cut's 'top' mark is the middle of its top (for
/// a layout to curl steam from).
Future<Cutout> shootDish(
  PosterDish d,
  FacetLook look,
  ShotView v, {
  int size = 900,
  int lines = 560,
}) async {
  final t = posterFoodType(d.object);
  if (t == null) {
    final rec = ui.PictureRecorder();
    ui.Canvas(rec);
    final pic = rec.endRecording();
    final blank = await pic.toImage(2, 2);
    pic.dispose();
    return Cutout(blank, const ui.Offset(0.5, 1), 0.2);
  }
  final node = objectNode(
    t,
    state: {'alt': d.look == 1, 'look': d.look >= 2 ? d.look - 1 : 0},
    colourway: d.colourway.isEmpty ? null : d.colourway,
  );
  final scene = Scene(
    sky: 0x00000000,
    ambient: 0xFFC4BCB0,
    sunDirection: Vector3(0.35, -0.85, -0.4),
    sunColor: 0xFF7A7060,
    fogNear: 80,
    fogFar: 120,
  )..root.add(node);
  final b = boundsOf(node)!;
  // (Tall things, a burger or a glass, are seen from lower down.)
  final cam = _frame(
    b,
    ShotView(v.yaw, v.pitch * (_tallFood[d.object] ?? 1), fov: v.fov),
  );
  final img = await renderPicture(
    GpuRenderer(),
    scene,
    cam,
    posterRender(look, lines),
    size,
    size,
  );
  final top = _project(
    cam,
    Vector3((b[0] + b[3]) / 2, b[4], (b[2] + b[5]) / 2),
    size,
  );
  return cutOut(
    img,
    metres: b[4] - b[1],
    marks: {
      if (top != null) 'top': [top],
    },
  );
}

/// Where [m]'s mouthpiece ends (its own space), or null.
Vector3? _mouthpiece(WeaponModel m) {
  final pos = m.mesh.positions, idx = m.mesh.indices;
  final b = m.mesh.bounds;
  final mid = Vector3((b[0] + b[3]) / 2, (b[1] + b[4]) / 2, (b[2] + b[5]) / 2);
  Vector3? best;
  var far = -1.0;
  for (var t = 0; t < m.trianglePieces.length && t * 3 < idx.length; t++) {
    if (m.pieces[m.trianglePieces[t]].slot != WeaponSlot.tip) continue;
    for (var k = 0; k < 3; k++) {
      final i = idx[t * 3 + k] * 3;
      final p = Vector3(pos[i], pos[i + 1], pos[i + 2]);
      final d = (p - mid).length;
      if (d > far) {
        far = d;
        best = p;
      }
    }
  }
  return best;
}

/// [b] painted at [w] x [h] (its plates painted first).
Future<ui.Image> backdropImage(Backdrop b, int w, int h, {double t = 0}) async {
  final size = ui.Size(w.toDouble(), h.toDouble());
  await BackdropCache.instance.ensure(b, size, 540);
  final rec = ui.PictureRecorder();
  paintBackdrop(ui.Canvas(rec), size, b, t: t, lines: 540);
  final pic = rec.endRecording();
  final img = await pic.toImage(w, h);
  pic.dispose();
  return img;
}

/// The film and signal looks a poster's art can be put through (all of
/// video_kit's but the ones that need many frames).
List<VideoEffect> posterLooks() => [
  for (final e in allEffects())
    if (!const {'datamosh', 'feedback', 'slitscan'}.contains(e.id)) e,
];

/// The look [id] (null: none).
VideoEffect? posterLook(String id) {
  if (id.isEmpty) return null;
  for (final e in allEffects()) {
    if (e.id == id) return e;
  }
  return null;
}

typedef _LookJob = (String, Uint32List, int, int);

/// Runs a look on ARGB pixels (in the background).
(Uint32List, int, int) _runLook(_LookJob j) {
  final e = posterLook(j.$1)!;
  final out = runEffect(e, VideoFrame(j.$3, j.$4, j.$2), 0.37);
  return (out.pixels, out.width, out.height);
}

/// [img] put through the look [id] (as big as [img] again: its pixels
/// enlarged, kept square); disposes [img]. No look: [img] itself.
Future<ui.Image> applyLook(
  ui.Image img,
  String id, {
  bool inline = false,
}) async {
  if (posterLook(id) == null) return img;
  final w = img.width, h = img.height;
  final rgba = (await img.toByteData(
    format: ui.ImageByteFormat.rawStraightRgba,
  ))!;
  final argb = Uint32List(w * h);
  for (var i = 0; i < w * h; i++) {
    final r = rgba.getUint8(i * 4),
        g = rgba.getUint8(i * 4 + 1),
        b = rgba.getUint8(i * 4 + 2);
    argb[i] = 0xFF000000 | r << 16 | g << 8 | b;
  }
  final job = (id, argb, w, h);
  final (out, ow, oh) = inline
      ? _runLook(job)
      : await runInBackground(_runLook, job);
  final small = await imageFromArgb(premultiplied(out), ow, oh);
  final rec = ui.PictureRecorder();
  ui.Canvas(rec).drawImageRect(
    small,
    ui.Rect.fromLTWH(0, 0, ow.toDouble(), oh.toDouble()),
    ui.Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
    ui.Paint()..filterQuality = ui.FilterQuality.none,
  );
  final pic = rec.endRecording();
  final big = await pic.toImage(w, h);
  pic.dispose();
  small.dispose();
  img.dispose();
  return big;
}

/// Opaque ARGB pixels as `imageFromArgb` wants them (already
/// premultiplied: they are opaque).
Uint32List premultiplied(Uint32List px) => px;

/// Decodes PNG/JPEG [bytes] (a Locker picture).
Future<ui.Image> decodePicture(Uint8List bytes) async {
  final codec = await ui.instantiateImageCodec(bytes);
  final f = await codec.getNextFrame();
  codec.dispose();
  return f.image;
}
