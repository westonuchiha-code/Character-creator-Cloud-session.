# Room art: the pictures you can edit

Every picture drawn on the room's things (skateboard decks, posters, stickers,
the graffiti piece, the rug and clothes, the CRT's picture, kitchen fridge and
cabinet doors, jar labels, lockers, the vending machine, arcade sides, marquees
and screens, the mural, spray-can labels, door and window panes, and the wall
decals: tags, stickers, drips, splat, spill, crack) is a Pixel Forge file in
this folder: `deck_alien.pixelforge.json`, `poster_bolt.pixelforge.json`,
`gr_mural.pixelforge.json` and so on, 70 in all. The room reads its pictures
from these files.

`room_art.palette.json` holds every colour the pictures use (open it as a
palette in Pixel Forge if you want them handy).

## Edit a picture

1. Open Pixel Forge. In the folder menu choose **Open file from this
   computer...** and pick the file, for example
   `packages/room_kit/assets/art/deck_alien.pixelforge.json`.
2. Draw. Keep the canvas size as it is (the room expects that exact size) and
   leave empty (transparent) pixels empty where the shape is cut out.
   Extra layers are fine: they are flattened.
3. Press **Save** (Ctrl+S). It writes back into the same file in this folder.
   (**Save as...** goes to the Asset Locker instead, which does not change the
   room.)
4. In a terminal, in `packages/room_kit`, run:

       C:\src\flutter-3.50.1\bin\cache\dart-sdk\bin\dart.exe tool/bake_art.dart

   This copies the files into `lib/src/art_files.g.dart`, which is what the
   room code reads (the room cannot read loose files while it runs).
5. Rebuild or restart the app that shows the room. Your edit is there.

A test (`flutter test test/art_files_test.dart`) checks the files and the
baked copy agree; it fails with "run tool/bake_art.dart" if you forgot step 4.
It also checks that every file you have not touched is pixel for pixel what the
code draws (`originals.txt` remembers how each file started), so edited
pictures are simply skipped there.

## Start over from the code

The original code-drawn versions are still in `lib/src/skater_graphics.dart`,
`kg_graphics.dart`, `surface_art.dart` and `skater_art.dart`. To overwrite every
file here with them again (this throws away your edits and resets `originals.txt`):

    flutter test tool/export_art_test.dart
    dart tool/bake_art.dart
