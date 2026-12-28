// WAV files in and out: 8, 16, 24 and 32 bit and float in, 16 or 24 out.
import 'dart:convert';
import 'dart:typed_data';

import 'instrument.dart';

/// Sound held in memory: one list per channel, -1 to 1.
class Audio {
  Audio(this.channels, this.rate, {this.map});

  final List<List<double>> channels;
  final int rate;

  /// Where its notes are, if it is an instrument.
  final Keymap? map;

  int get length => channels[0].length;
  double get seconds => length / rate;
}

Audio readWav(Uint8List b) {
  final d = ByteData.sublistView(b);
  String tag(int o) => String.fromCharCodes(b, o, o + 4);
  if (b.length < 12 || tag(0) != 'RIFF' || tag(8) != 'WAVE') {
    throw const FormatException('not a WAV file');
  }
  var o = 12, kind = 0, ch = 0, rate = 0, bits = 0;
  String? map;
  while (o + 8 <= b.length) {
    final id = tag(o);
    var size = d.getUint32(o + 4, Endian.little);
    final at = o + 8;
    if (at + size > b.length) size = b.length - at;
    if (id == 'fmt ' && size >= 16) {
      kind = d.getUint16(at, Endian.little);
      ch = d.getUint16(at + 2, Endian.little);
      rate = d.getUint32(at + 4, Endian.little);
      bits = d.getUint16(at + 14, Endian.little);
      if (kind == 0xFFFE && size >= 26) {
        kind = d.getUint16(at + 24, Endian.little);
      }
    } else if (id == _mapTag) {
      map = utf8.decode(
        Uint8List.sublistView(b, at, at + size),
        allowMalformed: true,
      );
    } else if (id == 'data') {
      final bytes = bits ~/ 8;
      final known =
          (kind == 1 && const {8, 16, 24, 32}.contains(bits)) ||
          (kind == 3 && const {32, 64}.contains(bits));
      if (ch == 0 || rate == 0 || !known) {
        throw FormatException('a kind of WAV this can\'t read ($bits bit)');
      }
      final n = size ~/ (bytes * ch);
      double at0(int p) => switch ((kind, bits)) {
        (1, 8) => (b[p] - 128) / 128,
        (1, 16) => d.getInt16(p, Endian.little) / 32768,
        (1, 24) => ((b[p] | b[p + 1] << 8 | d.getInt8(p + 2) << 16)) / 8388608,
        (1, _) => d.getInt32(p, Endian.little) / 2147483648,
        (_, 32) => d.getFloat32(p, Endian.little),
        _ => d.getFloat64(p, Endian.little),
      };
      if (map != null) {
        // Instruments are long: half the memory.
        return Audio(
          [
            for (var c = 0; c < (ch > 2 ? 2 : ch); c++)
              () {
                final x = Float32List(n);
                for (var i = 0; i < n; i++) {
                  x[i] = at0(at + (i * ch + c) * bytes);
                }
                return x;
              }(),
          ],
          rate,
          map: Keymap.fromText(map.trimRight(), n),
        );
      }
      return Audio([
        for (var c = 0; c < (ch > 2 ? 2 : ch); c++)
          Float64List.fromList([
            for (var i = 0; i < n; i++) at0(at + (i * ch + c) * bytes),
          ]),
      ], rate);
    }
    o = at + size + (size & 1);
  }
  throw const FormatException('a WAV with no sound in it');
}

/// The part of the file that holds an instrument's [Keymap]. Other
/// programs pass over it and see an ordinary WAV.
const _mapTag = 'synI';

Uint8List writeWav(Audio a, {int bits = 16}) {
  final ch = a.channels.length, bytes = bits ~/ 8;
  final size = a.length * ch * bytes;
  final map = a.map == null ? null : utf8.encode(a.map!.toText());
  // Filled up with spaces to an even length.
  final said = map == null ? 0 : 8 + map.length + map.length % 2;
  final out = Uint8List(44 + said + size);
  final d = ByteData.sublistView(out);
  void tag(int o, String s) => out.setAll(o, s.codeUnits);
  tag(0, 'RIFF');
  d.setUint32(4, 36 + said + size, Endian.little);
  tag(8, 'WAVEfmt ');
  d.setUint32(16, 16, Endian.little);
  d.setUint16(20, 1, Endian.little);
  d.setUint16(22, ch, Endian.little);
  d.setUint32(24, a.rate, Endian.little);
  d.setUint32(28, a.rate * ch * bytes, Endian.little);
  d.setUint16(32, ch * bytes, Endian.little);
  d.setUint16(34, bits, Endian.little);
  if (map != null) {
    tag(36, _mapTag);
    d.setUint32(40, said - 8, Endian.little);
    out.fillRange(44, 36 + said, 32);
    out.setAll(44, map);
  }
  tag(36 + said, 'data');
  d.setUint32(40 + said, size, Endian.little);
  var o = 44 + said;
  final top = bits == 16 ? 32767 : 8388607;
  for (var i = 0; i < a.length; i++) {
    for (var c = 0; c < ch; c++) {
      final v = (a.channels[c][i].clamp(-1.0, 1.0) * top).round();
      d.setUint16(o, v & 0xFFFF, Endian.little);
      if (bits == 24) d.setInt8(o + 2, v >> 16);
      o += bytes;
    }
  }
  return out;
}
