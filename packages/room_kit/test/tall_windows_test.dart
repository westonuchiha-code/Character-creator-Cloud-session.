// The tall windows (windows.dart, window_build.dart): every shape at
// every size in walls of every height, their glass, and the light a
// window throws in, read back from the .glb.
import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'road_town_test.dart' show glbBin, glbFloats, glbUshorts;

final _tall = [
  for (final s in openingStyles)
    if (s.tall != null) s,
];

RoomOpening _win(
  String style,
  RoomWall wall,
  int at, {
  String id = 'w',
  int? width,
  double? tall,
  double? sill,
  int? light = 0xFFFFD890,
}) => RoomOpening.of(id, openingStyle(style), wall, at).copyWith(
  width: width,
  tall: () => tall,
  sillAt: () => sill,
  light: () => light,
);

RoomDesign _room({
  int width = 20,
  int depth = 16,
  double height = 6,
  List<RoomOpening> openings = const [],
  List<RoomDeck> decks = const [],
  bool rough = false,
  bool vaulted = false,
}) => repairRoom(
  RoomDesign(
    name: 'Windows',
    width: width,
    depth: depth,
    height: height,
    openings: openings,
    decks: decks,
    rough: rough,
    vaulted: vaulted,
  ),
);

Iterable<RoomPart> _parts(RoomPart p) sync* {
  yield p;
  for (final c in p.children) {
    yield* _parts(c);
  }
}

double _area(List<(double, double)> p) {
  var a = 0.0;
  for (var i = 0; i < p.length; i++) {
    final q = p[(i + 1) % p.length];
    a += p[i].$1 * q.$2 - q.$1 * p[i].$2;
  }
  return a / 2;
}

/// The area of [m]'s triangles facing [z] along the wall's own z.
double _facing(Mesh m, double z) {
  var a = 0.0;
  Vector3 at(int i) => Vector3(
    m.positions[i * 3],
    m.positions[i * 3 + 1],
    m.positions[i * 3 + 2],
  );
  for (var t = 0; t < m.indices.length; t += 3) {
    if ((m.normals[m.indices[t] * 3 + 2] - z).abs() > 0.01) continue;
    final p = at(m.indices[t]);
    a += (at(m.indices[t + 1]) - p).cross(at(m.indices[t + 2]) - p).length / 2;
  }
  return a;
}

void main() {
  test('every shape: a convex outline, the hole its corners look at', () {
    for (final s in TallShape.values) {
      for (final (l, h) in [(0.7, 0.8), (1.7, 3.0), (3.7, 1.0), (2.0, 6.0)]) {
        final (line, c) = tallOutline(s, 0, l, 1, 1 + h);
        for (final (x, y) in line) {
          expect(x, inInclusiveRange(-1e-9, l + 1e-9));
          expect(y, inInclusiveRange(1 - 1e-9, 1 + h + 1e-9));
        }
        for (var i = 0; i < line.length; i++) {
          final (ax, ay) = line[i];
          final (bx, by) = line[(i + 1) % line.length];
          final (cx, cy) = line[(i + 2) % line.length];
          final turn = (bx - ax) * (cy - by) - (by - ay) * (cx - bx);
          expect(turn, greaterThan(-1e-9), reason: '$s $l x $h at $i');
        }
        expect(_area(line), greaterThan(0.4 * math.min(l, h) * math.min(l, h)));
        expect(outlineSpan(line, c.$2), isNotNull);
      }
    }
  });

  test('any wall, any size: in the wall, and the wall whole round it', () {
    for (final s in _tall) {
      for (final h in [2.2, 2.6, 3.6, 5.0, 6.8, 8.0]) {
        for (final width in {s.minCells, s.cells, s.maxCells}) {
          for (final (tall, sill) in [(null, null), (0.8, 4.0), (6.6, 0.2)]) {
            final d = _room(
              height: h,
              openings: [
                _win(
                  s.id,
                  RoomWall.back,
                  3,
                  width: width,
                  tall: tall,
                  sill: sill,
                ),
              ],
            );
            final why = '${s.id} $width in $h, $tall from $sill';
            final o = d.openings.single;
            expect(o.width, width, reason: why);
            final hole = openingHole(d, 'w')!;
            expect(hole.bottom, greaterThanOrEqualTo(0.2 - 1e-9), reason: why);
            expect(hole.top, lessThanOrEqualTo(h - 0.15 + 1e-9), reason: why);
            expect(hole.top - hole.bottom, greaterThan(0.6), reason: why);
            final m = buildRoomModel(d);
            final wall = _parts(
              _parts(m.root).firstWhere((p) => p.name == 'wall_back'),
            ).where((p) => p.mesh != null && p.material == 'walls');
            final (line, _) = tallOutline(
              s.tall!,
              0,
              hole.width,
              hole.bottom,
              hole.top,
            );
            expect(
              wall.fold(0.0, (a, p) => a + _facing(p.mesh!, 1)),
              closeTo(d.widthM * h - _area(line), 0.02),
              reason: why,
            );
          }
        }
      }
    }
  });

  test('to about 6 m in a high wall', () {
    for (final s in _tall) {
      final round = s.tall == TallShape.round;
      final d = _room(
        height: 8,
        openings: [
          _win(s.id, RoomWall.back, 2, width: s.maxCells, tall: 6, sill: 0.8),
        ],
      );
      final hole = openingHole(d, 'w')!;
      expect(hole.top - hole.bottom, closeTo(round ? 5.7 : 6, 0.01));
    }
  });

  test('its own size, glass and light in the design; none in an old one', () {
    final d = _room(
      openings: [
        _win(
          'tallColoured',
          RoomWall.left,
          3,
          width: 5,
          tall: 4.2,
          sill: 1.2,
        ).copyWith(glass: () => 'zigzag', tint: () => 'arcade', power: 1.5),
        _win('round', RoomWall.back, 3, id: 'old', light: null),
      ],
    );
    final j = d.toJson();
    expect(RoomDesign.fromJson(j), d);
    final [a, b] = (j['openings']! as List).cast<Map>();
    expect(
      (a['height'], a['sill'], a['glass'], a['tint'], a['light'], a['power']),
      (4.2, 1.2, 'zigzag', 'arcade', '#FFD890', 1.5),
    );
    for (final k in ['height', 'sill', 'glass', 'tint', 'light', 'power']) {
      expect(b.containsKey(k), isFalse, reason: k);
    }
  });

  test('every glass in every colour and shape, many colours and leads', () {
    for (final (p, _) in windowGlass) {
      for (final (t, _, _) in windowTints) {
        for (final s in TallShape.values) {
          final id = windowGlassId(
            p,
            t,
            s,
            1.7,
            s == TallShape.round ? 1.7 : 3,
          );
          final tex = roomTexture(id)!;
          expect(tex.pixels.toSet().length, greaterThan(12), reason: id);
          expect(identical(roomTexture(id), tex), isTrue);
        }
      }
    }
  });

  test('under an arched ceiling its shape stays clear of the arch', () {
    for (final s in _tall) {
      final d = _room(
        width: 24,
        depth: 14,
        height: 6.4,
        vaulted: true,
        openings: [
          _win(
            s.id,
            RoomWall.left,
            1,
            width: s.minCells + 1,
            tall: 6,
            sill: 0.8,
          ),
          _win(s.id, RoomWall.right, 5, id: 'v', width: 4, tall: 6, sill: 0.8),
        ],
      );
      final (_, rise) = vaultRise(d);
      expect(rise, greaterThan(0));
      final half = d.depthM / 2;
      for (final o in d.openings) {
        final hole = openingHole(d, o.id)!;
        final (line, _) = tallOutline(
          s.tall!,
          -hole.width / 2,
          hole.width,
          hole.bottom,
          hole.top,
        );
        final mid = (o.at + o.width / 2) * RoomDesign.cell - half;
        for (final (x, y) in line) {
          final a = ((mid + x) / half).clamp(-1.0, 1.0);
          expect(
            y,
            lessThan(6.4 - rise + rise * math.sqrt(1 - a * a) - 0.1),
            reason: '${s.id} ${o.id}',
          );
        }
      }
    }
  });

  test('the light falls on the floor, a deck and the far wall, not a door', () {
    final d = _room(
      width: 24,
      depth: 7,
      openings: [
        _win('tallPointed', RoomWall.back, 2, id: 'a', width: 4, tall: 4.6),
        _win('tallLeaded', RoomWall.back, 14, id: 'b', width: 6, tall: 4.6),
        RoomOpening.of('door', openingStyle('plank'), RoomWall.front, 4),
      ],
      decks: const [
        RoomDeck(id: 'deck1', x: 14, z: 2, width: 6, depth: 3, height: 1),
      ],
    );
    expect(d.decks, hasLength(1));
    final m = buildRoomModel(d);
    final casts = [
      for (final p in _parts(m.root))
        if (p.extras['windowLight'] != null) p,
    ];
    expect(
      {for (final p in casts) '${p.extras['windowLight']} ${p.extras['on']}'},
      {'a floor', 'a wall', 'b floor', 'b deck', 'b wall'},
    );
    // (In the glb: where each lies in the room.)
    final glb = exportRoomGlb(d), j = glbJson(glb), bin = glbBin(glb);
    final nodes = (j['nodes']! as List).cast<Map>();
    Map node(String n) => nodes.firstWhere((x) => x['name'] == n);
    List<double> pos(String n) {
      final prim =
          (((j['meshes']! as List)[node(n)['mesh'] as int] as Map)['primitives']
                      as List)
                  .first
              as Map;
      return glbFloats(j, bin, (prim['attributes'] as Map)['POSITION'] as int);
    }

    for (final p in casts) {
      final v = pos(p.name);
      expect(v, isNotEmpty);
      for (var i = 0; i < v.length; i += 3) {
        switch (p.extras['on']) {
          case 'floor':
            expect(v[i + 1], closeTo(0.022, 0.001));
            expect(v[i].abs(), lessThanOrEqualTo(6.001));
            expect(v[i + 2].abs(), lessThanOrEqualTo(1.751));
          case 'deck':
            expect(v[i + 1], closeTo(1.022, 0.001));
          default:
            expect(v[i + 2], closeTo(0.006, 0.001));
            expect(v[i + 1], inInclusiveRange(-0.001, 6.0));
        }
      }
    }
    // (Its extras: what a game needs.)
    final w = (j['extras']! as Map)['windowLights'] as Map;
    expect(w['darkFile'], windowsDarkSuffix);
    final list = (w['windows'] as List).cast<Map>();
    expect([for (final x in list) x['opening']], ['a', 'b']);
    for (final x in list) {
      node(x['node'] as String);
      node(x['glass'] as String);
      node('${x['glass']}_off');
      for (final c in (x['casts'] as List).cast<String>()) {
        final mesh = (j['meshes']! as List)[node(c)['mesh'] as int] as Map;
        final prim = (mesh['primitives'] as List).first as Map;
        final mat = (j['materials']! as List)[prim['material'] as int] as Map;
        expect(mat['alphaMode'], 'BLEND');
        expect((mat['extras'] as Map)['blend'], 'add');
      }
      expect((x['colour'], x['strength']), ('#FFD890', 1));
      expect((x['soft'] as Map)['range'], greaterThan(1));
    }
    // (And beside it: the same room, its windows dark.)
    final files = roomTimeOfDayFiles(d);
    expect(files.keys, [windowsDarkSuffix]);
    final dark = glbJson(files.values.single);
    expect((dark['extras']! as Map).containsKey('windowLights'), isFalse);
    expect('${dark['nodes']}'.contains('_cast'), isFalse);
  });

  test('its soft light is baked into the room, brighter near it', () {
    double sum(RoomDesign d) {
      final glb = exportRoomGlb(d), j = glbJson(glb), bin = glbBin(glb);
      var all = 0.0;
      for (final n in (j['nodes']! as List).cast<Map>()) {
        if (!'${n['name']}'.startsWith('wall_left') || n['mesh'] == null) {
          continue;
        }
        final mesh = (j['meshes']! as List)[n['mesh'] as int] as Map;
        final prim = (mesh['primitives'] as List).first as Map;
        final c = (prim['attributes'] as Map)['COLOR_0'] as int;
        all += glbUshorts(j, bin, c).fold(0.0, (a, b) => a + b);
      }
      expect(all, greaterThan(0));
      return all;
    }

    RoomDesign at(int? light, [double power = 1]) => _room(
      openings: [
        _win(
          'tallLeaded',
          RoomWall.back,
          1,
          width: 5,
          light: light,
        ).copyWith(power: power),
      ],
    );
    final none = sum(at(null)), one = sum(at(0xFFFFFFFF));
    expect(one, greaterThan(none * 1.001));
    expect(sum(at(0xFFFFFFFF, 2)), greaterThan(one));
  });

  test('every window style can throw light, in every look and wall', () async {
    for (final s in openingStyles) {
      if (s.kind != OpeningKind.window) continue;
      for (final style in RoomStyle.values) {
        for (final rough in [false, true]) {
          final d = _room(
            rough: rough,
            height: 5,
            openings: [_win(s.id, RoomWall.right, 4)],
          ).copyWith(style: style);
          final m = buildRoomModel(d);
          final names = [for (final p in _parts(m.root)) p.name];
          expect(names, contains('w_glow'), reason: s.id);
          expect(names, contains('w_cast'), reason: s.id);
          for (final p in _parts(m.root)) {
            final tex = p.material.split(':');
            if (tex.length == 2 && p.mesh != null) {
              expect(roomTexture(tex[1]), isNotNull, reason: p.material);
            }
          }
          expect(
            (glbJson(exportRoomGlb(d))['extras']! as Map)['windowLights'],
            isNotNull,
          );
        }
      }
    }
    final v = await instantiateRoom(
      buildRoomModel(_room(openings: [_win('round', RoomWall.back, 4)])),
    );
    Iterable<Node> all(Node n) sync* {
      yield n;
      for (final c in n.children) {
        yield* all(c);
      }
    }

    final cast = all(v.root).firstWhere((n) => n.name == 'w_cast');
    expect(cast.visible, isTrue);
    v.setLight('w', false);
    expect(cast.visible, isFalse);
    v.setLight('w', true);
    expect(cast.visible, isTrue);
    v.dispose();
  });
}
