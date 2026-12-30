# Test Track: how the code is laid out

The game reads the creators' exports and nothing else of the creators: the
areas and cars are .glb files written by `tool/export_assets_test.dart`
(see the README), read as the contract in
`apps/character_creator/EXPORTS.md` describes them. Game code never imports
`car_kit` or `room_kit` to build a car or an area; only the build tool
does. A gap or a mistake in an export is reported and fixed in the
creator, never patched here.

## The layout

    lib/src/
      exports/    reading the exported files (pure Dart)
        glb.dart            a .glb's JSON, extras, node places, triangles
        car_export.dart     a car's .glb -> CarSpec (gameData + wheel nodes)
        effects_export.dart an effect's flipbook, a racing rig
        asset_catalog.dart  the manifest: which areas, cars and effects
        ui_look.dart        THE LOOK: which racing HUD style, Game UI theme
                            and fonts every screen wears (one setting)
        ui_export.dart      the interface pieces' files, typed
        world_files.dart    a big world's map file, a time's small file
        world_source.dart   where a world's files are read from; WHICH
                            tiled worlds the game offers (`tiledWorlds`),
                            and whether the test areas are (`TEST_AREAS`)
        package_source.dart on Android: those files read inside the app's
                            own package
      sim/        the driving (pure Dart, no Flutter, no drawing)
        tuning.dart         EVERY number that sets the feel, documented
        car_spec.dart       a car's own numbers, as exported
        car_setup.dart      springs, inertia, drag worked out from both
        car_body.dart       the solver: one car, one fixed step
        drift.dart          the drift: how it starts, its angle and line, what
                            it builds and gives back, each car's way
        controls.dart       throttle, brake, steer, the drift button
        ground.dart         what the driving asks of a world (interface)
        driving_sim.dart    all the cars on one fixed clock
        vec.dart            Vec3, Quat
      world/      the exported areas as a world to drive in (pure Dart)
        area.dart           one area: ground, walls, ceilings, safe spots
        roads.dart          its streets: lanes, ends, rails, bridges
        rails.dart          the guardrails and walls that break: their
                            sections, and a drive's list of the broken
        tracks.dart         its race tracks: lines, grid, respawns, barriers
        world.dart          areas placed side by side; the reset spot
        tiled/tiled_world.dart  a big world's tiles as ground to drive on
        tiled/day_clock.dart    the hour, and which two times it is between
      scene/      what is drawn (engine3d)
        prepared.dart       a .glb read by engine3d's loader in the
                            background, its still meshes joined
        loaded_model.dart   its pictures put on: nodes for a scene
        area_view.dart      an area: sky, fog, what the camera can see
        car_view.dart       a car: body, wheels, lamps, shadow
        car_lamps.dart      the light its lamps throw (`LampTuning`)
        skid_marks.dart     the marks the tyres leave
        tyre_smoke.dart     the smoke off them, and the dirt, dust, grass
                            and snow they throw up
        rail_breaks.dart    a rail breaking: its pieces, sparks, dust
        world/              a big world kept round the car (see below)
          world_streamer.dart   which tiles are here; the budgets
          tile_workers.dart     the background workers
          tile_prepare.dart     one file made ready in a worker
          tile_view.dart        a prepared file as nodes
          picture_cache.dart    the shared pictures, counted
          warmer.dart           meshes to the graphics card, a few a frame
      ui/         the screens' look, from the exported pieces (see below)
        ui_kit.dart         the pieces and fonts with their pictures
        kit_widgets.dart    windows, buttons, words, icons, prompts
        hud_layout.dart     where the racing HUD's pieces go (no drawing)
        hud_view.dart       the racing HUD, each piece filled and drawn
        last_device.dart    controller, keyboard or touch: used last
      game/       the game itself
        game_assets.dart    the files from the asset bundle
        drive_place.dart    where a drive is: an area, or the world
        world_place.dart    the big world as a place to drive
        drive_session.dart  one drive, frame by frame (no widgets)
        follow_camera.dart  the camera behind the car
        input.dart          keyboard, controller and touch as controls
        android_pad.dart    a controller's sticks and triggers on Android
        pad_menu.dart       menus moved round with a controller
        pause_menu.dart     resume, back on the road, change car
        lap_timer.dart      the lap clock
        stuck_watch.dart    notices a car that cannot go on
        drive_page.dart     the driving screen
        touch_controls.dart the steering pad and pedals
        pick_page.dart      picking a car and an area
        car_stage.dart      the picked car turning on that page
    tool/         export_assets*.dart (writes assets/exports), shot_test
                  (review pictures), feel_test (the feel in numbers),
                  frame_time_test and bench_main (speed);
                  standin_world*.dart (writes the STAND-IN world, see
                  below), ui_shot_test (pictures of the screens), world_bench_main and world_frame_time_test
                  (the world's speed)
    test/         sim_test, world_read_test, world_drive_test, perf_test,
                  game_test, input_test, lap_timer_test, widget_test
                  off_road_test (every car across the tracks' land and
                  back onto the road), drift_test (support/: the exports for tests, a
                  line-following driver, a player with a thumb that drifts);
                  world_files_test, world_tiles_drive_test,
                  world_stream_test (the big world; support/standin.dart)

`sim` knows nothing of `world`: it drives over the `DriveGround` interface
(`ground.dart`). `world` implements it from the exports. So the physics is
tested on plain ground and the world reading against the exports' own
data, apart.

Axes everywhere are the exports': metres, +Y up, a car faces +Z with its
left side toward +X; a yaw is radians round +Y from +Z toward +X (the
exports' `yaw` in degrees is the same angle).

## Using it

    final catalog = AssetCatalog.parse(manifestText);
    final area = Area.read('town_streets', areaGlbBytes);   // ~0.1-0.3 s
    final world = World.single(area);                        // or World([...])
    final spec = readCarSpec('car_hotHatch', carGlbBytes);

    final sim = DrivingSim(world);
    final car = sim.addCar(spec);
    final spot = world.resetSpot(Vec3.zero)!;                // a safe place
    car.placeOn(world, spot.position.x, spot.position.z, spot.yaw,
        below: spot.position.y + 0.5);

    // every frame:
    car.controls = CarControls(throttle: .., brake: .., steer: .., handbrake: ..);
    sim.advance(frameSeconds);               // runs the fixed steps owed
    final (at, turned) = car.drawn(sim.alpha);  // where to draw the car

- `CarBody`: `origin` and `orientation` place the car's model (its export's
  own origin and axes); `drawn(alpha)` is the same, smoothed between steps.
  `speedKmh`, `slideAngle`, `drifting`, `airborne`, `airTime`, `reversing`.
- `CarBody.wheels` (front left, front right, rear left, rear right), each a
  `WheelState`: `contact`, `load`, `compression` / `travel`, `hub` (where the
  wheel is in the car's space now), `steer`, `spin`, `rotation`, `slipLong`,
  `slipLat`, `slip` (none / locked / sideways / spinning: the exports' skid
  mark types brake / yaw / burnout), `slide` (0..1), `surface` (the ground's
  finish, material and skid mark set), `contactPoint`, `contactNormal`.
  Skid marks, sound and smoke read these.
- `CarBody.impacts`: what the car hit this step (kind of wall, its id, how
  fast, where on the car). Sound and sparks now, damage later.
- `World.resetSpot(near, facing:)`: the one-button "put me back on the
  road": the nearest safe spot (a lane where it is full width, or a track's
  respawn), on the road going the car's way.
- `Area.roads` / `Area.tracks`: the export's road and track data, typed
  (lanes with their points in driving order, ends and whether they are
  open, rails, bridges; a track's start, grid, checkpoints, racing line,
  respawns, ramps, barriers). `raw` on each keeps the export's whole entry.
  `Area.extras` is the .glb's file extras (skid marks, weather, time of
  day, design...). `Area.breakables` lists what breaks.

## Where to tune

`lib/src/sim/tuning.dart`, and only there: suspension (bounce, damping,
travel, lean and nod), tyres (grip, how they let go), surfaces, engine,
brakes, the pull off the road (`offRoadPull`: along the car as on asphalt,
so no slope holds a car it would not hold there; sideways each ground's own
grip), steering, the drift (its shape, its movement, the push, sliding
without the button, each car's touch), the air, walls. Each
number says what it does and which way to turn it. The solver
(`car_body.dart`) reads them and holds none of its own. Change a few, run
`tool/feel_test.dart` and the tests, and look at `tool/shot_test.dart`'s
sheets. A different feel
for one car or one kind of game is a subclass of `DrivingTuning` passed to
`DrivingSim` or to `addCar`.

Each car's own numbers come from its export and are not tuning: weight,
where it is centred, the driven wheels, power, wheel places and sizes, tyre
width, the body's size.

## The drift

There are two; `DrivingTuning.driftStyle` says which a car has. The game's is
the street one (`sim/street_drift.dart`; the owner: "Make the drift feel more
like Need for Speed Carbon"). The first, the kart drift, is whole and tested
(`KartTuning`, `drift_test.dart`) for a game that wants it; it is told after.

**The street drift.** The handbrake with the stick over, or lifting off or
braking in a hard turn, throws the tail out; the slide then goes on without the
button. The angle is a balance the driver keeps: the stick opens and closes it
(`streetSteer`), the gas draws it to where the driven wheels hold it
(`streetGasRear/Front/All`), no gas lets it come straight, and it moves with
weight (`streetWeight`). Past `streetEdge` it runs away, past `streetSpin` the car
is lost. Steered across on the gas it goes straight into a slide the other way.
The deeper it is, and the more the stick is into the turn, the tighter it turns
(`lineAt`) and the more speed it costs. Held, the handbrake keeps the tail out
and slows the car. No push at its end, so its bar is not shown (`Drift.pushes`),
and the smoke goes by how deep it is (`Drift.strength`).

**Both** answer the same way, so `car_body.dart` need not know which it has:

`sim/drift.dart` holds what a drift is; `car_body.dart` turns it into
forces. Each step `Drift.step` hears the controls, the car's slide angle and
how hard it corners, and answers with a mode (`none`, `button`, `slide`,
`recover`, `spin`), the angle wanted (`wantAngle`), how hard to turn across
the path (`line`, in g) and how far the tyres have let go (`blend`). While
they have, every tyre pushes across the car's path by its share of `line`
(never more than its grip) instead of by its own slip, and the car is swung
toward `wantAngle` on top of turning with its path. So the stick changes the
line and the angle by known amounts (`lineWide/Middle/Tight`,
`driftWide/Middle/Tight`) on every car and every ground.

`DriftCharacter` is a car's own way with it: how quick, how far, how tight,
worked out from its export (weight, how high and how far back it sits, the
driven wheels, the tyres), then corrected by the small table
`DrivingTuning.driftTouch` for what the exports do not tell (every car has
the same engine and length in them).

`Drift.built` (0..1) is how much push it holds, `Drift.push` the push while
it lasts, `CarBody.drifting` whether it slides: smoke and marks read these,
drift scoring can.

## What is ground, what is a wall

`world/area.dart` says it at its top. In short: the land, streets with
their painted lines, pavements and kerbs, bridge decks and track surfaces
are ground (more than one at a place: a wheel finds the highest one not
above it, so a bridge and the road under it both work), and so is a ramp to
jump (`extras.ramps`); guardrails, track barriers and bridge parapets (each
run of `parapets`, as many a side as there are) are walls from the export's
own collision lines; buildings and objects that do not break are walls from
the export's own simple shapes (`solids`: never their meshes, which a
world's tile joins with others'; one without `solids` stops nothing);
piers, a deck's sides, the gantry and fences are walls taken from their
meshes; a deck's underside is a ceiling. The rock and concrete a
mountain road is cut into are walls along the roads' `faces` (their foot; the
land itself stands up to 1.2 m behind what is drawn), solid from the open side only:
a car that fell in behind one is let out. Steep
ground under 0.3 m is a step (a kerb), over it a wall. Things that break
are listed and are not solid yet.

A car meets walls with three circles as wide as it is along its length, and a small
one in each corner (`CarSetup.wallCircles`, `wallCorner`), so that turned to a wall
its corners stay out of it. The corners count against walls, not bare land, while it is
upright, and only push it toward the side of the wall its middle is on.

## Rails that break

Guardrails, bridge walls, a track's concrete and wooden fences come in the
export's sections of about 4 m (`railRuns`, EXPORTS.md: Guardrails that
break; `world/rails.dart`). A file that has them is a wall by its sections
only (`_AreaBuilder._railWall`), never by the roads' own lines too; one from
before has unbreakable walls as it did.

`DriveGround.deepestWall` names the section a car is against
(`WallHit.breakable`, a `BreakableWall`: `sim` knows no more of it).
`CarBody._breaks` gives it the hit: the speed into the wall, times the root of
the car's weight over `railCarKg`, over `railToughness` (tuning.dart: **how
tough all rails are**). The section goes to the worst state of the export's
`stages` that is reached; when that no longer stops a car the wall is gone in
the same step and the car loses a part (`railCost`) of the speed it took.
Beside a gap a rail has no end to be caught on: a car that comes at its
neighbour from the gap (`_Walls._pastEnd`) either tears it as well, hit hard
enough, or is let by.

What is broken is in a `RailBook`, one a drive (`DrivePlace.rails`): the
`TiledWorld`'s own outlives its tiles, so what was broken comes back broken;
an area, kept from drive to drive, gets a new one and is mended.

Drawn (`scene/rail_breaks.dart`): the meshes whose triangles `railRuns` names
stay whole and in the file's order (`prepareModel`'s `entire`), so a broken
section's are found and given no area; that one mesh is sent again, once. The
broken pieces (an area's own `rail_pieces`, a world's `pieces.glb`) stand
there, in the hour's light; a few loose ones fly and lie for 12 s (never in a
car's way); `debris_sparks`, `debris_metal` and `wreck_dust` go up. Nothing is
done while nothing breaks. A tile's far version shows its rails whole.

## From a file to the screen

1. `GameAssets` loads a file's bytes from the bundle and hands them to a
   background job (`prepareArea`, `prepareCar`). There engine3d's loader
   reads the .glb once for drawing and `Area` / `carSpecOf` once for
   driving. The meshes that stand still are joined, one per material
   (areas also per 50 m square, but the sky and the backdrop, which stand all
   round, whole: the sky follows the camera), and triangles with no area are left out:
   tens of draw calls, the same picture. What breaks in an area
   (`extras.breakables`) keeps a node of its own under its name. Hidden
   nodes (puddles, damage stages, unlit twins of lamps that are not used)
   are not loaded: a system that shows them adds them in `place`.
2. `AreaView.build` / `CarView.build` decode the pictures and make the
   nodes. The last area is kept for the next car.
3. `DriveSession.advance` runs a frame: the physics, the skid marks, a fall
   off the edge, the laps, then `CarView.pose` and `FollowCamera.follow`
   from the car drawn between two steps (`drawn(alpha)`). `cull` hides the
   pieces the camera cannot see. `DrivePage` only shows it and feeds it
   controls; tests and `tool/shot_test.dart` run the same session.

The tyre smoke (`TyreSmoke`) lays vfx_kit's exported rigs on each tyre's
exported seat, thrown back along the car's path: a pool of at most 90 cards,
each a node showing a square made once, so only places are sent. Turn it to
any other camera with `DriveSession.seenFrom`. It is in the light the car is in
(`TyreSmoke.light`, from `CarView.lightNow`): `onThings` multiplied, by the hour.

**What the wheels throw up** comes from the same class and the same 90 cards:
on dirt and sand, gravel, grass and snow (`SurfaceKind`) the kit's
`racing_rig_tyre_spray_<ground>_<strength>`, light, medium or heavy by the
car's speed and how fast the tyre slides (`_bySpeed`, `_bySlide`, `_throws`);
the back wheels leave the dirt's and the snow's cloud behind. None on asphalt,
smoke only there. Sand has no spray of its own in the kit: it is the dirt's. Grass is
quieter (`_askGrass`; the owner's note after playing): rolling, a back tyre puffs
the light one for a moment every few seconds; more only off a tyre that slides
with weight on it (4 m/s the light, 7 the middle one, the front tyres light only),
and never the heavy one, which stands 1.8 m high.

**A stuck car** (`StuckWatch`) is put back as the button does it: lying on its
side or roof or hung up on something, or off the road with a pedal held down
in earnest, and getting nowhere (0.4 m) for `after` seconds: THE setting, 2;
0 is never. Trying the other way gives it as long again, once. Moving, falling,
sliding, both pedals or the handbrake: never. One that creeps or hops about off
the road with a pedal down and gets less than 3 m on in 1.75 times as long
(3.5 s) is stuck too. `DriveSession.rescues` counts. Where it is put: the
nearest safe place on a lane, or in a world without streets (the dirt rally) the
race's own `respawns` (`WorldPlace._onTrack`).
`test/stuck_on_tracks_test.dart` tries every car all along the five tracks.

**The car's lamps** come on when the street lamps do (`DriveSession.dark`:
`DayBlend.lightsOn`; a single area by the time it was exported at): head,
tail and dials, each at its level in `lampLevels`, the brakes over the tails.
What they throw is `CarLampLights`: one `SpotLight` a lamp from the
export's `beam` / `highBeam` (`carLampsOf`), moved with the car each frame.
The world is unlit (its night is baked), so while they are on the surfaces of
the tiles in full (and of an area, and the smoke) are switched to lit ones in
a scene whose own light is plain white: the baked look times (white + beams),
worked out by the graphics card for each pixel. No mesh is made or sent for
it, and by day nothing is different. The beams are divided by the hour's
`onThings`, so they show a thing as it is by day. What shines or shades by
itself never takes light (`takesLight`, by the material's name). The numbers
are `LampTuning`'s, the first of them `reach`: a real lamp's light only grazes
the road, so the headlamps' come from 6.5 m over them, fainter and 2.8 times
as far as the export says, fading evenly to a wider cone, with a weak wide
light at the car's nose. The road at night is then 3 times as bright 30 m off,
1.7 times at 60 m, 1.4 at 80 m. `LampTuning.cheap()` is two lights a car, not
five (`DriveSession.lamps.tuning`), for a small graphics card. Not there:
colours kept where a street lamp has already lit a thing (the card clips each
channel by itself, so pale walls under one go white), shadows in the beam (engine3d has none, it shines through a rail), and beams on the
Classic renderer (`DriveSession.beams`). `tool/night_shots_test.dart` pictures
and times it; other cars' beams would each be two more lights.

Skid marks keep a fixed number of pieces (1,200), 48 to a mesh; only the
mesh being laid is sent to the card again, never a picture.

## Where later systems go

Nothing of these is built; this is where each plugs in.

- **An open world**: built, see "The big world" below.
- **Traffic, rivals, police**: more `CarBody`s in the `DrivingSim`, each
  given `CarControls` by its own driver; lanes to follow are
  `Road.lanes[].points`, a track's line `Track.racingLine`. Cars do not
  collide with each other yet: that belongs in `DrivingSim.step`.
- **Damage**: `CarBody.impacts` (and wheel loads on landings) are the
  events; the car's .glb carries the damage stages to show.
- **Breaking things**: `Area.breakables` with their impact speeds.
- **Jobs, money, story**: rules on top; they read positions and the road
  data and never reach into `sim`.
- **Day and night**: built for the big world, see below (a single area
  still shows the one time it was exported at). **Weather**: drawing,
  from `extras.weather`; a wet road's grip is a `SurfaceTuning`.
- **Upgrades**: a changed `CarSpec` (power, weight, tyres) or a per-car
  `DrivingTuning`.

## The screens

Every window, button, icon, button prompt, letter and dial is a piece of the
creators' (EXPORTS.md: Game UI, Racing HUD, Fonts). `tool/export_ui.dart`
writes the ones the look needs into `assets/exports/ui`; `UiKit.load` reads
them once (`GameAssets.ui`). Nothing the files carry is written in the code.

**Changing the look** is `uiLook` in `lib/src/exports/ui_look.dart`, then
`flutter test tool/export_ui_test.dart`: any of the ten racing HUD styles
with any of the six themes.

**The racing HUD.** `hudPlan` takes the style's own `layout` and leaves out
what the game does not know (`hudKindsKnown`): the driving has no gears or
revs, so a rev gauge becomes the style's speed gauge in its place; there are
no rivals yet, so no race position. What is left closes up into its corner.
The style's boost meter shows the push a drift builds (`Drift.built`) and,
burning, what is left of it. The best lap and the last one go under the time
when the style has no place for them. Without a track there are only speed
and boost. `layOutHud` puts the pieces where the style means them; a corner
moves together, by the least it can, off the touch controls and buttons
(found by their keys each time the page is laid out, wherever they are
drawn). On a small screen the pieces are up to 1.45 times the style's size.

**The touch controls** (`game/touch_controls.dart`) are laid out as a
controller is (the owner's choice): a thumbstick at the left; at the right
four face buttons in a diamond (bottom gas, left brake, right drift, top back
on the road); the triggers in the top corners (right gas, left brake), pause
between them. The pictures are the look's own `touch_*` pieces with the
prompts' letters on them; a trigger is the blank button drawn wide. Where
everything goes and how big it is is `TouchPlan`, in points of a screen 390
high: `phone`, and `handheld` for a screen narrower than 700. The HUD keeps off
them by itself: its pieces start from the style's `withTouch` (`HudRoom`) and
are moved by `layOutHud`. The stick steers by how far across the thumb is
(nothing within 0.16 of its base's radius, full lock at 0.8), also from beside
or off it. A thumb slides between the face buttons, from the gas onto drift it
keeps the gas down, and only a finger put down on the top one goes back on the
road. A finger keeps the trigger it came down on. With a mouse, back on the
road and change car are two buttons in the corner; with a controller there are
none.

To show something new: a field in `HudValues`, its kind in `hudKindsKnown`,
a case in `hudPlan`, in `HudPieceViewState._state` (what it shows, no finer
than can be seen: the piece is drawn again only when that changes) and in
the painter.

**The menus** are laid out in the pieces' dots; a dot is a whole number of
pixels and the screen's shorter side about 390 of them. `KitButton`: the
green one has the focus, the framed one with its lamp lit is picked.
`KitPrompt` shows the button of the device used last, a controller's face
buttons by their place.

**The car on the picker** is the view the drive would load; the drive takes
it over (`CarOnShow.take`), so it is loaded once.

## Controllers

Off Android `PadReader` reads pad_input's sources every frame while driving;
in the menus `PadMenu` hears pad_input's button presses instead. On Android
the buttons are keys, and `MainActivity.kt` sends the sticks and triggers
over the channel `test_track/pad` while a drive listens; only then are they
kept from also arriving as arrow keys, so the menus still move with the
stick.

## Tests

`flutter test` runs all of it on the real exported files (written first
when missing): every car settles, drives, brakes, drifts and recovers
(`drift_test`: started, shaped, held, linked, pushed out, and on the real
roads by a player whose thumb is late and unsteady);
drives over and under the Interchange bridge; laps the track with its jump
and banked curves; is stopped by every kind of wall at its top speed and
half as fast again; is put back on a road from anywhere; and the cars are
shown to differ. `game_test` runs the whole session: everything the files
show is drawn, wheels and lamps work (`car_lamps_test`: their light), the camera stays out of walls and
ground, marks are unbroken, laps count. `test/perf_test.dart` prints the
speed numbers. `ui_test` reads every interface file back, lays all ten
racing HUD styles out on three screens with and without the touch controls
(nothing over anything, nothing off the screen), counts what is drawn again,
and walks the menus with a controller.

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
It is temporary and apart from everything else; the tool and its test can
go once real worlds have light versions and far blocks (the tests in
`test/world_*` read the stand-in through `test/support/standin.dart`:
point that at a real one, or keep a small stand-in for them).

**Adding a tiled world to the pick page takes one entry**, in
`tiledWorlds` (`lib/src/exports/world_source.dart`):

    TiledWorldEntry(
      id: 'first_track',            // its id among the places
      name: 'First track',          // the name shown
      folder: 'first_track',        // assets/exports/first_track
      mapFile: 'First track.world.json',
      startX: 120, startZ: -40,     // the drive starts on the road nearest
      heading: 1.57,                // facing most nearly this (0: +Z)
    ),

and its folders under `assets:` in `pubspec.yaml` (Flutter bundles a
folder's own files only: the folder, its `tiles/`, its `pictures/`, and
`far/` when it has far blocks). A world whose files are not in the build
is not offered. The folder is what room_kit's `exportRoomWorld` writes
(`flutter test tool/world_export_test.dart --dart-define=OUT=...` in
packages/room_kit); `test/world_real_test.dart` exports Town streets
that way and reads, drives and re-lights it. What a reader does not know in
a map file or a tile's extras (`railRuns` and whatever comes later) is
left alone: `WorldMap.parse` and `Area` read by name.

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
version, or its far block, stays in its place: there is never a hole. A
far block and its tiles are never shown together: all sixteen change over
in the same frame, once each of them has something to show.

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
is: nothing is sent while the clock stands between two steps. A world
exported without a dawn (the race tracks: `trackTimes`) has its dusk again at
the dawn's hour (`WorldMap.hours`), the lamps off as the day comes. Lamps, glows
and lit windows are meshes of their own (`TileMesh.group`) shown or hidden
with `DayBlend.lightsOn`, which changes at the hour the data gives a time
whose lights differ (at dawn, whose lamps come both ways, they go off at
its hour). The sky's and fog's colours are mixed by the same `t`, the sun
and moon turned between their places, and the car multiplied by
`onThings` (`CarView.light`).

**The budgets** are all in `WorldBudgets` (`world_streamer.dart`), each
with what it does: the distances (`nearRadius` 110 m, `farRadius` 420 m,
`blockRadius` 1,400 m, `noFarRadius` 180 m for tiles without a far
version, `keepMargin`), how far ahead (`leadSeconds` 3, `holdSeconds`
0.4), the workers (`tileJobs` 3), and a frame's work (`buildsPerFrame` 1,
`meshVertices` 20,000, `uploadVertices` 60,000, `blendVertices` 40,000,
`blendSteps` 96), `drawDistance` and the fog. Two guards are switched off
as they come (`clearTriangles`, `frameDraws`: fewer see-through pieces
when a frame takes too many draws; they cost looks and are only for an
engine3d that needs them, EXPORT_ISSUES 24). Pass another set to
`WorldPlace.open` / `WorldStreamer.open`. Nothing done in a frame looks
past the far ring, so a frame costs the same in a 2 km world as in a
small one (test: 1.2, 2 and 4 km maps).

**Where the files are read from.** On a PC the bundled files are plain
files beside the program and the workers read them there. On Android they
are inside the app's package, which is a zip file: `PackageIndex` reads its
list once (`MainActivity` says where it is), and a worker reads a file straight
out of it, unpacking it on the way (`PackageSource`). Nothing is copied out:
the tracks stay packed on the phone, and an update leaves nothing behind.
What older builds copied into the cache (`world_*`) is removed.

**In the app** each tiled world is a place on the pick page when its files are
in the build. The demo offers its five mountain tracks; the single areas and
the stand-in world (`testArea`) only with `--dart-define=TEST_AREAS=true`, or
`GameAssets(testAreas: true)` in a test:
`GameAssets.worlds()` / `worldPlace(id:)`, `DrivePage.loadPlace`.

**The ground everywhere.** A tile's ground is all of its land, roads
and decks, one over another where roads cross (`TiledWorld.surfaceBelow`
answers the highest not above the height asked). A falling car's body
looks for the ground from where it was a step ago (`CarBody._bodyOnGround`),
so no speed of fall takes it through the land (nor does a push off a steep
bank: `CarBody._neverUnder`) or through a deck onto the
road below (tested from 300 m, 69 m/s). A bank's face steeper than a car
can stand on is a wall from below and still ground under a car that comes
down on it (`SurfaceInfo.steep`: no wheel stands on it, the body slides
off). Tiles load by where the car is and is going along the ground, so a
fall never leaves the loaded tiles. A car that falls with ground under
it is never put back, however far it falls (`DriveSession._catchFall`: a
plunge off a mountain road onto the road below lands and drives on); one
with nothing under it, or off the map, is.

**Which ground it is.** A tile's own floor is named on its node
(`ground: phMeadow`), not in its file's extras; `Area` reads either.

**What stands on a seam** (a building whose middle is in one tile is
whole in that tile, with the ground under it, and the next tile has a
hole there). A tile's `box` in the map file says how far it reaches
(`WorldMap.reachOf`). So: the ground and the walls at a point are asked
of the point's tile and of any of the eight round it that reaches there
(`TiledWorld`); the car is held until every such tile within a car's
length of it, and of where it will be in `holdSeconds`, has its ground
(`TiledWorld.ready`); tiles are wanted by how near their reach is, not
their square; a tile wanted in full brings the tiles that reach over it
(`_Cell.leans`, `pulled`), and near the car it is shown in full only once
they are on the card too (`WorldStreamer._up`; its light version stands
in till then). A thing may reach any number of tiles over: which
tiles reach each square is worked out from every `box` as the map opens
(`WorldMap.overCell`, `tilesOver`), so nothing assumes one.

**What a tile's folder has that is not loaded.** The wet films and puddles
(`tiles/<id>.wet.glb` and its times, under the tile's `weather.wet`): the
game has no rain, so nothing asks for them, and `tool/export_tracks.dart` leaves
them out. A game with rain loads one at
its tile's place as another file, with the same time reader. Meshes joined
over things (`merged_<n>`) are drawn as any mesh; the nodes they came from
keep their `solids`, which is all the driving reads of them.

**What the next developer connects.**

- The clock on screen and its setting: `place.streamer.clock` (`hour`,
  `hoursPerSecond`). After a jump of the hour call
  `streamer.settle(x, z)` behind a fade, or just let the colours roll
  (a second or two).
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
