# MASTER LIST: the path to a full JRPG (2026-12-16, waiting for the owner's approval)

THE one list. Read before starting and after finishing every task. Nothing off
this list is started until it is all finished. Each step still needs the owner's
yes, one at a time. Goal: the suite can make everything a full PS2/Dreamcast-era
3D turn-based JRPG needs; game rules and code belong to the game. References come
from the Photo World repo (westonuchiha-code/Photo-game). Already built and
checked (exports, gear, battle moves, portraits, game pack, terrain, battle
settings, game UI, effects, four monsters, 74 cast NPCs...) is left off.

## Steps
1. **Test scene in 3D Lab**: load a saved character, room, items and a monster
   together and walk around, so we know the exports work side by side in a game.
   (PLAN.md "Next 10" 4a, 2026-12-15; the racing session's battle test app is related)
2. **Talking faces in character exports**: the .glb holds only the neutral face;
   add every mood face and the lip-sync mouths so a game can change faces in
   dialogue and cutscenes. (new gap: `facePngs` exists in character_kit but the
   Character Creator's export never writes it)
3. **Make outdoor areas look good**: build one sample outdoor area (terrain,
   nature set, paths) and fix its weak spots until the owner approves it. Known:
   fences/doors ignore terrain height, the brush rebuilds on the main thread,
   Classic draws terrain unsorted. (PLAN 2026-12-15 "double down on outdoors";
   owner 2026-12-16 "haven't seen anything outdoors that looks good yet")
4. **Roads and streets**: asphalt roads, kerbs, pavements, crossings, from our
   asphalt textures redrawn in our style. (owner, 2026-12-16)
5. **Building exteriors**: houses, shops, apartment blocks seen from outside,
   with doors that lead into Room Creator rooms. (TODO.md #20 "Building Creator
   still to do", #22 "building exterior generator"; bakery shopfront skipped 2026-12-16)
6. **Joining areas into places**: exits between outdoor areas, buildings and
   rooms, player start spots, NPC spots and chest spots, saved and exported as
   named points (like the battle spots). (new gap)
7. **Town interiors**: the shop/mall and arcade/club objects (plus what an inn
   or shop counter needs), from Photo World references, one batch at a time.
   (review/queue.md batches C-D, 2026-12-14)
8. **Street and outdoor objects**: street lamps, signs, bins, bus stop and the
   like, only after step 3 is approved. (review/queue.md batch E; owner 2026-12-16)
9. **Water**: rivers, lakes and shore on the terrain (only a pond object exists).
   (new gap)
10. **Dungeons**: cave, ruin, sewer or factory style interiors: wall/floor
    finishes and layouts over several rooms and levels. (new gap)
11. **World map**: a big overworld (from Vista's landscapes) with towns and
    dungeons as small models, exported for a game. (new gap)
12. **Chests in the Item Creator**: treasure chests, crates, barrels. (Dec 11
    month plan "chests"; item_kit lists 'chest' as coming; the PC had it
    half-done: check the PC copy first)
13. **Food in the Item Creator**: healing food and drink for menus and shops.
    (item_kit lists 'food' as coming)
14. **More weapon families and their moves**: staves, spears, axes/hammers,
    bows, guns, knuckles, each with its battle moves (only swords, shields and
    vape wands exist). (TODO.md #22(2) 2026-12-09; TODO GOAL #3 2026-12-08)
15. **Equipment icons for worn things**: inventory icons for hats, clothes and
    jewels from the Character Creator (icons exist only for weapons and items).
    (new gap)
16. **More monster types**, one at a time, the owner picks each: e.g. humanoid
    monsters, robots, bugs (the Insect Creator idea), birds, snakes, plants,
    golems. (review/monster_creator_plan.md 2026-12-14; owner 2026-12-16 "a
    different skeleton per monster type"; TODO 2026-12-11 Insect Creator)
17. **Boss monsters**: big enemies sized for a battle setting. (new gap)
18. **Enemy and NPC colour variants**: one model, several colour/texture sets
    in the export. (TODO GOAL #10 2026-12-08; PLAN JRPG-READY 5)
19. **Weather and field effects**: rain, snow, save-point glow, treasure
    sparkle, exit markers (2D + voxel, like the battle effects). (new gap)
20. **Japanese mannerism moves**: humbler bows, kneeling bow, dogeza, shrine
    clapping, prayer hands, nodding. (owner, 2026-12-11; not built: only bow,
    bowSmall, bowDeep, kneel exist)
21. **Music and sound**: songs (Chip Tracker) and sound effects (menus, hits,
    spells). Owner said "I don't want to touch sound stuff quite yet"
    (2026-12-15): last, and only when the owner says. (new gap)

## Questions for the owner (not steps until the owner says)
- Armour, gloves, vests as gear (owner said "not now" on 2026-12-06): does the JRPG party need them?
- More body types (older people, very large)?
- A boat or airship for world travel? (The JRPG probably has no cars.)
- Step 1 first (cheap check that everything works together), or outdoors (step 3) first?

## Dropped by the owner
- NPC maker (2026-12-15). Puppet Stage (old hat, 2026-12-16). Zombies/vampires
  for now (2026-12-16). Redoing home/office objects (2026-12-16). Street/outdoor
  objects until outdoors look good (2026-12-16, see step 8). Low-poly and glow
  effects for now (2026-12-16). Animal head types / cat head (2026-12-09).
  Tattoos (2026-12-16). Carry/hold defaults (2026-12-16). Rival cast
  (2026-12-07). 16 colours per piece (2026-12-06). Elf ears (2026-12-06).
  Scrolls (2026-12-13). Toy/RC polish (shelved 2026-12-13). Parody Pack
  (2026-12-09). Engine customisation (kept as built, never extended).
Not needed for the JRPG, so not now: sprite sheets, LODs, texture memory counter.

## Old lists to delete once this list is approved
TODO.md, ROADMAP.md, HANDOFF_SESSION.md, PLAN.md's old list sections ("The list",
"Where we are", "Next 10", "JRPG-READY"), apps/character_creator/FABLE_LIST.md,
UI_PLAN.md, packages/character_kit/REFERENCE_INBOX.md, review/queue.md,
review/photos_wanted.md, review/*_plan.md, review/room_objects_*.md.
Kept (reference docs, not lists): CLAUDE.md, EXPORTS.md, MANUAL.md, ROOM_STYLE.md,
ROOM_CREATOR.md, SELF_TEST.md, TESTING_CHECKLIST.md, UI_NOTES.md, README files,
docs/MODEL_RULES.md, WARDROBE_CATALOG.md, FACES_SHORTLIST.md, GPU_PLAN.md, and
PLAN.md's status log + mistakes.
