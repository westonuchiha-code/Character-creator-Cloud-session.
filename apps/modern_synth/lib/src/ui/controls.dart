// The panel's controls, each drawn from its entry in the engine's list:
// a knob for a number, a switch for on/off, a picker for named settings.
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:synth_engine/synth_engine.dart';

import '../controller.dart';
import 'curves.dart';
import 'links_panel.dart';
import 'look.dart';
import 'watch.dart';

enum ControlKind { knob, toggle, waves, picker }

ControlKind kindOf(Param p) {
  final c = p.choices;
  if (c == null) return ControlKind.knob;
  if (c.length == 2 && c[0] == 'off' && c[1] == 'on') return ControlKind.toggle;
  if (identical(c, waves)) return ControlKind.waves;
  return ControlKind.picker;
}

/// The key a control is found by: `ctl:filter.cutoff`, or with the page
/// in front (`main:filter.cutoff`) where a page repeats one.
Key controlKey(String id, [String where = 'ctl']) => ValueKey('$where:$id');

/// The width a knob needs with its name under it; more when the device
/// is set to bigger letters.
double knobCellOf(BuildContext context) {
  final letters = MediaQuery.textScalerOf(context).scale(10) / 10;
  return 74 * (1 + (letters - 1).clamp(0.0, 1.0) * 0.6);
}

class ParamKnob extends StatefulWidget {
  const ParamKnob({
    super.key,
    required this.c,
    required this.param,
    required this.color,
    this.dial = 46,
    this.name,
  });

  final SynthController c;
  final Param param;
  final Color color;

  /// Its name here, where the control's own would not say enough.
  final String? name;
  final double dial;

  @override
  State<ParamKnob> createState() => _ParamKnobState();
}

class _ParamKnobState extends State<ParamKnob> {
  /// Pixels of drag from one end to the other.
  static const _travel = 210.0;

  double _u = 0;
  bool _turning = false;

  Param get _p => widget.param;

  void _start() {
    _u = toUnit(_p, widget.c[_p.id]);
    setState(() => _turning = true);
  }

  void _move(double px) {
    _u = (_u + px / _travel).clamp(0.0, 1.0);
    widget.c.turn(_p.id, fromUnit(_p, _u));
  }

  void _end() {
    widget.c.letGo();
    if (mounted) setState(() => _turning = false);
  }

  void _toDefault() {
    HapticFeedback.selectionClick();
    widget.c
      ..turn(_p.id, _p.def)
      ..letGo();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.c, p = _p;
    final from = p.min < 0 && p.max > 0 && !p.log ? toUnit(p, 0) : 0.0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          label: p.label,
          slider: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onVerticalDragStart: (_) => _start(),
            onVerticalDragUpdate: (d) => _move(-d.primaryDelta!),
            onVerticalDragEnd: (_) => _end(),
            onVerticalDragCancel: _end,
            onHorizontalDragStart: (_) => _start(),
            onHorizontalDragUpdate: (d) => _move(d.primaryDelta!),
            onHorizontalDragEnd: (_) => _end(),
            onHorizontalDragCancel: _end,
            onDoubleTap: _toDefault,
            onLongPress: () => showParamDialog(context, c, p, widget.color),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              child: RepaintBoundary(
                child: Watch<(double, (double, double)?)>(
                  on: c,
                  pick: () => (c[p.id], movedRange(c, p)),
                  builder: (context, v) => CustomPaint(
                    size: Size.square(widget.dial),
                    painter: KnobPainter(
                      toUnit(p, v.$1),
                      from,
                      widget.color,
                      _turning,
                      moved: v.$2,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 3),
        _NameAndValue(
          c: c,
          param: p,
          name: widget.name,
          color: widget.color,
          lit: _turning,
        ),
      ],
    );
  }
}

class _NameAndValue extends StatelessWidget {
  const _NameAndValue({
    required this.c,
    required this.param,
    required this.color,
    this.name,
    this.lit = false,
  });

  final SynthController c;
  final Param param;
  final String? name;
  final Color color;
  final bool lit;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        name ?? param.label,
        style: Look.label,
        textAlign: TextAlign.center,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      Watch<double>(
        on: c,
        pick: () => c[param.id],
        builder: (context, v) => Text(
          showValue(param, v),
          style: Look.value.copyWith(color: lit ? Look.text : color),
          textAlign: TextAlign.center,
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.fade,
        ),
      ),
    ],
  );
}

class KnobPainter extends CustomPainter {
  KnobPainter(this.u, this.from, this.color, this.lit, {this.moved});

  /// Where it points, 0 to 1, and where its lit arc begins.
  final double u, from;
  final Color color;
  final bool lit;

  /// The ends something else moves it between.
  final (double, double)? moved;

  static const _start = math.pi * 0.75, _sweep = math.pi * 1.5;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 - 2;
    final ring = Rect.fromCircle(center: c, radius: r);
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..color = Look.line;
    canvas.drawArc(ring, _start, _sweep, false, arc);
    final lo = math.min(from, u), hi = math.max(from, u);
    arc.color = lit ? color : color.withValues(alpha: 0.88);
    canvas.drawArc(
      ring,
      _start + _sweep * lo,
      math.max(_sweep * (hi - lo), 0.001),
      false,
      arc,
    );
    if (moved case (final a, final b)) {
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r - 3.9),
        _start + _sweep * a,
        math.max(_sweep * (b - a), 0.05),
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round
          ..color = Look.violet,
      );
    }
    final cap = r - 6.5;
    canvas.drawCircle(
      c + const Offset(0, 2),
      cap + 1,
      Paint()..color = const Color(0xFF050608),
    );
    canvas.drawCircle(
      c,
      cap,
      Paint()
        ..shader = ui.Gradient.linear(
          c - Offset(0, cap),
          c + Offset(0, cap),
          const [Color(0xFF3B404B), Color(0xFF1B1E25)],
        ),
    );
    canvas.drawCircle(
      c,
      cap - 0.5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = const Color(0x1FFFFFFF),
    );
    final a = _start + _sweep * u;
    final dir = Offset(math.cos(a), math.sin(a));
    canvas.drawLine(
      c + dir * (cap * 0.38),
      c + dir * (cap - 3),
      Paint()
        ..color = lit ? color : Look.text
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(KnobPainter old) =>
      old.u != u ||
      old.lit != lit ||
      old.color != color ||
      old.from != from ||
      old.moved != moved;
}

/// On or off.
class ParamToggle extends StatelessWidget {
  const ParamToggle({
    super.key,
    required this.c,
    required this.param,
    required this.color,
    this.dial = 46,
    this.name,
  });

  final SynthController c;
  final Param param;
  final Color color;

  /// Its name here, where the control's own would not say enough.
  final String? name;
  final double dial;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Semantics(
        label: param.label,
        button: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            HapticFeedback.selectionClick();
            c
              ..turn(param.id, c[param.id] > 0.5 ? 0 : 1)
              ..letGo();
          },
          onLongPress: () => showParamDialog(context, c, param, color),
          child: SizedBox(
            width: dial + 16,
            height: dial + 4,
            child: Center(
              child: Watch<bool>(
                on: c,
                pick: () => c[param.id] > 0.5,
                builder: (context, on) => AnimatedContainer(
                  duration: const Duration(milliseconds: 120),
                  width: 44,
                  height: 24,
                  padding: const EdgeInsets.all(3),
                  alignment: on ? Alignment.centerRight : Alignment.centerLeft,
                  decoration: BoxDecoration(
                    color: on ? color.withValues(alpha: 0.28) : Look.well,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: on ? color : Look.line),
                  ),
                  child: Container(
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      color: on ? color : Look.faint,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      const SizedBox(height: 3),
      _NameAndValue(c: c, param: param, name: name, color: color),
    ],
  );
}

/// The four wave shapes, one tap each.
class WavePicker extends StatelessWidget {
  const WavePicker({
    super.key,
    required this.c,
    required this.param,
    required this.color,
    this.name,
  });

  final SynthController c;
  final Param param;
  final Color color;

  /// Its name here, where the control's own would not say enough.
  final String? name;

  @override
  Widget build(BuildContext context) {
    final names = param.choices!;
    return _Named(
      name: name ?? param.label,
      child: GestureDetector(
        onLongPress: () => showParamDialog(context, c, param, color),
        child: Watch<int>(
          on: c,
          pick: () => c[param.id].round(),
          builder: (context, at) => Container(
            decoration: BoxDecoration(
              color: Look.well,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Look.line),
            ),
            padding: const EdgeInsets.all(2),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < names.length; i++)
                  Semantics(
                    label: choiceName(names[i]),
                    button: true,
                    selected: i == at,
                    child: GestureDetector(
                      key: ValueKey('wave:${param.id}:${names[i]}'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () => c
                        ..turn(param.id, i.toDouble())
                        ..letGo(),
                      child: Container(
                        width: 44,
                        height: 32,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: i == at
                              ? color.withValues(alpha: 0.2)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: CustomPaint(
                          painter: ShapePainter(
                            names[i],
                            i == at ? color : Look.faint,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A named setting: shows what is chosen, a tap lists the rest.
class ChoicePicker extends StatelessWidget {
  const ChoicePicker({
    super.key,
    required this.c,
    required this.param,
    required this.color,
    this.name,
  });

  final SynthController c;
  final Param param;
  final Color color;

  /// Its name here, where the control's own would not say enough.
  final String? name;

  static const _drawn = {
    'sine',
    'triangle',
    'saw_up',
    'saw_down',
    'square',
    'steps',
    'wander',
  };

  @override
  Widget build(BuildContext context) => _Named(
    name: name ?? param.label,
    child: Semantics(
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => showParamDialog(context, c, param, color),
        child: Container(
          constraints: const BoxConstraints(minHeight: 36),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: Look.well,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Look.line),
          ),
          child: Watch<int>(
            on: c,
            pick: () => c[param.id].round(),
            builder: (context, at) {
              final raw = param.choices![at];
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_drawn.contains(raw)) ...[
                    CustomPaint(
                      size: const Size(22, 14),
                      painter: ShapePainter(raw, color),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Flexible(
                    child: Text(
                      choiceName(raw),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: color,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(Icons.expand_more, size: 18, color: Look.dim),
                ],
              );
            },
          ),
        ),
      ),
    ),
  );
}

class _Named extends StatelessWidget {
  const _Named({required this.name, required this.child});

  final String name;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(name, style: Look.label, maxLines: 1),
      const SizedBox(height: 4),
      child,
    ],
  );
}

/// What a control does, with its value to type or its settings to choose.
Future<void> showParamDialog(
  BuildContext context,
  SynthController c,
  Param p,
  Color color,
) {
  HapticFeedback.selectionClick();
  return showDialog<void>(
    context: context,
    builder: (_) => _ParamDialog(c: c, param: p, color: color),
  );
}

class _ParamDialog extends StatefulWidget {
  const _ParamDialog({
    required this.c,
    required this.param,
    required this.color,
  });

  final SynthController c;
  final Param param;
  final Color color;

  @override
  State<_ParamDialog> createState() => _ParamDialogState();
}

class _ParamDialogState extends State<_ParamDialog> {
  late final _text = TextEditingController(
    text: typedValue(widget.param, widget.c[widget.param.id]),
  );
  String? _wrong;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _set(double v) {
    widget.c
      ..turn(widget.param.id, v)
      ..letGo();
    Navigator.pop(context);
  }

  void _typed() {
    final v = double.tryParse(_text.text.trim().replaceAll(',', '.'));
    if (v == null) {
      setState(() => _wrong = 'Type a number');
      return;
    }
    _set(v);
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.param, c = widget.c;
    final names = p.choices;
    final part = sections[p.section] ?? '';
    return AlertDialog(
      scrollable: true,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      titlePadding: const EdgeInsets.fromLTRB(22, 20, 22, 0),
      contentPadding: const EdgeInsets.fromLTRB(22, 10, 22, 4),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            part.toUpperCase(),
            style: Look.heading.copyWith(color: widget.color, fontSize: 10),
          ),
          const SizedBox(height: 4),
          Text(p.label, style: const TextStyle(fontSize: 20)),
        ],
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              p.about,
              key: const ValueKey('about'),
              style: const TextStyle(color: Look.dim, height: 1.35),
            ),
            const SizedBox(height: 12),
            if (names != null)
              for (var i = 0; i < names.length; i++)
                _Choice(
                  key: ValueKey('choice:${names[i]}'),
                  name: choiceName(names[i]),
                  chosen: c[p.id].round() == i,
                  color: widget.color,
                  onTap: () => _set(i.toDouble()),
                )
            else
              TextField(
                key: const ValueKey('typed'),
                controller: _text,
                autofocus: false,
                keyboardType: const TextInputType.numberWithOptions(
                  signed: true,
                  decimal: true,
                ),
                onSubmitted: (_) => _typed(),
                decoration: InputDecoration(
                  isDense: true,
                  border: const OutlineInputBorder(),
                  suffixText: p.unit.isEmpty ? null : p.unit,
                  errorText: _wrong,
                  helperText:
                      'From ${typedValue(p, p.min)} to ${typedValue(p, p.max)}'
                      '${p.id == 'rec.root' ? ' (60 is C4)' : ''}',
                ),
              ),
            if (names == null)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  key: const ValueKey('default'),
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    foregroundColor: widget.color,
                  ),
                  onPressed: () => _set(p.def),
                  child: Text('Back to its default: ${showValue(p, p.def)}'),
                ),
              ),
            if (Link.canMove(p)) KnobLinks(c: c, param: p),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(names == null ? 'Cancel' : 'Close'),
        ),
        if (names == null)
          FilledButton(onPressed: _typed, child: const Text('Set')),
      ],
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({
    super.key,
    required this.name,
    required this.chosen,
    required this.color,
    required this.onTap,
  });

  final String name;
  final bool chosen;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: chosen ? color.withValues(alpha: 0.16) : Look.well,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: chosen ? color : Look.line),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                name,
                style: TextStyle(
                  color: chosen ? color : Look.text,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (chosen) Icon(Icons.check, size: 18, color: color),
          ],
        ),
      ),
    ),
  );
}
