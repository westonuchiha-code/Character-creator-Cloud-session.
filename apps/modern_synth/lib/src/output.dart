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
  void patch(Patch p);
  void recording(Recording? r, Recording? second);
  Future<void> dispose();
}

/// Lives in the audio isolate.
class LiveState {
  final synth = Synth(rate: synthRate);
  Patch patch = Patch(name: 'Init');
  Recording? recording, second;
}

typedef _Do = void Function(LiveState s);

int _feed(
  Float32List out,
  int frames,
  LiveState s,
  void Function(Object?) emit,
) {
  final n = frames - frames % step;
  s.synth.process(out, n);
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
_Do _patch(Patch p) => (s) {
  s.patch = p;
  s.synth.use(p, recording: s.recording, second: s.second);
};
_Do _recording(Recording? r, Recording? second) => (s) {
  s
    ..recording = r
    ..second = second;
  s.synth.use(s.patch, recording: r, second: second);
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
  void patch(Patch p) => _send(_patch(p));
  @override
  void recording(Recording? r, Recording? second) =>
      _send(_recording(r, second));

  @override
  Future<void> dispose() async {
    await _feeder?.dispose();
    _feeder = null;
  }
}
