def ed(p,rs):
    s=open(p).read()
    for a,b in rs:
        assert s.count(a)>=1,(p,a[:80])
        s=s.replace(a,b,1)
    open(p,'w').write(s)
ed('ARCHITECTURE.md',[
('''are ground (more than one at a place: a wheel finds the highest one not
above it, so a bridge and the road under it both work); guardrails and
track barriers are walls from the export's own collision lines; bridge
parapets and piers, the gantry, buildings and objects that do not break
are walls taken from their meshes; a deck's underside is a ceiling.''','''are ground (more than one at a place: a wheel finds the highest one not
above it, so a bridge and the road under it both work), and so is a ramp to
jump (`extras.ramps`); guardrails, track barriers and bridge parapets (each
run of `parapets`, as many a side as there are) are walls from the export's
own collision lines; buildings and objects that do not break are walls from
the export's own simple shapes (`solids`: never their meshes, which a
world's tile joins with others'; one without `solids` stops nothing);
piers, a deck's sides, the gantry and fences are walls taken from their
meshes; a deck's underside is a ceiling.'''),
('''(areas also per 50 m square)''','''(areas also per 50 m square, but the sky and the backdrop, which stand all
   round, whole: the sky follows the camera)'''),
('''in till then). A thing may reach one tile over, not two.''','''in till then). A thing may reach any number of tiles over: which
tiles reach each square is worked out from every `box` as the map opens
(`WorldMap.overCell`, `tilesOver`), so nothing assumes one.

**What a tile's folder has that is not loaded.** The wet films and puddles
(`tiles/<id>.wet.glb` and its times, under the tile's `weather.wet`): the
game has no rain, so nothing asks for them. A game with rain loads one at
its tile's place as another file, with the same time reader. Meshes joined
over things (`merged_<n>`) are drawn as any mesh; the nodes they came from
keep their `solids`, which is all the driving reads of them.'''),
('''version, or its far block, stays in its place: there is never a hole.''','''version, or its far block, stays in its place: there is never a hole. A
far block and its tiles are never shown together: all sixteen change over
in the same frame, once each of them has something to show.'''),
])
ed('WORLD_FORMAT.md',[
('''# The world's files (settled with Duke, 2026-12-29)

What the Room Creator will export for a big outdoor world, and what the game reads. When
EXPORTS.md gets its own section for this, that one counts.
''','''# The world's files (settled with Duke, 2026-12-29)

What the Room Creator exports for a big outdoor world, and what the game reads of it. The
exporter's own description, `packages/room_kit/WORLD_FORMAT.md`, counts wherever the two
differ; this one says what the game does with each part. Both were compared line by line
with real folders on 2026-12-29 (Town streets, 32 m and 96 m tiles).
'''),
('''    tiles/<col>_<row>.far.glb      the light version
    tiles/<col>_<row>.far.<time>.glb
''','''    tiles/<col>_<row>.wet.glb      its wet films and puddles, and .wet.<time>.glb (not loaded)
    tiles/<col>_<row>.far.glb      the light version
    tiles/<col>_<row>.far.<time>.glb
    far/<col>_<row>.glb            a far block (4 x 4 tiles), and .<time>.glb
    backdrop.glb, sky.glb          once for the world, and their times'
    pieces.glb                     loose fence and closure pieces (only when there are any)
    <name>.design.json             the area itself; work/ is the exporter's own, never shipped
'''),
('''height 0; it stands at its `at`, unturned. Worlds may grow to about 2 km a side.''','''height 0; it stands at its `at`, unturned. Worlds go from 100 m to 3072 m a side.'''),
('''  bytes}, ..., "dawn.lightsoff": {...}}, far: {file, bytes, triangles} (left out when there
  is none), pictures: [...],''','''  bytes}, ..., "dawn.lightsoff": {...}}, far: {file, bytes, triangles, pictures, times} (left
  out when there is none), weather: {wet: {file, bytes, triangles, pictures, times}} (a tile
  with a street or a puddle; skipped), pictures: [...],'''),
('''  on the world's outside. Extras as an area's for what is in the tile, in tile metres, plus
  `tile: {id, column, row}`, without `roads`. Backdrop and sky are once for the world.''','''  on the world's outside. Extras as an area's for what is in the tile, in tile metres, with
  `kind: "worldTile"` and `tile: {id, column, row}`, without `roads`. Backdrop and sky are
  once for the world.
- **Joined meshes:** a tile's plain meshes of one material are one node `merged_<n>`
  (`extras.merged` lists them); the nodes they came from keep name, place, children and
  extras (`solids` among them) and have `mergedInto` in place of a mesh. The game draws the
  joined ones and hits the `solids`.
- **How far a tile reaches** is its `box`, and only that: the game takes the largest from
  all the `box`es when a world opens and never assumes one tile.
- **A bridge's `parapets`** (in `roads[].bridges[]`) may be several runs a side, each its
  own wall. Lists the game does not know (`railRuns`...) are left alone.'''),
('''- **Far tiles** have the same edges, about 5k triangles or less, and times the same way.
''','''- **Far tiles** have the same edges, about 1,500 triangles (2,000 at most), two draws
  (`far` and its lit windows), and times the same way.
'''),
('''  - `far` may be missing from every tile. `tileSize` varies (the first real sample: 32).
''','''  - `far` may be missing from an older folder's tiles. `tileSize` varies (32 in one sample).
'''),
('''  - Farther: `tiles/<c>_<r>.far.glb`, about 300 to 1,500 triangles, one draw plus one for
    lit windows,''','''  - Farther: `tiles/<c>_<r>.far.glb`, about 1,500 triangles, one draw plus one for
    lit windows,'''),
('''    otherwise its tiles show, all sixteen. The game picks''','''    otherwise its tiles show, all sixteen, changed over in one frame. The game picks'''),
])
s=open('WORLD_FORMAT.md').read(); a=s.index("- **Against the exporter's own description**")
s=s[:a]+'''- **What the exporter's own copy has wrong or leaves out** (read against real folders,
  2026-12-29; EXPORT_ISSUES.md 27 to 30):
  - A far tile's and a far block's `pictures`: it says only pictures the tile's list lacks,
    and that `far` has no picture. In the files each lists three or four pictures by day
    that nothing drawn there uses (materials `floor`, `walls`, `ceiling`, `glass` left in).
  - It does not say that a far tile's extras are `kind: "worldFarTile"`, nor that the map
    has `look`, `units`, `up` and `forward`.
  - "A tile with no street has none" (a wet file) is so; that a time without a change has no
    entry in `times` is not said (the game takes the tile as it is then).
'''
open('WORLD_FORMAT.md','w').write(s)
s=open('EXPORT_ISSUES.md').read()
for a,b in [
 ('2. **Bridge parapets have no collision line.**','2. (FIXED in main 37926af5: `parapets`; read by the game.) **Bridge parapets have no collision line.**'),
 ('6. **Buildings and solid objects have no simple collision shape**','6. (FIXED in main 37926af5: `solids`; read by the game. See 27.) **Buildings and solid objects have no simple collision shape**'),
 ('14. **`trail_smoke.png` is one row','14. (FIXED: two rows.) **`trail_smoke.png` is one row'),
 ('15. **Soft pictures come out grey','15. (FIXED in engine3d; the game\'s `_straight` is gone.) **Soft pictures come out grey'),
 ('16. **A stick\'s dead zone','16. (FIXED: `stickDeadZone`; the game sets 0.13.) **A stick\'s dead zone'),
 ]:
    assert a in s,a; s=s.replace(a,b,1)
new='''## 2026-12-29 (the new main, 37926af5)
27. **Three objects' `solids` shut the road that runs through them**: `rdTunnelMouth`,
    `rdTunnelBore` (a way 8.9 m wide) and `inPipeBridge` (8.8 m). The road's whole width is
    inside a solid from the ground up. Example: `inPipeBridge` in The works, solid 1:
    outline x -6.19 to 6.19, z -0.32 to -0.14, `bottom` 0, `top` 5.667, where the mesh has
    only a leg at each end and pipes 5 m up. Cause: `packages/room_kit/lib/src/solids.dart`,
    `_layers` puts all of one connected mesh within the same half metre of height into one
    convex block, so both legs of an arch become a wall across it. Every catalogue object was
    checked at car height for a way at least 2.2 m wide that its mesh leaves open and its
    solids shut: these three, and 0.7 m and 0.4 m of the ways under `ntPalmLean` and
    `ntPalmTwin`, which do not matter. The game stops cars by `solids`, so no tunnel can be
    driven through until this is right.
28. **A far tile gives a flat-roofed building a pitched roof when something stands on it**
    (a water tank, AC units: all four buildings of Town streets). In
    `tiles/<id>.far.glb` the red building's sides stop at 6.1 m and its roof runs up to the
    tank's top at 8.7 m as a tent, where the full tile has a flat roof with a small tank.
    It is the one thing that visibly jumps when a far tile gives way to the full one.
29. **In a far block buildings and ground are not lit by the lamps, and it shows at dusk and
    at night**: mean colour of the walls by night #121721 in `far/0_0.night.glb` against
    #7A6854 in the far tile `tiles/2_2.far.night.glb` (dusk #393431 against #7D6048). A lit
    town's buildings go from tan to nearly black at the block's edge, about 420 m off. (The
    ground without pools is as WORLD_FORMAT.md says; the walls are what shows.)
30. **A far tile's and a far block's `pictures` name pictures nothing there draws with**
    (`floor`, `walls`, `ceiling`, `glass`: materials in the file that no mesh uses). A game
    that loads the list loads them for nothing; this game reads what the meshes use.
31. **`tool/world_export_test.dart` cannot be told the look**: it always writes the PS1 look
    (street squares of half a metre), though the lighter streets are the Clean look's. A
    `LOOK=clean` would do.

'''
a=s.index('## 2026-12-29 (the big world)'); s=s[:a]+new+s[a:]
open('EXPORT_ISSUES.md','w').write(s)
