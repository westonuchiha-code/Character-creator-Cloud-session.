# MASTER LIST: finishing the asset creator suite (2026-12-16, waiting for the owner's approval)

THE one list. Read before starting and after finishing every task. Nothing off
this list is started until it is all finished. Each step still needs the owner's
yes, one at a time.

What this session does: finish the creators (Character, Item, Room, Outdoor,
Monster, Weapon, Effects, Game UI...) until they can make every asset a full
PS2/Dreamcast-era 3D JRPG needs. The JRPG itself (game code, rules, story,
soundtrack) is made in ANOTHER session from this repo; nothing about the game
is built here. References come from the Photo World repo
(westonuchiha-code/Photo-game). Everything already built is left off.

## Steps
Character Creator
1. **Every face in the export**: exported characters carry only the neutral face;
   add every mood face and the lip-sync mouths (character_kit's `facePngs`
   exists but the export never writes it).
2. **Japanese mannerism moves**: humbler bows, kneeling bow, dogeza, shrine
   clapping, prayer hands, nodding (owner, 2026-12-11; never built).
3. **Icons for worn things**: inventory icons for hats, clothes and jewellery
   (icons exist only for weapons and items).
4. **Colour variants in the export**: one character or monster, several
   colour/texture sets in the file (for enemy and NPC variants).

Outdoor Creator
5. **Make outdoor areas look good**: one sample area (terrain, nature, paths),
   fixed until the owner approves it. Known: fences/doors ignore terrain height,
   the brush rebuilds on the main thread, Classic draws terrain unsorted.
6. **Roads and streets**: roads, kerbs, pavements, crossings from our asphalt
   textures redrawn in our style.
7. **Water**: rivers, lakes and shore on the terrain (only a pond object exists).
8. **Building exteriors**: houses, shops, apartment blocks from outside, with
   doors that lead into Room Creator rooms.
9. **Street and outdoor objects**: lamps, signs, bins, bus stop... only after
   step 5 is approved.
10. **World map**: a big overworld area with towns and dungeons as small models.

Room Creator
11. **Town interiors**: shop, inn, mall and arcade objects, from Photo World
    references, one batch at a time.
12. **Dungeons**: cave, ruin, sewer or factory rooms: wall/floor finishes and
    layouts over several rooms and levels.
13. **Marked spots in the export**: doors/exits, start spots, NPC spots and chest
    spots saved as named points in rooms and outdoor areas (like the battle spots).

Item and Weapon Creators
14. **Chests**: treasure chests, crates, barrels (item_kit lists 'chest' as
    coming; the PC may have it half-done: check first).
15. **Food**: healing food and drink.
16. **More weapon families and their moves**: staves, spears, axes/hammers, bows,
    guns, knuckles, each with its battle moves (only swords, shields and vape
    wands exist).

Monster Creator
17. **More monster types**, one at a time, the owner picks each (humanoids,
    robots, bugs, birds, snakes, plants, golems...).
18. **Boss monsters**: big enemies sized for a battle setting.

Effects
19. **Field effects**: rain, snow, save-point glow, treasure sparkle, exit
    markers (2D + voxel, like the battle effects).

Checking it all together
20. **Test scene in 3D Lab**: load a saved character, room, items and a monster
    together and walk around, to check the creators' exports work side by side.
    (Next 10 item 4a, 2026-12-15; can move earlier if the owner wants.)

## Questions for the owner (not steps until the owner says)
- Armour, gloves, vests as gear (owner said "not now" on 2026-12-06): does the JRPG party need them?
- More body types (older people, very large)?
- A boat or airship for world travel? (The JRPG probably has no cars.)

## Dropped by the owner
- NPC maker (2026-12-15). Puppet Stage (old hat, 2026-12-16). Zombies/vampires
  for now (2026-12-16). Redoing home/office objects (2026-12-16). Street/outdoor
  objects until outdoors look good (2026-12-16, see step 9). Low-poly and glow
  effects for now (2026-12-16). Animal head types / cat head (2026-12-09).
  Tattoos (2026-12-16). Carry/hold defaults (2026-12-16). Rival cast
  (2026-12-07). 16 colours per piece (2026-12-06). Elf ears (2026-12-06).
  Scrolls (2026-12-13). Toy/RC polish (shelved 2026-12-13). Parody Pack
  (2026-12-09). Engine customisation (kept as built, never extended).
Not now: sprite sheets, LODs, texture memory counter. Soundtrack: never this session's job.

## Old lists to delete once this list is approved
TODO.md, ROADMAP.md, HANDOFF_SESSION.md, PLAN.md's old list sections ("The list",
"Where we are", "Next 10", "JRPG-READY"), apps/character_creator/FABLE_LIST.md,
UI_PLAN.md, packages/character_kit/REFERENCE_INBOX.md, review/queue.md,
review/photos_wanted.md, review/*_plan.md, review/room_objects_*.md.
Kept (reference docs, not lists): CLAUDE.md, EXPORTS.md, MANUAL.md, ROOM_STYLE.md,
ROOM_CREATOR.md, SELF_TEST.md, TESTING_CHECKLIST.md, UI_NOTES.md, README files,
docs/MODEL_RULES.md, WARDROBE_CATALOG.md, FACES_SHORTLIST.md, GPU_PLAN.md, and
PLAN.md's status log + mistakes.
