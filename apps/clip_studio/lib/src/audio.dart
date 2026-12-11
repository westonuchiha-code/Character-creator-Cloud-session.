/// The song: read (WAV directly, MP3/OGG through ffmpeg), cut to the
/// clip, its tempo and first beat found, and written back out for the
/// video.
library;

import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:puppet_stage/clip_api.dart';

const rate = 44100;

/// The ffmpeg to run (FFMPEG in the environment, else the one on PATH).
String get ffmpeg => Platform.environment['FFMPEG'] ?? 'ffmpeg';

/// [file] as 44.1 kHz stereo 16-bit samples.
Future<Int16List> readSong(String file) async {
  if (!File(file).existsSync()) throw FileSystemException('No song', file);
  if (p.extension(file).toLowerCase() != '.wav') {
    final tmp = p.join(
      Directory.systemTemp.createTempSync('clip_song').path,
      'song.wav',
    );
    final r = await Process.run(ffmpeg, [
      '-hide_banner', '-loglevel', 'error', '-y', '-i', file, //
      '-ar', '$rate', '-ac', '2', '-c:a', 'pcm_s16le', tmp,
    ]);
    if (r.exitCode != 0) {
      throw ProcessException(ffmpeg, const [], '${r.stderr}', r.exitCode);
    }
    file = tmp;
  }
  final pcm = decodeWav(File(file).readAsBytesSync());
  if (pcm == null) throw FormatException('Not a WAV this can read: $file');
  return pcm;
}

/// [seconds] of [pcm] from [start] (stereo frames), quiet past the end.
Int16List slice(Int16List pcm, double start, double seconds) {
  final from = (start * rate).round() * 2;
  final out = Int16List((seconds * rate).round() * 2);
  for (var i = 0; i < out.length; i++) {
    final j = from + i;
    if (j >= 0 && j < pcm.length) out[i] = pcm[j];
  }
  return out;
}

/// Writes [pcm] as a WAV, faded in briefly and out over the last
/// [fadeOut] seconds.
void writeWav(String path, Int16List pcm, {double fadeOut = 0.5}) {
  final n = pcm.length ~/ 2;
  final fadeIn = (0.03 * rate).round(), fade = (fadeOut * rate).round();
  final data = ByteData(44 + pcm.length * 2);
  void str(int o, String s) {
    for (var i = 0; i < s.length; i++) {
      data.setUint8(o + i, s.codeUnitAt(i));
    }
  }

  str(0, 'RIFF');
  data.setUint32(4, 36 + pcm.length * 2, Endian.little);
  str(8, 'WAVE');
  str(12, 'fmt ');
  data
    ..setUint32(16, 16, Endian.little)
    ..setUint16(20, 1, Endian.little)
    ..setUint16(22, 2, Endian.little)
    ..setUint32(24, rate, Endian.little)
    ..setUint32(28, rate * 4, Endian.little)
    ..setUint16(32, 4, Endian.little)
    ..setUint16(34, 16, Endian.little);
  str(36, 'data');
  data.setUint32(40, pcm.length * 2, Endian.little);
  for (var f = 0; f < n; f++) {
    var k = 1.0;
    if (f < fadeIn) k = f / fadeIn;
    if (n - f < fade) k = math.min(k, (n - f) / fade);
    for (var c = 0; c < 2; c++) {
      data.setInt16(
        44 + (f * 2 + c) * 2,
        (pcm[f * 2 + c] * k).round(),
        Endian.little,
      );
    }
  }
  File(path).writeAsBytesSync(data.buffer.asUint8List());
}

/// How loud each ~11.6 ms step gets louder (an onset curve).
const _hop = 512;
List<double> _onsets(Int16List pcm) {
  final n = pcm.length ~/ 2 ~/ _hop;
  final e = List<double>.filled(n, 0);
  for (var i = 0; i < n; i++) {
    var s = 0.0;
    for (var k = 0; k < _hop; k++) {
      final j = (i * _hop + k) * 2;
      s += (pcm[j].abs() + pcm[j + 1].abs()).toDouble();
    }
    e[i] = math.log(1 + s / _hop);
  }
  return [
    for (var i = 0; i < n; i++) i == 0 ? 0.0 : math.max(0.0, e[i] - e[i - 1]),
  ];
}

/// The tempo (BPM, 75..150) and the first beat (seconds) of [pcm]; a given
/// [bpm] is kept and only the beat's place found.
(double bpm, double offset) findBeat(Int16List pcm, {double? bpm}) {
  final on = _onsets(pcm);
  const perSecond = rate / _hop;
  if (on.length < perSecond * 2) return (bpm ?? 120, 0);
  var tempo = bpm ?? 120;
  if (bpm == null) {
    var best = -1.0;
    for (var b = 70.0; b <= 180; b += 0.5) {
      final lag = 60 / b * perSecond;
      var s = 0.0;
      for (var i = 0; i + lag + 1 < on.length; i++) {
        final j = i + lag, f = j.floor(), k = j - f;
        s += on[i] * (on[f] * (1 - k) + on[f + 1] * k);
      }
      s /= on.length - lag;
      if (s > best) {
        best = s;
        tempo = b;
      }
    }
    while (tempo < 75) {
      tempo *= 2;
    }
    while (tempo > 150) {
      tempo /= 2;
    }
  }
  final lag = 60 / tempo * perSecond;
  var bestK = 0, bestS = -1.0;
  for (var k = 0; k < lag; k++) {
    var s = 0.0;
    for (var x = k.toDouble(); x < on.length; x += lag) {
      s += on[x.round().clamp(0, on.length - 1)];
    }
    if (s > bestS) {
      bestS = s;
      bestK = k;
    }
  }
  return (tempo, bestK / perSecond);
}
