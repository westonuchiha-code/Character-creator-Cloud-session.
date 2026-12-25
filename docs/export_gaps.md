# Export gaps: what the creators show that the exports do not carry

Audit of 2026-12-17, made by reading the code (nothing was changed). It covers
the Character Creator and the kits it uses (character_kit, car_kit, ride_kit,
room_kit, item_kit, monster_kit, vehicle_kit, engine3d) and Clip Studio.

"Export" means what a game gets: the `.glb` files, `<name>.clips.json`, the
equip set, the game pack, the item / vehicle sidecars, the Locker JSON kinds
and the PNGs (apps/character_creator/EXPORTS.md).

The rule this checks against (owner, 2026-12-17): everything made in the
creators must work in the exported files, in any game, in Clip Studio and the
movie maker. Anything that exists only on the creator's stage is a problem.

Sizes: **small** (a day or less, one file or two), **medium** (a few days,
several files, new tests), **big** (a new system, or a large change to the
export format).

## Where it stands (2026-12-19)

**Done:** gaps 1 to 14 (clips, knee bends, cloth bones, cars, seating, gear,
Clip Studio, faces, moving worn parts, shirt flap, all loadouts and hands, room
states, riding moves) and most of gap 15. Known bugs fixed: car engine bays,
wear_test lists, mushroom, arcade broken screen, GPU split figures.
Also done (2026-12-20): an equip set's bare body carries the face pictures
the Save menu asks for (was always the standard ones); the Save menu's
.glb export paints its face pictures on several cores (the same bytes).
Cloth exports: a long coat's file 23 MB to 14.8 MB (each clip's keys in
one view, repeated key lists written once), and the Save menu solves
the cloth and bakes a cloth figure's clips on several cores (long coat
91 s to 41 s on 4 busy cores; Juno, no hanging cloth, 6.8 s before
tonight to 4.7 s; the same bytes). The Start menu test's waits were 16
s, too short for Juno's export with every move already before tonight:
up to 3 minutes now.
PS1 look: two flat ground layers no longer speckle far off (a ground
layer's snapped corner takes its own plane's depth where it lands;
engine3d `gpu_renderer_test`: a road over grass, 4 views, 2 sizes, no
grass through it, was up to 22,000 pixels).

Colour variants (master list step 5): a character's .glb carries 2, 4
or 8 recoloured sets of it, a monster's every colourway of its kind
(KHR_materials_variants, extras.colourVariants; EXPORTS.md, Colour
variants; tested on every base and kind).

Equip set cloth: a long coat's (buttoned and open), a skirt's, tassets'
and a top's tail pieces carry their own cloth bones
(`cloth_<slot>_<panel>_<chain>_<row>`, listed in equip.json's
`clothBones`) and, per clip of the body, a cloth-only clip of the same
name, solved as the creator solves them on the outfit; EXPORTS.md, Equip
set, says how a game adds the bones and plays the clips together. Found
on the way: a buttoned long coat's piece had no skirt at all (worn as a
top, its skirt was cut off at the hem); fixed in equip_pieces.dart. Test:
`equip_cloth_test.dart` (every base, four garments, files read back and
put together as a game does: within 1.6 mm of the stage).

Kneeling flare (part): when kneeling (hips near the heels, a knee by the
floor, no seat), cloth below the hips that nothing holds up comes down
onto the legs or the floor, only as far as no link, cell or edge of the
garment goes further into a leg or stretches more than before (cloth.dart,
step 4 of the solve; the exports carry it, being the same solve). Long
skirts in seiza, dogeza and kneel stand off up to 3.5 cm less, nothing
worse in the skirt-legs, manners or cloth-probe measures (every base,
long coat, long skirt, tassets, 9 moves; standing, running and kicking
untouched: the pass only runs kneeling). Tried first and dropped, each
worse somewhere: a plain floor drop, a drop held to the legs' clearance,
never raising a point, per-link clearance, a kneel-only drop with the
links' room kept.

Worn icons: the claw clip, printed headband and chunky plastic rings say
which way their icon sees them (`AccessoryPart.iconView`, listed on the
item in equip.json as `iconView`); the headband's icon draws both its
sides, its whole loop (`iconBothSides`); the chunky rings stay boxes
from every angle (no hole in their model; the owner keeps the model as
it is); skater shorts lost their knee bits
(the bare body's skin colours are read across every triangle, not at
four points, so the knee's shading counts as skin).

**Being fixed now:**
- Legs clipping through skirts and long coats in kicks, jumps, sits and crouches (cloth agent, top priority).
- Kneeling flare, the rest: a long coat's sides in seiza still stand off (its cloth grid is coarse: any drop so far took cloth into the calves), and a long coat in a low squat (the floor pass made squats worse, so it runs only kneeling) (cloth agent).
- Potion drinking: wrist angle, stretched arm, bottle not at the mouth, bottle through the hand (owner rejected; redone with a fist grip, waiting for review: see the drinkPotion entry under Known bugs).

**Still open:** nothing besides the above.

**Parked for the owner:** the Gentle (Classic) renderer gets smoothed edges
under Impeller; both fixes cost more than the problem.

---

## Part 1. Gaps, most missed first

### 1. Exported clips skip the arm room and most of the hand fitting the stage does

- **What it is.** Every move the stage plays goes through `buildClip`, which
  gives the arms room from the body (`spaceArms`: a fore arm is never
  through a wide jacket or belly; a hand on the hip rests on the hip's
  surface) and fits the hands to this figure (`placeHands`: a mic or bottle
  at the lips, clapping hands meeting flat, folded arms lying on each
  other, a two-handed sword grip going round the head, hands on the thighs
  when kneeling, the hips raised so thick legs and big shoes stay out of
  the floor). All of these measure the figure's **skin**. The stage plays
  moves on the real character, which has its skin. The export bakes every
  clip on a **bare skeleton without skin** (`facetRig(model)`), except the
  manners and climbing moves (`skinned: true`).
- **Where.**
  - `apps/character_creator/lib/src/glb_moves.dart:526` (`rigFor`: skin
    only for `mannerIds` and `climbIds`); `:199` (`facetRig`).
  - `apps/character_creator/lib/src/moves/spacing.dart:74` (`_measure`
    reads skinned meshes), `:356` (no skin: `room.slabs.isEmpty`, the clip
    is left as keyed).
  - `apps/character_creator/lib/src/moves/hand_place.dart:203` (`_skinOf`),
    `:245` (`_lips`: falls back to a guess), `:317` (`_Arm.thick`: a
    guess), `:791` (`_clap`: guessed hand size), `:1070` (`_grip`: returns
    without doing anything), `:1695` (`_kneelOnFloor`: "on a figure without
    skin the moves' own grounding stands").
  - `apps/character_creator/lib/src/stage.dart:540` (the stage's rig is
    the real character, `c.root`).
- **What a game gets now.** For most clips (every battle and field move
  that is not a bow or a climb): the arms as keyed, not spaced for this
  body, so on a chunky body or a wide jacket fore arms can pass through
  the body. These clips differ from the stage in their hand fitting:
  `kneel` (no hands on the thighs, no lift for thick legs; this is the clip
  EXPORTS.md says to play before `seizaBow` and `dogeza`, so the hips can
  jump between them), `squatLow`, `leanWall`, `clap`, `victoryClap`,
  `swordCut` (no keeping the grip round the head), `drinkPotion`,
  `victoryMic`, and the vape spells (`vapeCast`, `vapeCastBig`,
  `vapeHeal`, `vapeSummon`: lips guessed from the hips height). The equip
  set's bare body clips are made the same way (and fitted to the bare
  body, not to clothes put on later).
- **What it should get.** The clips exactly as the stage plays them on
  this character.
- **How to carry it.** Bake every clip on the skinned rig
  (`facetRig(model, skinned: true)`), as the manners already are. No format
  change: the joints' keys change. Add a test that compares each exported
  clip, key by key, with the stage's `buildClip` on the instantiated
  character. (Export time grows; worth measuring.)
- **Size.** Small to change, medium with the test and the time check.
- **Note.** No current test compares exported clips with the stage's
  (`apps/character_creator/test/glb_moves_test.dart` checks names, extras
  and that engine3d reads them back).

### 2. Knees and hips: the stage bends the skin round the joint, the export does not

**Done (2026-12-18).** Way (a): three helper joints at each hip and knee
(`bend_<child>_25|50|75`, 12 a figure), keyed in every clip, the points
between two leg joints weighted on them (a knee only a quarter on them,
the rest blended as before: wholly on them, a chunky figure's knee went
through the floor kneeling; none at the ankles, which pushed the shoe's
collar through it); the stage uses the same helpers. Extras `legBends`. Equip-set garments get the helpers too (no
cloth bones). See docs/cloth_design.md, EXPORTS.md (Cloth bones and leg
bends).

- **What it is.** `FacetSkin` (`legs: true`) moves every point of the body
  and the trouser hems that follows two leg joints round the arc between
  them, instead of the straight blend plain skinning uses. A knee bent right
  up (kneeling, sitting, crouching, jumping, climbing) keeps its round
  shape; with plain skinning it folds flat and the trousers collapse into
  slabs. This is on every character and every move with a bent knee, not
  only long clothes.
- **Where.** `packages/character_kit/lib/src/facet/drape.dart:92`
  (`_legParent`), `:96` (`FacetSkin`), `_bend`;
  `packages/character_kit/lib/src/facet/character.dart:864`
  (`bending = {'body', 'hem'}`).
- **What a game gets now.** Plain linear skinning (the `.glb`'s skin and
  weights): knees and hips pinch in deep bends.
- **What it should get.** The same shape as the stage.
- **How to carry it.** Any of these: (a) helper joints (a knee and a hip
  helper each side, half-way turns) added to the skeleton with weights
  moved onto them, and their rotations keyed in every clip, so any engine's
  plain skinning matches; (b) corrective blend shapes (morph targets) per
  knee and hip, with the weight per frame keyed in each clip (glTF `weights`
  channel); (c) write it in the docs as dual-quaternion skinning for engines
  that have it (Godot and three.js do not by default). (a) is the most
  portable.
- **Size.** Medium.

### 3. Long coats, skirts, tassets and the shade under hems: draped only on the stage

**Done (2026-12-18).** Way (a), with new chains: each hanging panel has
cloth bones (`cloth_<panel>_<chain>_<k>`, under `hips`) the same solver
(`facet/cloth.dart`) places on the stage and, keyed every frame, in every
clip of the export (the car seats' clips on the cabin floor); the old
`coat_*` sway chains are gone from cloth. Extras `cloth` list the chains
and the legs' and feet's capsules for a game's own live cloth.
`cloth_moves_test` checks the file against the stage on every base. The
equip set's pieces have it too (their own cloth bones and clips).

- **What it is.** `FacetSkin` with `drape` hangs each point of a skirt, a
  coat's tail, glass tassets and the shade under their hems from the hips
  down its own line, clear of the thighs, shins and floor: kneeling or
  sitting, the cloth lies on the legs and falls from the knees, and what
  reaches the floor spreads on it (commit 393a7d2).
- **Where.** `packages/character_kit/lib/src/facet/drape.dart:207`
  (`_hang`); `packages/character_kit/lib/src/facet/character.dart:862`
  (`hanging = {'skirt', 'tail', 'shade', 'clear:bottom'}`). EXPORTS.md
  ("Animations", after the manners table) already says the `.glb` does not
  have it.
- **What a game gets now.** The cloth on plain skinning: in sitting,
  kneeling, bows and climbing, skirts and coat tails go through the legs
  and the floor or stretch (the "long skirt over trousers" the owner saw on
  the climbs). The equip set's skirt and coat pieces are the same. The
  `coat_back` / `coat_front` swaying chains are there, but unkeyed: a game
  must run its own spring physics, and a spring does not know about the
  legs or the floor.
- **What it should get.** The cloth where the stage puts it, in every clip.
- **How to carry it.** Solve the drape at bake time and key the result:
  either (a) key the existing `coat_*` chains (and add `skirt_*` chains
  round the hips, front, back and sides) in every clip so the cloth follows
  the solve; or (b) a vertex-animation sidecar or morph targets per clip
  (exact, but large). (a) keeps files small and still lets a game layer its
  own springs on top. This is the job MASTER_LIST step 3a describes
  (clothing that works in every move); the export side should be part of
  it.
- **Size.** Big.

### 4. Car game data is built but never written to the car's file

**Done (2026-12-17).** 760998b (game data, seats, engine bay, lit lamps, underglow; people seated from the files), 6114a00 (glass reads back see-through, Retro Coupe engine under its lid).

- **What it is.** `CarModel.gameData` has the seats (hip point, cushion,
  driver, row, half width, recline, how far it can drop and recline, the
  tallest person it takes), the drivetrain and driven wheels, the engine
  (cylinders, power class, sound class, bay box), mass and centre of mass,
  every lamp (kind, side, position, direction, colour), the underglow and
  dash glow, and the livery (number, plates, wear, dirt). It is tested
  (`packages/car_kit/test/lights_test.dart`, `interior_test.dart`,
  `engine_test.dart`, `livery_test.dart`) and the car stage uses the lamps
  for its night scene.
- **Where.** `packages/car_kit/lib/src/model.dart:294` (`gameData`);
  `packages/car_kit/lib/src/glb_export.dart:341` (the file extras: no
  `gameData`); `apps/character_creator/lib/src/cars/car_stage.dart:399`
  (the stage reads `lightsData`). Nothing else in the app reads it.
- **What a game gets now.** Only the mesh, opening parts, wheels (with
  `steer`, no radius or `drive`) and `design`. No seats, no pedals, no
  steering wheel, no lamp positions, no mass, no collision. Vehicles
  (vehicle_kit) do get all of this (seats, pedals, steering wheel, wheel
  radius, collision boxes, lights, mass), so cars are behind vehicles.
- **What it should get.** The same game data as vehicles, in the `.glb`
  extras and a `<name>.car.json` sidecar (and the game pack's sidecars).
- **How to carry it.** Write `gameData` into the extras (turned to the
  file's +Z axes) and as a sidecar; add empty nodes `seat_<id>` (hips),
  `steering`, `pedals`, `headlight_N` / `taillight_N`, as vehicles have;
  add `radius` and `drive` to the wheels; add collision boxes.
- **Size.** Small (data exists); medium with collision boxes and the docs.

### 5. Car seating, seat settings and flattened hair: live only

**Done (2026-12-17).** 760998b (game data, seats, engine bay, lit lamps, underglow; people seated from the files), 6114a00 (glass reads back see-through, Retro Coupe engine under its lid).

- **What it is.** `seatCharacter` measures a person (`Sitter.of`), sets the
  seat (slide, drop, recline), poses them (`seatedPose`: hips on the seat,
  back on the backrest, feet on the pedals, hands on the wheel) and presses
  tall hair flat against the roof lining, back glass and sides
  (`flattenHair`).
- **Where.** `packages/car_kit/lib/src/seating.dart:843`;
  `packages/character_kit/lib/src/facet/hair_flatten.dart:56`. Used by
  Clip Studio's chase tool (`apps/clip_studio/lib/src/drive.dart:583`) and
  car_kit's tests; the Character Creator has no seated view.
- **What a game gets now.** Nothing: no seat nodes or seat limits in the
  car file (gap 4), no sitting-in-a-car clip in the character file
  (`sitChair` is a chair), no flattened hair.
- **What it should get.** A game puts any exported character in any
  exported car's seat and they sit right, hair under the roof.
- **How to carry it.** (a) Car side: the seat data of gap 4 plus the
  cabin's headroom profile (`headroomAt`, back glass, side limits) as
  extras, so a game can fit seats itself; (b) character side: a
  `sitCar` clip family (driver: hands on a wheel at the given height;
  passenger) baked with `seatedPose` for a seat given as parameters (hip
  height over the heel point, wheel reach), and a `mesh_hairFlat` (as
  `mesh_hairFree`) for low roofs; or (c) a "car crew" export that writes
  the character's seated clip and flattened hair for one chosen car. (c)
  is exact; (a) + (b) work for any pair.
- **Size.** Medium to big.

### 6. Cars: no engine bay, no lit lamps, no underglow in the file

**Done (2026-12-17).** 760998b (game data, seats, engine bay, lit lamps, underglow; people seated from the files), 6114a00 (glass reads back see-through, Retro Coupe engine under its lid).

- **What it is.** The stage draws the engine bay when the bonnet (or engine
  cover) opens, switches the lamps to their lit look (`CarModel.litPage`)
  and draws the underglow on the ground.
- **Where.** `packages/car_kit/lib/src/glb_export.dart:45`
  (`carExports`: `!p.bay && !p.ground`); `packages/car_kit/lib/src/lights.dart`
  (lit page, lamp kinds); EXPORTS.md "Cars" ("Not in the file").
- **What a game gets now.** A bonnet node that opens on an empty hole (the
  exact thing the owner asked to avoid), lamps that are always unlit, no
  underglow.
- **What it should get.** The bay under the bonnet; lamps a game can light.
- **How to carry it.** Export the bay pieces under their own node
  (`bay`, `extras.shownWhenOpen: "bonnet"`), the lit page as a second
  texture with each lamp piece flagged (`extras.lamp: head/tail/brake/
  indicator/fog`, its lit texture index) or as separate lit lamp meshes, and
  the underglow as a flat quad node (`extras.underglow`, hidden by default).
- **Size.** Medium.

### 7. Gear is put away on the stage for some moves; the clips do not say so

**Done (2026-12-18).** Every clip's extras say `gear: "held" | "stowed"`
(and `clipSet.gear` lists the move ids), written from the stage's own rule
(`moves/gear_state.dart` `gearStowed`, which the stage now calls); `carSeat_`
clips are `stowed`; Clip Studio hides the gear per clip. Tests:
`apps/character_creator/test/gear_flag_test.dart`,
`apps/clip_studio/test/export_figure_test.dart`. EXPORTS.md walk/run/idle
text now agrees with the stage. The original gap, for the record:

- **What it is.** The stage stows the carried weapons for every move the
  loadout does not play (`gearSafe` false): dances, waves, emotes,
  `drinkPotion`, sitting, bows, and every field move tagged `unarmed`
  (walk, run and idle included, since `weaponClassOf` tags only battle
  moves). The export bakes the same moves posed for the gear (`gearMove`)
  and writes no flag.
- **Where.** `apps/character_creator/lib/src/stage.dart:569` (`_stow`),
  `:589`; `apps/character_creator/lib/src/moves/gear_moves.dart:214`
  (`gearSafe`), `:95` (`weaponClassOf`); `glb_moves.dart:262`
  (`bakeGlbClip` always applies `gearMove`).
- **What a game gets now.** A sword parented to `grip_R` stays in the hand
  in every clip, including dances and bows, where the stage hides it.
  (EXPORTS.md says walk, run and idle carry gear clear of the body, which
  disagrees with the stage putting it away; one of the two should change.)
- **What it should get.** Per clip, whether the gear is shown.
- **How to carry it.** A clip extra `gear: "held" | "stowed"` (and the
  list in `clipSet`), written from `gearSafe`; optionally a `back` /
  `hip_R` stowing place, since those attach points exist.
- **Size.** Small.

### 8. Clip Studio cannot use exported characters (or most other exports) as the creator shows them

**Done (2026-12-18).** Clip Studio now reads the export standard
(`apps/clip_studio/lib/src/export_figure.dart`, `thing_figure.dart`,
`exported.dart`):

- A character `.glb` plays its own clips by name (`own:<clip>` passes the
  move check; a move named plainly picks `<move>@<loadout>` first), swaps
  its `faces` by name (blink, lip sync, moods, mood talking), swings its
  `swayChains` (a damped spring per chain from its settings) and hangs its
  gear (`grip_R`, `grip_L`, `shield_L`, at the file's `gearScale`) and
  props (shown only in each clip's `props` windows). Gear comes from
  files named in the recipe (`"gear"`) or, for a design, from its
  carried loadout.
- A Creator design (Locker preset or file) goes through the same export
  in memory (`facetGlbAllMovesJob`), so it gets every Creator move and its
  carried weapons.
- The engine's glTF loader now reads baked light (`COLOR_0`) and nearest
  samplers, so every export looks as the creator shows it.
- Room `.glb`s (and Locker room models) load as sets from their
  `glbDesign`; rides and bulbs run (`animateRides`).
- Cars, rides, items, weapons, monsters and vehicles load from `.glb` or
  design (exported in memory) and stand, drive and play their clips; cars
  work in scene recipes, with characters in their seats
  (`"seat": {"in": ..., "seat": ...}`, car_kit's `seatGlbCharacter`). The
  app's cast picker lists them by kind.
- Tests: `apps/clip_studio/test/export_figure_test.dart` (poses, faces,
  gear and props read from the file, on all 11 bases),
  `export_cast_test.dart`, `car_scene_test.dart`, `library_kinds_test.dart`;
  `packages/character_kit/test/glb_baked_light_load_test.dart`.

**Left:** gear per clip (gap 7: recipes put `"gear": []` for drinking and
seated shots meanwhile); vape
`events` from an exported clip do not yet start Clip Studio's smoke and
summon effects (that needs `lib/src/fx_stage.dart`); the chase tool still
builds its cars live from the design; Puppet Stage's built-in people keep
Puppet Stage's moves (they are not exports).

### 9. Faces: moods at one strength, no mood blink, one talking mouth per mood

**Done (2026-12-18).** The character `.glb` now carries each mood
blinking in its own face through the in-between lid levels
(`mood_<name>_lids50` ... `mood_<name>_blink`, frame by frame in
`faces.moodBlink`), talking with every lip-sync mouth
(`mood_<name>_mouthA` ..., `faces.moodLipSync`), each mood at 50%
(`mood_<name>@50`, `faces.moodStrengths`), and `faces.timing`
(`blinkEvery`, `blinkPhase`, `blinkLength`, `moodBlinkLength`,
`blinkLevels`, `talkRate`, `talkCycle`, `moodTalkCycle`). Which sets go
in is an option (`FaceSets`: small / standard, the default / full;
the Creator's Save menu "Faces in .glb"): standard adds about 0.8 MB to a
~10.7 MB Creator export. The stage and the file share one timing
(`packages/character_kit/lib/src/facet/face_sets.dart`: `moodFaceAt`
moved there from the creator). Clip Studio blinks and talks in a mood
from the file and picks the nearest strength. Emotion clips'
`face: mood_<name>` / `faceTalk: mood_<name>_talk` are in every set.
Tests: `packages/character_kit/test/face_sets_test.dart` (the file's
pictures for each moment = the stage's `faceAt` / `moodFaceAt`, all 11
bases), `apps/clip_studio/test/export_figure_test.dart`; sheet:
`apps/character_creator/tool/mood_blink_sheet_test.dart`.
**Left:** talking while a blink frame shows uses the blink frame (the
mood's own mouth) for those 0.2 s, where the stage shows both; the
part strengths blink and talk only with the Full option.

- **What it is.** The stage shows a mood at any strength (Mood page
  slider, `setMood(mood, strength)`), blinks inside a mood through
  in-between lid levels (`blinkLevels` 0.5, 0.125, 0, 0, 0.25, 0.625) and
  talks in a mood by cycling several mouth shapes (`talkCycle`, 6.5 a
  second). The idle face blinks every 3.7 s for 0.12 s and talks at 6.5
  changes a second.
- **Where.** `apps/character_creator/lib/src/mood_preview.dart:34`
  (`moodFaceAt`); `packages/character_kit/lib/src/facet/emotion.dart:46`
  (`blinkLevels`), `:50` (`blinkOpen`);
  `packages/character_kit/lib/src/facet/character.dart:635` (`faceAt`).
- **What a game gets now.** Each mood at 100% only, one talking picture per
  mood, and one blink picture with neutral eyes: blinking in a mood snaps
  to the neutral face (brows, tears and blush vanish for a frame). Timing
  is described loosely in EXPORTS.md ("about 0.15 s every few seconds"),
  not in the file.
- **What it should get.** Mood blinks, mood talking with the lip-sync
  mouths, the half-shut blink frames, and the timings as data.
- **How to carry it.** More face pictures by name: `mood_<name>_blink`
  (and one half-shut frame), `mood_<name>_<mouth>` for the five lip-sync
  mouths (or a smaller set), optionally `mood_<name>@50`; `faces.timing`
  extras (`blinkEvery`, `blinkLevels`, `talkRate`). Each picture is
  64-256 px, so the cost is file size: a flag to choose which sets.
- **Size.** Small to medium.

### 10. Moving parts of what is worn are frozen at rest

**Done (2026-12-19).** Each moving part is an unskinned node
`mover_<name>` on its pivot under its joint, holding its mesh, with
extras `{mover, joint, pivot, axis, rate, phase, length, slot}`; spin and
bob keyed in every clip (looping clips: rounded to whole turns); springs
and hangs are one-joint chains in `swayChains` with the stage's spring as
numbers (`spring: {frequency, dampingRatio, idleSway, bodyUpright}`; the
constants shared with the stage in character.dart). Equipment .glbs: the
same nodes under their pieces, a one-turn loop animation per spin or bob
(`moversAtRest` is gone). Loose locs are no longer swayed by the hair
chains (their own chains now). Tests:
`packages/character_kit/test/mover_export_test.dart` (every base, file
vs stage under 1 mm); sheet `apps/character_creator/tool/movers_sheet_test.dart`.
**Equip set: done (2026-12-19, abe3391).** **Root:** `equip_pieces.dart`
merged each item's movers into the piece's own triangles, so the
exporter could not tell them apart. Now `EquipPiece.movers` records each
mover's triangle run, and the equip set writes them as `mover_<name>`
nodes on their pivots (under the joint, or under `piece_<attach>`), with
the same extras, `depthBias`, looping animations, `swayChains` and file
`movers` as the character file. Test: `equip_movers_test.dart` (every
base); `equipment_export_test.dart` now expects movers as plain nodes.
**Left:** springs and hangs are not baked into clips (a game's physics
swings them, as the swaying bones).

- **What it is.** Movers (`FacetMover`): a propeller cap spins, things bob,
  antennae and dangling earrings spring and hang after the head
  (`MoverKind.spin`, `bob`, `spring`, `hang`), every frame on the stage
  (`FacetCharacter.animate`).
- **Where.** `packages/character_kit/lib/src/facet/character.dart:1003`
  (`_Moving.update`); `packages/character_kit/lib/src/facet/gltf_export.dart:105`
  and `:222` (movers merged into `mesh_hair` / the gear page at rest).
  Equipment `.glb`s say `moversAtRest`.
- **What a game gets now.** Still geometry merged into the hair or gear
  mesh, skinned to the joint: nothing spins or swings, and nothing says
  what should.
- **What it should get.** Each moving part as its own node on its pivot,
  with what it does.
- **How to carry it.** One node per mover at its pivot (child of its
  joint), `extras: {mover: spin|bob|spring|hang, axis, rate, phase,
  length}`; spin and bob can also be keyed into every clip (they are pure
  functions of time). Springs and hangs fit the swaying-bones scheme (a
  one-joint chain with stiffness and damping).
- **Size.** Small to medium.

### 11. A shirt tail's front flap does not lift with the thighs

**Done (2026-12-18).** `tailHinge` is a real joint (child of `hips`),
keyed in every clip from `tailSwing`; a long tee's tail also hangs on
cloth bones (panel `tail`).

**Open (2026-12-18): kneeling flare.** In seizaBow and dogeza a long
coat's front edges and side panels, a long skirt's and tassets' sides
stand out sideways at knee height, 6-15 cm over the floor with nothing
under them (manners_moves_test "cloth stands off", limit 5.5 cm; worst
on the Mini frame), on the stage and in the file alike. Partly fixed
(each bone's floor lift no longer counts its corners' places along the
chain: long skirt 11.6 to 7.8 cm); what is left is cloth bridging the
gap between two thighs or two heels, and a bowed skirt's front walking
down between the thighs (docs/cloth_design.md, weak spots).

- **What it is.** A top whose tail front is a flap hinged at the hips
  (`TailHinge`) swings up out of the thighs' way as they lift
  (`_TailSkin`, `tailSwing`).
- **Where.** `packages/character_kit/lib/src/facet/character.dart:421`;
  `packages/character_kit/lib/src/facet/gltf_export.dart:405` (the hinge
  joint is written as the hips).
- **What a game gets now.** The flap fixed to the hips: in sitting,
  climbing, high kicks and knee-up runs the thighs pass through it.
- **What it should get.** The flap lifting as on the stage.
- **How to carry it.** Write the hinge as a real joint (`tailHinge`, child
  of `hips`) and key its rotation in every clip from `tailSwing`.
- **Size.** Small.

### 12. Only the character's own loadout is exported, and the hand is fixed

**Done (2026-12-19).** Hands: `mesh_body` has none; each shape (open,
fist, claw) is `mesh_hand_<L|R>_<shape>`, skinned to the hand and fore
arm; the own ones on skin 0, the rest hidden (`KHR_node_visibility`) and
on a second skin `<name>_hiddenHands` whose hand and fore arm joints are
scale-0 nodes at the wrist, so plain viewers show only the own hands;
extras `hands` says how to switch (visibility + skin). No new skin
joints. Each clip's extras `hands` ({L, R}; a fist where it holds a prop:
drinkPotion R fist) and `carry` (gear by attach node). The stage switches
the same shapes with no rebuild: `FacetCharacter.setHandShape(side,
shape)`. Loadouts: the Save menu's "All loadouts in .glb"
(`glbAllLoadouts`) writes every other loadout's `<id>@<loadout>` clips,
the vape spells as `<id>@vape`, posed on the bare figure, listed in
`clipSet.allLoadouts`. Tests: `packages/character_kit/test/hand_export_test.dart`,
`apps/character_creator/test/glb_hands_loadouts_test.dart`.
(2026-12-24: the hand set replaced these three: ten mitts and four optional
gesture hands, the claw now called the cup; app EXPORTS.md "Hands".)
**Left:** the equip set's bare body keeps its open hands in
its `hand` zones and its own loadout's clips; a game that hides the gear
for a stowed clip keeps the clip's named hands (the stage keeps the fist).

- **What it is.** The stage plays a character with whatever it carries
  (change the gear, the moves change). An export bakes one loadout: the
  plain clips as carried and `@<loadout>` variants for that loadout only;
  the hand mesh is built as a fist (sword), claw (vape) or open hand
  (`FacetModel.holding`) for good.
- **Where.** `apps/character_creator/lib/src/render.dart:26`
  (`buildModelJob`), `:50` (`_facetGlb`); EXPORTS.md "An export writes the
  variants of the character's own loadout".
- **What a game gets now.** A game whose equip screen changes a sword for
  two swords, a shield or bare hands has no clips for the new loadout, and
  a hand shape that no longer fits.
- **What it should get.** Every loadout's variants (opt-in) and hands a
  game can switch between.
- **How to carry it.** An "all loadouts" option writing `@<loadout>`
  variants for every loadout (the naming already allows it). Hands: owner
  (2026-12-18): "we don't really need hands that open and close we already
  have a hand that's open and a hand that's a fist which we can just switch
  in between, they don't need like extra frames showing them opening and
  closing ... if you wanted to make extra hands like that [a finger gun,
  pointing] that's fine but we don't need to like make animations for the
  hand ... keeping it simple is best since we're going for that sort of old
  school look." So: the existing hand shapes (open, fist, claw) as separate
  hand meshes in the file, shown/hidden by switching, named in extras, and
  a clip names which hand it uses. No hand animation, no in-between frames,
  no morph targets. Extra hand shapes (pointing, finger gun) only where a
  pose needs one.
- **Size.** Medium.

### 13. Room objects: only the state they were saved in is drawn

**Done (2026-12-18).** Every look an object has is in the file: the
parts each look adds or paints its own way under `<id>_look_<n>`
(`extras: {look, shownWhen}`), the looks not shown hidden
(`KHR_node_visibility`); glow parts flagged (`extras: {glow, glowIn,
materials, materialOn, materialOff}`) with both materials, `glow[:<id>]`
and `dim[:<id>]`; the object's `extras.switch` lists its looks, `glowIn`,
`openIn`, `runningIn`. `buildRoomModel(allLooks: true)` builds the same
nodes and `RoomView.setLook` switches them; Clip Studio's recipes switch
`{"object": id, "state" | "look" | "alt"}`. Tests:
`packages/room_kit/test/room_states_test.dart` (every type with looks, in
every look, has the Creator's triangles and materials),
`apps/clip_studio/test/room_states_scene_test.dart`; sheet
`packages/room_kit/tool/room_states_sheet_test.dart`. Also fixed on the
way: `COLOR_0` now bakes the Room Creator's own light (it was a flatter
light of its own, so rooms read paler); the brightest tops still clip at
white in the file (the Creator lights them above full white, `COLOR_0`
stops at 1). An arcade cabinet's `broken` draws as `off` in the Creator
itself (see Known bugs; fixed 2026-12-18: a cracked dead screen).

- **What it is.** A room object's look follows its state live: a light's
  glow on or off, a `swap` object's `alt` look, `look` states with parts of
  their own (`ShapePart.inLooks`: a plate's topping, food looks), an arcade
  cabinet `broken`.
- **Where.** `packages/room_kit/lib/src/build.dart:1408` (`_inLook`),
  `:1432`, `:1503`, `:1521` (glow or dim by state);
  `packages/room_kit/lib/src/glb_export.dart:107` (a light that is off is
  written with the plain texture, darkened).
- **What a game gets now.** The extras list every `state` and `states`,
  but the meshes and materials are only those of the saved state: turning
  a light on, flipping `alt` or changing a look has nothing to show.
  (Doors, lids, drawers and ride parts are fine: their pivots and angles
  are there.)
- **What it should get.** Each state's look, switchable.
- **How to carry it.** Write every look's parts, each under a child node
  `look_<n>` / `alt` with `extras.shownIn: [states]`, and a light's glow
  parts flagged (`extras.glow`) with both materials (`glow:<id>` and
  `tex:<id>`) in the file.
- **Size.** Medium.

### 14. No riding moves for rides

**Done (2026-12-18).** Every character's game .glb has riding clips (group
`ride`: `rideStand`, `ridePush`, `rideCruise`, `rideOllie`; no sit-ride,
skateboards have no seat), one set per deck stance class
(`rideStand_s80`...), with `rideFeet`, `rideDeckY`, `rideTurnDegrees`,
`rideSpeed`, and the ollie's `rideBoard` lift/pitch and `rideEvents` in
their extras. Ride files now carry `footZones` and `stance`; the feet are
the character's own stance inside the zones (ride_kit `stance.dart`). The
Ride Creator's Rider page plays them; Clip Studio stands a character
export on a ride export (`"ride"` in a cast entry). Tests:
`apps/character_creator/test/ride_moves_test.dart`, `ride_export_test.dart`,
`packages/ride_kit/test/stance_test.dart`,
`apps/clip_studio/test/ride_glb_test.dart`. EXPORTS.md "Riding".

- **What it is.** Rides export foot points (`frontFoot`, `backFoot`,
  `tailFoot`) and a seat, but no character clip stands, pushes or sits on
  a ride. The only rider pose is the posters' (`shootRider`, a crouch).
- **Where.** `packages/ride_kit/lib/src/glb_export.dart`;
  `apps/character_creator/lib/src/posters/poster_shoot.dart:482`.
- **What a game gets now.** Nothing to play on a skateboard or scooter.
- **What it should get.** Riding clips that put the soles on the foot
  points (unsure whether the owner wants this now; it is a missing feature
  more than a stage-only one).
- **How to carry it.** A `ride` clip group (stand, push, roll, ollie,
  sit-ride) baked per character, with `rideFeet` extras matching the ride
  file's foot points.
- **Size.** Medium to big.

### 15. Small ones

| What | Where | A game gets now | How to carry it | Size |
|------|-------|-----------------|-----------------|------|
| **Done (2026-12-19, 183fd5b).** Wrist balls (the small ball that fills the bend between fore arm and hand) | `packages/character_kit/lib/src/facet/character.dart:968`, `:1078` ("Not part of the model") | a hard kink at bent wrists | export it as a mesh skinned to `lowerArm`/`hand` (a few dozen triangles) **Done:** **Root:** the ball was built only while the stage was set up (`instantiateFacet`), outside the model, so no export could see it. Now it is part of `FacetModel` (`wristBalls`, `wristTriangles`; not in `triangleCount`, the parts' budget), the stage hangs it from there, and the .glb writes `mesh_wrist_<L\|R>` on skin 0, on the fore arm alone (as the stage's node; its middle is the hand joint, so the hand bends about it), in the material of the part it wears (`extras.wears`). Test: `wrist_export_test.dart` (every base, bare arms and sleeves: the file corner for corner as the stage, and posed with the wrists bent hard, read back by engine3d); sheet: `apps/character_creator/tool/wrist_sheet_test.dart`. | small |
| **Done (2026-12-18).** Item floaties' motion | `packages/item_kit/lib/src/model.dart:241` (`floatieAt`: drift speed and phase from a seed, the liquid's volume, shake bounce); `glb_export.dart:206` (only the motion's name) | `extras.motion` and nothing to move them by | add the liquid volume (`lo`, `hi`, radius profile), `seed`, speeds; smoke's spin rate (0.7 rad/s) **Done:** `extras.floatRoom` (lo, hi, profile, rMin, ball), `smokeSpinRadPerSec`, and each node's `extras.motionData` (seed, speed, phase, hopScale); test `item_kit_test.dart`. | small |
| **Done (2026-12-18).** Item node extras overwrite | `packages/item_kit/lib/src/glb_export.dart:204-209` | a piece with both `motion` and `carrier` keeps only `carrier` (unsure it happens) | merge into one `extras` map **Done:** it could happen (two `extras` keys in one literal); now one merged map (`itemNodeExtras`); tested. | small |
| **Done (2026-12-19, 85fe0dc).** Clear plastic and glass look | `packages/character_kit/lib/src/facet/gltf_export.dart:314` | plain alpha blend, untextured; engine3d's `Surface.clear` multiplies the tint and adds cover, edge and glints | write the `Clear` values (tint, cover, edge, shine) in the material's extras; keep the page texture **Done:** **Root:** the stage chose each see-through part's page and look inside `instantiateFacet` (local code), and the exporter wrote its own guess (the tint alone). Now the choices are shared (`facetClearOnGear`, `facetClearPage`, `facetClearLook` in character.dart), and every `clear_<slot>` material and the jacket's `plastic` carry the page the stage shows through the tint as `baseColorTexture` and `extras.clear` (`kind`, `tintId`, `color`, `tint`, `cover`, `edge`, `shine`, `page`: the car files' keys, which engine3d's reader already draws). EXPORTS.md "See-through parts". Test: `clear_export_test.dart` (every base, every see-through slot and the jacket, also read back). Equipment and equip-set pieces: done too (abe3391): their `clear` material carries the page (when the stage shows one) and the same `extras.clear` (`page`: `equipment` / `piece`); test `equip_movers_test.dart`. | small |
| **Done (2026-12-18).** The PS1 look | engine3d `RenderOptions` (low resolution, wobble, fog, draw distance) | only `look` and `textureFilter` | a `render` block in extras / a section in EXPORTS.md with the look's numbers, so a game can match it **Done:** `extras.render` from engine3d's `renderLookJson`, written by the item, car, monster, room and vehicle exporters; EXPORTS.md section 6. Character, ride, equipment and gear files still need the one line `'render': renderLookJson(nearest: nearest),` beside `textureFilter` (not in the files this job may edit). | small |
| **Done (2026-12-18).** Car wheels | `packages/car_kit/lib/src/glb_export.dart:321` | `wheel`, `axis`, `steer` only | `radius`, `width`, `drive` (as vehicles) **Done:** `radius` and `drive` were already there; `width` added; `car_glb_data_test.dart`. | small |
| **Done (2026-12-18).** Game pack leaves things out | `apps/character_creator/lib/src/game_pack/game_pack.dart:37`, `:79` | no monsters, no effects, no portraits, no prop `.glb`s for the characters' clips, no `.glb` for the weapons characters carry (unless saved separately) | add the kinds; write props and carried gear beside each character **Done:** monsters, every effect and emote, portraits, each character's prop .glbs and carried weapon .glbs; `game_pack_test.dart`. | small |
| **Done (2026-12-18).** Pose page poses | `apps/character_creator/lib/src/moves_picker.dart:35` | not exported | `clipSet.poses`: `{id, clip, at}` **Done:** `glbPoses` in `pose_export.dart` (tested); still to wire: one line in `glb_moves.dart`'s `glbClipSet` (see EXPORTS.md `clipSet.poses`). | small |
| Colourways | weapons, room objects, cars: one colourway per export | one look per file | an option to write every colourway (or recolour masks); unsure it is wanted | medium |
| **Done (2026-12-19, d81ecaf).** Depth bias in the character file | `character.dart` (`depthBias` per part on the stage); equip pieces export `depthBias`, the character `.glb` does not | glasses, flat hat parts and face pieces rely on the geometry's own gap (unsure whether any z-fight in a depth-buffered engine) | add `depthBias` to each mesh node's extras, as equip pieces have **Done:** **Root:** the biases were a table local to `instantiateFacet`, out of the exporter's reach. Now shared (`facetPartDepthBias`, `facetMoverDepthBias`, `facetBiasScale` in character.dart; the stage reads them) and every mesh node, moving parts and wrist balls included, has `extras.depthBias` (metres, this character's own). EXPORTS.md "Depth bias". Test: `depth_bias_export_test.dart` (every base, layered and see-through, file vs stage node for node). | small |

---

## Part 2. Checked and exported properly

- **Hand placement, wrist and ankle limits, level feet, grounding** are
  inside `buildClip`, so they are baked (but see gap 1: the skin-based
  parts only on the manners and climbing moves).
- **Root motion, loops, jumps, turns, seats, ladders, ledges, doors,
  hand-overs, vape smoke cues, limit-break hits**: clip extras
  (`glb_moves.dart:370`), matching what the stage moves.
- **Strapped shield turn** (`Weapon._settle`): keyed on `shield_L` in every
  clip. `_roll` is always 0 on the stage, so the turn is all of it.
- **Fist closing**: `handL`/`handR` scale keys.
- **Held props** (the potion bottle in `drinkPotion` and `useItem`): their
  own `.glb`s ("Export with props", equipment export) and `props` on each
  clip, matching `potionMoves` / `potionLeftMoves`.
- **Faces**: neutral, blink, five lip-sync mouths, 18 named faces, 84
  moods and 84 mood-talking pictures, by name; each mood blinking and
  talking with every mouth, at 50%, and `faces.timing` (gap 9, done).
- **Swaying bones** for hair and coat tails (unkeyed chains with spring
  settings): more than the stage has (the stage does not sway hair).
- **Attach points** with `gearScale`; weapons, shields and props land
  where the stage draws them (`attach_points_test.dart`).
- **Equipment** (hats, glasses, earrings, bags, bracelets, rings) with
  `hairFree`; **equip sets** with hem ends, hat hair, hood-over files,
  let-out baked against the set's pieces, bare-body zones and clashes.
- **Ankles and trouser hems over shoes** (`facet/ankle.dart`): in the
  model, so in the file.
- **Weapons and shields**: their page, clear parts as blended materials,
  `grip` / `strap` nodes, `design`.
- **Rides**: wheels with their axis (the stage only rolls them), foot
  points, seat, `design`.
- **Vehicles**: seats, pedals, steering wheel, wheels, suspension travel,
  mass, collision, lights, prop and waterline.
- **Rooms**: walls with cut-away data, decks and stairs, doors and lids on
  their pivots, ride parts with the formulas `RoomView.animateRides` uses,
  marquee bulbs through `RideLights.on`, logic, links, terrain, battle
  set-up, items inside rooms.
- **Monsters**: one skinned mesh and the same clips the stage's animator
  plays; nothing extra is done per frame on the stage.
- **Size and bounds**, **design in extras** (every kind can be rebuilt),
  **clips sidecar** and the Godot notes.

---

## Part 3. Ranked: what a game would miss most

1. Clips baked without the skin: arms through bodies and wrong hand fits in
   most moves (gap 1). Small fix, every character, every game.
2. Cloth: drape of skirts and coats (gap 3) and the knee/hip bend (gap 2):
   the owner's current complaint, on every kneel, sit, crouch, climb.
3. Cars: game data never written (gap 4), no engine bay or lamps (gap 6),
   no seating (gap 5). A racing game gets a mesh only.
4. ~~Clip Studio cannot play exported characters' moves, faces or gear, nor
   load most other exports (gap 8).~~ Done 2026-12-18.
5. Gear shown or put away per clip (gap 7).
6. ~~Faces: mood blink and mood talking (gap 9).~~ Done 2026-12-18.
7. Moving worn parts (gap 10), the shirt-tail flap (gap 11).
8. One loadout per export (gap 12).
9. ~~Room states' looks (gap 13).~~ Done 2026-12-18.
10. Riding moves (gap 14) and the small items in gap 15.

## Movie-only workarounds still waiting for a root fix (Coast Road, 2026-12-17)

- Road, lines and bands exist only in Clip Studio (drive.dart RoadSurfaces), and the area's own floor is hidden. Root fix: roads as Room Creator outdoor pieces that cut the area's ground round them (MASTER_LIST step 7).
- ~~Camera framed by hand to keep the A-pillar off a face.~~ Done (2026-12-18): Clip Studio's shot search checks the line of sight to every face (and, for wider shots, to the subjects) against everything solid on the set, and turns and lifts the camera until it is clear (`scene.dart` `sightClear`; `car_scene_test.dart`).
- ~~Cars can't be used in Clip Studio recipes.~~ Done (2026-12-18): a car `.glb` or design is a cast member, with characters seated in it (gap 8). The chase tool still builds its own cars live.
- The skirt drape falls through the car floor (drape floor fixed at y=0.003). Root fix: a settable drape floor that car seating sets to the cabin floor (in progress).
- Engine: two flat ground layers lying on top of each other speckled far off in the PS1 look (each mesh snaps to its own pixel grid). Fixed 2026-12-20: a ground layer's snapped corner takes its plane's depth where it lands.

## Known bugs to fix (owner: "make sure you add those things to the fix list", 2026-12-18)

- **Done (2026-12-18).** car_kit engine_test: the Hot Hatch's engine bay shows through its shut bonnet (failing since before df19dbf). **Root:** it failed only when run with `--enable-impeller`: the test drew with a recorded Classic `paint()`, and Impeller multisamples every edge of that picture, so the shut lines' hairline gaps and the order of overlapping edges tinted whole lines of pixels; the bay itself never showed (on the graphics card, as the app draws, 52 pixels in 24 views, under Skia 49). The test now draws with `GpuRenderer.renderImage` (the house rule for kept pictures; Classic where there is no card) and passes both ways. Still true: the Classic renderer (Gentle) under Impeller gets Impeller's smoothed edges, not hard PS1 ones.
- **Done (2026-12-18).** car_kit engine_picture_test: the Kei Truck's engine picture shows under its shut engine cover (same). **Root:** the same as engine_test's (Impeller multisampling a recorded Classic `paint()`; the differing pixels were edge lines on the bed and cab, nowhere near the cover). The test draws with `GpuRenderer.renderImage`; checked on every modelled body: 9 pixels in 24 views on the Kei Truck.
- **Done (2026-12-18).** character_creator wear_test: two colourway-list checks fail ("listed as looking like their first colourway", "Finish row only where it shows", which now also lists the steel armour). **Root:** the lists were stale, the test right: parts added on 12-16/17 (Float's shirt, tie and glasses, Fizz's flannel, the sequin track suit, the long coat, low heels, armour) never went into `ownLooksLikeFirstColourway` (catalog_wear.dart) or `paintedOnly` (tabs.dart). Each checked: sequins cover the whole cloth, the button shirts draw their own weave, heels are painted, armour is metal, the long coat (as the jackets) reads the outerwear's finish. Note: there is no Finish row for outerwear at all, so a jacket worn over a top always keeps its own default finish.
- character_kit neck_ankle_fit_test (stand collar) and character_creator export_standard_test time out under load (pass alone).
- **Done (2026-12-18).** room_kit room_items_test: the mushroom fails "Off the floor". **Root:** the test's room was a fixed 14 x 14 cells, four items a row; the mushroom, the newest ready family, was put at z = 16, past the floor. The items themselves were fine (a mushroom is 1 x 1). The room is now as deep as the families need.
- **Done (2026-12-18).** Room Creator: an arcade cabinet's `broken` state draws exactly like `off` (0 pixels differ); give broken a look of its own (cracked/dark screen, flicker), on every arcade art set, exported as a state like the others. **Root:** the room kit could only switch glow materials and looks by state, nothing else, so `broken` could only be dark like `off`. Now a part can be shown in some states only (`ShapePart.inStates`, built as `<id>_state_<states>` with `extras.shownIn`, `switch.stateParts`; `RoomView.setState` switches it live; the Room walk and Clip Studio call it). Every cabinet (upright, driver, pod, motorbike, motion sim; every colourway and art set) has a pane of cracked dead glass over its screen while `broken` (slots `ac_<cabinet>_broken_<set>`, Pixel Forge files). Test: `room_states_test.dart` (every cabinet in every state, in the file and live; broken drawn unlike off).
- **Done (2026-12-20, 061eb01).** waist_gap: the crop piece was never re-checked (2 fails under Impeller only). **Root:** the crop pieces were fine; the test was not. Under Impeller a recorded Classic `paint()` is multisampled (edge-order tints); a test draws no frames, so every picture let go of waited for 120 frames forever (8-9 GB, killed); and on the GPU's smoothed edges the hem's rim pixel is partly the opening, which the half-coverage mask missed. It now draws with `GpuRenderer.renderImage`, flushes the releaser, counts any touched pixel as the opening where the shade may show, and builds with PS1 pages (same model, 10x faster). Re-checked: every crop piece and cropped jacket on every base, both renderers, all pass (Classic 5:46, was 10:12).
- **Done (2026-12-19, 8b2c2da).** Outerwear has no Finish row: a jacket worn over a top always keeps its default finish (found with wear_test, 2026-12-19). **Root:** jackets' painters read the `outer` finish, but only the top, bottoms and shoes had a Finish row; and worn as the top itself a jacket was always painted (the Top row wrote `top`, which its painter never reads; `outer` fell back to painted with no outerwear), and so was the equip set's zipped jacket piece. Now the Jacket page has its own Finish row (`finish:outer`), `toSpec` gives a jacket worn as the top the top's finish (`_wornFinish`), and the zipped jacket piece takes the jacket's own finish. Seven jackets left `paintedOnly`. Tests: `outer_finish_test.dart` (every base: as the top, over a top, the equip piece), wear_test. Sheet: `tool/jacket_finish_sheet_test.dart`.
- **Done (2026-12-19, 0678b15).** engine3d's .glb reader draws dim (unlit/dark) materials slightly lit; seen on room .glbs read back (2026-12-19). (The note said a game reading the file was unaffected: wrong, every reader drew it so.) **Root:** not the reader, the room exporter: a glow part's `COLOR_0` was left unbaked (it must glow when on) and the dark material was a flat 0.55 tint, while the Creator lights a light that is off (its dim shade times the room's light), so off and broken lights were flat and lighter in every reader (up to 65 apart on average). Each glow part now has a sibling `<name>_off` with the dim shade and the room's light baked in (multiplied before clamping, as the renderer does), shown in the states it does not glow in (EXPORTS.md, Glow). Also found and fixed: outdoor rooms were baked with the indoor light though the Creator lights them by `outdoorLight` (up to 111 apart at dusk), and 8-bit linear `COLOR_0` lost dark colours in steps (now 16-bit). Test: `room_kit/test/glow_off_export_test.dart` (every glowing object, each state, file switched by its extras vs the Creator; outdoors at dusk, whole objects).
- **Done (2026-12-19, 7f24648).** Colour factors mixed sRGB and linear (found with the item above). **Root:** glTF's `baseColorFactor` is linear; held props wrote it so, the car, character, equip-set and equipment tints and the room's dim factor wrote sRGB, and engine3d's reader read all as sRGB (props came back too dark). Now every writer writes linear (`linearChannel`) and the reader turns them back. Found with it: the equip set's see-through pieces on attach points (lenses, earrings, bracelets) had every triangle in the solid material; now their see-through triangles are drawn clear. Tests: `apps/character_creator/test/glb_colour_test.dart` (each exporter through the reader), `equip_movers_test` (the clear material is used). Character, equip-set, equipment, weapon and car `COLOR_0` now 16-bit too (214784d: read back exact over every base, was up to 1 step off; files +0.7% characters, +1.4% equip sets, +6% cars; `glb_baked_light_load_test`, car `glb_export_test`). Rides, vehicles, items and monsters too (5cbc6fe; their export tests check it). The voxel effects' .voxel.glb wrote sRGB in an 8-bit COLOR_0 (washed out in every reader): now linear and 16-bit too (74c6cee, voxel_test reads every effect back).
- **Done (2026-12-19).** drinkPotion: the potion bottle reads as a big block and the drinking hand covers half the face (seen in Clip Studio 2026-12-18; the export matches the stage, so it is the move/prop itself). Make the bottle bottle-shaped and smaller, the hand tipping it at the lips without hiding the face, on every base. **Root:** two things in the creator. The bottle was a 9 cm ball of liquid around the grip with a 2 cm neck and cork, so the ball filled the space at the mouth; and hand_place.dart held it to the lips as a mic (from in front of the face, 8.5 cm from the lips), so the fist (about as tall as mouth-to-eyes) sat across the nose and eye. Now the bottle is a small round-shouldered body (7 cm, mostly in the fist) with a long glass neck and lip (`potionMouth`, 10 cm from the grip), and the drink has its own approach (`_drinkApproach`): the mouth at the lips, the bottle in from the side, about level as the move tips the head back, the fist out past the cheek below the eyes. The stage, the exported clips and the prop .glb all read the same code (held_props_test, export_clips_match_test, Clip Studio's export_figure_test pass). Test: `potion_drink_test.dart` (every base: the mouth at the lips, the fist out by the cheek and below the lips); sheet: `tool/potion_sheet_test.dart`.
  **Redone (2026-12-19; the owner rejected it: wrist at a weird angle, arm stretched out, bottle not touching the mouth, bottle through the hand).** **Root:** (1) the hand was the open mitt while it held the bottle (a fist is built only for a carried sword), so the bottle went through a flat hand; (2) the bottle came in from the side (79 degrees off straight into the mouth), so it lay along the cheek; (3) the wrist angle `_Arm.solve` returns is read the wrong way round (see the open item below), so the choice of how to hold it was steered by a wrong wrist angle (the drink now measures its own); (4) a sort bias on the bottle drew it over the fingers; (5) held round its middle, the big stylised fist hid the whole bottle and sat over the eye. Now: `holdPotion` closes that hand to a fist (`FacetCharacter.setHandShape`, put back by `dropPotion`; the export writes the clip's `hands` R fist); the bottle is held by its base, at `fistGrip` as a sword's grip is (the export's `grip_R`/`grip_L`), and sized by the hand that holds it (`potionScale`: `handW` against Juno's 0.11), so the coloured body, shoulders and neck run from the fist to the lips on every base (`potionMouth` 18.8 cm from the grip at Juno's hand); hand_place.dart's `_drink` puts its lip on the lips, into the mouth from in front, tipped up as the head tips back (two ways of holding it, at the start and fully tipped, blended by how far the head is tipped), the elbow bent, raised and out to the side, the wrist bent as little as can be, the fist off the eye seen from the front; the move turns the head a little towards the bottle (16 degrees; short arms reach it from in front). No sort bias: the bottle sorts truly with the figure as a sword does. Test: `potion_drink_test.dart`, every base through the whole sip: lip on the lips and into the mouth, the bottle along the fist's grip and the fist on its body, the wrist within 45 degrees, the elbow bent 50-140 degrees, raised and out, the fist off the right eye from the front (fails on bbb313e). Sheet: `tool/potion_sheet_test.dart` (close-up, front and three-quarter, mid-sip; GPU, CLASSIC=true for the sorted renderer).
- **Done (2026-12-19).** GPU renderer: drawing many skinned figures in a row with `renderImage` (the cloth sheets) splits some figures and draws spike lines; the classic renderer draws the same frames cleanly, so it is the GPU path (skinned meshes rendered back to back), not the models. **Root:** not the skinning: the frame's uniforms (camera, each part's matrix and colour). Flutter GPU's `HostBuffer` keeps four frames of them and writes over each frame's memory when it comes round again, whether the card has finished drawing it or not. Pictures drawn faster than the card draws them (a sheet keeps them and reads them at the end) were still queued when their uniforms were overwritten, so parts were drawn with another picture's matrices and colours: split figures, spikes, stray shapes, wrong framing, empty cells (dogeza). Now `_HostRing` (engine3d gpu_renderer.dart) notes which frames the card is still reading (each command buffer's completion) and never writes into one: it takes a fresh buffer instead. On screen and in pictures alike. Test: gpu_renderer_test "renderImage many times in a row" (80 pictures back to back, each must match the same scene drawn alone; failed before in every run).
- Classic renderer under Impeller (the Gentle setting): Impeller multisamples its pictures, so the PS1 look gets smoothed edges instead of hard ones (found with car_kit engine_test). Classic's picture under Impeller must keep hard PS1 edges, with a test. **Parked (2026-12-19), waiting for the owner's call.** Measured: under Impeller every Canvas draw into a picture or layer is multisampled, whatever the Paint says. One red triangle on black, 64 x 64, counted as pixels neither black nor red: Skia 0 (drawVertices, drawVertices with isAntiAlias false, a path with isAntiAlias false; 216 only for an anti-aliased path); Impeller 135 for every one of them, and 80 for a plain non-anti-aliased rect on half pixels. Impeller's engine makes offscreen targets multisampled whenever the card supports it (impeller/display_list/dl_dispatcher.cc, picture snapshots; canvas.cc, layers), and Dart has no switch to turn it off. So Classic (drawVertices through the canvas) cannot get hard edges under Impeller by any paint or layer setting. Options: **(A)** a CPU rasterizer for Classic's low-resolution picture (its sorted triangles, affine textures, vertex colours, fog, sky, clear parts) shown enlarged nearest-neighbour: exact and no GPU drawing, but a big job (a second rasterizer), and on screen it means a new picture uploaded every frame, against the GPU-gentleness rule (no per-frame texture uploads); limited to kept pictures it would leave the Gentle view smoothed. **(B)** Classic's already sorted 2D triangles drawn through a tiny Flutter GPU pipeline with one sample: smaller, but it puts Flutter GPU back into the Gentle setting, the fallback for when the GPU path crashed a driver. Drawing bigger and sampling down only lessens the smoothing. Not built: Classic is only the Gentle fallback, kept pictures already come from the GPU renderImage (hard edges), and both options cost more than the smoothing does.
- **Done (2026-12-19).** hand_place.dart `_Arm.solve`: the wrist angle it returns (`$4`) was read through `Quaternion.rotated`, which turns a vector the opposite way from the matrix the arm is posed with (`asRotationMatrix`), so it measured the wrong thing (up to 118 degrees off), and `_mic` chose the fist's turn round the mic or vape wand by it (rapMic, victoryMic, every vape draw and vape limit break). **Fixed at the root:** the solve reads the hand's turn through its matrix. `_mic` now chooses the turn by the wrist's bend plus the hand's twist round the fore arm past an easy 45 degrees, at the worst of keys sampled through the draw (it was the first key only). Measured on all 11 bases (mic bare, pen, box mod; 374 move/base/wand cases, the worst bend and twist through the draw): 169 better, 1 a little worse (Extreme sliders tall, vapePuffRock with a pen: wrist 58 to 51 degrees, twist 46 to 58); worst mic wrist 73 to 49 degrees. The box mod's wrist stays bent as before (open item below). Test: `arm_wrist_test.dart` (the solve's wrist angle against the arm it poses, every base, hands turned every way; 118 degrees off before). Sheet: `tool/arm_wrist_sheet_test.dart`. `_clap` and `_palms` still read turns the other way round (open item below).
- **Done (2026-12-19).** Vape draws with a big box mod (Weapon Creator `skullBox`) and other wands: the wrist stayed bent 50-157 degrees through the draw. Root: hand_place.dart `_mic` brought every ordinary wand to the lips along one fixed way, whatever way it sits in the fist (a box held at one end, a cup, a twin-slot), and for oversized wands it summed its into-the-chest and above-the-mouth checks per point, so they swamped the wrist's bend. **Fixed at the root:** every wand now picks its way to the lips (a coarse look round the usual way, then finer) by the wrist's bend and twist through the draw, a little for each radian off the usual way, the arm's reach, and the wand's body kept out of the chest and below the mouth, measured on the average over its points. Measured on all 11 bases, 13 wands, every vape draw (2,046 cases): none worse; worst wrist bend per wand before/after: skullBox 127/70, bobaCup 101/74, goldPill 142/24, fadeTower 154/34, whiteStick 130/34, pastelPod 157/29, clearBox 76/27, twinSlot 84/39, steelPen 64/23, pebble 51/24, carbonStick 64/22, axeWand 65/23; mic moves unchanged. `rayGun` (done, 2026-12-20): worst D (bend plus twist past 45) 105 to 76, mean 63 to 47 over 11 bases and every draw, with the follow-up below; in line with skullBox and bobaCup. Its grip was left as made: tipping it 30 degrees in the fist would bring the wrist to 65, but swings the grip's butt 4.9 cm into its own fore arm at the biggest size and puts it into the head and torso in about 30 moves. Sheet: `tool/arm_wrist_sheet_test.dart` with `WANDS=`.
- **Done (2026-12-20).** `gear_envelope_test.dart` (vape loadout) failed after d89bbc1 and 3990fd5: the largest wand (the biggest ray gun) 1-3 cm through the lips and up to 3.4 cm into the torso in the draws, casts and limit breaks (vapePuffSquat from d89bbc1, the rest from 3990fd5's way search, which kept wands out of the figure only on the average). **Fixed at the root** in hand_place.dart `_mic`: a wand's way and turn are chosen by the checker's own rules (no point past the lips near them, in the head's ball or in the torso, a few millimetres of room; the figure's size read off its head's top), over the keys at the lips and the keys it comes and goes by, with the wrist where the arm can really reach; among the ways that keep the wand out (or, where none can, nearly as far out as the best) the one that bends the wrist least. After placing, the clip is looked at between its keys too, and where the turning joints swing the wand into the lips, head or torso the keys on either side are pushed out. The test passes again with its limits unchanged. Wrists (11 bases x 13 wands x every draw, worst D): far below where they were before d89bbc1 (e.g. fadeTower 299 to 144, pastelPod 309 to 146, rayGun 298 to 76; 54 of 2,046 cases worse by over 5 degrees); above 3990fd5 for the oversized wands on the smallest bases (whiteStick 34 to 183 on Extreme sliders short and Mini frame), where 3990fd5's natural wrist had the wand through the face: there the wand is kept out of the face first. Mic moves unchanged (worst 73).
- **Done (2026-12-20).** Vape draws: the whole arm, not only the wrist (the owner: wrists bent at unnatural angles, arms folded in half and through the body). **Root:** (1) the draws used the mic's placing (`_mic`), which only chose the fist's turn and one way in, with the elbow sent out to the side at shoulder height, and had no limits on the elbow, the upper arm or the arm against the trunk; (2) several wand bodies sat in the fist so that no arm could bring the mouthpiece to the lips with a straight wrist (the sideways box and the ray gun pointed it along the fore arm) or were hidden in the fist (box mods, pebble, cup, dome, guitar, flip-top: only the cartridge showed). **Fixed at the root:** hand_place.dart `_vape` (the draws no longer go through `_mic`; the mic moves are as they were): the hold is searched over the wand's lean, the side it comes in from, the fist's turn about it and the elbow's swing, scored by joint ranges (elbow bend, wrist bend and side bend, fore arm twist, upper arm raise, none behind the body or across the chest), the fore arm rising and below the lips, the arm clear of the trunk (pillars read off the skin of hips, spine and chest) and of the head, the fist off the face, and the wand by the gear checker's own rules; `_Arm.solve(alongFore:)` shares the hand's twist with the fore arm. On the way up and down the hand moves in the body's space from the keyed arm to the hold, turned as it will be held before it arrives, the wand coming in along its own length; between keys the wand is checked again and the keys on the way pushed out. `_heldWand` takes the mouthpiece as the wand's point furthest from the hand joint (as `vape_lips_test.dart` does). weapons_vape.dart `_vapeSeat`: the short, wide bodies are held by the lower end, the sideways box stands up in the fist. The ray gun is no longer a wand (next entry). Measured at the hold, 11 bases x the 12 wands other than the ray gun x 14 draws (1,848 cases): arm at least 0.6 cm clear of trunk and head, wand clear of face and chest in all; elbow bend 42-102 degrees; wrist bend at most 38 (median 3), side bend at most 27, twist at most 68. Read off the clips themselves through the whole draw (same cases; the hand's whole turn from the fore arm, bend and twist together, and the elbow's inside angle): wrist at most 59 degrees (median 20; over 45 in 20 cases, bobaCup and twinSlot), elbow 40-96. Tests (limits unchanged): `vape_lips_test.dart`, `vape_moves_test.dart`, `gear_envelope_test.dart` (no wand through its fore arm), `export_clips_match_test.dart`, `glb_moves_test.dart`, `battle_clips_test.dart`, `glb_hands_loadouts_test.dart`, character_kit's weapon tests. Sheet: `tool/vape_hold_sheet_test.dart` (a row for each base, front and side for each wand; `HAND=true` the wand in the fist, `TIMES=` the way up and down). Open: elbows under 45 degrees somewhere in the draw in 316 of the 2,002 cases (all 13 wands) (a floor of 48 was tried: it bends wrists a little more, so it was not taken); `_mic`'s wand branch is unused; "Extreme sliders, tall" has no shoulder caps in any pose (the body's own, not the draw's).
- **Done (2026-12-20).** The ray gun is no wand (the owner: not a usable item; a desk toy in the Item Creator). character_kit: `rayGun` is gone from the vape designs, the wand bodies and the presets, so `weaponType`, `WeaponDesign.fromJson` and the Weapon Creator know no ray gun; its builder stays, reached only by `buildDeskRayGun` (`deskRayGunColourways`). Old saves load by the fallbacks already there: a character saved holding one loads with an empty hand (`fromJson` null), a Locker weapon file of one is skipped as not a weapon, and a wand saved with the ray gun body builds with its design's own body (`normalized`; `partAt` now reads the same). hand_place.dart `_lyingWand` (only the ray gun's mouthpiece pointed back toward the wrist: measured on every wand and body) is removed. item_kit: family `desk` (Desk toys), kind `rayGun`, four colourways; the model is the ray gun's own mesh, page and baked light, lying on its side on Y = 0; its port stands 0.5 mm clear of the grip's end (it lay 0.6 mm off it: a flush layer by docs/MODEL_RULES.md). Exports as every item: `.glb` (pieces `rayGun` and `glass`, its page) and `.item.json` (game data `use` decor, `usable` false, `colourway`, `restsOn` side, `lengthMm`). The "large wand" in `gear_envelope_test.dart` and `export_clips_match_test.dart` is now the biggest axe wand (the longest reach left); it went 1-13 cm into the head in castChant, summonShimmy and vapePuffNod (never checked before: the ray gun stood along the hand, the axe wand stands up out of the fist), so gear_moves.dart `_outFor` holds the largest wand out and back there (castChant 30/-30, summonShimmy 0/-30, vapePuffNod 30/-30, found by the envelope checker; smaller wands by their size, as before); the Zappo and Volt Puff ads show a candy twin-slot and a candy clear box. Tests: item_kit `desk_toy_test.dart`, `export_size_test.dart`, `flush_test.dart`; character_kit `weapons_test.dart`. Open: every wand's port plate lies 0.6 mm off its body, inside the item flush check's 0.8 mm (weapon_flush_test's coplanar limits allow it); a non-potion item's sidecar `kind` is its game data's `kind`, not `item.game`, for every family.
- hand_place.dart `_clap` and `_palms`: `by.rotated(...)` / `turn.rotated(...)` place the palm and the elbow's pole by turning vectors the opposite way from the turns' matrices (`Quaternion.rotated`, the same inversion `_Arm.solve` had). The moves were tuned by eye on top of it; fixing it needs them re-tuned.
