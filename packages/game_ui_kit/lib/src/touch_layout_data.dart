// Made by tool/touch_layout.dart: where each racing HUD style has room
// for thumbs. Do not edit by hand.

/// Anchor, offset (dots of the style's designHeight) and scale.
typedef TouchPlace = (String, num, num, double);

/// [moved]: lines of the style's layout (by index) that go elsewhere while
/// the touch controls are shown. [narrow]: every line that fits a narrow
/// screen, and where. [places], [narrowPlaces]: anchor and offset (points)
/// of the small buttons.
typedef TouchRoom = ({
  Map<int, TouchPlace> moved,
  Map<int, TouchPlace> narrow,
  Map<String, (String, num, num)> places,
  Map<String, (String, num, num)> narrowPlaces,
});

const touchRoomOf = <String, TouchRoom>{
  'sim': (
    moved: {
      7: ('top', -188.5, 273.2, 1.0), // tacho
      8: ('top', 61.5, 260.2, 1.0), // speed_digital
      9: ('top', 173.5, 263.2, 1.0), // gear
      10: ('topLeft', 440.1, 234.2, 1.0), // fuel
      11: ('topRight', -358.5, 225.2, 1.0), // boost
    },
    narrow: {
      0: ('topLeft', 25.8, 177.2, 0.92), // position
      1: ('topLeft', 125.1, 20.2, 0.92), // lap
      2: ('topLeft', 31.4, 260.0, 0.92), // leaderboard_row
      3: ('top', 0.0, 14.7, 0.92), // time
      4: ('top', 0.0, 64.4, 0.552), // time
      5: ('topRight', -164.5, 180.9, 0.828), // map_outline
      6: ('topRight', -62.8, 118.2, 0.644), // stat
      7: ('topLeft', 29.5, 125.4, 0.92), // tacho
      8: ('top', -3.1, 113.4, 0.92), // speed_digital
      9: ('top', 99.9, 116.2, 0.92), // gear
      10: ('topLeft', 43.8, 89.5, 0.92), // fuel
      11: ('topRight', -88.2, 81.2, 0.92), // boost
    },
    places: {
      'touch_pause': ('topRight', -126.0, 12.0),
      'touch_reset': ('topRight', -98.0, 100.0),
      'touch_change_car': ('topRight', -150.0, 70.0),
    },
    narrowPlaces: {
      'touch_pause': ('topRight', -8.8, 8.0),
      'touch_reset': ('topRight', -19.6, 90.0),
      'touch_change_car': ('topRight', -47.6, 2.0),
    },
  ),
  'dash': (
    moved: {
      0: ('topLeft', 188.3, 236.3, 1.0), // speedo
      1: ('topRight', -313.2, 81.2, 1.0), // tacho
    },
    narrow: {
      0: ('bottomLeft', 11.1, -177.1, 0.76), // speedo
      1: ('topLeft', 147.7, 158.8, 0.76), // tacho
      2: ('top', -22.6, 129.2, 0.76), // speed_digital
      3: ('top', 54.9, 129.2, 0.76), // gear
      4: ('topLeft', 22.8, 162.6, 0.76), // fuel
      5: ('topLeft', 22.8, 190.0, 0.76), // temp
      6: ('topLeft', 22.8, 19.8, 0.76), // position
      7: ('topLeft', 98.8, 19.8, 0.76), // lap
      8: ('topLeft', 22.8, 76.0, 0.76), // time
      9: ('topLeft', 22.8, 114.0, 0.76), // time
      10: ('topRight', -89.1, 18.5, 0.76), // map_flat
      11: ('topRight', -92.1, 165.9, 0.76), // boost
    },
    places: {
      'touch_pause': ('topRight', -118.0, 12.0),
      'touch_reset': ('topRight', -118.0, 66.0),
      'touch_change_car': ('top', 90.0, 48.0),
    },
    narrowPlaces: {
      'touch_pause': ('topRight', -8.8, 8.0),
      'touch_reset': ('topRight', -7.6, 90.0),
      'touch_change_car': ('topRight', -5.6, 48.0),
    },
  ),
  'neon': (
    moved: {
      4: ('topLeft', 251.1, 18.5, 1.0), // map_tilted
      5: ('topLeft', 295.4, 203.1, 1.0), // tacho
      6: ('topRight', -271.4, 232.6, 1.0), // speed_digital
    },
    narrow: {
      0: ('topLeft', 13.7, 9.1, 0.76), // lap
      1: ('topRight', -88.0, 7.4, 0.76), // position
      2: ('topLeft', 15.2, 91.2, 0.76), // leaderboard_row
      3: ('top', 0.0, 7.6, 0.76), // time
      4: ('topLeft', 11.1, 358.2, 0.76), // map_tilted
      5: ('topRight', -162.1, 136.6, 0.76), // tacho
      6: ('top', -15.8, 258.2, 0.76), // speed_digital
      7: ('bottomLeft', 36.9, -174.4, 0.76), // boost
    },
    places: {
      'touch_pause': ('topRight', -86.0, 12.0),
      'touch_reset': ('topRight', -14.0, 86.0),
      'touch_change_car': ('topRight', -66.0, 86.0),
    },
    narrowPlaces: {
      'touch_pause': ('topRight', -8.8, 8.0),
      'touch_reset': ('topRight', -19.6, 90.0),
      'touch_change_car': ('topRight', -5.6, 48.0),
    },
  ),
  'glass': (
    moved: {
      5: ('topRight', -118.9, 22.2, 1.0), // objective
      6: ('topRight', -118.9, 64.2, 1.0), // objective
      7: ('bottomLeft', 29.5, -255.2, 1.0), // gear
      8: ('topLeft', 95.5, 398.8, 1.0), // speed_digital
      9: ('bottomLeft', 99.5, -235.2, 1.0), // rev_lights
      10: ('topRight', -28.3, 110.8, 1.0), // map_outline
    },
    narrow: {
      0: ('topLeft', 25.8, 14.8, 0.92), // position
      1: ('top', 0.0, 31.3, 0.92), // progress
      2: ('top', -101.2, 57.0, 0.736), // lap
      3: ('top', 92.0, 57.0, 0.736), // time
      4: ('topLeft', 7.4, 180.9, 0.92), // leaderboard_row
      5: ('topLeft', 3.7, 350.8, 0.92), // objective
      6: ('topLeft', 3.7, 389.4, 0.92), // objective
      7: ('topLeft', 25.8, 100.6, 0.92), // gear
      8: ('topLeft', 86.6, 96.0, 0.92), // speed_digital
      9: ('topLeft', 90.2, 154.0, 0.92), // rev_lights
      10: ('topRight', -19.1, 92.3, 0.92), // map_outline
      11: ('bottomLeft', 25.8, -177.3, 0.92), // boost
    },
    places: {
      'touch_pause': ('topRight', -16.0, 12.0),
      'touch_reset': ('topRight', -132.0, 86.0),
      'touch_change_car': ('topRight', -184.0, 86.0),
    },
    narrowPlaces: {
      'touch_pause': ('topRight', -8.8, 8.0),
      'touch_reset': ('topRight', -47.6, 8.0),
      'touch_change_car': ('topRight', -89.6, 8.0),
    },
  ),
  'minimal': (
    moved: {
      4: ('topRight', -119.1, 125.5, 1.0), // tacho
      5: ('topRight', -269.1, 205.5, 1.0), // speed_digital
      6: ('topRight', -123.1, 265.1, 0.6), // boost
    },
    narrow: {
      0: ('top', -1.7, 184.6, 1.288), // map_line
      1: ('topLeft', 33.1, 12.9, 0.92), // position
      2: ('topRight', -15.0, 88.6, 0.92), // lap
      3: ('top', -1.7, 212.2, 0.644), // time
      4: ('topRight', -89.5, 29.5, 0.92), // tacho
      5: ('topRight', -227.5, 103.1, 0.92), // speed_digital
      6: ('topRight', -93.1, 158.0, 0.552), // boost
    },
    places: {
      'touch_pause': ('topRight', -16.0, 42.0),
      'touch_reset': ('topRight', -12.0, 90.0),
      'touch_change_car': ('topRight', -64.0, 16.0),
    },
    narrowPlaces: {
      'touch_pause': ('topRight', -8.8, 8.0),
      'touch_reset': ('topRight', -5.6, 90.0),
      'touch_change_car': ('topRight', -87.6, 190.0),
    },
  ),
  'arcade': (
    moved: {
      7: ('topRight', -305.5, 125.5, 1.0), // map_flat
      8: ('bottomLeft', 14.8, -236.2, 1.4), // gear
    },
    narrow: {
      0: ('topRight', -164.1, 3.7, 0.88), // speedo
      1: ('top', 113.1, 214.9, 0.88), // time
      2: ('topLeft', 14.8, 7.4, 0.88), // position
      3: ('topLeft', 14.8, 81.3, 0.88), // lap
      4: ('topLeft', 14.8, 118.3, 0.88), // stat
      5: ('topLeft', 49.9, 184.6, 1.32), // boost
      6: ('topLeft', 40.6, 260.3, 1.144), // stat
      7: ('bottomLeft', 59.1, -174.9, 0.88), // map_flat
      8: ('topLeft', 188.3, 29.5, 1.232), // gear
    },
    places: {
      'touch_pause': ('topRight', -166.0, 12.0),
      'touch_reset': ('topRight', -214.0, 16.0),
      'touch_change_car': ('topRight', -232.0, 182.0),
    },
    narrowPlaces: {
      'touch_pause': ('topRight', -8.8, 8.0),
      'touch_reset': ('topRight', -19.6, 90.0),
      'touch_change_car': ('topRight', -19.6, 48.0),
    },
  ),
  'retro': (
    moved: {
      4: ('topLeft', 71, 15, 1.0), // map_flat
      5: ('topLeft', 123, 94, 1.0), // tacho
      6: ('topLeft', 33, 127, 1.0), // speed_digital
      7: ('topLeft', 39, 110, 1.0), // boost
    },
    narrow: {
      0: ('topLeft', 3, 3, 0.667), // position
      1: ('top', -33, 4, 0.667), // lap
      2: ('topLeft', 52, 18, 0.667), // time
      3: ('top', -28, 34, 0.667), // lap_row
      4: ('bottomLeft', 2, -59, 0.667), // map_flat
      5: ('topRight', -30, 14, 0.667), // tacho
      6: ('top', 37, 36, 0.667), // speed_digital
      7: ('top', 38, 24, 0.667), // boost
    },
    places: {
      'touch_pause': ('topRight', -226.0, 12.0),
      'touch_reset': ('topRight', -156.0, 88.0),
      'touch_change_car': ('topRight', -208.0, 88.0),
    },
    narrowPlaces: {
      'touch_pause': ('topRight', -8.8, 8.0),
      'touch_reset': ('topRight', -5.6, 90.0),
      'touch_change_car': ('topRight', -5.6, 48.0),
    },
  ),
  'tv': (
    moved: {
      7: ('topLeft', 417.2, 118.2, 1.0), // position
      8: ('top', -189.8, 124.2, 1.0), // gear
      9: ('top', 12.2, 129.9, 1.1), // rev_lights
      10: ('topRight', -472.4, 118.2, 1.0), // speed_digital
    },
    narrow: {
      0: ('topLeft', 33.2, 180.9, 0.92), // lap
      1: ('topLeft', 33.2, 215.9, 0.92), // leaderboard_row
      2: ('topRight', -87.6, 14.8, 0.92), // time
      3: ('topRight', -245.8, 49.7, 0.92), // sector
      4: ('topRight', -166.7, 49.7, 0.92), // sector
      5: ('topRight', -87.6, 49.7, 0.92), // sector
      6: ('topRight', -87.6, 73.6, 0.92), // time
      7: ('topLeft', 81.2, 121.8, 0.92), // position
      8: ('topLeft', 196.7, 127.4, 0.92), // gear
      9: ('top', 9.9, 132.6, 1.012), // rev_lights
      10: ('topRight', -134.5, 121.8, 0.92), // speed_digital
    },
    places: {
      'touch_pause': ('topRight', -16.0, 84.0),
      'touch_reset': ('topRight', -64.0, 86.0),
      'touch_change_car': ('topRight', -116.0, 86.0),
    },
    narrowPlaces: {
      'touch_pause': ('topRight', -8.8, 8.0),
      'touch_reset': ('topRight', -19.6, 90.0),
      'touch_change_car': ('topRight', -61.6, 98.0),
    },
  ),
  'sport': (
    moved: {
      7: ('bottomLeft', 14.8, -236.0, 1.3), // boost
      8: ('bottomRight', -16.8, -10.3, 0.6), // map_line
      9: ('bottomRight', -443.8, -69.2, 1.0), // stat
    },
    narrow: {
      0: ('topLeft', 0.0, 0.0, 0.92), // position
      1: ('topLeft', 88.3, 0.0, 0.92), // lap
      2: ('topLeft', 0.0, 71.8, 0.92), // time
      3: ('topLeft', 0.0, 125.1, 0.736), // time
      4: ('topLeft', 0.0, 169.3, 0.736), // time
      5: ('topRight', -87.0, 7.4, 0.92), // tacho
      6: ('top', 49.1, 18.4, 0.92), // speed_digital
      7: ('topLeft', 132.9, 129.2, 1.196), // boost
      8: ('topRight', -5.3, 232.6, 0.552), // map_line
      9: ('bottomLeft', 92.3, -177.4, 0.92), // stat
    },
    places: {
      'touch_pause': ('topRight', -140.0, 48.0),
      'touch_reset': ('topRight', -140.0, 96.0),
      'touch_change_car': ('topRight', -192.0, 86.0),
    },
    narrowPlaces: {
      'touch_pause': ('topRight', -8.8, 8.0),
      'touch_reset': ('topRight', -5.6, 84.0),
      'touch_change_car': ('top', 36.2, 56.0),
    },
  ),
  'lcd': (
    moved: {
      5: ('topRight', -235.5, 158.5, 1.0), // tacho
      6: ('topRight', -309.5, 258.5, 1.0), // speed_digital
      7: ('topRight', -235.5, 261.5, 1.0), // gear
      8: ('topRight', -235.5, 114.5, 1.0), // boost
    },
    narrow: {
      0: ('topLeft', 27.6, 23.9, 0.92), // position
      1: ('topLeft', 125.1, 23.9, 0.92), // lap
      2: ('topLeft', 27.6, 103.0, 0.92), // fuel
      3: ('topLeft', 27.6, 136.2, 0.92), // time
      4: ('top', -74.5, 18.5, 0.828), // map_outline
      5: ('top', 105.7, 191.9, 0.92), // tacho
      6: ('top', 115.8, 283.9, 0.92), // speed_digital
      7: ('topRight', -161.6, 286.6, 0.92), // gear
      8: ('topRight', -161.6, 151.4, 0.92), // boost
    },
    places: {
      'touch_pause': ('topRight', -120.0, 12.0),
      'touch_reset': ('topRight', -14.0, 100.0),
      'touch_change_car': ('topRight', -66.0, 100.0),
    },
    narrowPlaces: {
      'touch_pause': ('topRight', -8.8, 8.0),
      'touch_reset': ('topRight', -19.6, 90.0),
      'touch_change_car': ('topRight', -19.6, 48.0),
    },
  ),
};
