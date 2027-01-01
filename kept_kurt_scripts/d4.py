exec(open('/tmp/claude-0/s/954265419635/scratchpad/s2.py').read().split("edit('lib/src/design.dart'")[0])
A='../../apps/character_creator/'
edit(A+'MANUAL.md',[("""  and the long walls' doors and windows stay clear; a thing on a long
  wall must fit under where it springs.
""","""  and the long walls' doors and windows stay clear; a thing on a long
  wall must fit under where it springs.
- **Wall details** (Surfaces, any indoor room):
  - **One wall different**: Back, Left, Right or Front in a finish of its
    own (**That wall**); in an L- or T-shaped room, every wall that faces
    the same way.
  - **Lower band**: the walls' lower part in a second finish (any wall or
    floor finish: boards, tiles, stone), **Band height** 0.4 to 2 m, with
    or without a **Rail along the band**.
  - **Skirting** (Plain board, Tall stepped, Stone blocks) along the floor
    and along a deck's floor, and **Cornice** (Curved, Stepped, Row of
    blocks) under the ceiling; under an arched ceiling it runs where the
    arch springs. A crumbled ruin has no cornice.
  - **Moulding colour**: the skirting, the rail and the cornice.
  - They go round every corner and stop at doors, windows, stairs and
    decks; the rail and the cornice also stop at a poster or a painting
    hung over them. In a cave they follow the rock.
""")])
s=open(A+'EXPORTS.md').read()
i=s.index("| `vaulted` | `true` only"); j=s.index("\n",i)
row=s[i:j]
edit(A+'EXPORTS.md',[(row,row+"\n| `wallTrim` | Indoors, only when set: `wall` (`back`, `left`, `right`, `front`) with `wallFinish`, that side's own finish; `band` (a finish), `bandHeight` (0.4-2 m), `rail: false` for none; `skirting` (`board`, `tall`, `stone`), `cornice` (`cove`, `stepped`, `blocks`), `colour` (`#RRGGBB`). In the `.glb` the same map is in the room's extras; the finishes are materials `ledge:<finish>` with their pictures, the band is each wall's node `<wall>_inside_band`, the mouldings `<wall>_trim...`, all children of their wall, so a wall a game hides takes them along |")])
edit('../../LOG.md',[("- 2026-12-29 (Room Creator, `school-rooms`, step 3 of 5)","""- 2026-12-29 (Room Creator, `school-rooms`, step 4 of 5): wall details for indoor rooms: one wall different, a lower band in a second finish with a rail, three skirtings, three cornices, one moulding colour. On rock the mouldings are set on the wall's own facets (following the formula they were made from left them poking through).
- 2026-12-29 (Room Creator, `school-rooms`, step 3 of 5)""")])
edit(A+'test/room_every_row_8_test.dart',[("""    repairRoom(
      RoomDesign(
        name: 'Gallery',""","""    repairRoom(
      const RoomDesign(
        name: 'Wall details',
        trim: WallTrim(
          wall: RoomWall.back,
          wallFinish: 'brick',
          band: 'oak',
          skirting: 'board',
          cornice: 'cove',
        ),
      ),
    ),
    repairRoom(
      RoomDesign(
        name: 'Gallery',"""),
("a gallery's columns, arches and\n// rail.","a gallery's columns, arches and\n// rail; a room's wall details.")])
if bad:
    for b in bad: print(b)
else:
    for p,t in ALL.items(): open(p,'w').write(t)
    print('ok')
