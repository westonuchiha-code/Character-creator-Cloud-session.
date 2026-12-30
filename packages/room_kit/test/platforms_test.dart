// Moving platforms in rooms and outdoors (platforms.dart,
// platform_fit.dart): every kind and construction goes in, comes out in
// the file and moves there as `platformAt` says; a rider's feet stay on
// it; nothing goes through a wall unless it is told to.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart'
    show Matrix4, Node, Vector3, loadGltfModel;
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

Map<String, Object?> json(Uint8List glb) {
  final bd = ByteData.sublistView(glb);
  final len = bd.getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(glb.sublist(20, 20 + len)))
      as Map<String, Object?>;
}

const hall = RoomDesign(name: 'Hall', width: 40, depth: 40, height: 7);
const yard = RoomDesign(
  name: 'Yard',
  width: 60,
  depth: 60,
  floor: 'phConcrete',
  outdoor: true,
);

RoomDesign put(
  RoomDesign d,
  RoomPlatform p, {
  int x = 18,
  int z = 18,
  int turn = 0,
  int level = 0,
  String id = 'p',
}) {
  final o = platformObject(p);
  final (n, why) = placeObject(
    d,
    o.type,
    x,
    z,
    turn,
    id: id,
    from: o,
    level: level,
  );
  if (n == null) fail('${p.motion.kind.name}: $why');
  return n;
}

Map<String, Node> named(Node root) {
  final out = <String, Node>{};
  void walk(Node n) {
    out[n.name] = n;
    n.children.forEach(walk);
  }

  walk(root);
  return out;
}

/// The node's own top and bottom, its middle and size in room space.
(Vector3, Vector3) box(Node root, Node of) {
  final lo = Vector3.all(1e9), hi = Vector3.all(-1e9);
  void walk(Node n, Matrix4 at, bool inside) {
    final m = at.multiplied(Matrix4.compose(n.position, n.rotation, n.scale));
    final here = inside || identical(n, of);
    if (here && n.mesh != null) {
      final p = n.mesh!.positions;
      for (var i = 0; i < p.length; i += 3) {
        final v = m.transformed3(Vector3(p[i], p[i + 1], p[i + 2]));
        Vector3.min(lo, v, lo);
        Vector3.max(hi, v, hi);
      }
    }
    for (final c in n.children) {
      walk(c, m, here);
    }
  }

  walk(root, Matrix4.identity(), false);
  return (lo, hi);
}

void main() {
  test('every construction and kind goes in, and there and back', () {
    for (final d in [hall, yard]) {
      for (final made in PlatformMade.values) {
        for (final k in PlatformKind.values) {
          final n = put(d, RoomPlatform.of(made, k));
          final back = repairRoom(
            RoomDesign.fromJson(jsonDecode(jsonEncode(n.toJson())))!,
          );
          expect(back.object('p'), n.object('p'), reason: '$made $k');
        }
      }
    }
  });

  test('every size stands in its footprint, its top flat where it says', () {
    for (final made in PlatformMade.values) {
      for (final (w, dd) in [(2, 2), (3, 8), (16, 2), (16, 16)]) {
        for (final k in [
          PlatformKind.glide,
          PlatformKind.swing,
          PlatformKind.drop,
          PlatformKind.crush,
        ]) {
          for (final d in [hall, yard]) {
            final n = put(
              d,
              RoomPlatform.of(made, k).copyWith(width: w, depth: dd),
              x: 10,
              z: 10,
            );
            final p = n.object('p')!.platform!;
            final (sw, st, sd) = p.size;
            final t = roomObjectType(n.object('p')!.type)!;
            for (final part in t.shape().parts) {
              final pos = part.mesh.positions;
              for (var i = 0; i < pos.length; i += 3) {
                final v = part.transform.transformed3(
                  Vector3(pos[i], pos[i + 1], pos[i + 2]),
                );
                final why = '${t.id} ${part.group}';
                expect(v.x.abs(), lessThan(t.w * 0.25 + 0.001), reason: why);
                expect(v.z.abs(), lessThan(t.d * 0.25 + 0.001), reason: why);
                expect(v.y, greaterThan(-0.001), reason: why);
                if (part.group != 'platform') continue;
                expect(v.x.abs(), lessThan(sw / 2 + 0.01), reason: why);
                expect(v.z.abs(), lessThan(sd / 2 + 0.01), reason: why);
                // (Its chains' eyes stand 7 cm up.)
                expect(
                  v.y,
                  lessThan(p.top + (p.hung ? 0.08 : 0.013)),
                  reason: why,
                );
                if (made != PlatformMade.magic) {
                  expect(v.y, greaterThan(p.top - st - 0.05), reason: why);
                }
              }
            }
          }
        }
      }
    }
  });

  test('its way stops short of walls, ceiling, floor and things', () {
    for (final k in PlatformKind.values) {
      for (var turn = 0; turn < 4; turn++) {
        // (In a corner of a low room, with a deck and a crate about.)
        var d = const RoomDesign(name: 'Low', width: 14, depth: 14, height: 3);
        d = d.copyWith(
          decks: [
            RoomDeck(id: 'd', x: 8, z: 0, width: 6, depth: 14, height: 2.2),
          ],
        );
        final n = put(
          d,
          RoomPlatform.of(PlatformMade.stone, k),
          x: 1,
          z: 1,
          turn: turn,
        );
        final o = n.object('p')!, p = o.platform!;
        final m = platformMotionIn(n, o)!;
        final (x, y, z, a) = objectPlacement(n, o);
        final (w, t, dd) = p.size;
        final odd = turn.isOdd;
        final hw = (odd ? dd : w) / 2, hd = (odd ? w : dd) / 2;
        final s = PlatformState(m);
        for (var i = 0; i < 900; i++) {
          final now = platformAt(m, s, 1 / 60, i < 500);
          if (!now.solid) continue;
          final (ox, oy, oz) = now.offset;
          final px = x + ox * math.cos(a) + oz * math.sin(a);
          final pz = z - ox * math.sin(a) + oz * math.cos(a);
          final top = y + p.top + oy;
          final why = '${k.name} turned $turn at $i';
          expect(px - hw, greaterThan(-3.5 - 1e-6), reason: why);
          expect(pz - hd, greaterThan(-3.5 - 1e-6), reason: why);
          expect(pz + hd, lessThan(3.5 + 1e-6), reason: why);
          expect(top, lessThan(3.0), reason: why);
          expect(top - t, greaterThan(-1e-3), reason: why);
          // (Not into the deck's slab, 2 to 2.2 m up from x = 0.5.)
          if (top > 2.01 && top - t < 2.19) {
            expect(px + hw, lessThan(0.5 + 0.02), reason: why);
          }
        }
      }
    }
  });

  test('one that turns is stopped only by what its sweep meets', () {
    // 1 x 3 m on its middle: out to 1.58 m all round.
    final p = RoomPlatform.of(
      PlatformMade.boards,
      PlatformKind.turn,
    ).copyWith(width: 6, depth: 2);
    double kept(RoomDesign d) => platformKept(d, d.object('p')!);
    // (Its middle 2 m from the wall behind, then 1 m.)
    expect(kept(put(hall, p, x: 16, z: 3)), 1);
    final near = put(hall, p, x: 16, z: 1);
    expect(kept(near), 0);
    expect(platformMotionIn(near, near.object('p')!)!.spin, 0);
    expect(near.object('p')!.platform!.motion.spin, isNot(0));
    // (A brazier in its way, then one just clear of it; it goes over a
    // low crate.)
    RoomDesign by(String thing, int z) =>
        placeObject(put(hall, p, x: 16, z: 18), thing, 18, z, 0).$1!;
    expect(kept(by('dwBrazier', 20)), 0);
    expect(kept(by('dwBrazier', 23)), 1);
    expect(kept(by('crate', 20)), 1);
    // (A round one about its middle needs no more room than it has.)
    final round = put(hall, p.copyWith(round: true), x: 0, z: 0);
    expect(kept(round), 1);
  });

  test('a round one is round: nothing of it out of its circle', () {
    for (final made in PlatformMade.values) {
      for (final cells in [2, 5, 16]) {
        for (final k in [
          PlatformKind.glide,
          PlatformKind.swing,
          PlatformKind.crush,
        ]) {
          final n = put(
            hall,
            RoomPlatform.of(made, k).copyWith(width: cells, round: true),
            x: 10,
            z: 10,
          );
          final p = n.object('p')!.platform!;
          final (w, t, d) = p.size;
          expect(w, d);
          expect(p.width, p.depth);
          var out = 0.0, top = 0.0;
          for (final part in roomObjectType(
            n.object('p')!.type,
          )!.shape().parts) {
            if (part.group != 'platform') continue;
            final pos = part.mesh.positions;
            for (var i = 0; i < pos.length; i += 3) {
              final v = part.transform.transformed3(
                Vector3(pos[i], pos[i + 1], pos[i + 2]),
              );
              out = math.max(out, math.sqrt(v.x * v.x + v.z * v.z));
              top = math.max(top, v.y);
              if (made != PlatformMade.magic) {
                expect(v.y, greaterThan(p.top - t - 0.05));
              }
            }
          }
          expect(out, closeTo(w / 2, 0.012), reason: '$made $cells $k');
          expect(top, closeTo(p.top, p.hung ? 0.08 : 0.013));
        }
      }
    }
  });

  test('told to, it goes through walls', () {
    final far = PlatformMotion.of(PlatformKind.glide).copyWith(to: (20, 0, 0));
    final p = RoomPlatform.of(PlatformMade.grid).copyWith(motion: far);
    final a = put(hall, p), b = put(hall, p.copyWith(throughWalls: true));
    expect(platformMotionIn(a, a.object('p')!)!.to.$1, inInclusiveRange(7, 10));
    expect(platformKept(a, a.object('p')!), lessThan(1));
    expect(platformMotionIn(b, b.object('p')!)!.to.$1, 20);
    // (Its own numbers stay as they were set.)
    expect(a.object('p')!.platform!.motion.to.$1, 20);
  });

  test('outdoors it keeps out of buildings and off rising ground', () {
    final far = PlatformMotion.of(PlatformKind.glide).copyWith(to: (12, 0, 0));
    final p = RoomPlatform.of(PlatformMade.boards).copyWith(motion: far);
    final open = put(yard, p, x: 10, z: 24);
    expect(platformKept(open, open.object('p')!), 1);
    final d = repairRoom(
      yard.copyWith(buildings: [BuildingType.autoShop.make('shop', 26, 16)]),
    );
    final n = put(d, p, x: 10, z: 24);
    expect(platformKept(n, n.object('p')!), lessThan(1));
  });

  test('hung ones meet the ceiling, or have a frame', () {
    for (final k in [PlatformKind.swing, PlatformKind.drop]) {
      final high = put(hall, RoomPlatform.of(PlatformMade.boards, k));
      expect(high.object('p')!.platform!.ceiling, isFalse);
      final low = put(
        hall.copyWith(height: 3),
        RoomPlatform.of(PlatformMade.boards, k),
      );
      final p = low.object('p')!.platform!;
      expect(p.ceiling, isTrue);
      expect(p.pivot, closeTo(3, 0.011));
      final out = put(yard, RoomPlatform.of(PlatformMade.boards, k));
      expect(out.object('p')!.platform!.ceiling, isFalse);
    }
  });

  test('the file read back stands where the function says', () async {
    for (final d in [hall, yard]) {
      for (final (i, k) in PlatformKind.values.indexed) {
        var n = put(
          d,
          RoomPlatform.of(PlatformMade.values[i % 4], k),
          turn: i % 4,
        );
        if (k.clock) {
          final o = n.object('p')!;
          final (m, why) = changePlatform(
            n,
            'p',
            o.platform!.copyWith(
              motion: o.platform!.motion.copyWith(phase: 0.3),
            ),
          );
          expect(why, isNull);
          n = m!;
        }
        final glb = exportRoomGlb(n);
        final nodes = (json(glb)['nodes']! as List)
            .cast<Map<String, Object?>>();
        final e =
            nodes.firstWhere((e) => e['name'] == 'obj_p')['extras']! as Map;
        final motion = e['motion'] as Map;
        final node = nodes.firstWhere((e) => e['name'] == motion['node']);
        final read = PlatformMotion.fromJson(motion)!;
        final own = platformMotionIn(n, n.object('p')!)!;
        final a = PlatformState(read), b = PlatformState(own);
        final first = platformAt(read, a, 0, false).offset;
        platformAt(own, b, 0, false);
        // (Saved where it is as the room starts.)
        final rest = (motion['rest'] as List).cast<num>();
        final at = (node['translation'] as List? ?? [0, 0, 0]).cast<num>();
        for (final (j, v) in [first.$1, first.$2, first.$3].indexed) {
          expect(at[j], closeTo(rest[j] + v, 2e-4), reason: k.name);
        }
        for (var s = 0; s < 1200; s++) {
          final on = k == PlatformKind.drop ? s % 700 > 100 : true;
          a.on = b.on = on;
          final x = platformAt(read, a, 1 / 60, s % 500 < 200);
          final y = platformAt(own, b, 1 / 60, s % 500 < 200);
          expect(x.offset, y.offset, reason: k.name);
          expect(x.solid, y.solid);
        }
        // (Turned as it says.)
        final q = (node['rotation'] as List? ?? [0, 0, 0, 1]).cast<num>();
        final by = platformAt(own, PlatformState(own), 0, false).turn;
        expect(
          (q[1] * math.cos(by / 2) - q[3] * math.sin(by / 2)).abs(),
          closeTo(0, 1e-4),
          reason: k.name,
        );
        if (k == PlatformKind.turn) continue;
        // The box a rider stands on is the platform as it is drawn.
        final root = (await loadGltfModel(glb)).node;
        final (lo, hi) = box(root, named(root)[motion['node']]!);
        final solid = motion['solid'] as Map;
        final (px, py, pz, _) = objectPlacement(n, n.object('p')!);
        final size = [
          for (var j = 0; j < 3; j++)
            ((solid['max'] as List)[j] as num) -
                ((solid['min'] as List)[j] as num),
        ];
        final odd = (i % 4).isOdd;
        expect(
          hi.x - lo.x,
          closeTo(odd ? size[2] : size[0], 0.05),
          reason: k.name,
        );
        expect(
          hi.z - lo.z,
          closeTo(odd ? size[0] : size[2], 0.05),
          reason: k.name,
        );
        expect(hi.y, closeTo(py + rest[1] + first.$2, 0.075), reason: k.name);
        expect(px.isFinite && pz.isFinite, isTrue);
        // (Every number of its kind is there under its own name.)
        for (final MapEntry(:key, :value) in own.toJson().entries) {
          expect(motion[key], value, reason: '${k.name}: $key');
        }
        expect(motion['carries'], isTrue);
        expect(motion['starts'], k.starts);
      }
    }
  });

  test('what it is solid by goes with it, and nothing stays behind', () {
    Map<String, Map> extras(RoomDesign d) => {
      for (final n in (json(exportRoomGlb(d))['nodes']! as List).cast<Map>())
        if (n['extras'] case final Map e) '${n['name']}': e,
    };
    var frames = 0;
    final hall = extras(
      roomSamples.firstWhere((d) => d.name == 'Platform hall'),
    );
    final platforms = [
      for (final n in hall.keys)
        if (n.endsWith('_platform')) n,
    ];
    expect(platforms, hasLength(greaterThan(9)));
    for (final n in platforms) {
      final object = hall['obj_${n.replaceAll('_platform', '')}']!;
      final box = (object['motion'] as Map)['solid'] as Map;
      final own = ((hall[n]!['solids'] as List).single as Map);
      expect(own['top'], 0, reason: n);
      expect(own['bottom'], closeTo((box['min'] as List)[1] as num, 1e-3));
      final xs = [for (final p in own['outline'] as List) (p as List)[0]];
      expect(
        xs.cast<num>().reduce((a, b) => a > b ? a : b),
        closeTo((box['max'] as List)[0] as num, 1e-3),
        reason: n,
      );
      // (What is left on the object is its frame, if it has one: outside
      // the platform's own floor.)
      final top = ((object['motion'] as Map)['rest'] as List)[1] as num;
      for (final s in (object['solids'] as List? ?? []).cast<Map>()) {
        frames++;
        final z = [
          for (final p in s['outline'] as List) ((p as List)[1] as num).abs(),
        ].reduce((a, b) => a < b ? a : b);
        expect(
          z > ((box['max'] as List)[2] as num) - 0.1 ||
              (s['bottom'] as num) > top + 1,
          isTrue,
          reason: '$n leaves $s',
        );
      }
    }
    expect(frames, greaterThan(0));
    // The dungeon's own platform the same.
    final d = placeObject(
      const RoomDesign(name: 'x', width: 10, depth: 10),
      'dwPlatform',
      4,
      4,
      0,
      id: 'p',
    ).$1!;
    final x = extras(d);
    expect(x['p_platform']!['solids'], isNotEmpty);
    for (final s in (x['obj_p']!['solids'] as List? ?? []).cast<Map>()) {
      expect(s['top'], lessThan(0.15));
    }
  });

  test('a lever starts it, and the file says so', () {
    var n = put(hall, RoomPlatform.of(PlatformMade.boards, PlatformKind.drop));
    final (l, why) = placeObject(n, 'dwFloorLever', 4, 4, 0, id: 'lever');
    expect(why, isNull);
    n = l!.copyWith(
      objects: [
        for (final o in l.objects)
          o.id == 'lever'
              ? o.copyWith(links: const [RoomLink('p', 'toggle')])
              : o,
      ],
    );
    n = repairRoom(n);
    final nodes = (json(exportRoomGlb(n))['nodes']! as List)
        .cast<Map<String, Object?>>();
    final e = nodes.firstWhere((e) => e['name'] == 'obj_p')['extras']! as Map;
    expect((e['motion'] as Map)['on'], isFalse);
    expect((e['motion'] as Map)['triggers'], [
      {'node': 'obj_lever', 'action': 'toggle'},
    ]);
  });

  test('a rider\'s feet stay on it all the way round', () {
    // (Each one's lowest point standing, from their own file's shape.)
    final people = {
      for (final (name, d) in [
        ('smallest', smallest()),
        ('tallest', tallest()),
      ])
        name: feet(d),
    };
    for (final MapEntry(key: who, value: (sole, height)) in people.entries) {
      expect(sole.abs(), lessThan(0.03), reason: who);
      expect(height, greaterThan(0.5));
      for (final k in PlatformKind.values) {
        final n = put(hall, RoomPlatform.of(PlatformMade.stone, k), turn: 1);
        final o = n.object('p')!;
        final m = platformMotionIn(n, o)!;
        final s = PlatformState(m)..on = true;
        final rest = o.platform!.top;
        var now = platformAt(m, s, 0, false);
        var y = rest + now.offset.$2 - sole;
        for (var i = 0; i < 1800; i++) {
          final rides = now.solid;
          now = platformAt(m, s, 1 / 60, rides);
          // (Off it when it is gone; on again when it is back.)
          y = rides && now.solid
              ? y + now.moved.$2
              : rest + now.offset.$2 - sole;
          expect(
            y + sole,
            closeTo(rest + now.offset.$2, 1e-6),
            reason: '$who on ${k.name} at $i',
          );
        }
        // Room over their head, where nothing says there is less.
        final over = platformHeadroom(n, o);
        if (k != PlatformKind.crush && over != null) {
          expect(over, greaterThan(height), reason: '$who on ${k.name}');
        }
      }
    }
  });
}

const _least = Proportions(
  height: Proportions.min,
  head: Proportions.max,
  legs: Proportions.min,
);
const _most = Proportions(height: Proportions.max, legs: Proportions.max);
CharacterDesign smallest() => boDesign.copyWith(proportions: _least);
CharacterDesign tallest() => keiDesign.copyWith(proportions: _most);

/// [d]'s lowest point as it stands and how tall it is, from its file.
(double, double) feet(CharacterDesign d) {
  final info = exportFacetGlbInfo(FacetModel.build(d.toSpec()), faces: false);
  final e = info.json['extras']! as Map;
  final (lo, _) = readExportBounds(e['bounds'])!;
  return (lo[1], (e['height']! as num).toDouble());

  group('over a pit and under a yard\'s open sky', () {
    RoomDesign over({
      double deep = 6,
      bool bottomless = false,
      bool sky = true,
    }) {
      final d = RoomDesign(
        name: 'Moat',
        width: 40,
        depth: 40,
        height: 5,
        openSky: sky,
        pits: [
          RoomPit(
            id: 'moat',
            x: 12,
            z: 12,
            width: 16,
            depth: 16,
            deep: deep,
            bottomless: bottomless,
          ),
        ],
      );
      final r = repairRoom(d);
      expect(r.pits, hasLength(1));
      return r;
    }

    RoomPlatform plate(PlatformMotion m, {double top = 0.5}) => RoomPlatform.of(
      PlatformMade.stone,
      m.kind,
    ).copyWith(top: top, motion: m);

    test('each kind but one in a frame goes in, stays, and is exported', () {
      final d = over();
      for (final kind in PlatformKind.values) {
        final p = RoomPlatform.of(PlatformMade.stone, kind);
        final o = platformObject(p);
        final (n, why) = placeObject(d, o.type, 18, 18, 0, id: 'p', from: o);
        if (p.hung) {
          expect(why, 'There is a pit there', reason: kind.name);
          continue;
        }
        expect(why, isNull, reason: kind.name);
        expect(repairRoom(n!).objects, hasLength(1), reason: kind.name);
        final nodes = (json(exportRoomGlb(n))['nodes']! as List).cast<Map>();
        final m =
            nodes.firstWhere((e) => e['name'] == 'obj_p')['extras'] as Map;
        expect((m['motion'] as Map)['kind'], kind.name);
      }
    });

    test('goes down as deep as the pit is, no deeper', () {
      PlatformMotion down(double deep, {bool bottomless = false}) {
        final d = over(deep: deep, bottomless: bottomless);
        final n = put(d, plate(PlatformMotion(to: (0, -8, 0))));
        return platformMotionIn(n, n.objects.single)!;
      }

      final six = down(6);
      expect(six.to.$2, lessThan(-5));
      expect(six.to.$2, greaterThan(-6.5));
      expect(down(2).to.$2, greaterThan(-2.5));
      expect(down(6, bottomless: true).to.$2, closeTo(-8, 1e-6));
    });

    test('down in it, its sides are in the way', () {
      final d = over();
      // From the pit's middle out past its edge, low and high.
      double far(double top, double dy) {
        final n = put(d, plate(PlatformMotion(to: (7, dy, 0)), top: top));
        return platformKept(n, n.objects.single);
      }

      expect(far(1, 0), 1);
      expect(far(1, -4), lessThan(1));
    });

    test('a yard has no ceiling: up over its walls, no headroom', () {
      final up = plate(PlatformMotion(to: (0, 9, 0)));
      final open = put(over(), up);
      expect(platformKept(open, open.objects.single), 1);
      expect(platformHeadroom(open, open.objects.single), isNull);
      final shut = put(over(sky: false), up);
      expect(platformKept(shut, shut.objects.single), lessThan(1));
    });
  });
}
