import 'dart:typed_data';

import 'ttf.dart';

/// A small TrueType reader, enough to check files made by [exportTtf]
/// (and other simple fonts): tables, cmap format 4, metrics, outlines, kern.
class TtfFile {
  TtfFile._(this._d, this.tables);

  /// Reads [bytes]; throws [FormatException] if the file is damaged.
  factory TtfFile.parse(Uint8List bytes) {
    final d = ByteData.sublistView(bytes);
    if (bytes.length < 12 || d.getUint32(0) != 0x00010000) {
      throw const FormatException('Not a TrueType file');
    }
    final n = d.getUint16(4);
    final tables = <String, ({int offset, int length, int checksum})>{};
    for (var i = 0; i < n; i++) {
      final p = 12 + 16 * i;
      final tag = String.fromCharCodes(bytes.sublist(p, p + 4));
      final off = d.getUint32(p + 8), len = d.getUint32(p + 12);
      if (off + len > bytes.length) {
        throw FormatException('Table $tag runs past the end');
      }
      final sum = ttfChecksum(Uint8List.sublistView(bytes, off, off + len));
      if (tag != 'head' && sum != d.getUint32(p + 4)) {
        throw FormatException('Bad checksum for table $tag');
      }
      tables[tag] = (offset: off, length: len, checksum: sum);
    }
    if (ttfChecksum(bytes) != 0xB1B0AFBA) {
      throw const FormatException('Bad file checksum (head adjustment)');
    }
    return TtfFile._(d, tables);
  }

  final ByteData _d;
  final Map<String, ({int offset, int length, int checksum})> tables;

  int _u16(String t, int o) => _d.getUint16(tables[t]!.offset + o);
  int _i16(String t, int o) => _d.getInt16(tables[t]!.offset + o);
  int _u32(String t, int o) => _d.getUint32(tables[t]!.offset + o);

  int get unitsPerEm => _u16('head', 18);
  int get numGlyphs => _u16('maxp', 4);
  int get ascender => _i16('hhea', 4);
  int get descender => _i16('hhea', 6);
  int get lineGap => _i16('hhea', 8);
  int get numberOfHMetrics => _u16('hhea', 34);
  int get indexToLocFormat => _i16('head', 50);
  int get magic => _u32('head', 12);

  int advanceOf(int gid) => _u16('hmtx', 4 * gid);
  int lsbOf(int gid) => _i16('hmtx', 4 * gid + 2);

  /// name table: Windows records by id.
  Map<int, String> get names {
    final t = tables['name']!;
    final count = _u16('name', 2);
    final strOff = t.offset + _u16('name', 4);
    final out = <int, String>{};
    for (var i = 0; i < count; i++) {
      final p = t.offset + 6 + 12 * i;
      final id = _d.getUint16(p + 6);
      final len = _d.getUint16(p + 8), off = _d.getUint16(p + 10);
      final units = [
        for (var k = 0; k < len; k += 2) _d.getUint16(strOff + off + k),
      ];
      out[id] = String.fromCharCodes(units);
    }
    return out;
  }

  /// code point -> glyph id, from the (3,1) format 4 subtable.
  Map<int, int> get cmap {
    final base = tables['cmap']!.offset;
    final n = _u16('cmap', 2);
    int? sub;
    for (var i = 0; i < n; i++) {
      final p = base + 4 + 8 * i;
      if (_d.getUint16(p) == 3 && _d.getUint16(p + 2) == 1) {
        sub = base + _d.getUint32(p + 4);
      }
    }
    if (sub == null) throw const FormatException('No (3,1) cmap');
    if (_d.getUint16(sub) != 4) {
      throw const FormatException('cmap not format 4');
    }
    final segX2 = _d.getUint16(sub + 6);
    final seg = segX2 ~/ 2;
    final endO = sub + 14;
    final startO = endO + segX2 + 2;
    final deltaO = startO + segX2;
    final rangeO = deltaO + segX2;
    final out = <int, int>{};
    for (var s = 0; s < seg; s++) {
      final end = _d.getUint16(endO + 2 * s);
      final start = _d.getUint16(startO + 2 * s);
      final delta = _d.getInt16(deltaO + 2 * s);
      final ro = _d.getUint16(rangeO + 2 * s);
      for (var c = start; c <= end; c++) {
        if (c == 0xFFFF) continue;
        int gid;
        if (ro == 0) {
          gid = (c + delta) & 0xFFFF;
        } else {
          final p = rangeO + 2 * s + ro + 2 * (c - start);
          gid = _d.getUint16(p);
          if (gid != 0) gid = (gid + delta) & 0xFFFF;
        }
        if (gid != 0) out[c] = gid;
      }
    }
    return out;
  }

  /// Kerning pairs: (left gid, right gid) -> font units.
  Map<(int, int), int> get kern {
    if (!tables.containsKey('kern')) return {};
    final t = tables['kern']!.offset;
    final n = _d.getUint16(t + 10 + 0);
    final out = <(int, int), int>{};
    var p = t + 18;
    for (var i = 0; i < n; i++) {
      out[(_d.getUint16(p), _d.getUint16(p + 2))] = _d.getInt16(p + 4);
      p += 6;
    }
    return out;
  }

  /// Outline points of glyph [gid]: one list of (x, y, onCurve) per contour.
  List<List<(int, int, bool)>> outline(int gid) {
    final loca = tables['loca']!.offset;
    final glyf = tables['glyf']!.offset;
    final long = indexToLocFormat == 1;
    final a = long
        ? _d.getUint32(loca + 4 * gid)
        : _d.getUint16(loca + 2 * gid) * 2;
    final b = long
        ? _d.getUint32(loca + 4 * gid + 4)
        : _d.getUint16(loca + 2 * gid + 2) * 2;
    if (b == a) return [];
    var p = glyf + a;
    final nc = _d.getInt16(p);
    if (nc < 0) throw const FormatException('Composite glyphs not supported');
    p += 10;
    final ends = [for (var i = 0; i < nc; i++) _d.getUint16(p + 2 * i)];
    p += 2 * nc;
    final insLen = _d.getUint16(p);
    p += 2 + insLen;
    final np = ends.isEmpty ? 0 : ends.last + 1;
    final flags = <int>[];
    while (flags.length < np) {
      final f = _d.getUint8(p++);
      flags.add(f);
      if (f & 8 != 0) {
        var r = _d.getUint8(p++);
        while (r-- > 0) {
          flags.add(f);
        }
      }
    }
    final xs = <int>[], ys = <int>[];
    var v = 0;
    for (final f in flags) {
      if (f & 2 != 0) {
        final dx = _d.getUint8(p++);
        v += f & 16 != 0 ? dx : -dx;
      } else if (f & 16 == 0) {
        v += _d.getInt16(p);
        p += 2;
      }
      xs.add(v);
    }
    v = 0;
    for (final f in flags) {
      if (f & 4 != 0) {
        final dy = _d.getUint8(p++);
        v += f & 32 != 0 ? dy : -dy;
      } else if (f & 32 == 0) {
        v += _d.getInt16(p);
        p += 2;
      }
      ys.add(v);
    }
    final out = <List<(int, int, bool)>>[];
    var s = 0;
    for (final e in ends) {
      out.add([for (var i = s; i <= e; i++) (xs[i], ys[i], flags[i] & 1 != 0)]);
      s = e + 1;
    }
    return out;
  }

  /// Which dots of glyph [gid] are inked, found by testing each dot's
  /// centre against the outline (non-zero winding). Returns a set of
  /// (column, rowFromBaselineUp) where column 0 is the pen position and row
  /// 0 the dot just above the baseline. [unitsPerPixel] is the size of a dot.
  Set<(int, int)> inkDots(int gid, int unitsPerPixel) {
    final oc = outline(gid);
    final dots = <(int, int)>{};
    if (oc.isEmpty) return dots;
    var xMin = 1 << 30, xMax = -(1 << 30), yMin = 1 << 30, yMax = -(1 << 30);
    for (final c in oc) {
      for (final p in c) {
        xMin = p.$1 < xMin ? p.$1 : xMin;
        xMax = p.$1 > xMax ? p.$1 : xMax;
        yMin = p.$2 < yMin ? p.$2 : yMin;
        yMax = p.$2 > yMax ? p.$2 : yMax;
      }
    }
    for (
      var cy = yMin ~/ unitsPerPixel;
      cy < (yMax / unitsPerPixel).ceil();
      cy++
    ) {
      for (
        var cx = xMin ~/ unitsPerPixel;
        cx < (xMax / unitsPerPixel).ceil();
        cx++
      ) {
        final px = (cx + 0.5) * unitsPerPixel, py = (cy + 0.5) * unitsPerPixel;
        var wind = 0;
        for (final c in oc) {
          for (var i = 0; i < c.length; i++) {
            final a = c[i], b = c[(i + 1) % c.length];
            final ay = a.$2.toDouble(), by = b.$2.toDouble();
            if ((ay <= py && by > py) || (by <= py && ay > py)) {
              final t = (py - ay) / (by - ay);
              final x = a.$1 + t * (b.$1 - a.$1);
              if (x > px) wind += by > ay ? 1 : -1;
            }
          }
        }
        if (wind != 0) dots.add((cx, cy));
      }
    }
    return dots;
  }
}
