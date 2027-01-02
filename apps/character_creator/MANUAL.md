# Character Creator: User Manual

This manual explains what the Character Creator app can do and how to use it.
It covers every creator inside the app. It describes the app as it is built
today. When a creator changes, its section here changes too.

For the exact file formats a game reads, see `EXPORTS.md`. This manual only
says what each file is for.

## Contents

1. [What each creator makes](#1-what-each-creator-makes)
2. [The screen](#2-the-screen)
3. [Controls](#3-controls)
4. [The Start menu](#4-the-start-menu)
5. [Character Creator](#5-character-creator)
   - [Start: origins and cast](#start-origins-and-cast)
   - [Body](#body)
   - [Face](#face)
   - [Hair](#hair)
   - [Clothes](#clothes)
   - [Outfits](#outfits)
   - [Extras](#extras)
   - [Jewels](#jewels)
   - [Prints](#prints)
   - [Gear](#gear)
   - [Moves and poses](#moves-and-poses)
   - [Painting your own print](#painting-your-own-print)
6. [Weapon Creator](#6-weapon-creator)
7. [Ride Creator](#7-ride-creator)
8. [Vehicle Creator](#8-vehicle-creator)
9. [Car Creator](#9-car-creator)
10. [Item Creator](#10-item-creator)
11. [Room Creator](#11-room-creator)
   - [Terrain (outdoor land)](#terrain-outdoor-land)
   - [Battle (battle settings)](#battle-battle-settings)
12. [Monster Creator](#12-monster-creator)
13. [Effects](#13-effects)
14. [Portraits and the Poster maker](#14-portraits-and-the-poster-maker)
15. [Game pack](#15-game-pack)
16. [Saving, loading and the Asset Locker](#16-saving-loading-and-the-asset-locker)
17. [Exports: what files you get](#17-exports-what-files-you-get)
   - [Using exports in Clip Studio](#using-exports-in-clip-studio)
18. [Settings and looks](#18-settings-and-looks)
19. [Triangle budgets](#19-triangle-budgets)
20. [If something goes wrong](#20-if-something-goes-wrong)
21. [Keeping this manual up to date](#21-keeping-this-manual-up-to-date)
22. [Game UI](#22-game-ui)
23. [Lighting](#23-lighting)
24. [Character Creator (non-anime)](#24-character-creator-non-anime)

24. [Fonts](#24-fonts)

24. [Sound effects](#24-sound-effects)

---

## 1. What each creator makes

All creators are inside the one app. Open them from the Start menu.

| Creator | What it makes | Saved as | Main export |
|---|---|---|---|
| Character Creator | People: body, face, hair, clothes, jewels, prints, gear | `character` | `.glb` with moves, `.png`, portraits |
| Character Creator (non-anime) | People as a console of the early 2000s drew them: a low-poly man or woman, dressed, block hands to swap, one small painted picture; body sliders | `character` (model `realistic`) | `.glb` with moves |
| Weapon Creator | Swords, shields, vape wands, brushes and guns, built from parts | `weapon` | `.glb`, inventory icon |
| Ride Creator | Skateboards | `ride` | `.glb` |
| Vehicle Creator | Karts, cars, monster trucks and boats (toy-like, mix and match) | `vehicle` | `.glb` + `.vehicle.json` |
| Car Creator | Detailed road cars (nine bodies) with tuning parts | `car` | `.glb` |
| Item Creator | Potions and drinks, keys, coins, gems, books, boxes, spiky balls, orbs, mushrooms, desk toys, chests, plain items (healing and cures, food) | `item` | `.glb` + `.item.json`, inventory icon |
| Room Creator | Rooms, yards, big spaces and sculpted outdoor land, with furniture, logic and battle settings | `room` | `.glb` (+ the room design) |
| Monster Creator | Monsters on their own skeleton (spider, bat, rat) | `monster` | `.glb` with moves |
| Effects | Battle and magic effects, smoke, status loops, emote bubbles | (pictures; voxels: models) | `.png` sheet + `.vfx.json`; voxels `.voxel.glb` + `.vox` |
| Game UI | Arrows, pointing hands, buttons, button prompts, damage numbers, icons, item kinds, windows, bars, loading animations, the racing HUD in ten styles, wanted poster, vehicle panel, mail window, shop rows, equipment and save slots, map markers, battle screen changes | (pictures) | `.png` strip + `.ui.json` |
| Sound effects | Sounds for menus, battle, magic, steps, doors, monsters, weather, cars, people and things | (sounds) | `.wav` files + `sfx.json` |
| Fonts | Our own eight pixel fonts for a game's text | (fonts) | `.ttf` + glyph sheet `.png` with `.fnt` metrics |
| Poster maker | Posters of characters and cars | (picture) | `.png` in the Asset Locker |
| Game pack | One folder with many saved things for a game | (folder) | `pack.json` + files |

**Everything you can pick, by name:** `CATALOGUE.md` (beside this
manual) and the lists in `catalogue/` have every hat, coin, object, car
part, move, effect and sound, with its id for a game's code. Search them
for a plain word to see if a thing exists.

Every creator saves to this device and to the **Asset Locker**, the shared
library all the apps in the suite use (see section 16).

---

## 2. The screen

Every creator uses the same screen:

- **Top bar:** the categories (Body, Face, Hair...). Under it, the pages of
  the category you are on.
- **Left side:** the page's rows. Each row is one setting.
- **Right side:** the live 3D preview. The name plate sits under it. Tap the
  name to change it.
- **Top left of the preview:** how many triangles the model uses against its
  budget ("1,240 / 1,500 triangles"). It turns pink when over the budget.
- **Bottom:** the button prompts. They show your controller's own symbols, or
  keyboard keys. They hide while you use touch.

The screen fits itself to a TV or PC, the Retroid Pocket, or a phone. On a
big screen everything is drawn larger so it can be read from the sofa.

### Rows

A page is a list of rows, like a console menu.

- **Choice row** (`Top ◀ Hoodie ▶ 4/31`): left and right step through the
  choices on the spot. A opens a grid of pictures of *your* model wearing
  each choice. Moving the cursor in the grid shows it on the big model. A
  picks it. B goes back to how it was.
- **Colour row** (`Colour ◀ ■ Cobalt ▶`): left and right step through
  swatches. The grid's first cell, "Custom colour…", lets you mix your own
  with Hue, Colour and Brightness (and a Hex code).
- **Number row:** a slider in steps.
- **On/off row:** a switch.
- **Action row:** does one thing when you press A (for example "Randomise
  everything").
- **Notes:** grey lines that explain why something can't be changed right
  now.

A choice that would not fit is greyed out with a short reason (for example
"Too bulky with this jacket"). Left and right step over it, so a row never
gets stuck. In the grid the reason is written in full under the pictures.

A row that would change nothing is not listed: a livery's, a wrap's or a
tail's own colours and sizes come up once there is a livery, a wrap or a
tail.

Each page remembers which row you were on.

### Camera

Each page moves the camera to what it changes: eyes close up, hair from
behind, shoes from low down, and so on.

- Drag to turn, pinch or scroll to zoom, two fingers or right-drag to move up
  and down.
- The buttons on the preview give the next camera shot, and the page's own
  view again.
- The Start menu's View page has a Camera row to pick a shot.

### Randomise, undo

- **Shuffle** (X, or R on the keyboard) randomises just this page or
  category.
- **Randomise everything** is in the Start menu (and Shift+R).
- **Undo / Redo** are in the Start menu (and Ctrl+Z / Ctrl+Y). On a touch
  screen there is also an Undo button.
- **Trying things on a car costs nothing** (Car Creator): when an option
  pushes another one out (an open top takes the bubble windows with it), the
  car remembers what you had picked. As soon as it fits again it comes back
  by itself, unless you changed it yourself in the meantime. Loading a car or
  shuffling the whole car starts afresh.

---

## 3. Controls

The whole app works with a controller alone, with a keyboard and mouse, or
with touch alone. The prompts at the bottom follow whatever you used last.

### Controller (and the matching keys)

| Button | Key | What it does |
|---|---|---|
| D-pad up / down | ↑ ↓ | Move up and down the list |
| D-pad left / right | ← → | Change the value on the spot |
| A | Enter | Open all the choices (a grid of pictures); choose there |
| B | Esc | Back / cancel |
| LB / RB | Q / E (or `[` `]`) | Pages of this category |
| LT / RT | Z / C (or Page Up / Page Down) | Categories |
| X | R | Shuffle this page |
| Y | A D W S | Camera mode: the d-pad turns, the triggers zoom |
| Left stick | | Up and down zoom, left and right turn |
| Right stick | | Turns and tilts the camera |
| R3 (click right stick) | V | Next camera shot |
| L3 (click left stick) | Home | Back to this page's camera shot |
| Start | M | The Start menu |
| Select | F12 | Screenshot, from anywhere |
| | H or F1 | The controls help screen |

Only the d-pad moves through rows. The left stick moves the camera.

**Camera mode (Y)** is for pads with no right stick, like the Retroid
Pocket Classic. The d-pad turns and tilts, the triggers zoom, A goes to the
next shot, X starts or stops the spin (where there is one), B is done.

### Keyboard only

- Ctrl+Z undo, Ctrl+Y (or Ctrl+Shift+Z) redo, Ctrl+S save.
- Shift+R randomises everything.
- A / D turn the model, W / S zoom.
- F11 switches full screen on the PC.

### Touch

- Tap a row's arrows (they are big, at least 48 dp) to step it.
- Tap a row's value to open its grid.
- Drag the preview to turn it, pinch to zoom, two fingers to move.
- Three big buttons: Menu, next camera shot, and Shuffle (plus Undo).

### Typing names with a controller

An on-screen keyboard opens: the d-pad moves, A types, X rubs out, Y adds a
space, Select changes case, Start is done, B cancels. A real keyboard or a
phone gets a normal text box.

### Screenshots

Select (or F12) saves exactly what is on screen as a PNG. On Windows it goes
to `%USERPROFILE%\Projects\Screenshots\character-creator`; elsewhere to a
Screenshots folder in the app's documents. A white flash and a "Screenshot
saved" note confirm it.

---

## 4. The Start menu

Press **Start** (or **M**, or tap Menu). The menu has four pages. LB/RB flip
pages; up and down move (and run on to the next page); A chooses; left and
right change a setting on the spot; B or Start closes.

**Page 1 (the creator's name: Character, Ride, Weapon...)**

- **Resume**: close the menu.
- **Undo / Redo** (when there is something to undo or redo).
- **Load ...** (in every creator except the character): the ready-made
  designs and your saves, as pictures.
- **Walk around** (Room Creator only): walk a character through the room.
- **Name**: rename what you are making.
- **Randomise everything**.
- **The other creators:** Character Creator, Ride Creator, Weapon Creator,
  Room Creator, Vehicle Creator, Item Creator, Car Creator, Monster Creator.
  Switching keeps each creator's work, undo history, page and camera, so you
  can come back to it.
- **Character Creator (non-anime)** (from the Character Creator): the
  second style, low-poly people of the early-2000s console kind
  (section 24).
- **Effects**: the effects library (section 13).
- **Game UI**: the game interface kit (section 22).
- **Sound effects**: find, hear and export sounds (section 24).
- **Fonts**: our own pixel fonts as game files (section 24).
- **Game pack**. Effects, Game UI, Sound effects, Fonts and the Game pack are the suite's own tools: they are in every creator's Start menu and open the same from each. The Poster maker is hidden (see section 14).

**Page 2: Save**

- **Save ...**: saves on this device and to the Asset Locker.
- **My saves**: what you saved on this device, with pictures.
- **Load from Asset Locker**.
- **Export** rows (which ones depends on the creator; see section 17).
- **Make portraits (every emotion)** (characters).
- **Make inventory icon** (weapons and items).
- **Make inventory icons (worn things)** (characters): an icon of each
  thing the character wears (hats, clothes, shoes, jewellery, bags,
  belts), to the Locker's Pictures. Each is seen from the angle that
  shows it best: clothes from the front, shoes from the side, and a few
  things from their own angle (a claw clip from behind, plain plastic
  rings turned to show their bands, the printed headband from above with
  its whole loop drawn).

**Page 3: View**

- **Look**: PS1, 360, 480, 720, 1080 or Clean (section 18).
- **Backdrop**: what stands behind the model (14 to pick from).
- **Camera**: the shot.
- **Lighting** (characters, cars, rooms and outdoor areas): the lighting
  look the design is shown in: None, every look, every shot set-up
  (section 23). Kept with the design and named in its .glb.
- **Blood** (characters): blood on the character: None, 20 small ones
  (shot in the chest, belly, shoulder, back, arm or leg, three shots,
  blood wiped on the shirt or the trousers, a hand print, slashed,
  stabbed, clawed, cut arm or cheek, split lip, coughed up,
  knuckles, knees, specks), 10 bigger ones (hands, face, head wound,
  bloody nose...) and four over the whole body. It goes on any body and
  any clothes. **Blood colour**: red, green, blue or yellow, wet or dried.
  **Blood fade**: how much of it is left. Kept with the design; its .glb
  wears it. Every character's .glb can be given any of them in a game,
  whatever is chosen here, and carries the prints of its own shoes.
- **Text size**: Normal, Large, Larger, Largest.
- **Moves and poses** (characters): jumps to the Moves category.

**Page 4: More**

- **Controls**: the help screen.
- **Settings** (section 18).
- **About**.

---

## 5. Character Creator

Makes people. Each part fits every body, from children to tall adults.

Categories, left to right: **Start, Body, Face, Hair, Clothes, Outfits,
Extras, Jewels, Prints, Gear, Moves.**

### Start: origins and cast

The **Origins** page is where you begin.

- **Name**: type the character's name.
- **My characters**: your saved characters (shown once you have one).
- **Origin**: start from a ready-made character: Juno, Kei, Bo, or one of
  nine random "Rookies". Then change anything.
- **Cast**: ready-made characters, each styled after a soda, a sweet or a
  big supermarket chain (Cola, Lima, Root, Ginger, Grape and many more; 80
  at the time of writing). Comet and Nova are on the Mini frame. The last
  six are **elders** with aged faces, grey or white hair and their own
  style: Butterscotch (gold-chain track-top grandad), Peppermint (white
  curls and a mint windbreaker), Seltzer (bucket hat, white beard, skater
  shorts), Toffee (a small great-gran in a gold sequin tracksuit), Malt
  (long coat, grey goatee) and Rosehip (silver locs, long red skirt). Play
  the Older people moves on them to see them stand and walk.
  Pick one, then change anything.
- **Randomise everything**.

### Body

- **Type**: the body type: **Small frame**, **Large frame** or **Mini
  frame** (a short body type), plus the skin rows. The Mini frame, and a
  body with Height and Legs both at their far end, are for background
  characters (children, goblins): not every move, garment, spell or vehicle
  works on them. A note by the sliders says so, and so does the exported
  file; nothing is locked.
- **Shape**: five proportions in percent: **Height, Head, Legs,
  Shoulders, Build**. Under "Part by part" are thirteen finer sliders, neck
  down to feet (-10 to +10; 0 is the body type's own). Three of them shape
  the build: **Bust** (the chest's front fuller or flatter), **Belly**
  (rounder and wider, or flatter) and **Muscle** (arms, chest, shoulders,
  neck, thighs and calves thicker or slighter). The clothes follow them. "Parts as measured" resets
  the fine sliders; "As measured" resets everything. While the cursor is on
  Height, a ruler stands beside the character (for example `1.56 m · 5'1"`).
  The camera does not move when you change Height, so you really see the
  character grow or shrink.
- **Skin**: **Skin tone**, **Fantasy skin** (pinks, mints, blues...), and
  **Blush** (or "From the skin").

### Face

Pages: **Faces, Eyes, Brows, Nose, Mouth, Beard, Marks, Shape, Mood.**

- **Faces**: a whole face in one go (Plain, Bright, Doll, Sharp, Soft,
  Stern, Sleepy, Wide-set, Small, Big grin, Long, Round, Fang kid, Bushy).
  Colours, marks and beard stay as they are. Under "Part by part" you can
  pick eyes and lips straight away.
- **Eyes**: eye shape, eye layout (two, one centred, or three), highlights,
  pupils, under-the-eye marks, iris colour. **Position**: up/down, spacing,
  rotate, size. A **Third eye** has its own shape, colour and pupil. Lashes:
  on/off, lash style and colour.
- **Brows**: style (also one brow over both eyes, or two meeting), colour
  (or the hair colour), thickness, and position.
- **Nose**: style, width, and position.
- **Mouth**: style, lips and lip colour, and position.
- **Beard**: style and beard colour.
- **Older heads**: three hair styles for them (Hair page): **Thinning on
  top** (bare crown, short hair round the sides, a few strands combed
  over), **Bun at the back** and **Short set curls**; and hair colours
  **Steel grey, Salt and pepper, Snow white** and **Blue rinse** (the brow
  colour list has them too; beards have Steel grey, Salt and pepper and
  White). Any character can wear them, at any age.
- **Age** (first row of Marks): No age, Middle-aged, Older, Old, Very old.
  Each step paints more years on the face in the same drawn style: lines
  from the nose round the mouth, crow's feet, a crease and bags under the
  eyes, forehead lines (a fringe hides them; thin or swept-back hair shows
  them), heavier upper lids, hollow cheeks, a softer jaw and age spots. It
  works on every body, skin tone, mood and talking mouth, under any beard,
  make-up or mark. Brow thickness and grey brow, beard and hair colours
  are their own options. Old saves have no age.
- **Marks**: freckles, blush and face paint (up to 6 marks at once: A puts
  one on or takes it off), with paint and accent colours. Face paint
  includes **white all over** and **dark eyes and hollow cheeks** (the
  paint colour sets the dark part).
- **Shape**: jaw, chin, ears showing, ear size.
- **Mood**: shows the face in any of 84 moods (joy, anger, crying,
  surprise, smug, wink, pout, sleepy and many more), with a **Strength**
  slider, **Talk (lip sync)**, **Blink**, and the lip-sync **mouth shapes**
  held still. *Moods only show in the preview; they are not saved with the
  character.* Every mood (in full and at 50%), each mood blinking and
  talking as the preview shows it, the blink and the lip-sync mouths
  still go into the exported `.glb`, with their timings, for a game to
  swap (section 17; **Faces in .glb** on the Save menu chooses how many). **Body pose** plays the mood's own body pose on the
  stage with the face (the same poses as the Moves page's Emotions
  groups); the cursor on a mood in the grid tries its pose too.

Many face rows explain themselves when a part is off ("No mouth: nothing to
place").

### Hair

- **Style**: every hairstyle, Bald first. The camera swings round so you see
  the back.
  Among them: a **Side braid** worn forward over one shoulder.
- More styles: hime cut, tomboy crop, mullet, pompadour, slicked back,
  pageboy, pixie and choppy bobs; high-top fade, sponge curls, cornrows with
  zigzag partings, goddess locs; mohawk, liberty spikes, undercut; twin
  drills, pigtails, a cat-ear mane and long wavy or spiky manes. Every one
  by name: `catalogue/characters.md`.
- **Colour**: a hair **Colourway** (colour, shine and roots together), or
  "Mix your own" with **Hue, Colour, Light**. Then the shine colour
  (or None) and **roots** (or No roots).

### Clothes

Pages: **Top, Jacket, Bottoms, Shoes, Socks.**

- Each page picks the piece, then its **Colourway** and colours.
- Colours set here change only that piece: the shorts' colour no longer
  changes the shoes.
- **Finish**: how the cloth is drawn: Painted (flat), Photo (a photo
  texture), or Redraw. A jacket has its own Finish row on the Jacket
  page (the top's stays on the Top page); worn as the top itself, it
  takes the Top page's. The finish is in the exported files, the equip
  set's zipped jacket included.
- **Reset colours** and **Use these on the whole outfit** copy or clear
  colours.
- **Jacket**: a jacket goes over the top, which stays on underneath.
  - **Worn open** shows the top in the gap; zipped up hides it.
  - Some tops are too bulky to show under an open jacket; a note says so.
  - A top with a hood (the hoodies, the cropped hoodie, the windbreaker)
    under a jacket, open or zipped, wears its hood over the jacket's
    collar, in the top's own colours. (A jacket's own hood is left off
    then; the clear plastic jacket keeps the hood under its plastic.)
  - The **clear plastic jacket** has its own **Plastic** tint and a
    **Ready-made** pairing of tint and trims. The top shows through it.
  - **Waistcoats** go over a top and keep its sleeves: one with **stars**,
    a **diamond knit vest**, and one with a **short cape over the
    shoulders**.
- Some pieces to know about (each fits every body, adults and children):
  - **Knee-length coat**: a coat to just above the knee, with lapels; worn
    open over a top, or buttoned as the top itself.
  - **Flowy skirt**: a loose skirt with little flowers, to just above the
    knee.
  - **Sequin track jacket** and **Sequin track pants**: a sparkly
    tracksuit.
  - **Tied flannel**: a flannel shirt worn open and knotted at the waist
    over a white top, sleeves rolled.
  - **Short-sleeved button shirts** (plain, or with a pen in the pocket).
  - **Leather trousers**: slim, shiny leather; the trim colour is the
    stitching.
  - **Lace V-neck top**: puff sleeves, lace along the V and the cuffs.
  - **Floral skater skirt**: a short flared skirt packed with small
    flowers.
  - **Low heels** (Shoes): glossy shoes with a block heel. Under wide or
    long trousers they sit a little taller so the hem rests on them.
  - **Crew socks** (Socks): to mid calf, over bare legs or leggings, on
    every body, the shortest and stoutest too; hidden under trousers, in
    boots as tall as they are, and on bare feet (but the tallest body's).
  - **Opaque tights** (Socks): colour the whole leg; hidden under long
    trousers.
  - Jerseys and other print tops: a print of only 1 to 3 digits (for
    example "00") is drawn as a big jersey number.
- **Underclothes** (normal options on the Top, Bottoms and Shoes pages,
  for a beach, a bath or a character just out of bed):
  - Top: **Underclothes: bra**, **Underclothes: vest** (a plain
    sleeveless undershirt) or **Underclothes: bare chest** (braless).
  - Bottoms: **Underclothes: underwear** (briefs) or **Underclothes:
    boxer shorts**.
  - Shoes: **Barefoot**.
  - Every one of them is offered on every body and size, in any mix. The
    bare skin is painted exactly like a crop top's bare midriff, so it
    all matches.
    Each has a few colourways; they have no Finish row (the finish would
    not show).
- **Armour** is ordinary clothing in the pages above (no armour page of
  its own). Every piece fits every body and size, in steel, dark worn
  steel, gold, bronze, blued steel, red enamel or verdigris (the leather
  ones in leathers), and can be recoloured like any other piece.
  - **Jacket** page: **Breastplate**, **Breastplate with pauldrons** and
    **Leather cuirass** (with pauldrons) go over the top like a jacket.
    The top's sleeves are the arms and it shows wherever the armour
    leaves it open (at the neck). Armour is always closed: there is no
    Worn open switch for it. A hood stays over it.
  - **Top** page: the same three can be worn as the top itself, over bare
    skin. **Half plate** (one shoulder, a pauldron on the right, cut
    diagonally under the left arm) is a top only.
  - **Bottoms** page: **Tassets** (big curved plates over each hip,
    three deep, and a pointed plate in front), **Tassets with mail**
    (a heart of mail between the hip plates) and **Leather tassets with
    mail**, on a quilted skirt over arming hose. The hose colour is the
    trim colour.
  - **Socks** page: **Greaves**: plate from the knee to the ankle with a
    domed knee cop, strapped at the calf. They go over bare legs, hose
    and snug trousers; under wide trousers there is no room, so they are
    left off (as socks are). In an equip set the trouser or hose shin
    under them is tucked in.
  - **Wrists** (Jewels): **Vambraces** (wrist to near the elbow) and
    **Short vambraces** (a wrist cuff), on both arms, over sleeves or
    skin. Like all wrist pieces they can be made clear.
  - **Hats**: the **Sallet**: a round steel helmet with a ridge, its
    tail sweeping down over the nape; open in front so the face shows.
    Hair is tucked in under it.
  - **Glass**: the breastplate, the breastplate with pauldrons, the half
    plate, the plates of both steel tassets and the sallet can be made of
    glass, in any glass tint (clear, smoke, cobalt, emerald, ruby,
    amber), with a **Made of** row: Jacket page (the breastplates over
    a top), Top page (the breastplates and the half plate worn as the
    top itself), Bottoms page (the tassets) and Hats (the sallet). What
    is under the glass stays whole and shows through in the glass's
    tint: the top and arms under a glass breastplate (or the bare chest
    under a glass top), the skirt and hose behind glass tassets, the
    hair under a glass sallet. A glass breastplate or half plate has its
    own rims and belt (colourways: steel, gold, bronze or silver rims,
    with a belt), and is never worn open. The **Glass half plate** is
    also on the Jacket page's list: in glass it goes over any top. Worn
    as the top, glass shows
    only with no jacket over it. Leather pieces and the tassets' mail
    and cloth stay as they are. "Its own" under Made of turns the piece
    back into metal.
- **Hanging clothes** (a skirt, tassets, a long tee's tail) hang like cloth in every move, on every body and
  size: they fall from the hips, lie over a raised knee and hang from it,
  drape over both knees in a wide squat, slip back down a leg kicked
  straight out (the inside of a lifted skirt shows as its own colour,
  darker, never a black hole), tent over a thigh kicked high while
  staying down round the leg stood on, slide off the thighs
  instead of standing out, are sat on when sitting, and spread on the
  floor (or a car's cabin floor) when kneeling, bowing or lying (kneeling,
  a skirt's sides come down onto the legs and floor instead of standing
  out, as far as they can without going into a leg). Kneeling sits
  on the heels, with a skirt tucked under. The Long coat ends at the hips
  like the other jackets, so it never reaches the legs. Hanging clothes
  keep clear of the legs and shoes (only where a thigh folds down onto
  its calf is cloth caught between them) and do not stretch like rubber.
  Hips, knees, ankles, shoulders and elbows bend round and keep their
  thickness instead of pinching flat, in every outfit and every move. Nothing to set: it is worked out from the pose, the same every
  time.
- **Cloth markers**: long clothes don't suit every move (a deep squat,
  a wall climb or lying down in a long skirt).
  Nothing is refused; the exported .glb says, move by move, where a leg
  shows through the cloth and by how much: green (not listed), yellow
  (something small), red (a leg clearly shows), so a game can pick
  another move for that outfit or use it anyway (EXPORTS.md, Cloth
  markers). The non-anime people's skirts and dresses say it too.
- **Long skirt and long coat labels, and the moves a garment is not for**:
  pick a long skirt and the words LONG SKIRT stand under it, with every move
  it is not compatible with by name. Put it only on a character that never
  does those moves. Other clothes that don't suit some moves say so in the
  same place: a satchel when lying down, a tall hat with a hand on the
  head, a big puffer when swimming. "Clips a little" means something small.
  Glasses pushed up on the head say so too when the hat is in their way (the
  three-cornered one, the huge sun hat, the top hat with goggles).
  Nothing is refused, and the exported .glb says the same (EXPORTS.md, Fit
  markers: Clothes). Any long skirt or long coat made later has to have the
  label too. Both the non-anime and the anime characters have it.
- **Shoe markers**: every shoe can be worn on every body, but the
  thickest legs over the smallest feet can be wider than a shoe's collar
  (the high-tops, for one). A shoe's collar bends with the leg in it, so a
  leg that goes into a shoe standing stays in it moving. Nothing is
  refused; the exported .glb says so, standing and in a walk, a run and
  a kneel, with how many millimetres: yellow (a little, or
  hidden under a hem), red (it clearly shows). No marker: the shoes take
  the legs. To clear it, make the legs thinner or the feet bigger, or
  pick a wide shoe such as the puffy skate shoes (EXPORTS.md, Shoe
  markers). Socks and greaves bend with the ankle and stay in the shoe
  wherever the leg does, in every move; greaves end at the shoe's rim. On the
  shortest, fattest legs greaves can still go through the shoes, and get
  the same marker.
- **In the exported .glb** the same cloth is in every clip: each long
  garment has hidden cloth bones (`cloth_<panel>_<chain>_<k>`, under the
  hips) and each hip, knee, ankle, shoulder and elbow has bend helpers
  (`bend_...`), keyed every
  frame, so any game engine's plain skinning shows exactly what the stage
  shows. The file also lists the cloth's chains, lengths and the legs'
  and feet's shapes (extras `cloth`), so a game can run its own live
  cloth on the same bones if it wants. Details: EXPORTS.md, Cloth bones
  and leg bends.

### Outfits

- **Looks** and **Street JP**: a whole outfit in one go (top, bottoms,
  shoes and colours).
- **Wizards**: ten whole outfits for people who do magic, no two alike:
  four pupils, a rival, three teachers, a shopkeeper and a headteacher,
  with their hats, glasses, gloves, badges, capes and bottles. Each fits
  every body; change any piece or colour afterwards.

### Extras

- **Hats**, **Glasses**, **Masks**. Glasses and masks share the face, so
  only one at a time.
- Glasses lenses can be **see-through**: clear plastic or glass, in a tint.
  Everything see-through (lenses, jewellery, a glass hat, glass tassets,
  the clear plastic jacket) exports in its tint, over the picture the
  Creator shows through it, with the numbers of how it is drawn (how much
  it tints, its milky cover, rims and glints) in the `.glb`, so a game
  can draw it the same way (EXPORTS.md, "See-through parts").
- Among the pieces: **thick rectangle glasses** (Glasses) and a
  **headscarf band tied in a bow** (Hats).
- More hats: a **traffic cone hat** on a square felt base, a **burger
  hat**, a **striped stovepipe**, a **captain's cap**, a **mushroom cap**,
  a **frog bucket hat** (eyes on top, stitched smile), a **denim sun hat**
  (wide floppy brim), a **brain visor** (the wobbling brain on a sun
  visor), a **tall bowler** (striped band with studs) and a **slouchy
  leather hat**. Each fits every body and goes over any hair.
  Every hat is closed inside, down to the hair, so no background shows
  under it from behind or below, in the exported file too.
- A **wizard's hat** (Hats): tall and pointed, in midnight with gold
  stars, plum with silver stars or moss with cream stars.
- More hats for people who do magic: a **crumpled wizard's hat** (folds,
  sewn-on patches), a **stargazer's floppy cap** (a star swings on its
  end) and a **scholar's square cap** (a swinging tassel).
- Glasses to go with them (Glasses): **half-moon glasses** worn low,
  **star glasses**, a **monocle on a chain** and **potion goggles** with a
  different lens for each eye.
- Hats for fun and costume: a **king's crown**, a **queen's tiara**, a
  **dunce cone**, a **hatter's hat**, a **conical straw hat**, a **cooking
  pot**, a **UFO**, a **squid**, **alien antennae**, **devil's horns** and
  **ram's horns**; and to wear every day a **durag**, a **scrunchie** and
  **bobby pins**.
- Each piece has colour rows. "Made of" can switch a part to a clear
  material.

### Jewels

Pages: **Neck, Own chains, Ears, Wrists, Rings, Bags, Belts, Hair.**

- **Neck**: ready-made necklace sets, and a **skinny striped tie** (a
  button shirt buttons up under it).
- **Long scarves** (Neck): stars, checks or zigzags; one end hangs in
  front and one down the back.
- **Badges** (Neck): a ribbon **rosette**, three **pin badges** and a
  **star medal**, on the chest over whatever is worn.
- **Gloves** (Rings, in place of rings): **star cuff gloves**, striped
  **fingerless gloves** and **potion gauntlets**.
- **Short capes** (Bags, in place of a bag): a **star**, a **potion
  flask** or a **patchwork**, clasped at the neck and down to the hips.
- A **potion belt** (Belts): six bottles; pick one potion's colour and
  the others follow it. A **satchel of books** (Bags) hangs behind the
  right hip.
- **Own chains**: build up to 5 layered necklaces of your own, link by
  link: **Chain, Length, Thickness, Metal, Pendant**, and their colours.
  "Take this one off" removes one.
- **Ears**: earrings. Long hair can cover the ears.
- **Wrists, Rings, Bags, Belts** (belts and straps).
- Among them: a Cuban chain, kanji pendants, a pacifier necklace and a
  tattoo choker (Neck); huggie hoops and critter studs (Ears); a jelly
  digital watch and a friendship bracelet (Wrists); signet, smiley and
  eyeball rings (Rings); mini backpacks in suede and patent (Bags).
- **Hair**: hair jewels (cuffs, rings, beads, cowrie shells), each in its own
  colours. Offered on locs, box braids and twists; on other hair (cornrows
  too: their ends are too short) the page says which hair to pick.

### Prints

Pages: **Chest, Words, Back, Sleeve, All over, Treatment.** Prints go on
the top.

- **Chest**: a chest print picture, a word, or **Paint your own**.
- The prints run from tigers, raccoons, a parrot and an iguana skeleton to
  title screens, sticker bombs, stencils and collages; every one by name:
  `catalogue/characters.md`.
- **Words**: a team word across the chest (COMETS, ROOKIES, NIGHT SHIFT...)
  or your own word.
- **Back**: a back print, or **Name and number** (you type both). Paint your
  own works here too.
- **Sleeve**: a print running down both sleeves.
- **All over**: a pattern over the whole top, sleeves too.
- **Treatment**: what was done to the tee (distressed, tie-dye in the Accent
  colour...).
- If a jacket covers the print, the page says so and offers **Open the
  jacket** or **Take the jacket off**.

### Gear

One page: **Weapons**. What the character carries in the preview:

- **Right hand**: a sword, a gun or a vape wand.
- **Left arm**: a shield, **or** **Left hand**: a second sword (never both).
- Each has a colours row for the built-in designs.
- Pick from the built-ins, your Weapon Creator saves, or **From the Asset
  Locker…**.

The gear is saved with the character. The preview plays a battle stance with
the gear. Moves change to suit what is held (one sword, two swords, sword
and shield, or a vape wand). With a vape wand the spells are drawn on it:
the wand's own mouthpiece goes to the lips, whatever its size. The arm
takes it there the way a person does: the elbow low in front of the chest
and a little out, the fore arm rising to the chin, the wrist nearly
straight, the fist below the mouth, the arm and the wand kept out of the
body and the face on every body size; the hand comes up to the lips and
away again along the wand's own length. A big wand leans out of the hand,
clear of the sleeve, a very long one is held further up its body, and in
every move the wrist and the arm give it the room it needs. In the battle
stance the arm keeps its pose (a big wand is held further out), and the
wrist stands the wand up, clear of the neck and the sleeve, turning
slowly before the arm goes up and after it is down. An exported
character with a wand stands with that arm out just far enough for the
wand to hang clear of the hip and the leg, before any move is played. For
the summon the wand comes down after the draw and the cloud is blown straight
up from the lips. Two more summons: **ground fog** (she bends over and
blows the cloud down; it rolls out over the ground as a low fog and the
monster rises out of it) and **ring portal** (she blows one big smoke ring
that flies out, grows and stands up as a portal; the monster walks out of
it). The **Vape puffs** are seven ways to take a draw, each its own pose
(leaning back, a low wide stance, nodding to a beat, a hand on
the hip, rocking side to side, turning aside to blow, blowing at the sky).
The lips are measured on each character's own face, and the smoke in
exported moves starts at that same point.

### Moves and poses

The **Moves** category has two pages. *Neither is saved with the
character: they only change how it is shown.*

- **Moves**: a row per group. Left and right play the next move at once; A
  opens the group as a list. Groups: Standing, Actions, the Everyday groups
  (bar and rest, work, shops, with
  things, carrying a stack), Japanese manners, Older people (a stooped
  stand and a slow, short-stepped walk: any character can play them),
  Short dances (eighteen little loops), Celebration jumps (twelve, from
  small happy hops to a front flip), Kicks (eleven, from a quick snap to a
  flying kick and one from a handstand), Boxing (seven: bouncing, jabs, a
  hook, a duck, knees, covering up), Gestures (fourteen: thumbs up, a
  salute, come here, watching you...; the hands take the right shape by
  themselves), Swagger (nine for showing off: high steps, tugging the
  collar, whipping off the shades, a fist out ahead, a deadpan hop...),
  Drama (sixteen: hiding the face, a villain's laugh, screaming at the
  sky, the middle finger, a cartwheel, a leap into the splits, biting the
  nails, shouting at a phone...), Party and stage (seven: stomping,
  cheering, sharp arms, singing with the mic held out to the crowd...),
  Falls (sixteen ways to go down, off balance, sky diving),
  Turning on the way (walking and running round a curve to the left or the
  right, and turning back in a walk or a run),
  Slopes and stairs (twenty: walking and running up and down a steep ramp, a
  gentle one, stairs and shallow steps, and standing on a slope facing up,
  down or across it; on the flat the usual walk and run play),
  Ways of walking (thirteen for different people: a slow stroll, in a fine
  mood, tough, stooped and tired, elegant, a catwalk strut, hands in the
  pockets, talking with the hands, a helmet hanging from one hand, arms out
  like an aeroplane, hand in hand with someone on the left or the right,
  and running all over the place),
  Goofy walks (eight ways to walk: long and loose, head back, big
  lunges, too cool, high knees and punches, bouncy, flinging the arms, and a slow one with
  a thumb in the pocket),
  Running with something going on (a run with a full bag held up in each
  hand, being shot on the run: a hand to the chest, staggering on, and skipping
  along),
  Crawling and scooting (nine: feeling the way, quick, on the elbows,
  dragging along, prowling, laughing, at a crowd, hurt, and walking on the
  knees),
  the JRPG battle
  groups (idle, attack and magic, enter and flee, damage, knocked back, guard
  and dodge, summon, confused, status, victory), JRPG down, JRPG limit
  breaks, Vape puffs (with a vape wand), Paintbrush (with a paintbrush), Gun (with a gun),
  Energy, JRPG world, the JRPG field
  groups (turn; step, strafe and push;
  jump back and fall; sit and get up; items; ladder and ledge; door and hand
  over), Climbing and ledges, Platformer (twenty-five for a 3D platformer:
  a double jump with a flip, a plain second hop, a long jump, sliding down
  a wall and kicking off it, a quick turn while running, wobbling on an
  edge, crouch walk, crawl, swimming on and under the water and climbing
  out, a quick pull-up onto a ledge, a hard landing, hanging from a glider, a ground pound), Grooves and Hip hop steps, the
  Emotions groups and Model poses (both below).
  With gear held, moves that don't suit it are marked with a hand icon: the
  gear is put away while they play. The exported .glb says the same in
  each clip (`gear: held` or `stowed`), so a game or Clip Studio hides
  the gear for exactly those moves.
  A game can also keep it out: `gearCan` in each clip says where the gear
  could stay in the hands (standing, walking, running, falling and more).
- **Which moves fit which body**: every move plays on every character,
  but some bodies can't do some moves cleanly (a short, wide body's arms
  don't get round its head; a padded vest or a long coat is thicker than
  the arms' room; long hair lies through a raised shoulder). Nothing is
  locked: the exported .glb marks each move for that character,
  **green** (as clean as on the base bodies), **yellow** (something goes
  a little into the body, 25 to 60 mm deeper than on the base bodies) or
  **red** (clearly into it), with what goes into what, how far and when
  (EXPORTS.md, Fit markers: Moves). A game reads the marks and picks.
  The turns on the spot end with both feet square, the big jumps push
  off and land on their toes on the floor, and lying down, sleeping,
  knocked out and the grief kneel rest on the floor on every body,
  however thick it is. The stomp dance's (and its arm mix's) lifted foot
  passes beside the standing leg.
  The dances and push-ups stand on the character's own shoes, big or
  small. A pose
  with a hand behind the head puts it at the side of the head on a body
  whose arms are too short to reach round.
- **Climbing and ledges**: grab a ledge from a jump, hang from it (loop),
  shimmy left or right along it (loops: the character really moves
  sideways), let go and drop, climb a rope (loop) and climb a wall or vines
  (loop). The hands grip the edge, the rope or the wall's holds on every
  body and size; the feet push on the wall or pinch the rope. On the rope
  the character hangs off long arms with the knees up, stands up on the
  rope, then reaches up one hand after the other. All of them go
  in the exported .glb with where the ledge, rope or wall is for that
  character (EXPORTS.md, Climbing). Long skirts lie over a
  knee raised high (rope, wall) and hang from it (see Hanging clothes, under
  Clothes).
- **Everyday**: what the people of a town do, each at its furniture or
  with a thing in the hand. *Bar and rest*: get onto a bar stool at a
  counter, sit there with the fore arms on it (loop), drink from a glass
  standing by the right hand, get off; drop onto a sofa worn out and
  slump there (loop); lounge in an armchair, playing with the hair (loop);
  get into bed, sleep on the back (loop), get out.
  *Work* (all loops, a tool in the hand): pull a wrench round at a bench,
  repair something low down on one knee, work on the back under a
  vehicle, weld at a bench behind a hand mask, sweep the floor with a
  broom, hammer at a bench. *Shops*: stand behind a counter with the
  hands on it (loop), wave a customer over, hand something across the
  counter, wipe a glass with a cloth (loop), cook at a stove with a pan
  and a spoon (loop). *With things*: talk on a hand radio (loop); pick up
  the handset of a corded phone on a low stand, talk on it (loop), listen
  (loop: still, with small nods) and hang up, each in the right or the
  left hand, the handset at the character's own ear whatever the hair or
  hat; read a
  map held in both hands (loop), type standing at a console (loop), look
  through binoculars (loop), carry a box (stand with it, walk with it,
  put it down, pick it up), pet an animal at knee height, throw with a
  pull first, pull the pin and throw a grenade, put a mine down and arm
  it (the things themselves: Items, Grenades & mines).
  *Carrying a stack*: struggle along under two old computer monitors
  stacked in both arms (loop: leaning back, small quick steps, looking
  round one side and the other), stand with them (loop), a near miss (they
  sway, a hand flies up and catches the top one), knocked over backwards
  (the monitors fly out of the arms and land on the floor), get up again;
  and Run into someone, for the one who hit him: thrown back, down and
  quickly up. The stage draws the monitors; the exported character has a
  place for each and the monitor comes as its own file beside it, with the
  moment they leave the arms, so a game can drop them as objects.
  (EXPORTS.md, Carrying a stack.) Very small bodies' arms are too short to
  hold it clear of the chest: their file says so.
  *Standing about* (all loops, for people waiting in a street): stand
  easy with the weight going from one leg to the other, arms crossed,
  hands on the hips, hands behind the back, hands in front, setting the glasses straight, check a wristwatch, tap a
  foot with a hand on the hip, rock on the heels with the hands in
  front, scratch the head, stretch with the arms over the head. The
  hands lie on the character's own hips, chest and back, whatever its
  build. (Look around and Lean on a wall are in JRPG world.)
  *Talking* (all loops, cut anywhere, for two people facing each other):
  talk calmly, talk excitedly, argue, explain with the hands, whisper
  behind a hand, listen and nod, listen doubtfully with a hand at the
  chin, laugh along. Two people at the exported talking distance never
  touch, whatever they are doing.
  *Scene beats* (short, from standing and back): point the way, beckon
  (the hand out palm up, drawn in beside the face twice),
  step back in surprise, look up at something huge, look down over an
  edge, kneel down to a child (then talk on one knee as a loop, and get
  up), a hand to the heart, keep a lookout with a hand over the eyes
  (loop), shiver with cold (loop), wipe the brow in the heat (loop),
  cough. (Wave, Shake head, Shrug, Turn around and Walk are already in
  the other groups.)
  *Asleep*: a nap on a sofa with the hat (or just the chin) down and a
  look out from under it, nodding off on a seat with the arms crossed,
  in bed turning the head over, snoring with an arm thrown up, and
  tipping over on a sofa to sleep curled up (the hands hold a blanket's
  edge: a game puts its own there). The eyes stay shut while they sleep,
  here and in the export.
  *Sitting and talking*: sit down on a bench (starts standing with the
  bench behind, like the stool and the sofa), sit there (loop), talk and
  listen on the bench (loops, turned to someone beside), laugh out loud
  (loop, slapping the thigh), talk and listen
  at a table (loops, the fore arms on it: the table is drawn in close, and
  the exported file says where it stands while sitting down), get up. Every seated loop has
  the same hips and feet, so they cross-fade into one another.
  *In a hatch* (a tank's turret, a boat, a roof): climb down into it from
  the deck behind, stand in it waist-deep with the hands on its rim
  looking about (loop), climb out again. The opening is sized to this
  character, and the figure starts and ends up on the deck: on the stage
  that is as high over the floor as the rim.
  Apart from the stack the stage shows the character alone (no furniture,
  empty hands); the
  exported .glb says for each clip where the stool, counter, sofa or bed
  stands for this character, what the hand holds and when it is taken and
  put down, where the work is done and when a hammer lands or a weld
  sparks, so a game puts its own furniture, glass and tools there (EXPORTS.md,
  Everyday moves). Every body and size sits right on the seat and lies
  right on the bed: the hips are fitted to it and the feet stay planted.
  In a move with one hand at work (pointing, petting, a vape puff) the other
  arm is kept out of this character's body and clothes.
  A big head on short arms (Mini, the shortest sliders) can be out of reach
  of its own hands: shading the eyes, wiping the brow, scratching the head
  and binoculars stop short there. Nothing is locked out; the exported clip
  says so for that character (`everyday.fit`: `handReachesFace` and how far
  short), so a game can pick another beat.
  Working under a vehicle is marked the same way (`headFitsUnder`) when a
  big head or a tall hat goes through the vehicle's underside.
- **Japanese manners**: bows from the hips with a straight back and the
  eyes down, a pause at the bottom: eshaku (15°, a greeting), keirei
  (30°, the usual bow) and saikeirei (45°, deepest, held longer), each with
  the hands at the sides or folded in front; the kneeling bow
  (the hands go down flat on the floor before the knees); dogeza (from
  kneeling, the hands flat and the forehead to the floor, held); the shrine
  bow (two deep bows, two claps, the hands held together, one more bow);
  prayer hands (gassho, held); a small nod; and listening nods (aizuchi,
  looping). The kneeling ones start and end as Kneel does: up on the
  knees, the shins on the floor behind and the toes back, the body
  upright over the knees and off the heels, the hands resting on the
  thighs. In dogeza the hands lie flat
  in a little triangle under the forehead, which comes down onto them;
  on a body whose arms cannot reach under its forehead (a big head on
  short arms: Mini, the shortest sliders; measured on the body itself)
  dogeza is a shallower bow: the hands flat on the floor before the
  knees, the head bowed low and clear of the floor. The export carries
  the same. They fit every build and size: short arms bow a
  little deeper to reach the floor, and a big head or hat is kept off it.
  Trousers bend round the knee, and a long skirt
  and tassets drape over the legs and lie on the floor when kneeling, on
  the stage and in the exported `.glb` alike (see Hanging clothes, under
  Clothes).
- **Energy attacks** (their own group, **Energy**, each labelled
  "Energy: …"): nine bare-hand moves for throwing balls of energy and
  firing beams. With both hands, four moves made to be played in a row:
  *charge* (the knees sink, the body turns away and both hands cup a
  growing ball at the hip), *fire with both hands* (both palms thrust at
  the enemy), *hold the beam* (braced in the thrust, looping while a
  beam runs) and *recoil* (the beam cuts out: kicked back, then to the
  stance). Five more are each whole in one move: *quick blast* (a small
  blast off the right palm), *beam off one hand* (the right palm, the
  left fist back), *beam off the finger tips* (a thin beam from the
  right hand), *out of the chest* (gathered in a crouch) and *out of the
  mouth* (a breath drawn in, then out). The hands are put where they
  belong on every body and size, and go from the hip to the thrust round
  the front of the body, clear of the face and the thighs. The body winds
  towards the ball at its right hip. A small figure whose short arms do
  not get there holds the ball further round to the front of its body,
  and thick sleeves lie side by side in the thrust. The stage shows the
  body's move only; the glowing effects themselves are separate files a game plays with
  it: the gathering glow, a ball, a flaming ball, three beams (thin,
  medium, the big wave) and three bursts for where it lands, in seven
  colourways (azure, gold, ember, crimson, violet, jade, rose) or any
  three colours of a game's own. Those files are written by the
  Effects screen's **Export all** (into `Effects/energy`) and go into
  every game pack that holds a character (in `energy/`). Any attack can
  be fired with any of the moves. All nine go into every exported `.glb`, each saying where its
  attack starts at every moment, when to start the glow and let the
  attack go, and whether it fits this character (with a sword or
  anything else in the hands, the hand moves are marked, not removed;
  the chest and the mouth still fit). EXPORTS.md, "Energy attacks".
- **Paintbrush** (its own group; offered with a paintbrush in the right
  hand, the moves for its size): with a hand brush or a sword-length
  brush, held in one hand: *stroke across a wall* (right to left at eye
  level, the head's flat to the wall), *stroke down a wall*, *three
  dabs* and *flick, paint thrown* (the brush drawn back over the
  shoulder and whipped forward). With a staff brush, held in two hands:
  *stroke across a wall* (the staff held like a spear), *two thrusts*
  (a dab each), *swing* (drawn up across the body, then cut down across
  the front: a long stroke in the air, and a blow) and *slam* (its head
  brought down on the ground ahead: a splatter there, and a blow). Each
  plays once, from the battle stance and back. The brush's tip runs
  straight along the wall on every body and size, with every brush. The
  exported `.glb` carries the moves for the brush the character holds,
  each saying what it paints, when, and where the tip is (EXPORTS.md,
  "Paintbrush moves"). The portrait poses do not include them.
- **Walking stick** (with a walking stick held): *lean on a stick* and
  *walk with a stick*, slow and stooped. The stick is cut to the
  character's height and its foot stays put on the floor while they step
  past it, on every body. Make one in the Weapon Creator (type **Walking
  sticks**): six ready-made ones (Crook, Bamboo, Duck, Candy, Clear,
  Four-foot), each in four colourways, or mix your own from five handles,
  five shafts (length and thickness too), five feet (rubber, metal cap,
  spike, four feet, tennis ball) and a charm (wrist strap, bell, tassel),
  every part in any material, clear plastic included. The exported `.glb`
  carries both moves for the stick the character holds (EXPORTS.md,
  "Walking stick").
- **Emotions** (happy; surprise and wonder; thinking and doubt; tired;
  shy; sad; fear and pain; disgust and anger; will; mischief; deadpan): a
  body pose for every one of the 84 moods, a starting point for a game's
  animations. Each is held with a gentle idle loop (breathing, the weight
  shifting, a shiver where it fits) and puts its mood's face on: joy's
  arms up, contempt's folded arms and chin up, curiosity's lean with a
  hand at the chin, grief on the knees with the face in the hands,
  sulking squatted, and so on, each with a shape of its own. Sadness,
  anger, thinking and cheer are the older Sad, Angry fists, Think and
  Cheer moves; joy, confusion, shyness, grief, startled and tease also
  have a one-off move that acts them out (Joy hop, Shrug, Shy twist, Sad
  kneel, Startled, Taunt), which puts the face on too. Hands laid on
  the figure (on the cheeks, over the mouth, at the temples, on the
  heart, on a hip, on the knees) are put there on every body and size;
  on a round body with short arms (the Mini frame's puffer vest, the
  shortest sliders) folded and clasped hands and crossed arms stay in
  front of it, coming apart towards their own sides as far as the arms
  need. Kneeling and squatting keep to the floor. Every one goes into
  the exported `.glb` naming its mood and the mood's face textures
  (EXPORTS.md, Emotions).
- **Model poses**: poses to show a character in, and to check a new
  body or outfit on. Each is held with a little life in it (breathing, a
  small shift of the weight) and loops: hands on hips turned away and
  looking back; hands on hips with a hip out and the legs crossed; the
  lookout (side on, a knee raised, a hand shading the eyes); sitting on
  the floor leaning back on the hands with a leg kicked up; a shoulder
  on a wall with the ankles crossed and a hand to the forehead; ten
  standing fashion poses (looking back over the shoulder, a hand in the
  hair, hands behind the head, a hand on the hip looking aside, leaning
  forward with a hand on the thigh, hands together in front, holding the
  other elbow, a foot forward, hands on the belt, side on with the arms
  folded); a foot kicked up behind with a smile; the power stance; a fore
  arm on the head with a thumb in the pocket. The one-sided ones also
  come mirrored. The hands are put on each character's own hips, head,
  thigh, belt, pocket or elbow, and on the floor when sitting, so they
  fit every body and size; an arm laid on nothing hangs, on the shortest
  and widest body too. The wall of the leaning pose is not drawn
  here; the exported `.glb` says which side leans and where the wall
  stands (EXPORTS.md, Model poses). All of them are also on the Pose
  page. The poses as made go into every exported `.glb`; the mirrored
  ones go in with "all moves", and the file names each pose's mirrored
  twin so a game can ask for it.
- **Pose**: the pose used for the saved picture and the exported `.png`
  ("As on stage", or a list of portrait poses, the model poses among
  them).
  The list of poses is also written in the exported `.glb`
  (`clipSet.poses`: each pose's move and the second it is stopped at), so
  a game can strike the same poses.

All the game moves go into the exported `.glb` (section 17).

### Painting your own print

"Paint your own" (chest or back print, and a skateboard's deck) opens the
**Paint** page: a template the real size of the texture, with the model
beside it changing as you paint.

- Tools: **Paint, Move, Eyedropper, Mirror left and right, Fill the whole
  page, Wipe the page**, brush **Size** (Smaller / Bigger), two colours with
  **Swap**, a **Palette**.
- **Load art from the Locker** and **Save a copy to the Locker** (Asset
  Locker: Sprites).
- Undo and redo. Leaving asks: Use it, Leave without it, or Keep painting.
- Works with fingers, a mouse or a controller.

---

## 6. Weapon Creator

Makes weapons from parts. Any blade fits any guard, grip and pommel.

**Type** (first category): **Blades, Shields, Wands** (vape wands),
**Brushes** (paintbrushes), **Walking sticks** or **Guns**.
Picking a type starts from its first ready-made design. Ready-made ones are
in **Load sword or shield** (Start menu, page 1).

Every part of a weapon can have colours of its own at once, all of them
different if you like.

Then one category per part:

- **Sword:** Blade, Guard, Grip, Pommel. Longer grips take two hands.
  - **Race flag** (a ready-made blade design, also a Blade part called
    **Chequered flag**): a chequered cloth on a thin pole about as long
    as a grown-up is tall, held in one hand by the pole's foot. Six
    colourways, black and white first (Chequered, Papaya, Bubble tea,
    Lime soda, Heatwave, Midnight). Its Blade options: **Length** (the
    pole and cloth), **Width** (the cloth out from the pole), **Checks**
    (3 to 8 down the pole) and **Fly** (0 hanging limp down the pole, 1
    flying out flat). Every character carries it from the Gear page like
    a sword; it is saved with the character and exported like other
    gear. Review sheets: `flutter test tool/flag_sheet_test.dart
    --dart-define=OUT=<dir>`.
- Ready-made swords to know about: short sword, long sword, katana, kopis,
  kampilan, knuckle cleaver, twin-fang sabre, basket blade, hook blade and a
  **giant fork**. Shields: kite, heater, buckler, tourney, mosaic round and
  pavise. Every design and part by name: `catalogue/weapons.md`.
- **Shield:** Shape, Face, Rim, Boss, Extras (any number of extras at once).
  Tall shapes hang point down on the arm.
- **Vape wand:** Body (the battery), Cartridge, Mouthpiece, Buttons, Port,
  Screen, Details.
  - There is no ray gun wand any more: it is a desk toy in the Item
    Creator (section 10), for show only. A character or wand saved with
    one still loads: a character saved holding the ray gun comes back
    with an empty hand, and a wand saved with the ray gun body comes back
    with its own design's body.
  - Bodies include four throwaways from the shop shelves: **Rounded pill
    all-in-one** (a flattened capsule with a metal cap and an oil window),
    **Tall square all-in-one** (a battery under a clear oil tank, the
    mouthpiece rising out of it), **Slim flat throwaway** (a thin stick
    with a little oil window) and **Pod system** (a pod of the
    cartridge's glass slid down between two ears on the battery). These
    hold their own oil: the Cartridge's **Glass** and **Fill** set the
    window's or pod's colour and level, and extra **Slots** add nothing to
    the model (a game still reads them). They are held by the bottom end,
    the body and mouthpiece rising out of the fist.
  - Short, wide bodies (the box mods, the twin-slot box, the dome, the
    pebble, the cup, the guitar, the flip-top) are held by the lower end
    too, so the body shows above the fist and is not hidden in it. The
    sideways box stands on its end in the fist, so its mouthpiece comes
    out of the top of the fist and reaches the lips with a straight
    wrist. Their saved `.glb` files and icons show them this way.
  - Cartridges include a **Clearomiser** (a long tinted bottle with a metal
    band), a **Bubble-glass sub-ohm** (fat glass, a knurled airflow ring
    with slots), a **Rebuildable (coil deck)** (posts, a copper coil and
    cotton wick under a plate, the oil above it) and a **Rubber cage**
    (glass behind a cage with long windows, in the Second colour).
    **Fittings finish** on any cartridge: Plain or **Rainbow anodised**.
  - Mouthpieces include **Wood**, **Knurled metal**, **Ceramic round** (a
    pale ceramic head on a dark stem) and **Slim bottle neck**. As made,
    wood is wood, knurled metal takes the Metal colour and ceramic is
    bone; the Material row still changes them. **Finish** on any
    mouthpiece: Plain, **Rainbow anodised** or **Resin swirl** (the
    Second and Jewel colours in rounded pours, with dark edges and
    darker smoky streaks). Rainbow anodised flows blue, violet, gold and
    green round the part.
  - **Fade** (Body, Finish): the Main colour at the bottom fading to the
    Second at the top.
  - Ready-made: **Gold pill**, **Fade tower**, **White stick** and
    **Pastel pod**, each with four bold colourways (Black and gold, Lime to
    pink, Pastel, White and lemon, Grape soda, Cherry orange). They come at
    140% size, so they read clearly in a character's hand.
  - A wand has a limit of triangles: a heavy mix is built a little plainer
    to fit (a fancy mouthpiece finish then shows in broader bands, and
    small things such as vents, or beads and flowers in the cartridge, may
    be left out). Vent holes do nothing on the Light saber and Glass dome
    bodies.
  - Review sheets: `flutter test tool/vape_parts_sheet_test.dart
    --dart-define=OUT=<dir>` (the new parts, and held by every body type).
- **Paintbrush:** Bristles, Paint, Ferrule, Handle, End, Face, Charm. A
  weapon that paints, held in the right fist like a sword.
  - **Bristles** (the head): Round pointed, Flat, Angled, Fan, Filbert,
    Sword striper, Mop, Notched comb, Block, Calligraphy point. Each has
    **Size**, **Length**, **Fullness** and **Material**. The head decides
    the kind of stroke the brush leaves in a game.
  - **Paint** (what it is loaded with): Clean, Dipped tip, Two tones,
    Rainbow; **How far up** the bristles it goes, **Runs** and **Drops**.
  - **Ferrule**: Crimped metal, Wound twine, Clear quill, Ornate bands
    (**Length**, **Bands**).
  - **Handle**: Plain wood, Lacquered, Bamboo, Carved (with a
    **Carving** pattern), Glass, Taped. **Length** makes the kind of
    brush: a short one is a hand brush held like a dagger, a longer one
    a sword-length brush, the longest a staff brush for two hands (the
    left hand holds it further up). **Thickness** and **Held how far
    up** too.
  - **End**: Plain tip, Hanging loop, Spike, Cap, Tassel.
  - **Face** (on the ferrule): None, Googly eyes, Sleepy eyes, Button
    eyes and nose. **Charm**: None, Bead charm, Wrist cord, Flower.
    An eye is a whole disc on every ferrule and at every head size. With a
    face on, the preview can take up to about half a second longer to
    appear: with **Graphics: Gentle** (Settings), or on the **Clear quill**
    ferrule with either setting, the Creator first works out which piece
    shows in front of which. It does so in the background; exporting never
    waits for it.
  - Colours: Main is the bristles' hair, Jewel the paint, Second the
    second paint and the accents (tape, cord, tassel), Metal the ferrule
    and fittings, Wrap the handle.
  - **Ten ready-made brushes** (Start menu → **Load sword or shield** →
    **Paintbrushes**, or Type → **Brushes**), each with four colourways:
    **Flat brush** (a studio flat, held like a dagger), **Ink brush** (a
    long calligraphy brush, sword-length: carved handle, hanging loop),
    **Giant brush** (swung with both hands: bamboo, twine, a rainbow),
    **Glass quill** (a glass dip brush: clear handle and quill, two
    tones), **Fan brush** (a fan on a lacquered handle, a bead hung from
    it), **House brush** (a decorator's wide block with googly eyes on
    its ferrule and a taped grip), **Striper** (a sword striper grown to
    a blade: long hair, a spike at its end), **Comb brush** (a notched
    comb on a long taped handle), **Deco brush** (a fat little filbert,
    carved and tasselled, a flower on its handle) and **Mop staff** (a
    mop on a pole, sleepy-eyed, a spike at the other end). Colourways:
    Ink, Bubblegum, Lagoon, Studio, Arcade, Sherbet, Bamboo, Hazard,
    Grape soda, Frost (four of them on each brush).
  - A character carries a brush in the right hand (Gear page) and gets
    the **Paintbrush** moves for its size (Moves and poses). The
    exported brush says where its tip is, how wide its stroke is, what
    paint it holds and which paint marks suit it; a Game pack with a
    brush in it also gets the paint marks themselves (strokes, dabs,
    splatters and drips a game stamps on walls or enemies), in
    `paint_marks/`. EXPORTS.md, "Paintbrush".
  - Review sheets: `flutter test tool/paintbrush_sheet_test.dart` and
    `tool/brush_moves_sheet_test.dart`.

- **Gun:** Body, Barrel, Grip, Magazine, Stock, Sights, Extra. Any part
  fits any other. They are drawn to match the characters (chunky, few
  faces, everything else painted): panel lines, screws and worn edges are
  in the picture. None is a copy of a real gun.
  - **Five ready-made guns**, each with four colourways: **Pistol** (Tea
    house, Night bus, Melon, Grape chrome), **Revolver** (Pine, Tea house,
    Grape chrome, Soda stand), **Small machine gun** (Concrete, Melon,
    Night bus, Grape chrome), **Pump shotgun** (Soda stand, Pine, Night
    bus, Tea house) and **Sci-fi rifle** (Harbour lights, Grape chrome,
    Concrete, Melon).
  - **Body**: Slide, Revolver, Box, Long gun, Sci-fi hull. **Barrel**:
    Short, Long, ribbed, Vented, With a pump, Spinning (six barrels that
    turn as it fires), Silencer (a thin mist, no flash), Flared, Fan of
    four (spread like fingers, all fired at once), Four together (two over
    two, all at once), Popgun (painted wood and a cork), Beast's head (the
    barrel out between its teeth), Holed shroud, Coils (a lit rod through
    rings), Glowing prongs (two lit blades), Heavy, lit windows, Rocket
    tube, Four rockets in a box (all fired at once, put in
    again as one clip), Two side by side, Long and thin with
    a muzzle brake, Heavy with cooling ribs (and a carrying handle; with a
    belt and two legs, a heavy machine gun). **Grip**: Wood panels,
    Rubber, Stubby, Moulded, Curled, inlaid (a round butt, a flower let
    into the wood), Knuckle rings. **Magazine**: In the grip, Curved, Drum,
    Side drum (its rounds fanned out on its face), Glowing cell, Belt from
    a box (it keeps firing), Sliding bar (rounds in a bar right across the
    gun), Vape cartridge, Jar of energy balls, None. **Stock**: None, Wire, Solid, Block, Hooked butt, Cut-out
    frame, Thumbhole (joined to the grip's foot), Tube over the
    shoulder, Wound coil and pipes (thick wire round a rod, a lit pipe on
    each side). **Sights**: Post, Round sight, Scope, Long
    scope, None. **Extra**: None,
    Torch, Front handle (for the other hand), Dice (a pair hanging from
    it), Two legs (to rest it on), Blade under the barrel.
  - A **Vape cartridge** makes any gun an energy gun: all 18 shapes the
    vapes have (skull, heart, flask, bulb...), in their 12 glasses, as full
    as you like, with what is in it (liquid, a glowing filament, beads, a
    flower, bubbles) and its surface. It lies in a pistol's chamber, in a
    revolver's window or stands under a long gun, and comes out to reload.
    The Coils and Glowing prongs shoot energy too.
  - A **Jar of energy balls** makes any gun an energy gun too: a glass jar
    stands on a pipe at its left side and lit balls roll down into the
    gun. Pick its glass and how full it is; the whole jar comes off to
    reload.
  - A **Rocket tube** makes any gun a rocket launcher (add the Tube over the
    shoulder for the whole look). The rocket sits in its mouth, leaves when
    it is fired, and the reload stands the launcher up and puts another in.
  - **Two side by side** are shotgun barrels that tip open at the front of any
    body: the empty hulls fall out, two shells go in together, and they snap
    shut.
  - **They go together as a real gun does**, whatever you pick. A pistol's
    barrel runs inside its slide and shows when the slide goes back; a
    bigger barrel stands on the frame, with a short slide working behind
    it. Rounds from the side go into a chamber that stays still. A
    revolver's cylinder is its magazine: a bar, a drum or another magazine
    takes its place (a belt feeds it). A long gun without a pump has a
    bolt with a knob on its left side.
  - It is held in the **trigger hand**: a fist with the first finger along
    the trigger. Every character has that hand, anime or not.
  - The exported gun comes apart: the trigger, hammer, slide, bolt, pump,
    cylinder and magazine it has are pieces a game can move, and the file
    says how far each goes. It also says where the shots leave, where the
    empty shells come out, where the other hand holds a long gun, and
    which muzzle flashes, shot trails and shells of the effects suit it.
    EXPORTS.md, "Gun".
  - It also carries a whole **shot**, ready to play: the flash, smoke,
    trail and hit, when the slide, bolt, pump, hammer or cylinder moves,
    the empty case thrown out, the kick, and electric, fire and poison
    rounds to use instead. A gun made of other parts has its own shot.
  - A character holding a gun gets the **Gun** moves (Moves and poses):
    ready, aim, one shot, trigger held (the small machine gun, or any gun
    that keeps firing) and empty, a click. Both hands hold it, the left
    one works a pump, and each gun kicks as its own parts make it. The guns are
    made for the realistic bodies: on an anime character the Gear page
    and the exported file mark them as not compatible, and they still
    work. EXPORTS.md, "Gun moves".
  - **Hit** with a gun in the hands (hit, heavy hit, winded, knocked back)
    both hands stay on it. In a fall the gun, or a sword, lies on the
    floor instead of going through it.
  - It gets the **reload** its gun is loaded by, too: a magazine or a cell
    out and a new one in from the belt, then the slide or bolt drawn; a
    revolver opened, its cases tipped out and a speed loader pushed in; a
    pump gun loaded one shell after another (start, one shell as often as
    wanted, end) and pumped. Change a gun's parts and it reloads as those
    parts do.
  - **First person**: export a realistic character with a gun in the
    right hand and a file `<name> - first person.glb` is written beside
    it: its own arms and sleeves, a camera at its eyes, and the gun held,
    aimed, fired, clicked empty and reloaded as seen through them.
    EXPORTS.md, "First person". It also has both hands
    throwing a grenade and putting a mine down (the gun away meanwhile).
  - Review sheets: `flutter test tool/gun_sheet_test.dart
    --dart-define=OUT=<dir>`.

Each part has up to three pages:

- **Style**: which part, and its style choices.
- **Adjust**: its sizes (length, width...). "Back to how it was made"
  resets them.
- **Colour**: what it is made of: As made, one of the colourway's colours
  (Main, Second, Metal, Wrap, Jewel), or a material of its own (Steel, Gold,
  Bronze, Bone, Obsidian, Wood...). A **Colourway (all parts)** row recolours
  the whole weapon.

Camera shots: Whole weapon, Flat side, Edge on, From above. In camera mode X
switches the turntable spin on or off.

Saving: Asset Locker Presets (kind `weapon`). Exports: `.glb`, `.png`, and
**Make inventory icon** (a small menu picture, to the Locker's Pictures).

The character carries weapons from its **Gear** page, the Character
Creator's and the non-anime one's alike.

---

## 7. Ride Creator

Makes skateboards and snowboards (one creator: any deck rides either way).

Categories and pages:

- **Deck**: Shape (deck shape, and **Ridden on**: Wheels or Snow),
  Material (and plies), Wear. Every shape rides both ways: a snowboard
  shape on wheels is cut to a street deck's size; a street deck on snow
  becomes a snowboard (longer, thinner, bent, in bindings), keeping its
  outline. The snowboard shapes: the **twin-ski prototype** (two skis held
  by cross plates; snow only), the early fin board, swallowtail and
  pintail powder boards, the 80s freestyle, twin tip, all-mountain
  directional and the freeride.
- The skateboard shapes: popsicle, kicktail, plank, mini cruiser, pintail
  cruiser, fishtail, swallowtail, hammerhead and coffin among them. Every
  shape, graphic, wheel and sticker by name: `catalogue/rides.md`.
- **Graphic**: Art (the deck graphic, or **Paint your deck**; "On the top
  too" shows it where there is no grip) and Word (words go with the "Big
  type" graphic).
- **Grip**: Tape (grip tape) and Bolts.
- **Trucks**: Kind, Width, Finish, Risers (riser pads).
- **Wheels**: Kind (size), Compound, Colours.
  (A snowboard has no grip tape, bolts, trucks or wheels: these pages say
  so and offer **Ride it on wheels**.)
- **Snow** (a snowboard's; on wheels the pages offer **Ride it on snow**):
  - Board: **Length** (Medium 1.50 m, Short 1.35 m, Long 1.62 m, Kid size
    1.10 m), **Width** (Regular, Narrow, Wide), **Bend** (Camber, Rocker,
    Flat, Camber/rocker, Flat/rocker; drawn a little stronger than a real
    board's so it reads), **Stance** (Centred, Set back, Set far back).
    The bindings are the length's stance apart: a small rider on a long
    board stands wide, so give them the kid size.
  - Bindings: **Two-strap** (90s+), **Shell** (80s hard shell with a
    buckle), **Plate and rubber straps** (70s), and their colours (base,
    straps; the twin-ski's cross plates).
  - Extras: **Fins** (under the tail, like the early boards) and a
    **Stomp pad**, with their colours.
- **Extras**: Add-ons (on the deck, on the trucks; any number at once;
  street decks only) and
  **Stickers**: add stickers, a word of your own as a sticker, then move
  each one **Across**, **Along**, **Size**, **Turn**, **Mirrored**, or take
  it off. "The ride is full" means no more fit.
- **Colours**: every colour of the board, and colourways.
- **Rider**: Moves: your character (the one in the Character Creator)
  stands on the board and plays a riding move: Off, Stand, Push, Cruise or
  Ollie. The feet go on the deck at your character's own stance, inside
  the deck's foot zones (long decks: between the bolts; short ones: on
  them), and the ollie pops the deck. On a snowboard the feet are
  strapped into the bindings at their angles: Push keeps the front foot
  in its binding and skates with the back foot, and the ollie pops off the
  tail with both feet in. While your character rides it, the bindings are
  fitted to its shoes (any size, any shoe, every binding style): the
  highback up behind the heel, the heel cup and straps round the shoe and
  over its top, so it is strapped in. **Export .glb** with a rider on
  saves the board with the bindings fitted to them; with the rider off,
  the board's own bindings. These moves are in every character's game
  export (`rideStand`, `ridePush`, `rideCruise`, `rideOllie`, one set per
  kind of deck length and one per snowboard length), so a game can put
  any character on any exported board (EXPORTS.md, "Riding").

Ready-made boards (Load): 13 skateboards, 12 snowboards (three twin-ski
colourways: Oak, Candy, Glacier) and a street swallowtail.

Camera shots: Whole ride, Top, Underside (the Snow › Bindings page looks
at the bindings).

Saving: Asset Locker Presets (kind `ride`). Export: `.glb` and `.png`.

Not yet: bikes and scooters (no seated riding moves yet: skateboards have no seat).

---

## 8. Vehicle Creator

Makes toy-like vehicles from mix-and-match parts. Any body goes on any
chassis.

- **Chassis**: Chassis (Kart frame, Car, Monster truck, Boat hull), Wheels
  (rims, tread, rim and tyre colours; a boat has none), Motor. Treads:
  Street, Slick, Off-road blocks, Paddles, and the newer Kei van rib,
  Touring, Asymmetric, Directional, All-terrain and Mud lug (the same
  patterns as the Car Creator's tyres). Each leaves its own skid marks
  (see Room Creator, Skid marks).
- **Body**: Kart shell, Sports car, Pickup, Van, Bug, Speedboat, Cabin boat,
  Monster shell, Hover-kart, Arcade pod.
- **Cockpit**: Seats and Steering (and a screen, unless the body has its own
  glass).
- **Front**: bumper and headlights.
- **Back**: spoiler, exhaust, bumper, taillights.
- **Top**: roof rack (needs a flat roof), antenna and flag.
- **Paint**: Colourway, Stripes, Decal (and a number), Colours.

Vehicles are life-size: seats fit every Character Creator person.

Camera shots: Whole vehicle, Side, Front, Back, Top, Cockpit, Wheel.

Saving: Asset Locker Presets (kind `vehicle`). Export: `.glb` plus
`<name>.vehicle.json` (seats, wheels, lights, collision and other game
data). In the `.glb` the body is solid and only the glass is see-through
(its own blended material), so a game draws it as the creator does. Each wheel says its `tread` (its id in the tread list the skid
marks use), so a game knows which marks this vehicle leaves.

---

## 9. Car Creator

Makes detailed road cars, the main car of a racing game. Nine bodies, all
modelled: Kei Truck, Kei Van, Tall Wagon, Micro Van, Kei 4x4, Gullwing
Coupe, Roadster, Retro Coupe, Hot Hatch. Every part is made to fit every
body.

Every body is full kei size, 3.40 m long and 1.48 m wide, so grown-ups
drive them; each keeps its own height: Hot Hatch 1.39 m, Kei Truck 1.85,
Kei Van 1.88, Tall Wagon 1.78, Roadster 1.18, Gullwing Coupe 1.15, Micro
Van 1.85, Retro Coupe 1.36, Kei 4x4 1.73. The tallest grown-up who looks
right driving each (head and flattened hair under the roof, hands on the
wheel, nothing out through the doors or over the passenger seat): about
2.0 m in the Hot Hatch, Kei Truck, Kei Van, Tall Wagon, Micro Van and
Kei 4x4, 1.87 m in the Gullwing and Retro Coupe, and 1.85 m in the
Roadster with the biggest hair (in the low ones tall drivers sit lower
and lean back). Taller people still get in, as they are.

Categories and pages:

- **Body**: the body, and which side the driver sits (LHD or RHD).
  **Windows** page: every door's side window winds down. **All
  windows** or each one, **Shut**, **Half** or **Down**. It is a
  preview: a game winds them itself, to any amount (the car's file has
  each window as a part on its door, with how far it goes). The Kei
  Truck's, Kei Van's and Micro Van's doors are shallower than their tall
  panes, so about half of each goes down. The file also says, for each
  window, who can put an arm and their head out of it from the seat
  beside it (EXPORTS.md, Cars: Windows). A damaged window winds down
  the same.
- **Wheels**: Rims (rim, finish, colour, brakes and calliper colour) and
  Fitment (tyre, wheel size, tyre width, tyre height, offset, camber,
  ride height). **Lift or lower the car** with Ride height: from Slammed
  through Stock to Lifted, then High lift and Sky lift, which stand it far
  up over its wheels with the suspension showing underneath (axles, arms,
  coils and shafts; pick its colour under Suspension). Tyre height (Tall,
  Big) puts more rubber on: it needs a lifted car to fit. High and Sky lift
  come only when you pick them, never from a shuffle of everything.
  **Rear rims**: Same as the front, or **Their own colour**: the back
  wheels take the **Rear rims** colour, the front keep **Rims** (painted
  rims of every style on all nine bodies; a polished lip stays polished;
  a chrome, gold or gunmetal finish is one metal all round).
  Tyres: Street, Slick, Chunky off-road, White wall, Stretched, and the
  newer treads from the owner's kei van and truck tyre pictures: Kei van
  rib (four ribs, three straight grooves), Touring (symmetrical: shoulder
  blocks, slanted sipes), Asymmetric (solid outer half, small blocks
  inside), Directional (V grooves sweeping back), All-terrain (stepped
  blocks, zigzag middle groove) and Mud lug (long slanted lugs, wide
  gaps). All-terrain and Mud lug stand taller like the chunky tyre (the
  car's fit check picks a wheel size that clears the arches). Every tyre
  fits every body. Each tread leaves its own skid marks (Room Creator,
  Skid marks); the car's `.glb` says each wheel's `tyre` and `tread`.
- **Paint**: Colourway, Finish (paint finish, two-tone, trim style),
  Colours (paint, second paint, shift colour, accent, trim, interior).
  Two-tone says where the second paint goes: Lower sills, One colour,
  Lower half, Roof, Roof and sills, or **Bonnet** (the bonnet alone,
  inside its shut lines: a black bonnet or any colour; a body with no
  bonnet gets its nose panel under the windscreen instead).
  **Second paint finish** gives the second colour a finish of its own
  wherever the two-tone puts it: As the paint, **Carbon weave** (a twill
  weave under clear, tinted with the second colour; black is plain
  carbon: a carbon roof or bonnet), Satin or Matte (a satin black bonnet
  on a gloss car).
  Finishes: Solid, Metallic, Pearl, Candy, **Metal flake** (big flakes
  thick in the paint, glinting silver and two lights of the colour's
  own), **Colour shift** (the body colour low on the sides turns to the
  **Shift colour** at the shoulder and on every panel that looks up),
  Satin, Matte and Primer. Every finish is on every body and in the
  car's `.glb` (EXPORTS.md, Cars: Paint and livery). **Pattern** (its
  own page): custom paintwork under the livery, in the paint's finish
  and in two colours of its own (**Pattern colour**, **Pattern second
  colour**): Polka dots, Star field, Star trail (a big star on the
  bonnet, or on the roof of a body with no bonnet, and a trail shrinking
  along each side), Door slashes, Pinstripes (coachlines along the
  shoulder and round the arches, lined panels on the bonnet and roof),
  Scallops, Lace panels (roof, bonnet and sides), Woodgrain panels (wood
  along the sides and tail in a pale wood frame; the two colours are the
  wood's and the frame's), Speed lines (three bright streamline bars),
  Waves, Sunset bands (five bands graded from one colour to the other),
  Swoosh two-tone and V front. Each is measured from the body's own
  lines, so all fit all nine bodies, and a pattern and a livery can be
  worn together (the livery on top; a show paint job is painted over the
  whole car and may hide the pattern or the second colour, and the page
  says so). Also on
  Colours:
  **Window
  tint**: Stock, or any of the suite's clear colours (the same list as
  glasses lenses and weapon parts). It tints all the window glass; lamp
  lenses keep their own. Saved with the car and in its `.glb` glass).
- **Front**: bumper, grille, tow hook, chin, canards, oil cooler, nose
  spare. **Chin**: a splitter on rods, a long deppa shelf, a pointed
  deppa, jaw scoops, tusk blocks or a billboard nose (it shows the sign
  board's words). **Canards**: one or two small wings on each front
  corner. **Oil cooler**: a cooler before the bumper with its lines, or
  an **Oil cooler pipe**, a short bright pipe sticking out of the bumper
  beside the plate (photo 29).
  **Nose spare**: a spare wheel on the nose. They fit every body with
  any front bumper, and get damaged with the front bumper.
  New whole fronts, on every body: front bumpers **Chrome blade** (a
  slim chromed blade on brackets, two upright overriders on it) and
  **Wide mouth** (a deep jaw, its mouth open right across, an
  intercooler's core showing in it and a brake duct each side); grille
  **Chrome bars** (bright bars in a dark band right across the nose,
  from lamp to lamp). The front number plate stands before whichever
  bumper is fitted. Front bumper **Microcar** (photo 102): the nose
  and bumper are one smooth moulding in the car's first colour (the
  two-tone's second colour and its line stop at the bumper's ends, and
  the bumper has no intakes), a rounded bumper standing out of it right
  across and round the corners, a dark slot under it; the plate stands
  on it.
  The steel front bumpers (**Rally**, with fog lamp pockets, and
  **Winch**) and the **Step** rear bumper fit every body: on the Kei
  4x4, whose bumper is short, the steel front bumper hangs below the
  body's line as on a real small four-wheel drive (closed underneath),
  and the step's girder fills the rear bumper with the exhaust still
  under it.
  A **front-mount intercooler** (Engine page, with a turbo engine) fits
  every body. Where the engine is in front it stands behind the grille;
  on the bodies whose engine is not (Kei Truck, Kei Van, Micro Van under
  the seats, Roadster and Gullwing Coupe in the middle, Retro Coupe at
  the back) it is a show core out on the nose with two thick black
  hoses looping down and back under the car: hung before the bumper (to
  one side of an oil cooler when both are fitted), or in the grille's
  slot when the grille is **Intercooler**. With a chin spoiler the
  hoses lie on it. It gets damaged with the front bumper.
  **Twin round** headlights (two round lamps a side, the retro van's
  quad lamps) fit every body: on a narrow lamp socket the lamps are
  smaller; each pair stands in a black panel (photo 35), whatever the
  trim colour. **Light covers**: **Smoked covers** put dark smoked
  covers over the headlamps (photo 4). **Fog lamps**: **Square yellow**,
  two square yellow pods standing out on the bumper (photo 7).
  The **Roof rack**, **Roof basket** and **Ladder rack** fit every
  body, the Roadster's short roof (on its soft top or the hardtop) and
  a high roof too; on a short roof the ladder overhangs the rack both
  ends, a ladder's length.
- **Rear**: bumper, exhaust, pipe finish. Beyond the plain tips the
  exhaust has show pipes that fit every body: **Quad tips**, **Side
  pipes** (along each sill; not with a step bar or rock sliders), and
  the tall takeyari pipes: raked back, upright, crossed, over the roof,
  a lightning zigzag, organ pipes and a **single** straight pipe up
  from the corner (photo 28). **Centre cluster** (photo 77): a wide flat
  tip in the middle of the tail with a pair of round tips either side
  (between a diffuser's fins; not with the tow hitch, whose receiver is
  in its way). Rear bumper **Long tail** (photo 43): a deck stretched
  back behind the bumper with a tall fin up each side at its end and a
  blade across between them; it takes the place of a wing, and does not
  go with the tall takeyari pipes or the shop box. On the bodies whose
  back doors swing out to the sides (Micro Van, Kei 4x4, twin rear
  doors) or drop down (the Kei Truck's tailgate) those doors stay shut
  while it is on, and the car's file says so; a lifting hatch or boot
  opens clear over it. It gets damaged with the rear bumper.
  **Pipe finish**: Bright (blued
  toward the mouth), Painted (the accent colour) or Black. An electric
  car has no exhaust. Exhausts take damage (Damage page, Exhaust).
- **Aero**: Sides (skirts, over-fenders, mirrors, visors), Aero (bonnet,
  wing, louvres, finish), Roof (roof rack, snorkel). A rear wing rides
  on the lid it stands on: it lifts with the hatch on the hatchbacks and
  vans and with the engine lid on the Retro Coupe; on the Roadster and
  the Gullwing Coupe it stands on the fixed tail behind the engine
  cover. Every body takes every wing: the Kei Truck's stands on the
  back edge of its cab's roof, the Micro Van's and the Kei 4x4's on the
  back edge of the roof over their side-hung doors (fixed: the doors
  swing out from under it). A wing dents and breaks with the tail's
  damage (**Boot**), on every body.
  Seven **show wings** fit every body: Plank spoiler, Whale tail, Tall
  upright wing, Shark-fin wing, Goal-post wing, Butterfly flaps and Wing
  on tall stands. They stand on the boot or hatch top, on the Kei
  Truck's bed rails, or on the roof's back end of a car with side-hung
  back doors; on a hatch or a lid that opens they lift with it. They get damaged with the
  boot or tailgate.
  **Bonnet**: **Bulge** (photo 22), a long raised bulge down the middle,
  tallest at its back, open there toward the windscreen; on a body with no bonnet it runs down the middle
  of the nose under the windscreen.
  More for the **sides**, on every body: the bolt-on **riveted**
  over-fenders come in three sizes (**Riveted, slim**, **Bolt-on
  riveted**, **Riveted, wide**), each letting wider wheels fit by its
  own width; overfenders **Box flares**
  (big square race flares on all four wheels; they let wider wheels
  fit), **Fat rear arches** and **Fender skirts** (both on the rear
  wheels only); **Mud flaps** (black, or long ones in the body's
  colour); **Side strip** (a black rub strip or a chrome one between the
  wheels); **Side panels**: Ribbed (pressed ribs along the lower sides).
  What lies on a door opens with it; each gets damaged with the panel
  it is on.
  More for the **roof**, on every body: **Roof show parts** (Roof horn
  fins, Spike crown, Mirror ball, Air horns, Rainbow horn rack, Outside roll cage),
  **Poles and whips** (Flags, Whips, Radio masts), **Roof load** (Cargo
  pod, Luggage, Kayak, Surfboards, Roof tent, Recovery boards) and **Over the windscreen** (a Sun
  visor in the body's colour, or a Lit sign box that shows the car's sign words and
  lights up with the signs). One thing stands in the middle of the
  roof: a show part or a load does not go with a roof rack, a taxi or
  patrol sign, a sign board or each other (take that off first); poles
  and the visor go with everything. On the Gullwing Coupe a roof load
  keeps the doors shut. They get damaged together (Damage page, Roof
  parts): leaning, knocked over, then crushed on the roof.
  More **lamps**, on every body (Lamps page): **Day lights** (LED
  strips under the headlamps, or Halo rings round them), **Across the
  nose** (a Light strip or a tall Lamp band from lamp to lamp, or **Red
  front lamps**: two round red lamps between the headlamps, a fire or
  rescue van's, photo 46, that flash with the beacons) and
  **Across the tail** (a red Light bar, or Panel louvres in the body's
  colour, between the tail lamps). They light with the car's lights
  (Night switch), run either side of the number plate where it is in
  the way, open with a boot or hatch they lie on, and get damaged with
  the bumper or lid they are on. Halo rings do not go with pop-up headlights.
  Two more **rims** (Wheels, Rims): **Slot mag** (five broad arms with
  slots between them) and **Wire** (a wire wheel; try it in Chrome or
  Gold with white-wall tyres). One more kind of **mirrors** (Aero,
  Sides): **Bus mirrors**, tall chrome mirrors on long stalks.
  And one more for the rear window (Aero, Rear window louvres): a
  **Mesh guard**, a steel frame of bars over the back glass.
- **Special, Bed parts**: one at a time, on every body: **Side tool
  boxes** (a long tread-plate box along each side, a lid on top),
  **Bed rack** (a black tube frame; on a truck as high as the cab's
  roof), **Hard bed cover** (a hard black cover with a raised middle and
  a vent) and **Gull-wing work box** (a tall box in the body's colour
  whose sides lift up; open them with the doors and lids in the pose
  buttons). On the Kei Truck they stand on the bed's sides. A car with
  no bed gets the same part made for its back: on the Retro Coupe, the
  Roadster and the Gullwing Coupe on the boot or tail deck (riding on
  a lid that opens; the lid then opens only as far as its load clears
  the back window), on the Hot Hatch and the vans on the roof's back
  half. Something greyed out says what is in its place: a load in the
  bed (the cover and the work box take the whole bed), a wing, or what
  stands on the roof. They get damaged together (Damage page, **Bed
  parts**): knocked askew, then sagging, then caved in.
- **Weapons**: guns on the car, one choice for each place, on every body.
  A random car never gets them; shuffle this page to get some.
  **Roof weapon**: a **Heavy machine gun** on a post in a ring; **Twin
  machine guns** side by side; a **Cannon turret**, low and armoured with
  a short thick cannon; a **Rocket rack**, two boxes of four rockets (on
  a narrow roof one box of six); or a **Double cannon**, two big barrels
  on a pile of machinery. With the open top it stands on a post through
  the cabin.
  **Bonnet weapon**: a **Minigun** (six barrels, on four feet) in the
  middle, **Twin miniguns** one each side, or **Missiles**, four finned
  ones each side. They lift with the bonnet, which then opens only as far
  as the gun clears the windscreen. The Kei Truck and the Kei Van have no
  bonnet: theirs stand on a shelf on the nose.
  **Side weapons** (always both sides): **Door machine guns** hang under
  the front windows and swing out with the doors; **Wing gatlings** stand
  out from the front wings on arms (on the Kei Truck and the Kei Van,
  from the roof's front corners).
  **Weapon finish** is for all of them: **Gunmetal** (dark, rubbed
  bright), **Olive drab** (army green), **Rusty scrap** or **Painted**,
  which gives a **Weapon paint** colour to pick.
  They fit round whatever else is on the car. If one still stands
  through something (a tall load on the roof), it is allowed, and the
  exported file says so for a game. They get damaged on the Damage page
  (**Roof weapon**, **Bonnet weapon**, **Right / Left side weapon**), and
  blood, mud and bullet holes land on them. In the exported car every gun
  turns, tilts and spins, every rocket is its own piece, and the file
  says how far each can turn without hitting the car and where its shots
  come out.
- **Derby**: parts for a banger race, on every body. A random car never
  gets them; shuffle this page to get some.
  **Bonnet stacks**: exhaust pipes standing up through the bonnet: **Two
  stacks** (thick, bright), **Four pipes** in a row or **Eight pipes** in
  two rows. Cars with the engine at the back have them on the lid over it;
  on the Kei Truck and the Kei Van they come out of the nose and turn up.
  They lift with the lid. The exported file says where each pipe ends, so
  a game can put flames there.
  **Roof number board**: the race number on a **Flat board**, an
  **A-frame** or an **Octagon**, readable from both sides. The number and
  its two colours are on the same page (the ones the painted number uses).
  It needs the roof: take off what is in its place first.
  **Bonnet chains**: heavy chain over the bonnet's two front **Corners**,
  or **Corners and middle**. They stay on when the bonnet opens and go up
  with it, in the exported file too; their bolts stay on the car.
  A **Sprayed on** race number (rough, runny numerals done by hand) is
  with the other race numbers.
- **Body, Top & back**: what cuts into the car's shell, on every body.
  **Open top** takes the roof off above the windows behind the
  windscreen: the windscreen and its frame stay, the door windows
  become frameless (shorter, and they still wind down), the Gullwing
  Coupe's doors swing out from the front instead of up, a hatch opens
  like a boot lid, and the Roadster has its fabric top folded down
  behind the seats. People sitting in it have nothing over their heads.
  What needs a roof is greyed out with the reason (roof racks, signs and
  everything on the roof, visors, curtains, louvres, a wing on a hatch,
  a roof scoop). The side ledges get damaged with the rear wings.
  **Pop-up top** puts a camper's lid on the roof, hinged at the front:
  open it with the doors and lids (pose buttons) and its back lifts on a
  slate canvas tent. **High roof** puts a raised box roof on, with a peak
  over the windscreen and a small window down each side; a roof rack or
  anything else on the roof stands on top of it. On the Roadster, the
  Gullwing Coupe and the Retro Coupe either comes with a hardtop: the
  roof turns hard and body-coloured all over (the Roadster's fabric top
  goes), the pop-up lid lies across the whole roof out to its edges,
  and the high roof is the whole roof raised, its sides and back
  running on from the glass, so it reads as one hard roof conversion,
  not a box on top. On the Gullwing Coupe the doors' roof glass becomes
  part of the fixed roof and the doors stay gull-wings: they lift out and
  up from the hard roof's edge. Roof racks and other
  roof parts are greyed out with the pop-up top (it has the roof), and a
  wing on a hatch or a roof scoop with either. Both get damaged as
  **Top** on the Damage page. **As built** puts the roof back.
  **Twin rear doors** (same page) makes the rear lid two doors with a
  seam down the middle: on the hatchbacks and vans barn doors that
  swing out from their outer edges, on the Kei Truck a tailgate in two
  halves that swing out, and on the Roadster, Gullwing Coupe and Retro
  Coupe a deck lid in two halves that lift to the sides. They open
  with the hatch (or engine cover) pose button. Whatever was on the lid
  (glass, louvres, lamp covers) goes with its door; the plate and the
  rear sticker go on the right door. They get damaged as the boot. A
  wing that stands on the lid (Hot Hatch, Kei Van, Tall Wagon, Retro
  Coupe) is greyed out with them.
- **Body, Windows**: besides winding the door windows down, two kinds of
  glass cut into the shell, on every body. **Bubble windows** make the
  side windows behind the doors domes bulging out, each with a black
  rubber ring; a body with no window there (Kei Truck, Roadster,
  Gullwing Coupe) gets a domed back window instead, and the Micro Van,
  whose sides are panels, gets a smoked dome on each side. The domes
  smash with the window they are (on the Micro Van, they get damaged
  with the rear wings). **Porthole** and **Teardrop** put a round, or a
  teardrop-shaped (round at the back, pointed forward), domed window in a
  body-colour panel in the same place instead. Rear louvres and the mesh
  guard are greyed out over a domed back window. **Roof window strip** cuts a row of small
  panes along each edge of the roof, black rubber round each, so you
  see into the car from above; they get damaged together as **Roof
  windows** on the Damage page. The open top greys out both (no roof,
  no side windows to dome); the pop-up top and the high roof grey out
  the roof windows (they cover the roof).
- **Armour**: plates, mesh, bars, a ram and studs for a car that has to
  take hits, on every body, each shaped to it. A Randomise of everything
  leaves armour as it is; Randomise on the Armour page itself mixes it.

  **Sets** fills every row at once, from the plainest to the grandest.
  Change any row after (pieces of different sets mix), or **Take all
  armour off**:
  - **Junkyard** (grade 1): corrugated iron, road signs, a washing
    machine's door, a drum's lid, lengths of crash barrier, saw blades on
    the wheels.
  - **Riveted** (grade 2): heavy plates, rows of rivets.
  - **Chainmail** (grade 3): chainmail under iron straps, its hem in
    points, hung from the bumpers too.
  - **Shield wall** (grade 4): doors and bonnet made of old shields cut,
    beaten to shape and welded together, a coat of arms on the bonnet,
    round shields on the wheels.
  - **Knight** (grade 5): a bonnet like a helmet's visor, doors of fluted
    plate over pointed lames, polished.
  - **Samurai** (grade 6): red lacquered lames laced with gold cord, a
    bonnet like a ribbed helmet with two horns.
  - **Dragon** (grade 7): crystal scales, claws across the doors, spines
    and eyes on the bonnet, jaws with teeth for bumpers.
  - **Royal** (grade 8): silver and gold with jewels, a crown on the
    bonnet, golden suns on the wheels.

  **Panels** has:
  - **Door armour**: **Bolted plates** (a steel plate riveted over each
    door, with a strip above it that stops before the handle), **Scrap
    plates** (odd sheets lapped over each other, none quite straight),
    **Spiked plates** (the bolted plates with a row of spikes along the
    foot), or a whole door made of armour in the painted one's place:
    one for each set above. Every door gets it, and it opens with the
    door.
  - **Bonnet armour**: **Bolted plate**, or **Plate with a slot** (the
    same with a raised hood over a barred slot), or a whole bonnet, one
    for each set (on the shields' one, **Coat of arms** picks what is on
    its middle shield). It lifts with the
    bonnet and is cut round whatever stands on it. The Kei Truck and Kei
    Van have no bonnet: theirs covers the nose panel, round the lamps
    and the grille.
  - **Front ram**: **Scoop ram** (a ribbed blade low before the nose) or
    **Bar cage** (tubes round the whole nose, before the lamps). The
    number plate moves onto it.
  - **Tyre armour**: **Metal studs** in the tread and the tyre's
    shoulder, **Hub spikes**, or both. A flat tyre keeps its studs; a
    bare rim keeps only the spike.
  - **Bumper armour**: riveted bumpers front and rear with a girder
    bolted across each, or the crash barriers, mail fringe, lames, jaws or
    jewelled rails of the other sets. The number plate moves onto it.
  - **Wheel armour**: riveted discs, round shields, saw blades, strapped
    discs, fluted rondels, petal guards, claws or suns over the rims. They
    turn with the wheels and stay on a flat or a bare rim.

  **Windows** has one row each for the **Windscreen**, the **Side
  windows** and the **Rear window**: **Wire mesh** (crossed wire in a
  frame), **Bars**, **Slats** (level steel slats, open between them) or
  **Plate with a slit**. A door window's guard opens with its door and
  stays up when the window winds down. A window the car does not have
  (the Micro Van's rear sides) gets none. The armour has the same damage
  stages as the rest: what is on a door or the bonnet goes with that
  part, and the Damage page lists the windscreen, side and rear window
  armour and the front ram as parts of their own.

  **Materials**: one for all of it (Bare steel, Rusty, Blackened steel,
  Olive, As the car, Dark iron, Bronze, Lacquer, Silver, Gold or Crystal
  metal), another for the rims and rivets, a dye in the **Armour
  colour**, and a material of its own for the doors, bonnet, windows,
  ram, bumpers and wheels if you like. Studs and hub spikes stay steel.
- **Taxi & patrol**: a taxi's or a patrol car's parts, on every body
  with a roof (the meter: every body with a cabin). **Parts**: the
  **Taxi and patrol** row is what stands on the roof, in the roof rack's
  place (take the rack off first): Taxi lantern (a wide lantern sign
  across the roof, its mark front and back), Taxi globe (a round lamp on
  a collar, a band round it), Patrol light bar (two long lenses and a
  siren speaker between them, on a raised stand), Swept light bar (its
  lenses swept back from the speaker) or Beacon (one round beacon on a
  magnet foot, over the driver). Each stands level on the roof's true
  surface, on feet cut to its slope. Then its colours: **Taxi sign** (the
  lens), **Sign mark** (the mark on it), **Beacon** (a bar's left half, a
  single beacon) and **Beacon second colour** (a bar's right half: red
  and blue, or one colour twice). **Door crest**: a made-up mark on the
  middle of each front door (Cab lantern crest, Checker shield, Patrol
  shield, Watchtower roundel, Ranger leaf; no real force's or company's); a race number takes
  that place first. **Fare meter**: a meter on the dash before the
  passenger, turned to the driver (the camera opens the doors). The
  **push bar** is with the front bumpers (Front), and the four taxi and
  patrol liveries with the liveries (Livery): Cab band (a chequered
  band right round the car), Cab panels (the side between the wheels in
  a second colour, a stripe at its foot), Patrol two-tone (the lower
  body, the bonnet and the tail in a second colour) and Patrol band (a
  wide band along the side, hashed at the tail). **Looks**: ready-made
  **Taxi looks** (Sunflower, Mint, Tangerine, Plum, Sky and Night Cab)
  and **Patrol looks** (Panda Patrol, Harbour Patrol, Night Watch,
  Orchard Ranger, Violet Beat): each sets the paint, the livery and its
  colours, the sign's or the beacons' colours and the parts that make
  it (the roof's sign, the crest, the livery; a taxi's meter, a patrol
  car's push bar), on any body; afterwards each part is yours to change.
  **Lamps**: switches to see them lit: **Sign lit**, **Meter on** and
  **Beacons** (Off, Steady, Flashing), and **Flash pattern** (Side to
  side, Double flash, Together, Sweep; picking one flashes it). Only the
  rows for the parts the car has show. They are a preview: in a game,
  the game decides when the sign is lit, when the meter runs and how
  the beacons flash, and the car's `.glb` carries every lamp's lit look
  and every flash pattern for it (EXPORTS.md, Cars: Taxi and patrol
  parts).
- **Lights**: Lamps (headlights, covers, fog lamps, taillights) and Glow
  (underglow, dash glow, glow colour). Lit, a tail lamp is a deeper,
  brighter red than unlit (never pink), on every taillight style; an LED
  bar's points are a deep red until lit. The exported car says what light
  every lamp throws (colour, how far, how wide, where it is aimed), so in
  a game the headlamps light the road, on low and high beam. It also
  carries a soft glow for each lamp (head, fog, roof, tail and brake,
  reversing lamps and indicators) that a game shows at night with the lit
  lamp; a pop-up lamp's rises with it. The Creator's own picture does not
  show the glow.
  Six headlights are whole new corners of the nose rather than lamps in
  the stock holes, on every body: **Round eyes** (one big round lamp in
  a deep chrome bezel, a round amber indicator by it), **Frog eyes**
  (big round lamps in long pods of the body colour, standing high and
  proud of the nose), **Pop-up headlights** (below), **Cut-in** (a round
  lamp and a small one beside it, sunk in funnels cut into a smooth
  nose), **Box four** (two square lamps a side in a black box standing
  on the nose) and **Slim** (a thin lamp strip across each corner).
  **Pop-up headlights** are real lamp boxes: down, each is a lid flush in the bonnet and the nose is
  smooth, with only an amber indicator at each corner; up (the
  **lamps** part, with the doors and lids in the pose buttons), each
  box rises out of the bonnet with its lamp upright on its front. Every
  body takes them: the Kei Truck and the Kei Van have no bonnet, so
  their boxes swing out of the nose. They dent, crack and break with
  the headlight's damage like any lamp. In the exported car each lamp
  also has a lid of its own, so a game can shut one and leave the other
  up (a wink).
- **Wipers and washers**: every car has two windscreen wipers and two
  washer nozzles, on the driver's side whichever side that is. There is
  nothing to choose. In the exported car the wipers are parts a game can
  move across the glass, and the file says where the washers' water comes
  out and where it lands; the water is two effects on the Effects screen,
  **washer_jet** and **washer_splash**, and a third, **washer_drops**, is
  the water lying on the glass for the wipers to clear. They take damage too: the wipers
  bend with the windscreen, the nozzles with the bonnet.
- **Feelings**: pick a feeling, a status effect, a battle move or a stunt and the car plays it on
  the preview, over and over, with its effects (None stops it; leaving
  the page does too). A car saved as a .glb can act out 107 feelings and status
  effects (happy, angry, asleep, poisoned, healing...) and 24 moves for a
  turn-based battle (attacks, casting, items, winning...) with its own parts,
  and two driving stunts. **Spin wheelstand**: round in a tight spin with its
  tail out, then up on its back wheels and round in a wide arc. **Swing
  wheelstand**: it slides wide and never slows, and the speed of the spin throws
  its nose up in mid-swing. The tyres smoke and leave their marks. Each car goes up until its tail (its bumper, its exhaust,
  a tow hitch) is just off the road: about 28 degrees on the tall ones, about
  13 on the lowest; **raised** it goes higher. In all of them
  it hops and leans on its springs, winks its pop-up lamps, flaps its
  doors, wipes its windscreen. A blush is its fog lamps glowing pink, so
  give it fog lamps. They are clips in the file for a game to play. Save menu, **Feelings in
  .glb**: turn it off for a car that only drives (a smaller file)
- Every feeling and move, part, paint, livery and sticker by name:
  `catalogue/cars.md`.
- **Interior**: Seats (seats, covers, sides, colours, harness, rear cabin),
  Cabin (steering wheel, shifter, knob, dash, mats, dash ornament,
  curtains, roll cage), Condition and Back. **Dash ornament**: a little
  striped Helmet, a Nodding dog or **Musical air horns** (five chrome
  trumpets standing up in a row, bells up, stepped short to tall, photo 52) on the dash on the passenger's side
  (made smaller on a shallow dash so it stands clear of the glass), or a
  Hanging charm on a cord under the mirror; the helmet and the charm
  take the Accent colour. The dog's head and the charm are parts of
  their own so a game can nod or swing them. **Curtains**: Tied back
  (gathered and tied at each end under a frilled pelmet) or Drawn (shut
  across the glass), in their own colour (**Curtains**, shown once they
  are on). They hang down the side windows behind the front seats; on a
  body with no glass there (the Kei Truck's cab, the Roadster, the
  Gullwing Coupe, the panel-sided Micro Van) they hang across the back
  glass instead. Every body takes both. **Condition** is how worn the inside is: Like new (or
  renovated), Used (a worn patch on the driver's seat, light stains, a
  scuffed mat), Worn (faded, split seams, a cracked dash, knobs missing,
  dirty floors) or Wrecked (smoke-darkened, burns and tears, the stereo
  pulled, the passenger's backrest broken where there is room). It works
  on every body and every seat cover, and the exported `.glb` holds every
  condition so a game can renovate the car, or make the inside follow the
  damage outside (EXPORTS.md, Cars: Interior condition).
  The camera opens the doors (on Back, the back door or tailgate too, and
  looks in from behind). **Back** is what fills the empty space behind
  the front seats, or a truck's bed: Empty, Lined (carpet over the floor),
  Camper (a plank floor and sides, a bed platform with storage tubs under
  it, a mattress, a gingham blanket, pillows, a teddy; the bed as long as
  the room behind the seats allows, so the Hot Hatch, Tall Wagon and Kei
  4x4 take it too; in the Kei Truck the platform stands on the bed), Tools (a rubber
  floor, a pegboard of tools behind the seats, a tool chest, a toolbox, a
  fuel can; in a bed: a checker-plate box across it), Bikes and boards (a
  BMX, two skateboards, a helmet), Skate pile (skateboards as they really
  sit: on their edges, leant against the sides and against each other,
  one stood on its tail against the side where the roof is high enough,
  a helmet), Lounge (shag carpet up the sides, a
  couch with patterned pillows, fairy lights under the roof that light
  with the dials). Made from the Room Creator's own things (as they look
  there, set in the car): Trash (bin bags, crushed and open cans, a
  bottle on its side, snack wrappers, a fries tray), Computer junk (a CRT,
  two old monitors, one on the other where the floor is short, a computer on
  a storage box, a carton of tapes with a box
  of disks, drives, a console, a mouse), Tiny room (cabin only: carpet up
  the sides, a poster on each side, a TV on a box, a console, a beanbag
  where the roof is high enough, a lamp, a plant, records, books, a mug),
  Bottle crates (crates two high where there is room, the back row open
  with soda bottles standing in them, the rest shut; strapped in a bed)
  and Bar (cabin only: a counter along the left side with a dark panel
  behind it, a shelf of bottles where the roof leaves room, two taps over
  a drip tray, a beer glass, bulbs hung from the roof, a stool). Three
  fitted interiors: **Show van** (cabin only: button-tufted padding on
  the walls and the ceiling in the lining colour, a checker floor in the
  fit-out colour and white, a bed along the left with a bolster and
  pillows, cabinets with brass-ringed porthole doors along the right and
  a control panel of dials, switches and pilot lights on their front
  end), **Camp kitchen** (wood-lined: a cushioned locker bench along the
  left, a kitchen unit along the right with a steel sink, a tap and a
  two-ring hob in its top, cupboards hung from the roof's edge over it
  where the roof is high; in the Kei Truck the bench and the unit stand
  on the bed) and **Sound wall** (speakers stacked right across, facing
  the back, two to four across and up to three rows with a row of horns
  on top where there is room; behind the seats in a cabin, against the
  cab in a bed; their dust caps in the fit-out colour). The fitted
  interiors are fitted to each body's room: the Retro Coupe's short back
  takes the show van and the camp kitchen at its size. Where a body has
  no room even so (the Roadster and the Gullwing Coupe have none behind
  their seats; the Retro Coupe none for the camper's bed; the Kei Truck's
  open bed none for the show van's padding) the creator says why, and the
  car's file lists it (its fit marker). **Shop box** (the
  owner's ice cream and delivery vans, photos 88, 91, 94, 97): a tall box
  in the fit-out colour with a stripe in the accent colour along its foot,
  a big hatch in its kerb side that lifts up, a rolled awning over it,
  and two tall doors at its back, hung on its corners, that swing right
  round to stand out from its sides. It takes damage like any part (on
  the Damage page: Shop box).
  On the Kei Truck it stands on the bed's walls and reaches out over the
  cab's roof. On every other body it is a box back: it stands on the body
  from behind the front doors to the tail, the body above the belt under
  it cut away (the tail lamps, bumper and lower sides stay). On the cars and vans with
  room behind the seats it reaches out over the cab's roof; on the Roadster
  and the Gullwing Coupe it is a shorter rear-deck box behind the cabin.
  It wants the rear seat set to a cargo floor, and nothing on the roof or
  a wing on the tail (it says so). Each
  thing is placed where it fits: a smaller car simply gets fewer. The
  cans, bottles and the glass are the Room Creator's low-detail versions
  (the same labels and colours, about a quarter of the triangles); the
  Room Creator itself keeps them in full. In a bed only: Car parts (brake
  discs, arms, an axle), Four-wheeler, Lumber (planks from the tailgate
  onto the guard rail under a cargo net, two ratchet straps), Crates
  (strapped down), Hay bales, Sacks (strapped down), Firewood, Tarp (a
  tarp strapped flat over the bed, lumpy over its load, down over the
  sides and tailgate, roped to the hooks, two straps across) and Canopy
  (a tall cover on a frame over the bed, a little higher than the guard,
  sagging between the hoops, a clear window at the back, roped down).
  Two colours: **Back lining** (the carpet, the boards' stain, the shag,
  the bar's front) and **Back fit-out** (the couch, the blanket, the
  crates, the bike, the chest, the tarp and canopy). Which body takes
  what: Micro Van and Kei Van every cabin fill; Tall Wagon and Kei 4×4
  Lined, Tools, Skate pile, Lounge, Trash, Computer junk, Tiny room,
  Bottle crates, Bar, Show van, Camp kitchen, Sound wall; Hot Hatch
  Lined, Tools, Skate pile, Trash, Computer junk, Tiny room, Bottle
  crates, Bar, Show van, Camp kitchen, Sound wall; Retro Coupe Lined
  and Sound wall; Kei Truck Tools, Bikes and boards, Skate pile, Trash,
  Computer junk, Bottle crates, Camp kitchen, Sound wall and every bed
  load; Roadster
  and Gullwing Coupe nothing (no room behind the seats). The rest are
  marked with why (not enough length or headroom, needs an open bed). A
  body with a back seat needs the rear set to Cargo floor first, and the
  cabin fills don't go with a roll cage (both say so). A load lying over
  the Kei Truck's engine lid is marked in the export (`overEngineLid`).
  The fill, its colours, its weight, its box, its triangle count and the
  Room Creator things in it are in the car's `.glb` (nodes `back.*`,
  `light.fairy`, and `gameData.back`; the Room Creator things keep their
  own materials and pictures). **Seat cover** is the panels' material and pattern:
  Plain vinyl, Velour, Corduroy, Quilted diamond, Check inserts, Leather,
  Pleated leather, Button tufted, Suede, Bouclé, Shag fur, Sport cloth,
  Herringbone tweed, Tartan, Zebra stripe, Harlequin, Striped vinyl and
  Quilted motifs (a little star or heart in each diamond). Shag fur, tweed,
  tartan and zebra run right round the seat. **Seat sides** is the
  bolsters' material: As the cover (vinyl round a check, leather round
  quilting, suede round bouclé, the pattern itself round a whole-seat
  cloth), or Vinyl, Leather, Suede, Cloth, Velour or Corduroy round any
  cover (bouclé centres in suede, a tartan in leather). Three colours:
  **Seats** (the sides), **Seat panels** and **Seat pattern** (a tartan's
  lines, zebra stripes, harlequin diamonds, the stripe down striped vinyl,
  motifs, flecks in sport cloth and bouclé, tweed's dark thread). Every
  cover and side fits every seat of every body, the rear bench and the
  door cards too, and comes out in the car's `.glb` (its texture, the
  design, and `gameData.upholstery`). A person sat in a seat has it set for them: down and
  back as far as it goes until the head clears the roof, and their hair or
  hat counts too (under the roof's back slope as well); short hair sits as
  if there were none. Hair still too tall then is flattened against the
  roof lining (spikes bend back and down; the head and face stay as they
  are), and pressed flat against the back glass and side windows rather
  than poke out. A driver's hat too tall for the roof comes off and lies
  on the empty front seat beside them (in the exports too). A head that
  still does not fit is turned down, with why. The driver's seat slides so the feet reach the pedals and
  the hands reach the wheel (at ten to two, or lower down the rim for
  short arms) with the knees clear of the wheel and the dash; tall hair
  never pushes the seat back off the wheel (it is flattened instead).
  The seat beside the driver slides back as far as the legs need to clear
  the dash. Someone whose knees would go through the wheel or the dash
  wherever the hands still reach is turned down, with why, as is a
  driver whose hands do not reach (the feet and the pedals are not
  judged: only what a player sees). The driver's hands close
  round the wheel when they reach it; a driver who cannot reach it rests
  them on the knees. All of this is in
  the exports too: a car's `.glb` has every seat (its spot and how far it
  moves) and the room over them, and every character's game export can
  sit them in every seat of every body, hair flattened and hands on the
  wheel, the same way (EXPORTS.md, Character: Car seats).
  **Fit markers**: nothing is ever refused, but the exports say how well
  each seat works for each size, in three levels. **Green**: no
  conflicts, works best. **Yellow**: technically works, with something
  small and barely visible (a knee grazing the wheel by a few
  millimetres, the head just touching the roof lining, the hat moved to
  the seat, the hair pressed flat). Yellow doesn't mean don't use it: it
  means there's something small somewhere that might bother you if you
  knew about it. **Red**: clearly looks bad (knees through the wheel,
  head through the roof, hands nowhere near the wheel), still possible.
  Every yellow and red says exactly what the conflict is. How to read a
  conflict: `part` is what of the character (right knee, head, hat,
  hands), `into` is what of the car (steering wheel, dash, roof lining),
  `mm` is how far, `node` is where in the car's file, and `says` puts it
  in one sentence ("the right knee is 16 mm into the steering wheel"). A
  clip up to 10 mm is yellow, deeper is red, and the mm is always there,
  so a game (or we, deciding which yellows are worth fixing) can draw its
  own line. Only what a player sees counts: the feet and pedals are not
  judged. A car's file lists, seat by seat and for each base body, the
  green heights, the heights that work, and every conflict band; a
  character's file gives its own level and conflicts in every seat of
  every car body. A game pack with characters or cars also gets
  `fit_profiles/racing.json`, which explains the words. A report of every
  yellow and red across all cars and sizes:
  `packages/car_kit/tool/fit_conflict_report_test.dart` (EXPORTS.md, Fit
  markers).
  **Driver moves**: every character's game export can also play seven
  moves in the driver's seat of every car body: lean left and right into
  a corner, look back over either shoulder, throw something out of the
  driver's window, spin out (jolted about, holding on), and celebrate (a
  fist pump, as high as the roof lets it go). Each starts and ends in the
  seat with the hands on the wheel, and the hands turn with the wheel;
  the file says how far to turn the car's steering wheel at each moment,
  and when and where the thrown thing leaves the hand. Each move gets the
  same green, yellow or red marker as the seat, never better than the
  seat's own, with every conflict explained (what of the character goes
  into what of the car, how far, and when in the move). A move that
  would clearly clip is made smaller first, and the file says how much
  of it is made. A driver whose hands do not reach the wheel gets no
  moves, marked red (EXPORTS.md, Character: Driver moves).
- **Engine**: Engine (the engine bay: the camera opens the bonnet) and
  Under (skid plates, spare wheel).
- **Livery**: Livery (pattern, colours, race number; the newest:
  Lightning, Diagonal bands and Sunrise, a '70s sun rising from the
  sill; and five **Manga** liveries that draw the car as a comic's page
  does: **Manga ink** (ink outlines along the belt, sills, arches, roof
  and the doors' cuts, the lower body cross-hatched in shadow), **Manga
  screentone** (the outlines, and dots that grow toward the sills),
  **Manga speed lines** (streaks back along the sides and over the
  roof, a few in the second colour), **Manga burst** (focus lines
  closing in on a jagged flash on each side) and **Manga spot colour**
  (ink and hatching, the tail in one colour breaking up into dots). The
  car's Paint colour is the paper, Livery colour the ink, Livery second
  colour the tone or spot colour: set black on white for the classic
  look, or any three colours. They fit every body's own lines, and
  wear, rust and dirt go over them like any paint; nineteen **show paint jobs**, on every car, with or without a body
  kit: Monster face (the lamps are its eyes, the bumper its teeth),
  Flowing hair, Lowrider panels, Web fans, Show scrolls, Torn open (the
  body ripped back to its works), Folk flowers, Colour grid, Serape
  stripes, Comic sunset, Skeleton driver, Koi and waves, Pixels, Line
  scallops, Street shapes, Flame licks, Colour bands, Neon geometry and
  Galaxy. **Paint jobs** below the livery puts one on ready dressed, with
  its own colours, finish and rims; change any of the colours after; the race number
  also comes also comes as a **Colour disc**, a **Number
  board** and **Shadowed numerals** in two colours of your own, **Number
  colour** and **Number second colour**, and **Number on top** puts it
  on the bonnet, the roof or both as well as the doors), Wrap (the
  **Itasha wrap**: printed vinyl over the paint with one of YOUR
  characters on it. Pick a backdrop (Petal storm, Star burst, Ribbons,
  Halftone, or Picture only) and its two colours (**Wrap colour**,
  **Wrap second colour**); the backdrop is whole at the tail and breaks
  up toward the nose. **Character on the wrap** opens your saved
  characters and puts a happy portrait of the one you pick, die-cut with
  a white edge, on each side and big on the bonnet (on the roof of a
  body with no bonnet, on the box roof of the Micro Van);
  **Picture on the wrap** takes any picture from the Asset Locker
  instead, and **Take the picture off** removes it. The picture is saved
  inside the car, so the car still has it on another device and in every
  export. It fits all nine bodies; numbers, script and signwriting go
  over it. The wrap also has three **airbrushed murals**: **Airbrushed
  flames** (fire rising from the sills in sprayed shades from the first
  colour at its heart to the second at its tips, taller toward the
  tail), **Desert sunset** (a scene the length of the car: a sky shading
  from the first colour at the horizon to the second, a low sun, mesas
  and cactus in silhouette, misting away at the nose) and **Picture
  mural** (your picture as tall as the doors across each side, soft at
  its edges, no backdrop; a wide picture fills the whole side between
  the wheels). **Back window sticker: Your picture** fills the back
  window with the same picture. Under Livery there is a **Broadcast**
  livery too (a station car: the lower body in one colour under a fine
  line, signal waves ringing out over the rear wheel, three colours).
  New decals for the rear quarters, the bonnet and the back window: Ice
  cream cone, Ice lolly, Cherries and Sunburst (a sun on the sea in a
  roundel)), Lettering (a
  big **Script** along each side in your own words: Handwriting,
  Blackletter, Comic or Arcade; and a trade's **Signwriting**: an Arched
  name, an Oval badge, a Framed panel or a Menu board, from the name and
  the line you type (a menu board takes the line's words, commas between
  them). It goes on the panel behind the doors on a van, over the back
  wheel on a blank box side, and across the doors on a short car; words
  too long for a body are set on more lines or in smaller letters, never
  cut through a letter. **Lettering colour** and **Lettering second
  colour** are the letters' and their shadow's or board's), Stickers
  (door, quarter, bonnet, window, rear; the stickers with a word carry
  the owner's own words, spelled as given: the makers' labels **Best**,
  **wang**, **kill**, **take**, **Bean**, **butt**, **yama**, **Fart**,
  and the back window's **よかった**, **ding**, **Okay**, **bong**,
  **ウエスト**; three of those are windscreen banners too. No sticker
  has a made-up word; a new word sticker gets its word from the owner),
  Plates (rear and front plate, banner; you type the words), Wear (wear and dirt; the strongest wear
  is **Barn find**: a car left for years, its paint faded and chalky,
  rust broken through the panels and run down from the windows, the
  wheels rusty, dust settled on everything that looks up. It goes over
  any paint, pattern, livery and lettering, on all nine bodies).
- **Damage** (battle damage, for a game's car health): four stages for
  each part on its own: Good, Beat up (scuffs, scratched paint, small
  dents, chipped glass), Damaged (real dents, cracked glass and lamps, a
  bumper hanging loose, the bonnet bent up) and Wrecked (crumpled metal,
  bare metal and rust, glass gone but for teeth in the frame, lamps dark,
  a bumper half off, the bonnet buckled). Panels: **Whole car** (every
  part at one stage), then the front and rear bumper, the bonnet (on the
  Kei Truck and Kei Van, which have none, the nose panel), the boot,
  hatch or tailgate, each door and each wing. Glass & lights: the
  windscreen, the rear window, each side window, each headlight and
  tail light, and the **Exhaust** (every car that burns fuel; an
  electric car has none): beat up it is dented, leaning
  and sooty; damaged it is kinked or hanging; wrecked it is broken off,
  with only a stub left (the broken pipe is kept in the exported file
  as a loose piece a game can fling off). Kit parts take the damage of
  the part they sit on (a bull bar with the front bumper, a spoiler with
  the boot), and the livery is scraped with the paint. Random (X) gives each part a
  stage of its own.
  **Tyres** (popped tyres): **All tyres** sets every wheel at once, then
  one row for each wheel (front right, front left, rear right, rear
  left): **Good**, **Flat** (the tyre squashed down on its rim, its wall
  folded) or **Bare rim** (the tyre gone but for shreds, the rim on the
  road). The car sinks and leans onto a popped corner as it would sit.
  Every rim and tyre works with every body. The export says, for each
  wheel, how far its tyre can rise before it meets the body and before
  it meets the interior (`room`, `roomInside`), so a game keeps its
  suspension inside the car (the Kei Truck's rear wheels have 12 cm under
  its flat bed).
  **Blood**: **None**, **Light**, **Medium**, **Heavy**, **All over** or
  **Drenched all over** blood on the
  outside of the car, on every body and every part, kit parts and
  damaged parts too. Light is a few drops and a splat or two on the nose
  and bonnet; medium adds a splat on the nose, runs down the front and a
  windscreen smeared by the wipers; heavy drenches the front, with runs
  down every panel and spray along the sills. It is thickest at the
  front and thins toward the back in those three; All over and Drenched
  put it on every side, the roof, the flanks, the back and underneath
  (a car that rolled, or a fight between cars). Randomising the car leaves it as it
  is. Every exported car carries every level, so a game can switch
  it during play, on a clean car too (EXPORTS.md, Cars: Blood). Bloody
  tyre marks for the ground are under Skid marks.
  **Mud**: **None**, **Light** (spray behind the wheels), **Medium**
  (halfway up the sides, the nose and the tail), **Heavy** (thick up to
  the windows) or **Caked** (over the whole car, the paint showing in
  patches). From Medium the windscreen is wiped so the driver can see.
  **Bullet holes**: **None**, **Stray shots**, **Bursts** (short ones from
  an automatic, thick in the middle), **Raked** (a line along the car),
  **Buckshot** (nine small holes a shot, close up or spread out), **Heavy
  gun** (a few great torn holes) or **Riddled** (all over). Paint and
  metal tear back round a hole; glass crushes white and cracks.
  **Paint splatter**: **None**, **A few splats**, **Through a barrel** (the
  front drenched and blown back, the windscreen wiped), **Down the left
  side** or **right side** (a bucketful, dripping), **A row of barrels**
  (four colours run together) or **Covered**. **Splattered paint** picks its
  colour (not for the row of barrels, which has its own).
  **Frost and snow**: **None**, **Frosted** (rime on the roof and bonnet,
  frost creeping in from the edges of the glass), **Iced over** (ice right
  across the windscreen and windows, streaks down the panels), **Snowed
  on** (snow on everything that faces up, the windscreen wiped) or **Deep
  snow** (thick on top, blown up the sides, the windows packed).
  Blood, mud, paint, snow and bullet holes are rows on the page **Blood,
  mud, paint & snow** and can all be on at once, with any damage. All of them are in
  every exported car, for a game to switch or to put on one part only
  (EXPORTS.md, Cars: Mud, paint, snow and bullet holes).
- **Blood inside** and **Mud inside** (the interior's condition page, under
  the condition): the inside's own, whatever the outside is like, so a
  clean car can have a bloody cabin. Blood inside: **None**, **Spots**,
  **Splattered** or **Soaked**, with hand prints on the glass. Mud inside:
  **None**, **Muddy boots** or **Tracked in**. Both go on any interior at
  any condition, and every exported car carries every level (EXPORTS.md,
  Cars: Blood and mud inside).

**Night preview** (an on/off row): the scene goes dark and the lamps and
glow light up. The smoke, dust and water of the car's feelings and moves
go dark with the scene; their fire and sparks stay bright.

Camera shots: Whole car, Side, Left side (the left-hand parts' damage),
Front, Back, Wheel, Cabin, Engine bay, Underside.

Saving: Asset Locker Presets (kind `car`). Export: `.glb` (everything shut,
lights off) and `.png`. The `.glb` also holds, hidden, what the creator
shows only now and then, so a game or Clip Studio can switch it the same
way: the engine bay under the bonnet, every lamp's lit look and the
underglow's light. It carries the car's game data too: seats, drivetrain,
engine, weight, every lamp's place and colour, the glow, the livery, and
each wheel's size and whether it is driven (EXPORTS.md, Cars). Every
`.glb` also holds every damage stage of every part (the car's own
stages shown, the rest hidden), so a game can damage each part on its
own as the car takes hits (EXPORTS.md, Cars: Damage), and every wheel
flat and on its bare rim, hidden, with how far each corner sinks, plus
the rim-scrape sparks: each strength seen from the side and end on, and
how a game stands them at the rim's contact with the road so they spray
from the rim whichever side the camera is on (EXPORTS.md, Cars: Tyres).
It also says where fires sit on the car: the engine (on a van with the
engine under the cab, the lines along the foot of the body where it
escapes), the dash, the front, the fuel tank's side and back leaks with
the way the gas jet points, the cabin floor, every window and every
wheel arch, so a game can set any of the Effects screen's fires on any
car (EXPORTS.md, Cars: Fire seats). The same way it says where the racing
effects go: the bonnet (or, on a van with the engine under the cab, its
grille), every exhaust tip and which way it points (none on an electric
car), the road under the engine, each tyre's patch on the road, the low
edges that scrape (the front lip, the back valance, both sills, the skid
plate when fitted) and the middle of the car for a wreck (EXPORTS.md,
Cars: Racing seats). And the pieces a wreck throws: mirrors, lamps,
bumpers, bonnet, boot, doors and wheels, each its own nodes with a rough
mass, its middle, the way it flies and what debris it sheds (EXPORTS.md,
Cars: Parts that come off; with Damage stages off only the wheels). For a game that
does not need that, turn **Damage stages in .glb** off in the menu's
Save page (also in Settings, Exports): the file then holds only the
stages and tyres the car is set to, and a car in good condition is about a quarter
of the size (about 0.35 MB instead of 1.3). It is on by default. Cars
can also star in posters.

---

## 10. Item Creator

Makes small game items that a game needs many versions of.

Pick the **Family** on the first page. Ready now: **Potions & drinks, Keys,
Coins, Gems, Books, Boxes, Spiky balls, Orbs, Mushrooms, Desk toys, Chests,
Healing & cures, Repairs & supplies, Key items, Scrap, Monster drops, Materials & valuables, Charms & trinkets,
Ammunition.**
Coming later (shown as a note): Accessories, Food, Bags.

Each family has its own categories:

- Every ready-made item, kind and part by name: `catalogue/items.md` (a sake
  bottle, a stoneware jug, a tubular key, a marquise gem, a grimoire, a
  diary, a pizza slice box, a mace head, a cannonball...).
- **Potions & drinks:** Type (shape, size, neck, material, cap), Liquid
  (the liquid, Magic smoke, Floaties such as orbitz or boba; **Shake it**
  makes them move), Label (label and colours), Chill (dry, condensation or frosted),
  Extra (a carrier, such as a 12-pack carton).
- **Keys:** Type, Bow (the head: rings, heart, crown, house keys...), Stem,
  Bit (each cut pattern is its own key), Metal, Extra (key ring, tag, charm,
  fob, keycard).
- **Coins:** Type, Shape, Faces (Front, Back, Colours), Material, Extra.
  Includes POG milk caps and slammers.
- **Gems:** Type, Cut (round brilliant, emerald, princess, pear, heart,
  cabochon, raw crystal cluster...), Colour, Setting.
- **Books:** Type, Size, Cover (material, colourway, layout, lettering),
  Title (type one or **Make one up**), Spine, Pages (page edges, and
  **Read**), Extras (corners, closure, ribbon, obi band, tabs, clear cover,
  stickers and library labels). Notes explain which books take which extras.
- **Boxes:** Type, Size, State (closed, taped, half open, open), Contents
  (shown when open), Material and colourway, Markings (print, label,
  marker).
- **Spiky balls:** Type (from a 10 cm toy to a metre-wide sea mine), Ball,
  Spikes, Finish (wear scuffs plastic, rusts iron), Fitting (a game is told
  what it is for: toy, bomb, grenade, mine...).
- **Orbs:** Type (from a bead to a crystal ball), Shape, Pattern, Sparkle,
  Material, Extras (a stand, how many).
- **Mushrooms:** Type (kind: round cap, flat, bell, tall cone, umbrella,
  wavy, funnel, honeycomb head, puffball, cups, shelf fans, coral, shaggy
  spines, jelly, earthstar, fingers), Shape, Cap (pattern, drips and eyes),
  Underside (gills, pores, ridges, teeth or smooth; a net veil), Stem (stem and ring), Colour
  (colourway, glow), How many (a group).
- **Desk toys:** Type (the kind: the **Ray gun vape**, lying on its side,
  for a desk or a shelf), Colour (its colourway: Y2K pearl, Candy,
  Gunmetal, Steel). A desk toy is for show, not for use: it is not a
  weapon or a vape wand, and its game data says so (`use` decor,
  `usable` false, `colourway`, `restsOn` side, `lengthMm`).
- **Chests:** Type (the kind: **Treasure chest**, **Trunk** with handles at
  the ends, small **Coffer**, slatted **Crate**, **Barrel** or steel drum),
  Shape (domed or flat lid, width, height, depth), State (Lid: closed, ajar
  or open; Inside: empty, gold coins, or gold and gems, and the lining's
  colour), Material (Body: wood, old wood, painted wood with chips, riveted
  steel; wear; Colourway: Pirate Oak, Grape Soda, Mall Teal, Hot Pink Iron,
  Arcade Night, Driftwood, Mustard Rust, Console Putty), Trim (metal straps,
  corners or both, a barrel's hoops; forged iron, polished or rusty; Lock:
  keyhole plate or padlock). Wood and metal are the owner's photo textures.
  In the export the lid is its own node standing on its hinge, built shut
  and turned by the state; the game data gives `lid` (`pivot`, `axis`,
  `angleDeg` now, `angles` for closed/ajar/open, `openAngleDeg`), `lock`
  (kind, `padlock` node a game can take off, `keyhole` point), `loot`
  (`loot` node, `point`, `room` min/max, `shape` box or round),
  `contents`, `state`, and the points `lootSpot`, `front`, `keyhole`.
- **Plain items** are things a game needs one or two models of, so they
  have only two pages: Type (the **Kind**) and Colour (its **Colourway**
  and a **Wear** slider from new to well used: scuffs, grime, chipped
  paint, rust, stains). A colourway marked clear has a see-through shell
  with what is inside modelled. Each exports with its `kind`, a `use`
  hint, `colourway`, `clear`, `wear`, `restsOn` and where a hand holds it.
  - **Food:** Slice of toast, Toast with a bite taken; each plain,
    buttered or with strawberry jam, from pale to dark. A game can lay it
    on something, put it in a hand, or have any character hold it in the
    mouth: every character's file has a place for that on the lips, and
    the face to show with it.
  - **Healing & cures:** Pill bottle, Capsule, Blister pack, Bandage roll,
    First-aid kit (a carry case), First-aid pouch, Syringe, Auto-injector,
    Ointment tube, Salve tin, Antidote vial, Ampoule.
  - **Repairs & supplies:** Toolbox, Wrench, Repair kit (clear lids show
    the patches, glue and tool inside), Fuel can, Oil bottle, Oil can,
    Car battery, Battery cell, Box of bullets, Shotgun shell, Rifle round,
    Ammo belt, Rocket, Flashlight (clear ones show the cells), Spray can
    (its label is blank, for a game to print on). Brass and copper tarnish instead of rusting.
  - **Key items:** Folded map, Sealed letter, Photograph, ID card,
    Keycard, Hand radio, Hand-held computer, Opened letter, Tied parcel,
    Wanted notice, Rolled notice, Train ticket, Bus ticket, Mobile phone,
    Flip phone (both with clear colourways), and five
    things the Room Creator has too, the same models: Pager, Cassette
    player, Disposable camera, Handheld game, Tall handheld game (each
    with clear colourways). Both notices
    have a **Picture** row for the face on them (Bandit, Punk, Long hair,
    Beast, Robot, Nobody knows). The Photograph has one more
    row, **Picture** (City at dusk, Beach, Desert road, Two friends,
    House, Not developed); its colourways tone the picture (yellowed,
    sepia, cool). A game can put its own picture on an exported photo.
    Clear keycards, radios and computers show the coil, board and cells
    inside.
  - **Scrap** (to collect or sell): Gear, Double gear, Pipe piece, Wire
    coil, Circuit board, Bent metal plate, Screws and bolts, Old piston,
    Spark plug, Headlamp, Hubcap, Coil spring, Fan belt, Carburettor,
    Dented blank plate. Colourways are the metal or its paint (steel,
    brass, rusty iron, machine colours); the car parts come rusty,
    cleaned and tuned. Wear adds rust, tarnish and chips.
  - **Monster drops** (what monsters leave behind): Fang, Claw, Bone,
    Rolled pelt, Bat wing, Slime in a jar, Slime jelly (a see-through
    blob), Spider silk, Venom sac, Shell plate, Stinger, Spore pouch,
    Feather, Scale, Machine eye. Each exports which kinds of monster
    might drop it.
  - **Materials & valuables** (to craft with or sell): Ore lump and Ingot
    (iron, copper, silver, gold, star metal), Bolt of cloth, Leather roll,
    Wood bundle, Rope coil; Statuette, Goblet, Crown, Coin pouch, Pearl in
    its shell, Pocket watch, Music box, Camera (also clear), Rare trading
    card, Gold record.
  - **Charms & trinkets** (things a character equips that are not clothes
    or weapons): Ring, Amulet, Lucky dice, Badge, Wristband, Power chip
    (also clear), Sticker, Dog tags. One shape each, many colourways; each
    exports where it might be worn.
  - **Ammunition** (for the Weapon Creator's guns): the pistol's, the
    revolver's and the machine gun's round, each one's spent case (and the
    rifle's and the shotgun's), a bare lead bullet, buckshot; the pistol
    and machine gun magazines, the energy cell and the speed loader, each
    full and empty; a holder of six shells; card boxes of rounds and of
    shells, a metal case, a plastic case and a plank crate, each shut and
    open; piles of brass, shells, bullets and live rounds. Each tells a
    game which gun it fits, how many rounds it holds and which model it
    swaps with.
  - **Grenades & mines:** to throw, a stick grenade, a smoke grenade (its
    band is the colour of its smoke) and an energy grenade; to put down, a
    step mine, a mine on legs set off by a wire and a beam mine that
    sticks to walls. The pin, lever, plate and light are separate pieces a
    game can move. (A round grenade with a pin and a sea mine are under
    Spike balls.)
  - **Pickups:** things to walk over and grab in a first person game.
    Health: a canister with a lit heart (a little) and a big case (a
    lot). Armor: a helmet, a chest plate and a vest, from a little to a
    lot. Ammo: a bag with something for every gun. Power-ups: a
    four-finger ring (hits harder), a winged high-top (faster),
    wraparound shades (unseen), a shield medallion (nothing hurts) and a
    fat flame badge (bombs and blasts reach further), which lies flat so it
    reads from straight above.
    Each one's light is a piece of its own. Those eleven go with the anime
    characters. Eleven more are made for the realistic ones, real things
    painted the way their clothes are. Health: a trauma pouch (a little)
    and a medic bag (a lot). Armor: a combat helmet, a bare armor plate
    and a plate carrier, from a little to a lot. Ammo: a carton of rounds
    and an open ammo can. Power-ups: an adrenaline kit (faster), armor
    piercing rounds (hits harder), a rolled camouflage net (unseen) and
    a ballistic shield (nothing hurts). Any of them works with
    any character: the export only notes who each was made for. The first-aid kits,
    bandages, magazines and ammunition boxes of the other families tell a
    game they are pickups too. How much each gives, whether it floats,
    turns or comes back is the game's.
  - Every plain item also exports a **suggestion** a game may ignore: what
    it is for (use, material, valuable, equip, key item), how rare (1 to
    5) and which monsters might drop it. Prices and effects are the
    game's.

**Read and write (books):** opens the book on two facing pages. The d-pad
moves between pages; LB/RB turn a whole spread; A writes on the page; Y adds
a blank page; X removes one; B or Start closes. Touch: tap to pick, tap
again to write, swipe to turn. Each change can be undone.

Saving: Asset Locker Presets (kind `item`). Export: `.glb` plus
`<name>.item.json` (game data). **Make inventory icon** saves a small menu
picture to the Locker's Pictures. Every item has its own icon angle: long
thin things (a wrench, a syringe, a key) lie corner to corner, flat ones
(cards, maps, records) are seen face on, so they still read when a game
draws them 32 pixels wide. The angle is in the exported game data too.

Saved items can be placed in rooms (section 11).

---

## 11. Room Creator

Builds rooms, yards and big spaces, fills them with objects, and gives the
objects logic (a lamp that switches, a door that locks, a chest with things
inside). A character can walk around in it.

Categories: **Room, Terrain, Openings, Objects, Platforms, Buildings, Surroundings, Place, Logic, Battle, Spots.**

### Room

- **Width, Depth**: from 3 m up to 40 m indoors, up to 3072 m (32 of
  a world's 96 m tiles) outdoors. A press is half a metre up to 100 m, then
  8 m, 16 m past 200 m and 32 m past 500 m. Any size can be typed, in
  metres: A with a controller (it opens a small box of figures), Enter on a
  keyboard, or the little keyboard button beside the bar with a finger. Up
  to 100 m a side is one area; bigger is a world, and may hold more of
  everything (streets, buildings, objects...) the more ground it has. Past
  200 m the 3D view (and walk mode) shows it a square at a time: first all of
  it roughly (its land, roads and buildings as plain shapes), then, round the
  cursor or the building you are changing, as it really is, and the rest as
  a game shows it from far off (*Export in tiles*). After a change only the
  squares it reaches are built again, the one you are at first; the old ones
  stay until then. Move the cursor to see another place close to.
- **Height** (indoors): 2.2 m to 30 m (a tower's hall).
- **Look**: Normal or Realistic, for the whole room or area, indoors or
  out. **Normal** is the bright painted look every room was made in.
  **Realistic** is for the non-anime characters: the very same room and
  things in worn wood, faded paint, dirty metal and concrete, with the
  photo textures on them and soft
  shade where things meet; drums, plates and stools are rounder. Posters
  become landscapes; stickers, skateboard decks, graffiti and what is
  painted on lockers and machines keep their own drawings, as real vinyl
  or paint a little faded and scuffed; packets, cans and signs are clean
  print; food, toys and tools keep their colours. Item
  Creator items and cars standing in the room follow it too, in calmer
  paint. Nothing moves and nothing is lost: switch back
  at any time and the room is exactly as it was. The Objects pictures and
  the thing in hand show in the room's look too. It is saved with the
  room and is in its exported `.glb`; to give a game both, export the
  room once in each look.
- **Space**: Indoors, Walled yard or Outdoors. What the other one has no place for
  goes (windows and ceiling lamps outdoors; streets, buildings and the
  terrain indoors). Whenever a choice takes something of yours away, the
  screen names it, and undo brings it all back.
  - **Walled yard** is a room under the open sky: a castle yard, a prison
    yard, an arena. No ceiling, walls from 2.2 m up to 30 m (**Height**) in
    any wall look, thick enough to have a top to stand on, and the same
    **Time of day**, **Sky**, **Horizon** and **Sun glow** as outdoors.
    Doors, windows, pits, pools, decks and stairs work as in any room; a
    deck may stand as high as the walls. Rough or crumbled walls too.
    Load > Ready-made has the **Castle yard**. Use this when 2 m of fence
    is not high enough.
  - Outdoors has no ceiling or windows. It has a **Fence** (None, 0.6 m,
    1 m, 1.5 m, 2 m; doors in a fence are gateways), a **Sky** (Clear day,
    Overcast, Sunset, Dusk, Night) and **Ground**.
  - **Horizon** fades the sky to another colour low down (Same: one colour;
    Haze, Gold, Peach, Lilac, Teal, Ink); far land fades into that colour
    too. With a horizon, **Sun glow** (None, Soft, Strong, Pink) puts a
    glow low in the sky, and **Glow side** (Back, Right, Front, Left) says
    where. Both renderers (normal and Gentle) draw it, and it is saved and
    exported with the area.
  - **Snow** (None, Dusting, Snowy, Deep) turns the whole area wintry, for
    a snowy mountain town. Snow settles on everything that faces up and is
    open to the sky: roofs, ledges, awnings, sills, bins, benches, rocks,
    bushes and trees, as a white cap that follows the thing's top and
    rounds over its edges (deeper on a roof, a thin line on a rail).
    Anything under cover stays bare: the bench in a bus shelter, the
    pavement under an awning, lower boughs under upper ones. Thin pieces
    (palm fronds, leaves, petals, a starfish) get a lump along the middle
    and keep their colour at the edges and tips; pines keep full white
    caps on their boughs. Flat covers on the ground (towels, blankets)
    stay as they are. Icicles hang along buildings' eaves where there is
    open air below. The ground turns snowy (a dusting lets the ground
    show through in patches; deep covers it, a bank's side shows more),
    roads turn to grey slush along their lanes with dark tyre tracks and
    white banks pushed to the kerbs, brick, siding and log walls frost in
    their joints, and road paint goes under the slush. A snowy night stays
    light: the snow throws back a cool blue-white light while lit windows
    glow warm against it. With **None** everything is exactly as before.
    It all works for anything added later too, and it is all in the
    exported `.glb`: each cap is a child part `<part>_snow` (material
    `tex:snow`, extras `snow: true`), icicles `<part>_icicles` (material
    `tex:ice`), the slushy road `street:slush`, and the level is in the
    saved design (`snow`). Indoors there is never snow.
- **Floor / Ground, Walls / Fence look, Ceiling**: finishes, including photo
  textures.
- **Inside view (the ceiling shows)**.
- **Floor plan**: **Shape the floor** lets you take cells out to make an L, a
  T or a courtyard (the d-pad moves over the grid, A takes floor out or puts
  it back, B is done). "Make the whole grid floor" undoes it.
- **Ground patches** (outdoors, up to 24): another ground over part of the
  area (dirt, sand...), with place, size, a slope and a rise. A step of
  0.25 m can be walked up; higher is a ledge.
- **Paths** (outdoors, up to 12): a strip of ground through points; add
  points to turn corners. Switch on **A shortcut** to export it as a way
  off the roads for a game's cars (EXPORTS.md, Ramps, closed roads and
  shortcuts): where it leaves the road and rejoins it, how much longer or
  shorter it is than the road between, and what stands in its way in
  order (fence panels, closed roads, things that break, a building with
  the wall sections that break where it goes in and out). Lay it through
  a fence, a lot or a building whose walls break (**Walls that break**)
  for a smash-through; one through walls that don't break is marked.
- **Ramps and road blocks** (outdoor objects, groups Stunts and
  Roadblock, placed like any object): a **Plank ramp** on trestles, a
  **Dirt kicker**, a **Steel loading ramp** and a **Half-built road
  end**, each turned to face the way a car leaves it; and the road
  blocks a closure is made of (**Road-works barrier**, **Builder's
  hoarding**, **Stacked crates**), placed on their own anywhere. Each
  ramp exports its jump data: its foot and lip, the lip's height, its
  angle and width, and where a car leaving it lands at 29 to 108 km/h,
  marked where that is on a building or past the area's edge. Ramps and
  road blocks break in states too (a plank ramp cracks and collapses, a
  steel ramp bends), and their loose chunks are their own objects.
- **Streets** (outdoors, up to 12): a road with a kerb and a raised
  pavement on each side, laid on the land (up and down hills too, see
  "Man-made ground stays straight" below). Add
  points to turn corners; run one street into another for a T-junction or
  a crossroads: they join with rounded kerbs, and zebra crossings are
  painted where one meets another. Each street has:
  - **Style**: Town (blue-black asphalt, warm slab pavements, a yellow
    centre line) or Plain (grey asphalt, concrete pavements, white lines).
    Where streets of the two styles meet, each one's asphalt and
    pavement run to a clean line between them. Painted lines are laid
    into the road (not on top of it): in the export a game takes the
    road and its lines together as the road (EXPORTS.md, Streets).
  - **Centre line**: none, dashed, solid or double. **Edge lines** on or
    off. **Zebra crossings at junctions** on or off. Lines stop at
    junctions, corners and the street's ends.
  - **Road width** (3 m to 36 m: all its lanes and the median; real
    lanes are 3-3.5 m each, so a two-lane street is 6-7 m), **Pavement
    width** (none to 5 m; real ones are 2-3 m) and **Kerb height** (flush
    to 25 cm). Things put on a pavement (or a median) stand on it, at the
    kerb's height.
  - **Lanes** (the open-world road system): **Road type** sets them in
    one go (Two-lane street, One-way street, Four-lane road, Six-lane
    road, Divided highway with 4, 6 or 8 lanes). Or set **Lanes the way
    it runs** and **Lanes the other way** (0 to 4 each; none the other
    way is a one-way road, its lanes centred on its line), **Lane width**
    (2.5 m to 3.75 m; the kei cars, 1.475 m wide, look right in 3-3.5 m
    lanes), and a **Median** (none to 8 m: a raised, kerbed strip between
    the two ways, paved like the pavements). The road's width follows.
    Lane lines are painted between lanes going the same way (dashed,
    longer gaps on a highway); with **Edge lines** on, a median gets a
    line along each side in the centre line's colour.
  - **Traffic keeps to the** right or left, and **Speed class**
    (Residential 30, Town 50, Main road 70, Highway 100 km/h; by default
    from its lanes: a median with two or more lanes a way is a highway,
    two or more lanes a way a main road, else a town street). Both are
    for a game's traffic (see EXPORTS.md "Roads and traffic").
  - **Laid**: **Through points** (as below) or **In pieces (straights
    and curves)**: a start (**Start across**, **Start back to front**,
    **Start heading** in 15° steps) and pieces laid end to end, each
    starting exactly where the last one ends, so they always snap
    together. Each piece is a **Straight** (**Length** 2-100 m) or a
    **Curve** (**Turn**, left − or right +, up to 180°, and **Radius** to
    the road's middle; a curve too tight for a wide road is widened so
    its inside edge stays 3 m from the curve's middle). A piece can
    change the road by its end: **Lanes the way it runs, by its end**,
    **Lanes the other way, by its end** and **Median by its end** ("as
    before" leaves them): the road widens or narrows smoothly along the
    piece, a new lane opening from the edge or an outer lane merging away
    (lane lines start and stop where a lane is full width). **Add a
    straight**, **Add a curve right**, **Add a curve left**, **Remove
    this piece**. Switching to pieces turns the first stretch into one
    straight; switching back keeps the start and the end. A note shows
    when a road runs past the area's edge (its road is cut off there).
    End a road on the area's edge to join it to the next area's road.
    The sample **Road network** has a divided highway that gains a lane
    each way, curves and drops it again, a four-lane road that curves
    and narrows into a T with a town street.
  - **Ramps and bridges** (pieces): each piece has a **Climb** (up to
    its length × about 0.14; below 0 it falls) and **Under it**: **The
    land** (built up into an embankment under a climbing road, cut away
    into a cutting under a falling one) or **A bridge: a deck on piers**
    (a concrete deck with low parapets and square piers; the land and any
    road under it are left as they are, and traffic over and under it
    never meets). A run of climbing pieces climbs smoothly as one ramp.
    A road with a bridge has **Its bridges**: **Plain bridge**, or
    **Viaduct: round piers, solid barriers** for a long one: a deeper
    deck on round piers up to 24 m apart (they move aside for roads
    below), **Lamps in its barriers**, **Lamps under its deck** (over
    any road that passes below), their colour, and on or off (a time of
    day switches them with every other light).
    For an overpass: climb (about 4.5 m over 35 m), a bridge piece
    across the road under it, then fall; or let the road under it fall
    into a cutting so the climb can be shorter. A bridge too low over a
    road (under 4 m clear) or over 30 m without a pier is marked in the
    export.
  - **Banked curves** (pieces): a curve has a **Bank** (0 to 12 degrees:
    it leans into its turn, the outside higher) and, once banked, **Bank
    eases in and out over** (5 to 40 m, 15 to start with). The land,
    pavements, guardrails and a bridge under it lean with it, uphill or
    down. Two curves the same way stay banked between them; a right then a
    left goes level in between. About 4 degrees suits a fast road, 8 to 12
    a race track. On short curves the lean takes up to half the curve to
    come in: make the curve longer or the ease shorter for the full bank.
  - **Hairpins** (pieces): a curve with **Turn** 180, **Radius** 15, a
    **Bank** of 6 to 12 and a **Climb** folds a road back above itself.
    An area without a terrain gets one by itself as soon as a road climbs,
    banks or tunnels.
  - **Forks** (a road laid in pieces): under **Starts**, **Fork: splits
    off** another road or **Fork: runs into** it. The two are one road at
    first, then part at a small angle, so both sides are taken at speed.
    Choose the side and where along the other road; give both the same
    lanes and let the first piece curve away (a **Radius** of 100 to 200).
    Curve the other road the opposite way there for a true Y. Up on a
    bridge or a viaduct, make both roads' pieces bridges there.
  - **Crests and jumps** (pieces): under **Hump**, a crest makes cars go
    light, or fly at speed; a jump has a kicker and a long landing (the way
    the road is laid, or **the way back**). **How high** goes up to 6 m; a
    longer piece allows a higher one. The road is whole all along, so slow
    traffic drives over. Give the piece a **Climb** below 0 to land lower
    and hang longer. A 5 m jump 80 m long flies about 45 m at 90 km/h. Put
    a straight after it to land on.
  - **Mountain roads** (pieces): under **Under it**, **A mountain road: cut
    into the hill, a drop below** cuts the piece into the hillside it runs
    through: rock close on the higher side, a guardrail and a steep slope
    on the lower one, solid all the way down, so a car can go over the edge
    and land on the road below. Choose rock, a retaining wall or steep
    earth for either side, how steep the drop is, the rail on or off and
    the rock's colour. With no hill there, **Raise a hill beside it** makes
    one, left or right, as high as you like, and a road that climbs on flat
    land (its pieces' **Climb**) gets its own slopes; fold it back beside
    itself with a tight curve for legs above one another. The next piece
    you make a mountain road starts with the same choices.
  - **Paint and murals on a road's wall**: a mountain road piece with a
    retaining wall has **The wall's paint** (bare concrete, or any colour).
    On the street itself, **Paint a mural on its wall** puts a picture on
    the longest bare stretch; then choose the picture (graffiti ZAP, BAM,
    NEO and SK8, a skater, a city, cats, flames, bolts, stars, giant
    stickers, dripping paint), its colours, a coat of paint behind it, where
    it starts, how long and high it is, how far off the road, and the side.
    Up to 16 a street. It follows the wall round a hairpin and up a climb,
    and stops under the wall's top. On a wall that holds the road up it
    faces down, for the leg below. At speed 10 to 20 m long and 4 to 6 m
    high reads best; the outside of a hairpin is where a driver sees one
    longest.
  - **Tunnels** (pieces): under **Under it**, **In a tunnel: the land
    closed over it**. Any piece can be in one, straight or curved, level,
    climbing or banked, with one lane or eight; tunnel pieces after one
    another are one tunnel. A hill that is there stays whole over it; flat
    land is raised into one over it. Lamps run along its roof, lit by day
    too, with daylight fading in from its mouths. For the whole street:
    **Tunnel mouths** (**Concrete**, with a lit line round the arch, or
    **Cut rock**) and **Tunnel lamps** (**Amber**, **White**, **Green**,
    **Blue**, **Pink**). A tunnel that runs out at the area's edge has no
    mouth there: the next area's tunnel goes on from it. Join other
    streets to it outside the tunnel. Anything standing on the land over
    it stands on top of the hill.
  - **Starts** (pieces): **From its own start**, or **Off-ramp of** /
    **On-ramp to** another street: a slip road. It starts beside that
    road's outermost lane (**Side**: right or left of the way that road
    is laid; **Where along it**) and widens out of it over its first
    12 m (quickly: a full lane beside it soon after, like a real ramp's),
    its edge lines following it out. An off-ramp is laid the way that side's traffic goes; an
    on-ramp is laid back from where it joins (its traffic drives towards
    the road and merges in). All its lanes run one way. Lay its pieces
    (and their climb) to where it meets the other road; a slip road
    meeting a road at another height is marked in the export.
    **Runs beside that road first** (0 to 80 m) keeps it against the
    road for that far, round a curve, up a climb, leaning with a bank and
    over a bridge, before it goes its own way: for a slip road that leaves
    on a curve (it is set to 20 m for you there) or next to a bridge.
    The sample **Interchange** has a divided highway in a cutting, a
    two-lane road crossing over it on a bridge and four slip roads
    joining them.
  - **Add a roundabout**: a one-lane ring (28 m across its middle line,
    a 4 m lane, wider than a street's so long cars get round, pavements
    both sides) in the middle of the area, laid
    as two half-circle pieces, so its size and lanes change like any
    road in pieces. Traffic goes one way round it (the island on the
    drivers' left for right-hand traffic). End a road on its road and it
    joins it: the road stops at the ring's outer edge, its corners
    rounded, and the island keeps its own shape.
  - **Guardrails**: **None**, **Both sides**, **Left side** or **Right
    side** (of the way it is laid): a steel W-beam on posts out past the
    pavement (or the road's edge on a road without one), up its ramps and
    over its bridges (the bridge widens to hold it), stopping where
    another road meets it. Round a curve its lengths meet corner to
    corner, with no gap between them.
    In a game the rail breaks: every 4 metres of it is its own section in
    the exported file, and the bent, torn and snapped pieces that go in
    its place come with it (a bridge's concrete wall behind it breaks
    too, so a car can go right over the edge).
  - **Add a gap in its rails** (a road with guardrails or a bridge)
    leaves a piece of its edge open, with no rail there and no wall
    on a bridge, to jump or fall through. Set where it starts, how long
    it is and which side it is on; **Close gap** fills it again.
  - **Line it with street lamps / lantern posts / utility poles /
    bollards / hydrants**: sets them along both sides of the street in
    one go, at a sensible spacing, near the kerb on a pavement (or out
    past the guardrail), each facing the road; none where another road
    meets it, on a bridge or where something already stands. They are
    ordinary objects: move, recolour or remove any of them after. Lamps
    are switched on, so they light at night: in the Creator, and in the
    exported .glb of a dusk or night area, where each lamp's pool of
    light is baked onto the road, pavement and everything near it, in
    its colour and reach (any light that is on, in any outdoor area; a
    day area's export has none).
  - **Fence along it**: **None**, **Picket fence**, **Farm fence**,
    **Steel bar fence** or **Chain-link fence**, then **Fence on** (both sides, left or right
    of the way it is laid) and **Fence colours**. Panels line it past
    the pavement (or the guardrail), facing the road, following its
    curves and hills with their posts upright, stopping where another
    road meets it, on bridges and at buildings. They break: each panel
    is exported whole in every state (intact, leaning, broken through
    with jagged stubs, smashed flat, and leaning or flat the other way)
    and as chunks (posts, sections, rails, gate leaves) with their
    weights, for a game to throw (EXPORTS.md, Fences that break).
  - **Closed off**: **No**, **Road works** (barriers end to end across
    it, with a row of cones on each side), **Builder's hoarding**
    (plywood panels on posts), **Chain-link fence** (with **A gate in
    it**: a double gate in the middle) or **Stacked crates**, then
    **Closed where along it** (0-100% of its length) and **Closure
    colours**. It stands across the whole road from kerb to kerb, for a
    car to smash through: every piece is exported whole in each of its
    states (intact, damaged, broken: a car-wide gap) and as chunks with
    their weights (EXPORTS.md, Ramps, closed roads and shortcuts).
  - Bridges are cast concrete: the concrete photo tile on the deck's
    faces, parapets and piers, lighter on the tops, darker on the edge
    beam and underside.
  - The sample **Town streets** has a roundabout with four roads joining
    it, guardrails, shops on paved lots, lamps, poles, signs, a post box,
    a bus shelter and roadworks.
  - **After rain** (Room page, an outdoor area with streets, not under
    snow): Dry, Damp or Wet, puddles. Wet, every street's road, pavement,
    kerb and painted lines turn darker, a touch deeper in colour, with a
    few small glints, and puddles show: along the kerbs (the gutters),
    in the low points of a road's dips, in potholes on plain roads, on
    wide pavements and on the paved lots in front of buildings. They are
    worked out from the streets and buildings, the same each time. Each
    puddle shows the sky, darker at its rim, and takes the colour of the
    lights near it: lamps that are on, lit shop fronts and windows,
    glowing signs and screens, any object that glows (an arcade cabinet's
    pink glow makes a pink puddle in front of it), strongest at night.
    It is baked into the puddle's colours: no real reflections, the PS1
    look. Wet roads also shine: a thin film over every street, faint
    seen from above and full when you look low along the road, showing
    the sky's sheen by day and, at night, a long streak of each lamp's,
    lit window's, shop front's and sign's own colour drawn down the
    road. Each puddle has its own mirror inside it, dark from above. The
    export always holds both looks, every puddle and the shine, so a game
    can make it rain without a second file; a game that wants no shine
    just leaves the shine pieces hidden (see EXPORTS.md, `weather`).
  - **Time of day** (Room page, outdoors): None, Dawn, Day, Dusk or
    Night. Picking one sets the sky (its colour, the horizon and a low
    sun glow: east at dawn, west at dusk), the light (pinker at dawn,
    orange at dusk, blue at night) and switches every lamp, light and
    building's windows on at dawn, dusk and night and off by day, so the
    lamps' pools and the puddles' tints follow. Changing the sky, horizon
    or glow by hand afterwards sets it back to None. An area set to a
    time exports all four: its .glb at the time picked and the other
    three beside it (`<name>.dawn.glb`, `.day.glb`, `.dusk.glb`,
    `.night.glb`), the same meshes in each so a game can blend between
    them while its own clock runs (see EXPORTS.md). Whether lamps are
    still on at dawn is left to the game: dawn comes both ways, with
    them on and with them off (`.dawn.lightsoff.glb`). Each file also says
    what light a game puts on the cars, people and items it adds, so
    nothing glows at night (its tint, its strength, and where the sun or
    moon shines from).
- **Race tracks** (outdoors, up to 4; the Track kit): **Add a track** lays
  a small oval in the middle of the area. A track is pieces laid end to
  end from its start line; each piece starts where the last one ends.
  - **Surface**: any ground (the town streets' road by default; **Road
    look** picks the town or plain streets' road in one go), so a track
    can be asphalt, dirt, sand, grass, gravel or snow. Under snow an
    asphalt track goes to slush.
  - **Width** (4 m to 20 m), **Kerbs on the curves** (red and white,
    blue and white or none), **Left side** / **Right side** barriers
    (guardrail, concrete wall, tyre wall, wooden fence, marker posts or
    none), **Edge lines**, **Chevron boards on the curves** (on each
    curve's outside, facing the cars coming, pointing the way it turns).
    In a game the guardrails, concrete walls and wooden fences break a
    piece at a time, as a road's guardrails do: the exported file has
    every piece and what is left of it (a concrete wall is pushed back,
    then knocked loose).
  - **Start/finish gantry** over the start line (5 m clear, taller than
    every car) with a **Banner**: Racing stripes, Chequered, Sunburst or
    Zigzag (our own patterns, no words).
  - **A loop (laps)** with **Laps**, or a stage from a start to a finish;
    **Start grid** (none to 16 cars, two abreast); **Start across**,
    **Start back to front** and **Start heading** move and turn it.
  - Each piece: **Kind** (straight, curve or jump), a curve's **Turn**
    (left − or right +, up to 180°), **Radius** (6-300 m) and **Banking**
    (up to 30°, its outside up; a curve too short for that much at its
    width banks less, and a note says so), a straight's **Length** (up to 200 m;
    a jump's up to 60 m), a
    **Rise** (up or down, at most 12° at its steepest), a jump's **Kicker
    height** (up to 4.2 m on the longest; a short jump's kicker is
    lower, so no car scrapes its nose), **Width at its end** (it tapers along the piece), **Boost
    pad** (never on the start grid: a pad there is left out and a note
    says so), and its own barrier on either side. **Add a straight / curve
    right / curve left / jump** puts a piece on the end; **Remove this
    piece** takes one out.
  - A note says when a loop's ends do not meet (how far apart and how
    much turned) or the track runs past the area's edge.
  - The land under a track is levelled for it; ramps, banks and jumps
    stand on banks of their own. Things placed on a track stand on it.
  - In the export a game gets the checkpoints in order, the racing line,
    the start/finish line and grid, respawn points, boost and ramp zones,
    the barriers' collision lines and the gantry (EXPORTS.md "Track kit").
  - **Track** objects (Objects page): tyre wall, concrete wall, chevron
    boards (left and right), marker post, explosive barrel and crate.
    The export says what breaks: knocked over (cones, tyre walls, posts),
    smashed (crates, chevron boards) or exploding (barrels), at what
    speed. What smashes brings its own pieces, in the colours you gave
    it: a crate its boards and lid, a barrel its staves, an urn or a
    bottle its shards (also the plain and the plastic crates, the crate of
    fruit, the crate table, the loaded pallet and the bottles). They don't
    show in the Room Creator: a game throws them and fades them out, with
    the splinters or shards effect (**Effects**) that goes with them. The sample **Track kit circuit** has every piece kind and an
    arena corner of barrels, crates and tyre walls.
- **Arenas** (outdoors, up to 4, more past 100 m; for a derby): **Add an arena** puts a
  floor closed in by banked sides in the middle of the area, with a wall
  round its rim and gates to drive in by.
  - **Outline**: oval, long with round ends, rounded box, eight sides,
    kidney, peanut, or **Drawn** (move its corners, add and remove them).
    **Floor across** and **Floor back to front** (20 m to 400 m),
    **Turned**, and where its middle is.
  - **Floor height**: at 0 the banks stand up from the land; below 0 it is
    a pit. **Bank height** (up to 10 m), **Bank width** (up to 30 m), **Flat
    top behind the bank** (up to 14 m) and **Bumps**. A bank gets steeper
    the higher a car goes, so it throws cars back in.
  - **A road round the flat top**: dirt, mud, gravel, sand, asphalt or
    concrete. The gates' sides are then gentle enough to drive through on
    it.
  - **Openings in the rim to drop in by** (up to 8): no wall there, so a
    car can drop in off the rim or drive out. How wide, where the first one
    is, and how far the rim is lowered there.
  - **Floor**, **Patches on the floor** (wet mud, bare earth, gravel...)
    and **Banks**: any ground. New grounds: wet mud, and worn pool paint in
    aqua, cream and coral.
  - **Wall round it**: big tyres, concrete blocks, safety wall, containers
    or none, on the bank's top or **at the foot of the bank**, with its
    colours.
  - **Gates** (up to 8): how wide, where the first one is, and open, with
    an arch, or an arch and a wire gate.
  - **In its middle**: nothing, a dirt mound, a flat-topped jump, a ridge
    or a crater, its size and height.
  - **Start places** (2 to 24): round the floor, facing in. Fewer when
    things stand in the way.
  - The land under it is kept: remove the arena and it comes back.
  - **Arena** objects (Objects page) for any area: big tyre wall, one big
    tyre, concrete block wall, gate arch, floodlight tower, and a four-way
    ramp that cars jump from any side.
  - Two in Load > Ready-made: **Banger ground** (dirt and mud in an oval of
    tyres, a jump in the middle, floodlights, wrecks outside) and **Drained
    pool** (an empty swimming pool in the desert, painted aqua and cream).
  - In the export a game gets the arena's edge and the line past which a
    car is out, the walls, the gates, the start and respawn places and what
    breaks (EXPORTS.md "Arenas").
- **Tracks in the sky** (best as an area of their own, not over a town or
  an open world): switch on **In the sky** and a whole track leaves
  the ground; or set **Where it runs** on any one piece (as the track, in
  the sky, on the ground), so a track can take off, fly and come down.
  Pieces work as they do on the ground, and a track may pass over and
  under itself with 6 m between.
  - **Sky track look**: See-through plastic, Painted (big arrows, dots,
    drips down its sides), Rounded panels, or Plain (the track's own
    surface on a concrete deck, for any game). Each has 4 or 5
    **Colourways**, and its **Deck colour**, **Second colour** and **Edge
    colour** can be any colour.
  - **Lit edges**: a bright line along both sides, glowing at night.
  - **Held up by**: nothing, thin pylons, balloons, or masts and cables.
    One is left out where it would stand in a road, a building or another
    deck. **Clouds round it** puts puffs of cloud beside it.
  - **Starts how high** (3 m to 400 m) when its first piece is in the
    sky; after a ground piece it carries on from there. Each piece's
    **Rise** takes it up or down. The last stretch before a ground piece
    eases down (or up) to meet it. A note says when that is too steep,
    when it runs into the land, or when two decks are too close.
  - Barriers are up to you: with none, a car can drive off, and the
    export says where. The land under it stays as it is, and things you
    place there stand on the land, not on the deck.
  - Big ones work: a closed 3 km lap 14 m wide, falling 160 m, with a jump
    and a full corkscrew over itself, exports in a few seconds.
  - The sample **Sky track** is a downhill run from 33 m up: a jump, a
    spiral under itself, an S, and a finish on the ground.
- **Decks** (up to 24): a raised floor (a mezzanine, a stage, a ledge), 1 m
  to 24 m high, with **Add stairs** and **Add a ramp**. Indoors, 2 m must
  stay clear under the ceiling (a walled yard has none to keep clear of). Stairs go down to the floor, or to a lower
  deck when there is one beside that edge (the heading says "down to a
  deck"): put ledges side by side, each higher than the last, to climb all
  the way up a hall. They follow when the lower deck's height is changed.
  Decks stand beside each other, never one over another. **Solid ledge** fills a deck down to the floor
  (a cave's rock shelf, a dais): its sides in the walls' finish, its lip a
  darker shade, its steps in the floor's colour (worn: each step in three
  stones dipped where feet went), no columns and nothing under it. A
  solid ledge also has **Ledge sides** (its face in a finish of its own,
  or **Like the walls**: a sewer walkway's stone face along brick walls)
  and **Lip** (how high its edge stands: the full 1 m parapet, a low kerb,
  or none). A deck on columns also has **Columns** (Slim posts, Stone
  piers, Round columns, Twisted columns, Stacked blocks) and **Arches**
  between them along its open edges (None, Round, Pointed, Low; they keep
  room to walk under them, and a stretch where stairs come down has none).
  Any deck's **Edge** is its solid parapet or lip, a **Banister**, an **Iron
  rail**, or **Nothing**; a banister or a rail also goes down each side of
  stairs 1 m wide or more, and stops where another deck goes on at the same
  height, so two decks make one gallery round a corner. **Stone colour** is
  the colour of the columns, arches and rail.
- **Pits** (indoors, up to 24): holes in the floor. **Add a pit** digs one
  where the cursor is (or as near as it fits), **Add a pool** one with
  water in it; Undo fills it in again. Each has:
  - **Across, Back to front, Width, Depth**: where it is and its size, in
    half metres.
  - **How deep**: 0.5 m to 20 m, or **Bottomless**: its sides go down into
    the dark and there is no floor to land on.
  - **In it**: Nothing, Water or Sewage, with **Surface below the floor**
    (how full it is) and its colour. 1.2 m of it or more is for swimming.
  - **Pit sides** and **Pit floor**: like the room's walls and floor, or
    any other finish.
  - **Edge**: a stone border, a low kerb or none, and its colour, so a
    player sees where the floor stops.
  - **Add stairs down**, **Add a ramp down**: the pit must be longer than
    the flight (the message says so when it is not). **Side**, **Along**
    and **Width** move them.
  - Pits side by side open into each other: an L-shaped pit, or a pool with
    a shallow and a deep end (the same liquid, at the same level).
  - A pit cannot go under a door, a solid ledge or stairs, nor under
    something standing there, and nothing can be put down over one.
  - A game gets all of it: where each pit is, how deep, whether someone
    falls, swims or lands, and what is solid round it (EXPORTS.md, "Pits
    and heights").
  - Load > Ready-made has the **Sunken hall**: a deep pit, a pool with a
    shallow end and three ledges joined by stairs.
- **Rough rock walls (a cave)** (Surfaces, any indoor room): the walls
  bulge into the room in low-poly rock facets, leaning in towards the top,
  the corners wandering, the ceiling hanging down in lumps (2 m and the
  ledges' headroom always kept); a solid ledge's face goes lumpy too and
  its lip turns into uneven stones. Doors, windows and anything set
  against a wall keep a true edge round them, and people walking keep
  clear of the rock.
- **Crumbled, open to the sky (a ruin)** (Surfaces, any indoor room): no
  ceiling, and the walls' tops broken down in courses (up to 1.4 m, never
  below 2.2 m), the corners and round every door and window left whole.
  In a walled yard it breaks down the yard's thick walls the same way.
- **Arched ceiling (a tunnel, a vault)** (Surfaces, any indoor room that
  is not rough or crumbled): the ceiling is a barrel arch along the
  room's length, rising from the long walls to the full height in the
  middle. It springs as low as it can while 2.3 m, the decks' headroom
  and the long walls' doors and windows stay clear; a thing on a long
  wall must fit under where it springs.
- **Light** (Surfaces, any indoor room), all in percent of what it was:
  - **Room light** (10 to 100%): the light the room has without its lamps.
    At 100% the floor is already fully lit and lamps hardly show; turn it
    down and they make pools of light. (Not in a walled yard: its light
    is its sky's.)
  - **Lamp brightness** (10 to 300%) and **Lamp reach** (30 to 300%):
    every lamp in the room. In a small room, less reach keeps the light
    round each lamp instead of washing over every wall.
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

### Terrain (outdoor land)

Turns an outdoor space into rolling land you sculpt and paint, instead of
flat ground with patches and steps. Indoors, **Make terrain** first makes
the space outdoors.

- **Make terrain**: starts from the ground as it is now (patch heights and
  grounds carry over). **Drop terrain** goes back to flat ground with
  patches.
- **Sculpt and paint** (A): the cursor becomes a brush, shown as a ring on
  the ground. Drag with the mouse (left button) or a finger to use it; the
  right mouse button still turns the camera. On a controller the d-pad
  moves the brush, A uses it, X changes the brush, LB / RB change its
  size, B (or Start) is done. Keyboard: arrows move, Enter uses it, C
  changes the brush, Q / E the size, Esc is done. One stroke is one undo
  step.
- **Brush**: Raise, Lower, Smooth, Flatten (holds the height where the
  stroke started) and Paint.
- **Brush size**: 1 m to 16 m. **Strength**: 1 to 10.
- **Paint with**: any ground (grass, dirt, sand, gravel, rock and the other
  photo grounds). Grounds blend into each other with frayed edges, and big
  areas of one ground vary so they don't visibly repeat. Up to six grounds
  besides the base ground (Floor / Ground in Room). Paving (concrete,
  slabs, asphalt) is laid flat: a note says so before you paint it. On a
  hill too steep for that (more than 1.5 m from flat, 0.5 m by a road) it
  follows the hill instead, its pattern bent, and a note says where.
  Painting never moves a hill or a road. Rock, earth, grass and gravel
  follow any land.
- A note shows the lowest and highest point and how many grounds are used.
- **Erode**: weathers the land the way rain would (gullies, softer
  slopes). One undo step.
- Heights go from 10 m down to 30 m up.
- Objects sit on the slope: each one stands at the lowest point under it.
  Trees, rocks and plants take steep ground; furniture and the like need
  fairly level ground (a note says why when something does not fit).
- **Levels and ramps** (up to 16): hard-edged ground beside the smooth
  hills, for town plazas, platforms, embankments and skate spots.
  - **Add a level**: a flat top at a set **Height** (a raised plaza, a
    platform). **Add a ramp**: a straight slope from its **Low end** to
    its **High end**, rising to the back, front, left or right; the page
    shows its slope in degrees.
  - **Across**, **Back to front**, **Width** and **Depth** place it.
    Heights count from the area's zero, not from the land, so a level
    stays flat over a slope (where the land is higher, the land shows).
  - **Edge**: a **Wall** straight down to whatever is lower beside it, or
    a **Bank** sloping down at **Bank slope** (15° to 75°) until it meets
    the land in a sharp crease; a bank's corners are hipped.
  - A wall can have **Coping and panels** (on by default): a strip along
    its top standing a little proud and over the face, in a **Coping
    colour** (stone, or painted white, yellow, red, teal, blue,
    charcoal), and faint panel joints down its face. Off: a plain wall.
  - **Top** and **Wall** / **Bank**: the grounds they are made of
    (pavement slabs and concrete at first).
  - Put a ramp against a level, its high end at the level's height, to
    walk up to it. Streets, paths and objects lie on levels and ramps, so
    a street can run up a ramp. **Back to flat ground** drops them.
- **Water** (up to 8, on the Terrain page): lakes and rivers.
  - **Add a lake**: a rounded pool (its edge a little uneven) in the
    middle of the area; **Middle across** and **Middle back to front**
    move it, **Size across** and **Size back to front** set its size.
  - **Add a river**: a river running through its points, flowing from
    the first to the last (2 to 12 points, moved like a street's; **Add
    a point** carries it on the way it was flowing). **Width** sets how
    wide it is.
  - **Depth**: how deep its bed goes in the middle (0.3 m to 4 m).
  - **Colour**: teal, blue, green, murky, tropical or night. The surface
    uses the owner's ripple photo in that colour, darker where deeper.
  - **Shore**: pebbles, sand, white sand, coral sand, rippled sand,
    gravel, stony gravel, earth, or the land's own ground; **Shore width**
    (up to 5 m) says how far it reaches.
  - **Flat beach** (with a shore): the shore lies nearly flat from the
    water out to its width (5 cm up a metre), so loungers, towels and
    umbrellas can stand right down to the waterline; the bank rises
    behind it. Off: the bank rises from the waterline, as before.
  - **Wet sand** (up to 2 m): a darker band of wet sand along the
    waterline.
  - **Surf foam**: white foam lies on the water along its edge, thick at
    the shore and breaking into lace further out. It is its own part in
    the `.glb` (`foam_<water id>`).
  - **Frozen**: the lake or river freezes over: glassy ice in the
    water's own colour, with cracks and frost, and no foam. Saved
    (`frozen`) and exported (its material `water:ice_<colour>`).
  - The waterline is smooth: the land runs down through the edge in an
    even slope, so the outline follows the lake's or river's own curve
    rather than stepping along the land's 1 m squares.
  - Water lies level, a little under the lowest land round it, so it
    never stands over its banks: dig or raise the land with the brush to
    set its height. A river steps down along its course and never runs
    uphill. Its bed is dug into the land (a shallow shelf at the edge,
    deepest in the middle) and the land beside it is cut back to a bank
    a little over the waterline; streets crossing it keep their own grade.
  - Each lake and river is its own part in the exported `.glb`, with its
    surface heights, so a game knows where the water is.
- **Man-made ground stays straight.** Every ground knows whether it may
  bend over curved land. Natural ground (grass, earth, meadow, sand, loose
  gravel) may: it follows every hill and hollow. Made ground (asphalt,
  pavement slabs, concrete, kerbs) may not: a street, or a path in such a
  ground, is laid in pieces that are each flat or one straight slope,
  level from side to side, so its slabs stay square. It runs at a
  straight grade from point to point, flat round each corner and where it
  meets another street or path (so they meet level), and over a long hill
  it climbs in a few straight pieces instead of cutting deep through it.
  The land gives way: under it the land is cut or filled to its height,
  and beside it the land eases back to its own shape over a bank. On a
  level or a ramp it lies on their flat top or straight slope. Painting
  the terrain works the same way: a patch painted in made ground levels
  itself as you paint it, to one plane fitted to the land there (flat, or
  one straight slope), with the hill cut and filled round it; grass,
  earth or sand painted on a hill keeps its curves. This is
  all worked out from the design, so the exported `.glb` and the outdoor
  design carry it exactly as you see it.
- **Paths** in natural ground still follow the land. **Fences** follow the
  land too: a fence's foot runs along the ground the whole way (over hills,
  down hollows), and its height is measured from the ground. Gateways stay
  gaps in it.
- **Wall things on a fence** (posters, lights, shelves...) hang on the
  fence where the ground is under them. One taller than the fence is hung
  lower, so its top is no higher than the fence's top; if that would put
  its bottom into the ground, it does not fit there ("Too tall for the
  fence there"). This works on any fence height, flat ground or terrain.
- Sculpting is built in the background: the screen keeps running smoothly
  while you drag the brush, and the land catches up a moment later.
- In the **Gentle** graphics setting (no depth buffer), hills in front hide
  what stands behind them, as they do in the normal setting.
- In **Walk around**, walkers go up and down the land; far land fades into
  the sky.

Saved and exported like any room: the land is in the room design and in
its `.glb` (see EXPORTS.md, "Outdoor terrain").
- **Where grounds meet.** Outdoors, a road with no pavement no longer
  ends in a straight cut: its asphalt crumbles along its rim into
  gravel, bare earth and then the land's own grass in tufts. A dirt,
  gravel or sand path frays into the land along its sides, washes out
  over a road where it meets one, and has two worn tyre tracks down its
  first metres. These are made by themselves wherever such grounds meet
  (nothing to place), not on paving or concrete, and not under snow.
  They are in the exported `.glb` as the Creator shows them, with the
  roadside's dry and wet looks both there (EXPORTS.md, "Where grounds
  meet").
- **Light pools at night.** At dusk and night a lamp's pool on dark
  ground really shines: where the lights are strong the ground is drawn
  from a brighter copy of its own picture, so the pool can be brighter
  than the asphalt is by day. The **Yard floodlight** throws its light
  down in a beam, so its pool has a shape and an edge. Every time of
  day's file keeps the same pieces, so a game can blend from one time
  to the next (EXPORTS.md, "Light pools").
- **Night lighting.** Every light outdoors (street lamps, lantern
  posts, floodlights, any object with a light) has a soft round halo
  round its lamp while it is on, strong at night and faint by day.
  Buildings' lit windows show a room behind the glass (a shop's shelves
  and counter, a room with curtains or a blind and a lamp, an office's
  desks and tube lights) instead of flat cream. The tall **Street lamp**
  now lights a wide pool on the road. The ready-made roads and the
  track have lamps along them, lit from dusk: Lakeside edge of town,
  Road network, Interchange, Town streets, and floodlights round the
  Track kit circuit. All of it is in the export; the halo switches with
  its lamp (EXPORTS.md, "Night lighting").
- **Shadows outdoors.** Everything that stands on the ground stands in
  a soft shadow of its own: a dark blot round a lamp post's, a bin's or
  a trunk's foot, a lighter leafy shade under a tree's crown, a dark
  band along the foot of every building, wall of cedars and rock face.
  It is the shade a thing keeps under itself at any hour, not the sun's
  shadow at one time, so it is the same at every time of day. Nothing
  to place; none indoors. In the export each is its own piece, so a
  game that makes its own shadows can hide them (EXPORTS.md,
  "Shadows").
- **The sky.** Every outdoor area has low-poly clouds (a low row round
  the horizon, bigger ones over it, a few high up), a sun, a crescent
  moon and stars, coloured by the time of day: white clouds and a high
  sun by day, pink and orange at dawn and dusk with the sun low, dark
  blue clouds, the moon and the stars at night. The sky stays round the
  camera wherever you stand, so it is never cut off. In the export the
  sky is the same at every time (only its colours and where the sun and
  moon stand change), so a game can blend times and hide the clouds,
  sun, moon or stars for its weather (EXPORTS.md, "The sky").
- **Far backdrops.** Every ready-made outdoor area has a far backdrop
  behind it: hills (Back yard, Lakeside edge of town, Beach town, Road
  network), wooded hills (Meadow hollow, Track kit circuit), a city
  skyline (Interchange, Town streets), mountains (Cedar pass, Snowy
  mountain town), a harbour (The works) or desert rocks: low dunes with
  flat-topped red rocks behind (Railway yard, Desert ruins). Far peaks stand as high in
  the sky round a small area as round a big one, and under snow the
  land past the area's edge is white too. A skyline's city stands small
  and far behind the town's own roofs, not over the streets. Far
  buildings have a shaded side, ridges have lit and shaded slopes, and
  far things fade toward blue. The mountains' peaks are shaped
  mountains: a lit face and a shaded face meeting at a ridge, snow over
  the tops down to a ragged line (further down, and the rock dusted
  white, when the area is under snow). The rows always draw in the
  right order, far ones behind near ones and windows on their walls,
  from the ground and from high up. At night the windows of the skyline
  and the harbour light up, and so do far houses on the hills: two or
  three windows each, big enough to see as points of light, some in
  every view. It is the
  same shape at every time of day, only its colours change, so a game
  blends it with the rest (EXPORTS.md, "Forest and industrial areas").

**Ready-made outdoor area: Meadow hollow.** Load > Ready-made has a 50 m ×
50 m outdoor area made with these tools: a pine ridge with a rocky outcrop
closing the back, rolling hills to the left, a rise to the right, a knoll
with one big tree, a sandy dip with reeds, a worn dirt trail winding in
from the open front (with a branch), meadow in drifts, groves, bushes,
rocks, flowers and grass, and a battle set-up on the trampled clearing.
Load it to walk round in, to start your own area from, or to export
straight away.

**Ready-made boss battle place: The scrapyard.** Also in Load >
Ready-made: a 64 m × 64 m fenced yard for a boss fight, made from things
the creator already has. A worn asphalt pad in the dirt; heaps of scrapped
cars and their parts up to 3.5 m high behind the boss and down both sides, stacks of
old tyres taller than a person, piles of doors and bonnets, junk rolled
off the heaps at their feet; six wrecked cars from the Car Creator, each
a different body; shipping containers along the sides, the
gantry crane, tanks and a chimney behind, a press and its conveyor, an
engine hoist, floodlights at the pad's corners, barricades and cones at the way in, the city behind.
Its battle set-up has the party's four spots inside the way in and one
enemy spot across the pad, with 9 m clear round it and a camera that has
a nine-metre boss whole (the Monster Creator's junkyard ape fits). A second,
closer camera, low and near the boss, goes out in the export beside it; the
Battle page looks through the first one and leaves the second as it is. Wet
after rain; the export carries its dry look too.

**Ready-made battle places: The desert road, The town street, The great
hall.** Also in Load > Ready-made. Each has four party spots, four enemy
spots for a small group, one spot for a huge enemy instead of the group,
room for a parked vehicle, and its own camera.
- *The desert road* (64 m x 48 m): a two-lane road through sand and low
  dunes, poles and wires down one side, a roadside stop with a water tank,
  standing stones, palms and a farm fence. The fight is on the road.
- *The town street* (64 m x 48 m): a wide street with a row of different
  buildings behind it and a paved square in front, a bus stop, benches and
  lamps, road works shutting the far end. The fight runs along the street.
- *The great hall* (40 m x 34 m, 8 m high): stone walls and slabs under a
  beamed ceiling, a row of pillars, tables and benches, an open archway at
  each end. The fight runs along the hall.
The huge enemy's spot and the vehicle's place come with these set-ups and
are saved and exported with them. On the Battle page all of it can be
changed: the party, the enemies, the huge enemy, the parked vehicles and
the camera.

**Ready-made outdoor areas: Beach town and Snowy mountain town.** Also
in Load > Ready-made. Beach town is the Lakeside edge of town with its
lake made a beach: a flat white sand shore 5 m wide, wet sand at the
waterline and surf foam. Snowy mountain town is a 35 m × 35 m town under
snow: a slushy street, a log cabin, a house and an inn, pine hills
behind under far peaks, a frozen pond, snowmen, a sled, firewood and
string lights. Both export like every area, with every time of day.

**Ready-made outdoor area: Lakeside edge of town.** Also in Load >
Ready-made: 50 m × 50 m where a small town meets the wild. A town street
with pavements runs across the middle. Along its back stand five different
buildings (a house with a dome, a corner shop, walk-up flats, a garage, an
adobe house), with pine-wooded hills behind them. In front, a lake with a
sand shore lies in the low ground, with a worn dirt path down to it from
the pavement, a rise to its right, meadow drifts, trees, bushes, rocks,
flowers, grass and reeds. Nothing stands in a doorway, in the water or on
the road.

**Photo look and photo ground.** Every tree, bush, rock, grass and flower
has a second look, **Photo**: its leaves, needles, bark and stone use
grain from the owner's own photos instead of the painted pattern (pick
it with the look switch, like any object with two looks). The painted
look stays the default. Grass, reeds, ferns, tulips, daisies, sunflowers
and flower spikes look the same in both, so their page says so instead
of offering the switch. The ground list also has five
photo grounds:
**Park grass**, **Bare earth**, **Leaf litter**, **Stony gravel** and
**Pavement slabs**, laid without a visible repeat like the others. Both
are in the export.

### Openings

A picture grid of door and window styles. Pick one and it is in your hand in
Place: it rides along the nearest wall. Each door has settings: which way it
**Opens** (into the room or outward), **Hinges** (left or right), and roll-up
**Shutters** (down, half up, up). **Open passage** and **Open archway** are
doorways with nothing in them (3 cells wide): a bare hole through the wall
in the wall's own finish, for caves, ruins and sewers; nothing opens or
locks. A small room takes 12 doors and windows; a big one up to 32.

**Tall windows** are for halls, chapels, towers and schools: **Tall leaded
window** (square), **Tall pointed window**, **Big round window** and **Tall
coloured window** (a round head). Each has its own rows:

- **Width** and **Height** (a round one: **Size**), up to about 6 m high, and
  **Sill**, how high it starts. It is built as tall as the wall takes; a line
  under the rows says so when the wall is too low for what is set. Raise the
  room's height and it grows to its own size.
- **Glass**: Plain leaded, Sunrise, Shards, Sound waves, Record grooves, City
  blocks or Zigzag, on any of the four shapes.
- **Glass colours**: Honey, Frost, Candy, Sunset, Lagoon, Jewel or Arcade.

Under an arched ceiling a tall window in the end walls keeps clear of the
arch; one in the long walls makes the arch start higher, so it is flatter.

**Over a deck.** With the cursor on a deck's level in Place, a door or window
goes on the wall over the deck: a real door off the gallery, a window over it.
Its heights count from the deck. **Stands on** (The floor / The deck) moves one
up or down later. One over a deck and one under it can share the same stretch
of wall. A deck needs 2.2 m over it for one, and a door keeps the deck in front
of it clear. Torches, posters, paintings and every other wall thing go on the
wall over a deck the same way, and under a deck where they are low enough.

Every window indoors, tall or not, has a **Light** row: the colour of the
light it throws into the room (**None**: no light), and **Strength**. The
window's own shape and glass fall in light on the floor, on decks and on the
wall across, and the room is a little brighter round it. The light goes under
a deck and stops at its edge, as real light does.

### Objects

- **Style**: which objects **Add** shows: **All**, **Cartoon** (simple
  shapes and bright colours, for the anime characters) or **Realistic**
  (real proportions, calm colours and wear, for the non-anime ones; their
  names end in "(realistic)"). Any object goes in any room, and both
  styles can stand together. This is how a thing was made; the room's
  **Look** (Room page) changes what everything in it is painted with.
  Realistic ones look their best in a Realistic room.
  - Realistic so far: an old tube TV (off, on with a late film, or static),
    an old gas stove whose oven opens, a round-shouldered old fridge whose
    door opens, an iron bed, a sewing machine on its table, a wooden
    table and chair, a small table lamp and a standard lamp (lit, each shade glows
    in its own colour), a kitchen sink with a curtain under it, a sofa and
    an armchair, a wardrobe with a mirror in its door (it opens) and a
    parlour plant. For a laboratory: an upright glass tank with a lit
    panel behind the water (lit, dark; what you stand in it shows as a
    shape against the light), a desk with an oscilloscope, meters, a
    microscope and test tubes, a diesel generator, a small wire cage and
    a rat's cage with a wheel (both go on a table or the floor, their
    doors open). For a store: shelves of plain goods, a magazine rack, a
    counter with an old crank register (its drawer opens) and a crate of
    fruit. Each has calm colourways of its own; the labels and covers are
    drawn pictures without words.
- **Add**: a picture grid of every object (furniture, electronics, kitchen,
  bathroom, office, arcade cabinets, fun-park rides, plants, decals and
  posters, logic things like switches, levers, keys and notes...). Pick one
  and it is in your hand in Place.
- Every object by name, with its id, size and states: `catalogue/rooms.md`.
  Among those not described below: bookshelves, wardrobes, dressers and CD
  towers; boomboxes, CD players, hi-fi parts, cordless phones, oscilloscopes
  and a pedestal fan; cookies, buns, croissants, danishes and cakes with a
  bakery tray; banknotes, lighters, ashtrays, CDs and cassettes;
  whiteboards, cubicle panels, a photocopier and mailboxes; a toaster (its
  toast down, popped up, or taken out), a microwave, a
  vending machine, a dryer, a carousel and arcade motorbikes.
  The wall clock stands at ten past ten; its hour, minute and second hands
  are parts of their own in the exported file, so a game can set the time.
- **Items**: your saved Item Creator items, by their pictures. Pick one and
  place it like any object. It is saved and exported with the room.
- **Wrecked cars**: your saved Car Creator cars, then the ready-made ones.
  Pick one and it is in your hand in Place as a wreck (every part of it at
  the wrecked stage): scenery for a scrapyard, a roadside or a back lot. It
  takes up its real size (each of the nine bodies its own), turns like any
  object, nothing else can be put on it and nobody walks through it; Place
  calls it "Wrecked" and the car's name. It is saved with the room and
  exported with it every way: Export 3D model writes the car as its own
  file beside the room's, and a Game pack and Export whole place do the
  same (EXPORTS.md, Cars standing in a room). A game can show the same car
  less damaged: its file holds every damage stage.
- **Low detail, for other creators**: the soda cans (shut, open, crushed,
  tall), the glass and plastic bottles and the beer glass also come in a
  low-detail version (8 sides, fewer rings, no pull tab or cap underside:
  about a quarter of the triangles, the same labels and colours). The Room
  Creator always uses the full ones; the Car Creator's back fills use the
  low ones so a truck can carry crates of bottles.
- **The garage set** (group Garage tools, placed like any object): a
  **Rolling tool chest** (its top drawer opens) with a **Top chest** to
  stand on it, a **Hand tool box** and a **Socket set case** (their lids
  open, sockets and a ratchet inside), a **Pegboard with tools** (on a
  wall), a **Workbench with vise**, the hand tools on their own
  (**Combination wrench**, **Ratchet**, **Screwdriver**, **Claw hammer**,
  **Pliers**), a **Floor jack**, a **Jack stand**, a **Creeper**, a
  **Wheel chock**, a **Two-post lift**, an **Air compressor**, an **Oil
  drain**, an **Engine hoist** and a **Tyre changer**. Each has its own
  look and three or four colourways (Hot pink, Teal, Grape, Gunmetal
  chests; lime or coral pegboards; gold, black oxide or blue tools...).
  Small things (top chest, tool box, socket case, hand tools) go on the
  bench or a chest. The lift's arms rise (exported as a moving part, up
  to 1.8 m): its pads sit under the sills of every car body, lowered
  under even a slammed car, and the export says where they are, so a game
  puts a car on it. The hand tools, the tool box and the socket case have
  low-detail versions for the Car Creator, like the soda cans.
- **Cheeses** (Small things): a wheel with a wedge cut out, a loose wedge,
  a whole wheel lying flat and a whole wheel standing on its edge. Each has
  six **Looks** (Orange rind, Black wax, Red wax, Woven rind, Pepper
  flecked, Hard cheese drum: the rind and the cut paste change together)
  and four rind colourways (Green wax, Wine purple, Ash grey, Gold wax;
  the paste keeps its colour).
- **Candy and ice cream** (Small things): a candy bar, a boxed candy bar,
  an opened candy bar (its wrapper behind, the bar broken in two showing
  its middle), a sweet tin with two wrapped sweets, a counter box of 24
  bars, an ice cream pint and an opened pint with its lid beside it. Their
  option is the **Look**, which swaps the wrapper or label between our own
  made-up names: bars Zoomba, Moon Chew, Krakl and Polar (the opened bar
  and the counter box too); boxed bars Nutty Grand, Double Dark, Toffee
  Train and Mint Dream; tins Butter Bombs, Mint Riot, Fizz Pebbles and
  Cherry Chomp; Moo-Town pints in Mint Chip, Berry Swirl, Fudge Brownie,
  Lemon Sherbet and Cosmic Crunch. They have no colourways.
- **Vape packaging and a cartridge stand** (Small things): a slim box with
  a die-cut window (a Weapon Creator cartridge stands inside, seen through
  clear film), a stand-up foil pouch with a zip and a hang hole, a tube
  with a knurled cap and a wrap-round label, a tall box with a hang tab,
  and a stepped **Cartridge stand** holding nine of the Weapon Creator's
  cartridges in twelve holes. Their **Look** swaps the print between our
  own made-up brands (window box: Nova Ice Mint, Ghoul Sour Apple, Berry
  Bandit Blackberry, Melon Mob Watermelon; pouch: Zappo Mango Blast, Sunny
  Orange Soda, Daily Cartridge, Cloud Pal Blue Razz; tube: Sunny, Ghoul,
  Cloud Pal, Zappo; tall box: Melon Mob, Cloud Pal, Zappo, Berry Bandit),
  with the brand and flavour running down the boxes' sides; the stand's
  Look is the word raised on its front edge (Cart Park, The Vault, Home
  Base, Night Shift). Colourways: the boxes' card and inside colour (and
  **Kraft**, which turns the whole box into a one-ink print on kraft
  paper), the pouch's foil, the tube's plastic and cap (two clear
  colourways show the cartridge inside), the stand's plastic.
- **Food** (Small things, for kitchens, dining rooms, restaurants and food
  courts). Each has its **Look** (what is on it, not only a picture: a
  topping, a filling, the noodles) and colourways that turn the dish, tray
  or glass and keep the food:
  - **Hamburg steak plate**: a wooden plate with rice and a cabbage salad
    (a cherry tomato on mayo). Looks: Glazed, Fried egg, Pineapple, Cheese
    sticks, Curry (poured round the patty), Menchi katsu (breaded), White
    plate, vegetables (a domed glazed patty in its sauce, broccoli and
    carrots). Colourways: Dark walnut, Pale birch, Red lacquer, Teal glaze.
  - **Set meal tray**: a black tray with a rice bowl, miso soup and a sauce
    dish. Looks: Tonkatsu (sliced on a wire rack with shredded cabbage),
    Tempura (two prawns and vegetables on paper). Colourways: the tray.
  - **Miso soup**: a lacquer bowl (tofu, wakame, green onion). Colourways:
    the bowl.
  - **Donburi bowl**: Gyudon (beef, onion, pickled ginger) or Tendon
    (tempura on rice). Colourways: the bowl's glaze.
  - **Noodle bowl**: Ramen (egg halves, chashu, nori, green onion), Soba in
    broth (fish cake, green onion), Zaru soba (on a red-rimmed bamboo
    tray). Colourways: the bowl.
  - **Bento**: a black tray of four compartments. Looks: Makunouchi
    (sesame rice with a pickled plum, fried chicken, salmon, rolled
    omelette, pickles, vegetables), Sushi and teriyaki (three rolls,
    ginger, a salad with tomatoes, teriyaki with mayo on rice). Colourways:
    the tray.
  - **Burger**: Cheeseburger, Bacon and egg, Fried filling (breaded, with
    tartar), Hot dog (mustard and ketchup). No colourways.
  - **Fast-food tray**: paper, a paper cup with a straw, and Fries in a
    sleeve or Onion rings. Leave room for a Burger beside them.
    Colourways: the tray.
  - **Fries bowl**: a wooden bowl of Cheese fries, or Fried chicken and
    fries on paper with ketchup and mayo cups. Colourways: the wood.
  - **Cheese toast plate**: two slices on a lace doily, a boiled egg in a
    cup. Colourways: the wood.
  - **Drink**: Beer, Iced coffee (a footed glass), Paper cup (with a
    straw). The glass is clear; its colourways tint it (Blue, Amber, Pink,
    Green glass).
  - **Mixing bowl**: a steel bowl of Hamburg mix (mince, egg, crumbs,
    onion, milk) or Minced pork. Colourways: Copper and enamels.
  - **Frying pan**: Patties, lid on (under a clear glass lid), Onions,
    Sauce. Colourways: the pan and the lid's glass tint together.
  - **Menu, open**: two pages of food photos (no words or prices). Its
    Look swaps to two more pages.
- **Home computer monitor** (group **Electronics**): 35 cm high and 40 cm
  wide, as such a monitor is beside a grown-up. It takes one half-metre
  square and stands on any desk or table. Its Look swaps the picture for a
  game. The file has the same size, its solids too.
- **Town interiors** (groups **Shop**, **Mall** and **Arcade**). Plain models whose
  only option is the colourway (four each, one calm). Shelves come
  stocked with the catalogue's own small things (the same models, in
  their own colourways and looks: soda, candy, tapes, vape packs,
  singles...); the shelf's colourway never changes its goods. In the
  .glb each stocked thing is a node of its own named
  `<object>_stock<n>_<thing's id>`, placed where it stands, its extras
  naming the thing (`stock`) and its colourway, so a game knows what
  sits where.
  - **Shop shelving (gondola)**: double-sided, 1.4 m long and 1.7 m tall,
    four levels a side: 12-packs of soda, piles of boxed candy bars, VHS
    tapes in their cases and cigarette cartons on one side; 12-packs,
    floppy-disk boxes, vape boxes and 7 inch singles on the other. Price
    strips with yellow tags. Colourways: the shelving, the strips, the
    tags.
  - **Drinks cooler**: a 1 m glass-door cooler with a lit back: 12-packs
    of soda on the two low shelves, tall cans and cans above. It has a
    light: switch it on or off (Logic). Colourways: the cabinet, the door
    frame, the price strips.
  - **Checkout counter**: a 1.9 m counter with a belt, the register's
    screen on a post (lit; it switches), a keypad and a cash drawer on the
    cashier's side (the back); by the till, a counter box of candy bars,
    four lighters and the cartridge stand. Things can stand on its top.
    Colourways: the body, the top, the rails, the register.
  - **Wire display rack**: a white wire rack of six leaning tiers, four 7
    inch singles in each. Colourways: the wire.
  - **Shop shutter** (Mall, on a wall): a 4 m roll-up shutter with its
    guide rails, bottom bar and lock, the housing and a ledge; its other
    look is **Half open** (the curtain a metre up over the shop's dim
    inside). Colourways: the slats, the seams, the bottom bar, the housing.
  - **Chrome pillar** (Mall): 1 m across, mirror chrome with a steel kick
    ring, a dark ring and a cap flaring out to a 2.6 m ceiling.
    Colourways: the chrome, the ring, the kick.
  - **Mall bench**: a 1.6 m granite slab on a dark plinth set well in,
    five wood slats on top; two sit spots. Colourways: the stone, the
    slats.
  - **Mall bin**: a round steel bin with a dark kick ring, a coloured band
    round its middle, a rolled rim and a low dome lid, the slot under the
    rim. Colourways: the drum, the lid, the band, the kick ring.
  - **Mall planter**: a 2.9 m by 1.9 m plaza planter, walls 0.55 m high
    with a cap round the top and soil, planted with the catalogue's own
    plants: a cone bush and a berry bush at the back, tulips and daisies
    in front (each a node of its own, like a shelf's goods). Colourways:
    the walls, the cap.
  - **Claw machine** (group **Arcade**): a 0.9 m glass box on its
    cabinet, 2.2 m tall, its top box lit on all four sides (it switches), the
    gantry and the claw (a node of its own, `claw`, for a game to move),
    the chute, the joystick deck, the coin slot and the prize door. The
    prizes are the catalogue's own carded handhelds lying face up, with
    boxed candy bars and handhelds on top. Colourways: the cabinet, the
    trim and posts, the steel.
  - **Air hockey table**: 2 m by 1 m, a field with its centre and red
    lines, aluminium rails with a goal in each end, a lit score box on the
    side, two mallets and a puck (nodes of their own: `mallet1`,
    `mallet2`, `puck`). Colourways: the body, the rails, the field.
  - **Coin changer**: a 1.85 m cabinet with a band at the top, a lit
    readout (it switches), a bill slot and a brass coin cup. Colourways:
    the cabinet, the band and panel, the cup.
  - **Capsule machines (two high)**: two machines one on the other, each
    with a glass window full of two-tone capsules, a blank label card, the
    knob and the chute. Colourways: the top machine, the bottom machine,
    the knobs.
- **Road signs** (group **Road signs**, 539 signs): every kind of road sign
  for North America, Europe and Japan. They are fifteen objects, one a
  region and a kind; put one down, pick it, and its **Sign** row (Logic)
  shows every sign of that kind as a picture to choose from. All are
  drawn by our own code in each region's real shapes and colours; place
  names and road numbers are made up. Colourways change the post and the
  plate's back only (plain, white, teal and plum, tangerine and navy,
  rusty).
  - **North America**: *rules* (stop, yield, every speed limit in mph,
    Canada's MAXIMUM and Mexico's ringed ones in km/h, no turns, parking,
    lanes, one way, railroad cross), *warning* (yellow diamonds, school,
    railroad, chevrons, object markers), *road work* (orange), *routes and
    services* (interstate, US and state routes, gas, food, camping) and
    *big board* (exits, distances, toll, rest area; two posts).
  - **Europe**: *warning* (red triangles), *warning on yellow* (as Sweden,
    Finland, Poland, Greece and Iceland paint them), *rules* (red rings,
    speed limits 10 to 130, priority, zones and the ends of rules), *must
    do* (blue discs), *information* (motorway in blue or green, town,
    parking, services) and *direction board* (blue, green, yellow, white,
    brown and detour pointers and boards; two posts).
  - **Japan**: *rules* (the red stop triangle, slow, bans, blue discs,
    speed limits 20 to 120), *warning* (yellow diamonds), *guide*
    (crossings, parking, national and prefecture routes, expressway) and
    *big board*.
- **Street objects** (group **Street**), for outdoor areas and towns: they
  stand on the pavement, flat ground or a slope (on uneven ground they
  sit on the lowest point under them, like every object outdoors). Plain
  models whose options are the colourway (four each, one calm) and, for
  some, a look. Arms that reach out over the road (lamps, the traffic
  light) are high enough to walk and drive under.
  - **Street lamp**: a 6.3 m pole on a concrete footing with an arm
    bending out over the road and a head with a lit lens. It has a
    light: switch it on or off (Logic). Colourways: the pole, the band.
  - **Lantern post**: a 3.8 m post with a brass band and a four-sided
    glass lantern, lit; it switches. Colourways: the post, the band.
  - **Park lamp**: a 3.4 m pole with a hook and a bell shade over a lit
    bulb; it switches. Colourways: the pole, the bell.
  - **Street-name post**: a post with two blades at right angles, each
    with a white arrow and edge lines on both faces (no words, so any
    game can add its own names). Colourways: the blades, the post.
  - **Road sign**: a post with a round red sign and a white bar; its
    Look swaps to **Square, arrow** (blue, a white arrow up) and
    **Triangle** (red edge, white inside). Colourways: the sign colours,
    the post.
  - **Slatted bin**: a round bin of upright wooden slats round a dark
    liner, on a foot. Colourways: the slats, the rim and foot.
  - **Square bin**: a ribbed box bin with a dark opening on each side
    under a roof. Colourways: the body, the ribs.
  - **Bin bags**: three tied bags in a heap. Colourways: the bags.
  - **Bus stop**: a 3.5 m shelter with a roof, three clear glass panes, a
    bench (three sit spots) and a lit poster panel at the end showing a
    poster on each side; its Look swaps to **Other poster**. A round stop
    plate on the front post. The panel's light switches. Colourways: the
    frame, the roof, the bench.
  - **Street bench**: a 2 m bench of wooden slats on side frames; two sit
    spots. Colourways: the slats, the frame.
  - **Fire hydrant** (from the owner's photos): a domed bonnet with a top
    nut, a flange ring, a barrel with the big front cap and two side
    caps on chains, a ribbed lower barrel and a bolted base flange.
    Colourways: red with a silver bonnet, yellow, orange, lime, and a
    faded one.
  - **Bollard**: a 1 m steel post with a coloured band. Colourways: the
    post, the band.
  - **Stone bollard**: a low four-sided stone post. Colourways: the stone.
  - **Traffic cone**: orange with white bands on a black foot.
    Colourways: the cone, the bands, the foot.
  - **Parking meter**: a post with a head, a window and a coin slot under
    a dome. Colourways: the head, the post.
  - **Traffic light**: a 5.6 m pole with an arm over the road; one signal
    hangs from the arm and one sits on the pole. Their red, amber and
    green lamps are nodes of their own in the .glb (`red`, `amber`,
    `green`, extras `signal`), so a game can light one at a time.
    Colourways: the pole, the signal heads, the backplates.
  - **Utility pole**: an 8.6 m wooden pole with a crossarm, three
    insulators and a transformer drum. Colourways: the wood, the arm,
    the metal (grey weathered, dark tar, painted blue, sun-bleached).
  - **Post box**: a round pillar box on a plinth with a domed cap, a
    posting slot and a collection plate; its Look swaps to **Box on a
    post**. Colourways: red, blue, bottle green, yellow, a faded one.
  - **Barricade**: a 1.6 m road barricade on folding legs, two striped
    boards and an amber lamp on top (its own `glow` part, for a game to
    flash); a car knocks it flying. Colourways: orange, red, yellow and
    black, police blue, a worn one.
  - **Road sign (stop, warning, direction)**: an eight-sided stop shape
    (white rim, a white bar, no words); its Looks swap to **Diamond
    warning** (a bend arrow) and **Direction board** (two arrows, no
    place names, so any game adds its own). Colourways: the sign colours,
    the post.
- **Beach objects** (group **Beach**), for beach towns and shores (from
  the owner's beach photos): plain models whose options are the
  colourway (four bold ones and one faithful, calm one each). They stand
  on sand, on a slope and down at the water's edge (a **Flat beach**
  shore gives them level sand to the waterline).
  - **Beach umbrella**: eight striped panels in two colours, a pointed
    valance, a tilt collar and a knob. **Straw umbrella**: a thatched
    cone with a ragged fringe on a rope-bound pole.
  - **Deck chair**: a folding wooden frame with a striped cloth sling;
    one sit spot. **Sun lounger**: slats on a frame with a raised back
    and a piped cushion; one sit spot.
  - **Beach towel** (striped, its head rolled into a pillow) and **Beach
    blanket** (checked, with a border): coverings that lie along the
    ground under them, slope and all, in the game file too.
  - **Longboard** and **Shortboard**: surfboards stuck upright in the
    sand (the shortboard nose down, its fins up top).
  - **Life ring post** (a ring hung on a capped post with its line
    coiled) and **Life ring** (lying on the sand).
  - **Volleyball net**: two posts 7 m apart with pads, the net, and guy
    lines to pegs.
  - **Sandcastle** (a mound, three bucket towers, a flag, the bucket and
    spade) and **Sand fort** (crenellated walls, four corner towers, a
    keep with a flag, shells pressed into the walls).
  - **Starfish**, **Shells** (a scallop, a conch, a clam) and
    **Coconuts** (two whole, one split open).
  - **Lifeguard tower**: a hut on stilts with its big window to the
    water, a railed deck, a roof, and a ramp down behind.
  - **Jetty** (4 m of plank deck on four piles, rope rails) and **Jetty
    end** (its end closed by a rope with a net hanging over the water, a
    bollard, a coil of rope and a crab pot). Join sections end to end to
    run a pier out. Their piles reach 2.6 m down into the water.
  - **Rowboat**: a hull with a painted band, two seats and two oars; one
    sit spot.
  - **Afloat**: the jetties and the rowboat sit on the water. Placed over
    water they rest at its surface less their draft (or on the ground
    where that is higher), and the `.glb` marks them (logic `afloat`,
    with the draft) so a game knows they float.
  - Palms for a beach town are in **Trees**: **Tall palm** (7.8 m, a
    skirt of dry fronds), **Leaning palm** (curving out 2.5 m, over the
    water if you like, with coconuts) and **Twin palm** (two trunks from
    one root).
  - Ground: **White sand**, **Coral sand**, **Rippled sand** and **Wet
    sand** are among the grounds for the floor, patches and paths
    (near the top of the list), and the first three for a shore.
- **Winter objects** (group **Winter**), for a snowy mountain town (from
  the owner's snow photos), each with bright colourways and one plain:
  - **Snowman** (three balls, bobble hat, knitted scarf, coal eyes and
    buttons, carrot nose, stick arms), **Big snowman** (two balls, top
    hat, arms up, a coal smile) and **Little snowman** (a sand bucket for
    a hat; it can stand on a surface).
  - **Snowdrift** and **Snow bank** (a long one, as pushed to the side of
    a road): wind-shaped mounds, white on top and shaded blue at the foot
    and on the steep side behind the crest, so they read on snowy ground.
    No colourways (snow is snow).
  - **Firewood stack** (split logs between posts under a lean-to roof)
    and **Log pile** (long logs, cut ends out; no colourways).
  - **Ski rack** (three pairs of skis and poles), **Sled**.
  - **String lights**: coloured bulbs sagging between two posts; a light,
    so they glow when on (night).
  - **Stove pipe**: a chimney pipe to stand against a wall, smoke curling
    from its cap.
  - Under snow they get their own snow caps like everything else.
- **Snow grounds**: **Fresh snow**, **Packed snow**, **Slush**, **Ice**,
  **Icy brick paving** and **Frosted cobbles** are in the ground list
  (near the top), for a snowy area's floor, patches and paths, with or
  without the area's **Snow** level.
- **Dry-country grounds**: **Hard-pan dirt** (packed red-brown dirt),
  **Pebbled sand** (pale sand strewn with small stones), **Cracked
  earth**, **Dry rock** and plain **Cobbles** (for a town square) are in
  the ground list after the snow grounds, for an area's floor, patches
  and paths. The first four bend with the land; cobbles are laid flat.
- **Wasteland pieces** (group **Wasteland**), each with five or six
  colourways and a **Photo** look like the plants and rocks:
  - **Rock mound** (a long humped outcrop, 3.4 m), **Butte rock** (a
    flat-topped rock in red and pale bands, 3 m tall; the pale bands are
    their own colour), **Scattered stones**.
  - **Desert shrub** (a rosette of stiff blades with a dry flower
    spike) and **Dry bush** (a tangle of dead twigs).
  - **Ruin wall**, **Ruin frame** (two posts of a lost doorway, the beam
    fallen) and **Fallen slab**: broken concrete half sunk in the
    ground, with a band of old paint (its own colour) and sand drifted
    against it (its own colour too).
- **Camp and yard pieces** (group **Camp**), each with four more
  colourways: **Steel drum**, **Drum table** (a drum with a round board
  top), **Crate table** (two crates under a striped cloth), **Heap of
  sacks**, **Sandbag wall** (2 m; set several end to end), **Stack of
  tyres** (the top one painted) and **Ridge tent** (3 m, its front
  flaps tied open).
- **Village and market pieces** (group **Village**), each with four
  more colourways: **Wooden barrel**, **Crossroads signpost** (three
  arrow boards), **Hanging sign**, **Notice board**, **Market stall**
  (a striped awning over a counter with three crates of goods; the two
  stripes are their own colours), **Stone arch** (to walk through),
  **Headstone** and **Broken gravestone**. Every board is blank: a game
  puts its own picture or words on it.
- **Adventure pieces** (group **Adventure**), each with four more
  colourways: **Treasure chest** (its lid opens on a heap of gold; it
  can also be locked or empty), **Standing brazier** and **Campfire**
  (both are lights: flames and a glow while on, cold coals and logs
  while off), **Stone well** (a tiled roof and a bucket on its rope),
  **Hay heap**, **Hand cart** and **Banner** (a long blank cloth on a
  pole, its field and its border their own colours).
- **Dungeon, shop and farm pieces**, each with four more colourways.
  In group **Dungeon**: **Wall torch** (a light; set it with its back
  to a wall), **Lantern** (a light, to stand on the floor or a table),
  **Wooden scaffold** (a deck 1.5 m up with a ladder) and **Warning
  posts** (two banded posts and a rope). In group **Shop**: **Crystal
  ball** (a light, on a tall stand) and **Round counter** (a ring of
  counter round a painted pillar; things can stand on it). In group
  **Village**: **Thatched hut** (round, 4 m across). A glowing part (a
  lantern's glass, the ball) keeps its own colour in every colourway.
- **Bar pieces** (group **Bar**), each with four more colourways: **Bar
  counter** (3 m long, a brass foot rail; things can stand on it),
  **Bar stool**, **Back-bar shelf** (2 m wide, three rows of bottles),
  **Music box** (a light: its window and side tubes glow) and **Huddle
  of bottles** (a small thing: put it on the counter, a drum, a drum
  table, a crate table or a barrel, which now all take small things on
  top).
- **Town square pieces** (group **Town square**), each with four more
  colourways: **Octagonal fountain** (3 m across), **Twin-arm street
  lamp** (a light), **Low iron railing** (a 2 m run, to set end to
  end), **Stone bench**, **Flower planter**, **Stone steps** and
  **Standing column** (3 m, ivy on it).
- **Bunker, lab and railway pieces** (group **Bunker**), each with four
  more colourways: **Glass tube** (a light: a see-through tube of
  glowing liquid on a floor pad), **Lit floor panel** (a light),
  **Round floor hatch**, **Steel bunk**, **Locker row**, **Railway
  track** (a 2 m length, to set end to end), **Buffer stop** and
  **Signal post** (a light).
- **Shop and hall pieces**, each with four more colourways: **Crate of
  fruit** and **Map board** (a made-up coast in squares) in group
  **Shop**; **Carpet runner** (1.9 x 4 m, lies under things) in
  **Floor**; **Throne** in **Seats**; **Flower gate** (a light: six
  glowing petals) and **Tall urn** in **Adventure**.
- **Inn pieces** (group **Inn**), each with four more colourways:
  **Quilted sofa**, **Inn bed** (a flowered cover), **Bedside table**
  and **Round table with a cloth** (things can stand on both),
  **Glass-front cabinet** (see-through panes) and **Folding screen**.
- **School pieces** (group **School**), each with four more colourways:
  - **Blackboard** for the wall and **Blackboard on a frame**: wiped
    clean, **Chalk drawings**, **Rune writing** or a **Star chart**.
  - **Lectern** (add an **Open book**), **Teacher's desk** (a drawer
    opens), **Pupil's desk and seat** and **Pupils' desk and bench for
    two** (people sit at them; things can stand on all three desks).
    Turn the pupils' desks round to face a board on the back wall.
  - **Library bookcase**: full, **Empty**, **Other books** or **Scrolls,
    jars and books**. Put them side by side: they join up with no gap and
    the brass rail runs on. **Rolling library ladder**: put it right in
    front of a bookcase and it hangs on that rail.
  - **Framed picture, small** (items), **Framed portrait**, **Framed
    landscape** and **Framed picture, round** (monsters), four pictures
    each.
  - **Cauldron** and **Cauldron over a fire**: a green brew, a **Pink
    brew**, a **Gold brew** or **Empty**. Turn it off and the brew goes
    still and the fire goes out. In a game it can bubble and steam while
    it is on.
  - **Spell ring** in four sizes, 1.5 to 6 m: a star, or swap it for a **Record**,
    **Sun and moon** or **Bolts**. It lies flat, so people walk over it;
    turn it on to make it glow. In a game sparks can rise round its edge
    while it is on (EXPORTS.md).
- **Workshop pieces** (group **Workshop**): **Vehicle bay marking**
  (floor paint for a 4 x 7 m bay, lies under things), **Bay plate** (a
  blank plate on a stand for a game's own number), **Fuel pump** (a
  light), **Trolley jack** and **Engine hoist**. **Clinic pieces**
  (group **Clinic**): **Clinic bed**, **Medicine cabinet** and **Bed
  curtain**. Each with four more colourways.
- **Shooting range pieces** (group **Shooting range**), each with four more
  colourways: two **Paper targets** on stands, rings and a plain figure,
  and a **Target rail** for the ceiling with a paper on a carrier (each
  clean, or swapped to **Shot**; add **plain lengths** of rail to make a
  lane), **Falling steel plates**, a **Lane divider**, a **Shooting
  bench** (things can stand on it), a **Bucket of brass**, a **Sandbag
  rest**, a **Gun cleaning kit**, a **Gun case** that opens, a **Gun rack**
  for five, a **Range sign** (ear defenders, glasses or blank), and **Ear
  defenders** and **Shooting glasses** to lie on the bench. To wear them,
  see Hats and Glasses of the non-anime people.
- **Ready-made rooms from the JRPG pictures** (Load > Ready-made), each
  full and with its marked spots already set (the way in, the way out,
  where people stand):
  - **Bunker bar**: the counter and bottle shelves along the back,
    drums, barrels and crates for tables all over the floor, a music
    box, a notice board by the steel door.
  - **Inn**: two beds, a clothed table and a cabinet at the back, two
    sofas over a glass table in front, the keeper's desk by the door.
  - **Travel shop**: the round counter in the middle, bookshelves down
    one wall, fruit crates down the other, map boards, a crystal ball.
  - **Palace hall**: a checker floor, a carpet runner to the throne
    between pillars and braziers, a glowing flower gate.
  - **Vehicle workshop**: ten empty bays for big vehicles each side of
    a walkway, a blank plate at each, pumps, a hoist, tools.
  - **Clinic**: two beds with curtains, medicine cabinets, a desk.
  - **Underground lab**: a great chamber of light at the back with a
    lit ramp and walkway up into it, a yellow tank machine, two banks of
    generators, glass tubes, a control desk; dim, lit by its machines.
  - **Town square** (outdoors): the fountain inside a ring of railing,
    benches, planters, lamps, steps between columns, a market stall.
  - **Railway yard** (outdoors): a line through with an engine and two
    vans, a station house, a siding with an ore wagon and a tank wagon,
    signals, a small camp.
  - **Market village** (outdoors): one long run of eight striped
    stalls, fruit crates and barrels along its foot, windmills and a
    hut behind, an open green with a well in front.
  - **Graveyard** (outdoors): a path of cracked slabs from an arch,
    leaning stones, open graves, glowing flowers and grass gone wild;
    try it at night (time of day).
  - **Roadside camp** (outdoors): army tents in a clearing, trees close
    behind them, a campfire with tables and stools round it, sandbags
    and braziers at the way in, a lookout scaffold.
  - **Desert ruins** (outdoors): buttes and mounds round the walls and
    fallen slabs of a lost building, a chest inside.
  - **Windmill farm** (outdoors): the windmill, a hut and a well, a
    fenced plot of sunflowers, hay heaps and a hand cart.
  - **Farmhouse kitchen**: a table laid for a meal, glass cupboards, a
    fridge, the range, sink and jar shelves, sacks and fruit crates.
  - **Reception room**: marble floor, padded dark red walls, a long
    table with chairs, sofas round a glass table, cabinets and urns.
  - **Loading yard** (outdoors): a corrugated workshop and a bare
    concrete shed with an open bay, crates, drums, tyres and cones.
  - **Dockside** (outdoors): two green sheds with iron roofs by open
    water, boats pulled up, mooring posts, nets, containers, floodlights.
- **Palace checker**: a floor finish of cream and rose marble squares
  with gilt lines (the Palace hall's floor).
- **Railway** (the picker's Railway group): a **goods van**, a **tank
  wagon**, an **ore wagon** and a **yard engine** (lamps on and off),
  and a **station house**. Lay **Railway track** first and put the
  wagons over it, lengthways: their wheels sit on the rails. Four more
  colourways each.
- **Laboratory** (the picker's Laboratory group): a **light chamber**,
  the **walkway** and **ramp** that lead up into it, a **tank machine**,
  a **generator bank** and a **control desk**; all light up. Small
  things can stand on the walkway. Four more colourways each.
  A **power core** to blow up: 1 m across and 1.24 m tall, a glass of
  green light in a cage of bars on a heavy base, with a big lit eye on
  its cap so it shows from above. It is the same from every side. Its
  state is **on** (lit), **off** or **broken** (its base, blackened, with a
  jagged stump of the glass). The file has all three, and the pieces that
  fly off it: the cap's plates, the glass's shards, the bars and the
  rings. Orange, or four more colourways (Hot pink and cobalt, Violet and
  lemon, Aqua and coral, Bone and red); its light stays green.
- **Graveyard** (the picker's Graveyard group): **cracked slabs** (2 m
  square, grass in the gaps), an **open grave** with its lid pushed
  off, a **leaning stone** (1.7 m, blank) and **glowing flowers** (a
  light); four more colourways each.
- **Shore** (the picker's Shore group): a **windmill** (6.3 m, four
  cloth sails that can turn), a **sailing boat** (hull, mast and two sails), a
  **mooring post** with its rope and a **net rack** with floats; four
  more colourways each. The jetty and rowboat are in the Beach group.
- **More arcade machines** (group **Arcade**), each with blank art
  slots for a game's own artwork, five colourways (four bold, one plain)
  and a switch (off, on, broken):
  - **Cash machine**, **Bill changer**, **Bin with a tray top** (things
    can stand on it) and **Brick pillar**.
  - **Light-gun cabinet** (a pump gun on its cable, on front hooks) and
    **Tall gun cabinet** (two players, two guns, under a curved hood).
    The guns, their pump handles and cables are parts of their own for a
    game to move.
  - Claw machines: **Claw machine, big glass** (LED strips up its posts,
    plush prizes), **Candy crane** (slim), **Prize cabinet** (squat,
    boxed prizes) and **Claw machine, two bays**. Each claw is a part of
    its own, with how far it may travel and drop.
  - Uprights: **Wide upright** (two players, a big screen), **Small
    upright**, **Low sit-down cabinet** (with its stool) and **Stand-up
    driver** (wheel, pedal box).
  - Drivers: **Off-road driver** (a separate padded seat, roof lamps,
    grab rails), **Bucket-seat driver**, **Twin racer** (two seats in
    lit pods before two screens) and **Cockpit sim** (an open-frame
    cockpit on a stepped stage before two wide screens). Their steering
    wheels turn, and a character can sit in each seat.
  - **Car-back racers**: the back half of one of our own cars (the
    roadster in Tangerine, Lilac or Coral, the hot hatch in Grape or
    Night, the coupe in Lemon or Mint), its own seats facing a
    twin-screen cabinet. **Kiddie rides**: a car at kids' size on a post
    over a coin base (the roadster in three paints, the 4x4 and the kei
    truck in two each); switched to **running**, the car rocks and bobs
    with the child on it. A car's paint is the Car Creator's own, so
    each colour is its own object.
  - The game cabinets have a second look, **Attract** (the screen
    showing its attract picture), as well as the cracked dead screen
    while broken. Everything is in the exported `.glb` (EXPORTS.md,
    "More arcade machines").
- **Forest objects** (group **Forest**), for a road through a cedar
  forest: **Tall cedar** (13 m, a car passes under its crown), **Cedar
  stand (three)**, **Great cedar with its rope** (18 m), **Slender
  tree**, **Fallen log** and **Rope fence** (both give way when a car
  hits them), **Sitting log** (bench height, two people can sit on it),
  **Mossy stump**, **Wayside shrine**, **Cedar wall** (8 m of
  trunks close together with crowns one behind another), **Cedar grove**
  (seven cedars, seen from all round), **Cut rock face** (8 m) and
  **Cut rock face, short** (4 m), **Undergrowth strip**, and the
  tunnel: **Tunnel mouth** and **Tunnel section** (8 m, lamps along its
  crown). A tunnel is a mouth, sections, and a mouth turned round, on a
  level straight; it stands in a grassy hill with bushes and young
  cedars on top, and a car drives through. The trees and rock have the
  Photo look too.
- **Dark woods** (group **Forest**), for a grim, foggy place; they look
  their best in the Realistic look: **Dark pine** tall, broad and leaning
  (10 to 14 m, branches down to the ground), **Dark pine, young** (3 m,
  solid from the ground up, to stand in a path and shut it; its rust,
  ashen and wine colours stand out among the dark ones), **Dead tree** claw, forked
  and leaning, **Wall of dark pines** (8 m of a wood's edge; it can follow
  a street, see Tree and rock walls), **Earth bank** (8 m of bare soil
  with turf hanging over its lip; it can follow a street or a line too),
  **Grass** knee, waist and head high
  (4 x 4 m patches, two of each: put any beside any other, turned any
  way, with no gap), and for the water's edge **Cattails, a clump**,
  **Cattails, 4 m of bank** (joins end to end) and **Reeds, a tall
  clump**. A game lets people walk through all grass and reeds.
- **Industrial objects** (group **Industrial**), for yards between
  warehouses: **Tank on legs**, **Pipe run** (sections butt end to
  end), **Pipe bridge** (pipes carried over a road; a car drives
  under), **Shipping container** (things can stand on it), **Scrap heap,
  big**, **Scrap heap**, **Piles of car panels** and **Stacks of old
  tyres** (a junkyard's, made of the Car Creator's own parts; their three
  paints are colourways: grape, cobalt, rusted through; the tyres come
  plain, dusty, or painted: red and white for a track, turquoise, pink and
  lemon, or grape and lime on black), **Yard
  floodlight** (a strong light on a mast, its beam's pool on the ground
  at night), **Gantry crane** (a car drives under it; a light),
  **Loading dock** (a car drives up its ramp), **Yard wall**, **Concrete
  barrier**, **Factory chimney** (24 m, a beacon), **Wall duct**,
  **Switchgear cabinets** and **Wall lamp**.
- **Ready-made driving areas: Cedar pass and The works** (Load room),
  each 100 m x 100 m with its road ends open on the area's edges.
  **Cedar pass** is a two-lane mountain road winding down through
  cedars: a tunnel through a rock spur, a hairpin over a drop, a bridge
  over a stream, a dirt shortcut, a clearing with the shrine and the
  great cedar, mountains behind. **The works** is an industrial
  district: two yard roads between warehouses and factories, pipe
  bridges and the crane over them, floodlights, poles with wires from
  one to the next, a harbour and a city behind, and ways through an
  alley, the container stacks, a shed whose walls break, and the
  loading dock. These two areas also use three things picked on the
  **Surroundings** page (below): **walls** of cedars or cut rock that
  follow a road round its bends, **wires** hung from utility pole to
  utility pole, and a **far backdrop** round the area (hills, wooded
  hills, mountains, a city skyline or a harbour). EXPORTS.md, "Forest
  and industrial areas".
- A note shows how many objects are in the room against the limit: 60 for a
  room up to 12 m square, one more for every 12 m² over that (up to 200).

### Platforms

Platforms that move, for climbing and jumping games or any place that wants
one: 1 to 8 m a side, in rooms and outdoors.

- **Add a platform**: pick what it is made of (**Stone slab**, **Wooden
  boards**, **Metal grid** or **Floating magic**, with its glowing ring).
  It goes in your hand: put it down on Place, then come back here.
- **Platform**: which one to change, when there are more than one.
- **Moves**: how it moves, each with its own numbers under it:
  - **Glide**: to a point and back, waiting at each end.
  - **Circle**: round and round a middle.
  - **Ride**: goes when someone stands on it, and back when they step off.
  - **Sink**: sinks while stood on, and comes up again.
  - **Crumble**: shakes when stood on, falls, and comes back later.
  - **Spring**: throws whoever steps on it up.
  - **Swing**: hung on two chains (from the ceiling where they reach it, else
    from a frame of its own).
  - **Blink**: there, then gone, with a flicker first.
  - **Path**: round a loop of up to eight points (**Add a point**).
  - **Turn**: turns round and round, on its middle or about an axis you set
    beside it, without stopping or a half, third, quarter or eighth of a
    turn at a time. Whoever stands on it is carried round. The ring shows
    how far out it sweeps; with something in the way it stays still.
  - **Crush**: waits up high, shakes, slams down and winds back up.
  - **Drop**: a bridge hung up out of the way, let down by a lever.
- **Starts part way**: how far round its loop it starts. Give several
  different ones and they go out of step.
- **Working** (a bridge: **Let down**): whether it goes from the start. A
  lever, a plate or a switch can start and stop it: link one to it on Logic.
- **Goes through walls**: off, it stops short of walls, the ceiling, the
  floor and things, and the page says how much of its way is clear.
- **Made of**, **Shape** (square or round), **Look** (the four dungeon finishes), **Across**, **Along**,
  **Thick**, **Its top** (its height over the floor) and **Turn**.

One can be put over a pit too: crumbling stones over a drop, a lift out of a
moat. All of it over the pit, its **Its top** goes down to 0, or **Level with
the floor** puts it there at once: a run of crumbling tiles is then one path
with the floor until it goes. It goes lower still, to the pit's floor: stepping
stones just over deep water, a lift from the bottom. Beside the pit, over its
edge or over its stairs it stays on top of the floor. One hung in a frame
(Swing, Drop) can't go there, as its posts need a floor, and the page says so;
where its chains reach the ceiling it can. A way goes down as far as the pit
does. In a walled yard there is no ceiling to stop it.

While this page is open the platforms move, and a line shows each one's way
(the one you are changing in orange). The ones that wait for someone show
what they do every few seconds. In walk mode you stand on them and ride them:
walk onto any whose top is level with where you are, or up to 30 cm over or
under it. They carry and turn you, sink or crumble under you, and a spring
throws you up. When one goes from under you, you fall, and are back where you
last stood on the floor. There is no jumping in walk mode, so the higher ones
are for the game.

The Start menu's Load has a ready-made **Platform hall** with one of each.
The file carries everything a game needs to move them (EXPORTS.md, Moving
platforms); jumps, falls and what a crusher does are the game's.

### Buildings (outdoor areas)

Buildings seen from outside, for towns and outdoor places: houses, shops,
market stalls, garages, flats, office towers, inns, adobe houses, walled
forts, dome houses and more, all made from one kit, so any of them can be
changed into any other. Indoors the page only says to make the space
outdoors first.

- **Add a building**: a starting type (House, Corner shop, Brick main
  street shop, Market stall, Garage, Workshop, Auto shop, Japanese school (anime), Corrugated shack, Terraced
  row, Walk-up flats, City block, Narrow night block, Block with a big
  screen, Office tower, Round glass tower, Inn, Adobe house, Stacked desert
  house, Walled fort, Capsule block, House with a dome, Dome complex, Tower and
  wing, Arch hut, Stacked containers, Log cabin). It stands in the middle of the area
  and is the one being changed. Up to 48 buildings.
- **Doorways stay clear.** Nothing stands in front of a building's
  ground-floor doors (a door, a gate, a garage door): 1.5 m out from it
  and 0.3 m past each side. Trees, rocks and other things can't be put
  there. A building can't be added, moved or turned so that its doorway
  would land on something already standing there; a note says so, and you
  move that thing first.
- **Building**: which one the page changes (with more than one). On this
  page the camera frames that building, boxed in amber; on a wing's rows,
  that wing.
- **Style**: restyles it and its wings at once: **Round futurist** (white
  render, rounded roofs, band windows), **Desert adobe** (cob, flat roofs,
  beam ends), **Dense city** (brick or concrete, AC units, fire escapes),
  **Storybook town** (timber framing, pitched shingle roofs). Change
  anything afterwards. The row shows the style it is in, **Mixed** when
  its wings are in other styles, or **Custom** once changed by hand.
- **Colours**: a colourway for walls, trim, doors and roof (and its
  wings), or **Custom** when the colours were chosen by hand.
- **Across** and **Back to front**: where it stands. **Width**, **Depth**
  (3 m to 40 m), **Floors** (1 to 30) and **Floor height** (2.6 m to
  4.5 m): from a hut to a long block or a high tower.
- **Faces**: the side its front faces (put it facing the street).
- **Form**: Boxy, Rounded ends, Stacked containers, Dome, Half-dome, Cone
  dome, Arch hut, Round tower, or Walled compound (a wall round the
  footprint with a gate, corner towers and an open yard: other buildings
  can stand inside it).
- **Ground floor**: Shopfront, House front, Lobby, Garage (roll-up door),
  Market stall (a counter), Service bays, School entrance or Plain (no
  door). **School entrance** (the **Japanese school (anime)**'s): three
  pairs of glass front doors under a canopy, up two low steps, with a plain
  entry behind them a character can run into (one pair on a narrow
  building). **Front doors** opens or shuts them; the export has every door
  on its hinge, so a game opens each one itself. **Doors along the front**
  moves them (and the clock tower) left or right. **Service
  bays** (the **Auto shop**'s): an office at the left (a glass door and a
  window), then as many 3 m bays as fit, each with a roll-up door, its
  housing and a lamp over it, and over them all a sign band in the accent
  colour with a stripe in the trim colour, its sign a picture like a
  shop's. Each bay is a real bay 6.5 m deep a car drives into (a door of
  the building). **Shutter** opens or shuts every bay; the export has each
  bay both ways (and lit inside at night), so a game opens and shuts each
  one itself. **Upper floors**: Windows,
  Outside walkways, Balconies, Band windows, Round windows, Glass curtain
  wall, Classroom windows (wide, in rows) or Plain. **Roof**: flat with a parapet, pitched, shed, rounded
  edge or rounded overhang; **Roof finish**; **Walls** (brick, render,
  siding, concrete, tiles, corrugated metal, timber boards, cob, all the
  owner's photo textures, round logs for a mountain cabin, and **Smooth plaster**: even and
  clean, only faintly marked under its window sills and at its foot) and the **Wall colour**, **Trim**, **Doors and
  frames** and **Roof colour**.
- **Shutter** (a compound's **Gate**, a school's **Front doors**): none,
  open or closed.
- **Back door**, **Left side door**, **Right side door** (a compound's:
  gates), each on or off: a door in that wall as well as the front's, on
  every form, in the building's own look, with a step down to the ground (a
  few steps where the floor stands higher). A dome's, a tower's and other
  round walls' stand in an arched porch; a school's are a pair of its glass
  doors that open. Left and right are as seen from the front. Where a wing
  or outside stairs leave no room, a note says so. Each has its own row
  under **Doors**, and a wing has its own switches.
- Extras, each on or off: **Corner towers** (a compound), **Sign board**
  (blank, for a game's own sign, or with a **Sign picture**, below), **Rooftop clutter** (a water
  tank, AC units; a turret and antenna on round forms), **Awning**,
  **Arched doors**, **Deck along the front**, **Beam ends**, **Timber
  framing**, **Air-conditioning units**, **Fire escape** (three floors or
  more), **Big screen** (a blank picture slot over its front that glows
  at night), **Side stairs to the walkways**, **Stairs up to the roof**,
  **Lit band round the roof**, and on a boxy building with a flat roof a
  **Clock tower** (a plain clock whose hands a game can turn; shown
  where one fits: a flat roof, from 10 m wide and 7 m deep) and a
  **Fence round the roof**.
- **Windows**: how they look. Nobody sees through any of them, so they
  suit any house: **Dark glass** (the sky and trees soft in it, never
  lit), **Plain glow** (the same glass, a warm light at night),
  **Curtains**, **Blinds** and **Dirty glass**. Turn on one, or several to
  share the windows among them; with none on, lit windows show the older
  painted rooms. **Curtains and blinds** is their colour, **Lit at night**
  how many have a light behind them. **One window** picks a single window
  by its number, side and floor to give it a look of its own, keep it
  always lit or always dark, or have it **Boarded over**. A window round
  a curve is one window. A wing has its own.
  A room's own windows (Openings page) take the same five from
  inside, in every window style and width (a tall window's own **Glass**
  comes back with **Its own glass**): **Looks like**, the cloth's
  colour, **Night outside** and **Boarded over**. Curtains hang from a
  rail and blinds from a box, in front of the frame.
- **Terraced houses**: splits its front into 2 to 8 houses side by side,
  each in its own shade, each standing level on the ground in front of
  it, so a row steps down a hill.
- **Pavement round its lot** (none to 6 m) and **Only across its
  front**: the streets' own pavement and kerb out from its walls, joining
  the street's pavement where they meet, so it sits on its lot like the
  buildings along a street (laid with the streets: the area needs at
  least one).
- **Fence round its lot**: **None**, **Picket fence**, **Farm fence** or
  **Steel bar fence** round the building, **Fence out from its walls**
  (0.5 to 8 m), **A gate at its front** (in front of its door:
  the steel fence's double gate; the wooden ones leave a way in) and **Fence colours**. It breaks like
  a street's fence (see Fence along it).
- **Walls that break**: **None**, **Its front** or **All round**. Each
  stretch of plain ground-floor wall a car fits through (2 m wide or
  more, between its doors and windows) and each shop window becomes a
  section a game can smash: cracked (a web of cracks, dented in),
  holed (a car-sized hole, rubble, a dark room behind) or caved in (all
  but its edges gone), or thrown apart in chunks with their weights. The
  rest of the building stands. Domes, towers, arch huts and walled
  compounds don't break (a note says so, and the export marks it).
- **Sign picture** (a shop, or an auto shop's front, with its sign board
  on): Blank, or one of 36 ready pictures of what the shop sells (fish,
  noodles, a guitar, tyres, records, scissors, boots...). No words: names
  are the game's. The board is filled with whole pictures however long it
  is, and it glows when the windows are lit.
- **Windows lit (night)**: most windows glow; about one in four stays
  dark, the same ones each time, so it looks lived in. The .glb has both
  looks.
- **No cracks**: every building's walls, trim, windows and floors meet
  edge to edge, so no thin line of sky shows along window heads, sills or
  floor lines, in the PS1 look or the clean one, here and in the .glb.
- **Doors**: each door (a wing's and a terraced house's too) **leads to**
  one of your saved rooms or a ready-made one. A game loads that room
  when someone goes in; the .glb marks every door with its room.
- **Wings** (up to 4): **Add a wing**, then where it **Joins** (left
  side, right side, back, or on the roof), how far along, and its own
  size, form, floors, finishes and extras: a dome on a box, a tower beside
  a wing, joined wings. **Remove wing** takes it off.
- **Remove building**.

**Pavement round its lot** lays the street's own paving round a building
or only across its front: flat, level with the door, straight-edged, and
joined to the street's pavement wherever they meet, however the street
bends.

Buildings stand on whatever ground is under them (land, streets, levels
and ramps), their ground floor at the ground just in front of the door.
On a hill a building stays level and the land is graded for it, the way
paving is: it stands on a level pad that reaches a metre past its walls
(so every door meets level ground), the hillside dug down to it uphill
and built up to it downhill, then easing back into the hill over a bank
as wide as the cut or fill is high. Each house of a terraced row gets
its own pad, so the row steps down the slope, the land blending from one
step to the next. A walled compound is only dug in where the hill is
higher than its gate (its wall stands on a stone footing where the land
falls away), and its yard keeps the hill's shape; its gate, like any
door, gets level ground in front of it, dug or built up. Streets and paths keep
their own grade. Where the land bends faster than its 1 m squares (round
a pad's edge, between two houses at very different heights) it is drawn
in finer pieces, down to a quarter metre, and anything placed or walking
on the land stands exactly on the land drawn, between the squares too. In an area past 100 m a
side the land is drawn in 2 m pieces instead of 1 m where that is within
2.5 cm of its shape and at least 5 m from any road, paved path or lot; by
roads, buildings, levels, water and the area's edge it keeps every metre.
What is drawn is what is stood and driven on. The land under a building is cut away, and each
building carries its own ground floor over exactly that cut, with a
skirt down to the land beside it (between a terraced row's houses: the
step), so if a game hides or swaps a building, the ground is still
there. Everything is in the exported room .glb (see EXPORTS.md,
Buildings).

### Surroundings (outdoor areas)

What closes an outdoor area in, so a road never runs out into empty sky.
Indoors the page only says so.

- **Backdrop**: what stands far off all the way round the area: None, Far
  hills, Wooded hills, Mountains, City skyline or Harbour. Between the
  area's edge and the backdrop the area's own ground carries on (grass
  runs on as grass, sand as sand, snow as snow) and fades into the
  distance; round a Harbour it is water, and by an Open sea it is the
  sea's own coast.
- **Open sea**: the water goes on past the area's edge as sea, out to the
  horizon.
  - **Sea at the back / right / front / left**: which sides it is on. The
    backdrop stays on the other sides and runs down to it in a coast. All
    four sides make an island.
  - **How far in** (one for each side): how far over the land it comes,
    digging its own bed. At 0 it only fills land already lower than its
    level, so a coast you shape with the brush (Terrain) is its shore.
  - **Sea level**: From the land (just under the lowest of its shore), or
    Set, with its **Height**.
  - **Islets**, **Headland and lighthouse**, **Ships**: what stands far
    out on the horizon.
  - **Depth**, **Colour**, **Shore**, **Wet sand**, **Surf foam**,
    **Frozen**: as for a lake.

  If a lake or a river already reaches the side, the sea carries on from
  it, at its height and in its colour. An area that has no terrain yet
  gets one, its ground kept as it is. No side on: no sea.
- **Wires**: Off or On. On hangs wires from pole to pole between the
  area's utility poles (Objects, Street group). With fewer than two poles
  near each other there is nothing to hang them on.
- **Tree and rock walls**: a wall of cedars or dark pines, a cut rock face or an earth bank, that
  follows a street round its bends and up its slopes. It needs a street
  (Terrain, Streets). Up to 24.
  - **Add a wall**: Wall of cedars, Wall of dark pines, Cut rock face or Earth bank. It goes along the
    street the wall you were changing is on (else the first street), on
    its left, or its right if the left is taken.
  - **Wall**: which one you are changing, when there is more than one.
  - **Kind**, **Colourway**.
  - **Along** (which street), **Side** (Left or Right of the way the
    street was laid), **From** and **To** (where along the street it
    starts and ends), **Out from the road** (0 to 12 m beyond the pavement
    or guardrail).
  - **Height**: cedars 8 to 18 m, pines 8 to 20 m, rock 1.5 to 9 m, an earth
    bank 0.5 to 4 m on level ground (where the land rises behind it, it is
    as high as that).
  - **Remove this wall**.

  Where a wall would cross another road, a building, a bridge, water or
  the area's edge it stops and starts again past it. A wall is solid: a
  car does not go through it.

All of these are saved with the area and are in its `.glb` (EXPORTS.md,
"Forest and industrial areas").

### Place

**By touch (or mouse)**: choose a thing on the Objects or Openings page; it
is in your hand here. Tap the floor to move it there, then **Put down**.
**Turn** turns it, **Put away** lets go of it. With nothing in hand, tap a
thing in the room, then **Pick up**, **Turn** or **Copy** it. Dragging still
turns the camera. Red means it does not fit there, and a note says why.

With a controller or keys, the d-pad moves the cursor over the floor.

| Button | Key | What it does |
|---|---|---|
| A | Enter | Put down what is in hand / pick up what is here |
| B | Esc | Put away what is in hand / pick up |
| X | C | Copy the thing here; with nothing to copy, or something in hand, up on the deck and down again |
| LB / RB | Q / E | Turn it (for a door: its way of opening) |
| Y | K | Colour: the thing's colourway grid (or camera mode) |

- Notes show what is in hand, what is here, what it stands on, and why
  something does not fit.
- Things stack on surfaces (a lamp on a table).
- **Level** (or Page Up / Page Down) puts the cursor on a deck.
- **Colour**: each object has its own look plus a few of the world's
  colourways.

### Logic

Pick a thing from the list (or click it in the room). Then:

- **State**: for example a lamp off / on / broken, a TV off / on / static,
  a container closed / open / locked / empty, a door closed / open / locked.
- **Link to…**: make it work other things. A wall switch toggles a lamp, a
  lever opens a door, a key unlocks a chest. Point the cursor at each target
  and press A to link or unlink; B is done. Links show as arcs. Up to 8 links
  each.
- **Contents**: what a container holds (pick from a list or type a name; up
  to 12 things).
- **What it says**: the text of a sign, book, poster or note (up to 200
  letters).
- Under that, every thing's state at a glance.

### Battle (battle settings)

Makes the room or outdoor place a setting for a turn-based battle: where
the party and the enemies stand, and the camera the battle is seen
from. Indoor battles are made in a room, outdoor ones on a terrain or
outdoor area. Only the places go in; what happens in a battle is up to
the game.

- **Set up a battle**: four party spots in a row facing three enemy
  spots across the middle, and a battle camera. Where a building, a big
  thing, water or a steep slope is in the way, both sides go on the
  nearest clear ground instead, never in it or off the edge.
- The page looks through the **battle camera**. Turning or zooming the
  camera leaves it; **Look through the battle camera** goes back.
- On the ground: blue rings are the party's spots, red rings the
  enemies'. Each has a tick showing which way it faces (each side faces
  the other). A purple ring is one huge
  enemy's; teal rings are parked vehicles.
- **Move the spots**: the d-pad moves the cursor; A picks up the spot
  there (it turns amber) and A again puts it down where the cursor is;
  B lets go of it, and B again is done. With a mouse or touch, click or
  tap a spot, then click or tap where it goes. Two spots can't be closer
  than 0.6 m.
- **Party**: 1 to 4 spots. **Enemies**: 1 to 6 spots. New ones go on
  along their row.
- **Huge enemy**: None or One: the spot of a boss that stands alone in the
  group's place. The set-up can hold both; the game uses one or the other.
  It goes behind the group, where there is the most clear ground round it
  (up to 7.5 m each way).
- **Parked vehicles**: None to 4 spots, for a game where the party's
  cars, tanks or mounts stand in the fight. The first goes behind the
  party, the rest along a row, each with a vehicle's whole length clear
  where the place has the room; move them like any spot. What stands on
  them is the game's choice. They point at the enemies; one that came with
  a ready-made battle place keeps its own way when moved.
- **Battle camera from this view**: the camera as you have turned it
  becomes the battle camera. **Frame both sides** goes back to the camera
  that frames every spot by itself (it moves with the spots, and goes
  round or over whatever stands in its way).
- **Backdrop** (outdoors): None, Far hills, Treeline, or Hills and trees.
  These are silhouettes past the area's edge, hazed into the sky, with
  ground running out to them, so the edges of the battle don't look
  empty. The sky's colour (time of day) is the Room page's **Sky**.
- A note warns when something (a thing, a building, water) is on a spot:
  for a parked vehicle anywhere under its body, someone's spot or another
  vehicle too; for the huge enemy anywhere under its feet. A small room
  often has no such place, and the note says so.
- **Take the battle set-up away** (undo brings it back).
- In **Walk around** the backdrop is left out.

Saved with the room. In its `.glb` the spots are empty nodes
(`battle_party_0`..., `battle_enemy_0`... and `battle_vehicle_0`...), the camera is a real glTF
camera (`battle_camera`), and the backdrop is `battle_backdrop` (see
EXPORTS.md, "Battle set-up"). The rings are only in the editor.

### Spots (marked spots)

Named points a game puts things at, in a room or an outdoor area:

- **Add a start / exit / person / chest / shop counter / bed / parked
  vehicle spot** puts one on the cursor's square (not on top of another;
  up to 16 of each). A shop counter spot faces the way the shopkeeper
  faces; a parked vehicle spot faces the way its nose points. The spots
  only mark the places: what a game does at a counter, a bed or a parked
  vehicle is the game's.
- **Move the spots**: the d-pad moves the cursor, A picks up the spot
  under it and puts it down, X (R on a keyboard) turns it an eighth, B is
  done. A click or tap does what A does.
- **Spot** chooses one to change: **Facing** (in eighths of a turn),
  for an exit **Leads to** (a saved or ready-made room's name, like a
  building's door), and **Take this spot away** (undo brings it back).
- On the ground: green rings are starts, amber exits, blue people, gold
  chests, pink shop counters, violet beds, teal parked vehicles; a tick
  shows the way each faces, a white ring the chosen one.
  A spot on a deck stands on the deck.

Saved with the room. In its `.glb` each is an empty node named
`mark_start_0`, `mark_exit_0`, `mark_npc_0`, `mark_chest_0`,
`mark_shop_0`, `mark_bed_0`, `mark_vehicle_0`... (see
EXPORTS.md, "Marked spots"). The rings are only in the editor.

### Walk around

Start menu → **Walk around**. Pick who walks: Juno, Kei, Bo, or one of your
characters (they are only read, never changed).

- Left stick (or d-pad) walks; push all the way to run. Right stick turns
  the camera; LB/RB turn it an eighth; R3 puts it behind them.
- A does what the prompt says: open or shut a door, drawer or chest (it says
  what is inside), switch a lamp, TV or arcade, pull a lever, use a key,
  read a note, sit down, ride a ride. X does its second thing (start or stop
  a ride). B stands up, or goes back to editing.
- Keyboard: WASD or arrows walk, Shift runs, Q/E turn the camera, Enter is
  A, R is X, Esc is B.
- By touch: a finger turns the camera, the prompt is tapped, and the X in
  the corner goes back to editing.
- Walkers stay on the floor, go round furniture, and climb stairs and ramps.
- Back in the editor, the room keeps the states the walk left (one undo
  step).

### Ready-made rooms

**Load room** (Start menu) has the ready-made rooms (bedroom, skater
bedroom, kitchen, living room, office lobby, garage hangout, back yard,
L-shaped loft, big hall, mezzanine, RiverFlair fun park and more), an
**Apartments** tab with the 30 rooms of the Sunny Court apartment building
(units, halls and stairwells; in walk mode doors lead from room to room),
a **Dungeons** tab (below), and **My rooms**.

**Dungeons.** Ready-made dungeons of several rooms on two levels, each in
its own photo finishes (walls, floors and ceilings from the owner's photo
textures: pick them in Surfaces for any room):
- **Echo Cave** (cave rock, ochre rock, crystal rock, cave dirt, scree;
  rough rock walls, rough archways): the Mouth (in from outside: ferns,
  boulders), the Glow Gallery (crystal clusters) and a Side Nook
  (stalagmites) on level 1; from the gallery a passage comes out on a rock
  ledge high over The Drop, stairs down to level 2, the Deep Chamber
  (stalagmites, mossy rock) and the Hoard (crystals, an open treasure chest
  and a barrel from the Item Creator).
- **Moss Ruin** (ruin blocks, rose stone, coursed stone, flagstones, mossy
  stone): the Gatehouse (in from outside, crumbled and open to the sky: a
  broken inner wall, rubble, a broken pillar), the Pillared Court (crumbled,
  open to the sky: three standing pillars, a broken one with its fallen
  drums, a crumbled wall) and a Shrine with a raised dais between two
  pillars on level 1; from the court an archway comes out on a stone ledge
  over the Crypt Stair (worn steps, fallen blocks), down to level 2: the
  Crypt (pillars, one broken; its lever unlocks the vault's plank door) and
  the Vault (two chests, rubble).
- **Old Drain** (sooty brick, grimy tile, stained concrete; arched
  ceilings): the Entry (in from outside: pipes, wheel valves, a grate,
  rubble, a pool of sewage), the Main Tunnel (an arched brick tunnel: a
  channel of sewage down the middle between two stone walkways behind
  low kerbs, a dry landing at each end where the ways in and out are,
  grates and rubble on the walkways) and the Pump Room (control panel,
  pipes, valves, a press, drums) on level 1; from the tunnel an archway
  comes out on a ledge over the Overflow, stairs down to level 2: the
  Overflow, the Cistern (a stone island with a low kerb in standing
  sewage; its lever unlocks the lair) and the Lair (chests, a drum,
  pipes, rubble, fallen blocks).
- **Rust Works** (rusted sheet, teal sheet, dock concrete, cracked slab,
  tread plate; a factory, level 1 the ground): the Loading Dock (in from
  outside through a roll-up shutter: a conveyor running in, loaded
  pallets, drums, crates, a control panel, a steel column), the
  Production Hall (presses, conveyors, steel girders, factory windows, a
  steel mezzanine along the back with its stairs; a switch unlocks the
  storeroom) and the Storeroom (stock in rows: pallets, drums, a barrel,
  crates) on level 1; from the mezzanine a door up to level 2: the
  Control Room (three control panels, pipes, a filing cabinet, a desk)
  and the Foreman's Office (workbench, desk, filing cabinet, crate).

Dungeon dressing (Objects, **Dungeon** group, plain models for any room):
stalagmites, a crystal cluster, a stone pillar, a broken pillar, fallen
blocks, rubble, a crumbled wall, wall pipes, a wheel valve, a floor grate,
a press machine, a loaded pallet, a steel I-beam girder, a wall control
panel (vents, door seam, gauges) and a conveyor, plus sewage water (a
pool for any floor or walkway) and a sewer channel (sewage between stone
lips, a sill at each end: laid end to end down a tunnel). The metal,
wood, cardboard and water on them are the owner's photo textures, not
flat colours.

Dungeon workings (Objects, **Dungeon** group too): 24 things a player uses
or avoids in a dungeon. Each has its states (on Logic, **State**), given
here in brackets:
- **Switches**: a **Wall lever** and a **Floor lever** (off, on), a
  **Pressure plate** (up, down) and a **Crystal switch** (off, on: its
  crystal glows). Link them to what they work, like any switch.
- **To push**: a **Push block** of stone and a **Push crate**, a metre each
  way (no states).
- **Ways through**: a **Portcullis** and a **Sliding stone door** (closed,
  open), a **Cell door** (closed, open, locked), a **Floor hatch** with the
  top of its ladder under the lid (closed, open), a **Wall ladder** (no
  states), a **Moving platform** (low, high) and a **Cracked wall** (whole,
  broken).
- **Traps**: a **Spike floor** (up, down), a **Swinging blade** (still,
  swinging), a **Dart slot** for a wall (ready, fired), a **Flame jet**
  (off, on) and a **Crumbling tile** (whole, shaking, fallen).
- **Fixtures**: a **Warp plate** (off, on: it glows), a **Wall torch** and a
  **Brazier** (off, on, broken: the fire shows while on), a **Hanging cage**
  for the ceiling (up, down), a **Chain winch** (stopped, turning) and an
  **Item altar** (empty, holding; a small thing can stand on it).

Each comes in four finishes, one for each kind of dungeon. Its **Look** (on
Logic) swaps between **Original** (the cave's purple-grey rock and rusted
iron), **Ruin finish** (sandstone and brass), **Sewer finish** (stained
concrete and green painted iron) and **Factory finish** (concrete, scratched
steel and hazard yellow). The export carries all four.

The Room Creator shows a flame or a glow as the state has it, and the ways
through as they are set: a portcullis, cell door, stone door or floor hatch
set to **Open** stands open in the picture and in the `.glb`, and a game can
still shut it and open it again. The rest (levers, plates, traps, the cage)
are drawn as they start; their state is saved, and what moves is a part of
its own with how far it goes, so the game moves it (EXPORTS.md, Dungeon
workings).

Rooms join by open passages; a ledge's stairs lead to the next level. In
walk mode **Go in to ...**, **Go down to level 2** and **Go up to level 1**
take you through. Every room carries its marked spots: a start where you
come in from outside, an exit just inside every way through (named for
the room it leads to), people and chests. Exports: each room is its own
`.room.json` and `.glb`, and a `.building.json` joins them (EXPORTS.md,
Dungeons).

**New dungeons from a number.** At the top of the Dungeons tab are **New
cave**, **New ruin**, **New sewer** and **New factory**. Pick one and a
number is offered; take it as it is (Done, or Start on a controller) and
a new dungeon of that kind is made from it and opened at its way in:
other rooms, other sizes, doors, stairs, the locked door and its lever,
chests, water and rubble all somewhere else, in the same finishes and
with the same things as the ready dungeon of that kind. Its name ends in
its number (Hollow Grotto 4821), and the message says so. To get the
same dungeon again later, pick the same kind and type that number over
the one offered: the same number always makes the same dungeon. Each
kind's own number (cave 1987, ruin 1998, sewer 2001, factory 2003) is
its ready dungeon. Every new dungeon is checked by walking it before you
see it: every room can be reached from the way in, the lever before its
locked door, and nothing stands in a doorway. The new ones made this
session are listed in the Dungeons tab above the ready ones (the newest
first, twelve at most), walk mode goes through them room to room, and
they are offered under Export whole place and in the Game pack's Whole
places. A room you save from one finds its dungeon again by the number
in its name.

**Export whole place** (Start menu, Save page) writes a whole dungeon or
the whole apartment building for a game in one go. Pick the place (the
one the room on screen belongs to is first): Sunny Court, Echo Cave, Moss
Ruin, Old Drain or Rust Works. You get one folder named after it with:
- `<place>.building.json`: the list of rooms and which door leads to
  which room;
- for every room, `<key>.room.json` (the room, as the Room Creator opens
  it) and `<key>.glb` (its model, the same file **Export 3D model**
  writes, with its skid marks and other times of day beside it).

If you changed the room on screen (and kept its doors), it goes out as
you changed it; the other rooms go out as made. A dungeon is about 3 MB,
Sunny Court about 26 MB. Where it goes: Windows and Linux:
`Documents/Character Creator/<place>`; Android: `Asset Locker/Places/<place>`.
The Game pack (section 15) can take whole places too.

**Export in tiles** (Start menu, Save page; outdoor areas) writes a big area
as a folder of square pieces, so a game loads only those round the player:
- **Tile size**: 32 to 192 m a side (96 m unless you change it). Smaller
  pieces are lighter to load, bigger ones are fewer.
- **Other times of day**: which of them come too, when the area is set to a
  time of day.
- **Folder**: `<name> world` in `Documents/Character Creator` (Android:
  `Asset Locker/Worlds`), or a new one beside it.
- **Only what changed since the last export**: exporting again into the same
  folder writes only the pieces your changes reach; the button says how many.
  A change to the whole area (its size, sky, time, rain, a race track) writes
  them all.

It works in the background: a bar shows how far it is, you can leave the page
and go on building, and Stop keeps what is finished, so the next export goes
on from there. A big town takes minutes.

Camera shots: From the corner, From the front, From above, Low down,
Inside. The walls on the camera's side cut away so you can see in.

Saving: Asset Locker Presets (kind `room`) and its `.glb` in Models, both on
every save. Export: `.glb` (with its skid marks pictures beside it: see
Skid marks below) and `.png`.

**States in the `.glb`.** Every object takes all its states into the file,
so a game can switch them as the creator does: a lamp, TV or cabinet's glow
parts have both their lit and their dark material (on, off, broken, static),
and every look (a swap, more looks, food looks with their own toppings and
fillings) is there, the ones not shown hidden. A broken arcade cabinet's
screen is dark and cracked; that pane is in the file too, shown only while
`broken`. The object's extras say which
flags and states show what (`switch`). Lids, doors and ride parts move on
their pivots as before. Details: EXPORTS.md, Room `.glb`, States.

### Skid marks

Every ground has the skid marks a car or vehicle would leave on it, made
to match every tyre tread (the Car Creator's tyres and the Vehicle
Creator's treads):

- **Rubber** (black rubber) on hard ground: asphalt, concrete, paving,
  pavements, kerbs, tiles, wooden floors, dungeon stone.
- **Torn turf** on grass: pressed flat as it rolls, torn down to the dirt
  when it skids.
- **Mud** on dirt and earth, **Sand** on sand, **Wet sand** on wet sand,
  **Gravel** on gravel, stones and pebbles.
- **Snow** on snow; **Slush** on slush, icy paving and frosted cobbles.
  When an area has snow, its roads take slush and the rest snow.
- None on carpet, foam mats or ice.

The kinds of mark: rolling print, braking skid, sideways slide (yaw),
scuff, burnout and ABS dashes on hard ground; print, braking, slide and
burnout on soft ground. Popped tyres leave two more on every ground: a
flat tyre's wide smear and a bare rim's scrape (two pale gouges). Each comes as a start, a middle that repeats,
and an end.

Every mark also has a **blood version**, for a tyre that has just run
through blood: a pool where it started, the mark printed in dark red,
thinning and browning as the tyre dries over a few metres, then gone.
On soft ground the rut stays under it. Its pictures go beside the room's
file too (`<name>.skid_rubber_blood.png`...); how long a tyre stays
bloody is up to the game.

You don't place them in the creator: a game lays them behind its wheels.
The room's export carries what it needs: its `.glb` says which marks go
on each of its grounds (and at every point of a terrain), and a picture
of each set used goes beside it (`<name>.skid_rubber.png`,
`<name>.skid_turf.png`...; in a game pack too). The car or vehicle's
export says each tyre's tread. Details: EXPORTS.md, Skid marks.

---

## 12. Monster Creator

Makes monsters on their own skeleton, with their own moves. Today the
creator offers the **spider**, the **bat**, the **rat**, the **dog**, the **cat**, the **slime**, the
**scorpion / crab**, the **walking mushroom**, the **fairy**, the **junkyard dog** and four bosses, the
**junkyard ape**, the **junkyard snake**, the **junkyard bird** and the
**junkyard cat**. The **Monster** row at the top
of each kind's first page switches between them (each starts from its own
first monster; Undo brings the last one back). Each kind has its own
categories, pages and moves.

### Spider

- **Body**: Shape (carapace, waist, abdomen, fan, hair), Sizes (overall
  size, carapace, abdomen), Markings.
- **Legs**: Legs (number of legs: four, six, eight, ten or twelve; leg type,
  front legs, stance) and Leg look (marks, finish, length, thickness).
- **Eyes & jaws**: Eyes and Jaws (jaws, jaw size, palps).
- **Colours**: Colourway and Colours.
- **Moves**: pick a move to watch: idle, battle idle, walk, run, bite, web
  shot, leg spear (heavy: it rears up, then leaps in on its front legs), leg
  jab (quick), leg scythe (hits everyone: its front legs sweep across one
  after the other), venom spray (over everyone, poison), drum for help, hit,
  guard, dodge, KO, victory. Every move goes into the exported `.glb`.

Some choices are greyed out with a reason (for example feelers need six legs
or more).

Camera shots: Whole monster, Side, From above, Eyes and jaws, Abdomen.

### Bat

- **Head**: Head (Monster row, head shape: round, fox, pug, snout, dome,
  bulldog; eyes: beady, tiny, big, huge; eye look: glossy, ringed, glowing,
  milky), Ears & nose (ears: pointed, rounded, long, funnel, small, joined,
  ribbed; tragus; nose: plain, dog, tube, leaf, spear, trident, horseshoe,
  pad; teeth: hidden, fangs, long, sabre, tusks, jagged), Sizes (head, ears,
  nose, fangs).
- **Wings**: Wings (wing shape: standard, broad, narrow, bent, fox; edge:
  smooth, scalloped, ragged; thumb; wingspan 0.25 to 5 m; wing width) and
  Wing look (membrane markings; solid or sheer, see-through wings).
- **Body**: Body (build: slim, stocky, round, long; fur: short, shaggy, ruff,
  woolly, bare; fur markings), Tail & feet (tail: enclosed, none, short,
  sheath, free, mouse; feet: small, talons), Sizes (body, legs, tail).
- **Colours**: Colourway (20, some with sheer wings) and Colours.
- **Moves**: hanging upside-down (idle), hover, battle idle, fly, glide,
  crawl, bite, screech, swoop (heavy: climbs back, then drops feet first),
  wing slap (quick), gust (three great beats at everybody), dizzy song
  (confuses), calls for help (wheels up high and shrieks), dark flare (a
  power-up: wraps up small, then bursts open), hit, guard (wings wrapped), dodge (barrel roll), KO, victory
  (a flip). The preview starts on the hover.

20 ready-made bats (Load): Fruit Bat, Flying Fox, Long-eared, Horseshoe,
Vampire, Leaf-nosed, Spear-nosed, Trident, Tube-nosed, Free-tailed,
Mouse-tailed, Bulldog, Hoary, Ghost, Bent-wing, Sheath-tailed, Spotted,
Candy Pipistrelle, Night Terror, Red Bat.

Camera shots: Whole monster, Side, From above, Face, Tail, Flying room (the
Moves page: room from the ground up to where it flies). At rest the bat
flies with its wings spread; the `.glb`'s origin is the ground under it.

### Rat

- **Head**: Head (Monster row; head: pointed, blunt, broad, round, cheek
  pouches; nose: small, button, broad, split; eyes: standard, small, big,
  bulging; eye look: glossy dark, bright colour, odd-eyed, glowing), Ears &
  teeth (ears: standard, round, large, tall, small, dumbo; teeth: incisors,
  hidden, buck, big, overgrown, coloured by the Teeth colour, e.g. orange;
  whiskers: long, short, wild, droopy, none), Sizes (head, ears, whiskers,
  teeth).
- **Body**: Body (build: standard, slender, heavy, round, long; coat:
  smooth, shaggy, coarse, woolly, rex, double rex, hairless), Markings (self,
  hooded, capped, berkshire, irish, variegated, dalmatian, roan, blaze,
  masked, himalayan; fur finish: plain, agouti, silvered), Sizes (length 0.08
  to 1.2 m, body bulk).
- **Legs & tail**: Legs (standard, long, short, kangaroo hind legs, digging
  claws; leg length) and Tail (long, short, thick, tufted tip, bushy, none;
  look: plain, ringed, pale tip, two-tone; tail length).
- **Colours**: Colourway (18) and Colours (fur, belly, markings, skin, eyes,
  teeth, claws, whiskers, inside ears and mouth).
- **Moves**: idle (sniffing), battle idle (alert), walk, run (kangaroo legs
  hop), creep, investigate (rears up), relaxed (lying down), happy, nervous,
  startled, irritated, aggressive (arched back), sick, bite, squeal, pounce
  (heavy: rears back, then leaps on its foe), scratch (two quick rakes),
  filthy shake (poisons everybody), call for help, hit, guard (curled up),
  dodge (a hop aside), KO, victory (hops on its hind legs). The preview
  starts on the idle.

26 ready-made rats (Load): Brown Rat, Roof Rat, Wood Rat, Rice Rat, Pocket
Gopher, Pocket Mouse, Kangaroo Rat, Kangaroo Mouse, Giant Pouched Rat,
Woolly Rat, Giant Forest Rat, Giant Ground Rat, Tree Rat, Coypu, Hopping Rat,
Lab Rat, Hooded Rat, Dumbo Rat, Rex Rat, Hairless Rat, Manx Rat, Dwarf Rat,
Dalmatian Rat, Blaze Rat, Plague King, Masked Rat.

Camera shots: Whole monster, Side, legs, Markings, Face, Tail, Moving room
(the Moves page: room to rear up and hop).

### Dog

One skeleton for every dog, with a dog's real legs (elbow back, knee forward
by the belly, hock back), so every move plays on every build.

- **Head**: Head (Monster row; head: standard, long, blocky, short, pointed;
  eyes),
  Ears (prick, tipped, button, rose, drop, long, bat), Sizes (head size,
  muzzle length, ear size, neck length).
- **Body**: Body (build: standard, slender, heavy, long and low, small;
  coat: short, medium, long, wire, curly), Markings (pattern: solid,
  patches, saddle, spots, brindle, coloured head and ears; points: none,
  socks, blaze, mask, tan points, greying muzzle), Collar (none, plain, tag,
  studded, chain, bandana), Sizes (size 0.18 to 1.0, body bulk, body
  length).
- **Legs & tail**: Legs (leg length) and Tail (otter, sickle, curled, whip,
  plume, bob, screw; tail length).
- **Element**: what makes it an electric one. Three choices, mixed as you
  like:
  - Skin: an old lightning scar, faint, from its withers down one leg and
    along its side.
  - Parts: sparks between its teeth as it bites, snarls, barks and howls; a
    scruff that rises when it fights; current that runs up its back into
    its bite; or all of them; and how big. It is dark in between.
  - Effect: a spark off it now and then.
  - Colours: the glow and its brightest part.
- **Colours**: Colourway (13) and Colours (coat, pattern, underside, points,
  nose and pads, eyes, claws, tongue and mouth, collar, tag and studs; a
  dog with no points or no collar says so in place of their colours).
- **Moves**: friendly: idle, walk, trot, run, creep, sniff, sit, lie down,
  rest, sleep, bark, happy (tail wag), scratch, beg, nervous, scared,
  irritated, sick. Enemy: battle idle, threat, bite, howl, hit, guard,
  dodge, KO, victory (a play bow). A game uses either set or both. The preview
  starts on the idle.

Its paws stay planted while they are on the ground in the walk, trot, run
and creep. Whatever the build, nothing goes through the ground: a low dog
crouches and bows only as far as it has room, long ears lie out flat when
the head is down, and a long tail trails along the ground.

14 ready-made dogs (Load): Golden Dog, Black and Tan Guard, White Bulldog,
White Pup, Old Black Dog, Yellow Dog, Scruffy Terrier, Lean Runner, Low
Rider, Pocket Pup, Snow Fox Dog, Spotted Coach Dog, Woolly Water Dog, **Lightning Hound**
(electric).

It blinks, and sleeps with its eyes shut.

Camera shots: Whole monster, Side, legs, From above, Face, Tail, Moving room.

### Cat

It shares the dog's skeleton and pages, with a cat's own body, face, coats
and moves, and it can have an element (fire).

- **Head**: Head (standard, wedge, round, flat-faced, broad, big cat; eyes:
  slit pupils, wide pupils, half shut, narrow and wild), Ears (upright,
  large, small, tufted tips, folded forward, curled back, small and round),
  Sizes.
- **Body**: Body (build: standard, slender, round and low, large, kitten,
  big cat with heavy shoulders; coat: short, medium, long, curly), Markings (pattern: solid, tabby
  stripes, spots, tortoiseshell, colourpoint, patches; white markings: none,
  socks and tail tip, chin and bib, white below), Collar (none, plain, tag,
  studded, bandana), Sizes (size 0.12 to 1.4: a kitten to a panther taller than
  a table; length; shoulders and thighs).
- **Legs & tail**: leg length, paw size; tail (long, carried up, fluffy,
  bobtail, long and thick) and its length.
- **Element**: what makes it a fire cat. Three choices, mixed as you like:
  - Skin: embers in the fur (hair tips burning in clumps) or glowing lava
    cracks (black crust, split and lit from inside;
    they run on from the body into the head and legs).
  - Parts: flames on the tail, along the back, both, or both and the paws;
    and how big they are. They burn upright in every move and blow back
    when it runs.
  - Effect: embers rising off it all the time.
  - Colours: the glow, and its hottest part (blue fire, green fire...).

  Shuffling everything leaves the element as it is; shuffling on the
  Element page changes only the element.
- **Colours**: Colourway (14) and the same ten colours as the dog.
- **Moves**: friendly: idle, walk, trot, run, stalk, sniff, sit, loaf, lie,
  rest, sleep, stretch and yawn, wash, meow, pleased, scratch, pounce,
  nervous, scared, irritated, sick. Enemy: battle idle, hiss with its back
  arched, swipe and bite, yowl, hit, guard, dodge, KO, victory.

15 ready-made cats (Load): Black Cat, Marmalade Tom, Ginger and White, Brown
Tabby, Calico, Round Grey, Cream Longhair, Tabby Kitten, Temple Cat, Folded
Ears, Alley Boss, Ember Prowler, Curly Cat, **Fire Cat** and what it grows
into, **Burning Panther** (1.15 m at the shoulder).

Dogs and cats: with several sliders pushed to their ends (very short legs
under a deep body), a paw can touch the body in a scratch, a swipe or a
wash. Nothing is locked: the exported file marks which move and how far
(`fitMarkers.moves`), so a game can choose another move.

### Slime

- **Body**: Shape (Monster row; shape: dome, mound, puddle, cube, jelly
  cube, rounded jelly cube, pyramid,
  moulded jelly, tower, wave crest; surface: smooth, lumpy, drippy, bubbly,
  honeycomb, mossy, spiny and veined, seeded like a strawberry, raw marbled
  meat, a folded brain, bare wet flesh), Finish (clear jelly, cloudy, glowing,
  solid; foot: plain, spreading pool, thick wet pool, droplets; veins: none, or
  raised and beating, half sunk in the skin), Sizes (size 0.1 to 3 m,
  height, width).
- **Face**: Face (eyes: round, dots, sleepy, angry, glowing, beady, one big
  eye, one big bloodshot eye, many eyes, on stalks, none; mouth: smile, cat
  mouth, small and round, frown, gaping, fanged maw, a big mouth with teeth and
  gums, none), Sizes (face height, eye size, eye
  spacing, mouth size).
- **Tendrils & top**: Tendrils (none, two nubs, two arms, four tentacles,
  six tentacles; tendril length) and On top (nothing, sprout, cherry, leaves
  and a stalk, snow cap, feelers, horns, spike ridge).
- **Inside**: what floats in the jelly (nothing, bubbles, a nucleus, bones,
  a skull, skull and bones, coins, a sword, coins and a sword, or something it
  swallowed: an old skull, rusty armour, a sword and shield, all of them) and
  its size. What it swallowed gathers bubbles that rise off it, and has two
  rows more: Digested (still whole, part eaten away, mostly gone, some more
  than others) and the skull's lower jaw (on, gone).
  Greyed out on a solid slime (you could not see it).
- **Element**: a skin, parts and an effect, mixed as you like: electric (what
  glows in it), or rock: the same six stone skins as the scorpion's, and
  crystals growing out of it, geodes broken open in its sides and top, or
  fool's gold in cubes; Element part size sets how big. A stone skin wants the
  Solid finish to look like a block of stone. The stones ride on the skin as it
  wobbles and melts: crystals keep their shape, a geode gives with it.
  **Rock: made out of stones** makes the slime itself a heap of rocks, on every
  shape: no jelly at all. Its tendrils, horns, spikes and the ledges over its
  eyes are stones as well, and crystals, geodes and fool's gold sit in stones
  of it that are broken open. The stones shift on each other as it moves and
  tumble apart when it is knocked out, and lie on the ground then. Its battle
  moves start from its battle idle and go back to it, its blows land on their
  moment, and its tendrils keep to their own sides. What bare rock cannot have (most
  surfaces, veins, a clear finish, things inside, a curved smile) is left off,
  and the exported file says which and why.
- **Colours**: Colourway (23) and Colours (jelly, deep colour, eyes, mouth,
  teeth and fangs, bone, gold, steel, top, and, only where it has them, fat,
  gums and tongue, veins; the jelly colour tints the clear
  body).
- **Moves**: idle (jiggling), battle idle (bouncing), walk (a squishing
  slide), run (bounding hops), creep, resting (melted low), happy, scared
  (shivering), aggressive (reared up), lunge, spit, body slam (heavy: leaps
  high and splats), lash (quick: a tendril, or a lump of its front when it
  has none), splash (sticks everybody down), swells up (a power-up), calls
  for help (stretches up tall and waves), hit, guard (pulled in flat), dodge
  (a hop aside), KO (melts), victory (springing). The body squashes and
  stretches as it moves.

Meat, brain and bare flesh, the raised veins and the big mouth each go on any
slime, in any mix, and look best with the solid finish. The brain's folds and
the meat's muscles are really cut in, and run on over every edge. The veins
beat all the time, faster in a fight. The big mouth gapes in the aggressive
move, and its lunge is a bite: wide open, shut on the blow, then a swallow. On
a puddle it lies open on top, wide and round, and bites upwards. Eyes on these
bodies sit in a lid of their own and ride on the skin whole as it folds.

Eyes and mouth keep clear of each other on every slime, also with the mouth at
its widest: of many eyes, one that would be in its way sits elsewhere, and a
pair or a big mouth gives a little. A small, gaping or fanged mouth opens along
the skin and stays on the body in every move. On a flat slime the big mouth
stays over its foot: it is pressed only as flat, and opens only as wide, as its
foot still stands on the ground.

The jelly cubes have flat bowed sides, a soft edge the light gathers in and a
top that dishes in. They wobble like jelly: the foot holds, the top lags,
swings back and goes on swinging, less each time; a small one shivers fast, a
big one rolls slowly, and what is inside goes along a little late.

Every slime is round and smoothly shaded, its spikes, horns and tendrils
included; one carrying a lot is cut a little coarser, so none goes over 3,200
triangles (with a lot on it, it shows fewer of the things it swallowed).

37 ready-made slimes (Load): Green Blob, Ice Cube, Toxic Puddle, Sand
Pyramid, Sprout Slime, Cherry Jelly, Bone Cube, Treasure Cube, Moss Mound,
Glow Dome, Amber Wave, Honeycomb Mass, Ooze Brute, Tentacle Ooze, Tar Maw,
Sludge Horror, Bubble Buddy, Lava Blob, Cyclops Jelly, Sword Swallower, Bone
Puddle, Feeler Blob, Thorn Jelly, Ghost Ooze, Blue Blob, Jelly Cube, Dungeon Cube,
Black Jelly, Squishy Cube, Strawberry Cube, Meat Cube, Brain Cube, Mouth Cube,
Deep Light, **Stone Cube** (made out of stones), **Geode Cube** (stone all
through, geodes in its sides),
**Quartz Jelly** (dark jelly, quartz growing out).

Camera shots: Whole monster, Side, From above, Face, Back, Inside (through
the jelly), Moving room (the Moves page: room to hop and dodge). The caption
shows how tall it is.

### Scorpion / crab

One kind for scorpions, crabs and anything between: every part fits every
other, so a crab's shell can carry a scorpion's tail, a scorpion can wear
a hermit's spiral shell, and so on.

- **Shell & back**: Shell (Monster row; shell: scorpion plate, round crab,
  wide with side spines, pear (spider crab), dome (horseshoe), square (land
  crab), keeled with sharp sides; back: scorpion segments, tucked under (crab), spiral shell
  (hermit), spined plate (horseshoe); shell plates: smooth, ridges, spines,
  knobs, spiked crest, rim spikes, big cone spikes, long curved thorns, heavy
  armour plates, crystals, barnacles, coral fans: these last six grow on the
  back, the legs and the tail too), Markings (plain, spots, mottled,
  stripes, bands, pale rim, fire patches), Sizes (size 0.1 to 3 m, shell
  size, back size). A spiral shell's mouth always fits round the body's
  back end, whatever the shell and its size; the back size sets how big
  its coil is.
- **Claws**: Claws (pincers, crushers, slender, spiny, one huge (fiddler), one huge and
  toothed,
  round mitts, spiked grabbers, none; held forward, folded in front or
  raised high), Sizes (claw size, arm length). Claws too big for their arms
  swing out and up on their own, so they never cross each other or touch
  the ground. A fiddler's huge claw is sized by its body (smaller on a
  narrow scorpion body).
- **Tail**: curled over (scorpion), held out behind, thread whip, spike
  (horseshoe), none (crab); tail tip (stinger, venom bulb, spiked club,
  blade, pincers: on the curled and held-out tails); tail length and
  thickness. A curled tail curls less when it would run into the back.
- **Legs**: Legs (six, eight or ten; pointed, long and spindly, spiky, back
  paddles, stout, bristly, curved blades; stance: spread, sideways, tall, low and wide) and
  Leg look (marks, solid or clear finish, length, thickness).
- **Eyes, jaws & feelers**: eyes (scorpion eyes on top, short stalks, tall
  stalks, big side eyes, row of beads, glaring under brows, one big eye), eye
  look (glossy, jewel ring, glowing, milky), feelers (none, antennae, long
  whips); jaws (plain, hanging fangs, side jaws).
- **Element**: what makes it a water one. Three choices, mixed as you like:
  - Skin: wet with round deep-sea lights in the shell, or light rippling
    through it.
  - Parts: weed hanging off it, vents blowing water, or both; and how big.
  - Effect: dripping wet, froth at the mouth, or both.
  - Colours: the glow and its brightest part.
  Or an electric one, on the same page:
  - Skin: lightning colours (storm blue with thin forks in the pattern's
    colour, paint only), or current alight in the joints of its shell.
  - Parts: sparks across its pincers (and across its jaws), a glowing sting,
    a plasma ball for a sting, either with the pincers, or bolts from claw
    to claw to sting as it casts. Nothing sparks all the time: now and then
    as it stands, and in its moves. With a glowing sting or a plasma ball,
    Cast magic strikes the ground in front of it. With no tail, or
    one that trails behind, the bolt comes from its claws or its mouth.
  - Effect: a spark off it now and then.
  Or rock, on the same page:
  - Skin: slate, sandstone in its beds, field stone with lichen, pebbles set
    in grit, dried cracked mud, or fool's gold. Or **made out of stones**: no
    skin at all, the whole of it broken rock in the Shell colour. Every shell,
    back, claw, leg, tail tip, jaw and shell plate has its own version in
    stone (bristles are splinters); coral and barnacles grow out of it, and the
    crystals, geodes and cubes below fill whole stones of its legs, claws and
    tail that are broken open. Only patterns, leg markings and clear legs
    have no place on bare rock. "Scorpion (on top)" eyes are its two big ones
    on a scorpion's shell. With a great many parts on at once (ten legs, a
    segmented back, spiny claws and geodes, say) a few of its small spikes
    and ridges are left off, so it stays light enough for a game. The saved
    file says so whenever something is left off.
  - Parts: crystals growing out of its back, claws and tail; a crystal for a
    sting; both; geodes broken open on it (a rough rind, coloured bands, a
    hollow full of crystals); fool's gold in cubes; or slabs of slate down
    its back. Element part size sets how big. They sit on any build, and it
    lies on them when it is knocked out.
  - Effect: none of its own. Any of the others can go with it.
  - Colours: the crystals and their bright tips, and the fool's gold (a
    geode's bands take it too). Colours that nothing on it wears now stand
    under a line of their own.
- **Colours**: Colourway (21, four with clear legs) and Colours (shell,
  underside, pattern, claws, claw tips, legs, leg markings, tail, tail tip,
  eyes, spines and knobs, spiral shell).
- **Moves**: idle, battle idle, walk, run, pinch, tail strike (a crab with
  no tail smashes with a claw), cast magic, whirl (heavy: winds up, then
  spins its tail or claws through everyone), claw swipe (quick; a shell butt
  with no claws), toxic spray (poison from the tail; with no tail it froths
  at the mouth), clack for help, hit, guard (claws up), dodge (a side
  skitter), KO (flips over onto its back), victory.

32 ready-made ones (Load). Scorpions: Emperor, Desert, Fat-tail, Bark,
Forest, Hairy, Whip Scorpion, Tailless Whip. Crabs: Red Rock, Blue Swimmer,
Land, Fiddler, Ghost, King, Spider, Hermit, Coconut, Shore, Horseshoe.
Mixes: Crabpion, Hermit Stinger, Siege Crab, Scythe Runner, Pincer Tail,
Dome Lancer. Water: **Water Crab** (0.45 m across) and what it grows into,
**Giant Armoured Crab** (2.2 m). Electric: **Storm Scorpion** (lightning
colours, sparks in its pincers and a plasma ball on its tail). Rock:
**Geode Crab**, **Fool's Gold Scorpion**, **Blue Crystal Stinger** and
**Stone Scorpion** (made out of stones).

Camera shots: Whole monster, Side, From above, Shell and back, Claws, Tail,
Legs, Eyes and feelers, From behind, Moving room (the Moves page). The
caption shows its number of legs.

### Walking mushroom

A mushroom creature on legs. Its cap, underside, stem, legs, arms, face
and extras are separate parts and every one fits every other. The caps'
shapes and the paint (patterns, gills, net veil) are the Item Creator's
mushroom maker's, so a monster and a mushroom item can match.

- **Cap**: Cap (Monster row; cap: round, flat, bell, tall cone, umbrella,
  wavy rim, funnel, honeycomb head, puffball, shaggy mop, torn and hanging,
  a crooked point with a wide brim;
  pattern: plain,
  spots, stripes, scales, frosted, speckled, two-tone fade, rings of
  colour), Underside (gills, pores, ridges, teeth, smooth) and Sizes (cap
  width, cap height, cap tipped back or forward).
- **Stem**: stout, slender, bulb foot, cup at the foot, shaggy, tubby;
  size (0.15 to 3 m), stem height and width. The stem grows a longer neck
  on its own when a low cap would cover the face, the arms or a veil.
- **Face**: eyes (round, beady, angry, sleepy, one big eye, an eye on the
  cap, sunken and burning, five sunken eyes, none), mouth (smile, frown,
  fangs, gape, stitched, torn open and full of teeth, screaming
  with fangs, none), eye size.
  Eyes are never too small to read: on a thin stem they stand out of it.
- **Arms**: none, nubs, noodle arms (gilled cuffs), big fists (clubbed,
  with knuckles), twig claws (crooked root arms and fingers), little caps
  for hands, thorny claws, long and heavy with clawed hands; arm length. Arms keep clear of the body, the cap, a veil and
  the ground in every move.
- **Legs**: two, four or six; stubby (gilled cuffs), long and lanky,
  stompers (toed), roots (knuckled, three root tips), long and spidery (knees
  up, standing on points); length, thickness.
- **Extras**: ring (none, collar, skirt, net veil: a real net you see
  through, ruff of petals), drips (none, ink, drops), on the cap (nothing, baby
  mushrooms that wobble, spikes, warts, crown of thorns, swollen boils,
  eyes all over),
  thorns (none, round the stem, stem, arms and legs), growing on it (nothing,
  a beard of feelers, shelf mushrooms, a branch through the cap), glow (off, on).
- **Element**: what makes it a poison one. Three choices, mixed as you like:
  - Skin: glowing veins, or mould and weeping sores.
  - Parts: thorny creepers hanging off the cap, spores blowing off it, or
    both; and how big.
  - Effect: drifting spores, slime from the mouth, or both.
  - Colours: the glow and its brightest part.
- **Colours**: Colourway (21) and Colours (cap, pattern, underside, stem,
  limbs, hands and feet, eyes, drips, veil and ring, glow).
- **Moves**: idle, battle idle, walk, run, rest (planted like a plain
  mushroom), sprout (an entrance: springs up from planted), cap slam, cap
  spin, spore puff (cast magic), jump and quake (heavy: leaps and lands so
  hard it hits everyone), cap swat (quick), sleepy spores (sleep), stamps
  for help, hit, guard (ducked under its cap), dodge (a hop aside), KO
  (wilts over till its cap is on the ground), victory.

24 ready-made ones (Load): Toadstool Bruiser, Ink Cap Stalker, Veiled
Lady, Puffball Trotter, Root Crawler, Shag Brute, Blue Parasol, Bleeding
Tooth, Candy Stripe, Chanterelle Dancer, Foxfire Sprite, Sprout Mother,
Frost Cap, Watcher, Bog King, Morel Monk, Hazard Hopper, Arcade Creeper, Crooked Witch, Howling Crawler,
Grave Walker, Twig Wanderer.
Poison: **Poison Mushroom** (0.55 m tall) and what it grows into, **Thorny
Giant** (2.8 m).

Camera shots: Whole monster, Cap from above, Under the cap, Face, Arms,
Legs, Side, From behind, Moving room (the Moves page). The caption shows
its number of legs.

### Fairy

The realistic woman of the Character Creator made tiny, with wings. She
floats all the time and only touches the ground when she is knocked out.
Every part swaps with every other, at any size. Parts that are not a
woman's grow out of her: fur, feathers, shell and bone run into her skin,
and animal legs start at her hips.

- **Head**: Face (fair, sharp, hollow-cheeked, old crone, hooked nose and
  chin, muzzle, skull, mantis with jaws that close sideways), eyes (natural,
  burning, milky, black holes, big round moon eyes that glow, insect, goat),
  ears (pointed, long, round, deer, bat, fins, none), head size; Hair and
  horns: hair (bob, long, ragged, twigs, none), feelers and horns (none,
  feelers, bent feelers, tall horns, antlers, moth feathers, curled horns,
  four soft horns) and their size.
- **Wings**: butterfly, leaf, dragonfly, bat, moth (furred, with eyes),
  dripping, lit veins (glowing, a lamp at each tip), feathers, struts and
  tails; wing skin solid or see-through (the scene shows through between the
  veins); whole or torn; size. Every shape can be either, and torn.
- **Body**: Skin (soft, rotted, coal, roots and moss). Clothes: top (petal
  dress, corset, bark, shell bands, moss over one shoulder, wound spider
  silk, feathers, sewn scraps, beetle armour, pine cone scales, ink slip),
  skirt (as the top brings, or any other: petals, rags, leaves, burnt
  strips, ferns and moss, spider web, feathers, patchwork, beetle plates,
  acorn cup, dripping train, bluebell, or none: breeches), clothes wear
  (whole or torn; each is torn in its own places and frays as its stuff
  does, and she stays covered). Worn: neck and shoulders (petal ruff,
  feather collar, berry beads, thread scarf, shell shoulders), belt (big
  button, needle sword, old key, acorn pouch, vine and berries). Arms and
  hands (soft, claws, long stained arms with claws, furred with claws,
  mantis hooks), legs (bare, holed stockings, laced boots, thread
  wraps, clawed feet, trailing roots,
  faun with hooves, bird, insect), tail (none, lion, whip, fox, newt,
  plumes; they sway in every move); height (0.12 to 0.6 m;
  0.25 m to start), build, leg length.
- **Colours**: Colourway (11) and Colours (skin, hair, eyes, wings, wings by
  the body, wing edges and veins, clothes, skirt and trim, horns and claws).
  Fur and feathers take the hair's colour, shell, hooves and bird's feet the
  horns', plumes and fins the wings'.
- **Moves**: hover, battle hover, fly, worn out, claw dart (attack), spark
  burst from her palm (cast magic), hit (tumbles in the air), guard, dodge,
  KO (spirals down like a leaf), victory (a twirl).

10 ready-made ones (Load): **Butterfly Fairy** (0.22 m), **Root Fairy**
(0.3 m, twisted roots and moss), **Rotten Fairy** (0.25 m, holed wings,
stitched skin), **Coal Fairy** (0.36 m, tall horns, burning eyes), **Faun
Fairy** (0.28 m, muzzle, goat eyes, curled horns, fox tail), **Mantis
Fairy** (0.24 m, insect eyes, jaws, hooks) **Bone Fairy** (0.32 m, a
skull with moon eyes, bird legs, plumes), **Lantern Fairy** (see-through
wings with lit veins, spider silk), **Beetle Knight Fairy** (beetle armour,
bat wings, needle sword) and **Ink Fairy** (dripping wings, ink slip,
feather collar).

Camera shots: Whole monster, Face, Hair, feelers and horns, Side, Wings,
Flying room (the Moves page). The caption shows her height.

### Junkyard bird (a boss)

A vulture out of the scrapyard, about 7.5 m tall with its wings raised and
over 19 m across: car doors and quarter panels for feathers, wiper blades for
their tips, a hot radiator in its chest, tyres up its neck, springs for
legs and a tow hook for a beak. Its wings really fold: every feather
slides over the next. Every piece is a piece of its own, so its death can
drop them all.

- **Parts**: Feather tips (wiper blades or none), Crest (wiper blades,
  exhaust pipes or bald) and Paint wear (scratched, fresh, weathered or
  rusty). Ready-made ones: Flamingo Buzzard, Motel Condor, Plum Vulture.
- **Colours**: Colourway (Flamingo scrap, Motel pool, Plum soda), three
  paints (feathers and back; bands and tail; head, beak and belly) and the
  colour its eyes and radiator glow.
- **Moves**: idle (hunched, wings shut), battle idle (wings raised), a hop,
  flying, a peck, a leaping claw rake, a screech, hit, guard (hunched under
  its wings), stagger (goes down, stays dazed, gets back up), victory
  (crowing, wings beating), and its death: the
  feathers go from the wing tips in, the legs give way and the body bursts
  as it lands.

Camera shots: Whole monster, Face, Side, From behind, From above, Moving
room (the Moves page).

### Junkyard snake (a boss)

A cobra out of the scrapyard, 23 m of it, raised about 7 m to strike: tyres
on a jointed shaft, thinning to car wheels and a rattle of hub caps;
bonnets for scales, car doors for its hood, headlamps for eyes, exhaust
tips for fangs. Every piece is a piece of its own, so its death can drop
them all.

- **Parts**: Hood (car doors, bonnets or none), Tail (hub cap rattle or a
  bare aerial) and Paint wear (scratched, fresh, weathered or rusty).
  Ready-made ones: Coral Clanker, Arcade Viper, Midnight Rattler.
- **Colours**: Colourway (Coral reef, Arcade venom, Night market), three
  paints (head and scales; hood, lips and bands; pale bands and belly) and
  the colour its eyes shine.
- **Moves**: idle (swaying, hood folded), battle idle (hood spread), a
  slither, a striking bite, a tail sweep, a hiss, hit, guard (its head
  tucked down, hood wide), stagger (goes down, stays dazed, gets back up),
  victory (reared up and weaving), and its death: the
  neck gives way, the head bursts, the tyres roll off and fall over, and
  all of it stays lying there.

Camera shots: Whole monster, Face, Side, From behind, From above, Moving
room (the Moves page).

### Junkyard ape (a boss)

A scrapyard gorilla about 9 m tall that walks on its knuckles: a dark
frame plated in the Car Creator's own doors, bonnets, bumpers, wings and
wheels, with traffic cones down its spine and for teeth, tyres for
shoulders, elbows and knees, four wheels a fist for knuckles and two
exhaust stacks. Every plate is a piece of its own, so its death can drop
them all. The three doors on each forearm swing up on their hinges when it
folds or throws its arms, out of the way of its hands, chest and head.

- **Parts**: Back (Spine: traffic cones, tall cones, cut exhaust pipes or
  bare; Exhaust stacks: two, four or none), Arms (Shoulders: tyres under
  bonnets or bare tyres; Knuckles: four wheels or a bumper), Head (Teeth:
  cones, cones and tusks, or none) and Wear (the paint: scratched, fresh,
  weathered or rusty). Every choice works in every move, in its second
  phase and in its death. Ready-made ones: Knuckle Wrecker, Rust Kong,
  Showroom Bruiser, Grape Crusher.
- **Colours**: Colourway (Site yellow, Fire truck, Grape soda, Bubblegum)
  and three paints: head, chest and fists; spine and arms; sides and ribs.
  Each is a car paint with the Car Creator's scratched wear.
- **Moves**: idle, battle idle, low on health idle (sagging, leaning on
  one fist), buffed up idle (reared up, fists pumping), double fist slam,
  backhand swipe, lunging bite, hit, knocked back (shoved 2.5 m), a
  knuckle walk, an entrance (drops out of the sky and roars), a roar,
  guard, a stagger (goes down, stays dazed, gets back up), a chest-beating
  victory, its second phase, and its
  death: it buckles and falls apart, every plate, cone, tyre and wheel
  coming to lie on the ground, while the black body under them fades
  away into a dark mist that rises, until only the pile is left. (The
  export says where and when a game plays the mist; the Moves page shows
  the death without it.)
  More attacks: a leaping ground pound (both fists down together, a spot
  in the export for a shock ring), a thrown lump of scrap (dug out of its
  own chest; the lump is a piece of its own a game can fly anywhere), a
  charge that ends in a shoulder hit and backs off again, a roar that
  powers it up, and a low sweep across the whole front that reaches the
  whole party. Each has a wind-up to read, its hit moment and place in
  the export, and ends standing as it idles.
- **Shadow**: every monster's export says the soft shadow it stands in (the
  ape's has one more under each fist and foot, that goes when it lifts).

Poison, burn, freeze, sleep, stun and the buffs are the effect library's
own, the same as on every monster: the ape's file carries the points they
play on (feet, hips, chest, head, mouth) and its height.

Camera shots: Whole monster, Face, Fists, Side, Spine from behind, From
above, Moving room (the Moves page).

Its second phase (the move "Second phase: bursts its armour off"): it
throws its chest out and the outer armour flies off, baring a glowing
furnace in its chest, its weak point. Its file also lists its parts
(head, chest armour, back and spikes, each arm, each leg) with the pieces
of each, so a game can knock them off one part at a time.

### Junkyard cat

A big low prowling cat, about 11 m long with its tail, built from the same
car parts as the junkyard ape: bonnets down its back, wings over its
shoulders, doors on its ribs, shock absorbers in its legs, headlamps for
eyes and wiper blades for whiskers.

- **Parts**: Head (Ears: bent plate or door mirrors), Tail (coil springs
  or exhaust pipe) and Wear (the paint: scratched, fresh, weathered or
  rusty). Ready-made ones: Scrap Panther, Rust Tabby, Hubcat.
- **Colours**: Colourway (Plum and lime; Burnt orange and teal; Mustard,
  navy and pink), three paints (back, shoulders and head; haunches and
  ears, with the doors; springs, muzzle and toes) and the headlamps.
- **Moves**: idle, battle idle (crouched), stalk, run, paw swipe, pounce
  (it leaps 5 m), hit, and its death: it falls apart from the tail's tip
  to the head, every part dropping, bouncing or rolling away and coming to
  lie on the ground.

Camera shots: Whole monster, Face, Paws, Side, Tail from behind, From
above, Moving room (the Moves page).

### Junkyard dog

A big guard dog, its back about as high as a person's waist, built like the
ape out of the Car Creator's own parts: an engine in its chest, doors for
ribs, a wing over a wheel for each shoulder, a quarter panel over a wheel
for each haunch, shock absorbers in its legs, a tyre for a collar, headlamps
for eyes. Nothing is under the parts: when it dies, all of it comes apart.

- **Parts**: Head (Ears: door mirrors or traffic cones; Collar: a tyre, or a
  tyre with cone spikes), Tail (an exhaust, a radio aerial or springs) and
  Wear (the paint: scratched, fresh, weathered or rusty). Ready-made ones:
  Scrap Hound, Sour Mutt, Rust Biter.
- **Colours**: Colourway (Hot sauce, Sour grape, Night bus, Ice van) and
  three paints: head, back, leg guards and springs; doors, haunches and
  nose; shoulders, cheeks and tail panel.
- **Moves**: idle (panting, wagging its tail), battle idle (growling), low
  on health idle (one paw held up), walk, run, bite, pounce (leaps on its
  foe and springs back), bark, hit, knocked back, guard, a howl for victory,
  and its death: its tail, ears, eyes and jaw drop off, its legs go, and
  every part falls, bounces and settles while the wheels roll away and tip
  over.

Camera shots: Whole monster, Face, Side, Tail and haunches, From above,
Moving room (the Moves page).

### Rare colours

A ready-made monster can have rare colours: a whole other look of the same
monster (other colours, and painted finishes such as bone, glass or cracked
porcelain) for a game's one-in-thousands find. Its shape and moves stay
exactly the same.

- **Where to pick them:** the Colourway page of any kind has a **Rare
  colours** row under Colourway. It lists every rare look of that kind's
  ready-made monsters ("Fire Cat: Ghost Fire"), with a picture of your
  monster in each. Picking one lays its colours and finishes over the
  monster you have, as a colourway does, so a rare look can go on any
  monster of the kind, not only the one it was made for. Undo takes it off.
- **What is exported:** when you export a ready-made monster that has rare
  looks, small files are saved beside its `.glb` (and in the Locker): a
  picture for each rare look and one `.rare.json` that tells a game which
  picture replaces which, best look first. The `.glb` itself is not
  changed. A game loads the one model and swaps the picture for a rare
  one (EXPORTS.md, "Rare colours").
- A monster you exported with a rare look picked is simply that look: its
  own `.glb`, as with any colours.

### Saving and export (all kinds)

Saving: Asset Locker Presets (kind `monster`). Export: one `.glb` with every
move, and beside it pictures of the monster for a game's menus: a face or
upper-body picture (256 pixels), a square icon (128) and a tiny icon (32,
for a turn-order bar), each in the PS1 and the clean look, with nothing
behind them. The `.glb` also carries a monster book entry for the game to
read: its kind, its size class, what each attack does, and which statuses
(poison, sleep...) it gives and might resist, as suggestions. **Colourways in .glb** on the Save menu (also in Settings, off by
default) puts every colourway of the monster's kind in its `.glb` as
another colour set of it: one file, and a game switches between them for
its enemy variants (a red spider, a pale one...). A colourway that also
changes parts (clear legs) goes in with its colours only.

---

## 13. Effects

Start menu → **Effects**. Browse, watch and export the effects library. All
effects are made in code (no bought art).

Groups (LB/RB flip them): **Effects, Smoke, Vape spells, Status, Magic,
Field, Blood, Paint, Emotes, Shooting, Wasteland, Driving,
Walking, Battle, Hits, Monster attacks, Junkyard,
Magic sizes, Weather, Guns, Row blast, On a creature.**

- Effects: hits, sparkles, magic rings, puffs and more, and the rim
  sparks a car on a bare rim throws on the road (light, steady, shower;
  each also seen end on, `_end`, for a camera behind or ahead; each
  frame as fine as the others, so the bigger sprays have bigger frames).
- Fires (in Effects): wood, electrical, gas and engine fires, each
  smouldering, small, medium and ablaze (`fire_<kind>_<size>`), and the
  small fire parts (`fire_part_*`: flames, flame along a seam, smoke,
  arcs, balls of flame, the glow on the ground) that a fire on a car is
  made of. Exporting a fire also writes its **fire rigs**
  (`<rig>.firerig.json`): the fire laid out as many small parts on a
  bonnet, along a line (a window, a sill, an arch, the grille), at a
  point (under the dash) or as a gas jet, with the light it throws and
  the scorch it leaves, and how strong its light and glow are by day and
  at night (the game picks which). A car's .glb says where each rig goes
  on it.
- Racing (in Effects): what a car throws off in a race or a wreck: damage
  smoke (steam, oil smoke, black smoke; light, medium, heavy; standing,
  blown back, or one rolling puff), tyre smoke, scrape sparks off a
  dragging bumper, sill or skid plate, boost and nitro flames and
  backfires, spray off the wheels on dirt, gravel, grass, water and snow,
  trails a game leaves along the road, flying glass, plastic and metal,
  and the wreck's explosion. Exporting one also writes its **racing
  rigs** (`<rig>.racingrig.json`): the effect laid out as many cards on a
  car's bonnet or grille, exhaust tips, the road under the engine, each
  tyre, each low edge, a torn-off part or the whole wreck, with the
  lights by day and at night, the trails it drops, and how the explosion
  hands over to the wreck's fire. Spray comes light, medium or heavy (the
  game picks). A car's .glb says where each rig goes on it, and which
  pieces fly off in a wreck.
- **Catching looks** (in Effects, under Catching): how a monster goes into
  whatever it is caught in, and how it comes out again. Nineteen of them:
  disintegrate, smoke, light, dark, flame, and one each for water,
  electric, grass, ice, fighting, poison, ground, flying, psychic, bug,
  rock, ghost, dragon and steel. They end at a plain point, so they suit
  anything a game keeps its monsters in. Exporting any Catching effect also
  writes `catch_looks.json`, which tells a game how to play each look on
  any monster, in and out.
- **A rare one appears** (in Effects, under A rare one appears): a short
  effect, under a second and a half, for a game to play once on a monster
  in its rare colours as it comes out. `rare_appear` is the one to use (the
  glass cracks, an eye opens and looks, moths come out); seven other ideas
  are beside it (`rare_appear_mirror`, `_moths`, `_keyhole`, `_eye`, `_ink`,
  `_static`, `_oil`). Each has pale parts and black parts, so it shows on a
  white, black or bright monster, and exports like any effect.
- **Hits in sizes**: the smaller hits (sparks, slashes, punches, kicks, the
  comic star `crit star burst`, the poison, burn and other status hits) have
  a row to pick **As made**, **Small**, **Medium** or **Large** (left and
  right on a controller). Large is about a person's height, and every size
  is drawn sharp. What is picked is what exports, as
  `<name>_small`, `_medium` or `_large`.
- Smoke: clouds, jets, rings, wisps, haze, bursts, and the summoning set
  (smoke gathering on a spot, a swirl, and the burst a monster forms out
  of; the ground fog and the column a monster rises out of; the smoke
  ring and the portal it becomes, which a monster walks out of; their
  files tell a game how to fade the monster in). Smoke can be
  **tinted**.
- Vape spells: the smoke magic a vape wand casts.
- Status: looping status effects.
- Magic: plain battle magic with no smoke: a lightning strike, a lightning
  dome, a fire stream, a frost bolt, a glowing cast circle on the ground, a
  ring of fire, an ice slash, an energy slash, an energy pillar, a spiky fire
  burst and a spiral beam. For round a car or a boss there is a cast circle
  that lies flat on the ground, and its sparks to stand round it, so what
  is in the circle hides its far side. The cast circles, energy slash, energy pillar and
  spiral beam can be **tinted** (as made, gold, red, teal, violet, blue,
  white).
- Field: effects for walking around a world, all looping without a
  seam. **Rain** and **snow** cover an area: each is one 2 m tile (from
  the ground up) that you lay side by side and stack, and its voxel
  version is a 2 m cube you lay side by side, stacked and one behind
  another; the edges meet without seams. Tilt rain for slanting rain.
  **Rain splashes** is a 2 m strip of splash ticks you lay once along
  the ground under the rain (side by side; in voxels also one behind
  another); it has the rain's loop length, so the two stay in step. The
  **save point** glow (a bright ring on the ground, a slowly pulsing disc
  and rising motes), a **treasure sparkle** (a looping glint over a chest
  or an item on the ground; the chest-opening burst is in Effects), and
  three **exit markers**: arrows gliding toward an exit (they lie flat on
  the ground in voxels and point the way the game turns them), a shaft of
  light over an exit spot, and a low curtain of rising motes along the
  edge of an area (2 m; set copies side by side). The exit markers can be
  **tinted** like the magic.
- Blood: bloody battle effects for a hit that draws blood: a slash's
  spray, a stab's jet, a blunt burst, a bite, a claw rake, a bullet hit,
  a critical hit, a gory burst with chunks, a wound dripping (loops), a
  pool spreading under the fallen, and a splash on the screen; and a
  cartoon set (a comic splat, big round drops, an ink blot, a silly
  fountain). Each comes in red, green, blue and yellow blood
  (`blood_slash_green`). Exporting any of them also writes the **blood
  spatter textures** into `Effects/blood_spatter`: 154 numbered marks
  (mist, drops, cast-off arcs, impact bursts, sprays, splats, pools, runs
  down a wall, smears, drag marks, hand, foot and shoe prints, wipes,
  dried and flaking, corners and edges, 25 big ones for pavements and the
  sides of buildings, and 16 cartoon ones), each in the
  four colours wet and dried, plus a grey one a game can tint to any
  colour. Each effect's file names the spatters that suit what it leaves
  behind, so a game can lay one on the floor or wall after the hit.
  Two more folders come with them: `Effects/body_blood`, the blood that
  goes on characters (see **Blood**, page 3 of the Start menu), and
  `Effects/footprints`, the bloody prints of every shoe and bare foot on
  every body of both creators, each marked left foot or right foot, from
  soaked to faint. A game can fade any mark away by turning its
  transparency down.
- Paint: 61 paint splatter pictures for a game to lay on floors, walls,
  things, cars and people: heavy blobs, long strings and webs, thick
  drips that stop in a bead, bursts from a barrel, paint driven through
  and thrown up a car's side, spray and tracks off a wheel, paint blown
  back by the wind, puddles, and a few cartoon ones. Pick one to see it;
  the **Colour** squares (left and right on the d-pad) show it in white,
  black, red, orange, yellow, green, blue or pink. Exporting any of them
  writes the whole set into `Effects/paint_splatter`: every one in all
  eight colours, wet and dried, a grey one a game can tint to any other
  colour, and a file that says how each is laid, how big it is, and how
  paint runs, strings and streaks. A game pack with every effect in it
  has them too. Below them are the **tyre tracks**: what each of the 12
  tyre treads leaves after a puddle, in mud (the first four Colour
  squares: brown, black, red clay, grey clay) or
  in any of the eight paints: rolling, braking, sliding, scuffing, a
  burnout, ABS dashes, a flat and a bare rim, each from the puddle until
  it runs out. The last two Colour squares are snow and dirty slush
  carried out onto a bare road. Exporting one writes them all into
  `Effects/tyre_tracks`, fresh and dried, and with them the tracks a tyre
  cuts in snow: snow on asphalt, concrete, brick, wood, dirt, grass,
  gravel and sand, deep snow, packed snow, slush and ice.
- Mud: the same 61 splatters in mud, by the same numbers: clods, crumbs,
  muddy runs, splashes, mud thrown up a car's side or off a wheel,
  puddles, cartoon ones. The **Colour** squares show brown mud, black
  earth, red clay and grey clay. Exporting any of them writes the whole
  set into `Effects/mud_splatter`: wet, dried (pale and cracked), greys a
  game can tint to any other mud, and a file with how mud sticks, runs
  and flies off a wheel. A game pack with every effect in it has them too.
- Emotes: small emote bubbles (5 frames, holding the last): surprise,
  question, sad, love, anger, sweat drop, music, silence, sleep, idea,
  gloom.
- Shooting: everything a gun fight needs, 24 effects. **Muzzle flashes**
  for a pistol, rapid fire (looping while the trigger is held), a
  shotgun, a big cannon and an energy gun, each with its smoke and, where
  the gun throws one, its casing. **Shots in flight**: a tracer round, a
  burst of three, a cannon shell, a rocket on its smoke trail and an
  energy bolt, each drawn travelling 2.5 m from the muzzle to the target
  (the file says how long it takes, so the hit starts on time), and a
  tracer, a shell and a rocket as short loops for a game that moves the
  shot itself. **Blasts** in three sizes (small, medium, large). **Hits**
  on metal (sparks), earth (a kick of dust), flesh and a shield, and a
  **miss** whipping past the head. A **charge glow** (looping), a **reload
  glint**, and a **burst raked across a whole row** of targets. Guns point
  right with the flash's start on the muzzle. The energy flash, the energy
  bolt, the shield hit, the charge glow and the flesh hit (the blood's
  colour) can be **tinted** (as made, gold, red, teal, violet, blue,
  white, green). Flashes, smoke and blasts are drawn in solid colour, so
  they show on a bright scene as well as a dark one. They are flat
  effects only (no voxel versions yet).
- Wasteland: 15 effects for a wasteland world. **Weather**: a sandstorm
  and dust blowing along the ground (both made to be laid side by side
  to cover any area), a dust devil and heat shimmer. **Machines**: one
  sparking and shorting out (looping), one shocked, one dying (it
  stutters, then blows). **Oil and acid**: an oil spray, an acid splash
  and acid eating at metal (looping). **Heavy fire**: a missile lobbed
  in an arc on its smoke trail, a salvo of four rockets, casings thrown
  out (a handful, and a looping stream) and a strike from the sky (a
  shell comes down, then the big blast). The shock and the two acid
  effects can be **tinted** like the shooting ones. Flat effects only.
- Driving: what the car effects in the first group lacked. Sparks off
  a wall (looping), speed lines for the whole screen and a side-on
  tile of them, a skid mark to lay on the road (a start piece and a
  strip that joins on for any length), a bonk between two cars,
  confetti shot up and confetti coming down. The **tyre smoke** (in the
  Effects group) can now be coloured: left/right picks white, red,
  blue, yellow, green, pink or purple. Flat effects only.
- Walking: small things for walking round a town or the country. A
  step in sand, snow, a puddle and grass (dust is in the first group);
  the light of a door opening; steam off food; chimney smoke; flies
  round a bin; fireflies; falling leaves (laid side by side like snow);
  a campfire's sparks. Flat effects only.
- Battle: what the battle effects in the other groups lacked. Four
  states that loop on a character: **silence** (a red cross through a
  speech ring), **blind** (dark murk over the eyes), **slow** (indigo
  drips) and **fast** (gold chevrons racing past). A **shield
  breaking**, a **beaten monster fading** away from the feet up, and a
  **boss's end** (2.6 seconds: bursts, shafts of light, one last blow).
  Flat effects only.
- Hits: a hit for each kind of attack, light and heavy. A **heavy stab**
  (goes in at the front, out at the back), a **heavy blow** (a big
  squashed star and cracks), **claws** (three lines), a **bite** (two
  rows of teeth snapping shut) and a **whip** (the heavy one winds round
  the target first), the last three in both weights. The light and heavy
  cut, the light stab and the light blow are in the first group. All can
  be **coloured** with left/right. Flat effects only.
- Monster attacks: what a monster does. **Breath** of fire, ice or
  poison in a widening cone; a **spat blob** (looping, the game moves
  it) and its **splat**, which sticks and runs down; a **web** shot out
  and the web it leaves (looping); a **spore cloud**; a **roar's
  rings**; a **stomp** that throws stones; a **life drain** (looping,
  drops fly from the target to the monster); the **dust of a dive**. All
  can be **coloured** with left/right. Flat effects only.
- Junkyard: what comes out of a monster built of car parts when it is hit
  and when it falls to pieces. **Sparks** off its plates (a hit, a heavy
  hit), dirty **exhaust** (a cough, a belch, a loop while it runs),
  **steam** from a split hose (a burst, a leak that loops, a blowout),
  black **oil** (a spurt, a gush) and three **oil splats** for the floor
  (round, thrown one way, drips; still pictures that stay), **bolts** and
  washers (a burst, a shower, a few dropping) and **rust dust** (a puff
  for one part, a cloud for the whole heap, a fall from above), and the
  dark **mist** a beaten one's black body fades away into. Flat effects
  only.
- Magic sizes: the **small** spell of each element (fire, ice,
  lightning, wind, earth, water, light, dark). The medium and the big of
  each are in Vape spells (`vape_fire`, `vape_fire_big` and so on), so
  every element now has three sizes that read as one spell growing: the
  same cloud and colours, with a dark outline that keeps them clear on a
  bright scene. Can be **coloured** with
  left/right. Flat effects only.
- Weather: **heavy rain**, a **blizzard** and falling **ash** (laid side
  by side and stacked to cover any area) and a **fog** drifting along
  the ground (laid side by side). All loop, and can be **coloured** with
  left/right. Light rain, its splashes and snow are in Field, the
  sandstorm in Wasteland. Flat effects only.
- Guns: the pieces of a shot apart, for a gun in a character's hand.
  **Six flashes** in torn shapes, so no two shots running look the same,
  a **wide** one for a shotgun and one **seen from behind** the gun (for a
  first-person view); the **smoke** of a shot, a **thread** of smoke off a
  hot barrel (looping), a **smoke ring**, a silencer's **mist**, and the
  flash's **light on the ground**. The casing is not drawn in: throw the
  model from Items, Ammunition. The flashes and the light can be
  **coloured** with left/right. **Special rounds** for a
  sci-fi gun come in **electric**, **fire** and **poison**: each has its
  flash, its shot in flight (and a loop of it for a game that moves the
  shot itself) and its hit, and can be coloured too. Flat effects only.
- Row blast: a blast that runs along a row of squares, seen from above,
  for a game played on a grid. Three pieces, each one metre square and
  laid on the ground: a **centre**, an **arm** and an **end**. Laid side
  by side in quarter turns they join into one cross of fire of any
  length, gone in half a second. Can be **coloured** with left/right (give
  all three the same colour). Flat effects only.

**Original / Clean**: the heavy blow (`blunt_heavy`, in Hits) also comes
in a clean look: the same star at full resolution with smooth edges, and an
ending of thin slivers and small shards instead of square bits. Tap
**Clean** under its name, or press Select, to see it. The original stays
the default. Whichever is shown, exporting writes both (the clean one is
`blunt_heavy_clean`), and so does a game pack, so the game can use either.

- On a creature: effects that stay on a living thing and go round for as
  long as it does. **Embers** off a burning coat, for a fire monster; can be
  **coloured** with left/right. Flat effects only.

**2D / Voxel**: effects with a voxel version (every battle effect and
everything in Field; not the other field and world effects such as dust
and teleports, nor the plain smoke) can be
shown as small self-lit 3D cubes instead of the flat picture: tap **Voxel**
under the effect's name, or press Select. The cubes come from the same
particles as the flat effect, given depth (bursts become balls, rings lie
on the ground, beams and slashes stay in their plane), one cube about one
pixel of the flat effect. The preview turns them three-quarters on, the way
a battle camera would see them.

Controls: up and down pick, left and right change the tint, Select flips 2D
and Voxel (or Original and Clean), A **Export this**, X **Export** the group, Y **Export all**, B
closes.

**Export all** also writes the energy attacks' pieces (the glow, the
balls, the beams and the bursts, as `.glb` models with their
descriptions and the attack table) into `Effects/energy`: what a
character's Energy moves are played with (EXPORTS.md, "Energy attacks").

Exports go to `Documents/Character Creator/Effects` as `<name>.png` (a
flipbook sheet) and `<name>.vfx.json` (its timing, frame size and pivot).
The description also says what of it glows by itself (fire, sparks) and
what takes the light of the place it is in (smoke, dust, water), so tyre
smoke is dark at night. An effect with both in it, such as an explosion,
has a third file, `<name>.glow.png`, showing which part glows.
Frames differ in size: one whose stones, spray or smoke fly wide has a
bigger frame, so nothing is cut off at its side; the file says how big.
A long effect's frames go in two rows, so the picture opens on every phone.
An effect that plays once also finishes by itself: smoke thins out, sparks
go out, coins shrink away, instead of all vanishing at once (in the preview
the hit after a cast starts while the cast's last smoke clears). They are also
saved to the Asset Locker's Sprites. In **Voxel** the export follows the
view: `<name>.voxel.glb` (a 3D model for game engines, one piece per frame
played by its animation), `<name>.vox` (for MagicaVoxel, every frame side by
side) and `<name>.voxel.json` (timing, cube size and pivot); the .glb also
goes to the Asset Locker's Models. Effects without a voxel version still
export flat. Looping effects say in their files that they loop
without a seam (`seamless`); rain, snow and the splashes also say how big
a tile is and which ways it tiles (`tile`).

The battle effects library is growing.

Menus, arrows, damage numbers and other interface pieces are on the
**Game UI** page (section 22).

---

## 14. Portraits and the Poster maker

### Portraits

Start menu → Save page → **Make portraits (every emotion)** (characters).
Makes a head-and-shoulders face picture for 18 emotions: Neutral, Happy,
Laughing, Sad, Crying, Angry, Surprised, Scared, Worried, Disgusted,
Embarrassed, Determined, Smirk, Wink, Pout, Sleepy, Excited, Thinking. Each
is 256 x 256 pixels on a clear background, from the same camera and light,
so every character lines up. They go to the Asset Locker's Pictures (it
needs the Asset Locker).

### Poster maker

**Hidden (owner, 2026-12-24):** the Poster maker is no longer on the Start menu. It appears only in a build made with `--dart-define=POSTERS=true`. Posters from photos are made directly with the creators' characters, cars and rooms instead.

Start menu → **Poster maker** (from the Character Creator). Pages are
stepped with Back and Next.

- **Layout**: Big title over a vehicle, Film poster, Photo card, City-pop
  print, Car magazine, Band photo, Square photo, Gig flyer, Cut-out burst,
  Painted duo, Walk-out, Skate magazine, One-colour gig, Ad: splash, Ad:
  studio, Ad: spell, Ad: inhale / exhale, Ad: dish on a burst, Ad: dish,
  tall kana, Ad: set meal.
- **Ready-made** (the first row): the 23 example ads (below). Pick
  one and the whole poster is set to it; change anything and save it like
  any poster.
- **Colours**: a theme (Red and white, Orange and blue, Blue, Green, Pink and
  purple, Gold and brown, Lime and black, Ice and violet, Black and gold,
  Ketchup and mustard, Teal and coral, Indigo and vermilion, Matcha and
  plum, Pastel milk).
- **Title** (you type it), **Kana** (spelt from the title, or none),
  **Year / issue**, **Tagline** lines.
- **Who**: the characters on it (this character, Juno, Kei, Bo, or your
  saved ones), and each one's **Pose**.
- **Car** (one per body, or your saved cars) and **Car colour**.
- **Backdrop**, or a **Picture** from the Asset Locker.
- **Look** (a film or signal look) and **Wear**.
- **Save poster**: to the Asset Locker's Pictures.

Every word on a poster is one you typed.

#### Ads (made-up brands)

The four **Ad** layouts sell a product: a vape wand from the Weapon
Creator, as a vape or as a magic wand.

- **Ad: splash**: a loud late-'90s ad. The wand big and tilted over rays
  and a juice splash, the brand in fat outlined letters with a candy
  fill, the slogan on a ribbon, a starburst badge.
- **Ad: studio**: a glossy magazine ad. One to four wands standing on a
  shiny counter under a spotlight, each with its flavour under it, the
  brand spaced wide. **Who** can be someone vaping behind the counter
  (they hold the first wand and blow a cloud), or **Nobody**.
- **Ad: spell**: a battle poster. Someone on a glowing cast circle blows
  a spell from the wand across a night sky to where it lands; the brand
  in fat letters in the spell's colours, the slogan on a ribbon, the
  spell's name under where it lands, the wand on a card with the badge.
- **Ad: inhale / exhale**: two panels like a comic. Top: a close-up, the
  wand at the lips, the magic streaming in. Bottom: the same person
  blowing it out as the spell. A caption on each panel, the wand in a
  round window, the badge between the panels.

What the rows mean on an ad:

- **Title**: the brand. **Tagline**: the slogan. **Year / issue**: the
  badge ("New", a price).
- **Lines**: splash: lines 1-4 are flavours (or spells) on pills;
  studio: one line for each wand; spell: line 1 is the spell's name;
  inhale / exhale: line 1 is the top caption, line 2 the bottom one. The
  lines after those are small print along the foot. A flavour's dot or
  chip takes the colour of a flavour or spell word in it (Lime is lime
  green, Grape is purple, Fire is orange, Frost is ice blue...).
- **Lettering**: the brand's font (Arcade, Comic, Blackletter,
  Handwriting, Terminal, Dialog). Blackletter and Handwriting keep the
  brand's capitals as typed.
- **Spell**: None, Fire, Ice, Lightning, Water, Earth, Wind, Holy, Dark,
  Poison or Heal: the real vape spell from the Effects library (its cast
  and where it lands). Spell and inhale / exhale blow it from the mouth;
  splash bursts it behind the wand with its cast rising from the
  mouthpiece; studio has the person behind the counter blow it (with
  nobody there, the wisp takes the spell's colours).
- **Pose** (ads): Blowing a cloud or Drawing in (the vape poses) come
  first. Inhale / exhale shows the one person twice: drawing in at the top
  in the pose picked, blowing below.
- **Product** (studio: **Product 1-4**): any built-in vape wand in any of
  its colourways, or one you saved. Product 2-4 can be **None**.

The twelve ready-made ads (**Ready-made** row): the vape ads Zappo,
Velvet Haze, Polar Circuit, Fruitwave Carts, Tapioca Cloud, Boneyard,
and the magic-wand ads Dragon Draw (fire), Volt Puff (lightning),
Hexhale (dark), Frostbite (ice), Mana Mist (water) and Halo Puff (holy).
To export one again: Poster maker, Ready-made, pick it, Save poster (the
Asset Locker's Pictures). They are kept in
`lib/src/posters/poster_presets.dart`; `flutter test
tool/vape_ad_sheet_test.dart` and `tool/magic_ad_sheet_test.dart` make
them all as PNGs (MODE=<id> for one).

#### Food ads (restaurant posters, no restaurant names)

The three food layouts sell a dish: one of the Room Creator's food
models (Room Creator, Food), shown big and lit.

- **Ad: dish on a burst**: a burger-shop poster. The dish over a
  sunburst with halftone corners, the English name loud across the top,
  the slogan on a ribbon, the price on a starburst, the kana huge along
  the foot. With a drink picked: the drink in a ring beside the dish and
  the set line on a dark bar along the foot.
- **Ad: dish, tall kana**: a family-restaurant poster. A seigaiha wave
  pattern and a sun disc behind the dish, the kana down the right side in
  a column, the English name and the slogan (on a tab) top left, the
  price in a red seal. Hot dishes (hamburg, set trays, miso, donburi,
  ramen, soba in broth, the pan) have steam rising off them on a dark
  ground. A drink sits by the seal with the set line over it.
- **Ad: set meal**: a café or diner menu card. A checked tablecloth, a
  scalloped awning band with the kana, the English name and the slogan,
  the dish and the drink side by side with a plus between them, the
  price on a hanging tag with the set line over it, the other lines in
  boxes.

What the rows mean on a food ad:

- **Title**: the dish's English name. **Kana**: its Japanese name (type
  it in katakana; left empty it is spelt from the title as romaji, which
  suits "Ramen" but not an English name like "Hot Dog"). **Year / issue**: the price ("¥390").
  **Tagline**: a slogan ("Melty and juicy", "Morning set").
- **Line 1**: with a drink or side picked, the set ("ドリンクセット ¥590",
  "ドリンクつき", "Miso soup included"); the other lines are small print.
  With no drink, every line is small print.
- **Dish**: any food model in any of its looks ("Burger: Hot dog").
  **Drink or side**: the same choices, or **None**.
- **Lettering**: the English name's font; the kana goes in a font that
  draws it well (Comic, else Dialog, else Terminal). Words with ル or ゲ
  do not read well in the pixel fonts (ル looks like ハ); type another
  word for those.

The eleven food ads (**Ready-made** row): Cheese Burger, Hot Dog, Fried
Chicken and Tendon (burst); Bacon Egg Burger, Ramen, Curry Hamburg and
Mori Soba (tall kana); Cheese Toast (a morning set), Egg Hamburg and
Tonkatsu Set (set meal). Seven come with a drink or miso soup. `flutter
test tool/food_ad_sheet_test.dart --enable-impeller --enable-flutter-gpu`
makes them all as PNGs in review/food_ads (MODE=<id> for one).

---

## 15. Game pack

Start menu → **Game pack** (from any creator). Puts many saved
things into one folder a game can load.

1. Tick what goes in, from what the creators saved to the Asset Locker:
   characters, weapons, rides, rooms, items, vehicles, cars and monsters. (All / None
   tick or clear the lot.)
   Under **Equip sets**, tick characters to get an equip set each (section
   17, "Equip set"): its outfits are the characters ticked above.
   Under **Whole places**, tick Sunny Court or a dungeon to get the whole
   place in `places/<place>/`: every room and the file that says which
   door leads to which room (section 11, "Export whole place"). These
   need nothing saved first.
   Above the lists: **Inventory icons of each weapon and item packed**
   (ticked to begin with): a small square picture of each weapon and item
   for a game's menus, written beside it as `<name> icon.png`, and one for
   each weapon a packed character carries. It is the same picture **Make
   inventory icon** saves, so you no longer need to make them one by one
   for a pack.
   Under **Game UI**, tick a theme (PS1, Clean, Parchment, Neon, Candy,
   Iron) to get the menu and battle pieces in that theme (arrows, cursors,
   buttons, prompts, numbers, icons, windows, bars: under 1 MB), and tick
   a **Racing HUD** style to get that style (2 MB or less; Retro Pixel, in
   its seven themes, 30 MB). **Touch controls** of a style are in it
   already; tick them alone for a game with no racing HUD. They go in
   `ui/` with `ui.json` listing them (section 22). The racing HUD is a
   style at a time because all ten together are 43 MB; **RPG menus and
   battle screens, every theme** and **Racing HUD, every style** tick the
   lot at once.
   **Feelings and moves of each car packed** (off to begin with): tick it
   for a game where the cars act (happy, angry, poisoned, asleep...), and
   leave it off for a game that only drives them. Ticked, each car's file
   is about 1 MB bigger and the effects those moves play come with it.
   **Our fonts** puts all eight pixel fonts in `fonts/` (section 24; about
   1 MB).
   Also above the lists: **Every effect and emote** (the flipbook sheets and
   their descriptions, and the energy attacks' pieces; the smoke and
   summons a packed character's own moves use always come with it, and the
   tyre smoke, sparks, boosts, fires and wrecks with a car) and **Portraits of each character packed** (a face
   picture for every basic emotion).
2. Name the pack.
3. **Make game pack**.

Each thing is written exactly as its own Export would write it, in the look
set now. A `pack.json` lists everything. Each character also gets, beside its file,
the props its moves hold (the potion bottle, the phone's handset...) and the weapons and shield
it carries, each as its own `.glb`. Each monster gets its pictures and
icons beside its file.
Anime characters carry the face pictures **Faces in .glb** on the Save menu
asks for (Small makes each about 2.5 MB smaller in the Clean look), as do the
equip sets' bodies.
A non-anime character goes in as its own creator exports it. It has no
portraits and no equip set (its clothes are part of its body).
A pack with characters or cars also gets `fit_profiles/racing.json`: what
the fit markers in their files mean (which sizes suit which cars).
A pack with a character (or with every effect ticked) also gets `energy/`:
the energy attacks' pieces its energy moves are played with.
Every pack gets `lighting/`: the lighting set (section 23).

Where it goes: Windows and Linux: `Documents/Character Creator/<pack>`.
Android: `Asset Locker/Game packs/<pack>`.

---

## 16. Saving, loading and the Asset Locker

### Saving

**Save** (Start menu → Save, or Ctrl+S) does two things:

- Keeps it on **this device**, with a picture, in **My saves**.
- Puts it in the **Asset Locker** (Presets), so the other apps can use it.

Saving again updates the same save. Names can repeat; each save has its own
id.

If the Asset Locker is not connected, it is saved on the device only, and a
note says so.

### Loading

- **My saves**: what you saved on this device (characters, rides and
  weapons have tabs; each other creator shows its own). Load or delete.
  Delete is under each picture, or X on a controller; it asks first.
- **Load ...** (page 1 of the menu, in the other creators): the
  **Ready-made** designs and **My ...** saves.
- **Load from Asset Locker**: anything that kind of creator saved there.
- **Load .glb file** (characters): a character `.glb` the app exported
  carries its whole design, so it loads back as a character you can change.

### The Asset Locker

The shared library of every app in the suite. On the PC it is
`Documents/Asset Locker`. On Android you pick its folder once.

| Locker section | What the Character Creator puts there |
|---|---|
| Presets | Every saved design: characters, weapons, rides, rooms, vehicles, items, cars, monsters |
| Models | Exported `.glb` files (and every saved room's `.glb`) |
| Pictures | Exported `.png` pictures, portraits, posters, inventory icons (weapons, items, worn things) |
| Sprites | Painted prints and deck graphics; exported effects |

---

## 17. Exports: what files you get

Exports go to `Documents/Character Creator`. With a controller on a PC the
file goes straight there (named after the thing; a number is added rather
than overwriting). With a mouse a save dialog asks where. On a phone the
share sheet opens.

Every `.glb` is real size in metres, stands on the floor, and faces
forward the same way. Each states its size and carries its whole design, so
it can be rebuilt. Full details: `EXPORTS.md`.

Every car, vehicle, ride, character and monster also has its own soft
ground shadow in its `.glb`, shaped to it (a person's is a blot round the
feet), matching the shadows under a room's things. It is hidden, so the
thing looks as it did; a game shows it, lays it on the ground and fades
it in jumps, or leaves it hidden and casts its own (`EXPORTS.md`,
"Shadows under what moves").

### Character

| Menu row | Files |
|---|---|
| Export 3D model (.glb) | `<name>.glb` with the game moves, plus `<name>.clips.json` (each move's loop flag and group, for engines that drop extras) |
| Export 3D model, all moves (.glb) | The same, with every dance too, each fitted to this character's own legs, arms and clothes so they keep clear of each other |
| Export 3D model with props | The `.glb` and, in a folder, each prop its moves hold (a potion bottle, a phone's handset...) as its own `.glb`. A realistic character's plain export writes them too |
| Export with separate equipment | The character without hats, glasses, bags and so on, and each of those as its own `.glb`, in a folder |
| Export equip set | The character in its underclothes, and every garment worn by it and by the saved characters you tick, fitted to it, each its own `.glb`, with `equip.json` listing them, in a folder (see "Equip set" below) |
| Export held sword / left-hand sword / shield (.glb) | What it carries, each as its own `.glb` |
| Export picture (.png) | A 1024-pixel picture in the Pose you picked |

The character `.glb` has a 17-joint skeleton, attach points for weapons and
gear, and named clips for the moves. Clips are baked for what the character
carries (unarmed, sword, two swords, sword and shield, or vape wand), each
exactly as the stage plays it on this character: arms kept out of its
body and clothes, hands fitted to it (clapping, at the lips, on the
thighs when kneeling, round the head with a two-handed grip).

Every face is in the `.glb` too: the face shows neutral, and the file holds
every face picture of this character, each with its own name
(`face_blink`, the five lip-sync mouths `face_mouthClosed`, `face_mouthE`,
`face_mouthO`, `face_talk`, `face_mouthA`, the named faces such as
`face_angry` and `face_winkLeft`, all 84 moods on the Mood page as
`mood_<name>`, e.g. `mood_joy`, and each mood talking as
`mood_<name>_talk`: the same face with its mouth open, so a game flips
between the two to make a character talk in that mood). A game changes
the face by putting one of those pictures on the `face` material in place
of the neutral one; the file's extras list which is which and which mouth
goes with which sound.

Moods also blink and talk in the file as the Mood page's Blink and Talk
show them: each mood's own eyes close through the in-between lid levels
(its brows, tears and blush stay; `mood_<name>_lids50`, `mood_<name>_blink`
...) and it talks with every lip-sync mouth in its own face
(`mood_<name>_mouthA`...). Each mood is in at 50% too (`mood_<name>@50`),
and the file says when pictures change (how often a blink comes and how
long it takes, the talking speed: `faces.timing`). **Faces in .glb** on the
Save menu (also in Settings) chooses which face pictures go in, since
each costs file size (an equip set's bare body gets the same ones; the
face pictures and long clothes (with their moves) are worked out on
several cores at once, so the export takes less time):

| Choice | What goes in | Size (PS1 look) |
|--------|--------------|-----------------|
| Small | the plain faces and every mood in full with one talking picture | about 350 KB of faces |
| Standard (default) | Small, plus every mood blinking and talking with every mouth, and at 50% | about 0.8 MB more |
| Full | Standard, plus every mood at 25, 50 and 75%, each blinking and talking | about 3.5 MB more |

Details: EXPORTS.md, "Faces".

**Hands.** The `.glb` carries every hand shape the Creator makes on each
side, each its own small mesh, all simple mitts with no separate fingers:

| Hand | For |
|------|-----|
| Open | a plain open hand |
| Fist | holding a sword, punching |
| Cup | holding a vape wand in the open C of the hand |
| Relaxed | standing about, walking |
| Flat | the palm pressed on a wall, a table or the floor |
| Grip | round a bar: a steering wheel, a handlebar, a bat, a rail |
| Pinch | a cigarette, a card, a pen |
| Grab | a claw swipe |
| Clasped | both hands together (one half on each side) |
| Chop | a stiff flat hand |

Five gesture hands come along as extras: point, peace sign, finger gun,
thumbs up and middle finger. They are marked optional in the file and
only a few gestures use them, so a game can ignore them. The character's own hands show; the
others are hidden, and a game switches a hand by showing another shape
(no animation: the hand simply changes, old-school style). Each clip says
which hands it is posed for: a fist while it holds a potion bottle, the
cup in a vape wand's clips and round a phone's handset. A wand lies right inside the cup, from a slim
pen to a big box, in the Creator, in every clip and in a game. The small ball the stage puts at each wrist
(so a bent wrist has no hard kink) is in the `.glb` too, on the fore arm,
in the skin or sleeve colour, exactly where the stage draws it. On small
hands in thick sleeves it is no thicker than the hand, so a wand in the
palm does not touch it.

**All loadouts in .glb** on the Save menu (also in Settings, off by
default) adds, besides the clips for what the character carries, every
other loadout's clips: bare hands, a sword, two swords, a sword and
shield, a vape wand (its spells too). For a game whose equip screen
changes what a character carries. It roughly doubles the clips. Each
clip says which hands and which gear (on which hand or arm) it expects;
the gear itself comes from its own `.glb`.

**Colour variants in .glb** on the Save menu (also in Settings: None, 2,
4 or 8) puts that many other colour sets of the character in its `.glb`:
its clothes, hair and jewellery recoloured, its skin, eyes, blush and
lines kept, for a game's NPC and enemy variants from one file. The same
character always gets the same variants. Each variant has its own body,
gear and face pictures; a game switches between them (EXPORTS.md, Colour
variants). Each adds about one picture set to the file.

**Moving parts.** What moves on its own on the stage moves in the `.glb`
too: a propeller cap's propeller spins and a halo bobs in every clip;
antennae, dangling earrings and loose locs are swinging bones a game's
physics can move. With separate equipment, each item's moving parts move
in its own file (a spinning propeller has its own looping animation).
Details: EXPORTS.md, "Moving parts", "Hands", "Loadouts".

**Drawing order.** Each part in the `.glb` says how far ahead the Creator
draws it (glasses over the face, a hat over the hair, a hem over the
shoe), so a game can keep the same order where two parts lie close
(EXPORTS.md, "Depth bias").

Character `.glb` and `.png` exports also go to the Asset Locker.

### Equip set

Start menu → Save → **Export equip set** (characters). For a game where
the player changes clothes one piece at a time (an equip screen).

1. The character you are making is the player.
2. Tick saved characters: every garment they wear (top, jacket, bottoms,
   socks, shoes, hats, glasses, jewellery, bags, belts, chains) becomes an
   item, in the colours they wear it, fitted to the player. The player's
   own outfit is always in.
3. **Underclothes**: what the player wears under it all (a bra, braless or
   a vest, with underwear or boxer shorts; it starts on what the player
   wears, if that is underclothes).
4. **Make equip set**.

What you get, in a folder `<name> equip`:

- `<name>.glb`: the player in its underclothes and bare feet, with its
  face, hair and every game move. Its skin is cut into zones (neck, chest,
  belly, hips, upper arms, fore arms, hands, thighs, shins, feet) that a
  game hides under the clothes.
- A `.glb` per item, in a folder per slot (`top/`, `outer/`, `bottoms/`,
  `feet/`, `head/`...). Trousers come three ways: over shoes, tucked into
  boots, and over bare feet; each pair of shoes says which it takes. A hat
  that presses the hair comes with the hair as it is under it. What moves
  on its own (a propeller cap's propeller, dangling earrings) is its own
  part in the item's `.glb`, spinning or swinging as in the Creator, and
  see-through things keep their tint, picture and clear look. Long
  hanging cloth (a long skirt,
  tassets, a top's tail) moves as in the Creator: the item's `.glb` has
  its own cloth bones and, for every move of the body, a cloth move of
  the same name that the game plays with it (it lies on the legs when
  kneeling, falls from the knees, spreads on the floor).
- An inventory icon per item, beside its `.glb` (`<item> icon.png`): a
  128-pixel picture of the garment alone, in the colours worn, in the
  same style as the weapons' and items' icons (a pair of earrings or
  shoes side by side), for a game's item list.
- `equip.json`: every item, its slot, its layer, the skin zones it hides,
  which garments it can't be worn with, and its icon, and which items each
  outfit wears.

The same garment in the same colours from two characters is one item. A
garment cut for another body type only (Juno's, Kei's and Bo's first
clothes) is replaced by the closest one that fits, in the same colours,
and `equip.json` says which. A top with a hood comes with its hood over each jacket
of the set, as a file of its own: under a jacket the game shows that in
place of the top's own hood, over the jacket's collar. A jacket worn
zipped is worn as the top, as in the creator: the game takes the top
off while it is on.

Where it goes: Windows and Linux: `Documents/Character Creator/<name>
equip`. Android: `Asset Locker/Equip sets/<name> equip`. Full details:
EXPORTS.md, "Equip set".

### The other creators

| Creator | Files |
|---|---|
| Weapon | `<name>.glb`, `.png`, inventory icon |
| Ride | `<name>.glb`, `.png` |
| Vehicle | `<name>.glb` + `<name>.vehicle.json`, `.png` |
| Car | `<name>.glb`, `.png` |
| Item | `<name>.glb` + `<name>.item.json`, `.png`, inventory icon |
| Room | `<name>.glb`, `.png` (the room design is in the Locker's Presets) |
| Room: Export whole place | A folder: `<place>.building.json` (which door leads to which room) and every room's `<key>.room.json` and `<key>.glb` |
| Room: Export in tiles | A folder: `<name>.world.json` (the map), `tiles/`, `far/`, `pictures/`, `backdrop.glb`, `sky.glb` (EXPORTS.md, Big worlds) |
| Monster | `<name>.glb` with every move, `.png` |
| Effects | `<name>.png` + `<name>.vfx.json`; Voxel: `<name>.voxel.glb` + `<name>.vox` + `<name>.voxel.json` |
| Game UI | `<name>.png` + `<name>.ui.json` + `<name>.pixelforge.json` |
| Sound effects | `<group>/<name>_NN.wav` (one a take), `sfx.json` and `creator_sounds.json` |
| Fonts | `<id>.ttf`, `<id>.png` + `<id>.fnt` + `<id>.bmfont.json`, and `fonts.json` |

A room's or area's `.glb` also tells a game what is solid: every building
and every object standing in it has a few simple blocks round it to bump
into, bridges have their side walls as lines, and each lane says where a
whole car can be put.

In the Clean look its streets are saved light: about a third of the
triangles, looking the same by day, at night and in the rain, so a big
world runs faster.

### Using exports in Clip Studio

Clip Studio (the clip and skit maker) uses these same files, so what it
shows is what a game gets:

- A character `.glb` plays its own moves from the file (in a recipe,
  `own:<move>`, e.g. `own:drinkPotion`), changes faces by their names
  (blinking, talking, moods; in a mood it blinks and talks in that mood's
  own face at the file's timings, and a weaker mood uses the file's 50%
  picture), swings its hair and coat tails, and shows a
  move's props (the potion bottle, the phone's handset) while the move holds them.
- Weapons and shields: their `.glb`s hang on the character's hand and arm
  points at the file's size (`"gear"` in the recipe). A saved character
  carries what it carries in the creator.
- A saved character (Locker preset or design file) is exported in memory
  first, so it has every move the creator has.
- Cars, rides, items, weapons, vehicles and monsters (`.glb` or saved
  design) can be in a clip or skit; characters can sit in a car's seats
  (`"seat"`). The app's cast picker lists them by kind.
- A room `.glb` is a set, with its rides and bulbs running. A person's
  actions can switch its objects as its file allows: `{"object": "lamp1",
  "state": "off"}` (any of its states: a cabinet `broken`, a chest `open`),
  `{"object": "menu1", "alt": true}` or `{"object": "burger1", "look": 2}`
  (a look's number or its name).
- Face shots find a clear view of the face past a car's pillars or the
  furniture.

Gear is shown or put away per clip as the character's file says (`gear:
held` or `stowed`: dances, drinking, walking and sitting in a car put it
away), so a recipe no longer needs `"gear": []` for those.

Not yet: mood strengths and mood blinking, and vape smoke started by
a clip's own cues. Recipe details: `apps/clip_studio/README.md`.

---

## 18. Settings and looks

### Looks

The look is how the 3D is drawn. Change it in the Start menu's View page; it
is remembered between runs.

| Look | What it is like |
|---|---|
| PS1 | 240 lines, wobbly, chunky pixels; flat pictures (a book's cover) bend as they turn |
| 360 | A little sharper, still wobbly |
| 480 | Sharper, less wobble |
| 720 | No wobble |
| 1080 | Sharp, smooth textures |
| Clean | Smooth, for big TVs: things as they really are (the default) |

Whatever the look, models are built to the **"Dreamcast 2"** size target:
past the PS2, short of the PS3, kept on the lower end so a full scene stays
light (see section 19). Exports are made in the look set now: Clean's
pictures are finer, so its files are bigger than the PS1 look's.

### Settings page

Start menu → More → **Settings**:

- **Full screen** (F11 on the PC).
- **Menu sounds** and **Menu music**, with **Music volume**.
- **Graphics: Normal or Gentle.** Gentle is for graphics drivers that crash
  or freeze: it uses the Classic renderer instead of the graphics card one,
  makes fewer pictures at once, and makes option pictures more slowly. The
  app switches to Gentle by itself after a graphics-driver crash or freeze,
  and tells you; switch back here.
- **Look** (as above).
- **Backdrop**: Dark, Light, PoMo, Swirl, Blue Skies, Tag Wall, Loop Hills,
  Polygon Dusk, Arcade, Sunset Grid, Doodle Folder, Test Card, Holo Foil,
  Skate Park.
- **Text size**: Normal, Large, Larger, Largest.

---

## 19. Triangle budgets

Triangles are the small flat pieces a 3D model is made of. Each kind of
thing has a budget so a game scene stays light. The preview's top left shows
the count; it turns pink when over.

| Thing | Budget |
|---|---|
| Character | 6,000 (plus 1,500 for each weapon carried) |
| Weapon or shield | 1,500 |
| Item | 1,000 |
| Ride (skateboard) | 1,000 |
| Vehicle | 4,000 |
| Car | 6,000 |
| Whole room with everything in it | 40,000 |

In the Character Creator a part that would push the character over its
budget is greyed out with a reason ("Too bulky with this jacket", "Too much
with everything else on"). Randomise only makes characters that fit. Big
hats and layered necklaces are the parts most often too much.

Rooms also have an object limit (60 in a room up to 12 m square, up to 200
in big spaces), because the plain renderer sorts triangles without a depth
buffer.

---

## 20. If something goes wrong

- **Crash catcher:** if the app closed badly, the next start shows a report
  with a QR code. It is also in the Dev Dashboard.
- **Graphics trouble:** the app switches to Gentle graphics by itself after
  a graphics-driver crash or freeze. If the picture freezes, the character
  is saved first so it can be brought back.
- **Self-test:** the app can drive itself to hunt for crashes. See
  `SELF_TEST.md`.

---

## 21. Keeping this manual up to date

- Every change to a creator updates that creator's section here, in the
  same piece of work: new pages, rows, parts, families, exports or limits.
- A new creator gets its own section, a line in the table in section 1, and
  a line in the Contents.
- Only what the app really does goes in. Half-built things are marked as
  such.

Being worked on at the time of writing (not described above until they are
in the app): new cast characters, more battle effects
(and voxel or 3D versions), and skull prints.

---

## 22. Game UI

Start menu → **Game UI** (from any creator). Browse and export a kit of game interface
pieces, all made in code (no bought art), for JRPGs and other games.

Groups (LB/RB flip them):

- **Arrows**: triangle, chevron, double chevron, direction and scroll
  arrows (each pointing four ways), the bouncing "more text" arrow, a
  target arrow that bobs over a head, a diamond marker.
- **Cursors**: pointing hands (white glove, gauntlet, theme colour;
  pointing right or down, with a bob), selection brackets, a selection
  frame and a menu-row highlight.
- **Buttons**: a button and a round button (normal, hover, pressed,
  disabled), check box, radio button, on/off switch.
- **Prompts**: plain controller buttons with no console's marks: face
  buttons lettered A, B, X, Y, blank face buttons in four colours, a
  which-button diamond, L and R shoulder buttons and triggers, a d-pad,
  a stick, a small pill button; key caps A-Z and 0-9, arrow keys and a
  blank wide key.
  **Start** and **Select** have their own marks (a triangle, two squares).
- **Numbers**: damage (white), critical (yellow to orange), heal (green),
  MP (blue), poison (violet) and guard (steel) digits with + - %, small
  HUD and menu digits, the words MISS, GUARD, WEAK and CRITICAL, and a
  yellow and a red burst to put behind a big hit.
- **Icons**: menu commands (information, my saved things, attack, magic,
  skills, items, defend, run,
  equip, status, save, map, settings, party, back, close, confirm, talk,
  look, use, get in, get out), a mail envelope (closed, open), and buy,
  sell and money for a shop; and for games with vehicles and guns: drive,
  weapon, ammo, repair, tow, wanted poster, and a second letter (mail, new
  mail) and money (one coin).
- **Item kinds**: a small picture for each kind of goods in a list:
  medicine, food, armour, machine part, key item, scrap.
- **Status**: poison, sleep, stun, burn, freeze, silence, blind, regen,
  haste, slow, attack up/down, defense up/down, paralysis, confusion,
  acid, part broken, out of shells; down, and paralysis, confusion and
  acid drawn a second way.
- **Battle**: a row of **trouble lamps** (fire, acid, poison, stun,
  down; each dark or lit), a **weapon slot** for a vehicle's guns
  (empty, loaded, picked, broken; a window on it for the shells left),
  an **on foot / driving** tag, and **turn faces** for enemies in the
  turn order (person, beast, machine, vehicle, boss), an **item slot**
  for a row of items or skills (empty, picked, cooling down, locked)
  and a **party panel** (a place for a face and three bars; idle, its
  turn, down).
- **Targets**: **lock-on brackets** that close in and turn red, an
  **arrow with a bar** to hang over a fighter, a **ground ring** to lay
  under one and a see-through **range circle**, each in foe red, friend
  green, yellow and picked blue.
- **Maps**: **map tiles** for a map built room by room (room, the room
  you are in, a room not seen yet, halls, doors, stairs, chest, exit),
  **map markers** (you, friend, foe, boss, goal, shop, save, rest), a
  round **radar**, a **compass** (eight directions) and a **time
  badge** (morning, day, evening, night), a **floor badge** (plain, way
  up, way down) and a **bubble** to hang over a parked ride (tank, car,
  animal, blank).
- **Talk**: a pointed **name tag** for a speech box (point right or
  left), a **two-choice box** and a **place-name plate**. More for
  battles (group Battle): an **enemy tag** with a bar, a **command
  row** with a socket for a button, a **timing gauge** and its marker,
  a **hit-count burst** and **order tags**; and with the icons, a
  **money counter** and a **pause badge**; a round **face badge** and
  a small **head frame** for a row of party heads. Every plate is blank: a
  game writes its own words and numbers on it.
- **Windows**: windows, border-only windows, sunk panels, title plates, a
  speech tail, portrait frames, turn-order slots (ally, current, enemy).
- **Bars**: bar frames and fills (HP, low HP, MP, time, EXP).
- **Animations**: a loading spinner, a loading ring arrow, a "press a
  button" blink.
- **Racing HUD**: everything a racing game shows on screen, in ten
  styles (below).
- **Item kinds**: one icon per kind of thing in a bag or shop list:
  medicine, food, drink, ammo, gun, blade, armour, hat, accessory, key,
  tool, part, fuel, scrap, bomb, book, toast, life (a heart), speed (a
  running shoe).
- **Screens**: an empty wanted poster (three papers; a see-through
  window for the picture, room for the headline, name and reward), a
  vehicle status panel (armour, main gun, sub gun, special, engine and
  load, each with an icon, a slot for its number or bar and a spot for
  its state lamp), the six vehicle icons and the lamp (ok, damaged,
  broken, none) on their own, a mail window with an envelope on its
  header strip, and a "new" badge (dot, sparkle, or the word NEW). The
  exported `.ui.json` says where the game's own picture and words go.
  Also here: a **money counter**; a **shop row** (normal, selected,
  disabled) with a slot for the item's icon and a price field, and a
  **tab** for Buy / Sell; an **equipment slot** (empty, filled, selected,
  locked) with grey signs for what an empty one is for (weapon, head,
  body, hands, feet, accessory); a **place-name banner**; a **save
  slot** (empty, filled, selected) with a picture field and three lines;
  four **screen changes into battle** (iris, slashes, blinds,
  squares) and one **out of it** (the dark tears open down the middle),
  to stretch over the whole screen, each dark and in **white** (for a
  flash, or for a game to tint any colour).
- **Map markers**: round markers for an item shop, weapon shop, armour
  shop, parts shop, inn, bar, medic, fuel, save point, exit and a wanted
  target, each its own colour and sign.

Left and right change the **theme**: PS1 Blue, Clean Glass, Parchment,
Neon Arcade, Candy Pop, Iron & Ember. Prompts, numbers and icons keep
their own colours in every theme.

Controls: up and down pick, A **Export this**, X **Export** the group (in
the theme picked), Y **Export all** (the whole kit, every theme and
every racing HUD style), B closes.

**Racing HUD styles.** The Racing HUD group comes in ten styles, each a
whole look of its own, not just colours: **Clean Sim** (thin white
lettering, no boxes, hairline bars), **Car Dash** (chrome-rimmed dials
with a needle, amber readouts, a sat-nav screen), **Neon Night** (glowing
cyan and magenta lines, a ticked rev arc), **Glass** (leaning tinted
panes, gauges of glass blocks), **Minimal** (hairlines and small thin
lettering in one colour), **Mobile Arcade** (fat outlined letters, bright
chips, a thick ring gauge), **Retro Pixel** (pixel art: leaning plates,
block numerals), **TV Broadcast** (dark slabs, white name boxes, a timing
tower), **Angular Sport** (red slashed blocks, a red disc gauge, dotted
bars) and **Trip Computer** (grey-green liquid-crystal screens, bar
digits). Every style has the same 64 kinds of piece: speedometer,
tachometer, speed and gear readouts, shift lights, race position,
running order, lap counter, times, sectors, progress, boost, fuel,
temperature, damage, four kinds of map and their markers, countdown,
start lights, wrong way, final lap, finish, money and reputation
pop-ups, objectives, and the style's own digits and lettering.

**Touch controls.** Every style also has the controls a game on a phone
needs, drawn to match and see-through: a steering pad with its knob, gas,
brake and reverse, drift, boost (empty, ready, pressed), back on the
road, change car and pause; and for any other game a thumb stick, jump, attack, use and
talk buttons, cast, shoot, aim, reload, throw, block, dodge, use an item,
swap weapon, crouch and map for the games that have them, and two blank
ones for whatever else. They are at the end of
the Racing HUD group, each with its let go and pressed pictures, and the
style's layout already has a place for each under the right thumb, with
the rest of the HUD moved out from under them and clear of the car. There
is a second set of places for a narrow screen like the Retroid's.

On the Racing HUD the **Style** row names all ten: tap one, or press
left and right to step through them (on the way through Retro Pixel,
left and right go through its seven themes first: the six above and
Street Sticker). The piece you had picked stays picked in the new style
(the lap counter stays the lap counter). The nine smooth styles have
their own colours, so the theme row is replaced by a line about the
style. X exports the whole style picked.

Mix and match: every kind means the same thing in every style, so a
game can take the speedometer of one style and the map of another.
`racing_hud.json`, saved with any racing piece, lists the ten styles,
which piece is which kind in each, and where each style puts its pieces
on the screen; a game can change every piece's position, size,
see-through amount and whether it shows. Gauges come as a face plus a
lit layer or a needle, so a game moves them by the speed or revs.

Exports go to `Documents/Character Creator/Game UI`: `<name>.png` (all
its frames in a row), `<name>.ui.json` (sizes, frame names, timing,
pivot, which edges stay fixed when stretched) and `<name>.pixelforge.json`
(open it in Pixel Forge to edit). Themed pieces have the theme in the
name (`window_ps1`). The racing HUD's smooth styles are drawn for big
screens with soft edges, so they come as `<name>.png` and
`<name>.ui.json` only (no Pixel Forge file); their files start with the
style (`neon_speedo`). Full detail for game makers: EXPORTS.md, "Racing
HUD: ten styles". A single export also goes to the Asset Locker's
Sprites.

The **Game pack** (section 15) can take the kit too: tick the themes and
the racing HUD styles you want under **Game UI** there, and they go in the
pack's `ui/` folder with a list file, `ui.json`.

---

## 23. Lighting

A lighting set shared by every creator (`packages/lighting_kit`): looks
that light whatever is put in them (a room, an outdoor area, a character,
a car), for games, videos, cut scenes and screenshots. Nothing in a
creator is changed by it: the creators' own light is as it always was,
and every look ships so a game picks.

**What is in the set**

- **33 looks**: times, weathers and moods.
- **9 shot set-ups**: lights set out round the camera for a
  picture or a cut scene, wherever the subject stands.
- **18 light fixtures**: lights that flicker, pulse, flash and sweep,
  to stand anywhere (a fire, a television, a police bar, club spots).
- **Shadows** under characters, cars and things: a soft blot sized by the
  look (short and dark at noon, long at golden hour, faint under cloud).
- **A grade** on the finished picture where a look has one (a flashback's
  faded sepia).

**The looks**

| Name | What it is |
|------|------------|
| Clear day | The creators' own daylight: even, a little warm. |
| Golden hour | A low orange sun, long shadows, cool shade. |
| Overcast | A grey lid of cloud: soft light from everywhere, hardly a shadow. |
| Harsh noon | The sun straight overhead: hard light, dark shade, short shadows. |
| Moonlight | A clear night: blue light from a high moon, the lamps on. |
| Blue hour | Just after sunset: everything deep blue, the first lamps on. |
| Dawn mist | A pink sunrise through thin mist. |
| Neon night | A city night lit by signs: magenta one side, cyan the other. |
| Rain | A wet grey day: dull light, a close horizon, wet ground. |
| Storm | Near dark under black cloud, lit white by lightning. |
| Fog | Thick pale fog: nothing shows beyond a few steps. |
| Snow day | Bright and cold: a low white sun, light thrown up off the snow. |
| Desert heat | Wasteland sun: white-hot light, warm bounce off the sand, far haze. |
| Sunset backlight | The sun going down behind everything: orange edges, dusky fronts. |
| Dungeon torchlight | Underground dark, a carried torch's warm restless light. |
| Campfire | Night outdoors by a fire: warm from low in front, cool moon behind. |
| Spooky green | A sick green night: light from under, a glowing mist. |
| Blood moon | A red moon over a black land: the boss is near. |
| Underwater | Blue-green depths: light wavering down from the surface. |
| Forge glow | Lava or a furnace below: red light from under, black above. |
| Stage spotlight | A dark stage, one white spot from above, a blue one from behind. |
| Dramatic side light | One hard light from the side: half lit, half black. |
| Flashback | A memory: washed out, sepia, glowing at the edges. |
| Dream | Bright and soft all over: a dream, a heaven, a title screen. |
| Cosy lamp | Indoors in the evening: one warm lamp, blue from the window. |
| Fluorescent | Shop, office and mall light: flat, cold, a little green. |
| Broken tube | A dark corridor under one failing tube. |
| TV in the dark | A dark room lit only by a television's jumping light. |
| Arcade glow | A dim arcade: screens and signs in every colour. |
| Police lights | Night, red and blue flashing in turn from two sides. |
| Club lights | A dance floor: coloured spots changing overhead, a strobe. |
| Red alert | Alarm: everything pulsing red, a beacon sweeping round. |
| Ship interior | A spaceship or a lab: cold blue from above, floor strips, one warm console. |

**The shot set-ups**

| Name | What it is |
|------|------------|
| Portrait close-up | A soft warm key by the camera, a cool fill, a light in the hair. |
| Three-point rig | Key, fill and back light: the studio standard. |
| Silhouette against the sky | A black shape before a burning sky, a thread of light on its edge. |
| Hero rim | Dark front, two coloured lights from behind: a poster shot. |
| Top light | One lamp straight overhead in the dark: an interrogation. |
| Under light | Lit from below, as by a torch held under the chin: a scare. |
| Beauty light | The key high over the camera, a glow from below: flattering. |
| Two-colour split | Warm from one side, cold from the other: a face-off, a choice. |
| Showroom | Even light all round with soft edges: a car, an item, a turntable. |

**The light fixtures**

| Name | What it is |
|------|------------|
| Candle | A small steady flame with a slow waver. |
| Torch | A wall or hand torch: warm, restless. |
| Camp fire | A fire on the ground: a wide warm pool, embers under it. |
| Fireplace | A fire in a hearth, thrown forward into the room. |
| Television | A screen's light jumping from shot to shot, thrown forward. |
| Arcade screen | A game cabinet's screen: bright colours changing. |
| Police light bar | Red and blue double flashes in turn (on a roof: 1.2 m wide). |
| Amber beacon | A turning warning lamp: a beam sweeping round (tow truck, road works). |
| Alarm lamp | A red lamp pulsing once a second. |
| Strobe | Six white flashes a second. |
| Club spots | Three spots aimed down at a floor, changing colour in turn (hang them about 3 m up). |
| Mirror ball | Two thin beams turning opposite ways, changing colour. |
| Neon sign | A sign's coloured glow with a faint buzz (recolour it to the sign). |
| Broken tube | A failing strip light: stutters, drops out, comes back. |
| Lamp cone | A steady cone straight down from a lamp head (stand it at the head's height). |
| Searchlight | A narrow white beam sweeping slowly round. |
| Lightning | A double white flash every four seconds or so (stand it high and far off). |
| Magic orb | A slow glow drifting through colours: a crystal, a save point. |

**The light types behind them** (engine3d): a sun with a direction, more
lights from far away (fill, back), point lights, spotlights with a cone,
a coloured rim along edges, and lights that change over time (flicker,
pulse, strobe, steps, colour cycle, a sweeping beam). They work in the
PS1 look and the clean look (the default).

**Where you get it**: every **Game pack** (section 15) has a `lighting/`
folder with `lighting.json` (every look, shot set-up and fixture as
numbers) and `shadow_blots.png` (the shadows' picture). `EXPORTS.md`,
"Lighting", says what every number means, with the sums, so a game or a
video tool makes the same light.

**Outdoor areas**: each look names the time of day it sits on (dawn, day,
dusk or night), so a game loads that file of the area and puts the look
over it; looks for the dark say the lamps are on, and torchlight makes
them flicker.

**Seeing a design under a look**: in the Character, Car and Room
Creators (rooms and outdoor areas), open the Start menu, go to the View page
and step **Lighting** left or right:
None, then every look, then every shot set-up. The preview changes at
once:

- the character or car takes the look's light, stands on a plain ground
  with its soft shadow, and the look's sky replaces the backdrop;
- a room or area keeps its own lamps under the look: a look for the dark
  that says the lamps are off turns them off, torchlight makes them
  flicker;
- spotlights lay their pool on the ground; lights that flicker, pulse,
  flash or sweep keep going; a look's picture grade (flashback, dream) is
  over the whole preview;
- the shot set-ups (portrait, three-point, silhouette...) follow the
  camera as you turn it.

None puts the preview back exactly as it was. The look is part of the
design: it is undone and redone like any change, saved with the design,
used for its thumbnail and its PNG export (so a screenshot or a poster
frame is taken under it), and named in its .glb (`extras.lighting`), so
a game or a video knows which look it was shown in. A game can still use
any other look of the set.

---

## 24. Character Creator (non-anime)

Start menu → **Character Creator (non-anime)** (from the Character
Creator). The Character Creator's second style: ordinary people, not
anime, drawn the way a console of the early 2000s drew them. Not
realistic: low-poly. It is on the same skeleton as every character, so
every move plays (fitted to the body: feet and knees stay on the floor, arms
off the trunk, the legs off each other, the seat on the heels and not in
them, folded arms over each other and a wiping hand on the brow, whether the
body is skinny, average, athletic, stocky, curvy or heavy), and it is kept separate from the Character Creator: its
characters are saved, loaded and exported here. (In files and code it is
still called `realistic`.)

**Ready-made characters** (Save page): six people who carry guns, as
pictures: Corner lookout, Drum gunner, Door kicker, Rooftop sniper, Belt
gunner and Energy gunner. Pick one and it is on show in place of the one
you were making (save that first), to change, save and export like any
other. A controller: the d-pad moves, A loads, B closes.

Changes show on the body as you make them; **Updating…** in the corner of the
picture means one is on its way. The camera keeps its distance, so a taller
body looks taller.

What a character is:

- **One low-poly figure, dressed**: about 2,200 triangles. The clothes are
  the figure's own skin (one mesh), so nothing worn can cut through
  anything in any move: a hem over the jeans, a jeans leg stacking on the
  shoe, a flare at the ankle.
- **Standing at ease**: the arms hang close to the sides with the hands
  loose, the weight shifts from foot to foot and the chest breathes. The
  hips bend round, with a soft fold in front, in skin and in every trouser
  leg.
- **Block hands**: rough, chunky hands as the games of that time had
  them, with the fingers and knuckles painted on. Each hand shape is a
  model of its own, swapped in; no hand is ever bent into another. The
  moves do it by themselves: a guard shows fists, a ladder two gripping
  hands that open to reach, a ledge two hands hooked over it, and the file
  tells a game which hand to show when.
- **Hand shapes**, the same set, under the same names, as the Character
  Creator's (section 21, Hands), swapped the same way: Straight (the
  open hand: waving, a handshake), Fist (one solid block; a sword, bat or
  brush goes through it), Cup (an open C: a vape wand lies in it),
  Relaxed, Flat, Grip (closed round a bar: a steering wheel, a handlebar,
  a rail), Pinch, Grab, Clasped and Chop, and the five gesture hands
  (Point, Peace, Finger gun, Thumbs up, Middle finger), and Trigger (a
  fist with the first finger along a gun's trigger). Eight more this creator adds:
  Straight + thumb, Spread, Three, Four, Horns, Shaka, OK sign and Two
  fingers (a cigarette between them). A hand is about 55 to 170
  triangles. Only the hands that show a thumb have one (Finger gun,
  Thumbs up, Middle finger, Straight + thumb, Shaka, OK sign). Switching a hand never
  changes the arm, a cuff or a wristband. Both hands of both bodies have
  them all; the exported file carries every one, the straight hands
  showing.
- **One small picture** (512 px; 256 on request in the file): the folds,
  seams, pockets, print, belt, laces, faded denim and the light itself are
  all painted in it, soft, as that time painted them.
- **A face that moves**: every expression, mood, blink and talking mouth
  the Character Creator's people have, under the same names, each a small
  picture (128 px) a game swaps on the front of the head. All of them are
  in the exported file. The men have their own eyes and mouths
  (narrower eyes, thinner lips, no lipstick); the women keep theirs. The
  men also have a halfway picture for every expression, so a game can move
  from one face to the next without a jump.
- **Three outfits so far, and every piece mixes with every other, on
  either body.** *Hoodie and baggy jeans* (the man starts in it): a light grey
  pullover hoodie with darker raglan sleeves, a big blocky print on the
  chest, its hood on the back and drawstrings; relaxed faded jeans stacking a little
  over chunky skate sneakers; a dark beanie with a pale band. *Crop tank and
  flared jeans* (the woman starts in it): a
  black fitted crop tank with wide straps, a bare waist; low faded jeans,
  slim at the hip and flared at the ankle, a dark belt with a silver
  buckle; a black wristband; sneakers; her hair in a ponytail. *Striped tee and baggy
  jeans*: a striped tee over a white long-sleeved shirt with a line print
  down the sleeve, wide jeans with turned-up cuffs, black canvas low tops
  with white toes, shaggy hair over the ears, two silver chains, a steel
  watch and black beads. They are this creator's own clothes, not the
  Character Creator's.

The preview on the right is the exported file itself, read back and
playing its idle, so what you see is what a game gets. Drag it (or **Y**)
to turn it; **X** switches between the whole body and the face. On a phone
held upright the preview is above the rows.

Pages (LB/RB flip them; up and down pick a row, left and right change it,
A chooses, B closes):

- **Body**: **Body** (Man / Woman), then the sliders every character has:
  **Height, Head, Legs, Shoulders, Build** (85% to 115%). **As measured**
  puts every slider back.
- **Part by part**: **Neck length, Neck width, Torso width, Torso length,
  Bust, Belly, Hips, Arm thickness, Arm length, Hand size, Leg thickness,
  Foot size, Muscle**, and seven only these people have: **Waist, Butt,
  Thighs, Calves, Abs, Muscle tone, Shoulder height**
  (-100 to +100). **Parts as measured** puts these back. Body types come
  from a few together. A game heroine: Legs 105%, Bust +75, Waist -55,
  Butt +30, Arm thickness -20. A slim skater: Head 108%, Build 92%,
  Bust -30, Hips -40. Curvy: Bust +80, Hips +80, Butt +90, Thighs +80.
  Heavy: Build 112%, Belly and Waist up, Arm thickness +80, Abs -100.
  **Abs** is how much the stomach's muscles show on bare skin: -100 is a
  smooth stomach, +100 a hard six-pack. **Muscle tone** does the same for
  the chest, back, arms and legs. **Shoulder height** slopes the shoulders
  down (-100) or squares them (+100).
- **Face** (the view goes to the face): **Face** picks the whole face it
  starts from (20 women's, 20 men's, any of them on either body). Then
  change what you like in it: **Skin tone** (41), **Eye shape**,
  **Eyebrows**, **Nose** and **Lips** (42 each). Left and right go through
  them one by one; A or a tap opens them all as pictures, on your
  character's own skin, and shows each on the character before you choose.
  **Face's own** puts a part back to the one the face came with. Any part
  fits any face and skin tone. Eye shape 42 has its own blink, in five
  steps, and looks eight ways. **Beard** (None, Goatee, Circle
  beard, Soul patch) and **Moustache** (Off / On). They are short,
  trimmed hair painted on the face, and they mix: a circle beard with the
  moustache joins round the mouth. Any head can have them. For a full or
  long beard see **Beards** with the clothes: **Short full, Big full, Long,
  Long with one braid, Sharp pointed, Square-cut, Round curly, Very long
  wavy, Forked, Long with two braids, Long with three ties**, and on the
  chin alone **Long goatee** and **Chin braid**: real shapes that hang from
  the jaw over whatever is worn. Each goes with the moustache or
  without, on either body, any head and any size. A beard is in the hair's
  colour until you pick one for it (grey and white are among its ready
  colours), and the moustache takes the beard's colour; the ties of
  the braided and tied ones have a colour too.
  A few moves (arms crossed, drinking, hugging yourself) go through the
  bigger beards: the page says so under the character, and the exported
  file marks each such move for the game.
  **Creature eyes** gives them a creature's or a machine's (Cat, Goat, Frog, Snake,
  Lens implant, Titanium implant...) and **Teeth** a creature's mouth
  (Vampire fangs, Shark teeth, Serpent fangs and tongue, Orc tusks, Steel
  teeth); **Their own** puts them back. They blink, talk and show every mood
  like any face, and they are in the exported file's faces.
- **Skin marks** puts marks on the skin, up to 12 on a character; nobody has
  any to begin with. **Add a mark**, then: **Mark** (A or a tap opens all 16
  as pictures on your character's own skin colour): Light freckles, Dense
  freckles, Moles, Age spots, Birthmark, Pigment loss, Sun spots, Wine stain,
  Acne, Rash, Scab, Scrapes, Fine scar, Healed cut, Stitch marks and Raised
  scar. **Area**: the forehead, nose, chin, top and back of the head, front
  and back of the neck, belly, lower back, and on the left or the right the
  temple, cheek, jaw, chest, upper back, shoulder, upper arm, forearm, hand,
  thigh, knee, shin and calf; the view goes there. **Across** and **Up and
  down** move it in that area (on an arm or a leg, all the way round), then
  **Size**, **Turn**, **Heaviness** (each mark its own, from 0% faint to 100%
  heavy; 50% is as it is painted; its soft edges stay soft) and **Mirrored**. **Which mark** goes
  between them; one added later lies over the earlier ones. **Remove this
  mark** takes one off, and **Undo** takes back the last change to the marks
  (a slider's whole drag is one). Marks are painted in the skin: under
  clothes, hair and the eyes and lips, in a colour that shows on that skin,
  and they stay put in every move. What is worn over the area is left off in
  this page's view only.
- Every hairstyle, garment and its colourways by name:
  `catalogue/characters_non_anime.md`.
- **Clothes** works like the Character Creator's own clothes pages. It has a
  page each for **Outfit, Hair, Hats, Glasses, Top, Bottoms, Shoes, Socks, Neck,
  Ears, Wrist, Belt, Underwear** and **Bra**: LT and RT go from one to the next (or tap its name). ◀ ▶ step
  through what there is; **A** (or a tap) opens all of it as pictures of your
  character wearing each one. The one under the cursor shows on the big model;
  A puts it on, B goes back. Below are its **colours**: ready-made colourways
  first (Lime and violet, Tangerine and teal, Night bus...), then a row for
  every colour of its own (the tee: main, stripes, long sleeves, sleeve
  print), where A opens the palette and any colour you mix, and **Reset
  colours**. **Hair** has a beanie, a ponytail, a shaggy cut and a **Shaved
  head** (short stubble in the hair's colour, on either body). **Outfit** puts
  on a whole ready-made look. The underwear pages show your character without
  the clothes over it; they stay on. Neck, Ears, Wrist, Belt, Top and Bottoms
  can be None.
  **Hair** has 19 more beside the first three: long and straight, long with a
  thick fringe, shoulder length, chin length with flicked ends, low bunches,
  long waves, big streaked waves, messy curls, feathered, ringlets, curly to
  the shoulder and to the chin, big crimped hair, very big curls, a big and a
  short afro, curls piled up, a high top and long box braids. Each comes in
  eight colours, and streaked ones have the streaks as a colour of their own.
  They hang over the clothes and follow the head, and the ends lie on the
  chest and back.
  Then over a hundred more, each with its name under its picture: pixies, bobs,
  long waves and layers, mullets, curtains, big teased hair, bowls, round and
  parted afros, flat tops, fades with a shaved line, undercuts, mohawks and
  spikes; and tied hair: braids (tight, loose, wide, crossed, four-coloured),
  cornrows, buns, puffs, bunches, twists, locs, bubble braids, rolls, horns
  and a tall twisted cone.
  - **Colours** on these go further. Two-tone, streaked and fading hair has a
    **Second colour** (up to four in all); a cut with shaved sides may have
    the **Shaved part** in its own colour; beads, bows, flowers, clips and
    chains are **Worn in it**. The ready-made colourways recolour the hair
    and leave what is worn in it.
  - Under a hat the hair on top lies flat, what stands up (a bun, a spike) is
    left out, and braids and long ends come out below its edge. A headband
    keeps all of it: the buns stay up, and very thick hair goes over the band
    behind.
  - Long hair lies over whatever is on the back: a hood, a collar, a thick
    jacket, on every size of body, with a hat on or off. It is laid afresh
    each time the top, the hat or the body changes.
  **Hats** (39, or None): four beanies, a flat-peak and a curved-peak cap, a
  cap worn backwards, a newsboy cap, a bucket hat, a crochet cap, a bandana
  over the head or as a wide headband, a sweatband, a soft headband and ear defenders. Any
  hat goes on any hair: the hair flattens under it by itself and comes out
  below its edge. Peaks, stripes and undersides are colours of their own.
  (The first hair with its own beanie takes that beanie off when you put a hat
  on.) A ponytail is tied under the hat's edge and hangs out from there.
  Twenty-four more: a beret, a cloche, a sailor hat, straw hats (wide, huge),
  a sun hat with loops and a cord, a fedora with a patterned ribbon, a low
  top hat, a herringbone flat cap, a felt cap with a tall flat crown, a cap
  with a net back, a pompom and a cable-knit beanie, a leopard bucket hat, a
  big shaggy fur hat and a motocross helmet with goggles; and the silly ones:
  hard hat, chef's hat, officer's peaked cap, side cap, patrol cap, two-cornered hat,
  striped nightcap, towel round the hair, black western hat, fez with a tassel,
  jester with bells, watermelon, frog, taco, a cap with a fish through it, a
  propeller cap, a toadstool and a tall striped hat. (Shades pushed up on the
  head clash with the motocross helmet.)
  **Glasses** (19, or None): big round sunglasses, half-rim glasses with nearly
  clear lenses, big square aviators, round wire sunglasses, plastic shades,
  the same in see-through plastic, metal wrap sunglasses, shooting glasses with a
  yellow lens, shades pushed up on the head, metal cat-eyes, leopard frames,
  huge square ones, round ones with thick frames, round ones with a
  metal bridge, joke goggles with spirals, brass goggles (worn, or pushed up),
  small round copper ones and a clear tinted shield. The lenses are see-through, and frame, metal and lens each have
  a colour of their own. They fit both bodies with any hair and any hat;
  pushed up they lie on whatever is on the head, and in tall hair with short
  sides they stick in the hair.
  **Neck** (10, or None): a ribbon with a big orchid, two painted chains, dog tags with a longer chain, a
  flower on a cord, a cross on a ball chain, a big cross with a drop chain,
  two thick chains, a choker with a drop, a long string of beads and fine
  chains in layers. They lie on whatever top is worn, over any chest, and come
  out from under a collar or a hood. Here too are eight **scarves** (knitted, striped,
  plaid, a winter pattern, fluffy, a small silk one tied in front, a bandana and a
  dotted one with their point in front), each in two versions: worn **over** the top
  or jacket, or **tucked in** under it. They fit round any collar or hood; a scarf takes the
  necklace's place while it is on. **Ears** (2, or None): lightning bolts
  and chunky hoops; where hair covers the ear they hang under it, seen only where it opens. **Wrist** (11, or None):
  leather gloves (on under any sleeve; one thing at the wrists at a time),
  a wristband, a watch with beads, two sweatbands, a stack of bangles, fine
  bracelets, a spiked leather cuff, checked arm warmers, a bandana tied on, a bandage
  round one arm and fishnet arm warmers.
  They show on a bare wrist or over a close-fitting sleeve. A hoodie, a jacket
  or any loose long sleeve covers them: they stay on, and are seen again with
  another top. The Wrist page shows them on a bare wrist. Metals, stones,
  beads, leather, cloth and prints are colours of their own.
  **Belt** (16, or None): a duty belt with pouches and a radio, a leather belt with a square buckle, a web belt with a
  flat buckle, a belt with two rows of eyelets, a belt of studded plates slung
  low on the hips, a waist chain of ovals on the skin, a wallet chain, a short
  double chain, the web belt with the wallet chain, and the eyelet belt with
  four hip chains, a western belt with a big buckle and one with a butterfly. A belt takes the place of one drawn on the trousers. Belts
  go round trousers and skirts; the hanging chains need trousers. A long top
  covers a belt (it stays on), and long chains hang out below it; the Belt
  page shows them under a short top. Here too are two shirts tied on by their
  sleeves (a tartan flannel and a two-colour check) a shiny bum bag and a leather
  satchel on a strap over the shoulder; these go over whatever is worn, long tops and skirts too (a skirt that fans out in
  a spin comes through the tied shirt). Leather, edges, buckles, chains, the
  ovals' middles, checks, the bag, its shine, strap and zips are colours of
  their own.
  **Top** has 26 more beside the first ones: a boxy sports jersey (its panels,
  number and stripes in colours of their own), a tie-dye tee (a spiral of four
  dyes on a cloth, each a colour of its own), printed tees (star, sunset,
  comet, ball, zigzag), some with long sleeves or a white tee under them,
  polos, a mock-neck and a scoop-neck tee that tuck in, crops (boxy, shiny,
  net sleeves, frilled off the shoulder), striped and ribbed jumpers, a
  roll-neck, a cropped sweatshirt, a chunky knit, a leaf shirt and a frilled
  bib top. The print, stripes, collar and the shirt under it are colours of
  their own. A long one hangs over trousers and skirts, a cropped one shows
  the waist.
  Seventeen more: a rugby shirt, a cricket jumper, a fold-over rib knit, a blouse
  with a ribbon, a denim blouse with puff sleeves, a cropped sailor top, a loose
  short-sleeved knit, a jumper with balloon sleeves, one over a shirt, cropped
  tees with a teddy bear or an alley cat, a zipped crop top, a flying suit's top
  (it goes with the flying suit trousers), a sweatshirt with shapes all over, a
  blanket-pattern fleece, a paint-splatter tee and a linen waistcoat.
  After them come 18 strappy and fitted ones: halters (one a round winking face on
  a neck band), camisoles, a bralet,
  a ribbed tank, vests (one with long fringe), tied fronts, triangle tops on
  strings, a gym leotard (over leggings it goes on down between the legs;
  into trousers or a skirt it is tucked), a butterfly halter, a fringed bustier and two corsets.
  Their edges, laces, fringe and studs are colours of their own.
  Last come 26 **jackets and open shirts**: a short denim jacket (stitching,
  buttons and the tee under it in colours of their own), a loose double-breasted suit
  jacket (pinstripes, buttons, the silk square in its pocket and the tee
  under it each a colour of its own), a varsity jacket, a big diamond
  cardigan, a long sleeveless one, flannels (open over a print tee, buttoned
  only at the top, long over a cami, tucked in), a short-sleeved check shirt,
  a plain open shirt, a marbled jacket, a leather one with lapels, a knit
  vest over a tee and a zipped colour-block track top; a short work jacket, a
  houndstooth one, a dotted dinner jacket, a fitted one buttoned all the way, a
  windbreaker, a zipped knit, a buttoned and an open-knit cardigan, a leather
  puffer, a blouson with full sleeves and a fleece shrug.
  Then 51 for work, school, bed and rain: a chef's jacket, scrubs, a doctor's
  coat to the hips, work shirts, a bright work jacket, canvas jackets, a tee
  with a bib apron, patrol shirts, a parade tunic, a ship's officer's jacket, a
  field jacket; school shirts and ties, a jumper over a collar; a braided tweed
  jacket, shaggy fur, a velvet hoodie, batwing jumpers, a jumper round the
  shoulders; pyjama shirts and a satin robe to the hips; and raincoats, rain
  shells, rain ponchos and knitted ponchos, all to the hips, one of each in
  **clear plastic** with its own tint to change. The top worn under one
  is part of it and has a colour of its own.
  **Dressed up** (sixteen pieces): a blazer with bound edges over a shirt, a suit
  jacket worn open on a bare chest (on a woman a plain top is under it), a
  shirt with its sleeves rolled up, a kurta shirt to the hips with threadwork,
  a short-sleeved striped tee, crocheted squares over a plain top, a
  sleeveless hoodie and a short pinstriped skirt. On the **Neck** page three
  **ties** and two **bow ties**: they go with any top, close a shirt's collar,
  slip in where a jacket or a V neck closes, and lie round the bare neck
  where there is no collar. On the **Belt** page two pairs of **braces**: what
  hangs over the hips goes in at the waist while they are on, and they need
  trousers or a skirt to hold. Among the hats a **turban**.
  **Bottoms** has 46 more pairs beside the first ones: loose floral shorts,
  tight high knit shorts with zigzags, jeans
  (balloon, panelled, deep-cuffed, fold-over, pinrolled, two-tone, star
  pocket, ripped, bleached, puddling, barrel, skinny, shredded, carpenter),
  flares, cargos, track trousers, capris, leggings and shorts, each with its
  own colours, stitching, buttons or metal to change. Eleven more: cropped
  tartan, huge plaid, wide leopard and wide linen trousers, huge gathered ones,
  sweatpants, flying suit trousers, wide jeans with a stripe down each side, and
  gym, sailor and chequerboard knit shorts. **Denim dungarees** come
  up as a bib on two straps over whatever top is worn, or bare skin: a loose
  top is tucked into them, a cropped one shows the waist at the sides, a
  hoodie, the layered striped tee or a jacket goes on over them (the bib
  shows where a jacket is open). A painted cloth or a picture of your own
  changes their legs and hips only; the bib keeps its own denim. The low
  ones show the
  waist under a cropped top; the high ones come up over it. Every pair
  lies right on the body from the waist to the top of the legs, so it always has
  the hips your sliders give; slim pairs stay on the leg to the knee, wide ones
  fall into their own width from there. A skirt's waist lies on the hips the
  same way. **Cloth**, further down the Bottoms page, makes any pair of
  trousers or shorts out of one of seven painted cloths: dark, faded, worn
  light or smooth denim, cargo twill, striped track nylon, leather. The cloth
  takes the pair's colour; stitching, buttons and white stripes keep theirs.
  Every pair comes in **Its own paint**, with its stitching and button
  colours; choose that to go back to it. **Finer denim**, beside it on the jeans
  that have it (every pair of jeans, and the dungarees), is the same paint with more in it: the
  cloth's grain, stitched seams and pockets, creases and worn edges. **Your own picture** goes on any trousers or shorts:
  at the foot of the Bottoms page, **Save the template to paint on** gives a
  1536 x 1024 picture with the front laid flat on the left and the back on
  the right; paint it in anything, then **Your picture on them** (from the
  Asset Locker) or **Your picture from a file** puts it on. Leave the ground
  round the cloth one flat colour and the creator finds the cloth and lays it
  on the outline itself, even if it came back moved or another size. Grey
  cloth takes the colour of the cloth on the same page, so one picture gives
  every colour; what is painted in a colour (gold stitching, copper, plaid)
  stays as painted. The picture is kept in the character, stays when you
  change to another pair, and **Take your picture off** goes back.
  **Skirts** are
  on the same page, 27 of them (pleated, ruffled, plain and tight minis,
  denim, leather with fringe or lacing, satin, metallic, sequins, plaid,
  dots, stripes, herringbone, flowers, one long on one side, a long pleated plaid one, a
  banded lace one with a big bow, a full one to the calf), each with
  its own colours and trims to change: real hanging cloth on either body, cut to its
  sliders, that swings with the legs and flies out in a fast turn, and tucks in
  under them with its hem level when they sit or kneel, the bare
  legs and the underwear under it; a longer top hangs over its waist.
  Beside them is a **long denim dress**, buttoned all down the front: its bodice
  goes on over whatever top is worn (a tee under it, or bare skin), a jacket or
  a hoodie goes on over it. Denim, stitching and buttons are colours of their
  own; a picture of your own changes its skirt only. Three more dresses go on
  the same way: a pinafore with double buttons, a dotted halter dress with two
  frills and a draped one with one shoulder.
  Your own picture goes on a skirt too, the same way: its template is one
  strip that goes all the way round, the front in the middle and the back at
  both ends. **Tops and jackets** take one as well, on the Tops page: every
  one but *No top*. Their template has the front on the left and the back on
  the right with the sleeves hanging beside them. Leave the pink ground round
  the cloth as it is; where a neckline or an arm hole is cut deeper, the skin
  shows. For an open jacket paint the gap pure green (0, 255, 0): the top it
  has under it shows there, in its own colour. A shorter hem or sleeve in the
  picture is fitted to the top it is put on. A character keeps one picture for
  tops, one for trousers, one for skirts and one for shoes.
  **Shoes and boots** take one on the Shoes page. Their template has the shoe
  from its outer side on the left and from its inner side on the right, each
  side opened up to the line along the top (paint half the laces on each);
  boots have a template of their own with the leg on it. Where the picture
  leaves the pink ground (a court shoe's opening, sandals) the foot or the
  sock shows. Both feet wear the same picture, mirrored.
  **Dresses in two pieces**: eight short dresses, a nightdress, a playsuit and a
  school outfit come as a top on the Tops page and a matching short skirt or
  shorts on the Bottoms page (striped and corduroy shirt dresses, a black
  sundress, a shimmering slip dress, one edged with cloth flowers and so on):
  wear them together, or each with anything else. **Swimwear**: seven swimsuits
  on the Tops page (wear them with *No bottoms*: they go on down between the
  legs, in place of the underwear; over leggings like the leotard; tucked into
  anything else), four swim tops with three swim bottoms (on the underwear page), and eight swimming
  trunks. The Bottoms page also has kitchen, scrubs, field, uniform and
  riding trousers, two canvas dungarees, 11 pyjama trousers and sleep shorts,
  patchwork harem trousers, jeans with huge cut-outs and joggers with bright shapes.
  **Punk, clear and dressing-up clothes** are on the same pages as the rest:
  studded and spiked jackets, strap harnesses, chains and buckles over a top,
  corsets, tartan, leopard and cow minis, torn and patched jeans, chaps; with
  collars, spiked cuffs, arm warmers, stud belts, brass goggles, a tricorn
  and a top hat with goggles to go with them. **Clear plastic** jackets, a
  mac, a tee, dresses, trousers and skirts are really see-through, in any
  tint: what is under them (a top, snug shorts) has a colour of its own.
  Lace and net always have a lining. All of it ends at the hips or well
  above the knee.
  **Bag** has a page of its own, 11 bags (or None): seven backpacks (two small
  ones with a flap, a **clear** one with your things in it, cord, canvas,
  hiking, school), a fringed bag, a quilted one on a chain, a big holdall on a
  strap, and a clutch carried in the hand. They lie on whatever is worn, and go
  with a belt, a bum bag or the satchel. The cloth, its second colour, the straps and the metal are
  colours of their own.
  **Shoes** has 49 more beside the first three: flat laced sandals, wrestling boots,
  riding boots, fluffy mules, mesh runners, plain
  leather, two-tone, puffy, chunky and star trainers, canvas and leather
  high-tops, platform clogs, moccasins, mary janes, kitten heels, stilettos,
  glitter platforms, T-strap sandals, flip-flops, strappy heels, and boots
  (work, harness, buckled platform, over-knee, pointed heels, tall leather,
  motocross, big furry, slouchy suede, snow, shearling with rope laces, washed
  denim, cowboy, platforms with flames, pull-on with elastic sides, folded over
  with studs, strapped with round dials, big round rubber ones), loafers,
  checked slingbacks, high-tops with an ankle strap or lit soles, sparkly
  trainers, lattice slip-ons, shoes with toes, trainers with paint drips,
  sport sandals and fisherman sandals. **No shoes**
  is bare feet. Uppers, panels, soles, laces, straps and buckles are colours
  of their own. A tall boot goes over skinny jeans, leggings and bare legs;
  other trousers hang over it. Heels keep the character's feet where they
  are, so every move still stands on the ground: that is why the highest is
  about 5 cm.
  **Socks** (21, or None): ankle, crew, sports, slouch, striped, knee,
  argyle, spotted, thigh-high, fishnet stockings, legwarmers, wool
  tights, thigh-highs with flowers, folk bands, stripes or dots in every colour,
  a stripe down each side and hand-knit fading ones. The page
  shows them under shorts. They go in the shoe and are seen in sandals and
  low-cut shoes; legwarmers go over the shoe and over tight trousers.
  Socks you pick cover the ones some shorts come with; the Bottoms page then
  says so, as those socks' own colours change nothing until you pick **As the
  bottom wears them**.
  **Underwear**
  (21: trunks, boxer briefs, loose boxers, briefs, boyshorts, lace, prints)
  and **Bra** (13) are always on under the rest, on either body, each with
  its own colours. A woman starts in everyday briefs and a T-shirt bra. They lie
  on the body's own skin, so every body slider resizes them. **Bust** goes from nearly flat to
  very full, the middle a medium chest. At every size it begins at the same
  height and grows out and down, and every top follows it: the chest is as
  high and as big in a shirt as in a bra. A man's bra can
  be None (a bare chest); a woman always has one on. **Outfit as it
  comes** puts everything back. At the page's foot are **Blood, Blood
  colour** and **Blood fade**, as in the Character Creator's Start menu
  (section 4). The rest
  of this entry is the earlier detailed body only (a character saved
  before the low-poly look loads as it was, with these): one row per place, each stepping through None and the
  realistic style's own pieces, painted in its look and made on the body's own
  skin so they fit any body shape: **Hat** (Knit beanie, Rust beanie, Black cap,
  Olive cap), **Glasses** (Sunglasses), **Earrings** (Diamond studs, Gold
  studs), **Necklace** (Gold chain, Silver chain), **Wrist** (Steel watch,
  Leather watch on the left wrist; Gold bracelet on the right). After those
  come a few kept from the Character Creator's own set, fitted to the realistic
  head and recoloured: Snapback, Bucket hat, Fedora, Round glasses, Square
  glasses, Hoops. Last is **Shoes**: None (barefoot), White sneakers, Black
  high-tops, Navy skate shoes, Tan work boots, each pair made round the body's
  own feet. Before the shoes come the clothes, made new for this style:
  **Top** (None, White T-shirt, Black T-shirt, Navy long-sleeve, Grey hoodie,
  Red hoodie) and **Bottoms** (None, Blue jeans, Black jeans, Grey sweatpants,
  Denim shorts, Khaki shorts, Denim skirt, Black pleated skirt). Every one
  can be worn by either body. First on the page is **Hair**: None (bald), Buzz
  cut, Short crop, Afro, Bob and Long, each in black and brown (crop, bob and
  long in blonde too); under a hat the hair lies flat so the hat fits.
  Everything worn is painted with the texture library made from the owner's
  photos, recoloured: denim, jersey, rib knit and taffeta on the clothes and
  hats, leather, canvas and suede on the shoes with rubber soles, and the
  Metal Lab's brass, steel and gold on buttons, rivets, eyelets, drawstring
  tips, the watch and the jewellery. They are cloth built round the body's own shape, so
  they fit any slider setting; the underwear stays on under them. All of them are in the exported file, each as its own piece
  (see EXPORTS.md).
- **Gear**: what it carries, on the same rows as the Character Creator's
  Gear page (section 4): **Right hand** (a sword, a gun, a vape wand, a
  brush, a stick), **Left arm** (a shield) **or** **Left hand** (anything
  held in a hand), each with its colours, from the built-ins, your Weapon
  Creator saves or **From the Asset Locker…**. The thing is made to the
  size of this body's own hand, the hand closes round it (a fist, a cup or
  the trigger hand) and stays closed in every move. It is saved with the
  character. The export writes each thing as a file of its own beside the
  character's (`<name> - carried rightHand.glb`...).
- **Save**: **Name**; **Save to Asset Locker** (Presets, with a picture;
  kind `character`, model `realistic`); **Load from Asset Locker** (only
  realistic characters load here: a Character Creator character is refused
  with a message); **Export 3D model (.glb)** (every game move baked for
  this body, with its clips sidecar); **Export 3D model, all moves (.glb)**
  (the dances too); **New character** (a plain one: the low-poly figure in its body's
  outfit). The creator opens on the main man (`milo` of the ready-made
  people below), who also stands in for the man in our pictures and films.

**48 ready-made people** (townsfolk, trainers, passers-by; no story, only
a working name, each
with a face nobody else has) are saved characters in `exports/cast_people`, one
`<name>.character.json` each. Put one in the Asset Locker, load it here,
change anything you like, and export it as any other character.

What the file holds, for game makers: EXPORTS.md, "Character
(non-anime)".

---

## 24. Fonts

Start menu → **Fonts** (from any creator). Our own eight pixel
fonts, for a game's text: **Dialog**, **Small**, **Arcade**, **Terminal**,
**Blackletter**, **Handwriting**, **Comic** and **Runes** (a made-up
alphabet). Dialog, Arcade, Terminal, Handwriting and Comic also have
Japanese kana. Each is shown in a sample line.

- **Export all 8 fonts** writes every font.
- Picking one font exports just that one.
- A controller: up and down pick, A exports, B closes.

For each font you get:
- `<id>.ttf`: a real font file any engine or program loads;
- `<id>.png`: a sheet with every letter, white on clear;
- `<id>.fnt` and `<id>.bmfont.json`: where each letter is on the sheet
  and how far to move on after it (the BMFont layout most engines read).

`fonts.json` lists the fonts exported. Where they go: Windows and Linux:
`Documents/Character Creator/Fonts`; Android: `Asset Locker/Fonts`. The
Game pack (section 15) has a tick box, **Our fonts**, that puts all eight
in the pack's `fonts/` folder. All eight together are about 1 MB.

## 24. Sound effects

Start menu → **Sound effects** (from any creator). The suite's sound
effects library (`packages/sfx_kit`): find a sound, hear it, and export
it as a WAV file a game can use. The menu's music waits while the page
is open.

- **The groups** are the tabs: Menus, Battle, Magic, Footsteps, Body,
  Doors and machines, Monsters and animals, Weather and places, Boards,
  Cars, Things, Junkyard monsters, People, Game kits.
- **Play**: tap a sound. It plays, and what it is for is written beside
  the list. A sound with a round arrow is a loop: it goes on until you
  press **Stop** or pick another.
- **Take**: a sound that has several takes shows them as numbers; tap one
  to hear it.
- **Find**: type a word (`door`, `coin`, `rain`, `nes`) and every sound
  that has it in its name or in what it is for is listed, from all the
  groups. **Show all** (or Find with nothing typed) goes back.
- **Pitch, Size, Length**: make a sound higher or lower, bigger or
  smaller, longer or shorter, from 50% to 200%, and hear it each time.
  Picking another sound puts them back to 100%. Loops do not have them (a
  changed loop may no longer join its own start; a game can play a loop
  faster or slower itself), and a few car sounds have no Pitch.
- **Export this** writes the sound with all its takes, changed as it is
  set: a changed sound gets its own name (`ui_confirm_p125` is pitch
  125%), so the plain one stays. **Export (the group)** and **Export
  all** write the sounds as made. While Find is on, the group is what it
  found. A big export shows how far it is; you can close the page and it
  goes on. All of it is 1,152 sounds, 1,876 files, about 195 MB.
- **Where they go**: Windows and Linux: `Documents/Character
  Creator/Sound effects`; Android: `Asset Locker/Sound effects`. A folder
  a group (`ui`, `battle`, ...) of WAV files, `sfx.json`, which says what
  every sound is, how long and loud it is, whether it loops, and which of
  our moves, effects, items, room objects or UI pieces it fits, and
  `creator_sounds.json` (below). Exporting more adds to the folder, and
  `sfx.json` names everything in it.
- **A controller**: LB/RB flip the groups, up and down pick, left and
  right change the take, A plays, X exports (a small menu: this sound,
  the group, all), Y goes to Pitch, Size and Length (up and down pick
  one, left and right turn it, B goes back to the list), Select finds, B
  closes.
- **A keyboard**: the arrows, Page Up and Page Down (groups), Enter
  (play), E (export), K (Pitch, Size, Length), F (find), Escape.

What is in the library:

- **What is in it**: menus and dialogue first (cursor, confirm, cancel,
  error, text blips in several voices, level up, save, buy, coins,
  item get), then battle, magic, footsteps, doors and machines,
  creatures, weather and places, boards and cars. The full list, with
  what each sound is for, is in `packages/sfx_kit/README.md`.
- **How they are made**: every sound is built in code from layers (a
  click, a body, a tail), the way the real thing makes its noise. No
  sound is downloaded or sampled. A few menu sounds also come as chip
  versions (`_chip`), played on our Game Boy and NES chip voices.
- **Takes**: sounds you hear again and again (steps, hits, text) have
  several takes, so they never sound like one sample on repeat.
- **By command** (instead of the page): in `packages/sfx_kit`,
  `dart run sfx_kit:export <folder>` writes the same files, and
  `dart run tool/demo.dart <folder> <group>` makes one MP3 with a group's
  sounds one after another and a numbered list. A sound's recipe is a
  short piece of code in `packages/sfx_kit/lib/src/sounds/`.
- **Menu sets**: the menu sounds (move, confirm, cancel, error, open,
  close, text, save, buy, item, level up) come in eleven sets, so each
  game can have its own: clean, Game Boy, NES, Commodore 64, FM,
  Amiga, SNES, analog synth, glass, wood, and turntable with drums.
  The chip sets are played on our own chip voices.
- **Designs**: the sounds a game plays most (hits, guard, parry,
  footsteps, doors, chests, magic of every element, monsters hurt and
  dying, pickups) come in five more versions beside the plain
  one: dry (close and short), heavy (big, in a room), cartoon (zips and
  boings), adlib (hard FM chip) and mouth (said by a speech chip).
- **Game kits**: seven of those sources (Game Boy, NES, Commodore 64,
  FM, Amiga, SNES, analog synth) also have a kit of sixteen game
  sounds (swing, hits, block, critical, miss, beaten, cast, fire, ice,
  lightning, heal, door, chest, monster), so a whole game can sound
  like one machine.
- **People**: fifteen sounds a person makes without words (laugh,
  giggle, cry, sob, gasp, sigh, yawn, scream, grumble, hum, "huh?",
  effort, ugh, shiver, munch), each in five versions: a person's throat,
  a cartoon synth, a wavetable synth with effects, a speech chip and a
  Commodore 64. They go with the emotion moves and the battle moves.
- **Things**: telephones, taps, washers, kettles, tools, sirens, air
  horns, food, paintbrushes, marbles, crystals and more, each as itself
  and in stranger versions from the synths and chips.
- **Which sound goes with what**: the export also writes
  `creator_sounds.json`. For everything the creators make (every move,
  monster, effect, weapon, item, room object, door, floor, car and car
  part) it lists the sounds that suit it, moment by moment, several for
  each, so a game or the AI writing it can choose. Things that make no
  sound are listed too, with the reason.
- **Loudness**: every sound already sits where it belongs beside the
  others (a page turn is quiet, a siren loud), and all versions of one
  sound are about as loud, so a game can swap them freely.
- **Loops**: sounds that go on (rain, wind, a crowd, a skateboard
  rolling, an engine) are loops that join themselves with no bump.
  Weather and place loops are in stereo; everything else is mono.
- **Places**: every ready-made room and area, dungeon, time of day and
  weather has at least two background loops to choose from (a harbour, a
  main road, a garden, an office, an arcade hall, a tin garage, a house
  at night, snow falling, a storm...). They are sounds only, never music.
- **Junkyard monsters**: 93 sounds for machines made of scrap: creaking
  panels, heavy and light steps, growls, roars, an engine dying, metal
  jaws, dented panels, single parts coming off (bolts, doors, bumpers,
  tyres, hubcaps, lamps, springs, chains) and a small, a middle-sized and
  a huge machine falling to pieces. Each comes in different versions, so
  two monsters need not sound the same. The scrap dog barks, growls,
  howls and runs; the scrap snake hisses, rattles, strikes and slides.
- **Engines**: each kind of engine a car can have (three-cylinder,
  turbo three, turbo four, electric) has four loops at different revs.
  A game plays the nearest one, faster or slower to match the car's
  revs, and fades to the next as the revs climb.

