# Room Creator (plan, owner-approved 2026-12-07)

Source: the owner's idea of 2026-12-03 (word for word in the Flutter cloud session), the v1 pitch
of 2026-12-07, and the owner's addition of 2026-12-07:

> "we also want to make sure to build it in such a way where we can export those rooms as they are
> after their build and they will have a logic to them including the items that are placed in the
> room so then we can import them into the movie Creator which will also have to be updated to be
> able to accept those files and then when we're creating movies in the movie Creator we can add a
> room and characters placement and move the camera around to film freely within that room so then
> that way we can do outdoors and indoors."

## v1

- **Where it lives:** a new creator in the Character Creator's Start menu (next to Weapons and
  Skateboards). It uses the same look and the same controller-only menus.
- **The room:** pick its size; floor, wall and ceiling finishes come from the texture library.
  Doors and windows go in the walls. Walls on the camera side cut away.
- **Placing objects:** a snap grid. Pick from a picture grid, move with the d-pad, rotate, and stack
  on surfaces (a lamp on a table).
- **Objects:** about 15–20, starting from Puppet Stage's blocky props. No new art in v1.
- **Logic tags:** each object says what it is and what it does: light (on/off), door (opens),
  seat (sit spot and facing), container/drawer (opens). Tags hold the state too (lamp on or off).
- **Room file:** a room is saved to the Asset Locker as a new kind, `room`. Save as a JSON design:
  size, finishes, openings, and every object with its id, position, rotation, what it stands on,
  tags and state. Export a .glb with the tags in glTF extras, so any game knows what each object is.
- **Movie side:** Clip Studio's scene mode (the "movie creator") loads a saved room as the set. That
  means:
  - placing characters in the room
  - the room's seats and doors working with the moves (sit on the sofa, open the room's door,
    switch the lamp)
  - a free camera to film anywhere inside, with the cut-away walls
  - outdoor sets and rooms both usable in a scene

  Puppet Stage gets the same room loading where it's cheap.
- **Engine limit:** engine3d has no depth buffer, so there's a cap on objects per room, and walls
  cut away toward the camera.
- **Model:** Opus only (owner). Fable only if Opus is stuck.

## Later

- The building generator: size, storeys, brick style, windows and doors, and a number of
  apartments filled from saved rooms. (First building made: Sunny Court, below. Still to come:
  the outside of the building, a generator that takes sizes and storeys as settings, units
  filled from saved rooms.)
- New furniture art.
- Characters walking around and using objects in a game.

## v2: owner's notes from using it (2026-12-09), to plan and approve

Works well: picking objects and placing them on the snap grid; the object logic (TV, TV stand
cabinet opening). Everything else below is wanted.

**Look and aesthetic (the big one).** Phase 1 proposal: ROOM_STYLE.md and the mock rooms of `tool/room_mock_test.dart`. Every object, texture and colour must fit this game's
world: think a bedroom in Jet Set Radio, Kingdom Hearts, Mega Man Legends (Mega Man at home),
the Pokemon room and other old 2D JRPG rooms. Today's furniture is generic (the rug looks like
the Rat Quest rug); lamps, beds, sofas could look far cooler.
- Textures: only 8 floors and 9 walls although the app has many more textures (the Creator's own
  texture library); use far more, creatively.
- Colours for floors/walls rethought with the same kind of limits/palettes the Character
  Creator, skateboards and vapes use (those feel right). Kitchen tiles read as a plain
  checkerboard, not kitchen tiles.
- Wall stickers / graffiti: decorate walls (brick included) so plain finishes belong in this world.
- Decals: paint splatters, spills on floors and walls; posters; canvas paintings.

**Objects: many more**, slowly improving model quality over time. Ideas from the owner:
beat-up painted lockers salvaged from a school dumpster, posters, paint splatters/spills,
canvas paintings, a vending machine, old arcade machines that play sounds when used. Plus what
it takes to rebuild classic JRPG rooms. Fix clipping on opening parts (TV stand cabinet) and
better object textures.

**Placing doors and windows like objects:** pick one, it sits on the cursor, move it along the
walls on the snap grid, full rotation where it makes sense, set it down. More door and window
styles.

**Viewing:**
- More zoom in and out.
- The ceiling is cut away while editing, so ceiling choices can't be seen: add an inside view.
- A walk-around mode: put a character in the room and walk around, interacting with objects
  (owner's idea; this one crossover is wanted in rooms).

**Still open from the owner's earlier list (which logic to add):** links between objects
(switch -> lamp, key -> chest), multiple states and actions, contents/rewards, triggers and zones,
bigger spaces (stairs, floors, L-shapes, outdoors).

**Built 2026-12-09 (room logic, owner-approved):** links (any object can work other things: a
wall switch toggles a lamp, a lever opens a door, a key unlocks a chest; Logic's Link to points
the cursor at each target, A links or unlinks, B is done; mouse: click a thing to pick it, click
targets while pointing; the links show as arcs in the editor), states with more than two values
(per type: a lamp off/on/broken, a TV off/on/static, a container closed/open/locked/empty, a door
closed/open/locked), contents for containers and storage (picked from a list or typed), text for
readable things (sign, book, poster, note). New objects: wall switch, floor button, lever, key,
note, sign. The room file is version 2 (version 1 still loads); the format is in EXPORTS.md.
Still open: triggers and zones, bigger spaces.

**Built 2026-12-09 (bigger spaces, toward the 1990s mall and fun park):**
- **Floor plans:** Room's Shape the floor: the cursor goes anywhere on
  the grid, A (or a click) takes a cell of floor out or puts it back,
  B is done. L-shapes, T-shapes, courtyards; the floor stays in one
  piece. Walls follow the edge with proper inner corners; doors, windows
  and wall things go on any run of wall (the Openings rows list the runs:
  Back, Back 2 ...).
- **Big spaces:** up to 40 m a side and 8 m high; the object budget
  grows with the floor (40 up to a 12 m room, 80 in a 40 m hall),
  doors and windows up to 32. Zooming in on a big space follows the
  cursor. Frame cost measured: a 40 m hall of 80 objects costs what a
  full 12 m room of 40 does (about 23 ms at 1280 × 1080).
- **Outdoors:** Room's Space: Indoors or Outdoors; a fence (none, 0.6 to
  2 m; doors in it are gateways), a sky (clear day, overcast, sunset,
  dusk, night), ground finishes grass, paving slabs and asphalt, a hedge
  for the fence.
- **Decks:** Room's Add a deck: a floor one level up (place, size,
  height 1-4 m), columns and a parapet made for it, Add stairs and Add a
  ramp (side, place, width). Place's Level (or Page Up / Page Down) puts
  the cursor on the deck: things stand on it.
- The room file is version 3 (1 and 2 still load); the .glb carries the
  outline, the wall runs, the decks and every flight's steps and
  landings for games (EXPORTS.md). Pictures:
  `Projects\Sheets\rooms\bigspace.png`.
- Not yet: more than one level above the floor, decks that are not
  rectangles, curved walls, wall things on a deck, stair rails.

**Built 2026-12-09 (walk mode, owner-approved):** the menu's Walk around
asks who walks (Ready-made: Juno, Kei, Bo; RB: My characters, only read:
nothing of theirs is saved or changed), then they walk the room as it is.
- **Controller:** left stick walks (pushed all the way: runs; the d-pad
  walks too), right stick turns and tilts the camera, LB/RB turn it an
  eighth, R3 puts it behind them; A does what the prompt says (open or
  shut a door, a drawer, a chest (it says what is inside), switch a lamp,
  TV or arcade, flip a switch or pull a lever (its links work), use a key
  (unlocks what it links to), read a note or sign, sit on a seat, ride a
  ride); X its second thing (start or stop a ride, sitting on it too);
  B stands up, or (standing) goes back to editing; Start goes back too.
  Keyboard: WASD or the arrows walk, Shift runs, Q/E turn the camera,
  Enter does A, R does X, Esc does B; a mouse drag turns the camera.
- **Moving:** they stay on the floor plan, a step off the walls, out of
  furniture (its footprint; rugs, decals, track and lanes are walked
  over), columns and parapets; they go up stairs and ramps onto decks and
  under decks with headroom. Walk and run clips play at their feet's own
  speed (no sliding).
- **Seats and rides:** A on a seat steps to it and sits (the sit-on-a-chair
  move, the hips on the seat); on a running ride they go round with their
  horse or plane, the camera outside the ride looking in.
- **Drawing:** the character joins the room's sort group (room_kit's
  `joinRoomSort`): measured against a depth buffer in the skater bedroom
  (five places, 32 views each) 867 wrong pixels before, 282 after; what
  is left is mostly where she sits right by a cut-away wall's stub.
- **Back to editing:** the room comes back as it was, the things' states
  as walking left them (one step to undo).
- room_kit's `walk.dart` (WalkMap, walkActions, useThing, thingInReach,
  seatPose) is the same for any game that plays a room.
- Pictures: `Projects\Sheets\rooms\walk_mode.png`.
- Not yet: jumping, ladders, pushing doors with a hand, carried gear on
  the walker, more than one walker, the camera kept out of tall furniture.

**Built 2026-12-09 (the apartment building, Sunny Court):** three floors of eight units, 24 in
all: 22 studios, **101 the management office** (by the street door) and **108 the laundry
room** (by the stairs), a hall and a stairwell on every floor.
- **Rooms are rooms.** Each unit, hall and stairwell is its own normal `.room.json` (version 3),
  so a game or the Room Creator opens any one by itself (the Load screen's new **Apartments**
  tab lists all 30). A small **building file**, `sunny_court.building.json` (kind `building`,
  version 1), lists the floors (each with its hall, stairwell and units), every room's file, key,
  role (`studio`, `office`, `laundry`, `hall`, `stairs`), unit number, who lives there, and its
  place on its floor's plan (cells of its back left corner and its turn: odd units sit on the
  hall's back side, even ones turned round on its front side), plus the **links**: each unit's
  door (`entry`) to its door in the hall (`d204`), the hall's `stairs` door to the stairwell's
  `hall` door, and (kind `stairs`) the top of a stairwell's landing deck (`landing`) to the next
  floor's `down` door. The top landing (the roof) is shut. All in
  `packages/room_kit/samples/apartments/`.
- **Generated, seeded.** `room_kit`'s `apartments.dart` (`generateApartments(seed: 1999)`,
  `apartmentBuilding`) makes them: the same seed makes the same files (the test writes them out
  and checks it). A studio is 7 x 6 m, 2.7 m high: the door at the front (the hall side), two
  windows at the back; TV corner and seat at the back left, desk between the windows, bed and
  nightstand at the back right with storage on the right wall, the **bathroom corner** (shower,
  toilet, basin with mirror) at the front right, the **kitchen corner** (a kitchenette counter
  and fridge, or the sink, range and jar shelves) at the front left with the table, a pendant
  on a wall switch by the door (linked). Half the studios are mirrored. Each tenant picks the
  kinds (bed, storage, kitchen, table, TV or CRT, seat, desk, rug), finishes, door and window
  styles from ROOM_STYLE.md's world, and adds their own things: 102 Mika the gamer (arcades, a
  beige computer), 103 Dee the skater (deck rack, graffiti), 104 Rosa the plant lover, 105
  Mr. Okafor the neat one, 106 Jojo the messy one, 107 Lou the musician (three boomboxes, party
  lights), 201 Ivy the painter (mural, workbench, splats), 202 Ben the bookworm, 203 Sunny the
  arcade collector, 204 Nana Pearl ('80s wood kitchen, armchairs), 205 Kai the night-owl DJ,
  206 Tess the minimalist, 207 Gus the tinkerer, 208 Pip the cat person, 301 Vee the snack
  fiend (own vending machine), 302 Marco the chef, 303 Zed the sci-fi nerd, 304 Lin the
  student, 305 Bea the water lover (a pond fountain), 306 Rex the punk, 307 Momo the kawaii
  fan, 308 Ash who just moved in (boxes). Notes and signs carry their text.
- **New objects** (`apartment_objects.dart`, in the picker): washer and dryer (the round door
  opens; baskets stand on top), laundry basket, filing cabinet (top drawer opens), computer
  (beige desktop, CRT with a glowing screen, keyboard, mouse, floppies), office chair, key
  board, notice board, a bank of 24 mailboxes (the street hall), toilet (a seat), shower (a
  half-drawn curtain; walls go behind it and on its left), basin with a mirror, and a
  kitchenette counter in mint and in '80s wood. All pass the flush check at 0.0-0.2 wrong
  pixels per 10000 with no coplanar layers.
- **Budgets:** studios hold 21-39 objects of 40; halls (28 x 3 m) 19-20 and 10 doors and
  windows of 11. The flush test checks all 30 rooms (wrong pixels 0.0-6.4 per 10000, limit 25).
- **Walk mode follows the links:** at a linked door A goes through ("Go in to 204 Nana Pearl
  (grandma)", "Go out to the hall", "Go to the stairs"); at the top of a stairwell's flight
  A goes up to the next floor, its `down` door back down. The next room is built and the
  walker stands a step inside, facing in. Back to editing, the editor has the room they ended
  in (one step to undo). room_kit's `buildingTrip`, `deckUnder` and `arrivalSpot` are the
  same for any game.
- Pictures: `Projects\Sheets
oomspartments.png` (plans of the three floors, every unit,
  the office and the laundry larger, the halls and stairwells);
  `packages/room_kit/tool/apartments_sheet_test.dart` draws it.
- Not yet: the building's outside, a lift, the street, things carried between rooms (a room's
  changed states are not kept when walking out of it).

**Built 2026-12-13 (colourways and photo tiles, groundwork; to review):**
- **Colourways per placed object** (room_kit `colourways.dart`): each type's colour slots
  (body, trim, accent, fabric, metal) are found from its own colours; it has its own look
  plus 3 of the world's colourways (electronics 4, with the one muted Dreamcast putty).
  Fabric, metal and body slots can be made of a photo tile. Saved as `colourway` on the
  object (left out: its own look, so old rooms load unchanged). Place: the Colour row, or
  Y (keyboard K) on the thing in hand or under the cursor opens its colourway grid.
  Painted pictures (decals, posters, stickers) keep their art.
- **The owner's photo tiles in rooms** (`photo_tiles.dart`): every character_kit tile
  (cloth, metals, plastic, rubber, acrylic, enamel, paper, leather, board) as a grey object
  texture tinted by the part (40 texels a metre, five flat steps, 15-bit, made once), and
  ten photo finishes for walls, floors and ceilings (panels, tiles, planks; 32 texels a metre).
- Sheet: `review/rooms_colourways.png` (`packages/room_kit/tool/colourways_sheet_test.dart`).
