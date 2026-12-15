// Finding characters for tool/portraits_test.dart; the portrait renderer
// itself (a face and a bust of a character in a mood) is the creator's
// (lib/src/portraits.dart).
import 'dart:convert';
import 'dart:io';

import 'package:character_kit/facet.dart';

export 'package:character_creator/src/portraits.dart';

/// Finds a character: a design JSON file, a Locker preset name, or one of
/// the origins (Juno, Kei, Bo). Returns the design and a file-safe name.
(CharacterDesign, String) findCharacter(String ref, {String? lockerDir}) {
  final file = File(ref);
  if (ref.isNotEmpty && file.existsSync()) {
    final d = CharacterDesign.fromJson(jsonDecode(file.readAsStringSync()));
    return (d, file.uri.pathSegments.last.split('.').first);
  }
  for (final d in facetBaseDesigns) {
    if (d.name.toLowerCase() == ref.toLowerCase()) return (d, d.name);
  }
  final root =
      lockerDir ??
      '${Platform.environment['USERPROFILE'] ?? Platform.environment['HOME']}'
          '/Documents/Asset Locker';
  final presets = Directory('$root/Presets');
  if (presets.existsSync()) {
    for (final f in presets.listSync().whereType<File>()) {
      if (!f.path.endsWith('.info.json')) continue;
      final info = jsonDecode(f.readAsStringSync());
      if (info is! Map ||
          info['name'].toString().toLowerCase() != ref.toLowerCase()) {
        continue;
      }
      final data = File(f.path.replaceFirst('.info.json', '.json'));
      if (!data.existsSync()) continue;
      try {
        final d = CharacterDesign.fromJson(jsonDecode(data.readAsStringSync()));
        return (d, info['name'].toString());
      } on FormatException {
        continue; // (a preset that is not a character)
      }
    }
  }
  throw ArgumentError('No character "$ref": not a file, an origin or a preset');
}
