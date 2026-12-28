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

(Uint8List, Map<String, Object?>) _render(
  (Patch, Audio?, Audio?, List<PlayedNote>) a,
) {
  final out = render(a.$1, recording: a.$2, second: a.$3, notes: a.$4);
  return (writeWav(out), Report.of(out).toJson());
}

/// The sound being made and the keys being played.
class SynthController extends ChangeNotifier {
  SynthController({required this.output, required this.storage});

  final SynthOutput output;
  final AppStorage storage;

  Patch _patch = Patch(name: 'New sound');
  LoadedRecording? _recording, _recording2;
  final _undo = <(Patch, LoadedRecording?)>[];
  String? _turning;
  Timer? _keep, _ready;
  int _asked = 0;
  bool preparing = false;

  /// Which of its two sounds the knobs turn: the first (0) or the
  /// second (1).
  int _side = 0;

  final _down = <int>{}, _latched = <int>{};
  bool _hold = false;
  int octave = 3;
  double bend = 0, wheel = 0;

  /// The whole sound, with its second one in it.
  Patch get patch => _patch;
  Patch? get second => _patch.second;
  int get side => _side;

  /// The sound the knobs turn.
  Patch get shown => _side == 1 ? _patch.second! : _patch;
  LoadedRecording? get recording => _side == 1 ? _recording2 : _recording;
  bool get canUndo => _undo.isNotEmpty;
  bool get hold => _hold;
  bool isDown(int key) => _down.contains(key) || _latched.contains(key);

  static const _file = 'now.synth.json', _wav = 'now.wav', _wav2 = 'now2.wav';

  /// Starts the sound and brings back what was being made last time.
  Future<void> init() async {
    try {
      final j = await storage.readJson(_file);
      if (j != null) {
        _patch = Patch.fromText(jsonEncode(j), problem: (_) {});
        _recording = await _kept(_patch, _wav);
        _recording2 = await _kept(_patch.second, _wav2);
      }
    } catch (e) {
      Breadcrumbs.note('last sound not read: $e');
    }
    output.patch(_patch);
    await output.init();
    _makeReady();
    notifyListeners();
  }

  Future<LoadedRecording?> _kept(Patch? p, String file) async {
    if (p?.recording == null) return null;
    final b = await storage.readBytes(file);
    if (b == null) return null;
    final (a, peaks) = await runInBackground(_read, b);
    return LoadedRecording(p!.recording!, b, a, peaks);
  }

  // --- the sound

  /// The control that goes from one sound to the other belongs to both.
  static const place = 'blend.place';

  double operator [](String id) => id == place ? _patch[id] : shown[id];

  /// The whole sound with [change] made in the one the knobs turn.
  Patch _with({
    Map<String, double>? change,
    List<Link>? links,
    String? recording,
  }) {
    if (_side == 0) {
      return _patch.copyWith(
        change: change,
        links: links,
        recording: recording,
      );
    }
    return _patch
        .copyWith(change: {place: ?change?[place]})
        .withSecond(
          _patch.second!.copyWith(
            change: {...?change}..remove(place),
            links: links,
            recording: recording,
          ),
        );
  }

  /// Turns a control. One drag of a knob is one step to undo: call
  /// [letGo] at its end.
  void turn(String id, double v) {
    if (this[id] == paramById[id]!.clamp(v)) return;
    if (_turning != id) _remember();
    _turning = id;
    _change(_with(change: {id: v}));
    if (Recording.controls.contains(id)) _makeReady();
  }

  void letGo() => _turning = null;

  void setAll(Map<String, double> v) {
    _remember();
    _change(_with(change: v));
    if (v.keys.any(Recording.controls.contains)) _makeReady();
  }

  // --- what moves what

  List<Link> get links => shown.links;

  void _setLinks(List<Link> l) {
    _remember();
    _change(_with(links: l));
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
    _change(_with(links: [...links]..[i] = links[i].copyWith(by: by)));
  }

  void rename(String name) => _change(_patch.copyWith(name: name));

  void _remember() {
    _undo.add((_patch, _recording2));
    if (_undo.length > 100) _undo.removeAt(0);
    _turning = null;
  }

  void undo() {
    if (_undo.isEmpty) return;
    final before = _patch;
    _turning = null;
    final (p, r) = _undo.removeLast();
    final other = !identical(r, _recording2);
    _recording2 = r;
    if (other && r != null) unawaited(storage.writeBytes(_wav2, r.bytes));
    if (p.second == null) _side = 0;
    _change(p);
    bool changed(Patch? a, Patch? b) => Recording.controls.any(
      (c) => (a?[c] ?? paramById[c]!.def) != (b?[c] ?? paramById[c]!.def),
    );
    if (other || changed(before, p) || changed(before.second, p.second)) {
      _makeReady();
    }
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

  /// Opens a sound; [recording] is the WAV it uses, [recording2] the one
  /// its second sound does.
  Future<void> open(
    Patch p, {
    LoadedRecording? recording,
    LoadedRecording? recording2,
  }) async {
    silence();
    _side = 0;
    _recording2 = recording2;
    _undo.clear();
    _turning = null;
    _recording = recording;
    _change(p);
    if (recording != null) await storage.writeBytes(_wav, recording.bytes);
    if (recording2 != null) await storage.writeBytes(_wav2, recording2.bytes);
    _makeReady();
  }

  // --- a second sound to turn into

  /// Takes [p] as the second sound.
  Future<void> setSecond(Patch p, {LoadedRecording? recording}) async {
    silence();
    _remember();
    _recording2 = recording;
    _change(_patch.withSecond(p.withSecond(null).copyWith(play: const [])));
    if (recording != null) await storage.writeBytes(_wav2, recording.bytes);
    _makeReady();
  }

  void removeSecond() {
    silence();
    _remember();
    _side = 0;
    _recording2 = null;
    _change(_patch.withSecond(null).copyWith(change: {place: 0}));
    _makeReady();
  }

  /// Lets the knobs turn the first sound (0) or the second (1).
  void setSide(int s) {
    if (s == _side || s == 1 && second == null) return;
    _side = s;
    _turning = null;
    notifyListeners();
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
    _side == 1 ? _recording2 = r : _recording = r;
    _undo.clear();
    _turning = null;
    _change(
      _with(
        recording: r.name,
        change: {
          for (final c in Recording.controls) c: paramById[c]!.def,
          if (this['rec.level'] == 0) 'rec.level': 0.8,
        },
      ),
    );
    await storage.writeBytes(_side == 1 ? _wav2 : _wav, r.bytes);
    _makeReady();
  }

  /// Stretching and looping take a moment, so they are done beside the
  /// sound; only the last one asked for is used.
  void _makeReady() {
    _ready?.cancel();
    final r = _recording, r2 = _patch.second == null ? null : _recording2;
    if (r == null && r2 == null) {
      _asked++;
      preparing = false;
      output.recording(null, null);
      return;
    }
    preparing = true;
    _ready = Timer(const Duration(milliseconds: 120), () async {
      final mine = ++_asked;
      try {
        final p = _patch;
        final made = [
          for (final (r, p) in [(r, p), (r2, p.second)])
            r == null || p == null
                ? null
                : await runInBackground(_prepare, (r.audio, p)),
        ];
        if (mine == _asked) output.recording(made[0], made[1]);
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
      runInBackground(_render, (
        _patch,
        _recording?.audio,
        _recording2?.audio,
        notes,
      ));

  /// Saves the sound file to the Locker, and first the recording it uses
  /// if that isn't there yet. The sound file names the recording by its
  /// path from itself, so any program can find it.
  Future<AssetInfo> saveSound(AssetLocker locker, Patch p) async {
    final r = _recording = await _stored(locker, _recording);
    if (r != null) p = p.copyWith(recording: '../${r.asset!.dataPath}');
    final other = p.second;
    if (other != null) {
      final r2 = _recording2 = await _stored(locker, _recording2);
      if (r2 != null) {
        p = p.withSecond(other.copyWith(recording: '../${r2.asset!.dataPath}'));
      }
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

  Future<LoadedRecording?> _stored(
    AssetLocker locker,
    LoadedRecording? r,
  ) async => r == null || r.asset != null
      ? r
      : r.withAsset(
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

  static const soundTag = 'synth sound';

  /// Opens a sound file from the Locker with its recordings, or takes it
  /// [asSecond]. Says what could not be used.
  Future<List<String>> openFrom(
    AssetLocker locker,
    AssetInfo info, {
    bool asSecond = false,
  }) async {
    final said = <String>[];
    final b = await locker.read(info);
    if (b == null) throw const FormatException('the file is missing');
    final p = Patch.fromText(utf8.decode(b), problem: said.add);
    Future<LoadedRecording?> found(String? path) async {
      if (path == null) return null;
      final all = await locker.list();
      final at = all.where((a) => path.endsWith(a.dataPath)).firstOrNull;
      final wav = at == null ? null : await locker.read(at);
      if (wav == null) {
        said.add('its recording is missing');
        return null;
      }
      return read(at!.name, wav, asset: at);
    }

    final r = await found(p.recording);
    if (asSecond) {
      await setSecond(p, recording: r);
    } else {
      await open(p, recording: r, recording2: await found(p.second?.recording));
    }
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
