/// The touch controls, laid out like a real controller with the Game UI's
/// own pieces: a thumb stick for the left thumb, four round buttons in a
/// diamond and a second stick for the right one, Start at the top. A drag
/// anywhere else is the camera's too.
library;

import 'dart:convert';
import 'dart:math' as math;

import 'package:engine3d/engine3d.dart' show imageFromBytes;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../exports/glb.dart' show Json;
import 'hud.dart' show Hud, UiPiece;
import 'input.dart';

/// [jump], [talk], [cast] and [spare] are the bottom, right, left and top
/// button of the diamond.
enum TouchControl {
  stick,
  look,
  jump,
  talk,
  cast,
  spare,
  pause;

  bool get isStick => this == stick || this == look;
}

/// A control on the screen as it is now.
class _Spot {
  _Spot(this.dot, this.centre, this.radius);
  final Offset centre;
  final double dot, radius;
}

class TouchControls {
  TouchControls._(this._pieces, this._knob, this._magic, this._talk);

  static const _files = {
    TouchControl.stick: 'touch_stick',
    TouchControl.look: 'touch_stick',
    TouchControl.jump: 'touch_jump',
    TouchControl.talk: 'touch_button_big',
    TouchControl.cast: 'touch_button_big',
    TouchControl.spare: 'touch_button_big',
    TouchControl.pause: 'touch_pause',
  };

  static Future<TouchControls> load(
    Future<Uint8List> Function(String path) file,
  ) async {
    Future<UiPiece> piece(String name) async => UiPiece(
      await imageFromBytes(Uint8List.fromList(await file('$name.png'))),
      jsonDecode(utf8.decode(await file('$name.ui.json'))) as Json,
    );
    final kinds = {
      for (final k in _files.values.toSet())
        k: await piece('touch/race_${k}_candy'),
    };
    return TouchControls._(
      {for (final MapEntry(key: c, value: k) in _files.entries) c: kinds[k]!},
      await piece('touch/race_touch_stick_knob_candy'),
      await piece('ui/icon_magic'),
      await piece('ui/icon_talk'),
    );
  }

  final Map<TouchControl, UiPiece> _pieces;
  final UiPiece _knob, _magic, _talk;

  /// Drawn and felt: off while a controller is played with, on again at
  /// a touch.
  bool shown = true;

  /// Whether there is someone to talk to, and whether they are talking
  /// (then a touch anywhere is the talk button).
  bool canTalk = false, talking = false;

  /// Whether there is a spell to cast here.
  bool casts = true;

  Size _size = Size.zero;
  double _ratio = 1;
  final _spots = <TouchControl, _Spot>{};

  /// What each finger holds, and what was let go before it was asked for.
  final _held = <int, TouchControl>{};
  final _quick = <TouchControl>{};

  /// How far each stick is pushed, at most 1 long.
  final _push = <TouchControl, Offset>{};

  /// Whether [c] does anything just now (if not, it is dimmed: every
  /// button keeps its place).
  bool works(TouchControl c) => switch (c) {
    TouchControl.talk => canTalk,
    TouchControl.cast => casts,
    TouchControl.spare => false,
    _ => true,
  };
  bool holds(TouchControl c) => _held.containsValue(c) || _quick.contains(c);

  /// The middle of [c] on the screen, and how far its edge is from it.
  Offset centreOf(TouchControl c) => _spots[c]!.centre;
  double radiusOf(TouchControl c) => _spots[c]!.radius;

  /// On a screen [size] big with [ratio] of its own pixels to a unit.
  void lay(Size size, double ratio) {
    if (size == _size && ratio == _ratio) return;
    _size = size;
    _ratio = ratio;
    // (Thumbs do not grow with the screen: past a big phone's height it
    // only gets more room.)
    final short = math.min(size.shortestSide, 480.0);
    final narrow = size.width < short * 1.6;
    final dot =
        math.max(
          1,
          (short / 240 * (narrow ? 0.76 : 0.9) * ratio + 0.3).floor(),
        ) /
        ratio;
    double radius(TouchControl c) {
      final t = (_pieces[c]!.about['hud']! as Json)['touch']! as Json;
      return ((t['press']! as Json)['radius']! as num) * dot;
    }

    void put(TouchControl c, double x, double y) =>
        _spots[c] = _Spot(dot, _whole(Offset(x, y)), radius(c));

    final stick = radius(TouchControl.stick);
    final button = radius(TouchControl.jump);
    final edge = short * (narrow ? 0.02 : 0.035);
    put(TouchControl.stick, stick + edge * 2, size.height - short * 0.37);
    final off = button * 1.5;
    final x = size.width - edge - button - off;
    final y = size.height - short * (narrow ? 0.45 : 0.52);
    put(TouchControl.jump, x, y + off);
    put(TouchControl.talk, x + off, y);
    put(TouchControl.cast, x - off, y);
    put(TouchControl.spare, x, y - off);
    // The second stick low down, as near in as the diamond leaves room.
    final lookY = size.height - edge - stick;
    final apart = stick + button + 5 * dot;
    var lookX = x - off;
    for (final c in [TouchControl.jump, TouchControl.cast]) {
      final b = centreOf(c), up = lookY - b.dy;
      if (up >= apart) continue;
      lookX = math.min(lookX, b.dx - math.sqrt(apart * apart - up * up));
    }
    put(TouchControl.look, lookX, lookY);
    // Start: in the middle, clear of the clock and her health.
    final hud = Hud.dotOn(size, ratio);
    put(
      TouchControl.pause,
      size.width / 2,
      Hud.pauseDown(size.width / hud) * hud,
    );
  }

  /// The control a finger put down at [at] takes, or null: the camera's.
  TouchControl? at(Offset at) {
    if (!shown || talking) return TouchControl.talk;
    TouchControl? best;
    var least = double.infinity;
    for (final c in TouchControl.values) {
      if (c.isStick && _held.containsValue(c)) continue;
      final s = _spots[c]!;
      // (A little past its edge counts too; between two, the nearer.)
      final d = (at - s.centre).distance / s.radius;
      final most = switch (c) {
        TouchControl.stick => 1.5,
        TouchControl.look => 1.12,
        TouchControl.pause => 1.6,
        _ => 1.2,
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
    if (c.isStick) {
      move(finger, at);
    } else {
      _quick.add(c);
    }
  }

  void move(int finger, Offset at) {
    final c = _held[finger];
    if (c == null || !c.isStick) return;
    final d = (at - centreOf(c)) / _travel;
    _push[c] = d.distance > 1 ? d / d.distance : d;
  }

  void up(int finger) => _push.remove(_held.remove(finger));

  void letGo() => [..._held.keys].forEach(up);

  double get _travel {
    final about = _pieces[TouchControl.stick]!.about;
    final t = ((about['hud']! as Json)['touch']! as Json)['travel']! as Json;
    return (t['radius']! as num) * _spots[TouchControl.stick]!.dot;
  }

  /// A stick's push, with nothing in the first bit of its way.
  Offset _pushOf(TouchControl c) {
    final p = _push[c] ?? Offset.zero, l = p.distance;
    return l < 0.15 ? Offset.zero : p / l * ((l - 0.15) / 0.85);
  }

  /// What the fingers ask for; call once a frame.
  Asked ask() {
    final s = _pushOf(TouchControl.stick), l = _pushOf(TouchControl.look);
    final a = Asked(
      x: s.dx,
      y: -s.dy,
      // (Finer near the middle, as a controller's.)
      lookX: l.dx * l.dx.abs(),
      lookY: -l.dy * l.dy.abs(),
      jump: holds(TouchControl.jump),
      cast: holds(TouchControl.cast),
      talk: holds(TouchControl.talk),
      pause: holds(TouchControl.pause),
    );
    _quick.clear();
    return a;
  }

  void paint(Canvas c) {
    if (!shown || talking) return;
    for (final t in TouchControl.values) {
      final s = _spots[t]!;
      final on = _held.containsValue(t);
      final dim = !works(t);
      if (dim) {
        c.saveLayer(null, Paint()..color = const Color(0x59FFFFFF));
      }
      final p = _pieces[t]!;
      final middle = _middle(p, s.dot);
      p.draw(c, s.centre - middle, s.dot, on && !dim ? 1 : 0);
      if (t.isStick) {
        final to = s.centre + (_push[t] ?? Offset.zero) * _travel;
        _knob.drawAt(c, _whole(to), s.dot, on ? 1 : 0);
      }
      final icon = switch (t) {
        TouchControl.cast => _magic,
        TouchControl.talk => _talk,
        _ => null,
      };
      if (icon != null) {
        final dot = s.dot * 2;
        final at = s.centre + Offset(0, on && !dim ? s.dot : 0);
        icon.draw(c, _whole(at - Offset(icon.wide, icon.high) * dot / 2), dot);
      }
      if (dim) c.restore();
    }
  }

  static Offset _middle(UiPiece p, double dot) {
    final t = (p.about['hud']! as Json)['touch']! as Json;
    final m = ((t['press']! as Json)['centre']! as List).cast<num>();
    return Offset(m[0] * dot, m[1] * dot);
  }

  Offset _whole(Offset o) => Offset(
    (o.dx * _ratio).roundToDouble() / _ratio,
    (o.dy * _ratio).roundToDouble() / _ratio,
  );
}

/// Over the whole picture: takes the fingers that are the controls', and
/// leaves every other to what lies under it.
class TouchLayer extends StatelessWidget {
  const TouchLayer(this.touch, this.tick, {super.key});
  final TouchControls touch;
  final Listenable tick;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      touch.lay(box.biggest, MediaQuery.devicePixelRatioOf(context));
      return Listener(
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
  bool hitTest(Offset position) => touch.at(position) != null;

  @override
  void paint(Canvas canvas, Size size) => touch.paint(canvas);

  @override
  bool shouldRepaint(_TouchPainter old) => true;
}
