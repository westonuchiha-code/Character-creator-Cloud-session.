import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';

void main() {
  final t = spiderType;

  test('the start and every preset are valid and complete', () {
    for (final d in [t.start, ...t.presets]) {
      final r = MonsterKit.repair(d);
      expect(MonsterKit.validate(r), isEmpty, reason: d.name);
      expect(r.parts.length, t.slots.length);
      expect(r.sizes.length, t.sliders.length);
      expect(r.colors.length, t.channels.length);
    }
    // Every preset is its own build.
    final builds = {
      for (final p in t.presets) jsonEncode(MonsterKit.repair(p).parts),
    };
    expect(builds.length, t.presets.length);
  });

  test('design JSON round trip', () {
    for (final d in [t.start, ...t.presets]) {
      final r = MonsterKit.repair(d);
      final back = MonsterDesign.fromJson(jsonDecode(jsonEncode(r.toJson())));
      expect(back, r);
      expect(r.toJson()['kind'], 'monster');
      expect(r.toJson()['version'], MonsterDesign.version);
    }
    expect(
      MonsterDesign.fromJson({'kind': 'character', 'type': 'spider'}),
      isNull,
    );
    expect(MonsterDesign.fromJson('nope'), isNull);
    // Odd values are dropped on reading, not trusted.
    final odd = MonsterDesign.fromJson({
      'type': 'spider',
      'parts': {'eyes': 3},
      'sizes': {'size': 'big'},
    })!;
    expect(odd.parts, isEmpty);
    expect(odd.sizes, isEmpty);
  });

  test('validate names what is wrong; repair fixes it', () {
    final bad = t.start.copyWith(
      parts: {...t.start.parts, 'eyes': 'nine', 'wings': 'bat'},
      sizes: {'size': 99, 'tail': 1},
      colors: {'abdomen': 0x00FF0000, 'glow': 0xFF000000},
    );
    final why = MonsterKit.validate(bad);
    expect(why.length, 6, reason: why.join('\n'));
    final fixed = MonsterKit.repair(bad);
    expect(MonsterKit.validate(fixed), isEmpty);
    expect(fixed.parts['eyes'], 'orb');
    expect(fixed.sizes['size'], t.slider('size')!.max);
    expect(
      MonsterKit.validate(const MonsterDesign(type: 'dragon')),
      isNotEmpty,
    );
    expect(
      MonsterKit.repair(const MonsterDesign(type: 'dragon')).type,
      'spider',
    );
  });

  test('fit rules: a fan needs an abdomen, feelers need six legs', () {
    final fan = t.start.copyWith(
      parts: {...t.start.parts, 'abdomen': 'tiny', 'fan': 'fan'},
    );
    expect(MonsterKit.validate(fan), isNotEmpty);
    expect(MonsterKit.repair(fan).parts['fan'], 'none');
    final feel = t.start.copyWith(
      parts: {...t.start.parts, 'legCount': '4', 'frontLegs': 'feelers'},
    );
    expect(MonsterKit.validate(feel), isNotEmpty);
    expect(MonsterKit.repair(feel).parts['frontLegs'], 'same');
  });

  test('shuffle is repeatable, valid, and varied', () {
    final seen = <String>{};
    for (var i = 0; i < 200; i++) {
      final a = MonsterKit.shuffle(t.start, null, i);
      expect(MonsterKit.shuffle(t.start, null, i), a);
      expect(MonsterKit.validate(a), isEmpty);
      seen.add(jsonEncode(a.parts));
    }
    expect(seen.length, greaterThan(190));
    // One area: the rest stays.
    final legs = MonsterKit.shuffle(t.start, 'legs', 7);
    for (final s in t.slots.where((s) => s.area != 'legs')) {
      expect(legs.parts[s.id], MonsterKit.repair(t.start).parts[s.id]);
    }
  });

  test('colourways set every colour and are all different', () {
    expect(t.colorways.length, greaterThanOrEqualTo(16));
    final keys = {for (final c in t.channels) c.id};
    final seen = <String>{};
    for (final w in t.colorways) {
      expect(w.colors.keys.toSet(), keys, reason: w.label);
      expect(seen.add(jsonEncode(w.colors)), isTrue, reason: w.label);
    }
    // Clear (see-through) legs are offered.
    expect(
      t.colorways.where((w) => w.parts['legFinish'] == 'glass'),
      isNotEmpty,
    );
  });

  test('how many builds there are', () {
    var n = 1;
    for (final s in t.slots) {
      n *= s.options.length;
    }
    // (Before sizes and colours.)
    expect(n, greaterThan(1000000));
  });
}
