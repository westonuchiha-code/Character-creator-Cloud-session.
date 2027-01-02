/// Rare colours: for a ready-made monster, one or more whole other looks
/// of it (colours, and finishes that are only painted: bone, glass,
/// cracked porcelain), the same shape corner for corner, so a game keeps
/// one model and swaps its pictures ([monsterRareFiles]).
library;

import 'design.dart';
import 'registry.dart';
import 'rare/cat.dart';
import 'rare/dog.dart';
import 'rare/fairy.dart';
import 'rare/mushroom.dart';
import 'rare/rat.dart';
import 'rare/scorpion_crab.dart';
import 'rare/slime.dart';
import 'rare/spider.dart';

/// One rare look of a monster: [colors] by channel id and [parts] by slot
/// id laid over its design (only slots that paint: the shape must stay).
class RareLook {
  const RareLook(
    this.id,
    this.label, {
    this.colors = const {},
    this.parts = const {},
    this.about = '',
  });

  /// In file names and for a game: 'obsidian'.
  final String id;

  /// For a person: 'Obsidian'.
  final String label;
  final Map<String, int> colors;
  final Map<String, String> parts;

  /// What it is, in a line (for the creator's list and the export).
  final String about;

  /// [d] in this look (its name stays: it is the same monster).
  MonsterDesign applyTo(MonsterDesign d) => MonsterKit.repair(
    d.copyWith(colors: {...d.colors, ...colors}, parts: {...d.parts, ...parts}),
  );

  MonsterColorway get colorway => MonsterColorway(label, colors, parts: parts);
}

/// Every ready-made monster's rare looks by its name ('Fire Cat'), the
/// best first.
const Map<String, List<RareLook>> rareLooks = {
  ...catRares,
  ...dogRares,
  ...scorpionCrabRares,
  ...spiderRares,
  ...ratRares,
  ...mushroomRares,
  ...slimeRares,
  ...fairyRares,
};

/// The rare looks of the monster named as [d] is (none: empty).
List<RareLook> rareLooksOf(MonsterDesign d) => rareLooks[d.name] ?? const [];

/// The ready-made monster called [name], of any kind (null: none).
MonsterDesign? monsterPreset(String name) {
  for (final t in MonsterKit.types.values) {
    for (final p in t.presets) {
      if (p.name == name) return p;
    }
  }
  return null;
}
