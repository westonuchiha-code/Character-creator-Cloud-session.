# Test Track

Windows, Android, Linux. The racing game's ground floor: the nine cars of
the Car Creator driving on the areas of the Room Creator. The game only
reads the creators' exported files; it never edits the creators (see
`GAME_VISION.md` for the whole game, `ARCHITECTURE.md` for how the code is
laid out and what to connect next).

## The exported assets

The game reads the creators' own exports: the nine stock cars, each the .glb
its creator exports in its Clean look, the five race tracks' folders, the tyre
smoke and spray (flipbooks and racing rigs), the screens' pieces
(one racing HUD style, one Game UI theme's windows, buttons, icons and
button prompts, two fonts; 283 files, 0.65 MB in `ui/`), and a
`manifest.json` listing them. They are written by the
creators' exporters into `assets/exports`, which is gitignored: exports are
never committed.

    cd apps/test_track
    flutter test tool/export_assets_test.dart

Run it before running or building the game, and again whenever the
creators change (about 15 minutes on four cores, 4 GB of memory;
650 MB, 196 MB packed). `--dart-define=OUT=<folder>` writes somewhere else,
`TRACKS=none` no tracks, `TRACKS=rally` only that one, `JOBS=1` one track at a
time (three otherwise).

The demo offers its five mountain tracks. The four older areas (Town streets,
Interchange, Road network, Track kit circuit) and the stand-in world are for
testing: `--dart-define=TEST_AREAS=true`, given to this tool and to the build,
brings them back. The tests
write the files themselves when they are missing, the test areas too (run the
tool again before building, to take them out); the APK workflow
(`.github/workflows/test_track.yml`) runs it before building.

The look of every screen is one setting, `uiLook` in
`lib/src/exports/ui_look.dart` (now the Mobile Arcade racing HUD with the
Neon Arcade theme). After changing it write only its files again (a second):

    flutter test tool/export_ui_test.dart

### The big world

One more place to drive in a build with the test areas, "World (stand-in)": one connected world of 5 x 4
tiles, loaded round the car as it drives, by day and night. Its files are
written the same way, apart:

    flutter test tool/standin_world_test.dart

(about a minute and a half; 95 MB into `assets/exports/world`, and the
samples' whole files into `assets/exports/world_full` for the tests; never
committed). It is a stand-in until the Room Creator exports real worlds:
see ARCHITECTURE.md, "The big world". Without its files the app simply
does not offer it. The APK workflow does not write it.

### Filming a drive

The driving page as the player sees it, driven by the tracks' own driver
through the game's physics and camera, into an MP4 (needs `ffmpeg`), and
from that a GIF:

    flutter test --no-test-assets tool/drive_video_test.dart \
      --enable-impeller --enable-flutter-gpu \
      --dart-define=TRACK=switchback --dart-define=CAR=car_hotHatch \
      --dart-define=FROM=400 --dart-define=SECONDS=18 \
      --dart-define=FPS=15 --dart-define=WIDTH=800 --dart-define=OUT=/tmp/switchback.mp4
    ffmpeg -i /tmp/switchback.mp4 -vf "fps=12,scale=560:-1:flags=lanczos,split[a][b];[a]palettegen=max_colors=128[p];[b][p]paletteuse=dither=bayer:bayer_scale=4" /tmp/switchback.gif

The track's folder must be exported first. FROM is where the picture
starts, metres along the track (it is driven there from the grid); HOUR is
the time of day. About a second of work a frame on four cores.
AT=x,z,heading (instead of FROM) films a car off the road, straight on at KMH
(65), and SPIN=true throws it round there: Switchback's open grass is
`TRACK=switchback AT=-44,280,90`.

## What it does

Pick one of the nine cars and one of the five mountain tracks and drive. A car saved
by the Car Creator in the Asset Locker (its .glb, under 3D models) drives
the same way.

- Driving: soft, bouncy springs, body lean, jumps, firm grip: a car slides
  only when the player means it to. Guardrails, walls, buildings and
  bridges are solid. Every number of the feel is in
  `lib/src/sim/tuning.dart`.
- Drifting: hold the drift button in a turn and the tail swings out to that
  side and stays there. The stick into the turn tightens the drift, away
  from it widens it, let go is the middle. Let go of the button and the
  car straightens with a push out of the corner: more for a longer, deeper
  drift, up to about 10 km/h, shown by the tyre smoke growing. A wall, a
  spin or a tiny drift gives none. Without the button, lifting off the gas
  or braking in a hard turn at speed makes the tail step out; some gas holds
  it, flat down spins a rear-driven car and pulls a front-driven one
  straight.
- Each car drifts its own way: the Kei Truck's tail goes far, late, and past
  where it settles; the Kei Van is the slowest across and runs wide, the
  Micro Van is the nimbler van; the Roadster is quick, neat and tight; the
  Gullwing Coupe shows the most angle; the Retro Coupe snaps out and steps
  out readily when the gas is let go; the Hot Hatch wants a flick of the
  stick, then holds a tight line; the 4x4 stays shallow and steady; the
  Tall Wagon hardly hangs its tail out and runs widest.
- The tyres leave marks and smoke in drifts, burnouts and hard slides (each
  kind of ground its own marks; smoke on hard ground only), never in
  ordinary driving.
- On dirt, sand, grass and snow the wheels throw up what they are on, more
  with speed and sliding. Off the road the cars are loose sideways, but pull
  and brake as on asphalt.
- Back on the road: one button; over the edge of the map it happens by
  itself, and so it does 2 s after the car is stuck (on its side or roof, hung
  up, or off the road with the gas doing nothing), and after 3.5 s off the
  road with the gas on and hardly moving.
- On screen: speed, the push a drift builds, and on a track the lap, its
  time, the best and last laps and a map. The picker shows the picked car
  turning; the menus show the buttons of whatever was used last (controller
  or keyboard).
- The race track has a lap timer: the clock starts at the first crossing
  of the line; a lap counts only all the way round. On an open road (Ridge
  run) it times a run: from the start line to the finish, past every quarter;
  behind the start line again, another run. A big world's race is the
  `<id>.track.json` beside its map (tool/world_build/NOTES.md).
- Look: the clean one (full resolution, smooth textures), engine3d's GPU
  renderer (Impeller + Flutter GPU on in this app's Windows runner,
  Android manifest and Linux runner); the Classic renderer where the GPU
  one can't start (the screen then says so; it is slow with these areas).

| | Keyboard | Controller (Xbox, PlayStation, Nintendo: the same places) | Touch |
|---|---|---|---|
| Steer | A D, ← → | left stick, as far as it is pushed (or the d-pad) | the thumbstick at the left |
| Gas | W, ↑ | right trigger, as far as it is pulled | the bottom button (A), or the right trigger in the corner |
| Brake, reverse | S, ↓ | left trigger, the same way | the left button (X), or the left trigger |
| Drift, handbrake | Space | right shoulder or the bottom face button (A, ✕, Nintendo's B) | the right button (B); a thumb slid onto it from the gas keeps the gas down |
| Look round, behind | | right stick; click it | |
| Pause (resume, back on the road, change car) | Esc | Start | the pause button, top middle |
| Back on the road | R | Select | the top button (Y) |
| Pick another car | in the pause menu | in the pause menu | in the pause menu |

The left shoulder and the left face button also drift, the right face
button also brakes and the top one also puts the car back. In the picker
and the pause menu the d-pad or left stick moves, the bottom face button
picks, the right one goes back; in the picker Start drives, in the pause
menu Select puts the car back. The touch
buttons hide while a controller is used and come back on a touch.

## Tools

    flutter test tool/ui_shot_test.dart --enable-impeller --enable-flutter-gpu \
      --dart-define=OUT=<folder> [--dart-define=LOOKS=neon,retro:candy]

Pictures of the drive screen, the pause menu and the picker on the Retroid, a
phone and a big screen, in the game's look or any others.


    flutter test tool/shot_test.dart --enable-impeller --enable-flutter-gpu \
      --dart-define=OUT=<folder> [--dart-define=SHEETS=drift,jump]

`tool/dust_shots_test.dart`, run the same way, writes `dust.png`: what the
wheels throw up on each ground.

Review pictures from scripted drives (`drift`, `drift_compare`: all nine
cars on the same stick, `drift_cars`, `drift_lines`, `burnout`, `screen`...). `tool/feel_test.dart` prints the feel
in numbers (lean, bounce, walls, kerbs, landings, drifts), for tuning;
`tool/frame_time_test.dart` and `tool/bench_main.dart` measure loading and
frame times. For the big world: `tool/world_bench_main.dart` (the real app on a
drive, `WORLD_BENCH_LAPS` for a long one), `tool/world_frame_time_test.dart`
(what sending a tile to the graphics card costs a frame) and
`tool/world_memory_test.dart` (memory on a long drawn drive).
