/// The touch controls, laid out like a real controller with the Game UI's
/// own pieces: a thumb stick on the left, four round buttons in a diamond
/// on the right, Start at the top. Buttons with nothing to do keep their
/// place, dimmed.
library;

import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../exports/glb.dart' show Json;
import 'input.dart';
import 'ui_piece.dart';

/// [bomb] is the bottom button of the diamond.
enum TouchControl { stick, bomb, right, left, top, pause }

class _Spot {
  _Spot(this.centre, this.radius);
  final Offset centre;
  final double radius;
}

class TouchControls {
  TouchControls._(this._pieces, this._knob, this._bomb);

  static const _files = {
    TouchControl.stick: 'touch_stick',
    TouchControl.bomb: 'touch_button_big',
    TouchControl.right: 'touch_button_big',
    TouchControl.left: 'touch_button_big',
    TouchControl.top: 'touch_button_big',
    TouchControl.pause: 'touch_pause',
  };

  static Future<TouchControls> load(ReadFile file) async {
    final kinds = {
      for (final k in _files.values.toSet())
        k: await UiPiece.load(file, 'touch/race_${k}_candy'),
    };
    return TouchControls._(
      {for (final MapEntry(key: c, value: k) in _files.entries) c: kinds[k]!},
      await UiPiece.load(file, 'touch/race_touch_stick_knob_candy'),
      await UiPiece.load(file, 'ui/item_bomb'),
    );
  }

  final Map<TouchControl, UiPiece> _pieces;
  final UiPiece _knob, _bomb;

  /// Off while a controller is played with, on again at a touch.
  bool shown = true;

  /// A window is up: only Start is heard here.
  bool windowUp = false;

  Size _size = Size.zero;
  double _ratio = 1, _dot = 1;
  final _spots = <TouchControl, _Spot>{};
  final _held = <int, TouchControl>{};

  /// Let go again before it was asked for.
  final _quick = <TouchControl>{};
  Offset _push = Offset.zero;

  bool holds(TouchControl c) => _held.containsValue(c) || _quick.contains(c);
  static bool works(TouchControl c) =>
      c == TouchControl.stick ||
      c == TouchControl.bomb ||
      c == TouchControl.pause;
  Offset centreOf(TouchControl c) => _spots[c]!.centre;
  double radiusOf(TouchControl c) => _spots[c]!.radius;

  /// How much of an upright screen's bottom the controls take.
  static double bandOf(Size size) => size.height > size.width * 1.2
      ? math.min(size.shortestSide, 480) * 0.68
      : 0;

  void lay(Size size, double ratio) {
    if (size == _size && ratio == _ratio) return;
    _size = size;
    _ratio = ratio;
    // (Thumbs do not grow with the screen.)
    final short = math.min(size.shortestSide, 480.0);
    final narrow = size.width < short * 1.6;
    _dot =
        math.max(
          1,
          (short / 240 * (narrow ? 0.76 : 0.9) * ratio + 0.3).floor(),
        ) /
        ratio;
    double radius(TouchControl c) {
      final t = (_pieces[c]!.about['hud']! as Json)['touch']! as Json;
      return ((t['press']! as Json)['radius']! as num) * _dot;
    }

    void put(TouchControl c, double x, double y) =>
        _spots[c] = _Spot(_whole(Offset(x, y)), radius(c));

    final stick = radius(TouchControl.stick);
    final button = radius(TouchControl.bomb);
    final edge = short * (narrow ? 0.03 : 0.035);
    final band = bandOf(size);
    final y = band > 0 ? size.height - band * 0.52 : size.height - short * 0.4;
    put(TouchControl.stick, stick + edge * 2, y);
    final off = button * 1.5;
    final x = size.width - edge - button - off;
    put(TouchControl.bomb, x, y + off);
    put(TouchControl.right, x + off, y);
    put(TouchControl.left, x - off, y);
    put(TouchControl.top, x, y - off);
    final pause = radius(TouchControl.pause);
    put(TouchControl.pause, size.width - pause - 6 * _dot, pause + 6 * _dot);
  }

  /// The control a finger put down at [at] takes, or null.
  TouchControl? at(Offset at) {
    TouchControl? best;
    var least = double.infinity;
    for (final MapEntry(key: c, value: s) in _spots.entries) {
      if (windowUp && c != TouchControl.pause) continue;
      if (c == TouchControl.stick && holds(c)) continue;
      final d = (at - s.centre).distance / s.radius;
      final most = switch (c) {
        TouchControl.stick || TouchControl.pause => 1.6,
        _ => 1.25,
      };
      if (d < most && d < least) {
        least = d;
        best = c;
      }
    }
    return best;
  }

  void down(int finger, Offset at) {
    if (!shown) {
      // (The first touch only brings them back.)
      shown = true;
      return;
    }
    final c = this.at(at);
    if (c == null) return;
    _held[finger] = c;
    if (c == TouchControl.stick) {
      move(finger, at);
    } else {
      _quick.add(c);
    }
  }

  void move(int finger, Offset at) {
    if (_held[finger] != TouchControl.stick) return;
    final d = (at - centreOf(TouchControl.stick)) / _travel;
    _push = d.distance > 1 ? d / d.distance : d;
  }

  void up(int finger) {
    if (_held.remove(finger) == TouchControl.stick) _push = Offset.zero;
  }

  void letGo() {
    [..._held.keys].forEach(up);
    _quick.clear();
  }

  double get _travel {
    final about = _pieces[TouchControl.stick]!.about;
    final t = ((about['hud']! as Json)['touch']! as Json)['travel']! as Json;
    return (t['radius']! as num) * _dot;
  }

  /// What the fingers ask for; call once a frame.
  Asked ask() {
    final walks = _push.distance > 0.3 && !windowUp;
    final a = Asked(
      x: walks ? _push.dx : 0,
      z: walks ? _push.dy : 0,
      bomb: holds(TouchControl.bomb) && !windowUp,
      pause: holds(TouchControl.pause),
    );
    _quick.clear();
    return a;
  }

  void paint(Canvas c) {
    if (!shown) return;
    for (final t in TouchControl.values) {
      if (windowUp && t != TouchControl.pause) continue;
      final s = _spots[t]!;
      final on = _held.containsValue(t) && works(t);
      final dim = !works(t);
      if (dim) c.saveLayer(null, Paint()..color = const Color(0x59FFFFFF));
      final p = _pieces[t]!;
      final about = (p.about['hud']! as Json)['touch']! as Json;
      final m = ((about['press']! as Json)['centre']! as List).cast<num>();
      p.draw(c, s.centre - Offset(m[0] * _dot, m[1] * _dot), _dot, on ? 1 : 0);
      if (t == TouchControl.stick) {
        _knob.drawAt(c, _whole(s.centre + _push * _travel), _dot, on ? 1 : 0);
      }
      if (t == TouchControl.bomb) {
        final dot = _dot * 2;
        _bomb.draw(
          c,
          _whole(
            s.centre +
                Offset(0, on ? _dot : 0) -
                Offset(_bomb.wide, _bomb.high) * dot / 2,
          ),
          dot,
        );
      }
      if (dim) c.restore();
    }
  }

  Offset _whole(Offset o) => Offset(
    (o.dx * _ratio).roundToDouble() / _ratio,
    (o.dy * _ratio).roundToDouble() / _ratio,
  );
}

/// Over the whole picture: takes the fingers that are the controls'.
class TouchLayer extends StatelessWidget {
  const TouchLayer(this.touch, this.tick, {super.key});
  final TouchControls touch;
  final Listenable tick;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      touch.lay(box.biggest, MediaQuery.devicePixelRatioOf(context));
      return Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (e) => touch.down(e.pointer, e.localPosition),
        onPointerMove: (e) => touch.move(e.pointer, e.localPosition),
        onPointerUp: (e) => touch.up(e.pointer),
        onPointerCancel: (e) => touch.up(e.pointer),
        child: CustomPaint(
          size: Size.infinite,
          painter: _TouchPainter(touch, tick),
        ),
      );
    },
  );
}

class _TouchPainter extends CustomPainter {
  _TouchPainter(this.touch, Listenable tick) : super(repaint: tick);
  final TouchControls touch;

  @override
  void paint(Canvas canvas, Size size) => touch.paint(canvas);

  @override
  bool shouldRepaint(_TouchPainter old) => true;
}
