# Scripts behind the Modern Synth's ready sounds

The finished sounds are in `packages/synth_engine/sounds`. These are the
recipes and scripts that wrote, levelled and measured them, kept so they are
not lost. They are working notes: not part of any app, and not tested.

- `batch*.txt`, `rows*.txt`: the sounds as short recipes, batch by batch.
- `build*.py` with `go*.sh`: write a batch's sound files and set their levels
  (`level.dart`). Never run an old batch again over sounds already in the
  repo; copy the newest pair for a new batch.
- `padcheck.dart`: does the touch pad change each sound? `spec*.py`: pictures
  of the sounds. `reel*.dart`, `enc.dart`: one file to listen to.
- `fuzz.dart`, `stuck.dart`: look for hanging notes. `cpu.dart`, `gcpu.dart`:
  speed. `cmpa.py`: compares two engines' output.

`SCRATCH` in a script stands for the working folder; write your own there.
