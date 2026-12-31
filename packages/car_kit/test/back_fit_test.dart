// What fills the back (parts/back_fit.dart, the 'backFit' slot, the
// 'back' and 'back2' colours) on every body: which fills each body
// takes and why the rest are marked, the fills staying in their room
// (behind the front seats' reach, inside the walls, under the roof, in
// the bed), what they cost in triangles, how they go with the rest of
// the interior, and the fill, its colours and its box read back from
// the exported .glb.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart' show glbJson;
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart' show roomObjectType, roomTextures;

/// What each body takes (beside 'none'), the rest marked with a reason.
const _takes = {
  'hotHatch': {
    'camper',
    'shopBox',
    'paper',
    'lined',
    'tools',
    'skatePile',
    'trash',
    'computers',
    'tinyRoom',
    'bottleCrates',
    'bar',
    ..._fitted,
  },
  'keiTruck': {
    'camper',
    'paper',
    'tools',
    'bikes',
    'skatePile',
    'parts',
    'atv',
    'lumber',
    'crates',
    'hay',
    'sacks',
    'firewood',
    'trash',
    'computers',
    'bottleCrates',
    'tarp',
    'canopy',
    'shopBox',
    'campKit',
    'soundWall',
  },
  'keiVan': {
    'shopBox',
    'paper',
    'lined',
    'camper',
    'tools',
    'bikes',
    'skatePile',
    'lounge',
    ..._room,
    ..._fitted,
  },
  'tallWagon': {
    'camper',
    'shopBox',
    'paper',
    'lined',
    'tools',
    'skatePile',
    'lounge',
    ..._room,
    ..._fitted,
  },
  'roadster': {'shopBox'},
  'gullwingCoupe': {'shopBox'},
  'microVan': {
    'shopBox',
    'paper',
    'lined',
    'camper',
    'tools',
    'bikes',
    'skatePile',
    'lounge',
    ..._room,
    ..._fitted,
  },
  'retroCoupe': {
    'paper',
    'lined',
    'soundWall',
    'shopBox',
    'showVan',
    'campKit',
  },
  'kei4x4': {
    'camper',
    'shopBox',
    'paper',
    'lined',
    'tools',
    'skatePile',
    'lounge',
    ..._room,
    ..._fitted,
  },
};

/// The fills made of the Room Creator's things that a cabin takes.
const _room = {'trash', 'computers', 'tinyRoom', 'bottleCrates', 'bar'};

/// The fitted interiors a cabin with room for a bed takes.
const _fitted = {'showVan', 'campKit', 'soundWall'};

/// The most triangles a fill may add of its own, and of the Room
/// Creator's things in it (low detail where round).
const _budget = 1500, _roomBudget = 3200;

/// Fills that cover a bed: over its sides and tailgate, down their
/// outsides.
const _covers = {'tarp', 'canopy'};

/// Fills that are a body of their own standing on a bed's walls (or,
/// with no bed, on the body's belt: a box back), out over the cab's
/// roof: held to their own plan ([ShopBoxPlan]).
const _boxes = {'shopBox'};

CarDesign _car(
  String body,
  String fit, {
  Map<String, String> more = const {},
}) => CarKit.repair(
  CarDesign(
    parts: {'body': body, 'rearCabin': 'cargoFloor', 'backFit': fit, ...more},
  ),
);

Iterable<CarPiece> _back(CarModel m) => m.pieces.where(
  (p) => p.name.startsWith('back.') || p.name == 'light.fairy',
);

/// [p]'s points (car space, at the ride height).
Iterable<Vector3> _points(CarPiece p) sync* {
  final v = p.mesh.positions;
  for (var i = 0; i < v.length; i += 3) {
    yield Vector3(v[i], v[i + 1], v[i + 2]) + p.position;
  }
}

void main() {
  final slot = CarKit.slot(BackFit.slot)!;

  test('the slot offers every fill, and the colours are channels', () {
    expect(
      [for (final o in slot.options) o.id],
      [for (final f in BackFit.values) f.name],
    );
    final ids = {for (final c in CarKit.channels) c.id};
    expect(ids, containsAll(['back', 'back2']));
    for (final w in CarKit.colorways) {
      expect(w.colors.keys, containsAll(['back', 'back2']), reason: w.label);
    }
  });

  for (final b in carBodies) {
    test('${b.id}: takes what it has room for, marks the rest', () {
      for (final o in slot.options) {
        final why = CarKit.fitProblem(o, b);
        if (o.id == 'none' || _takes[b.id]!.contains(o.id)) {
          expect(why, isNull, reason: '${b.id} ${o.id}');
        } else {
          expect(why, isNotNull, reason: '${b.id} ${o.id}');
          expect(why, isNotEmpty);
        }
      }
    });

    test('${b.id}: each fill stays in its room and in budget', () {
      final none = buildCarModel(_car(b.id, 'none'));
      expect(_back(none), isEmpty);
      final m0 = CarKit.mountsOf(b);
      final bed = bedBack(m0);
      final room = bed ?? cabinBack(m0.cabin);
      for (final f in _takes[b.id]!) {
        final d = _car(b.id, f);
        expect(d.parts['backFit'], f, reason: '${b.id} $f repaired away');
        final m = buildCarModel(d);
        final ps = _back(m).toList();
        expect(ps, isNotEmpty, reason: '${b.id} $f');
        final tris = ps.fold(0, (a, p) => a + p.mesh.triangleCount);
        final g = m.gameData['back'] as Map;
        final roomTris = g['roomTriangles'] as int;
        expect(g['triangles'], tris, reason: '${b.id} $f');
        expect(roomTris, lessThanOrEqualTo(_roomBudget), reason: '${b.id} $f');
        expect(
          tris - roomTris,
          lessThanOrEqualTo(_budget),
          reason: '${b.id} $f',
        );
        expect(
          (g['roomItems'] as List).isNotEmpty,
          _room.contains(f),
          reason: '${b.id} $f',
        );
        final lift = m.lift;
        const eps = 0.012;
        if (_boxes.contains(f)) {
          // (On the bed's walls, a hand wider than them; forward over
          // the cab's roof as far as its plan says, and no higher; its
          // awning's roll just outside its wall.)
          final plan = ShopBoxPlan.of(m0)!;
          final floor = bed?.floor ?? plan.foot;
          expect(plan.onBelt, bed == null, reason: b.id);
          expect(plan.half, lessThan(b.width / 2 + 0.03), reason: b.id);
          if (bed != null) {
            expect(plan.rear, greaterThanOrEqualTo(bed.rear - 0.08));
          }
          for (final p in ps) {
            for (final q in _points(p)) {
              final why = '${b.id} $f ${p.name} $q';
              // (Its rear doors stand on its back.)
              const doors = 0.016;
              expect(
                q.x,
                greaterThanOrEqualTo(plan.rear - doors - eps),
                reason: why,
              );
              expect(q.x, lessThanOrEqualTo(plan.nose + eps), reason: why);
              expect(
                q.z.abs(),
                lessThanOrEqualTo(plan.half + 0.09),
                reason: why,
              );
              expect(
                q.y - lift,
                greaterThanOrEqualTo(floor - eps),
                reason: why,
              );
              expect(
                q.y - lift,
                lessThanOrEqualTo(plan.top + eps),
                reason: why,
              );
              // (Over the cab: clear of its roof.)
              if (q.x > plan.front + eps) {
                expect(
                  q.y - lift,
                  greaterThanOrEqualTo(plan.shelf - eps),
                  reason: why,
                );
              }
            }
          }
          // (It takes damage as a part of its own, its stages drawn
          // from the cabin's page as it is; every stage is in the file.)
          for (final p in ps) {
            expect(damagePartOf(p, b.id), shopBoxPart, reason: p.name);
          }
          expect([
            for (final dp in damagePartsFor(d)) dp.id,
          ], contains(shopBoxPart));
          final hurt = buildCarModel(
            d.copyWith(damage: {'shopBox': 'wrecked'}),
          );
          final staged = [
            for (final p in hurt.pieces)
              if (p.name.startsWith('back.box.')) p,
          ];
          expect(staged, isNotEmpty, reason: b.id);
          for (final p in staged) {
            expect(p.stage, 3, reason: p.name);
            expect(p.cabin, isTrue, reason: p.name);
          }
          final stages = {
            for (final n
                in glbJson(exportCarGlb(m, damage: true))!['nodes'] as List)
              if (((n as Map)['extras'] as Map?)?['damagePart'] == shopBoxPart)
                (n['extras'] as Map)['damageStage'],
          };
          expect(stages, containsAll(['good', 'beatUp', 'damaged', 'wrecked']));
          if (plan.onBelt) {
            // (A box back: the body it stands over is cut away under it,
            // and what opened there is fixed; its doors open.)
            for (final p in m.pieces) {
              if (p.name.startsWith('back.') || p.wheel) continue;
              for (final q in _points(p)) {
                if (q.x < plan.front - eps) {
                  expect(
                    q.y - lift,
                    lessThanOrEqualTo(plan.foot + eps),
                    reason: '${b.id} ${p.name} $q under the box ${p.mover}',
                  );
                }
              }
            }
            final ids = {for (final mv in m.movers) mv.id};
            expect(ids, containsAll(['box.door.right', 'box.door.left']));
            expect(ids, isNot(contains('hatch')), reason: b.id);
            for (final p in m.pieces) {
              if (p.mover != null) {
                expect(ids, contains(p.mover), reason: '${b.id} ${p.name}');
              }
            }
            // (Read back from the file: the doors are nodes that open,
            // the box's pieces under them, the tail's door gone.)
            final json = glbJson(exportCarGlb(m))!;
            final nodes = [for (final n in json['nodes'] as List) n as Map];
            final names = {for (final n in nodes) n['name']};
            expect(
              names,
              containsAll([
                'box.door.right',
                'box.door.left',
                'back.box.door.right',
                'back.box.shell',
              ]),
              reason: b.id,
            );
            final opens = {
              for (final n in nodes)
                if ((n['extras'] as Map?)?['opens'] == true) n['name'],
            };
            expect(opens, containsAll(['box.door.right', 'box.door.left']));
            expect(opens, isNot(contains('hatch')), reason: b.id);
            final read =
                ((json['extras'] as Map)['gameData'] as Map)['back'] as Map;
            expect(read['place'], 'belt', reason: b.id);
            expect(read['on'], 'belt', reason: b.id);
            final data = m.gameData['back'] as Map;
            expect(data['on'], 'belt', reason: b.id);
            expect((data['cut'] as Map)['max'], isNotNull);
            expect((data['doors'] as Map)['nodes'], [
              'box.door.right',
              'box.door.left',
            ]);
          }
          continue;
        }
        // (A cover hangs just outside the bed's sides and tailgate,
        // inside the body's width.)
        final cover = _covers.contains(f);
        final side = cover ? b.width / 2 : room!.half + 0.035;
        final rearOut = cover ? 0.08 : 0.03;
        final r = room!;
        // (Behind the seats' reach; in a bed, up to the guard over the
        // cab's back: lumber rests on its rail, short of the cab.)
        final seatFront = r.bed
            ? (r.guard == null ? r.front : r.guard!.$1 + 0.015)
            : r.front + 0.62 - 0.43;
        if (r.bed) {
          expect(seatFront, lessThan(m0.cabin.rearX), reason: b.id);
        }
        for (final p in ps) {
          for (final q in _points(p)) {
            final why = '${b.id} $f ${p.name} $q';
            expect(
              q.x,
              greaterThanOrEqualTo(r.rear - rearOut - eps),
              reason: why,
            );
            expect(q.x, lessThanOrEqualTo(seatFront + eps), reason: why);
            expect(q.z.abs(), lessThanOrEqualTo(side), reason: why);
            expect(
              q.y - lift,
              greaterThanOrEqualTo(r.floor - eps),
              reason: why,
            );
            if (!r.bed) {
              expect(
                q.y - lift,
                lessThanOrEqualTo(r.top(q.x) + 0.04 + eps),
                reason: why,
              );
            }
          }
        }
        // Every fill changes what is built.
        expect(tris, greaterThan(0));
      }
    });
  }

  test('the fit marker: what a body has no room for is in its file', () {
    for (final b in carBodies) {
      final m = buildCarModel(_car(b.id, 'none'));
      final json = glbJson(exportCarGlb(m))!;
      final back = ((json['extras'] as Map)['gameData'] as Map)['back'] as Map;
      final cannot = (back['cannotFit'] as Map).cast<String, Object?>();
      for (final o in slot.options) {
        if (o.id == 'none') continue;
        final why = CarKit.fitProblem(o, b);
        expect(cannot[o.id], why, reason: '${b.id} ${o.id}');
      }
    }
    // (The two-seaters have no room behind the seats for the fitted
    // interiors; the Retro Coupe none for the camper's bed.)
    final road = buildCarModel(_car('roadster', 'none'));
    expect(
      ((road.gameData['back'] as Map)['cannotFit'] as Map).keys,
      containsAll(['camper', 'showVan', 'campKit', 'soundWall']),
    );
    // (The Kei Truck has room in its bed: what it cannot take says the
    // true reason, its open bed, not a lack of room.)
    final truck = buildCarModel(_car('keiTruck', 'none'));
    final why =
        ((truck.gameData['back'] as Map)['cannotFit'] as Map)['showVan']
            as String;
    expect(why, contains('open bed'));
    expect(why, isNot(contains('No room')));
  });

  test('a box back and a wing on the tail say they do not go together', () {
    final box = slot.options.firstWhere((o) => o.id == 'shopBox');
    final wing = CarKit.slot(Wing.slot)!.option('ducktail')!;
    for (final body in ['hotHatch', 'roadster', 'keiVan']) {
      expect(
        CarKit.comboProblem(
          CarDesign(parts: {'body': body, 'wing': 'ducktail'}),
          box,
        ),
        isNotEmpty,
        reason: body,
      );
      expect(
        CarKit.comboProblem(
          CarDesign(parts: {'body': body, 'backFit': 'shopBox'}),
          wing,
        ),
        isNotEmpty,
        reason: body,
      );
    }
  });

  test('fills behind the seats want the rear row folded and no cage', () {
    final d = CarDesign(
      parts: {'body': 'keiVan', 'rearCabin': 'bench', 'backFit': 'camper'},
    );
    final camper = slot.options.firstWhere((o) => o.id == 'camper');
    expect(CarKit.comboProblem(d, camper), isNotNull);
    final caged = CarDesign(
      parts: {'body': 'microVan', 'rollCage': 'full', 'backFit': 'camper'},
    );
    expect(CarKit.comboProblem(caged, camper), isNotNull);
    // (The bed's loads go with any cabin.)
    final hay = slot.options.firstWhere((o) => o.id == 'hay');
    expect(
      CarKit.comboProblem(
        CarDesign(parts: {'body': 'keiTruck', 'rollCage': 'full'}),
        hay,
      ),
      isNull,
    );
  });

  test('the fairy lights light with the dials', () {
    expect(CarLamp.of('light.fairy')?.kind, LampKind.dash);
    final m = buildCarModel(_car('microVan', 'lounge'));
    expect(m.gameData['back'], containsPair('lights', true));
    expect(m.pieces.where((p) => p.name == 'light.fairy'), isNotEmpty);
  });

  for (final (body, fit) in [
    ('microVan', 'lounge'),
    ('keiVan', 'camper'),
    ('keiTruck', 'lumber'),
    ('keiTruck', 'atv'),
    ('microVan', 'skatePile'),
    ('keiTruck', 'bottleCrates'),
    ('keiTruck', 'tarp'),
    ('keiTruck', 'canopy'),
    ('keiVan', 'bar'),
    ('microVan', 'tinyRoom'),
    ('hotHatch', 'computers'),
    ('kei4x4', 'trash'),
  ]) {
    test('$body $fit: the fill and its colours are in the .glb', () {
      final d = _car(
        body,
        fit,
      ).copyWith(colors: {'back': 0xFF2E4A8C, 'back2': 0xFFE0408C});
      final m = buildCarModel(d);
      final json = glbJson(exportCarGlb(m))!;
      final extras = json['extras'] as Map;
      expect((extras['design'] as Map)['parts'], containsPair('backFit', fit));
      final g = (extras['gameData'] as Map)['back'] as Map;
      expect(g['fit'], fit);
      expect(g['place'], body == 'keiTruck' ? 'bed' : 'cabin');
      expect(g['colors'], {'lining': 0xFF2E4A8C, 'fitOut': 0xFFE0408C});
      expect(g['massKg'], BackFit.values.byName(fit).kg);
      expect(g['overEngineLid'], isA<bool>());
      final box = g['box'] as Map;
      final lo = (box['min'] as List).cast<num>();
      final hi = (box['max'] as List).cast<num>();
      for (var k = 0; k < 3; k++) {
        expect(lo[k], lessThan(hi[k]));
      }
      final names = {
        for (final n in (json['nodes'] as List).cast<Map>()) n['name'],
      };
      for (final p in _back(m)) {
        expect(names, contains(p.name), reason: '$body $fit');
      }
      expect(g['triangles'], greaterThan(0));
      expect(g['roomItems'], (m.gameData['back'] as Map)['roomItems']);
      expect(g['roomTriangles'], (m.gameData['back'] as Map)['roomTriangles']);
    });
  }

  // The Room Creator's things in a fill: each piece with its own
  // material, named for room_kit's, its picture in the file at room_kit's
  // size; read back by engine3d with them.
  for (final (body, fit) in [
    ('keiTruck', 'bottleCrates'),
    ('keiVan', 'bar'),
    ('microVan', 'tinyRoom'),
    ('hotHatch', 'computers'),
    ('kei4x4', 'trash'),
  ]) {
    test('$body $fit: the room things are in the .glb', () async {
      final m = buildCarModel(_car(body, fit));
      final room = [
        for (final p in _back(m))
          if (p.room != null) p,
      ];
      expect(room, isNotEmpty, reason: '$body $fit');
      final g = m.gameData['back'] as Map;
      final items = (g['roomItems'] as List).cast<String>();
      expect(items, isNotEmpty);
      for (final id in items) {
        expect(roomObjectType(id), isNotNull, reason: id);
      }
      expect(g['roomTriangles'], greaterThan(0));
      final glb = exportCarGlb(m);
      final json = glbJson(glb)!;
      final materials = (json['materials'] as List).cast<Map>();
      final images = (json['images'] as List).cast<Map>();
      final nodes = (json['nodes'] as List).cast<Map>();
      final meshes = (json['meshes'] as List).cast<Map>();
      final sizes =
          ((json['extras'] as Map)['textureSizes'] as Map?) ?? const {};
      for (final p in room) {
        final n = nodes.firstWhere((n) => n['name'] == p.name);
        final prim = (meshes[n['mesh'] as int]['primitives'] as List).first;
        final mat = materials[(prim as Map)['material'] as int];
        expect(mat['name'], 'room ${p.room}', reason: p.name);
        expect((mat['extras'] as Map)['room'], p.room);
        if (p.room!.startsWith('tex:')) {
          final id = p.room!.substring(4);
          final t = roomTextures[id]!;
          final tex =
              ((mat['pbrMetallicRoughness'] as Map)['baseColorTexture']
                      as Map)['index']
                  as int;
          final img =
              images[((json['textures'] as List)[tex] as Map)['source'] as int];
          expect(img['name'], 'room:$id');
          if (sizes.isNotEmpty) expect(sizes['room:$id'], [t.w, t.h]);
        }
      }
      // engine3d reads them back, each with its picture.
      final loaded = (await loadGltfModel(glb, name: '$body $fit')).node;
      final byName = <String, Node>{};
      void walk(Node n) {
        byName[n.name] = n;
        n.children.forEach(walk);
      }

      walk(loaded);
      for (final p in room) {
        final n = byName[p.name];
        expect(n, isNotNull, reason: p.name);
        expect(n!.mesh!.triangleCount, p.mesh.triangleCount, reason: p.name);
        if (p.room!.startsWith('tex:')) {
          final t = roomTextures[p.room!.substring(4)]!;
          final img = n.material!.texture;
          expect(img, isNotNull, reason: p.name);
          expect([img!.width, img.height], [t.w, t.h], reason: p.name);
        }
      }
    });
  }

  test('empty: the game data says so', () {
    final m = buildCarModel(_car('roadster', 'none'));
    final g = m.gameData['back'] as Map;
    expect(g['fit'], 'none');
    expect(g['place'], isNull);
  });

  // The fitted interiors: a show van, a camp kitchen, a sound wall.
  for (final b in carBodies) {
    test('${b.id}: the fitted interiors are built whole, painted only on '
        'a car that has one, and in the .glb', () {
      Uint32List tile(CarModel m, int x0, int y0) => Uint32List.fromList([
        for (var y = y0; y < y0 + 16; y++)
          for (var x = x0; x < x0 + 16; x++) m.cabinPage![y * 256 + x],
      ]);
      // (Their tiles: the tufting, the checker, the speaker, the door.)
      const tiles = [(168, 176), (184, 176), (216, 176), (232, 176)];
      final plain = buildCarModel(_car(b.id, 'none'));
      final lined = buildCarModel(
        _car(b.id, _takes[b.id]!.contains('lined') ? 'lined' : 'none'),
      );
      for (final (x, y) in tiles) {
        expect(tile(plain, x, y).toSet(), hasLength(1), reason: b.id);
        expect(tile(lined, x, y), tile(plain, x, y), reason: b.id);
      }
      const parts = {
        'showVan': [
          'back.floor',
          'back.sides',
          'back.ceiling',
          'back.bed',
          'back.mattress',
          'back.pillows',
          'back.cabinets',
        ],
        'campKit': ['back.bench', 'back.cushions', 'back.kitchen', 'back.tap'],
        'soundWall': ['back.speakers'],
      };
      for (final f in _fitted) {
        final why = '${b.id} $f';
        if (!_takes[b.id]!.contains(f)) {
          // (No room: a reason, and nothing built.)
          final o = slot.options.firstWhere((o) => o.id == f);
          expect(CarKit.fitProblem(o, b), isNotEmpty, reason: why);
          continue;
        }
        final m = buildCarModel(
          _car(
            b.id,
            f,
          ).copyWith(colors: const {'back': 0xFF7A2848, 'back2': 0xFF2A9A8A}),
        );
        final names = {for (final p in _back(m)) p.name};
        final bed = bedBack(CarKit.mountsOf(b)) != null;
        for (final n in parts[f]!) {
          // (In a bed there is no lining: the bench and the unit stand
          // on the bed's floor.)
          if (bed && (n == 'back.floor' || n == 'back.sides')) continue;
          expect(names, contains(n), reason: why);
        }
        // Painted: the tiles are no longer bare, and carry its colours.
        final painted = [for (final (x, y) in tiles) tile(m, x, y)];
        for (final t in painted) {
          expect(t.toSet().length, greaterThan(3), reason: why);
        }
        int near(Uint32List t, int c) => t.where((q) {
          int d(int s) => ((q >> s & 255) - (c >> s & 255)).abs();
          return d(16) + d(8) + d(0) < 70;
        }).length;
        expect(near(painted[0], 0xFF7A2848), greaterThan(60), reason: why);
        expect(near(painted[1], 0xFF2A9A8A), greaterThan(60), reason: why);
        expect(near(painted[2], 0xFF2A9A8A), greaterThan(6), reason: why);
        // In the file: every piece, and the game data says what it is.
        final glb = exportCarGlb(m);
        final nodes = {
          for (final n in glbJson(glb)!['nodes'] as List) (n as Map)['name'],
        };
        expect(nodes, containsAll(names), reason: why);
        final g = m.gameData['back'] as Map;
        expect(g['fit'], f, reason: why);
        expect(g['place'], bed ? 'bed' : 'cabin', reason: why);
      }
    });
  }

  test(
    'computer junk: two monitors and the tapes in every car, in the .glb',
    () {
      for (final b in _takes.keys.where(
        (b) => _takes[b]!.contains('computers'),
      )) {
        final m = buildCarModel(_car(b, 'computers'));
        final items = ((m.gameData['back'] as Map)['roomItems'] as List)
            .toSet();
        expect(
          items,
          containsAll(['skCrt', 'sgMonitor', 'sgTapeBox', 'sgFloppyBox']),
          reason: b,
        );
        expect(items, containsAll(['skBox', 'sgComputer']), reason: b);
        final json = glbJson(exportCarGlb(m))!;
        final screen = _back(m)
            .firstWhere((p) => p.room == 'tex:sg_screenA')
            .name;
        final node = (json['nodes'] as List).cast<Map>().firstWhere(
          (n) => n['name'] == screen,
        );
        final prim =
            (((json['meshes'] as List)[node['mesh'] as int]
                            as Map)['primitives']
                        as List)
                    .first
                as Map;
        final count =
            ((json['accessors'] as List)[prim['indices'] as int]
                    as Map)['count']
                as int;
        // (A monitor's screen: 3 x 3 cells of two triangles.)
        expect(count, 2 * 3 * 3 * 2 * 3, reason: b);
      }
    },
  );

  test('a sound wall faces the back; a show van has a bed and a ceiling', () {
    final van = buildCarModel(_car('keiVan', 'showVan'));
    final room = cabinBack(CarKit.mountsOf(carBody('keiVan')!).cabin)!;
    double top(String name) =>
        _back(van)
            .where((p) => p.name == name)
            .expand(_points)
            .map((q) => q.y - van.lift)
            .reduce(math.max);
    // The ceiling is over everything; the mattress is at sitting height.
    expect(top('back.ceiling'), greaterThan(top('back.cabinets') + 0.3));
    expect(top('back.mattress') - room.floor, inInclusiveRange(0.25, 0.5));
    final wall = buildCarModel(_car('keiTruck', 'soundWall'));
    final sp = _back(wall).firstWhere((p) => p.name == 'back.speakers');
    final xs = _points(sp).map((q) => q.x).toList();
    final bed = bedBack(CarKit.mountsOf(carBody('keiTruck')!))!;
    // Against the cab, no deeper than a speaker box.
    expect(xs.reduce(math.max), closeTo(bed.front, 0.03));
    expect(xs.reduce(math.max) - xs.reduce(math.min), lessThan(0.3));
  });
}
