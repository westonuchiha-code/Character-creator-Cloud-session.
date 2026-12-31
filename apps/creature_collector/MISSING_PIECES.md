# What the first town still needs from the Room Creator

Looked at in the Realistic look (`tool/export/test/inside_view_test.dart`
pictures them all). A new one goes beside the old one, marked by style.

## Outside
Nothing now: the dark pines and the wall of them, dead trees, grass at three
heights, water plants and boarded windows are all in the Room Creator.

## Inside
Everything once listed here is in the Room Creator now, in its realistic
style (`re...`: tube TV, stove, sink, fridge, sofa, armchair, bed, wardrobe,
plant, lamps, table, chair, sewing machine, rat cage, small cage, specimen
tank, instrument desk, generator, store shelves, magazine rack, old counter
and till, fruit crate). The rival's, the gamer's and the old couple's houses
use them; your bedroom, your house and the lab still have their first pieces.

| Piece | What is needed | Whose room |
|---|---|---|
| a game on the tube TV | `reTubeTv` shows a late film or static; someone playing needs a game's picture | gamer |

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
