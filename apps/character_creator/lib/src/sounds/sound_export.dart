// Exporting from the Sound effects page: the library's own exporter
// (sfx_kit's exportSound, libraryManifest) run in the background a few
// sounds at a time, its files written where the page's exports go. The
// data file names every sound in the folder: one exported later is added
// to it, and what was there before stays in it.
import 'dart:convert';
import 'dart:io' show Platform;
import 'dart:math' as math;

import 'package:app_shell/app_shell.dart';
import 'package:flutter/foundation.dart';
import 'package:sfx_kit/sfx_kit.dart' as kit;

import '../exports.dart';
import '../game_pack/game_pack_page.dart' show PackPlace;

/// The folder the sounds go in.
const soundsFolder = 'Sound effects';

/// How a sound's knobs are turned (1: as made).
typedef SoundKnobs = ({double pitch, double size, double length});

const SoundKnobs plainKnobs = (pitch: 1, size: 1, length: 1);

/// Windows/Linux: Documents/Character Creator; Android: the Locker's
/// folder (connected first if need be; null: it was not), as the Fonts
/// page: the app's own Documents can't be reached by a game there.
Future<PackPlace?> defaultSoundsPlace(AssetLocker locker) async {
  if (Platform.isAndroid) {
    if (!locker.ready && !await locker.connect()) return null;
    return (fs: locker.fs, parent: '', shown: AssetLocker.folderName);
  }
  return (
    fs: IoLockerFs(await Exports.folder()),
    parent: '',
    shown: 'Documents/${Exports.folderName}',
  );
}

/// Where exports go, to say before there is one.
String get soundsShown =>
    '${Platform.isAndroid ? AssetLocker.folderName : 'Documents/${Exports.folderName}'}'
    '/$soundsFolder';

/// One take as a WAV file to listen to: the very file an export writes.
Uint8List soundPreviewJob((String name, int take, SoundKnobs knobs) a) {
  final s = kit.sfxByName(a.$1)!;
  final r = kit.render(
    s,
    variation: a.$2,
    pitch: a.$3.pitch,
    size: a.$3.size,
    length: a.$3.length,
  );
  return kit.encodeWav(r.channels, loop: s.loop);
}

/// Some sounds rendered for export: each one's files by path, and its
/// entry in the data file.
typedef SoundBatch =
    List<({Map<String, Uint8List> files, Map<String, Object?> entry})>;

SoundBatch soundBatchJob((List<String> names, SoundKnobs knobs) a) => [
  for (final n in a.$1)
    kit.exportSound(
      kit.sfxByName(n)!,
      pitch: a.$2.pitch,
      size: a.$2.size,
      length: a.$2.length,
    ),
];

/// The data files for [now], with the sounds [before] (the `sfx.json`
/// already in the folder, or null) that are still [there] by file path.
Map<String, Uint8List> soundDataJob(
  (List<Map<String, Object?>> now, Uint8List? before, Set<String> there) a,
) {
  final (now, before, there) = a;
  final all = <String, Map<String, Object?>>{};
  if (before != null) {
    try {
      final old = (jsonDecode(utf8.decode(before)) as Map)['sounds'] as List;
      for (final s in old.cast<Map<String, Object?>>()) {
        final files = [
          for (final v in s['variations']! as List) (v as Map)['file'],
        ];
        if (files.every(there.contains)) all[s['name']! as String] = s;
      }
    } catch (_) {
      // (Not one of ours, or cut short: written anew.)
    }
  }
  for (final s in now) {
    all[s['name']! as String] = s;
  }
  // In the library's order, a changed sound after its plain one.
  final order = {for (final (i, s) in kit.allSfx.indexed) s.name: i};
  int at(Map<String, Object?> s) => order[s['of'] ?? s['name']] ?? order.length;
  final list = all.values.toList()
    ..sort((a, b) {
      final d = at(a) - at(b);
      return d != 0
          ? d
          : (a['name']! as String).compareTo(b['name']! as String);
    });
  return {
    for (final f in kit.libraryDataFiles(kit.libraryManifest(list)).entries)
      f.key: utf8.encode(f.value),
  };
}

/// Writes one sound's takes: all of them, or (a full disk) none.
Future<void> _writeSound(
  LockerFs fs,
  String dir,
  Map<String, Uint8List> files,
) async {
  final written = <String>[];
  try {
    for (final f in files.entries) {
      written.add('$dir/${f.key}');
      await fs.write(written.last, f.value);
    }
  } catch (_) {
    for (final path in written) {
      try {
        await fs.delete(path);
      } catch (_) {}
    }
    rethrow;
  }
}

/// How many sounds one background job renders.
const _batch = 12;

/// Renders [list] and writes it into [place]'s `Sound effects` folder:
/// `<group>/<name>_NN.wav`, `sfx.json` and `creator_sounds.json`; how many
/// WAV files. [onProgress]: sounds done, of how many. If it fails part of
/// the way (a full disk), what was written stays, and is in the data file.
Future<int> exportSounds(
  PackPlace place,
  List<kit.Sfx> list, {
  SoundKnobs knobs = plainKnobs,
  void Function(int done, int of)? onProgress,
}) async {
  final dir = place.parent.isEmpty
      ? soundsFolder
      : '${place.parent}/$soundsFolder';
  final entries = <Map<String, Object?>>[];
  var next = 0, files = 0;
  (Object, StackTrace)? failed;
  // (Files are written by one job at a time: two could both make the same
  // new folder, which Android then has twice.)
  Future<void> writing = Future.value();

  Future<void> lane() async {
    while (next < list.length && failed == null) {
      final names = [for (final s in list.skip(next).take(_batch)) s.name];
      next += names.length;
      try {
        final made = await runInBackground(soundBatchJob, (names, knobs));
        final mine = writing.then((_) async {
          for (final m in made) {
            if (failed != null) return;
            await _writeSound(place.fs, dir, m.files);
            files += m.files.length;
            entries.add(m.entry);
            onProgress?.call(entries.length, list.length);
          }
        });
        writing = mine.catchError((_) {});
        await mine;
      } catch (e, st) {
        failed ??= (e, st);
      }
    }
  }

  final lanes = Platform.numberOfProcessors >= 4 ? 2 : 1;
  await Future.wait([for (var i = 0; i < lanes; i++) lane()]);
  if (entries.isNotEmpty) {
    try {
      final before = await place.fs.read('$dir/sfx.json');
      final there = <String>{
        if (before != null)
          for (final g in kit.groupAbout.keys)
            for (final f in await place.fs.list('$dir/$g')) '$g/${f.name}',
      };
      final data = await runInBackground(soundDataJob, (
        entries,
        before,
        there,
      ));
      for (final f in data.entries) {
        await place.fs.write('$dir/${f.key}', f.value);
      }
    } catch (e, st) {
      failed ??= (e, st);
    }
  }
  if (failed case (final e, final st)) Error.throwWithStackTrace(e, st);
  return files;
}

/// The export going on. It goes on when the page is closed, and the page
/// opened again shows it; one at a time.
class SoundExports extends ChangeNotifier {
  SoundExports._();
  static final instance = SoundExports._();

  bool busy = false;

  /// How far it is (0..1).
  double progress = 0;
  String message = '';

  /// Exports [list] into [place] (null: there was nowhere to write).
  Future<void> run(
    Future<PackPlace?> Function() place,
    List<kit.Sfx> list,
    String what, {
    SoundKnobs knobs = plainKnobs,
  }) async {
    if (busy) return;
    busy = true;
    progress = 0;
    message = 'Exporting $what...';
    notifyListeners();
    try {
      final to = await place();
      if (to == null) {
        message = 'Sound effects need the Asset Locker';
        return;
      }
      final n = await exportSounds(
        to,
        list,
        knobs: knobs,
        onProgress: (done, of) {
          progress = done / math.max(1, of);
          if (of > 1) message = 'Exporting $what: $done of $of sounds';
          notifyListeners();
        },
      );
      message =
          'Saved $what ($n ${n == 1 ? 'file' : 'files'}) in '
          '${to.shown}/$soundsFolder';
    } catch (e) {
      message = 'Could not export: $e';
    } finally {
      busy = false;
      notifyListeners();
    }
  }
}
