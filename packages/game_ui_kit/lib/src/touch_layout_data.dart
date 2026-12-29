// Made by tool/touch_layout.dart: where each racing HUD style has room
// for thumbs. Do not edit by hand.

/// [moved]: lines of the style's layout (by index) that would lie under a
/// thumb: anchor, offset (dots of its designHeight) and scale instead.
/// [places]: anchor and offset (points) of the small buttons.
typedef TouchRoom = ({
  Map<int, (String, num, num, double)> moved,
  Map<String, (String, num, num)> places,
});

const touchRoomOf = <String, TouchRoom>{
  'sim': (
    moved: {
      7: ('bottom', -24.7, -71.0, 0.721), // tacho
      8: ('bottom', -69.4, -14.8, 0.721), // speed_digital
      9: ('bottom', 7.0, -14.8, 1.009), // gear
      10: ('bottom', -240.9, -27.7, 0.721), // fuel
      11: ('bottom', 205.9, -27.7, 0.721), // boost
    },
    places: {
      'touch_pause': ('topRight', -128, 11),
      'touch_reset': ('topRight', -101, 104),
    },
  ),
  'dash': (
    moved: {
      0: ('bottom', -172.7, -14.8, 0.96), // speedo
      1: ('bottom', 172.7, -14.8, 0.96), // tacho
      2: ('bottom', 0.0, -154.9, 0.96), // speed_digital
      3: ('bottom', 0.0, -103.0, 0.96), // gear
      4: ('bottom', 0.0, -60.8, 0.96), // fuel
      5: ('bottom', 0.0, -28.2, 0.96), // temp
    },
    places: {
      'touch_pause': ('topRight', -122, 11),
      'touch_reset': ('topRight', -158, 98),
    },
  ),
  'neon': (
    moved: {
      4: ('bottom', -179.0, -14.8, 0.751), // map_tilted
      5: ('bottom', 186.5, -14.8, 0.751), // tacho
      6: ('bottom', 25.8, -32.8, 0.751), // speed_digital
      7: ('bottom', 1.9, -238.9, 1.0), // boost
    },
    places: {
      'touch_pause': ('topRight', -89, 11),
      'touch_reset': ('topRight', -17, 98),
    },
  ),
  'glass': (
    moved: {
      7: ('bottom', -262.0, -29.6, 0.743), // gear
      8: ('bottom', -170.3, -29.6, 0.743), // speed_digital
      9: ('bottom', -147.6, -14.8, 0.743), // rev_lights
      11: ('bottom', 40.8, -14.8, 0.743), // boost
      10: ('bottom', 214.5, -14.8, 0.743), // map_outline
      5: ('topRight', -30.3, 197.5, 1.0), // objective
      6: ('topRight', -30.3, 239.5, 1.0), // objective
    },
    places: {
      'touch_pause': ('topRight', -17, 11),
      'touch_reset': ('topRight', -68, 56),
    },
  ),
  'minimal': (
    moved: {
      4: ('bottom', 62.0, -22.8, 1.0), // tacho
      5: ('bottom', -75.0, -40.8, 1.0), // speed_digital
      6: ('bottom', 62.6, -14.8, 0.6), // boost
    },
    places: {
      'touch_pause': ('topRight', -17, 47),
      'touch_reset': ('topRight', -17, 98),
    },
  ),
  'arcade': (
    moved: {
      8: ('bottom', -109.4, -14.8, 1.4), // gear
      7: ('bottom', 104.0, -14.8, 1.0), // map_flat
    },
    places: {
      'touch_pause': ('topRight', -170, 11),
      'touch_reset': ('topRight', -170, 98),
    },
  ),
  'retro': (
    moved: {
      5: ('bottom', 45, -5, 1.0), // tacho
      6: ('bottom', -28, -6, 1.0), // speed_digital
      7: ('bottom', -27, -38, 1.0), // boost
      4: ('topLeft', 7, 82, 1.0), // map_flat
    },
    places: {
      'touch_pause': ('topRight', -230, 11),
      'touch_reset': ('topRight', -158, 98),
    },
  ),
  'tv': (
    moved: {
      7: ('bottom', 34.2, -70.8, 1.3), // rev_lights
      8: ('bottom', -145.8, -14.8, 1.0), // position
      9: ('bottom', -25.8, -22.8, 1.0), // gear
      10: ('bottom', 124.2, -14.8, 1.0), // speed_digital
    },
    places: {
      'touch_pause': ('topRight', -17, 86),
      'touch_reset': ('topRight', -68, 98),
    },
  ),
  'sport': (
    moved: {
      7: ('bottom', -135.4, -14.8, 1.231), // boost
      8: ('bottom', 163.3, -14.8, 0.568), // map_line
      9: ('bottom', 216.9, -58.3, 0.947), // stat
    },
    places: {
      'touch_pause': ('topRight', -143, 50),
      'touch_reset': ('topRight', -143, 101),
    },
  ),
  'lcd': (
    moved: {
      5: ('bottom', 0.0, -98.8, 1.0), // tacho
      6: ('bottom', 11.0, -14.8, 1.0), // speed_digital
      7: ('bottom', 128.5, -14.8, 1.0), // gear
      8: ('bottom', 34.0, -182.8, 1.0), // boost
    },
    places: {
      'touch_pause': ('topRight', -122, 11),
      'touch_reset': ('topRight', -17, 104),
    },
  ),
};
