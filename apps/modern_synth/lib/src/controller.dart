import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:app_shell/app_shell.dart';
import 'package:flutter/foundation.dart';
import 'package:synth_engine/synth_engine.dart';

import 'output.dart';

/// The WAV a sound uses, held in memory.
class LoadedRecording {
  LoadedRecording(this.name, this.bytes, this.audio, this.peaks, {this.asset})
    : played = false;

  /// Played in by another sound, whose text is in this one's: there is no
  /// file to keep.
  LoadedRecording.played(this.name, this.audio, this.peaks)
    : bytes = Uint8List(0),
      asset = null,
      played = true;

  final bool played;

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

(Audio, Float32List) _read(Uint8List b) => _seen(readWav(b));

(Audio, Float32List) _playIn(Patch made) => _seen(playedIn(made));

(Audio, Float32List) _seen(Audio a) {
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
  (Patch, List<(Audio?, Audio?)>, List<PlayedNote>, double?, int, List<Gesture>)
  a,
) {
  final loop = a.$4;
  final out = loop != null
      ? renderLoop(
          a.$1,
          recording: a.$2.first.$1,
          second: a.$2.first.$2,
          layers: a.$2.sublist(1),
          keys: {for (final n in a.$3) n.key}.toList(),
          velocity: a.$3.first.velocity,
          seconds: loop,
          gestures: a.$6,
          seed: a.$5,
        )
      : render(
          a.$1,
          recording: a.$2.first.$1,
          second: a.$2.first.$2,
          layers: a.$2.sublist(1),
          gestures: a.$6,
          notes: a.$3,
          seed: a.$5,
        );
  return (writeWav(out), Report.of(out).toJson());
}

/// A recording and that of the second sound.
typedef Recs = (LoadedRecording?, LoadedRecording?);

/// What a sound that is picked is for.
enum Use { sound, second, layer, recording }

/// The sound being made and the keys being played.
class SynthController extends ChangeNotifier {
  SynthController({
    required this.output,
    required this.storage,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final DateTime Function() _now;
  bool _closed = false;

  final SynthOutput output;
  final AppStorage storage;

  Patch _patch = Patch(name: 'New sound');

  /// The recordings of the sound and of each layer: its own and its
  /// second sound's. Never changed in place, so undo can keep them.
  List<Recs> _recs = const [(null, null)];
  final _undo = <(Patch, List<Recs>)>[];
  String? _turning;
  Timer? _keep, _ready;
  int _asked = 0;
  bool preparing = false;

  /// Which sound the knobs turn: the sound itself (0) or a layer (from 1),
  /// and of its two sounds the first (0) or the second (1).
  int _layer = 0, _side = 0;

  /// What the next key pressed is for, instead of only sounding.
  void Function(int key)? _next;

  final _down = <int>{}, _latched = <int>{};
  bool _hold = false;
  int octave = 3;
  double bend = 0, wheel = 0;

  /// The whole sound, with its second one in it.
  Patch get patch => _patch;
  Patch? get second => soundOf(_layer).second;
  int get layer => _layer;
  int get layers => _patch.layers.length;
  int get side => _side;

  /// The sound itself (0) or a layer (from 1).
  Patch soundOf(int layer) => layer == 0 ? _patch : _patch.layers[layer - 1];

  /// The sound the knobs turn.
  Patch get shown => _side == 1 ? second! : soundOf(_layer);
  LoadedRecording? get recording =>
      _side == 1 ? _recs[_layer].$2 : _recs[_layer].$1;
  bool get canUndo => _undo.isNotEmpty;
  bool get hold => _hold;
  bool isDown(int key) => _down.contains(key) || _latched.contains(key);

  static const _file = 'now.synth.json';

  /// Where a recording is kept until next time.
  static String _wav(int layer, int side) {
    final n = layer * 2 + side + 1;
    return n == 1 ? 'now.wav' : 'now$n.wav';
  }

  /// Starts the sound and brings back what was being made last time.
  static const _stars = 'stars.json';

  /// The ready sounds marked with a star, by their ids.
  Set<String> get starred => _starred;
  Set<String> _starred = const {};

  /// Puts a star on the ready sound [id], or takes it off.
  Future<void> star(String id) {
    _starred = _starred.contains(id)
        ? ({..._starred}..remove(id))
        : {..._starred, id};
    notifyListeners();
    return storage.writeJson(_stars, [..._starred]);
  }

  Future<void> init() async {
    try {
      final l = await storage.readJson(_stars);
      if (l is List) _starred = {...l.whereType<String>()};
    } catch (e) {
      Breadcrumbs.note('stars not read: $e');
    }
    try {
      final j = await storage.readJson(_file);
      if (j != null) {
        _patch = Patch.fromText(jsonEncode(j), problem: (_) {});
        _recs = [
          for (final (i, p) in _patch.sounds.indexed)
            (await _kept(p, _wav(i, 0)), await _kept(p.second, _wav(i, 1))),
        ];
        _recs = await _playedIn(_patch, _recs);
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

  /// Whether [_playedIn] has anything to do; when not, a sound is there at
  /// once.
  static bool _toPlayIn(Patch p, List<Recs> r) {
    for (final (i, s) in p.sounds.indexed) {
      final (a, b) = r.elementAtOrNull(i) ?? _no;
      if (s.made != null && a == null) return true;
      if (s.second?.made != null && b == null) return true;
    }
    return false;
  }

  /// [r] with the recordings of [p] that other sounds play in.
  static Future<List<Recs>> _playedIn(Patch p, List<Recs> r) async {
    Future<LoadedRecording?> one(Patch? p, LoadedRecording? had) async {
      final from = p?.made;
      if (from == null || had != null) return had;
      final (a, peaks) = await runInBackground(_playIn, from);
      return LoadedRecording.played(from.name, a, peaks);
    }

    return [
      for (final (i, s) in p.sounds.indexed)
        (
          await one(s, r.elementAtOrNull(i)?.$1),
          await one(s.second, r.elementAtOrNull(i)?.$2),
        ),
    ];
  }

  // --- the sound

  /// The control that goes from one sound to the other belongs to both.
  static const place = 'blend.place';

  /// All layers go by the first sound's.
  static const tempo = 'tempo.bpm';

  double operator [](String id) => id == place
      ? soundOf(_layer)[id]
      : id == tempo
      ? _patch[id]
      : shown[id];

  /// The whole sound with [p] for layer [at].
  Patch _put(int at, Patch p) => at == 0
      ? p.withLayers(_patch.layers)
      : _patch.withLayers([..._patch.layers]..[at - 1] = p);

  /// The whole sound with [change] made in the one the knobs turn.
  Patch _with({
    Map<String, double>? change,
    List<Link>? links,
    String? recording,
    Patch? made,
  }) {
    final p = soundOf(_layer);
    if (_side == 0) {
      return _put(
        _layer,
        p.copyWith(
          change: change,
          links: links,
          recording: recording,
          made: made,
        ),
      );
    }
    return _put(
      _layer,
      p
          .copyWith(change: {place: ?change?[place]})
          .withSecond(
            p.second!.copyWith(
              change: {...?change}..remove(place),
              links: links,
              recording: recording,
              made: made,
            ),
          ),
    );
  }

  /// Turns a control. One drag of a knob is one step to undo: call
  /// [letGo] at its end.
  void turn(String id, double v) {
    if (id == tempo) return turnIn(0, {id: v});
    if (this[id] == paramById[id]!.clamp(v)) return;
    if (_turning != id) _remember();
    _turning = id;
    _change(_with(change: {id: v}));
    if (Recording.controls.contains(id)) _makeReady();
  }

  /// Turns several at once; all of [what] until [letGo] is one step to
  /// undo.
  void turnMany(String what, Map<String, double> change) {
    if (change.entries.every((e) => this[e.key] == e.value)) return;
    if (_turning != what) _remember();
    _turning = what;
    _change(_with(change: change));
  }

  void letGo() => _turning = null;

  /// Turns controls of layer [at], whichever the knobs belong to. One
  /// drag is one step to undo, as with [turn].
  void turnIn(int at, Map<String, double> change) {
    final p = soundOf(at);
    if (change.entries.every(
      (e) => p[e.key] == paramById[e.key]!.clamp(e.value),
    )) {
      return;
    }
    final what = '$at ${change.keys.join(' ')}';
    if (_turning != what) _remember();
    _turning = what;
    _change(_put(at, p.copyWith(change: change)));
  }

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
    _undo.add((_patch, _recs));
    if (_undo.length > 100) _undo.removeAt(0);
    _turning = null;
  }

  void undo() {
    if (_undo.isEmpty) return;
    final before = _patch;
    _turning = null;
    final (p, r) = _undo.removeLast();
    final other = !identical(r, _recs);
    unawaited(_setRecs(r));
    if (_layer > p.layers.length) _layer = _side = 0;
    final here = _layer == 0 ? p : p.layers[_layer - 1];
    if (here.second == null) _side = 0;
    _change(p);
    List<double> cut(Patch p) => [
      for (final s in p.sounds)
        for (final x in [s, s.second])
          for (final c in Recording.controls) x?[c] ?? paramById[c]!.def,
    ];
    if (other || !listEquals(cut(before), cut(p))) _makeReady();
  }

  /// Takes [r] for the recordings and keeps the new ones for next time.
  Future<void> _setRecs(List<Recs> r) {
    final was = _recs;
    _recs = r;
    final run = _writing.then((_) => _writeNew(was, r));
    // One that fails (a full disk) mustn't hold up those after it.
    _writing = run.catchError(
      (Object e) => Breadcrumbs.note('recording not kept: $e'),
    );
    return run;
  }

  /// The recordings being written, one change after another.
  Future<void> _writing = Future.value();

  Future<void> _writeNew(List<Recs> was, List<Recs> r) async {
    for (final (i, now) in r.indexed) {
      final old = was.elementAtOrNull(i);
      for (final (side, n, o) in [(0, now.$1, old?.$1), (1, now.$2, old?.$2)]) {
        if (n != null && !n.played && !identical(n, o)) {
          await storage.writeBytes(_wav(i, side), n.bytes);
        }
      }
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
    // The sound names its recordings, so they go first.
    await _writing;
    await storage.writeJson(_file, _patch.toJson());
  }

  /// Opens a sound; [recording] is the WAV it uses, or [recs] those of all
  /// its layers.
  Future<void> open(
    Patch p, {
    LoadedRecording? recording,
    List<Recs> recs = const [],
  }) async {
    var all = recs.isNotEmpty
        ? recs
        : [(recording, null), for (final _ in p.layers) _no];
    if (_toPlayIn(p, all)) all = await _playedIn(p, all);
    silence();
    _layer = _side = 0;
    _undo.clear();
    _turning = null;
    final kept = _setRecs(all);
    _change(p);
    await kept;
    _makeReady();
  }

  static const Recs _no = (null, null);

  // --- layers

  /// Lets [p] play along, with any layers it has itself, as far as there
  /// is room. The knobs then turn it. Says how many didn't fit.
  Future<int> addLayer(Patch p, {List<Recs> recs = const []}) async {
    final all = p.sounds, room = Patch.mostLayers - layers;
    final many = all.length < room ? all.length : room;
    if (many > 0) {
      if (_toPlayIn(p, recs)) recs = await _playedIn(p, recs);
      silence();
      _remember();
      _layer = layers + 1;
      _side = 0;
      final kept = _setRecs([
        ..._recs,
        for (var i = 0; i < many; i++) recs.elementAtOrNull(i) ?? _no,
      ]);
      _change(
        _patch.withLayers([
          ..._patch.layers,
          for (final s in all.take(many)) s.copyWith(play: const []),
        ]),
      );
      await kept;
      _makeReady();
    }
    return all.length - many;
  }

  void removeLayer(int at) {
    silence();
    _remember();
    if (_layer >= at) {
      _layer = _layer == at ? 0 : _layer - 1;
      if (_layer == 0) _side = 0;
    }
    unawaited(_setRecs([..._recs]..removeAt(at)));
    _change(_patch.withLayers([..._patch.layers]..removeAt(at - 1)));
    _makeReady();
  }

  /// The next key pressed is told to [f] (null: no longer).
  void nextKey(void Function(int key)? f) {
    _next = f;
    notifyListeners();
  }

  bool get waitsForKey => _next != null;

  // --- a second sound to turn into

  /// Takes [p] as the second sound.
  Future<void> setSecond(Patch p, {LoadedRecording? recording}) async {
    final other = p
        .withSecond(null)
        .withLayers(const [])
        .copyWith(play: const []);
    if (_toPlayIn(other, [(recording, null)])) {
      recording = (await _playedIn(other, const [])).first.$1;
    }
    silence();
    _remember();
    final kept = _setRecs([..._recs]..[_layer] = (_recs[_layer].$1, recording));
    _change(_put(_layer, soundOf(_layer).withSecond(other)));
    await kept;
    _makeReady();
  }

  void removeSecond() {
    silence();
    _remember();
    _side = 0;
    unawaited(_setRecs([..._recs]..[_layer] = (_recs[_layer].$1, null)));
    _change(
      _put(
        _layer,
        soundOf(_layer).withSecond(null).copyWith(change: {place: 0}),
      ),
    );
    _makeReady();
  }

  /// Lets the knobs turn the first sound (0) or the second (1).
  void setSide(int s) => choose(_layer, s);

  /// Lets the knobs turn layer [layer] (0: the sound itself), its first
  /// sound or its second.
  void choose(int layer, [int side = 0]) {
    if (layer > layers || side == 1 && soundOf(layer).second == null) return;
    if (layer == _layer && side == _side) return;
    _layer = layer;
    _side = side;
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
    final (a, b) = _recs[_layer];
    final kept = _setRecs([..._recs]..[_layer] = _side == 1 ? (a, r) : (r, b));
    _undo.clear();
    _turning = null;
    _change(
      _with(
        recording: r.name,
        change: {
          for (final c in Recording.controls) c: paramById[c]!.def,
          if (this['rec.level'] == 0 && this['grain.level'] == 0)
            'rec.level': 0.8,
        },
      ),
    );
    await kept;
    _makeReady();
  }

  /// Records a long note of [p] and puts it into the sound being made; with
  /// [alone], that becomes the whole sound, ready to be changed again. A
  /// sound that has a recording itself ([recs]) is kept as a WAV, any other
  /// as its own text.
  Future<void> recordSound(
    Patch p, {
    List<Recs> recs = const [],
    bool alone = false,
  }) async {
    final one = p.held(), key = one.play.single.key;
    final LoadedRecording r;
    if (one.records) {
      final (wav, _) = await _toWav(one, one.play, null, 1, const [], recs);
      r = await read('${p.name}.wav', wav);
    } else {
      r = (await _playedIn(Patch(name: '', made: one), const [])).first.$1!;
    }
    silence();
    _remember();
    final change = {
      for (final c in Recording.controls) c: paramById[c]!.def,
      'rec.root': key.toDouble(),
      if (alone || this['rec.level'] == 0 && this['grain.level'] == 0)
        'rec.level': 0.8,
    };
    final file = r.played ? null : r.name, made = r.played ? one : null;
    final Future<void> kept;
    if (alone) {
      _layer = _side = 0;
      kept = _setRecs([(r, null)]);
      _change(
        Patch(
          name: p.name,
          values: {'osc1.level': 0, 'amp.sustain': 1, ...change},
          recording: file,
          made: made,
        ),
      );
    } else {
      final (a, b) = _recs[_layer];
      kept = _setRecs([..._recs]..[_layer] = _side == 1 ? (a, r) : (r, b));
      _change(_with(change: change, recording: file, made: made));
    }
    await kept;
    _makeReady();
  }

  /// The sound as it is now becomes its own recording.
  Future<void> recordItself() => recordSound(_patch, recs: _recs, alone: true);

  static const (Recording?, Recording?) _none = (null, null);

  static Future<Recording?> _made(LoadedRecording? r, Patch? p) async =>
      r == null || p == null ? null : runInBackground(_prepare, (r.audio, p));

  /// Stretching and looping take a moment, so they are done beside the
  /// sound; only the last one asked for is used.
  void _makeReady() {
    _ready?.cancel();
    if (_recs.every((r) => r.$1 == null && r.$2 == null)) {
      _asked++;
      preparing = false;
      output.recordings([for (final _ in _recs) _none]);
      return;
    }
    preparing = true;
    _ready = Timer(const Duration(milliseconds: 120), () async {
      final mine = ++_asked;
      try {
        final p = _patch.sounds, r = _recs;
        final made = <(Recording?, Recording?)>[
          for (var i = 0; i < p.length; i++)
            (await _made(r[i].$1, p[i]), await _made(r[i].$2, p[i].second)),
        ];
        if (mine == _asked) output.recordings(made);
      } finally {
        if (mine == _asked) {
          preparing = false;
          if (_demoWaits) playDemo();
          notifyListeners();
        }
      }
    });
    notifyListeners();
  }

  // --- playing

  // What was played last is always kept, so that nothing good is lost for
  // want of having pressed a button first.
  final _take = <PlayedNote>[];
  final _open = <int, (DateTime, double)>{};
  DateTime? _began, _last;

  /// A new one starts after this long without a key down.
  static const _pause = Duration(seconds: 4);
  static const _mostNotes = 2000;

  /// What was played last, from its first note.
  List<PlayedNote> get played {
    final now = _now();
    return [
      ..._take,
      for (final MapEntry(key: k, value: (at, v)) in _open.entries)
        PlayedNote(k, _since(at), math.max(0.02, _secs(now, at)), v),
    ]..sort((a, b) => a.at.compareTo(b.at));
  }

  /// What was done with the wheel, the bender and fingers on their keys
  /// meanwhile.
  List<Gesture> get playedMoves => List.of(_moves);
  final _moves = <Gesture>[];

  void _did(Hand what, double v, [int key = 0]) {
    if (_began == null || _moves.length >= 20000) return;
    final now = _now();
    if (_open.isEmpty) {
      // Between two notes, or after the last.
      if (now.difference(_last!) > _pause) return;
    } else {
      _last = now;
    }
    _moves.add(Gesture(_since(now), what, v, key));
  }

  /// The finger on the touch pad goes to [x], [y] (-1 to 1; up is above 0).
  /// One touch is one step to undo.
  void movePad(double x, double y) {
    for (final (id, hand, v) in [
      ('pad.x', Hand.padX, x),
      ('pad.y', Hand.padY, y),
    ]) {
      final was = _patch[id];
      if (was == v) continue;
      // Where it was when what is being played began.
      if (_began != null && !_moves.any((g) => g.what == hand)) {
        _moves.insert(0, Gesture(0, hand, was));
      }
      _did(hand, v);
    }
    turnIn(0, {'pad.x': x, 'pad.y': y});
  }

  /// Connects a way of the pad ('padx' or 'pady') to the control [to], in
  /// place of what it moved before.
  void setPad(String way, String to) {
    final l = _patch.links;
    final at = l.indexWhere((l) => l.from == way);
    if (at < 0 && l.length >= Link.most) return;
    _remember();
    _change(
      _put(
        0,
        _patch.copyWith(
          links: at < 0
              ? [...l, Link(way, to, 0.3)]
              : ([...l]..[at] = l[at].copyWith(to: to)),
        ),
      ),
    );
  }

  /// The finger on [key] slid up (to 1) or down (to -1) it.
  void slide(int key, double v) {
    if (_slid[key] == v || !_open.containsKey(key)) return;
    _slid[key] = v;
    output.finger(key, v);
    _did(Hand.finger, v, key);
  }

  final _slid = <int, double>{};

  static double _secs(DateTime a, DateTime b) =>
      a.difference(b).inMicroseconds / 1e6;
  double _since(DateTime t) => _secs(t, _began!);

  void _noteOn(int key, double velocity) {
    final now = _now(), last = _last;
    if (_began == null ||
        _open.isEmpty && last != null && now.difference(last) > _pause) {
      _take.clear();
      _moves
        ..clear()
        ..addAll([
          if (wheel != 0) Gesture(0, Hand.wheel, wheel),
          if (bend != 0) Gesture(0, Hand.bend, bend),
        ]);
      _began = now;
    }
    _close(key, now);
    _slid[key] = 0;
    if (_take.length < _mostNotes) _open[key] = (now, velocity);
    _last = now;
    output.noteOn(key, velocity);
  }

  void _noteOff(int key) {
    _close(key, _now());
    output.noteOff(key);
  }

  void _close(int key, DateTime now) {
    final was = _open.remove(key);
    if (was == null) return;
    _last = now;
    _take.add(
      PlayedNote(
        key,
        _since(was.$1),
        math.max(0.02, _secs(now, was.$1)),
        was.$2,
      ),
    );
  }

  void press(int key, [double velocity = 0.8]) {
    if (_hold && _down.isEmpty && _latched.isNotEmpty) {
      // A new chord takes the place of the held one.
      _latched
        ..forEach(_noteOff)
        ..clear();
    }
    _down.add(key);
    _under.remove(key);
    if (_hold) _latched.add(key);
    _noteOn(key, velocity);
    final next = _next;
    _next = null;
    next?.call(key);
    notifyListeners();
  }

  void release(int key) {
    if (!_down.remove(key)) return;
    if (!_latched.contains(key)) {
      _pedal ? _under.add(key) : _noteOff(key);
    }
    notifyListeners();
  }

  /// The foot pedal of a real keyboard: while it is down, notes go on after
  /// their keys are let go.
  void setPedal(bool down) {
    if (_pedal == down) return;
    _pedal = down;
    if (down) return;
    final all = _under.where((k) => !_latched.contains(k)).toList();
    _under.clear();
    all.forEach(_noteOff);
  }

  bool _pedal = false;
  final _under = <int>{};

  /// The real keyboards plugged in, by name.
  List<String> keyboards = const [];

  void setKeyboards(List<String> names) {
    if (_closed) return;
    keyboards = names;
    notifyListeners();
  }

  void setHold(bool v) {
    _hold = v;
    if (!v) {
      _latched
        ..where((k) => !_down.contains(k)).forEach(_noteOff)
        ..clear();
    } else {
      _latched.addAll(_down);
    }
    notifyListeners();
  }

  // The notes that come with the sound, to hear what it is for.
  final _demo = <Timer>[];

  /// Whether they are being played.
  bool get demo => _demo.isNotEmpty || _demoWaits;

  /// Asked for while the recording was still being made ready.
  bool _demoWaits = false;

  void playDemo() {
    stopDemo();
    if (preparing) {
      _demoWaits = true;
      notifyListeners();
      return;
    }
    Duration at(double s) => Duration(microseconds: (s * 1e6).round());
    var end = 0.0;
    for (final n in _patch.play) {
      _demo
        ..add(Timer(at(n.at), () => output.noteOn(n.key, n.velocity)))
        // Just before its end, so that the same key can come right after.
        ..add(
          Timer(
            at(math.max(n.at + 0.01, n.at + n.length - 0.005)),
            () => output.noteOff(n.key),
          ),
        );
      end = math.max(end, n.at + n.length);
    }
    if (_demo.isNotEmpty) _demo.add(Timer(at(end + 0.05), stopDemo));
    notifyListeners();
  }

  void stopDemo() {
    _demoWaits = false;
    if (_demo.isEmpty) return;
    for (final t in _demo) {
      t.cancel();
    }
    _demo.clear();
    for (final k in {for (final n in _patch.play) n.key}) {
      if (!isDown(k)) output.noteOff(k);
    }
    if (!_closed) notifyListeners();
  }

  void silence() {
    stopDemo();
    _down.clear();
    _under.clear();
    _latched.clear();
    final now = _now();
    _open.keys.toList().forEach((k) => _close(k, now));
    output.allOff();
    notifyListeners();
  }

  void setOctave(int o) {
    octave = o.clamp(0, 8);
    notifyListeners();
  }

  void setBend(double v) {
    output.bend(bend = v);
    _did(Hand.bend, v);
    notifyListeners();
  }

  void setWheel(double v) {
    output.wheel(wheel = v);
    _did(Hand.wheel, v);
    notifyListeners();
  }

  // --- saving

  /// The sound as a WAV, and what it measures. With [loop], the keys are
  /// held for a loop of that many seconds.
  Future<(Uint8List, Map<String, Object?>)> toWav(
    List<PlayedNote> notes, {
    double? loop,
    List<Gesture> gestures = const [],
  }) => _toWav(_patch, notes, loop, 1, gestures);

  Future<(Uint8List, Map<String, Object?>)> _toWav(
    Patch p,
    List<PlayedNote> notes,
    double? loop,
    int seed,
    List<Gesture> gestures, [
    List<Recs>? recs,
  ]) => runInBackground(_render, (
    p,
    [for (final r in recs ?? _recs) (r.$1?.audio, r.$2?.audio)],
    notes,
    loop,
    seed,
    gestures,
  ));

  /// Saves [notes] as WAVs in the Locker: [versions] of them, each a little
  /// different (as far as [apart]), and on every key of [across] in place of
  /// the first note's. Tells [made] about each as it is saved. What they
  /// measure is given back, by their names.
  Future<Map<String, Map<String, Object?>>> saveWavs(
    AssetLocker locker,
    List<PlayedNote> notes, {
    List<Gesture> gestures = const [],
    double? loop,
    int versions = 1,
    double apart = 0.4,
    List<int>? across,
    void Function(int done, int of)? made,
  }) async {
    final p = _patch, first = notes.first.key;
    final all = versionsOf(p, versions, apart: apart);
    final keys = across ?? [first], many = keys.length * all.length;
    final out = <String, Map<String, Object?>>{};
    for (final key in keys) {
      for (final (i, v) in all.indexed) {
        made?.call(out.length, many);
        final (wav, report) = await _toWav(
          v.patch,
          [
            for (final n in notes)
              PlayedNote(
                (n.key + key - first).clamp(0, 127),
                n.at,
                n.length,
                n.velocity * v.touch,
              ),
          ],
          loop,
          v.seed,
          gestures,
        );
        final name = [
          p.name,
          if (across != null) noteFileName(key),
          if (versions > 1) '${i + 1}',
        ].join(' ');
        await locker.save(
          type: AssetType.sample,
          name: name,
          bytes: wav,
          extension: 'wav',
          // For a program that gathers the set again.
          extra: many == 1
              ? const {}
              : {
                  'set': p.name,
                  if (across != null) 'key': key,
                  if (versions > 1) 'version': i + 1,
                },
        );
        out[name] = report;
      }
    }
    return out;
  }

  /// Saves the sound file to the Locker, and first the recording it uses
  /// if that isn't there yet. The sound file names the recording by its
  /// path from itself, so any program can find it.
  Future<AssetInfo> saveSound(AssetLocker locker, Patch p) async {
    final recs = [
      for (final (a, b) in _recs)
        (await _stored(locker, a), await _stored(locker, b)),
    ];
    _recs = recs;
    final sounds = [
      for (final (i, s) in p.sounds.indexed)
        _named(
          s,
          recs[i].$1,
        ).withSecond(s.second == null ? null : _named(s.second!, recs[i].$2)),
    ];
    p = sounds.first.withLayers(sounds.sublist(1));
    _change(p);
    return locker.save(
      type: AssetType.preset,
      name: p.name,
      bytes: utf8.encode(p.toText()),
      extension: 'json',
      tags: const [soundTag],
    );
  }

  static Patch _named(Patch p, LoadedRecording? r) => r == null || r.played
      ? p
      : p.copyWith(recording: '../${r.asset!.dataPath}');

  Future<LoadedRecording?> _stored(
    AssetLocker locker,
    LoadedRecording? r,
  ) async => r == null || r.played || r.asset != null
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

  /// Takes [p] as the sound, its second one or a layer. Says what of it
  /// could not be used.
  Future<List<String>> use(
    Patch p,
    Use as, {
    List<Recs> recs = const [],
  }) async {
    switch (as) {
      case Use.sound:
        await open(p, recs: recs);
      case Use.second:
        await setSecond(p, recording: recs.firstOrNull?.$1);
        if (p.layers.isNotEmpty) return ['only its first layer is used'];
      case Use.layer:
        final left = await addLayer(p, recs: recs);
        if (left > 0) return ['$left of its layers did not fit'];
      case Use.recording:
        await recordSound(p, recs: await _playedIn(p, recs));
    }
    return const [];
  }

  /// Reads a sound file from the Locker with its recordings and uses it
  /// [as] the sound, its second one or a layer. Says what could not be
  /// used.
  Future<List<String>> openFrom(
    AssetLocker locker,
    AssetInfo info, {
    Use as = Use.sound,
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

    final recs = [
      for (final s in p.sounds)
        (await found(s.recording), await found(s.second?.recording)),
    ];
    said.addAll(await use(p, as, recs: recs));
    return said;
  }

  @override
  void dispose() {
    _closed = true;
    stopDemo();
    _keep?.cancel();
    _ready?.cancel();
    // What is still being made ready is no longer wanted.
    _asked++;
    unawaited(output.dispose());
    super.dispose();
  }
}
