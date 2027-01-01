# Problems found in the creators

A log, not a to-do list. The owner, 2026-12-26: "Make sure you're keeping a log of
the problems the other sessions have with the creators and the bugs they end up
having to fix so we can maybe maybe use them to make improvements to the Creator
sometime next week".

The main session adds to it from every session's reports. Nothing here is started
until the owner picks it. **Fixed** = fixed on the branch named, not always on main
yet. **Open** = nobody has fixed it. **Being fixed** = a session is on it now.
"Would help" is an idea for next week, not a plan.

## Characters and moves

| Found | Problem | Found by | State | Would help |
|---|---|---|---|---|
| 12-26 | Wide jeans: one shin ran through the other in many steps and dances, and kneeling sat the hips inside the calves (up to 11 cm) | Main, all 361 moves on the non-anime bodies | Better, not gone: nonanime-ps2 cd1b0b4 (kneeling still up to 7 cm) | The all-moves clip check run on every new body before it is shown |
| 12-26 | Hands let go of a folded bow through the front of the thighs (about 6 cm), and in "resolve" the forearm runs through the chest (non-anime bodies) | Main | Open | Placed hands checked against the body, as free arms already are |
| 12-26 | Low squat, on every character: the arms hang behind the hips and are never laid on the knees. Its keys name only the upper arms, and the hand placer gave up silently without the forearm | Main | Fixed at the root, nonanime-ps2 f972310 | A test that every placed hand is really placed (now there) |
| 12-26 | Skateboard push: the pushing shin goes 2 to 4 cm under the floor and the arm cuts the thigh; the ledge drop puts a shin far under it (non-anime bodies) | Main | Open | |
| 12-26 | The ledge drop has a sudden 121 degree arm jump | Test drive | Being looked into | A check for sudden joint jumps over every move |
| 12-26 | A knocked-out body floats; lying, getting up and sad kneeling sink; the "confused" arm is wrong | Test drive | Being fixed, export-test-drive | |
| 12-26 | Long coats, long skirts and tassets stand off the body in the kneeling bows (9 checks in manners_moves_test fail on main) | Skirt and cloth physics, Everyday moves | Being fixed, cloth-physics-3a | |
| 12-26 | Mirrored twins of the photo poses showed only under "all moves" | Poses | Being fixed, photo-poses | |
| 12-26 | A Mini frame's big hat pokes up through the vehicle in "work under a vehicle" | Everyday moves | Open, left on purpose; the export gives the vehicle's height | A fit marker |
| 12-26 | Non-anime bodies: legs swung through each other, and the seat sank through the heels when kneeling | Main | Fixed, nonanime-ps2 cd1b0b4 | The all-moves overlap check, now a script |
| 12-26 | Non-anime bodies: the arm rule took a thigh for an even tube and missed how thick its top is; on rides it ran before the legs were on the board | Main | Fixed, nonanime-ps2 60fa2bb | The same |

## Monsters

| Found | Problem | Found by | State | Would help |
|---|---|---|---|---|
| 12-26 | Junkyard ape: panels crossed at the elbow, wrist and waist | Lighting set | Mostly fixed, boss-junkyard; the elbow in two big swings is being fixed | Its clip tool over-counts at joints, so it can't be a test yet |
| 12-26 | Dogs: paws, a collar tag and the nose go into the ground on some builds | Dogs, then cats | Being fixed, dogs-cats | |

## Items, rooms, vehicles, effects

| Found | Problem | Found by | State | Would help |
|---|---|---|---|---|
| 12-26 | Chests, crates and bombs were not listed as items in the export | Test drive | Being fixed, export-test-drive | |
| 12-26 | Finished work a game could not get: whole dungeons, item icons, screen pieces, fonts, backdrops (list in docs/JRPG_GAP_STUDY.md, "Stuck inside") | Gap study | Being fixed, unstick-exports | "Can a game load it?" asked before a job counts as done |
| 12-26 | Wrecked cars can't be placed in an area | Lighting set, Gap study | Being worked on, unstick-exports | |
| 12-26 | The vehicle export test failed: its file was not written in time | Bug check | Being looked into | |
| 12-26 | Tinting an effect also coloured its white-hot core, which then vanished on bright scenes | Effects session | Fixed, shooting-effects 78e4e8e | A bright-background check in the tint tests |
| 12-26 | Every burst starts on one point, so its first frame is a square blob | Effects session | Fixed effect by effect; open as the engine's default | A check of the first frame's shape |
| 12-26 | Two emitters can't share positions, so a dark body and its glow or wings drift apart (flies, fireflies). Worked round with colour | Effects session | Open | A shared seed, or a rim option per emitter |
| 12-26 | A steady emitter has no start delay, so things that begin mid-effect are faked with bursts | Effects session | Open | A start time on every emitter |
| 12-26 | A ring is always a full upright circle, so a ring on the ground looks wrong side-on. Worked round with streaks | Effects session | Open | A squash setting |
| 12-26 | Shard and feather shapes at about 4 pixels turn into plus signs and bent sticks | Effects session | Open | Small versions of the shapes |
| 12-26 | Streak length, trail and curl are hard to predict: trails lag behind, curl gives worms instead of waves | Effects session | Open | Write down what each does, or fix it |
| 12-26 | A tinted copy of a racing effect quietly exported at the small size. Tyre smoke fixed by name | Effects session | Fixed for tyre smoke, 3560b3d; other racing effects open | A test that tinting keeps the frame size |
| 12-26 | Adding a group meant editing the page, the pack code and three tests that counted button presses | Effects session | Fixed, 3560b3d and 381472e (one list) | Tests that find a group by name |
| 12-26 | Black or very pale effects (skid marks, blind, door light) are invisible on some backgrounds | Effects session | Open for blind on dark | Sheets on bright and dark for every effect |
| 12-26 | Formatting the effects package changes nine unrelated files | Effects session | Open | Format the package once, in its own commit |
| 12-26 | Screen pieces: only some piece types carry their areas, timings and pivot | Effects session | Open | The same fields on every piece |
| 12-26 | Screen pieces: the clear area inside an outlined window had to be found by trial (wanted poster) | Effects session | Worked round, 922b543 | A helper that gives the truly clear rectangle |
| 12-26 | Screen pieces: when a game stretches a piece, it must move the areas itself | Effects session | Open (written in EXPORTS.md) | Export which edge each area sticks to |
| 12-26 | Two sessions made the same screen pieces, because neither saw the other's unpushed work | Effects session | Fixed, b599468 | A list of pieces in progress |
| 12-26 | A helper for lumpy shapes tore holes in the mesh (spore pouch, shell plate, slime) | Item session | Fixed, jrpg-items e3d8fb5 | A test that every mesh is closed |
| 12-26 | Items floated or sank 1.5 mm: a lying round shape rests on a flat or a corner, depending on its sides | Item session | Fixed, e3d8fb5 | A 'rest on the ground' option in the shape helper |
| 12-26 | The 50-triangle minimum sits in another test than the plain items' own, so three items slipped through | Item session | Fixed, a78ecd6 | The same minimum in the plain items' test |
| 12-26 | A band drew through the bolt of cloth: long faces wrapped by short ones sort wrongly | Item session | Fixed, a78ecd6 | Caught by the draw-order test |
| 12-26 | Clear shells need a 0.8 mm gap to whatever faces them, so small parts float slightly | Item session | Open (a limit of the check) |  |
| 12-26 | The placing helper doesn't say which way it turns: both hinged lids would have opened downwards | Item session | Worked round | One line in the helper's comment |
| 12-26 | A new item family needs its page rows typed out by hand, or a test fails | Item session | Open | Rows made from the family itself |
| 12-26 | Long thin chains made the amulet and dog tags unreadable at icon size | Item session | Fixed, f26c3a0 | The 32-pixel icon on every sheet (now there) |
| 12-26 | Formatting older files changes hundreds of unrelated lines (items and effects packages) | Item session | Open | Format each package once, in its own commit |
| 12-26 | Colour versions of the fire breath keep yellow tongues: a layer takes the tint fully or not at all | Effects session | Being fixed | Partial tint in the engine |
| 12-26 | The wipes are near black, so tinting them hardly shows, though EXPORTS.md says to tint them | Effects session | Being fixed | White versions |
| 12-26 | Small spells look like another family than the medium and big ones | Effects session | Being fixed | Draw all sizes of a spell on one sheet from the start |
| 12-26 | An effect's pixels can touch the frame's edge unnoticed | Effects session | Being fixed | An edge check on every effect |
| 12-26 | The effects sheet tool can't draw older effects or colours | Effects session | Being fixed |  |
| 12-26 | Long thin items are an unreadable smear at icon size | Main, checking | Being fixed | An icon view of its own for each item |

## The app, tests and builds

| Found | Problem | Found by | State | Would help |
|---|---|---|---|---|
| 12-26 | Long category names, and deleting creator saves | Bug check | Fixed, bug-check (details to come) | |
| 12-11 to 12-26 | Every Windows build in this repo failed: its name ends in a dot, which Windows drops, so the checkout never found its folder | Main | Fixed on main, 08e271f: the first Windows build in this repo went through on 12-26, 19:17 UTC | |
| 12-26 | Large test runs hit their time limit when many run at once, which looks like a failure | Main | Open | Slow suites split; a time-out reported apart from a real failure |
| 12-26 | Helper sessions can't send a message to the main session (the server refuses), so main has to read their replies | All helpers | Worked around | |
| 12-26 | An offline package install rolled a lock file back a version (material_ui 1.14.0 to 1.13.0) | Dogs session | Caught, not committed | Commit by path only; one shared, pinned install |

## Rooms, places and exports

| Found | Problem | Found by | State | Would help |
|---|---|---|---|---|
| 12-26 | Echo Cave's stairs could not be walked: the ledge's rough face blocked its own steps | Exports session | Fixed, unstick-exports 8a5c2fb | A walk check over every ready dungeon (now there) |
| 12-26 | Moss Ruin's shrine chest spot sits on rubble | Exports session | Being fixed | The walk check with a tighter reach |
| 12-26 | The Game UI, Fonts and Game pack rows did nothing in seven creators | Exports session | Fixed, 8c93c59 | A test that presses every Start-menu row in every creator (now there) |
| 12-26 | The Game pack leaves out a room's other times of day | Exports session | Being fixed | A test that the pack and the single export give the same files |
| 12-26 | A car in a room has to be a second file: the room code cannot build a car | Exports session | Worked round, df182d9 |  |
| 12-26 | Exported cars face one way, the cars in the engine another | Exports session | Documented | One helper that says which way a thing faces |
| 12-26 | The room package's full test run is too long for one go (78 files) | Exports session | Open | Split it into parts that run side by side |
| 12-26 | The scrapyard's skyline windows look like torn scraps; no shadow under the big ape | Main, checking | Sent back, boss-junkyard |  |

## Sound

| Found | Problem | Found by | State | Would help |
|---|---|---|---|---|
| 12-26 | Amiga voices hold high notes at one pitch without saying so | Sound session | Worked round | A top-note number on each voice |
| 12-26 | The NES voice crashes on a pitch of 0 | Sound session | Worked round |  |
| 12-26 | FM and SID ring sounds fold down on very high notes | Sound session | Worked round |  |
| 12-26 | No way to play a list of notes or frames to a file in the synth package; it was written again for the sounds | Sound session | Open | Move it into chip_synth |
| 12-26 | Two WAV writers, neither with loop points, one needing the app | Sound session | Open | One small shared WAV package |
| 12-26 | Effects only run live in stereo, and leave a bump where a loop joins | Sound session | Worked round | An offline and a loop-safe mode in fx_kit |
| 12-26 | The album's drums and scratches live in a tool, so they had to be copied | Sound session | Open | Make them a package |
| 12-26 | MP3 writing is slow: two minutes for ten minutes of sound | Sound session | Open |  |

## The bug check, every creator page by page (12-26, branch bug-check)

| Found | Problem (cause) | Found by | State | Would have caught it |
|---|---|---|---|---|
| 12-26 | All creators: Saves: one of two quick saves lost (cause: both used one temporary file) | Bug check no. 1 | fixed 2c544078 | saving twice at once |
| 12-26 | All creators: Saves: unreadable saves vanished at the next save (cause: dropped on reading, then written over) | Bug check no. 2 | fixed b7c61575 | a file with one bad entry |
| 12-26 | All creators: Undo after Load, then Save, wrote over the wrong save (cause: undo did not bring the save id back) | Bug check no. 3 | fixed 96f62601 | load, undo, save |
| 12-26 | All creators: Choosing what was already chosen made an empty undo step (cause: no equality check) | Bug check no. 4 | fixed c142638a | undo after a no-change press |
| 12-26 | All creators: Load from Asset Locker did not list items, vehicles, cars, monsters (cause: kinds list never extended) | Bug check no. 5 | fixed f10c5558 | one shared save/load test run for every creator |
| 12-26 | All creators: Load .glb offered files it can't load (cause: no filter by kind) | Bug check no. 6 | fixed 39304ef6 | same shared test |
| 12-26 | All creators: Greyed-out reason cut off (cause: small tile, tooltip needs a mouse) | Bug check no. 7 | fixed de1588c4 | phone and Retroid pictures |
| 12-26 | All creators: Shuffle sometimes did nothing (cause: could land on the same choice) | Bug check no. 8 | fixed 6524754a | shuffle many seeds, expect a change |
| 12-26 | All creators: Two exports at once took one name; a failed one said nothing (cause: names not reserved, errors not shown) | Bug check no. 9 | fixed 7985e896 | export twice; unwritable folder |
| 12-26 | All creators: Long names cut off, small and big screens (cause: ) | Bug check no. 10 | fixed text size | fixed fd0c0cbf, 175a6545 measure the longest name in each row |
| 12-26 | All creators: Preview could show an older design after undo (cause: late build shown) | Bug check no. 11 | fixed 9c74527a | undo during a build |
| 12-26 | All creators: Chosen category name cut off (Taxi & patrol) (cause: ) | Bug check no. 12 | fixed tab width | fixed 279f2f27 longest label at each size |
| 12-26 | All creators: Saves could not be deleted, though the manual says so; X did nothing after flipping tabs (cause: never wired per creator; focus not reported) | Bug check no. 13 | fixed 2e06fff6, rooms a5112ab8 | shared save test; checking the manual against the app |
| 12-26 | All creators: Load screen's chosen tab off screen (cause: strip never scrolled) | Bug check no. 14 | fixed 7fab9a96 | 4 tabs at phone width |
| 12-26 | All creators: Car, item, vehicle, monster .glb can't be loaded back (cause: feature never made (manual says characters only)) | Bug check no. 15 | OPEN, feature |  |
| 12-26 | All creators: car/vehicle/item fromJson throw on wrong types (caught in the app) (cause: casts, not type checks) | Bug check no. 16 | Fixed 48f4f78 | damaged-file runs |
| 12-26 | Character: Outfits page lagged over half a second a press (cause: looks worked out at every redraw) | Bug check no. 17 | fixed 4c077cd2 | timing a press |
| 12-26 | Character: Long coats clip in manners moves and over wide trousers/skirts (cause: not traced, character_kit/moves) | Bug check no. 18 | Closed 12-27: the coat is as long as the other jackets (cbc5fcc) | these two tests being run before merging |
| 12-26 | Effects / game ui: Left did not go back one tint; an export could change tint; pictures released too early (cause: step logic; tint read late; early dispose) | Bug check no. 19 | fixed 4e6f4e87 | step both ways; change during export |
| 12-26 | Effects / game ui: Last three tints off the phone screen, overflow on Retroid (cause: ) | Bug check no. 20 | fixed-height layout | fixed c97324ea pictures at all sizes |
| 12-26 | Item: Book reader: blank pages when turned fast (cause: a late drawing released the new pages' pictures) | Bug check no. 21 | fixed 683545bb | fast page turns |
| 12-26 | Item: Rows that change nothing: lettering colour on gilt covers; lettering font on School Notebook, Magazine, Paperback; marker colour with no marker; Neck on Juice Box and Pouch; cap colour on a cork (cause: no "when" on those item_kit slots) | Bug check no. 22 | Fixed 7a235b9 | "every offered row changes the model" test |
| 12-26 | Item: Hardcover Novel Border: first few choices changed nothing (cause: not traced) | Bug check no. 23 | OPEN, item_kit | same test |
| 12-26 | Weapon: All-in-one wands show Cartridge rows (Inside, Fittings finish, Length, Material, Slots) that do nothing (cause: not hidden for those bodies, weapons_vape.dart) | Bug check no. 24 | Fixed 9e8c443 | same test as 22 |
| 12-26 | Ride / vehicle / monster / car: Ride, Vehicle: rows that did nothing (wheel colours on steel wheels, shields, deck bolts on snow, roof rack on a dome, check flag colour) (cause: no "when") | Bug check no. 25 | fixed 5fba057d | same test as 22 |
| 12-26 | Ride / vehicle / monster / car: Monster: tail, tendril and glow rows on monsters without them (cause: no "when") | Bug check no. 26 | fixed b0dc6c00 | same |
| 12-26 | Ride / vehicle / monster / car: Monster: Back size did nothing on Coconut Crab (cause: not traced) | Bug check no. 27 | Fixed 4c64fc2 | same |
| 12-26 | Ride / vehicle / monster / car: Car: livery, wrap, pattern, number, lettering, sign, beacon, glow and shift colours offered with nothing wearing them (cause: no condition) | Bug check no. 28 | fixed 1f951421 | same |
| 12-26 | Room: Undo or Randomise, then Save, wrote over the saved room (cause: save id kept) | Bug check no. 29 | fixed 263cdf3a | randomise, save |
| 12-26 | Room: Picking up a thing bigger than the room: error (cause: clamp with min over max) | Bug check no. 30 | fixed 572323b1 | small room, big thing |
| 12-26 | Room: Load/undo left a spot in hand, a brush stroke running, cursor outside (cause: modes not ended) | Bug check no. 31 | fixed 63f395e1 | undo in every mode |
| 12-26 | Room: Track piece end width stuck with a controller (cause: right did nothing) | Bug check no. 32 | fixed c9c76483 | step every row both ways |
| 12-26 | Room: Broken room file: uncaught error (cause: wrong error type) | Bug check no. 33 | fixed 547228fa | damaged files |
| 12-26 | Room: Arched ceiling silently removed wall things; lamps, fences, closed roads silently not added (cause: result not reported) | Bug check no. 34 | fixed e6ef0980 | expect a change or a message |
| 12-26 | Room: Opening Rooms froze: 57 s in debug (cause: all ready-made rooms laid out on the UI thread) | Bug check no. 35 | fixed f7a4b205, 77f99b88 | timing each page's opening |
| 12-26 | Room: Loading or editing Cedar pass froze: 36.7 s in debug, now 0.9 s (cause: land worked out again for every object) | Bug check no. 36 | fixed 77f99b88 | timing load on the biggest room |
| 12-26 | Room: Load opened on Dungeons, not My rooms (cause: ) | Bug check no. 37 | fixed first tab | fixed 6b67b19d open Load with saves |
| 12-26 | Room: Spot rings and building box in saved pictures and PNG (cause: helpers not hidden) | Bug check no. 38 | fixed ee190434 | picture with markers on |
| 12-26 | Room: A save during a rebuild could get the last room's picture (cause: picture taken too soon) | Bug check no. 39 | fixed 1deed020 | save right after load |
| 12-26 | Room: Sculpt/spots/pointing kept the buttons when their subject was gone (cause: mode not ended) | Bug check no. 40 | fixed 32be381a | delete during a mode |
| 12-26 | Room: Walking into another room, then saving, wrote over the first (cause: save id kept) | Bug check no. 41 | fixed 796109e1 | walk through a door, save |
| 12-26 | Room: Walk: a lamp switched off came back on under a lighting look (cause: look applied after) | Bug check no. 42 | fixed 40609f8b | lamp plus look |
| 12-26 | Room: Leaving walk while it loads kept what it built (cause: no check after the wait) | Bug check no. 43 | fixed 0565753d | leave early |
| 12-26 | Room: One item that can't be shown in hand blocked all later ones (cause: error stopped the queue) | Bug check no. 44 | fixed bd5b615d, no test | one failing item |
| 12-26 | Room: "Add a exit spot" (cause: wording) | Bug check no. 45 | fixed f898e473 | reading the pages |
| 12-26 | Room: Walk by touch had no way out (cause: controller/keyboard only) | Bug check no. 46 | fixed b6932a93 | touch-only run |
| 12-26 | Room: Deck level out of a controller's reach in Place (cause: no button for it) | Bug check no. 47 | fixed 1f182e2d | controller-only run |
| 12-26 | Room: A room opened as a file could take the old one's save slot (cause: id cleared on the old slot) | Bug check no. 48 | fixed a5112ab8 | open file, undo, save |
| 12-26 | Room: A failed room save or export said nothing (cause: not handled) | Bug check no. 49 | fixed a5112ab8 | unwritable folder |
| 12-26 | Room: Damaged file with a very far street point never finished loading (cause: points not limited) | Bug check no. 50 | fixed 03c4a76e | damaged files |
| 12-26 | Room: room_kit fromJson throws on wrong types (caught in the app) (cause: casts) | Bug check no. 51 | Fixed 39eb8ec | damaged files |
| 12-26 | Room: 6 of about 2,900 damaged rooms changed again on a second repair (e.g. Meadow hollow, seed 1718) (cause: not traced) | Bug check no. 52 | Fixed 39eb8ec | repair twice, compare |
| 12-26 | Room: No walking by touch, only turning the camera and acting (cause: never made) | Bug check no. 53 | OPEN, feature |  |
| 12-26 | Room: Going outdoors removes windows without saying so (cause: not reported) | Bug check no. 54 | Fixed db2c3fd |  |
| 12-26 | Room: "Crumbled, open to the sky" and "Arched ceiling" names cut with "..." at some sizes (cause: long labels) | Bug check no. 55 | OPEN, small |  |
| 12-26 | Building: "Terraced houses" did nothing on a narrow building (cause: limit not reported) | Bug check no. 56 | fixed 58fcd078 | expect a change or a message |
| 12-26 | Building: "Set up a battle" can put enemies inside a building (cause: RoomBattle.standard ignores buildings) | Bug check no. 57 | Fixed c264560 | battle in a town area |


## More from the sessions, evening of 12-26

| Found | Problem | Found by | State | Would help |
|---|---|---|---|---|
| 12-26 | Characters, both kinds: kneeling bodies hung 5 to 8 cm over the floor (the toe was guessed longer than the shoe) | Main | Fixed 762cf66 (PS2 bodies) | A floor check on every kneeling move (now there) |
| 12-26 | A hand laid on the chest or belly was measured at one point, standing straight, so it sank into a bust or a bent body | Main | Fixed on nonanime-ps2 | Measuring the whole hand in the pose |
| 12-26 | Everyday moves: big heads break distance checks; short arms can't reach the face or hold two-handed tools; Mini's hat goes through the car in underCarWork | Everyday moves | Worked round or fixed | One shared helper for the mouth, chin and brow points on every body |
| 12-26 | Everyday moves: turning the hips makes the feet drift; a stepping foot lands before it stops; arms from overhead pass through the chest | Everyday moves | Fixed in its moves | A foot-stays-put check on every move |
| 12-26 | manners_moves_test fails nine cases on main: long coat, long skirt, tassets on Small, Large and Mini | Four sessions | Closed 12-27: the kneel is the one the owner chose, the test measures that one | |
| 12-26 | equip_fit_test: the long coat pokes through baggy trousers, skirts and tassets | Test drive, Bug check | Closed 12-27: the coat is as long as the other jackets (cbc5fcc) | |
| 12-26 | Confused's arm jumped up to 130 cm: an angle formula copied into several files | Test drive | Fixed 20d8ae15 | One copy of the formula |
| 12-26 | Knocked-out bodies floated or sank: one fixed lift for every size | Test drive | Fixed 3e4bc2af | |
| 12-26 | Forearms snap 45 to 76 degrees in some moves (spacing) | Test drive | Fixed on everyday-moves | See the 12-27 line on one arm snapping |
| 12-26 | jumpBig dips 7 cm into the floor at the crouch | Test drive | Being fixed | |
| 12-26 | Chests, crates, bombs and marbles were not listed as items: their own kind overwrote it | Test drive | Fixed b970a267 | |
| 12-26 | The game pack left out smoke, summon, racing and fire effects unless ticked; some equip sets came out empty | Test drive | Fixed ffd4c179 | |
| 12-26 | Cars: two nodes shared the name door.right | Test drive | Fixed 5e6c110c | A test that node names are unique |
| 12-26 | No tyre marks on wet or lamp-lit ground | Test drive | Fixed 2a569624 | |
| 12-26 | Exported cars and people glow at night: they come in daylight only | Test drive | Being fixed | A tint for each time of day in the area's file |
| 12-26 | Headlights have no beam a game can use; the racing HUD is not in the game pack | Test drive | Being fixed | |
| 12-26 | Exports are large: characters 9 to 11 MB, the racing pack 105 MB | Test drive | Open | |
| 12-26 | City windows torn far away: rounding in the 3D engine's shader, in every app | Lighting set | Fixed 7cceb52 | A close picture of every backdrop |
| 12-26 | No monster had shadow data | Lighting set | Fixed 622782f | Drawing one standing in a place |
| 12-26 | A loose piece missing from a clip stays where the last clip left it | Lighting set | Fixed for the ape e642c50 | |
| 12-26 | Desert has no backdrop; the great hall is plain (no tall pillars, banners, long tables); a stone vault leaves a room too dark | Lighting set | Open | |
| 12-26 | Flat slimes barely moved | Poses session | Fixed 47c4a3c | |
| 12-26 | Effects: partial tints muddy; dark wipes could not be tinted; one-shots with too few frames; the Effects page held a one-shot's last frame | Effects session | Fixed | Every effect drawn in every tint |
| 12-26 | Effects cut off at the side of their frame (about 60 older one-shots) | Effects session | Being fixed | An edge test on every effect |
| 12-26 | Cloth: brush faces wrong (fixed 67b8ce4); solid collars of small brush heads cut into eyes | Cloth session | Second one open | |
| 12-26 | Helper agents' worktrees filled the disk | Cloth session | Worked round | Clear build folders after each job |
| 12-26 | Sounds: some stopped dead at full volume; two loops had holes; a set name overwrote another | Sound session | Fixed | A loudness and loop check on every sound |
| 12-26 | Speech pitch hardly changes breathy words; AdLib bells sound far above their note; wavetables lose brightness on very high notes | Sound session | Being fixed | |
| 12-26 | Leaning parts of items were skewed: a nearly upright axis was taken as upright | Items session | Fixed | |
| 12-26 | The items' draw-order filter fails without saying so | Items session | Being fixed | |
| 12-26 | Turns and flee: feet cross each other by 8-11 cm | Old men and women | Being fixed there | A feet-crossing check on every move |
| 12-26 | Big jumps push the toes through the floor (jumpBigForward); riverBow and pushUp go under the floor; squatLow on the kid | Old men and women | Being fixed there | The floor check on every body, kids too |
| 12-26 | Grief kneel's feet and lying bodies sink into the floor | Old men and women | See its branch |  |
| 12-26 | fieldStomp and mixSky: badly tracked keys cross the legs | Old men and women; Poses | Fixed 77ae4f1 on older-people, to merge | Two sessions met the same fault |
| 12-26 | Puppet Stage's spacing tool rewrites about 60 dances when run; copies of the dance files have drifted apart | Old men and women | Open | One copy of the dance files |
| 12-26 | Hands go into the head on short bodies; arms into thick vests | Old men and women | Being fixed there |  |
| 12-26 | The export's markers add 6-9 seconds to each character | Old men and women | Open | Measure once per body and keep it |
| 12-26 | libasound2-dev is missing on a new cloud machine | Old men and women | Worked round | In the setup script |
| 12-26 | Non-anime bodies: exported moves squashed the open hand instead of asking for a closed one (69 moves) | Main | Fixed 6ef4c66 on nonanime-ps2 | Checkers must show the hand a clip asks for |
| 12-26 | Arms were kept out of the body by the palm's middle only, so a hand's edge went up to 4.3 cm into a hip | Main | Fixed cc07542 and 3191918 for the non-anime bodies; the anime bodies still use the palm | Look at the anime bodies next |
| 12-26 | Non-anime heads: a double chin from the side (the throat met the jaw 1 cm under the chin); her hair stood out in a peak over the brow | Main | Fixed 26f2f44 on nonanime-ps2 | Look at every head from the side, not only the front |
| 12-26 | Non-anime trousers: the shoe came out through the front of the hem; the heel's sole was painted as a zigzag | Main | Fixed b8f3379 | A hem-over-shoe check, now in the test |
| 12-26 | Dogs: short legs dip through the ground, a scratching paw goes into the body, the small cat's run takes too long a stride, long legs sit badly | Dogs and cats | Fixed ddef43a on dogs-cats | Measure every ready-made animal and both ends of every slider |
| 12-26 | Items: parts meant to touch did not (the claw's fur cuff, the rolled pelt) | Items session | Being fixed there | A touching-parts check on every item |
| 12-26 | Effects: some one-shots vanish half drawn instead of ending | Effects session | Being fixed there | The last frame of every one-shot must be empty |
| 12-26 | A move with one placed hand gives the other arm no spacing, so it hangs into wide shorts | Everyday moves | Being fixed there | A free-arm check on every base |
| 12-26 | Legs are solved for a floor at 0 only: feet sank into a raised deck on small and short bodies | Everyday moves | Fixed for the hatch moves only | Any move that stands on something raised needs its height |
| 12-26 | Everyday moves were judged from the front on ordinary bodies: from the side hands missed the knee, the bench and the mouth | Everyday moves | Fixed b620786, 67dddd2, 80d3411 | Side and back pictures of every new move |
| 12-26 | Wide shorts gape and show their dark inside when the shortest body sits with its knees up | Everyday moves | Open | A deep-crouch picture of every garment |
| 12-26 | Non-anime heavy bodies: hands hang 5.5 cm into the hips in moves that start from standing straight; curvy and heavy bodies' heels go up to 9.8 cm into the seat when kneeling | Main | Fixed 6b37e5e on nonanime-ps2 | Run every move on the ready-made body types, not only the default two (mytools types check) |
| 12-26 | Slime: clear and cloudy exported the same; frosted plastic bottles exported as clear glass | Exports session | Fixed there, committing | The every-option export test, now written |
| 12-26 | A bottle standing in a room keeps its own copy of the opacity numbers, so it is still too clear | Exports session | Being fixed there | Compare a room's item with its own file |
| 12-26 | Vehicle roof rack is offered on two bodies with no flat roof and draws nothing | Exports session | Marked, not built | The every-option test on every base |
| 12-26 | EXPORTS.md had no section for books, boxes, spiky balls, orbs, mushrooms, desk toys | Exports session | Books written, the rest under way | A test that every item family has a section |
| 12-26 | Monster Creator caption read "null m wings" on any monster with no size slider (the ape) | Junkyard dog helper | Fixed a65fe3d on junk-dog | Open every page on every monster kind |
| 12-26 | Car kit wing and quarter panels have no inside faces, so a loose panel vanishes seen from behind | Junkyard dog helper | Dog fixed a65fe3d; the ape's fallen panels open | Look at loose parts from both sides |
| 12-26 | Rows and colours that did nothing in seven creators (rides, books, items, weapons, monsters, cars, characters: bug-check 58-68) | Bug check | Fixed on bug-check | One test that changes every row of every creator and looks for a change (written) |
| 12-26 | Option grids cut long names short (about 80 in the Room Creator, several reading the same) | Bug check | Fixed on bug-check d49551a6 | The same test at phone and Retroid size |
| 12-26 | `weapon_flush_test` fails on the mop staff's layer order | Bug check | Fixed b0484f9 on bug-check (the lid lay 0.7 mm over the pupil) | |
| 12-26 | Non-anime bodies: the seat sinks 5-10 cm into the calves in every kneeling move, on every body | Main | Better 6b37e5e: 3.5 to 5 cm on the ordinary bodies, nothing seen in pictures; the widest two still measure 9 cm. Only the back of the seat was measured, not its underside | Body types check |
| 12-26 | Junkyard ape: jaw jumps 31-33 cm from `hit` to `ko`; feet slide 0.38 m/s in `walk`; EXPORTS.md didn't say to blend moves or hold the last frame; the battle camera makes it look small | Test drive | Given to the ape's session | Play every monster in a battle from its file alone |
| 12-26 | The scrapyard's file is 68 MB with 1,717 meshes, too heavy for a phone; nearly all of it is mesh data | Test drive | Cause found: 83% is the same shapes written again for every placed object (glb_export.dart `view()`); a 15-line fix takes it from 75.6 to 12.2 MB with nothing lost; being made on glb-share | A size limit in every place's export test |
| 12-26 | Non-anime arms: the overlap of a wide body's hands with its hips when standing was forgiven in every move | Main | Fixed on nonanime-ps2 (294 contacts better over six bodies) | Same as above: the body types check |
| 12-26 | The arm goes 62 to 237 mm into the head in the fire move (energyFire) | Old men and women | Being fixed there | Measure every energy move on every body |
| 12-26 | Raised collars cut into the eyes on small heads | Skirt and cloth physics | Next there | Look at every collar on the smallest head |
| 12-26 | Photo poses on the non-anime bodies: folded arms stand off the chest, the hand in the hair sits on top of the head, hands on hips tip off at the wrist | Main | Open, step 4 | Every new pose drawn on both kinds of body |
| 12-27 | Room Creator: moving the cursor with an object bigger than the room crashed (`clampCursor`) | Exports session | Given to Bug check, 1eb7a61c on bug-check | Place every object in the smallest room |
| 12-27 | Frosted plastic lost its see-through value in exported items (`itemAlpha`) | Exports session | Fixed on unstick-exports, not pushed yet | Read every see-through finish back from the file |
| 12-27 | The Photo look does nothing on nine small plants (`nature_objects.dart`) | Exports session | Fixed d948ba8d on export-gaps: they are drawn with no leaf, bark or stone texture for the photo grain, so their page says so instead of offering the switch, and the file says `alike` | `nature_photo_test` holds the mark against every object's shape |
| 12-27 | EXPORTS.md gave out-of-date limits for object and grid sizes | Exports session | Given to Bug check | Check the numbers in the guide against the code |
| 12-27 | Cloth search picks settings that only just work (problem 32 in its list): a small change of pose breaks them | Skirt and cloth physics | Open there | Score the settings next to the best one as well |
| 12-27 | Non-anime man: the chest was measured as wide as the ribs all the way up to the hood, so hands placed on his face were pushed off it | Main | Fixed on nonanime-ps2, tests running | Read the hands' place on the face back from the file |
| 12-27 | Non-anime fists poked through the man's cuff and did not sit on the arm's end | Main | Fixed on nonanime-ps2, tests running | Every hand shape's first ring held against the arm's end |
| 12-27 | Climbing up a ledge: the right knee jumped half a metre in one frame (its aim lay along the leg, so it flipped) | Main | Fixed on merge-next | The smoothness test, which found it |
| 12-27 | Every plain item (pill bottle, ticket...) wrote its own `kind` over the file's `kind: item` | Main | Fixed on merge-next: it is `thing` | An export's data never spread over the file's own keys |
| 12-27 | At the sliders' shortest end a push-up folds the shins thin (25% as thick), kneeling down does for a moment (34%), a fore arm 13 mm under the floor | Main, Old men and women | Open, only that body | A fit marker |
| 12-27 | `_handShape` misreads the game-style hands in moves that are not energy moves | Old men and women | Open | |
| 12-27 | Club wave: a hand 14 mm into the body on the tallest; victoryMic, rapMic and emoAdoration put the arms into a thick vest | Old men and women | Open | A fit marker |
| 12-27 | The mop staff's strands are drawn in the wrong order from some sides | Old men and women | Open | |
| 12-27 | Skateboard ollie (rideOllie_b51): a shin 68 mm under the floor on the shortest | Old men and women | Open, only that body | A fit marker |
| 12-27 | One arm snaps in a frame or two: energyHand and energyFinger on the Mini frame, throwWindup on its small and big sizes, hammer and sweep at the sliders' ends (clip_smooth_test stays red for them) | Main | Fixed on everyday-moves for every body; two moves left on the shortest build, said in the file as `armFit` | `moves/steady_arms.dart` leads the arm across the few thrown-out frames, after everything has placed it; `clip_smooth_test` looks at every arm and hand on 13 bodies and in a written .glb |
| 12-27 | Throwing something from the roadster, a tall Kei's arm goes 40 mm through the roof (one size, one car) | Main | Open | `driver_moves_export_test` stays red for it |
| 12-27 | Kneeling in baggy jeans stretches one edge of the cloth for a frame, on every body but Extreme tall (the Realistic ones are not in this test): Small frame 4.3 to 5.2 times, Large frame 4.1 to 5.0, Mini frame 7.2 to 9.1, Extreme short 12.2 (there and on the big Mini a fall is now a hair worse than the kneel). Tassets on Extreme tall: 4.5 times in `wallClimb` | Main; every body, Rex 12-29 | Open, small on the regular bodies; the Mini and the Extreme ones are NPC bodies | `cloth_moves_test` stays red for it |
| 12-27 | A long skirt stands a little further off a seat on the heels than the limit (Small frame, seizaBow); the owner chose that pose | Main | Left as it is; `manners_moves_test` still fails for it (run 12-29) | `manners_moves_test` |
| 12-27 | Greaves come out of the knees of baggy trousers, and a few tops through a deep bend | Main | Marked: the clash list is written again from all eleven bodies (against main: about 800 body-and-outfit clashes gone, 660 new, since shoulders and knees are rounder; four outfits drawn on both, no difference seen on a whole character) | `equip_fit_test` with OUT writes the list |
| 12-27 | The scrapyard's six wrecks were older than the cars they are made from | Main | Fixed on merge-next: written again | `room_car_test` says when to run `yard_wrecks_test` |
| 12-27 | Blood read back from a car file was missing on the doors, bonnet and hatch: their panels' nodes had been renamed on another branch | Main | Fixed on merge-next | `blood_test` checks every bloody piece by name |
| 12-27 | With the ankle bent hard, seven trouser and shoe pairs' hems measure 4 to 6 cm off the shoe (nothing seen in pictures) | Main | Held in `neck_ankle_fit_test` | |
| 12-27 | Game-style bodies: a kneeling knee came to a point along the floor on the rounder joints (owner: it looked better before) | Owner | Fixed on merge-next: the legs keep plain skinning, the arms the rounder joints | Drawn from the exported files |
| 12-27 | Indoor rooms' files said they had an outdoor sky (`extras.skyThings`), a slip when two branches were joined | Main | Fixed on merge-next | `sky_test` |
| 12-27 | Battle page: with every spot of every kind asked for, a parked vehicle or the huge enemy can overlap a thing or a person in seven ready-made places (likely: a vehicle turns when enemies are added after it) | Main | Open: only when the place is filled up; `battle_space_test` fails for them | |
| 12-27 | Drawing order in the Classic renderer: the vape window box, clear tubes and stand, and the junk heaps, are over the check's limit (5 wrong pixels in 10,000) | Main | The heaps are fixed on scrap-heaps (built again from real car parts: 3.8 and 0.9, were 73.7 and 139.3). The vape ones are fixed on known-faults (12-29, 0.0 to 0.2 now): the cartridges leaned out through their packaging, since the wands got their slant in the hand; they were: `vpWindowBox` 47.9, `vpTube` in `clearSmoke` and `clearGrape` 31.0 each, `vpStand` 5.6 | `flush_test` |
| 12-27 | Kneeling to a child: the shortest extreme body's hand stands a little off its knee, and the biggest body's knee goes 2.5 mm deeper into the floor than the usual limit | Main | Open: `everyday_moves_test` fails for the hand | |
| 12-27 | The list matching sounds to what the creators make (`creator_sounds.json`) is older than the newest things: 648 have no sounds matched yet (107 moves, 175 effects, the dogs, cats and junkyard animals, 101 items, 103 room objects and a few more); every sound itself plays and exports | Main | Closed (owner, 2026-12-28): sounds are never matched to assets, the game decides. The list stays as it is and is not added to | |
| 12-27 | Drawing order in the Classic renderer, weapons close up: a gun's stand up to 0.6 % out of order, the Kei Truck's wing gatling mounts 2.3 % | Main | Left as it is (tiny; not in the GPU renderer): the weapons have their own limit in `body_parts_flush_test` | |
| 12-27 | A car with every part there is fitted at once: a few parts lie in one plane or touch (Kei Truck art frame and bed rack, Roadster and Retro Coupe art frame and rear strip, Retro Coupe wing latches, Tall Wagon beacon and pods, bubble window seal and window sticker) | Main | Left as it is: only when all are fitted together | |
| 12-28 | Dances on the anime bodies: a shin goes 2.5 to 4.3 cm into the other shin (an arm up to 3.6 cm into the body) in some dances, since bent legs and arms keep their thickness; the realistic bodies are clear | Main, `dance_room_test` | Left as it is: a few centimetres is within the owner's standard, and no pose is changed for it | |
| 12-28 | The small cars in the arcade machines are baked from older car bodies than today's (`arcade_car_bake_test`) | Main | Open: bake them again (`tool/arcade_car_bake_test.dart`) | |
| 12-28 | A weapon's 9th and later colours were lost in its export | Exports session | Fixed 4fc675ae on export-gaps | `weapon_zones_test` reads them back |
| 12-28 | Hair jewels could not be worn on locs, box braids and twists: the page asked for a colour no hair has any more | Exports session | Fixed 2c4efb16 on export-gaps; cornrows stay without | `wear_test` |
| 12-28 | The Save menu could not export a sword held in the left hand | Exports session | Fixed cc997d79 on export-gaps | `left_hand_export_test` reads the file back |
| 12-28 | `room_items.dart` had its own copy of item_kit's page writer (`straightPage`) | Exports session | Fixed 1a36e1dc on export-gaps: shared, 281 items byte for byte the same | |
| 12-28 | An emote went out without its sprite to edit and its palette | Exports session | Fixed b3d28251 on export-gaps | The every-option effects test |
| 12-28 | The every-option room test failed on main: it listed three dungeon pieces that have no states (push block, push crate, wall ladder) | Exports session | Fixed d948ba8d on export-gaps | Run it after each merge |
| 12-29 | Cars on High lift and Sky lift, underneath: the drive shaft runs through the engine's sump (Kei Truck; Micro Van on High lift only), and the lift's arms run through a side exit exhaust (Kei Truck on both; Roadster, Gullwing Coupe and Retro Coupe on High lift only) | Main, the lift's own work | Left as it is for now: only seen from under the car, nothing is locked | No marker yet: the car's fit markers judge only who sits in it, so this needs a small new kind (part into part) |
| 12-29 | The racing game's list, 1: every stock car gave the same 37 kW | Racing game | Left as it is: the owner decided engine power stays with the game | |
| 12-29 | The racing game's list, 2 and 4: a bridge's parapets had no lines, and a lane's full width reached the area's edge | Racing game | Fixed on racing-gaps: `parapets` and the deck's `width`; `cars` says where a whole car stands in a lane | `road_walls_test`, every area with streets |
| 12-29 | The racing game's list, 5: street meshes are heavy (Road network 144 thousand triangles in all; about 130 a metre of two-lane road) | Racing game | Fixed on racing-gaps for the Clean look: streets keep only the corners they need (Town streets 170 to 39 a metre), the look the same by day, at night and wet | `street_merge_test`; the PS1 look keeps its small squares, which it needs |
| 12-29 | A lamp's shadow on a wet street was patchy: the see-through shadow and the wet film were drawn in the order of their triangles' middles | Lighter roads | Fixed: the film says it lies on the ground (`clear.ground`) and is drawn before every other see-through thing | `gpu_renderer_test` |
| 12-29 | The racing game's list, 6: buildings and objects had no simple collision shapes | Racing game | Fixed on racing-gaps: `solids` on each (Town streets: 145 blocks) | `solids_test`: every building type and object |
| 12-29 | The racing game's list, 9: ends of concrete walls and the wooden fence's rails 1 to 3 mm off their neighbours on curves | Racing game | Fixed on racing-gaps | `track_joints_test` |
| 12-29 | The racing game's list, 15 and 16: soft pictures grey on see-through surfaces in the GPU view; a stick's dead zone fixed at 24% | Racing game | Fixed on racing-gaps | The game's own workaround (`_straight` in its tyre smoke) must go when it joins |
| 12-29 | Bottoms page: with crew socks over the slouch-sock shorts, the Socks and Accent colours changed nothing and nothing said why | Rex, `character_every_row_2_test` | Fixed on known-faults: a note says the socks worn cover them | the row test |
| 12-29 | Mini frame only (NPC bodies): greaves sink 6.5 to 7.4 mm into two pairs of shoes when kneeling, crew socks stand 0.1 to 1.2 mm off the leg in heel-wheel shoes and in the skateboard ollie | Rex | Left as it is: NPC bodies | `sock_shoe_fit_test` stays red for it |
| 12-29 | Extreme short only (an NPC body): white crew socks come through the baggy skater shorts | Rex | Left as it is: an NPC body | `equip_fit_test` stays red for it |
| 12-29 | Big areas, the worst: the check after every change on the page (`repairRoom`) gets slow with the number of things: 6.6 s with 797 things (500 m), 141 s with 3,561 (1 km), and the page stands still for it. `checkPlace` goes through every other thing for each thing | Rex, trying areas of 200 m to 2 km like a stranger | Open: for the ones building worlds. Reading and loading a design go through the same check | Nothing yet |
| 12-29 | Big areas: every change builds the whole area again for the preview. A town: 11 s at 200 m, 58 s at 500 m, 325 s and 4.3 GB at 1 km. Nearly empty land: 5 s at 500 m, 11 s at 1 km, 37 s at 2 km. The page does not use `region` yet | Rex, trying areas of 200 m to 2 km like a stranger | Fixed on big-area-page: past 200 m the page and walk mode build 96 m squares round the place looked at (`region`), far versions and a rough view for the rest. A 1 km town on the test machine: something to see after 19 s (325 s before), a change seen after 3 to 9 s once warm (the first one 24 to 28 s) | `big_area_test` |
| 12-29 | Big areas: the preview draws everything at once. On the test machine (no graphics card) a frame took 0.2 s at 200 m and 7.4 s at 500 m, and at 2 km (one street, one building) the Classic renderer ran out of memory at 9 GB | Rex, trying areas of 200 m to 2 km like a stranger | Fixed on big-area-page: four squares close to and the rest light: 390,000 triangles for a 1 km town, 1.5 GB. Not tried on a real graphics card | `big_area_test` |
| 12-29 | Width and Depth: one press is 0.5 m all the way to 2016 m, so 500 m is 960 presses from 20 m, and on the bar one dot is 7 m on a 1920 wide screen: an exact size is hard to set | Rex, trying areas of 200 m to 2 km like a stranger | Fixed on big-area-page: bigger steps past 100 m (274 presses end to end), and any size typed | `room_size_test` |
| 12-29 | The page has no way to export an area in tiles: only the command in EXPORTS.md. Its Export writes one file, 250 MB for a 500 m town, and builds the area again for every time of day | Rex, trying areas of 200 m to 2 km like a stranger | Fixed on big-area-page: Export in tiles (Save page): tile size, times, only what changed, progress, stop and go on, in the background | `world_job_test`, `world_page_test`, `world_changes_test` |
| 12-29 | Tiles, sizes: flat empty land is still 18,432 triangles a tile (two a square metre; 8 million for an empty 2 km); a town's tile is up to 110,000 triangles, 317 meshes and 11 MB, a snowy one 27 MB; a 500 m town has 1,124 pictures, a 1 km one 3,913 and 1.2 GB with day and night (17.5 minutes to write, 5.9 GB of memory) | Rex, trying areas of 200 m to 2 km like a stranger | Open: the light version for the distance is not made yet | Nothing yet |
| 12-29 | Tiles, sides: an area that is not a whole number of tiles gets a sliver at its right and front (200 m: a third row and column 8 m wide). A building on a line is whole in one tile and the ground under it is cut away, so until that tile is loaded there is a hole in the next one | Rex, trying areas of 200 m to 2 km like a stranger | The slivers: fixed on big-area-page (less than a third of a tile left over joins the tile beside it). The hole under a building on a line until its tile is loaded: as WORLD_FORMAT.md says, a game loads the tiles round it | `world_sliver_test`, `world_cut_test` |
| 12-29 | Where two streets at different heights meet at a sharp corner, the pavement's corner goes in steps and leaves a slit of sky at the grass. In the single file too, so not from the tiles | Rex, trying areas of 200 m to 2 km like a stranger | Open: in the streets | Nothing yet |
| 12-29 | A guardrail stopped on a bridge wherever another road passed under it | Breakable rails | Fixed on racing-rails: only a road at its own height opens it | `rails_test` (the Interchange's bridge) |
| 12-29 | A track's `barriers` lines stopped up to a metre short where one style turns into the next: a hole a car could slip through | Breakable rails | Fixed on racing-rails: each ends where the next starts | `rails_test`, "a track" |
| 12-29 | Seven of `battle_space_test`'s sample battles (Palace hall, Town square, Market village, Roadside camp, Desert ruins, Windmill farm, Loading yard) have objects or people in the way of their spots, and `flush_test` finds four vape shop objects (vpWindowBox, vpTube in two clears, vpStand) drawn out of order | A full run of the room tests | Open: the same on plain main | Those samples' and objects' own work |
| 12-29 | The collision shapes of a tunnel's mouth and bore, the works' pipe bridge and the village arch shut the way through: both legs in one half-metre slice became one block | Racing game | Fixed on solid-arches: a thing is cut into more blocks where one would shut a way a car, lorry, walker or crawler has | `solid_ways_test`: every object, building type and sample road |
| 12-29 | A chain-link fence's mesh had no collision shape: a flat sheet made none, so only its rail and posts stopped anything | The tests for the arches | Fixed on solid-arches: a sheet is a centimetre thick (a sticker or mural on a wall still has none) | `solid_ways_test` |
| 12-30 | The all-in-one computer (`ctAllInOne`, 35 cm high, 32 cm wide) looks small beside a grown-up | Exports session, measuring the screens for Late for Class | Left as it is: the owner only asked for the monitor (`sgMonitor`, now 35 cm high on bigger-monitor) | About 1.15 to 1.2 times bigger; `tool/monitor_size_sheet_test.dart` draws the screens beside a person |
| 12-30 | A car's lit lamps are flat bright patches from in front at night: street lamps have halos, cars had none | Racing game | Fixed on night-lamps: a halo for every lamp seen from the road | `lamp_halo_test`: every body, the exported file read back |
| 12-30 | A strongly lit red goes white: each colour stops at full by itself | Racing game | An option on night-lamps, off to start: `RenderOptions.keepHue` | `lights_test`, `gpu_lights_test` |
| 12-30 | Kei at the height slider's tall end (1.15) throws from the Roadster with an arm 40 mm into the roof at 0.53 s: `driver_moves_export_test` fails on it | The car tests for the lamp halos | Known: the same on plain main (741e2b0a). A far end of the slider, so not worked on; the move carries no marker for it yet | `driver_moves_export_test` names it |
| 12-30 | The kitted cars' file tests stopped at the usual 30 seconds (interior condition, tyres, fire seats, kei size, hair under the roof): the kitted cars have grown | The car tests for the lamp halos | Fixed on night-lamps: five minutes for those tests, every check kept. Interior condition runs over on plain main too | Those tests |
| 12-30 | A slip road has no guardrail on its outer side until it is as wide as its lane (3 to 12.8 m along it), and its road's own rail stops 2 m before it: a car can leave the road there. As built: `streetRails` leaves out both sides of a taper | The clear lanes test | Known, left as it is: closing it adds rail, so it changes how those roads look | `barrier_lines_test` names it (`_known`) |
| 12-30 | A slip road off a banked bridge: where it levels out its deck stands up to 0.42 m over or under its road's, and the end of that step has no line in `roads`. On level ground the step between the two reaches 0.7 m | The clear lanes test | Known, left as it is: in the slip roads' heights | `barrier_lines_test` names the step's end (`_known`) |
