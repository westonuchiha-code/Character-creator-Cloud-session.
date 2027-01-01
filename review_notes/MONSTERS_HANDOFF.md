# Monsters: handoff, 2027-01-01 (helper session GUNNER)

## Owner's latest orders
- "Finish all of it and upload it, don't start anything new" (so: finish the stone scorpion and stone slimes only).
- On hold until the owner says: creatures made entirely of geode, of gold cubes, of crystal; lava; more electric, glowing sea looks, other elements.

## Branches
- monster-rock 5380fd82: everything below, plus the stone work. UNFINISHED. Contains monster-roster, monster-fairy and monster-slime whole.
- monster-rock-wip: monster-rock plus the speed work in slime/stone.dart. Not proven identical.
- monster-roster df158f8a: flesh cubes, two batches of fairies, electric, pets' throats. Finished; tests passed (other kinds 365 and 1 mended, app 317).
- monster-fairy d0961b06: same fairies, already in the roster.
- kept-gunner-notes: these notes.

## What the owner said
- Rock: "I think I was misunderstood about the rock thing I thought they would be made out of rocks not that they would just have rocks f****** copy pasted on to them".
- Stone scorpion: "Yes pretty much just be mindful of the clipping that's going on there". The ready-made shows TWO eyes; keep it so.
- Ten stone slimes (sheet sq7, 3106b59d): "Yes". Shapes, stones, faces and breaks frozen.
- "Also what happened to the cube slimes I thought we were doing Cube slimes": the cube leads every new slime look.
- Use our own photo textures wherever they fit. PS2 look, realistic and creepy, not anime. No wings but on bat, bird, fairy.

## Shown in the chat, no answer seen in this session
- Fairies: first look and the second batch (ten ready-made ones).
- Flesh cubes (meat, brain, mouth) and the older slimes' mended mouths.
- Stone scorpion with crystals, fool's gold and geodes (sheet gc4_0).

## Waiting on the main session
- A pale dotted line on the butterfly wing (Bone and Butterfly Fairies); mending it changes the Butterfly.
- Dogs and cats: a hard ledge where the neck meets the shoulders; mending it changes the standing look.
- Fairies build slowly in the app (4 to 7 s when last timed, before the background builder was made quicker).

## Decide first
Two of 150 builds of the ten approved shapes differ from 3106b59d: biggest dome and biggest crest, both with fool's gold. Same triangle count. Likely the gem set down on the ground in c6f7a732 (slime/build.dart, _stoneModel), not confirmed. Mend it so the gem stays out of the ground without moving, or ask the owner.

## Left to do, in order
1. That mend.
2. Speed: fingerprint all mixes on monster-rock-wip (about 22 minutes in two halves); bring it over only if identical. pyramid/angry/maw takes 814 s and needs its two tendrils kept apart in the body slam, which changes its moves.
3. Measure the 25 unmeasured mixes and the 14 that lifted off the ground (5 to 40 s each).
4. Run every test group below on the final code; mend causes, loosen nothing.
5. EXPORTS, MANUAL, LOG, catalogue reprint.
6. Merge monster-rock into monster-roster (it fast-forwards), then every_option_weapon_test and the app's monster tests (about 65 minutes in one run; split them).

## The stone helper's last report, in full

**Stopped. Stone slimes are not finished.** The newest commit on monster-rock is 5380fd82, and nothing of mine is running. The speed work is uncommitted in `(old machine)/rock/packages/monster_kit/lib/src/slime/stone.dart`. It is not proven identical, so put it on monster-rock-wip. A copy is in `(old machine)/keep/speed_work.patch`. I pushed nothing.

## Needs your attention first
**Two of the 150 approved ten-shape builds have changed since 3106b59d.**
- They are the biggest dome and the biggest crest, both with fool's gold. Triangle counts are the same.
- The other 148 are identical, triangle for triangle.
- The likely cause is c6f7a732, where I set gems that went under the ground flat on it (`slime/build.dart`, `_stoneModel`, "Worn flat on the ground"). I have not confirmed that.
- The shapes were not to change without asking, and I didn't ask. Either the owner accepts it, or it needs a mend that keeps the gem out of the ground without moving it.

## New commits, all under c6f7a732
- **9c145089**: the over-limit mix (`block/many/none`) keeps 7 geodes, at 3,170 triangles. Its "Tested" line is wrong.
- **e6900e17**: the right test for that mix.
- **87ef40a3**: measuring scripts and fingerprints.
- **5380fd82**: the ten shapes' later fingerprint. It corrects 87ef40a3, where I wrote 83 mixes measured; it is 95.

## 1. Speed
**Worst builds on c6f7a732, two or three runs at once**

| Mix | Time |
|---|---|
| pyramid/angry/maw | 814 s (13.5 minutes) |
| cube/angry/smile | 42 s |
| puddle/sleepy/maw | 38 s |
| block/many/none | 36 s |
| pyramid/bloodshot/cat | 36 s |

All are in `tool/fingerprints/build_times_c6f7a732.txt`. I had not measured that pyramid when I told you 19 to 45 s.

**Causes**
- Nearly all the time (98 %) goes on working out the moves (`StoneHeap._best` and `_walk`), not the shape.
- When two stones stay in each other, a move is worked out up to 5 times. `threat` tries up to 8 ways.
- The pass that keeps stones apart between keys (`_between`) can run all 14 rounds without settling.
- On pyramid/angry/maw:
- battleIdle takes 21 to 28 s alone.
- bodySlam tries all five ways (about 110 s) and ends where it began: tendril stones 34 and 37 are 5 % of its height into each other.
- `lash` was doing the same when I stopped the run.

**Changed in the uncommitted file**
- The fall of the stones is kept between tries that use the same steps (`_Fall`, `sims`).
- A try stops being judged once it can't beat the best so far.
- `closest` stops once something is near enough, and `apart` starts from last time's face.
- `part` has a quick look first, pairs of stones well apart are skipped (`_close`), and `_look` is cached.

**Result:** puddle/sleepy/maw went from 42.9 to 19.9 s, under the profiler and with other runs going, so treat it as rough. The pyramid hardly gains: battleIdle 28 to 21 s, the third bodySlam try 24 s both times.

**Proven identical: nothing.** No fingerprint has been run on it.

**Next**
1. Run the SET=all fingerprint on it and compare. Commit only if it is the same.
2. The pyramid needs those two tendrils to part. That changes its moves, so it can't come from identical-result work.

## 2. Measuring scripts
Run from `packages/monster_kit`, after `export PATH=/opt/flutter/bin:$PATH`.

- **Every mix's fingerprint** (22 minutes as two halves side by side, mostly the one pyramid):
- `SET=all PART=1 OF=2 OUT=/abs/a.txt flutter test --no-pub tool/finger_test.dart`, and the same with PART=2.
- Join both, drop the `block/many/none` line, sort, and diff with `tool/fingerprints/all_mixes_c6f7a732.txt`.
- That mix has no baseline. Take one from e6900e17 first.
- **Ten shapes** (17 minutes, three runs at once): the same command without SET, PART and OF.
- Against `ten_shapes_3106b59d.txt`, strip ` moves .*` from both first.
- Against `ten_shapes_c6f7a732.txt`, compare everything.
- **Where the time goes** (one build plus about 30 s): `ONLY=puddle/sleepy/maw flutter test --no-pub --enable-vmservice tool/cpu_test.dart`. Read the lines starting T.
- **Ground, lift and depth** (5 to 40 s a mix): `ONLY=name` or `FROM=0 EACH=3`, then `flutter test --no-pub tool/stone_ground_test.dart`. Read the lines starting DBG. OFF and HANG are shares of the slime's own unit.
- **Older ready-mades**: `OUT=/abs/file flutter test --no-pub tool/all_test.dart`, run on both versions and diffed.
- **Jelly against the ground**: `tool/jelly_ground_test.dart`, with DUMP, LOAD, PART, OF and OUT.
- **Build timings**: `flutter test --no-pub --dart-define=TYPE=slime tool/time_test.dart`. Each new define leaves a 200 MB cache file.

## 3. Tests
On the newest code only one test has run: "the one with the most on it keeps its geodes and its triangles", 1 passed (41 s). **Everything else is not run on it:**

| Group | Last result, and on which code |
|---|---|
| stone_slime_sweep_1 to 3 | never run |
| 12 slime files | 3106b59d: 2 passed, 10 failed. With stone set apart: 6 passed (bases 1, 3, 4, export, moves_1, slime_test), 6 failed (bases_2, battle_1 to 4, moves_2) on 15 jelly faults. Those 15 measured clean after the mend; files not re-run |
| cube, face, flesh | passed, 3106b59d |
| 210 part builds | 210 of 210, 3106b59d, before the moves were changed |
| Eye and break check | 23 of 23, 3106b59d |
| Export read-back | 11 of 11, 3106b59d |
| rock_test | 10 of 10, around 472124dc |
| slime_export_test | 2 of 2, around 472124dc |
| Scorpion set | passed, before 3106b59d |
| Older ready-mades | after the jelly mend (472124dc): only Stone Cube's moves differ |

I kept no reliable run times for the groups.

## 4. Known faults and gaps
- **Lifted off the ground:** 14 of the 95 measured mixes come 1 % or more off it for a moment. This was on 472124dc, before the set-down fix, and has not been re-measured. My earlier figure of 16 used a slightly lower cut-off.
- Worst: mound/glow/maw (3.0 %), tower/cyclops/gape, mound/angry/fanged, tower/angry/cat, squishy/cyclops/none, tower/stalks/none, puddle/sleepy/maw.
- Then: block/dots/smile, dome/cyclops/maw, cube/bloodshot/gape, tower max, cube/dots/none, squishy/round/cat, squishy max.
- **Never measured (25, not 24):**
- Stone Cube, block/many/none, block max, crest min, cube min, dome min, jelly max, mound max, pyramid min.
- crest/: bloodshot/none, dots/cat, glow/gape.
- jelly/: cyclops/small, sleepy/none, stalks/fanged.
- pyramid/: angry/maw, bloodshot/cat, none/gape, round/frown.
- squishy/: dots/small, glow/fanged, many/smile.
- tower/: beady/frown, many/maw, sleepy/smile.
- **pyramid/angry/maw:** tendrils well into each other in bodySlam. Expect the sweep to fail on it.
- **Smallest cube's knock-out** (was 2.4 %, goal 1.9 % or less): not measured on this code.
- **Timings on a quiet machine:** not done.

## 5. Docs still missing
- **EXPORTS and MANUAL:** both have stone slime and scorpion sections from 3106b59d. Missing are attacks starting and ending on the battle idle, blows landing on cue, the knock-out staying on the ground, and the flat jelly mouths.
- **EXPORTS:** the read-back list lacks the sweep files and the seven-geode test.
- **LOG:** nothing after 3106b59d.
- **Catalogue:** not reprinted, so no Stone Cube or Stone Scorpion. Use `cd apps/character_creator && flutter test tool/catalogue_test.dart`.

## 6. Traps
- **What must not change:** the approved shapes, stones, faces and breaks, the scorpion ready-made, and every other ready-made.
- **Budget steps** (`stoneHeap` in `slime/build.dart`): `plain` runs 0 to 16. Breaks are only cut from 12 up (`19 - plain`, never under 3). Changing that order changes looks.
- **Order of a move:** `_walk` lets the stones fall, eases the ends together, runs `_between`, sets them down, then judges. The set-down must come after `_between`.
- **bodySlam, lash, splash, swellUp and callBlobs** start from battleIdle's first key, so changing battleIdle changes all five. `_walks` caches each finished move.
- **Kept falls:** with `_Fall`, bodies and touches are reused between tries, and `_Body._x` must be put back first. `_look`, `part` and `place` trust `moves`, so anything that shifts a body must bump it.
- **Turning vectors:** vector_math's `Quaternion.rotated` turns the opposite way. Use the file's `_by`.
- **Gems** use the bottom-right quarter of the stone page.
- **Shared with jelly slimes:** `_kept`, the lights in `elements.dart`, and `over()` in `maw.dart`. Compare the older ready-mades after touching them.
- **Clean-up:** `oldlib` and `lib_oldused` in the scratchpad are left over from a delete that was refused. The pictures and runs in `hs/rock` take 2.7 GB. None of it is in git.

The three first pictures (geode, gold cubes, crystal) were not started.
