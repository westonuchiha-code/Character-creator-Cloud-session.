# The race tracks: how they are made and exported

A track is written corner by corner in `race_tracks.dart` (its line, heights,
banks, hillsides, gaps in its rails, signs, level places), read by
`road_line.dart`, given land by `land.dart`, turned into a Room Creator design
by `to_design.dart`, dressed from the catalogue by `dress.dart`. Its race
(line, start, finish, checkpoints, grid, jumps) comes from `race_data.dart`.
Nothing is modelled here: every piece is the creators'.

## The last export (after a change of the creators or of a track)

From `apps/test_track`, one after the other (about 10 to 15 minutes a track
with every time of day, 5 GB of memory):

```
flutter test tool/world_build/build_test.dart --dart-define=EXPORT=false
flutter test tool/world_build/drive_test.dart
flutter test tool/world_build/export_test.dart --dart-define=TRACKS=switchback
flutter test tool/world_build/export_test.dart --dart-define=TRACKS=ridge_run
flutter test test/race_tracks_test.dart
flutter test tool/world_build/shots_test.dart --enable-impeller \
  --enable-flutter-gpu --dart-define=OUT=<the repo>/review/world/tracks
```

1. writes `designs/<id>.room.json` and `<id>.track.json` (committed) and names
   whatever the kit would change (`NOTE`);
2. drives them on the kit's own land, unexported: three cars, both ways, over
   the edges;
3. writes `assets/exports/<id>/` (never committed), in the clean look, every
   time of day, far tiles and far blocks. In parts instead of whole:
   `--dart-define=PART=1/3`, then `2/3`, `3/3`, then `--dart-define=JOIN=true`.
   Its `work/` folder is the exporter's own (for `TILES=`): not the game's;
4. drives the folders through the app's loader: start, laps, the timed run;
5. draws them as the app shows them (`TRACKS=`, `SHEETS=day` or `night`).

## What to keep

- The start and the finish stand on 16 m of level road either way, on open land
  (no `hill`): the kit's gantry is a 4 m track of its own, which levels the
  land round it.
- The land under the road is one even slope between the start and the finish
  (`_bed`), the pieces' `rise` only what the road leaves it by: the kit takes
  the land's height at every joint.
- A jump's lip, a bend's bank and a hillside go together; the kit's grade limit
  is 14.2% (`NOTE` when a piece passes it).
- Only grounds that bend may be painted beside a road; none is painted now.
- Land that hardly bends costs a quarter of the triangles: `land.dart` has long
  swells and no short bumps.
