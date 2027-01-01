exec(open('/tmp/claude-0/s/954265419635/scratchpad/s2.py').read().split("edit('lib/src/design.dart'")[0])
A='../../apps/character_creator/'
edit(A+'MANUAL.md',[("""  and **Lip** (how high its edge stands: the full 1 m parapet, a low kerb,
  or none).
""","""  and **Lip** (how high its edge stands: the full 1 m parapet, a low kerb,
  or none). A deck on columns also has **Columns** (Slim posts, Stone
  piers, Round columns, Twisted columns, Stacked blocks) and **Arches**
  between them along its open edges (None, Round, Pointed, Low; they keep
  room to walk under them, and a stretch where stairs come down has none).
  Any deck's **Edge** is its solid parapet or lip, a **Banister**, an **Iron
  rail**, or **Nothing**; a banister or a rail also goes down each side of
  stairs 1 m wide or more, and stops where another deck goes on at the same
  height, so two decks make one gallery round a corner. **Stone colour** is
  the colour of the columns, arches and rail.
""")])
s=open(A+'EXPORTS.md').read()
i=s.index("(0-1 m in 0.05 steps; 0: none; left out: the full 1 m) |") if "(0-1 m in 0.05 steps; 0: none; left out: the full 1 m) |" in s else -1
edit(A+'EXPORTS.md',[("""0-1 m in 0.05 steps; 0: none; left out: the full 1 m) |""","""0-1 m in 0.05 steps; 0: none; left out: the full 1 m); when dressed (each left out otherwise): `columns` (`pier`, `round`, `twisted`, `blocks`), `arches` (`round`, `pointed`, `low`), `rail` (`banister`, `iron`, `open`: nothing) in the parapet's place, `trim` (their colour, `#RRGGBB`). They are nodes `deck_<id>_trim...`, part of the deck; the deck node's extras say `columnStyle`, `arches`, `rail`, and `parapet` is the rail's height (1; 0 for `open`: a game lets a character walk off). `columns` there are still the cells in the way |""")])
edit('../../LOG.md',[("- 2026-12-29 (Room Creator, `school-rooms`, step 2 of 5)","""- 2026-12-29 (Room Creator, `school-rooms`, step 3 of 5): a deck's columns (four sturdier styles), arches between them (round, pointed, low), and a banister or an iron rail in the solid parapet's place, down its stairs too, all in one stone colour. A rail stops where another deck goes on at the same height; the old solid parapet still runs across such a joint, as it always did (left alone: old rooms stay as they are).
- 2026-12-29 (Room Creator, `school-rooms`, step 2 of 5)""")])
p=A+'test/room_every_row_8_test.dart'
edit(p,[("RoomDeck(id: 'k', x: 0, z: 0, width: 20, depth: 5, height: 2.8),","""RoomDeck(
            id: 'k',
            x: 0,
            z: 0,
            width: 20,
            depth: 5,
            height: 2.8,
            columns: 'pier',
            arches: 'round',
            rail: 'banister',
          ),"""),
("  which: (c) => c == 'openings',","  which: (c) => c == 'openings' || c == 'room',"),
("// in a high wall, an older window lit.","// in a high wall, an older window lit; a gallery's columns, arches and\n// rail.")])
if bad:
    for b in bad: print(b)
else:
    for p,t in ALL.items(): open(p,'w').write(t)
    print('ok')
