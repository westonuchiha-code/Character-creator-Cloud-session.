# The export standard (every creator)

What every creator's 3D export has in common, so a game loads any of
them the same way. Written from the code as it is today (2026-12-15);
the "Source" column gives file:line. The full detail per file (every
extras key, clip list, room logic, items' game data) is in
`apps/character_creator/EXPORTS.md`; this file is the short, suite-wide
rule plus where the creators disagree.

Tests that hold the character side to it:
`packages/character_kit/test/export_contract_test.dart`,
`attach_points_test.dart`, `equipment_export_test.dart`,
`packages/ride_kit/test/glb_export_test.dart`; forward on rides and
vehicles: `packages/ride_kit/test/forward_test.dart`,
`packages/vehicle_kit/test/forward_test.dart`; cars (size, forward,
triangles, read back): `packages/car_kit/test/glb_export_test.dart`.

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
| Ground | the thing stands on y = 0 (soles, wheels, an item's base, a room's floor) | `packages/ride_kit/lib/src/skateboard/spec.dart:12`, `car_kit/lib/src/model.dart:160` |
| Origin x/z | characters: the vertical through x = z = 0 (the capsule's axis); rooms: centred on x = z = 0; cars: length centred on x = 0 | `gltf_export.dart:507`, `packages/room_kit/lib/src/build.dart:62`, `car_kit/lib/src/mounts.dart:8` |
| Forward | **+Z for every creator**, written in file extras `forward` (see the table below). Rides, vehicles and cars are built nose +X in their kits and turned a quarter turn about +Y on the way out (`turnNoseXToZ`: +X becomes +Z, +Z becomes -X); points, boxes, wheel axles and directions in the file turn with them. The in-app models are not turned | `packages/character_kit/lib/src/facet/export_size.dart:81` |

Forward by creator, as written today:

| Export | Faces | Extras key | Source |
|--------|-------|-----------|--------|
| Character | +Z | `forward: '+Z'` | `gltf_export.dart:506` |
| Equipment piece | +Z (character's axes) | `forward: '+Z'` | `packages/character_kit/lib/src/facet/equipment_glb_export.dart:436` |
| Room | front +Z | `forward: '+Z'` | `packages/room_kit/lib/src/glb_export.dart:280` |
| Item (potion, key, coin, gem) | label / face +Z | `front: '+Z'` | `packages/item_kit/lib/src/item_json.dart:40,55` |
| Weapon (sword, vape) | blade +Z (the `grip_R` frame) | `forward: '+Z'` | `packages/character_kit/lib/src/facet/gear_glb_export.dart:184` |
| Shield | face +X (the `shield_L` frame) | `forward: '+X'` | `gear_glb_export.dart:184` |
| Ride (skateboard...) | nose +Z, a rider stands across it facing -X; wheel axles along X | `forward: '+Z'` | `ride_kit/lib/src/glb_export.dart:219` |
| Vehicle | nose +Z, right side -X; wheel axles along X | `forward: '+Z'` | `packages/vehicle_kit/lib/src/vehicle_json.dart:52` |
| Car (car_kit) | nose +Z, right side -X; wheel axles along X (built +X, right +Z: turned on the way out like vehicles) | `forward: '+Z'` | `packages/car_kit/lib/src/glb_export.dart` |
| Held prop (potion bottle) | the `grip` frame | none written | `apps/character_creator/lib/src/held_props.dart:301` |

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
Swaying bones (long hair, a top's tail) come after the 17, listed in
extras `swayChains` (`gltf_export.dart:522`). Extras `joints` lists the 17.

## 4. Animation clips (characters only)

| Rule | Value | Source |
|------|-------|--------|
| Rate | baked at 30 fps (extras `animationFps`), plus a key at the very end; linear | `gltf_export.dart:524` |
| Tracks | every joint's rotation, `hips` translation, fists as `handL`/`handR` scale, `shield_L` rotation | `gltf_export.dart:766`, app EXPORTS.md "Animations" |
| Name | `<moveId>` or `<moveId>@<loadout>`; a game asks for `move@loadout`, falls back to `move` | `apps/character_creator/lib/src/glb_moves.dart:168,524` |
| Loadouts | `unarmed`, `sword`, `dualSword`, `swordShield`, `vape` | app EXPORTS.md "Animations" |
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

Other things' attach nodes: rides `seat` (`ride_kit/lib/src/glb_export.dart:184`),
vehicles `seat_0`, `seat_1`... (`vehicle_kit/lib/src/glb_export.dart:173`),
items `hold` and `spout` (`item_kit/lib/src/glb_export.dart:203,209`).

## 6. Textures

| Export | Page size (px) | Filter | Source |
|--------|----------------|--------|--------|
| Character body / face | 128 / 64 × the look's scale (PS1 1, 360/480 2, 720/1080/Clean 4) | nearest, linear for 1080 and Clean | `packages/character_kit/lib/src/facet/body.dart:14`, `character.dart:26`, `gltf_export.dart:561` |
| Character gear page | 64 × scale | as the body | `body.dart:38` |
| Weapon / shield | 512, always | nearest, always | `weapons.dart:418`, `gear_glb_export.dart:190` |
| Ride | 128 × scale | by look | `ride_kit/lib/src/skateboard/paint.dart:18`, `glb_export.dart:205` |
| Item | 256 × scale | by look | `item_kit/lib/src/paint.dart:36`, `glb_export.dart:247` |
| Vehicle | 256 × scale | by look | `vehicle_kit/lib/src/paint.dart:17`, `glb_export.dart:223` |
| Car body / interior | 256 / 128, every look | by look | `car_kit/lib/src/paint/page.dart:15`, `paint/cabin_page.dart:13`, `glb_export.dart` |
| Room floor/walls/ceiling | 32, repeating | nearest, always | `room_kit/lib/src/finishes.dart:50`, `glb_export.dart:308,328` |

All PNG, square, one page per material. Extras `textureFilter` says which
filter; keep nearest where it says so (the pixels are the look). Extras
`look` names the look (`ps1` ... `clean`).

## 7. Asset Locker kinds

Designs go to Presets (`AssetType.preset`, `.json`) with `extra.kind`;
models go to Models (`AssetType.model`, `.glb`), tagged.
Source: `packages/asset_locker/lib/src/locker.dart:11`.

| Design kind | Source | Model tags |
|-------------|--------|------------|
| `character` | `character_kit/lib/src/facet/design.dart:523` | `character` (+ `<id>.clips.json` beside it, `home.dart:746`) |
| `weapon` | `weapons.dart:153` | `weapon`, type (`exports.dart:147`) |
| `ride` | `ride_kit/lib/src/design.dart:88` | `ride`, type |
| `room` | `room_kit/lib/src/design.dart:669` (version 3) | `room` |
| `item` | `item_kit/lib/src/design.dart:20` | `item`, family, main part |
| `vehicle` | `vehicle_kit/lib/src/design.dart:16` | `vehicle`, chassis, body |
| `car` | `car_kit/lib/src/design.dart:28` | `car`, body |

Sidecar kinds: `clips` (`glb_design.dart:60`), `item.game`
(`item_json.dart:92`), `vehicle.game` (`vehicle_json.dart:69`); held
props `prop` (`held_props.dart:294`).

## Mismatches (not fixed unless marked; the owner decides)

1. **Forward axis.** Fixed 2026-12-15 (cars too, from their first
   export on 2026-12-16): rides
   and vehicles now face +Z in their files like characters, rooms, items
   and equipment, turned on the way out (see Forward). A vehicle's seat
   `hip` now faces +Z, so a seated character goes in unturned. They used
   to point +X.
2. **Forward key name.** Items write `front`, everyone else `forward`
   (`item_kit/lib/src/item_json.dart:40,55`).
3. **No axes on props.** Held prop .glbs write `units` but no `up` or
   `forward` (`apps/character_creator/lib/src/held_props.dart:301`).
4. **Hand-hold node.** Weapons and props use `grip` in the `grip_R`
   frame (parent and go); items use `hold` (`extras.attach: 'hand'`), a
   point on the upright item with no grip frame, so an item cannot simply
   be parented to `grip_R` (`item_kit/lib/src/glb_export.dart:203-205`
   vs `gear_glb_export.dart:211`).
5. **Seat node.** Rides `seat`, vehicles `seat_0`, `seat_1`
   (`ride_kit/lib/src/glb_export.dart:184`, `vehicle_kit/lib/src/glb_export.dart:173`).
6. **`bounds` format.** Fixed 2026-12-15 (cars write it from their
   first export): every export writes `size` and `bounds` one way (see Size).
   Weapons and equipment used to write a flat list; characters, props,
   rides and rooms wrote none; vehicles' box missed the wheels' outer
   edges by about 3 cm.
7. **`textureSize` format.** A number (rides, items, vehicles, weapons),
   `[w, h]` (equipment), a map by material (rooms), or two keys
   `bodyTextureSize`/`faceTextureSize` (characters)
   (`room_kit/lib/src/glb_export.dart:304`, `equipment_glb_export.dart:461`,
   `gltf_export.dart:517`).
8. **Look ignored.** Weapons are always 512 px nearest and rooms always
   nearest, even in the 1080 and Clean looks, where characters, rides,
   items and vehicles go linear (`gear_glb_export.dart:190`,
   `room_kit/lib/src/glb_export.dart:308`). Rooms write no `look`.
9. **`extras.kind` means different things.** Rooms: the design kind
   (`room`); weapons: the weapon kind (`sword`, `shield`, `vape`); props:
   `prop`; characters, rides, items and vehicles: none
   (`room_kit/lib/src/glb_export.dart:277`, `gear_glb_export.dart:180`,
   `held_props.dart:294`). `extras.design.kind` is the reliable one.
10. **Cars export.** Fixed 2026-12-16: the Car Creator writes a .glb
    (`packages/car_kit/lib/src/glb_export.dart`), turned to +Z like
    vehicles. Its `textureSize` is the body page's (the interior's page
    is smaller), and it has no game-data sidecar.
11. **No turn on `back` and `hip_*`.** They carry the character's axes
    and no `gearScale`, so a sheathed sword or holstered gun has no agreed
    orientation or size yet (`attach_points.dart:109-111`).
