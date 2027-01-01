def edit(p,rs):
    s=open(p).read()
    for a,b in rs:
        assert s.count(a)==1,(p,a[:70],s.count(a))
        s=s.replace(a,b)
    open(p,'w').write(s)
A='../../apps/character_creator/'
edit(A+'MANUAL.md',[("""Every window indoors, tall or not, has a **Light** row""","""**Over a deck.** With the cursor on a deck's level in Place, a door or window
goes on the wall over the deck: a real door off the gallery, a window over it.
Its heights count from the deck. **Stands on** (The floor / The deck) moves one
up or down later. One over a deck and one under it can share the same stretch
of wall. A deck needs 2.2 m over it for one, and a door keeps the deck in front
of it clear. Torches, posters, paintings and every other wall thing go on the
wall over a deck the same way, and under a deck where they are low enough.

Every window indoors, tall or not, has a **Light** row""")])
edit(A+'EXPORTS.md',[
(""": see Tall windows and window light |""",""": see Tall windows and window light. `level: 1` (left out otherwise): it is over the deck along its wall, its heights from the deck's top; its node stands at that height, with it as extras `floor` (metres) |"""),
("""`level: 1` when it stands on a deck,""","""`level: 1` when it stands on a deck, or hangs on the wall over one (its node is at the deck's top),"""),
])
edit('../../LOG.md',[("- 2026-12-29 (Room Creator, `school-rooms`, step 1 of 5)","""- 2026-12-29 (Room Creator, `school-rooms`, step 2 of 5): doors and windows on the wall over a deck (`level: 1`), every style, real holes at the deck's floor, over another below too; walked to and used from the deck; every wall thing over a deck, and under one where it is low enough. A window put behind a deck used to take the deck away without a word: now it says the deck is in the way.
- 2026-12-29 (Room Creator, `school-rooms`, step 1 of 5)""")])
p=A+'test/room_every_row_8_test.dart'
edit(p,[("""        ),
  ],
);""","""        ),
    repairRoom(
      RoomDesign(
        name: 'Gallery',
        width: 20,
        depth: 16,
        height: 6,
        decks: const [
          RoomDeck(id: 'k', x: 0, z: 0, width: 20, depth: 5, height: 2.8),
        ],
        openings: [
          for (final (i, s) in const ['plank', 'tallPointed'].indexed)
            RoomOpening.of(
              'o$i',
              openingStyle(s),
              RoomWall.back,
              3 + i * 7,
            ).copyWith(level: 1),
        ],
      ),
    ),
  ],
);""")])
