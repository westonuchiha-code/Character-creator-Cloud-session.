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
