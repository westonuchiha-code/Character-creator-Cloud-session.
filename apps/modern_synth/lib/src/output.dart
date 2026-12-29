// The real-time stream API of flutter_soloud is experimental; the package
// version is pinned in pubspec.yaml.
// ignore_for_file: experimental_member_use
import 'dart:async';
import 'dart:typed_data';

import 'package:app_shell/app_shell.dart';
import 'package:flutter_soloud/flutter_soloud.dart';
import 'package:synth_engine/synth_engine.dart';

const synthRate = 48000;

/// Where the notes and knobs go to be heard.
abstract class SynthOutput {
  Future<void> init();
  void noteOn(int key, double velocity);
  void noteOff(int key);
  void allOff();
  void bend(double v);
  void wheel(double v);

  /// The finger on a key slid up (to 1) or down (to -1) it.
  void finger(int key, double v);
  void patch(Patch p);

  /// A recording and that of its second sound for each layer, the sound
  /// itself first.
  void recordings(List<(Recording?, Recording?)> all);
  Future<void> dispose();
}

/// How hard the sound is to keep up with. A device asked for too much
/// would crackle; [took] says when to let go of a note instead.
class Load {
  double _now = 0, _since = 0;

  /// The share of the time there is that is used, over the last tenth of
  /// a second or so.
  double get now => _now;

  /// [work] seconds were spent on [sound] seconds of sound. True when a
  /// note has to go.
  bool took(double work, double sound) {
    _now += (work / sound - _now) * (sound / 0.1).clamp(0.0, 1.0);
    _since += sound;
    // After each note it takes a moment to see what that saved.
    if (_now < 0.85 || _since < 0.06) return false;
    _since = 0;
    return true;
  }
}

/// Lives in the audio isolate.
class LiveState {
  final synth = Synth(rate: synthRate);
  final clock = Stopwatch();
  final load = Load();
  Patch patch = Patch(name: 'Init');
  List<(Recording?, Recording?)> recordings = const [(null, null)];

  void use() => synth.use(
    patch,
    recording: recordings.first.$1,
    second: recordings.first.$2,
    layers: recordings.sublist(1),
  );
}

typedef _Do = void Function(LiveState s);

int _feed(
  Float32List out,
  int frames,
  LiveState s,
  void Function(Object?) emit,
) {
  final n = frames - frames % step;
  s.clock
    ..reset()
    ..start();
  s.synth.process(out, n);
  s.clock.stop();
  if (s.load.took(s.clock.elapsedMicroseconds / 1e6, n / synthRate)) {
    s.synth.lighten();
  }
  return n;
}

// Top-level, so that nothing of the screen is carried along to the audio
// isolate with them.
_Do _on(int key, double v) =>
    (s) => s.synth.noteOn(key, v);
_Do _off(int key) =>
    (s) => s.synth.noteOff(key);
_Do _bend(double v) =>
    (s) => s.synth.bend = v;
_Do _wheel(double v) =>
    (s) => s.synth.wheel = v;
_Do _finger(int key, double v) =>
    (s) => s.synth.finger(key, v);
_Do _patch(Patch p) => (s) {
  s
    ..patch = p
    ..use();
};
_Do _recordings(List<(Recording?, Recording?)> all) => (s) {
  s
    ..recordings = all
    ..use();
};
_Do _waves(List<MorphWaves> all) =>
    (_) => MorphWaves.take(all);
List<MorphWaves> _makeWaves(int _) => MorphWaves.makeAll();
void _quiet(LiveState s) => s.synth.allOff();

void _message(LiveState s, Object? m) {
  if (m is _Do) m(s);
}

void _same(LiveState now, LiveState next) {}

class LiveOutput implements SynthOutput {
  RealtimeStreamFeeder<LiveState>? _feeder;
  final _waiting = <_Do>[];

  void _send(_Do m) {
    final f = _feeder;
    f == null ? _waiting.add(m) : f.sendMessage(m);
  }

  @override
  Future<void> init() async {
    final soloud = SoLoud.instance;
    if (!soloud.isInitialized) {
      await soloud.init(sampleRate: synthRate, bufferSize: 512);
    }
    final stream = soloud.setRealtimeStream(
      sampleRate: synthRate,
      channels: Channels.stereo,
      format: BufferType.f32le,
      bufferFrames: 8192,
    );
    final handle = soloud.play(stream.source);
    stream.bindActiveVoice(handle);
    final f = await stream.startFloat32Feeder<LiveState>(
      initialState: LiveState(),
      onFeed: _feed,
      onStateUpdate: _same,
      onMessage: _message,
      chunkFrames: 192,
      // 30 ms ready ahead. The default (19 ms) ran dry now and then under
      // big chords, which is heard as a click.
      targetBufferedFrames: 1440,
    );
    _feeder = f;
    // The morphing waves take a moment to work out: done beside the sound.
    unawaited(
      runInBackground(
        _makeWaves,
        0,
      ).then((all) => _feeder?.sendMessage(_waves(all))),
    );
    _waiting
      ..forEach(f.sendMessage)
      ..clear();
  }

  @override
  void noteOn(int key, double velocity) => _send(_on(key, velocity));
  @override
  void noteOff(int key) => _send(_off(key));
  @override
  void allOff() => _send(_quiet);
  @override
  void bend(double v) => _send(_bend(v));
  @override
  void wheel(double v) => _send(_wheel(v));
  @override
  void finger(int key, double v) => _send(_finger(key, v));
  @override
  void patch(Patch p) => _send(_patch(p));
  @override
  void recordings(List<(Recording?, Recording?)> all) =>
      _send(_recordings(all));

  @override
  Future<void> dispose() async {
    await _feeder?.dispose();
    _feeder = null;
  }
}
