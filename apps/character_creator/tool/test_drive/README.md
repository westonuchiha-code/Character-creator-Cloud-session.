# The export test drive

Exports a small RPG's worth of things with the app's own export code,
then loads the files back as a game would and plays them. Nothing here
is in the app. Run in `apps/character_creator`, with one `OUT` folder:

1. `flutter test tool/test_drive/export_pack_test.dart --dart-define=OUT=<dir>`
   writes the game pack (about 2 minutes), the Game UI pieces and item icons.
2. `flutter test tool/test_drive/audit_test.dart --dart-define=OUT=<dir>`
   prints sizes, clips that go under the floor, float, pop or jump at
   their loop, effects a clip names that the pack lacks, and each room's
   marks and doors. It prints; it does not fail on what it finds.
3. `flutter test --enable-impeller --enable-flutter-gpu tool/test_drive/play_test.dart --dart-define=OUT=<dir>`
   draws a line-up, a walk to a house, a room with a chest and a talk, an
   equip screen and a battle into `<dir>/shots/`. Look at the pictures.

`game.dart` is the game's side: it reads only the exported files.

Exporting twice into one `OUT` writes `Drive 2` beside the first pack;
`pack_at.txt` names the newest, and steps 2 and 3 read that one.

## The two demos' packs

`demo_packs_test.dart` writes a JRPG's pack (three anime people, an old
one and a child among them, a non-anime one, gear, items, a dog, the scrap
ape, a town, a battle place, a dungeon, every effect, menus, fonts), a
racing game's (a plain, an armed and a wrecked car, a driver, a track, a
street, the HUD) and a fight's sounds, with the seconds and bytes of every
file in `<dir>/<pack>.times.json` (about 6 minutes).
`demo_packs_read_test.dart`, with the same `OUT`, opens every file and
checks them against `pack.json`. `character_time_test.dart` says where a
character's export time goes.

## The racing game

The same for a racing game, with an `OUT` folder of its own:

1. `flutter test tool/test_drive/race_pack_test.dart --dart-define=OUT=<dir>`
   writes every car body, two drivers, a race track at each time of day,
   roads, a street with an auto shop, a garage and two racing HUD styles
   (about 2 minutes).
2. `flutter test --enable-impeller --enable-flutter-gpu tool/test_drive/race_play_test.dart --dart-define=OUT=<dir>`
   checks the track's grid, respawns and driving lines against its ground
   and draws every car shut and open with a driver, the grid by day, dusk
   and night with a HUD, the ramps and the jump, tyre marks, damage, every
   kind of racing effect, a fire, a wreck, the lift, the auto shop and
   traffic into `<dir>/shots/`. Look at the pictures.

`race_game.dart` is the racing side: the car, its driver, its effects and
the HUD, on top of `game.dart`.

A boss's battle, for one big monster and its battle place (frames for a
GIF in `<dir>/shots`; `<dir>` is a pack with `rooms/`, `monsters/` and
the party's `characters/`):

`flutter test --enable-impeller --enable-flutter-gpu tool/test_drive/boss_play_test.dart --dart-define=OUT=<dir> --dart-define=PLACE=<room> --dart-define=BOSS=<monster>`
