/// What lies over the picture: the coins counted, the talk box, the mark
/// over someone to talk to. All of it the Game UI's pieces and our font.
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:flutter/services.dart' show FontLoader;
import 'package:material_ui/material_ui.dart';

import '../exports/glb.dart' show Json;
import '../sim/bell_run.dart' show Grade;
import '../sim/spell.dart' show Castable;
import '../sim/street_run.dart' show StreetRun;
import 'panel.dart';
import 'play_session.dart';
import 'playing.dart';
import 'street_session.dart';

class UiPiece {
  UiPiece(this.image, this.about);
  final ui.Image image;
  final Json about;
  late final double wide = (about['frameWidth']! as num).toDouble();
  late final double high = (about['frameHeight']! as num).toDouble();
  late final List<num>? _pivot = (about['pivotPx'] as List?)?.cast<num>();
  late final List<int>? _times = (about['frameDurationsMs'] as List?)
      ?.cast<int>();

  /// Which frame shows at [seconds] of a looping animation.
  int frameAt(double seconds) {
    final t = _times;
    if (t == null) return 0;
    var ms = seconds * 1000 % t.reduce((a, b) => a + b);
    for (var i = 0; i < t.length; i++) {
      if (ms < t[i]) return i;
      ms -= t[i];
    }
    return 0;
  }

  static final _paint = Paint()..filterQuality = FilterQuality.none;

  void draw(Canvas c, Offset at, double dot, [int frame = 0]) =>
      c.drawImageRect(
        image,
        Rect.fromLTWH(frame * wide, 0, wide, high),
        at & Size(wide * dot, high * dot),
        _paint,
      );

  /// With the spot it marks at [at].
  void drawAt(Canvas c, Offset at, double dot, [int frame = 0]) =>
      draw(c, at - Offset(_pivot![0] * dot, _pivot[1] * dot), dot, frame);

  /// Stretched over [r], its edges as drawn.
  void drawOver(Canvas c, Rect r, double dot, [int frame = 0]) {
    final s = about['slice']! as Json;
    double of(String k) => (s[k]! as num).toDouble();
    final xs = [0.0, of('left'), wide - of('right'), wide];
    final ys = [0.0, of('top'), high - of('bottom'), high];
    final xd = [
      r.left,
      r.left + xs[1] * dot,
      r.right - of('right') * dot,
      r.right,
    ];
    final yd = [
      r.top,
      r.top + ys[1] * dot,
      r.bottom - of('bottom') * dot,
      r.bottom,
    ];
    for (var i = 0; i < 3; i++) {
      for (var j = 0; j < 3; j++) {
        c.drawImageRect(
          image,
          Rect.fromLTRB(
            xs[i],
            ys[j],
            xs[i + 1],
            ys[j + 1],
          ).shift(Offset(frame * wide, 0)),
          Rect.fromLTRB(xd[i], yd[j], xd[i + 1], yd[j + 1]),
          _paint,
        );
      }
    }
  }
}

class Hud {
  Hud._(this._pieces, this._cell, this._line);

  static const _names = [
    'window_candy', 'title_plate_candy', 'arrow_next_candy', //
    'arrow_target_candy', 'money_plate', 'icon_money_2', 'digits_hud',
    'icon_talk', 'race_stat_candy', 'digits_race', 'digits_race_red',
    'button_candy', 'bar_frame_candy', 'bar_fill',
  ];

  static Future<Hud> load(Future<Uint8List> Function(String path) file) async {
    Future<Json> json(String p) async =>
        jsonDecode(utf8.decode(await file(p))) as Json;
    final pieces = <String, UiPiece>{};
    for (final n in _names) {
      pieces[n] = UiPiece(
        await imageFromBytes(Uint8List.fromList(await file('ui/$n.png'))),
        await json('ui/$n.ui.json'),
      );
    }
    final font = await file('fonts/dialog.ttf');
    await (FontLoader(
      _family,
    )..addFont(Future.value(ByteData.sublistView(font)))).load();
    final about = await json('fonts/dialog.bmfont.json');
    double of(String part, String k) =>
        ((about[part]! as Json)[k]! as num).toDouble();
    return Hud._(pieces, of('info', 'size'), of('common', 'lineHeight'));
  }

  static const _family = 'wizard_school_dialog';
  final Map<String, UiPiece> _pieces;

  /// The letters' height and the lines' distance, in dots.
  final double _cell, _line;
  double _time = 0;

  void advance(double dt) => _time += dt;

  /// How big one of its dots is on a screen.
  static double dotOn(Size size, double pixelRatio) =>
      math.max(1, (size.shortestSide * pixelRatio / 240).round()) / pixelRatio;

  /// Where along the top the pause button is clear of all of it: how far
  /// down its middle is, in dots.
  static double pauseDown(double dotsWide) => dotsWide >= 400
      ? 18
      : dotsWide >= 236
      ? 44
      : 70;

  /// Draws it over a picture [size] big; a dot is a whole number of the
  /// screen's own pixels ([pixelRatio] of them to a unit).
  void paint(
    Canvas c,
    Size size,
    Playing playing,
    double pixelRatio, [
    Panel? panel,
  ]) {
    _buttons.clear();
    final dot = dotOn(size, pixelRatio);
    if (playing case final StreetSession s) {
      _street(c, size, s, panel, dot);
      return;
    }
    final s = playing as PlaySession;
    if (s.goal != null) _clock(c, s.run.shown, s.run.last10, dot);
    _count(c, s.coins.worth, dot, under: s.goal != null);
    if (panel != null) {
      final run = s.run;
      _panel(
        c,
        size,
        panel,
        dot,
        [
          (run.late ? 'Late by' : 'Time left', run.shown),
          ('Coins', '${run.arrived ? run.coins : s.coins.worth}'),
          ('Points', '${run.points}'),
        ],
        run.grade,
        s.best?.grade,
        s.best?.points,
      );
      return;
    }
    final talk = s.talk;
    if (talk == null) {
      _mark(c, size, s, dot);
      return;
    }
    // The talk box: along the bottom, two lines and room.
    final wide = math.min(size.width - 16 * dot, 300 * dot);
    final high = (_line * 3 + 18) * dot;
    final box = Rect.fromLTWH(
      ((size.width - wide) / 2 / dot).roundToDouble() * dot,
      size.height - high - 8 * dot,
      wide,
      high,
    );
    _pieces['window_candy']!.drawOver(c, box, dot);
    final name = _text('Teacher', dot);
    final plate = Rect.fromLTWH(
      box.left + 10 * dot,
      box.top - (_cell - 1) * dot,
      name.width + 14 * dot,
      (_cell + 6) * dot,
    );
    _pieces['title_plate_candy']!.drawOver(c, plate, dot);
    name.paint(c, plate.topLeft + Offset(7 * dot, 3 * dot));
    _text(
      talk.line.text,
      dot,
      shown: talk.shown,
      wide: wide - 24 * dot,
      // (The window's own outline colour.)
      ink: const Color(0xFF3A1E4A),
    ).paint(c, box.topLeft + Offset(12 * dot, 11 * dot));
    if (talk.whole) {
      final a = _pieces['arrow_next_candy']!;
      a.drawAt(
        c,
        box.bottomRight - Offset(14 * dot, 6 * dot),
        dot,
        a.frameAt(_time),
      );
    }
  }

  TextPainter _text(
    String t,
    double dot, {
    int? shown,
    double wide = double.infinity,
    Color ink = const Color(0xFFFFFFFF),
  }) {
    final style = TextStyle(
      fontFamily: _family,
      fontSize: _cell * dot,
      height: _line / _cell,
      color: ink,
    );
    // (All of it is laid out, so a word never jumps to the next line.)
    return TextPainter(
      textDirection: TextDirection.ltr,
      text: TextSpan(
        style: style,
        children: [
          TextSpan(text: t.substring(0, shown ?? t.length)),
          if (shown != null)
            TextSpan(
              text: t.substring(shown),
              style: const TextStyle(color: Color(0x00000000)),
            ),
        ],
      ),
    )..layout(maxWidth: wide);
  }

  /// The time to the bell, on its plate.
  void _clock(Canvas c, String shown, bool red, double dot) {
    final at = Offset(8 * dot, 8 * dot);
    final plate = _pieces['race_stat_candy']!;
    plate.draw(c, at, dot, 2);
    final digits = _pieces[red ? 'digits_race_red' : 'digits_race']!;
    final glyphs = digits.about['glyphs']!;
    final list = glyphs is String
        ? glyphs.split('')
        : (glyphs as List).cast<String>();
    final widths = (digits.about['glyphWidths']! as List).cast<num>();
    final slot =
        ((plate.about['hud']! as Json)['slots']! as List).first as Json;
    final r = (slot['rect']! as List).cast<num>();
    var x = (r[0] + r[2]).toDouble();
    for (final g in shown.split('').reversed) {
      final i = list.indexOf(g);
      x -= widths[i] + 1;
      digits.draw(c, at + Offset(x * dot, r[1] * dot), dot, i);
    }
  }

  final _buttons = <Rect>[];

  /// Which of the window's buttons is at [p] (null: none).
  int? buttonAt(Offset p) {
    final i = _buttons.indexWhere((r) => r.contains(p));
    return i < 0 ? null : i;
  }

  static const _ink = Color(0xFF3A1E4A), _red = Color(0xFFC8203C);

  /// The window: paused, or the [rows] that made up the [grade].
  void _panel(
    Canvas c,
    Size size,
    Panel p,
    double dot,
    List<(String, String)> rows,
    Grade g,
    Grade? bestGrade,
    int? bestPoints,
  ) {
    double whole(double v) => (v / dot).roundToDouble() * dot;
    final graded = p.kind == PanelKind.graded;
    final wide = 190 * dot;
    // (Every row past the third makes it a line longer.)
    final more = (rows.length - 3) * 15.0;
    final high = (graded ? 156 + more : 74) * dot;
    final box = Rect.fromLTWH(
      whole((size.width - wide) / 2),
      whole((size.height - high) / 2),
      wide,
      high,
    );
    _pieces['window_candy']!.drawOver(c, box, dot);
    void middle(TextPainter t, double y) => t.paint(
      c,
      Offset(whole(box.center.dx - t.width / 2), box.top + y * dot),
    );
    void row(String name, String value, double y) {
      final left = box.left + 22 * dot, right = box.right - 22 * dot;
      _text(name, dot, ink: _ink).paint(c, Offset(left, box.top + y * dot));
      final v = _text(value, dot, ink: _ink);
      v.paint(c, Offset(whole(right - v.width), box.top + y * dot));
    }

    if (graded) {
      for (final (i, (name, value)) in rows.indexed) {
        row(name, value, 10 + i * 15);
      }
      if (p.age > 0.5) {
        final big = _text(
          g.name,
          dot * (g == Grade.detention ? 2 : 4),
          ink: _red,
        );
        middle(big, more + (g == Grade.detention ? 72 : 54));
      }
      if (bestGrade != null) {
        middle(
          _text('Best: ${bestGrade.name}, $bestPoints points', dot, ink: _ink),
          112 + more,
        );
      }
    } else {
      middle(_text('Paused', dot, ink: _ink), 8);
    }
    for (final (i, choice) in p.choices.indexed) {
      final r = Rect.fromLTWH(
        box.left + 45 * dot,
        box.top + (graded ? 130 + more : 26 + i * 22) * dot,
        100 * dot,
        20 * dot,
      );
      if (p.hears || !graded) {
        _buttons.add(r);
        _pieces['button_candy']!.drawOver(c, r, dot, i == p.chosen ? 1 : 0);
        final t = _text(Panel.words[choice]!, dot, ink: _ink);
        t.paint(c, Offset(whole(r.center.dx - t.width / 2), r.top + 3 * dot));
      }
    }
  }

  void _count(Canvas c, int worth, double dot, {bool under = true}) {
    final at = Offset(8 * dot, (under ? 37 : 8) * dot);
    _pieces['money_plate']!.draw(c, at, dot);
    _pieces['icon_money_2']!.draw(c, at, dot);
    final digits = _pieces['digits_hud']!;
    final glyphs = digits.about['glyphs']!;
    final widths = (digits.about['glyphWidths']! as List).cast<num>();
    final list = glyphs is String
        ? glyphs.split('')
        : (glyphs as List).cast<String>();
    final text = '$worth';
    // (Against the right of its field, 38 x 8 dots at 15, 3; the digits'
    // ink is in the middle of a frame 15 high.)
    var x = 15.0 + 37;
    for (final g in text.split('').reversed) {
      final i = list.indexOf(g);
      x -= widths[i];
      digits.draw(c, at + Offset(x * dot, 0), dot, i);
      x -= 1;
    }
  }

  /// Over the teacher's head: an arrow, or the talk mark in reach.
  void _mark(Canvas c, Size size, PlaySession s, double dot) {
    if (s.aim case final Castable aim) {
      final on = _onScreen(
        s.camera.camera,
        Vector3(aim.x, aim.y + 0.75, aim.z),
        size,
      );
      if (on != null) {
        final a = _pieces['arrow_target_candy']!;
        a.drawAt(
          c,
          Offset((on.dx / dot).round() * dot, (on.dy / dot).round() * dot),
          dot,
          a.frameAt(_time),
        );
      }
    }
    final p = s.teacher.root.position;
    final at = _onScreen(
      s.camera.camera,
      Vector3(p.x, p.y + s.teacher.height + 0.15, p.z),
      size,
    );
    if (at == null) return;
    final spot = Offset(
      (at.dx / dot).round() * dot,
      (at.dy / dot).round() * dot,
    );
    if (s.canTalk) {
      _pieces['icon_talk']!.draw(c, spot - Offset(8 * dot, 17 * dot), dot);
    } else if (!s.met) {
      final a = _pieces['arrow_target_candy']!;
      a.drawAt(c, spot, dot, a.frameAt(_time));
    }
  }

  /// The street: the clock, her coins, her health and whether she still
  /// has the toast, and where she is going.
  void _street(Canvas c, Size size, StreetSession s, Panel? panel, double dot) {
    final run = s.run;
    _clock(c, run.shown, run.last10, dot);
    _count(c, s.coins.worth, dot);
    // In the top right corner; a narrow screen has no room for it beside
    // the clock: under it, across from the coins.
    const wide = 76.0, high = 8.0;
    final across = (size.width / dot).floorToDouble();
    final right = (across - 8) * dot;
    final bar = Rect.fromLTWH(
      right - wide * dot,
      (across >= 290 ? 12 : 40) * dot,
      wide * dot,
      high * dot,
    );
    _pieces['bar_frame_candy']!.drawOver(c, bar, dot);
    final fill = _pieces['bar_fill']!;
    final long = ((wide - 4) * run.health / 100).ceilToDouble();
    if (long > 0) {
      final low = run.health <= 35;
      c.drawImageRect(
        fill.image,
        Rect.fromLTWH((low ? 1 : 0) * fill.wide, 0, fill.wide, fill.high),
        Rect.fromLTWH(
          bar.left + 2 * dot,
          bar.top + 2 * dot,
          long * dot,
          (high - 4) * dot,
        ),
        UiPiece._paint,
      );
    }
    // The toast; once she has lost it, it falls off the screen.
    final lost = s.toastLost ?? 0;
    if (lost < 1.2) {
      final t = s.toastPicture, w = t.width * dot;
      c
        ..save()
        ..translate(
          bar.left - w / 2 - 3 * dot - lost * 20 * dot,
          bar.center.dy + (lost * lost * 420 - lost * 90) * dot,
        )
        ..rotate(-lost * 5)
        ..drawImageRect(
          t,
          Rect.fromLTWH(0, 0, t.width * 1.0, t.height * 1.0),
          Rect.fromCenter(center: Offset.zero, width: w, height: w),
          UiPiece._paint,
        )
        ..restore();
    }
    if (panel != null) {
      _panel(
        c,
        size,
        panel,
        dot,
        [
          (run.late ? 'Late by' : 'Time left', run.shown),
          ('Health', '${run.health}'),
          ('Coins', '${run.arrived ? run.coins : s.coins.worth}'),
          ('Toast', run.toast ? 'Kept! +${StreetRun.forToast}' : 'Dropped'),
          ('Points', '${run.points}'),
        ],
        run.grade,
        s.best?.grade,
        s.best?.points,
      );
      return;
    }
    final on = _onScreen(
      s.camera.camera,
      Vector3(s.goal.x, s.goal.y + 2.2, s.goal.z),
      size,
    );
    if (on == null) return;
    final a = _pieces['arrow_target_candy']!;
    a.drawAt(
      c,
      Offset((on.dx / dot).round() * dot, (on.dy / dot).round() * dot),
      dot,
      a.frameAt(_time),
    );
  }

  static Offset? _onScreen(Camera cam, Vector3 p, Size size) {
    final v = p - cam.position;
    final f = cam.forward;
    final right = Vector3(math.cos(cam.yaw), 0, -math.sin(cam.yaw));
    final up = right.cross(f);
    final z = v.dot(f);
    if (z < 0.2) return null;
    final k = size.height / 2 / math.tan(cam.fov * math.pi / 360) / z;
    return Offset(
      size.width / 2 + v.dot(right) * k,
      size.height / 2 - v.dot(up) * k,
    );
  }
}

class HudPainter extends CustomPainter {
  HudPainter(
    this.hud,
    this.session,
    this.pixelRatio,
    Listenable tick, [
    this.panel,
  ]) : super(repaint: tick);
  final Panel? Function()? panel;
  final Hud hud;
  final Playing session;
  final double pixelRatio;

  @override
  void paint(Canvas canvas, Size size) =>
      hud.paint(canvas, size, session, pixelRatio, panel?.call());

  @override
  bool shouldRepaint(HudPainter old) => true;
}
