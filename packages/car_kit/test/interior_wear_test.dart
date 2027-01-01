// The interior's condition (EXPORTS.md, Cars: Interior condition): every
// stage, like new to wrecked, on every body as it starts and kitted, with
// every seat cover, is built from the cabin as it is; the car's one .glb
// carries every stage and switches it as one (CarGlbSwitches), the file
// then drawing exactly what the creator draws for that design; the door
// cards go with their door's damage; the backrest that breaks has room to.
import 'package:car_kit/car_kit.dart';
import 'package:car_kit/src/geometry.dart' show Tex;
import 'package:car_kit/src/paint/cabin_page.dart';
import 'package:character_kit/facet.dart' show glbJson;
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'export_designs.dart';

/// Each mesh drawn under [n] (every node above it shown): its name, its
/// triangles and the sum of its corners.
Map<String, (int, double)> _shown(Node n) {
  final out = <String, (int, double)>{};
  void walk(Node n) {
    if (!n.visible) return;
    if (n.mesh case final m?) {
      var sum = 0.0;
      for (var i = 0; i < m.positions.length; i++) {
        sum += m.positions[i] * (1 + (i % 3));
      }
      final (t, s) = out[n.name] ?? (0, 0.0);
      out[n.name] = (t + m.triangleCount, s + sum);
    }
    n.children.forEach(walk);
  }

  walk(n);
  return out;
}

void _same(
  Map<String, (int, double)> a,
  Map<String, (int, double)> b,
  String why,
) {
  expect(a.keys.toSet(), b.keys.toSet(), reason: '$why: the meshes shown');
  for (final k in a.keys) {
    expect(a[k]!.$1, b[k]!.$1, reason: '$why: $k triangles');
    expect(a[k]!.$2, closeTo(b[k]!.$2, 1e-2), reason: '$why: $k corners');
  }
}

/// The file's names as the creator has them (a stage's copy is its
/// piece's name in the creator; a door card on a damaged door its door's
/// card).
String _creatorName(String n) {
  final at = n.indexOf('.wear.');
  if (at >= 0) return n.substring(0, at);
  final card = RegExp(r'^(door\..*)\.card\..*$').firstMatch(n);
  if (card != null) return '${card.group(1)}.card';
  return n;
}

Map<String, int> _tris(Map<String, (int, double)> shown) {
  final out = <String, int>{};
  for (final e in shown.entries) {
    final n = _creatorName(e.key);
    out[n] = (out[n] ?? 0) + e.value.$1;
  }
  return out;
}

Map<String, int> _pieces(CarModel m) {
  final out = <String, int>{};
  for (final p in m.pieces) {
    if (!carExports(p)) continue;
    out[p.name] = (out[p.name] ?? 0) + p.mesh.triangleCount;
  }
  return out;
}

/// The tiles (on the cabin page) [p]'s faces show, by their middles.
Set<Tex> _tiles(CarPiece p) {
  final m = p.mesh, out = <Tex>{};
  const all = [
    WearAtlas.insertWorn,
    WearAtlas.insertStain,
    WearAtlas.insertTorn,
    WearAtlas.insertChar,
    WearAtlas.seatWorn,
    WearAtlas.seatTorn,
    WearAtlas.seatChar,
    WearAtlas.carpet,
    WearAtlas.carpetStain,
    WearAtlas.doorCard,
    WearAtlas.liner,
    WearAtlas.linerStain,
    WearAtlas.matWorn,
    WearAtlas.dark,
    WearAtlas.plastic,
    WearAtlas.jamb,
    WearAtlas.trim,
    WearAtlas.dash,
    WearAtlas.dashTop,
  ];
  for (var t = 0; t + 2 < m.indices.length; t += 3) {
    var u = 0.0, v = 0.0;
    for (var k = 0; k < 3; k++) {
      final i = m.indices[t + k];
      u += m.uvs[i * 2] * cabinTexels / 3;
      v += m.uvs[i * 2 + 1] * cabinTexels / 3;
    }
    for (final r in all) {
      if (u >= r.x && u < r.x + r.w && v >= r.y && v < r.y + r.h) out.add(r);
    }
  }
  return out;
}

final sizes2 = <String>[];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDownAll(() {
    // ignore: avoid_print
    if (const bool.fromEnvironment('SIZES')) sizes2.forEach(print);
  });

  test('the slot: four stages, like new to start, kept by repair', () {
    final slot = CarKit.slot(InteriorWear.slot)!;
    expect(
      [for (final o in slot.options) o.id],
      [for (final w in InteriorWear.values) w.name],
    );
    expect(slot.start, InteriorWear.likeNew.name);
    final d = plainCar('hotHatch').withPart(slot.id, 'worn');
    expect(CarKit.validate(d), isEmpty);
    expect(CarKit.repair(d).parts[slot.id], 'worn');
    expect(InteriorWear.of(d), InteriorWear.worn);
    // Following the outside: the worst part's stage.
    expect(InteriorWear.followingDamage(const {}), InteriorWear.likeNew);
    expect(
      InteriorWear.followingDamage(const {
        'door.right': 'beatUp',
        'bonnet': 'damaged',
      }),
      InteriorWear.worn,
    );
    expect(
      InteriorWear.followingDamage(const {'bumper.front': 'wrecked'}),
      InteriorWear.wrecked,
    );
  });

  for (final b in carBodies) {
    for (final (kind, d) in [
      ('plain', plainCar(b.id)),
      ('kitted', kittedCar(b.id)),
    ]) {
      final why = '${b.id} $kind';
      test(why, () async {
        final m = buildCarModel(d);
        final src = m.wearSource!;
        expect(m.wearStage, 0, reason: why);
        expect(m.wearPage, isNull, reason: why);
        expect(m.pieces.where((p) => p.wear > 0), isEmpty, reason: why);
        // What wears: the seats, the wheel, the mats, the body's cabin.
        final wearing = {for (final p in src.wearing) p.name};
        for (final n in [
          'cabin',
          'headliner',
          'dash',
          'steering',
          'mats',
          'seat.front.right',
        ]) {
          if (n == 'seat.front.right' && !wearing.contains(n)) {
            expect(wearing, contains('seat.front'), reason: '$why: seats');
            continue;
          }
          expect(wearing, contains(n), reason: '$why: $n wears');
        }

        // The file: every stage, every node it names in it.
        final glb = exportCarGlb(m);
        final json = glbJson(glb)!;
        final wj = (json['extras'] as Map)['interiorWear'] as Map;
        expect(wj['stages'], [for (final w in InteriorWear.values) w.name]);
        expect(wj['stage'], 'likeNew');
        final names = {
          for (final n in json['nodes'] as List) (n as Map)['name'] as String,
        };
        for (final w in InteriorWear.values) {
          final list = ((wj['nodes'] as Map)[w.name] as List).cast<String>();
          expect(list.length, src.wearing.length, reason: '$why ${w.name}');
          for (final n in list) {
            expect(names, contains(n), reason: '$why ${w.name} $n');
          }
        }
        final cards = wj['doorCards'] as Map;
        final doors = {
          for (final p in m.undamaged)
            if (p.mover case final d? when d.startsWith('door.')) d,
        };
        expect(cards.keys.toSet(), doors, reason: '$why: door cards');
        for (final e in cards.entries) {
          for (final w in InteriorWear.values.skip(1)) {
            final byDamage = (e.value as Map)[w.name] as Map;
            expect(byDamage.keys.toSet(), {
              for (final s in DamageStage.values) s.name,
            }, reason: '$why ${e.key} ${w.name}');
            for (final n in byDamage.values) {
              expect(names, contains(n), reason: '$why $n');
            }
          }
        }
        // Each stage's page is in it.
        final sizes = (json['extras'] as Map)['textureSizes'] as Map;
        for (final w in InteriorWear.values.skip(1)) {
          expect(sizes.keys, contains('cabin ${w.name}'), reason: why);
        }
        // The seats' nodes name every version of their cushion and back.
        for (final n in json['nodes'] as List) {
          final e = (n as Map)['extras'];
          if (e is! Map || e['attach'] != 'seat' || e['back'] == null) {
            continue;
          }
          final versions = (e['wearNodes'] as Map)['back'] as List;
          expect(versions.length, 4, reason: '$why ${e['seat']} back');
        }

        final loaded = await loadGltfModel(glb, name: why);
        final sw = CarGlbSwitches(loaded.node, glb);
        expect(sw.hasInteriorWear, isTrue);
        final fresh = _shown(loaded.node);
        expect(_tris(fresh), _pieces(m), reason: '$why: like new');

        final page = m.cabinPage!;
        for (final w in InteriorWear.values.skip(1)) {
          final dw = d.withPart(InteriorWear.slot, w.name);
          final mw = buildCarModel(dw);
          final at = '$why ${w.name}';
          expect(mw.wearStage, w.index, reason: at);
          // Each piece that wears swapped for its copy (the same name),
          // the door cards laid over; the rest as it was.
          final byName = {for (final p in m.pieces) p.name: p};
          final copies = mw.pieces.where((p) => p.wear == w.index).toList();
          expect(
            copies.where((p) => !p.name.endsWith('.card')).length,
            src.wearing.length,
            reason: at,
          );
          expect(
            copies.where((p) => p.name.endsWith('.card')).length,
            doors.length,
            reason: '$at: a card a door',
          );
          for (final p in copies) {
            expect(p.cabin, isTrue, reason: '$at ${p.name}');
            final o = byName[p.name];
            if (o == null) continue;
            expect(p.mesh.triangleCount, o.mesh.triangleCount, reason: at);
            expect(p.mover, o.mover, reason: at);
            // (Where it was, but the broken backrest.)
            if (w == InteriorWear.wrecked && src.broken?.$1.back == p.name) {
              continue;
            }
            for (var i = 0; i < p.mesh.positions.length; i++) {
              expect(
                p.mesh.positions[i],
                o.mesh.positions[i],
                reason: '$at ${p.name} moved',
              );
            }
          }
          // The stage's page: aged and with its tiles painted.
          final wp = mw.wearPage!;
          var changed = 0;
          for (var i = 0; i < page.length; i++) {
            if (wp[i] != page[i]) changed++;
          }
          expect(changed, greaterThan(page.length ~/ 3), reason: at);
          // The tiles faces take: the driver's panel worn in (used), split
          // (worn on); the dash top cracked (worn on); the driver's mat.
          final shown = <Tex>{for (final p in copies) ..._tiles(p)};
          expect(shown, contains(WearAtlas.carpet), reason: at);
          expect(shown, contains(WearAtlas.doorCard), reason: at);
          expect(shown, contains(WearAtlas.matWorn), reason: at);
          expect(shown, contains(WearAtlas.carpetStain), reason: at);
          if (w == InteriorWear.used) {
            expect(shown, contains(WearAtlas.insertWorn), reason: at);
          } else {
            expect(shown, contains(WearAtlas.insertTorn), reason: at);
            expect(shown, contains(WearAtlas.dashTop), reason: at);
            expect(shown, contains(WearAtlas.linerStain), reason: at);
          }
          if (w == InteriorWear.wrecked) {
            expect(shown, contains(WearAtlas.insertChar), reason: at);
          }
          // The door cards: a finger inside the card, on the door.
          for (final p in copies.where((p) => p.name.endsWith('.card'))) {
            expect(p.mover, p.name.replaceAll('.card', ''), reason: at);
          }

          // The file switched to the stage: as that design's own file, as
          // the creator draws it.
          sw.interiorWear = w;
          final s = _shown(loaded.node);
          final glbW = exportCarGlb(mw);
          final lw = await loadGltfModel(glbW, name: at);
          _same(s, _shown(lw.node), at);
          expect(_tris(s), _pieces(mw), reason: at);
          final wjw = (glbJson(glbW)!['extras'] as Map)['interiorWear'] as Map;
          expect(wjw['stage'], w.name, reason: at);
          // The game data says it.
          final up =
              ((glbJson(glbW)!['extras'] as Map)['gameData']
                      as Map)['upholstery']
                  as Map;
          expect(up['condition'], w.name, reason: at);
          // Without the stages: only the design's, drawn as the creator
          // draws it, nothing to switch.
          final glbOne = exportCarGlb(mw, damage: false);
          final one = glbJson(glbOne)!;
          expect((one['extras'] as Map)['interiorWear'], isNull, reason: at);
          final lo = await loadGltfModel(glbOne, name: '$at one');
          expect(_tris(_shown(lo.node)), _pieces(mw), reason: '$at one');
          if (w == InteriorWear.wrecked) {
            sizes2.add('$at: ${glbW.length} bytes, one stage ${glbOne.length}');
          }
        }

        // The door cards go with their door's damage.
        final door = doors.first;
        final dd = damagePart(
          d.withPart(InteriorWear.slot, 'worn'),
          door,
          DamageStage.wrecked,
        );
        final md = buildCarModel(dd);
        sw
          ..interiorWear = InteriorWear.worn
          ..setDamage(door, DamageStage.wrecked);
        expect(_tris(_shown(loaded.node)), _pieces(md), reason: '$why $door');
        // Following the outside.
        sw.followDamage();
        expect(sw.interiorWear, InteriorWear.wrecked, reason: why);
        sw
          ..damage = {}
          ..interiorWear = InteriorWear.likeNew;
        _same(_shown(loaded.node), fresh, '$why back to like new');
      }, timeout: const Timeout(Duration(minutes: 5)));
    }
  }

  test('the backrest that breaks has room behind it', () {
    for (final b in carBodies) {
      final m = buildCarModel(
        plainCar(b.id).withPart(InteriorWear.slot, 'wrecked'),
      );
      final src = m.wearSource!;
      final broken = src.broken;
      final data = src.brokenJson();
      if (broken == null) {
        expect(data, isEmpty, reason: b.id);
        continue;
      }
      final (seat, a) = broken;
      expect(seat.driver, isFalse, reason: b.id);
      expect(a, inInclusiveRange(0.12, 0.42), reason: b.id);
      expect((data['wrecked'] as Map)['seat'], seat.id, reason: b.id);
      final back = m.pieces.firstWhere((p) => p.name == seat.back);
      final was = src.wearing.firstWhere((p) => p.name == seat.back);
      // Flopped back: its top further back than it was.
      expect(
        back.mesh.bounds[0] + back.position.x,
        lessThan(was.mesh.bounds[0] + was.position.x - 0.02),
        reason: b.id,
      );
    }
  });

  test('every seat cover at every stage', () {
    for (final body in ['hotHatch', 'keiVan']) {
      for (final c in SeatCover.values) {
        final d = plainCar(body).withPart(SeatCover.slot, c.name);
        final m = buildCarModel(d);
        final src = m.wearSource!;
        for (var s = 1; s <= 3; s++) {
          final p = src.page(s);
          // Its tiles painted: each differs from the panel it is made
          // from (and the worn panel from the stained one).
          int at(Tex t, int x, int y) =>
              p[(t.y.toInt() + y) * cabinTexels + t.x.toInt() + x];
          for (final t in [
            WearAtlas.insertWorn,
            WearAtlas.insertStain,
            WearAtlas.insertTorn,
            WearAtlas.insertChar,
            WearAtlas.seatWorn,
            WearAtlas.seatTorn,
          ]) {
            var diff = 0;
            final from = t.w == 32 && t.y < 32
                ? CabinAtlas.insert
                : CabinAtlas.seat;
            for (var y = 0; y < 32; y++) {
              for (var x = 0; x < 32; x++) {
                if (at(t, x, y) != at(from, x, y)) diff++;
              }
            }
            expect(
              diff,
              greaterThan(t == WearAtlas.insertStain && s == 1 ? 12 : 30),
              reason: '$body ${c.name} $s ${t.x},${t.y}',
            );
          }
        }
      }
    }
  });

  test('the body tiles a cabin shows are all copied', () {
    // (Every face of the body's cabin pieces finds its tile on a stage's
    // page: none is left on the body's page.)
    for (final b in carBodies) {
      for (final d in [plainCar(b.id), kittedCar(b.id)]) {
        final m = buildCarModel(d.withPart(InteriorWear.slot, 'used'));
        for (final p in m.pieces.where((p) => p.wear > 0)) {
          for (var i = 0; i < p.mesh.uvs.length; i += 2) {
            final u = p.mesh.uvs[i] * cabinTexels;
            final v = p.mesh.uvs[i + 1] * cabinTexels;
            expect(u, inInclusiveRange(0, cabinTexels), reason: p.name);
            expect(v, inInclusiveRange(0, cabinTexels), reason: p.name);
          }
        }
        expect(pageTexels, cabinTexels);
      }
    }
  });
}
