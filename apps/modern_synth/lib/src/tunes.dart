// Old sheet music played by our own sounds: opened, played, changed and
// saved without a command line.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:app_shell/app_shell.dart';
import 'package:audio_kit/audio_kit.dart' show ClipPlayer;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:synth_engine/synth_engine.dart';

/// The tunes that come with the instrument, by file name: what each is and
/// what it was.
const readyTunes = {
  'haul_away_joe': ('Haul Away, Joe', 'A sea shanty as slow, dusty hip hop'),
  'queen_of_sheba': ('The Queen of Sheba', 'Handel as fast electronic music'),
  'beethoven_quartet_4': ('Beethoven\u2019s C minor', 'A boss fight'),
  'johnny_come_down_to_hilo': (
    'Johnny Come Down to Hilo',
    'A dockside work song as street funk',
  ),
  'lowlands': ('Lowlands', 'A cotton-port lament as late-night soul'),
  'beethoven_hymn': ('Beethoven\u2019s hymn', 'A calm place to rest'),
};

/// What a finished tune is heard through.
abstract class TuneSpeaker implements Listenable {
  bool get playing;
  double get position;
  String? get error;
  Future<void> load(File file);
  Future<void> play({double from});
  Future<void> stop();
  void dispose();
}

class ClipSpeaker extends ClipPlayer implements TuneSpeaker {}

// Beside the screen, each in an isolate of its own. A rendered part waits
// in a file as plain 32 bit numbers, left and right in turn: all of them in
// memory at once would be too much for a phone.

const _rate = 44100;

void _renderTo((TunePart, Patch, List<PlayedNote>, String) a) {
  final (part, sound, notes, path) = a;
  final x = renderPart(part, sound, notes);
  final l = x.channels.first, r = x.channels.last;
  final out = Float32List(x.length * 2);
  for (var i = 0; i < x.length; i++) {
    out[i * 2] = l[i];
    out[i * 2 + 1] = r[i];
  }
  // Under its name only when it is whole.
  File('$path.new')
    ..writeAsBytesSync(out.buffer.asUint8List())
    ..renameSync(path);
}

Audio _readPart(String path) {
  final x = Float32List.sublistView(File(path).readAsBytesSync());
  final l = Float32List(x.length ~/ 2), r = Float32List(x.length ~/ 2);
  for (var i = 0; i < l.length; i++) {
    l[i] = x[i * 2];
    r[i] = x[i * 2 + 1];
  }
  return Audio([l, r], _rate);
}

/// Writes the whole, and with [each] every part that is on, as WAVs.
Map<String, Object?> _mixTo(
  ({Tune tune, List<String> parts, String whole, List<String>? each}) a,
) {
  final mix = Mix(a.tune, (i) => _readPart(a.parts[i]));
  File(a.whole).writeAsBytesSync(writeWav(mix.whole));
  final each = a.each;
  if (each != null) {
    for (final (i, path) in each.indexed) {
      if (!a.tune.parts[i].off) {
        File(path).writeAsBytesSync(writeWav(mix.only(i)));
      }
    }
  }
  return Report.of(mix.whole).toJson();
}

/// The tune that is open.
class TuneController extends ChangeNotifier {
  TuneController({TuneSpeaker? speaker}) : speaker = speaker ?? ClipSpeaker() {
    this.speaker.addListener(notifyListeners);
  }

  static const tuneTag = 'synth tune', wavTag = 'tune', partTag = 'tune part';

  final TuneSpeaker speaker;
  TuneFile? _file, _first;
  List<List<PlayedNote>> _notes = const [];

  /// The rendered parts that are ready, by number, at this speed.
  final _made = <int, String>{};
  Directory? _dir;

  /// Goes up when what is being worked out is no longer wanted: the renders
  /// belong to a tune and a speed, the mix also to its levels.
  int _tuneNo = 0, _mixNo = 0, _mixed = -1;
  Future<void>? _working;
  bool _gone = false, _wanted = false;
  double _from = 0;
  String? wrong;

  /// What the whole measures, as the engine's report writes it.
  Map<String, Object?>? report;

  TuneFile? get file => _file;
  Tune? get tune => _file?.tune;

  /// Something is set differently from how it was opened or saved.
  bool get changed => !identical(_file, _first);
  bool get playing => speaker.playing;

  /// It is being worked out: [done] of [all] parts are.
  bool get busy => _working != null;
  int get done => _made.keys.where((i) => !tune!.parts[i].off).length;
  int get all => tune!.parts.where((p) => !p.off).length;
  bool get ready => _mixed == _mixNo;

  /// Play has been pressed and it will be heard as soon as it is ready.
  bool get waiting => _wanted && !playing;

  /// How long it lasts in seconds, nearly, before it is worked out.
  double get seconds {
    final known = (report?['seconds'] as num?)?.toDouble();
    if (ready && known != null) return known;
    return [
      for (final p in _notes)
        for (final n in p) n.at + n.length,
    ].fold(1, math.max);
  }

  double get position => playing ? speaker.position : _from;

  Future<void> openReady(String id) async {
    const home = 'packages/synth_engine/music/tunes/';
    final text = await rootBundle.loadString('$home$id.tune.json');
    await openText(text, {
      for (final f in TuneFile.needs(text))
        f: await rootBundle.loadString('${Uri.parse(home).resolve(f)}'),
    });
  }

  Future<void> openFrom(AssetLocker locker, AssetInfo info) async {
    final b = await locker.read(info);
    if (b == null) throw const FormatException('the file is missing');
    await openText(utf8.decode(b));
  }

  /// Every tune in the Locker.
  static Future<List<AssetInfo>> saved(AssetLocker locker) async => [
    for (final a in await locker.list(type: AssetType.preset))
      if (a.tags.contains(tuneTag)) a,
  ];

  Future<void> openText(
    String text, [
    Map<String, String> files = const {},
  ]) async {
    // All of it is read before the tune that is open is let go.
    final f = TuneFile.fromText(text, files);
    final notes = playedNotes(f.tune, f.score);
    await stop();
    _from = 0;
    _first = f;
    _set(f, notes: notes);
  }

  /// Lets go of the tune that is open.
  Future<void> close() async {
    await stop();
    _file = _first = null;
    _tuneNo++;
    _mixNo++;
    notifyListeners();
  }

  void _set(TuneFile f, {List<List<PlayedNote>>? notes}) {
    _file = f;
    if (notes != null) {
      _notes = notes;
      _tuneNo++;
      _made.clear();
      report = null;
    }
    _mixNo++;
    wrong = null;
    notifyListeners();
    // What is heard is made again with the change.
    if (_wanted || playing) unawaited(_playAgain());
  }

  // --- changing it

  void setLevel(int part, double db) {
    if (tune!.parts[part].level == db) return;
    _set(_file!.change(level: {part: db}));
  }

  void setOn(int part, bool on) {
    if (tune!.parts[part].off != on) return;
    // One stays on: a tune with nothing in it can't be played or saved.
    if (!on && all == 1) return;
    _set(_file!.change(off: {part: !on}));
  }

  void setSpeed(double v) {
    final was = tune!.speed;
    if (was == v) return;
    final f = _file!.change(speed: v);
    // The same place in the music.
    final at = position * was / v;
    if (playing) {
      _wanted = true;
      unawaited(speaker.stop());
    }
    _from = at;
    _set(f, notes: playedNotes(f.tune, f.score));
  }

  void rename(String name) {
    _file = _file!.change(name: name);
    notifyListeners();
  }

  // --- hearing it

  Future<void> play() async {
    _wanted = true;
    notifyListeners();
    await _start();
  }

  Timer? _soon;

  /// After the last of a few changes in a row.
  Future<void> _playAgain() async {
    _wanted = true;
    _soon?.cancel();
    _soon = Timer(const Duration(milliseconds: 250), _start);
  }

  Future<void>? _starting;

  /// One at a time; it goes round again by itself after a change.
  Future<void> _start() =>
      _starting ??= _startNow().whenComplete(() => _starting = null);

  Future<void> _startNow() async {
    try {
      while (_wanted && !ready && !_gone) {
        await _make();
      }
    } catch (e) {
      _wanted = false;
      wrong = 'It could not be played: $e';
      if (!_gone) notifyListeners();
      return;
    }
    if (!_wanted || _gone) return;
    final mine = _mixNo, at = position;
    await speaker.load(File(_wav));
    if (!_wanted || _gone) return;
    if (mine != _mixNo) {
      _from = at;
      return _startNow();
    }
    _wanted = false;
    if (speaker.error != null) wrong = speaker.error;
    _from = 0;
    await speaker.play(from: at < seconds - 0.05 ? at : 0);
    notifyListeners();
  }

  /// Stops, and stays at this place.
  Future<void> pause() async {
    _from = position;
    _soon?.cancel();
    _wanted = false;
    await speaker.stop();
    notifyListeners();
  }

  Future<void> stop() async {
    await pause();
    _from = 0;
    notifyListeners();
  }

  Future<void> seek(double to) async {
    _from = to.clamp(0, seconds);
    if (playing) {
      await speaker.play(from: _from);
    }
    notifyListeners();
  }

  // --- working it out

  String get _wav => '${_dir!.path}/whole.wav';

  /// Renders what is missing and puts the parts together. If something is
  /// changed meanwhile, it ends without being [ready].
  Future<void> _make() {
    if (_working != null) return _working!;
    final w = _makeNow().whenComplete(() {
      _working = null;
      if (!_gone) notifyListeners();
    });
    _working = w;
    notifyListeners();
    return w;
  }

  Future<void> _makeNow() async {
    final dir = _dir ??= await Directory.systemTemp.createTemp('modern_synth');
    final no = _tuneNo, mixNo = _mixNo;
    final f = _file!, notes = _notes;
    final left = [
      for (final (i, p) in f.tune.parts.indexed)
        if (!p.off && !_made.containsKey(i)) i,
    ];
    // Those with the most to play first, so that no long one is left over.
    left.sort((a, b) => notes[b].length - notes[a].length);
    Future<void> work() async {
      while (left.isNotEmpty && no == _tuneNo && !_gone) {
        final i = left.removeAt(0);
        final path = '${dir.path}/$no-$i';
        await runInBackground(_renderTo, (
          f.tune.parts[i],
          f.sounds[i],
          notes[i],
          path,
        ));
        if (_gone) return;
        if (no == _tuneNo) {
          _made[i] = path;
          notifyListeners();
        } else {
          File(path).deleteSync();
        }
      }
    }

    // Two at least; one core stays free for the screen.
    final cores = (Platform.numberOfProcessors - 1).clamp(2, 4);
    await Future.wait([for (var i = 0; i < cores; i++) work()]);
    if (_gone || no != _tuneNo || mixNo != _mixNo) return;
    final r = await _mix(f.tune);
    if (_gone || mixNo != _mixNo) return;
    report = r;
    _mixed = mixNo;
  }

  Future<Map<String, Object?>> _mix(Tune t, [List<String>? each]) =>
      runInBackground(_mixTo, (
        tune: t,
        parts: [for (var i = 0; i < t.parts.length; i++) _made[i] ?? ''],
        whole: _wav,
        each: each,
      ));

  // --- saving

  Future<void> _untilReady() async {
    while (!ready && !_gone) {
      await _make();
    }
  }

  /// Saves the tune as a WAV and says what it measures.
  Future<Map<String, Object?>> saveWav(AssetLocker locker) async {
    await _untilReady();
    await locker.save(
      type: AssetType.sample,
      name: tune!.name,
      bytes: await File(_wav).readAsBytes(),
      extension: 'wav',
      tags: const [wavTag],
    );
    return report!;
  }

  /// Saves every part that is on as a WAV of its own; says how many.
  Future<int> saveParts(AssetLocker locker) async {
    await _untilReady();
    final t = tune!, dir = _dir!.path;
    final each = [for (var i = 0; i < t.parts.length; i++) '$dir/each$i.wav'];
    await _mix(t, each);
    var n = 0;
    for (final (i, p) in t.parts.indexed) {
      if (p.off) continue;
      await locker.save(
        type: AssetType.sample,
        name: '${t.name} - ${p.name}',
        bytes: await File(each[i]).readAsBytes(),
        extension: 'wav',
        tags: const [wavTag, partTag],
      );
      await File(each[i]).delete();
      n++;
    }
    return n;
  }

  /// Saves the tune itself: one file with its notes and its sounds in it.
  Future<AssetInfo> saveTune(AssetLocker locker) async {
    final f = _file!;
    final info = await locker.save(
      type: AssetType.preset,
      name: f.tune.name,
      bytes: utf8.encode(f.toText()),
      extension: 'json',
      tags: const [tuneTag],
    );
    if (identical(f, _file)) _first = f;
    notifyListeners();
    return info;
  }

  @override
  void notifyListeners() {
    if (!_gone) super.notifyListeners();
  }

  @override
  void dispose() {
    _gone = true;
    _soon?.cancel();
    speaker.removeListener(notifyListeners);
    speaker.dispose();
    final dir = _dir;
    if (dir != null) {
      // A render under way still writes into it.
      unawaited(
        (_working ?? Future<void>.value())
            .catchError((Object _) {})
            .then((_) => dir.delete(recursive: true))
            .then<void>(
              (_) {},
              onError: (Object e) => Breadcrumbs.note('tune files left: $e'),
            ),
      );
    }
    super.dispose();
  }
}
