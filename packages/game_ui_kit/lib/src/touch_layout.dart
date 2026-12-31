// Where the touch controls sit on a phone, in every style's layout, and
// where the style's other pieces go so that no thumb covers them.
import 'hud_smooth.dart';
import 'racing_hud.dart' show hudPad;
import 'racing_styles.dart';
import 'touch_controls.dart';
import 'touch_layout_data.dart';

/// The narrow screen the second set of places was worked out for, points:
/// a handheld or a tablet, about as wide as high. They hold for anything
/// between this and [touchScreenWide].
const touchNarrowWide = 450;

/// Where a car seen from behind is on the screen: from the middle to each
/// side, its top and its foot, points. Nothing but a control goes there.
const touchCar = (halfWide: 95, top: 190, foot: 342);

/// The screen the places were worked out for, points (a phone held
/// sideways; a wider one only leaves more road in the middle).
const touchScreenWide = 844;

/// Where the controls lie: the corner they keep to and how far from it,
/// points. (Pause and back on the road find room beside each style's own
/// pieces: touch_layout_data.dart.)
const touchPlaces = <String, (String, num, num)>{
  'touch_steer': ('bottomLeft', 20, -20),
  'touch_steer_knob': ('bottomLeft', 110, -44),
  'touch_gas': ('bottomRight', -24, -20),
  'touch_brake': ('bottomRight', -148, -20),
  'touch_drift': ('bottomRight', -36, -144),
  'touch_boost': ('bottomRight', -140, -120),
  'touch_stick': ('bottomLeft', 24, -24),
  'touch_stick_knob': ('bottomLeft', 60, -60),
  'touch_jump': ('bottomRight', -24, -24),
  'touch_attack': ('bottomRight', -124, -20),
  'touch_use': ('bottomRight', -32, -124),
  'touch_talk': ('bottomRight', -108, -120),
  'touch_button_big': ('bottomRight', -224, -20),
  'touch_button_small': ('bottomRight', -184, -120),
  'touch_shoot': ('bottomRight', -320, -20),
  'touch_guard': ('bottomRight', -260, -120),
  'touch_aim': ('bottomRight', -336, -120),
  'touch_cast': ('bottomRight', -108, -192),
  'touch_throw': ('bottomRight', -204, -196),
  'touch_dodge': ('bottomRight', -280, -196),
  'touch_reload': ('bottomRight', -352, -196),
  'touch_swap': ('bottomLeft', 24, -172),
  'touch_item': ('bottomLeft', 96, -172),
  'touch_crouch': ('bottomLeft', 172, -28),
  'touch_map': ('topLeft', 16, 16),
};

/// The same on a narrow screen, and the size of each there.
const touchNarrowPlaces = <String, (String, num, num)>{
  'touch_steer': ('bottomLeft', 8, -8),
  'touch_steer_knob': ('bottomLeft', 80, -27),
  'touch_gas': ('bottomRight', -8, -8),
  'touch_brake': ('bottomRight', -104, -8),
  'touch_drift': ('bottomRight', -14, -104),
  'touch_boost': ('bottomRight', -14, -180),
  'touch_stick': ('bottomLeft', 12, -12),
  'touch_stick_knob': ('bottomLeft', 41, -41),
  'touch_jump': ('bottomRight', -10, -10),
  'touch_attack': ('bottomRight', -88, -8),
  'touch_use': ('bottomRight', -16, -88),
  'touch_talk': ('bottomRight', -76, -84),
  'touch_button_big': ('bottomRight', -10, -148),
  'touch_button_small': ('bottomRight', -88, -144),
  'touch_guard': ('bottomRight', -165, -8),
  'touch_aim': ('bottomRight', -165, -64),
  'touch_dodge': ('bottomRight', -165, -120),
  'touch_throw': ('bottomRight', -165, -176),
  'touch_reload': ('bottomRight', -165, -232),
  'touch_shoot': ('bottomRight', -10, -222),
  'touch_cast': ('bottomRight', -86, -222),
  'touch_swap': ('bottomLeft', 12, -126),
  'touch_item': ('bottomLeft', 68, -126),
  'touch_crouch': ('bottomLeft', 124, -14),
  'touch_map': ('topLeft', 10, 10),
};
const touchNarrowScale = 0.8;

num _n(double v) =>
    v == v.roundToDouble() ? v.round() : (v * 100).round() / 100;

/// Anchor, offset and scale in [s]'s layout of control [spec], its picture
/// at [place] and [size] times its size.
Map<String, Object?> _place(
  HudStyle s,
  TouchSpec spec,
  (String, num, num) place,
  double size,
) {
  final (anchor, dx, dy) = place;
  final smooth = s is SmoothStyle;
  final k = s.designHeight / touchScreenHigh;
  final scale =
      size * (smooth ? s.designHeight / (touchScreenHigh * touchDots) : 1.0);
  // The picture's own room round it goes past the place.
  final room = (smooth ? s.touchRoom : hudPad) * scale;
  final a = anchor.toLowerCase();
  final x =
      dx * k + (a.contains('left') ? -room : (a.contains('right') ? room : 0));
  final y = dy * k + (a.startsWith('top') ? -room : room);
  return {
    'anchor': anchor,
    'offset': smooth ? [_n(x), _n(y)] : [x.round(), y.round()],
    'scale': (scale * 10000).round() / 10000,
  };
}

Map<String, Object?> _line(HudStyle s, TouchSpec spec) {
  final room = touchRoomOf[s.id]!;
  final kind = spec.kind;
  return {
    'kind': kind,
    'id': s.pieceId(kind),
    ..._place(s, spec, touchPlaces[kind] ?? room.places[kind]!, 1),
    'opacity': 1.0,
    // (Only a game on a touch screen turns them on.)
    'show': false,
    'frame': spec.states.first,
    'withTouchNarrow': _place(
      s,
      spec,
      touchNarrowPlaces[kind] ?? room.narrowPlaces[kind]!,
      touchNarrowScale,
    ),
    'touch': {
      'set': spec.set,
      'thumb': spec.thumb,
      if (touchSpare(spec)) 'spare': true,
    },
  };
}

/// Whether [spec] waits until a game has a use for it: all but what
/// nearly every race, or every game on foot, has.
bool touchSpare(TouchSpec spec) => !const {
  'touch_steer', 'touch_steer_knob', 'touch_gas', 'touch_brake', //
  'touch_drift', 'touch_boost', 'touch_reset', 'touch_pause',
  'touch_stick', 'touch_stick_knob', 'touch_jump', 'touch_attack',
  'touch_use', 'touch_talk',
}.contains(spec.kind);

/// [s]'s whole layout as racing_hud.json has it: its own lines, each with
/// its place `withTouch` when a thumb or the controls would cover it and
/// its place on a narrow screen (`withTouchNarrow`), then the touch
/// controls (hidden until a game shows them).
List<Map<String, Object?>> racingLayout(HudStyle s) {
  final room = touchRoomOf[s.id];
  Map<String, Object?> at(TouchPlace p) => {
    'anchor': p.$1,
    'offset': [p.$2, p.$3],
    'scale': p.$4,
  };
  return [
    for (final (i, l) in s.layout().indexed)
      {
        ...l,
        if (room?.moved[i] case final p?) 'withTouch': at(p),
        if (room != null)
          'withTouchNarrow': room.narrow[i] == null
              ? {'show': false}
              : at(room.narrow[i]!),
      },
    if (room != null)
      for (final spec in touchSpecs) _line(s, spec),
  ];
}
