// Rock, the element: crystals, geodes, fool's gold and slabs grow on any
// scorpion, crab or slime, within what a monster may cost, in the exported
// file too; its skins are stone all over and light nothing.
import 'package:character_kit/facet.dart' show FacetLook, glbJson;
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';

MonsterDesign _made(String name) => [
  ...scorpionCrabType.presets,
  ...slimeType.presets,
].firstWhere((d) => d.name == name);

MonsterDesign _at(
  MonsterDesign d,
  Map<String, String> parts, [
  Map<String, double> sizes = const {},
]) => MonsterKit.repair(
  d.copyWith(parts: {...d.parts, ...parts}, sizes: {...d.sizes, ...sizes}),
);

List<String> _rocks(MonsterType t, String slot) => [
  for (final o in t.slot(slot)!.options)
    // (One made out of stones has its own: stone_scorpion_test.dart,
    // stone_clip_test.dart and stone_slime_test.dart.)
    if (o.id.startsWith('rock') && o.id != 'rockMade') o.id,
];

bool _stone(MonsterPiece p) =>
    p.name.startsWith('rock_') || p.name.startsWith('crystal_');

List<Map> _stones(MonsterModel m) =>
    ((m.facts['element']! as Map)['stones'] as List).cast<Map>();

const _kinds = {
  'rockCrystals': {'crystal'},
  'rockSting': {'point'},
  'rockCrystalAll': {'crystal', 'point'},
  'rockGeodes': {'geode'},
  'rockGold': {'gold'},
  'rockSlabs': {'slab'},
};

/// That [d]'s stones are on it, as its parts say, and cost no more than they
/// may.
void _check(MonsterDesign d, String what) {
  final m = buildMonsterModel(d, FacetLook.ps1);
  expect(m.triangles, lessThan(3200), reason: what);
  expect(
    {for (final s in _stones(m)) s['kind']},
    _kinds[d.parts['elementParts']],
    reason: what,
  );
  final joints = {for (final j in m.joints) j.name};
  for (final s in _stones(m)) {
    expect(joints, contains(s['on']), reason: what);
    expect(s['metres'], greaterThan(0), reason: what);
  }
  final made = d.parts['elementSkin'] == 'rockMade';
  for (final p in m.pieces) {
    if (p.glow) continue;
    // (Its own picture in one corner of the page, its stones' in the rest.)
    final uv = p.mesh.uvs;
    for (var i = 0; i < uv.length; i += 2) {
      expect(uv[i], inInclusiveRange(0, 1), reason: '$what ${p.name}');
      expect(uv[i + 1], inInclusiveRange(0, 1), reason: '$what ${p.name}');
      if (made) {
        // (Its own stone takes three corners: what is set in it the fourth.)
        if (_stone(p)) {
          expect(uv[i], greaterThan(0.4999), reason: '$what ${p.name}');
          expect(uv[i + 1], greaterThan(0.4999), reason: '$what ${p.name}');
        } else {
          expect(
            uv[i] < 0.5001 || uv[i + 1] < 0.5001,
            isTrue,
            reason: '$what ${p.name}',
          );
        }
        continue;
      }
      expect(
        uv[i] > 0.4999 || uv[i + 1] > 0.4999,
        _stone(p),
        reason: '$what ${p.name}',
      );
    }
    for (final v in p.mesh.positions) {
      expect(v.isFinite, isTrue, reason: '$what ${p.name}');
    }
  }
}

void main() {
  test('every stone grows on every scorpion and crab', () {
    final t = scorpionCrabType;
    final parts = _rocks(t, 'elementParts');
    expect(parts.toSet(), _kinds.keys.toSet());
    for (final part in parts) {
      for (final base in t.presets) {
        // (One made out of stones is stone already: none grow on it.)
        if (base.parts['elementSkin'] == 'rockMade') continue;
        _check(_at(base, {'elementParts': part}), '${base.name} $part');
      }
      // (A little one, a huge one; small stones and big.)
      for (final k in const [0.3, 3.0]) {
        for (final e in const [0.5, 1.8]) {
          _check(
            _at(
              t.presets[(k * 7).round()],
              {'elementParts': part},
              {'size': k, 'elementSize': e},
            ),
            '$part size $k stones $e',
          );
        }
      }
    }
    // Any part of a build changed, one at a time.
    for (final base in [t.start, _made('Giant Armoured Crab')]) {
      for (final s in t.slots) {
        if (s.area == 'element') continue;
        for (final (i, o) in s.options.indexed) {
          final part = parts[i % parts.length];
          _check(
            _at(base, {s.id: o.id, 'elementParts': part}),
            '${base.name} ${s.id} ${o.id} $part',
          );
        }
      }
    }
  }, timeout: const Timeout(Duration(minutes: 6)));

  test('every stone grows on every slime', () {
    final t = slimeType;
    for (final part in _rocks(t, 'elementParts')) {
      for (final base in t.presets) {
        _check(_at(base, {'elementParts': part}), '${base.name} $part');
      }
      for (final shape in t.slot('shape')!.options) {
        for (final e in const [0.5, 1.8]) {
          _check(
            _at(
              _made('Geode Cube'),
              {'shape': shape.id, 'elementParts': part},
              {'elementSize': e},
            ),
            '${shape.id} $part $e',
          );
        }
      }
    }
  }, timeout: const Timeout(Duration(minutes: 6)));

  test('each stone skin is its own, all over, and lights nothing', () {
    for (final name in const ['Shore Crab', 'Jelly Cube']) {
      final base = _made(name);
      final type = MonsterKit.types[base.type]!;
      final plain = buildMonsterModel(base, FacetLook.ps1);
      final pages = <int>{Object.hashAll(plain.page)};
      final skins = _rocks(type, 'elementSkin');
      expect(skins, hasLength(6));
      for (final skin in skins) {
        final m = buildMonsterModel(
          _at(base, {
            'elementSkin': skin,
            'elementParts': 'none',
            'elementEffect': 'none',
          }),
          FacetLook.ps1,
        );
        expect(pages.add(Object.hashAll(m.page)), isTrue, reason: skin);
        expect(m.glowMap, isNull, reason: skin);
        expect(m.glowPage, isNull, reason: skin);
        // (A skin alone: no stone, and the page no bigger.)
        expect(m.pageSize, plain.pageSize);
        expect((m.facts['element']! as Map).containsKey('stones'), isFalse);
        expect((m.facts['element']! as Map).containsKey('flames'), isFalse);
      }
    }
  });

  test('only the colours its stones wear are offered', () {
    bool worn(String skin, String parts, String id) => elementColourWorn(
      _at(_made('Shore Crab'), {'elementSkin': skin, 'elementParts': parts}),
      id,
    );
    expect(worn('rockSlate', 'none', 'glow'), isFalse);
    expect(worn('rockSlate', 'rockSlabs', 'glowHot'), isFalse);
    expect(worn('rockSlate', 'rockSlabs', 'ore'), isFalse);
    expect(worn('none', 'rockCrystals', 'glow'), isTrue);
    expect(worn('none', 'rockCrystals', 'ore'), isFalse);
    expect(worn('none', 'rockGeodes', 'ore'), isTrue);
    expect(worn('rockGold', 'none', 'ore'), isTrue);
    expect(worn('rockSlate', 'waterWeed', 'glow'), isTrue);
    // And each does change the picture.
    for (final (parts, id) in const [
      ('rockCrystals', 'glow'),
      ('rockCrystals', 'glowHot'),
      ('rockGeodes', 'glow'),
      ('rockGeodes', 'ore'),
      ('rockGold', 'ore'),
    ]) {
      final d = _at(_made('Shore Crab'), {'elementParts': parts});
      final a = buildMonsterModel(d, FacetLook.ps1).page;
      final b = buildMonsterModel(
        d.copyWith(colors: {...d.colors, id: 0xFF30C050}),
        FacetLook.ps1,
      ).page;
      expect(a, isNot(b), reason: '$parts $id');
    }
  });

  test('a stone is rigid on a shell; on a slime a crystal keeps its shape and '
      'a geode gives with the skin', () {
    for (final p in buildMonsterModel(
      _made('Geode Crab'),
      FacetLook.ps1,
    ).pieces.where(_stone)) {
      expect(p.skin, isNull);
    }
    for (final (name, whole) in const [
      ('Quartz Jelly', true),
      ('Geode Cube', false),
    ]) {
      final m = buildMonsterModel(_made(name), FacetLook.ps1);
      var bends = false;
      for (final p in m.pieces.where(_stone)) {
        final w = p.skin!.weight, n = w.length ~/ 4;
        for (var i = 0; i < n; i++) {
          var all = 0.0;
          for (var q = 0; q < 4; q++) {
            all += w[i * 4 + q];
            if ((w[i * 4 + q] - w[q]).abs() > 1e-4) bends = true;
          }
          expect(all, closeTo(1, 1e-4));
        }
      }
      expect(bends, !whole, reason: name);
    }
  });

  for (final name in const [
    'Geode Crab',
    "Fool's Gold Scorpion",
    'Blue Crystal Stinger',
    'Geode Cube',
    'Quartz Jelly',
  ]) {
    test('$name: the file holds its stones, skin and see-through', () async {
      final d = _made(name);
      final m = buildMonsterModel(d, FacetLook.ps1);
      final glb = exportMonsterGlb(
        m,
        colourVariants: [
          for (final (label, v) in monsterColourwayVariants(d).take(1))
            (label, buildMonsterModel(v, FacetLook.ps1)),
        ],
      );
      final j = glbJson(glb)!;
      final extras = j['extras'] as Map;
      final facts = (extras['game'] as Map)['element'] as Map;
      expect(facts['elements'], ['rock']);
      expect(facts['skin'], d.parts['elementSkin']);
      expect(facts['stones'], _stones(m));
      expect(facts['stones'], isNotEmpty);
      final names = {for (final n in j['nodes'] as List) (n as Map)['name']};
      for (final s in (facts['stones'] as List).cast<Map>()) {
        expect(names, contains(s['on']));
      }
      // Crystals are see-through in it, in every colour set.
      final crystal = m.pieces.any((p) => p.name.startsWith('crystal_'));
      expect(
        crystal,
        d.parts['elementParts']!.startsWith('rockCrystal'),
        reason: name,
      );
      final mats = (j['materials'] as List).cast<Map>();
      for (final v in const ['', 'v1_']) {
        final skin = mats.firstWhere((x) => x['name'] == '${v}monster');
        expect(skin['emissiveTexture'], isNull);
        final see = mats.firstWhere((x) => x['name'] == '${v}monster_clear');
        if (!crystal) continue;
        expect(see['alphaMode'], 'BLEND');
        final look = (see['extras'] as Map)['clear'] as Map;
        // (Cloudy inside, not window glass.)
        expect(look['cover'], greaterThan(0.3));
        final tint =
            (see['pbrMetallicRoughness'] as Map)['baseColorFactor'] as List;
        expect(tint[3], closeTo(0.66, 1e-6));
      }
      // And it opens, with every triangle, on the whole of its page.
      final g = await loadGltfModel(glb, name: name);
      var tris = 0, clear = 0;
      void walk(Node n) {
        if (!n.visible) return;
        tris += n.mesh?.triangleCount ?? 0;
        for (final (_, count, s) in n.parts ?? const <(int, int, Surface)>[]) {
          expect(s.texture, isNotNull);
          expect(s.texture!.width, m.pageSize);
          if (s.name == 'monster_clear') clear += count;
        }
        n.children.forEach(walk);
      }

      walk(g.node);
      expect(tris, m.triangles);
      expect(
        clear,
        m.pieces
            .where((p) => p.clear)
            .fold<int>(0, (n, p) => n + p.mesh.triangleCount),
      );
      expect(MonsterDesign.fromJson(monsterGlbDesign(glb)!), m.design);
    });
  }
}
