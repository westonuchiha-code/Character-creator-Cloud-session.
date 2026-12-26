// Makes the listening demo of a group (or of named sounds): one MP3
// with the sounds one after another, a numbered list of the order, and
// a sheet of waveform and spectrogram pictures.
//   dart run tool/demo.dart <folder> <what ...>
// where each <what> is a group, a sound's name, `set:<name>`, or
// `designs` / `design:<event>` (the plain sound, then its designs).
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:mp3_kit/mp3_kit.dart';
import 'package:sfx_kit/sfx_kit.dart';

void main(List<String> args) {
  final dir = Directory(args.first)..createSync(recursive: true);
  final want = args.skip(1).toSet();
  final designs = <String, List<Sfx>>{
    for (final e in designEvents.entries)
      if (want.contains('designs') || want.contains('design:${e.key}'))
        e.key: [
          sfxByName(e.value.$2)!,
          for (final s in allSfx)
            if (s.tags['event'] == e.key &&
                designAbout.containsKey(s.tags['set']))
              s,
        ],
  };
  final plain = allSfx
      .where(
        (s) =>
            want.contains(s.group) ||
            want.contains(s.name) ||
            want.contains('set:${s.tags['set']}'),
      )
      .toList();
  // (what it is played under, the sound)
  final sounds = <(String?, Sfx)>[
    for (final s in plain)
      (
        s.tags['set'] == null
            ? null
            : 'Set "${s.tags['set']}": '
                  '${setAbout[s.tags['set']] ?? designAbout[s.tags['set']] ?? versionAbout[s.tags['set']]}',
        s,
      ),
    for (final e in designs.entries)
      for (final s in e.value)
        ('${e.key.replaceAll('_', ' ')}: the plain one, then its designs', s),
  ];
  var tag = args.skip(1).join('_').replaceAll(':', '_');
  if (tag.length > 80) tag = '${args[1]}_and_${args.length - 2}_more';
  String? set;
  final pcm = <int>[];
  final list = StringBuffer();
  final cells = <(String, Sig)>[];
  void pause(double sec) => pcm.addAll(List.filled(samples(sec) * 2, 0));
  pause(0.4);
  var n = 0;
  for (final (of, s) in sounds) {
    // Sets and designs are heard one after another, each under its name.
    if (of != null && of != set) {
      set = of;
      list.writeln('\n$of');
      pause(0.8);
    }
    n++;
    final at = pcm.length / 2 / sampleRate;
    // A loop is heard twice through, so its join can be judged.
    final takes = math.min(s.variations, s.loop ? 1 : 3);
    for (var v = 0; v < takes; v++) {
      final r = render(s, variation: v);
      if (v == 0) cells.add(('$n', r.channels[0]));
      for (var rep = 0; rep < (s.loop ? 2 : 1); rep++) {
        final l = r.channels[0], rr = r.channels.length > 1 ? r.channels[1] : l;
        for (var i = 0; i < l.length; i++) {
          pcm.add(toPcm(l[i]));
          pcm.add(toPcm(rr[i]));
        }
      }
      pause(s.loop ? 0.1 : 0.3);
    }
    pause(0.6);
    final mm = (at ~/ 60).toString(),
        ss = (at % 60).toStringAsFixed(0).padLeft(2, '0');
    list.writeln(
      '$n. $mm:$ss  ${s.name}${takes > 1 ? ' (x$takes takes)' : ''}'
      '${s.loop ? ' (loop, twice)' : ''}: ${s.about}',
    );
  }
  File('${dir.path}/sfx_$tag.mp3').writeAsBytesSync(
    encodeMp3(
      Int16List.fromList(pcm),
      channels: 2,
      kbps: 192,
      tags: Mp3Tags(title: 'Sound effects: $tag', album: 'sfx_kit'),
    ),
  );
  File('${dir.path}/sfx_$tag.txt').writeAsStringSync(list.toString());
  File('${dir.path}/sfx_$tag.png').writeAsBytesSync(sheet(cells));
  stdout.writeln(
    '${sounds.length} sounds, ${(pcm.length / 2 / sampleRate).toStringAsFixed(0)} s -> ${dir.path}/sfx_$tag.mp3',
  );
}

// --- Pictures ---------------------------------------------------------------

const _cw = 200, _ch = 132, _wave = 36;

/// One cell a sound: its number, its waveform, and its spectrogram
/// (50 Hz at the bottom to 20 kHz at the top, log steps; brighter is
/// louder, 70 dB range). The cell's width is the sound's own length,
/// with a tick every 100 ms along the bottom.
Uint8List sheet(List<(String, Sig)> cells) {
  final cols = math.min(6, cells.length);
  final rows = (cells.length / cols).ceil();
  final w = cols * _cw, h = rows * _ch;
  final px = Uint8List(w * h * 3);
  void dot(int x, int y, int r, int g, int b) {
    if (x < 0 || y < 0 || x >= w || y >= h) return;
    final o = (y * w + x) * 3;
    px[o] = r;
    px[o + 1] = g;
    px[o + 2] = b;
  }

  for (var c = 0; c < cells.length; c++) {
    final (label, x) = cells[c];
    final ox = (c % cols) * _cw, oy = (c ~/ cols) * _ch;
    final iw = _cw - 4;
    // Waveform (peak per column).
    final pk = math.max(1e-9, peakOf(x));
    for (var i = 0; i < iw; i++) {
      final a = i * x.length ~/ iw,
          b = math.max(a + 1, (i + 1) * x.length ~/ iw);
      var lo = 0.0, hi = 0.0;
      for (var j = a; j < b && j < x.length; j++) {
        lo = math.min(lo, x[j]);
        hi = math.max(hi, x[j]);
      }
      final y0 = (_wave / 2 - hi / pk * (_wave / 2 - 1)).round();
      final y1 = (_wave / 2 - lo / pk * (_wave / 2 - 1)).round();
      for (var y = y0; y <= y1; y++) {
        dot(ox + 2 + i, oy + y, 120, 220, 140);
      }
    }
    // Spectrogram.
    const size = 1024;
    final sh = _ch - _wave - 6;
    var top = 1e-9;
    final colsP = <Float64List>[];
    for (var i = 0; i < iw; i++) {
      final centre = (i + 0.5) * x.length / iw;
      final p = powerSpectrum(x, centre.round() - size ~/ 2, size);
      colsP.add(p);
      for (final v in p) {
        if (v > top) top = v;
      }
    }
    for (var i = 0; i < iw; i++) {
      for (var y = 0; y < sh; y++) {
        final hz = 50 * math.pow(20000 / 50, 1 - y / sh);
        final k = (hz * size / sampleRate).clamp(1, size / 2 - 1).toDouble();
        final k0 = k.floor(), fr = k - k0;
        final v =
            colsP[i][k0] * (1 - fr) +
            colsP[i][math.min(k0 + 1, size ~/ 2 - 1)] * fr;
        final d = (10 * math.log(v / top + 1e-12) / math.ln10 + 70) / 70;
        final u = d.clamp(0.0, 1.0);
        dot(
          ox + 2 + i,
          oy + _wave + y,
          (255 * u * u).round(),
          (200 * u).round(),
          (90 + 120 * u * (1 - u)).round(),
        );
      }
    }
    // 100 ms ticks.
    for (var t = 0.0; t < x.length / sampleRate; t += 0.1) {
      final tx = ox + 2 + (t * sampleRate * iw / x.length).round();
      for (var y = 0; y < 3; y++) {
        dot(tx, oy + _ch - 5 + y, 255, 255, 255);
      }
    }
    _digits(label, ox + 4, oy + 2, dot);
  }
  return _png(px, w, h);
}

const _font = {
  '0': '111101101101111',
  '1': '010110010010111',
  '2': '111001111100111',
  '3': '111001111001111',
  '4': '101101111001001',
  '5': '111100111001111',
  '6': '111100111101111',
  '7': '111001001001001',
  '8': '111101111101111',
  '9': '111101111001111',
};

void _digits(
  String s,
  int x,
  int y,
  void Function(int, int, int, int, int) dot,
) {
  for (var c = 0; c < s.length; c++) {
    final g = _font[s[c]];
    if (g == null) continue;
    for (var i = 0; i < 15; i++) {
      if (g[i] == '1') {
        for (var dx = 0; dx < 2; dx++) {
          for (var dy = 0; dy < 2; dy++) {
            dot(
              x + c * 8 + (i % 3) * 2 + dx,
              y + (i ~/ 3) * 2 + dy,
              255,
              240,
              60,
            );
          }
        }
      }
    }
  }
}

Uint8List _png(Uint8List rgb, int w, int h) {
  final raw = BytesBuilder();
  for (var y = 0; y < h; y++) {
    raw.addByte(0);
    raw.add(Uint8List.sublistView(rgb, y * w * 3, (y + 1) * w * 3));
  }
  final out = BytesBuilder()..add([137, 80, 78, 71, 13, 10, 26, 10]);
  void chunk(String type, List<int> data) {
    final body = [...type.codeUnits, ...data];
    final len = ByteData(4)..setUint32(0, data.length);
    final crc = ByteData(4)..setUint32(0, _crc(body));
    out
      ..add(len.buffer.asUint8List())
      ..add(body)
      ..add(crc.buffer.asUint8List());
  }

  final hdr = ByteData(13)
    ..setUint32(0, w)
    ..setUint32(4, h)
    ..setUint8(8, 8)
    ..setUint8(9, 2);
  chunk('IHDR', hdr.buffer.asUint8List());
  chunk('IDAT', zlib.encode(raw.toBytes()));
  chunk('IEND', const []);
  return out.toBytes();
}

int _crc(List<int> data) {
  var c = 0xffffffff;
  for (final b in data) {
    c ^= b;
    for (var k = 0; k < 8; k++) {
      c = (c & 1) != 0 ? 0xedb88320 ^ (c >> 1) : c >> 1;
    }
  }
  return c ^ 0xffffffff;
}
