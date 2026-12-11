import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'font.dart';
import 'glyph.dart';

/// Writes [font] as a TrueType file (.ttf): every ink dot becomes part of a
/// square-cornered outline (neighbouring dots are merged into one shape).
///
/// One font pixel is [unitsPerPixel] font units, and the em square is the
/// font's cell height, so at a size of N x cell height the dots are exactly
/// N pixels across. Characters above U+FFFF are left out.
Uint8List exportTtf(
  PixelFont font, {
  String? family,
  String version = '1.000',
  String copyright = '',
  int unitsPerPixel = 128,
}) {
  final fam = family ?? font.name;
  final cps = font.codePoints.where((c) => c <= 0xFFFF).toList();
  // Glyph 0 is .notdef (the fallback); the rest follow in code point order.
  final glyphs = <Glyph>[font.fallback, for (final c in cps) font.glyphs[c]!];
  final upx = unitsPerPixel;
  final unitsPerEm = font.cellHeight * upx;

  // Outlines.
  final datas = <Uint8List>[];
  final boxes = <List<int>>[]; // xMin,yMin,xMax,yMax
  var maxPoints = 0, maxContours = 0;
  var gxMin = 0, gyMin = 0, gxMax = 0, gyMax = 0;
  var first = true;
  for (final g in glyphs) {
    final contours = glyphContours(g, font.ascent);
    final d = _glyfData(contours, g.left, upx);
    datas.add(d.bytes);
    boxes.add(d.box);
    maxPoints = math.max(maxPoints, d.points);
    maxContours = math.max(maxContours, contours.length);
    if (d.points > 0) {
      if (first) {
        (gxMin, gyMin, gxMax, gyMax) = (d.box[0], d.box[1], d.box[2], d.box[3]);
        first = false;
      } else {
        gxMin = math.min(gxMin, d.box[0]);
        gyMin = math.min(gyMin, d.box[1]);
        gxMax = math.max(gxMax, d.box[2]);
        gyMax = math.max(gyMax, d.box[3]);
      }
    }
  }

  final tables = <String, Uint8List>{};

  // glyf + loca (long).
  final glyf = BytesBuilder();
  final loca = ByteData(4 * (glyphs.length + 1));
  for (var i = 0; i < glyphs.length; i++) {
    loca.setUint32(4 * i, glyf.length);
    glyf.add(datas[i]);
  }
  loca.setUint32(4 * glyphs.length, glyf.length);
  tables['glyf'] = glyf.toBytes();
  tables['loca'] = loca.buffer.asUint8List();

  // head.
  final head = _W();
  head.fixed(1, 0);
  head.fixed(1, 0); // fontRevision
  head.u32(0); // checkSumAdjustment, patched below
  head.u32(0x5F0F3CF5);
  head.u16(0x000B);
  head.u16(unitsPerEm);
  head.i64(3786825600); // 2020-01-01 (seconds since 1904)
  head.i64(3786825600);
  head.i16(gxMin);
  head.i16(gyMin);
  head.i16(gxMax);
  head.i16(gyMax);
  head.u16(0); // macStyle
  head.u16(font.cellHeight); // lowestRecPPEM
  head.i16(2); // fontDirectionHint
  head.i16(1); // long loca
  head.i16(0);
  tables['head'] = head.bytes();

  // hhea + hmtx.
  var advMax = 0, minLsb = 0, minRsb = 0, xMaxExt = 0;
  var firstM = true;
  for (var i = 0; i < glyphs.length; i++) {
    advMax = math.max(advMax, glyphs[i].advance * upx);
    if (datas[i].isEmpty) continue;
    final lsb = boxes[i][0];
    final rsb = glyphs[i].advance * upx - boxes[i][2];
    if (firstM) {
      minLsb = lsb;
      minRsb = rsb;
      firstM = false;
    } else {
      minLsb = math.min(minLsb, lsb);
      minRsb = math.min(minRsb, rsb);
    }
    xMaxExt = math.max(xMaxExt, boxes[i][2]);
  }
  final hhea = _W();
  hhea.fixed(1, 0);
  hhea.i16(font.ascent * upx);
  hhea.i16(-font.descent * upx);
  hhea.i16(font.lineGap * upx);
  hhea.u16(advMax);
  hhea.i16(minLsb);
  hhea.i16(minRsb);
  hhea.i16(xMaxExt);
  hhea.i16(1); // caret rise
  hhea.i16(0);
  hhea.i16(0);
  for (var i = 0; i < 4; i++) {
    hhea.i16(0);
  }
  hhea.i16(0); // metricDataFormat
  hhea.u16(glyphs.length);
  tables['hhea'] = hhea.bytes();
  final hmtx = _W();
  for (var i = 0; i < glyphs.length; i++) {
    hmtx.u16(glyphs[i].advance * upx);
    hmtx.i16(datas[i].isEmpty ? 0 : boxes[i][0]);
  }
  tables['hmtx'] = hmtx.bytes();

  // maxp.
  final maxp = _W();
  maxp.fixed(1, 0);
  maxp.u16(glyphs.length);
  maxp.u16(maxPoints);
  maxp.u16(maxContours);
  maxp.u16(0);
  maxp.u16(0);
  maxp.u16(1);
  for (var i = 0; i < 8; i++) {
    maxp.u16(0);
  }
  tables['maxp'] = maxp.bytes();

  // OS/2 (version 4).
  final os2 = _W();
  os2.u16(4);
  os2.i16(glyphs.isEmpty ? 0 : (advMax * 0.6).round()); // xAvgCharWidth
  os2.u16(400);
  os2.u16(5);
  os2.u16(0); // fsType: installable
  final sub = unitsPerEm ~/ 5;
  os2.i16(sub); // ySubscriptXSize
  os2.i16(sub);
  os2.i16(0);
  os2.i16(sub ~/ 2);
  os2.i16(sub);
  os2.i16(sub);
  os2.i16(0);
  os2.i16(unitsPerEm ~/ 4);
  os2.i16(upx); // strikeout size
  os2.i16(unitsPerEm ~/ 3);
  os2.i16(0); // sFamilyClass
  final panose = [2, 0, 0, 9, 0, 0, 0, 0, 0, 0];
  for (final p in panose) {
    os2.u8(p);
  }
  var u1 = 0, u2 = 0;
  void range(int bit) {
    if (bit < 32) {
      u1 |= 1 << bit;
    } else {
      u2 |= 1 << (bit - 32);
    }
  }

  bool anyIn(int lo, int hi) => cps.any((c) => c >= lo && c <= hi);
  if (anyIn(0x20, 0x7E)) range(0);
  if (anyIn(0xA0, 0xFF)) range(1);
  if (anyIn(0x2000, 0x206F)) range(31);
  if (anyIn(0x20A0, 0x20CF)) range(33);
  if (anyIn(0x3000, 0x303F)) range(48);
  if (anyIn(0x3040, 0x309F)) range(49);
  if (anyIn(0x30A0, 0x30FF)) range(50);
  if (anyIn(0xFF00, 0xFFEF)) range(68);
  os2.u32(u1);
  os2.u32(u2);
  os2.u32(0);
  os2.u32(0);
  os2.bytesAdd(ascii.encode('PIXL'));
  os2.u16(0x40 | 0x80); // regular, use typo metrics
  os2.u16(cps.isEmpty ? 0 : cps.first);
  os2.u16(cps.isEmpty ? 0 : cps.last);
  os2.i16(font.ascent * upx);
  os2.i16(-font.descent * upx);
  os2.i16(font.lineGap * upx);
  os2.u16(font.ascent * upx);
  os2.u16(font.descent * upx);
  os2.u32(1 | (anyIn(0x3040, 0x30FF) ? 1 << 17 : 0)); // Latin 1, JIS/Japan
  os2.u32(0);
  os2.i16(font.xHeight * upx);
  os2.i16(font.capHeight * upx);
  os2.u16(0); // default char
  os2.u16(cps.contains(0x20) ? 0x20 : 0);
  os2.u16(0); // max context
  tables['OS/2'] = os2.bytes();

  // cmap: format 4 for (3,1) and (0,3).
  tables['cmap'] = _cmap(cps);

  // name.
  final psName = fam.replaceAll(RegExp(r'[^A-Za-z0-9]'), '');
  final names = <int, String>{
    if (copyright.isNotEmpty) 0: copyright,
    1: fam,
    2: 'Regular',
    3: '$fam $version',
    4: fam,
    5: 'Version $version',
    6: '$psName-Regular',
  };
  tables['name'] = _name(names);

  // post (format 3: no glyph names).
  final post = _W();
  post.fixed(3, 0);
  post.fixed(0, 0);
  post.i16(-upx ~/ 2);
  post.i16(upx ~/ 2);
  post.u32(0);
  post.u32(0);
  post.u32(0);
  post.u32(0);
  post.u32(0);
  tables['post'] = post.bytes();

  // kern (format 0), glyph pairs sorted.
  final gid = <int, int>{for (var i = 0; i < cps.length; i++) cps[i]: i + 1};
  final pairs = <(int, int, int)>[];
  font.kerning.forEach((k, v) {
    final a = gid[k >> 21], b = gid[k & 0x1FFFFF];
    if (a != null && b != null && v != 0) pairs.add((a, b, v * upx));
  });
  if (pairs.isNotEmpty) {
    pairs.sort((x, y) => ((x.$1 << 16) | x.$2).compareTo((y.$1 << 16) | y.$2));
    final k = _W();
    k.u16(0);
    k.u16(1);
    k.u16(0);
    k.u16(14 + 6 * pairs.length);
    k.u16(1); // horizontal
    k.u16(pairs.length);
    final entry = (math.log(pairs.length) / math.ln2).floor();
    final range = (1 << entry) * 6;
    k.u16(range);
    k.u16(entry);
    k.u16(pairs.length * 6 - range);
    for (final p in pairs) {
      k.u16(p.$1);
      k.u16(p.$2);
      k.i16(p.$3);
    }
    tables['kern'] = k.bytes();
  }

  return _assemble(tables);
}

Uint8List _cmap(List<int> cps) {
  // Segments of consecutive code points (glyph ids follow in the same order).
  final segs = <(int, int, int)>[]; // start, end, startGid
  for (var i = 0; i < cps.length; i++) {
    if (segs.isNotEmpty && segs.last.$2 + 1 == cps[i]) {
      segs[segs.length - 1] = (segs.last.$1, cps[i], segs.last.$3);
    } else {
      segs.add((cps[i], cps[i], i + 1));
    }
  }
  final n = segs.length + 1;
  final sub = _W();
  sub.u16(4);
  sub.u16(16 + 8 * n);
  sub.u16(0);
  sub.u16(n * 2);
  final entry = (math.log(n) / math.ln2).floor();
  final sr = (1 << entry) * 2;
  sub.u16(sr);
  sub.u16(entry);
  sub.u16(n * 2 - sr);
  for (final s in segs) {
    sub.u16(s.$2);
  }
  sub.u16(0xFFFF);
  sub.u16(0);
  for (final s in segs) {
    sub.u16(s.$1);
  }
  sub.u16(0xFFFF);
  for (final s in segs) {
    sub.u16((s.$3 - s.$1) & 0xFFFF);
  }
  sub.u16(1);
  for (var i = 0; i < n; i++) {
    sub.u16(0);
  }
  final w = _W();
  w.u16(0);
  w.u16(2);
  w.u16(3);
  w.u16(1);
  w.u32(20);
  w.u16(0);
  w.u16(3);
  w.u32(20);
  w.bytesAdd(sub.bytes());
  return w.bytes();
}

Uint8List _name(Map<int, String> names) {
  final ids = names.keys.toList()..sort();
  final strings = BytesBuilder();
  final w = _W();
  w.u16(0);
  w.u16(ids.length);
  w.u16(6 + 12 * ids.length);
  for (final id in ids) {
    final units = names[id]!.codeUnits;
    final b = ByteData(units.length * 2);
    for (var i = 0; i < units.length; i++) {
      b.setUint16(i * 2, units[i]);
    }
    w.u16(3);
    w.u16(1);
    w.u16(0x409);
    w.u16(id);
    w.u16(b.lengthInBytes);
    w.u16(strings.length);
    strings.add(b.buffer.asUint8List());
  }
  w.bytesAdd(strings.toBytes());
  return w.bytes();
}

Uint8List _assemble(Map<String, Uint8List> tables) {
  final tags = tables.keys.toList()..sort();
  final n = tags.length;
  final entry = (math.log(n) / math.ln2).floor();
  final sr = (1 << entry) * 16;
  var offset = 12 + 16 * n;
  final offsets = <String, int>{};
  for (final t in tags) {
    offsets[t] = offset;
    offset += (tables[t]!.length + 3) & ~3;
  }
  final out = ByteData(offset);
  out.setUint32(0, 0x00010000);
  out.setUint16(4, n);
  out.setUint16(6, sr);
  out.setUint16(8, entry);
  out.setUint16(10, n * 16 - sr);
  final bytes = out.buffer.asUint8List();
  for (var i = 0; i < n; i++) {
    final t = tags[i];
    final d = tables[t]!;
    final p = 12 + 16 * i;
    for (var k = 0; k < 4; k++) {
      bytes[p + k] = t.codeUnitAt(k);
    }
    out.setUint32(p + 4, ttfChecksum(d));
    out.setUint32(p + 8, offsets[t]!);
    out.setUint32(p + 12, d.length);
    bytes.setRange(offsets[t]!, offsets[t]! + d.length, d);
  }
  final total = ttfChecksum(bytes);
  final adj = (0xB1B0AFBA - total) & 0xFFFFFFFF;
  out.setUint32(offsets['head']! + 8, adj);
  return bytes;
}

/// The sum of a table's big-endian 32-bit words (zero padded).
int ttfChecksum(Uint8List d) {
  var sum = 0;
  for (var i = 0; i < d.length; i += 4) {
    var v = 0;
    for (var k = 0; k < 4; k++) {
      v = (v << 8) | (i + k < d.length ? d[i + k] : 0);
    }
    sum = (sum + v) & 0xFFFFFFFF;
  }
  return sum;
}

/// A closed outline: corner points ([x], [y]) in dots, y up, baseline at 0.
typedef Contour = List<(int, int)>;

/// Outlines of [g]'s ink: the outside runs clockwise, holes anticlockwise,
/// neighbouring dots merged; corners only. Dots are placed relative to the
/// pen (x) and the baseline ([ascent] rows down from the cell top).
List<Contour> glyphContours(Glyph g, int ascent) {
  // Directed edges with ink on the right-hand side.
  final out = <(int, int), List<(int, int)>>{};
  void edge((int, int) a, (int, int) b) => (out[a] ??= []).add(b);
  for (var gy = 0; gy < g.height; gy++) {
    for (var gx = 0; gx < g.width; gx++) {
      if (!g.ink(gx, gy)) continue;
      final x = g.left + gx;
      final yTop = ascent - (g.top + gy); // top edge of the dot (y up)
      final yBot = yTop - 1;
      if (!g.ink(gx - 1, gy)) edge((x, yBot), (x, yTop));
      if (!g.ink(gx, gy - 1)) edge((x, yTop), (x + 1, yTop));
      if (!g.ink(gx + 1, gy)) edge((x + 1, yTop), (x + 1, yBot));
      if (!g.ink(gx, gy + 1)) edge((x + 1, yBot), (x, yBot));
    }
  }
  final contours = <Contour>[];
  while (out.isNotEmpty) {
    final start = out.keys.first;
    final pts = <(int, int)>[start];
    var cur = start;
    var prevDir = (0, 0);
    while (true) {
      final list = out[cur]!;
      // At a pinch (two ways on) turn right, keeping touching dots apart.
      var pick = 0;
      if (list.length > 1) {
        var best = -999;
        for (var i = 0; i < list.length; i++) {
          final d = (list[i].$1 - cur.$1, list[i].$2 - cur.$2);
          final cross = prevDir.$1 * d.$2 - prevDir.$2 * d.$1;
          if (-cross > best) {
            best = -cross;
            pick = i;
          }
        }
      }
      final next = list.removeAt(pick);
      if (list.isEmpty) out.remove(cur);
      prevDir = (next.$1 - cur.$1, next.$2 - cur.$2);
      cur = next;
      if (cur == start) break;
      pts.add(cur);
    }
    // Drop points on straight runs.
    final c = <(int, int)>[];
    for (var i = 0; i < pts.length; i++) {
      final a = pts[(i + pts.length - 1) % pts.length];
      final b = pts[i];
      final d = pts[(i + 1) % pts.length];
      final cross =
          (b.$1 - a.$1) * (d.$2 - b.$2) - (b.$2 - a.$2) * (d.$1 - b.$1);
      if (cross != 0) c.add(b);
    }
    contours.add(c);
  }
  return contours;
}

({Uint8List bytes, List<int> box, int points}) _glyfData(
  List<Contour> contours,
  int left,
  int upx,
) {
  if (contours.isEmpty) {
    return (bytes: Uint8List(0), box: [0, 0, 0, 0], points: 0);
  }
  var xMin = 1 << 30, yMin = 1 << 30, xMax = -(1 << 30), yMax = -(1 << 30);
  var total = 0;
  for (final c in contours) {
    for (final p in c) {
      xMin = math.min(xMin, p.$1 * upx);
      xMax = math.max(xMax, p.$1 * upx);
      yMin = math.min(yMin, p.$2 * upx);
      yMax = math.max(yMax, p.$2 * upx);
    }
    total += c.length;
  }
  final w = _W();
  w.i16(contours.length);
  w.i16(xMin);
  w.i16(yMin);
  w.i16(xMax);
  w.i16(yMax);
  var end = -1;
  for (final c in contours) {
    end += c.length;
    w.u16(end);
  }
  w.u16(0); // no instructions
  for (var i = 0; i < total; i++) {
    w.u8(1); // on curve, 16-bit deltas
  }
  var px = 0;
  for (final c in contours) {
    for (final p in c) {
      w.i16(p.$1 * upx - px);
      px = p.$1 * upx;
    }
  }
  var py = 0;
  for (final c in contours) {
    for (final p in c) {
      w.i16(p.$2 * upx - py);
      py = p.$2 * upx;
    }
  }
  var b = w.bytes();
  if (b.length % 4 != 0) {
    final padded = Uint8List((b.length + 3) & ~3)..setAll(0, b);
    b = padded;
  }
  return (bytes: b, box: [xMin, yMin, xMax, yMax], points: total);
}

class _W {
  final _b = BytesBuilder();
  void u8(int v) => _b.addByte(v & 255);
  void u16(int v) {
    _b.addByte((v >> 8) & 255);
    _b.addByte(v & 255);
  }

  void i16(int v) => u16(v & 0xFFFF);
  void u32(int v) {
    u16((v >> 16) & 0xFFFF);
    u16(v & 0xFFFF);
  }

  void i64(int v) {
    u32((v >> 32) & 0xFFFFFFFF);
    u32(v & 0xFFFFFFFF);
  }

  void fixed(int major, int minor) {
    u16(major);
    u16(minor);
  }

  void bytesAdd(List<int> d) => _b.add(d);
  Uint8List bytes() => _b.toBytes();
}
