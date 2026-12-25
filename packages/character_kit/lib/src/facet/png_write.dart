// A PNG written small: each of a few row filters tried with a quick
// pack, the best (and any close to it) packed in full. The pixels are the same whichever
// wins.
import 'dart:io' show ZLibCodec;
import 'dart:typed_data';

/// [argb] ([w] x [h], straight alpha) as a PNG: 8 bits a channel, no
/// alpha channel where every pixel is opaque.
Uint8List pngSmallest(Uint32List argb, int w, int h) {
  var opaque = true;
  for (final c in argb) {
    if ((c >>> 24) != 0xFF) {
      opaque = false;
      break;
    }
  }
  final n = opaque ? 3 : 4, row = w * n;
  final raw = Uint8List(row * h);
  for (var i = 0, o = 0; i < w * h; i++) {
    final c = argb[i];
    raw[o++] = (c >> 16) & 0xFF;
    raw[o++] = (c >> 8) & 0xFF;
    raw[o++] = c & 0xFF;
    if (!opaque) raw[o++] = c >>> 24;
  }
  // (Rows as they are: flat colours and repeated patterns pack best so.
  // Each pixel less the one to its left, or less its Paeth neighbour:
  // shaded pictures pack best so.)
  // (Which is best is found with a quick pack of each; only the winner,
  // and any that came close to it, are packed in full.)
  final tried = <(Uint8List, int)>[];
  for (final filter in const [0, 1, 4]) {
    final rows = Uint8List((row + 1) * h);
    for (var y = 0; y < h; y++) {
      final at = y * (row + 1), from = y * row;
      rows[at] = filter;
      for (var x = 0; x < row; x++) {
        final v = raw[from + x];
        if (filter == 0) {
          rows[at + 1 + x] = v;
          continue;
        }
        final a = x >= n ? raw[from + x - n] : 0;
        if (filter == 1) {
          rows[at + 1 + x] = (v - a) & 0xFF;
          continue;
        }
        final b = y > 0 ? raw[from - row + x] : 0;
        final c = x >= n && y > 0 ? raw[from - row + x - n] : 0;
        final p = a + b - c;
        final pa = (p - a).abs(), pb = (p - b).abs(), pc = (p - c).abs();
        final near = pa <= pb && pa <= pc ? a : (pb <= pc ? b : c);
        rows[at + 1 + x] = (v - near) & 0xFF;
      }
    }
    tried.add((rows, _quick.encode(rows).length));
  }
  final least = tried.map((t) => t.$2).reduce((a, b) => a < b ? a : b);
  List<int>? best;
  for (final (rows, size) in tried) {
    if (size > least * 1.15 + 64) continue;
    final packed = _zlib.encode(rows);
    if (best == null || packed.length < best.length) best = packed;
  }
  final out = BytesBuilder(copy: false)
    ..add(const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);
  final head = ByteData(13)
    ..setUint32(0, w)
    ..setUint32(4, h)
    ..setUint8(8, 8)
    ..setUint8(9, opaque ? 2 : 6);
  _chunk(out, 'IHDR', head.buffer.asUint8List());
  _chunk(out, 'IDAT', best!);
  _chunk(out, 'IEND', const []);
  return out.toBytes();
}

final _zlib = ZLibCodec(level: 9);
final _quick = ZLibCodec(level: 1);

void _chunk(BytesBuilder out, String type, List<int> data) {
  final body = Uint8List(4 + data.length)
    ..setRange(0, 4, type.codeUnits)
    ..setRange(4, 4 + data.length, data);
  var crc = 0xFFFFFFFF;
  for (final b in body) {
    crc = _crc[(crc ^ b) & 0xFF] ^ (crc >>> 8);
  }
  out
    ..add((ByteData(4)..setUint32(0, data.length)).buffer.asUint8List())
    ..add(body)
    ..add((ByteData(4)..setUint32(0, crc ^ 0xFFFFFFFF)).buffer.asUint8List());
}

final _crc = Uint32List.fromList([
  for (var i = 0; i < 256; i++)
    () {
      var c = i;
      for (var k = 0; k < 8; k++) {
        c = (c & 1) != 0 ? 0xEDB88320 ^ (c >>> 1) : c >>> 1;
      }
      return c;
    }(),
]);
