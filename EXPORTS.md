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
| Weapon (sword, vape) | blade +Z (the `grip_R` frame) | `forward: '+Z'` | `packages/character_kit/lib/src/facet/gear_glb_export.dart:184` |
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
optional `point`, `peace`, `fingerGun`, `thumbsUp`) is a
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
(`weapons.dart:595`). Gear files carry their own hold node at their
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
weapons `weaponKind` (`sword`, `shield`, `vape`) and `type`; rides and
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
