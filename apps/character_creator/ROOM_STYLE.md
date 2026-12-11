# Room style guide (Room Creator v2, phase 1)

How rooms, furniture and decals should look in this world: Y2K-futuristic, street and skate
culture, vape magic. The models are chunky PS1/PS2 low-poly. The textures are hand-painted
pixel art made in code. The mock rooms in `tool/room_mock_test.dart` show it (pictures in
`Projects\Sheets\rooms\`: `style_mocks.png`, `room_mock_*.png`). They are a look proposal. Nothing
in `room_kit` uses this yet.

**Touchstones.** A bedroom in Jet Set Radio (graffiti everywhere, loud colour, cel-flat light),
Kingdom Hearts rooms (chunky, slightly toy-like furniture, warm painted textures), Mega Man
Legends at home (boxy low-poly, big readable texels, lived-in clutter), the Pokemon room and old 2D
JRPG rooms (every object is an icon: you can tell a bed, TV, fridge and plant from across the
room).

**What already feels right** (follow its rules):
- **Skateboards** (`ride_kit` skateboard): one 128-texel page per board. A deck graphic is the
  deck colour plus **three** of its own colours. Wear has three steps (new, scuffed, thrashed)
  that add more scratches along the board. Dings sit on the edges. Made-up words in our own
  chunky 5×5 letters.
- **Vapes and weapons** (`character_kit` `weapons_*`): each colourway is **five roles**: main,
  second, metal, wrap, gem. Colourways are bold on purpose. Y2K pearl, candy and gunmetal are the
  mood.
- **Clothes, shields** (`character_kit` `Painter`): shading is **flat bands** (up to 4 steps,
  never a smooth blur). Blends use an ordered dither at PS1 texel size. PS1 pages are reduced to
  **15-bit colour**. The clean look is the same picture drawn 4× finer, with the dither still
  PS1-sized.

## 1. Palette rules

- **Per object: a five-role colourway, like the vapes.** Base (the big surface), second (trim,
  doors, cushions), metal (handles, legs: chrome `#C8D0DA`, brass or black steel), wrap (fabric,
  rubber, tape) and pop (one small loud accent: a sticker, an LED, a knob). Each role gets at most
  4 banded shades. That makes **about 20 colours per object, at most**.
- **Per room: 2–3 main hues + 1 pop hue.** Walls and floor stay in mid values and are a little
  muted (teal plaster `#4F9A94`, accent purple `#6B4FA8`, cream `#EDE2C4`, oak `#B08050`,
  concrete `#8C8A86`, brick `#A04E3A`). Full saturation is kept for the pops: stickers, graffiti,
  screens, neon.
- **World pop colours** (shared by stickers, graffiti, screens, so rooms feel like one world):
  hot pink `#FF5AA8`, lime `#9CFF4A`, cyan `#38D8F0`, purple `#8C5CE8`, orange `#FF8A2A`,
  yellow `#FFD84A`, red `#E03A3A`, blue `#3A6EC8`.
- **Ink is never pure black:** `#1E1A2A` (purple-black). Paper/white is never pure white:
  `#F4EEDC`. Shadows lean purple or blue, not grey. Dirt is warm `#2A2420`.
- **Wear colours:** primer `#8C9096` under chipped paint, rust `#8E4A28`, bare wood under chipped
  wood paint.
- Floors and walls get **colourways like everything else**: a finish is a pattern plus a picked
  colourway (2–4 colours), not one fixed colour. "Kitchen tiles" in cream and terracotta, in mint
  and black, in pink and white.

## 2. Texture rules

- **Density: walls and floors 32 texels a metre; props 40 texels a metre.** Never mix more
  than about 1.5× in one view. PS1 is 1 pixel a texel with 15-bit colour. Clean is 4 pixels a
  texel: shape edges get finer, while the noise and dither stay texel-sized.
- **Hand-painted, never photo.** Flat colour areas, banded light (lit top/left edge, shaded
  bottom/right), a few deliberate details. No noise fields, gradients or photo grain. A painted
  speck is placed on purpose.
- **Draw small repeating units bigger than life** so they survive 240p. Bricks are 4 texels
  tall (about 12 cm). Subway tiles are 8×4 (25×12 cm). Floor tiles are 8×8 (25 cm). Planks are
  6 texels (about 19 cm).
- **Tiles must read as tiles, not a checkerboard.** A checkerboard is two flat colours with
  nothing between them. A tile needs:
  1. a **grout line** (1 texel, darker and warmer than either tile),
  2. a **bevel**: lit texel row on top/left, shaded on bottom/right,
  3. a **glaze glint**: one bright texel near the top-left on most tiles,
  4. **per-tile tone** (±3%) and the odd **chipped corner**,
  5. **grime in the grout**, heavier near the walls,
  6. a **pattern with a reason**, such as a border row by the walls or the odd accent tile,
     rather than an even checker.
- **Wear in three steps** (like the boards): new, used and thrashed. Wear goes where hands, feet
  and water go: dirt low on walls and along skirtings, scuffs at chair and bed height, chips on
  edges and corners, rust low on metal, rain streaks under windows, cup rings on tables.
- **Every finish is a painter plus layers**, in this order: base → banding → mottle → chips →
  scratches → grime → decals. The mock's helpers (`_tiles`, `_planks`, `_grime*`, `_chips`,
  `_scuffs`) are the start of that list.

## 3. Shape language (furniture)

- **Chunky and a bit exaggerated.** Thick slabs (tabletops 4–5 cm, mattresses 18–20 cm), fat
  legs, big handles and knobs. Make it 10–20% bigger than life where it helps a thing read as
  what it is.
- **Salvaged, DIY, street.** Pallet beds, milk-crate shelves, an old door on cinder blocks as a
  desk, school lockers from a dumpster, cable-spool tables, a couch patched with duct tape.
  Things are re-painted and stickered, not bought new.
- **Y2K shapes on top:** translucent candy plastic (CRT, phone, boombox), chrome trims,
  pill-shaped and bubble details, pearl finishes.
- **Few boxes, good silhouettes.** 6–20 boxes for most objects. Stepped ends for rounded things
  (a deck is a body and two narrower end caps). Slightly crooked placement (a locker pulled out
  and turned a few degrees) beats perfect grids.
- **Never flush, never inside each other (no depth buffer):**
  - Parts on a surface sit **proud by at least 8 mm**: doors, screens, handles, posters, frames.
  - Wall-mounted things hang **1 cm off the wall** on layer 0, after the walls.
  - Faces that touch or are hidden get left out: bottoms on the floor, backs against walls,
    tops under a counter.
  - Tilted parts must clear their neighbours.
  - Props share one exact-sort group (`Node.sortGroup`). The floor is layer -2. Walls and the
    ceiling are layer -1.
  - The mock checks every room against a depth buffer from three angles. All three rooms come
    out at 0.00% wrong pixels. That check, or a better one, should gate every new object.

## 4. Decals

The world is decorated with decals. Plain walls are a background for them, not the finish.
- **Painted into the surface's texture** (no extra geometry, so nothing can sort wrongly): tags,
  pieces, sticker bombs, splatters, spills, rain streaks, stains, the buffed-over patch.
  Walls and floors are painted per wall as one texture. A room's decals are data (kind,
  position, colourway, seed) baked into that wall's texture when the room is built.
- **Objects with thickness** (layer 0, 1 cm off the wall, about 1.2 cm thick): posters on paper
  or foam board, canvas paintings (4 cm deep stretched frames, raw edges with staples), signs,
  skate decks on a rack.
- **Kinds:**
  - **Stickers**: white die-cut rim, rounded corners, a fill colour, one ink picture (star,
    heart, eye, bolt, a 3-letter made-up word). Slapped at angles, overlapping in "bombs" on
    lockers, fridges, desks and CRTs.
  - **Tags**: marker or spray, leaning letters, one colour, a few drips.
  - **Pieces**: fat letters in two banded colours, an ink outline, a 3D block shadow, white
    shine dashes, drips, on a sprayed dither cloud.
  - **Splatters**: a blob with a noisy edge, droplets and drips on walls, a glossy lit rim.
  - **Spills**: flatter, no drips, on floors.
  - **Posters**: paper, a bold picture, halftone dots, tape at the corners, a dog-ear.
  - **Canvas paintings**: banded skies, blocky skylines, brush dabs a step lighter.
- **Words are made up** (ZAP, RAD, NEO, SK8, POP...). No real brands or logos.

## 5. Lighting mood

- **Warm key, cool fill.** Lamps are warm (peach, pink); ambient and window light are cool
  (lilac, blue). Each room has 2–4 point lights and a dim sun through the window side.
- **Glows are unlit texture:** screens, neon, lamp shades, vending glass, burner rings, LEDs.
  Each glowing thing also has a small coloured point light, so the room picks up its colour
  (magenta from the arcade, cyan from the vending machine, lime from the neon).
- **Screens have scanlines** (every other texel row a step darker) and a dark bezel edge.
- Rooms read **bright and colourful, not gloomy**, even at night: JSR and KH, not survival
  horror. Darkness lives in the corners and low on the walls (grime), not over the whole room.
- **The ceiling is part of the look**: an inside view needs it (painted plaster, tiles, beams,
  exposed pipes in a garage).

## 6. Starter objects (about 40)

**Bedroom:** pallet bed (pallets, mattress, pillow, blanket), milk-crate nightstand, CRT TV
(translucent candy shell), game console + controller, floor lamp (paper shade glow), lava lamp,
desk from an old door on cinder blocks, skate-deck wall rack, beanbag, posters, sticker-bombed
wardrobe, record crate + turntable, sneaker pile.

**Kitchen:** counter run (painted cabinets, laminate top with a painted sink), retro enamel stove
(glowing burner), Y2K pastel fridge (magnets, photos, stickers), wall cupboards, jar shelf,
formica table, chrome stools with taped vinyl, pendant lamp, wall clock, boombox, microwave,
rice cooker / kettle, cereal boxes and mugs.

**Hangout / garage:** salvaged school lockers (painted, dented, chipped to primer and rust, vents,
number plates), arcade cabinet (glowing screen and marquee, plays sounds when used), vending
machine (glowing drink rows), patched couch, crate + plywood table, cable-spool table, canvas
paintings (hung and leaning), paint cans and spills, kicker ramp + cinder block, neon strip,
workbench with spray cans, speaker stack.

**Shop:** counter with till, glass display case (vape wands, decks), slatwall with boards, sticker
rack, neon OPEN sign, gumball / capsule machine, shelf unit, door bell.

**Classroom (salvage):** school desks and chairs, chalkboard with doodles, teacher's desk, globe,
locker bank, cubby shelf, wall clock, PA speaker. These are also the source of the "rescued from
the dumpster" pieces in the other rooms.

**Shell finishes to add (as colourways, not fixed colours):** worn planks, glazed floor tiles,
subway tiles, painted plaster, two-tone painted cinder block with a stripe, brick (with buffed
patches), concrete with saw-cut joints and a parking line, Y2K bubble wallpaper (slightly off
register), carpet tiles, corrugated metal. Plus the Creator's own texture library.

## Next (not in this phase)

- Port the painters into `room_kit` as finishes with colourways, and add decals to the room file.
- Add the objects above one at a time, each passing the depth check.

## World colour philosophy (owner, 2026-12-09)

The look is Dreamcast-era Y2K (Sonic Adventure, Jet Set Radio energy), but set in a world where
the late '80s and '90s never fully left: a small town in the early 2000s, where cars, shop
fronts, paint and wallpaper from 10-20 years earlier are still hanging on. So the palette mixes:
- **Y2K brights** for accents: hot pink, lime, electric cyan, tangerine, violet, chrome.
- **'90s holdovers**: teal and pink together, pastel stripes, mall pastels (see the RiverFair
  mall catalogue), faded neon.
- **Hardware beiges and off-whites**: the colour of a Dreamcast, an old Apple II, a grey CRT, a
  yellowed keyboard. Cream, putty, warm grey, sun-faded plastic (the hover-kart's cream seat
  is the reference).
- **'80s leftovers**: wood-panel brown, mustard, rust orange, burgundy, worn carpet patterns.
Bright accents sit on top of worn, slightly yellowed bases. Things look used and kept, not new.
