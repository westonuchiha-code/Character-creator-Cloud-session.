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

| Building | Floor | Where | Window |
|---|---|---|---|
| Your house | ground | front 2 (one each side of the door), back 2, left 2, right 2 (one each side of the kitchen) | square |
| | kitchen | front 1, back 1 | square |
| | upstairs | front 2, back 2, left 2, right 2 | square |
| Rival's house | ground | front 2, back 2, right 2, left 2 (one each side of the tower) | arched |
| | first, second | front 2, back 2, right 2, left 2 (one each side of the tower) on each | arched |
| | tower, 4 floors | 4 round it on each floor, and more round its top | long, curved |
| The lab | big dome, ground | 5 or 6 round it, none by the door | long, curved, leaning in |
| | big dome, upper | 6 round it | long, curved, leaning in |
| | small dome | round it | long, curved, leaning in |
| | left hall | none | |
| | turrets on both domes | small ones round the front | long, curved |
| Old couple's | ground (only one) | about 8, all round | long, curved |
| Gamer's house | ground | front 2, back 2 | square |
| | first, second | front 2, back 2 on each; ends bare | round |
| Corner store | ground, front | 1 by the glass door, under the awning | shop glass, flat |
| | ground, back | 1 | square |
| | ground, round ends | the whole of both ends | shop glass, curved |
| | upstairs | front 2, back 2 | round |
| | upstairs, round ends | round both ends | long, curved |

## What is on them

Nobody sees through a window, and nothing behind it is drawn: five looks (dark
glass, a plain glow, curtains, blinds, dirty glass), any of them boarded over,
the same outside and in. Set for each house in `tool/export/lib/blocks.dart`.
The door fades to black, and the inside is its own full-size room.

| Building | Windows |
|---|---|
| Your house | curtains, a glow, some dark glass; most of them lit |
| Rival's house | dark curtains and dirty glass; the front ground floor boarded over, a light behind one |
| The lab | blinds, some dark or dirty glass; over half lit |
| Old couple's | pale curtains and a glow, nearly all lit |
| Gamer's house | dirty glass and blinds, dark; one lit at the front, one floor up |
| Corner store | the shop's own glass all lit; curtains and blinds upstairs, half lit |
