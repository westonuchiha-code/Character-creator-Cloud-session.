/// What lies over the picture: lives, bombs, blast and speed along the
/// top, and the windows. All of it the Game UI's pieces and our font.
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/services.dart' show FontLoader;
import 'package:material_ui/material_ui.dart';

import '../exports/glb.dart' show Json;
import '../sim/game.dart';
import '../sim/level.dart';
import '../sim/tuning.dart';
import 'ui_piece.dart';

/// A window: what it says and what can be chosen.
class Panel {
  Panel(this.title, this.lines, this.choices);
  final String title;
  final List<String> lines, choices;
  int chosen = 0;
}

class Hud {
  Hud._(this._pieces, this._cell, this._line);

  static const icons = [
    'icon_party',
    'item_bomb',
    'status_burn',
    'status_haste',
  ];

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
      {
        for (final n in [...icons, 'window_candy', 'button_candy'])
          n: await UiPiece.load(file, 'ui/$n'),
      },
      of('info', 'size'),
      of('common', 'lineHeight'),
    );
  }

  static const _family = 'bomb_yard_dialog';
  static const _ink = Color(0xFF3A1E4A);
  final Map<String, UiPiece> _pieces;

  /// The letters' height and the lines' distance, in dots.
  final double _cell, _line;
  final _buttons = <Rect>[];

  /// How big one of its dots is on a screen.
  static double dotOn(Size size, double pixelRatio) =>
      math.max(1, (size.shortestSide * pixelRatio / 240).round()) / pixelRatio;

  /// How much of the picture's top it takes.
  double heightOn(Size size, double pixelRatio) => 36 * dotOn(size, pixelRatio);

  /// Which of the window's buttons is at [p] (null: none).
  int? buttonAt(Offset p) {
    final i = _buttons.indexWhere((r) => r.contains(p));
    return i < 0 ? null : i;
  }

  TextPainter _text(
    String t,
    double dot, {
    Color ink = _ink,
    double wide = double.infinity,
  }) => TextPainter(
    textDirection: TextDirection.ltr,
    textAlign: TextAlign.center,
    text: TextSpan(
      text: t,
      style: TextStyle(
        fontFamily: _family,
        fontSize: _cell * dot,
        height: _line / _cell,
        color: ink,
      ),
    ),
  )..layout(maxWidth: wide);

  void paint(Canvas c, Size size, double ratio, Game g, Panel? panel) {
    _buttons.clear();
    final dot = dotOn(size, ratio);
    _numbers(c, dot, g);
    if (panel != null) _window(c, size, dot, panel);
  }

  void _numbers(Canvas c, double dot, Game g) {
    final p = g.player;
    final speed = ((p.speed - walkSpeed) / speedStep).round() + 1;
    final shown = [p.lives, p.bombs, p.blast, speed];
    final box = Rect.fromLTWH(6 * dot, 6 * dot, 156 * dot, 26 * dot);
    _pieces['window_candy']!.drawOver(c, box, dot);
    for (final (i, icon) in icons.indexed) {
      final at = box.topLeft + Offset((8 + i * 36) * dot, 5 * dot);
      final piece = _pieces[icon]!;
      piece.draw(c, at + Offset(0, (16 - piece.high) / 2 * dot), dot);
      _text('${shown[i]}', dot).paint(c, at + Offset(19 * dot, 1 * dot));
    }
  }

  void _window(Canvas c, Size size, double dot, Panel p) {
    double whole(double v) => (v / dot).roundToDouble() * dot;
    final wide = math.min(190 * dot, size.width - 12 * dot);
    final lines = [
      for (final l in p.lines) _text(l, dot, wide: wide - 24 * dot),
    ];
    final said = lines.fold(0.0, (h, t) => h + t.height);
    final high = (_line * 2 + 24) * dot + said + p.choices.length * 24 * dot;
    final box = Rect.fromLTWH(
      whole((size.width - wide) / 2),
      whole((size.height - high) / 2),
      wide,
      high,
    );
    _pieces['window_candy']!.drawOver(c, box, dot);
    var y = box.top + 8 * dot;
    final title = _text(p.title, dot * 2);
    title.paint(c, Offset(whole(box.center.dx - title.width / 2), y));
    y += title.height + 2 * dot;
    for (final t in lines) {
      t.paint(c, Offset(whole(box.center.dx - t.width / 2), whole(y)));
      y += t.height;
    }
    y = whole(y + 4 * dot);
    for (final (i, word) in p.choices.indexed) {
      final r = Rect.fromLTWH(
        whole(box.center.dx - 55 * dot),
        y + i * 24 * dot,
        110 * dot,
        20 * dot,
      );
      _buttons.add(r);
      _pieces['button_candy']!.drawOver(c, r, dot, i == p.chosen ? 1 : 0);
      final t = _text(word, dot);
      t.paint(c, Offset(whole(r.center.dx - t.width / 2), r.top + 3 * dot));
    }
  }
}

/// What a level asks for, in words.
String goalOf(LevelRules r) => switch (r.goal) {
  Goal.enemies => 'Beat every enemy and find the exit under a crate.',
  Goal.cores => 'Blow up all ${r.cores} cores and find the exit.',
  Goal.both => 'Beat every enemy, blow up all ${r.cores} cores, find the exit.',
};

class HudPainter extends CustomPainter {
  HudPainter(this.hud, this.game, this.ratio, this.panel, Listenable tick)
    : super(repaint: tick);
  final Hud hud;
  final Game Function() game;
  final double ratio;
  final Panel? Function() panel;

  @override
  void paint(Canvas canvas, Size size) =>
      hud.paint(canvas, size, ratio, game(), panel());

  @override
  bool shouldRepaint(HudPainter old) => true;
}
