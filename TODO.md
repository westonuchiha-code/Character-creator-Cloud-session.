# To-do list (the owner's, kept up to date)

Last updated 2026-12-06.

## Direction (owner, 2026-12-11 and 2026-12-13): the creators ARE the product

- The creator engines are the main focus: a tool suite that can make a big
  share of the assets for ANY kind of game (action RPG, JRPG, tactics,
  puzzle, hack and slash, racing, skateboarding...).
- The Room Creator and the Character Creator are the two most important
  pieces. The Room Creator can be adapted to any game, even another art style.
- Creators are never finished "only as far as the JRPG needs" (that line in
  the PC's month plan is replaced by this).
- The JRPG is the first TEST game: it starts once the suite can build a small
  JRPG. There is at least as much creator work ahead as done so far, maybe double.
- The full plan is still to be talked through with the owner and the PC session.

## THE MONTH PLAN (to Jan 13, from the PC session's briefing, 2026-12-11)
1. A turn-based JRPG built with this suite, good enough to cut a polished demo
   (no Steam work yet). Creator next steps: Monster Creator v1, UI kit (JRPG
   windows, dialogue boxes, battle display, cursors), chests (Item Creator family,
   paused half-done on the PC). Character side: lock the export standard, swappable
   gear, battle moves per weapon type (remixed from dances), status poses, dialogue
   portraits, NPC/crowd characters from seeds + enemy colour swaps.
2. Finish Rat Quest.
3. Gravitation progress.
Owner's change (2026-12-11): the creators are finished properly, not only as far
as the JRPG needs (see above).

- NEXT after the books are approved (owner, 2026-12-13): many individual
  objects for the Room Creator, for more variety to place. While building rooms,
  note the weak spots, then make more items and expand the room kit's abilities.
  (Plan it with the owner first, as always.)

## Polish later (owner, 2026-12-13: not now, come back to these)

- Books: the hand-and-key picture reads like a lever; the bird reads like a jet;
  the cat is blocky; big pictures on dark covers are low in contrast (monorail
  on purple); embossing on lime board is soft; the fan corner is busy at 9 dots.

## The team (owner, 2026-12-06): spend tokens where they count

- **Fable**: art and art direction only (looks, how moves feel, new
  models), plus very hard bugs in small pieces. Short exact briefs; stops
  when done. Fable is scarce: use it sparingly.
- **Opus**: most coding (features, UI, tools, mocap cleanup, merges).
- **Sonnet**: running tests and fixing simple failures, picture sheets,
  GIFs and screenshots, small edits with exact instructions.
- **Haiku**: the simplest jobs (run a command and report, resize pictures,
  clean up disk, check whether a build is ready).
- **Main session**: listens to the owner, plans, briefs agents, relays
  results; no heavy work.
Art and 3D model work that needs any precision goes to Fable (owner,
2026-12-07; the cornrows took three Opus rounds, then Fable fixed them in
one). Opus can do basic hairstyles, or a first rough pass when that saves
tokens, but at most once: if it isn't right, Fable takes it. Opus otherwise
does the plumbing around art (data, UI, tests).
Art jobs: Sonnet builds the picture tool, Fable makes the art, Sonnet runs
the tests and pushes. The owner approves a short plan before anything
starts; new notes go onto this list.

**Owner's rule: Fable does all the art** (Opus isn't good at it); details for each in
`apps/character_creator/FABLE_LIST.md`. Items marked
**[FABLE]** wait for Fable; other models do only the unmarked items.

## Character Creator

1. ✅ (2026-12-05, plan in `apps/character_creator/UI_PLAN.md`, waiting for
   the owner's go) **Research controller-only UIs first**: console character creators, console
   dashboards, TV apps (menus, focus, page switching, button prompts, text size
   for TVs). Bring the owner a short summary and a plan before changing
   anything.
2. ✅ part (2026-12-06: built, see "What was built" in
   `apps/character_creator/UI_PLAN.md`; waiting for the owner's notes from
   the TV) **UI overhaul**: every button big, legible, in a readable font and
   reachable with the controller. Move most of the many small on-screen
   buttons into menus you flip through. No hint helpers or glowing pointers:
   fix the layout itself.
3. ✅ part (2026-12-05: Select / View switches it; Help moved to the menu
   ("Controls") and the H key) **PS1 / Clean switch** easy to use with the controller, as part of the
   overhaul. The PS1 look doesn't hold up on the owner's 4K TV.
4. ✅ (2026-12-05) **Randomise**: the kid body comes up about a fifth as often as each adult
   body. Keep the kid option.
5. **Clipping in the dance moves** (not perfect, just less jarring). Sheet of
   the worst clothes and moves first, then a before/after.
   - Waist (shirt vs pants) and ankles (baggy pants vs shoes).
   - Ankles: first pass done (2026-12-06): hems lie over the shoe and follow
     the foot, drawn over it (`facet/ankle.dart`, `tool/ankle_sheet_test.dart`).
     Left: tucked-in legs (joggers, skinny jeans in boots) and flares over
     platforms in the deepest bends.
   - Not art: skin weights (hem bends with the pants or the shin), draw order
     (depth bias). [FABLE]: reshaping hems, overlap, flare, cuffs.
6. ✅ (377ccd6 BodyTweaks, 369c6ee "Part by part" sliders on Body > Shape)
   **Body sliders**: the body type becomes a starting shape, with sliders for
   every part (torso, arms, hands, legs, feet, head, neck, hips).
7. ~~Colours: up to 16 per piece~~ dropped (owner, 2026-12-06: not needed).
8. ✅ (4b65146; owner approved Juno's legs, golden updated) **Leg shading
   with shorts**: shading taken from each skin tone, softer, no hard band
   under the shorts.
9. (owner, 2026-12-05; approved to restart, "Start 1") **Option builder run**: finish the input-driven test that builds many
   different characters and flags options that don't visibly work. The
   harness is on the main branch (`tool/build_cast_test.dart`); the old
   summary on `wt-options-wip` didn't survive the GitHub suspension (it was
   out of date anyway). Restarted on the PC 2026-12-06.
   Ran 2026-12-07 (24 characters, 32,318 presses; 18 pass, 6 stopped):
   ~630 unexplained "no visible change" presses. Real-looking groups:
   jewel colours (wrists, rings, ears, neck, own chains, bag/belt metal,
   hair jewels) incl. Colourway/Reset; weapons on the character show
   nothing (Gear > Weapons); face sliders (brow thickness/size, nose width,
   mouth); lip colour; shoe heel/main; prints (chest, back, sleeve, words);
   hat trim; top second colour; ~10 "going back isn't the same" (Top leaves
   a print, Mask, Hair style, Brow style, Jacket colourway); Outfits > Look
   shows a different pick. Results: apps/character_creator/exports/built_cast/.
   Fixed 2026-12-07 (wt-optfix, merged 030e989): 2023 -> 280 flagged
   presses, all 24 runs finish. Clear jewels say "pick Its own to colour
   it" instead of dead colour rows; rows removed where a part paints no such
   colour (clip trim, plastic ring metal, choker metal, cropped jackets'
   Second, Lip line colour, nose sliders with no nose); piercings kept when
   changing brow/nose/mouth style; Outfits > Look marks the right look; the
   controller got stuck on Prints > Words (no pad keyboard): fixed. New
   tool: tool/colour_probe_test.dart. Left: brow thickness/size and nose
   width show nothing in some combinations; Prints Back/Chest/Word and Own
   chains Chain/Length/Thickness flags not examined; knit -> crop tee loses
   the knit's print; a word over a chest picture loses the picture; jacket
   colourway going back loses the top's own accent.
   For the designer: right-hand rings can't be seen on the Rings page
   (camera frames the left hand); skull cap Accent tab barely shows; critter
   studs' cheek dots ~1 px; cross-body pouch snap tiny.
10. **NVIDIA crash**: the PC session runs the self-test on the owner's PC to
    check the randomise fix (build ca2e14f). It needs the owner's OK to use
    the PC, and a yes/no on installing WinDbg.

9a. ✅ (96c974f redraw; d5b080c removed Long: Natural, Wing, Spiky, None
    left; owner: "Long, doll, wispy, and bottom heavy can all just be gone")
    Eyelashes.
9b. **Undo**: the first change can't be undone until a second change is
    made (owner, 2026-12-05). Seen on the PC with a controller. Every path
    tried in tests (d-pad, grids, colours, shuffle, Undo button, Start menu)
    undoes the first change, so it's in the PC's controller input; look
    there next.
    (2026-12-06) Likely the same cause as Y shuffling: one Wii U Pro seen
    twice by SDL (by position and, through an Xbox-style driver, by its
    letters), so A also pressed B. pad_input now ignores the echo pad;
    check again on the PC.
9c. ✅ (2026-12-06) **Shirts change under a jacket**: a cropped top got
    longer under an open jacket. The crop tops' painter found its hem from
    the torso rings, which are moved to the jacket's heights under it; the
    spec now carries the top's own hem (`FacetSpec.topHemY`). Test:
    packages/character_kit/test/crop_under_jacket_test.dart.
9d. ✅ part (2026-12-05: the 3D preview is capped at 60 fps on Android,
    half the drawing on 90/120 Hz phones; Windows unchanged) **Android battery**: look for easy savings (background work, frame
    rate when idle) without losing quality. Android only: nothing that
    changes Windows. Not a big priority.

## Found by the TikTok session (2026-12-07, driving the PC build)

- START > Origins > "My characters": the right arrow swaps the current
  character at once (Juno became Yaba) with no confirm/undo, and the arrow
  then vanishes while the row is focused.
- "My characters" shows only Yaba, but Menu > Save > "Load from Asset
  Locker" shows Nebula Coffin and Yaba: two lists from different sources.
- No way to import a .glb (e.g. the owner's phone-made Lucy): no import
  button or file picker in the Locker, and the Locker folder isn't
  obvious (Documents\Character Creator only has Juno.glb, Juno 2.glb).
- No Start-menu entry, so screen-control tools can't find the app (that
  session made a shortcut in Start Menu\Programs).
- Load from Asset Locker lists Presets only, never Models: an exported
  .glb (Juno, the owner's phone-made Lucy, now in Documents/Asset
  Locker/Models) can't be loaded back to edit. Needs the design inside
  the .glb (EXPORTS.md proposal) or a Models import path.
- Idea (owner, 2026-12-07): a TikTok clip maker offshoot (vertical
  music videos from Locker characters + all dances), scriptable for
  Claude and controller-driven for the owner. Plan proposed, waiting.
- (owner, 2026-12-07) Clips: no text, no sound; music is added from
  TikTok's library, so no chiptune tracks. Weapon checker: accept the
  current numbers for now. See-through shields keep their picture as a
  stained-glass / clear-plastic version of it.
- Missing-part errors (e.g. "No eyes 'fierce' in 'Juno'") should name the preset id;
  shuffled characters are saved with the name "Juno" (TikTok session).
- NEXT (owner, 2026-12-08): the bug that overwrote the owner's saved Juno.
  Origins (Juno first) are built in and ship with the app, and they never
  change. "My characters" holds only the user's own saves (the owner's
  holds their own Juno, a separate save they can edit and re-save). The bug:
  Randomise (and picking an origin) kept the loaded save's name/slot, so
  Save wrote a random character over the owner's Juno. Fix: Randomise and
  origins start a NEW character. ROOT CAUSE (owner): saves are keyed by NAME
  (CharacterLibrary.save "replaces one with the same name"), so two
  characters named Kyle overwrite each other. Characters must be separate
  saves with their own id; duplicate names are allowed; Save replaces only
  the same character (same id) that was loaded and edited. Check rides,
  weapons, rooms and Locker presets for the same name-keyed bug. Same for
  everyone.
  Juno was restored 2026-12-08 from Locker preset juno-hovka4du7p.
- (owner, 2026-12-08) Eyebrows need a second pass by Fable: only nine styles
  and none look particularly good; bring them up to the same quality as
  the hair. Queued after the flags/pupils review (same face code).
  Owner: Fable does ONE eyebrow style first; agree the look with the owner,
  then do the rest.
- (owner, 2026-12-08) Trying a piercing changes the parts it needs (nose/brow/
  mouth style) and doesn't change them back if you don't pick it, so the
  user loses customisation. Fix, plus anything else that silently changes
  another part and doesn't restore it. Given to the flags/pupils review.
- (owner, 2026-12-08) Every part should have an off/None choice like the ears
  (no mouth, no brows, no nose, no eyes...). None/basic first in every
  option list (blush: None before Soft ovals). Given to the review.
- (owner, 2026-12-08) Ideas, AFTER the fixes and the eyebrow pass:
  1. Eye layout setting (Two / One centred / Three). Mono: nose below,
     brow choice per character (one centred brow OR two meeting). Three:
     third eye in the forehead with its OWN shape/colour/pupil; masks still
     work. Fable tidies a few eye shapes so they work alone.
  2. Head types (Dragon Ball idea: human bodies, animal heads). First test:
     a CAT head (muzzle, top ears that poke through hair), same eyes, hair,
     moods and talk; nose and mouth sit on the muzzle. Shared system with the
     eye layouts. Then one head at a time (lizard, bear, elephant with a
     trunk); paws, fur/scale skins and trunk accessories later.
- (owner, 2026-12-08) Liberty spikes float above the head: the spikes stand
  on a thin ring with a gap above the scalp (screenshot
  Projects/Screenshots/character-creator/2026-12-08_11-35-05.png). Seat the
  spike bases on the scalp, with a short shaved/stubble base under them.
  Fable, in the same session as the eyebrow style.
  Ringlets too: the zigzag curls hang off the head as separate pieces with
  gaps (2026-12-08_11-36-22.png). Wild long mane: a hole and a step at the back
  where the top layer meets the hanging hair, and the top spikes clip
  (11-36-52 to 11-37-04). Owner: judge hair from a THIRD-PERSON camera
  (behind and above): that seam is what players always see.
  DONE 2026-12-08 (merged be5c15b): shared fix + checker; Juno's new hair
  approved. Owner: "good enough for now"; the hand-fix of the 45 flagged
  styles is deferred (list in hair_fit_test.dart _known).
  Plan (owner-approved): fix the few SHARED causes once, build a hair-fit
  checker like the weapon one, then hand-fix leftovers. Scan first: a Sonnet scan of all 67 hair styles
  for hair-to-scalp gaps, then Fable fixes the worst.
- (owner, 2026-12-08) Hairstyles: remove built-in accessories (bows, headbands,
  clips, ribbons...) but keep the styles; delete the two-tone bangs style
  entirely. Given to the hair shared-fix job.
  Owner: hair accessories (bows, clips, headbands, ribbons, ties) AND hats are
  their own items in an accessories menu that clip onto attach points on the
  hair (crown, sides, nape, tail tie points, fringe band). Never built into
  hair types. Hat-hairstyles (bucketHat...) move to hat items. Next job after
  the hair fix; the hair fix exposes the attach points.
  Owner: two hair failure modes: (a) solid close hair with scalp triangles
  flickering through (360 waves); (b) spiky/complex hair clipping through
  itself and looking like PAPER strips on a chunky block (emo side fringe).
  Shared fix: lift/sort over the scalp; real thickness + outward stacking
  for strips and spikes; the checker measures self-clipping. Fable afterwards.
- (owner, 2026-12-08) Necklaces (e.g. spiked choker) fit the top's high collar
  instead of the neck: a wide ring on the sweater collar at shoulder level
  (screenshots 2026-12-08_12-04-05..16, PC time). Fit necklaces to the real
  neck; over or under high collars. Owner: the neck itself hides behind the
  shirt: either the collar rises too high or the neck is too short. Check
  which, across tops. Also: baggy cargo trousers stop above the
  shoes with an air gap at the ankles (11-59-35..39). Next after the flags
  review (same character lane).
  Belt (12-39-28..32 PC time): a separate band nearly flush on the pants, so
  it clips and only shows in bits. Owner: make it part of the pants: paint
  the belt into the bottoms' waistband texture (trousers, shorts, skirts); keep
  the buckle as a tiny raised piece only if it reads.
- (owner, 2026-12-08) VAPE WAND weapon style (the JRPG's magic weapon, Y2K
  vibe): inhale + blow coloured smoke = magic; cartridges = materia slots (1-3).
  Weapon Creator style with every part customisable: body (pen, stick, box,
  pebble, twin-cart, ray-gun), finishes incl. wood/resin/rainbow/splatter and
  clear cases showing battery+wires, 3 glass cart shapes (tint, picture/pattern,
  cracked), tips, circle/triangle/square buttons, charge ports, screen (numbers
  or a tiny static pixel pet), light strip. ~50 owner reference photos (not in
  repo). First pass: Opus, wt-vape. Later: inhale/smoke magic animations.
- (owner, 2026-12-08) Hand placement for held gear (later, small Fable task):
  a cleaner fist the weapon slots into, or a PS1-style action-figure CLAW hand
  (C-shaped grip) so a vape wand's cartridge stays fully visible. Owner: a
  THIRD hand shape next to the open hand and the fist (fist stays for swords
  etc.); the claw is used for vapes. Must line up with grip_R/grip_L.
- 2026-12-09 morning, IN THE XMB (Creator 6c34bfa + Clip Studio): hair/ear draw order
  fixed in engine3d (Node.sortGroup overlap sort; 602 -> 66 wrong px/10k vs a z-buffer
  reference; worst left: pointBob, slickedBack, flippedBob, spikyLong, mohawk,
  choppyPixie, locsGoddess = locks physically intersecting), vape fit (no big-gear
  clips left; 800-tri budget ladder), held props as own .glb (potion), effects batch
  3, showcase GIF tool, ladder top + door pull. Cat head reverted. Open: slim pen max
  size dips 2 cm into forearm; showcase GIF notes (hit reactions weak, fire jet short,
  big lightning too tall, slashes thin, stun stars big on kids, poison bubbles high).
- (owner, 2026-12-09) Head types DROPPED for now. The cat test (a muzzle lump + two
  triangle ears on the human head) was rejected as lazy; it's reverted (f413246, kept in
  history). If it comes back: a whole new head model per animal, not add-ons.
- (owner, 2026-12-09) IDEA, not started: ROBOT characters as the next body type (the cat
  head failed: whole new models, not add-ons). Reuse the human body/rig/moves; robotic
  design and movement; heads instead of hair: glass dome with a brain, one or two
  antennas, old TV rabbit-ears, a satellite dish, etc. Colours from the world palette
  (ROOM_STYLE.md: Dreamcast/Apple II beige, '90s teal/pink, Y2K brights). Plan with the
  owner first (ChatGPT concept pack, then Opus).
- (owner, 2026-12-09) Pixel Forge needs CONTROLLER support (no pad_input at all; installed
  in the XMB Game Dev row 0b2929a) so room art can be edited from the TV. LAST on the list.
- 2026-12-09, IN THE XMB (Creator a908bf3 + Clip Studio): effects batch 2 + polish,
  Effects page (Start menu; export + Locker), controller .glb list, small move fixes,
  open collars for chokers, swaying bones in exports, big-gear arm offsets (stage +
  export; 13 big ray-gun vape clips still listed), single-eye tidy + fierce lid, show-all-moves with gear put away, potion bottle (stage only),
  vape extras (skull/heart/flask glass, cup/banana/guitar/sideways/flip-top, ray gun
  guard), extra field moves (strafe, ladder, ledge, door, give/receive). Tests: 413
  character_kit, 79 vfx_kit, 591 app, all pass. Left: ladder top, door pull, more head
  types, ear options/fur, monster creator, armour art, back burner.
- 2026-12-08 night, IN THE XMB (Character Creator 50a4611; Clip Studio not rebuilt,
  it was open): loadout move sets (2nd sword, 4 guards), cupped vape hand, b-boy
  fix, weapon Type tab + front-facing, save asks for a unique name (weapons,
  rides, rooms), see-through shield shards fixed, export fixes (clips sidecar,
  crowd clips, baked shield turn), status poses, vape magic + smoke cues, limit
  breaks per loadout, field moves + root motion, swappable equipment, eye
  layouts (cyclops/third eye), vfx_kit (effects, emotes, smoke, vape element
  spells). Effects weak spots: buff/debuff arrows, coins, earth debris, feathers.
- 2026-12-08 evening, IN THE XMB (b115807, Character Creator + Clip Studio):
  exports (design in .glb, collision capsule, gear .glb, attach points, Load .glb),
  gear (shield on forearm, sword grip, wrist, battle stance, weapon checker),
  JRPG moves from dances (8 battle groups), flags review (None parts, piercings,
  pupils), all 9 brows redrawn, neck/necklace/belt/trouser gap/grey metals,
  choker hidden under stand collars, VAPE WAND weapon style. Next: reassess with
  the owner toward the JRPG. Left lists from each job are in the notes above.
- DONE (2026-12-08) Move sets PER LOADOUT, never a borrowed shield: Gear page
  Left hand slot (second sword, swaps with a shield); gear_moves.dart plays each
  move for the loadout (unarmed fists-up/cover-up, sword parry, two swords
  mirrored + combo + X guard, shield guard, vape casts with the wand); the
  .glb writes `<moveId>@<loadout>`; the checker covers all four gear loadouts.
  Left: a real inhale/blow-smoke vape move; the big ray-gun wand's grip runs
  through the fore arm (the wand's make); big-gear clips listed in
  gear_moves.dart `largeGearClips`.
- (owner, 2026-12-08) Effects library, OUR OWN, built in the app (no bought packs): flames, magic, lightning,
  heal sparkles, hits... Light start on wt-fx (a few simple effects + export); more later.
- (owner, 2026-12-08) LATER, not now (budget): the parked Godot turn-based battle
  prototype (`Claude's Space\jrpg-starter`, branch battle-prototype + prototype/battle/)
  may grow into an expressive battle test bench that uses everything: Creator
  exports, Clip Studio cutscenes (e.g. a summon move, then a Clip Studio movie of a
  dragon/giant worm rising, attacking, fading, back to battle, old-school RPG).
  Hand it to the cloud 'game prototypes' session when GitHub is back.
- (owner, 2026-12-08) High stand-collar jackets hide a choker (it's hidden under
  the collar since 9bf99ce). Owner: when a choker/necklace is worn, unzip the
  collar a little (an open-collar variant of the same jacket) so the neck and
  choker show; zipped up as now when nothing is worn. Small Opus job.
- (owner, 2026-12-08) Gear: characters hold the shield (and sword) wrongly,
  clipping through themselves in normal idles and dances. On the Gear page,
  switch to a turn-based combat stance (the JRPG battle idle holding the gear,
  an occasional attack or block). When gear is held, the Moves list offers
  only moves that work with it (battle moves, hands clear of the body); no
  tracking the shield on every animation. Opus, after the necklace fix.
  Owner: even the JRPG battle moves hold it wrong (12-11-13 PC time: shield
  edge-on beside the head on a raised arm; sword small and low). Fix the
  shield forearm mount (strapped, facing out), override the shield arm to a
  guard pose during battle moves when a shield is held (a proper block when
  guarding), and fix the sword grip angle.
  Also (12-13-50..54 PC time, Battle idle, sword up): a big black loop
  wraps the right wrist/forearm: the hilt guard (knuckle bow) is sized for
  the sword, not the hand, so it encircles the arm. Guards must fit around
  the fist and never pass through the arm.
  Also (12-14-19 PC time, Battle idle at ease): the right wrist bends at a
  sharp, broken angle holding the sword (like the old ankle fault): add wrist
  limits and a smooth forearm-to-hand blend, and choose the grip so the
  wrist stays natural. The shield doesn't show at all in this "sword, shield" move.
  Owner: the wrist clips like that a lot, in all moves. Plan: a small rounded
  wrist ball/joint piece (PS1-style, skin or sleeve coloured) hides the kink
  everywhere, plus soft wrist limits; check that sleeves and cuffs sit over it.
  Owner: also find what FLATTENS the forearm near the wrist in that pose
  (skin weights twisting/collapsing the arm), not just cover it.
  Done (wt-gear): the flattening was the whole mitt pivoting rigidly on the
  fore arm's flat end cap (no skin blend at the wrist), so a bent wrist
  showed the cap; the hand's wrist ring now goes half with the fore arm,
  a skin/sleeve coloured wrist ball (runtime node, not in the model) fills
  the bend, soft wrist limits (moves/wrist_limits.dart), sword grip seated
  20 deg in the fist (the wrist bends that much less), knuckle bow sized to
  the fist. Shield strapped (faces out from the fore arm, sized to it);
  battle moves with a shield hold it in a guard (block on Guard, aside on
  attacks); JRPG moves tagged sword / sword+shield / staff / unarmed
  (moves/gear_moves.dart); a sword with no shield is lent a plain round
  one in sword+shield moves; Gear page plays a battle stance; with gear
  held the Moves page offers only gear-safe moves. Envelope checker:
  apps/character_creator/test/gear_envelope_test.dart. Needs new
  animation: victory, special, swordCut (fail with the smallest gear);
  attack, castMagic, heal, hit and the stance clip only with the largest
  (longest blade into the right thigh on the attack's recovery, the big
  kite into the thighs). Limit breaks are still dances (unarmed). Puppet
  Stage's copies of the move files were not changed.

## GOAL (owner, 2026-12-08): JRPG-ready before usage runs out

Ultimate aim: leave the owner in the best position to start a PS2/Dreamcast-era
turn-based 3D JRPG with these tools. After the current work is done: record all
work, then REASSESS everything together with the owner and re-prioritise toward
this. Character-side readiness list (not yet prioritised):
1. Lock the export standard (EXPORTS.md): units, axes, skeleton, move names,
   attach points (hand grip, back sheath, hip, shield arm).
2. Swappable equipment: weapons, shields, armour, accessories as separate
   attachable pieces at runtime.
3. Move sets per weapon type (sword, sword+shield, staff, bow, fists...): idle,
   attack, skill/cast, item, defend, hit front/back, KO, revive, victory.
4. Status-effect poses (poisoned, asleep, confused, low health).
5. Field movement: walk, run, turn, idle variants, talk gestures, stairs, jump.
6. Portraits: standard face/bust renders in every mood for dialogue and menus.
7. Polygon budgets and LODs (party, NPC, distant/crowd).
8. Collision/size data in exports (height, capsule, feet on the ground).
9. Crowd/NPC generation from seeds within budget (never named Juno).
10. Palette/texture swaps for enemy and NPC variants.
11. Swaying bones for capes, ponytails, coats.
12. Cutscene posing via Clip Studio skits (exists).
13. Later: monster/creature creator; animal head types (cat test planned).
14. (owner, 2026-12-08) ALL JRPG moves (battle, limit breaks, magic) must work
    with the weapon that kind of character uses. Limit breaks are weapon
    flourishes, not dances with the weapon put away (era-true); magic moves
    hold a staff. Plan: tag each JRPG move with a weapon class (sword,
    sword+shield, staff, unarmed); build a weapon-ENVELOPE checker (play each
    move with the smallest and largest weapon of its class from the Weapon
    Creator, plus shields; flag the weapon passing through body or head);
    then rework the failing moves (animation: Fable, budget-limited).
    The Character Creator in general need not be weapon-compatible; the JRPG
    moves must.
15. (owner, 2026-12-08) REUSE first: build JRPG moves by cutting/remixing the
    grooves and dances (speed, mirror, trim, small added stumble). Cheaper
    than new animation (Opus, not Fable) and keeps the style. Owner's mapping:
    shimmy = summon; lean back = knocked back; clapping overhead, the Dance,
    rapping both hands and with the mic = victories; regular rapping, bouncing
    to the beat, DJ scratching, two-step = battle idles for different
    characters; head banging + backward stumble = took damage; robot =
    hypnotized/confused (and a world move); Dance 2 sped up moving sideways =
    dodge (works with sword and shield); Dance 4 side slide = dodge. Look
    through the rest for more. Check with the weapon-envelope checker; new
    Fable animation only for what can't be remixed.
16. (corrected by the owner 2026-12-09) The note was wrong: the regular flat hand
    IS the open hand. Only point: the wave move uses the fist instead of the regular
    hand (barely noticeable). Human hands have NO thumb and no separate fingers:
    one whole piece, top and bottom; shapes (flat, fist, grip/cup) swap as a whole.
    The spread-finger HandShape.wave (a8a880d) stays OFF; maybe for monsters later.

## Animations

11. [FABLE] ✅ part (2026-12-06: all basic moves re-timed, walk/run/16 leg moves rebuilt, floor test; waiting for the owner's notes) Redo all the early, basic Puppet Stage moves (ideally from motion
    capture of reference videos; our own tools only). Owner: "they're all
    very robotic and I want them to be more fluid like a real human".
12. ✅ part (2026-12-05) Dance 2's glitchy legs (the old Roger Rabbit step):
    the one-frame tracker slip (both legs jerking) is smoothed out. What's
    left is the step's motion itself: the feet pass close over each other
    and the planted foot slides (about 0.7 m/s); reworking it is [FABLE],
    together with 12b. The original tracking data isn't in this repo, so
    re-running the mocap tool needs the PC.
12a. ✅ (2026-12-05) **Rename the dance moves "Dance 1, Dance 2, …"** instead of real-world
     names (the mocap isn't exact; numbers are easier to refine and talk
     about, and allow several versions of one dance and our own chained
     dances). Not art.
12b. [FABLE] ✅ part (2026-12-06: Dances 21-75 + 5 reactions, waiting for the owner's notes) New and improved dance steps from the owner's reference video
     "Hip-Hop Middle School Dictionary" (YouTube YKZaTupQC0w). Reference
     only: never commit the video. Steps that lead into each other can be
     chained into our own dances.
     More references (2026-12-05): "Bad Apple!!" dance (YouTube
     _rXJjhA1bvM: loopable sections) and the Haruhi Suzumiya dance (YouTube
     A9yyX1bb3lw: mix its moves with ours). Details in FABLE_LIST.md.

## Creator suite (owner, 2026-12-06)

The Character Creator is the main app of a suite of creators, switched from
the Start menu, for making games in this style (JRPG, action RPG, skating,
visual novel, platformer, racing, sandbox). Each creator its own package,
all saving to the Asset Locker.
- Ride Creator (skateboards; scooters later; cars may get their own).
- Weapon Creator: done (Start menu; Gear page holds sword + shield).
  ✅ (2026-12-06) Mix-and-match parts with options (weapons_parts.dart):
  swords = blade / guard / grip / pommel, shields = shape / face / rim /
  boss / extras; both versions of the 6 redone designs kept as parts.
  Owner's rules: weapons are a parts system ("all the blades could be
  their own blade and all the hilts their own hilt"); keep both versions of
  any redone part rather than replacing ("we should try to use all of the
  work we've done"). When Fable touches up existing art it fine-tunes, it
  doesn't redo.
  (owner, 2026-12-07, testing the PC build) Lots of issues to fix: clipping
  and problems with the guards, grips and pommels. Details to come.
  (owner, 2026-12-07) Colours look muted on every blade and new part: the
  weapons don't use our textures. Checked: weapons are flat colours with
  simple shading; the clothes use tiles from the owner's photo textures
  (tool/material_tiles.dart, fabric_tiles.dart), and the photo-game repo
  has ~1,580 texture files, of which the whole kit uses 18.
  (owner, 2026-12-07) "They're basically all bad": the grips are
  atrocious; clipping everywhere; the little ruby on one sword hilt
  disappears at some angles; the pattern on the hilt keeps changing while it
  moves. Too many combinations to point out each case: needs a systematic
  fix (an automatic check over every combination), not a list.
  (owner, 2026-12-07) Shields have the same issue: constant clipping all
  over.
  (owner, 2026-12-07) Tourney shield: "really weird and wrinkled", and its
  border has empty space between it and the shield ("most of these look
  really good but that one is atrocious").
  (owner, 2026-12-07) The rim of a lot of the shields has that same gap
  between it and the shield, not just the tourney shield.
  Weapon checker + fixes done on wt-weaponfix (2a4abd7, c584305; not merged
  yet): 1085 designs checked; clipping 1.11% -> 0.36%, lost pieces
  17,559 -> 2,456, gaps 198k -> 19k, mesh faults 1,268 -> 171, option rules
  344 -> 0; flicker NOT better (rim studs worse). Rim gap, rim Width, clear
  rim from behind, shield material wiping the face: fixed. Left for the
  designer: grips, very large jewel bosses on curved faces, all extras at
  once, basket langets, studs on tight curves, tourney flutes. Open owner
  decision: a see-through shield body drops its painted picture.
  Weapon photo textures done on wt-weapontex (0823d6e, not merged; waiting
  on the owner's look at the before/after sheet): steel blades, filed
  metal hilts, leather/cord grips, plank/hide/plate shields, jewel facets,
  wood/bone/obsidian/glass/jade. Rough: big wedge faces lack plank seams,
  obsidian speckled, grip wraps very fine at hand-held size.
  Queued after the grips/guards/pommels pass (owner, 2026-12-07): new
  shield shapes/faces/bosses/extras from "Shields 2 (11)", then
  additional options for the skateboard creator inspired by "Skateboard
  decks (16)" (REFERENCE_INBOX.md): across its option lists, not only
  bottom graphics (grip tape types/patterns too). Keep the
  existing choices. Branded/character references are inspiration only:
  "just do a different character or different symbol".
  Both catalogues approved by the owner (2026-12-07): shields ~7 shapes,
  ~7 faces, 3 rims, 4 bosses, 2 extras; skateboard 14 graphics, pink
  spiral colourway, 1 invented word, 3 grip tapes, 5 stickers, pastel
  wheels. Shields being built first.
  (owner, 2026-12-07) New shields "look good" except the coiled beast
  face: its head is "just like the goofiest thing ever again"; Fable to
  rework it.
  (owner, 2026-12-07) Shield BACKS are "some of the worst spots": the
  current handle is broken (half invisible depending on the angle), ugly,
  too big on some shields and too small on others, and "doesn't make sense
  as a handle". Redo all backs, cartoon style, not detailed: flat, or a
  couple of implied forearm straps, or a couple of little pieces of wood.
  Still some weird clipping on the back of some shields. Photos: "Shield
  backs (6)" in REFERENCE_INBOX.md.
  (owner, 2026-12-07) Shields start out viewed from behind; the default
  view must be the FRONT, "where people are going to want to see the
  shield from".
  (owner, 2026-12-07) Screenshot button: Select (drop its "next look"
  shortcut; looks stay in the Start menu). Screenshots for review go to
  Projects\Screenshots\character-creator.
  (owner, 2026-12-07) Bottom of the swords is much better, BUT the
  guard/grip junction still clips on basically every sword: the guard
  gemstone on the short sword and the longsword still half disappears and
  clips whenever the sword moves (same as before the weapon fix); twin fang
  saber has no gem there but something weird happens in that spot; knuckle
  cleaver hilt clips into the guard; katana shows the hilt a little through
  the top of the guard. "I don't have to tell you every individual one",
  it's that same general area on basically every sword.
  (owner) ALL swords, not only those named; the giant spoon and fork too,
  and the fork has it in two spots.
  (owner) The ruby boss on the kite shield clips too (half sunk into the
  face, visible even in the straight front view): gems everywhere.
  (owner, 2026-12-07) Giant fork and spoon both need a thorough quality
  polish pass (Fable, after the clipping fix); the fork clips where the
  tines meet the flat edge they come out of.
  (owner, 2026-12-07) Weapon Creator: the Start page is redundant (pick a
  ready-made sword, then go to Parts to customise it); just open on the
  parts and start customising. Layout doesn't match the Character
  Creator: its top row has each section with options under it, the
  Weapon Creator's top row is just Weapons / Parts / Colours, "the
  complete opposite"; the skateboard creator is "almost a mix of the two".
  Make the three coherent.
  (owner, 2026-12-07) Ankles bend in a weird way in the dance sheets
  (clubWave 2.20 etc.): the foot folds back past a natural angle and the
  leg above it kinks into a zigzag; "the ankle shouldn't bend like that
  and it's causing a distortion in the rest of the leg".
  (owner, 2026-12-07) Blades have two zones (middle and edge) in different
  colours; Material only changes the edge, nothing changes the middle;
  the colourway only has 4 options. "I don't understand why colors is its
  own option if I'm choosing the material on every part." Every zone gets
  its own material + full colour choice under its part; Colours tab goes.
  Shield parts built (wt-shields, 2026-12-07), in
  packages/character_kit/lib/src/facet/weapons_shields_more.dart: shapes
  castle, horned, scalloped, leaf, legion, gothic, flaredHeater; faces
  knotwork, quartered, triskele, chevrons, wyrm, radial, patchwork; rims
  scrolled, strapped, gilt; bosses wingedCross, gemStar, skull, starburst;
  extras chains, sideStraps. Sheets in Projects/Sheets/shields (the sheet
  tool's SHIELDS= pass, CELL= for bigger cells). Rim studs now sit half way
  along a stretch of rim, never on a corner.
  Shield backs (wt-shields, 2026-12-07): the handle is gone; every shape
  has a Back option (straps, battens, flat), the rim folds over the back
  edge, the back sorts out behind. Sheets: Projects/Sheets/shields/backs.
  Left: a sliver of the painted field at the near edge of the legion and
  tourney seen 3/4 from behind (grazing-angle sort), and a dotted line
  down the tourney's back along its central flute.
  Giant fork + spoon (owner, 2026-12-07): left in the app as blade choices;
  fix later (the spoon's bowl reads flat, like a paddle).
  (owner, 2026-12-07) Reference photos for hilts and pommels (20, kept
  outside the repo: Projects\References\hilts-pommels, never commit them):
  Spanish swept hilts with pierced quillons and a pierced pommel,
  small-sword knuckle bows with wire-wrapped grips, an enamelled
  Renaissance hilt, medieval crosses with disc/wheel pommels, Viking hilts
  (lobed, brazil-nut, curved guards), a two-hander with parrying lugs and a
  turned grip, engraved knotwork hilts, a crescent guard, pommels (fluted,
  melon, pear, scent-stopper, faceted, engraved ball with a ring). For the
  Fable grip/guard/pommel pass: shapes and styling only, our own drawing,
  bold colours.
  ✅ Hilt pass (wt-hilts, 2026-12-07): from the 27 photos, 8 guards (swept
  hilt, shell and bow, scroll cross, flared cross with a bend, Viking
  boat, crescent disc, lugged cross, knot cross), 5 grips (wire wrap,
  twisted cord, scales, leather risers, turned wood) and 7 pommels (wheel
  with boss/medallion hub, Viking lobes, brazil nut/cocked hat/tea cosy,
  melon, scent stopper egg/pear/faceted/mushroom, ring ball, dragon claw)
  in weapons_hilts.dart; the old grips fine-tuned in place (round
  shading, thin bevelled bands; ids unchanged). Sheets in
  Projects\Sheets\hilts. Fit checker: 762 cases now (571), limits
  re-measured.
  (owner, 2026-12-07) The studs on the studded metal rim clip pretty badly.
  (owner, 2026-12-07) Clear plastic parts (the rim, and all other clear
  parts) are see-through from the front but solid black from the back of
  the shield.
  (owner, 2026-12-07) Shield rim Width is backwards: a higher % makes the
  rim thinner, a lower % makes it thicker.
  (owner, 2026-12-07) Custom shield, tower shape with the face design:
  Material "As made" is fine, but "Main colour" erases the painted face
  (only the two gem eyes are left on a flat colour) and also repaints the
  back of the shield.
  (owner, 2026-12-07) The weapon preview won't stay still: the turntable
  keeps rotating while you try to look at it ("extremely frustrating").
  Leftovers: all extras on at once looks crowded; rim studs don't shrink
  with a smaller shield; knuckle bow's knob presses on very wide blades.
- Later ideas: a monster/creature creator with its own skeletons and
  animations, special item creators for a game (e.g. a yo-yo creator).

## ✅ Clear plastic and glass everywhere (owner, 2026-12-06)

Done: materials 43734bb/c4f20f5, clear vinyl jacket 8d3d2f3. Owner on the
strong tints: "No I like them as they are. Very cool."

The owner loves the Ride Creator's transparent plastics. Use the same idea
across the game:
- Weapons: glass / clear-plastic swords and shields, or clear parts (a
  glass blade, a clear guard, a see-through shield face).
- Clothes: e.g. a clear plastic jacket you can see the clothes through, and
  the plastic's tint changes the colour of what's under it (a trick of
  light: multiply the tint over what's behind). Not armour (you couldn't
  see under it), but most other pieces.
- Accessories: clear or tinted lenses for glasses, and glass / clear
  plastic jewellery.
- Engine side: see-through surfaces are sorted triangles with no depth
  buffer, so a clear layer has to be drawn after what's under it.

## ✅ Hair fixes after the gap fix (owner, 2026-12-06)

All three done: afro and the gap leftovers 259e3d7 (Fable), cornrows
cfcd161 (Fable). Owner: "The hair seem okay", "the cornrows are good for
now".

## JRPG turn-based moves (owner, 2026-12-06; before the action/combat moves)

Mostly by mixing and matching moves we already have, new where needed.
- Battle: battle idle (a few, turn-based style), basic attack, magic
  attack, special attack, summoning, defensive magic, healing, throwing an
  item, getting hit, guard, victory pose.
- Down: knocked out / fainted, a "dead" version, getting back up (revive).
- Limit breaks: use dance moves (they already work).
- World life (3D Final Fantasy / Dragon Quest feel): talk (gestures, nod,
  shrug), look around, inspect, open a chest, pick up, sit, lean, wave,
  surprised, cheer, sad, sleep.
Moves are Fable work (Opus doesn't do them well); on hold with the dances.
Started 2026-12-07 (owner chose to build them now). Built on wt-jrpgmoves
(baf2e04). Owner: "a lot of these look good", but in Basic attack's wind-up
(3rd frame) the sword stabs her straight in the eye.

## Japanese mannerisms moves (owner, 2026-12-11; AFTER the usage reset)

We have bow, bowSmall and bowDeep (apps/character_creator/lib/src/moves/moves.dart). Add
more moves from common Japanese mannerisms, for games:
- More bows: humbler ones (eshaku, keirei, saikeirei), the kneeling bow from seiza
  (hands on the floor), the full bow to the ground (dogeza).
- Prayer clapping (shrine: bow, bow, clap, clap, bow), hands together in prayer.
- Head nodding (agreeing, listening along).
- Ritual and ceremonial moves that would be cool in a game.
Plan with the owner first; animation work may need Fable.

## Public-domain library (owner, 2026-12-13; NOT started, ask before building)

- Books in the Book Creator filled with real public-domain novels (e.g. Project Gutenberg),
  readable and editable in the book reader. Could become its own game: a library game.
- Include public-domain COMIC BOOKS too (Golden Age comics that are public domain).
- Covers: use the ORIGINAL first-edition covers, which are public domain; later reprint
  covers may be copyrighted. Check each item's status before using it.

## Rival cast (owner, 2026-12-07)

10 characters made with the Creator, two rival crews of 5 (rivals that
share a lot of the same qualities), a mix of body types, skin tones and
genders; each well considered and individual, the Creator used to its
fullest; each with a matching weapon and skateboard. Deliver .glb files
with the skeleton, textures and named move clips covering a JRPG's needs
(plus anything useful for games and cutscenes, no bloat). Plan: Fable
designs (approval sheet first) and builds the JRPG moves; exported by
Opus after the weapon fixes land.
STOPPED (owner, 2026-12-07): too many tokens for a few models; the owner
will make the characters themself. The JRPG moves carry on (owner: don't
stop them).

## ✅ Clothes fixes (owner, 2026-12-06)

- ✅ Palms (3c797fc, golden 9050624). Owner: "as for now they are fine"
  (more notes may come later).
- ✅ Waist under open jackets (ad89a5d width, c5b68ca draw order). Owner:
  "Good!"

## Small follow-ups (found by agents, not owner requests)

- Hair [FABLE]: pompadour still a flat-topped wedge from the side; victory
  rolls read as a quiff from the side; mane80s faces large and faceted;
  stepped blocks: far ear can draw over its new underside from below, and a
  tiny dark corner by one cheek on Juno. TWA and big perm still use the old
  ring-curl texture (switching to the coil texture is a one-line change).
- Clear materials: clear jewellery is one flat tint (painted details like a
  pendant star vanish); slap bracelet hidden under the sleeve cuff (was
  already so); swinging earrings export as solid in .glb.
- Clear vinyl jacket: darker bands at armpits/shoulders where sleeve and
  body plastic overlap; a hoodie's hood sits out over the collar at the
  back; long tops hang below its hem; kid's collar nearly invisible; PS1
  zip ~1 texel wide; no hood option; adds up to 270 tris
  (FacetBudget.clearLayer); only 4 trim colourways (wardrobe_test cap), the
  extras live in the Creator's "Ready-made" row.
- Cropped tops under the cropped moto jacket: the hem lacks its little
  flared under-lip; a small bar of neck skin by the moto lapel in 3/4 on
  Kei (collar matter).

## Dance backlog (on hold, owner 2026-12-06)

Left from the owner's notes; Fable only (Opus doesn't do moves well).
- Dance 25: retake from about 124-128 s of video3 (side-on, one shot);
  drop it if that isn't better.
- Dances 69/70: the hip sway the owner sent that video for is missing.
- Dance 44: no shoulder or upper-arm movement; check 45 and 46 too.
- Dances 57/58 (the fast hopping): cartoony versions beside the originals.
- Dance 64: slower spin, with a hop as they turn.
- Dance 68: smoother, more cartoony.
- Dance 59: exaggerates and the right arm flips; tone it down, or drop it.
- Flips the scan still finds: 44 (elbow), 59, 64, 68.
- Loop seams: cabbagePatch and breakCross still jolt in the hips.
- New moves from the tracked videos (catalogs in
  apps/puppet_stage/tool/mocap/NOTES_punches.md, NOTES_parkour.md,
  NOTES_sword.md): real punches, defence, hit reactions, the heavy
  knockdown (video14 1.0-4.5 s), wall run, vaults, sword moves.

## Other apps

13. **Waveform Painter and Ambience Machine** close on their own (while
    drawing; while using the menus). Every app now reports Android's reason
    and trace: wait for the next report, then fix the cause.
14. **Save Manager**: Switch, Switch 2 and Xbox 360 saves as folders (the PC
    session does this; the owner has a Switch 2 emulator), then the same in
    the Android save_kit / XMB, then PC game saves.

## Later

- SHELVED (owner, 2026-12-13): scrolls. Not a creator and not part of Books;
  doesn't fit the neo-future city / cyberpunk Dreamcast look. If a game ever needs
  one, make a single scroll prop then.

- (owner, 2026-12-08) Web version of the Character Creator (and maybe the suite)
  for the owner's web page: a couple of months out, once everything works
  properly, so it's ported ONCE. Needs browser storage instead of files and
  the Locker, browser gamepad input, and web versions of ~6 desktop-only
  files; about 3-5 h Opus.
15. ✅ part (2026-12-05: written in `apps/character_creator/EXPORTS.md`,
    checked by a test; the attach points and the design inside the .glb are
    proposed there, waiting for the owner's OK) Exports for games: one written standard for what an export contains,
    plus attach points (hand grip for weapons, seats for rides).
16. Weapons and vehicle creator, plus a small test yard to try things out.
    (owner, 2026-12-06) A suite of separate creator apps sharing the Asset
    Locker: Character Creator (people + rides), an Item Creator (swords,
    shields, bats, mics, bags; slots/colourways like ride_kit), cars later.
    Start with a basic sword and shield to hold plus game-action move groups
    in the Moves page: Combat (real punches from the owner's videos, kicks,
    block, dodge, hit reactions, heavy knockdown), Sword (ready, 3-hit combo,
    block, parry), Shield (block, bash, walk guarded), Skate (push, ollie,
    kickflip, grind, bail). Each move says what it holds.
    (owner, 2026-12-07) Combat/sword/shield/skate moves saved for the next
    time the owner has Fable; work so far paused on branch wt-mgroups
    Fork/spoon JRPG moves also paused: wt-utensilmoves 523cbb2 (7 drafted
    in moves_jrpg.dart; not in the creator copy, untested, ankles 27-47 deg
    up need trimming).
    (602af3c: 28 drafted moves in moves_action.dart, not compiled,
    registered, tested or rendered; poses from the NOTES catalogs only).
    Unique weapons with their own moves (owner, 2026-12-06): first a giant
    fork and a giant spoon (the owner's photo of big wooden wall-hanging
    ones only showed the idea: no tiki carving or wood decoration). Style
    them like a Dreamcast-era JRPG weapon to match the Character Creator:
    a proper weapon with a grip, guard and bold shapes and colours. They borrow the sword and spear moves (cuts, thrusts,
    blocks) and get some unique ones of their own (scoop, twirl, fork jab).
17. Not now (owner, 2026-12-06): gloves, tunic, armour, vest (more clothes
    aren't needed yet), scooters and bikes. No elf ears.
18. itch.io: (the parody tees were removed 2026-12-09, backed up on the Desktop);
    fix Waveform Painter's crash before it goes up.
19. Triage the owner's photo-model repo for Dreamcast-style conversion.
20. Room Creator: v1 built and merged 2026-12-08 (ROOM_CREATOR.md; rooms usable as Clip Studio sets). Building Creator still to do.
    - Mall rides (owner, 2026-12-09): NO sounds or music for rides; games that use them make their own sounds. Rides export motion, seats and light patterns only.
21. Vehicle Creator (owner, 2026-12-09; PLAN FIRST, not started): its own creator for motorised vehicles: cars, karts, boats, monster trucks, motorcycles... Kart size so characters/NPCs can sit in them; Mario Kart style but extreme customisation, Dreamcast look. Mix and match: any body on any chassis (a monster truck with a boat body is fine). Ride Creator keeps the non-motorised rides (skateboards, bikes, e-bikes, scooters). Same models serve a kart racer with unique NPCs, or a Micro Machines style game by making the world oversized (giant blocks) instead of shrinking the cars. Exports for games (seat spots, wheels, suspension, collision, boat waterline/prop); the creator is not the game. Later maybe a robot mode (transforming), after robots are planned. First bodies: the owner's RC boat pond concepts (Sheets/mall/chatgpt/rides_pack/09-11). Inspiration (owner): all the mall refs (rides, arcade cabinets: racer seat, pod, motorbike) as body/part templates; Diddy Kong Racing style car / hover / PLANE vehicle types later.
22. Modular game-asset creators, cheapest-for-the-most-effect first (owner, 2026-12-09; magic stays vape smoke): (1) Item & loot creator: potions (bottle x stopper x liquid/glow x label), chests/crates/barrels, keys, coins, gems, accessories (rings, amulets, charms). (2) More weapon families on the sword system (head x shaft x grip): axes, hammers, spears/polearms, staves, bows, guns/blasters, knuckles/claws. (3) Nature creator: trees (trunk x branching x canopy x leaves x season), rocks, bushes, flowers, crystals. (4) UI kit: JRPG windows, dialogue boxes, battle HUD, cursors. Later: armour pieces, building exterior generator, Monster Creator (biggest).
23. Insect Creator (owner, 2026-12-11; PLAN FIRST, not started): the first piece of a larger
    wildlife and foliage system. Easy, cool, low-poly bugs from a few sliders: number of body
    segments (ant = 3, up to cockroach and centipede), number of legs, and more. Covers anything
    bug-like: insects, spiders, crustaceans. Art is Fable's (models); plan with the owner first.
    Books item family started the same day (cloud session).
21. Clean the Claude stamps out of old commit history (planned cleanup).
21a. When GitHub is restored (a suggestion, not the owner's rule yet): cut
     automation volume (batch pushes, build only changed apps, fewer
     release copies); heavy automated CI may be why the account was flagged.
22. **Movie/cutscene maker** (a separate project, last on the list; Saturday
    or Sunday at the earliest): a full program for building environments and
    cutscenes and making short movies, even stop-motion style (build a room,
    put characters in it, pose and shoot). It takes every model the Character
    Creator makes: the Creator makes the assets, this tool puts them
    together. Start from what exists: Puppet Stage (sets, camera shots,
    stop-motion posing, music → MP4, Creator people from the Locker), its
    music video pipeline, and Rat-Quest's cutscene maker (another repo:
    read-only, copy what's useful). Pitch the plan to the owner first.
