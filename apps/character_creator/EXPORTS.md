# What the Character Creator exports (the standard)

The one written standard for games and tools that take the Creator's
files. `packages/character_kit/test/export_contract_test.dart` and
`packages/ride_kit/test/glb_export_test.dart` check it (forward on rides
and vehicles: each kit's `test/forward_test.dart`): if the export
changes, this file and those tests change together.

Files go to `Documents/Character Creator` (Export menu) and the Asset
Locker.

**Colours are linear**, as glTF has them, in every .glb: `COLOR_0` and
`baseColorFactor` (a see-through tint, a glow colour, a flat part's
colour). engine3d's reader turns them back to the creator's colours
(`apps/character_creator/test/glb_colour_test.dart`). Our own
`extras` (`extras.clear.color`, colour names in game data) keep the
creator's sRGB values. Files exported before 2026-12-19 wrote some
tints as sRGB numbers: export them again. Every creator's .glb
(characters, equip sets, equipment, weapons and shields, cars, rides,
vehicles, items, monsters, rooms, voxel effects) keeps `COLOR_0` in 16
bits a channel (`UNSIGNED_SHORT`, normalized), so dark shades keep every
step. Voxel effects exported before 2026-12-19 wrote sRGB in `COLOR_0`
(drawn washed out): export them again.

**What there is to export**: `CATALOGUE.md` lists everything the creators
can make, by name and id, and which function writes each kind of file. A
game never draws or models an asset of its own: look there first.

## Start here for a turn-based RPG

This file is long: search it for the headings named here rather than
reading it through. A working example that loads a pack and plays a town,
a room, an equip screen and a battle from the files alone is in
`tool/test_drive/` (`game.dart` is the loader, `play_test.dart` the
scenes).

| To do this | Read |
|------------|------|
| find every file | **Game pack**: load `pack.json` first; it lists every thing, its `kind`, `file`, `size` and clips |
| put a person on the ground and move them | **Character: `<name>.glb`** (`capsuleRadius`, `capsuleHeight`; `walk` and `run` carry `rootSpeed`), then **Animations** in it for the clip names |
| pick the clip for what they hold | `<moveId>@<loadout>`, else `<moveId>`; the loadout they were exported with is `clipSet.carried` |
| put gear in their hands | **Attach points**; each character's `carried` in `pack.json` names the files |
| change clothes | **Equip set**. Every outfit has clothes to wear: something cut for one build only is in the set's `skipped` with what is worn `instead` |
| faces and talking | Faces, moods and `moodTalk` in the character section; menu pictures: **Portraits** |
| walk about a town or room | **Room: `<name>.glb`**: `marks` (start, exit, npc, chest), doors (`extras.door`), each object's `footprint`, a building's `doors` with the `room` behind each |
| a fight's places and camera | **Battle set-up**: `battle_party_<i>`, `battle_enemy_<i>`, `battle_camera` (use its own `yfov`) |
| hits, magic, status effects | **Effects**: a flipbook sheet each. A clip's `events` say when (`t`), what (`effect`) and where (`at`) |
| energy balls and beams | **Energy attacks**: the events `energyGather`, `energyRelease` and `energyEnd` at `energy_origin` are cues for these pieces, not names of flipbooks |
| monsters | **Monsters**: the same battle clip names as people |
| chests, potions, keys, books, bombs | the four **Items** sections |
| menus | **Game UI**: `ui/ui.json` first: it lists every piece (tick a theme, or "RPG menus and battle screens" for all of them, when making the pack; `pack.json`'s `ui`) |
| words | **Game UI**'s `<style>_text` glyph sets: capitals, digits and `: . ' / + - %` only. There is no lowercase, comma, `!` or `?`, so dialogue needs a real font: **Fonts** (tick "Our fonts" when making the pack), or the game's own |

Things that catch people out:

- The flipbooks a character's clips name (a vape user's smoke and
  summons) are always in the pack with it. Hits, elements and status
  effects are the game's to choose, so they are there only when "Every
  effect" is ticked.
- Exporting a pack again never writes over the first: the new folder is
  `<pack> 2`. Point the game at the newest.

## Start here for a racing game

A working example that loads a pack and puts a full grid on a track, by
day, dusk and night, breaks a car, blows it up, lifts one in a garage and
fills a road with traffic, from the files alone, is in `tool/test_drive/`
(`race_game.dart` is the loader, `race_play_test.dart` the scenes).

| To do this | Read |
|------------|------|
| find every file | **Game pack**: load `pack.json` first. A pack with a car in it also has every racing and fire effect and the rigs that lay them on a car, unticked |
| stand a car on the road and drive it | **Cars: `<name>.glb`**: the wheels (`extras.wheel`, `radius`, `steer`, `drive`) roll about their X and the front ones turn about Y; how far a wheel may rise is its `room` (Cars: Tyres); weight, power and drive in `gameData` |
| sit a driver in it | **Car seats** in the character section: put the character under the car at the seat's `root`, play its `clip`, swap to its `hairMesh`, move the seat by `cushionMove`. Then **Driver moves** (leaning, looking back, throwing, spinning out) |
| make a car show a feeling, a status effect | **Cars: Feelings and moves**: play the clip by its name, with its cues from `extras.acts` |
| open doors, the bonnet, the boot | every node with `extras.opens`: turn it about `axis` by `openAngle` (or move it by `slide`); show `bay.node` while `bay.shownWhenOpen` is open |
| lamps, brake lights, indicators | each lamp's `litNode` and `lampLevels` (Cars), and which lamp is where in `gameData.lights`, with the light it throws (`beam`, `highBeam`: Cars: Lamp beams) |
| know what a road sign says, change it, or hang one elsewhere | **Road signs** |
| dents, broken glass, popped tyres | **Cars: Damage**, **Cars: Tyres**: show the nodes of the stage wanted, hide the part's others |
| put flames on a car's bonnet stacks, find the chains on its bonnet | **Cars: Derby parts**: `extras.derby` lists each pipe's mouth, the number board and the chains |
| the shadow under a car, on the road and in a jump | **Shadows under what moves**: the car file's own `<name>_shadow` node |
| aim and fire a car's guns, launch its rockets | **Cars: Weapons**: `extras.weapons` names the nodes to turn, how far, and where each shot leaves |
| throw parts off in a crash | **Cars: Parts that come off** |
| tyre smoke, spray, sparks, nitro, engine smoke, a wreck | **Cars: Racing seats** says where, **Racing rigs** (in Effects) what and how to draw the cards |
| fire on a car | **Cars: Fire seats** and the `fire_rig_*` files |
| tyre marks | **Skid marks**: by the ground's material and the tyre's `tread` |
| a race track | **Track kit**: start grid, checkpoints, laps, a racing line for AI cars, respawns, ramps, jumps, boosts, barriers. The road to drive on is every node whose `trackPart` is `surface`: the flat stretches and the raised ones are separate nodes |
| roads with traffic | **Roads and traffic**: each lane's `points` in the order its traffic drives |
| day, dusk and night | the area's file for each time (Picking between the versions a file ships), then the rule below for the cars |
| a sky | **The sky**: keep `area_sky` round the camera, scaled to fit inside its draw distance |
| speedo, map, laps, position | **Racing HUD**: `ui/racing_hud.json` first, then a style's `layout` (tick a style, or "Racing HUD, every style", when making the pack; `pack.json`'s `ui`) |
| touch buttons, thumb stick, steering on a phone | **Touch controls** (`touch_*`), in every racing HUD style: part of a style, or alone (tick "Touch controls: <style>"); `ui/racing_hud.json`, "Touch controls" below its styles |
| a garage or a repair shop | **The garage set and the auto shop**: the lift's `pads` and `slide`, each bay's shut, open and lit door |
| which people suit which car | **Fit markers** and `fit_profiles/racing.json` |

**Cars, people and items at night.** An area's light is baked into each
time's own file, but a car, a person or an item is exported once, in
daylight. Put into a night area as it is, it glows. So every outdoor
area's file says what light to put on them: `onThings`, in the file
extras' `light` (the file's own light) and in every time's entry of
`timeOfDay.looks`. Multiply their materials' colour by its `multiply`
(#363A4B or so by night, #9A8176 at dusk, #FFFFFF by day), or light them
yourself from its `direction` and `colour` (see **Light on added
things**). Leave what shines as it is: lit lamps (`car lit`, `cabin
lit`), glows. An effect's file says whether it shines: its `light` (fire
and sparks do, smoke and dust do not; Effects: Light). Glass keeps its colour, and its `clear` numbers
`cover`, `edge` and `shine` are multiplied by `strength`. Near a street
lamp or in a lit bay add that light on top (an object's `logic.light`;
the file's `lightPools.lights` lists the ones that are on).

Things that catch people out:

- A lamp's `litNode` makes the lamp shine; it throws no light on the
  road. A game that wants the beam puts a spotlight at the lamp's
  `position`, aimed along `beam.direction`, with the beam's `colour`,
  `range` and cone (`gameData.lights`; Cars: Lamp beams), under the car's
  node. Not along the lamp's own `direction`: that is the way its glass
  faces, and raked glass faces up (19 degrees on the Gullwing Coupe).
- `door.right` is the door on its hinge with everything on it;
  `door.right.panel` is only its good panel, one of the damage stages.
  Turn the first, never hide it.
- The rigs move with the car, but what they leave behind (`trails`) stays
  where it was dropped.

## Picking between the versions a file ships

The creators never decide what belongs to how a game plays or looks
over time (the clock, the weather, whether a lamp is on, how worn or
broken something is). Wherever there is such a choice, **the export
carries every reasonable version, or the data to switch it, and the
game picks**. Nothing is picked for the game except what the file shows
as exported (its starting state). This is the list of those choices and
where each is written; every row's section has the details.

| The choice | What the file ships | How a game picks |
|------------|--------------------|------------------|
| **Time of day** (an outdoor area or a walled yard set to one) | one .glb a time, beside each other: `<name>.glb` as exported plus `.dawn.glb`, `.day.glb`, `.dusk.glb`, `.night.glb`; the file extras `timeOfDay`: `now` and `looks` (each time's `name`, suggested `hour`, sky, fog, light colours, `onThings` (the light to put on cars, people and items a game adds), `night`, `lightsOn`, `file`) | load the time's file by its `file` suffix; or, since every time's file has the same nodes and meshes vertex for vertex, load two and mix their `COLOR_0` per vertex and their sky, fog and light numbers by its own clock. The hours are suggestions. (Room: `<name>.glb`, file extras) |
| **Lamps on or off at dawn** | dawn both ways (`lightsEitherWay: true`): `file` with the lamps on and their pools baked, `fileLightsOff` (`.dawn.lightsoff.glb`) with them off; top-level `lightsOn` says which this file is | use the one it wants, or crossfade from one to the other at the hour it switches them off |
| **A lamp, sign, screen or window on or off** | both: each glow part is two nodes, `<id>_glow` (lit) and `<id>_glow_off` (dark); a building's `<pid>_windows` / `<pid>_windows_lit`; the object's `extras.switch.glowIn`; a light's halo `<id>_halo` inside its `<id>_glow` node | show one node, hide the other (Room object states); the halo goes with its glow node (Night lighting). The pools baked into the ground do not switch: a game that switches lamps lights them itself and uses the day or lights-off file (`lightPools` names the lamps whose pools are baked) |
| **Windows throwing light, or dark** | both: `<name>.glb` with each window's light baked in, `<name>.windowsdark.glb` beside it (the same room, no window lit); in the lit file each window's lit and dark glass (`<id>_glow`, `<id>_glow_off`) and what it casts (`<id>_cast`...) as nodes of their own, and the file extras `windowLights` (colour, strength, node names, the soft light baked round it) | use the file it wants, or crossfade between the two; or, in the lit file, show and hide the nodes and tint the casts' material by its own clock (Tall windows and window light) |
| **Ground under a strong light** | `<name>_lit` nodes in `~lit` materials | nothing to pick: draw them; keep them in step with dry / wet (Light pools) |
| **Dry or wet road** | both looks of every street surface: each street mesh's node extras `dry` and `wet` (two materials, both in the file), the file's `weather.wetMaterials` (dry name to wet name), the puddles as nodes `puddle_<n>` and the wet streets' shine as nodes `<street mesh>_shine` (`weather.shine`), all hidden when exported dry; `weather.wet` says how wet it was exported | swap each street mesh's material to its `wet` (and each `_lit` child's to its own `wet`), show the puddle nodes and the shine nodes; swap back to dry. No shine wanted: leave the `wetShine` nodes hidden. When and how fast is the game's |
| **Shade under things outdoors** | a soft shadow under every standing thing, building and lining: nodes `<id>_shadow` (`extras.shadow: true`), shown at every time of day | nothing to pick: draw them. A game that casts its own shadows hides every node with `extras.shadow` (Shadows) |
| **Shade under what moves** (cars, vehicles, rides, characters, monsters) | a soft shadow shaped to it, hidden: the node with `extras.shadow` in its own `.glb`, with how it fades and spreads in a jump | show it and lay it on the ground, or leave it hidden and cast its own (Shadows under what moves) |
| **Clouds, sun, moon, stars** | the sky's four parts under `area_sky` (`sky_clouds`, `sky_sun`, `sky_moon`, `sky_stars`), the same meshes at every time; `skyThings.times`: each time's colours and where the sun and moon stand | keep `area_sky` round its camera; hide the parts its weather does not want (no clouds on a clear night, no sun under cloud); blend times by `COLOR_0` like the rest (The sky) |
| **An object's look or state** (open / shut, on / off / broken, a swap look, a ride running) | every look and state as nodes, the ones not shown hidden; `extras.switch` | show the nodes of the state wanted, hide the rest (Room object states) |
| **A fence, a wall, a closed road broken or whole** | every stage and its loose pieces as hidden nodes; `breakables`, `fenceRuns` | show the stage wanted (Fences that break, Building walls that break) |
| **A crate, barrel, urn or bottle broken or whole** | it whole, and its pieces as hidden nodes under `break_pieces`; `breakables[].pieces` | hide it, throw copies of its pieces, fade them out (What it breaks into) |
| **A guardrail or a bridge's wall broken or whole** | every 4 m section of it with its own triangles (`railRuns`), and the broken pieces once, hidden | hide the section's triangles and put the pieces in its place (Guardrails that break) |
| **Car lamps** | each lamp piece and, beside it, hidden, `<piece>.lit`, and its glow, `<piece>.halo`; `gameData.lights`; `lampLevels` (`dim`, `low`, `full`) | hide the piece and show its `litNode`, at the level wanted, and at night its `haloNode` with it (Cars: Lamp halos); which switch lights which lamp is the game's (Cars) |
| **Pop-up headlights** | the lamp boxes as a part that opens (`lamps`); each head lamp `behind: "lamps"` | raise `lamps` before lighting those lamps (Cars: Whole fronts) |
| **Car doors, bonnet, hatch** | each a node at its hinge with `opens`, `axis`, `openAngle` (or `slide`) | turn or slide it, 0 shut to 1 open |
| **A gull-wing work box's sides** | `bedTop.wing.right` and `bedTop.wing.left`, each a node at its hinge with `opens`, `axis`, `openAngle` | turn it, 0 shut to 1 open (Cars: Bed parts) |
| **Car damage, interior condition, tyre state** | every stage / condition / state as nodes, hidden unless the design shows them | show the one wanted (Cars: Damage, Interior condition, Tyres) |
| **A taxi's sign and meter, a patrol car's beacons** | lit twins and every flash pattern as data | switch and time them itself (Cars: Taxi and patrol parts) |
| **What a character holds** | a clip per loadout: `<moveId>@<loadout>`; each clip's `gear: held` or `stowed`; `clipSet` | ask for `<moveId>@<its loadout>`, fall back to `<moveId>`; hide the gear on `stowed` clips (Animations) |
| **A character's face** | every expression and mood as textures | swap the face texture (Faces) |
| **Energy attack: real-time or turn-based** | each attack written both ways (`realtime`, `turnBased`); seven colourways | use the one that matches how it plays; set its own three colours (Energy attacks) |
| **A paintbrush's marks** | several marks a head, each as a mask, a map and ready-tinted pictures | pick any that suit the head; tint or use the baked ones (Paint marks) |
| **Fire and rim sparks by day or night** | `strength` for `day` and `night`; effects seen from the side and end on | pick one or blend by its clock; pick by where its camera is (Effects) |
| **Colour variants** (when exported with them) | several colour sets of one character or monster in the one .glb | pick a set for each NPC or enemy (Colour variants) |
| **Something that fits badly** (a tall character in a low car, a hand attack with a sword in the hand) | nothing is locked: a fit marker with why | read the marker and offer, adjust or skip (Fit markers) |

A rule of thumb when writing a game from these files: **if a node
is hidden in the file (`KHR_node_visibility`, `extras.visible: false`),
it is another version of something, waiting to be shown; if a node or a
material's extras name a twin (`wet`, `litNode`, `litOf`, `haloNode`,
`shownIn`, `glowIn`), the twin is in the file too.**

## Size: `size` and `bounds` (every export)

Every .glb below (characters, equipment, weapons and shields, props,
rides, vehicles, cars, items, rooms) states how big the thing really is, in its
file extras (and in its sidecar, for vehicles and items), the same way:

```json
"size":   [0.464, 1.62, 0.433],
"bounds": {"min": [-0.232, 0.0, -0.216], "max": [0.232, 1.62, 0.217]}
```

- `bounds`: the box round every triangle in the file, in metres, in the
  file's own axes (+Y up), as the file places its nodes (a character in
  its bind pose). `size` = `max - min`: width (x), height (y), depth (z).
  Every export faces +Z, so a vehicle or ride is long along z.
- Characters: all they wear, hair and hats included (Juno 1.62 m bare,
  1.79 m in the wizard hat). Held weapons and props are not in the
  character's file, so not in its size: each has its own.
- Weapons, shields and props: in the frame of the attach node they go on
  (`grip_R`, `shield_L`). A game scales them by that node's `gearScale`;
  their size scales with them.
- Items: the item alone, not its carton or opener (a 12-pack's `size` is
  one can). Equipment: the pieces as written, each in its own attach
  node's frame.
- Cars: the car as the creator shows it with everything shut, door
  mirrors and fitted parts included (the engine bay, the lamps' lit looks
  and an underglow's light on the ground are in the file but hidden, and
  not in the size).
- Rooms: walls (their outer faces), decks and everything in them; `width`,
  `depth` and `height` stay the floor plan and the walls' height.
  Outdoors it takes in the far backdrop and the sky too (a 100 m town
  says 341 m): for the ground itself use `width` and `depth`.
- Written by character_kit's `ExportBox`; `readExportBounds` also reads
  the flat `[minX, minY, minZ, maxX, maxY, maxZ]` weapons and equipment
  wrote before. Checked by each kit's `test/export_size_test.dart` (and
  `apps/character_creator/test/prop_size_test.dart`) against the real
  triangles (`glbMeshBox`) on every body (at the sliders' ends), weapon,
  ride, room, item, vehicle and car (`packages/car_kit/test/glb_export_test.dart`:
  every body plain and kitted).

## Character: `<name>.glb`

glTF 2.0 binary. Opens in Blender, three.js, Godot and engine3d.

| What | Value |
|------|-------|
| Units | metres |
| Up / facing | +Y up, the character faces **+Z** |
| Floor | the soles stand on y = 0 |
| Height | 1.0-2.2 m (the Mini frame at the low end) |
| Size | about 1,100-1,600 triangles (a figure's own body, in plain clothes, stays under 2,000; clothes, hair and gear add to it); flat faces (each triangle has its own corners) |
| Skeleton | 17 joints, as glTF nodes under the root node (named after the character): `hips` (top), `spine`, `chest`, `neck`, `head`, `upperArmL`, `lowerArmL`, `handL`, `upperArmR`, `lowerArmR`, `handR`, `upperLegL`, `lowerLegL`, `footL`, `upperLegR`, `lowerLegR`, `footR`. These are Puppet Stage's names: every Puppet Stage move plays on any export. Long hair and a hanging top's tail add swaying joints after these 17 (see Swaying bones below). |
| Skin | `<name>_skin`, every mesh node skinned to it but the moving parts (their own nodes); a second, `<name>_hiddenHands`, holds the hand shapes not shown (see Hands below) |
| Attach points | empty nodes on the joints: `grip_R`, `grip_L`, `back`, `hip_R`, `hip_L`, `head_top`, `shield_L`, and for equipment `face`, `ear_L`, `ear_R`, `shoulder_L`, `shoulder_R`, `forearm_L`, `forearm_R`, `hand_L`, `hand_R`, `waist`, `mouth` (see Attach points below) |
| Meshes | one node per part: `mesh_body`, `mesh_face`, `mesh_hair`, ... (`extras.part` names the part); each hand shape `mesh_hand_<L\|R>_<shape>` (see Hands below); the ball at each wrist `mesh_wrist_<L\|R>` (see Wrist balls below); each moving part of what is worn its own node `mover_<name>` (see Moving parts below) |
| Materials | unlit (`KHR_materials_unlit`); the light is baked into `COLOR_0` (linear, 16 bits). `body`, `face` (holds the neutral face: swap its texture for every other face in the file, see Faces below), `hair`, and `gear` when something worn needs its own page; see-through parts `clear_<slot>` and a see-through jacket's `plastic`, blended (see See-through parts below) |
| Faces | every face picture of the character, each a named texture: blink, the lip-sync mouths, the named faces, every mood and every mood talking (see Faces below) |
| Textures | PNG. PS1, 360, 480 and 720 looks: nearest filtering (keep it: the pixels are the look). 1080 and Clean looks: linear. `extras.textureFilter` says which |
| Animations | the moves a game needs, one named clip each, baked for this character at 30 fps (see Animations below). The "all moves" export adds every dance. (character_kit's own `exportFacetGlb` writes none unless given clips; Puppet Stage's exports add its own.) |

File extras (three.js: `gltf.userData`): `character`, `kind` (`character`), `look` (`ps1`,
`r360`, `r480`, `r720`, `r1080` or `clean`), `units`, `up`, `forward`, `height`, `size`, `bounds` (see Size), `hipsY`, `triangles`,
`vertices`, `faceMaterial`, `textureSize` (the body page's side, px),
`textureSizes` (each picture's `[w, h]` by its name: `body`,
`face_neutral`, `gear` and every face picture), `textureFilter`, `vertexColors`, `joints`, `attachPoints`, `animationFps`, and:

- `faces`: which texture is which face (see Faces below).

- `swayChains` (only when something sways): the swaying bones, see
  Swaying bones below; springing and hanging moving parts are one-joint
  chains in it (Moving parts below).

- `movers` (only when something worn moves): see Moving parts below.

- `hands`: the hand shapes and how to switch them, see Hands below.

- `capsuleRadius`, `capsuleHeight` (metres): collision for a game's
  character controller. A capsule standing on y = 0 round the vertical
  through x = z = 0 (its middle at `capsuleHeight` / 2). The radius is how
  far the body reaches out from that line (a tail left out); the height is
  the character's `height` (never less than two radii).
- `design`: the whole character design, the same JSON as its
  `<name>.character.json`, so the character can be rebuilt and loaded back
  into the Creator from the .glb alone. character_kit's `glbDesign(bytes)`
  reads it out of a .glb (rides', rooms' and gear's too); the extras never
  change the model.
- `clipSet`: how the clips are named and made: `set` (`game` or `all`),
  `fps` (30), `naming` (`moveId[@loadout]`), `loadouts` (the loadout
  names a variant may use), `carried` (`unarmed`, `sword`, `dualSword`,
  `swordShield`, `vape`, or `shield` for a shield alone: the loadout the
  character carried when its clips were baked) and `idle`: the clips to
  play by role (`battle`: `battleIdle`, the plain looping battle idle;
  `battleVariant`: `battleIdle@<loadout>`; `field`: `idle`; `showcase`:
  `gearStance`, the Gear page's long loop with attacks and blocks, not
  an idle) and `poses`: the Pose page's poses (`pose_export.dart`), each
  `{id, label, clip, at, inFile}` (+ `clipVariant`, `twin`): freeze
  `clip` `at` seconds in for that pose; `inFile` says whether the file's
  set holds the clip (the game's set holds the common moves, "all" every
  one); `twin` is a one-sided model pose's mirrored pose (Model poses).
- `clips`: each clip's extras by clip name (three.js drops an
  animation's own extras; they are on each animation as well).

### Moving parts

What is worn that moves on its own (a propeller cap's propeller, a halo,
antennae, a wizard hat's tip, dangling earrings, loose locs, a bag's
dangling charm) is a node of its own, `mover_<name>` (`mover_propeller`,
`mover_antennaL`, `mover_earringR`, `mover_loc3`), a child of the joint
it rides on, placed at its pivot, holding its mesh (`mesh_mover_<name>`)
in its own frame: turn or move the node and the part turns about its
pivot, as on the Creator's stage. It is not skinned and adds no skin
joints. Its `extras`:

| Key | Meaning |
|-----|---------|
| `mover` | `spin` (turns about `axis`), `bob` (floats up and down along `axis`), `spring` (stands along `axis` on a spring: lags behind the joint and wobbles back) or `hang` (hangs along `axis` from the pivot, mostly as the body stands, and swings) |
| `joint` | the joint it rides on |
| `pivot` | where it turns, bind pose, metres |
| `axis` | its spin axis, or the way it stands or hangs at rest (unit, bind pose) |
| `rate` | turns a second (spin), bobs a second (bob), its spring's swings a second (spring, hang) |
| `phase` | 0..1: where it is at time 0 (two of a kind are out of step) |
| `length` | how far a bob travels; a spring's or hang's reach to its heavy end (metres) |
| `slot` | the accessory slot it comes from (`hair`: the hair's) |
| `keyed` | true for spin and bob: the clips key it |

**Spin and bob are keyed in every clip** (a rotation or translation
channel on the node, from the clip's start: at time t a spin is turned
`2π (rate·t + phase)` about `axis`, a bob is `length · sin(2π (rate·t +
phase))` along it from rest). In a looping clip the rate is rounded to a
whole number of turns or bobs over the clip (at least one), so the loop
has no jump. **Springs and hangs are left at rest** by the clips: each is a
one-joint chain in `swayChains` (`part: mover`, `joints: [<node>]`,
`parent`, `length`, `stiffness`, `damping`, `gravity` as the other chains)
for a game's spring physics, and `spring` gives the stage's own spring
exactly: the heavy end, `length` out along the node's turned `axis`, is
pulled home at `frequency` swings a second with `dampingRatio` (0.16);
home sways sideways `idleSway.reach` metres at `idleSway.rate` a second;
for a hang, `bodyUpright` (0.8) of home's direction is the root's
upright axis (what hangs hangs as the body stands), the rest the joint's.
File extras `movers`: `joints` (every moving part's node), `keyed`,
`swaying`, `how`.

`packages/character_kit/test/mover_export_test.dart` checks a propeller,
a halo, antennae, dangling earrings and loose locs on every base: each a
node on its pivot under its joint, with its extras; played back from
the file with engine3d, the spin and bob put every corner within 1 mm
of where the stage draws it at that moment; looping clips meet their
start; springs and hangs rest where the stage builds them, unkeyed.
Sheets: `apps/character_creator/tool/movers_sheet_test.dart`.

### Hands

The hands are not part of `mesh_body`. Each hand shape the Creator
builds is a mesh of its own on each side, `mesh_hand_<L|R>_<shape>`
(`mesh_hand_L_open`, `mesh_hand_R_grip` ...). They are mitts: palm and
fingers one block, at most a thumb nub, no separate fingers. They are
never animated, have no in-between shapes and no morph targets: a game
shows one shape per side and hides the others. Each is skinned as the
body's hand was (the hand joint, and the fore arm for the ring at the
wrist), with no joints of its own.

| Shape | What it is for |
|-------|----------------|
| `open` | the flat mitt, its tips curled a little |
| `fist` | closed tight round what is on `grip_R` / `grip_L` (a sword's grip); a punch |
| `cup` | the fingers bent round into a C, open on the palm side: a vape wand lies in it (called `claw` in older files, see below) |
| `relaxed` | slightly curled: idling, walking |
| `flat` | the palm pressed flat on a surface: its palm side is one plane, 0.216 of the hand's width in from the hand joint |
| `grip` | closed round a bar (a steering wheel, a handlebar, a bat, a rail) that runs through `grip_R` / `grip_L` along its z axis; the hollow is 0.152 of the hand's width in radius (1.6 cm for Juno) |
| `pinch` | the tip closed on a thumb nub, 6 mm between them on every figure: a cigarette, a card, a pen at its real size |
| `grab` | a claw: the block spread and hooked hard, for a swipe |
| `clasped` | one half of two hands together: show it on both sides; their palm sides are planes (as `flat`'s) that meet when the hand joints are 0.432 of the hand's width apart, palms facing |
| `chop` | a stiff flat blade |

**Optional gesture hands**: `point`, `peace`, `fingerGun`, `thumbsUp`,
`middle` (the middle finger, the thumb out at the side) have a finger
or two, and `trigger` is the fist with its first finger along a gun's
trigger: a character exported with a gun shows it. Only the clips that
say so in their `hands` use them. They are listed apart
(`hands.optional`, never in `hands.shapes`) and each says
`optional: true` in its mesh's extras: a game that wants only the
standard set leaves them hidden, or deletes them.

**Old names.** The cup was called `claw` until this set (the new `grab`
is the claw that swipes). `hands.shapes` and every clip's `hands` now say
`cup`; `mesh_hand_L_claw` / `mesh_hand_R_claw` are still there, hidden
nodes on the cup's own mesh (extras `oldNameOf: cup`), and `hands.L.claw`
/ `hands.R.claw` name them, so a game that asks for `claw` still gets
the cup. `hands.oldNames` (`{claw: cup}`) says so. A game that compares a
clip's hand with the word `claw` should compare it with `cup`.

**A vape wand in the cup.** A wand's own .glb is built so that, put on
`grip_R` with its `gearScale` as any gear is, it lies in the cup hand's
C: straight along it, on the palm and the fingers, through neither,
whatever its body (a slim pen, a big box). A wand tall enough to stand up
beside the wrist leans out over the finger tips, off the sleeve, and one
too long for an arm to bring to the lips from its lower end is held
further up its body (its mouthpiece never more than 34 cm from the fist,
for a hand 10.5 cm wide). Nothing else is to be done; the clips are posed
for it there: in every `vape` clip the character's own wand is kept out of
the arm that holds it, the ball at the wrist, the trunk and the head (the
wrist straightened, the arm turned out, only as far as that wand needs; in
the battle stance, `gearStance`, the arm goes as the stance has it, only
held further out the bigger the wand, and the wrist alone gives it room).
The same goes for the file with nothing played: the character's joints stand unturned (the bind pose), except that one with a
vape wand in its hand has `upperArmR` (and `handR`, if need be) turned out
in the node's own `rotation`, as far as that wand needs to hang clear of
the arm, the hip and the leg. The skin's inverse bind matrices are as ever
(every joint unturned) and every clip keys every joint, so nothing else
changes; a tool that wants the bind pose (retargeting) sets the joints'
rotations to none. `test/wand_clear_test.dart` checks both on every base,
from a slim stick to the largest wand, the standing pose read back from
the .glb: nothing touches, and the arm goes out and back evenly, never in a
jump; and every wand out of the ball at the wrist and the arm of the
battle stance where it should be, both read back from the .glb. (A wand
put by a game in the hand of a
character exported without one, or a bigger one than it was exported
with, finds the arm and the clips as made for what it had.)

As written, the character's own hands show (what it carried when
exported: a fist round a sword, the cup round a vape wand, else open):
their nodes are on skin 0 (`<name>_skin`). The other shapes are hidden
twice over, so they never show even in a viewer that ignores
`KHR_node_visibility`: their nodes are hidden (`KHR_node_visibility`) and
on skin 1, `<name>_hiddenHands`: the same joints, with each hand's and
fore arm's swapped for a node at scale 0 at the wrist (`handL_hidden`,
`lowerArmL_hidden`, `handR_hidden`, `lowerArmR_hidden`), on which the
mesh shrinks to the wrist point. **To switch** a side to a shape: make
its node visible and give it skin 0 (three.js: `mesh.bind(skeleton of
skin 0)`; Godot: the MeshInstance3D's `skin` and `skeleton` of the
others); hide the shape that was shown (hidden, skin 1). Both skins have
the same joints in the same order, so the vertices' joint numbers stay
right.

File extras `hands`: `shapes` (the standard set), `optional` (the gesture
hands), `oldNames`, `default` (`{L, R}`: the shapes shown as written),
`L` and `R` (each shape's mesh node name, the optional and the old ones
too), `skin` (0), `hiddenSkin` (1), `how`. Each clip's extras say
which hands it is posed for: `hands` (`{L, R}`): the character's own in
its own clips, a fist on the side holding a prop (`drinkPotion`'s
bottle: `R: fist`), the loadout's in another loadout's variants (see
Loadouts below). A mesh's extras: `part: hand`, `hand` (`L`, `R`),
`handShape`, `visible`, and `optional: true` on a gesture hand.

A non-anime (low-poly) figure's clips say more: its hands close by taking
another shape, never by being squashed (no clip scales a hand joint). A
clip's `hands` is what each hand is when it starts (`fist` in a guard,
`relaxed` in an easy stance), and `handChanges`, where a hand opens or
closes on the way, is a list in time order of `{at, hand, shape}`: at `at`
seconds, `hand` (`L`, `R`) becomes `shape` (`grip` on a rung, a rope or a
door's handle, `grab` over a ledge or round a thing given, `fist`
otherwise, and back to `relaxed` or `open`). When the clip starts again, so
do its `hands`. A game that reads only `hands` still looks right at the
start. `test/realistic_hand_shapes_test.dart` reads it back from the
file.

character_kit's stage does the same with no rebuild:
`FacetCharacter.setHandShape(side, shape)` (`side` `L` or `R`, one of
`facetHandShapes`) puts that shape's node on the figure in place of the
one there (the others wait off it, so anything that walks the figure
meets one hand a side). `HandShape.named(name)` finds a shape by its name
or its old one: `claw` is the cup, `wave` (a hand with separate fingers,
never in a file, now gone) and anything unknown the open mitt.
`packages/character_kit/test/hand_export_test.dart` checks every base
with open, fist and cup hands: every shape in the file, the own ones on
skin 0 and drawn, the others hidden and on the hidden hands' skin, the
gesture hands marked optional, the cup under its old name, the body
without its own hands (the triangles drawn are exactly the model's), both
skins under 128 joints, the stage's switch, and every shape on both hands
played from the file where the stage has it, the arms raised and the
wrists bent. `packages/character_kit/test/hand_set_test.dart`: every
wand in the cup, the bar in the grip, the thin thing in the pinch, and
the flat palms, on every base. Sheet:
`apps/character_creator/tool/hand_set_sheet_test.dart`.

### Wrist balls

A small round ball fills the bend between each fore arm and hand (24
facets, a touch flattened front to back, a little thinner than the end
of the fore arm), so a bent wrist shows no hard kink: `mesh_wrist_L`
and `mesh_wrist_R`, on skin 0, every corner on the fore arm alone
(`lowerArmL` / `lowerArmR`, weight 1) with its middle on the hand joint,
so the hand bends about it. It wears what the end of the fore arm wears
(skin, or the sleeve that reaches the wrist): that part's material and
texel, its own baked light in `COLOR_0`. Always shown, whatever hand
shape is. On a hand much smaller than the end of its sleeve (a child's)
the ball is only as thick as the hand below the end of the fore arm, so
what lies in the palm lies clear of it. Mesh extras: `part: wrist`, `wrist` (`L`, `R`), `wears` (the
part: `body`, `outer` or `under`). An arm with no ring at the
wrist has none. They are in the file's `triangles` (character_kit:
`FacetModel.wristBalls`, `wristTriangles`; not in `triangleCount`, the
parts' budget). `packages/character_kit/test/wrist_export_test.dart`:
every base, bare-armed and in sleeves: the ball in the file corner for
corner where the stage hangs it, on the fore arm alone, in the part's
material, and where the stage draws it with the wrists bent hard.

### Depth bias

The Creator's renderer sorts each part of a character a little nearer
(or farther) than it stands, so glasses draw over the face, a hat over
the hair, the hair over the head, a trouser hem over the shoe, a skirt
over the thighs inside it, and the top under an open jacket and the
shade under a hem behind what covers them (engine3d `Node.depthBias`).
Every mesh node of the file says how much in its `extras.depthBias`:
metres, this character's own (scaled to its head), positive = drawn as
if nearer the camera, negative = farther; 0 for the body and the hands.
Moving parts' nodes (`mover_<name>`) and the wrist balls have theirs too.
A depth-buffered game rarely needs it (the parts stand clear of one
another); where two parts z-fight, offset the farther one's depth by it
(Godot: `render_priority` or a small depth offset in the shader; three.js:
`polygonOffset`). character_kit: `facetPartDepthBias`,
`facetMoverDepthBias` (the stage reads the same).
`packages/character_kit/test/depth_bias_export_test.dart`: every base,
layered (a hat with a propeller, glasses, earrings, an open jacket) and
see-through: every mesh node's bias as the stage's node for it.

### See-through parts

What is worn in clear plastic or glass (`FacetSpec.clear`: glasses'
lenses, jewellery, hanging earrings, a glass hat, glass tassets, the
see-through jacket) has a blended material of its own (`alphaMode:
BLEND`, unlit, double-sided): `clear_<slot>` (`clear_face`,
`clear_ears`, `clear_head`, `clear_bottom`...) and the jacket's
`plastic`. `baseColorFactor` is its tint (alpha 0.45 plastic, 0.3 glass,
0.4 the jacket); `baseColorTexture` is the page the Creator shows
through the tint, as it draws it: the gear page (earrings, bracelets
and other gear-page jewellery), the body page (a glass hat, the
jacket's picture), none where it is plain (lenses, glass plates).

The Creator draws them with engine3d's clear surfaces: what shows
through is multiplied by the colour `tint` of the way, a cover of its
own colour lies over it `cover` of the way (more at glancing angles:
`edge`), and the sun glints on it (`shine`). The material's
`extras.clear` holds those numbers: `kind` (`plastic`, `glass`),
`tintId` (the Creator's tint, e.g. `glass.cobalt`), `color` (`[r, g,
b]`, 0-1 sRGB), `tint`, `cover`, `edge`, `shine`, and `page` (`body`,
`gear` or null). engine3d's own .glb reader draws them from it as the
Creator does; a game without such a shader can use the blended
material as it is (three.js: `material.userData.clear`).
`packages/character_kit/test/clear_export_test.dart`: every base, every
see-through slot and the jacket: the tint, the page and the look's
numbers in the file as on the stage, and read back so.

### Faces

The face is a picture on the front of the head (the `mesh_face` node, the
`face` material). The file shows the neutral face and holds every other
face of this character as its own PNG image and texture, all the same
size and layout as the neutral face, so a game changes the expression by
putting another picture on the `face` material (nothing else changes:
same mesh, same UVs). The pictures, in file order, each name used once
and the same in `images`, `textures` and `textureSizes`:

| Name | What |
|------|------|
| `face_neutral` | the face at rest (texture 1, on the `face` material) |
| `face_blink` | eyes shut (for blinking: swap in for `timing.blinkLength`, 0.12 s, every `timing.blinkEvery`, 3.7 s) |
| `face_mouthClosed`, `face_mouthE`, `face_mouthO`, `face_talk`, `face_mouthA` | the lip-sync mouths, shut to wide open, the eyes at rest (the five the Mood page talks with) |
| `face_<name>` | the named faces: `smile`, `angry`, `sad`, `crying`, `surprised`, `scared`, `worried`, `determined`, `smirk`, `winkLeft`, `winkRight`, `laughing`, `pout`, `sleepy`, `embarrassed`, `disgusted`, `excited`, `thinking` |
| `mood_<name>` | every mood on the Creator's Mood page at 100% (84: `mood_joy`, `mood_anger`, `mood_sadness`, `mood_crying`, `mood_smug`, `mood_flirtyWink`, ...), in the Mood page's order |
| `mood_<name>_talk` | each mood talking: the same face (eyes, brows, tears, blush...) with the half-open talking mouth, as the Mood page's Talk shows it (84) |
| `mood_<name>_mouthClosed`, `_mouthE`, `_mouthO`, `_mouthA` | each mood with the other lip-sync mouths (set `moodTalk`; listed in `moodLipSync`) |
| `mood_<name>_lids63`, `_lids50`, `_lids25`, `_lids13`, `mood_<name>_blink` | each mood blinking: its own eyes at the in-between lid levels (percent open) and shut, its brows, tears and blush kept (set `moodBlink`; listed frame by frame in `moodBlink`) |
| `mood_<name>@50` | each mood at part strength, as the Mood page's Strength slider shows it (set `strengths`; listed in `moodStrengths`) |
| `mood_<name>@50_talk`, `@50_mouthA`, `@50_blink`, ... | the part strengths blinking and talking (set `strengthsMove`, the Full option) |

A mood picture that would come out the same as one already in the file
(a mood whose drawn-on or happy eyes a blink leaves alone, a mood whose
own mouth is already that lip-sync mouth) is not added again: the lists
name the picture it equals (`moodBlink.mood_contentment` is
`mood_contentment` six times).

**Which sets go in** (`exportFacetGlb(..., faceSets:)`, the Creator's
Save menu "Faces in .glb", also in Settings; an equip set's bare body,
`exportEquipSet(..., faceSets:)`, gets the same choice from the Save
menu; so do a game pack's anime characters and its equip sets), listed
in `faces.sets`. The Creator paints the pictures on several isolates
first (`paintFacePngs`, handed to the export as `facePngs:`): the file is
the same, byte for byte (`packages/character_kit/test/face_pngs_parallel_test.dart`,
`apps/character_creator/test/glb_export_job_test.dart`;
`test/equip_set_face_sets_test.dart` checks the equip set's):

| Option | Sets | Pictures | Size (PS1 look, 64 px faces) |
|--------|------|----------|------------------------------|
| `small` | the plain faces, every mood in full and `_talk` (the export before 2026-12-18) | 193 | about 220 KB |
| `standard` (default) | small, plus `moodBlink`, `moodTalk`, `strengths: [50]` | about 890 | about 1 MB (a Creator export with clips: about 16 to 19 MB) |
| `full` | standard, plus `strengths: [25, 50, 75]` with `strengthsMove` | about 3300 | about 3.8 MB |

At 360 and 480 (128 px faces) and 720, 1080 and Clean (256 px) each
picture is about 2 and 4 times as big.

A named face and a mood can share a word (`face_thinking` and
`mood_thinking`, `face_pout` and `mood_pout`, `face_crying` and
`mood_crying`): they are two different drawings with two names. Pictures
that come out exactly the same (a character with no mouth: its shut and
"E" mouths are its neutral face) share one copy of the bytes.

`extras.faces` says which is which:

    "faces": {
      "material": "face", "default": "face_neutral", "size": [64, 64],
      "swap": "...",
      "blink": "face_blink",
      "lipSync": [
        {"face": "face_mouthClosed", "sounds": "M B P, and rest between words"},
        {"face": "face_mouthE", "sounds": "E I (teeth showing)"},
        {"face": "face_mouthO", "sounds": "O U W (round)"},
        {"face": "face_talk", "sounds": "other sounds (half open)"},
        {"face": "face_mouthA", "sounds": "A (wide open)"}
      ],
      "expressions": ["face_smile", "face_angry", ...],
      "moods": ["mood_joy", "mood_contentment", ...],
      "moodTalk": {"mood_joy": "mood_joy_talk", ...},
      "sets": {"moodBlink": true, "moodTalk": true, "strengths": [50],
               "strengthsMove": false, "preset": "standard"},
      "moodStrengths": {"mood_joy": {"100": "mood_joy", "50": "mood_joy@50"}, ...},
      "moodLipSync": {
        "mood_joy": {"face_mouthClosed": "mood_joy_mouthClosed",
                     "face_mouthE": "mood_joy_mouthE", "face_mouthO": "mood_joy_mouthO",
                     "face_talk": "mood_joy_talk", "face_mouthA": "mood_joy_mouthA"}, ...},
      "moodBlink": {
        "mood_joy": ["mood_joy_lids50", "mood_joy_lids13", "mood_joy_blink",
                     "mood_joy_blink", "mood_joy_lids25", "mood_joy_lids63"], ...},
      "timing": {
        "blinkEvery": 3.7, "blinkPhase": 1.48, "blinkLength": 0.12,
        "moodBlinkLength": 0.2, "blinkLevels": [0.5, 0.125, 0, 0, 0.25, 0.625],
        "talkRate": 6.5, "talkCycle": ["face_talk", "default"],
        "moodTalkCycle": ["face_mouthA", "face_mouthClosed", "face_mouthE",
                          "face_mouthO", "face_talk", "face_mouthClosed"],
        "how": "..."
      },
      "textures": {"face_neutral": 1, "face_blink": 2, ...}
    }

`textures` gives each picture's texture index (its `source` is the
image; with a `gear` page the face pictures start at 3, not 2). To swap:

- three.js: `const t = await parser.getDependency('texture',
  gltf.userData.faces.textures['mood_joy'])`; give it the face's settings
  (`t.flipY = false`, `t.colorSpace = SRGBColorSpace`, `NearestFilter`
  when `textureFilter` is `nearest`) and set it as the `face` material's
  `map`.
- Godot: see In Godot below.
- Blender and other tools that drop pictures no material uses: the
  pictures are still in the file's `images`; read them by name.

**Timing** (`timing`, the Creator stage's own numbers): a blink starts
whenever `(seconds + blinkPhase) % blinkEvery` is 0 (`blinkPhase` is this
character's own offset, so people side by side do not blink together).
With no mood, `face_blink` shows for `blinkLength`. In a mood, its
`moodBlink` frames (one per `blinkLevels` entry: how open the eyes are)
show evenly over `moodBlinkLength`. Talking changes the mouth `talkRate`
times a second: with no mood through `talkCycle` (`default`: the face
without talking), in a mood through `moodTalkCycle`, each lip-sync face
swapped for the mood's own (`moodLipSync[<mood picture>]`). A blink frame
wins over a talking one (the stage closes the eyes over the talking mouth
for those 0.2 s; the file's blink frames keep the mood's own mouth).

A mood at part strength: use the nearest strength in `moodStrengths`
(nearer 0 than any: the neutral face). Its blink and talk are under its
own name (`moodBlink["mood_joy@50"]`) when the file has them (Full);
otherwise it stays still.

Real lip sync: in a mood, pick the lip-sync face for the sound
(`lipSync`) and show the mood's own (`moodLipSync`); with no mood, the
`lipSync` faces themselves. Older files (no `moodLipSync`): flip between
`mood_<name>` and `moodTalk`.

character_kit: `exportFacetGlb(..., faces: false)` leaves them out (only
the neutral face); `faceSets: FaceSets.small / standard / full` (or any
`FaceSets`) picks the sets; `facePictures(model, sets)` / `facePngs(model,
sets)` give the same pictures by the same names; `moodFaceAt`,
`faceBlinkEvery`, `faceTalkRate`... (`face_sets.dart`) are the stage's
timing. The file's blink and talk pictures match the stage's
(`FacetCharacter.faceAt`, `moodFaceAt`) frame by frame on all 11 bases
(`packages/character_kit/test/face_sets_test.dart`); review sheets of
moods blinking and talking, stage beside export:
`apps/character_creator/tool/mood_blink_sheet_test.dart`. Checked on every body (and its sizes'
ends), every look and cast characters with glasses, a beard, a mask, no
mouth and no eyes, picture by picture against the painted faces
(`packages/character_kit/test/face_export_test.dart`); review sheets
drawn from the Creator's own export:
`apps/character_creator/tool/face_export_sheet_test.dart`.

**Age.** A face's age (`design.face.age`, 0 none to 4 very old; absent in
old files, read as 0; the steps' names are character_kit's `faceAges`) is
painted into every face picture in the file (neutral, blink, the lip-sync
mouths, every named face and mood), so a game does nothing for it: it
swaps face pictures as for any character. A game that wants to know a
character is old reads `extras.design.face.age`. Read back from the file
on every base, picture by picture
(`packages/character_kit/test/face_age_test.dart`); sheets:
`packages/character_kit/tool/age_sheet_test.dart`. The older heads' hair
(`thinningTop`, `lowBun`, `setCurls`) and the grey, salt-and-pepper, white
and blue-rinse colours are ordinary hair parts and colours: in the file as
any hair (`packages/character_kit/test/elder_hair_test.dart`).


### Animations

Each clip is a Creator move played on this very character as the stage
plays it (hand placement, ankle and wrist limits solved for its body;
with a sword the sword hand's grip, with a shield the shield arm's
guard), sampled 30 times a second plus a key at the very end. Every clip
is baked on the character's own skin, exactly as the stage has it (the
legs bending round the knees, long clothes hanging) and with what it
holds in its right fist, so the joints' keys are the stage's: the arms
kept clear of a wide jacket or belly, a hand on the hip resting on it,
clapping hands meeting, a mic, bottle or vape wand (an oversized wand
by its own mouthpiece) at the lips, folded arms lying on each other, a
two-handed grip going round the head, the hands on the thighs and the
hips raised for thick legs when kneeling. The equip set's bare body
clips are fitted the same way to the bare body.
(`apps/character_creator/test/export_clips_match_test.dart` plays every
exported clip, read back, against the stage on every base.) Every clip
keys all 17 joints' rotations and the hips' translation (their height
changes; a joint that holds still is written as two equal keys). A hand
that closes into a fist also keys `handL` / `handR` scale. Every clip
also keys the `shield_L` attach point's rotation: the turn the Creator
gives a strapped shield on its strap (about the node's X) so it stays
the right way up whatever the fore arm does (character_kit's
`Weapon._settle`; identity when the fore arm is upright or at rest). A
shield .glb parented to `shield_L` turns with it, as on the stage. Linear
interpolation. Looping clips end on their last pose, not their first.
The clips stay on the spot: a game moves the root (jumps say how far;
the field moves' root motion is below).

Clip names: `<moveId>` is the move as played with what the character
carried when exported (its loadout). A variant posed for a loadout is
`<moveId>@<loadout>`, loadout one of `unarmed`, `sword`, `dualSword`,
`swordShield`, `vape` (e.g. `guard`, `guard@sword`, `guard@dualSword`,
`guard@swordShield`). A game asks for `<moveId>@<its loadout>` and falls
back to `<moveId>`.

An export writes the variants of the character's own loadout: right after
each move posed with gear in mind (a weapon class other than `unarmed`)
that the loadout plays, `<moveId>@<loadout>`, the same keys as the plain
clip. Characters never hold gear they do not carry:

| Loadout | Gear | How the battle moves play |
|---------|------|---------------------------|
| `unarmed` | nothing | fists up in the battle idles, both fore arms up before the face to guard, hands relaxed elsewhere; the stance punches |
| `sword` | a sword in the right hand | the free left hand up in a guard; the guard is a parry, the blade held across before the face; one-handed attacks |
| `dualSword` | a sword in each hand (`grip_R`, `grip_L`) | the left hand does what the sword hand does, mirrored; the attack is a two-blade combo (right, then left); the guard crosses the blades in an X. Not played: two-handed moves (`swordCut`, `swordStance`), `throwItem`, magic |
| `swordShield` | a sword, a shield on the left fore arm | the shield arm up as a guard; the guard blocks high behind the shield |
| `vape` | a vape wand in the right hand | magic (`castMagic`, `heal`, `summon`, `defendMagic`, `summonShimmy`) cast with the wand hand; the stance casts and shields. Not played: blade work (`attack`, `special`, `swordCut`, `swordStance`, the sword victories) |

A loadout's variants a game should not use for it are still written as
the plain clips (every move is in the file), but only moves it plays get
an `@<loadout>` name.

**Loadouts.** The Save menu's **All loadouts in .glb** (setting
`glbAllLoadouts`, off by default: it roughly doubles the clips) adds,
after the character's own clips, every other loadout's
`<moveId>@<loadout>` variants, and for `vape` its spells too
(`vapeCast@vape` ..., with their cues): a game whose equip screen
changes what is carried has a clip for every loadout. They are posed on
the character's own figure for that loadout's gear at its usual size,
as a character really carrying it is posed (no gear is in the file: the
game attaches the gear's own .glb, as for its own loadout). The file's
`clipSet.allLoadouts` lists, per other loadout, its `clips` (the move
ids; each is `<id>@<loadout>` in the file), its `hands` and its `carry`.
It is written for the character .glb and the equipment export; the equip
set's bare body has its own loadout's clips.

Every clip's extras also say `carry`: what the clip expects on which
attach node (`grip_R: sword`, `grip_L: sword`, `shield_L: shield`,
`grip_R: vapeWand`; none for bare hands), and `hands` (see Hands above):

| Loadout | `hands` (`L`, `R`) | `carry` |
|---------|--------------------|---------|
| `unarmed` | open, open | none |
| `sword` | open, fist | `grip_R: sword` |
| `dualSword` | fist, fist | `grip_R: sword`, `grip_L: sword` |
| `swordShield` | open, fist | `grip_R: sword`, `shield_L: shield` |
| `vape` | open, cup | `grip_R: vapeWand` |

`apps/character_creator/test/glb_hands_loadouts_test.dart` checks the
hands and gear every clip names, a potion clip's fist, and the all
loadouts set (every loadout's variants, the vape spells with their cues,
a sword variant posed as a character really carrying a sword has it).

Each animation's `extras`: `moveId`, `label`, `loop` (bool), `duration`
(seconds), `fps`, `scene` (`battle`, `field`; `dance` in the all-moves
set), `group` (below), `weaponClass` (what the move's hands are posed to
hold: `sword`, `swordShield`, `staff` or `unarmed`), `loadout`
(`asCarried`, or the variant's), `role` on `battleIdle` (`battleIdle`)
and `gearStance` (`showcase`), `gear` and `gearCan` (`held` or `stowed`: below), and for the big jumps `jump`
(`takeOff`, `apex`, `land`, `end` in seconds, `height` in metres for this
character, `distance` the game moves it forward along +Z in the air),
for vape magic `events` (below), and on a clip that carries a mood (the
Emotions clips, and the older moves a mood uses or acts out: below)
`mood` (its name), `face` (`mood_<name>`, the face texture to show
while it plays) and `faceTalk` (`mood_<name>_talk`, while it speaks).

**The dances fit the body.** Each dance in the all-moves set is baked for
this very character: a raised leg goes round the standing one, the feet
stand further apart where wide trousers or big shoes need it, and the arms
keep clear of the hips, the thighs and a thick jacket, all measured on its
own skin and clothes. So a dance taken from one character's file and
played on a differently built one can touch again: use each character's
own. What still touches, dance by dance and body by body, is in
`DANCE_CHECK.md` (`test/dance_room_test.dart` holds the limits).

**Gear held or stowed.** Each clip's extras `gear` says whether the
gear the character carries is shown while it plays: `held` (the gear
stays on `grip_R`, `grip_L`, `shield_L`) or `stowed` (a game hides it, as
the Creator's stage does). The rule is the stage's, in one place
(`moves/gear_state.dart`, `gearStowed`): gear is put away for every move
the loadout does not play (`gearSafe` false: the dances, waves, emotes,
bows, `drinkPotion`, sitting, and every move tagged `unarmed`, `walk`,
`run` and `idle` among them); the Gear page's showcase `gearStance` and
the battle moves the loadout plays hold it. The `carSeat_` clips are
`stowed` (a seated character carries nothing). A character carrying
nothing has nothing to hide. The file extras `clipSet.gear` lists the
same by move id (`held`, `stowed`), and a variant `<move>@<loadout>`
has the flag of its loadout. (A file from before this has no `gear`:
treat as `held`.) Test: `test/gear_flag_test.dart`.

**Whether it could stay in the hands.** `gear` is what our own stage does;
a game chooses for itself. Beside it every clip of a character carrying
something has `gearCan`: `held` when the gear can stay where it is while
the clip plays (the hands are free, and an ordinary weapon keeps out of the
head, the body, the legs, the other arm and the floor to within 3 cm) or
`stowed` when it can't (the hand climbs, swims, drinks or claps, or the
blade would cut in). So a hero who keeps the sword or wand out while
standing, walking, running and falling: show the gear on every clip whose
`gearCan` is `held`, and hide it on the rest. `clipSet.gear.canHold` lists
the move ids that are `stowed` on our stage but can be held. The hand is
already closed for it in the file (`hands`). It is measured with the
ordinary short and long sword, both shields and two vape wands, on a small,
a large and a kid's body: a much longer weapon may still touch, and a
shorter one may be fine where this says `stowed` (`jump` on a kid: a long
sword dips into the floor). No `gearCan` (the car clips): `stowed`. Rule:
`moves/gear_state.dart`, `gearCan`; measured by `tool/gear_can_test.dart`,
run again when moves change.

**On the floor.** `ko`, `koLying`, `dead`, `revive`, `sleep`, `lie`,
`getUp` and `sadKneel` are put on the floor by the character's own skin,
frame by frame, for its size and clothes: lying, the back or chest, the
arms and the legs touch y = 0 (thick hair and a hat give up to about
12 cm), and `ko` ends in the pose `koLying` and `revive` start in. A game
needs no lift of its own for them. Test: `test/floor_rest_test.dart`; no
joint jumps between two frames of any clip: `test/clip_smooth_test.dart`.

**Falling with something in the hand.** On the realistic bodies a gun,
sword or other held weapon does not go through the floor in the clips of
the groups `damage`, `knockback`, `down` and `fall`: where it would, it is
turned in the fist, only as far as it takes, towards lying on its side.
The turn is keyed on `grip_R` (or `grip_L`) itself, so what hangs there
follows with nothing to do; such a clip lists those nodes in
`extras.gripTurns`. Every clip of a character that carries something keys
the node (at rest elsewhere), so the next clip puts it back. It is made for
the weapon exported with the character. A machine gun's box of rounds may
sink in up to 3 cm. Test: `test/shooters_test.dart`.

**No arm snaps.** Where fitting a move to a body would throw an arm
somewhere for a frame or two (an elbow flipping over as the hand passes
its shoulder, the arm sent round the other side of a thick jacket), those
few frames are led across in the file; the poses, the timing and a throw's
own speed are the move's (`moves/steady_arms.dart`). Where no way round the
body was found the clip's extras carry `armFit`: `marker` (`yellow`),
`conflicts` (`code` `armJumps`, `level`, `part` `left arm` or `right arm`,
`at`: the second it happens, `says`) and `blocks: false`: the clip is there
and plays either way. Only the shortest body the sliders make has any
(`bedGetUp`, `clubSpread`). Test: `test/clip_smooth_test.dart`.

A big jump (`jumpBig`, `jumpBigForward`) is on it too, whatever the size
and the shoes: crouching and after the landing the feet stand on it, and
pushing off and landing on the toes nothing goes under it. Checked, with
the others, on every base size in `test/floor_rest_test.dart`.

**Root motion** (field moves, `moves/moves_remix.dart`). A looping
locomotion clip stays on the spot and has `rootSpeed`: metres a second
the game moves the root along +Z (negative: backwards), measured off a
planted foot for this character, so the feet do not slide (`walk`,
`run`, `walkBack`, `elderWalk`, the goofy walks, `push`, `pull`). A turn, the run's skid stop
and the startled jump back move the body inside the clip; at the clip's
end the game adds `rootTurnDegrees` to the root's yaw (+ turns to the
left) and moves the root by `rootOffset` (`[x, z]` metres in the clip's
starting axes, +X her left, +Z ahead), then plays the next clip from
there (`turnLeft` 90, `turnRight` -90, `turnAround` 180, `runStop`,
`jumpBack`). `sitChair` has `seatOffset` instead: where the hips sit
(`[x, z]` from the root), so a game stands the character that far in
front of the seat. `strafeLeft` and `strafeRight` (loops, the feet
facing ahead) have `rootSpeed` and `rootDir`: the way the root goes,
`[x, z]` in the character's axes (`[1, 0]` to her left, `[-1, 0]` to her
right; a clip without `rootDir` goes along +Z). `ladderClimb` (loop, rungs
0.25 m apart for the base figure, the hands with the opposite feet) has
`rootClimb`: metres a second the game moves the root up, timed off a foot
on a rung. `ledgeClimbUp` starts hanging from a ledge 1.7 m above the
root (base figure; `rootRise` says for this character) with the wrists on
its edge just ahead, and ends standing on it: at its end the game moves
the root up by `rootRise` and by `rootOffset` (`[x, z]`). `doorOpen`
reaches for a handle (door ahead, hinged on her left, pushed open),
pushes it about 30 degrees and lets go (the game swings the door the rest
of the way), and walks through: `rootOffset` at the end, and `handleAt`
(`[x, y, z]` metres from the root: the right wrist on the handle, the
handle a few cm on). `giveItem` and `receiveItem` are a pair for two
characters facing each other: the item changes hands at `handoffAt`
seconds into both, at `handoffPoint` (`[x, y, z]`, the wrists that hold
it, the item about 7 cm further ahead); stand them about
`handoffPoint.z` of each plus 0.15 m apart and start both together. The
game attaches its own item to `hand_R` (give) and hands it to the
receiver at `handoffAt`. `ladderClimbTop` climbs off a ladder's top onto
a floor 1.45 m above the root (base figure; `rootRise` says for this
character): it starts on `ladderClimb`'s first pose, so a game plays it
when the loop comes round and the root is `rootRise` under the floor, and
at its end moves the root up by `rootRise` and by `rootOffset`
(`[x, z]`). `doorPull` is `doorOpen` for a door that opens towards her
(hinged on her left): the right hand on the handle (`handleAt`), a pull
of about 30 degrees as she steps back and to her right, let go (the game
swings the door the rest of the way, towards her), and through to
`rootOffset`. **Climbing** (`moves/moves_climb.dart`, group
`world` for the ledge clips, `locomotion` for the rope and the wall):
`ledgeGrab` (jumping up, the hands catch the edge at `catchAt` seconds;
ends in the hang), `ledgeHang` (loop: straight arms, the body under the
edge), `ledgeShimmyLeft` and `ledgeShimmyRight` (loops: `rootSpeed` and
`rootDir` as strafing), `ledgeDrop` (lets go and falls; at its end the
root moves by `rootOffset` and `rootRise`, then `fall` and `land`),
`ropeClimb` (starts hanging off long arms with the knees drawn up, the
legs then stand up on the rope and the hands go up it one after the
other) and `wallClimb` (loops, `rootClimb` metres a second up: read it
from the file, it is different for each move and character).
`ledgeHang` starts and ends where `ledgeClimbUp` starts. Each has
`grip`: `kind` (`ledge`, `rope` or `wall`) and `at` (`[x, y, z]` metres
from the root, for this character: the middle of the ledge's edge, a
point on the rope's line, a point on the wall's face), so a game puts its
ledge, rope or wall there. Stairs need no clip: `walk` with foot IK. Weapons
while walking: `walk`, `run` and `idle` have no `@<loadout>` variants
and are `gear: stowed`: the stage puts the gear away for them, so a game
does too (see "Gear held or stowed").

**Platformer moves** (`moves/moves_platform.dart`), for a 3D platformer.
A clip's `from` and `next` (`{"clip": "run", "at": 0.31}`) name the clip
it follows and the one to play after it, and the second to start that
one at. A clip played once begins and ends in exactly those poses, so a
game can cut straight over; the loops (`wallSlide...`, `crouchWalk`) are
faded into over about 0.1 s. (With gear in the hand the weapon arm is
held up out of the legs' way, so fade those over 0.1 s as well.)
`airborne: true`: the root is in the air and the game moves it up, down
and along; the clip only poses the body. Everything else keeps the root
on the ground (or, swimming, `waterline` under the surface).

| Clip | What it is | What the file says for it |
|---|---|---|
| `doubleJump`, `secondHop` | a second jump in the air: a tuck and once round forwards, or a plain hop | `airborne`, `pushAt`: when to throw the root up again |
| `longJump` | off one foot from the run, stretched out, landing back into the run | `jump` (`takeOff`, `apex`, `land`, `end`, `height`, `distance`) as the other jumps |
| `wallSlideLeft`, `wallSlideRight` | loops: a hand and a foot on a wall at her left or right | `grip`: `kind: sideWall`, `side`, `at` (a point on the wall's face, metres from the root); `rootClimb` (below 0: down) |
| `wallKickLeft`, `wallKickRight` | off that wall and round to face away from it | `grip`, `kickAt`: when the foot leaves the wall (throw the root then); `rootTurnDegrees`: turn the root by it when the clip ends |
| `runTurn` | the feet brake, and she runs back the way she came | `rootTurnDegrees` 180, `rootOffset` |
| `teeterFront`, `teeterBack` | loops on an edge, facing out over it or with her back to it, the arms windmilling | `edge`: `at` (a point on the edge, metres from the root) and `way` (out over it) |
| `crouchWalk`, `crawl` | loops under something low | `rootSpeed` (metres a second, this character's) |
| `swimIdle`, `swimForward`, `swimUnder` | loops: treading water, on the surface, under it | `waterline`: metres from the root up to the surface, the same in all four (`swimUnder`: at least that deep); `rootSpeed` |
| `swimOut` | up onto a bank she faces | `waterline`, `gripAt`: when the hands have the edge; `rootRise` (the bank's top over the root) and `rootOffset`, as `ledgeClimbUp` |
| `ledgeQuickUp`, `ledgeQuickUpRun` | a quick pull-up in half a second, from `ledgeHang`, to standing or into the run (`ledgeClimbUp` is the slow one) | `grip` (`kind: ledge`, `at`: the middle of the edge), `rootRise` and `rootOffset`: move the root by them as the clip ends |
| `ledgeJumpUp`, `ledgeJumpUpRun` | the same straight from a jump: start it when the root is `grip.at[1]` under the edge and `grip.at[2]` short of it, fading over about 0.05 s. The highest ledge a character can catch is `grip.at[1]` plus how high its jump takes the root | as above, and `catchAt`: when the hands have the edge |
| `landHard` | from high up: down on the knees and hands, then up | `rootOffset` |
| `glideHang` | a loop, hanging by both hands | `airborne`, `grip`: `kind: bar`, `at` (the middle between the fists: put the glider's bar there) |
| `groundPoundStart`, `groundPoundFall` (loop), `groundPoundLand` | round in the air, straight down, both feet into the ground | `airborne` on the first two |

The skid to a stop is `runStop`, the plain jump `jump` or `jumpBig`,
hanging from a ledge the climbing clips above. On a character whose arms
are shorter than its head is tall (kids, big hats) the glider's bar is
held in front of the forehead or face instead of over it: read `grip.at`.
A sword, a shield or a wand stays in the hand (`gear: held`,
`@<loadout>` variants) in all of these but `crawl`, `swimForward`,
`swimUnder`, `swimOut`, `landHard`, `glideHang` and the ledge pull-ups,
which need both hands (`stowed`), and `wallSlideLeft` and `wallKickLeft`
with two swords (the left hand is on the wall).

**Vape magic** (`moves/moves_vape.dart`). With a vape wand (loadout
`vape`) the magic attack, healing and summons are vape spells: the wand
to the lips, a draw (the chest rises, the shoulders lift), a held beat,
then the cloud blown at the target. `castMagic@vape` plays `vapeCast`,
`heal@vape` `vapeHeal`, `summon@vape` `vapeSummon` (and their plain
`castMagic`, `heal`, `summon` in a vape export too); a vape export also
carries `vapeCast`, `vapeCastBig` (a big spell: a huge cloud blown up and
round), `vapeHeal` and `vapeSummon` by name. Other loadouts never carry
them, and keep their own magic. Each of these clips has `events`, the
effect cues a game fires (one now, at the exhale):

```json
"events": [{"t": 1.38, "effect": "smoke_jet", "at": "castPoint",
            "dir": [0, -0.05, 1], "offset": [0, 0.023, 0.332]}]
```

- `t`: seconds into the clip; `effect`: a `packages/vfx_kit` effect
  (`smoke_jet` the magic attack and summons, `smoke_cloud_big` the big
  spell, `smoke_puff` healing);
- `at`: where it starts, on the `head` joint plus `offset` (the head's
  own axes, metres, at the character's own size, written for each
  character). `mouth`: the lips, measured on that character's own face:
  the very point its vape wand's mouthpiece is put to while drawing, so
  smoke from the mouth leaves the lips on every build and size (about
  `[0, 0.023, 0.132]` on Juno; a kid's head is bigger, its lips further
  out). `castPoint`: like a JRPG, casts and blown smoke start a little in
  front of the face, the same way for every character: the `mouth` point
  plus 0.20 m straight ahead along the head's +Z (scaled by size; about
  `[0, 0.023, 0.332]` on Juno). The summon (`vapeSummon`, `summon@vape`)
  is blown straight up from the `mouth`, the wand lowered first; the
  other spells from the `castPoint`. (No attach node: the game puts the
  effect there itself. `test/mouth_point_test.dart` checks the point on
  every base.)
- `dir`: the way it is blown, in the character's own axes (+X its left,
  +Y up, +Z ahead; not normalised).

More vape clips, in a vape export by name (`moves/moves_vape.dart`;
`test/vape_moves_test.dart` checks every base: the mouthpiece at the
lips through the draw, the feet on the floor, the free arm out of the
body, and the events below in the .glb):

- Two more summons. `vapeSummonGround`: she bends over and blows the cloud
  down (`smoke_jet` from the `mouth`, `dir` down and ahead), then a second
  event a little later, `summon_fog` at `ground`: the spot on the ground
  in front of her, on the character's root (not the head), `offset`
  `[0, 0, 0.9 x size]`; play `summon_rise` there as the monster rises out
  of the fog. `vapeSummonRing`: one big smoke ring blown ahead
  (`summon_ring` from the `castPoint`); where it lands, play
  `summon_portal` and walk the monster out through it (see the Summon
  family under Effects).
- Seven puffs, each a draw in its own pose then the cloud blown its own
  way (one event each): `vapePuffLean`, `vapePuffStance`,
  `vapePuffNod`, `vapePuffHip`, `vapePuffRock`,
  `vapePuffAside`, `vapePuffSky` (`smoke_puff`, `smoke_wisps`,
  `smoke_rings` or `smoke_haze`). Idle flavour for a game to pick from at
  random, so a vaping character never looks the same twice.

The limit breaks are weapon flourishes, one version per loadout
(`limitOverdrive@sword`, `@dualSword`, `@swordShield`, `@vape`,
`@unarmed`; the plain name is the one for what the character carries).
They play once (3-5 s) and their `events` time the blows:
`{"t": 0.9, "event": "hit"}` at each hit (for damage numbers). The vape
versions also carry smoke cues as above: `smoke_cloud_big` at the
exhale after the draw, `smoke_trick` / `smoke_rings` with the blows
(those have `at` and `offset`; hit events do not).

The game set (`glb_moves.dart`, `gameClips`), by scene and group:

| Scene | Group | Clips |
|-------|-------|-------|
| battle | showcase | `gearStance` |
| battle | enter | `battleEnter` (from standing into the stance) |
| battle | idle | `battleIdle`, `battleIdleHigh`, `battleIdleEase`, `idleRap`, `idleBounce`, `idleScratch`, `idleTwoStep`, `swordStance`, `boxBounce`, `boxShuffle` (boxing) |
| battle | step | `stepForward` (out of the line to act), `stepBack` (back into it) |
| battle | attack | `attack`, `special`, `swordCut`, `punch`, `kick`; the kicks: `kickSnap`, `kickFront`, `kickHighRound`, `kickSpinBack`, `kickSpinHigh`, `kickSideDouble`, `kickLowFlurry`, `kickJump`, `kickKungFu`, `kickHandstand`, `kickPunt`; boxing: `boxJab`, `boxHook`, `boxKnees` |
| battle | magic | `castChant` (loop: the charge before a cast), `castMagic`, `defendMagic`, `heal`; a vape wand's `vapeCast`, `vapeCastBig`, `vapeHeal` |
| battle | item | `useItem` (a potion held up), `throwItem` |
| battle | damage | `hit`, `hitHeavy`, `hurt` |
| battle | knockback | `knockedBack` |
| battle | guard | `guard`, `boxCover` |
| battle | dodge | `dodgeStep`, `dodgeSlide`, `boxDuck` |
| battle | summon | `summon`, `summonShimmy`; a vape wand's `vapeSummon`, `vapeSummonGround`, `vapeSummonRing` |
| battle | status | `confused`, `poisoned`, `dozing`, `lowHealth` (the weak idle at low HP), `stunned`, `petrified`, `berserk` |
| battle | victory | `victory`, `victoryClap`, `victoryDance`, `victoryDanceSword`, `victoryRap`, `victoryRapSword`, `victoryMic` |
| battle | limit | `limitOverdrive`, `limitSteelRush`, `limitStarfall`, `limitWildWings` |
| battle | down | `ko`, `koLying`, `dead`, `revive` |
| battle | flee | `flee` (turning tail), `fleeRun` (loop: running away) |
| field | idle | `selectIdle`, `idle`, `idleLong`, `fidget`, `elderIdle` (older: stooped, loop), `teeterFront`, `teeterBack` (on an edge, loops) |
| field | swim | `swimIdle`, `swimForward`, `swimUnder` (loops), `swimOut` (onto a bank): Platformer moves |
| field | cheer | the celebration jumps: `cheerWideJump`, `cheerWaveHop`, `cheerClaspHop`, `cheerHeelJump`, `cheerFists`, `cheerOneArm`, `cheerFloatHop`, `cheerFlip`, `cheerPrance`, `cheerBunnyHop`, `cheerBigLeap`, `cheerTwirl` |
| field | fall | falling down: `fallBackSplash`, `fallKneesHands`, `fallBuckle`, `fallDiveOver`, `fallCurlUp`, `fallWornOut`, `fallTripReach`, `fallBellySlide`, `fallFaceFirst`, `fallSlipGetUp`, `fallSlipFeetUp`, `fallCollapse`, `fallDespair`, `fallThrownBack`, `offBalance`, `skyDive` |
| field | locomotion | `walk`, `run`, `elderWalk` (older: slow and stooped), `walkLoose`, `walkHeadBack`, `walkStomp`, `walkCool`, `walkPunch`, `walkBouncy`, `walkFling` (goofy walks), `walkPocket` (slow, a thumb in the pocket), `walkBack`, `runStop` (skid), `push`, `pull` (a block), `strafeLeft`, `strafeRight`, `ladderClimb`, `ladderClimbTop`, `ropeClimb`, `wallClimb`, `runTurn`, `crouchWalk`, `crawl` (Platformer moves) |
| field | turn | `turnLeft`, `turnRight`, `turnAround` (on the spot) |
| field | jump | `jump` (the small hop), `jumpBig`, `jumpBigForward`, `joyHop`, `jumpBack` (startled, "!"), `fall` (loop), `land`, `doubleJump`, `secondHop`, `longJump`, `wallSlideLeft`, `wallSlideRight`, `wallKickLeft`, `wallKickRight`, `landHard`, `glideHang`, `groundPoundStart`, `groundPoundFall`, `groundPoundLand` (Platformer moves) |
| field | talk | `talk`, `nod`, `shake`, `shrug`, `think`, `point` |
| field | gesture | `wave`, `bigWave`, `cheer`, `clap`, `fistPump`, `bowSmall`, `bow`, `bowDeep`; `gestThumbsUp`, `gestConfetti`, `gestHipSwing`, `gestSalute`, `gestPerfect`, `gestShyFingers`, `gestBeckon`, `gestWatching`, `gestShoulderRoll`, `gestPalmTap`, `gestSnapStick`, `gestThroat`, `gestFistChin`; `swagHighStep`, `swagCollar`, `swagShades`, `swagTense`, `swagFistPoint`, `swagArmChop`, `swagHopOut`, `swagFoldAway`, `swagArmsUp`; `dramaHideFace`, `dramaHips`, `dramaHandPlay`, `dramaFinger`, `dramaHairBounce`, `dramaLaugh`, `dramaScream`, `dramaCartwheel`, `dramaSplits`, `dramaNails`, `dramaWhat`, `dramaPhone`, `dramaHairFlick`, `dramaHairToss`, `dramaComeHere`, `dramaPresent`; `partyStomp`, `partyCheer`, `partySharp`, `partyHeadHands`, `partyWide`, `partyStageSing`, `partyCrawl` |
| field | emote | `taunt`, `angryFists`, `startled`, `shyTwist`, `sad`, `sadKneel` |
| field | world | `lookAround`, `inspect`, `openChest`, `pickUp`, `leanWall`, `doorOpen`, `doorPull`, `ledgeQuickUp`, `ledgeQuickUpRun`, `ledgeJumpUp`, `ledgeJumpUpRun` (Platformer moves), `ledgeClimbUp`, `ledgeGrab`, `ledgeHang`, `ledgeShimmyLeft`, `ledgeShimmyRight`, `ledgeDrop`, `giveItem`, `receiveItem` |
| field | item | `drinkPotion` |
| field | rest | `sit`, `standUp` (from the floor), `sitChair`, `standFromChair`, `kneel`, `crouch`, `sleep`, `lie`, `getUp` (from lying) |
| field | townRest | at a stool and counter, on a sofa, in a bed: see "Everyday moves" below (each clip says where its furniture stands) |
| field | townWork | work with a tool in the hand (wrench, hammer, welding torch, broom) at a bench, at something low, under a vehicle: see "Everyday moves" below |
| field | townShop | the keeper behind a shop counter (standing, waving a customer over, handing something across, wiping a glass) and cooking at a stove: see "Everyday moves" below |
| field | townThings | with a thing in the hands: a hand radio, a map, typing standing at a console, binoculars, carrying a box (standing, walking, putting it down, picking it up), petting an animal, a throw with a pull first: see "Everyday moves" below |
| field | townStack | carrying two old monitors stacked in both arms (walking, standing, a near miss, knocked over, getting up) and the runner who crashes into somebody: see "Carrying a stack" below |
| field | townStand | townspeople standing about, all loops: the weight on one leg, arms crossed, hands on the hips, hands behind the back, checking a wristwatch, tapping a foot, rocking on the heels, scratching the head, a stretch: see "Everyday moves" below |
| field | townTalk | two people talking, all loops: calm talk, excited talk, arguing, explaining with the hands, whispering behind a hand, listening and nodding, doubtful listening, laughing along: see "Everyday moves" below |
| field | townBeats | short scene beats: pointing the way, beckoning, a step back in surprise, looking up at something huge, looking down over an edge, kneeling to a child, a hand to the heart, a lookout, shivering, wiping the brow, a cough: see "Everyday moves" below |
| field | townSeat | sitting and talking on a bench or at a table: sitting down, sitting, talking, listening, getting up: see "Everyday moves" below |
| field | townHatch | a hatch in a deck (a tank's turret, a boat, a roof): climbing down into it, standing waist-deep in it, climbing out: see "Everyday moves" below |
| field | manners | `eshaku`, `keirei`, `saikeirei` (standing bows of 15°, 30° and 45° from the hips, the hands at the sides), `eshakuFolded`, `keireiFolded`, `saikeireiFolded` (the same with the hands folded in front), `seizaBow` (kneeling, the hands down flat on the floor), `dogeza` (from kneeling, the hands flat and the forehead down, held), `shrineBow` (two deep bows, two claps, the hands held together, one deep bow), `gassho` (prayer hands, held), `nodSmall` (once), `aizuchi` (listening nods, loop) |
| field | emotion | a body pose for every mood on the Mood page (84), held with a gentle idle loop (breath, weight shifts, a shiver where it fits): `emo<Mood>`, e.g. `emoJoy`, `emoContempt`, `emoCuriosity`, `emoGrief`, `emoSulk`, `emoBlankStare`; sadness, anger, thinking and cheer use the older `sad`, `angryFists`, `think` and `cheer` (in their own groups above). Every one loops. |
| field | pose | the model poses, each held with a little life (the breath, a small shift of the weight), looping: `poseHipsBack` (hands on hips, turned three-quarters away, looking back), `poseHipsCross` (hands on hips, a hip out, legs crossed), `poseLookout` (side on, a knee raised, a hand shading the eyes, the other on the hip), `poseSitBack` (sitting on the floor leaning back on the hands, a leg kicked up), `poseWallLean` (a shoulder on a wall, ankles crossed, the back of the hand to the forehead), `poseOverShoulder`, `poseHandInHair`, `poseHandsBehindHead`, `poseHipLookAside`, `poseLeanThigh`, `poseHandsFront`, `poseHoldElbow`, `poseStep`, `poseBelt`, `poseArmsFolded` (ten standing fashion poses), `poseHemKick` (a foot kicked up behind, hands low in front, looking down over the shoulder; carries the mood `contentment`), `posePower` (a leg straight out to the side, chin up), `poseArmOnHead` (a fore arm on the head, a thumb in the pocket). Each one-sided pose has a mirrored twin, `<id>Mirror` (all but `poseHandsBehindHead`, `poseHandsFront`, `poseBelt`): the twins are in the "all moves" file only, and both name each other (`twin`, see Model poses). |

**A fight, clip by clip** (one clip for each thing a JRPG battle does; the
`@<loadout>` variant first where there is one):

| A fight needs | Clip | Once / loop |
|---------------|------|-------------|
| entering the fight | `battleEnter` | once |
| waiting for a turn | `battleIdle` (others: `battleIdleHigh`, `battleIdleEase`, the remixed idles) | loop |
| waiting, low on health | `lowHealth` | loop |
| stepping out to act, and back | `stepForward`, `stepBack` | once each |
| attacking: a sword, two swords, a sword and shield | `attack`, `special`, `swordCut` (`attack@dualSword` is the two-blade combo) | once |
| attacking with bare hands | `punch`, `kick` | once |
| attacking with a vape wand | `vapeCast`, `vapeCastBig` (`castMagic@vape`) | once |
| charging a spell | `castChant` | loop |
| casting | `castMagic`, `heal`, `defendMagic`, `summon` | once |
| using an item | `useItem` (on self or an ally), `throwItem` (at a target) | once |
| guarding | `guard` | loop |
| dodging | `dodgeStep`, `dodgeSlide` | once |
| being hit | `hit`, `hitHeavy`, `hurt`, `knockedBack` | once |
| status effects | `poisoned`, `dozing`, `stunned`, `petrified`, `berserk`, `confused` | loop |
| going down | `ko`, then `koLying` (or `dead`) | once, then loop |
| getting back up | `revive` | once |
| winning | `victory` and the other victories | once |
| running away | `flee`, then `fleeRun` | once, then loop |
| limit breaks | `limitOverdrive`, `limitSteelRush`, `limitStarfall`, `limitWildWings` | once |

The weapons the Creator makes are swords, shields and vape wands, so
those are the attacks there are (no staff, axe or bow clips).

**Battle root motion** (`moves/moves_remix.dart`, `battleRoot`), as the
field moves': `stepForward` and `stepBack` move the body inside the clip
(the front foot leads going ahead, the back foot going back), and at
their end the game moves the root by `rootOffset` (`[x, z]`; 0.4 m on
Juno, scaled with the body); `flee` draws the feet in from the stance
and turns half round on the spot: at its end the game adds
`rootTurnDegrees` (180) and `rootOffset`, then plays `fleeRun`, a loop
on the spot the game moves along +Z at `rootSpeed` (the run's speed).
`battleEnter` stays on the spot. `useItem` holds the potion in the left
hand (the right holds the sword): its clip's `props` say `potionLeft` on
`grip_L` (Props, below). Two swords do not play `useItem` or
`castChant` (both hands are full), as with `throwItem` and the magic.

**Model poses** (`moves/moves_photo.dart`). Poses to show a character
in, and to test a body on. Like every clip they are baked on the
character: a hand on a hip, the thigh, the belt, the pocket, the other
elbow, the back or the top of the head, the brow or the forehead lands
on that figure's own surface; standing feet stay where they stand; the
sitting pose sets the seat, the standing foot and both hands on the
floor. A pose is written facing the way the body does and turned to how
it is shown from the front (the character's +z): `poseHipsBack` and
`poseOverShoulder` show the back with the head turned round,
`poseLookout` and `poseArmsFolded` are side on. A game that wants
another view turns the character. Each is also on the Pose page
(`clipSet.poses`, stopped at 0 s).

An arm that is laid on nothing hangs beside the body as that body is
built, clothes and all: on the widest, shortest ones it hangs a little
further out, but it does not stick out or fold sideways at the elbow,
and its hand stays out of the clothes.

The mirrored twins stay out of the game's set of moves: they are baked
only into the "all moves" file. Every file still lists all of them in
`clipSet.poses`, and each one-sided pose's entry there has
`twin: <the other's id>` beside `inFile`, so a game reads a pose, sees
its twin's name and whether this file holds it, and asks for the
"all moves" export when it wants it. In the "all moves" file the clip's
own extras carry the same `twin`.

Two kinds carry extra data in the clip's extras:

- `poseWallLean` (and its twin): `wall: {side, x, touchHeight}`. The
  wall is not in the clip. `side` is the side of the body that leans
  (`left` / `right`), `x` the wall's plane in the character's own space
  in metres (+x is its left; the wall runs along the way the character
  faces, so stand the character with its origin `|x|` from the wall),
  `touchHeight` how high up the body meets it. Measured on the
  character's own shape, so a wide jacket stands further off.
- `poseSitBack` (and its twin): `onFloor: true` (the root stays on the
  floor; play it where there is room behind for the hands).

Test: `test/photo_poses_test.dart` (every pose on every base and the
realistic body; the clips and their extras read back from a `.glb`).
Sheets: `tool/photo_pose_sheet_test.dart`.

**Emotions** (`moves/moves_emotion.dart`). Each mood's body pose
names its face in its extras: `mood`, `face` and `faceTalk` (the
textures under Faces above), so a game shows the pose and the face
together. The one-off moves that act a mood out carry their mood the
same way: `joyHop` (joy), `shrug` (confusion), `shyTwist` (shyness),
`sadKneel` (grief), `startled` (startled), `taunt` (tease). Like every
clip they are baked on the character: hands laid on the figure (cheeks,
mouth, temples, heart, a hip, the knees) land on it on every build and
size, folded arms lie across the chest, and kneeling and squatting keep
to the floor. Where a short arm does not reach round a big head to
the back of it (or across to its forehead or mouth), the hand lies nearer
its own side of the head, the first place it reaches in every key without
going through the head. `emoGrief` and `emoLoneliness` kneel (as
`kneel` ends, up off the heels: play it before them and `standUp` after); `emoSulk`
squats. Test: `test/emotion_moves_test.dart` (every mood's pose in the
export with its mood; feet, arms and hands on every base).

**Older people** (`moves/moves_elder.dart`). `elderIdle` and `elderWalk`
are an older way to stand and walk, in every character's file like any
field clip (they are moves, not a body: a game plays them in place of
`idle` and `walk` for whoever it wants old, with or without an aged
face). Stooped from the hips up, the head carried ahead, knees a little
bent; the walk takes short low steps at about a third of `walk`'s
`rootSpeed` (its own `rootSpeed` is in the clip, measured off the planted
foot for this character). Test: `test/elder_moves_test.dart` (all eleven
bases, and read back from the file); sheets:
`tool/elder_moves_sheet_test.dart`.

**Goofy walks** (`moves/moves_goofy.dart`). Eight looping walks in every
character's file, to play in place of `walk` for whoever it suits, each
with its own `rootSpeed`: `walkLoose` (long loose steps), `walkHeadBack`
(slow, head thrown back, arms wobbling out), `walkStomp` (leaning in, big
lunges), `walkCool` (hunched, a hand at the jacket, one arm swinging
across), `walkPunch` (high knees and punches), `walkBouncy` (deep bouncy
steps, arms pumping), `walkFling` (long steps, the arms flung about) and
the calm one, `walkPocket` (upright, in no hurry, a thumb hooked in the
pocket, put there on each body).
`walkPunch` and `walkBouncy` are posed for closed fists (the clip's
`hands`: `L` and `R` `fist`). They are for empty hands: a character with a
weapon puts it away (`gear`). Test: `test/goofy_walks_test.dart`.

**Celebration jumps** (`moves/moves_cheers.dart`, scene `field`, group
`cheer`). Twelve, in every character's file: `cheerWideJump`,
`cheerWaveHop`, `cheerClaspHop`, `cheerHeelJump`, `cheerFists`,
`cheerOneArm`, `cheerFloatHop`, `cheerPrance`, `cheerBunnyHop` and
`cheerTwirl` loop; `cheerFlip` (a front flip) and `cheerBigLeap` play once,
standing at both ends. `cheerPrance` and `cheerTwirl` go once round and end
facing as they began. All stay on the spot (the flip lands about 0.3 m
ahead inside the clip). `hands` says which are posed for fists.

**Short dances** (`moves/moves_short_dances.dart`, scene `dance`, in the
all-moves file). Thirteen loops of a step or two (`shortKickSpin`,
`shortLeanBack`, `shortHipsLow`, `shortHipSway`, `shortWideRock`,
`shortSpinDrop`, `shortKissKick`, `shortElbowFrame`, `shortHipHitch`,
`shortLeanStep`, `shortKneeTurn`, `shortDropBounce`, `shortCrossKick`),
1.6 to 4 seconds, to play alone or one after another.

**Falls** (`moves/moves_falls.dart`, scene `field`, group `fall`).
Sixteen. They play once and end where the figure comes to lie, kneel or
sit: hold the last key for as long as it stays down (`fallSlipGetUp` gets
back up by itself). `offBalance` (arms going round at the edge of
something) and `skyDive` (falling through the air, belly down, no floor
under it) loop. The travel of a trip, a slide or a dive is inside the clip.

**Kicks and boxing** (`moves/moves_kicks.dart`, `moves/moves_boxing.dart`,
scene `battle`). Eleven kicks and seven boxing moves for bare hands, on the
spot, from a guard and back to it (`boxBounce` and `boxShuffle` loop; the
rest play once). Every blow has its cue in `events`:
`{"t": 0.42, "event": "hit", "at": "footR"}`, `at` being the joint that
lands it (`footR`, `footL`, `handL`, `handR`, or `lowerLegR` for a knee), so
a game knows when to deal the damage and where to put its spark.

**Gestures** (`moves/moves_gestures.dart`, scene `field`, group `gesture`).
Thirteen. `gestHipSwing`, `gestShyFingers`, `gestBeckon`,
`gestShoulderRoll`, `gestPalmTap` and `gestFistChin` loop; the others play
once from standing and back. Several are posed for a hand shape of their
own (the clip's `hands`: `thumbsUp`, `point`, `peace`, `pinch`, `flat`,
`chop`, `fist`): show that shape while the clip plays (Hands, above). With
a hand shape left out of a game's files the open hand still reads.

**Swagger** (`moves/moves_swagger.dart`, scene `field`, group `gesture`).
Nine for showing off. `swagHighStep` (knees up, arms thrown), `swagCollar`
(tugging the collar) and `swagHopOut` (a deadpan hop out and in) loop.
`swagShades` (glasses whipped off, the head tossed back; the glasses
themselves stay with the game: hide them at about 1.4 s), `swagFistPoint`
(a big wind-up, a fist out ahead) and `swagArmsUp` (arms flung up, a knee
out) come back to standing. `swagTense` (fists drawn in, shaking),
`swagArmChop` (a chop into a guard) and `swagFoldAway` (arms lifted wide
and folded away) end in their last pose, to be held or followed by
another clip. Hand shapes as with the gestures (`pinch`, `fist`,
`point`). Arms crossed and rocking is `standCrossedRock` (Everyday,
`townStand`).

**Drama** (`moves/moves_drama.dart`, scene `field`, group `gesture`).
Sixteen big feelings and showpieces. `dramaHips` (swaying, the hands framing
the hips), `dramaHandPlay` (a little dance of the hands) and
`dramaHairBounce` (a low bounce, a hand in the hair) loop.
`dramaHideFace` (both hands over the face; they are put on each body's own
face) and `dramaScream` (from hands and knees up to scream at the sky)
end in their last pose. `dramaFinger` (the `middle` hand on the left),
`dramaLaugh` (fists up, head back) and `dramaSplits` (a leap into the
splits and up again) come back to standing. `dramaCartwheel` (a step
into a lunge, one palm down, then the other, the legs over wide, one foot
down, then the other) travels: each palm and foot that is down stays on
its spot on the floor, placed for each body's own arms and legs, and its
`rootOffset` says where it ends.
`dramaNails` (biting the nails, the finger tips put on each body's own
mouth), `dramaHairFlick` (a half turn, the hair flicked back),
`dramaHairToss` (on the knees, both hands sweeping the hair back) and
`dramaPresent` (arms swept wide) end in their last pose; `dramaWhat` (both
palms out) and `dramaComeHere` (a slow look, a small wave) come back to
standing. `dramaPhone` (reading a phone, shouting at it, looking up)
loops, the right hand a `cup` a game lays a phone in.

**Party and stage** (`moves/moves_party.dart`, scene `field`, group
`gesture`). Six loops: `partyStomp`, `partyCheer`, `partySharp` (arms
snapped and held), `partyHeadHands`, `partyWide` (arms rolled, then
overhead) and `partyStageSing` (a mic at the mouth, then held up for the
crowd: the right hand is a `grip`, the left `point`s). `partyCrawl` plays
once: from a crouch onto all fours, a hair whip, and back up to sit on the
heels.

All of these are written by where the feet stand (`moves/moves_planted.dart`), so a
standing foot keeps its spot on every body, and a fall comes to rest on the
floor by the figure's own skin. Test: `test/planted_moves_test.dart`.

**Walking stick** (`moves/moves_stick.dart`). A character exported
**with a walking stick in its right hand** (Weapon Creator, type
*Walking sticks*) also carries `stickLean` (idle, looping) and
`stickWalk` (locomotion, looping, with its own `rootSpeed`): the older
stand and walk, leaning on it. Without a stick there are none, and they
have no `@<loadout>` variants. The file's `clipSet.stick` says how to use
them: `{"lean": "stickLean", "walk": "stickWalk", "down": 0.55, "scale":
[x, y, z]}`.

- **Set the stick's own `.glb` on `grip_R` with `scale`**, not with the
  attach node's `gearScale`: a stick is cut to its owner's height (y), so
  its foot meets the floor. Any stick fits any character this way if both
  files are exported for each other; a stick of another length needs the
  character exported again with it.
- The stick's `stick_tip` node is its foot. It stands on the floor all
  through `stickLean`, and in `stickWalk` from the start of the clip to
  `down` of its length, with the left foot, going back exactly as fast as
  `rootSpeed` moves the character (so it does not slide); then it is
  lifted and set down ahead.
- The right hand is a fist round the handle in both clips.

Test: `test/stick_moves_test.dart` (all eleven bases, read back from both
files at 60 frames a second); sheets: `tool/stick_sheet_test.dart`.

`seizaBow` and `dogeza` start and end kneeling (play `kneel`
before them and `standUp` after). Like every clip, the manners clips
are baked on the character's own skin, so their hands land flat on the
floor and the forehead touches it on every build and size, and `kneel`
ends in the same pose they start from: sitting on the heels, a skirt tucked under. Trousers bend round the knee
and long skirts lie over the legs and on the floor while
kneeling, in the `.glb` as on the stage (the leg bends and the cloth
bones, keyed in every clip: see "Cloth bones and leg bends").

### Everyday moves

What the people of a town do (`moves/moves_everyday.dart`): each clip is
played at furniture or with a thing in the hand, and says what a game
needs to set that up in its extras `everyday`. They are in every
character's .glb (scene `field`), baked on the character's own shape: a
seat, a sofa or a bed is under the character's own underside (thick or
thin, the hips are fitted to the top and the legs bent again so the feet
stay where they were), and the hands lie on the counter, the lap, the
bed or the character's own belly and come to its own lips.

`everyday` has:

| Key | What it is |
|---|---|
| `scale` | this character's size against the base figure (its hips' height / 0.865): all the numbers below are already multiplied by it |
| `furniture` | a list, each `kind` (`stool`, `counter`, `sofa`, `bed`, `bench`, `stove`, `console`: the keys typed on standing, `workpiece`: the low thing being repaired, `creeper`: the low board a mechanic lies on, `vehicleUnderside`: here `at.y` is how high the underside is over the floor and the body is under it, `hatch`: an opening, `size` is the hole and `at.y` its rim), `at` (`[x, y, z]` metres from the root, the clip's start axes, +X her left, +Z ahead: the middle of its top surface, `y` the top's height), `size` (`[wide along X, deep along Z]` of the top) and, on the piece the body sits or lies on, `rests: true`; on the table of the seated table clips also `pushedOut`: `at` while she sits down or gets up. The table is drawn in over the knees (its edge just clear of this character's belly), so a game that keeps it still has her slide in along the bench, or draws the table in during `benchSit` |
| `held` | only when a hand holds something: a list, each `item` (what to show: `glass`, `wrench`, `hammer`, `weldingTorch`, `weldingMask`, `broom`, `goods`: whatever is handed over, `cloth`, `pan`, `spoon`, `radio`, `map`, `binoculars`, `box`, `thrown`: whatever is thrown, `phoneHandset`: On the phone, below), `hand` (`right`, `left`, or `both`: on the right hand's node, the left hand placed on it too), `attach` (`grip_R` or `grip_L`: the node a game parents its own item to), `take` and `release` (seconds into the clip: in the hand between them; none: held from the start or to the end), `from` and `to` (`[x, y, z]`: where it stands before it is taken and after it is put down; a box: the middle of its base), `size` (only on a thing held between both hands: `[wide, tall, deep]` the hands are placed for, the `wide` side between them), `turn` (only on the phone: degrees about +Y the thing at `from` / `to` is turned from facing +Z) |
| `workAt` | only on work clips: `[x, y, z]`, the spot the tool works on (the bolt, the nail, the middle of the weld seam, the middle of the pan, the back of the animal being petted): where a game puts the thing being worked on, sparks or dust |
| `startsAt`, `endsAt` | only on the clips that start (`hatchIn`) or end (`hatchOut`) standing somewhere else than at the root: `[x, y, z]`, where the feet stand then, metres from the root |
| `cues` | only where the clip has moments a game hangs a sound or an effect on: a list, each `name` and `at` (seconds into the clip). `hit`: a hammer blow lands; `sparksOn` / `sparksOff`: the weld burns between them; `shake`: the pan is thrown forward; `talkOn` / `talkOff`: she talks into the radio between them; `stroke`: the hand comes down on the animal's back; `release`: the throw lets go; `take` / `hangUp`: the handset leaves the phone, is back on it |
| `fit` | only on `underCarWork` (below) and on clips with a hand at the character's own face (`stoolDrink`, `radioTalk`, `binocularsLook`, `standScratchHead`, `talkWhisper`, `listenDoubt`, `lookout`, `wipeBrow`, `cough`, the phone's): whether THIS character's arms get there, measured on its own solved arms when the clip is made, not from the kind of body. `handReachesFace` (true or false), `short` (metres the worse hand stays from its place; 0: it is there), `marker` (`green`, `yellow` up to 10 mm short, `red` beyond, as in "Fit markers"), `conflicts` (none on a green: each `code` `handShortOfFace`, `level`, `part` `right hand` or `left hand`, `into` `mouth`, `chin`, `brow`, `eyes`, `ear` or `head`, `mm`, `says`) and `blocks: false`: the clip is there and plays either way, a game picks another beat for that character if it minds. A `conflicts` entry `armInBody` (`part`, `mm`): the arm that hangs free in the clip stays in this character's body or clothes. On `underCarWork` `fit` says instead whether the head with its hair and hat stays under the vehicle: `headFitsUnder`, `through` (metres it goes through the underside), `marker`, `blocks: false` and `conflicts` (`code` `headThroughVehicle`, `part` `head`, `into` `vehicleUnderside`, `mm`, `says`): take the hat off, stand the vehicle higher or pick another worker |

A game stands the character on the root, puts its own stool, counter,
sofa or bed at `at` (a seat's top at `at.y`; a bigger or smaller
character says its own heights, so furniture of one size fits the
characters whose numbers match it), and plays the clip. A held item is
the game's own model: parent it to `attach` from `take` to `release`,
and stand it at `from` / `to` otherwise (in `counterHand` `to` is in the air: the customer's hand
takes it there). A thing in both hands (`hand: both`: the box, the map,
the binoculars) is easiest put midway between `grip_L` and `grip_R`,
turned as the line from one to the other. The clip's `hands` says `fist`
for a hand that holds (not for the box: the hands are flat on its
sides). A tool's handle lies along the closed fist, its
working end on the thumb's side (a broom's head is on the little
finger's side, 0.93 m x `scale` from the right fist, its top end 0.42 m
x `scale` above it; the left hand holds it 0.26 m x `scale` higher).
Gear is put away for all of them (`gear:
stowed` when the character carries any).

| Group | Clips |
|---|---|
| `townRest` | `stoolSit` (once: a stool behind her, a counter ahead; a hand each side on the counter, one foot up on the stool's rest, pushed up and back onto the seat, ends as `stoolIdle` starts), `stoolIdle` (loop: seated, the fore arms on the counter, a glance aside), `stoolDrink` (once, from and back to `stoolIdle`: takes the `glass` standing by the right hand, drinks with the head back, puts it down), `stoolOff` (once: down off the stool, standing where `stoolSit` started), `sofaFlop` (once, then held: drops back onto a sofa behind her, worn out, and slumps; ends as `sofaSlump` starts), `sofaSlump` (loop: slumped, the legs out on their heels, the head back, slow breaths), `bedGetIn` (once: a bed behind her, lying across, the pillow to her right; sits on its edge, swings the legs up and round, lies back; ends as `bedSleep` starts), `bedSleep` (loop: asleep on the back, the right hand on the belly), `bedGetUp` (once: sits up, legs off the side, stands where `bedGetIn` started) |
| `townWork` | all loops, the tool in the hand from start to end. `wrenchStand` (at a `bench`: the left hand braced flat on it, the right pulls a `wrench` round a bolt at `workAt` towards the body, the weight going back behind the pull, swings it back, pulls again), `repairCrouch` (down on the right knee at a low `workpiece`, the left hand holding it, the right turning a `wrench` on its near face), `underCarWork` (on the back on a `creeper`, the head and arms under the `vehicleUnderside` ahead of the root, one knee up; the left palm up against the underside, the right turning a `wrench` there), `weld` (bent over a `bench`: a `weldingMask` held before the face in the left hand, a `weldingTorch` in the right drawn along a seam from `sparksOn` to `sparksOff`, then the torch lifted and the mask aside for a look), `sweep` (a `broom` in both hands, drawn across the floor ahead from her right to her left with the weight and the chest going with it, lifted back, a shorter stroke), `hammer` (at a `bench`: the left hand steadies the work, the `hammer` comes up from the elbow and lands on `workAt` at each `hit`, twice a round, the body dropping in behind the blow) |
| `townShop` | the keeper stands on the root behind a `counter` (lower than the bar's; the customer is on its far side, +Z). `counterStand` (loop: leaning on both hands flat on the counter, the weight going from foot to foot, a look along the shop), `counterBeckon` (once, from and back to `counterStand`: the right hand out over the counter at shoulder height, palm down, the fingers drawn down towards her twice, the body leaning in after it), `counterHand` (once, from and back to `counterStand`: takes the `goods` standing at `from` by the right hand, carries them across leaning out on the left arm, holds them out at `to` over the far side, where the customer takes them at `release`), `wipeGlass` (loop: a `glass` in the left hand before the chest, a `cloth` in the right worked round in its mouth, then the glass held up for a look), `cookStove` (loop, at a `stove`: a `pan`'s handle in the left hand, the pan at `workAt`; a `spoon` in the right stirs round in it, then is lifted while the pan is shaken to and fro twice, at each `shake`) |
| `townThings` | `radioTalk` (loop: a `radio` in the right hand at the mouth, talking with small nods from `talkOn` to `talkOff`, then lowered a little and listened to, the eyes going round), `mapRead` (loop: a `map` open in both hands before the chest, the eyes over it, then up and off to her left at the land and back), `typeStand` (loop, at a `console`: both hands on the keys, each in its own time, the eyes on a screen over them with a look down at the hands), `binocularsLook` (loop: `binoculars` at the eyes in both hands, the elbows out, the body turning slowly from her right to her left and back), `boxIdle` (loop: a `box` in both arms before the belly, leaning back against its weight, a hitch for a better hold), `boxWalk` (loop on the spot, `rootSpeed` like `walk`: short steps with the box, the arms still), `boxPutDown` (once, from `boxIdle`: down on bent knees, the box set on the floor ahead at `to` and let go at `release`, up again with empty arms), `boxPickUp` (once, `boxPutDown` backwards: down to the box standing at `from`, hands on it at `take`, up into `boxIdle`), `petAnimal` (once, from and back to standing: down on bent knees, the right hand strokes back along the animal's back at `workAt` at each `stroke`, three times), `throwWindup` (once, from and back to standing: the weight back, the chest turned away, the right hand with the `thrown` thing drawn far back and up, the left arm out at the mark; then round and over the shoulder, let go at `release`, followed through down in front with the right heel up), `grenadeThrow` (once, from and back to standing: the `grenade` in the right hand brought up before the chest, the left hand on its ring, the pin out sideways at `pinOut`: hide the grenade's `pin` node then; then the same throw, let go at `release`: let its `lever` fly), `minePlace` (once, from holding a `mine` before the belly in both hands: down on bent knees, the mine set on the floor at `to` by `release`, the right hand down on its top at `armed`, standing up again) |
| `townStack` | two old monitors carried in both arms, one on the other, and what happens when somebody runs into it; see "Carrying a stack" below. `stackWalk` (loop on the spot, `rootSpeed` like `walk`: leaning back, small quick steps, looking round one side and then the other, a wobble in between), `stackStand` (loop: the weight from leg to leg, a hitch for a better hold), `stackNearMiss` (once, from and back to `stackStand`: they sway from `sway` on, the right hand flies up and catches the upper one at `catch`), `stackKnockedOver` (once, from `stackStand`: hit from the front at `hit`, the monitors leave the arms at `release`, on his back at `land`; they come down at `lowLands` and `highLands`), `stackGetUp` (once: from how that ends up to standing, arms empty), `runCrash` (once, no stack: the one who ran into somebody; starts running, `hit`, thrown back onto the seat at `land`, quickly up again by `up`, ends standing) |
| `townStand` | all loops, no furniture, empty hands, so several people in one street do not stand alike: `standEasy` (the weight on her left leg, over onto the right and back, arms loose, a look about), `standArmsCrossed` (weight on the right leg, leaning back a little, a slow look to her left), `standCrossedRock` (arms crossed, rocking from leg to leg in time, the chin up), `standHandsHips` (feet apart, chest up, looking from side to side), `standHandsBack` (upright, one hand in the other at the small of the back, a look up and round), `standCheckWatch` (the left wrist brought up before the chest and looked at, then a look along the street), `standTapFoot` (weight on the left leg, left hand on the hip, the right foot out and its toes tapping at each `tap` cue), `standRockHeels` (hands one over the other in front, up on the toes, back onto the heels), `standScratchHead` (the right hand up to the back of the head, a scratch, a look round), `standStretch` (both arms up over the head, up on the toes, let down out to the sides). Each can be cut or cross-faded at any time; the hands are placed on this character's own hips, chest and back |
| `townTalk` | all loops, cut or cross-faded at any time, for two people facing each other. `workAt` is where the other one's face is: straight ahead at talking distance (1.1 m on the base figure, scaled to this character). Stand the two that far apart, each facing the other; nothing of either comes past half way, so they never touch, whichever clips they play (when the two differ in size, use the bigger one's distance). `talkCalm` (weight on one leg, one hand turning over low with the words, then the other leg and the other hand), `talkExcited` (leaning in, bouncing on the knees, both hands up and thrown open), `talkArgue` (a foot forward, the weight thrown onto it with each chop of the right hand at the `point` cues, left hand on the hip, then back on the heels with the hand wide), `talkExplain` (this on her right, that on her left, the two brought together, laid out wide; the chest and eyes go with the hands), `talkWhisper` (a look over each shoulder, then leaning in with the right hand stood beside the mouth from `whisperOn` to `whisperOff`), `listenNod` (hands one over the other in front, head a little to one side, nods), `listenDoubt` (leaning back, left arm across the belly, right hand at the chin, a slow shake of the head, the chin up), `laughAlong` (head back on the breath in, shoulders shaking, folding over a hand on the belly, up again) |
| `townBeats` | once, from standing and back to standing, unless marked: `pointWay` (weight and head to her left first, then the left arm out along the road at `point`; `workAt` is a spot the arm points at, to her left and a little ahead, so turn the character until that lies on the road), `beckonCome` (chin up, the right hand out palm up at shoulder height, drawn in from the elbow to beside the face, fingers up, at each `beckon`), `surpriseBack` (head and chest jerk back, hands up, the right foot steps back and catches the weight, a stare, the foot brought back: the root does not move), `lookUpHuge` (the head up first, the chest after, a foot set back; `workAt` is where the huge thing is looked at), `lookDownEdge` (a half step to an edge at `workAt`, hips back, arms out for balance, head and chest out over the drop, back again), `kneelToChild` (down onto the right knee, left hand on the left knee; ends kneeling; `workAt` is a child's face before it), `kneelChildTalk` (loop on one knee: nods, the right hand talking), `kneelChildUp` (up again: `kneelToChild` backwards), `handToHeart` (the right hand onto the chest, the head bowed over it), `lookout` (loop: feet apart, the right hand shading the eyes, the body turning slowly from side to side), `shiverCold` (loop: arms hugged round the body, shoulders up, shaking, a stamp of each foot), `wipeBrow` (loop: sagging in the heat, the back of the right hand drawn across the brow), `cough` (the right fist before the lips, the chest jerking at each `cough`) |
| `townSeat` | a `bench` behind (any seat of that height: a chair, a crate) and, for the table clips, a `table` ahead, both in `furniture` for this character. `benchSit` (once, starts standing like `stoolSit` and `sofaFlop`, so it follows anything that ends standing: a look back, hips back and chest forward, down, upright with the hands on the thighs; ends as `benchIdle` starts), `benchIdle` (loop: hands on the thighs, looking about), `benchTalk` (loop: turned to someone beside on her left at `workAt`, the right hand talking), `benchListen` (loop: leaning forward on the thighs, head turned to `workAt`, nods), `benchLaugh` (loop: laughing hard, thrown back, folding over to slap the thigh), `tableTalk` (loop: the left fore arm on the table, the right hand talking over it; `workAt` is the face of someone across the table), `tableListen` (loop: leaning on both fore arms, hands together on the table, nods), `benchUp` (once: `benchSit` backwards, ends standing). All the loops have the same hips and feet: cross-fade from one to another over about 0.2 s |
| `townHatch` | a `hatch`: an opening in a deck, square, `size` wide and deep for this character (the body and fitted clothes go through without touching; a long coat or a big pack on the back is not measured), its rim level with the deck and `at.y` over the floor inside (about the waist). The root is on that floor, under the middle of the opening, in all three clips, and never moves: put the character's root there once (or the hatch over the root) and play them one after the other. Only the opening's own space is needed: the deck is behind the rim (-Z) for `hatchIn` and `hatchOut`, and may be anything on the other sides. `hatchIn` (once: starts standing on the deck at `startsAt`, the toes at the rim, facing it; a look in, down to sit on the deck with the hands beside, the right leg over the rim, then the left, forward to the edge, off it on the hands, both feet on the floor inside at `land`, the hands on the rim; ends as `turretStand` starts), `turretStand` (loop: a hand on the rim each side, the weight going over, a long look to the left, then to the right), `hatchOut` (once, `hatchIn` backwards and slower: ends standing on the deck at `endsAt`). Coming from a walk on the deck, stop with the character at `startsAt` measured from the hatch's root; going back to one, move the root to `endsAt` as the next clip starts |

#### On the phone

`phonePickUp` (once), `phoneTalk` (loop), `phoneListen` (loop),
`phoneHangUp` (once) in the right hand, and the same four in the left:
`phonePickUpLeft`, `phoneTalkLeft`, `phoneListenLeft`, `phoneHangUpLeft`
(group `townThings`). They all start and end in the same stance, so play
them in any order: pick up, talk and listen as the talk goes, hang up.
`phoneListen` stands still, the free arm hanging, with small nods: it is
all a call needs where the character on the phone does not speak.
`phoneTalk` is its own clip, the free hand turning over with the words. `hands` says `cup` for the hand on the handset.

At the ear the handset is placed for each character off its own head: the
earpiece at the ear, the mouthpiece as near the mouth as the cheek lets
it, against the hair or the hat where that covers the ear, and nothing in
the head, the hair or the shoulder.

Setting it up in a game, with the Room Creator's slim corded phone
(`ctSlimPhone`, `<id>` its object's id):

1. Its stand's top is at `everyday.furniture` (`phoneStand`: about 0.5 m
   x `scale` high; `at` is the top's middle). Stand the phone's own origin
   at `everyday.held[0].from`, turned `held[0].turn` degrees about +Y
   (-90 for the right hand, 90 for the left: it lies across, the earpiece
   to the other hand), all from the character's root. A phone that stands
   somewhere already: put the character's root there the other way round.
2. Play `phonePickUp`. At the cue `take` (`held[0].take`) hide the
   phone's nodes `<id>_handset` and `<id>_cord` and show the held one: the
   prop `phoneHandset` on `grip_R` (`phoneHandsetLeft` on `grip_L`; see
   Props). At the cue `hangUp` of `phoneHangUp` turn that round.
3. The cord, if wanted: each frame turn the prop's node `cord` so its +Y
   points at the phone's node `<id>_cord` (its origin is where the cord
   leaves the phone), and set its `scale.y` to the metres between them.
4. A phone in another colourway: hide the prop's `handset *` meshes and
   hang the phone's own `<id>_handset` node on the prop's empty node
   `handset`, with no offset, turn or scale of its own.

Test: `test/phone_moves_test.dart` (every body, every ready-made
character's hair and hat, the realistic man and woman, both hands, 12
times a second).

The Mini frame and the shortest slider bodies are for background people
(`fitMarkers.body`): there the arm runs into the body or the head in
`phonePickUp` and `phoneHangUp`; each clip's own `fit` says how much.

Test: `test/everyday_moves_test.dart` (every base, the realistic bodies
too: on the furniture, feet planted, hands on the counter, the moves
that follow each other join; the tool at the work at each blow, the
bracing hand on the bench, both hands the same way apart on a broom,
nothing up through a vehicle's underside; a beckoning hand's fingers
drawn down and out again, the goods taken where they stand and held
out over the far side, the cloth at the glass, the spoon over the pan; both hands the same
way apart on a box, a map and binoculars, the radio nearer the mouth
to talk, the hands over the keys, the box set down and the arms up
empty, the stroking hand at the animal, the throw from behind the
shoulder to well ahead of it; the arm a one-handed move leaves free
(here and in the vape and mic clips) clear of this character's body and
clothes, without jumping, the placed hand where it was; the hand beckoned with palm up and drawn
in beside the face, no hand through the bench on the way down or up, the
hands on the table and its edge clear of the belly; nothing through
the deck round a hatch, the feet on the deck and then on the floor inside,
the hands on the rim, the hips never jumping; `fit` true to the
pose on every base, and read back from an ordinary body's file and from
one with very short arms and a big head; the extras, and a written .glb read back).
Sheets: `tool/everyday_sheet_test.dart` (the furniture drawn from the
clips' own extras).

### Carrying a stack

The `stack` clips (`stackWalk`, `stackStand`, `stackNearMiss`,
`stackKnockedOver`) carry two of the Room Creator's own home computer
monitors (`sgMonitor`). The character's .glb (anime and realistic) then has
two more nodes on its hips, `stack_low` and `stack_high`, and those clips
key them: hang a monitor on each and it is carried, sways, falls and lies
where the Creator's stage draws it. A node's origin is the middle of the
monitor's foot, +Y up, +Z its screen; the lower one's screen is against the
chest. A file without these clips has no such nodes. The monitor itself is
the prop file `<name> - prop - monitor.glb` (see Props): one file, used
twice, already in this character's size.

The stack is held as far out as this character's own chest, belly, hair and
clothes need. The clip's extras `stack`:

| Key | What it is |
|---|---|
| `prop`, `nodes` | the prop file's id (`monitor`) and the two nodes it goes on |
| `object`, `objectScale` | the Room Creator's object it is, and how many times as big it is carried: a game that has the room object puts that there |
| `size` | one monitor, metres: wide, tall, deep |
| `release` | only on `stackKnockedOver`: `at` (seconds: they leave the arms) and, for each node, where it is then (`at`, `rotation`), `velocity` (m/s, of its middle) and `angularVelocity` (rad/s), all in the clip's start axes from the root, when it is on the floor (`lands`) and when it lies still (`still`) |
| `fit` | whether the stack is clear of THIS character's body: `marker` (`green`; `yellow` past 10 mm, `red` past 30 mm), `clearOfBody`, `conflicts` (`stackInBody`, with `mm`). Every ordinary body is green; very short arms (small NPC bodies) are not. Nothing is blocked |

Dropped by the game: at `release.at` take the two off the nodes, make them
objects at `at` / `rotation` with `velocity` and `angularVelocity`, and
leave them to the game's physics. Or do nothing: the nodes fall, roll and
come to rest on a flat floor by themselves, and stay there in the clip's
last pose; `stackGetUp` does not key them, so before playing it take the
two off the nodes and leave them lying where they are.

A carrier in the street: loop `stackWalk`; somebody just misses him:
`stackNearMiss`, then on; somebody runs into him: `stackKnockedOver` on him
and `runCrash` on the runner at the same moment (both have `hit` in their
cues), then `stackGetUp`. The runner's crash ends standing, ready for `run`.

Test: `test/stack_moves_test.dart` (every ordinary body, the realistic man
and woman too: the skin and clothes clear of both monitors all through, the
hands under them; let go without a jump, never under the floor, at rest at
the end; the clips joining; the nodes, keys, extras and the monitor's own
file read back from both kinds of character).

### Car seats

Every character's .glb can sit them in every seat of every Car Creator
body (car_kit's `seatedGlbParts`, the Character Creator's game export),
exactly as the creator's `seatCharacter` does. File extras `carSeats`:
one entry a body and seat, in the car .glb's axes (nose +Z):

| Field | What |
|-------|------|
| `body`, `seat`, `node` | the car body (the car file's extras `body`), the seat's id and its node in the car file (`seat_<id>`) |
| `clip` | `carSeat_<body>_<seat>`: the seated pose, held (two equal keys; group `carSeat`; `gear: stowed`); the driver's clip closes both hands round the wheel (`handL` / `handR` scale) when `grips`, the others' (and a driver who cannot reach the wheel: hands resting on the knees) keep them open (keyed, so a fist left by another clip opens) |
| `root` | where the character's root goes in the car's node (both face +Z, no turn) |
| `drop`, `recline`, `slide` | the seat set for them (metres down, radians back, metres along: the driver's slides to reach the pedals and the wheel with the knees clear of the wheel, its column and the dash; the seat beside the driver slides back, never forward, as far as the legs need to clear the dash) |
| `cushionMove`, `backTurn` | the same for the car's nodes: move the seat's `cushion` and `back` nodes by `cushionMove`; turn the `back` node about its `reclineAxis` by `backTurn` |
| `hairMesh` | null, or the hair mesh to show instead of `mesh_hair` in this seat: `mesh_hair_carSeat_<body>_<seat>`, the hair pressed flat under the roof lining, inside the back glass and the sides |
| `fits`, `why`, `flattensHair`, `grips` | whether the seat takes them (`why`: what does not fit, judged only on what a player sees: the head too high for the roof, the hands not reaching the wheel (with the knees clear of it), the knees hitting the wheel or the dash), whether the hair is flattened, whether the hands hold the wheel (the driver only; a refused driver whose hands still reach keeps them on it) |
| `hold` | the driver's only: where on the rim the hands hold, 0.35 = ten to two, down to 0 = quarter to three (lower when the arms are short for the top of the rim) |

When `fits` is true, no part of the legs (the skinned mesh, read back
from the file) is into the wheel, its column or the dash, and a
gripping driver's fists are on the rim
(`packages/car_kit/test/seated_fit_export_test.dart`: every body, every
seat, small, middle and tall grown-ups and children, tall hair, short
hair and a top hat). A seat's `tallestFits` counts the knees too. The feet and the pedals
are not judged (a driver whose hands hold the wheel fits; `shortestDrives`
is the shortest whose hands reach it).

The flattened hairs are hidden mesh nodes (`KHR_node_visibility`
`visible: false`, and `extras: {hairVariant: true, visible: false}`; a
reader without the extension hides nodes whose extras say `visible:
false`). They are left out of `triangles`, `vertices` and the size.
To sit someone: put the character under the car's root at `root`, play
`clip`, swap the hair, set the seat. car_kit's `seatGlbCharacter` does
all of it with engine3d's loader (Clip Studio uses it; checked against
the creator to 2 mm by `packages/car_kit/test/seated_export_test.dart`
and `apps/clip_studio/test/seat_glb_test.dart`, hair under the lining on
every body and seat).

How well each seat works for the character (good, adjusted, poor) is
in the file extras `fitMarkers.racing` (see Fit markers).

A seated long skirt lies on the cabin floor in the file as on
the stage: each `carSeat_` clip's cloth bones are solved with the cloth's
floor at the cabin floor (the clip's extras `clothFloor`, metres up in
the character's own space), and are sat on along the seat
(`packages/car_kit/test/seated_cloth_test.dart`).

### Driver moves

Every character's game .glb also has the driver's moves in the driver's
seat of every car body (car_kit's `driverMoveExports`, through
`seatedGlbParts`): lean left and right (cornering), look back over the
left and the right shoulder, throw (out of the driver's door window),
spin out (jolted about, bracing on the wheel) and celebrate (a fist
pumped up as high as the roof allows). Each is a clip
`carDrive_<body>_<move>` (moves `leanLeft`, `leanRight`, `lookBackLeft`,
`lookBackRight`, `throw`, `spinOut`, `celebrate`; 15 keys a second,
played once; group `carDrive`; `gear: stowed`), made from the seat as
`carSeats` sets it: play it after sitting them with the seat's `clip`
(same root, hair and seat). It starts and ends in the seated pose, hands
on the wheel; the hands go round the rim as the wheel turns. File extras
`driverMoves`, one entry a body and move:

| Field | What |
|-------|------|
| `body`, `seat`, `move`, `label` | the car body, the driver's seat id, the move and its name |
| `clip`, `seatClip`, `clipMade` | the move's clip, the seat's (`carSeat_`), and whether the clip is in the file (not when the hands do not reach the wheel) |
| `marker`, `conflicts`, `notes` | how well it works, the same three levels as Fit markers: the worst of its conflicts, never better than the seat's own marker. `conflicts`: the seat's own (`during: seat`, as in `fitMarkers.racing.seats`) and the move's (`during: move`, with `time`, seconds, when it is worst), each with `code`, `level`, `part`, `into`, `node`, `mm` and `says` (in words). `notes`: `madeSmaller` |
| `amount` | how much of the move is made: 1 the whole, down to 0.45 where the whole clearly clips (red); the first that is not red is kept |
| `duration`, `holdFrom`, `holdTo` | seconds; the leans' and look-backs' held middle (a game can hold the pose there while it corners or looks) |
| `wheelTurn` | the steering wheel's turn at each key: `centre` and `axis` (car file axes; the axis points at the driver, + turns left), `fps`, `angles` (radians): turn the car's wheel so and the hands stay on it |
| `release` | the throw only: `time` (s), `joint` (the hand), `at` (where the palm is then, car file axes), `toward` (a direction to send the thrown thing), `window: driverDoor` (a game winds it down or leaves it open) |

The move's own conflicts, measured on the character's skinned mesh in
the car at every key, as much further as the move goes than the seat
pose: `moveHeadInRoof`, `moveHeadInSide` (side window or door),
`moveHeadInBack` (back glass), `moveArmInDoor` (an arm into the door or
past the glass; the throwing arm may go out of the open window, over
the sill), `moveArmInRoof`, `moveHandOffWheel` (a hand that should stay
on the rim comes off it: yellow up to 20 mm, red beyond), `throwShort`
(the throwing hand does not get out of the window: red), `fistLow` (the
roof keeps the celebrating fist at or under the shoulder: yellow) and
`noMove`
(no clip: the hands do not reach the wheel; red). A clip up to 10 mm is
yellow, deeper red, as for seats. Each clip's extras repeat `marker`,
`amount`, `holdFrom`/`holdTo`, `wheelTurn` and the throw's `release`
event. Checked from the files alone, every body, Juno, Kei and Bo
small, middle and tall: no move clips further than its conflicts say,
the hands on the rim, the throw out of the window, the fist up
(`packages/car_kit/test/driver_moves_export_test.dart`). Sheets and GIFs:
`packages/car_kit/tool/driver_moves_sheet_test.dart`,
`driver_moves_gif_test.dart`.

### Riding

Every character's game .glb has riding clips (group `ride`): `rideStand`
(loop), `ridePush` (loop: the back foot pushes on the ground beside the
board), `rideCruise` (loop: lower, arms out) and `rideOllie` (once: the
deck pops and rises under the feet). The rider stands across the board,
left foot forward (regular), facing the toe side, the head turned down
the board to the nose. Skateboards have no seat, so there is no sit-ride.

Decks whose bolts are about as far apart share a **stance class**
(ride_kit's `rideStances`: `s30` cruiser and plank, `s34` hammerhead,
`s37` kicktail, popsicle, pig and wingtail, `s40` coffin, fishtail and
swallowtail, `s60` pintail, `s80` longboard; the street-sized snowboard
shapes ride with the popsicle in `s37`, so its `rideShapes` lists them
too). Snowboards have a **bound** class per board length (`b36` kid size
1.10 m, `b42` short 1.35 m, `b47` medium 1.50 m, `b51` long 1.62 m; the
number is the bindings' spacing in cm): the feet are strapped in at the
bindings, at the board's stance whatever the rider's size, every shape
of that length. Each class has its own
clips: the plain names are `s37`'s, the others are
`<move>_<class>` (`rideStand_s80`; `_`, because `@` is a loadout's). A
ride .glb's extras `stance` names its class: play `<move>_<stance>`, or the
plain move when the stance is `s37`. The feet are the character's own
stance width (0.62 × leg length) put inside the deck's `footZones`,
centred, as wide as fits up to the bolts.

Each riding clip's extras:

| Field | What |
|-------|------|
| `rideStance`, `rideShapes` | the class and its deck shapes |
| `rideFeet` | `front` and `back`: where the soles stand in the clip, [x, y, z] metres in the character's space (the ride along X, its nose at +X) |
| `rideDeckY` | the deck top's height in the clips (0.1 m; a snowboard's: its bindings' plates, 0.03 m) |
| `rideBound` | `true` on a snowboard's clips: the feet are in its bindings (left out otherwise) |
| `rideFoot` | a snowboard's clips: the character's shoe, as its bindings fit it (the same numbers as a fitted board's `snowboard.fitTo`, below); ride_kit's `RideFoot.fromJson` + `buildRideModel(design, look, {}, foot)` makes the board with its bindings fitted to this character |
| `rideTurnDegrees` | 90: turn the ride file this much about +Y under the character (the file's nose +Z becomes the character's +X) |
| `rideSpeed` | `ridePush`: metres a second the push moves the ride on |
| `rideBoard` | `rideOllie`: the deck's `lift` (metres) and `pitch` (degrees, nose up) for each frame at the clip's fps, about the back wheels (`pivot: backWheels`); a snowboard's about its tail's end (`pivot: tail`, `pivotBack`: metres behind the back foot) |
| `rideEvents` | `rideOllie`: `pop`, `apex`, `land` (seconds) |

To ride: turn the ride file `rideTurnDegrees` about +Y, a ride file point
(x, y, z) is then (z, y, -x) in the character's space; move the ride so the
middle of its `frontFoot` and `backFoot` sits on the middle of the clip's
`rideFeet`; in an ollie lift it by `lift` and tip it by `pitch` about its
back wheels, or a snowboard about its tail (`pivotBack` behind its
`backFoot`; ride_kit's `rideUnderFeet` does exactly this). Checked on
every base by `apps/character_creator/test/ride_export_test.dart` (the
clips in the .glb, the soles inside every deck's foot zones) and
`ride_moves_test.dart` (soles within 3 mm, flat on the deck); Clip Studio
rides from the files alone (`apps/clip_studio/test/ride_glb_test.dart`).

Juno's game
export is about 2 MB (the plain model about 120 KB), the all-moves one
about 4.7 MB.

## Character: `<name>.clips.json` (the clips sidecar)

Written beside every character `.glb` that has clips (Export menu,
Asset Locker, and the crowd, party and cast tools), for engines that
drop glTF extras. The same data as the file's `extras.clips` and
`extras.clipSet` (character_kit's `glbClipsSidecar(bytes)` makes it
from any character .glb; the values below are an example):

    {
      "kind": "clips", "version": 1, "character": "Juno", "fps": 30,
      "clipSet": { ...the file's clipSet... },
      "clips": [
        {"name": "battleIdle", "moveId": "battleIdle", "label": "...",
         "loop": true, "duration": 1.6, "fps": 30, "scene": "battle",
         "group": "idle", "role": "battleIdle", "weaponClass": "sword",
         "loadout": "asCarried"},
        ...
      ]
    }

`clips` is in the file's animation order, one entry per clip, each its
`extras` (above) plus `name`. In the Asset Locker it is
`<id>.clips.json` beside `<id>.glb` in the models folder.

## In Godot

Godot (4.x) imports the .glb with its skeleton, clips and attach nodes,
but two things need a line each:

- **Looping.** Godot drops glTF animation extras, so every clip imports
  as non-looping. Read `<name>.clips.json` and set the loop mode:

      for c in JSON.parse_string(FileAccess.get_file_as_string(path))["clips"]:
          if c["loop"]: player.get_animation(c["name"]).loop_mode = Animation.LOOP_LINEAR

- **Baked light.** The light is baked into the vertex colours
  (`COLOR_0`, linear) on unlit materials, and Godot's importer leaves
  them unused, so characters, gear, rides and rooms import flat and
  full-bright. Switch them on for each imported material (at runtime, or
  in an `EditorScenePostImport` script):

      material.vertex_color_use_as_albedo = true

  (Leave `vertex_color_is_srgb` off: the colours are already linear.)

- **Faces.** Godot's scene import keeps only the pictures a material
  uses, so read the other faces from the .glb at runtime:

      var doc := GLTFDocument.new()
      var state := GLTFState.new()
      doc.append_from_file(path, state)
      var faces = state.json["extras"]["faces"]
      var t: GLTFTexture = state.get_textures()[faces["textures"]["mood_joy"]]
      face_material.albedo_texture = state.get_images()[t.src_image]

  (`face_material` is the imported `face` material; keep its nearest
  filter when `textureFilter` is `nearest`.)

## Swaying bones

What hangs off a character gets chains of extra joints that a game's
own spring / jiggle physics can swing; the export never animates them.

| Part | Chains | Parent | When |
|------|--------|--------|------|
| Hair (long hair, ponytails, pigtails, braids, loose locs) | `hair_back`, `hair_L`, `hair_R` (what hangs behind, on the figure's left, on its right) | `head` | hair reaching 8 cm or more below the `head` joint on that side |
| A top's tail hanging below the hips (long shirts, jerseys; coats) | `coat_back`, `coat_front` | `hips` | 8 cm or more below the hips |

Each chain is 3 joints, `<chain>_0`, `_1`, `_2`: `_0` a child of the
parent at the parent's height, each next one a child of the one before,
a third of the way further down, in the middle of what hangs there.
They come after the 17 in the skin (the 17 keep their names and order)
and their nodes after everything else (mesh and attach nodes keep their
numbers). Each has `extras.sway: true` and `extras.swayChain`.

The vertices that hang there hand the share of their weight their
parent joint had down the chain: fading from the parent into `_0` over
the first third, from `_0` to `_1`, and from `_1` to `_2` at the tip.
Other joints keep their shares (hair lying on the back still follows
the chest as before). So with the chain unposed nothing changes: the
bind pose and every clip look exactly as without the chains.

`extras.swayChains`: one entry per chain, `name`, `joints` (top
first), `parent`, `part` (`hair` or `coat`), `length` (metres it hangs
below the parent) and suggested spring settings in the VRM / Godot
spring-bone style: `stiffness` (pull back to rest), `damping` (drag,
0-1), `gravity` (pull down). Hair: 0.8 / 0.4 / 0.2; coat: 1.5 / 0.5 / 0.3.

A character with nothing hanging has the 17 joints only and no
`swayChains`. (character_kit: `exportFacetGlb(..., swayBones: false)`
leaves them out.)

In Godot (4.5+), add a `SpringBoneSimulator3D` as a child of the
imported `Skeleton3D` and give it one setting per chain:

    var sim := SpringBoneSimulator3D.new()
    skeleton.add_child(sim)
    var chains = gltf_extras["swayChains"]  # or read them from the .glb
    sim.setting_count = chains.size()
    for i in chains.size():
        var c = chains[i]
        sim.set_root_bone_name(i, c["joints"][0])
        sim.set_end_bone_name(i, c["joints"][-1])
        sim.set_extend_end_bone(i, true)
        sim.set_end_bone_length(i, c["length"] / 3.0)
        sim.set_stiffness(i, c["stiffness"])
        sim.set_drag(i, c["damping"])
        sim.set_gravity(i, c["gravity"])

(Godot keeps node extras as metadata on import; the file's extras are
also readable from the .glb JSON chunk.) Add `SpringBoneCollisionSphere3D`
/ capsules on `head`, `chest` and the thighs so hair and coat tails do
not pass through the body.

## Cloth bones and leg bends

Long clothes and bending legs are in the file as the stage shows them,
with plain linear skinning (4 influences): every clip keys the extra
joints below, solved for each key by the same code the stage runs
(character_kit `facet/cloth.dart`). Play a clip and the cloth is where
the creator shows it; nothing to simulate. They come after the 17 in the
skin, before any swaying bones (`extras.joints` still lists the 17).

| Joints | Parent | What |
|--------|--------|------|
| `bend_<child>_<pct>`: `upperLegL/R`, `lowerLegL/R` and `footL/R` at 25, 50, 75; `upperArmL/R` at 50, 75; `lowerArmL/R` at 50 | the child's parent (`hips`, `upperLeg`, `lowerLeg`, `chest`, `upperArm`) | the hips, knees, ankles, shoulders and elbows bend round: each is at the child joint, turned `pct` % of the child's turn. The skin near a joint follows these instead of a mix of the two bones (a mix of two bones far apart in angle pulls the skin flat), so a limb keeps its thickness however far it bends, and so do the sleeves, trousers, socks and greaves on it. The clips turn them; a game that turns a limb itself (aiming, IK, a ragdoll) turns these too, or the cloth is crushed in the armpit |
| `tailHinge` | `hips` | a shirt tail's front flap, swung up by a lifted thigh |
| `cloth_<panel>_<chain>_<k>` | `k` = 0: `hips`; else `cloth_<panel>_<chain>_<k-1>` | long cloth: panels `skirt` (skirts and tassets, a closed ring of 8 chains) and `tail` (a long top's tail); a bone per ~15 cm of length. Each sits on a point of the cloth and turns only as `hips` does (no chain of turns); the cloth's corners are shared by the up to four points round them |

File extras `cloth` (when there is long cloth): `baked` (a note),
`panels` (each `name`, `loop`, its `chains`: `joints` top first,
`parent`, `lengths` of each bone; `across`: rest distances chain to next
chain, row by row; the panel's `stiffness`, `damping`, `gravity`, `drag`,
`maxStretch` (0.12)), `colliders` (the thighs, shins and feet the cloth
keeps out of: `joint`, `to` or `from`/`toPoint`, `radius` as [t, metres]
along it; a foot's capsule is fitted round its shoe) and `colliderNote`. A game that
wants live cloth instead (wind, its own floor) can run its spring bones
on the same chains with these settings; the baked keys are the default.
File extras `legBends`: `joints` (each bend's `name`, `parent`, the
joint it `follows` and its `fraction`) and `how`. (The name is from when
only the legs had them; it lists every bend, the arms' too.) A non-anime
character's skin follows only the arms' bends: `legBends.keyed` names
those, the only bends its clips key; its leg bends stay at rest in the
skeleton with nothing on them. (To hang something of your own on one,
turn it `fraction` of the joint it `follows`.) That limbs
stay round is checked by `apps/character_creator/test/limb_shape_test.dart`:
every arm, leg and neck, cut into slices, in every move, on the stage and
in the file read back. A clip's extras `clothFloor`: where the cloth lies down, when
it is not y = 0 (the car seats: the cabin floor).

Sitting (thighs about level, feet down) the cloth under the thighs lies
on a seat at their underside and is drawn forward (a chair, a bench, a
car seat); on the floor it lies down and spreads. A raised or spread
knee lifts the cloth in front of it: it lies along the thigh, over the
knee and falls from there (a squat's skirt drapes over both knees), and
slips back down a leg kicked straight out. With one leg kicked high
and the other standing, a skirt tents over the kicked thigh
as far as its knee and stays down round the standing leg (it is not
dragged up to the kicked leg); the legs do not pass through
it (checked by `apps/character_creator/test/skirt_legs_test.dart`). All
of it is in the baked keys, so the file shows it as the stage does.

Bones (17 + 24 bends + the cloth + the hair's sway): under the 128 many engines
skin with. Checked by `apps/character_creator/test/cloth_moves_test.dart`
(every move, every base: the file's cloth bones where the stage has
them, cloth in the legs, under the floor, edges stretched),
`apps/character_creator/test/hem_shade_view_test.dart` (no dark inside
of a hem shows standing, walking or turning, from any side) and
`packages/character_kit/test/cloth_rig_test.dart` (the joint count).

Keys (every character file): each clip's keys are in one buffer view of
their own, each channel's an accessor in it (`byteOffset`), and a list
of keys the file already holds (a clip's times, a joint held still) is
written once and shared; samplers leave out `interpolation` (glTF's
default, `LINEAR`). Turns are normalized `SHORT`s (16-bit whole numbers,
plain glTF 2.0, no extension: divide by 32767), but for the trunk's, the
thighs' and the upper arms', which are floats: read each accessor's
`componentType`, as any glTF loader does. They put every joint within a
tenth of a millimetre of where floats do
(`apps/character_creator/test/turns_short_test.dart`). An equip set's
cloth clips are written the same way. The cloth bones' and leg bends' keys are thinned
where a straight line between keys gives the same within 0.001
(quaternion parts, about 0.1 degrees) and 0.3 mm. The Creator's Save menu
solves the cloth and, for a figure with hanging cloth, bakes the clips
on several cores at once (about half the time on
4 cores; without hanging cloth the clips are baked in one go, which is
quicker there); the file is the same, byte for byte
(`apps/character_creator/test/glb_export_job_test.dart`).

## Bare body (skin zones)

For games that put clothes on and take them off one at a time, the
character can be exported as its bare body (character_kit:
`bareBodyDesign(design, Underclothes...)`, then
`exportFacetGlb(..., bareZones: true)`; in the creator: the equip set,
below). The bare
body is the character in underclothes and bare feet, with its own body,
sliders, face, hair and skin; nothing else worn.

- Underclothes sets (`Underclothes`, every set on every body): a bra,
  braless or a vest on top, with underwear (briefs) or boxer shorts.
- The skin is cut into 20 zones, each its own mesh node named
  `body_<zone>`, in place of `mesh_body`: `neck` (with the tops of the
  shoulders), `chest`, `belly`, `hips`, and per side (`L` the figure's
  left, `R` its right) `upperArmTop`, `upperArmBottom`, `foreArm`,
  `hand`, `thigh`, `shinTop`, `shinBottom`, `foot`. Together they are
  exactly the body's triangles; the cuts fall on the rings of the
  underclothes, the middle of the upper arm, the elbow, the knee and
  half way down the shin. All share the `body` material and the skin;
  each node's `extras` has `part` and `zone`, and the file's
  `extras.bodyZones` lists the zones in order. A game hides the zones a
  garment covers and shows them again when it comes off.
- The `coat_back` and `coat_front` swaying chains (see Swaying bones)
  are always in a bare body's skeleton, hanging from `hips` to half way
  down the shins, for long tops put on later.

A plain export (without `bareZones`) is unchanged: `mesh_body`, no
`bodyZones`.

## Equip set: `<name> equip/equip.json`

For a game's equip screen: the player put together piece by piece. Save
page, "Export equip set" (and the Game pack's "Equip sets"): the player
is the character being made; every garment it wears and every garment
the saved characters ticked wear (their outfits) is fitted to it, in the
colours worn, each a .glb of its own. character_kit's `exportEquipSet`
(the pieces: `equipPiece`, `facet/equip_pieces.dart`). Windows and
Linux: `Documents/Character Creator/<name> equip/`; Android: `Asset
Locker/Equip sets/<name> equip/` (a number added rather than writing
into another).

```
<name> equip/
  equip.json                      the list: everything below
  <name>.glb, <name>.clips.json   the bare body (see Bare body) and its clips
  top/<item>.glb  outer/  feet/  socks/  head/  face/  ears/  neck/ ...
  bottoms/<item> - over.glb, - inside.glb, - bare.glb   (the hem ends)
  head/<item> hair.glb            the hair under a hat that presses it
  top/<item> icon.png  ...        each item's inventory icon, beside it
```

- **The bare body** (`<name>.glb`): as in Bare body: underclothes (the
  set picked, `body.underclothes`), bare feet, the skin in zones
  `body_<zone>`, the coat's swaying bones, the face and every face
  picture, the same clips the player's own export has, `extras.equipSet`
  = `equip.json`.
- **A piece that bends** (`mount: skin`: clothes, shoes, socks, chains,
  belts): one mesh node `piece`, skinned to a copy of the body's own
  skeleton: the 17 joints and the body's swaying bones (`extras.joints`),
  the same names, the same bind pose. Bind its mesh to the body's
  skeleton (Godot: reparent it under the body's `Skeleton3D`; three.js:
  `mesh.bind(bodySkeleton)`) and it follows every clip. A hat's hair is
  on the `hair_*` swaying bones, as on the character's own export.
- **Hanging cloth on a piece** (a
  skirt, tassets, a top's tail: what hangs on cloth bones on the
  character's own export, see Cloth): the piece carries its own cloth
  bones and their keys, solved as the creator solves them on the outfit
  it came from. Its bones are `cloth_<slot>_<panel>_<chain>_<row>` (the
  slot in the name, so two pieces' bones never clash), listed with their
  parent and place in the bind pose in the item's `clothBones` (and the
  piece's `extras.clothBones`): `{name, parent, translation}`, the
  translation in the parent's frame (the first row's parent is `hips`).
  For every clip of the body the piece has an animation of the same
  name (`extras.clothOnly`) that keys only its cloth bones. To wear it:
  add its cloth bones to the body's skeleton, bind its mesh as any
  bending piece, and whenever the body plays a clip, play the piece's
  clip of that name with it, from the same time at the same speed (both
  are the clip's length). Other long tops (no cloth bones) are on the
  body's `coat_*` swaying bones.
  A garment with a hood has the hood as a second mesh node, `hood`,
  skinned the same: under a jacket a top's hood lies over the jacket's
  collar (its `hoodOver` file for that jacket), so hide this node then.
- **A piece that is attached** (`mount: attach`: hats, glasses,
  earrings, bags, bracelets, rings): `piece_<attach>` nodes, each in the
  frame of the body's attach node of that name (as Equipment above):
  parent it there with no transform of its own.
- **Its picture**: its own small texture (`piece`), unlit, the light
  baked in `COLOR_0` (linear), filtered as the look says; a see-through
  jacket's plastic, glass armour (a glass breastplate or half plate,
  glass tassets' plates, a glass sallet) and clear jewellery or lenses
  as a second primitive with a blended `clear` material (its first
  `clearTriangles` triangles, tinted `clearColor`): its picture through
  the tint where the Creator shows it (jewellery, a glass hat, the
  jacket's plastic; lenses and glass plates plain), and the Creator's
  look in `extras.clear` (as See-through parts above, `page: piece`).
  Tops and jackets end in their hems' dark underside
  (`shadeTriangles`: the last triangles).
- **Its moving parts** (a propeller cap's propeller, dangling earrings):
  nodes of their own, `mover_<name>`, at their pivots, under the joint
  they ride on (bending pieces) or under the `piece_<attach>` node they
  go with (attached ones), each holding its mesh in its own frame (not
  skinned; in its slot's `clear` material if the slot is see-through),
  with the same extras as the character's own (see Moving parts): a
  looping animation `mover_<name>` per part that spins or bobs (one turn
  or bob, to play while it is worn), springs and hangs as one-joint
  `swayChains`; the file's `extras.movers` lists them. Their triangles
  are not in the piece's own mesh.
- **Size**: made on this player at scale 1 (`sizedFor`); `size` and
  `bounds` as every export (bending pieces in the body's space; attached
  ones in their node's frame).
- **Its inventory icon** (`<id> icon.png`: the item's id with ` icon.png`,
  e.g. `head/Bucket hat icon.png`): a 128-pixel square PNG on a
  see-through background, the same style and size as the weapons' and
  items' icons (the thing filling 90% of it on its long side, in the
  set's look and in the colours worn), made from the item's own .glb in
  its bind pose: the garment alone (the bare skin of the zones it takes
  in left out), seen from its slot's angle (clothes, shoes, glasses from
  the front; hats, bags, jewellery a three-quarter view; thin things such
  as a tiara, a belt or a ring from the angle that shows them most), a
  pair (earrings, shoes, bracelets) side by side. The app's
  `worn_icons.dart`. Things painted on the body (belts, chains, straps)
  hold only their own pixels; a belt hidden under a long top's hem (as the
  creator draws it) is not an item of that outfit.

A piece's file extras: `kind` (`equip_piece`), `id`, `label`, `slot`,
`part`, `mount`, `layer`, `hides`, `covers`, `clashes`, `hem`, `attach`
(attached), `joints` (bending), `look`, `units`, `up`, `forward`,
`frame`, `doubleSided`, `depthBias` (how far ahead the creator draws it:
glasses, hats; a game with a depth buffer can leave it), `clearTriangles`,
`shadeTriangles`, `triangles`, `vertices`, `textureSize`,
`textureSizes`, `textureFilter`, `vertexColors`, `size`, `bounds`,
`sizedFor`, and `design` (`slot`, `part`, `hem`, `character`: the
player wearing the outfit it came from, so it can be rebuilt). A hat's
hair file also has `hairFor` (the hat's id) and `replaces` (`mesh_hair`).
A hood-over file has `hoodFor` (the top's id) and `over` (the jacket's).

`equip.json`:

| Key | Value |
|-----|-------|
| `kind`, `version` | `equip_set`, 1 |
| `character`, `look`, `units`, `up`, `forward` | the player's name; the look; `metres`, `+Y`, `+Z` |
| `body` | `file`, `bytes`, `sidecars` (`clips`), `underclothes`, `zones` (in order), `zonePrefix` (`body_`), `hair` (`mesh_hair`: the hair a hat's hair replaces), `joints`, `swayChains`, `clips` |
| `slots` | the slots, in the order items are listed: `top`, `outer`, `bottoms`, `socks`, `feet`, then the accessory slots (`head`, `face`, `ears`, `neck`, `wrists`, `hands`, `back`, `waist`, `held`) |
| `layers` | what each layer number holds: 0 socks, 1 bottoms and shoes, 2 tops and greaves (greaves go over the bottoms: they are on the Socks page but not under trousers), 3 jackets, 4 what goes over everything |
| `hemEnds` | `over` (laid round a standard trainer), `inside` (tucked into boots), `bare` (over bare feet) |
| `clashBody` | `body`: in a piece's `clashes`, the bare body still shows through it in some move |
| `items` | every item (below), outfit by outfit |
| `outfits` | each outfit (`name`: the player's own first, then the characters ticked) and the `items` it wears, by id: put them all on to dress the player as that character |
| `skipped` | (if any) what an outfit wears that is cut for another body type only: `from`, `slot`, `part`, `reason`, and `instead`: the ids of the items worn in its place, the closest that every body type has, in the outfit's own colours (already in the outfit's `items`; `equipStandIns`). Empty: nothing like it (an accessory) |
| `iconSize` | the items' inventory icons' size in pixels (128) |

Each item:

| Key | Value |
|-----|-------|
| `id` | `<slot>/<label>` (a number added for a second of one label): its path without `.glb` |
| `label`, `part`, `slot`, `mount`, `layer` | as in its file |
| `file`, `bytes` | its .glb (bottoms: the `over` end) |
| `hides` | the body's zones to hide while it is on (and show again when it comes off, unless another piece hides them) |
| `covers` | the zones it covers all over: a piece of a lower layer may hide its triangles in them too (EquipPiece.covers) |
| `clashes` | the parts it should not be worn with (either over or under it), and `body` (see `clashBody`) |
| `clashesWith` | the same, as ids of items in this set (and `body`) |
| `hemEnds` | bottoms: `over`, `inside`, `bare`, each `{file, bytes}` (two ends cut the same share one file: a skirt) |
| `hem` | shoes: which of the bottoms' ends goes with them |
| `clothBones` | pieces with hanging cloth: its cloth bones, each `{name, parent, translation}` in order (a parent before its children), to add to the body's skeleton; the piece's clips of the body's clip names key them |
| `attach` | attached items: the attach nodes its pieces go on |
| `hair` | a hat that presses the hair: `{file, bytes, replaces: mesh_hair}`: show it and hide the body's `mesh_hair` while the hat is on |
| `hood`, `hoodNode` | garments with a hood: `over` (under a jacket the hood lies over the jacket's collar) and `hood`, the node of its .glb that is the hood: hide it while a jacket is on over the top (a jacket's own: while a top with a hood is under it) |
| `replacesTop` | a jacket worn zipped (not see-through): it is worn as the top, as the creator shows it, so take the top's piece off while it is on (all but the top's `hoodOver` piece for it) and put it back when it comes off. Armour worn over a top (the breastplates, the leather cuirass on the Jacket page) never has it: the top stays on under it. In an outfit with such armour the top's item is its sleeves only (the armour is its body), so it is an item of its own beside the whole top from other outfits; the armour's `covers` leave out `hips` (its faulds hang over the bottoms like a skirt) |
| `hoodOver` | tops with a hood: for each jacket of the set (not see-through), by the jacket's id, `{file, bytes}`: the hood lying over that jacket's collar (`<top id> - hood over <jacket>.glb`, skinned like the top, slot `hood`, layer 4). Wear it, and hide the top's `hood` node, while that jacket is on |
| `colourway` | its colourway's name, when it is worn in one of its own |
| `from` | the outfits it came from (the same garment in the same colours from two outfits is one item) |
| `icon` | its inventory icon: `file` (`<id> icon.png`), `size` (pixels square), `bytes` |
| `iconView` | things whose face their slot's usual angle misses (a claw clip at the back of the head, plain plastic rings): `{yaw, pitch}` in radians, the angle its icon sees it from (the character faces +Z; yaw 0 is its front, turned round up; pitch below 0 looks down from above). A game drawing its own icon of the piece can use the same |
| `iconBothSides` | `true` on things whose icon draws both sides of them (the printed 80s headband: drawn one side only, as hats are, only the near half of its loop would show) |
| `clear`, `doubleSided`, `depthBias`, `triangles`, `size`, `bounds` | as in its file |

How a game puts an item on (Godot; three.js is the same with
`mesh.bind(skeleton)` and `node.add(piece)`):

```gdscript
var set = JSON.parse_string(FileAccess.get_file_as_string(dir + "/equip.json"))
var body = load(dir + "/" + set.body.file).instantiate()
var skel = body.find_child("Skeleton3D")
var cloth_players = {}
func equip(item, hem = "over"):
    var file = item.hemEnds[hem].file if item.has("hemEnds") else item.file
    var p = load(dir + "/" + file).instantiate()
    if item.mount == "skin":
        # Its cloth bones (a skirt, tassets) onto the body's skeleton.
        for b in item.get("clothBones", []):
            var i = skel.add_bone(b.name)
            skel.set_bone_parent(i, skel.find_bone(b.parent))
            var t = b.translation
            skel.set_bone_rest(i, Transform3D(Basis(), Vector3(t[0], t[1], t[2])))
            skel.reset_bone_pose(i)
        for m in p.find_children("*", "MeshInstance3D"):
            m.reparent(skel, false)
            m.skeleton = NodePath("..")
        # Its cloth clips: its own player, moved onto the body, so its
        # tracks (Skeleton3D:cloth_...) reach the body's skeleton.
        if item.has("clothBones"):
            var ap = p.find_child("AnimationPlayer")
            ap.reparent(body, false)
            ap.root_node = NodePath("..")
            cloth_players[item.id] = ap
    else:
        for n in item.attach:
            p.find_child("piece_" + n).reparent(body.find_child(n), false)
    for zone in item.hides:
        body.find_child("body_" + zone).visible = false

# Every clip of the body with every worn piece's cloth clip of that name.
func play(clip):
    body.find_child("AnimationPlayer").play(clip)
    for ap in cloth_players.values():
        ap.play(clip)
```

(Taking a piece off frees its player and removes its cloth bones. The
piece's tracks name its skeleton's path the same as the body's: both
files' joints are under their root node; an engine that puts the
skeleton elsewhere retargets the tracks by bone name, which are the same
on both. three.js: add each cloth bone as a
`THREE.Bone` under the body's bone of its parent's name at its
translation, rebuild the skeleton with them, and play the piece's clip of
the same name on the body's `AnimationMixer` beside the body's action:
its tracks name the bones.)

Shoes' `hem` picks the bottoms' end; a hat's `hair` file goes on like a
bending piece while the body's `mesh_hair` is hidden. Checked by
`packages/character_kit/test/equip_set_export_test.dart` (every body and
size: every file listed and there, bending pieces on the body's own
skeleton, each piece put on lands exactly where it is built, attached
ones on the body's attach points, engine3d reads every file back),
`apps/character_creator/test/equip_cloth_test.dart` (every base, the long
coat buttoned and open, the long skirt and the tassets: the body and the
piece read back from their files and put together as above, a body clip
played with the piece's cloth clip; every cloth bone and every cloth
corner of the piece is where the creator's stage has it on the character
wearing it, through kicks, kneels, bows and runs) and
`apps/character_creator/test/game_pack_test.dart`.

## Character: `<name>.character.json`

The design itself (Asset Locker kind `character`). Load it in the Creator
to change the character, or in Puppet Stage to use it there. It is the
source; the .glb is what it builds.

Its `body` is the body type's id (`slim`, `lean`, `kid`: what loads) and
`bodyName` its name as users see it (`Small frame`, `Large frame`, `Mini
frame`). The same JSON is in a character `.glb`'s `extras.design`.

## Character (non-anime): `<name>.glb` + `<name>.clips.json`

From the Character Creator (non-anime) (Start menu; `realistic` in the
file and the code). The same kind of file
as a character's: glTF 2.0 binary, metres, +Y up, facing +Z, soles on
y = 0, the same 17 joints by the same names, the same attach points
(`extras.attachPoints`), animations at 30 fps under the same clip names
with the same `extras.clips` and the same clips sidecar. A game that
plays a Character Creator export plays this one the same way.

### The low-poly figure (what the creator makes)

A person as a console of the early 2000s drew one. What differs from a
Character Creator file:

| What | Value |
|------|-------|
| Told apart by | `extras.style` = `realistic`, `extras.model` = `realistic`, and `extras.look` = `lowPoly`; `extras.body` is `male` or `female`; `extras.outfit` is what it wears (`hoodie`: hoodie, relaxed jeans, skate sneakers, beanie; `cropTank`: crop tank, flared jeans, belt, wristband, sneakers, ponytail; `stripedTee`: striped tee over long sleeves, baggy jeans with turned-up cuffs, canvas low tops, shaggy hair, two chains, watch and beads), and `extras.clothes` says it piece by piece (next row) |
| Clothes | `extras.clothes`: a list of `{slot, id, label, colors}`, one for each piece on the figure, in the Character Creator's own slot names (`hair`, `top`, `bottom`, `shoes`, `socks`, `neck`, `wrists`, and under them `underpants` and `bra`, always listed when worn (a woman whose design names none: `low_under_everyday` and `low_bra_tshirt`; a man `low_under_trunks`); no `top` or `bottom` in the list: the underwear is what is seen) and colour channel names (`top`, `accent`, `bottom`, `bottomTrim`, `bottomMetal`, `shoe`, `lace`, `sock` ...), each colour `#RRGGBB` as it is painted. The ids start with `low_`: these are this creator's own clothes, not the Character Creator's. To give a person other clothes, export them in those (the clothes are the figure's skin and picture): the joints, moves, faces and hand shapes are the same in every file, so a game swaps the whole `body` mesh and its picture. Tops say what each colour is by the same channel names (`top` the cloth; `accent`, `trim` a print, stripes or a collar; `under` a shirt worn under it, or buttons) |
| Size | about 2,200 triangles (`extras.triangles`, `extras.vertices`: what shows, the hidden hand shapes not counted), between 1,500 and 3,000 in most clothes; a skirt with tall boots or thick socks goes up to about 3,300. Hair and a hat that are pieces of their own come on top: hair up to about 1,300, a hat up to about 400 |
| Hair (low-poly) | `hair` in `extras.clothes`: `low_hair_beanie`, `low_hair_ponytail`, `low_hair_shag` or `low_hair_shaved` (a shaved head: stubble in the `hair` colour painted on the head and the `cap` piece, the scalp part of the figure's own skin; nothing to hide or swing) |
| Shoes, socks (low-poly) | Part of the figure's own mesh and picture like the other clothes. A shoe is on the `footL` / `footR` joint and stands at height 0, heels too. A boot's leg and a sock are the leg's own skin let out, so they bend with the knee; under a loose trouser they are not made at all. No `socks` in `extras.clothes`: none worn. `shoes` = `low_shoe_barefoot` is bare feet (no colours). In shoes `shoeShade` is the metal (buckles, studs, eyelets), in socks `sockShade` the stripes or pattern |
| Mesh | one mesh for the figure, `body` (`extras.bodyZones` = [`body`]), skinned to the 17 joints; the front of the head as a small mesh of its own, `body_face` (the Face row), skinned the same and meeting the body corner to corner; and the hands' small meshes (next row). The clothes are the figure's own skin: a hem, a hood, a jeans leg, a shoe are corners of this mesh, so nothing worn can cut through anything in any move. There are no separate garment or skin-zone meshes to hide (`extras.wear` is empty) |
| Trousers (low-poly) | Part of the figure's own mesh and picture (`bottom` in `extras.clothes`). All of them lie on the body: the body's own rows, 3 mm of cloth off them, from the waist to the knee (slim pairs) or to the crotch (loose pairs and shorts), so they keep the hips the sliders give. `low_jeans_bootcut`'s cloth, stitching and button are the colours `bottom`, `bottomTrim` and `bottomMetal`. |
| Dungarees (low-poly) | `low_dungarees`, slot `bottom`: the legs and hips as any trousers; the bib and its straps are painted into the figure's own picture over the top they are exported with, no mesh or triangle of their own, so export again for another top. A top that hangs loose is exported tucked in; `low_hoodie_raglan`, `low_tee_layered` and jackets go over them. Colours `bottom` (denim), `bottomTrim` (stitching), `bottomMetal` (buckles and buttons). With a picture in `pictures.bottom` only the legs and hips change |
| Dress (low-poly) | `low_dress_denim`, slot `bottom`: its skirt is a skirt as any (`wear_low_dress_denim`, on cloth bones, in every clip); its bodice is painted into the figure's own picture over the top it is exported with, so export again for another top, and hiding the skirt's node leaves the bodice. Colours `bottom` (denim), `bottomTrim` (stitching), `bottomMetal` (buttons), on both. With a picture in `pictures.skirt` only the skirt changes |
| Gloves (low-poly) | `low_gloves_leather`, slot `wrists`: painted on the hands in the figure's own picture, in every hand shape, and up over the bare wrist; no mesh. Colours `wrist` (leather), `wrist2` (strap). On under long sleeves too: never `covered` |
| Trousers in a picture (low-poly) | Any trousers or shorts with a painted cloth or a picture of the owner's own chosen in the design's `pictures.bottom` (`jeans_dark`, `jeans_mid`, `jeans_light`, `jeans_black`, `cargo`, `track`, `leather`; `plain` or no entry: their own paint, as every pair comes; `finer_denim`: see the end), are a node of their own, `wear_<id>` (`extras.wear`, `slot`, `template: trousers`), on their own material and image `bottom` (1024 x 1024, colour and painted light baked in); the figure's `body` mesh has a gap where they are, so swap the picture or the piece, don't only hide it. Every pair and both bodies share the one template (front on the left half as seen from in front, back on the right half as seen from behind), so another picture on that layout fits the same node. `finer_denim` (for every `low_jeans_*` pair) is their own paint in finer detail: it is painted into the figure's `body` picture as the plain one is, on the same mesh, with no node of its own; on a pair without a finer version it is the plain paint. |
| Tops in a picture (low-poly) | Any top, hoodie or jacket with a picture of the owner's own in the design's `pictures.top` is a node of its own, `wear_<id>` (`extras.wear`, `slot: top`, `template: top`), on its own material and image `top` (1024 x 1024, colour and painted light baked in, opaque). The `body` mesh has a gap where it is, so swap the picture or the piece, don't only hide it. Every top and both bodies share the one template (1536 x 1024: front on the left half as seen from in front, back on the right half as seen from behind, sleeves beside the body). Where the picture has no cloth (a deep neckline, an open jacket's green gap) the skin or the top under it is already baked into the image: a game that paints its own picture on the node fills those places too. |
| Shoes in a picture (low-poly) | Any shoes or boots with a picture of the owner's own in the design's `pictures.shoes` are a node of their own, `wear_<id>` (`extras.wear`, `slot: shoes`, `template: shoe` or `boot`), both feet in one mesh, on their own material and image `shoes` (512 x 512, or 256 on the smaller picture; colour and painted light baked in, opaque). The `body` mesh has a gap where they are: swap the picture or the piece, don't only hide it. Two templates (1536 x 1024): `shoe` for every low shoe and high-top, `boot` for boots with a leg. The outer side is on the left half with the toe to the left, the inner side on the right half with the toe to the right. Where the picture has no shoe, the foot or the sock is baked into the image. |
| Skirts | The one piece that is not the figure's skin: a mesh of its own, `wear_<id>` (node extras `wear`, `slot: bottom`, `label`, `hangs: true`), on its own picture and material `skirt` (512 x 256, or 1024 x 512 when it wears a painted picture, the design's `pictures.skirt`: node extras then have `template: skirt`, and any other picture laid out the same fits: one strip round it, the front in the middle, the back at both ends, in the top three quarters; a dark lining under it; double the cloth, so no double-sided drawing is needed), cut to that body's own sliders. A skirt with holes in it (a fringe, laced sides, cut-outs) has them in its picture's alpha, on or off: its material is `alphaMode: MASK`. Hide the node to take it off: the bare legs and the underwear are under it. (On the woman the hips under a skirt have about 100 triangles fewer, the same shape to within a cm: all of an outfit stays within 3,000.) It hangs on cloth bones (`cloth_skirt_<chain>_<row>`, children of `hips`, joints of the same skin), keyed in every clip, and a clip that turns fast carries it out. In a clip that sits or kneels (both thighs up in front) it goes with the skin it lies on, in under the seat, its hem level: baked in the keys, nothing to do. `extras.cloth` is laid out as a Character Creator file's ("Cloth"), plus `fan`: how to carry it out in a turn the game makes itself (`amount`, `rise`, `settle`, `how`) |
| Hair, hats (low-poly) | All but the first three hairs (`low_hair_beanie`, `low_hair_ponytail`, `low_hair_shag`: part of the figure's own mesh) are a mesh of their own, and so is every hat: nodes `hair` and `hat` (extras `wear` the part's id, `slot` `hair` or `head`, `label`, `depthBias`), each on its own material and picture of the same name. Hair whose ends are cut into points has them in its picture's alpha, on or off (`alphaMode: MASK`). They are skinned to the same skeleton: the crown to `head`, long hair further down to `neck`, `chest` and `spine`, so no move needs anything more. No cloth bones. Hair in the file is already pressed flat under the hat it is worn with; hide `hat` and that flat hair is what shows, Ear defenders (`low_hat_ear_defenders`) are a `hat` too: two cups over the ears and an arch, the hair pressed in under those only; so for a character who takes a hat off export one with and one without (same skeleton, same moves) and swap the `hair` mesh. `extras.clothes` lists both |
| Glasses (low-poly) | Two meshes: nodes `glasses` (the frame) and `glasses_lens` (both lenses), extras `wear` the part's id, `slot` `face`, `label`, `depthBias`; skinned to `head` only. Two materials of the same names share one picture, `glasses`. The lenses are `alphaMode: BLEND`, and so is the frame in clear plastic: `baseColorFactor`'s alpha is how much they cover, `extras.clear` the numbers engine3d draws them with (`kind`, `tint`, `cover`, `edge`, `shine`, see "See-through parts" above). Draw the lenses after the head and the hair. To take glasses off hide both nodes: nothing under them is changed. Shooting glasses (`low_glasses_shooting`) are made the same way. Shades pushed up on the head (`low_glasses_pushed_up`) are placed on the hair or hat they are exported with. In `extras.clothes` they are `face` |
| Jewellery (low-poly) | A mesh for each place, nodes `necklace`, `earrings` and `bracelets` (extras `wear` the part's id, `slot` `neck`, `ears` or `wrists`, `label`, `depthBias`), all on one material and picture, `gear` (`alphaMode: MASK`, drawn from both sides: links, beads and crosses are cut out of it). Skinned to the same skeleton: a chain goes with the cloth or skin it lies on, earrings with `head`, bracelets with the forearms. No cloth bones. Hide a node to take that piece off; nothing under it is changed. A necklace is laid on the top it is exported with, so export again for another top. Under a loose long sleeve (a hoodie, a jacket) what is on the wrists is not in the file: its entry in `extras.clothes` has `covered: true`. The first necklace and wrist pieces (`low_neck_two_chains`, `low_wrist_band`, `low_wrist_watch_beads`) are part of the figure's own mesh |
| Belts and hip chains (low-poly) | One mesh, node `belt` (extras `wear` the part's id, `slot` `waist`, `label`, `depthBias`), on the jewellery's material and picture `gear`. Skinned to the same skeleton: belts to the hips, a hanging chain to whatever hips and leg it lies on, so it follows every move with no bones of its own. Laid on the trousers or skirt it is exported with, so export again for others. Hide the node to take it off (the trousers then have no belt: one drawn on them is left out while a belt is worn). A long top hides a belt and only the chains that hang below it are in the mesh; when nothing of it can be seen (a belt under a long top, a hanging chain with a skirt) there is no node and its entry in `extras.clothes` has `covered: true` |
| Tied shirts and bum bags (low-poly) | The same node `belt` as a belt (one thing is worn at the waist at a time), ids `low_waist_flannel`, `low_waist_checked_shirt` and `low_waist_bum_bag`, on the picture `gear`. The bag and its strap go with `hips` alone. A tied shirt goes with the hips at its top and more and more with the thighs further down, so it follows walking, running and kneeling with no cloth bones. Both are laid over whatever is worn (long tops and skirts too), so export again for other clothes; they are never `covered`. A fanning skirt comes through a tied shirt while it spins |
| Hands | `extras.handStyle` = `mitten`: a hand is a few thick low-poly blocks, all on its hand joint; the lines between fingers and the knuckles are painted. No finger joints: a move's finger poses do nothing here. The hand shapes are laid out and swapped exactly as a Character Creator file's ("Hands" above): `mesh_hand_<L\|R>_<shape>`, one mesh a shape a side, on the `body` material and picture (the straight hand in the `hand` piece, the others in `fist`, `palm`, `fingers` and `thumb`; `extras.texture.pieces` says where each is); `extras.hands` has the same keys (`shapes`, `optional`, `oldNames`, `default`, `L`, `R`, `skin`, `hiddenSkin`, `how`), plus `tryOuts` (extra shapes beyond the shared set, which a game may leave out) and `holds` (what a shape is made to hold). The same shape names: `open` (the straight hand, about 55 triangles, the one that shows), `fist` (one solid block: a handle goes through it), `cup`, `relaxed`, `flat`, `grip` (round a bar, open right through), `pinch`, `grab`, `clasped`, `chop`, and the optional `point`, `peace`, `fingerGun`, `thumbsUp`, `trigger` (round a gun's grip, the first finger along its trigger) (55 to 170 triangles each). The shapes in `tryOuts` (node extras `tryOut: true`) are this creator's own extras: `openThumb`, `spread`, `three`, `four`, `horns`, `shaka`, `ok`, `smoke` (two fingers out: a cigarette between them); read the list from the file, never from here. Hidden shapes carry `KHR_node_visibility` `{visible: false}` and are on skin 1 (`<name>_hiddenHands`: `handL_hidden`, `lowerArmL_hidden` ... at scale 0 at the wrist). `fist` and `grip` are closed on the `grip_L`/`grip_R` attach points and `cup` is open round them, as on every character, so held gear sits the same. Every shape starts inside the same cuff at the wrist, so a swap never changes the arm, cuff or wristband |
| What it carries | Files of their own beside the character's: `<name> - carried rightHand.glb`, `- carried leftArm.glb` (a shield) or `- carried leftHand.glb` (never both of the last two), each as "Weapon / shield" below. `extras.carried` lists them by the same words: `attach` (the node it goes on: `grip_R`, `shield_L`, `grip_L`), `gear` (its name), `type`, `weaponKind` and `hand` (the shape that holds it; none for a shield). Parent the file's root to that node and scale it by the node's `gearScale`: on this figure the grips' is the block hand's own width as drawn / 0.105 m, so a thing is as big in the hand as on any other body, whatever the hand size slider says. A carrying hand shows its shape from the start (`extras.hands.default`) and every clip's `hands` keeps it. The designs are in `extras.design.weapons` (`right`, `left`, `leftHand`). No `carried`: nothing is carried. Checked by `packages/character_kit/test/realistic_carry_test.dart` |
| Skin | the figure's skin (0) and the hidden hands' (1, above); bound with the arms out in an A (`extras.bindPose`: `{arms: A, degrees: 40}`). The joints rest with the arms straight down, as on every character, so a move's rotations mean the same |
| Materials | `body` (everything but the face) and `face` (the mesh `body_face`): unlit (`KHR_materials_unlit`), no vertex colours. The light is painted into the pictures (`extras.paintedLight`); draw them as they are |
| Picture | `body`: 512 x 512, opaque (`extras.textureSize`, `extras.texture.size`). Everything is painted in it: folds, seams, pockets, the print, belt, laces, faded denim, the face. `extras.texture.pieces` says where each part is in it, in texels (`x, y, width, height`): `trunk`, `leg` and `arm`, `hand`, `shoe` (each pair shares one, mirrored), `neck`, `head` (the face is its middle), `cap` (the beanie or the hair), and with the ponytail `pony`, with something on the wrist `band`, or `watch` and `beads`. Draw it with smooth (bilinear) filtering for the look of that time, or nearest for an older one |
| Skin marks | Freckles, moles, stains, scars and the like: nothing to load or draw, they are in the skin's own picture (and in the face's, every expression). `extras.skinMarks` lists them, the lowest first (left out when there are none): `{mark, area, label, where, joint, at, normal, metres}` and, when set, `x`, `y`, `size`, `turn`, `mirror`, `heaviness` (0 faint to 1 heavy; left out at 0.5, as painted), as in `extras.design.skinMarks`; the heaviness is already in the picture. `mark` is one of `lightFreckles`, `denseFreckles`, `moles`, `ageSpots`, `birthmark`, `pigmentLoss`, `sunSpots`, `wineStain`, `acne`, `rash`, `scab`, `scrapes`, `fineScar`, `healedCut`, `stitches`, `raisedScar`. `at` and `normal` are its middle and the way out of the skin there at rest (the bind pose, metres), `metres` how wide it is, `joint` what carries it: enough to put an effect or a camera on a scar. A mark on an arm, a leg or a hand is on that side alone, so that file's `body` picture is **1024 x 512**: the left half as always, the right half the right arm's, leg's and hand's own pieces at the same places, `extras.texture.rightSide` (512) texels further on. The meshes' UVs already say so; only a game that paints on the picture itself needs to know. For a character with and without its marks, export both: same mesh, joints and moves |
| Face | the mesh `body_face` on the `face` material, a square picture of its own (128 x 128 at the full size: `extras.faces.size`). Swap that material's picture for another of `extras.faces` and the face changes; every one meets the head round it without a seam. `extras.faces` is laid out, named and timed exactly as a character's (see Faces): `default`, `blink`, `lipSync`, `expressions`, `moods`, `sets`, `timing`, `textures`, plus `eyes`, `mouths`, `speech`, `blinkChain` and `layers` (bare face, mouth, eyes, brows, over) for a game that mixes its own. The same choice of face sets as a character's export decides how many are in the file. The face at rest is also in the `body` picture's `head` piece |
| Creature eyes and teeth | `extras.design.face.iris` (`cat`, `snake`, `robot`...) and `.teeth` (`vampire`, `shark`, `serpent`, `orc`, `robot`), absent on an ordinary face. Nothing to load or fit: they are painted into every face picture in `extras.faces` (each expression, blink and talking mouth), under the same names, so a game plays them as any other face |
| Design | `extras.design`: the design (sex, `outfit`, the pieces changed under `hair`, `top`, `bottom`, `shoes` and `accessories`, the changed colours under `colors` (ARGB numbers, as the Character Creator's), the body sliders, the face); `realisticGlbDesign` reads it back. The Asset Locker save is this same JSON (kind `character`, model `realistic`) |

The body sliders reshape it as they do every character; they are baked
into the mesh, the joints and every move. On this figure they reach
further than on the base set (its clothes are its skin, so nothing can
break), and it has seven of its own: `extras.design.shape` holds `waist`,
`seat`, `thighs`, `calves`, `abs`, `tone` and `shoulderHeight` (-1 to 1;
only the moved ones), beside
`extras.design.proportions` and `extras.design.tweaks`. The bust is two
forms of its own, not a wider chest: at every size it begins at the same
height, level with the armpit, and grows out and down. Every top takes that
same chest at whatever `bust` says and adds only its cloth, so it is as high
and as big with a shirt on as without. Every body has the same mesh
layout, picture and joints, so one picture, one hand set and every move
work on all of them. (`abs` and `tone` move nothing: they are how much the
stomach's and the other muscles show, painted into that file's own picture.
`shoulderHeight` moves the shoulders' joints, so every move has it. A full `belly` also
rounds the sides, not only the front.)
A move's keys that the ones round them
give back are left out, so each channel has its own times and a joint held
still has two keys: read each sampler's own `input`, as glTF says, and
play it `LINEAR`. What plays is the move as baked at 30 fps, on the keys
and between them (every joint within a tenth of a millimetre;
`apps/character_creator/test/non_anime_keys_test.dart`). Every move in the file is fitted to the body it is
in: what is near the floor is kept on it, not under it (climbs, ledges
and rides excepted: their floor is the game's), and the arms are kept
off the trunk and thighs as this body measures (folded arms lie over each
other, a hand wiping the brow stays in front of the head, a climber's
elbows go beside the body: the hands keep their holds). So are the legs: the
wide trousers keep off each other where a step brings the shins
together, and kneeling back the seat rests on the calves. A hand that
is laid somewhere (folded, on the knees, at the chest) keeps its touch
without the arm cutting into the body on the way. Checked by
`apps/character_creator/test/realistic_floor_test.dart` (the moves in
the file, corner by corner, against the floor),
`apps/character_creator/test/realistic_legs_test.dart` (the legs, read
back from the file),
`packages/character_kit/test/realistic_ps2_test.dart` (the file read
back: the meshes, the triangle budget, the faces and their seam, the hands, every hand shape
on each side with its node, skin and visibility, the grip point in the
holding hands, the picture) and
`apps/character_creator/test/realistic_page_test.dart` (the creator's
own export, with its moves). The clothes: `packages/character_kit/test/realistic_wear_test.dart`
(every part on both bodies, read back from the file) and, for hair and hats,
`packages/character_kit/test/realistic_hair_test.dart` (also: no hair comes
through any hat), for glasses `packages/character_kit/test/realistic_glasses_test.dart`
(also: off the face, and on top of any hair or hat when pushed up), for skin marks
`packages/character_kit/test/skin_marks_test.dart` (also: seen on every skin, the right
size on regular, slim and heavy bodies). Review sheets: `apps/character_creator/tool/skin_marks_sheet_test.dart`
(skin marks),
`apps/character_creator/tool/realistic_wear_sheet_test.dart` (one outfit),
`apps/character_creator/tool/realistic_ps2_sheet_test.dart` and, for the
hand shapes, `apps/character_creator/tool/realistic_ps2_hands_sheet_test.dart`.

### The earlier detailed body (a file saved before the low-poly look)

A design with no `outfit` (`extras.look` absent) is the earlier body:
smooth, about 4,900 triangles, in underwear, with fingers, dressed from
accessory slots. The creator no longer starts one, but such a file still
loads and exports as it did. What differs from a Character Creator file:

| What | Value |
|------|-------|
| Told apart by | `extras.style` = `realistic` (and `extras.model` = `realistic`); `extras.body` is `male` or `female` |
| Size | about 4,900 triangles (`extras.triangles`, `extras.vertices`, per piece in `extras.pieces`); smooth shading |
| Skin | one skin; bound with the arms out in an A (`extras.bindPose`: `{arms: A, degrees: 40}`). The joints rest with the arms straight down, as on every character, so a move's rotations mean the same |
| Body pieces | one mesh per zone, `body_<zone>` (`extras.bodyZones`: neck, chest, belly, hips, head, face, thighs, shins, arms, hands, feet): hide the ones a garment covers |
| What it wears | `extras.wear`: each piece a mesh of its own (`node`, `wear_<id>`), with its `slot`, `label` and the zones it `covers`; hide or swap it |
| Materials | `skin`, `under` (what it wears), `face`: unlit (`KHR_materials_unlit`), no vertex colours |
| Pictures | `extras.textureSize` (1024); the light is painted into them (`extras.paintedLight`) |
| Face | the mesh `body_face` on the `face` material. `extras.faces` is laid out as a character's (see Faces): `default`, `blink`, `lipSync`, `expressions`, `moods`, `sets`, `timing`, `textures`, plus this style's own `eyes`, `mouths`, `speech`, `blinkChain`, the `head` it started from (with an `age` marker) and `layers` (bare face, mouth, eyes, brows, over) for a game that mixes its own |
| Beard, moustache, glasses | `extras.design.face`: `beard` (`none`, `goatee`, `circle`, `soulPatch`), `moustache`, `glasses`. The beard and moustache are painted into every face picture, so nothing needs doing to show them; for a game laying the layers itself the beard is in `layer_bare` (mouth tiles go over it) and the moustache is `layer_over` (only in the file when it has one). The glasses are a mesh of their own, `gear_glasses`: hide it to take them off |
| Men's and women's eyes and mouths | a man's expression eyes and his expression and talking mouths are his own (narrower eyes, thinner lips, no lipstick); a woman keeps hers. The names are the same on both (`mouth_smile`, `en_ah`, `atlas_mouths`...), so a game plays them the same way |
| Halfway faces (men so far) | `extras.faces.halfway`: `eyes` and `mouths` name the picture halfway from rest to each (`eyes_angry@50`, `mouth_laugh@50`), and every mood at 50 (`mood_anger@50`) is made of them. To change a face without a jump: the old mood at 50, the new mood at 50, the new mood, about 0.06 s each. Not in the file: that body has none yet, so go straight to the new mood |
| Accessories (hat, glasses, earrings, necklace, wrist) | `extras.design.accessories`: a map of slot (`head`, `face`, `ears`, `neck`, `wrists`) to the accessory's id (the realistic style's own start with `r_`: `r_beanie_charcoal`, `r_beanie_rust`, `r_cap_black`, `r_cap_olive`, `r_shades_black`, `r_studs_diamond`, `r_studs_gold`, `r_chain_gold`, `r_chain_silver`, `r_watch_steel`, `r_watch_leather`, `r_bracelet_gold`; those kept from the base set, fitted to the realistic head and recoloured, start with `k_`: `k_snapback_navy`, `k_bucket_khaki`, `k_fedora_brown`, `k_glasses_round`, `k_glasses_square`, `k_hoops`). Each one worn is a mesh of its own, `wear_<slot>`, skinned to the same skeleton so it moves with the body, with its own picture (`accessory_<slot>` image, its own material). Its node's `extras` say what it is: `accessory` (the id), `slot`, `label`, and `depthBias` (draw it over the skin). Hide the node to take it off; a body wearing none has no such nodes. A kept piece with moving or metal parts can be more than one mesh (`wear_<slot>_<part>`, the same `extras`). Each is made on, or fitted to, that body, so it fits whatever the body's sliders |
| Shoes (realistic) | `extras.design.accessories.shoes`: the pair's id (`r_sneaker_white`, `r_hightop_black`, `r_skate_navy`, `r_boot_tan`). Both shoes are one mesh, `wear_shoes`, skinned to the feet's joints, with its own picture (`accessory_shoes`). Its node's `extras`: `accessory` (the id), `slot` (`shoes`), `label`, `covers` (`footL`, `footR`: hide those skin zones, `body_footL` and `body_footR`, while it is worn), `depthBias`. The soles stand on the floor (y 0) and each shoe is made round that body's own foot, so it fits whatever its sliders. Hide the node (and show the feet) to go barefoot |
| Clothes (realistic) | `extras.design.accessories.top` and `.bottom`: the garment's id (tops: `r_tee_white`, `r_tee_black`, `r_longsleeve_navy`, `r_hoodie_grey`, `r_hoodie_red`; bottoms: `r_jeans_blue`, `r_jeans_black`, `r_sweats_grey`, `r_shorts_denim`, `r_shorts_khaki`, `r_skirt_denim`, `r_skirt_black`). Each is one mesh, `wear_top` or `wear_bottom`, skinned to the body's joints (the cloth follows the joints of the skin under it, blended so it moves in one piece), with its own picture (`accessory_top`, `accessory_bottom`). Its node's `extras`: `accessory` (the id), `slot`, `label`, `covers` (the skin zones wholly under it, which a game may hide while it is worn: a long sleeve lists the arms, shorts and skirts only `hips`), `depthBias`. Built round that body's own shape, so it fits whatever its sliders. The underwear is still in the file under it; hide the node to take the garment off |
| Hair (realistic) | `extras.design.accessories.hair`: the cut's id (`r_hair_buzz_black`, `r_hair_buzz_brown`, `r_hair_crop_black`, `_brown`, `_blonde`, `r_hair_afro_black`, `_brown`, `r_hair_bob_black`, `_brown`, `_blonde`, `r_hair_long_black`, `_brown`, `_blonde`). One mesh, `wear_hair`, wholly on the head's joint (it turns with the head), with its own picture (`accessory_hair`). Its node's `extras`: `accessory`, `slot` (`hair`), `label`, `depthBias`. With a hat in the same design the hair's shell is exported flat on the skull under it; a hanging cut keeps its length. Hide the node for a bald head |
| Design | `extras.design`: the realistic design (sex, the body sliders, the face); `realisticGlbDesign` reads it back. The Asset Locker save is this same JSON (kind `character`, model `realistic`) |

The body sliders (Height, Head, Legs, Shoulders, Build and the thirteen
part-by-part ones, among them `bust`, `belly` and `muscle`) are in
`extras.design.tweaks` by id (-1 to 1; only the moved ones), on a base set
character's file as on a realistic one's
(`packages/character_kit/test/build_sliders_test.dart` reads both back).
They are baked into the mesh, the joints and every move
(`apps/character_creator/test/realistic_page_test.dart` reads the export
back; `packages/character_kit/test/realistic_body_test.dart` checks the
file).

## Character: `<name>.png`

A picture of the character in the chosen pose, on a plain background.

## Ride: `<name>.glb`

| What | Value |
|------|-------|
| Units / up | metres, +Y up |
| Facing | the ride points along **+Z** like every export (a rider stands across it, facing -X); built nose +X in ride_kit and turned on the way out |
| Nodes | one node per piece under a root; wheels have `extras: {wheel: true, axis: 'X'}` and turn about their own X |
| Materials | one unlit texture page, the baked light in `COLOR_0` |

File extras: `ride`, `kind` (`ride`), `type`, `look`, `units`, `up`, `forward`,
`triangles`, `vertices`, `size`, `bounds` (see Size), `textureSize`, `textureSizes`, `textureFilter`, `vertexColors`,
`render` (the look's numbers), `wheelRadius` (left out on a snowboard: no wheels), `frontFoot`, `backFoot`, `tailFoot` (where a rider's soles
go: [x, y, z] in metres; `frontFoot`/`backFoot` are over the truck bolts, a snowboard's on its bindings' plates, `tailFoot` its back foot), `footZones`
(`front` and `back`: each [bolt, inner end], the stretch of deck a rider's
sole may stand on, from the bolt inward), `stance` (the deck's stance class,
e.g. `s80`: which riding clips fit it, see "Riding"), `seat` (a seated ride's; see Attach points), and `design` (the whole ride design: the ride
can be rebuilt from the .glb alone).

Every option of the Ride Creator (parts, colours, graphics and their
colourways, stickers and their sliders) changes what this file draws.
Checked over every page's own rows by
`apps/character_creator/test/every_option_ride_test.dart`. The rider's
moves are in the character's file (Riding).

### Snowboards

A board ridden on snow (design part `rideOn: snow`; the twin-ski
prototype always) is a snowboard: no trucks, wheels or grip; nodes
`deckTop`, `deckBottom`, `deckEdge`, `bindings`, and as it has them
`crossPlates` (the twin-ski's) and `fins` (under the tail, reaching 3.5 cm
below the base into the snow: its `bounds` start there; the base is on
y = 0). Its feet are its bindings (the foot zones are the bindings
themselves). File extras `snowboard`:

| Field | What |
|-------|------|
| `bindings` | `strap` (two-strap), `shell` or `plate` (plate and rubber straps) |
| `bindingYaw` | `front` 15, `back` 5: degrees each foot's toes turn towards the nose |
| `length`, `width` | metres (its length: 1.10 / 1.35 / 1.50 / 1.62) |
| `profile` | its bend: `camber`, `rocker`, `flat`, `hybrid` (camber/rocker), `flatRocker`; modelled about twice a real board's, to read in the low-poly look |
| `stanceWidth`, `setback` | metres between the bindings, and how far their middle is behind the board's |
| `pivotBack` | metres behind the back foot to the tail's end (an ollie tips it there) |
| `fitTo` | only on a board exported with a rider on: the rider's shoe its bindings are fitted to, metres from the middle of the sole (where the feet stand): `heelBack`, `toeFront`, `halfWidth`, `openFront` (the front of the shoe's opening: the instep strap goes just in front of it), `tops` ([along, height] of the shoe's top, heel to toe). Left out: the board's own bindings, sized by its length |

Bindings fitted to a rider (the Ride Creator with a rider on, or a game
using a character's `rideFoot`) have the highback just behind the heel,
the heel cup and straps just outside the shoe and the straps just over
its top: none of them inside the shoe, on every base, every kind of shoe
and every binding style
(`apps/character_creator/test/ride_bindings_fit_test.dart`; the
character's .glb `rideFoot` made into a fitted board and checked the same
way in `test/ride_export_test.dart`).

Its `stance` is a bound class (`b36`...`b51`, see "Riding"). Checked by
`packages/ride_kit/test/snow_test.dart` (every option builds; the .glb
read back with engine3d's loader) and the riding tests above.

## Vehicles: `<name>.glb` + `<name>.vehicle.json`

The Vehicle Creator (Start menu) exports the vehicle (package
`vehicle_kit`) as a .glb and, beside it, its game data as
`<name>.vehicle.json`. The same game data is in the .glb's file extras, so
either file is enough. Life-size, like the characters: a kart is about 2 m
long and its seats fit Character Creator people from the smallest to the
tallest (checked in `packages/vehicle_kit/test/fit_test.dart`). For a Micro
Machines style game, build the world oversized; never shrink the vehicles.

| What | Value |
|------|-------|
| Units / up / facing | metres, +Y up, the vehicle points along **+Z** like every export (its right side is -X); built nose +X in vehicle_kit and turned on the way out, with all the game data below |
| Ground | wheels stand on Y = 0; a boat floats with its waterline at Y = 0 |
| Nodes | one node per piece under a root (`body`, `cabin`, `glass`, `frame` or `hull`, `seats`, `steering`, `parts`, `lamps`, `motor`, `springs`); wheels `wheelFL`/`wheelFR`/`wheelRL`/`wheelRR` at their hubs with `extras: {wheel, axis: 'X', radius, steer, drive, tread}`, turning about their own X (`tread`: the tyre's tread id, see Skid marks) |
| Empty nodes | `seat_0`, `seat_1` (hips, `extras.driver`), `headlight_N` / `taillight_N` (`extras.direction`), `prop` (a boat's or an outboard's) |
| Materials | unlit, one texture page, the baked light in `COLOR_0`; lamps are baked at full light. `vehicle` is solid (`OPAQUE`): the body, frame, seats, parts and everything else. `glass` (only when the vehicle has glass: windscreens, windows, domes) is the same page blended (`alphaMode: BLEND`, glossy), with `extras.clear` (`tint`, `cover`, `edge`, `shine`) as the Car Creator's glass. A piece with glass (`glass`) has its triangles in a second primitive over the same vertices; only those are see-through (checked in `packages/vehicle_kit/test/glass_export_test.dart`) |

Game data (file extras and the sidecar; `[x, y, z]` in metres):

| Key | What |
|-----|------|
| `chassis`, `body` | which chassis and body (`kart`, `car`, `monster`, `boat`; `kart`, `sports`, `pickup`, `van`, `bug`, `speedboat`, `cabin`, `monster`, `hover`, `pod`) |
| `seats` | each seat: `hip` (where a seated rider's hips joint goes, upright, facing +Z: a character goes in unturned), `cushionY`, `driver` |
| `pedals` | the driver's pedal area (`min`, `max` box): feet go here |
| `steeringWheel` | the driver's steering wheel hub |
| `steerAxis` | front wheels steer about Y through their hubs; a boat steers by its prop (rudder) |
| `wheels` | `node`, `hub`, `radius`, `width`, `steer`, `drive` (front wheels steer, rear wheels drive), `tread` (the tyre's tread id: which skid marks it leaves, see Skid marks) |
| `suspensionTravel` | each way, metres (kart 0.02, car 0.12, monster truck 0.35, boat 0) |
| `massKg` | a hint (chassis plus body) |
| `size`, `bounds` | the whole vehicle's box, wheels included (see Size) |
| `collision` | `boxes` (the body, the frame or hull, the roof) and the wheels as cylinders (radius and width round each hub, axis X) |
| `lights` | `kind` (`head` / `tail`), `position`, `direction`, `color` |
| `waterline`, `prop` | boats: the waterline's Y and where the prop is (start a wake there); an outboard on a car has a `prop` too |
| `roofUnderside` | the Y under a roof, if the body has one |
| `markers` | the fit markers: what is chosen that does not go with the rest, `[{code, level, part, option, text}]` (`level` as in Fit markers; empty: nothing to say). `rackNeedsFlatRoof` (`yellow`): a roof rack (`option`: `rails`, `basket`) chosen on a body with a round roof (`bug`, `pod`), which has no flat roof to stand on, so it is not drawn. Checked on every chassis, body and rack by `packages/vehicle_kit/test/markers_test.dart` |

The sidecar also carries `kind: "vehicle.game"`, `version`, `name` and the
`design` (Asset Locker kind `vehicle`): load it in the Vehicle Creator to
change the vehicle. The .glb's file extras also have `vehicle` (its
name), `kind` (`vehicle`), `look`, `triangles`, `vertices`,
`textureSize`, `textureSizes` (`vehicle: [w, h]`), `textureFilter` and
`vertexColors`.

## Cars: `<name>.glb`

The Car Creator (Start menu) exports the car (package `car_kit`) as a
.glb: what the creator shows with everything shut and the lights off,
life-size (a kei car is about 3.3 m long). Written by car_kit's
`exportCarGlb`; checked on every body, plain and with as much fitted as
it takes (`packages/car_kit/test/glb_export_test.dart`; review sheet:
`packages/car_kit/tool/export_sheet_test.dart`).

| What | Value |
|------|-------|
| Units / up / facing | metres, +Y up, the car points along **+Z** like every export (its right side is -X); built nose +X in car_kit and turned on the way out |
| Ground | the wheels stand on Y = 0; the length is centred on Z = 0 |
| Nodes | one node per piece under a root named after the car, each named as in car_kit (`body`, `glass`, `wheel.front.right`...) |
| Parts that open | each its own node at its hinge (`door.right`, `door.left`, `bonnet`, `hatch`..., as the body has them; `lamps` with pop-up headlights, Cars: Whole fronts), its pieces under it (its own panel is `<part>.panel`, so every node in the file has a name of its own); `extras: {opens: true, axis, openAngle}` (turn about `axis` through the node by `openAngle` radians), or `slide` (how far a sliding door moves, metres). A part with `opensWith: '<id>'` in its extras opens by the same amount as that part, each by its own `openAngle` (a pop-up top's canvas wedges with `top.lid`, Cars: Shell cuts). A side window is a part on its door, `window.<door>`, under the door's node (Cars: Windows). What stands on a part that opens is under its node and moves with it: a rear wing (`rearWing`, `rearWing.legs`) is under `hatch` on the hatchbacks and vans and under `engineCover` on the Retro Coupe (its wing stands on the rear engine's lid); on the Roadster and the Gullwing Coupe it stands on the fixed tail behind the engine cover, under no part; on the Kei Truck (the cab roof's back edge), the Micro Van and the Kei 4x4 (the roof's back edge, over their side-hung doors) it stands on the roof, under no part. On every body the wing's damage stages are the `boot` part's (Cars: Damage). Pop-up headlights are lamp boxes under the node `lamps`, each on its own part there (`wink.right`, `wink.left`: turned by its `openAngle` it is shut again while the other stays up): each box's lid (`lid.head.*`), its dark inside (`lid.head.*.under`), its lamp (`light.head.right`, `light.head.left`) and the lamp's glass (`lens.head.*`). With the node as saved the boxes are down: the lids lie flush in the bonnet and the lamps are inside the body. Turn `lamps` by its `openAngle` and each box rises out of the bonnet with its lamp upright on its front face (on the Kei Truck and the Kei Van, which have no bonnet, the box swings out of the nose instead; their `openAngle` is larger). In `gameData.lights` a pop-up's `head` lamp is listed as it is with the boxes up (`position`, `direction` straight ahead) and carries `behind: 'lamps'`: raise the node before lighting it. The box's pieces that are inside the body while it is down (`lid.head.*.under`, `lid.head.*.box`, `light.head.*`, `lens.head.*`) carry `extras.showsWith: 'lamps'`: a renderer with no depth buffer should not draw them until `lamps` is turned (the creator does not). The indicators (`light.head.*.ind`) stay on the nose, in sight boxes down or up, and have no `behind`. Whether the lamps go up with the lights, at night or on a switch is the game's choice. Checked on every body by `packages/car_kit/test/lids_test.dart` |
| Measured box | `CarModel.bounds` (in code) is the box round the car as built and shut, bumper to bumper, without door mirrors or bolted-on parts (a bull bar, a wing); every body is the same kei class, so every stock car is 3.395 m long and only the heights differ, and a longer bumper makes it longer. The file's own `bounds` (see Size) is the box round every triangle in it |
| Wheels | at their hubs, `extras: {wheel: true, axis: 'X', steer, radius, width, drive, tyre, tread}` (front wheels steer; `radius`: the tyre's, `width`: its width along the axle, metres; `drive`: the engine drives it; `tyre`: the Car Creator's tyre, `tread`: its tread id, which skid marks it leaves, see Skid marks); each wheel also has its flat and bare-rim states, hidden unless the design shows them (Cars: Tyres); a steered calliper `extras: {steer: true}` |
| Seats | an empty node a seat, `seat_<id>` (`seat_front.right`...), at the hip spot; extras: `attach: 'seat'`, `seat`, `driver`, `row`, `halfWidth`, `cushionY`, `recline`, `maxRecline`, `maxDrop`, `slideForward` / `slideBack` (the driver's seat only), `cushion` / `back` (the seat's piece nodes), `reclineAxis` (the backrest turns about it), `tallestFits`, `shortestDrives` (the driver's) |
| Lamps | each lamp piece `extras: {lamp, side, litNode}` (`lamp`: `head`, `high`, `indicator`, `tail`, `reverse`, `fog`, `roof`, `dash`, `glow`, `dashGlow`, and a taxi's or a patrol car's `sign`, `beacon`, `meter`: Cars: Taxi and patrol parts); beside it, hidden, `<piece>.lit`: the same triangles on the lit page (`car lit`, `cabin lit`; the glow lamps in the glow's colour), and for a lamp that lights the road or is seen from it `<piece>.halo` (`extras.haloNode` on the lamp; Cars: Lamp halos) |
| Engine bay | hidden under `engineBay` (`extras: {bay: true, shownWhenOpen}`): shown while `shownWhenOpen` (the `bonnet`, or `engineCover` for a body that shows its engine cut away) is open. With a drawn bay (`engineView` `picture1` or `picture2`; a new car starts with the first) the bay holds one flat picture (node `engine.picture`, material `bay`), not the engine's parts: pick the modelled engine in the Car Creator for those. Under a bonnet either one sits close below it, so it is seen from beside the open car as well as from above. A clip that opens the bonnet does not show the bay by itself: show `engineBay` as long as the bonnet's node is turned, hide it when it is back. `gameData.engine` names the engine, intake and intercooler either way |
| Underglow | its light on the ground, hidden under `underglow`: the glow's colour fading out (the `glow` picture's alpha, blended), shown while the glow is on |
| Materials | unlit; `car` (the body's page: paint, livery, stickers, plates, wear, kit parts) and `cabin` (the interior's and the engine's page), the baked light in `COLOR_0` (linear, 16 bits); glass, lenses, films and clear plastic their tint, blended (`alphaMode: BLEND`), with `extras.clear` (`tint`, `cover`, `edge`, `shine`: how the creator draws them see-through; engine3d's loader reads it, and draws any BLEND material as clear glass or plastic without it) |
| Stickers | painted into the `car` page (the glass ones into the glass tiles); which ones are in the file's `design.parts`: `stickerDoor` (a row of makers' labels: `rowTurbo`, `rowStreet`, `rowTrack`, `rowLoud`), `stickerQuarter`, `stickerBonnet`, `stickerWindow`, `stickerRear` (`stripYellow`, `shopGreen`, `moonNavy`, `starRed`, `bearYellow`, or a scene sticker) and `banner` (`plain`, `text`, `shopGreen`, `bearYellow`, `moonNavy`). The words on them are the owner's own (Best, wang, kill, take, Bean, butt, yama, Fart, よかった, ding, Okay, bong, ウエスト), plain stickers like any other. A car saved with a sticker's first id (`hiRev`, `toki`, `yoru`, `kei`, `kuma`; banners `tokiAuto`, `kumaTune`, `yoruClub`) loads with the same design under its id of today. Checked by `packages/car_kit/test/livery_test.dart` |
| Hidden | the engine bay, the lit lamps, their halos and the underglow's light: `KHR_node_visibility` `visible: false` and `extras: {visible: false}` (a reader without the extension hides those); not in `triangles`, `vertices` or the size |

File extras: `car`, `kind` (`car`), `body`, `look`, `units`, `up`, `forward`,
`triangles`, `vertices`, `size`, `bounds` (see Size), `textureSize` (the
biggest picture's side: the body page's, or the widest rim-spark
flipbook's when the file carries them), `textureSizes` (each picture's
`[w, h]` by its name: `car`, `cabin`, `bay`, `car lit`, `cabin lit`,
`glow`, the `sparks:<name>` flipbooks), `textureFilter`, `vertexColors`, and `design` (the whole car
design, Asset Locker kind `car`: the car can be rebuilt from the .glb
alone). The Locker gets the model tagged `car` and its body. Also:

- `gameData`: what a game needs to know, in the file's axes (car_kit's
  `CarModel.gameData` turned: +Z forward, right side -X): `drive` (left
  or right hand), `seats` (each seat's `hip`, `node` and limits, the
  driver's first), `drivetrain` (`layout`, `driven` wheels,
  `enginePlace`, `engineAcross`, `gearbox`), `engine` (`id`, `kind`,
  `cylinders`, `displacementCc`, `cams`, `aspiration`, `intercooler`,
  `intake`, `powerClass`, `powerKw`, `soundClass`, `exhaust`, the bay's
  box `bay: {min, max}`), `mass` (estimates: `kerbKg`, `centre`,
  `frontShare`), `lights` (each lamp: `kind`, its `node`, `litNode` and `haloNode`,
  `side`, `position`, `direction` (the way its glass faces), `color`,
  `beam` and a headlamp's `highBeam` (the light it throws: Lamp beams,
  below); a tail lamp is listed as `tail` and `brake`; a pop-up head lamp also `behind:
  "lamps"`, Cars: Whole fronts), `glow` (`underglow`, `dash`, `color`),
  `livery` (its kind, colours, race number, plates, wear, dirt),
  `tyres` (`kind`, `tread`: its tread id (see Skid marks), `widthMm`,
  `states`: each wheel's tyre state, `good`, `flat` or `rim`, and `drops`:
  how far a corner sinks on a flat and on the bare rim, metres; see Cars:
  Tyres) and
  `upholstery` (what the seats are covered in: `seats`, the seats'
  kind; `cover`, the panels' cover (`plain`, `velour`, `corduroy`,
  `quilted`, `check`, `leather`, `pleated`, `tufted`, `suede`, `boucle`,
  `shag`, `sportCloth`, `tweed`, `tartan`, `zebra`, `harlequin`,
  `stripes`, `motifs`); `material`, what that is made of (`vinyl`,
  `velour`, `corduroy`, `leather`, `cloth`, `suede`, `boucle`, `fur`);
  `sides`, the bolsters' material; `wholeSeat`, the pattern runs round
  the sides too; `colors`: `sides`, `panels`, `pattern`, ARGB; checked
  on every body by `packages/car_kit/test/interior_test.dart`;
  `ornament`: `none`, `helmet`, `figure` (a nodding dog: nod its head by
  turning the node `dash.ornament.head` about its own origin, its neck)
  or `charm` (hung under the mirror: swing the node `dash.ornament`
  about its origin, the top of its cord) or `airHorns` (five chrome
  trumpets standing up in a row on a bar on the dash, bells up, stepped
  short to tall; node `dash.ornament`); `curtains`: `style` (`none`,
  `tied`, `drawn`), `place` (`sides`: nodes `curtain.left` and
  `curtain.right` down the side windows behind the front seats; `back`:
  node `curtain.back` across the back glass; null with none) and
  `color`, ARGB. A game that wants them open by day and shut at night
  exports both styles and swaps the `curtain.*` nodes. Checked on every
  body by `packages/car_kit/test/cabin_extras_test.dart`) and
  `back` (what fills the back: `fit` (`none`, `lined`, `camper`, `tools`,
  `bikes`, `skatePile`, `lounge`, `trash`, `computers`, `tinyRoom`,
  `bottleCrates`, `bar`, `showVan`, `campKit`, `soundWall`, `parts`,
  `atv`, `lumber`, `crates`, `hay`, `sacks`,
  `firewood`, `tarp`, `canopy`, `paper`, `shopBox`; `camper` also in a
  bed), `place` (`cabin`: behind the front seats, `bed`: a
  truck's bed, `belt`: a box back standing on the body, null when empty), `colors` (`lining`, `fitOut`, ARGB),
  `massKg` (added to `mass`), `lights` (fairy lights, lit with the dials:
  their bulbs are the `light.fairy` node, lamp `dash`), `overEngineLid`
  (it lies over the engine's lid in the bed's floor: lift it out before
  opening it), `box` (`{min, max}` of the fill), `triangles` (what the
  fill draws), `roomTriangles` (how many of those are the Room
  Creator's things in it) and `roomItems` (which things: room_kit
  object ids, e.g. `sdGlass`, `skCrt`, `sfBinBags`); its pieces are the
  `back.*` nodes. `cannotFit` is the fit marker: every fill this body
  has no room for even reworked to its space, with why in words (the
  creator refuses those; e.g. the Roadster's `camper`, `showVan`,
  `campKit`, `soundWall`: "No room behind the front seats"). The
  **shop box** (`shopBox`) adds: `hatch` (`node`
  `box.hatch`, the kerb side's hatch hung on its top edge; `side`,
  `states` `shut`/`open`, `openAngle`, `opening` `{min, max}`), `inside`
  (`{min, max}`: the room in the box), `on` (`bed`: on the Kei Truck's
  bed walls; `belt`: a box back, every other body) and, for a box back,
  `cut` (`{min, max}`: what of the body was there, behind the front doors
  and above the belt, is cut away in the file, and what opened there, the
  tail's door or rear doors and a deck's engine cover, is fixed: no node),
  and on every body `doors` (`nodes` `box.door.right` and
  `box.door.left`, the two rear doors, each hung on its rear corner and
  swung right round to stand out from the side; `states`, `openAngle`).
  It takes damage as a part of its own, `shopBox` (Cars: Damage; its
  stages drawn from the cabin page as it is). Its pieces:
  `back.box.shell`, `back.box.inside`, `back.box.hatch`,
  `back.box.awning`, `back.box.door.right`, `back.box.door.left`. Pieces
  and opening are checked on every body by
  `packages/car_kit/test/back_fit_test.dart`. The Room Creator's things (trash, computer junk, the
  tiny room, the bottle crates, the bar) keep their own materials and
  pictures: each such piece's material is named `room <material>` with
  `extras.room` the room_kit material (`objects`: its colours alone;
  `tex:<id>`: room_kit's picture `<id>`), the picture is in the file as
  image `room:<id>` at room_kit's own size (also in `textureSizes`), and
  see-through glass is the car's `plastic`. Their light is baked into
  their vertex colours as the car's own is. Round small things (soda
  cans, bottles, a beer glass) are room_kit's **low-detail** versions
  (8 sides, fewer rings, no pull tab or cap underside: about a quarter
  of the triangles, the same labels and colours); the Room Creator
  itself always builds them in full. Checked on every body (and read
  back from the file, with each room picture) by
  `packages/car_kit/test/back_fit_test.dart`).
  Labels and estimates, for a game to start from.
- `seats` (the seat nodes' names) and `cabin`: the room over the seats,
  for seating people: `floorY`, `roofY`, `lining` (`[z, y]`: the roof
  lining's underside along the car), `backGlass` (`[y, z]`: how far back
  a head may reach at each height), `sideHalfWidth`, `headClearance`,
  `hairClearance`. A character's `carSeats` (Character: Car seats) use
  them. With an open top (Cars: Shell cuts) it also has `roofless:
  true`: `roofY` and `lining` are where the roof would be and nothing is
  over a head (the seats are fitted that way).
- `bay` (`node`, `shownWhenOpen`, `triangles`), `underglow` (`node`,
  `color`, `triangles`) and `lampLevels`: how bright a lit lamp is at each
  level (`dim` 0.6: tail lamps with the lights on; `low` 0.84: headlamps
  on low beam; `full` 1), as a multiplier of its lit material's colour.
  A lit red lamp is a deeper, brighter red than unlit (full red, only a
  small warm core; never mixed toward white, which reads pink): on the
  brakes it is clearly brighter by day and at night
  (`packages/car_kit/test/brake_light_export_test.dart`, every body and
  every taillight style). The lit material is drawn unlit and the lens
  unlit takes the scene's light, so by full daylight a tail lamp at `dim`
  can draw darker than the same lamp switched off; a game that wants
  tails never darker than off draws the brighter of the two (the lit
  node over the sunlit lens) — its choice.
- **Lamp beams.** Every entry of `gameData.lights` whose lamp shines out
  of the car has `beam`, the spotlight a game puts at its `position`; a
  headlamp has `highBeam` too, used instead while its high beam is on.
  The dials, the dash glow and a taxi's meter have none; a wrecked lamp's
  is `null`. The entries stand on the lamp's own `node`: a game that
  opens or breaks a part finds the lamp again by it. Suggestions: a game
  turns them up or down, or lights only the head lamps.

  | Key | What |
  |-----|------|
  | `colour` | `#RRGGBB`, the lamp's (yellow under yellow covers) |
  | `range` | how far it reaches, metres |
  | `inner`, `cone` | degrees from the beam's middle: full to `inner`, faded to nothing at `cone`; 180 is all round (a roof sign, a beacon): a point light |
  | `strength` | how strong, as engine3d's `SpotLight.intensity` (a headlamp 0.6 of it under smoked covers). Another engine scales them all by one number of its own. An area's night is baked dark into its colours and a lamp multiplies those, so in a night area divide by the area's `light.onThings.strength`: a road fully lit then has its day's colours |
  | `direction` | where it is aimed, in the car's axes: along the road and dipped, however the glass is raked |
  | `width` | how wide the lamp is, metres: a bar across the car looks better as two or three lights along it, each a share of the strength |

  | Lamp | range | inner, cone | strength |
  |------|-------|-------------|----------|
  | headlamp, low / high beam | 28 / 55 | 14, 24 / 12, 20 | 1.6 / 2.8 |
  | `high` (its own high-beam lamp) | 60 | 9, 16 | 2.8 |
  | halo rings, daytime strips, a nose strip | 5 | 45, 75 | 0.35 |
  | fog lamps / rally pods | 14 / 50 | 28, 42 / 10, 18 | 1.6 / 3 |
  | roof lamps | 55 | 12, 22 | 3 |
  | indicators | 4 | 45, 75 | 0.6 |
  | tail / brake | 3 / 6 | 40, 70 | 0.3 / 0.8 |
  | reverse | 8 | 30, 50 | 0.8 |
  | underglow (straight down) | 1.6 | 60, 80 | 0.8 |
  | roof sign / beacon (all round) | 3 / 14 | 180 | 0.4 / 1 |

  Light a road's beams by the pixel: its triangles are long, and lit at
  their corners alone a beam falls between them. A spotlight without
  shadows shines through the car in front, so on a full grid light the
  beams of the player's car and of those with an open road ahead.

  Read back from the files on every body with every lamp option:
  `packages/car_kit/test/lamp_beam_test.dart`.
- `fire`: where fires sit on the car (`seats`: the engine, the dash, the
  front, the tank's leaks, the cabin floor, every window, every wheel
  arch), in fire-rig seat space (Cars: Fire seats).

Switching, as the creator does: which lamps light for which switch is
car_kit's `CarLights.level` (headlamps on low and high beam, `high` only
on high beam, indicators while blinking on their side, tail lamps dim
with the lights on and full on the brakes, reverse, fogs, roof, the
dials with the lights or the ignition, the glow lamps with the glow; a
taxi's sign and meter and a patrol car's beacons with their own
switches, Cars: Taxi and patrol parts). A
lit lamp hides its piece and shows its `litNode`. car_kit's
`CarGlbSwitches` does it on a car read with engine3d's loader (`lights`,
`bayShown`); checked against the creator, triangle for triangle, with
everything on and the bay open, on every body plain and kitted
(`packages/car_kit/test/car_glb_data_test.dart`).

### Cars: Lamp halos

A lit lamp seen from in front at night is a bright flat patch; with its
halo it is a light. Every lamp of the kinds `head`, `high`, `fog`,
`roof`, `tail` (the brake lamp too), `reverse` and `indicator` has one,
on all nine bodies and every lamp part (pop-up lamps, halo rings, light
strips and bars): the hidden node `<lamp node>.halo`, beside
`<lamp node>.lit` under the same parent
(`packages/car_kit/lib/src/lamp_halo.dart`).

- **To use it**: show `haloNode` whenever its `litNode` is shown (by
  day a game may leave the halos off). A pop-up lamp's is under `lamps`
  (its own lid's node) and rises with it. Where a lamp has levels, scale
  the halo by the same level (`lampLevels`): dim tails, full brakes.
- **Material `halo`**, as a street lamp's (Night lighting): unlit,
  `alphaMode: BLEND`, `extras.blend: "add"`, `extras.clear`: its
  `COLOR_0` is added to what is behind it, all of it where it faces the
  view and none edge on. No picture. Seen from the side the lamp shines
  to only (not `doubleSided`). Do not write it to the depth buffer.
- **Its shape**: a round patch across the way the lamp shines, long for
  a lamp that is wider than high, laid 2 cm clear of the bodywork round
  it so no panel cuts it.
- **Its extras**: `halo: true`, `of` (the lamp's node), `lamp` (its
  kind), `centre` ([x, y, z], the car's space, as the lamp shines: a
  pop-up lamp's with the lamps up), `radius` (metres, up and down),
  `width` (from end to end), `colour` (`#RRGGBB`, the lamp's light),
  `visible: false`. A game that draws its own flare needs only these.
- **Damage**: each stage's lamp has its own
  (`light.head.right.damaged.halo`); a wrecked lamp has none.
- **What it adds**: a plain car has 10 (about 950 triangles, 21 KB), one
  with pop-up lamps, light strips and bars 14 to 17 (up to 1,720
  triangles, 35 KB). With every damage stage in the file three times as
  many (about 50 KB and 84 KB): lamps alike share one list of colours,
  normals and triangle corners. File extras `halos`: `{material, count, triangles}` (hidden, so
  not in the file's `triangles`). Only the lit ones are drawn.
- `CarGlbSwitches.halos = true` shows them with the lit lamps (off to
  start: the car as the creator draws it). Checked on the exported file
  of every body, plain and with every kind of lamp part, by
  `packages/car_kit/test/lamp_halo_test.dart`.

Every option of the Car Creator changes what this file draws (its meshes,
materials, pictures or nodes), not only the `design` in its extras.
Checked over every page's own rows by
`apps/character_creator/test/every_option_car_test.dart` and
`every_option_car_2_test.dart`: a new option that does not reach the file
fails there. The Lamps and side window rows are previews: a game switches
the lit nodes and winds the windows itself.

### Cars: Damage

Every car's .glb carries battle damage in four stages, **good**,
**beatUp** (beat up: scuffs, scratched paint, small dents, chipped
glass), **damaged** (real dents, cracked glass, cracked lamps, a bumper
hanging loose, the bonnet bent up) and **wrecked** (crumpled metal,
bare metal and rust, glass gone but for teeth in its frame, lamps dark,
a bumper half off, the bonnet buckled), for each of these parts on its
own, as the body has them:

| Part id | What |
|---------|------|
| `bumper.front`, `bumper.rear` | the bumpers, with what is fitted on them (bull bar, splitter, lip, fogs, winch, plates, diffuser, hitch) |
| `bonnet` | the bonnet; on a cab-over (Kei Truck, Kei Van), the nose panel and its grille |
| `boot` | the boot lid, hatch, tailgate or engine cover at the back, with its spoiler |
| `door.right`, `door.left` (`door.front.right`, `door.rear.left`... on four doors) | each door, with its mirror |
| `wing.front.right`, `wing.front.left`, `wing.rear.right`, `wing.rear.left` | the wings and rear quarters (a truck's bed sides), with their flares |
| `windscreen`, `window.rear`, `window.door.<door>`, `window.quarter.right` / `.left` | the glass (and the stickers on it) |
| `headlight.right` / `.left`, `taillight.right` / `.left` | the lamps (lenses, covers, brows) |
| `exhaust` | the exhaust: the stock pipe, the plain tips, quad tips, side pipes and the six tall takeyari forms, in every pipe finish. On every car that burns fuel; an electric car has none (`damagePartsFor(design)` lists a design's parts; `hasExhaustPart`) |
| `bedTop` | the bed parts (side tool boxes, a bed rack, a hard cover, a gull-wing work box), on a car that has one fitted (Cars: Bed parts) |
| `weapon.roof`, `weapon.bonnet`, `weapon.side.right`, `weapon.side.left` | the weapon on the roof, the bonnet and each side, on a car that has one fitted (Cars: Weapons) |
| `roof` | the roof, with a soft or folded top, the windscreen's header and pillars, the aerial and a cab's guard and louvres |
| `shell` | the body's sides and pillars |
| `sill.right`, `sill.left` | each sill and the skirt on it |
| `panel.front`, `panel.rear` | the panel under the lamps at the front and round the plate at the back |
| `bed` | a truck's bed: its floor, headboard and rails |
| `guard.windscreen`, `guard.rear`, `guard.side.right` / `.left`, `ram` | window armour and the front ram, on a car that has them (Cars: Armour) |
| `roofGear` | everything on the roof: rack, ladder, lamps and beacons, signs, boards, scoops, fins, decorations (Cars: Roof parts) |

`damagePartsFor(design)` lists exactly the ids a design's file has: an
open top has no roof glass, a shop box replaces the bed and what it
covers. Left out on purpose: the inside (its own setting, Cars: Interior
condition), the wheels (Cars: Tyres), the engine bay, the underside and
loose cargo. Art panels, louvres, wind deflectors and a snorkel go with
the door or wing they are fixed to. Checked on every option of every body
by `packages/car_kit/test/damage_every_piece_test.dart`.

A design keeps each part's stage in `damage` (`{"bonnet": "wrecked"}`; a
part in good condition is left out, so an undamaged car's design is as
it was). The file always holds **every stage of every part**, whatever
the design's stages:

- Each damaged look of a piece is its own node beside the good one,
  named `<piece>.<stage>` (`bonnet.wrecked`, `glass.windscreen.damaged`);
  a stage can also add pieces (`glass.windscreen.cracks.damaged`, the
  crack lines; `glass.windscreen.shards.wrecked`, the teeth left in the
  frame). A piece on a part that opens stays under that part's hinge
  node at every stage.
- Every node of a part carries `extras: {damagePart, damageStage}`. The
  stages the design does not show are hidden (`KHR_node_visibility`
  `visible: false` and `extras.visible: false`), like the lit lamps.
- The file's extras list them: `damage: {stages, labels, parts, pages,
  triangles}`. `parts` holds each part by its id: `label`, `kind`,
  `stage` (the design's), and `nodes`: the node names of each stage
  (`{good: [...], beatUp: [...], damaged: [...], wrecked: [...]}`).
  `pages` names the paint page of each stage (`car beatUp`, `car
  damaged`, `car wrecked`: the body page with that stage's scrapes,
  bare metal and rust; also in `textureSizes`). `triangles`: the hidden
  stages' triangles (not in the file's `triangles`).
- A lamp is a lamp at every stage but wrecked: each stage's lamp node
  carries its own `lamp` and `litNode`; a wrecked lamp is dark (no
  `lamp`, no lit node). In `gameData.lights` each lamp gives its
  `damagePart`, so a game can put out the lamps of a wrecked part.

**The exhaust's stages.** Beat up: dented, leaning, sooty, its finish
scuffed to bare steel in patches. Damaged: tall pipes kinked back, pipes
over the roof bent up at their front ends, side pipes hanging at one
end, tips drooped; more soot and wear. Wrecked: **broken off**: only a
stub is left on the car (`exhaust.wrecked`, capped where it broke). What
broke off is in the file too, as an object of its own for a game to
fling off:

- Its node is `exhaust.loose` (where the two sides break apart, side
  pipes, quad tips, organ pipes: `exhaust.loose.right` and
  `exhaust.loose.left`). It is the pipe in its most damaged shape (the
  kinks it had before it broke, soot, worn finish, a ragged broken end),
  closed all round, and its node stands at its own middle, where the
  pipe was on the car. It is always hidden (`extras.visible: false`,
  `extras.looseOf: "exhaust"`, with `size` and `massKg`) and is not in
  any stage's `nodes`: setting stages never shows it.
- `damage.parts.exhaust.loose`: `{stage: "wrecked", nodes, brokeAt,
  pieces}`. `brokeAt`: where each pipe broke (file axes). `pieces`: for
  each loose node its `node`, `at` (its middle on the car), `size` (its
  box) and `massKg` (a rough weight: its skin as 1.5 mm steel).
- It is also in `racing.breakOff` (Cars: Parts that come off) with a
  centre, a way to fly and its debris.
- To throw it: set the exhaust to `wrecked`, show the loose node (or a
  copy of it) and hand it to the game's physics. car_kit:
  `CarGlbSwitches.looseOf('exhaust')` gives the nodes.
- A file written without damage stages has no loose piece (a wrecked
  design's file shows only the stub; `showExhaust.node` then names
  `exhaust.wrecked`).

Checked on every body with every exhaust
(`packages/car_kit/test/pipes_damage_test.dart`): each stage its own
shape, sootier than the good pipe, off the ground and near where it
was; wrecked leaves a stub and a closed loose piece centred on its own
middle; in the file every stage switches and the loose piece stays
hidden. Review sheets: `packages/car_kit/tool/japan_sheet_test.dart`
SHEETS=pipesDamage,pipesLoose.

To set a part's stage in a game: show the node names under its stage in
`damage.parts.<id>.nodes` and hide the other stages' names (a lit lamp:
show its stage's `litNode` instead, as with the lights). car_kit's
`CarGlbSwitches` does it on a car read with engine3d's loader:
`damageParts`, `damage = {'bonnet': DamageStage.wrecked, ...}` (every
part not named goes back to good), `setDamage(part, stage)`; the lights
switch with it. Checked on every body plain and kitted
(`packages/car_kit/test/damage_test.dart`): every part listed at every
stage, the whole car at each stage switched in the file draws the same
meshes in the same places as that design's own file and the creator's
model, each part alone at each stage draws what the creator draws, and
back to good the car is as it was; damage stays on the car (nothing
through the ground or flung off) and a wrecked lamp is dark. Review
sheets: `packages/car_kit/tool/damage_sheet_test.dart` (MODE=whole,
parts, mixed; KIT=true). The stages make the file bigger: about
1.2-1.8 MB plain and 1.9-2.5 MB kitted.

**Without damage** (the Save menu's "Damage stages in .glb" off, setting
`carGlbDamage`; car_kit's `exportCarGlb(model, damage: false)`; on by
default): the file holds only the stages the design is set to, drawn as
the creator draws them, and nothing to switch: no hidden stage nodes, no
`damagePart` / `damageStage` node extras, no `extras.damage`, and a
stage's page (`car damaged`...) only where a painted piece is at that
stage. The same goes for tyres: only the state each wheel is set to is
in the file (Cars: Tyres). A car in good condition is then the file it
was before damage existed but for the tyres' data (`extras.tyres` and
the wheels' `tyreWheel` / `tyreState`; about 0.35 MB plain, 0.6 MB
kitted). A damaged
part's pieces keep their stage names (`bonnet.wrecked`), and in
`gameData.lights` each lamp names the node shown
(`light.head.right.damaged`, its lit node
`light.head.right.damaged.lit`; a wrecked lamp has no `litNode`: it is
dark) and no `damagePart`. `CarGlbSwitches`
reads such a file as having no damage parts (`damageParts` empty;
`damage` and `setDamage` change nothing). Checked on every body plain
and kitted, good, mixed and wrecked (`damage_test.dart`, "without
damage"): it draws exactly what the file with every stage draws at the
design's stages, lights off and every light on, and every lamp's node
is in it. The Game pack writes cars with every stage.

### Cars: Show exhausts

Eight exhausts beyond the plain tips, each on every body (slot
`exhaust`): `quad` (four tips), `sidePipes` (a pipe hung along each
sill), and the tall takeyari pipes: `takeyari` (raked back),
`takeyariTall` (upright), `takeyariCross` (crossed behind the tail),
`takeyariRoof` (up the tail and forward over the roof),
`takeyariZigzag` (a lightning bolt up the rear corner) and
`takeyariOrgan` (stepped pipes leaning out from both corners), and
`takeyariSingle` (one straight pipe up from the tail's corner, past the
roof). A plain tip more: `centre` (a wide flat tip in the middle of the
tail and a pair of round tips either side of it, between a diffuser's
fins where one is fitted; node `exhaust`; it refuses the tow hitch,
whose receiver is where its middle tip comes out). The slot
`pipeFinish` sets how they are finished: `chrome` (bright, blued toward
the mouth), `painted` (the accent colour) or `black`. They are laid
round the car as built: clear behind whatever bumper is fitted, outside
a skirt or a flare, over a roof rack. An electric car has none.

In the file the pipes are the node `exhaust` (one mesh), and the file's
extras carry `showExhaust: {id, finish, node, markers}`:

- `node`: the node shown (`exhaust`; at a damage stage of a file
  written without damage stages, that stage's node).
- `markers`: what the pipes do not go well with, for a game to read
  (nothing is locked out): `pipesBehindTailgate` (tall pipes stand
  behind a hatch or tailgate that opens against them) and
  `pipeBesideSlidingDoor` (the lightning pipe beside a sliding door).
- Tall pipes reach past the body: up to 0.34 m behind the tail and
  0.5 m over the roof (car_kit's `pipeBehind`, `pipeOver`); the node's
  own bounds give the real size for a collision box.

Side pipes and a step bar or rock sliders want the same place along the
sill: the creator says so and keeps one. `tailPipeAt(mounts)` (car_kit)
gives where the stock tail pipe ends. They take battle damage (Cars:
Damage, `exhaust`). Checked on every body
(`packages/car_kit/test/pipes_test.dart`, the eight pipe cars of
`show_truck_flush_test.dart`); review sheet:
`packages/car_kit/tool/japan_sheet_test.dart` SHEETS=pipes.

### Cars: Nose parts

Four slots of parts hung on the front bumper, each on every body and
with whatever front bumper is fitted (they are laid against the nose as
built):

- `chin`: `splitter` (a thin blade on two bright rods), `deppa` (a long
  flat shelf), `deppaPoint` (a shelf drawn to a point), `jaws` (two open
  scoops), `tusks` (two blocks with a bright tusk each) and `billboard`
  (a board across the nose with the sign board's words on it: the
  `sign` slots' text and colours).
- `canards`: `single` or `twin` small wings on each front corner (on a
  nose too short before the wheel they sit above the arch).
- `oilCooler`: `front` (a cooler before the bumper, its two lines
  looping into the nose) or `pipe` (a short bright pipe sticking out of
  the bumper beside the plate, dark in its mouth); node `cooler.oil`.
- `noseSpare`: `nose` (a spare wheel carried on the nose above the
  bumper).

In the file: the nodes `chin` (with `chin.rods`, `chin.dark`,
`chin.tusks` or `chin.words` by form), `canard.right`, `canard.left`,
`cooler.oil`, `spare.nose` and `spare.nose.post`; and `cooler.show`,
the show intercooler (below). The file's extras
carry `noseParts: {chin: {id, reach, nodes}, canards: {id, nodes},
oilCooler: {id, nodes}, showIntercooler: {id, inGrille, nodes},
noseSpare: {id, nodes}, damagePart}` (only what is fitted).

The show intercooler: an `intercooler` of `front` (engine slots) on a
body whose engine is not in front (`gameData.drivetrain.enginePlace`
other than `front`: Kei Truck, Kei Van, Micro Van, Roadster, Gullwing
Coupe, Retro Coupe) is not built in the bay: it is the node
`cooler.show`, a core out on the nose (hung before the bumper, or in
the grille's slot when `grille` is `intercooler`: `inGrille`) with two
thick hoses looping down ahead of the bumper and back under the car
(on a chin spoiler they lie on it). Its bounds are part of the nose
for a collision box. Where the engine is in front the front-mount is
`engine.intercooler` in the bay, as before. `gameData.engine.intercooler`
is `front` either way. `reach` is how far the chin stands ahead of the bumper's
foot in metres (0.1 to 0.38); the nodes' own bounds give the real size
for a collision box and the ground clearance under a chin.

They take battle damage with the front bumper they hang from
(`damagePart: bumper.front`): each has that part's beatUp, damaged and
wrecked nodes (`chin.wrecked`...), switched with it by `setDamage`.

Checked on every body (`packages/car_kit/test/nose_mods_test.dart`, the
six nose cars of `show_truck_flush_test.dart`); review sheet:
`packages/car_kit/tool/japan_sheet_test.dart` SHEETS=nose.

### Cars: Show wings

Seven wings in the `wing` slot beyond the lips and GT wings, each on
every body: `itappane` (a flat plank on two low risers), `whaleTail` (a
wide tray between two fins), `tallUpright` (a blade between tall end
plates), `sharkFin` (a blade on two swept fins), `goalPost` (two posts,
a plank across), `butterfly` (two tall panels leaning out and back) and
`stands` (a big blade on tall braced stands). A show wing stands on
what the body has: its deck (boot lid or hatch top, any width), a
pickup's bed rails, or the roof's back end over side-hung back doors.
The aero finish (`aeroFinish`) colours it like the other wings.

In the file: the nodes `rearWing.show` and, where it has stands,
`rearWing.show.legs`. The file's extras carry `showWing: {id, rise,
nodes, on, liftsWith, damagePart}`:

- `rise`: how far it stands over what it is on, in metres (0.09 to
  0.64); the nodes' bounds give the real size for a collision box.
- `on`: `deck`, `bedRails` or `roof`.
- `liftsWith`: the mover it swings with, the lid most of the deck under
  its feet is part of (`hatch` on a liftgate or boot lid, `engineCover`
  on the Retro Coupe, whose rear engine's lid is its tail; null where
  it stands still: on the Roadster and the Gullwing Coupe the engine's
  cover is ahead of the tail it stands on, and on a bed's rails or a
  roof's end). On a lid the whole wing sits behind the hinge, so it clears
  the roof and the back window when the lid is open.
- `damagePart`: `boot`. The wing has the boot's (or tailgate's) beatUp,
  damaged and wrecked nodes and is switched with it by `setDamage`.

Checked on every body (`packages/car_kit/test/show_wings_test.dart`,
the four wing cars of `show_truck_flush_test.dart`); review sheet:
`packages/car_kit/tool/japan_sheet_test.dart` SHEETS=wings.

### Cars: Side parts

On every body:

- `overfenders` has three more: `box` (big square flares on all four
  wheels; arches 0.08 m wider for the wheel fit; where a door's foot
  lies over part of an arch, as on the Micro Van, the flare keeps under
  the door there so the door opens clear of it), `fatRear` (swollen
  arches on the rear wheels only) and `skirts` (a cover over each rear
  arch, down past the hub). The rear-only ones widen nothing for the
  wheel fit. Nodes: `flare.<front|rear>.<right|left>` as for the other
  flares.
- `mudFlaps`: `black` or `painted` (longer, the body's colour). Nodes
  `flap.<front|rear>.<right|left>`, hung under the body behind each
  wheel.
- `sideMoulding`: `rub` (black) or `chrome`: a strip along each side
  between the arches. `sidePanels`: `ribbed`: pressed ribs along the
  lower sides. Both are in lengths, one per panel: `moulding.<door
  id>` / `ribs.<door id>` on a door (a child of that door's node: it
  opens and slides with it) and `moulding.<front|rear>.<side>` /
  `ribs.<front|rear>.<side>` on the fixed panels.

The file's extras carry `sideParts: {mudFlaps: {id, nodes},
sideMoulding: {id, nodes}, sidePanels: {id, nodes}}` (only what is
fitted). Each piece takes battle damage with the panel it is on (a
door's with that door, the rest with the front or rear wing): it has
that part's beatUp, damaged and wrecked nodes.

Checked on every body (`packages/car_kit/test/side_parts_test.dart`,
the three side cars of `show_truck_flush_test.dart`); review sheet:
`packages/car_kit/tool/japan_sheet_test.dart` SHEETS=sides.

### Cars: Roof parts

Four slots, on every body's roof (Parts, Aero, Roof):

- `roofShow`: `hornFins` (sculpted fins swept up off the roof's back
  corners, horns over the windscreen's, in the body's colour),
  `spikeCrown` (rows of spikes and fins all over the roof, two chrome
  devil horns in front), `mirrorBall` (a mirror ball on a post),
  `airHorns` (a row of five chrome trumpets), `hornRack` (a frame of
  coloured trumpet horns across the roof's back) and `rollCage` (an
  outside roll cage: three tube hoops over the roof on feet, a rail
  along each edge, a stay down each windscreen pillar; in the trim
  colour). Nodes `roof.fins`;
  `roof.crown` + `roof.crown.horns`; `roof.ball.post` + `roof.ball`;
  `roof.horns`; `roof.hornRack` + `roof.hornRack.horns`; `roof.cage` +
  `roof.cage.stays` (the stays keep to their pillars when the cage is
  damaged: only their tops bend with it).
- `roofPoles`: `flags` (two flags on tall poles: a chequered one and a
  bolt), `whips` (two tall whip aerials bent back, a ball on each tip)
  or `radio` (three radio masts, two with coils). Nodes `roof.poles`,
  `roof.poles.flags`, `roof.poles.tips`. They stand at the roof's
  edges, so they go with anything else on the roof.
- `roofLoad`: `pod` (a long white roof box), `luggage` (two leather
  cases and a duffel), `kayak`, `surfboard` (two boards, fins up),
  `tentBox` (a roof tent folded in its hard-lidded box) or `boards`
  (two ribbed recovery boards, red on yellow),
  each lashed on two bars. Nodes `roof.load.bars` and `roof.load`.
- `sunVisor`: `visor` (a peak over the windscreen, the body's colour)
  or `litSign` (a lit sign box there). Nodes `visor.sun`, or
  `visor.sign` and `light.sign.visor`.

One thing stands in the roof's middle: a `roofShow` part or a
`roofLoad` is refused (repair takes it off) with a roof rack, a taxi or
patrol sign, a sign board, a gear sculpture, the other of the two, a
bonnet scoop a bonnet-less body carries on its roof, or a back fit that
reaches over the roof. Poles and the visor go with all of them.

The lit sign's words are the car's `sign` text (`texts.sign`, the same
words as a sign board's), on the cabin page's sign tile; it is the lamp
`light.sign.visor` on the switch `sign`, lit in the lit pages like the
other signs.

The parts with their own colours use one more picture, the image
`room:car_roof_show` in the .glb.

The file's extras carry `roofParts: {roofShow: {id, nodes}, roofPoles:
{id, nodes}, roofLoad: {id, nodes, keepsShut}, sunVisor: {id, nodes,
words, lamp, lampSwitch}, damagePart: 'roofGear'}` (only what is
fitted). `roofLoad.keepsShut` lists the doors a load keeps shut: doors
that open up over the roof (the Gullwing Coupe's two) would swing
through it, so a game leaves them shut while the load is on; empty on
every other body.

All of them take battle damage as one part, `roofGear` ("Roof parts"
on the Damage page): beat up they lean, damaged they are knocked over
and bent, wrecked they are crushed down on the roof. The racks and
signs that were there before do not take damage of their own.

Checked on every body (`packages/car_kit/test/roof_parts_test.dart`,
the roof cars of `show_truck_flush_test.dart`,
`body_parts_flush_test.dart`); review sheets:
`packages/car_kit/tool/japan_sheet_test.dart` SHEETS=roof.

### Cars: Bed parts

One slot, `bedTop` ("Bed parts", Special, Bed parts), on every body
(`packages/car_kit/lib/src/parts/bed_gear.dart`, built by
`bed_gear_build.dart`):

| `bedTop` | Name | What |
|----------|------|------|
| `toolBoxes` | Side tool boxes | a long tread-plate box along each side, a lid on top, two latches on its outer face. Nodes `bedTop.boxes`, `bedTop.boxes.lid`, `bedTop.boxes.latches` |
| `bedRack` | Bed rack | a black square-tube frame: posts on foot plates, a rail along each side at the top, bars across. Node `bedTop.rack` |
| `hardCover` | Hard bed cover | a hard black cover, a raised middle with a vent at its front. Nodes `bedTop.cover`, `bedTop.cover.hump` |
| `workBox` | Gull-wing work box | a tall box in the body's colour: a roof, a front and a back wall, a sill each side and, over each sill, the side itself as a part that opens; dark inside. Nodes `bedTop.box`, `bedTop.box.inside`, `bedTop.box.seal`, and on each side's hinge node `bedTop.wing.right` / `bedTop.wing.left` the side (a node of the same name), `bedTop.wing.<side>.inside` and `bedTop.wing.<side>.latches` |

Where each stands depends on the body (`bedPlaceOf(mounts)`, the file's
`bedParts.place`):

- `bed` (the Kei Truck): on the bed's sides. The boxes lie along the
  sides, a little out over them and most of each box over the bed; the
  rack's posts stand on the sides and its top is as high as the cab's
  roof; the cover lies over the whole bed from the tailgate's top to the
  front wall; the work box stands on the sides over the whole bed, its
  top a little over the cab's roof, its floor the bed's own.
- `deck` (the Retro Coupe, the Roadster, the Gullwing Coupe): the same
  part made for the boot or the tail's deck behind the cabin: two small
  boxes along its edges, a low rack over it, a cover following it, a
  smaller box on a skirt that follows it. On a lid that opens they ride
  on it (under its node; `bedParts.ridesOn` names it, and the work
  box's sides are hinge nodes on that lid's node, `on` in their
  extras). A lid opens only as far as what is on it keeps 3 cm off the
  back glass (the Retro Coupe's short boot lid stops short with the
  work box on it, about 51 degrees in place of 68): its `openAngle` in
  the file is that angle (car_kit's `clearLoadedLids`; checked by
  `bed_parts_test.dart`).
- `roof` (the Hot Hatch, the Kei Van, the Kei 4x4, the Micro Van, the
  Tall Wagon, whose tail's top is the roof's end): on the roof's back
  half, the same way.

Nothing is refused for fit: every part goes on every body. One at a
time, and with what has its place (the creator greys it out with the
reason; repair takes it off): on a bed, the cover and the work box take
the whole bed (no load in it: `backFit`), and no part goes with a load
that lies over the bed's sides (tarp, canopy, shop box, firewood,
lumber, hay); a show wing on the bed's rails is in their place, and the
rack and the work box reach where a wing on the cab's roof stands. On a
deck, a wing has the place. On a roof, everything that has the roof's
middle (a rack or basket, a taxi or patrol sign, a sign board, a gear
sculpture, roof show parts, a roof load, a scoop on the roof, a back
fill over the roof), the poles on its back corners and a show wing.

The work box's sides are parts that open, written like doors: each a
node at its hinge along the box's top edge with `extras: {opens: true,
axis, openAngle}` (`openAngle` 1.396 radians, 80 degrees: turn the node
about `axis` by `openAngle` times how far open, 0 shut to 1 open; each
lifts outward). In car_kit the pose keys are the same names, and
`CarPose.allOpen` has them.

The parts not in the body's own paint use one more picture, the image
`room:car_bed_gear` in the .glb (tread plate, the cover's black,
powder-coated tube, rubber, latches, the vent, the box's dark inside).
The work box's painted pieces are on the body's page in its paint and
finish.

The file's extras carry `bedParts: {id, place, nodes, opens (the work
box's two hinge nodes), ridesOn (a lid, when on one), damagePart:
'bedTop'}`; the design's `parts.bedTop` is in `extras.design`.

They take battle damage as one part, `bedTop` ("Bed parts" on the
Damage page): beat up they are knocked a little askew and dented,
damaged they lean and sag, wrecked they are caved in and skewed (over
a bed the middle sinks down into it; over a roof or a boot never
through the skin under it), their foot where it was and never higher
than they stood. Every stage of every piece is in the file
(`<piece>.<stage>`, Cars: Damage); a side of the work box keeps its
stages under its hinge node.

Checked on every body, read back from the .glb
(`packages/car_kit/test/bed_parts_test.dart`; the drawing order:
`bed_parts_flush_test.dart`); review sheets:
`packages/car_kit/tool/japan_sheet_test.dart` SHEETS=bed.

### Cars: Weapons

Three slots and a finish, on every body (Weapons;
`packages/car_kit/lib/src/parts/weapons.dart`, built by
`weapons_build.dart`). A shuffle of everything leaves them off.

| Slot | Option | What |
|------|--------|------|
| `roofWeapon` | `heavyGun` | a heavy machine gun on a post in a ring, a belt from its ammunition box |
| | `twinGuns` | two belt-fed machine guns on one crossbar, turning as one |
| | `turret` | a low armoured turret, a short thick cannon |
| | `rocketRack` | two boxes of four rockets either side of a post; on a narrow roof (Gullwing Coupe, Micro Van, Retro Coupe) one box of six |
| | `doubleCannon` | two big-bore cannons on a cluttered breech |
| `bonnetWeapon` | `minigun` | a six-barrel gun on four feet in the middle |
| | `twinMiniguns` | one on each side |
| | `missiles` | four finned missiles on a rail at each side |
| `sideWeapon` | `doorGuns` | a machine gun under each front window, on the door |
| | `wingGatlings` | a six-barrel gun on an arm out from each front wing |
| `weaponFinish` | `gunmetal`, `olive`, `scrap`, `painted` | what they are finished in; `painted` takes the colour `weaponPaint` |

Each is stood on the finished car as it is, whatever else is on it. A
cab over its wheels (Kei Truck, Kei Van) has no bonnet: the bonnet's
stand on a shelf on its nose under the windscreen, and the wing gatlings
hang off its roof's front corners, over the doors. With the open top the
roof's stand on a post through the cabin.

`extras.weapons` is a list, one entry a gun (a pair is two entries),
only on a car that has any. All places are in the file's axes, metres:

| key | meaning |
|---|---|
| `id`, `label`, `slot`, `finish` | the option it is, its name, its slot, its finish |
| `mount` | its nodes' stem: `weapon.roof`, `weapon.bonnet` (a pair: `weapon.bonnet.right` / `.left`), `weapon.side.right` / `.left` |
| `nodes` | its joints' nodes: `yaw` (turns), `pitch` (tilts, under `yaw`), `spin` (a six-barrel gun's barrels, under `pitch`). At rest none is turned and it points straight ahead |
| `pivots`, `axes` | where each joint is on the car, everything shut, and the axis to turn its node about: positive turns to the car's left, tilts up |
| `limits` | `yaw` and `pitch`, each `[least, most]` in radians: anywhere in both at once, the gun and its line of fire clear the car as it is with everything shut. `[-3.14, 3.14]`: all the way round. Suggestions: a game may turn it less, or more |
| `muzzles` | where each shot leaves: `node` (the joint it moves with), `at` and `direction` in that node's space, `bore` (across), and `onCar`, the point on the car at rest. A rack's or a rail's: one a rocket, in the rockets' order |
| `ejects` | where empty cases come out: `node`, `at`, `direction` |
| `rockets` | each rocket as its own `node` (its origin its middle), `at`, `direction`, `length`, `onCar`: hide the node and launch a copy from there, or move the node itself |
| `pieces` | every node of it with a mesh |
| `ridesOn` | the part that opens it is on (`door.right`, `bonnet`, `top.lid`): its `yaw` node is under that part's node and goes with it. A bonnet with a gun on it opens only as far as the gun clears the windscreen: its `openAngle` in the file is that angle |
| `damagePart` | its damage part (Cars: Damage) |
| `markers` | something else fitted that it stands through here: `code` `weaponInto`, `level` `yellow`, the `node`, a `text`. Empty: nothing does. Nothing is refused |

To aim one: rotate the `yaw` node about `axes.yaw` and the `pitch` node
about `axes.pitch`, each from no rotation; spin `spin` about `axes.spin`
while it fires; the world transform of a muzzle's `node` times `at` is
where the shot starts. A joint's node has `extras: {joint: 'yaw' |
'pitch' | 'spin', axis}` and no `opens`.

How it fires, how much it carries and what it does are the game's: the
file has none of it. Sounds and muzzle flashes are not here either.

They take damage a gun or a pair at a time: beat up knocked askew,
damaged leaning with the barrel bent, wrecked crushed down on the mount
with the barrel drooped, scorched; every stage hangs from the same joint
as the piece it is of. They come off in a wreck (Cars: Parts that come
off). Blood, mud and bullet holes land on them as on the rest of the
outside. They are drawn from one more picture, the image
`room:car_weapons_<finish>`.

Checked on every body, every option, read back from the .glb
(`packages/car_kit/test/weapons_test.dart`); review sheets:
`packages/car_kit/tool/weapons_sheet_test.dart`.

### Cars: Derby parts

Three slots, on every body (Derby;
`packages/car_kit/lib/src/parts/derby.dart`, built by
`derby_build.dart`). A shuffle of everything leaves them off.

| Slot | Option | What |
|------|--------|------|
| `bonnetStacks` | `two` | two thick exhaust stacks up through the bonnet |
| | `four` | a row of four short open pipes |
| | `eight` | two rows of four |
| `numberBoard` | `flat` | the race number on an upright board on the roof, on both sides |
| | `frame` | two boards leant together, the number on each |
| | `octagon` | an eight-sided board, on both sides |
| `bonnetChains` | `corners` | a heavy chain over each front corner of the bonnet |
| | `three` | those and a third right across |

The stacks stand on the panel over the engine: the bonnet, or the lid at
the back on the Roadster, the Gullwing Coupe and the Retro Coupe. The Kei
Truck and the Kei Van have no bonnet: their pipes come out of the nose
panel and turn up in front of the windscreen, and the chains go over the
nose panel.

`extras.derby` is there only on a car with any, a key for each fitted:

| key | meaning |
|---|---|
| `stacks` | `id`, `nodes`, `mouths`, `ridesOn` (the lid they lift with; none on a cab-over), `damagePart` (`bonnet`, `boot`), `markers` |
| `stacks.mouths` | each pipe's open end, as a gun's `muzzles`: `node` (the lid it moves with; null: the car), `at` and `direction` in that node's space, `bore` (across), `onCar` (on the car, everything shut). Flames and smoke are the game's: none are modelled |
| `numberBoard` | `id`, `nodes`, `number` (the words on it), `damagePart` (`roofGear`), `markers`. The number is the design's text `number`, its colours the design's `number1` (the board) and `number2` (the numerals) |
| `chains` | `id`, `nodes`, `ridesOn` (`bonnet`; none on a cab-over, whose nose does not open), `damagePart` (`bonnet`) |

A lid with stacks on it opens only as far as they clear the car: its
`openAngle` in the file is that angle. The chains'
links (`derby.chains.links`) are the bonnet's child: they go up and
shake with it, their ends hanging free, however far it opens. Their
bolts (`derby.chains.bolts`) stay on the car.
`markers`: something else fitted that they stand through, `code`
`derbyInto`, `level` `yellow`, the `node`, a `text`.

They dent and come off with the damage part they belong to (Cars:
Damage), and are drawn from one more picture, `room:car_derby`.

Checked on every body, read back from the .glb
(`packages/car_kit/test/derby_test.dart`); review sheets:
`packages/car_kit/tool/weapons_sheet_test.dart` with `SLOT=derby`.

### Cars: Show lamps

Three slots, on every body (Parts, Lamps):

- `dayLights`: `ledStrips` (a strip of white diodes under each
  headlamp) or `halo` (a ring of white light round each headlamp, on
  the lamp's face). Nodes `light.day.<right|left>` (the lit lens) and
  `lamp.day.<right|left>` (its body). A halo ring is refused with
  pop-up headlights (the lamps are in their boxes).
- `noseStrip`: `lightStrip` (a thin strip of light from lamp to lamp)
  or `lampBand` (a tall fluted lamp band from lamp to lamp). Nodes
  `light.strip...` and `lamp.strip...`. Or `redLamps`: two round red
  lamps on the nose between the headlamps (a fire or rescue van's):
  their black cups `lamp.beacon.right.front`, `lamp.beacon.left.front`
  and their lenses `light.beacon.right.front`, `light.beacon.left.front`
  (a mover's id after it where they lie on a panel that opens), lamps
  of kind `beacon` with side 1 / -1: they light and flash with the
  beacons' switches (`beacon`, `beaconLeft`, `beaconRight`, Cars: Taxi
  and patrol parts), in the beacons' colours (`beacon` left, `beacon2`
  right), and `gameData.service.beacon` lists them (with no roof light
  their pattern starts as `alternate`). Their entry in `lampParts` has
  `lampSwitch: 'beacon'`.
- `rearBar`: `lightBar` (a red bar of light between the tail lamps) or
  `louvres` (slats in the body's colour between them). Nodes
  `light.bar...` and `lamp.bar...`, or `louvre.tail...` (its dark back)
  and `louvre.tail.slats...`.

The strips and bars are laid on the body's face in lengths. Where the
number plate is in the way they run either side of it (`.a`, `.b` in
the node's name), and a length lying on a panel that opens is a child
of that panel's node and opens with it (the mover's id ends its name,
`light.bar.a.hatch`).

Lamps: `light.day.*` and `light.strip*` light with the headlamps (the
`beam` switch); `light.bar*` is a tail lamp (dim with the lights on,
bright on the brakes). Their lit looks are on the lit page like every
other lamp's.

The file's extras carry `lampParts: {dayLights: {id, nodes,
lampSwitch, damageParts}, noseStrip: {...}, rearBar: {...}}` (only what
is fitted). `damageParts` maps each node to the damage part it goes
with: `bumper.front` or `bumper.rear`, or the lid's part for a length
on a panel that opens (`boot`, `bonnet`). Each has that part's beatUp,
damaged and wrecked nodes.

Yellow lamps and clear covers were there already (`lightCovers`:
`yellow`, `clear`; `fogLamps`: `roundYellow`). Added: `lightCovers`
`smoked` (dark smoked covers over the headlamps, nodes
`cover.head.<side>`, clear in the smoked lens colour) and `fogLamps`
`squareYellow` (two near-square yellow pods, about 12 by 10 cm, standing
7 cm out on the bumper, a thin chrome rim round each lens,
nodes `fog.<side>` and `light.fog.<side>`, lamp `fog`, lit yellow).

Checked on every body (`packages/car_kit/test/lamp_parts_test.dart`,
the two lamp cars of `show_truck_flush_test.dart`,
`body_parts_flush_test.dart`); review sheet:
`packages/car_kit/tool/japan_sheet_test.dart` SHEETS=lamps.

### Cars: Slot mags, wire wheels, bus mirrors, mesh window guard

- `rim` has two more: `slotMag` (five broad arms with a slot between
  each two, the brakes showing through) and `wire` (a wire wheel: 44
  thin spokes crossing twice round a small cap, a dark back behind
  them). They take every rim finish, size, width and tyre like the
  other rims, and are in the wheel nodes as every rim is (`wheel.*`).
- `mirrors` has one more: `bus` (tall chrome mirrors on two long
  stalks, standing well out and forward of the doors). Nodes
  `mirror.right` and `mirror.left`, children of their doors: they open
  with them and are damaged and thrown off with them like the other
  mirrors (Cars: Parts that come off). Where the body's mirrors stand
  on the wings (the Retro Coupe), a mirror, of any kind, now takes
  damage with its front wing (`wing.front.<side>`); before it took
  none.

- `louvres` (the rear window) has one more: `mesh` (a guard: a steel
  frame of bars standing 3 cm off the back glass, in the aero finish).
  Node `louvres`, as the slats are: on the hatch or boot it opens with
  it and takes its damage (`boot`); over a cab's back window (the Kei
  Truck) it is fixed and takes none, as the slats there.

Checked on every body (`packages/car_kit/test/wheel_mods_test.dart`,
`wheels_test.dart`, `aero_test.dart`, `face_extras_test.dart`, `wheel_flush_test.dart`,
`kit_flush_test.dart`, `body_parts_flush_test.dart`); review sheets:
`packages/car_kit/tool/japan_sheet_test.dart` SHEETS=wheels,guard.

### Cars: Armour

Design slots (the creator's Armour category; all `none` to start, and a
shuffle of everything leaves them as they are). Every option is on all
nine bodies, shaped to each:

| Slot | Options | Nodes |
|---|---|---|
| `armourDoors` | `bolted`, `scrap`, `spiked` | `armour.door.<door>`, one a door |
| | `riveted`, `shields`, `junkyard`, `mail`, `knight`, `samurai`, `dragon`, `royal` (whole doors) | `armour.whole.door.<door>` |
| `armourBonnet` | `plate`, `slotted` | `armour.bonnet` (Kei Truck, Kei Van: on the nose panel) |
| | the same (a whole bonnet, or nose panel) | `armour.whole.bonnet` |
| `armourBumpers` | `riveted`, `junkyard`, `mail`, `knight`, `samurai`, `dragon`, `royal` | `armour.whole.bumper.front`, `armour.whole.bumper.rear` |
| `armourScreen` | `mesh`, `bars`, `slats`, `slit` | `armour.windscreen` |
| `armourSides` | the same | `armour.window.door.<door>`, and `armour.side.right` / `.left` over the windows behind the doors |
| `armourRear` | the same | `armour.rear` (twin rear doors: `armour.rear.right` and `.left`) |
| `armourRam` | `scoop`, `cage` | `armour.ram` |
| `armourTyres` | `studs`, `spikes`, `both` | in the wheel's own nodes, at every tyre state (Cars: Tyres) |
| `armourWheels` | `riveted`, `shields`, `junkyard`, `mail`, `knight`, `samurai`, `dragon`, `royal` | a cover over each rim, in the wheel's own nodes, at every tyre state |
| `armourArms` | `spanners`, `pistons`, `wheel`, `ram`, `hound`, `plain` | the coat of arms on a bonnet of `shields` |
| `armourFinish` | `steel`, `rust`, `black`, `olive`, `paint`, `iron`, `bronze`, `lacquer`, `silver`, `gold`, `crystal` | the material of all of it |
| `armourDoorsMetal`, `armourBonnetMetal`, `armourWindowsMetal`, `armourRamMetal`, `armourBumpersMetal`, `armourWheelsMetal` | `same`, or a material | one group in a material of its own |
| `armourTrim` | `match`, or a material | rims, rivets, bosses and arms |
| `armourColour` | `own`, `dyed` | dyed: the design's `armour` colour |

- **Whole pieces.** `armour.whole.*` is the car part itself, made of
  armour: the painted outside of the door, bonnet, nose panel or bumper is
  not in the file, and what is behind it (a door's window frame and door
  card, a bumper's ends) still is, under the part's own name.

- **Hinges.** A door's plates and its window's guard are children of the
  door's hinge node and the bonnet's plate of the bonnet's, so they open
  with them; a rear guard goes with the hatch when its glass does. A door
  window that winds down leaves its guard up.
- **`extras.armour`** (absent without armour): `{finish, pieces}`. Each
  piece: `id`, `slot`, `option`, `label`, `covers` (the damage parts it
  lies in front of, Cars: Damage), `nodes` (its good nodes), `damagePart`
  (the part whose stages it follows) and `opensWith` (the moving part it is
  on; absent when fixed). Also `set` (`junkyard`, `riveted`, `chainmail`,
  `shieldWall`, `knight`, `samurai`, `dragon`, `royal`: the family it was
  drawn for), `grade` (1 to 8, the set's place from the
  plainest to the grandest), `material` (with `trim` and `colour`, `#RRGGBB`,
  when they are chosen), `kg` (a rough weight: its faces in that material),
  `replaces: true` on a whole piece (no painted part is left under it) and
  `arms` on a bonnet of shields. A game hangs its own unlocks, prices and
  strengths on these. A wheel's (`armour.wheel.<wheel>` for studs and spikes,
  `armour.cover.<wheel>` for a cover, `kg` for that one wheel) has `wheel`,
  the wheel's nodes, and covers nothing. There are no armour values: how
  much a plate stops, and whether it must go before what it covers can be
  hurt, is the game's.
- **Damage.** Door and bonnet armour is in its door's or the bonnet's part
  and has a node at each of its stages; when that part comes off, so does
  the armour. The rest are parts of their own in `extras.damage.parts`:
  `guard.windscreen`, `guard.rear`, `guard.side.right`, `guard.side.left` and
  `ram`, so a game can bend a guard and leave the glass behind it whole.
- **The front plate** moves onto the ram (`plate.front`, its place only).
- **The wheels.** Studs stay within the tyre's own radius, so
  `gameData`'s wheel radius and width are the bare wheel's; a hub spike
  reaches about 8 cm out past the tyre. A flat tyre keeps its studs, a
  bare rim has the spike and the cover only. Studs and spikes are always
  steel; the covers' metal is painted on the car's own body picture.
- **Picture**: 128 x 128, `room:car_armour_<finish>` (as the car:
  `room:car_armour_paint_<rrggbb>`; other rims or a dye add their own
  ending). One for all of it, and one more for each group in another
  material.
- **Sets** are only ready-made choices for these slots (`armourSets` in
  `packages/car_kit/lib/src/parts/armour.dart`); a file says what is on the
  car, piece by piece.

Checked on every body (`packages/car_kit/test/armour_test.dart`); review
sheets: `packages/car_kit/tool/armour_sheet_test.dart` (MODE=doors, bonnet,
screen, sides, rear, ram, tyres, finish, damage, open, full, sets, shields,
arms, materials).

### Cars: Interior condition

The inside of every car has four conditions, like the damage stages
outside: **likeNew** (like new, or renovated), **used** (a shiny worn
patch where the driver sits and on the driver's outer bolster, light
stains on the passenger and rear seats and the carpet, a scuffed driver's
mat, a little faded), **worn** (plainly faded and grubby, a split seam on
the driver's cushion and bolster, the dash top cracked, two heater knobs
and the glovebox catch gone, dirty floors, a stained roof lining, the
door cards kicked and their armrests worn) and **wrecked** (that, plus
smoke: everything darker, the roof lining most; a burn and tears with
the foam showing in the seats, the stereo pulled out leaving its wires, a
cracked screen and gauge, the driver's mat worn through, a door card torn
at a corner, and the front passenger's backrest broken, flopped back where
there is room behind it). It covers every seat and every seat cover
(each cover wears its own way: leather and vinyl crease and crack, cloth
goes bare and pills, fur mats), the steering wheel, the mats, the dash,
the cabin's floor, sides and roof lining, the door cards and the soft
things filling the back. A design keeps it in its `interiorWear` part
(the creator's Interior > Condition page; like new to start).

The file always holds **every condition** (unless the Save menu's
"Damage stages in .glb" is off: then only the design's, nothing to switch):

- Each piece that wears has a node at each condition: its own name at
  like new, `<piece>.wear.<stage>` for the others (`seat.front.right.wear.worn`,
  `dash.wear.wrecked`), in the same place under the same hinge (but the
  broken backrest). Each carries `extras.wearStage` and (not like new)
  `wearOf`: the piece it is a version of. The ones the design does not
  show are hidden (`KHR_node_visibility` and `extras.visible: false`).
- The door cards: at used, worn and wrecked, a card laid a finger inside
  each door's own card, on the door's hinge, for each of the door's damage
  stages (a wrecked door's card is dented with it):
  `door.right.card.worn` (on the good door), `door.right.card.worn.wrecked`
  (on the wrecked one). Each carries `doorCardOf` (its door) and `onDamage`
  (the door's stage it fits). Show the one for the condition and the
  door's damage stage now; none at like new.
- Each condition has its own page, `cabin used`, `cabin worn`, `cabin wrecked`
  (in `textureSizes`).
- `extras.interiorWear`: `stages`, `labels`, `stage` (the design's),
  `nodes` (each condition's node names), `doorCards` (`{door: {stage:
  {damageStage: node}}}`), `pages`, `followDamage` (the condition each
  damage stage gives), `broken` (`{wrecked: {seat, angle}}`: which
  backrest flops back and how far, in radians; empty where none has room)
  and `triangles` (the hidden conditions').
- Each seat's node lists every version of its cushion and back
  (`extras.wearNodes: {cushion: [...], back: [...]}`), so a game moving a
  seat moves them all. `gameData.upholstery.condition` names the design's
  condition.

How a game picks (its choice, not the creator's): set the condition on
its own (a renovating game steps it up as the player works), or have it
follow the outside: take the worst damaged part's stage and look it up in
`followDamage` (good: like new, beatUp: used, damaged: worn, wrecked:
wrecked). To set it: show the names under the condition in `nodes`, hide
the rest, and show the door card for each door's condition and damage
stage. car_kit's `CarGlbSwitches` does it: `hasInteriorWear`,
`interiorWear = InteriorWear.worn`, `followDamage()`; its door cards follow
`setDamage`. Checked on every body plain and kitted
(`packages/car_kit/test/interior_wear_test.dart`): every condition listed
and in the file, the file switched to each condition draws the same
meshes in the same places as that design's own file and the creator, the
door cards follow a wrecked door, and the file without the stages draws
the design as the creator does; every seat cover's tiles are painted at
every stage; the broken backrest has room. The conditions add about
0.8-1 MB to a file with every stage (2.3-2.8 MB plain, 3.1-3.7 MB kitted;
one condition only: 0.45 MB plain, 0.7-0.76 MB kitted). Review sheets:
`packages/car_kit/tool/interior_wear_sheet_test.dart` (MODE=early,
covers, final).

Marked, not built: no backrest breaks on the Roadster or Gullwing Coupe
(no room behind the seats) or in fixed-back racing seats; the Roadster's
roof lining (part of its body piece) does not age; the gear knob stays on.

### Cars: Blood

Blood on the outside of the car (`packages/car_kit/lib/src/paint/blood.dart`):
**none, light, medium, heavy, allOver, drenched**, on every body. Light is a few drops and a
splat or two on the nose and the bonnet; medium adds an impact splat on
the nose, runs down the front and the wipers' sweep smeared on the
windscreen; heavy drenches the front, runs down every upright panel,
streaks the bonnet and roof backward and sprays the sills and arches. It
is thickest on the nose, the front bumper, the bonnet, the windscreen
and the front wheels and arches, and thins toward the back. `allOver`
and `drenched` lie on **every side**: the roof, the flanks, the sills,
the tail and the underside too, as after a roll or a fight between cars
(drenched reaches every part that takes damage, checked). A design
keeps its level in its `blood` part (a shuffle of everything leaves it
alone).

It is a layer, not new shapes: **every file carries every level**,
whatever the design shows, so a game switches it mid-race without
loading anything.

- A picture a level (`blood light`, `blood medium`, `blood heavy`,
  `blood allOver`, `blood drenched`), each
  1024x512: a texel is solid blood or clear (alpha 0 or 255), nearest
  filter. One picture covers the whole car.
- Every outside mesh has a second set of coordinates, `TEXCOORD_1`
  (16-bit, 0..1): where each of its corners is in those pictures. The
  pictures' left half is the outside of the car, the right half the inside
  (Cars: Blood and mud inside); a face is all in one half. It
  includes every damage stage's meshes, every tyre state's, the glass,
  the lamps, kit parts, soft tops and loads, so blood stays on a part
  as it dents, breaks or comes off. The cabin's meshes have them too, for
  the inside's layers. Meshes of the engine bay and a light's glow have
  none and take no blood.
- `extras.blood`: `level` (the design's: `none` or a level), `levels`
  (`light`, `medium`, `heavy`, `allOver`, `drenched`: each with its `label`, `note`, `image`,
  `texture` and `material` index), `texCoord` (1), `size`, `filter`,
  `blend` and `clearUv` (a place in every picture that is always clear).
- A material a level, `blood light` and so on: the level's picture on
  `texCoord` 1, alpha mask, unlit. No mesh uses them; they are there to
  be put over one.

How a game picks a level: draw the level's picture over each mesh that
has `TEXCOORD_1`, by those coordinates, and swap the picture to change
level (no picture: clean). In Godot, either set the level's material as
each mesh's **next pass** (`material.next_pass`), or give the car's
materials a **detail texture** on UV2 (`detail_enabled`, `detail_uv_layer
= UV2`, `detail_albedo` = the level's picture, blend mix, the picture's
alpha as its mask). One level for the whole car is the plain case; a
game that wants a bloody bonnet or roof on a clean car sets the picture
on that part's meshes alone (`allOver` or `drenched`: they have blood on
whichever part it picks). In this repo: `CarGlbSwitches.loadLayers()` once,
then `setBlood(BloodLevel.heavy)` (it draws the bloody faces again 1 mm
off each mesh along its normals, under the mesh's own node, so they open,
hide and come off with it; an engine with a depth buffer can lay them
flush with a depth offset instead).

A file made **without the damage stages** (the lean one) holds only what
its design shows: no blood pictures and no `TEXCOORD_1` on a clean car,
and only the design's own level on a bloody one. `extras.blood.switchable`
says which file it is (true: every level is in it).

The wipers' sweep in the medium and heavy pictures is part of the
picture, not something the modelled wipers (Cars: Wipers) turn on. The blood does not dry or
wash off by itself: a game that wants that steps the level down.

Checked by `packages/car_kit/test/blood_test.dart` on every body, plain
and kitted: the file read back carries the pictures (their size,
solid-or-clear texels, more blood at each level), every outside mesh at
every damage stage has its coordinates, far more of the front is bloody
than the back, the front bumper and bonnet are bloody at every stage,
and a level switched on the file draws what the creator draws. The blood
adds about 0.13 MB to a plain car's file and 0.3-0.4 MB to a kitted
one's (the coordinates; the pictures are small).
Review sheets: `packages/car_kit/tool/blood_sheet_test.dart` (VIEW=front,
back or side; KIT=true; FILE=true for the file read back).

The ground's side of it, bloody tyre marks, is under Skid marks.

### Cars: Mud, paint, snow and bullet holes

Laid exactly as the blood is (above): pictures over the outside of the
car by the same `TEXCOORD_1`, on every body, every part and every damage
stage (`packages/car_kit/lib/src/paint/layers.dart`). **Every file
carries every level of each**, whatever the design shows.

| `extras` | Levels | Pictures |
|---|---|---|
| `mud` | `light`, `medium`, `heavy`, `caked` | 1024x512 |
| `mudInside` | `boots`, `tracked` (Cars: Blood and mud inside) | 1024x512 |
| `blood` | see above | 1024x512 |
| `bloodInside` | `spots`, `splattered`, `soaked` (Cars: Blood and mud inside) | 1024x512 |
| `paintSplash` | `splats`, `barrel`, `left`, `right`, `colours`, `covered` | 1024x512 |
| `snow` | `frost`, `ice`, `snow`, `deep` | 1024x512 |
| `bullets` | `stray`, `bursts`, `raked`, `buckshot`, `cannon`, `riddled` | 2048x1024 |

Each has the fields `extras.blood` has (`level`, `levels` with each one's
`label`, `note`, `image`, `texture`, `material`, then `switchable`,
`texCoord`, `size`, `filter`, `blend`, `clearUv`) and `order`: where two are
on at once, draw them in that order (mud, paint, blood, snow over them, holes
through all), and `inside` (true: it is on the inside of the car). A picture is named `<layer> <level>` (`mud caked`,
`bullets raked`), and so is its material. The design keeps its choices in
its `mud`, `paintSplash`, `snow` and `bullets` parts; a shuffle of everything leaves them alone.

- **Mud** comes off the wheels: behind them, along the sills, up the
  tail, thinning with height, the windscreen wiped from `medium`. Caked
  reaches every part that takes damage. Another mud (red clay, grey
  silt): tint the picture (it is plain browns); drier mud: tint it paler.
- **Paint** is thrown over the car. `splats`: a few on every side.
  `barrel`: driven through a barrel of it, the nose, bonnet and windscreen
  drenched and blown back, the screen wiped. `left`, `right`: a bucketful
  down that side. `colours`: a row of barrels, four colours run together.
  `covered`: nearly all of it. **Any colour**: every level marked
  `tinted: true` (all but `colours`) is a picture of whites and greys,
  multiplied by the material's `baseColorFactor`, which is the design's
  colour (`extras.paintSplash.colour`, its `paintSplash` colour): set the
  factor to the barrel's paint and it is that colour. For one part only,
  put it on that part's meshes alone. For two hits in two colours, draw two
  levels, each with its own factor.
- **Snow** lies where the weather leaves it. `frost`: rime on what faces
  up and in from the edges of the glass. `ice`: ice right across the
  windscreen and every window, runs of it down the panels. `snow`: snow on
  the bonnet, the roof and the bed, packed round the wheel arches, the
  windscreen wiped. `deep`: thick on top, blown up the sides, the side
  windows packed. Any order works: a car left out goes `frost`, `ice`,
  `snow`, `deep`; a driver who clears the glass gets it by leaving the
  picture off the `glass.*` meshes. The texels are cut out, so to fade it
  as it melts, step the level down or raise the alpha cut over a blurred
  copy; tinted grey it is slush. It is a picture, 1 mm off the panel: it
  adds no thickness. The car's underside shares the roof's place in every
  layer's picture, so it shows the roof's snow: leave the layer off the
  `chassis.*` meshes if a car lands on its roof.
- **Bullet holes** are patterns, not strengths: `stray` (a few single
  shots), `bursts` (ovals, thickest at the middle), `raked` (a line of
  long glancing holes, each with the crease leading into it), `buckshot`
  (nine pellets a shell, from a hand across to a forearm), `cannon` (great
  torn holes), `riddled`. On glass a hole is crushed white with cracks out
  from it. None on the tyres (a shot tyre is Cars: Tyres).
- **On one part only**: put the picture on that part's meshes alone, so a
  door that was hit shows holes and the rest of the car none. Different
  parts can show different patterns, and a part goes from `stray` to
  `riddled` as it takes more. The holes are in the picture, not in the
  mesh: nothing shows through them.

In this repo: `CarGlbSwitches.loadLayers()` once, then
`showLayers({'mud': 'heavy', 'bullets': 'raked'})` (blood too: they are
stacked into one picture and drawn once); `colours: {'paintSplash':
0xFF2AD0C8}` for another paint.

Checked by `packages/car_kit/test/layers_test.dart` on every body, plain
and kitted: the file read back has every level's picture at its size,
mud caked is on every damage part at every stage, every pattern of holes
is on both sides, the nose and the tail, none on the wheels, the ice
covers the windscreen and the snow the tops far more than the sides, and
several together are drawn as the creator draws them. Review sheets:
`packages/car_kit/tool/blood_sheet_test.dart` (LAYER=mud, paintSplash, snow or bullets).

### Cars: Blood and mud inside

The inside has its own blood and mud, apart from the outside's: a clean
car with a bloody cabin, or the other way round, or both
(`packages/car_kit/lib/src/paint/inside.dart`). **Every file carries every
level**, whatever the design shows, in `extras.bloodInside` and
`extras.mudInside`, laid and switched exactly as the layers above.

| `extras` | Levels |
|---|---|
| `bloodInside` | `spots` (drops and a splat or two round the driver's seat), `splattered` (splats and runs on the seats, dash, doors and roof lining, a hand print on the driver's window), `soaked` (the seats soaked, pools on the floor, runs down everything, hand prints dragged down the glass) |
| `mudInside` | `boots` (boot prints and crumbs on the floor and mats), `tracked` (the floor muddy, smears on the seat edges by the doors and low on what is upright) |

- They lie on every piece of the cabin (seats, dash, floor, lining, cage,
  curtains, what fills the back), on the inner side of the doors and the
  hatch and their door cards, and at **every interior condition** (like
  new to wrecked) and every damage stage: a worn, bloody seat is both.
- The blood is thickest at the driver's seat (`steering`'s side) and thins
  away from it. It is also on the inner side of the windows, so it is seen
  from outside through clean paintwork: draw it on `glass.*` **two-sided**.
- The mud is only where feet and legs go: never on a seat's middle, the
  dash's top, the lining or the glass.
- The two are independent slots of a design, `bloodInside` and
  `mudInside`; a shuffle of everything leaves them alone.

In this repo: `showLayers({'bloodInside': 'soaked'})`. Checked by
`packages/car_kit/test/inside_layers_test.dart` on every body, plain and
kitted. Review sheets: `packages/car_kit/tool/blood_sheet_test.dart`
(LAYER=bloodInside or mudInside, VIEW=top or in).

### Cars: Tyres

Popped tyres (master list 10j6): every wheel of every car can be **good**,
**flat** (the tyre down on its rim: squashed wide and bulging at the
road, its wall folded, the rim sitting low in it) or **rim** (the bare
rim: the tyre gone but for a few shreds of rubber, the rim's flanges on
the road). Every rim and tyre option on every body has all three. The
game decides when a tyre pops and what it does to the handling; the file
carries the looks and the numbers.

A design keeps each wheel's state in `tyres` (`{"front.right": "flat",
"rear.left": "rim"}`; a good tyre is left out). The wheels are
`front.right`, `front.left`, `rear.right`, `rear.left`.

**Nodes.** Each wheel's state is its own node at the hub, under the same
parent as the good wheel: `wheel.<wheel>` (good), `wheel.<wheel>.flat`
(the rim of a flat: it rolls and steers like the good wheel) and
`tyre.<wheel>.flat` (the flat tyre's squashed carcass: it steers but does
**not** roll, `extras.rolls: false`, so its fold stays on the road while
the rim turns inside it), `wheel.<wheel>.rim` (the bare rim). Every one
carries `extras: {tyreWheel, tyreState}`; a wheel node's `radius` is its
rolling radius at that state. The states the design does not show are
hidden (`KHR_node_visibility` `visible: false` and `extras.visible:
false`), as with damage. The calliper is the same at every state.

**The file's `extras.tyres`:**

| key | value |
|-----|-------|
| `states`, `labels` | `good`, `flat`, `rim` and their names |
| `triangles` | the hidden states' triangles (not in the file's `triangles`) |
| `tread` | the tyre's tread id (Skid marks) |
| `marks` | which skid mark each popped state leaves: `flat` → `flat`, `rim` → `rimScrape` |
| `wheels` | each wheel by its id: `label`, `state` (the design's), `nodes` (the node names of each state: `{good: [...], flat: [...], rim: [...]}`), `rolling` (the node names that roll at each state), `radius` (rolling radius at each state, m), `drop` (how far the hub comes down at each state, m: 0 for good), `dropNow` (at the design's state), `hub` (the hub, file axes), `rimContacts` (where a bare rim touches the road: its outer then inner flange, file axes, y = 0), `steers`, `room` and `roomInside` (below) |
| `sparks` | the rim-scrape sparks (below): `from` (`rimContacts`), `thrown` (backwards along the road, against the way the car goes), `effects` (`light`, `steady`, `shower`: each one's sidecar, seen from the side), `endEffects` (the same three seen end on), `place` (how to stand them at a contact) |

**Wheel room** (`tyres.wheels.<wheel>.room`, `roomInside`, metres): how
far that wheel's tyre, whole and the car standing, can rise straight up
before it meets the car. `room` counts the body (panels, the bay, the
bed, glass, kit parts) and leaves out the wheels and what moves with
them, the arch's own liner (a rising tyre goes up into its arch) and the
interior; `roomInside` counts the interior parts too (the cabin's floor,
walls and lining, the seats), so it is never more than `room`. 0: a part
is in the tyre's way already standing (a cab-over's seat box over its
front wheels); 0.5: nothing within half a metre. How far a car's
suspension travels is the game's choice: a game sets its own and clamps
it to `room` (or `roomInside`, where the interior shows) so a wheel never
comes through the car. As made: the Kei Truck's rear wheels 0.12 under
its flat bed; the cab-over vans' and the Kei Truck's front wheels 0 to
the interior; the Roadster's and the Retro Coupe's front wings about
0.04 (`packages/car_kit/test/wheel_room_export_test.dart` reads them back
and checks each against the file's own faces).

Measured drops on the street tyre: a flat lowers its corner 72-88 mm, a
bare rim 88-110 mm, by body (stretched tyres, with little wall, drop
less on a flat).

**Setting a wheel's state** in a game: show the names under its state in
`tyres.wheels.<wheel>.nodes`, hide the other states' names. car_kit's
`CarGlbSwitches` does it on a car read with engine3d's loader:
`tyreWheels`, `tyres = {'front.right': TyreState.flat}` (wheels not named
go back to good), `setTyre(wheel, state)` (nothing happens if the file
lacks that state), `tyreDrop(wheel)`.

**Sitting on its tyres: the game picks.** A car on a flat sinks at that
corner. Two ways, both in the file:
- A game with its own suspension (a raycast or physics car) uses each
  wheel's `radius` at its state as the wheel's radius and lets its
  suspension do the rest. Nothing else to do.
- A game without one (or for a parked car) calls `settleOnTyres()`: it
  moves the wheel, tyre and calliper nodes to where they rest and
  returns the lean (`down` metres and a `turn` rotation) for the node
  that holds the car: the best-fit tilt of the body over the four drops
  (`tyreLean`). The creator shows the car this way.

**Sparks** (vfx_kit's road effects). Each strength twice: seen from the
side (`effects`: `rim_sparks_light`, a few sparks, 1 m frame;
`rim_sparks`, a steady stream, 1.75 m; `rim_sparks_shower`, a shower,
3 m) and the same spray seen end on, from behind or ahead
(`endEffects`: `rim_sparks_light_end` 0.75 m, `rim_sparks_end` 1.5 m,
`rim_sparks_shower_end` 2.25 m). Each is in the file as an image named
`sparks:<name>`, 4 frames a row (`columns`, `rows`), listed in
`textureSizes`, with its sidecar in `extras.tyres.sparks.effects` or
`.endEffects`; the same effects export on their own from the Effects
screen. **Frame sizes differ per effect**: every picture is as fine as
the others, 64 px a metre (`place.pixelsPerMetre`), so a frame is
`billboardMetres` x 64 px square (64, 112, 192; end on 48, 96, 144): read
each sidecar's `frameWidth`, never assume one size. All loop (16 frames
at 24 fps), additive, anchor `rimContact`. **The pivot is on the road**,
a little up from the frame's bottom edge (4 to 16 px: the contact's glow
and the sparks' lower halves are drawn whole): place the picture by its
`pivot`, never by the frame's edge. The side pictures point backwards
(`aimDegrees` 180: the picture's +x is the way the car goes, the
sparks fly out backwards along -x and fall), the end-on ones' pivot x is
0.5. Each
sidecar's `effect` lists the particles (colours white to yellow to
orange, lifetime, speed, spread, gravity) for a game that emits its own
(`place.sideSpreadDegrees`: how far apart they fly to the sides of the
throw line).

**Standing them (`tyres.sparks.place`).** The game picks the strength (by
speed, say) and stands three pictures of one spray at a wheel's first
`rimContacts` (the outer flange; the inner one is under the car). The
throw line runs from the contact against the way the wheel moves over
the road; `out` runs across it, flat on the road, from the hub towards
the contact.
- `flat`: the side picture (`effects`) lying on the road `lift` (0.03 m)
  up, its pivot on the contact, the frame's -x along the throw line, its
  up along `out`; seen from both sides.
- `upright`: the same picture standing on the road, `out` (0.03 m) out
  from the contact so the rim does not cut it, the frame's -x along the
  throw line, its up the road's up; seen from both sides.
- `end`: the end-on picture (`endEffects`) as an upright billboard
  turned about the road's up to face the camera, its pivot on the road
  `back` metres (the bare rim's radius) along the throw line, drawn at
  opacity cos(a) squared, a = the angle, seen from above, between the
  throw line and the line from the camera to the contact.
Additive blending, or plain alpha, which keeps their colour over a bright
sky by day. car_kit does it for a car read with engine3d's loader:
`CarGlbSwitches.rimSparks(strength:, contact:, hub:, thrown:, camera:)`
(or `standRimSparks(sparksJson, ...)` on the JSON alone) returns the three
`RimSparkCard`s: each its sidecar (`effect`), `pivot`, `right` (the
frame's +x), `up`, `opacity` and `corners` (the quad, `billboardMetres`
across with the frame's pivot on `pivot`). The sparks are in the file
when it holds every state, or when the design has a bare rim.

**Marks** (Skid marks): a flat leaves `flat`, a bare rim `rimScrape`, in
every ground's set, at the tyre's tread.

**Without damage** (Cars: Damage) the file holds only each wheel's
current state: no hidden tyre nodes; `extras.tyres` lists only those.

Checked on every body, every rim and every tyre option, plain and kitted
(`packages/car_kit/test/tyres_test.dart`): every state's drop and hub,
the flat carcass on the road, every wheel of a popped car on the road
(within 1 cm), steering and rolling, damage the same with popped tyres,
the file's nodes and extras, every state switched in the file drawing
what that design's own file draws, and the sparks' pictures. Review
sheets: `packages/car_kit/tool/tyre_sheet_test.dart` (MODE=cars, wheels)
and `apps/character_creator/tool/skid_sheet_test.dart` MODE=popped
(sparks and marks) and MODE=sparks (the sparks stood as `place` says,
round the car, every strength and body; through `standRimSparks`).

### Cars: Fire seats

Every car's `.glb` says where fires sit on it (`extras.fire`, master list
10j7), worked out from the file's own nodes and extras, so a game lays a
fire rig (Effects: Fire) on any car without finding its bonnet, dash,
tank or windows itself. The game decides when and where a car burns and
how big; the file says where.

Each seat is in the fire-rig seat space: `origin` (its middle) and its
axes `x` (along it, to the right), `y` (out of it: up) and `z` (forward
along a panel, outward from an opening), unit vectors in the file's axes
(nose +Z, right side -X, metres). A rig card at `[a, b, c]` stands at
`origin + x*a + y*b + z*c`. `rig` names the rig family to build there:
`panel` (`fireRigPanel(kind, size, width:, length:)`), `line`
(`fireRigLine(kind, size, width:, depth:)`), `point` (`fireRigPoint`),
`jet` (`fireRigJet(size)`, pointing along `dir`, which is `z`). `width`,
`length` and `depth` are the sizes to build it at.

| `extras.fire.seats` key | where |
|---|---|
| `engine` | `panel`: the panel over the engine (the node `bay.shownWhenOpen` names), its middle, sloped from its back edge to its front edge; `width`, `length`. `underRoof`: true when the engine is shut in under the roof (the Kei Van, a cab-over): then draw `escape` instead |
| `engine.escape` | only with `underRoof`: two `line` seats (`side` `right`, `left`) along the foot of the body either side of the engine, where the fire escapes from under the car; `depth` 0.4 |
| `dash` | `point`: low in the middle of the dash, where wiring burns (seen through the glass) |
| `front` | `line`: along the foot of the grille, outward; `width`, `depth` 0.25 |
| `tankSide`, `tankBack` | `jet`: a leak at the fuel tank, at the edge of the body on its right side pointing out, and at the back pointing back (a little up); `dir` the jet's way |
| `cabinFloor` | `point`: on the cabin floor (`cabin.floorY`) between the front seats' hips; `width` between the side walls |
| `windows` | each window by its glass node (`glass.windscreen`, `glass.door.right`, `glass.door.left`, `glass.quarter.right`, `glass.quarter.left`, `glass.hatch`, those the body has): `line` along its bottom edge, outward from the cabin; `width`, `length` (its height), `depth` 0.45 |
| `arches` | each wheel by its id: `line` over the top of its tyre in its arch, outward; `width`, `depth` 0.2 |

**Building a fire on a car** (a game, from the files alone):
1. Pick a seat and build its rig: from vfx_kit's functions above, or read
   the standard rig (`fire_rig_<rig>_<kind>_<size>.firerig.json`, the
   Effects export) when the seat's size is close to the standard one.
2. Stand each card at `origin + x*a + y*b + z*c` (its `at`), at its
   effect's `billboardMetres` times its `scale`, starting `frame` frames
   ahead. `upright` cards turn about the vertical to the camera; `axis`
   cards (the gas jet) turn about their `dir` (seat space: `x*d0 + y*d1 +
   z*d2`) to the camera, shortening as they point at it; the `ground`
   card (the glow pool) lies flat on the ground under its point, tinted.
   Draw them as billboards tested against the scene's depth, far ones
   first: the car's panels hide the ones behind them, so the flames come
   out of its gaps.
3. Its `light`: a point light at its `at`, its `colour`, `range`, and
   `intensity` times `flicker[frame]` (16 steps at `fps`). The file's
   light is baked in the car's vertex colours, so the game adds the fire's
   light there too (or uses its own lighting).
4. Its `scorch`: darken the body round its `at`, each colour toward itself
   times `colour`, by `strength` at the middle fading to none at `radius`.
5. Day or night: the rig's `strength` (`day`: light 0.16, glow 0.4;
   `night`: light 0.7, glow 1.0) scales the light added to the body and
   the glow pool's colour. These are defaults: the game picks day or
   night, or blends them by its own clock.
A wrecked car fully ablaze is the engine seat (or its escape lines), a
line rig at every window and every arch, and a scorch over the whole
shell.

Checked on every body, plain and kitted
(`packages/car_kit/test/fire_seats_test.dart`): every seat read back from
the `.glb`, its axes, sizes and place on the car, the Kei Van's engine
under its roof. Review sheets: `apps/character_creator/tool/car_fire_sheet_test.dart`
(MODE=engine, electrical, gas, wreck; every seat read from the file).

### Cars: Racing seats

Every car's `.glb` also says where the racing and wreck effects sit on it
(`extras.racing`, master list 10l), read from the file's own nodes and
extras like the fire seats, so a game lays a racing rig (Effects: Racing
rigs) on any car without finding its exhaust, tyres or low edges itself.
The game decides when a car smokes, boosts, scrapes or blows up, and how
strong; the file says where.

Each seat is in racing-rig seat space, the fire seats' way: `origin` (its
middle) and unit axes `x` (along it, to the right looking along `z`), `y`
(up) and `z` (forward along a panel, out of a pipe, or the way things
are thrown: back along the road), in the file's axes (nose +Z, right
side -X, metres). A rig card at `[a, b, c]` stands at `origin + x*a +
y*b + z*c`. `width` (along x) and `length` are the sizes to build the
rig at (vfx_kit's functions take them; the standard rig files are built
at a kei car's sizes).

| `extras.racing.seats` key | where |
|---|---|
| `panel` | where the damage smoke rises: a copy of `fire.seats.engine` (the bonnet; `from: "fire.seats.engine"`), or, on a car with the engine shut in under the roof (Kei Van, Micro Van), the grille it breathes out of (`from: "grille"`, `vent: true`, `width` the grille's plus 0.2, `length` 0.16). For `damageSmokeRig(kind, strength, width:, length:)` |
| `pipe` | the exhaust: `kind` (the kit's exhaust: `stock`, `singleRound`, `oval`, `twin`, `sideExit`, `highExit`) and `tips`, one seat each (twin pipes: two), at the mouth of the `exhaust` node, `z` (and `dir`) out of the pipe (back, out of the side for a side exit, up for a high stack), `width` the mouth's. An electric car has none: `tips: []`, `none: "electric"` (`notModelled` if a petrol car's pipe is not in the file). For the boost, nitro, backfire and pipe-smoke rigs |
| `under` | the road under the engine (its sump's middle, or the engine seat's), `x` across the car, `width` the car's, `height` the sump's bottom. For `damageSmokeRig(..., where: 'under', width:)`: oil dripping and burning underneath |
| `tyre` | each wheel by its id (`front.right`, ...): its patch on the road under the hub, `x` out of the car's side, `z` back, `width` the tyre's, `radius`. For tyre smoke, the burnout, spray and the shallows (`tyreWidth:`) |
| `scrape` | the low edges that drag on the road: `frontLip` (the front bumper), `rearValance` (the back bumper), `sill.right` and `sill.left` (the sills or the side skirts: `x` out of the side, `length` along the car), `skidPlate` (only with skid plates fitted); each on the road under the middle of the edge's lowest 3 cm, `width` the band's across the car (at least 0.1 for a sill), `clearance` how high the edge is off the road as built. For `scrapeSparksRig(strength, width:)`: draw it when the game's suspension puts that edge on the road |
| `wreck` | the ground under the car's middle, `z` to its nose, `width`, `length`, `height` the car's. For `wreckExplosionRig(length:, width:, height:)` |

`extras.racing.rigs` points to the standard rigs for each seat (`panel`,
`pipe`, `under`, `tyre`, `scrape`, `impact`, `wreck`): its value is the
prefix every rig laid out for that seat is named with (`racing_rig_tyre_`:
the tyre smoke, the burnout, the sprays and the shallows), so the seat's
rigs are every `<prefix>*.racingrig.json`, written by the Effects export
and in a game pack's `effects/` folder beside the effects they draw.

**Laying a racing rig on a car** (a game, from the files alone):
1. Pick the seat and build its rig: vfx_kit's function at the seat's
   sizes, or read the standard `<rig>.racingrig.json` when the sizes are
   close.
2. Stand each card at `origin + x*a + y*b + z*c`, its `dir` (if any) is
   `x*d0 + y*d1 + z*d2`; draw it as its `facing` says (Effects: Racing
   rigs). The seats move with the car: a tyre's patch stays under its
   hub as it steers; the pipe's tips go with the body.
3. `trails`: every `every` metres the car travels, drop the trail's
   one-shot effect in the world at its point (and leave it there).
4. Lights by day or night (`strength`), as the fire rigs: the game picks.

Checked on every body, plain and kitted, and with twin, side-exit and
high-exit pipes (`packages/car_kit/test/racing_seats_test.dart`: read
back from the `.glb`, the axes, each tip inside its exhaust node's mouth,
every tyre, every edge, the skid plate only when fitted, the rigs named
are vfx_kit's). Review sheet: `apps/character_creator/tool/racing_fx_sheet_test.dart`
MODE=seats (all nine bodies; every other MODE reads the seats too).

### Cars: Shell cuts

Parts that cut into the car's shell or stand on its roof in place of it
(`packages/car_kit/lib/src/parts/shell_cuts.dart`, built by
`shell_cuts_build.dart` from each body's lines, `bodies/shell_lines.dart`):
the body is built whole, then cut and the cut closed, or the part laid
on its roof, the same way on all nine bodies.

Four slots: on Body, Top & back `top` ("Top") and `rearDoors` ("Rear
doors"), and on Body, Windows `bubbles` ("Bubble windows") and
`roofWindows` ("Roof windows").

`top`:

| `top` | Name | What |
|-------|------|------|
| `stock` | As built | the body's own roof |
| `open` | Open top | the roof cut away above the belt behind the windscreen. Nodes `top.header` (a bar across the windscreen's top, the roof's colour, with a trim face under it), `top.pillar.right` / `top.pillar.left` (each windscreen pillar's back), `top.ledge.right` / `top.ledge.left` (a trim ledge along each side's top behind the doors, where there is one) and on the Roadster `top.folded` (its fabric top folded down behind the seats) |
| `popTop` | Pop-up top | a camper's lid on the roof in the body's paint, hinged at its front, a black seal along its foot; open, its back rises on a canvas tent (on the Roadster, Gullwing Coupe and Retro Coupe across a hardtop: below). Nodes `top.lid` (the lid, a part that opens), `top.lid.seal`, `top.canvas.0` (the tent's part that stays on the roof) and `top.canvas.1` ... (its parts that turn with the lid) |
| `highRoof` | High roof | a raised box roof in the body's paint, 0.3 m over the roof (`highRoofRise`), flat across, its front leaning out over the windscreen (on the Roadster, Gullwing Coupe and Retro Coupe the whole roof raised: Hardtop, below), a small window down each side, dark inside. Nodes `top.high`, `top.high.inside` (its lining), `top.high.glass.right` / `top.high.glass.left` (glass, as the car's other windows) |

**Open top.** The file has no `roof`, `headliner`, back or hatch glass,
quarter glass or a gullwing door's roof glass. The windscreen stays;
the door windows are frameless, cut to 0.34 m over the belt
(`openGlass`), and still wind down. A Gullwing Coupe's doors, with no
roof to hinge on, swing from their front edge like any other door (axis
up, 62 degrees). A liftgate, cut down to what is under the belt, opens
from its new top edge like a boot lid. A truck's cab guard stays (a bar
behind the seats). The cabin (`extras.cabin`) has `roofless: true`; the
seats are fitted with nothing over a head. The ledges dent with the
rear wing on their side (`wing.rear.right` / `wing.rear.left`); the
header and pillars are part of the windscreen frame and stay.

**Pop-up top.** The roof stays under it (the seats keep their roof).
`top.lid` is a part that opens like a door (`extras: {opens: true,
axis, openAngle}`): turned about its hinge at the lid's front by
`openAngle` times how far open, its back rises (about 0.72 m on the vans,
less on a short roof: never past about 35 degrees). The tent is a fan of
wedges: `top.canvas.1` ... are parts that open with `opensWith:
'top.lid'`, each turning by its own share of the lid's angle, so at any
amount open the tent is closed all round; `top.canvas.0` stays on the
roof. Shut, they are folded inside the lid: every `top.canvas.*` piece
carries `showsWith: 'top.lid'` (a renderer with no depth buffer should
not draw them while the lid is shut; the creator does not). In car_kit
the pose key is `top.lid` (`CarPose.allOpen` has it). On a curved roof
brow (the Kei Truck's) or an arched roof (the Micro Van's) the lid
starts where the roof is high and its line clears the roof all the way;
on a rounded roof it keeps to the roof's flat middle.

**High roof.** The roof stays under it. The roof's mount is on the
box's top (`extras.shellParts.roofRaisedBy`): a rack, a sign or a roof
load stands on top of the box.

**Hardtop (Roadster, Gullwing Coupe, Retro Coupe).** On the bodies with
a deck behind the cabin (`hardtopOn`) a pop-up top or a high roof comes
with a hardtop, and `extras.shellParts.hardtop` is `true`: the roof is
hard and in the body's paint all over (the Roadster's fabric top is
gone from the body's page: its roof, its sides behind the doors and its
back are paint, the back window in a black rubber ring), and the top is
built across the whole roof, out to its edges. The pop-up lid lies
close on the roof, follows its crown across, and reaches from just
behind the windscreen's header (behind a curved brow, as on the other
bodies) to the roof's back; the tent's sides follow the lid's crown. The
high roof is the roof itself raised 0.3 m: its top follows the roof's
crown, raised (`highRoofTop(lines, x, z, hardtop: true)`), its sides
lean in on with the side glass, its front leans out over the windscreen
(6 cm, `highRoofPeak`) and its back leans in with the back glass (by
`hardtopBackLean` of its lean; `hardtopHighSpan` gives its foot's and
top's ends along the car); the roof's mount stands within its top. On
the Gullwing Coupe the doors give their roof (its frame and glass) to a
fixed roof: the file has no `glass.door.*.roof`, the doors end at the
roof's edge, and `top.roof.right` / `top.roof.left` are body-colour
panels of the roof where the doors' roofs were (in `shellParts.nodes`;
the roof takes no damage, as the body's own roof). The doors stay
gull-wings, hinged along the hard roof's edge instead of its middle:
each door's node turns about an axis along the car through
(`roofEdgeHinge`) 3 mm over and 5 mm out from the roof's edge, lifting
out and up by 95 degrees (`roofEdgeOpen`), clear of the roof and the top
on it. Their mounts are gull-wing doors with that hinge and angle, and
`shellParts.doorsHingeAtRoofEdge` lists them. A roof load on the high
roof keeps no door shut (`roofParts.roofLoad.keepsShut` lists only
gull-wings hinged in over the roof). With an open top there is no roof
along the doors' tops to hinge from: they swing from their front edge
(axis up, 62 degrees), their mounts hinged doors', and
`shellParts.doorsHingeAtFront` lists them.

Under a pop-up top or a high roof the roof's faces are cut along where
it stands (nothing changes in its look). Both take battle damage as one
part, `top` ("Top" on the Damage page): beat up knocked a little askew
and dented, damaged sagging, wrecked caved in, its foot where it was.
Every stage of every piece is in the file (`<piece>.<stage>`, Cars:
Damage); the canvas keeps its stages under its hinge nodes. The canvas,
seal and lining use one more picture, the image `room:car_shell_top` in
the .glb (slate canvas, the dark lining, the seal's rubber).

Nothing about the top is refused. What has its place is refused with
it (the creator greys it out with the reason; repair takes it off):

- Open top: roof parts (rack, basket, ladder, signs, roof show parts,
  poles, roof loads, the sun visor or lit sign over the windscreen),
  rear window louvres and the mesh guard, window visors, curtains, the
  ivy and gear decorations, a shop box over the cab, bed parts on a
  roof, a wing on a hatch's top or a roof's edge (a wing on a deck or a
  show wing on a truck's bed rails stays) and a roof scoop.
- Pop-up top: the roof parts, the ivy and gears, the shop box, bed parts
  on a roof, a wing on a hatch's top or a roof's edge and a roof scoop.
- High roof: the ivy, the shop box, a wing on a hatch's top or a roof's
  edge and a roof scoop (what stands on the roof goes on top).

**Bubble windows** (`bubbles`: `none`, `bubble`, `porthole`,
`teardrop`). `porthole` and `teardrop` put a round, or a teardrop
(round at the back, pointed to the front), domed window in a panel of
the body's colour that fills the rest of the same glass (node
`bubble.panel.<where>`, `where` the window's: `right`, `left` (on the
Kei 4x4 `right.0`, `right.1` ...) or `back`; painted, with the window's damage part); the domed glass keeps
the window's name, so `shellParts.bubbles.nodes` still lists it, and
`shellParts.bubbles.panels` lists the panels. On the Micro Van the shape is the dome on its panel side. The domes and their
dark backing sit on the panel's own skin where it stands out past the
glass line. The glass behind the
doors made domes, each with a flat border of glass round it and a black
rubber ring at its foot (`bubble.seal.<side>`), where the body has room:

| Body | Where (`bubblePlaceOf`) | Nodes |
|------|-------|-------|
| Hot Hatch, Kei Van, Tall Wagon, Retro Coupe, Kei 4x4 | `quarter`: each side window behind the doors | `glass.quarter.right` / `.left` (on the 4x4 `.right.0`, `.right.1` ...) keep their names, now domed; seals `bubble.seal.right` ... |
| Kei Truck, Roadster, Gullwing Coupe | `back`: the back window (no side window behind the doors) | `glass.back`, domed; seal `bubble.seal.back` |
| Micro Van | `panel`: a smoked dome on each panel side behind the door, dark behind it | `bubble.right` / `bubble.left` (glass), `bubble.right.backing` / `.left.backing`, seals `bubble.seal.right` / `.left` |

The domes are glass like the car's other windows (`glass: true`, the
same tint) and rise along the way their pane faces (2.5 to 7.5 cm,
with the pane's size). They take damage with the window they are
(`window.quarter.<side>`, `window.rear`); the Micro Van's with the rear
wing on their side (`wing.rear.<side>`). A bubble back window refuses
rear window louvres and the mesh guard (it bulges where they go).

**Roof windows** (`roofWindows`: `none`, `strip`). A row of small panes
(about a quarter of a metre long, 0.1 m across) along each edge of the roof, from the
windscreen's header to the roof's back; on the Gullwing Coupe inside
the doors' roof hinges. The roof's faces under each pane are taken out
(the cabin shows through); `glass.roof` is the panes (glass, following
the roof 4 mm under its skin), `glass.roof.seal` the black rubber round
each. They take damage as one part, `window.roof` ("Roof windows" on
the Damage page: cracked, then smashed). The open top refuses both
slots; a pop-up top or a high roof refuses roof windows.

**Twin rear doors** (`rearDoors`: `none`, `twin`). The rear lid made
two doors with a seam between them (1.6 cm, `twinGap` each side of the
middle). Every piece on the lid, the body's own and what a kit put on
it (its glass, louvres, tail lamp covers), goes to the door on its side;
one that runs across the middle is cut in two, `<piece>.right` and
`<piece>.left` (`hatch.right`, `glass.hatch.left` ...). The plate, the
rear sticker and lamps go whole to the right door, and so does
`<lid>.seam` (`hatch.seam`: dark rubber across the gap along its inner
edge, a little in, drawn from the picture `room:car_shell_top`).

| Body | The lid | How they open (`style`) | Door parts |
|------|---------|------------------------|------------|
| Hot Hatch, Kei Van, Tall Wagon, Micro Van, Kei 4x4 | `hatch` (liftgate or back door) | `barn`: each turns out and back about its outer edge, up the edge (leaning with the back's rake), 80 degrees | `hatch.twin.right`, `hatch.twin.left` |
| Kei Truck | `hatch` (the bed's tailgate) | `barn`: the tailgate's halves swing out to the sides | `hatch.twin.right`, `hatch.twin.left` |
| Roadster, Gullwing Coupe, Retro Coupe | `engineCover` (the deck lid: the engine cover or the boot lid) | `butterfly`: each half lifts to its side about its outer edge, 66 degrees | `engineCover.twin.right`, `engineCover.twin.left` |

Each door is a part that opens (`extras: {opens: true, axis, openAngle,
opensWith}`) with `opensWith` the lid's id: the pose key `hatch` (or
`engineCover`) opens both, and a game can turn each on its own (its
own node, pivot and axis). The lid's own part is gone from the file.
Both doors and every half take damage as the rear lid did (`boot`; the
glass as `window.rear`); each piece cut in two keeps its stages under
its door. A wing that stands on the rear lid (the Hot Hatch, Kei Van,
Tall Wagon and Retro Coupe: a hatch's top, a boot lid) is refused with
twin rear doors, both ways round; elsewhere the wing stands on the body
and stays.

The file's extras carry `shellParts: {top, nodes (the nodes it added),
opens (the parts that open: `top.lid` first), damagePart ('top', a pop-up
top or a high roof), roofRaisedBy (a high roof), roofless (an open top),
hardtop (true: a pop-up top or a high roof on the Roadster, Gullwing
Coupe or Retro Coupe), doorsHingeAtRoofEdge (gull-wing doors hinged along
a hardtop's edge), doorsHingeAtFront (gullwing doors that swing from
their front, with an open top), refuses (the list above, in words), bubbles: {id, place, nodes (the
domed glass), damagePart}, roofWindows: {id, damagePart: 'window.roof'},
rearDoors: {id, style, doors (right, left), opensWith, nodes (every piece
on the doors), damagePart: 'boot'}}`, only when one of the four is not
stock (`bubbles`, `roofWindows` and `rearDoors` only when fitted); the
design's `parts.top`, `parts.bubbles`, `parts.roofWindows` and
`parts.rearDoors` are in `extras.design`.

Checked on every body, read back from the .glb
(`packages/car_kit/test/shell_cuts_test.dart`; the drawing order, shut,
open and with the windows down: `shell_cuts_flush_test.dart`); review
sheets: `packages/car_kit/tool/shell_sheet_test.dart` SHEETS=open,
opendamage, openclose, pop, high, topdamage, gwdoors (the Gullwing
Coupe's doors open under the hardtop), windows, doors.

### Cars: Windows

Every door's side window winds down, on all nine bodies (front and rear
doors, the Kei Van's sliding doors). Each is a part of its own, a node
named `window.<door>` (`window.door.right`, `window.door.front.left`,
`window.door.rear.right`...) **under its door's node**, so it goes with
the door when that opens. Its glass (`glass.<door>`, at every damage
stage) and a window sticker on it are under the window's node.

| The window node's `extras` | |
|---|---|
| `opens: true`, `window: true`, `on` | a part that opens; the door it is on |
| `slide` | where the node has moved to when fully open (metres, in the door's own space): down into the door, and a little across it |
| `axis`, `openAngle` | only on a pane that leans too much to fit the door: it also turns about `axis` through the node (its bottom edge) by `openAngle` radians when fully open |
| `paneHeight`, `drop`, `full` | how tall the pane is, how far down it has gone when fully open, and whether that is all of it. A door too shallow for its whole pane takes what it can (`full: false`): the rest stays up, in the lower part of the opening |
| `sill` | up from the door's belt (unit, in the door's space, through the node's place when shut) |

**To wind a window**: set the node's translation to its own plus
`slide` x t and, if it has `axis`, its rotation to `openAngle` x t about
`axis`, for t from 0 (shut) to 1 (down). Any t between is a window part
way down; the game picks. With a depth buffer nothing more is needed:
the pane goes down inside the door, between its card and its skin, and
the door hides it. A renderer with no depth buffer should not draw what
is under `sill` (the creator cuts the pane there).

`extras.gameData.windows` lists them, one entry a window:

| Field | |
|---|---|
| `id`, `node`, `door`, `side` | the part and its node (the same name), its door, `right` or `left` |
| `paneHeight`, `drop`, `full` | as on the node |
| `inCabin` | how far in front of the door's card (inside the cabin) the pane's foot passes on its way down, at most (metres). 0 on most bodies; more where the body's glass stands in from its door card at the belt |
| `opening` | what is open when the window is down: `corners` (file axes; its foot front and back, then its top back and front), `width`, `height`, `out` (the way out of the car through it) |
| `leanOut` | whether someone in the seat beside it (`seat`, as the seat is built) can put an arm and their head out: `level`, `arm` and `head` (from which standing height to which, metres; null: no one), `heights` (the smallest and the tallest the Character Creator makes), `conflicts` for the smallest and the tallest |

`leanOut.level` is a marker, never a refusal: `green` an arm and the
head at every height, `yellow` at some heights (`arm`, `head` say
which), `red` no one's arm or no one's head. Conflicts:
`glassEdgeAboveShoulder`, `frameBelowElbow`, `openingTooSmallForArm`,
`glassEdgeAboveChin`, `frameBelowHead`, `openingTooSmallForHead`,
`pillarBesideHead`, `noSeatBeside`.

As built (the right side; the left is its mirror; millimetres):

| Body | Window | Pane | Drop | All of it | Opening | In cabin | Level | Arm out | Head out |
|---|---|---|---|---|---|---|---|---|---|
| Hot Hatch | `window.door.right` | 469 | 465 | yes | 498 x 457 | 0 | yellow | 1.41 to 2.31 m | 1.3 to 2.23 m |
| Kei Truck | `window.door.right` | 692 | 364 | no | 824 x 364 | 0 | yellow | 1.99 to 2.31 m | 1.83 to 2.31 m |
| Kei Van | `window.door.front.right` | 702 | 403 | no | 657 x 403 | 0 | yellow | 2.0 to 2.31 m | 1.84 to 2.31 m |
| Kei Van | `window.door.rear.right` | 663 | 454 | no | 897 x 454 | 0 | yellow | 1.81 to 2.31 m | 1.67 to 2.31 m |
| Tall Wagon | `window.door.front.right` | 691 | 614 | no | 469 x 614 | 0 | yellow | 1.48 to 2.31 m | 1.36 to 2.31 m |
| Tall Wagon | `window.door.rear.right` | 681 | 631 | no | 715 x 631 | 0 | yellow | 1.41 to 2.31 m | 1.3 to 2.31 m |
| Roadster | `window.door.right` | 277 | 273 | yes | 478 x 268 | 3 | yellow | 1.73 to 2.31 m | 1.6 to 1.76 m |
| Gullwing Coupe | `window.door.right` | 299 | 295 | yes | 615 x 265 | 3 | yellow | 1.75 to 2.31 m | 1.62 to 1.74 m |
| Micro Van | `window.door.right` | 618 | 327 | no | 531 x 327 | 0 | yellow | 1.95 to 2.31 m | 1.8 to 2.2 m |
| Retro Coupe | `window.door.right` | 419 | 415 | yes | 682 x 413 | 19 | yellow | 1.25 to 2.31 m | 1.15 to 1.96 m |
| Kei 4x4 | `window.door.right` | 525 | 521 | yes | 746 x 521 | 0 | yellow | 1.06 to 2.31 m | 0.98 to 2.15 m |

The Kei Truck's, the Kei Van's and the Micro Van's doors are shallower
than their tall panes, so about half of each pane goes down.

Checked on every body (`packages/car_kit/test/windows_test.dart`: the
part on its door, the pane inside the door's hollow all the way down,
cut at the belt and whole again shut, drawn in order half down and
down, every damage stage riding it, the node, its `extras` and the game
data read back from the `.glb`). Review sheet:
`packages/car_kit/tool/windows_sheet_test.dart`.

### Cars: Parts that come off

`extras.racing.breakOff.pieces` lists the pieces a wreck can throw off the car,
each its own nodes in the file, so a game tears them off and throws them
as bodies of their own (master list 10l; `breakOff.how` says it in short):

| key | meaning |
|---|---|
| `id` | `mirror.right`, `mirror.left`, `headlight.right`, ..., `taillight.*`, `bumper.front`, `bumper.rear`, `bonnet`, `boot`, `door.right`, `door.left` (the damage part's ids, Cars: Damage), `exhaust` (or `exhaust.right`, `exhaust.left`: a fitted exhaust's broken-off pipes), `weapon.roof`, `weapon.bonnet`, `weapon.side.right` / `.left` (a weapon that is fitted), `wheel.<wheel>` |
| `looseOf` | only on an exhaust's pipes: the damage part they broke off (`exhaust`). Their `nodes` are the hidden loose nodes (Cars: Damage), not nodes of a stage: set that part to `stage` (the stub is left on the car), then show these nodes and throw them |
| `part`, `stage` | the damage part (Cars: Damage) it is a piece of, and the stage it comes off at (`wrecked`): show the part at that stage, then take off its `nodes` (a mirror is the mirror nodes of its door's wrecked stage; the door keeps the rest) |
| `nodes` | the nodes to take off together (keep each one's place in the world when taking it off). A wheel: every tyre-state node of it (only the one shown is seen) |
| `order` | which go first: 1 mirrors, 2 lamps, 3 bumpers, exhaust pipes and weapons (before the panel they are on), 4 bonnet and boot, 5 doors, 6 wheels. A game may throw any of them, in any order, or none |
| `massKg` | an estimate from its size and what it is (a game's physics may use its own) |
| `centre`, `size` | its box's middle and size, file axes: the body's centre of mass and its collision box |
| `out` | a unit vector, out from the car's middle and up: the way it flies when torn off (how fast and its spin are the game's) |
| `debris` | `glass` (lamps, mirrors), `plastic` (bumpers) or `metal`: vfx_kit's `debrisRig(debris)` |
| `impact` | where it tears off: a racing seat (its centre, `z` out of the car) for that debris rig |

**Fading a broken piece away** takes one number, not several versions in
the file: when a piece has lain long enough, copy its materials, set them
to blend (`alphaMode` BLEND in glTF words) and run the alpha of
`baseColorFactor` from 1 to 0, then delete the piece. Fade what lies over
it (blood, mud, snow, bullet holes) by the same number. Copy the materials
first: the car still wears the same ones. The same goes for weapons and
armour knocked off, and for any other thing in these files. How long a
piece lies, and how fast it goes, is the game's.

The pieces come from the damage stages in the file: with **Damage stages
in .glb** off, a car has only its wheels to throw (the parts' wrecked
stages are not in the file).

Checked on every body, plain and kitted (`packages/car_kit/test/racing_seats_test.dart`:
every piece's nodes in the file and in its part's wrecked stage, its
centre the loaded nodes' box, sane masses, `out` up and away). Review
sheet: `racing_fx_sheet_test.dart` MODE=breakoff (a wreck throwing every
piece by its `out`, mass and order, its debris at its impact seat).

### Cars: Paint and livery

Everything painted on a car (its finish, patterns, livery, numbers,
lettering, wear) is in the file's body picture (the texture `car`, 256
texels square) exactly as the creator shows it, on all nine bodies;
nothing of it is drawn at run time. What a game may want to change or
know is in `gameData`:

- `paint`: `finish` (`solid`, `metallic`, `pearl`, `candy`, `flake`,
  `shift`, `satin`, `matte`, `primer`), `color` and `second` (opaque
  ARGB numbers) and `twoTone` (where the second colour goes: `sills`,
  `mono`, `halves`, `roof`, `roofSills`, `bonnet`). `secondFinish`
  (`carbon`, `satin`, `matte`) is there only when the second colour has
  a finish of its own; the weave is painted in the picture.
- **Colour shift** (`finish: shift`): `paint.shift` is the two ends,
  `[body colour, shift colour]`. The file has the turn baked in by the
  way each panel faces (the body colour low on the sides, the shift
  colour on the roof, the bonnet and the shoulders, and a step on round
  the colours in the vertex colours of the faces that tip to the ends).
  That is the whole look for a fixed-light game. A game with a shader
  of its own may instead turn between the two colours by the view
  angle; it picks, the file carries both.
- `livery.pattern` and `livery.patternColors`: the paint pattern's id
  (`none`, `polkaDots`, `starField`, `stars`, `doorSlash`,
  `pinstripes`, `scallops`, `lace`, `woodgrain`, `speedLines`, `waves`,
  `sunset`, `swooshSplit`, `vFront`) and the colours it uses (one or
  two opaque ARGB numbers). `livery.livery` and `livery.colors` are the
  livery's, as before (new ids: `lightning`, `diagonalBands`, `broadcast`,
  `sunrise`, and the manga liveries `mangaInk`, `mangaTone`,
  `mangaSpeed`, `mangaBurst`, `mangaSpot`: for those `livery.colors` is
  the ink, then the tone or spot colour (`mangaInk`: the ink alone), and
  the paper is the car's `paint` colour). Both are already painted in the picture; the ids are for
  a game that wants to name or sort cars by their paintwork.
- The show paint jobs are liveries too, on every body, with or without a
  body kit. `livery.livery` is the id and `livery.colors` its colours in
  this order (the ground between them is the car's `paint` colour):

  | id | `livery.colors` |
  |---|---|
  | `monsterFace` | skin, mouth, teeth and eyes |
  | `flowingHair` | three hair colours (the others are mixed from them) |
  | `candyPanels` | panels, borders, second borders |
  | `webFans` | panels, web and borders |
  | `showScrolls` | spears, scrolls and lines |
  | `tornOpen` | bare metal, works inside |
  | `folkFlowers` | petals, leaves and outline, middles |
  | `colourGrid`, `serape`, `pixels`, `colourBands` | the three the rest are mixed from |
  | `comicSunset` | the two colours of the fade, ink |
  | `boneDriver` | bones, seat, ink |
  | `koiWaves` | fish, waves, foam |
  | `lineScallops` | borders, second lines |
  | `streetShapes`, `neonGeometry` | three shape colours |
  | `flameLicks` | flames, their edge |
  | `galaxy` | deep cloud, bright cloud, glow |

  They are painted in the same `car` picture as any livery: nothing for a
  game to switch on. Bolt-on parts (box arches, skirts, a wing) are
  painted in the car's plain `paint` colour, as with every livery.
- `livery.number` (the numerals, or null), `livery.numberStyle`
  (`plain`, `panel`, `roundel`, `disc`, `board`, `shadowed`, `sprayed`:
  rough numerals sprayed on by hand),
  `livery.numberTop` (`none`, `bonnet`, `roof`, `both`: where it is
  painted besides the doors) and `livery.numberColors` (two opaque ARGB
  numbers; used by `disc`, `board`, `shadowed`, `sprayed` and the roof's
  number board). A game that numbers
  its own grid sets the design's text `number` and builds each car; the
  numerals are part of the picture.
- `livery.script` (the side script's words, when it has one) and
  `livery.sign` (`style`: `arch`, `oval`, `panel`, `menu`; `name` and
  `line`: the words as typed), with `livery.letterColors` (two opaque
  ARGB numbers). The lettering is painted in the picture on both sides,
  reading the right way on each; the words are in the data so a game can
  show a shop's name in a caption or match a van to its shop.
- **Itasha wrap**: `livery.wrap` (only on a car that has one) is
  `style` (`petals`, `starburst`, `ribbons`, `halftone`, `picture`, and
  the airbrushed murals `flameMural`, `desertMural` and `mural`: the
  picture across each side),
  `colors` (two opaque ARGB numbers) and `picture` (whether a
  character's picture is on it). The backdrop and the picture are
  painted in the body picture like everything else. The picture itself
  is saved in the car's design file (`pictures.wrap`: `w`, `h` and
  `argb`, base64 of the texels as 32-bit ARGB, little-endian, 0 where it
  is cut away; 96 texels a side at most), so a game that builds cars
  from designs can put its own character on any car: set
  `pictures.wrap` and a `wrap` style, and build. The back window's
  sticker `wrapPicture` puts the same picture across the back window: a
  piece of its own, `sticker.rear`, as every back-window sticker is.
- `livery.wear` (`showroom`, `scratched`, `weathered`, `rusty`,
  `barnFind`, `primerDoor`) and `livery.dirt`: the condition painted in
  the picture. **Barn find** also rusts the wheels' tiles and fades the
  small paint tiles (door jambs, painted kit parts), so the whole file
  is the neglected car. A game that restores a car over time builds the
  same design at each `wear` step and swaps the picture: the shapes and
  the mapping are the same at every step.
- `rims`: `finish` (`painted`, `polishedLip`, `chrome`, `gold`,
  `gunmetal`) and the rims' colours `front` and `rear` (opaque ARGB; the
  same unless the design's `rimRear` is `own`). The four wheels share
  the picture's wheel tiles, so a front/back split is carried in the
  wheels' own vertex colours (`COLOR_0` of `wheel.front.*` and
  `wheel.rear.*`, which every glTF loader multiplies into the picture):
  nothing for a game to do. A game that recolours rims itself can
  multiply a wheel node's colour the same way.
- **Metal flake** (`finish: flake`): the flakes are texels of the
  picture; draw it unfiltered (`textureFilter: nearest`) to keep them
  crisp.

### Cars: Taxi and patrol parts

A car can carry a taxi's or a patrol car's parts (master list 10m2), on
every body with a roof (the fare meter: every body with a cabin). They
are the Car Creator's **Taxi & patrol** category: design slots
`roofSign` (`none`, `taxiLantern`, `taxiGlobe`, `patrolBar`, `patrolVee`
(the swept light bar), `beacon` (one beacon on a magnet foot, over the
driver)), `fareMeter` (`none`, `dash`) and `doorCrest` (`none`,
`crestLantern`, `crestChecker`, `crestPatrol`, `crestTower`,
`crestLeaf`: made-up marks, painted on the middle of each front door;
a race number has that place first), and colours `sign` (the sign's
lens), `signMark` (the mark on it), `beacon` (a light bar's left half,
a single beacon) and `beacon2` (a light bar's right half). A sign or a
bar takes the roof rack's place. The push bar is a front bumper
(`bumperF: pushBar`); the liveries `cabBand`, `cabDoors`,
`patrolHalves` and `patrolBand` are the livery's (`livery`). The
ready-made looks (car_kit's `taxiLooks`, `patrolLooks`) are colourways
with these parts: a design that used one is a plain design.

**Nodes** (only those the car has):

| Node | What |
|---|---|
| `roof.sign` | what the sign, the bar or the beacon stands on: its stand and feet (cut to the roof's slope, on the roof's true surface) and the bar's siren speaker |
| `light.sign` | a taxi sign's lens with its mark (lamp `sign`) |
| `light.beacon.left`, `light.beacon.right` | a light bar's two halves (lamp `beacon`, `side` -1 / 1) |
| `light.beacon` | a single beacon (lamp `beacon`, `side` 0) |
| `light.meter` | the fare meter on the dash, before the passenger, turned to the driver; its display is the lamp (lamp `meter`, on the `cabin` page) |
| `pushbar` | the push bar on the front bumper |

Each lamp has its lit look beside it, hidden: `light.sign.lit`,
`light.beacon.left.lit`, `light.beacon.right.lit`, `light.beacon.lit`,
`light.meter.lit` (`extras: {litOf, lamp, visible: false}`), as every
lamp (Cars: `<name>.glb`, Lamps). The lit sign is hot at its middle,
its mark a dark shape on it; a lit beacon is its colour at full; the
meter's lit display is its digits' glow (`0xFFFF6A30`). They are also
in `gameData.lights` (kinds `sign`, `beacon`, `meter`, each with its
`node`, `litNode`, `position`, `color`).

**Switches** (car_kit's `CarLights`; `CarGlbSwitches.lights` does them
on a car read from the .glb, as the creator does): `sign` (the sign
lit), `meter` (the meter's display on), `beacon` (the beacons on),
`beaconLeft` and `beaconRight` (which halves are lit while `beacon` is
on; a single beacon goes with `beaconLeft`). Steady: `beacon` with both
halves. All off to start; `CarLights.toJson` leaves them out while off.

**`gameData.service`** (absent on a car with none of these parts):

| Key | Value |
|---|---|
| `roof` | the `roofSign` choice |
| `role` | `taxi` (a taxi sign, or a fare meter with no patrol light) or `patrol` (a light bar or a beacon); absent for a crest alone |
| `crest` | the door crest's id, when there is one |
| `sign` | `nodes` (`["light.sign"]`), `color` (the lens, ARGB), `mark` (the mark's colour), `states` (`off`, `lit`) |
| `meter` | `nodes` (`["light.meter"]`), `color` (the display's glow), `states` (`off`, `lit`) |
| `beacon` | `nodes` by side (`left`, `right` for a bar; `middle` for a single beacon), `colors` (`left`, `right`: ARGB), `modes` (`off`, `steady`, `flash`), `pattern` (the pattern the car starts with: `alternate` for a bar, `sweep` for a beacon), `patterns` (every pattern, by id) |

Each of `patterns` is `{label, stepMs, steps}`: `steps` is a list of
`[left, right]` (1 lit, 0 dark), each step `stepMs` milliseconds long,
round and round. The patterns: `alternate` (side to side, 280 ms a
step), `double` (two quick flashes a side, 70 ms), `together` (both
halves on and off, 240 ms) and `sweep` (a turning beacon: on, a short
dark, 150 ms).

**How a game flashes them.** Which mode, which pattern, when the sign is
lit (for hire, hired, off duty) and when the meter runs are the game's
choices: the file carries every lamp's lit look and every pattern, and
the creator decides none of them (its Lamps page only previews them). To
flash: take a pattern from `patterns` (`pattern` is only where the car
starts; any of them goes on any car), keep the time `t` (ms) since the
flashing began, and each frame take step `steps[(t ~/ stepMs) %
steps.length]`; show `light.beacon.left.lit` (and `light.beacon.lit`)
while its `left` is 1, `light.beacon.right.lit` while its `right` is 1,
hiding each lamp's own node while its lit node shows. With car_kit:
`BeaconPattern.lights(lights, t)` gives the `CarLights` for that moment.
Steady: both lit. Off: both dark. A game may make patterns of its own the
same way.

Checked on every body (`packages/car_kit/test/service_test.dart`: the
registry, the paint, every look whole on every body, the export read
back and switched, every pattern step; `service_flush_test.dart`: draw
order on every body, lamps off and lit, doors shut and open; the
creator's page: `apps/character_creator/test/car_test.dart`). Review
sheet: `packages/car_kit/tool/service_sheet_test.dart`.

### Cars: Long tail, bonnet bulge, riveted flares

`bumperR` `longTail` (photo 43): a deck behind the rear bumper, the
body's colour, from above the tail pipe's tip up to the bumper's top,
`longTailReach` (0.32 m) back, its front following the bumper's face;
at its end a tall fin up each side (`longTailFin`, 0.55 m over the
bumper's top), a blade across between their tops. Nodes
`bumper.rear.longTail` (the deck) and `bumper.rear.longTail.fins` (the
fins and the blade); damage part `bumper.rear`. It refuses a wing (its
fins are the tail's wing), the tall takeyari pipes and the shop box.
The file's extras carry `tailParts: {longTail: {nodes, reach, fin,
keepsShut, damagePart}}`. `keepsShut` lists the rear doors it keeps
shut (their movers' ids): doors that swing out sideways (the Micro
Van's and the Kei 4x4's barn doors, twin rear doors) or drop down (the
Kei Truck's tailgate) through its fins and deck. A game leaves them shut
while it is fitted. A lifting hatch or boot lid opens clear over it.

`bonnet` `bulge` (photo 22): a long raised bulge down the bonnet's
middle, tallest at its back (open there toward the windscreen: a dark
mouth in a rim), running
down into the lid near the nose; node `bonnet.addon`, opening with the
bonnet. On a body with no bonnet (a cab-over) it stands down the middle
of the nose panel under the windscreen, most proud at its top.

`overfenders`: the bolt-on riveted flares come in three sizes:
`rivetedSlim` (widen 0.03 m), `riveted` (0.05 m) and `rivetedWide`
(0.08 m; kept under a hinged door's shut line as the box flares are).
Nodes `flare.<axle>.<side>`; their widening is in the wheel fit as
every flare's.

Checked on every body: `packages/car_kit/test/finish_b_test.dart`
(every part on every body, read back from the .glb); review sheets:
`packages/car_kit/tool/finish_sheet_test.dart` SHEETS=b1,b2,b3.

### Cars: Whole fronts (headlights, grille, front bumper)

Six headlights that replace the whole lamp corner of the nose instead of
filling the stock lamp holes, one grille and two front bumpers
(`packages/car_kit/lib/src/parts/kit.dart`, `kit_faces.dart`). Every one
is an option on all nine bodies, with no fit limits. They are saved in
the car's `design` under the usual keys, and exported as pieces like any
other kit part.

| Design key | Option id | Name in the creator | What |
|------------|-----------|---------------------|------|
| `headlights` | `roundEyes` | Round eyes | one big round lamp in a deep chrome bezel at each corner of a smooth nose, a round amber indicator by it |
| `headlights` | `frogEye` | Frog eyes | big round lamps in long pods of the body colour, standing high and proud of the nose |
| `headlights` | `popUp` | Pop-up headlights | lamp boxes that rise out of the bonnet (out of the nose on the Kei Truck and the Kei Van, which have no bonnet), the lamp on each box's front; down, the nose is smooth (a part that opens: below) |
| `headlights` | `cutIn` | Cut-in | a round lamp and a small one beside it, sunk in funnels cut into a smooth nose |
| `headlights` | `boxFour` | Box four | two square lamps a side in a black box standing on the nose, an amber indicator at its outer end |
| `headlights` | `slim` | Slim | a thin lamp strip right across each corner of a smooth nose |
| `grille` | `chromeBar` | Chrome bars | bright bars in a dark band right across the nose, from lamp to lamp |
| `bumperF` | `overrider` | Chrome blade | a slim chromed blade on brackets, two upright overriders on it |
| `bumperF` | `wideMouth` | Wide mouth | a deep jaw, its mouth open right across: an intercooler's core shows in it, a brake duct each side |

Every `bumperF` and `bumperR` fits every body. On a body whose bumper
is shorter than 200 mm (the Kei 4x4) the steel `rally` and `winch`
front bumpers hang below the body's line to a 200 mm face (closed
underneath; the node `bumper.front.nose` reaches lower: use its bounds
for ground clearance), and the `step` rear bumper's girder fills the
bumper's face. `headlights` `roundTwin` fits every body (on a narrow
socket the two round lamps are smaller, in the socket's dark surround).
`roofRack` `rack`, `basket` and `ladder` fit every body (the Roadster's
short roof too; on a short roof `roof.ladder` overhangs `roof.rack`).

(The older ids are unchanged: `headlights` `rect`, `roundSingle`,
`roundTwin`, `roundPod`, `square`, `slant`; `grille` `stock`, `mesh`,
`slats`, `chromeRetro`, `ribbed`, `delete`, `intercooler`; `bumperF`
`stock`, `lip`, `aero`, `rally`, `chunky`, `steelBar`, `bullBar`,
`pushBar`, `winch`.) New: `bumperF` `micro` (the nose and bumper one
smooth moulding in the first colour: the second colour and its line
stop at the bumper's ends, no intakes; a rounded bumper standing 52 mm
out of the nose's line right across and round the corners, a dark slot
under it; the front plate stands on it; node `bumper.front.micro` is
the rounded moulding, `bumper.front.nose` the nose's skin over and
under it, damage part `bumper.front`).

**Piece names** (nodes in the .glb; `<side>` is `right` or `left`):

| Node | With | What |
|------|------|------|
| `pod.<side>` | `roundEyes`, `frogEye`, `boxFour`, `slim`, `cutIn` (and the older `roundPod`) | the panel over the body's own lamp socket, in the body's paint; the lamps stand on it or are sunk in it |
| `light.head.<side>` | every headlight | the head lamp (a lamp piece: `extras.lamp: "head"`, with its hidden `light.head.<side>.lit` beside it, as every lamp) |
| `light.head.<side>.high` | `boxFour` | the second square lamp of the box, a lamp piece of its own (`extras.lamp: "high"`: lit on high beam only) |
| `lid.head.<side>` | `popUp` | the box's lid, flush in the bonnet when down, in the body's paint |
| `lid.head.<side>.under` | `popUp` | the box's dark inside |
| `lid.head.<side>.box` | `popUp` | the box's sides |
| `lens.head.<side>` | `popUp` | the lamp's glass, on the box's front |

The front number plate (`plate.front`) now stands just before whichever
bumper is fitted (a deep jaw or the wide mouth no longer half buries it).

**Pop-up headlights: the part `lamps`.** With `headlights: "popUp"` the
file has one more part that opens, written like a door or the bonnet: a
node named **`lamps`** at the boxes' hinge line (one line across the car:
both boxes turn together), with

```json
"extras": {"opens": true, "axis": [x, y, z], "openAngle": 0.62}
```

and each box's pieces (`lid.head.<side>`, `.under`, `.box`, the lamp
`light.head.<side>` and its glass `lens.head.<side>`) under it, each side
on its own part (below). To
raise the boxes, turn the `lamps` node about `axis` through the node by
`openAngle` times how far up (0 down, 1 up): 0.62 radians on a body with
a bonnet, 1.2 on the Kei Truck and the Kei Van, whose boxes swing out of
the nose (the full story is in Size, Parts that open). In car_kit the
pose key is the same name: `CarPose({'lamps': 1})`, and
`CarPose.allOpen` includes it. A car without pop-up headlights has no
`lamps` node.

Each head lamp in a box says so in **`gameData.lights`**: every entry
on the boxes (the head lamp, and any `.high` part of it; the
indicators `light.head.*.ind` stay on the nose and have none) carries
**`behind: "lamps"`**:

```json
{"kind": "head", "node": "light.head.right", "side": "right",
 "position": […], "direction": […], "color": …, "behind": "lamps"}
```

It means: this lamp is hidden until the part named there is open. **A
game raises the boxes before lighting the lamps** (and may shut them again
when the lights go off): on "lights on", turn `lamps` to open, then
switch the head lamps to their lit nodes as for any car. Lamps without
`behind` (every other headlight, and this car's fogs, tail lamps and
other lamps) light straight away. How fast the boxes move, and whether
they stay up by day, is the game's choice: the file ships the boxes down
with the lights off, like everything else that opens.

**One lamp at a time (a wink): the parts `wink.right` and `wink.left`.**
Under `lamps` each box stands on a part of its own, about the same line,
with `extras: {opens: true, on: "lamps", axis, openAngle}`; its
`openAngle` is `lamps`' the other way. With `lamps` up, turn one by its
`openAngle` and that box is shut again while the other stays up; any part
of it is a lid that far down. Left alone (0) both go with `lamps`, so a
game that only wants the lights ignores them. Each lamp's entry in
`gameData.lights` names its own in `shutBy` (`"wink.right"`). In car_kit:
`CarPose({'lamps': 1, 'wink.right': 1})`; with the head lamps lit `lamps`
is up by itself. `CarPose.allOpen` leaves both at 0.

With damage, the boxes belong to their side's headlight part (Cars:
Damage): they change and come off with it.

Checked on every body, read back from the .glb
(`packages/car_kit/test/faces_test.dart`: every option, the pieces, the
`lamps` part and `behind`; `faces_flush_test.dart`: the drawing order).
Sheets: `packages/car_kit/tool/japan_sheet_test.dart`
`SHEETS=faces,faceparts,facesets`.

### Cars: Wipers

Every car has two windscreen wipers and two washer nozzles, on all nine
bodies, whatever its roof, nose or driving side. They are not an option:
a game that wants none hides the nodes.

- **`wiper.driver`** (hinged by the driver's pillar) and
  **`wiper.middle`**: parts that open, like a door
  (`extras: {opens: true, axis, openAngle}`), each with its mesh under it.
  As saved they lie along the foot of the glass; turned by `openAngle`
  they are at the end of their sweep. **To wipe**: turn both together
  from 0 to `openAngle` and back, for example by
  `openAngle * (0.5 - 0.5 * cos(2 * pi * t / seconds))`. They stay 3 to
  24 mm off the glass all the way. `CarPose.allOpen` leaves them down.
- **`washer.right`** and **`washer.left`**: the nozzles, on the bonnet
  (under its node, so they go up with it) or on the nose of a cab-over.
- **Damage**: the wipers go with the `windscreen` part, bent further off the
  glass at each stage and still there when it is smashed
  (`wiper.driver.damaged`... under the wiper's own node, so they still
  wipe); the nozzles go with `bonnet`.

`extras.gameData.wipers` (file axes, metres, seconds):

| Field | |
|---|---|
| `glass` | the windscreen as a flat pane: `node`, `corners` (its foot, left then right, then its top, right then left), `out` (the way it faces). Water, frost or anything else a game lays on the glass goes on this |
| `blades` | each: `node`, `hinge`, `from` and `to` (how far along it its rubber starts and ends), `parked` (the way it points lying down), `sweep` (radians). What a blade has wiped is what lies between `from` and `to` from its hinge, up to its turn so far |
| `seconds` | a sweep over and back: `slow` and `fast`. A suggestion |
| `washers` | each: `node`, `position`, `lands` (where on the glass its jet hits), `direction` and `speed` to throw it at so that it gets there, falling at 9.81, in `seconds` |

The water itself is two effects from the Effects screen (vfx_kit,
`washer.dart`): **`washer_jet`**, its pivot at `position`, turned along
`direction`, and **`washer_splash`** at `lands`, laid on the glass (facing
`out`, its top up the slope). Both loop while the washers run. A third is
the water as it lies there, landing, creeping down and drying in two
seconds: **`washer_drops`**, played once, laid on the glass with its pivot
at the middle of `glass`; draw only what is on the glass and what no blade
has wiped yet (`blades`). When they
run, how fast the wipers go and whether rain starts them is the game's.

Checked by `packages/car_kit/test/wipers_test.dart` on every body, driven
from either side, with every roof and nose: on the glass and inside its
edges all the way over, the two never meeting, the jets landing where
they say, and the same read back from the file.

#### Cars: Lifted high

A car on High lift or Sky lift (300 or 370 mm over stock) has suspension
of its own under it, as nodes of its own:

| Node | |
|---|---|
| `axle.<wheel>` (`axle.front.right`...) | that wheel's half of its axle, with the shock's rod; `extras.axleOf` says whose. It stays with its wheel: raise and lower it by as much as the wheel's hub, do not steer or roll it |
| `lift.springs`, `lift.arms`, `lift.shafts` | the coils, the arms and the shafts: they stay with the body |

The shock's rod slides inside its spring as the two move apart, so
suspension travel needs nothing more. How far a wheel can rise is in
`extras.tyres.wheels.<wheel>.room`, as on every car. A car at any other
height has none of these nodes.

### Cars: Feelings and moves

A car saved on its own as a `.glb` can act: 133 clips, the same names on
all nine bodies (Save menu, **Feelings in .glb**; off, the file is the
plain one described above). Every mood the characters have (`happy`,
`laughter`, `sadness`, `rage`...), every status effect (`status_burning`,
`status_blinded`, `status_healing`..., `poisoned`, `asleep`,
`knocked_out`), `attack` and `hurt`, its moves in a turn-based battle
and two driving stunts (all below). A body without a part an act uses
(a bonnet, a back door) leaves that part of it out. A game pack's cars
have them only when **Feelings and moves of each car packed** is ticked,
with every effect and emote they play in `effects/`: a racing game that
only drives its cars goes without (about 1 MB less a car).

**In a turn-based battle** (`group` `battle`, 24 clips; the car faces its
enemy along +Z):

| Clips | |
|---|---|
| `battle_enter`, `battle_idle`, `battle_step_up_and_back`, `battle_flee` | drives in and stops; waiting its turn; up to the enemy and back; away |
| `battle_attack_jab`, `battle_attack_tail`, `battle_attack_doors`, `battle_attack_stomp`, `battle_special` | attacks: bumper, tail swung round, doors, front wheels; its big one |
| `battle_cast_charge`, `battle_cast` | gathering a spell; letting it go. The car's part only: start the game's own spell at `release` |
| `battle_block_magic`, `battle_summon`, `battle_use_item`, `battle_throw_item` | the game brings the item, and what is summoned |
| `battle_hit_heavy`, `battle_knocked_back`, `battle_dodge` | |
| `battle_limit_break`, `battle_revive`, `battle_level_up` | |
| `battle_victory_donuts`, `battle_victory_three_wheel`, `battle_victory_doors` | three ways to win |

A light hit is `hurt`, going down is `knocked_out`. Where a clip drives
(in, up, away) it is `act.move` that goes: the car's own node stays put,
so a game that wants the car to stay where a clip left it moves the car's
node there as the clip ends.

**Stunts** (`group` `stunt`, 2 clips of 5 seconds). `stunt_spin_wheelstand`:
the car slides round once to its left in a tight spin with its tail out (0.3
to 1.7 s), lifts its nose and goes round once more in a wider arc on its back
wheels alone, front wheels hanging (1.7 to 3.95 s), then drops and settles
where it began, facing the way it did. `stunt_swing_wheelstand`: the same spin
thrown wider and never checked; its nose starts up in the middle of it (1.2
s), carried by the speed of the spin, and it is down at 3.85 s. For both: from
where the car stands it needs 6 m clear to its left, 3.5 m to its right and
4.5 m ahead and behind (checked on every body, slammed to sky high).
`act.move` carries it, pitched about the back wheels, which stay on the
ground. How far it stands up is worked out for the car as built, with its own
bumper, exhaust and tow hitch: at most about 30 degrees, and never so far that
its tail touches the ground. Its tyre smoke is `smoke_puff` off `rearWheel` in
`effects`, thicker as it goes, and its rubber is `tyreMarks`. It loops. A game
picks when it plays.

**The nodes.** The clips move these, all under the car's own node, which
is left to the game to place and drive:

| Node | |
|---|---|
| `act.move` | the whole car: hops, spins, knocked back, tipped on its side, up on its back wheels |
| `act.body` | the body on its springs, with everything on it (doors, seats, glass, lamps) |
| `act.corner.<wheel>` | at each hub (`front.right`...): what steers, and hangs down when the car jumps |
| `act.roll.<wheel>` | under it: the wheel, rolling, in all its tyre states |
| `act.hold.*` | under those two; never move: they let each wheel and calliper keep its own place in its node |
| `act.axle.<wheel>` | only on a car lifted high (Cars: Lifted high): its half of the axle, up and down with the wheel, never steered; named by `corners.<wheel>.axle` |

So **a wheel's own node still says where its hub is** in the car, the same
as in a plain file: what drives a plain car drives this one. A driver sat
in the car goes under `act.body` to rock with it. With no clip playing everything stands where it does
in the plain file. Doors, bonnet, back door, wipers and pop-up lamps are
moved on their own nodes. A clip holds only what it moves: put the rest
back as saved when you change clips.

**What a clip cannot hold** is in `extras.acts` (file axes, metres,
seconds):

| Field | |
|---|---|
| `points` | where effects start: `nose`, `roof`, `mid`, `exhaust`, `rearWheel`, `screen`, `lampLeft`, `lampRight` (its head lamps) are places in `act.body`; `ground` is the ground under the car |
| `corners` | each wheel's two nodes and its `room`: how far it can go up into its arch. No clip goes further |
| `strands` | what holds the car down in a clip that has `strands`: each `from` a place in `act.body` `to` a peg on the ground (the car's own space, it does not move). Draw a pale line from one to the other, about 3 cm thick, or a rope, a web, a chain |
| `list` | one entry a clip, below |

| In `list` | |
|---|---|
| `clip`, `group`, `seconds`, `loops` | `group`: `feeling`, `status`, `battle` or `stunt`. `loops: false`: it does not end as it began; hold its last pose |
| `lights` | which lamps are on from each time `at`: `beam` (`off`, `parking`, `low`, `high`), `brake`, `reverse`, `fogs`, `indicate` |
| `effects` | effects from the Effects screen: `effect`, `at` (when it starts), `until`, `point` with `offset` (along the car as it stands on the ground), `scale`, `tint` and `opacity`, `rate` (how fast it plays), `aim` (which way it points), `drift` (metres a second it moves on by). `follows`: it stays on the car; otherwise it stays where it began. `behind`: the car hides it, and the ground hides what of it would be under the ground. `inside`: seen through the windows only. `flat`: it lies on the ground (see `cast_circle_flat`) |
| `fogPink` | how far the fog lamps glow pink (its blush), as `[[seconds, 0..1], ...]`: only on a car with fog lamps |
| `grey`, `tint` with `tintColor`, `flash` | the car's colour drained, laid over with a colour, and whitened by a hit, each 0..1 over time |
| `emote` | the emote (`id`, the Effects screen's) over `roof`, and its `size` over time |
| `bubble`, `bubbleFrom` | a sleeper's bubble: its radius over time, and where it comes out |
| `strands` | how much of the strands above is there, 0..1 over time |
| `washers` | its washers spray from `at`, the wipers (in the clip) go from `wipeFrom`, and `drops` is the water lying on the glass from its `at`: Cars: Wipers has all three |
| `release` | in a casting clip: when, and where off which `point`, the spell leaves the car. The clip has no spell in it: start the game's own there |
| `tyreMarks` | the rubber its rear wheels leave from `from` on, and how much of it is still there |

None of it has to be used: the clips stand on their own. When a car feels
what, and what a status does, is the game's.

The stunts on slammed, lifted and long-tailed builds is checked by
`packages/car_kit/test/spin_wheelstand_test.dart`.

Checked by `packages/car_kit/test/acts_export_test.dart` on every body:
each clip played back from the file, its body, wheels, doors and lids
where the act puts them, no tyre through its arch, every effect one the
suite has, and the car standing still exactly as in the plain file. The
acts themselves are `packages/car_kit/lib/src/acts/`.

## Monsters: `<name>.glb`

The Monster Creator (Start menu) exports the monster (package
`monster_kit`: a spider, a bat, a rat, a dog, a cat, a slime, a scorpion / crab, a walking mushroom, a fairy, a junkyard ape, a junkyard snake, a junkyard bird, a junkyard cat (bosses) or a junkyard dog, each on its own skeleton; the Monster
row on the first page picks which) as one skinned .glb with every move. Written by monster_kit's `exportMonsterGlb`;
checked on every ready-made spider and every leg count, PS1 and Clean
(`packages/monster_kit/test/glb_export_test.dart`: size and bounds
against the file's own triangles, joints, attach points and clips by
name, the design read back, engine3d reads it with every clip; bats:
`packages/monster_kit/test/bat_test.dart`; rats:
`packages/monster_kit/test/rat_test.dart`; dogs:
`packages/monster_kit/test/dog_export_test.dart`; cats:
`packages/monster_kit/test/cat_export_test.dart` and, with an element,
`packages/monster_kit/test/element_test.dart`; slimes:
`packages/monster_kit/test/slime_test.dart` and `slime_cube_test.dart`, `slime_flesh_test.dart`;
fairies: `packages/monster_kit/test/fairy_test.dart`).

| What | Value |
|------|-------|
| Units / up / facing | metres, +Y up, facing **+Z** (its left +X) |
| Ground | standing on Y = 0 at rest, its body over X = Z = 0 |
| Nodes | node 0 the monster (named after it), then its joints (`body` the root, `abdomen`, `fan`, `jawL`/`jawR`, `palpL`/`palpTipL`/`palpR`/`palpTipR`, and per leg `thigh`, `shin`, `foot` + side and pair, front pair 1: `thighL1`), then the attach points, then the skinned mesh |
| Skin | one mesh, each vertex on one joint (weight 1); bind pose = standing at rest, no turns |
| Materials | unlit: `monster` (its painted page) and, with glass legs, `monster_clear` (`alphaMode: BLEND`); the baked light in `COLOR_0` |
| Attach points | `mouth`, `core`, `head_top` (on `body`), `spinnerets` (on `abdomen`), `leg_L`/`leg_R` (the tips of its front legs, the first pair that is not feelers): empty nodes with `extras.attach` |
| Clips | `idle`, `battleIdle`, `walk`, `run`, `attack`, `castMagic`, `legSpear`, `legJab`, `legScythe`, `venomSpray`, `drumCall`, `hit`, `guard`, `dodge`, `ko`, `victory`; 30 keys a second, joint rotations + the body's translation; each with `extras`: `label`, `duration`, `fps`, `loop`, `group` (`battle` / `field`), `rootSpeed` (walk and run play on the spot: the game moves it at this speed along +Z, m/s), `rootOffset` (dodge: `[x, z]` metres by the end), `events` (`attack`: `hit` at `mouth`; `castMagic`: `cast` at `spinnerets`; `legSpear`, heavy, rears up and leaps in on its front legs: `hit` at `leg_L`; `legJab`, quick: `hit` at `leg_L`; `legScythe`, over everyone, its front legs swept low across the whole front one after the other: `hit` at `leg_R`, then `hit` at `leg_L`; `venomSpray`, over everyone, sweeping from its right to its left: `cast` and three `poison` at `mouth`, at the start, middle and end of the sweep; `drumCall`, calls for help: `call` at `core`). `legSpear`, `legJab`, `legScythe`, `venomSpray` and `drumCall` start and end on `battleIdle`'s first key (`packages/monster_kit/test/spider_attacks_test.dart`) |

Every kind's once-only move with `events` also carries `range` (metres
along the ground from where the monster stands to where its furthest `hit`
lands: how far off to stand its foe; left out when it has no `hit`) and
`advances` (true when the move itself carries the root forward, a lunge or
a leap; false when it stays where it stands). The event words: `hit`, `cast`,
`poison`, `confusion` and `web` (stuck fast): that status goes on (the game
says on whom and for how long), `power` (it grows stronger: the game says
how) and `call` (helpers come: the game says who).

A see-through monster's `monster_clear` material has `extras.clear` (`tint`,
`cover`, `edge`, `shine`: how the creator draws it, as See-through parts
above): glass legs, a bat's sheer wings, and a slime's clear, cloudy or
glowing jelly each have their own numbers.

**Knocked out.** `ko` ends lying on the ground on every monster: its body
itself rests there (at Y = 0), so its last key can be held for as long as a
game likes, with its shadow under it. Nothing needs moving down
(`packages/monster_kit/test/ko_rest_test.dart`, read back from the file too).

**A bat** differs from the spider where this says (the rest is the same):

| What | Value |
|------|-------|
| Ground | at rest it **flies**, wings spread, its body over X = Z = 0 and `game.flyHeight` up (0.6 x its wingspan); its lowest point is not at Y = 0, the origin is the ground under it |
| Nodes | joints `body` (the root), `head`, `jaw`, `earL`/`earR`, per side `arm`, `forearm`, `hand`, `finger3`/`finger4`/`finger5` (at the wrist) and `finger3tip`/`finger4tip`/`finger5tip` (at the knuckles), `hips`, `thigh`, `shin`, `foot` (+ `L`/`R`), `tail1`-`tail3` |
| Skin | the wing, arm-to-leg and tail membranes are one piece whose corners follow **up to 4 joints** (`JOINTS_0`/`WEIGHTS_0`) so they stretch and fold with the fingers; every other vertex on one joint (weight 1) |
| Materials | sheer wings (`game.sheerWings`) are `monster_clear`, tinted `game.clearTint` |
| Attach points | `mouth`, `head_top` (on `head`), `core` (on `body`), `feet` (on `hips`, where it hangs from), `wing_L`/`wing_R` (each wing's tip, on `finger3tip`), `foot_L`/`foot_R` (each foot's toes, on `foot`) |
| Clips | `idle` (hanging upside-down from a perch at `game.hangHeight`: its feet at the top), `hover`, `battleIdle`, `fly`, `glide`, `crawl` (on its wrists and feet, on the ground), `attack` (a bite: `hit` at `mouth`), `castMagic` (a screech, sonar rings: `cast` at `mouth`), `swoop` (heavy: climbs back, hangs there wide, folds and drops feet first: `hit` at `foot_L`), `wingSlap` (quick: `hit` at `wing_L`), `gust` (three great beats at everybody: a `cast` at `core` for each), `dizzySong` (upright, swaying round in rings: `cast` and `confusion` at `mouth`), `callColony` (wheels right round, climbing high, and shrieks at the sky for help: `call` at `mouth`), `darkFlare` (a power-up: wraps itself up small in its wings, then flings them open, roaring: `power` at `core`; these last six start and end on the first key of `battleIdle`), `hit`, `guard` (wings wrapped round), `dodge` (a barrel roll; `rootOffset`), `ko` (falls to the ground), `victory` (a flip); `fly`, `glide` and `crawl` play on the spot with a `rootSpeed` |
| `game` | `rig` (`bat`), `wingspan`, `height`, `bodyLength`, `flyHeight`, `hangHeight`, `tail`, `sizeClass` (`tiny` to `huge` by wingspan), `sheerWings`, `clearTint` |

**A rat** differs from the spider where this says (the rest is the same):

| What | Value |
|------|-------|
| Ground | standing on all fours on Y = 0 at rest, its hips (`body`) over X = Z = 0, nose toward +Z |
| Nodes | joints `body` (the root, at the hips), `chest` (the back bends between them), `head`, `jaw`, `earL`/`earR`, per side `arm`, `forearm`, `hand` and `thigh`, `shin`, `foot` (+ `L`/`R`), `tail1`-`tail5` |
| Skin | the torso follows `body` and `chest` (up to 2 joints a vertex), the tail its five joints (up to 2); every other vertex on one joint (weight 1) |
| Attach points | `mouth`, `head_top` (on `head`), `core` and `back` (on `body`; `back` is on top, for a rider or a load), `tail_tip` (on `tail5`), `hand_L`/`hand_R` (each front paw's toes, on `handL`/`handR`) |
| Clips | `idle` (sniffing), `battleIdle` (alert), `walk`, `run` (a gallop; kangaroo-legged rats hop on their hind legs), `creep` (cautious, low), `sniff` (rears up to investigate), `rest` (lying down), `happy`, `nervous`, `scared` (frozen upright), `irritated` (tail lashing), `threat` (side-on, back arched), `sick` (hunched), `attack` (a bite: `hit` at `mouth`), `castMagic` (a squeal: `cast` at `mouth`), `pounce` (heavy: rears back wriggling, leaps about a body length and pins its foe, springs back: `hit` at `mouth`), `scratch` (quick: `hit` at `hand_R`, then at `hand_L`), `filthShake` (a wet-dog shake over everybody: `cast` and `poison` at `core`), `callPack` (sits up and squeals for help: `call` at `mouth`; these last four start and end on the first key of `battleIdle`, planted paws still), `hit`, `guard` (curled up), `dodge` (a hop to its left; `rootOffset`), `ko` (keels over on its side), `victory` (hops on its hind legs); `walk`, `run` and `creep` play on the spot with a `rootSpeed`. Every key has the rat on the ground (or off it only while it hops) |
| `game` | `rig` (`rat`), `bodyLength` (nose to rump), `tailLength`, `height`, `shoulderHeight`, `legs`, `tail`, `coat`, `sizeClass` (`tiny` to `large` by length) |

**Moves every four-legged monster has** (rat, dog, cat; checked on every
build by `packages/monster_kit/test/pet_checks.dart`): `idle`,
`battleIdle`, `walk`, `run`, `creep`, `sniff`, `rest`, `happy`, `nervous`,
`scared`, `irritated`, `threat`, `sick`, `attack`, `castMagic`, `hit`,
`guard`, `dodge`, `ko`, `victory`.
Only the rat has these four attacks: `pounce`, `scratch`, `filthShake`,
`callPack`. (A cat has a `pounce` and dogs and cats a `scratch` too, but
those are play and an itch: they carry no `hit`.)

**A dog** differs from the spider where this says (the rest is the same):

| What | Value |
|------|-------|
| Ground | standing on all fours on Y = 0 at rest, its hips (`body`) over X = Z = 0, nose toward +Z |
| Nodes | one skeleton for every dog: `body` (the root, at the hips), `loin`, `chest`, `neck`, `head`, `jaw`, `tongue`, `lidL`/`lidR` (the eyelids: open at rest, shut by turning down over the eye), `earL`/`earR` and `earTipL`/`earTipR`, `tail1`-`tail5`; front legs on `chest`: `shoulder`, `elbow`, `wrist`, `pawF` (+ `L`/`R`); hind legs on `body`: `hip`, `knee`, `hock`, `pawH` (+ `L`/`R`). The elbow points back, the knee forward (up by the belly), the hock back |
| Skin | the trunk and neck follow `body`, `loin`, `chest`, `neck` and the legs' top joints; each leg its own joints; the ears and tail theirs (up to 4 joints a vertex). Head, jaw, tongue, paws, collar and fur tufts ride one joint each |
| Attach points | `mouth`, `head_top` (on `head`), `core` (on `loin`), `back` (on top, for a rider or a load), `tail_tip` (on `tail5`), `collar` (under the throat, for a lead or a tag) |
| Clips | friendly set (`group` `field`): `idle` (standing), `walk`, `trot`, `run` (a gallop), `creep` (low, stalking), `sniff` (nose to the ground), `sit`, `lie`, `rest` (lying, head down), `sleep`, `bark` (three `bark` cues at `mouth`), `happy` (tail wag), `scratch`, `beg`, `nervous`, `scared`, `irritated`, `sick`. Enemy set (`group` `battle`): `battleIdle`, `threat`, `attack` (a bite: `hit` at `mouth`), `castMagic` (a howl: `cast` at `mouth`), `hit`, `guard`, `dodge` (a hop aside; `rootOffset`), `ko` (falls on its side), `victory` (a play bow and a hop). Every id the rat has is here but the rat's own `pounce`, `filthShake` and `callPack` (its `scratch` is an attack, the dog's is only scratching an itch), so a battle that keeps to the shared ids runs a rat or a dog unchanged; a game picks either set, or both. `walk`, `trot`, `run` and `creep` play on the spot with a `rootSpeed`: moved at that speed along +Z, every paw on the ground stays where it stands (checked: under 0.4% of the dog's size, on every build and size) |
| `game` | `rig` (`dog`), `bodyLength` (nose to rump), `height`, `shoulderHeight`, `build`, `coat`, `tail`, `collar`, `sizeClass` (`small`, `medium`, `large` by size) |

**A cat** is a dog here (the same joints, skin and attach points) but for this:

| What | Value |
|------|-------|
| Clips | friendly set (`group` `field`): `idle`, `walk`, `trot` (tail up), `run` (bounding), `creep` (a stalk, low), `sniff`, `sit` (upright, tail swept round), `loaf` (paws tucked under), `lie`, `rest`, `sleep` (eyes shut), `stretch` (front down, rump up, then a yawn), `groom` (washing a paw), `meow` (two `meow` cues at `mouth`), `happy` (tail up, treading), `scratch`, `pounce` (a wiggle and a leap; `rootOffset`, `land` at `mouth`), `nervous`, `scared`, `irritated` (tail lashing), `sick`. Enemy set (`group` `battle`): `battleIdle`, `threat` (a hiss side-on, back arched), `attack` (a swipe and a bite: `hit` at `mouth`), `castMagic` (a yowl: `cast` at `mouth`), `hit`, `guard`, `dodge` (`rootOffset`), `ko`, `victory`. It has no `bark` or `beg`; every id the rat has is here but the rat's own `filthShake` and `callPack` (the rat's `pounce` and `scratch` are attacks with a `hit`; the cat's are play and an itch). Steps are checked as the dog's are |
| `game` | `rig` (`cat`) and the dog's keys; `sizeClass` `small`, `medium`, `large` for a cat |

**An element** (fire on a cat, water on a scorpion / crab, poison on a walking mushroom, electricity on a dog, a slime or a scorpion / crab, rock on a scorpion / crab or a slime; `packages/monster_kit/lib/src/elements.dart`, `rock.dart`).
Three choices that mix freely, each in the file on its own; a monster with
none of them has none of this. Read back by
`packages/monster_kit/test/element_test.dart` and `rock_test.dart`.

| What | Value |
|------|-------|
| Skin | painted into `monster`'s own page, so an unlit game needs nothing more. What of it glows is also a second picture, black elsewhere: the `emissiveTexture` of `monster` (`monster_glow_map`), for a game that lights its monsters or adds a bloom |
| Flames | in the one skinned mesh, on the material `monster_glow` (unlit, `alphaMode: MASK`, double sided, its own small picture, also its `emissiveTexture`; `extras.fogged: false`). Each flame has a joint, `flame1`, `flame2`..., on the joint it stands on. Every clip turns and scales them: they rise straight up whatever the body does, lean back the faster it goes, flicker, and shrink to nothing where the body lies on them. At the two ends of a move that starts and ends on `battleIdle`'s first key they are as they are there, so nothing jumps between moves. To put a fire out or let it flare, scale those joints over the clip |
| Vents (water) | made and moved as flames are, on joints `jet1`, `jet2`...: columns of water that spurt, each in its own time |
| Weed (water) | hanging strands on joints `weed1`, `weed2`..., drawn on `monster` itself (lit like the body). Every clip turns and scales them: they hang straight down, trail behind when it moves and gather up where they reach the ground |
| Spore plumes (poison) | made and moved as flames are, on joints `plume1`, `plume2`... on the cap: spores blowing off it |
| Creepers (poison) | thorny strands hanging from the cap's rim on joints `vine1`, `vine2`..., made and moved as weed is |
| Arcs (electric) | crooked bolts made as flames are, on joints `arc1`, `arc2`... A clip scales each from one point of the body to another (pincer to pincer, tooth to tooth, sting to ground) for the moments it leaps, and to a speck at all others: play the clip and the sparks are in it, in time. A bolt that strikes the ground stops at `y` 0, where a `flash1` lies flat for as long. `game.element.sparks` says when |
| A scorpion's lit tail (electric) | a glowing sting is part of the mesh on `monster_glow`; a plasma ball is a dark glass ball on `monster` with its light and its threads (joints `filament1`...) on `monster_glow`, wandering in every clip. The attach point `tail_tip` is at the point of the sting in both |
| Scruff (electric, dog) | clumps of hair on joints `bristle1`..., on `monster`: flat, half up in `battleIdle`, on end as it attacks or snarls |
| Lights (electric, slime) | lit spots on joints `light1`..., on `monster_glow`, pulsing in every clip |
| Stones (rock) | slabs, geodes and fool's gold are in the mesh on `monster`, fixed to the joint they grow from (on a slime, skinned as its jelly is there), so they need nothing from a game. Crystals are the same on `monster_clear`: `alphaMode: BLEND` at alpha 0.66, with the exact look in the material's `extras.clear` as for any see-through part. `monster`'s page is then twice as wide and high (its own picture in one corner, the stones' in the rest): 256 px on PS1. Nothing of rock glows: no `monster_glow`, no glow map. With a crystal for a sting, `tail_tip` is at its point |
| Staying effects | extras `effects`, a list: `effect` (a vfx_kit effect: `coat_embers`, `coat_drips`, `mouth_froth`, `coat_spores`, `mouth_drool`, `coat_sparks`, `coat_motes`), `tinted` (the version of it in the game pack nearest to the monster's colour), `colour` (the exact one, `#rrggbb`), `at` (an attach point or joint of this file), `metres` (how wide to draw it), `start` (seconds into the loop to begin at, so two are never in step), `loop` (true). Play them for as long as it lives, whatever clip is on: a picture facing the camera, upright, its pivot at `at` |
| `game.element` | `elements` (`["fire"]`, `["water"]`, `["poison"]`, `["electric"]` or `["rock"]`), `skin`, `parts`, `effect` (the options picked), `glow` and `glowHot` (`#rrggbb`), `flames`: `joint`, `on` (the joint it stands on), `group` (`back`, `tail`, `paw`), `metres` high; for water `jets` and `weed` instead, the same keys (`metres` long for weed); for poison `plumes` and `vines` (`metres` long for vines); for electric `arcs`, `lights`, `filaments`, `flashes` and `bristles`; for rock `stones`, a list of `kind` (`crystal`, `point` (the sting), `geode`, `gold`, `slab`), `on` (the joint it grows from) and `metres` (how big), and `ore` (`#rrggbb`, the fool's gold): where to knock a crystal off, drop a gem or ring a blow on stone |
| `game.element.sparks` (electric) | by clip id, a list of the moments current leaps in it: `at` (seconds into the clip), `seconds` (how long), `group` (`pincerL`, `pincerR`, `jaws`, `arc`, `zap`; a dog's `teeth`, `back0`-`back4`), `from` and `to` (joints of this file; `to` is `ground` for a bolt into the ground). For a crackle, a flash of light or a hit on the ground: the picture is in the clip already. A clip that is not listed has none |
| Size | `game.height` is the body's, without its flames; `bounds` holds them too |
| Colour variants | each colour set has its own `v<n>_monster_glow` and `v<n>_monster_glow_map` beside `v<n>_monster` |

**Made out of stones** (`elementSkin` `rockMade`, on a scorpion / crab): the
whole body is stones, each rigid on one joint (every corner hangs on that
joint alone), so a game can let any of them fall, or knock one off by
scaling its joint to 0. `game.madeOf` is `stone`. Its page is twice as wide
and high, as with rock grown on it; crystals, geodes and cubes that grow out
of its stones have the bottom right quarter of it. `game.leftOut` is there
only when something picked is not on it in full: what, and why
(`{"pattern": "bare rock has no skin to be marked"}`). Everything else picked
is on it, in stone. Besides what bare rock cannot have, it can hold:

- `ornaments`: some of its small spikes and ridges are left off. This only
  happens on a monster with a great many parts at once (ten legs, a segmented
  back, spiny claws and geodes, say), which would go over 3,200 triangles.
  Every stone is cut simpler first, and a few small spikes go only if that is
  not enough. Its body, legs, claws, tail and eyes are always whole.
- `eyes`: "Scorpion (on top)" eyes on a scorpion's shell are its two big eyes
  only; the six small ones would be under its stones. Other shells have all
  of them.

With crystals, geodes or fool's gold on it, whole stones of it (on its legs,
claws and tail) are broken open and have them inside, rooted in the rock; its
body is the same as without them.

Read back by `packages/monster_kit/test/stone_scorpion_test.dart`;
`stone_budget_test.dart` holds every shell plate with every element's part
under 3,200 triangles.

**A flat jelly slime with a big mouth** keeps its chin and what is in its mouth
over its foot, and its foot on the ground, in every clip: it is pressed only as
flat, and opens only as wide, as that leaves it. Read back by the
`slime_bases`, `slime_battle` and `slime_moves` tests.

**A slime made out of stones** (`elementSkin` `rockMade`, on any of the ten
shapes): its shape is a heap of chunks, each whole and rigid on a joint of its
own, `stone1`, `stone2`... (children of `body`; `stone1` is the heart they lie
round). Tendrils are rows of stones, and horns, spikes, leaves, droplets and
the ledges over its eyes are stones too. Every clip turns and moves each
`stone<n>` (rotation and translation tracks): play the clip and they shift on
each other, slide, fall apart in `ko` and come back together. To let a game's
own physics have them, take each where the clip has it and let go: every
stone is a closed solid. `game.madeOf` is `stone`, `game.stones` how many its
body has (without tendrils and what lies round its foot).

- Crystals, geodes and fool's gold are in stones of it that are broken open;
  `game.element.stones` lists each one's `kind`, the stone it is in (`on`:
  `stone<n>`) and its size (`metres`).
- `game.leftOut` names what was picked and is not on it, with why:
  `surface` (but smooth and spiny), `veins`, `finish` (but solid), `inside`,
  `digest` and `skullJaw` (rock cannot be seen into), `mouth` (a smile, cat
  mouth or frown is a plain break in the rock), and, only where no stone has
  room for it, `eyes`, `top`, `tendrils`, `base` or `elementParts`. Nothing
  else picked is missing.

- The battle blows `bodySlam`, `lash`, `splash`, `swellUp` and
  `callBlobs`, start and end with every joint where the first key of
  `battleIdle` has it, so a game can cut from that to them and back with no
  blend. Its stones are heavy and come after what they are told, and the moves
  allow for that: a blow lands on its `events` time.
- In every clip, `ko` too, its lowest stone stands on the ground (on the
  clip's path in a leap), and nothing it is made of or carries goes under it.
  What lies round its foot stays there when it leaps.
- At rest a crystal or cube that reaches lower than its stones has all of it
  stand that much higher (millimetres): `body` is then not at 0 in the rest
  pose. The clips place it.

Read back by `stone_slime_export_test.dart` (every option shows or is named
there; every stone, clip and triangle on all ten shapes; the one with the most
on it keeps its seven geodes), `stone_breaks_test.dart` (eyes in sight,
crystals rooted in their stones), the `stone_slime_parts` tests (nothing goes
through anything in any move), `stone_slime_sweep_1` to `3` (every option mix:
on the ground, loops closed, blows from the battle idle and back) and
`stone_tendrils_test.dart` (tendrils keep to their own sides).

A game pack holds the effects its monsters' `effects` name.
**Fire Cat** and **Burning Panther** share every joint of the cat's body and
every clip, so one can turn into the other in the middle of a move: hide
one, show the other at the same time of the same clip. **Water Crab** (0.45 m
across its legs) and **Giant Armoured Crab** (2.2 m) have the same clip ids and
the same joints but for the small one's eye stalks (`eyeL`, `eyeR`) and the big
one's vents (`jet1` to `jet3`), so the same swap works. **Poison Mushroom**
(0.55 m tall) and **Thorny Giant** (2.8 m) have the same clip ids and joints
but for the giant's plumes (`plume1` to `plume3`), so it works for them too. Which one becomes which, and when, is the game's to say.

**A dog's or cat's fit markers** (extras `fitMarkers.moves`, the same form
as Fit markers below: `profile`, `version`, `blocks: false`): `clips`, by
move id, each with its `marker` and its `conflicts`. A build with very
short legs under a deep body can bring a paw into its own side when it
scratches, swipes or washes; the marker says which move and how far, and
nothing is refused. The one `code` is `pawInBody`, with `level`, `part` (the
paw's joint, `pawHL`), `into` (`body`), `mm` (how deep, at the file's own
size), `share` (the same as a share of the `size` slider) and `at` (seconds
into the clip). `yellow` from 0.04 of the size, `red` from 0.08; `green` has
no conflicts. A game can leave out a yellow or red move for that animal, or
play it anyway. Measured on the exported moves; read back by
`packages/monster_kit/test/dog_export_test.dart` and `cat_export_test.dart`.

**A slime** differs from the spider where this says (the rest is the same):

| What | Value |
|------|-------|
| Ground | sitting on Y = 0 at rest, its middle over X = Z = 0, its face toward +Z |
| Nodes | joints `body` (the root), `rimF`/`rimL`/`rimB`/`rimR` (the foot's edge), `core`, `sideF`/`sideL`/`sideB`/`sideR`, `crown` (the top), `jaw`, `eyeL`/`eyeR` (stalk eyes), `inside` (what floats in it), `thing1`-`thing6` (what it has swallowed, each by itself) and `fizz1`-`fizz3` (the bubbles rising off it; both only on a slime that swallowed something), `tendril1`-`tendril6` with `a`/`b`/`c` (unused tendrils rest inside the body), and with raised veins `pulse1`-`pulse8` (on `body`, along the veins; as many as `game.veinJoints` lists) |
| Skin | the body follows the rims, sides, core and crown smoothly (up to 4 joints a vertex), the eyes and mouth go with it; tendrils, stalk eyes, toppings and what is inside are on one joint (a horn's foot goes with the jelly under it) |
| Shading | smooth: the corners' normals (`NORMAL`) are shared round every curve, so it shades round in any engine, lit or not; only a blade, a coin and a bone inside keep their edges. 2,000 to 3,200 triangles, its element's lights and all |
| Materials | the body, tendrils and bubbles are `monster_clear` (`alphaMode: BLEND`) unless the finish is solid; what floats inside, the eyes and the mouth are `monster`. `monster_clear`'s alpha is 0.45, 0.66 for the cloudy finish. With something part digested inside, `monster` is `alphaMode: MASK`: the eaten edge is in the picture's alpha |
| Attach points | `mouth` (on `jaw`), `core` (on `inside`), `head_top` (on `crown`), `back` (on `sideB`), `lash` (what it lashes with: its first tendril's tip, on `tendril1c`; on `sideF`, its front, with no tendrils or only nubs) |
| Clips | `idle` (jiggling), `battleIdle` (bouncing), `walk` (a squishing slide), `run` (bounding hops), `creep` (oozing low), `rest` (melted low), `happy`, `scared` (shivering), `threat` (reared up), `attack` (a lunge: `hit` at `mouth`), `castMagic` (a spit: `cast` at `mouth`), `bodySlam` (heavy: flattens quivering, leaps high and splats: `hit` at `core`), `lash` (quick: whips its first tendril through, or throws out a lump of its front: `hit` at `lash`), `splash` (blows up and bursts out flat, sticking everybody down: `cast` and `web` at `core`), `swellUp` (a power-up, three gulps bigger: `power` at `core`), `callBlobs` (draws its top up on a tall neck and waves it from side to side for help: `call` at `mouth`; these last five start and end on the first key of `battleIdle`), `hit`, `guard` (pulled in flat), `dodge` (a hop to its left; `rootOffset`), `ko` (melts), `victory` (springing); `walk`, `run` and `creep` play on the spot with a `rootSpeed`. The joints **move as well as turn** (squash and stretch): each clip has a translation track for every joint that moves, not only the root, and a scale track for `thing*`, `fizz*`, `pulse*` (each vein swells to about 1.5 times and settles, one after another: a beat every 1.2 s or so, 0.8 s in battle moves, a whole number of beats a clip, so loops close) and, with the big mouth (`maw`), `jaw` (pressed flat with the jelly round it). A slime with a `maw` opens it wide in `threat`, and its `attack` is a bite: wide open, shut at the `hit`, then a swallow. A jelly cube (`shape` `block` or `squishy`) swings on after each move by itself, less each time, a small one faster (2.6 swings a second at 0.5 m, slower with the square root of its size); its `happy` is one hop, a squashed landing and the swings after it. Every key has the slime on the ground (or off it only while it hops) |
| `game` | `rig` (`slime`), `shape`, `finish`, `surface`, `inside`, `swallowed` (what is in it: `thing` one of `oldSkull`, `helmet`, `breastplate`, `shield`, `relicSword`, `greave`; its `joint`; `digested` `whole`, `part` or `most`; one carrying a lot else shows fewer, and lists only those), `tendrils`, `maw` (`true`, only with the big mouth), `veinJoints` (the joints its veins beat on, only with raised veins), `madeOf`, `stones` and `leftOut` (only on one made out of stones: above), `height` (with toppings), `bodyHeight`, `width`, `sizeClass` (`tiny` to `large` by body height). Its flesh, veins, mouth and wet pool are read back by `packages/monster_kit/test/slime_flesh_test.dart` |

**A scorpion / crab** (one kind: scorpions, crabs and mixes, every part
fitting every other) differs from the spider where this says (the rest is
the same; checked by `packages/monster_kit/test/scorpion_crab_test.dart`:
every shell x back x tail x claws, every pair of options, every option at
the sliders' ends, every option of every slot in the .glb, every preset
read back by engine3d with every clip):

| What | Value |
|------|-------|
| Ground | standing on Y = 0 at rest, its shell's middle (`body`) over X = Z = 0, facing +Z |
| Nodes | joints `body` (the root), `back` (scorpion segments, a spiral shell or a horseshoe plate; none when tucked under), the tail's `tail1`… (5 and `tailTip` on a curled or held-out tail, 3 on a thread whip, 1 on a spike; none on a crab), `eyeL`/`eyeR` (eye stalks only), `antennaL`/`antennaR` or `whipL`/`whipR` + `whipTipL`/`whipTipR` (feelers), per claw `arm`, `fore`, `hand`, `finger` (the moving finger) + `L`/`R`, per leg `thigh`, `shin`, `foot` + side and pair (front pair 1) |
| Skin | each vertex on one joint (weight 1) |
| Materials | `monster`, and with clear legs `monster_clear` (legs and feelers) |
| Attach points | `mouth`, `core`, `head_top` (on `body`), `back` (on `back`, on top of the segments or the spiral shell; on `body` when tucked), `tail_tip` (the tail's last joint; behind the shell on `body` with no tail), `claw_L`/`claw_R` (in each claw's grip, on `hand`; on `body` at the front corners with no claws), `leg_L`/`leg_R` (the front legs' tips) |
| Clips | `idle`, `battleIdle`, `walk`, `run` (on the spot with a `rootSpeed`), `attack` (a pinch: `hit` at `claw_L`, or `mouth` with no claws), `sting` (a tail strike: `hit` at `tail_tip`; with no tail a claw smash: `hit` at `claw_L` or `mouth`), `castMagic` (`cast` at `core`), `whirl` (heavy, over everyone: winds up low, then spins right round: `hit` at `tail_tip` as it passes the front; with no tail at `claw_L`, with no claws either at `leg_L`), `clawSwipe` (quick: `hit` at `claw_L`; with no claws a shell butt: `hit` at `mouth`), `toxicSpray` (the tail squirts over the head: `cast` and `poison` at `tail_tip`; with no tail it froths: both at `mouth`), `clackCall` (calls for help, claws clacking, or front legs beating with no claws: `call` at `core`), `hit`, `guard` (claws up), `dodge` (a side skitter; `rootOffset`), `ko` (flips onto its back), `victory`. Every key has it on or above the ground; `whirl`, `clawSwipe`, `toxicSpray` and `clackCall` start and end on `battleIdle`'s first key (`packages/monster_kit/test/scorpion_crab_attacks_test.dart`) |
| `game` | `rig` (`scorpionCrab`), `shell`, `back`, `tail`, `claws`, `legs`, `height`, `legSpan`, `bodyLength`, `sizeClass` (`tiny` to `huge` by leg span), `clearLegs`, `madeOf` (`stone`, only on one made out of stones) and `leftOut` (Made out of stones, below), and `element` when it has one (An element, above) |

**A walking mushroom** (its cap, underside, stem, legs, arms, face and
extras all swap with each other) differs from the spider where this says
(the rest is the same; checked by
`packages/monster_kit/test/mushroom_test.dart`: every cap x stem x legs x
arms, every pair of options, every option at the sliders' ends, every
option of every slot in the .glb, every preset read back by engine3d with
every clip):

| What | Value |
|------|-------|
| Ground | standing on Y = 0 at rest, its stem (`body`) over X = Z = 0, facing +Z |
| Nodes | joints `body` (the root: the stem's foot), `stem` (its middle), `neck` (its top: it nods and tips), `cap` (on `neck`: the cap spins on it), `veil` (a net veil only, on `neck`), `sprout1`…`sprout3` (baby mushrooms on the cap only), per arm `arm`, `fore`, `hand` + `L`/`R` (none with no arms), per leg `thigh`, `shin`, `foot` + side and pair (front pair 1; 2, 4 or 6 legs) |
| Skin | the stem (with its eyes, collar, skirt, cup and shag) is one piece blended between `body`, `stem` and `neck` (up to 2 joints a vertex), so it bends, and so do shelf mushrooms growing on it; every other piece is on one joint (weight 1) |
| Materials | `monster`. With a net veil its page has see-through texels between the threads and the material is `alphaMode: MASK`, `alphaCutoff` 0.5 (draw it cut out, both sides of the veil are in the mesh); without a veil the material is the same as every other kind's |
| Attach points | `mouth` and `core` and `back` (on `stem`), `head_top` (on `cap`, its top), `hand_L`/`hand_R` (on each `hand`; with no arms on `stem`, at its sides), `cap_front` (on `cap`, its furthest point straight ahead) |
| Clips | `idle`, `battleIdle` (bouncing), `walk`, `run` (on the spot with a `rootSpeed`), `rest` (planted like a plain mushroom, legs folded out flat: a disguise or a sleep), `sprout` (an entrance: from planted it shivers and springs up; `emerge` at `core`; start the monster on this clip's first key), `attack` (a cap slam: `hit` at `head_top`), `capSpin` (the cap spins twice round: `hit` at `core` twice), `castMagic` (a spore puff: `cast` and `spores` at `head_top`, the spot to start a spore effect), `quake` (heavy, over everyone: squeezes down, leaps and lands on its foot: `hit` at `cap_front` as it lands), `capSwat` (quick: the cap's rim whipped across: `hit` at `cap_front`), `sleepSpores` (rocks like a cradle, then bows and shakes spores out: `cast`, then `sleep` three times, at `cap_front`), `stampCall` (three stamps, then up tall with its arms up, calling for help: `call` at `core`), `hit`, `guard` (ducked under its cap), `dodge` (a hop to its left; `rootOffset`), `ko` (staggers, sits and wilts over forward till its cap rests on the ground), `victory` (hopping). `stem` and `neck` **move as well as turn** (the stem squashes and stretches): each clip has a translation track for them, not only the root. Every key has it on or above the ground; nothing ever goes below Y = 0, so `sprout` needs no hole in the floor. `quake`, `capSwat`, `sleepSpores` and `stampCall` start and end on `battleIdle`'s first key (`packages/monster_kit/test/mushroom_attacks_test.dart`) |
| `game` | `rig` (`mushroom`), `cap`, `stem`, `legs` (2, 4 or 6), `legType`, `arms`, `height`, `bodyHeight`, `capWidth`, `width`, `sizeClass` (`tiny` to `huge` by height), `glow` (and `glowColor`: a game may light it; the mushroom's own glow, apart from an element's), `veil`, and `element` when it has one (An element, above) |

**A fairy** (the Character Creator's realistic woman made tiny, with wings)
differs from the spider where this says (the rest is the same; checked by
`packages/monster_kit/test/fairy_test.dart`: every wings x skin x clothes,
every option in every dress at the sliders' ends, every move, every preset
read back by engine3d with every clip, her corners counted joint by joint,
every tail swaying in every clip of its file, every see-through wing
blended there, torn clothes covering what whole ones do, her hands and what
hangs on her belt clear of her skirt in every clip):

| What | Value |
|------|-------|
| Ground | her bones' own pose stands on Y = 0, arms out, facing +Z; **every clip lifts her**: she floats about half her height up (`game.flyHeight`) and touches the ground only at the end of `ko`. Put her node on the ground, as any monster's, and play a clip |
| Nodes | joints `body` (the root, her hips), `spine`, `chest`, `neck`, `head`, `upperArm`/`lowerArm`/`hand`, `upperLeg`/`lowerLeg`/`foot` + `L`/`R`, `wing`/`wingTip` and `hindWing`/`hindWingTip` + `L`/`R`, `feelerL`/`feelerR`, `tail1`-`tail3` (all always there, whatever she wears) |
| Pieces | `body`, `wing_L`, `wing_low_L`, `wing_R`, `wing_low_R` always, and `skirt` unless she wears breeches; by her parts `neck` (ruff, collar, beads, scarf or shell shoulders), `belt` (with what hangs on it, which follows the skirt under it), `hair`, `ears`, `claws`, `roots`, `lower_legs` (a faun's, bird's or insect's, with its feet), `arms` (fur, or mantis hooks), `eyes` (moon or insect eyeballs), `nose` (muzzle), `jaws` (mantis), her feelers or horns, `tail`. The file has them as one mesh. An animal's legs or arms, and a hooked, muzzled, skull or mantis face, reshape `body` itself and move the knee, ankle and arm joints' rest places with it, so every clip plays on them unchanged: read joints from the file, never from another fairy |
| Skin | her body follows her joints smoothly (up to 4 a vertex); each wing bends from its joint to its tip; under 3,200 triangles with any parts (ready-made ones 2,300 to 3,000; where many heavy parts meet, her own body is thinned a little to keep to it). Her top, sleeves, breeches, boots and stockings are painted into her skin's own picture: nothing under them to hide. With a wide skirt her arms rest a little further out in every clip |
| Materials | `monster`, `alphaMode: MASK`: the wings' outline, their holes and the skirt's rags are in the picture's alpha, seen from both sides; a torn wing, and a torn skirt, is always one piece, joined to its root or her waist. Torn clothes show lining, never skin, over her chest, her seat and between her legs. **See-through wings** (`Wing skin`, any shape, whole or torn; `game.seeThroughWings`: true) are on a second material, `monster_clear`: `alphaMode: BLEND`, `doubleSided`, `baseColorFactor` 1, how clear each place is in the picture's own alpha (about a third for the skin between the veins, nearly solid for the veins). Draw them after what is solid, without writing depth, as any engine does with BLEND; sort the four wings by distance if yours sorts by mesh. The rest of her stays on `monster`. Want them solid? Draw them with `monster` (its cut-off then keeps veins only), or export her with `Wing skin` Solid. Lit veins glow in the glow picture too. Burning and moon eyes, a coal one's cracks and a burnt hem are in the glow picture |
| Attach points | `mouth`, `core` (on `chest`), `head_top`, `feet` (on the ground under her), `hand_L`/`hand_R` (her palms), `wing_L`/`wing_R` |
| Clips | `idle` (hovering), `battleIdle`, `fly` (forward, on the spot, with a `rootSpeed`), `rest` (worn out, sinking low), `attack` (a dart with her claws: `hit` at `hand_R`), `castMagic` (a burst of sparks from her palm: `cast` at `hand_R`; it names the effects `interact_sparkle`, twice as it gathers, and `crit_star_burst` as it goes off, with their place, time and size), `hit` (tumbles over in the air), `guard`, `dodge` (slips aside and back: no `rootOffset`), `ko` (spirals down like a leaf and lies on her front), `victory` (twirls). Her wings beat 6 times a second and every loop holds whole beats; the once-only ones start, and all but `ko` end, on the first key of `battleIdle` |
| `game` | `rig` (`fairy`), `height` (with horns and wings), `bodyHeight` (0.12 to 0.6 m), `wingspan`, `flyHeight`, `floats` (true), `tail` (`none`, `lion`, `whip`, `fox`, `newt`, `plume`; its joints `tail1` to `tail3` move in every clip), `seeThroughWings` (true, only when they are), `sizeClass` (`tiny` under 0.2 m, else `small`) |

**A junkyard ape** (a boss, about 9 m tall: a dark frame plated in the Car
Creator's own doors, bonnets, bumpers, wings, quarter panels, lamps and
wheels in three paints, traffic cones for a spine and teeth, tyres for
shoulders, elbows and knees). It walks on its knuckles. Checked by
`packages/monster_kit/test/junk_ape_test.dart`: every move keeps every
corner on or above the ground, loops close, the death lays every loose
piece on the ground, the fades below keep it from jumping, and all of it
is read back from the `.glb`.

More attacks, each with a wind-up before its cue and ending as `idle`
stands: `attackPound` (crouches, leaps 3.4 m with both fists clasped
overhead and comes down on them: `hit` and `shock` on `pound` at 1.15 s,
an attach point on `root` on the ground 5.9 m in front of it, where a
shock ring starts), `attackThrow` (digs a lump of scrap out of its chest,
winds it back and hurls it: `throw` on `fist_R` at 1.05 s, `hit` on
`scrap_lump` at 1.75 s), `attackCharge` (drops its left shoulder, runs in
7.5 m on its knuckles, rams and backs off to where it stood: `hit` on
`shoulder_L` at 1.1 s), `powerUp` (rears up and roars, arms flung wide:
`roar` on `mouth` at 0.8 s, `buff` on `core` at 1.2 s; play `idleBuffed`
after it) and `attackSweep` (drops low and drags its right arm across the
whole front from one side to the other, its left arm lifted clear: `hit`
on `fist_R` at 0.82 s, the fist crossing from x -4 to +4 m between 0.6
and 1.05 s). The lump it throws is the joint `p_scrap_lump` (attach point
`scrap_lump`), a node of its own: it has a translation track in every
clip, inside the chest in all but `attackThrow`, so it is back there
whatever plays next. `game.thrown` says `clip`, `piece`, `at`, `release`
and `land` (seconds) and `landsAt` ([x, z] metres from where the ape
stands: 16 m straight ahead); a game that wants it to land elsewhere
takes the joint's translation over from `release`.

Going from one move to the next: a move made once starts and ends as
`idle` stands, and `battleIdle` stands a little differently, so a game
that cuts straight between the two sees parts jump by up to 1 m. Fade one
into the other, both playing on:

- into a move made once: 0.1 s (longer eats its wind-up);
- back into `battleIdle`, and into any other loop (`idleWeak`,
  `idleBuffed`, `guard`, `victory`, `walk`): 0.2 s;
- no fade: `stagger` to `staggered` to `staggerUp`, and `hit` to `ko`,
  follow on from each other as they are; `entrance` starts 16 m up, so
  it is cut to;
- do not fade the root's translation: after `knockback` move the ape by
  its `rootOffset` at the moment the next clip starts;
- after `attackThrow` cut `p_scrap_lump` to its new place (faded, the
  lump flies 17 m back into the chest), and after `phase2` have the
  `game.phase2Pieces` at scale 0 before the fade starts;
- `ko` is the end: hold its last frame. Only the scrap is left, a heap
  under 2 m high.

**Its death's mist.** In `ko` the car parts fall and the dark frame under
them goes away into a mist that rises and thins out, over by about 5 s.
The `.glb` does the frame by itself: each `f_` joint has a **scale track**
that takes it to nothing (`f_heart` falls onto the heap instead), and in
every other clip a single scale key of 1, so it is whole again whatever
plays next. The game plays the mist: `ko` has **`effects`** in its clip
data, `[{effect, at, time, metres}]`. At `time` (seconds into the clip)
play the flipbook `effect` (`shadow_mist`, Effects, Junkyard monsters)
once, facing the camera, with its pivot where the node `at` is at that
moment (leave it there: it does not follow), its frame `metres` across in
place of the sidecar's `billboardMetres`. Without them the frame shrinks
away in plain sight. A game pack with the ape in it holds the effect's
files.

Its swappable parts (`parts` in the design the file carries): `spine`
(`cones`, `tall`, `pipes`: cut exhaust pipes, `bare`), `stacks` (`two`,
`four`, `none`), `shoulders` (`capped`: tyres under bonnets, `bare`),
`knuckles` (`wheels`: four a fist, `bumper`), `teeth` (`cones`, `tusks`,
`none`) and `wear` (the Car Creator's paint wear: `scratched`, `showroom`,
`weathered`, `rusty`). Whatever is chosen, the pieces are loose joints
like the rest (`p_spike_tip_3`, `p_tusk_0`, `p_stack_low_L`...), listed in
`game.loosePieces` and in a part of `game.parts`, dropped by `ko`, and the
same test checks every option in every move and reads each back from its
file. Ready-made: Knuckle Wrecker, Rust Kong, Showroom Bruiser, Grape
Crusher.

| What | In the file |
|---|---|
| Nodes | joints `root`, `body` (the hips), `chest`, `head`, `jaw`, and a side (`_L`, `_R`) `shoulder`, `elbow`, `fist`, `hip`, `knee`, `foot`. Every plate, cone, tyre, knuckle wheel and exhaust stack is a piece of its own on a joint of its own, named `p_<piece>` (`p_back_top_2`, `p_shoulder_tyre_L`, `p_jaw`...), a child of the body joint it is bolted to. The dark frame under the plates is on joints of its own too, `f_<body joint>` (`f_chest`, `f_elbow_L`...), each in the middle of its part, and the furnace block in its chest on `f_heart`; they only move against their body joint in `ko` |
| Attach points | the ones every monster has, `core` (on `chest`), `head_top`, `mouth` (on `head`), `back` (on `chest`, on top), `feet` (on `root`, the ground under it); the ones the status and buff effects ask for, `hips` (on `body`), `chest`, `head`, `castPoint` (in front of its mouth); `fist_L`, `fist_R` (the knuckles, where a punch lands); and `weak_point` (on `chest`: its heart, under the chest plates until its second phase) |
| Clips | `idle`, `battleIdle` (shifting its weight from fist to fist), `idleWeak` (low on health: sagging, head hanging, leaning on one fist, a shudder), `idleBuffed` (powered up: reared up off its knuckles, fists pumping), `attack` (a double fist slam, `hit` on `fist_L` at 0.8 s), `attackSwipe` (a backhand swipe, `hit` on `fist_R`), `attackBite` (a lunging bite, `hit` on `mouth`), `hit`, `knockback` (shoved back 2.5 m: its `rootOffset` says where it ends, as the dodges of the other kinds do), `walk` (a knuckle walk on the spot, a fist and the far foot together, with a `rootSpeed`), `entrance` (drops out of the sky, lands hard, rears up and roars: `land` on `feet` at 0.7 s, `roar` on `mouth` at 1.5 s; its root comes down from 16 m, so a game starts it where it should land), `castMagic` (a roar, `cast` on `mouth`), `guard` (hunched behind its raised fists, a loop), `stagger` (reels and goes down, ending in) `staggered` (down and dazed, a loop a game holds while it is open to attack) and `staggerUp` (shakes its head and gets back up), `victory` (beats its chest, a loop), `phase2` (its second phase: it curls in, throws its chest out and its outer armour bursts off, flying clear and landing flat, baring the glowing furnace in its chest; `break` on `chest` at 0.62 s, `roar` on `mouth` at 1 s), `ko` (its death: it buckles, and every loose piece lets go one after another, flies out and comes to lie flat on the ground, none under it, while the dark frame goes away in mist: `effects`, above; `break` at 0.7 s when the first go, `land` at 2.3 s when the frame hits the ground). Clip data as for every monster (`label`, `duration`, `fps`, `loop`, `group`, `events`, `rootOffset`). In `ko` each `p_` joint has a translation track of its own (in `phase2` the ones it sheds); in every clip `body` has one (its hips move over its planted fists and feet), and so have the plates by a joint: the rows of its back and belly either side of the waist and the cuffs at its wrists take part of the bend of both sides, the plate inside each elbow slides up the arm as the elbow folds, and the three doors on each forearm (`p_forearm_door_in_`, `_out_`, `_top_` and the side) slide along it and swing up off it on their hinges, as a car's doors do, to keep out of the hand, the upper arm, the chest, the head and each other: it is all in the clips, a game does nothing for it. They hang still at the start and end of every move made once, so moves run into each other |
| `game` | `rig` (`junkApe`), `boss` (true), `height`, `width`, `length` (metres), `sizeClass` (`huge`), `loosePieces` (the `p_` joints, in order: what its death lets go), `phase2Pieces` (the outer armour `phase2` bursts off: the chest and belly plates, the shoulder caps, the plates down the sides of its back and its flanks. Every other clip holds them on the body, so after `phase2` a game keeps those joints at scale 0 for the rest of the fight), `weakPoint` (`weak_point`: the attach point on its bared heart), `parts` (what a game can knock off it part by part: `head`, `chest`, `back`, `arm_L`, `arm_R`, `leg_L`, `leg_R`, each `{id, label, at (the attach point to aim at), pieces (its `p_` joints)}`; a part is broken off by setting its joints to scale 0, and the game drops its own debris there) |
| Colours | three paints (`paint`: head, chest and fists; `paint2`: spine and arms; `paint3`: sides and ribs), each a car paint with the Car Creator's scratched wear; four colourways |

**A junkyard cat** (about 4.8 m to its ear tips and 11 m long with its
tail: a big low prowling cat built from the ape's car parts, in three
paints). Bonnets down its back, wings over its shoulders, doors on its
ribs, quarter panels on its haunches, shock absorbers in its legs, a tail
of coil springs or exhaust pipe, headlamps for eyes, ears of bent plate or
door mirrors, wiper blades for whiskers. Checked by
`packages/monster_kit/test/junk_cat_test.dart`: in every move of every
option nothing goes under the ground and no paw that is down slides; loops
close; in its death every part ends lying on the ground, none in another;
and all of it is read back from the `.glb`.

| What | In the file |
|---|---|
| Nodes | joints `root`, `body` (the hips), `chest`, `neck`, `head`, `jaw`, `tail_1` to `tail_7`, and a side (`_L`, `_R`) `blade` (the shoulder blade, sliding up and down), `shoulder`, `elbow`, `wrist`, `pawF`, `hip`, `knee`, `hock`, `pawH`. Every part, the dark frame too, is a piece of its own on a joint of its own, named `p_<piece>` (`p_back_2`, `p_shoulder_tyre_L`, `p_eye_R`, `p_tail_3`, `p_frame_chest`...), a child of the body joint it is bolted to |
| Attach points | `core`, `chest`, `back` (on `chest`), `hips` (on `body`), `head`, `head_top`, `mouth`, `castPoint` (on `head`), `feet` (on `root`), `paw_L`, `paw_R` (its front claws) and `tail_tip` |
| Clips | `idle` (a look about), `battleIdle` (crouched, the tail lashing), `stalk` (belly low, the head level, the shoulder blades rolling; on the spot, with a `rootSpeed`), `run` (bounds, with a `rootSpeed`), `attack` (a raking swipe of its left paw, `hit` on `paw_L` at 0.56 s), `attackPounce` (crouches, wiggles, leaps 5 m and lands: `jump` on `feet` at 0.62 s, `hit` on `paw_L` at 1.1 s; its `rootOffset` says where it ends), `hit`, `ko` (its death: it stiffens and rattles, the tail goes link by link from its tip, then the legs and plates, the frame and last the head; every part drops, bounces and comes to lie on the ground clear of the others, the wheels and tyres landing on their rims, rolling off and tipping over; `break` on `back` at 0.5 s, `land` on `core` at 2 s). In `ko` each `p_` joint has a translation track of its own; in every clip `body` and the `blade` joints have one, and so have the plates either side of the waist |
| `game` | `rig` (`junkCat`), `height`, `width`, `length` (metres), `sizeClass` (`large`), `loosePieces` (the `p_` joints: every part), `parts` (what a game can knock off it: `head`, `chest`, `hips`, `tail`, `front_L`, `front_R`, `hind_L`, `hind_R`, each `{id, label, at, pieces}` as on the ape: a part is broken off by setting its joints to scale 0) |
| Parts and colours | `parts` in the design the file carries: `ears` (`plate`, `mirrors`), `tail` (`springs`, `pipes`), `wear` (`scratched`, `showroom`, `weathered`, `rusty`); `paint` (back, shoulders, head), `paint2` (doors, haunches, ears), `paint3` (springs, muzzle, toes) and `eyes` (the headlamps, drawn at full brightness). Ready-made: Scrap Panther, Rust Tabby, Hubcat |

Status effects and buffs are not in the file: a game plays the effect
library's own (`poison_bubbles`, `burn_embers`, `freeze_frost`,
`sleep_zzz`, `stun_stars`, `confuse_swirl`, `buff_up`, `debuff_down`,
`guard_up` and their landing flashes) on the points above, sized by
`game.height`, as on every other monster, and picks `idleWeak` or
`idleBuffed` for its idle itself.

**A junkyard snake** (a boss, about 7 m tall raised to strike and 23 m
along its body: tyres on a jointed shaft, thinning to car wheels and a
rattle of hub caps with an aerial for its tip; bonnets for the scales down
its back and its pale belly, wings on its flanks, car doors for its hood,
bonnets and bumpers for its head, headlamps for eyes, bent exhaust tips
for fangs, a forked battery lead for a tongue). Checked by
`packages/monster_kit/test/junk_snake_test.dart`: every move keeps every
corner on or above the ground, loops close, the body lies still while it
idles, it slithers along its own track and not sideways, its guard,
stagger and victory moves press no part deeper into another than its
first moves do (`packages/monster_kit/test/junk_snake_clash_test.dart`:
its scales and tyres overlap by design), the death lays
every piece on the ground with no tyre in another, and every joint of
every move is read back from the `.glb`.

Its swappable parts (`parts` in the design the file carries): `hood`
(`doors`, `bonnets`, `none`), `tail` (`rattle`, `aerial`) and `wear` (the
Car Creator's paint wear: `scratched`, `showroom`, `weathered`, `rusty`).
Ready-made: Coral Clanker, Arcade Viper, Midnight Rattler.

| What | In the file |
|---|---|
| Nodes | joints `root`, `seg_0` (behind the head) to `seg_<n>` (the tail's end), `head`, `jaw` (on `head`), `hood_L`, `hood_R` (on `seg_2`). Every tyre, wheel, bonnet, door and length of shaft is a piece of its own on a joint of its own, named `p_<piece>` (`p_tyre_4`, `p_scale_4`, `p_belly_2`, `p_hood_1_L`, `p_crown`...), a child of the body joint it is bolted to |
| Attach points | `core`, `chest`, `back`, `head`, `head_top`, `mouth`, `castPoint` (in front of its mouth), `tail` (its end), `feet` (on `root`, the ground under the foot of its neck). The attach point `head` and the joint `head` share a name (as on the ape): the point is the one inside the joint |
| Clips | `idle` (swaying, hood folded), `battleIdle` (raised, hood spread, rattle up), `walk` (a slither on the spot with a `rootSpeed`: moved at that speed, every segment goes where the one in front went), `attack` (draws back into an S and strikes: `hit` on `mouth` at 0.62 s), `attackTail` (the tail sweeps round its right side: `hit` on `tail` at 0.85 s), `castMagic` (a hiss: `cast` on `mouth` at 0.6 s), `hit`, `guard` (a loop: hood wide, its head tucked down against it), `stagger` (reels back, then goes down: `land` on `head` at 0.9 s; it ends as `staggered` begins), `staggered` (down and dazed, a loop held for as long as a game likes), `staggerUp` (shakes its head and gets back up into `battleIdle`), `victory` (a loop: reared up tall, jaws open, weaving, its rattle going), `ko` (its death, 7.4 s: the hood and fangs drop, the neck gives way, the head thumps down (`land` on `head` at 1.5 s) and bursts, then piece after piece lets go down to the tail; the tyres and wheels land on their treads, roll off, wobble and fall over; all of it lies still by the end). Every body joint has a translation track in every clip (each hangs from `root`); in `ko` every `p_` joint has one too |
| `game` | `rig` (`junkSnake`), `boss` (true), `height`, `width`, `length` (metres), `sizeClass` (`huge`), `loosePieces` (the `p_` joints: what its death lets go), `rollingPieces` (those of them that are round: a game with its own physics can let these roll) |
| Colours | three paints (`paint`: head and scales; `paint2`: hood, lips and bands; `paint3`: pale bands and belly) and `lamps` (its eyes, lit); three colourways (Coral reef, Arcade venom, Night market) |

**A junkyard bird** (a boss, a scavenger about 7.5 m tall with its wings
raised and over 19 m across them: car doors and rear quarter panels for
feathers with wiper blades for their tips, bonnets down its back and over
its arms, a hot radiator in its chest, a tyre for its ruff and smaller
ones up its neck, springs for shins, exhaust pipes for toes, a tow hook
for a beak). Checked by `packages/monster_kit/test/junk_bird_test.dart`:
every move keeps every corner on or above the ground, loops close, its
feet stay where they stand, no part cuts into another in any move
(only its bones, hinges and sockets run into each other where they join),
the death lays every piece on the
ground, and every joint of every move is read back from the `.glb`.

Its swappable parts (`parts` in the design the file carries): `tips`
(`wipers`, `none`), `crest` (`wipers`, `pipes`, `none`) and `wear` (the
Car Creator's paint wear: `scratched`, `showroom`, `weathered`, `rusty`).
Ready-made: Flamingo Buzzard, Motel Condor, Plum Vulture.

| What | In the file |
|---|---|
| Nodes | joints `root`, `body`, `neck`, `neck2`, `head`, `jaw`, `tail` with `tail_0` to `tail_4` (its fan), and a side (`_L`, `_R`) `collar` (its collar bone, which slides out of the body as the wing shuts), `wing`, `fore`, `hand`, `feather_0` to `feather_4` (the doors: two on `wing`, three on `fore`), `quill_0` to `quill_4` (on `hand`), `thigh`, `shin`, `foot`. Every part is a piece of its own on a joint of its own, named `p_<piece>` (`p_feather_2L`, `p_quill_0R`, `p_radiator`, `p_ruff`...), a child of the body joint it is bolted to |
| Attach points | `core`, `chest` (its radiator), `back`, `head`, `head_top`, `mouth` (the hook of its beak), `castPoint`, `wingtip_L`, `wingtip_R`, `claw_L`, `claw_R`, `feet` (on `root`, the ground under it). The attach point `head` and the joint `head` share a name (as on the ape): the point is the one inside the joint |
| Clips | `idle` (hunched, wings shut, looking about), `battleIdle` (wings raised), `walk` (a hop on the spot with a `rootSpeed`, wings thrown open in the air), `fly` (heavy flaps with a `rootSpeed`: its body about 6.6 m up in the clip, its `root` on the ground under it), `attack` (rears back and pecks: `hit` on `mouth` at 0.64 s), `attackClaw` (beats itself into the air and rakes with both feet: `hit` on `claw_L` at 0.92 s, `claw_R` at 1.01 s), `castMagic` (a screech, wings wide: `cast` on `mouth` at 0.65 s), `hit`, `guard` (a loop: hunched low, both wings brought down round it, its head drawn in), `stagger` (reels back, then goes down: `land` on `mouth` at 0.95 s; it ends as `staggered` begins), `staggered` (down and dazed, a loop held for as long as a game likes), `staggerUp` (shakes its head and gets back up into `battleIdle`), `victory` (a loop: drawn up tall, its beak to the sky, two proud wing beats), `ko` (its death, 7.4 s: its feathers go from the wing tips in (`break` on `back` at 0.55 s), its legs give way, and its body bursts as it lands (`land` on `core` at 2.1 s); the tyres and wheels roll off and fall over, all of it lying still by the end). There is no take-off or landing clip: a game blends `battleIdle` and `fly` |
| `game` | `rig` (`junkBird`), `boss` (true), `flies` (true), `height`, `width`, `length` (metres, wings raised), `sizeClass` (`huge`), `loosePieces` (the `p_` joints: what its death lets go), `rollingPieces` (those of them that are round) |
| Colours | three paints (`paint`: feathers and back; `paint2`: bands and tail; `paint3`: head, beak and belly) and `lamps` (its eyes and radiator, lit); three colourways (Flamingo scrap, Motel pool, Plum soda) |


**A junkyard dog** (a big guard dog: about 1.0 m at the shoulder, 1.5 m to
the tips of its ears, 2.1 m from nose to tail, 4,700 to 5,500 triangles), built like the ape out
of the Car Creator's own parts in three paints, round an engine: doors for
ribs, a wing over a wheel for each shoulder, a quarter panel over a wheel
for each haunch, coil-over shocks in its legs, bonnets down its back and on
its chest, a tyre for a collar, headlamps for eyes, door mirrors for ears,
an exhaust for a tail. Checked by `packages/monster_kit/test/junk_dog_test.dart`:
every move of every option keeps every corner on or above the ground, loops
close, planted paws slide back at exactly the walk's and run's `rootSpeed`,
the death lays every part on the ground, and all of it is read back from the
`.glb`.

Its swappable parts (`parts` in the design the file carries): `ears`
(`mirrors`, `cones`), `collar` (`tyre`, `spiked`: seven traffic cones on
it), `tail` (`exhaust`, `aerial`, `spring`) and `wear` (`scratched`,
`showroom`, `weathered`, `rusty`). Ready-made: Scrap Hound, Sour Mutt, Rust
Biter.

| What | In the file |
|---|---|
| Nodes | joints `root`, `body` (the hips), `chest`, `neck`, `head`, `jaw`, `ear_L`, `ear_R`, `tail_1` to `tail_3`, and a side (`_L`, `_R`) `shoulder`, `elbow`, `wrist`, `paw_front`, `hip`, `knee`, `hock`, `paw_back`. **Every part of it** is a piece of its own on a joint of its own, named `p_<piece>` (`p_door_L`, `p_engine`, `p_collar`, `p_hip_wheel_R`...), a child of the body joint it is bolted to: there is no frame left standing |
| Attach points | the ones every monster has, `core` (on `chest`: the engine), `head_top`, `mouth` (on `head`), `back` (on `chest`), `feet` (on `root`, the ground under it, where a game puts its shadow); the ones the status and buff effects ask for, `hips` (on `body`), `chest`, `head`, `castPoint` (in front of its mouth); `claw_L`, `claw_R` (the front claws, where a pounce lands) and `tail_tip` |
| Clips | `idle` (panting, looking about, tail wagging), `battleIdle` (head low, growling), `idleWeak` (low on health: head hanging, one front paw held up), `walk`, `run` (a gallop; both on the spot with a `rootSpeed`), `attack` (a bite: it lunges, snaps shut and shakes; `hit` on `mouth`), `attackPounce` (leaps 1.3 m forward, lands front claws first and springs back to where it began: its root moves; `jump` on `feet`, `hit` on `claw_L`), `castMagic` (barks twice: `cast` then `roar` on `mouth`), `hit`, `knockback` (shoved back 0.9 m: `rootOffset`), `guard` (hunkered down, a loop), `victory` (howls, a loop), `ko` (its death, 5 s: it shudders, its tail, ears, eyes and jaw drop off, its front legs go, then its back; every part falls, bounces and rattles flat, and the wheels, hubs and collar roll off, slow down and tip over; `break` on `core` at 0.45 s, `land` on `core` at 1.5 s). In `ko` each `p_` joint has a translation track of its own; in every clip `body` has one, and so have the parts at the waist (`p_prop_shaft`, `p_waist_spring`, `p_silencer`, `p_back_waist`) and the haunch panels, which take half of the bend beside them |
| `game` | `rig` (`junkDog`), `boss` (false), `height`, `width`, `length` (metres), `sizeClass` (`large`), `loosePieces` (the `p_` joints: every part of it), `parts` (what a game can knock off it: `head`, `body`, `tail`, `leg_front_L`, `leg_front_R`, `leg_back_L`, `leg_back_R`, each `{id, label, at, pieces}`, as the ape's; a part is broken off by setting its joints to scale 0) |
| Colours | three paints (`paint`: head, back, leg guards and springs; `paint2`: doors, haunches and nose; `paint3`: shoulders, cheeks and tail panel); four colourways |

After `ko` a game can leave the parts where they lie: the wheels reach up
to about 3.6 m from where it stood.


Game choices left to the game: which attack it uses (`attack` or
`capSpin`), whether it waits in `rest` and enters with `sprout`, what the
`spores` cue does (poison, sleep, a cloud effect) and whether a glowing
one gives light.

File extras: `monster`, `kind` (`monster`), `type` (`spider`, `bat`, `rat`, `slime`, `scorpionCrab`, `mushroom`, `fairy`, `junkApe`, `junkSnake`, `junkBird`, `junkCat` or `junkDog`), `rig`,
`look`, `units`, `up`, `forward`, `triangles`, `vertices`, `size`,
`bounds` (see Size), `textureSize`, `textureSizes` (`monster`),
`textureFilter`, `vertexColors`, `joints`, `jointParents`,
`attachPoints`, `animationFps`, `clips` (each clip's extras by name),
`clipSet` (`idle`: `battle` / `field`), `game` (`legs`, `height`,
`legSpan`, `bodyLength`, `sizeClass`: `tiny` to `huge` by leg span,
`clearLegs`) and `design` (the whole monster design, Asset Locker kind
`monster`: it can be rebuilt from the .glb alone), `pictures` (the
pictures beside it, next) and `book` (A monster's book, below). The
Locker gets the model tagged `monster` and its type, and the pictures
beside it.

### A monster's pictures

Export writes these beside every monster's `.glb`, drawn from the model,
for menus, a turn-order bar or a bestiary. PNG, square, a transparent
background (straight alpha, no dark edge); both looks always, whichever
look the `.glb` is in (`apps/character_creator/test/monster_pictures_test.dart`).

| File | Pixels | What |
|------|--------|------|
| `<name>.picture_ps1.png`, `<name>.picture_clean.png` | 256 x 256 | its face and upper body, or all of it where that shows as big. Only the bottom edge ever cuts it, so set it on the bottom of a box or frame |
| `<name>.icon_ps1.png`, `<name>.icon_clean.png` | 128 x 128 | a close icon framed on what tells it apart: a bat's head, ears and shoulders, a spider's body, eyes and fangs, a scorpion's or crab's shell and claws, a slime's body and face, a whole rat, a dog's or cat's head and ears (a cat's whiskers run off the edges), a mushroom's cap and face, a fairy's head, a junkyard ape's face, a junkyard snake's head and hood, a junkyard bird's hooked head, a junkyard cat's face and ears. Wings, legs and tails may run off any edge |
| `<name>.icon32_ps1.png`, `<name>.icon32_clean.png` | 32 x 32 | that icon made small, every pixel the average of all it covers. For 32 pixels use this file: shrinking the 128 one with ordinary (bilinear) filtering skips pixels and looks rough |

The framing is worked out from the model itself, so it holds for every
option and size. File extras `pictures`: one `{kind, look, size, suffix}`
each (`kind`: `picture`, `icon`, `icon32`; `suffix` takes the place of
`.glb` in the file's name). A `.glb` with colourways in it has pictures of
its own colours only. A game pack writes the same files and lists them
(`pictures`, see Game pack).

Effects that stay on a monster (a fire cat's embers) are left out of its
pictures; its skin and flames are in them.

### A monster's book

File extras `book`: what a game's monster book, or its battle code, would
want to know, as plain data. It is worked out at export from the monster
and its clips' own extras, so it always agrees with them
(`packages/monster_kit/test/book_test.dart`, every kind).

| Key | What |
|-----|------|
| `family`, `familyLabel` | its kind (`bat`) and that kind's name to show (`Bat`) |
| `sizeClass` | `tiny` to `huge`, the same as `game.sizeClass` |
| `moves` | every move with `events`, by clip name: `{label, does, hits, range, advances}`. `does` is its event words, each once, in order: `hit`, `cast`, `power` (makes itself stronger), `call` (helpers come), `spores`, `emerge`, a junkyard animal's `shock` (a shock wave along the ground), `roar`, `buff` (its own strength built up), `jump` (it leaves the ground), `land` (a heavy landing), `break` (parts of it come off) and `throw` (scrap leaves its hand), a dog's `bark` and a cat's `meow` (a cat's pounce ends in `land` too), and the statuses `poison`, `sleep`, `confusion`, `web`; `hits` how many `hit`s (left out when none); `range` and `advances` as in the clip |
| `suggests` | ideas only, which a game may ignore: `gives` (`{<status>: [the moves that put it on]}`) and `resists` (the statuses it gives itself: a poisonous one is not easily poisoned) |

It has no health, strength or odds: those are the game's.

## Items: potions: `<name>.glb` + `<name>.item.json`

The Item Creator (Start menu) makes game items, one family at a time
(package `item_kit`). Its first family is **potions and drinks**: 26
containers (a fantasy flask and vial, soda and sports bottles, cans,
ramune, sake, a stoneware jug, a fish bottle, juice box, pouch, blood bag,
2-litre and gallon jug), 15 caps, liquids, floaties, our own labels. It
exports the item as a .glb and, beside it, its game data as
`<name>.item.json`; the same data is in the .glb's file extras. Real size:
a 12 oz can is 12 cm tall.

| What | Value |
|------|-------|
| Units / up / forward | metres, +Y up, the label's front faces **+Z** (`forward: '+Z'`) |
| Ground | the item stands on Y = 0 (a fish bottle lies on its side, mouth +X; a blood bag hangs upside down, its spout tip at Y = 0) |
| Nodes | one node per piece: `body` (the container; glass or clear plastic is a hollow shell with a real neck), `liquid`, `cap`, `cap2`, `wax`, `stopper`, `straw`, `spout`, `label`, `neckLabel`, `tag`, `emboss`, `drops`, `handle`, `fin`; `smoke` (spins about its own Y, `extras.motion: "smoke"`); each floatie its own node `floatie_N` / `bubble_N` / `marble`, at rest, `extras.motion` = `orbitz`, `boba`, `bubble` or `marble`, and `extras.motionData` = `{name, seed, speed, phase}` (+ `hopScale` on boba, `spinRadPerSec` on smoke): `speed` (0.6..1.4) and `phase` (0..6.3) are what the seed gives, so a game need not repeat Dart's random numbers; a carton's or opener's nodes have `extras.carrier` (a node with both keeps both in one `extras`) |
| Empty nodes | `grip` (where a hand grips: on the axis, `extras: {attach: 'hand', radius}`, `radius` = how thick it is there; a point on the upright item, not turned to a `grip_R` frame) and `spout` (where a mouth goes: the straw tip, the opening, a can's drink hole) |
| Materials | one unlit texture page, the baked light in `COLOR_0`; see-through pieces are `alphaMode: BLEND` with their alpha in `baseColorFactor` (glass and clear plastic 0.35; frosted plastic, or any see-through body with the Frosted chill, 0.7; liquid by clarity: clear 0.45, see-through 0.62, cloudy 0.88, opaque 1; smoke 0.4 double-sided); each see-through material the item uses has `extras.clear` (`tint`, `cover`, `edge`, `shine`): how the creator draws it, and what tells glass from clear plastic; printed-on-glass labels are cut out (`MASK`) |

Game data (file extras and the sidecar; `[x, y, z]` in metres):

| Key | What |
|-----|------|
| `id` | the name as an id (`health_potion`) |
| `family` | `potion` (`key`, `coin`, `gem`, `chest`, `book`, `box`, `spikeball`, `orb`, `mushroom` and `desk`: the sections after this) |
| `container` | `flask`, `vial`, `sports`, `longneck`, `elixir`, `orbitz`, `embossed`, `sculpted`, `pet`, `faceted`, `barrel`, `milk`, `bottlecan`, `can16`, `can12`, `ramune`, `bulbs`, `sake`, `jug`, `fish`, `tube`, `juicebox`, `pouch`, `ivbag`, `twolitre`, `gallon` |
| `material` | `glass`, `plastic`, `frosted`, `opaque`, `metal`, `ceramic`, `paper` (`opaque` and `paper` look the same: only this field tells them apart) |
| `cap` | `screw`, `crown`, `sports`, `dome`, `foil`, `cork`, `wax`, `crystal`, `paper`, `straw`, `boba` (wide straw), `ramune`, `tab`, `spout`, `none` |
| `label` | `none`, `wrap`, `sleeve`, `printed`, `sticker` |
| `volumeMl`, `volumeHint` | what it holds, and a word for it: `sip` (< 100 ml), `small`, `regular`, `big`, `huge` (2.5 l and up) |
| `liquid` | `color` (`#rrggbb`), `clarity` (`clear`, `translucent`, `cloudy`, `opaque`), `glow`, `fizz`, `fillMl` and `fill` (0..1 of `volumeMl`), `smoke` (`{color}` when it holds swirling vape smoke, else null) |
| `floaties` | a list, each `kind`, `count`, `behaviour`, `color`: **`orbitz`** `suspended-drift` (light balls hanging all through the liquid, drifting, never settling), **`boba`** `sink-bounce` (dark pearls resting on the bottom, bouncing when shaken), `marble` `trapped-rattle` (a ramune's marble in its neck). Data only: a game decides what they mean (say Orbitz = an effect that lingers, boba = bonus chunks). Their motion, as the creator's preview moves them (`floatieAt`): each node's `motionData` (`speed`, `phase`) and `floatRoom` below. `orbitz`: height = rest y + 0.18 of the room's height x sin(t x 0.35 x speed + phase) (less its value at t = 0), kept inside `lo`..`hi`; turns about the axis at 0.22 x speed rad/s, distance from the axis kept between `rMin` and `profile` at that height. `boba`: rests at the bottom, hops when shaken (height `ball` x 4 x `hopScale` x e^(-2.2 x seconds since the shake) x \|sin(11 x speed x seconds)\|). `bubble`: rises 0.012 x speed m/s from the rest height, wraps at `hi` back to `lo`, sways +-0.6 x `ball`. `marble`: still, rattles +-0.3 x `ball` on a shake |
| `floatRoom` | (items with floaties) the liquid they move in, in the item's built-upright frame, metres: `lo`, `hi` (lowest and highest height), `profile` (`[{y, rMax}]`, the furthest from the axis at each height, linear between), `rMin` (the closest, round a straw), `ball` (a floatie's radius) |
| `smokeSpinRadPerSec` | (items with smoke) 0.7: how fast the `smoke` node turns about its own Y |
| `hold` | `point` and `radius`: where a hand grips and how thick it is there |
| `spout` | where a mouth goes to drink |
| `size`, `bounds` | the item alone (not its carton or opener; see Size) |
| `carrier` | `none`, `carton` (a 12-pack tray beside it holding twelve of it), `opener` (a bottle opener on the ground beside it) |

The sidecar also carries `kind: "item.game"`, `version`, `name` and the
`design` (Asset Locker kind `item`): load it in the Item Creator to change
the item. The .glb's file extras also have `item` (its name), `kind`
(`item`), `look`, `triangles`, `vertices`, `textureSize`, `textureSizes`
(`item: [w, h]`), `textureFilter` and `vertexColors`. Every label is our own made-up brand in our pixel font, over our
patterns; no real brand, logo or character.

## Items: keys, coins, gems: `<name>.glb` + `<name>.item.json`

The Item Creator's Type page has a **Family** row: potions and drinks,
**keys**, **coins** and **gems** (package `item_kit`: `keys.dart`,
`coins.dart`, `gems.dart`). They export like potions: the .glb (one unlit
texture page, baked light in `COLOR_0`, one node per piece) and the same
game data in its file extras and in `<name>.item.json` (`kind:
"item.game"`, `version`, `name`, `design`). All art printed or stamped on
them is our own pixel art; no real money, logos or characters.

Shared keys: `units`, `up`, `forward`, `id`, `family` (`key`, `coin`,
`gem`), `material`, `hold` (`point`, `radius`), `size`, `bounds` (the item
alone, not what is beside it), `extra`, and each named point below as
`[x, y, z]` (also an empty node of that name in the .glb; a haft's
`grip` is the `grip` node itself). There is no
`spout` and no `liquid` for these families.

**Keys** stand on their tip at Y = 0, bow up, flat face toward +Z, bit
toward +X. Real size: about 7 cm long. Nodes: `stem` (tip, shaft and
collar), `bow`, `bit`; with an extra, `keyRing` and the things on it
(`ringKey0_*`, `ringKey1_*`, `keyCharm`), all with `extras.carrier`.

| Key | What |
|-----|------|
| `bow` | `ring`, `oval`, `heart`, `clover`, `crown`, `fleur`, `wings`, `flower`, `wheel`, `hexagon`, `coin` (stamped disc), `twist` (two woven wire loops), `plastic` (rubber-capped head), `house`, `househex`, `housenotch` |
| `bowFinish` | `metal`, `plastic`, `clear` (translucent: `alphaMode: BLEND`), `glow` (drawn at full light) |
| `collar`, `shaft` | `none`, `rings`, `beads`, `twist`, `neck`; `round`, `pipe`, `blade`, `twisted` |
| `bit` | `flagL`, `notched`, `stepped`, `heart`, `teeth` (modern cut), `comb`, `tubular` |
| `metal` | `brass`, `bronze`, `rusty`, `chrome`, `worn` |
| `opens` | a placeholder lock id, `lock_<id>`: a game replaces it |
| `cutCode`, `cuts` | the cut pattern (the Bit page's slider) as a code (`T4821`) and the depths of its teeth or flag steps (0..1): a lock can match a key by them |
| `lengthMm`, `glow`, `turnAxis` | its length; whether it glows; the axis it turns about in a lock (`[0, 1, 0]`) |
| `tip`, `ring` | where it goes into a lock; the bow's hole (where a key ring goes); `hold` is the bow |
| `extra` | `none`, `ring` (a ring with a house key and a small skeleton key), `tag`, `charm` (a star), `fob`, `card` (a keycard) |

**Coins** stand on their edge on Y = 0, front face toward +Z (about 26 mm
across; POGs and slammers 42 mm). Nodes: `coin`; beside it (`extras.carrier`)
`stack`, `token` or `tickets`.

| Key | What |
|-----|------|
| `shape` | `round`, `scallop`, `square`, `holed`, `hex`, `pog` (thin printed milk cap), `slammer` (thick) |
| `rim` | `plain`, `milled` (reeded edge, in the geometry), `beaded`, `stepped` |
| `faceStyle` | `stamped` (relief), `printed`, `holo` (rainbow foil) |
| `front`, `back` | an icon (`star`, `heart`, `crown`, `moon`, `bolt`, `skull`, `cat`, `ghost`, `flame`, `gem`, `key`, `sun`), `value` (the number), `plain` |
| `background` | `plain`, `burst`, `spiral`, `checker`, `rings`, `stars` |
| `value`, `currency` | the face value (1, 5, 10, 25, 50, 100) and a hint: `gold`, `silver`, `copper`, `brass`, `iron`, `token` (plastic), `pog` (card). A plastic and a card POG look the same: `material` and `currency` tell them apart |
| `diameterMm`, `thicknessMm`, `stack` | its size; how many coins in the stack beside it (0: none) |
| `face` | the front face's middle |

**Gems** stand point down: the culet, or the setting's foot, at Y = 0,
the table up (about 12 mm across). Nodes: `gem` (see-through by clarity,
like a potion's liquid: clear 0.45, see-through 0.62, cloudy 0.88, opaque
1), `core` (the inner glow, full light), `setting`, `rock` (a cluster's).

| Key | What |
|-----|------|
| `cut` | `round`, `emerald`, `princess`, `pear`, `marquise`, `oval`, `heart`, `trillion`, `cabochon`, `cluster` |
| `carats`, `sizeMm` | a hint from its volume (at 3.52 g/cm³) and its width |
| `color`, `clarity`, `glow` | `#rrggbb`; `clear`, `translucent`, `cloudy`, `opaque`; inner glow |
| `setting`, `settingMetal` | `none`, `prong`, `bezel`; `gold`, `silver`, `rose`, `bronze`, `black` (null without a setting) |
| `mount`, `table` | where a ring or amulet attaches it (the bottom middle, +Y up from there); the top of the table |

Ten ready-made of each family are on the Load screen. Every combination
the item_kit flush test builds (each bow with each shaft, each bit on each
shaft, each coin shape with each rim, each cut with each setting) passes
with no coplanar area and under 15 wrong pixels per 10000 (measured: keys
at most 1.0, coins 0.4, gems 0).

## Items: chests: `<name>.glb` + `<name>.item.json`

Treasure chests, trunks, coffers, crates and barrels (package `item_kit`:
`chests.dart`, `chest_build.dart`) export like the other items (one unlit
texture page, baked light in `COLOR_0`, the game data in the file extras
and the sidecar). A chest stands on Y = 0, its front toward +Z, its lid's
hinge at the back. Nodes: `body` (with its trim and lock plate), `lid`,
`padlock` (if it has one: a game can take it off), `loot` (gold or gems,
if any), and the empty nodes `grip`, `lootSpot`, `front`, `keyhole`.

The `lid` node is built shut round its hinge: its translation is the
hinge (`lid.pivot`), its rotation the state's angle about its local X axis.
A game opens it by turning that node from `0` (shut) to `openAngleDeg`.

| Key | What |
|-----|------|
| `itemKind` | `treasure`, `trunk`, `coffer`, `crate`, `barrel` |
| `use` | `container` |
| `lidShape`, `body`, `trim`, `metal`, `wear` | `dome`/`flat`; `wood`, `oldWood`, `painted`, `steel`; `none`, `bands`, `corners`, `both`; `iron`, `polished`, `rusty`; 0..1 |
| `state` | `closed`, `ajar`, `open` (as exported) |
| `lid` | `node` (`lid`), `pivot` `[x, y, z]`, `axis` (`[1, 0, 0]`), `angleDeg` (now), `closedAngleDeg` (0), `openAngleDeg` (-100), `angles` (`closed`, `ajar`, `open` in degrees; negative opens) |
| `lock` | `kind` (`none`, `plate`, `padlock`), `node` (`padlock` or null), `keyhole` `[x, y, z]` or null |
| `contents` | `empty`, `gold`, `gems` |
| `loot` | `node` (`loot` or null), `point` (where loot sits: the heap's top, or the floor), `floorY`, `room` (`min`, `max`: the hollow inside; `shape` `box`, or `round` for a barrel: the circle in that box) |
| `lootSpot`, `front`, `keyhole` | points (also empty nodes) |
| `restsOn` | `floor` |

## Items: plain items: `<name>.glb` + `<name>.item.json`

Things a game needs one or two models of, not a maker of their own
(package `item_kit`: `plain_items.dart`, `plain_build.dart`): healing and
cures (family `cure`), repairs and supplies (family `supply`), key items (family `keyitem`), scrap to collect or sell (family `scrap`), what monsters leave behind
(family `drop`), materials and valuables to craft with or sell (family
`material`), things to equip that are not clothes or weapons (family
`trinket`), ammunition for the Weapon Creator's guns (family `ammo`), grenades and
mines (family `bomb`), pickups for a first person game (family `pickup`), food (family `food`). Each kind is one model with its colourways and a
wear slider (new to well used); nothing else is chosen. They export like
the other items: one unlit texture page (the owner's photo tiles: moulded
plastic, rubber, enamel paint, metal, brass, foil, paper, cardboard, cloth), baked
light in `COLOR_0`, the game data in the file extras and the sidecar, the
empty node `grip` where a hand holds it, and its inventory icon from **Make
inventory icon**. Real sizes; an item stands on Y = 0 over its own middle,
its front toward +Z; long things lie along X.

Nodes: `item` (its solid parts), and in the kinds that have them `shell`
(a clear shell: glass, or clear plastic in a clear colourway; a material
with `BLEND`), `inside` (what shows through it) and `liquid`.

| Key | What |
|-----|------|
| `family` | `cure`, `supply`, `keyitem`, `scrap`, `drop`, `material`, `trinket`, `ammo`, `bomb`, `pickup`, `food` |
| `thing` | the model (below); the file's own `kind` stays `item` |
| `use` | a hint for the game, never a rule: `heal`, `cure`; `repair`, `fuel`, `oil`, `power`, `ammo`; `key`; `scrap`; `material`; `craft`; `sell`; `equip`; `throw`, `place`; `armor`, `power` |
| `colourway` | the colourway's id (below) |
| `clear` | `true` if this colourway's shell is clear plastic or glass you see into |
| `wear` | 0 (new) .. 1 (well used), as exported |
| `restsOn` | `base` (stands) or `side` (lies flat) |
| `material` | `plastic`, `glass`, `metal`, `foil`, `cloth`, `card`, `paper`, `bone`, `fur`, `skin`, `jelly`, `flesh`, `shell`, `feather`, `scale`, `stone`, `wood`, `rope` |
| `suggest` | suggestions a game may ignore (below): `role`, `rarity`, `rarityName`, `droppedBy` |
| `hold`, `top`, `bottom`, `middle` | where a hand grips it (`point`, `radius`) and three points |
| `bite`, `inMouth` | only on what a mouth can hold: the point the lips close on, and where the item goes on a character's `mouth` node ("In the mouth" below) |
| `bounds`, `size` | the item's real box, metres |
| `iconView` | the angle its inventory icon is seen from (every item of every family has it): `{yaw, pitch, roll}` in radians. `yaw` 0 and `pitch` 0 look at its front (+Z), `pitch` -1.57 straight down on it; `roll` then turns the picture anticlockwise. Long thin things lie corner to corner and flat ones are seen face on, so they read at 32 pixels. To draw your own picture of the item the same way, put the camera there and fit the item to the square |

**Suggestions (`suggest`).** Every plain item carries a plain hint for a
game's item table; prices, effects and drop rates are the game's own.
`role` is one of `use` (used up: cures, supplies), `material` (crafted
with or sold: scrap, drops), `valuable` (sold), `equip` (worn for an
effect) or `key` (a key item). `rarity` is 1 (everywhere) to 5 (one of a
kind), `rarityName` the same in words (`common`, `uncommon`, `rare`,
`epic`, `legendary`). `droppedBy` lists the kinds of monster that might
leave it behind, by the `type` monsters export with (`bat`, `rat`,
`slime`, `spider`, `scorpionCrab`, `mushroom`), and `dog`, `cat`, `bird`,
`reptile`, `machine` for kinds still to come; empty for things no monster
drops. Scrap is `droppedBy` `machine`, and so are the car battery and
the oil can.

A game picks the colourway and wear it wants by exporting that item (or
building it from the sidecar's `design` with `item_kit`): `parts` holds
`<family>Kind` and `<family>Way` (`<kind>.<colourway>`), `sliders` holds
`<family>Wear`.

**Healing and cures (`cure`)**

| `thing` | What | Size | Colourways (`colourway`) | Its own keys and points |
|--------|------|------|--------------------------|-------------------------|
| `pillBottle` | a pill bottle with a push-and-turn cap and a paper label | 86 mm tall | `amber`, `cobalt`, `bubblegum` (clear: the capsules show), `clinic` (solid white) | `holds`: `capsules` |
| `capsule` | one big capsule | 24 mm long | `redWhite`, `toxic`; `beads`, `sunset` (one half clear, beads inside) | |
| `blister` | a foil blister pack: ten pockets, two pushed out | 96 x 58 mm | `silver`, `gold`, `candy`, `night` | `tablets`: 8 |
| `bandage` | a bandage roll, its end held by two clips | 50 mm tall | `white`, `tan`, `sport`, `field` | |
| `aidKit` | a first-aid carry case: handle, two latches, a cross | 26 x 21 x 8.5 cm | `green`, `white`, `orange`; `aqua` (clear: a bandage, a bottle and boxes inside) | `handle` (the hold) |
| `aidPouch` | a zipped first-aid belt pouch | 16 x 13 cm | `red`, `olive`, `teal` | |
| `syringe` | a glass syringe with its dose | 147 mm long | `green`, `red`, `blue`, `violet` (the dose's colour) | `tip` (the needle's point), `plunger` |
| `injector` | an auto-injector pen with a pull-off cap | 139 mm long | `yellow`, `white`; `grape` (clear: spring and dose inside) | `tip` (the end pressed to the skin) |
| `ointment` | a squeezed metal ointment tube | 134 mm long | `teal`, `sun`, `berry`, `bare` | `nozzle` |
| `salveTin` | a flat round salve tin | 62 mm across | `mint`, `tiger`, `navy` | |
| `antidote` | a stoppered medicine vial with a crimped cap | 53 mm tall | `green`, `violet`, `amber`, `cyan` (the liquid's colour) | |
| `ampoule` | a sealed glass ampoule | 59 mm tall | `clear`, `brown`, `toxic` | `neck` (where it snaps) |

The cross on the first-aid kit and pouch is a plain plus in the
colourway's own colours (green, white, orange, red), not any real emblem.
A fantasy vial with a cork or wax cap is a potion (above), not one of
these.

**Food (`food`)**

| `thing` | What | Size | Colourways (`colourway`) | Its own keys and points |
|--------|------|------|--------------------------|-------------------------|
| `toast` | a slice of toast, lying face up | 100 x 104 x 16 mm | `plain`, `butter` (a knob half melted in), `jam` | `bitten`: false; `bite`, `inMouth` |
| `toastBitten` | the same slice with a bite out of the top edge | the same | the same three | `bitten`: true; `bite` (its foot: the bite shows), `inMouth` |

`wear` is how dark it is toasted. It goes on a table or a plate as it is
(on Y = 0, face up), in the hand by its `grip`, and in the mouth.

**In the mouth.** `inMouth` is `{attach: 'mouth', position, rotation}`.
Parent the item's root to the character's `mouth` node ("Attach points"),
take that node's `gearScale` as g, and set the item's position to
`position` x g, its rotation to `rotation` and its scale to g. (Or line the
item's own empty node `bite` up with `mouth`: the same place.) Then show
the face the node names (`extras.face`: `face_mouthE`, teeth on the
bread), or that mouth in the mood she is in: `mood_<mood>_mouthE`. The
item follows the head in every move, and is as big as it is in the hand.
For anything else small enough, put the edge the lips close on about 7 mm
behind the node (-Z), the rest out along +Z.

To drop it: unparent it where it is, keeping its place, turn and size in
the world, let it fall (its `bounds` are its box), and put her face back
(`face_neutral`, or her mood's). Whether she still has it at the end is
for the game to keep track of.

**Repairs and supplies (`supply`)**

| `thing` | What | Size | Colourways (`colourway`) | Its own keys and points |
|--------|------|------|--------------------------|-------------------------|
| `toolbox` | a steel hand toolbox with a ridged lid, two latches | 42 x 23 x 20 cm | `red`, `blue`, `army`; `plastic`, `grape` (moulded plastic, two colours) | `handle` |
| `wrench` | a spanner: open jaw one end, ring the other | 196 mm long | `chrome`, `black`, `old` (rusty); `red`, `lime` (a dipped grip) | `jaw`, `ring` |
| `repairKit` | a flat case of patches, glue and a small tool | 15 x 9.5 x 3.6 cm | `orange`, `blue`; `clear`, `lime` (clear lid: the contents show) | |
| `fuelCan` | a 20 litre can: pressed sides, three carry bars | 34 x 45 x 15 cm | `red`, `olive`, `yellow`, `blue` | `holds`: `fuel`, `litres`: 20; `spout`, `handle` |
| `oilBottle` | a litre of motor oil, its neck to one side | 236 mm tall | `gold`, `red`, `teal`, `silver` | `holds`: `oil`, `litres`: 1; `spout` |
| `oiler` | a thumb-pump oil can with a long spout | 181 mm tall | `copper`, `red`, `green`, `brass`, `rusty` | `holds`: `oil`; `spout` |
| `flashlight` | a chunky flashlight, lying, its lens to +X | 178 mm long | `yellow`, `teal`, `clearIce`, `clearLime` (clear: its two cells and spring show) | `beam`: `from` (`lens`), `along`, `degrees`; `lens`, `switch`; the glass is a mesh of its own, `lens`, to light up |
| `sprayCan` | a spray can, its cap off, the nozzle's hole to the front | 164 mm tall | `pink`, `lime`, `cyan`, `orange`, `violet` | `holds`: `paint`, `paint` (its colour, `#RRGGBB`); `nozzle`; `label`: `blank`, `labelRect`, `labelSize` (below) |
| `carBattery` | a twelve-volt battery: two posts, six cell caps | 24 x 20 x 17 cm | `black`, `white`, `green`, `grape`, `rusty` | `volts`: 12; `plus`, `minus` (the posts) |
| `cell` | a fat torch battery | 61 mm tall | `copper`, `volt`, `lime`, `pink` | `volts`: 1.5; `plus` |
| `bulletBox` | a card box of rounds, its tray pulled out a little | 10 x 5 x 3.6 cm | `buff`, `green`, `black`, `blue` | `rounds`: 20 |
| `shell` | one shotgun shell, standing | 61 mm tall | `red`, `green`, `blue`, `black` | `rounds`: 1; `primer` |
| `cartridge` | one rifle round, standing | 71 mm tall | `brass`, `tracer` (red tip), `steel`, `silver`, `copper` (green tip, red ring) | `rounds`: 1; `tip` |
| `ammoBelt` | eleven linked rounds laid in a slow bend | 172 mm long | `brass`, `tracer`, `steel` | `rounds`: 11 |
| `rocket` | a finned rocket, standing on its fins | 53 cm tall | `olive`, `white`, `grey`, `orange` | `rounds`: 1, `explosive`: true; `tip`, `nozzle` |

The numbers (`litres`, `volts`, `rounds`) describe the model, for a game
to use or ignore. Labels are pictures and unreadable small print: a drop
for oil and fuel, a bolt for power. The room and car kits have their own
wrench, tool chests and fuel can as scenery; these are the ones to carry.

**Key items (`keyitem`)**

| `thing` | What | Size | Colourways (`colourway`) | Its own keys and points |
|--------|------|------|--------------------------|-------------------------|
| `map` | a folded map, one fold lifted: hills, a river, a dotted way to a cross | 20 x 11 cm | `cream`, `survey`, `tourist`, `night` | `folded`: true |
| `letter` | a sealed envelope, back up, a wax seal on the flap; stamp and address lines under | 16 x 11 cm | `cream`, `airmail` (striped edge), `pink`, `black` | `sealed`: true; `seal` |
| `photo` | an instant photograph, lying face up | 88 x 107 mm | `white`, `aged`, `sepia`, `black` (they tone the picture) | `picture`, `pictureRect`, `pictureSize`; `pictureCentre` |
| `idCard` | a clip-on pass: a head-and-shoulders picture, print, a bar code | 86 x 54 mm + clip | `staff`, `visitor`, `lab`, `hazard` | `clip` |
| `keycard` | a chip card with a stripe and arrows | 86 x 54 mm | `white`, `black`, `red`; `ice`, `pink` (clear: aerial coil and chip inside) | `chip` |
| `radio` | a hand radio: screen, speaker, talk key, knob, aerial | 21 cm tall with its aerial | `black`, `olive`, `rescue`; `ice`, `grape` (clear: board, speaker, cells inside) | `aerial`, `speaker`, `talkKey` |
| `handheld` | a hand-held computer: screen, little keyboard, a pen down its side | 13 x 9 x 1.6 cm | `graphite`, `silver`; `atomic`, `lime` (clear: board and cells inside) | `screen`, `pen` |
| `barPhone` | a mobile phone on its back, a stub of an aerial | 50 x 138 x 21 mm | `navy`, `mustard`, `clearGrape`, `clearAqua` (clear: board and battery) | `ear`, `mouth`, `screen` |
| `flipPhone` | a flip phone, open: its keys flat, its lid leaning back | 48 mm wide, 82 mm tall | `silver`, `cherry`, `clearPink`, `clearIce` (clear: boards and battery) | `ear`, `mouth`, `screen`, `hinge` |
| `letterOpen` | the envelope opened: its flap folded back with half the broken seal, the page drawn half out | 16 x 18 cm | `cream`, `airmail`, `pink`, `black` (the sealed `letter`'s own, so one can turn into the other) | `sealed`: false; `page` |
| `parcel` | a parcel in paper, string both ways, a bow, a label and stamp | 16 x 12 x 9 cm | `kraft`, `gift` (stripes), `dots`, `red` | `wrapped`: true; `knot`, `label` |
| `wanted` | a wanted notice pulled off a wall, its foot curling up: a face, WANTED and REWARD | 16 x 21 cm | `old`, `punk` (hot pink), `lime`, `blue` | `picture`, `pictureRect`, `pictureSize`; `pictureCentre` |
| `wantedRoll` | the same notice rolled print side out, tied near each end | 16 x 5 cm | the same four | `rolled`: true; `picture`, `pictureRect` |
| `trainTicket` | a stiff card with a bite clipped out of it, a train, a date stamp | 85 x 54 mm | `buff`, `pink`, `sky`, `night` | `ride`: `train`; `punched`: true |
| `busTicket` | a strip torn off a roll, a bus, zones, a stub | 98 x 40 mm | `red`, `teal`, `violet`, `mustard` | `ride`: `bus` |

There is no price, name or amount on any of them: those are the game's to
say.

**The Room Creator's pocket things.** Five of its objects are key items
too, each the room object's own model (`roomObject` names it) in the
object's own colourways, given what an item has: an icon view, a hand's
hold, wear and a page of its own. Lay the object in a room and hand out
the item for the same thing.

| `thing` | What | Size | Colourways (`colourway`) | `roomObject` |
|--------|------|------|--------------------------|--------------|
| `pager` | a belt pager: screen, buttons, a clip | 64 x 49 x 26 mm | `original`, `hotPink`; `clearGrape`, `clearLime`, `clearSmoke` | `ctPager` |
| `cassettePlayer` | the player alone, a tape in it (its cord and headphones stay in the room) | 12 x 9 x 3 cm | `original`, `yellowSport`; `clearIce`, `clearMelon` | `ctWalkman` |
| `disposableCamera` | a card wrapper, a winding wheel, a flash | 11 x 6 x 4 cm | `original`, `tealPink`; `clearIce`, `clearMelon` | `ctDisposable` |
| `handheldGame` | a wide handheld game, face up | 14 x 12 x 3 cm | `original`, `grapeTangerine`, `lagoonCoral`, `smokeRed`; `clearGrape` | `hhClassic` |
| `tallHandheld` | an upright handheld game, face up | 10 x 15 x 3 cm | `original`, `tangerinePlum`, `limeNavy`, `cherryAqua`; `clearLime` | `hhTall` |

**In the hand.** Put the item's `grip` on the character's `grip_R` or
`grip_L`, scaled by that node's `gearScale`, the hand in its `claw` shape.
Turns that suit the flashlight, phones and spray can (`grip_R`, whose +Z is
the way a held blade points): the flashlight a quarter turn so its +X goes
to +Z; the spray can so its +Y goes to +Z and its front to -Y; a phone so
its top (-Z) goes to +Z and its keys (+Y) to +X, its back on the palm.

**The spray can's label** is blank, for a game to print its own on: a mesh
of its own (`label`) round the can. Draw over `labelRect` of the texture
(`[left, top, right, bottom]`, 0..1), or give that mesh another material;
`labelSize` is its width round the can and its height in metres. Its middle
is at the front.

**A wanted notice's face.** `parts.keyitemPicture` picks one of `bandit`,
`punk`, `longHair`, `beast`, `robot`, `unknown` (a question mark), printed
in the notice's own two inks. A game puts in its own face as it does its
own photograph (next paragraph): `wanted` has the mesh `picture`, and both
give `pictureRect`, the square to paint over on the texture. On
`wantedRoll` the face goes round the roll, so there the texture is the
only way.

**The photograph's picture.** The design's `parts.keyitemPicture` picks
one of `skyline`, `beach`, `road`, `friends`, `house`, `blank` (exported
as `picture`). To show its own picture a game has two ways, both from the
file alone: the picture is its own mesh, `picture` (a flat square in the
plane of the photo's face, `pictureSize` metres), so a game can give that
mesh its own material; or it can paint over the square `pictureRect`
(`[u0, v0, u1, v1]`, 0..1 of the texture page, v down) in the item's
texture. The border, back and wear stay as exported.

**Scrap (`scrap`)**

| `thing` | What | Size | Colourways (`colourway`) | Its own keys and points |
|--------|------|------|--------------------------|-------------------------|
| `gear` | a gear lying flat: fourteen teeth, a bore, five holes | 90 mm across | `steel`, `brass`, `rusty`, `orange`, `teal` | `teeth`: 14 |
| `gearPair` | a small gear on a big one, one bore through both | 76 mm across | `steel`, `brass`, `rusty`, `purple` | `teeth`: [12, 7] |
| `pipe` | a pipe bend: a bolted flange one end, a threaded collar the other | 14 x 13 cm | `copper`, `steel`, `rusty`, `red`, `pvc` | `flange`, `thread` |
| `wire` | a coil of wire with a loose, stripped end | 12 cm across | `copper` (bare), `red`, `earth`, `black`, `blue` | `metres`: 10; `end` |
| `board` | a circuit board, a corner snapped off: chips, capacitors, a socket, a cell | 10 x 7 cm | `green`, `blue`, `red`, `night` | |
| `plate` | a bent sheet of metal: bolt holes, one torn out | 13 x 9 cm | `steel`, `rusty`, `hazard`, `blue` | `bent`: true |
| `bolts` | two bolts, a screw, a nut and a washer | 9 x 8 cm together | `zinc`, `brass`, `black`, `rusty` | `pieces`: 5 |
| `piston` | an old piston, crown down, its rod up | 165 mm tall | `alu`, `oily`, `rusty`, `race` | `crown`, `bigEnd` |
| `sparkPlug` | a spark plug, lying | 66 mm long | `white`, `rusty`, `pink`, `teal` | `tip`, `terminal` |
| `headlamp` | a round headlamp, its wires cut; the rusty one cracked, the tuned one taped | 18 cm across | `rusty`, `cleaned`, `tuned` | `lens` |
| `hubcap` | a domed hubcap lying face up, slots round it | 34 cm across | `rusty`, `cleaned`, `tuned` | |
| `coilSpring` | a car's coil spring, standing: five turns, a painted stripe | 15 cm tall | `rusty`, `cleaned`, `tuned` | |
| `fanBelt` | a toothed belt, lying as it hung on its three pulleys | 24 x 16 cm | `rusty` (cracked), `cleaned`, `tuned` | |
| `carburettor` | its throat and flap in front, the fuel bowl under it, a lever and a fuel pipe | 12 cm tall | `rusty`, `cleaned`, `tuned` | `throat` |
| `blankPlate` | a dented car plate with nothing on it: a border, bolt holes, bands of colour | 30 x 15 cm | `rusty`, `cleaned`, `tuned` | `blank`: true |

**A car part's quality.** Eleven of these come `rusty`, `cleaned` and
`tuned`, exported as `quality`, for a game that lets a player clean a
drop up or tune it: the six car parts above by those colourways, and the
gear (`rusty`, `steel`, `teal`), piston (`rusty`, `alu`, `race`), spark
plug (`rusty`, `white`, `pink`), car battery (`rusty`, `white`, `grape`)
and oil can (`rusty`, `copper`, `green`) by theirs. A colourway with no
`quality` is only a colour.

**Monster drops (`drop`)**

| `thing` | What | Size | Colourways (`colourway`) | `droppedBy`, rarity; its own keys and points |
|--------|------|------|--------------------------|-----------------------------------------------|
| `fang` | a long curved tooth, its root still red | 65 mm | `ivory`, `venom`, `black`, `gold` | bat, rat, spider, dog, cat; 2; `tip` |
| `claw` | a hooked claw with a tuft of fur | 66 mm | `black`, `ivory`, `red`, `teal` | rat, bat, dog, cat, scorpionCrab; 2; `tip` |
| `bone` | a bone, two knuckles each end | 110 mm | `white`, `old`, `burnt`, `glow` | rat, bat, dog, cat; 1 |
| `pelt` | fur rolled and tied with two cords, its edge loose | 12 x 9 cm | `grey`, `tan`, `tiger`, `snow`, `punk` | rat, dog, cat; 2 |
| `batWing` | a piece of wing: skin between finger bones | 15 x 8 cm | `night`, `brown`, `blood`, `ghost` | bat; 2 |
| `slimeJar` | a glass jar of slime, lid on, a label | 76 mm tall | `green`, `blue`, `pink`, `tar` | slime; 2; `holds`: `slime` |
| `slimeBlob` | a see-through blob of jelly, its core and bubbles inside | 9 cm across | `green`, `blue`, `pink`, `gold` (all clear) | slime; 1; `core` |
| `silk` | spider silk wound on a spool, an end let down | 46 mm tall | `white`, `moon`, `gold`, `widow` | spider; 2; `metres`: 30 |
| `venom` | a full venom sac with its duct | 60 mm | `green`, `purple`, `amber`, `red` | spider, scorpionCrab, bat; 3; `holds`: `venom`; `duct` |
| `shellPlate` | a piece torn off a crab's or turtle's back: ribs fanning to a toothed rim, a rough thick break | 14 x 11 cm | `red`, `blue`, `sand`, `purple` | scorpionCrab; 2 |
| `stinger` | a tail tip: a bulb and its hooked sting | 76 mm | `amber`, `black`, `red`, `toxic` | scorpionCrab; 3; `tip` |
| `spore` | a tied spotted pouch, spores heaped in its mouth | 60 mm tall | `red`, `purple`, `teal`, `yellow` | mushroom; 2; `holds`: `spores` |
| `feather` | a broad flight feather, split here and there, with its curved quill | 16 cm | `white`, `crow`, `fire`, `teal` | bird; 1; `quill` |
| `scale` | one big scale, a keel down it | 54 x 68 mm | `green`, `blue`, `gold`, `holo` | reptile; 3 |
| `eyeLens` | a machine's eye: a lens under glass in its housing, a cut cable | 53 mm across | `red`, `blue`, `green`, `amber` | machine; 3; `lens` |

**Materials and valuables (`material`)**

The first six are `suggest.role` `material` (`use`: `craft`); the rest
are `valuable` (`use`: `sell`).

| `thing` | What | Size | Colourways (`colourway`) | Rarity; its own keys and points |
|--------|------|------|--------------------------|----------------------------------|
| `ore` | a broken lump of rock, crooked veins of metal running round it and crystals grown from them, two chips beside it | 8 cm | `iron`, `copper`, `silver`, `gold`, `star` | 1 |
| `ingot` | a poured bar, its mark and fineness sunk in the top | 100 x 46 x 24 mm | `iron`, `copper`, `silver`, `gold`, `star` | 2 |
| `cloth` | a flat bolt of cloth in a paper band, its end pulled out | 17 x 11 cm | `stripe`, `check`, `denim`, `dots` | 1; `metres`: 5 |
| `leather` | a hide rolled up and strapped, on its end | 12 cm tall | `tan`, `black`, `red`, `blue` | 2 |
| `wood` | three logs bound with two ropes | 16 x 9 cm | `oak`, `birch`, `cherry`, `blue` | 1; `logs`: 3 |
| `rope` | a rope coiled in a stack, its whipped end let down | 12 cm across | `hemp`, `climb`, `hazard`, `sea` | 1; `metres`: 20 |
| `statuette` | a little idol sat cross-legged, hands on its knees, long ears and a rayed headdress, on a plinth | 11 cm tall | `gold`, `jade`, `rose`, `onyx` | 4 |
| `goblet` | a stemmed cup, a band of gems, filled to the brim | 10 cm tall | `gold`, `silver`, `copper`, `black` | 3 |
| `crown` | a band with five points, a gem under each | 11 cm across | `gold`, `silver`, `rose`, `black` | 5; `wornOn`: `head` |
| `coinPouch` | a tied pouch, coins in its mouth, three fallen out | 11 cm | `brown`, `red`, `purple`, `green` | 2; `holds`: `coins` |
| `pearl` | a ribbed shell hinged open, the pearl on its lower half | 8 cm | `white`, `black`, `pink`, `gold` | 4; `pearl` |
| `watch` | a pocket watch on its back: winder, bow and chain | 52 mm across | `gold`, `silver`, `copper`, `black` | 3; `winder` |
| `musicBox` | lid open on a mirror, the pinned drum and comb, a crank | 10 x 7 cm | `walnut`, `white`, `pink`, `teal` | 3; `plays`: `tune`; `crank` |
| `camera` | a compact camera: big lens, flash, grip, button | 112 x 64 x 34 mm | `black`, `silver`, `yellow`, `pink`, `clear` (clear) | 3; `lens`, `button` |
| `card` | a rare foil trading card, a horned little creature on it | 63 x 88 mm | `holo`, `gold`, `toxic`, `shadow` | 4; `number`: `1/9` |
| `record` | an award record: grooves, a light across them, its label | 30 cm | `gold`, `platinum`, `rose`, `ice` | 4; `award`: true |

The clear camera shows its board, film and flash capacitor (`inside`).

**Charms and trinkets (`trinket`)**

All are `suggest.role` `equip`. `wornOn` says where one might go
(`finger`, `neck`, `chest`, `wrist`; `charm`: carried or hung; `slot`:
fitted into gear; `stuck`: stuck on something): a hint, like the rest.
What it does when equipped is the game's.

| `thing` | What | Size | Colourways (`colourway`) | Rarity; its own keys and points |
|--------|------|------|--------------------------|----------------------------------|
| `ring` | a band on its edge, a big cut stone in a clawed setting | 34 mm tall | `ruby`, `sapphire`, `emerald`, `amethyst`, `ice` | 3; `wornOn`: `finger`; `stone` |
| `amulet` | a rayed medallion with a stone, on its chain | 37 mm across | `sun`, `moon`, `toxic`, `heart` | 4; `wornOn`: `neck`; `stone` |
| `dice` | a pair of dice on one cord | 24 mm dice | `white`, `red`, `lime`, `purple`, `black` | 2; `wornOn`: `charm` |
| `badge` | a five-pointed star, a bolt of lightning on its boss | 57 mm | `gold`, `silver`, `black`, `pink` | 2; `wornOn`: `chest` |
| `wristband` | a terry sweatband on its edge, three stripes round it | 69 mm across | `white`, `black`, `pink`, `green`, `purple` | 1; `wornOn`: `wrist` |
| `powerChip` | a chip on ten legs, a glowing core proud of its top | 49 x 38 mm | `black`, `blue`, `white`, `purple`, `clear` (clear) | 3; `wornOn`: `slot`; `core` |
| `sticker` | a die-cut burst, a grinning flame-haired face on it | 64 mm | `hot`, `cool`, `pink`, `toxic`, `holo` | 1; `wornOn`: `stuck` |
| `dogTags` | two stamped tags with rubber rims on a ball chain | 52 x 87 mm | `steel`, `gold`, `black`, `pink` | 2; `wornOn`: `neck` |

The clear power chip shows its die on a little board (`inside`).

**Ammunition (`ammo`)**

What the Weapon Creator's five guns fire, throw out and are loaded with,
and what it is kept in. A colourway of a full thing and of its empty one
(or a shut box and its open one) has the same id, so a game swaps one
model for the other. These keys are in every one, and in `shell`,
`cartridge`, `bulletBox` and `ammoBelt` above (`null` keys are left out):

| Key | What |
|-----|------|
| `ammo` | what kind: `pistol`, `revolver`, `smg`, `shell`, `rifle`, `cell`; `bullet`, `buckshot` (bare); `mixed` |
| `fits` | the guns it loads, by the Weapon Creator's ids: `pistol`, `revolver`, `smallMachineGun`, `pumpShotgun`, `sciFiRifle` |
| `rounds` | how many it holds as named (12 in a pistol magazine, 30, 6, 24 shots in a cell): a suggestion |
| `state` | `live`, `spent`; `full`, `empty`; `shut`, `open` |
| `swap` | the `thing` it turns into: a round and its spent case, full and empty, shut and open |
| `leaves` | the `thing` thrown out for each shot |
| `bullet` | the `thing` that flies: `leadBullet`, `buckshot` |

| `thing` | What | Size, mm | Colourways (`colourway`) | Its own keys and points |
|---------|------|----------|--------------------------|--------------------------|
| `pistolRound` | round-nosed, standing | 31 tall | `brass`, `lead`, `silver`, `greenTip`, `redTip` | `tip`, `primer` |
| `revolverRound` | rimmed, a flat nose with a shoulder, standing | 39 tall | the same | the same |
| `smgRound` | necked and pointed, standing | 41 tall | the same | the same |
| `pistolCasing`, `revolverCasing`, `smgCasing`, `rifleCasing` | the spent case on its side, hollow, struck, its mouth to +X | 21, 29, 29, 51 long | `brass`, `silver`, `copper`, `black` | `mouth`, `primer` |
| `shotgunHull` | a spent shell on its side, its crimp open | 66 long | `red`, `green`, `blue`, `black` | `mouth`, `primer` |
| `leadBullet` | one bare bullet on its side | 17 long | `lead`, `copper`, `silver` | `tip` |
| `buckshot` | nine loose balls | 8 each | `lead`, `copper`, `silver` | `pieces` |
| `pistolMagazine`, `pistolMagazineEmpty` | on its side, foot to -X; windows show brass, or dark | 122 x 48 | `steel`, `gold`, `black`, `grape` | `mouth`, `foot` |
| `smgMagazine`, `smgMagazineEmpty` | the curved one, on its side | 133 x 87 | the same | the same |
| `energyCell`, `energyCellSpent` | the sci-fi rifle's cell, contacts up | 50 x 67 x 36 | `teal`, `lime`, `pink`, `amber` | `glows`, `glowColour`; `mouth` |
| `speedLoader`, `speedLoaderEmpty` | six revolver rounds on a disc with a knob | 56 across | `black`, `green`, `red` | `knob`, `tips` |
| `shellHolder` | six shotgun shells in loops | 169 x 64 | `red`, `green`, `blue`, `black` | |
| `roundBox`, `roundBoxOpen` | a card box of 40 pistol rounds; open, two are gone | 115 x 74 x 36 | `white`, `halves`, `navy`, `orange`, `sky` | |
| `shellBox`, `shellBoxOpen` | a card box of 25 shells; open, two are gone | 124 x 124 x 66 | `halves`, `white`, `violet`, `pink`, `red` | |
| `ammoTin`, `ammoTinOpen` | a steel case with a folding handle; open, rifle rounds | 289 x 150 x 211 | `olive`, `sand`, `orange`, `blue` | `handle` (shut), `catch` |
| `ammoCase`, `ammoCaseOpen` | a moulded plastic case; open, loose pistol rounds | 330 x 171 x 219 | `black`, `teal`, `olive`, `purple` | `catch` |
| `ammoCrate`, `ammoCrateOpen` | a plank crate, rope handles; open, packed with boxes | 568 x 294 x 250 | `pine`, `green`, `red`, `blue` | `handleRight`, `handleLeft` |
| `brassPile`, `hullPile`, `bulletPile`, `roundPile` | heaps: 22 spent cases, 14 spent shells, 20 bullets, 18 live pistol rounds | 67 to 205 across | `brass`, `mixed`, `black`; `red`, `mixed`, `cool`; `lead`, `mixed`, `copper`; as `pistolRound` | `pieces` |

An open thing stands where its shut one stood, its lid folded back past
its own footprint.

**Grenades and mines (`bomb`)**

Three to throw (`use: throw`) and three to put down (`use: place`). What
moves is a node of its own beside `item`: take `pin` off when it is
pulled, let `lever` fly when it is let go, sink `plate` by `pressMetres`
when it is trodden on, light `glow`. (The ball with a pin and a lever, and
the sea mine, are Spike balls and bombs, below.)

| Key | What |
|-----|------|
| `goesOff` | what sets it off: `fuse` (a while after it is thrown), `step`, `wire`, `beam` |
| `effects` | the effects it plays there, by their exported names, together |
| `blasts` | `round` (all ways) or `forward` (out of its front, +Z) |
| `fuseSeconds`, `reachMetres`, `lastsSeconds` | suggestions; left out where they do not apply |
| `holdUp`, `holdSide` | a grenade's: which way up a hand holds it, two directions of its own space. In the right hand put its `grip` on `grip_R`, `holdUp` along that node's +Z (the thumb's side) and `holdSide` along its +X (out of the palm: the ring to the left hand). `grip_L`: +Z and -X |
| `smokeColour`, `glowColour` | `#RRGGBB`: tint the smoke; the light |

| `thing` | What | Size, mm | Colourways (`colourway`) | Its own nodes and points |
|---------|------|----------|--------------------------|--------------------------|
| `stickGrenade` | a can on a wooden handle, lying, the can to +X | 280 long | `teal`, `plum`, `red`, `olive` | `pin` (the cap with its cord); `pin`, `head` |
| `smokeGrenade` | a can, a pull ring, a lever down its side | 136 tall | `pink`, `green`, `violet`, `orange`, `grey` | `pin`, `lever`; `pin`, `lever`, `smoke` |
| `energyGrenade` | two shells round a light, a button on top | 95 tall | `cyan`, `lime`, `pink`, `amber` | `glow`, `button`; `button`, `light` |
| `stepMine` | a flat disc, a plate on top, a handle behind | 300 x 74 | `rust`, `olive`, `sand`, `navy` | `plate`; `plate` |
| `wireMine` | a bowed box on four legs, a peg at each end of its top | 292 x 229 | the same | `pin` (the pegs); `wireLeft`, `wireRight`, `front` |
| `beamMine` | a low drum with three claws; its underside goes on a floor or a wall | 260 x 71 | as `energyGrenade` | `glow`; `beam` (it leaves along +Y), `light` |

**Pickups (`pickup`)**

Health, armor, ammunition and power-ups to walk over and grab. What is
lit is the node `glow` beside `item` (its colour in `glowColour`): hide it,
tint it or make it pulse. The front is +Z (the sneaker's toe is to +X).

| `thing` | What | Size, mm | Colourways (`colourway`) | `kind`, `size`, `gives` |
|---------|------|----------|--------------------------|-------------------------|
| `healthCanister` | a lit heart in a clear tube between two bumpers, a handle on top (`shell`, `inside`) | 124 x 228 tall | `mint`, `grape`, `cream`, `navy` (all clear) | `health`, `small` |
| `healthCase` | a ribbed hard case, lit along its seam, a lit heart on its front | 440 x 340 tall | `cream`, `orange`, `plum`, `teal` | `health`, `large` |
| `armorHelmet` | a round helmet, its visor lit | 274 x 241 tall | `cobalt`, `olive`, `white`, `rust` | `armor`, `small` |
| `armorPlate` | one bowed chest plate, three lit chevrons | 240 x 310 tall | the same | `armor`, `medium` |
| `armorVest` | a padded vest with pouches, standing as if worn, a lit shield on its chest | 312 x 446 tall | the same | `armor`, `large` |
| `ammoBag` | an open shoulder bag of mixed rounds, one cell lit. `ammo` is `any`, `fits` lists every gun | 340 x 325 tall | `olive`, `denim`, `sand`, `plum` | `ammo`, `medium` |
| `powerRing` | a ring for four fingers, a lit burst on it | 204 x 92 tall | `gold`, `silver`, `rose` | `power`, `medium`, `damage` |
| `powerSneaker` | a winged high-top, a lit band in its sole | 318 x 219 tall | `sky`, `sunset`, `mint` | `power`, `medium`, `speed` |
| `powerShades` | wraparound shades, the lens lit | 175 x 70 tall | `violet`, `sunset`, `toxic` | `power`, `medium`, `unseen` |
| `powerMedal` | a shield on a heavy chain, lying on its back, a lit one on it | 225 x 306, 34 tall | `gold`, `silver`, `rose` | `power`, `medium`, `shield` |
| `powerFlame` | a fat flame badge, lying on its back, its tip away from the front, its fire lit; a further point `tip` | 236 x 316, 60 tall | `ember`, `ice`, `toxic`, `candy` | `power`, `medium`, `reach` |

**Made for the realistic characters** (the eleven above are made for the
anime ones). Real things at their real sizes, painted as those
characters' clothes are: a 512 x 512 page drawn blended (sampler linear,
whatever look it is exported in), light going smoothly round what is
round. Their files say `style` `realistic`, as the realistic characters',
rooms' and cars' do. Nothing on them is lit: `glowNodes` is empty and
there is no `glowColour`.

| `thing` | What | Size, mm | Colourways (`colourway`) | `kind`, `size`, `gives` |
|---------|------|----------|--------------------------|-------------------------|
| `medicBag` | a soft zipped medic bag, a cross on its front pocket | 394 x 268 tall | `red`, `olive`, `navy`, `orange` | `health`, `large` |
| `plateCarrier` | front and back plates in a webbed carrier, three magazines in their pouches, standing as if worn | 332 x 440 tall | `coyote`, `ranger`, `black`, `grey` | `armor`, `large` |
| `beltCan` | a steel ammunition can, its lid up, a belt of rounds over its side, cartons in it. `ammo` is `any`, `fits` lists every gun | 382 x 452 tall (the can 287 x 165) | `olive`, `tan`, `grey` | `ammo`, `large` |
| `adrenalineKit` | two injectors, a vial and wipes in an open zipped case | 237 x 181 tall | `black`, `red`, `green` | `power`, `medium`, `speed` |
| `traumaPouch` | a belt pouch, a tourniquet across it, shears at its side | 172 x 176 tall | `coyote`, `green`, `black`, `red` | `health`, `small` |
| `combatHelmet` | a helmet cut high over the ears, a rail each side, its chin strap inside | 231 x 168 tall | `tan`, `green`, `black`, `grey` | `armor`, `small` |
| `ceramicPlate` | one bare armor plate, bowed, labelled, standing | 250 x 305 tall | `black`, `tan`, `green` | `armor`, `medium` |
| `ammoCarton` | an opened carton, rounds in rows, two rolled out. `ammo` is `any`, `fits` lists every gun | 227 x 123 tall | `kraft`, `white`, `green` | `ammo`, `medium` |
| `apRounds` | armor piercing rounds, their tips painted, in an open hard case | 220 x 183 tall | `black`, `green`, `tan` | `power`, `medium`, `damage` |
| `camoRoll` | a camouflage net sewn with leaves, rolled in two straps | 380 x 170 tall | `woodland`, `desert`, `snow`, `city` | `power`, `medium`, `unseen` |
| `ballisticShield` | a bowed shield with a window, a grip and an arm strap behind | 458 x 720 tall | `black`, `olive`, `navy` | `power`, `medium`, `shield` |

Things of other families that make good pickups carry the same `pickup`
block: health `pillBottle`, `bandage`, `injector` (small), `aidPouch`,
`aidKit` (medium); ammunition `pistolMagazine`, `smgMagazine`,
`speedLoader`, `shellHolder`, `energyCell`, `ammoBelt`, `rocket` (small),
`bulletBox`, `roundBox`, `shellBox` (medium), `ammoTin`, `ammoCase`,
`ammoCrate` (large).

| `pickup.` | What |
|-----------|------|
| `kind` | `health`, `armor`, `ammo`, `power` |
| `size` | how much of it it looks like: `small`, `medium`, `large` |
| `gives` | a power-up's power, as it looks (a suggestion): `damage`, `speed`, `unseen`, `shield`, `reach` (bombs and blasts go further) |
| `bodies` | which characters its look is made for, a marker and never a lock: `green` made for them, `yellow` made for the other kind. The realistic eleven `{realistic: "green", anime: "yellow"}`, the eleven above them the other way round, things of other families green for both. A game picks one set by it, or mixes them |
| `middle` | the point it turns about, metres (its box's middle) |
| `footprint`, `height` | how wide and deep it stands, and how tall, metres |
| `glowNodes` | the nodes that are lit (`glow`), or none |
| `faceUpDegrees` | 90 for what lies on its back: floating, turn it this far about +X first and its face is to +Z; 0 for what stands |
| `scaleToSee` | models are real sizes, and small ones are lost on a floor seen from standing height: scaled by this it is at least 38 cm across. Use 1 for real size |
| `effects` | exported effects that suit it, by name: `idle` (a loop round it while it waits), `taken` (a list, played together when it is grabbed) |

**How a game uses it.** Resting: put the item's origin on the floor.
Floating: a parent at the height you like, turned about +Y at your speed;
under it `faceUpDegrees` about +X; under that the item at minus `middle`.
How much it gives, how long a power lasts, whether it floats, turns or
comes back are the game's own. `apps/character_creator/tool/pickup_view_test.dart`
does both from the exported files alone, in the first-person view.

The slime jelly's shell is clear (`shell`, with `inside`); the slime jar
and the machine eye have a glass `shell` in every colourway.

Checked by `packages/item_kit/test/plain_test.dart` (every kind in
every colourway builds on the ground at its real size; the .glb is read
back: game data, `grip`, its pieces, its box; the sidecar's design builds
the same item again; the photograph's picture, rectangle and mesh for
every picture; every item's `suggest`, its monsters among the names
above) and the item_kit flush test (every kind in every
colourway: no coplanar area, at most 0.5 wrong pixels per 10000).

## Items: books, boxes, spike balls and bombs, orbs, mushrooms, desk toys: `<name>.glb` + `<name>.item.json`

The rest of the Item Creator's families (package `item_kit`) export like
keys, coins and gems, with the same shared keys (`units`, `up`,
`forward`, `id`, `family`, `material`, `hold`, `size`, `bounds`, `extra`)
and each named point as `[x, y, z]`, also an empty node of that name.
Sizes are real ones. The values below are those the ready-made items
have; a design can use the Item Creator's other options.

Every item's file has `kind` `item` (its sidecar `item.game`); what sort
it is, is its `family`, and in chests, spike balls, orbs and desk toys its
`itemKind`. (Files exported before 2026-12-26 have that word in `kind`:
export them again.)

**Books** (`family: book`) stand upright, front cover toward +Z. Nodes:
`cover`, `pages`, and when it has them `spine`, `ribbon`, `bands`,
`caps`, `hasp`, `plate`, `strap`, `buckle`, `spiral`. Points: `cover`,
`spine`. The box includes a ribbon hanging out: use `widthMm` for a
shelf.

| Key | What |
|-----|------|
| `type` | `novel`, `paperback`, `tome`, `comic`, `manga`, `magazine`, `notebook`, `picture` |
| `title`, `author` | the words on the cover |
| `pages`, `pageTexts` | how many pages; the words written for them (empty: none) |
| `readsRightToLeft` | true for a manga: it opens from the other side |
| `closure` | `none`, `clasp`, `strap`, `lock` |
| `coverMaterial`, `spineStyle`, `pageEdges`, `corners`, `coverLayout`, `lettering`, `ribbon` | how it is made |
| `obi`, `indexTabs`, `clearCover`, `priceSticker`, `libraryNumber`, `tape` | the extras on it (false or null: none) |
| `heightMm`, `widthMm`, `thicknessMm` | the book itself |

**Boxes** (`family: box`). Nodes: `box`, `inside`, `flaps`, `lid`,
`contents`, `handle` (a stack: `box0`, `box1`...). Points: `front`, `top`.

| Key | What |
|-----|------|
| `type` | `shipping`, `lid`, `mailer`, `flat`, `carry`, `pizza`, `flatpack`, `stack` |
| `state`, `open`, `taped` | `taped`, `closed`, `half`, `open`, as exported; the last two true or false |
| `container`, `contents` | true; `empty`, `peanuts`, `items` |
| `surfaceTop` | how high its flat top is, for standing things on (metres; null: no flat top) |
| `boxes` | how many are in it |
| `label`, `handlingIcons`, `marker`, `wear` | what is on it; `marker` is a word or null; 0..1 |
| `widthMm`, `heightMm`, `depthMm` | the box, flaps not counted |

**Spike balls and bombs** (`family: spikeball`). Nodes: `ball`,
`spikes`, `fitting`. Points: `top`, `bottom`, `middle`, and by its
fitting `fuseTip`, `pinRing`, `chainEnd`, `grip`, `haftEnd`.

| Key | What |
|-----|------|
| `itemKind` | `toy`, `sensory`, `bomb`, `grenade`, `mine`, `mace` |
| `use` | `toy`, `bomb`, `grenade`, `mine`, `mace` |
| `throwable`, `explosive`, `contactFuse`, `lit`, `bounces`, `sharp`, `soft` | true or false. `lit`: it has a fuse, burning at `fuseTip` |
| `spikes`, `spikeType` | how many; `cup`, `ribbed`, `peg`, `horn`, `prong` (null: none) |
| `fitting` | `none`, `fuse`, `pin`, `chain`, `handle` |
| `body`, `finish`, `wear` | how it looks; 0..1 |
| `diameterMm`, `sizeMm`, `weightKg` | the ball; the whole of it; a hint |

**Orbs** (`family: orb`): marbles, bouncy balls, XP orbs, crystal balls,
pearls, shots and beads. Nodes, as it has them: `glass`, `body`, `core`,
`vane`, `ribbons`, `coat`, `halo`, `stand`, `jar`, `bowl`, `lid`, `pile`.
Points: `top`, `bottom`, `middle`, and `seat` (on a stand) or `opening`
(a jar's or bowl's mouth).

| Key | What |
|-----|------|
| `itemKind` | `marble`, `shooter`, `bouncy`, `xp`, `gem`, `crystal`, `eye`, `pearl`, `shot`, `bead` |
| `use` | `marble`, `toy`, `xp`, `gem`, `decor`, `eye`, `treasure`, `projectile`, `bead` |
| `throwable`, `rolls`, `bounces` | true or false |
| `glow`, `glowColor` | whether it glows, and its colour (`#rrggbb` or null) |
| `transparent`, `clarity` | see-through or not; `clear`, `light`, `milky`, `opaque` |
| `stand`, `holder`, `count` | `none`, `ring`, `claw`, `cup`; `none`, `jar`, `bowl`; how many |
| `shape`, `pattern`, `sparkle`, `finish` | how it looks |
| `diameterMm`, `sizeMm`, `weightG` | one orb; the whole of it; a hint |

**Mushrooms** (`family: mushroom`) stand on Y = 0. Nodes, as it has them:
`cap`, `gills`, `ring`, `veil`, `drips`, `drops`, `eyes`. Points: `top`,
`bottom`. (One that walks and fights is a monster: Monsters.)

| Key | What |
|-----|------|
| `form` | `convex`, `cone`, `wavy`, `umbrella`, `bell`, `flat`, `morel`, `funnel`, `shelf`, `cup`, `puffball`, `coral`, `shaggy`, `jelly`, `earthstar`, `fingers` |
| `count`, `eyes` | how many mushrooms in the group; how many eyes |
| `glow`, `glowColor` | whether it glows, and its colour (`#rrggbb` or null) |
| `underside`, `stem`, `ring`, `pattern`, `drips`, `veil` | how it looks |
| `heightMm`, `capMm` | the group's height; the first cap's width |

**Desk toys** (`family: desk`): `itemKind` `rayGun`, `use` `decor`,
`usable` false, `restsOn` `side` (it lies on its side), `colourway`,
`lengthMm`. Nodes: `rayGun`, `glass`. Points: `top`, `bottom`, `middle`.

## Items: books: `<name>.glb` + `<name>.item.json`

Files and shared keys as keys, coins and gems. `pageTexts` is what is
written on the pages, one text each in reading order (empty: a blank
book); it is not drawn on the closed book, so a game shows it itself.
`pages` is only how many sheets thick it looks. `readsRightToLeft`: which
way the pages turn. Also `type`, `title`, `author`, `coverMaterial`,
`coverLayout`, `lettering`, `spineStyle`, `pageEdges`, `corners`,
`closure`, `ribbon`, `obi`, `indexTabs`, `clearCover`, `priceSticker`,
`libraryNumber`, `tape`, `heightMm`, `widthMm`, `thicknessMm`; points
`cover` and `spine`.

## Every option of a monster, a vehicle and an item is in its files

Every option of these three creators changes what the .glb draws, or (a
few items) a field named above. Checked over every page's own rows by
`apps/character_creator/test/every_option_monster_test.dart` (every
kind), `every_option_vehicle_test.dart` (every chassis and body) and
`every_option_item_test.dart` (every family); a new option that does not
reach the file fails there.

## Equipment: `<name>.glb` + `<name> - <slot> - <item>.glb`

"Export with separate equipment" (Save page) writes the character without
what it wears that moves with one joint, and each of those things as a
.glb of its own, so a game can take them off and put them (or others)
back on: an equip screen. With a controller they go into
`Documents/Character Creator/<name> equipment/`; with a mouse the save
dialog asks for the character's file and the rest go beside it.
character_kit's `exportFacetWithEquipment` (one item:
`exportEquipmentGlb(model, slot)`).

What comes off (character_kit's `equipmentSlots`), and what stays:

| Slot | Items | Goes on |
|------|-------|---------|
| `head` | hats, caps, beanies, crowns, bands, bows, horns, hair clips (and helmets to come) | `head_top` |
| `face` | glasses, shades, face masks | `face` |
| `ears` | earrings, studs, cuffs (dangling ones hang as at rest) | `ear_L` and `ear_R` (one piece each) |
| `back` | bags and backpacks (they lean on the spine and chest or hips; made rigid on the one they follow most: `rigidFrom` lists what they leaned on) | `back`, or `waist` for a bum bag |
| `wrists` | bracelets, watches, cuffs | `forearm_L` / `forearm_R` |
| `hands` | rings | `hand_L` / `hand_R` |
| stays in the character | clothes, shoes and socks (they bend), neck chains and chokers (they lie over the chest and neck as it bends), belts and wallet chains (hips and spine), jewels on locs, box braids and twists (painted on the hair) | |

The character `<name>.glb` is the plain character export without those
items (every other mesh exactly as in the plain export). Its extras add
`equipment`: `removed` (each item's `slot`, `part`, `label`, `attach`)
and, if a hat or band that presses the hair came off, `hairFree`. The
hair mesh `mesh_hair` stays as the Creator built it under the hat
(pressed down inside it, so the hat goes back on over it cleanly); the
extra mesh `mesh_hairFree` is the hair as it is with no hat on. A game
shows `mesh_hairFree` while no hat is on and hides it while one is.

Each item's .glb:

| What | Value |
|------|-------|
| Units / up | metres, +Y up |
| Nodes | a root named after the item (its label), holding one mesh node per piece, `piece_<attach>`, with `extras: {attach: <node>}` (two for a pair: earrings, a bracelet on each wrist) |
| Frame | each piece's mesh is in the frame of its attach node in the bind pose: parent `piece_<attach>` to the character's node of that name with no transform of its own and it sits where the Creator draws it, following every move. An item of one piece can be put on whole (its root at the node) |
| Size | made on this character, scale 1 (`sizedFor`); for another character rebuild it from `design` |
| Materials | unlit (`KHR_materials_unlit`), `equipment`: the part of the character's page the item uses (whole texels), the baked light in `COLOR_0` (linear, 16 bits); a see-through slot's tinted parts as a blended `clear_<slot>` material, over the page where the Creator shows its picture through the tint (not lenses), with the Creator's look in `extras.clear` (see See-through parts) |

File extras: `equipment` (its label), `kind` (`equipment`), `look`, `slot`, `part` (its part id),
`attach` (its nodes), `units`, `up`, `forward`, `frame`, `sizedFor`,
`triangles`, `vertices`, `textureSize` (the page's longer side, px),
`textureSizes` (`equipment: [w, h]`), `textureFilter`,
`vertexColors`, `size`, `bounds` (see Size), and:

- `hair` (head items): what the Creator did to the hair under it:
  `pressedUnderHat` (everything above its edge pressed down inside it;
  `hatLine`: `y`, `tilt`, `pad` in head heights above the chin),
  `pressedUnder` (a band: hair that would come through tucked under it)
  or `asIs`.
- `rigidFrom`: the joints it leaned on when it is put on fewer (a bag).
- `movers`: its moving parts (a propeller, dangling earrings): each a
  node of its own, `mover_<name>`, under the `piece_<attach>` it goes
  with, at its pivot, holding its mesh in its own frame, with the same
  extras as a character's (Moving parts above). A spinning or bobbing
  part has a looping animation named after its node, one turn or bob at
  its own `rate`, to play while it is worn; a springing or hanging one is
  a one-joint chain in the file's `swayChains`. (`clips` gives the loops'
  extras by name.)
- `clear`: its see-through tint, if any.
- `design`: `slot`, `part`, `clear` and `character` (the whole character
  design): the item is that character wearing `part` in `slot`, so it
  can be rebuilt.

`packages/character_kit/test/equipment_export_test.dart` checks a hat,
glasses, a backpack, earrings, bracelets and rings on Juno, Kei and Bo:
put back on their nodes they land within 2 mm of where the character's
own .glb draws them, at rest and in a pose, and the character without
them has exactly their triangles fewer.

### Armour

There is no armour yet. An armour piece is an accessory part
(`AccessoryPart`) whose facets each follow one joint, in a slot of
`equipmentSlots`; it comes off by the joint it follows
(`equipmentNode`): a helmet (the head) on `head_top`, shoulder pads (the
upper arms) on `shoulder_L` / `shoulder_R`, bracers and gauntlets (the
fore arms) on `forearm_L` / `forearm_R`, gloves (the hands) on `hand_L`
/ `hand_R`, a breastplate or back plate (the chest) on `back`, a tasset
(the hips) on `waist`. A slot of its own for armour (shoulders, arms)
goes into `PartSlot.accessories` and `equipmentSlots`; nothing else
changes.

## Weapon / shield: `<name>.glb`

A sword (or club) or a shield on its own, so a game can swap gear:
character_kit's `exportGearGlb(WeaponDesign)`.

| What | Value |
|------|-------|
| Units / up | metres, +Y up |
| Frame | the frame of the attach node it goes on: a sword's blade along **+Z**, edges up (+Y) and down (-Y); a shield's face looking out along **+X**, its top +Y |
| Size | made for Juno; another character carries it scaled by the attach node's `gearScale` (a sword by its hand width, `weaponScale`: hand width / 0.105 m, 0.7-1.2; a shield by its fore arm, `shieldScale`) |
| Nodes | a root named after it, holding one mesh node (`mesh_weapon` or `mesh_shield`; a gun also one for each part that moves: "Gun" below) and one empty node at the origin: `grip` for a sword (the middle of the fist that holds it; `extras: {attach: 'grip_R'}`: it goes on a character's `grip_R`) or `strap` for a shield (where its back lies on the fore arm; `extras: {attach: 'shield_L'}`) |
| Materials | unlit (`KHR_materials_unlit`), one PNG page (512 px, filtered as the look says: nearest up to 720, linear for 1080 and Clean), the baked light in `COLOR_0` (linear, 16 bits); see-through glass and plastic as blended `clear_<kind>` materials on the same page |

The name (root node, scene, extras `gear`) is the gear's label with a
word the colourway and the type share said once (`Steel pen`, not
"Steel steel pen"): character_kit's `gearName`.

File extras: `gear` (its name), `kind` (`weapon`), `type` (the design's
type id), `weaponKind` (`sword`, `shield`, `vape`, `stick`, `brush`: a paintbrush,
below, or `gun`: below), `carry`
(`rightHand` or `leftForearm`), `look`, `units`, `up`, `forward`, `holdNode`
(`grip` or `strap`), `sizedFor`, `triangles`, `vertices`, `textureSize`,
`textureSizes` (`gear: [512, 512]`), `textureFilter`, `vertexColors`, `size`, `bounds` (see Size), and `design` (the whole weapon design: it can be rebuilt from the
.glb alone).

A race flag (`type: raceFlag`, held like a sword: `weaponKind: sword`,
its pole along `+Z` from the `grip` node) also has `flag`:
`{poleLength, clothHoist, clothFly, checks: [along the fly, down the
hoist], fly, poleAlong: '+Z', clothFalls: '-Y'}` (metres, the cloth's
size laid flat; `fly`: 0 hanging limp down the pole, 1 flying out flat).
The cloth is modelled as it hangs (one fixed shape for the chosen
`fly`), both sides drawn, each check its own faces in the colourway's
two cloth colours. A game that wants the cloth to move picks how:
export the flag at several `fly` values and switch between them as it
is waved, or hide nothing and wave the whole flag by the arm, or put
its own cloth on the pole using `clothHoist`, `clothFly` and `checks`.
Checked by `packages/character_kit/test/race_flag_test.dart`.

Every colour zone of a weapon can have a colour of its own, all different:
its picture has room for 22, more than any weapon has zones. The picture
stays 512 x 512, and nothing moves on it with 8 own colours or fewer.
Checked by `packages/character_kit/test/weapon_zones_test.dart`.

## Every option of a character and a weapon is in its files

Every option of the Character Creator and the Weapon Creator changes what
the exported files hold: meshes, pictures, materials, joints or clips, not
just the saved design. What a character carries is in its own files beside
it in a game pack (`<name> - carried <slot>.glb`). Moods, mouth shapes and
blinks are pictures listed in the extras' `faces`. Every move and pose is
in the "all moves" export. Checked over every page's own rows by
`apps/character_creator/test/every_option_character_test.dart` and
`every_option_weapon_test.dart`; a new option that does not reach the file
fails there. The few that change nothing, on the stage or in the file, are
listed there with the reason (vent holes on the light saber and glass dome
vapes; a part set to the material it is made of).

## Gun: `<name>.glb`, `extras.gun`

A gun is a weapon of `weaponKind` **`gun`** (Weapon Creator, type "Guns";
`packages/character_kit/lib/src/facet/weapons_gun.dart`), exported as any
weapon is ("Weapon / shield" above): the root goes on `grip_R` and is
scaled by that node's `gearScale`. The hand that holds it is `trigger`
("Hands"); show it on that side. Five type ids: `pistol`, `revolver`,
`smallMachineGun`, `pumpShotgun`, `sciFiRifle`, 140 to 330 triangles each,
on one 512 px picture.

**Which way it points.** The origin is the middle of the fist and +Z runs
up the grip, as for a sword, so the barrel does not lie on an axis:
`extras.gun.aim` is the way it shoots, a unit vector in the file's own
axes (about `[0, -0.94, 0.34]`). To aim it, turn the hand until `aim` is on
the target. Its right side is -X.

More nodes under the root:

| Node | Where | `extras` |
|------|-------|----------|
| `muzzle` | the end of the barrel: where shots, flashes and tracers start | `role: "muzzle"`, `along` (the same as `aim`) |
| `eject` | (a gun that throws empty shells) where they come out, on its right side | `role: "eject"`, `along: [-1, 0, 0]` |
| `grip_second` | (a pump, a flared barrel, a front handle, or a long gun: under its nose or a barrel long enough) where the other hand holds it | `attach: "grip_L"`, `role: "secondHand"` |
| `trigger`, `hammer`, `slide`, `bolt`, `pump`, `cylinder`, `barrels`, `magazine`, `rocket`, `tipping` | each part that moves, a mesh of its own; the node stands at the point it moves about | `role: "movingPart"` and how it moves, below |

`extras.gun`:

| Key | What |
|-----|------|
| `aim` | which way it shoots |
| `hand` | the hand shape that holds it (`trigger`) |
| `secondHand` | whether there is a `grip_second` |
| `bodies` | which bodies it is made for, a marker and never a lock: `{realistic: "green", anime: "red"}` ("Fit markers: Gear") |
| `parts` | the parts that move, by node name: `{move: "turn", axis, degrees}` (about the node's own point, to the right about `axis`, as glTF's rotations are) or `{move: "slide", axis, metres}`. It goes that far and back; with `round: true` (a revolver's cylinder, spinning barrels) it goes on by that much each shot and never back. `magazine`: that far out to take it off (hide it then); a side drum, a belt's box and a sliding bar come off to the gun's left |
| `effects` | effects of the library (`vfx_kit`, "Effects") that suit this barrel: `muzzle`, `tracer` and `shells`, each a list of names, the best first. The game picks. No `shells` key: it throws none, and there is no `eject` node |
| `shot` | one shot from start to end, to be played as it stands: below |

**It works as it is put together.** The parts a gun is built of decide
which nodes there are, so read `parts`, not the type id. A pistol's barrel
runs inside its `slide`; with a bigger barrel the slide is a short one and
the barrel stands still on the frame ahead of it. Rounds from the side
(side drum, belt from a box, sliding bar, jar of energy balls) go into a chamber that stays
still. A revolver has its `cylinder` only with no magazine or a belt:
another magazine takes its place. A long gun or hull that throws empty
cases and has no pump has a `bolt`, its knob on the left side.

A **rocket tube** (`shot.ammo` `rocket`) has its rocket as a node of its
own, `rocket`. `shot.leaves` names it: hide it when the shot goes off (send
`tracer.fly` or a copy of the node on from `muzzle`), and show it again when
it is loaded. The clips' `gun.things` say when it is seen: until the shot in
`gunFire`, not at all in `gunEmpty`, and from the belt to the tube's mouth
in `gunReloadShell`, played once. Four rockets in a box are the
same, all four in the one node: `shot.pellets` is 4 and `tracer.shot` is
`rocket_salvo`. The hits are `blast_medium`; how far it
flies and what the blast does are the game's.

**Two barrels side by side** fire a `shell` each and then are loaded: the part
`tipping` (the barrels with their front sight) turns down 40 degrees and
stays down through `gunReloadShell`. That is played once, not once a round:
`reload.rounds` is 2, and `gun.things` has the `shell` twice, one for each
barrel. `casesOut` in `gunReloadStart` has the two hulls to let fall.

A **vape cartridge** (`magazine`, its glass a `BLEND` material as a vape's
is), a **jar of energy balls** (`hopper`, glass too), a glowing cell, **coils**, **glowing prongs** or a flared barrel make
it an energy gun: `shot.ammo` is `cell`, it throws no cases, and its
flashes, tracers and rounds are the sci-fi ones.

A **silencer**'s flash is only `gun_mist`, and a **popgun**'s. A **fan of
four** and **four together** go off all at once (`pellets` 4, each barrel
one; `muzzle` is the middle of them). A gun fed by a **belt** goes on while
the trigger is held (not a revolver, a pump or an energy gun). **Spinning barrels** fire for as
long as the trigger is held (not on a revolver or an energy gun)
and turn on by one each shot; `muzzle` is at the top barrel.

**`extras.gun.shot`.** Worked out from the parts the gun is built of, so a
mix of parts has its own. Times are seconds from the moment it goes off
(negative: before it); directions are in the gun's own axes. All of it is a
start: how often it fires, how far it kicks and what it does are the game's.

| Key | What |
|-----|------|
| `leaves` | (a rocket tube) the node that goes with the shot: gone until it is loaded again |
| `ammo`, `round` | what it fires: the `ammo` kind of the Item Creator's ammunition ("Ammunition"), and the id of one round (`pistolRound`, `shell`, `energyCell` ...). Everything with this `ammo` is for it |
| `every`, `auto`, `pellets` | the least seconds between two shots; whether it goes on while the trigger is held; how many leave it at once |
| `flash` | `pick`: flashes to choose from, another each shot (turn every second one over too); `behind`: the one for a first-person view (drawn behind the gun, see "First person"); `light`: the glow on the ground; `scale`: how big to draw them beside their `billboardMetres` |
| `smoke` | `shot` (a puff at each shot), `hot` (a loop, off a barrel that has fired a lot), `ring`, `silenced` (in place of the flash). Not on an energy gun |
| `tracer` | `shot`: its flight as one picture, muzzle to target; `fly`: a loop for a game that moves the round itself; `thickness`: how much of its height to draw it at (its length stays), so a bullet's streak is no thicker than the barrel |
| `hits` | the hit for what was struck: `metal`, `earth`, `flesh`, `shield`, or `miss` |
| `special` | `electric`, `fire` and `poison` rounds: each a `flash`, `shot`, `fly` and `hit` to use in place of the plain ones (at their own size). Any gun can fire them |
| `parts` | for each part that moves in a shot, `[time, how far]` pairs, 0 at rest to 1 all of its move in `parts` above, straight lines between. A `round` part (the cylinder) keeps what it has turned. An `auto` gun's trigger is held for as long as it fires |
| `casing` | the empty case: `item` (its model, an Item Creator id), `when`: `shot` (`at` seconds after it, from `eject`) or `reload` (a revolver keeps its cases until it is opened), `velocity` in metres a second, `turnsPerSecond`, `gravity`, `bounce` (the speed it keeps) and `bounces`. No `casing`: it throws none. Use this **or** the `shells` effect, not both |
| `recoil` | the muzzle climbs `climbDegrees` and the gun comes back `backMetres`, by `up` seconds; over by `settle` |

`apps/character_creator/tool/gun_fire_gif_test.dart` plays every gun from
its file alone this way: a plain example of reading it.

The parts at rest are where the Creator draws them; a game that moves
nothing gets the whole gun. A character holding a gun brings the moves to
hold, fire and reload it ("Gun moves", below). `extras.gun.reload` says
how it is loaded: `kind` (`magazine`, `cylinder` or `shells`), `node` (its
own part that comes off or swings out), `item` and `spent` (the Item
Creator models that go in and drop out, where it takes one) and `rack` (the
part drawn back to load the first round).

Checked by `packages/character_kit/test/gun_export_test.dart` (every file
read back: the points, the parts and how they move, the same triangles as
the Creator shows) and `apps/character_creator/test/gun_effects_test.dart`
(every effect, round and case named is there, for every mix of parts; the
icon and the hand).

### Gun moves

A character exported **with a gun in the right hand** carries these clips
in the same `.glb` as its others
(`apps/character_creator/lib/src/moves/moves_gun.dart`, group `gun`, scene
`battle`). A character without a gun has none of them. The guns are
made for the realistic bodies. An anime character given one gets it and
its clips all the same, with a red fit marker, `fitMarkers.gear` ("Fit
markers: Gear").

| Clip | Seconds | What |
|------|---------|------|
| `gunReady` | 2.4, loop | standing with it, not aiming: a short gun low before the hips, a long one across the chest, muzzle up |
| `gunAim` | 2.4, loop | aiming straight ahead: a short gun out before the eyes in both hands, a long one with a stock at the shoulder by the cheek, a long one without a stock level before the chest |
| `gunFire` | 0.8 | one shot, the kick and back to the aim; the left hand works a pump |
| `gunFireHold` | 0.4, loop | four shots, 0.1 s apart (only a gun that goes on while the trigger is held) |
| `gunEmpty` | 1.1 | the trigger pulled on an empty gun: a click, a look at the gun, back to the aim |
| `gunHit` | 0.9 | hit, both hands staying on the gun, from `gunReady` and back to it |
| `gunHitHeavy` | 1.5 | a heavy blow, the same way |
| `gunHurt` | 1.3 | winded, the same way |
| `gunKnockedBack` | 1.8 | knocked back a few steps, the same way |
| `gunReload` | 2.2 | a gun with a magazine or a cell: the old one drops, the left hand brings a new one from the belt and pushes it home, then draws the slide or bolt back (a gun that has one) |
| `gunReloadCylinder` | 2.5 | a revolver: the cylinder swings out, muzzle up and the cases fall, a speed loader goes in and drops away, the cylinder is shut |
| `gunReloadStart` | 0.5 | a gun loaded one round at a time: down from the aim, the left hand under it |
| `gunReloadShell` | 0.76, loop | one round from the belt into the gun: play it once a round |
| `gunReloadEnd` | 0.9 | the pump worked, back to the aim |

A character has the reload its own gun is loaded by (`gunReload`, or
`gunReloadCylinder`, or the last three in that order, the middle one as
often as the game wants rounds in).

**Hit and falling.** With a gun in the hands play the four gun hits in
place of `hit`, `hitHeavy`, `hurt` and `knockedBack` (`clipSet.gun` lists
them under those names); the plain ones are in the file too, the gun in one
hand and the other arm up as with a shield. Falling, dying and getting up
are the clips every character has (`ko`, `dead`, the `fall` group...): the
gun stays in the right hand and lies on the floor ("Falling with something
in the hand"). To drop it instead, take it off `grip_R` when you like.

`gunAim`, `gunFire`, `gunFireHold` and `gunEmpty` all start and end in the
one aim, so they follow each other without a blend; blend from and to
`gunReady`. To aim up, down or aside, turn the `chest` (or the whole
figure) on top of the clip. A game may cut into `gunFire` with the next
shot once the gun's `every` is over.

The clips are made for the very body and gun exported: the right hand
turned so the gun's `aim` is straight ahead and it stands upright, the left
on its `grip_second`, or round the right fist on a gun without one. A broad
figure, or one with a belly, carries a long gun further out and up in
`gunReady`, so both hands stay on it; a very big belly is still marked
`secondHandOff` there. The kick is the gun's own (`shot.recoil`). Another gun put in the hand by the
game: export the character once with each kind (a short one, a long one)
and use the clips that go with it.

Each clip's `hands` are `{L: "fist", R: "trigger"}`: show those hands
("Hands"). Its `extras.gun`:

| Key | What |
|-----|------|
| `tool` | `muzzle`: the node on the gun's own `.glb` (on `grip_R`) the shot leaves from |
| `hands` | 2, or 1 when the left hand or arm carries something of its own |
| `aims` | false for `gunReady`, the hits and the reloads |
| `muzzleAt` | where the muzzle is at the clip's start, metres from the root |
| `shots`, `every` | when each shot goes off; `gunFireHold`'s time between two |
| `parts` | how the gun's own moving parts go in this clip, `[time, 0 to 1]` by node name, as `extras.gun.shot.parts` in the gun's file but in the clip's time: set the gun's nodes by them |
| `things` | a reload's loose pieces (below) |
| `fits`, `why` | a marker, never a lock: `armShort`, `secondHandOff` (a hand is over 2 cm from its place; the moment of a kick is not counted), `aimOff` (over 3 degrees off), `leftHandFull` |

Its `events`, as other clips' (`t` seconds):

| `event` | When | More |
|---------|------|------|
| `shot` | a shot goes off: play the gun's `shot.flash`, `smoke` and `tracer` | `at: "muzzle"` |
| `casing` | the empty case comes out: throw the gun's `shot.casing` | `at: "eject"` |
| `click` | the trigger of an empty gun | |
| `magazineOut` | the old magazine or cell is free: let it fall | `drop` |
| `open`, `casesOut` | a revolver or two barrels opened; the empty cases fall | `drop`, `count`, `from` (the part they fall out of: `cylinder` or `tipping`) |
| `take` | the left hand has the new one at the belt | |
| `magazineIn`, `roundsIn`, `roundIn` | it is home: give the game's rounds here | |
| `loaderOut` | the empty speed loader falls | `drop` |
| `rack`, `shut` | the slide, bolt or pump goes home; the cylinder is shut | |
| `ready` | it can fire again: a game may cut to `gunFire` from here | |

**The loose pieces of a reload.** `extras.gun.things` is a list, each
`{node or item, show, keys}`: `node` is a part of the gun's own `.glb` (its
magazine, its cylinder), `item` an Item Creator model to load and hang on
the gun beside its `grip` node (under the gun, so it takes the same
`gearScale`). Set its place in the **gun's own axes** (the gun file's root)
from `keys`, `[time, x, y, z, qx, qy, qz, qw]` (metres, straight between
keys; one key: it stays there), and show it only within `show`
(`[[from, to]]`). While the left hand carries it the keys go with the hand,
so a game does not hang it on the hand itself. A `node` named in a reload is
back where the gun's file has it when the clip is over. `drop` in a cue names
the piece that falls there (a `node` or an `item`): put a copy where it is
and let the game's own gravity have it, or leave it out.

The left hand opens and closes on its way: the clip's `handChanges`
("Hands").

An anime character's file also lists the clips in **`clipSet.gun`**:
`{ready, aim, fire, fireHold, empty, reload}` (`reload` a list, in the
order they are played); a realistic one's clips are found by
name.

`apps/character_creator/tool/gun_moves_sheet_test.dart` plays them from the
two files alone, with the flash, smoke and cases (`GIF=true`;
`MOVES=gunReload`: only the reloads). Checked by
`apps/character_creator/test/gun_moves_test.dart`: every gun on the
realistic man and woman, read back.

## Paintbrush: `<name>.glb`, `extras.brush`

A paintbrush is a weapon of `weaponKind` **`brush`** (Weapon Creator,
type "Brushes"; `packages/character_kit/lib/src/facet/weapons_brush.dart`).
It is exported as any weapon is ("Weapon / shield" above: the same root,
`mesh_weapon`, `grip` node with `extras.attach: "grip_R"`, materials and
file extras), held in the right fist like a sword: the handle runs along
**+Z** through the fist (the origin), the bristles' tip at +Z; a flat
head is wide along Y and thin along X. `carry` is `rightHand`.

A brush with a face (googly, sleepy or button eyes) has it modelled on the
ferrule in the .glb, each eye a whole disc whose sides end on the
ferrule's skin. The Creator works out a drawing order for its own
previews of such a brush (Classic renderer, and any clear ferrule; about
0.2-0.3 s on a solid ferrule, 0.4-0.6 s on a clear one, in the
background). That order is not in the .glb and the export does not run
it: a game with a depth buffer needs nothing for a solid ferrule, and
draws the clear one (its `clear_<kind>` material) after the solid parts,
as with any see-through material.

Ten type ids (`type`): `flatBrush`, `inkBrush`, `giantBrush`,
`glassQuill`, `fanBrush`, `houseBrush`, `striperBrush`, `combBrush`,
`decoBrush`, `mopStaff`.

A brush's .glb has two more empty nodes under its root:

| Node | Where | `extras` |
|------|-------|----------|
| `paint_tip` | the bristles' tip: **where it paints from** | `role: "paintTip"`, `along: "+Z"`, `width` (the head's width, metres), `thickness` |
| `grip_second` | (a staff brush only) on the handle above the fist: where the other hand holds it | `attach: "grip_L"`, `role: "secondHand"` |

and its file extras have **`brush`**: what it paints with.

| Key | Value |
|-----|-------|
| `sizeClass` | `dagger` (a hand brush: under 0.45 m end to tip), `sword` (under 1.05 m) or `staff` (longer: two hands). **This picks which moves a character gets** (below) |
| `moveSet` | `sword`, or `sword (two-handed)` for a staff |
| `length` | from the handle's end to the bristles' tip (metres, for Juno) |
| `tip`, `root` | the bristles' tip and the middle of their root, from the grip (`[x, y, z]`) |
| `headWidth`, `headThickness`, `headLength` | the bristles at their widest (Y), thickest (X) and their length. A stroke is `headWidth` wide with the brush's flat to the wall, `headThickness` on its edge |
| `gripRadius`, `handleEnd` | the handle's radius in the fist; where its end is (z, below the grip) |
| `secondGrip` | (staff only) z of `grip_second` |
| `paint` | `load` (`none`, `dipped`, `twoTone`, `rainbow`), `colours` (`#rrggbb` list; empty when clean), `ramp` (`none`, `solid`, `twoTone`, `rainbow`: how to colour its marks) and `amount` (how far up the bristles the paint goes) |
| `stroke` | the kind of stroke its head leaves: `line`, `calligraphy`, `band`, `slant`, `oval`, `ribbon`, `fan`, `comb`, `wash` or `wide` |
| `strokeWidth` | the same as `headWidth` |
| `marks` | the paint marks that suit this head, by kind: `{"stroke": […], "dab": […], "splatter": […], "drip": […]}`: ids of marks in `paint_marks/` (below) |

Sizes are for Juno; on another character the brush is scaled by the
attach node's `gearScale`, as a sword is, and every length above with
it.

### Ready-made characters with guns

Six whole characters, each with its own gun, for enemies that shoot back
(or anyone else): Corner lookout, Drum gunner, Door kicker, Rooftop sniper,
Belt gunner, Energy gunner. In the Character Creator (non-anime): Save page,
**Ready-made characters**. They are ordinary designs of that creator
(`apps/character_creator/lib/src/realistic/shooters.dart`), so everything
in this file about a realistic character is true of them: exported, each
gives its `.glb` with the gun moves, hits and falls, the gun's own `.glb`
and the first-person file.
How they fight (health, aim, when they shoot) is the game's. Test:
`test/shooters_test.dart`; pictures: `tool/gun_moves_sheet_test.dart`
with `LINEUP=true` (the six) or `HITS=true` (hit and falling).

### First person

A realistic character exported **with a gun in the right hand** gets one
more file beside its own, `<name> - first person.glb`: what a game seen
through its eyes draws (`lib/src/first_person.dart`; other tools:
`realisticFirstPersonJob` in `exports_api.dart`). About 1 MB.

- **The arms are the character's own**: its skin, sleeves, gloves and
  bracelets, both hands with their shapes, on the same skeleton (same
  joint names, `grip_R`, `grip_L`). No head, body or legs. Put the gun's
  own file (`<name> - carried rightHand.glb`) on `grip_R` at its
  `gearScale`, as on the whole character.
- **The camera** is the node `eye`, between the eyes: a glTF camera
  looking the way the character faces. It never moves in any clip. Put the
  game's camera there, or hang the file on the game's camera with `eye` on
  it. `extras.eye` = `{node, at, fovDegrees, near}`. The clips are posed
  for 60 degrees up and down; a game may use another.
- `extras.kind` is `firstPerson`; `extras.design` is the whole character.

The clips (group `firstPerson`) are listed by what they are for in
`extras.clipSet.firstPerson`:

| Key | Clip | What |
|-----|------|------|
| `idle` | `fpIdle` | loop; the gun low on the right |
| `aim` | `fpAim` | loop; the sights in the middle of the view |
| `fire`, `aimFire` | `fpFire`, `fpAimFire` | one shot from either, and back to it |
| `fireHold`, `aimFireHold` | `fpFireHold`, `fpAimFireHold` | loops; only a gun that goes on while the trigger is held |
| `empty` | `fpEmpty` | a click, a look at the gun |
| `reload` | a list, played in order | `[fpReload]`, `[fpReloadCylinder]`, or `[fpReloadStart, fpReloadShell, fpReloadEnd]` (the middle one once a round) |

| `throw` | `fpThrow` | once, the gun away: a `grenade` up before the eye, the pin out at `pinOut`, thrown at `release` |
| `place` | `fpPlace` | once, the gun away: a `mine` brought up in both hands, let go ahead at `release` (it stays where it is then; the ground of the game goes under it, the eye crouched and looking down), its top pressed at `armed` |

`fpThrow` and `fpPlace` start and end with the hands below the view: take
the gun off `grip_R` as they start, put it back as they end (`fpIdle` up
from there). They carry `extras.everyday` (`held`, `cues`) as the
everyday moves do. The others are the gun's:
they last as long as the same moves in "Gun moves" and carry the same
`events`, `hands`, `handChanges` and `extras.gun` (`shots`, `parts`,
`things`...). `fpFire`, `fpEmpty` and the reloads start and end in `fpIdle`,
`fpAimFire` in `fpAim`; blend between the two to raise the gun. Play the
gun's flash seen from behind (`shot.flash`'s `behind`) at `muzzle`, stood in
the world facing the camera and depth-tested like any other thing: the gun
and the hands are nearer the eye than the muzzle, so they must hide the
middle of it. Drawn over the finished picture it looks as if it came out of
the back of the gun. The smoke the same. Turn the
whole file with the camera to look about; walking sway is the game's.

Checked by `test/first_person_test.dart`.

### Paintbrush moves

A character exported **with a brush in its right hand** carries the
brush moves for that brush's size, in the same `.glb` as its other clips
(`apps/character_creator/lib/src/moves/moves_brush.dart`, group `paint`,
scene `battle`). The moves see the brush as a sword in the right fist
(loadout `sword`; no `@<loadout>` variants). A character without a brush
has none of them. Each plays once, from the battle stance and back to
it.

**Clip names by brush size:**

| `sizeClass` | Clip | Seconds | What it paints |
|-------------|------|---------|----------------|
| `dagger` or `sword` (one hand) | `brushStroke` | 1.6 | a stroke across a wall, right to left at eye level, the head's flat to the wall |
| | `brushStrokeDown` | 1.5 | a stroke down a wall, the fore arm level |
| | `brushDab` | 1.8 | three dabs on a wall |
| | `brushFlick` | 1.3 | the brush drawn back over the shoulder and whipped forward: the paint flies off it (a splatter) |
| `staff` (two hands, the left on `grip_second`) | `brushStaffStroke` | 1.8 | a stroke across a wall, the staff held like a spear |
| | `brushStaffDab` | 1.8 | two thrusts at a wall, a dab each |
| | `brushStaffSwing` | 1.6 | drawn up across the body, then cut down across the front: a long stroke in the air, and a blow |
| | `brushStaffSlam` | 1.7 | stood up high, its head brought down on the ground ahead: a splatter there, and a blow |

The brush is put where each move wants it key by key, on the very
character and with the very brush exported, so the `paint_tip` runs
straight along the wall through a stroke and meets it at a dab, on a kid
as on an adult, with a hand brush as with the longest.

The file's **`clipSet.paint`** (only with a brush carried) lists them, so
a game never hard-codes a name:

```json
"paint": {"tool": "paint_tip", "hands": 1,
          "clips": ["brushStroke", "brushStrokeDown", "brushDab", "brushFlick"],
          "stroke": ["brushStroke", "brushStrokeDown"],
          "dab": ["brushDab"],
          "splatter": ["brushFlick"],
          "attack": []}
```

`hands` is 2 for a staff brush; `stroke`, `dab` and `splatter` are the
clips that leave a mark of that kind; `attack` the clips with a blow
(`brushStaffSwing`, `brushStaffSlam`).

Each clip's **`extras.paint`**:

```json
"paint": {"tool": "paint_tip", "hands": 1, "sizeClass": "sword",
          "poseAt": 0.7, "headWidth": 0.05, "fits": true,
          "marks": [{"kind": "stroke", "surface": "wall",
                     "from": 0.4, "to": 1.0,
                     "start": [x, y, z], "end": [x, y, z],
                     "length": 0.62, "width": 0.05,
                     "across": [x, y, z], "normal": [0, 0, -1],
                     "path": [[0.4, x, y, z], [0.4333, x, y, z], …]}]}
```

- `tool`: `paint_tip`, the node on the brush's own .glb (on the
  character's `grip_R`) the marks are laid from.
- `hands`: 1 or 2; with 2, `secondHand: "grip_second"` (the left fist is
  there, and the clip's `hands.L` is `fist`).
- `sizeClass`: the brush's; `headWidth`: its head's width on this
  character (metres).
- `poseAt`: the moment the pose is at its fullest (for a still);
  `hitAt`: (the two staff attacks) when the blow lands.
- `fits`, `why`: the fit marker, below.
- `marks`: what the clip paints, in order. All points and directions are
  in **the character's own space** (metres; +y up, +z the way it faces),
  read off the figure as the clip was baked: turn them by the
  character's world transform. Every mark has `kind`, `surface` (`wall`:
  upright, before the character; `ground`; `air`: a swing's trail, to be
  laid on whatever the tip crosses), `width`, `across` (the way the head
  is wide) and, on a wall or the ground, `normal` (the surface's own:
  `[0, 0, -1]` a wall facing the character, `[0, 1, 0]` the ground).
  - a **`stroke`**: `from` and `to` (seconds: the tip is on the surface
    between them), `start` and `end` (where the tip is then), `length`,
    `width` (what the head really lays, turned as it is) and `path`: the
    tip at every key from start to end, `[t, x, y, z]`, for laying the
    paint as the tip goes.
  - a **`dab`** or a **`splatter`**: `t` (seconds), `point` (where the
    tip is), `axis` (the way the brush points) and `dir` (a splatter:
    the way its paint flies). A splatter also has **`tipVelocity`**:
    **the speed the tip arrives with** (`[x, y, z]`, metres a second,
    measured over the key before the mark): how hard the paint is
    thrown, and which way, for a game that throws drops itself.

**The three events.** Each clip's `events` list times the same things:

```json
"events": [{"t": 0.4, "event": "paint", "kind": "stroke", "mark": 0, "at": "paint_tip"},
           {"t": 1.0, "event": "paintEnd", "mark": 0}]
```

| `event` | When | Fields |
|---------|------|--------|
| `paint` | a mark starts (a stroke's `from`; a dab's or splatter's `t`) | `kind`, `mark` (its index in `paint.marks`), `at: "paint_tip"` |
| `paintEnd` | a stroke ends (its `to`) | `mark` |
| `hit` | the blow lands (`hitAt`): `brushStaffSwing` 0.7 s, `brushStaffSlam` 0.8 s | |

(These use the key `event`; the vape and energy cues use `effect`.)

**Fit markers.** Nothing is locked: a clip that did not come out right
on this body with this brush says so (`fits: false`) with `why`, a list
of:

| `why` | Meaning |
|-------|---------|
| `noBrush` | what is in the right hand is not a brush |
| `leftHandFull` | a staff move, and the left hand carries something of its own, so it is not on the staff |
| `leftArmCarries` | the character carries a shield or a second sword |
| `armShort` | the right arm could not reach where the move sends the grip (over 2 cm off) |
| `secondHandOff` | the left hand could not reach the second grip (over 2 cm off) |
| `strokeBent` | a stroke on a wall or the ground strays more than 1.5 cm from a straight line |
| `tipOffGround` | a ground mark's tip is more than 4 cm off the ground |

**Not in the pose list.** The portrait poses (`clipSet.poses`,
`glbPoses`) never include a brush move; use a clip's `paint.poseAt` to
stop it for a still.

**In an equip set** the bare body's clips are made the same way: with a
brush in the right hand, its brush moves are there with `clipSet.paint`.

### Paint marks: `paint_marks/` in the game pack

The Creator makes the marks; a game stamps them (on walls, on enemies),
decides how long they stay and how they fade. A game pack that holds a
paintbrush (on its own, or carried by a character) gets them once, in
`<pack>/paint_marks/`, and **`pack.json` has `paintMarks`**:
`{"file": "paint_marks/paint_marks.json", "bytes": …, "files": {<path>:
<bytes>, …}}` (every file of the folder). Outside a pack:
character_kit's `exportPaintMarks()` returns the same files by name.

| File | What |
|------|------|
| `paint_marks.json` | `kind: "paint_marks"`, `version` 1, `how` (the rules below, in words), `ramps`, `baked`, `heads`, `marks` |
| `<id>.png` | a mark's **mask**: rgb = the paint's own light and dark (multiply a colour by it), alpha = paint or none (on or off: use an alpha test, `alphaCutoff` 0.5) |
| `<id>_map.png` | a mark's **map**: red = where across the stroke (which bristle), green = how far along it, blue = how thick the paint lies; the mask's alpha |
| `ramp_rainbow.png`, `ramp_gold.png` | colour ramps, 64 x 4 |
| `<id>_rainbow.png`, `<id>_gold.png` | every mark ready-coloured in those two, for a game that does not tint (`baked`) |

The marks (`id`): strokes `line`, `band`, `bandDry`, `bandTorn`, `wide`,
`impasto`, `fan`, `comb`, `calligraphy`, `bandDouble`, `swoosh`, `wave`,
`cross`, `circle`; dabs `dab`, `fanDab`, `dot`; splatters `splat`,
`blot`, `bloom`, `flick`, `specks`; drips `dripThin`, `dripBand`,
`dripSplat`.

Each entry of `marks`: `id`, `label`, `kind` (`stroke`, `dab`,
`splatter`, `drip`), `mask`, `map` (file names), `size` (pixels),
`start` and `end` (u, v; 0 to 1, v down: the brush moves from `start` to
`end`; a splatter's are its middle; a drip's `start` is where it hangs
from), `content` (the painted part: u0, v0, u1, v1), `breadth`,
`advance`, `tiles`, `alphaCutoff`; a splatter also `spread`
(`coneDegrees`, `count` [least, most], `scale` [of the head's width],
`distance` [in head widths], `directional`: the picture points along +u,
turn it to the swing); a drip also `gravity` (`down: [0, 1]`, `anchor`,
`stretch` [1, 4] and `runs`: each run's `u`, `v0`, `v1`, `width`, the
part of the picture a game can draw longer as the paint runs).

How a game uses them:

1. **Which mark.** Read the brush's `extras.brush.marks` (or
   `paint_marks.json`'s `heads[<the brush's stroke>]`): the ids that
   suit its head, by kind. Pick any of them for a clip's mark of that
   kind.
2. **How big.** Scale the picture so that `breadth` of its height is
   the mark's `width` (the brush's head).
3. **Where.** A stroke: lay the picture's `start` on the clip mark's
   `start` and its `end` on the mark's `end` (or along `path`); for a
   longer stroke lay another, `advance` of the way on (`tiles`: these
   read as one long stroke end to start). A dab: at `point`. A
   splatter: at `point`, or thrown along `dir` / `tipVelocity` with
   `spread`. Drips: turn the picture's +v to the world's down.
4. **What colour.** The brush's `paint.ramp`: `solid`: its one colour
   times the mask's rgb. `twoTone`: its two colours side by side, picked
   by the map's red (under 0.5 the first). `rainbow`: `ramp_rainbow.png`
   looked up by the map's red, times the mask's rgb (or use the
   `<id>_rainbow.png` picture as it is). `none`: a clean brush; the game
   decides (its own colour, or no paint).

Tests: `packages/character_kit/test/brush_test.dart`,
`apps/character_creator/test/brush_moves_test.dart`,
`apps/character_creator/test/game_pack_test.dart`. Sheets:
`apps/character_creator/tool/paintbrush_sheet_test.dart`,
`tool/brush_moves_sheet_test.dart`.

## Props: `<name> - prop - <id>.glb`

Things a move holds that only the stage draws (the potion bottle of
`drinkPotion`). They are never part of the character's mesh: each is a
.glb of its own, written beside the character by "Export with separate
equipment" and by "Export 3D model with props" (Save page; with a
controller into `Documents/Character Creator/<name> props/`, with the
`.clips.json` sidecar). The plain exports write no prop files, but their
clips still say which prop they show, so a game can use its own. A
realistic character's export writes them always, beside its `.glb`.
`apps/character_creator/lib/src/held_props.dart` (`heldProps`) lists them;
today: `potion` (`Potion bottle`, type `bottle`, on `grip_R`, held by
`drinkPotion`) and `potionLeft` (`Potion bottle (left hand)`, the same
bottle on `grip_L`, held up by the battle's `useItem`), `monitor`
(`Old monitor`, type `monitor`, on `stack_low` and `stack_high`, two of
them: see "Carrying a stack"; it has its pictures as textures and its size
baked in, so no `gearScale`, `hand` `both`, `attach` a list of the two
nodes), and `phoneHandset` (`Phone handset`, type `handset`, on `grip_R`)
and `phoneHandsetLeft` (on `grip_L`), the Room Creator's slim corded
phone's, held by the moves on the phone (Everyday moves, On the phone).
The rap moves (`rapMic`, `victoryMic`) pose a hand at the
lips but the stage draws no mic, so there is no mic prop yet.

| What | Value |
|------|-------|
| Units / up | metres, +Y up |
| Frame | the frame of the attach node it goes on, baked for this character |
| Nodes | a root named after it (`Potion bottle`), one mesh node per part (`potion liquid`, `potion glass`) and one empty node at the origin: `grip` (the middle of the fist that holds it). The handset's also: `handset` (empty, `extras.takes: handset`: where a phone's own handset node hangs in its place) and in it `cord` (a coiled cord, 1 m along its +Y at `scale.y` 1, `extras.stretch`; as written `scale.y` is 0.001, so nothing shows until a game draws it out) |
| Placing | parent the root to the attach node (`grip_R` or `grip_L`) and scale it by that node's `gearScale`, as a sword: it then sits where the Creator's stage draws it (within a millimetre) and follows every move |
| Materials | unlit (`KHR_materials_unlit`), a flat `baseColorFactor` (linear) per part, no texture. The handset's are lit, with its pictures (`baseColorTexture`, PNGs in the file) |

File extras: `kind` (`prop`), `prop` (its id), `name`, `type`, `attach`
(`grip_R` / `grip_L`), `hand` (`right` / `left`), `character` (whom it was
baked for), `units`, `up` (`+Y`), `forward` (`+Z`, as a sword's: the
frame of the attach node), `size`, `bounds` (see Size), `gearScale` (the one it was baked for), `triangles`,
and `clips`: the clips that show it, each `{clip, show: [tIn, tOut]}`.

In the character's .glb (and its `.clips.json`):

- each clip that shows a prop has `props` in its extras: a list of
  `{prop, attach, hand, show: [tIn, tOut]}`. `show` is when it is in the
  hand, in seconds from the clip's start (a bottle: the whole clip; the
  handset: from when it leaves the phone, until it is back on it).
  `handShape` (`cup`) when the hand round it is not a `fist`. Clips without a prop have
  no `props`.
- `clipSet.props`: per prop id, `label`, `type`, `attach`, `fileSuffix`
  (` - prop - <id>.glb`, after the character's file name) and `clips`
  (the clips of this export that show it).

## Room: `<name>.room.json`

The design (Asset Locker: Presets, kind `room`, with its picture; the
Room Creator's Load screen). `packages/room_kit/samples/` has ten
(four of them bigger spaces: `l_shaped_loft`, `big_hall`, `back_yard`,
`mezzanine`).

| Key | Value |
|-----|-------|
| `kind`, `version` | `room`, 5 (older versions still load: see below); 6 for an outdoor area past 100 m a side (see Worlds) |
| `name` | the room's name |
| `width`, `depth` | the grid's size in cells (indoors 6-80: up to 40 m; outdoors 6-6144: up to 3072 m; past 200, 100 m, see Worlds) |
| `cell` | metres a cell (0.5) |
| `height` | wall height in metres (2.2-30.0) |
| `floor`, `walls`, `ceiling` | finish ids (room_kit's `roomFinishes`; outdoors `walls` is the fence's look) |
| `plan` | only when the floor is not the whole grid: one string a row of cells, back row first, `#` floor and `.` not (an L, a T, a courtyard). The floor is one piece; no two floor cells meet at a corner only |
| `outdoor`, `fence`, `sky` | only outdoors: `outdoor: true`, the fence's height in metres (0: none, else 0.6-2.0), the sky's colour (`#RRGGBB`). No ceiling; doors in the fence are gateways (gaps), no windows |
| `skyFade` | only outdoors, optional: the sky fading from `sky` overhead to `horizon` (`#RRGGBB`) at the horizon, and maybe a `glow` (`#AARRGGBB`, alpha = strength) `glowTurn` degrees round from the area's back (-z, clockwise seen from above) and `glowHeight` degrees over the horizon; `fadeHeight` (degrees): the fade goes by how high one looks, the horizon colour at the horizon to `sky` from that high up (quickest near the horizon: `(1 - angle / fadeHeight)²` of the way to the horizon colour). Without it the sky is one colour |
| `openSky` | `true` only for a walled yard (indoors otherwise): no ceiling, the walls whole to `height` and 0.48 m thick, in their finish inside, on top and outside; it has `sky`, `skyFade` and `time` as an outdoor area does. See A walled yard |
| `openings` | doors and windows: `id`, `kind` (`door`/`window`), `wall` (`back`, `left`, `right`, `front`: the way the wall's inside faces is the opposite: a `back` wall has the room in front of it), `line` (the grid line of the wall: z for back and front, x for the sides; left out for the grid's outer wall on that side: 0 for back and left, `depth` or `width` for front and right), `at` (cells along the wall: +x for back and front, +z for the sides, counted from the grid's edge), `width` (cells), `style`; doors also `open`, `swing` (`in`/`out`), `hinge` (`left`/`right`, seen from inside), `locked: true` when locked; a roll-up shutter `lift` (0 down, 0.5, 1 up). Styles `passage` and `archway` are open doorways (3 cells; 2.4 m square-topped, 2.6 m arched): a bare hole lined by the wall's own finish, nothing in it, no states, never locked. The tall windows (`tallLeaded`, `tallPointed`, `tallRound`, `tallColoured`) also have, when set, `height` and `sill` (metres), `glass` (its pattern) and `tint` (its colours); any window that throws light has `light` (`#RRGGBB`) and `power` (when not 1): see Tall windows and window light. `level: 1` (left out otherwise): it is over the deck along its wall, its heights from the deck's top; its node stands at that height, with it as extras `floor` (metres) |
| `objects` | `id`, `type` (room_kit's `roomObjects`), `x`, `z` (the footprint's first cell, after turning), `turn` (quarter turns anticlockwise from above; 0 faces +z), `on` (the id of what it stands on, or null for the floor), `tags`, `state` (its state's value, one of its type's states; left out when it has none), `flags` (the true/false flags it is drawn by: `on`, `open`, `alt`), `links`, `contents`, `text` (each left out when empty), `level: 1` when it stands on a deck, or hangs on the wall over one (its node is at the deck's top), `colourway` (the id of one of its type's colourways, room_kit's `colourwaysOf`; left out for the type's own look, so older files read as they were), `item` (an Item Creator item: its whole item design JSON, kind `item`, any family; then `type` is `item-<w>x<d>-<cm>`, its footprint in cells and its height in centimetres, worked out from the built item; left out for the catalogue's objects), `car` (a Car Creator car standing as scenery: its whole car design JSON, kind `car`, its `damage` in it; then `type` is `car-<w>x<d>-<cm>`, the cells it is across and long and its height in centimetres, worked out from the built car; see Cars standing in a room) |
| `streets` | only outdoors, when there are some (at most 12): see Streets |
| `landforms` | only outdoors with a terrain, when there are some (at most 16): see Levels and ramps |
| `decks` | only when there are some (at most 24): `id`, `x`, `z`, `width`, `depth` (cells), `height` (its top, metres: 1.0-24.0 in steps of 0.2; indoors 2 m stays clear under the ceiling), `stairs`: each `id`, `kind` (`stairs`/`ramp`), `side` (the deck's edge it leaves from), `at` (cells along that edge, counted like an opening's), `width` (1-8 cells). Stairs and ramps run out from the edge, away from the deck, down to the floor, or onto a lower deck: then `base` is that deck's height (left out for the floor); `solid: true` (left out otherwise): a solid ledge, filled down to the floor (its sides in the walls' finish, its parapet a darker lip of it, its steps in the floor's colour), no columns, nothing under it; on a solid ledge only, `finish` (its sides and lip in this wall finish instead of the walls') and `lip` (its parapet's height, 0-1 m in 0.05 steps; 0: none; left out: the full 1 m); when dressed (each left out otherwise): `columns` (`pier`, `round`, `twisted`, `blocks`), `arches` (`round`, `pointed`, `low`), `rail` (`banister`, `iron`, `open`: nothing) in the parapet's place, `trim` (their colour, `#RRGGBB`). They are nodes `deck_<id>_trim...`, part of the deck; the deck node's extras say `columnStyle`, `arches`, `rail`, and `parapet` is the rail's height (1; 0 for `open`: a game lets a character walk off). `columns` there are still the cells in the way |
| `pits` | only indoors, when there are some (at most 24): holes in the floor, each `id`, `x`, `z`, `width`, `depth` (cells), `deep` (metres down to its floor, 0.5-20 in steps of 0.1), `bottomless` (`true`; left out otherwise), `walls`, `floor` (finish ids; left out: the room's own), `edge` (`border`, `kerb`, `none`), `edgeColour`, `liquid` (`water`, `sewage`; left out: dry), `level` (its surface, metres under the room's floor), `colour` (`#RRGGBB`), `stairs` (as a deck's: `side` is the pit's edge they go down from, running into the pit). Pits that touch open into each other. See Pits and heights |
| `rough` | `true` only for rough rock walls (indoors: a cave): the walls' insides bulge into the room in flat-lit facets (up to 0.7 m, leaning in towards the top), the ceiling hangs down in lumps (2 m and the decks' headroom kept), a solid deck's sides bulge out (up to 0.3 m) and its parapet is uneven stones; doors, windows and placed things keep a true edge round them. The `.glb` carries the shapes; a game walking the room keeps people clear of the rock (room_kit's `roomClearanceOk`) |
| `vaulted` | `true` only for an arched ceiling (indoors, not rough or crumbled): a barrel arch along the room's longer side, from where it springs off the long walls (as low as 2.3 m, the decks' headroom and the long walls' openings allow) to the room's `height` in the middle; the `.glb` extras' `vault` gives `along` (`x` or `z`), `rise` and `springs` (metres; room_kit's `vaultRise`) |
| `wallTrim` | Indoors, only when set: `wall` (`back`, `left`, `right`, `front`) with `wallFinish`, that side's own finish; `band` (a finish), `bandHeight` (0.4-2 m), `rail: false` for none; `skirting` (`board`, `tall`, `stone`), `cornice` (`cove`, `stepped`, `blocks`), `colour` (`#RRGGBB`). In the `.glb` the same map is in the room's extras; the finishes are materials `ledge:<finish>` with their pictures, the band is each wall's node `<wall>_inside_band`, the mouldings `<wall>_trim...`, all children of their wall, so a wall a game hides takes them along |
| `lamps` | Indoors (a walled yard too), only when set: `brightness` (0.1-3) and `reach` (0.3-3), times each lamp's own, and `daylight` (0.1-1; not in a yard, whose light is its sky's), the room's own light (each 1 when left out). In the `.glb` the room's own light is baked into `COLOR_0`; indoor lamps are not baked, so a game can switch them: each lamp's `logic.light` has its `range` and `power` as they are in this room (already multiplied). The room's extras have `lamps` and, with less daylight, `light`: `ambient`, `sun`, `sunDirection`, and `onThings`, whose `multiply` is what to multiply the colours of characters and things a game adds by, so they are as dim as the room |
| `crumbled` | `true` only for a ruin open to the sky (indoors): no ceiling (none in the `.glb`), the walls' tops broken down in 0.25 m courses a half metre at a time (up to 1.4 m, 2.2 m always left), whole at the corners, round every door and window and behind placed things |

Grid: the room's middle is x = z = 0, the floor y = 0, the back wall at
-z, the front at +z; cell (0, 0) is the back left corner.

Tags: `light` (glows while on), `seat` (sit spots), `surface` (things
can stand on it), `container` (a part opens; holds contents), `storage`
(holds contents, nothing opens: a fridge, lockers, a storage box),
`swap` (a second look, flag `alt`; with `alike: true` it is drawn as the
first: nothing to switch), `sound` (plays a clip when used),
`trigger` (a wall switch, floor button, lever or key: used, it works
what it links to), `readable` (a sign, book, poster or note: it has
`text`). Doors (`door`) are openings. Stacking: one level, a small thing
on a surface; at most 60 objects a room up to 576 floor cells (a 12 m
square), one more for every 48 cells (12 m²) over that, 200 at most;
doors and windows 8, one more for every 8 cells of wall over 96, 32 at
most.


### Tall windows and window light

A tall window is `window_<id>` in its wall, as every styled opening: its
surround and bars, and its glass, one sheet seen from both sides, its own
picture (`wg_<pattern>_<tint>_<shape>_<cm wide>_<cm high>`, 40 texels a
metre). The node's extras `window` have `width`, `sill`, `top` as built, and
`shape` (`rect`, `arch`, `pointed`, `round`), `glass` and `tint` (these two
left out, with the glass itself, in one of a room's window looks: `pane`).

A window with `light` in the design (any style, indoors) throws light:

| Node | What |
|------|------|
| `<id>_glow`, `<id>_glow_off` | its glass lit from outside, and dark (hidden): extras `glow: true`, `windowGlass: true`; a plain window's clear glass has none |
| `<id>_cast`, `<id>_cast_2`... | its shape and glass cast in light, one for each thing it falls on: extras `windowLight` (the window's id) and `on` (`floor`, `deck`, `pit` (its floor or the liquid in it), `wall`; one on a wall is that wall's child, so it hides with it). Material `cast:<picture>`: unlit, `alphaMode: BLEND`, `extras.blend: "add"`, double-sided; the light's colour and strength are in `COLOR_0` |

The file's extras `windowLights`: `darkFile` (`.windowsdark.glb`, the same
room with no window lit, written beside this one) and `windows`, each
`opening`, `node`, `glass` (its lit node; none on a plain window), `casts`
(node names), `colour`, `strength`, and `soft`: the soft light round it, a
spot light at `position` going `direction`, `range` metres, `intensity`,
whole within `inner` degrees and gone at `outer`. `soft.baked: true`: it is
already in this file's `COLOR_0`; a game that lights its rooms itself takes
the dark file and sets a light there instead.

To switch a window off in the lit file: hide its `_cast` nodes and `_glow`,
show `_glow_off`. To change its light over a day: multiply the `cast:`
material's colour. The baked soft light stays; the dark file has none.
Checked by `packages/room_kit/test/tall_windows_test.dart`.
### Bigger spaces (version 3)

- **Walls follow the floor.** Each straight run of the floor's edge is
  a wall (a rectangle has four, an L six). The runs go round one way
  (back +x, right +z, front -x, left -z); at an outside corner a run
  reaches on over the corner's square, at an inside corner it stops
  short of it, so walls never overlap. Openings and wall things go on
  any run.
- **Big spaces.** Up to 80 × 80 cells (40 m) indoors, 200 × 200 (100 m; bigger: Worlds)
  outdoors. Floors, ceilings and
  walls are cut in coarser triangles over 12 m (1 m, then 2 m) so a hall
  costs about what a room does; the object budget grows with the floor.
  A frame (1280 × 1080, the exact sort order): a full 12 m room of 40
  objects 22-25 ms; a 40 m hall of 80 objects 23 ms from close up, 1 ms
  seen whole; a 24 m hall of its 52 29 ms close up
  (`packages/room_kit/tool/bigspace_time_test.dart`).
- **Outdoors.** No ceiling; a fence (or none) in place of walls, its
  doors gateways; ground finishes `grass`, `paving`, `asphalt`, the
  fence look `hedge`; a sky colour.
- **Decks (level 1).** A slab 0.2 m thick, its top in the floor's
  finish, columns under its open corners and every 3 m along its open
  edges, a 1 m parapet round its open edges (not along a wall, not where
  stairs come up). Stairs: steps rise at most 0.2 m, 0.25 m deep or a
  little more (`steps = ceil(height / 0.2)`, the flight `ceil(steps /
  2)` cells long). Ramps rise 0.2 m a cell (1 in 2.5). Things stand on a
  deck (`level: 1`) away from the stairs' top row; under a deck only
  where its underside is 2 m up or more, never on stairs or a column.

Reading versions 1 and 2: no `plan` (the whole grid is floor), indoors,
no decks, every object on the floor; the rest as before.

### Rides (the fun park)

The Rides group (`room_kit/lib/src/ride_objects.dart`): hover-karts in
four colourways (`rdKartCream`, `rdKartMint`, `rdKartMustard`,
`rdKartPink`, 3 × 3 cells) with the rink's floor (`rdRinkFloor`, 6 × 6,
lies under things), wall (`rdRinkWall`, 6 × 1) and corner
(`rdRinkCorner`); the kiddie semi (`rdSemi`, 3 × 5) on its guide lane
(`rdLane` 3 × 4 straight, `rdLaneCurve` an 8 × 8 quarter turn); the mini
train's engine (`rdEngine`, 2 × 5) and car (`rdCar`, 2 × 4) on track
(`rdTrack` 2 × 4, `rdTrackCurve` a 6 × 6 quarter turn); the biplane ride
(22 × 22, 5.96 m: `rdBiplanes` with bodies A and B in turn,
`rdBiplanesA` all body A, `rdBiplanesB` all body B; plane `i` always in
colourway `i`: red/black, cream/charcoal, teal/cream, mustard/burgundy,
pink/cyan, lilac/navy) and the carousel (`rdCarousel`, 14 × 14,
4.96 m). Track and lane pieces lie under things like rugs, so the cars
stand on them; tyres stand on the rail top (0.11 m) or lane floor
(0.02 m).

**State.** A ride is `off` or `running` (flags `running`, and `on` when
it has bulbs or lamps: they light while it runs). Pieces have no state.

**The `ride` tag** (`logic.ride`, object space, metres):

| Key | Value |
|-----|-------|
| `kind` | `bumper` (a free car on a rink), `track` (a car that follows pieces), `spin` (turns round its middle), `piece` (track or lane) |
| `speed` | metres a second along its path while running (karts: top speed) |
| `wheelRadius` | its wheels' (spin them by distance: `rpm` below is at `speed`) |
| `sweep` | the radius a game keeps clear round its middle |
| `collide` | a bumper's round collision radius |
| `track`, `gauge` | `rail` (gauge 0.60 m between rails) or `lane` (1.2 m between its banks) |
| `guides` | a track car's front and back guide points `[x, z]`: sample the path there to turn the car (each car on its own) |
| `lights` | a ride's marquee bulbs (below) |
| `path` | a piece's centreline `[[x, y, z], ...]` from one end to the other, `y` the rail top or lane floor. Pieces join end to end: a game chains them by where their ends meet in room space |

Seats (`logic.seat.spots`) carry `part`: the moving part the sitter rides
(`hull`, `horse3`, `plane2`, `platform` for the chariot), its spot given
with every part at rest. A biplane's plane has one spot (body A) or two
(body B, the front cockpit's first), in plane order.

**Moving parts** (`rideParts` on the object, and on each part's node):
`part`, `parent` (the part it hangs on, nested the same way in the
nodes: a carousel's `platform` carries the horses, the biplanes'
`rotor` carries six `arm<i>`, each a `plane<i>` with its `prop<i>` and
its bulbs `bulb<i>_<j>`; a plane's extras also carry `body` (`A` or
`B`), `look` (its colourway: `red`, `cream`, `teal`, `mustard`, `pink`,
`lilac`) and `seats` (1 or 2)),
`pivot` (object space at rest), `axis`, `rpm` (turns a minute while
running), `bob` (metres up and down either way), `rock` (radians either
way about `axis`), `rate` (bobs or rocks a second), `phase` (radians
in). At time `t` seconds a part turns `rpm·2π/60·t + rock·sin(2π·rate·t +
phase)` about `axis` and lifts `bob·sin(2π·rate·t + phase)`; its node's
translation is its pivot less its parent's, plus the lift. At rest
(t = 0) horses stand at alternate heights and arms at their own angles.
The Creator turns running rides this way (`RoomView.animateRides`).

The karts' `leverL` / `leverR` (axis x) are for a game to tilt; the
biplanes' `vane` swings on its own. The planes rise and fall by
themselves (their arms' `rock`); riders do not steer them.

**Marquee bulbs** (`ride.lights`, the biplanes': eight warm bulbs along
each arm's top): `strings` (one an arm), `bulbs` (a string; bulb 0 at
the hub), `circuits` (4: bulb `b` on circuit `b mod 4`), `cycle` (8 s a
pattern), `gap` (0.3 s dark at each pattern's end), `offset` (steps each
string runs behind the one before), `patterns` (`[{name, step}]` in
order), `seed`, and the worn bulbs by part name: `dead` (never light),
`tired` (flicker), `dim` (about 60%, more orange: their colour says so),
`stuck` (lit the whole time it runs). Each bulb is a part
`bulb<string>_<bulb>` on its arm, its extras `string` and `bulb`; its
lit material swaps glow / dim. Off, all dim. Running, at `t` seconds:

- pattern `patterns[floor(t / cycle) mod count]`, step
  `n = floor((t mod cycle) / step)`, all dark once `t mod cycle >=
  cycle - gap`; `m = n - string · offset`;
- `chaseOut` (0.12 s): lit when `(b - m) mod circuits = 0`; `chaseIn`
  (0.12 s): `(b + m) mod circuits = 0`; `alternate` (0.4 s):
  `(b + m) mod 2 = 0`; `fill` (0.09 s): `k = m mod (bulbs + 3)`, lit when
  `k < bulbs` and `b <= k`; `flash` (0.5 s): `n mod 2 = 0`; `twinkle`
  (0.1 s): each bulb on or off at random every 1-3 steps; `armChase`
  (0.3 s): `n mod strings = string`;
- worn bulbs: dead never, stuck always; a tired one has, in each 4 s, a
  1-3 s burst starting 0-2 s in, off in about half its 0.05 s slices,
  and outside bursts catches late on a step in three (dark for its first
  third).

The random parts come from `seed` through room_kit's
`RideLights.on(string, bulb, t)`, the one to call to match the Creator
exactly; `RoomView.animateRides` plays them.

### Arcade cabinets

The Arcade group (`room_kit/lib/src/arcade_objects.dart`): the classic
upright (`acUprightBlank`, 2 × 2 cells, 1.86 m), the sit-down driver
(`acDriver<Colour>Blank`, burgundy or teal, 2 × 4), the enclosed pod
(`acPod<Colour>Blank`, blue or red, 3 × 4), the sit-on motorbike
(`acBike<Colour>Blank`, yellow or blue, 2 × 4), the motion simulator
(`acSimBlank`, 5 × 5, 2.5 m) and queue posts with a rope
(`acStanchions`, 3 × 1). Each cabinet is a light (`off`, `on`,
`broken`): its screen, marquee and lamps glow while `on`, and it plays
`sound: arcade`. While `broken` its screen is dark and cracked: a pane of
cracked dead glass 2 mm over it (slot `ac_<cabinet>_broken`, below),
shown only in that state (Room `.glb`, States: `<id>_state_broken`).

**Art slots.** Every cabinet's artwork is a set of Pixel Forge files in
`room_kit/assets/art`, named `<slot>_<set>.pixelforge.json`. The set
`blank` ships (dark marquee, a dark CRT that glows deep blue when on, a
plain panel, plain sides, empty decals). To add a game's artwork: draw a
file for each slot of the cabinet at the size below, named with the new
set (`ac_up_screen_zap.pixelforge.json`...), run
`dart tool/bake_art.dart`, and add the set's name to `arcadeArtSets` in
`arcade_objects.dart` (every cabinet then gets a `...Zap` version; a slot
without a file falls back to the blank picture).

| Cabinet | Slot | Texels | Metres | How it is laid on |
|---|---|---|---|---|
| Upright | `ac_up_marquee` | 48 × 14 | 0.54 × 0.17 | lit panel, top row up |
| | `ac_up_screen` | 32 × 24 | 0.40 × 0.30 | lit screen |
| | `ac_up_panel` | 48 × 17 | 0.60 × 0.215 | control panel overlay, top row toward the screen |
| | `ac_up_side` | 36 × 76 | the whole side (0.874 × 1.862) | drawn as seen from the side on your left as you face the screen (the cabinet's front at the picture's right); the other side shows it mirrored so it follows the outline |
| Driver | `ac_drv_screen` | 32 × 24 | 0.36 × 0.27 | lit screen |
| | `ac_drv_strip` | 40 × 6 | 0.70 × 0.07 | the canopy's lit strip |
| | `ac_drv_side` | 32 × 29 | 0.40 × 0.36 | cut-out decal on the canopy (clear texels are left out), both sides, unmirrored |
| Pod | `ac_pod_screen` | 32 × 24 | 0.34 × 0.26 | lit screen |
| | `ac_pod_side` | 40 × 28 | 0.70 × 0.50 | cut-out decal on the back half, both sides |
| Motorbike | `ac_bike_screen` | 32 × 24 | 0.40 × 0.30 | lit screen |
| | `ac_bike_marquee` | 48 × 8 | 0.62 × 0.08 | lit strip over the screen |
| | `ac_bike_plate` | 16 × 14 | 0.22 × 0.18 | cut-out number plate on the tail, both sides |
| | `ac_bike_cab` | 20 × 36 | the screen cabinet's side (0.42 × 0.77) | like `ac_up_side` |
| Motion sim | `ac_sim_screen` | 36 × 27 | 0.44 × 0.33 | lit screen |
| Every cabinet | `ac_up_broken`, `ac_drv_broken`, `ac_pod_broken`, `ac_bike_broken` (32 × 24), `ac_sim_broken` (36 × 27) | as its screen | as its screen | the cracked dead screen over it while `broken` (not lit); the blank set's: grey-black glass, a crack web from a knock, the dead tube's line |
| | `ac_sim_side` | 80 × 45 | the tub's side (2.0 × 1.12, y 0.86 to 1.98) | like `ac_up_side`; the blank set carries the silver and red stripe |

The colourways' own pictures (`ac_drv_shell_<colour>`, `ac_pod_shell_<colour>`,
`ac_bike_body_<colour>`, `ac_pod_glass`) are the shells' paint, not art
slots: a new colourway is a line in `driverColourways`,
`podColourways` or `bikeColourways`.

**Seats** (`logic.seat.spots`): the driver's, the pod's and the bike's
(`part: bike`) and the sim's (`part: tub`), one player each.

**Parts a game turns** (nodes `<id>_<part>`, at rest as built):

| Cabinet | Part | Axis | Range (radians either way) | Exported as |
|---|---|---|---|---|
| Driver | `wheel` (steering wheel) | its column, toward the driver | 2.36 | `axis`, `openAngle` on the node |
| Motorbike | `bike` (leans on its pivot, under its belly) | z | 0.26 | `axis`, `openAngle` |
| | `bars` (handlebars, on `bike`) | y | 0.45 | `parent`, `pivot`, `axis`, `range` |
| Motion sim | `yaw` (turns on its column's ball) | y | 0.35 | `axis`, `openAngle` |
| | `pitch` (on `yaw`) | x | 0.15 | `parent`, `pivot`, `axis`, `range` |
| | `tub` (roll, on `pitch`: carries the tub, seat, bars) | z | 0.15 | `parent`, `pivot`, `axis`, `range` |

Every part was checked turned to both ends of its range (no part passes
through another). A child node's translation is its pivot less its
parent's.

### More arcade machines

The arcade's and the lobby's other machines
(`room_kit/lib/src/arcade_floor.dart`, `arcade_more.dart`,
`arcade_racers.dart`, `arcade_cars.dart`), all in the group `Arcade`,
exported as every room object is (node `obj_<id>`, `extras.object` the
type id below). `<Set>` is the art set, as for the first cabinets
(`Blank` ships: `acGunPlainBlank`...). No real name, logo or game art
anywhere.

| Type id | What | Cells, height | Seats | Parts a game moves |
|---------|------|---------------|-------|--------------------|
| `acAtm` | a freestanding cash machine: lit sign and screen | 1 x 2, 1.48 m | | |
| `acBillChanger` | a bill changer: plate, bill slot, shelf, coin cup | 2 x 1, 1.16 m | | |
| `acTrayBin` | a stainless and laminate bin with a tray top (a surface, top 1.02 m) | 2 x 2, 1.07 m | | |
| `acBrickPillar` | a brick pillar under a stone cap | 2 x 2, 1.66 m | | |
| `acGunPlain<Set>` | a light-gun cabinet, a pump gun on its cable | 2 x 2, 1.92 m | | `gun`, `pump`, `cable` |
| `acGunTall<Set>` | a tall two-player gun cabinet under a curved hood | 2 x 2, 2.19 m | | `gun`, `pump`, `cable`, `gun2`, `pump2`, `cable2` |
| `acClawGlass<Set>` | the big glass claw machine, LED strips up its posts, plush prizes | 2 x 2, 1.96 m | | `claw` |
| `acClawCandy<Set>` | a slim candy crane | 2 x 2, 1.64 m | | `claw` |
| `acClawSquat<Set>` | a squat prize cabinet, boxed prizes | 2 x 2, 1.58 m | | `claw` |
| `acClawTwin<Set>` | a two-bay glass claw machine | 3 x 2, 1.96 m | | `claw`, `claw2` |
| `acUprightWide<Set>` | a wide two-player upright with a big screen | 2 x 2, 1.92 m | | |
| `acUprightSlim<Set>` | a small one-player upright | 2 x 2, 1.69 m | | |
| `acCandyCab<Set>` | a low sit-down cabinet with its stool | 2 x 3, 1.57 m | 1 (on the stool, `facing` 3.1416: the player faces back toward the cabinet) | |
| `acUprightDriver<Set>` | a stand-up driver: wheel, pedal box, tread plate | 2 x 2, 1.87 m | | `wheel` |
| `acOffroad<Set>` | an off-road driver with a separate padded seat, roof lamps and grab rails | 2 x 4, 2.12 m | 1 | `wheel` |
| `acBucketDriver<Set>` | a sit-down driver with a bucket seat | 2 x 4, 1.96 m | 1 | `wheel` |
| `acTwinRacer<Set>` | two seats in lit pods before a twin-screen cabinet | 3 x 6, 1.82 m | 2 | `wheel`, `wheel2` |
| `acCockpitSim<Set>` | an open-frame cockpit on a stepped stage before two wide screens | 4 x 5, 2.06 m | 1 | `wheel` |
| `acCarBack<Car><Set>` | the back half of one of our own cars, its own seats facing a twin-screen cabinet | 3 x 6, 1.82 m | 2 | `wheel`, `wheel2` |
| `acKiddie<Car>` | a coin-op kiddie ride: one of our own cars at 46 % on a post over a coin base | 2 x 4 | 1 child (on the part `ride`) | `ride` |

**States.** The cabinets, the cash machine, the bill changer and the
claw machines are lights (`off`, `on`, `broken`, sound `arcade` on the
game machines), with every glow part in the file both ways (`_glow`,
`_glow_off`) and the cracked dead screen under `<id>_state_broken`, as
the first cabinets (Room object states). The game cabinets also have a
second look, **`attract`** (`extras.switch.looks`: `original`, then
`attract`; `flags.alt`): the screen showing its attract picture instead
of its play picture, under `<id>_look_1`. A kiddie ride's states are
`off` and `running` (`extras.switch.runningIn: ["running"]`).

**Cars.** The car-back racers and the kiddie rides are the Car
Creator's own bodies, baked into room_kit (`arcade_cars.g.dart`). Each
paint is a type of its own (no colourway slots):

- `acCarBack<Car><Set>`, `<Car>` one of `Tangerine`, `Lilac`, `Coral`
  (the roadster), `HatchGrape`, `HatchNight` (the hot hatch),
  `CoupeLemon`, `CoupeMint` (the coupe): e.g. `acCarBackHatchGrapeBlank`.
- `acKiddie<Car>`, `<Car>` one of `Tangerine`, `Lilac`, `Coral` (the
  roadster), `JeepTangerine`, `JeepLilac` (the 4x4), `TruckMint`,
  `TruckLemon` (the kei truck): e.g. `acKiddieTruckMint`.

Their pictures are in the file as `tex:ac_car_<body>_...` (`<body>`:
`roadster`, `hotHatch`, `retroCoupe`, `kei4x4`, `keiTruck`). Every other
machine has five colourways (four bold, one muted).

**The parts** (nodes `<id>_<part>`, extras as written):

| Part | Its extras | How a game uses it |
|------|-----------|--------------------|
| `wheel`, `wheel2` | `axis`, `openAngle` (2.36 radians either way) | turn the steering wheel about `axis` through the node, as the first driver's |
| `gun`, `gun2` | `part`, `pivot` | the pump gun on its hooks: a node of its own, for a game to lift off and aim (take it to the player's hands; the gun's own space starts at `pivot`) |
| `pump`, `pump2` | `part`, `parent` (`gun` / `gun2`), `slide` (`[-0.06, 0, 0]`; the second gun is turned round: `[0.06, 0, 0]`) | the pump handle, a child node of its gun: slide it by `slide` (metres) and back to pump |
| `cable`, `cable2` | `part`, `to` (`gun` / `gun2`), `plug` (`[x, y, z]`: where the cable goes into the gun, from the gun's rest place), `length` (1.6 m) | the cable from the cabinet (the node's place) to the gun: a game that moves the gun draws its own cable from the node to the gun's `plug`, never longer than `length` |
| `claw`, `claw2` | `part`, `pivot`, `travel` (`[x0, z0, x1, z1]`: the box the claw may move in, the object's own space, metres), `drop` (how far it can go down, metres) | move the claw inside `travel`, lower it by up to `drop`; a two-bay machine's two claws each stay in their own bay |
| `ride` (a kiddie ride) | in the object's `extras.rideParts`: `part: "ride"`, `pivot`, `axis` `[1, 0, 0]`, `rock` 0.06 (radians either way), `rate` 0.7 (times a second), `bob` 0.012 (metres), `rider: "child"`; `logic.ride.kind: "kiddie"` | while `running`: turn the node about `axis` by `rock` x sin(2π x `rate` x t) and lift it by `bob` x sin(the same), as the fun park's rides (Rides); the seat is on this part, so the child rides with it |

**Art slots**, drawn and added as the first cabinets' are (Arcade
cabinets: files `<slot>_<set>.pixelforge.json`, the set `blank` ships).
A game cabinet's slots are `<prefix>_screen` (playing),
`<prefix>_attract` (the attract look) and `<prefix>_broken` (the cracked
glass), all three the screen's size, plus `<prefix>_marquee` and, where
it has them, `<prefix>_panel` and `<prefix>_side`:

| Machine | Prefix | Screen (texels) | Marquee | Panel | Side |
|---------|--------|-----------------|---------|-------|------|
| `acGunPlain` | `ac_gun` | 36 x 27 | 48 x 16 | 50 x 18 | 34 x 52 |
| `acGunTall` | `ac_gt` | 44 x 33 | 44 x 17 | 62 x 15 | 38 x 90 |
| `acUprightWide` | `ac_uw` | 48 x 36 | 64 x 15 | 68 x 20 | 38 x 78 |
| `acUprightSlim` | `ac_us` | 28 x 21 | 34 x 11 | 38 x 15 | 28 x 70 |
| `acCandyCab` | `ac_cc` | 48 x 36 | 50 x 14 | 54 x 22 | 38 x 66 |
| `acUprightDriver` | `ac_ud` | 36 x 27 | 48 x 15 | | 34 x 78 |
| `acOffroad` | `ac_or` | 36 x 27 | 48 x 17 | | 30 x 78 |
| `acBucketDriver` | `ac_bd` | 36 x 27 | 48 x 17 | | 30 x 78 |
| `acTwinRacer` | `ac_tw` | 36 x 27 | 104 x 15 | | |
| `acCockpitSim` | `ac_ckp` | 64 x 36 | 112 x 16 | | |
| `acCarBack` | `ac_cb` | 36 x 27 | 104 x 15 | | |

The claw machines have `<prefix>_marquee` and `<prefix>_front` (40 x 44,
the panel under the glass): `ac_clg` (big glass, also `ac_clg_side`),
`ac_cnd` (candy crane), `ac_sqt` (prize cabinet), `ac_twn` (two bays).
The cash machine: `ac_atm_screen` and `ac_atm_broken` (24 x 18). Not art
slots (the machines' own pictures): `ac_atm_sign`, `ac_chg_plate`,
`ac_brick`, the LED strips `ac_led_*`, the twin racers' side cheeks
`ac_tw_cheek` and `ac_cb_cheek_<car>`.

Checked, read back from a room's .glb, by
`packages/room_kit/test/arcade_more_test.dart` (every machine's node,
states, seats, parts and their data, lit and unlit parts, the attract
look, the art slots); `apps/character_creator/test/arcade_car_bake_test.dart`
fails when the baked cars no longer match car_kit. Sheets:
`apps/character_creator/tool/arcade_sheet_test.dart` (`WAYS=true`: the
colourways; `SCENE=true`: the arcade room).

### The boat pond

The Pond group (`room_kit/lib/src/pond_objects.dart`): round ponds
(`pdPondS` 6 m, 12 × 12 cells; `pdPondL` 10 m, 20 × 20; `...Railed` with
the cream post railing on the rim), the railing alone (`pdRail`, a 2 m
run with its post at the left end; `pdRailPost`, the end post: a run is
rails then one post), the fountain (`pdFountain`, 3 × 3) and the
lighthouse island (`pdLighthouse`, 7 × 6, its lamp 3.1 m over the
water). A pond is a surface at its water height: the fountain and the
island are small things, so placed inside a pond they stand on its water
(`standsOn` the pond, y = the water height). The fountain and the
lighthouse are `off` or `running` (`ride.kind: show`): running, the
jet's spray bobs, its drops turn and bob, its ripple rings turn, the
lamp room lights and its beam glint turns (`rideParts`, as for rides).
`samples/riverflair_boat_pond.room.json` is the RiverFlair boat pond.

**The `water` tag** (`logic.water`, object space, metres):

| Key | Value |
|-----|-------|
| `surface` | a pond's water height over the floor (0.32; also its `surface.top`) |
| `radius` | a pond's water radius (to the rim's inside); the fountain's spray radius |
| `rim` | the rim's top over the floor (0.52) |
| `outline` | the island's rock at the waterline, `[[x, z], ...]` round it (its collision) |
| `top` | the island's rock top over the water (0.30) |
| `solids` | the island's buildings, `[[x0, z0, x1, z1, height], ...]` (the lighthouse, the cabin) |

### Outdoor terrain (version 5)

An outdoor room can have a sculpted `terrain` instead of ground patches
(then `areas` is empty; `paths` still lie on it):

| Key | Value |
|-----|-------|
| `grid` | `[nx, nz]`: points across and deep, about 1 m apart (`ceil(width m) + 1`); point (0, 0) is the back left corner (-x, -z), the last one the front right. Point (i, j) is at x = i / (nx - 1) × width - width / 2, z the same way |
| `spacing` | the points' nominal spacing in metres (1.0) |
| `heights` | base64 of nx × nz little-endian int16: each point's height in centimetres (-1000 to 3000), row by row (j, then i) |
| `grounds` | up to 6 ground finish ids painted over the base ground (`floor`) |
| `paint` | base64 of nx × nz × grounds bytes: each point's weight of each ground (0-255), point by point; the base ground gets 255 minus their sum |

Each square of four points is two triangles, split from its back left
corner to its front right; the height between points follows those
triangles exactly. Objects stand at the lowest point of the ground under
their footprint, so they settle into a slope (nature objects, `nt...`,
take up to 0.7 m of slope under them, others 0.26 m).

In the .glb the terrain is the `floor` node (the base ground) plus
`ground_<id>` nodes (all the squares of one painted ground) and
`terrain_<i>_<j>` nodes for the 1 m squares a border between grounds runs
in (past 100 m a side, where smooth land is drawn in 2 m pieces, such a
piece whole): one node, one picture (material `terrain:<i>_<j>`) for each
96 m block of the area, counted from its back left corner, or one for the whole of an
area up to 100 m a side. A world's tile (96 m) so has one at most. The
picture holds only those squares, packed close, each piece with 4 texels
of the ground next to it all round, so smooth filtering and the first
three mip levels show no seam; it is a PNG with a palette when it has 256
colours or fewer (any glTF reader opens it) and its side is a multiple of
64, not always a power of two. Its extras' `ground` lists the grounds in
it. `terrain_edge` is the bank down
the sides. The file extras' `terrain` gives `grid`, `spacing` ([x, z]
metres), `origin` (the back left point, [x, z]), `lowest`, `highest`,
`grounds` (the base first) and the triangle split; the heights themselves
are in `design.terrain`. `bentOverHills` (only when there are any) lists
the patches of paving painted over land too hilly to lay them flat:
`{ground, middle: [x, z], points, offFlat (metres), note}`; a world's tile
lists those that reach into it, `middle` in its own metres.

On uneven ground (a terrain, or patches with height) a fence follows the
land: every corner of its mesh is lifted by the ground under it (its
foot 4 cm into the ground), so `height` is over the ground, and its wall
node's extras carry `followsGround: true`. A wall thing on an outdoor
fence hangs from the ground under its middle; one taller than the fence
is lowered so its top is no higher than the fence's top anywhere along
it (its node's translation is where it hangs).

The terrain's meshes carry per-triangle sort offsets (1 m into the
ground) for renderers without a depth buffer; a glTF reader ignores them.

### Worlds: outdoor areas past 100 m a side (version 6)

An outdoor area may be up to 6144 cells (3072 m) a side: 32 of the 96 m
tiles a world is exported in (`packages/room_kit/WORLD_FORMAT.md`). Up to
200 cells (100 m) a side nothing is different: same limits, same file.
Past that:

- **More of everything.** The most streets, buildings, objects and so on
  given in this document are a 100 m area's; a bigger one may hold as many
  times more as it has more ground, and a street, river or path may be as
  many times longer as its longer side is (`AreaLimits`,
  `packages/room_kit/lib/src/limits.dart`; `design.limits`).
- **Higher land.** From -50 to 250 m (a 100 m area: -10 to 30 m).
- **Packed.** `terrain` has `packed: "zlib"`: `heights` and `paint` are the
  numbers of the table above, deflated (zlib) and in base64. `paint` is the
  bytes themselves. `heights` first holds each point as its step from a
  guess: left + back - back left (first row: the left one, first column:
  the back one, the first point: 0), wrapped to 16 bits and folded
  (0, -1, 1, -2, 2... are 0, 1, 2, 3, 4...), all the low bytes and then
  all the high ones (`packages/room_kit/lib/src/packed.dart` packs and
  unpacks). A `plan` is packed the same way as `paint`.
- **Lighter land.** Where a 2 m square of land is within 2.5 cm of its own
  points and at least 5 m from any road, paved path or lot, it is drawn as
  two triangles instead of eight. By roads, buildings, levels, water and
  the area's edge every metre is kept. Neighbours share their points, so
  there is no crack and no step.
- **What is drawn is what is driven on.** For physics use the triangles of
  the land's own nodes (`floor`, `ground_...`, `terrain_...`) and the
  streets', not `design.terrain`: the design's heights are the land before
  roads, buildings and water are dug into it. room_kit's `groundHeight`
  is the land as drawn, but on and right beside a road that crosses a very
  steep slope it can be 20-30 cm from the road's own triangles: there too,
  the triangles are the ones to drive on.

The ready-made outdoor area **Meadow hollow** (room_kit's
`meadowHollowSample`, `samples/meadow_hollow.room.json`) is a full
example: terrain, four painted grounds, about 190 nature things and a
battle set-up; its .glb is checked to load back with every thing, the
ground and the battle nodes where the design has them
(`packages/room_kit/test/outdoor_sample_test.dart`).

The ready-made boss battle place **The scrapyard** (room_kit's
`junkyardSample`, `samples/the_scrapyard.room.json`): a fenced yard of
containers, high heaps of scrapped cars and their parts, stacks of tyres, piles of
doors and bonnets and a gantry crane round an asphalt pad,
with a battle set-up for one huge enemy: `battle_party_0`..`3`,
`battle_enemy_0` (9 m clear round it, the ground level under the whole
fight), its own `battle_camera`, which has the whole fight, and a second,
`battle_camera_close`, near and low with the boss whole and nobody of the
party in the way: a game picks one or cuts between them. A game stands the
junkyard ape's root
on `battle_enemy_0` (its `entrance` clip lands there; its `knockback`
moves it 2.5 m back, which the pad has room for). Checked by
`packages/room_kit/test/junkyard_sample_test.dart`: everything placed,
the room round the boss, the camera having the party and a 9.5 m boss
whole, the closer one the boss, and the .glb read back with every thing,
spot and both cameras
where the design has them. Six wrecked cars stand in it, six
different bodies, each a placed car as any other (its node `obj_<id>` is
empty, `extras.car` says its file beside the yard's and its whole design:
Cars as scenery, below), at room_kit's `junkyardWreckSpots` (x, z in
room-space metres, facing in degrees): (-19.7, -10, 0) by the press,
(20.3, -6.5, 180), (-19, 9.8, 270) and (19, 11.5, 180) along the
containers, (1.5, -25, 90) at the back and (-11, 22, 90) by the way in;
each has 2 m clear round its middle and none is within 9 m of the boss's
spot. Checked by `packages/car_kit/test/room_car_test.dart` too.

Three more ready-made battle places (room_kit's `battlePlaces`):
**The desert road** (`desertRoadBattle`, 64 x 48 m,
`samples/the_desert_road.room.json`), **The town street**
(`townStreetBattle`, 64 x 48 m, `samples/the_town_street.room.json`) and
**The great hall** (`greatHallBattle`, indoors, 40 x 34 m and 8 m high,
`samples/the_great_hall.room.json`). Each has `battle_party_0`..`3`,
`battle_enemy_0`..`3` for a small group, `battle_huge` for one huge enemy
standing in the group's place, `battle_vehicle_0` for a parked vehicle
and its own `battle_camera`, which has both sides whole up to 8 m high.
The game picks the group or the huge enemy; they are never both used.
Nothing stands within 7.5 m of the middle of the huge enemy's spot
(buildings 6.5 m), nor on the vehicle's ground. Checked by
`packages/room_kit/test/battle_places_test.dart`, the .glb read back.

The ready-made **Beach town** (`beachTownSample`: the Lakeside edge of
town, its lake a beach: `shore: phSandWhite`, `beach: 5`, `wet: 1`,
`foam: true`) and **Snowy mountain town** (`snowTownSample`: `snow:
0.7`, a frozen pond, `backdrop: mountains`) are in `roomSamples` and
`packages/room_kit/samples/` like the rest, and export the same way.

The ready-made **Lakeside edge of town** (`townEdgeSample`,
`samples/lakeside_edge_of_town.room.json`) puts the outdoor pieces together:
a sculpted, painted terrain, a town street, five buildings of different
types on their pads, a lake with a sand shore and the nature set. Its .glb
holds every building, the street, the water and every thing, and its
design reads back the same (`packages/room_kit/test/town_edge_sample_test.dart`).
In every outdoor design, nothing stands in front of a building's
ground-floor door: 1.5 m out and 0.3 m past each side of it
(room_kit `inDoorway`, used by `checkPlace` and `repairRoom`;
`test/doorway_test.dart`). So a game finds every doorway in a file clear.

Nature pieces have two looks: their own (painted) and **Photo**
(`swap: 'Photo'`, the object's state `alt: true`), whose leaves, needles,
bark and stone use the `tex:np_*` pictures (grain from the owner's photos)
instead of `tex:nt_*`. As with every object with looks, both are in the
.glb (`<id>_look_0`, `<id>_look_1`, the one not shown hidden). Grass,
reeds, ferns and the flowers have no leaf, bark or stone for the grain
to go on: their `swap` says `alike: true`, and both looks are the same.
The photo grounds (`phGrass`, `phEarth`, `phLitter`, `phStones`, `phSlabs`) are
painted into the terrain's own pictures like every ground and named in
`terrain.grounds` (`packages/room_kit/test/nature_photo_test.dart`).

### Dry-country grounds and wasteland pieces

Five more ground ids, used wherever a ground id is (the area's `floor`,
`terrain.grounds`, patches, paths, a lake's `shore`): `wlHardpan`,
`wlPebbleSand`, `wlCracked`, `wlDryRock` (loose ground: they bend with
the land and bank in themselves) and `wlCobbles` (laid ground: flat,
graded like paving). Skid marks on them come from the `mud`, `sand`,
`mud`, `gravel` and `rubber` sets. A road or a loose path meeting one gets
the roadside edge of earth (`wlHardpan`, `wlCracked`), stones
(`wlDryRock`) or sand (`wlPebbleSand`).

Eight more object types, exported like every other object (its node,
its `type`, its colourway, its Photo look as the hidden second look):
`wlMound`, `wlButte`, `wlStones`, `wlShrub`, `wlDryBush`, `wlRuinWall`,
`wlRuinFrame`, `wlRuinSlab`. They are scenery: none moves, lights or
holds anything. A game that wants a battle among ruins places them like
rocks; `wlMound`, `wlButte` and the three ruins are tall enough to block
a view, the rest can be walked over.

Seven camp and yard types, exported the same way: `wcDrum`,
`wcDrumTable`, `wcCrateTable`, `wcSacks`, `wcSandbags`, `wcTyres`,
`wcTent`. Plain scenery: nothing on them opens, breaks or lights. A
game that wants cover uses `wcSandbags` (0.66 m: crouch height) and
`wcDrum` / `wcTyres` (0.85 m); `wcTent` is a shell with a dark doorway,
not a room to walk into.

Eight village and market types, exported the same way: `vgBarrel`,
`vgSignpost`, `vgHangSign`, `vgNotice`, `vgStall`, `vgArch`,
`vgHeadstone`, `vgBrokenStone`. Their boards are blank faces for a
game's own picture: `vgSignpost`'s three arrows are 0.62 m long at
2.05, 1.8 and 1.55 m (pointing +x, -x and +z before the object's
turn); `vgHangSign`'s board is 0.76 x 0.56 m with its middle 1.78 m
up; `vgNotice`'s is 0.84 x 0.68 m with its middle 0.96 m up; a
headstone's panel is 0.38 x 0.38 m. `vgArch`'s opening is 1.5 m wide
and 2.55 m high at its middle: a game lets people walk through it and
blocks its two piers.

Seven adventure types: `avChest`, `avBrazier`, `avCampfire`, `avWell`,
`avHay`, `avCart`, `avBanner` (checked, with the three sets above, by
`packages/room_kit/test/wasteland_test.dart`, which reads each back
from its .glb in every colourway).

- `avChest` is a container (states `closed`, `open`, `locked`,
  `empty`). Its lid is the node `<id>_lid`, hinged along the back:
  `extras: {moves: 'lid', pivot, axis, openAngle}`; turn it by
  `openAngle` to open it. The gold inside is under `<id>_state_open`
  (`shownIn: ['open']`): shown while `open`, hidden while shut, and not
  shown when the chest is `empty` (open, nothing in it). What the chest
  gives is the game's: the object's `contents`.
- `avBrazier` and `avCampfire` are lights (states `off`, `on`,
  `broken`; `logic.light` gives the glow's place, colour and range,
  8 m for the campfire and 7 m for the brazier). Their flames are a
  glow part under `<id>_state_on`: show that node while the fire burns
  and hide it otherwise, and the coals, logs and stones stay. A game
  that wants the flames to flicker scales or swaps that node itself.
- `avWell`, `avHay`, `avCart` and `avBanner` are scenery. The banner's
  cloth is a blank face 0.6 m wide and 1.55 m long, its middle 2.1 m
  up, for a game's own emblem.

Seven more in the same file, for a dungeon (`avWallTorch`, `avLantern`,
`avScaffold`, `avWarnPosts`), a shop (`avCrystalBall`,
`avRoundCounter`) and a farm (`avHut`):

- `avWallTorch`, `avLantern` and `avCrystalBall` are lights (states
  `off`, `on`, `broken`; `logic.light`: ranges 6, 5 and 4 m). The
  torch's flame is under `<id>_state_on` like the campfire's. The
  lantern's glass and the ball are plain glow parts: `<id>_glow` lit,
  `<id>_glow_off` dark (Room object states). The torch's wall plate is
  at the object's back edge (-z before its turn): a game or a designer
  stands it against a wall.
- `avScaffold`'s deck is 1.96 x 0.92 m, its top 1.56 m up; the ladder
  is on the front (+z), 0.3 to 0.7 m right of the middle. Whether
  people climb it is the game's choice: the file has the shapes only.
- `avRoundCounter` is a surface (`logic.surface.top` 0.95): the ring
  of counter runs from 0.9 to 1.35 m out from the middle.
- `avWarnPosts` and `avHut` are scenery. The hut is a shell: its
  doorway (0.6 x 1.4 m, on +z) is a dark face, not an opening.

School and library pieces (`school_props.dart`, group `School`;
checked by `packages/room_kit/test/school_test.dart`), eighteen, each in
five colourways:

- `scBoardWall` (on the wall, 2.2 x 1.1 m of slate) and `scBoardStand`
  (on a frame, 1.3 x 0.9 m): four pictures, as every changeable picture
  (`alt`, `look`): wiped clean, chalk drawings, rune writing, a star
  chart. No words: squiggles and our own runes.
- `scLectern` (with or without an open book; its speaker stands on -z)
  and `scTeacherDesk` (a surface at 0.784 m; its left top drawer is a
  container that slides out on -z, the teacher's side).
- `scPupilDesk` and `scPupilDesk2` (for two): desk and bench in one, a
  surface at 0.74 m, a seat for each pupil in `logic.seats`, facing +z.
  Turn them round (`turn` 2) to face a board on the back wall.
- `scBookcase`: exactly 1 m wide and 2.4 m high, so a row of them stands
  with no gap, its brass rail running on along the row. Full, empty, other
  books, or scrolls, jars and books.
- `scLadder`: in the cells in front of a bookcase it hangs on that rail.
  `logic.ladder` is what a game needs to climb and roll it: `foot` and
  `top` (where its rails stand and end), the `first` rung's height, the
  `step` between them, how many `rungs`, and `rolls` (`x`: the axis it
  rolls along). All in the object's own space, metres. How it is climbed,
  how fast, and how far along it rolls are the game's.
- `scFrameSquare`, `scFrameTall`, `scFrameWide`, `scFrameRound`: framed
  pictures, four in each (items, people, landscapes, monsters, all from
  our own creators). For a game's own picture, swap that material's
  texture: 48 x 48, 54 x 72, 112 x 63 and 48 x 48 dots.
- `scRingS`, `scRingM`, `scRingL`, `scRingXL`: spell rings 1.5, 2.5, 4
  and 6 m across, flat on the floor and walked over like a rug; four
  signs (star, record, sun and moon, bolts). States `off` and `on`: the
  whole ring is a glow part (`<id>_glow` lit, `<id>_glow_off` dark), with
  `logic.light`. `logic.effects` is its sparks, for a game to start and
  stop:

  ```json
  "effects": [{"effect": "cast_circle_rise", "while": "on", "loop": true,
               "spots": [{"at": [0, 0.01, 0.7], "frame": 0}, ...]}]
  ```

  Play each effect (the Effects screen's, exported there with its tints)
  upright at each of its `spots` (the object's own space, metres), each
  starting at its `frame`, for as long as the thing is in the state
  `while`. `scale` (none: 1) is how much bigger than its own size, `tint`
  the colour to export or draw it in (none: its own), and `looks` the
  looks it plays in (none: all). A game that wants none leaves them out.
- `scCauldron` (on three short feet, 0.74 m) and `scCauldronFire` (on long
  ones over a fire of logs, 1.14 m): a green, a pink or a gold brew, or
  empty. States `on` and `off`: on, bubbles stand on the brew and the
  fire burns (with `logic.light`). Its `logic.effects` are
  `poison_bubbles` in the brew's tint and `food_steam`, neither when it is
  empty.

Bar pieces (`tavern_props.dart`, group `Bar`; checked with the two sets
below and the ready-made rooms by
`packages/room_kit/test/jrpg_rooms_test.dart`):

- `tvCounter` is a surface (`logic.surface.top` 1.08), 3 x 0.72 m; the
  drinkers' side is +z (the foot rail). `tvStool`'s seat is 0.76 m up.
- `tvShelf` is scenery: its bottles are part of it. `tvBottles` is a
  small thing (four bottles and a box) that stands on any surface;
  `wcDrum` (0.89), `wcDrumTable` (0.94), `wcCrateTable` (0.6) and
  `vgBarrel` (0.9) are surfaces now too.
- `tvMusicBox` is a light (`off`, `on`, `broken`; range 4 m); its
  window and tubes are `<id>_glow` / `<id>_glow_off`. It makes no
  sound: what plays is the game's.

Town square pieces (`town_square_props.dart`, group `Town square`):
`tsFountain` (3 m across; the water is a still surface, not moving),
`tsTwinLamp` (a light; one `logic.light` between its two lanterns,
3.25 m tall), `tsRailing` (2 m; posts at +-0.5 m so runs join evenly),
`tsBench` (two seat spots), `tsPlanter`, `tsSteps` (three steps, 2 m
wide, 0.55 m tall: scenery, a game makes them walkable if it wants)
and `tsColumn`.

Bunker, lab and railway pieces (`bunker_props.dart`, group `Bunker`):

- `bkTube`, `bkFloorLight` and `bkSignal` are lights. The tube's glass
  is a see-through part round the glowing liquid; the liquid keeps its
  colour in every colourway.
- `bkTrack` runs along z and is exactly 2 m long, both ends alike, so
  lengths meet; `bkBuffer` faces +z with its posts in line with the
  rails. Trains and whether anything rolls are the game's.
- `bkHatch`, `bkBunk` (pillows at -z, rungs at +z) and `bkLockers`
  (doors do not open) are scenery.

Shop and hall pieces (`hall_props.dart`): `hlFruitCrate`, `hlMapBoard`
(the chart is 48 coloured squares, no writing), `hlRunner` (flat, 1.9 x
4 m along z, a cover like a rug: set lengths end to end), `hlThrone`
(seat top 0.56 m), `hlFlowerGate` (a light, range 7 m; its petals are
`<id>_glow` / `<id>_glow_off`; it is one flat flower on a sill, and how
it opens is the game's) and `hlUrn`.

Inn pieces (`inn_props.dart`, group `Inn`): `inSofa` (three seat
spots), `inBed` (head at -z; one seat spot on its +x side), `inBedside`
(`logic.surface.top` 0.52), `inClothTable` (surface, 0.74),
`inGlassCabinet` (its panes are see-through parts; doors do not open) and
`inScreen`.

Workshop and clinic pieces (`workshop_props.dart`, groups `Workshop`
and `Clinic`): `wkBay` is flat paint, 4 x 7 m, open at +z with hazard
stripes across -z, a cover like a rug; `wkBayPlate` is a blank plate
(no number: a game writes its own); `wkFuelPump` is a light with a
glowing dial (no figures on it); `wkJack`, `wkHoist`, `wkClinicBed`
(head at -z), `wkMedCabinet` and `wkCurtain` are scenery.

Shooting range pieces (`range_props.dart`, group `Shooting range`;
checked by `packages/room_kit/test/range_props_test.dart`, drawn by
`tool/range_sheet_test.dart`):

- Paper targets `rgRings`, `rgFigure` (on a stand, the paper's middle at
  height 1.35) and `rgRail` (hung from the ceiling): look 0 is clean, look
  1 `Shot` adds the holes, `<id>_look_1`. There is no `<id>_look_0`: a
  look with no node of its own adds nothing. A game that puts its own
  holes on keeps look 0.
- `rgRail` is 2 m of rail along z. Its part `carrier` holds the paper and
  slides by `slide` / `runs` (metres, from the +z end to the -z end); over
  plain lengths `rgRailPlain` set end to end a game slides it on.
- `rgPlates`: parts `plate1`-`plate5` (`falls: true`), each turned
  `openAngle` about `axis` at its `pivot` when hit; when, and when it
  stands up again, is the game's.
- `rgCase` is a container with a `lid`. Its empty node `<id>_gun` is where
  a gun's middle goes, `aim` the way the muzzle points and `top` the way
  the gun's top faces, in the case's space. It holds each of the Weapon
  Creator's guns at the size of its file (0.80 x 0.35 m inside).
- `rgRack`: `<id>_gun1`-`<id>_gun5`, the same, but the place is the
  butt's (`rests: butt`), the muzzle up.
- `rgBench` is a surface (0.92; the targets at -z); `rgRest`, `rgKit`,
  `rgCase`, `rgEars` and `rgGlasses` lie on it. `rgDivider` is 2 m of wall
  between lanes along z; `rgBucket` is scenery.
- `rgSign` (wall) has pictures only: ear defenders, look 1 glasses, look 2
  `Blank` for a game's own.

The ear defenders and glasses to wear are the non-anime figure's
`low_hat_ear_defenders` and `low_glasses_shooting`.

### Ready-made rooms from the JRPG pictures

`jrpgRooms` (`jrpg_rooms.dart`) load with the other samples and export
whole like any room. Each has its marked spots set, so the file's
`extras.marks` already names `mark_start_1`, `mark_exit_1` and a
`mark_npc_<n>` for each person's place; who stands there, and what the
room is called in a game, are the game's.

| Room | Size | Marked |
|------|------|--------|
| `Bunker bar` | 7 x 5.5 m | the way in by the steel door (right wall), the barkeeper behind the counter, two drinkers at the tables |
| `Inn` | 8 x 6 m | the way in (front wall), the keeper at the desk, a guest on a sofa, a chest |
| `Travel shop` | 8 x 7 m | the way in (front wall), the keeper at the counter, a reader at the shelves, a chest |
| `Palace hall` | 8 x 12 m | the way in (front wall), a second way out at the flower gate, who sits the throne, two guards |
| `Vehicle workshop` | 19 x 23 m | the way in at the roller door, a mechanic at the bench, one on the walkway |
| `Clinic` | 6 x 5 m | the way in (front wall), the doctor at the desk, someone in a bed |
| `Underground lab` | 10 x 10 m, `lighting: sciFiBlue` | the way in (steel door, front wall), the floor hatch as a second way out, someone at the control desk and at the tank machine, a chest |
| `Town square` | 20 x 16 m, outdoors | the way in at the front, ways out left and right, people by the fountain, at the stall and on the steps |
| `Railway yard` | 26 x 18 m, outdoors | the way in, a way out along the line, someone at the station, a yard hand by the wagons, a chest |
| `Market village` | 22 x 18 m, outdoors | the way in, two ways out, a buyer at three of the stalls, a villager at the well, a chest |
| `Graveyard` | 18 x 14 m, outdoors | the way in, a mourner on the path, someone by an open grave, a chest at the columns |
| `Roadside camp` | 20 x 17 m, outdoors | the way in, three people at the fire, one on watch, a chest |
| `Desert ruins` | 24 x 18 m, outdoors | the way in, two ways out, three spots among the walls (enemies or people), the chest |
| `Windmill farm` | 22 x 16 m, outdoors | the way in, the miller at the door, a farmhand in the plot, a chest behind the hay |
| `Farmhouse kitchen` | 7 x 5.5 m | the way in (front wall), the cook at the range, someone at the table |
| `Reception room` | 11 x 8 m | the way in (front wall), a second way out by the back door, the host, a guest on the sofa, a guard |
| `Loading yard` | 24 x 18 m, outdoors, two buildings | the way in, a way out on the left, a driver by the bay, a trader at the workshop, a chest |
| `Dockside` | 28 x 20 m, outdoors, two buildings | the way in, a way out at the back, a docker at the crates, someone looking over the water, a chest |

Railway pieces (`rail_props.dart`): `rwVan`, `rwTanker`, `rwOpen`,
`rwEngine` (4.6 m long, along z like `bkTrack`; the track is a covering,
so they are placed over it, wheels on its rails, rail tops 0.29 m up,
rails at x = ±0.55) and `rwStation`. Each wagon is one node, so a game
slides it along the line. `rwEngine` and `rwStation` are lamps (lit
windows and head lamps in `<id>_glow`). Slots: `body`, `trim`, `accent`,
`metal` (`rwOpen` has no `trim`; its `accent` is the ore).

Laboratory pieces (`lab_props.dart`), all lamps: `lbChamber` (3 m
across, glass in the `clear` material), `lbWalkway` (2 x 2 m, deck
0.45 m up, `surfaceTop` 0.45), `lbRamp` (2 x 2 m, up from 0.03 m at its
front to 0.45 m at its back), `lbTank`, `lbGenerators`, `lbDesk` (its
screen shows bars and a wave, no words) and `lbPowerCore` (it blows up:
"The power core" under Track kit). The chamber's floor, the
walkway and the ramp's top are level, so a game that walks on their
meshes goes from the floor up into the chamber. Slots: `body`, `metal`,
and `trim` / `accent` where they have them.

Graveyard pieces (`grave_props.dart`, nodes `obj_<id>`): `gvSlabs`
(2 x 2 m, up to 9 cm high), `gvOpenGrave` (2.5 x 2.5 m; its dark is a
flat face inside the kerb, not a hole in the ground), `gvTallStone`,
`gvGlowFlowers` (a light: `logic.light`, states and the
`gvGlowFlowers_glow` part like every lamp). Slots: `body`, `trim`,
`accent`.

The floor finish `palaceChecker` (floors only, laid flat, its pattern
repeating every 1.6 m) exports like every other finish.

Shore pieces (`shore_props.dart`, nodes `obj_<id>`): `shWindmill`
(5 x 3 m footprint, 6.3 m tall; its shaft, hub and sails are one
moving part, `sails`, in `rideParts` like a ride's: pivot 0, 4.1, 1.35,
axis z, 8 turns a minute; whether and how fast they turn is the game's
choice), `shBoat` (2 x 4.5 m, bow to the front), `shMooring`,
`shNetRack`. Slots: `body`, `trim`, `accent`, `metal`.

The workshop's ten bays (`wkBay`, each 4 x 7 m) are empty: a game parks
its own vehicles in them and numbers the blank plates (`wkBayPlate`)
however it likes.

### Levels and ramps (version 5)

An outdoor room with a terrain can have `landforms`: hard-edged ground
on the land. Each one:

| Key | Value |
|-----|-------|
| `id` | its name |
| `kind` | `level` (a flat top) or `ramp` (a straight planar slope) |
| `x`, `z`, `width`, `depth` | its rectangle in cells (its back left cell and its size) |
| `height` | a level's top, a ramp's high end (metres over the area's zero, not the land: 0-12) |
| `low`, `rise` | a ramp only: its low end's height, and the side it rises toward (`back` -z, `front` +z, `left` -x, `right` +x) |
| `edge` | `wall` (straight down to whatever is lower next to it) or `bank` |
| `angle` | a bank only: its slope in degrees (15-75); it runs out from the top's edge until it meets the land, its corners hipped (the larger of the two distances out) |
| `trim`, `cap` | a wall only: `true` for a coping along its top (0.3 m wide, 6 cm proud, 4 cm over the face) in colour `cap` (`#RRGGBB`) and panel joints on its face; `false` for a plain wall |
| `top`, `side` | ground finish ids of the top and of the wall or bank |

The ground there is the highest of the land and the landforms, so a
game's ground height, the streets and paths and what stands on them all
follow it. The land is cut away under them (and under streets), so
nothing is hidden under them in the mesh.

In the .glb they are `landform_<role>_<material>` nodes (layer -1, with
per-triangle sort offsets): `landform_top_ground_<id>` (tops),
`landform_side_ground_<id>` (banks and plain walls),
`landform_side_landform_panel_<id>` (trimmed walls, material
`landform:panel_<id>`) and `landform_coping_landform_cap_RRGGBB`
(copings, material `landform:cap_RRGGBB`). Their extras have
`landform`: `top`, `side` or `coping`; the first one also has
`landforms`: each one's JSON as above plus `rect` (`[x0, z0, x1, z1]`
metres, room space), `corners` (the top's height at its back left, back
right, front right and front left corners) and `slope` (degrees; 0 for a
level). Checked by `packages/room_kit/test/landforms_test.dart`.

### Water: lakes and rivers (version 5)

An outdoor room with a terrain can have `waters` (up to 8). Each one:

| Key | Value |
|-----|-------|
| `id` | its name |
| `kind` | `lake` (a rounded pool), `river` (a channel along its points, flowing from the first to the last) or `sea` (The open sea, below) |
| `points` | a lake: `[[x, z]]`, its middle cell; a river: `[[x, z], ...]` cells (2-12) its middle line runs through |
| `width` | a lake's size across (x), a river's width (metres, 2-60) |
| `length` | a lake only: its size back to front (z, metres, 2-60) |
| `depth` | how deep its bed goes in the middle (metres, 0.3-4) |
| `colour` | the water's colour, `#RRGGBB` |
| `shore` | the ground finish of its shore (`''`: the land's own; `phPebbles` by default) |
| `beach` | how far the shore reaches from the water (metres, 0-5) |

A lake's surface is level, `0.3` m under the lowest of the land round
its edge; a river's is level across and steps down along its course
(never up), at each place `0.3` m under the lowest of its banks. The
land is dug for them before streets, levels and building pads are graded
onto it: under the water a bed (a 0.15 m shelf at the edge, down to
`depth` in the middle), beside it a bank rising from 8 cm over the
waterline over 2.5 m. A game's ground height (`groundHeight`) is that
dug land (the bed under the water); `waterSurfaceAt` is the water's
height over a point. The shore is painted into the terrain's grounds out
to `beach` metres.

In the .glb each is a node `water_<id>` (layer -2, sorted with the
terrain), its surface cut along the shore, in material `water:rrggbb`
(the ripple photo tinted, darker where deeper). Its extras: `water` (its
JSON as above), `surface` (a lake's level, or a river's at each of its
points, metres) and, for a lake, `outline` (48 `[x, z]` points round its
edge, room space metres). The file's root extras list them: `waters`:
`[{node, kind, surface}]`. The land is not drawn where it lies more than
12 cm under the water. Checked by `packages/room_kit/test/water_test.dart`
and `test/room_water_test.dart`.

### The open sea (version 5)

A `waters` entry of kind `sea` (one to an area) is open water from chosen
sides of the area out to a horizon (`room_kit/lib/src/water.dart`,
`sea_build.dart`; the Room Creator's Surroundings page). Its keys, beside
`id`, `depth`, `colour`, `shore`, `beach`, `wet`, `foam`, `flat` and
`frozen` as any water's:

| Key | Value |
|-----|-------|
| `sides` | the sides it lies on and how far in from each it comes (metres), `{"front": 12, "right": 0}`: over 0 it digs its own shelving bed there; 0 it only fills land already lower than its level (a coast sculpted in the terrain) or goes on from a lake or river that reaches the side |
| `level` | (when set) its surface, metres; else that of a lake or river reaching its side, else 0.3 m under the lowest of its shore |
| `far` | what stands far off on it: `islets`, `headland` (with a lighthouse), `ships` |

Inside the area it is a node `water_<id>` like a lake (extras `water` and
`surface`), and the ground heights and `waterSurfaceAt` work the same.
Deep, even water is in pieces 8 m across, so a big sea stays light. Past
the edge:

| Node | What |
|------|------|
| `area_sea` | the water on from the edge (140 to 700 m, by the area's size), same material, height and shade: no bank or edge between (layer -2) |
| `area_sea_shore` | where the land at the edge stands over the water: its slope down into it |
| `area_sea_foam` | the surf along that shore and on along the coast |
| `area_sea_far` | the far sea to the horizon, the land of the sides without sea running down to it in a coast, and the far shapes; unlit, its light and haze in its colours (material `backdrop`, layer -3) |

Each has extras `area: "sea"`, `of: "water_<id>"`. The far backdrop
(`area_backdrop`) stands only on the sides without sea. The meshes are the
same at every time of day (a time's file differs in its colours only).
The whole outside is about 1,000 triangles round a 100 m area and 1,400
round a 1 km one, its far shapes some hundreds more. The file's root extras have

```json
"sea": {"id": "sea", "node": "water_sea", "level": 0,
        "sides": ["front", "right"],
        "nodes": ["area_sea", "area_sea_shore", "area_sea_foam",
                  "area_sea_far"],
        "far": ["islets", "headland", "ships"],
        "radius": 1110.7, "fog": {"near": 610.9, "far": 1443.9}}
```

(null when there is none): `radius` is how far from the area's middle it
is drawn, so a game's camera must draw at least that far to show the
horizon; `fog` is where fog may start and end without hiding it. Nothing
outside the area is ground: a game stops cars and people at the edge, or
lets boats go on over `level`. Checked by
`packages/room_kit/test/sea_test.dart` (sheet: `tool/sea_sheet_test.dart`)
and `apps/character_creator/test/room_surround_test.dart`.

### Man-made ground is graded (no bent paving)

Every ground finish says whether it may bend over curved land
(`RoomFinish.bends`: grass, earth, meadow, sand, loose gravel may;
asphalt, pavement, concrete, kerbs, slabs may not). Ground that may not
bend is never curved in the exported meshes:

- Streets, and paths in such a ground, lie in pieces that are each flat
  or one straight slope, level across the line: a straight grade between
  its points, flat landings round turns and where lines meet, a few
  straight pieces over a long hill, broken where they cross a level's or
  a ramp's edge. Their meshes are cut along the creases between pieces.
- Terrain painted in such a ground (the points where those grounds weigh
  at least half, joined side to side, are one patch) lies on one plane
  fitted to the land under it, if the land (and the bank round the patch)
  moves no more than 1.5 m for it anywhere, and 0.5 m by a road or in an
  area with a race track. Over a hillier place the paint moves nothing:
  the patch lies bent over the land as it is, and the file says so
  (`terrain.bentOverHills`). So paint never moves a hill or wrecks a
  road. In code: `paintedGroundNote(ground)` says it before painting,
  `hillyPatchNotes(design)` after. Rock (`dgCaveRock`, `dgCaveOchre`,
  `dgCaveCrystal`) is natural ground and follows any land.
- The terrain mesh is cut and filled to them, easing back to its own
  shape over a bank as wide as the step (1-10 m).

All of it is worked out from the saved design (room_kit `grade.dart`:
`gradeNetOf`, `levelledPatches`, `soilAtGrid`), so the `.glb` meshes, a
game's ground height and a design reloaded from the file agree. Checked
by `packages/room_kit/test/grade_test.dart` and `ground_blend_test.dart`.

### Streets (version 5)

An outdoor room can have `streets`: roads with kerbs and raised
pavements, lying on the ground (a terrain or flat ground with patches).
Each one:

| Key | Value |
|-----|-------|
| `id` | its name |
| `points` | `[[x, z], ...]` cells (2-12) its middle line runs through; a cell's middle is where the line goes. Laid in pieces: one, its start |
| `width` | the road's width in metres at its start, all its lanes and the median (3-36; default 6, two 3 m lanes) |
| `forward`, `backward` | lanes (0-4) running the way it is laid and the other way (default 1 each; written only when not 1; 0 one way: a one-way road, its lanes centred on its line). Each lane is `(width - median) / (forward + backward)` wide, the same all along |
| `median` | the median's width at its start in metres (0-8; default 0, written only when not 0): a raised strip between the two ways, kerbed and paved like the pavements, `kerb` high |
| `drive` | `right` (default, not written) or `left`: the side traffic keeps to; on the right the `forward` lanes are right of the way it is laid |
| `speed` | `residential`, `town`, `main`, `highway` (missing: from its lanes, see Roads and traffic) |
| `heading`, `pieces` | (only when laid in pieces) the way it sets off from its start (degrees about +Y, 0 = +Z, 90 = +X, steps of 15) and its pieces end to end: `{kind: straight, length}` (2-100 m) or `{kind: curve, radius, angle}` (radius 6-600 m to its middle line, grown to keep its inside edge 3 m from the curve's middle; angle up to ±180°, + turns right), each with optional `forward`, `backward`, `median`: the lanes and median by its end (missing: as before), changing smoothly (eased) along it; optional `rise` (metres it climbs, below 0 falls; at most its length × tan 12° / 1.5, the Track kit's limit; missing: 0) and `bridge` (`true`: a deck on piers) or `tunnel` (`true`: in a tunnel, see Roads and traffic for both); on a curve, optional `bank` (degrees, 0-12: how far it leans into its turn, its outside the higher; missing: level) and with it `bankEase` (5-40 m, 15 unless changed: how far it takes to lean in and to level out at each end); optional `hill` (a mountain road, not on a bridge or in a tunnel: `{up, down, slope, rail, side, high, colourway}`, **Mountain roads** under Roads and traffic) |
| `tunnel` | how its tunnels look: `{mouth: concrete or rock, light: amber, white, green, blue or pink}` (missing: concrete, amber); its pieces with `tunnel: true` are in one |
| `viaduct` | its bridges built as viaducts: `{barrierLamps, underLamps: true or false, light: amber, white, green, blue or pink, lit}` (missing: plain bridges; `lit` missing: its lamps are off) |
| `rails` | guardrails along its sides: `both`, `left`, `right` (of the way it is laid; missing: none). A steel W-beam on posts out past its pavement (or its edge), built as `street_rails_<street>` (extras `street: rails`, `of`); up its ramps and across its bridges (where the bridge is widened to hold it); broken where another street meets it, inside a slip road's taper and at the area's edge. Its lengths are mitred where they meet, so on a curve neighbours share their corners (no gap); the worn steel tile (`tex:worn`) runs on along the rail, a quarter metre a repeat. It breaks a section at a time: Guardrails that break |
| `railGaps` | where its edge is open, no guardrail there and no parapet on a bridge: `[{from, to, side}]`, metres along it, `side` `left` or `right` (missing: both). At most 24 |
| `slip` | (only when laid in pieces) a slip road of another street: `{street, at, side, kind, beside}`: that street's `id`, metres along it, `right` or `left` of the way it is laid, `off` (an off-ramp: starts there beside its outermost lane, laid the way that side's traffic goes, all its lanes `forward`) or `on` (an on-ramp: laid back from where it joins, all its lanes `backward`, driving towards that street); its start and heading come from that street (its own `points` and `heading` are kept but not used); `beside` (metres along that street, 0 to 80; missing: 0) how far it runs beside it before its own pieces begin: round its curves, up its climbs, leaning with its banking, on its bridges. Off a curve give it 12 or more |
| `walk` | each pavement's width in metres (0-5; default 2.5) |
| `kerb` | the kerb's height in metres (0-0.25; default 0.12): the pavement's top over the land |
| `style` | `town` (blue-black asphalt `phAsphalt`, warm slabs `phPavement`, a yellow centre line) or `plain` (grey asphalt `phAsphaltGrey`, concrete `phConcrete`, white lines); kerbstones are `phKerb` |
| `centre` | the centre line: `none`, `dashed`, `solid`, `double` |
| `edges` | `true`: white lines along the road's sides |
| `crossings` | `true` (default): zebra crossings where it meets another street |

Streets that meet join with rounded kerbs (a 2.5 m radius): the road is
the smooth union of each street's band. The road lies 2 cm over the land;
the pavement lies `kerb` over it, so the ground's height there (and what
stands on it) is the land's plus `kerb`. Lines are plain painted bands,
with no text; they stop near junctions, bends and the ends. Lane lines
(white, dashed 3 m with 5 m gaps, 9 m on a highway) run between lanes
going the same way where the lane outside is full width; with `edges`, a
median has a line along each side in the centre line's colour; a road
laid in pieces has no bends, its lines follow its curves and tapers.

In the .glb the streets are `street_<material>` nodes (layer -1, with
per-triangle sort offsets like the terrain's), one per material:
`street_ground_phAsphalt` (the road), `street_ground_phPavement` /
`street_ground_phConcrete` (the pavements' tops), `street_ground_phKerb`
(the kerbstones' tops and faces, and the pavements' outer edges down to
the land) and `street_street_paint_RRGGBB` (the painted lines, material
`street:paint_RRGGBB`, the paint's colour). Their extras have `street`:
`surface` or `paint`; the first one also has `streets`: each street's JSON
as above plus `line` (its middle line in metres, `[[x, z], ...]`, room
space) and `crossings` (the zebras as `[from, to]` metres along that
line), for a game's road graph (lanes and traffic: see Roads and traffic). Checked by
`packages/room_kit/test/streets_test.dart` (the .glb holds every street
mesh and loads back).

**Painted lines are laid in the road, not over it.** The road is cut
where a line is, and the line's piece fills the cut exactly, at the
road's own height, corner to corner with the road round it: nothing
lies on top of anything else, so no renderer has to sort two faces in
one plane. Every painted node (`street_street_paint_*`, and a bridge's
`street_bridge_<street>_<n>_street_paint_*`) has `extras.inRoad: true`.
So a reader takes **the road as its `surface` nodes and its `inRoad`
paint together**: for the driving surface, collision, wet looks and
anything else that needs the whole road. Taking the surface nodes alone
leaves a hole the shape of every line. Draw the paint as an ordinary
opaque mesh (no decal, no depth offset). The Track kit's kerbs and edge
lines are the same (`track_<id>_paint_*`, `trackPart: paint`,
`inRoad: true`).

Where streets of the two styles meet (a plain slip road joining a town
road), each street's asphalt and pavement run to the line where the
other's road is nearer, cut straight through the squares the area is
built in (not square by square). No mesh holds a triangle without area
(under 0.01 mm², as the file's 32-bit corners have it): the areas' road,
pavement, land and track meshes carry only triangles that cover
something. Checked by `packages/room_kit/test/area_export_clean_test.dart`
(the four game areas read back: no triangle without area, the road whole
under its lines and once over every point, each street's asphalt to the
line between them, guardrails, chevrons).

### Road signs

Every road sign of the Room Creator is in the area's .glb, on every sign
placed (`packages/room_kit/lib/src/road_signs.dart`; read back by
`packages/room_kit/test/road_signs_test.dart`). A placed sign is one object
(`rsNaRules`, `rsNaWarning`, `rsNaWork`, `rsNaGuide`, `rsNaBoard`,
`rsEuWarning`, `rsEuWarningYellow`, `rsEuRules`, `rsEuMust`, `rsEuInfo`,
`rsEuBoard`, `rsJpRules`, `rsJpWarning`, `rsJpGuide`, `rsJpBoard`) that can
show any sign of its region and kind:

- **Which sign is it?** `extras.logic.sign`: `region` (`north_america`,
  `europe`, `japan`), `kind` (`rules`, `warning`, `road_work`,
  `directions`, `guide`, `board`) and `signs`, a list. The sign shown is
  `signs[extras.switch.lookNow]`: `sign` (its id, `speed_50`,
  `no_entry`), `label`, `width` and `height` in metres, and for a sign
  with a number `value` and `unit`. Europe's speed limits have a `value`
  and no `unit`: km/h, or mph in the United Kingdom, as the game says.
- **Turn it into another sign** (a new speed limit, a detour that opens):
  show `extras.switch.looks[n].node`, hide the other looks. `n` is the
  sign's place in `signs`.
- **A plate without its post** (on a wall, a gantry, a barrier, a lamp
  post): the node `<id>_look_<n>` is the plate alone, front and back; the
  post is in the object's body. Move or copy that node where it is wanted.
- **The picture alone**: image `...road_sign_NaRules_stop` (the object's
  name without its `rs`, then the sign), 80 texels along the plate's shorter side, for a map, a dashboard or a menu.
- **What it costs**: a kind's pictures are in the file once (40 to 250 KB);
  each sign placed adds 10 to 60 KB more for its plates.
- **Hit by a car**: `extras.logic.breaks`: `knocks`, the speed it takes
  (6 m/s) and its mass (25 kg). What a sign makes traffic do is the game's.

### Roads and traffic

What a game needs to drive traffic on a room's streets and to join roads
on, in the .glb's file extras `roads` (`packages/room_kit/lib/src/road_data.dart`
`streetGameData`, `glb_export.dart`; checked by
`packages/room_kit/test/roads_test.dart`, which exports a highway and a
town street and reads every item back, and
`apps/character_creator/test/room_roads_test.dart`). Points are `[x, y, z]`
metres in room space (+Y up), on the road's surface (the land plus 2 cm);
`s` is metres along the street's middle line from its first point;
`yaw` is degrees about +Y (0 = +Z, 90 = +X, as a car's .glb faces +Z).

**`extras.roads`**: one entry a street (every street, laid through points
or in pieces):

| Key | Value |
|-----|-------|
| `id`, `laid` | the street's id; `points` or `pieces` |
| `drive` | `right` or `left`: the side traffic keeps to |
| `speedClass`, `speedKmh` | `residential` 30, `town` 50, `main` 70, `highway` 100 (km/h): its own, else from its lanes (a median and 2+ lanes a way anywhere: `highway`; 2+ lanes a way: `main`; else `town`) |
| `laneWidth`, `width`, `walk`, `kerb` | metres: each lane, the road at its start, each pavement, the kerb (and median) height |
| `length` | metres along its middle line |
| `centreLine` | `{spacing: 2, s, points}`: its middle line every 2 m and its end |
| `pieces` | (laid in pieces) each piece as in the design with `index`, `from`, `to` (`s`), `lanesStart` and `lanesEnd` (`{forward, backward, median}`), and on a curve `curveKmh`: the comfortable speed round it (a quarter of g sideways, never over `speedKmh`; faster round a banked one): what traffic slows to |
| `bank` | (a road banked anywhere) `{most, s, degrees}`: how far it leans at each `s` of its `centreLine` (degrees; more than 0: its right side, the way it is laid, is the lower, as in a right turn; less than 0: its left). **Banked curves** below |
| `lanes` | each lane (each run of it, if it comes and goes): `id` (`<street>_f<n>` forward, `<street>_b<n>` backward, `_2`... for a later run), `street`, `direction` (`forward`: the way the street is laid; `backward`), `index` (0 next to the middle or the median: the fast lane; higher outwards), `from`, `to` (`s`), `speedKmh`, `width` (its full width), `begins` / `ends` (`roadEnd`, or `taper`: it opens from the road's edge, `opensFrom` the lane inside it, or narrows away, `mergesInto` the lane inside it), `s`, `points` and `widths` (every 2 m **in the order its traffic drives**: a backward lane's run from high `s` to low), `full` (`[from, to]` in `s`: where it is its full width; traffic drives in it and cars are put in it only there, a taper is narrower than a car. It can reach to the area's very edge), `cars` (`[from, to]` in `s`: where a car's **middle** can be put with the whole car on the road and in the area, 2.2 m or more from the road's ends and clear of the area's edge; null: nowhere). Its points are at their real heights: on a ramp on the embankment or in the cutting, on a bridge on its deck, so traffic over and under a bridge never meets. A slip road's lane `begins` `slip` with `divergesFrom` (the lane of the street it leaves, its outermost on that side) and `divergesAt` (`s` on that street), or `ends` `slip` with `mergesInto` and `mergesAt`; `taper` (metres, 12, or 60% of a short slip road): over its first (or last) metres it widens from nothing at that lane's edge, quickly at first (width × (1 − (1 − t)²), t its share of the taper), its `full` span starting where the taper ends. That street's lane lists it in `exits` (`{lane, s}`: where traffic may leave for it) or `entries` (where traffic joins from it); with a `beside`, also `to`: the two lanes lie side by side from `s` to there (`to` is less than `s` where the slip road runs against the way its street is laid), so traffic may change over anywhere between |
| `ends` | its two ends: `end` (`start` or `end`), `s`, `position` (the middle line's end), `outward` (a level unit, out of the road) and its `yaw`, `lanes` (`{forward, backward, median, laneWidth, drive}`: the profile another road must have to join on), `left`, `right` (metres from `position` to the road's edges, looking out), `across` (the lanes there, left to right looking out: `{lane, offset, leaving}`, `offset` metres right of `position`, `leaving` true for traffic driving out of this end), `joins` (`{street, s}` when the end lies on another street's road: traffic turns into that street there; a slip road's start also has `slip`: `off` or `on`; else null) and `open` (no street there: where a road in another area can join on; end a road on the area's edge to join areas) |
| `slip` | (a slip road) `{street, at, side, kind, beside}` as in the design |
| `loop` | `true` on a ring (a roundabout): it ends where it starts, so it has no `ends`; its lanes have `loop: true` (their last point is their first) |
| `joined` | the streets ending on its road, in order along it: `{street, end, s}` (that street's `end`, `start` or `end`, joins this one `s` metres along it). On a roundabout: where each road comes in, so traffic knows where to leave the ring. A street ending on a roundabout stops at the ring's outer edge (its lanes still run to the ring's middle line) |
| `rails` | its guardrails, each run along one side: `side` (`left`, `right` of the way it is laid), `from`, `to` (`s`), `height` (0.78 m, the rail's top over its foot), `postGap` (2 m), `s` and `points` (about every metre: `[x, y, z]` the rail's foot at the road's height, 0.45 m out past the pavement or the road's edge), `ground` (each point's lowest reach for a post: the ground, or the deck's own height on a bridge). A barrier a car hits |
| `bridges` | its bridges (bridge pieces in a row): `id` (`<street>_<n>`), `from`, `to`, `length` (`s`, metres), `deck` (`{lowest, highest}`: its road's height; `depth` 0.6 m under it, `parapet` 0.9 m high along each side, `width` its widest across, to the parapets' outsides), `parapets` (its walls, `left` and `right` of the way the street is laid, each side one wall, or more where a slip road joins it on the deck or its rails have a gap, and there is none: `side`, `height`, `thickness` (0.25 m, a viaduct's barrier 0.45 m; outward), `s` and `points` about every metre, `[x, y, z]` at the foot of the **inner** face: what a car on the bridge hits), `piers` (`{position: [x, y, z] at its foot, height, size: 0.8}`, square, under its middle on a deck under 10 m wide, else two; none on a road or pavement; a viaduct's: "Viaducts" below), `over` (each street under it: `{street, s, clearance}`, the least room in metres between that road and the deck's underside), `longestSpan` (metres between its ends and piers), `marks` |
| `tunnels` | its tunnels (tunnel pieces in a row): `id` (`<street>_<n>`), `from`, `to`, `length` (`s`, metres), `mouth` (`concrete`, `rock`), `mouths` (`{start, end}`: false where it runs on over the area's edge or round a ring), `clearance` (metres clear over the road's edges, the least anywhere), `crown` (the arch's top over the road), `wall` (3.4: how high its walls are straight), `inside` (every 2 m: `{s, left, right, crown}`, metres from the middle line to each wall), `light` (its lamps' colour), `lamps` (`{s, position}`: the underside of each). **Tunnels** below |
| `crossings` | the zebra crossings as `[from, to]` in `s` |
| `marks` | what does not work well, for a game's AI to read: `{kind, from, to, note}`: `pastAreaEdge` (its road runs past the area's edge and is cut off there); `heightGap` (with `gap`: an end meets the road it joins this many metres above it, below 0 below: traffic cannot drive across); `lowClearance` (with `street`, `clearance`: under 4 m over a road under its bridge: tall bodies and roof loads may not pass); `longSpan` (with `span`: over 30 m without a pier); `thinRoof` (with `street`, `gap`: another road runs over its tunnel with under 0.3 m between them); `joinsInTunnel` (with `street`, `s`: a street ends on its road inside a tunnel, whose wall has no opening); `slipInTunnel` (with `street`: a slip road starts beside its street inside a tunnel); `slipOffCurve` (with `street`, `gap`: a slip road leaves its street on a curve without running beside it first, so the two part or cross by this many metres over its taper) |

**Banked curves.** A curve with a `bank` leans about its middle line,
whose height stays as it was: it eases in from level over `bankEase`
metres at its start and out again at its end. Curves the same way one
after another stay banked through their join (at the lesser of the two);
between a right and a left the road is level. The road, its lines, kerbs,
pavements, median, guardrails, a bridge's deck and parapets and the
pieces that close a road all lean as one (no puddles stand on it), and the land is built up to
its high side and cut down to its low one. It works on a climbing curve and
on a bridge. For a game:

- **The road to drive on** is the same nodes as any street's (`extras.street`
  `surface` and `paint`), so collision built from them is banked already.
  Its normals lean with it.
- **Every point is at its real height**: a lane's `points`, the rails, the
  closures. A car put on a lane is only missing its roll: read `degrees` at
  its `s` and roll it that far, right side down over 0 (on a `backward` lane
  turn the sign round).
- A street running onto a banked road is graded up or down to the edge it
  meets and leaves it no steeper than about 1 in 7.
- Height at any spot across it: the middle line's height minus
  `offset x tan(degrees)`, `offset` metres to the right of the line.

Checked by `packages/room_kit/test/road_bank_test.dart` (the exported meshes
measured across every road, no daylight between its faces) and
`apps/character_creator/test/room_roads_test.dart` (all nine cars' wheels
and bellies on a 12 degree bank).

**Viaducts.** A street with a `viaduct` has its bridges on a box girder
(`deck.depth` 1.3 m under the road), round piers (`piers[].round: true`,
`size` 1.3 m thick, one in a row under a deck less than 10 m wide, two or
three under a wider one, a span of 24 m or less, moved along to clear the
roads below) and a solid barrier either side (`deck.parapet` 1 m high,
`deck.barrier` 0.45 m wide at its foot, its inner face leaning back 16 cm
over the first 35 cm): what a car hits. All of it is in
`street_bridge_<street>_<n>_concrete`. Its low lamps (every 8 m in the
barriers) and the lamps under its deck (every 12 m, over the middle of a
road that passes below) are `street_bridge_<street>_<n>_lampboxes`, with
their faces twice: `..._lamps` (lit, material `glow`) and `..._lamps_off`
(dark), `extras`: `street: viaductLamps`, `state: lit`, `litWhen` true /
false, the one not shown with `visible: false` (KHR_node_visibility).
They are lights like any other: on at dawn, dusk and night and off by day
in the time-of-day files, their pools baked into `COLOR_0` at night. The
bridge in `roads[].bridges` has `viaduct`: `{lit, light, colour,
barrierLamps, underLamps}` (each `{range, power, positions: [[x, y, z]]}`
for a game that lights the cars passing them) and `nodes` (`{lit, dark}`:
the two to swap).

**Slip roads on curves and bridges.** A slip road with a `beside` lies
against its street's outermost lane for that far, on one surface with it
(its `points`, `bank` and heights there are its street's), a broken line
between them; then its own pieces take it away, the street's lean easing
out over 15 m and its slope carried on. On a bridge, or running onto or
off one, the two decks are one while the roads touch, joined by a strip
of deck as they part, with no parapet or rail between; each has its own
again once the decks are apart (`bridges` lists the slip road's stretch).

**Mountain roads.** A piece with a `hill` lies in a hillside. Where the
land beside it is higher it is cut back close to the road's edge; where it
is lower it falls away as one steep slope from a metre past the edge until
it meets the land, or the rock over the next leg of a road folded back
below it. It needs no hill made first: a road on flat land raised by its
pieces' `rise` stands on such slopes, and `side` with `high` raises a hill
beside it. Over its rises and dips it runs in long smooth waves.

| `hill` | |
|---|---|
| `up` | what stands on the higher side: `rock` (75 degrees), `wall` (concrete, ribs and a coping, 84) or `earth` (the ground itself, 50; no part of its own) |
| `down` | the same on the lower side; `earth` (the usual): an open slope, `slope` degrees steep (25-60, 38 unless changed), that a car off the road slides down |
| `rail` | whether a guardrail runs wherever the land drops more than about 1.3 m in 4 (the streets' own rail: in `rails` with the others) |
| `side`, `high` | only when a hill is raised: `left` or `right` of the way the road is laid, and how far over the road (2-30 m); it tapers off at the ends of the pieces that raise it |
| `colourway` | the rock's: `ntfRockFace`'s (`sandstone`, `slate`, `canyon`, `chalk`; missing: its own) |

In a street's road data: `hills`, its pieces' stretches (`from`, `to` and
the values above), and `faces`, each run of rock or wall:

| `faces` | |
|---|---|
| `side`, `where` | `left` or `right`; `uphill` (over the road) or `drop` (under its edge) |
| `kind`, `solid` | `rock` or `wall`; always `true` |
| `from`, `to`, `s` | along the street |
| `line`, `height` | at each `s`: its foot, half a metre past the road's edge (at a `drop` its top, 2.4 m past it), and how high it stands |
| `nodes` | its meshes, a dozen metres each: `street_hill_<street>_<side>_<run>_<n>` (`_drop_` before the run under a road), extras `street: hill`, with the ground on its top as a child `..._ground` |

The land between is the terrain's own mesh (`terrain`, `terrain_<i>_<j>`),
with no hole in it, so a game that takes the terrain, the faces and the
rails as solid lets a car go through a rail, down the slope and land on the
leg below. Leave the rails out of the solid things (or break them) for that.
The land is kept 1.2 m behind a face. Checked by
`packages/room_kit/test/road_hill_test.dart` (the exported file: the road
clear right across, the drop solid down to the next leg, the land behind
every face) and `world_region_test.dart` (the same in a part of a world).

**Tunnels.** A piece with `tunnel: true` runs in one (never a `bridge` as
well): straight or curved, climbing, falling or banked, as wide as its
lanes, walkways and median. The street's `tunnel` (`{mouth, light}`; missing:
`concrete`, `amber`) is how they look. The land is closed over it: a hill
there already stays as it is, lower land is raised to 0.8 m over its crown.
Its nodes, `street_tunnel_<street>_<n>_...` (extras `tunnel:
<street>_<n>`):

| Node | `extras.street` | What |
|---|---|---|
| `..._<finish>` | `surface` | its road, walkways and median: drive on these |
| `..._paint_<colour>` | `paint` | its lines, `inRoad: true`; part of the road's face, so drive on these too |
| `..._lining`, `..._lampboxes` | `tunnel` | walls, arch, ledges (0.2 m, where the street has no pavement): what a car hits |
| `..._under` | `tunnel` | a second skin 12 cm under the road, for the joints; no collision needed |
| `..._lamps`, `..._mouth_<start or end>_light` | `tunnelLamps` | glowing faces, no collision |
| `..._mouth_<start or end>`, `_trim`, `_band` | `tunnelMouth` | the wall at each mouth |

For a game:

- **Its light is in its vertex colours already**, the same by day and night
  but for the daylight in the first 15 m of each mouth. Draw those nodes as
  they are (unlit), as the rest of the file. A car in it is the game's to
  light: use `light` near `lamps`, and turn the sun off between `from` and
  `to`.
- **Keep the camera in**: `inside` gives the walls and the crown at each `s`.
  Between `from` and `to` the land over the road is not its ground: ask the
  `street` nodes first.
- Lanes and traffic run through it like any road; rails stop at its mouths.

Checked by `packages/room_kit/test/road_tunnel_test.dart` (the exported
meshes: road whole, nothing in the way, closed over, no daylight).

To join two areas' roads: put them side by side so an `open` end of one
meets an `open` end of the other at the same `position`, `outward`
opposite, with the same `lanes`; then lane `across[k]` of one meets
`across[n - 1 - k]` of the other. Lanes are continuous along a street
(through its pieces and tapers): a car follows its lane's `points`; where
a lane `ends` with `mergesInto` it changes into that lane before the end.

Ramps and bridges: a piece's `rise` builds the land up under it (an
embankment, its bank easing back to the land) or cuts it away (a
cutting); a run of climbing pieces is one smooth climb, level where the
climb ends. A `bridge` piece's road is a deck on its own, built as
`street_bridge_<street>_<n>_<material>` nodes (extras `street: bridge`,
`bridge: <street>_<n>`): its road (lane lines painted), walkways and
median a kerb higher, and its concrete (`..._concrete`, the concrete
photo tile `tex:np_concrete`, each face shaded: light parapet tops and
coping, the faces, a darker edge beam and underside, piers with a wider
cap): low parapets, the deck's faces and underside, square piers down to
the land. Nothing of it is in
the street shape on the land: a road under it is built whole, the land
under it is left as it is (easing up to its ends), and roads crossing
under it do not meet it (no landing, no zebra, no join).

The sample "Road network" (`roadSample`): a divided highway (2 + 2 lanes
3.5 m, a 3 m median) gaining a lane each way, curving and dropping it
again, open ends on two edges; a four-lane road curving and narrowing to
two lanes into a T with a town street. The sample "Interchange"
(`interchangeSample`): a diamond interchange: a divided highway (2 + 2)
in a 2.6 m cutting, a two-lane road crossing over it on embankments and a
30 m bridge (4.5 m clear under it), four one-lane slip roads (off-ramps
climbing to the crossing road before the bridge, on-ramps coming down
after it); checked by `packages/room_kit/test/road_bridges_test.dart`.
The sample "Town streets" (`townStreetsSample`): a one-lane roundabout
(`RoomStreet.roundabout`: two half-circle pieces, one-way, the island on
the drivers' left for right-hand traffic, on their right for left-hand)
with four roads joining it: two town streets with pavements and lamps,
one lined with shops on paved lots; a country road with guardrails both
sides and utility poles; a plain road with a guardrail on its right and
roadworks (a barricade, cones). Lamps and poles set along a street in one
go (`lineStreet` in `road_furniture.dart`) are ordinary objects (`obj_*`
nodes with their light data); checked by
`packages/room_kit/test/road_town_test.dart` (roundabouts, joins,
guardrails, paved lots, furniture, the bridges' concrete, all read back
from the .glb).

### Race tracks (version 5)

An outdoor room can have `tracks` (at most 4; master list step 10j, the
Track kit): race tracks laid as pieces end to end from a start line. Each:

| Key | Value |
|-----|-------|
| `id` | its name |
| `x`, `z` | the cell its start line's middle is on |
| `heading` | the way it sets off, degrees about +Y (0 along +Z, 90 along +X), steps of 15 |
| `width` | its width at the start, metres (4-20; default 9); pieces may change it |
| `surface` | its ground finish, any the area can have; default `phAsphalt` (the town streets' road), `phAsphaltGrey` is the plain streets' road |
| `kerbs` | kerbs on its curves: `redWhite` (default), `blueWhite`, `none` |
| `lines` | white edge lines (on straights; curves have kerbs) |
| `left`, `right` | the barrier along each side: `guardrail` (default), `concrete`, `tyres`, `fence`, `posts` (marker posts every 10 m, not solid), `none` |
| `chevrons` | chevron boards on the outside of its curves, facing the cars coming, each chevron pointing the way the curve turns (a right turn's to the driver's right) |
| `gantry` | a start/finish gantry over the start line (5 m clear under its beam) |
| `banner` | the gantry banner's art (our own patterns, no words): `stripes`, `chequer`, `sunburst`, `zigzag` |
| `closed` | `true`: a loop raced in laps; `false`: a stage from a start to a finish |
| `laps` | laps of a loop (1-99) |
| `grid` | start grid slots (0-16) |
| `floats` | `true`: its pieces run in the air (missing: on the ground); a piece's own `floats` wins |
| `sky` | how its floating pieces are made (missing: the defaults): `look` (`plastic`, `painted`, `capsule`, `plain`), `deck`, `second`, `edge` (`#RRGGBB`; missing: the look's own), `lights`, `support` (`none`, `pylons`, `balloons`, `cables`), `clouds`, `height` (metres over the land it starts at when its first piece floats, 3-400). See Sky tracks |
| `pieces` | up to 48 (more in an area past 100 m a side: 48 for every 100 m of its longer side), each below |

A piece:

| Key | Value |
|-----|-------|
| `kind` | `straight`, `curve` or `jump` |
| `length` | metres along it (a straight 4-200; a jump 12-60) |
| `radius`, `angle` | a curve's radius (6-300 m) and turn (degrees, + right, − left, up to 180) |
| `bank` | a curve's banking (0-30°, its outside up); eased in and out over its ends (level where it meets a straight or a jump; half way where it meets another curve), and eased down where the curve is too short for that much at its width (the Creator says so; the .glb has `bankLaid`) |
| `rise` | metres it climbs (− down) over its length, steepest at its middle (at most 12°) |
| `height` | a jump's kicker height (0.4-4.2 m; up to 2 m on a jump of up to 28 m, then higher the longer it is; a short jump's is lower: its kicker never bends up more sharply than a car clears). A jump is a kicker (the first 35 %), a gap (to 60 %) and a landing |
| `width` | its width at its end (tapering along it; absent: as before) |
| `boost` | a boost pad at its middle (left out where it would lie on the start grid) |
| `left`, `right` | a barrier of its own on that side (absent: the track's) |
| `floats` | `true`: this piece in the air, `false`: on the ground (absent: as the track). See Sky tracks |

The track lies 3 cm over the land; the land under it (and up to its
banks) is graded level at its base (smoothed along it), so it never
pokes through. Ramps, banks and kickers lift it; a raised part stands on
skirts down to the land. Things placed on it stand on its surface. A
floating piece lifts nothing and grades nothing: the land and the things
under it stay as they are.

#### Light streets in the Clean look

A `.glb` written in the Clean look has its streets (road, pavement, kerbs
and paint, at any time of day, wet or dry) with only the corners they
need: half to nine tenths of the triangles go (Town streets 170 to 39 a
metre, Interchange 109 to 38, Road network 259 to 90, a straight desert
road 87 to 8; Cedar pass, all bends on a mountain, 117 to 73). At every
corner taken out the road is within half a millimetre of where it was,
its picture is in its place, and the baked light and the wet film
(`_shine`) are within 2 steps of 255. Sides are at most 4 m long. Node
names, materials and extras are the same, and every time of day's file
still has the same meshes, corner for corner. The PS1 look keeps its
half-metre squares: its warping pictures and corner lighting need them.
A game that lights the road itself should light it per pixel, as the
Clean look does: the corners are too far apart for a light worked out at
each. Bridges and guardrails are lightened the same way, and so are
a world's tiles, each by itself with every corner on its edges kept.
Checked by
`packages/room_kit/test/street_merge_test.dart`.

## Solids: simple collision shapes for buildings and objects

Every building piece's node (`building_<id>`) and every object's node
(`obj_<id>`) that is in a car's or a walker's way has `solids` in its
extras: a few upright convex blocks instead of its mesh's triangles (Town
streets: 145 in all). They are in **that node's own space** (metres), so
use the node's position and turn. Each one:

| Key | Value |
|-----|-------|
| `outline` | its corners seen from above, `[[x, z], ...]` in order round it (3 to 16, always convex) |
| `bottom`, `top` | its lowest and highest height (y) |
| `door` | there only while that door is shut (a service bay's, `bay_1`: the door in the building's `doors`) |
| `steps` | `true`: steps or a low walkway. A car is stopped by it; a walker goes up it, by its mesh |

- A physics engine takes each as a convex shape: the outline at `bottom`
  and again at `top`.
- A building of several pieces (wings, a terrace) has them on each piece's
  own node inside it. They are its walls: awnings, signs, the roof over the
  walls and other trim are not in them. An auto shop's bays are open floor
  behind their doors; a compound's yard is open, its gate a solid only when
  it is shut; a broken-in wall (`breakWalls`) is still whole in them.
- What is open in the model is open in them: a car, a lorry and a walker go
  through a tunnel, an arch or under a pipe bridge as it is drawn, and
  someone crawling under a table that has the room. A wire fence's mesh is
  a solid a centimetre thick.
- An object has at most 8, of at most 8 corners each, as it is placed (shut
  and not broken). A few with a way through or under them take more (the
  tunnel's mouth 20; never over 24, or over 16 corners). A tree is its trunk and its crown, a lamp its pole and
  its arm overhead: a car passes under what is higher than it.
- What goes about with someone on it (a moving platform, the dungeon's
  `dwPlatform`, a swing's chains) has its solids on **its own moving
  node** (`<id>_platform`), measured from that node, so they go where it
  goes. Only what stands still (a frame, a base) is on `obj_<id>`.
- A dark pine (`ntdPine...`) is only its trunk: its low boughs give way.
- None on grass and reeds: their node has `walkThrough: true`. Someone
  walks through them and a car drives over them; what else happens there
  (hiding, slowing down, something jumping out) is the game's.
- None on what stops nothing: coverings, things under 6 cm high or on the
  ceiling, and the ramps, which are driven on (their `ramps` data and mesh).
- Guardrails, track barriers and bridge parapets have their own lines
  (`roads`' `rails` and `bridges`, `tracks`' barriers); the land and roads
  are their meshes.

### A room's window looks

An opening of kind `window` can have `pane` (left out: its style's own
glass): `look` (`glass`, `glow`, `curtains`, `blinds`, `dirty`), `cloth`
(`#RRGGBB`), `night` and `boards`. Its `window_<id>` node then holds
`window_<id>_pane_day` and `_pane_night` (glass) or `_cloth_day` and
`_cloth_night` (curtains, blinds: hung on the room's side, with
`_rail`), `window_<id>_outside` (its outside face) and
`window_<id>_boards...` (planks). Both times are always in the file:
`extras.shownAt` is `day` or `night`, and the one not shown has
`visible: false`; a game's clock shows one and hides the other. Nobody
sees through them. The day ones are unlit (`glow:`), the night ones
shaded by the room's lights (`tex:wl_panes`).

### Buildings (version 5)

An outdoor room can have `buildings` (up to 48): buildings seen from
outside, made from one kit, standing on the ground (land, streets,
levels and ramps) with their fronts to the pavement. Each one:

| Key | Value |
|-----|-------|
| `id` | its name (unique in the area) |
| `x`, `z` | its footprint's back left cell |
| `width`, `depth` | cells along its front and front to back (6-80; a cell is 0.5 m) |
| `facing` | the side its front faces: `front` (+z), `back`, `left` (-x), `right` |
| `form` | `box`, `rounded` (rounded ends), `containers` (stacked shipping containers), `dome`, `halfDome` (against its back), `cone` (cone dome), `arch` (arch hut), `tower` (round tower), `walled` (a wall round the footprint with a gate in its front, its yard open: other buildings can stand in it) |
| `floors`, `storey` | floors (1-30, the ground floor one of them) and each one's height in metres (2.6-4.5); a compound's wall is `floors` x `storey` high |
| `ground` | the ground floor: `shop` (shopfront, big window), `house`, `lobby`, `garage` (roll-up door), `stall` (market stall with a counter), `bays` (an auto shop's office and service bays, see "The garage set and the auto shop"), `entrance` (a school's front doors, see "The school building"), `plain` |
| `upper` | the floors above: `windows`, `walkways` (outside walkways, a door to each flat), `balconies`, `bands` (band windows), `portholes`, `glass` (glass curtain wall), `classrooms` (wide sliding windows in rows, a ledge over them), `plain` |
| `roof` | `flat` (with a parapet), `pitched`, `shed`, `round` (rounded edge), `overhang` (big rounded overhang) |
| `roofFinish` | `standard` (the roof's own), `concrete`, `shingle`, `metal`, `thatch`, `sod` |
| `wall` | `brick`, `stucco` (render), `siding`, `cast` (concrete), `tiles`, `metal` (corrugated), `boards`, `cob`, `logs`, `plaster` (smooth, painted even, with faint marks only under the window sills and along its foot; its trim even too) |
| `wallColour`, `trim`, `accent`, `roofColour` | `#RRGGBB`: the wall (left out: the finish's own colour), window frames/parapet/railings, doors and frames, the roof |
| `shutter` | `none`, `open`, `closed`: a shopfront's, stall's or garage's rolling shutter, a compound's gate, a school entrance's doors (`none`: shut) |
| `sign`, `stairs`, `clutter`, `arches`, `deck`, `beams` | a blank sign board (a picture slot); side stairs up to outside walkways; rooftop clutter (a water tank, AC units; a turret and antenna on round forms); arched doors and french windows; a timber deck along its front with steps; beam ends under the roof line |
| `awning`, `acUnits`, `fireEscape`, `screen`, `timbered`, `roofStairs`, `crown`, `corners` | a striped awning over the ground floor; AC units under some upper windows; a fire escape down its right side (3 floors or more); a big blank screen over its upper front (a picture slot, glowing at night); timber framing; outside stairs up its right side to a flat roof; a band round its parapet, lit at night; a compound's round corner towers |
| `signPicture` | the ready picture on its sign board, by id (the catalogue's rooms.md, Buildings, Sign picture: `fish`, `guitar`, `tyres`...; missing: blank) |
| `clockTower`, `roofFence` | (only when on; boxy, flat roof) a tower in the middle of the front, up over the roof, with a plain round clock (10 m wide or more, 7 m deep or more, no outside walkways); a bar fence round the roof |
| `doorsAlong` | (when not 0) cells a school entrance and a clock tower are moved along the front from its middle (below 0: to the left, seen from the front), as far as the front has room |
| `backDoor`, `leftDoor`, `rightDoor` | (only when on) a door in its back, its left or its right side (as seen from its front), besides the front's: a house door, arched with `arches`; in an arched porch on a round wall; a school's, a pair of its glass doors; a compound's, a gate. See "Back and side doors" below |
| `windows` | how its windows look (left out: the older painted rooms): `looks` (`glass`, `glow`, `curtains`, `blinds`, `dirty`; several: shared among its windows), `cloth` (`#RRGGBB`, curtains and blinds), `share` (0-1, how many are lit at night) and `picks` (one window's own `look`, `lit`, `boards`, by its number from 0); a wing's part has its own |
| `lit` | its windows lit (night): most of them, about one in four left dark, the same ones each time |
| `paving`, `pavingFront` | a pavement on its lot (missing: none): `paving` metres (0.5-6) out from its walls, all round it, or only across its front with `pavingFront: true`; the streets' own slabs and kerb, joined to the streets' pavements where they meet, built with the streets (`street_ground_*` nodes; an area with at least one street). It lies flat, level with the building's ground floor and so with its doors, and runs on flat into the street's pavement; its edges are straight, and a gap under 0.6 m between two pavements facing each other is paved over. Things put on it stand on it at the kerb's height |
| `units` | a terraced row: its front split into this many houses (1-8), each standing level on the ground in front of it, so a row steps down a slope, each in its own shade |
| `wings` | up to 4 wings joined to it: `side` (`left`, `right`, `back`, `top`: on its roof), `along` and `back` (cells moved along that side; on the roof, back from the middle) and the wing's own `width`, `depth`, `form`, `floors` ... `crown` as above. A wing takes the building's place, facing and lighting. Side and back wings stand on its ground floor; a top wing on its roof |
| `rooms` | `{door key: room name}`: the room each door leads to |

A building stands at the ground's height just in front of its middle
(the pavement); a plinth runs down to the lowest ground under it. On
sloping land the terrain in the .glb is already graded for it: each
piece on the land (a terraced house its own, a side or back wing at the
main body's floor) stands on a level pad at its ground floor's height
(under a deck, the deck's foot), reaching 1 m past its walls, the land
cut down to it and filled up to it, easing back to the land's own shape
over a bank as wide as the cut or fill is high (1-10 m); where pads meet
the land blends between them. A walled compound's wall ring is only cut,
never filled, and its yard keeps the land's shape; its gate has its own
pad, cut and filled like any door's (the gateway, through the wall and
0.5 m out, plus the 1 m apron). The room's ground
height (walking, placing) follows the same grading, so doors meet the
ground. On a pad and just past it, where the land bends faster than the
terrain's 1 m squares, those squares are drawn in finer pieces (down to
0.25 m), and the room's ground height is the terrain mesh itself between
its points too (room_kit `FineLand`, `walkSoilAtGrid`): a game that walks
on the exported terrain meshes stands where the Room Creator puts things
(checked by `packages/room_kit/test/walk_height_test.dart`). The land under it is cut away (without a depth buffer it would
show through); see `<id>_ground` below for what covers the cut.

Door keys: `door` (a house, lobby, shop or stall door), `garage`, `gate`
(a compound), `back_door`, `left_door`, `right_door` (a compound's:
`back_gate`, `left_gate`, `right_gate`) and `flat_<floor><nn>` (each walkway flat: `flat_201` is the first on the second floor). A wing's
or a terraced house's doors carry its prefix: `w1_door`, `u3_door`.

In the .glb each building is a node `building_<id>`. A building in one
piece holds its parts directly; a building with wings or terraced houses
holds one node per piece, `building_<id>_w<k>` / `building_<id>_u<k>`,
each holding that piece's parts (named with the piece's id, `<id>_w1_...`).
Parts of a piece (`<pid>` its id):

| Node | What it is |
|------|------------|
| `<pid>_building_<tile>_<RRGGBB>` | one mesh per finish (material `building:<tile>_<RRGGBB>`: the owner's photo tile recoloured) |
| `<pid>_panes` / `<pid>_panes_lit` / `<pid>_panes_dark` | windows with a look (`windows`): by day (`tex:wl_panes`, shaded like a wall), their lit twin (`glow:wl_panes_lit`, unlit), and those never lit (always shown). Nothing behind them shows, so a game needs no room there. Switched like the next row's; planks are in the building's `boards` part |
| `<pid>_windows` / `<pid>_windows_lit` | the glass by day and its lit twin (material `glow:nl_windows`: unlit, the rooms behind the glass in its picture, each pane's colour in `COLOR_0` tinting its own: see Night lighting); `extras`: `state: lit`, `litWhen` false / true; the one not shown has `visible: false` (KHR_node_visibility) |
| `<pid>_windows_dark` | panes that stay dark at night (always shown) |
| `<pid>_sign` | the sign board: a picture slot, `extras`: `picture: sign`, `size` [w, h] m; its picture places run corner to corner, so any picture laid on it fills it. With a ready picture on the board it has `visible: false`: to use a game's own instead, show this and hide the two below |
| `<pid>_sign_picture` / `<pid>_sign_picture_lit` | only with a `signPicture`: the ready picture by day (material `tex:shop_signs`) and glowing at night (`glow:shop_signs`), filling the board; `extras`: `sign` (its id), `state: lit`, `litWhen` false / true, switched with the windows. All the ready pictures are one image, 1024 x 672, so a street of shops shares it; a far version of the building keeps them |
| `<pid>_screen` / `<pid>_screen_lit` | the big screen by day (material `building:screen`) and glowing (material `glow`): `picture: screen`, `size`, `state: lit`, `litWhen` |
| `<pid>_door_<key>` | an empty node at each door, on the threshold; `extras`: `door` (the key, with its prefix), `floor`, `width`, `room` (if linked) |
| `<pid>_ground` | the ground under it: a floor 2 cm under its ground floor over exactly the footprint where the land is cut away, and a skirt from its edge to the land just outside it (a terraced house's: down to the next house's floor, the step); `extras`: `ground: true`. **A game that hides, swaps or culls a building (LOD, a toggle) keeps this node shown**, or the cut land shows the sky |

`building_<id>`'s `extras`: `building` (the building's JSON as above),
`rect` ([x0, z0, x1, z1] metres, room space: all its pieces),
`base` (its ground floor's height), `height` (to its top), `doors`
(each `{door, floor, width, room?, position: [x, y, z], facing}`
degrees), `sign` / `screen` (the first piece's slot, if any), `states`
(`{lit}`) and, with more than one piece, `pieces` (their ids). Checked
by `packages/room_kit/test/buildings_test.dart` and
`buildings_range_test.dart` (every type saved, built and in the .glb;
wings at each side and on the roof for every facing; terraced rows
stepping down a slope; compounds; screens; the dark scatter; styles;
every building's cut land covered by its own ground; every type on a
steep slope: level pad, doors meeting the ground across their width,
the terrain graded to match, nothing open to the sky, a terraced row's
steps closed; a compound across a ridge, every way it faces: its gate
on level ground, its side walls not banked up), and
`apps/character_creator/test/room_buildings_test.dart` (a door linked to a
room on the Buildings page carries `room` in the .glb).

Every piece's meshes are closed at the seams: no corner of one face lies
along the side of another (no T-junction), within a piece across all its
finishes (walls, trim, windows), so a game's renderer draws no hairline
cracks along window heads, sills or floor lines, even at a PS1-style low
resolution. Checked for every type, ground floor and upper floor kind,
built and in the .glb, by `packages/room_kit/test/building_seams_test.dart`
(sheet: `apps/character_creator/tool/building_seams_sheet_test.dart`).

**Back and side doors.** They work as the front ones do: each is in the
building's `doors` and has a `<pid>_door_<key>` point on its threshold,
`rooms` links it to a room, and `shutter` opens and shuts a school's and a
compound's (a school's leaves are `<pid>_<key>_leaf_left` / `_right`, each
inside a node `..._hinge` turned as its wall is, so a leaf itself turns from
0 to `openAngle` like the front's; its entry is `<pid>_<key>_entry` and
`_entry_lit`). In `doors`, a back or side door also has:

| Key | Value |
|-----|-------|
| `side` | `back`, `left` or `right` (a front door has no `side`) |
| `facing` | the way out through it, in degrees, as for any door |
| `step` | `part` (its node, `<pid>_<key>_step`), `drop` (how far under the floor the ground outside is, m), `rises` (steps down; 0: a flat slab, level with the floor) and `reach` (how far out it goes, m). A gate on level ground has none |

The step is in the building's `solids` when it stands up from the ground.
Nothing may be placed in front of these doors, as for the front's. Where
there is no wall for one (a wing or outside stairs stand against it, or it
is too short or low), it is left out and the building's `extras` carry
`doorMarks`: `{kind: noWallForDoor, door, side, note}`. In a terraced row
every house gets the back door, the end houses the side ones. Checked by
`packages/room_kit/test/back_doors_test.dart` (every form and ground floor,
every way it faces, in the room, the .glb and the collision).

### The school building

A Japanese-style school in the anime look is a building (the **Japanese
school (anime)** type): even cream walls (`wall: plaster`), rows of classroom windows
(`upper: classrooms`), a clock tower over the front doors
(`ground: entrance`, `clockTower`) and a fence round its flat roof. It is
34 x 13 m as made, porch included, three floors of 3.6 m. `width`,
`depth`, `floors` and `doorsAlong` set any other size and where the doors
are: the windows fill the front either side of them. No name, crest or
writing on it.

**The front doors.** Three pairs of glass doors side by side (one pair on
a front narrower than 9.5 m), each doorway 1.8 m wide and 2.3 m high, up
two low steps 0.15 m each onto a porch. In `doors` of the building's
`extras` (and on each `<pid>_door_<key>` point, on the threshold) they are
`door` (the middle pair), `door_left` and `door_right`:

| Key | Value |
|-----|-------|
| `kind` | `doubleDoor` |
| `width`, `height` | the doorway, metres |
| `depth` | how far in the floor behind it goes (3 m): the entry |
| `leaves` | its two doors' nodes, left and right as seen from the front |
| `open` | how they stand in the file |

Each leaf is a node at its hinge, `<pid>_<door>_leaf_left` / `_right`,
`extras` `{door, leaf, opens: true, axis: 'Y', openAngle, width, height,
open}`: shut is no turn, open is `openAngle` radians about the node's Y;
anything between is a door on its way (they open inwards, clear of the
porch). Both states are in every file: turn the leaves. The leaf's glass
has its lit twin (`_glass`, `_glass_lit`) like the windows.

**Going in.** The entry behind the doors is open floor with plain walls
(`<pid>_entry`, and `<pid>_entry_lit` for the night: `state: lit`,
`litWhen`), nothing in it: load the next room there (`room` on the door).
In `solids` the walls, porch, steps (`steps: true`), posts, canopy and
clock tower are solid; a shut pair has its own solid with `door: <key>`:
leave it out while that pair is open.

**The clock** has no numbers and shows 8:25. `clock` in the building's
`extras` names its hands: `{hour, minute, shows: [8, 25]}`; each is a node
whose `extras` are `{clock, axis: 'Z', turn: -1}`: up at 12, so set its
turn about Z to minus its share of the way round (3 o'clock: -90 degrees).

Its walls can break (`breakWalls`) but its front doors don't: `breakMarks`
says so (`entranceDoors`). Checked by
`packages/room_kit/test/school_building_test.dart`: the doorways, both
states, a way in 0.6 m wide through each open pair, the hands, any length
with the doors anywhere (sheet:
`apps/character_creator/tool/school_building_sheet_test.dart`).

### Forest and industrial areas: linings, pole wires, the far backdrop

What closes a road in, so a driving area reads as a place the whole way
along (master list 10j8; `room_kit/lib/src/linings.dart`,
`wire_build.dart`, `area_backdrop.dart`, `forest_props.dart`,
`forest_masses.dart`, `industrial_props.dart`). Three new keys in an
outdoor room's JSON, and two groups of objects. All three keys are picked
on the Room Creator's **Surroundings** page
(`lib/src/rooms/room_surround.dart`; checked by
`apps/character_creator/test/room_surround_test.dart`: each picked with
the page's rows, saved, and found in the .glb as described here).

**`linings`** (up to 24): a wall of cedars or a cut rock face that
follows a street round its bends and up its slopes, or a line of cells.

| Key | Value |
|-----|-------|
| `id` | its name |
| `kind` | `cedars` (a wall of cedars: 13 m high as made, 8 to 18), `pines` (a wall of dark pines: 15 m, 8 to 20) or `rock` (a cut rock face: 4.6 m, 1.5 to 9) |
| `colourway` | (when not the original) a colourway of its catalogue object (`ntfCedarWall`, `ntdPineWall`, `ntfRockFace`) |
| `height` | (when set) metres |
| `street`, `side`, `from`, `to`, `out` | along a street: its id, `left` or `right` of the way the street is laid, the stretch (0 to 1 along it), and how far beyond its pavement or guardrail (metres, up to 12) |
| `points` | or, without `street`: a line through cells' middles (`[[x, z], …]`, up to 24), its front facing right of the way it is drawn |

Where a lining would cross another road, a building, a bridge, water or
the area's edge it stops and starts again past it.

In the .glb each run is built a span at a time (about 8 m), the spans
meeting without a seam: nodes **`lining_<id>_<n>`** (n from 1), each
with `extras`: `lining` (the run's id), `liningIndex` (from 0), `kind`,
`colourway`. The file extras **`linings`** give each run for a game's
collision (a lining is solid: a car does not go through it):

```json
"linings": [{"id": "west", "kind": "cedars", "object": "ntfCedarWall",
             "colourway": "original", "street": "pass", "side": "left",
             "height": 13, "depth": 3.7, "solid": true,
             "spans": [{"node": "lining_west_1",
                        "line": [[x, y, z], …],
                        "back": [[bx, bz], …]}]}]
```

`line` is the span's front in the room, a point a metre (a rock face's
foot, a cedar wall's trunks); `back` the way back from the road at each
of those points (a unit vector, x and z); `depth` how far it stands
behind its line (3.7 m cedars, 1.9 m rock) and `height` how high. A
simple collision: a wall along `line`, `depth` thick toward `back`,
`height` high.

**`wires: true`**: wires hang from pole to pole. Every utility pole
(`sfUtilityPole`) is joined to the pole nearest it and to the nearest
one the other way (4 to 45 m apart), three wires a pair, each hanging in
a curve. In the .glb they are one node, **`pole_wires`** (`extras`:
`wires: true`, `links`: each pair's two object nodes, `["obj_<a>",
"obj_<b>"]`), for a game to hide or sway; the file extras
**`poleWires`** say the same (`node`, `links`). Looks only: no
collision. A room without `wires` has neither.

**`backdrop`**: a far backdrop round the area, so a road never runs out
into empty sky: `hills` (two rows of low green hills, eighteen far
houses round them: two or three windows each, lit at night, each about
half a degree across from the area's middle, the hill's own colour by
day), `woodedHills` (wooded ridges, their tops jagged with trees,
twelve far houses), `mountains` (wooded
foothills under far rocky peaks), `skyline` (a town's roofs at their own size just
past the area's edge, and behind them a far city drawn small, as far
things are: its tallest towers about 17 degrees over the horizon from
the area's middle, round a small area as round a 100 m one; windows
lit at night), `harbour` (water out to sheds, tanks,
ships, cranes and chimneys, a city behind; beacons and windows lit at
night) or `mesas` (low dunes in the ground's own colour, fourteen far
houses along them, two rows of flat-topped red rocks in bands behind,
the far row hazy). In the .glb: one node **`area_backdrop`** (material `backdrop`:
unlit, double-sided, its haze in its vertex colours, darker under a dark
sky; `extras`: `area: "backdrop"`, `backdrop: <kind>`, `layer: -3`,
`sortGroup: 4`), and the file extras `backdrop`: `{"kind": …, "node":
"area_backdrop"}`. Looks only: nothing to drive on or hit.

**Past the area's edge** the area's own ground (its base ground, `floor`)
carries on out to the backdrop, but round a `harbour`, which has water
there. Three nodes under `area_backdrop`: `area_backdrop_ground` (the
first 15 m, the floor's own picture, laid so that it runs on from the
area's with no seam), `area_backdrop_ground_1` (to 36 m) and `_2` (to
72 m), with small paler pictures of the same ground, so its texels fade
with distance; past those it is plain colour. Materials
`backdrop:ground`, `backdrop:ground_1`, `backdrop:ground_2`: unlit and
not fogged (`extras.fogged: false`), like `backdrop`; the area's light
and the haze are in `COLOR_0`, so beside the area it is as light as the
area at every time of day, and the pictures are the same at all of them.
Each node's `extras`: `area: "backdrop"`, `ground: <finish>`, `layer:
-3`, `sortGroup: 4`. It is flat, a little under the area's lowest
ground, with no collision: a game that lets the player out there adds
its own. (Checked by `packages/room_kit/test/past_edge_test.dart`.)

**Its draw order.** The backdrop is rows standing one behind another
round the area (a far row, nearer rows, windows and lights a little in
front of their walls) on a flat skirt of ground; every row's foot is at
the skirt's height, so nothing of it cuts through anything else. A game
with a depth buffer draws it right as it is. A game that sorts its
triangles instead must order the backdrop's by which is truly nearer
where two overlap on screen, not by their middles (by middles a far
row's big faces come out over a near row's, the ground through the
hills, a window behind its wall): `sortGroup` says so, and engine3d's
loader reads it (`Node.sortGroup`), so the file draws as the Room
Creator does. A battle's `battle_backdrop` has the same `sortGroup`.
Checked by `packages/room_kit/test/backdrop_order_test.dart` (every
kind, from eye height and from high up, the Room Creator's view and the
file read back).

**The mountains' peaks** are a range of mountains about 70 m from top
to top, each its own height (44 to 106 m), with shoulders and a saddle
to the next: a lit face and a shaded face meet at a ridge that runs
down aslant from the top, a spur runs down from each shoulder, and
every face fades into the far air toward its foot. Snow lies over the
tops down to a ragged line (tongues down the gullies, bare rock
between), near 58 m; under snow (`snow` over 0.25) the rock is dusted
white and the line comes about 22 m further down. All in `COLOR_0`,
one flat face of the mesh each: nothing to switch.

Every ready-made outdoor area has one: Back yard, Lakeside edge of
town and Road network `hills`, Meadow hollow and Track kit circuit
`woodedHills`, Interchange and Town streets `skyline`, Cedar pass
`mountains`, The works `harbour`, Railway yard and Desert ruins
`mesas`, Town square and Loading yard `skyline`, Dockside `harbour`,
Market village, Graveyard and Roadside camp `woodedHills`, Windmill farm `hills`. The `backdrop` material's extras say
`fogged: false`: its haze toward the far air (blue with distance by
day) is already in its colours, so a game draws it without its own
fog, as the Room Creator does (engine3d's loader reads it). Its mesh
is **the same at every time of day**, vertex for vertex; only
`COLOR_0` changes (darker and bluer at dusk and night, ridges' rising
slopes a little lit and falling ones shaded, a far building's shaded
side), so a game blends two times' backdrops by their colours exactly
as it blends the rest of the area (`timeOfDay`). The lit windows of a
skyline or harbour and the scattered lights of a house on the hills
are small faces of the same mesh: lit in the night colours, the hill's
own colour by day, so nothing to switch. Under snow its hills are
white. Checked by `packages/room_kit/test/backdrop_test.dart` (the peaks
too, read back from the file). (A battle's own backdrop is
another thing: `battle_backdrop`, Battle set-up.)

**Group `Forest`** (object type ids; cells are half metres):

| Type id | What | Cells, height |
|---------|------|---------------|
| `ntfCedar` | a tall straight cedar: a bare red trunk, a narrow dark crown high up (a car passes under it) | 2 x 2, 13 m |
| `ntfCedarStand` | three cedars of different heights, one object | 8 x 6, 14 m |
| `ntfCedarGiant` | the great cedar, its roots spreading, a straw rope round its trunk with paper streamers | 6 x 6, 18 m |
| `ntfTreeThin` | a slender leaning forest tree | 1 x 1, 7.3 m |
| `ntfLog` | a fallen log, moss along its top; gives way to a hard hit (`breaks`, kind `knocks`: Track kit) | 8 x 2, 0.72 m |
| `ntfStump` | a cut mossy stump | 3 x 3, 0.56 m |
| `frRopeFence` | two posts and two sagging ropes, laid end to end along a drop; knocked down by a car (`breaks`, kind `knocks`) | 4 x 1, 1.02 m |
| `frShrine` | a wayside shrine: a red shelter with a plank roof on a concrete platform, three stone figures in bibs, two stone lanterns | 6 x 4, 1.95 m |
| `ntfCedarWall` | a wall of cedars, 8 m: trunks close together, bushes between, crowns one behind another (what a `cedars` lining is made of) | 16 x 10, 16.3 m |
| `ntfCedarGrove` | a clump of seven cedars, seen from all round | 12 x 12, 15.4 m |
| `ntfRockFace`, `ntfRockFaceShort` | a cut rock face, 8 m and 4 m long, strata in ledges, grass along its top (what a `rock` lining is made of) | 16 x 4 and 8 x 4, 4.7 m |
| `ntfVerge` | a strip of undergrowth, 8 m: ferns, tufts, low bushes | 16 x 2, 0.75 m |
| `ntdPineTall`, `ntdPineBroad`, `ntdPineLean` | dark pines, branches down to the ground | 3 x 3, 14, 10 and 12 m |
| `ntdDeadClaw`, `ntdDeadForked`, `ntdDeadLean` | bare, twisted dead trees | 2 x 2, 6, 7 and 5.3 m |
| `ntdPineWall` | a wall of dark pines, 8 m (what a `pines` lining is made of) | 16 x 10, 18.8 m |
| `ntdGrassKnee`, `ntdGrassDeep`, `ntdGrassHead` (each also with `2`: another) | 4 m of thick grass, knee, waist and head high (0.5, 0.95 and 1.6 m, plumes to 2 m); any stands beside any other, turned any way, with no gap | 8 x 8 |
| `ntdCattails`, `ntdCattailBank`, `ntdReedClump` | for the water's edge: a clump of cattails, 4 m of bank that joins end to end along x, a clump of tall reeds | 3 x 3, 8 x 2 and 4 x 4, 2.1 to 2.7 m |
| `rdTunnelMouth` | a road tunnel's mouth: a concrete portal set into a hill, 2 m of tunnel behind it | 22 x 4, 8.7 m |
| `rdTunnelBore` | 8 m of the tunnel under its hill, a row of lamps along its crown (a light: `range` 11) | 22 x 16, 14.3 m |

A tunnel is a mouth, bores, and a mouth turned round, on a level
straight; a car drives through (9 m wide inside, the arch 5 m high). Its
footprint is the whole tunnel: a game reads the shape (the mesh) for
collision. The hill's flanks reach 2.5 m past the piece's own cells each
side, into the land. The trees and the rock run 0.8 m into the ground,
so on a slope nothing hangs in the air. The trees, log, stump, walls and
rock have the nature set's second look, `Photo` (`flags.alt`; Room
object states).

**Group `Industrial`:**

| Type id | What | Cells, height |
|---------|------|---------------|
| `inTank` | a process tank on legs: a cone bottom, bands, a ladder in its hoops | 7 x 7, 6.34 m |
| `inPipeRun` | 4 m of two pipes on concrete sleepers, flanged at their ends (sections butt end to end), a wheel valve | 8 x 2, 0.95 m |
| `inPipeBridge` | pipes carried over a road: two lattice towers 9 m apart, girders 5.2 m up | 25 x 3, 5.7 m |
| `spHeapBig` | a heap of scrapped cars and their parts (the Car Creator's own: crushed shells, doors, bonnets, wings, bumpers, seats, wheels), each with its own painted picture | 18 x 12, 3.5 m |
| `spHeap` | a smaller one over a flattened car | 8 x 8, 2.2 m |
| `spPanels` | doors and bonnets in piles, two doors leaning on them | 7 x 3, 1.15 m |
| `spTyres` | four stacks of old tyres; bare rubber, or a colourway paints them (`trackside`, `playground`, `grape`, `dusty`) | 4 x 3, 2.3 m |
| `inContainer` | a shipping container, 6.06 m, its doors +z (a surface, top 2.59 m) | 5 x 13, 2.59 m |
| `inYardLight` | a floodlight mast, three heads; a light: `range` 6, `power` 6, `beam` 50 (Light pools) | 1 x 1, 8.7 m |
| `inCrane` | a gantry crane on its rails: two A-frames 12 m apart, a girder 6.5 m up, a cab, a trolley and a hook; a light (`range` 16) | 27 x 10, 7.75 m |
| `inDock` | a loading dock, 1.1 m high: a concrete ramp up to its platform (a surface, top 1.1 m) | 22 x 7, 2.16 m |
| `inWall` | 4 m of yard wall, a pier at its left end | 8 x 1, 2.7 m |
| `inBarrier` | a concrete road barrier, 2 m | 4 x 1, 0.82 m |
| `inChimney` | a banded factory chimney with a beacon (a light: `range` 9) | 6 x 6, 24.5 m |
| `inDuct` | a wall duct: a fan box, a riser, a cowl | 2 x 1, 5.82 m |
| `inCabinet` | switchgear cabinets on a plinth, conduits up the wall | 3 x 1, 3.85 m |
| `inWallLamp` | a lamp on a wall arm, 3.3 m up (a light: `range` 9) | 1 x 1, 3.45 m |

A car drives under the pipe bridge and the crane and up the dock's ramp:
their footprints are the whole thing, and a game reads the shape. Every
light is an ordinary room light (`off` / `on`, both in the file; its
pool baked at dusk and night, `lightPools`).

**Two ready-made areas** (in `roomSamples`, Load room; their JSON:
`packages/room_kit/samples/cedar_pass.room.json`,
`the_works.room.json`), each 100 x 100 m, a racetrack first, their open
road ends on the area's edges where the next area joins:

- **Cedar pass**: a two-lane mountain road winding 9 m down, shut in the
  whole way by walls of cedars, cut rock and rail, mountains behind: a
  tunnel through a rock spur, a hairpin over a drop, a bridge over a
  stream, a dirt shortcut down an old logging chute, a clearing with the
  shrine and the great cedar, lamps lit from dusk.
- **The works**: two yard roads between warehouses and factory blocks, a
  harbour and a city behind: pipe bridges and the gantry crane over the
  roads, floodlight masts along the kerbs, poles with their wires,
  chimneys and tanks; ways through an alley, the container stacks, a
  long shed whose walls break, and up the loading dock's ramp. Its
  ground is wet after rain, with its dry look and its puddles both in
  the export (the game picks).

Checked by `packages/room_kit/test/forest_industrial_test.dart` (both
areas read back from their .glb: backdrop, linings, wires, objects,
lights at night, the design). Sheets:
`apps/character_creator/tool/forest_industrial_sheet_test.dart`.

### Battle set-up (version 5)

A room or outdoor place can carry a `battle`: where a turn-based
game's fight happens in it. Only the places; the fight itself is the
game's.

| Key | Value |
|-----|-------|
| `party` | 1-4 spots, each `{x, z}` in room-space metres (the room's middle is 0, 0): where the party stands, in order |
| `enemies` | 1-6 spots, the same way: where the enemies stand |
| `vehicles` | 0-4 spots, the same way: where vehicles stand parked in the fight (a party's tanks, cars or mounts). Left out when there are none, so files from before them read and write as they were |
| `camera` | left out: framed to see both sides close up (from behind the party and off to one side, about 17 degrees down, inside the walls indoors and clear of a cave's rough rock, with a lens wide enough for everyone there: read `fov`, it is not always 45). Else `{position: [x, y, z], aim: [x, y, z], fov}`: where it stands, the point it looks at (metres, y up from the floor) and its vertical field of view in degrees |
| `backdrop` | outdoors: `none`, `hills`, `treeline` or `hillsAndTrees`: the far backdrop round the area (indoors it is kept but not built) |

Each spot stands on the ground under it (a terrain's height). The party
faces the enemies' middle and the enemies face the party's; a parked
vehicle's nose points at the enemies' middle, as the party faces. What
stands on a vehicle spot, whether anyone fights from it, and which
party member it belongs to are the game's (spot `i` beside party spot
`i` is one easy rule, nothing here requires it). The framed camera
steps back to have the vehicle spots in the picture too.

In the .glb:

| Node | What it is |
|------|------------|
| `battle_party_<i>`, `battle_enemy_<i>` | empty nodes on the ground at each spot, turned so +Z faces the other side; `extras`: `battle` (`party` / `enemy`), `index`, `facing` ([x, z]) |
| `battle_huge` | only where the set-up has one: an empty node where one huge enemy stands in place of the group, +Z toward the party; `extras`: `battle: huge`, `facing` |
| `battle_vehicle_<i>` | when the set-up has parked vehicles: an empty node on the ground at each one's spot, +Z the way it faces: toward the enemies, or its own way where the place was made with one (a car or vehicle export faces +Z, so it stands on the node as it is); `extras`: `battle: vehicle`, `index`, `facing` ([x, z]), and with a way of its own `turn` (degrees) and `room` ([width, length] of the clear ground, metres) |
| `battle_camera` | a glTF perspective camera (`yfov` from `fov`), looking down the node's -Z at its aim; `extras`: `battle: camera`, `aim`, `fov`, `framed` (true when it was framed automatically) |
| `battle_camera_close` | only where the place was made with one (The scrapyard): a second camera of the same kind, close on the enemy; `extras`: `battle: closeCamera`, `aim`, `fov`, `framed` (false) |
| `battle_backdrop` | outdoors, unless `none`: one mesh, material `backdrop` (unlit, two-sided, colours in `COLOR_0` already hazed toward the sky): a flat skirt of ground from the area's edge out under it, then rows of tree and hill silhouettes past the area's corners (trees about 12 m past them, hills about 34 m); `extras`: `battle: backdrop`, `backdrop`, `layer: -3`, `sortGroup: 4` (see the far backdrop's draw order, Forest and industrial areas) |

The file extras' `battle` lists the node names: `party`, `enemies`,
`huge` and `vehicles` (only when it has any), `camera`, `closeCamera` (only
where it has one), and outdoors `backdrop` and
`backdropNode`. Checked by `packages/room_kit/test/battle_test.dart` and
`more_spots_test.dart`.

### Marked spots

A room or outdoor place can carry `marks`: named points a game puts
things at. Only the places and which way they face; what happens there
is the game's. Each one:

| Key | Value |
|-----|-------|
| `kind` | `start` (where the player starts or arrives), `exit` (a way out: a door, a gap, stairs, the area's edge), `npc` (where a person stands), `chest` (where a chest or other pick-up goes), `shop` (a shop's counter: where it is served, facing the way its keeper faces), `bed` (where someone sleeps or rests: an inn bed, a camp, a bench) or `vehicle` (where a vehicle is parked, its nose the way the spot faces) |
| `x`, `z` | room-space metres (the room's middle is 0, 0), kept a quarter metre inside the room |
| `facing` | degrees about +Y, 0 faces +Z, in steps of 45 (0-315) |
| `to` | an exit only, when set: the name of the room or area it leads to (as a building door's `room`) |

At most 16 of each kind. Each is named `<kind>_<n>`, numbered within
its kind in the order they are listed (`start_0`, `exit_0`, `exit_1`,
`npc_0`, `shop_0`, `bed_0`, `vehicle_0`...).

The kinds only say what the place is for. What a game does there is its
own: a `shop` spot can open a shop menu when the player stands in front
of it, a `bed` spot can be where resting or saving happens, a `vehicle`
spot where the player's car or tank waits (a car or vehicle export
faces +Z, so it stands on the node as it is). A reader that only knows
the first four kinds skips the others: rooms from before them are
unchanged.

In the .glb each is an empty node `mark_<name>` (`mark_exit_1`) standing
on the ground under it (a terrain's height, as the room's ground) or on
the top of a deck that covers it, turned so its +Z faces its way;
`extras`: `mark` (its kind), `name`, `index`, `facing` ([x, z] of the
way it faces) and an exit's `to`. The file extras' `marks` lists the
node names by kind (`{"start": ["mark_start_0"], "exit": [...], ...}`),
only the kinds it has. Checked by `packages/room_kit/test/marks_test.dart`
and `more_spots_test.dart`.

### Room logic (version 2)

**States.** Each thing has a list of states and is in one of them:

| Thing | `state` values |
|-------|----------------|
| a light (lamps, the arcade, the vending machine) | `off`, `on`, `broken` |
| a screen (TV, CRT) | `off`, `on`, `static` |
| a container or storage (crate, desk drawer, TV stand, wardrobe, fridge, lockers, storage box) | `closed`, `open`, `locked`, `empty` |
| a wall switch, a lever | `off`, `on` |
| a floor button | `up`, `down` |
| a door | `closed`, `open`, `locked` |
| a roll-up shutter | `closed`, `half`, `open`, `locked` |

The `flags` follow the state (`on` while `on` or `static`, `open`
while `open` or `empty`; a locked door is shut). A key, a note, a chair
have no state.

**Links.** `links` on an object: `[{target, action}]`, `target` an
object's or a door's id, `action` what using the object does to it:
`toggle` (between its first two states: off/on, closed/open), `on`,
`off`, `open`, `close`, `unlock` (leaves it `closed`), `lock`. A switch
toggles a lamp, a lever opens a door, a key unlocks a chest. At most 8
from one object; a target that is deleted takes its links with it.

**Contents.** `contents` on a container or storage: `[{id, name,
count}]` (`id` from the name: `Spray can` is `spray_can`; count 1-99, 12
kinds at most).

**Text.** `text` on a readable thing (200 characters at most).

**Version 1 files** (`state` was the flags, `{"on": true}`) load
unchanged: the state is read from the flags (`on` true: `on`, false:
`off`; `open` true: `open`, false: `closed`).

**No state set** (a design written by hand or by a game's AI): an
object whose type has states but whose `state` is missing (or not one
of them) is built and exported in its type's starting state (a light
`on`, everything else its first state), with the flags that go with it,
just as the Creator places it (room_kit `startedObject`); the exported
`design` carries that state. An object whose state is set keeps it.

## Dungeons: `<name>.building.json` + `<key>.room.json`

A dungeon (caves, ruins, sewers, factories; room_kit's `dungeonBuildings`,
samples in `packages/room_kit/samples/dungeons/<kind>/`) is several rooms
on two levels or more. Every room is a normal `.room.json` (and exports
its own `.glb`); the `.building.json` (kind `building`, version 1) joins
them:

| Key | Value |
|-----|-------|
| `name`, `seed`, `cell` | its name, the seed it was made from, metres a cell (0.5) |
| `dungeon` | its kind: `cave`, `ruin`, `sewer`, `factory` |
| `levelsCount` | `down`: level 1 is the top, where it is entered, higher numbers deeper (a cave, a sewer); `up`: level 1 the ground, higher numbers further up (a factory) |
| `floors` | each level: `floor` (its number) and `rooms` (its rooms' keys) |
| `rooms` | each: `key`, `file` (`<key>.room.json`, beside it), `name` (the room's name: the exits' `to`), `floor` (its level), `role` (`entrance`, `chamber`, `side`, `descent`: the room with the ledge and stairs, `hoard`...), `plan` (`x`, `z`: cells of its back left corner on its level's plan, `turn`, `width`, `depth`; linked ways through line up on the plan) |
| `links` | each: `kind` (`door`: a doorway or passage into another's; `stairs`: a deck's top, the ledge, to a doorway on the next level) and its two ends `a`, `b` (`room`: a key, `thing`: an opening's or a deck's id). Walking through one end arrives at the other |
| `outside` | the ways out to the world (`room`, `thing`): doorways linked to no room here; a game joins them to its own map |

In each room, every way through has an exit mark (`mark_exit_<n>`) just
inside it, facing out, its `to` the room it leads to (a way out to the
world: no `to`), and the room entered from outside a start mark where
one arrives, facing in (see Marked spots). `npc` marks are where people
or enemies stand, `chest` marks where a game puts pick-ups; the hoards
also hold ready Item Creator chests and barrels (Items, in the room's
`.glb`). Open passages are the `passage` and `archway` door styles, the
ledges `solid` decks (their stairs worn: each step three stones a few
cm apart in height), caves `rough` rooms and open ruins `crumbled` ones.
The dressing (room_kit's `dungeonObjects`, group `Dungeon`) are ordinary
objects, their surfaces the owner's photo textures (room_kit's
`dungeonTextures`, `dg_*`: rusted and painted metal, scratched steel,
tread plate, plywood, cardboard, grime, still water; in the `.glb` like every room
texture). A covering (a grate, sewage water) laid on a deck or on another
thing carries `liesOnTop: true` in its node's extras: it is drawn with
what it lies on (sorted with it, a centimetre nearer), not under it. Checked by `packages/room_kit/test/dungeons_test.dart` (files,
links both ways, walking, marks, the `.glb`) and
`packages/room_kit/test/dungeon_objects_test.dart` (the dressing; rough and
crumbled rooms: saved, closed, clear to walk, in the export).

The things a player uses or avoids in a dungeon (levers, plates, gates,
traps, torches; the same group) are in "Dungeon workings", below.

### A new dungeon from a number

`seed` is the number the dungeon was made from. Each kind's own number
(cave 1987, ruin 1998, sewer 2001, factory 2003; room_kit's
`dungeonSeeds`) is its ready dungeon above. Any other number makes a
fresh dungeon of that kind, the same one every time for the same number:
`generateDungeon(kind, seed: n)` in code, or the Room Creator's Load
screen, Dungeons tab, **New cave / ruin / sewer / factory**. The number
decides which rooms there are (4 to 9: the way in, one or two chambers,
up to four side rooms, the room with the ledge and its stairs, the
hoard), each room's size, which wall every way through is on and where,
where the stairs between the levels are, whether the hoard is behind a
locked door and where its lever stands, and where the chests, barrels,
water (a sewer's channel and puddles), rubble, rocks, pillars and
machines go. The finishes, door styles and things are the kind's own, as
in its ready dungeon. A fresh dungeon's name ends in its number
(`Hollow Grotto 4821`), so do its rooms' names (`Hollow Grotto 4821:
Mouth`); a room saved from one finds its dungeon again by that number.

The files are the same as a ready dungeon's: nothing new to read. A game
that wants its own dungeons calls `generateDungeon` with its own numbers,
or takes them from the Room Creator through **Export whole place** (they
are listed there and in the Game pack's Whole places once made). The
roles are `entrance`, `chamber`, `side`, `descent` (caves, ruins, sewers:
the stairs go down) or `ascent` (factories: up), and `hoard` (one in
every dungeon: the far room, where a game puts its boss or prize).

Every fresh dungeon is walked before it is given out
(`dungeonProblems(building)`, empty when all is well; a game can run it
on its own edits): every link has its doorway or ledge at both ends, no
two rooms of a level lie over each other, nothing stands in a doorway,
in every room each way through, lever, chest and marked spot can be
walked to from where one comes in (a marked spot, a chest's too, to
within 0.3 m: it is on clear floor), and from outside every room is
reached, a locked door only after the lever that opens it (the lever is
always in the room on the near side of its door, linked to it with
`unlock`). Checked by `packages/room_kit/test/dungeon_fresh_test.dart`
(the four own numbers still give the sample files; 50 numbers of each
kind all pass and all differ; the check itself catches a blocked
doorway, a lever cut off, a chest mark on rubble and a room walled off) and
`apps/character_creator/test/new_dungeon_test.dart` (the button, the
same number again, exported whole and read back).

## Whole places: `<place>/<name>.building.json` + every room's files

A building or a dungeon written out whole for a game: the Room Creator's
Start menu, Save page, **Export whole place** (pick Sunny Court or a
dungeon), or the Game pack's **Whole places** (`places/<place>/`, below).
One folder, named after the place (`lib/src/game_pack/place_export.dart`):

```
Echo Cave/
  echo_cave.building.json     the join file: the rooms and which door leads where
  mouth.room.json             every room's design (Room: `<name>.room.json`)
  mouth.glb                   every room's model (Room: `<name>.glb`)
  mouth.skid_mud.png          beside a model: its grounds' skid marks (Skid marks)
  mouth.<time>.glb            and its other times of day, when the room is set to one
  gallery.room.json, gallery.glb, ...
```

The join file is the `.building.json` of Dungeons above (the apartment
building: the same file with `units`, `hall` and `stairs` on each floor),
with one more key on each entry of `rooms`: **`glb`**, the room's model
beside it (`<key>.glb`). Each `.glb` is exactly what **Export 3D model**
writes for that room, in the look set when the place was exported.

How a game uses it:

1. Read `<name>.building.json`. `rooms` lists every room: load `glb` for
   what is drawn and walked on; `file` (the `.room.json`) is the design,
   only needed if the game wants the room's own data.
2. Start in the room an `outside` end names (the way in from the world),
   at its start mark (`mark_start_0` in the `.glb`: Marked spots).
3. In a room, every way through has an exit mark (`mark_exit_<n>`) just
   inside it. When the player goes through door or deck `thing` of room
   `room`, find the link in `links` with that end (`a` or `b`); the other
   end names the room to load and the door or deck to arrive at. The
   arriving room's exit mark whose `to` is the room just left is the spot
   just inside that door; stand the player there, turned round.
4. `floors` and each room's `plan` (cells of 0.5 m) give a map of each
   level, if the game draws one.

The room on screen goes out as changed in the creator when it still has
every door and deck the place goes through (room_kit's
`RoomBuilding.withRoom`); the others as made. Sizes: a dungeon about
3 MB, Sunny Court (30 rooms) about 26 MB. Checked by
`apps/character_creator/test/place_export_test.dart`: a dungeon exported
and read back from its files alone (the join file, every room's design
and model loaded, both ends of every link a door or deck that exists,
every room reached, every exit mark's `to` a room of the file), every
ready place the same, a place in a game pack, and the menu row driven
with a controller.

## Room: `<name>.glb`

| What | Value |
|------|-------|
| Units / up | metres, +Y up; the room's front is +Z |
| Floor | y = 0, the room centred on x = z = 0 |
| Walls | whole, one node a run (`wall_back` ... when a side has one run, as in a rectangle; `wall_<side>_<line>_<from>` when it has more), `extras`: `wall` (its side), `inward` (a game cuts away the walls whose `inward` faces away from its camera), `line`, `cells` (from, to along it), `from`, `to` (its inside face's ends, [x, z] metres), `height`, `fence: true` outdoors; each with its cut-away stub (`stub_...`, `stub: true`) |
| Decks | `deck_<id>` (its `_top` in the floor material, `_slab` (a solid ledge: `_rock`, its sides down to the floor and its lip in the `walls` material, or `ledge:<finish>` when it has a `finish` of its own: that picture is in the file under the same name), `_build`: columns, parapet, stairs and ramps), `extras`: `deck`, `level` (1), `cells` (x, z, width, depth), `height`, `top` (two corners [x, y, z]), `slab`, `solid` (a solid ledge only), `parapet` (its height: a solid ledge's `lip`), `columns` (cells), `stairs` (each `id`, `kind`, `side`, `cells` (floor cells it covers), `width`, `length`, `height`, `steps`, `stepRise`, `stepRun` (stairs) or `slope` (ramp), `down` (the way down, [x, y, z]), `bottom` and `top` (where its middle meets the floor and the deck: walk between them); one that comes down on a lower deck also `base` (that deck's height) and `onto` (its id)) |
| Pits | `pit_<id>`: `_edge` (the border or kerb), `_sides`, `_floor`, `_build` (stairs), `_liquid` (the surface, seen from above and below); `extras` as in the file's `pits`: see Pits and heights |
| Objects | one node each (`obj_<id>`) placed and turned, `extras`: `object` (type), `id`, `label`, `style` (`cartoon`: made for the anime characters, or `realistic`: for the non-anime ones; more styles may come), `otherStyles` (where the same thing is there in another style: `{"realistic": ["reStove"]}`, object types), `cell`, `footprint`, `turn`, `standsOn`, `tags`, `logic` (each tag in full, object space: a light's `glow` point, `colour`, `range`; a seat's `spots` with `at` and `facing`; a surface's `top`; a container's moving `part`; a trigger's `kind` and `when: use`; a readable's `kind`; what breaks: `breaks` `{kind, speed, blast}`, see Track kit), `state` (its value), `states` (the values it can take), `flags`, `links` (each `{target, action, node}`: `node` is the target's node name, `obj_<id>` or `door_<id>`), `contents` (on everything that holds things, `[]` when empty), `text` |
| Items | an Item Creator item in the room: `obj_<id>` as above, `extras`: `object: 'item'`, `id`, `label` (the item's name), `family`, `cell`, `footprint`, `turn`, `standsOn`, `tags` (`[]`), `item` (its whole design: the Item Creator loads it back), `game` (what a game needs of it, as in the item's own `.item.json`: a chest's `lid` node, pivot, axis and angles, its `lock`, `loot` spot and room, `points`...; points in the item's own space) and `itemOrigin` ([x, y, z]: where the item's own origin sits in this node, so `game` points + `itemOrigin` = node space); its pieces (a chest's lid turned as its state shows) are child nodes named as in the item's own .glb, standing on the object's feet, the middle of their box over the node, facing +Z before its `turn`; materials `item.<how>:<id>` (`how`: `solid`, `body`, `liquid`, `smoke`, `gem`; see-through ones blended as in the item's .glb, frosted plastic at 0.7, with the same `extras.clear`: `tint`, `cover`, `edge`, `shine`, and `glow` when it glows) on one picture `item:<id>` (256 px × the look's scale, its light already in `COLOR_0`) |
| Shared lists | meshes that are copies of each other (every tyre of a stack) point at the same `accessors`: a list equal byte for byte is in the file once. Each mesh and node is still its own; a game that changes a mesh's vertices or colours in place copies that list first (`packages/room_kit/test/shared_lists_test.dart`) |
| Moving parts | child nodes on their pivots (`<id>_lid`, `_doors`, `_drawer`), `extras`: `moves`, `pivot`, and `openAngle` + `axis` or `slide`; one that opens stands as its object's `state` says, and it and what it opens out of are whole in the file, so a game opens and shuts it whichever way it was saved (from `pivot`, not from where the node now is); a ride's parts nest in the part they ride on (see Rides) |
| A clock's hands | the wall clock's (`hmWallClock`) `<id>_hourHand`, `<id>_minuteHand` and `<id>_secondHand`, each a node on the clock's middle; `extras`: `moves`, `pivot`, `axis` (0, 0, -1), `hand`, `secondsPerTurn` (43200, 3600, 60) and `rest`, the turn it is saved at (ten past ten). To set the time, set the node's turn about `axis` to 2π × (seconds since twelve ÷ `secondsPerTurn`) radians, from zero and not from where it stands: 0 is twelve o'clock and more is clockwise. Hide `<id>_secondHand` for a clock without one. Nothing of the hands is baked into the face |
| Doors | `door_<id>` on its hinge, `extras`: `opening`, `tags: ['door']`, `state` (`closed`, `open`, `locked`; a shutter `half` too), `states`, `flags` (`{open}`; a shutter `{lift}`), `door: {width, height, swing, hinge, openAngle, axis}` |
| Tracks | `track_<id>` (a group) holding `track_<id>_surface_<material>` (flat, layer -1) and `track_<id>_surface_raised_<material>` (ramps, banks, jumps: layer 0), `track_<id>_paint...` (kerbs, edge lines: laid in the surface, `inRoad: true`, see Streets), `track_<id>_lines` (start/finish line and grid boxes, layer -1), `track_<id>_boost_<piece>` (the pads, unlit `glow`), `track_<id>_barriers_<material>` (a guardrail's and a concrete wall's lengths mitred where they meet: no gap on a curve; the rail's steel tile runs on along it, a quarter metre a repeat) and `track_<id>_gantry`; each `extras`: `track`, `trackPart`. The game data is in the file extras `tracks` (see Track kit) |
| Layers | a node drawn under the rest has `extras.layer` (-2 the terrain, -1 what lies flat on it: floor, streets, flat track): a reader that draws without a depth buffer (or with ground nudged back, as engine3d's loader does from it) keeps the ground's order as the Creator does |
| Materials | unlit, the light baked into `COLOR_0` (linear, 16 bits a channel: `UNSIGNED_SHORT`, normalized, so dark colours keep their steps; the Room Creator's own light: ambient plus the sun's colour as much as a face turns to the sun, `roomSunDirection`, as it stands in the room, its object turned any way (`packages/room_kit/test/turned_light_test.dart`); indoors `roomAmbient` and `roomSunColour`, outdoors the light under its sky, as the root's `extras.light` says: dimmer and cooler at dusk and night; outdoors at dusk and night also the pools of the lights that are on (street lamps, lantern posts, any object with a light: its `glow` point, `colour`, `range`, as the Creator's renderer lights round it, weighted by how much night it is, none in the day, and not on the light's own object, which switches with it; listed in the file extras `lightPools`); glow parts lit up unbaked, their dark copies baked, see Glow): `floor`, `walls`, `ceiling` (32 px PNG textures, repeating, filtered as the look says), `shell`, `objects`, `glow`, `glass` (blended); per object texture `tex:<id>`, and for glow parts `glow:<id>` / `dim:<id>` (and `dim`): the same picture, named `tex:<id>` once in `images` |
| States | see "Room object states" below: every look's parts, glow parts with both materials, `extras.switch` on the object |

File extras: `room`, `kind` (`room`), `look`, `units`, `up`, `forward`, `width`, `depth`,
`height`, `size`, `bounds` (see Size), `cellSize`, `grid`, `floor`, `walls`, `ceiling`, `objects`,
`plan` (the rows, as in the JSON, always), `outline` (the floor's edge as
closed loops of [x, z] metres, going round as the walls do: a game's
walkable area and navmesh border), `wallRuns` (each `name`, `wall`,
`line`, `from`, `to`), `outdoor` (and `fence`, `sky` outdoors, `skyFade` when it has one, as in the design; `skyThings` outdoors: see The sky; `backdrop` when it has one: see Forest and industrial areas; `terrain` when it has one: see Outdoor terrain; `battle` when it has one: see Battle set-up; `marks` when it has any: see Marked spots), `levels`
(`[{level: 0, height: 0}, {level: 1, decks: n}]`), `decks` (as on the
deck nodes), `triangles`, `vertices`, `textureSize` (the biggest
picture's side), `textureSizes` (each picture's `[w, h]` by its name),
`textureFilter`,
`vertexColors`, `lightPools` (outdoors at dusk and night, when lights
are on: `{night, lights}`: how much night it is, 0 to 1, and the light
objects' nodes whose pools are baked into `COLOR_0`; a game lighting
those lamps itself skips them, or uses a day export, so they are not lit
twice; switching one off in a game leaves its baked pool, so a game
that switches lamps lights them itself; checked by
`packages/room_kit/test/road_town_test.dart`), `weather` (an outdoor
area with streets, step 10j4: `{wet, puddles, wetMaterials}`: how wet
it was exported, 0 dry to 1 soaked; the puddle nodes' names; and each
street material's wet twin, `{"ground:phAsphalt":
"ground:phAsphalt~wet", "street:paint_F0ECE2": "street:paint_F0ECE2~wet",
...}`, both in `materials` and `images` whatever the export's wetness:
a game swaps each street mesh's material to show rain, and back. Each
street mesh's node extras also carry its own `dry` and `wet` material
names. The puddles are nodes `puddle_<n>` (material `puddle`: unlit, no
picture, its look in `COLOR_0`: the sky darker at the rim and the
colour of the lights near it baked in), on the street, pavement or lot
they lie on, hidden (`KHR_node_visibility`, `extras.visible: false`)
when exported dry: a game shows them after rain. Their extras: `kind`
(`kerbside`, `dip`, `pothole`, `pavement`, `lot`), `onStreet` or
`onBuilding` (the street's or building's id), `centre` [x, y, z], `size` [long, across] in metres, `yaw`
(degrees, its long way, 0 along +z), `tint` (its middle's colour as
baked), `lights` (what tints it, strongest first: `{of, colour, pull}`,
the node of the light or glowing object, its colour, its pull 0..1 on
the middle; a game turning that light off can fade its share) and, near
a traffic light, `signals` (`{of, signal: red|amber|green, colour,
pull}`: the lenses' nodes, not baked, as the game lights them; it tints
the puddle with the lit lens's colour times its pull); checked by
`packages/room_kit/test/weather_wet_test.dart`. The shine of the wet
streets: `weather.shine` names the film nodes, `<street mesh>_shine`
(extras `wetShine: true`, `of`: its street mesh), one beside every
street mesh, set 2 cm over it (its node's translation); material
`wetshine` (unlit, `alphaMode: BLEND`, `extras.blend: "add"`,
`extras.clear` `{tint 0, cover 0.3, edge 1, shine 0, glow true}`): its
`COLOR_0` is added to the road under it, 0.3 of it seen from straight
above and all of it seen low along the road (cover + edge x (1 -
|normal . view|)^2), black adding nothing. Its colours are what the wet
road throws back: the sky's colour everywhere, and each lamp, lit
window, shop front or sign near as a streak of its own colour down the
road, long along it; the streaks strong at night, the sky's sheen by
day. The film is its street's own mesh: its `POSITION`, `NORMAL`,
`TEXCOORD_0` and indices are the street mesh's own accessors, so the
file holds them once and the film adds only its `COLOR_0` (a file with
streets grows by about a tenth). Hidden when exported dry, like the
puddles: a game shows the film nodes with the wet materials and the
puddles. Each puddle is dark seen from above and has its own mirror
inside it, `puddle_<n>_shine` (the same material; it shows and hides
with its puddle), carrying the colour the puddle throws back (`tint`).
A game that wants no shine leaves every node with `extras.wetShine`
hidden (or removes them): nothing else depends on them. Checked by
`packages/room_kit/test/wet_shine_test.dart`), `timeOfDay` (an
outdoor area set to a time of day, step 10j4 part 2: `{now, looks}`:
the time it was exported at, and every time in order of its hour, each
`{name: dawn|day|dusk|night, hour (6, 12, 18.5, 22: a suggestion; the
game's clock decides), sky, horizon, glow, glowTurn, glowHeight,
fadeHeight (as skyFade), fog, ambient, sun (the light's colours, as
baked), onThings (the light for what a game adds: Light on added things), night (0..1: how much night, the pools' strength), lightsOn
(lamps, lights and lit windows on), file}` where `file` is the suffix of
that time's .glb beside this one (`.dusk.glb`; empty for this file).
Whether the lamps are still on at dawn is the game's choice, so dawn
(`lightsEitherWay: true`, when the area has lights) comes both ways:
`file` with them on, `fileLightsOff` (`.dawn.lightsoff.glb`) with them
off and no pools baked; a game that wants lamps off at dawn uses that
file (or crossfades from one to the other at the hour it switches them
off). The top-level `lightsOn` says which this file is.
Every time's file holds the same nodes and meshes, vertex for vertex;
only `COLOR_0`, which lights' glow parts show, the lit windows and the
lamps' `flags.on` differ: a game blends two times by mixing their
`COLOR_0` per vertex and their sky, fog and light by these numbers, and
switches the lights at the time `lightsOn` changes. The Game Pack lists
the other files under `timesOfDay`; checked by
`packages/room_kit/test/time_of_day_test.dart`), `skidMarks` (which skid marks go on each ground, and
their pictures beside the file: see Skid marks), `tracks` and
`breakables` (see Track kit), and `design` (the whole
room JSON: it can be rebuilt from the .glb).
`packages/room_kit/test/room_kit_test.dart`, `logic_test.dart` and
`bigspace_test.dart` check it.

Beside it: `<name>.skid_<set>.png` for each set of skid marks its grounds
take (see Skid marks), and `<name>.car_<object id>.glb` for each car
standing in it (see Cars standing in a room).

### Pits and heights

An indoor room with a pit, a flight from deck to deck, more than 4 decks,
a deck over 4 m or a ceiling over 8 m, and any walled yard, has three more lists in its file
extras: `pits`, `walk` and `solids` (all three, `pits` maybe empty). Any
other room's file is as it was. All in metres in the room's space, y = 0
its floor. The ready-made one is the **Sunken hall**
(`packages/room_kit/samples/sunken_hall.room.json`).

`pits`, each:

| Key | Value |
|-----|-------|
| `pit` | its id; its node is `pit_<id>` |
| `kind` | what someone who goes over the edge meets: `fall` (bottomless), `water` (a liquid: see `liquid`) or `floor` (they land) |
| `area`, `cells` | [x0, z0, x1, z1] in metres; [x, z, width, depth] in cells |
| `depth` | metres down to its floor (a bottomless one: how far down it is drawn, black by there) |
| `floorY` | its floor's height (below 0), or instead `bottomless: true`: no floor at all, so a game ends the fall where it likes |
| `edge` | `style` (`border`, `kerb`, `none`), `width`, `height` (a kerb's), `loop` (the rim's four corners [x, y, z]), `opensInto` (ids of pits beside it with no wall between) |
| `liquid` | only when it holds one: `kind` (`water`, `sewage`), `colour`, `surfaceY`, `depth` (surface to floor), `swim` (1.2 m or deeper), `node` (the surface's node, to move or animate) |
| `stairs` | flights down into it, as a deck's |

`walk`: everything to stand on. `surface` `floor`, `deck` or `pit`: `box`
[x0, z0, x1, z1] at height `y` (a pit's with `water`, its surface's
height). `stairs` or `ramp`: `box`, `from` (the middle of its foot), `to`
(the middle of its top), `down`, `width`, and a stair's `steps`,
`stepRise`, `stepRun`. `of` is the deck's or pit's node. A bottomless pit
has none.

`solids`: what is solid of the room itself, as boxes `min` and `max`
[x, y, z]; `of` says what it is: `ground` (the floor and the earth under
it: its sides are the pits' sides), `pit_<id>` (its floor), `kerb_<id>`,
the walls' node names (doorways left open: a door has its own node),
`window_<id>`, `ceiling` (an arch in narrow strips), `deck_<id>` (its
railings with `part: parapet`). A flight has `shape: wedge`: its box cut
by the slope from its top edge down along `down`, so a character runs up
it smoothly. The things in the room are not in the list: each has its node,
its `footprint` and, when it is in the way, `solids` of its own in its node's
extras (outlines with a `bottom` and a `top`, another shape of list from
this one). What is solid is what is drawn (steps stand up to a
step's height over their slope, an arch's strips start up to 0.2 m behind
it), checked by rays through the exported file in
`packages/room_kit/test/pits_test.dart` and `school_rooms_test.dart`.
Things to know:

- A banister or an iron rail along a deck is its `part: parapet` box, as
  the plain parapet is (`open`: none); the rails down the sides of a
  flight are drawn only, and so are mouldings and arches. Dressed columns
  have the plain ones' 0.3 m box.
- A **rough** room's rock stands out from these boxes, up to 0.7 m: use
  the drawn walls, or both.
- A **crumbled** wall is solid only as high as each of its stones stands
  (half a metre at a time).
- Decks do not stand over one another: one deck over any one spot.
- A pit is darker the further down it goes, baked into `COLOR_0` like the
  rest of the light; a bottomless one goes to black.

### A walled yard

A room with **high walls and open sky** (`openSky: true` in the design and
in the file extras; `outdoor` stays `false`): a castle yard, a prison
yard, an arena, a roofless tower. It is an indoor room in every other way:
2.2 to 30 m walls in any wall finish, doors, windows, pits, decks and
stairs, `rough` or `crumbled` walls. An outdoor area's own fence stops at
2 m; this is the way to higher ones. The ready-made one is the **Castle
yard** (`packages/room_kit/samples/castle_yard.room.json`).

| What | In the file |
|------|-------------|
| Sky | the node `area_sky` and the file extras `sky`, `skyFade`, `skyThings`, `light`, as an outdoor area's (see The sky). `sky` and `skyFade` are the colours to clear the screen to. Set to a time of day it ships every time's file too (`timeOfDay`) |
| Light | baked for its sky; from dusk to dawn the lamps' pools as well (`lightPools`) |
| Walls | `wall_...` nodes, whole to `height`; `thickness` in their extras and `wallThickness` in the file's (0.48 m; 0.24 where two walls stand back to back one cell apart; 0.12 where a doorway is right in an inner corner) |
| No ceiling | no `ceiling` node, none in `solids`, nothing hangs from it |
| Solid | always has `pits`, `walk` and `solids` (above); its walls are solid through their thickness and over the corners, so a character can stand and run along their tops |
| Decks | up to the walls' own height: no room is kept over them |

The tops are in `solids`, not in `walk`: whether a player may get up there
is the game's choice. Shadows are not cast by the walls (nothing in a
room's file is lit that way): a game that wants the sun's shadow lights
the file itself with `light.sunDirection`.

The Castle yard and the Sunken hall are measured for a hero who jumps
1.9 m, grabs a ledge at 3.4 m, clears 5.6 m running and steps up 0.4 m.
In the yard: ledges at 1.6 and 3.2 m, walkways at 6.4 m, the walls' tops
at 8 m, and 5 m between the two walkways. Both have stairs to every level
but the yard's left walkway, which is reached over the gap.

### A room's look (`style`): normal or realistic

A room's design may say `"style": "realistic"` (absent: the normal look),
and its .glb then has `style: "realistic"` in its file extras. It is the
same room: the same nodes by the same names in the same places, with the
same `extras`, states, moving parts and logic, so a game's code is the
same for both. To let a game choose, export the room once in each look
and load the file it wants (two files, `<name>.glb` each in a folder of
its own, or renamed); the realistic characters
(`"model": "realistic"`) belong with the realistic one.

What differs in the file: things' pictures are the shared photo ones
`tex:rl_<stuff>` (128 px, near white, tinted by `COLOR_0`:
`rl_paintedMetal`, `rl_wood`, `rl_steel`...) and `tex:rp_<id>` (a drawn
picture as clean print, twice as fine up to 128 px; a sticker, a deck and
what is painted on a locker, an oven or a claw machine is the same
drawing, 2 to 16 times as fine, on worn vinyl, wood or metal; the six
cartoon posters are landscapes); a part of more than one stuff has the rest of its
triangles in child nodes `<part>_<stuff>`, with no extras of their own
(they move, show and hide with it); `floor`, `walls`, `ceiling`,
`ground:` and `building:` pictures are the same names, 128 px or more;
the sampler always blends (`textureFilter` `linear`), whatever the
`look`; the shade where things meet is multiplied into `COLOR_0`; round things
(drums, plates, stools, lamps) have a corner more in each side, so a room
has 4 to 70% more triangles (27% on average over the ready-made ones);
and a
thing standing on an indoor floor has its soft shadow as a child
`<id>_shadow` (material `shade:sh_shadow`, blended by multiplying: see
the shadows outdoors), which a game with shadows of its own leaves
hidden. An Item Creator item has the same nodes, materials and
`item:<id>` picture, its colours calmer and its light smooth. A car
standing in the room is still its own file (`<room>.car_<id>.glb`), with
`style: "realistic"` in its extras and a blended sampler: the same nodes,
switches and stages, every page calmer, its light smooth and darker
towards the ground (about 15% bigger, as faint stains pack less well).
Checked by `packages/room_kit/test/realistic_look_test.dart` and
`packages/car_kit/test/room_car_test.dart`, which read the files back.

### Every option of a room is in its files

Every option of the Room Creator changes what its files draw (the .glb,
its other times of day, its skid marks, its cars), or a field a game reads
in the extras: `skyFade`, `roads`, `shortcuts`, `tracks`, an object's
`logic` and `colourway`, a door's `room`, an exit's `to`. Checked over
every page's own rows by
`apps/character_creator/test/every_option_room_test.dart`,
`every_option_room_2_test.dart`, `every_option_room_things_test.dart` and
`every_option_room_lists_test.dart`; a new option that does not reach the
files fails there.

### Cars standing in a room

The Room Creator's Objects page, "Wrecked cars", stands a Car Creator car
in a room or an area as scenery, every part of it at the wrecked stage.
In the room's files it is an object like any other, plus one file of its
own:

- **In the room's design** (`.room.json`): an object whose `type` is
  `car-<w>x<d>-<cm>` and whose `car` is the car's whole design (load it in
  the Car Creator, or read its `body`, `parts`, `colours` and `damage`).
  Its cells are taken: `objectCells`, the walk map and `checkPlace` treat
  it as a solid thing of that size.
- **In the room's .glb**: the node `obj_<id>` at the middle of its
  footprint on the floor, turned as its `turn` says, with no mesh of its
  own (outdoors its child `<id>_shadow` is the shadow it stands in, as
  under any object: Shadows). Its `extras` are an object's (`object`: the type, `id`, `label`,
  `cell`, `footprint`, `turn`...) plus `car: {suffix, design}`:
  `suffix` is what follows the room's file name less `.glb` to name the
  car's file (`.car_<id>.glb`), `design` the car's design again.
- **The car's file** (`<room>.car_<id>.glb`): a whole Car Creator export,
  exactly as "Cars" describes it (parts that open, lamps, every damage
  stage of every part with the wrecked ones shown: Cars: Damage). Like
  every export it faces +Z, as its node does.

To put it in the scene: load the car's file, make it a child of
`obj_<id>` and move it so the middle of its box is over the node and its
lowest point on the floor (`extras.bounds` of the car's file gives the
box; no turn is needed). In Godot:

```gdscript
func add_room_cars(room: Node3D, room_path: String) -> void:
    for node in room.find_children("obj_*", "Node3D", true, false):
        var car: Dictionary = node.get_meta("extras", {}).get("car", {})
        if car.is_empty():
            continue
        var path := room_path.trim_suffix(".glb") + str(car["suffix"])
        var model: Node3D = load(path).instantiate()
        var b: Dictionary = model.get_meta("extras", {})["bounds"]
        var lo: Array = b["min"]
        var hi: Array = b["max"]
        model.position = -Vector3(
            (lo[0] + hi[0]) / 2.0, lo[1], (lo[2] + hi[2]) / 2.0)
        node.add_child(model)
```

The creator only stands it there wrecked. How wrecked it looks in a game
is the game's to pick: every stage is in the car's file, switched as
Cars: Damage says (show a part's `good` nodes and hide its `wrecked`
ones for a parked car that still runs). A game pack lists the files
under the room's `cars` (`[{slot, file, bytes}]`, `slot` = the object's
id) and a whole place lists them the same way under each room.
`packages/car_kit/test/room_car_test.dart` and
`apps/character_creator/test/room_wrecks_test.dart` read them back;
`packages/car_kit/tool/room_wreck_sheet_test.dart` draws all nine bodies
standing in an area.

### Skid marks

The marks a tyre leaves on the ground (master list step 10f): a picture
of marks for each kind of ground, made to match every tyre tread. The
room says which set goes on each of its grounds; the car or vehicle says
each tyre's tread; the game lays the marks behind its wheels. Made by
`packages/skid_kit` (treads.dart, marks.dart) and room_kit's
`skid_grounds.dart`; checked by `packages/skid_kit/test/marks_test.dart`,
`packages/room_kit/test/skid_marks_test.dart` (every floor finish, the
room's file read back, its pictures' sizes) and the game pack test.

**Treads.** Every tyre has a tread id (car glb wheel `extras.tread` and
`gameData.tyres[].tread`; vehicle glb wheel `extras.tread` and the
sidecar's `wheels[].tread`). The 12 treads: `street`, `slick`, `chunky`,
`twinGroove`, `barBlock`, `paddle`, `keiVan`, `touring`, `asymmetric`,
`directional`, `allTerrain`, `mudLug`. Each is a map 16 steps across by
8 along (`skidMarks.treads[]`: `id`, `label`, `note`, `lines`: `#`
rubber, `.` groove, `:` sipe; `carTyres`, `vehicleTreads`: the creators'
options that have it).

**Sets** (by ground): `rubber` (black rubber on hard ground: asphalt,
concrete, paving, kerbs, tiles, wood, stone), `turf` (grass pressed flat,
torn to the dirt when it skids), `mud` (dirt and earth), `sand`,
`wetSand`, `gravel`; and in winter `snow` (deep snow, where a tyre never
reaches the ground), `slush`, `snowPacked` (trodden hard), `ice` (prints
in frost, white scrapes), and thin snow pressed through to what is under
it: `snowAsphalt`, `snowConcrete`, `snowBrick`, `snowWood`, `snowDirt`,
`snowGrass`, `snowGravel`, `snowSand`. Carpets and foam mats take none
(`null`). Under snow (`snow` > 0 outdoors) roads take `slush`, as the snow
lies on them; other ground takes the thin-snow set of what it is, or from
`snow` 0.6 up `snow`. Every winter set is also a file of its own, for a
game whose ground is not one of our rooms: Effects, Tyre tracks,
`inSnow`.

**Mark types** (`skidMarks.types`, each set's `marks`): `print` (rolling
print), `brake` (locked wheel sliding straight), `yaw` (sliding sideways
round a curve), `scuff` (a slip), `burnout` (spinning on the spot then
pulling away), `abs` (anti-lock dashes), and for popped tyres (Cars:
Tyres) `flat` (a flat rolling: a wide smear with wavy, heavier edges
where the folded wall presses) and `rimScrape` (a bare rim: two pale
gouges where the flanges cut in, scratches and rubber smudges between).
Hard ground (thin snow on hard ground, packed snow and ice too) has all
eight; soft ground `print`, `brake`, `yaw`,
`burnout`, `flat`, `rimScrape` (a scuff or ABS dash leaves no
difference you can see in it).

**The room's `extras.skidMarks`:**

| key | value |
|-----|-------|
| `version` | 1 |
| `piece`, `tyre`, `lengthPerTyreWidth` | a piece is 64 px along; the tyre 32 px across; so a piece covers 2 tyre widths of track |
| `along` | `+X`: in the picture the wheel travels left to right (start, middle, end) |
| `blend`, `filter` | straight alpha laid over the ground; nearest |
| `types`, `treads` | as above |
| `grounds` | each ground finish in the room → its set (or `null`) |
| `materials` | each ground material in the file → its set: `floor`, `ground:<finish>`, `street:*` (road paint: `rubber`, under snow `slush`). A ground's wet and lamp-lit looks (`~wet`, `~lit`) take the same set as the ground dry |
| `terrain` | (an outdoor terrain) `grounds` (base first, then the painted ones), `sets` (each one's set), `grid` (one string a row of points, back to front, one digit a point left to right: the index in `grounds` of the ground painted heaviest there; points as the file's `extras.terrain`: `spacing`, `origin`) |
| `sets` | each set used: `label`, `note`, `suffix` (`.skid_<set>.png`: the picture beside the file), `size` [w, h], `strip` (px across a mark: the tyre plus what it pushes aside), `tyre` [from, to] (where the tyre itself runs in the strip), `widthPerTyreWidth` (strip / tyre), `marks`, `rects` (tread → type → `start`, `middle`, `end`: [x, y, w, h] in the picture) |

**Laying a mark** (what the game does): find the ground under the wheel
(the triangle's material, or on a terrain the `grid` point nearest),
look up its set; take the rects for the wheel's `tread` and the type the
wheel is doing (locked: `brake`; sliding sideways: `yaw`; spinning:
`burnout`; ABS: `abs`; just rolling on soft ground: `print`; on a flat
or a bare rim: the car's `tyres.marks` for that state). Lay a quad
strip along the wheel's path, `widthPerTyreWidth` × the tyre's width
wide (car `width`, vehicle `width`), each piece `lengthPerTyreWidth` ×
the tyre's width long: a `start` piece where the mark begins, `middle`
pieces (they tile) while it goes on, an `end` piece where it stops. A
few millimetres over the ground, drawn after it, nearest filtering,
alpha blended. A sideways slide turns the strip with the path.

**Blood** (a tyre that has run through blood): every mark of every
tread on every set has a blood version, in a picture of its own beside
the file, `<name>.skid_<set>_blood.png` (each set's `blood`: `suffix`,
`size`, `strip`, `pieces`, `wetness`, `tiles`, `suggestedRepeats`,
`over`, `rects`: tread → type → piece → [x, y, w, h]). The same rows as
the plain picture, six pieces a row instead of three, left to right as
they are laid:

| piece | what |
|-------|------|
| `start` | the pool the tyre went through (a splat across the track, droplets round it) and the mark leaving it wet |
| `wet`, `tacky`, `drying`, `faint` | the mark in blood as the tyre dries (`wetness` 1, 0.72, 0.48, 0.28): dark red with a little shine, then thinning in streaks and browning. Each tiles along the track with itself |
| `end` | the last of it fading to nothing |

The blood is in the mark's own shape (a rolling tyre prints its tread
in it, a locked one drags its stripes). On `rubber` the strip is the
blood alone: lay it over the ground, over a plain mark too if the wheel
is skidding. On the soft sets it is the ground's own mark with the
blood in it: lay it in place of the plain mark. How long the tyre stays
bloody is the game's choice: `suggestedRepeats` (2) of each tiling
piece fades it over a few metres; lay more of each for a longer trail,
or stop on any piece. When the blood is gone, go on with the plain
mark. The `start` piece's right edge meets `wet`'s left and `end`'s
left meets `faint`'s right, pixel for pixel. Made by skid_kit's
`blood.dart` (`paintSkidBloodAtlas`, `bloodJson`); checked by
`packages/skid_kit/test/marks_test.dart` (every mark has one, it fades
piece by piece, the pieces join) and
`packages/room_kit/test/skid_marks_test.dart` (the room's file read
back: the picture beside it and its layout). Review sheet:
`packages/room_kit/tool/blood_marks_sheet_test.dart`.

**Paint and mud** (a tyre that has run through a puddle of paint, or
through mud, and is back on hard ground): Effects, Tyre tracks in paint,
mud and snow. (The `mud` set here is the other thing: the rut a tyre cuts in
muddy ground.)

In Godot:

    var skid: Dictionary = room.get_meta("extras", {})["skidMarks"]
    var set_id = skid["materials"].get(ground_material_name)
    if set_id != null:
        var s: Dictionary = skid["sets"][set_id]
        var tex := load(room_file.get_basename() + s["suffix"])
        var r: Array = s["rects"][wheel_tread]["brake"]["middle"]
        # draw a quad textured with Rect2(r[0], r[1], r[2], r[3]) of tex,
        # tyre_width * s["widthPerTyreWidth"] wide, tyre_width * 2 long

**In Godot** (4.4 and later keep each node's glTF extras as its `extras`
meta):
a switch's link, worked when the player uses it:

    func use(obj: Node3D) -> void:
        var x: Dictionary = obj.get_meta("extras", {})
        for link in x.get("links", []):
            var target := room.find_child(link["node"], true, false)
            var t: Dictionary = target.get_meta("extras", {})
            match link["action"]:
                "toggle": t["state"] = "on" if t["state"] == "off" else "off"
                "unlock": t["state"] = "closed"
                _: pass  # on, off, open, close, lock: set that state
            target.set_meta("extras", t)
            print(obj.name, " ", link["action"], " ", target.name, ": ", t["state"])

(For doors and containers, `toggle` swings between `closed` and `open`;
show a door open by turning `door_<id>` `openAngle` about Y, a lid by
its part's `openAngle` about its `axis`.)

### Track kit

What a racing or demolition game needs of a room's race tracks (see Race
tracks for the design), in the .glb's file extras (`packages/room_kit/lib/src/tracks.dart`
`trackGameData`, `glb_export.dart`; checked by
`packages/room_kit/test/tracks_test.dart`, which exports the sample
circuit and reads every item back, and
`apps/character_creator/test/room_track_test.dart`, which rolls every
Car Creator body over every piece). Points are `[x, y, z]` metres in room
space (+Y up, the room's front +Z), on the track's surface; `s` is metres
along its middle line from the start line; `forward` is a level unit
`[x, 0, z]`; `yaw` is degrees about +Y (0 = +Z, 90 = +X, as a car's
.glb faces +Z).

**`extras.tracks`**: one entry a track:

| Key | Value |
|-----|-------|
| `id`, `node` | the track's id and its group node (`track_<id>`) |
| `closed`, `joined` | a loop; whether its ends really meet (within 1 m and 3°) |
| `laps` | laps of a race (1 on a stage) |
| `length` | metres round (a loop) or start to end |
| `ends` | `{gap, turn}`: how far apart its ends are (metres, degrees) |
| `surface`, `skidSet` | its ground and the skid marks set that ground takes (see Skid marks; slush under snow) |
| `width` | its width at the start |
| `start` | the start line: `s`, `centre`, `left`, `right` (its ends at the track's edges), `forward`, `width`, and `gantry` (when it has one: `node`, `clearance` (5 m under the beam), `legs` (each leg's foot middle), `legSize` `[x, y, z]` (a box: the legs' collision), `banner`) |
| `finish` | the finish line, as `start` (on a loop the same line) |
| `grid` | the start grid: `[{slot, s, position, forward, yaw}]`, two abreast in rows 6 m apart, staggered, behind the start line (slot 0 at the front) |
| `checkpoints` | in race order: `[{index, s, centre, left, right, forward, width}]`, a line across the track (`left` to `right`) at each piece's start, no more than 40 m apart and never over a jump's gap; index 0 is the start line. A car has passed one when it crosses it going `forward`; a lap is every checkpoint in order then the finish |
| `centreLine` | `{spacing: 2, points}`: the middle line every 2 m |
| `racingLine` | `{spacing, points, offsets}`: a driving line every `spacing` m (the line that bends least, wide into a corner, clipping its inside and wide out, staying 1.2 m inside the edges); `offsets` is metres right of the middle line at each point. For AI drivers |
| `respawns` | `[{index, s, position, forward, yaw}]`: every 12 m on the middle line, never on a jump: where a car that left the track or fell goes back (the last one it passed) |
| `boostZones` | `[{piece, node, from, to, left, right, forward}]`: each pad's stretch (`from`-`to` in `s`) and its two edges as points along it (`left`, `right`): a car between them is boosted `forward`. `node` is the pad's mesh |
| `rampZones` | each ramp (`kind: ramp`: `rise`, `steepest` degrees) and jump (`kind: jump`: `height`, `lip` (the kicker's top), `launchAngle` (degrees), `gap` `[from, to]` in `s` (no surface between), `landing` (where the landing starts)), with `piece`, `from`, `to`, `left`, `right` (its edges), `forward` |
| `barriers` | the collision lines: `[{side, style, solid, height, thickness, from, to, points}]`, one a run of one style on one side; `points` along its foot, the barrier's middle (`solid: false`: marker posts, drive-through) |
| `pieces` | each piece as in the design with `index`, `from`, `to` (`s`) and `bankLaid` (its banking as laid, degrees, + the left edge up) |

**`extras.breakables`**: `[{node, object, kind, speed, blast?}]` for each
object in the room that breaks: `kind` is `knocks` (knocked over or sent
flying whole: a cone, a tyre wall, a marker post), `smashes` (breaks into
pieces: a crate, a chevron board) or `explodes` (an explosive barrel:
`blast` is the radius in metres); `speed` is the impact speed (m/s) that
does it. The same is on the object's node as `extras.logic.breaks`. What
`knocks` flies whole: it is its own only piece. What `smashes` or
`explodes` says what it comes apart into (below); how hard its pieces are
thrown, and any fire, is the game's. Fence panels add `stages`,
`pieces`, `mass` and `fence` (see Fences that break).

**What it breaks into** (`packages/room_kit/lib/src/break_pieces.dart`,
`break_build.dart`; checked by
`packages/room_kit/test/break_pieces_test.dart` for every such object in
every colourway): the wooden crates (`tkCrate`, `crate`), the crate of
fruit (`hlFruitCrate`), the crate table (`wcCrateTable`), the loaded
pallet (`dgPallet`), the barrels (`vgBarrel`, `tkBarrel`), the plastic
crates (`skCratePink`, `skCrateLime`, `skCratePurple`), the chevron
boards, the tall urn (`hlUrn`) and the glass bottles (`sdGlass`,
`tvBottles`) and the power core (`lbPowerCore`, below) carry, in
`breakables` and in `logic.breaks`:

```
"mass": 30,
"pieces": [{"object": "tkCrate", "what": "board",
            "at": [0, 0.645, 0.43], "centre": [0, 0.645, 0.43], "yaw": 0,
            "mass": 2.4, "goneIn": [],
            "node": "breakpiece_tkCrate_red_7"}, ...],
"effect": {"effect": "debris_wood", "at": [0, 0.45, 0]}
```

The pieces are cut out of the thing's own model in the colourway and look
it has here, with a back and broken edges, so they have its colours and
textures and together fill its place exactly. `what` is `board`, `lid`,
`base`, `stave`, `sheet` (a steel drum's), `shard`, `neck`, `foot`,
`post`, `cloth`, `fruit`, `carton`, `packet`, `plate`, `bar` or `ring`. Each is a hidden node of
its own (`node`) under `break_pieces` (`extras: {visible: false,
breakPieces: true}`; each piece's `extras: {breakPiece, what, colourway,
look?}`), one set for each colourway and look in the room, its origin its
middle. (A world has them once, in `pieces.glb`.)

A game, when the thing takes a hit of `speed`: hides its node, puts a
copy of each piece's `node` at `at` (the thing's own space, metres, so
turned as it is), throws them out from the hit by `mass`, and fades them
out when they have lain a while. Each is one to a few small meshes; a
whole set is 250 to 1,750 triangles, 4 to 20 pieces: a game on a phone
can drop the smallest by `mass`. `effect` is the Effects screen's effect
that goes with it (`debris_wood`, `debris_metal`, `debris_plastic` or
`debris_glass`), played once at `at`, in `tint` if there is one.

**The power core** (`lbPowerCore`, 1 m across, 1.24 m tall, four
colourways and its own orange; the Laboratory group) has three states:
`on` (lit), `off` and `broken`. Both the whole core (`<id>_state_off+on`)
and what is left of it (`<id>_state_broken`: a jagged stump of its glass
and the bars' torn ends) are in the file, on a base that is always there.
Lit, each glowing part shows itself, else its dark copy (`<name>_off`).
Its `breaks` is `explodes` (`blast` 3) with one of the `stages` a fence
has: `{"state": "broken", "speed": 5, "from": ["off", "on"]}`. So when it
goes, a game does not hide it: it sets its state to `broken`, throws
copies of its 19 pieces (`goneIn: ["broken"]`: the cap in four plates, the
glass in shards, four bars, three rings) and puts its light out. Its
`solids` are the whole core's; broken, its base stands 0.3 m high. What
lights it, and how many hits it takes, is the game's.

**Track props** (Room Creator objects, group Track; each with 4
colourways): `tkTyreWall` (a stack of tyres, knocks), `tkJersey` (a
concrete wall section, does not break), `tkChevronR` / `tkChevronL`
(chevron boards, smash; facing +Z, their chevrons pointing to the
driver's right (+X) or left (-X) as they face them), `tkMarkerPost` (knocks), `tkBarrel` (an explosive
barrel, explodes), `tkCrate` (smashes); the street cone `sfCone` knocks.
The sample "Track kit circuit" (`trackSample`) is a 258 m loop with every
piece kind and an arena corner of barrels, crates and tyre walls.

### Arenas

A place for a derby: a floor closed in by banked sides that throw cars
back in, a wall round its rim, gates to come in by
(`packages/room_kit/lib/src/arena.dart` shapes it, `arena_build.dart`
builds its walls and gates, `arena_data.dart` writes the data below;
checked by `packages/room_kit/test/arena_test.dart`, which reads it back
from both samples' .glb and from their tiled world folders, and from a 210 by 170 m bowl in a 300 m world). At
most 4 in an outdoor area up to 100 m a side, more in a world (up to 24). Points, `forward` and `yaw` are as in Track kit; every
point lies on the ground.

The floor, banks and mounds are in the area's terrain, so the ground mesh,
collision, skid marks, wet look, snow and tiles need nothing new.
Mud, dirt and pool paint are ground materials like any other.

**`extras.arenas`** is `{arenas, pieces}`. (A tiled world's map file has the
same; the chunks themselves are in its `pieces.glb`.)
`arenas` is one entry an arena:

| Key | Value |
|-----|-------|
| `id`, `outline`, `closed` | its id; its shape (`oval`, `stadium`, `box`, `octagon`, `kidney`, `peanut`, `drawn`); always a closed line |
| `centre`, `around`, `level` | the middle of its floor; metres round the floor's edge; the floor's height |
| `surface`, `skidSet` | the floor's ground and the skid marks set it takes |
| `bankSurface`, `bankSkidSet` | the same for the banks |
| `edge`, `crest`, `limit` | three closed lines of points round it: where the floor ends and the bank begins, the top of the bank, and the outer side of its flat top. **A car past `limit` is out of the arena** |
| `bank` | `{height, width, steepest}` (metres, metres, degrees) |
| `rim` | the flat top of the bank: `{road, surface, skidSet, width, line}`: `road` true where it has a ground of its own to drive round on; `line` the closed line down its middle |
| `drops` | `[{index, centre, left, right, forward, yaw, width, height}]`: where the rim is open (no wall), to drop in off it or drive out over it: `forward` goes in; `height` is the rim's height there over the floor (less than the bank's where it is lowered) |
| `walls` | the collision lines: `[{style, solid, breaks, height, thickness, closed, points, nodes}]`, one a run between two gates or openings; `points` along its foot, the wall's middle; `nodes` its pieces in order; `breaks`: whether those pieces can be knocked away (big tyres can, concrete cannot) |
| `gates` | `[{index, centre, left, right, forward, yaw, width, outside, inside, arch?, shut?}]`: `forward` drives in; `outside` and `inside` are the ends of the way through; `arch` is its arch's node, `shut` the nodes of its wire gate: hide them, and leave out their collision, to open it |
| `middle` | `{kind (none, mound, table, ridge, crater), radius, height}` (a crater's height is below 0) |
| `starts` | `[{slot, position, forward, yaw}]`: places round the floor facing its middle, clear of everything standing on it (2 to 24 asked for; fewer when no more fit) |
| `respawns` | `[{index, position, forward, yaw}]`: where a car that got out or fell comes back, facing in: use the nearest free one |
| `breakables` | the nodes of the arena's own pieces that break; how is in `extras.breakables` and each node's `logic.breaks`, as for any object |

**Nodes**: `obj_<arena>_wall_<n>`, `obj_<arena>_arch_<gate>` and
`obj_<arena>_shut_<gate>_<n>`, objects as any other. `arena_pieces`
(`visible: false`) holds the loose chunks a wall throws, one each a
colourway, `arenapiece_<object>_<colourway>`, and `extras.arenas.pieces`
lists them: copy one to throw it. In a tiled world they are in
`pieces.glb`.

**Objects** (group Arena; each with colourways): `arTyres` (a stretch of
two-high tractor tyres, knocks, chunks `arTyre`), `arTyre` (one, knocks),
`arBlocks` (concrete blocks, does not break), `arArch` (a gate's arch),
`arTower` (a floodlight tower; a light: on, off, broken) and `arRamp` (a
flat-topped ramp jumped from any of its four sides: four entries in
`extras.ramps`, `side` 0 to 3).

**Grounds**: `phMud` (wet mud), `phPoolAqua`, `phPoolCream`, `phPoolCoral`
(worn pool paint), for any area.

**Left to the game**: laps, scoring, who is out, how hard a wall pushes
back, and people watching.

Samples: `samples/banger_ground.room.json` (`bangerSample`: an oval 60 x 44 m
of dirt and mud, two gates, big tyres, a flat-topped jump, six floodlight
towers, wrecked cars outside) and `samples/drained_pool.room.json`
(`drainedPoolSample`: an empty kidney-shaped swimming pool 62 x 40 m and 3 m
deep in the desert, three gates, painted blocks, a four-way ramp).

### Sky tracks

A track, or any of its pieces, can run in the air (`floats`, see Race
tracks; `packages/room_kit/lib/src/sky_tracks.dart`,
`sky_track_build.dart`; checked by
`packages/room_kit/test/sky_tracks_test.dart`, which reads the .glb and a
world's tiles back). Everything in Track kit above is the same up there:
the checkpoints, racing line, grid, boosts and barrier lines are on the
deck. A track's entry in `extras.tracks` (and in a world's map file) also
has:

| Key | Value |
|-----|-------|
| `sky` | only when some of it floats: `look`, `colours` (`deck`, `second`, `edge`, `#RRGGBB`), `lights`, `support`, `deckDepth` (metres from the surface to its underside), and the three below |
| `sky.stretches` | each run in the air: `pieces`, `from`, `to` (`s`), `lowest`, `highest` (the surface's height), `overLand` (the most it is over the land) |
| `sky.openEdges` | where a car can drive off: `[{side, from, to, points}]`, `points` along the deck's rim. No barrier stands there. Put a wall along them if the game wants none to fall |
| `sky.supports` | what stands under or beside it: `[{kind, s, side?, position, top, radius?}]`; `pylon` and `mast`: `position` is the foot, up to `top` (a post to collide with); `balloon`: `position` is its middle |
| `respawns[].fallY` | on a floating stretch: a car lower than this has fallen off; put it back at that respawn's `position` and `yaw` |

Its nodes, in the track's group, each `extras`: `track`, `trackPart`,
`floats: true`:

| Node | What |
|------|------|
| `track_<id>_sky_surface_<material>` | the road to drive on (`trackPart: surface`), with its kerbs and lines in `..._sky_paint_...` (`paint`). See-through plastic's surface node is its underside too |
| `track_<id>_sky_deck_<material>` | its rim, sides, underside and ribs (`deck`; the rim is `skyRim`, 0.5 m, wide past the track's edge) |
| `track_<id>_sky_lights` | the lit edges (`edgeLights`, unlit `glow`): hide them or change their colour at any time |
| `track_<id>_sky_glow` | the light round them (`edgeGlow`, additive `halo`): faint by day, strong in the dusk and night files |
| `track_<id>_sky_supports`, `_sky_clouds`, `_sky_snow` | pylons, balloons or masts; the clouds (unlit, in that time of day's colours); snow along its rims under snow. Each can be hidden; none is part of the road |

The see-through deck's material is `trackclear` (`alphaMode: BLEND`, two
sided, coloured by its corners); `extras.clear` holds how engine3d draws
it (`tint`, `cover`, `edge`, `shine`). For collision use the surface
nodes, not their pictures. In a tiled world the deck is cut at the tile
lines like a road. The sample is "Sky track" (`skyTrackSample`).
Size: about 45 triangles a metre with balloons and clouds. A closed 3 km lap
(`test/sky_big_test.dart`) is 136,000 triangles: about 10 MB of a whole-area
.glb, or up to 0.7 MB in any one 96 m tile. Without clouds it is 96,000.

### Room object states

Everything an object's state changes in how it looks is in the file
(`packages/room_kit/lib/src/build.dart` `_object`, `glb_export.dart`;
checked by `packages/room_kit/test/room_states_test.dart`):

- **Looks.** An object with a swap (`flags.alt`) or more looks
  (`flags.look` 1, 2...) carries every look. Look `n` is 0 the original,
  1 the swap, 2... the more looks. Parts the same in every look sit where
  they always did; the parts a look adds or paints its own way (a topping,
  a hot dog's bun, a TV's snow) are under a node `<id>_look_<n>` (in the
  body, or in the moving part they belong to; a moving part's plain blocks
  of a look are `<id>_<part>_plain`), `extras: {look, shownWhen: {alt,
  look}}`. The looks not shown now are hidden (`KHR_node_visibility`
  `visible: false`, `extras.visible: false`; not in `triangles`,
  `vertices` or the size). To switch: show the object's `<id>_look_<n>`
  nodes of the look wanted, hide the rest. The toaster (`hmToaster`) has
  three: 0 the toast down (its wires glowing), 1 popped up, 2 empty. Its
  slices are the item `toast`'s size: to have one taken, show look 2 and
  stand the item where it was (its middle, popped up, 0.188 m over the
  toaster's foot, 0.03 m in front of or behind its middle).
- **Glow.** Each glow part is two nodes side by side. `<id>_glow` (a
  ride's bulbs too) is the part lit up: material `glow[:<id>]` (unlit,
  full light), `extras: {glow: true, glowIn: [states], materials: {on,
  off}, materialOn, materialOff}`; shown in the states in `glowIn` (`on`,
  a TV's `static`, a ride `running`). `<id>_glow_off` is the same part
  dark, as the Creator draws a light that is off (its dim shade, lit by
  the room's light): the shade and the light baked into its `COLOR_0`
  like every other part, the plain `objects` material or its texture's
  `tex:<id>`; `extras: {glowOff: true, glowIn}`; shown in the other
  states (`off`, `broken`). The file has the one its object starts in
  shown and the other hidden (`KHR_node_visibility`, `extras.visible:
  false`). To switch: show the `_glow` nodes when the state is in
  `glowIn`, else their `_glow_off` nodes. (`materialOff`, `dim[:<id>]`,
  is the old way, a flat dark tint without the room's light: kept for
  readers made before.)
- **Parts of some states only.** Parts shown in some states only (an
  arcade cabinet's cracked dead screen while `broken`) are under a node
  `<id>_state_<states>` (the states joined by `+`), `extras: {shownIn:
  [states]}`, hidden in the others as the looks are. To switch: show the
  object's `<id>_state_*` nodes whose `shownIn` holds the new state, hide
  the rest.
- **Object `extras.switch`** (when it has any of these): `looks` (each
  `{look, name, flags, node}`: `name` `original`, then the swap's and the
  more looks' names; `flags` to set in `flags` to show it; `node` its
  look nodes' name), `lookNow`, `glowIn`, `openIn` (states its moving part
  stands open in: `open`, `empty`; open it by its `openAngle`/`slide`),
  `runningIn` (a ride: `running`), `stateParts` (each `{node, shownIn}`:
  its parts of some states only).

#### The slim corded phone

`ctSlimPhone`'s handset and cord are nodes of their own under its object's:
`<id>_handset` (its origin the middle of the handset's back, +Y to the
earpiece, +Z out of its face; `extras`: `comesOff: true`, `earpiece`,
`mouthpiece` and `cordAt`, where the cord joins it, metres in its own
axes; a clear colourway's see-through shell is its child
`<id>_handset_clear`) and `<id>_cord` (its origin where the cord leaves
the phone, `extras.goesWith: handset`). Left alone the phone looks as it
always did. To take the handset off hide both and show the character's
(Everyday moves, On the phone). Test:
`packages/room_kit/test/phone_handset_test.dart`.

In Godot:

    func set_state(obj: Node3D, state: String) -> void:
        var sw: Dictionary = obj.get_meta("extras", {}).get("switch", {})
        var lit: bool = state in sw.get("glowIn", [])
        for n in obj.find_children("*_glow", "", true, false):
            n.visible = lit
        for n in obj.find_children("*_glow_off", "", true, false):
            n.visible = not lit

        for n in obj.find_children("*_state_*", "", true, false):
            n.visible = state in n.get_meta("extras", {}).get("shownIn", [])

    func set_look(obj: Node3D, look: int) -> void:
        for n in obj.find_children("*_look_*", "", true, false):
            n.visible = n.get_meta("extras", {}).get("look", -1) == look

### Dungeon workings

The things a player uses or avoids in a dungeon: 24 objects, ids `dw...`,
group `Dungeon` (room_kit's `dungeonWorkings`,
`packages/room_kit/lib/src/dungeon_workings.dart`; checked by
`packages/room_kit/test/dungeon_workings_test.dart`, which exports each one
and reads its finishes, states and moving parts back). Each is an ordinary
object in the room's `.glb`: `obj_<id>`, its type in `extras.object`, its
`state` and `states`, its tags in `extras.logic`, everything in "Room object
states" above. They can stand in any room, not only a dungeon.

Mount `floor`: y = 0 is the floor, the object's middle over its node. `wall`:
the node is at the foot of the wall, on its face, +Z out into the room.
`ceiling`: the node is on the ceiling, the thing hangs down from it.
Footprint is width x depth in cells of 0.5 m, before its `turn`.

**The pieces.** The first state is the one a new one starts in, but for the
flame jet, torch and brazier, which start `on`.

| `object` | What it is | Mount | Cells | `states` | Moving node |
|----------|------------|-------|-------|----------|-------------|
| `dwWallLever` | Wall lever | wall | 1 x 1 | `off`, `on` | `<id>_lever` |
| `dwFloorLever` | Floor lever | floor | 1 x 1 | `off`, `on` | `<id>_lever` |
| `dwPlate` | Pressure plate | floor | 2 x 2 | `up`, `down` | `<id>_plate` |
| `dwCrystalSwitch` | Crystal switch: its crystal glows while `on` | floor | 1 x 1 | `off`, `on` | none |
| `dwPushBlock` | Push block, a metre cube of stone | floor | 2 x 2 | none | `<id>_block` |
| `dwPushCrate` | Push crate, the same size | floor | 2 x 2 | none | `<id>_block` |
| `dwPortcullis` | Portcullis in its stone frame | floor | 3 x 1 | `closed`, `open` | `<id>_gate` |
| `dwCellDoor` | Barred cell door in its metal frame | floor | 3 x 1 | `closed`, `open`, `locked` | `<id>_door` |
| `dwStoneDoor` | Sliding stone door in its frame | floor | 3 x 1 | `closed`, `open` | `<id>_slab` |
| `dwHatch` | Floor hatch, a ladder's top under its lid | floor | 2 x 2 | `closed`, `open` | `<id>_lid` |
| `dwLadder` | Wall ladder, 2.5 m | wall | 1 x 1 | none | none |
| `dwPlatform` | Moving platform over its base | floor | 2 x 2 | `low`, `high` | `<id>_platform` |
| `dwCrackedWall` | Cracked wall between two piers; `broken`, a gap with a low heap in it | floor | 3 x 1 | `whole`, `broken` | none: parts by state |
| `dwSpikes` | Spike floor | floor | 2 x 2 | `up`, `down` | `<id>_spikes` |
| `dwBlade` | Swinging blade on its frame | floor | 4 x 2 | `still`, `swinging` | `<id>_blade` |
| `dwDartSlot` | Dart slot, three darts | wall | 1 x 1 | `ready`, `fired` | `<id>_darts` |
| `dwFlameJet` | Flame jet: its flame shows while `on` | floor | 1 x 1 | `off`, `on` | none |
| `dwCrumbleTile` | Crumbling tile in its rim | floor | 2 x 2 | `whole`, `shaking`, `fallen` | `<id>_tile` |
| `dwWarpPlate` | Warp plate: its core and posts glow while `on` | floor | 2 x 2 | `off`, `on` | none |
| `dwTorch` | Wall torch: its flame shows while `on` | wall | 1 x 1 | `off`, `on`, `broken` | none |
| `dwBrazier` | Brazier: its fire shows while `on` | floor | 2 x 2 | `off`, `on`, `broken` | none |
| `dwCage` | Hanging cage on its chain | ceiling | 2 x 2 | `up`, `down` | `<id>_cage` |
| `dwWinch` | Chain winch | floor | 2 x 1 | `stopped`, `turning` | `<id>_drum` |
| `dwAltar` | Item altar | floor | 2 x 2 | `empty`, `holding` | none |

The ways through are 2.1 m high, as every door is, and 1 m wide (the broken
wall 0.76 m at its narrowest). Every body fits as it comes (the tallest,
`lean`, stands 1.86 m); one with height, legs and head all at their most is
2.36 m and does not.

**What moves, and how far.** A moving node is a child of `obj_<id>`, standing
on its `pivot` (object space, metres). Its `extras`: `moves` (its name
without the id), `pivot`, then `axis` and `openAngle` (radians) if it turns
or `slide` (`[x, y, z]` metres) if it slides, each the whole travel, and
`at`: where along that travel each state is (0 at its `pivot`, unturned, 1
the whole travel).

| `object` | `pivot` | Whole travel | `at` | Other keys |
|----------|---------|--------------|------|------------|
| `dwWallLever` | `[0, 1.2, 0.13]` | `openAngle` 1.9, `axis` x: the arm swings down | `off` 0, `on` 1 | |
| `dwFloorLever` | `[0, 0.27, 0]` | `openAngle` 0.7, `axis` x: from leaning back to leaning forward (+Z) | `off` 0, `on` 1 | |
| `dwPlate` | `[0, 0.016, 0]` | `slide` `[0, -0.04, 0]` | `up` 0, `down` 1 | |
| `dwPushBlock`, `dwPushCrate` | `[0, 0, 0]` | `slide` `[0, 0, 1]`: one push | none | `pushed: true`, `step: 1` (metres a push), `any: 'x or z, either way'` |
| `dwPortcullis` | `[0, 0, 0]` | `slide` `[0, 2.1, 0]`: up through its lintel, clear of the way | `closed` 0, `open` 1 | |
| `dwCellDoor` | `[-0.5, 0, 0]` | `openAngle` -1.6, `axis` y: out toward +Z on its left hinges | `closed` 0, `open` 1, `locked` 0 | |
| `dwStoneDoor` | `[0, 0, 0]` | `slide` `[0, -2.06, 0]`: down into the floor | `closed` 0, `open` 1 | |
| `dwHatch` | `[0, 0.082, -0.36]` | `openAngle` -1.75, `axis` x: the lid's front edge lifts, up and over its back hinge | `closed` 0, `open` 1 | `climb: 'down'` |
| `dwPlatform` | `[0, 0.2, 0]` | `slide` `[0, 2, 0]` | `low` 0, `high` 1 | `carries: true`, `any: 'a game may slide it any way'` |
| `dwSpikes` | `[0, 0, 0]` | `slide` `[0, -0.5, 0]` | `up` 0, `down` 1 | `hazard: 'spikes'` |
| `dwBlade` | `[0, 2.38, 0.22]` | `openAngle` 0.95, `axis` z: from hanging straight to one end of its swing | `still` 0, `swinging` 1 | `hazard: 'blade'`, `swings: 'both ways from the middle'` |
| `dwDartSlot` | `[0, 1.2, 0.1]` | `slide` `[0, 0, 6]`: how far the darts fly, straight out | `ready` 0, `fired` 1 | `hazard: 'darts'` |
| `dwCrumbleTile` | `[0, 0, 0]` | `slide` `[0, -3, 0]` | `whole` 0, `shaking` 0, `fallen` 1 | `hazard: 'fall'` |
| `dwCage` | `[0, -0.04, 0]` | `slide` `[0, -0.9, 0]`: let down on its chain | `up` 0, `down` 1 | `holds: 'a prisoner or a prize'` |
| `dwWinch` | `[0, 0.55, 0]` | `openAngle` 6.2832, `axis` x: one whole turn | `stopped` 0, `turning` 1 | `turns: 'on and on'` |

**A gate, a door or a hatch is in the file as its `state` says**
(`dwPortcullis`, `dwCellDoor`, `dwStoneDoor`, `dwHatch`): one set to `open`
stands open in the Room Creator and in the `.glb`, its node already moved
or turned. `pivot`, `slide`, `axis` and `openAngle` are always those from
shut, so pose it from `pivot` as below, never from where the node now is:
the same code opens and shuts it whichever way it was saved. It and its
frame are whole in the file, no face left out where one covers the other
(checked by `packages/room_kit/test/open_state_test.dart`). The light in its
`COLOR_0` is that of the state it was saved in.

**The other moving parts are in the file at 0, whatever `state` the object
is in** (levers, plate, platform, spikes, blade, darts, tile, cage, winch),
and the Room Creator does not move them either. The game poses them, on
loading the room too.

**To drive one**: with `t` = `at[state]` (or anything from 0 to 1 on the way),
the node turns by `openAngle` x `t` about `axis`, or stands at `pivot` +
`slide` x `t`; both in the object's own space, about the pivot it already
stands on. In Godot, beside `set_state` above:

    func pose_part(part: Node3D, t: float) -> void:
        var x: Dictionary = part.get_meta("extras", {})
        if x.has("axis"):
            var a: Array = x["axis"]
            part.quaternion = Quaternion(Vector3(a[0], a[1], a[2]), x["openAngle"] * t)
        if x.has("slide"):
            var p: Array = x["pivot"]
            var s: Array = x["slide"]
            part.position = Vector3(p[0], p[1], p[2]) + Vector3(s[0], s[1], s[2]) * t

    func pose_state(obj: Node3D, state: String) -> void:
        for n in obj.find_children("*", "Node3D", true, false):
            var at: Dictionary = n.get_meta("extras", {}).get("at", {})
            if at.has(state):
                pose_part(n, at[state])

Those that are not simply 0 to 1:

- The blade swings both ways: `t` goes from 1 to -1 and back while it is
  `swinging`.
- The winch's drum turns on and on: `t` keeps growing while it is `turning`.
- A push block or crate goes `step` metres a push along x or z, either way,
  from where it now is; it has no states and no `at`. Its `slide` is one of
  the four pushes. Nothing of it stays behind: a game may move `obj_<id>`
  itself instead.
- The platform's `slide` is a lift of 2 m; a game may send it along any path.
  Its base stays on the floor.
  (One that moves by itself, any size: "Moving platforms", below.)
- The dart slot's three darts are one node; pose it back to 0 to load it
  again.
- What slides down (the stone door, the spikes, the
  tile) goes under y = 0: the floor hides it, but in a room above another
  it shows below, so there hide the node once it is down.
- The cracked wall does not move: its stretch is under `<id>_state_whole`, the
  heap it leaves under `<id>_state_broken` (`shownIn`, as above), each with
  its four finishes inside. The piers and the bits at its foot stay. The file
  has no flying pieces, no `logic.breaks`, and it is not in
  `extras.breakables` (those are what a car knocks down).
- The hatch's shaft is a dark square at floor level, not a hole. `climb:
  'down'` says that it leads down. The wall ladder has no extras of its own
  for climbing: know it by its `object`.

**The four finishes** are the object's looks: one shape, each in the stone,
metal, trim and wood of one dungeon kind. All four are in every file, the
ones not shown hidden.

| Look | For | `switch.looks` name | `flags` | Nodes |
|------|-----|---------------------|---------|-------|
| 0 | `cave` | `original` | `{alt: false, look: 0}` | `<id>_look_0` |
| 1 | `ruin` | `Ruin finish` | `{alt: true, look: 0}` | `<id>_look_1` |
| 2 | `sewer` | `Sewer finish` | `{alt: false, look: 1}` | `<id>_look_2` |
| 3 | `factory` | `Factory finish` | `{alt: false, look: 2}` | `<id>_look_3` |

`switch.lookNow` is the one shown. There is more than one node of a name (the
body's, one inside the moving part, one inside each state's node, one for what
glows): show every
`<id>_look_<n>` of the look wanted and hide the rest, as `set_look` above
does. A flame is the same in all four, so it is under no look node.

**Light and glow** follow the state rules above.

- The flame jet, torch and brazier are lights (`logic.light`, points in object
  space): the jet `glow` `[0, 0.9, 0]`, `colour` `#FF9A40`, `range` 5; the torch
  `[0, 1.95, 0.3]`, `#FFA850`, 6; the brazier `[0, 1.3, 0]`, `#FFA850`, 7. Their
  flame is under `<id>_state_on` (`shownIn: ['on']`), a still shape: a flicker
  is the game's. `off` and `broken` look the same: no flame.
- The crystal switch and the warp plate glow while `on` (`glowIn: ['on']`,
  `<id>_glow` and `<id>_glow_off`). They are not lights: no `logic.light`.
- The altar's square, the platform's two cores and the stone door's gem are
  bright paint, not lights: they look the same in every state.

**The rest of what they say**

- Triggers (`logic.trigger`, `when: 'use'`): the two levers `kind: 'lever'`,
  the pressure plate `'button'`, the crystal switch and the warp plate
  `'switch'`. They work what they are linked to (`links`, see Room logic).
  `toggle` steps a target between the first two of its `states`: `closed` and
  `open` on a gate, `up` and `down` on the spikes, `whole` and `shaking` on
  the tile.
- The altar's `logic.surface.top` is 1.0: the thing it holds stands 1 m up, over
  the object's middle. `empty` and `holding` change nothing in how it looks.
- `shaking` on the crumbling tile has no pose of its own (`at` 0): the shake is
  the game's.

**The game decides** how fast anything moves, what a trap hurts and how much,
what a switch opens, what may push a block and where it stops, when a tile
shakes and falls and whether it comes back, what breaks the cracked wall, where
a hatch, a ladder or a warp plate leads, and what blocks the way in each
state.

### Guardrails that break

Every guardrail along a street, every bridge's parapet, and every
guardrail, concrete wall and wooden fence along a race track can break a
section at a time, so a car can go through it and over the edge. The rails
stay one light mesh a street (one a track and material); the file says
which of its triangles are each section's.

**The file extras `railRuns`** (missing: none of them):
`{runs, sectionLength, kinds, pieces}`. `runs`: one for each unbroken length
of rail along one side:

| Key | What it is |
|---|---|
| `id`, `kind` | `guardrail` (with the bridge's parapet behind it, where there is one) `parapet` (a bridge's wall with no rail in front) or `viaduct` (a viaduct's barrier); on a track `guardrail`, `concrete` or `fence` |
| `along`, `street` or `track`, `side` | `street` or `track`, its id, and which side of the way it is laid |
| `node` | a guardrail's mesh node, `street_rails_<street>` (a parapet's sections name their own) |
| `solid` | the wall to give each section: `{height, thickness}`, from its line's height up and out away from the road |
| `colour` | a guardrail's steel; tint its material and the pieces' alike for another |
| `ring` | `true`: it goes right round a track and meets itself |
| `count`, `sections` | how many there are, and each in order |

Each of `sections` is about 4 m, from post to post (a run's last one 2 to
6 m, or all of a shorter run):

| Key | What it is |
|---|---|
| `id`, `index`, `prev`, `next` | its name, its place in the run, and the sections at its `from` and `to` ends (null at the run's end) |
| `from`, `to`, `line`, `length` | its two ends at the rail's foot (metres), the points it bends at between them (`line`, only on a curve or a crest), and how long it is straight across |
| `yaw`, `front` | how far to turn a piece about +Y so its +x runs from `from` to `to` and its +z faces the road; the way it faces |
| `open`, `behind`, `drop` | `open: true`: nothing solid within 4 m behind it at the car's height (what is well below the edge does not count). Else `behind` names what is (nodes, another rail's section by its `id`, or `land` that stands higher than the road). `drop`: how far below its foot the lowest ground there is (metres) |
| `triangles` | its own triangles in its node's mesh: `[first, count]` (its indices are `first * 3` to `(first + count) * 3`). A guardrail's beam; its posts have theirs |
| `posts` | a guardrail's posts: `{at, height, triangles, middle?}`, `at` on the ground, `middle: true` for one that is not at the section's end |
| `lamps` | on a viaduct, the lamps set in this section of its barrier: `[{node, triangles}]`, their boxes and their lit and dark faces: hide them with it (its light too) |
| `parapet` | on a bridge, the wall behind it: `[{kind, node, triangles, lamps?}]`, `kind` `parapet` or `viaduct`. Give the wall no collision shape of its own from `roads`: this section stands for both |

**`kinds`**, by a run's `kind`: `stages` (`[{state, speed}]`: a hit this
fast into it, in m/s across the rail, takes it to `state`; it only gets
worse) and `states`, what each looks like: `solid` (does it still stop a
car), `hide` (which of its triangles: `beam`, `middlePosts`, `posts`, a wall's
`section`, or its `lamps`), `show` (`[{piece, at}]`: a piece at the `section`, or
one at each of those posts), `loose` (`[{piece, count}]`: pieces to throw)
and `parapet: broken` (the wall behind it goes to its own `broken`).
A guardrail goes `bent` (still holds), `torn` (a gap a car goes through),
`gone`; a parapet goes `broken`. A track's concrete wall does not tear: it is
`shifted` back in one length, then `loose`, a 2.4 tonne block to throw. A
wooden fence goes `broken`, splintered. Tyre walls and marker posts are not in
`railRuns`.

**`pieces`**: each piece's hidden node (under `rail_pieces`, once in the
file) and its data. One with a `length` that goes at a `section` runs along
+x from its own (0, 0, 0): put it at `from`, turned `yaw`, stretched
`section.length / length` along x, and add `x / length * (to.y - from.y)`
to its heights on a slope (posts stay upright). `railpiece_parapet_broken`
(a viaduct's: `railpiece_viaduct_broken`) goes at a parapet's own `from`; behind a guardrail, 0.3 m out from the
rail's (against `front`). `railpiece_post_bent` is 1 m tall: stretch it to
the post's `height`. A `loose` one has its middle at (0, 0, 0) and a `mass`
(kg).

```gdscript
# Hide some triangles of a mesh (a copy of its index list, once a break).
func hide(indices: PackedInt32Array, r: Array) -> void:
    for i in range(int(r[0]) * 3, int(r[0] + r[1]) * 3):
        indices[i] = indices[int(r[0]) * 3]   # no area: nothing is drawn
```

The deck under a parapet is whole, so nothing opens in the road. A street's
`railGaps` leave its edge open from the start. Fences and closed roads have
their own (below). Checked by `packages/room_kit/test/rails_test.dart`,
which reads every section's triangles back from the files, a world's too.

### Moving platforms

A platform of any size, 1 to 8 m a side, square or round, that moves in one
of twelve ways
(the Room Creator's Platforms page; room_kit's `platforms.dart`,
`platform_motion.dart`, `platform_fit.dart`; checked by
`packages/room_kit/test/platforms_test.dart`, which reads each kind back from
its `.glb`, over a pit too). In rooms and outdoor areas alike. The ready-made **Platform
hall** has one of each to try.

One may hang over a pit too (`pits`; any but one hung in a frame): its top is
measured from the room's floor, its way goes down as far as the pit's floor, and
the pit's sides stop it. **Its top (`rest[1]`) can then be 0, level with the
floor round it (its thickness under the floor), or less, down in the pit**
(`rest: [0, -1.5, 0]`): stand someone on it by `rest` and `solid`, never by
"over the floor". Between it and the pit's edge, and between two side by side,
is a gap of 1 or 2 cm: a character's foot must not fall through that. In a
walled yard (`openSky`) nothing is over it.

Each is an ordinary object of the room (`obj_<id>`: its `state`, finishes and
links as "Dungeon workings" above). Its `extras.object` starts `platform-`;
what a game needs is `extras.motion`:

| Key | What it is |
|-----|------------|
| `kind` | How it moves (below) |
| `node` | The node to move: `<id>_platform`, a child of `obj_<id>`; the origin is the middle of its top |
| `rest` | Where that node stands when its offset is 0: `[0, top, 0]` |
| the kind's numbers | Metres and seconds (below) |
| `way` | The way it goes, as offsets from `rest`, joined by lines (`closed: true`: the last to the first too). To draw it, or to plan jumps; move it by the sums below |
| `phase`, `loop` | Kinds that go by the clock: how far round its loop it starts (0 to 1), and the seconds a round takes |
| `starts` | What sets it off: `clock` (by itself), `rider` (someone standing on it), `switch` (its state set to `on`) |
| `on` | Whether it works as the room starts (also `extras.state`: `on` or `off`) |
| `triggers` | The things linked to it: `[{node, action}]`, `action` as in `extras.logic.links` (`toggle`, `on`, `off`) |
| `solid` | Its box, `min` and `max` from its node: what is stood on and bumped into. It turns with the node (`turn`). `round: true`: the upright cylinder inside that box. The node's own `extras.solids` is the same shape as every other solid is written (Solids) |
| `carries` | `true`: whoever stands on it goes with it |
| `warning` | What it shows before it goes: `look` (`flicker` or `shake`), `seconds`, and `by`, metres a shake goes each way |
| `headroom` | The least room over its top along its way, metres (none: open sky, or 10 m and more). Someone taller will not fit |
| `chains` | `swing`: its two chain nodes and the axis they turn about |
| `throughWalls` | `true`: its way may go through walls and things, as asked for |

Offsets are in the object's own space (+Y up, +Z the way it faces): put on
the node, a child of `obj_<id>`, they turn with it.

The numbers in `extras.motion` are the way it really goes: where a wall, the
ceiling, the floor, a deck, a building, a fence or another thing is in its
way, it stops short, and the file has the shorter one. (One that turns goes all the
way round or, with something in its sweep, not at all: `spin` 0.) (What was asked for is
kept in `extras.design`.) Only one with `throughWalls` goes through. Other
platforms are not looked at: two whose ways cross are kept apart by their
times.

In a Dart game, use `platform_motion.dart` as it is (it needs nothing else):

    final motion = PlatformMotion.fromJson(extras['motion'])!;
    final state = PlatformState(motion);
    // Every step:
    state.on = ...;                      // its state, set by its links
    final now = platformAt(motion, state, dt, ridden);
    node.position = rest + now.offset;   // and now.shake on x and z
    node.turnY = now.turn;               // 0 but for `turn`
    // A rider, in obj_<id>'s space, measured from rest; it faces round too:
    if (ridden) { at = now.carry(at); rider.turnY += now.turned; }

**The same sums for any engine.** `t` counts the seconds it has worked (it
stops while the state is `off`, and the platform with it). For the kinds with
a `loop`, `at = ((t / loop + phase) mod 1) x loop`. `ease(f) = f x f x (3 - 2
x f)`. `ridden`: someone stands on it as the step begins.

| `kind` | Its numbers | Offset from `rest` |
|--------|-------------|--------------------|
| `glide` | `to`, `speed`, `pause` | `go = length(to) / speed`. Waits `pause`, goes `go`, waits `pause`, comes back `go`: `to x ease(f)`, `f` 0 to 1 on the way out, 1 to 0 on the way back |
| `circle` | `radius`, `speed` | `a = 2 pi x at / loop`: `[radius cos a, 0, -radius sin a]`. `rest` is the middle |
| `ride` | `to`, `speed`, `pause` | `along` grows by `dt x speed / length(to)` while ridden, to 1; left for more than `pause` seconds, it shrinks as fast, to 0: `to x ease(along)` |
| `sink` | `depth`, `speed` | `down` grows by `speed x dt` while ridden, to `depth`; else shrinks by `0.6 x speed x dt`, to 0: `[0, -down, 0]` |
| `crumble` | `hold`, `depth`, `fall`, `back` | Stepped on, it shakes for `hold` seconds, still solid; then falls `fall x s x s / 2` (`s`: seconds falling), not solid; at `depth` it is hidden; `back` seconds later it is back at `rest` |
| `spring` | `launch`, `again` | Stays. Ridden, it throws its rider `launch` metres up (a speed of `sqrt(2 x gravity x launch)`, your gravity), then not again for `again` seconds. (A little squash for show: down 0.12 m at once, back up in a sixth of a second) |
| `swing` | `arc`, `period`, `hang` | `a = arc x sin(2 pi x at / period)`: `[hang sin a, hang (1 - cos a), 0]`. It stays level; each chain node turns by `a` about +Z |
| `blink` | `hold`, `back` | Stays. There and solid while `at < hold`, else hidden and not solid. In the last `warning.seconds` it flickers: hidden while `floor(at x 14)` is odd, but still solid |
| `path` | `path`, `speed` | From `[0, 0, 0]` through each of `path` in turn and back, `at x speed` metres along those lines |
| `crush` | `hold`, `depth`, `fall`, `pause`, `speed` | Waits up `hold`; falls `fall x s x s / 2` to `depth`; sits `pause`; winds up at `speed`: `[0, -down, 0]`. It shakes for the last `warning.seconds` of the wait. While it falls it comes down on what is under it |
| `turn` | `about`, `spin`, `stops`, `pause` | `a` is how far the node is turned about +Y (radians, to the left seen from above). `stops` 0: `a = spin x at`. Else `one = 2 pi / stops / abs(spin) + pause`, `i = floor(at / one)`, `f = (at - i x one - pause) / (one - pause)` held between 0 and 1: `a = sign(spin) x 2 pi / stops x (i + ease(f))`. The axis stands at `about`, so with `[x, 0, z] = about` the offset is `[x - (x cos a + z sin a), 0, z - (z cos a - x sin a)]`: `[0, 0, 0]` when it turns on its middle |
| `drop` | `rise`, `time`, `wind` | `on`: `along` grows by `dt / time` to 1, `[0, rise x (1 - along x along), 0]`, solid once down. `off`: `along` shrinks by `dt / wind`, `[0, rise x (1 - along), 0]`. It starts up, `off` |

A shake is `by x sin(67 t)` on x and `by x cos(51 t)` on z, on the picture
only: the solid box stays still. (`crumble`'s `by` grows from 0.4 of it to
all of it.)

**A rider on one that turns** goes round with it: take where they stand from
the node's old place, turn that by how far the platform turned this step, and
add the node's new place. (For every other kind that is the same as adding how
far it moved.) Turn the way they face as much.

**In step order**: move the platforms first, move each rider with its
platform, then move the characters. Take `ridden` from the step before.
A rider on one that falls or goes (`crumble`, `blink`) is not carried once it
is not solid.

The file has each platform where its room starts: at its `phase`, a bridge
hung up. How high a character jumps, what a crusher or a fall does to them,
and what happens to someone between a platform and a wall are the game's.

### Fences that break

Fences that line streets and lots (master list 10j5, step 1:
`packages/room_kit/lib/src/fences.dart` lays them out,
`fence_props.dart` shapes them, `fence_build.dart` puts them in the
area; checked by `packages/room_kit/test/fences_test.dart`, which
builds every fence in every state, checks it stands on the ground, leaves
a car-wide gap when broken and draws in order, lays runs on a curving,
climbing street, round a lot and along drawn points, and reads every item
below back from the exported .glb; sheets:
`apps/character_creator/tool/fence_sheet_test.dart`). They are only the
assets and the data: when a fence breaks, how far bits fly and what a
car feels are the game's.

**Kinds** (catalogue objects, group Fence, 4 colourways each, one muted):
`fcPicket` (a house's picket fence, 2.4 m panels), `fcFarm` (farm post
and rail, 2.8 m), `fcMetal` (steel bars with spear tips, 2.4 m) and
`fcMetalGate` (a steel double gate, 3.2 m, its two posts its own),
`fcChain` (chain-link on steel tube posts, 2.6 m) and `fcChainGate` (a
chain-link double gate, 3.2 m: broken, one leaf torn off and thrown, the
other folded down with its mesh ripped). Each can also be placed on its
own as an ordinary object.

**In the design**: `fenceRuns` (outdoor areas, at most 32): `[{id, kind
(picket|farm|metal|chain), colourway?, street + sides (both|left|right) |
building + yard (metres out from its walls, 0.5-8) + gate | points ([[x,
z] cells], gate)}]`. A street run lines it past its pavement (or its
guardrail), facing the road, following its curves and hills, stopping
where another street meets it, on bridges and at buildings. A lot run
goes round the building and its wings (never through any building:
it stops 0.3 m short of a wall), its way in straight out from its door: the steel
fence's is its gate, the wooden ones leave a 3.2 m opening. A points run
follows its points, a way in in the middle of its longest side when
`gate` is on.

**In the file**: each panel is an object node `obj_<run>_<n>`
(`extras.fence` its run, `fenceIndex`), standing at its middle, turned
along the run, its posts upright and its infill following the ground.
It carries every state; the one shown is `intact`. Its states:
`intact`, `leaning` (dented back: pickets tipped with two knocked
out and two hanging askew, farm rails cracked in
a V with the top rail hanging, steel bowed), `broken` (broken through:
a car-wide gap, jagged stubs left on the posts: snapped pickets and rail
ends, steel bar ends bent back; the gate with one leaf torn off and the
other hanging), `flat` (smashed flat on the ground), plus
`leaningFront` and `flatFront` (the same hit from behind: it falls the
other way), and the gate's `open`. The posts stand in every state. Each
state's parts are under `<node>_state_<states>` with `extras.shownIn`:
switch them as in Room object states (`set_state` below works).

**Two ways to break one** (a game picks; both are in every file):

- **Whole:** swap the panel's state. `extras.breaks.stages` says which
  hit does what: `[{state, speed, from}]`, `speed` the impact (m/s) that
  takes it to `state`, `from` the states it can come from (a fence only
  gets worse: intact → leaning → broken → flat). Pick `leaning`/`flat`
  when the car pushes it the way it faces back (away from `front`),
  `leaningFront`/`flatFront` when it comes from behind.
- **Chunks:** throw it in pieces with physics. `extras.breaks.pieces`:
  `[{object, at, centre, yaw, mass, goneIn, part?}]`, every chunk the
  panel is made of, together the whole panel: its posts (`part:
  post`), and the infill in game-sized chunks (picket: 0.6 m sections of
  rail and pickets; farm: each rail in pieces; steel: 0.6 m sections;
  gate: its two leaves, `part: leaf`). `at` is where the chunk's own
  model sits on the panel (panel space: x along it, +z its front, y up
  from its foot), turned `yaw` degrees about +Y; `centre` is the chunk's
  middle (its centre of mass), `mass` kg. Each chunk's model is a hidden
  node under `fence_pieces` (`extras.visible: false`, `fencePieces:
  true`): `fencepiece_<object>_<colourway|original>`, `extras: {fencePiece,
  colourway, label}`, in the colourway of the runs that use it. To
  break it through: show `broken` and copy the chunks whose `goneIn`
  holds `broken` (the rest are the stubs `broken` keeps) to the panel's
  transform × `at`, then fling them; to smash it apart entirely: hide the
  panel and throw every chunk (a post too, to knock the post out). On a
  slope a panel's infill follows the ground, so the chunks sit a little
  off it there. `extras.breaks.mass` is the infill's weight (posts left
  out).

**`extras.fenceRuns`**: `{runs, pieces}`. `runs`: one each `{id, kind,
object, colourway, along (street|lot|points), street + sides | building +
yard + gate | points, panels, marks}`; `panels` in order: `{node, id,
object, index, from, to (its post feet, room space), length, yaw, along,
front (level units; front faces the road on a street, out from a lot),
posts {from, to} (whether it owns the post at each end: neighbours share
one), prev, next (the panels sharing its posts, null at an end or a way
in), states, state}`. `marks`: combinations that do not work well, for a
game's AI to read rather than for us to fix: `{kind: steep, node, rise,
note}` where a panel's ground climbs more than 1 in 4 (its infill
shears to follow). `pieces`: every chunk node's extras, by node name.

**`extras.breakables`** lists each panel (`{node, object, fence, kind:
smashes, speed, stages, pieces, mass}`); a chunk on its own (placed as an
object) is `kind: knocks`.

In the Room Creator: a street's **Fence along it** and a building's
**Fence round its lot** (see the manual).

### Building walls that break

A building's ground-floor walls can be smashed through (master list
10j5, step 2: `packages/room_kit/lib/src/building_breaks.dart`, with
`building_build.dart` leaving each section's place open in the wall;
checked by `packages/room_kit/test/building_walls_test.dart`, which
builds every building type, checks every section's states, its
car-sized hole, that its chunks make up the whole of it, that the
building keeps no seams and draws no worse than without them, and reads
everything below back from the exported .glb; sheets:
`apps/character_creator/tool/wall_sheet_test.dart`). The same break data
as the fences, so a game reads both the same way. The rest of the
building always stands: nothing above a section falls.

**In the design**: a building's `breakWalls`: `none` (left out of the
file), `front` or `all` (its front, back and sides; not under outside
stairs up its right side). Its wings and terraced houses each break
their own walls.

**Which walls**: on the chosen sides of its ground floor, each stretch of
plain wall at least 2 m wide between its doors and windows (kept 0.12 m
clear of a window's sill, 0.2 m of a door, 0.25 m of a corner), from its
plinth (0.25 m) to 0.35 m under the next floor, is one section (a long
stretch is cut into sections of at most 4.2 m); each shop window's pane
is one too (its frame and mullions stay). Brick, render (brick core),
concrete, timber (siding, boards, logs), corrugated metal and glass.

**In the file**: each section is a node `<building>_break_<side>_<n>`
(side front|back|left|right), in its building's space, under the
building's node. Under it, a node per state, `<section>_state_<state>`
with `extras.shownIn: [state]`, only `intact` shown (the rest
`extras.visible: false` and KHR_node_visibility off); switch them as in
Room object states. Its states:

- `intact`: the wall (or pane) as it was.
- `cracked`: a web of cracks out from where it was hit (a wall's at
  bumper height, about 0.6 m up), the face dented in round it, chips
  knocked off along the cracks showing its core; a pane cracked in a
  spider web, still in its frame.
- `holed`: a car-sized hole punched through (a wall's from its foot,
  at least 1.6 m wide and high: a kei car is 1.5 by 1.5 m; a pane's a
  star of shards round the middle), its broken edges showing the core,
  rubble (or glass) on the ground in front and on the floor inside, and a
  dark room behind it.
- `caved`: all of it gone but jagged stubs at its sides and top, a
  bigger heap of rubble; the dark room behind.

A shop window's pane keeps its night glow: its intact and cracked
states (and the holed one's remaining glass) have a lit twin,
`<section>_<state>_lit` (`state: lit`, `litWhen: true`) beside the dark
glass (`litWhen: false`), as the building's other windows do.

**Two ways to break one** (a game picks; both are in every file):

- **Whole:** swap the section's state. `extras.breaks`: `{kind:
  smashes, speed, stages: [{state, speed, from}], pieces, mass}`, the
  stages `cracked`, `holed`, `caved`, each harder to reach (speeds in
  m/s, by what it is made of: glass 2/4/7, timber and corrugated metal
  4/8/14 and 4/9/16, brick 6/12/20, concrete 8/15/25). A wall only gets
  worse.
- **Chunks:** `extras.breaks.pieces`: `[{object (wallChunk|glassShard),
  at, centre, yaw, mass, goneIn, node}]`, a grid of slabs (about 0.8 m,
  as thick as the wall: brick 0.25 m, concrete 0.25, timber 0.12, metal
  0.06; panes in 0.7 m shards 12 mm thick) that together make up the
  whole section. Each is its own model: the node named `node`, under the
  hidden `<section>_chunks` node, placed where it sits in the wall
  (`at` = `centre`, building space), its mesh centred on itself; `mass`
  kg (brick 1900 kg/m³, concrete 2400, timber 550, metal 600, glass
  2500). `goneIn`: the states it is missing from (`[holed, caved]` for
  the hole's, `[caved]` for the rest of the caved area, `[]` for the
  stubs). To break it: show the state and fling the chunks whose
  `goneIn` holds it, from where they sit; to blow the whole section out,
  hide it and throw every chunk.

`extras.breakWall` on the section: `{side, material (brick|concrete|
timber|sheet metal|glass), finish, glass, bay [along0, up0, along1,
up1] (m, in its wall's frame), origin, along, out (that frame in its
building's space: the foot of the wall's start, along it, out of it),
hole [wide, high], states, state, behind: 'dark room', insideRooms?}`.
`insideRooms` names the rooms made for the building (its doors lead to
them): a game can stand one behind the hole in place of the dark room,
since rooms are their own designs. The building node's extras list its
sections (`breakWalls: [{node, ...breakWall}]`), and `extras.breakables`
lists each (`{node, object: buildingWall, building, kind: smashes, ...}`).

**Marks** (`breakMarks` on the building node, for a game's AI to read
rather than for us to fix): `noBreakWalls` (a dome, half-dome, cone
dome, round tower, arch hut or walled compound: curved or solid walls,
nothing breaks), `noBay` (a side with no stretch of plain wall 2 m
wide), `timberOverHole` (its timber framing stays over a hole) and
`deck` (rubble in front of its front lies on its deck).

In the Room Creator: a building's **Walls that break** (see the manual).

### Ramps, closed roads and shortcuts

Ramps to jump, roads closed by things a car smashes through, and
shortcuts off the roads (master list 10j5, step 3:
`packages/room_kit/lib/src/stunt_props.dart` shapes the ramps and road
blocks, `closures.dart` lays closures across their street,
`closure_build.dart` puts them in the area, `road_stunts.dart` writes
the data below; checked by `packages/room_kit/test/stunts_test.dart`
(every ramp and road block in every state stands on the ground, fits
its footprint and draws in order, each ramp's lip is where its data
says) and `road_stunts_test.dart` (closures span their road, a landing
on a building is marked, a shortcut finds its road ends and what is in
its way, all read back from the exported .glb); sheets:
`apps/character_creator/tool/stunt_sheet_test.dart`). They are the
assets and the data: when something breaks, how a car flies and what
it feels are the game's. Nothing is decided for a game: jump data comes
at a range of speeds, every state ships, and what does not work well is
marked.

**Ramps** (catalogue objects, group Stunts, placed like any object;
their front, +z turned by `turn`, is the way a car leaves): `rpPlank`
(planks on two trestles, 0.9 m lip; states intact, cracked: middle
planks snapped and sagging, broken: knocked over; chunks `rpPlankBoard`,
`rpTrestle`, `rpTrestleLow`), `rpDirt` (a dirt kicker, 1 m), `rpSteel`
(a steel loading ramp, 0.9 m; intact, bent) and `rpRoadEnd` (a
half-built road end, 1.5 m, 7 m wide). **`extras.ramps`**: one each
`{node, object, label, foot (where its run-up leaves the ground), lip
(the middle of its top edge), lipHeight (over the ground there), angle
(degrees up it leaves at), width (a car can use), direction, yaw,
gravity (9.81), jumpsIn (the states it still jumps in: not broken),
landings, marks}`, points in room space. `landings`: where a car
leaving the lip lands at 8, 12, 16, 20, 25 and 30 m/s (29-108 km/h; no
air drag, a game scales for its own): `{speed, speedKmh, at, distance,
airtime, peak (highest over the lip), clear, blockedBy? (building |
areaEdge), building?}`. `marks`: `landingBlocked` (`speeds`: where it
hits or comes down on a building) and `landsOffArea` (past the area's
edge), each with a note.

A ramp jumped from any of its sides (`arRamp`, see Arenas) has one entry a
side, with `side` (0 to 3).

**Road blocks** (group Roadblock, placed on their own or by a closure):
`cbBarrier` (road-works barrier: striped board on legs with a lamp;
damaged: top board hanging off one leg; broken: knocked flat; chunks
`cbBarrierBoard`, `cbBarrierLeg`, `cbBarrierLamp`), `cbHoarding` (a
builder's hoarding panel, 2.4 m; damaged: a hole punched low; broken: a
car-wide gap, torn strips hanging from the top rail; chunks
`cbHoardingStrip`, `cbHoardingStripTop`, `cbHoardingRail`,
`cbHoardingPost`) and `cbCrates` (stacked crates; damaged: the top ones
knocked off; broken: two crushed, boards scattered; chunk `cbCrate`).
Their states, chunks (`goneIn`, `mass`, `centre`) and stages are in
each node's `logic.breaks`, as for fences.

**Closures in the design**: `closures` (outdoor areas, at most 32):
`[{id, street, kind (roadworks|hoarding|chainLink|crates), at (0-1 of
the street's length), gate? (chainLink: a double gate in the middle,
where the road is wide enough), colourway?}]`. A closure stands across
the whole road, a little past each kerb: road works = barriers end to
end with a row of cones 3 m out each side; hoarding = `cbHoarding`
panels; chain-link = `fcChain` panels (sharing posts) with the gate;
crates = stacks across it. Each piece is an object node
`obj_<closure>_<n>` (extras as any object's, plus `closure`), panels
built to the length they are laid. Hidden, one of each chunk in each
colourway used: `closure_pieces` (`visible: false`, `closurePieces:
true`), children `closurepiece_<object>_<colourway|original>` (`extras:
{closurePiece, colourway, label}`); a game copies them when a piece
breaks, as with fences.

**`extras.closures`**: `{closures, pieces}`. `closures`: one each `{id,
kind, label, street, s (metres along it), at (the road's middle there),
way (the street's direction there), width (across, kerb to kerb and a
little past), gate?, colourway?, nodes, pieces [{node, object, at,
length?}], marks}`; `marks`: `noGate` (a gate asked for, the road too
narrow for it) and `gapsBetween` (crates: gaps a person slips through,
not a car). `pieces`: every chunk node's extras by name.
**`extras.breakables`** lists each closure piece that breaks (`{node,
object, closure, kind: smashes|knocks, speed, stages, pieces, mass}`).

**Shortcuts**: a path with `shortcut: true` in the design's `paths`.
**`extras.shortcuts`**: one each `{id, ground, width, length, points
(room space, on the ground), entry, exit, byRoad?, saves?, blocks,
marks}`. `entry` / `exit`: the road nearest its first / last point
`{street, s, road (the street's middle there), offRoad (how far outside
the road that end is)}`, null without streets. `byRoad`: the distance
along the street between them when both are on one street; `saves`:
`byRoad - length` (below 0: a detour). `blocks`, in order along it
(`along`, metres): `{kind: fence, node, object, fence, at}` (a panel
it crosses), `{kind: closure, node, object, closure, at}`, `{kind:
object, node, object, at}` (something that breaks, near its line) and
`{kind: building, node, building, breakWalls (none|front|all), walls
(the wall sections that break where it goes in and comes out), from,
to}`. `marks`: `noRoad`, `endOffRoad` (an end more than 3 m past half
its width from a road) and `throughBuilding` (it runs through a
building whose walls do not break there: a car cannot get through).

**`extras.roads`**: each road also lists `closures` (`[{id, s}]`) and
`shortcuts` (`[{id, end: entry|exit, s}]`) on it, so a game's AI can
route round a closure or take a shortcut from the road it is on.

In the Room Creator: a street's **Closed off**, a path's **A shortcut**,
and ramps and road blocks from the object list (see the manual).

### The garage set and the auto shop

**The garage set** (Room Creator objects, group `Garage tools`, ids
`gt...`): `gtChest` (rolling tool chest), `gtTopBox` (top chest),
`gtToolBox` (hand tool box), `gtSocketCase`, `gtPegboard` (on a wall),
`gtBench` (workbench with vise), the hand tools `gtWrench`, `gtRatchet`,
`gtScrewdriver`, `gtHammer`, `gtPliers`, and `gtFloorJack`,
`gtJackStand`, `gtCreeper`, `gtChock`, `gtLift`, `gtCompressor`,
`gtOilDrain`, `gtHoist`, `gtTyreChanger`. Each is an object node
(`obj_<id>`, its `colourway` in its extras) like any other. Their moving
parts are child nodes with how they move (the Room .glb's Moving parts row): the chest's
`<id>_drawer` (`slide` 0.36 m out), the top chest's, tool box's and
socket case's `<id>_lid` (`pivot`, `axis`, `openAngle`); those four are
containers, `state` open or closed. The small ones (top chest, tool box,
socket case, hand tools) stand on a bench or chest (`standsOn`), and
have low-detail versions for the Car Creator (fewer sides, the same
pictures and colours).

**The lift.** `gtLift`'s `<id>_arms` node (carriages, arms and pads)
has `slide: [0, 1.8, 0]`: a game raises it by up to that. Its extras say
where its pads are: `pads` (four `[x, y, z]`, the lift's own space,
lowered) and `padHeight` (their tops lowered, 0.075 m). To put a car on
it: turn the car to run along the lift's z (between the posts), put the
middle of its wheelbase over the lift's middle, and lift it with the
arms so its sills sit on the pads. The pads are under the sills,
between the wheels, of all nine car bodies at every ride height, and
lowered they are under even a slammed car's sills (a test checks each
car's .glb against the lift's). Nothing is posed: the game moves the
arms and the car.

**The auto shop** is a building (`ground: bays`; the Auto shop type):
an office at the left of its front (a glass door, `door`, and a
window), then service bays 3 m wide, each a door of the building
(`bay_1`, `bay_2`...) into a bay 6.5 m deep a car drives into; a
roll-up door housing and a lamp over each, a sign band over them (the
sign a picture slot, `<building>_sign`, as a shop's). Each bay's door is
in the file every way, as its own part, by the bay's door key:

| Part | Shown when |
|------|------------|
| `<building>_bay_<k>_shut` | the door is down (`openWhen: false`) |
| `<building>_bay_<k>_open` | up, by day (`openWhen: true`, `litWhen: false`): the dark bay |
| `<building>_bay_<k>_open_lit` | up, at night (`openWhen: true`, `litWhen: true`): the bay in its lamp light (unlit `glow` material, its colours the light) |

The one its `shutter` and the time say is shown, the others hidden
(`visible: false`). The door's node (`<building>_door_bay_<k>`) says
`kind: bay`, `width`, `height` (the opening's), `depth` (how far in its
floor runs), `shutPart`, `openParts` and `open` (as exported). **How a
game picks:** each bay on its own, by showing its shut part or one of
its open parts (the lit one when its lights are on, see Room object
states for `litWhen`); the creator never decides. The lamps over the
bays are in the building's `_windows_lit` part, lit with its windows.
Inside, a bay is an empty room in the building: a game furnishes it with
the garage set (the lift fits a bay), or, if the building has rooms for
its doors (`insideRooms`, and a door's `room`), stands that room behind
the bay, as the walls that break do. **Marks** (`breakMarks`):
`bayDoors` when its walls break (the roll-up doors don't; a car goes in
through an open one).

### Where grounds meet: the `edge_*` pieces

Outdoors, where a road's asphalt meets the land, and where a dirt,
gravel or sand path runs through grass or onto a road, the cut from one
ground to the next is covered by edge pieces
(`packages/room_kit/lib/src/ground_edges.dart` makes their pictures from
the grounds' own tiles, `edge_build.dart` builds them). Each is an
ordinary opaque mesh on the ground's layer (`extras.layer: -1`) lying a
hair over what it covers (12 mm over a road, 3 cm over the land), as a
puddle does. **A game has nothing to do: draw them like any other
ground.** They are looks only: no collision, nothing to read for
driving.

| Node | `extras.edge` | What | Material | Other extras |
|------|---------------|------|----------|--------------|
| `edge_road_<road>_<ground>` | `road` | the roadside, along every stretch of road (or race-track) edge that has no pavement: from 0.2 m on the asphalt out a ragged metre or so over the land: asphalt crumbled and cracked along its rim, gravel, bare earth, then the land's own ground coming back in tufts | `edge:<road>:<ground>` | `road` (the road's ground id, e.g. `phAsphalt`), `ground` (the land's ground id), `dry` and `wet` |
| `edge_path_<path id>` | `path` | a loose path's frayed sides and ends: ragged tongues of its own ground out over the land beside it | the path's own ground material | `path` (its id), `ground` |
| `edge_mouth_<path id>` | `mouth` | where a loose path runs onto a road: its ground washed out over the asphalt, furthest along the two wheel lines (the path itself now stops at the road's edge) | the path's own ground material | `path`, `ground`, `mouths` (each mouth's point, `[x, y, z]`) |
| `edge_tracks_<path id>` | `tracks` | two worn tyre tracks down the path's first 6 m from the road, fading out | `edge:tracks:<ground>` | `path`, `ground` |

- One `edge_road_*` node for each pair of road ground and land ground
  in the area (all its stretches in one mesh).
- Which grounds get an edge: the land must be soil (`grass`, `phMeadow`,
  `phGrass`, `phLitter`), earth (`phDirt`, `phEarth`), stones
  (`phGravel`, `phStones`, `phPebbles`) or sand (`phSand`,
  `phSandWhite`, `phSandCoral`, `phSandRipple`, `phSandWet`). Made
  ground (paving, concrete, asphalt) has none. A path is "loose" when
  its own ground is earth, stones or sand.
- None under snow (the snow lies over the edges itself), none on a
  bridge, over water, under a building.
- **Dry and wet.** A roadside is a street surface: its node carries
  `dry` and `wet` (`edge:<road>:<ground>` and `edge:<road>:<ground>~wet`)
  like every street mesh, both materials and pictures are in the file,
  and it is listed in the file's `weather.wetMaterials` (an area with
  streets). A game that
  swaps the street's materials for rain swaps these the same way (see
  "Picking between the versions a file ships").
- The pictures (`edge:<road>:<ground>`: 256 px, four different 8 m runs,
  2 m across, 32 texels a metre like every ground) are in `images` and
  `textureSizes` under the material's name.

Checked by `packages/room_kit/test/ground_edges_test.dart` ("where
grounds meet").

### Light pools: `<name>_lit` nodes and `~lit` materials

`COLOR_0` can only darken a picture. So a lamp's pool baked onto dark
asphalt could never be brighter than the asphalt's own daytime grey, and
did not read as light. Where an area's lights are strong on the ground,
the exporter now moves those triangles into a brighter copy of the
ground (`packages/room_kit/lib/src/glb_export.dart`). Ground that is bright
already (sand, snow, pool paint: less than 1.3 times to spare) shows a
light well as it is, and has no lit copy:

- **`<name>_lit`**: a node, a child of the ground part `<name>` it was
  cut from (e.g. `street_ground_phAsphaltGrey_lit` under
  `street_ground_phAsphaltGrey`), holding the triangles of that part
  whose corners a light reaches strongly. The part itself keeps the
  rest. Together they are the whole ground, with no gap and no overlap.
- **`<material>~lit`**: the lit node's material (the floor's:
  `ground:<finish>~lit`): the same picture made `gain` times as bright
  (image and `textureSizes` entry of the same name). The lit node's
  `COLOR_0` is that much lower, so **the two meet without a seam**, and
  the pool has room to shine past the picture's own brightness.
  Only the lamps go past it: the day's light alone stops at the picture's
  own brightness on both, so by day the ground near a lamp is the very
  colour of the ground around it.
  (Where a terrain's grounds meet, `terrain:<i>_<j>~lit` is only the part
  of that block's picture under the pool: the lit node has its own
  `TEXCOORD_0` for it, and `textureSizes` its own smaller size.)

The lit node's `extras`:

| Key | Value |
|-----|-------|
| `litOf` | the ground part's node name it was cut from |
| `gain` | how many times brighter its picture is than the part's (1 to 2.5) |
| `material` | its material's name (`<material>~lit`) |
| `layer` | the part's layer (ground: -1 or -2) |
| `dry`, `wet` | (a street surface) the lit twins of the part's own two looks: `<dry>~lit` and `<wet>~lit`, both in the file |
| `visible` | `false` when the part itself is hidden |

`roomLitGain` (room_kit, 2.5) is the most a twin is brighter than the
ground's own picture; a picture whose own texels are already bright gets
less (`gain` says how much; a twin under 1.02 is not made).

When a file has them: an outdoor area with lights, exported with their
pools baked (dusk or night, the lights on), **or set to a time of day**.
With a time of day, every time's file (day and the lights-off dawn too)
has the very same `_lit` nodes, corner for corner, because which
triangles go to the twin is decided by how strongly the lights would
reach them at full night with all of them on (over 0.8 of the day's
sun), never by the time exported. So blending two times by mixing
`COLOR_0` per vertex works on the lit nodes exactly as on the rest. An
area with no time of day set, exported by day, has no `_lit` nodes.

What a game does:

- **Nothing**, to show the file as exported: draw `_lit` nodes like any
  other ground (unlit material, `COLOR_0` times the picture).
- **Dry / wet**: when swapping a street part's material to its `wet` (or
  back), swap its `_lit` child to its own `wet` (or `dry`) too.
- **Skid marks, decals, its own ground effects**: treat a part and its
  `_lit` child as one surface.
- **A game that lights the lamps itself** uses the day file (or a
  time's file with the lights off), as before: see `lightPools`.

Checked by `packages/room_kit/test/ground_edges_test.dart` ("light
pools").

**A light's beam: `beam`.** An object's light (`logic.light` in its node
extras and in the room JSON's catalogue tags: `glow`, `colour`, `range`)
can now also carry:

| Key | Value |
|-----|-------|
| `power` | (when not 1) how many times a lamp's strength: a floodlight high on a mast, whose pool still shows on the ground |
| `beam` | (when it has one) degrees from straight down to the beam's edge. 0 or missing: it shines all round, as a lamp does |

A beamed light throws its light down in a cone, so its pool on the
ground has a shape and an edge: inside the beam it is **2.3 times** as
strong (`LightTag.beamGain`) as the same light shining all round;
outside it only its spill is left, **0.5** (`LightTag.beamSpill`: the
walls beside it, the ground far off); it fades smoothly between the two
from 8 degrees inside the edge to 4 degrees past it. The two numbers are
room_kit constants, not in the file. A game lighting such a lamp itself
uses a spot light pointing straight down with that half angle (the
baked pool is: how much the surface faces the light x `power` x the beam
factor / (1 + 4 x distance² / `range`²)). Today the yard floodlight
(`inYardLight`) has one: `beam: 50`, `power: 6`, `range: 6`.

### The tunnel, its hill and the cedar wall (new look)

The same object ids and nodes as before; what changed is how they look
and how high they stand (`forest_masses.dart`, `hill_art.dart`,
`forest_linings.dart`):

- **`rdTunnelMouth`** (22 x 4 cells) is now 8.7 m high, **`rdTunnelBore`**
  (22 x 16 cells) 14.3 m: `height` in an object's extras and its `size`
  and `bounds` include the hill and what grows on it (the bore's young
  cedars). The road's clear way through is unchanged: 9 m wide inside,
  3.2 m walls, the arch 5 m high at its crown.
- The portal is a modest collar of concrete round the arch (0.75 m); a
  grass bank lies forward and down from the hill's crest to just over
  it, worn to bare earth and stones toward its foot; cut rock shows only
  beside the portal and low on the hill's flanks. On top: low bushes,
  rocks showing through and, on a bore, young cedars. It reads as a
  hillside the road goes into, not a block with a hole in it.
- **Textures `nt_hill` and `nt_hillbank`** (in `images` as `tex:nt_hill`
  and `tex:nt_hillbank`, 256 px, 32 texels a metre): `nt_hill` is a
  hill's top (grass worn through to earth and stones in soft patches),
  8 m square, tiling both ways; `nt_hillbank` a bank from its top (v 0:
  grass) down to its foot (v 1: bare earth and stones), 8 m along,
  tiling along only. Made from the owner's photo grounds.
- **The cedar wall** (`ntfCedarWall`, and every `cedars` lining) has
  depth: a second row of crowns stands about 1.5 m behind the front
  row's trunks, taller, each its own shape, out of the wood's dark
  mass, which now stands back behind them. Its footprint and the
  linings' collision data (`depth`, `back`) are as before.
- A **wooded backdrop**'s near edge is trees in two rows, each with a
  lit side and a shaded one, instead of one jagged card. A single cedar's
  crown is in tiers that catch the light.

Checked by `packages/room_kit/test/ground_edges_test.dart` ("trees with
depth", "the hill over a tunnel").

### Bright light that keeps its colour

Where lamps light a thing past full brightness, red, green and blue each
stop at full by themselves, so a strongly lit red goes pink, then white
(how every look here was made). A game that would rather keep the colour
brings all three down together: `c = colour * light; c /= max(1, max(c.r,
max(c.g, c.b)))`. In engine3d it is `RenderOptions(keepHue: true)` (off
to start; both renderers); nothing that is not over-lit changes.

### Night lighting: halos, lit windows, lamps on the sample roads

**A halo round every light outdoors: `<id>_halo`.** Every object with a
light (`logic.light`) in an outdoor area has a soft halo round its lamp
(`packages/room_kit/lib/src/halo_build.dart`): six flat fans through the
light's middle, turned every way, the light's colour in their middles
fading to black at their rims, so from any side they read as one round
glow with no edge.

- **Where it is.** Inside the object's lit glow node (`<id>_glow`...,
  `extras.glow: true`) when it has one: it shows and hides with that
  node, the switch a game already uses for the lamp, and has no
  `visible` of its own (`extras.withGlow: true`). A light with no glow
  part has its halo straight under `obj_<id>`, hidden by itself
  (`extras.visible: false`, `KHR_node_visibility`) while the light is off.
- **Material `halo`**: unlit, `alphaMode: BLEND`, double-sided,
  `extras.blend: "add"`, `extras.clear` `{tint 0, cover 1, edge -1,
  shine 0, glow true}`: its `COLOR_0` is added to what is behind it
  (black adds nothing), all of it where a fan faces the view and none
  edge on. No picture.
- **Its extras**: `halo: true`, `of` (`obj_<id>`), `centre` ([x, y, z],
  object space: the light's own place), `radius` (metres: the light's
  `range` x 0.11 x √`power`, 0.3 to 1.6), `colour` (`#RRGGBB`, the
  light's), `strength` (how strong it was baked: 1 at full night, 0.15
  by day, `night` between), `glowIn` (the states it shows in, as the
  glow's), `withGlow`.
- The same mesh at every time of day; only its colours (its strength)
  change, so it blends with the rest. No snow on it, none indoors, and
  it is no part of a thing's `size` or `bounds`.
- In the Room Creator, `RoomView.setLight(id, on)` switches an object's
  glow, its point light and its halo together, without a rebuild (what
  a game does with the three nodes).

**Lit windows show rooms: `glow:nl_windows`.** A building's lit panes
(`<pid>_windows_lit`, a breach's `_lit` panes) are no longer flat
cream: their material is `glow:nl_windows` (unlit; its picture,
`tex:nl_windows` in `images`, 256 px), a look into the room behind the
glass drawn in light tones, each pane's own colour in `COLOR_0` (warm,
pale, cool) tinting it. The picture has four rows of 64 texels, each
tiling along: row 0 a shop (strip lights, shelves, a counter: shop
fronts and glass doors), row 1 four rooms side by side (curtains, a
blind, a bare room, net curtains: house and flat windows, one room a
pane, a row of them along a wide pane), row 2 an office floor (band and
curtain-wall windows) and row 3 plain light (a lamp's lens, a lit band:
nothing behind). A game draws it like any unlit textured material; the
lit/dark switch is as before (Room object states).

**Road lamps reach farther.** The tall road lamp `sfLampTall` has a
light `range` of 20 (it was 9), so its pool shows on dark asphalt from
its 6 m head. The lantern post `sfLampPost` is unchanged.

**The sample roads carry lamps.** The ready-made areas with roads or a
track have lights along them, lit from dusk, their pools and halos in
their files at dusk and night: Lakeside edge of town (lantern posts
along both pavements, every 13 m), Road network (tall lamps along the
highway and the main road, lantern posts on the town street),
Interchange (tall lamps along the highway and the road over it), Town
streets (tall lamps added along the west road) and Track kit circuit
(yard floodlights, `inYardLight`, round the outside of the lap about
every 30 m, facing the track). Each has at least six lights.

Checked by `packages/room_kit/test/night_lighting_test.dart`.

### Shadows: `<id>_shadow` nodes

Outdoors, everything that stands on the ground stands in a soft shadow
of its own (`packages/room_kit/lib/src/shadow_build.dart`,
`shadow_art.dart`), so it sits in the ground and is not laid on it. It
is not the sun's shadow at one hour: it is the shade a thing keeps
under itself at any time of day, the same in every time's file, so it
chooses nothing for a game. Each is a flat piece lying 5 cm over the
ground (over a wet street's film too) and following it: road, pavement,
grass and terrain alike.

| Node | Where | `extras.of` | `extras.kinds` |
|------|-------|-------------|----------------|
| `<id>_shadow` | inside the object's node `obj_<id>` (it moves and goes with it): a dark blot round its foot, wider the taller it stands; under a tree's crown or anything else that spreads over it, also a wider, lighter shade with a leafy edge | `obj_<id>` | `["contact"]` or `["contact", "crown"]` |
| `<building>_shadow` | beside the building, at the root: a dark band 1.5 m wide along its foot all round, following the ground | the building's id | `["building"]` |
| `<lining span>_shadow` | inside the lining span's node `lining_<span>`: a band along the foot of a wall of cedars or a cut rock face | `lining_<span>` | `["trees"]` or `["rock"]` |

Every one has `extras.shadow: true`. Only things on the floor at ground
level that are not covers and stand on nothing else get one; nothing
indoors has any.

**Material `shade:sh_shadow`**: unlit, `alphaMode: BLEND`,
`extras.blend: "multiply"`, `extras.clear` `{tint 1, cover 0, edge 0,
shine 0}`: what is under it is multiplied by its picture (white changes
nothing, so it has no edge). The picture (`tex:sh_shadow` in `images`,
64 px wide, two blots one over the other) has the contact shadow in its
top half (dark and even, fading out round it) and the crown's shade in
its bottom half (lighter, its edge broken into leaf-sized pieces, a few
gaps of light); a little blue in both, as shade outdoors is lit by the
sky. A shadow is no part of a thing's `size` or `bounds`.

**What a game does**: nothing, to draw them (a multiply blend after the
ground). A game that casts shadows of its own hides (or removes) every
node with `extras.shadow`; nothing else depends on them.

Checked by `packages/room_kit/test/shadow_test.dart`.

### Shadows under what moves: `<name>_shadow`

Every car, vehicle, ride, character (anime and non-anime) and monster
has its own soft shadow in its `.glb`
(`packages/character_kit/lib/src/facet/ground_shadow.dart`): the same
picture, material and fade as the shadows of a room's things above, so
the two match on screen. It is laid along the thing's own outline seen
from above, with everything fitted that sticks out (a wing, a bed
load; not a mirror's arm or an aerial); a person's is a soft blot round
the feet, a monster's its outline as its `idle` stands.

It is **hidden** until a game shows it, and no part of the thing: not in
`size`, `bounds`, `triangles` or its pictures. A game that casts its own
shadows leaves it hidden, or removes it.

**The node** `<name>_shadow` is the only one with `extras.shadow: true`.
It is straight under the file's top node, outside everything a clip
moves, so the thing's own clips never tilt or bounce it. It is hidden
with `KHR_node_visibility`; an engine that does not read that extension
shows it, so set it yourself. Flat, faces up, its middle at the thing's
own zero point. Material `shade:sh_shadow`, as above: unlit, multiplied
over what is under it, white where there is no shadow (so its mesh has
no normals and no `COLOR_0`).

| `extras` | Value |
|----------|-------|
| `shadow` | `true` |
| `of` | the name of the thing's own (top) node |
| `kinds` | `["contact"]` |
| `size` | `[width, length]` in metres, across (x) and along (z), its faded rim with it |
| `lift` | metres it lies over the ground (0.05; 0.02 for people, rides and small monsters); the node's own `translation` already has it |
| `depthBias` | always 0: it is drawn just where it lies |
| `leaving` | what it does as the thing leaves the ground: `gone`, the height in metres at which nothing is left of it; `spread`, how many times as wide it is by then |
| `follow` | characters and monsters: the joint it stays under when a clip carries them along (x and z only). In a car saved with its feelings and moves that is `act.move` (`extras.acts`), which is not repeated here |
| `stands` | characters and monsters: the joints it stands on (a bat: what hangs lowest), `[{node, y}]`, each with how high it is when its part touches the ground |

**To use it:**

1. Show the node, and take it out from under the thing (keep the mesh,
   place it yourself): what tilts or lifts the thing would tilt and lift
   the shadow too.
2. Each frame find the ground straight under the thing (under its
   `follow` joint in a clip that travels). Put the shadow there, `lift`
   metres out along the ground's slope, lying on that slope, turned the
   way the thing heads (its turn about the up axis only: never its lean,
   pitch or roll). No ground there (over a cliff): hide it.
3. Its height off the ground, `h`: for a car, vehicle or ride, how far
   its zero point is over that ground (0 on its wheels). For a person or
   monster in a clip, the least of (height of a `stands` node now, minus
   its `y`), plus how far the game itself has lifted them.
4. `k = clamp(h / leaving.gone, 0, 1)`. Scale the shadow in x and z by
   `1 + (leaving.spread - 1) * k`, and make it `1 - k` strong: mix the
   picture's colour toward white by `k` before multiplying. At `k` = 1
   hide it.
5. Draw it after the ground and before the thing, tested against depth
   but not written to it.

Only one shadow a thing: hide a driver's or rider's while they sit in or
stand on something that has its own, and leave a car's hidden while it
is parked in a room that already gives it one (`<id>_shadow` in the
room's file). The lighting looks' moving shadows (`shadow_blots.png`,
**Lighting**) and a monster's `game.shadow` are the other way to do it,
slid and stretched by the look's sun: use that or this, not both. A
first-person file (arms only) and a piece of gear have none.

Checked by `packages/car_kit/test/ground_shadow_test.dart` (every body,
plain and with all that fits) and
`apps/character_creator/test/ground_shadow_test.dart` (everything else).

### Light on added things: `onThings`

What a game puts on the cars, people and items it adds to an outdoor
area, so they are lit as the area is. It is worked out from the very
light the area is baked with at that time (snow on the ground included),
over the day's. In the file extras `light.onThings` for the file's own
light (with or without a time of day set; `light` also has `ambient`,
`sun` and `sunDirection`, the light baked into the area), and in every
`timeOfDay.looks[]` entry for that time.

| Key | Value |
|-----|-------|
| `multiply` | #RRGGBB: multiply a thing's own colours by it, and it stands in the area's light. By day #FFFFFF |
| `tint`, `strength` | the same in two parts: the colour with its brightest channel full, and how strong (0..1): `multiply` = `tint` x `strength`. For a game that wants the night's colour but its own brightness, or the other way round |
| `from` | `sun` or `moon`: whichever is the brighter in that time's sky |
| `turn`, `height` | where it stands, degrees (as `skyThings`: round from the area's back, clockwise from above; over the horizon) |
| `direction` | the way its light goes, `[x, y, z]`, from it down to the area: a directional light's direction |
| `colour` | the directional light's colour |

Two ways to use it, the game picks: **multiply** (flat, as the area's own
look is: nothing else to do), or **light** things with a directional light
(`direction`, `colour`) and the time's `ambient`, on lit materials.
Between two times, mix the numbers as the sky and fog.

**Effects** are added things too: smoke, dust, water, dirt and debris
take this light, fire, sparks and flashes do not. Each effect's file says
which, whole and layer by layer (Effects: Light). Left as it is, white
tyre smoke seems to glow at night.

The area's own
shading is baked from `light.sunDirection` at every time, so that its
files blend; `direction` follows the sun or moon seen in the sky. Checked
by `packages/room_kit/test/thing_light_test.dart` (every ready-made
outdoor area, read back from the file).

### The sky: `area_sky`

Every outdoor area, and every walled yard, has a sky over it (`packages/room_kit/lib/src/sky_build.dart`):
low-poly clouds (a far row low round the horizon, a nearer bigger row
over it, a few high ones, gaps of clear sky between), the sun, a
crescent moon and 240 stars, on a dome past the backdrop. It is in
every time's file with **the same meshes**: only their colours change,
and where the sun and the moon stand (their nodes' turns).

| Node | What | Material | `extras` |
|------|------|----------|----------|
| `area_sky` | the dome's group, at the area's middle | none | `area: "sky"`, `radius` (metres: the backdrop's far radius + 40), `follow: "camera"`, `layer: -4` |
| `sky_stars` | the stars | `skyglow` | `sky: "stars"`, `strength` (how bright as exported: 0 by day, 1 at night), `depthBias`, `layer` |
| `sky_sun` | the sun's disc and its glow | `skyglow` | `sky: "sun"`, `turn`, `height` (degrees: round from the area's back, -z, clockwise seen from above, and over the horizon), `colour`, `half` (its disc's half width in degrees), `depthBias`, `layer` |
| `sky_moon` | the crescent moon and its glow | `skyglow` | `sky: "moon"`, as the sun |
| `sky_clouds` | all the clouds: flat cut-outs, pale on top, shaded under | `sky` | `sky: "clouds"`, `top` and `base` (their colours as exported), `depthBias`, `layer` |

- **Material `sky`** (the clouds): unlit, double-sided, no picture, its
  colours as they are, `extras.fogged: false` (no fog on it).
- **Material `skyglow`** (sun, moon, stars): unlit, `alphaMode: BLEND`,
  double-sided, `extras.blend: "add"`, `extras.clear` `{tint 0, cover 1,
  edge 0, shine 0, glow true}`, `extras.fogged: false`: added over the
  sky, black adding nothing, so the stars are in a day's file too,
  unseen; the sun is black (gone) in a night's file, the moon in a
  day's.
- **`extras.fogged: false`** on a material: the reader draws it without
  fog. engine3d's glTF loader reads it (`Surface.fogged`).
- **`extras.depthBias`** on a node (metres nearer in the depth order):
  engine3d's loader reads it (`Node.depthBias`). The sky's parts carry
  0.04: drawn under everything (layer -4) but at their own distance,
  not set back as a ground layer is.
- The sky is no part of the place's `size` or `bounds`, takes no snow.

**File extras `skyThings`** (outdoors and in a walled yard): `node` (`area_sky`), `radius`
(as on the node), `parts` (`["sky_stars", "sky_sun", "sky_moon",
"sky_clouds"]`), `now` (the look as exported) and `times` (`dawn`,
`day`, `dusk`, `night`: each time's look). A look is `{cloudTop,
cloudBase (#RRGGBB), stars (0..1), sun: {turn, height, colour}, moon:
{turn, height, colour}}` (a colour of `#000000`: not there).

**What a game does**:

- **Keeps the dome round its camera.** Each frame it puts `area_sky`
  at the camera and scales it so its dome stands inside the camera's
  far plane: 0.9 of the draw distance (scale = draw distance x 0.9 /
  `radius`), so the stars, sun and moon, a little past the dome (up to
  1.053 of it), still draw, and the sky stands behind everything else
  the view draws. The Room Creator does exactly that:
  `RoomView.skyAt(eye, drawDistance)` (`skyDomeFar` = 0.9), at any draw
  distance. It draws the sky first. Each sky part's node carries
  `extras.layer` -4 and `extras.depthBias` 0.04: engine3d's loader
  gives both to the mesh it draws, so the part is drawn under
  everything but at its own distance.
- **Blends times** like the rest of the area: mix two times' files'
  `COLOR_0`, and turn `sky_sun` and `sky_moon` between the times'
  `turn` and `height` (`skyThings.times`).
- **Weather**: hides the parts its weather does not want (`sky_clouds`
  for a clear night, `sky_sun` or `sky_stars` under heavy cloud...).
  Nothing else depends on them.

Checked by `packages/room_kit/test/sky_test.dart`.

## Big worlds: `<name>.world.json` + `tiles/` + `pictures/`

One big outdoor area (100 m up to 3072 m a side) as a folder a game
streams: a map file, the area cut into square tiles, every picture once,
and each other time of day as a small file of only what it changes. The
format is in `packages/room_kit/WORLD_FORMAT.md` (the one place it is
written down: read it there); `exportRoomWorld` in
`packages/room_kit/lib/src/world_export.dart` writes it.

```
<name>.world.json            the map: the grid, every tile's box, files and
                             neighbours, the roads as one network, the skid marks
<name>.design.json           the area itself (what the Room Creator opens)
pictures/<hash>.png          every picture, once (the hash is of its bytes)
tiles/<col>_<row>.glb        a tile, at the time the area is set to
tiles/<col>_<row>.<time>.glb only what another time changes in that tile
backdrop.glb, sky.glb        once for the world, with their times beside them
sea.glb                      the open sea past the edge, when there is one (`extras.sea`)
pieces.glb                   the loose pieces fences, closed roads and what smashes throw
```

- Every tile is cut from the one built area along the grid's lines. Land,
  roads, kerbs, lines, rails, water, bridges, paths and wires are cut on
  the lines, and both sides of a line hold the same points, normals,
  picture places and colours (`test/world_export_test.dart` reads the
  files back and holds every shared edge to that). An object, a building,
  a puddle or a mark is whole in the tile its middle is in.
- A tile is an ordinary .glb, as an area's (Room: `<name>.glb`), with its
  pictures as `uri`s into `pictures/`, its own part of the area's lists
  in its own metres, and a `COLOR_0` list for every mesh.
- Another time of day is `tiles/<col>_<row>.<time>.glb`: no nodes, only
  the colour lists to put in place of the tile's (`replace`) and the JSON
  to change (`set`). `worldTileAt(tile, time)` does it as a game should; a
  tile with a time's file on it is that time's whole file, value for
  value. An area set to no time of day has no such files.
- The game chooses: the tile size is the exporter's `tileSize` (96 m
  unless told), which times it loads, when it loads a tile.
- **Load a tile with all 8 tiles round it, the corner ones too.** A
  building that stands on a line is whole in one tile, and the ground under
  it is left out in every tile it stands on. So a tile shown without the one
  that has the building shows a hole there, and at a crossing of two lines
  the building can be the diagonal tile's. For any size of tile, exactly:
  a tile's `box` in the map file takes in all that sticks out of it, so to
  show a piece of ground whole, load every tile whose `box` touches it, not
  only those whose square does. Take a tile away by the same rule.

Write one from a design (from `packages/room_kit`):

```
flutter test --no-pub tool/world_export_test.dart \
  --dart-define=FILE=<design.json> --dart-define=TILE=96 \
  --dart-define=TIME=day --dart-define=OUT=<folder>
```

(`AREA="Town streets"` in place of `FILE` for a sample; `TIMES=dusk,night`
for only some of the other times. `LOOK=clean` for a game that draws the files
clean, not in the PS1 look: its streets are far lighter.)

- For the distance each tile has a far tile (`tiles/<col>_<row>.far.glb`, at
  most 1,500 triangles: the land with every point of the tile's edges, roads
  as ribbons, buildings and trees as plain masses, lit windows) and every 4 x
  4 tiles a far block (`far/<col>_<row>.glb`, at most 2,000 triangles, the
  map's `farBlocks`); both have their times' files. The game chooses the
  distances.
- A tile's wet films and puddles are in a file of their own beside it
  (`tiles/<col>_<row>.wet.glb`, with its own times' files; the map's tile entry
  `weather.wet`): a game with rain loads it with the tile, a game without
  leaves it.
- In a tile the plain meshes that share a material are one mesh
  (`merged_<n>`; walls, roofs, plain props), for fewer draws; what a game
  finds, switches or moves stays on its own node. `MERGE=false` leaves every mesh
  on its own node.
- A world past 100 m a side (up to 3072 m, 32 tiles of 96) is exported a tile at a time
  and never built whole. Part of it again after a change: `TILES=2_1,3_1` or
  `RECT=x0,z0,x1,z1` into the same folder. Several runs at once: `PART=1/3`,
  `PART=2/3`, `PART=3/3`, then `JOIN=1` for the map.

## Attach points

What a game needs to hold a weapon or sit on a ride (approved by the
owner 2026-12-08). Each is an empty glTF node (no mesh), a child of a
joint, so it follows every move. They come after the joints and the mesh
nodes in the character .glb (file extras `attachPoints` lists them); each
has `extras: {attach: <its name>}`. Given at rest (the character facing
+Z, its left +X):

| Node | Parent | Where |
|------|--------|-------|
| `grip_R` / `grip_L` | `handR` / `handL` | the middle of the closed fist (character_kit's `fistGrip`); +Y up the fore arm, +Z along the grip (the way a held blade points), the grip leaning 20 degrees down in the fist (`swordSeat`, as the Creator holds a sword) |
| `back` | `chest` | between the shoulder blades, on the back, for a sheathed sword or a backpack |
| `hip_R` / `hip_L` | `hips` | on the sides of the hips, for a holster |
| `head_top` | `head` | the top of the skull (hair can stand above it), for hats and helmets |
| `shield_L` | `lowerArmL` | the shield strap half way down the left fore arm, on its outside; +X out of the arm (the way a strapped shield faces), +Y up the fore arm |
| `face` | `head` | the bridge of the nose: on the face at the eyes' height, for glasses and masks |
| `ear_L` / `ear_R` | `head` | the ear lobes, for earrings |
| `shoulder_L` / `shoulder_R` | `upperArmL` / `upperArmR` | on top of the shoulder joint, for shoulder pads |
| `forearm_L` / `forearm_R` | `lowerArmL` / `lowerArmR` | half way down the fore arm, on its axis, for bracelets, bracers and gauntlets |
| `hand_L` / `hand_R` | `handL` / `handR` | the wrist joint itself, for rings and gloves |
| `waist` | `hips` | the front of the hips in the middle, for a bum bag or a buckle |
| `mouth` | `head` | between the lips, on the face's surface, +Z out of the mouth: for what is held in the mouth (a slice of toast, a flower, a letter; "In the mouth" under plain items). `extras.face`: the face picture to show while it is held |

Only `grip_R`, `grip_L` and `shield_L` are turned; every other node has
the character's own axes (+Y up, +Z forward, +X its left). character_kit's
`facetAttachJoint` lists each node's joint.

`grip_R`, `grip_L`, `shield_L` and `mouth` carry `extras.gearScale`: how much a
weapon .glb (made for Juno's hands) is scaled on this character (by its
hand width for the grips and the mouth, its fore arm for the shield; on a non-anime
character the grips go by the block hand as it is drawn).

Putting gear on: parent the weapon .glb's root to `grip_R` (its `grip`
node is the root's origin) or the shield's to `shield_L` (its `strap`),
scale it by `gearScale`, and it sits where the Creator draws it
(`packages/character_kit/test/attach_points_test.dart` checks it, at
rest and in a pose). The Creator also turns a strapped shield about the
node's X while a move plays so it stays the right way up; that turn is
baked into every clip as a rotation track on `shield_L` (see Animations),
so a shield parented there needs nothing more.

Rides: one with a seat (scooters and bikes) has an empty `seat_0` node
under its root (named as vehicles' seats are), `extras: {attach: 'seat'}`, also in the file extras as
`seat` ([x, y, z]): where a seated rider's hips go. Boards have none
(their riders stand on the foot points).

## Portraits

Dialogue-box and menu pictures, made headless by `tool/portraits_test.dart`:
a face (head and shoulders) and a bust (to mid-chest) for every mood in
the app's list (plus `neutral`), PNG with a transparent background, one fixed
camera (square-on, turned a touch) and light, in the `ps1` and `clean` looks.

    cd apps/character_creator
    flutter test tool/portraits_test.dart --dart-define=CHAR=Juno --dart-define=OUT=/some/dir

Options: `CHAR=` a design `.json` path, a Locker preset name, or Juno / Kei /
Bo (comma-separate several); `OUT=` folder; `MOODS=` a subset (`joy,panic`);
`LOOK=` `ps1`, `clean` or both; `SIZES=` face sides, default `256` (add `128`);
the bust is 1.5 times as tall (256x384). `LOCKER=` names another Asset Locker.

Per character it writes `<OUT>/<name>/<look>/face_256_<mood>.png`,
`bust_256_<mood>.png`, `index.json` and two contact sheets. The index is
`{character, camera, looks: {<look>: {face_256: {<mood>: <file>}, bust_256: ...}}}`,
file paths relative to the character's folder.

## Colour variants (characters and monsters)

One character or monster, several colour sets in the one `.glb`, for a
game's NPC and enemy variants. The Save menu's **Colour variants in
.glb** (characters: None, 2, 4, 8; Settings "Colour variants in
character exports") and **Colourways in .glb** (monsters: every
colourway of its kind; Settings "Colourways in monster exports"). Off,
the file is exactly as before. character_kit's `exportFacetGlb(...,
colourVariants:)` (`FacetColourVariant`; `colourVariantOf` makes a
recolour: every colour but `skin`, `skinShade`, `eye`, `blush`, `line`
from a random design, the same seed the same colours; none of the
character's other colours stay, so a shade it set never lands on a new
colour, and a shade the random design leaves out is worked out from its
new colour) and monster_kit's
`exportMonsterGlb(..., colourVariants:)` (`monsterColourwayVariants`: the
kind's colourways, colours only).

Every variant is the same mesh, skeleton and clips; only the pictures
differ (a variant of another shape is refused: `facetSameShape`,
`monsterSameShape`). In the file:

- `KHR_materials_variants` (glTF's own extension for this): the root's
  `extensions.KHR_materials_variants.variants` names them, the first the
  file's own colours; every primitive's (but the ground shadow's, the
  same in every variant)
  `extensions.KHR_materials_variants.mappings` gives its material in each
  variant. The materials are copies of the file's own (`v<n>_body`,
  `v<n>_face`, `v<n>_hair`, `v<n>_gear`, a see-through part's
  `v<n>_clear_<slot>` with its tint in the variant's colours;
  monsters: `v<n>_monster`, `v<n>_monster_clear`), on the variant's own
  textures (`v<n>_body`, `v<n>_face_neutral`, `v<n>_gear`, a face
  picture `v<n>_<name>` where it differs from the file's own; monsters
  `v<n>_monster`). The same picture is in the file once.
- `extras.colourVariants`: a list, the file's own first: `name`, and
  characters: `textures` (texture index by picture name: `body`, `gear`,
  `face_neutral` and every face picture `faces.textures` has, so a
  game swapping face pictures takes the variant's), `design` (the
  variant's design); monsters: `texture` (its picture's texture index)
  and `colors` (by colour channel).

How a game picks a variant:

- three.js: `GLTFLoader` reads `KHR_materials_variants` with the
  extension's plugin (three.js example "webgl_loader_gltf_variants":
  `parser.getDependency('material', mapping.material)` for the
  variant's mapping of each mesh), or by hand: for each mesh, the
  material its primitive's mapping gives for variant `n`.
- Godot (no built-in support): load the file with `GLTFDocument` and
  keep its `GLTFState`; `state.get_textures()` / `state.get_images()`
  hold every texture, so for variant `n` set each material's albedo
  texture from `extras.colourVariants[n].textures` (characters: the
  `body` texture on the body and hair materials, `gear` on gear,
  `face_neutral` on the face; monsters: `texture` on both materials):

```gdscript
var doc = GLTFDocument.new()
var state = GLTFState.new()
doc.append_from_file(path, state)
var scene = doc.generate_scene(state)
var images = state.get_images()           # Texture2D per glTF image
var tex = state.get_textures()            # GLTFTexture: .src_image
func picture(i): return images[tex[i].src_image]
var v = state.json.extras.colourVariants[n]
body_material.albedo_texture = picture(v.textures.body)
face_material.albedo_texture = picture(v.textures.face_neutral)
```

- Any engine: the materials `v<n>_*` are complete materials; putting
  them on the meshes in place of the file's own (body for body, ...) is
  the same as picking variant `n`.

Checked by `packages/character_kit/test/colour_variants_test.dart`
(every base, PS1 and Clean, a see-through jacket: each variant's
pictures the same bytes its own export has, every primitive mapped,
engine3d reads it), `packages/monster_kit/test/colour_variants_test.dart`
(every kind), `apps/character_creator/test/glb_export_job_test.dart`
(the Save menu's export: the same variants every time, skin and eyes
kept, the file's own colours and clips as without) and
`apps/character_creator/test/monster_colourways_test.dart`.

## Crowds

NPC townsfolk and enemy colour variants, made headless by `tool/crowd_test.dart`:
random characters kept under a triangle budget, each as a `.glb` with its
design JSON and (optionally) a neutral face portrait.

    cd apps/character_creator
    flutter test tool/crowd_test.dart --dart-define=OUT=/some/dir --dart-define=COUNT=8 --dart-define=VARIANTS=2 --dart-define=PORTRAITS=1

Options: `COUNT=` characters (default 20); `SEED=` start seed (same seed, same
crowd; default 1000); `OUT=` folder; `MAXTRIS=` triangle budget (default 1000: a
too-heavy character first loses its outer layer, then accessories and
necklaces, then is rerolled); `VARIANTS=` recoloured copies per character
(`<name>_v1`...: same design, other cloth/hair/jewel colours, same skin and
eyes: `colourVariantOf`; for them all in one file, the Save menu's Colour
variants in .glb, above); `PORTRAITS=1` also writes a 256x256 neutral face. Names are generated
and never an origin's or one in the Asset Locker (which is only read).

Each `.glb` is made by the app's own export (`facetGlbJob`), so it carries
the game clips. Writes `<OUT>/<name>/<name>.glb`, `<name>.clips.json`,
`<name>.character.json`, `<name>.png` and
`<OUT>/index.json`: a list of `{name, seed, variant, triangles, height, glb,
clips, design, portrait}`, paths relative to OUT.

## Game pack: `<pack>/pack.json`

Start menu of any creator, "Game pack" (`lib/src/game_pack/`; Game UI and Fonts are in every creator's Start menu too, `test/suite_tools_menu_test.dart`): tick characters, weapons,
rides, rooms, items, vehicles, cars and monsters the creators saved to the
Asset Locker (Presets, by `extra.kind`; old character saves with no kind count
as characters), name the pack, and one button writes them into one
folder a game can load. Each thing is written exactly as its creator's
Export menu writes it (the same jobs, built off the UI thread), in the
look set now: its `.glb` and its sidecars, nothing new. Windows and
Linux: `Documents/Character Creator/<pack>`; Android:
`Asset Locker/Game packs/<pack>` (the folder the app was given; a number
is added to the folder's name rather than writing into another).

```
<pack>/
  pack.json
  characters/<name>.glb, <name>.clips.json
  weapons/<name>.glb
  rides/<name>.glb
  rooms/<name>.glb, <name>.skid_<set>.png      (its grounds' skid marks)
  items/<name>.glb, <name>.item.json
  vehicles/<name>.glb, <name>.vehicle.json
  cars/<name>.glb                               (with their feelings when "Feelings and moves of each car packed" is ticked)
  monsters/<name>.glb, <name>.picture_<look>.png, <name>.icon_<look>.png, <name>.icon32_<look>.png
  characters/<name> - prop - <prop>.glb         (the held props its clips show)
  characters/<name> - carried <slot>.glb        (the weapons and shield it carries)
  weapons/<name> icon.png, items/<name> icon.png   (when "Inventory icons" is ticked: on as made)
  characters/<name> - carried <slot> icon.png      (the same, for each weapon a character carries)
  portraits/<name>/<emotion>.png                (when "Portraits" is ticked)
  effects/<effect>.png, <effect>.vfx.json       (those its characters' clips and its cars name; all when "Every effect" is ticked)
  fit_profiles/racing.json                      (when it holds a character or a car: Fit markers)
  paint_marks/paint_marks.json and its pictures (when it holds a paintbrush: Paint marks)
  energy/energy_attacks.json and the pieces     (when it holds a character, or "Every effect" is ticked: Energy attacks)
  ui/ui.json, <name>.png, <name>.ui.json, <name>.pixelforge.json ...   (the Game UI themes and racing HUD styles ticked: Game UI)
  fonts/fonts.json, <id>.ttf, <id>.png, <id>.fnt, <id>.bmfont.json   (when "Our fonts" is ticked: Fonts)
  lighting/lighting.json, shadow_blots.png      (every pack: the lighting set; the suite's EXPORTS.md, Lighting)
  equip/<name> equip/equip.json and its files   (equip sets)
  places/<place>/<name>.building.json, <key>.room.json, <key>.glb ...  (whole places ticked: Whole places)
```

File names are the things' names cleaned as every export does; two of
one name in a kind get `<name> 2`, `<name> 3`...

`pack.json`:

| Key | Value |
|-----|-------|
| `kind` | `game_pack` |
| `version` | 1 |
| `name` | the pack's name |
| `made` | when it was written (UTC, ISO 8601) |
| `look` | the look every file was made in (`ps1` ... `clean`) |
| `units`, `up` | `metres`, `+Y` (as every file) |
| `things` | one entry per thing, in the order above (characters first), each kind in the order picked |
| `paintMarks` | (when it holds a paintbrush, on its own or carried) `{file, bytes, files}`: `paint_marks/paint_marks.json` and every file of `paint_marks/` (path: bytes); see Paint marks |
| `energy` | (when it holds a character, or "Every effect" is ticked) `{file, bytes, files}`: `energy/energy_attacks.json` and every file of `energy/` (path: bytes); see Energy attacks |
| `mudSplatter` | (when "Every effect" is ticked) `{file, bytes, pictures, totalBytes}`: `mud_splatter/mud_splatter.json` and how many pictures lie beside it; see Effects: Mud splatter |
| `tyreTracks` | (when "Every effect" is ticked) `{file, bytes, pictures, totalBytes}`: `tyre_tracks/tyre_tracks.json` and how many pictures lie beside it; see Effects: Tyre tracks in paint and mud |
| `paintSplatter` | (when "Every effect" is ticked) `{file, bytes, pictures, totalBytes}`: `paint_splatter/paint_splatter.json` and how many pictures lie beside it; see Effects: Paint splatter |
| `ui` | (when a Game UI theme or racing HUD style is ticked) `{file, bytes, themes, racingStyles, touchStyles, files}`: `ui/ui.json` (the list of the pieces), the theme and style ids packed (`touchStyles`: those with their touch controls there), and every file of `ui/` (path: bytes); see Game UI |
| `fonts` | (when "Our fonts" is ticked) `{file, bytes, files}`: `fonts/fonts.json` (the list of the eight fonts) and every file of `fonts/` (path: bytes); see Fonts |
| `lighting` | (every pack) `{file, bytes, files}`: `lighting/lighting.json` (every lighting look, shot set-up and light fixture) and `lighting/shadow_blots.png` (path: bytes); see the suite's `EXPORTS.md`, Lighting |
| `fitProfiles` | (when it holds a character or a car) `[{profile, file, bytes}]`: each fit profile's file (`fit_profiles/racing.json`; see Fit markers) |

Each entry of `things`:

| Key | Value |
|-----|-------|
| `name` | its name in the Locker |
| `kind` | the file's `extras.kind` (`character`, `monster`, `weapon`, `ride`, `room`, `item`, `vehicle`, `car`), or `equip_set` or `effect` (below). |
| `file` | the .glb, relative to the pack (`/`-separated) |
| `bytes` | the .glb's size in bytes |
| `icon` | (weapons and items, when "Inventory icons" is ticked) `{file, size, bytes}`: its inventory icon beside it (`<name> icon.png`), a square PNG `size` pixels a side (128), transparent background: the picture the Weapon and Item Creators' "Make inventory icon" draws (the thing alone, filling 90% of the square, in the pack's look; halves cleanly to 64, 32 and 16). The same key as an equip set's items carry. `iconError` instead if it could not be drawn |
| `sidecars` | (when it has any) by sidecar: `clips`, `item` or `vehicle` → `{file, bytes}` |
| `clips` | (characters) the animation names in the .glb, in its order |
| `props` | (characters, when its clips hold a prop) `[{file, bytes}]`: each held prop's own .glb beside the character, the files "Export 3D model with props" writes (the potion bottle...) |
| `carried` | (characters carrying gear) `[{slot, file, bytes}]`, `slot` = `rightHand`, `leftArm` (shield) or `leftHand`: each weapon's own .glb, the weapon creator's file, so a game that does not read the character's `design` has the gear to attach at the character's attach points; with "Inventory icons" ticked each also has `icon` (`{file, size, bytes}`: `<name> - carried <slot> icon.png`) |
| `skidMarks` | (rooms) `[{slot, file, bytes}]`, `slot` = the set (`rubber`, `turf`...): each skid marks picture its grounds take (see Skid marks) |
| `timesOfDay` | (rooms whose windows throw light) `slot` = `windowsdark`: the same room, its windows dark. (Outdoor areas set to a time of day) `[{slot, file, bytes}]`, `slot` = the time's id (`dawn`, `day`, `dusk`, `night`, and `dawn.lightsoff`: dawn with its lamps off, when the area has lights): the area's own .glb at each other time, beside the room's (its .glb's `extras.timeOfDay` says what each one is) |
| `cars` | (rooms with a car standing in them) `[{slot, file, bytes}]`, `slot` = the object's id: each car's own .glb beside the room's (see Cars standing in a room) |
| `portraits` | (characters, when ticked) `[{emotion, file, bytes}]`: the face pictures, one PNG (256 px, transparent) for each basic emotion |
| `pictures` | (monsters, always) `[{kind, look, size, file, bytes}]`: its picture (`picture`, 256 px) and icons (`icon`, 128 px; `icon32`, 32 px), transparent PNGs in the `ps1` and `clean` looks (see A monster's pictures) |
| from the file extras, when the file has them | `weaponKind`, `type`, `family`, `body`, `forward`, `size`, `bounds`, `look`, `lighting` (the lighting look its design is shown in: an id of `lighting/lighting.json`), `textureFilter`, `holdNode`, `attachPoints`, `capsuleRadius`, `capsuleHeight`, `clipSet`: the same values as in the .glb (see each kind's section above) |

An equip set (the Game pack's "Equip sets": a character ticked there,
its outfits every character in the pack; see Equip set) is listed after
the things: `name`, `kind` (`equip_set`), `file` (its `equip.json`),
`bytes`, `look`, `body` (its bare body's .glb), `items` (how many),
`slots` (how many in each slot: 0 says the set has nothing for it),
`outfits` (`[{name, items}]`: how many each outfit wears), `skipped` (as
in its `equip.json`) and `files` (every file of the set, path: bytes).

A whole place (the Game pack's "Whole places": Sunny Court or a dungeon
ticked; see Whole places) is listed after the effects as a thing of
`kind` `building`: `name`, `dungeon` (its kind, when it is one), `look`,
`file` (its join file, `places/<place>/<name>.building.json`), `bytes`,
`rooms` (each: `key`, `name`, `floor`, `role`, `room`: its `.room.json`,
`file`: its `.glb`, `bytes`, and `skidMarks` / `timesOfDay` / `cars` as a room
thing has them) and `files` (every file of the place, path: bytes). The
ready places need nothing saved to the Locker.

Effects (every library effect and emote, when ticked; always the ones the
`events` of a packed character's clips and the `effects` of a packed
monster's name, and those a summon goes on
to: `summon_rise`, `summon_portal`, `summon_gather`, `summon_swirl`,
`summon_materialise`; and with a car every racing and fire effect, with
the rigs its seats take) are listed as things
of `kind` `effect`: `name`, `file` (the flipbook sheet PNG), `bytes`,
`sidecars.vfx` (the `.vfx.json` beside it: the Effects section below; an
emote also `sidecars.pixelforge`, its sprite to edit, and
`sidecars.palette`),
as the Effects page writes them, as authored (untinted, not voxel), and
`rigs` when it uses any: `[{file, bytes, effects}]`, each rig's file and
the effects it is for.

An anime character carries the face pictures the Save menu's "Faces in
.glb" asks for (Standard unless changed), and is made on every processor
core, as the Save menu's own export is: the same file, byte for byte
(`test/pack_faces_test.dart`).

A non-anime character is packed as its own creator exports it (its .glb
and `clips` sidecar, `kind` `character`; `extras.model` `realistic` in the
file), with what it carries in `carried`, as an anime one's. It has no
`portraits` or `props`, and no equip set: its clothes are its own skin
(`test/pack_non_anime_test.dart`).

A thing that could not be made has `name`, `kind` and `error` instead, and
no files. Every file in the folder is listed in `pack.json`.
Checked by `apps/character_creator/test/game_pack_test.dart` (one of each
kind: the list matches the files, every file is the creator's own export,
engine3d reads every .glb back; a monster, effects, portraits, a
character's props and its carried weapons: the same test file; a whole
place: `place_export_test.dart`; a room's skid marks, other times of day and
cars, the files "Export 3D model" writes: `pack_room_files_test.dart`;
inventory icons, read back from the list
as square pictures of the thing: `pack_icons_test.dart`).

## Fit markers: what works with what (`fitMarkers`)

The creators never refuse a combination: a 2 m character can be put in a
low coupe. A fit marker says how well it works, in the files themselves,
so a game (or the AI writing it) can choose. Markers belong to a profile,
one per kind of game; each file keeps them under `extras.fitMarkers.<profile>`,
and the profile's own file says what the words mean. Every block has
`profile`, `version` (`fit-profile/1`) and `blocks: false`. Made by
car_kit's `fit_markers.dart`; read back from the files by
`packages/car_kit/test/fit_markers_export_test.dart` (every body, every
seat, grown-ups from short to the tallest, the base bodies, a child, a
hat, big hair) and `apps/character_creator/test/game_pack_test.dart`.
Sheet: `packages/car_kit/tool/fit_marker_sheet_test.dart`. Report of
every yellow and red over every body, seat and size:
`packages/car_kit/tool/fit_conflict_report_test.dart` (`OUT=<dir>`:
`fit_conflicts.md`).

Three levels, the same in every profile, graded by how much it shows:

- `green`: no conflicts at all; works best.
- `yellow`: technically works, with something small and barely visible:
  a slight clip (a knee grazing the wheel by a few millimetres, the head
  just touching the roof lining) or a small change (the hat moved to the
  seat, the hair pressed flat). Yellow does not mean don't use it: it
  means there is something small somewhere that might bother you if you
  knew about it.
- `red`: clearly looks bad (the knees through the wheel, the head through
  the roof, the hands nowhere near the wheel). Still possible, never
  refused.

Never a level without its reason: every yellow and red lists its
`conflicts`, each with `code`, `level`, `part` (what of the character:
`right knee`, `left shin`, `head`, `hat`, `hair`, `hands`), `into` (what
of the car: `steering wheel`, `steering column`, `dash`, `roof lining`...),
`node` (where in the car file: `steering`, `dash`, `cabin.lining`,
`cabin`, a `seat_<id>`), `mm` (how far) and `says` (a sentence: "the
right knee is 16 mm into the steering wheel"). Cut-off: a clip up to
10 mm (`cutoffs.yellowClipMm`) is yellow, deeper is red; every conflict
gives its mm, so a game can draw its own line.

### Gear: `fitMarkers.gear`

In an anime character's .glb when it carries something not made for an
anime body: now, a gun. Nothing is refused: the gun, its attach point and
its clips are all there. The usual block, `marker` `red`, one conflict an
item: `code` `gunNotForAnimeBody`, `part` (`hand R`), `into` (the weapon's
type id) and `says`. No block: everything carried suits the body. A game
that hands guns out itself reads the gun's own file: `extras.gun.bodies`.
Checked by `apps/character_creator/test/gun_moves_test.dart`.

### Racing (driving): `fitMarkers.racing`

Which character sizes look right in which cars. Only what a player sees
is judged (head under the roof, body inside, hands on the wheel, knees
clear of it): the feet and the pedals are not.

Conflicts: `headInRoof` (the top of the head, or a hat that stays on,
at or into the roof lining; `mm` into it, 0 or less: that close, nearer
than the 20 mm a head keeps), `legInto` (a thigh, knee or shin into the
steering wheel, its column or the dash; `mm` into it), `handsShort` (the
hands do not reach the rim and rest on the knees: always red; `mm`
short), `hairFlattened` (the hair pressed flat against the roof lining,
back glass or side windows: yellow; `mm` the most any of it moves; the
file has the flattened hair, `carSeats` `hairMesh`), `hatOff` (a
driver's hat too tall for the roof comes off onto the empty front seat:
yellow; `carSeats` `hatOff`). Notes (not conflicts, a green can have
them): `seatLowered`, `seatReclined`, `holdsLow` (hands lower on the rim
than ten to two).

A **car's .glb** (extras `fitMarkers.racing`): `body`, `heights` (the
heights the Character Creator makes, metres), `measuredOn`, and
`seats`, by seat id:

| Field | What |
|-------|------|
| `node`, `driver` | the seat's node in the file (`seat_<id>`) and whether it is the driver's |
| `bodies` | by base body (`slim`, `lean`, `kid`: the creator's base bodies), each at every step of its height slider, bare-headed: `heights` [from, to] it makes, `green` [from, to] (null: none), `works` [from, to] (green or yellow), `bands` (every run of heights the same way: `from`, `to`, `marker`, `conflicts` (`code`, `level`, `part`, `into`, `node`, `mm` [least, most] over the run), `notes`), `shorter` and `taller` (the band just outside `works`; null: nothing outside) |
| `hatTooTall` | `{what: 'off', onto: 'seat_<id>', level: 'yellow'}` for the driver (the hat goes on the empty seat beside them), `{what: 'staysOn', conflict: 'headInRoof'}` for anyone else |
| `hairTooTall` | `{what: 'flattened', level: 'yellow'}` |

A **character's .glb** (extras `fitMarkers.racing`, beside `carSeats`):
`height` (metres), `drives` (by car body: the driver's seat level) and
`seats` (every body and seat: `body`, `seat`, `driver`, `marker`,
`conflicts`, `notes`). These are exact for that character (its hair,
hat, clothes and every slider); a car's bands are a guide by height.

The **profile file**, `fit_profiles/racing.json` (in a game pack with a
character or a car): `kind: 'fit_profile'`, `version`, `profile`,
`label`, `blocks: false`, `about`, `markers` (each level in words),
`cutoffs`, `conflicts` and `notes` (each code's meaning), `heights`,
`where` (where each file keeps its markers) and `bodies` (every car
body's `seats`, as each plainly built body's own file has them).

### Cloth markers: hanging clothes in each move (`clothMarkers`)

A character in a long skirt or armour tassets carries, in
its own .glb (file extras `clothMarkers`; none when it wears no hanging
cloth), how well the cloth works in each of its moves. The same three
levels as the fit markers, and never a refusal (`blocks: false`): a game
(or the AI writing it) can skip a red move for that outfit, pick another
clip, or use it anyway. Made by `lib/src/cloth_markers.dart` with the
same measures the cloth tests use; read back from the exported file by
`test/cloth_markers_test.dart` (every base in each of the two).

| Field | What |
|-------|------|
| `version` | `cloth-markers/1` |
| `about` | the levels in words |
| `cutoffs` | `clearMm` (a leg out by this or less is nothing), `yellowMm` (up to this: yellow; deeper: red), `offFloorMm` (on its knees, cloth resting further than this off the floor: yellow); millimetres at the character's own size (10, 50 and 55 at the reference height; 140 off the floor on the Mini frame) |
| `moments`, `checked` | how many moments of each move were measured (12, evenly through it) and how many moves |
| `moves` | by move id (the clip's name without `@loadout`), **only the moves that are not green**: `marker` (`yellow` or `red`: the worst of its conflicts) and `conflicts` |

Each conflict: `code`, `level`, `part`, `mm` (the most, over the move),
`time` (seconds into the move, where it is worst) and `says` (a
sentence). Codes:

- `legThroughCloth`: a thigh, knee or shin shows through the cloth
  (`part`: `left knee`, `right thigh`...). Coming out from under the hem
  is not counted, only passing through the cloth. Mostly deep squats,
  wall and ladder climbs, and lying down.
- `clothOffFloor`: on its knees (kneel, the kneeling bows), some
  of the cloth rests off the floor: tucked under the body or against the
  folded legs. The measure cannot tell hidden cloth from cloth that
  shows, so this is always yellow, never red.

A move not listed is green. Every conflict gives its mm, so a game can
draw its own line.

### Shoe markers: shins that stand out of the shoes (`shoeMarkers`)

Thick legs over small feet (both sliders near their ends) can be wider
than a shoe's collar: the leg then stands out through the shoe. (A shoe's
collar is skinned to the shin and the foot by the same shares as the leg in
it, so on every body and in every shoe a leg that is in standing stays in
moving, to within 4 mm; greaves can sink further into the shoe, and are
marked then; read back by `test/legwear_shoe_fit_test.dart`.) Such a
character's own .glb says so (file extras `shoeMarkers`; **none when its
shoes take its shins**, which is nearly everyone). The same three levels
as the fit markers, and never a refusal (`blocks: false`): a game (or the
AI writing it) can pick another shoe, long trousers or another move for
that character, or use it anyway. It is measured on the shoe and the bare
leg as built for that body and its sliders, not taken from a list.

**Crew socks are in the file on every body** whose calf is bare or in
leggings, in every shoe with a collar (the shortest, stoutest body's used
to be left out), and are left out under trousers. Read back by
`test/sock_shows_test.dart`.

**Socks and greaves bend with the ankle and the shoe**: crew socks and
greaves (`armour_greaves`) are skinned to the shin and the foot joints just
as the leg inside them, in every clip, and go down into the shoe on the
leg (greaves' plate ends at the shoe's rim, over a tall boot too). So a
sock is out of a shoe only where the shin is, and `shinOutOfShoe` stands
for both. Greaves stand off the leg and can go through a shoe on their own
(on the shortest, fattest legs; a little on a big child's or a small
adult's in the quilted platform hi-tops, whose shaft reaches the knee
cop): then there is a second conflict, `legwearThroughShoe`.

Made by `lib/src/shoe_markers.dart` with the same measure the legwear test
uses; read back from the exported file by `test/shoe_bodies_test.dart`
(every shoe on every base), `test/legwear_shoe_fit_test.dart` and
`test/sock_shoe_fit_test.dart` (socks and greaves, in every move).

| Field | What |
|-------|------|
| `version` | `shoe-markers/1` |
| `about` | the levels in words |
| `cutoffs` | `clearMm` (standing, out by this or less is nothing), `bentClearMm` (the same with the ankles bent), `yellowMm` (up to this: yellow; more: red); millimetres of that character |
| `shoe` | the shoe's part id |
| `covered` | true: the hems of what it wears lie over the shoes and hide it, so every level is yellow at most (in shorts it would show) |
| `marker`, `conflicts` | standing, and so in any move: `green`, `yellow` or `red`, and why (empty when green) |
| `checked` | the moves measured with the ankles bent: `walk`, `run`, `kneel` (other moves are not measured: one that kneels does about the same as `kneel`) |
| `moves` | by move id, **only the checked moves that are not green**: `marker` and `conflicts` |

Each conflict: `code` (`shinOutOfShoe`, or `legwearThroughShoe`: the socks
slot's own mesh), `level`, `part` (`shins` or `socks`), `into` (`shoes`),
`mm` (the furthest a point of the leg under the shoe's rim is from the
shoe's outside; for greaves also how deep their plate sinks through it),
`time` (in a move: seconds into it, where it is
worst) and `says` (a sentence). Shoes with no collar round the leg (low
heels, bare feet) never have a block.

Of the 11 base sizes: the quilted platform hi-tops on the Mini frame
(small, normal and big) are green standing, yellow or red walking and red
kneeling; and the fattest legs over the smallest feet are
marked in every shoe with a collar but the puffy skate shoes and the grind
shoes.

### What a body is meant for: `fitMarkers.body`

A small or far-stretched body is for **background characters** (children,
goblins and the like) that do a few simple things, not for a character that
is played. Its .glb says so in `extras.fitMarkers.body`: `marker` `yellow`,
`use` `"npc"`, `blocks: false`, and one conflict with `code` `small` (the
Mini frame), `veryShort` or `veryTall` (the height and legs sliders both at
their far end) and `says`, the same note the creator shows by the size sliders:
"Really only for certain types of NPCs (kids, goblins and the like): it
doesn't work with everything. Some moves, clothes, spells and cars won't look
right on it." Every move is still in the file, but not every
move, garment, spell or vehicle looks right on it, and those are not worked
on further: pick from what does. Any other body has no `fitMarkers.body`.
Test: `test/body_use_test.dart`.

### Moves (a body running into itself): `fitMarkers.moves`

Every move plays on every character, but not every body can do every
move cleanly: a short, wide body's arms cannot get round its big head, a
padded vest is thicker than the arms' room, long hair lies through a
raised shoulder. Each move's clip in a character's .glb says how well it
fits **that** character, and the file's `extras.fitMarkers.moves` gathers
them:

```json
"fitMarkers": {"moves": {
  "profile": "moves", "version": "fit-profile/1", "blocks": false,
  "marker": "red",
  "cutoffs": {"yellowClipMm": 25, "redClipMm": 60},
  "counts": {"green": 273, "yellow": 121, "red": 16},
  "clips": {"ledgeDrop": {"marker": "red", "conflicts": [
    {"code": "armInHead", "level": "red", "part": "right fore arm",
     "into": "head", "node": "lowerArmR", "mm": 150, "time": 0.325,
     "says": "the right fore arm goes 150 mm into the head"}]}}
}}
```

- Each clip's own extras have `fit`: `marker` (`green`, `yellow`, `red`)
  and, unless green, its `conflicts`. `fitMarkers.moves.clips` lists every
  yellow and red clip again (a clip not listed there is green); `counts`
  counts them all and `marker` is the worst. The seat and driver clips
  (`carSeat_`, `carDrive_`) are not in it: `fitMarkers.racing` judges
  those.
- What is measured: the character's own skinned triangles (body,
  clothes, hair, hat, a bag on the trunk) at eight moments of the clip.
  Codes: `armInTrunk` (a fore arm or hand in the hips, spine or chest),
  `armInHead`, `armInLeg` (in a thigh or shin), `legInLeg` (a shin or
  foot in the other leg), `handInHand` (a hand or fore arm in the other),
  `underFloor` (anything of the body under the floor), `hairInBody` (the
  hair, or what is worn on the head, in the trunk or an arm) and
  `bagInBody` (a bag in the trunk, or an arm in the bag).
- **Set on the character's own shoes.** The dances, the push-ups and the
  moves on tiptoe or heel are baked with this character's shoes on the
  floor (a dipping foot tips at the ankle, the hips take the rest, eased
  in and out), so a game needs no foot fix of its own on flat ground. A shoe passing
  the other leg is not tipped into it, and a move played once starts and
  ends as made, so it follows on from the one before.
- **Against the base bodies.** Hands on the thighs when kneeling, crossed
  arms and a fist at the mouth are deep in the body on purpose. So a
  conflict is how much deeper this character goes than the same move does
  on the base bodies (Juno and Kei, the worst of the two, scaled to the
  character's size): `mm` is that difference, `says` gives the whole
  depth and the base bodies'. More than 25 mm deeper is yellow, more than
  60 mm red (`cutoffs`); every conflict has its `mm`, so a game can draw
  its own line. The base bodies themselves are green throughout.
- `part` is what goes in, `into` what it goes into (`floor` for
  `underFloor`), `node` the joint to look at in the file, `time` the
  moment of the clip (seconds) it is worst at.
- Nothing is refused or changed: a red clip is in the file as made. A
  game (or the AI writing it) reads the marker and offers the move,
  swaps it for another of the same group (`clips.<name>.group`), or
  plays it anyway.
- A loadout's variant (`<move>@<loadout>`) is measured against the same
  variant on the base bodies.

Made where the clips are baked (`apps/character_creator/lib/src/move_fit.dart`,
`glb_moves.dart`'s `bakeGlbClip`; the base bodies' numbers:
`lib/src/move_fit_base.dart`, written by `tool/move_fit_test.dart`
`PART=base`, to be written again when a move, a base body or the
measuring changes) and gathered by character_kit's
`move_fit_markers.dart`. Read back from the files by
`apps/character_creator/test/move_fit_export_test.dart` (a base body:
every move marked, none red; the short wide body: red where its arms
meet its head, checked against the file's own triangles at that moment).
To see them: `tool/move_fit_test.dart` measures every move of fourteen
hard cases from their exported files (`worst.md`), and
`tool/move_fit_sheet_test.dart` pictures any of them from the front,
the side and the back with close-ups.

## Effects: `<name>.png` + `<name>.vfx.json`

Game effects (JRPG style) made entirely in code by `packages/vfx_kit`: no
bought or downloaded art. Engine-agnostic: a flipbook sprite sheet plus a
JSON sidecar. Made headless by `tool/fx_export_test.dart`:

    cd apps/character_creator
    flutter test tool/fx_export_test.dart --dart-define=OUT=/some/dir

Options: `OUT=` folder (default `build/fx`); `FRAME=` the size in pixels
the drawings are drawn at (default: each effect's own; an effect with
room round its drawing has a frame that much bigger, see Sidecar). Also writes `fx.png`, `smoke.png` and `emotes.png`, preview
sheets for people (dark/grey background, not for games).

Effects now: `heal_sparkles` (looping rising green/gold twinkles, stand it
at the feet), `hit_spark` (one-shot white burst: streaks, flash, shock
ring), `smoke_puff` (one-shot grey puff, alpha), `magic_ring` (looping
blue-violet ring with motes).

**Smoke family** (vape magic: characters inhale and blow coloured smoke;
all alpha-blended, dithered, authored white):

| effect | what | pivot |
|---|---|---|
| `smoke_cloud_big` | one-shot fat billowing cloud that engulfs head and shoulders, curls peel off the edge | the head |
| `smoke_jet` | one-shot exhale: narrow stream that widens and breaks into billows; `aimDegrees` 0 | the cast point |
| `smoke_rings` | one-shot chain of three drifting shaded rings; `aimDegrees` 0 | the cast point |
| `smoke_wisps` | one-shot thin curling tendrils as smoke dissipates | where the smoke was |
| `smoke_haze` | looping slow lingering haze | the floor / scene |
| `smoke_burst_hand` | one-shot cloud bursting out around a point | the palm |
| `smoke_trick` | one-shot dense rope that loops in the air, holds, then drifts and fades; `aimDegrees` 0 | the cast point |

Each is also exported tinted: `<name>_cyan.png` / `<name>_violet.png` (+
sidecars). Clouds are drawn as lobed `billow` sprites lit from the upper
left (white tops, cool grey undersides); a tint colours the body and
shadows while lit tops stay whiter. Aimed effects carry `aimDegrees` (the
direction they point as authored, 0 = right): rotate the billboard about
its pivot by (wanted direction - aimDegrees), or mirror it for left.

**Summon family** (a summoning: blown smoke gathers on a spot, swirls and
a monster forms out of it; alpha-blended, dithered, authored white, pivot
on the ground where the monster will stand, like the smoke it is tintable):

| effect | what | pivot |
|---|---|---|
| `summon_gather` | one-shot: smoke pours down onto the spot and starts to turn | the feet / the spot |
| `summon_swirl` | looping column of smoke spinning round the spot | the feet / the spot |
| `summon_materialise` | one-shot: the swirl tightens, bursts in a ring and clears, glints and haze | the feet / the spot |
| `summon_fog` | one-shot: the cloud blown down rolls out over the ground both ways and lies there as a low fog (knee high at most, thin at the edges), 6 m across | the feet / where it hits the ground |
| `summon_rise` | one-shot: the fog churning up low on the spot while the monster rises out of it (its `reveal`: from the bottom) | the feet / the spot |
| `summon_ring` | one-shot: one big smoke ring blown ahead, growing as it goes (`aimDegrees` 0, like `smoke_rings`) | the cast point |
| `summon_portal` | one-shot: the ring standing up as a portal, rising out of the ground, a swirl in its middle; holds while the monster walks out, then closes (its `reveal`: from the front, with its `doorway`) | the feet / the spot |

Smoke that turns round its emitter uses the emitter key `swirl`:
`[radius, turnsPerSecond, tilt, radiusAtEnd]` (the radius in metres, the
circle flattened to `tilt` of its height as seen from the camera, the radius
grown or shrunk to `radiusAtEnd` times by the end of each particle's life).

`summon_materialise` also carries `reveal` in its sidecar: how the summoned
monster appears out of the smoke, for a game to dissolve the model in:

    "reveal": {"start": 0.5, "seconds": 1.5, "from": "bottom",
               "noise": 0.35, "edge": 0.14, "edgeColour": "#FFE6D4FF"}

`start` is seconds after the effect starts, `from` is `bottom`, `top` or
`centre`. Each triangle of the model gets a key from its middle:
`key = base * (1 - noise) + random * noise`, where `base` is its height
from 0 at the feet to 1 at the top (`top`: 1 - that; `centre`: its distance
from the middle, 0 to 1) and `random` a 0-1 number per triangle. With
`progress` = smoothstep of `(time - start) / seconds` and
`front = progress * (1 + edge)`: a triangle with `key < front - edge` is
shown, `key < front` is drawn in `edgeColour` (unlit, the glowing edge),
anything else is hidden. engine3d's `Dissolve` does this
(`Dissolve(node, key: reveal.key).apply(front: ..., band: ..., edge: ...)`).

`from: "front"` (`summon_portal`) is a model walking out through a
doorway: `base` is `1 - depth`, depth 0 at the back of the model's box to
1 at its front (the way it faces, +Z), and `progress` is steady
(`(time - start) / seconds`, no smoothstep). The model walks its own
length (back to front) in `seconds`, its front at the ring when the
reveal starts: pace = length / seconds m/s, and its walk clip plays at
pace / the clip's `rootSpeed`. Such a reveal also has the ring's size:

    "doorway": 1.9, "doorwayHeight": 0.5225

the ring is `doorway` metres across, its middle `doorwayHeight` above the
pivot (sunk partway into the ground: it rises out of it as an arch).
What has walked past the ring is shown wherever it is, so the model must
fit inside the ring seen from the front: for a model `w` x `h` metres,
play the effect (its billboard) `s` times bigger, the smallest `s` >= 1
with `(0.55 w)^2 + max(s doorwayHeight, 1.05 h - s doorwayHeight)^2 <=
(s doorway / 2)^2` (vfx_kit's `Reveal.fitScale(w, h)`).

**Spell and item effects** (vape magic: all magic is cast by blowing smoke,
so each spell is smoke plus the element's own shapes; alpha-blended and
dithered unless noted). Elements come as a cast and an impact:
`<element>_cast` is a smoke jet from the cast point (`aimDegrees` 0, pivot on the
cast point = the jet's start), `<element>` is the impact at the target (pivot on the target's
feet).

| effect | what |
|---|---|
| `vape_lightning_cast` / `vape_lightning` | dark storm smoke with crackles / a big storm cloud sparking and firing jagged bolts down onto the target |
| `vape_water_cast` / `vape_water` | thick deep-blue smoke with white-rimmed curling wave crests (woodblock style) rolling out / a wave that crashes with foam |
| `vape_fire_cast` / `vape_fire` | red-orange smoke curling into flame tongues with yellow-white rims / smoke igniting into flames and sparks |
| `vape_earth_cast` / `vape_earth` | brown smoke blown down that spreads along the ground (the ground is 1 m below the mouth) with shaking debris / dust, rock spikes and chunks erupting |
| `vape_ice_cast` / `vape_ice` | frosty pale-blue vapour with ice shards and glints / vapour freezing into a faceted crystal cluster |
| `vape_wind` | smoke swept into curved gust streaks (aimed) |
| `vape_holy`, `vape_dark`, `vape_poison` | luminous white pillar with gold motes; swirling black-violet smoke; sickly green smoke with bubbles |
| `vape_heal`, `vape_barrier`, `vape_revive` | soft green healing vapour; swirling shell with hexagons; warm vapour with falling feathers |
| `buff_up`, `debuff_down`, `level_up`, `item_pickup`, `coin_burst`, `critical_flash` | additive (coins alpha): rising green arrows; falling red arrows; flash, ring, stars; sparkle pop; tumbling coins; big white impact star |

**Batch 2.** Casts for the non-elemental spells: `vape_wind_cast`,
`vape_holy_cast`, `vape_dark_cast`, `vape_poison_cast`, `vape_heal_cast`,
`vape_barrier_cast`, `vape_revive_cast` (smoke jets from the cast point,
`aimDegrees` 0, pivot on the cast point, each in the spell's colour). The old ids
(`vape_wind`, `vape_holy`, ...) stay as the impacts, unchanged (no renames).
`buff_up` / `debuff_down` are now alpha-blended chunky arrows (green and
gold up; purple and red down) with a few sparkles; `coin_burst` throws big
gold coins that tumble, land and bounce twice (frame 1.8 m, ground 0.45 m
below the pivot); `vape_earth_cast` has denser debris and dust;
`vape_revive` has big white-gold rocking feathers.

**Status loops** (looping, sit on a character; pivot noted): `poison_bubbles`
(waist), `sleep_zzz` (just above the head, floating Z letters), `stun_stars`
(head centre, stars circling), `confuse_swirl` (head, rising spiral),
`burn_embers` (waist, additive), `freeze_frost` (body centre, additive).
`status.png` is their preview sheet. New sprites `bigArrow` and `letterZ`.

New sprites: `flame`, `shard`, `bolt` (hangs up from the origin, length 2 x
size), `rock`, `feather`, `arrow`, `coin`, `hex`, `crest` (hooked wave/flame
curl with a bright rim). Aimed ones (`streak`, `flame`, `shard`, `arrow`,
`crest`) point along their motion. New optional emitter key `offset`
`[x, y]` (metres) shifts the spawn point. `spells.png` is the preview sheet.

**Batch 3** (all one-shots unless noted; `tool/b3.dart` in vfx_kit makes the
preview sheet). Weapon hits, pivot on the point of impact: `sword_slash`
(bright arc trail), `heavy_slash` (wide warm arc, sparks, ring), `pierce`
(thrust streak into a flash, `aimDegrees` 0, pivot at the tip), `blunt_hit`
(alpha: shock rings and dust), `shield_block` (flash, hexagon and ring,
sparks), `parry_clang` (cross flash and sparks), `punch_impact`,
`kick_impact`. Bigger impacts for strong spells: `vape_fire_big`,
`vape_ice_big`, `vape_lightning_big`, `vape_water_big`, `vape_earth_big`
(the element impact with more and bigger lobes, a wider frame and a second
wave; same pivot rule as the small ones; listed with Vape spells). Field
effects (alpha, pivot at the feet unless noted): `footstep_dust`,
`landing_dust`, `splash_small` (water step), `save_point_glow` (looping
pillar of soft vapour with motes, pivot at the base), `teleport_in` /
`teleport_out` (vapour swirling in / out around a pillar flash),
`chest_open_sparkle` (additive gold stars, pivot at the opening),
`door_dust` (pivot mid doorway).

**Batch 4** (one-shots, additive unless noted; `tool/b4.dart` makes the
preview sheet). Big tiers for the other vape spells: `vape_wind_big`,
`vape_holy_big`, `vape_dark_big`, `vape_poison_big` (same anchor as the
small ones). Status-on-hit flashes, played once when a status lands:
`poison_hit`, `burn_hit`, `freeze_hit` (anchor chest), `sleep_hit`,
`stun_hit`, `confuse_hit` (anchor head); each is a flash, a ring and a
spray in the status colour. Items: `potion_drink_glow` (pink) and
`ether_glow` (blue), rising sparkles at the chest; `elixir_burst` (gold
burst and rings, chest); `phoenix_down_rise` (alpha: flame-coloured vapour,
red-gold feathers and flames rising, anchor feet); `bomb_throw_explosion`
(flash, shock ring, flames and sparks, chest). Misc, all anchored at the
chest: `miss_whiff` (alpha, aimed right: swooshes and puffs), `guard_up`
(ring and hexagons snapping out around the body), `counter_flash` (warm
star flash, inward ring, streaks).

**Batch 5** (`tool/b5.dart` makes the preview sheet). Combo vape spells,
each a cast (jet from `castPoint`, reach 2.5 m, `travelSeconds`) plus an
impact: `vape_steam` (fire+water, hips), `vape_thunderstorm`
(lightning+water, feet), `vape_magma` (fire+earth, hips), `vape_blizzard`
(ice+wind, hips), `vape_toxic_fog` (poison+dark, hips), `vape_radiant`
(holy+wind, feet); casts are `<id>_cast`. Smoke-ring tricks as spells (casts
only): `vape_ring_shot_cast`, `vape_ring_barrage_cast`,
`vape_jellyfish_cast`, and `vape_french_inhale` (anchor mouth: smoke drawn
in around nose and lips). Combat: `block_spark_big`, `crit_star_burst`
(chest), `ko_spiral` (head), `revive_beam`, `level_up_column` (feet). World
loops: `quest_marker_bounce` (chevron, anchor head), `interact_sparkle`
(chest), `save_crystal_glow` (feet). All sit in the Vape spells (`vape_`)
or Effects groups.

**Batch 6: magic** (all additive, the Magic group; `tool/b6.dart` in
vfx_kit makes the preview sheet, `b6.dart <out> tints` the tinted rows).
`lightning_strike` (three jagged bolts about 2.3 m tall striking down a
beat apart, ground flash, sparks, crackles; feet), `lightning_dome`
(looping crackling sphere about 2 m across with a band round its middle
and arcs; hips), `fire_stream` (flame stream, `aimDegrees` 0, reach 2.5 m,
`travelSeconds` 0.38; castPoint), `frost_bolt` (a spinning ice spike flying
2.5 m in 0.31 s with a frost trail; castPoint, aimed), `cast_circle`
(looping glowing circle on the ground; feet), `fire_ring` (looping ring of
flames on the ground with swirling sparks; feet), `ice_slash` (icy arc
throwing shards; chest), `energy_slash` (flash, rays and curling filaments
with a cut across; chest), `energy_pillar` (a column of rays and sparkles
bursting up about 2.3 m; feet), `spike_burst` (a spiky ball of fire where
a hit lands; chest), `spiral_beam` (a beam with two ribbons winding round
it, reach 2.5 m, `travelSeconds` 0.42; castPoint, aimed). `cast_circle`,
`energy_slash`, `energy_pillar` and `spiral_beam` are made white and carry
a tint as made (gold, violet, violet-pink, teal; in `tint`); the Effects
screen offers gold, red, teal, violet, blue and white instead, exported as
`<name>_<tint>`. New sprite `zap` (a short jagged electric arc along its
motion). New optional emitter key `flatten` (0..1): for `circle` and
`ring` emitters the spawn area's height is squashed to that fraction, so a
ring lies on the ground as a game camera sees it (0.32 here); absent = 0,
round.

**A circle round something big** (a car, a boss): `cast_circle` is an
upright picture of a ring as a camera sees it, right for a person standing
in it, but drawn over a car it looks as if it floats in the air. Use
`cast_circle_flat` for those: the same ring seen from straight above, with
`flat` in its sidecar. Lay it on the ground at the pivot (right in the
frame along +x, up along -z), a centimetre up, drawn with the depth buffer
like the ground itself: whatever stands in it hides its far side. It is
1.4 m across; scale it to go right round. Its sparks are
`cast_circle_rise`, a few over half a metre of the ring: stand about twelve
round it, upright and depth-tested, each starting at another frame. Both
come in the same tints. The voxel `cast_circle` and `fire_ring` already lie
round in three dimensions.

**Field** (the Effects screen's Field group, `field.dart` in vfx_kit; all
loop without a seam and have voxel versions; anchor `feet`, pivot on the
ground). Weather tiles (`tile: true`, see the sidecar's `tile`): `rain`
(alpha, 16 frames at 24 fps, drawn at full resolution so drops are 1 px)
and `snow` (alpha, 48 frames at 12 fps, flakes drifting side to side) are
each one 2 m tile from the ground up: frames laid side by side and stacked
meet without seams, and every particle comes back where it started, so the
loop has no seam either. Tilt rain for slanting rain. `rain_splashes`
(`tile` and `strip: true`) is one 2 m strip of splash ticks along the
ground line (the pivot): lay it once at ground level under the rain, side
by side; same 16 frames at 24 fps as `rain`, so they stay in step.
`save_point_glow` (redrawn: a bright ring on the ground, a disc that pulses
over the 2 s loop, rising motes; additive). `treasure_sparkle` (additive
gold glints winking over an item and a few rising motes; looping, unlike
the one-shot `chest_open_sparkle`). Exit markers, additive, made white and
carrying the tint `#FF30E0FF` (cyan) like the tintable magic (the Effects
screen offers the magic tints, exported as `<name>_<tint>`): `exit_arrows`
(three arrows gliding toward the exit, `aimDegrees` 0; in voxels they lie
flat on the ground along +x), `exit_column` (a shaft of light about 1.5 m
tall with motes rising inside), `exit_edge` (a low curtain of rising motes
2 m wide in the picture's plane, for the edge of an area; set copies side
by side). Optional effect keys (absent = false): `tile` (the frame is one
tile: particles wrap round its edges; on a volume every particle lives
exactly one loop and its travel over the loop is rounded to whole tiles,
and `drag`/`gravity` are not used), `strip` (with `tile`: only x wraps).

**Road** (`road.dart` in vfx_kit): the rim-scrape sparks a bare rim
throws on the road, `rim_sparks_light`, `rim_sparks`, `rim_sparks_shower`
seen from the side (`aimDegrees` 180, thrown backwards) and
`rim_sparks_light_end`, `rim_sparks_end`, `rim_sparks_shower_end` seen
end on (pivot x 0.5); looping, additive, anchor `rimContact`: where a rim
touches the road, the car's `tyres.wheels.<wheel>.rimContacts`; the pivot
on the road, 4 to 16 px up from the frame's bottom edge (go by `pivot`);
each frame `billboardMetres` x 64 px square, so their frame sizes differ
(see Cars: Tyres, which also says how
to stand the three pictures). A car's .glb carries them too.

**Fire** (`fire.dart`, `fire_rig.dart` in vfx_kit; master list 10j7):
four kinds, each in four sizes, `fire_<kind>_<size>`:
- `wood`: the plain one, a rubbish or camp fire (warm tongues, embers,
  grey smoke);
- `electrical`: wiring burning (blue-white arcs and flashes, falling
  sparks, a sputtering flame with a teal foot, thin acrid smoke);
- `gas`: a leak alight, a hard jet blue at the nozzle going yellow then
  orange; `aimDegrees` 90 (authored pointing up: turn it to the leak);
- `engine`: oil burning under a bonnet (low dirty-red fire, tongues out
  sideways, flaming drips, thick black smoke).
Sizes `smoulder`, `small`, `medium`, `ablaze` (`billboardMetres` 1-3.6
m, growing upward: an engine fire is never wider than a bonnet). All
loop without a seam (16 frames at 16 fps), alpha blended (dark smoke,
opaque cel flames over it, dithered), anchor `feet`, pivot (0.5, about
0.9): where the fire sits.

A fire on a thing with a shape (a car) is not one card, which reads as a
sticker: it is a **rig** of many small cards. Their flipbooks are the
`fire_part_*` effects (each 16 frames at 16 fps, looping): `flames_wood`,
`flames_oil`, `flames_wire` (a clump of tongues, 1 m frame), `seam_wood`,
`seam_oil`, `seam_wire` (low flame along a shut line, 1 m), `smoke_grey`,
`smoke_black`, `smoke_acrid` (2.4 m), `arcs` (electrical arcs, 1.2 m,
pivot in the middle), `ball_blue`, `ball_orange` (balls of flame along a
jet, pivot in the middle), `glow` (the glow pool on the ground, 2 m,
additive). Exporting a fire from the Effects screen also writes its
rigs at their standard seats and the parts they use.

**Fire rig: `<name>.firerig.json`** (`format: "vfx-fire-rig/1"`), named
`fire_rig_<seat>_<kind>_<size>`: the panel, line and point rigs of wood,
electrical and engine fires, and the gas jet (`fire_rig_jet_gas_<size>`).
Built at a standard seat (a kei car's 1.2 x 0.7 m bonnet, a 0.8 m line);
for another size a game calls the same vfx_kit function at its own
(`fireRigPanel(kind, size, width:, length:)`, `fireRigLine(kind, size,
width:, depth:)`, `fireRigPoint(kind, size)`, `fireRigJet(size)`): the
same seat always gives the same rig.

| key | meaning |
|---|---|
| `name`, `seat` | its name; what it was laid out for: `panel` (a shut panel: flame along its shut lines, clumps through its middle as it grows), `line` (a window's sill, a body's sill, an arch, a grille: low flame just outside, clumps behind it up to its depth inside), `point` (inside something: wiring under a dash; electrical adds arcs) or `jet` (a leak along +z) |
| `space` | seat space, metres: origin the seat's middle, +x along it to the right, +y out of it (up), +z forward (a panel) or outward (an opening). A car's file says where its seats are (Cars: Fire seats) |
| `cards` | each: `effect` (its flipbook's name), `at` `[x, y, z]` (its pivot, seat space), `scale` (times the effect's `billboardMetres`), `frame` (frames to start ahead), `facing` (`upright`: turned about the vertical to the camera; `axis`: turned about `dir` to the camera, shortening as it points at it; `ground`: flat on the ground under its point), `dir` (axis cards), `tint` (`#AARRGGBB` multiplied in: the glow pool takes the light's colour) |
| `light` | the glow it throws: `at`, `colour`, `range` (m), `intensity` (1 = a full light), `flicker` (16 strengths, times intensity, looping at `fps`) |
| `scorch` | the burn it leaves on what it sits on: `at`, `radius` (full at the middle, none at the radius), `strength` (0..1: how far the surface goes toward itself times `colour`), `colour` (the jet has none) |
| `strength` | how strong the light and the glow pool are drawn: `day` and `night`, each `light` (times the light's strength, added to what it lights) and `glow` (times the glow pool's colour). Defaults (day 0.16 and 0.4, night 0.7 and 1.0): the game picks one, or blends them by its own clock |

Draw the cards as billboards tested against the scene's depth, far ones
first, so the thing hides the ones behind its panels. How to lay one on
a car: Cars: Fire seats.

**Racing** (`racing.dart`, `racing_rig.dart` in vfx_kit; master list 10l):
what a car throws off in a race or a wreck, each a flipbook like any
effect:
- damage smoke: `car_steam_*` (a hot radiator), `car_oil_smoke_*`
  (burning oil), `car_black_smoke_*` (a dying car), each `light`,
  `medium`, `heavy` as a column off a still car, `_stream` blown back off
  a moving one, `_puff` one rolling clump;
- `tyre_smoke_light`, `_medium`, `_heavy` and `tyre_smoke_puff`;
- `scrape_sparks_*` (a body or skid plate dragged on the road: a low
  sheet from a glowing line), each with its `_end` view;
- `boost_flame_*`, `nitro_flame_*` (a hard jet with shock diamonds),
  `boost_end`, `nitro_end` (down the pipe), `backfire_pop_small`,
  `_large`, `backfire_pop_end`;
- `spray_<ground>` off a wheel on dirt, gravel, grass, water and snow,
  each with its `_end` view; `splash_shallows`, `water_wake`;
- trails a game drops along the car's path: `trail_smoke`, `trail_dust`,
  `trail_mist`, `trail_powder`;
- a windscreen washer's water: `washer_jet`, `washer_splash`,
  `washer_drops` (Cars: Wipers);
- what a car's feelings use: `tears_light`, `tears_heavy`,
  `tears_fountain` and `boost_arrow`, a little arrow of fire (Cars:
  Feelings and moves);
- debris: `debris_glass`, `debris_plastic`, `debris_metal`,
  `debris_wood` (raw splinters and chips; no tint needed),
  `debris_sparks`;
- the wreck: `wreck_flash`, `wreck_fireball`, `wreck_shockwave`,
  `wreck_dust`, `wreck_debris`, `wreck_smoke_column`.
As authored the car goes right: what is thrown back goes left
(`aimDegrees` 180). Their frames are drawn 64 pixels a metre (64 to 272
pixels square; the sidecar's `frameWidth` says), like the rim sparks.
Each sidecar's `anchor` names the car seat it belongs on: `bonnet` (the
damage smoke: the `panel` seat), `exhaust` (boost, nitro, backfire: a
`pipe` tip), `tyreContact` (tyre smoke, spray, trails: a `tyre` seat),
`scrape` (a `scrape` seat), `impact` (debris: a break-off piece's
`impact`), `wreck` (the `wreck` seat), and two that are no racing seats:
`washer` (`gameData.wipers.washers`, Cars: Wipers) and `headLamp` (tears:
`lampLeft` and `lampRight`, Cars: Feelings and moves); Cars: Racing seats says where
each is on a car.

On a car they are laid out as **racing rigs**, like the fire rigs: many
cards at depth that the car hides where it is nearer, holding up from
every side. Exporting a racing effect from the Effects screen also
writes every standard rig that uses it and every flipbook those rigs
draw; a game pack writes them beside the effect in `effects/`.

**Racing rig: `<name>.racingrig.json`** (`format: "vfx-racing-rig/1"`),
named `racing_rig_<seat>_<what>_<which>`:

| rigs | vfx_kit function (sizes it takes) |
|---|---|
| `racing_rig_panel_<kind>_<strength>` (`_moving`: blown back), `racing_rig_pipe_<kind>_<strength>`, `racing_rig_under_<kind>_<strength>`; kind `steam`, `oil_smoke`, `black_smoke` | `damageSmokeRig(kind, strength, where:, width:, length:, moving:)` |
| `racing_rig_tyre_smoke_<strength>`, `racing_rig_tyre_burnout` | `tyreSmokeRig(strength, tyreWidth:)`, `burnoutRig(tyreWidth:)` |
| `racing_rig_scrape_sparks_<strength>` | `scrapeSparksRig(strength, width:)` |
| `racing_rig_pipe_boost_<strength>`, `racing_rig_pipe_nitro_<strength>`, `racing_rig_pipe_backfire_small`, `_large` | `boostFlameRig(kind, strength)`, `backfireRig(size)` |
| `racing_rig_tyre_spray_<ground>_<strength>` (ground `dirt`, `gravel`, `grass`, `water`, `snow`), `racing_rig_tyre_shallows` | `sprayRig(ground, strength:, scale:, tyreWidth:)`, `shallowsRig(scale:, tyreWidth:)` |
| `racing_rig_impact_debris_<glass, plastic, metal>` | `debrisRig(kind)` |
| `racing_rig_wreck_explosion` | `wreckExplosionRig(length:, width:, height:)` |

Strengths are `light`, `medium`, `heavy` everywhere: the game picks (a
spray's strength is how much is thrown: its size and how close its
trail's clumps fall). The same seat sizes always give the same rig.

| key | meaning |
|---|---|
| `name`, `seat` | its name; the seat it was laid out for: `panel`, `pipe`, `under`, `tyre`, `scrape`, `impact`, `wreck` (Cars: Racing seats) |
| `space`, `draw` | seat space and how to draw (as below), written in the file |
| `cards` | each: `effect`, `at` `[x, y, z]` (its pivot, seat space), `scale` (times the effect's `billboardMetres`), `frame` (frames a loop starts ahead), `facing`, `dir` (the way it points, seat space; not always unit length: normalise it), `tint` (`#AARRGGBB` multiplied in), `delay` (seconds after the rig starts that it starts), `fadeIn` (seconds), `opacity` |
| `duration`, `loop` | a rig with a `duration` plays once, till its last card is over (its light's flicker too: a flicker shorter than that is out after it, or stays at its last value where the rig has a `handOver`); without, it loops while its cause lasts |
| `trails`, `trailsHow` | what it leaves along the car's path: each `effect` (a one-shot), `every` (metres travelled between drops), `at` (the point of the seat it is dropped at), `scale`, `jitter` (each drop up to this many metres off its point any way along the ground, mirrored or not, at random), `facing` (`upright`, or `ground`: flat, a wake). Dropped in the world and left there |
| `light`, `lightLoops` | the glow it throws (a fire rig's: `at`, `colour`, `range`, `intensity`, `flicker`) |
| `scorch` | the burn it leaves (the wreck) |
| `strength` | its light and glow by `day` and `night` (each `light`, `glow`); defaults, the game picks or blends by its own clock |
| `handOver` | only the wreck: `at` (seconds), `fade` (seconds), `to`: what it turns into (the wreck's fire: fire rigs on the car's fire seats, faded in; the smoke column card stays) |

Facings: `upright` turns about the vertical to the camera; `axis` turns
about its `dir` to the camera (a jet: the effect's `aimDegrees` along
`dir`), shortening as it points at the camera; `side` does not turn: it
stands upright along `dir` (its `aimDegrees` along `dir`, its top up),
seen from both sides, gone edge on; `end` takes over there: an upright
card of the same thing seen along `dir` (the `_end` effects), turned to
the camera and drawn at cos² of the angle seen from above between `dir`
and the line from the camera to it (all of it from behind or ahead, none
from the side; vfx_kit's `racingEndOpacity`); `ground` lies flat on the
ground under its point, the frame's right along the seat's x, its top
along z. Draw every card as a billboard tested against the scene's depth,
far ones first, blended as its effect says.

**Sheet:** square frames in one row, or in several where one would be
over 4096 pixels wide (some phones' graphics chips take no wider picture):
left to right, then the next row down; transparent, straight (not
premultiplied) alpha, PS1-era look: drawn at half resolution with hard
pixels, 15-bit colour; smoke has Bayer-dithered transparency. Sample with
nearest filtering (a clean look: linear, see Looks).

**Sidecar** (`format: "vfx-flipbook/1"`):

| key | meaning |
|---|---|
| `image` | the sheet's file name |
| `frameWidth`, `frameHeight`, `frameCount`, `columns`, `rows` | layout: frame `k` is at column `k % columns`, row `k ~/ columns` from the top left. `rows` is 1 for most; 2 for the long or big ones (`trail_smoke`, `boss_end`, `wreck_fireball`...), whose last row may have empty places after the last frame |
| `fps`, `loop` | playback; one-shots start empty and should be removed after the last frame |
| `endingFrames` | on many one-shots: how many of the last frames only let the effect finish (see Endings) |
| `seamless` | on loops: true when the last frame runs into the first like any other frame (play it round and round) |
| `tile` | only on weather tiles: `metres` `[w, h]` of one tile and `wraps` (which ways frames meet without seams: `x and y` for rain and snow, `x` for the `rain_splashes` ground strip) |
| `blend` | `additive` (glows: use additive blending; alpha holds brightness, so plain alpha over dark scenes also works) or `alpha` |
| `filter` | only on a clean look: `linear` (sample it smooth, not nearest) |
| `looks` | only on an effect that has other looks: `{"clean": <its name>}`, the files beside it (see Looks) |
| `look`, `lookOf` | only on another look of an effect: `clean`, and the name of the effect it is of |
| `premultipliedAlpha` | always false |
| `billboardMetres` | suggested camera-facing quad size in metres (the frame covers this much world) |
| `pivot` | `[x, y]` 0..1 in the frame (0,0 = top-left): the point to place on the target (feet for heal, impact point for hits) |
| `light`, `glowImage`, `glowFrames` | whether it takes the scene's light or glows by itself (see Light) |
| `tint` | only on tinted variants: the `#AARRGGBB` colour multiplied in (already baked into the PNG) |
| `colour`, `leaves` | only on the Blood effects: the blood's colour (`red`, `green`, `blue`, `yellow`), and the ids of the spatter textures that suit what the effect leaves on the ground or wall (likeliest first; Effects: Blood) |
| `aimDegrees` | only on aimed effects (jets, rings, tricks): the direction the effect points in the sheet, degrees, 0 = right, 90 = up |
| `effect` | the full effect description, so a game can rebuild it as real particles |

**Light.** Whether an effect takes the scene's light or glows by itself.
Every file has it; a file without it is an older one.

| key | meaning |
|---|---|
| `light` | the whole picture: `scene` (all of it takes the scene's light: smoke, dust, water, dirt, chips, debris), `glow` (all of it glows by itself, day and night: fire, sparks, flashes, magic) or `mixed` (both are in it: an explosion's fire and its smoke) |
| `glowImage` | only on `mixed`: a second picture, `<name>.glow.png`, laid out exactly as the sheet: white where it glows, black where it takes the scene's light, grey between |
| `glowFrames` | only on `mixed`: how much of each frame glows, 0..1, one number a frame |
| `effect.emitters[].light` | every layer: `scene`, `glow`, or `burning` (smoke lit from inside by its own fire: it glows while it burns, then takes the scene's light) |
| `effect.emitters[].glowOverLife` | only on `burning`: `[[life 0..1, glow 0..1], ...]`, over each particle's life |

The scene's light on things, L, is an area's `onThings.multiply` (Light
on added things), or your own; #FFFFFF by day, so by day nothing changes.

- `scene`: multiply the picture's colour by L (the quad's tint). Never its
  alpha.
- `glow`: draw it as it is.
- `mixed`, in a shader: `colour = sheet.rgb * mix(L, 1, glow)`, `glow`
  being the glow picture's red at the same spot.
- `mixed`, without one: draw the sheet tinted by L, then once more over it
  with additive blending, `sheet.rgb * glow * (1 - L)`. Or simplest, one
  tint a frame: `mix(L, 1, glowFrames[frame])`.
- as real particles: tint each layer by `mix(L, 1, g)`, `g` 0 for `scene`,
  1 for `glow`, its `glowOverLife` for `burning`.

What names an effect (a car's racing and fire rigs, its tyre sparks, a
gun's flash, tracer, hit and smoke, a character's or monster's clip) names
it by its file, so its `light` is there. Voxel effects, emotes and energy
pieces have `light` too (their own sections), and so do the marks laid on
things (blood, paint, mud, tyre marks: always `scene`). The Effects
screen's Asset Locker copies carry the glow picture in `extra.glowPng`
(base64). In a pack it is the effect's `sidecars.glow`. Checked by
`packages/vfx_kit/test/light_test.dart` (every layer of every effect).
**Looks.** An effect can come in a **clean** look beside its own, for a
game with clean, smooth characters: full resolution, smooth edges, full
colour, frames 256 pixels square, the same length, colours and anchor.
Its own look stays the default. So far: `blunt_heavy`, whose clean look is
`blunt_heavy_clean` (the same star; long slivers and small shards instead
of the cracks and lumps, thinning away to nothing). Exporting the effect
always writes both, in the colour picked (`blunt_heavy_gold` and
`blunt_heavy_clean_gold`), and so does a game pack, in every colour. The
game picks: play `blunt_heavy`, or the name in its `looks.clean`. Size it
by its own `billboardMetres` (2.8, where the other is 2.4: the frame has
room round the tips, the star is the same size). For a sound, look it up
by `lookOf`. In `effect`, `smooth` true means it is drawn smooth.

**Endings.** A one-shot does not vanish: by its last frame it is empty or
nearly so (3% at most of its fullest frame): smoke has thinned, sparks
have gone out, coins and shards have shrunk away. `endingFrames` says how
many of `frameCount` were added for that at the end. The frames before
them, and so every time in this file (`travelSeconds`, `reveal`), are
unchanged. Play all of them; nothing has to wait for them: whatever
follows (the hit after a cast, the next turn) can start
`(frameCount - endingFrames) / fps` seconds in and overlap them. The
sheet is `frameCount` frames wide: read it, do not write down a number.
Some stay on purpose: `summon_gather` (its cloud is taken over by
`summon_swirl`: start that on its last frame), and the still pictures
`skid_mark`, `skid_mark_strip` and the `oil_splat_*` (marks on the
ground), and `blood_pool_*` (it stays on the ground). In `effect`, `frames` counts the
ending too and `endingFrames` is repeated: particles are given off only
before it, and one still showing when its life is over goes out in 3
frames (hard ones shrink, clouds and rings thin); the car's broken
pieces (`debris_*`, `wreck_debris`) start to go out as it begins.

**Hits in three sizes.** A hit made smaller than a person also comes
small, medium and large, each an effect of its own beside the one as
made:

| name | how big it looks at its fullest |
|---|---|
| `<name>_small` | 0.6 m across: a hand, a small animal |
| `<name>_medium` | 1.1 m: a body |
| `<name>_large` | 1.75 m: about a person's height |

They are `hit_spark`, `sword_slash`, `heavy_slash`, `pierce`, `blunt_hit`,
`shield_block`, `parry_clang`, `punch_impact`, `kick_impact`,
`counter_flash`, `block_spark_big`, `crit_star_burst` (the orange and
white comic star), `spike_burst`, `ice_slash`, `poison_hit`, `sleep_hit`,
`stun_hit`, `confuse_hit`, `burn_hit` and `freeze_hit`: so
`crit_star_burst_large` is a comic star as tall as a person. Load the one
you want and draw it at its own `billboardMetres`; do not stretch a small
one. Each is drawn again with as many pixels as its size needs (3 cm a
pixel block or finer), with the same frames, speed, pivot and `anchor` as
the one as made, so they can be swapped freely. In the sidecar:

- `seenMetres`: how many metres across (the longer way) what is clearly
  seen of it is at its fullest (`billboardMetres` is the whole frame, with
  the empty part round it);
- `sizes`: `small`, `medium` and `large`, each `{effect, seenMetres}`: the
  names to load;
- in a sized one, `sizeOf` (the one as made) and `size`.

`effect` has two more keys in a sized one: `drawnPixels` (its drawing's
side) and `line` (how many times wider its thin lines are, in low-res
pixels). On the Effects screen pick As made, Small, Medium or Large (left
and right on a controller): what is picked is exported, the voxel version
too (its cubes grow with it). A game pack that has every effect has all
the sizes; a pack made of picked effects takes a sized one by its name.
Claws, bites, whips, stabs and blows have a light and a heavy one instead,
and explosions `blast_small`, `blast_medium` and `blast_large`. Checked by
`packages/vfx_kit/test/hit_sizes_test.dart` and
`test/hit_sizes_test.dart`.

**Room round the drawing.** Every effect is drawn in a square of its own.
Where something in it flies out of that square (stones, spray, smoke),
its exported frame is bigger than the drawing, so nothing is cut off at
the side: `frameWidth`, `billboardMetres` and `pivot` are the whole
frame's, so a game that reads them has nothing else to do. The drawing is
as big on screen as without the room (the same pixels a metre) and its
pivot is on the same drawn point. In `effect`, `billboardMetres` and
`pivot` are the drawing's own and `room` says what is round it: `[of,
left, top, right, bottom]`, in pixels of a drawing `of` pixels square.
**Never assume 64**: read `frameWidth`. The frames that are bigger than
their drawing (pixels square):

- 48: `rim_sparks_light_end`;
- 64: `rim_sparks_light`;
- 80: `hit_spark`, `smoke_jet`, `smoke_haze`, `summon_materialise`,
  `summon_fog`, `summon_portal`, `vape_lightning`, `vape_water`,
  `vape_fire`, `vape_holy`, `vape_dark`, `vape_revive`, `level_up`,
  `vape_fire_big`, `vape_lightning_big`, `confuse_swirl`, `teleport_in`,
  `teleport_out`, `vape_holy_big`, `miss_whiff`, `vape_blizzard`,
  `vape_radiant`, `vape_ring_shot_cast`, `vape_jellyfish_cast`, `ko_spiral`,
  `revive_beam`, `level_up_column`, `save_crystal_glow`, `fire_stream`,
  `energy_slash`, `energy_pillar`, `exit_column`, `fire_wood_ablaze`,
  `car_steam_puff`, `scrape_sparks_light`, `scrape_sparks_light_end`,
  `muzzle_flash_small`, `muzzle_flash_rapid`, `bullet_hit_metal`,
  `bullet_hit_flesh`, `acid_splash`, `casings_burst`, `casings_stream`,
  `vape_holy_small`, `vape_dark_small`;
- 96: `vape_earth`, `vape_ice`, `vape_dark_big`, `rim_sparks_end`,
  `scrape_sparks_medium_end`;
- 112: `oil_spurt`, `vape_ice_big`, `vape_water_big`, `rim_sparks`,
  `muzzle_flash_shotgun`, `blast_small`, `wall_sparks`;
- 128: `vape_earth_big`, `junk_sparks`, `scrape_sparks_medium`, `scrape_sparks_heavy_end`, `spray_dirt_end`,
  `spray_gravel_end`, `machine_die`;
- 144: `rust_puff`, `rim_sparks_shower_end`, `spray_grass_end`, `blast_medium`,
  `dust_devil`;
- 160: `spray_dirt`;
- 176: `spray_grass`, `boss_end`;
- 192: `rim_sparks_shower`;
- 208: `scrape_sparks_heavy`, `debris_glass`, `wreck_flash`, `wreck_dust`,
  `blast_large`;
- 224: `junk_sparks_heavy`, `spray_gravel`, `sky_strike`, `wreck_fireball`;
- 272: `debris_metal`, `wreck_debris`;
- 288: `debris_plastic`, `debris_wood`.

`effect` holds `frames`, `fps`, `loop`, `blend`, `billboardMetres`,
`pivot`, `pixelScale`, `dither`, `seed`, optional `room` (below), `tint`,
`aimDegrees` and `edge` (0..1: how solid the one-pixel dark outline is, round the whole shape
and round each hard sprite in it; already baked into the PNG),
and `emitters`. Each emitter:
`shape` (`point`, `circle`, `ring`, `box`) with `radius`/`width`/`height`;
`burst` count at `burstAt` seconds and `rate` per second; `life` and `speed`
`[min, max]`; `direction` and `spread` in degrees (0 right, 90 up) or
`outward` from the origin; `gravity` (m/s^2 on y, + rises) and `drag`
(velocity lost per second); `sprite` (`dot`, `star`, `streak` (stretched
along motion; size is its length), `puff`, `ring`, `billow` (cluster of
round lobes, shaded), `torus` (shaded smoke ring)); `size` as `[[t,
metres], ...]` and `colour` as `[[t, "#AARRGGBB"], ...]` over life (t 0..1,
linear between keys); `sizeJitter`; `spin` `[min, max]` deg/s (random
sign); `twinkle` depth and `twinkleHz`. Optional (absent = off): `ownColour`
(true: keeps its own colours when the effect has a `tint`, e.g. a white
core in a coloured glow), `homeTint` (`#AARRGGBB`: its colours belong to
this tint. Under the same `tint` show them as they are; under another,
turn each to it: with `v` its brightest channel and `k` its saturation
divided by the home tint's, at most 1 (1 when the home tint is white),
the colour is `v * (1 + (tint - 1)
* k)` on each channel 0..1. A blue version of a fire is then blue all
through, its hottest part palest), `stretch` (sprite
is 1 + stretch * speed times longer along its motion), `curl` `[metres,
turnsPerSecond]` (swirl radius growing over life), `trail` `[count,
seconds]` (older copies along the path, smaller and fainter), `emitFor`
(seconds the `rate` runs for), `orbit` `[radius, turnsPerSecond,
drift m/s]` (the spawn point circles from the origin while sliding right).
Space is the billboard plane in
metres, +y up, origin at the pivot.

### Shooting

Guns, shots, blasts and hits (`packages/vfx_kit/lib/src/shooting.dart`),
the Effects screen's **Shooting** group. The same files as every other
effect (`<name>.png` + `<name>.vfx.json`), played at the same points
(`anchor`), with the same timing keys as the cast jets.

| effect | what | pivot (`anchor`) |
|---|---|---|
| `muzzle_flash_small` | pistol: flash, sparks, a puff, one casing | the muzzle (`hand`) |
| `muzzle_flash_rapid` | **loop** while the trigger is held: 8 flashes a second, tracers flicking off, casings pouring out | the muzzle (`hand`) |
| `muzzle_flash_shotgun` | wide flash, a fan of pellets, a fat cloud, one red shell pumped out | the muzzle (`hand`) |
| `muzzle_flash_cannon` | long tongue, jets out of both sides of the muzzle brake, shock ring, rolling smoke | the muzzle (`hand`) |
| `muzzle_flash_energy` | energy gun: ring snapping open, a lance, crackles (tintable) | the muzzle (`hand`) |
| `tracer_shot` | one tracer round to the target | the muzzle (`hand`) |
| `tracer_burst` | three rounds, 0.07 s apart | the muzzle (`hand`) |
| `cannon_shell` | a shell, its hot wake, a thin line of smoke | the muzzle (`hand`) |
| `rocket_shot` | a rocket on its flame; the smoke trail hangs on after it lands | the muzzle (`hand`) |
| `energy_bolt_shot` | white-cored bolt with crackles (tintable) | the muzzle (`hand`) |
| `tracer_fly`, `cannon_shell_fly`, `rocket_fly` | **loops** of the same three for a game that moves the shot itself | the shot (`hand`) |
| `blast_small`, `blast_medium`, `blast_large` | flash, a fireball turning to smoke, shock ring, dirt, rocks, sparks; 2, 3 and 4.4 m frames | the ground under it (`feet`) |
| `bullet_hit_metal` | white flash, sparks spat back and down | where it struck (`chest`) |
| `bullet_hit_earth` | a kick of dust and chips off the ground | the ground (`feet`) |
| `bullet_hit_flesh` | a splat and drops thrown back (tintable: the blood's colour) | where it struck (`chest`) |
| `bullet_hit_shield` | a hexagon plate lighting up, ripples, the round thrown off (tintable) | where it struck (`chest`) |
| `bullet_miss` | the round whips past, the air curls behind it | beside the head (`head`) |
| `gun_charge` | **loop**: motes drawn in, rings closing, a throbbing core (tintable) | the muzzle (`hand`) |
| `reload_glint` | a glint, a ring, click ticks | the gun (`hand`) |
| `strafe_burst` | a burst raked across a row: rounds slanting in, a line of hits walking along | the first target (`chest`) |

**Aiming.** Everything fired has `aimDegrees` 0: it points right as
drawn, its pivot on the muzzle. Rotate the billboard about the pivot to
the firing direction (or mirror it for left), like the cast jets. The
`anchor` `hand` is the fallback: a game that knows the weapon's own
muzzle point puts the pivot there (a vehicle: the end of its barrel).

**Timing.** `tracer_shot`, `tracer_burst`, `cannon_shell`, `rocket_shot`
and `energy_bolt_shot` carry `reachMetres` (2.5, as the casts) and
`travelSeconds` (0.1, 0.1, 0.24, 0.42, 0.16): the shot leaves at time 0
and its front is at `reachMetres` at `travelSeconds`; start the hit or
the blast then. For a target nearer or further, scale the billboard along
the aim by distance / `reachMetres` (the flight stretches; the time
stays), or use the `_fly` loop: move its billboard from muzzle to target
yourself at any speed, pivot on the shot. `strafe_burst` uses the same
two keys: its hits walk from the pivot along the aim to `reachMetres`
(4.5), the last landing at `travelSeconds` (0.42); put the pivot on the
first target of the row at chest height and scale along the aim to the
row's length. A blast's pivot is on the ground under it.

**A shot, put together.** Flash at the muzzle at 0; the travelling shot
from the same point at 0; at `travelSeconds` the hit for what was struck
(`bullet_hit_metal` / `_earth` / `_flesh` / `_shield`, or a `blast_*`),
or `bullet_miss` beside the target. `muzzle_flash_rapid` loops for as
long as the trigger is held (with `tracer_burst` every 0.25 s);
`gun_charge` loops until the shot.

**Frame size.** About 40 pixels a metre in steps of 32, from 64 to 192
(`frameWidth` says which), so a pistol flash and a big blast on screen
together have pixels of much the same size: 64 for most, 96 for
`rocket_fly`, 160 for the cannon flash and the travelling shots, 192 for
`strafe_burst`. Those with room round their drawing (see Sidecar) are 16
to 32 bigger: 80 for the small and the rapid flash, 112 for the shotgun
and the small blast, 144 for the medium blast, 208 for the large blast.

**Blend.** Every shooting effect is `alpha` with solid bright colours,
so it shows on a bright scene as well as a dark one. The energy flash
and bolt, the shield hit and the charge glow are drawn with a dark rim
of their colour behind and a white core on top (the core stays white in
every colour version).

**Colours.** `muzzle_flash_energy` (as made: teal), `energy_bolt_shot`
(teal), `bullet_hit_shield` (blue), `gun_charge` (gold) and
`bullet_hit_flesh` (red) also come in gold, red, teal, violet, blue,
white and green, as `<name>_<tint>.png` + `.vfx.json` (the Effects
screen: left/right picks the colour, A exports it). A game pack made
with effects holds all of them, every colour (`effects/`); the game
picks. No voxel versions.

Tests: `packages/vfx_kit/test/shooting_test.dart`,
`apps/character_creator/test/shooting_effects_test.dart`. Review sheets:
`dart run tool/shooting_sheet.dart <dir>` and `dart run
tool/shooting_scene.dart <dir>` in `packages/vfx_kit` (each effect's
frames over dark and bright; the effects played shooter to target).
The sheet tool draws any effect in the library: names after `<dir>`
(`claw_` for all that start so, `claw_heavy!` for just that one), then
`--colours` (its own and all seven), `--metres` (all to one scale),
`--tiled` (two by two, for weather), `--frames=N`, `--as=NAME`.
A one-shot is over after its last frame: take it off the screen then
(the Effects screen does the same), do not hold the last frame. Single
pictures (`skid_mark`) stay as long as you like.

### Wasteland

Fifteen effects for a wasteland world, the Effects screen's
**Wasteland** group, made and exported like the shooting effects (same
files, same frame sizes of about 40 pixels a metre, same anchors and
timing fields). All `alpha`, drawn to show on bright sand as well as at
night.

| effect | what | anchor and placing |
|---|---|---|
| `sandstorm` | **loop, tile**: sand streaking and dust rolling to the left | one 2 m tile from the ground up, like `rain`: lay tiles side by side and stack them (`tile.metres`) |
| `dust_blowing` | **loop, strip**: dust along the ground, in the bottom 0.8 m | a 2 m ground strip, like `rain_splashes`: lay it side by side along the ground |
| `dust_devil` | **loop**: a twisting funnel 2 m tall with grit in it | the ground under it (`feet`) |
| `heat_shimmer` | **loop**: rows of short pale and dark bars sliding opposite ways and creeping up, faint haze | the ground (`feet`); several side by side for a road |
| `machine_sparks` | **loop**: a machine shorting out: spurts of sparks from different spots, crackles, a thread of smoke | the machine (`chest`) |
| `machine_shock` | arcs crawling over a machine, bolts, two rings (tintable; as made: blue) | the machine (`chest`) |
| `machine_die` | three stutters of sparks, then it blows (at 0.62 s): fireball to black smoke, plates and bolts thrown, smoke pouring | the machine (`chest`) |
| `oil_spray` | dark oil along the aim: a thin jet first, then globs, mist, drips | the nozzle (`hand`), `aimDegrees` 0 |
| `acid_splash` | a crown of drops, the splat, glints, fumes (tintable; as made: green) | where it lands (`chest`) |
| `acid_corrode` | **loop**: acid eating at metal: seething pool, bubbles, pits, drips, fumes (tintable; green) | the spot (`chest`) |
| `missile_shot` | a missile lobbed in an arc on a hanging smoke trail | the launcher (`hand`); `reachMetres` 2.5, `travelSeconds` 0.6 |
| `rocket_salvo` | four rockets rippled off, each on its own line and smoke | the launcher (`hand`); `reachMetres` 2.5, `travelSeconds` 0.42 for the first, the others 0.09 s apart after it |
| `casings_burst` | a handful of casings thrown out, glints, a wisp of smoke | the breech (`hand`) |
| `casings_stream` | **loop**: casings pouring out while a gun fires | the breech (`hand`) |
| `sky_strike` | a shell comes down a slanting line and goes up as the big blast | the ground at the target (`feet`); the blast starts at `travelSeconds` (0.32) |

The wind in `sandstorm` and `dust_blowing` blows to the left: mirror
the frames for the other way. How thick a storm is (how many tiles, one
layer or several at different distances) is the game's. A hit after
`missile_shot` or each rocket of `rocket_salvo` is a `blast_*` at the
target, started at the time above. Colour versions of the three tintable
ones are `<name>_<tint>` (gold, red, teal, violet, blue, white, green),
all in the game pack; their white glints and pale fumes keep their own
colour (`ownColour`). No voxel versions.

Tests: `packages/vfx_kit/test/wasteland_test.dart`,
`apps/character_creator/test/wasteland_effects_test.dart`. Review sheet:
`dart run tool/shooting_sheet.dart <dir> sandstorm,dust_,heat_,machine_,oil_,acid_,missile_,rocket_salvo,casings_,sky_`
in `packages/vfx_kit`.

### Driving (more)

What the racing set lacked, the Effects screen's **Driving** group, made
and exported like the shooting effects (same files, about 40 pixels a
metre, all `alpha` in solid colours so they show on a bright road). As
authored the car goes right. What the racing set already has is not
made again: tyre smoke, floor scrape sparks, boost and nitro flames,
backfire pops, dirt, gravel, grass, water and snow spray, the shallows,
the trails, and steam, oil smoke and black smoke in three strengths
each (see the racing effects above); a pick-up is `item_pickup`.

| effect | what | anchor and placing |
|---|---|---|
| `wall_sparks` | **loop**: a fan of sparks thrown back up and down a wall from a white-hot point, a glowing scratch behind it | the point the car's side touches the wall (`impact`); `aimDegrees` 180 (thrown back) |
| `speed_lines` | **loop**: wedges and lines racing out round the edge, the middle clear | the whole screen (`screen`): stretch it over the view, the pivot on the point the car heads for |
| `speed_lines_side` | **loop, tile**: streaks flying back past the car, seen from the side | a 2 m tile that meets itself on every edge (`screen`): lay it over the scene or in strips |
| `skid_mark` | **one still picture**, a decal: where a mark begins, thin and faint at the left, the full stripe at the right edge | lay it flat on the road (`tyreContact`), 1 m square, the stripe along x through the middle; turned round it ends a mark |
| `skid_mark_strip` | **one still picture, strip**: a 1 m length of one tyre's black stripe that meets itself left and right | lay squares end to end after `skid_mark` for any length (`tile.metres`), bending the row along the car's path; one row a tyre |
| `car_bonk` | two cars touching: a bright bar across the line of the hit, chips off both its ends, a ring, flecks of red and blue paint | the point they touch (`impact`); `aimDegrees` 0 is the line of the hit |
| `confetti_burst` | paper in six colours shot up in a fan, slowing and fluttering down, with ribbons | the cannon's mouth on the ground (`feet`) |
| `confetti_fall` | **loop, tile**: confetti coming down | a 2 m tile from the ground up, like `snow` |

`anchor` `screen` is new: the effect belongs to the view, not to a
place in the world. **Tyre smoke in colours**: the racing set's
`tyre_smoke_light`, `_medium`, `_heavy` and `tyre_smoke_puff` also come
as `<name>_<colour>` in red, blue, yellow, green, pink and purple (the
Effects screen: left/right on a tyre smoke; a game pack holds every
colour), at the white smoke's frame size, with `tint` in the file.

Tests: `packages/vfx_kit/test/more_test.dart`,
`apps/character_creator/test/more_effects_test.dart`. Review sheet:
`dart run tool/shooting_sheet.dart <dir> wall_sparks,speed_lines,skid_mark,car_bonk,confetti`
in `packages/vfx_kit`.

### Walking around

Eleven effects for a town or the open country, the Effects screen's
**Walking** group, made and exported like the shooting effects (same
files, about 40 pixels a metre, all `alpha` with a dark and a light
tone each). Already in the library and not made again: a step in dust
(`footstep_dust`), landing (`landing_dust`), a chest opening
(`chest_open_sparkle`), a found item (`treasure_sparkle`,
`interact_sparkle`, `item_pickup`), a door's dust (`door_dust`); the
feelings over a head are the emotes below.

| effect | what | anchor and placing |
|---|---|---|
| `step_sand` | grains kicked up and back in a low fan | the foot as it lands (`feet`); as drawn the walker goes right |
| `step_snow` | white clumps hopping up, a puff of powder | the foot (`feet`) |
| `step_puddle` | a crown of drops and a flat ripple out both ways | the foot (`feet`) |
| `step_grass` | blades flicked up, turning over | the foot (`feet`) |
| `door_light` | a bright slit the door's height, then a wedge of warm light across the floor, motes in it; it draws in again at the end | the foot of the door's opening edge (`feet`), light falling to the right; mirror for the other way; hold a middle frame while the door stands open |
| `food_steam` | **loop**: three thin wisps swaying up | the top of the dish or cup (`feet`) |
| `chimney_smoke` | **loop**: grey puffs rising, growing, leaning to the right | the chimney's top (`feet`); mirror for the other wind |
| `bin_flies` | **loop**: dark specks circling, flickering pale | just over the bin (`feet`) |
| `fireflies` | **loop**: lights that swell, go out to a dark speck and come again, drifting | the ground under a 2 m patch (`feet`) |
| `leaves_fall` | **loop, tile**: red, orange, yellow and brown leaves coming down | a 2 m tile from the ground up, like `snow` |
| `campfire_sparks` | **loop**: a narrow column of sparks wavering up, one snapping off now and then | the top of the fire (`feet`); stand a fire under it (`fire_wood_small`) |

Tests and review sheet as Driving above
(`dart run tool/shooting_sheet.dart <dir> step_,door_light,food_steam,chimney,bin_flies,fireflies,leaves_fall,campfire`).

### Battle (more)

Seven effects the JRPG set lacked, the Effects screen's **Battle**
group, made and exported like the shooting effects (same files, about
40 pixels a metre, all `alpha` with a dark and a light tone each).
Already in the library and not made again: level up (`level_up`,
`level_up_column`), revive (`revive_beam`, `phoenix_down_rise`), heal
over time (`heal_sparkles`, a loop), poison, sleep, confused, burning,
frozen and stunned (`poison_bubbles`, `sleep_zzz`, `confuse_swirl`,
`burn_embers`, `freeze_frost`, `stun_stars`, each with its `_hit`),
stat up and down (`buff_up`, `debuff_down`), shield up (`guard_up`,
`vape_barrier`), a critical hit (`critical_flash`, `crit_star_burst`),
a miss (`miss_whiff`), the summon circle (`cast_circle`, `summon_ring`).

| effect | what | anchor and placing |
|---|---|---|
| `status_silence` | **loop**: a white speech ring struck through with a throbbing red cross, dots dropping away | over the head (`head`) |
| `status_blind` | **loop**: a band of black-violet murk with a lilac edge, a spark going out in it | across the eyes (`head`) |
| `status_slow` | **loop**: thick indigo drips crawling down, pooling out flat at the feet | the ground under the character (`feet`) |
| `status_haste` | **loop**: gold chevrons racing past sideways at three heights, wind lines | the ground under the character (`feet`); mirror it for one facing left |
| `shield_break` | a six-sided pane with a white crack, then blue shards flying out and falling, a ring | the middle of the shield (`chest`) |
| `enemy_fade` | a beaten monster going: dark squares with pale edges breaking away from the feet up, lifting and thinning | the ground under the monster (`feet`); play it while the game fades the model out; covers a body about 1.4 m tall, scale it for bigger ones |
| `boss_end` | a boss's end, 2.6 s: bursts over the body, quickening; shafts of white-gold light stabbing out and growing; then one blow, two rings, a rain of sparks | the middle of the boss (`chest`); the last blow starts at `travelSeconds` (1.7 s): shake and flash before it, remove the model at it |

Tests and review sheet as Driving above
(`dart run tool/shooting_sheet.dart <dir> status_silence,status_blind,status_slow,status_haste,shield_break,enemy_fade,boss_end`).

### Hits by the kind of attack

A light and a heavy hit for every kind of attack, the Effects screen's
**Hits** group with what the first group has. Made and exported like
the shooting effects (same files, about 40 pixels a metre, all `alpha`
in solid colours with a dark edge). Already in the library and not made
again:

| attack | light | heavy |
|---|---|---|
| slash | `sword_slash` | `heavy_slash` |
| blunt | `blunt_hit` (also `punch_impact`, `kick_impact`) | **`blunt_heavy`** |
| stab | `pierce` | **`stab_heavy`** |
| claw | **`claw_light`** | **`claw_heavy`** |
| bite | **`bite_light`** | **`bite_heavy`** |
| whip | **`whip_light`** | **`whip_heavy`** |

The ones in bold are new:

| effect | what | anchor and placing |
|---|---|---|
| `stab_heavy` | a lance of light drives in from the left, a tall slit opens where it went in, a fan of splinters is blown out behind | the point hit (`chest`); `aimDegrees` 0 is the way the stab goes: turn it to the real direction |
| `blunt_heavy` | a fat eight-pointed star squashed wide, cracks jumping out past it, lumps thrown up at both sides; also in a clean look, `blunt_heavy_clean` (see Looks) | the point hit (`chest`) |
| `claw_light`, `claw_heavy` | three lines raked down side by side, curving to the left; the heavy one is wider, longer and throws bits off its end | the middle of the scratch (`chest`); mirror it for the other paw |
| `bite_light`, `bite_heavy` | two rows of teeth in their gums snap shut on the target; the heavy mouth is bigger, holds on longer and lumps fly | the middle of what is bitten (`chest`); it is shut from 0.08 s (light) and 0.13 s (heavy) |
| `whip_light` | a wave runs down a lash from the left, it snaps straight and cracks in a thin star at the tip | the point the tip hits (`chest`); `aimDegrees` 0: the lash comes from the left |
| `whip_heavy` | the lash winds round the target in three coils, pulls tight, bursts off in a big crack | the middle of the target (`chest`); the crack is at 0.29 s |

**Colours**: every one of them can be recoloured (left/right on the
Effects screen) in gold, red, teal, violet, blue, white and green: the
edge, body and bits take the colour, the white-hot middle and the teeth
keep their own. A game pack holds each as `<name>_<colour>` too, for a
hit with an element on it, with `tint` in the file.

Tests: `packages/vfx_kit/test/more_test.dart`,
`apps/character_creator/test/more_effects_test.dart`. Review sheet:
`dart run tool/shooting_sheet.dart <dir> stab_heavy,blunt_heavy,claw_,bite_,whip_`
in `packages/vfx_kit`.

### What monsters do

Twelve effects for a monster's attacks, the Effects screen's **Monster
attacks** group, made and exported like the shooting effects (same
files, about 40 pixels a metre, all `alpha` in solid colours with a
dark edge). Already in the library and not made again: straight jets
from a mouth (`fire_stream`, the `vape_<element>_cast` ones), a small
landing (`landing_dust`), an acid splash (`acid_splash`), a cloud of
poison on a target (`vape_poison`, `vape_toxic_fog`), a car wreck's
shock ring (`wreck_shockwave`). Where one of these is near one of the
new ones the table says how the new one differs.

| effect | what | anchor and placing |
|---|---|---|
| `fire_breath` | flame tongues in a cone that opens to 1.5 m wide, a pale-yellow heart, dark ends (the older `fire_stream` and `vape_fire_cast` are narrow jets) | the monster's `mouth`; `aimDegrees` 0: turn it to the target; the front gets to `reachMetres` (2.5) at `travelSeconds` |
| `ice_breath` | long crystals flying in a cone out of a flat blue mist, frost falling | as above |
| `poison_breath` | fat lumps of vapour rolling out, sagging, bubbles in them | as above |
| `spit_blob` | **loop**: a glossy wobbling lump with a tail, drips falling | the lump is on the pivot (`mouth` to start); the game moves it, turned along its way (`aimDegrees` 0) |
| `spit_splat` | the blob bursts flat into a star of round fingers, sticks, runs down in four drips (`acid_splash` is a ring of drops that flies off; this one sticks) | the point hit (`chest`) |
| `web_shot` | a thread from the mouth, the net on its end opening as it flies | `mouth`; `aimDegrees` 0, `reachMetres` 2.5, there at `travelSeconds` (0.15); then show `web_left` |
| `web_left` | **loop**: the web on what was caught: eight threads, three rounds, dew winking | the middle of the one caught (`chest`), or flat on a wall or across a gap; as long as it lasts |
| `spore_cloud` | a haze bursts from the ground, round spores rise out of it and hang | the ground (`feet`) |
| `roar_ring` | three spiked rings pushed out one after another | the `mouth`; shake the view with it |
| `stomp_stones` | slabs of ground tip up round the foot, stones leap out to both sides, further and further | the ground under the foot (`feet`); ground reaches 1.6 m each way |
| `drain_life` | **loop** while the drain lasts: drops with long tails fly in three bowed lines from the target into the mouth | the pivot is the monster's `mouth`, the target is `reachMetres` (2.5) to the right (`aimDegrees` 0): turn it, and scale it to the real distance |
| `dive_dust` | slanting lines from the upper left, a tall fan of dust thrown on ahead, a long bank ploughed along the ground | the point it lands (`feet`); mirror it for a dive from the right |

**Colours**: every one can be recoloured (left/right on the Effects
screen) in gold, red, teal, violet, blue, white and green; hearts,
shines and highlights keep their own. A game pack holds `fire_breath`,
`spit_blob`, `spit_splat` and `drain_life` as `<name>_<colour>` too.

Tests as Hits above. Review sheet: `dart run tool/shooting_sheet.dart
<dir> fire_breath,ice_breath,poison_breath,spit_,web_,spore_cloud,roar_ring,stomp_stones,drain_life,dive_dust`.

### Junkyard monsters

Twenty effects for monsters built of car parts (`monster_kit`'s
junkyard ape and any like it), the Effects screen's **Junkyard** group,
made and exported like the shooting effects (same files, about 40 pixels
a metre, all `alpha` in solid colours). Already in the library and not
made again: small sparks (`bullet_hit_metal`, `debris_sparks`), metal
grinding on something (`wall_sparks`, a loop), a machine shorting out
(`machine_sparks`, a loop) and blowing up (`machine_die`), oil sprayed at
someone (`oil_spray`), broken car plastic, glass and metal (`debris_*`),
the stones of a stomp (`stomp_stones`).

| effect | what | anchor and placing |
|---|---|---|
| `junk_sparks` | a white snap, sparks thrown back in a fan, embers falling | the point hit (`impact`); `aimDegrees` 180: thrown back at the hitter, turn or mirror it |
| `junk_sparks_heavy` | the same from a blow that dents: twice as big, blue crackles, scraps of plate | as above |
| `exhaust_puff` | one cough of black smoke with a lick of flame | the end of a stack (`exhaust`), up (`aimDegrees` 90) |
| `exhaust_belch` | three coughs, the last the biggest: starting up, a roar | as above |
| `exhaust_chug` | **loop**: the stack running, for as long as it lives | as above |
| `steam_burst` | a hose splits: one hard jet that opens into a cloud and dies | the split (`impact`); `aimDegrees` 0, turn it the way it points |
| `steam_leak` | **loop**: it goes on hissing | as above |
| `steam_blowout` | three splits at once, up and to both sides | the middle of them (`impact`) |
| `oil_spurt` | a spurt of black oil, up and over to the right | the wound (`impact`); `aimDegrees` 58: mirror it for the left, do not turn it (the oil falls) |
| `oil_gush` | oil pumping out in three beats, each weaker | as above |
| `oil_splat_round`, `oil_splat_streak`, `oil_splat_drips` | **one still picture each**, decals seen from above: a pool with a ragged rim, one thrown to the right, a few small pools and drops (2, 2.8 and 2 m) | lay it flat on the floor (`feet` is the point under it), turned any way; it stays until the game takes it away |
| `bolts_burst` | a handful of nuts, washers and bolts knocked out | the point hit (`impact`) |
| `bolts_shower` | a bucketful in two goes: a joint letting go | the joint (`impact`) |
| `bolts_drop` | a few shaken loose, dropping | under the part they fall from (`impact`) |
| `rust_puff` | rust dust pushed out to both sides: one part landing | the ground under it (`feet`) |
| `rust_cloud` | the whole heap landing: a wide bank, a second lot coming up in it | the ground under the middle of it (`feet`) |
| `rust_fall` | a veil of dust and flakes shaken down | what it falls from (`impact`), the pivot at its top |
| `shadow_mist` | a dark frame going: near-black mist thick enough to hide it at first, then lifting and thinning out (2.7 s, see-through, dark only: made for something black) | the middle of what goes (`chest`), one for each part of a big one; the ape's `ko` says where, when and how big in its `effects` |

They are drawn for a monster 3 to 4 m tall. For a bigger one scale
`billboardMetres` up with it (the ape is about 9 m: 2 to 2.5 times), or
play several at different points. A game turns none of this on by itself:
it picks what to play when. For the ape's `ko` (it lets go of its parts
and is down at 2.3 s) one way is `bolts_shower` at the shoulders and
`steam_blowout` at the chest as it starts to fall (with the mist its
`effects` list asks for), `rust_puff` where
parts land, `rust_cloud` under it when it is down and an oil splat left
there.

Tests: `packages/vfx_kit/test/junkyard_test.dart` and `more_test.dart`.
A death as a game plays it, drawn from the exported files:
`tool/monster_end_gif_test.dart` in `apps/character_creator`.
Review sheet: `dart run tool/shooting_sheet.dart <dir>
shadow_mist,junk_,exhaust_,steam_,oil_,bolts_,rust_` in `packages/vfx_kit`.

### Magic in three sizes

Every element has a small, a medium and a big spell. The medium and the
big (and the breath that carries them to the target) were in the
library; the eight small ones are new, in the Effects screen's **Magic
sizes** group:

| element | on the way | small (new) | medium | big |
|---|---|---|---|---|
| fire | `vape_fire_cast` | `vape_fire_small` | `vape_fire` | `vape_fire_big` |
| ice | `vape_ice_cast` | `vape_ice_small` | `vape_ice` | `vape_ice_big` |
| lightning | `vape_lightning_cast` | `vape_lightning_small` | `vape_lightning` | `vape_lightning_big` |
| wind | `vape_wind_cast` | `vape_wind_small` | `vape_wind` | `vape_wind_big` |
| earth | `vape_earth_cast` | `vape_earth_small` | `vape_earth` | `vape_earth_big` |
| water | `vape_water_cast` | `vape_water_small` | `vape_water` | `vape_water_big` |
| light | `vape_holy_cast` | `vape_holy_small` | `vape_holy` | `vape_holy_big` |
| dark | `vape_dark_cast` | `vape_dark_small` | `vape_dark` | `vape_dark_big` |

The three are one spell growing. A small one sits on the same anchor as
its medium, is smaller both ways and over in half the time (about
0.7 s): it is the medium's own cloud, in its own colours at about half
the size, with the element's sign as one clear shape in front. All
24 (small, medium, big) have a thin dark outline baked in
(`effect.edge` 0.8), so the pale ones read on a bright scene too:

| effect | what | anchor |
|---|---|---|
| `vape_fire_small` | three tongues of flame leap out of the red cloud and tear off | `hips` |
| `vape_ice_small` | three crystals snap up in a fan out of the frost, glint, break | `hips` |
| `vape_lightning_small` | one kinked bolt from a scrap of dark cloud, sparks at its foot | `feet` |
| `vape_wind_small` | the gust streams right and draws one curl, which unwinds | `hips` |
| `vape_earth_small` | the ground splits and heaves out a boulder, lumps and pebbles round it | `feet` |
| `vape_water_small` | a crown of drops thrown up from a flat splash | `hips` |
| `vape_holy_small` | a pillar of pale vapour, an eight-pointed gleam at its head | `feet` |
| `vape_dark_small` | five hooked tendrils close in on a black cloud, it goes with a glint | `hips` |

Files, frame sizes and colours as the hits above (`alpha`, a dark edge;
left/right on the Effects screen recolours them). Tests as Hits above;
review sheet: `dart run tool/shooting_sheet.dart <dir>
vape_fire_small,vape_ice_small,vape_lightning_small,vape_wind_small,vape_earth_small,vape_water_small,vape_holy_small,vape_dark_small`.

### Weather

Weather a scene can loop for as long as it likes, the Effects screen's
**Weather** group. Already in the library and not made again: light
rain (`rain`), rain landing on the ground (`rain_splashes`), snow
(`snow`), a sandstorm (`sandstorm`, with `dust_blowing` along the
ground), falling leaves (`leaves_fall`). New:

| effect | what | anchor and placing |
|---|---|---|
| `rain_heavy` | **loop, tile**: long thick drops driving down at a slant, dark ones behind, pale ones in front | one 2 m tile from the ground up (`feet`), side by side and stacked like `rain`; lay `rain_splashes` under it: both loops are 0.67 s, so they keep in step (two rows of it a little apart suit the harder rain) |
| `blizzard` | **loop, tile**: snow driven nearly level, fat flakes tumbling, long blue-grey wind lines and drifts | a 2 m tile like `snow` |
| `ash_fall` | **loop, tile**: flakes swaying down, each showing its dark side and its pale side as it turns (so it reads by day and by night), a few embers glowing on and off | a 2 m tile like `snow` |
| `fog_drift` | **loop, tile, strip**: broken, uneven banks of fog at three depths (a thin far haze, middle banks, big torn near ones), the near ones going by faster, clear air between them | a 2 m strip along the ground (`feet`), the fog in its bottom 1.2 m: lay it side by side once, not stacked; a second row further back, moved half a tile, thickens it |

The wind in all four blows to the left: mirror the frames for the other
way. All can be recoloured on the Effects screen (a red rain, a green
fog); the embers in the ash keep their glow. Files and frame sizes as
the hits above, 96 pixels for the 2 m. Tests as Hits above; review
sheet: `dart run tool/shooting_sheet.dart <dir>
rain_heavy,blizzard,ash_fall,fog_drift`.

### Guns

What a gun held by a character needs besides **Shooting**, whose flashes
have their casing and their smoke drawn in. These are the pieces apart, so
that a game can throw the casing's own model (Items, Ammunition) and never
show the same flash twice running. The Effects screen's **Guns** group;
the same files as every other effect.

| effect | what | anchor and placing |
|---|---|---|
| `gun_flash_ball`, `gun_flash_tongue`, `gun_flash_jets`, `gun_flash_split`, `gun_flash_hook`, `gun_flash_star` | six torn flashes seen from the side, only the flash: a ball, a tongue, a tongue with a jet out of each side, split in two, a tongue with a jet under it, a ragged star | pivot on the muzzle (`hand`), `aimDegrees` 0. Pick one at random each shot, not the last one again; mirror it top to bottom for six more; scale it for the gun |
| `gun_flash_wide` | a shotgun's: broad, torn, many sparks | as those |
| `gun_flash_behind` | petals round the muzzle, as the shooter sees it: for first person, or a gun pointing straight away or straight at the camera | pivot on the muzzle, facing the camera, not aimed: turn it any way about the muzzle, a new way each shot |
| `gun_smoke_puff` | one shot's smoke: blown forward, slows, hangs, climbs | the muzzle, `aimDegrees` 0; start it with the flash |
| `gun_smoke_thread` | **loop**: a thread of smoke curling up off a hot barrel | the muzzle, always upright; for a second or two after the last shot |
| `gun_smoke_ring` | a smoke ring out of the muzzle, opening | the muzzle, `aimDegrees` 0; now and then, after a big shot |
| `gun_mist` | a silencer's: no flash, a thin mist and an ember | the muzzle, `aimDegrees` 0, in place of flash and smoke |
| `gun_ground_light` | the flash's light on the ground (`additive`, `flat`) | laid flat on the ground under the muzzle; start it with the flash |

A flash lasts a sixth of a second (5 frames at 30 a second) and is at its
biggest in its first frame. The flashes and the light can be recoloured
(`homeTint`: a blue flash is blue all through, palest in its heart).
Review sheet: `dart run tool/shooting_sheet.dart <dir>
gun_flash,gun_smoke,gun_mist,gun_ground`.

**Special rounds**, for a science fiction gun: `electric`, `fire` and
`poison`, each a set of four.

| effect | what | anchor and placing |
|---|---|---|
| `gun_electric_flash`, `gun_fire_flash`, `gun_poison_flash` | two crossed bars, a ring and arcs; flames that curl up; needles of slime and a green breath | the muzzle, `aimDegrees` 0, in place of a `gun_flash_*` |
| `gun_electric_shot`, `gun_fire_shot`, `gun_poison_shot` | the round flying to its target: a ball between two bars, a burning ball, a dripping blob; each leaves its trail | as `tracer_shot` (Shooting): `reachMetres` 2.5, `travelSeconds` 0.18, then the hit |
| `gun_electric_fly`, `gun_fire_fly`, `gun_poison_fly` | **loops** of the same three for a game that moves the round itself | pivot on the round, `aimDegrees` 0 |
| `gun_electric_hit`, `gun_fire_hit`, `gun_poison_hit` | a burst, then what the round does: arcs crawling, flames licking up into smoke, a cloud that bubbles | where it struck (`chest`) |

What a round does to what it hits is the game's; the status effects
(`status_*`) can go on from the hit. All can be recoloured (an electric
round in violet, a fire round in blue). Review sheet: `dart run
tool/shooting_sheet.dart <dir> gun_electric,gun_fire,gun_poison`.

### Row blast

A blast that runs along a row of squares, as a bomb's in a maze seen from
above: three pieces laid flat on the ground (`flat`, right in the frame
along +x, up along -z), each exactly 1 x 1 m, pivot in its middle, 12
frames at 24 a second. The Effects screen's **Row blast** group.

| effect | what | where the fire runs through (`joins.sides`) |
|---|---|---|
| `blast_row_centre` | the middle of a cross | `out` of all four sides |
| `blast_row_arm` | one square of an arm, running to the right | `in` at the left, `out` at the right |
| `blast_row_end` | the last square of an arm | `in` at the left |

**Laying a cross.** The centre on the bomb's square; on each side as many
arms as it reaches less one, then an end; each turned about its middle in
quarter turns so that its right points **away from the bomb**. Start them
all at the same moment: the same flames then lie on both sides of every
edge in every frame, so the cross is one fire with no gap. For other
squares scale all of them alike.

`joins` in the sidecar: `set` (`blast_row`: pieces of one set go
together), `metres` (the square's side), `sides` (above, as the frame is
drawn: `left`, `right`, `up`, `down`). It is at its fullest from the second
frame, wide enough to fill its row (0.85 m of the metre), cools from white
to dark red and is gone at 0.5 s with a wisp or two of smoke: how long a
square stays dangerous is the game's (about 0.35 s matches the picture).
Sample the sheet with nearest, or keep half a pixel inside each frame, or
a neighbouring frame bleeds in at the edges. All three can be recoloured
together (`homeTint`: blue all through), and the colours are in a game
pack (`blast_row_arm_blue`...). Checked by
`packages/vfx_kit/test/row_blast_test.dart`; picture: `dart run
tool/row_blast_sheet.dart <dir>`.

### On a creature

An effect that stays on a living thing and goes round for as long as it
does (`packages/vfx_kit/lib/src/worn.dart`). The Effects screen's **On a
creature** group; in every colour of the hits (`coat_embers_ice`...). A
monster's file says which it wears and where (Monsters, An element).

| Effect | What | Where |
|--------|------|-------|
| `coat_embers` | **loop**: fine sparks winding up off a burning coat, burning out to flecks of ash, a few snapping off to the side | pivot on its back; drawn as wide as the creature is long |
| `coat_drips` | **loop**: fat drops letting go all along something just out of the water, and a shiver of spray off its top (in the hits' colours too) | pivot in the middle of its body; drawn as wide as the body |
| `mouth_froth` | **loop**: bubbles swelling in a clot at the mouth, sliding down and bursting, a few drifting off (in the hits' colours too) | pivot at `mouth` |
| `coat_spores` | **loop**: spores drifting up off a poisonous thing and hanging in the air round it (in the hits' colours too) | pivot on its top; drawn as wide as the cap |
| `coat_sparks` | **loop** (2.4 s): current snapping off something twice, a fork and a few white sparks and then a weaker one, dim specks of charge between | pivot on its back; drawn as wide as the creature is long |
| `coat_motes` | **loop**: lit specks hanging in the air round something with a light of its own, each swelling, shining once and going out | pivot in the middle of its body |
| `mouth_drool` | **loop**: strings of slime stretching from the mouth, letting go and dripping (in the hits' colours too) | pivot at `mouth` |

### Voxel effects: `<name>.voxel.glb` + `<name>.vox` + `<name>.voxel.json`

The Effects screen's **Voxel** view (Select) exports an effect's voxel
version instead of its flipbook, for the effects that have one: every
battle effect (102) and the Field group (8: not the other field and world
effects such as dust, teleports and markers, nor the smoke family;
`voxelEffects` in vfx_kit's `voxel.dart`, checked in batches on review
sheets made by `tool/vfx_voxel_sheet_test.dart`). Made by
vfx_kit's `voxel.dart` from the same particles as the flipbook
(`particlesAt`): each emitter is given depth (`revolve`: turned round the
upright axis, so bursts become balls; `aim`: turned a little round the aim
axis, so jets become cones; `planar`: paths stay in the picture's plane;
`ground`: flattened rings lie on the ground; `flat`: the whole picture
laid on the ground, its up turned away from the camera, as the exit arrows;
`scatter`: weather, each particle at its own depth through the tile's
cube), and each sprite is stamped as
cubes. One cube is one pixel of the flipbook (its
`effect.billboardMetres` / 32), so
about 4-9 cm. Colours are 15-bit; see-through is an ordered 3D dither, as
the flipbook's. The .glb also goes to the Asset Locker as a model (tags
`effect`, `voxel`; the sidecar in `extra.voxel`).

- **`.voxel.glb`**: a root node named after the effect with one child per
  frame (`<name>_000`, ...), each a mesh of the frame's cubes with touching
  faces merged and hidden faces left out (empty frames: a node without a
  mesh). The animation `play` shows one frame at a time: each frame node's
  `scale` is keyed `STEP` to 1 during its 1/fps seconds and 0 otherwise
  (loop it if `loop`). One material, `voxel_glow`, or two where only part of
  it glows (`voxel_glow` and `voxel_scene`, each its own primitive of a
  frame's mesh); each material's `extras.light` is `glow` or `scene`: multiply a
  `scene` one's colour by the scene's light (Effects: Light). `KHR_materials_unlit`:
  colours are in `COLOR_0` (linear, 16 bits; alpha as it is) with the side
  shading baked in (top brightest), so
  draw it unlit (self-lit). For glows use additive blending if the engine
  can; opaque also looks right. Metres, +y up, the pivot at the origin;
  aimed effects point along +x. Root `extras`: `fps`, `loop`, `seamless`
  (loops), `tile` (weather, as the sidecar's), `anchor`.
- **`.vox`** (MagicaVoxel 150): one model per frame on a shared grid, placed
  side by side along x in the scene; up to 255 colours (the most used kept,
  the rest to the nearest). MagicaVoxel's z is up.
- **Sidecar** (`format: "vfx-voxel/1"`): `name`, `glb`, `vox`,
  `frameCount`, `endingFrames` (as the flipbook's), `fps`, `loop`, `cellMetres` (cube size), `anchor` (as the
  flipbook's), `reachMetres` / `travelSeconds` / `aim: "+x"` on casts,
  `axes`, `material`, `light` (`scene`, `glow` or `mixed`), `materials`
  (each one's `light`), and `frames` (`voxels`, `triangles` per frame).
  Loops add `seamless` (as the flipbook's). Weather adds `tile`: `cells`
  (cubes a side: 64 for rain and its splashes, 32 for snow), `metres`
  (2), `min` (the tile's lowest corner, x y z in metres) and `wraps`: rain
  and snow wrap round all six sides of their cube (lay copies side by
  side, stacked and one behind another); `rain_splashes` wraps in x and
  z only (lay it once, on the ground).

A frame is up to about 3,000 cubes and 7,500 triangles (the big vape spells);
most are under 1,500 triangles.

### Blood: battle effects and spatter textures

Two things that go together: flipbook effects for a hit that draws blood,
and still textures of the blood it leaves. Both come in four colours
(**red, green, blue, yellow**: each its own dark, mid and light tones,
not red shifted round), and the textures can also be tinted to any
colour a game picks. Nothing in them is marked or rated: which a game
shows is the game's choice.

**The effects** (Effects screen, group **Blood**; ordinary flipbooks,
`<name>.png` + `<name>.vfx.json` as above, plus `colour` and `leaves` in
the sidecar). Each is named `<effect>_<colour>`:

| effect | what it draws | pivot |
|---|---|---|
| `blood_slash` | a spray thrown along a cut, lower left to upper right (mirror the card for the other way) | chest |
| `blood_stab` | a tight jet out of the wound, aimed (`aimDegrees` 0) | chest |
| `blood_blunt` | a short burst all round with a haze | chest |
| `blood_bite` | two rows of punctures that squirt, then drip | chest |
| `blood_claw` | three torn lines, thrown down and to the right | chest |
| `blood_shot` | a bullet hit: a small puff back, a long fine cone out the far side, aimed (`aimDegrees` 0) | chest |
| `blood_crit` | a critical hit: a big burst with long streaks | chest |
| `blood_gore` | a heavy burst with tumbling chunks | chest |
| `blood_drip` | bleeding over time: drops welling and falling; loops | chest |
| `blood_pool` | a pool spreading on the ground; hold its last frame, then lay a pool texture | feet |
| `blood_screen` | fat splashes landing on the screen and running down; draw it over the whole screen (`anchor: "screen"`) | screen |
| `blood_toon_splat` | cartoon: a comic splat with an outline | chest |
| `blood_toon_drops` | cartoon: three big round drops | chest |
| `blood_toon_ink` | cartoon: an ink blot flung out on stalks | chest |
| `blood_toon_fountain` | cartoon: a silly fountain; loops | feet |

They are drawn with normal transparency (`blend: alpha`) at the full 64
pixels (finer than the chunky effects), hard edged; only the haze is
dithered. Play a hit's effect on the target, and when it ends lay one of
its `leaves` on the ground or the wall behind.

**The spatter textures** (written to `Effects/blood_spatter/` with any
Blood effect, the Blood group or Export all; in a game pack, to
`blood_spatter/` when it holds a Blood effect or every effect): 154
transparent pictures, every one a different mark, numbered as on
the review sheets (`number`; a number once given never changes, new
ones are added at the end). 138 gory ones in 15 groups and a cartoon
set of 16:

| group | what |
|---|---|
| `mist` | fine mist |
| `drops` | drops and drips fallen from above |
| `castOff` | arcs thrown off a swung weapon |
| `impact` | bursts where a blow landed |
| `spray` | sprays with a direction |
| `splat` | thick splats |
| `pool` | pools |
| `run` | drips and runs down a wall |
| `smear` | smears |
| `drag` | drag marks |
| `print` | hand, foot, shoe, boot and paw prints |
| `wipe` | wipes |
| `dried` | dried and flaking blood |
| `edge` | at a wall's foot, a corner or an edge |
| `scene` | big ones for a pavement or the side of a building (someone shot against a wall, a body dragged off, a pool finding the joints between slabs); each says how wide it is in the world (`metres`) |
| `toon` | the cartoon set: bold shapes with an outline |

Files, per spatter `<id>`:

- `<id>_<colour>.png`: wet, in each of the four colours;
- `<id>_<colour>_dried.png`: the same mark dried (darker, duller, a dark
  rim, no shine); the cartoon set has no dried ones;
- `<id>_tint.png`: greys to colour yourself.

The pictures are 64 x 64, 128 on a side for long and big marks, up to
256 for the `scene` ones (`size`), straight alpha, sampled nearest. A **hard** one (`edge:
"hard"`) is solid or clear at every texel (a cutout: PS1 style); a
**soft** one also has a faint see-through haze round it (alpha 110).

`blood_spatter.json` (`format: "blood-spatter/1"`) lists everything:

| key | meaning |
|---|---|
| `count` | how many spatters |
| `groups` | each group's `label` and its `spatters` (ids) |
| `colours` | each colour's `tint` (one colour to multiply the tint picture by) and its tones `fresh`, `dried` and `cartoon` (`thin`, `body`, `deep`, `shine`, `outline`...), as `#RRGGBB` |
| `tint` | how to colour a `_tint.png`: `greys` gives the grey each tone is painted in (`thin`, `body`, `deep`, `shine`, `outline`), `hazeAlpha` the haze's alpha |
| `spatters` | every spatter: `id`, `number`, `group`, `label`, `surfaces`, `size` `[w, h]`, `edge` (`hard`, `soft`), `style` (`gory`, `cartoon`), `lay`, `cover` (the share of it that is blood), and `files` (`tint`, and per colour `fresh` and `dried`) |

`surfaces` says what a mark suits: `floor`, `wall`, `object`, `vehicle`,
`character`. `lay` says how it sits: `anywhere` (turn it any way), `upright`
(a run: its top is up the wall), `along x` (a drag or a trail: it runs
left to right), `bottom edge`, `top edge` or `corner` (it belongs
against that edge of what it is laid on), `fold at the middle` (half on
the floor, half up the wall).

**Another colour of blood.** Either multiply `<id>_tint.png` by one
colour (quick: every tone a shade of it), or, for a proper set, swap
each grey for a tone of your own (the five greys in `tint.greys`). In
this repo: `BloodTones.from(0xRRGGBB)` works the tones out from one
colour, `renderSpatter(spatter, tones, dried: ...)` paints the picture,
and `bloodEffect(name, tones)` makes any of the effects in it.

Checked by `packages/vfx_kit/test/spatter_test.dart` (every spatter
different from every other, every file read back) and
`packages/vfx_kit/test/blood_fx_test.dart`.

**Fading away.** No faded copies are shipped: turn a mark's opacity down
over time (its material's or sprite's alpha, 1 to 0) and take it away at
0. Blend it (alpha blending) while it fades; an alpha-tested (cut-out)
material cannot be half there. The data files say it as `fade:
"opacity"`: the blood, paint, mud, prints and tyre tracks, and the skid
marks. The same goes for any part of a model (a car's broken-off bumper):
give that part's node a copy of its material set to blend, and fade it.

### Blood on characters: `extras.blood`

Any blood goes on any character, whatever its body and clothes, without
a bloody copy of a garment. Every character's .glb (both creators') has a
second set of texture coordinates (`TEXCOORD_1`) laid out by the parts
of a body, and one set of grey pictures that fits them all.

A character's .glb carries every picture and a ready material for each
(`blood_<id>`). `extras.blood`:

| key | meaning |
|---|---|
| `texCoord` | which coordinates the pictures use (1) |
| `size`, `filter`, `blend` | 512 x 512, sampled nearest, alpha blended |
| `fade` | how to fade it: the alpha of the material's `baseColorFactor` |
| `light` | `scene`: it is lit as the body it is on is (Effects: Light) |
| `looks` | every blood by id: `label`, `note`, and its `image`, `texture` and `material` (indexes in the file) |
| `colours` | what to multiply a picture by (`baseColorFactor`, linear) for red, green, blue and yellow blood, `wet` and `dried`; any other colour works |
| `meshes` | the meshes that have the coordinates |
| `parts` | each body part's place in the pictures (`rect` x, y, w, h in texels) and how many texels go once round it (`around`; the first quarter or so comes again after that, so paint both) |
| `worn` | the blood the design wears, if any (`look`, `colour`, `dried`, `opacity`) |

**On faces** (`face`, `head_wound`, `nose`) the blood is thin: many texels
are partly see-through, so blend the picture, never cut it out at half
alpha. The pictures' head rows are lined up with each character's own
brows, eyes and mouth (0.48, 0.6 and 0.739 of the way down the head's
`rect`), so a cut lip is on the lip on every head. The `face` attach node
says where those are for anything else a game puts there: it is between
the eyes, `extras.mouthBelow` metres straight above the mouth and
`extras.browAbove` metres under the brows.

**To put blood on in a game:** draw each mesh in `meshes` a second time
with the look's material (Godot: `material_overlay` with a small shader that
reads `UV2`, its own materials take colour from the first set only;
three.js: a second mesh on the same skeleton), its
`baseColorFactor` set to the colour. Several can be on at once: a shot,
then a cut lip. Offset it toward the camera a little (depth bias) if it
flickers. To fade it, lower the alpha.

**Worn blood** (a design's own) is already in the file as meshes
`<mesh>.blood`, 1.2 mm off what they are on, on the same skeleton, on
nodes `<node>.blood` (`extras.of` names the node each is on: hide them
together, e.g. a hand shape and its blood). They share the material
`blood_worn`: hide them, or lower its alpha, and the character is clean.

The looks, smallest first: `shot_chest`, `shot_belly`, `shot_shoulder`,
`shot_back`, `shot_arm`, `shot_leg`, `shots` (three), `wiped_shirt`,
`wiped_legs`, `hand_print`, `slash_chest`, `stab_side`, `claw_chest`,
`cut_arm`, `cut_cheek`, `split_lip`, `cough`, `knuckles`,
`knees`, `specks`; bigger, a place each: `hands`, `face`, `head_wound`,
`nose`, `chest`, `belly`, `back`, `arms`, `legs`, `feet`; the whole body:
`light`, `medium`, `heavy`, `drenched`.

**Garments and equipment** (an equip set's pieces, equipment .glbs)
have the same coordinates, laid out on the character they were made for,
and `extras.blood` (`texCoord`, `meshes`, `worn`); the pictures are in the
body's file, or in `body_blood/`. So a jacket put on in the game takes
the blood the body has. Pieces that move by themselves (a propeller,
dangling earrings), and weapons, have none.

**`body_blood/`** (written with any Blood effect; in a game pack that has
the blood spatters): every picture by itself, `<id>_tint.png` (grey, to
multiply by a colour) and `<id>_<colour>.png`, `<id>_<colour>_dried.png`;
`body_blood.json` (`format: "body-blood/1"`) has `parts`, `colours` and
`looks` as above, each look with its `group` (`damage`, `place`, `cover`)
and `files`. Paint your own by the `parts`.

Checked by `test/body_blood_test.dart`.

### Shoe prints: `extras.footprints`, `footprints/`

The bloody prints a character's own feet leave, at the size of its own
shoe (measured on the model with its sliders), with that shoe's tread,
at five levels: `soaked`, `heavy`, `medium`, `light`, `faint`. Grey, to
multiply by a blood's colour (or mud's, or paint's).

Every character's .glb has its own shoes' prints in one picture, and
`extras.footprints` says where each is:

| key | meaning |
|---|---|
| `image` | the picture (index in the file) |
| `shoe`, `label`, `tread` | whose sole |
| `length`, `width` | the sole, metres |
| `prints` | by level: `left_foot` and `right_foot`, each `[x, y, w, h]` in texels |
| `tileMetres` | how big one print's rectangle is on the ground |
| `metresPerTexel`, `size`, `toes` | 0.0025; the picture; the toes point `up` it |
| `out`, `ahead` | the print's middle from under the character's middle: this far out to its own side, this far forward |
| `step` | how long its steps are, left print to the next right print |

**A trail:** walk along the path; every `step` metres lay the next
print, `left_foot` then `right_foot` in turn, `out` metres to that side,
its top along the way it walks. Start at `soaked` or `heavy` where the
blood is and go down a level every few steps.

**`footprints/`** (written with `body_blood/`): every shoe and the bare
feet on every body of both creators, each foot a picture of its own:
`<body>_<shoe>_left_foot_<level>.png` and `..._right_foot_...`, and all of
them in one, `<body>_<shoe>_all_tint.png`. `footprints.json` (`format:
"footprints/1"`): `levels`, `colours` and `soles` (each with `body`, `creator`,
the numbers above, `all` and `files` by level and foot). A character with
its own body sliders has its own size in its .glb.

### Paint splatter

Still textures of thrown, dripped, driven-through and wind-blown paint,
the sister set of the blood spatters: for a barrel of paint a car drives
through, a paint fight, a spilled tin, a dribbled wall. 61 pictures,
numbered as on the review sheet (a number once given never changes). In
eight paint colours (**white, black, red, orange, yellow, green, blue,
pink**), wet and dried, plus a grey one to tint to **any** colour.

Written to `Effects/paint_splatter/` when any splatter of the Effects
screen's **Paint** tab is exported, or the group, or everything; in a game pack, to
`paint_splatter/` when it holds every effect (`paintSplatter` in the
pack's list: `file`, `bytes`, `pictures`, `totalBytes`).

| group | what |
|---|---|
| `blob` | heavy blobs and drops |
| `string` | long strings, loops, strings broken into beads |
| `web` | webs of strings, a torn sheet |
| `run` | thick runs down a wall, each stopped in a bead |
| `burst` | bursts from a barrel, all round or to one side |
| `drive` | driven through: hit head on, thrown up a side, a torn sheet, a puddle with wheel tracks |
| `wheel` | off a wheel: a fan, round an arch, streaks, tyre tracks, a skid |
| `wind` | blown back by the wind: tails, rivulets, a combed coat, creeping drops |
| `pool` | puddles |
| `toon` | a cartoon set with an outline |

Files, per splatter `<id>`: `<id>_<colour>.png` (wet),
`<id>_<colour>_dried.png` (the same mark dried: matt, no shine; the
cartoon ones have none) and `<id>_tint.png` (greys to colour yourself).
64, 128 or 256 pixels a side, straight alpha, every texel solid or clear
(a cutout), sampled nearest.

`paint_splatter.json` (`format: "paint-splatter/1"`):

| key | meaning |
|---|---|
| `count` | how many splatters |
| `groups` | each group's `label` and its `splatters` (ids) |
| `colours` | each colour's `body` (its plain colour) and its tones `fresh` and `dried` (`thin`, `light`, `body`, `shade`, `shine`, `outline`), `#RRGGBB` |
| `tint` | `greys`: the grey each tone is painted in in a `_tint.png` |
| `splatters` | every splatter: `id`, `number`, `group`, `label`, `surfaces` (`floor`, `wall`, `object`, `vehicle`, `character`), `size` `[w, h]` in pixels, `metres` `[w, h]` (how big the whole picture is in life; scale it as you like), `style` (`paint`, `cartoon`), `lay`, `runsOff`, `cover`, `files` |
| `flow` | how paint moves, in numbers (below) |

`lay`: `anywhere` (turn it any way), `upright` (its top is up) or `along
x` (the way it was thrown, driven or blown runs left to right; for the
other side of a car mirror the picture). `runsOff` lists the sides of the
picture the paint runs off, cut straight: lay that side against an edge
or over more paint.

The paint is drawn lit from the upper left, as a raised, rounded skin.

**Any other colour.** Multiply `<id>_tint.png` by it, or swap each grey
for a tone of your own (`tint.greys`; better for dark and very pale
paint, whose shine a multiply cannot show). In this repo:
`PaintTones.from(0xRRGGBB)` and `renderPaint(splat, tones, dried: ...)`.

**How paint moves** (`flow`; in this repo `PaintFlow`, which has the
formulas). For a game that lays paint itself, or lets it run. Worked out
for ordinary wall paint with the usual drop and film formulas and judged
by eye, not measured. Millimetres unless it says `metres`; `speed` in
m/s:

| key | meaning |
|---|---|
| `staysThick` | the thickest coat that stays put on a face leaning 90 (upright), 60, 30 and 10 degrees; thicker runs |
| `marks` | a `drop` across landing at a `speed`: how far `across` its mark is, how `thick` it lies, how wide a run off it is (`runWide`, the same top to bottom), the `bead` it stops in, and how far it runs down an upright wall (`runsUpright`) |
| `strings` | how long strings get, as times the blob they hang from, and how wide |
| `offTyre` | the biggest drops off a tyre, by its speed |
| `wind` | the speed wet paint starts to streak back at (`from`), and how far, as times the blob |
| `fromBurst` | by distance from a burst 200 litre barrel: the share of the surface covered (`cover`), how `thick`, the blobs' size and the strings' length (smallest, biggest) |

Checked by `packages/vfx_kit/test/paint_test.dart` (every splatter
different from every other, every file read back) and, in the app,
`test/effects_page_test.dart` and `test/game_pack_test.dart`.

### Mud splatter

Every paint splatter again as **mud**: splatter n here is paint splatter
n, the same size, laid the same way, for the same surfaces, so a game can
use one for the other. Clods, crumbs, slumps with muddy water running out
of them, splashes, sheets thrown up a car's side, off a wheel, round an
arch, over a bonnet or a windscreen, puddles, tyre tracks, a cartoon set.
In four muds, `brown`, `black` (black earth), `red` (red clay) and `grey`
(grey clay), wet and dried, plus greys to tint to any other.

Written to `Effects/mud_splatter/` when any splatter of the Effects
screen's **Mud** tab is exported, or the group, or everything; in a game
pack, to `mud_splatter/` when it holds every effect (`mudSplatter` in the
pack's list).

Files, per splatter `<id>` (`mud_...`): `<id>_<mud>.png` (wet, with a
little shine), `<id>_<mud>_dried.png` (pale, cracked where it lay thick),
`<id>_tint.png` and `<id>_tint_dried.png` (greys; the dried one has the
cracks). The cartoon ones have no dried pictures. The same texels are mud
in all of them, so a game can fade from wet to dried.

`mud_splatter.json` (`format: "mud-splatter/1"`) has the keys of
`paint_splatter.json` (Paint splatter), with these differences: `style`
is `mud` or `cartoon`; `files` also has `tintDried`; in `dried` tones
`outline` is the bottom of the cracks; `flow` is mud's:

| key | meaning |
|---|---|
| `staysThick`, `wateryStaysThick` | the thickest coat of thick mud, and of the muddy water that runs out of it, that stays put on a face leaning 90 (upright), 60, 30 and 10 degrees |
| `marks` | a `clod` landing at a `speed`: how far `across` its mark is and how `thick` it lies |
| `offTyre` | the biggest clods off a tyre, by its speed (specks of 1 to 4 mm fly among them) |
| `upASide` | up a car's side by a wheel, by height above the ground (`metres`): the share of it covered (`cover`), how `thick`, the clods' size (smallest, biggest) |
| `behindWheel` | how much of that is left, by distance behind the wheel |
| `cracks` | mud thinner than `from` dries whole; thicker cracks into pieces `timesThick` its thickness across |

Millimetres unless it says `metres`; judged by eye and simple formulas,
not measured. In this repo: `mudLibrary`, `mudColours`, `MudFlow`,
`renderPaint` (vfx_kit's `mud_splat.dart`). Checked by
`packages/vfx_kit/test/paint_test.dart`, `test/effects_page_test.dart`
and `test/game_pack_test.dart`.

### Tyre tracks in paint, mud and snow

What a tyre that has just run through paint, or mud, leaves on whatever
it rolls over next: all 12 treads the cars and vehicles have, each with
all eight marks (`print`, `brake`, `yaw`, `scuff`, `burnout`, `abs`,
`flat`, `rimScrape`: Skid marks), in **four muds**, in the eight paint
colours, and in **snow** carried out onto bare ground (`snow`, and dirty
`slush`), fresh and dried (snow: half melted). Written to `Effects/tyre_tracks/` when anything
of the Effects screen's **Paint** tab is exported (a splatter: the
splatters; a track: the tracks; the group: both), or everything is; in a
game pack, to `tyre_tracks/` when it holds every effect (`tyreTracks` in
the pack's list).

- `tyre_track_<colour>.png`, `tyre_track_<colour>_dried.png` (`mud`: the
  brown one, `mud_black`, `mud_red`, `mud_grey`,
  `white`, `black`, `red`, `orange`, `yellow`, `green`, `blue`, `pink`,
  `snow`, `slush`):
  one picture a colour with every tread and mark in it, all laid out
  alike, solid or clear at every texel;
- `tyre_track_paint_tint.png`, `tyre_track_mud_tint.png`,
  `tyre_track_snow_tint.png`: greys, for any other colour;
- `snow_track_<set>.png`: the tracks cut **in** snow, one picture for each
  ground under it: `snow`, `slush`, `snowAsphalt`, `snowConcrete`,
  `snowBrick`, `snowWood`, `snowDirt`, `snowGrass`, `snowGravel`,
  `snowSand`, `snowPacked`, `ice` (see `inSnow`);
- `tyre_tracks.json` (`format: "tyre-tracks/1"`):

| key | meaning |
|---|---|
| `size` | a picture's width and height |
| `rects` | tread → mark → piece → `[x, y, w, h]` in the picture; the tread is the wheel's own `tread` |
| `pieces` | `start` (the puddle it went through), `wet`, `tacky`, `drying`, `faint` (each tiles along the track with itself), `end` (running out to nothing); lay them in that order, left to right the way the tyre rolls away |
| `wetness`, `suggestedRepeats` | how much is still on the tyre in each piece; how many of each tiling piece to lay (or as many as the game likes) |
| `strip`, `tyre`, `widthPerTyreWidth`, `lengthPerTyreWidth` | a strip's height in pixels and where the tyre is in it (the rest is what is thrown beside it); how wide and long a piece is laid, as times the tyre's width |
| `colours` | each colour's `stuff` (`mud`, `paint`, `snow`), its tones and its `files` (`fresh`, `dried`, `tint`) |
| `tint` | the `greys` and the three `files` |
| `inSnow` | the tracks cut in snow: laid and read exactly as a room's Skid marks (`types`, `piece`, `tyre`...), its `sets` each with `label`, `note`, `file`, `size`, `strip`, `marks` and `rects` (tread → mark → `start`, `middle`, `end`) |
| `marks`, `treads` | each mark in words; each tread's map and which tyres have it |

A track is the paint or mud alone: lay it over any ground, and on soft
ground over that ground's own mark. `start`'s right edge meets `wet`'s
left, and `faint`'s right `end`'s left, pixel for pixel.

Drawn by skid_kit's `tracks.dart`; checked by
`packages/skid_kit/test/marks_test.dart` and, the files read back,
`test/effects_page_test.dart`. Review sheet:
`tool/tyre_track_sheet_test.dart`.

### Emote bubbles: `emote_<name>.png` + `.vfx.json` + `.pixelforge.json`

Old-JRPG speech bubbles that pop up above a head: `exclaim`, `question`,
`sad`, `heart`, `anger`, `sweat`, `music`, `dots`, `zzz`, `idea`,
`gloom` (dark lines hanging over a frown). Pixel
art authored as grids in `packages/vfx_kit/lib/src/emotes.dart`, Sega
Genesis 9-bit palette only (channels 0, 36, 73, 109, 146, 182, 219, 255;
the orange accent is on that grid too). 24x24 frames, 4-frame pop-in
(grow, overshoot up, settle), then hold the last frame.

Same sidecar format, with `kind: "emote"`, `blend: "alpha"`, `loop: false`,
`holdLastFrame: true`, `frameDurationsMs`, `filter: "nearest"`,
`billboardMetres` 0.45, `pivot` at the bubble's tail tip and
`offsetAboveHeadMetres` (put the pivot that far above the head top).
`emote_<name>.pixelforge.json` is the same emote as a Pixel Forge sprite
(open it there to edit); `genesis_emotes.palette.json` is the palette.
The Effects page and a game pack write all four.

Every effect in every colour, flat and in voxels, every emote and every
paint and mud splatter is exported and read back by
`apps/character_creator/test/every_option_effects_test.dart`: a new option
that does not reach its files fails there. A colour named after what an
effect is made in is the same picture as "as made".

## Energy attacks

Balls of energy, flaming balls, beams in three sizes, the glow that
gathers before one is fired and the burst where it lands
(`packages/vfx_kit/lib/src/energy.dart`), and the nine bare-hand moves a
character fires them with
(`apps/character_creator/lib/src/moves/moves_energy.dart`). The effects
are low-poly meshes, not sprites: a game moves and stretches them
itself. Two halves:

- **the effect pieces**: `<name>.glb` + `<name>.energy.json`. The app
  writes them in two places: the Effects screen's **Export all**
  (`Documents/Character Creator/Effects/energy/`), and every **game
  pack** that holds a character or has "Every effect" ticked
  (`<pack>/energy/`, listed in `pack.json`'s `energy`: Game pack). So a
  pack with a character carries both halves: the clips in the
  character's `.glb` and the pieces they are played with. In code:
  vfx_kit's `exportEnergy(dir)` (the files by name: `energyFiles()`; one
  piece: `exportEnergyPiece`);
- **the character's clips**: in every character's own `.glb`, with a
  node that says where the attack starts at every moment.

Nothing here is a rule. Every number is a start a game can change.

### The effect pieces: `<name>.glb` + `<name>.energy.json`

All of them go into one folder (`energy/`):

| File | What |
|------|------|
| `energy_charge.glb` + `.energy.json` | the glow that gathers before an attack (`kind: "charge"`) |
| `energy_ball.glb` + `.energy.json` | a small ball with a tail (`kind: "ball"`) |
| `energy_ball_flame.glb` + `.energy.json` | a ball in two crowns of flame, with embers (`kind: "ball"`) |
| `energy_beam_thin.glb`, `energy_beam_medium.glb`, `energy_beam_wave.glb` + `.energy.json` | the three beams (`kind: "beam"`) |
| `energy_impact_small.glb`, `energy_impact_medium.glb`, `energy_impact_big.glb` + `.energy.json` | the burst where an attack hits (`kind: "impact"`) |
| `energy_page.png` | the one texture page, on its own (each .glb also embeds it) |
| `energy_colourways.json` | the seven ready colourways |
| `energy_attacks.json` | the attack table: which pieces make which attack, and how to play it |

Axes of every piece: metres, +y up, **+z the way the attack travels**.
A ball's origin is its middle; a beam's is its start; the charge's is
the point it gathers on; an impact's is the point hit.

**The .glb.** A small tree of named nodes, each mesh in one of four
materials, and named animations that key only the nodes' `translation`,
`rotation` and `scale` (linear, or `STEP` for the flicker: 15 steps a
second, `stepsPerSecond`). Nothing fades: every piece ends by shrinking
or thinning to nothing, so a game only has to play the animation. Each
animation has `extras`: `loop` and `duration` (seconds). Nodes that must
face the camera have `extras.billboard: true` (also listed in the
sidecar's `billboards`). Vertices carry `COLOR_0`: a brightness (the same
value in r, g, b and alpha), to be multiplied in. The texture sampler is
nearest, clamped.

**The four materials** (all `KHR_materials_unlit`):

| Material | `extras.slot` | `extras.colour` | `extras.blend` | What |
|----------|---------------|-----------------|----------------|------|
| `energy_core` | `core` | `core` | `opaque` | the white-hot middle; no texture |
| `energy_glow` | `glow` | `glow` | `additive` | the glow |
| `energy_aura` | `aura` | `aura` | `additive` | the outer glow and flames |
| `energy_spark` | `spark` | `core` | `additive` | crackles of lightning |

The three additive materials are written `alphaMode: BLEND`,
`doubleSided` and carry **`extras.clear.glow: true`**
(`"clear": {"glow": true, "tint": 0, "cover": 1, "edge": 0, "shine": 0}`).
glTF has no additive blend of its own, so this is the mark to read:
**draw every material whose `extras.blend` is `additive` (or whose
`extras.clear.glow` is true) with an additive blend**: its colour times
its texture's alpha times `COLOR_0` is added to what is behind it; black
adds nothing; it writes no depth. Where shells overlap they add up, which
is what makes the glow fall off in hard bands and burn out to white in
the middle, from any side, with no shader. (engine3d reads the same
`clear.glow`; "See-through parts" has the other `clear` values.) Drawn
with a plain alpha blend instead the pieces still show, only duller.

**The texture page** (`energy_page.png`, 256 x 128, embedded as the image
`energy_page`): white, its alpha the brightness, in a few hard levels.
Top left: a round glow with a four-point flare. Beside it: streaks.
Under them: plain. The right half: a shock ring in four frames, thick to
broken. Every piece and every colourway uses this one page.

**Colours.** An attack has three colours: `core` (near white), `glow`
and `aura`. The texture is white, so recolouring is only setting each
material's base colour to the colour its `extras.colour` names
(`energy_spark` uses `core`). Each sidecar gives the colours the file
was written in (`colours`: `{"core": "#RRGGBB", "glow": …, "aura": …}`)
and their name (`colourway`). `energy_colourways.json`
(`format: "energy-colourways/1"`) lists the ready ones under
`colourways`: `azure`, `gold`, `ember`, `crimson`, `violet`, `jade`,
`rose`. Pieces are written in `azure`, the flaming ball in `ember`. A
game may use any three colours of its own.

**The sidecar** (`<name>.energy.json`, `format: "energy-piece/1"`; the
same object is the .glb's top-level `extras`): `name`, `kind`, `glb`,
`axes`, `triangles`, `colours`, `colourway`, `materials` (each material's
`colour`, `blend` and `light`, always `glow`: they shine day and
night), `recolour` (the rule above, in words),
`billboards`, `stepsPerSecond`, `animations` (`{<name>: {seconds,
loop}}`), and what belongs to its kind:

| Kind | Root node | Animations | Its own keys |
|------|-----------|------------|--------------|
| `charge` | `charge` (the ball: `orb`) | `gather` (1 s, once: grows out of nothing while streaks rush in), `hold` (0.6 s, loop: full), `release` (0.12 s, once: a flash and gone) | `radius` 0.1 (metres as written), `how` (scale the whole piece by the attack's charge radius / `radius`) |
| `ball` | `ball` (`energy_ball`), `flameball` (`energy_ball_flame`) | `fly` (0.4 s, loop) | `radius` (0.09; flaming 0.16), `hit` (`{"shape": "sphere", "radius": …}`), `speed` (m/s: 16; flaming 12); `energy_ball` also `tail` (`node: "tail"`: its scale z stretches the tail, 1 as drawn, about 7 radii long; 0 hides it on a ball held still. `fly` keys this same scale for the tail's flicker, so set it after the animation is applied, or leave that channel out) |
| `beam` | `beam` | `flow` (0.4 s, loop: the beam running), `end` (0.24 s, once: it thins to nothing) | `radius`, `hit`, `extendSpeed`, `stretch`, `headLength`, `muzzleRadius` (below) |
| `impact` | `impact` | `burst` (once: 0.36 s small, 0.48 s medium, 0.72 s big) | `reach` (metres: 0.45, 0.9, 2.0), `hit` (a sphere, radius 0.6 x `reach`), `how` (put it on the point hit, its +z the way the attack was going, play `burst` once and remove it) |

### Stretching a beam

A beam .glb has three parts under its root `beam`:

- `muzzle`: the flare where it starts (stays at the origin);
- `body`: the beam itself, **1 m long along +z as written**;
- `head`: the rounded front end, at z = 1 as written.

The sidecar's `stretch` names them (`{"body": "body", "head": "head",
"how": …}`). For a beam `L` metres long:

1. set node `body`'s **scale z = L** (x and y stay 1);
2. set node `head`'s **translation z = L**;
3. leave `muzzle` alone, and keep `flow` playing (it keys other nodes:
   `body_shape`, `head_shape` and the flare, never `body`'s scale or
   `head`'s place, so the two do not fight).

When fired, grow `L` from 0 at **`extendSpeed`** metres a second (thin
44, medium 30, wave 20) until the head meets something or reaches the
attack's `range`; then hold `L` there, and play the impact piece at the
head, again and again, for as long as the beam is on. To stop, play
`end` (0.24 s) and remove the piece.

**Hit shapes.** A beam's `hit` is a capsule:
`{"shape": "capsule", "radius": …, "from": "the origin", "to": "the head
node"}`: a line from the piece's origin to the `head` node, `radius`
thick (1.04 x the beam's `radius`: thin 0.035, medium 0.13, wave 0.4).
Test it while the beam is on (the attack table suggests every 0.1 s,
`hitEvery`). A ball's `hit` is a sphere about its middle; an impact's a
sphere about the point hit. `headLength` and `muzzleRadius` are the
head's length and the flare's radius in metres, for a game that wants to
stop the beam a little short of a wall or keep the flare clear of the
hands.

### The attack table: `energy_attacks.json`

`format: "energy-attacks/1"`. Metres and seconds for a character of
Juno's size (a character clip's `energy.scale` scales the pieces and the
distances for other sizes). It has:

- `origins`: where an attack can start: `palms` (between both hands),
  `palm_R`, `fingertip_R`, `chest_core`, `mouth`;
- `originNode`: `energy_origin` (the node on the character, below);
- `poses`: the character clips by origin and role (the same table as a
  character's `clipSet.energy`, below);
- `pick`: in words, how a real-time game and a turn-based game use it;
- `attacks`: five, small to big:

| `id` | `label` | Projectile piece | Impact piece | `chargeScale` | `suits` (best origins; any will do) | `range` |
|------|---------|------------------|--------------|---------------|-------------------------------------|---------|
| `ball` | Energy ball | `energy_ball` | `energy_impact_small` | 0.7 | `palm_R`, `fingertip_R`, `palms` | 12 |
| `flame_ball` | Flaming energy ball | `energy_ball_flame` | `energy_impact_medium` | 1.2 | `palm_R`, `mouth`, `palms` | 12 |
| `beam_thin` | Thin beam | `energy_beam_thin` | `energy_impact_small` | 0.4 | `fingertip_R`, `palm_R`, `mouth` | 16 |
| `beam_medium` | Beam | `energy_beam_medium` | `energy_impact_medium` | 1.0 | `palm_R`, `palms`, `chest_core`, `mouth` | 16 |
| `beam_wave` | Big wave | `energy_beam_wave` | `energy_impact_big` | 1.6 | `palms`, `chest_core`, `mouth` | 24 |

Each attack has `id`, `label`, `kind` (`ball` or `beam`), `pieces`
(`charge`, `projectile`, `impact`: piece names), `suits`, `chargeScale`
(scale the charge piece by this) and the same attack written two ways.
**A game picks the one that matches how it plays; both are always
there.**

- **`realtime`** (the game moves the parts itself): `chargeSeconds`
  (`least` and `full`: how long to gather), `radius`, `hit`, `range`
  (metres), then for a ball `speed` (m/s) and `life` (seconds: `range` /
  `speed`), for a beam `extendSpeed`, `stretch`, `hitEvery` (0.1 s) and
  `endSeconds`; and `impact` (`piece`, `seconds`, `hit`).
- **`turnBased`** (the game plays it through): `distance` (how far the
  target stands: 5 m as written), `seconds` (the whole length) and
  `sequence`: steps in order, each with `step`, `at` (seconds from the
  start), `seconds`, `piece`, `play` (the piece's animation), `where`
  (`origin`, `target`, or `origin to target`), `pose` (which role of
  character clip plays: `charge`, `fire`, `hold`, `recoil`) and for the
  charge `scale` and `then` (the animation to go on with). The steps are
  `charge`, `fire`, `travel`, then for a beam `sustain` (with `with`: the
  impact piece played at the target every `every` seconds) and `end`,
  then `hit`. For another distance, change the `travel` step's `seconds`
  to distance / speed; any `seconds` can be stretched.

### On the character: the origin nodes

Every character .glb has five empty nodes that mark where energy leaves
the body, each a child of a joint, each with
`extras.energyOrigin: "<its name>"`. **A node's +z is the way an attack
leaves it.**

| Node | Child of | Where | Axes |
|------|----------|-------|------|
| `palm_L`, `palm_R` | `handL`, `handR` | the middle of the open palm, on its skin | +z out of the palm, +y to the finger tips |
| `fingertip_L`, `fingertip_R` | `handL`, `handR` | the tip of the hand | +z on along the fingers, +y out of the back of the hand |
| `chest_core` | `chest` | just clear of the breastbone | +z forward, +y up |

The file's extras list them: **`energyOrigins`**:
`["palm_L", "palm_R", "fingertip_L", "fingertip_R", "chest_core"]`. They
are placed for each body and size, and they are there whether or not a
game uses the energy clips (a game's own attack can start from them).

There is one more node, and it is the one to use with the clips:
**`energy_origin`**, a child of `hips`
(`extras: {"energyOrigin": "energy_origin", "keyed": true}`; the file's
extras name it in **`energyOriginNode`**). At rest it sits at the
`chest_core` point. **Every energy clip keys its `translation` and
`rotation`**, so that at every moment of the clip it is exactly where
the attack starts, its +z the way the attack goes (+y as near up as that
leaves):

- origin `palms`: half way between the two palms, moving out ahead of
  the hands as they turn to face the same way;
- `palm_R`: a little out from the right palm; `fingertip_R`: a little
  beyond the finger tips;
- `chest_core`: the chest point;
- `mouth`: just in front of the lips, measured on that character's own
  face (there is no `mouth` node: `energy_origin` is how a game finds
  it).

So a game needs no table of offsets: **read `energy_origin`'s world
transform each frame, and put the charge piece, the ball's start or the
beam's root there, turned the same way.** The keys are in the hips' own
axes (it is the hips' child), so the world transform is right wherever
the game has moved or turned the character.

### On the character: the nine clips

In every game export, whatever the character carries (group `energy`,
scene `battle`; no `@<loadout>` variants). Both hands are a chain of
four clips played in a row; the other five are each whole in one clip,
from the battle stance and back to it.

| Clip | Origin | Role | Seconds | Loop | What |
|------|--------|------|---------|------|------|
| `energyCharge` | `palms` | `charge` | 1.6 | no | into the coil: the knees sink, the body winds to its right, both hands cup a growing ball at the hip (short arms that do not reach round: further to the front) |
| `energyFire` | `palms` | `fire` | 0.5 | no | out of the coil: both palms thrust at the enemy; ends braced in the thrust |
| `energyHold` | `palms` | `hold` | 0.4 | yes | braced in the thrust while the beam runs |
| `energyRecoil` | `palms` | `recoil` | 0.9 | no | the beam cuts out: kicked back, then to the stance |
| `energyBlast` | `palm_R` | `attack` | 0.7 | no | a quick small blast off the right palm |
| `energyHand` | `palm_R` | `attack` | 1.6 | no | a beam off the right palm, the left fist back |
| `energyFinger` | `fingertip_R` | `attack` | 1.25 | no | a thin beam off the right hand's finger tips |
| `energyChest` | `chest_core` | `attack` | 1.6 | no | gathered in a crouch, then out of the chest |
| `energyMouth` | `mouth` | `attack` | 1.6 | no | a breath drawn in, then out of the mouth |

The arms of the seven hand clips are placed for this character's own
body, its clothes, head and size, and have a key every 1/60 s: between
the hip and the thrust the hands go round the front of the body, so play
the keys as they are (a few of them picked out and blended would swing a
hand through the face). Each clip of the chain starts where the one
before it ends, on every character, cartoon or realistic.

The file's **`clipSet.energy`** lists them by origin and role, so a game
never hard-codes a clip name (`energy_attacks.json`'s `poses` is the
same table):

```json
"energy": {
  "palms": {"charge": "energyCharge", "fire": "energyFire",
            "hold": "energyHold", "recoil": "energyRecoil"},
  "palm_R": {"attack": "energyHand", "quick": "energyBlast"},
  "fingertip_R": {"attack": "energyFinger"},
  "chest_core": {"attack": "energyChest"},
  "mouth": {"attack": "energyMouth"}
}
```

Each clip's `extras.energy`:

```json
"energy": {"origin": "palm_R", "node": "energy_origin", "role": "attack",
           "gatherAt": 0.1, "releaseAt": 0.62, "hold": [0.74, 1.2],
           "endAt": 1.2, "poseAt": 0.9, "scale": 1.0, "fits": true}
```

- `origin`, `role`: as in the table; `node`: always `energy_origin`.
- Times, seconds into the clip (a key that is missing means "not in this
  clip"):
  - `gatherAt`: start the charge piece (`gather`, then `hold`);
  - `releaseAt`: let the attack go: play the charge's `release` and
    start the ball or the beam;
  - `hold`: `[from, to]`: the part of the clip in which a beam can be
    held. To keep a beam on longer than the clip allows, stop or loop
    the clip between these two times for as long as the beam runs, then
    play on;
  - `endAt`: the beam ends (play its `end`);
  - `poseAt`: the moment the pose is at its fullest (for a still).
- `scale`: how big to make the effects on this character (1: Juno's
  size; a kid is smaller). Multiply the pieces' scale, and the table's
  distances and radii, by it.
- `fits` and `why`: the fit mark, below.

The times of every clip:

| Clip | `gatherAt` | `releaseAt` | `hold` | `endAt` | `poseAt` |
|------|-----------|-------------|--------|---------|----------|
| `energyCharge` | 0.3 | | 0.9 to 1.6 | | 1.2 |
| `energyFire` | | 0.2 | 0.34 to 0.5 | | 0.42 |
| `energyHold` | | | 0 to 0.4 | | 0.2 |
| `energyRecoil` | | | | 0.04 | 0.16 |
| `energyBlast` | 0.04 | 0.24 | 0.26 to 0.4 | 0.4 | 0.3 |
| `energyHand` | 0.1 | 0.62 | 0.74 to 1.2 | 1.2 | 0.9 |
| `energyFinger` | 0.08 | 0.46 | 0.54 to 0.95 | 0.95 | 0.7 |
| `energyChest` | 0.1 | 0.66 | 0.78 to 1.2 | 1.2 | 0.95 |
| `energyMouth` | 0.1 | 0.66 | 0.78 to 1.2 | 1.2 | 0.95 |

Each clip also has the same cues as **`events`** (the list the vape
spells use), for a game that fires effects from events:

```json
"events": [{"t": 0.1, "effect": "energyGather", "at": "energy_origin"},
           {"t": 0.62, "effect": "energyRelease", "at": "energy_origin"},
           {"t": 1.2, "effect": "energyEnd", "at": "energy_origin"}]
```

`energyGather` at `gatherAt`, `energyRelease` at `releaseAt`,
`energyEnd` at `endAt`; a clip has only the ones it has times for.

**Any attack with any clip.** The clips and the attacks are not tied
together: a game may fire the big wave from the finger tips or a ball
from the chest. An attack's `suits` only says where it looks best, and
`quick` (`energyBlast`) is the short clip for a small attack off the
palm.

### Putting an attack together

Real-time, with a one-clip pose (say `beam_medium` off `energyHand`):

1. play `energyHand`;
2. at `gatherAt` put `energy_charge` at `energy_origin` (follow the node
   each frame), scaled by the attack's `chargeScale` x the clip's
   `scale`; play `gather`, then `hold`;
3. at `releaseAt` play the charge's `release`, and put
   `energy_beam_medium` at `energy_origin`, turned the same way; play
   `flow` and grow its length at `extendSpeed`;
4. where the head stops, play `energy_impact_medium`'s `burst`;
5. at `endAt` (or later, having held the clip inside `hold`) play the
   beam's `end`, then let the clip finish.

With both hands: `energyCharge` (hold it inside its `hold` for as long as
the player charges, between the attack's `chargeSeconds.least` and
`full`), `energyFire` (the attack goes at its `releaseAt`), `energyHold`
looped while a beam runs, `energyRecoil` (the beam ends at its `endAt`).
A ball needs no `energyHold`: go from `energyFire` to `energyRecoil`.

Turn-based: play the attack's `turnBased.sequence`; each step's `pose`
names the role of clip to play; with a one-clip pose its own `gatherAt`
and `releaseAt` time the charge and fire steps.

### Fit marks: `energyFit`

The moves are bare-handed, and nothing is locked: a character carrying a
sword still has every clip (each with `gear: "stowed"`: see "Gear held
or stowed"). Instead each clip says whether it came out
right on this body with what it carries: `extras.energy.fits`, and when
false `why`, a list of:

| `why` | Meaning |
|-------|---------|
| `handsFull` | origin `palms`, and the character carries gear |
| `rightHandFull` | origin `palm_R` or `fingertip_R`, and the character carries gear |
| `palmsNotFacing` | charging: the palms do not face each other across the ball |
| `palmsApart` | the two hands ended up too far apart |
| `palmsNotForward` | firing with both hands: a palm does not face the enemy |
| `handNotForward` | the right hand does not point the attack forward |
| `notForward` | chest or mouth: the attack does not leave forward |

The file's extras sum it up in **`energyFit`**:

```json
"energyFit": {"profile": "energy/1", "fits": false,
  "origins": {
    "palms": {"fits": false,
              "clips": ["energyCharge", "energyFire", "energyHold", "energyRecoil"],
              "marked": {"energyCharge": ["handsFull"], …}},
    "chest_core": {"fits": true, "clips": ["energyChest"], "marked": {}},
    …}}
```

`fits` at the top is true only when every origin fits; each origin lists
its clips and, under `marked`, the ones that do not fit with why. A game
with a sword-carrying hero reads this and offers the chest and mouth
attacks (which still fit), or puts the gear away first. It is a marker,
not a lock ("Fit markers").

Tests: `packages/vfx_kit/test/energy_test.dart` (the files),
`apps/character_creator/test/energy_moves_test.dart` (the clips, origins
and fit read back from the .glb),
`apps/character_creator/test/game_pack_test.dart` (a pack with a
character: the clips and the pieces both there, read back) and
`apps/character_creator/test/effects_page_test.dart` (the Effects
screen's files read back). Sheets:
`apps/character_creator/tool/energy_sheet_test.dart`.

## Fonts: `<id>.ttf` + `<id>.png` + `<id>.fnt` + `<id>.bmfont.json`, `fonts.json`

Our own eight pixel fonts (`packages/font_kit`; ids `dialog`, `small`,
`arcade`, `terminal`, `blackletter`, `handwriting`, `comic`, `runes`),
as files a game loads: Start menu → Fonts (one font or all, into
`Documents/Character Creator/Fonts`; Android `Asset Locker/Fonts`), or
the Game pack's "Our fonts" (`fonts/` in the pack). The files are
font_kit's own exports (`exportTtf`, `exportBmFont`), unchanged
(`lib/src/fonts/font_export.dart`). All eight: about 1 MB.

| File | What |
|---|---|
| `<id>.ttf` | a TrueType font. One font dot is 128 font units and the em is the font's cell height, so at a size of N × `cellHeight` pixels every dot is exactly N pixels: use whole multiples and turn smoothing (anti-aliasing) off for crisp pixels |
| `<id>.png` | the glyph sheet: every character, white on clear, 256 dots wide, 1 dot between glyphs. Draw with nearest-neighbour filtering; tint by multiplying |
| `<id>.fnt` | the sheet's metrics in BMFont's text layout (`info`, `common`, `page`, `char`, `kerning` lines), which most engines load as a bitmap font as it is |
| `<id>.bmfont.json` | the same metrics in BMFont's JSON layout: `info` (`face`, `size`: the cell height), `common` (`lineHeight`, `base`: dots from a line's top to its baseline, `scaleW`, `scaleH`), `pages` (the PNG), `chars` (each: `id` the code point, `char`, `x`, `y`, `width`, `height` on the sheet, `xoffset`, `yoffset` from the pen and the line's top, `xadvance`), `kernings` (`first`, `second`, `amount`) |
| `fonts.json` | the list: `kind` (`fonts`), `version` (1), `filter` (`nearest`), `fonts`: each `id`, `name`, `family` (the name inside the .ttf), `kana` (whether it has hiragana and katakana), `cellHeight`, `lineHeight`, `base`, `glyphs` (how many characters), and its files `ttf`, `sheet` (also `width`, `height`), `fnt`, `bmfontJson` (each `{file, bytes}`) |

Drawing a line from the sheet: start the pen at the line's left; for each
character find its `chars` entry, draw the sheet's box (`x`, `y`,
`width`, `height`) at pen + (`xoffset`, `yoffset`), move the pen right by
`xadvance` (plus a `kernings` amount for this pair, if any); a new line
is `lineHeight` further down. Scale by whole numbers only. `runes` is a
made-up alphabet with no upper and lower case: the Latin letters' and
digits' code points draw as runes, so plain text set in it reads as
runes.

Checked by `apps/character_creator/test/font_export_test.dart`: every
font read back from `fonts.json` alone (the .ttf parses with whole
checksums and maps every character; every `chars` box lies in the sheet
and holds exactly the font's dots; the `.fnt` has the same glyphs), the
Fonts page driven with a controller, and the fonts in a game pack. Every
font picked by itself on the page: `every_option_fonts_test.dart`.

## Game UI: `<name>.png` + `<name>.ui.json` + `<name>.pixelforge.json`

Game interface pieces made in code by `packages/game_ui_kit` (Start menu →
Game UI): arrows, pointing hands, selection marks, buttons, generic
controller prompts and key caps, digit sets and pop-up words, menu and
status icons, 9-slice windows, bars, loading animations and the racing
HUD in ten styles (below, "Racing HUD: ten styles"). Themed pieces
come in six themes (`ps1`, `clean`, `parchment`, `neon`, `candy`, `iron`)
and are named `<id>_<theme>`; the others (prompts, numbers, icons, bar
fills, the plain hands, `press_blink`) are named `<id>`.

`<name>.png` holds every frame side by side in one row, straight alpha,
drawn for nearest-neighbour scaling. `<name>.pixelforge.json` is the same
piece as a Pixel Forge sprite (one frame each); `ui_<theme>.palette.json`
is a theme's palette. The sidecar:

| field | what |
|---|---|
| `format` | `"ui-piece/1"` |
| `kind` | `still`, `variants` (frames are states, directions or colours), `animation`, `glyphs` (one frame per character), `nineSlice` |
| `name`, `id`, `group`, `theme` | file name, name without the theme, page group, theme id (null: own colours) |
| `image` | the PNG |
| `frameWidth`, `frameHeight`, `frameCount`, `columns`, `rows` | every frame the same size; `rows` is 1 |
| `frameNames` | variants and states: e.g. `right, down, left, up`; `normal, hover, pressed, disabled`; `off, on`; d-pad `neutral, up, right, down, left, up_down, left_right` |
| `glyphs`, `glyphWidths` | glyph sets: the character of each frame and how many dots of it are ink from the left (advance by width + 1) |
| `frameDurationsMs`, `loop` | animations (a one-shot holds its last frame) |
| `pivotPx`, `pivot` | the dot that sits on the spot it marks (a fingertip, an arrow's tip), in dots and as 0..1 of the frame |
| `slice` | 9-slice: `left`, `top`, `right`, `bottom` dots that stay as drawn; the middle stretches (`center: "stretch"`) |
| `filter`, `premultipliedAlpha` | `"nearest"` (`"linear"` for the racing HUD's smooth pieces), `false` |
| `palette`, `editable`, `about` | the theme palette file, the Pixel Forge file (not there for smooth pieces), one line saying what it is |
| `hud` | racing HUD pieces only: what a game needs to fill and move it (below) |

In a game pack (the Game pack's "Game UI" tick boxes): the menu and
battle pieces of each theme ticked (with any theme, the pieces that have
their own colours once) and the racing HUD of each style ticked (the
Retro Pixel style in all its themes), or only the touch controls of each
style ticked under "Touch controls", go in the pack's `ui/` folder, the
same files as above, with the theme palettes, `racing_hud.json` (with any
racing HUD piece) and a list file **`ui.json`**:

| Key | Value |
|-----|-------|
| `kind`, `version` | `game_ui`, 1 |
| `themes` | the themes whose pieces are there (`ps1`, `clean`, `parchment`, `neon`, `candy`, `iron`) |
| `racingStyles` | the racing HUD styles there (`sim`, `dash`, `neon`, `glass`, `minimal`, `arcade`, `retro`, `tv`, `sport`, `lcd`) |
| `touchStyles` | the styles whose touch controls are there (every one of `racingStyles`, and those ticked for their touch controls alone) |
| `racingHud` | (with any racing HUD piece) `racing_hud.json` |
| `pieces` | every piece: `name` (its files' name), `id` (without the theme), `group`, `theme` (null: own colours), `kind` (as its sidecar's), `image` (the PNG), `sidecar` (the `.ui.json`), `editable` (the `.pixelforge.json`, pixel art only) |

A game reads `ui/ui.json`, picks pieces by `id` and `theme`, and loads
each `image` with its `sidecar`. Sizes: a theme about 130 KB, the pieces
with their own colours about 500 KB once, a smooth racing HUD style 0.6 to 2.3 MB,
Retro Pixel (seven themes) 30 MB (all ten: 43 MB, which is why they are
ticked one by one), a style's touch controls alone 0.5 to 1.8 MB (Retro
Pixel 7 MB). Checked by
`packages/game_ui_kit/test/game_ui_kit_test.dart` (every theme and style
together is the whole kit; the files are the ones the Game UI page
writes) and `apps/character_creator/test/pack_ui_test.dart` (a theme and
a style packed and read back from `pack.json`: every picture the size its
description says). Every piece in every theme and style, exported from
the page and read back dot for dot: `every_option_game_ui_test.dart`.

Fitting pieces together: a bar fill (`bar_fill`, frames `hp`, `hp_low`,
`mp`, `time`, `exp`) goes 2 dots inside a `bar_frame`, 4 dots high,
stretched across. A `dialog_tail`'s top row lies over a window's bottom
edge. `burst` / `burst_red` go behind a number, centred.

Battle pieces (group `Battle`, the same in every theme): `trouble_lamps`
has two frames a lamp, `<what>_off` and `<what>_on`, for `burn`, `acid`,
`poison`, `stun`, `down`; show the row and swap a lamp's frame when the
trouble starts. `weapon_slot` (40 x 14) has frames `empty`, `loaded`,
`picked`, `broken`; a game draws the weapon's own picture in the socket
(9 x 7 dots at 3, 4) and the shells left in the window (21 x 7 dots at
16, 4; `digits_hud` fits, right-aligned). `ride_tag` has frames
`on_foot` and `driving`. `turn_faces` (frames `person`, `beast`,
`machine`, `vehicle`, `boss`) fit a turn-order slot. `kind_*` (group
`Item kinds`) are 16 x 16 like the command icons.
Five pictures here have a twin drawn another way for the shop and mail
screens below, and end in `_2`: `icon_mail_2` (with `icon_mail_new`),
`icon_money_2`, `status_acid_2`, `status_paralysis_2`,
`status_confusion_2`. A game picks either.
`item_slot` (20 x 20; frames `empty`, `picked`, `cooling`, `locked`)
takes a 16 x 16 icon at 2, 2. `party_panel` (64 x 24; frames `idle`,
`turn`, `down`) takes a face 20 x 20 at 2, 2 and three bars 36 x 3 at
25, 5 / 12 / 18 (`bar_fill` stretched to the width that is left).

Target pieces (group `Targets`): `target_bar`, `ground_ring` and
`range_circle` each have frames `foe`, `friend`, `other`, `picked`.
`target_bar` hangs over a fighter by its `pivotPx` (the arrow's tip);
fill its track 12 x 2 at 2, 1. `ground_ring` and `range_circle` are
drawn flat as seen from a raised camera: lay one under a fighter's
feet, behind the fighter; `range_circle` is see-through and may be
scaled. `lock_brackets` is a one-shot animation (4 frames): play it
over the target and hold the last frame while locked.

Map pieces (group `Maps`): `map_tiles` are 8 x 8, laid edge to edge on
a grid (frames `room`, `room_here`, `room_unseen`, `hall_across`,
`hall_up`, `door`, `door_locked`, `stairs_up`, `stairs_down`, `chest`,
`exit`). `map_markers` are 9 x 9 (frames `you`, `friend`, `foe`,
`boss`, `goal`, `shop`, `save`, `rest`); `you` points up: turn it to
the way the player faces. `radar` (48 x 48) has the player at its
middle facing its notch. `compass` has a frame for each of eight
directions, named for where north is on the screen (`north`: north is
up). `time_badge` has frames `morning`, `day`, `evening`, `night`: the
game picks by its own clock. `floor_badge` (20 x 20; frames `plain`,
`up`, `down`) has a window for a floor's number, 12 x 10 at 4, 3.
`ride_bubble` (24 x 22; frames `tank`, `car`, `animal`, `blank`) hangs
over a parked ride or a waiting helper, its tail ending at its pivot
(11, 21); the blank one takes a game's own picture, 20 x 13 at 2, 2.

Talking and counting pieces (`talk_pieces.dart`; checked with the
others by `packages/game_ui_kit/test/battle_pieces_test.dart`, which
also checks every window below is one flat colour). All are blank: a
game draws its words and digits into the windows given, in dots from
the piece's top left.

| Piece | Size | Frames | Windows |
|-------|------|--------|---------|
| `name_tag` | 48 x 13 | `point_right`, `point_left` | name 38 x 9 at 3, 2 (at 7, 2 on `point_left`) |
| `choice_box` | 56 x 30 | `none`, `first`, `second` | rows 50 x 9 at 3, 4 and 3, 17 |
| `place_plate` | 96 x 16 | one | name 84 x 7 at 6, 5 |
| `enemy_tag` | 56 x 12 | `track`, `full`, `half`, `low` | name 52 x 5 at 2, 2; bar 52 x 2 at 2, 9 (fill it on `track`) |
| `command_row` | 64 x 14 | `idle`, `picked`, `off` | button glyph 10 x 10 at 2, 2; name 46 x 8 at 16, 3 |
| `timing_gauge` | 64 x 10 | one | track from 2 to 61; good 18 to 45, best 28 to 35 |
| `timing_marker` | 5 x 12 | one | pivot 2, 11: put it on the track's top edge |
| `hit_plate` | 44 x 24 | `cool`, `hot` | digits 22 x 10 at 11, 7 |
| `order_tag` | 22 x 9 | `now`, `next`, `later`, `foe` | number 18 x 5 at 2, 2 |
| `money_plate` | 56 x 14 | one | coin (`icon_money_2`) at 0, 0; digits 38 x 8 at 15, 3 |
| `pause_badge` | 16 x 16 | `paused`, `playing` | none |
| `face_badge` | 28 x 28 | `idle`, `lead`, `hurt` | face 16 x 16 at 6, 6 (`party_pieces.dart`) |
| `party_head` | 14 x 14 | `ok`, `turn`, `hurt`, `down` | head 10 x 10 at 2, 2 |

Where the timing marker stops, which zone counts and what a chain is
worth are the game's rules: the gauge only gives the zones' places.

### Racing HUD: ten styles (`racing_hud.json`)

The racing HUD (group `Racing HUD`, `packages/game_ui_kit`
`racing_styles.dart`, `hud_smooth.dart`, `hud_style_*.dart`,
`racing_hud.dart`; master list 10m) comes in ten **styles**. A style is a
whole look (its lettering, line weight, plates or none, glow, glass,
dials or bars), not a colour theme, so two games made with different
styles look like different games. Every style gives the same 64 **kinds**
of piece with the same kind of game data, so a game takes one style, or
mixes pieces of several on one screen.

| style `id` | name | drawn for | files |
|---|---|---|---|
| `sim` | Clean Sim | 720 lines | `sim_<kind>.png` |
| `dash` | Car Dash | 720 | `dash_<kind>.png` |
| `neon` | Neon Night | 720 | `neon_<kind>.png` |
| `glass` | Glass | 720 | `glass_<kind>.png` |
| `minimal` | Minimal | 720 | `minimal_<kind>.png` |
| `arcade` | Mobile Arcade | 720 | `arcade_<kind>.png` |
| `retro` | Retro Pixel | 240 | `race_<piece>_<theme>.png` in 7 themes (the kit's six and `street`, Street Sticker), or `<piece>.png` for its pieces in their own colours (digits, pop-ups) |
| `tv` | TV Broadcast | 720 | `tv_<kind>.png` |
| `sport` | Angular Sport | 720 | `sport_<kind>.png` |
| `lcd` | Trip Computer | 720 | `lcd_<kind>.png` |

**Smooth and pixel pieces.** The nine smooth styles are drawn with soft
edges in their own colours (`theme: null`) for a 720-line screen. Each
piece is `<name>.png` + `<name>.ui.json` only: no Pixel Forge sprite and
no `editable` key; the sidecar's `filter` is `"linear"` and its `hud`
has `designHeight: 720`. Retro Pixel is pixel art for a 240-line screen
(`filter: "nearest"`, a `.pixelforge.json`, a theme palette), drawn to be
blown up whole dots at a time.

**`racing_hud.json`** is written beside any racing HUD piece (once per
folder per run) and is the file a game reads first
(`racingHudIndex()`):

| key | what |
|---|---|
| `format` | `"racing-hud/2"` |
| `kinds` | the 64 kinds, each with one line saying what it tells the player: `digits_big`, `digits`, `text`, `speedo`, `tacho`, `speed_digital`, `gear`, `rev_lights`, `position`, `ordinal`, `leaderboard_row`, `lap`, `time`, `lap_row`, `sector`, `stat`, `progress`, `boost`, `fuel`, `temp`, `damage`, `map_flat`, `map_tilted`, `map_outline`, `map_line`, `map_player`, `map_rival`, `map_checkpoint`, `countdown`, `start_lights`, `wrong_way`, `final_lap`, `finish`, `popup_money`, `popup_rep`, `objective`, and the 28 `touch_*` (Touch controls, below) |
| `themes` | Retro Pixel's themes: `id`, `name` |
| `placing` | how layouts are read: `anchor`, `units`, `mixing`, `perPiece`, `touch` (below) |
| `styles` | one entry a style: `id`, `name`, `about`, `designHeight` (720, or 240 for `retro`), `themes` (`["own"]` for the smooth ones), `file` (how its file names are made), `pieces`, `layout` |
| `styles[].pieces` | for every kind: `id` (the piece's id; add `_<theme>` for a themed retro piece), `also` (more pieces that go with it: the needle of a dial, the other countdown numbers, the boost meter's burn/ready/pip), `note` (what a game must know, e.g. Retro Pixel's `text` is digits and signs only: words come from font_kit's pixel fonts) |
| `styles[].layout` | where the style means its pieces to sit (below) |

**Layouts.** Each line of a style's `layout` places one piece:

| key | what |
|---|---|
| `kind`, `id` | which kind, which piece |
| `anchor` | the piece's own point put on the screen's same point: `topLeft`, `top`, `topRight`, `left`, `centre`, `right`, `bottomLeft`, `bottom`, `bottomRight` |
| `offset` | `[dx, dy]` from there, in dots of the style's `designHeight` |
| `scale` | size, 1.0 as drawn |
| `opacity` | 0 (gone) to 1 |
| `show` | shown or hidden |
| `frame` | which frame (variant) to show, when it matters (e.g. `time`, `kmh`, `round`) |
| `rows` | how many rows of a list piece (`leaderboard_row`) to stack |
| `withTouch` | (pieces a thumb would cover, or that would then cover the car) the `anchor`, `offset` and `scale` to use instead while the touch controls are shown |
| `withTouchNarrow` | the same for a narrow screen (a handheld, a tablet), on every line, the controls too |
| `touch` | (touch controls only) `set`, `thumb`, `spare` (below); these lines have `show: false` |

A game may change `offset`, `scale`, `opacity` and `show` of every line
and leave any piece out: the layouts are a starting point, not a rule.
On a screen of another height multiply offsets and sizes by screen
height / `designHeight` (whole numbers for Retro Pixel).

**Mixing styles.** A piece of another style goes on the same way: look up
its style's `designHeight` for its scale, and its own `.ui.json` for how
to fill it. Every kind means the same thing in every style, so a game can
take, say, Car Dash's `dash_speedo` and Neon Night's `neon_map_tilted`
for one screen. (A game should match lettering on purpose: each style's
numbers are written with that style's own glyph sets, which a slot names
in `font`.)

**Filling a piece: `hud`.** Every racing HUD sidecar has `hud.style`, and
on smooth pieces `hud.kind`, `hud.designHeight` and a `use` line in plain
words. Slots (`slots`) are `[x, y, width, height]` in dots of the frame,
with `font` (the glyph set to write with: `<style>_digits_big`,
`<style>_digits`, `<style>_text`), `align`, `example` (the widest text it
must hold) and `colour`; `slotColours` gives other colours for other
frames (e.g. a best time). Glyph sets give `origin`, `advances`,
`spaceAdvance` and `colour`: put a glyph's frame with its origin on the
pen, move right by its advance; digits share one advance so a number
does not jiggle; the frames are white, tint them. Angles are degrees,
clockwise on the screen, 0 pointing right.

**Gauges are a face plus a lit layer or a needle**, never one picture a
value. `speedo`, `tacho` (and the bars: `boost`, `fuel`, `temp`,
`damage`, `progress`, `rev_lights`, `map_line`) say how in `hud.form`:

| `form` | frames | how a game draws it |
|---|---|---|
| `dial` | the face (one a unit: `kmh`, `mph`, `plain`; `rpm`) | draw the face, then the style's needle (`hud.needle`, e.g. `dash_needle`, pointing right, `pointsAt: 0`) with its middle on `pivot`, turned to `zeroAngle + sweep * value / max` |
| `arc` | the face, then `<unit>_lit` the same size | draw the face, then only the part of the `_lit` frame between `zeroAngle` and `zeroAngle + sweep * value / max`, seen from `centre` (`steps`, when given: how many segments it lights in) |
| `bar` | the face (or `track`), then the lit frames | draw the face, then only the part of the lit frame inside `fill.rect` up to the value, growing `fill.grow`; snapped to `fill.cells` when given |

`scales` gives `min` and `max` for each unit (`kmh` 0 to 180, `mph` 0 to
120, `plain` 0 to 1, `rpm` 0 to 8000); `exampleValue` is the value the
review pictures show. Which form a style uses: Car Dash `dial`; Neon
Night, Glass, Minimal, Mobile Arcade and Angular Sport `arc`; Clean Sim,
TV Broadcast and Trip Computer `bar`. Retro Pixel's dials
(`race_speedo_dial`, `race_tacho_dial`) take `race_needle` (turned about
its `pivot`) or `race_needle_steps` (the needle drawn every 5 degrees,
frame names are the angles, for engines that don't turn sprites).

Maps (`map_flat`, `map_tilted`, `map_outline`) are two frames, `back`
and `ring`: a game draws the back, its roads and the markers inside
`mapArea` (`shape`, `centre`, `radii`), then the ring. They name their
marker pieces (`markers`: `<style>_map_player`, `_map_rival`,
`_map_checkpoint`), how to draw the course line (`outline`: width,
colour, casing), `view` (`top`, `tilted`, `outline`), and for the tilted
map `tiltDegrees` and `turnsWithCar`. `map_line` is a bar: the lit frame
up to the player, then each marker at its share of the race.

**Touch controls.** For a game on a phone, drawn in every style to match
it and see-through, as they lie over the picture. Sizes are points of a
phone screen held sideways, 390 high:

| kind | size | frames | what |
|---|---|---|---|
| `touch_steer` | 236 x 104 | `normal`, `left`, `right` | steering pad, an arrow each way |
| `touch_steer_knob` | 56 | `normal`, `held` | the knob that slides on it |
| `touch_gas` | 112 | `normal`, `pressed` | go |
| `touch_brake` | 88 | `normal`, `pressed` | stop, then back up |
| `touch_drift` | 88 | `normal`, `pressed` | drift |
| `touch_boost` | 88 | `empty`, `ready`, `pressed` | nitro |
| `touch_reset` | 48 | `normal`, `hover`, `pressed` | back on the road |
| `touch_change_car` | 48 | `normal`, `hover`, `pressed` | change car |
| `touch_pause` | 44 | `normal`, `pressed` | pause |
| `touch_stick`, `touch_stick_knob` | 132, 60 | `normal`, `held` | thumb stick: base and knob |
| `touch_jump`, `touch_attack` | 88 | `normal`, `pressed` | |
| `touch_use`, `touch_talk` | 64 | `normal`, `pressed` | |
| `touch_cast`, `touch_shoot` | 88 | `normal`, `pressed` | a spell (held to charge, or a tap); a gun |
| `touch_aim`, `touch_reload` | 64 | `normal`, `pressed` | |
| `touch_throw`, `touch_guard`, `touch_dodge` | 64 | `normal`, `pressed` | throw; block; dodge or roll |
| `touch_item`, `touch_swap`, `touch_crouch` | 64 | `normal`, `pressed` | use an item; the next weapon, spell or character; crouch or slide (left thumb) |
| `touch_map` | 48 | `normal`, `pressed` | the map |
| `touch_button_big`, `touch_button_small` | 88, 64 | `normal`, `pressed` | blank, for a game's own picture |

The smooth styles draw them at three dots a point, so their sidecar's
`hud.designHeight` is 1170 (390 x 3) and their layout `scale` about 0.6;
Retro Pixel's are for its 240 lines like the rest of it. `hud.use` says
in words how a piece is used, and `hud.touch` has:

| key | what |
|---|---|
| `set` | `racing`, `action` (a game on foot) or `any` |
| `thumb` | `left`, `right`, or `none` (pause, back on the road) |
| `points`, `screenPointsHigh` | its size on a phone, and the 390 those are for |
| `rect` | where the control itself is in the frame (glow and shadow go past it) |
| `press` | where a touch counts, dots of the frame: `centre` and `radius`; on the steering pad the `left` and `right` halves as boxes |
| `knob`, `travel` | (pad and stick) the knob's kind, and where its middle may go: a line `from`, `to` on the pad, a `radius` round the `centre` on the stick |
| `fill` | (boost) how to show it filling: over `empty`, the part of the `to` frame inside `rect`, growing `grow` |

In a style's `layout` they are the lines with `touch`, all `show: false`.
On a touch screen a game shows those whose `touch.set` is its own
(`racing` or `action`) or `any`, leaves the `spare` ones (the blank
buttons, change car, and those only some games have: cast, shoot, aim,
reload, throw, guard, dodge, item, swap, crouch, map) until it needs
them, and puts every other line
that has `withTouch` there. Those places are for a screen 390 points high
and at least 844 wide (a phone held sideways). On a narrower one, down to
450 (a Retroid is 450 x 390, a tablet about 520), use `withTouchNarrow`
of every line instead: the controls are 0.8 of their size and the pieces
a little smaller, Retro Pixel at 2/3 (three pixels a dot on 1080 lines).
In both nothing of the style lies under a thumb or over a car seen from
behind (the middle 190 points, 190 to 342 down). `hover` is for a mouse
or a menu's cursor; a touch screen never needs it. Every
button has a place clear of every other; a game with only a few of them
puts them in the places nearest the thumb (cast where jump is, if nobody
jumps). For a
left-handed player swap Left and Right in `anchor` and turn the sign of
the first `offset`. Checked by
`packages/game_ui_kit/test/touch_controls_test.dart` (every style, every
control and state, sizes, see-through, and no overlaps, from the files).

**Times.** The `time` piece's frames: `time`, `best`, `lap` (this lap),
`last` (the last lap), and in the smooth styles `gap` and `sector`.

Checked by `packages/game_ui_kit/test/racing_styles_test.dart` (the
whole kit exported, then every style's pieces, slots, glyph sets, gauges
and layouts read back from the files) and, from the creator's Game UI
page, `apps/character_creator/test/game_ui_page_test.dart` (every style
reachable; a smooth style exported and its PNGs, sidecars and
`racing_hud.json` read back).

### Item kinds and screens (wanted poster, vehicle panel, mail)

Two groups at the end of the Game UI page, exported the same way.

**More command icons** (group Icons, 16 x 16, own colours):
`icon_talk`, `icon_look`, `icon_use`, `icon_get_in`, `icon_get_out`,
`icon_about` (information, about this game), `icon_saved` (a folder: my
saved things), beside the older `icon_attack`, `icon_items`, `icon_defend`, `icon_run`,
`icon_equip`, `icon_save`. `icon_mail` is two frames: `closed`, `open`.

**Start and Select** (group Prompts, 23 x 13, frames `up`, `pressed`):
`start_button` (a triangle) and `select_button` (two squares), told apart
without words; `pill` is the plain one.

**Item kinds** (group Item kinds, 16 x 16, own colours), one per kind of
thing in a bag or shop list: `item_medicine`, `item_food`, `item_drink`,
`item_ammo`, `item_gun`, `item_blade`, `item_armour`, `item_hat`,
`item_accessory`, `item_key`, `item_tool`, `item_part`, `item_fuel`,
`item_scrap`, `item_bomb`, `item_book`, `item_toast` (a buttered slice),
`item_life` (a heart), `item_speed` (a running shoe).

**Screens** (group Screens). Pieces that leave room for the game's own
picture and words say where in `areas`: `{name: [x, y, width, height]}`,
in dots of the frame, top left first.

| piece | what | `areas` |
|---|---|---|
| `wanted_poster` | 64 x 92, three frames (`aged`, `pale`, `red` paper): headline band, picture window, name line, reward plate. The window is see-through: draw the picture first, the poster over it, or draw the picture into the area. | `header` (the game's word, e.g. WANTED), `picture`, `name`, `reward` |
| `vehicle_panel_<theme>` | 126 x 82: a name line and six rows (armour, main gun, sub gun, special, engine, load), each with its icon drawn in, a slot for a number or a bar, and a spot for a state lamp | `name`; `armour`, `main_gun`, `sub_gun`, `special`, `engine`, `load` (the slots); `<row>_lamp` (6 x 6 spots) |
| `vehicle_state` | 6 x 6 lamp, four frames: `ok`, `damaged`, `broken`, `none` (nothing fitted); fits a `<row>_lamp` spot | |
| `vehicle_armour`, `vehicle_main_gun`, `vehicle_sub_gun`, `vehicle_special`, `vehicle_engine`, `vehicle_load` | the six row icons on their own (12 x 12), for a game's own layout | |
| `mail_window_<theme>` | 9-slice window with a header strip and an envelope in it: sender or subject goes on the strip to the right of the envelope (inside the fixed top edge, `slice.top`), the message in the stretched middle | |
| `badge_new_<theme>` | 20 x 13, three frames: `dot`, `burst` (a sparkle), `word` (a plate reading NEW); `pivot` is its middle: pin it on a corner of an icon, slot or window | |

Which part a row shows, what its number means and when a lamp changes
are the game's; the panel only gives the places. A game that wants
other words on the badge uses `dot` or `burst`.

Checked by `packages/game_ui_kit/test/screens_test.dart` (every piece
there, the poster's window clear, areas inside the frame and not
overlapping, the mail window stretched, and `areas`, frame names and
`slice` read back from the exported files); the creator's
`test/game_ui_page_test.dart` reaches every piece of both groups by
controller. Sheets: `dart run tool/screen_sheets.dart <folder>` in
`packages/game_ui_kit`.

### More screens: shop, equipment, saves, map markers, battle changes

Made and exported the same way (`packages/game_ui_kit/lib/src/screens2.dart`).

**Status** (12 x 12, own colours): `status_paralysis`,
`status_confusion`, `status_acid`, `status_part_broken`,
`status_out_of_shells`. **Icons** (16 x 16): `icon_buy`, `icon_sell`,
`icon_money`.

**Screens** group:

| piece | what | `areas` |
|---|---|---|
| `money_counter_<theme>` | 60 x 16 field with a coin drawn in | `amount` (right-align the number in it) |
| `shop_row_<theme>` | 9-slice row, 112 x 22 as drawn, three frames: `normal`, `selected`, `disabled` (e.g. cannot afford). Stretch it sideways: the icon slot is in the fixed left end (`slice.left`), the price field with its coin in the fixed right end (`slice.right`) | `icon` (16 x 16), `name`, `price`, given for the size as drawn: when the row is wider by n dots, `name` is n wider and `price` is n further right |
| `shop_tab_<theme>` | 9-slice tab, two frames: `off`, `on`; the game writes Buy, Sell or anything else on it | |
| `equip_slot_<theme>` | 22 x 22, four frames: `empty`, `filled`, `selected`, `locked` | `item` (16 x 16: an item-kind icon or the game's own) |
| `equip_ghost` | 12 x 12 grey signs for an empty slot, six frames: `weapon`, `head`, `body`, `hands`, `feet`, `accessory` (centre one in the slot's `item` area) | |
| `place_banner_<theme>` | 9-slice banner with swallow-tail ends: stretch it sideways, the place's name between the two studs | |
| `save_slot_<theme>` | 9-slice slot, 104 x 40 as drawn, three frames: `empty`, `filled`, `selected`; the picture field is in the fixed left end | `picture` (24 x 24), `title`, `place`, `time`: the three lines grow with the slot's width |
| `transition_iris`, `transition_slash`, `transition_blinds`, `transition_squares` | screen changes into battle: animations of 8 frames (50 ms each, `loop` false), 48 x 27 (16:9) in one dark colour on clear. Stretch each frame over the whole screen with nearest-neighbour scaling; the last frame covers everything. Play it backwards to open the battle | |
| `transition_out_tear` | the screen change out of battle: the dark tears down the middle along a jagged line and the halves pull apart. Same size, frames, timing and colour as the four above, the other way round: the first frame covers everything, the last leaves only scraps at the two sides. Put the next scene under it before it starts, and take it away when it ends | |
| `transition_iris_white`, `transition_slash_white`, `transition_blinds_white`, `transition_squares_white`, `transition_out_tear_white` | the same five in plain white: a white flash of a change as it is, or tint it any colour (multiply; the dark ones stay dark under a tint) | |

`money_counter` and `place_banner` are this set's own variety: any
other money counter or place-name plate in the kit is a different
drawing under its own name. Use whichever suits the game.

**Map markers** group (13 x 13 discs, own colours, each kind its own
colour and sign): `marker_shop_items`, `marker_shop_weapons`,
`marker_shop_armour`, `marker_shop_parts`, `marker_inn`, `marker_bar`,
`marker_medic`, `marker_fuel`, `marker_save`, `marker_exit`,
`marker_wanted`. Which place gets which marker is the game's.

Checked by `packages/game_ui_kit/test/screens2_test.dart` (every piece
there, markers and states told apart, each screen change covering more
every frame and ending covered, the 9-slice pieces stretched with their
ends kept, areas inside and in the fixed ends, and areas, frame names,
timing and `slice` read back from the exported files). The sheets come
from the same `tool/screen_sheets.dart`.
