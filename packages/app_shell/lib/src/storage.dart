import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;

/// Crash-safe file storage in one directory.
///
/// Writes go to a temporary file that is then renamed over the target, and
/// the previous version is kept as `<name>.bak`. If the main file is missing
/// or unreadable, reads fall back to the backup. A crash mid-write can never
/// leave a half-written save.
class AppStorage {
  AppStorage(this.directory);

  final Directory directory;

  File file(String name) => File(p.join(directory.path, name));

  /// What is being written or deleted, by path: two changes to one file
  /// at once would share its temporary file, so they take turns.
  static final _busy = <String, Future<void>>{};

  Future<void> _inTurn(String name, Future<void> Function() change) {
    final path = file(name).path;
    final before = _busy[path];
    final run = before == null
        ? change()
        : before.then((_) => change(), onError: (_) => change());
    _busy[path] = run;
    void done() {
      if (identical(_busy[path], run)) _busy.remove(path);
    }

    run.then((_) => done(), onError: (_) => done());
    return run;
  }

  Future<void> writeBytes(String name, List<int> bytes) =>
      _inTurn(name, () => _write(name, bytes));

  Future<void> _write(String name, List<int> bytes) async {
    await directory.create(recursive: true);
    final target = file(name);
    final tmp = File('${target.path}.tmp');
    await tmp.writeAsBytes(bytes, flush: true);
    if (await target.exists()) {
      await target.copy('${target.path}.bak');
    }
    await tmp.rename(target.path);
  }

  /// Returns the file's bytes, the backup's if the file is missing, or null.
  Future<Uint8List?> readBytes(String name) async {
    for (final f in [file(name), File('${file(name).path}.bak')]) {
      if (await f.exists()) {
        try {
          return await f.readAsBytes();
        } catch (_) {
          // Try the next copy.
        }
      }
    }
    return null;
  }

  Future<void> writeJson(String name, Object? json) =>
      writeBytes(name, utf8.encode(jsonEncode(json)));

  /// Reads JSON, falling back to the backup if the main copy is corrupt.
  Future<Object?> readJson(String name) async {
    for (final f in [file(name), File('${file(name).path}.bak')]) {
      if (!await f.exists()) continue;
      try {
        return jsonDecode(await f.readAsString());
      } catch (_) {
        // Corrupt: try the backup.
      }
    }
    return null;
  }

  Future<void> delete(String name) => _inTurn(name, () async {
    for (final f in [file(name), File('${file(name).path}.bak')]) {
      if (await f.exists()) await f.delete();
    }
  });

  Future<bool> exists(String name) => file(name).exists();
}
