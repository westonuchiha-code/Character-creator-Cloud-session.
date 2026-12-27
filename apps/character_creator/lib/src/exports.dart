import 'dart:async';
import 'dart:io';

import 'package:app_shell/app_shell.dart';
import 'package:character_kit/facet.dart' show FacetLook, WeaponDesign;
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'render.dart' show gearGlbJob;

/// Files exported with a controller in hand. A computer's save dialog is
/// the system's own and a controller can't drive it, so there the file
/// goes straight into Documents/Character Creator (named after the
/// character; a number added rather than writing over another). With a
/// mouse or keyboard the dialog asks as before; a phone shares it (the
/// share sheet takes the Retroid's d-pad).
abstract final class Exports {
  static const folderName = 'Character Creator';

  /// Where the files go in tests (instead of Documents).
  @visibleForTesting
  static Directory? folderOverride;

  /// Whether exports skip the save dialog when [pad] (tests: forced).
  @visibleForTesting
  static bool? directOverride;

  static bool direct(bool pad) =>
      directOverride ??
      (pad && (Platform.isWindows || Platform.isLinux || Platform.isMacOS));

  static Future<Directory> folder() async {
    if (folderOverride case final d?) return d;
    final docs = await getApplicationDocumentsDirectory();
    return Directory(p.join(docs.path, folderName));
  }

  /// [name] cleaned up to be a file name ([fallback] if nothing is left).
  static String fileName(String name, String fallback) {
    final f = name.replaceAll(RegExp(r'[^A-Za-z0-9 _-]'), '').trim();
    return f.isEmpty ? fallback : f;
  }

  /// Exports [bytes] as [fileName] ([companions]: files that go with it,
  /// by the suffix that replaces its extension); the message to show
  /// (null: cancelled).
  static Future<String?> save(
    Exporter exporter,
    String fileName,
    Uint8List bytes, {
    required bool pad,
    String? mimeType,
    Map<String, Uint8List> companions = const {},
  }) async {
    if (!direct(pad)) {
      return _told(
        fileName,
        () => exporter.exportFile(
          fileName,
          bytes,
          mimeType: mimeType,
          companions: companions,
        ),
      );
    }
    return _inTurn(
      () => _told(fileName, () async {
        final dir = await folder();
        await dir.create(recursive: true);
        final base = p.basenameWithoutExtension(fileName);
        final ext = p.extension(fileName);
        // (A name free for it and for the files that go with it.)
        Future<bool> taken(String stem) async {
          for (final e in [ext, ...companions.keys]) {
            if (await File(p.join(dir.path, '$stem$e')).exists()) return true;
          }
          return false;
        }

        var stem = base;
        for (var n = 2; await taken(stem); n++) {
          stem = '$base $n';
        }
        await _write(dir, stem, {ext: bytes, ...companions});
        return 'Saved $stem$ext in Documents/$folderName';
      }),
    );
  }

  static Future<void>? _last;

  /// Runs [job] after the exports before it: each finds its own free name.
  static Future<T> _inTurn<T>(Future<T> Function() job) async {
    final before = _last;
    final done = Completer<void>();
    _last = done.future;
    try {
      await before;
      return await job();
    } finally {
      if (identical(_last, done.future)) _last = null;
      done.complete();
    }
  }

  /// [job], or what to tell when the file cannot be written (a full disk,
  /// a folder that is not allowed, a file open elsewhere).
  static Future<String?> _told(
    String fileName,
    Future<String?> Function() job,
  ) async {
    try {
      return await job();
    } on FileSystemException catch (e) {
      final why = e.osError?.message ?? e.message;
      return 'Could not save $fileName${why.isEmpty ? '' : ': $why'}';
    }
  }

  /// Writes [files] (by what follows [stem] in their names) in [dir], each
  /// whole or not at all.
  static Future<void> _write(
    Directory dir,
    String stem,
    Map<String, Uint8List> files,
  ) async {
    for (final e in files.entries) {
      final path = p.join(dir.path, '$stem${e.key}');
      final tmp = File('$path.part');
      try {
        await tmp.writeAsBytes(e.value, flush: true);
        await tmp.rename(path);
      } on FileSystemException {
        if (await tmp.exists()) await tmp.delete();
        rethrow;
      }
    }
  }

  /// Exports [fileName] with the files that go with it ([companions],
  /// by the suffix that replaces its extension) as one set: with a
  /// controller, into a folder of their own ([folderLabel], a number
  /// added rather than writing into another); else as [save] does.
  static Future<String?> saveSet(
    Exporter exporter,
    String fileName,
    Uint8List bytes, {
    required bool pad,
    required String folderLabel,
    String? mimeType,
    Map<String, Uint8List> companions = const {},
  }) async {
    if (!direct(pad)) {
      return save(
        exporter,
        fileName,
        bytes,
        pad: pad,
        mimeType: mimeType,
        companions: companions,
      );
    }
    return _inTurn(
      () => _told(fileName, () async {
        final root = await folder();
        var dir = Directory(p.join(root.path, folderLabel));
        for (var n = 2; await dir.exists(); n++) {
          dir = Directory(p.join(root.path, '$folderLabel $n'));
        }
        await dir.create(recursive: true);
        await _write(dir, p.basenameWithoutExtension(fileName), {
          p.extension(fileName): bytes,
          ...companions,
        });
        return 'Saved ${1 + companions.length} files in '
            'Documents/$folderName/${p.basename(dir.path)}';
      }),
    );
  }

  /// Exports weapon or shield [d] as its own .glb (EXPORTS.md: its `grip`
  /// goes on a character's `grip_R`, a shield's `strap` on `shield_L`),
  /// also kept in the Locker's 3D models; the message to show (null:
  /// cancelled).
  static Future<String?> saveGear(
    ShellServices services,
    WeaponDesign d, {
    required bool pad,
    required FacetLook look,
    Uint8List? thumbnail,
  }) async {
    final glb = await runInBackground(gearGlbJob, (d.toJson(), look.index));
    if (glb == null) return 'Could not export ${d.label}';
    final msg = await save(
      services.exporter,
      '${fileName(d.label, 'weapon')}.glb',
      glb,
      pad: pad,
      mimeType: 'model/gltf-binary',
    );
    final locker = services.locker;
    if (locker.ready) {
      await locker.save(
        type: AssetType.model,
        name: d.label,
        bytes: glb,
        extension: 'glb',
        tags: ['weapon', d.type, 'character creator'],
        thumbnail: thumbnail,
      );
    }
    return msg;
  }
}
