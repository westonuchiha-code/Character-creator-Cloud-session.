// The small pictures on the panel: wave shapes, an envelope's curve and
// the filter's curve.
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:synth_engine/synth_engine.dart';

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

/// An envelope's controls.
typedef EnvelopeShape = ({
  double attack,
  double decay,
  double sustain,
  double release,
  double delay,
  double hold,
  double rise,
  bool loop,
});

/// Attack, decay, sustain and release as the curve a note follows.
class EnvelopePainter extends CustomPainter {
  EnvelopePainter(this.shape, this.color);

  final EnvelopeShape shape;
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
    final e = shape;
    final wait = e.delay > 0 ? _room(e.delay) * 0.8 : 0.0;
    final top0 = e.hold > 0 ? _room(e.hold) * 0.8 : 0.0;
    final a = _room(e.attack), d = _room(e.decay), r = _room(e.release);
    // While the key is down: level, or another round.
    final held = e.loop ? (a + top0 + d) * 0.9 : 0.55;
    final pad = 8.0, w = size.width - pad * 2, h = size.height - pad * 2;
    final k = w / (wait + a + top0 + d + held + r);
    final top = pad, bottom = pad + h, sy = bottom - h * e.sustain;
    final line = Path()
      ..moveTo(0, bottom)
      ..lineTo(pad + wait * k, bottom);
    final dots = <Offset>[];

    // One rise, hold and fall from [x] and [y], [size] as wide.
    double round(double x, double y, double size) {
      final x1 = x + a * k * size;
      if (e.rise.abs() < 0.01) {
        line.quadraticBezierTo(
          x + (x1 - x) * 0.35,
          y + (top - y) * 0.88,
          x1,
          top,
        );
      } else {
        final bend = e.rise * 6, whole = math.exp(bend) - 1;
        for (var i = 1; i <= 24; i++) {
          final up = (math.exp(bend * i / 24) - 1) / whole;
          line.lineTo(x + (x1 - x) * i / 24, y + (top - y) * up);
        }
      }
      final x2 = x1 + top0 * k * size, x3 = x2 + d * k * size;
      line
        ..lineTo(x2, top)
        ..quadraticBezierTo(x2 + (x3 - x2) * 0.25, sy, x3, sy);
      dots.add(Offset(x1, top));
      if (e.hold > 0) dots.add(Offset(x2, top));
      dots.add(Offset(x3, sy));
      return x3;
    }

    var x = round(pad + wait * k, bottom, 1);
    if (e.loop) {
      x = round(x, sy, 0.9);
    } else {
      x += held * k;
      line.lineTo(x, sy);
      dots.add(Offset(x, sy));
    }
    final end = x + r * k;
    line
      ..quadraticBezierTo(x + (end - x) * 0.25, bottom, end, bottom)
      ..lineTo(size.width, bottom);
    final grid = Paint()
      ..color = Look.line
      ..strokeWidth = 1;
    canvas.drawLine(Offset(x, top), Offset(x, bottom), grid);
    _trace(canvas, size, line, color);
    final dot = Paint()..color = Look.text;
    for (final p in dots) {
      canvas.drawCircle(p, 2.4, dot);
    }
  }

  @override
  bool shouldRepaint(EnvelopePainter old) =>
      old.shape != shape || old.color != color;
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
    if (type == 'off') return 0;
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

/// How the FM operators are wired: the ones you hear stand on the floor,
/// the ones that shake them above.
class WiringPainter extends CustomPainter {
  WiringPainter(this.wiring, this.feedback, this.color);

  final int wiring;
  final bool feedback;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    _screen(canvas, size);
    final w = fmWiring[wiring];
    final n = w.into.length;
    // How high each stands: one above the highest it shakes.
    final up = List.filled(n, 0);
    for (var i = 0; i < n; i++) {
      for (var t = 0; t < i; t++) {
        if (w.into[t].contains(i)) up[i] = math.max(up[i], up[t] + 1);
      }
    }
    // Side by side: each in its own column, a lone one straight above
    // what it shakes.
    final across = List.filled(n, 0.0);
    var next = 0;
    double place(int i) {
      final by = w.into[i].where((m) => up[m] == up[i] + 1).toList();
      if (by.isEmpty) return across[i] = (next++).toDouble();
      final at = [for (final m in by) place(m)];
      return across[i] = at.reduce((a, b) => a + b) / at.length;
    }

    final done = <int>{};
    for (final h in w.heard) {
      final by = w.into[h];
      if (by.isNotEmpty && by.every(done.contains)) {
        across[h] = (next++).toDouble();
      } else {
        place(h);
        done.addAll(by);
      }
    }
    // One that shakes several stands over their middle, with its own.
    for (var i = 0; i < n; i++) {
      final under = [
        for (var t = 0; t < n; t++)
          if (w.into[t].contains(i)) across[t],
      ];
      if (under.length > 1) {
        across[i] = under.reduce((a, b) => a + b) / under.length;
      } else if (under.length == 1 && w.into[i].length == 1 ||
          under.length == 1 && w.into[i].isEmpty) {
        final mates = [
          for (var t = 0; t < n; t++)
            if (w.into[t].contains(i)) w.into[t].length,
        ];
        if (mates.single == 1) across[i] = under.single;
      }
    }

    var rows = up.reduce(math.max) + 1, columns = math.max(next, 1);
    // A stack too tall to read lies on its side, the one you hear last.
    final flat = rows > 4;
    if (flat) (rows, columns) = (columns, rows);
    final box = math.min(
      22.0,
      math.min(
        size.height / (rows * 1.42 + 0.4),
        size.width / (columns + 1) * 0.72,
      ),
    );
    // Room at the sides for the loop of the one that shakes itself.
    final gapX = columns < 2
        ? 0.0
        : math.min((size.width - box * 2.6) / (columns - 1), box * 2.6);
    final left = (size.width - gapX * (columns - 1)) / 2;
    final gapY = math.min(
      (size.height - box * 1.8) / math.max(rows - 1, 1),
      box * 1.7,
    );
    final floor = size.height / 2 + gapY * (rows - 1) / 2;
    Offset at(int i) => flat
        ? Offset(left + (columns - 1 - up[i]) * gapX, floor)
        : Offset(left + across[i] * gapX, floor - up[i] * gapY);

    final wire = Paint()
      ..color = color.withValues(alpha: 0.6)
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke;
    for (var t = 0; t < n; t++) {
      for (final m in w.into[t]) {
        canvas.drawLine(at(m), at(t), wire);
      }
    }
    if (feedback) {
      final p = at(n - 1);
      canvas.drawArc(
        Rect.fromCenter(
          center: p + Offset(flat ? -box * 0.55 : box * 0.55, 0),
          width: box * 0.8,
          height: box * 0.7,
        ),
        flat ? math.pi * 0.3 : -math.pi * 0.7,
        math.pi * 1.4,
        false,
        wire,
      );
    }
    for (var i = 0; i < n; i++) {
      final r = RRect.fromRectAndRadius(
        Rect.fromCenter(center: at(i), width: box, height: box),
        Radius.circular(box * 0.26),
      );
      final heard = w.heard.contains(i);
      canvas.drawRRect(r, Paint()..color = heard ? color : Look.card);
      if (!heard) canvas.drawRRect(r, wire);
      final t = TextPainter(
        text: TextSpan(
          text: '${i + 1}',
          style: Look.value.copyWith(
            fontFamily: 'Roboto',
            fontSize: box * 0.56,
            height: 1,
            color: heard ? Look.well : Look.text,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      t.paint(canvas, at(i) - Offset(t.width / 2, t.height / 2));
      t.dispose();
    }
  }

  @override
  bool shouldRepaint(WiringPainter old) =>
      old.wiring != wiring || old.feedback != feedback || old.color != color;
}

/// The morphing wave where it stands, with the rest of its set behind.
class MorphPainter extends CustomPainter {
  MorphPainter(this.set, this.place, this.color);

  final int set;
  final double place;
  final Color color;

  // A set's own pictures don't change, so they are worked out once.
  static final _behind = <int, List<List<double>>>{};

  @override
  void paint(Canvas canvas, Size size) {
    _screen(canvas, size);
    final w = size.width, h = size.height;
    Path draw(List<double> x, double left, double mid, double wide, double a) {
      final path = Path();
      for (var i = 0; i <= 128; i++) {
        final v = x[i % 128].clamp(-1.2, 1.2);
        final p = Offset(left + wide * i / 128, mid - v * a);
        i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
      }
      return path;
    }

    List<double> at(double t) {
      final x = MorphWaves.shape(set, t, 512);
      return [for (var i = 0; i < 128; i++) x[i * 4]];
    }

    final all = _behind[set] ??= [for (var i = 0; i < 7; i++) at(i / 6)];
    final wide = w * 0.72, a = h * 0.2;
    double left(double t) => w * 0.03 + (w * 0.94 - wide) * t;
    double mid(double t) => h * 0.72 - h * 0.44 * t;
    for (var i = all.length - 1; i >= 0; i--) {
      final t = i / 6;
      canvas.drawPath(
        draw(all[i], left(t), mid(t), wide, a),
        Paint()
          ..color = color.withValues(alpha: 0.2)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
    }
    canvas.drawPath(
      draw(at(place), left(place), mid(place), wide, a),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(MorphPainter old) =>
      old.set != set || old.place != place || old.color != color;
}

/// The string just as it is let go: pulled aside where it is hit, sharp
/// for a hard pick and round for a soft one, over the box it sits on.
class StringPainter extends CustomPainter {
  StringPainter(this.place, this.hard, this.body, this.color);

  final double place, hard, body;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    _screen(canvas, size);
    final w = size.width, h = size.height;
    final left = w * 0.07, wide = w * 0.86, mid = h * 0.56, up = h * 0.34;
    if (body > 0) {
      canvas.drawRRect(
        RRect.fromLTRBR(
          left,
          mid + h * 0.1,
          left + wide,
          mid + h * 0.32,
          Radius.circular(h * 0.11),
        ),
        Paint()..color = color.withValues(alpha: 0.08 + 0.27 * body),
      );
    }
    final round = 0.03 + 0.6 * (1 - hard);
    Path draw(double by) {
      final path = Path()..moveTo(left, mid);
      for (var i = 1; i <= 96; i++) {
        final t = i / 96;
        // Two straight sides, with the corner between them rounded off.
        final a = t / place, b = (1 - t) / (1 - place);
        final apart = math.sqrt((a - b) * (a - b) + round * round);
        final y = ((a + b - apart) / 2).clamp(0.0, 1.0);
        path.lineTo(left + wide * t, mid - up * by * y);
      }
      return path;
    }

    Paint line(double alpha, double width) => Paint()
      ..color = color.withValues(alpha: alpha)
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeJoin = StrokeJoin.round;
    canvas
      ..drawPath(draw(0), line(0.25, 1))
      ..drawPath(draw(0.5), line(0.25, 1))
      ..drawPath(draw(1), line(1, 2.2));
    for (final x in [left, left + wide]) {
      canvas.drawCircle(Offset(x, mid), 3, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(StringPainter old) =>
      old.place != place ||
      old.hard != hard ||
      old.body != body ||
      old.color != color;
}
