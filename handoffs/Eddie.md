**HANDOFF** (also on GitHub: `moves-scratch`, file `scratch_not_for_main/HANDOFF_EDDIE.md`)

**1. Branches, all on GitHub**

| Branch | Tip | What it holds |
|---|---|---|
| `moves-joined` | 08210e57 | All my moves merged with main 675f37e2. **Use this one.** |
| `moves-joined-wip` | 7e62f356 | The same, plus a corrected `cloth_moves_test.dart` and nothing else |
| `realistic-stand-run` | 8be2d0b0 | My moves before the merge; replaced by `moves-joined` |
| `moves-scratch` | c4f6742e | This handoff, scratch tests, helper scripts, paused tries. Never merge. |
| `old-merge-stand-run`, `old-merge-derby` | b96f49d4, dff172ce | Old merges. Never merge. |

**2. Finished**
- **Owner approved:** the first dances, jumps, kicks, falls, boxing moves and gestures; the new turning; the first stairs and ramp look.
- **Built, shown, no answer from the owner:**
    - The GIF queue: crawls, sleeping, running with bags, shot while running, dances, walks and various moves.
    - Gentle slopes, shallow steps, running on slopes and stairs, standing on slopes.
    - `walkPocket` and `walkPockets`. You said these didn't need to wait for the owner.

**3. Left, in order**
1. **Finish `cloth_moves` on 7e62f356.** In `apps/character_creator`: `flutter test --no-pub --dart-define=RUN=a --dart-define=REPORT=true --dart-define=BASES=1,4 test/cloth_moves_test.dart`, then the same with `BASES=0,3`, `2,5` and `6,7,8`.
    - Allow about 15 to 20 minutes a body, and run at most three at once on 16 GB.
2. **Move `moves-joined` up to 7e62f356.** Before that, every long skirt and tassets case must pass. The baggy jeans cases will still fail, as on main.
3. **Run the 10 `packages/character_kit` tests that haven't finished:** `realistic_wear`, `realistic_jewellery`, `realistic_fine_denim`, `realistic_accessories`, `export_contract`, `export_size`, `equipment_export`, `equip_set_export`, `hand_export`, `bare_body`. I have no full timings for these; `realistic_wear` had run 8 minutes without finishing.
4. **Run the full suite once** everything is joined, then bring `moves-joined` into main.

**4. Tests**
- **Passed:** 65 of 67 finished files. The full list is in `scratch_not_for_main/results/`.
- **Slowest:** `realistic_body` 25 min, `pack_faces` 17, `export_clips_match` 16, `realistic_panels` 15, `climb_moves` 13, `game_pack` 12, `glb_export_job` and `clip_smooth` 11. Most of the rest take under 5.
- **Failed, both old faults:**
    - `realistic_fold`: striped tee, folded arms.
    - `manners_moves`: `seizaBow` in a long skirt on the small frame; main fails the same.
- **`cloth_moves`, corrected version:** all 5 skirt and tassets cases finished so far pass, and 13 are left. Both finished baggy jeans cases fail on `kneel`.

**5. Other known faults**
- `realistic_jewellery` ("loose sleeves") and `realistic_fine_denim` ("every pair of jeans") failed before this work, so expect both.
- With a skirt on, the fingertips sink slightly into the pleats in `walkPocket` and `walkPockets`.

**6. Traps**
- Hands are shaped before posing **only for crawls**, and after posing for every other move. `stage.dart`, `glb_moves.dart` and both tests must agree.
- In `fists.dart`, `phoneHands` must come before `everydayById[id]?.shapes`, or the phone loses its hand shape.
- `exportRealisticBody` takes one `extras` argument; its `clipSet` holds both the props and `ground`.
- After adding or changing a move, remake the fit table and the catalogue. The commands are in the handoff file.

**7. Needs the owner's yes before any work**
- **Movement layers:** balance, stumbles and weight, each with its own yes.
- **Paused:** the folded arm. My try is saved as `free_arm.keep` in `moves-scratch`.
- **Settled, leave alone:** the elbow and knee bends.
- **Never started:** checking the new standing pose with held items, guns and the elder; belts and panels following the hip.

**8. Only on this machine**
- **Pictures, GIFs and logs:** the owner already has the finished ones in this chat, and the rest can be redrawn. They don't matter.
- **Debug prints and an old `LOG.md` copy:** these don't matter.
- **The test runs still going:** they stop when this closes. Steps 1 and 3 redo them.

**READY TO CLOSE**