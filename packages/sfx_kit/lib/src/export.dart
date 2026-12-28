// Writing the library out for a game: one WAV a take and one manifest.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'analysis.dart';
import 'creator_table.dart';
import 'dsp.dart';
import 'library.dart';
import 'sound.dart';
import 'sounds/designs.dart' show designAbout, designEvents;
import 'sounds/ui_sets.dart' show setAbout, setEvents;
import 'sounds/voice.dart' show versionAbout;

/// 16-bit PCM WAV, mono or stereo, 44.1 kHz. A loop also gets a `smpl`
/// chunk with its loop points (the whole file), which samplers and
/// some engines read.
Uint8List encodeWav(List<Sig> channels, {bool loop = false}) {
  final ch = channels.length, n = channels[0].length;
  final dataBytes = n * ch * 2;
  final smplBytes = loop ? 8 + 36 + 24 : 0;
  final b = ByteData(44 + dataBytes + smplBytes);
  void ascii(int o, String s) {
    for (var i = 0; i < s.length; i++) {
      b.setUint8(o + i, s.codeUnitAt(i));
    }
  }

  ascii(0, 'RIFF');
  b.setUint32(4, 36 + dataBytes + smplBytes, Endian.little);
  ascii(8, 'WAVEfmt ');
  b.setUint32(16, 16, Endian.little);
  b.setUint16(20, 1, Endian.little);
  b.setUint16(22, ch, Endian.little);
  b.setUint32(24, sampleRate, Endian.little);
  b.setUint32(28, sampleRate * ch * 2, Endian.little);
  b.setUint16(32, ch * 2, Endian.little);
  b.setUint16(34, 16, Endian.little);
  ascii(36, 'data');
  b.setUint32(40, dataBytes, Endian.little);
  var o = 44;
  for (var i = 0; i < n; i++) {
    for (var c = 0; c < ch; c++) {
      b.setInt16(o, toPcm(channels[c][i]), Endian.little);
      o += 2;
    }
  }
  if (loop) {
    ascii(o, 'smpl');
    b.setUint32(o + 4, 36 + 24, Endian.little);
    b.setUint32(o + 8 + 8, (1e9 / sampleRate).round(), Endian.little);
    b.setUint32(o + 8 + 12, 60, Endian.little);
    b.setUint32(o + 8 + 28, 1, Endian.little); // one loop
    final l = o + 8 + 36;
    b.setUint32(l + 8, 0, Endian.little); // start
    b.setUint32(l + 12, n - 1, Endian.little); // end (inclusive)
  }
  return b.buffer.asUint8List();
}

int toPcm(double v) => (v * 32767).round().clamp(-32768, 32767);

/// Reads back what [encodeWav] wrote: channels, and whether it loops.
({List<Sig> channels, int rate, int bits, bool loop}) decodeWav(
  Uint8List bytes,
) {
  final b = ByteData.sublistView(bytes);
  final ch = b.getUint16(22, Endian.little);
  final rate = b.getUint32(24, Endian.little);
  final bits = b.getUint16(34, Endian.little);
  final n = b.getUint32(40, Endian.little) ~/ (ch * 2);
  final out = [for (var c = 0; c < ch; c++) Float64List(n)];
  var o = 44;
  for (var i = 0; i < n; i++) {
    for (var c = 0; c < ch; c++) {
      out[c][i] = b.getInt16(o, Endian.little) / 32767;
      o += 2;
    }
  }
  final loop =
      bytes.length >= o + 4 &&
      String.fromCharCodes(bytes.sublist(o, o + 4)) == 'smpl';
  return (channels: out, rate: rate, bits: bits, loop: loop);
}

double _round(double v, [int places = 2]) =>
    double.parse(v.toStringAsFixed(places));

/// The part of a file's name that says how its knobs were turned, each
/// in percent and only where it is not 100 (`_p120_l50`: a pitch of 120%
/// and half the length). A changed sound is written beside the plain one,
/// never over it.
String knobSuffix({double pitch = 1, double size = 1, double length = 1}) => [
  for (final (id, v) in [('p', pitch), ('s', size), ('l', length)])
    if ((v * 100).round() != 100) '_$id${(v * 100).round()}',
].join();

/// The manifest entry of one sound from its rendered takes. With a knob
/// turned it has its own name ([knobSuffix]), and says which sound it was
/// made of and how (`of`, `knobs`).
Map<String, Object?> manifestEntry(
  Sfx s,
  List<Rendered> takes, {
  double pitch = 1,
  double size = 1,
  double length = 1,
}) {
  final turned = knobSuffix(pitch: pitch, size: size, length: length);
  return {
    'name': '${s.name}$turned',
    if (turned.isNotEmpty) 'of': s.name,
    if (turned.isNotEmpty)
      'knobs': {
        'pitch': _round(pitch),
        'size': _round(size),
        'length': _round(length),
      },
    'group': s.group,
    'about': s.about,
    'channels': s.stereo ? 2 : 1,
    'loop': s.loop,
    // What it is meant to sit at beside the rest; each take says what it
    // measures.
    'usualLoudness': _round(groupLoudness[s.group]! + s.level, 1),
    if (s.tags.isNotEmpty) ...s.tags,
    'fits': [for (final f in s.fits) f.toJson()],
    'variations': [
      for (final t in takes)
        {
          'file':
              '${s.group}/${t.fileName.replaceFirst(s.name, '${s.name}$turned')}',
          'seconds': _round(t.seconds, 3),
          'samples': t.channels[0].length,
          if (s.loop) 'loopStart': 0,
          if (s.loop) 'loopEnd': t.channels[0].length,
          'loudness': _round(t.loudness, 1),
          'peakDb': _round(gainToDb(t.peak), 1),
          'centreHz': centroidOf(t.channels[0]).round(),
        },
    ],
  };
}

/// One sound rendered for a game: every take as a WAV file, by its path
/// in the library's folder, and the sound's entry in `sfx.json`.
({Map<String, Uint8List> files, Map<String, Object?> entry}) exportSound(
  Sfx s, {
  int seed = 0,
  double pitch = 1,
  double size = 1,
  double length = 1,
}) {
  final takes = [
    for (var v = 0; v < s.variations; v++)
      render(
        s,
        variation: v,
        seed: seed,
        pitch: pitch,
        size: size,
        length: length,
      ),
  ];
  final entry = manifestEntry(
    s,
    takes,
    pitch: pitch,
    size: size,
    length: length,
  );
  return (
    files: {
      for (final (i, v) in (entry['variations'] as List).indexed)
        (v as Map)['file'] as String: encodeWav(
          takes[i].channels,
          loop: s.loop,
        ),
    },
    entry: entry,
  );
}

/// `sfx.json` for [sounds] (their [manifestEntry]s).
Map<String, Object?> libraryManifest(
  List<Map<String, Object?>> sounds, {
  int seed = 0,
}) => {
  'format': 'sfx-library/1',
  'sampleRate': sampleRate,
  'bits': 16,
  'seed': seed,
  'loudnessUnit': 'dB, K-weighted like LUFS: the loudest 200 ms of a one-shot, the whole of a loop',
  'groups': {
    for (final g in groupAbout.entries)
      if (sounds.any((s) => s['group'] == g.key))
        g.key: {'about': g.value, 'usualLoudness': groupLoudness[g.key]},
  },
  // Menu sounds come in sets: a sound's `set` and `event` say which.
  'sets': {...setAbout, ...designAbout, ...versionAbout},
  // Events that come in several designs (set = the design),
  // and the plain sound each stands beside.
  'designEvents': {for (final e in designEvents.entries) e.key: e.value.$2},
  'setEvents': setEvents.keys.toList(),
  'fitKinds': fitSources,
  'sounds': sounds,
};

/// The files that go beside the sounds, as text by name: `sfx.json` (the
/// [manifest]) and `creator_sounds.json` (which sounds suit what the
/// creators make).
Map<String, String> libraryDataFiles(Map<String, Object?> manifest) => {
  'sfx.json': const JsonEncoder.withIndent(' ').convert(manifest),
  'creator_sounds.json': const JsonEncoder.withIndent(' ')
      .convert(creatorSounds()),
};

/// Renders every sound (or [only] some) into [dir]: `<group>/<name>_NN.wav`
/// and `sfx.json`, with `creator_sounds.json` (which sounds suit what
/// the creators make) beside it. Returns the manifest.
Map<String, Object?> exportLibrary(
  Directory dir, {
  Iterable<Sfx>? only,
  int seed = 0,
  void Function(Sfx s)? progress,
}) {
  final sounds = <Map<String, Object?>>[];
  for (final s in only ?? allSfx) {
    progress?.call(s);
    final made = exportSound(s, seed: seed);
    Directory('${dir.path}/${s.group}').createSync(recursive: true);
    for (final f in made.files.entries) {
      File('${dir.path}/${f.key}').writeAsBytesSync(f.value);
    }
    sounds.add(made.entry);
  }
  final manifest = libraryManifest(sounds, seed: seed);
  for (final f in libraryDataFiles(manifest).entries) {
    File('${dir.path}/${f.key}').writeAsStringSync(f.value);
  }
  return manifest;
}
