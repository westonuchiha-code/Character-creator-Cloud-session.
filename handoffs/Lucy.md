**HANDOFF** (Lucy, for the main session)

**Branches on GitHub**
| Branch | Tip | What it holds |
|---|---|---|
| `town-insides` | `4d2a85cc` | The second town, outside and inside, its sixteen people and the young dark pine. 33 commits not in `main`; a trial merge today was clean. |
| `kept-lucy-scratch` | `fa6e20a9` | `town-insides` plus 96 helper scripts in `kept/lucy_scratch/`. Not for merging. |
| `kept-lucy-merge-test` | `1e2e44ba` | An old trial merge. Not for merging. |

My older branches are all in `main`: `creature-town`, `open-sea`, `ground-blends`, `loose-outdoor`, `lighting`, `boss-junkyard` and `ape-doors`. `dark-woods`, `five-windows` and `round-shadows` exist under those names only here, but every commit is in `creature-town`.

**Finished and approved by the owner**
- The second town's layout and its six outside people.
- The insides: healing house, shop, toadstool house, and cone house with its bedroom.
- The ten inside people.
- Earlier, the road sizes.

**Finished, not separately approved**
- The young dark pine (`ntdPineYoung`), in original, rust, ashen and wine. It has export, test and manual entry.

**Left or parked**
- No second-town building work is left. The hall stays shut and has no inside.
- Exports aren't in git. In `apps/creature_collector/tool/export`:
  - Rooms: `flutter test test/insides_test.dart --dart-define=GLB=../../assets/exports`
  - People: the same command with `test/people_test.dart` (about 30 seconds each for the ten inside people, longer for anyone with every move)
  - The town: see `TOWN_2_PLAN.md`
- Ideas not ordered: a game picture on the realistic TV, darker room corners (test only until the owner says yes), and people still missing from the first town.

**Tests**
- **Room Creator, full suite:** 1,479 passed, 7 failed.
- **The 7 are an old fault, not investigated:** `battle_space_test.dart`, "a battle has clear ground": Palace hall, Town square, Market village, Roadside camp, Desert ruins, Windmill farm, Loading yard.
- **Passed at their last run:** insides 58, second town 9, and the people tests.
- **Not rerun after merging with today's `main`:** anything. The trial merge only checked for conflicts.
- `junkyard_sample_test` can hit its 30-second limit on a busy machine; it passes alone.

**Decisions and traps**
- The guide is for style and progression, never an exact layout. Caves are to be redesigned as 3D mazes. See `MAP_DESIGN.md`.
- Keep the unusual building shapes, and never suggest old wooden houses. Every house can be entered, and extra homes only have people to talk to.
- Windows match inside and out and aren't seen through. Keep fog light, rooms uncluttered, and bushes off paths.
- People are realistic, with no long skirts or coats.
- Room names must match the door's `room` and the exit's `to` exactly.
- Sliding windows are always 3 cells wide. One that overlaps another or doesn't fit is dropped, and the room then refuses to build.
- A solid loft takes the wall and floor finish; an open one comes out in stone.
- Seated men need a height of about 0.90 to 0.92 to fit the chairs and bench. A test checks this.
- The `counterStand` move is too high for both counters, so staff use `standEasy` or `standHandsBack`.
- Every colourable piece needs 4 or 5 colourways, counting the original.
- `heal_inside.glb` and `store_inside.glb` changed when four people's marks moved, so Tess needs fresh exports.
- The GitHub repository is public.

**Shown to the owner and unanswered:** nothing.

**Only on this machine**
| What | Does it matter? |
|---|---|
| The owner's guide (12 PDFs) and the page pictures made from it | **Yes, for the next town.** It can't go in git, so the owner would have to send it again. |
| The owner's reference photos (tall grass and others) | A little. The grass is built, but they'd need resending for rework. |
| Exported files (469 MB) | No. They can be made again. |
| Review pictures, GIFs and test logs | No. Most can be made again, and the finished ones were sent in this chat. |
| Furniture list and small guide helper scripts | No. |

**READY TO CLOSE.** All the work is on GitHub. Before you close it, make sure the owner still has the guide PDFs, because the copies here will be gone.