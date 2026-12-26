// Poster 17: a blonde woman in a blue jacket perched on a small TV, one knee drawn up and held in both hands.
// One 3D scene: the Character Creator's woman and the Room Creator's small TV (ctTv). Plain dark backdrop as in the photo.
import 'dart:io';
import 'dart:math' as math;

import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_creator/src/portraits.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const _out = '../out/p17';
double _env(String k, double d) => double.tryParse(Platform.environment[k] ?? '') ?? d;
String _s(String k, String d) => Platform.environment[k] ?? d;
Quaternion _rot(double x, double y, double z, double deg) => Quaternion.axisAngle(Vector3(x, y, z), deg * math.pi / 180);

CharacterDesign _who() {
  final base = castDesigns.firstWhere((d) => d.socks == 'tights_opaque' && d.shoes == 'shoe_heel_low');
  final outer = _s('OUTER', 'jacket_bolero');
  final d = base.copyWith(
    name: 'Perch',
    hair: _s('HAIR', 'wavyMane'),
    top: _s('TOP', 'top_tube'),
    bottom: _s('BOTTOM', 'shorts_short'),
    socks: _s('SOCKS', 'tights_opaque'),
    shoes: _s('SHOES', 'shoe_heel_low'),
    colors: {
      ...base.colors,
      ColorChannel.skin: 0xFFE2A878,
      ColorChannel.hair: 0xFFF0C050,
      ColorChannel.hairShade: 0xFFC08A28,
      ColorChannel.hairLight: 0xFFFFE89A,
      ColorChannel.eye: 0xFF6A4A8A,
      ColorChannel.top: 0xFF2A2440,
      ColorChannel.bottom: 0xFF1E1A2C,
      ColorChannel.bottomTrim: 0xFF1E1A2C,
      ColorChannel.under: 0xFF2A2440,
      ColorChannel.trim: 0xFF8AA0F0,
      ColorChannel.sock: 0xFF5A3A34,
      ColorChannel.shoe: 0xFF16141C,
      ColorChannel.shoeHeel: 0xFF16141C,
      ColorChannel.sole: 0xFF16141C,
      ColorChannel.shoePanel: 0xFF16141C,
      ColorChannel.outer: 0xFF5A78E0,
    },
  );
  final j = d.toJson()..remove('clear');
  if (outer == 'none') { j.remove('outer'); } else { j['outer'] = outer; }
  j['proportions'] = Proportions(height: _env('PH', 1.12), head: _env('PHEAD', 0.87), legs: _env('PLEGS', 1.15), shoulders: _env('PSH', 0.97), build: _env('PBUILD', 0.95)).toJson();
  final f = j['face'] as Map;
  f['marks'] = <String>[];
  f['blushStyle'] = 'none';
  f['lips'] = 'full';
  f['lipColor'] = 0xFFC8506A;
  f['mouthStyle'] = _s('MOUTH', 'small');
  f['browStyle'] = _s('BROW', 'tapered');
  f['browColor'] = 0xFF6A4418;
  return CharacterDesign.fromJson(j);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('poster 17 pictures', () async {
    await GpuRenderer.prepare();
    Directory(_out).createSync(recursive: true);
    const look = FacetLook.ps1;
    final d = _who();
    print('BASE ${d.toJson()['outer']} hair ${d.hair}');
    final c = await instantiateFacet(buildModelJob((d.toJson(), look.index)));
    final rig = Character('human', c.root, c.joints, c.rest, c.hipsY, liftRef: FacetCharacter.liftRef);
    final pose = <String, (double, double, double)>{
      'hips': (_env('HIPX', 0), 0, 0),
      'spine': (_env('SPINEX', 14), _env('TWIST', 0) * 0.4, 0),
      'chest': (_env('CHESTX', 14), _env('TWIST', 0) * 0.6, 0),
      'neck': (_env('NECKX', -10), _env('HEADYAW', 40) * 0.4, 0),
      'head': (_env('HEADX', -8), _env('HEADYAW', 40) * 0.6, _env('HEADTILT', 12)),
      // far (right) leg: knee drawn up, foot on the TV top
      'upperLegR': (_env('UPX', -140), 0, 0),
      'lowerLegR': (_env('UPKNEE', 150), 0, 0),
      'footR': (20, 0, 0),
      // near (left) leg: hangs down the front of the TV to the floor
      'upperLegL': (_env('DNX', -48), 0, _env('DNZ', 0)),
      'lowerLegL': (_env('DNKNEE', 15), 0, 0),
      'footL': (_env('DNFOOT', 45), 0, 0),
      // both hands on the raised knee
      'upperArmL': (_env('UALX', -50), 0, _env('UALZ', -10)),
      'lowerArmL': (_env('LALX', -30), 0, _env('LALZ', -30)),
      'upperArmR': (_env('UARX', -55), 0, _env('UARZ', 30)),
      'lowerArmR': (_env('LARX', -35), 0, _env('LARZ', 45)),
    };
    Vector3 at(String j) {
      Vector3? p;
      c.root.visit(Matrix4.identity(), (n, w) {
        if (identical(n, c.joints[j])) p = w.transformed3(Vector3.zero());
      });
      return p!;
    }
    void put() {
      restPose(rig);
      buildClip(Move('perch', 'Perch', 1, [(0, pose), (1, pose)], loop: false), rig).apply(1);
    }
    put();
    // The far leg reaches down to the floor: its thigh angle is searched so the ankle sits just above the floor.
    final hipDrop = _env('SEATUP', 0.09) + _env('TVSCALE', 1) * 0.29 - c.hipsY;
    for (var i = 0; i < 80; i++) {
      final y = at('footL').y + hipDrop - _env('ANKLEY', 0.09);
      if (y.abs() < 0.004) break;
      final o = pose['lowerLegL']!;
      final nx = (o.$1 + y * 60).clamp(0.0, _env('DNKNEEMAX', 95));
      if (nx == o.$1) break;
      pose['lowerLegL'] = (nx, 0, 0);
      put();
    }
    print('LEGDOWN knee ${pose['lowerLegL']} ankle above floor ${(at('footL').y + hipDrop).toStringAsFixed(3)}');
    // The raised foot rests ON the TV top: the knee bend is searched so the ankle sits a sole's height above it.
    for (var i = 0; i < 60; i++) {
      final y = at('footR').y - (c.hipsY - _env('SEATUP', 0.09)) - _env('SOLE', 0.11);
      if (y.abs() < 0.003) break;
      final o = pose['lowerLegR']!;
      pose['lowerLegR'] = (o.$1 + y * 80, 0, 0);
      pose['footR'] = (_env('UPFOOT', 0) + (-_env('UPX', -140) - pose['lowerLegR']!.$1) * _env('FOOTLEVEL', 1), 0, 0);
      put();
    }
    print('LEGUP ${pose['lowerLegR']} foot ${pose['footR']} ankle ${at('footR')}');
    // Both hands are brought onto the shin of the raised leg, just under the knee, by searching the arm angles.
    final knee = at('lowerLegR'), ankle = at('footR');
    final shin = knee + (ankle - knee) * _env('GRIP', 0.3);
    print('KNEE $knee ANKLE $ankle HIPS ${at('hips')} FOOTL ${at('footL')}');
    final rnd = math.Random(4);
    for (final side in ['L', 'R']) {
      final goal = shin + Vector3(side == 'L' ? _env('HANDOUT', 0.05) : -_env('HANDOUT', 0.05), _env('HANDUP', 0.03), _env('HANDFWD', 0.05));
      double err() { put(); return (at('hand$side') - goal).length; }
      var best = err();
      var step = 30.0;
      for (var i = 0; i < 500; i++) {
        final ku = 'upperArm$side', kl = 'lowerArm$side';
        final ou = pose[ku]!, ol = pose[kl]!;
        double r() => (rnd.nextDouble() * 2 - 1) * step;
        pose[ku] = (ou.$1 + r(), ou.$2 + r() * 0.5, ou.$3 + r());
        final lx = (ol.$1 + r()).clamp(-140.0, 0.0);
        pose[kl] = (lx, ol.$2, ol.$3 + r() * 0.3);
        final e = err();
        if (e < best) { best = e; } else { pose[ku] = ou; pose[kl] = ol; }
        if (i % 60 == 59) step *= 0.7;
      }
      print('HAND$side off ${best.toStringAsFixed(3)} ${pose['upperArm$side']} ${pose['lowerArm$side']}');
    }
    put();
    final mood = _s('MOOD', '');
    await c.setFaceState(FaceState.both(eyes: EyeState(open: _env('EOPEN', 0.75), lidIn: _env('LIDIN', 0.25), lidOut: _env('LIDOUT', 0.25)), brows: BrowState(raise: _env('BROWUP', 0.3)), mouth: MouthShape.curve, mouthCurve: _env('SMILE', 0.5), mouthOpen: 0, teeth: 0, blush: 0));
    if (mood.isNotEmpty) print('mood unused');

    // The Room Creator's small TV, lifted out of a bare room.
    final room = await instantiateRoom(buildRoomModel(RoomDesign(name: 'x', width: 4, depth: 4, height: 2.5, floor: 'pkCarpet', walls: 'phPaperLilac', ceiling: 'phPaperCeiling',
        objects: [PlacedObject(id: 'tv', type: 'ctTv', x: 2, z: 2, colourway: _s('TVCW', 'cherryCream'), state: _s('TVLOOK', '') == 'snow' ? const {'alt': true} : const {})])));
    final tv = room.root.children.firstWhere((n) => n.name == 'obj_tv');
    room.root.children.remove(tv);
    var lo = Vector3(9, 9, 9), hi = Vector3(-9, -9, -9);
    tv.position = Vector3.zero();
    tv.visit(Matrix4.identity(), (n, w) {
      final m = n.mesh;
      if (m == null) return;
      for (var i = 0; i < m.positions.length; i += 3) {
        final p = w.transformed3(Vector3(m.positions[i], m.positions[i + 1], m.positions[i + 2]));
        lo = Vector3(math.min(lo.x, p.x), math.min(lo.y, p.y), math.min(lo.z, p.z));
        hi = Vector3(math.max(hi.x, p.x), math.max(hi.y, p.y), math.max(hi.z, p.z));
      }
    });
    print('TV lo $lo hi $hi');
    final tvK = _env('TVSCALE', 1);
    final seat = (hi.y - lo.y) * tvK;
    // She sits on it: hips come down so her seat is on the TV's top.
    c.root.position = Vector3(_env('CX', 0), _env('SEATUP', 0.09) + seat - c.hipsY, _env('CZ', 0));
    final tvHolder = Node(position: Vector3(_env('TVX', 0), -lo.y * tvK, _env('TVZ', -0.05)), rotation: _rot(0, 1, 0, _env('TVTURN', 0)), scale: Vector3.all(tvK))..children.add(tv);
    c.animate(0);
    // Clipping check: every point of her body is tested against the TV's box.
    var tlo = Vector3(9, 9, 9), thi = Vector3(-9, -9, -9);
    tvHolder.visit(Matrix4.identity(), (n, w) {
      final m = n.mesh;
      if (m == null || n.name.contains('remote')) return;
      for (var i = 0; i < m.positions.length; i += 3) {
        final p = w.transformed3(Vector3(m.positions[i], m.positions[i + 1], m.positions[i + 2]));
        if (p.y < 0.02) continue;
        tlo = Vector3(math.min(tlo.x, p.x), math.min(tlo.y, p.y), math.min(tlo.z, p.z));
        thi = Vector3(math.max(thi.x, p.x), math.max(thi.y, p.y), math.max(thi.z, p.z));
      }
    });
    var inside = 0; var deepest = 0.0; final where = <String, int>{};
    final worlds = <Node, Matrix4>{};
    c.root.visit(Matrix4.identity(), (n, w) { worlds[n] = w.clone(); });
    c.root.visit(Matrix4.identity(), (n, w) {
      final m = n.mesh;
      if (m == null || !n.visible) return;
      n.skin?.update(m, w, worlds);
      for (var i = 0; i < m.positions.length; i += 3) {
        final p = w.transformed3(Vector3(m.positions[i], m.positions[i + 1], m.positions[i + 2]));
        final d = [p.x - tlo.x, thi.x - p.x, thi.y - p.y, p.z - tlo.z, thi.z - p.z].reduce(math.min);
        if (d > 0.004) { inside++; deepest = math.max(deepest, d); where[n.name] = (where[n.name] ?? 0) + 1; }
      }
    });
    // Contact check: the gap between the TV's top and the lowest point of her seat, and of her raised foot.
    final hipZ = worlds[c.joints['hips']]!.transformed3(Vector3.zero()).z;
    var seatGap = 9.0, footGap = 9.0, floorGap = 9.0;
    c.root.visit(Matrix4.identity(), (n, w) {
      final m = n.mesh;
      if (m == null || !n.visible) return;
      for (var i = 0; i < m.positions.length; i += 3) {
        final p = w.transformed3(Vector3(m.positions[i], m.positions[i + 1], m.positions[i + 2]));
        floorGap = math.min(floorGap, p.y);
        if (p.x < tlo.x || p.x > thi.x || p.z < tlo.z || p.z > thi.z) continue;
        if (p.z < hipZ + 0.2) { seatGap = math.min(seatGap, p.y - thi.y); } else if (p.x < _env('CX', 0)) { footGap = math.min(footGap, p.y - thi.y); }
      }
    });
    print('GAP seat ${seatGap.toStringAsFixed(3)} raised foot ${footGap.toStringAsFixed(3)} lowest point above floor ${floorGap.toStringAsFixed(3)} hipZ ${hipZ.toStringAsFixed(2)}');
    print('TVBOX $tlo $thi');
    print('CLIP points inside the TV: $inside deepest ${deepest.toStringAsFixed(3)} m $where');

    final s = Scene(sky: 0xFF0A0A10, ambient: 0xFFC0BCC0, sunDirection: Vector3(_env('SX', -0.4), -0.6, -0.7), sunColor: 0xFF807868, fogNear: 80, fogFar: 120);
    s.root.add(c.root);
    s.root.add(tvHolder);
    if (_env('FLOOR', 1) > 0) {
      final mb = MeshBuilder();
      final a = mb.vertex(-6, 0, -6, 0, 1, 0, 0, 0), b = mb.vertex(6, 0, -6, 0, 1, 0, 1, 0), e = mb.vertex(6, 0, 6, 0, 1, 0, 1, 1), f = mb.vertex(-6, 0, 6, 0, 1, 0, 0, 1);
      mb..triangle(a, f, e)..triangle(a, e, b);
      s.root.add(Node(mesh: mb.build(), material: Surface(color: 0xFF14141C, doubleSided: true), layer: -1));
    }
    final target = Vector3(_env('TX', 0), _env('TY', 0.75), _env('TZ', 0.1));
    final w = _env('W', 1100).round(), h = _env('H', 1500).round();
    final cam = Camera(yaw: _env('YAW', 55) * math.pi / 180, pitch: _env('PITCH', -0.05), fov: _env('FOV', 28));
    cam.position = target - cam.forward * _env('DIST', 4.2);
    final render = look.render.copyWith(fog: false, lowRes: _env('LINES', 750).round(), drawDistance: 120);
    File('$_out/${_s('NAME', 'pic')}.png').writeAsBytesSync(await pngOf(await renderPicture(GpuRenderer(), s, cam, render, w, h)));
  }, timeout: const Timeout(Duration(minutes: 10)));
}
