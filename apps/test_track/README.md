# Test Track

Windows, Android, Linux. The racing game's ground floor: the nine cars of
the Car Creator driving on the areas of the Room Creator. The game only
reads the creators' exported files; it never edits the creators (see
`GAME_VISION.md` for the whole game, `ARCHITECTURE.md` for how the code is
laid out and what to connect next).

## The exported assets

The game reads the creators' own exports: four road areas (Town streets,
Interchange, Road network, Track kit circuit) and the nine stock cars, each
the .glb its creator exports in its Clean look, each area's skid mark
pictures, and a `manifest.json` listing them. They are written by the
creators' exporters into `assets/exports`, which is gitignored: exports are
never committed.

    cd apps/test_track
    flutter test tool/export_assets_test.dart

Run it before running or building the game, and again whenever the
creators change (about 35 s; about 50 MB: each area 4-12 MB, each car
1.3-1.8 MB). `--dart-define=OUT=<folder>` writes somewhere else. The tests
write the files themselves when they are missing; the APK workflow
(`.github/workflows/test_track.yml`) runs it before building.

## What it does

Pick one of the nine cars and one of the four areas and drive. A car saved
by the Car Creator in the Asset Locker (its .glb, under 3D models) drives
the same way.

- Driving: soft, bouncy springs, body lean, drifts on the handbrake with
  the marks they leave on each kind of ground, jumps. Guardrails, walls,
  buildings and bridges are solid. Every number of the feel is in
  `lib/src/sim/tuning.dart`.
- Back on the road: one button; over the edge of an area it happens by
  itself.
- The race track has a lap timer: the clock starts at the first crossing
  of the line; a lap counts only all the way round.
- Look: the clean one (full resolution, smooth textures), engine3d's GPU
  renderer (Impeller + Flutter GPU on in this app's Windows runner,
  Android manifest and Linux runner); the Classic renderer where the GPU
  one can't start (the screen then says so; it is slow with these areas).

| | Keyboard | Controller | Touch |
|---|---|---|---|
| Steer | A D, ← → | left stick, d-pad | the pad under the left thumb: slide it |
| Throttle | W, ↑ | right trigger, A (✕) | the big button |
| Brake, reverse | S, ↓ | left trigger, B (○) | the button beside it |
| Handbrake | Space | X (□), either shoulder | P |
| Back on the road | R | Y (△) | the round arrow, top right |
| Pick another car | Esc | | the car, top right |

## Tools

    flutter test tool/shot_test.dart --enable-impeller --enable-flutter-gpu \
      --dart-define=OUT=<folder> [--dart-define=SHEETS=drift,jump]

Review pictures from scripted drives. `tool/feel_test.dart` prints the feel
in numbers (lean, bounce, walls, kerbs, landings, drifts), for tuning;
`tool/frame_time_test.dart` and `tool/bench_main.dart` measure loading and
frame times.
