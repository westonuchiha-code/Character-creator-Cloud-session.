**HANDOFF, from Rex to Duke (main session)**

**1. Branch**
- `far-fixes`, tip `eddca97b`, is on GitHub and everything is committed.
- It is 10 commits ahead of main (`675f37e2`) and 0 behind, so it joins with no overlaps.
- **It holds:**
  - Width and Depth in bigger steps, or typed.
  - Export in tiles, in the background.
  - The preview of areas past 200 m.
  - Slivers joined to the tile beside them.
  - True shapes for far buildings.
  - The join with main, and issues 28 to 30.

**2. Ready to look at (the owner hasn't approved it)**
- **28:** flat roofs stay flat in far tiles and far blocks.
- **29:** far blocks are lit by their lamps at dusk and at night.
- **30:** far files list only the pictures they draw with.
- **Also fixed:**
  - Big areas now get their viaduct lamps and their own lamp brightness.
  - A 1 cm day and night difference in one building's far shape no longer stops the export.
- WORLD_FORMAT.md and LOG.md are updated.

**3. Left, in order**
1. **Find out whether the Room page failure is main's.** Run this on main, then on `far-fixes`, from `apps/character_creator`:
   `flutter test --timeout=none --plain-name "Room" test/every_option_room_test.dart`
   - If main fails the same way, it's an older fault. If not, start with this branch's changes in `glb_export.dart` and `build.dart`.
2. **Run the same comparison for the dances:** `flutter test test/dance_room_test.dart` (under a minute).
3. **Run what hadn't finished** (section 4).
4. **Mark 28 to 30 as fixed** in `apps/test_track/EXPORT_ISSUES.md`. That is Dale's file, so I left it.
5. **Join `far-fixes` into main.**

**4. Tests** (times are with three runs going at once)

*Passed on the final code*
- Far light, far and lights tests: 11 passed, 3 min.
- Change test, normal run: 4 passed, 6 skipped, 7 min.
- Export, big and lists tests: 10 passed, 3 skipped, 2 min.
- Other world and export tests: 112 passed, 19 min.

*Failed*
- **Room page options:** 24 choices change only the file's data, not the model. They are mostly mountain roads, plus bank easing and lamps under a viaduct. I don't know yet whether it's old or new.
- **Dance test, Kei and Bo:** legs pass 2.6 to 3.4 cm into each other. It's probably an old fault, because the character and dance code is the same as main's.

*Not finished*
- **Creator room tests:** 56 passed and 3 failed (the ones above) after 20 min. Still to run: the rest of `test/*room*_test.dart`, `big_area_test.dart` and `world_*_test.dart`. The big area, world job and world page tests passed after the join (1 min), but not yet on the final code.
- **Every kind of change:** 8 passed after 17 min. From `packages/room_kit`:
  `flutter test --timeout=none --dart-define=EVERY_CHANGE=true test/world_changes_test.dart`
- **The comparison on main:** had only just started.

*Never checked:* a real graphics card, a phone, or a 2 km export from the page.

**5. Known faults**
- Far-block roads are one dark colour with no pale pavements, even by day. They were like that before.
- The first change after opening a 1 km town took 24 to 28 s when I last measured it, before the later changes.

**6. Traps**
- A far file must have the same mesh at every time of day, or the export stops with "its accessors are not its own file's". So a building's outline skips parts marked `litWhen`.
- `worldLights` must list the same lights as the full build. Any new kind of lamp goes in both places; `world_lights_test.dart` checks lamps and viaducts.
- Far blocks average lamp light over `farBlockSpread`. `world_changes.dart` uses the same number to choose which tiles to export again.
- An area with open sea is exported whole again after any change to its water or land.
- Give each test run its own `--dart-define=RUN=<name>`, and run three at most.

**7. Shown to the owner, no answer yet**
- The far town before and after pictures, at dusk and at night.
- The earlier pictures of the big-area preview and the Export in tiles page.

**8. Only on this machine; none of it matters**
- `join-check` and `join-check-2`: old trial joins. Every branch they joined is already in main.
- An old helper folder with one loose script, already saved in `7641e85f`.
- A generated car data file in an old copy of main.
- Scratch test scripts, pictures, logs and trial exports. The useful checks are now permanent tests, and the key pictures are in this chat.
- A backup bundle, older than what's on GitHub.

**READY TO CLOSE.** Closing stops the three unfinished runs, and the commands above repeat them.