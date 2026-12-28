import 'dart:async';
import 'dart:convert';

import 'package:app_shell/app_shell.dart';
import 'package:flutter/foundation.dart';
import 'package:synth_engine/synth_engine.dart';

import 'output.dart';

/// The WAV a sound uses, held in memory.
class LoadedRecording {
  LoadedRecording(this.name, this.bytes, this.audio, this.peaks, {this.asset});

  final String name;
  final Uint8List bytes;
  final Audio audio;

  /// The loudest point of each of [peakCount] even parts.
  final Float32List peaks;

  /// Its entry in the Asset Locker, once it is there.
  final AssetInfo? asset;

  static const peakCount = 600;

  LoadedRecording withAsset(AssetInfo a) =>
      LoadedRecording(name, bytes, audio, peaks, asset: a);
}

(Audio, Float32List) _read(Uint8List b) {
  final a = readWav(b);
  if (a.length < 64) throw const FormatException('there is no sound in it');
  final peaks = Float32List(LoadedRecording.peakCount);
  for (var i = 0; i < a.length; i++) {
    final at = i * peaks.length ~/ a.length;
    for (final c in a.channels) {
      final v = c[i].abs();
      if (v > peaks[at]) peaks[at] = v;
    }
  }
  return (a, peaks);
}

Recording _prepare((Audio, Patch) a) => Recording.prepare(a.$1, a.$2);

(Uint8List, Map<String, Object?>) _render((Patch, Audio?, List<PlayedNote>) a) {
  final out = render(a.$1, recording: a.$2, notes: a.$3);
  return (writeWav(out), Report.of(out).toJson());
}

/// The sound being made and the keys being played.
class SynthController extends ChangeNotifier {
  SynthController({required this.output, required this.storage});

  final SynthOutput output;
  final AppStorage storage;

  Patch _patch = Patch(name: 'New sound');
  LoadedRecording? _recording;
  final _undo = <Patch>[];
  String? _turning;
  Timer? _keep, _ready;
  int _asked = 0;
  bool preparing = false;

  final _down = <int>{}, _latched = <int>{};
  bool _hold = false;
  int octave = 3;
  double bend = 0, wheel = 0;

  Patch get patch => _patch;
  LoadedRecording? get recording => _recording;
  bool get canUndo => _undo.isNotEmpty;
  bool get hold => _hold;
  bool isDown(int key) => _down.contains(key) || _latched.contains(key);

  static const _file = 'now.synth.json', _wav = 'now.wav';

  /// Starts the sound and brings back what was being made last time.
  Future<void> init() async {
    try {
      final j = await storage.readJson(_file);
      if (j != null) {
        _patch = Patch.fromText(jsonEncode(j), problem: (_) {});
        if (_patch.recording != null) {
          final b = await storage.readBytes(_wav);
          if (b != null) {
            final (a, peaks) = await runInBackground(_read, b);
            _recording = LoadedRecording(_patch.recording!, b, a, peaks);
          }
        }
      }
    } catch (e) {
      Breadcrumbs.note('last sound not read: $e');
    }
    output.patch(_patch);
    await output.init();
    _makeReady();
    notifyListeners();
  }

  // --- the sound

  double operator [](String id) => _patch[id];

  /// Turns a control. One drag of a knob is one step to undo: call
  /// [letGo] at its end.
  void turn(String id, double v) {
    if (_patch[id] == paramById[id]!.clamp(v)) return;
    if (_turning != id) _remember();
    _turning = id;
    _change(_patch.copyWith(change: {id: v}));
    if (Recording.controls.contains(id)) _makeReady();
  }

  void letGo() => _turning = null;

  void setAll(Map<String, double> v) {
    _remember();
    _change(_patch.copyWith(change: v));
    if (v.keys.any(Recording.controls.contains)) _makeReady();
  }

  // --- what moves what

  List<Link> get links => _patch.links;

  void _setLinks(List<Link> l) {
    _remember();
    _change(_patch.copyWith(links: l));
  }

  void addLink(Link l) {
    if (links.length < Link.most) _setLinks([...links, l]);
  }

  void setLink(int i, Link l) {
    if (links[i] != l) _setLinks([...links]..[i] = l);
  }

  void removeLink(int i) => _setLinks([...links]..removeAt(i));

  /// Turns how far a link goes; one drag is one step to undo, as with
  /// [turn].
  void turnLink(int i, double by) {
    if (links[i].by == by) return;
    final what = 'link $i';
    if (_turning != what) _remember();
    _turning = what;
    _change(
      _patch.copyWith(links: [...links]..[i] = links[i].copyWith(by: by)),
    );
  }

  void rename(String name) => _change(_patch.copyWith(name: name));

  void _remember() {
    _undo.add(_patch);
    if (_undo.length > 100) _undo.removeAt(0);
    _turning = null;
  }

  void undo() {
    if (_undo.isEmpty) return;
    final before = _patch;
    _turning = null;
    _change(_undo.removeLast());
    if (Recording.controls.any((c) => before[c] != _patch[c])) _makeReady();
  }

  void _change(Patch p) {
    _patch = p;
    output.patch(p);
    _keepSoon();
    notifyListeners();
  }

  void _keepSoon() {
    _keep?.cancel();
    _keep = Timer(const Duration(milliseconds: 700), keepNow);
  }

  Future<void> keepNow() async {
    _keep?.cancel();
    await storage.writeJson(_file, _patch.toJson());
  }

  /// Opens a sound; [recording] is the WAV it uses.
  Future<void> open(Patch p, {LoadedRecording? recording}) async {
    silence();
    _undo.clear();
    _turning = null;
    _recording = recording;
    _change(p);
    if (recording != null) await storage.writeBytes(_wav, recording.bytes);
    _makeReady();
  }

  // --- the recording

  static Future<LoadedRecording> read(
    String name,
    Uint8List b, {
    AssetInfo? asset,
  }) async {
    final (a, peaks) = await runInBackground(_read, b);
    return LoadedRecording(name, b, a, peaks, asset: asset);
  }

  /// Puts a recording into the sound being made, whole and unlooped.
  Future<void> setRecording(LoadedRecording r) async {
    _recording = r;
    _undo.clear();
    _turning = null;
    _change(
      _patch.copyWith(
        recording: r.name,
        change: {
          for (final c in Recording.controls) c: paramById[c]!.def,
          if (_patch['rec.level'] == 0) 'rec.level': 0.8,
        },
      ),
    );
    await storage.writeBytes(_wav, r.bytes);
    _makeReady();
  }

  /// Stretching and looping take a moment, so they are done beside the
  /// sound; only the last one asked for is used.
  void _makeReady() {
    _ready?.cancel();
    final r = _recording;
    if (r == null) {
      _asked++;
      preparing = false;
      output.recording(null);
      return;
    }
    preparing = true;
    _ready = Timer(const Duration(milliseconds: 120), () async {
      final mine = ++_asked;
      try {
        final made = await runInBackground(_prepare, (r.audio, _patch));
        if (mine == _asked) output.recording(made);
      } finally {
        if (mine == _asked) {
          preparing = false;
          notifyListeners();
        }
      }
    });
    notifyListeners();
  }

  // --- playing

  void press(int key, [double velocity = 0.8]) {
    if (_hold && _down.isEmpty && _latched.isNotEmpty) {
      // A new chord takes the place of the held one.
      _latched
        ..forEach(output.noteOff)
        ..clear();
    }
    _down.add(key);
    if (_hold) _latched.add(key);
    output.noteOn(key, velocity);
    notifyListeners();
  }

  void release(int key) {
    if (!_down.remove(key)) return;
    if (!_latched.contains(key)) output.noteOff(key);
    notifyListeners();
  }

  void setHold(bool v) {
    _hold = v;
    if (!v) {
      _latched
        ..where((k) => !_down.contains(k)).forEach(output.noteOff)
        ..clear();
    } else {
      _latched.addAll(_down);
    }
    notifyListeners();
  }

  void silence() {
    _down.clear();
    _latched.clear();
    output.allOff();
    notifyListeners();
  }

  void setOctave(int o) {
    octave = o.clamp(0, 8);
    notifyListeners();
  }

  void setBend(double v) {
    output.bend(bend = v);
    notifyListeners();
  }

  void setWheel(double v) {
    output.wheel(wheel = v);
    notifyListeners();
  }

  // --- saving

  /// The sound as a WAV, and what it measures.
  Future<(Uint8List, Map<String, Object?>)> toWav(List<PlayedNote> notes) =>
      runInBackground(_render, (_patch, _recording?.audio, notes));

  /// Saves the sound file to the Locker, and first the recording it uses
  /// if that isn't there yet. The sound file names the recording by its
  /// path from itself, so any program can find it.
  Future<AssetInfo> saveSound(AssetLocker locker, Patch p) async {
    var r = _recording;
    if (r != null) {
      if (r.asset == null) {
        r = r.withAsset(
          await locker.save(
            type: AssetType.recording,
            name: r.name.replaceFirst(
              RegExp(r'\.wav$', caseSensitive: false),
              '',
            ),
            bytes: r.bytes,
            extension: 'wav',
          ),
        );
        _recording = r;
      }
      p = p.copyWith(recording: '../${r.asset!.dataPath}');
    }
    _change(p);
    return locker.save(
      type: AssetType.preset,
      name: p.name,
      bytes: utf8.encode(p.toText()),
      extension: 'json',
      tags: const [soundTag],
    );
  }

  static const soundTag = 'synth sound';

  /// Opens a sound file from the Locker with its recording. Says what
  /// could not be used.
  Future<List<String>> openFrom(AssetLocker locker, AssetInfo info) async {
    final said = <String>[];
    final b = await locker.read(info);
    if (b == null) throw const FormatException('the file is missing');
    final p = Patch.fromText(utf8.decode(b), problem: said.add);
    LoadedRecording? r;
    final path = p.recording;
    if (path != null) {
      final all = await locker.list();
      final at = all.where((a) => path.endsWith(a.dataPath)).firstOrNull;
      final wav = at == null ? null : await locker.read(at);
      if (wav == null) {
        said.add('its recording is missing');
      } else {
        r = await read(at!.name, wav, asset: at);
      }
    }
    await open(p, recording: r);
    return said;
  }

  @override
  void dispose() {
    _keep?.cancel();
    _ready?.cancel();
    unawaited(output.dispose());
    super.dispose();
  }
}
