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
