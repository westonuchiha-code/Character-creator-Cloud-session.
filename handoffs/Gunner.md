**HANDOFF**

Everything is on GitHub and nothing is running here. The stone scorpion and stone slimes are not finished. The full handoff is `review_notes/MONSTERS_HANDOFF.md` on `kept-gunner-notes`.

**1. Branches, all pushed (last push 23:51 UTC)**

| Branch | Tip | Holds |
|---|---|---|
| `monster-rock` | 5380fd82 | All the monster work, including the two branches below. Unfinished. |
| `monster-rock-wip` | 4790c360 | The same, plus the speed work in `slime/stone.dart`. Not shown to give identical results. |
| `monster-roster` | df158f8a | Flesh cubes, fairies, electric. Its tests passed; `every_option_weapon_test` is still due before it's finished. |
| `monster-fairy` | d0961b06 | The fairies, already in the roster. |
| `kept-gunner-notes` | 0a4a6db1 | Handoff, element ideas, job list, photo notes. |

**2. The owner's answers**
- **Stone scorpion:** "Yes pretty much just be mindful of the clipping that's going on there". It shows two eyes.
- **Ten stone slimes:** "Yes". Their look is frozen as in 3106b59d.
- **Shown, no answer seen here:** the fairies, the flesh cubes, the mouth fixes, and the scorpion with crystals, gold and geodes.
- **On hold:** creatures made entirely of geode, gold cubes or crystal; lava; anything new.

**3. Put this right first**
- **Two of the 150 test builds of the approved shapes changed:** the biggest dome and the biggest crest, both with fool's gold. The helper changed them without asking.
- **Likely cause, not confirmed:** c6f7a732 set gems down on the ground (`slime/build.dart`, `_stoneModel`). Either fix it so the gem doesn't move, or ask the owner.

**4. Left to do, in order**
1. Fix those two builds.
2. Speed: compare fingerprints on `monster-rock-wip` (about 22 minutes) and use it only if they match. The worst mix, `pyramid/angry/maw`, took 814 seconds. Two of its tendrils need to come apart, which changes its moves.
3. Measure the 25 mixes never measured, and the 14 that lifted off the ground (5 to 40 seconds each).
4. Run every test group on the final code and fix what they find.
5. Update the two guides and the log, and reprint the catalogue.
6. Move `monster-roster` up to `monster-rock`, then run `every_option_weapon_test` and the app's monster tests (65 minutes as one run).

Commands, files and traps in the code are in the handoff file. I have no reliable times for most test groups.

**5. Tests**
- **On the newest code:** only one has run, and it passed (the cube that keeps seven geodes).
- **Never run:** the three stone sweep files. Expect `pyramid/angry/maw` to fail.
- **Passed on 3106b59d, before the moves changed:** 210 part builds, 23 eye and gem checks, 11 export checks.
- **12 slime files, last run:** 6 passed and 6 failed, on 15 jelly slime faults. Those now measure clean, but the files haven't been run again.

**6. Waiting on you**
- A pale dotted line on the butterfly wing. Fixing it changes the Butterfly Fairy.
- A hard edge where dogs' and cats' necks meet the shoulders. Fixing it changes how they stand.

**7. Only on this machine**
- **Reference photos and clips (19 MB): these matter** for lava and any later elements. They can't go into git. The owner sent them in this chat, so please make sure they still have them before closing. My written notes on them are saved.
- **Review pictures, test logs and old scripts (a few GB):** these don't matter. The finished sheets were sent in this chat, and the measuring scripts are in git.

**READY TO CLOSE**, once you've checked GitHub and the owner still has those photos.