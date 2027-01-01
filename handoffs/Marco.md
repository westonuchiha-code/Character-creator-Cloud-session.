**HANDOFF** (Marco, for Duke)

Everything I built is on GitHub. Nothing is running, uncommitted or stashed.

## 1. Branches
Main is `675f37e2`.

| Branch | Tip | What it holds | In main? |
|---|---|---|---|
| `road-murals` | `34d77c12` | Murals and painted walls on mountain roads, with main already merged in | No, 6 commits |
| `race-roads` | `e7d66137` | Banked hairpins, crests and jumps, forks (also on bridges and viaducts), the pavement corner fix, and the worked example for Dale | No, last 13 commits |
| `jrpg-gap-study` | `aba78f43` | One document: `apps/character_creator/docs/JRPG_GAP_STUDY.md` | No, 3 commits |
| `realistic-rooms-mockup` | `5dd60b01` | Mock-up tool only; nothing uses it. The real switch is already in main | No, 1 commit; merging is optional |
| `kept-marco-old-drafts` | `538bcba4` | Five old drafts, kept as history only | **Don't merge** |

- **Inside `race-roads`:** `rails-posts`.
- **Already in main:** `hill-faces`, `shooting-enemies`, `realistic-switch`, `wasteland`, `claude/car-paint-livery` and `loose-tests`.

## 2. Finished, and what the owner said
- **Gun enemies (J11):** the owner said "Keep all, that's enough". They're finished and in main, but `MASTER_LIST.md` still says IN PROGRESS.
- **Race roads and murals:** built and shown. I have no "looks good" from the owner for either.
- **Tank and dog roughs:** turned down ("both look pretty bad"). The dogs belong to the dog creator. A new tank needs the owner's yes, on Fable.

## 3. Still to do
1. Join `race-roads` into main, then `road-murals`.
2. Merge the gap study. `MASTER_LIST.md` names it as its source, but the file isn't in main.

**Left out of the murals:** tunnel mouths, viaduct piers and barriers, and the farthest blocks of a big world.

## 4. Joining `race-roads` and `road-murals`
I only did trial merges, and resolved nothing. In general, keep both sides.

- **`race-roads` into main clashes in 6 files:** `LOG.md`, `CATALOGUE.md`, `catalogue/rooms.md`, `every_option_rooms.dart`, `grade.dart` and `mesh_tags.dart`.
- **`road-murals` with `race-roads` clashes in 9:** the first five above, plus `EXPORTS.md`, `room_roads_test.dart`, `road_data.dart` and `streets.dart`.
- **`mesh_tags.dart`:** take main's `parts = 1024`, not 64.
- **`grade.dart`:** the clash is in the imports. Start with main's two lines and let the analyzer confirm.
- **`streets.dart`:** keep both the `murals:` and the `fork:` lines.
- **Bridge walls:** keep the `race-roads` version. The older one puts a breakable wall across a fork's mouth.
- **Catalogue:** don't merge it by hand. Print it again from `apps/character_creator` with `flutter test tool/catalogue_test.dart`.
- **Not tested together:** murals on a road that forks, or on a banked hairpin from `race-roads`.

**Afterwards, run:**
- In `packages/room_kit`: `flutter test -j 3 $(ls test/*_test.dart | grep -v "flush_test\|realistic_things")` (about 35 minutes)
- In `apps/character_creator`: `flutter test test/every_option_room_test.dart test/room_roads_test.dart test/catalogue_test.dart`

I also sent `zz_golden2_test.dart` in this chat. It shows whether areas still export byte for byte the same:
1. Copy it into `packages/room_kit/test`.
2. Run it with `GOLD=<file>` before and after the join, then compare the two files.
3. Delete it; never commit it.

## 5. Tests
- **`road-murals`:** the full `room_kit` run had the 7 old `battle_space` failures. Three mural tests also failed, because the run began before the last fix. They passed when rerun, as did the Character Creator tests above.
- **`race-roads`:** the full run was at `22a158a6`, with the same 7 old failures and one faulty jump test, since fixed. After the later commits I reran only the 78 related tests.
- **Not run on either:** `flush_test` and the `realistic_things` tests.

## 6. Known faults and traps
- **Mural setting:** murals carry `depthBias` 0.4 so the wall doesn't show through from afar. Tiny specks can remain. A car scraping the wall might get a thin edge of mural drawn over it; I haven't tested that.
- **Forks:** a fork inside a tunnel, or with only one of its roads on a bridge, gets the marker `forkOffLand`.
- **Builds:** pushing changes to the creator or its packages starts `creator_fast.yml`, unless the last commit says `[skip ci]`.

## 7. Shown to the owner, no answer that I know of
- Race roads and murals: do they look good?
- The gap study's open decisions: how the tank is made, which guns, the world map, and portraits.

## 8. Only on this machine, gone when it closes
- **The owner's screenshots and video matter most.** There are 73 pictures in `review/refs`, and 67 of them are direct copies of files uploaded here. They can't go on GitHub. My written notes on them are in main (`docs/JRPG_PICTURE_LIST.md`), but J2 may need the originals. **Check that the owner still has them before closing.**
- **Finished sheets in `review/sheets`:** minor. The road, mural and gun enemy pictures were sent in this chat, and the road and mural sheets can be drawn again.
- **Scratch files:** don't matter. They're test logs, throwaway scripts and early drafts of code that was finished later.

**READY TO CLOSE** for all code and documents, once you've checked that the owner still has those screenshots and the video.