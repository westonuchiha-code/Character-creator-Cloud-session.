# The road from the first town to the second

Built on 2026-12-31 as planned here (the owner: "go ahead and build the road").
The second town itself is the owner's to plan first, so the road stops at its
edge: the track goes on round a bend into the woods.

    cd tool/export
    flutter test --enable-impeller --enable-flutter-gpu test/road_view_test.dart --dart-define=OUT=<folder>
    flutter test test/road_test.dart

The first writes `assets/exports/road_1.glb` (62 MB, not in git) and pictures; the
second walks it. The people's files: `flutter test test/people_test.dart
--dart-define=GLB=../../assets/exports`.

A track up a wooded hillside, about 200 m from end to end and 80 m between
the woods. Five earth banks cross it, 1.5 m high each, so it climbs 7.5 m in
six shelves (and each shelf rises a little, about 6 m more in all). Coming out of the first town, with the camera behind you, the
banks stand one over the other into the fog.

**Up:** each bank has one way through, and it is never straight ahead: you
cross every shelf to reach it. About 410 m of walking (330 m by the short way).
**Down:** you can jump off a bank anywhere, but never climb it. Going home is
nearly straight.

| Shelf | What is there |
|---|---|
| 1 | the town's gate and a wooden signpost; knee-high grass on both sides, the track clear |
| 2 | somebody resting by the track, who gives you a healing item; grass beside the way |
| 3 | a clear track; on the outer side a dead end behind boulders, with something to find |
| 4 | waist-high grass right across, from wood to wood: the one place it can't be avoided; past it somebody who tells you about jumping down, and a dead end under a dead tree with something to find |
| 5 | a choice: a short way through grass higher than your head, or a long loop round it, clear all the way |
| 6 | the top: look back over the first town; the second town's lamps ahead |

**What is shut:** nothing on the road itself. The first town's way out is shut
until you have your first creature (the game's to open).

**Stuck for good:** impossible. Every shelf has its way up, and every bank
can be jumped down.

**What the test walks:** bottom to top by the ways through the banks only;
top to bottom by jumping; no way past shelf 4 without its grass; both ways on
shelf 5; from every spot, a way to both towns.

**How big:** made round a grown person of 1.8 m (the owner: "the characters
seems too small for its environment"): the track is a footpath 1.5 m wide,
the trees about 10 m, a bank as high as somebody's chest.

## In the file

| What | How to find it |
|---|---|
| where you come in | `start_0` from the first town, `start_1` from the second |
| the ends | `exit_0` (to `First town`), `exit_1` (to `Second town`) |
| the two people | `npc_0` on the log beside the track: the old walker, `road_walker.glb` (sits, talks, gets up, hands you something); `npc_1` past the tall grass: the bank jumper, `road_jumper.glb` (tells you, points). `npc_0`'s mark is the log's seat: put the walker's own bench point (in each sitting move) on it |
| the two finds | `chest_0` behind the boulders, `chest_1` under the dead tree |
| the grass | objects of type `ntdGrassKnee`, `ntdGrassDeep` (waist), `ntdGrassHead`, each a 4 x 4 m patch with its own place |
| the banks | the file's `linings`, `bank1_left` to `bank5_right`: `line` along the foot, `back` the way uphill, `top` the land's height over it |

**Jumping down:** somebody walking against `back` over a bank's line comes
down from `top` to `line`. From below a bank is solid. A lane along the foot
of every bank is kept clear to land on. How the jump looks is the game's.

From the top you look back down the road; the first town itself is too far
off behind its own pines to be seen.

It uses the creator's own pieces: the town's woods, three heights of grass,
boulders, dead trees, sign and track. The banks were missing there, so the
Earth bank was added to the Room Creator, for every game.
