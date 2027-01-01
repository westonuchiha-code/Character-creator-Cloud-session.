# Creature Collector (working name)

A demo: a creature collector with a dark, foggy feel, made only of what the
creators export. Android only; `.ci-skip` keeps it out of the builds for now.

## The first town
Six buildings round a cobbled square, a lake, the lab, woods all round, and a
track north through the tall grass. `tool/export/lib/blocks.dart` holds the named
blocks it is made of (each house, street stretch, the lake's edge, each run of
woods); `town.dart` sets them down (`townLayout`). A later town picks its blocks
and sets them down its own way. `MISSING_PIECES.md` lists what is still wanted
from the Room Creator.
`townWays` is every way people walk; nothing may stand on one.

    cd tool/export && flutter pub get
    flutter test test/town_test.dart
    flutter test --enable-impeller --enable-flutter-gpu \
      test/town_view_test.dart --dart-define=OUT=<folder>

The second writes `assets/exports/town.glb` (not in git) and its pictures.
`test/pieces_view_test.dart` pictures every building shape, plant and ground
there is to choose from.

## Building it for a phone
`.github/workflows/creature_collector.yml`, started by hand only. All that the
game reads is written by one command (in `tool/export`), then the app is opened
with it before the APK is made:

    flutter test test/export_test.dart

(Beside each place it writes `<id>.marks.json`, read at the start in the place's
stead. A place written by itself needs its marks again: `--dart-define=ONLY=marks`.
People are written with only the pictures the game shows. What they hold out to
you, `item_potion.glb` and `item_parcel.glb`, is `ONLY=items`, shown by
`lib/src/scene/held_view.dart`.)

`tool/playthrough_test.dart` plays the whole game as a new player would, through
the app's own page with fingers or a controller, and pictures it.
`--dart-define=ERRAND=true` goes on to the second town and back with the parcel,
in at every door and a word with everybody; `EVERY=3` adds a still every three
seconds of walking and `FROM=town_2` starts there.

The touch controls never lie over words or choices: on a wide screen the boxes
sit between them; on a nearly square one (the handheld) they step aside while
there is something to read or to pick, and a finger works that itself: a tap on
a choice picks it, a tap beside a list goes back, any other tap goes on, and a
drag is the stick. `test/touch_test.dart` checks both.
