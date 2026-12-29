// The touch pad: one finger moves two things at once, one sideways and one
// up and down. It stays where it is left, and is saved with the sound.
import 'package:flutter/gestures.dart' show kDoubleTapTimeout;
import 'package:material_ui/material_ui.dart';
import 'package:synth_engine/synth_engine.dart';

import '../controller.dart';
import 'links_panel.dart';
import 'look.dart';
import 'watch.dart';

class TouchPad extends StatefulWidget {
  const TouchPad({super.key, required this.c});

  final SynthController c;

  @override
  State<TouchPad> createState() => _TouchPadState();
}

class _TouchPadState extends State<TouchPad> {
  static const _dot = 12.0;
  int? _finger;
  Duration? _last;

  SynthController get _c => widget.c;

  void _to(Offset at, Size s) {
    double of(double v, double w) =>
        ((v - _dot) / (w - _dot * 2) * 2 - 1).clamp(-1.0, 1.0);
    // Easy to find the middle again.
    double rest(double v) => v.abs() < 0.04 ? 0 : v;
    _c.movePad(rest(of(at.dx, s.width)), rest(-of(at.dy, s.height)));
  }

  void _down(PointerDownEvent e, Size s) {
    if (_finger != null) return;
    final last = _last;
    if (last != null && e.timeStamp - last < kDoubleTapTimeout) {
      _last = null;
      _c
        ..movePad(0, 0)
        ..letGo();
      return;
    }
    _last = e.timeStamp;
    _finger = e.pointer;
    _to(e.localPosition, s);
  }

  void _up(PointerEvent e) {
    if (e.pointer != _finger) return;
    _finger = null;
    _c.letGo();
  }

  Future<void> _choose(String way) async {
    final to = await pickTarget(context, _c);
    if (to != null) _c.setPad(way, to);
  }

  Widget _name(String way) => Watch<String>(
    on: _c,
    pick: () => [
      for (final l in _c.patch.links)
        if (l.from == way) controlName(paramById[l.to]!),
    ].join(', '),
    builder: (context, names) => Semantics(
      button: true,
      label: way == 'padx' ? 'Sideways moves' : 'Up and down moves',
      child: InkWell(
        key: ValueKey('choose:$way'),
        borderRadius: BorderRadius.circular(6),
        onTap: () => _choose(way),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                way == 'padx' ? Icons.swap_horiz : Icons.swap_vert,
                size: 14,
                color: Look.violet,
              ),
              const SizedBox(width: 3),
              Flexible(
                child: Text(
                  names.isEmpty ? 'Choose…' : names,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textScaler: TextScaler.noScaling,
                  style: Look.label.copyWith(
                    color: names.isEmpty ? Look.violet : Look.dim,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final size = box.biggest;
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Material(
          color: Look.well,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Semantics(
                label: 'Touch pad',
                child: Listener(
                  key: const ValueKey('pad'),
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: (e) => _down(e, size),
                  onPointerMove: (e) {
                    if (e.pointer == _finger) _to(e.localPosition, size);
                  },
                  onPointerUp: _up,
                  onPointerCancel: _up,
                  child: RepaintBoundary(
                    child: Watch<(double, double)>(
                      on: _c,
                      pick: () => (_c.patch['pad.x'], _c.patch['pad.y']),
                      builder: (_, v) =>
                          CustomPaint(painter: _PadPainter(v.$1, v.$2, _dot)),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 2,
                top: 1,
                right: 2,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: _name('pady'),
                ),
              ),
              Positioned(
                left: 2,
                bottom: 1,
                right: 2,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: _name('padx'),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _PadPainter extends CustomPainter {
  _PadPainter(this.x, this.y, this.dot);

  final double x, y, dot;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width - dot * 2, h = size.height - dot * 2;
    final line = Paint()
      ..color = Look.line
      ..strokeWidth = 1;
    for (var i = 0; i <= 8; i++) {
      final a = dot + w * i / 8, b = dot + h * i / 8;
      canvas
        ..drawLine(Offset(a, 0), Offset(a, size.height), line)
        ..drawLine(Offset(0, b), Offset(size.width, b), line);
    }
    final at = Offset(dot + w * (x + 1) / 2, dot + h * (1 - y) / 2);
    final cross = Paint()
      ..color = Look.violet.withValues(alpha: 0.45)
      ..strokeWidth = 1.5;
    canvas
      ..drawLine(Offset(at.dx, 0), Offset(at.dx, size.height), cross)
      ..drawLine(Offset(0, at.dy), Offset(size.width, at.dy), cross)
      ..drawCircle(
        at,
        dot * 2.4,
        Paint()
          ..shader = RadialGradient(
            colors: [
              Look.violet.withValues(alpha: 0.5),
              Look.violet.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: at, radius: dot * 2.4)),
      )
      ..drawCircle(at, dot * 0.65, Paint()..color = Look.violet)
      ..drawRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(0.5),
          const Radius.circular(8),
        ),
        Paint()
          ..color = Look.line
          ..style = PaintingStyle.stroke,
      );
  }

  @override
  bool shouldRepaint(_PadPainter old) => old.x != x || old.y != y;
}
