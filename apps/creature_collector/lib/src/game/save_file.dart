/// The one save, on the device.
library;

import 'dart:convert';

import 'package:app_shell/app_shell.dart' show AppStorage;

import '../world/saved.dart';

class SaveFile {
  SaveFile(this.storage);
  final AppStorage storage;
  static const name = 'save.json';

  /// Writes a new file beside it, then swaps them (the last save stays as
  /// `.bak`). False: it could not be written, and the save is as it was.
  Future<bool> write(Json game) async {
    try {
      await storage.writeJson(name, game);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// The newest that can be read (null: none); `broken`: there is one, but
  /// none can be.
  Future<({Saved? saved, bool broken})> read(Iterable<String> places) async {
    var found = false;
    // (Last, one written whole but never swapped in.)
    for (final n in const [name, '$name.bak', '$name.tmp']) {
      try {
        final f = storage.file(n);
        if (!await f.exists()) continue;
        found = true;
        final all = jsonDecode(await f.readAsString());
        return (saved: Saved.of(all, places), broken: false);
      } catch (_) {
        // The next one.
      }
    }
    return (saved: null, broken: found);
  }
}
