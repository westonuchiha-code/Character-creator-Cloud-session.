**HANDOFF: racing demo (Dale)**

**1. Branches**

| Branch | Tip | What it holds | Matters? |
|---|---|---|---|
| `main` | 675f37e2 | The whole racing demo, in `apps/test_track`. My last push was 3765e4e7; someone has since added a small world-loading fix (7b5c64c4). | Yes |
| `racing-demo-rest` | 8e79ddbb | One LOG.md note on where the demo stands. | Merge it, small |
| `kept-dale-rally-halfway` | 1da866d4 | Halfway state of the rally's dressing; finished on main. | Only as a safety copy |
| `kept-dale-tracks-halfway` | aca2508a | Halfway state of the three later tracks; finished on main. | Only as a safety copy |
| `kept-dale-scripts` | 4d68e79e | 86 helper scripts and agent briefs, in `kept/dale_scripts/`. Useful one: `cast.py` measures drawn walls against solid ones. | Handy, not needed |
| `race-roads` | e7d66137 | Creators' road work (Marco's, not mine). **13 commits not in main.** | **Yes, don't delete** |
| `sky-track` | 7176c8da | Creators' sky track, 3 commits not in main. The owner dropped it from this demo. | Parked |
| `racing-gaps`, `racing-rails` | ac745f05, d25699c1 | Already fully in main. | No |

**The 13 `race-roads` commits** are forks, hairpins, jumps (crests), a worked example, and fixes to rails and hill faces. Main lacks whole files from it:
- **Code:** `road_fork.dart`, `road_crest.dart`, `example/race_roads.dart`.
- **Tests:** five, for hairpins, forks, crests, corners and the example.
- **Overlap:** the rails work is partly in main by another route, so a merge will need care in `streets.dart`, `road_data.dart` and `grade.dart`.
- **The demo doesn't need it:** the five tracks build from main as it is.

**2. How it's put together**
- **Where to start:** `ARCHITECTURE.md`, `README.md`, `GAME_VISION.md` (the owner's words) and `EXPORT_ISSUES.md`, all in `apps/test_track`.
- **Driving:** `lib/src/sim`. Every feel number is in `tuning.dart`. The drift is `street_drift.dart`; the old one is kept as `KartTuning`.
- **Tracks:** designed in `tool/world_build`, exported with `flutter test tool/export_assets_test.dart`. That took about 15 minutes and 3.9 GB here, and the output is never committed.
- **Tests:** 24 files, run one or two at a time. All passed on the version I pushed; I haven't tested main since.
- **Phone build:** `.github/workflows/test_track.yml`, started by hand. It takes about 30 minutes and posts to `test_track-latest`. The current one is from 31 December (0887e101) and has everything.
- **Filming:** README, "Filming a drive".

**3. Finished, and what the owner said**
- **Done:** five mountain tracks, nine cars, controller-style touch controls, breaking rails, headlights, lap times, the new drift, calmer grass, cars put back when stuck, solid rock walls.
- **Look:** "looking really good. Very on track for what I've been expecting visually."
- **Grass:** "Much better."
- **Now:** "good stopping points until we have time to really sit down and polish them."

**4. Left or parked**
- Turning room in normal steering: "I feel like I don't get enough turning room." I only changed the drift. The steering limit is `steerCornerG` and `steerOverdrive`.
- A lower grass spray from the creators: 0.4 m at most, about a third of the light one's blades.
- Also still owed by the creators when I last checked on 30 December: car lamp glow, car shadow, road murals, shop signs.
- The big-world map (`tool/world_plan/v4`) and the tile loader are kept for a full game.

**5. Known faults**
- The Kei Van and Kei Truck are hard to hold in a drift. The test driver brushes rails when drifting, the Kei Van most.
- On the rally's steepest sand banks, some cars can't drive back up. The game puts them back instead.
- Cars stop 8 to 35 cm in front of the drawn rock at bumper height.
- In wild random launches a car can still, rarely, pass through a wall: 2 of 24 batches, against 5 before the fix.

**6. Decisions and traps**
- "let's stop calling them games okay they're demos". Five tracks and good driving, nothing more.
- "Make the drift feel more like Need for Speed Carbon, I think the Mario Kart thing sounds cooler than it feels."
- Sky and clouds only behind the tracks; no painted mountains or city.
- Use the creators' assets, never draw new ones. Ask before deleting, bringing back or adding anything.
- **Traps:**
  - If a test run suddenly uses all the memory, a damaged file in `build/test_cache` is the likely cause.
  - Two jobs must never write the exports folder at once.
  - GitHub reports this repository as public.

**7. Shown or delivered, not answered**
- The new drift: clip sent, and it's in the phone build. No verdict yet.
- The wall fix picture, and the rally jump clip.

**8. Only on this machine, gone when it closes**

| What | Matters? |
|---|---|
| 57 pictures and clips the owner sent here (18 MB): Carbon maps, circuits, game feel | **Maybe.** They're kept out of git by rule, and my notes on them are in `GAME_VISION.md`. The owner should still have the originals if they're on the phone; I can't check that. |
| 3 battle reference pictures (`review/refs/battle`) | Same as above |
| Review pictures and clips, about 340 MB | No. They can be made again, and the main ones are in this chat. |
| Exported tracks, old APKs, logs, generated files | No. They can be made again. |

No code or notes exist only here. Nothing is running.

**READY TO CLOSE**, as long as the owner still has the pictures and clips they sent here, or doesn't need them.