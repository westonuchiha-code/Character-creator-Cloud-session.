/// Parts played by the Modern Synth (packages/synth_engine): a part whose
/// instrument is `synth:<file under sounds/ without .synth.json>` is one
/// performance of that sound file, all its notes through one instrument,
/// as a player would play them.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:synth_engine/synth_engine.dart' as se;

import 'dsp.dart';

/// Where each drum letter of the score is on a kit's keys (the layout
/// every kit in sounds/drums keeps to).
const drumKeys = <String, int>{
  'k': 36, // kick
  'x': 37, // cross-stick
  's': 38, // snare
  'g': 38, // ghost note: the same drum, the score plays it softly
  'm': 37, // rim (soft kits)
  'S': 40, // rimshot / second snare
  'p': 39, // clap
  '3': 41, // floor tom
  'h': 42, // closed hat
  '2': 43, // low tom
  'P': 44, // pedal hat
  'a': 70, // shaker
  'H': 46, // open hat
  '1': 48, // high tom
  'c': 49, // crash
  'r': 51, // ride
  'z': 52, // china
  'R': 53, // ride bell
  't': 54, // tambourine
  'w': 56, // cowbell
  'C': 57, // second crash
  'u': 45, // mid tom
};

String _root = 'sounds';

/// The folder the sound files are in (for tools run from elsewhere).
set soundsRoot(String dir) => _root = dir;

int _fnv(List<int> bytes) {
  var h = 0xcbf29ce484222325;
  for (final b in bytes) {
    h ^= b;
    h = (h * 0x100000001b3) & 0x7fffffffffffffff;
  }
  return h;
}

String? _engineStamp;

/// Changes whenever the synthesizer's own code does, so what was played
/// before is played again.
String engineStamp() {
  if (_engineStamp != null) return _engineStamp!;
  var newest = 0;
  for (final dir in ['../../packages/synth_engine/lib/src', '../../packages/fx_kit/lib/src']) {
    final d = Directory(dir);
    if (!d.existsSync()) continue;
    for (final f in d.listSync(recursive: true)) {
      if (f is File) {
        final m = f.lastModifiedSync().millisecondsSinceEpoch;
        if (m > newest) newest = m;
      }
    }
  }
  return _engineStamp = '$newest';
}

/// Every sound file the tracks of this run used, by its name under sounds/.
final usedSounds = <String>{};

/// Plays [notes] (seconds from the start) on the sound file [name] and
/// gives what came out, its ring included. [set] changes controls of the
/// sound (`filter.cutoff: 900`, `blow.kind: "reed"`); [moves] are the
/// wheel, the bender and the fingers (see GUIDE.md, `--moves`).
Stereo synthPlay(String name, List<se.PlayedNote> notes,
    {Map<String, Object> set = const {},
    List<se.Gesture> moves = const [],
    double bpm = 120,
    double tail = 10,
    int seed = 1}) {
  final file = File('$_root/$name.synth.json');
  if (!file.existsSync()) {
    throw StateError('no sound file ${file.path}');
  }
  usedSounds.add(name);
  final text = file.readAsStringSync();
  final what = StringBuffer()
    ..write(text)
    ..write('|${engineStamp()}|$bpm|$tail|$seed|')
    ..write(jsonEncode(set))
    ..write('|');
  for (final n in notes) {
    what.write('${n.key},${n.at.toStringAsFixed(5)},${n.length.toStringAsFixed(5)},${n.velocity.toStringAsFixed(3)};');
  }
  for (final g in moves) {
    what.write('${g.what.index},${g.key},${g.at.toStringAsFixed(4)},${g.value.toStringAsFixed(4)};');
  }
  final bytes = utf8.encode(what.toString());
  final id = '${_fnv(bytes).toRadixString(16)}_${bytes.length}';
  final cached = File('out/.cache/$id.f32');
  if (cached.existsSync()) {
    final f = cached.readAsBytesSync().buffer.asFloat32List();
    final s = Stereo(f.length ~/ 2);
    for (var i = 0; i < s.length; i++) {
      s.l[i] = f[i * 2];
      s.r[i] = f[i * 2 + 1];
    }
    return s;
  }
  final j = jsonDecode(text) as Map<String, Object?>;
  void change(String id, Object v) {
    final p = se.paramById[id];
    if (p == null) throw StateError('$name: no control $id');
    ((j[p.section] ??= <String, Object?>{}) as Map)[p.name] = v;
  }

  if (se.paramById.containsKey('tempo.bpm') && (j['tempo'] as Map?)?['bpm'] == null) {
    change('tempo.bpm', bpm.clamp(30, 300));
  }
  for (final e in set.entries) {
    change(e.key, e.value);
  }
  for (final x in [j, j['second'], ...j['layers'] as List? ?? const []]) {
    if (x is Map && x['recording'] is String) {
      throw StateError('$name uses a WAV file as its recording: '
          'only sounds that play their own recording in work here');
    }
  }
  final patch = se.Patch.fromText(jsonEncode(j));
  final a = se.render(patch, notes: notes, gestures: moves, tail: tail, seed: seed);
  final l = a.channels[0], r = a.channels.length > 1 ? a.channels[1] : a.channels[0];
  final s = Stereo(a.length);
  final f = Float32List(a.length * 2);
  for (var i = 0; i < a.length; i++) {
    s.l[i] = f[i * 2] = l[i];
    s.r[i] = f[i * 2 + 1] = r[i];
  }
  cached.parent.createSync(recursive: true);
  final tmp = File('${cached.path}.$pid.tmp')..writeAsBytesSync(f.buffer.asUint8List());
  tmp.renameSync(cached.path);
  return s;
}

/// `wheel@2:4=1 bend@7.5:8=1`, with times in beats, as moves in seconds.
List<se.Gesture> movesInBeats(String text, double secondsABeat, double offsetSeconds) => [
      for (final g in se.Gesture.read(text))
        se.Gesture(offsetSeconds + g.at * secondsABeat, g.what, g.value, g.key),
    ];
