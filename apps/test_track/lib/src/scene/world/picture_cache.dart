/// A world's pictures, shared by every tile that draws with them: each
/// file is read and decoded once however many tiles hold it, counted,
/// and let go (through engine3d's `releaseImage`, never disposed while
/// the graphics card may still read it) when the last holder drops it.
library;

import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';

class _Picture {
  _Picture(this.image);
  final Future<ui.Image> image;
  int holders = 0;
  bool here = false;
}

class PictureCache {
  /// [read] reads files' bytes off the UI thread, all in one go.
  PictureCache(this.read);
  final Future<List<Uint8List>> Function(List<String> files) read;
  final _held = <String, _Picture>{};

  /// How often each file was read and decoded, ever, and how many
  /// pictures were let go.
  final Map<String, int> loads = {};
  int released = 0;

  /// The pictures in memory now, and how many holders they have in all.
  int get live => _held.length;
  int get holders => _held.values.fold(0, (n, p) => n + p.holders);
  Iterable<String> get files => _held.keys;
  int holdersOf(String file) => _held[file]?.holders ?? 0;

  /// The pictures of [files] (names from the map file's folder), each
  /// held once more: give every one back with [letGo]. Those not in
  /// memory are read in one background job.
  Future<Map<String, ui.Image>> hold(Iterable<String> files) async {
    final names = files.toSet().toList();
    final missing = [
      for (final f in names)
        if (!_held.containsKey(f)) f,
    ];
    if (missing.isNotEmpty) {
      final read = this.read(missing);
      for (final (i, f) in missing.indexed) {
        loads[f] = (loads[f] ?? 0) + 1;
        final p = _Picture(read.then((bytes) => imageFromBytes(bytes[i])));
        _held[f] = p;
        // (Dropped by everyone before it arrived: let go on arrival.)
        unawaited(
          p.image.then((image) {
            p.here = true;
            if (p.holders == 0) _release(f, p, image);
          }, onError: (Object _) => _held.remove(f)),
        );
      }
    }
    for (final f in names) {
      _held[f]!.holders++;
    }
    final out = <String, ui.Image>{};
    try {
      for (final f in names) {
        out[f] = await _held[f]!.image;
      }
    } on Object {
      letGo(names);
      rethrow;
    }
    return out;
  }

  /// Gives back what [hold] gave.
  void letGo(Iterable<String> files) {
    for (final f in files.toSet()) {
      final p = _held[f];
      if (p == null) continue;
      p.holders--;
      if (p.holders <= 0 && p.here) {
        unawaited(p.image.then((image) => _release(f, p, image)));
      }
    }
  }

  void _release(String file, _Picture p, ui.Image image) {
    // (Held again meanwhile: it stays.)
    if (p.holders > 0 || !identical(_held[file], p)) return;
    _held.remove(file);
    released++;
    releaseImage(image);
  }

  /// Lets everything go (the world is left).
  void dispose() {
    for (final e in _held.entries.toList()) {
      e.value.holders = 0;
      unawaited(
        e.value.image.then(
          (image) => _release(e.key, e.value, image),
          onError: (Object _) {},
        ),
      );
    }
  }
}
