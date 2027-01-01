# The insides: files, names and marked spots

`tool/export/lib/insides.dart` makes them; to write the files:

    cd tool/export
    flutter test test/insides_test.dart --dart-define=GLB=../../assets/exports

| File | Room's name | Reached from |
|------|-------------|--------------|
| `home_bedroom.glb` | Your bedroom | the stairs in Your house |
| `home_downstairs.glb` | Your house | the town's `building_home`, door `door` |
| `lab_inside.glb` | The laboratory | the town's `building_lab`, door `door` |
| `rival_house.glb` | Your rival's house | the town's `building_rival`, door `door` |
| `rival_bedroom.glb` | Your rival's bedroom | the stairs in Your rival's house |
| `gamer_house.glb` | The gamer's house | the town's `building_gamer`, door `door` |
| `couple_house.glb` | The old couple's house | the town's `building_couple`, door `door` |
| `couple_bedroom.glb` | The old couple's bedroom | the stairs in The old couple's house |
| `neighbour_house.glb` | The neighbour's house | the town's `building_neighbour`, door `door` |

A door's `room` (town) and an exit mark's `to` (insides) hold the room's
name. Each thing is a node `obj_<name>` with its own `solids`.

| People's file | Who | Where |
|------|------|------|
| `rival_sister.glb` | the rival's sister | `npc_0` in Your rival's house |
| `lab_bench.glb` | a helper, at the bench | `npc_2` in The laboratory |
| `lab_tubes.glb` | a helper, at the tubes | `npc_3` there |
| `heal_keeper.glb` | the attendant, behind the long counter | `npc_0` in The healing house |
| `heal_friends.glb` | behind the friends' counter | `npc_1` there |
| `heal_bench.glb` | waiting, sitting on `bench` | `npc_2` there |
| `heal_visitor.glb` | passing through | `npc_3` there |
| `shop_clerk.glb` | the clerk, who hands you the parcel (`giveItem`) | `npc_0` in The shop |
| `shop_customer.glb` | at the shelves | `npc_1` there |
| `ochre_sitter.glb` | sitting at the table | `npc_0` in The ochre house |
| `ochre_keeper.glb` | standing by the sofa | `npc_1` there |
| `plum_sewer.glb` | sewing | `npc_0` in The plum house |
| `plum_sitter.glb` | sitting at the table | `npc_1` there |

The second town's ten carry only the moves they need (`peopleMoves`), and the
first in each list is what they do until spoken to. `insideFolk` says who is
in which room.

`tool/export/lib/people.dart` makes them, with the Character Creator (non-anime)'s
own options, every move and every face:

    cd tool/export
    flutter test test/people_test.dart --dart-define=GLB=../../assets/exports

To seat someone: turn them as the mark faces, and stand their root so that
the move's own seat (`everyday.furniture`, the one that `rests`) lies on the
chair's middle, which is where the mark is. For her that is 0.35 m ahead of
the mark. `tableListen` while she waits, `tableTalk` when spoken to,
`benchUp` / `benchSit` to get up and sit down.

| Room | Things to look at or use (`obj_...`) |
|------|------|
| Your bedroom | `bed` `clock` `tv` `console` `gamepad` `computer` `poster` `bookshelf` `wardrobe` `dresser` `dresser_radio` `bed_lamp` |
| Your house | `phone` `tv` (states off, on, static) `radio` `kitchen` (the sink) `stove` `kettle` `fridge` `table` `table_chair_1`-`table_chair_4` `mug` `cabinet` `notice_board` `sofa` `floor_lamp` `bookshelf` `plant` |
| The laboratory | `partner_1` `partner_2` `partner_3` (left to right from the door) `tube_1`-`tube_6` (the tanks) `cage_1`-`cage_3` (on `cage_table`) `computer` `desk` `whiteboard` `control_panel` `scope_desk` `bench` `medicine_cabinet` `notice_board` `filing_1` `filing_2` `bookshelf_1` `bookshelf_2` `basin` `generator` |
| Your rival's house | your house's things but the telephone, the notice board and the radio, and `sewing_machine` `sewing_chair` `clock`
| Your rival's bedroom | your bedroom's things, and `empty_cage` |
| The gamer's house | `tv` (states off, on, static) `console` `gamepad` `beanbag` `rat_cage` (the rat goes in it) `fridge` `bed` `desk` `computer` `monitor` `noodles_1` `noodles_2` `rubbish` `tapes` `lamp` (off) |
| The old couple's house | `armchair_1` `armchair_2` `tv` (on `static`) `table` `table_chair_1` `table_chair_2` `clock_1` `clock_2` `floor_lamp` `stove` `kettle` `sink` `fridge` `cabinet` `plant_1`
| The old couple's bedroom | `bed` `nightstand` `bed_lamp` `wardrobe` `dresser` `radio` `clock` |
| The neighbour's house | `table` `table_chair_1`-`table_chair_4` `bowl_1`-`bowl_4` `sofa` `bookshelf_1` `bookshelf_2` `floor_lamp` `stove` `kettle` `sink` `fridge` `cabinet` `clock_1` `plant_1` `plant_2` |

| Room | Marked spots (`mark_...`) |
|------|------|
| Your bedroom | `start_0` waking up, beside the bed; `start_1` coming up the stairs; `bed_0`; `exit_0` the stairs down |
| Your house | `start_0` down from the bedroom (on the landing); `start_1` in at the front door; `exit_0` up to the bedroom; `exit_1` the front door |
| The laboratory | `start_0` in at the door; `exit_0` the door; `npc_0` the professor, behind the partners; `npc_1` the rival, at their right; `npc_2` a helper at the bench; `npc_3` a helper at the tubes |
| Your rival's house | as in your house (`start_0` down from the bedroom, `start_1` the front door, `exit_0` up, `exit_1` out); `npc_0` the rival's sister, sitting at the table on `table_chair_1`, facing the door
| Your rival's bedroom | as in your bedroom |
| The gamer's house | `start_0` in at the door; `exit_0` the door; `npc_0` the gamer, sitting in `beanbag`, facing the television |
| The old couple's house | `start_0` in at the door; `start_1` down from the bedroom; `exit_0` the door; `exit_1` up to the bedroom; `npc_0` asleep in `armchair_1`; `npc_1` standing at the table's front, cleaning it
| The old couple's bedroom | `start_0` up the stairs; `exit_0` down |
| The neighbour's house | `start_0` in at the door; `exit_0` the door; `npc_0` the neighbour, sitting at the table on `table_chair_1`, facing the door |

A `npc` mark on a chair is someone sitting: the seat's own spot is in the
chair's `logic`.

**Moved on 2026-12-31** (every room laid out again for a camera behind the
player; the names above are as they were unless listed here). A game takes every
place from the marks and the things' own nodes, never from numbers written down:
- Your house: the sink is now `kitchen`, the stove its own `stove`; `jar_shelf`,
  `bin`, `armchair` and `coffee_table` are gone. The marks have not moved.
- Your bedroom: the bed is wider; `start_0` and `bed_0` moved with it.
- The laboratory: `cage_1`-`cage_3` stand on a table, not hung; `scope`,
  `meter` and `filing_3` are part of the benches or gone. The marks and the
  partners have not moved.
- Your rival's house: yours the other way round, with an upstairs. The way in
  is now `start_1` and the way out `exit_1`; the sister sits at the table;
  `tower_door`, `wardrobe`, `mirror`, `screen` and `dresser` are gone from
  downstairs, `empty_cage` is upstairs.

The gamer's house names the lighting look `tvRoom` (dark, a television's
light): how dark it is in the end is the game's.

A partner stands on the middle of its lit panel (0.07 m high).

## Clocks

Your bedroom's `clock`, the rival's two, the old couple's three and the
neighbour's (`clock_1_hourHand` ...) all work alike.

`clock_hourHand`, `clock_minuteHand` and `clock_secondHand` are nodes under
its `obj_`, on the clock's middle. To set the time, set each node's turn
about its `axis` (0, 0, -1) to 2π × seconds since twelve ÷ `secondsPerTurn`
(43200, 3600, 60): 0 is twelve o'clock, more is clockwise. Set it from
zero, not from where it stands (it is saved at ten past ten, `rest`).

## The town's land (town.glb)

The land in the file is 176 x 212 m, but the town you walk in is the
middle 120 x 140 m of it: x from -60 to 60, z from -70 to 70 in the file.
Past that the track north and the lane west go on round a bend into the
woods, scenery only (`path_track_beyond`, `path_lane_beyond`,
`lining_woods_north_*`, `lining_woods_west_*`). So a game stops you at
those numbers, not at the file's own size.
