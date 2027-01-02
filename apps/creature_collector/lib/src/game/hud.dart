/// What lies over the picture: the text box and its choices. All of it the
/// Game UI's pieces and our own font.
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/services.dart' show FontLoader;
import 'package:material_ui/material_ui.dart';

import '../exports/glb.dart' show Json;
import '../battle/battle.dart';
import '../battle/journal.dart';
import '../battle/monsters.dart' show Monster, kinds;
import '../battle/moves.dart';
import '../battle/team.dart' show commas, items;
import '../scene/battle_camera.dart' show Part;
import '../world/bag.dart' show moveRows;
import '../world/boxes.dart';
import '../world/clock.dart';
import 'battle_play.dart';
import 'ui_piece.dart';

class Hud {
  Hud._(this._pieces, this._cell, this._line, this._pictures);

  static const pieces = [
    'window', 'arrow_next', 'hand_theme', 'bar_frame', 'bar_fill', //
    'select_bar',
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
      {for (final n in pieces) n: await UiPiece.load(file, 'ui/$n')},
      of('info', 'size'),
      of('common', 'lineHeight'),
      await Pictures.load(file, 'ui/items'),
    );
  }

  static const _family = 'creature_dialog';
  static const _ink = Color(0xFFFFFFFF), _lit = Color(0xFFFFE27A);
  static const _shade = Color(0xFF10142C), _unsaid = Color(0x00000000);
  static const _rows = 3;
  final Map<String, UiPiece> _pieces;

  /// The letters' height and the lines' distance, in dots.
  final double _cell, _line;
  final Pictures _pictures;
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

  /// The box along the bottom of [size].
  Rect _frameOn(Size size, double dot, [int rows = _rows]) {
    double whole(double v) => (v / dot).roundToDouble() * dot;
    final wide = whole(math.min(300 * dot, size.width - 8 * dot));
    final high = (_line * rows + 16) * dot;
    return Rect.fromLTWH(
      whole((size.width - wide) / 2),
      whole(size.height - high - 4 * dot),
      wide,
      high,
    );
  }

  /// There is more: at the right end of [r]'s bottom.
  void _more(Canvas c, Rect r, double dot, double time) {
    final a = _pieces['arrow_next']!;
    final frames = (a.about['frameCount'] as int?) ?? 1;
    final fps = (a.about['fps'] as num?) ?? 6;
    a.draw(
      c,
      r.bottomRight - Offset(a.wide + 5, a.high + 4) * dot,
      dot,
      (time * fps).floor() % frames,
    );
  }

  void _hand(Canvas c, Offset tip, double dot, double time) {
    final hand = _pieces['hand_theme']!;
    final frames = (hand.about['frameCount'] as int?) ?? 1;
    hand.drawAt(c, tip, dot, (time * 6).floor() % frames);
  }

  /// How wide a plate is, dots: room for the longest name beside its level.
  late final double _plateWide = math.max(126, () {
    var most = 0.0;
    for (final k in kinds.values) {
      most = math.max(most, _wide(k.name, 1));
    }
    return (most + _wide('L100', 1)).ceilToDouble() + 22;
  }());

  /// Where the other's plate stands, and yours.
  (Rect, Rect) _plates(Size size, double dot) {
    double whole(double v) => (v / dot).roundToDouble() * dot;
    // (How much health the other has left is seen, not told.)
    final wide = _plateWide * dot, high = (_line * 2 + 16) * dot;
    return (
      Rect.fromLTWH(4 * dot, 4 * dot, wide, (_line + 18) * dot),
      Rect.fromLTWH(
        whole(size.width - wide - 4 * dot),
        whole(_frameOn(size, dot, 2).top - high - 2 * dot),
        wide,
        high,
      ),
    );
  }

  /// [parts] of [area] as parts of the whole [picture] it is in.
  static List<Part> inside(Size picture, Rect area, List<Part> parts) => [
    for (final p in parts)
      (
        left: (area.left + p.left * area.width) / picture.width,
        top: (area.top + p.top * area.height) / picture.height,
        right: (area.left + p.right * area.width) / picture.width,
        bottom: (area.top + p.bottom * area.height) / picture.height,
      ),
  ];

  /// What a fight's boxes cover of the picture.
  static List<Part> battleBoxes(Hud hud, Size size, double ratio) {
    final dot = dotOn(size, ratio);
    final (his, yours) = hud._plates(size, dot);
    return [
      for (final r in [his, yours, hud._frameOn(size, dot, 2)])
        (
          left: r.left / size.width,
          top: r.top / size.height,
          right: r.right / size.width,
          bottom: r.bottom / size.height,
        ),
    ];
  }

  /// Where a monster's page tells of it: over the picture, and under it.
  (Rect, Rect) _page(Size size, double dot, Paged page) {
    final three = _frameOn(size, dot);
    return (
      Rect.fromLTWH(three.left, 4 * dot, three.width, three.height),
      _frameOn(size, dot, page.under),
    );
  }

  /// What it says there: each line's start and its end.
  static (List<(String, String)>, List<(String, String)>) pageRows(Paged page) {
    final k = kinds[page.kind]!;
    final types = [for (final e in k.elements) e.label].join(', ');
    switch (page) {
      case Reading(:final whole):
        final homes = Journal.homesOf(page.kind);
        return (
          [
            ('${Journal.numberOf(page.kind)}  ${k.name}', types),
            (
              'Height: ${whole ? k.tall : '?'}   '
                  'Weight: ${whole ? '${commas(k.weight)} lb' : '?'}',
              '',
            ),
            ('Lives in: ${homes.isEmpty ? 'not known' : homes.join(', ')}', ''),
          ],
          [(whole ? k.about : 'Catch one to learn more about it.', '')],
        );
      case Looking(monster: final m, :final moves):
        final first = (m.name, 'L${m.level}');
        if (moves) {
          final next = m.level == Monster.levelMost
              ? 'none'
              : commas(Monster.learntAt(m.level + 1) - m.learnt);
          return (
            [
              first,
              ('Experience', commas(m.learnt)),
              ('To next level', next), //
            ],
            [for (final e in moveRows(m)) (e.what, e.much)],
          );
        }
        final sex = switch (m.girl) {
          null => '',
          true => 'girl, ',
          false => 'boy, ',
        };
        final state = m.up ? m.status?.label ?? 'well' : 'fainted';
        return (
          [
            (m.name, '${sex}L${m.level}'),
            (m.called == null ? 'Type' : k.name, types),
            ('Health ${m.hp}/${m.maxHp}', state),
          ],
          [
            ('Attack, defense', '${m.attack}, ${m.defence}'),
            (
              'Sp. attack, defense',
              '${m.specialAttack}, ${m.specialDefence}', //
            ),
            ('Speed', '${m.speed}'),
            ('Holds', items[m.held]?.name ?? 'nothing'),
          ],
        );
    }
  }

  void _rowsIn(
    Canvas c,
    Rect r,
    double dot,
    List<(String, String)> rows,
    Color end,
  ) {
    for (final (i, (a, b)) in rows.indexed) {
      final y = r.top + (8 + i * _line) * dot;
      _write(c, Offset(r.left + 10 * dot, y), dot, [(a, _ink)]);
      if (b.isEmpty) continue;
      _write(c, Offset(r.right - 10 * dot - _wide(b, dot), y), dot, [(b, end)]);
    }
  }

  /// How far [rows] reach past their room on [size], dots (0: not).
  double rowsOver(List<(String, String)> rows, Size size, double ratio) {
    final dot = dotOn(size, ratio), room = _frameOn(size, dot).width / dot - 20;
    var over = 0.0;
    for (final (a, b) in rows) {
      final words = (_wide(a, dot) + _wide(b, dot)) / dot;
      over = math.max(over, words + (b.isEmpty ? 0 : 6) - room);
    }
    return over;
  }

  static List<Part> pageBoxes(Hud hud, Size size, double ratio, Paged page) {
    final (over, under) = hud._page(size, dotOn(size, ratio), page);
    return [
      for (final r in [over, under])
        (
          left: r.left / size.width,
          top: r.top / size.height,
          right: r.right / size.width,
          bottom: r.bottom / size.height,
        ),
    ];
  }

  /// A fight: both monsters' names, levels and health, and at the bottom
  /// what is happening or your four moves.
  void paintBattle(
    Canvas c,
    Size size,
    double ratio,
    BattlePlay play,
    double time,
  ) {
    _choices.clear();
    final dot = dotOn(size, ratio), v = play.view;
    double whole(double v) => (v / dot).roundToDouble() * dot;
    final frame = _frameOn(size, dot, 2), window = _pieces['window']!;
    final (his, yours) = _plates(size, dot);
    if (play.box case final box?) return paint(c, size, ratio, box, time);
    if (!v.alone) {
      _plate(c, his, dot, play, Side.theirs);
      // (A list has its place, and tells as much.)
      if (!play.choosing || !play.lists) {
        _plate(c, yours, dot, play, Side.mine);
      }
    }
    if (v.grown case final g?) _numbers(c, frame, dot, g);
    window.drawOver(c, frame, dot);
    final at = frame.topLeft + Offset(10 * dot, 8 * dot);
    if (!play.choosing) {
      final line = v.line;
      _write(c, at, dot, [
        (line.substring(0, v.shown), _ink),
        (line.substring(v.shown), _unsaid),
      ], wide: frame.width - 20 * dot);
      return;
    }
    final list = play.picking;
    if (play.lists) {
      _write(c, at, dot, [(play.tells, _ink)], wide: frame.width - 20 * dot);
      _list(c, frame, dot, play.rows, play.chosen, time, play.things);
      return;
    }
    if (list == Picking.what) {
      final name = v.battle.monster(Side.mine).name;
      _write(c, at, dot, [
        ('What will $name do?', _ink),
      ], wide: frame.width / 2 - 16 * dot);
      final left = whole(frame.left + frame.width / 2);
      final wide = whole((frame.right - left - 6 * dot) / 2);
      for (final (i, w) in BattlePlay.whats.indexed) {
        final p = Offset(left + (i % 2) * wide, at.dy + (i ~/ 2) * _line * dot);
        _choices.add(Rect.fromLTWH(p.dx, p.dy, wide, _line * dot));
        _write(c, p + Offset(13 * dot, 0), dot, [(w, _ink)]);
        if (i == play.chosen) {
          _hand(c, p + Offset(11 * dot, whole(_line / 2 * dot)), dot, time);
        }
      }
      return;
    }
    final m = v.battle.monster(Side.mine);
    final (second, side) = moveColumns(m, frame.width, dot);
    for (final (i, id) in m.moveIds.indexed) {
      final p = at + Offset((i % 2) * second, (i ~/ 2) * _line * dot);
      final wide = i.isEven ? second : side - second - 3 * dot;
      _choices.add(Rect.fromLTWH(p.dx, p.dy, wide, _line * dot));
      _write(c, p + Offset(13 * dot, 0), dot, [
        (moves[id]!.name, m.left[i] > 0 ? _ink : _dull),
      ]);
      if (i == play.chosen) {
        _hand(c, p + Offset(11 * dot, whole(_line / 2 * dot)), dot, time);
      }
    }
    // What the one under the hand is, and how often it is left.
    final id = m.moveIds[play.chosen], move = moves[id]!;
    final right = at + Offset(side, 0);
    c.drawRect(
      Rect.fromLTWH(right.dx - 3 * dot, at.dy, dot, frame.height - 16 * dot),
      Paint()..color = const Color(0x80FFFFFF),
    );
    _write(c, right, dot, [(move.element.label, _lit)]);
    _write(c, right + Offset(0, _line * dot), dot, [
      ('${m.left[play.chosen]}/${move.uses}', _ink),
    ]);
  }

  /// Where the second column of [m]'s moves starts and where what is told of
  /// one does, in a box so [wide]: each as far along as the words need, and
  /// evenly where there is room.
  (double, double) moveColumns(Monster m, double wide, double dot) {
    double whole(double v) => (v / dot).floorToDouble() * dot;
    var first = 0.0, told = 0.0;
    for (final (i, id) in m.moveIds.indexed) {
      final move = moves[id]!;
      if (i.isEven) first = math.max(first, _wide(move.name, dot));
      told = math.max(
        told,
        math.max(
          _wide(move.element.label, dot),
          _wide('${move.uses}/${move.uses}', dot),
        ),
      );
    }
    final inside = wide - 16 * dot;
    final side = inside - told;
    // (13 for the hand, 4 between.)
    return (
      whole(math.max(first + 17 * dot, (side - 3 * dot) / 2)),
      whole(side),
    );
  }

  /// How wide a move's name is, dots.
  double nameWide(String move) => _wide(moves[move]!.name, 1);

  /// How far [m]'s moves reach past their room on [size], dots (0: not).
  double moveOver(Monster m, Size size, double ratio) {
    final dot = dotOn(size, ratio);
    final (second, side) = moveColumns(m, _frameOn(size, dot, 2).width, dot);
    var over = 0.0;
    for (final (i, id) in m.moveIds.indexed) {
      final wide = _wide(moves[id]!.name, dot);
      final room = i.isEven
          ? second - 13 * dot
          : side - 4 * dot - second - 13 * dot;
      over = math.max(over, (wide - room) / dot);
    }
    return over;
  }

  /// What it has come to with its new level, over your plate.
  void _numbers(Canvas c, Rect frame, double dot, Rose g) {
    final wide = 126 * dot, high = (_line * g.numbers.length + 14) * dot;
    final r = Rect.fromLTWH(
      frame.right - wide,
      frame.top - high - 2 * dot,
      wide,
      high,
    );
    _pieces['window']!.drawOver(c, r, dot);
    for (final (i, (what, now, by)) in g.numbers.indexed) {
      final y = r.top + (6 + i * _line) * dot;
      _write(c, Offset(r.left + 9 * dot, y), dot, [(what, _ink)]);
      final n = '$now', more = '+$by';
      _write(c, Offset(r.right - 40 * dot - _wide(n, dot), y), dot, [
        (n, _ink),
      ]);
      _write(c, Offset(r.right - 9 * dot - _wide(more, dot), y), dot, [
        (more, _lit),
      ]);
    }
  }

  /// As wide as its longest row needs (13 for the hand, 8 between).
  double listWide(List<Entry> all, double dot) {
    var most = 176.0;
    for (final (:what, :much, dull: _) in all) {
      final words = _wide(what, dot) + _wide(much, dot);
      most = math.max(most, (words / dot).ceil() + 36.0);
    }
    return most * dot;
  }

  /// A picture of [thing] in a window of its own, left of [corner].
  void _picture(Canvas c, Offset corner, double dot, String thing) {
    final from = _pictures.of(thing);
    if (from == null) return;
    final side = 44 * dot;
    final r = Rect.fromLTWH(corner.dx - side, corner.dy, side, side);
    _pieces['window']!.drawOver(c, r, dot);
    c.drawImageRect(
      _pictures.image,
      from,
      r.deflate(6 * dot),
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  /// Your monsters, or what is in the bag, above the words.
  void _list(
    Canvas c,
    Rect frame,
    double dot,
    List<Entry> all,
    int chosen,
    double time, [
    List<String?> things = const [],
  ]) {
    const most = 6;
    final n = all.length, rows = math.min(n, most);
    final from = math.min(
      math.max(0, chosen - most + 1),
      math.max(0, n - most),
    );
    final high = (_line * rows + 14) * dot, wide = listWide(all, dot);
    final r = Rect.fromLTWH(
      frame.right - wide,
      frame.top - high - 2 * dot,
      wide,
      high,
    );
    _pieces['window']!.drawOver(c, r, dot);
    if (things.elementAtOrNull(chosen) case final thing?) {
      _picture(c, r.topLeft - Offset(2 * dot, 0), dot, thing);
    }
    if (from + rows < n) {
      _more(
        c,
        r.translate(-(wide / dot / 2).floor() * dot, 3 * dot),
        dot,
        time,
      );
    }
    // (A tap picks by its place in the whole list.)
    for (var i = 0; i < from; i++) {
      _choices.add(Rect.zero);
    }
    for (var i = from; i < from + rows; i++) {
      final p = Offset(
        r.left + 7 * dot,
        r.top + (6 + (i - from) * _line) * dot,
      );
      _choices.add(Rect.fromLTWH(p.dx, p.dy, wide - 14 * dot, _line * dot));
      final (:what, :much, :dull) = all[i];
      final ink = dull ? _dull : _ink;
      _write(c, p + Offset(13 * dot, 0), dot, [(what, ink)]);
      _write(c, Offset(r.right - 8 * dot - _wide(much, dot), p.dy), dot, [
        (much, ink),
      ]);
      if (i == chosen) {
        _hand(
          c,
          p + Offset(11 * dot, (_line / 2).roundToDouble() * dot),
          dot,
          time,
        );
      }
    }
  }

  static const _dull = Color(0xFF8890B8);

  void _plate(Canvas c, Rect r, double dot, BattlePlay play, Side side) {
    final v = play.view, m = v.there[side]!;
    _pieces['window']!.drawOver(c, r, dot);
    final at = r.topLeft + Offset(8 * dot, 5 * dot);
    _write(c, at, dot, [(m.name, _ink)]);
    final level = 'L${v.level[side]}';
    _write(c, Offset(r.right - 8 * dot - _wide(level, dot), at.dy), dot, [
      (level, _lit),
    ]);
    final share = v.hp[side]! / v.whole[side]!;
    final bar = Rect.fromLTWH(
      at.dx,
      at.dy + (_line + 1) * dot,
      r.width - 16 * dot,
      8 * dot,
    );
    _pieces['bar_frame']!.drawOver(c, bar, dot);
    final full = ((bar.width / dot - 4) * share).ceil();
    if (full > 0) {
      _pieces['bar_fill']!.drawOver(
        c,
        Rect.fromLTWH(
          bar.left + 2 * dot,
          bar.top + 2 * dot,
          full * dot,
          4 * dot,
        ),
        dot,
        share > 0.25 ? 0 : 1,
      );
    }
    final y = bar.bottom;
    if (v.statusOf(side) case final Status s?) {
      // (Under your plate's bar; on the other's hanging below it.)
      _write(c, Offset(at.dx, y + (side == Side.theirs ? 5 * dot : 0)), dot, [
        (s.label, _ill),
      ]);
    }
    if (side == Side.theirs) return;
    final left = '${v.hp[side]!.ceil()}/${v.whole[side]}';
    _write(c, Offset(r.right - 8 * dot - _wide(left, dot), y), dot, [
      (left, _ink),
    ]);
  }

  static const _ill = Color(0xFFD9A0FF);

  /// Paints [box] at the bottom of [size]; [time]: for what blinks and bobs.
  void paint(Canvas c, Size size, double ratio, Box? box, double time) {
    _choices.clear();
    if (box == null) return;
    final dot = dotOn(size, ratio);
    double whole(double v) => (v / dot).roundToDouble() * dot;
    final frame = _frameOn(size, dot, box is Paged ? box.under : _rows);
    final window = _pieces['window']!..drawOver(c, frame, dot);
    final at = frame.topLeft + Offset(10 * dot, 8 * dot);
    final room = frame.width - 20 * dot;
    switch (box) {
      case Saying():
        _write(c, at, dot, [
          (box.page.substring(0, box.shown), _ink),
          (box.page.substring(box.shown), _unsaid),
        ], wide: room);
        if (box.whole) {
          _more(c, frame, dot, time);
        }
      case Listing():
        _write(c, at, dot, [(box.tells(box.chosen), _ink)], wide: room);
        _list(c, frame, dot, box.rows, box.chosen, time, box.things);
      case Paged():
        final over = _page(size, dot, box).$1;
        window.drawOver(c, over, dot);
        final (up, down) = pageRows(box);
        _rowsIn(c, over, dot, up, _lit);
        if (box is Reading) {
          _write(c, at, dot, [(down.single.$1, _ink)], wide: room);
        } else {
          _rowsIn(c, frame, dot, down, _ink);
        }
      case Counting():
        _write(c, at, dot, [
          ('${box.question}\n', _ink),
          ('x${box.n}', time % 0.8 < 0.55 ? _lit : _ink),
        ], wide: room);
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
            _hand(
              c,
              Offset(list.left + 22 * dot, whole(y + _line * dot / 2)),
              dot,
              time,
            );
          }
        }
      case Spelling():
        _write(c, at, dot, [
          ('${box.question}\n', _ink),
          (box.name, _lit),
          (
            time % 0.8 < 0.55 && box.name.length < Spelling.longest ? '_' : '',
            _lit,
          ),
        ], wide: room);
        final h = (_line * 4 + 14) * dot;
        final sheet = Rect.fromLTWH(
          frame.left,
          whole(frame.top - h - 2 * dot),
          frame.width,
          h,
        );
        window.drawOver(c, sheet, dot);
        final left = sheet.left + 14 * dot;
        final cell = whole((sheet.width - 20 * dot) / Spelling.across);
        for (var i = 0; i < Spelling.count; i++) {
          final below = i >= Spelling.shift;
          final row = below ? 3 : i ~/ Spelling.across;
          final col = below
              ? const [0, 4, 7][i - Spelling.shift]
              : i % Spelling.across;
          final p = Offset(
            left + col * cell,
            sheet.top + (6 + row * _line + (below ? 2 : 0)) * dot,
          );
          _choices.add(
            Rect.fromLTWH(
              p.dx - 4 * dot,
              p.dy,
              cell * (below ? 3 : 1),
              _line * dot,
            ),
          );
          final what = switch (i) {
            Spelling.shift => box.small ? 'ABC' : 'abc',
            Spelling.erase => 'Back',
            Spelling.finish => 'Done',
            _ => box.letter(i),
          };
          if (i == box.chosen) {
            final r = Rect.fromLTWH(
              p.dx - 4 * dot,
              p.dy + dot,
              _wide(what, dot) + 8 * dot,
              _line * dot,
            );
            _pieces['select_bar']!.drawOver(c, r, dot);
          }
          _write(c, p, dot, [
            (what == ' ' ? '_' : what, i == box.chosen ? _lit : _ink),
          ]);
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
    this.battle,
    this.black,
    this.time,
    this.ratio,
    this.area,
    Listenable t,
  ) : super(repaint: t);
  final Hud hud;
  final Box? Function() box;
  final BattlePlay? Function() battle;
  final double Function() black, time;
  final double ratio;

  /// Where on the picture the boxes go (null: anywhere).
  final Rect? area;

  @override
  void paint(Canvas canvas, Size size) {
    final fight = battle(), at = area ?? Offset.zero & size;
    void put(void Function() boxes) {
      canvas
        ..save()
        ..translate(at.left, at.top);
      boxes();
      canvas.restore();
    }

    if (fight != null) {
      put(() => hud.paintBattle(canvas, at.size, ratio, fight, time()));
    }
    final b = black();
    if (b > 0) {
      canvas.drawRect(
        Offset.zero & size,
        Paint()..color = Color.fromRGBO(0, 0, 0, b),
      );
    }
    if (fight == null) {
      put(() => hud.paint(canvas, at.size, ratio, box(), time()));
    }
  }

  @override
  bool shouldRepaint(HudPainter old) => true;
}
