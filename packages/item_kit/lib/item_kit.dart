/// Items for the Item Creator, built with engine3d. The first family is
/// potions and drinks: parametric containers (a fantasy flask to a gallon
/// jug), caps, liquids (clear to cola, glowing, fizzy, holding vape
/// smoke), floaties (Orbitz balls that drift, boba pearls that sink),
/// our own pixel-art labels, and exports for games (.glb plus a
/// `.item.json` sidecar). Then keys (swappable bows, collars, shafts,
/// bits, metals, key rings), coins (shapes, rims, stamped or printed POG
/// art) and gems (cuts, clarity, glow, settings), books, and cardboard
/// boxes (flaps, lids, mailers; open or shut, empty or packed), and
/// spiky balls (wobbling toys, sensory balls, bombs, grenades, sea mines,
/// mace heads), and orbs (marbles, beads, bouncy balls, gems, crystal
/// balls, glowing orbs; on a stand, in a jar or a bowl), and mushrooms
/// (mix and match: caps, undersides, stems, rings, patterns, drips, a net
/// veil, eyes, glow; puffballs, cups, shelf fans, coral and more; one to
/// five together).
library;

export 'src/book_pages.dart';
export 'src/carried.dart' show carriedThing;
export 'src/chest_tiles.g.dart' show chestTileData;
export 'src/containers.dart'
    show ContainerSpec, Mouth, containerSpecs, containerOf, bottleCaps;
export 'src/design.dart';
export 'src/glb_export.dart';
export 'src/item_json.dart';
export 'src/model.dart';
export 'src/mushroom_build.dart' show mushCapOutline, mushStemOutline;
export 'src/paint.dart'
    show
        CoverImage,
        CoverSide,
        MushSkin,
        bookTabColours,
        coverEmblemIds,
        coverPaletteSize,
        bookFontShows,
        paintCover;
export 'src/plain_ammo.dart' show AmmoFacts, ammoFacts;
export 'src/plain_bombs.dart' show BombFacts, bombFacts;
export 'src/plain_pickups.dart' show PickupFacts, pickupFacts;
export 'src/registry.dart';
