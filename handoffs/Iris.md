# HANDOFF (Iris)

I checked GitHub again just now: no unpushed commits, nothing uncommitted, nothing running. `main` there is at `675f37e2`.

## Branches

| Branch | Tip | In main? | Holds |
|---|---|---|---|
| `jrpg-items` | `a1ac27c0` | yes | Plain JRPG items: cures, trinkets, flashlight, phones, spray can |
| `open-doors` | `4d01cb6e` | yes | Gates, doors and hatches that open; light on turned objects fixed in exports |
| `skin-marks` | `bc3a8cd6` | yes | 16 skin marks, each with a heaviness slider |
| `toast` | `18d48f11` | yes | Toast, toaster, a `mouth` point on every character, toast icon |
| `life-speed-icons` | `bf80610b` | yes | Life and speed icons |
| `clean-star` | `c6a9dcec` | yes | Clean look for the heavy blow's star (`blunt_heavy_clean`); the old one is still the default |
| `back-doors` | `5b7c7abf` | yes | Back and side doors, flat paving, ground past an area's edge |
| `sky-track` | `7176c8da` | **no, last 3 commits** | See "Parked". The sky tracks themselves (`54c3e98f`) are in main |
| `paving-and-edge` | `7e65afae` | no | **Don't join.** Older copy of work already in `back-doors` |

## The owner's word
- **Opened doors:** "Yeah the doors look right".
- **Skin marks:** yes, and the heaviness slider was the owner's request.
- **Sky track looks:** "It looks okay but I feel like the sky track should be like a separate thing". It is never to go over the open world.
- **Toast:** it stays in her mouth at its normal size.

**Shown, with no answer I know of:** back and side doors, flat paving, the ground past the edge, the clean star, the light on turned furniture, the toaster's shape (no photo, so it's ours), and the life and speed icons.

## Parked: the last 3 commits of `sky-track`
- **What they add:**
  - `cb709104`: sky tracks show in the far tiles and blocks, and clouds at tile edges are kept.
  - `205702eb`: **ordinary ground race tracks show there too.** Main has no far version of tracks, so their road surface disappears in the distance. This matters for the racing game.
  - `7176c8da`: docs.
- **To join:** merge the whole branch. It conflicts with main in `LOG.md`, `MANUAL.md` and `track_build.dart`. In `track_build.dart`, main and I may both have fixed the clouds lost at tile edges; keep one version.
- **Tests:** the last full run was on `cb709104`, with 1,075 passed and the 7 known failures. `205702eb` passed its own and the related tests only. The final run was stopped at 262 tests with no failures, so it needs a full run after joining.
- **Never built:** a place with only sky, meaning no land and clouds below. Every outdoor area still gets a slab of land.

## Tests
- **`back-doors`, full Room Creator run:** 1,230 passed, 7 failed. The app's room tests: 115 passed.
- **Old faults, not from my work:**
  - 7 in `battle_space_test.dart`: Palace hall, Town square, Market village, Roadside camp, Desert ruins, Windmill farm, Loading yard.
  - `realistic_fine_denim_test` and `realistic_jewellery_test`, last seen on main `741e2b0a`.
- **Seen on main on 2026-12-28, not rechecked:** a whole-place export missing `echo_cave.building.json`, 4 dances with limbs touching, an out-of-date rule list (push block, push crate, ladder), and a garage lift test that runs past its 2-minute limit.
- **To run them:**
  - In `packages/room_kit`: `flutter test --no-pub -j 2 test` (about an hour)
  - In `apps/character_creator`: `flutter test --no-pub -j 2 test/room*_test.dart` (about 4 minutes)

## Traps
- **Rounded school:** its export changed on purpose. Its front entry was solid in the collision.
- **Paving:** the pad under it sits one kerb lower on purpose. Raising it brings the waves back.
- **Past the edge:** the new ground is named `area_backdrop_ground`, `_1` and `_2`. Code that looks for the backdrop must skip them.
- **Late for Class:** it only shows the paving and edge fixes once it's exported again. Its stand-in areas `paveF`, `paveM1` and `paveM2` can then go.
- **Fridge, lockers and CD drawers:** they have an Open setting but no moving door. That was left on purpose.
- **Scrapyard sample:** on 2026-12-28 a test rewrote `the_scrapyard.room.json` on every run because it was out of date. Not rechecked.

## Only on this machine

| What | Matters? |
|---|---|
| 87 review pictures (`review/`) and more in scratch | No. They can be drawn again with the sheet tools on GitHub. I didn't check that each one was sent |
| Helper scripts, test output, builds, one throwaway test | No |
| Replaced drafts of uploaded work | No |
| This chat's full record | Only as history |

**READY TO CLOSE**