import 'dart:convert';
import 'dart:io';

import 'package:character_kit/facet.dart' show glbDesign;
import 'package:path/path.dart' as p;

/// A .glb the Creator exported that still carries its design: what the
/// in-app "Load .glb file" list shows.
class GlbFile {
  const GlbFile(this.path, this.kind, this.modified, this.designBytes);
  final String path;

  /// The design's kind: character, ride, weapon or room.
  final String kind;
  final DateTime modified;

  /// The design's JSON, ready for loading.
  final List<int> designBytes;

  String get name => p.basenameWithoutExtension(path);
}

/// The .glb files under [folder] (its subfolders too, such as an
/// "equipment" set) that carry a design, newest first. Others are skipped.
Future<List<GlbFile>> scanGlbFiles(Directory folder) async {
  if (!await folder.exists()) return const [];
  final found = <GlbFile>[];
  await for (final e in folder.list(recursive: true, followLinks: false)) {
    if (e is! File || p.extension(e.path).toLowerCase() != '.glb') continue;
    try {
      final design = glbDesign(await e.readAsBytes());
      if (design == null) continue;
      final kind = design['kind'];
      found.add(
        GlbFile(
          e.path,
          kind is String ? kind : 'character',
          (await e.stat()).modified,
          utf8.encode(jsonEncode(design)),
        ),
      );
    } on Object {
      continue; // unreadable: not listed
    }
  }
  found.sort((a, b) => b.modified.compareTo(a.modified));
  return found;
}
