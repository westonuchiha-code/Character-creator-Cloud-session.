// Elements (elements.dart): with none, a cat is as it was; each part
// mixes with the others; the flames stand on the body and burn upright in
// every move; and all of it (skin, flames, the effect that stays, and
// where) is read back out of the exported .glb.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart'
    show FacetLook, glbJson, glbJsonWithoutShadow;
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';
import 'package:vfx_kit/vfx_kit.dart' show moreEffects, moreVariants;

import 'pet_checks.dart';

MonsterDesign _with(
  String skin,
  String parts,
  String effect, {
  MonsterDesign? on,
  Map<String, int> colors = const {},
}) {
  final d = on ?? catType.start;
  return d.copyWith(
    parts: {
      ...d.parts,
      'elementSkin': skin,
      'elementParts': parts,
      'elementEffect': effect,
    },
    colors: {...d.colors, ...colors},
  );
}

MonsterModel _build(MonsterDesign d) => buildMonsterModel(d, FacetLook.ps1);

MonsterDesign _made(String name) => [
  ...catType.presets,
  ...scorpionCrabType.presets,
  ...mushroomType.presets,
  ...dogType.presets,
].firstWhere((d) => d.name == name);

/// [m]'s joints that an element's [kind] ('arc', 'flash'...) moves, each with
/// its group.
Map<String, String> _own(MonsterModel m, String kind) {
  final facts = m.facts['element']! as Map;
  return {
    for (final f in (facts[kind == 'flash' ? 'flashes' : '${kind}s'] as List))
      (f as Map)['joint'] as String: f['group'] as String,
  };
}

/// When current leaps in [m]'s move [id].
List<Map> _sparksIn(MonsterModel m, String id) =>
    (((m.facts['element']! as Map)['sparks'] as Map)[id] as List? ?? const [])
        .cast<Map>();

/// That [m] is dark but for the moments its facts name, in every move; and
/// that what strikes the ground stops at it.
void _checkSparks(MonsterModel m, String what) {
  expect(m.triangles, lessThan(3200), reason: what);
  final arcs = _own(m, 'arc'), flashes = _own(m, 'flash');
  final tall = {
    for (final p in m.pieces)
      if (arcs.containsKey(p.joint))
        p.joint: [
          for (var i = 1; i < p.mesh.positions.length; i += 3)
            p.mesh.positions[i],
        ].reduce(math.max),
  };
  for (final c in m.clips) {
    final sparks = _sparksIn(m, c.id);
    final lit = <String>{};
    var bolt = 0.0;
    for (var i = 0; i < c.times.length; i++) {
      final t = c.times[i];
      Matrix4 Function(String)? at;
      for (final MapEntry(key: joint, value: group) in {
        ...arcs,
        ...flashes,
      }.entries) {
        final by = c.scales[joint]!;
        if (by[i * 3 + 1] <= 0.0101) continue;
        final why = '$what ${c.id} $joint $t';
        expect(
          sparks.where(
            (e) =>
                e['group'] == group &&
                t > (e['at'] as num) - 2e-3 &&
                t < (e['at'] as num) + (e['seconds'] as num) + 2e-3,
          ),
          isNotEmpty,
          reason: why,
        );
        lit.add(group);
        if (group != 'zap') continue;
        if (arcs.containsKey(joint)) bolt = math.max(bolt, by[i * 3]);
        final w = at == null ? clipWorld(m, c, i) : null;
        at ??= (j) => w![j]!;
        final end = at(joint).transformed3(Vector3(0, tall[joint] ?? 0, 0));
        expect(
          end.y.abs(),
          lessThan(0.02 * tall.values.reduce(math.max)),
          reason: why,
        );
        expect(end.z, greaterThan(0), reason: why);
      }
    }
    // (A bolt is as thick as it is made, not drawn in.)
    if (c.id == 'castMagic' && lit.contains('zap')) {
      final from = sparks.firstWhere((e) => e['group'] == 'zap')['from'];
      expect(bolt, greaterThan(0.5), reason: '$what from $from');
    }
    // (All of them really show, but across a gap too wide.)
    for (final e in sparks) {
      if (e['group'] == 'zap') expect(lit, contains('zap'), reason: '$what $c');
    }
    if (sparks.isNotEmpty) expect(lit, isNotEmpty, reason: '$what ${c.id}');
    if (!c.loop) continue;
    // (A move that goes round starts and ends dark, and is dark for most
    // of it.)
    for (final joint in arcs.keys) {
      expect(c.scales[joint]![1], lessThan(0.0101), reason: '$what ${c.id}');
      expect(
        c.scales[joint]![(c.times.length - 1) * 3 + 1],
        lessThan(0.0101),
        reason: '$what ${c.id}',
      );
    }
    final on = sparks.fold(0.0, (a, e) => a + (e['seconds'] as num));
    expect(on, lessThan(0.5 * c.duration), reason: '$what ${c.id}');
  }
}

const _wetWorn = {'coat_drips', 'mouth_froth'};
const _foulWorn = {'coat_spores', 'mouth_drool'};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('with no element nothing of one is on it, or in its file', () {
    final m = _build(catType.start);
    expect(m.pieces.where((p) => p.glow), isEmpty);
    expect(m.joints.where((j) => j.name.startsWith('flame')), isEmpty);
    expect(m.glowPage, isNull);
    expect(m.glowMap, isNull);
    expect(m.effects, isEmpty);
    final j = glbJson(exportMonsterGlb(m))!;
    expect((j['extras'] as Map).containsKey('effects'), isFalse);
    expect(((j['extras'] as Map)['game'] as Map)['element'], isNull);
    // (But for the shadow it stands in.)
    final own = glbJsonWithoutShadow(j);
    expect(own['images'] as List, hasLength(1));
    expect(own['materials'] as List, hasLength(2));
  });

  test('its three parts are picked apart, and each does its own', () {
    final none = _build(catType.start);
    final skin = _build(_with('fireCracks', 'none', 'none'));
    expect(skin.page, isNot(none.page));
    expect(skin.glowMap, isNotNull);
    expect(skin.triangles, none.triangles);
    expect(skin.effects, isEmpty);
    final flames = _build(_with('none', 'fireTail', 'none'));
    expect(flames.page, none.page);
    expect(flames.glowMap, isNull);
    expect(flames.pieces.where((p) => p.glow), hasLength(5));
    final embers = _build(_with('none', 'none', 'fireEmbers'));
    expect(embers.page, none.page);
    expect(embers.triangles, none.triangles);
    expect(embers.effects, isNotEmpty);
    // A flame on its back does not make its body taller.
    final back = _build(_with('none', 'fireBack', 'none'));
    expect(back.facts['height'], none.facts['height']);
    expect(back.bounds.$2.y, greaterThan(none.bounds.$2.y));
  });

  test('a shuffle of everything leaves it; its own shuffles it', () {
    final fire = _made('Fire Cat');
    final own = <String>{};
    for (var i = 0; i < 20; i++) {
      final all = MonsterKit.shuffle(fire, null, i);
      final page = MonsterKit.shuffle(fire, 'element', i);
      for (final s in elementSlots) {
        expect(all.parts[s.id], fire.parts[s.id]);
        own.add('${s.id} ${page.parts[s.id]}');
      }
      expect(page.parts['head'], fire.parts['head']);
      // (And no shuffle makes a house cat bigger than it used to.)
      expect(all.sizes['size'], lessThanOrEqualTo(0.9 + 1e-9));
    }
    expect(own.length, greaterThan(6));
  });

  test('the glow follows its colours, on skin, flames and embers', () {
    final a = _build(_with('fireCracks', 'fireAll', 'fireEmbers'));
    final b = _build(
      _with(
        'fireCracks',
        'fireAll',
        'fireEmbers',
        colors: const {'glow': 0xFF38B8FF, 'glowHot': 0xFFD8F6FF},
      ),
    );
    int warm(Uint32List px) {
      var n = 0;
      for (final c in px) {
        n += ((c >> 16) & 255) - (c & 255);
      }
      return n;
    }

    expect(warm(a.glowMap!), greaterThan(0));
    expect(warm(b.glowMap!), lessThan(0));
    expect(warm(a.glowPage!), greaterThan(0));
    expect(warm(b.glowPage!), lessThan(0));
    expect(b.effects.first.colour, 0xFF38B8FF);
    expect(monsterSameShape(a, b), isTrue);
  });

  for (final name in const ['Fire Cat', 'Burning Panther']) {
    test('$name: its flames stand on it, upright in every move', () {
      final m = _build(_made(name));
      expect(m.triangles, lessThan(3200));
      final flames = [
        for (final j in m.joints)
          if (j.name.startsWith('flame')) j,
      ];
      expect(flames, isNotEmpty);
      for (final c in m.clips) {
        for (final f in flames) {
          final by = c.scales[f.name]!, n = c.times.length;
          expect(by.length, n * 3, reason: '${c.id} ${f.name}');
          for (final s in by) {
            expect(s, inInclusiveRange(0.01, 1.5), reason: c.id);
          }
          if (c.loop) {
            for (var a = 0; a < 3; a++) {
              expect(by[(n - 1) * 3 + a], closeTo(by[a], 1e-4), reason: c.id);
            }
          }
        }
        for (var i = 0; i < c.times.length; i += 5) {
          final w = clipWorld(m, c, i);
          for (final f in flames) {
            final at = w[f.name]!.getTranslation();
            final top = w[f.name]!.transformed3(Vector3(0, 1, 0)) - at;
            expect(
              top.normalized().y,
              greaterThan(0.5),
              reason: '${c.id} ${f.name}',
            );
          }
        }
      }
      // It leans back at a run, and stands straighter still.
      double lean(String id) {
        final c = m.clip(id)!;
        var sum = 0.0;
        for (var i = 0; i < c.times.length; i++) {
          final w = clipWorld(m, c, i)[flames.first.name]!;
          sum += (w.transformed3(Vector3(0, 1, 0)) - w.getTranslation())
              .normalized()
              .z;
        }
        return sum / c.times.length;
      }

      expect(lean('run'), lessThan(lean('idle') - 0.2));
    });

    test('$name: the file holds its skin, flames and embers', () async {
      final d = _made(name);
      final m = _build(d);
      final glb = exportMonsterGlb(
        m,
        colourVariants: [
          for (final (label, v) in monsterColourwayVariants(d).take(2))
            (label, _build(v)),
        ],
      );
      final j = glbJson(glb)!;
      final extras = j['extras'] as Map;
      // The effect that stays, and where it sits.
      final fx = (extras['effects'] as List).cast<Map>();
      expect(fx, hasLength(m.effects.length));
      final library = {for (final e in moreEffects) e.name};
      final tints = {for (final (e, _) in moreVariants()) e.name};
      final names = {for (final n in j['nodes'] as List) (n as Map)['name']};
      for (final (i, e) in fx.indexed) {
        expect(library, contains(e['effect']));
        expect({...library, ...tints}, contains(e['tinted']));
        expect(names, contains(e['at']));
        expect(e['metres'], closeTo(m.effects[i].metres, 1e-3));
        expect(e['loop'], isTrue);
      }
      // Which flame is on which joint.
      final facts = (extras['game'] as Map)['element'] as Map;
      expect(facts['elements'], ['fire']);
      expect(facts['skin'], d.parts['elementSkin']);
      final flames = (facts['flames'] as List).cast<Map>();
      final parents = extras['jointParents'] as Map;
      for (final f in flames) {
        expect(parents[f['joint']], f['on']);
      }
      // Its materials, in every colour set.
      final mats = (j['materials'] as List).cast<Map>();
      final textures = (j['textures'] as List).cast<Map>();
      String page(Map t) => textures[t['index'] as int]['name'] as String;
      Map base(Map m) =>
          (m['pbrMetallicRoughness'] as Map)['baseColorTexture'] as Map;
      for (final v in const ['', 'v1_', 'v2_']) {
        final skin = mats.firstWhere((m) => m['name'] == '${v}monster');
        expect(page(base(skin)), '${v}monster');
        expect(page(skin['emissiveTexture'] as Map), '${v}monster_glow_map');
        final glow = mats.firstWhere((m) => m['name'] == '${v}monster_glow');
        expect(page(base(glow)), '${v}monster_glow');
        expect(glow['alphaMode'], 'MASK');
        expect(glow['doubleSided'], isTrue);
      }
      // And it opens, with every triangle, its flames cut out.
      final g = await loadGltfModel(glb, name: name);
      var tris = 0, cut = 0;
      void walk(Node n) {
        // (Its shadow is hidden, and no part of it.)
        if (!n.visible) return;
        tris += n.mesh?.triangleCount ?? 0;
        for (final (_, count, s) in n.parts ?? const <(int, int, Surface)>[]) {
          if (s.name != 'monster_glow') continue;
          cut += count;
          expect(s.fogged, isFalse);
          expect(s.doubleSided, isTrue);
          expect(s.texture, isNotNull);
        }
        n.children.forEach(walk);
      }

      walk(g.node);
      expect(tris, m.triangles);
      expect(cut, flames.length * 24);
      expect(MonsterDesign.fromJson(monsterGlbDesign(glb)!), d);
    });
  }

  for (final (name, element, skin, blown, hung, worn) in const [
    ('Water Crab', 'water', 'Ripple', 'jet', 'weed', _wetWorn),
    ('Giant Armoured Crab', 'water', 'Ripple', 'jet', 'weed', _wetWorn),
    ('Poison Mushroom', 'poison', 'Sores', 'plume', 'vine', _foulWorn),
    ('Thorny Giant', 'poison', 'Sores', 'plume', 'vine', _foulWorn),
  ]) {
    // (Everything its element can put on it, whatever it is made with.)
    final d = _with(
      '$element$skin',
      '${element}All',
      '${element}Both',
      on: _made(name),
    );

    test('$name: what it blows goes up, what hangs hangs, in every move', () {
      final m = _build(d);
      expect(m.triangles, lessThan(3200));
      final own = [
        for (final j in m.joints)
          if (RegExp('^($blown|$hung)\\d+\$').hasMatch(j.name)) j,
      ];
      expect(own.where((j) => j.name.startsWith(blown)), isNotEmpty);
      expect(own.where((j) => j.name.startsWith(hung)), isNotEmpty);
      for (final c in m.clips) {
        final n = c.times.length;
        for (final f in own) {
          final by = c.scales[f.name]!;
          expect(by.length, n * 3, reason: '${c.id} ${f.name}');
          for (final s in by) {
            expect(s, inInclusiveRange(0.01, 1.5), reason: c.id);
          }
          if (c.loop) {
            for (var a = 0; a < 3; a++) {
              expect(by[(n - 1) * 3 + a], closeTo(by[a], 1e-4), reason: c.id);
            }
          }
        }
        // (On every key: what hangs never goes into the ground.)
        for (var i = 0; i < n; i++) {
          final w = clipWorld(m, c, i);
          for (final p in m.pieces.where((p) => p.joint.startsWith(hung))) {
            final v = p.mesh.positions;
            for (var k = 0; k + 2 < v.length; k += 3) {
              final y = w[p.joint]!
                  .transformed3(Vector3(v[k], v[k + 1], v[k + 2]))
                  .y;
              expect(
                y,
                greaterThan(-1e-3 * (m.facts['height']! as double)),
                reason: '${c.id} ${p.name} ${c.times[i]}',
              );
            }
          }
        }
        for (var i = 0; i < n; i += 5) {
          final w = clipWorld(m, c, i);
          for (final f in own) {
            final at = w[f.name]!.getTranslation();
            final top = w[f.name]!.transformed3(Vector3(0, 1, 0)) - at;
            expect(
              top.normalized().y,
              greaterThan(0.5),
              reason: '${c.id} ${f.name}',
            );
          }
        }
      }
    });

    test('$name: the file holds its skin, parts and effects', () async {
      final m = _build(d);
      final glb = exportMonsterGlb(
        m,
        colourVariants: [
          for (final (label, v) in monsterColourwayVariants(d).take(1))
            (label, _build(v)),
        ],
      );
      final j = glbJson(glb)!;
      final extras = j['extras'] as Map;
      final fx = (extras['effects'] as List).cast<Map>();
      expect({for (final e in fx) e['effect']}, worn);
      final library = {
        for (final e in moreEffects) e.name,
        for (final (e, _) in moreVariants()) e.name,
      };
      final names = {for (final n in j['nodes'] as List) (n as Map)['name']};
      for (final e in fx) {
        expect(library, contains(e['effect']));
        expect(library, contains(e['tinted']));
        expect(names, contains(e['at']));
        expect(e['metres'], greaterThan(0));
      }
      final facts = (extras['game'] as Map)['element'] as Map;
      expect(facts['elements'], [element]);
      expect(facts.containsKey('flames'), isFalse);
      final parents = extras['jointParents'] as Map;
      final jets = (facts['${blown}s'] as List).cast<Map>();
      final weed = (facts[hung == 'weed' ? hung : '${hung}s'] as List)
          .cast<Map>();
      expect(jets, isNotEmpty);
      expect(weed, isNotEmpty);
      for (final f in [...jets, ...weed]) {
        expect(names, contains(f['joint']));
        expect(parents[f['joint']], f['on']);
        expect(f['metres'], greaterThan(0));
      }
      final mats = (j['materials'] as List).cast<Map>();
      for (final v in const ['', 'v1_']) {
        final skin = mats.firstWhere((m) => m['name'] == '${v}monster');
        expect(skin['emissiveTexture'], isNotNull);
        expect(
          mats.firstWhere((m) => m['name'] == '${v}monster_glow')['alphaMode'],
          'MASK',
        );
      }
      // And it opens, with every triangle, its jets cut out.
      final g = await loadGltfModel(glb, name: name);
      var tris = 0, cut = 0;
      void walk(Node n) {
        // (Its shadow is hidden, and no part of it.)
        if (!n.visible) return;
        tris += n.mesh?.triangleCount ?? 0;
        for (final (_, count, s) in n.parts ?? const <(int, int, Surface)>[]) {
          if (s.name == 'monster_glow') cut += count;
        }
        n.children.forEach(walk);
      }

      walk(g.node);
      expect(tris, m.triangles);
      expect(cut, jets.length * 24);
      expect(MonsterDesign.fromJson(monsterGlbDesign(glb)!), m.design);
    });
  }

  test('current leaps on any scorpion or crab, when its file says', () {
    final storm = _made('Storm Scorpion');
    List<String> all(String slot) => [
      for (final o
          in scorpionCrabType.slots.firstWhere((s) => s.id == slot).options)
        o.id,
    ];
    MonsterDesign at(
      Map<String, String> parts, {
      MonsterDesign? on,
      Map<String, double> sizes = const {},
    }) {
      final d = on ?? storm;
      return d.copyWith(
        parts: {...d.parts, ...parts},
        sizes: {...d.sizes, ...sizes},
      );
    }

    final crab = _made('Water Crab');
    final looks = {
      for (final c in all('claws')) 'claws $c': at({'claws': c}),
      for (final c in all('claws'))
        'crab $c': at({
          'claws': c,
          'elementSkin': 'electricSeams',
          'elementParts': 'electricStingAll',
          'elementEffect': 'none',
        }, on: crab),
      for (final j in all('jaws'))
        'only jaws $j': at({'jaws': j, 'claws': 'none', 'tail': 'none'}),
      for (final t in all('tail'))
        for (final p in const ['electricStingAll', 'electricGlobeAll'])
          'tail $t $p': at({'tail': t, 'elementParts': p}),
      for (final t in all('tailTip'))
        for (final p in const ['electricStingAll', 'electricGlobeAll'])
          'tip $t $p': at({'tailTip': t, 'elementParts': p}),
      for (final k in const [0.3, 5.0]) 'size $k': at({}, sizes: {'size': k}),
    };
    for (final MapEntry(key: what, value: d) in looks.entries) {
      final m = _build(MonsterKit.repair(d));
      _checkSparks(m, what);
      expect(_sparksIn(m, 'attack'), isNotEmpty, reason: what);
      expect(_sparksIn(m, 'idle'), isNotEmpty, reason: what);
      expect(_sparksIn(m, 'walk'), isEmpty, reason: what);
      expect(
        [
          for (final id in const ['castMagic', 'sting'])
            for (final e in _sparksIn(m, id))
              if (e['to'] == 'ground') e,
        ],
        isNotEmpty,
        reason: what,
      );
    }
  });

  test('current leaps on any dog, in its bite, and never as it stands', () {
    final hound = _made('Lightning Hound');
    for (final d in dogType.presets) {
      for (final parts in const ['electricBite', 'electricStorm']) {
        final m = _build(_with('electricScars', parts, 'none', on: d));
        _checkSparks(m, '${d.name} $parts');
        expect(_sparksIn(m, 'idle'), isEmpty);
        final bite = _sparksIn(m, 'attack');
        final hit = m.clip('attack')!.events.first.$1;
        final teeth = bite.firstWhere((e) => e['group'] == 'teeth');
        expect((teeth['from'], teeth['to']), ('head', 'jaw'));
        expect(teeth['at'] as num, lessThan(hit));
        expect(
          (teeth['at'] as num) + (teeth['seconds'] as num),
          greaterThan(hit),
        );
      }
    }
    // (Its scruff lies down until it fights.)
    final m = _build(
      hound.copyWith(
        parts: {...hound.parts, 'elementParts': 'electricBristles'},
      ),
    );
    final scruff = _own(m, 'bristle');
    expect(scruff, isNotEmpty);
    for (final j in scruff.keys) {
      expect(m.clip('idle')!.scales[j]![1], lessThan(0.2));
      final by = m.clip('attack')!.scales[j]!;
      expect(
        [for (var i = 1; i < by.length; i += 3) by[i]].reduce(math.max),
        greaterThan(0.9),
      );
    }
  });

  for (final name in const ['Storm Scorpion', 'Lightning Hound']) {
    test('$name: when and where it sparks is read out of its file', () async {
      final m = _build(_made(name));
      final glb = exportMonsterGlb(m);
      final j = glbJson(glb)!;
      final facts = (((j['extras'] as Map)['game'] as Map)['element'] as Map);
      expect(facts['elements'], ['electric']);
      final nodes = [
        for (final n in j['nodes'] as List) (n as Map)['name'] as String?,
      ];
      final bin = ByteData.sublistView(glb);
      final body = 20 + bin.getUint32(12, Endian.little) + 8;
      List<double> read(int accessor) {
        final a = (j['accessors'] as List)[accessor] as Map;
        final v = (j['bufferViews'] as List)[a['bufferView'] as int] as Map;
        expect(a['componentType'], 5126);
        final from =
            body +
            (v['byteOffset'] as int? ?? 0) +
            (a['byteOffset'] as int? ?? 0);
        final n =
            (a['count'] as int) * const {'SCALAR': 1, 'VEC3': 3}[a['type']]!;
        return [
          for (var i = 0; i < n; i++)
            bin.getFloat32(from + i * 4, Endian.little),
        ];
      }

      final arcs = (facts['arcs'] as List).cast<Map>();
      final sparks = facts['sparks'] as Map;
      expect(sparks.keys, containsAll(['attack', 'castMagic', 'battleIdle']));
      for (final MapEntry(key: clip, value: list) in sparks.entries) {
        final anim = (j['animations'] as List).cast<Map>().firstWhere(
          (a) => a['name'] == clip,
        );
        final lit = <String>{};
        for (final a in arcs) {
          final ch = (anim['channels'] as List).cast<Map>().firstWhere((c) {
            final t = c['target'] as Map;
            return t['path'] == 'scale' &&
                nodes[t['node'] as int] == a['joint'];
          });
          final s = (anim['samplers'] as List)[ch['sampler'] as int] as Map;
          final times = read(s['input'] as int), by = read(s['output'] as int);
          for (final (i, t) in times.indexed) {
            if (by[i * 3 + 1] <= 0.0101) continue;
            lit.add(a['group'] as String);
            expect(
              (list as List).cast<Map>().where(
                (e) =>
                    e['group'] == a['group'] &&
                    t > (e['at'] as num) - 2e-3 &&
                    t < (e['at'] as num) + (e['seconds'] as num) + 2e-3,
              ),
              isNotEmpty,
              reason: '$clip $t ${a['joint']}',
            );
          }
        }
        expect(lit, isNotEmpty, reason: clip as String);
        for (final e in (list as List).cast<Map>()) {
          expect(nodes, contains(e['from']));
          if (e['to'] != 'ground') expect(nodes, contains(e['to']));
          expect(e['seconds'], greaterThan(0));
        }
      }
      final g = await loadGltfModel(glb, name: name);
      var tris = 0;
      void walk(Node n) {
        if (!n.visible) return;
        tris += n.mesh?.triangleCount ?? 0;
        n.children.forEach(walk);
      }

      walk(g.node);
      expect(tris, m.triangles);
      expect(MonsterDesign.fromJson(monsterGlbDesign(glb)!), m.design);
    });
  }

  test('the giant crab is the water crab grown up', () {
    final a = _build(_made('Water Crab')),
        b = _build(_made('Giant Armoured Crab'));
    final small = a.facts['legSpan']! as double;
    final big = b.facts['legSpan']! as double;
    expect(big, greaterThan(4 * small));
    // (The same creature: its shell, its claws, its colours and its light.)
    for (final s in const [
      'shell',
      'claws',
      'pattern',
      'eyeLook',
      'elementSkin',
    ]) {
      expect(b.design.parts[s], a.design.parts[s], reason: s);
    }
    expect(b.design.colors, a.design.colors);
    // (One can turn into the other in the middle of a move.)
    expect([for (final c in b.clips) c.id], [for (final c in a.clips) c.id]);
  });

  test('the thorny giant is the poison mushroom grown up', () {
    final a = _build(_made('Poison Mushroom')),
        b = _build(_made('Thorny Giant'));
    expect(
      b.facts['bodyHeight']! as double,
      greaterThan(4 * (a.facts['bodyHeight']! as double)),
    );
    for (final s in const ['cap', 'pattern', 'legs', 'elementSkin']) {
      expect(b.design.parts[s], a.design.parts[s], reason: s);
    }
    expect(b.design.colors, a.design.colors);
    expect([for (final c in b.clips) c.id], [for (final c in a.clips) c.id]);
  });

  test('a mushroom that glows keeps that glow beside its element', () {
    final d = _with(
      'poisonVeins',
      'none',
      'none',
      on: mushroomType.start,
      colors: const {'glow': 0xFF3460F4, 'elementGlow': 0xFF40E070},
    );
    final j = glbJson(exportMonsterGlb(_build(d)))!;
    final game = (j['extras'] as Map)['game'] as Map;
    expect((game['element'] as Map)['glow'], '#40e070');
  });

  test('the big cat is a shape of its own, not a cat scaled up', () {
    MonsterDesign at(String build, String head) => catType.start.copyWith(
      parts: {...catType.start.parts, 'build': build, 'head': head},
      sizes: {...catType.start.sizes, 'size': 1.0},
    );
    final cat = DogSpec(at('standard', 'standard'));
    final big = DogSpec(at('bigCat', 'bigCat'));
    double paw(DogSpec s) => s.front.radius * s.pawK;
    expect(paw(big), greaterThan(1.3 * paw(cat)));
    expect(big.muscle, greaterThan(cat.muscle));
    expect(big.neckRadius, greaterThan(cat.neckRadius));
    // (Its head is less of it.)
    expect(big.hu / big.u, lessThan(0.9 * cat.hu / cat.u));
    double hump(DogSpec s) => s.trunk.point(0.62, 0).y - s.trunk.point(0, 0).y;
    expect(hump(big), greaterThan(hump(cat) + 0.02));
  });

  test('the effects turn to the camera and go round', () async {
    final m = await instantiateMonster(_build(_made('Burning Panther')));
    m.pose('idle', 0);
    final cards = [
      for (final n in m.root.children)
        if (n.name.startsWith('effect_')) n,
    ];
    expect(cards, hasLength(2));
    final seen = <int>{};
    for (var t = 0.0; t < 2.4; t += 0.1) {
      m.playEffects(t);
      for (final c in cards) {
        final on = [
          for (final (i, f) in c.children.indexed)
            if (f.visible) i,
        ];
        expect(on, hasLength(1));
        seen.add(on.single);
      }
    }
    expect(seen.length, greaterThan(20));
    final cam = Camera(yaw: math.pi / 2, pitch: 0);
    m.faceEffects(cam);
    final way = Matrix4.compose(
      Vector3.zero(),
      cards.first.rotation,
      Vector3.all(1),
    ).transformed3(Vector3(0, 0, 1));
    expect((way + cam.forward).length, lessThan(1e-6));
    expect(cards.first.position.y, greaterThan(0.5));
    m.dispose();
  });
}
