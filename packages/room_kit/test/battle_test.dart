// The battle set-up (battle.dart): spots for the party and the enemies,
// the battle camera (framed to see both sides unless set), the far
// backdrop outdoors; read back, kept inside the area, and in the .glb as
// named nodes and a glTF camera.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';
import 'package:engine3d/engine3d.dart' show Matrix4, Quaternion, Vector3;

/// Where point [p] lands in camera [c]'s view: x and y from -1 to 1 when
/// it is in the picture (a 4:3 view), and how far in front it is.
(double, double, double) _seen(BattleCamera c, Vector3 p) {
  final (yaw, pitch) = c.yawPitch;
  final f = Vector3(
    -math.sin(yaw) * math.cos(pitch),
    math.sin(pitch),
    -math.cos(yaw) * math.cos(pitch),
  );
  final right = Vector3(math.cos(yaw), 0, -math.sin(yaw));
  final up = right.cross(f);
  final v = p - Vector3(c.position.$1, c.position.$2, c.position.$3);
  final z = v.dot(f);
  final t = math.tan(c.fov / 2 * math.pi / 180);
  return (v.dot(right) / z / t / (4 / 3), v.dot(up) / z / t, z);
}

void _seesEverySpot(RoomDesign d) {
  final b = d.battle!;
  final c = battleCameraOf(d, b);
  for (final s in [...b.party, ...b.enemies]) {
    final (x, y, z) = battleSpotAt(d, s);
    // (Their feet and their heads, 1.8 m up.)
    for (final h in [0.0, 1.8]) {
      final (sx, sy, depth) = _seen(c, Vector3(x, y + h, z));
      expect(depth, greaterThan(0.5), reason: '$s in front of the camera');
      expect(sx.abs(), lessThan(1), reason: '$s across the picture');
      expect(sy.abs(), lessThan(1), reason: '$s up and down the picture');
    }
  }
}

void main() {
  const room = RoomDesign(name: 'Hall', width: 24, depth: 20, height: 3);
  const park = RoomDesign(
    name: 'Meadow',
    width: 60,
    depth: 50,
    floor: 'grass',
    outdoor: true,
  );

  test('a standard set-up: four party spots facing three enemies', () {
    final d = room.copyWith(battle: () => RoomBattle.standard(room));
    final b = d.battle!;
    expect(b.party, hasLength(4));
    expect(b.enemies, hasLength(3));
    for (final s in b.party) {
      // (They face the enemies, at -z: about pi.)
      final f = battleFacing(b, s, party: true);
      expect(math.cos(f), lessThan(-0.8));
    }
    for (final s in b.enemies) {
      expect(math.cos(battleFacing(b, s, party: false)), greaterThan(0.8));
    }
    _seesEverySpot(d);
  });

  test('more spots up to the limits, and the camera frames them all', () {
    var b = RoomBattle.standard(park);
    for (var s = b.nextSpot(park, party: true); s != null;) {
      b = b.copyWith(party: [...b.party, s]);
      s = b.nextSpot(park, party: true);
    }
    for (var s = b.nextSpot(park, party: false); s != null;) {
      b = b.copyWith(enemies: [...b.enemies, s]);
      s = b.nextSpot(park, party: false);
    }
    expect(b.party, hasLength(RoomBattle.maxParty));
    expect(b.enemies, hasLength(RoomBattle.maxEnemies));
    _seesEverySpot(park.copyWith(battle: () => b));
  });

  test('indoors the framed camera stays inside the walls', () {
    const small = RoomDesign(name: 'Den', width: 8, depth: 8, height: 2.6);
    final d = small.copyWith(battle: () => RoomBattle.standard(small));
    final c = battleCameraOf(d, d.battle!);
    expect(c.position.$1.abs(), lessThanOrEqualTo(d.widthM / 2));
    expect(c.position.$3.abs(), lessThanOrEqualTo(d.depthM / 2));
    expect(c.position.$2, lessThan(d.height));
  });

  test('in a cave the framed camera stays out of the rock', () {
    // (Rough walls bulge into the room and the ceiling hangs down: 0.3 m
    // inside the room's edge can be inside the rock.)
    for (final (w, dp) in [(22, 18), (16, 16), (28, 14)]) {
      final cave = RoomDesign(
        name: 'Cave',
        width: w,
        depth: dp,
        height: 4,
        rough: true,
      );
      for (final flip in [1.0, -1.0]) {
        for (final along in [true, false]) {
          BattleSpot at(double a, double b) =>
              along ? BattleSpot(a, b) : BattleSpot(b, a);
          final b = RoomBattle(
            party: [for (var i = 0; i < 4; i++) at(2.5 * flip, -1.8 + 1.2 * i)],
            enemies: [
              for (var i = 0; i < 3; i++) at(-2.3 * flip, -1.5 + 1.5 * i),
            ],
          );
          final (x, y, z) = battleCameraOf(cave, b).position;
          expect(
            roughClearance(cave, x, z, y: y - 0.6),
            greaterThanOrEqualTo(0.25),
            reason: '$w x $dp, flip $flip, along $along: ($x, $y, $z)',
          );
          expect(y, lessThanOrEqualTo(cave.height - roughSag - 0.1));
          _seesEverySpot(cave.copyWith(battle: () => b));
        }
      }
    }
  });

  test('read back, and kept inside the area when it shrinks', () {
    final b = RoomBattle.standard(park).copyWith(
      camera: () => const BattleCamera((3, 4, 12), (0, 1, 0), fov: 50),
      backdrop: BattleBackdrop.treeline,
    );
    final d = park.copyWith(battle: () => b);
    final back = RoomDesign.fromJson(d.toJson())!;
    expect(back, d);
    expect(back.battle!.camera!.fov, 50);
    expect(back.battle!.backdrop, BattleBackdrop.treeline);
    // (A 4 m room: every spot inside it.)
    final small = repairRoom(d.copyWith(width: 8, depth: 8));
    for (final s in [...small.battle!.party, ...small.battle!.enemies]) {
      expect(s.x.abs(), lessThanOrEqualTo(small.widthM / 2));
      expect(s.z.abs(), lessThanOrEqualTo(small.depthM / 2));
    }
    // (No battle: none in the file.)
    expect(room.toJson().containsKey('battle'), isFalse);
  });

  test('spots stand on a terrain\'s ground', () {
    var t = RoomTerrain.flat(park);
    for (var k = 0; k < 3; k++) {
      final (i, j) = terrainPoint(park, t, 0, 3);
      t = t.brush(TerrainTool.raise, i, j, 8, 10)!;
    }
    final d = park.copyWith(
      terrain: () => t,
      battle: () => RoomBattle.standard(park),
    );
    final parts = buildRoomModel(d).root.children;
    final p0 = parts.firstWhere((p) => p.name == 'battle_party_0');
    final s = d.battle!.party[0];
    expect(p0.position.y, closeTo(groundHeight(d, s.x, s.z), 1e-6));
    expect(p0.position.y, greaterThan(0.5));
    expect(p0.mesh, isNull);
  });

  test('the backdrop stands round an outdoor battle, past the area', () {
    final d = park.copyWith(battle: () => RoomBattle.standard(park));
    final parts = buildRoomModel(d).root.children;
    final back = parts.firstWhere((p) => p.name == 'battle_backdrop');
    expect(back.material, 'backdrop');
    final pos = back.mesh!.positions;
    var nearest = double.infinity, highest = 0.0;
    for (var i = 0; i < pos.length; i += 3) {
      final r = math.sqrt(pos[i] * pos[i] + pos[i + 2] * pos[i + 2]);
      if (pos[i + 1] > 0.5) nearest = math.min(nearest, r);
      highest = math.max(highest, pos[i + 1]);
    }
    // (What stands up is past the area's corners; it rises a few metres.)
    final corner = math.sqrt(15 * 15 + 12.5 * 12.5);
    expect(nearest, greaterThan(corner));
    expect(highest, greaterThan(4));
    // (None indoors, none when it is off.)
    final inside = room.copyWith(battle: () => RoomBattle.standard(room));
    expect(
      buildRoomModel(inside).root.children
          .any((p) => p.name == 'battle_backdrop'),
      isFalse,
    );
    final off = park.copyWith(
      battle: () =>
          RoomBattle.standard(park).copyWith(backdrop: BattleBackdrop.none),
    );
    expect(
      buildRoomModel(off).root.children.any((p) => p.name == 'battle_backdrop'),
      isFalse,
    );
  });

  test('the .glb has the spots, a glTF camera and the backdrop', () {
    final d = park.copyWith(battle: () => RoomBattle.standard(park));
    final j = glbJson(exportRoomGlb(d));
    final nodes = (j['nodes']! as List).cast<Map>();
    Map node(String name) => nodes.firstWhere((n) => n['name'] == name);
    for (var i = 0; i < 4; i++) {
      final n = node('battle_party_$i');
      expect((n['extras'] as Map)['battle'], 'party');
      expect(n.containsKey('mesh'), isFalse);
    }
    for (var i = 0; i < 3; i++) {
      expect((node('battle_enemy_$i')['extras'] as Map)['battle'], 'enemy');
    }
    final cam = node('battle_camera');
    expect(cam['camera'], 0);
    final cams = j['cameras']! as List;
    expect((cams[0] as Map)['type'], 'perspective');
    // (Its -z looks at its aim.)
    final q = cam['rotation']! as List;
    final t = cam['translation']! as List;
    final rot = Quaternion(
      (q[0] as num).toDouble(),
      (q[1] as num).toDouble(),
      (q[2] as num).toDouble(),
      (q[3] as num).toDouble(),
    );
    final look = Matrix4.compose(
      Vector3.zero(),
      rot,
      Vector3.all(1),
    ).transform3(Vector3(0, 0, -1));
    final aim = ((cam['extras'] as Map)['aim'] as List)
        .map((v) => (v as num).toDouble())
        .toList();
    final to = Vector3(
      aim[0] - (t[0] as num),
      aim[1] - (t[1] as num),
      aim[2] - (t[2] as num),
    )..normalize();
    expect(look.dot(to), greaterThan(0.999));
    expect(node('battle_backdrop').containsKey('mesh'), isTrue);
    final x = j['extras']! as Map;
    final battle = x['battle']! as Map;
    expect(battle['camera'], 'battle_camera');
    expect(battle['party'], hasLength(4));
    expect(battle['backdrop'], 'hillsAndTrees');
    expect(RoomDesign.fromJson(x['design']), d);
  });
}
