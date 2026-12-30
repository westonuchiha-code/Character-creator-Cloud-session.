/// The racing HUD on the drive screen: each piece of the look's style in
/// its place, filled from [HudValues] as its own `.ui.json` says. A piece
/// is drawn again only when what it shows has changed.
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../exports/ui_export.dart';
import '../sim/vec.dart';
import 'hud_layout.dart';
import 'kit_widgets.dart' show paintFrame;
import 'ui_kit.dart';

/// What the drive tells the HUD, filled in each frame.
class HudValues {
  double speedKmh = 0;

  /// The lap being driven, counted from one.
  int lap = 1;

  /// Seconds on it, the best lap's and the last one's (null: none yet).
  double now = 0;
  double? best, last;

  /// How much push a drift has built, or has left while it pushes.
  double boost = 0;

  /// Whether there is a push at all (its bar is not shown without).
  bool boosts = true;
  bool boosting = false;

  /// The car on the course: where, the way it faces, and how far round
  /// the lap (0..1).
  Vec3 at = Vec3.zero;
  double yaw = 0, round = 0;
}

/// The course's middle line from above, for the maps.
class HudCourse {
  HudCourse(List<Vec3> points, {required this.closed})
    : line = _thin(points),
      start = points.first {
    var a = Offset(line.first.dx, line.first.dy), b = a;
    for (final p in line) {
      a = Offset(math.min(a.dx, p.dx), math.min(a.dy, p.dy));
      b = Offset(math.max(b.dx, p.dx), math.max(b.dy, p.dy));
    }
    bounds = Rect.fromPoints(a, b);
    path = Path()..addPolygon(line, closed);
  }

  /// Metres: x to the right, z down the picture (north is -z).
  final List<Offset> line;
  final Vec3 start;
  final bool closed;
  late final Rect bounds;
  late final Path path;

  /// The points that matter: straight runs keep only their ends.
  static List<Offset> _thin(List<Vec3> p) {
    final all = [for (final v in p) Offset(v.x, v.z)];
    final out = [all.first];
    for (var i = 1; i < all.length - 1; i++) {
      final a = all[i] - out.last, b = all[i + 1] - all[i];
      final off =
          (a.dx * b.dy - a.dy * b.dx).abs() / math.max(b.distance, 1e-6);
      if (off > 0.15 || a.distance > 40) out.add(all[i]);
    }
    return out..add(all.last);
  }
}

/// Seconds as a style writes them (`1:17.42`).
String hudTime(double seconds) {
  final cs = (seconds * 100).floor();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${cs ~/ 6000}:${two(cs ~/ 100 % 60)}.${two(cs % 100)}';
}

class HudView extends StatefulWidget {
  const HudView({
    super.key,
    required this.kit,
    required this.values,
    required this.tick,
    this.course,
    this.touch = false,
    this.taken = const [],
  });

  final UiKit kit;
  final HudValues values;

  /// Told when [values] have been filled in again.
  final Listenable tick;

  /// The track's line (null: no laps here, and nothing of a race is
  /// shown).
  final HudCourse? course;

  /// The touch controls are on the screen: every piece goes where the style
  /// has room for it beside them.
  final bool touch;

  /// Places on the screen that are not free (in this widget's space).
  final List<Rect> taken;

  @override
  State<HudView> createState() => HudViewState();
}

class HudViewState extends State<HudView> {
  HudRoom _room = HudRoom.plain;
  late List<HudItem> _plan = _planOf();
  List<HudPlaced> placed = const [];
  Object? _laidFor;

  List<HudItem> _planOf() {
    final kit = widget.kit;
    return hudPlan(
      kit.style,
      (id) => kit.maybe(id)?.file,
      (id, frame) => _inkOf(kit.piece(id), frame),
      laps: widget.course != null,
      room: _room,
      // (A run from a start to a finish has no laps to count.)
    )..removeWhere(
      (i) => i.shows == HudShows.lap && !(widget.course?.closed ?? true),
    );
  }

  /// What of a piece is seen: its picture, what lights up in it, and what
  /// the game writes on it.
  static Rect _inkOf(KitPiece p, String? frame) {
    final i = frame == null
        ? 0
        : p.file.frame(frame) ?? p.file.frame('${frame}_back') ?? 0;
    var ink = p.ink(i);
    if (p.file.gauge?.bar ?? false) ink = ink.expandToInclude(p.ink(1));
    for (final s in p.file.slots) {
      final (x, y, w, h) = s.rect;
      ink = ink.expandToInclude(Rect.fromLTWH(x, y, w, h));
    }
    return ink;
  }

  @override
  void didUpdateWidget(HudView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.kit != widget.kit || oldWidget.course != widget.course) {
      _plan = _planOf();
      _laidFor = null;
    }
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final media = MediaQuery.of(context);
      final pad = media.padding;
      final room = widget.touch
          ? HudRoom.forTouch(box.maxWidth, box.maxHeight)
          : HudRoom.plain;
      if (room != _room) {
        _room = room;
        _plan = _planOf();
        _laidFor = null;
      }
      final key = (
        box.biggest,
        media.devicePixelRatio,
        pad,
        widget.taken.join(),
      );
      if (_laidFor != key) {
        _laidFor = key;
        placed = layOutHud(
          _plan,
          designHeight: widget.kit.style.designHeight,
          screen: box.biggest,
          ratio: media.devicePixelRatio,
          pixels: widget.kit.hud('speedo')!.file.nearest,
          room: room,
          taken: widget.taken,
          safe: EdgeInsetsLike(
            left: pad.left,
            top: pad.top,
            right: pad.right,
            bottom: pad.bottom,
          ),
        );
      }
      return IgnorePointer(
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            for (final p in placed)
              Positioned.fromRect(
                rect: p.rect,
                child: Opacity(
                  opacity: p.item.line.opacity,
                  child: HudPieceView(
                    key: ValueKey((p.item.shows, p.item.line.kind)),
                    kit: widget.kit,
                    placed: p,
                    values: widget.values,
                    tick: widget.tick,
                    course: widget.course,
                  ),
                ),
              ),
          ],
        ),
      );
    },
  );
}

/// One piece: its painter hears [tick], and paints when what it shows is
/// not what it showed.
class HudPieceView extends StatefulWidget {
  const HudPieceView({
    super.key,
    required this.kit,
    required this.placed,
    required this.values,
    required this.tick,
    this.course,
  });
  final UiKit kit;
  final HudPlaced placed;
  final HudValues values;
  final Listenable tick;
  final HudCourse? course;

  @override
  State<HudPieceView> createState() => HudPieceViewState();
}

class HudPieceViewState extends State<HudPieceView> {
  final _again = ValueNotifier<int>(0);
  late Object _shown = _state();

  /// Times it was drawn anew (tests).
  int get repaints => _again.value;

  @override
  void initState() {
    super.initState();
    widget.tick.addListener(_tick);
  }

  @override
  void didUpdateWidget(HudPieceView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tick != widget.tick) {
      oldWidget.tick.removeListener(_tick);
      widget.tick.addListener(_tick);
    }
  }

  @override
  void dispose() {
    widget.tick.removeListener(_tick);
    _again.dispose();
    super.dispose();
  }

  void _tick() {
    final now = _state();
    if (now == _shown) return;
    _shown = now;
    _again.value++;
  }

  /// What the piece shows now, no finer than can be seen.
  Object _state() {
    final v = widget.values;
    final item = widget.placed.item;
    final file = widget.kit.piece(item.line.id).file;
    final gauge = file.gauge;
    switch (item.shows) {
      case HudShows.speed:
        final share = gauge?.share(v.speedKmh, item.line.frame) ?? 0;
        return (v.speedKmh.round(), (share * 400).round());
      case HudShows.lap:
        return v.lap;
      case HudShows.now:
        return (v.now * 100).floor();
      case HudShows.best:
        return v.best ?? -1;
      case HudShows.last:
        return (v.last ?? -1, v.lap);
      case HudShows.boost:
        if (!v.boosts) return 0;
        return (((gauge?.share(v.boost) ?? v.boost) * 100).round(), v.boosting);
      case HudShows.map:
        if (item.line.kind == 'map_line') return (v.round * 400).round();
        return (
          (v.at.x * 4).round(),
          (v.at.z * 4).round(),
          (v.yaw * 60).round(),
        );
    }
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      size: Size.infinite,
      painter: _HudPainter(
        widget.kit,
        widget.placed,
        widget.values,
        widget.course,
        _again,
      ),
    ),
  );
}

class _HudPainter extends CustomPainter {
  _HudPainter(this.kit, this.placed, this.v, this.course, Listenable again)
    : super(repaint: again);
  final UiKit kit;
  final HudPlaced placed;
  final HudValues v;
  final HudCourse? course;

  @override
  bool shouldRepaint(_HudPainter o) =>
      o.kit != kit || o.placed != placed || o.course != course;

  @override
  void paint(Canvas canvas, Size size) {
    final line = placed.item.line;
    final p = kit.piece(line.id);
    canvas.scale(placed.dot);
    switch (placed.item.shows) {
      case HudShows.speed:
        _gauge(canvas, p, line.frame ?? 'kmh', v.speedKmh);
        _write(canvas, p, line.frame, {
          'speed': '${v.speedKmh.round().clamp(0, 999)}',
        });
      case HudShows.lap:
        _frame(canvas, p, p.file.frame('normal') ?? 0);
        _write(canvas, p, 'normal', {'lap': '${v.lap}'});
      case HudShows.now:
        _time(canvas, p, line.frame, v.now);
      case HudShows.best:
        if (v.best case final double t) _time(canvas, p, 'best', t);
      case HudShows.last:
        if (v.last case final double t when line.kind == 'time') {
          _time(canvas, p, line.frame, t);
        } else if (v.last case final double t) {
          final f = t == v.best ? 'best' : 'lap';
          _frame(canvas, p, p.file.frame(f) ?? 0);
          _write(canvas, p, f, {'lap': '${v.lap - 1}', 'time': hudTime(t)});
        }
      case HudShows.boost:
        if (v.boosts) _boost(canvas, p);
      case HudShows.map:
        if (line.kind == 'map_line') {
          _mapLine(canvas, p);
        } else {
          _map(canvas, p, line.frame);
        }
    }
  }

  void _frame(Canvas canvas, KitPiece p, int i) =>
      paintFrame(canvas, p, i, Offset.zero & p.size);

  void _time(Canvas canvas, KitPiece p, String? frame, double t) {
    _frame(canvas, p, p.file.frame(frame ?? '') ?? 0);
    _write(canvas, p, frame, {'time': hudTime(t)});
  }

  void _write(
    Canvas canvas,
    KitPiece p,
    String? frame,
    Map<String, String> say,
  ) {
    for (final s in p.file.slots) {
      final text = say[s.name];
      final font = kit.maybe(s.font);
      if (text == null || font == null) continue;
      final f = font.file;
      final (x, y, w, h) = s.rect;
      final wide = f.textWidth(text);
      // (Wider than its place: drawn as much smaller.)
      final k = math.min(1.0, w / wide);
      var pen =
          x +
          switch (s.align) {
            'right' => w - wide * k,
            'center' => (w - wide * k) / 2,
            _ => 0.0,
          };
      final (ox, oy) = f.origin;
      // The letters' height in the middle of the slot.
      var top =
          y + (h - (f.hud['origin'] == null ? f.height : f.capHeight) * k) / 2;
      if (f.nearest) {
        pen = pen.roundToDouble();
        top = top.roundToDouble();
      }
      final colour = p.file.slotColour(s, frame);
      final ink = colour == null ? null : Color(colour);
      for (final c in text.split('')) {
        if (f.glyph(c) case final int g) {
          paintFrame(
            canvas,
            font,
            g,
            Rect.fromLTWH(
              pen - ox * k,
              top - oy * k,
              f.width * k,
              f.height * k,
            ),
            tint: ink,
          );
        }
        pen += f.advance(c) * k;
      }
    }
  }

  /// A face, then its needle or the lit part of it up to [value].
  void _gauge(Canvas canvas, KitPiece p, String unit, double value) {
    final face = p.file.frame(unit) ?? 0;
    _frame(canvas, p, face);
    final g = p.file.gauge;
    if (g == null) return;
    final share = g.share(value, unit);
    if (kit.maybe(g.needle) case final KitPiece n) {
      final (cx, cy) = g.centre;
      final (nx, ny) = n.file.pivot;
      canvas
        ..save()
        ..translate(cx, cy)
        ..rotate((g.zeroAngle + g.sweep * share) * math.pi / 180);
      paintFrame(canvas, n, 0, Offset(-nx, -ny) & n.size);
      canvas.restore();
      return;
    }
    if (p.file.frame('${unit}_lit') case final int lit) {
      _lit(canvas, p, lit, share);
    }
  }

  /// The part of the frame [lit] up to [share] of the gauge.
  void _lit(Canvas canvas, KitPiece p, int lit, double share) {
    if (share <= 0) return;
    final g = p.file.gauge!;
    canvas.save();
    if (g.bar) {
      final (x, y, w, h) = g.fill;
      canvas.clipRect(switch (g.grow) {
        'left' => Rect.fromLTRB(x + w * (1 - share), y, x + w, y + h),
        'up' => Rect.fromLTRB(x, y + h * (1 - share), x + w, y + h),
        'down' => Rect.fromLTWH(x, y, w, h * share),
        _ => Rect.fromLTWH(x, y, w * share, h),
      });
    } else {
      final (cx, cy) = g.centre;
      canvas.clipPath(
        Path()
          ..moveTo(cx, cy)
          ..arcTo(
            Rect.fromCircle(center: Offset(cx, cy), radius: p.size.longestSide),
            g.zeroAngle * math.pi / 180,
            g.sweep * share * math.pi / 180,
            false,
          )
          ..close(),
      );
    }
    _frame(canvas, p, lit);
    canvas.restore();
  }

  void _boost(Canvas canvas, KitPiece p) {
    if (p.file.gauge == null) {
      // Retro Pixel: a frame a tenth, and the same meter burning.
      final burn = kit.style
          .also('boost')
          .where((id) => id.endsWith('burn'))
          .firstOrNull;
      final show = v.boosting ? kit.maybe(burn) ?? p : p;
      _frame(canvas, show, (v.boost * (show.file.count - 1)).round());
      return;
    }
    _frame(canvas, p, p.file.frame('track') ?? 0);
    final share = p.file.gauge!.share(v.boost);
    final lit = v.boosting ? 'burn' : (share >= 1 ? 'ready' : 'lit');
    _lit(canvas, p, p.file.frame(lit) ?? 1, share);
  }

  /// The marker pieces a map names, by what their names end in.
  KitPiece? _marker(KitPiece p, String kind) => kit.maybe(
    ((p.file.hud['markers'] as List?) ?? const [])
        .cast<String>()
        .where((m) => m.endsWith(kind))
        .firstOrNull,
  );

  /// A marker with its pivot on [at], turned [turn] radians from
  /// pointing up.
  void _mark(
    Canvas canvas,
    KitPiece m,
    Offset at, {
    double turn = 0,
    int i = 0,
  }) {
    var frame = i;
    // (Pixel markers come drawn in every heading.)
    if (m.file.hud['stepDegrees'] case final num step) {
      frame = (turn * 180 / math.pi / step).round() % m.file.count;
      turn = 0;
    } else if (m.file.hud['turns'] != true) {
      turn = 0;
    }
    final (px, py) = m.file.pivot;
    canvas
      ..save()
      ..translate(at.dx, at.dy)
      ..rotate(turn);
    paintFrame(canvas, m, frame, Offset(-px, -py) & m.size);
    canvas.restore();
  }

  void _mapLine(Canvas canvas, KitPiece p) {
    _frame(canvas, p, 0);
    var from = const Offset(0, 0), to = const Offset(0, 0);
    if (p.file.gauge case final UiGauge g) {
      _lit(canvas, p, p.file.frame('lit') ?? 1, v.round);
      final (x, y, w, h) = g.fill;
      from = Offset(x, y + h / 2);
      to = Offset(x + w, y + h / 2);
    } else if (p.file.hud['line'] case final Map l) {
      Offset point(Object? v) =>
          Offset(((v! as List)[0] as num) + 0.5, ((v as List)[1] as num) + 0.5);
      from = point(l['from']);
      to = point(l['to']);
    }
    if (_marker(p, 'checkpoint') case final KitPiece m) {
      _mark(canvas, m, to, i: m.file.frame('finish') ?? 0);
    }
    if (_marker(p, 'player') case final KitPiece m) {
      _mark(canvas, m, Offset.lerp(from, to, v.round)!, turn: math.pi / 2);
    }
  }

  void _map(Canvas canvas, KitPiece p, String? frame) {
    final c = course;
    final map = UiMap.of(p.file.hud, frame);
    if (c == null || map == null) return;
    int named(String n) => p.file.frame('${frame}_$n') ?? p.file.frame(n) ?? 0;
    _frame(canvas, p, named('back'));
    final (cx, cy) = map.centre;
    final (rx, ry) = map.radii;
    final area = Rect.fromCenter(
      center: Offset(cx, cy),
      width: rx * 2,
      height: ry * 2,
    );
    canvas.save();
    if (map.round) {
      canvas.clipPath(Path()..addOval(area));
    } else if (map.cornerCut > 0) {
      canvas.clipPath(Path()..addPolygon(_cut(area, map.cornerCut), true));
    } else {
      canvas.clipRect(area);
    }
    // From metres to the map's dots.
    final heading = math.pi - v.yaw;
    final at = Offset(v.at.x, v.at.z);
    final to = Matrix4.identity();
    var turn = heading;
    if (map.whole) {
      final b = c.bounds;
      final room = map.round ? 0.68 : 0.86;
      final k = math.min(
        rx * 2 * room / math.max(b.width, 1),
        ry * 2 * room / math.max(b.height, 1),
      );
      to
        ..translateByDouble(cx, cy, 0, 1)
        ..scaleByDouble(k, k, 1, 1)
        ..translateByDouble(-b.center.dx, -b.center.dy, 0, 1);
    } else {
      // A close view: about 90 m to each side, the car under the middle.
      final k = rx / 90;
      to
        ..translateByDouble(cx, cy + ry * 0.3, 0, 1)
        ..scaleByDouble(k, k * (map.tilted ? ry / rx : 1), 1, 1);
      if (map.turns) {
        to.rotateZ(-heading);
        turn = 0;
      }
      to.translateByDouble(-at.dx, -at.dy, 0, 1);
    }
    Offset put(Offset m) => MatrixUtils.transformPoint(to, m);
    final road = c.path.transform(to.storage);
    final (wide, ink) =
        map.line ?? (math.max(2, rx * 0.1), kit.inkOn(p.middles[0]));
    if (map.dots case final double grid) {
      _dots(canvas, c, put, grid, Color(ink));
    } else {
      void stroke(double w, int colour) {
        if (w <= 0) return;
        canvas.drawPath(
          road,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = w
            ..strokeJoin = StrokeJoin.round
            ..strokeCap = StrokeCap.round
            ..isAntiAlias = !p.file.nearest
            ..color = Color(colour),
        );
      }

      if (map.casing case (final double w, final int colour)) {
        stroke(w, colour);
      }
      stroke(wide.toDouble(), ink);
    }
    if (_marker(p, 'checkpoint') case final KitPiece m) {
      _mark(
        canvas,
        m,
        put(Offset(c.start.x, c.start.z)),
        i: m.file.frame('finish') ?? 0,
      );
    }
    canvas.restore();
    if (_marker(p, 'player') case final KitPiece m) {
      _mark(canvas, m, put(at), turn: turn);
    }
    _frame(canvas, p, named('ring'));
  }

  static List<Offset> _cut(Rect r, double c) => [
    Offset(r.left + c, r.top),
    Offset(r.right - c, r.top),
    Offset(r.right, r.top + c),
    Offset(r.right, r.bottom - c),
    Offset(r.right - c, r.bottom),
    Offset(r.left + c, r.bottom),
    Offset(r.left, r.bottom - c),
    Offset(r.left, r.top + c),
  ];

  /// The course as dots on a grid.
  static void _dots(
    Canvas canvas,
    HudCourse c,
    Offset Function(Offset) put,
    double grid,
    Color ink,
  ) {
    final cells = <(int, int)>{};
    final n = c.line.length;
    for (var i = 0; i < (c.closed ? n : n - 1); i++) {
      final a = put(c.line[i]), b = put(c.line[(i + 1) % n]);
      final steps = math.max(1, ((b - a).distance / grid * 2).ceil());
      for (var k = 0; k < steps; k++) {
        final p = Offset.lerp(a, b, k / steps)!;
        cells.add(((p.dx / grid).round(), (p.dy / grid).round()));
      }
    }
    final paint = Paint()..color = ink;
    for (final (x, y) in cells) {
      canvas.drawRect(
        Rect.fromLTWH(x * grid - 2, y * grid - 2, grid - 1, grid - 1),
        paint,
      );
    }
  }
}
