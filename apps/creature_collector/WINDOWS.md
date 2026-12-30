# The first town's windows, outside and in

Read off the buildings as they are built (`tool/export/test/buildings_view_test.dart`
pictures all six from four corners). "Left" and "right" are as you face the front
door. Heights are above that floor. Every building has one front door.

## What the outside windows are, and the nearest inside one

| Outside window | Size | Inside today (Openings) | Match? |
|---|---|---|---|
| Square, four panes | 1.2 m wide, 0.9 to 2.2 m | Plain window: 1.0 m, 0.9 to 2.1 m | Near: 20 cm narrower, 10 cm lower |
| Arched, two panes | 1.2 m, 0.9 to 2.2 m | `arch`: 1.0 m, 0.75 to 2.1 m | Near: narrower, sill 15 cm lower |
| Round | 0.9 m, 1.15 to 2.05 m | `round`: 1.0 m, 1.05 to 2.05 m | Near: 10 cm bigger |
| Long, on a curved wall | 0.9 to 2.0 m high | none | No: rooms have straight walls only |
| Shop glass, on a curved wall | 0.55 to 2.6 m high | none | No |

## Building by building

| Building | Floor | Where | Window | On it now |
|---|---|---|---|---|
| Your house | ground | front 2 (one each side of the door), back 2, left 2, right 2 (both half hidden by the kitchen) | square | lit: painted room, curtains or blind; some dark |
| | kitchen | front 1, back 1 | square | front lit, curtains; back dark |
| | upstairs | front 2, back 2, left 2, right 2 | square | as the ground floor |
| Rival's house | ground | front 2, back 2, right 1, left 1 (hidden by the tower) | arched | all dark, nothing on them; no boards |
| | first, second | front 2, back 2, right 1, left 1 (hidden by the tower) on each | arched | the same |
| | tower, 4 floors | 4 round it on each floor, and more round its top | long, curved | the same |
| The lab | big dome, ground | 5 or 6 round it, none by the door | long, curved, leaning in | lit: painted rooms with lamps, shelves, plants; some dark |
| | big dome, upper | 6 round it | long, curved, leaning in | the same |
| | small dome | round it | long, curved, leaning in | the same |
| | left hall | none | | bare walls |
| | turrets on both domes | small ones round the front | long, curved | lit; nobody goes up there |
| Old couple's | ground (only one) | about 8, all round | long, curved | lit: painted shelves, plants, curtains; some dark |
| Gamer's house | ground | front 2, back 2 | square | dark |
| | first, second | front 2, back 2 on each; ends bare | round | dark |
| Corner store | ground | 8 round it, and a glass door | shop glass, curved | lit: painted LIVING rooms (table, lamp, plant), not goods |
| | upstairs | about 8 round it | long, curved | lit: painted rooms; some dark |

## What this means

- The painted room behind a lit pane is picked by chance, pane by pane. One
  room can show a lamp in one pane and shelves in the next. There is no way yet
  to say which picture, or "curtains", "plain glow", "dark", for one window.
- Three buildings (lab, couple's, store) and the rival's tower have curved
  walls. The Room Creator's rooms are straight-walled, so an inside cannot
  match them.
- Nothing can be put on an outside window (boards, tape, curtains, a sill
  plant).

## Mistakes in the town, to put right there

- Your house: the kitchen is built across the two right-hand ground floor
  windows. Move it so it covers none.
- Rival's: the tower stands in front of the left-hand window on every floor.
- Store: its front is so round that the big flat shop window beside the door has
  no room and is not there.
