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
        asset_catalog.dart  the manifest: which areas and cars there are
      sim/        the driving (pure Dart, no Flutter, no drawing)
        tuning.dart         EVERY number that sets the feel, documented
        car_spec.dart       a car's own numbers, as exported
        car_setup.dart      springs, inertia, drag worked out from both
        car_body.dart       the solver: one car, one fixed step
        controls.dart       throttle, brake, steer, handbrake
        ground.dart         what the driving asks of a world (interface)
        driving_sim.dart    all the cars on one fixed clock
        vec.dart            Vec3, Quat
      world/      the exported areas as a world to drive in (pure Dart)
        area.dart           one area: ground, walls, ceilings, safe spots
        roads.dart          its streets: lanes, ends, rails, bridges
        tracks.dart         its race tracks: lines, grid, respawns, barriers
        world.dart          areas placed side by side; the reset spot
      scene/      what is drawn (engine3d)
        prepared.dart       a .glb read by engine3d's loader in the
                            background, its still meshes joined
        loaded_model.dart   its pictures put on: nodes for a scene
        area_view.dart      an area: sky, fog, what the camera can see
        car_view.dart       a car: body, wheels, lamps, shadow
        skid_marks.dart     the marks the tyres leave
      game/       the game itself
        game_assets.dart    the files from the asset bundle
        drive_session.dart  one drive, frame by frame (no widgets)
        follow_camera.dart  the camera behind the car
        input.dart          keyboard, controller and touch as controls
        lap_timer.dart      the lap clock
        drive_page.dart     the driving screen
        touch_controls.dart the steering pad and pedals
        pick_page.dart      picking a car and an area
    tool/         export_assets*.dart (writes assets/exports), shot_test
                  (review pictures), feel_test (the feel in numbers),
                  frame_time_test and bench_main (speed)
    test/         sim_test, world_read_test, world_drive_test, perf_test,
                  game_test, input_test, lap_timer_test, widget_test
                  (support/: the exports for tests, a line-following driver)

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
brakes, steering, the drift (start, angle, hold), the air, walls. Each
number says what it does and which way to turn it. The solver
(`car_body.dart`) reads them and holds none of its own. Change a few, run
`tool/feel_test.dart` and the tests, and look at `tool/shot_test.dart`'s
sheets. A different feel
for one car or one kind of game is a subclass of `DrivingTuning` passed to
`DrivingSim` or to `addCar`.

Each car's own numbers come from its export and are not tuning: weight,
where it is centred, the driven wheels, power, wheel places and sizes, tyre
width, the body's size.

## What is ground, what is a wall

`world/area.dart` says it at its top. In short: the land, streets with
their painted lines, pavements and kerbs, bridge decks and track surfaces
are ground (more than one at a place: a wheel finds the highest one not
above it, so a bridge and the road under it both work); guardrails and
track barriers are walls from the export's own collision lines; bridge
parapets and piers, the gantry, buildings and objects that do not break
are walls taken from their meshes; a deck's underside is a ceiling. Steep
ground under 0.3 m is a step (a kerb), over it a wall. Things that break
are listed and are not solid yet.

## From a file to the screen

1. `GameAssets` loads a file's bytes from the bundle and hands them to a
   background job (`prepareArea`, `prepareCar`). There engine3d's loader
   reads the .glb once for drawing and `Area` / `carSpecOf` once for
   driving. The meshes that stand still are joined, one per material
   (areas also per 50 m square), and triangles with no area are left out:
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

Skid marks keep a fixed number of pieces (1,200), 48 to a mesh; only the
mesh being laid is sent to the card again, never a picture.

## Where later systems go

Nothing of these is built; this is where each plugs in.

- **An open world**: more `PlacedArea`s in a `World`, each with its offset
  and yaw. An area's roads' `ends` with `open: true` are where the next
  area's road joins (EXPORTS.md, Roads and traffic). Areas keep their own
  space, so the world's size does not cost accuracy.
- **Traffic, rivals, police**: more `CarBody`s in the `DrivingSim`, each
  given `CarControls` by its own driver; lanes to follow are
  `Road.lanes[].points`, a track's line `Track.racingLine`. Cars do not
  collide with each other yet: that belongs in `DrivingSim.step`.
- **Damage**: `CarBody.impacts` (and wheel loads on landings) are the
  events; the car's .glb carries the damage stages to show.
- **Breaking things**: `Area.breakables` with their impact speeds.
- **Jobs, money, story**: rules on top; they read positions and the road
  data and never reach into `sim`.
- **Day and night, weather**: drawing, from the area's `extras.timeOfDay`
  and `extras.weather`; a wet road's grip is a `SurfaceTuning`.
- **Upgrades**: a changed `CarSpec` (power, weight, tyres) or a per-car
  `DrivingTuning`.

## Tests

`flutter test` runs all of it on the real exported files (written first
when missing): every car settles, drives, brakes, drifts and recovers;
drives over and under the Interchange bridge; laps the track with its jump
and banked curves; is stopped by every kind of wall at its top speed and
half as fast again; is put back on a road from anywhere; and the cars are
shown to differ. `game_test` runs the whole session: everything the files
show is drawn, wheels and lamps work, the camera stays out of walls and
ground, marks are unbroken, laps count. `test/perf_test.dart` prints the
speed numbers.
