/// The touch controls, the Game UI's own: a thumb stick on the left that
/// comes to the thumb, jump and cast on the right, talk when there is
/// someone to talk to, pause. A drag anywhere else is the camera's.
library;

import 'dart:convert';
import 'dart:math' as math;

import 'package:engine3d/engine3d.dart' show imageFromBytes;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../exports/glb.dart' show Json;
import 'hud.dart' show UiPiece;
import 'input.dart';

enum TouchControl { stick, jump, cast, talk, pause }

/// A control on the screen as it is now.
class _Spot {
  _Spot(this.corner, this.dot, this.centre, this.radius);
  final Offset corner, centre;
  final double dot, radius;
}

class TouchControls {
  TouchControls._(this._pieces, this._knob, this._magic, this._lines);

  static const _files = {
    TouchControl.stick: 'touch_stick',
    TouchControl.jump: 'touch_jump',
    TouchControl.cast: 'touch_button_big',
    TouchControl.talk: 'touch_talk',
    TouchControl.pause: 'touch_pause',
  };

  static Future<TouchControls> load(
    Future<Uint8List> Function(String path) file,
  ) async {
    Future<UiPiece> piece(String name) async => UiPiece(
      await imageFromBytes(Uint8List.fromList(await file('$name.png'))),
      jsonDecode(utf8.decode(await file('$name.ui.json'))) as Json,
    );
    final lines = {
      for (final l
          in jsonDecode(utf8.decode(await file('touch/layout.json'))) as List)
        (l as Json)['kind']! as String: l,
    };
    return TouchControls._(
      {
        for (final MapEntry(key: c, value: k) in _files.entries)
          c: await piece('touch/race_${k}_candy'),
      },
      await piece('touch/race_touch_stick_knob_candy'),
      await piece('ui/icon_magic'),
      // (Casting takes the attack button's place, under the same thumb.)
      {
        for (final MapEntry(key: c, value: k) in _files.entries)
          c: lines[c == TouchControl.cast ? 'touch_attack' : k]!,
      },
    );
  }

  final Map<TouchControl, UiPiece> _pieces;
  final UiPiece _knob, _magic;
  final Map<TouchControl, Json> _lines;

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
  Offset? _stickAt;
  Offset _stick = Offset.zero;

  bool visible(TouchControl c) =>
      shown &&
      !talking &&
      (c != TouchControl.talk || canTalk) &&
      (c != TouchControl.cast || casts);
  bool holds(TouchControl c) => _held.containsValue(c) || _quick.contains(c);

  /// The middle of [c] on the screen.
  Offset centreOf(TouchControl c) => _spots[c]!.centre;

  /// On a screen [size] big with [ratio] of its own pixels to a unit.
  void lay(Size size, double ratio) {
    if (size == _size && ratio == _ratio) return;
    _size = size;
    _ratio = ratio;
    // (The places are for a screen 240 dots high, and 844 to 390 or wider;
    // for a narrower one the file has others.)
    final short = size.shortestSide;
    final narrow = size.width / short < 844 / 390;
    for (final c in TouchControl.values) {
      final line = _lines[c]!;
      final at = narrow || c == TouchControl.pause
          ? line['withTouchNarrow']! as Json
          : line;
      final k = short / 240;
      final scale = narrow ? (at['scale']! as num).toDouble() : 1.0;
      final dot = math.max(1, (k * scale * ratio + 0.2).floor()) / ratio;
      final p = _pieces[c]!;
      final w = p.wide * dot, h = p.high * dot;
      final o = (at['offset']! as List).cast<num>();
      final a = (at['anchor']! as String).toLowerCase();
      double whole(double v) => (v * ratio).roundToDouble() / ratio;
      final corner = Offset(
        whole(o[0] * k + (a.endsWith('right') ? size.width - w : 0)),
        whole(o[1] * k + (a.startsWith('bottom') ? size.height - h : 0)),
      );
      final press =
          ((p.about['hud']! as Json)['touch']! as Json)['press']! as Json;
      final m = (press['centre']! as List).cast<num>();
      _spots[c] = _Spot(
        corner,
        dot,
        corner + Offset(m[0] * dot, m[1] * dot),
        (press['radius']! as num) * dot,
      );
    }
  }

  /// The control a finger put down at [at] takes, or null: the camera's.
  TouchControl? at(Offset at) {
    if (!shown || talking) return TouchControl.talk;
    TouchControl? best;
    var least = double.infinity;
    for (final c in TouchControl.values) {
      if (c == TouchControl.stick || !visible(c)) continue;
      final s = _spots[c]!;
      // (A little past its edge counts too; between two, the nearer.)
      final d = (at - s.centre).distance / s.radius;
      if (d < 1.2 && d < least) {
        least = d;
        best = c;
      }
    }
    if (best != null) return best;
    return at.dx < _size.width * 0.4 &&
            at.dy > _size.height * 0.35 &&
            !_held.containsValue(TouchControl.stick)
        ? TouchControl.stick
        : null;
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
      final r = _spots[c]!.radius;
      _stickAt = Offset(
        at.dx.clamp(r, math.max(r, _size.width - r)),
        at.dy.clamp(r, math.max(r, _size.height - r)),
      );
      move(finger, at);
    } else {
      _quick.add(c);
    }
  }

  void move(int finger, Offset at) {
    if (_held[finger] != TouchControl.stick) return;
    final d = (at - _stickAt!) / _travel;
    _stick = d.distance > 1 ? d / d.distance : d;
  }

  void up(int finger) {
    if (_held.remove(finger) == TouchControl.stick) {
      _stickAt = null;
      _stick = Offset.zero;
    }
  }

  void letGo() => [..._held.keys].forEach(up);

  double get _travel {
    final about = _pieces[TouchControl.stick]!.about;
    final t = ((about['hud']! as Json)['touch']! as Json)['travel']! as Json;
    return (t['radius']! as num) * _spots[TouchControl.stick]!.dot;
  }

  /// What the fingers ask for; call once a frame.
  Asked ask() {
    // (Nothing in the first bit of the stick's way.)
    final l = _stick.distance;
    final s = l < 0.15 ? Offset.zero : _stick / l * ((l - 0.15) / 0.85);
    final a = Asked(
      x: s.dx,
      y: -s.dy,
      jump: holds(TouchControl.jump),
      cast: holds(TouchControl.cast),
      talk: holds(TouchControl.talk),
      pause: holds(TouchControl.pause),
    );
    _quick.clear();
    return a;
  }

  void paint(Canvas c) {
    for (final t in TouchControl.values) {
      if (!visible(t)) continue;
      final s = _spots[t]!;
      final on = _held.containsValue(t);
      final p = _pieces[t]!;
      if (t == TouchControl.stick) {
        final to = _stickAt ?? s.centre;
        p.drawAt(c, _whole(to), s.dot, on ? 1 : 0);
        _knob.drawAt(c, _whole(to + _stick * _travel), s.dot, on ? 1 : 0);
        continue;
      }
      p.draw(c, s.corner, s.dot, on ? 1 : 0);
      if (t == TouchControl.cast) {
        final dot = s.dot * 2;
        _magic.drawAt(c, _whole(s.centre + Offset(0, on ? s.dot : 0)), dot);
      }
    }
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
