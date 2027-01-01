p='EXPORTS.md'; s=open(p).read()
def once(a,b):
    global s
    assert s.count(a)==1,(s.count(a),a[:70]); s=s.replace(a,b)

once("""## Picking between the versions a file ships
""","""## Start here for a turn-based RPG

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
| change clothes | **Equip set**. An item made for another build is not refitted: it is in the set's `skipped`, with the reason, and an outfit can be left with an empty `items` list. Do not offer that one |
| faces and talking | Faces, moods and `moodTalk` in the character section; menu pictures: **Portraits** |
| walk about a town or room | **Room: `<name>.glb`**: `marks` (start, exit, npc, chest), doors (`extras.door`), each object's `footprint`, a building's `doors` with the `room` behind each |
| a fight's places and camera | **Battle set-up**: `battle_party_<i>`, `battle_enemy_<i>`, `battle_camera` (use its own `yfov`) |
| hits, magic, status effects | **Effects**: a flipbook sheet each. A clip's `events` say when (`t`), what (`effect`) and where (`at`) |
| energy balls and beams | **Energy attacks**: the events `energyGather`, `energyRelease` and `energyEnd` at `energy_origin` are cues for these pieces, not names of flipbooks |
| monsters | **Monsters**: the same battle clip names as people |
| chests, potions, keys, books, bombs | the four **Items** sections |
| menus | **Game UI** (exported from its own screen, not in the game pack) |

Things that catch people out:

- Effects named by a character's clips are in the pack only if they were
  ticked. A vape user's magic and limit breaks name `smoke_jet`,
  `smoke_puff`, `smoke_cloud_big`, `smoke_trick`, `smoke_rings`,
  `smoke_wisps` and `smoke_haze`, and the summons `summon_fog` and
  `summon_ring`: tick "Every effect" when such a character is packed.
- Exporting a pack again never writes over the first: the new folder is
  `<pack> 2`. Point the game at the newest.

## Picking between the versions a file ships
""")

# the orphaned game set rows
i=s.index("| field | rest | `sit`, `standUp`"); j=s.index("\n**Emotions** (`moves/moves_emotion.dart`)")
rows=s[i:j].strip('\n'); assert rows.count('\n')==2
s=s[:i]+s[j:]
k=s.index("| battle | down | `ko`, `koLying`, `dead`, `revive` |")
e=s.index("\n\n",k)
print(s[k:e][-900:])
s=s[:e]+"\n"+rows+s[e:]

once("| `kind` | the file's `extras.kind` (`character`, `weapon`, `ride`, `room`, `item`, `vehicle`, `car`) |",
"| `kind` | the file's `extras.kind` (`character`, `monster`, `weapon`, `ride`, `room`, `item`, `vehicle`, `car`), or `equip_set` or `effect` (below). For chests, spike balls and bombs, orbs and desk toys it is the item's own `kind` instead (`treasure`, `bomb`, `marble`, `rayGun`...): find items by `file` starting with `items/`, and what sort by `family` |")
once("| `portraits` | (characters, when ticked)","| `timesOfDay` | (rooms with other times of day) their .glb files (see `timesOfDay`, Room) |\n| `portraits` | (characters, when ticked)")
once("as the Effects page writes them, as authored (untinted, not voxel).","as the Effects page writes them, as authored (untinted, not voxel), and\n`rigs` when it uses any: `[{file, bytes, effects}]`, each rig's file and\nthe effects it is for.")
once("(keys, coins and gems: next section; later: chests, accessories, food, scrolls and books, bags)","(`key`, `coin`, `gem`, `chest`, `book`, `box`, `spikeball`, `orb`, `mushroom` and `desk`: the sections after this)")

once("## Equipment: `<name>.glb` + `<name> - <slot> - <item>.glb`\n","""## Items: books, boxes, spike balls and bombs, orbs, mushrooms, desk toys: `<name>.glb` + `<name>.item.json`

The rest of the Item Creator's families (package `item_kit`) export like
keys, coins and gems, with the same shared keys (`units`, `up`,
`forward`, `id`, `family`, `material`, `hold`, `size`, `bounds`, `extra`)
and each named point as `[x, y, z]`, also an empty node of that name.
Sizes are real ones. The values below are those the ready-made items
have; a design can use the Item Creator's other options.

In the families marked *, and in chests, the game data's own `kind` takes
the place of the file's (`item`, and `item.game` in the sidecar): tell an
item by its `family`.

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

**Spike balls and bombs*** (`family: spikeball`). Nodes: `ball`,
`spikes`, `fitting`. Points: `top`, `bottom`, `middle`, and by its
fitting `fuseTip`, `pinRing`, `chainEnd`, `grip`, `haftEnd`.

| Key | What |
|-----|------|
| `kind` | `toy`, `sensory`, `bomb`, `grenade`, `mine`, `mace` |
| `use` | `toy`, `bomb`, `grenade`, `mine`, `mace` |
| `throwable`, `explosive`, `contactFuse`, `lit`, `bounces`, `sharp`, `soft` | true or false. `lit`: it has a fuse, burning at `fuseTip` |
| `spikes`, `spikeType` | how many; `cup`, `ribbed`, `peg`, `horn`, `prong` (null: none) |
| `fitting` | `none`, `fuse`, `pin`, `chain`, `handle` |
| `body`, `finish`, `wear` | how it looks; 0..1 |
| `diameterMm`, `sizeMm`, `weightKg` | the ball; the whole of it; a hint |

**Orbs*** (`family: orb`): marbles, bouncy balls, XP orbs, crystal balls,
pearls, shots and beads. Nodes, as it has them: `glass`, `body`, `core`,
`vane`, `ribbons`, `coat`, `halo`, `stand`, `jar`, `bowl`, `lid`, `pile`.
Points: `top`, `bottom`, `middle`, and `seat` (on a stand) or `opening`
(a jar's or bowl's mouth).

| Key | What |
|-----|------|
| `kind` | `marble`, `shooter`, `bouncy`, `xp`, `gem`, `crystal`, `eye`, `pearl`, `shot`, `bead` |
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

**Desk toys*** (`family: desk`): `kind` `rayGun`, `use` `decor`,
`usable` false, `restsOn` `side` (it lies on its side), `colourway`,
`lengthMm`. Nodes: `rayGun`, `glass`. Points: `top`, `bottom`, `middle`.

## Equipment: `<name>.glb` + `<name> - <slot> - <item>.glb`
""")
open(p,'w').write(s)
