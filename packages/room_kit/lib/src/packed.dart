/// Big grids of numbers small enough to save as JSON: bytes deflated and
/// in base64 ([packBytes], [unpackBytes]), and whole numbers that change
/// little from one point to the next ([packHeights], [unpackHeights]).
library;

import 'dart:convert';
import 'dart:io' show ZLibDecoder, ZLibEncoder;
import 'dart:typed_data';

/// [bytes] deflated (zlib), in base64.
String packBytes(List<int> bytes) =>
    base64Encode(ZLibEncoder(level: 9).convert(bytes));

/// [text] ([packBytes]) as its bytes (null: not that, or not [length] of
/// them).
Uint8List? unpackBytes(String text, int length) {
  try {
    final out = ZLibDecoder().convert(base64Decode(text));
    if (out.length != length) return null;
    return out is Uint8List ? out : Uint8List.fromList(out);
  } on Object {
    return null;
  }
}

/// [values] (16 bit, [nx] a row) packed: each as how far it is from what
/// the three points before it say (left + back - back left: a slope says
/// 0), 16 bits wrapped, folded so small steps either way are small
/// (0, -1, 1, -2, 2...), all the low bytes and then all the high ones
/// ([packBytes]).
String packHeights(Int16List values, int nx) {
  final n = values.length;
  final out = Uint8List(n * 2);
  for (var p = 0; p < n; p++) {
    final i = p % nx;
    final left = i > 0 ? values[p - 1] : 0;
    final back = p >= nx ? values[p - nx] : 0;
    final corner = i > 0 && p >= nx ? values[p - nx - 1] : 0;
    final guess = p < nx
        ? left
        : i == 0
        ? back
        : left + back - corner;
    final step = (values[p] - guess).toSigned(16);
    final folded = ((step << 1) ^ (step >> 15)) & 0xFFFF;
    out[p] = folded & 0xFF;
    out[n + p] = folded >> 8;
  }
  return packBytes(out);
}

/// [text] ([packHeights]) as its [nx] by [nz] values (null: not that).
Int16List? unpackHeights(String text, int nx, int nz) {
  final n = nx * nz;
  final raw = unpackBytes(text, n * 2);
  if (raw == null) return null;
  final values = Int16List(n);
  for (var p = 0; p < n; p++) {
    final i = p % nx;
    final folded = raw[p] | raw[n + p] << 8;
    final step = (folded >> 1) ^ -(folded & 1);
    final guess = p < nx
        ? (i > 0 ? values[p - 1] : 0)
        : i == 0
        ? values[p - nx]
        : values[p - 1] + values[p - nx] - values[p - nx - 1];
    values[p] = guess + step;
  }
  return values;
}
