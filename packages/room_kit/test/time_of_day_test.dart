// Times of day (master list step 10j4, part 2; room_sky.dart's DayTime,
// time_of_day.dart): an outdoor area set to dawn, day, dusk or night
// (its sky, its light, its lamps and lit fronts on from dusk to dawn),
// and what a game needs to blend between them, read back from the .glb
// and the files beside it.
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'road_town_test.dart' show glbBin, glbFloats, glbUshorts;

List<Map> _nodes(Map j) => (j['nodes']! as List).cast<Map>();

/// A town street with lamps along it and a shop beside it.
RoomDesign _town() {
  const d = RoomDesign(
    name: 'Times',
    width: 160,
    depth: 120,
    floor: 'phGrass',
    outdoor: true,
  );
  final r = repairRoom(
    d.copyWith(
      terrain: () => RoomTerrain.flat(d),
      streets: [
        const RoomStreet(
          id: 's',
          points: [(0, 60), (159, 60)],
          walk: 3,
        ).withLanes(forward: 1, backward: 1, lane: 3.5),
      ],
      buildings: const [
        AreaBuilding(
          id: 'b',
          x: 60,
          z: 20,
          width: 20,
          depth: 18,
          ground: GroundFloor.shop,
          paving: 3,
        ),
      ],
    ),
  );
  return lineStreet(r, 's', 'sfLampTall', gap: 20).$1;
}

double _luma(int c) =>
    ((c >> 16 & 255) * 3 + (c >> 8 & 255) * 6 + (c & 255)) / 10;

/// Every mesh's positions and colours in a .glb, by node name.
Map<String, (List<double>, List<int>)> _meshes(Uint8List glb) {
  final j = glbJson(glb);
  final bin = glbBin(glb);
  final out = <String, (List<double>, List<int>)>{};
  for (final n in _nodes(j)) {
    if (n['mesh'] case final int m) {
      final prim = ((j['meshes'] as List)[m] as Map)['primitives'] as List;
      final at = (prim.first as Map)['attributes'] as Map;
      out['${n['name']}'] = (
        glbFloats(j, bin, at['POSITION'] as int),
        at['COLOR_0'] == null
            ? const <int>[]
            : glbUshorts(j, bin, at['COLOR_0'] as int),
      );
    }
  }
  return out;
}

void main() {
  test('a time of day: saved, outdoors only, its sky, light and lamps', () {
    final d = _town();
    final lamps = [
      for (final o in d.objects)
        if (o.type == 'sfLampTall') o,
    ];
    expect(lamps, isNotEmpty);
    for (final t in DayTime.values) {
      final at = withTimeOfDay(d, t);
      expect(at.time, t);
      expect(at.sky, t.sky);
      expect(at.skyFade?.horizon, t.horizon);
      expect(RoomDesign.fromJson(at.toJson()), at);
      expect(outdoorNight(at), t.darkness);
      // The lamps and the shop's windows on from dusk to dawn.
      for (final o in at.objects.where((o) => o.type == 'sfLampTall')) {
        expect(o.flag('on'), t.lightsOn, reason: '$t ${o.id}');
      }
      expect(at.buildings.single.lit, t.lightsOn);
    }
    expect(DayTime.values.map((t) => t.hour), orderedEquals([6, 12, 18.5, 22]));
    // Indoors: nothing changes.
    const indoor = RoomDesign(name: 'In', width: 10, depth: 10);
    expect(withTimeOfDay(indoor, DayTime.night), indoor);
    // Darker toward night; dusk warmer than night, night bluer.
    final light = {
      for (final t in DayTime.values) t: outdoorLight(withTimeOfDay(d, t)),
    };
    expect(light[DayTime.day], outdoorLight(d));
    expect(
      _luma(light[DayTime.dusk]!.$1),
      lessThan(_luma(light[DayTime.day]!.$1)),
    );
    expect(
      _luma(light[DayTime.night]!.$1),
      lessThan(_luma(light[DayTime.dusk]!.$1)),
    );
    int red(int c) => c >> 16 & 255;
    int blue(int c) => c & 255;
    final dusk = light[DayTime.dusk]!.$2, night = light[DayTime.night]!.$2;
    expect(red(dusk) - blue(dusk), greaterThan(red(night) - blue(night)));
    // Picking no time leaves everything as chosen.
    expect(d.time, isNull);
    expect(d.toJson().containsKey('time'), isFalse);
  });

  test('the export: every time\'s look, and each time\'s file to blend', () {
    final d = withTimeOfDay(_town(), DayTime.dusk);
    final glb = exportRoomGlb(d);
    final j = glbJson(glb);
    final tod = (j['extras'] as Map)['timeOfDay'] as Map;
    expect(tod['now'], 'dusk');
    final looks = (tod['looks'] as List).cast<Map>();
    expect(looks.map((l) => l['name']), ['dawn', 'day', 'dusk', 'night']);
    for (final l in looks) {
      for (final k in ['sky', 'horizon', 'fog', 'ambient', 'sun']) {
        expect(l[k], matches(RegExp(r'^#[0-9A-F]{6}$')), reason: k);
      }
      expect(l['hour'], isA<num>());
      expect(l['night'], isA<num>());
      expect(l['lightsOn'], isA<bool>());
      expect(l['file'], l['name'] == 'dusk' ? '' : '.${l['name']}.glb');
      // Dawn's lamps the game's choice: a file with them off too.
      expect(
        l['fileLightsOff'],
        l['name'] == 'dawn' ? '.dawn.lightsoff.glb' : isNull,
      );
    }
    expect(looks.firstWhere((l) => l['name'] == 'dusk')['glow'], isNotNull);
    final files = roomTimeOfDayFiles(d);
    expect(tod['lightsOn'], isTrue);
    expect(files.keys.toSet(), {
      '.dawn.glb',
      '.dawn.lightsoff.glb',
      '.day.glb',
      '.night.glb',
    });
    final here = _meshes(glb);
    for (final e in files.entries) {
      final other = glbJson(e.value);
      final ot = (other['extras'] as Map)['timeOfDay'] as Map;
      final t = ot['now'];
      final off = e.key.contains('lightsoff');
      expect(e.key, off ? '.$t.lightsoff.glb' : '.$t.glb');
      expect(ot['lightsOn'], !off && t != 'day', reason: e.key);
      // The same meshes, vertex for vertex: only their colours differ.
      final there = _meshes(e.value);
      expect(there.keys.toSet(), here.keys.toSet(), reason: e.key);
      var changed = 0;
      for (final name in here.keys) {
        expect(there[name]!.$1, here[name]!.$1, reason: '$name ${e.key}');
        expect(there[name]!.$2.length, here[name]!.$2.length);
        if ('${there[name]!.$2}' != '${here[name]!.$2}') changed++;
      }
      expect(changed, greaterThan(here.length ~/ 3), reason: e.key);
      // The lamps' pools baked in from dusk to dawn, none by day.
      final pools = (other['extras'] as Map)['lightPools'];
      expect(pools == null, t == 'day' || off, reason: e.key);
    }
    expect((j['extras'] as Map)['lightPools'], isNotNull);
    // The lamps' nodes say on or off in each file.
    bool lampOn(Map j) =>
        _nodes(j)
            .where((n) => '${n['name']}'.startsWith('obj_sfLampTall'))
            .every((n) => ((n['extras'] as Map)['flags'] as Map)['on'] == true);
    expect(lampOn(j), isTrue);
    expect(lampOn(glbJson(files['.day.glb']!)), isFalse);
    expect(lampOn(glbJson(files['.night.glb']!)), isTrue);
    expect(lampOn(glbJson(files['.dawn.glb']!)), isTrue);
    expect(lampOn(glbJson(files['.dawn.lightsoff.glb']!)), isFalse);
    // Exported at dawn with its lamps off: that file is this one, the lit
    // dawn beside it.
    final dawnOff = withTimeOfDay(_town(), DayTime.dawn, lightsOn: false);
    final looks2 =
        ((glbJson(exportRoomGlb(dawnOff))['extras'] as Map)['timeOfDay']
                as Map)['looks']
            as List;
    final dawn = (looks2.first as Map);
    expect((dawn['file'], dawn['fileLightsOff']), ('.dawn.glb', ''));
  });

  test('no time set: no time data, no other files', () {
    final d = _town();
    final j = glbJson(exportRoomGlb(d));
    expect((j['extras'] as Map).containsKey('timeOfDay'), isFalse);
    expect(roomTimeOfDayFiles(d), isEmpty);
  });
}
