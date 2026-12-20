// Colour variants of a character (master list step 5): the same person
// in other colours, for a game's enemy and NPC variants, all in one file
// (gltf_export.dart's colourVariants: KHR_materials_variants).
import 'design.dart';

/// The colours a colour variant keeps: who the person is (skin, eyes,
/// blush, line), not what they wear.
const colourVariantKeeps = {'skin', 'skinShade', 'eye', 'blush', 'line'};

/// [d] in other colours ([seed]: the same seed, the same colours): every
/// colour but [colourVariantKeeps] taken from a random design, so its
/// clothes, hair and jewellery change and the person stays. Its name is
/// [name] (or [d]'s). None of [d]'s other colours stay: the shades it
/// sets (a top's shade, the hair's) and a part's own colours would not
/// go with the new ones; what the random design leaves out is worked out
/// from its colours, as for any design.
CharacterDesign colourVariantOf(CharacterDesign d, int seed, {String? name}) {
  final other = CharacterDesign.random(seed);
  final colors = {
    for (final e in other.colors.entries)
      if (!colourVariantKeeps.contains(e.key)) e.key: e.value,
    for (final e in d.colors.entries)
      if (colourVariantKeeps.contains(e.key)) e.key: e.value,
  };
  return d.copyWith(name: name ?? d.name, colors: colors);
}
