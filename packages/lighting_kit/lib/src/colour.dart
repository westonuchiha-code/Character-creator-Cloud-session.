/// Colours as the export writes them.
library;

/// `#RRGGBB`.
String hex(int c) =>
    '#${(c & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

/// `#AARRGGBB` (a glow: its alpha is how strong).
String hex8(int c) =>
    '#${(c & 0xFFFFFFFF).toRadixString(16).padLeft(8, '0').toUpperCase()}';

/// From `#RRGGBB` (solid) or `#AARRGGBB`.
int? colourFromHex(Object? s) {
  if (s is! String || !s.startsWith('#')) return null;
  final v = int.tryParse(s.substring(1), radix: 16);
  if (v == null) return null;
  if (s.length == 7) return 0xFF000000 | v;
  if (s.length == 9) return v;
  return null;
}

/// [a] to [b], [t] of the way (each channel, the alpha too).
int mixColour(int a, int b, double t) {
  int ch(int sh) {
    final x = (a >> sh) & 255, y = (b >> sh) & 255;
    return (x + (y - x) * t).round().clamp(0, 255);
  }

  return ch(24) << 24 | ch(16) << 16 | ch(8) << 8 | ch(0);
}

/// [c] times [k] (its alpha kept), each channel held to 255.
int scaleColour(int c, double k) {
  int ch(int sh) => (((c >> sh) & 255) * k).round().clamp(0, 255);
  return (c & 0xFF000000) | ch(16) << 16 | ch(8) << 8 | ch(0);
}
