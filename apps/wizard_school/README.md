# Late for Class

A small 3D platformer demo made only of what the creators export. The plan, the
rules and who is making what: `PLAN.md`.

## What you do
Run from her front door toward school with the toast in her mouth, before the
time is up. Look out for the dogs, the cat, the cars and the man with the
monitors: a knock costs health and time, and the first one costs the toast.
Time, coins, health and toast make the grade. Then again, to beat it.
(The older yard, `loadPlay` in `lib/src/game/play_page.dart`, still works.)

| | Keyboard | Controller |
|---|---|---|
| Run (walk) | W A S D (with Shift) | left stick (pushed a little) |
| Jump | Space (let go early: a hop) | bottom button |
| Talk (and move the talk on) | E, Enter (or Space) | right button (or jump) |
| Turn the camera | left / right arrows, mouse drag | right stick |
| Camera behind her | C | left shoulder, right stick click |
| Pause (go on, start again) | Escape | Start |

On a phone the same controller is on the screen: two sticks, four buttons,
Start at the top. A drag anywhere else turns the camera too.

## The creators' files
Not in git. Write them first (each person takes about two minutes):

    cd tool/export && flutter pub get && flutter test test/export_test.dart

`--dart-define=ONLY=yard,wand` writes some of them (street, animals, cars, drivers, things, carrier, yard, wand, girl, effects, touch,
teacher, coins, toast, ui, font). A new move for her: add
it to `girlMoves` in that file and run with `ONLY=girl` and `SLIM=true`.

## Where things are
- `lib/src/feel/tuning.dart`: every number that sets how it feels.
- `lib/src/sim/`: what is solid; her running, jumping, falling. Nothing drawn.
- `lib/src/scene/`: the place and her, from the exported files.
- `lib/src/game/`: controls, camera, one place being played, the screen.
- `lib/src/game/street_story.dart`: the street's coins, cars, dogs, cat, man.
- `lib/src/game/yard_story.dart`: where the coins lie, what the teacher says.
- `.github/workflows/wizard_school.yml`: the phone build, started by hand only.
- `flutter test`: includes minutes of random running and jumping in the yard.
- Pictures: `flutter test --enable-impeller --enable-flutter-gpu
  --dart-define=OUT=<folder> tool/shot_test.dart`.
  The street: `tool/street_close_test.dart` (everyone close up),
  `tool/touch_shot_test.dart` (the touch controls), and
  `tool/street_video_test.dart` with `SCENE=start,dogs,cat,car,man`, then
  `tool/export/bin/gif.dart`.
