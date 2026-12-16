// Small drawing helpers shared by the kit's pieces.
import 'package:font_kit/font_kit.dart';
import 'package:pixel_kit/pixel_kit.dart';

import 'piece.dart';

final _fonts = <String, PixelFont>{};

/// One of font_kit's fonts, built once.
PixelFont uiFont(String id) => _fonts[id] ??= buildFontById(id)!;

/// [text] in [font], cropped tight to its ink (outline included).
Px textPx(String text, String font, int color, {int? outline}) {
  final f = uiFont(font);
  final style = PixelTextStyle(color: color, outline: outline);
  final m = f.measure(text, style: style);
  final w = m.width + 4, h = m.height + 4;
  final b = PixelBuffer(w, h);
  f.draw(b, text, 2, 2, style: style);
  return crop(Px.of(w, h, b.pixels));
}

/// [p] cut down to the box round its solid dots.
Px crop(Px p) {
  var x0 = p.w, y0 = p.h, x1 = -1, y1 = -1;
  for (var y = 0; y < p.h; y++) {
    for (var x = 0; x < p.w; x++) {
      if (!p.solid(x, y)) continue;
      if (x < x0) x0 = x;
      if (x > x1) x1 = x;
      if (y < y0) y0 = y;
      if (y > y1) y1 = y;
    }
  }
  if (x1 < 0) return Px(1, 1);
  final o = Px(x1 - x0 + 1, y1 - y0 + 1);
  o.paste(p, -x0, -y0);
  return o;
}

/// True inside a pixel-art disc of radius [r] round ([cx], [cy]).
bool inDisc(num x, num y, num cx, num cy, num r) {
  final dx = x - cx, dy = y - cy;
  return dx * dx + dy * dy <= r * r + r * 0.6;
}

/// [c] with its brightness scaled by [k] (darker below 1).
int scaleColour(int c, double k) => argb(
  alphaOf(c),
  (redOf(c) * k).round().clamp(0, 255),
  (greenOf(c) * k).round().clamp(0, 255),
  (blueOf(c) * k).round().clamp(0, 255),
);

/// [a] and [b] mixed ([t] = 0 is [a]).
int mixColour(int a, int b, double t) => argb(
  (alphaOf(a) + (alphaOf(b) - alphaOf(a)) * t).round(),
  (redOf(a) + (redOf(b) - redOf(a)) * t).round(),
  (greenOf(a) + (greenOf(b) - greenOf(a)) * t).round(),
  (blueOf(a) + (blueOf(b) - blueOf(a)) * t).round(),
);

/// Every solid dot of [p] set to [c] (keeps the shape).
Px silhouette(Px p, int c) {
  final o = Px(p.w, p.h);
  for (var i = 0; i < p.px.length; i++) {
    if (alphaOf(p.px[i]) != 0) o.px[i] = c;
  }
  return o;
}
