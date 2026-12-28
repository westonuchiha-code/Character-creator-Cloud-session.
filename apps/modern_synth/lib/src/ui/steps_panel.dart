// The pattern's steps: a row of bars for how hard, how high and how far
// each one goes. Drag across to draw, or set one step exactly underneath.
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:synth_engine/synth_engine.dart';

import '../controller.dart';
import 'look.dart';
import 'pages.dart';
import 'watch.dart';

const stepsColor = Look.mint;

String _id(String row, int step) => 'seq.$row${step + 1}';

/// Ready-made rhythms, as the touch of each step.
const rhythms = {
  'Every step': [1.0],
  'Every other': [1.0, 0.0],
  'Off the beat': [0.0, 0.0, 1.0, 0.0],
  'Gallop': [1.0, 0.0, 0.7, 0.7],
  'Three, three, two': [1.0, 0.0, 0.0, 0.9, 0.0, 0.0, 0.8, 0.0],
  'Accents': [1.0, 0.45, 0.6, 0.45],
};

class StepsPanel extends StatefulWidget {
  const StepsPanel({super.key, required this.c});

  final SynthController c;

  @override
  State<StepsPanel> createState() => _StepsPanelState();
}

class _StepsPanelState extends State<StepsPanel> {
  static const _rows = {
    'touch': ('How hard', 58.0),
    'shift': ('How high', 92.0),
    'tie': ('Held into the next', 26.0),
    'turn': ('Moves a knob', 58.0),
  };

  /// The step that is set exactly.
  String _row = 'touch';
  int _step = 0;

  /// What a drag along the ties sets them to.
  double _tie = 1;

  SynthController get _c => widget.c;
  Param _param(String row) => paramById[_id(row, 0)]!;

  void _draw(String row, Offset at, Size size, {bool first = false}) {
    final step = (at.dx / size.width * mostSteps).floor().clamp(
      0,
      mostSteps - 1,
    );
    final id = _id(row, step), p = _param(row);
    double v;
    if (row == 'tie') {
      if (first) _tie = _c[id] > 0.5 ? 0 : 1;
      v = _tie;
    } else {
      final u = 1 - (at.dy / size.height).clamp(0.0, 1.0);
      v = p.min + (p.max - p.min) * u;
      // Easy to hit: silence at the bottom, the middle in the middle.
      if (row == 'touch' && u < 0.08) v = 0;
      if (row == 'turn' && v.abs() < 0.08) v = 0;
      if (p.whole) v = v.roundToDouble();
    }
    if (_row != row || _step != step) {
      setState(() {
        _row = row;
        _step = step;
      });
    }
    if (_c[id] != v && row != 'turn') HapticFeedback.selectionClick();
    _c.turnMany('row $row', {id: v});
  }

  void _nudge(int by) {
    final p = _param(_row), id = _id(_row, _step);
    final d = p.whole ? 1.0 : 0.05;
    _c
      ..turnMany('one $id', {
        id: (((_c[id] / d).round() + by) * d).clamp(p.min, p.max),
      })
      ..letGo();
  }

  void _setRow(String row, double Function(int step) v) =>
      _c.setAll({for (var i = 0; i < mostSteps; i++) _id(row, i): v(i)});

  void _chance() {
    final r = math.Random();
    // Notes that go together whatever they fall on.
    const notes = [0.0, 0.0, 0.0, 3.0, 5.0, 7.0, 10.0, 12.0, -5.0, -12.0];
    _c.setAll({
      for (var i = 0; i < mostSteps; i++) ...{
        _id('touch', i): i > 0 && r.nextDouble() < 0.3
            ? 0
            : (0.45 + r.nextDouble() * 0.55) * 20 ~/ 1 / 20,
        _id('shift', i): i == 0 ? 0 : notes[r.nextInt(notes.length)],
        _id('tie', i): r.nextDouble() < 0.15 ? 1 : 0,
        _id('turn', i): ((r.nextDouble() * 2 - 1) * 20).round() / 20,
      },
    });
  }

  String _said(String row, double v) => switch (row) {
    'touch' => v == 0 ? 'rest' : '${(v * 100).round()}%',
    'shift' =>
      v == 0 ? 'as played' : '${v > 0 ? '+' : '\u2212'}${v.abs().round()} st',
    'tie' => v > 0.5 ? 'tied' : 'not tied',
    _ =>
      '${v > 0
          ? '+'
          : v < 0
          ? '\u2212'
          : ''}${(v.abs() * 100).round()}%',
  };

  Widget _bars(String row) {
    final (name, height) = _rows[row]!;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(name, style: Look.label),
          const SizedBox(height: 4),
          LayoutBuilder(
            builder: (context, box) {
              final size = Size(box.maxWidth, height);
              void at(Offset o, {bool first = false}) =>
                  _draw(row, o, size, first: first);
              return Semantics(
                label: '$name, step by step',
                child: GestureDetector(
                  key: ValueKey('row:$row'),
                  behavior: HitTestBehavior.opaque,
                  onTapUp: (d) {
                    at(d.localPosition, first: true);
                    _c.letGo();
                  },
                  onHorizontalDragStart: (d) =>
                      at(d.localPosition, first: true),
                  onHorizontalDragUpdate: (d) => at(d.localPosition),
                  onHorizontalDragEnd: (_) => _c.letGo(),
                  onHorizontalDragCancel: _c.letGo,
                  onVerticalDragStart: (d) => at(d.localPosition, first: true),
                  onVerticalDragUpdate: (d) => at(d.localPosition),
                  onVerticalDragEnd: (_) => _c.letGo(),
                  onVerticalDragCancel: _c.letGo,
                  child: RepaintBoundary(
                    child: Watch<String>(
                      on: _c,
                      pick: () => [
                        for (var i = 0; i < mostSteps; i++) _c[_id(row, i)],
                        _c['arp.steps'],
                      ].join(' '),
                      builder: (context, _) => CustomPaint(
                        size: size,
                        painter: _RowPainter(
                          row: row,
                          values: [
                            for (var i = 0; i < mostSteps; i++) _c[_id(row, i)],
                          ],
                          used: _c['arp.steps'].round(),
                          chosen: _row == row ? _step : -1,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _exact() => Watch<double>(
    on: _c,
    pick: () => _c[_id(_row, _step)],
    builder: (context, v) => Row(
      children: [
        Expanded(
          child: Text(
            'Step ${_step + 1}, ${_rows[_row]!.$1.toLowerCase()}: '
            '${_said(_row, v)}',
            key: const ValueKey('step-says'),
            style: const TextStyle(fontSize: 13, color: Look.text),
          ),
        ),
        IconButton(
          key: const ValueKey('step-less'),
          tooltip: 'Less',
          onPressed: () => _nudge(-1),
          icon: const Icon(Icons.remove_rounded),
        ),
        IconButton(
          key: const ValueKey('step-more'),
          tooltip: 'More',
          onPressed: () => _nudge(1),
          icon: const Icon(Icons.add_rounded),
        ),
      ],
    ),
  );

  Widget _chip(String key, String text, VoidCallback onTap) => ActionChip(
    key: ValueKey(key),
    label: Text(text),
    labelStyle: const TextStyle(color: Look.text, fontSize: 12.5),
    backgroundColor: Look.well,
    side: const BorderSide(color: Look.line),
    visualDensity: VisualDensity.compact,
    onPressed: onTap,
  );

  /// Says what the last row moves, or offers to connect it.
  Widget _moves() => Watch<(String, bool)>(
    on: _c,
    pick: () => (
      [
        for (final l in _c.links)
          if (l.from == 'steps') paramById[l.to]!.label,
      ].join(', '),
      _c.links.length < Link.most,
    ),
    builder: (context, v) => v.$1.isNotEmpty
        ? Text(
            'The last row moves: ${v.$1}. Change it under Connections.',
            style: const TextStyle(color: Look.dim, fontSize: 12.5),
          )
        : Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              key: const ValueKey('steps-connect'),
              style: OutlinedButton.styleFrom(
                foregroundColor: Look.text,
                side: const BorderSide(color: stepsColor),
              ),
              onPressed: v.$2
                  ? () => _c.addLink(const Link('steps', 'filter.cutoff', 0.35))
                  : null,
              icon: const Icon(Icons.cable_rounded, size: 18),
              label: const Text('Let the last row move the filter'),
            ),
          ),
  );

  @override
  Widget build(BuildContext context) => Panel(
    title: 'Steps',
    color: stepsColor,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Watch<bool>(
          on: _c,
          pick: () => _c['arp.mode'] == 0,
          builder: (context, off) => off
              ? Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: FilledButton.icon(
                    key: const ValueKey('steps-on'),
                    onPressed: () => _c.setAll({
                      'arp.mode': arpModes.indexOf('up').toDouble(),
                    }),
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text('Turn the pattern on, then hold keys'),
                  ),
                )
              : const SizedBox(),
        ),
        for (final row in _rows.keys) _bars(row),
        _exact(),
        const SizedBox(height: 4),
        _moves(),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final (i, r) in rhythms.entries.indexed)
              _chip(
                'rhythm:$i',
                r.key,
                () => _setRow('touch', (s) => r.value[s % r.value.length]),
              ),
            _chip('steps-chance', 'Surprise me', _chance),
            _chip(
              'steps-clear',
              'Clear',
              () => _c.setAll({
                for (final row in _rows.keys)
                  for (var i = 0; i < mostSteps; i++)
                    _id(row, i): _param(row).def,
              }),
            ),
          ],
        ),
      ],
    ),
  );
}

class _RowPainter extends CustomPainter {
  _RowPainter({
    required this.row,
    required this.values,
    required this.used,
    required this.chosen,
  });

  final String row;
  final List<double> values;
  final int used, chosen;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width / mostSteps;
    final both = row == 'shift' || row == 'turn';
    final most = row == 'shift' ? 24.0 : 1.0;
    final fill = Paint();
    for (var i = 0; i < mostSteps; i++) {
      final cell = Rect.fromLTWH(i * w + 1.5, 0, w - 3, size.height);
      final box = RRect.fromRectAndRadius(cell, const Radius.circular(4));
      final on = i < used;
      canvas.drawRRect(
        box,
        fill
          ..color = i % 4 == 0 && on
              ? const Color(0xFF1C222A)
              : on
              ? Look.well
              : Look.well.withValues(alpha: 0.4),
      );
      final color = stepsColor.withValues(alpha: on ? 1 : 0.25);
      final v = values[i] / most;
      if (row == 'tie') {
        if (v > 0.5) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTRB(
                cell.left + 2,
                size.height * 0.32,
                i == mostSteps - 1 ? cell.right : cell.right + 5,
                size.height * 0.68,
              ),
              const Radius.circular(4),
            ),
            fill..color = color,
          );
        }
      } else {
        final zero = both ? size.height / 2 : size.height;
        final y = both
            ? size.height / 2 * (1 - v)
            : size.height * (1 - v * 0.96);
        if (both) {
          canvas.drawRect(
            Rect.fromLTWH(cell.left, zero - 0.5, cell.width, 1),
            fill..color = Look.line,
          );
        }
        if (v != 0) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTRB(
                cell.left,
                math.min(y, zero),
                cell.right,
                math.max(y, zero),
              ),
              const Radius.circular(3),
            ),
            fill..color = color,
          );
        }
      }
      if (i == chosen) {
        canvas.drawRRect(
          box.deflate(0.6),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4
            ..color = Look.text,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_RowPainter old) =>
      old.used != used ||
      old.chosen != chosen ||
      values.indexed.any((v) => old.values[v.$1] != v.$2);
}
