# The world's files (settled with Duke, 2026-12-29)

What the Room Creator will export for a big outdoor world, and what the game reads. When
EXPORTS.md gets its own section for this, that one counts.

    <name>.world.json              the map file
    pictures/<hash>.png            every picture, once
    tiles/<col>_<row>.glb          a tile
    tiles/<col>_<row>.<time>.glb   only what that time changes
    tiles/<col>_<row>.far.glb      the light version
    tiles/<col>_<row>.far.<time>.glb

- Metres, +Y up, the world's middle at (0,0,0), columns along +X, rows along +Z.
  `tileSize` is 96 by default: read it, never assume it. A tile's own zero is its middle at
  height 0; it stands at its `at`, unturned. Worlds may grow to about 2 km a side.
- **Map file:** `{kind: "world", version: 1, name, size: [w, d], tileSize, columns, rows,
  heights: [lo, hi], time, timeOfDay (as an area's extras), pictures: {"<hash>.png": {size,
  bytes}}, tiles: [...], roads: [...], backdrop: {file}, sky: {file}}`.
- **A tile's entry:** `{id: "2_1", column, row, at: [x, 0, z], box: {min, max} (world
  metres; things may stick out over the edge), file, bytes, triangles, times: {dusk: {file,
  bytes}, ..., "dawn.lightsoff": {...}}, far: {file, bytes, triangles} (left out when there
  is none), pictures: [...], streets: [ids], neighbours: {left, right, back, front}}`.
- **roads:** one network for the whole world in world metres, shaped as `extras.roads`.
  Lanes run on across tiles; an `open` end is only where a road leaves the world.
- **A tile** is a .glb like an area's, but its images have a `uri`
  `../pictures/<hash>.png`. Land, roads, lines, rails and water are cut on the edge;
  objects and buildings are whole, only in the tile their middle is in. `terrain_edge` only
  on the world's outside. Extras as an area's for what is in the tile, in tile metres, plus
  `tile: {id, column, row}`, without `roads`. Backdrop and sky are once for the world.
- **Another time's file** is a .glb without nodes; extras `{tile, time, base, lightsOn,
  replace: [{accessor, with}], set: [[jsonPointer, value], ...]}`. `replace`: that accessor
  of the tile takes the data of accessor `with` in this file (nearly always COLOR_0, same
  count and type). `set`: a JSON Pointer into the tile's glTF JSON and its new value; null
  removes the member. Tile + this = that time's full file exactly.
- **Far tiles** have the same edges, about 5k triangles or less, and times the same way.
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
