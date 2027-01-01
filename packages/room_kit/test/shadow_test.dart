// Shadows outdoors (master list 10j9; shadow_build.dart, shadow_art.dart):
// a soft blot on the ground under everything that stands on it, a crown's
// shade under what spreads, a band along every building's foot and along
// a wall of trees or a rock face; each following the ground, in the
// model and the file, and never indoors.
import 'package:engine3d/engine3d.dart' show Matrix4, Node, Vector3;
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'road_town_test.dart' show glbBin, glbUshorts;

List<Map> _nodes(Map j) => (j['nodes']! as List).cast<Map>();

Map _prim(Map j, Map node) =>
    (((j['meshes'] as List)[node['mesh'] as int] as Map)['primitives'] as List)
            .single
        as Map;

void main() {
  final areas = [
    townEdgeSample,
    townStreetsSample,
    roadSample,
    interchangeSample,
    trackSample,
    forestSample,
    industrialSample,
    meadowHollowSample,
  ];

  test('everything standing on the ground outdoors has its shadow in the '
      'file, inside its node', () {
    for (final d in areas) {
      final glb = exportRoomGlb(d);
      final j = glbJson(glb), bin = glbBin(glb);
      final nodes = _nodes(j);
      final byName = {for (final n in nodes) n['name']: n};
      var standing = 0, shadowed = 0;
      for (final o in d.objects) {
        final t = roomObjectType(o.type)!;
        if (t.mount != RoomMount.floor || t.cover) continue;
        if (o.level != 0 || o.on != null) continue;
        standing++;
        final s = byName['${o.id}_shadow'];
        if (s == null) {
          // (Only a thing flat on the ground has none.)
          expect(t.height, lessThan(0.5), reason: '${d.name} ${o.id}');
          continue;
        }
        shadowed++;
        final x = s['extras'] as Map;
        expect(x['shadow'], isTrue);
        expect(x['of'], 'obj_${o.id}');
        expect((x['kinds'] as List).first, 'contact');
        // (Inside its object's node: it moves and goes with it.)
        final parent = byName['obj_${o.id}']!;
        expect(
          (parent['children'] as List).map((i) => nodes[i as int]['name']),
          contains('${o.id}_shadow'),
          reason: '${d.name} ${o.id}',
        );
        // (Its material: its picture multiplied into what is under it;
        // its colours white, never lit or baked.)
        final p = _prim(j, s);
        final m = (j['materials'] as List)[p['material'] as int] as Map;
        expect(m['name'], shadowMaterial);
        expect(m['alphaMode'], 'BLEND');
        expect((m['extensions'] as Map).keys, contains('KHR_materials_unlit'));
        final mx = m['extras'] as Map;
        expect(mx['blend'], 'multiply');
        expect(mx['clear'], {'tint': 1, 'cover': 0, 'edge': 0, 'shine': 0});
        final tex =
            ((m['pbrMetallicRoughness'] as Map)['baseColorTexture']
                    as Map)['index']
                as int;
        final img =
            (j['images'] as List)[((j['textures'] as List)[tex]
                        as Map)['source']
                    as int]
                as Map;
        expect('${img['name']}', contains(shadowTexture));
        if (shadowed < 4) {
          final cols = glbUshorts(
            j,
            bin,
            (p['attributes'] as Map)['COLOR_0'] as int,
          );
          expect(cols.every((c) => c == 0xFFFF), isTrue);
        }
      }
      expect(standing, greaterThan(5), reason: d.name);
      expect(shadowed, greaterThan(standing * 0.8), reason: d.name);
    }
  });

  test('a shadow lies on the ground under its thing, following the land', () {
    for (final d in [townEdgeSample, forestSample, meadowHollowSample]) {
      final m = buildRoomModel(d);
      var seen = 0;
      void walk(RoomPart p, Matrix4 parent) {
        final at = parent.multiplied(
          Matrix4.compose(p.position, p.rotation, Vector3.all(1)),
        );
        if (p.material == shadowMaterial) {
          seen++;
          final pos = p.mesh!.positions;
          for (var i = 0; i + 2 < pos.length; i += 3) {
            final w = at.transform3(Vector3(pos[i], pos[i + 1], pos[i + 2]));
            // (The land at that spot: where it steps, a kerb or a cut
            // bank, either side of the step, the corner's place being
            // rounded in the mesh.)
            var lo = double.infinity, hi = -double.infinity;
            for (final (ox, oz) in const [
              (0.0, 0.0),
              (1e-3, 0.0),
              (-1e-3, 0.0),
              (0.0, 1e-3),
              (0.0, -1e-3),
            ]) {
              final g = groundHeight(d, w.x + ox, w.z + oz);
              if (g < lo) lo = g;
              if (g > hi) hi = g;
            }
            expect(
              w.y - shadowLift,
              inInclusiveRange(lo - 2e-3, hi + 2e-3),
              reason: '${d.name} ${p.name}',
            );
          }
          // (Facing up, every triangle.)
          final ix = p.mesh!.indices;
          for (var t = 0; t + 2 < ix.length; t += 3) {
            Vector3 v(int k) => at.transform3(
              Vector3(pos[ix[k] * 3], pos[ix[k] * 3 + 1], pos[ix[k] * 3 + 2]),
            );
            final n = (v(t + 1) - v(t)).cross(v(t + 2) - v(t));
            expect(n.y, greaterThan(0), reason: '${d.name} ${p.name}');
          }
        }
        for (final c in p.children) {
          walk(c, at);
        }
      }

      walk(m.root, Matrix4.identity());
      expect(seen, greaterThan(20), reason: d.name);
    }
  });

  test('a lamp post: its blot is round its foot and a little wider', () {
    final d = townEdgeSample;
    final o = d.objects.firstWhere((o) => o.type == 'sfLampPost');
    final m = buildRoomModel(d);
    final s = m.root.all.firstWhere((p) => p.name == '${o.id}_shadow');
    final pos = s.mesh!.positions;
    var r = 0.0;
    for (var i = 0; i + 2 < pos.length; i += 3) {
      // (Its own space: the post's middle is its origin.)
      if (pos[i].abs() > r) r = pos[i].abs();
      if (pos[i + 2].abs() > r) r = pos[i + 2].abs();
    }
    expect(r, greaterThan(0.5));
    expect(r, lessThan(1.6));
    expect(s.extras['kinds'], ['contact']);
  });

  test('a spreading tree has a crown\'s shade too, wider than its trunk', () {
    final d = townEdgeSample;
    final m = buildRoomModel(d);
    final o = d.objects.firstWhere((o) => o.type == 'ntTreeSpread');
    final s = m.root.all.firstWhere((p) => p.name == '${o.id}_shadow');
    expect(s.extras['kinds'], ['contact', 'crown']);
    // (Its crown's part uses the picture's lower half.)
    final uv = s.mesh!.uvs;
    var low = 0, high = 0;
    for (var i = 1; i < uv.length; i += 2) {
      uv[i] > 0.5 ? low++ : high++;
    }
    expect(low, greaterThan(3));
    expect(high, greaterThan(3));
  });

  test('every building has a band along its foot, a wall of trees and a '
      'rock face their shade', () {
    for (final d in [townEdgeSample, townStreetsSample, industrialSample]) {
      final j = glbJson(exportRoomGlb(d));
      final byName = {for (final n in _nodes(j)) n['name']: n};
      expect(d.buildings, isNotEmpty);
      for (final b in d.buildings) {
        final s = byName['${b.id}_shadow'];
        expect(s, isNotNull, reason: '${d.name} ${b.id}');
        expect((s!['extras'] as Map)['kinds'], ['building']);
        expect((s['extras'] as Map)['of'], b.id);
      }
    }
    final d = forestSample;
    final m = buildRoomModel(d);
    var trees = 0, rock = 0;
    for (final run in liningLayout(d)) {
      for (final s in run.spans) {
        final node = m.root.children.firstWhere(
          (p) => p.name == liningNode(s.id),
        );
        final sh = node.children.singleWhere((p) => p.name == '${s.id}_shadow');
        expect(sh.material, shadowMaterial);
        (sh.extras['kinds'] as List).first == 'trees' ? trees++ : rock++;
      }
    }
    expect(trees, greaterThan(10));
    expect(rock, greaterThan(3));
  });

  test('the shade under walls of trees: no spot twice, however they turn', () {
    final bare = repairRoom(
      RoomDesign(
        name: 'corners',
        width: 100,
        depth: 100,
        floor: 'phGrass',
        outdoor: true,
        linings: const [
          RoomLining(
            id: 'zigzag',
            kind: LiningKind.pines,
            points: [(10, 60), (40, 40), (44, 60), (70, 58)],
          ),
          RoomLining(
            id: 'facing',
            kind: LiningKind.cedars,
            points: [(70, 70), (40, 72)],
          ),
        ],
      ),
    );
    final d = bare.copyWith(terrain: () => RoomTerrain.flat(bare));
    final over = <(int, int), int>{};
    var area = 0.0;
    void walk(RoomPart p, Matrix4 at) {
      final here = at.multiplied(
        Matrix4.compose(p.position, p.rotation, Vector3.all(1)),
      );
      if (p.extras['shadow'] == true) {
        final m = p.mesh!;
        Vector3 corner(int i) => here.transformed3(
          Vector3(
            m.positions[m.indices[i] * 3],
            0,
            m.positions[m.indices[i] * 3 + 2],
          ),
        );
        for (var i = 0; i < m.indices.length; i += 3) {
          final a = corner(i), b = corner(i + 1), c = corner(i + 2);
          final (u, v) = (b - a, c - a);
          area += (u.x * v.z - u.z * v.x).abs() / 2;
          final q = (a + b + c) * (1 / 3);
          final k = ((q.x * 6).floor(), (q.z * 6).floor());
          over[k] = (over[k] ?? 0) + 1;
        }
      }
      for (final c in p.children) {
        walk(c, here);
      }
    }

    walk(buildRoomModel(d).root, Matrix4.identity());
    expect(over.values.where((n) => n > 1), isEmpty);
    // (56 m of trees by 5 m each side, and round their four ends, once.)
    expect(area, inInclusiveRange(500, 800));
  });

  test('a building\'s band has its own shape, round where it is round, and '
      'its wings have theirs', () {
    for (final form in BuildingForm.values) {
      for (final facing in BuildingFacing.values) {
        AreaBuilding of(BuildingForm f, int w, int dd) => AreaBuilding(
          id: 'b',
          x: 20,
          z: 20,
          width: w,
          depth: dd,
          form: f,
          facing: facing,
        );
        final b = of(form, 24, 20).copyWith(
          wings: [
            BuildingWing(
              side: WingSide.right,
              along: 4,
              part: of(BuildingForm.tower, 12, 12),
            ),
          ],
        );
        final d = RoomDesign(
          name: 'b',
          width: 80,
          depth: 80,
          floor: 'phGrass',
          outdoor: true,
          buildings: [b],
        );
        final sh = buildRoomModel(
          d.copyWith(terrain: () => RoomTerrain.flat(d)),
        ).root.children.singleWhere((p) => p.name == 'b_shadow');
        final m = sh.mesh!;
        var wing = 0;
        final why = '${form.name} ${facing.name}';
        final pieces = [
          for (final pc in buildingPieces(b))
            if (!pc.onTop) pc.body,
        ];
        expect(pieces, hasLength(2));
        for (var i = 0; i < m.vertexCount; i++) {
          final x = m.positions[i * 3], z = m.positions[i * 3 + 2];
          final outer = m.uvs[i * 2 + 1] < 0.1;
          final inside = buildingInsideAny(d, b, x, z);
          // (Never farther than its reach; a square corner's a little.)
          expect(inside, greaterThan(-2.2), reason: '$why $x, $z');
          if (buildingInside(d, pieces[1], x, z) > -1.7 && outer) wing++;
          if (outer && form == BuildingForm.tower) {
            expect(inside, greaterThan(-1.52), reason: why);
          }
        }
        expect(wing, greaterThan(5), reason: why);
        // (No piece of it folded over itself: a dark spike.)
        for (var q = 0; q < m.vertexCount; q += 4) {
          (double, double) v(int k) =>
              (m.positions[(q + k) * 3], m.positions[(q + k) * 3 + 2]);
          double turn(int a, int b, int c) {
            final (ax, az) = v(a);
            final (bx, bz) = v(b);
            final (cx, cz) = v(c);
            return (bx - ax) * (cz - az) - (bz - az) * (cx - ax);
          }

          expect(
            turn(0, 2, 1) * turn(1, 2, 3),
            greaterThan(-1e-6),
            reason: why,
          );
        }
        // (Every triangle looks up.)
        for (var t = 0; t < m.triangleCount; t++) {
          Vector3 v(int k) {
            final i = m.indices[t * 3 + k] * 3;
            return Vector3(
              m.positions[i],
              m.positions[i + 1],
              m.positions[i + 2],
            );
          }

          final n = (v(1) - v(0)).cross(v(2) - v(0));
          expect(n.y, greaterThan(-1e-4), reason: why);
        }
      }
    }
  });

  test('the picture: white at its rim, dark in the middle, the crown\'s '
      'lighter and broken', () {
    final t = roomTexture(shadowTexture)!;
    expect((t.w, t.h), (shadowSize, shadowSize * 2));
    final px = t.pixels;
    int at(int x, int y) => px[y * t.w + x] & 0xFFFFFF;
    int lum(int c) => (c >> 16 & 255) + (c >> 8 & 255) + (c & 255);
    for (final row in [0, 1]) {
      final y0 = row * shadowSize;
      // (Its whole edge white: no line where a shadow ends.)
      for (var k = 0; k < shadowSize; k++) {
        expect(at(k, y0), 0xFFFFFF);
        expect(at(k, y0 + shadowSize - 1), 0xFFFFFF);
        expect(at(0, y0 + k), 0xFFFFFF);
        expect(at(shadowSize - 1, y0 + k), 0xFFFFFF);
      }
    }
    final contact = at(shadowSize ~/ 2, shadowSize ~/ 2);
    final crown = at(shadowSize ~/ 2, shadowSize + shadowSize ~/ 2);
    expect(lum(contact), lessThan(lum(0xFFFFFF) * 0.6));
    expect(lum(crown), greaterThan(lum(contact)));
    expect(lum(crown), lessThan(lum(0xFFFFFF) * 0.8));
    // (A little blue: shade lit by the sky.)
    expect(contact & 255, greaterThan(contact >> 16 & 255));
    // (The crown's: more than a few shades of it, in pieces.)
    final shades = {
      for (var y = shadowSize; y < shadowSize * 2; y++)
        for (var x = 0; x < shadowSize; x++) at(x, y),
    };
    expect(shades.length, greaterThan(6));
  });

  test('the same at every time of day and wet or dry; none indoors', () {
    final d = townEdgeSample;
    List<(String, int)> shadows(RoomDesign d) => [
      for (final p in buildRoomModel(d).root.all)
        if (p.material == shadowMaterial) (p.name, p.mesh!.vertexCount),
    ];
    final day = shadows(d);
    expect(day.length, greaterThan(40));
    for (final t in DayTime.values) {
      expect(shadows(withTimeOfDay(d, t)), day, reason: t.name);
    }
    expect(shadows(d.copyWith(wet: 1)), day);
    // (Under snow too, and no snow settles on a shadow.)
    final snowy = buildRoomModel(d.copyWith(snow: 0.7));
    expect(
      snowy.root.all.where((p) => p.material == shadowMaterial).length,
      day.length,
    );
    for (final s in roomSamples) {
      if (s.outdoor) continue;
      expect(shadows(s), isEmpty, reason: s.name);
    }
  });

  test(
    'the Creator draws a shadow as the file says: a filter, unlit',
    () async {
      final view = await instantiateRoom(buildRoomModel(townEdgeSample));
      var seen = 0;
      void walk(Node n) {
        if (n.name.endsWith('_shadow') && n.mesh != null) {
          seen++;
          final s = n.material!;
          expect(s.name, shadowMaterial);
          expect(s.lit, isFalse);
          expect(s.texture, isNotNull);
          expect(s.clear!.glow, isFalse);
          expect(s.clear!.tint, 1);
          expect(s.clear!.cover, 0);
          expect(s.clear!.shine, 0);
        }
        n.children.forEach(walk);
      }

      walk(view.root);
      expect(seen, greaterThan(40));
      view.dispose();
    },
  );

  test('on bumpy land no ground shows through a shadow, and flat land pays '
      'nothing for it', () {
    RoomDesign land({required bool bumpy}) {
      final d = RoomDesign(
        name: 'Bumps',
        width: 80,
        depth: 60,
        floor: 'phLitter',
        outdoor: true,
      );
      var t = RoomTerrain.flat(d);
      if (bumpy) {
        for (final (x, z) in const [(12.0, 12.0), (20.0, 14.0), (27.0, 11.0)]) {
          for (var k = 0; k < 3; k++) {
            t = t.brush(TerrainTool.raise, x, z, 4, 4)!;
          }
        }
      }
      return placeObject(
        repairRoom(
          d.copyWith(
            terrain: () => t,
            linings: const [
              RoomLining(
                id: 'w',
                kind: LiningKind.pines,
                points: [(10, 22), (70, 22)],
              ),
            ],
          ),
        ),
        'ntdPineBroad',
        38,
        32,
        0,
      ).$1!;
    }

    int check(RoomDesign d) {
      var tris = 0, seen = 0;
      final model = buildRoomModel(d);
      void walk(RoomPart p, Matrix4 at) {
        final here = at.multiplied(
          Matrix4.compose(p.position, p.rotation, Vector3.all(1)),
        );
        if (p.extras['shadow'] == true) {
          final m = p.mesh!;
          tris += m.triangleCount;
          for (var i = 0; i < m.indices.length; i += 3) {
            final v = [
              for (var k = 0; k < 3; k++)
                here.transformed3(
                  Vector3(
                    m.positions[m.indices[i + k] * 3],
                    m.positions[m.indices[i + k] * 3 + 1],
                    m.positions[m.indices[i + k] * 3 + 2],
                  ),
                ),
            ];
            for (final (a, b, c) in const [
              (0.34, 0.33, 0.33),
              (0.5, 0.5, 0.0),
              (0.0, 0.5, 0.5),
              (0.5, 0.0, 0.5),
            ]) {
              final q = v[0] * a + v[1] * b + v[2] * c;
              seen++;
              expect(
                q.y - groundHeight(d, q.x, q.z),
                greaterThan(0),
                reason: '${p.name} at ${q.x}, ${q.z}',
              );
            }
          }
        }
        for (final c in p.children) {
          walk(c, here);
        }
      }

      walk(model.root, Matrix4.identity());
      expect(seen, greaterThan(100));
      return tris;
    }

    // (As many as it always was: 8 to each half metre-long strip side.)
    final flat = check(land(bumpy: false));
    expect(flat, lessThan(600));
    expect(check(land(bumpy: true)), greaterThan(flat));
  });
}
