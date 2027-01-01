# Everything the creators can make

**A game never draws or models an asset of its own.** Every character,
hat, coin, item, prop, room, building, car, monster, effect, menu piece,
sound and font comes from a creator. If something is not in this list, or
you are not sure, ask the main session: it adds the thing to a creator,
and every game can use it. Whoever makes any part of a game reads this
page first.

## How to use it

1. Search the folder `catalogue/` for a plain word: coin, hat, broom,
   cauldron, lamp, jump, explosion.
   `grep -rin "wizard" apps/character_creator/catalogue/`
   Nothing found: try another word for it (bin / trash can, lorry /
   truck), then look through the headings of the list it belongs in
   (`grep -n "^##" apps/character_creator/catalogue/rooms.md`).
2. A line is the thing's name, then its `id` in code, then what it comes
   in (colourways, states, sizes). A thing with no id goes by its name.
   Behind a row's name, in brackets, is where the choice is kept in the
   design's JSON (`accessories.head`); [with X] means the row is there
   once X is chosen.
3. Find the kind of thing in the table below: which creator, which part
   of EXPORTS.md says what its files hold, and the function that writes
   them. The functions are the app's own, so a script that calls them runs
   under `flutter test`; `tool/test_drive/export_pack_test.dart` is one
   that makes a whole game's folder.

**Ready-made people exist: use them.** Start > Origins in
[characters.md](catalogue/characters.md) has the Origins and the Cast,
each a whole dressed character. The owner asks for these to be used in
the games.

Most things also take colours of your own, so the colourways listed are
where to start, not all there is.

## Which creator, which file, what writes it

| To get | Creator | List | In EXPORTS.md | Written by |
|---|---|---|---|---|
| a person, dressed, with moves | Character Creator | [characters.md](catalogue/characters.md) | Character: `<name>.glb`; Portraits | `facetGlbJob` (render.dart), `facetGlbAllMovesJob` (render.dart) |
| clothes, hats and gear to change in a game | Character Creator | [characters.md](catalogue/characters.md) | Equip set: `<name> equip/equip.json` | `writeEquipSet` (game_pack/equip_set.dart) |
| a low-poly person of the early 2000s | Character Creator (non-anime) | [characters_non_anime.md](catalogue/characters_non_anime.md) | Character (non-anime): `<name>.glb` + `<name>.clips.json` | `realisticGlbJob` (realistic/realistic_jobs.dart), `realisticExportJob` (realistic/realistic_jobs.dart) |
| arms with a gun, seen through the player's eyes | Character Creator (non-anime) | [characters_non_anime.md](catalogue/characters_non_anime.md) | First person | `realisticFirstPersonJob` (first_person.dart) |
| a move or a pose | Character Creators, Moves page | [moves.md](catalogue/moves.md) | Animations; Props: `<name> - prop - <id>.glb` | `facetGlbAllMovesJob` (render.dart), `facetPropsJob` (render.dart) |
| a sword, shield, gun, vape wand, brush or stick | Weapon Creator | [weapons.md](catalogue/weapons.md) | Weapon / shield: `<name>.glb`; Gun: `<name>.glb`, `extras.gun`; Paintbrush: `<name>.glb`, `extras.brush` | `gearGlbJob` (render.dart) |
| a coin, key, gem, potion, chest, food, ammo, any item | Item Creator | [items.md](catalogue/items.md) | Items: potions: `<name>.glb` + `<name>.item.json`; Items: keys, coins, gems: `<name>.glb` + `<name>.item.json`; Items: chests: `<name>.glb` + `<name>.item.json`; Items: plain items: `<name>.glb` + `<name>.item.json`; Items: books, boxes, spike balls and bombs, orbs, mushrooms, desk toys: `<name>.glb` + `<name>.item.json` | `itemGlbJob` (items/item_render.dart), `itemSidecarJob` (items/item_render.dart) |
| a room, a street, land, a race track, a building, furniture | Room Creator | [rooms.md](catalogue/rooms.md) | Room: `<name>.glb`; Room: `<name>.room.json` | `roomGlbJob` (rooms/room_controller.dart), `roomTimesJob` (rooms/room_controller.dart) |
| a dungeon or a place of many rooms | Room Creator | [rooms.md](catalogue/rooms.md) | Dungeons: `<name>.building.json` + `<key>.room.json`; Whole places: `<place>/<name>.building.json` + every room's files | `writePlace` (game_pack/place_export.dart) |
| an outdoor world too big for one file | Room Creator | [rooms.md](catalogue/rooms.md) | Big worlds: `<name>.world.json` + `tiles/` + `pictures/` | `exportRoomWorld` (packages/room_kit/lib/src/world_export.dart) |
| a monster with its moves | Monster Creator | [monsters.md](catalogue/monsters.md) | Monsters: `<name>.glb` | `monsterGlbJob` (monsters/monster_render.dart), `monsterGlbVariantsJob` (monsters/monster_render.dart) |
| a road car | Car Creator | [cars.md](catalogue/cars.md) | Cars: `<name>.glb` | `carGlbJob` (cars/car_render.dart), `carGlbDamageJob` (cars/car_render.dart), `carGlbActsJob` (cars/car_render.dart) |
| a kart, toy car, monster truck or boat | Vehicle Creator | [vehicles.md](catalogue/vehicles.md) | Vehicles: `<name>.glb` + `<name>.vehicle.json` | `vehicleGlbJob` (vehicles/vehicle_render.dart), `vehicleSidecarJob` (vehicles/vehicle_render.dart) |
| a board to ride | Ride Creator | [rides.md](catalogue/rides.md) | Ride: `<name>.glb` | `rideGlbJob` (rides/ride_render.dart) |
| a hit, spell, smoke, fire or emote | Effects | [effects.md](catalogue/effects.md) | Effects: `<name>.png` + `<name>.vfx.json` | `packEffectJob` (game_pack/pack_extras.dart) |
| an energy ball or beam | Effects | [effects.md](catalogue/effects.md) | Energy attacks | `energyFilesJob` (effects_page.dart) |
| blood, paint, mud, footprints, tyre tracks | Effects | [effects.md](catalogue/effects.md) | Blood: battle effects and spatter textures; Paint splatter; Mud splatter; Tyre tracks in paint, mud and snow; Shoe prints: `extras.footprints`, `footprints/` | `spatterFilesJob` (effects_page.dart), `paintFilesJob` (effects_page.dart), `mudFilesJob` (effects_page.dart), `tyreTrackFilesJob` (tyre_tracks.dart), `bodyBloodFilesJob` (blood_files.dart), `footprintFilesJob` (blood_files.dart) |
| a menu, button, icon, bar, cursor or racing HUD | Game UI | [game_ui.md](catalogue/game_ui.md) | Game UI: `<name>.png` + `<name>.ui.json` + `<name>.pixelforge.json`; Racing HUD: ten styles (`racing_hud.json`) | `packUiJob` (game_pack/game_pack.dart) |
| a sound | Sound effects | [sounds.md](catalogue/sounds.md) | Game pack: `<pack>/pack.json` | `soundBatchJob` (sounds/sound_export.dart), `soundDataJob` (sounds/sound_export.dart) |
| letters for a game's words | Fonts | [fonts.md](catalogue/fonts.md) | Fonts: `<id>.ttf` + `<id>.png` + `<id>.fnt` + `<id>.bmfont.json`, `fonts.json` | `fontFilesJob` (fonts/font_export.dart) |
| the light of a scene | Lighting | [lighting.md](catalogue/lighting.md) | Game pack: `<pack>/pack.json` | `packLightingFiles` (game_pack/game_pack.dart) |
| a whole game's folder of all of these | Game pack | all | Game pack: `<pack>/pack.json` | `writeGamePack` (game_pack/game_pack.dart) |

The files named are in `apps/character_creator/lib/src/` unless a package
is named.

## The lists

| List | Holds | Choices |
|---|---|---|
| [characters.md](catalogue/characters.md) | Characters (the anime-style creator) | 1215 |
| [characters_non_anime.md](catalogue/characters_non_anime.md) | Characters (the non-anime creator) | 1049 |
| [moves.md](catalogue/moves.md) | Moves and poses | 722 |
| [weapons.md](catalogue/weapons.md) | Weapons, shields, guns, vape wands, brushes and sticks | 684 |
| [items.md](catalogue/items.md) | Items | 1118 |
| [rooms.md](catalogue/rooms.md) | Rooms, places, buildings, roads and tracks | 2360 |
| [monsters.md](catalogue/monsters.md) | Monsters | 1260 |
| [cars.md](catalogue/cars.md) | Cars | 1267 |
| [vehicles.md](catalogue/vehicles.md) | Vehicles (toy-like karts, cars, monster trucks and boats) | 126 |
| [rides.md](catalogue/rides.md) | Rides | 320 |
| [effects.md](catalogue/effects.md) | Effects, blood, paint, mud, energy and emotes | 955 |
| [game_ui.md](catalogue/game_ui.md) | Game UI and racing HUD | 952 |
| [sounds.md](catalogue/sounds.md) | Sound effects | 1152 |
| [fonts.md](catalogue/fonts.md) | Fonts | 8 |
| [lighting.md](catalogue/lighting.md) | Lighting | 60 |

These files are printed from the creators' own lists and pages: never edit
them by hand. After adding anything to a creator, write them again:
`cd apps/character_creator && flutter test tool/catalogue_test.dart`
