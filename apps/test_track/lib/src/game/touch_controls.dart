/// The controls on a touch screen, for a phone held sideways: a steering
/// pad under the left thumb (slide it: the further from the middle, the
/// more it steers) and the pedals and the drift button under the right. A
/// thumb slides from one to the next without lifting; slid from the gas
/// onto the drift button it keeps the gas down, so one thumb drifts. Back
/// on the road and pause are at the top.
///
/// The pictures, their sizes and their places are the racing HUD style's
/// own (EXPORTS.md, Racing HUD: Touch controls): its layout's lines for a
/// racing game, on a narrow screen where it means them there.
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../exports/ui_export.dart';
import '../ui/kit_widgets.dart';
import '../ui/ui_kit.dart';
import 'input.dart';

/// The keys of the pictures: what the HUD keeps clear of.
const touchPictureKeys = [
  Key('steer pad'),
  Key('gas'),
  Key('brake'),
  Key('handbrake'),
  Key('reset'),
  Key('pause'),
];

/// Where the style puts the controls on a screen of [size] with [safe] kept
/// free: each kind's control itself (without its glow), logical pixels. On
/// a big tablet they stay the size of a hand.
Map<String, Rect> touchPlaces(UiKit kit, Size size, EdgeInsets safe) {
  final room = HudRoom.forTouch(size.width, size.height);
  // (The layouts are for a screen 390 high and at least 450 wide.)
  final high = math.min(size.height, size.width * 390 / 450);
  final unit = math.min(high, 390 * 1.25) / kit.style.designHeight;
  final out = <String, Rect>{};
  for (final line in kit.style.layout) {
    if (line.touchSet != 'racing' && line.touchSet != 'any' || line.spare) {
      continue;
    }
    final piece = kit.hud(line.kind);
    final touch = piece?.file.touch;
    if (piece == null || touch == null) continue;
    final l = line.on(room);
    final dot = unit * l.scale;
    final w = piece.size.width * dot, h = piece.size.height * dot;
    final x = l.left
        ? safe.left
        : (l.right ? size.width - safe.right - w : (size.width - w) / 2);
    final y = l.top
        ? safe.top
        : (l.bottom ? size.height - safe.bottom - h : (size.height - h) / 2);
    final (rx, ry, rw, rh) = touch.rect;
    out[line.kind] = Rect.fromLTWH(
      x + l.dx * unit + rx * dot,
      y + l.dy * unit + ry * dot,
      rw * dot,
      rh * dot,
    );
  }
  return out;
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

enum _Pedal {
  gas('touch_gas'),
  brake('touch_brake'),
  handbrake('touch_drift');

  const _Pedal(this.kind);
  final String kind;
}

class _TouchControlsState extends State<TouchControls> {
  TouchInput get _in => widget.input;

  int? _steerPointer;
  final _pedals = <int, _Pedal?>{};

  /// Thumbs that went from the gas to the drift button.
  final _withGas = <int>{};

  @override
  void dispose() {
    _in
      ..steer = 0
      ..gas = _in.brake = _in.handbrake = false;
    super.dispose();
  }

  /// [x]: from the pad's middle, -1 and 1 at its ends.
  void _steer(double x) {
    // (A little of the middle asks for nothing; full lock comes before
    // the pad's very edge.)
    final s = x.sign * ((x.abs() - 0.06) / 0.66).clamp(0.0, 1.0);
    setState(() => _in.steer = s);
  }

  void _press() => setState(() {
    final held = _pedals.values.toSet();
    _in
      ..gas = held.contains(_Pedal.gas) || _withGas.isNotEmpty
      ..brake = held.contains(_Pedal.brake)
      ..handbrake = held.contains(_Pedal.handbrake);
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final screen = box.biggest;
      final places = touchPlaces(
        widget.kit,
        screen,
        MediaQuery.paddingOf(context),
      );
      final all = Offset.zero & screen;
      return KitScope.fit(
        kit: widget.kit,
        child: Stack(
          children: [
            if (places['touch_steer'] case final Rect at) ..._pad(at, all),
            ..._right(places, all),
            for (final (kind, key, tip, tap) in [
              ('touch_reset', 'reset', 'Back on the road', widget.onReset),
              ('touch_pause', 'pause', 'Pause', widget.onPause),
            ])
              if (places[kind] case final Rect at)
                Positioned.fromRect(
                  rect: at,
                  child: KitTouchPicture(
                    kind,
                    key: Key(key),
                    size: at.width,
                    tip: tip,
                    onTap: tap ?? () {},
                  ),
                ),
          ],
        ),
      );
    },
  );

  List<Widget> _pad(Rect at, Rect screen) {
    final kit = widget.kit;
    final pad = kit.hud('touch_steer')!;
    final knob = kit.hud('touch_steer_knob');
    final travel = pad.file.touch!.travel;
    final (rx, ry, rw, _) = pad.file.touch!.rect;
    final dot = at.width / rw;
    // (It answers a little outside its picture too.)
    final k = at.height / 104;
    final area = Rect.fromLTRB(
      at.left - 20 * k,
      at.top - 50 * k,
      at.right + 24 * k,
      at.bottom + 18 * k,
    ).intersect(screen);
    double along(PointerEvent e) =>
        (e.localPosition.dx + area.left - at.center.dx) / (at.width / 2);
    final held = _steerPointer != null;
    return [
      Positioned.fromRect(
        rect: area,
        child: Listener(
          key: const Key('steer'),
          behavior: HitTestBehavior.opaque,
          onPointerDown: (e) {
            if (_steerPointer != null) return;
            _steerPointer = e.pointer;
            _steer(along(e));
          },
          onPointerMove: (e) {
            if (e.pointer == _steerPointer) _steer(along(e));
          },
          onPointerUp: _steerUp,
          onPointerCancel: _steerUp,
        ),
      ),
      Positioned.fromRect(
        rect: at,
        child: IgnorePointer(
          child: CustomPaint(
            key: const Key('steer pad'),
            painter: TouchPainter(
              pad,
              pad.file.frame(
                    _in.steer == 0
                        ? 'normal'
                        : (_in.steer < 0 ? 'left' : 'right'),
                  ) ??
                  0,
            ),
          ),
        ),
      ),
      if (knob != null && travel != null)
        () {
          final ((ax, ay), (bx, by)) = travel;
          final t = (_in.steer + 1) / 2;
          final (_, _, w, _) = knob.file.touch!.rect;
          final size = w * dot;
          return Positioned.fromRect(
            rect: Rect.fromCenter(
              center:
                  at.topLeft +
                  Offset(ax + (bx - ax) * t - rx, ay + (by - ay) * t - ry) *
                      dot,
              width: size,
              height: size,
            ),
            child: IgnorePointer(
              child: CustomPaint(
                painter: TouchPainter(
                  knob,
                  knob.file.frame(held ? 'held' : 'normal') ?? 0,
                ),
              ),
            ),
          );
        }(),
    ];
  }

  void _steerUp(PointerEvent e) {
    if (e.pointer != _steerPointer) return;
    _steerPointer = null;
    setState(() => _in.steer = 0);
  }

  List<Widget> _right(Map<String, Rect> places, Rect screen) {
    final at = {
      for (final p in _Pedal.values)
        if (places[p.kind] case final Rect r) p: r,
    };
    if (at.isEmpty) return const [];
    // (This far outside a button still counts.)
    final near = 26 * at.values.first.width / 112;
    final area = at.values
        .reduce((a, b) => a.expandToInclude(b))
        .inflate(near)
        .intersect(screen);
    _Pedal? under(Offset p) {
      _Pedal? best;
      var bestD = near;
      for (final e in at.entries) {
        final d = (p - e.value.center).distance - e.value.width / 2;
        if (d < bestD) {
          bestD = d;
          best = e.key;
        }
      }
      return best;
    }

    void set(PointerEvent e) {
      final p = under(e.localPosition + area.topLeft);
      if (_pedals.containsKey(e.pointer) && _pedals[e.pointer] == p) return;
      final gas =
          _pedals[e.pointer] == _Pedal.gas || _withGas.contains(e.pointer);
      _pedals[e.pointer] = p;
      if (gas && p == _Pedal.handbrake) {
        _withGas.add(e.pointer);
      } else {
        _withGas.remove(e.pointer);
      }
      _press();
    }

    void up(PointerEvent e) {
      _pedals.remove(e.pointer);
      _withGas.remove(e.pointer);
      _press();
    }

    Widget button(_Pedal p, bool on, String tip) {
      final piece = widget.kit.hud(p.kind)!;
      return Positioned.fromRect(
        rect: at[p]!,
        child: IgnorePointer(
          child: Semantics(
            label: tip,
            button: true,
            child: CustomPaint(
              key: Key(p.name),
              painter: TouchPainter(
                piece,
                piece.file.frame(on ? 'pressed' : 'normal') ?? 0,
              ),
            ),
          ),
        ),
      );
    }

    return [
      Positioned.fromRect(
        rect: area,
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: set,
          onPointerMove: set,
          onPointerUp: up,
          onPointerCancel: up,
        ),
      ),
      for (final (p, on, tip) in [
        (_Pedal.gas, _in.gas, 'Gas'),
        (_Pedal.brake, _in.brake, 'Brake and reverse'),
        (_Pedal.handbrake, _in.handbrake, 'Drift'),
      ])
        if (at.containsKey(p)) button(p, on, tip),
    ];
  }
}
