/// The touch controls, laid out like a real controller with the Game UI's
/// own pieces: a thumb stick on the left, four round buttons in a diamond
/// on the right. Buttons with nothing to do keep their place, dimmed. A
/// finger dragged beside them, on the right, turns the camera.
library;

import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../exports/glb.dart' show Json;
import '../scene/battle_camera.dart' show Part;
import 'input.dart';
import 'ui_piece.dart';

/// [use] is the bottom button of the diamond, [back] the right one,
/// [top] opens the menu.
enum TouchControl { stick, use, back, left, top }

class _Spot {
  _Spot(this.centre, this.radius);
  final Offset centre;
  final double radius;
}

class TouchControls {
  TouchControls._(this._pieces, this._knob);

  static const _files = {
    TouchControl.stick: 'touch_stick',
    TouchControl.use: 'touch_button_big',
    TouchControl.back: 'touch_button_big',
    TouchControl.left: 'touch_button_big',
    TouchControl.top: 'touch_button_big',
  };

  static Future<TouchControls> load(ReadFile file) async {
    final kinds = {
      for (final k in _files.values.toSet())
        k: await UiPiece.load(file, 'ui/$k'),
    };
    return TouchControls._({
      for (final MapEntry(key: c, value: k) in _files.entries) c: kinds[k]!,
    }, await UiPiece.load(file, 'ui/touch_stick_knob'));
  }

  final Map<TouchControl, UiPiece> _pieces;
  final UiPiece _knob;

  /// Off while a controller is played with, on again at a touch.
  bool get shown => _on && !_aside;
  set shown(bool v) => _on = v;
  bool _on = true;

  /// A nearly square screen, with no room for words beside the controls:
  /// they step [aside] while there is something to read or to pick, and the
  /// fingers work that itself (a tap; a drag is the stick).
  bool _cramped = false, _aside = false;
  bool get aside => _aside;
  set aside(bool v) {
    if ((v && _cramped) == _aside) return;
    _aside = v && _cramped;
    letGo();
  }

  /// The finger on the picture while they are aside, and where it began.
  int? _free;
  Offset _from = Offset.zero;

  /// Whether it went far enough to be the stick; and whether the last one
  /// to let go was put down here too, and only tapped.
  bool _far = false, tapped = false;

  Size _size = Size.zero;
  double _ratio = 1, _dot = 1;
  final _spots = <TouchControl, _Spot>{};
  final _held = <int, TouchControl>{};

  /// Let go again before it was asked for.
  final _quick = <TouchControl>{};
  Offset _push = Offset.zero;

  /// The finger that turns the camera, where it was, and how far it went.
  int? _turns;
  Offset _wasAt = Offset.zero, _dragged = Offset.zero;

  bool holds(TouchControl c) => _held.containsValue(c) || _quick.contains(c);
  static bool works(TouchControl c) =>
      c == TouchControl.stick ||
      c == TouchControl.use ||
      c == TouchControl.back ||
      c == TouchControl.top;
  Offset centreOf(TouchControl c) => _spots[c]!.centre;
  double radiusOf(TouchControl c) => _spots[c]!.radius;

  /// How much of an upright screen's bottom the controls take.
  static double bandOf(Size size) => size.height > size.width * 1.2
      ? math.min(size.shortestSide, 480) * 0.68
      : 0;

  /// Where words and lists go so that no control is over them, on [picture]
  /// ([dot]: how large they are written). On a wide screen that is between
  /// the stick and the buttons; all of it where the controls are under the
  /// picture, are not shown, or leave too little (a nearly square one).
  Rect clearOn(Size picture, double dot) {
    final all = Offset.zero & picture;
    if (bandOf(_size) > 0) return all;
    final free = _between(picture, dot);
    _cramped = free == null;
    return shown ? free ?? all : all;
  }

  Rect? _between(Size picture, double dot) {
    final stick = _spots[TouchControl.stick]!,
        left = _spots[TouchControl.left]!;
    final a = stick.centre.dx + stick.radius, b = left.centre.dx - left.radius;
    // (As much as an upright phone has.)
    if (b - a < 214 * dot) return null;
    return Rect.fromLTRB(a, 0, b, picture.height);
  }

  /// What they cover of [picture]: the stick, and the four buttons.
  List<Part> over(Size picture) {
    if (!shown || _cramped || bandOf(_size) > 0) return const [];
    Rect round(TouchControl c) =>
        Rect.fromCircle(center: _spots[c]!.centre, radius: _spots[c]!.radius);
    final four = [
      TouchControl.use, TouchControl.back, TouchControl.left, //
      TouchControl.top,
    ].map(round).reduce((a, b) => a.expandToInclude(b));
    return [
      for (final r in [round(TouchControl.stick), four])
        (
          left: r.left / picture.width,
          top: r.top / picture.height,
          right: r.right / picture.width,
          bottom: r.bottom / picture.height,
        ),
    ];
  }

  /// Whether they start out of the way: they would be over the words, and
  /// screens of that shape have buttons of their own. A touch brings them.
  void begin(Size size, double ratio, double dot) {
    lay(size, ratio);
    shown = bandOf(size) > 0 || _between(size, dot) != null;
  }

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
    final button = radius(TouchControl.use);
    final edge = short * (narrow ? 0.03 : 0.035);
    final band = bandOf(size);
    final y = band > 0 ? size.height - band * 0.52 : size.height - short * 0.4;
    put(TouchControl.stick, stick + edge * 2, y);
    final off = button * 1.5;
    final x = size.width - edge - button - off;
    put(TouchControl.use, x, y + off);
    put(TouchControl.back, x + off, y);
    put(TouchControl.left, x - off, y);
    put(TouchControl.top, x, y - off);
  }

  /// The control a finger put down at [at] takes, or null.
  TouchControl? at(Offset at) {
    TouchControl? best;
    var least = double.infinity;
    for (final MapEntry(key: c, value: s) in _spots.entries) {
      if (c == TouchControl.stick && holds(c)) continue;
      final d = (at - s.centre).distance / s.radius;
      final most = switch (c) {
        TouchControl.stick => 1.6,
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
    tapped = false;
    if (_aside) {
      _on = true;
      if (_free != null) return;
      _free = finger;
      _from = at;
      _far = false;
      return;
    }
    if (!shown) {
      // (The first touch only brings them back.)
      shown = true;
      return;
    }
    final c = this.at(at);
    if (c == null) {
      // (On the right, on none of the buttons: the camera.)
      if (_turns == null && at.dx > _size.width * 0.4) {
        _turns = finger;
        _wasAt = at;
      }
      return;
    }
    _held[finger] = c;
    if (c == TouchControl.stick) {
      move(finger, at);
    } else {
      _quick.add(c);
    }
  }

  void move(int finger, Offset at) {
    if (_free != null) {
      if (finger != _free) return;
      final d = at - _from;
      _far |= d.distance > travel;
      _push = d.distance > travel ? d / d.distance : Offset.zero;
      return;
    }
    if (finger == _turns) {
      _dragged += at - _wasAt;
      _wasAt = at;
      return;
    }
    if (_held[finger] != TouchControl.stick) return;
    final d = (at - centreOf(TouchControl.stick)) / travel;
    _push = d.distance > 1 ? d / d.distance : d;
  }

  void up(int finger) {
    if (finger == _free) {
      _free = null;
      _push = Offset.zero;
      tapped = !_far;
    }
    if (finger == _turns) _turns = null;
    if (_held.remove(finger) == TouchControl.stick) _push = Offset.zero;
  }

  void letGo() {
    [..._held.keys].forEach(up);
    _turns = _free = null;
    _push = _dragged = Offset.zero;
    _quick.clear();
  }

  /// How far a thumb goes to push the stick all the way.
  double get travel {
    final about = _pieces[TouchControl.stick]!.about;
    final t = ((about['hud']! as Json)['touch']! as Json)['travel']! as Json;
    return (t['radius']! as num) * _dot;
  }

  /// What the fingers ask for; call once a frame.
  Asked ask() {
    final walks = _push.distance > 0.3;
    final a = Asked(
      x: walks ? _push.dx : 0,
      z: walks ? _push.dy : 0,
      use: holds(TouchControl.use),
      back: holds(TouchControl.back),
      menu: holds(TouchControl.top),
      run: _push.distance > Asked.runsAt,
      dragX: _dragged.dx,
      dragY: _dragged.dy,
    );
    _dragged = Offset.zero;
    _quick.clear();
    return a;
  }

  void paint(Canvas c) {
    if (!shown) return;
    for (final t in TouchControl.values) {
      final s = _spots[t]!;
      final on = _held.containsValue(t) && works(t);
      final dim = !works(t);
      if (dim) c.saveLayer(null, Paint()..color = const Color(0x59FFFFFF));
      final p = _pieces[t]!;
      final about = (p.about['hud']! as Json)['touch']! as Json;
      final m = ((about['press']! as Json)['centre']! as List).cast<num>();
      p.draw(c, s.centre - Offset(m[0] * _dot, m[1] * _dot), _dot, on ? 1 : 0);
      if (t == TouchControl.stick) {
        _knob.drawAt(c, _whole(s.centre + _push * travel), _dot, on ? 1 : 0);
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

  // (What is under it is tapped too: a choice, the words.)
  @override
  bool hitTest(Offset position) => false;

  @override
  bool shouldRepaint(_TouchPainter old) => true;
}
