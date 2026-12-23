# Test Track

Windows, Android, Linux. The racing game's ground floor: the nine cars of
the Car Creator driving on the areas of the Room Creator. The game only
reads the creators' exported files; it never edits the creators (see
`GAME_VISION.md` for the whole game, `ARCHITECTURE.md` for how the code is
laid out and what to connect next).

## The exported assets

The game reads the creators' own exports: four road areas (Town streets,
Interchange, Road network, Track kit circuit) and the nine stock cars, each
the .glb its creator exports, and a `manifest.json` listing them. They are
written by the creators' exporters into `assets/exports`, which is
gitignored: exports are never committed.

    cd apps/test_track
    flutter test tool/export_assets_test.dart

Run it before running or building the game, and again whenever the
creators change (about 35 s; about 50 MB: each area 4-12 MB, each car
1.3-1.8 MB). `--dart-define=OUT=<folder>` writes somewhere else. The tests
write the files themselves when they are missing.

## The driving (new)

`lib/src/sim` (the physics), `lib/src/world` (the exported areas as ground,
walls, roads and safe spots) and `lib/src/exports` (reading the .glb
files): pure Dart, a fixed 120 steps a second, the same drive every time.
Every number that sets the feel is in `lib/src/sim/tuning.dart`. It is not
connected to the screens yet: see `ARCHITECTURE.md`.

## What runs today (the first try-out, to be replaced)

Pick one of the nine stock bodies, or a car saved by the Car Creator in the
Asset Locker (Presets, kind `car`), and drive it round one flat circuit.

- The circuit: about 800 m, a straight, a fast sweep, an S, a hairpin and
  a long bend; the Room Creator's asphalt, the owner's meadow grass,
  white edge lines, red and white kerbs on the bends, a chequered start
  line. PS1 look, fog.
- Arcade driving: the front wheels steer (less at speed), the wheels
  roll, the grass is slow. Camera behind the car.
- Lap timer: the current lap, the best and the last. The clock starts at
  the first crossing of the line; a lap counts only all the way round.
- Controls: keyboard (W/S or arrows, A/D or arrows), controller (left
  stick or d-pad, A/right trigger throttle, B/X/left trigger brake;
  pad_input), touch (steer buttons left, brake and throttle right).
- Renderer: engine3d's GPU renderer (Impeller + Flutter GPU on in this
  app's Windows runner, Android manifest and Linux runner); it draws with
  the Classic renderer where the GPU one can't start. The corner of the
  screen says which.

Review pictures: `flutter test tool/shot_test.dart --dart-define=OUT=<folder>`
(add `--enable-impeller --enable-flutter-gpu` for the GPU renderer).
