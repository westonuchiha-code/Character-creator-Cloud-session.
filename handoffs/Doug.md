**HANDOFF** (checked against GitHub just now; main is at 675f37e2)

**1. Not in main yet: `wet-shadows` 8363bf24**
- **What it does:** draws a wet street's film before the shadows on it, so a street lamp's shadow is one soft shape. Nine files in `engine3d` and `room_kit`, plus docs. Exported files carry it as `clear.ground`.
- **Joining:** it clashes with main in one place, `packages/engine3d/lib/src/gpu/gpu_renderer.dart`, about line 1522. Keep both sides: main's `m` and `stats.triangles` lines, and my `ground` line. Also check that `depth.add(ground ? dz - 1e9 : dz)` survives. I haven't tried the join.
- **Tests after joining:**
  - `packages/engine3d`: `flutter test --enable-impeller --enable-flutter-gpu test/gpu_renderer_test.dart`
  - `packages/room_kit`: `flutter test test/wet_shine_test.dart`
  - I have no record here of this branch's last test results, so count it as untested until these pass.

**2. Finished and in main**
- `bug-check`, `racing-gaps`, `racing-rails` (breaking rails), `solid-arches`, `scrap-heaps` e7b45fce, and `night-lamps` 87025e4e (car lamp glow, plus the lanes-clear test).

**3. Backups on GitHub: don't join**
- `barrier-lines` 148a21a7: early draft of the lanes-clear test.
- `scrap-heaps-wip` 5755b43b and `scrap-heaps-cutting` f0ff4787: old scrap piles.
- `kept-doug-solids`, `kept-doug-saves`, `kept-doug-row-notes`: earlier versions of work that's in main.
- `kept-doug-drafts` 0e932d59: loose drafts and check scripts, under `kept/doug`.

**4. Shown to the owner, not answered**
- **Car lamp glow:** in main.
- **Breaking rails:** in main. The sheet has no separate "before" picture.
- **Lamp shadows:** not in main. The new shadow still ends in a straight line at the kerb, and the pale patch on the road is unchanged.
- I've just sent all three sheets in this chat as files, so they outlive this machine.
- **To redraw the shadows:** `kept/doug/probes/ws/packages/room_kit/sh_test.dart` on `kept-doug-drafts`, with `OUT=` set and the two GPU flags above.

**5. Scrap piles: closed**
- The owner said yes to the new piles' direction on Dec 28 (PLAN.md 210). Nothing more for the scrapyard until the owner asks.

**6. Tests on `night-lamps`, before it went into main**
- The car, lamp, export, road, rail and engine3d tests I ran all passed.
- **One failure, an old fault:** `driver_moves_export_test`. Throwing from the Roadster, a tall Kei's arm goes 40 mm through the roof. It fails the same way on main without my work.

**7. Known faults, left as they are** (`CREATOR_PROBLEMS.md`)
- A slip road has no outer rail for its first 3 to 12.8 m.
- There's a step beside some slip roads: up to 0.42 m off a banked bridge, up to 0.7 m on level ground. You said no new rails.
- `barrier_lines_test` lists two known spots in `_known`.

**8. Traps**
- `damage_test` size limits were raised to 440000 and 2530000 with your yes, because the glow adds to the files.
- `RenderOptions.keepHue` is off by default.
- Some slow car tests have 5-minute limits, because they timed out on main too.
- After adding an option, run `flutter test tool/catalogue_test.dart` in `apps/character_creator`.

**9. Only on this machine**

| What | Does it matter? |
|---|---|
| About 1,150 check pictures | No. They can be drawn again, and the three the owner needs are in this chat |
| Six generated trial files (five old scrap heaps, one old shader build) | No. All were replaced |
| Local names `lanes-clear`, `rooms2`, `worktree-agent-af69c51f081de4006` and a few duplicates | No. Their work is in main |
| One stash | No. It's on GitHub as `scrap-heaps-cutting` |

Every working folder is clean, and I've started nothing new.

**READY TO CLOSE**