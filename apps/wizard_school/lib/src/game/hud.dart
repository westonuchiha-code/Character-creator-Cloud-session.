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
import '../sim/spell.dart' show Castable;
import 'play_session.dart';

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
  void drawOver(Canvas c, Rect r, double dot) {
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
          Rect.fromLTRB(xs[i], ys[j], xs[i + 1], ys[j + 1]),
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
    'icon_talk',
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

  /// Draws it over a picture [size] big; a dot is a whole number of the
  /// screen's own pixels ([pixelRatio] of them to a unit).
  void paint(Canvas c, Size size, PlaySession s, double pixelRatio) {
    final dot =
        math.max(1, (size.shortestSide * pixelRatio / 240).round()) /
        pixelRatio;
    _count(c, s, dot);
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

  void _count(Canvas c, PlaySession s, double dot) {
    final at = Offset(8 * dot, 8 * dot);
    _pieces['money_plate']!.draw(c, at, dot);
    _pieces['icon_money_2']!.draw(c, at, dot);
    final digits = _pieces['digits_hud']!;
    final glyphs = digits.about['glyphs']!;
    final widths = (digits.about['glyphWidths']! as List).cast<num>();
    final list = glyphs is String
        ? glyphs.split('')
        : (glyphs as List).cast<String>();
    final text = '${s.coins.worth}';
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
  HudPainter(this.hud, this.session, this.pixelRatio, Listenable tick)
    : super(repaint: tick);
  final Hud hud;
  final PlaySession session;
  final double pixelRatio;

  @override
  void paint(Canvas canvas, Size size) =>
      hud.paint(canvas, size, session, pixelRatio);

  @override
  bool shouldRepaint(HudPainter old) => true;
}
