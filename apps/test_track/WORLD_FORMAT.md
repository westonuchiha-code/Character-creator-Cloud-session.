# The world's files (settled with Duke, 2026-12-29)

What the Room Creator exports for a big outdoor world, and what the game reads of it. The
exporter's own description, `packages/room_kit/WORLD_FORMAT.md`, counts wherever the two
differ; this one says what the game does with each part. Both were compared line by line
with real folders on 2026-12-29 (Town streets, 32 m and 96 m tiles).

    <name>.world.json              the map file
    pictures/<hash>.png            every picture, once
    tiles/<col>_<row>.glb          a tile
    tiles/<col>_<row>.<time>.glb   only what that time changes
    tiles/<col>_<row>.wet.glb      its wet films and puddles, and .wet.<time>.glb (not loaded)
    tiles/<col>_<row>.far.glb      the light version
    tiles/<col>_<row>.far.<time>.glb
    far/<col>_<row>.glb            a far block (4 x 4 tiles), and .<time>.glb
    backdrop.glb, sky.glb          once for the world, and their times'
    pieces.glb                     loose fence and closure pieces (only when there are any)
    <name>.design.json             the area itself; work/ is the exporter's own, never shipped

- Metres, +Y up, the world's middle at (0,0,0), columns along +X, rows along +Z.
  `tileSize` is 96 by default: read it, never assume it. A tile's own zero is its middle at
  height 0; it stands at its `at`, unturned. Worlds go from 100 m to 3072 m a side.
- **Map file:** `{kind: "world", version: 1, name, size: [w, d], tileSize, columns, rows,
  heights: [lo, hi], time, timeOfDay (as an area's extras), pictures: {"<hash>.png": {size,
  bytes}}, tiles: [...], roads: [...], backdrop: {file}, sky: {file}}`.
- **A tile's entry:** `{id: "2_1", column, row, at: [x, 0, z], box: {min, max} (world
  metres; things may stick out over the edge), file, bytes, triangles, times: {dusk: {file,
  bytes}, ..., "dawn.lightsoff": {...}}, far: {file, bytes, triangles, pictures, times} (left
  out when there is none), weather: {wet: {file, bytes, triangles, pictures, times}} (a tile
  with a street or a puddle; skipped), pictures: [...], streets: [ids], neighbours: {left, right, back, front}}`.
- **roads:** one network for the whole world in world metres, shaped as `extras.roads`.
  Lanes run on across tiles; an `open` end is only where a road leaves the world.
- **A tile** is a .glb like an area's, but its images have a `uri`
  `../pictures/<hash>.png`. Land, roads, lines, rails and water are cut on the edge;
  objects and buildings are whole, only in the tile their middle is in. `terrain_edge` only
  on the world's outside. Extras as an area's for what is in the tile, in tile metres, with
  `kind: "worldTile"` and `tile: {id, column, row}`, without `roads`. Backdrop and sky are
  once for the world.
- **Joined meshes:** a tile's plain meshes of one material are one node `merged_<n>`
  (`extras.merged` lists them); the nodes they came from keep name, place, children and
  extras (`solids` among them) and have `mergedInto` in place of a mesh. The game draws the
  joined ones and hits the `solids`.
- **How far a tile reaches** is its `box`, and only that: the game takes the largest from
  all the `box`es when a world opens and never assumes one tile.
- **A bridge's `parapets`** (in `roads[].bridges[]`) may be several runs a side, each its
  own wall. Lists the game does not know (`railRuns`...) are left alone.
- **Another time's file** is a .glb without nodes; extras `{tile, time, base, lightsOn,
  replace: [{accessor, with}], set: [[jsonPointer, value], ...]}`. `replace`: that accessor
  of the tile takes the data of accessor `with` in this file (nearly always COLOR_0, same
  count and type). `set`: a JSON Pointer into the tile's glTF JSON and its new value; null
  removes the member. Tile + this = that time's full file exactly.
- **Far tiles** have the same edges, about 1,500 triangles (2,000 at most), two draws
  (`far` and its lit windows), and times the same way.
- **Pictures of a far tile or a time** (added 2026-12-29): `far` and each entry in `times`
  have a `pictures` list of their own when they use pictures the tile's own list lacks.
- **skidMarks** (added 2026-12-29): once in the map file, shaped as an area's
  `extras.skidMarks`, its pictures in `pictures/`; tiles leave it out, like `roads`.
- **Settled while the reader was built (2026-12-29, agreed by both sides):**
  1. In a tile a list is shared between two meshes only when their lists are equal at
     every time (COLOR_0 is simply never shared), so `replace` can always tell them apart.
  2. `backdrop` and `sky` are entries like a tile's `far`: `{file, bytes, triangles, times:
     {dusk: {file, bytes}, ...}, pictures}`, their times in the same replace/set form. The
     sky's file keeps `skyThings` in its extras, the backdrop's `backdrop`.
  3. A skid mark set in the map's `skidMarks.sets` has `file: "<hash>.png"` (in
     `pictures/`, listed in the map's `pictures`) instead of an area's `suffix`.
  4. `set`: a pointer whose last part is a list's index one past its end adds; a list that
     gets shorter is set whole at its own pointer; null removes an object's member (nothing
     is ever set to JSON null). The lights that switch are found by the `set` entries on a
     node's `extras.visible` / `KHR_node_visibility`.
  5. An area's `skidMarks.terrain` (`grounds`, `sets`, `grid`) is per tile: the map's
     `skidMarks` has everything but `terrain`, and each tile's extras keep it as
     `skidTerrain`, beside its `terrain`.
  The keys of a tile's `times` are the map's `timeOfDay.looks[].name`, plus
  `<name>.lightsoff` for a time whose lights come both ways; the time the tiles' own files
  are at (`time`) has no entry.
- **From the exporter, once it wrote real folders (2026-12-29):**
  - The map file also carries `fenceRuns`, `linings`, `closures`, `poleWires`, `ramps`,
    `tracks` and `shortcuts`, whole and in world metres, like `roads`.
  - `pieces: {file: "pieces.glb"}` is in the map file once when the area has loose fence
    or closure pieces to copy; the design comes once beside the map as `design: {file}`,
    not in the tiles (both optional).
  - Positions in a tile's extras and nodes are in the tile's own metres.
  - `times`, `time` and `timeOfDay` are only there when the design has a time set.
  - `far` may be missing from an older folder's tiles. `tileSize` varies (32 in one sample).
- **What the game does with those:** a tile's walls come from its own meshes plus the
  map's `roads[].rails` and `tracks[].barriers`; without `timeOfDay` the clock changes
  nothing; a tile without `far` is kept in full a set distance round the car and the fog
  closes in to it (`WorldBudgets.noFarRadius`). The map's `skidMarks.materials` should
  not say what `floor` is (each tile's own `floor` finish decides through `grounds`).
- **How distance looks in the files (settled 2026-12-29; all of it optional):**
  - Near: the tiles in full.
  - Farther: `tiles/<c>_<r>.far.glb`, about 1,500 triangles, one draw plus one for
    lit windows, no pictures, colours in the points. Its edge points are exactly the full
    tile's (no gap beside a full tile); its colours are the full tile's average. Time
    files in the same replace/set form.
  - Beyond about 400 m: `far/<c>_<r>.glb`, one file for a block of 4 x 4 tiles, 1,000 to
    2,000 triangles, listed in the map file with the tiles it covers. As the game reads
    it: `farBlocks: [{id, file, bytes, triangles, at: [x, 0, z] (the block's own zero in
    world metres; its tiles' middle when left out), tiles: [ids], times: {...},
    pictures: [...]}]`.
  - A block shows only while none of its tiles is nearer than the far-tile distance;
    otherwise its tiles show, all sixteen, changed over in one frame. The game picks the distances
    (`WorldBudgets`: `nearRadius`, `farRadius`, `blockRadius`, `noFarRadius`).
- **What the exporter's own copy has wrong or leaves out** (read against real folders,
  2026-12-29; EXPORT_ISSUES.md 27 to 30):
  - A far tile's and a far block's `pictures`: it says only pictures the tile's list lacks,
    and that `far` has no picture. In the files each lists three or four pictures by day
    that nothing drawn there uses (materials `floor`, `walls`, `ceiling`, `glass` left in).
  - It does not say that a far tile's extras are `kind: "worldFarTile"`, nor that the map
    has `look`, `units`, `up` and `forward`.
  - "A tile with no street has none" (a wet file) is so; that a time without a change has no
    entry in `times` is not said (the game takes the tile as it is then).
