// Plain items (healing and cures, repairs and supplies, key items, scrap):
// every kind builds in every colourway, resting on the ground at its real
// size; colourways and wear change the picture; a clear colourway shows
// what is inside; and every one exports like every other item (.glb with
// its game data and grip, and the sidecar), read back here.
import 'dart:convert';
import 'dart:math' as math;

import 'package:character_kit/facet.dart' show glbJson, glbMeshBox;
import 'package:engine3d/engine3d.dart' show Vector3;
import 'package:flutter_test/flutter_test.dart';
import 'package:item_kit/item_kit.dart';
import 'package:item_kit/src/plain_ammo.dart';
import 'package:item_kit/src/plain_icons.dart';

GameItemDesign _of(PlainKind k, PlainWay w, [double? wear]) => ItemKit.repair(
  GameItemDesign(
    name: k.label,
    family: k.family,
    parts: {'${k.family}Kind': k.id, '${k.family}Way': '${k.id}.${w.id}'},
    sliders: {if (wear != null) '${k.family}Wear': wear},
  ),
);

/// The names monsters export with (monster_kit's types), and the kinds
/// still to come.
const _monsterTypes = [
  'bat', 'rat', 'slime', 'spider', 'scorpionCrab', 'mushroom', //
  'dog', 'cat', 'bird', 'reptile', 'machine',
];

void main() {
  test('every plain family is ready, with a ready-made item per kind', () {
    for (final (fam, label, _) in plainFamilies) {
      expect(familyOf(fam).ready, isTrue, reason: fam);
      expect(familyOf(fam).label, label);
      expect(familyOf(fam).main, '${fam}Kind');
      final presets = ItemKit.presetsOf(fam);
      expect(
        {for (final d in presets) d.part('${fam}Kind')},
        {for (final k in plainKindsOf(fam)) k.id},
      );
      for (final d in presets) {
        expect(ItemKit.validate(d), isEmpty, reason: d.name);
        expect(ItemKit.repair(d).toJson(), d.toJson(), reason: d.name);
      }
    }
    expect({for (final k in plainKinds) k.id}, hasLength(plainKinds.length));
    expect({
      for (final d in plainPresets) d.name,
    }, hasLength(plainPresets.length));
    for (final k in plainKinds) {
      expect(isPlainFamily(k.family), isTrue, reason: k.id);
      expect(k.ways.length, inInclusiveRange(2, 5), reason: k.id);
    }
  });

  test('every kind builds in every colourway: on the ground, its real '
      'size, few triangles', () {
    for (final k in plainKinds) {
      final pages = <String>{};
      for (final w in k.ways) {
        final d = _of(k, w);
        final why = '${k.id} ${w.id}';
        expect(ItemKit.validate(d), isEmpty, reason: why);
        final m = buildItemModel(d);
        final (lo, hi) = m.info.bounds;
        expect(lo.y, closeTo(0, 2e-4), reason: '$why rests on the ground');
        final size = hi - lo;
        final big = [size.x, size.y, size.z].reduce((a, b) => a > b ? a : b);
        expect(big, inInclusiveRange(0.015, 0.75), reason: '$why size');
        // (Over its own middle, so it turns in place in a menu.)
        expect((lo.x + hi.x).abs() / 2, lessThan(big * 0.2), reason: why);
        expect((lo.z + hi.z).abs() / 2, lessThan(big * 0.2), reason: why);
        expect(m.triangleCount, inInclusiveRange(12, 1400), reason: why);
        // (The hand's hold is on the item.)
        final h = m.info.hold;
        expect(h.x, inInclusiveRange(lo.x - 1e-6, hi.x + 1e-6), reason: why);
        expect(h.y, inInclusiveRange(lo.y - 1e-6, hi.y + 1e-6), reason: why);
        expect(h.z, inInclusiveRange(lo.z - 1e-6, hi.z + 1e-6), reason: why);
        expect(m.info.holdRadius, greaterThan(0), reason: why);
        if (w.clear) {
          expect(m.clearBody, isNotNull, reason: '$why clear');
          final names = {for (final p in m.pieces) p.name};
          expect(names, contains('shell'), reason: why);
          expect(
            names.intersection({'inside', 'liquid'}),
            isNotEmpty,
            reason: '$why: a clear shell shows what is inside',
          );
        }
        pages.add(base64Encode(m.page.buffer.asUint8List()));
      }
      expect(pages, hasLength(k.ways.length), reason: '${k.id} colourways');
    }
  });

  test('every kind has its own icon view, told to games; every other item '
      'has one too', () {
    expect(plainIcons.keys.toSet(), {for (final k in plainKinds) k.id});
    void told(ItemModel m, String why) {
      final v = m.iconView, j = itemGameJson(m)['iconView'] as Map;
      for (final (key, x) in [
        ('yaw', v.yaw),
        ('pitch', v.pitch),
        ('roll', v.roll),
      ]) {
        expect(j[key], closeTo(x, 1e-4), reason: '$why $key');
        expect(x.abs(), lessThan(3.2), reason: '$why $key');
      }
      final extras = glbJson(exportItemGlb(m))!['extras'] as Map;
      expect(extras['iconView'], j, reason: '$why: in the .glb');
    }

    for (final k in plainKinds) {
      final m = buildItemModel(_of(k, k.ways.first));
      expect(m.iconView, same(plainIcons[k.id]), reason: k.id);
      told(m, k.id);
      // (A flat thing is seen on its face, never by its edge.)
      final (lo, hi) = m.info.bounds;
      final size = hi - lo;
      if (size.y < 0.2 * size.x && size.y < 0.2 * size.z) {
        expect(m.iconView.pitch, lessThan(-0.75), reason: '${k.id} face on');
      }
    }
    for (final f in itemFamilies.where((f) => f.ready)) {
      told(buildItemModel(ItemKit.presetsOf(f.id).first), f.id);
    }
  });

  test('wear changes the picture, never the shape', () {
    for (final k in plainKinds) {
      final a = buildItemModel(_of(k, k.ways.first, 0));
      final b = buildItemModel(_of(k, k.ways.first, 1));
      expect(a.triangleCount, b.triangleCount, reason: k.id);
      final same =
          base64Encode(a.page.buffer.asUint8List()) ==
          base64Encode(b.page.buffer.asUint8List());
      expect(same, isFalse, reason: '${k.id}: wear shows');
      expect(itemGameJson(a)['wear'], 0);
      expect(itemGameJson(b)['wear'], 1);
    }
  });

  test('a kind keeps to its own colourways; shuffles build', () {
    for (final (fam, _, _) in plainFamilies) {
      final kinds = plainKindsOf(fam).toList();
      final a = kinds.first, b = kinds.last;
      // (Another kind's colourway is dropped for the kind's own first.)
      final wrong = ItemKit.repair(
        GameItemDesign(
          family: fam,
          parts: {
            '${fam}Kind': b.id,
            '${fam}Way': '${a.id}.${a.ways.first.id}',
          },
        ),
      );
      expect(wrong.part('${fam}Way'), '${b.id}.${b.ways.first.id}');
      for (var seed = 0; seed < 12; seed++) {
        final d = ItemKit.shuffle(ItemKit.startOf(fam), null, seed);
        expect(ItemKit.validate(d), isEmpty, reason: '$fam $seed');
        expect(buildItemModel(d).triangleCount, greaterThan(0));
      }
    }
  });

  test('every plain item exports: the .glb read back, and the sidecar', () {
    for (final k in plainKinds) {
      for (final w in [k.ways.first, k.ways.last]) {
        final d = _of(k, w, 0.6);
        final why = '${k.id} ${w.id}';
        final m = buildItemModel(d);
        final glb = exportItemGlb(m);
        final json = glbJson(glb)!;
        final extras = json['extras'] as Map;
        for (final j in [extras, itemGameJson(m)]) {
          expect(j['family'], k.family, reason: why);
          expect(j['thing'], k.id, reason: why);
          expect(j['use'], k.use, reason: why);
          expect(j['colourway'], w.id, reason: why);
          expect(j['clear'], w.clear, reason: why);
          expect(j['wear'], 0.6, reason: why);
          expect(j['restsOn'], k.rests, reason: why);
          expect(j['quality'], plainQuality[k.id]?[w.id], reason: why);
          expect(j['material'], k.material, reason: why);
          expect((j['hold'] as Map)['point'], hasLength(3), reason: why);
          expect(j['size'], hasLength(3), reason: why);
          // (Suggestions a game may ignore.)
          final sug = j['suggest'] as Map;
          expect(
            ['use', 'material', 'valuable', 'equip', 'key'],
            contains(sug['role']),
            reason: why,
          );
          expect(sug['rarity'], inInclusiveRange(1, 5), reason: why);
          expect(plainRarityNames, contains(sug['rarityName']), reason: why);
          expect(sug['droppedBy'], k.from, reason: why);
          for (final t in k.from) {
            expect(_monsterTypes, contains(t), reason: '$why from $t');
          }
        }
        // (Its texture, its pieces and the hand's grip are in the file.)
        expect(json['images'], hasLength(1), reason: why);
        final nodes = [
          for (final n in json['nodes'] as List) (n as Map)['name'],
        ];
        expect(nodes, contains('grip'), reason: why);
        final meshes = {
          for (final n in json['meshes'] as List) (n as Map)['name'],
        };
        expect(meshes, {for (final p in m.pieces) p.name}, reason: why);
        final box = glbMeshBox(glb);
        final (lo, hi) = m.info.bounds;
        expect(box.min[1], closeTo(0, 1e-3), reason: why);
        expect(box.max[1], closeTo(hi.y, 1e-3), reason: why);
        expect(box.min[0], closeTo(lo.x, 1e-3), reason: why);
        final side = jsonDecode(itemSidecar(m)) as Map;
        expect(side['kind'], 'item.game', reason: why);
        expect(side['thing'], k.id, reason: why);
        final back = GameItemDesign.fromJson(side['design']);
        expect(back.toJson(), d.toJson(), reason: why);
        expect(
          buildItemModel(back).triangleCount,
          m.triangleCount,
          reason: '$why builds again from its sidecar',
        );
      }
    }
  });

  test('the flashlight, phones and spray can export their grip, points and '
      'own pieces', () {
    const want = {
      'flashlight': ({'lens', 'switch'}, {'lens'}),
      'sprayCan': ({'nozzle'}, {'label'}),
      'barPhone': ({'ear', 'mouth', 'screen'}, <String>{}),
      'flipPhone': ({'ear', 'mouth', 'screen', 'hinge'}, <String>{}),
    };
    for (final MapEntry(key: id, value: (points, meshes)) in want.entries) {
      final k = plainKind(id)!;
      for (final w in k.ways) {
        final why = '$id ${w.id}';
        final m = buildItemModel(_of(k, w));
        final json = glbJson(exportItemGlb(m))!;
        final nodes = {
          for (final n in json['nodes'] as List) (n as Map)['name']: n,
        };
        expect(nodes.keys, containsAll({'grip', ...points}), reason: why);
        final grip = nodes['grip']!['translation'] as List;
        for (var a = 0; a < 3; a++) {
          expect(grip[a], closeTo(m.info.hold[a], 1e-4), reason: why);
        }
        // (What a fist closes round: no thicker than a drinks can.)
        final radius = (nodes['grip']!['extras'] as Map)['radius'] as num;
        expect(radius, inInclusiveRange(0.015, 0.035), reason: why);
        expect(
          {for (final n in json['meshes'] as List) (n as Map)['name']},
          containsAll(meshes),
          reason: why,
        );
        // (Clear plastic shows what is modelled inside it.)
        expect(m.pieces.any((p) => p.name == 'inside'), w.clear, reason: why);
        final extras = json['extras'] as Map;
        if (id == 'flashlight') {
          expect((extras['beam'] as Map)['from'], 'lens', reason: why);
        }
        if (id == 'sprayCan') {
          expect(extras['label'], 'blank', reason: why);
          expect(extras['paint'], matches(RegExp(r'^#[0-9A-F]{6}$')));
          final r = [for (final v in extras['labelRect'] as List) v as num];
          expect(r, hasLength(4));
          expect(r.every((v) => v >= 0 && v <= 1), isTrue, reason: why);
          expect(r[2], greaterThan(r[0]));
          expect(r[3], greaterThan(r[1]));
          expect(extras['labelSize'], hasLength(2));
        }
      }
    }
  });

  test('ammunition tells a game what it is, what it fits and what it '
      'swaps with, in the exported file', () {
    Map<String, Object?> extras(String id) {
      final k = plainKind(id)!;
      return glbJson(
            exportItemGlb(buildItemModel(_of(k, k.ways.first))),
          )!['extras']
          as Map<String, Object?>;
    }

    const guns = {
      'pistol', 'revolver', 'smallMachineGun', 'pumpShotgun', //
      'sciFiRifle',
    };
    final fitted = <Object?>{};
    for (final k in [...plainKindsOf('ammo'), plainKind('shell')!]) {
      final e = extras(k.id), f = ammoFacts[k.id]!;
      expect(e['ammo'], f.ammo, reason: k.id);
      expect(e['fits'], f.fits, reason: k.id);
      expect(guns, containsAll(f.fits), reason: k.id);
      if (f.state == 'live' || f.state == 'full') {
        fitted.addAll(f.fits);
        expect(e['rounds'], greaterThan(0), reason: k.id);
      }
      expect(e['state'], f.state, reason: k.id);
      // (What it names is there; full and empty, shut and open are the
      // same thing of the same size, and point back at each other.)
      for (final other in [f.swap, f.leaves, f.bullet].nonNulls) {
        expect(plainKind(other), isNotNull, reason: '${k.id}: $other');
      }
      if (f.swap case final swap?) {
        expect(extras(swap)['swap'], k.id, reason: k.id);
        expect(ammoFacts[swap]!.ammo, f.ammo, reason: k.id);
        expect(ammoFacts[swap]!.state, isNot(f.state), reason: k.id);
        expect(
          [for (final w in plainKind(swap)!.ways) w.id],
          k.id == 'shell' ||
                  swap == 'shell' ||
                  f.ammo == 'rifle' ||
                  f.state == 'live' ||
                  f.state == 'spent'
              ? isNotEmpty
              : [for (final w in k.ways) w.id],
          reason: '${k.id} and $swap come in the same colourways',
        );
      }
      if (f.leaves case final l?) {
        expect(ammoFacts[l]!.state, 'spent', reason: k.id);
      }
    }
    expect(fitted, guns, reason: 'every gun has something to load');
  });

  test('grenades and mines tell a game what sets them off, and what moves '
      'is a piece of its own, in the exported file', () {
    const moving = {
      'stickGrenade': ['pin'],
      'smokeGrenade': ['pin', 'lever'],
      'energyGrenade': ['glow', 'button'],
      'stepMine': ['plate'],
      'wireMine': ['pin'],
      'beamMine': ['glow'],
    };
    expect({for (final k in plainKindsOf('bomb')) k.id}, moving.keys.toSet());
    expect(bombFacts.keys.toSet(), moving.keys.toSet());
    for (final k in plainKindsOf('bomb')) {
      final m = buildItemModel(_of(k, k.ways.first));
      final json = glbJson(exportItemGlb(m))!;
      final e = json['extras'] as Map, f = bombFacts[k.id]!;
      expect(e['use'], anyOf('throw', 'place'), reason: k.id);
      expect(e['goesOff'], f.goesOff, reason: k.id);
      expect(f.goesOff == 'fuse', e['use'] == 'throw', reason: k.id);
      expect(e['fuseSeconds'], f.fuse, reason: k.id);
      expect(e['effects'], f.effects, reason: k.id);
      expect(e['blasts'], k.id == 'wireMine' ? 'forward' : 'round');
      final nodes = {for (final n in json['nodes'] as List) (n as Map)['name']};
      expect(nodes, containsAll(['item', 'grip', ...moving[k.id]!]));
      // (A thing to throw fits a hand.)
      if (e['use'] == 'throw') {
        expect(m.info.holdRadius, lessThan(0.036), reason: k.id);
        // (Which way up: two directions, square to each other.)
        final [up, side] = [
          for (final key in ['holdUp', 'holdSide'])
            [for (final x in e[key] as List) (x as num).toDouble()],
        ];
        double dot(List<double> a, List<double> b) =>
            a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
        expect(dot(up, up), closeTo(1, 1e-3), reason: k.id);
        expect(dot(side, side), closeTo(1, 1e-3), reason: k.id);
        expect(dot(up, side), closeTo(0, 1e-3), reason: k.id);
      }
    }
  });

  test('pickups tell a game what they give, where they sit and what is lit, '
      'in the exported file', () {
    final made = plainKindsOf('pickup');
    expect({for (final k in made) k.use}, {'heal', 'armor', 'ammo', 'power'});
    expect(
      {for (final f in pickupFacts.values) f.kind},
      {'health', 'armor', 'ammo', 'power'},
    );
    expect(pickupFacts.keys, containsAll([for (final k in made) k.id]));
    for (final MapEntry(key: id, value: f) in pickupFacts.entries) {
      final k = plainKind(id)!;
      for (final w in k.ways) {
        final why = '$id ${w.id}';
        final glb = exportItemGlb(buildItemModel(_of(k, w)));
        final json = glbJson(glb)!;
        final p = (json['extras'] as Map)['pickup'] as Map;
        expect(p['kind'], f.kind, reason: why);
        expect(p['size'], f.size, reason: why);
        expect(p['gives'], f.gives, reason: why);
        expect(f.gives != null, f.kind == 'power', reason: why);
        // (Its box as it says: it turns about its own middle.)
        final box = glbMeshBox(glb), lo = box.min, hi = box.max;
        for (var a = 0; a < 3; a++) {
          expect(
            (p['middle'] as List)[a],
            closeTo((lo[a] + hi[a]) / 2, 2e-3),
            reason: why,
          );
        }
        expect(p['height'], closeTo(hi[1] - lo[1], 2e-3), reason: why);
        expect(
          (p['footprint'] as List)[0],
          closeTo(hi[0] - lo[0], 2e-3),
          reason: why,
        );
        // (Big enough to see on a floor, never made smaller.)
        final big = [for (var a = 0; a < 3; a++) hi[a] - lo[a]]
            .reduce(math.max);
        expect(p['scaleToSee'], greaterThanOrEqualTo(1), reason: why);
        expect(big * (p['scaleToSee'] as num), greaterThan(0.37), reason: why);
        expect(p['faceUpDegrees'], f.lying ? 90 : 0, reason: why);
        expect((p['effects'] as Map)['taken'], f.effects, reason: why);
        // (What is lit is a piece of its own, and its colour is told.)
        final nodes = {
          for (final n in json['nodes'] as List) (n as Map)['name'],
        };
        expect(nodes, containsAll(p['glowNodes'] as List), reason: why);
        // (Which characters its look is made for: a marker, not a lock.)
        final other = k.family == 'pickup' ? 'yellow' : 'green';
        expect(p['bodies'], {
          'realistic': k.family == 'pickup' && !k.realistic ? other : 'green',
          'anime': k.realistic ? other : 'green',
        }, reason: why);
        if (k.realistic) {
          // (Real things: nothing on them is lit.)
          expect(p['glowNodes'], isEmpty, reason: why);
        } else if (k.family == 'pickup') {
          expect(p['glowNodes'], ['glow'], reason: why);
          expect(
            (json['extras'] as Map)['glowColour'],
            matches(RegExp(r'^#[0-9A-F]{6}$')),
            reason: why,
          );
        }
      }
    }
    final bag = plainKind('ammoBag')!;
    final e =
        glbJson(
              exportItemGlb(buildItemModel(_of(bag, bag.ways.first))),
            )!['extras']
            as Map;
    expect(e['ammo'], 'any');
    expect((e['fits'] as List).toSet(), {
      for (final f in ammoFacts.values) ...f.fits,
    });
  });

  test('the power flame is read back from its file: blasts reach further, it '
      'lies flat and wide, lit in every colourway', () {
    final k = plainKind('powerFlame')!;
    expect(k.ways.length, greaterThanOrEqualTo(4));
    final colours = <Object?>{};
    for (final w in k.ways) {
      final glb = exportItemGlb(buildItemModel(_of(k, w)));
      final e = glbJson(glb)!['extras'] as Map, p = e['pickup'] as Map;
      expect(e['colourway'], w.id);
      expect(p['kind'], 'power');
      expect(p['gives'], 'reach');
      expect(p['faceUpDegrees'], 90);
      expect(p['glowNodes'], ['glow']);
      colours.add(e['glowColour']);
      // (Seen from above it is as big as the family's others, and its
      // height never hides its outline.)
      final [wide, deep] = (p['footprint'] as List).cast<num>();
      expect(wide, inInclusiveRange(0.2, 0.32), reason: w.id);
      expect(deep, inInclusiveRange(0.2, 0.32), reason: w.id);
      expect(p['height'], lessThan(wide / 3), reason: w.id);
      // (Its tip points away from the front, as a game lays it down.)
      expect((e['tip'] as List)[2], lessThan(-0.15), reason: w.id);
    }
    expect(colours, hasLength(k.ways.length));
  });

  test('the items made for the realistic characters say so in their files, '
      'finely painted, blended and smoothly lit', () {
    final real = [
      for (final k in plainKinds)
        if (k.realistic) k,
    ];
    expect({
      for (final k in real) pickupFacts[k.id]?.kind,
    }, containsAll(['health', 'armor', 'ammo', 'power']));
    for (final k in plainKinds.where((k) => k.family == 'pickup')) {
      for (final w in k.ways) {
        // (In the PS1 look too: the file always says blended for these.)
        final m = buildItemModel(_of(k, w));
        final json = glbJson(exportItemGlb(m))!;
        final extras = json['extras'] as Map;
        expect(extras['style'], k.realistic ? 'realistic' : null);
        for (final s in json['samplers'] as List) {
          expect((s as Map)['magFilter'], k.realistic ? 9729 : 9728);
        }
        if (!k.realistic) continue;
        expect(m.pageSize, 512, reason: k.id);
        var tris = 0;
        for (final p in m.pieces) {
          tris += p.mesh.triangleCount;
          final n = p.mesh.normals;
          for (var i = 0; i < n.length; i += 3) {
            final l = Vector3(n[i], n[i + 1], n[i + 2]).length;
            expect(l, closeTo(1, 1e-3), reason: k.id);
          }
        }
        expect(tris, lessThanOrEqualTo(1400), reason: k.id);
      }
      // (Each colourway is painted in its own colours, wear shows.)
      if (!k.realistic) continue;
      final pages = [
        for (final w in k.ways) buildItemModel(_of(k, w)).page,
        buildItemModel(_of(k, k.ways.first, 1)).page,
      ];
      for (var i = 1; i < pages.length; i++) {
        expect(pages[i], isNot(pages.first), reason: '${k.id} $i');
      }
    }
    final can = plainKind('beltCan')!;
    final e =
        glbJson(
              exportItemGlb(buildItemModel(_of(can, can.ways.first))),
            )!['extras']
            as Map;
    expect(e['ammo'], 'any');
    expect((e['fits'] as List).toSet(), {
      for (final f in ammoFacts.values) ...f.fits,
    });
  });

  test('a heap lies on the ground and on itself, never in itself', () {
    for (final (n, len, r) in [(22, 0.0285, 0.0079), (9, 0.0084, 0.0042)]) {
      final all = heap(n, len, r, 0.04, seed: 3);
      expect(all, hasLength(n));
      // (Balls, or long things with flat ends.)
      final half = len < r * 2.01 ? 0.0 : len / 2;
      for (final (i, a) in all.indexed) {
        final y = a.along.y;
        expect(
          a.mid.y - (y * half).abs(),
          greaterThan(r * (half == 0 ? 1 : math.sqrt(1 - y * y)) * 0.999),
        );
        for (final b in all.skip(i + 1)) {
          for (var s = -4; s <= 4; s++) {
            for (var t = -4; t <= 4; t++) {
              final p = a.mid + a.along * (half * s / 4);
              final q = b.mid + b.along * (half * t / 4);
              expect((p - q).length, greaterThan(r * 1.99));
            }
          }
        }
      }
    }
  });

  test('a junkyard part comes rusty, cleaned and tuned', () {
    for (final MapEntry(key: id, value: ways) in plainQuality.entries) {
      final k = plainKind(id)!;
      expect(ways.values.toSet(), {'rusty', 'cleaned', 'tuned'}, reason: id);
      expect({for (final w in k.ways) w.id}, containsAll(ways.keys));
      expect(k.from, contains('machine'), reason: id);
    }
  });

  test("a photograph's picture and a wanted notice's face are chosen, "
      'exported and can be swapped', () {
    final slot = ItemKit.slot('keyitemPicture')!;
    // (Each kind with a picture: its choices, and the least of the page's
    // width its picture takes.)
    const kinds = {'photo': 0.2, 'wanted': 0.2, 'wantedRoll': 0.1};
    final offered = <String>{};
    for (final MapEntry(key: id, value: least) in kinds.entries) {
      final k = plainKind(id)!, base = _of(k, k.ways.first);
      final options = slot.optionsFor(base);
      expect(options, hasLength(6), reason: id);
      offered.addAll([for (final o in options) o.id]);
      final pages = <String>{};
      for (final o in options) {
        final why = '$id ${o.id}';
        final d = base.copyWith(parts: {...base.parts, slot.id: o.id});
        expect(ItemKit.validate(d), isEmpty, reason: why);
        final m = buildItemModel(d);
        pages.add(base64Encode(m.page.buffer.asUint8List()));
        final glb = exportItemGlb(m);
        final json = glbJson(glb)!;
        final extras = json['extras'] as Map;
        expect(extras['picture'], o.id);
        // (Where the picture is on the texture, for a game's own picture:
        // a square inside the page.)
        final r = [for (final v in extras['pictureRect'] as List) v as num];
        expect(r, hasLength(4));
        expect(r.every((v) => v >= 0 && v <= 1), isTrue, reason: '$why $r');
        expect(r[2] - r[0], closeTo(r[3] - r[1], 1e-6));
        expect(r[2] - r[0], greaterThan(least), reason: why);
        // (And on a flat one the picture is a piece of its own in the file.)
        final meshes = {
          for (final n in json['meshes'] as List) (n as Map)['name'],
        };
        if (id == 'wantedRoll') {
          expect(meshes, {'item'});
        } else {
          expect(extras['pictureSize'], hasLength(2));
          expect(meshes, containsAll(['item', 'picture']));
        }
        final side = jsonDecode(itemSidecar(m)) as Map;
        final back = GameItemDesign.fromJson(side['design']);
        expect(back.part(slot.id), o.id);
      }
      expect(pages, hasLength(options.length), reason: id);
    }
    expect(offered, {for (final o in slot.options) o.id});
    // (Another kind's picture is put right; only these have one to pick.)
    final photo = _of(plainKind('photo')!, plainKind('photo')!.ways.first);
    final turned = ItemKit.repair(
      photo.copyWith(
        parts: {
          ...photo.parts,
          'keyitemKind': 'wanted',
          'keyitemPicture': 'beach',
        },
      ),
    );
    expect(turned.part(slot.id), 'bandit');
    for (final other in plainKindsOf('keyitem')) {
      final d = _of(other, other.ways.first);
      expect(slot.when!(d), kinds.containsKey(other.id), reason: other.id);
    }
  });
}
