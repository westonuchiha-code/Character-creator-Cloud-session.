// A curve drawn by hand: drag its points, tap the empty part to add one, or
// set one exactly underneath.
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:synth_engine/synth_engine.dart';

import '../controller.dart';
import 'look.dart';
import 'watch.dart';

/// Ready-made shapes: where each point is and how high.
const shapes = <String, List<(double, double)>>{
  'Swell': [(0, -1), (0.6, 1), (1, 0)],
  'Hit': [(0, 1), (0.12, 0.2), (1, 0)],
  'Two hits': [(0, 1), (0.2, -0.4), (0.3, 0.8), (1, -1)],
  'Bounce': [
    (0, 1), (0.3, -1), (0.31, 0.6), (0.55, -1), //
    (0.56, 0.3), (0.75, -1), (0.76, 0), (1, -1),
  ],
  'Growing shake': [
    (0, 0), (0.2, 0.15), (0.35, -0.25), (0.5, 0.4), //
    (0.65, -0.6), (0.8, 0.8), (0.9, -1), (1, 1),
  ],
  'Stairs': [(0, -1), (0.25, -0.5), (0.5, 0), (0.75, 0.5), (1, 1)],
};

class DrawnCurve extends StatefulWidget {
  const DrawnCurve({
    super.key,
    required this.c,
    required this.id,
    required this.color,
  });

  final SynthController c;

  /// `draw1` or `draw2`.
  final String id;
  final Color color;

  @override
  State<DrawnCurve> createState() => _DrawnCurveState();
}

class _DrawnCurveState extends State<DrawnCurve> {
  /// Room round the curve, so that its ends can be held.
  static const _edge = 14.0;

  int _point = 0;
  bool _dragging = false;

  SynthController get _c => widget.c;
  int get _count => _c['${widget.id}.points'].round();
  int get _chosen => _point.clamp(0, _count - 1);

  List<(double, double)> get _points {
    final n = _count;
    final x = drawnPlaces([
      for (var i = 1; i < n; i++) _c['${widget.id}.wide$i'],
    ]);
    return [
      for (var i = 0; i < n; i++) (x[i], _c['${widget.id}.point${i + 1}']),
    ];
  }

  Map<String, double> _as(List<(double, double)> points) {
    final wide = drawnWidths([for (final p in points) p.$1]);
    return {
      '${widget.id}.points': points.length.toDouble(),
      // What is past the last point goes back to how it was.
      for (var i = 0; i < mostPoints; i++) ...{
        '${widget.id}.point${i + 1}': i < points.length ? points[i].$2 : 0,
        '${widget.id}.wide${i + 1}': i < wide.length ? wide[i] : 1,
      },
    };
  }

  (double, double) _place(Offset o, Size size) {
    final y = 1 - 2 * ((o.dy - _edge) / (size.height - 2 * _edge));
    return (
      ((o.dx - _edge) / (size.width - 2 * _edge)).clamp(0.0, 1.0),
      // Easy to hit: the middle.
      y.abs() < 0.06 ? 0 : (y.clamp(-1.0, 1.0) * 100).round() / 100,
    );
  }

  /// Takes hold of the point under the finger, or puts one there.
  void _take(Offset o, Size size) {
    final points = _points;
    var near = 0;
    var best = double.infinity;
    for (final (i, p) in points.indexed) {
      final d = (_spot(p, size) - o).distance;
      if (d < best) (near, best) = (i, d);
    }
    if (best > 30 && points.length < mostPoints) {
      final at = _place(o, size);
      final i = points.indexWhere((p) => p.$1 > at.$1);
      near = i < 1 ? points.length - 1 : i;
      final stay = '${widget.id}.stay';
      _c.turnMany('draw ${widget.id}', {
        ..._as([...points]..insert(near, at)),
        // It goes on waiting at the point it waited at.
        if (_c[stay].round() > near) stay: _c[stay] + 1,
      });
    } else if (best > 30) {
      return;
    }
    HapticFeedback.selectionClick();
    _dragging = true;
    setState(() => _point = near);
  }

  void _move(Offset o, Size size) {
    if (!_dragging) return;
    final points = _points, i = _chosen;
    final (x, y) = _place(o, size);
    const gap = 0.006;
    points[i] = (
      i == 0
          ? 0
          : i == points.length - 1
          ? 1
          : x.clamp(
              points[i - 1].$1 + gap,
              (points[i + 1].$1 - gap).clamp(points[i - 1].$1 + gap, 1.0),
            ),
      y,
    );
    _c.turnMany('draw ${widget.id}', _as(points));
  }

  void _drop() {
    _dragging = false;
    _c.letGo();
  }

  void _nudge(int by) {
    final id = '${widget.id}.point${_chosen + 1}';
    _c
      ..turnMany('one $id', {
        id: (((_c[id] / 0.05).round() + by) * 0.05).clamp(-1.0, 1.0),
      })
      ..letGo();
  }

  void _remove() {
    final stay = '${widget.id}.stay', i = _chosen;
    var points = [..._points]..removeAt(i);
    // The ends stay the ends.
    final from = points.first.$1, long = points.last.$1 - from;
    points = [for (final p in points) ((p.$1 - from) / long, p.$2)];
    _c.setAll({
      ..._as(points),
      if (_c[stay].round() > i + 1) stay: _c[stay] - 1,
    });
    setState(() => _point = (i - 1).clamp(0, points.length - 1));
  }

  String _says() {
    final (x, y) = _points[_chosen];
    final bars = _c['${widget.id}.bars'].round();
    final at = bars > 0
        ? '${(x * bars * 4).toStringAsFixed(1)} beats'
        : '${(x * _c['${widget.id}.time']).toStringAsFixed(2)} s';
    final sign = y > 0 ? '+' : (y < 0 ? '\u2212' : '');
    return 'Point ${_chosen + 1}: at $at, $sign${(y.abs() * 100).round()}%';
  }

  Widget _picture() => LayoutBuilder(
    builder: (context, box) {
      final size = Size(box.maxWidth, 150);
      return Semantics(
        label: 'The curve: drag its points, tap to add one',
        child: GestureDetector(
          key: ValueKey('curve:${widget.id}'),
          behavior: HitTestBehavior.opaque,
          // The point under the finger, not where a drag is first noticed.
          dragStartBehavior: DragStartBehavior.down,
          onTapUp: (d) {
            _take(d.localPosition, size);
            _drop();
          },
          onHorizontalDragStart: (d) => _take(d.localPosition, size),
          onHorizontalDragUpdate: (d) => _move(d.localPosition, size),
          onHorizontalDragEnd: (_) => _drop(),
          onHorizontalDragCancel: _drop,
          onVerticalDragStart: (d) => _take(d.localPosition, size),
          onVerticalDragUpdate: (d) => _move(d.localPosition, size),
          onVerticalDragEnd: (_) => _drop(),
          onVerticalDragCancel: _drop,
          child: RepaintBoundary(
            child: Watch<String>(
              on: _c,
              pick: () =>
                  '$_points ${_c['${widget.id}.line']} '
                  '${_c['${widget.id}.play']} ${_c['${widget.id}.stay']}',
              builder: (context, _) => CustomPaint(
                size: size,
                painter: _CurvePainter(
                  points: _points,
                  line: drawnLines[_c['${widget.id}.line'].round()],
                  waits: _c['${widget.id}.play'].round() == 1
                      ? _c['${widget.id}.stay'].round() - 1
                      : -1,
                  chosen: _chosen,
                  color: widget.color,
                ),
              ),
            ),
          ),
        ),
      );
    },
  );

  Widget _exact() => Watch<(String, int)>(
    on: _c,
    pick: () => (_says(), _count),
    builder: (context, v) => Row(
      children: [
        Expanded(
          child: Text(
            v.$1,
            key: ValueKey('says:${widget.id}'),
            style: const TextStyle(fontSize: 13, color: Look.text),
          ),
        ),
        IconButton(
          key: ValueKey('lower:${widget.id}'),
          tooltip: 'Lower',
          onPressed: () => _nudge(-1),
          icon: const Icon(Icons.remove_rounded),
        ),
        IconButton(
          key: ValueKey('higher:${widget.id}'),
          tooltip: 'Higher',
          onPressed: () => _nudge(1),
          icon: const Icon(Icons.add_rounded),
        ),
        IconButton(
          key: ValueKey('remove:${widget.id}'),
          tooltip: 'Remove this point',
          onPressed: v.$2 > 2 ? _remove : null,
          icon: const Icon(Icons.delete_outline_rounded),
        ),
      ],
    ),
  );

  /// Says what it moves, or offers to connect it.
  Widget _moves() => Watch<(String, bool)>(
    on: _c,
    pick: () => (
      [
        for (final l in _c.links)
          if (l.from == widget.id || l.through == widget.id)
            paramById[l.to]!.label,
      ].join(', '),
      _c.links.length < Link.most,
    ),
    builder: (context, v) => v.$1.isNotEmpty
        ? Text(
            'It moves: ${v.$1}. Change it under Connections.',
            style: const TextStyle(color: Look.dim, fontSize: 12.5),
          )
        : Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              key: ValueKey('connect:${widget.id}'),
              style: OutlinedButton.styleFrom(
                foregroundColor: Look.text,
                side: BorderSide(color: widget.color),
              ),
              onPressed: v.$2
                  ? () => _c.addLink(Link(widget.id, 'filter.cutoff', 0.35))
                  : null,
              icon: const Icon(Icons.cable_rounded, size: 18),
              label: const Text('Let it move the filter'),
            ),
          ),
  );

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _picture(),
      _exact(),
      _moves(),
      const SizedBox(height: 10),
      Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          for (final (i, s) in shapes.entries.indexed)
            ActionChip(
              key: ValueKey('shape:${widget.id}:$i'),
              label: Text(s.key),
              labelStyle: const TextStyle(color: Look.text, fontSize: 12.5),
              backgroundColor: Look.well,
              side: const BorderSide(color: Look.line),
              visualDensity: VisualDensity.compact,
              onPressed: () {
                _c.setAll(_as(s.value));
                setState(() => _point = 0);
              },
            ),
        ],
      ),
    ],
  );

  static Offset _spot((double, double) p, Size size) => Offset(
    _edge + p.$1 * (size.width - 2 * _edge),
    size.height / 2 - p.$2 * (size.height / 2 - _edge),
  );
}

class _CurvePainter extends CustomPainter {
  _CurvePainter({
    required this.points,
    required this.line,
    required this.waits,
    required this.chosen,
    required this.color,
  });

  final List<(double, double)> points;
  final String line;
  final int waits, chosen;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint();
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(8)),
      fill..color = Look.well,
    );
    canvas.drawRect(
      Rect.fromLTWH(0, size.height / 2 - 0.5, size.width, 1),
      fill..color = Look.line,
    );
    final at = [for (final p in points) _DrawnCurveState._spot(p, size)];
    if (waits >= 0 && waits < at.length) {
      canvas.drawRect(
        Rect.fromLTWH(at[waits].dx - 0.5, 0, 1, size.height),
        fill..color = color.withValues(alpha: 0.5),
      );
    }
    final path = Path()..moveTo(at.first.dx, at.first.dy);
    for (var i = 1; i < at.length; i++) {
      final a = at[i - 1], b = at[i];
      switch (line) {
        case 'steps':
          path
            ..lineTo(b.dx, a.dy)
            ..lineTo(b.dx, b.dy);
        case 'smooth':
          for (var k = 1; k <= 16; k++) {
            final t = k / 16;
            path.lineTo(
              a.dx + (b.dx - a.dx) * t,
              a.dy + (b.dy - a.dy) * t * t * (3 - 2 * t),
            );
          }
        default:
          path.lineTo(b.dx, b.dy);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round
        ..color = color,
    );
    for (final (i, o) in at.indexed) {
      canvas
        ..drawCircle(o, i == chosen ? 7.5 : 5.5, fill..color = Look.card)
        ..drawCircle(
          o,
          i == chosen ? 6 : 4,
          fill..color = i == chosen ? Look.text : color,
        );
    }
  }

  @override
  bool shouldRepaint(_CurvePainter old) =>
      old.line != line ||
      old.waits != waits ||
      old.chosen != chosen ||
      !listEquals(old.points, points);
}
