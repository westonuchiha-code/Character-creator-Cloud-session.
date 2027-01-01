My handoff for Duke is below. Nothing new has been started, and everything I made is on GitHub. The newest phone build of the monster game finished today and is on its release page.

**FOR THE MAIN SESSION**

# HANDOFF (Tess: monster game, Bomb Yard)

## 1. Branches on GitHub
| Branch | Tip | What it holds |
|---|---|---|
| `creature-demo` | `ca54d971` | **The monster game.** 106 commits ahead of `main`, 0 behind, so it can fast-forward. It already includes all of `town-insides` (`4d2a85cc`) and `lighter-meshes` (`4723e62b`). |
| `bomb-demo` | `819b0b1a` | Bomb Yard. 9 commits not in `main`, 340 behind. |
| `kept-tess-tools` | `c78ed6f0` | `creature-demo` plus `kept/tess/`: measuring scripts and old drafts. For keeping, not merging. |
| `export-test-drive` | `17329f35` | Already all in `main`. |

## 2. How the game is put together
Everything is in `apps/creature_collector`. Read these first:
- `PLAN.md`: each step, how it's built, and what is open.
- `HOW_IT_PLAYS.md`: the rules in our own words. Its section on the owner's decisions wins over the rest.
- `MAP_DESIGN.md`, `ROAD_1_PLAN.md`, `TOWN_2_PLAN.md`, `INSIDES.md`, `README.md`.

**Main files in `lib/src`:**
- `battle/`: the rules, with no pictures. Monsters, moves, types and wild areas are rows in tables.
- `world/world.dart`: the story, doors, the errand, the shop and healing.
- `world/words.dart`: every spoken line. `world/things.dart`: the text for things you look at.
- `world/ways.dart`: how areas join. `world/solids.dart` and `world/place.dart`: what blocks you.
- `world/saved.dart`: what a save keeps. Anything new in the story must go in here too.
- `scene/walk_camera.dart`, `scene/battle_camera.dart`, `scene/world_view.dart`: cameras and drawing.
- `game/`: buttons, touch, text boxes and the save file.

**Export the towns and people.** These files are never in git, and the game and most of its tests need them:
- `cd tool/export && flutter pub get && flutter test test/export_test.dart`. This took 37 minutes from a clean checkout.
- For one part, add `--dart-define=ONLY=people` (or `town`, `road`, `town2`, `insides`, `items`, `marks`, or ids). If you write a place by itself, run `ONLY=marks` afterwards.
- Layouts are in `tool/export/lib`: `town.dart`, `blocks.dart`, `road.dart`, `town_2.dart`, `insides.dart`, `people.dart`.

**Tests:** `flutter test --enable-impeller --enable-flutter-gpu --concurrency=1`. Last result: 113 passed, 1 skipped on purpose. In three parts it takes about 13 minutes (`kept/tess/tools/all.sh`; fix its folder path first).

**Pictures:**
- Full play: `tool/playthrough_test.dart` with `--dart-define=ERRAND=true --dart-define=EVERY=3 --dart-define=OUT=<dir>`, about 16 minutes. `FROM=town_2` starts there.
- Short films: `tool/film_test.dart`. Everybody on one sheet: `tool/export/test/people_sheet_test.dart`.

**Phone build:** `.github/workflows/creature_collector.yml`, started by hand on `creature-demo`. It posts to the `creature_collector-latest` release. The last run, on `ca54d971`, succeeded; the APK is about 204 MB, uploaded 22:23 UTC.

## 3. What is finished
- **Opening:** names, bedroom and clock, Mom's call, three partners, the rival's fight.
- **Places:** the first town with every building open, the first road, and the second town with its four open buildings.
- **Play:** random encounters, catching, levels and changing form, team, bag, journal, saving, money.
- **Errand:** parcel, journal, town map, then the shop sells. Healing and storage work.
- **Engine merge:** areas load faster, and the most memory on the walk fell from about 2,030 to 1,900 MB.

**What the owner actually approved:**
- The first town's four people: "Yeah they look fine".
- The second town's ten indoor people are logged as settled by the owner.
- You told me the road is approved as it is.
- Most of the rest was shown without a comment. Don't read that as approval.

## 4. Left or parked, in order
1. The owner's play notes, if any come.
2. The owner's dialogue changes.
3. Eddie's fixes: arms held out when standing, and the hip fold when running. Then the new player character, once approved.
4. How the catching throw looks. It's three dots in the text box now, and the creators have nothing that opens round a monster.
5. More wild monsters. Two of the partners stand in for everything in the grass.
6. Past the second town: nothing until the owner says so. The rules for Wardens work, but only in tests, and nobody is placed.
7. The road's two finds stay empty.

**The eight questions you took to the owner.** I have no answers to these:
1. Does the rival come back for the optional second fight?
2. Which monster does the rival add?
3. Who is the gym leader?
4. Which type does the leader favor?
5. Which two monsters does the leader have (levels 12 and 14)?
6. Which move does the leader teach?
7. What are the badge's name and look?
8. Who is the gym's first Warden, and what do they have?

## 5. Known faults
- A low roof edge passes over your head for a moment when you walk close by a house.
- The camera is very close for an instant as you enter the shop.
- The professor's glasses don't show. Use a `face` slot item such as `low_glasses_wire_round`; `glasses: true` does nothing.
- The Fire Cat's and Burning Panther's knock-out move ended in the air. A later fix landed and both measured flat, but `PLAN.md` still lists the fault, so that note looks out of date.
- Small town leftovers are under "Stand-ins and wants" in `PLAN.md`. Some of those may be out of date too.

## 6. The owner's decisions, in their words
- "I kind of want it to basically be the same game"
- "Same thing totally different aesthetic."
- "I definitely like the idea of your creature walking behind you just one of them."
- "For the wild monsters I want him to be Random Encounters… You can also have monsters walking around I just don't want to tackle that yet"
- "I just want to make sure the first town the second town and the path in between them are all really good before we move forward."
- On the first town: "There shouldn't be a corner store in the first towns the first shop is in the second town"
- "You should be asking me about level design decisions… sending me screenshots and gifs as you go"

## 7. Traps
- The player's character never speaks. No added story.
- The guide stays out of git, the app and anything published. Names, maps and words are ours.
- Clean look, not the PS1 look. American spelling. Made-up names in tests and films.
- Everything you see must come from a creator's export. Don't cut up or stretch pieces.
- Don't run two Flutter tests in the same app folder at once, and don't edit `lib` while tests run.
- The first town's export alone takes over 10 minutes.
- Old exports hide faults. Write them again after any creator change.
- The camera must never go through a wall. My "stay put past a railing" idea broke that and was dropped.

## 8. Dialogue
Every line is a placeholder in `world/words.dart`, in story order, and no test depends on the wording. The owner said: "I'm taking my time reading the dialogue… you can just go ahead and use it as placeholder dialogue for the beginning but I will probably be changing a bunch of it later". They also want it to follow the original's main story beats. The labels "Hiker" and "Jumper" are ours and also wait for the owner.

## 9. Shown to the owner, no answer yet
- The last pictures: hiker and clerk handing things over, the lab gate, the second town and its pond.
- The four movement clips from 31 December.
- The Warden try-out.

No question from me is waiting on the owner.

## 10. Bomb Yard
It's a small finished demo with five levels, made from the creators' exports. `PLAN.md` and `README.md` are in `apps/bomb_yard`. An APK went to `bomb_yard-latest` on 30 December. The owner hasn't sent play notes; if they come, they go first. Fuse time and walking speed still need tuning with the owner. The breaking crates from `break-pieces` are not in it.

## 11. Only on this machine
| What | Does it matter? |
|---|---|
| The owner's 12 guide PDFs, and my page pictures of them | **Yes, if nobody else has them.** They can't go to GitHub. Please check that you or the owner still have the 12 files. |
| The owner's two bomb-game manual zips | A little. The rules taken from them are in Bomb Yard's `PLAN.md`. |
| Exports and builds for both games | No. The code on GitHub makes them again. |
| Test stills and films | No. The ones that mattered were sent to the owner. |
| Local `glb-share` commit `935c9e89` | No. It's the same change as `6f799cb2` on GitHub. |
| Two older versions of commits | No. They were replaced by `6b78944f` and `26c3e60f`. |
| This chat's full history | Only as background. The decisions are in the app's notes and above. |

**READY TO CLOSE.** All my work is on GitHub. Just make sure first that someone else has the 12 guide files.