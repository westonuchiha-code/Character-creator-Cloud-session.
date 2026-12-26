import 'dart:convert';
import 'dart:io';

import 'package:character_kit/facet.dart'
    show CharacterDesign, WeaponDesign, glbDesign;
import 'package:path/path.dart' as p;
import 'package:ride_kit/ride_kit.dart' show ItemDesign;
import 'package:room_kit/room_kit.dart' show RoomDesign;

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
/// "equipment" set) that carry a design it can load, newest first. Others
/// (a car, a garment of an equip set) are skipped.
Future<List<GlbFile>> scanGlbFiles(Directory folder) async {
  if (!await folder.exists()) return const [];
  final found = <GlbFile>[];
  await for (final e in folder.list(recursive: true, followLinks: false)) {
    if (e is! File || p.extension(e.path).toLowerCase() != '.glb') continue;
    try {
      final design = glbDesign(await e.readAsBytes());
      if (design == null) continue;
      final kind = design['kind'];
      if (!_loads(kind, design)) continue;
      found.add(
        GlbFile(
          e.path,
          kind! as String,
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

bool _loads(Object? kind, Map<String, Object?> design) => switch (kind) {
  CharacterDesign.kind => _isCharacter(design),
  ItemDesign.kind || WeaponDesign.kind || RoomDesign.kind => true,
  _ => false,
};

/// Whether [design] is a base-set character (not another model's, such as
/// a realistic one).
bool _isCharacter(Map<String, Object?> design) {
  try {
    CharacterDesign.fromJson(design);
    return true;
  } on Object {
    return false;
  }
}
