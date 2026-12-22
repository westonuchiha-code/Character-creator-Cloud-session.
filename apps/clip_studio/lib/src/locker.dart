/// Finds Asset Locker things by name (as the Locker shows them) on disk:
/// Presets (Creator people) and Models (.glb files).
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;

class Locker {
  Locker([String? dir]) : dir = dir ?? defaultDir;

  final String dir;

  /// Documents/Asset Locker in the user's home.
  static String get defaultDir {
    final home =
        Platform.environment['USERPROFILE'] ??
        Platform.environment['HOME'] ??
        '.';
    return p.join(home, 'Documents', 'Asset Locker');
  }

  /// The file of the item in [folder] called [name] (its Locker name or
  /// id, any case), or null.
  String? _find(String folder, String name) {
    final d = Directory(p.join(dir, folder));
    if (!d.existsSync()) return null;
    final want = name.toLowerCase();
    for (final f in d.listSync().whereType<File>()) {
      if (!f.path.endsWith('.info.json')) continue;
      try {
        final j = jsonDecode(f.readAsStringSync());
        if (j is! Map) continue;
        final id = '${j['id']}', ext = '${j['extension'] ?? 'json'}';
        if (id.toLowerCase() == want || '${j['name']}'.toLowerCase() == want) {
          final file = p.join(d.path, '$id.$ext');
          if (File(file).existsSync()) return file;
        }
      } on FormatException {
        continue;
      }
    }
    return null;
  }

  String? preset(String name) => _find('Presets', name);
  String? model(String name) => _find('Models', name);
}

/// The JSON chunk of a .glb file (null if it isn't one).
Map<String, Object?>? glbJson(Uint8List b) {
  if (b.length < 20 || String.fromCharCodes(b.sublist(0, 4)) != 'glTF') {
    return null;
  }
  final d = ByteData.sublistView(b);
  final len = d.getUint32(12, Endian.little);
  try {
    final j = jsonDecode(utf8.decode(b.sublist(20, 20 + len)));
    return j is Map ? j.cast<String, Object?>() : null;
  } on FormatException {
    return null;
  }
}

/// What a .glb file on disk was exported as (its `extras.kind`:
/// 'character', 'car', 'room'...), reading only its JSON chunk; null if
/// it isn't a creator export.
String? glbKindAt(String path) {
  RandomAccessFile? f;
  try {
    f = File(path).openSync();
    final head = f.readSync(20);
    if (head.length < 20 ||
        String.fromCharCodes(head.sublist(0, 4)) != 'glTF') {
      return null;
    }
    final len = ByteData.sublistView(head).getUint32(12, Endian.little);
    final j = jsonDecode(utf8.decode(f.readSync(len)));
    final e = j is Map ? j['extras'] : null;
    return e is Map && e['kind'] is String ? e['kind'] as String : null;
  } on Object {
    return null;
  } finally {
    f?.closeSync();
  }
}

/// A Character Creator export's height in metres (its extras), or null.
double? glbHeight(Uint8List b) {
  final e = glbJson(b)?['extras'];
  return e is Map ? (e['height'] as num?)?.toDouble() : null;
}

/// A Character Creator export's character name, or null.
String? glbName(Uint8List b) {
  final e = glbJson(b)?['extras'];
  return e is Map && e['character'] is String ? e['character'] as String : null;
}
