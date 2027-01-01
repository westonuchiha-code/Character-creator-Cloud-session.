def edit(p,rs):
    s=open(p).read()
    for a,b in rs:
        assert s.count(a)==1,(p,a[:70],s.count(a))
        s=s.replace(a,b)
    open(p,'w').write(s)
A='../../apps/character_creator/'
edit(A+'MANUAL.md',[("""locks. A small room takes 8 doors and windows; a big one up to 32.
""","""locks. A small room takes 8 doors and windows; a big one up to 32.

**Tall windows** are for halls, chapels, towers and schools: **Tall leaded
window** (square), **Tall pointed window**, **Big round window** and **Tall
coloured window** (a round head). Each has its own rows:

- **Width** and **Height** (a round one: **Size**), up to about 6 m high, and
  **Sill**, how high it starts. It is built as tall as the wall takes; a line
  under the rows says so when the wall is too low for what is set. Raise the
  room's height and it grows to its own size.
- **Glass**: Plain leaded, Sunrise, Shards, Sound waves, Record grooves, City
  blocks or Zigzag, on any of the four shapes.
- **Glass colours**: Honey, Frost, Candy, Sunset, Lagoon, Jewel or Arcade.

Under an arched ceiling a tall window in the end walls keeps clear of the
arch; one in the long walls makes the arch start higher, so it is flatter.

Every window indoors, tall or not, has a **Light** row: the colour of the
light it throws into the room (**None**: no light), and **Strength**. The
window's own shape and glass fall in light on the floor, on decks and on the
wall across, and the room is a little brighter round it. The light goes under
a deck and stops at its edge, as real light does.
""")])
edit(A+'EXPORTS.md',[
("""a bare hole lined by the wall's own finish, nothing in it, no states, never locked |""","""a bare hole lined by the wall's own finish, nothing in it, no states, never locked. The tall windows (`tallLeaded`, `tallPointed`, `tallRound`, `tallColoured`) also have, when set, `height` and `sill` (metres), `glass` (its pattern) and `tint` (its colours); any window that throws light has `light` (`#RRGGBB`) and `power` (when not 1): see Tall windows and window light |"""),
("""| **Ground under a strong light** |""","""| **Windows throwing light, or dark** | both: `<name>.glb` with each window's light baked in, `<name>.windowsdark.glb` beside it (the same room, no window lit); in the lit file each window's lit and dark glass (`<id>_glow`, `<id>_glow_off`) and what it casts (`<id>_cast`...) as nodes of their own, and the file extras `windowLights` (colour, strength, node names, the soft light baked round it) | use the file it wants, or crossfade between the two; or, in the lit file, show and hide the nodes and tint the casts' material by its own clock (Tall windows and window light) |
| **Ground under a strong light** |"""),
("""| `timesOfDay` | (outdoor areas set to a time of day) `[{slot, file, bytes}]`,""","""| `timesOfDay` | (rooms whose windows throw light) `slot` = `windowsdark`: the same room, its windows dark. (Outdoor areas set to a time of day) `[{slot, file, bytes}]`,"""),
])
s=open(A+'EXPORTS.md').read()
i=s.index("| `openings` | doors and windows: `id`")
import re
# the next heading after the room table
m=re.search(r"\n(#+ [^\n]+)\n",s[i:]); print(m.group(1))
j=i+m.start()
s=s[:j]+"""

### Tall windows and window light

A tall window is `window_<id>` in its wall, as every styled opening: its
surround and bars, and its glass, one sheet seen from both sides, its own
picture (`wg_<pattern>_<tint>_<shape>_<cm wide>_<cm high>`, 40 texels a
metre). The node's extras `window` have `width`, `sill`, `top` as built, and
`shape` (`rect`, `arch`, `pointed`, `round`), `glass` and `tint`.

A window with `light` in the design (any style, indoors) throws light:

| Node | What |
|------|------|
| `<id>_glow`, `<id>_glow_off` | its glass lit from outside, and dark (hidden): extras `glow: true`, `windowGlass: true`; a plain window's clear glass has none |
| `<id>_cast`, `<id>_cast_2`... | its shape and glass cast in light, one for each thing it falls on: extras `windowLight` (the window's id) and `on` (`floor`, `deck`, `wall`; one on a wall is that wall's child, so it hides with it). Material `cast:<picture>`: unlit, `alphaMode: BLEND`, `extras.blend: "add"`, double-sided; the light's colour and strength are in `COLOR_0` |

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
Checked by `packages/room_kit/test/tall_windows_test.dart`."""+s[j:]
open(A+'EXPORTS.md','w').write(s)
edit('../../LOG.md',[("Notes on what happened. Not the plan: work lives in MASTER_LIST.md.\n\n","""Notes on what happened. Not the plan: work lives in MASTER_LIST.md.

- 2026-12-29 (Room Creator, `school-rooms`, step 1 of 5): tall windows to 6.6 m (square leaded, pointed, round, coloured), each with its own width, height, sill, seven glass patterns of our own and seven sets of colours, in walls of any height; and any indoor window can throw light in (colour, strength): its shape and glass on the floor, decks and far wall, a soft light round it baked into the .glb, the data in `extras.windowLights` and the same room with dark windows beside it (`.windowsdark.glb`).
""")])
