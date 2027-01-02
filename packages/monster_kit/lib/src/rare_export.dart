/// A monster's rare colours as small files beside its .glb: a picture a
/// look (and its glow pictures where they differ) and one JSON saying
/// which picture replaces which texture of the .glb, by name, and what
/// else of the file changes with the look (EXPORTS.md, Rare colours).
/// The .glb itself stays as it is.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:character_kit/facet.dart' show argbToPng;

import 'glb_export.dart';
import 'model.dart';
import 'rare.dart';
import 'rare_fit.dart';

/// The file's `kind` and `version`.
const monsterRareKind = 'monsterRare';
const monsterRareVersion = 1;

/// The name of the JSON beside `<stem>.glb`.
String monsterRareJsonName(String stem) => '$stem.rare.json';

/// The name of a look's picture for the .glb's texture [texture]
/// ('monster', 'monster_glow', 'monster_glow_map').
String monsterRarePictureName(String stem, String lookId, String texture) =>
    '$stem.rare_$lookId${texture.substring('monster'.length)}.png';

const _use =
    'Load the .glb as always. For a rare one, take a look from "looks" '
    '(the first is the one to use; the others are alternates) and, for '
    'each entry of its "textures", replace the image of the .glb texture '
    'of that name with the PNG (same size, same UVs). Where the look has '
    '"materials", set those materials (by name) as given: a texture there '
    'is named, not numbered, and one the .glb does not have ("adds") is '
    'the PNG under "textures" of that name. "effects" replaces '
    'extras.effects, "game" lays over extras.game, "design" is the look\'s '
    'own design for the Monster Creator. Nothing else differs: mesh, '
    'skeleton and moves are shared.';

Map<String, Object?> _json(Uint8List glb) {
  final bd = ByteData.sublistView(glb);
  final len = bd.getUint32(12, Endian.little);
  return (jsonDecode(utf8.decode(glb.sublist(20, 20 + len))) as Map)
      .cast<String, Object?>();
}

/// [glb]'s materials by name, each texture named instead of numbered.
Map<String, Object?> _materials(Map<String, Object?> glb) {
  final textures = (glb['textures'] as List?) ?? const [];
  Object? named(Object? v) {
    if (v is List) return [for (final e in v) named(e)];
    if (v is! Map) return v;
    return {
      for (final MapEntry(:key, :value) in v.entries)
        if (key == 'index' && value is int && value < textures.length)
          'texture': (textures[value] as Map)['name']
        else
          key as String: named(value),
    };
  }

  return {
    for (final m in (glb['materials'] as List?) ?? const [])
      if ((m as Map)['name'] case final String name) name: named(m),
  };
}

bool _same(Uint32List? a, Uint32List? b) {
  if (a == null || b == null) return a == b;
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// The rare files of [ordinary], whose .glb is `<stem>.glb`, by file
/// name: `<stem>.rare.json` and a PNG for each picture of each of
/// [looks] (a look and the monster built in it, the best first) that is
/// not the ordinary one's. Pure: run it with `runInBackground`.
///
/// Throws for a look that is not the same shape ([monsterRareFits]).
/// [glb] is [ordinary]'s own .glb where the caller has it already.
Map<String, Uint8List> monsterRareFiles(
  String stem,
  MonsterModel ordinary,
  List<(RareLook, MonsterModel)> looks, {
  Uint8List? glb,
}) {
  for (final (look, m) in looks) {
    if (!monsterRareFits(ordinary, m)) {
      throw ArgumentError(
        'rare look ${look.id} of ${ordinary.design.name}: not the same shape',
      );
    }
  }
  final files = <String, Uint8List>{};
  final own = _json(glb ?? exportMonsterGlb(ordinary));
  final ownMaterials = _materials(own);
  final ownExtras = (own['extras']! as Map).cast<String, Object?>();
  final ownNames = {
    for (final t in (own['textures'] as List?) ?? const [])
      if ((t as Map)['name'] case final String name) name,
  };
  final list = <Map<String, Object?>>[];
  for (final (look, m) in looks) {
    final textures = <String, String>{};
    void picture(String texture, Uint32List? px, Uint32List? was, int size) {
      if (px == null || _same(px, was)) return;
      final name = monsterRarePictureName(stem, look.id, texture);
      files[name] = argbToPng(px, size, size);
      textures[texture] = name;
    }

    picture('monster', m.page, ordinary.page, m.pageSize);
    picture('monster_glow', m.glowPage, ordinary.glowPage, m.glowPageSize);
    picture('monster_glow_map', m.glowMap, ordinary.glowMap, m.pageSize);

    final rare = _json(exportMonsterGlb(m));
    final extras = (rare['extras']! as Map).cast<String, Object?>();
    final materials = _materials(rare);
    final changed = {
      for (final MapEntry(:key, :value) in materials.entries)
        if (jsonEncode(value) != jsonEncode(ownMaterials[key])) key: value,
    };
    final game = (extras['game'] as Map?) ?? const {};
    final ownGame = (ownExtras['game'] as Map?) ?? const {};
    final gameChanged = {
      for (final MapEntry(:key, :value) in game.entries)
        if (jsonEncode(value) != jsonEncode(ownGame[key])) key: value,
    };
    final adds = [
      for (final t in textures.keys)
        if (!ownNames.contains(t)) t,
    ];
    final removes = [
      if (ordinary.glowMap != null && m.glowMap == null) 'monster_glow_map',
    ];
    list.add({
      'id': look.id,
      'label': look.label,
      'about': look.about,
      'colors': look.colors,
      'parts': look.parts,
      'textures': textures,
      // (Pictures the .glb has no texture for: the look's materials say
      // where they go. A game that draws its monsters unlit, as the file
      // is, may leave a glow map out: the page shows the glow already.)
      if (adds.isNotEmpty) 'adds': adds,
      if (removes.isNotEmpty) 'removes': removes,
      if (changed.isNotEmpty) 'materials': changed,
      if (jsonEncode(extras['effects']) != jsonEncode(ownExtras['effects']))
        'effects': extras['effects'] ?? const <Object>[],
      if (gameChanged.isNotEmpty) 'game': gameChanged,
      'design': m.design.toJson(),
    });
  }
  files[monsterRareJsonName(stem)] = utf8.encode(
    jsonEncode({
      'kind': monsterRareKind,
      'version': monsterRareVersion,
      'monster': ordinary.design.name,
      'type': ordinary.design.type,
      'glb': '$stem.glb',
      // (Of the .glb's own pictures; a rare one's are the same sizes.)
      'textureSizes': {
        'monster': [ordinary.pageSize, ordinary.pageSize],
        if (ordinary.glowPage != null)
          'monster_glow': [ordinary.glowPageSize, ordinary.glowPageSize],
        if (looks.any((l) => l.$2.glowMap != null) || ordinary.glowMap != null)
          'monster_glow_map': [ordinary.pageSize, ordinary.pageSize],
      },
      'use': _use,
      'looks': list,
    }),
  );
  return files;
}

/// [monsterRareFiles] for a ready-made monster and the looks [rareLooks]
/// has for it, each built by [build] (null: it has none).
Map<String, Uint8List>? monsterRareFilesOf(
  String stem,
  MonsterModel ordinary,
  MonsterModel Function(RareLook look) build, {
  Uint8List? glb,
}) {
  final looks = rareLooksOf(ordinary.design);
  if (looks.isEmpty) return null;
  return monsterRareFiles(stem, ordinary, [
    for (final l in looks) (l, build(l)),
  ], glb: glb);
}

/// [files] ([monsterRareFiles] of `<from>.glb`) for the same .glb under
/// another name, `<to>.glb`: the files' names and those the JSON says.
Map<String, Uint8List> monsterRareFilesAs(
  Map<String, Uint8List> files,
  String from,
  String to,
) {
  String named(String f) => '$to${f.substring(from.length)}';
  return {
    for (final MapEntry(:key, :value) in files.entries)
      if (key == monsterRareJsonName(from))
        named(key): utf8.encode(
          jsonEncode(
            (jsonDecode(utf8.decode(value)) as Map<String, Object?>)
              ..['glb'] = '$to.glb'
              ..['looks'] = [
                for (final l
                    in (jsonDecode(utf8.decode(value)) as Map)['looks'] as List)
                  {
                    ...l as Map<String, Object?>,
                    'textures': {
                      for (final t in (l['textures']! as Map).entries)
                        t.key: named(t.value as String),
                    },
                  },
              ],
          ),
        )
      else
        named(key): value,
  };
}
