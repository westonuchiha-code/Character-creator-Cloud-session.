**HANDOFF: Chloe, clothes for the non-anime characters**

**1. Branches (tips checked on GitHub just now)**

| Branch | Tip | Holds |
|---|---|---|
| `nonanime-clothes` | `6a7e860b` | All finished work: 423 pieces from the owner's photos, 16 for Penny's characters, and the clear tops and jewellery test fixes. Locally it's called `photo-clothes-penny`. |
| `photo-helmet` | `cb58eeee` | Unfinished motocross helmet, one commit, parked. |
| `lab-coat` | `a6cd37b0` | Abandoned lab coat, kept only as a record. **Don't merge it into the creator.** |

`main` is at `675f37e2`. Penny's branch had `171620b1` merged in, so it still needs `6a7e860b`.

**2. Finished, and what the owner has said**
- **Finished:** all the pieces above export with their fit labels, and the catalogue, EXPORTS.md, MANUAL.md and LOG.md are updated.
- **Liked along the way:** the earlier underwear, skirts, shoes, hair, hats and belts. Their words: "It's all looking good... at a glance so continue".
- **Not judged:** they said yes to uploading the 423 and the 16, but I have no clear "these look good" for them as a set.
- **Shown, no answer:** the clear bomber before and after picture (sent 2027-01-01).

**3. Parked or left**
- **Helmet:** the owner's words were "still too flat", and dirt bike helmets are "way more jagged". Later: "leave the helmet alone for now I still don't really like it". The files, in `packages/character_kit/lib/src/facet/realistic/`, are `low_hats.dart`, `ps2_hair.dart` and `ps2_more_paint.dart`.
- **Anime baggy jeans when kneeling (`body kneel`):** `cloth_moves_test` fails the same way on `main`. I haven't worked on it; it's on your list. That test didn't reach most of the two extreme slider bodies.

**4. Tests**
- **Passed on `6a7e860b`:** `realistic_jewellery`, `realistic_film`, `realistic_gear_pages`, `clear_export`, `realistic_wear`, `realistic_cloth_markers`, `clothes_fit_export` and `glb_export_job`.
- **Passed on `171620b1`, not rerun since:** accessories, colours, long garment, exports, export standard, game pack, every-option character, hair through hats, and skirt tests.
- **Known failures:**
  - `realistic_fold_test`: woman, striped tee, folded arms. The owner chose that pose, so don't change it.
  - `manners_moves_test`, "Small frame, long skirt": old fault, also fails on `main`.
  - `cloth_moves_test`: the baggy jeans above.
- **Slow ones:** `realistic_jewellery_test` and `realistic_wear_test` take 15 to 30 minutes or more. Run them in parts with `--name`, side by side.

**5. Decisions and traps**
- **No long coats ever, and no new long skirts.** Dresses are a top plus a matching short skirt.
- **Don't change approved poses.** Tiny and maxed-out bodies get markers, not fixes.
- **No anime clothes on these characters, and no new clothing system.** Clothes are data: `LowPart`, `lowTop`, `lowHat`.
- **Worn accessories** share the picture `gear`. One goes on `gear2` only if its place is taken (`gearPages` in `ps2_shape.dart`).
- **Clear tops:** `filmPart` keeps the plastic clear of what's under it. Every clear piece needs a proper solid layer beneath.
- **Fit labels:** when adding pieces, run `garment_fit_test.dart` with `PART=table` and an `OUT` folder holding **only the new pieces' results**. Otherwise older labels lose their phone moves.
- **Commands, from `apps/character_creator`:**
  - Catalogue: `flutter test tool/catalogue_test.dart`
  - Clothes picture: `flutter test --enable-impeller --enable-flutter-gpu tool/new_clothes_sheet_test.dart --dart-define=OUT=<dir> --dart-define=OF=top-low_bomber_clear --dart-define=MOVES=standEasy@0.5 --dart-define=YAWS=0,40 --dart-define=WAYS=0,0`

**6. Only on this machine**
- **Owner's reference photos:** they could matter for the helmet or new pieces. They stay off GitHub by rule, and the owner said they can go once they aren't needed. This session's copies go when it closes, so the owner would have to send any again.
- **Earlier helmet attempt** (`helmet_shape.py`, `helmet_paint.py`): doesn't matter much; a later version is on `photo-helmet`.
- **Three dropped drafts:** don't matter; the finished versions are on GitHub.
- **Test scripts, picture helpers, review pictures and logs:** don't matter; they can be made again.

No commits are waiting and nothing is running.

**READY TO CLOSE.** The photos are the only thing worth a thought first.