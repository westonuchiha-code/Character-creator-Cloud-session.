# HANDOFF: EDDIE (moves), 2027-01-01, 23:50 UTC

## Branches
- `moves-joined` 08210e57: all the moves merged with main 675f37e2. The one to use.
- `moves-joined-wip` 7e62f356: the same plus cloth_moves_test.dart only.
- `realistic-stand-run` 8be2d0b0: the moves before the merge. Replaced by moves-joined.
- `moves-scratch`: scratch tests, helper scripts, paused tries. Never merge.
- `old-merge-stand-run`, `old-merge-derby`: old merges. Never merge.

## Left, in order
1. cloth_moves_test on 7e62f356: see it pass the long skirt and tassets cases on all nine bodies (baggy jeans fail as on main). About 25 min a body alone on this machine; split with BASES:
   cd apps/character_creator
   flutter test --no-pub --dart-define=RUN=a --dart-define=REPORT=true --dart-define=BASES=1,4 test/cloth_moves_test.dart
   (then 0,3 and 2,5 and 6,7,8; three at once is the most 16 GB takes)
2. When they pass: fast-forward moves-joined to 7e62f356.
3. packages/character_kit tests not finished: realistic_wear, realistic_jewellery, realistic_fine_denim, realistic_accessories, export_contract, export_size, equipment_export, equip_set_export, hand_export, bare_body.
4. The full suite once, when everything is joined. Then moves-joined into main.

## Known faults, all older than the merge
- realistic_fold_test "Woman, striped tee: folded arms".
- manners_moves_test "Small frame, long skirt": seizaBow cloth stands off (same on main).
- cloth_moves_test baggy jeans: kneel stretches x4.5 to x5.2, limit 3.5 (same numbers on main).
- realistic_jewellery "loose sleeves", realistic_fine_denim "every pair of jeans": failed before too.
- walkPocket(s) over a skirt: the fingertips sink a little into the pleats.

## Traps
- Hands are shaped BEFORE posing only for crawls (crawlIds), after it for every other move: stage.dart _play, glb_moves.dart, export_clips_match_test, cloth_moves_test.
- fists.dart moveHand: phoneHands must come before everydayById[id]?.shapes (that is an empty map, not null).
- exportRealisticBody takes one `extras`; clipSet holds both the props and `ground`.
- New or changed moves: make move_fit_base.dart again (flutter test tool/move_fit_test.dart --dart-define=PART=base) and the catalogue (flutter test tool/catalogue_test.dart).
- The pocket hand is worked out per figure (hand_place.dart _inPocket); long tops, skirts, leggings and anime figures keep the hand on the hip.

## Waiting on the owner
- Shown, no answer: the GIF queue (crawls, sleeping, bags, shot while running, dances, walks, various); gentle slopes, shallow steps, running on stairs, standing on slopes; walkPocket and walkPockets.
- Each needs its own yes before any work: balance, stumbles, weight.
- Paused: the folded arm (free_arm.keep here). Elbow and knee bend stay as they are, the owner's choice.
- Never started, no yes: standing with held items, guns and the elder looked over; belts and panels following the hip.
