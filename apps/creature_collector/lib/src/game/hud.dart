/// What lies over the picture: the text box and its choices. All of it the
/// Game UI's pieces and our own font.
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/services.dart' show FontLoader;
import 'package:material_ui/material_ui.dart';

import '../exports/glb.dart' show Json;
import '../world/boxes.dart';
import '../world/clock.dart';
import 'ui_piece.dart';

class Hud {
  Hud._(this._pieces, this._cell, this._line);

  static const pieces = ['window', 'arrow_next', 'hand_theme'];

  static Future<Hud> load(ReadFile file) async {
    final font = await file('fonts/dialog.ttf');
    await (FontLoader(
      _family,
    )..addFont(Future.value(ByteData.sublistView(font)))).load();
    final about =
        jsonDecode(utf8.decode(await file('fonts/dialog.bmfont.json'))) as Json;
    double of(String part, String k) =>
        ((about[part]! as Json)[k]! as num).toDouble();
    return Hud._(
      {for (final n in pieces) n: await UiPiece.load(file, 'ui/$n')},
      of('info', 'size'),
      of('common', 'lineHeight'),
    );
  }

  static const _family = 'creature_dialog';
  static const _ink = Color(0xFFFFFFFF), _lit = Color(0xFFFFE27A);
  static const _shade = Color(0xFF10142C), _unsaid = Color(0x00000000);
  static const _rows = 3;
  final Map<String, UiPiece> _pieces;

  /// The letters' height and the lines' distance, in dots.
  final double _cell, _line;
  final _choices = <Rect>[];

  /// How big one of its dots is on a screen.
  static double dotOn(Size size, double pixelRatio) =>
      math.max(1, (size.shortestSide * pixelRatio / 240).round()) / pixelRatio;

  /// Which choice is at [p] (null: none).
  int? choiceAt(Offset p) {
    final i = _choices.indexWhere((r) => r.contains(p));
    return i < 0 ? null : i;
  }

  void _write(
    Canvas c,
    Offset at,
    double dot,
    List<(String, Color)> parts, {
    double wide = double.infinity,
  }) {
    TextPainter laid(Color? over) => TextPainter(
      textDirection: TextDirection.ltr,
      text: TextSpan(
        style: TextStyle(
          fontFamily: _family,
          fontSize: _cell * dot,
          height: _line / _cell,
        ),
        children: [
          for (final (t, ink) in parts)
            TextSpan(
              text: t,
              style: TextStyle(color: ink == _unsaid ? _unsaid : over ?? ink),
            ),
        ],
      ),
    )..layout(maxWidth: wide);
    // A dot of shade, down and to the right.
    laid(_shade).paint(c, at + Offset(dot, dot));
    laid(null).paint(c, at);
  }

  double _wide(String t, double dot) => (TextPainter(
    textDirection: TextDirection.ltr,
    text: TextSpan(
      text: t,
      style: TextStyle(fontFamily: _family, fontSize: _cell * dot),
    ),
  )..layout()).width;

  /// Paints [box] at the bottom of [size]; [time]: for what blinks and bobs.
  void paint(Canvas c, Size size, double ratio, Box? box, double time) {
    _choices.clear();
    if (box == null) return;
    final dot = dotOn(size, ratio);
    double whole(double v) => (v / dot).roundToDouble() * dot;
    final wide = whole(math.min(300 * dot, size.width - 8 * dot));
    final high = (_line * _rows + 16) * dot;
    final frame = Rect.fromLTWH(
      whole((size.width - wide) / 2),
      whole(size.height - high - 4 * dot),
      wide,
      high,
    );
    final window = _pieces['window']!..drawOver(c, frame, dot);
    final at = frame.topLeft + Offset(10 * dot, 8 * dot);
    final room = wide - 20 * dot;
    switch (box) {
      case Saying():
        _write(c, at, dot, [
          (box.page.substring(0, box.shown), _ink),
          (box.page.substring(box.shown), _unsaid),
        ], wide: room);
        if (box.whole) {
          final a = _pieces['arrow_next']!;
          final frames = (a.about['frameCount'] as int?) ?? 1;
          final fps = (a.about['fps'] as num?) ?? 6;
          a.draw(
            c,
            frame.bottomRight - Offset(a.wide + 5, a.high + 4) * dot,
            dot,
            (time * fps).floor() % frames,
          );
        }
      case Choosing():
        _write(c, at, dot, [(box.question, _ink)], wide: room);
        final most = box.choices.map((t) => _wide(t, dot)).reduce(math.max);
        final w = whole(most + 34 * dot);
        final h = (_line * box.choices.length + 12) * dot;
        final list = Rect.fromLTWH(
          frame.right - w,
          whole(frame.top - h - 2 * dot),
          w,
          h,
        );
        window.drawOver(c, list, dot);
        for (final (i, t) in box.choices.indexed) {
          final y = list.top + (6 + i * _line) * dot;
          _choices.add(Rect.fromLTWH(list.left, y, w, _line * dot));
          _write(c, Offset(list.left + 24 * dot, y), dot, [(t, _ink)]);
          if (i == box.chosen) {
            final hand = _pieces['hand_theme']!;
            final frames = (hand.about['frameCount'] as int?) ?? 1;
            hand.drawAt(
              c,
              Offset(list.left + 22 * dot, whole(y + _line * dot / 2)),
              dot,
              (time * 6).floor() % frames,
            );
          }
        }
      case SettingClock():
        final said = GameClock.say(box.hour, box.minute);
        final colon = said.indexOf(':');
        // (The part being set blinks.)
        final lit = time % 0.8 < 0.55 ? _lit : _ink;
        _write(c, at, dot, [
          (
            box.minutes ? 'And how many minutes?\n' : 'What time is it?\n',
            _ink,
          ),
          (said.substring(0, colon), box.minutes ? _ink : lit),
          (':', _ink),
          (said.substring(colon + 1, colon + 3), box.minutes ? lit : _ink),
          (said.substring(colon + 3), _ink),
        ], wide: room);
    }
  }
}

class HudPainter extends CustomPainter {
  HudPainter(
    this.hud,
    this.box,
    this.black,
    this.time,
    this.ratio,
    Listenable t,
  ) : super(repaint: t);
  final Hud hud;
  final Box? Function() box;
  final double Function() black, time;
  final double ratio;

  @override
  void paint(Canvas canvas, Size size) {
    final b = black();
    if (b > 0) {
      canvas.drawRect(
        Offset.zero & size,
        Paint()..color = Color.fromRGBO(0, 0, 0, b),
      );
    }
    hud.paint(canvas, size, ratio, box(), time());
  }

  @override
  bool shouldRepaint(HudPainter old) => true;
}
