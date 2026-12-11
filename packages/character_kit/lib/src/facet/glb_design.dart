// Reading a design back out of an exported .glb: characters, rides,
// rooms, weapons and shields all carry their whole design in the file's
// extras (`design`), so the .glb alone can be loaded back into the
// Creator.
import 'dart:convert';
import 'dart:typed_data';

/// The glTF JSON of a .glb's [bytes] (null: not a glTF 2 binary).
Map<String, Object?>? glbJson(Uint8List bytes) {
  if (bytes.length < 20) return null;
  final bd = ByteData.sublistView(bytes);
  if (bd.getUint32(0, Endian.little) != 0x46546C67) return null; // 'glTF'
  if (bd.getUint32(4, Endian.little) != 2) return null;
  final len = bd.getUint32(12, Endian.little);
  if (bd.getUint32(16, Endian.little) != 0x4E4F534A) return null; // 'JSON'
  if (20 + len > bytes.length) return null;
  try {
    final j = jsonDecode(utf8.decode(bytes.sublist(20, 20 + len)));
    return j is Map<String, Object?> ? j : null;
  } on FormatException {
    return null;
  }
}

/// The design JSON a .glb was exported from (its extras' `design`; for a
/// character the same JSON as its `<name>.character.json`), or null when
/// [bytes] is no glTF 2 binary or carries no design.
/// (`CharacterDesign.fromJson` turns a character's into its design.)
Map<String, Object?>? glbDesign(Uint8List bytes) {
  final extras = glbJson(bytes)?['extras'];
  if (extras is! Map) return null;
  final d = extras['design'];
  return d is Map ? Map<String, Object?>.from(d) : null;
}

/// What a character .glb's clips sidecar is called: `<name>.clips.json`
/// next to `<name>.glb` (EXPORTS.md).
const clipsSidecarSuffix = '.clips.json';

/// The clips sidecar of a character .glb's [bytes]: what each clip is
/// (`loop`, `duration`, `group`, `role`, `weaponClass`, `loadout`...: its
/// `extras.clips` entry, with its `name`), in the file's order, and the
/// file's `clipSet`, for engines that drop glTF extras (Godot imports
/// every clip as non-looping). Null when [bytes] has no clips.
Map<String, Object?>? glbClipsSidecar(Uint8List bytes) {
  final json = glbJson(bytes);
  final extras = json?['extras'];
  if (extras is! Map) return null;
  final clips = extras['clips'];
  if (clips is! Map || clips.isEmpty) return null;
  final order = [
    for (final a in (json!['animations'] as List?) ?? const [])
      if (a is Map && a['name'] is String) a['name'] as String,
  ];
  final names = [
    ...order.where(clips.containsKey),
    ...clips.keys.whereType<String>().where((n) => !order.contains(n)),
  ];
  return {
    'kind': 'clips',
    'version': 1,
    'character': extras['character'],
    'fps': extras['animationFps'],
    'clipSet': ?extras['clipSet'],
    'clips': [
      for (final n in names)
        {'name': n, ...(clips[n] as Map).cast<String, Object?>()},
    ],
  };
}

/// [glbClipsSidecar] as the bytes of its file (indented JSON), or null.
Uint8List? glbClipsSidecarBytes(Uint8List bytes) {
  final s = glbClipsSidecar(bytes);
  return s == null
      ? null
      : utf8.encode(const JsonEncoder.withIndent('  ').convert(s));
}
