**HANDOFF: XAVIER, 23:46 UTC, 1 Jan 2027**

**1. Branches, all on GitHub**
- **Waiting to join `main`:** `lighter-meshes` at `4723e62b`, two commits straight on top of `main` (`675f37e2`, still the tip on GitHub). If `main` doesn't move, it joins as a plain fast-forward.
- **For reference only, not to join:** `kept-xavier-scripts` at `150400c5`.
- **Nothing new on my other branches here:** `next-join`, `next-main`, `platforms`, `pit-platforms`, `break-pieces`, `power-core`, `bigger-monitor`, `export-gaps`, `pack-speed`, `school-props`, `unstick-exports`. None has a commit that isn't on GitHub.

**2. Results so far on `4723e62b`**

| | Pieces |
|---|---|
| Passed | 125 |
| Failed | 12 |
| Running | 4 |
| Not started | 609 |

- **Old faults, the same on `main`:**
  - `every_option_character`: its 20-minute limit
  - `every_option_room`
  - `pack_faces`
  - `puppet_stage`: three tests
  - `realistic_fine_denim`
  - `sock_shoe_fit` part 2: Mini only
- **`cloth_moves`, parts 0 to 3:** the Small and Large frames match `main`, and so do the jeans on the NPC bodies. The NPC skirt and tasset timeouts weren't compared.
- **Still open:**
  - `random_export`: passed on `main` in 3 min 49 s, ran past 5 minutes here
  - `sock_shoe_fit` part 3: also fails on `main`, but timed out here before printing its list

**3. What is left, in order**
1. Run `sc/l/run.sh` four at a time, in rounds of up to two hours, until all 750 pieces are done.
2. Run `sc/l/cmp.py` after each round to compare failures with `main`.
3. Run `sc/l/ab2.sh`: `random_export` on both versions side by side.
4. Run `flutter test -j 1 --ignore-timeouts --name "in every move of the .glb" test/sock_shoe_fit_test.dart` in `apps/character_creator`, then compare its list with `main`'s.
5. Report and stop. The join into `main` needs the owner's own yes.

**4. Traps for the next join**
- Never run two tests at once in `apps/test_track` or `apps/wizard_school`: they rewrite shared assets and fail falsely.
- `flutter pub get` rewrites several `pubspec.lock` files. Don't commit them.
- Those two apps' `assets/exports` folders are git-ignored, so a fresh checkout doesn't have them.
- When joining, keep both sides of `LOG.md`, and reprint the Character Creator catalogue instead of merging it.
- Tests with fixed lists (props, effects groups, face packs) can go out of date after a join. Extend them, never loosen them.
- Some time limits fail only because the machine is busy. Check with `--ignore-timeouts` on both versions.

**5. Only on this machine**
- The logs and results of this run and of `main`'s. If the machine closes, this run starts again from zero and the `main` side of the comparison is lost.
- The git-ignored export files, which can be made again.

**Questions:** none.