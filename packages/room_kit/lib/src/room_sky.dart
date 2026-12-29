/// An outdoor area's sky beyond one colour ([SkyFade]): the design's
/// `sky` overhead fading to a [SkyFade.horizon] colour, and maybe a glow
/// (a sun low in a late sky) at a place round the horizon. Saved in the
/// design (`skyFade`), set on a scene by [roomSkyOn] (the Room Creator,
/// its walk, the review sheets), and in the .glb's extras (`skyFade`) for
/// a game to draw the same sky.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'build.dart' show roomAmbient, roomSunColour;
import 'design.dart';
import 'read.dart';

/// How far over the horizon a sky's glow sits (degrees).
const skyGlowHeight = 8.0;

/// How high the fade to the horizon colour reaches (degrees): from there
/// up the sky is its top colour (the fade quickest near the horizon), so
/// even a game camera tilted down sees the top colour over the land.
const skyFadeHeight = 18.0;

/// A sky's fade: the colour at the [horizon] (the far ground's fog takes
/// it too), and a [glow] (its alpha how strong; null: none) [glowTurn]
/// degrees round from the back of the area (-z), clockwise from above.
class SkyFade {
  const SkyFade(this.horizon, {this.glow, this.glowTurn = 0});
  final int horizon;
  final int? glow;
  final double glowTurn;

  /// Toward the glow, in the area's space.
  Vector3 get glowDirection {
    final a = glowTurn * math.pi / 180, e = skyGlowHeight * math.pi / 180;
    return Vector3(
      math.sin(a) * math.cos(e),
      math.sin(e),
      -math.cos(a) * math.cos(e),
    );
  }

  Map<String, Object?> toJson() => {
    'horizon': colourHex(horizon),
    if (glow != null) ...{
      'glow': _hex8(glow!),
      'glowTurn': glowTurn,
      'glowHeight': skyGlowHeight,
    },
    'fadeHeight': skyFadeHeight,
  };

  static SkyFade? fromJson(Object? j) {
    if (j is! Map) return null;
    final horizon = colourFromHex(j['horizon']);
    if (horizon == null) return null;
    final g = j['glow'];
    final glow = g is String && g.length == 9 && g.startsWith('#')
        ? int.tryParse(g.substring(1), radix: 16)
        : null;
    return SkyFade(
      horizon,
      glow: glow,
      glowTurn: (numOf(j['glowTurn'])?.toDouble() ?? 0) % 360,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is SkyFade &&
      other.horizon == horizon &&
      other.glow == glow &&
      other.glowTurn == glowTurn;

  @override
  int get hashCode => Object.hash(horizon, glow, glowTurn);
}

/// The times of day an outdoor area can be set to (master list step
/// 10j4, part 2): each its sky (top, horizon, glow and the glow's side),
/// how much night it is, the tint its light takes, whether the lamps,
/// lit signs and shop fronts are on, and a suggested hour on a game's
/// clock (the game runs the clock: the hours only order the looks).
/// [withTimeOfDay] (time_of_day.dart) sets an area to one; the export
/// carries all four for a game to blend between.
enum DayTime {
  dawn(
    'Dawn',
    hour: 6,
    sky: 0xFF6C78B0,
    horizon: 0xFFF0A890,
    glow: 0xCCFFC898,
    glowTurn: 90,
    darkness: 0.45,
    tint: 0xFFD8A0B8,
    lightsOn: true,
    lightsEitherWay: true,
  ),
  day(
    'Day',
    hour: 12,
    sky: RoomDesign.defaultSky,
    horizon: 0xFFE4E0D8,
    darkness: 0,
    tint: 0xFFFFFFFF,
    lightsOn: false,
  ),
  dusk(
    'Dusk',
    hour: 18.5,
    sky: 0xFF8C5CA8,
    horizon: 0xFFF2C47C,
    glow: 0xFFFF9C6C,
    glowTurn: 270,
    darkness: 0.55,
    tint: 0xFFF0946C,
    lightsOn: true,
  ),
  night(
    'Night',
    hour: 22,
    sky: 0xFF1E2448,
    horizon: 0xFF2A2440,
    darkness: 1,
    tint: 0xFF7484C8,
    lightsOn: true,
  );

  const DayTime(
    this.label, {
    required this.hour,
    required this.sky,
    required this.horizon,
    this.glow,
    this.glowTurn = 0,
    required this.darkness,
    required this.tint,
    required this.lightsOn,
    this.lightsEitherWay = false,
  });
  final String label;
  final double hour;
  final int sky, horizon;
  final int? glow;
  final double glowTurn;

  /// How much night it is (0 day, 1 night): how far the light falls and
  /// how strongly the lights' pools are baked in.
  final double darkness;

  /// The colour the light turns toward as it falls (pink at dawn, orange
  /// at dusk, blue at night).
  final int tint;

  /// Whether the lamps, lit signs and shop fronts are on.
  final bool lightsOn;

  /// Whether the lights being on or off is the game's choice (dawn: some
  /// towns leave the lamps on till sunrise, some not): its export comes
  /// both ways, a file of its own with them off beside the one with them
  /// on ([lightsOn]).
  final bool lightsEitherWay;

  /// Its sky's fade (the horizon, and the glow if it has one).
  SkyFade get fade => SkyFade(horizon, glow: glow, glowTurn: glowTurn);
}

/// `#AARRGGBB`.
String _hex8(int c) => '#${c.toRadixString(16).padLeft(8, '0').toUpperCase()}';

/// The light outdoors under [d]'s sky, (ambient, sun): a day sky keeps
/// the rooms' own light; a darker one (dusk, night) dims both and turns
/// them cooler, the sun most, so lit windows and lamps glow against it.
/// Indoors: the rooms' own light.
/// How much night it is outdoors under [d]'s sky (0 day, to 1 under a
/// night sky; 0 indoors), as [outdoorLight] dims the sun by it: how
/// strongly the export bakes its lights' pools in (glb_export.dart).
double outdoorNight(RoomDesign d) {
  if (!d.outdoor) return 0;
  // (Set to a time of day: its own.)
  if (d.time case final t?) return t.darkness;
  int luma(int c) =>
      ((c >> 16 & 255) * 3 + (c >> 8 & 255) * 6 + (c & 255)) ~/ 10;
  final h = d.skyFade?.horizon ?? d.sky;
  final lit = (luma(d.sky) * 0.7 + luma(h) * 0.3) / luma(RoomDesign.defaultSky);
  final day = ((lit - 0.3) / 0.45).clamp(0.0, 1.0);
  return day >= 0.98 ? 0 : 1 - day;
}

(int, int) outdoorLight(RoomDesign d) {
  if (!d.outdoor) {
    // (A room with less light of its own: [RoomLamps.daylight].)
    final k = d.lamps.daylight;
    if (k == 1) return (roomAmbient, roomSunColour);
    int dim(int c) {
      int ch(int sh) => ((c >> sh & 255) * k).round();
      return 0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0);
    }

    return (dim(roomAmbient), dim(roomSunColour));
  }
  int luma(int c) =>
      ((c >> 16 & 255) * 3 + (c >> 8 & 255) * 6 + (c & 255)) ~/ 10;
  // (The sky's top counts most, its horizon a little: a dusk glow low
  // in the sky does not light the town.)
  final h = d.skyFade?.horizon ?? d.sky;
  final lit = (luma(d.sky) * 0.7 + luma(h) * 0.3) / luma(RoomDesign.defaultSky);
  // (A deep blue day sky is still day: only well below it does the light
  // fall, to none under a night sky.)
  // (Set to a time of day: its own night and the tint its light takes;
  // none: from the sky, the light turning blue as it falls.)
  final t = d.time;
  final day = t != null ? 1 - t.darkness : ((lit - 0.3) / 0.45).clamp(0.0, 1.0);
  if (day >= 0.98) return (roomAmbient, roomSunColour);
  int shade(int c, double k, int cool, double toward) {
    int ch(int sh) {
      final v = (c >> sh & 255) * k;
      return (v + ((cool >> sh & 255) * k - v) * toward).round().clamp(0, 255);
    }

    return 0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0);
  }

  final night = 1 - day;
  // (Snow on the ground throws the moon's light back up: a snowy night
  // stays light, a cool blue-white, the lit windows warm against it. No
  // snow: as it always was.)
  final glow = night * (d.snowy ? d.snow.clamp(0.0, 1.0) : 0.0);
  return (
    shade(
      roomAmbient,
      0.34 + 0.66 * day + 0.35 * glow,
      t?.tint ?? 0xFF7484C8,
      night * 0.55 - 0.15 * glow,
    ),
    shade(
      roomSunColour,
      0.1 + 0.9 * math.pow(day, 1.6) + 0.25 * glow,
      t == null || t == DayTime.night ? 0xFF8C98D8 : t.tint,
      night * 0.6,
    ),
  );
}

/// [scene]'s sky and fog colour as [d] has them outdoors: its top colour,
/// the fade and glow if it has them (the fog the horizon's colour), and
/// its light ([outdoorLight]: dimmer and cooler under a dark sky).
void roomSkyOn(Scene scene, RoomDesign d) {
  final f = d.skyFade;
  final (ambient, sun) = outdoorLight(d);
  scene
    ..ambient = ambient
    ..sunColor = sun
    ..sky = d.sky
    ..skyHorizon = f?.horizon
    ..skyGlow = f?.glow
    ..skyGlowDirection = f?.glow == null ? null : f!.glowDirection
    ..skyFadeAngle = f == null ? null : skyFadeHeight
    ..fogColor = f?.horizon ?? d.sky;
}
