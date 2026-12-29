# World files (a big outdoor world, cut into tiles)

One outdoor design, from 100 m up to about 2 km a side, exported as a folder a
game streams:

```
<name>.world.json              the map file
pictures/<hash>.png            every picture, once
tiles/<col>_<row>.glb          a tile, full detail, at the time the map was exported at
tiles/<col>_<row>.<time>.glb   only what another time changes in that tile
tiles/<col>_<row>.far.glb      the light version for the distance (may come later: see `far`)
```

Every tile is cut from the one world. So both sides of an edge hold the same
points, normals, colours and ground pictures, and nothing has to be matched.

## Places

- Metres, +Y up. The world's middle is (0, 0, 0). Columns go along +X, rows
  along +Z, from 0 at the lowest X and Z.
- `tileSize` is 96 by default (whole blocks of the land's 8 m chunks). Read it
  from the file; never assume it.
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
    "far": {"file": "tiles/2_1.far.glb", "bytes": n, "triangles": n},   // left out when there is none
    "pictures": ["<hash>.png", ...],
    "streets": ["<id>", ...], "neighbours": {"left": "1_1", "right": "3_1", "back": "2_0", "front": "2_2"}
  }],
  "roads": [...],                      // an area's extras.roads, for the whole world, in world metres
  "skidMarks": {...},                  // an area's extras.skidMarks, once for the world, without `terrain`; each set has `file: "<hash>.png"` (in pictures/) in place of `suffix`
  // once for the world, never per tile; the sky file's extras keep `skyThings`
  "backdrop": {"file": "backdrop.glb", "bytes": n, "triangles": n, "pictures": [...], "times": {"dusk": {"file": ..., "bytes": n}, ...}},
  "sky": {"file": "sky.glb", ...the same}
}
```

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
- What runs over an edge (land, roads, lines, kerbs, rails, water, long
  bridges) is cut on it. Things (objects, buildings, signs) are whole in the
  tile their middle is in, and only there.
- In the Clean look a tile's streets hold only the corners they need
  (`EXPORTS.md`, Light streets), the same ones at every time of day. Every
  corner on a tile's edge stays, so tiles meet corner for corner.
- `terrain_edge` banks are only on the world's outside, never on a shared edge.
- `extras` has the area's lists for what is in this tile, in the tile's own
  metres, with `tile: {id, column, row}`. Not `roads`: the map file has them.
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

## The light version

Same place and edges as its tile: land, roads and building shapes only, a few
thousand triangles, pictures from the same folder, its own `COLOR_0`, and its
times beside it the same way (`2_1.far.dusk.glb`).
