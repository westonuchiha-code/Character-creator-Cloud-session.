/// An outdoor area at a time of day (master list step 10j4, part 2):
/// [withTimeOfDay] sets its sky, its light and its lights (the lamps,
/// lit signs and shop fronts on at dawn, dusk and night, off by day);
/// [timeOfDayJson] is what a game needs to blend between the times (each
/// one's sky, fog, light and lights, and the files of each); the game
/// runs the clock.
library;

import 'build.dart' show thingLightJson;
import 'catalogue.dart';
import 'design.dart';

/// [d] at time [t] (outdoors; indoors as it is): its sky and fade, the
/// time, and every light ([RoomTags.light]: lamps, lanterns, signs that
/// light) switched on or off as [DayTime.lightsOn] says (a broken one
/// stays broken), and its buildings' windows lit or not; [lightsOn] in
/// place of the time's own ([DayTime.lightsEitherWay]: dawn's lamps off).
RoomDesign withTimeOfDay(RoomDesign d, DayTime t, {bool? lightsOn}) {
  if (!d.outdoor) return d;
  final on = lightsOn ?? t.lightsOn;
  return d.copyWith(
    sky: t.sky,
    skyFade: () => t.fade,
    time: () => t,
    objects: [
      for (final o in d.objects)
        if (roomObjectType(o.type)?.tags.light != null &&
            o.value != 'broken' &&
            o.state.containsKey('on'))
          o.withValue(on ? 'on' : 'off')
        else
          o,
    ],
    buildings: [for (final b in d.buildings) b.copyWith(lit: on)],
    // (Viaducts' lamps.)
    streets: d.streets.any((s) => s.viaduct != null)
        ? [
            for (final s in d.streets)
              s.viaduct == null
                  ? s
                  : s.copyWith(viaduct: () => s.viaduct!.copyWith(lit: on)),
          ]
        : null,
  );
}

/// The suffix of time [t]'s file beside an area's .glb
/// (`<name>.dusk.glb`).
/// [lightsOff]: the file of a time whose lights are the game's choice
/// ([DayTime.lightsEitherWay]) with them off (`<name>.dawn.lightsoff.glb`).
String timeOfDaySuffix(DayTime t, {bool lightsOff = false}) =>
    lightsOff ? '.${t.name}.lightsoff.glb' : '.${t.name}.glb';

/// Whether [d] has lights (its lights, its buildings' windows), and
/// whether they are on: any of them.
(bool, bool) _lights(RoomDesign d) {
  final lights = [
    for (final o in d.objects)
      if (roomObjectType(o.type)?.tags.light != null) o,
  ];
  final decks = [
    for (final s in d.streets)
      if (s.viaduct case final v?
          when v.lamps && s.pieces.any((p) => p.bridge && !p.tunnel))
        v,
  ];
  return (
    lights.isNotEmpty || d.buildings.isNotEmpty || decks.isNotEmpty,
    d.buildings.any((b) => b.lit) ||
        lights.any((o) => o.flag('on')) ||
        decks.any((v) => v.lit),
  );
}

/// The time-of-day data of [d] for its .glb's extras (null: no time set):
/// the time it was exported at, and every time's look in order of their
/// hours: the sky (top, horizon, glow and its side), the fog colour, the
/// light (ambient, sun colour, how much night), whether the lights are
/// on, and its file (the same meshes in each, so a game blends the baked
/// colours of two files vertex by vertex, and the sky, fog and light by
/// these numbers).
Map<String, Object?>? timeOfDayJson(RoomDesign d) {
  final now = d.time;
  if (now == null || !d.outdoor) return null;
  // (No lights at all: as its time has them, and no second file.)
  final (has, on) = _lights(d);
  final onNow = has ? on : now.lightsOn;
  return {
    'now': now.name,
    // (This file's lights: on or off.)
    'lightsOn': onNow,
    'looks': [
      for (final t in DayTime.values)
        () {
          final at = withTimeOfDay(d, t);
          final (ambient, sun) = outdoorLight(at);
          return {
            'name': t.name,
            'hour': t.hour,
            'sky': colourHex(t.sky),
            ...t.fade.toJson(),
            'fog': colourHex(t.horizon),
            'ambient': colourHex(ambient),
            'sun': colourHex(sun),
            // (What a game puts on the cars, people and items it adds.)
            'onThings': thingLightJson(at),
            'night': t.darkness,
            'lightsOn': t.lightsOn,
            // (The lights the game's choice: both files, on and off.)
            if (t.lightsEitherWay && has) 'lightsEitherWay': true,
            'file': t == now && onNow == t.lightsOn ? '' : timeOfDaySuffix(t),
            if (t.lightsEitherWay && has)
              'fileLightsOff': t == now && !onNow
                  ? ''
                  : timeOfDaySuffix(t, lightsOff: true),
          };
        }(),
    ],
  };
}
