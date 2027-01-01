The handoff is ready. All my work is on GitHub, and Duke can take it from here.

## HANDOFF (for Duke)

### 1. Branches
- **`cast-from-photos` at `a17b81c9`** is the only one still to merge. It's 111 commits ahead of `main`. It has the 47 ready-made people plus Milo, the Face page with the owner's face parts, Chloe's clothes and Kurt's `more-hair` (`ad5ce91c`).
- **My older branches are already fully in `main`:** `photo-poses`, `monster-attacks`, `element-monsters` and `moving-shadows`.

### 2. Finished and approved
- **Approved by the owner, through you:** everybody's new faces, and the clothes on 23 people.
- **Finished, not yet approved:** shaped beards. Rafe, Theo, Harjit, Frank and Marcus wear `low_beard_short`, and Alden wears `low_beard_wavy`.
- **Fixed for every beard:** the gap by the chin. The beard is now `doubleSided` in `body_glb.dart`.
- **The owner on Milo:**
  - "So the character you make with this face should be them character you use for all the testing and stuff it should be the main male character"
  - "Give him a more like wild unkempt sort of long hair"
  - "Or just whatever we have that's the closest to that"
  - "I would give him a darker wardrobe"
- **Milo now:** `low_hair_rock_layers`, round glasses, open flannel, shredded jeans and buckled boots. Leave him as he is unless the owner asks.

### 3. What's left, in order
1. Run the unfinished tests in section 4.
2. Get the owner's word on the six beards.
3. Merge into `main`.

Run each test from its own folder with `flutter test --no-pub test/<name>.dart --timeout 20m`.

### 4. Tests
**Passed on the beards work:**

| Test | Time |
|---|---|
| `hair_over_clothes_test` | 11 min |
| `cast_people_test` (98 checks; only comments, log and catalogue changed since) | 3.5 min |
| `realistic_beard_test`: gap check, and fit on every head and size, both bodies | about 3 min each, 4 at once |

The catalogue was regenerated, but its own test hasn't been run since.

**Running now, no result yet:** `hair_through_test`, `earrings_under_hair_test` and the other parts of `realistic_beard_test`.

**Not started since Kurt's hair was merged:**
- **In `packages/character_kit`:** `hair_pieces`, `skin_marks`, and `realistic_` + `hair`, `wear`, `film`, `colours`, `ps2`, `head`, `glasses`, `accessories`, `jewellery`, `gear_pages`, `face`, `face_parts`, `lips`, `face_moves`, `creature_face`, `ear_defenders` (about 7 min), `trousers`, `fine_denim`, `panels`, `chest`, `carry`.
- **In `apps/character_creator`:** `catalogue`, `clothes_fit_export`, `body_use`, `plain_hair`, `non_anime_keys`, and `realistic_` + `page`, `face_page`, `preview`, `marks`, `cloth_markers`.

**Old failures, from before my work or from Chloe's branch:**
- `dance_room_test`: Kei's and Bo's legs.
- `realistic_fold_test`: the woman in the striped tee.
- `realistic_jewellery_test`: Chloe's `6a7e860b` fixes it.
- `hair_through_test` and `realistic_hair_test` failed before Kurt's work. Not rechecked since.

### 5. Known faults
- The painted moustaches look blurrier than the shaped beards, most of all on Frank.
- A hairline of daylight shows between the ear and the head on some heads, with or without a beard.
- `low_bomber_clear` loses its plastic in a ragged strip at the front of the neck, so Echo kept the old jacket.

### 6. Decisions and traps
- **Edit `cast_people.dart` directly.** Then run `WRITE=true flutter test --no-pub test/cast_people_test.dart` in `apps/character_creator` to rewrite the character files. My old generator script would undo the beards.
- **In a character's file,** `beard` sits at the top level, not under `accessories`.
- **`face_more.g.dart` holds pixels from the owner's face-part pictures.** The owner approved uploading them.
- **Don't use** `low_hair_pieces_messy` or `low_hair_pieces_long` on these people. Kurt has since redone both, and the owner hasn't judged them on these people.
- **Anand** keeps a painted goatee, as they weren't on your list.
- **`realistic_beard_test` is slow.** Run it in parts with `--plain-name`; the whole file ran past my 10-minute limit.

### 7. Shown to the owner, not answered
- The sheet of six beards.
- Milo's other two dark outfits (leather jacket, black denim). This is optional.

### 8. Only on this machine
- **The photos of people and the face-part pictures the owner sent.** They matter only for matching someone to their photo again. They're in this chat and must never go in git.
- **Review sheets.** The finished ones were sent here; the rest are drafts and don't matter.
- **Scratch scripts, test logs and trial copies of the beard fix.** They don't matter.
- **Test results still running.** They'll be lost on closing, so rerun those tests.

**READY TO CLOSE**