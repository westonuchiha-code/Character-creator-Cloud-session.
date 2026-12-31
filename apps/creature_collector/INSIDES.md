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
| `gamer_house.glb` | The gamer's house | the town's `building_gamer`, door `door` |
| `couple_house.glb` | The old couple's house | the town's `building_couple`, door `door` |
| `neighbour_house.glb` | The neighbour's house | the town's `building_neighbour`, door `door` |

A door's `room` (town) and an exit mark's `to` (insides) hold the room's
name. Each thing is a node `obj_<name>` with its own `solids`.

| Room | Things to look at or use (`obj_...`) |
|------|------|
| Your bedroom | `bed` `clock` `tv` `console` `gamepad` `computer` `poster` `bookshelf` `wardrobe` `dresser` `dresser_radio` `bed_lamp` |
| Your house | `phone` `tv` `radio` `kitchen` `kettle` `fridge` `jar_shelf` `table` `mug` `cabinet` `bin` `notice_board` `sofa` `armchair` `floor_lamp` |
| The laboratory | `partner_1` `partner_2` `partner_3` (left to right from the door) `tube_1`-`tube_6` `cage_1`-`cage_3` `computer` `whiteboard` `control_panel` `scope` `meter` `bench` `medicine_cabinet` `notice_board` `filing_1`-`filing_3` `bookshelf_1` `bookshelf_2` `basin` |
| Your rival's house | `sewing_machine` `sewing_chair` `sewing_lamp` `wardrobe` `mirror` `screen` `empty_cage` `dresser` `plant` `fridge` `sink` `stove` `cabinet` `table` `bookshelf` `clock` `sofa` |
| The gamer's house | `tv` (states off, on, static) `console` `gamepad` `beanbag` `rat_cage` (the rat goes in it) `fridge` `bed` `desk` `computer` `monitor` `noodles_1` `noodles_2` `rubbish` `tapes` `lamp` (off) |
| The old couple's house | `armchair_1` `armchair_2` `tv` (on `static`) `table` `clock_1`-`clock_4` `bed` `bed_lamp` `floor_lamp` `radio` `stove` `kettle` `sink` `fridge` `cabinet` `wardrobe` `dresser` `plant_1` `plant_2` |
| The neighbour's house | the old couple's things in other colours, with one clock (`clock_1`) and a film on `tv` |

| Room | Marked spots (`mark_...`) |
|------|------|
| Your bedroom | `start_0` waking up, beside the bed; `start_1` coming up the stairs; `bed_0`; `exit_0` the stairs down |
| Your house | `start_0` down from the bedroom (on the landing); `start_1` in at the front door; `exit_0` up to the bedroom; `exit_1` the front door |
| The laboratory | `start_0` in at the door; `exit_0` the door; `npc_0` the professor, behind the partners; `npc_1` the rival, at their right; `npc_2` a helper at the bench; `npc_3` a helper at the tubes |
| Your rival's house | `start_0` in at the door; `exit_0` the door; `npc_0` the rival's sister, sitting on `sewing_chair` at the machine |
| The gamer's house | `start_0` in at the door; `exit_0` the door; `npc_0` the gamer, sitting in `beanbag`, facing the television |
| The old couple's house | `start_0` in at the door; `exit_0` the door; `npc_0` asleep in `armchair_1`; `npc_1` standing at the table's front, cleaning it |
| The neighbour's house | `start_0` in at the door; `exit_0` the door; `npc_0` the neighbour, standing by the stove |

A `npc` mark on a chair is someone sitting: the seat's own spot is in the
chair's `logic`. `tower_door` in the rival's house is locked and leads nowhere:
it is the way up the tower.

The gamer's house names the lighting look `tvRoom` (dark, a television's
light): how dark it is in the end is the game's.

A partner stands on the middle of its lit panel (0.07 m high).

## Clocks

The bedroom's `clock`, the rival's, and the old couple's four
and the neighbour's (`clock_1_hourHand` ...) all work alike.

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
