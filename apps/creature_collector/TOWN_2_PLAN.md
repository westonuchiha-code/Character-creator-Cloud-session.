# The second town: the plan

**Approved by the owner (2026-12-31); a first rough layout is built**
(`tool/export/lib/town_2.dart`, its buildings in `blocks.dart`). What has to
be there is from the guide; where things stand is ours, for a camera behind
the player. Nothing has been added to what the guide has.

**How it feels:** a town the pines never quite left. They stand between the
houses, so it is dim even by day, the lamps are always lit, and mist lies on
the pond. You climb through it: the way in, the street, then the hall over
everything. About 115 m across, 130 m from the way in to the road north.

x: metres right of the way in; u: metres on from it.

| | What | About where (x, u) | Shut by, opened by |
|---|---|---|---|
| 1 | the way in, from the first road, up through a bank | 0, 0 | |
| 2 | the healing house, its lit door facing the way in: the first thing seen | 14, 31 | |
| 3 | the shop, on the open middle of the street | 25, 57 | sells nothing until its parcel has been taken to the lab |
| 4 | the big hall, on its own rise, dark: in the fog from the way in, it shows from the round in the street on | 41, 108 | shut until the other seven leaders are beaten |
| 5 | two homes along the street | 11, 76 and 9, 96 | |
| 6 | the pond, reeds on one side | -34, 34 | |
| 7 | a wood in the middle of the town, not walked into | -28, 88 | |
| 8 | the road north, an old man lying across it | 0, 116 | opens when the parcel is delivered |
| 9 | the road west, tall grass along it | -66, 60 | open from the start; the rival waits further on |
| 10 | two small trees in gaps in the pines: a short way behind the wood, and the far side of the pond, where somebody stands | -17, 113 and -52, 49 | a field skill, much later |

Six people outdoors: the old man and somebody beside the road near him, one
at the hall's door, one by the pond and one on its far side, one by the
healing house. Two banks can be jumped down: over the way in, and under the
hall.

**What its test will walk:** from the way in to every open door and to the
road west; not to the road north, the hall, or past either small tree while
they are shut; with each opened, to what is behind it; and from every spot a
way back to the way in.

## As built

    cd tool/export
    flutter test test/town_2_test.dart
    flutter test --enable-impeller --enable-flutter-gpu \
      test/town_2_view_test.dart --dart-define=OUT=<folder>

The second writes `assets/exports/town_2.glb` (not in git) and its pictures
(`ONLY=way_in,shop` for some; `SAME=true` uses the file already there).

| In the file | |
|---|---|
| `start_0`, `exit_0` | the way in, to and from the first road |
| `start_1`, `exit_1` | the road west |
| `start_2`, `exit_2` | the road north; a game keeps it shut with `npc_0` |
| `npc_0` | the old man (`town2_sleeper`), asleep across the road where the pines leave 2.2 m; he faces 0 so that he lies across it |
| `npc_1` | his granddaughter (`town2_kin`), beside the road |
| `npc_2` | at the hall's door (`town2_hall`) |
| `npc_3` | watching the pond (`town2_pond`) |
| `npc_4` | on the pond's far side, past a small tree (`town2_far_side`) |
| `npc_5` | by the healing house (`town2_healer`) |
| the only two `ntdPineYoung` (rust) | the small trees: solid until a game takes them away |
| doors `door` of `heal`, `store`, `ochre`, `plum`, `hall` | each with its room's name; the hall's stays shut |

The small tree on the way behind the wood shuts a short way only: the same
path is open from the road west.

The six are in `tool/export/lib/people.dart` (`town2Folk`, in the marks'
order), each with only the moves they need (`peopleMoves`); their files:
`flutter test test/people_test.dart --dart-define=GLB=../../assets/exports`.

## The insides

In `tool/export/lib/insides.dart`, one at a time. Pictures:
`flutter test --enable-impeller --enable-flutter-gpu
test/insides_view_test.dart --dart-define=ROOM=heal --dart-define=OUT=<folder>`.

- **The healing house** (`heal_inside`, settled by the owner): one tall
  hall, and the foot of the round tower off it. `counter_1` to `counter_3`
  with `healing_machine` and its two tanks behind; `terminal`, the computer;
  `bench`; `friends_counter` in the tower. `npc_0` the attendant, `npc_1` the
  one at the friends' counter, `npc_2` on the bench, `npc_3` passing through.
- **The shop** (`store_inside`, settled by the owner): the room made for
  the first town, moved here. `counter` with the clerk (`npc_0`) behind it,
  `npc_1` a customer; `shelves_1` to `shelves_6`, `cooler_1`, `cooler_2`,
  `magazines`, `notice_board`; the door to the stairs is locked. What it
  sells, and that it sells nothing before the parcel, is the game's.
- **The ochre house** (`ochre_house`, settled by the owner): one tall
  room, and the small room on top of it outside is a loft with two beds
  (`bed_1`, `bed_2`) up its own stairs, walked up inside the same file.
  `table`, `sofa`, `radio`; `npc_0` at the table, `npc_1` by the sofa.
- **The plum house** (`plum_house` and `plum_bedroom`, settled by the
  owner): the table and kitchen in the cone, `sewing_machine` and
  `armchair` in the half dome; `npc_0` sewing, `npc_1` at the table. Up the
  stairs (`mark_exit_1`) is the bedroom, a file of its own.
- **The ten people in them** (`insideFolk`, settled by the owner): who is
  who is in INSIDES.md.

## Open
- The pond's far side can still be walked to without the small tree. The dry
  strip north of it, at about (x, u) = (-39, 42.5), is closed with pines
  (`nook_shore`). Two ways are left: the dry strip at the pond's south-west
  corner, from (-41.8, 26) to (-43.6, 29), and a gap of about 0.8 m for
  somebody's middle between the small tree at (-52, 49) and the pines east of
  it. The other small tree, at (-17, 113.5), can be passed on its south side,
  at u = 112.
