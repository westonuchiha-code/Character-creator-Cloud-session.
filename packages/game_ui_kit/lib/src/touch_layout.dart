// Where the touch controls sit on a phone, in every style's layout, and
// where the style's other pieces go so that no thumb covers them.
import 'hud_smooth.dart';
import 'racing_hud.dart' show hudPad;
import 'racing_styles.dart';
import 'touch_controls.dart';
import 'touch_layout_data.dart';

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
};

num _n(double v) =>
    v == v.roundToDouble() ? v.round() : (v * 100).round() / 100;

Map<String, Object?> _line(HudStyle s, TouchSpec spec) {
  final (anchor, dx, dy) =
      touchPlaces[spec.kind] ?? touchRoomOf[s.id]!.places[spec.kind]!;
  final smooth = s is SmoothStyle;
  final k = s.designHeight / touchScreenHigh;
  final scale = smooth ? s.designHeight / (touchScreenHigh * touchDots) : 1.0;
  // The picture's own room round it goes past the place.
  final room = (smooth ? s.touchRoom : hudPad) * scale;
  final a = anchor.toLowerCase();
  final x =
      dx * k + (a.contains('left') ? -room : (a.contains('right') ? room : 0));
  final y = dy * k + (a.startsWith('top') ? -room : room);
  final spare = spec.kind.startsWith('touch_button');
  return {
    'kind': spec.kind,
    'id': s.pieceId(spec.kind),
    'anchor': anchor,
    'offset': smooth ? [_n(x), _n(y)] : [x.round(), y.round()],
    'scale': smooth ? (scale * 10000).round() / 10000 : scale,
    'opacity': 1.0,
    // (Only a game on a touch screen turns them on.)
    'show': false,
    'frame': spec.states.first,
    'touch': {'set': spec.set, 'thumb': spec.thumb, if (spare) 'spare': true},
  };
}

/// [s]'s whole layout as racing_hud.json has it: its own lines, those
/// that would lie under a thumb with their place `withTouch`, then the
/// touch controls (hidden until a game shows them).
List<Map<String, Object?>> racingLayout(HudStyle s) {
  final moved = touchRoomOf[s.id]?.moved ?? const {};
  return [
    for (final (i, l) in s.layout().indexed)
      {
        ...l,
        if (moved[i] case (final anchor, final dx, final dy, final scale))
          'withTouch': {
            'anchor': anchor,
            'offset': [dx, dy],
            'scale': scale,
          },
      },
    for (final spec in touchSpecs) _line(s, spec),
  ];
}
