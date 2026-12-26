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


## More from the sessions, evening of 12-26

| Found | Problem | Found by | State | Would help |
|---|---|---|---|---|
| 12-26 | Characters, both kinds: kneeling bodies hung 5 to 8 cm over the floor (the toe was guessed longer than the shoe) | Main | Fixed 762cf66 (PS2 bodies) | A floor check on every kneeling move (now there) |
| 12-26 | A hand laid on the chest or belly was measured at one point, standing straight, so it sank into a bust or a bent body | Main | Fixed on nonanime-ps2 | Measuring the whole hand in the pose |
| 12-26 | Everyday moves: big heads break distance checks; short arms can't reach the face or hold two-handed tools; Mini's hat goes through the car in underCarWork | Everyday moves | Worked round or fixed | One shared helper for the mouth, chin and brow points on every body |
| 12-26 | Everyday moves: turning the hips makes the feet drift; a stepping foot lands before it stops; arms from overhead pass through the chest | Everyday moves | Fixed in its moves | A foot-stays-put check on every move |
| 12-26 | manners_moves_test fails nine cases on main: long coat, long skirt, tassets on Small, Large and Mini | Four sessions | Open | |
| 12-26 | equip_fit_test: the long coat pokes through baggy trousers, skirts and tassets | Test drive, Bug check | Open | |
| 12-26 | Confused's arm jumped up to 130 cm: an angle formula copied into several files | Test drive | Fixed 20d8ae15 | One copy of the formula |
| 12-26 | Knocked-out bodies floated or sank: one fixed lift for every size | Test drive | Fixed 3e4bc2af | |
| 12-26 | Forearms snap 45 to 76 degrees in some moves (spacing) | Test drive | Open | |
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
