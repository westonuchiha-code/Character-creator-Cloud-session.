s=open('ARCHITECTURE.md').read()
def rep(old,new):
    global s
    assert s.count(old)>=1, old
    s=s.replace(old,new,1)
rep("""        asset_catalog.dart  the manifest: which areas, cars and effects
""","""        asset_catalog.dart  the manifest: which areas, cars and effects
        world_files.dart    a big world's map file, a time's small file
        world_source.dart   where a world's files are read from; WHICH
                            world the game opens (`worldMapFile`)
""")
rep("""        world.dart          areas placed side by side; the reset spot
""","""        world.dart          areas placed side by side; the reset spot
        tiled/tiled_world.dart  a big world's tiles as ground to drive on
        tiled/day_clock.dart    the hour, and which two times it is between
""")
rep("""        tyre_smoke.dart     the smoke off them
""","""        tyre_smoke.dart     the smoke off them
        world/              a big world kept round the car (see below)
          world_streamer.dart   which tiles are here; the budgets
          tile_workers.dart     the background workers
          tile_prepare.dart     one file made ready in a worker
          tile_view.dart        a prepared file as nodes
          picture_cache.dart    the shared pictures, counted
          warmer.dart           meshes to the graphics card, a few a frame
""")
rep("""        drive_session.dart  one drive, frame by frame (no widgets)
""","""        drive_place.dart    where a drive is: an area, or the world
        world_place.dart    the big world as a place to drive
        drive_session.dart  one drive, frame by frame (no widgets)
""")
rep("""    tool/         export_assets*.dart (writes assets/exports), shot_test
                  (review pictures), feel_test (the feel in numbers),
                  frame_time_test and bench_main (speed)
    test/         sim_test, world_read_test, world_drive_test, perf_test,
                  game_test, input_test, lap_timer_test, widget_test
                  drift_test (support/: the exports for tests, a
                  line-following driver, a player with a thumb that drifts)""","""    tool/         export_assets*.dart (writes assets/exports), shot_test
                  (review pictures), feel_test (the feel in numbers),
                  frame_time_test and bench_main (speed);
                  standin_world*.dart (writes the STAND-IN world, see
                  below), world_bench_main and world_frame_time_test
                  (the world's speed)
    test/         sim_test, world_read_test, world_drive_test, perf_test,
                  game_test, input_test, lap_timer_test, widget_test
                  drift_test (support/: the exports for tests, a
                  line-following driver, a player with a thumb that drifts);
                  world_files_test, world_tiles_drive_test,
                  world_stream_test (the big world; support/standin.dart)""")
rep("""- **An open world**: more `PlacedArea`s in a `World`, each with its offset
  and yaw. An area's roads' `ends` with `open: true` are where the next
  area's road joins (EXPORTS.md, Roads and traffic). Areas keep their own
  space, so the world's size does not cost accuracy.
""","""- **An open world**: built, see "The big world" below.
""")
rep("""- **Day and night, weather**: drawing, from the area's `extras.timeOfDay`
  and `extras.weather`; a wet road's grip is a `SurfaceTuning`.""","""- **Day and night**: built for the big world, see below (a single area
  still shows the one time it was exported at). **Weather**: drawing,
  from `extras.weather`; a wet road's grip is a `SurfaceTuning`.""")
s=s.rstrip('\n')+'''

## The big world

One connected world, driven without stopping, by day and night. The Room
Creator exports it as tiles (WORLD_FORMAT.md is the file format, settled
with the creators' side); the game keeps only what is round the car.

**The stand-in.** Until real worlds are exported, `tool/standin_world.dart`
(run by `flutter test tool/standin_world_test.dart`, about a minute and a
half) writes one in the agreed format into `assets/exports/world`: three
sample areas (Town streets, Interchange, The works) as 5 x 4 tiles of 100 m,
shared pictures, a small file a time (dawn, dawn with the lamps off, dusk,
night), a crude far version of each tile and of each block of 4 x 4, one
road network. To keep it at 95 MB its repeated tiles name the same files.
It is temporary and apart from everything else: to open a real world
instead, put its folder in `assets/exports/` and change `worldFolder` /
`worldMapFile` in `lib/src/exports/world_source.dart`; the tool and its
test can then go (the tests in `test/world_*` read the stand-in through
`test/support/standin.dart`: point that at the real one, or keep a small
stand-in for them).

**The types.**

- `WorldMap` (`exports/world_files.dart`): the map file. `tiles`,
  `tileAt(column, row)`, `columnOf(x)` / `rowOf(z)`, `tileSize` (read,
  never assumed), `looks` (the times of day), `roads` (one network, world
  metres), `tracks`, `skidMarks`, `sky`, `backdrop`, `blocks` (far blocks),
  `list('fenceRuns')` and the other world-wide lists, `raw` for the rest.
  `TimeFile` + `applyTimeFile` lay a time's small file over a tile.
  Anything not as the format says is a `FormatException` naming the file.
- `TiledWorld` (`world/tiled/`): implements `DriveGround` over the tiles
  that are loaded, each an `Area` in its own space (`Area.tile`: the same
  reader as a single area, with the world's guardrails, track barriers
  and skid marks handed in). `resetSpot`, `ready(x, z)`, `onMap`. The sim
  is untouched: it still drives over `DriveGround`.
- `WorldStreamer` (`scene/world/`): everything else. `open` (map +
  workers), `settle(x, z)` (the first load), then each frame
  `update(dt, x, z, vx, vz)` and `show(scene, camera, aspect)`;
  `groundReady` says whether the car may move. `world` is the
  `TiledWorld`, `root` what to draw, `clock` the `DayClock`, `blend`
  where the clock stands, `stats` / `measure()` what it holds and did.
- `DayClock` / `DayBlend` (`world/tiled/day_clock.dart`): `hour`,
  `hoursPerSecond` (default a day in 24 minutes; 0 stops it), and which
  two times it is between (`fromKey`, `toKey`, `t`, `lightsOn`,
  `onThings`).
- `DrivePlace` (`game/drive_place.dart`): what `DriveSession` asks of
  where it drives. `AreaPlace` is one exported area (as before:
  `DriveSession(area, car)` still works and `session.area` /
  `session.world` are still there); `WorldPlace` is the big world.
  `DriveSession.inPlace(place, car)` runs either.

**How a tile gets on screen.** `update` works out which tiles are wanted
and asks a background worker (`TileWorkers`: isolates that live as long
as the world is open and have the map themselves, so a job is a few
words) for the nearest. There the file is read from disk, its ground and
walls worked out, its meshes joined (one per material and 50 m square, no
more than `meshVertices` each) and its colours mixed for the hour. Back on
the UI thread the ground goes into the `TiledWorld` at once; its pictures
come from the `PictureCache` (read in a worker, decoded by the engine,
once however many tiles use them, let go through `releaseImage` when the
last tile drops them); its nodes are made, one tile a frame; and its
meshes are handed to the graphics card by the `Warmer`, `uploadVertices` a
frame (engine3d sends a mesh the first time it is drawn, so each is first
drawn tiny and behind the camera). Until the last is there the tile's far
version, or its far block, stays in its place: there is never a hole.

**Ahead of the car.** A tile is wanted in full when it is within
`nearRadius` of the line from the car to where it will be in `leadSeconds`
at its speed now, so at speed the tiles ahead come first. A tile whose
ground is not here when the car is `holdSeconds` from it holds the car
still (`DriveSession.held` counts the frames) instead of letting it fall;
`WorldPlace.problem` says when a file could not be read.

**Day into night.** Every time's file has the same meshes and other
vertex colours, so each joined vertex keeps its place in the file's
colour lists (`TileMesh.ids`) and a time's colours are one flat table a
tile (`TileView.tables`: the day's, and the two the clock is between;
another time's is read in a worker from its small file when the clock gets
there). The clock's way between two times is cut into `blendSteps`; each
time it passes one, the meshes are gone over, nearest first, `blendVertices`
a frame: colours mixed in place, a new `Mesh` over the same lists, sent
through the `Warmer`, swapped in when it is on the card. engine3d can only
send a whole mesh again (EXPORT_ISSUES.md), so this is the cheapest there
is: nothing is sent while the clock stands between two steps. Lamps, glows
and lit windows are meshes of their own (`TileMesh.group`) shown or hidden
with `DayBlend.lightsOn`, which changes at the hour the data gives a time
whose lights differ (at dawn, whose lamps come both ways, they go off at
its hour). The sky's and fog's colours are mixed by the same `t`, the sun
and moon turned between their places, and the car multiplied by
`onThings` (`CarView.light`).

**The budgets** are all in `WorldBudgets` (`world_streamer.dart`), each
with what it does: the distances (`nearRadius` 70 m, `farRadius` 420 m,
`blockRadius` 1,400 m, `noFarRadius` 180 m for tiles without a far
version, `keepMargin`), how far ahead (`leadSeconds` 3, `holdSeconds`
0.4), the workers (`tileJobs` 3), and a frame's work (`buildsPerFrame` 1,
`meshVertices` 20,000, `uploadVertices` 60,000, `blendVertices` 40,000,
`blendSteps` 96), `drawDistance` and the fog. Pass another set to
`WorldPlace.open` / `WorldStreamer.open`. Nothing done in a frame looks
past the far ring, so a frame costs the same in a 2 km world as in a
small one (test: 1.2, 2 and 4 km maps).

**Where the files are read from.** On a PC the bundled files are plain
files beside the program and the workers read them there. On Android
they are inside the app's package, where only the UI thread can read a
whole file at a time, so `GameAssets` copies the world out into the app's
cache once (the first start, behind the loading screen) and the workers
read that.

**In the app** the world is one more place on the pick page ("World
(stand-in)") when its files are in the build: `GameAssets.world()` /
`worldPlace()`, `DrivePage.loadPlace`.

**What the next developer connects.**

- The clock on screen and its setting: `place.streamer.clock` (`hour`,
  `hoursPerSecond`). After a jump of the hour call
  `streamer.settle(x, z)` behind a fade, or just let the colours roll
  (a second or two).
- Headlamps and beams at night: `streamer.blend.lightsOn` and
  `blend.from/to.night` say when; `CarView` has the lamps.
- The light on the cars' looks: `CarView.light(multiply)` is the plain
  multiply of EXPORTS.md ("Light on added things"), called every frame
  from `WorldPlace.show` with `blend.onThings`; lit lamps and glass are
  left alone. The time's `direction` and `colour` for a lit look are in
  `blend.from.raw['onThings']` / `blend.to.raw['onThings']`.
- Picture sheets: `tool/shot_test.dart` runs a `DriveSession`; a world
  session is `DriveSession.inPlace(await WorldPlace.open(...), car)`.
- Things that break in a tile are joined into its meshes for now
  (`prepareArea` keeps them apart for a single area; `tileJobFor` does
  not yet).
- Moving the car far at once (a fast travel, a race start elsewhere):
  `await streamer.settle(x, z)` first, then place the car.
'''
open('ARCHITECTURE.md','w').write(s)

s=open('EXPORT_ISSUES.md').read()
old="## 2026-12-23"
assert old in s
s=s.replace(old,'''## 2026-12-29 (the big world)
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

## 2026-12-23''')
open('EXPORT_ISSUES.md','w').write(s)
