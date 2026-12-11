import 'dart:typed_data';

/// One character's picture: a small bitmap placed in the font's cell.
///
/// [top] is the row of the cell the bitmap's first row sits on (row 0 is the
/// top of the cell), [left] the column offset from the pen position, and
/// [advance] how far the pen moves after it.
class Glyph {
  Glyph({
    required this.width,
    required this.height,
    required this.bits,
    required this.advance,
    this.left = 0,
    this.top = 0,
  }) : assert(bits.length == width * height);

  /// Rows of '#' (ink) and '.' (empty) separated by '/', e.g. `'.#./###'`.
  /// An empty string is a blank glyph (a space) with no bitmap.
  factory Glyph.parse(
    String rows, {
    int top = 0,
    int left = 0,
    int? advance,
    int gap = 1,
  }) {
    if (rows.isEmpty) {
      return Glyph(
        width: 0,
        height: 0,
        bits: Uint8List(0),
        advance: advance ?? 4,
        left: left,
        top: top,
      );
    }
    final lines = rows.split('/');
    final w = lines.first.length;
    final bits = Uint8List(w * lines.length);
    for (var y = 0; y < lines.length; y++) {
      final l = lines[y];
      if (l.length != w) {
        throw FormatException('Uneven glyph row ${y + 1} in "$rows"');
      }
      for (var x = 0; x < w; x++) {
        final c = l[x];
        if (c == '#') {
          bits[y * w + x] = 1;
        } else if (c != '.') {
          throw FormatException('Bad glyph character "$c" in "$rows"');
        }
      }
    }
    return Glyph(
      width: w,
      height: lines.length,
      bits: bits,
      advance: advance ?? left + w + gap,
      left: left,
      top: top,
    );
  }

  factory Glyph.fromJson(Map<String, dynamic> j) => Glyph.parse(
    j['rows'] as String? ?? '',
    top: (j['top'] as num?)?.toInt() ?? 0,
    left: (j['left'] as num?)?.toInt() ?? 0,
    advance: (j['adv'] as num).toInt(),
  );

  final int width, height;
  final Uint8List bits;
  final int advance, left, top;

  bool get isBlank => !bits.any((b) => b != 0);

  /// Is the bitmap's dot at ([x], [y]) ink? (bitmap coordinates)
  bool ink(int x, int y) =>
      x >= 0 && y >= 0 && x < width && y < height && bits[y * width + x] != 0;

  /// The rows as text, '#' and '.' separated by '/'.
  String get rows {
    final b = StringBuffer();
    for (var y = 0; y < height; y++) {
      if (y > 0) b.write('/');
      for (var x = 0; x < width; x++) {
        b.write(bits[y * width + x] != 0 ? '#' : '.');
      }
    }
    return b.toString();
  }

  Glyph copyWith({int? advance, int? left, int? top}) => Glyph(
    width: width,
    height: height,
    bits: bits,
    advance: advance ?? this.advance,
    left: left ?? this.left,
    top: top ?? this.top,
  );

  Map<String, dynamic> toJson() => {
    'rows': rows,
    'adv': advance,
    if (left != 0) 'left': left,
    if (top != 0) 'top': top,
  };
}
