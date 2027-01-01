**HANDOFF from Kurt, 2027-01-01 23:50 UTC.** Nothing is running, and the nine branches below match GitHub.

**1. BRANCHES ON GITHUB**

| Branch | Tip | Holds | Merge? |
|---|---|---|---|
| `more-hair` | `ad5ce91c` | 105 haircuts, 13 beards, hair with hats, clothes and earrings, plus Chloe's clothes up to `33d7c4a8` | **Yes.** Not in `main` yet; `main` had nothing newer, so it joins cleanly |
| `cloth-kneel` | `10ba17f5` | kneeling cloth, stopped halfway | No |
| `brush-pass-3` | `3b2b780d` | brush faces: eyes and sort order | Not checked against today's `main` |
| `wand-pass-4` | `13d4177b` | vape wand battle stance, wrist speed | Same |
| `equip-fit-root` | `b266a354` | long coat over what's worn under it | Same |
| `glass-windows-kept` | `7b49e472` | real glass windows, unfinished | No |
| `kept-kurt-mainwt`, `-headwt`, `-scripts` | `8de6a163`, `17600212`, `f8877a33` | old edits and my scripts | No |

**2. FINISHED**
- **Owner approved:** the beards, and the two redone cuts (Short and messy; Long, swept fringe). The eight painted block cuts were approved earlier and must not change. The owner also said yes to pushing the hair.
- **Finished, not separately approved:** hair under every hat, over hoods and collars, braids bending on turns, and earrings under hair.

**3. SHOWN, NOT ANSWERED**
- Close-ups of the **two tall horns** (`low_hair_two_horns`).
- The **uneven fringes**: `split_shag`, `shaggy_mullet`, `soft_mullet`, `flick_mullet`.
- My question was: "Do they look right to you?"

**4. LEFT OR PARKED**
- **Hair textures:** the owner wants one zip of all of them, hair and beards, for GPT to repaint. The zip sent earlier is out of date. Wait for the answer in section 3.
  - **Writing them out:** use `hair_textures_out_test.dart`, sent in this chat. It goes in `packages/character_kit/tool/`; the run command is at its top. It last worked on Dec 31 and covers hair only, so beards need adding.
  - **If the script is lost:** for each listed hair in `lowParts`, build a `RealisticBody` with every `hairColors` set to `0xFFA0A0A0`, then save `LowHeadPicture.of(m, RPage.hair, d.face).at(1024)`. Skip any in `LowHairPictures.kit`.
  - **GPT note:** also sent in this chat. Its list needs updating.
  - **Repaints back in:** from `packages/character_kit`, run `dart run tool/hair_pictures.dart <folder>`. Keep the same file names, grey, 1024.
- **Kneeling cloth:** coats looked better in some places and worse in others. Read "Kneels: what is left" in `docs/cloth_design.md` on `cloth-kneel`. The cloth tests weren't run on its last work.

**5. TESTS on `ad5ce91c`**
- **Passed:** all 34 parts, no failures: hair, hats, beards, clothes, earrings, glasses, faces, bodies and exported files.
- **Not run:** the Character Creator app's own tests, including `plain_hair_test.dart`, which checks painted hair pictures. Run them before or after the merge.
- **Older branches:** not rerun.

**6. KNOWN FAULTS**
- With the head tipped back over a hoodie, all cuts on both bodies together still show 66 cm² of hood at 12° and 44 cm² at 30°. The old code showed 2,582 and 10,409.
- At 12° the worst cuts are ones I left as they were, such as `shaggy_chunks` and `soft_bob`.
- No cut is more than 1 cm² worse than the old code.

**7. DECISIONS AND TRAPS**
- Never mix anime and non-anime hair. The look is early PS2: one smooth shape with painted strands, no clay-like chunks or thin strips.
- At most 1,600 triangles per haircut and 700 per beard.
- Keep the gap between hair and cloth at 8 mm. At 12 mm, hair came through the melon hat.
- Bobs swing with the head on purpose; only hair hanging down the back is carried by the cloth (`_carriedByClothes` in `ps2_hair.dart`).
- Judge every cut separately. Totals hid cuts that had got worse.
- Penny's branch also changes `_beardOn` in `face_paint.dart`. Expect a clash there.
- Picture runs leave about 200 MB each in `apps/character_creator/build/test_cache/build`. That filled the disk once.
- The full test run takes about two hours, so split it. `full.sh` in `kept-kurt-scripts` does that, but its folder paths are for this machine.
- The Fable approval for hair has expired and was never used.

**8. ONLY ON THIS MACHINE, gone when it closes**

| What | Does it matter? |
|---|---|
| 82 hair reference photos (3.1 MB) | Only if a haircut gets reshaped. The owner sent them in this chat; they can't go in git |
| Review pictures | No, they can be drawn again |
| Old texture zip | No, out of date |
| Eight old branches | No, every change is in `main` |
| Five replaced drafts | No, later versions are on GitHub |
| Uncommitted files in `mainwt` and `headwt` | No, exact copies are on the kept branches |
| Texture script and GPT note | Yes, for the texture zip. Both are in this chat, not on GitHub; please copy them over first |

**READY TO CLOSE**, once the texture script and GPT note are copied from this chat.