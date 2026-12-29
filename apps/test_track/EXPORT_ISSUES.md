# What the exports lack or get wrong (for the creator session)

Found by the racing game while reading the exports. The game never edits the
creators: these are fixed at the root there. Newest first.

## 2026-12-29 (the new main, 37926af5)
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

## 2026-12-29 (the big world)
17. **engine3d cannot send a mesh's colours alone, nor mix two colour sets itself**
    (`packages/engine3d/lib/src/gpu/gpu_renderer.dart`, `_GpuMesh`): a mesh goes to the
    graphics card once, whole, the first time it is drawn, keyed by the `Mesh` object;
    only skinned meshes are sent again. Day into night therefore makes a new `Mesh` for
    every recoloured piece and sends positions, normals and texture places again with
    the colours (12 floats a vertex for 1 that changed). Wanted, either: a second colour
    per vertex with one number for the scene (how far from one to the other), mixed on
    the card, which would make the time of day free; or a way to send only the colours.
18. **engine3d has no way to send a mesh or a picture to the card before it is drawn**,
    and no say in how much goes in one frame. The game draws new meshes tiny behind the
    camera first, so many vertices a frame (`lib/src/scene/world/warmer.dart`). Wanted:
    `GpuRenderer.upload(mesh, surface)` or a per-frame upload budget.
19. **engine3d keeps three copies of every still mesh in memory beside the card's**
    (`_GpuMesh.last`, `lastPositions`, `lastNormals`: 18 floats a vertex), which only
    skinned meshes need. In a world tile of 700,000 vertices that is 50 MB.
20. **See-through pieces are sorted on the UI thread every frame and drawn in runs**
    (`_drawClear`): every triangle of every see-through mesh in the scene is given a
    depth and sorted, and each run of triangles of one mesh is its own index buffer and
    one to three draws. A wet area (The works: its road's shine film, puddles, glass,
    halos) costs thousands of draws so: of 7,269 draws in one view of the stand-in,
    about 760 are the loader's own joined meshes and the rest are these runs. The cost
    grows with what is in view, whether it moved or not.
21. **A map-wide `skidMarks.materials` cannot say what `floor` is**: an area's `floor`
    material is each area's own ground finish (grass in Town streets, concrete in The
    works). The game ignores a `floor` entry in the map's skid marks and reads each
    tile's own `floor` finish through `grounds`.
22. **Flutter on Android can read a bundled file only on the UI thread, whole**
    (not an export): `rootBundle.load` does not work in a background isolate. The game
    copies the world out of the package into its cache on the first start and reads it
    from there in the background.
23. **The stand-in's samples do not meet beside their lanes**: The works has pavements
    with a 12 cm kerb where Town streets has none, its dock road ends at a tile's edge
    with no road beyond, and the land differs by up to 24 cm along shared edges. Lanes
    themselves join exactly (0.00 mm). A real world cut from one design has none of
    this; it is only how three separate samples sit side by side.

## 2026-12-23
1. **Every car has the same engine.** `gameData.engine` is `powerClass: economy`,
   `powerKw: 37` in all 9 stock cars, so power tells no car apart. Kei Truck / Kei Van
   and Roadster / Gullwing Coupe drive nearly alike because of it.
2. (FIXED in main 37926af5: `parapets`; read by the game.) **Bridge parapets have no collision line.** `extras.roads[].bridges[]` gives
   `deck.parapet: 0.9` but no points and no deck width (guardrails and track barriers
   have `points`). Example: `interchange.glb`, road `cross`, bridge `cross_0`. The game
   reads the concrete mesh instead.
3. **The road is cut away under painted lines, and EXPORTS.md "Streets" does not say
   so.** Example: `town_streets.glb`, street `north`, x 0.19 to 0.31 along its middle
   line. A reader that takes only `street: surface` nodes as road gets holes.
4. **A lane's first and last points lie on the area's edge and count as `full`.**
   Example: `town_streets.glb`, lane `south_b0`, first point z = 49.75: a car put there
   hangs off the area.
5. **Street meshes are heavy.** `road_network.glb` `street_ground_phAsphaltGrey` has
   50,794 triangles; `interchange.glb`'s has 44,892, about 13,000 of them with no area.
   Areas are 10-12 MB, about 1.6 MB of it pictures.
6. (FIXED in main 37926af5: `solids`; read by the game. See 27.) **Buildings and solid objects have no simple collision shape** (one `rect` a
   building). The game takes walls from the meshes: 4,292 pieces in Town streets.
7. **A lit brake lamp hardly looks brighter than an unlit one.** The lit nodes work and
   are shown (`light.tail.right` hidden, `light.tail.right.lit` shown), but in the
   material `car lit`'s picture the red only turns to a paler pink, so from behind the
   car braking is hard to see. All 9 cars; example `car_keiVan.glb`. Reverse lamps
   (`light.tail.*.rev.lit`) read well.
8. **Two streets of different asphalt meet in a stepped, patchwork edge.** Example:
   `interchange.glb`, nodes `street_ground_phAsphalt` and `street_ground_phAsphaltGrey`,
   where the slip roads (`nb_off`, `nb_on`, `sb_off`, `sb_on`) join `cross`, about
   x = -21 and 21, z = -3 to 3: the border goes in half-metre squares.
9. **Track guardrails: gaps at the joints on curves.** `track_circuit.glb`, node
   `track_circuit_barriers_tex_worn`: each length of rail is set out square to its own
   direction, so on a curve neighbours do not share corners (2 to 5 mm apart, e.g. at
   x 25.172, z 25.794 / 25.798) and what is behind shows through as thin lines, the red
   kerb for one.
10. **Large L-shaped flecks on the backs of guardrails.** The picture `tex:worn` is 32 px
    and is drawn big on the flat back of the rail, so its few specks read as repeated
    L shapes. Same file and node.
11. **Track chevron boards point away from the curve.** `track_circuit.glb`, in node
    `track_circuit_barriers_tex_worn`: from the start the track runs to -Z and turns
    right (toward +X), and the boards on its outside point left. By `_chevron` in
    room_kit's `track_build.dart` it is so on every curve: it takes the driver's right to
    be the board's left side, but its `across` already points to the driver's right.
12. **A fifth to a third of the triangles have no area,** in the street and terrain
    meshes: Town streets 16,417 of 97,277, Interchange 32,951 of 101,176, Road network
    23,964 of 116,587. The game drops them when it loads; the files carry them.
13. **The Kei Truck's bed is close over its rear tyres.** `car_keiTruck.glb`: a rear wheel
    rising more than about 11 cm comes through the bed's floor. The game draws no wheel
    higher than 10.5 cm for that.
14. (FIXED: two rows.) **`trail_smoke.png` is one row 4,608 pixels wide** (32 frames of 144). Graphics chips
    are only sure to take pictures up to 4,096; most phones take 8,192 or more, an old one
    may not show it. Two rows (the sidecar has `rows`) would do. The other tyre smoke
    sheets are 3,072 or less.
15. (FIXED in engine3d; the game's `_straight` is gone.) **Soft pictures come out grey on see-through surfaces** (engine3d, not an export):
    `Clear` multiplies a texture's colour by its alpha again, though decoded pictures are
    already so, and thin white smoke draws dark. The game gives the smoke its colours
    undimmed (`lib/src/scene/tyre_smoke.dart`, `_straight`).
16. (FIXED: `stickDeadZone`; the game sets 0.13.) **A stick's dead zone on the PC is a quarter of its way** (pad_input, not an export):
    `PadAxes.stick` drops the first 24% and cannot be told otherwise, so half a stick
    arrives as a third. On Android the game reads the stick itself, with 13%.
24. **A frame with more than about a megabyte of passing data grows memory for good**
    (engine3d on Flutter GPU, not an export). Flutter GPU's `HostBuffer`
    (`flutter_gpu/lib/src/buffer.dart`, `_allocateEmplacement`) takes a new 1,024,000-byte
    block each time a frame's data runs past a block, adds it to that frame's list and
    never uses it again: the next time round the same frame starts at its first block and
    adds another. engine3d's `_HostRing` keeps one such buffer for good. Measured without
    engine3d: 7,000 emplacements of 96 bytes a frame (1.8 MB with the 256-byte alignment)
    grow the allocator by 1 MB a frame, 2.8 MB a frame by 2 MB a frame; 28 KB a frame by
    nothing. engine3d passes it with see-through pieces (issue 20): each run of
    `_drawClear` is its own index data and 1 to 3 draws of 256 bytes of uniforms. In the
    stand-in (test runner, software card, every frame read back): 305 draws without the
    see-through pieces: 0.00 MB a frame over 80 frames; the same view with them, 7,400
    draws: 2 to 3 MB a frame standing still; driving into the evening, 3,840 see-through
    triangles (shadows, glass, the sky's glow) made 18,700 draws and 50 MB a frame, 6.6 GB
    after 250 frames. Wanted: `_HostRing` with blocks it reuses (or
    `createHostBuffer(blockLengthInBytes:)` big enough), and far fewer runs.
    The game's side: new meshes are sent to the card with a plain surface (a pile of
    see-through meshes being sent had been thousands of runs more), and
    `WorldBudgets.clearTriangles` / `frameDraws` can hold see-through pieces down; both
    are switched off, because they cost looks.
    FIXED the same day in engine3d (4d1a8cfa: a frame's passing data reuses its memory;
    see-through triangles drawn together). Measured after it, drawn, every frame read
    back: the real Town streets folder, 3.2 km at night, by day and with the clock
    running: 546, 545 and 625 MB in use at the end against 533, 534 and 575 after the
    first leg, at most 525 draws a frame.
25. **A world tile says `kind: "worldTile"`** (room_kit's WORLD_FORMAT.md says so; the
    game's copy did not): the game's reader took only `room` and refused the first real
    tile. It takes both now. Nothing else in a real folder (Town streets, 32 m tiles,
    every time) needed a change.
26. **Something stops the frame now and then while tiles are on their way** (most
    likely Dart, not an export; not proved here): the tile workers are isolates of the
    game's own group, so they share its memory collector, and a collection started by a
    worker that is reading a tile stops the UI thread too. The machine's four cores were
    also shared with other work while this was measured. In the real app (Linux, profile build, 4 cores, not drawn) the game's own
    work in a frame is 0.5 ms on average and 4.3 ms at the 99th of a hundred, but 33
    frames of 10,056 took over 16.7 ms and the longest 56 ms; which part of the frame it
    lands in changes from run to run (making nodes, mixing colours), and frames with no
    tile on its way never show it (the colours alone: 2.8 ms at most). Lighter tiles make
    less rubbish in the workers; a worker in a group of its own is not to be had in
    Flutter today.
