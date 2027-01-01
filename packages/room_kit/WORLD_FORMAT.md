# World files (a big outdoor world, cut into tiles)

One outdoor design, from 100 m up to 3072 m a side (32 tiles of 96 m), exported as a folder a
game streams:

```
<name>.world.json              the map file
pictures/<hash>.png            every picture, once
tiles/<col>_<row>.glb          a tile, full detail, at the time the map was exported at
tiles/<col>_<row>.<time>.glb   only what another time changes in that tile
tiles/<col>_<row>.wet.glb      the tile's wet films and puddles, for a game with rain
tiles/<col>_<row>.wet.<time>.glb   only what another time changes in them
tiles/<col>_<row>.far.glb      the tile's light version, for the middle distance
tiles/<col>_<row>.far.<time>.glb   only what another time changes in it
far/<col>_<row>.glb            a far block: 4 x 4 tiles in one light file, for the far distance
far/<col>_<row>.<time>.glb     only what another time changes in it
```

`work/` beside them is the exporter's own (what it needs to export part of the
world again): a game does not read or ship it.

Every tile is cut from the one world. So both sides of an edge hold the same
points, normals, colours and ground pictures, and nothing has to be matched.

## Places

- Metres, +Y up. The world's middle is (0, 0, 0). Columns go along +X, rows
  along +Z, from 0 at the lowest X and Z.
- `tileSize` is 96 by default (whole blocks of the land's 8 m chunks). Read it
  from the file; never assume it.
- An area that is not a whole number of tiles: what is left at the right and
  front is a narrower tile, or, less than a third of a tile, part of the tile
  beside it, which is that much wider (200 m in 96 m tiles: 96 and 104). Such
  a tile has `ground: [width, depth]` in the map file; its `at` is still where
  a whole tile's middle would be. So the column at `x` is
  `min(floor((x + size[0] / 2) / tileSize), columns - 1)`, rows the same.
- A tile's own (0, 0, 0) is its middle at height 0: put the file at the tile's
  `at`, unturned. Heights are the world's.

## The map file

```
{
  "kind": "world", "version": 1, "name": ...,
  "size": [width, depth], "tileSize": 96, "columns": n, "rows": n,
  "heights": [lowest, highest],
  "time": "day",                       // what the tiles' own .glb files show
  "timeOfDay": {...},                  // as an area's extras: every time's sky, fog, light, hour, lights on
  "pictures": {"<hash>.png": {"size": [w, h], "bytes": n}},
  "tiles": [{
    "id": "2_1", "column": 2, "row": 1, "at": [x, 0, z],
    "box": {"min": [x, y, z], "max": [x, y, z]},   // world; things may stick out over the edge
    "file": "tiles/2_1.glb", "bytes": n, "triangles": n,
    "times": {"dusk": {"file": "tiles/2_1.dusk.glb", "bytes": n}, ...},
    "far": {"file": "tiles/2_1.far.glb", "bytes": n, "triangles": n, "pictures": [...],
            "times": {"dusk": {"file": "tiles/2_1.far.dusk.glb", "bytes": n}, ...}},
    "pictures": ["<hash>.png", ...],
    "ground": [w, d],                      // only when it is not a whole square
    "streets": ["<id>", ...], "neighbours": {"left": "1_1", "right": "3_1", "back": "2_0", "front": "2_2"}
  }],
  "roads": [...],                      // an area's extras.roads, for the whole world, in world metres
  "skidMarks": {...},                  // an area's extras.skidMarks, once for the world, without `terrain`; each set has `file: "<hash>.png"` (in pictures/) in place of `suffix`; `materials` has no `floor` (each tile's own floor finish decides it)
  // once for the world, never per tile; the sky file's extras keep `skyThings`
  "backdrop": {"file": "backdrop.glb", "bytes": n, "triangles": n, "pictures": [...], "times": {"dusk": {"file": ..., "bytes": n}, ...}},
  "sky": {"file": "sky.glb", ...the same},
  "sea": {"file": "sea.glb", ...the same},           // only when the area has an open sea: the water past the edge out to the horizon (nodes `area_sea*`); its extras' `sea` is an area's own (level, sides, fog, radius). The water inside the area is in the tiles (`water_<id>`)
  "pieces": {"file": "pieces.glb", ...the same},     // only when the area has loose pieces
  "fenceRuns": ..., "railRuns": ..., "linings": ..., "closures": ..., "poleWires": ..., "ramps": ..., "arenas": ...,
  "tracks": ..., "shortcuts": ...,     // an area's extras of these names, whole, in world metres
  "design": {"file": "<name>.design.json"}             // the area itself, the JSON the Room Creator opens
}
```

- `time`, `timeOfDay` and every `times` are only there when the design has a
  time of day set. A design with none has one file a tile.
- What runs on from tile to tile is whole in the map file, in world metres, as an
  area's extras have it: `fenceRuns` (a run's panels in order, with their
  neighbours), `linings`, `closures`, `poleWires`, `ramps`, `arenas`, `tracks`,
  `shortcuts`. Each is left out when the area has none.
- `railRuns` in the map has every run but not its `sections` (a tile has its own),
  and the `kinds` and `pieces` there are once (`EXPORTS.md`, Guardrails that break).
- `pieces.glb` is the loose pieces that fences, closed roads, guardrails and arena
  walls leave (the hidden nodes `fence_pieces`, `closure_pieces`, `rail_pieces`
  and `arena_pieces` of an area's file): once for the
  world, never in a tile. A game copies a piece from it. Its extras' `pieces` has
  each piece's data by its node's name.
- The design is not in any tile: it is the file `design` names, beside the map.

- A far tile's and a far block's `pictures` are only those its meshes draw with
  (often none: its colours are in its corners).
- `far` and each entry of `times` have a `pictures` list of their own when they
  use a picture the tile's list doesn't have.
- `skidMarks` is only here: a tile's `extras` leave it out, like `roads`, but keep
  `skidTerrain: {grounds, sets, grid}` beside their `terrain` (an area's
  `skidMarks.terrain`, in the tile's own squares).
- The keys of `times` are the names in `timeOfDay.looks`, and `dawn.lightsoff`. The
  time a file itself shows has no entry.
- `roads` is one network. A lane's `points` run on across tiles without a
  break: there is no join to make and no end at an edge. `open` ends are only
  where a road leaves the whole world.
- Dawn's lights-off version is one more entry in `times`: `dawn.lightsoff`.

## A tile

An ordinary .glb, with the same nodes, materials and extras as an area's, but:

- Its `images` have a `uri` (`../pictures/<hash>.png`, from the tile's own
  folder) in place of a `bufferView`: plain glTF 2.0. `<hash>` is of the
  picture's bytes, so one name is always one picture.
- What runs over an edge (land, roads, lines, kerbs, water, long
  bridges) is cut on it. Things (objects, buildings, signs) are whole in the
  tile their middle is in, and only there.
- A tile's street node has the data (`extras.streets`) of the streets in that
  tile only (the map file's `tiles[].streets`), each street's line whole; the
  map file's `roads` has every road.
- In the Clean look a tile's streets hold only the corners they need
  (`EXPORTS.md`, Light streets), the same ones at every time of day. Every
  corner on a tile's edge stays, so tiles meet corner for corner.
- A guardrail and a bridge's parapet are not cut: each section is whole in the
  tile its middle is in (its triangles, its posts and its entry in `railRuns`),
  even where it runs a little over the edge. A run's sections go on in the next
  tile: `prev` and `next` name them there too.
- `terrain_edge` banks are only on the world's outside, never on a shared edge.
- `extras` has the area's lists for what is in this tile, in the tile's own
  metres, with `tile: {id, column, row}`. Not `roads`: the map file has them.
  In full: `kind: "worldTile"`, `tile`, `tileSize`, `at` (the tile's place in the
  world), `size` and `bounds` (the tile's own metres), `triangles`, `vertices`,
  the pictures' sizes, `time`, `light`, `lightPools`, `terrain` (the tile's own
  squares of the land's grid: `grid`, `from` its first point in the world's grid,
  `spacing`, `origin`), `skidTerrain`, `weather` (its own puddles and wet-shine
  nodes, and `file`: the wet weather file they are in) and, for what it holds,
  `breakables`, `ramps`, `linings`, `waters`, `fenceRuns: {runs}`,
  `closures: {closures}`, `railRuns: {runs}`, `poleWires`, `marks`.
- An entry of a list is in the tile that has its node. An entry with parts in
  several tiles (a fence run's panels, a lining's spans, a closure's pieces) is in
  each of them, with only that tile's parts. Their places (`at`, `foot`, `lip`,
  `from`, `to`, `line`) are in the tile's own metres. `breakables` are as the
  area has them: their pieces' places are already their node's own.
- A node's own extras that are places are in the tile's metres too: a puddle's
  `centre`, a street's `line`, a path's `points` and `mouths`, a water's
  `outline`, a building's doors' `position`. Counts of cells (`cell`, a street's
  `points`) are the world's.
- `COLOR_0` is never shared between two meshes of a tile: every mesh has its own
  list, so `replace` is always one list for one mesh. `POSITION`, `NORMAL`,
  `TEXCOORD_0` and indices are shared where equal, as in an area's file.
- On an edge a zero may be `-0.0` on one side and `0.0` on the other (in a
  normal): equal as numbers, not as bits.
- Where the edge of a lamp's pool of light runs along a tile's edge, the
  triangles on one side are in the ground's lit twin (`<node>_lit`, material
  `...~lit`) and those on the other in the ground itself, as they are inside an
  area: the same points, normals and picture places, each side in its own
  material's colours.
- A surface that stops on a tile's edge in the area (a kerb's end face, the join
  of two grounds' meshes) stops there in the tiles: nothing is added to close it.
- Ids are the world's: an id is the same in every file that names it.

## Another time's file

A .glb with no nodes. Its buffer holds only the lists that differ. In `extras`:

```
{"tile": "2_1", "time": "dusk", "base": "2_1.glb", "lightsOn": true,
 "replace": [{"accessor": 14, "with": 0}, ...],
 "set": [["/nodes/31/extras/flags/on", true], ...]}
```

- `replace`: accessor `accessor` of the tile's own .glb takes the data of
  accessor `with` of this file. Same count and type: nearly always `COLOR_0`.
- Two meshes share a colour list in a tile only when they are equal at EVERY time
  (else `replace` could not tell them apart).
- `set`: a JSON Pointer into the tile's own glTF JSON, and its new value.
  `null` as the value takes an object's member away (nothing is ever set to
  JSON null). An index equal to the array's length adds to it; an array that gets
  shorter is set whole. A light that switches shows as entries on its nodes'
  `extras.visible` / `KHR_node_visibility`.
- Tile + this = that time's full file, value for value (a test holds it to that).
- To blend two times, mix the two `COLOR_0` lists per vertex, and mix the map
  file's `timeOfDay` numbers, as an area already does.

## One mesh for a material

In a tile, the plain meshes that share a material are one mesh: node
`merged_<n>` under the root (`extras: {merged: true, material, nodes}`), its
corners in the tile's own metres, the same triangles with the very same
`COLOR_0`, picture places and normals. The file's `extras.merged` lists these
nodes. A node whose mesh went into one is still there, with its name, place
and children, no mesh, and `extras.mergedInto: "merged_<n>"`.

Never merged, so a game can still find, switch, move or order them:

- a mesh whose node has extras of its own: a ground layer (the land, streets,
  road paint, water, shadows), a lit twin, a glow part and its dark copy, a halo,
  a building's lit windows and screens, a door, a look of an object;
- anything hidden, or under a node with such data;
- everything under a node that one of the tile's lists names (`breakables`,
  `ramps`, `linings`, `marks`, ...);
- everything under an object that has `logic`, a `switch`, `flags` or `states`
  (a lamp, a tree with two looks);
- a mesh in a see-through material, and a material's only mesh.

So what merges is mostly buildings' walls and roofs and plain props. A tile is
merged the same way at every time, so its time files fit it. An object or a
building whose meshes were merged cannot be moved or hidden on its own:
`exportRoomWorld(..., merge: false)` (the tool: `MERGE=false`) keeps every mesh on
its own node, as an area's file has them.

## A tile's wet weather file: `tiles/<col>_<row>.wet.glb`

A street's wet film (`<street>_shine`) and the puddles (`puddle_<n>` with its
mirror) are not in the tile's own file: they are in this one beside it, so a
game with no rain never loads them. A tile with no street has none.

- An ordinary .glb at the same place as its tile (`extras.kind:
  "worldTileWeather"`, `weather: "wet"`, `base: "<id>.glb"`, `tile`, `at`,
  `tileSize`; `wet`: the same list as the tile's `weather`). Put it under the
  same parent as the tile; its nodes are the very nodes an area's file has, with
  the same names, places, extras and colours, hidden or shown as the area was
  exported (`extras.visible: false` when it was dry). A node over a wet part (a
  group) is in both files under the same name, empty in this one.
- The tile's `extras.weather` still lists the nodes (`puddles`, `shine`) and has
  `file: "<id>.wet.glb"`. The dry and wet road materials (`extras.dry`, `wet` on
  a street's node, `weather.wetMaterials`) stay in the tile's own file: they are
  only names and pictures.
- In the map, the tile's entry has `weather: {wet: {file, bytes, triangles,
  pictures, times: {<time>: {file, bytes}}}}`. `triangles` counts them all,
  shown or not.
- Its time files (`<id>.wet.<time>.glb`) are exactly a tile's time files, with
  `base: "<id>.wet.glb"`: the same reader.
- Tile + wet file = the tile with everything in one, node for node and list for
  list, at every time (a test holds it to that). `exportRoomWorld(...,
  weatherApart: false)` writes that one file instead.
- Snow is not a look inside a tile: an area is exported snowy or not (the design's
  `snow`), and a tile of a snowy world is snowy.

## The light versions

Two levels, both made from the tiles themselves; which distance each is drawn
at is the game's choice. What they are meant for: a tile at full detail up to
about 100 to 150 m, its far tile from there to about 400 m, the far blocks
beyond.

### A far tile: `tiles/<col>_<row>.far.glb`

- Same place as its tile (put it at the tile's `at`). About 1,500 triangles at
  most: its buildings, woods and lit windows always have a third of that, so a
  tile whose land and roads fill it (a wide tile has many edge points) goes up
  to 2,000.
- Two draws at most (three where a race track passes): node `far` (material `objects`: no picture, only
  `COLOR_0`: each corner's baked colour as the tile has it, light clamped
  the same way, times the mean colour of the picture it had) and
  `far_windows` (the buildings' lit windows, the same glow node pair, materials
  and `litWhen` as in a tile: lit and `far_windows_off`). `far`'s
  `extras.land` is how many of its first triangles are the land.
- The land: a grid a twelfth of the tile wide (8 m in a 96 m tile), and on the
  tile's four edges **every ground point of the full tile (land and streets),
  at the same height**.
  So a far tile meets a full tile and another far tile with no gap and no
  T-shaped crack, and needs no skirt. A top of the land near a grid point is
  kept at its true place and height: the skyline is the tile's own.
- Roads: ribbons (carriageway and pavements) a point every 8 m, 0.1 m over
  their true height and never under the far land; a raised road has sides.
  The land under a road is let down 0.4 m so the ribbon is what shows. Road
  paint, kerbs, rails and crossings are left out.
- A mountain road's wall that is painted or has a mural on it: its big faces
  in its paint, each mural as its colours at a point every two to four metres
  (EXPORTS.md, Murals on a road's walls), over the tile's triangles (about
  50 to 100 for 50 m of wall). Bare walls and rock are left out: the land
  slopes there. The far blocks have none.
- Water: its own surface, coarser. Buildings, trees and other things 2.5 m
  high or more: plain masses (boxes one on another, their sides' and top's
  mean colours). Trees near each other become one mass when there are too
  many (as wide as their crowns together, not as the ground between them); the
  smallest things are left out first. Lit windows have up to two fifths of the
  things' triangles: when a tile has more, each building shows the same share
  of its own, spread evenly, so a tower is lit at night with fewer windows
  than in the full tile. Lamps, signs, fences,
  shadows, puddles and marks are left out.
- Its light is baked as in the tile, with the same lamps, so colours change
  over with no jump by day; at night a lamp's pool shows only as far as the
  coarse points catch it and no brighter than the ground's own picture (the
  full tile's `_lit` twins can go past that).
- Race tracks: node `far_track` (material `trackfar`: no picture, unlit, its
  light in `COLOR_0`), over the tile's own triangles, a point about every 8 m.
  On the ground: the road's surface (0.1 m up, never under the far land), its
  kerbs or edge lines as a strip each side. In the sky: the deck as a plain
  slab with its two lit edges, its pylons, masts, balloons and clouds as plain
  bodies. Both: solid barriers as a plain strip each side, the start gantry as
  boxes. Its colours are the tile's own at each time. Marker posts, chevron
  boards, boost pads, the start line and grid, and ropes are left out.
- Times: `far.times`, files like a tile's (`replace` and `set`).

### A far block: `far/<col>_<row>.glb`

```
"farBlocks": [{
  "id": "0_0", "file": "far/0_0.glb", "bytes": n, "triangles": n,
  "at": [x, 0, z],                 // the block's own zero, world metres
  "tiles": ["0_0", "1_0", ...],    // the tiles it covers (only tiles that exist)
  "pictures": [...],
  "times": {"dusk": {"file": "far/0_0.dusk.glb", "bytes": n, "triangles": n, "pictures": [...]}, ...}
}]
```

- 4 x 4 tiles (fewer at the world's far sides), about 2,000 triangles (things
  and windows as in a far tile, so 2,667 at most), the
  same two nodes as a far tile. `times[..].triangles` is the block's count at
  that time; `pictures` there are only those the block's own list lacks.
- The land: a grid a third of a tile wide (32 m with 96 m tiles). Its edge
  points are shared by the block next to it; all round hangs a skirt down
  past the lowest land near it, so there is no gap against a far tile either
  (seen from the far tile's side, which is where the camera is). A top of the
  land is kept at its true place and height.
- Roads: one ribbon each, a point every 16 m, 0.4 m up and never under the
  block's land; raised roads keep their height and have sides. The biggest
  buildings as masses with their lit windows; trees only as woods (three or
  more in a 32 m square, one mass).
- Its lamps' light is baked in as in its tiles, at every time of day: on the
  walls as in a far tile; on the land and the roads, whose corners are 16 m
  apart or more, the mean of the light round each corner (a soft glow where
  there are lamps, no round pools). A road is the colour of its carriageway,
  without its pavements. `extras` has no `lightPools`.
- Race tracks: `far_track` as in a far tile, a point about every 16 m, 0.4 m
  up; no strips along the road's edges, no balloons or clouds.
- Show a block until every one of its tiles (far or full) is ready, then
  change them all at once.

## Exporting part of a world

`exportRoomWorld` (tool: `tool/world_export_test.dart`):

- A world past 100 m is never built whole: each tile's own square is built and
  written, one after another, so memory is one tile's.
- **Some tiles again** (`only`; the tool's `TILES=2_1,3_1` or
  `RECT=x0,z0,x1,z1` in the world's metres), into a folder that has the whole
  world: only those tiles, their times' files, their far files and the far
  blocks they are in are written, then the map, whole: every list of the map
  (roads, skid marks, fence runs, tracks, shortcuts...) is worked out from the
  area as it now is, and the other tiles' entries are kept as they were. The
  result is the changed area exported whole, file for file (a test holds it to
  that), but for pictures no tile uses any more, which stay in the folder
  unnamed. Name every tile the change reaches: a lamp lights the ground up to
  four times its range away, a road's ribbon is in every far tile it crosses.
  `backdrop`, `sky` and `pieces` are written again when tile `0_0` is named.
- **Several runs at once** (`part: (k, n)`; the tool's `PART=1/3`, `2/3`,
  `3/3`): each run exports its share of the tiles (whole far blocks) into the
  same folder and writes no map; a last run (`join`; `JOIN=1`) makes the map.
  The files are those of one run, byte for byte (a test holds it to that).
- What the runs leave for each other is in `work/`: each tile's and block's
  entry of the map, and what each tile's far version was made from.
