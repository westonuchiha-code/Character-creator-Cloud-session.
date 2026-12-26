// Poster 16: a close-up of a dark-haired woman glancing back over her shoulder, a burning cigarette in her lips.
// Everything is in the one 3D scene: the Character Creator's woman, the Room Creator's burning cigarette
// (tbCigLit) set in her lips, and the Effects library's 2D smoke (its thin rising trail) on a card that stands in the scene at the cigarette's burning tip, facing the camera.
import 'dart:io';
import 'dart:typed_data';
import 'dart:math' as math;

import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/moves_vape.dart';
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_creator/src/portraits.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';
import 'package:vfx_kit/vfx_kit.dart' hide BlendMode;

const _out = '../out/p16';
double _env(String k, double d) => double.tryParse(Platform.environment[k] ?? '') ?? d;
String _s(String k, String d) => Platform.environment[k] ?? d;
Quaternion _rot(double x, double y, double z, double deg) => Quaternion.axisAngle(Vector3(x, y, z), deg * math.pi / 180);

CharacterDesign _who() {
  final base = castDesigns.firstWhere((d) => d.name == 'Lima');
  final d = base.copyWith(
    name: 'Glance',
    hair: _s('HAIR', 'himeCut'),
    top: _s('TOP', 'tee_boxy_oversized'),
    accessories: {PartSlot.ears: _s('EAR', 'ear_big_hoop')},
    colors: {
      ...base.colors,
      ColorChannel.skin: 0xFFF6DCC4,
      ColorChannel.hair: 0xFF16242A,
      ColorChannel.hairShade: 0xFF0A1216,
      ColorChannel.hairLight: 0xFF2F6A5E,
      ColorChannel.eye: 0xFF4E86A8,
      ColorChannel.top: 0xFF9A2A26,
      ColorChannel.earring: 0xFFE2B23A,
      ColorChannel.earring2: 0xFFE2B23A,
      ColorChannel.earMetal: 0xFFE2B23A,
    },
  );
  final j = d.toJson()..remove('clear')..remove('outer')..remove('socks');
  final f = j['face'] as Map;
  f['marks'] = <String>[];
  f['blushStyle'] = 'none';
  f['lips'] = _s('LIPS', 'full');
  f['lipColor'] = 0xFFD8684E;
  f['ears'] = true;
  return CharacterDesign.fromJson(j);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('poster 16 pictures', () async {
    await GpuRenderer.prepare();
    Directory(_out).createSync(recursive: true);
    const look = FacetLook.ps1;
    final d = _who();
    final c = await instantiateFacet(buildModelJob((d.toJson(), look.index)));
    final rig = Character('human', c.root, c.joints, c.rest, c.hipsY, liftRef: FacetCharacter.liftRef);
    final cue = cuePoint('mouth', rig)!;
    final hy = _env('HEADYAW', 70);
    final pose = <String, (double, double, double)>{
      'hips': (0, hy * _env('WHIPS', 0.25), 0),
      'spine': (0, hy * _env('WSPINE', 0.15), 0),
      'chest': (0, hy * _env('WCHEST', 0.2), 0),
      'neck': (_env('NECK', -6), hy * _env('WNECK', 0.15), 0),
      'head': (_env('HEAD', -10), hy * _env('WHEAD', 0.25), _env('HEADTILT', 0)),
      'upperArmL': (0, 0, 6),
      'upperArmR': (0, 0, -6),
    };
    final clip = buildClip(Move('glance', 'Glance', 1, [(0, pose), (1, pose)], loop: false), rig);
    restPose(rig);
    clip.apply(1);
    await c.setFaceState(FaceState.both(eyes: EyeState(open: _env('EOPEN', 0.7), lidIn: _env('LIDIN', 0.1), lidOut: _env('LIDOUT', 0.4)), brows: BrowState(raise: 0.1), mouth: MouthShape.curve, mouthCurve: 0.1, mouthOpen: 0, teeth: 0, blush: 0));

    // The Room Creator's burning cigarette, lifted out of a bare room and set in her lips.
    final room = await instantiateRoom(buildRoomModel(RoomDesign(name: 'x', width: 4, depth: 4, height: 2.5, floor: 'pkCarpet', walls: 'phPaperLilac', ceiling: 'phPaperCeiling',
        objects: const [PlacedObject(id: 'cig', type: 'tbCigLit', x: 2, z: 2)])));
    final cig = room.root.children.firstWhere((n) => n.name == 'obj_cig');
    room.root.children.remove(cig);
    // (As made it lies along x, pushed back 35 mm and turned on the table: undone so its mouth end is at 0.)
    cig.position = Vector3(_env('CIGBACK', 0.035), 0, 0);
    cig.rotation = Quaternion.identity();
    final untwist = Node(rotation: _rot(0, 1, 0, _env('CIGUNTURN', 23)))..children.add(cig);
    final k = _env('CIGSCALE', 1.5);
    final holder = Node(
      position: cue + Vector3(_env('CIGX', 0), _env('CIGY', 0), _env('CIGZ', -0.004)),
      rotation: _rot(0, 1, 0, _env('CIGYAW', -90)) * _rot(0, 0, 1, _env('CIGDROOP', -12)),
      scale: Vector3.all(k),
    )..children.add(untwist);
    c.joints['head']!.children.add(holder);
    c.animate(0);
    Matrix4? head, hold;
    c.root.visit(Matrix4.identity(), (n, w) {
      if (identical(n, c.joints['head'])) head = w.clone();
      if (identical(n, holder)) hold = w.clone();
    });
    // The burning tip: the cigarette's point furthest from her lips.
    final lipsW = head!.transformed3(cue.clone());
    var ember = lipsW.clone();
    c.root.visit(Matrix4.identity(), (n, w) {
      final m = n.mesh;
      if (m == null || !n.name.startsWith('cig_')) return;
      for (var i = 0; i < m.positions.length; i += 3) {
        final p = w.transformed3(Vector3(m.positions[i], m.positions[i + 1], m.positions[i + 2]));
        if ((p - lipsW).length > (ember - lipsW).length) ember = p;
      }
    });
    print('LIPS $lipsW EMBER $ember long ${(ember - lipsW).length}');
    final s = Scene(sky: 0xFF0E1A1C, ambient: 0xFFB8B4B0, sunDirection: Vector3(_env('SX', 0.5), -0.5, -0.7), sunColor: 0xFF6A645C, fogNear: 80, fogFar: 120);
    s.root.add(c.root);
    final target = head!.transformed3(Vector3(0, c.model.spec.head.height * _env('TY', 0.3), 0)) + Vector3(_env('TX', 0), 0, _env('TZ', 0));
    final w = _env('W', 1400).round(), h = _env('H', 1400).round();
    final cam = Camera(yaw: _env('YAW', 115) * math.pi / 180, pitch: _env('PITCH', 0.12), fov: _env('FOV', 30));
    cam.position = target - cam.forward * _env('DIST', 1.2);
    // The Effects library's smoke (its 2D flipbook frame) on a card in the scene: the effect's own start point
    // sits on the burning tip, the card faces the camera, and the engine draws it with everything else.
    final fx = vfxLibrary.firstWhere((e) => e.name == _s('FX', 'car_steam_light'));
    final frame = renderFrames(fx, size: 256)[_env('FRAME', 9).round().clamp(0, fx.frames - 1)];
    final argb = Uint32List(frame.width * frame.height);
    for (var i = 0; i < argb.length; i++) {
      final r = frame.rgba[i * 4], g = frame.rgba[i * 4 + 1], bl = frame.rgba[i * 4 + 2], al = frame.rgba[i * 4 + 3];
      argb[i] = al << 24 | (r * al ~/ 255) << 16 | (g * al ~/ 255) << 8 | (bl * al ~/ 255);
    }
    final tex = await imageFromArgb(argb, frame.width, frame.height);
    final side = _env('SMOKESIDE', 0.5);
    final fwd = cam.forward, rt = fwd.cross(Vector3(0, 1, 0)).normalized(), up = rt.cross(fwd).normalized();
    final at = ember - fwd * _env('SMOKENEAR', 0.01);
    final mb = MeshBuilder();
    final mir = _env('SMOKEFLIP', 0) > 0;
    int corner(double u, double v) {
      final p = at + rt * ((u - fx.pivotX) * side) + up * ((fx.pivotY - v) * side);
      return mb.vertex(p.x, p.y, p.z, -fwd.x, -fwd.y, -fwd.z, mir ? 1 - u : u, v);
    }
    final v00 = corner(0, 0), v10 = corner(1, 0), v11 = corner(1, 1), v01 = corner(0, 1);
    mb..triangle(v00, v01, v11)..triangle(v00, v11, v10);
    if (_env('SMOKE', 1) > 0) {
      s.root.add(Node(mesh: mb.build(), material: Surface(texture: tex, lit: false, fogged: false, doubleSided: true), depthBias: _env('SMOKEBIAS', 0.02)));
    }
    print('SMOKE ${fx.name} pivot ${fx.pivotX} ${fx.pivotY} side $side lit ${frame.litPixels}');
    final render = look.render.copyWith(fog: false, lowRes: _env('LINES', 700).round(), drawDistance: 120);
    File('$_out/pic.png').writeAsBytesSync(await pngOf(await renderPicture(GpuRenderer(), s, cam, render, w, h)));
  }, timeout: const Timeout(Duration(minutes: 10)));
}
