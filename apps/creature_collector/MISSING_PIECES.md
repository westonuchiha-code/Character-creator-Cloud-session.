# What the first town still needs from the Room Creator

Looked at in the Realistic look (`tool/export/test/inside_view_test.dart`
pictures them all). A new one goes beside the old one, marked by style.

## Outside
Nothing now: the dark pines and the wall of them, dead trees, grass at three
heights, water plants and boarded windows are all in the Room Creator.

## Inside: not there yet
The rooms themselves are made (INSIDES.md).

| Piece | What is needed | Whose room |
|---|---|---|
| `hmWallClock` | its hands are part of its body: an hour and a minute hand of their own, turning on the clock's middle, so a game can set the time | yours |
| a small cage | one that stands on a table or shelf with a creature in it (`dwCage` only hangs) | lab |

## Inside: looks like a cartoon now
Most wanted first.

| Piece | Why | Whose room |
|---|---|---|
| `tv` | a modern flat screen, plain blue; needs an old set, on and static | yours, couple's |
| `skCrt` | bright purple case, toy city on the screen | gamer |
| `ktRange` | orange, with sticker shapes painted on | yours |
| `ktSink` | star and lightning bolt on the doors | yours, couple's |
| `ktFridge` | covered in stickers | yours, gamer |
| `lbTank` | fat yellow barrel; needs an upright glass tank to hold a creature | lab |
| `lbDesk` | rows of candy-coloured square buttons | lab |
| `lbGenerators` | big round glowing eyes | lab |
| `twGondola` | shouting toy boxes; needs dull tins and packets | store |
| `twMagRack` | bright cartoon covers | store |
| `twCheckout` | modern flat screen; needs an old till | store |
| `sofa`, `armchair` | plain blocks, no cushions | yours, couple's |
| `bed` | plain blocks, a slab for a pillow | yours, couple's |
| `plant` | leaves are flat green planks | any |
| `tableLamp`, `floorLamp` | shades are flat glowing shapes, no cloth | any |
| `wardrobe` | a box with one door | yours, rival's |
| `chair` | a flat board for a back | any |
| `hlFruitCrate` | fruit are coloured gems | store |

## Inside: not there at all
- A sewing machine on its table (the rival's sister).
- Small cages on a table or shelf, for creatures (`dwCage` is a hanging one,
  as big as a person).
- A small cage for a pet rat (the gamer).
- An old cash register (the store).

## Fine as they are
`inSofa`, `inBed`, `inGlassCabinet`, `inClothTable`, `hmDresser`,
`hmNightstand`, `hmCoffeeWood`, `hmRadiator`, `tvStand`, `shelf`, `rug`,
`table`, `ktWoodChair`, `bench`, `ktKettle`, `fdPan`, `hmMicrowave`,
`apKitchenetteWood`, `desk`, `sgComputer`, `sgMonitor`, `apComputer`,
`skConsole`, `skGamepad`, `skBeanbagLeather`, `crate`, `apFiler`,
`wkMedCabinet`, `vtScope`, `vtMeter`, `vtValveRadio`, `twCooler`, `counter`,
`tvShelf`, `ofWhiteboardStand`, `apNoticeBoard`, `hmCurtainsShut`.

## The town file's size: what is left as it is
The pine wall is about 14 MB of `town.glb`: 44 stretches, 283,288 corners of
needles, and no two corners are the same, so there is nothing in it to share.
Each stretch is shaped along its own line and stands on its own land. What
would make it smaller, none of it done:
- Each stretch built from a few ready-made trees set down again and again:
  much smaller, but the wood would repeat itself (a change of look).
- Fewer needle faces in the rows behind (a change of look).
- Corners written in smaller numbers (`KHR_mesh_quantization`, 40 bytes a corner
  to about 24, in every export): no change you could see, but every game's
  loader has to know it. A decision for the export standard, not for this town.
