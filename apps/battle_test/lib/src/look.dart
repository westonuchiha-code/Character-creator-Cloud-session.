/// The battle screen's look: our own pixel fonts (font_kit's Dialog for
/// words, Arcade for numbers), the colours, and the slanted panels.
library;

import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/services.dart' show FontLoader;
import 'package:font_kit/font_kit.dart';
import 'package:material_ui/material_ui.dart';

/// Font families, once [loadFonts] has run.
const dialogFamily = 'BattleDialog', arcadeFamily = 'BattleArcade';

/// The pixel fonts' cell heights: sizes that are whole multiples of these
/// keep every dot square.
const dialogCell = 13.0, arcadeCell = 8.0;

bool _fontsLoaded = false;

/// Loads the two pixel fonts into Flutter (once).
Future<void> loadFonts() async {
  if (_fontsLoaded) return;
  _fontsLoaded = true;
  for (final (family, build) in [
    (dialogFamily, buildDialogFont),
    (arcadeFamily, buildArcadeFont),
  ]) {
    final ttf = exportTtf(build(), family: family);
    final loader = FontLoader(family)
      ..addFont(Future.value(ByteData.sublistView(Uint8List.fromList(ttf))));
    await loader.load();
  }
}

/// The colours.
abstract final class Hue {
  static const ink = Color(0xFFF4F1E8);
  static const dim = Color(0xFF9AA3B4);
  static const off = Color(0xFF5C6474);
  static const panel = Color(0xE0101828);
  static const panelEnd = Color(0x00101828);
  static const edge = Color(0xFF8FB8D8);
  static const active = Color(0xFF59D8F0);
  static const enemy = Color(0xFFF06A5A);
  static const gold = Color(0xFFF6D365);
  static const hpHigh = Color(0xFF7BE07B);
  static const hpLow = Color(0xFFF0C040);
  static const hpDanger = Color(0xFFF05050);
  static const mp = Color(0xFF5AA8F8);
  static const heal = Color(0xFF8CFF9C);
  static const shadow = Color(0xFF05070C);
}

/// A pixel-font text style: [cells] font cells tall at scale [u].
TextStyle dialog(double u, {double cells = 1, Color color = Hue.ink}) =>
    TextStyle(
      fontFamily: dialogFamily,
      fontSize: dialogCell * cells * u,
      height: 1.0,
      color: color,
      shadows: [Shadow(offset: Offset(u, u), color: Hue.shadow)],
    );

TextStyle arcade(double u, {double cells = 2, Color color = Hue.ink}) =>
    TextStyle(
      fontFamily: arcadeFamily,
      fontSize: arcadeCell * cells * u,
      height: 1.0,
      color: color,
      shadows: [Shadow(offset: Offset(u, u), color: Hue.shadow)],
    );

/// A slanted panel: a dark band, see-through toward its [fadeTo] end,
/// with a thin light line along the top and a bright [accent] tick.
class Band extends StatelessWidget {
  const Band({
    super.key,
    required this.child,
    this.slant = 10,
    this.fadeRight = true,
    this.accent,
    this.glow = 0,
    this.padding = EdgeInsets.zero,
  });
  final Widget child;
  final double slant;
  final bool fadeRight;
  final Color? accent;

  /// 0..1: lit up (the one acting).
  final double glow;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _BandPainter(slant, fadeRight, accent, glow),
    child: Padding(padding: padding, child: child),
  );
}

class _BandPainter extends CustomPainter {
  _BandPainter(this.slant, this.fadeRight, this.accent, this.glow);
  final double slant;
  final bool fadeRight;
  final Color? accent;
  final double glow;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final path = Path()
      ..moveTo(slant, 0)
      ..lineTo(w, 0)
      ..lineTo(w - slant, h)
      ..lineTo(0, h)
      ..close();
    final c0 = Color.lerp(Hue.panel, const Color(0xE0163A52), glow)!;
    canvas.drawPath(
      path,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(fadeRight ? 0 : w, 0),
          Offset(fadeRight ? w : 0, 0),
          [c0, c0, Hue.panelEnd],
          [0, 0.55, 1],
        ),
    );
    // The light line along the top, fading the same way.
    canvas.drawLine(
      Offset(slant, 0.5),
      Offset(w, 0.5),
      Paint()
        ..strokeWidth = 1
        ..shader = ui.Gradient.linear(
          Offset(fadeRight ? slant : w, 0),
          Offset(fadeRight ? w : slant, 0),
          [
            Color.lerp(Hue.edge, Hue.active, glow)!,
            Hue.edge.withValues(alpha: 0),
          ],
        ),
    );
    final a = accent;
    if (a != null) {
      final tick = Path()
        ..moveTo(slant, 0)
        ..lineTo(slant + 4, 0)
        ..lineTo(4, h)
        ..lineTo(0, h)
        ..close();
      canvas.drawPath(tick, Paint()..color = a);
    }
  }

  @override
  bool shouldRepaint(_BandPainter old) =>
      old.glow != glow || old.accent != accent || old.slant != slant;
}

/// A bar that fills to [value] (0..1), a dark trough behind it, its
/// colour bright at the top like the refs' gauges.
class Gauge extends StatelessWidget {
  const Gauge({
    super.key,
    required this.value,
    required this.color,
    this.height = 4,
    this.width,
    this.trail,
  });
  final double value;
  final Color color;
  final double height;
  final double? width;

  /// Where the bar was a moment ago (shown as a pale strip running down).
  final double? trail;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    height: height,
    child: CustomPaint(painter: _GaugePainter(value, color, trail)),
  );
}

class _GaugePainter extends CustomPainter {
  _GaugePainter(this.value, this.color, this.trail);
  final double value;
  final Color color;
  final double? trail;

  @override
  void paint(Canvas canvas, Size size) =>
      paintGauge(canvas, Offset.zero & size, value, color, trail: trail);

  @override
  bool shouldRepaint(_GaugePainter old) =>
      old.value != value || old.color != color || old.trail != trail;
}

/// Draws a gauge into [r].
void paintGauge(
  Canvas canvas,
  Rect r,
  double value,
  Color color, {
  double? trail,
}) {
  final skew = r.height * 0.8;
  Path band(double x0, double x1) => Path()
    ..moveTo(r.left + x0 + skew, r.top)
    ..lineTo(r.left + x1 + skew, r.top)
    ..lineTo(r.left + x1, r.bottom)
    ..lineTo(r.left + x0, r.bottom)
    ..close();
  final w = r.width - skew;
  canvas.drawPath(band(0, w), Paint()..color = const Color(0xC0000000));
  final t = trail;
  if (t != null && t > value) {
    canvas.drawPath(
      band(w * value.clamp(0, 1), w * t.clamp(0, 1)),
      Paint()..color = const Color(0xFFF8E8D0),
    );
  }
  final v = value.clamp(0.0, 1.0);
  if (v <= 0) return;
  canvas.drawPath(
    band(0, w * v),
    Paint()
      ..shader = ui.Gradient.linear(
        r.topLeft,
        r.bottomLeft,
        [
          Color.lerp(color, Colors.white, 0.45)!,
          color,
          Color.lerp(color, Colors.black, 0.35)!,
        ],
        [0, 0.45, 1],
      ),
  );
}

/// The HP gauge's colour for [share] of the HP left.
Color hpColor(double share) => share > 0.5
    ? Hue.hpHigh
    : share > 0.25
    ? Hue.hpLow
    : Hue.hpDanger;
