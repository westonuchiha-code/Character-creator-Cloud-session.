// Shared painting for the poster layouts: placing cut-outs, tones (one
// ink, a tint, a white cut edge), grounds (gradients, skies, paper),
// print wear (grain, creases, scratches, worn edges) and a few drawn
// shapes (bursts, rules, boxes). Everything in poster units (600 x 900).
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'poster_shoot.dart' show Cutout;
import 'poster_type.dart';

/// The poster's design size.
const posterW = 600.0, posterH = 900.0;
const posterRect = ui.Rect.fromLTWH(0, 0, posterW, posterH);

ui.Paint get _img => ui.Paint()..filterQuality = ui.FilterQuality.medium;

/// Where [cut] lands with its feet at [foot] and its figure [height]
/// tall (a person's height scaled by how tall it really stands, against
/// [adult] metres).
ui.Rect placeAt(
  Cutout cut,
  ui.Offset foot,
  double height, {
  double adult = 1.7,
  bool real = true,
}) {
  final h = real ? height * (cut.metres / adult).clamp(0.55, 1.35) : height;
  final w = h * cut.aspect;
  return ui.Rect.fromLTWH(
    foot.dx - w * cut.foot.dx,
    foot.dy - h * cut.foot.dy,
    w,
    h,
  );
}

/// [cut] fitted inside [box] (kept whole, centred; [alignY] -1 top .. 1
/// bottom).
ui.Rect fitIn(Cutout cut, ui.Rect box, {double alignY = 0}) {
  final k = math.min(
    box.width / cut.image.width,
    box.height / cut.image.height,
  );
  final w = cut.image.width * k, h = cut.image.height * k;
  return ui.Rect.fromLTWH(
    box.center.dx - w / 2,
    box.top + (box.height - h) * (alignY + 1) / 2,
    w,
    h,
  );
}

ui.Rect _src(ui.Image i) =>
    ui.Rect.fromLTWH(0, 0, i.width.toDouble(), i.height.toDouble());

/// Draws [cut] into [r].
void drawCut(ui.Canvas c, Cutout cut, ui.Rect r, {ui.Paint? paint}) =>
    c.drawImageRect(cut.image, _src(cut.image), r, paint ?? _img);

/// [i] covering [r] (cropped to it, centred at [focus] of the picture).
void drawCover(
  ui.Canvas c,
  ui.Image i,
  ui.Rect r, {
  ui.Offset focus = const ui.Offset(0.5, 0.5),
  ui.Paint? paint,
}) {
  final k = math.max(r.width / i.width, r.height / i.height);
  final sw = r.width / k, sh = r.height / k;
  final sx = ((i.width - sw) * focus.dx).clamp(0.0, i.width - sw);
  final sy = ((i.height - sh) * focus.dy).clamp(0.0, i.height - sh);
  c.save();
  c.clipRect(r);
  c.drawImageRect(
    i,
    ui.Rect.fromLTWH(sx.toDouble(), sy.toDouble(), sw, sh),
    r,
    paint ?? _img,
  );
  c.restore();
}

/// A soft shadow on the ground under feet at [foot].
void footShadow(
  ui.Canvas c,
  ui.Offset foot,
  double w, {
  double alpha = 0.22,
  ui.Color color = const ui.Color(0xFF000000),
}) {
  c.drawOval(
    ui.Rect.fromCenter(center: foot, width: w, height: w * 0.22),
    ui.Paint()
      ..color = color.withValues(alpha: alpha)
      ..maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, w * 0.08),
  );
}

/// A paint that prints a cut-out in one [ink]: its darks solid, its
/// lights clear (a one-colour screen print). [contrast] sharpens it.
ui.Paint oneInk(ui.Color ink, {double contrast = 1.6, double lift = 0}) =>
    ui.Paint()
      ..filterQuality = ui.FilterQuality.medium
      ..colorFilter = ui.ColorFilter.matrix([
        0, 0, 0, 0, ink.r * 255, //
        0, 0, 0, 0, ink.g * 255,
        0, 0, 0, 0, ink.b * 255,
        -0.30 * contrast, -0.59 * contrast, -0.11 * contrast,
        contrast, lift * 255,
      ]);

/// A paint that turns a cut-out into flat [color] (its shape only).
ui.Paint flat(ui.Color color) =>
    ui.Paint()..colorFilter = ui.ColorFilter.mode(color, ui.BlendMode.srcIn);

/// A paint that toward [color] tints a cut-out by [amount] (0..1), its
/// lights and darks kept.
ui.Paint tinted(ui.Color color, double amount, {double light = 1}) {
  final k = 1 - amount;
  final lr = color.r * amount, lg = color.g * amount, lb = color.b * amount;
  // (Luminance carries the shading; the tint takes the hue.)
  return ui.Paint()
    ..filterQuality = ui.FilterQuality.medium
    ..colorFilter = ui.ColorFilter.matrix([
      (k + lr * 0.30 * 1.2) * light, lr * 0.59 * 1.2 * light,
      lr * 0.11 * 1.2 * light, 0, 0, //
      lg * 0.30 * 1.2 * light, (k + lg * 0.59 * 1.2) * light,
      lg * 0.11 * 1.2 * light, 0, 0,
      lb * 0.30 * 1.2 * light, lb * 0.59 * 1.2 * light,
      (k + lb * 0.11 * 1.2) * light, 0, 0,
      0, 0, 0, 1, 0,
    ]);
}

/// [cut] in [r] with a [color] edge [width] wide round it (a cut-out
/// sticker edge).
void drawEdged(
  ui.Canvas c,
  Cutout cut,
  ui.Rect r, {
  double width = 4,
  ui.Color color = const ui.Color(0xFFFFFFFF),
  ui.Paint? paint,
}) {
  final edge = flat(color);
  for (var a = 0; a < 16; a++) {
    final t = a / 16 * math.pi * 2;
    drawCut(
      c,
      cut,
      r.shift(ui.Offset(math.cos(t) * width, math.sin(t) * width)),
      paint: edge,
    );
  }
  drawCut(c, cut, r, paint: paint);
}

/// A gradient down [r] through [colors] (evenly, or at [stops]).
void vertical(
  ui.Canvas c,
  ui.Rect r,
  List<ui.Color> colors, [
  List<double>? stops,
]) => c.drawRect(
  r,
  ui.Paint()
    ..shader = ui.Gradient.linear(
      r.topCenter,
      r.bottomCenter,
      colors,
      stops ??
          (colors.length > 2
              ? [
                  for (var i = 0; i < colors.length; i++)
                    i / (colors.length - 1),
                ]
              : null),
    ),
);

/// Darkened corners.
void vignette(ui.Canvas c, ui.Rect r, {double alpha = 0.45}) => c.drawRect(
  r,
  ui.Paint()
    ..shader = ui.Gradient.radial(
      r.center,
      math.max(r.width, r.height) * 0.72,
      [const ui.Color(0x00000000), ui.Color.fromRGBO(0, 0, 0, alpha)],
      [0.55, 1],
    ),
);

/// Fine print grain: specks of [light] and [dark] over [r].
void grain(
  ui.Canvas c,
  ui.Rect r,
  int seed, {
  double amount = 1,
  ui.Color light = const ui.Color(0xFFFFFFFF),
  ui.Color dark = const ui.Color(0xFF000000),
}) {
  final rnd = math.Random(seed);
  final n = (r.width * r.height / 180 * amount).round();
  final lp = <ui.Offset>[], dp = <ui.Offset>[];
  for (var i = 0; i < n; i++) {
    final p = ui.Offset(
      r.left + rnd.nextDouble() * r.width,
      r.top + rnd.nextDouble() * r.height,
    );
    (rnd.nextBool() ? lp : dp).add(p);
  }
  c.drawPoints(
    ui.PointMode.points,
    lp,
    ui.Paint()
      ..color = light.withValues(alpha: 0.10)
      ..strokeWidth = 1.1,
  );
  c.drawPoints(
    ui.PointMode.points,
    dp,
    ui.Paint()
      ..color = dark.withValues(alpha: 0.08)
      ..strokeWidth = 1.1,
  );
}

/// Fold creases: a poster folded in half and in half again, a light line
/// with a shadowed side.
void creases(
  ui.Canvas c,
  ui.Rect r, {
  double alpha = 0.14,
  bool across = true,
}) {
  final l = ui.Paint()
    ..color = ui.Color.fromRGBO(255, 255, 255, alpha * 1.6)
    ..strokeWidth = 1.2;
  final d = ui.Paint()
    ..color = ui.Color.fromRGBO(0, 0, 0, alpha)
    ..strokeWidth = 1.4
    ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 1.2);
  final x = r.center.dx, y = r.center.dy;
  c.drawLine(ui.Offset(x + 1.2, r.top), ui.Offset(x + 1.2, r.bottom), d);
  c.drawLine(ui.Offset(x, r.top), ui.Offset(x, r.bottom), l);
  if (across) {
    c.drawLine(ui.Offset(r.left, y + 1.2), ui.Offset(r.right, y + 1.2), d);
    c.drawLine(ui.Offset(r.left, y), ui.Offset(r.right, y), l);
  }
}

/// Wear on an old print: thin scratches, scuffed specks and edges rubbed
/// through to [paper].
void printWear(
  ui.Canvas c,
  ui.Rect r,
  int seed, {
  ui.Color paper = const ui.Color(0xFFF1EADC),
  double amount = 1,
}) {
  final rnd = math.Random(seed * 31 + 7);
  final p = ui.Paint()
    ..color = paper.withValues(alpha: 0.55)
    ..strokeWidth = 0.7
    ..style = ui.PaintingStyle.stroke;
  // Scratches: long thin hairlines, mostly up and down.
  for (var i = 0; i < 26 * amount; i++) {
    final x = r.left + rnd.nextDouble() * r.width;
    final y = r.top + rnd.nextDouble() * r.height;
    final len = 30 + rnd.nextDouble() * 180;
    final a = math.pi / 2 + (rnd.nextDouble() - 0.5) * 0.5;
    final path = ui.Path()..moveTo(x, y);
    var px = x, py = y;
    for (var k = 0; k < 6; k++) {
      px += math.cos(a) * len / 6 + (rnd.nextDouble() - 0.5) * 2;
      py += math.sin(a) * len / 6;
      path.lineTo(px, py);
    }
    p.color = paper.withValues(alpha: 0.18 + rnd.nextDouble() * 0.3);
    c.drawPath(path, p);
  }
  // Scuffs: small rubbed patches.
  final s = ui.Paint();
  for (var i = 0; i < 120 * amount; i++) {
    s.color = paper.withValues(alpha: 0.12 + rnd.nextDouble() * 0.35);
    c.drawCircle(
      ui.Offset(
        r.left + rnd.nextDouble() * r.width,
        r.top + rnd.nextDouble() * r.height,
      ),
      0.4 + rnd.nextDouble() * 1.6,
      s,
    );
  }
  // Rubbed edges: the ink worn through near the border.
  final e = ui.Paint()
    ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 2);
  for (var i = 0; i < 160 * amount; i++) {
    final side = rnd.nextInt(4);
    final t = rnd.nextDouble();
    final d = math.pow(rnd.nextDouble(), 3) * 14;
    final o = switch (side) {
      0 => ui.Offset(r.left + t * r.width, r.top + d),
      1 => ui.Offset(r.left + t * r.width, r.bottom - d),
      2 => ui.Offset(r.left + d, r.top + t * r.height),
      _ => ui.Offset(r.right - d, r.top + t * r.height),
    };
    e.color = paper.withValues(alpha: 0.25 + rnd.nextDouble() * 0.5);
    c.drawCircle(o, 1 + rnd.nextDouble() * 3, e);
  }
}

/// Paper: [base] with fibres and a faint blotchy tone.
void paper(
  ui.Canvas c,
  ui.Rect r,
  ui.Color base,
  int seed, {
  double fibres = 1,
}) {
  c.drawRect(r, ui.Paint()..color = base);
  final rnd = math.Random(seed * 13 + 3);
  final blot = ui.Paint()
    ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 40);
  for (var i = 0; i < 14; i++) {
    blot.color =
        (rnd.nextBool()
                ? const ui.Color(0xFFFFFFFF)
                : const ui.Color(0xFF000000))
            .withValues(alpha: 0.025 + rnd.nextDouble() * 0.03);
    c.drawCircle(
      ui.Offset(
        r.left + rnd.nextDouble() * r.width,
        r.top + rnd.nextDouble() * r.height,
      ),
      40 + rnd.nextDouble() * 120,
      blot,
    );
  }
  final f = ui.Paint()..strokeWidth = 0.6;
  for (var i = 0; i < 900 * fibres; i++) {
    final x = r.left + rnd.nextDouble() * r.width;
    final y = r.top + rnd.nextDouble() * r.height;
    final a = rnd.nextDouble() * math.pi;
    final l = 2 + rnd.nextDouble() * 7;
    f.color =
        (rnd.nextBool()
                ? const ui.Color(0xFFFFFFFF)
                : const ui.Color(0xFF000000))
            .withValues(alpha: 0.05 + rnd.nextDouble() * 0.06);
    c.drawLine(
      ui.Offset(x, y),
      ui.Offset(x + math.cos(a) * l, y + math.sin(a) * l),
      f,
    );
  }
}

/// Lines out from [o] between radii [r0] and [r1], [n] of them, each
/// coloured along its length by [colors].
void radialBurst(
  ui.Canvas c,
  ui.Offset o,
  double r0,
  double r1,
  int n,
  List<ui.Color> colors, {
  double width = 1.4,
  double turn = 0,
  int seed = 1,
  double jitter = 0,
}) {
  final rnd = math.Random(seed);
  for (var i = 0; i < n; i++) {
    final a = turn + i / n * math.pi * 2 + (rnd.nextDouble() - 0.5) * jitter;
    final s = ui.Offset(o.dx + math.cos(a) * r0, o.dy + math.sin(a) * r0);
    final e = ui.Offset(o.dx + math.cos(a) * r1, o.dy + math.sin(a) * r1);
    c.drawLine(
      s,
      e,
      ui.Paint()
        ..strokeWidth = width
        ..shader = ui.Gradient.linear(s, e, colors, [
          for (var i = 0; i < colors.length; i++) i / (colors.length - 1),
        ]),
    );
  }
}

/// Speed streaks: wedges out from [o], light at their far ends.
void speedBurst(
  ui.Canvas c,
  ui.Offset o,
  double reach,
  ui.Color color, {
  int n = 46,
  int seed = 3,
}) {
  final rnd = math.Random(seed);
  for (var i = 0; i < n; i++) {
    final a = rnd.nextDouble() * math.pi * 2;
    final w = 0.008 + rnd.nextDouble() * 0.03;
    final r0 = reach * (0.12 + rnd.nextDouble() * 0.2);
    final r1 = reach * (0.7 + rnd.nextDouble() * 0.6);
    final path = ui.Path()
      ..moveTo(o.dx + math.cos(a) * r0, o.dy + math.sin(a) * r0)
      ..lineTo(o.dx + math.cos(a - w) * r1, o.dy + math.sin(a - w) * r1)
      ..lineTo(o.dx + math.cos(a + w) * r1, o.dy + math.sin(a + w) * r1)
      ..close();
    c.drawPath(
      path,
      ui.Paint()
        ..shader = ui.Gradient.radial(o, r1, [
          color.withValues(alpha: 0),
          color.withValues(alpha: 0.5 + rnd.nextDouble() * 0.4),
        ]),
    );
  }
}

/// A five-pointed star (a flyer's divider).
void star(ui.Canvas c, ui.Offset o, double r, ui.Color color) {
  final p = ui.Path();
  for (var i = 0; i < 10; i++) {
    final a = -math.pi / 2 + i * math.pi / 5;
    final k = i.isEven ? r : r * 0.42;
    final q = ui.Offset(o.dx + math.cos(a) * k, o.dy + math.sin(a) * k);
    i == 0 ? p.moveTo(q.dx, q.dy) : p.lineTo(q.dx, q.dy);
  }
  p.close();
  c.drawPath(p, ui.Paint()..color = color);
}

/// [run] drawn with an outline [width] of [outline] round it, then
/// filled with [fill]. Its inked top at [y], its left at [x].
void outlined(
  ui.Canvas c,
  TypeRun run,
  double x,
  double y,
  ui.Color fill,
  ui.Color outline,
  double width, {
  ui.Offset shadow = ui.Offset.zero,
  ui.Color? shadowColor,
}) {
  if (shadow != ui.Offset.zero) {
    for (var a = 0; a < 12; a++) {
      final t = a / 12 * math.pi * 2;
      run.paint(
        c,
        x + shadow.dx + math.cos(t) * width,
        y + shadow.dy + math.sin(t) * width,
        shadowColor ?? outline,
      );
    }
  }
  for (var a = 0; a < 12; a++) {
    final t = a / 12 * math.pi * 2;
    run.paint(c, x + math.cos(t) * width, y + math.sin(t) * width, outline);
  }
  run.paint(c, x, y, fill);
}

/// Eats specks out of whatever was drawn in [r] since [c.saveLayer]
/// (distressed stencil letters). Call inside a layer.
void distress(ui.Canvas c, ui.Rect r, int seed, {double amount = 1}) {
  final rnd = math.Random(seed * 17 + 5);
  final out = ui.Paint()..blendMode = ui.BlendMode.dstOut;
  for (var i = 0; i < r.width * r.height / 60 * amount; i++) {
    out.color = ui.Color.fromRGBO(0, 0, 0, 0.5 + rnd.nextDouble() * 0.5);
    c.drawCircle(
      ui.Offset(
        r.left + rnd.nextDouble() * r.width,
        r.top + rnd.nextDouble() * r.height,
      ),
      0.3 + math.pow(rnd.nextDouble(), 3) * 3.2,
      out,
    );
  }
  // A few longer scrapes.
  final s = ui.Paint()
    ..blendMode = ui.BlendMode.dstOut
    ..strokeWidth = 1.2;
  for (var i = 0; i < 14 * amount; i++) {
    final x = r.left + rnd.nextDouble() * r.width;
    final y = r.top + rnd.nextDouble() * r.height;
    s.color = ui.Color.fromRGBO(0, 0, 0, 0.4 + rnd.nextDouble() * 0.5);
    c.drawLine(
      ui.Offset(x, y),
      ui.Offset(
        x + 10 + rnd.nextDouble() * 40,
        y + (rnd.nextDouble() - 0.5) * 4,
      ),
      s,
    );
  }
}

/// A city's skyline along [baseY] across [r]: blocks of [tone] with a
/// few lit windows of [lit]; [seed] places them.
void skyline(
  ui.Canvas c,
  ui.Rect r,
  double baseY,
  double maxH,
  ui.Color tone,
  ui.Color lit,
  int seed, {
  double windows = 1,
}) {
  final rnd = math.Random(seed);
  final p = ui.Paint()..color = tone;
  final w = ui.Paint()..color = lit;
  var x = r.left - 4;
  while (x < r.right) {
    final bw = 8 + rnd.nextDouble() * 26;
    final bh = maxH * (0.2 + math.pow(rnd.nextDouble(), 1.6) * 0.8);
    c.drawRect(ui.Rect.fromLTWH(x, baseY - bh, bw, bh + 1), p);
    if (rnd.nextDouble() < 0.2) {
      // (A mast on a tall one.)
      c.drawRect(ui.Rect.fromLTWH(x + bw / 2, baseY - bh - 8, 1, 8), p);
    }
    for (var wy = baseY - bh + 3; wy < baseY - 2; wy += 3.2) {
      for (var wx = x + 2; wx < x + bw - 2; wx += 3) {
        if (rnd.nextDouble() < 0.16 * windows) {
          w.color = lit.withValues(alpha: 0.5 + rnd.nextDouble() * 0.5);
          c.drawRect(ui.Rect.fromLTWH(wx, wy, 1.3, 1.3), w);
        }
      }
    }
    x += bw + rnd.nextDouble() * 2;
  }
}

/// A palm's silhouette rooted at [foot], [h] tall, leaning by [lean].
void palm(
  ui.Canvas c,
  ui.Offset foot,
  double h,
  ui.Color color, {
  double lean = 0.12,
}) {
  final top = ui.Offset(foot.dx + h * lean, foot.dy - h);
  final trunk = ui.Path()
    ..moveTo(foot.dx - h * 0.025, foot.dy)
    ..quadraticBezierTo(
      foot.dx + h * lean * 0.2,
      foot.dy - h * 0.5,
      top.dx - h * 0.012,
      top.dy,
    )
    ..lineTo(top.dx + h * 0.012, top.dy)
    ..quadraticBezierTo(
      foot.dx + h * lean * 0.2 + h * 0.03,
      foot.dy - h * 0.5,
      foot.dx + h * 0.025,
      foot.dy,
    )
    ..close();
  final p = ui.Paint()..color = color;
  c.drawPath(trunk, p);
  for (var i = 0; i < 9; i++) {
    final a = -math.pi / 2 + (i - 4) * 0.42;
    final len = h * (0.32 + (i % 3) * 0.05);
    final droop = h * 0.12;
    final end = ui.Offset(
      top.dx + math.cos(a) * len,
      top.dy + math.sin(a) * len * 0.45 + droop,
    );
    final mid = ui.Offset(
      top.dx + math.cos(a) * len * 0.5,
      top.dy + math.sin(a) * len * 0.5 - h * 0.03,
    );
    final n = ui.Offset(-math.sin(a), math.cos(a)) * (h * 0.028);
    final leaf = ui.Path()
      ..moveTo(top.dx, top.dy)
      ..quadraticBezierTo(mid.dx + n.dx, mid.dy + n.dy, end.dx, end.dy)
      ..quadraticBezierTo(mid.dx - n.dx, mid.dy - n.dy, top.dx, top.dy)
      ..close();
    c.drawPath(leaf, p);
  }
}

/// Soft clouds: a few blurred white blobs in a row from [o].
void cloud(ui.Canvas c, ui.Offset o, double w, {double alpha = 0.85}) {
  final p = ui.Paint()
    ..color = ui.Color.fromRGBO(255, 255, 255, alpha)
    ..maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, w * 0.06);
  for (var i = 0; i < 5; i++) {
    final t = i / 4;
    c.drawCircle(
      ui.Offset(o.dx + (t - 0.5) * w, o.dy - math.sin(t * math.pi) * w * 0.12),
      w * (0.12 + math.sin(t * math.pi) * 0.1),
      p,
    );
  }
}
