/// An outdoor area's sky beyond one colour ([SkyFade]): the design's
/// `sky` overhead fading to a [SkyFade.horizon] colour, and maybe a glow
/// (a sun low in a late sky) at a place round the horizon. Saved in the
/// design (`skyFade`), set on a scene by [roomSkyOn] (the Room Creator,
/// its walk, the review sheets), and in the .glb's extras (`skyFade`) for
/// a game to draw the same sky.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'design.dart';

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
      glowTurn: ((j['glowTurn'] as num?)?.toDouble() ?? 0) % 360,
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

/// `#AARRGGBB`.
String _hex8(int c) => '#${c.toRadixString(16).padLeft(8, '0').toUpperCase()}';

/// [scene]'s sky and fog colour as [d] has them outdoors: its top colour,
/// the fade and glow if it has them (the fog the horizon's colour).
void roomSkyOn(Scene scene, RoomDesign d) {
  final f = d.skyFade;
  scene
    ..sky = d.sky
    ..skyHorizon = f?.horizon
    ..skyGlow = f?.glow
    ..skyGlowDirection = f?.glow == null ? null : f!.glowDirection
    ..skyFadeAngle = f == null ? null : skyFadeHeight
    ..fogColor = f?.horizon ?? d.sky;
}
