// The light a game puts on what it adds to an outdoor area (cars, people,
// items), read back from the exported files: every ready-made area's own
// file and, at each time of day, the look and that time's file agree; it
// follows the light the area is baked with.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

int _hex(Object? c) => int.parse((c! as String).substring(1), radix: 16);

/// What `multiply` must be, from a file's own `ambient` and `sun` and the
/// day's.
List<int> _want(Map look, Map day) => [
  for (final s in [16, 8, 0])
    () {
      double at(Map l) =>
          (_hex(l['ambient']) >> s & 255) + (_hex(l['sun']) >> s & 255) / 2;
      return (at(look) / at(day) * 255).round().clamp(0, 255);
    }(),
];

void _check(Map light, Map day, Map sky, String why) {
  final on = light['onThings'] as Map;
  final mul = _hex(on['multiply']), tint = _hex(on['tint']);
  final want = _want(light, day);
  final strength = on['strength'] as num;
  for (final (i, s) in [16, 8, 0].indexed) {
    expect(mul >> s & 255, want[i], reason: '$why $s');
    expect((tint >> s & 255) * strength, closeTo(want[i], 1), reason: why);
  }
  expect([
    for (final s in [16, 8, 0]) tint >> s & 255,
  ], contains(255));
  // It comes from the sun or the moon in the file's own sky, down.
  final from = sky[on['from']] as Map;
  expect(from['colour'], isNot('#000000'), reason: why);
  expect((on['turn'], on['height']), (from['turn'], from['height']));
  final d = (on['direction'] as List).cast<num>();
  final e = (on['height'] as num) * math.pi / 180;
  final a = (on['turn'] as num) * math.pi / 180;
  expect(d[1], lessThan(0), reason: why);
  expect(d[0], closeTo(-math.sin(a) * math.cos(e), 1e-3), reason: why);
  expect(d[1], closeTo(-math.sin(e), 1e-3), reason: why);
  expect(d[2], closeTo(math.cos(a) * math.cos(e), 1e-3), reason: why);
  expect(on['colour'], light['sun'], reason: why);
}

void main() {
  test('every outdoor area says what light its added things take', () {
    var areas = 0;
    for (final base in roomSamples.where((d) => d.outdoor)) {
      areas++;
      final d = withTimeOfDay(base, DayTime.dusk);
      final x = glbJson(exportRoomGlb(d))['extras'] as Map;
      final sky = x['skyThings'] as Map;
      final looks = ((x['timeOfDay'] as Map)['looks'] as List).cast<Map>();
      final day = looks.firstWhere((l) => l['name'] == 'day');
      final by = <String, num>{};
      for (final l in looks) {
        final name = l['name'] as String;
        _check(l, day, (sky['times'] as Map)[name] as Map, '${d.name} $name');
        final on = l['onThings'] as Map;
        by[name] = on['strength'] as num;
        expect(on['from'], name == 'night' ? 'moon' : 'sun', reason: name);
      }
      expect(day['onThings']['multiply'], '#FFFFFF');
      expect(by['dusk'], lessThan(by['day']!));
      expect(by['night'], lessThan(by['dusk']!));
      // This file's own light is its time's.
      expect(
        (x['light'] as Map)['onThings'],
        looks.firstWhere((l) => l['name'] == 'dusk')['onThings'],
      );
      // An area with no time set says it too.
      final plain =
          glbJson(exportRoomGlb(base.copyWith(time: () => null)))['extras']
              as Map;
      _check(
        plain['light'] as Map,
        day,
        (plain['skyThings'] as Map)['now'] as Map,
        '${d.name} no time',
      );
    }
    expect(areas, greaterThan(5));
  }, timeout: const Timeout.factor(20));

  test('it follows the light: a snowy night is lighter, a room has none', () {
    const d = RoomDesign(
      name: 'Yard',
      width: 40,
      depth: 40,
      outdoor: true,
      floor: 'phGrass',
    );
    final night = withTimeOfDay(d, DayTime.night);
    num strength(RoomDesign d) =>
        ((((glbJson(exportRoomGlb(d))['extras'] as Map)['light']
                    as Map)['onThings'])
                as Map)['strength']
            as num;
    expect(
      strength(night.copyWith(snow: 1)),
      greaterThan(strength(night) + 0.05),
    );
    const room = RoomDesign(name: 'In', width: 10, depth: 10);
    expect(
      (glbJson(exportRoomGlb(room))['extras'] as Map).containsKey('light'),
      isFalse,
    );
  });
}
