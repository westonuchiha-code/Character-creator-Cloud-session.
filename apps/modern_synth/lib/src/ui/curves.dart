// The small pictures on the panel: wave shapes, an envelope's curve and
// the filter's curve.
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'look.dart';

/// One turn of a wave or of a wobble's shape, by its name in a sound file.
class ShapePainter extends CustomPainter {
  ShapePainter(this.shape, this.color);

  final String shape;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height, mid = h / 2, a = h / 2 - 1.5;
    final path = Path();
    void to(double x, double y, {bool first = false}) {
      final px = x * w, py = mid - y * a;
      first ? path.moveTo(px, py) : path.lineTo(px, py);
    }

    switch (shape) {
      case 'sine':
        for (var i = 0; i <= 24; i++) {
          to(i / 24, math.sin(i / 24 * 2 * math.pi), first: i == 0);
        }
      case 'triangle':
        to(0, 0, first: true);
        to(0.25, 1);
        to(0.75, -1);
        to(1, 0);
      case 'saw' || 'saw_up':
        to(0, -1, first: true);
        to(0.5, 1);
        to(0.5, -1);
        to(1, 1);
      case 'saw_down':
        to(0, 1, first: true);
        to(0.5, -1);
        to(0.5, 1);
        to(1, -1);
      case 'pulse' || 'square':
        to(0, -1, first: true);
        to(0.08, -1);
        to(0.08, 1);
        to(0.5, 1);
        to(0.5, -1);
        to(0.92, -1);
        to(0.92, 1);
        to(1, 1);
      case 'steps':
        const ys = [-0.3, 0.9, -0.9, 0.4, 0.0];
        for (var i = 0; i < ys.length; i++) {
          to(i / ys.length, ys[i], first: i == 0);
          to((i + 1) / ys.length, ys[i]);
        }
      default:
        // wander: a slow, uneven line
        for (var i = 0; i <= 24; i++) {
          final x = i / 24;
          to(
            x,
            0.6 * math.sin(x * 5.1 + 0.6) + 0.35 * math.sin(x * 13.3 + 2),
            first: i == 0,
          );
        }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(ShapePainter old) =>
      old.shape != shape || old.color != color;
}

void _screen(Canvas canvas, Size size) {
  final r = RRect.fromRectAndRadius(
    Offset.zero & size,
    const Radius.circular(8),
  );
  canvas.drawRRect(r, Paint()..color = Look.well);
  canvas.clipRRect(r);
}

void _trace(Canvas canvas, Size size, Path line, Color color) {
  final fill = Path.from(line)
    ..lineTo(size.width, size.height)
    ..lineTo(0, size.height)
    ..close();
  canvas.drawPath(
    fill,
    Paint()
      ..shader = ui.Gradient.linear(Offset.zero, Offset(0, size.height), [
        color.withValues(alpha: 0.34),
        color.withValues(alpha: 0.02),
      ]),
  );
  canvas.drawPath(
    line,
    Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeJoin = StrokeJoin.round,
  );
}

/// Attack, decay, sustain and release as the curve a note follows.
class EnvelopePainter extends CustomPainter {
  EnvelopePainter(
    this.attack,
    this.decay,
    this.sustain,
    this.release,
    this.color,
  );

  final double attack, decay, sustain, release;
  final Color color;

  // Short times still get a little room, long ones don't push the rest out.
  static double _room(double seconds) =>
      0.07 +
      0.93 *
          (math.log(seconds.clamp(0.001, 20) / 0.001) / math.log(20000)).clamp(
            0.0,
            1.0,
          );

  @override
  void paint(Canvas canvas, Size size) {
    _screen(canvas, size);
    final a = _room(attack), d = _room(decay), r = _room(release);
    const hold = 0.55;
    final pad = 8.0, w = size.width - pad * 2, h = size.height - pad * 2;
    final k = w / (a + d + hold + r);
    final x0 = pad, x1 = x0 + a * k, x2 = x1 + d * k, x3 = x2 + hold * k;
    final x4 = x3 + r * k;
    final top = pad, bottom = pad + h, sy = bottom - h * sustain;
    final line = Path()
      ..moveTo(0, bottom)
      ..lineTo(x0, bottom)
      ..quadraticBezierTo(x0 + (x1 - x0) * 0.35, top + h * 0.12, x1, top)
      ..quadraticBezierTo(x1 + (x2 - x1) * 0.25, sy, x2, sy)
      ..lineTo(x3, sy)
      ..quadraticBezierTo(x3 + (x4 - x3) * 0.25, bottom, x4, bottom)
      ..lineTo(size.width, bottom);
    final grid = Paint()
      ..color = Look.line
      ..strokeWidth = 1;
    canvas.drawLine(Offset(x3, top), Offset(x3, bottom), grid);
    _trace(canvas, size, line, color);
    final dot = Paint()..color = Look.text;
    for (final p in [Offset(x1, top), Offset(x2, sy), Offset(x3, sy)]) {
      canvas.drawCircle(p, 2.4, dot);
    }
  }

  @override
  bool shouldRepaint(EnvelopePainter old) =>
      old.attack != attack ||
      old.decay != decay ||
      old.sustain != sustain ||
      old.release != release ||
      old.color != color;
}

/// What the filter lets through, low notes on the left to high on the right.
class FilterPainter extends CustomPainter {
  FilterPainter(this.type, this.cutoff, this.resonance, this.color);

  /// The filter's name in a sound file.
  final String type;
  final double cutoff, resonance;
  final Color color;

  static const _lowHz = 20.0, _highHz = 20000.0, _topDb = 21.0, _span = 60.0;

  double _db(double f) {
    final steep = type.endsWith('24');
    final q = 0.6 + resonance * resonance * (steep ? 9 : 14);
    final w = f / cutoff, w2 = w * w;
    final den = math.sqrt((1 - w2) * (1 - w2) + (w / q) * (w / q)) + 1e-9;
    var gain = switch (type) {
      final t when t.contains('band') => (w / q) / den,
      final t when t.contains('high') => w2 / den,
      final t when t.contains('notch') => (1 - w2).abs() / den,
      _ => 1 / den,
    };
    // The steep one falls twice as fast past the cutoff.
    if (steep && w > 1) gain /= w2;
    return 20 * math.log(gain + 1e-9) / math.ln10;
  }

  @override
  void paint(Canvas canvas, Size size) {
    _screen(canvas, size);
    final w = size.width, h = size.height;
    double xOf(double f) =>
        w * math.log(f / _lowHz) / math.log(_highHz / _lowHz);
    final grid = Paint()
      ..color = Look.line
      ..strokeWidth = 1;
    for (final f in const [100.0, 1000.0, 10000.0]) {
      canvas.drawLine(Offset(xOf(f), 0), Offset(xOf(f), h), grid);
    }
    final zero = h * _topDb / _span;
    canvas.drawLine(Offset(0, zero), Offset(w, zero), grid);
    final line = Path();
    const steps = 72;
    for (var i = 0; i <= steps; i++) {
      final f = _lowHz * math.pow(_highHz / _lowHz, i / steps);
      final y = (h * (_topDb - _db(f)) / _span).clamp(-4.0, h + 4);
      i == 0 ? line.moveTo(0, y) : line.lineTo(w * i / steps, y);
    }
    _trace(canvas, size, line, color);
  }

  @override
  bool shouldRepaint(FilterPainter old) =>
      old.type != type ||
      old.cutoff != cutoff ||
      old.resonance != resonance ||
      old.color != color;
}
