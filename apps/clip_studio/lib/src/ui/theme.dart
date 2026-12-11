/// The Character Creator's look, for the TV: deep indigo, chunky
/// bevelled panels, orange for what is chosen, cyan for the cursor,
/// Barlow to read and Pixelify Sans for titles. (The same palette and
/// faces as apps/character_creator/lib/src/theme.dart.)
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

abstract final class Cs {
  static const ink = Color(0xFF0C0B1E);
  static const night = Color(0xFF15143A);
  static const panel = Color(0xFF1E1D52);
  static const panelHi = Color(0xFF2C2B78);
  static const focus = Color(0xFF232262);
  static const bevelHi = Color(0xFF5B5AC8);
  static const bevelLo = Color(0xFF07061A);
  static const line = Color(0xFF3B3A8C);
  static const orange = Color(0xFFFF7A1A);
  static const amber = Color(0xFFFFC23A);
  static const cyan = Color(0xFF3CE6FF);
  static const pink = Color(0xFFFF4FA3);
  static const text = Color(0xFFF2F0FF);
  static const dim = Color(0xFFB9B7E6);

  static const pixel = 'PixelifySans';
  static const body = 'Barlow';

  static TextStyle title(double size, {Color color = text}) => TextStyle(
    fontFamily: pixel,
    fontSize: size,
    letterSpacing: 0.5,
    color: color,
    height: 1.1,
    shadows: const [Shadow(color: bevelLo, offset: Offset(2, 2))],
  );

  static TextStyle head(double size, {Color color = text}) => TextStyle(
    fontFamily: body,
    fontWeight: FontWeight.w700,
    fontSize: size,
    letterSpacing: 0.2,
    color: color,
    height: 1.1,
    shadows: const [Shadow(color: bevelLo, offset: Offset(1, 1.5))],
  );

  static TextStyle label(double size, {Color color = text}) => TextStyle(
    fontFamily: body,
    fontWeight: FontWeight.w600,
    fontSize: size,
    letterSpacing: 0.2,
    color: color,
    height: 1.15,
  );

  static ThemeData theme() => ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: orange,
      brightness: Brightness.dark,
    ).copyWith(primary: orange, secondary: cyan, surface: panel),
    scaffoldBackgroundColor: ink,
    fontFamily: body,
  );
}

/// A bevelled panel: a light edge top-left, a dark one bottom-right,
/// corners cut, faint scanlines; [glow] for a chosen one.
class BevelPanel extends StatelessWidget {
  const BevelPanel({
    super.key,
    required this.child,
    this.color = Cs.panel,
    this.padding = EdgeInsets.zero,
    this.cut = 12,
    this.depth = 3,
    this.glow,
  });
  final Widget child;
  final Color color;
  final EdgeInsets padding;
  final double cut, depth;
  final Color? glow;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _BevelPainter(color, cut, depth, glow),
    child: Padding(padding: padding, child: child),
  );
}

Path _cutRect(Rect r, double cut) => Path()
  ..moveTo(r.left + cut, r.top)
  ..lineTo(r.right - cut, r.top)
  ..lineTo(r.right, r.top + cut)
  ..lineTo(r.right, r.bottom - cut)
  ..lineTo(r.right - cut, r.bottom)
  ..lineTo(r.left + cut, r.bottom)
  ..lineTo(r.left, r.bottom - cut)
  ..lineTo(r.left, r.top + cut)
  ..close();

class _BevelPainter extends CustomPainter {
  _BevelPainter(this.color, this.cut, this.depth, this.glow);
  final Color color;
  final double cut, depth;
  final Color? glow;

  @override
  void paint(Canvas canvas, Size s) {
    final r = Offset.zero & s;
    final k = math.min(cut, math.min(s.width, s.height) / 3);
    if (glow != null) {
      canvas.drawPath(
        _cutRect(r, k),
        Paint()
          ..color = glow!.withValues(alpha: 0.55)
          ..maskFilter = const MaskFilter.blur(BlurStyle.outer, 10),
      );
    }
    final outer = _cutRect(r, k);
    canvas.drawPath(outer, Paint()..color = Cs.bevelLo);
    canvas.save();
    canvas.clipPath(outer);
    canvas.drawPath(
      _cutRect(r, k).shift(Offset(-depth, -depth)),
      Paint()..color = Cs.bevelHi,
    );
    canvas.restore();
    final inner = _cutRect(r.deflate(depth), math.max(0, k - depth * 0.6));
    canvas.drawPath(
      inner,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color.lerp(color, Colors.white, 0.06)!, color],
        ).createShader(r),
    );
    canvas.save();
    canvas.clipPath(inner);
    final line = Paint()..color = Colors.black.withValues(alpha: 0.07);
    for (var y = depth; y < s.height; y += 3) {
      canvas.drawRect(Rect.fromLTWH(0, y, s.width, 1), line);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BevelPainter old) =>
      old.color != color || old.glow != glow || old.cut != cut;
}

/// A shoulder-button badge (LB, RB): outlined, rounded.
class ButtonBadge extends StatelessWidget {
  const ButtonBadge(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(
      color: Cs.night,
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: Cs.dim, width: 2.5),
    ),
    child: Text(text, style: Cs.head(24, color: Cs.text)),
  );
}

/// The diagonal-striped backdrop behind the preview.
class StripeBackdrop extends StatelessWidget {
  const StripeBackdrop({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => ClipRect(
    child: CustomPaint(painter: _Stripes(), child: child),
  );
}

class _Stripes extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    canvas.drawRect(Offset.zero & s, Paint()..color = Cs.night);
    final p = Paint()..color = Cs.panel.withValues(alpha: 0.7);
    for (var x = -s.height; x < s.width; x += 56) {
      canvas.drawPath(
        Path()
          ..moveTo(x, s.height)
          ..lineTo(x + 26, s.height)
          ..lineTo(x + 26 + s.height, 0)
          ..lineTo(x + s.height, 0)
          ..close(),
        p,
      );
    }
  }

  @override
  bool shouldRepaint(_Stripes old) => false;
}
