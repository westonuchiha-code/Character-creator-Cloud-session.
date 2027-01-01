/// The controls on a touch screen, for a phone held sideways, laid out as a
/// controller is: a thumbstick under the left thumb; four face buttons in a
/// diamond under the right (bottom gas, left brake, right drift, top back on
/// the road); the triggers in the top corners (right gas, left brake) and
/// pause between them. A thumb slides from button to button without lifting;
/// slid from the gas onto the drift button it keeps the gas down, so one
/// thumb drifts.
///
/// The pictures are the racing HUD style's own (EXPORTS.md, Racing HUD:
/// Touch controls) with the button prompts' letters on them (Game UI). Where
/// they go and how big they are is [TouchPlan], in points of a screen 390
/// high.
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../ui/kit_widgets.dart';
import '../ui/ui_kit.dart';
import 'input.dart';

/// One control: which corner of the screen it keeps to, how far its middle
/// is from there and how big it is, points of a screen 390 high.
typedef TouchSpot = ({
  Alignment corner,
  double x,
  double y,
  double width,
  double height,
});

/// Where everything goes. THE LAYOUT: change these numbers only.
class TouchPlan {
  const TouchPlan(this.spots, {required this.letter});
  final Map<TouchPart, TouchSpot> spots;

  /// How wide the letters on the buttons are.
  final double letter;

  static const _left = Alignment.bottomLeft, _right = Alignment.bottomRight;
  static const _topLeft = Alignment.topLeft, _topRight = Alignment.topRight;

  /// A phone held sideways.
  static const phone = TouchPlan(letter: 20, {
    TouchPart.stick: (corner: _left, x: 94, y: 92, width: 136, height: 136),
    // The diamond: 62 round its middle.
    TouchPart.gas: (corner: _right, x: 110, y: 48, width: 76, height: 76),
    TouchPart.brake: (corner: _right, x: 172, y: 110, width: 76, height: 76),
    TouchPart.drift: (corner: _right, x: 48, y: 110, width: 76, height: 76),
    TouchPart.reset: (corner: _right, x: 110, y: 172, width: 76, height: 76),
    TouchPart.leftTrigger: (
      corner: _topLeft,
      x: 72,
      y: 31,
      width: 128,
      height: 50,
    ),
    TouchPart.rightTrigger: (
      corner: _topRight,
      x: 72,
      y: 31,
      width: 128,
      height: 50,
    ),
    TouchPart.pause: (
      corner: Alignment.topCenter,
      x: 0,
      y: 25,
      width: 40,
      height: 40,
    ),
  });

  /// A handheld or a tablet: as high, but hardly wider than that.
  static const handheld = TouchPlan(letter: 16, {
    TouchPart.stick: (corner: _left, x: 64, y: 64, width: 112, height: 112),
    TouchPart.gas: (corner: _right, x: 80, y: 35, width: 58, height: 58),
    TouchPart.brake: (corner: _right, x: 127, y: 82, width: 58, height: 58),
    TouchPart.drift: (corner: _right, x: 33, y: 82, width: 58, height: 58),
    TouchPart.reset: (corner: _right, x: 80, y: 129, width: 58, height: 58),
    TouchPart.leftTrigger: (
      corner: _topLeft,
      x: 54,
      y: 27,
      width: 100,
      height: 44,
    ),
    TouchPart.rightTrigger: (
      corner: _topRight,
      x: 54,
      y: 27,
      width: 100,
      height: 44,
    ),
    TouchPart.pause: (
      corner: Alignment.topCenter,
      x: 0,
      y: 22,
      width: 36,
      height: 36,
    ),
  });
}

/// A control, its picture (a kind of the style's), its letter (a prompt
/// piece) and what it is called.
enum TouchPart {
  stick('touch_stick', null, 'Steer'),
  gas('touch_gas', 'face_a', 'Gas'),
  brake('touch_brake', 'face_x', 'Brake and reverse'),
  drift('touch_drift', 'face_b', 'Drift'),
  reset('touch_reset', 'face_y', 'Back on the road'),
  leftTrigger('touch_button_big', 'trigger_l', 'Brake and reverse'),
  rightTrigger('touch_button_big', 'trigger_r', 'Gas'),
  pause('touch_pause', null, 'Pause');

  const TouchPart(this.kind, this.letter, this.tip);
  final String kind, tip;
  final String? letter;

  /// The key of its picture: what the HUD keeps clear of.
  Key get key => ValueKey('touch $name');
}

/// The keys of the pictures: what the HUD keeps clear of.
final touchPictureKeys = [for (final p in TouchPart.values) p.key];

/// The controls' places on a screen.
class TouchPlaces {
  TouchPlaces._(this.at, this.unit, this.letter);

  /// On a screen of [size] with [safe] kept free (a notch). On a big tablet
  /// they stay the size of a hand.
  factory TouchPlaces.on(Size size, EdgeInsets safe) {
    // (The plans are for a screen 390 high and at least 450 wide.)
    final high = math.min(size.height, size.width * 390 / 450);
    final unit = math.min(high, 390 * 1.25) / 390;
    final plan = size.width / unit < 700 ? TouchPlan.handheld : TouchPlan.phone;
    final free = safe.deflateRect(Offset.zero & size);
    return TouchPlaces._(
      {
        for (final e in plan.spots.entries)
          e.key: () {
            final s = e.value, c = s.corner;
            return Rect.fromCenter(
              center:
                  c.withinRect(free) -
                  Offset(
                    (c.x == 0 ? -1 : c.x) * s.x * unit,
                    (c.y == 0 ? -1 : c.y) * s.y * unit,
                  ),
              width: s.width * unit,
              height: s.height * unit,
            );
          }(),
      },
      unit,
      plan.letter * unit,
    );
  }

  final Map<TouchPart, Rect> at;

  /// Logical pixels a point.
  final double unit;
  final double letter;
}

class TouchControls extends StatefulWidget {
  const TouchControls({
    super.key,
    required this.kit,
    required this.input,
    this.onReset,
    this.onPause,
  });
  final UiKit kit;
  final TouchInput input;
  final VoidCallback? onReset, onPause;

  @override
  State<TouchControls> createState() => _TouchControlsState();
}

/// The face buttons a thumb can slide between.
const _held = [TouchPart.gas, TouchPart.brake, TouchPart.drift];

class _TouchControlsState extends State<TouchControls> {
  TouchInput get _in => widget.input;

  int? _steerPointer;

  /// Where the stick's thumb is from its middle, 1 at the base's rim.
  Offset _stick = Offset.zero;

  /// What each finger on the right holds; a trigger is its finger's until it
  /// lifts, wherever it goes.
  final _fingers = <int, TouchPart?>{};

  /// Thumbs that went from the gas to the drift button.
  final _withGas = <int>{};

  @override
  void dispose() {
    _in
      ..steer = 0
      ..gas = _in.brake = _in.handbrake = false;
    super.dispose();
  }

  /// A good part of the middle asks for nothing (a thumb never lies quite
  /// still), and full lock comes before the rim: shares of the base's radius.
  static const _dead = 0.16, _full = 0.8;

  void _steer(Offset from) {
    // (A finger that lifts when the controls have gone: the menu is up.)
    if (!mounted) return;
    final x = from.dx;
    setState(() {
      _stick = from;
      // (By how far across alone: a thumb that slid off, up or down, still
      // steers.)
      _in.steer =
          x.sign * ((x.abs() - _dead) / (_full - _dead)).clamp(0.0, 1.0);
    });
  }

  void _steerUp(PointerEvent e) {
    if (e.pointer != _steerPointer) return;
    _steerPointer = null;
    _steer(Offset.zero);
  }

  void _press() {
    if (!mounted) return;
    setState(() {
      final held = _fingers.values.toSet();
      _in
        ..gas =
            held.contains(TouchPart.gas) ||
            held.contains(TouchPart.rightTrigger) ||
            _withGas.isNotEmpty
        ..brake =
            held.contains(TouchPart.brake) ||
            held.contains(TouchPart.leftTrigger)
        ..handbrake = held.contains(TouchPart.drift);
    });
  }

  void _lift(PointerEvent e) {
    _fingers.remove(e.pointer);
    _withGas.remove(e.pointer);
    _press();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final screen = Offset.zero & box.biggest;
      final places = TouchPlaces.on(box.biggest, MediaQuery.paddingOf(context));
      final at = places.at, unit = places.unit;
      return KitScope.fit(
        kit: widget.kit,
        child: Stack(
          children: [
            _stickArea(at[TouchPart.stick]!, unit, screen),
            _faceArea(at, unit, screen),
            for (final t in [TouchPart.leftTrigger, TouchPart.rightTrigger])
              _triggerArea(t, at[t]!, unit, screen),
            ..._stickPicture(at[TouchPart.stick]!),
            for (final p in [
              TouchPart.gas,
              TouchPart.brake,
              TouchPart.drift,
              TouchPart.reset,
              TouchPart.leftTrigger,
              TouchPart.rightTrigger,
            ])
              _button(p, at[p]!, places.letter),
            Positioned.fromRect(
              rect: at[TouchPart.pause]!.inflate(10 * unit),
              child: Center(
                child: KitTouchPicture(
                  TouchPart.pause.kind,
                  pictureKey: TouchPart.pause.key,
                  size: at[TouchPart.pause]!.width,
                  tip: TouchPart.pause.tip,
                  around: 10 * unit,
                  onTap: widget.onPause ?? () {},
                ),
              ),
            ),
          ],
        ),
      );
    },
  );

  // ------------------------------------------------------------- the stick

  Widget _stickArea(Rect at, double unit, Rect screen) {
    // (A thumb that comes down beside it has it too: out to the screen's
    // edges, and a good way round.)
    final area = Rect.fromLTRB(
      0,
      at.top - 34 * unit,
      at.right + 34 * unit,
      screen.bottom,
    ).intersect(screen);
    Offset from(PointerEvent e) =>
        (e.localPosition + area.topLeft - at.center) / (at.width / 2);
    return Positioned.fromRect(
      rect: area,
      child: Listener(
        key: const Key('stick area'),
        behavior: HitTestBehavior.opaque,
        onPointerDown: (e) {
          if (_steerPointer != null) return;
          _steerPointer = e.pointer;
          _steer(from(e));
        },
        onPointerMove: (e) {
          if (e.pointer == _steerPointer) _steer(from(e));
        },
        onPointerUp: _steerUp,
        onPointerCancel: _steerUp,
      ),
    );
  }

  List<Widget> _stickPicture(Rect at) {
    final base = widget.kit.hud('touch_stick')!;
    final knob = widget.kit.hud('touch_stick_knob')!;
    final (_, _, bw, _) = base.file.touch!.rect;
    final (_, _, kw, _) = knob.file.touch!.rect;
    final dot = at.width / bw;
    final way = base.file.touch!.reach * dot;
    // The knob goes with the thumb as far as the piece lets it.
    var to = _stick * (at.width / 2);
    if (to.distance > way) to = to / to.distance * way;
    final held = _steerPointer != null ? 1 : 0;
    return [
      Positioned.fromRect(
        rect: at,
        child: IgnorePointer(
          child: Semantics(
            label: TouchPart.stick.tip,
            child: CustomPaint(
              key: TouchPart.stick.key,
              painter: TouchPainter(base, held),
            ),
          ),
        ),
      ),
      Positioned.fromRect(
        rect: Rect.fromCircle(center: at.center + to, radius: kw * dot / 2),
        child: IgnorePointer(
          child: CustomPaint(
            key: const Key('stick knob'),
            painter: TouchPainter(knob, held),
          ),
        ),
      ),
    ];
  }

  // ----------------------------------------------- the buttons and triggers

  Widget _faceArea(Map<TouchPart, Rect> at, double unit, Rect screen) {
    final buttons = {
      for (final p in [..._held, TouchPart.reset]) p: at[p]!,
    };
    // (This far outside a button still counts.)
    final near = 24 * unit;
    final area = buttons.values
        .reduce((a, b) => a.expandToInclude(b))
        .inflate(near)
        .intersect(screen);
    TouchPart? under(Offset p) {
      TouchPart? best;
      var bestD = near;
      for (final e in buttons.entries) {
        final d = (p - e.value.center).distance - e.value.width / 2;
        if (d < bestD) {
          bestD = d;
          best = e.key;
        }
      }
      return best;
    }

    void set(PointerEvent e) {
      if (!mounted) return;
      final now = _fingers[e.pointer];
      final p = under(e.localPosition + area.topLeft);
      final down = !_fingers.containsKey(e.pointer);
      if (p == TouchPart.reset) {
        // Only a finger put down on it goes back on the road: a thumb that
        // slides over it keeps what it had.
        if (down) {
          _fingers[e.pointer] = p;
          widget.onReset?.call();
          _press();
        }
        return;
      }
      if (!down && now == p) return;
      final gas = now == TouchPart.gas || _withGas.contains(e.pointer);
      _fingers[e.pointer] = p;
      if (gas && p == TouchPart.drift) {
        _withGas.add(e.pointer);
      } else {
        _withGas.remove(e.pointer);
      }
      _press();
    }

    return Positioned.fromRect(
      rect: area,
      child: Listener(
        key: const Key('face area'),
        behavior: HitTestBehavior.opaque,
        onPointerDown: set,
        onPointerMove: set,
        onPointerUp: _lift,
        onPointerCancel: _lift,
      ),
    );
  }

  Widget _triggerArea(TouchPart part, Rect at, double unit, Rect screen) {
    final left = part == TouchPart.leftTrigger;
    // (Out into the corner, and a finger's width below and beside.)
    final area = Rect.fromLTRB(
      left ? 0 : at.left - 14 * unit,
      0,
      left ? at.right + 14 * unit : screen.right,
      at.bottom + 16 * unit,
    );
    return Positioned.fromRect(
      rect: area,
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (e) {
          _fingers[e.pointer] = part;
          _press();
        },
        onPointerUp: _lift,
        onPointerCancel: _lift,
      ),
    );
  }

  Widget _button(TouchPart part, Rect at, double letter) {
    final trigger =
        part == TouchPart.leftTrigger || part == TouchPart.rightTrigger;
    final on =
        _fingers.values.contains(part) ||
        part == TouchPart.gas && _withGas.isNotEmpty;
    final piece = widget.kit.hud(part.kind)!;
    final frame = on ? piece.file.frame('pressed') ?? 0 : 0;
    final sign = widget.kit.piece(part.letter!);
    // (Its dots whole pixels wide.)
    final ratio = MediaQuery.devicePixelRatioOf(context);
    final dot = math.max(1, (letter / sign.file.width * ratio).round()) / ratio;
    final size = sign.size * dot;
    final mark = CustomPaint(
      size: size,
      painter: FramePainter(sign, on ? 1 : 0),
    );
    return Positioned.fromRect(
      rect: at,
      child: IgnorePointer(
        child: Semantics(
          label: part.tip,
          button: true,
          child: trigger
              ? CustomPaint(
                  key: part.key,
                  painter: TouchPillPainter(piece, frame),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (final w in [
                        KitTouchPicture(
                          part == TouchPart.leftTrigger
                              ? TouchPart.brake.kind
                              : TouchPart.gas.kind,
                          size: at.height * 0.62,
                        ),
                        SizedBox(width: at.height * 0.16),
                        mark,
                      ].orderedFor(part == TouchPart.leftTrigger))
                        w,
                    ],
                  ),
                )
              : CustomPaint(
                  key: part.key,
                  painter: TouchPainter(piece, frame),
                  child: Align(alignment: Alignment.bottomRight, child: mark),
                ),
        ),
      ),
    );
  }
}

extension on List<Widget> {
  /// The letter to the outside.
  Iterable<Widget> orderedFor(bool left) => left ? reversed : this;
}
