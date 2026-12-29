# The export standard (every creator)

What every creator's 3D export has in common, so a game loads any of
them the same way. Written from the code as it is today (2026-12-16);
the "Source" column gives file:line. The full detail per file (every
extras key, clip list, room logic, items' game data) is in
`apps/character_creator/EXPORTS.md`; this file is the short, suite-wide
rule plus what is still open.

One of each kind of export (character, equipment, equip set pieces,
sword, shield, held prop, ride, room, item, vehicle, car), in the PS1 and Clean looks, is
held to this standard and read back by engine3d in
`apps/character_creator/test/export_standard_test.dart`.

Tests that hold the character side to it:
`packages/character_kit/test/export_contract_test.dart`,
`attach_points_test.dart`, `equipment_export_test.dart`,
`packages/ride_kit/test/glb_export_test.dart`; forward on rides and
vehicles: `packages/ride_kit/test/forward_test.dart`,
`packages/vehicle_kit/test/forward_test.dart`; cars (size, forward,
triangles, read back): `packages/car_kit/test/glb_export_test.dart`;
monsters (size, joints, clips, read back):
`packages/monster_kit/test/glb_export_test.dart`.

## 1. File format

| Rule | Value | Source |
|------|-------|--------|
| Model file | glTF 2.0 binary, `<name>.glb`, one buffer, PNGs inside | `packages/character_kit/lib/src/facet/gltf_export.dart:496` |
| Writers | each kit writes its own .glb (`character_kit`, `ride_kit`, `room_kit`, `item_kit`, `vehicle_kit`, `car_kit`); `engine3d` only reads glTF | `packages/engine3d/lib/src/gltf.dart:13` |
| Materials | unlit (`KHR_materials_unlit`), the light baked into `COLOR_0` (linear) | `gltf_export.dart:520,531` |
| See-through | `alphaMode: BLEND` (glass, clear plastic) | `packages/ride_kit/lib/src/glb_export.dart:240` |
| Design inside | file extras `design` = the whole design JSON, so the .glb alone loads back into the Creator (`glbDesign`) | `gltf_export.dart:529`, `apps/character_creator/lib/src/glb_files.dart:31` |
| File name | the design's name, cleaned to `A-Z a-z 0-9 space _ -` | `apps/character_creator/lib/src/exports.dart:39` |
| Where | `Documents/Character Creator` (with a controller; else the save dialog), and the Asset Locker | `exports.dart:18,32` |
| Sidecars | beside the .glb, replacing `.glb`: `.clips.json` (characters), `.vehicle.json`, `.item.json` | `packages/character_kit/lib/src/facet/glb_design.dart:38` |

## 2. Units, axes, origin

| Rule | Value | Source |
|------|-------|--------|
| Units | metres, real size, scale 1 (a can is 12 cm, a kart about 2 m) | `gltf_export.dart:504` |
| Up | +Y, always | `gltf_export.dart:505` |
| Handedness | glTF's: right-handed. Facing +Z, its left is +X and its right -X | `packages/character_kit/lib/src/facet/attach_points.dart:1` doc |
| Ground | the thing stands on y = 0 (soles, wheels, a snowboard's base (its fins reach below, into the snow), an item's base, a room's floor) | `packages/ride_kit/lib/src/skateboard/spec.dart:12`, `car_kit/lib/src/model.dart:160` |
| Origin x/z | characters: the vertical through x = z = 0 (the capsule's axis); rooms: centred on x = z = 0; cars: length centred on x = 0 | `gltf_export.dart:507`, `packages/room_kit/lib/src/build.dart:62`, `car_kit/lib/src/mounts.dart:8` |
| Forward | **+Z for every creator**, written in file extras `forward` (see the table below). Rides, vehicles and cars are built nose +X in their kits and turned a quarter turn about +Y on the way out (`turnNoseXToZ`: +X becomes +Z, +Z becomes -X); points, boxes, wheel axles and directions in the file turn with them. The in-app models are not turned | `packages/character_kit/lib/src/facet/export_size.dart:81` |

Forward by creator, as written today:

| Export | Faces | Extras key | Source |
|--------|-------|-----------|--------|
| Character | +Z | `forward: '+Z'` | `gltf_export.dart:506` |
| Equipment piece | +Z (character's axes) | `forward: '+Z'` | `packages/character_kit/lib/src/facet/equipment_glb_export.dart:436` |
| Equip set piece | +Z (the body's axes) | `forward: '+Z'` | `packages/character_kit/lib/src/facet/equip_set_export.dart` |
| Room | front +Z | `forward: '+Z'` | `packages/room_kit/lib/src/glb_export.dart:280` |
| Item (potion, key, coin, gem) | label / face +Z | `forward: '+Z'` | `packages/item_kit/lib/src/item_json.dart:49,63` |
| Weapon (sword, vape; a gun: its barrel along extras `gun.aim`) | blade +Z (the `grip_R` frame) | `forward: '+Z'` | `packages/character_kit/lib/src/facet/gear_glb_export.dart:184` |
| Shield | face +X (the `shield_L` frame) | `forward: '+X'` | `gear_glb_export.dart:184` |
| Ride (skateboard, snowboard...) | nose +Z, a rider stands across it facing -X; wheel axles along X (a snowboard has none; its `snowboard` extras: app EXPORTS.md "Snowboards") | `forward: '+Z'` | `ride_kit/lib/src/glb_export.dart:219` |
| Vehicle | nose +Z, right side -X; wheel axles along X | `forward: '+Z'` | `packages/vehicle_kit/lib/src/vehicle_json.dart:52` |
| Car (car_kit) | nose +Z, right side -X; wheel axles along X (built +X, right +Z: turned on the way out like vehicles) | `forward: '+Z'` | `packages/car_kit/lib/src/glb_export.dart` |
| Held prop (potion bottle) | +Z (the `grip_R` / `grip_L` frame, as a sword) | `forward: '+Z'` | `apps/character_creator/lib/src/held_props.dart` |

## Size (every export)

Every .glb states its real box in its file extras (and in the vehicle
and item sidecars), one way for all: `size: [x, y, z]` (width, height,
depth, metres) and `bounds: {min: [x, y, z], max: [x, y, z]}`, round
every triangle as the file places it, in the file's own axes. Characters
include hair and hats but not held weapons or props (those have their
own files; gear and props are in their attach node's frame, scaled by its
`gearScale`). Items: the item alone (no carton or opener). Written by
`ExportBox` (`packages/character_kit/lib/src/facet/export_size.dart`);
`readExportBounds` also reads the old flat list. Details:
`apps/character_creator/EXPORTS.md`, "Size". Cars: the car as the
creator shows it shut, door mirrors included.

Hidden nodes (the same way in every file): what is in a file but shown
only now and then (a car's engine bay, lit lamps and underglow; a
character's flattened car-seat hairs; a room object's looks it does not
show now) is hidden with
`KHR_node_visibility` (`visible: false`) and says `visible: false` in its
extras, for readers without the extension. It is left out of `size`,
`bounds`, `triangles` and `vertices`.

## 3. Skeleton (characters)

17 joints, Puppet Stage's names, so every Puppet Stage move plays on any
export. Bind pose: no joint rotations, translations only (inverse bind
matrices are pure translations). One skin `<name>_skin`, skeleton root
`hips`. Node 0 is the character (named after it); joints are nodes 1-17.

| Joint | Parent | Joint | Parent |
|-------|--------|-------|--------|
| `hips` | (root node) | `upperLegL` | `hips` |
| `spine` | `hips` | `lowerLegL` | `upperLegL` |
| `chest` | `spine` | `footL` | `lowerLegL` |
| `neck` | `chest` | `upperLegR` | `hips` |
| `head` | `neck` | `lowerLegR` | `upperLegR` |
| `upperArmL` | `chest` | `footR` | `lowerLegR` |
| `lowerArmL` | `upperArmL` | `upperArmR` | `chest` |
| `handL` | `lowerArmL` | `lowerArmR` | `upperArmR` |
| | | `handR` | `lowerArmR` |

Source: names `packages/character_kit/lib/src/facet/mesh.dart:7` =
`apps/puppet_stage/lib/src/cast.dart:211`; parents `gltf_export.dart:146`;
skin `gltf_export.dart:221`. `L` = the character's own left (+X at rest).
After the 17: the leg bends (`bend_*`), a shirt tail's `tailHinge` and
the cloth bones of long clothes (`cloth_*`), keyed in every clip (extras
`cloth`, `legBends`; app EXPORTS.md "Cloth bones and leg bends"), then
swaying bones (long hair), listed in extras `swayChains`. Extras `joints`
lists the 17.

Moving parts of what is worn (a propeller, a halo, antennae, dangling
earrings, loose locs) are not skin joints: each is an unskinned node
`mover_<name>` under its joint at its pivot, holding its mesh, with
extras `mover` (`spin`, `bob`, `spring`, `hang`), `axis`, `rate`, `phase`,
`length`; springs and hangs are one-joint chains in `swayChains` (app
EXPORTS.md "Moving parts"). Equipment .glbs carry the same nodes under
their pieces.

Hands: `mesh_body` has none; each hand shape (`open`, `fist`, `cup`,
`relaxed`, `flat`, `grip`, `pinch`, `grab`, `clasped`, `chop`, and the
optional `point`, `peace`, `fingerGun`, `thumbsUp`, `trigger`) is a
mesh of its own per side, `mesh_hand_<L|R>_<shape>`, skinned to the hand
and fore arm. The character's own show on skin 0; the rest are hidden
and on a second skin `<name>_hiddenHands` (the same joints, the hands'
and fore arms' swapped for scale-0 nodes at the wrist), so they never
show; a game switches a side by visibility and skin (extras `hands`;
app EXPORTS.md "Hands").

## 4. Animation clips (characters only)

| Rule | Value | Source |
|------|-------|--------|
| Rate | baked at 30 fps (extras `animationFps`), plus a key at the very end; linear | `gltf_export.dart:524` |
| Tracks | every joint's rotation, `hips` translation, fists as `handL`/`handR` scale, `shield_L` rotation, the leg bends' and cloth bones' rotation and translation (thinned) | `gltf_export.dart:766`, app EXPORTS.md "Animations" |
| Name | `<moveId>` or `<moveId>@<loadout>`; a game asks for `move@loadout`, falls back to `move`. Riding clips add the deck's stance class after `_` (`rideStand_s80`; app EXPORTS.md "Riding") | `apps/character_creator/lib/src/glb_moves.dart:168,524` |
| Gear shown | each clip's extras `gear`: `held` or `stowed` (the stage puts gear away for dances, bows, drinking, sitting, walk/run/idle); also `clipSet.gear` by move id | app EXPORTS.md "Gear held or stowed" |
| Loadouts | `unarmed`, `sword`, `dualSword`, `swordShield`, `vape`; the character's own variants always, every loadout's with the opt-in "All loadouts" (`clipSet.allLoadouts`) | app EXPORTS.md "Animations", "Loadouts" |
| Hands, gear | each clip's extras `hands` (`{L, R}`: the hand shape it is posed for) and `carry` (what gear on which attach node) | app EXPORTS.md "Hands", "Loadouts" |
| Moving parts | spin and bob keyed in every clip on their `mover_<name>` nodes (looping clips: a whole number of turns); springs and hangs unkeyed | app EXPORTS.md "Moving parts" |
| On the spot | clips stay in place; the game moves the root (`rootSpeed`, `rootOffset`, `rootTurnDegrees` in clip extras) | app EXPORTS.md "Root motion" |
| Clip data | each animation's extras, and again in file extras `clips` and the `.clips.json` sidecar (three.js drops animation extras) | `gltf_export.dart:527`, `glb_design.dart:38` |

The move list (battle and field) is in `apps/character_creator/EXPORTS.md`,
"The game set" (and "A fight, clip by clip": the clip for each thing a battle does).

## 5. Attach points

Empty nodes (no mesh), children of a joint, `extras: {attach: <name>}`,
so they follow every move. Only `grip_R`, `grip_L` and `shield_L` are
turned; the rest have the character's axes. Listed in file extras
`attachPoints`. Source: `attach_points.dart:39` (names), `:59` (joints),
`:80` (positions).

| Node | On joint | Where | For |
|------|----------|-------|-----|
| `grip_R` / `grip_L` | `handR` / `handL` | middle of the fist; +Z along the grip, leaning 20° (`swordSeat`, `weapons.dart:620`) | **hand grip**: weapons, held props |
| `back` | `chest` | between the shoulder blades, on the back | **back sheath**, backpacks |
| `hip_R` / `hip_L` | `hips` | sides of the hips, at hip-joint height | **hip**: holsters |
| `shield_L` | `lowerArmL` | strap half way down the left fore arm, outside; +X out of the arm | **shield arm** |
| `head_top` | `head` | top of the skull | hats, helmets |
| `face` | `head` | bridge of the nose, eye height | glasses, masks |
| `ear_L` / `ear_R` | `head` | ear lobes | earrings |
| `shoulder_L` / `shoulder_R` | `upperArmL` / `upperArmR` | top of the shoulder joint | shoulder pads |
| `forearm_L` / `forearm_R` | `lowerArmL` / `lowerArmR` | half way down the fore arm | bracelets, bracers |
| `hand_L` / `hand_R` | `handL` / `handR` | the wrist joint | rings, gloves |
| `waist` | `hips` | front of the hips, middle | bum bag, buckle |

Putting gear on: parent the gear's root to the node, scale by the node's
`extras.gearScale` (on `grip_R`, `grip_L`, `shield_L` only). Gear is made
for Juno; `gearScale` = hand width / 0.105 m, clamped 0.7-1.2
(`weaponScale`); a non-anime character's grips say the width of the block
hand as it is drawn / 0.105 m, not clamped (`ps2HeldScale`). Gear files carry their own hold node at their
origin: `grip` (weapons, props) or `strap` (shields)
(`gear_glb_export.dart:170,211`). Equipment pieces are named
`piece_<attach>` and sit in their attach node's frame
(`equipment_glb_export.dart:437`).

### Node names in the things' own files

The same job has the same node name in every file, an empty node (no
mesh) whose `extras.attach` says what goes there:

| Node | In | `extras.attach` | What |
|------|----|-----------------|------|
| `grip` | weapons, held props, items | `grip_R` (weapons; props: `grip_R` / `grip_L`), `hand` (items) | where a hand holds it. Weapons and props are in the `grip_R` frame at their origin: parent and go. An item's `grip` is a point on the upright item (`extras.radius`: how thick it is there), not turned to the hand's frame |
| `strap` | shields | `shield_L` | where its back lies on the fore arm (origin) |
| `seat_0`, `seat_1`... | rides with a seat, vehicles | `seat` | where a seated rider's hips go (vehicles: `extras.driver`) |
| `spout` | potions | `mouth` | where a mouth goes |
| `prop` | vehicles (boats) | `prop` | the propeller |

A gun also has `muzzle` (`role: muzzle`), `eject` (`role: eject`, if it
throws shells), `grip_second` (`attach: grip_L`, a long gun) and a node with
a mesh for each part that moves (`role: movingPart`); app EXPORTS.md "Gun".

Weapons also name theirs in file extras `holdNode`. Sources:
`gear_glb_export.dart`, `held_props.dart`, `item_kit/lib/src/glb_export.dart`,
`ride_kit/lib/src/glb_export.dart`, `vehicle_kit/lib/src/glb_export.dart`.

## 6. Textures

| Export | Page size (px) | Filter | Source |
|--------|----------------|--------|--------|
| Character body / face | 128 / 64 × the look's scale (PS1 1, 360/480 2, 720/1080/Clean 4) | nearest, linear for 1080 and Clean | `packages/character_kit/lib/src/facet/body.dart:14`, `character.dart:26`, `gltf_export.dart:561` |
| Character gear page | 64 × scale | as the body | `body.dart:38` |
| Character face pictures (swapped onto the face: moods, mood blink frames and mouths, part strengths; `extras.faces`, with `faces.timing` = blink and talk timings; which sets: `faces.sets`, the Creator's "Faces in .glb") | as the face | as the body | `packages/character_kit/lib/src/facet/face_sets.dart`, app EXPORTS.md "Faces" |
| Weapon / shield | 512, always | by look | `weapons.dart:418`, `gear_glb_export.dart` |
| Ride | 128 × scale | by look | `ride_kit/lib/src/skateboard/paint.dart:18`, `glb_export.dart:205` |
| Item | 256 × scale | by look | `item_kit/lib/src/paint.dart:36`, `glb_export.dart:247` |
| Vehicle | 256 × scale | by look | `vehicle_kit/lib/src/paint.dart:17`, `glb_export.dart:223` |
| Car body / interior | 256 / 128, every look | by look | `car_kit/lib/src/paint/page.dart:15`, `paint/cabin_page.dart:13`, `glb_export.dart` |
| Room floor/walls/ceiling | 32, repeating | by look | `room_kit/lib/src/finishes.dart:50`, `room_kit/lib/src/glb_export.dart` |

All PNG. "By look": nearest for the PS1, 360, 480 and 720 looks, linear
for 1080 and Clean, as the Creator's look setting is when the file is
written; the samplers say the same (`magFilter` 9728 nearest / 9729
linear; `minFilter` 9728 / 9987, equipment 9729). File extras, every
textured export:

| Key | Value |
|-----|-------|
| `look` | the look it was written in (`ps1` ... `clean`) |
| `textureFilter` | `nearest` or `linear`; keep nearest where it says so (the pixels are the look) |
| `textureSize` | one number, px: the side of the file's biggest page (characters: the body page; cars: the body page) |
| `textureSizes` | every picture in the file by its glTF image name, `[w, h]` px (`body`, `face_neutral`, `gear`; `car`, `cabin`, `bay`, `car lit`, `cabin lit`, `glow`; a room's `floor`, `walls`, `ceiling`...) |

Held props have no texture (a flat colour per part) and write none of these.

### The look's numbers: extras `render`

So a game can draw the pictures the creators show, items, cars, vehicles,
monsters and rooms write the engine's render numbers in the file extras
(`engine3d`'s `renderLookJson`, `lib/src/render_look.dart`; the other
exporters call it with their `textureFilter`):

| Key | Value |
|-----|-------|
| `preset` | `ps1` (low resolution + wobble) or `clean` |
| `lowResHeight` | the internal picture's height in pixels (PS1: 240), drawn up to the screen unfiltered; 0: the screen's own |
| `wobble`, `wobbleStepPixels` | vertices snap to whole pixels (step 1) of that internal picture |
| `fog` | `{enabled, color: '#RRGGBB', near, far}`: metres, linear between; the creators' starting values (a scene sets its own) |
| `drawDistance` | metres; nothing further is drawn |
| `textureFilter` | as above, per file |
| `mipmaps`, `antiAlias`, `perspectiveCorrectTextures` | off in the PS1 look (affine textures); on in Clean |
| `lighting` | `vertex` (per corner, as the PS1; the baked `COLOR_0` is it) or `pixel` |

Every number is the engine's `RenderOptions` default for that look;
checked by `packages/engine3d/test/render_look_test.dart` and the cars'
`car_glb_data_test.dart`. (Character, equipment and gear files
write `look` and `textureFilter` only so far; rides write `render` too.)

## 7. `kind` and Asset Locker kinds

Every .glb's file extras carry `kind`: the kind of design it came from,
the same word as the design's own `kind` and its Asset Locker kind
(`character`, `weapon`, `ride`, `room`, `item`, `vehicle`, `car`,
`monster`), or,
for those that have no design of their own, `equipment`, `prop` and
`equip_piece` (a garment of an equip set, whose list file `equip.json`
says `kind: equip_set`). What sort of that kind it is goes in its own key:
weapons `weaponKind` (`sword`, `shield`, `vape`, `brush`, `stick`, `gun`) and `type`; rides and
props `type`; items `family`; cars and vehicles `body`; monsters `type`.
(`extras.design.kind` says the same for files that carry a design.)
Source: each exporter's file extras.

Designs go to Presets (`AssetType.preset`, `.json`) with `extra.kind`;
models go to Models (`AssetType.model`, `.glb`), tagged.
Source: `packages/asset_locker/lib/src/locker.dart:11`.

| Design kind | Source | Model tags |
|-------------|--------|------------|
| `character` | `character_kit/lib/src/facet/design.dart:523` | `character` (+ `<id>.clips.json` beside it, `home.dart:746`) |
| `weapon` | `weapons.dart:153` | `weapon`, type (`exports.dart:147`) |
| `ride` | `ride_kit/lib/src/design.dart:88` | `ride`, type |
| `room` | `room_kit/lib/src/design.dart:669` (version 3; an Item Creator item placed in it carries its item design in its object's `item`, `room_kit/lib/src/room_items.dart`) | `room` |
| `item` | `item_kit/lib/src/design.dart:20` | `item`, family, main part |
| `vehicle` | `vehicle_kit/lib/src/design.dart:16` | `vehicle`, chassis, body |
| `car` | `car_kit/lib/src/design.dart:28` | `car`, body |
| `monster` | `monster_kit/lib/src/design.dart:17` | `monster`, type |

Sidecar kinds: `clips` (`glb_design.dart:60`), `item.game`
(`item_json.dart:92`), `vehicle.game` (`vehicle_json.dart:69`); held
props `prop` (`held_props.dart:294`).

## Lighting (every creator)

One lighting set for every game and video: `lighting.json` and
`shadow_blots.png`, the same files whichever creator or pack wrote them
(`packages/lighting_kit`; every game pack has them in `lighting/`,
listed in `pack.json` under `lighting`). A look holds no place and no
thing: it lights whatever is put in it (a room, an outdoor area, a
character, a car). All of them ship; the game picks, switches and blends.
Read back in `packages/lighting_kit/test/lighting_kit_test.dart` and
`apps/character_creator/test/game_pack_test.dart`.

`lighting.json` (`kind: lighting_set`, `version: 1`) holds `looks`
(33: times, weathers, moods), `shots` (9: set-ups for a
picture or a cut scene), `fixtures` (18: lights that flicker, flash
and sweep, to stand anywhere) and `shadow`.

**Directions.** Every direction is where the light comes FROM: `turn`,
degrees round from -z, clockwise seen from above (90: from +x; 180: from
+z, the front, where a camera looking at a thing's face stands), and
`height`, degrees over the horizon (below 0: from under). Far lights
also write `direction`: the unit vector the light travels along.

**A look's keys**

| Key | Value |
|-----|-------|
| `id`, `label`, `about` | its name in files, for people, and what it is for |
| `group` | `look` or `shot` |
| `frame` | `world`: turns are in the place (the sun stays put as the camera moves). `camera`: set out round the camera; add (the camera's turn round the subject - 180) to every turn, and turn the lights' `at` and `aim` the same way |
| `sky` | `{top, horizon, glow '#AARRGGBB' (alpha: how strong), glowTurn, glowHeight, fadeHeight}`; left out: keep the place's own sky |
| `fog` | `{colour, near, far}` in metres; `near`/`far` left out: keep the place's own distances; all left out: keep the place's fog |
| `ambient` | the light with no direction, `#RRGGBB` |
| `sun` | the main far light: `{name, turn, height, colour, intensity, direction, anim?}` (a moon or a key light too). Light on a surface = colour x intensity x max(0, normal . -direction) |
| `more` | up to 3 more far lights (fill, back, a floor's glow, lightning), the same keys |
| `rim` | `{colour, intensity, power, turn?, height?}`: light along edges = colour x intensity x (1 - max(0, normal . toCamera))^power; with a turn, times clamp(0.3 + 0.7 x (normal . toLight), 0, 1) so only edges facing it take it |
| `lights` | its own point lights and spotlights round the subject (below) |
| `shadow` | `{strength, soft, stretch}` (below) |
| `grade` | what is done to the finished picture (below); left out: nothing |
| `time` | `dawn`, `day`, `dusk` or `night`: which of an outdoor area's time-of-day files it sits on |
| `lampsOn`, `lampAnim` | whether the place's own lamps, signs and windows are on under it, and the `anim` they take if so (torches flicker), each lamp 0.381966 of a turn out of step with the one before |
| `wet`, `weather` | whether the ground is wet (an area's wet roads and puddles) and the weather it goes with (`rain`, `snow`, `fog`, `mist`, `bubbles`, `dust`): the game brings the effect |

**Lights with a place** (`lights` of a look or a fixture):
`{name, type: point|spot, at: [x, y, z], colour, intensity, range,
aim, inner, outer, spin?, anim?}`. In a look, `at`, `aim` and `range`
are in subject radii from the subject's middle (the subject: whatever
the shot is of; its radius: half its biggest side), so one look fits a
child, a van and a room. In a fixture they are metres from the
fixture's own spot, facing +z. Strength at a surface =
intensity x max(0, normal . toLight) / (1 + 4 (distance / range)^2). A
spot points from `at` to `aim`; it is whole within `inner` degrees of
its middle and fades to nothing at `outer`:
clamp((cos(angle) - cos(outer)) / (cos(inner) - cos(outer)), 0, 1).
`spin`: turns a second its beam sweeps about the upright (a beacon).

**Changing lights** (`anim`; t in seconds, x = t x rate + phase, frac =
the part after the point). The light's strength is multiplied by:

| `kind` | Level |
|--------|-------|
| `flicker` | with x = t x rate + 7.31 x phase: 1 - depth x (0.5 + 0.30 sin(2pi x) + 0.14 sin(2pi 2.31 x + 1.3) + 0.06 sin(2pi 5.17 x + 4.1)) |
| `pulse` | 1 - depth x (0.5 - 0.5 cos(2pi x)) |
| `strobe` | 1 while frac(x) < duty (and, with `flashes` over 1, frac(frac(x) / duty x flashes) < 0.5), else 1 - depth |
| `steps` | 1 - depth x frac((floor(x) + 1) x 0.61803398875); its colour: `colours`[floor(frac((floor(x) + 1) x 0.38196601125) x n)] |
| `cycle` | 1; its colour: with x = t x rate + phase x n, `colours`[floor(x) mod n], blended to the next by frac(x) when `smooth` |

No random numbers: a video comes out the same every time.

**Shadows.** `shadow_blots.png` is 64 wide and four blots high
(`shadow.blots`: `roundSoft`, `roundFirm`, `boxSoft`, `boxFirm`), white
at each rim, to be multiplied into the ground (`blend: multiply`),
`lift` metres over it. Under a look, a thing `w` wide, `h` high and `d`
deep gets a flat piece `w x (1.15 + 0.5 soft)` by `d x (1.15 + 0.5 soft)`
under its middle, the blot round for people and box for cars and
furniture, soft when `soft` is 0.5 or more, drawn `strength` of the way
(0: no shadow). With `stretch` over 0 and the sun between 0 and 88
degrees up, it reaches away from the sun by
L = stretch x min(h / tan(max(height, 12)), 1.5 h): L longer along the
sun's line on the ground, its middle moved L / 2 that way. A game with
real shadows of its own leaves it out.

A monster's file says its own shadow (`game.shadow`): a blot `width` by
`depth` metres (as laid: no soft factor to add), its middle `dx`, `dz`
from the joint `under`, at the ground, `strength` of the way, the picture
`blot`. The junkyard ape (hands and feet) and bird (feet) have `contacts` too: a second
blot (`contactBlot`, `contactStrength`) under each `joint`, whole while
the joint is `rest` metres up and shrinking to nothing by `gone` metres
over that, so a raised fist takes its shadow with it. The suite's own
helper is monster_kit's `MonsterShadow`.

**Grade.** `{saturation, contrast, brightness, tint, tintAmount,
vignette}`: per channel, saturation toward the grey
0.2126 R + 0.7152 G + 0.0722 B, times (1 + (tint - 1) x tintAmount),
contrast about middle grey, times brightness; then the corners darkened
`vignette` of the way, clear from 0.55 of the way out.

**Blending two looks** (a game changing from one to another): blend
every colour, strength, height and distance; turns the short way round;
far lights and lights matched by `name` (one without a partner fades in
or out); `time`, `lampsOn`, `weather` change half way.

### The looks

| id | Name | What it is |
|----|------|------------|
| `clearDay` | Clear day | The creators' own daylight: even, a little warm. |
| `goldenHour` | Golden hour | A low orange sun, long shadows, cool shade. |
| `overcast` | Overcast | A grey lid of cloud: soft light from everywhere, hardly a shadow. |
| `harshNoon` | Harsh noon | The sun straight overhead: hard light, dark shade, short shadows. |
| `moonlight` | Moonlight | A clear night: blue light from a high moon, the lamps on. |
| `blueHour` | Blue hour | Just after sunset: everything deep blue, the first lamps on. |
| `dawnMist` | Dawn mist | A pink sunrise through thin mist. |
| `neonNight` | Neon night | A city night lit by signs: magenta one side, cyan the other. |
| `rain` | Rain | A wet grey day: dull light, a close horizon, wet ground. |
| `storm` | Storm | Near dark under black cloud, lit white by lightning. |
| `fog` | Fog | Thick pale fog: nothing shows beyond a few steps. |
| `snowDay` | Snow day | Bright and cold: a low white sun, light thrown up off the snow. |
| `desertHeat` | Desert heat | Wasteland sun: white-hot light, warm bounce off the sand, far haze. |
| `sunsetBacklight` | Sunset backlight | The sun going down behind everything: orange edges, dusky fronts. |
| `torchlight` | Dungeon torchlight | Underground dark, a carried torch's warm restless light. |
| `campfire` | Campfire | Night outdoors by a fire: warm from low in front, cool moon behind. |
| `spookyGreen` | Spooky green | A sick green night: light from under, a glowing mist. |
| `bloodMoon` | Blood moon | A red moon over a black land: the boss is near. |
| `underwater` | Underwater | Blue-green depths: light wavering down from the surface. |
| `forgeGlow` | Forge glow | Lava or a furnace below: red light from under, black above. |
| `stageSpotlight` | Stage spotlight | A dark stage, one white spot from above, a blue one from behind. |
| `sideLight` | Dramatic side light | One hard light from the side: half lit, half black. |
| `flashback` | Flashback | A memory: washed out, sepia, glowing at the edges. |
| `dream` | Dream | Bright and soft all over: a dream, a heaven, a title screen. |
| `cosyLamp` | Cosy lamp | Indoors in the evening: one warm lamp, blue from the window. |
| `fluorescent` | Fluorescent | Shop, office and mall light: flat, cold, a little green. |
| `brokenTube` | Broken tube | A dark corridor under one failing tube. |
| `tvRoom` | TV in the dark | A dark room lit only by a television's jumping light. |
| `arcadeGlow` | Arcade glow | A dim arcade: screens and signs in every colour. |
| `policeLights` | Police lights | Night, red and blue flashing in turn from two sides. |
| `clubLights` | Club lights | A dance floor: coloured spots changing overhead, a strobe. |
| `redAlert` | Red alert | Alarm: everything pulsing red, a beacon sweeping round. |
| `sciFiBlue` | Ship interior | A spaceship or a lab: cold blue from above, floor strips, one warm console. |

### The shot set-ups (round the camera)

| id | Name | What it is |
|----|------|------------|
| `portrait` | Portrait close-up | A soft warm key by the camera, a cool fill, a light in the hair. |
| `threePoint` | Three-point rig | Key, fill and back light: the studio standard. |
| `silhouette` | Silhouette against the sky | A black shape before a burning sky, a thread of light on its edge. |
| `heroRim` | Hero rim | Dark front, two coloured lights from behind: a poster shot. |
| `topLight` | Top light | One lamp straight overhead in the dark: an interrogation. |
| `underLight` | Under light | Lit from below, as by a torch held under the chin: a scare. |
| `butterfly` | Beauty light | The key high over the camera, a glow from below: flattering. |
| `splitColour` | Two-colour split | Warm from one side, cold from the other: a face-off, a choice. |
| `showroom` | Showroom | Even light all round with soft edges: a car, an item, a turntable. |

### The light fixtures (metres, anywhere)

| id | Name | What it is |
|----|------|------------|
| `candle` | Candle | A small steady flame with a slow waver. |
| `torch` | Torch | A wall or hand torch: warm, restless. |
| `campfire` | Camp fire | A fire on the ground: a wide warm pool, embers under it. |
| `fireplace` | Fireplace | A fire in a hearth, thrown forward into the room. |
| `tv` | Television | A screen's light jumping from shot to shot, thrown forward. |
| `arcadeScreen` | Arcade screen | A game cabinet's screen: bright colours changing. |
| `policeBar` | Police light bar | Red and blue double flashes in turn (on a roof: 1.2 m wide). |
| `beacon` | Amber beacon | A turning warning lamp: a beam sweeping round (tow truck, road works). |
| `alarm` | Alarm lamp | A red lamp pulsing once a second. |
| `strobe` | Strobe | Six white flashes a second. |
| `clubSpots` | Club spots | Three spots aimed down at a floor, changing colour in turn (hang them about 3 m up). |
| `mirrorBall` | Mirror ball | Two thin beams turning opposite ways, changing colour. |
| `neonSign` | Neon sign | A sign's coloured glow with a faint buzz (recolour it to the sign). |
| `brokenTube` | Broken tube | A failing strip light: stutters, drops out, comes back. |
| `streetLamp` | Lamp cone | A steady cone straight down from a lamp head (stand it at the head's height). |
| `searchlight` | Searchlight | A narrow white beam sweeping slowly round. |
| `lightning` | Lightning | A double white flash every four seconds or so (stand it high and far off). |
| `magicOrb` | Magic orb | A slow glow drifting through colours: a crystal, a save point. |

### In engine3d

`applyLook(scene, look, subject:, cameraTurn:)` puts a look on a scene
and returns a rig: `update(seconds)` keeps the changing lights going,
`adoptLamps` takes the place's own lamps under `lampAnim`, `remove()`
puts the scene back exactly. `placeFixture` stands a fixture anywhere.
`shadowPlace` + `shadowNode` make a thing's shadow. The engine's light
types: `SpotLight`, `Scene.moreSuns` (`DirectionalLight`), `Scene.rim`
(`RimLight`), in the Classic renderer and on the graphics card. A
scene with none of them draws pixel for pixel as before.

`lightPoolNode` (`rig.addPools`) lays a spotlight's pool on the ground
as a flat glowing piece (the beam's own outline, its share `poolShare`
of the light added to the ground), so a pool is round on any floor in
the PS1 look too; a game does the same or lights its ground per pixel.
`LookPreview` does all of it for a preview (the rig, the shadow, the
pools, following the camera for the shot set-ups); `gradedImage` and
`Graded` put the grade on a picture and on a live view.

Under a look whose `lampsOn` is false, a place's own lamps are off
(`adoptLamps` sets them to 0 and `remove()` gives them back); under one
with `lampAnim` they change by it, each lamp 0.381966 of a cycle after
the one before.

### The look a design is shown in

A character's, a car's and a room's or outdoor area's design can name
the look it is shown in: `lighting: "<look or shot id>"` in the design's
JSON (left out when none is chosen), and the same id in its .glb at
`extras.lighting` (also inside `extras.design`). The creators' previews,
thumbnails and PNG exports are drawn under it (Start menu, Lighting). It
is a suggestion, never a lock: the game loads `lighting/lighting.json`
and may use that look or any other. An id the set does not know is kept
as written and shown as no look. Read back from the files in
`packages/character_kit/test/lighting_look_test.dart`,
`packages/car_kit/test/lighting_look_test.dart`,
`packages/room_kit/test/lighting_look_test.dart` and, through the app,
`apps/character_creator/test/lighting_look_test.dart`.

Review sheets: `packages/lighting_kit/tool/look_sheet_test.dart`; small
copies in `packages/lighting_kit/doc/sheets/`.

## Sound effects (`sfx.json` + WAV files)

The sound effects library (`packages/sfx_kit`): every sound is a recipe
in code (no sampled or downloaded sound), rendered on export.

From the app: Start menu, **Sound effects** (this sound, its group, what
Find found, or all). They go in `Documents/Character Creator/Sound
effects` (Windows, Linux) or `Asset Locker/Sound effects` (Android).
Exporting more adds to the same folder: `sfx.json` always names every
sound in it. By command:

    cd packages/sfx_kit
    dart run sfx_kit:export <folder> [group or name ...] [--seed=N]

| Rule | Value |
|------|-------|
| Files | `<group>/<name>_NN.wav`, one a take (`ui/ui_confirm_01.wav`); `sfx.json` beside the group folders |
| Audio | WAV, 16 bit PCM, 44.1 kHz, mono; stereo only for place loops (`place_*`) |
| Loops | `loop: true` in the manifest; the whole file is the loop (`loopStart` 0, `loopEnd` = its samples; also a `smpl` chunk in the WAV). It joins itself: play it end to start with no crossfade |
| Levels | no sample above -1 dB; each group at its own loudness (`groups.<id>.usualLoudness`), and each sound where it belongs in it (`usualLoudness` on the sound: a page turn sits far under a siren, all versions of one thing sit together), so the files can be played as they are and swapped for each other; each take states its own `loudness` and `peakDb` |
| Takes | a sound heard often has several (`variations`): pick one at random each time, never the same twice running |
| What fits what | each sound's `fits`: `{kind, name, when?}`, the names our other exports already use: `move` (a character clip: `walk`), `effect` (a vfx_kit effect: `hit_spark`), `monster`, `monsterClip`, `roomSound` (a room object's `sound.clip`: `arcade`), `roomObject`, `roomState`, `ground`, `item`, `ui` (a Game UI piece: `button`), `ride`, `car` (an engine's `soundClass`, a body, a part), `weapon`, `place` (a dungeon theme or kind of area: `cave`, `street`), `look` (a lighting look: `rain`, `moonlight`), `light` (a fixture: `campfire`) |
| Menu sets | the menu sounds come in eleven sets (`sets` in the manifest: `clean`, `gameboy`, `nes`, `c64`, `fm`, `amiga`, `snes`, `analog`, `glass`, `wood`, `turntable`), each with the same events (`setEvents`: `move`, `confirm`, `cancel`, `error`, `open`, `close`, `text`, `save`, `buy`, `item`, `level_up`). A sound in a set carries `set` and `event`; files are `ui/ui_<set>_<event>_NN.wav` (the `clean` set keeps its plain names). The game picks a set, or mixes them |
| Designs | the sounds a game plays most come in five more designs beside the plain sound: `dry`, `heavy`, `cartoon`, `adlib`, `mouth` (described in `sets`). `designEvents` in the manifest maps each event to its plain sound; a design's sound is `<group>/<group>_<event>_<design>_NN.wav` and carries `set` (the design) and `event`. The game picks one design, or mixes them |
| Game kits | `kit/kit_<set>_<event>_NN.wav`: sixteen battle, magic, door, chest and monster events on seven of the same sources as the menu sets (`gameboy`, `nes`, `c64`, `fm`, `amiga`, `snes`, `analog`), with `set` and `event` like the menu sets; each fits what the full sound for that event fits |
| Engine loops | `car_engine_<soundClass>_<rpm>_loop`, four for each engine `soundClass` (`triple`, `tripleTurbo`, `fourTurbo`, `electric`), with `tags.engine` and `tags.rpm`. Each holds a whole number of engine turns. The game plays the loop nearest the car's revs at rate = revs / `tags.rpm`, and fades to the next loop as the revs pass half way between the two; throttle is the game's volume |
| People and things | `voice/voice_<what>_<version>` (laugh, sob, gasp, effort...) and `thing/thing_<what>_<version>` (telephone, tap, washer, hammer, siren...): `set` is the version (`human` or `real`, `cartoon`, `lab`, `adlib`, `mouth`, or a chip), `event` the what. A loop's name still ends in `_loop` |
| Junkyard machine monsters | `scrap/scrap_<what>_<version>`: creak, step_big, step_small, growl, roar, engine_dies, jaw, panel_hit; single parts coming off (bolt, door_drop, bumper_drop, tyre_drop, hubcap, lamp_break, spring, chain); the whole machine in one sound (collapse_small, collapse_middle, collapse_big, 2 to 3 seconds). Two animals have voices of their own, tagged `animal`: the dog (dog_bark, dog_growl, dog_howl, dog_run; its bite is any `jaw`, its walk any `step_small`) and the snake (snake_hiss, snake_rattle, snake_strike, and the loop snake_slither). `event` is the what, `version` how that one is made; `fits` names the monster clips. For a falling-apart clip, play one `collapse` sound, or time the single parts to the pieces landing |
| Game choices | the game decides when to play what; nothing is wired in. A clip's `events` (`hit`, an effect cue) and the effect sidecars give the moments |
| Knobs | a sound that is not a loop can be exported higher, bigger or longer from the app's page: it is written beside the plain one under its own name (`ui_confirm_p125_l50`: pitch 125%, length 50%; `s`: size), with `of` (the plain sound's name) and `knobs` (`{pitch, size, length}`, 1 = as made) in `sfx.json`. `creator_sounds.json` lists the plain names. In code: `exportSound(sfx, pitch:, size:, length:, seed:)`; or a game just plays the WAV faster or slower |

### Which sounds suit what (`creator_sounds.json`)

Written beside `sfx.json` on every export. It goes from an id in any of
our exports to the sounds that suit it:

    {"format": "sfx-for-creators/1",
     "kinds": {"move": "...where a game finds this id..."},
     "sounds": {"move": {"jumpBig": {"seconds": 2.45, "loop": false,
       "moments": [
         {"when": "takeOff", "at": [0.55], "sounds": ["body_jump", "voice_effort_human", ...]},
         {"when": "land", "at": [1.55], "sounds": ["body_land", "body_land_heavy"]}]}}},
     "silent": {"opening": {"archway": "an open way through: nothing moves"}}}

| Field | Meaning |
|-------|---------|
| kinds | `move`, `monster:<type>` (its clips), `effect`, `energy`, `weapon` (its type), `itemFamily`, `itemType` (`family:shape`), `roomObject`, `opening` (doors and windows), `ground`, `dungeon`, `room` (a ready-made room or area, by its name), `backdrop`, `battleBackdrop`, `timeOfDay`, `look` (a lighting look), `weather` (the `weather` a look carries), `ride`, `carBody`, `carPart` (`slot:option`), `vehicle` |
| `when` | the moment in plain words, or the clip's own cue name (`hit`, `takeOff`, an effect's name) |
| `at` | seconds from the clip's start, only where the clip already marks the moment. Taken on the standard figure: a clip's own `events` win over it |
| `sounds` | names in `sfx.json`, always more than one. **The game picks**; the file never does |
| `silent` | ids with no sound of their own, and why |

A place (`room`, `dungeon`, `backdrop`, `look`, `weather`, `timeOfDay`)
has `all the time`: two or more background loops, each complete by
itself, so a game picks one or lays several over each other (a yard's
`place_garden_loop` with `place_rain_light_loop`); `now and then`: single
sounds to drop in at random; and, for rooms and rain, what it sounds like
`when it rains` or `under a roof`.

A walk or a run lists every surface's steps: the `ground` kind says
which of them go with the floor being walked on. The table always covers
the whole library, even when only some groups were exported.
`packages/sfx_kit/test/creator_table_test.dart` checks that every id and
every sound exists, and `packages/sfx_kit/tool/creator_check`
(`flutter test`) checks the ids against the creators themselves.

The manifest's fields, the list of sounds and the plan are in
`packages/sfx_kit/README.md`. Read back by
`apps/character_creator/test/sounds_page_test.dart` (the page's own
export) and `packages/sfx_kit/test/library_test.dart` (every WAV against the
manifest; every `fits` name looked up in the package that exports it).

## Synthesizer sounds (`.json` + WAV)

Modern Synth (`apps/modern_synth`) saves to the Asset Locker:

| what | where | what it is |
|---|---|---|
| the sound as a WAV | `Samples/` | 44.1 kHz, 16 bit, stereo: any engine plays it. A note, a chord, what was just played, or a loop of whole bars that begins where it ends: set the game to loop the whole file |
| the sound itself | `Presets/<id>.json`, tag `synth sound` | a readable text file, `"format": "synth-sound/1"` |
| the recording it uses | `Recordings/<id>.wav` | named in the sound by its path from the sound file |
| an instrument it uses | `Recordings/<id>.wav` | the same, with the map of its notes, its maker and its licence inside (`synI` chunk, JSON); other programs see an ordinary WAV of all its notes in a row |

The ready sounds (over 160: instruments, drums, game effects, machines,
atmospheres) are listed with their kind and a description in
`packages/synth_engine/sounds/sounds.json`.

A set (versions of one sound, or one sound over the keyboard) is a WAV each,
named `<sound> 1`, `<sound> 2` or `<sound> C3`, `<sound> Ds3`. The details file
beside each (`<id>.info.json`) says `set` (the sound), `version` and `key` (60 is
C4) under `extra`. A game picks a version by chance, but not the same twice
running; between two keys it plays the nearest one faster or slower.

A game only needs the WAV. To change a sound or make versions of it
(higher, longer, other notes) without the app:

    cd packages/synth_engine
    dart run synth_engine:synth <sound.json> --notes "C3" --out <file.wav>

`--versions 5` and `--across C2-C6/3` write the same sets. `--moves "wheel@1:2=1 C4@0.5=0.8"`
moves the wheel, the bender or a finger on its key while the note sounds; `padx` and `pady` are the touch pad. `--loop 2` instead makes a loop of two bars with those notes held; a pattern
(`arp`, `seq` in the sound file) plays in it at the sound's `tempo.bpm`.

It uses the app's own engine and prints the length, loudness, peak,
clipping, pitch and brightness. Every control and its range is in
`packages/synth_engine/GUIDE.md`. What moves what in a sound (touch the
echo, a wobble the filter) is its `links` list, a sound it turns into is its
`second` (with a recording of its own), the sounds that play along are its `layers`;
all are heard in the WAV. Read back by
`apps/modern_synth/test/controller_test.dart` (the saved files, opened as
another program would, give the same WAV as the app).

### Old sheet music, played by the synthesizer

`packages/synth_engine/music/` holds public domain pieces as notes, and tunes
that play them with our sounds. The recordings are ours to use; where each
piece is from and why it is free is in its score file and in the folder's
`README.md`.

    cd packages/synth_engine
    dart run synth_engine:score music/tunes/<name>.tune.json --out <file.wav> --parts <folder>

The WAV is 44.1 kHz, stereo. `--parts` also writes each part on its own, all
the same length: played together they are the whole (tested in
`test/score_test.dart`), so a game can bring in the drums when a fight starts.
How a tune loops or changes is the game's choice.

The Modern Synth app makes the same files from its own screen (Menu > Old
music, played by this instrument): the WAV, each instrument's WAV, and the
tune as one file with its notes and sounds in it. All go to the Asset Locker,
and the command above plays that file too. `apps/modern_synth/test/tunes_test.dart`
saves all six and reads them back.

## Still open (the owner decides)

1. **No turn on `back` and `hip_*`.** They carry the character's axes
   and no `gearScale`, so a sheathed sword or holstered gun has no agreed
   orientation or size yet (`attach_points.dart`). A design choice, not
   a naming one.
2. **An item's `grip` is not a hand frame.** It is named like a sword's
   grip, but it is a point on the upright item: a game turns the item
   into the hand itself (`item_kit/lib/src/glb_export.dart`).
3. **Cars have no game-data sidecar** (vehicles and items do): their
   game data is in the .glb's extras (`gameData`) only.

Fixed on 2026-12-15/16: the forward axis (rides, vehicles, cars now +Z),
`bounds`/`size` (one `ExportBox` format), items' `front` (now
`forward`), props' missing `up`/`forward`, the hand-hold node (items'
`hold` is now `grip`; weapons' grip node says `attach` like the others),
the seat node (rides' `seat` is now `seat_0`, like vehicles'),
`textureSize` (one number everywhere, plus `textureSizes`; characters'
`bodyTextureSize`/`faceTextureSize` are gone, cars list the interior's
page), weapons and rooms now follow the look's texture filter (rooms
write `look`), and `extras.kind` (the design's kind in every file;
weapons' old `kind: sword/shield/vape` is now `weaponKind`).
