// Poster 9: a girl walking past a light blue van, side-on, in the town street.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:car_kit/car_kit.dart';
import 'package:character_creator/src/cars/car_render.dart';
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_creator/src/portraits.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:character_creator/src/rooms/room_stage.dart' show roomScene;
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';
import 'package:vfx_kit/vfx_kit.dart' hide BlendMode;

double _env(String k, double d) =>
    double.tryParse(Platform.environment[k] ?? '') ?? d;
final _out = Platform.environment['OUTDIR'] ?? '../out/p9';

final _car = CarKit.repair(
  CarDesign(
    name: 'Blue van',
    parts: {
      'body': Platform.environment['BODY'] ?? 'keiVan',
      'headlights': 'roundSingle',
      'bumperF': 'stock',
      'rim': Platform.environment['RIM'] ?? 'steelDome',
      'tyre': 'street',
      'wear': 'showroom',
      'livery': 'none',
      'twoTone': 'mono',
    },
    colors: {'paint': 0xFF7CC8FF, 'paint2': 0xFF7CC8FF, 'rim': 0xFFF2EFE6},
  ),
);

CharacterDesign _who() {
  final base = castDesigns.firstWhere((d) => d.name == 'Lima');
  final d = base.copyWith(
    name: 'Walker',
    hair: Platform.environment['HAIR'] ?? 'manBun',
    top: Platform.environment['TOP'] ?? 'top_crop_tee',
    bottom: Platform.environment['BOTTOM'] ?? 'skirt_long_flowy',
    shoes: Platform.environment['SHOES'] ?? 'shoe_platform_hi_quilted',
    accessories: const {PartSlot.face: 'face_round_wood'},
    colors: {
      ...base.colors,
      ColorChannel.skin: 0xFFF6D8BC,
      ColorChannel.hair: 0xFFC8432A,
      ColorChannel.hairShade: 0xFF8E2A1A,
      ColorChannel.hairLight: 0xFFEE7A4A,
      ColorChannel.top: 0xFFE8604A,
      ColorChannel.accent: 0xFF3E6FB8,
      ColorChannel.trim: 0xFFF4F1EA,
      ColorChannel.bottom: 0xFF17171C,
      ColorChannel.shoe: 0xFF17171C,
      ColorChannel.sole: 0xFF0C0C10,
      ColorChannel.sock: 0xFFF4C6CF,
    },
  );
  final j = d.toJson()..remove('clear')..remove('outer');
  j['socks'] = 'tights_opaque';
  return CharacterDesign.fromJson(j);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('poster 9 pictures', () async {
    await GpuRenderer.prepare();
    Directory(_out).createSync(recursive: true);
    const look = FacetLook.ps1;
    print('CARPARTS ${_car.parts} ${_car.damage}');
    print('PROBLEMS ${CarKit.validate(_car)}');
    final carModel = buildCarJob(_car.toJson());
    final car = await instantiateCar(carModel);
    car.pose = const CarPose({}, CarLights(beam: Beam.low));
    final d = _who();
    final c = await instantiateFacet(buildModelJob((d.toJson(), look.index)));
    final rig = Character('human', c.root, c.joints, c.rest, c.hipsY, liftRef: FacetCharacter.liftRef);
    final clip = buildClip(moves.firstWhere((m) => m.id == 'walk'), rig);
    restPose(rig);
    clip.apply(_env('WALKT', 0.3));
    await c.setFaceState(FaceState.mood(Mood.values.byName(Platform.environment['MOOD'] ?? 'laughter')));
    // The set, and the car stood in it.
    final sets = {'town': townEdgeSample, 'streets': townStreetsSample, 'road': roadSample, 'forest': forestSample, 'industrial': industrialSample, 'interchange': interchangeSample};
    final set = sets[Platform.environment['SET'] ?? 'town']!;
    final view = await instantiateRoom(buildRoomModel(set));
    final s = roomScene()..fogNear = 4000..fogFar = 5000;
    if (set.outdoor) roomSkyOn(s, set);
    s.root.add(view.root);
    view.light(s);
    final cx = _env('X', 0), cz = _env('Z', 15), ha = _env('HEADING', 0) * math.pi / 180;
    Vector3 turn(Vector3 v) => Vector3(v.x * math.cos(ha) + v.z * math.sin(ha), v.y, -v.x * math.sin(ha) + v.z * math.cos(ha));
    final at = Vector3(cx, groundHeight(set, cx, cz), cz);
    car.root.rotation = Quaternion.axisAngle(Vector3(0, 1, 0), ha);
    car.root.position = at;
    s.root.add(car.root);
    final gx = _env('GX', 1), gz = _env('GZ', 9);
    c.root.position = Vector3(gx, groundHeight(set, gx, gz), gz);
    c.root.rotation = Quaternion.axisAngle(Vector3(0, 1, 0), _env('GYAW', 70) * math.pi / 180);
    s.root.add(c.root);
    final b = carModel.bounds;
    final fy = carModel.shots['front']!.yaw;
    final f = turn(Vector3(math.sin(fy), 0, math.cos(fy)));
    final r = Vector3(-f.z, 0, f.x);
    final mid = at + turn(Vector3((b[0] + b[3]) / 2, 0, (b[2] + b[5]) / 2));
    print('FRONT $f AT $at');
    final target = Vector3(_env('TX', 0.5), _env('TY', 1.1), at.z);
    final from = Vector3(_env('CX', 0.5), _env('CY', 1.2), _env('CZ', 18));
    final off = from - target;
    final cam = Camera(fov: _env('FOV', 40), near: 0.1)
      ..position = from
      ..yaw = math.atan2(off.x, off.z)
      ..pitch = -math.asin((off.y) / off.length);
    final w = _env('W', 1800).round(), h = _env('H', 1400).round();
    final render = (Platform.environment['CLEAN'] == '1' ? RenderOptions.clean : look.render).copyWith(
      lowRes: _env('LINES', 600).round(),
      drawDistance: 400,
    );
    final img = await renderPicture(GpuRenderer(), s, cam, render, w, h);
    File('$_out/both.png').writeAsBytesSync(await pngOf(img));
    List<double>? px(Vector3 p) {
      final q = cam.view.transformed3(p);
      if (q.z > -cam.near) return null;
      final t = math.tan(cam.fov * math.pi / 360);
      return [w / 2 + q.x / -q.z / t * h / 2, h / 2 - q.y / -q.z / t * h / 2];
    }
    double ext(Vector3 a) => [
      for (final x in [b[0], b[3]])
        for (final z in [b[2], b[5]]) (at + turn(Vector3(x, 0, z)) - mid).dot(a).abs(),
    ].reduce(math.max);
    final hl = ext(f), hw = ext(r);
    File('$_out/marks.json').writeAsStringSync(
      jsonEncode({
        'foot': [
          for (final (a, s) in [(1, 1), (1, -1), (-1, -1), (-1, 1)])
            px(mid + f * (hl * a) + r * (hw * s)),
        ],
        'rearWheels': [px(mid - f * (hl * 0.62) - r * (hw * 0.85)), px(mid - f * (hl * 0.62) + r * (hw * 0.85))],
        'pxPerM': [(px(mid - f * (hl * 0.62) + Vector3(0, 1, 0))![1] - px(mid - f * (hl * 0.62))![1]).abs()],
        'far': px(mid - f * 60),
        'horizon': px(mid - f * 5000),
      }),
    );
  }, timeout: const Timeout(Duration(minutes: 25)));
}
