# Wizard School

A small 3D platformer made only of what the creators export. The plan, the
rules and who is making what: `PLAN.md`.

## So far
She walks, runs and jumps round a plain practice yard (not the game's yard).

| | Keyboard | Controller |
|---|---|---|
| Run (walk) | W A S D (with Shift) | left stick (pushed a little) |
| Jump | Space (let go early: a hop) | bottom button |
| Turn the camera | left / right arrows, mouse drag | right stick |
| Camera behind her | C | left shoulder, right stick click |
| Pause | Escape | Start |

On a phone: thumb on the left half runs, a drag on the right half turns the
camera, a tap jumps, until the Game UI's own stick and buttons are here.

## The creators' files
Not in git. Write them first (the girl takes about two minutes):

    cd tool/export && flutter pub get && flutter test test/export_test.dart

`--dart-define=ONLY=yard,wand` writes some of them. A new move for her: add
it to `girlMoves` in that file and run with `ONLY=girl` and `SLIM=true`.

## Where things are
- `lib/src/feel/tuning.dart`: every number that sets how it feels.
- `lib/src/sim/`: what is solid; her running, jumping, falling. Nothing drawn.
- `lib/src/scene/`: the place and her, from the exported files.
- `lib/src/game/`: controls, camera, one place being played, the screen.
- `flutter test`: includes minutes of random running and jumping in the yard.
- Pictures: `flutter test --enable-impeller --enable-flutter-gpu
  --dart-define=OUT=<folder> tool/shot_test.dart`.
